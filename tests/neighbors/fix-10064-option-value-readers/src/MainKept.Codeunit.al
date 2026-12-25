// `SetFilter(F, '%1..%2', X, X)` on an Option field without OptionCaption: GetFilter and GetFilters show both ends, as
// BC does in open corpus probe 2594 (TranslatedOptionCaptionFiltersDa.al:377-383, :418-424). Main showed one.
codeunit 91611 "OVR Main Kept"
{
    Subtype = Test;

    [Test]
    procedure NoCaptionEqualConstants()
    var
        Row: Record "LT DK Row";
    begin
        Row.SetFilter(NoOptionCaption, '%1..%2', Row.NoOptionCaption::Bb, Row.NoOptionCaption::Bb);
        Check(Row.GetFilter(NoOptionCaption) + ' # ' + Row.GetFilters(), 'Bb..Bb # NoOptionCaption: Bb..Bb');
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
        Check(Row.GetFilter(NoOptionCaption), 'Bb..Bb');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('want [%1] got [%2]', Want, Got);
    end;
}
