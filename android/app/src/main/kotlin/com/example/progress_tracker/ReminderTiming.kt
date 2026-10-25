package com.example.progress_tracker

import java.time.Instant
import java.time.ZoneId

object ReminderTiming {
    fun nextDaily(minute: Int, after: Long, skipToday: Boolean, zone: ZoneId = ZoneId.systemDefault()): Long {
        require(minute in 0..1439)
        val now = Instant.ofEpochMilli(after).atZone(zone)
        var next = now.toLocalDate().atTime(minute / 60, minute % 60).atZone(zone)
        if (skipToday || !next.isAfter(now)) next = now.toLocalDate().plusDays(1)
            .atTime(minute / 60, minute % 60).atZone(zone)
        return next.toInstant().toEpochMilli()
    }
}
