package com.azmain.islamic_app

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.TimeUnit

/** Refresh well before expiry. Android may defer the job in Doze. */
class NooriRefreshJob : JobService() {
    companion object {
        private const val JOB = 40732
        private val day = TimeUnit.DAYS.toMillis(1)
        fun install(context: Context) {
            runCatching {
                val scheduler=context.getSystemService(Context.JOB_SCHEDULER_SERVICE) as? JobScheduler ?: return
                if (scheduler.allPendingJobs.none { it.id == JOB }) {
                    scheduler.schedule(JobInfo.Builder(JOB,ComponentName(context,NooriRefreshJob::class.java))
                        .setPeriodic(day*3).setPersisted(true).build())
                }
            }
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private var engine: FlutterEngine? = null
    private fun stop() {
        handler.removeCallbacksAndMessages(null)
        engine?.destroy()
        engine=null
    }

    override fun onStartJob(params: JobParameters): Boolean {
        val prefs = getSharedPreferences("noori_widget", MODE_PRIVATE)
        val age = System.currentTimeMillis() - prefs.getLong("lastSync",0L)
        if (age in 0L until 5*day) return false
        val hasWidget = listOf(PrayerWidget::class.java, CompactPrayerWidget::class.java).any {
            android.appwidget.AppWidgetManager.getInstance(this)
                .getAppWidgetIds(ComponentName(this,it)).isNotEmpty()
        }
        val reminders = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
            .getBoolean("flutter.notifications_prayer_enabled",false)
        val extras = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
            .getBoolean("flutter.notifications_extras_active",false)
        if (!hasWidget && !reminders && !extras) return false
        try {
            val e = FlutterEngine(applicationContext)
            engine=e
            MethodChannel(e.dartExecutor.binaryMessenger,"noori/widget").setMethodCallHandler { call,result ->
                if (engine !== e) return@setMethodCallHandler
                when(call.method) {
                    "update" -> {
                        prefs.edit().putString("data",call.arguments as String).apply()
                        PrayerWidget.refresh(applicationContext)
                        result.success(null)
                    }
                    // Commit the successful refresh timestamp once, when Dart completes.
                    "synced" -> result.success(null)
                    "done" -> {
                        if(call.arguments==true) prefs.edit().putLong("lastSync", System.currentTimeMillis()).apply()
                        result.success(null)
                        handler.post { if(engine===e){ stop(); jobFinished(params,false) } }
                    }
                    else -> result.notImplemented()
                }
            }
            handler.postDelayed({ if(engine===e){stop();jobFinished(params,false)} },90000L)
            val bundle=FlutterInjector.instance().flutterLoader().findAppBundlePath()
            e.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint(bundle,"refreshNooriSchedule"))
            return true
        } catch (_: Exception) {
            stop()
            return false
        }
    }
    override fun onStopJob(params: JobParameters): Boolean { stop(); return false }
    override fun onDestroy(){ stop(); super.onDestroy() }
}
