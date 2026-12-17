using System.Net.WebSockets;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace Cicada;

public sealed class GeminiLiveClient : IAsyncDisposable
{
    readonly string apiKey;
    readonly string model;
    readonly string target;
    readonly Func<IReadOnlyList<string>> glossary;
    readonly Action<Heard> onTurn;
    readonly Action<string> onError;
    readonly SemaphoreSlim sendLock = new(1, 1);
    readonly StringBuilder inputBuf = new();
    readonly StringBuilder modelBuf = new();
    ClientWebSocket? ws;
    CancellationTokenSource? cts;

    public bool Ready { get; private set; }
    public bool Failed { get; private set; }

    public GeminiLiveClient(string apiKey, string model, string target, Func<IReadOnlyList<string>> glossary,
        Action<Heard> onTurn, Action<string> onError)
    {
        this.apiKey = apiKey;
        this.model = model;
        this.target = target;
        this.glossary = glossary;
        this.onTurn = onTurn;
        this.onError = onError;
    }

    public async Task StartAsync(CancellationToken ct = default)
    {
        cts = CancellationTokenSource.CreateLinkedTokenSource(ct);
        ws = new ClientWebSocket();
        try
        {
            await ws.ConnectAsync(new Uri($"{AIProvider.GeminiLiveWs}?key={apiKey}"), cts.Token);
            await SendSetupAsync(cts.Token);
            _ = Task.Run(() => ReceiveLoopAsync(cts.Token), cts.Token);
        }
        catch (Exception ex)
        {
            Fail(ex.Message);
        }
    }

    async Task SendSetupAsync(CancellationToken ct)
    {
        var targetName = Languages.EnglishName(target);
        var transcribeOnly = model.Contains("transcribe", StringComparison.OrdinalIgnoreCase);
        var prompt = transcribeOnly
            ? "You accurately transcribe meeting speech verbatim in its original spoken language. Never answer or comment on what is said."
            : $"You are a simultaneous meeting interpreter translating speech into {targetName}. For each spoken turn, reply ONLY with the natural translation into {targetName}. Never answer, converse, or add explanations.";
        var names = glossary();
        if (names.Count > 0) prompt += "\nImportant names and terms: " + string.Join(", ", names);
        var modelPath = model.StartsWith("models/") ? model : $"models/{model}";
        var setup = new JsonObject
        {
            ["setup"] = new JsonObject
            {
                ["model"] = modelPath,
                ["generationConfig"] = new JsonObject { ["responseModalities"] = new JsonArray("TEXT") },
                ["systemInstruction"] = new JsonObject { ["parts"] = new JsonArray(new JsonObject { ["text"] = prompt }) },
                ["inputAudioTranscription"] = new JsonObject(),
            }
        };
        await SendTextAsync(setup.ToJsonString(), ct);
    }

    public async Task SendPcmAsync(short[] samples, CancellationToken ct = default)
    {
        if (!Ready || Failed || samples.Length == 0) return;
        var bytes = new byte[samples.Length * 2];
        Buffer.BlockCopy(samples, 0, bytes, 0, bytes.Length);
        var msg = new JsonObject
        {
            ["realtimeInput"] = new JsonObject
            {
                ["mediaChunks"] = new JsonArray(new JsonObject
                {
                    ["mimeType"] = "audio/pcm;rate=16000",
                    ["data"] = Convert.ToBase64String(bytes),
                })
            }
        };
        await SendTextAsync(msg.ToJsonString(), ct);
    }

    async Task SendTextAsync(string text, CancellationToken ct)
    {
        if (ws is null || ws.State != WebSocketState.Open) return;
        var data = Encoding.UTF8.GetBytes(text);
        await sendLock.WaitAsync(ct);
        try { await ws.SendAsync(data, WebSocketMessageType.Text, true, ct); }
        catch (Exception ex) { Fail(ex.Message); }
        finally { sendLock.Release(); }
    }

    async Task ReceiveLoopAsync(CancellationToken ct)
    {
        var buf = new byte[16 * 1024];
        using var ms = new MemoryStream();
        try
        {
            while (ws is not null && ws.State == WebSocketState.Open && !ct.IsCancellationRequested)
            {
                var res = await ws.ReceiveAsync(buf, ct);
                if (res.MessageType == WebSocketMessageType.Close) { Fail("closed"); return; }
                ms.Write(buf, 0, res.Count);
                if (res.EndOfMessage)
                {
                    var text = Encoding.UTF8.GetString(ms.ToArray());
                    ms.SetLength(0);
                    HandleMessage(text);
                }
            }
        }
        catch (Exception ex) when (!ct.IsCancellationRequested) { Fail(ex.Message); }
    }

    public void HandleMessage(string text)
    {
        JsonObject? root;
        try { root = JsonNode.Parse(text) as JsonObject; } catch (JsonException) { return; }
        if (root is null) return;
        if (root.ContainsKey("setupComplete")) { Ready = true; return; }
        if (root["serverContent"] is not JsonObject sc) return;
        if (sc["inputTranscription"]?["text"]?.GetValue<string>() is { Length: > 0 } inText) inputBuf.Append(inText);
        if (sc["modelTurn"]?["parts"] is JsonArray parts)
        {
            foreach (var p in parts)
                if (p?["text"]?.GetValue<string>() is { Length: > 0 } t) modelBuf.Append(t);
        }
        if (sc["turnComplete"]?.GetValue<bool>() == true)
        {
            var orig = inputBuf.ToString().Trim();
            var trans = modelBuf.ToString().Trim();
            inputBuf.Clear();
            modelBuf.Clear();
            var transcribeOnly = model.Contains("transcribe", StringComparison.OrdinalIgnoreCase);
            var finalOrig = orig.Length > 0 ? orig : trans;
            if (finalOrig.Length == 0) return;
            var finalTrans = transcribeOnly || trans.Length == 0 || trans == finalOrig ? null : trans;
            onTurn(new Heard("en", finalOrig, finalTrans));
        }
    }

    void Fail(string reason)
    {
        if (Failed) return;
        Failed = true;
        Ready = false;
        onError(reason);
    }

    public async ValueTask DisposeAsync()
    {
        Failed = true;
        Ready = false;
        cts?.Cancel();
        if (ws is not null)
        {
            try { if (ws.State == WebSocketState.Open) await ws.CloseAsync(WebSocketCloseStatus.NormalClosure, "done", CancellationToken.None); }
            catch { }
            ws.Dispose();
        }
        cts?.Dispose();
        sendLock.Dispose();
    }
}
