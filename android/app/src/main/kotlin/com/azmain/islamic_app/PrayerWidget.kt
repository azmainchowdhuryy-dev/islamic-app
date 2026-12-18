package com.azmain.islamic_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.*
import android.os.*
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject

class PrayerWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context,m: AppWidgetManager,ids:IntArray) = refresh(context)
    override fun onAppWidgetOptionsChanged(context: Context,m: AppWidgetManager,id:Int,options:Bundle) = refresh(context)
    override fun onReceive(context: Context,intent:Intent) {
        if(intent.action=="noori.REFRESH") refresh(context) else super.onReceive(context,intent)
    }
    companion object {
        fun refresh(c:Context) {
            val manager=AppWidgetManager.getInstance(c)
            val ids=manager.getAppWidgetIds(ComponentName(c,PrayerWidget::class.java))
            if(ids.isEmpty()) return
            val data=JSONObject(c.getSharedPreferences("noori_widget",0).getString("data","{}") ?: "{}")
            val rows=data.optJSONArray("days")
            val now=System.currentTimeMillis()
            var target=0L
            var label=if(data.optBoolean("bn")) "নূরী খুলুন" else "Open Noori"
            var day=""
            if(rows!=null) for(i in 0 until rows.length()) {
                val row=rows.getJSONObject(i)
                if(row.getLong("start")<=now && now<row.getLong("end")) day=row.getString("line")
                val events=row.getJSONArray("events")
                for(j in 0 until events.length()) {
                    val e=events.getJSONObject(j)
                    if(target==0L && e.getLong("at")>now) {
                        target=e.getLong("at")
                        label=data.getString("city")+" · "+e.getString("label")
                    }
                }
            }
            val flags=PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            val alarm=c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val refresh=PendingIntent.getBroadcast(c,417,Intent(c,PrayerWidget::class.java).setAction("noori.REFRESH"),flags)
            var exact=false
            if(target>0) {
                if(Build.VERSION.SDK_INT<31 || alarm.canScheduleExactAlarms()) {
                    try { alarm.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,target,refresh); exact=true } catch(_:SecurityException) {}
                }
                if(!exact) alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,target,refresh)
            } else alarm.cancel(refresh)
            for(id in ids) {
                val v=RemoteViews(c.packageName,R.layout.prayer_widget)
                v.setTextViewText(R.id.next_prayer,label)
                v.setTextViewText(R.id.times,day)
                v.setViewVisibility(R.id.times,if(manager.getAppWidgetOptions(id).getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT,110)<85) View.GONE else View.VISIBLE)
                if(target>0 && exact && Build.VERSION.SDK_INT>=24) {
                    v.setViewVisibility(R.id.remaining,View.VISIBLE)
                    v.setChronometerCountDown(R.id.remaining,true)
                    v.setChronometer(R.id.remaining,SystemClock.elapsedRealtime()+target-now,null,true)
                } else v.setViewVisibility(R.id.remaining,View.GONE)
                val openApp = Intent(c,MainActivity::class.java).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
                }
                v.setOnClickPendingIntent(R.id.card,PendingIntent.getActivity(c,418,openApp,flags))
                manager.updateAppWidget(id,v)
            }
        }
    }
}
