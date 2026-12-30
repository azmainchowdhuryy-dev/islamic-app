package com.azmain.islamic_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Typeface
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.text.SpannableString
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.text.style.RelativeSizeSpan
import android.text.style.StyleSpan
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject

class CompactPrayerWidget : PrayerWidget()

open class PrayerWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        refresh(context)

    override fun onAppWidgetOptionsChanged(
        context: Context, manager: AppWidgetManager, id: Int, options: Bundle,
    ) = refresh(context)

    override fun onDisabled(context: Context) = refresh(context)

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            REFRESH, Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED, Intent.ACTION_MY_PACKAGE_REPLACED,
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED -> refresh(context)
            else -> super.onReceive(context, intent)
        }
    }

    companion object {
        private const val REFRESH = "noori.REFRESH"
        private const val GOLD = 0xFFFFDF95.toInt()
        private const val IVORY = 0xFFFFFAEA.toInt()
        private const val FLAGS = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        private val cells = intArrayOf(
            R.id.cell_fajr, R.id.cell_dhuhr, R.id.cell_asr, R.id.cell_maghrib, R.id.cell_isha,
        )
        private val skies = intArrayOf(
            R.drawable.noor_prayer_dawn, R.drawable.noor_prayer_day,
            R.drawable.noor_prayer_afternoon, R.drawable.noor_prayer_horizon,
            R.drawable.noor_prayer_night,
        )

        private fun schedule(context: Context, at: Long?) {
            val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = PendingIntent.getBroadcast(
                context, 417, Intent(context, PrayerWidget::class.java).setAction(REFRESH), FLAGS,
            )
            if (at == null) {
                alarms.cancel(intent)
                return
            }
            if (Build.VERSION.SDK_INT < 31 || alarms.canScheduleExactAlarms()) {
                try {
                    alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
                    return
                } catch (_: SecurityException) {
                    // Access can be revoked between the check and scheduling.
                }
            }
            alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
        }

        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val regular = manager.getAppWidgetIds(ComponentName(context, PrayerWidget::class.java))
            val small = manager.getAppWidgetIds(ComponentName(context, CompactPrayerWidget::class.java))
            if (regular.isEmpty() && small.isEmpty()) return schedule(context, null)
            val raw = context.getSharedPreferences("noori_widget", 0).getString("data", null)
            val data = runCatching { JSONObject(raw ?: "{}") }.getOrNull() ?: JSONObject()
            val now = System.currentTimeMillis()
            val state = WidgetSchedule.read(data, now)
            val base = SystemClock.elapsedRealtime() + ((state?.next?.at ?: now) - now)
            schedule(context, state?.refreshAt)
            val launch = Intent(context, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
            }
            val open = PendingIntent.getActivity(context, 418, launch, FLAGS)
            for (id in regular + small) {
                val options = manager.getAppWidgetOptions(id)
                val defaultHeight = if (id in small) 60 else 140
                fun size(key: String, fallback: Int) =
                    options.getInt(key).takeIf { it > 0 } ?: fallback

                fun layout(width: Int, height: Int): RemoteViews {
                    val view = RemoteViews(context.packageName, R.layout.prayer_widget)
                    view.setOnClickPendingIntent(R.id.card, open)
                    if (state == null) {
                        view.setViewVisibility(R.id.caption, View.VISIBLE)
                        view.setTextViewText(R.id.next_label, "Noori")
                        view.setTextViewText(
                            R.id.next_prayer,
                            when(data.optString("lang")) {
                                "id", "ms" -> "Buka Noori"
                                "tr" -> "Noori’yi aç"
                                "fr" -> "Ouvrir Noori"
                                "hi" -> "नूरी खोलें"
                                "ar" -> "افتح نوري"
                                "ur" -> "نوری کھولیں"
                                else -> if (data.optBoolean("bn", true)) "নূরী খুলুন" else "Open Noori"
                            },
                        )
                        view.setViewVisibility(R.id.times, View.GONE)
                        view.setViewVisibility(R.id.remaining, View.GONE)
                        view.setViewVisibility(R.id.compact_remaining, View.GONE)
                        view.setViewVisibility(R.id.city, View.GONE)
                    } else {
                        val font = context.resources.configuration.fontScale.coerceAtLeast(1f)
                        bind(view, state, base, (width / font).toInt(), (height / font).toInt())
                    }
                    return view
                }
                // Android reports min width and max height for portrait, reversed for landscape.
                val portrait = layout(
                    size(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 320),
                    size(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, defaultHeight),
                )
                val landscape = layout(
                    size(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 400),
                    size(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, defaultHeight),
                )
                manager.updateAppWidget(id, RemoteViews(landscape, portrait))
            }
        }

        private fun bind(v: RemoteViews, s: WidgetSchedule, base: Long, w: Int, h: Int) {
            val bn = s.bengali
            val strip = h >= 108 && w >= 230
            val headerHeight = h - (if (strip) 52 else 2)
            val stacked = headerHeight >= 76
            val tall = h >= 157 && w >= 286
            val tiny = headerHeight < 43 || w < 205
            val title = if (s.mealTitle != null) (if (bn) "রমজান" else "Ramadan") else when (s.language) {
                "id" -> "Salat berikutnya"
                "ms" -> "Solat seterusnya"
                "tr" -> "Sonraki namaz"
                "fr" -> "Prochaine prière"
                "hi" -> "अगली नमाज़"
                "ur" -> "اگلی نماز"
                "ar" -> "الصلاة القادمة"
                else -> if (bn) "পরবর্তী নামাজ" else "Next prayer"
            }
            val tomorrow = when(s.language) {
                "id" -> "Besok"
                "ms" -> "Esok"
                "tr" -> "Yarın"
                "fr" -> "Demain"
                "hi" -> "कल"
                "ur" -> "کل"
                "ar" -> "غدًا"
                else -> if (bn) "আগামীকাল" else "Tomorrow"
            }
            val caption = when {
                !s.tomorrow -> title
                w < 280 && !stacked -> tomorrow
                else -> "$title · $tomorrow"
            }
            fun show(id: Int, visible: Boolean) =
                v.setViewVisibility(id, if (visible) View.VISIBLE else View.GONE)
            fun textSize(id: Int, value: Int) =
                v.setTextViewTextSize(id, TypedValue.COMPLEX_UNIT_SP, value.toFloat())

            v.setImageViewResource(R.id.sky, skies[s.nextIndex])
            v.setTextViewText(R.id.next_label, caption)
            val group = if (strip && headerHeight >= 52) s.congregation else null
            v.setTextViewText(R.id.city, group ?: s.city)
            if (group != null) {
                textSize(R.id.city, if (w >= 310) 12 else 10)
                if (w < 300 || !stacked || group.length > 21) {
                    v.setTextViewText(R.id.next_label, group)
                    textSize(R.id.next_label, if (w >= 300) 12 else 10)
                    show(R.id.city, false)
                } else show(R.id.city, true)
            } else show(R.id.city, stacked && w >= 245)
            show(R.id.caption, !tiny)
            if (group == null) textSize(R.id.next_label, if (stacked) 14 else 12)
            s.quran?.let { progress ->
                if (!tiny) {
                    v.setTextViewText(R.id.next_label, if (s.tomorrow) "$tomorrow · $progress" else progress)
                    textSize(R.id.next_label, if (w < 300) 11 else 13)
                    if (group != null && w >= 280 && !s.tomorrow) show(R.id.city, true)
                }
            }
            val name = s.mealTitle ?: s.next.name
            val text = SpannableString("$name  ${s.next.clock}")
            val start = name.length + 2
            text.setSpan(ForegroundColorSpan(GOLD), start, text.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            text.setSpan(RelativeSizeSpan(1.12f), start, text.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            v.setTextViewText(R.id.next_prayer, text)
            textSize(R.id.next_prayer, when {
                tiny -> 15
                tall -> 29
                stacked -> 22
                w < 270 -> 17
                else -> 21
            })

            // The launcher ticks the countdown itself. Exact-alarm access affects
            // the next data refresh, never the visibility of the prayer or clock.
            val timer = if (stacked) R.id.remaining else R.id.compact_remaining
            val countdown = Build.VERSION.SDK_INT >= 24 && w >= 178
            show(R.id.remaining, countdown && stacked)
            show(R.id.compact_remaining, countdown && !stacked)
            if (countdown) {
                val format = when {
                    tiny -> "%s"
                    s.language=="id" -> "Sisa %s"
                    s.language=="ms" -> "Baki %s"
                    s.language=="tr" -> "Kalan %s"
                    s.language=="fr" -> "Dans %s"
                    s.language=="hi" -> "%s शेष"
                    s.language=="ur" -> "باقی %s"
                    s.language=="ar" -> "باقي %s"
                    !stacked -> if (bn) "%s\nবাকি" else "%s\nleft"
                    bn -> "বাকি  %s"
                    else -> "%s left"
                }
                v.setChronometerCountDown(timer, true)
                v.setChronometer(timer, base, format, true)
                textSize(timer, if (tall) 17 else if (stacked) 15 else if (w < 270) 12 else 14)
            }

            show(R.id.times, strip)
            if (!strip) return
            for ((i, id) in cells.withIndex()) {
                val p = s.prayers[i]
                val active = i == s.nextIndex
                val value = SpannableString("${p.name}\n${p.clock}")
                value.setSpan(StyleSpan(Typeface.BOLD), if (active) 0 else p.name.length + 1,
                    value.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                v.setTextViewText(id, value)
                v.setTextColor(id, if (active) GOLD else IVORY)
                textSize(id, if (w < 300) 11 else 13)
                v.setInt(id, "setBackgroundResource", if (active) R.drawable.widget_active else 0)
            }
        }
    }
}
