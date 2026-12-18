package com.example.expense_tracker_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.database.Cursor
import android.provider.Telephony
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone

class MpesaSmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
        val body = messages.joinToString(" ") { it.messageBody ?: "" }
        val sender = messages.firstOrNull()?.originatingAddress ?: "Safaricom"
        val timestamp = messages.firstOrNull()?.timestampMillis ?: System.currentTimeMillis()
        parse(body, sender, timestamp)?.let { addPending(context, it) }
    }

    companion object {
        private const val PREFS = "mpesa_sms_import"
        private const val QUEUE = "pending"
        private const val PROCESSED = "processed"
        private val amountRegex = Regex("(?i)(?:Ksh|KES)\\s*([0-9][0-9,]*(?:\\.[0-9]{1,2})?)")
        private val referenceRegex = Regex("\\b[A-Z][A-Z0-9]{8,11}\\b")
        private val receivedMoneyPattern = Regex(
            "(?i)\\b(?:you|i)\\s+(?:(?:have|has)\\s+|['’]ve\\s+)?" +
                "received\\b|\\breceived\\s+money\\b|\\bcredited\\b|\\bdeposit(?:ed)?\\b"
        )
        private val sentMoneyPattern = Regex(
            "(?i)\\b(?:you\\s+)?(?:have\\s+)?sent\\b|\\bsent\\s+to\\b|" +
                "\\bpaid\\s+to\\b|\\b(?:buy|bought)\\s+goods\\b|\\bpaybill\\b|" +
                "\\b(?:withdraw|withdrew|airtime|transferred|transfer)\\b|" +
                "\\bpayment\\s+to\\b"
        )
        private val balanceInquiryPatterns = listOf(
            Regex(
                "(?i)^\\s*(?:dear\\s+)?(?:customer[, :]\\s*)?your\\s+" +
                    "(?:(?:m[- ]?pesa|mpesa)\\s+)?(?:account\\s+)?balance\\s*" +
                    "(?:is\\b|was\\b|as\\s+at\\b|on\\b|:)"
            ),
            Regex(
                "(?i)^\\s*(?:(?:m[- ]?pesa|mpesa)\\s+)?(?:account\\s+)?" +
                    "balance\\s*(?:is\\b|was\\b|as\\s+at\\b|on\\b|:)"
            ),
            Regex(
                "(?i)\\b(?:balance\\s+(?:enquiry|inquiry|check|request|query)|" +
                    "(?:enquiry|inquiry|check|request)\\s+(?:for|of)\\s+" +
                    "(?:your\\s+)?(?:(?:m[- ]?pesa|mpesa)\\s+)?" +
                    "(?:account\\s+)?balance)\\b"
            )
        )
        private val nonReferenceWords = setOf(
            "CONFIRMED", "TRANSACTION", "SAFARICOM", "MPESA", "M-PESA", "ACCOUNT", "COMPLETED", "SUCCESSFUL", "PAYMENT", "RECEIVED", "SENT"
        )

        fun parse(body: String, sender: String, timestamp: Long): JSONObject? {
            if (!Regex("(?i)m[- ]?pesa|safaricom").containsMatchIn(body)) return null
            if (balanceInquiryPatterns.any { it.containsMatchIn(body) }) return null
            val direction = when { receivedMoneyPattern.containsMatchIn(body) -> "received"; sentMoneyPattern.containsMatchIn(body) -> "sent"; else -> return null }
            val amountMatch = amountRegex.find(body) ?: return null
            val amount = amountMatch.groupValues[1].replace(",", "").toDoubleOrNull() ?: return null
            val reference = findReference(body, amountMatch.range.first) ?: return null
            val json = JSONObject()
            json.put("reference", reference)
            json.put("amount", amount)
            val dateFormat = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
            dateFormat.timeZone = TimeZone.getTimeZone("UTC")
            json.put("date", dateFormat.format(Date(timestamp)))
            json.put("direction", direction)
            json.put("sender", sender)
            json.put("message", body)
            return json
        }

        fun history(context: Context, months: Int): List<Map<String, Any>> {
            require(months in 1..60) { "History range must be between 1 and 60 months." }
            val cutoff = Calendar.getInstance().apply {
                add(Calendar.MONTH, -months)
            }.timeInMillis
            val results = linkedMapOf<String, Map<String, Any>>()
            val projection = arrayOf(
                Telephony.Sms.ADDRESS,
                Telephony.Sms.BODY,
                Telephony.Sms.DATE
            )

            val cursor = context.contentResolver.query(
                Telephony.Sms.CONTENT_URI,
                projection,
                "${Telephony.Sms.DATE} >= ?",
                arrayOf(cutoff.toString()),
                "${Telephony.Sms.DATE} DESC"
            ) ?: throw IllegalStateException("Could not read SMS history.")

            cursor.use { smsCursor: Cursor ->
                val addressColumn = smsCursor.getColumnIndex(Telephony.Sms.ADDRESS)
                val bodyColumn = smsCursor.getColumnIndex(Telephony.Sms.BODY)
                val dateColumn = smsCursor.getColumnIndex(Telephony.Sms.DATE)

                while (smsCursor.moveToNext()) {
                    if (bodyColumn < 0 || dateColumn < 0) continue
                    val body = smsCursor.getString(bodyColumn) ?: continue
                    val sender = if (addressColumn >= 0) {
                        smsCursor.getString(addressColumn) ?: "Safaricom"
                    } else {
                        "Safaricom"
                    }
                    val timestamp = smsCursor.getLong(dateColumn)
                    val parsed = parse(body, sender, timestamp) ?: continue
                    val reference = parsed.optString("reference")
                    if (reference.isNotBlank()) {
                        results[reference] = mapOf(
                            "reference" to reference,
                            "amount" to parsed.getDouble("amount"),
                            "date" to parsed.getString("date"),
                            "direction" to parsed.optString("direction", "unknown"),
                            "sender" to parsed.optString("sender", "Safaricom"),
                            "message" to parsed.optString("message")
                        )
                    }
                }
            }
            return results.values.toList()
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
                            "sender" to item.optString("sender", "Safaricom"),
                            "message" to item.optString("message")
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
