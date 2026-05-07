package com.moneytracker.money_tracker

import android.database.Cursor
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

class MainActivity : FlutterActivity() {

    private val SMS_CHANNEL = "com.moneytracker.money_tracker/sms"

    // Known bank SMS sender addresses (short codes and full numbers)
    private val BANK_SENDERS = setOf(
        "HDFCBK", "HDFCBANK", "ICICIBK", "ICICIBANK",
        "SBIALRT", "SBIINB", "AXISBK", "AXISBANK",
        "KOTAKBK", "YESBANK", "PAYTM", "GPAY",
        "INDBNK", "PNBSMS", "BOIIND", "CANBNK",
        "SCBANK", "CITIBNK", "HSBCBK", "RBLBNK",
        "IDFCBK", "AUBANK", "FEDERALBNK", "KVBBANK",
    )

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SMS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getBankSms" -> {
                        val maxCount = call.argument<Int>("maxCount") ?: 200
                        try {
                            val messages = readBankSms(maxCount)
                            result.success(messages)
                        } catch (e: SecurityException) {
                            result.error("PERMISSION_DENIED", "READ_SMS permission not granted", null)
                        } catch (e: Exception) {
                            result.error("SMS_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun readBankSms(maxCount: Int): List<Map<String, Any?>> {
        val messages = mutableListOf<Map<String, Any?>>()
        val thirtyDaysAgo = Calendar.getInstance().apply {
            add(Calendar.DAY_OF_YEAR, -30)
        }.timeInMillis

        val uri: Uri = Uri.parse("content://sms/inbox")
        val projection = arrayOf("_id", "address", "body", "date")
        val selection = "date > ?"
        val selectionArgs = arrayOf(thirtyDaysAgo.toString())
        val sortOrder = "date DESC LIMIT $maxCount"

        val cursor: Cursor? = contentResolver.query(uri, projection, selection, selectionArgs, sortOrder)
        cursor?.use {
            val addressIdx = it.getColumnIndex("address")
            val bodyIdx = it.getColumnIndex("body")
            val dateIdx = it.getColumnIndex("date")

            while (it.moveToNext()) {
                val address = it.getString(addressIdx) ?: continue
                val body = it.getString(bodyIdx) ?: continue
                val date = it.getLong(dateIdx)

                if (isBankSender(address) && isTransactionSms(body)) {
                    messages.add(
                        mapOf(
                            "address" to address,
                            "body" to body,
                            "date" to date,
                        )
                    )
                }
            }
        }
        return messages
    }

    private fun isBankSender(address: String): Boolean {
        val upper = address.uppercase().trim()
        return BANK_SENDERS.any { upper.contains(it) } ||
                upper.matches(Regex("^[A-Z]{2}-[A-Z0-9]+$")) // standard bank format: XX-HDFCBK
    }

    private fun isTransactionSms(body: String): Boolean {
        val lower = body.lowercase()
        return (lower.contains("debited") || lower.contains("credited") ||
                lower.contains("spent") || lower.contains("withdrawn") ||
                lower.contains("payment") || lower.contains("transferred")) &&
               (lower.contains("rs.") || lower.contains("inr") || lower.contains("₹"))
    }
}
