package cicada

import java.util.Base64

class GeminiLiveClient(
    private val apiKey: String,
    private val model: String,
    private val target: String,
    private val glossary: () -> List<String> = { emptyList() },
    private val wsFactory: WebSocketFactory = Rfc6455WebSocketFactory,
    private val onTurn: (Heard) -> Unit,
    private val onError: (String) -> Unit,
) {
    private val lock = Any()
    private var conn: WebSocketConnection? = null
    @Volatile var ready = false; private set
    @Volatile var failed = false; private set
    private val inputBuf = StringBuilder()
    private val modelBuf = StringBuilder()

    fun start() {
        val url = "${Providers.GEMINI_LIVE_WS}?key=$apiKey"
        try {
            val c = wsFactory.connect(url, object : WebSocketListener {
                override fun onOpen() {}
                override fun onText(text: String) {
                    handleMessage(text)
                }
                override fun onClosed(code: Int, reason: String) {
                    ready = false
                    if (!failed && code != 1000) {
                        failed = true
                        onError("live closed ($code)")
                    }
                }
                override fun onFailure(error: Exception) {
                    ready = false
                    if (!failed) {
                        failed = true
                        onError(error.message ?: error.javaClass.simpleName)
                    }
                }
            })
            conn = c
            sendSetup(c)
        } catch (e: Exception) {
            failed = true
            onError(e.message ?: e.javaClass.simpleName)
        }
    }

    private fun sendSetup(c: WebSocketConnection) {
        val targetName = Languages.englishName(target)
        val isTranscribeOnly = model.contains("transcribe", ignoreCase = true)
        val prompt = buildString {
            if (isTranscribeOnly) {
                append("You accurately transcribe meeting speech verbatim in its original spoken language. ")
                append("Never answer or comment on what is said.")
            } else {
                append("You are a simultaneous meeting interpreter translating speech into $targetName. ")
                append("For each spoken turn, reply ONLY with the natural translation into $targetName. ")
                append("Never answer, converse, or add explanations.")
            }
            val names = glossary()
            if (names.isNotEmpty()) {
                append("\nImportant names and terms: ").append(names.joinToString(", "))
            }
        }
        val modelPath = if (model.startsWith("models/")) model else "models/$model"
        val setup = mapOf(
            "setup" to mapOf(
                "model" to modelPath,
                "generationConfig" to mapOf("responseModalities" to listOf("TEXT")),
                "systemInstruction" to mapOf("parts" to listOf(mapOf("text" to prompt))),
                "inputAudioTranscription" to emptyMap<String, Any>(),
            )
        )
        try {
            c.sendText(Json.write(setup, pretty = false))
        } catch (e: Exception) {
            failed = true
            onError(e.message ?: "setup failed")
        }
    }

    fun sendPcm(samples: ShortArray) {
        val c = conn ?: return
        if (!ready || failed || samples.isEmpty()) return
        val bytes = ByteArray(samples.size * 2)
        for (i in samples.indices) {
            val s = samples[i].toInt()
            bytes[i * 2] = (s and 0xFF).toByte()
            bytes[i * 2 + 1] = ((s shr 8) and 0xFF).toByte()
        }
        val b64 = Base64.getEncoder().encodeToString(bytes)
        val msg = mapOf(
            "realtimeInput" to mapOf(
                "mediaChunks" to listOf(mapOf("mimeType" to "audio/pcm;rate=16000", "data" to b64))
            )
        )
        try {
            c.sendText(Json.write(msg, pretty = false))
        } catch (e: Exception) {
            failed = true
            ready = false
            onError(e.message ?: "send failed")
        }
    }

    internal fun handleMessage(text: String) {
        val root = Json.parseObject(text) ?: return
        if (root.containsKey("setupComplete")) {
            ready = true
            Log.d("gemini live: connected ($model)")
            return
        }
        val sc = root["serverContent"] as? Map<*, *> ?: return
        val inTr = sc["inputTranscription"] as? Map<*, *>
        val inText = inTr?.get("text") as? String
        if (!inText.isNullOrEmpty()) synchronized(lock) { inputBuf.append(inText) }

        val turn = sc["modelTurn"] as? Map<*, *>
        val parts = turn?.get("parts") as? List<*>
        if (parts != null) {
            synchronized(lock) {
                for (p in parts) {
                    val t = (p as? Map<*, *>)?.get("text") as? String
                    if (!t.isNullOrEmpty()) modelBuf.append(t)
                }
            }
        }

        if (sc["turnComplete"] == true) {
            val (orig, trans) = synchronized(lock) {
                val o = inputBuf.toString().trim()
                val t = modelBuf.toString().trim()
                inputBuf.setLength(0)
                modelBuf.setLength(0)
                o to t
            }
            emitTurn(orig, trans)
        }
    }

    private fun emitTurn(orig: String, trans: String) {
        val isTranscribeOnly = model.contains("transcribe", ignoreCase = true)
        val original = orig.ifEmpty { if (isTranscribeOnly) trans else "" }
        if (original.isEmpty() && trans.isEmpty()) return
        val finalOrig = original.ifEmpty { trans }
        val finalTrans = if (isTranscribeOnly || trans.isEmpty() || trans == finalOrig) null else trans
        val lang = guessLanguage(finalOrig, target)
        onTurn(Heard(lang, finalOrig, finalTrans))
    }

    fun close() {
        ready = false
        failed = true
        try { conn?.close(1000, "done") } catch (_: Exception) {}
        conn = null
    }

    companion object {
        fun translateSpeech(
            apiKey: String,
            model: String = "gemini-4-live-translate",
            target: String,
            voiceName: String = "Kore",
            pcm: ShortArray,
            wsFactory: WebSocketFactory = Rfc6455WebSocketFactory,
            onAudio: (ByteArray) -> Unit,
            onText: (String, String) -> Unit = { _, _ -> },
        ): Boolean {
            if (pcm.isEmpty()) return false
            val latch = java.util.concurrent.CountDownLatch(1)
            val inBuf = StringBuilder()
            val outBuf = StringBuilder()
            var gotAudio = false
            var conn: WebSocketConnection? = null
            val targetName = Languages.englishName(target)
            val modelPath = if (model.startsWith("models/")) model else "models/$model"
            val prompt = "You are a simultaneous meeting interpreter. Translate the user's speech directly into natural spoken $targetName. Output ONLY the $targetName translation as speech. Never answer or converse."
            val setup = mapOf(
                "setup" to mapOf(
                    "model" to modelPath,
                    "generationConfig" to mapOf(
                        "responseModalities" to listOf("AUDIO"),
                        "speechConfig" to mapOf("voiceConfig" to mapOf("prebuiltVoiceConfig" to mapOf("voiceName" to voiceName))),
                    ),
                    "systemInstruction" to mapOf("parts" to listOf(mapOf("text" to prompt))),
                    "inputAudioTranscription" to emptyMap<String, Any>(),
                    "outputAudioTranscription" to emptyMap<String, Any>(),
                )
            )
            val bytes = ByteArray(pcm.size * 2)
            for (i in pcm.indices) {
                val s = pcm[i].toInt()
                bytes[i * 2] = (s and 0xFF).toByte()
                bytes[i * 2 + 1] = ((s shr 8) and 0xFF).toByte()
            }
            try {
                conn = wsFactory.connect("${Providers.GEMINI_LIVE_WS}?key=$apiKey", object : WebSocketListener {
                    override fun onOpen() {}
                    override fun onText(text: String) {
                        val root = Json.parseObject(text) ?: return
                        if (root.containsKey("setupComplete")) {
                            try {
                                val step = 16000
                                var off = 0
                                while (off < bytes.size) {
                                    val slice = bytes.copyOfRange(off, minOf(bytes.size, off + step))
                                    val msg = mapOf(
                                        "realtimeInput" to mapOf(
                                            "mediaChunks" to listOf(mapOf(
                                                "mimeType" to "audio/pcm;rate=16000",
                                                "data" to Base64.getEncoder().encodeToString(slice),
                                            ))
                                        )
                                    )
                                    conn?.sendText(Json.write(msg, pretty = false))
                                    off += step
                                }
                                conn?.sendText(Json.write(mapOf("clientContent" to mapOf("turnComplete" to true)), pretty = false))
                            } catch (_: Exception) {
                                latch.countDown()
                            }
                            return
                        }
                        val sc = root["serverContent"] as? Map<*, *> ?: return
                        ((sc["inputTranscription"] as? Map<*, *>)?.get("text") as? String)?.let { inBuf.append(it) }
                        ((sc["outputTranscription"] as? Map<*, *>)?.get("text") as? String)?.let { outBuf.append(it) }
                        val parts = (sc["modelTurn"] as? Map<*, *>)?.get("parts") as? List<*>
                        if (parts != null) {
                            for (p in parts) {
                                val inline = (p as? Map<*, *>)?.get("inlineData") as? Map<*, *> ?: continue
                                val mime = inline["mimeType"] as? String ?: continue
                                val b64 = inline["data"] as? String ?: continue
                                if (mime.contains("audio/pcm")) {
                                    val audio = try { Base64.getDecoder().decode(b64) } catch (_: Exception) { null }
                                    if (audio != null && audio.isNotEmpty()) {
                                        gotAudio = true
                                        onAudio(audio)
                                    }
                                }
                            }
                        }
                        if (inBuf.isNotEmpty() || outBuf.isNotEmpty()) {
                            onText(inBuf.toString().trim(), outBuf.toString().trim())
                        }
                        if (sc["turnComplete"] == true) latch.countDown()
                    }
                    override fun onClosed(code: Int, reason: String) { latch.countDown() }
                    override fun onFailure(error: Exception) { latch.countDown() }
                })
                conn.sendText(Json.write(setup, pretty = false))
                latch.await(15, java.util.concurrent.TimeUnit.SECONDS)
            } catch (e: Exception) {
                Log.d("gemini live speak failed: ${e.message ?: e.javaClass.simpleName}")
            } finally {
                try { conn?.close(1000, "done") } catch (_: Exception) {}
            }
            return gotAudio
        }

        fun guessLanguage(text: String, fallback: String): String {
            var hasJa = false; var hasKo = false; var hasZh = false
            text.codePoints().forEach { cp ->
                if (cp in 0x3040..0x30FF) hasJa = true
                else if (cp in 0xAC00..0xD7AF) hasKo = true
                else if (cp in 0x4E00..0x9FFF) hasZh = true
            }
            return when {
                hasJa -> "ja"
                hasKo -> "ko"
                hasZh -> "zh-CN"
                else -> if (fallback.startsWith("en")) "en" else "en"
            }
        }
    }
}
