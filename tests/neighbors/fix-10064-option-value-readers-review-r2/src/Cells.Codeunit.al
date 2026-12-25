codeunit 91661 "TWF Cells"
{
    Subtype = Test;

    [Test]
    procedure da_variant()
    var
        Row: Record "TWF Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Posted;
        V := Row.Opt;
        R := Format(V);
        GlobalLanguage(1033);
        if R <> 'Posted' then
            Error('want [Posted] got [%1]', R);
    end;

    [Test]
    procedure da_getfilter()
    var
        Row: Record "TWF Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Posted;
        Row.SetRange(Opt, Row.Opt::Posted);
        R := Row.GetFilter(Opt);
        GlobalLanguage(1033);
        if R <> 'Posted' then
            Error('want [Posted] got [%1]', R);
    end;

    [Test]
    procedure da_frvalue_text()
    var
        Row: Record "TWF Row";
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        R: Text;
    begin
        GlobalLanguage(1030);
        Row.Opt := Row.Opt::Posted;
        RR.GetTable(Row);
        FR := RR.Field(2);
        R := FR.Value;
        GlobalLanguage(1033);
        if R <> 'Posted' then
            Error('want [Posted] got [%1]', R);
    end;
}
