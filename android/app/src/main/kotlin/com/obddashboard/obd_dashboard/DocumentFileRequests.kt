package com.obddashboard.obd_dashboard

/** Owned by the activity's main thread. A picker and its I/O share one slot. */
internal class DocumentFileRequests<T : Any> {
    private var request: T? = null
    private var pickerCode: Int? = null

    fun start(code: Int, value: T): Boolean {
        if (request != null) return false
        request = value
        pickerCode = code
        return true
    }

    fun acceptResult(code: Int): T? {
        if (pickerCode != code) return null
        pickerCode = null
        return request
    }

    fun finish(value: T): Boolean {
        if (request !== value) return false
        cancel()
        return true
    }

    fun cancel(): T? {
        val pending = request
        request = null
        pickerCode = null
        return pending
    }
}
