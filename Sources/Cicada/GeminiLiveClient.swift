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
}
