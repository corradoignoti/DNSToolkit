package it.corradoignoti.dnstoolkit.ping

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class PingStatisticsTest {

    @Test
    fun computesLossAndTimes() {
        val stats = PingStatistics.from(
            listOf(PingReply(1, 10.0), PingReply(2, null), PingReply(3, 30.0), PingReply(4, 20.0)),
        )
        assertEquals(4, stats.total)
        assertEquals(3, stats.received)
        assertEquals(1, stats.lost)
        assertEquals(25.0, stats.lossPercent, 0.001)
        assertEquals(10.0, stats.minMs!!, 0.001)
        assertEquals(30.0, stats.maxMs!!, 0.001)
        assertEquals(20.0, stats.avgMs!!, 0.001)
    }

    @Test
    fun allLost() {
        val stats = PingStatistics.from(listOf(PingReply(1, null)))
        assertEquals(100.0, stats.lossPercent, 0.001)
        assertNull(stats.avgMs)
    }
}
