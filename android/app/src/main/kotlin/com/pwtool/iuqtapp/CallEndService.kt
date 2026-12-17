package com.pwtool.iuqtapp

import android.app.Service
import android.content.Intent
import android.os.IBinder
import java.net.HttpURLConnection
import java.net.URL

/// Ends the active call if the user removes the app from recents.
class CallEndService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val url = intent?.getStringExtra(EXTRA_URL)
        val token = intent?.getStringExtra(EXTRA_TOKEN)
        if (!url.isNullOrEmpty() && !token.isNullOrEmpty()) {
            armedUrl = url
            armedToken = token
        }
        return START_NOT_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        val url = armedUrl
        val token = armedToken
        armedUrl = null
        armedToken = null
        if (!url.isNullOrEmpty() && !token.isNullOrEmpty()) {
            val worker = Thread {
                post(url, token)
            }
            worker.start()
            worker.join(3000)
        }
        stopSelf()
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        armedUrl = null
        armedToken = null
        super.onDestroy()
    }

    private fun post(url: String, token: String) {
        var connection: HttpURLConnection? = null
        try {
            connection = (URL(url).openConnection() as HttpURLConnection).apply {
                requestMethod = "POST"
                connectTimeout = 2500
                readTimeout = 2500
                doOutput = true
                setRequestProperty("Authorization", "Bearer $token")
                setRequestProperty("Content-Type", "application/json")
                setRequestProperty("Accept", "application/json")
            }
            connection.outputStream.use { it.write(ByteArray(0)) }
            connection.responseCode
        } catch (ignored: Exception) {
        } finally {
            connection?.disconnect()
        }
    }

    companion object {
        const val EXTRA_URL = "url"
        const val EXTRA_TOKEN = "token"

        @Volatile
        private var armedUrl: String? = null

        @Volatile
        private var armedToken: String? = null
    }
}
