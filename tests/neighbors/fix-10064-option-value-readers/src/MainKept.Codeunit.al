// `SetFilter(F, '%1..%2', X, X)` on an Option field outside the measured shapes (no OptionCaption, so no caption a
// translation could change): GetFilter and GetFilters keep main's text. Nothing on BC measures this text.
codeunit 91611 "OVR Main Kept"
{
    Subtype = Test;

    [Test]
    procedure NoCaptionEqualConstants()
    var
        Row: Record "LT DK Row";
    begin
        Row.SetFilter(NoOptionCaption, '%1..%2', Row.NoOptionCaption::Bb, Row.NoOptionCaption::Bb);
        Check(Row.GetFilter(NoOptionCaption) + ' # ' + Row.GetFilters(), 'Bb # NoOptionCaption: Bb');
    end;

    [Test]
    procedure NoCaptionEqualVariants()
    var
        Row: Record "LT DK Row";
        V: Variant;
    begin
        Row.NoOptionCaption := Row.NoOptionCaption::Bb;
        V := Row.NoOptionCaption;
        Row.SetFilter(NoOptionCaption, '%1..%2', V, V);
        Check(Row.GetFilter(NoOptionCaption), 'Bb');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('want [%1] got [%2]', Want, Got);
    end;
}
