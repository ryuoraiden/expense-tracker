package io.github.ryuoraiden.expense_tracker

import android.Manifest
import android.content.pm.PackageManager
import android.database.ContentObserver
import android.os.Handler
import android.os.Looper
import android.provider.Telephony.Sms
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Reads SMS for the Dart code in lib/sms.dart, which calls it over a MethodChannel. */
class MainActivity : FlutterActivity() {
    private lateinit var channel: MethodChannel

    /** Answers the Dart call that asked for permission, once the user has chosen. */
    private var permissionAnswer: MethodChannel.Result? = null

    /** Tells the Dart code when the phone's messages change. */
    private val messageObserver = object : ContentObserver(Handler(Looper.getMainLooper())) {
        override fun onChange(selfChange: Boolean) {
            channel.invokeMethod("changed", null)
        }
    }
    private var isObserving = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "expense_tracker/sms")
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "hasPermission" -> result.success(hasPermission())
                "askPermission" -> {
                    permissionAnswer = result
                    requestPermissions(arrayOf(Manifest.permission.READ_SMS), 0)
                }
                "read" -> {
                    startObserving()
                    result.success(readSince(call.argument<Number>("since")!!.toLong()))
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        if (isObserving) contentResolver.unregisterContentObserver(messageObserver)
        super.onDestroy()
    }

    private fun hasPermission() =
        checkSelfPermission(Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        permissionAnswer?.success(hasPermission())
        permissionAnswer = null
    }

    private fun startObserving() {
        if (isObserving) return
        contentResolver.registerContentObserver(Sms.CONTENT_URI, true, messageObserver)
        isObserving = true
    }

    /** Messages received after [since], given in milliseconds since 1970. */
    private fun readSince(since: Long): List<Map<String, Any?>> {
        val messages = mutableListOf<Map<String, Any?>>()
        contentResolver.query(
            Sms.Inbox.CONTENT_URI,
            arrayOf(Sms.BODY, Sms.DATE),
            "${Sms.DATE} > ?",
            arrayOf(since.toString()),
            null,
        )?.use { rows ->
            while (rows.moveToNext()) {
                messages += mapOf("body" to rows.getString(0).orEmpty(), "date" to rows.getLong(1))
            }
        }
        return messages
    }
}
