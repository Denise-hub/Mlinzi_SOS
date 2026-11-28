package com.mlinzi.mlinzi_sos

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

class SafetyAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            "com.mlinzi.mlinzi_sos.CHECK", "com.mlinzi.mlinzi_sos.REMIND" -> notifyArrival(context)
            "com.mlinzi.mlinzi_sos.ESCALATE" -> escalate(context)
            "com.mlinzi.mlinzi_sos.ESCALATE_SIM" -> simFallback(context)
            Intent.ACTION_BOOT_COMPLETED -> SafetyScheduler.restore(context)
        }
    }

    companion object {
        private const val CHANNEL = "mlinzi_safety"

        /** The plan carries the app language; French is the default. */
        private fun english(context: Context): Boolean =
            SafetyScheduler.readPlan(context)?.optString("lang") == "en"

        private fun channelName(en: Boolean) = if (en) "Mlinzi safety check" else "Contrôle Mlinzi"

        fun notifyArrival(context: Context) {
            val plan = SafetyScheduler.readPlan(context) ?: return
            val phase = plan.optString("phase")
            if (phase == "completed" || phase == "escalated") return
            plan.put("phase", "safety")
            SafetyScheduler.writePlan(context, plan)
            val en = plan.optString("lang") == "en"
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= 26) {
                manager.createNotificationChannel(
                    NotificationChannel(CHANNEL, channelName(en), NotificationManager.IMPORTANCE_HIGH),
                )
            }
            val open = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                if (Build.VERSION.SDK_INT >= 23) PendingIntent.FLAG_IMMUTABLE else 0
            val content = PendingIntent.getActivity(context, 21, open, flags)
            val notification = NotificationCompat.Builder(context, CHANNEL)
                .setSmallIcon(android.R.drawable.ic_dialog_alert)
                .setContentTitle("Mlinzi SOS")
                .setContentText(if (en) "Have you arrived safely?" else "Êtes-vous arrivé en sécurité ?")
                .setStyle(
                    NotificationCompat.BigTextStyle().bigText(
                        if (en) {
                            "Have you arrived safely? Open Mlinzi and choose “I am safe” or “I need help”."
                        } else {
                            "Êtes-vous arrivé en sécurité ? Ouvrez Mlinzi et choisissez « Je suis en sécurité » ou « J’ai besoin d’aide »."
                        },
                    ),
                )
                .setContentIntent(content)
                .setAutoCancel(true)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .build()
            manager.notify(42, notification)
        }

        /** How long the gateway gets before the SIM fallback (app closed). */
        private const val GATEWAY_WINDOW_MS = 120_000L

        fun escalate(context: Context) {
            val plan = SafetyScheduler.readPlan(context) ?: return
            val phase = plan.optString("phase")
            if (phase == "completed" || phase == "escalated") return
            if (plan.optBoolean("gateway") && !plan.has("gatewayStartedAt")) {
                // 1. Africa's Talking through the Mlinzi server (internet; Mlinzi pays):
                //    the app's own sending code runs in the background (OverdueWorker).
                // 2. Two minutes later, the SIM only for contacts the server did not take.
                plan.put("gatewayStartedAt", System.currentTimeMillis())
                SafetyScheduler.writePlan(context, plan)
                OverdueWorker.enqueue(context)
                SafetyScheduler.armSimFallback(context, System.currentTimeMillis() + GATEWAY_WINDOW_MS)
                android.util.Log.i(OverdueWorker.TAG, "overdue: gateway first, SIM fallback armed")
                return
            }
            sendSim(context, plan)
        }

        /** Second step of an app-closed overdue alert. The app on screen handles it itself. */
        fun simFallback(context: Context) {
            val plan = SafetyScheduler.readPlan(context) ?: return
            val phase = plan.optString("phase")
            if (phase == "completed" || phase == "escalated") return
            if (MainActivity.visible) return
            sendSim(context, plan)
        }

        private fun sendSim(context: Context, plan: JSONObject) {
            val message = plan.optString("message")
            val covered = mutableSetOf<String>()
            plan.optJSONArray("gatewayCovered")?.let { arr -> for (i in 0 until arr.length()) covered.add(arr.optString(i)) }
            val results = JSONArray()
            var accepted = 0
            for (phone in SafetyScheduler.phones(plan)) {
                if (phone in covered) continue // the gateway took this contact: never text twice
                val error = SmsKit.sendQuiet(context, phone, message)
                val item = JSONObject()
                item.put("phone", phone)
                val ok = error == null
                item.put("ok", ok)
                if (error != null) item.put("error", error)
                if (ok) accepted += 1
                results.put(item)
            }
            if (accepted > 0 || covered.isNotEmpty()) plan.put("phase", "escalated")
            SafetyScheduler.writePlan(context, plan)
            val result = JSONObject()
            result.put("alertId", plan.optString("alertId"))
            result.put("journeyId", plan.optString("journeyId"))
            result.put("message", message)
            result.put("results", results)
            result.put("gatewayCovered", covered.size)
            File(context.filesDir, "mlinzi_native_result.json").writeText(result.toString())
            notifySent(context, accepted, results.length(), covered.size)
        }

        private fun notifySent(context: Context, accepted: Int, total: Int, viaGateway: Int = 0) {
            val en = english(context)
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= 26) {
                val channel = NotificationChannel(CHANNEL, channelName(en), NotificationManager.IMPORTANCE_HIGH)
                manager.createNotificationChannel(channel)
            }
            val text = when {
                viaGateway > 0 && total == 0 -> if (en) {
                    "Africa’s Talking accepted the overdue alert for $viaGateway contact(s). Open Mlinzi to follow delivery."
                } else {
                    "Africa’s Talking a accepté l’alerte de retard pour $viaGateway contact(s). Ouvrez Mlinzi pour suivre la remise."
                }
                total == 0 -> if (en) "No contact to alert." else "Aucun contact à prévenir."
                accepted == 0 -> if (en) {
                    "The SMS could not be sent. Open Mlinzi to try again. No message left the phone."
                } else {
                    "Le SMS n’a pas pu être envoyé. Ouvrez Mlinzi pour réessayer. Aucun message n’est parti."
                }
                else -> if (en) {
                    "The phone accepted the overdue SMS for $accepted contact(s). This is not a delivery receipt."
                } else {
                    "Le téléphone a accepté le SMS pour $accepted contact(s). Ce n’est pas un accusé de livraison."
                }
            }
            val notification = NotificationCompat.Builder(context, CHANNEL)
                .setSmallIcon(android.R.drawable.ic_dialog_alert)
                .setContentTitle("Mlinzi SOS")
                .setContentText(text)
                .setStyle(NotificationCompat.BigTextStyle().bigText(text))
                .setAutoCancel(true)
                .build()
            manager.notify(43, notification)
        }
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            SafetyScheduler.restore(context)
        }
    }
}
