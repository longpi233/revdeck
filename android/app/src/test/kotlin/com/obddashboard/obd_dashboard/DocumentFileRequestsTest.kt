package com.obddashboard.obd_dashboard

import org.junit.Assert.*
import org.junit.Test

class DocumentFileRequestsTest {
    @Test
    fun rejectsOverlapDuringPickerAndIo() {
        val requests = DocumentFileRequests<Any>()
        val opened = Any()
        val competing = Any()

        assertTrue(requests.start(4201, opened))
        assertFalse(requests.start(4202, competing))
        assertNull(requests.acceptResult(4202))
        assertSame(opened, requests.acceptResult(4201))
        assertNull(requests.acceptResult(4201))
        assertFalse(requests.start(4202, competing))
        assertTrue(requests.finish(opened))
        assertFalse(requests.finish(opened))
        assertTrue(requests.start(4202, competing))
    }

    @Test
    fun ignoresPickerResultsAndWorkerCompletionsAfterDetach() {
        val requests = DocumentFileRequests<Any>()
        val old = Any()
        val replacement = Any()

        assertTrue(requests.start(4201, old))
        assertSame(old, requests.cancel())
        assertNull(requests.cancel())
        assertTrue(requests.start(4202, replacement))
        assertNull(requests.acceptResult(4201))
        assertFalse(requests.finish(old))
        assertSame(replacement, requests.acceptResult(4202))
        assertTrue(requests.finish(replacement))
    }
}
