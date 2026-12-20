package com.azmain.islamic_app

import org.json.JSONObject
import org.json.JSONArray

fun main() {
    val names = listOf("Fajr", "Dhuhr", "Asr", "Maghrib", "Isha")
    val millis = 3600000L
    for (hours in listOf(23,24,25)) {
        fun day(start: Long, length: Int): JSONObject {
            val events = JSONArray()
            for ((i, hour) in listOf(5,12,15,18,20).withIndex()) {
                events.put(JSONObject().put("at", start + hour * millis)
                    .put("name", names[i]).put("time", "$hour:00"))
            }
            return JSONObject().put("start", start).put("end", start + length * millis)
                .put("events", events)
        }
        val midnight = hours * millis
        val days = JSONArray().put(day(0,hours)).put(day(midnight,24))
        val data = JSONObject().put("lang", "ur").put("days", days)
        fun read(hour: Int) = requireNotNull(WidgetSchedule.read(data, hour * millis))
        check(read(0).next.name == "Fajr")
        check(read(5).next.name == "Dhuhr")
        check(read(12).next.name == "Asr")
        check(read(15).next.name == "Maghrib")
        check(read(18).next.name == "Isha")
        val afterIsha = read(20)
        check(afterIsha.tomorrow && afterIsha.next.name == "Fajr")
        check(afterIsha.next.at == midnight + 5 * millis && afterIsha.refreshAt == midnight)
        check(afterIsha.language == "ur")
        check(!read(hours).tomorrow && read(hours).next.at == afterIsha.next.at)
        check(WidgetSchedule.read(data, midnight + 24 * millis) == null)
        days.getJSONObject(1).put("start", midnight + 1)
        check(WidgetSchedule.read(data, midnight - 1) == null)
    }
    println("PASS: prayer boundaries, midnight rollover, unequal days and expired schedules")
}
