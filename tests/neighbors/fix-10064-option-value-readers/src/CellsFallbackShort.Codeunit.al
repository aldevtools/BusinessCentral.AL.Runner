// Main refuses these, so they stand alone: no other cell runs after them.
codeunit 91621 "OVR Fallback Short Cells"
{
    Subtype = Test;

    [Test]
    procedure da_short_bb_field()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.Short := Row.Short::Bb;
        R := Format(Row.Short);
        GlobalLanguage(1033);
        if R <> 'B DA' then
            Error('want [B DA] got [%1]', R);
    end;

    [Test]
    procedure da_short_cc_field()
    var
        Row: Record "OVR Fallback Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.Short := Row.Short::Cc;
        R := Format(Row.Short);
        GlobalLanguage(1033);
        if R <> 'Cc' then
            Error('want [Cc] got [%1]', R);
    end;
}
