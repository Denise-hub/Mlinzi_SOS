package com.mlinzi.mlinzi_sos

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull
import java.util.concurrent.TimeUnit

/**
 * Retries open SOS deliveries while the app is closed. Starts a headless
 * Flutter engine that runs `sosQueueMain` (lib/services/sos_queue.dart) over
 * the same SQLite database. WorkManager persists the job across reboots.
 *
 * When the app is on screen it handles retries itself, so the worker skips.
 */
class SosQueueWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        if (MainActivity.visible) {
            Log.i(TAG, "app on screen, it retries itself; skipping")
            return Result.success()
        }
        val done = CompletableDeferred<Boolean>()
        var engine: FlutterEngine? = null
        withContext(Dispatchers.Main) {
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(applicationContext)
            loader.ensureInitializationComplete(applicationContext, null)
            val created = FlutterEngine(applicationContext)
            created.plugins.add(MlinziBridge())
            MethodChannel(created.dartExecutor.binaryMessenger, "com.mlinzi/queue").setMethodCallHandler { call, result ->
                if (call.method == "done") {
                    done.complete(call.arguments as? Boolean ?: true)
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
            created.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(
                    loader.findAppBundlePath(),
                    "package:mlinzi_sos/services/sos_queue.dart",
                    "sosQueueMain",
                ),
            )
            engine = created
        }
        val more = withTimeoutOrNull(TimeUnit.MINUTES.toMillis(8)) { done.await() } ?: true
        withContext(Dispatchers.Main) { engine?.destroy() }
        Log.i(TAG, "background run finished, more=$more")
        if (!more) SosQueueScheduler.cancel(applicationContext)
        return Result.success()
    }

    companion object {
        const val TAG = "MlinziQueue"
    }
}

object SosQueueScheduler {
    private const val PERIODIC = "mlinzi-sos-queue"
    private const val ON_NETWORK = "mlinzi-sos-queue-network"

    fun schedule(context: Context) {
        val wm = WorkManager.getInstance(context)
        // Every 15 minutes (WorkManager's minimum), no network needed: SIM SMS
        // works without data, and the gateway pass checks for internet itself.
        val periodic = PeriodicWorkRequestBuilder<SosQueueWorker>(15, TimeUnit.MINUTES)
            .setInitialDelay(2, TimeUnit.MINUTES)
            .build()
        wm.enqueueUniquePeriodicWork(PERIODIC, ExistingPeriodicWorkPolicy.KEEP, periodic)
        // And as soon as any network connects again.
        val onNetwork = OneTimeWorkRequestBuilder<SosQueueWorker>()
            .setConstraints(Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build())
            .setInitialDelay(30, TimeUnit.SECONDS)
            .build()
        wm.enqueueUniqueWork(ON_NETWORK, ExistingWorkPolicy.REPLACE, onNetwork)
        Log.i(SosQueueWorker.TAG, "scheduled")
    }

    fun cancel(context: Context) {
        val wm = WorkManager.getInstance(context)
        // Called from inside the worker too: post so the current run can finish.
        Handler(Looper.getMainLooper()).post {
            wm.cancelUniqueWork(PERIODIC)
            wm.cancelUniqueWork(ON_NETWORK)
            Log.i(SosQueueWorker.TAG, "cancelled: nothing left to send")
        }
    }
}
