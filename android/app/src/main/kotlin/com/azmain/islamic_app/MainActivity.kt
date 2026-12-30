package com.azmain.islamic_app

import com.android.installreferrer.api.InstallReferrerClient
import com.android.installreferrer.api.InstallReferrerStateListener
import android.content.Context
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var contentChannel: MethodChannel? = null

    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action == android.content.Intent.ACTION_VIEW) {
            contentChannel?.invokeMethod("pending", null)
        }
    }

    // Store one coarse campaign label locally. Never persist raw referrer URLs,
    // user identifiers, or the shared religious content.
    private fun readCampaign() {
        val pref = getSharedPreferences("noori_source", MODE_PRIVATE)
        if (pref.getBoolean("checked", false)) return
        val client = InstallReferrerClient.newBuilder(applicationContext).build()
        val handler = android.os.Handler(android.os.Looper.getMainLooper())
        val close = Runnable { runCatching { client.endConnection() } }
        handler.postDelayed(close, 10000)
        runCatching {
            client.startConnection(object : InstallReferrerStateListener {
                override fun onInstallReferrerSetupFinished(code: Int) {
                    try {
                        if (code != InstallReferrerClient.InstallReferrerResponse.OK) return
                        val raw = client.installReferrer.installReferrer
                        val fields = android.net.Uri.parse("https://localhost/?$raw")
                        val label = fields.getQueryParameter("utm_campaign")
                        val edit = pref.edit().putBoolean("checked", true)
                        if (fields.getQueryParameter("utm_source") == "noori" &&
                            label != null && Regex("[A-Za-z0-9_-]{1,48}").matches(label)) {
                            edit.putString("campaign", label)
                        }
                        edit.apply()
                    } catch (_: Exception) {
                        // Offline Play Store. Retry on a future launch.
                    } finally {
                        handler.removeCallbacks(close)
                        close.run()
                    }
                }
                override fun onInstallReferrerServiceDisconnected() {
                    handler.removeCallbacks(close)
                    close.run()
                }
            })
        }.onFailure { handler.removeCallbacks(close); close.run() }
    }

    private var backupReply: MethodChannel.Result? = null
    private var pendingBackupJson: String? = null
    private val feedbackChannel = "com.azmain.islamic_app/feedback"
    private val startupChannel = "com.azmain.islamic_app/startup"
    private var toneGenerator: ToneGenerator? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        contentChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "noori/content")
        contentChannel?.setMethodCallHandler { call, result ->
            if (call.method == "campaign") {
                runCatching { readCampaign() }
                result.success(null)
            } else if (call.method == "take") {
                val url = if (intent.action == android.content.Intent.ACTION_VIEW) intent.dataString else null
                if (url != null) intent.data = null
                result.success(url)
            } else result.notImplemented()
        }
        NooriRefreshJob.install(this)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "noori/device", io.flutter.plugin.common.StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue()).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "seal", "open" -> {
                        val payload = requireNotNull(call.argument<ByteArray>("data"))
                        val pass = requireNotNull(call.argument<String>("pass")).toCharArray()
                        result.success(BackupProtection.protect(payload, pass, call.method == "seal"))
                    }
                    "exits" -> {
                        if (Build.VERSION.SDK_INT >= 30) {
                            val manager = requireNotNull(getSystemService(android.app.ActivityManager::class.java))
                            val history = manager.getHistoricalProcessExitReasons(packageName, 0, 30)
                            result.success(mapOf(
                                "crashes" to history.count { it.reason == android.app.ApplicationExitInfo.REASON_CRASH ||
                                    it.reason == android.app.ApplicationExitInfo.REASON_CRASH_NATIVE },
                                "anrs" to history.count { it.reason == android.app.ApplicationExitInfo.REASON_ANR },
                                "samples" to history.size))
                        } else result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (_: java.security.NoSuchAlgorithmException) {
                result.error("unsupported", "Device does not support protected backups", null)
            } catch (_: Exception) {
                result.error("operation_failed", "Cannot complete operation", null)
            }
        }
        MethodChannel(messenger, "noori/network").setMethodCallHandler { call, result ->
            if (call.method != "wifi") result.notImplemented()
            else {
                val cm = getSystemService(android.content.Context.CONNECTIVITY_SERVICE) as android.net.ConnectivityManager
                val caps = cm.getNetworkCapabilities(cm.activeNetwork)
                result.success(caps?.hasTransport(android.net.NetworkCapabilities.TRANSPORT_WIFI) == true)
            }
        }
        MethodChannel(messenger,"noori/alerts").setMethodCallHandler { call, result ->
            if (call.method == "settings") {
                try {
                    val intent = if (Build.VERSION.SDK_INT >= 26) android.content.Intent(
                        android.provider.Settings.ACTION_APP_NOTIFICATION_SETTINGS
                    ).putExtra(android.provider.Settings.EXTRA_APP_PACKAGE, packageName)
                    else android.content.Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        android.net.Uri.parse("package:$packageName"))
                    startActivity(intent)
                    result.success(null)
                } catch (_: Exception) { result.error("settings","Cannot open notification settings",null) }
            } else result.notImplemented()
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger,"noori/backup").setMethodCallHandler { call, result ->
            if(backupReply!=null){ result.error("busy","A document picker is already open",null); return@setMethodCallHandler }
            backupReply=result
            when(call.method){
                "save" -> {
                    pendingBackupJson=call.arguments as? String
                    if(pendingBackupJson==null){backupReply=null;result.error("invalid","Backup is empty",null)}
                    else startActivityForResult(android.content.Intent(android.content.Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(android.content.Intent.CATEGORY_OPENABLE)
                        type="application/json"
                        putExtra(android.content.Intent.EXTRA_TITLE,"Noori-Backup.json")
                    },713)
                }
                "restore" -> startActivityForResult(android.content.Intent(android.content.Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(android.content.Intent.CATEGORY_OPENABLE)
                    type="application/json"
                },714)
                else->{backupReply=null;result.notImplemented()}
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger,"noori/widget").setMethodCallHandler { call, result ->
            if(call.method == "synced") {
                getSharedPreferences("noori_widget",0).edit().putLong("lastSync",System.currentTimeMillis()).apply()
                result.success(null)
            } else if(call.method == "progress") {
                val prefs = getSharedPreferences("noori_widget",0)
                val data = prefs.getString("data", null)
                if (data != null) {
                    val payload = org.json.JSONObject(data).put("quran", call.arguments as String)
                    prefs.edit().putString("data", payload.toString()).apply()
                    PrayerWidget.refresh(this)
                }
                result.success(null)
            } else if(call.method == "update") {
                getSharedPreferences("noori_widget",0).edit().putString("data",call.arguments as String).apply()
                PrayerWidget.refresh(this)
                result.success(null)
            } else result.notImplemented()
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            startupChannel,
        ).setMethodCallHandler { call, result ->
            if (call.method == "isFreshInstall") {
                result.success(isFreshInstall())
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            feedbackChannel,
        ).setMethodCallHandler { call, result ->
            if (call.method != "playFeedback") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val sound = call.argument<Boolean>("sound") ?: false
            val vibration = call.argument<Boolean>("vibration") ?: false
            val strong = call.argument<Boolean>("strong") ?: false

            try {
                if (sound) playTasbihSound()
                if (vibration) vibrateForTasbih(strong)
                result.success(true)
            } catch (error: Exception) {
                result.error(
                    "FEEDBACK_FAILED",
                    error.message ?: "Could not play Tasbih feedback",
                    null,
                )
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun isFreshInstall(): Boolean {
        return try {
            val info = packageManager.getPackageInfo(packageName, 0)
            info.firstInstallTime > 0L && info.firstInstallTime == info.lastUpdateTime
        } catch (_: android.content.pm.PackageManager.NameNotFoundException) {
            false
        }
    }

    private fun playTasbihSound() {
        val generator = toneGenerator ?: ToneGenerator(AudioManager.STREAM_MUSIC, 80)
            .also { toneGenerator = it }

        // Use the media stream so the phone's normal media volume controls it.
        generator.startTone(ToneGenerator.TONE_PROP_BEEP, 95)
    }

    @Suppress("DEPRECATION")
    private fun vibrateForTasbih(strong: Boolean) {
        val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator ?: return
        if (!vibrator.hasVibrator()) return

        val durationMs = if (strong) 120L else 42L
        val amplitude = if (strong) 220 else 125

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(
                VibrationEffect.createOneShot(
                    durationMs,
                    amplitude,
                ),
            )
        } else {
            vibrator.vibrate(durationMs)
        }
    }

    @Deprecated("Compatibility with Android document picker")
    override fun onActivityResult(requestCode:Int,resultCode:Int,data:android.content.Intent?){
        super.onActivityResult(requestCode,resultCode,data)
        if(requestCode==712)return
        if(requestCode !in 713..714)return
        val pending=backupReply ?: return
        backupReply=null
        if(resultCode!=android.app.Activity.RESULT_OK||data?.data==null){pending.success(null);pendingBackupJson=null;return}
        val uri = data.data ?: return pending.success(null)
        val payload = pendingBackupJson
        pendingBackupJson = null
        kotlin.concurrent.thread(name="noori-document") {
            try {
                val value: Any = if (requestCode == 713) {
                    val stream = contentResolver.openOutputStream(uri,"wt") ?: error("Cannot write backup")
                    stream.bufferedWriter(Charsets.UTF_8).use { it.write(requireNotNull(payload)) }
                    true
                } else {
                    val stream = contentResolver.openInputStream(uri) ?: error("Cannot read backup")
                    stream.bufferedReader(Charsets.UTF_8).use { reader ->
                        val buffer = CharArray(8192)
                        val out = StringBuilder()
                        while (true) {
                            val n = reader.read(buffer)
                            if (n < 0) break
                            require(out.length + n <= 28 * 1024 * 1024)
                            out.append(buffer,0,n)
                        }
                        out.toString()
                    }
                }
                runOnUiThread { pending.success(value) }
            } catch (_: Exception) {
                runOnUiThread { pending.error("document_error", "Could not access backup file", null) }
            }
        }
    }

    override fun onDestroy() {
        toneGenerator?.release()
        toneGenerator = null
        super.onDestroy()
    }
}
