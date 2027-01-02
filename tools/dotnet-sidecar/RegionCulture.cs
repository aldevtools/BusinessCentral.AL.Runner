// The culture of AL code in a place where BC's space before AM and PM is not measured (request `culture`). The runtime decides
// which places these are (al-vm reports/dotnet_culture.rs); there the session's culture has the time patterns of .NET's own en-US
// data, with U+202F, and after them BC's are back.
using System.Globalization;

namespace AlDotNetSidecar;

public sealed class RegionCulture
{
    /// The session's culture object, with BC's plain space (Program.cs).
    readonly CultureInfo start = CultureInfo.CurrentCulture;
    readonly DateTimeFormatInfo formats = CultureInfo.CurrentCulture.DateTimeFormat;
    string? name;
    /// AL code wrote this pattern of `formats`, so no switch changes it.
    bool longWritten, shortWritten;
    /// The FullDateTimePattern AL code wrote: .NET drops it when the LongTimePattern is set, so a switch sets it again.
    string? full;

    /// `en-US`: .NET's time patterns. Null: BC's.
    public void Set(string? next)
    {
        if (next == name) return;
        if (next is not (null or "en-US")) throw new Refusal($"the culture of the format region '{next}' is not measured");
        name = next;
        NetTimePatterns(next != null);
    }

    /// Changes the one culture object of the session, as the session has one in every place, so what AL code writes to its formats
    /// stays: a pattern that AL code wrote is left alone, whatever its value.
    void NetTimePatterns(bool give)
    {
        var net = new CultureInfo("en-US").DateTimeFormat;
        if (!longWritten) formats.LongTimePattern = give ? net.LongTimePattern : Program.LongTime;
        if (!shortWritten) formats.ShortTimePattern = give ? net.ShortTimePattern : Program.ShortTime;
        if (full != null) formats.FullDateTimePattern = full;
    }

    /// AL code set the property `member` of `target` to `value`, or called its SetAllDateTimePatterns for the format `value`.
    public void Written(object? target, string member, object? value)
    {
        if (!ReferenceEquals(target, formats)) return;
        switch (member)
        {
            case nameof(DateTimeFormatInfo.FullDateTimePattern): full = (string?)value; break;
            case nameof(DateTimeFormatInfo.LongDatePattern): full = null; break;
            case nameof(DateTimeFormatInfo.LongTimePattern): (longWritten, full) = (true, null); break;
            case nameof(DateTimeFormatInfo.ShortTimePattern): shortWritten = true; break;
            case nameof(DateTimeFormatInfo.SetAllDateTimePatterns):
                longWritten |= value is 'T';
                shortWritten |= value is 't';
                if (value is 'D' or 'T') full = null;
                break;
        }
    }

    /// The end of a session: the culture object is as it was.
    public void Forget()
    {
        Set(null);
        (longWritten, shortWritten, full) = (false, false, null);
    }
}
