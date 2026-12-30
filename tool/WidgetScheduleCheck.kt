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
        for (lang in listOf("bn","en","hi","ur","ar","id","ms","tr","fr")) {
            data.put("lang",lang).put("jamaat", JSONArray()
                .put(JSONObject().put("label","Asr · 16:00").put("at",16*millis))
                .put(JSONObject().put("label","Fajr · 05:30").put("at",midnight+5*millis+millis/2)))
            check(read(15).next.name == "Maghrib" && read(15).congregation == "Asr · 16:00")
            check(read(15).refreshAt == 16*millis)
            check(read(16).congregation!!.endsWith("Fajr · 05:30"))
            check(read(hours).congregation == "Fajr · 05:30")
            check(read(hours+6).congregation == null)
        }
        days.getJSONObject(0).put("suhoor","Suhoor ends").put("iftar","Iftar")
        data.put("quran", "Quran 42%")
        check(read(4).quran == "Quran 42%" && read(18).quran == "Quran 42%")
        check(read(hours).quran == null)
        check(read(4).mealTitle == "Suhoor ends")
        check(read(5).mealTitle == "Iftar" && read(5).refreshAt == 12*millis)
        check(read(18).next.name == "Isha" && read(18).mealTitle == null)
        check(read(21).next.name == "Fajr")
        days.getJSONObject(1).put("start", midnight + 1)
        check(WidgetSchedule.read(data, midnight - 1) == null)
    }
    println("PASS: prayer boundaries, midnight rollover, unequal days and expired schedules")
}
