// The culture of AL code in a place where BC's space before AM and PM is not measured (request `culture`). The runtime decides
// which places these are (al-vm reports/dotnet_culture.rs); there the session's culture has the time patterns of .NET's own en-US
// data, with U+202F, and after them BC's are back.
using System.Globalization;

namespace AlDotNetSidecar;

public sealed class RegionCulture
{
    /// The session's culture object, with BC's plain space (Program.cs).
    readonly CultureInfo start = CultureInfo.CurrentCulture;
    string? name;

    /// `en-US`: .NET's time patterns. Null: BC's.
    public void Set(string? next)
    {
        if (next == name) return;
        if (next is not (null or "en-US")) throw new Refusal($"the culture of the format region '{next}' is not measured");
        name = next;
        NetTimePatterns(next != null);
    }

    /// Changes the one culture object of the session, as the session has one in every place, so what AL code writes to its formats
    /// stays. A pattern that AL code changed is left alone.
    void NetTimePatterns(bool give)
    {
        var (f, net) = (start.DateTimeFormat, new CultureInfo("en-US").DateTimeFormat);
        var bc = (Long: Program.LongTime, Short: Program.ShortTime);
        var own = (Long: net.LongTimePattern, Short: net.ShortTimePattern);
        var (from, to) = give ? (bc, own) : (own, bc);
        if (f.LongTimePattern == from.Long) f.LongTimePattern = to.Long;
        if (f.ShortTimePattern == from.Short) f.ShortTimePattern = to.Short;
    }

    /// The end of a session: the culture object is as it was.
    public void Forget() => Set(null);
}
