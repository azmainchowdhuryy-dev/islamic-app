package com.azmain.islamic_app

import org.json.JSONObject

internal data class WidgetPrayer(val name: String, val clock: String, val at: Long)

internal data class WidgetSchedule(
    val bengali: Boolean,
    val city: String,
    val prayers: List<WidgetPrayer>,
    val nextIndex: Int,
    val tomorrow: Boolean,
    val refreshAt: Long,
    val language: String = if (bengali) "bn" else "en",
) {
    val next get() = prayers[nextIndex]

    companion object {
        // Use the selected city's actual day boundaries, even on 23/25-hour days.
        // After Isha the strip and the main Fajr time both refer to tomorrow.
        fun read(data: JSONObject, now: Long): WidgetSchedule? {
            val days = data.optJSONArray("days") ?: return null
            val today = (0 until days.length()).firstOrNull {
                val row = days.optJSONObject(it) ?: return@firstOrNull false
                now >= row.optLong("start") && now < row.optLong("end")
            } ?: return null
            val midnight = days.getJSONObject(today).getLong("end")
            val bn = data.optBoolean("bn")
            for (i in today..today + 1) {
                val row = days.optJSONObject(i) ?: return null
                if (i > today && row.optLong("start") != midnight) return null
                val entries = row.optJSONArray("events") ?: return null
                if (entries.length() != 5) return null
                val prayers = List(5) { index ->
                    val event = entries.optJSONObject(index) ?: return null
                    // Existing installs still have 24-hour labels until Flutter opens.
                    val label = event.optString("label")
                    val name = event.optString("name", label.substringBeforeLast(' '))
                    val clock = event.optString("time").ifBlank {
                        val raw = label.substringAfterLast(' ')
                        val hour = raw.substringBefore(':').toIntOrNull() ?: return null
                        val twelve = (hour + 11) % 12 + 1
                        val display = if (bn) twelve.toString().map {
                            '০' + it.digitToInt()
                        }.joinToString("") else twelve.toString()
                        display + ":" + raw.substringAfter(':')
                    }
                    val at = event.optLong("at")
                    if (at <= 0 || name.isBlank()) return null
                    WidgetPrayer(name, clock, at)
                }
                val index = prayers.indexOfFirst { it.at > now }
                if (index >= 0) return WidgetSchedule(
                    bn, data.optString("city"), prayers, index, i > today,
                    minOf(midnight, prayers[index].at),data.optString("lang",if (bn) "bn" else "en"),
                )
            }
            return null
        }
    }
}
