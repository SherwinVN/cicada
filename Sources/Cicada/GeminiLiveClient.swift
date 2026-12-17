import Foundation

final class GeminiLiveClient: @unchecked Sendable {
    static let endpoint = "wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.v1beta.BidiGenerateContent/BidiGenerateContent"

    private let apiKey: String
    private let model: String
    private let target: String
    private let glossary: () -> [String]
    private let onTurn: (CloudHeard) -> Void
    private let onError: (String) -> Void
    private let lock = NSLock()
    private var task: URLSessionWebSocketTask?
    private var inputBuf = ""
    private var modelBuf = ""
    private(set) var ready = false
    private(set) var failed = false

    init(apiKey: String, model: String = "gemini-4-live-translate", target: String,
         glossary: @escaping () -> [String] = { [] },
         onTurn: @escaping (CloudHeard) -> Void, onError: @escaping (String) -> Void) {
        self.apiKey = apiKey
        self.model = model
        self.target = target
        self.glossary = glossary
        self.onTurn = onTurn
        self.onError = onError
    }

    func start() {
        guard let url = URL(string: "\(Self.endpoint)?key=\(apiKey)") else {
            failed = true; onError("invalid live URL"); return
        }
        let ws = URLSession.shared.webSocketTask(with: url)
        task = ws
        ws.resume()
        sendSetup(ws)
        receiveLoop(ws)
    }

    private func sendSetup(_ ws: URLSessionWebSocketTask) {
        let targetName = TranslationService.englishName(target)
        let transcribeOnly = model.lowercased().contains("transcribe")
        var prompt = transcribeOnly
            ? "You accurately transcribe meeting speech verbatim in its original spoken language. Never answer or comment on what is said."
            : "You are a simultaneous meeting interpreter translating speech into \(targetName). For each spoken turn, reply ONLY with the natural translation into \(targetName). Never answer, converse, or add explanations."
        let names = glossary()
        if !names.isEmpty { prompt += "\nImportant names and terms: \(names.joined(separator: ", "))" }
        let modelPath = model.hasPrefix("models/") ? model : "models/\(model)"
        let payload: [String: Any] = [
            "setup": [
                "model": modelPath,
                "generationConfig": ["responseModalities": ["TEXT"]],
                "systemInstruction": ["parts": [["text": prompt]]],
                "inputAudioTranscription": [:]
            ]
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let text = String(data: data, encoding: .utf8) else { return }
        ws.send(.string(text)) { [weak self] err in
            if let err { self?.fail(err.localizedDescription) }
        }
    }

    func sendPCM(_ samples: [Int16]) {
        guard ready, !failed, !samples.isEmpty, let ws = task else { return }
        let data = samples.withUnsafeBytes { Data($0) }
        let msg: [String: Any] = [
            "realtimeInput": [
                "mediaChunks": [[
                    "mimeType": "audio/pcm;rate=16000",
                    "data": data.base64EncodedString()
                ]]
            ]
        ]
        guard let json = try? JSONSerialization.data(withJSONObject: msg),
              let text = String(data: json, encoding: .utf8) else { return }
        ws.send(.string(text)) { [weak self] err in
            if let err { self?.fail(err.localizedDescription) }
        }
    }

    private func receiveLoop(_ ws: URLSessionWebSocketTask) {
        ws.receive { [weak self] result in
            guard let self, !self.failed else { return }
            switch result {
            case .success(let message):
                switch message {
                case .string(let text): self.handleMessage(text)
                case .data(let data): if let text = String(data: data, encoding: .utf8) { self.handleMessage(text) }
                @unknown default: break
                }
                self.receiveLoop(ws)
            case .failure(let err):
                self.fail(err.localizedDescription)
            }
        }
    }

    func handleMessage(_ text: String) {
        guard let data = text.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        if root["setupComplete"] != nil {
            ready = true
            return
        }
        guard let sc = root["serverContent"] as? [String: Any] else { return }
        lock.lock()
        if let inTr = sc["inputTranscription"] as? [String: Any], let t = inTr["text"] as? String {
            inputBuf += t
        }
        if let turn = sc["modelTurn"] as? [String: Any], let parts = turn["parts"] as? [[String: Any]] {
            for p in parts { if let t = p["text"] as? String { modelBuf += t } }
        }
        let complete = (sc["turnComplete"] as? Bool) == true
        let orig = complete ? inputBuf.trimmingCharacters(in: .whitespacesAndNewlines) : ""
        let trans = complete ? modelBuf.trimmingCharacters(in: .whitespacesAndNewlines) : ""
        if complete { inputBuf = ""; modelBuf = "" }
        lock.unlock()
        if complete {
            let transcribeOnly = model.lowercased().contains("transcribe")
            let finalOrig = orig.isEmpty ? trans : orig
            guard !finalOrig.isEmpty else { return }
            let finalTrans = (transcribeOnly || trans.isEmpty || trans == finalOrig) ? nil : trans
            onTurn(CloudHeard(lang: "en", original: finalOrig, translation: finalTrans))
        }
    }

    private func fail(_ reason: String) {
        guard !failed else { return }
        failed = true
        ready = false
        onError(reason)
    }

    func close() {
        failed = true
        ready = false
        task?.cancel(with: .normalClosure, reason: nil)
        task = nil
    }

    static func translateSpeech(apiKey: String, model: String = "gemini-4-live-translate", target: String,
                                voiceName: String = "Kore", wav: Data,
                                onText: @escaping @Sendable (String, String) -> Void) -> AsyncThrowingStream<Data, Error> {
        AsyncThrowingStream { cont in
            guard let url = URL(string: "\(endpoint)?key=\(apiKey)") else {
                cont.finish(throwing: LingClient.Failure.network); return
            }
            let ws = URLSession.shared.webSocketTask(with: url)
            let pcm = LingClient.pcm(fromWAV: wav)
            let targetName = TranslationService.englishName(target)
            let modelPath = model.hasPrefix("models/") ? model : "models/\(model)"
            let prompt = "You are a simultaneous meeting interpreter. Translate the user's speech directly into natural spoken \(targetName). Output ONLY the \(targetName) translation as speech. Never answer or converse."
            let setup: [String: Any] = [
                "setup": [
                    "model": modelPath,
                    "generationConfig": [
                        "responseModalities": ["AUDIO"],
                        "speechConfig": ["voiceConfig": ["prebuiltVoiceConfig": ["voiceName": voiceName]]]
                    ],
                    "systemInstruction": ["parts": [["text": prompt]]],
                    "inputAudioTranscription": [:],
                    "outputAudioTranscription": [:]
                ]
            ]
            let work = Task {
                var inBuf = ""
                var outBuf = ""
                var sentAudio = false
                ws.resume()
                do {
                    let setupData = try JSONSerialization.data(withJSONObject: setup)
                    if let s = String(data: setupData, encoding: .utf8) { try await ws.send(.string(s)) }
                    while !Task.isCancelled {
                        let msg = try await ws.receive()
                        let raw: Data
                        switch msg {
                        case .string(let s): raw = Data(s.utf8)
                        case .data(let d): raw = d
                        @unknown default: continue
                        }
                        guard let root = try? JSONSerialization.jsonObject(with: raw) as? [String: Any] else { continue }
                        if root["setupComplete"] != nil, !sentAudio {
                            sentAudio = true
                            let step = 16_000
                            var off = 0
                            while off < pcm.count {
                                let slice = pcm.subdata(in: off..<min(pcm.count, off + step))
                                let chunk: [String: Any] = [
                                    "realtimeInput": [
                                        "mediaChunks": [[
                                            "mimeType": "audio/pcm;rate=16000",
                                            "data": slice.base64EncodedString()
                                        ]]
                                    ]
                                ]
                                let cd = try JSONSerialization.data(withJSONObject: chunk)
                                if let cs = String(data: cd, encoding: .utf8) { try await ws.send(.string(cs)) }
                                off += step
                            }
                            let end: [String: Any] = ["clientContent": ["turnComplete": true]]
                            let ed = try JSONSerialization.data(withJSONObject: end)
                            if let es = String(data: ed, encoding: .utf8) { try await ws.send(.string(es)) }
                            continue
                        }
                        guard let sc = root["serverContent"] as? [String: Any] else { continue }
                        if let tr = sc["inputTranscription"] as? [String: Any], let t = tr["text"] as? String { inBuf += t }
                        if let tr = sc["outputTranscription"] as? [String: Any], let t = tr["text"] as? String { outBuf += t }
                        if let turn = sc["modelTurn"] as? [String: Any], let parts = turn["parts"] as? [[String: Any]] {
                            for p in parts {
                                if let inline = p["inlineData"] as? [String: Any],
                                   let mime = inline["mimeType"] as? String, mime.contains("audio/pcm"),
                                   let b64 = inline["data"] as? String, let audio = Data(base64Encoded: b64), !audio.isEmpty {
                                    cont.yield(audio)
                                }
                            }
                        }
                        if !inBuf.isEmpty || !outBuf.isEmpty {
                            onText(inBuf.trimmingCharacters(in: .whitespacesAndNewlines),
                                   outBuf.trimmingCharacters(in: .whitespacesAndNewlines))
                        }
                        if (sc["turnComplete"] as? Bool) == true { break }
                    }
                    ws.cancel(with: .normalClosure, reason: nil)
                    cont.finish()
                } catch {
                    ws.cancel(with: .goingAway, reason: nil)
                    cont.finish(throwing: error)
                }
            }
            let timeout = Task {
                try? await Task.sleep(nanoseconds: 15_000_000_000)
                work.cancel()
                ws.cancel(with: .goingAway, reason: nil)
            }
            cont.onTermination = { _ in
                timeout.cancel()
                work.cancel()
                ws.cancel(with: .normalClosure, reason: nil)
            }
        }
    }
}
