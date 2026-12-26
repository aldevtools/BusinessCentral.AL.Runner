// The culture of AL code in a report (request `culture`). The runtime decides which code has which (al-vm
// reports/dotnet_culture.rs): the culture of the report's format region, or, where BC's space before AM and PM is not measured, the
// time patterns of .NET's own en-US data with U+202F. After that code the start culture is back.
using System.Globalization;

namespace AlDotNetSidecar;

public sealed class RegionCulture
{
    /// The session's culture object, with BC's plain space (Program.cs).
    readonly CultureInfo start = CultureInfo.CurrentCulture;
    CultureInfo? region;
    string? name;
    string[] formats = [];

    /// `region`: `de-DE`, `en-GB` or `en-US` (.NET's patterns). Null: the start culture. A culture that AL code set stays whatever
    /// the runtime asks for, and so does a copy of the start culture whose formats AL code changed.
    public void Set(string? next)
    {
        if (next == name) return;
        var ours = region ?? start;
        var culture = next == null ? start : Culture(next);
        var changed = name == "en-US" && !SessionGuard.Formats(ours).SequenceEqual(formats);
        if (!changed && ReferenceEquals(CultureInfo.CurrentCulture, ours))
        {
            CultureInfo.CurrentCulture = culture;
            if (ReferenceEquals(CultureInfo.DefaultThreadCurrentCulture, ours)) CultureInfo.DefaultThreadCurrentCulture = culture;
            region = next == null ? null : culture;
            formats = SessionGuard.Formats(culture);
        }
        else region = null;
        name = next;
    }

    CultureInfo Culture(string name) => name switch
    {
        "en-US" => WithNetPatterns(),
        // The short date and the two times are pinned (corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion). The long date and
        // the separators are what a local BC 29.0 gave: .NET's data for them depend on the ICU version of the machine.
        "de-DE" => Region(name, "dd.MM.yyyy", "dddd, d. MMMM yyyy", ".", ","),
        "en-GB" => Region(name, "dd/MM/yyyy", "dd MMMM yyyy", ",", "."),
        _ => throw new Refusal($"the culture of the format region '{name}' is not measured"),
    };

    static CultureInfo Region(string name, string shortDate, string longDate, string group, string point)
    {
        var c = new CultureInfo(name);
        var (dates, numbers) = (c.DateTimeFormat, c.NumberFormat);
        dates.ShortDatePattern = shortDate;
        dates.LongDatePattern = longDate;
        dates.ShortTimePattern = "HH:mm";
        dates.LongTimePattern = "HH:mm:ss";
        numbers.NumberGroupSeparator = group;
        numbers.NumberDecimalSeparator = point;
        numbers.NegativeSign = "-";
        return c;
    }

    CultureInfo WithNetPatterns()
    {
        var c = (CultureInfo)start.Clone();
        var net = new CultureInfo("en-US").DateTimeFormat;
        if (c.DateTimeFormat.LongTimePattern == Program.LongTime) c.DateTimeFormat.LongTimePattern = net.LongTimePattern;
        if (c.DateTimeFormat.ShortTimePattern == Program.ShortTime) c.DateTimeFormat.ShortTimePattern = net.ShortTimePattern;
        return c;
    }

    /// The end of a session: `SessionGuard.Reset` puts the culture back.
    public void Forget() => (region, name) = (null, null);
}
