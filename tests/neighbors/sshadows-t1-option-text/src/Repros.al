// The reporter's repros of al-runner issues 10054, 10055, 10056 and 10058 (SShadowS), on the objects of this app.
codeunit 130403 "NOT Repros"
{
    Subtype = Test;

    [Test]
    procedure FormatVariantHoldingOption()
    var
        Row: Record "NOT Row";
        V: Variant;
    begin
        Row.Opt := Row.Opt::Closed;
        V := Row.Opt;
        Error('MEASURED field=%1 variant=%2 variant9=%3', Format(Row.Opt), Format(V), Format(V, 0, 9));
    end;

    [Test]
    procedure OptionNumber()
    var
        Row: Record "NOT Row";
    begin
        Row.Opt := Row.Opt::Closed;
        Error('MEASURED %1', Format(Row.Opt, 0, '<Number>'));
    end;

    [Test]
    procedure EnumNumber()
    var
        K: Enum "NOT Kind";
    begin
        K := K::Seventh;
        Error('MEASURED %1', Format(K, 0, '<Number>'));
    end;

    [Test]
    procedure FilterOptionByCaption()
    var
        Row: Record "NOT Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.K := 1;
        Row.Opt := Row.Opt::Closed;
        Row.Insert();
        Row.SetFilter(Opt, 'Closed Cap');
        Error('MEASURED count=%1 filter=%2', Row.Count(), Row.GetFilter(Opt));
    end;

    [Test]
    procedure ValidateOptionFromText()
    var
        Row: Record "NOT Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Row.DeleteAll();
        Row.Init();
        Row.K := 1;
        Row.Insert();
        RR.GetTable(Row);
        FR := RR.Field(2);
        FR.Validate('Closed');
        Error('MEASURED value=%1', Format(FR.Value));
    end;
}
