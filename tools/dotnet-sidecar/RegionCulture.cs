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
    string? name;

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
    /// without a region, so what AL code writes to it stays (corpus-pr2908:"DOT RcFormats Tests"/RcFormats_Number_OnOpenPage). A
    /// pattern that AL code changed is left alone.
    void NetTimePatterns(bool give)
    {
        var (f, net) = (start.DateTimeFormat, new CultureInfo("en-US").DateTimeFormat);
        var bc = (Long: Program.LongTime, Short: Program.ShortTime);
        var own = (Long: net.LongTimePattern, Short: net.ShortTimePattern);
        var (from, to) = give ? (bc, own) : (own, bc);
        if (f.LongTimePattern == from.Long) f.LongTimePattern = to.Long;
        if (f.ShortTimePattern == from.Short) f.ShortTimePattern = to.Short;
    }

    Region Of(string name)
    {
        if (!regions.TryGetValue(name, out var r))
            regions[name] = r = name switch
            {
                // The short date and the two times: corpus:"LT DotNet DtAmPmSpace"/AmPm_ReportFormatRegion. The other settings are
                // those of corpus-pr2908:"DOT ReportCulture Tests"/ReportCulture_RegionSettings, written here because .NET's
                // data for them depend on the ICU version of the machine.
                "de-DE" => new(name, "dd.MM.yyyy", "dddd, d. MMMM yyyy", ".", ","),
                "en-GB" => new(name, "dd/MM/yyyy", "dd MMMM yyyy", ",", "."),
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

    /// Adds to the reply of a call which formats of a region it read: `d` the dates', `n` the numbers'.
    public void Note(JsonObject reply)
    {
        if (TakeUse() is { Length: > 0 } use) reply["regionUse"] = use;
    }

    /// The end of a session: the session's culture object is as it was; `SessionGuard.Reset` makes it the current one.
    public void Forget() => Set(null);

    /// The culture of a region: its formats are read-only, as on BC (corpus-pr2908:"DOT RcFormats Tests"/RcFormats_Date_OnPreReport), and
    /// it notes that a call read them.
    sealed class Region : CultureInfo
    {
        readonly DateTimeFormatInfo dates;
        readonly NumberFormatInfo numbers;
        bool datesRead, numbersRead;

        public Region(string name, string shortDate, string longDate, string group, string point) : base(name)
        {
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
            set => throw new InvalidOperationException("Instance is read-only.");
        }

        public override NumberFormatInfo NumberFormat
        {
            get { numbersRead = true; return numbers; }
            set => throw new InvalidOperationException("Instance is read-only.");
        }

        /// A copy of its own, with formats that AL code can change, as on BC (corpus-pr2908:"DOT RcFormats Tests"/RcFormats_Copy_PropertyDe).
        public override object Clone()
        {
            datesRead = numbersRead = true;
            return new CultureInfo(Name) { DateTimeFormat = (DateTimeFormatInfo)dates.Clone(), NumberFormat = (NumberFormatInfo)numbers.Clone() };
        }

        public bool Used => datesRead || numbersRead;

        public string TakeUse()
        {
            var use = (datesRead ? "d" : "") + (numbersRead ? "n" : "");
            datesRead = numbersRead = false;
            return use;
        }
    }
}
