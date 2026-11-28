package com.mlinzi.mlinzi_sos

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.telephony.SmsManager
import android.telephony.SmsMessage
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.concurrent.ConcurrentHashMap

class MlinziBridge : FlutterPlugin, MethodChannel.MethodCallHandler, ActivityAware {
    private lateinit var context: Context
    private lateinit var channel: MethodChannel
    private var activity: Activity? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "com.mlinzi/device")
        channel.setMethodCallHandler(this)
        SmsKit.attach(context)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "firebaseConfigured" -> result.success(firebaseConfigured())
            "sendSms" -> {
                val id = call.argument<String>("id") ?: ""
                val phone = call.argument<String>("phone") ?: ""
                val body = call.argument<String>("body") ?: ""
                result.success(SmsKit.send(context, id, phone, body))
            }
            "openSmsComposer" -> {
                val phones = call.argument<List<*>>("phones").orEmpty().map { it.toString() }
                val body = call.argument<String>("body") ?: ""
                result.success(SmsKit.openComposer(activity ?: context, phones, body))
            }
            "drainReceipts" -> result.success(SmsKit.drain())
            "isEmulator" -> result.success(isEmulator())
            "scheduleSosQueue" -> {
                SosQueueScheduler.schedule(context)
                result.success(true)
            }
            "cancelSosQueue" -> {
                SosQueueScheduler.cancel(context)
                result.success(true)
            }
            "smsReadiness" -> result.success(SmsKit.readiness(context))
            "simInfo" -> result.success(FreeCallBack.simInfo(context))
            "runUssd" -> {
                val code = call.argument<String>("code") ?: ""
                FreeCallBack.run(context, code) { outcome -> result.success(outcome) }
            }
            "scheduleSafety" -> {
                val checkAt = (call.argument<Number>("checkAt") ?: 0).toLong()
                val remindAt = (call.argument<Number>("remindAt") ?: 0).toLong()
                val escalateAt = (call.argument<Number>("escalateAt") ?: 0).toLong()
                SafetyScheduler.schedule(context, checkAt, remindAt, escalateAt)
                result.success(true)
            }
            "cancelSafety" -> {
                SafetyScheduler.cancel(context)
                result.success(true)
            }
            "clearSafetyNotices" -> {
                // The journey is closed: the arrival question and the
                // "contacts alerted" notice no longer apply.
                val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as android.app.NotificationManager
                manager.cancel(42)
                manager.cancel(43)
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    /**
     * True on the Android emulator. Its "mobile network" is simulated: SMS sent
     * from it never reach a real phone and its receipts are fake, so the app
     * must not use or report the SIM route there.
     */
    private fun isEmulator(): Boolean = DeviceKind.isEmulator

    private fun firebaseConfigured(): Boolean {
        return try {
            val id = context.resources.getIdentifier("google_app_id", "string", context.packageName)
            id != 0 && context.getString(id).isNotBlank()
        } catch (_: Exception) {
            false
        }
    }
}

/**
 * True on the Android emulator. Its SIM and "mobile network" are simulated: an
 * SMS or USSD from it never reaches a real phone and its receipts are fake.
 * Every SIM route (SMS, background SMS, composer, USSD) refuses to run there.
 */
object DeviceKind {
    val isEmulator: Boolean by lazy {
        val hw = Build.HARDWARE.lowercase()
        val product = Build.PRODUCT.lowercase()
        val fingerprint = Build.FINGERPRINT.lowercase()
        hw == "ranchu" || hw == "goldfish" ||
            product.startsWith("sdk_gphone") || product.contains("emulator") ||
            fingerprint.startsWith("generic") || fingerprint.contains("/sdk_gphone")
    }
    const val BLOCKED = "emulator_no_sim"
}

object SmsKit {
    private const val SENT = "com.mlinzi.mlinzi_sos.SMS_SENT"
    private const val DELIVERED = "com.mlinzi.mlinzi_sos.SMS_DELIVERED"
    private val receipts = mutableListOf<Map<String, Any?>>()
    private val partsLeft = ConcurrentHashMap<String, Int>()
    // Process-wide guard: the app and the background SOS worker can both try
    // the same delivery row; one SMS per row per minute at most.
    private val lastSend = ConcurrentHashMap<String, Long>()
    private var listening = false

    fun attach(context: Context) {
        if (listening) return
        listening = true
        val sent = object : android.content.BroadcastReceiver() {
            override fun onReceive(ctx: Context, intent: Intent) {
                val id = intent.getStringExtra("id") ?: return
                val ok = resultCode == android.app.Activity.RESULT_OK
                android.util.Log.i("MlinziSms", "SENT receipt id=$id resultCode=$resultCode ok=$ok")
                notePart(id, ok, "sent", resultCode)
            }
        }
        val delivered = object : android.content.BroadcastReceiver() {
            override fun onReceive(ctx: Context, intent: Intent) {
                val id = intent.getStringExtra("id") ?: return
                // The real answer is inside the status-report PDU, not in resultCode.
                // GSM TP-Status: 0x00-0x1F delivered, 0x20-0x3F still trying, >= 0x40 failed.
                val status = reportStatus(intent)
                android.util.Log.i("MlinziSms", "DELIVERY receipt id=$id status=$status resultCode=$resultCode")
                if (status in 0x20..0x3F) return
                val ok = if (status >= 0) status < 0x20 else resultCode == android.app.Activity.RESULT_OK
                val code = if (status >= 0) "status_$status" else "$resultCode"
                synchronized(receipts) {
                    receipts.add(
                        mapOf(
                            "id" to id,
                            "kind" to "delivered",
                            "ok" to ok,
                            "error" to if (ok) null else "delivery_$code",
                        ),
                    )
                }
            }
        }
        val sentFilter = android.content.IntentFilter(SENT)
        val deliveredFilter = android.content.IntentFilter(DELIVERED)
        if (Build.VERSION.SDK_INT >= 33) {
            context.registerReceiver(sent, sentFilter, Context.RECEIVER_NOT_EXPORTED)
            context.registerReceiver(delivered, deliveredFilter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            context.registerReceiver(sent, sentFilter)
            context.registerReceiver(delivered, deliveredFilter)
        }
    }

    fun openComposer(context: Context, phones: List<String>, body: String): Map<String, Any?> {
        if (DeviceKind.isEmulator) {
            android.util.Log.w("MlinziSms", "composer refused: emulator (simulated SIM)")
            return mapOf("opened" to false, "sent" to false, "error" to DeviceKind.BLOCKED)
        }
        val cleaned = phones.map { it.trim() }.filter { it.isNotEmpty() }
        if (cleaned.isEmpty() || body.isBlank()) {
            return mapOf("opened" to false, "sent" to false, "error" to "empty")
        }
        val address = cleaned.joinToString(";")
        val encoded = Uri.encode(body)
        val attempts = listOf(
            Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:$address")).apply {
                putExtra("sms_body", body)
                putExtra("address", address)
            },
            Intent(Intent.ACTION_VIEW, Uri.parse("sms:$address?body=$encoded")),
        )
        for (intent in attempts) {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            try {
                context.startActivity(intent)
                return mapOf("opened" to true, "sent" to false)
            } catch (_: ActivityNotFoundException) {
                continue
            } catch (error: Exception) {
                return mapOf("opened" to false, "sent" to false, "error" to (error.message ?: "no_sms_app"))
            }
        }
        return mapOf("opened" to false, "sent" to false, "error" to "no_sms_app")
    }

    fun send(context: Context, id: String, phone: String, body: String): Map<String, Any?> {
        if (DeviceKind.isEmulator) {
            android.util.Log.w("MlinziSms", "send refused: emulator (simulated SIM) id=$id")
            return mapOf("ok" to false, "error" to DeviceKind.BLOCKED)
        }
        if (phone.isBlank() || body.isBlank()) {
            return mapOf("ok" to false, "error" to "empty")
        }
        val granted = context.checkSelfPermission(Manifest.permission.SEND_SMS) == PackageManager.PERMISSION_GRANTED
        if (!granted) {
            android.util.Log.w("MlinziSms", "send refused: SEND_SMS permission not granted")
            return mapOf("ok" to false, "error" to "permission")
        }
        if (!anySimReady(context)) {
            android.util.Log.w("MlinziSms", "send refused: no SIM ready")
            return mapOf("ok" to false, "error" to "no_sim")
        }
        val now = System.currentTimeMillis()
        val previous = lastSend[id]
        if (previous != null && now - previous < 60_000) {
            android.util.Log.i("MlinziSms", "skip duplicate send id=$id (${now - previous} ms after the last)")
            return mapOf("ok" to true, "deduped" to true)
        }
        lastSend[id] = now
        return try {
            val subId = pickSubscription(context)
            val manager = manager(context, subId)
            val parts = manager.divideMessage(body)
            val sentIntents = ArrayList<PendingIntent>()
            val deliveredIntents = ArrayList<PendingIntent>()
            parts.forEachIndexed { index, _ ->
                sentIntents.add(pending(context, SENT, "$id:$index", id))
                deliveredIntents.add(pending(context, DELIVERED, "$id:d:$index", id))
            }
            partsLeft[id] = parts.size
            android.util.Log.i("MlinziSms", "handing SMS id=$id to=${phone.take(6)}*** parts=${parts.size} chars=${body.length} subId=${subId ?: -1} defaultSmsSub=${SmsManager.getDefaultSmsSubscriptionId()}")
            manager.sendMultipartTextMessage(phone, null, parts, sentIntents, deliveredIntents)
            mapOf("ok" to true, "subId" to (subId ?: -1), "parts" to parts.size)
        } catch (error: Exception) {
            android.util.Log.e("MlinziSms", "send threw: ${error.javaClass.simpleName}: ${error.message}")
            mapOf("ok" to false, "error" to (error.message ?: "send_failed"))
        }
    }

    fun sendQuiet(context: Context, phone: String, body: String): String? {
        if (DeviceKind.isEmulator) {
            android.util.Log.w("MlinziSms", "background send refused: emulator (simulated SIM)")
            return DeviceKind.BLOCKED
        }
        val granted = context.checkSelfPermission(Manifest.permission.SEND_SMS) == PackageManager.PERMISSION_GRANTED
        if (!granted) return "permission"
        return try {
            val manager = manager(context, pickSubscription(context))
            val parts = manager.divideMessage(body)
            manager.sendMultipartTextMessage(phone, null, parts, null, null)
            null
        } catch (error: Exception) {
            error.message ?: "send_failed"
        }
    }

    fun drain(): List<Map<String, Any?>> {
        synchronized(receipts) {
            val copy = receipts.toList()
            receipts.clear()
            return copy
        }
    }

    private fun notePart(id: String, ok: Boolean, kind: String, code: Int) {
        if (!ok) {
            synchronized(receipts) {
                receipts.add(mapOf("id" to id, "kind" to kind, "ok" to false, "error" to "result_$code"))
            }
            partsLeft.remove(id)
            return
        }
        val left = (partsLeft[id] ?: 1) - 1
        if (left <= 0) {
            partsLeft.remove(id)
            synchronized(receipts) {
                receipts.add(mapOf("id" to id, "kind" to kind, "ok" to true, "error" to null))
            }
        } else {
            partsLeft[id] = left
        }
    }

    private fun pending(context: Context, action: String, requestKey: String, id: String): PendingIntent {
        val intent = Intent(action).setPackage(context.packageName)
        intent.putExtra("id", id)
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= 23) PendingIntent.FLAG_IMMUTABLE else 0
        return PendingIntent.getBroadcast(context, requestKey.hashCode(), intent, flags)
    }

    /**
     * Picks the SIM that sends the SMS. On dual-SIM phones the default SMS SIM is
     * often "ask every time" (no default), and a background send on that default
     * fails silently, so fall back to the first active SIM.
     */
    fun pickSubscription(context: Context): Int? {
        val preferred = SmsManager.getDefaultSmsSubscriptionId()
        if (preferred != SubscriptionManager.INVALID_SUBSCRIPTION_ID) return preferred
        val phoneState = context.checkSelfPermission(Manifest.permission.READ_PHONE_STATE) == PackageManager.PERMISSION_GRANTED
        if (!phoneState) return null
        return try {
            val subs = context.getSystemService(SubscriptionManager::class.java)
            subs?.activeSubscriptionInfoList?.firstOrNull()?.subscriptionId
        } catch (_: SecurityException) {
            null
        }
    }

    private fun anySimReady(context: Context): Boolean {
        val telephony = context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager ?: return true
        return try {
            if (Build.VERSION.SDK_INT >= 26) {
                val slots = if (Build.VERSION.SDK_INT >= 30) telephony.activeModemCount else @Suppress("DEPRECATION") telephony.phoneCount
                (0 until maxOf(slots, 1)).any { telephony.getSimState(it) == TelephonyManager.SIM_STATE_READY }
            } else {
                telephony.simState == TelephonyManager.SIM_STATE_READY
            }
        } catch (_: Exception) {
            true
        }
    }

    fun readiness(context: Context): Map<String, Any?> {
        val sms = context.checkSelfPermission(Manifest.permission.SEND_SMS) == PackageManager.PERMISSION_GRANTED
        val phoneState = context.checkSelfPermission(Manifest.permission.READ_PHONE_STATE) == PackageManager.PERMISSION_GRANTED
        return mapOf(
            "smsPermission" to sms,
            "phoneState" to phoneState,
            "simReady" to anySimReady(context),
            "defaultSmsSub" to SmsManager.getDefaultSmsSubscriptionId(),
            "chosenSub" to (pickSubscription(context) ?: -1),
        )
    }

    private fun reportStatus(intent: Intent): Int {
        val pdu = intent.getByteArrayExtra("pdu") ?: return -1
        return try {
            val format = intent.getStringExtra("format")
            val message = if (format != null) SmsMessage.createFromPdu(pdu, format) else @Suppress("DEPRECATION") SmsMessage.createFromPdu(pdu)
            val raw = message?.status ?: return -1
            // CDMA reports carry the status in the upper bits; 0 still means delivered.
            if (format == "3gpp2") (if (raw == 0) 0 else 0x40) else raw
        } catch (_: Exception) {
            -1
        }
    }

    private fun manager(context: Context, subId: Int?): SmsManager {
        return if (Build.VERSION.SDK_INT >= 31) {
            val base = context.getSystemService(SmsManager::class.java)
            if (subId != null) base.createForSubscriptionId(subId) else base
        } else {
            @Suppress("DEPRECATION")
            if (subId != null) SmsManager.getSmsManagerForSubscriptionId(subId) else SmsManager.getDefault()
        }
    }
}

object SafetyScheduler {
    private const val CHECK = "com.mlinzi.mlinzi_sos.CHECK"
    private const val REMIND = "com.mlinzi.mlinzi_sos.REMIND"
    private const val ESCALATE = "com.mlinzi.mlinzi_sos.ESCALATE"
    private const val ESCALATE_SIM = "com.mlinzi.mlinzi_sos.ESCALATE_SIM"

    fun schedule(context: Context, checkAt: Long, remindAt: Long, escalateAt: Long) {
        val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        arm(context, alarm, CHECK, checkAt, 11)
        arm(context, alarm, REMIND, remindAt, 12)
        arm(context, alarm, ESCALATE, escalateAt, 13)
    }

    fun cancel(context: Context) {
        val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarm.cancel(pending(context, CHECK, 11))
        alarm.cancel(pending(context, REMIND, 12))
        alarm.cancel(pending(context, ESCALATE, 13))
        alarm.cancel(pending(context, ESCALATE_SIM, 14))
    }

    /** SIM fallback of an app-closed overdue alert, if the gateway has not taken everyone. */
    fun armSimFallback(context: Context, at: Long) {
        val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        arm(context, alarm, ESCALATE_SIM, at, 14)
    }

    fun restore(context: Context) {
        val plan = readPlan(context) ?: return
        val phase = plan.optString("phase")
        if (phase == "completed" || phase == "escalated") return
        val now = System.currentTimeMillis()
        val escalateAt = plan.optLong("escalateAt")
        if (escalateAt in 1..now) {
            SafetyAlarmReceiver.escalate(context)
            return
        }
        schedule(
            context,
            plan.optLong("checkAt"),
            plan.optLong("remindAt"),
            escalateAt,
        )
    }

    private fun arm(context: Context, alarm: AlarmManager, action: String, at: Long, code: Int) {
        if (at <= 0) return
        val intent = pending(context, action, code)
        val canExact = if (Build.VERSION.SDK_INT >= 31) alarm.canScheduleExactAlarms() else true
        if (canExact) {
            alarm.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
        } else {
            alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
        }
    }

    private fun pending(context: Context, action: String, code: Int): PendingIntent {
        val intent = Intent(context, SafetyAlarmReceiver::class.java).setAction(action)
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= 23) PendingIntent.FLAG_IMMUTABLE else 0
        return PendingIntent.getBroadcast(context, code, intent, flags)
    }

    fun readPlan(context: Context): JSONObject? {
        val file = File(context.filesDir, "mlinzi_safety.json")
        if (!file.exists()) return null
        return try {
            JSONObject(file.readText())
        } catch (_: Exception) {
            null
        }
    }

    fun writePlan(context: Context, plan: JSONObject) {
        File(context.filesDir, "mlinzi_safety.json").writeText(plan.toString())
    }

    fun phones(plan: JSONObject): List<String> {
        val array = plan.optJSONArray("phones") ?: JSONArray()
        return List(array.length()) { index -> array.optString(index) }.filter { it.isNotBlank() }
    }
}


/**
 * Runs one single-step USSD request on the SIM chosen for SMS, in the
 * background (Android 8+, CALL_PHONE). Which code to run, per country and
 * operator, is decided on the Dart side (country_channels.dart), so adding a
 * network is a data change, not native code. Multi-step USSD menus cannot be
 * driven this way, by Android design.
 */
object FreeCallBack {
    fun simInfo(context: Context): Map<String, Any?> {
        val base = context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
            ?: return mapOf("mccMnc" to "", "country" to "")
        val subId = SmsKit.pickSubscription(context)
        val telephony = if (subId != null && Build.VERSION.SDK_INT >= 24) base.createForSubscriptionId(subId) else base
        return mapOf(
            "mccMnc" to (telephony.simOperator ?: ""),
            "country" to (telephony.simCountryIso ?: ""),
            "operator" to (telephony.simOperatorName ?: ""),
        )
    }

    fun run(context: Context, code: String, done: (Map<String, Any?>) -> Unit) {
        if (DeviceKind.isEmulator) {
            android.util.Log.w("MlinziSms", "USSD refused: emulator (simulated network)")
            done(mapOf("ok" to false, "error" to DeviceKind.BLOCKED))
            return
        }
        val main = android.os.Handler(android.os.Looper.getMainLooper())
        var finished = false
        fun finish(outcome: Map<String, Any?>) {
            main.post {
                if (!finished) {
                    finished = true
                    done(outcome)
                }
            }
        }
        if (Build.VERSION.SDK_INT < 26) return finish(mapOf("ok" to false, "error" to "unsupported_android"))
        if (code.isBlank()) return finish(mapOf("ok" to false, "error" to "no_code"))
        if (context.checkSelfPermission(Manifest.permission.CALL_PHONE) != PackageManager.PERMISSION_GRANTED) {
            return finish(mapOf("ok" to false, "error" to "permission"))
        }
        val base = context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
            ?: return finish(mapOf("ok" to false, "error" to "no_telephony"))
        val subId = SmsKit.pickSubscription(context)
        val telephony = if (subId != null) base.createForSubscriptionId(subId) else base
        try {
            telephony.sendUssdRequest(
                code,
                object : TelephonyManager.UssdResponseCallback() {
                    override fun onReceiveUssdResponse(t: TelephonyManager, request: String, response: CharSequence) {
                        finish(mapOf("ok" to true, "response" to response.toString()))
                    }

                    override fun onReceiveUssdResponseFailed(t: TelephonyManager, request: String, failureCode: Int) {
                        finish(mapOf("ok" to false, "error" to "ussd_$failureCode"))
                    }
                },
                main,
            )
            main.postDelayed({ finish(mapOf("ok" to false, "error" to "ussd_timeout")) }, 30000)
        } catch (error: Exception) {
            finish(mapOf("ok" to false, "error" to (error.message ?: "ussd_failed")))
        }
    }
}
