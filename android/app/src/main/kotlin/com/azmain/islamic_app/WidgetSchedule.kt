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
    val congregation: String? = null,
    val mealTitle: String? = null,
    val quran: String? = null,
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
            val lang = data.optString("lang", if (bn) "bn" else "en")
            val list = data.optJSONArray("jamaat")
            val nextGroup = (0 until (list?.length() ?: 0)).asSequence()
                .mapNotNull { list?.optJSONObject(it) }.firstOrNull { it.optLong("at") > now }
            val groupTime = nextGroup?.optLong("at") ?: Long.MAX_VALUE
            val group = nextGroup?.optString("label")?.let { label ->
                when {
                    groupTime < midnight -> label
                    groupTime < (days.optJSONObject(today+1)?.optLong("end") ?: 0L) ->
                        when (lang) {
                            "bn" -> "আগামীকাল "
                            "ur" -> "کل "
                            "id" -> "Besok "
                            "ms" -> "Esok "
                            "tr" -> "Yarın "
                            "fr" -> "Demain "
                            "hi" -> "कल "
                            "ar" -> "غدًا "
                            else -> "Tomorrow "
                        } + label
                    else -> null
                }
            }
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
                val nextPrayer = prayers.indexOfFirst { it.at > now }
                val meal = when {
                    nextPrayer == 0 && row.has("suhoor") -> 0
                    nextPrayer in 1..3 && row.has("iftar") -> 3
                    else -> null
                }
                val index = meal ?: nextPrayer
                val title = meal?.let { row.getString(if (it == 0) "suhoor" else "iftar") }
                if (index >= 0) return WidgetSchedule(
                    bn, data.optString("city"), prayers, index, i > today,
                    minOf(midnight, prayers[nextPrayer].at, groupTime), lang, group, title,
                    if (row.has("suhoor") && !data.isNull("quran")) data.optString("quran").takeIf { it.isNotBlank() } else null,
                )
            }
            return null
        }
    }
}
