package com.mlinzi.mlinzi_sos

import android.content.Context
import android.os.Build
import android.util.Log
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.OutOfQuotaPolicy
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
 * Overdue journey while the app is closed: runs `overdueMain`
 * (lib/services/sos_queue.dart) in a headless Flutter engine. It records the
 * overdue alert and sends it through the Mlinzi gateway (Africa's Talking), then
 * writes the phones it took into the safety plan ("gatewayCovered"). The SIM
 * fallback alarm (SafetyAlarmReceiver.simFallback) texts only the others.
 * Same mechanism as SosQueueWorker.
 */
class OverdueWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        if (MainActivity.visible) {
            Log.i(TAG, "app on screen, it escalates itself; skipping")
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
                    done.complete(true)
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }
            created.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(
                    loader.findAppBundlePath(),
                    "package:mlinzi_sos/services/sos_queue.dart",
                    "overdueMain",
                ),
            )
            engine = created
        }
        withTimeoutOrNull(TimeUnit.SECONDS.toMillis(100)) { done.await() }
        withContext(Dispatchers.Main) { engine?.destroy() }
        Log.i(TAG, "overdue background run finished")
        // Whatever happened, rows still queued keep being retried by the SOS queue.
        SosQueueScheduler.schedule(applicationContext)
        return Result.success()
    }

    companion object {
        const val TAG = "MlinziOverdue"
        private const val NAME = "mlinzi-overdue"

        fun enqueue(context: Context) {
            val builder = OneTimeWorkRequestBuilder<OverdueWorker>()
                .setConstraints(Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build())
            // Expedited (runs at once) on Android 12+; older versions would need a
            // foreground notification for that, so they run it as normal work.
            if (Build.VERSION.SDK_INT >= 31) builder.setExpedited(OutOfQuotaPolicy.RUN_AS_NON_EXPEDITED_WORK_REQUEST)
            WorkManager.getInstance(context).enqueueUniqueWork(NAME, ExistingWorkPolicy.KEEP, builder.build())
            Log.i(TAG, "enqueued")
        }
    }
}
