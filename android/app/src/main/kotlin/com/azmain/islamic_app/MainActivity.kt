package com.azmain.islamic_app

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
    private val compass by lazy { Compass(this) }
    private var backupReply: MethodChannel.Result? = null
    private var pendingBackupJson: String? = null
    private val feedbackChannel = "com.azmain.islamic_app/feedback"
    private val startupChannel = "com.azmain.islamic_app/startup"
    private var toneGenerator: ToneGenerator? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
            if(call.method == "update") {
                getSharedPreferences("noori_widget",0).edit().putString("data",call.arguments as String).apply()
                PrayerWidget.refresh(this)
                result.success(null)
            } else result.notImplemented()
        }
        io.flutter.plugin.common.EventChannel(flutterEngine.dartExecutor.binaryMessenger, "noori/heading").setStreamHandler(compass)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger,"noori/location").setMethodCallHandler { call, result ->
            when (call.method) {
                "request" -> {
                    if (checkSelfPermission(android.Manifest.permission.ACCESS_FINE_LOCATION) != android.content.pm.PackageManager.PERMISSION_GRANTED) {
                        requestPermissions(arrayOf(android.Manifest.permission.ACCESS_FINE_LOCATION,android.Manifest.permission.ACCESS_COARSE_LOCATION),712)
                    }
                    result.success(null)
                }
                "settings" -> {
                    startActivity(android.content.Intent(android.provider.Settings.ACTION_LOCATION_SOURCE_SETTINGS))
                    result.success(null)
                }
                "permissions" -> {
                    startActivity(android.content.Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS, android.net.Uri.parse("package:$packageName")))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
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
        try{
            if(requestCode==713){
                val stream=contentResolver.openOutputStream(data.data!!) ?: error("Cannot write backup")
                stream.bufferedWriter(Charsets.UTF_8).use{it.write(pendingBackupJson ?: error("Backup expired"))}
                pending.success(true)
            }else{
                val text=contentResolver.openInputStream(data.data!!)!!.bufferedReader(Charsets.UTF_8).use{it.readText()}
                pending.success(text)
            }
        }catch(e:Exception){pending.error("document_error",e.message,null)}
        finally{pendingBackupJson=null}
    }

    override fun onRequestPermissionsResult(requestCode:Int,permissions:Array<out String>,grantResults:IntArray){
        super.onRequestPermissionsResult(requestCode,permissions,grantResults)
        if(requestCode==712)compass.onPermissionResult(grantResults.firstOrNull()==android.content.pm.PackageManager.PERMISSION_GRANTED)
    }

    override fun onDestroy() {
        compass.onCancel(null)
        toneGenerator?.release()
        toneGenerator = null
        super.onDestroy()
    }
}
