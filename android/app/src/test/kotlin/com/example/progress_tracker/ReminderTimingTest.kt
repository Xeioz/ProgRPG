package com.example.progress_tracker

import org.junit.Assert.assertEquals
import org.junit.Test
import java.time.Instant
import java.time.ZoneId

class ReminderTimingTest {
    private fun time(s: String) = Instant.parse(s).toEpochMilli()
    @Test fun lunchUsesDeviceWallClockAndCompletedOccurrenceSkipsToday() {
        val zone = ZoneId.of("Asia/Singapore")
        val now = time("2026-10-25T03:00:00Z")
        assertEquals(time("2026-10-25T04:00:00Z"), ReminderTiming.nextDaily(720, now, false, zone))
        assertEquals(time("2026-10-26T04:00:00Z"), ReminderTiming.nextDaily(720, now, true, zone))
    }
    @Test fun customOffsetWorksWithoutAnIanaDatabaseLookup() {
        assertEquals(time("2026-10-25T04:00:00Z"), ReminderTiming.nextDaily(720,
            time("2026-10-25T03:00:00Z"), false, ZoneId.of("GMT+08:00")))
    }
    @Test fun receivedAlarmSchedulesTomorrowRatherThanRepeatingNow() {
        assertEquals(time("2026-10-26T04:00:00Z"), ReminderTiming.nextDaily(720,
            time("2026-10-25T04:00:00Z"), false, ZoneId.of("Asia/Singapore")))
    }
    @Test fun midnightCrossesTheYearCorrectly() {
        assertEquals(time("2026-12-31T16:00:00Z"), ReminderTiming.nextDaily(0,
            time("2026-12-31T15:59:00Z"), false, ZoneId.of("Asia/Singapore")))
    }
    @Test fun daylightSavingUsesLocalDatesRatherThanAddingTwentyFourHours() {
        assertEquals(time("2026-03-08T16:00:00Z"), ReminderTiming.nextDaily(720,
            time("2026-03-07T17:00:00Z"), false, ZoneId.of("America/New_York")))
    }
    @Test(expected = IllegalArgumentException::class) fun invalidMinuteIsRejected() {
        ReminderTiming.nextDaily(1440, 0, false)
    }
}
