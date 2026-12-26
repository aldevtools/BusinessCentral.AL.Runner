// The culture of AL code in a place where BC's space before AM and PM is not measured (request `culture`). The runtime decides
// which places these are (al-vm reports/dotnet_culture.rs); there the current culture has the time patterns of .NET's own en-US
// data, with U+202F, and after them the start culture is back.
using System.Globalization;

namespace AlDotNetSidecar;

public sealed class RegionCulture
{
    /// The session's culture object, with BC's plain space (Program.cs).
    readonly CultureInfo start = CultureInfo.CurrentCulture;
    CultureInfo? region;
    string[] formats = [];

    /// `en-US`: .NET's patterns, as a copy of the start culture. Null: the start culture comes back. A culture that AL code set
    /// stays in both directions, and so does a copy whose formats AL code changed.
    public void Set(string? name)
    {
        if (name != null)
        {
            if (name != "en-US") throw new Refusal($"the culture of the format region '{name}' is not measured");
            if (region != null || !ReferenceEquals(CultureInfo.CurrentCulture, start)) return;
            region = (CultureInfo)start.Clone();
            var (from, to, net) = (start.DateTimeFormat, region.DateTimeFormat, new CultureInfo(name).DateTimeFormat);
            if (from.LongTimePattern == Program.LongTime) to.LongTimePattern = net.LongTimePattern;
            if (from.ShortTimePattern == Program.ShortTime) to.ShortTimePattern = net.ShortTimePattern;
            formats = SessionGuard.Formats(region);
            CultureInfo.CurrentCulture = region;
            if (ReferenceEquals(CultureInfo.DefaultThreadCurrentCulture, start)) CultureInfo.DefaultThreadCurrentCulture = region;
            return;
        }
        if (region != null && SessionGuard.Formats(region).SequenceEqual(formats))
        {
            if (ReferenceEquals(CultureInfo.CurrentCulture, region)) CultureInfo.CurrentCulture = start;
            if (ReferenceEquals(CultureInfo.DefaultThreadCurrentCulture, region)) CultureInfo.DefaultThreadCurrentCulture = start;
        }
        Forget();
    }

    /// The region's culture while it is the current one and has the formats it was made with.
    public CultureInfo? Unchanged =>
        region != null && ReferenceEquals(CultureInfo.CurrentCulture, region) && SessionGuard.Formats(region).SequenceEqual(formats)
            ? region : null;

    /// The end of a session: `SessionGuard.Reset` puts the culture back.
    public void Forget() => region = null;
}
