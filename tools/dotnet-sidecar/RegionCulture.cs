// The culture of AL code in a report (request `culture`). The runtime decides which code has which (al-vm
// reports/dotnet_culture.rs): the culture of the report's format region, or, where BC's space before AM and PM is not measured, the
// session's with the time patterns of .NET's own en-US data, with U+202F. After that code the session's culture is back.
using System.Globalization;
using System.Reflection;
using System.Text.Json.Nodes;

namespace AlDotNetSidecar;

public sealed class RegionCulture
{
    /// The session's culture object, with BC's plain space (Program.cs).
    readonly CultureInfo start = CultureInfo.CurrentCulture;
    readonly Dictionary<string, Region> regions = [];
    Region? region;
    readonly DateTimeFormatInfo formats = CultureInfo.CurrentCulture.DateTimeFormat;
    string? name;
    /// AL code wrote this pattern of `formats`, so no switch changes it.
    bool longWritten, shortWritten;
    /// The FullDateTimePattern AL code wrote: .NET drops it when the LongTimePattern is set, so a switch sets it again.
    string? full;

    public RegionCulture()
    {
        // .NET keeps the region of the culture at its first read, which on BC is the session's: a report's region does not change it
        // (corpus-pr2908:"DOT RcFormats Tests"/RcFormats_Info_PropertyDe).
        _ = RegionInfo.CurrentRegion;
    }

    /// `next`: `de-DE`, `en-GB`, or `en-US` for .NET's time patterns in the session's culture. Null: the session's culture. A culture
    /// that AL code set stays whatever the runtime asks for.
    public void Set(string? next)
    {
        if (next == name) return;
        if (name == "en-US") NetTimePatterns(false);
        if (next == "en-US") NetTimePatterns(true);
        name = next;
        CultureInfo from = region ?? start;
        region = next is null or "en-US" ? null : Of(next);
        CultureInfo to = region ?? start;
        if (ReferenceEquals(CultureInfo.CurrentCulture, from)) CultureInfo.CurrentCulture = to;
        if (ReferenceEquals(CultureInfo.DefaultThreadCurrentCulture, from)) CultureInfo.DefaultThreadCurrentCulture = to;
    }

    /// Gives the session's culture .NET's own time patterns, or takes them back. BC too has one object in every place of a report
    /// without a region, so what AL code writes to it stays (corpus-pr2908:"DOT RcFormats Tests"/RcFormats_Number_OnOpenPage): a
    /// pattern that AL code wrote is left alone, whatever its value.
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

    Region Of(string name)
    {
        if (!regions.TryGetValue(name, out var r))
            regions[name] = r = name switch
            {
                // The short date and the two times: corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion. The other settings are
                // those of corpus-pr2908:"DOT ReportCulture Tests"/ReportCulture_RegionSettings, written here because .NET's
                // data for them depend on the ICU version of the machine.
                "de-DE" => Region.Make(name, "dd.MM.yyyy", "dddd, d. MMMM yyyy", ".", ",", ";"),
                "en-GB" => Region.Make(name, "dd/MM/yyyy", "dd MMMM yyyy", ",", ".", ","),
                _ => throw new Refusal($"the culture of the format region '{name}' is not measured"),
            };
        return r;
    }

    /// Calls `m`. A call whose outcome the session's culture gives too rests on no region: `Parse('2023-04-03')`, `ToString('MMMM')`
    /// in en-GB. Only a method of a plain value or text is asked twice, so the second call changes nothing.
    public object? Invoke(MethodInfo m, object? target, object?[] args)
    {
        object? result = null;
        Exception? failure = null;
        try { return result = m.Invoke(target, args); }
        catch (TargetInvocationException e) { failure = e.InnerException; throw; }
        finally
        {
            if (Used() && IsPlain(m.DeclaringType!) && args.Append(target).All(HoldsPlain)
                && SameInSession(m, target, args, result, failure))
                TakeUse();
        }
    }

    // All regions: AL code can keep a region's culture object and use it where the region counts no more.
    bool Used() => regions.Values.Any(r => r.Used);

    string TakeUse() => string.Concat(regions.Values.Select(r => r.TakeUse()));

    bool SameInSession(MethodInfo m, object? target, object?[] args, object? result, Exception? failure)
    {
        var current = CultureInfo.CurrentCulture;
        CultureInfo.CurrentCulture = start;
        try
        {
            // A copy: a `TryParse` writes its result into the arguments.
            var again = (object?[])args.Clone();
            var other = m.Invoke(target, again);
            return failure == null && Equals(other, result) && again.SequenceEqual(args);
        }
        catch (TargetInvocationException e)
        {
            return failure?.GetType() == e.InnerException?.GetType() && failure?.Message == e.InnerException?.Message;
        }
        finally { CultureInfo.CurrentCulture = current; }
    }

    static bool IsPlain(Type t) => t.IsPrimitive || t == typeof(string) || t == typeof(decimal) || t == typeof(DateTime) || t == typeof(DateTimeOffset) || t == typeof(TimeSpan);

    static bool HoldsPlain(object? v) => v is null or Enum || IsPlain(v.GetType()) || v is object?[] a && a.All(HoldsPlain);

    /// AL code reads `member` of `target` itself. A region's name is pinned, its formats note their own reads, and a value that the
    /// session's culture has too rests on no region.
    public void Reading(object? target, string member)
    {
        if (target is not Region r || member is nameof(CultureInfo.Name) or nameof(ToString) or nameof(CultureInfo.DateTimeFormat)) return;
        var p = typeof(CultureInfo).GetProperty(member);
        if (p == null || !Equals(p.GetValue(r), p.GetValue(start))) r.ReadOther();
    }

    /// Adds to the reply of a call which formats of a region it read: `d` the dates', `n` the numbers' or anything else but the name.
    public void Note(JsonObject reply)
    {
        if (TakeUse() is { Length: > 0 } use) reply["regionUse"] = use;
    }

    /// The end of a session: the session's culture object is as it was; `SessionGuard.Reset` makes it the current one.
    public void Forget()
    {
        Set(null);
        (longWritten, shortWritten, full) = (false, false, null);
        // A request that ended in a refusal left them.
        TakeUse();
    }

    /// The culture of a region: it and its formats are read-only, as on BC
    /// (corpus-pr2908:"DOT RcFormats Tests"/RcFormats_Date_OnPreReport, _List_OnPreReport, _Info_PropertyDe), and it notes that a call read them.
    sealed class Region : CultureInfo
    {
        /// .NET writes the formats of the read-only copy it makes.
        static bool copying;

        readonly DateTimeFormatInfo dates;
        readonly NumberFormatInfo numbers;
        readonly TextInfo text;
        bool datesRead, othersRead;

        /// The read-only culture.
        public static Region Make(string name, string shortDate, string longDate, string group, string point, string list)
        {
            copying = true;
            try { return (Region)ReadOnly(new Region(name, shortDate, longDate, group, point, list)); }
            finally { copying = false; }
        }

        Region(string name, string shortDate, string longDate, string group, string point, string list) : base(name)
        {
            var t = (TextInfo)base.TextInfo.Clone();
            t.ListSeparator = list;
            text = TextInfo.ReadOnly(t);
            var d = (DateTimeFormatInfo)base.DateTimeFormat.Clone();
            d.ShortDatePattern = shortDate;
            d.LongDatePattern = longDate;
            d.ShortTimePattern = "HH:mm";
            d.LongTimePattern = "HH:mm:ss";
            var n = (NumberFormatInfo)base.NumberFormat.Clone();
            n.NumberGroupSeparator = group;
            n.NumberDecimalSeparator = point;
            n.NegativeSign = "-";
            (dates, numbers) = (DateTimeFormatInfo.ReadOnly(d), NumberFormatInfo.ReadOnly(n));
        }

        public override DateTimeFormatInfo DateTimeFormat
        {
            get { datesRead = true; return dates; }
            set => Written();
        }

        public override NumberFormatInfo NumberFormat
        {
            get { othersRead = true; return numbers; }
            set => Written();
        }

        /// The list separator, and the letter case of texts, which the session's culture gives too (`SameInSession`).
        public override TextInfo TextInfo
        {
            get { othersRead = true; return text; }
        }

        static void Written()
        {
            if (!copying) throw new InvalidOperationException("Instance is read-only.");
        }

        public void ReadOther() => othersRead = true;

        /// A copy of its own, with formats that AL code can change, as on BC (corpus-pr2908:"DOT RcFormats Tests"/RcFormats_Copy_PropertyDe).
        public override object Clone()
        {
            datesRead = othersRead = true;
            var copy = new CultureInfo(Name) { DateTimeFormat = (DateTimeFormatInfo)dates.Clone(), NumberFormat = (NumberFormatInfo)numbers.Clone() };
            copy.TextInfo.ListSeparator = text.ListSeparator;
            return copy;
        }

        public bool Used => datesRead || othersRead;

        public string TakeUse()
        {
            var use = (datesRead ? "d" : "") + (othersRead ? "n" : "");
            datesRead = othersRead = false;
            return use;
        }
    }
}
