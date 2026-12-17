package cicada

import java.io.BufferedInputStream
import java.io.ByteArrayOutputStream
import java.io.EOFException
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.net.InetSocketAddress
import java.net.Socket
import java.net.URI
import java.security.SecureRandom
import java.util.Base64
import javax.net.ssl.SSLSocket
import javax.net.ssl.SSLSocketFactory

interface WebSocketListener {
    fun onOpen()
    fun onText(text: String)
    fun onClosed(code: Int, reason: String)
    fun onFailure(error: Exception)
}

interface WebSocketConnection {
    fun sendText(text: String)
    fun close(code: Int = 1000, reason: String = "")
}

interface WebSocketFactory {
    fun connect(url: String, listener: WebSocketListener): WebSocketConnection
}

object Rfc6455WebSocketFactory : WebSocketFactory {
    override fun connect(url: String, listener: WebSocketListener): WebSocketConnection {
        val uri = URI(url)
        val secure = uri.scheme.equals("wss", ignoreCase = true)
        val host = uri.host ?: throw IOException("missing host")
        val port = if (uri.port > 0) uri.port else if (secure) 443 else 80
        val path = buildString {
            append(uri.rawPath?.ifEmpty { "/" } ?: "/")
            if (!uri.rawQuery.isNullOrEmpty()) append("?").append(uri.rawQuery)
        }
        val socket: Socket = if (secure) {
            (SSLSocketFactory.getDefault().createSocket() as SSLSocket).apply {
                connect(InetSocketAddress(host, port), 10_000)
                startHandshake()
            }
        } else {
            Socket().apply { connect(InetSocketAddress(host, port), 10_000) }
        }
        val keyBytes = ByteArray(16).also { SecureRandom().nextBytes(it) }
        val key = Base64.getEncoder().encodeToString(keyBytes)
        val out = socket.getOutputStream()
        val req = buildString {
            append("GET ").append(path).append(" HTTP/1.1\r\n")
            append("Host: ").append(host).append(if ((secure && port == 443) || (!secure && port == 80)) "" else ":$port").append("\r\n")
            append("Upgrade: websocket\r\n")
            append("Connection: Upgrade\r\n")
            append("Sec-WebSocket-Key: ").append(key).append("\r\n")
            append("Sec-WebSocket-Version: 13\r\n")
            append("User-Agent: Cicada-Android/0.1\r\n\r\n")
        }
        out.write(req.toByteArray(Charsets.UTF_8))
        out.flush()
        val input = BufferedInputStream(socket.getInputStream())
        val statusLine = readHttpLine(input)
        if (!statusLine.contains(" 101 ")) {
            socket.close()
            throw IOException("WebSocket upgrade failed: $statusLine")
        }
        while (true) {
            val line = readHttpLine(input)
            if (line.isEmpty()) break
        }
        val conn = Rfc6455Connection(socket, out)
        Thread({ readLoop(conn, input, listener) }, "GeminiLiveWS").apply {
            isDaemon = true
            start()
        }
        listener.onOpen()
        return conn
    }

    private fun readHttpLine(input: InputStream): String {
        val buf = ByteArrayOutputStream()
        while (true) {
            val b = input.read()
            if (b < 0) throw EOFException("EOF during HTTP handshake")
            if (b == '\n'.code) {
                val arr = buf.toByteArray()
                val len = if (arr.isNotEmpty() && arr.last() == '\r'.code.toByte()) arr.size - 1 else arr.size
                return String(arr, 0, len, Charsets.UTF_8)
            }
            buf.write(b)
        }
    }

    private fun readExact(input: InputStream, n: Int): ByteArray {
        val out = ByteArray(n)
        var off = 0
        while (off < n) {
            val r = input.read(out, off, n - off)
            if (r < 0) throw EOFException("Unexpected EOF")
            off += r
        }
        return out
    }

    private fun readLoop(conn: Rfc6455Connection, input: InputStream, listener: WebSocketListener) {
        val textBuf = ByteArrayOutputStream()
        try {
            while (!conn.closed) {
                val b0 = input.read()
                if (b0 < 0) break
                val b1 = input.read()
                if (b1 < 0) break
                val fin = (b0 and 0x80) != 0
                val opcode = b0 and 0x0F
                val masked = (b1 and 0x80) != 0
                var len = (b1 and 0x7F).toLong()
                if (len == 126L) {
                    val ext = readExact(input, 2)
                    len = ((ext[0].toInt() and 0xFF) shl 8 or (ext[1].toInt() and 0xFF)).toLong()
                } else if (len == 127L) {
                    val ext = readExact(input, 8)
                    len = 0L
                    for (i in 0 until 8) len = (len shl 8) or (ext[i].toLong() and 0xFFL)
                }
                val mask = if (masked) readExact(input, 4) else null
                val payload = if (len > 0) readExact(input, len.toInt()) else ByteArray(0)
                if (mask != null) {
                    for (i in payload.indices) payload[i] = (payload[i].toInt() xor mask[i % 4].toInt()).toByte()
                }
                when (opcode) {
                    0x1 -> {
                        textBuf.reset()
                        textBuf.write(payload)
                        if (fin) { listener.onText(textBuf.toString(Charsets.UTF_8.name())); textBuf.reset() }
                    }
                    0x0 -> {
                        textBuf.write(payload)
                        if (fin) { listener.onText(textBuf.toString(Charsets.UTF_8.name())); textBuf.reset() }
                    }
                    0x8 -> {
                        val code = if (payload.size >= 2) ((payload[0].toInt() and 0xFF) shl 8) or (payload[1].toInt() and 0xFF) else 1000
                        val reason = if (payload.size > 2) String(payload, 2, payload.size - 2, Charsets.UTF_8) else ""
                        conn.markClosed()
                        listener.onClosed(code, reason)
                        return
                    }
                    0x9 -> conn.sendFrame(0xA, payload)
                    0xA -> {}
                }
            }
            if (!conn.closed) {
                conn.markClosed()
                listener.onClosed(1006, "EOF")
            }
        } catch (e: Exception) {
            if (!conn.closed) {
                conn.markClosed()
                listener.onFailure(e)
            }
        } finally {
            try { conn.socket.close() } catch (_: Exception) {}
        }
    }

    private class Rfc6455Connection(val socket: Socket, private val out: OutputStream) : WebSocketConnection {
        private val writeLock = Any()
        private val rng = SecureRandom()
        @Volatile var closed = false; private set

        fun markClosed() { closed = true }

        override fun sendText(text: String) {
            sendFrame(0x1, text.toByteArray(Charsets.UTF_8))
        }

        override fun close(code: Int, reason: String) {
            if (closed) return
            closed = true
            val rBytes = reason.toByteArray(Charsets.UTF_8)
            val payload = ByteArray(2 + rBytes.size)
            payload[0] = ((code shr 8) and 0xFF).toByte()
            payload[1] = (code and 0xFF).toByte()
            System.arraycopy(rBytes, 0, payload, 2, rBytes.size)
            try { sendFrame(0x8, payload) } catch (_: Exception) {}
            try { socket.close() } catch (_: Exception) {}
        }

        fun sendFrame(opcode: Int, payload: ByteArray) {
            synchronized(writeLock) {
                val mask = ByteArray(4).also { rng.nextBytes(it) }
                val header = ByteArrayOutputStream()
                header.write(0x80 or (opcode and 0x0F))
                val len = payload.size
                when {
                    len <= 125 -> header.write(0x80 or len)
                    len <= 65535 -> {
                        header.write(0x80 or 126)
                        header.write((len shr 8) and 0xFF)
                        header.write(len and 0xFF)
                    }
                    else -> {
                        header.write(0x80 or 127)
                        val l = len.toLong()
                        for (i in 7 downTo 0) header.write(((l shr (i * 8)) and 0xFFL).toInt())
                    }
                }
                header.write(mask)
                val masked = ByteArray(len)
                for (i in 0 until len) masked[i] = (payload[i].toInt() xor mask[i % 4].toInt()).toByte()
                out.write(header.toByteArray())
                out.write(masked)
                out.flush()
            }
        }
    }
}
