// The current culture while a report trigger with a format region runs (request `culture`). The runtime decides when and which
// (al-vm reports/dotnet_culture.rs); this class switches the thread's culture and puts the one before it back.
using System.Globalization;

namespace AlDotNetSidecar;

public sealed class RegionCulture
{
    CultureInfo? before, region;

    /// `name`: the region whose culture becomes the current one. Null: the trigger ended, so the culture from before it comes
    /// back, except where AL code set another one in the trigger: that one stays, as in a report without a region.
    public void Set(string? name)
    {
        if (name != null)
        {
            before ??= CultureInfo.CurrentCulture;
            CultureInfo.CurrentCulture = region = CultureInfo.GetCultureInfo(name);
            return;
        }
        if (before != null && ReferenceEquals(CultureInfo.CurrentCulture, region)) CultureInfo.CurrentCulture = before;
        Forget();
    }

    /// The end of a session: `SessionGuard.Reset` puts the culture back.
    public void Forget() => before = region = null;
}
