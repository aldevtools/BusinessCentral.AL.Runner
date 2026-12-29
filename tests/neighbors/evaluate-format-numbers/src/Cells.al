table 78940 "EFN Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = Alpha,Beta; OptionCaption = 'First,Second'; }
        field(3; Num; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 78941 "EFN Cells"
{
    Subtype = Test;

    var
        GlobalNum: Integer;

    [Test]
    procedure LocalFormat1()
    var
        V: Integer;
    begin
        Check(Evaluate(V, '18', 1), Format(V), '18');
    end;

    [Test]
    procedure GlobalFormat2()
    begin
        Check(Evaluate(GlobalNum, '18', 2), Format(GlobalNum), '18');
    end;

    [Test]
    procedure FieldFormat1()
    var
        R: Record "EFN Row";
    begin
        Check(Evaluate(R.Num, '18', 1), Format(R.Num), '18');
    end;

    [Test]
    procedure ArrayElementFormat1()
    var
        V: array[2] of Integer;
    begin
        Check(Evaluate(V[2], '18', 1), Format(V[2]), '18');
    end;

    [Test]
    procedure VarParameterFormat2()
    var
        V: Integer;
    begin
        Into(V, 2);
        Check(true, Format(V), '18');
    end;

    [Test]
    procedure StatementFormat1()
    var
        V: Integer;
    begin
        Evaluate(V, '18', 1);
        Check(true, Format(V), '18');
    end;

    [Test]
    procedure FieldRefFormat1()
    var
        RRef: RecordRef;
        FRef: FieldRef;
    begin
        RRef.Open(Database::"EFN Row");
        FRef := RRef.Field(3);
        Check(Evaluate(FRef, '18', 1), Format(FRef.Value), '18');
    end;

    [Test]
    procedure CaptionOptionFieldFormat1()
    var
        R: Record "EFN Row";
    begin
        Check(Evaluate(R.Kind, 'Second', 1), Format(R.Kind), 'Second');
    end;

    [Test]
    procedure PlatformOptionFormat1()
    var
        T: TextEncoding;
    begin
        Check(Evaluate(T, 'UTF8', 1), 'x', 'x');
    end;

    [Test]
    procedure Format3()
    var
        V: Integer;
    begin
        Check(Evaluate(V, '18', 3), Format(V), '18');
    end;

    [Test]
    procedure GermanFormat1()
    var
        V: Integer;
        Ok: Boolean;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(V, '18', 1);
        GlobalLanguage(1033);
        Check(Ok, Format(V), '18');
    end;

    [Test]
    procedure RecordIdNameFormat1()
    var
        Id: RecordId;
    begin
        Check(Evaluate(Id, 'Name', 1), 'x', 'x');
    end;

    [Test]
    procedure DurationUnmeasuredTextFormat2()
    var
        D: Duration;
    begin
        Check(not Evaluate(D, '1.5 days', 2), 'x', 'x');
    end;

    [Test]
    procedure DurationNameFormat0()
    var
        D: Duration;
    begin
        Check(not Evaluate(D, 'Name', 0), 'x', 'x');
    end;

    [Test]
    procedure DurationNameFormat2()
    var
        D: Duration;
    begin
        Check(not Evaluate(D, 'Name', 2), 'x', 'x');
    end;

    [Test]
    procedure DurationPairsFormat2()
    var
        D: Duration;
    begin
        Check(Evaluate(D, '1 0 2 3', 2), Format(D / 1, 0, 9), '93600000');
    end;

    [Test]
    procedure DateShortWithTimeFormat1()
    var
        D: Date;
    begin
        Check(Evaluate(D, '10/16/26 12:00 PM', 1), Format(D, 0, 9), '2026-10-16');
    end;

    [Test]
    procedure DateShortNoTimeFormat2()
    var
        D: Date;
    begin
        Check(Evaluate(D, '10/16/26', 2), Format(D, 0, 9), '2026-10-16');
    end;

    local procedure Into(var V: Integer; F: Integer)
    begin
        Evaluate(V, '18', F);
    end;

    local procedure Check(Ok: Boolean; Actual: Text; Expected: Text)
    begin
        if not Ok then
            Error('false');
        if Actual <> Expected then
            Error('got %1', Actual);
    end;
}
