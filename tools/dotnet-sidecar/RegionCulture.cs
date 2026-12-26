// The current culture while code of a report with a format region runs (request `culture`). The runtime decides when and which
// (al-vm reports/dotnet_culture.rs); this class switches the thread's culture and puts the one before it back.
using System.Globalization;

namespace AlDotNetSidecar;

public sealed class RegionCulture
{
    CultureInfo? before, region;

    /// `name`: the region whose culture becomes the current one. Null: that code ended, so the culture from before it comes
    /// back, except where AL code set another one in the report: that one stays, as in a report without a region.
    public void Set(string? name)
    {
        if (name != null)
        {
            var next = Culture(name);
            before ??= CultureInfo.CurrentCulture;
            CultureInfo.CurrentCulture = region = next;
            return;
        }
        if (before != null && ReferenceEquals(CultureInfo.CurrentCulture, region)) CultureInfo.CurrentCulture = before;
        Forget();
    }

    /// BC's settings of a region where they can differ from those of the culture data here, which also depends on the ICU
    /// version of the machine: long date, short date, short time, group separator of numbers
    /// (corpus-pr2908:"DOT ReportCulture Tests"/ReportCulture_RegionSettings). The long time adds the seconds.
    static readonly Dictionary<string, (string LongDate, string ShortDate, string ShortTime, string Group)> Settings = new()
    {
        ["de-DE"] = ("dddd, d. MMMM yyyy", "dd.MM.yyyy", "HH:mm", "."),
        ["en-GB"] = ("dd MMMM yyyy", "dd/MM/yyyy", "HH:mm", ","),
        ["en-AU"] = ("dddd d MMMM yyyy", "d/M/yyyy", "h:mm tt", ","),
        ["fr-FR"] = ("dddd d MMMM yyyy", "dd/MM/yyyy", "HH:mm", "\u00A0"),
        ["de-CH"] = ("dddd, d. MMMM yyyy", "dd.MM.yyyy", "HH:mm", "\u2019"),
        ["de-AT"] = ("dddd, d. MMMM yyyy", "dd.MM.yyyy", "HH:mm", "\u00A0"),
        ["ja-JP"] = ("yyyy\u5E74M\u6708d\u65E5dddd", "yyyy/MM/dd", "H:mm", ","),
        ["es-ES"] = ("dddd, d 'de' MMMM 'de' yyyy", "dd/MM/yyyy", "H:mm", "."),
        ["da-DK"] = ("dddd 'den' d. MMMM yyyy", "dd-MM-yyyy", "HH:mm", "."),
        ["nl-NL"] = ("dddd d MMMM yyyy", "d-M-yyyy", "HH:mm", "."),
        ["it-IT"] = ("dddd d MMMM yyyy", "dd/MM/yyyy", "HH:mm", "."),
        ["sv-SE"] = ("'den 'd MMMM yyyy", "yyyy-MM-dd", "HH:mm", "\u00A0"),
        ["nb-NO"] = ("dddd d. MMMM yyyy", "dd.MM.yyyy", "HH:mm", "\u00A0"),
        ["pt-BR"] = ("dddd, d 'de' MMMM 'de' yyyy", "dd/MM/yyyy", "HH:mm", "."),
    };

    static CultureInfo Culture(string name)
    {
        if (!Settings.TryGetValue(name, out var bc)) throw new Refusal($"the culture of the format region '{name}' is not measured");
        var c = (CultureInfo)CultureInfo.GetCultureInfo(name).Clone();
        var dates = c.DateTimeFormat;
        dates.LongDatePattern = bc.LongDate;
        dates.ShortDatePattern = bc.ShortDate;
        dates.ShortTimePattern = bc.ShortTime;
        dates.LongTimePattern = bc.ShortTime.Replace("mm", "mm:ss");
        dates.TimeSeparator = ":";
        c.NumberFormat.NumberGroupSeparator = bc.Group;
        c.NumberFormat.NegativeSign = "-";
        return CultureInfo.ReadOnly(c);
    }

    /// The end of a session: `SessionGuard.Reset` puts the culture back.
    public void Forget() => before = region = null;
}
