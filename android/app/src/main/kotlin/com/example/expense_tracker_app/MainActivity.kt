package com.example.expense_tracker_app

import android.Manifest
import android.content.pm.PackageManager
import android.os.Bundle
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "expense_tracker_app/mpesa_sms"
    private val requestCode = 4201
    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "isSupported" -> result.success(true)
                "hasPermission" -> result.success(
                    ContextCompat.checkSelfPermission(
                        this,
                        Manifest.permission.RECEIVE_SMS
                    ) == PackageManager.PERMISSION_GRANTED &&
                        ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.READ_SMS
                        ) == PackageManager.PERMISSION_GRANTED
                )
                "requestPermission" -> {
                    val hasReceivePermission = ContextCompat.checkSelfPermission(
                        this, Manifest.permission.RECEIVE_SMS
                    ) == PackageManager.PERMISSION_GRANTED
                    val hasReadPermission = ContextCompat.checkSelfPermission(
                        this, Manifest.permission.READ_SMS
                    ) == PackageManager.PERMISSION_GRANTED
                    if (hasReceivePermission && hasReadPermission) {
                        result.success(true)
                    } else if (pendingPermissionResult != null) {
                        result.error("PERMISSION_REQUEST_IN_PROGRESS",
                            "An SMS permission request is already pending.", null)
                    } else {
                        pendingPermissionResult = result
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(
                                Manifest.permission.RECEIVE_SMS,
                                Manifest.permission.READ_SMS
                            ),
                            requestCode
                        )
                    }
                }
                "getPendingTransactions" -> result.success(MpesaSmsReceiver.pending(this))
                "getHistoricalTransactions" -> {
                    val months = call.argument<Int>("months")
                    if (months == null || months !in 1..60) {
                        result.error(
                            "INVALID_HISTORY_RANGE",
                            "History range must be between 1 and 60 months.",
                            null
                        )
                    } else if (ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.READ_SMS
                        ) != PackageManager.PERMISSION_GRANTED
                    ) {
                        result.error(
                            "SMS_READ_PERMISSION_DENIED",
                            "SMS access is required to sync message history.",
                            null
                        )
                    } else {
                        Thread {
                            try {
                                val transactions =
                                    MpesaSmsReceiver.history(this, months)
                                runOnUiThread { result.success(transactions) }
                            } catch (error: Exception) {
                                runOnUiThread {
                                    result.error(
                                        "HISTORY_SYNC_FAILED",
                                        error.message ?: "Could not sync SMS history.",
                                        null
                                    )
                                }
                            }
                        }.start()
                    }
                }
                "markProcessed" -> {
                    MpesaSmsReceiver.markProcessed(this, call.argument<String>("reference") ?: "")
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != this.requestCode) return
        val granted = grantResults.isNotEmpty() &&
            grantResults.all { it == PackageManager.PERMISSION_GRANTED }
        pendingPermissionResult?.success(granted)
        pendingPermissionResult = null
    }
}
