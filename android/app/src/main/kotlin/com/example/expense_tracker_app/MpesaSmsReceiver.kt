package com.example.expense_tracker_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class MpesaSmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
        val body = messages.joinToString(" ") { it.messageBody ?: "" }
        val sender = messages.firstOrNull()?.originatingAddress ?: "Safaricom"
        parse(body, sender, System.currentTimeMillis())?.let { addPending(context, it) }
    }

    companion object {
        private const val PREFS = "mpesa_sms_import"
        private const val QUEUE = "pending"
        private const val PROCESSED = "processed"
        private val amountRegex = Regex("(?i)(?:Ksh|KES)\\s*([0-9][0-9,]*(?:\\.[0-9]{1,2})?)")
        private val referenceRegex = Regex("\\b[A-Z][A-Z0-9]{8,11}\\b")
        private val nonReferenceWords = setOf(
            "CONFIRMED", "TRANSACTION", "SAFARICOM", "MPESA", "M-PESA", "ACCOUNT", "COMPLETED", "SUCCESSFUL", "PAYMENT", "RECEIVED", "SENT"
        )

        fun parse(body: String, sender: String, timestamp: Long): JSONObject? {
            if (!Regex("(?i)m[- ]?pesa|safaricom").containsMatchIn(body)) return null
            val amountMatch = amountRegex.find(body) ?: return null
            val amount = amountMatch.groupValues[1].replace(",", "").toDoubleOrNull() ?: return null
            val reference = findReference(body, amountMatch.range.first) ?: return null
            val direction = when {
                Regex("(?i)received|credited|deposit").containsMatchIn(body) -> "received"
                Regex("(?i)sent|paid|buy goods|paybill|withdraw|airtime").containsMatchIn(body) -> "sent"
                else -> "unknown"
            }
            val json = JSONObject()
            json.put("reference", reference)
            json.put("amount", amount)
            json.put("date", SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US).format(Date(timestamp)))
            json.put("direction", direction)
            json.put("sender", sender)
            return json
        }

        private fun findReference(body: String, amountStart: Int): String? {
            val beforeAmount = body.substring(0, amountStart)
            val candidates = sequenceOf(beforeAmount, body)
                .flatMap { text -> referenceRegex.findAll(text).map { it.value } }
            return candidates.firstOrNull { token ->
                token !in nonReferenceWords &&
                    token.count { it.isDigit() } >= 2 &&
                    token.any { it.isLetter() }
            }
        }

        private fun readArray(prefs: android.content.SharedPreferences, key: String): JSONArray {
            return try {
                JSONArray(prefs.getString(key, "[]"))
            } catch (_: Exception) {
                prefs.edit().remove(key).apply()
                JSONArray()
            }
        }

        fun pending(context: Context): List<Map<String, Any>> {
            val array =
                readArray(context.getSharedPreferences(PREFS, Context.MODE_PRIVATE), QUEUE)
            val result = mutableListOf<Map<String, Any>>()
            for (i in 0 until array.length()) {
                try {
                    val item = array.getJSONObject(i)
                    result.add(
                        mapOf(
                            "reference" to item.getString("reference"),
                            "amount" to item.getDouble("amount"),
                            "date" to item.getString("date"),
                            "direction" to item.optString("direction", "unknown"),
                            "sender" to item.optString("sender", "Safaricom")
                        )
                    )
                } catch (_: Exception) {
                    // Ignore malformed entries and keep valid SMS records available.
                }
            }
            return result
        }

        fun markProcessed(context: Context, reference: String) {
            if (reference.isBlank()) return
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val pending = readArray(prefs, QUEUE)
            val remaining = JSONArray()
            for (i in 0 until pending.length()) {
                val item = pending.optJSONObject(i) ?: continue
                if (item.optString("reference") != reference) remaining.put(item)
            }
            val processed = readArray(prefs, PROCESSED)
            val recent = mutableListOf<String>()
            for (i in 0 until processed.length()) {
                val value = processed.optString(i)
                if (value.isNotBlank() && value != reference) recent.add(value)
            }
            recent.add(reference)
            val trimmed = recent.takeLast(500)
            val compactProcessed = JSONArray()
            trimmed.forEach { compactProcessed.put(it) }
            prefs.edit().putString(QUEUE, remaining.toString())
                .putString(PROCESSED, compactProcessed.toString()).apply()
        }

        private fun addPending(context: Context, item: JSONObject) {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val processed = readArray(prefs, PROCESSED); val reference = item.getString("reference")
            for (i in 0 until processed.length()) if (processed.optString(i) == reference) return
            val pending = readArray(prefs, QUEUE)
            for (i in 0 until pending.length()) {
                val pendingItem = pending.optJSONObject(i) ?: continue
                if (pendingItem.optString("reference") == reference) return
            }
            pending.put(item); prefs.edit().putString(QUEUE, pending.toString()).apply()
        }
    }
}
