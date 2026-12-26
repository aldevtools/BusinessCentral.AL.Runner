// The .NET helper process of ADR-014 (DotNet provider seam).
//
// Protocol: strictly one request, one reply, in order, over stdin and stdout. Each message is a
// frame: a 4-byte little-endian length, then that many bytes of UTF-8 JSON. Stdout carries
// protocol bytes only; anything the .NET code prints goes to stderr. The format is internal to
// this process and the Rust `SidecarHost`; the first message is `hello`, which checks the version.
//
// Values are tagged objects, see Marshal.cs. Dispatch is reflection by name, with an overload
// pick on the runtime types of the arguments, as BC's NavAutomationHelper.GetMethodInfo does it
// (see Dispatch.cs).
using System.Globalization;
using System.Text;
using System.Text.Json.Nodes;

namespace AlDotNetSidecar;

public static class Program
{
    /// The time patterns of BC's session culture.
    public const string LongTime = "h:mm:ss tt", ShortTime = "h:mm tt";

    public const int ProtocolVersion = 8;

    public static int Main(string[] args)
    {
        // The oracle's invariant (ADR-014 section 9): culture en-US. The time zone (UTC) and the
        // cleared environment come from the parent when it starts this process.
        var culture = new CultureInfo("en-US");
        var uiCulture = new CultureInfo("en-US");
        CultureInfo.DefaultThreadCurrentCulture = culture;
        CultureInfo.DefaultThreadCurrentUICulture = uiCulture;
        CultureInfo.CurrentCulture = culture;
        CultureInfo.CurrentUICulture = uiCulture;
        // BC's server answers the Windows and DOS code pages (1252, 850, 437) by number and by name; .NET 8 has them only
        // through this provider (part of the shared framework, no NuGet). Pinned by corpus
        // tests/al-language-onprem-dotnet/dotnet/dotnet/RaEncodingCodePages.al:115, :131, :244.
        Encoding.RegisterProvider(CodePagesEncodingProvider.Instance);

        var protocolIn = Console.OpenStandardInput();
        var protocolOut = Console.OpenStandardOutput();
        // Stray Console.Write calls from .NET code under test must not corrupt the protocol.
        Console.SetOut(Console.Error);

        // `--render`: the render process of ADR-040 amendment 2026-11-13b (Render.cs), one per run; else the DotNet
        // sidecar of one session.
        Func<JsonObject, JsonObject> handle;
        Func<Exception, JsonObject> failureOf;
        if (args.Contains("--render"))
        {
            var render = new RenderServer();
            handle = render.Handle;
            failureOf = render.FailureOf;
        }
        else
        {
            // BC's session culture has a plain space before AM and PM, where the data of .NET's ICU has U+202F
            // (corpus:"LT DotNet DtAmPmSpace"/AmPm_ObjectNowAndCulture, current_longtimepattern and
            // current_shorttimepattern). A culture object AL code makes keeps U+202F (en-US_longtimepattern there), and so
            // does the UI culture here, an object of its own: its patterns are not pinned. RegionCulture puts U+202F
            // back in the places of a report that are not measured.
            culture.DateTimeFormat.LongTimePattern = LongTime;
            culture.DateTimeFormat.ShortTimePattern = ShortTime;
            var server = new Server();
            handle = server.Handle;
            failureOf = server.FailureOf;
        }
        while (true)
        {
            byte[]? frame = ReadFrame(protocolIn);
            if (frame == null) return 0;
            JsonObject resp;
            long id = 0;
            bool bye = false;
            try
            {
                var req = JsonNode.Parse(Encoding.UTF8.GetString(frame))!.AsObject();
                id = req["id"]?.GetValue<long>() ?? 0;
                bye = req["op"]?.GetValue<string>() == "bye";
                resp = handle(req);
            }
            catch (Exception ex)
            {
                resp = failureOf(ex);
            }
            resp["id"] = id;
            WriteFrame(protocolOut, Encoding.UTF8.GetBytes(resp.ToJsonString()));
            if (bye) return 0;
        }
    }

    static byte[]? ReadFrame(Stream s)
    {
        var head = new byte[4];
        if (!ReadExactly(s, head)) return null;
        int len = BitConverter.ToInt32(head, 0);
        var body = new byte[len];
        return ReadExactly(s, body) ? body : null;
    }

    static bool ReadExactly(Stream s, byte[] buf)
    {
        int off = 0;
        while (off < buf.Length)
        {
            int n = s.Read(buf, off, buf.Length - off);
            if (n <= 0) return false;
            off += n;
        }
        return true;
    }

    static void WriteFrame(Stream s, byte[] body)
    {
        s.Write(BitConverter.GetBytes(body.Length));
        s.Write(body);
        s.Flush();
    }
}
