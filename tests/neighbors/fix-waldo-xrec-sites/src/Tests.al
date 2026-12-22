codeunit 51730 "NWX Help"
{
    var
        Log: Codeunit "NWX Log";

    procedure Row(var R: Record "NWX Row")
    begin
        Log.Reset();
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Name := 'n0';
        R.Vat := 'v0';
        R.Code2 := 'c0';
        R.City := 'y0';
        R.Street := 's0';
        R.Phone := 'p0';
        R.Insert();
    end;

    procedure ResetLog()
    begin
        Log.Reset();
    end;

    procedure Expect(Want: Text)
    begin
        if Log.Value() <> Want then
            Error('xRec read %1, expected %2', Log.Value(), Want);
    end;
}

codeunit 51731 "NWX Trigger Boolean"
{
    Subtype = Test;

    var
        H: Codeunit "NWX Help";

    [Test]
    procedure EventFromTrigger_BooleanParam()
    var
        R: Record "NWX Row";
    begin
        H.Row(R);
        R.Validate(Name, 'n1');
        H.Expect('n0/v0/c0/y0/s0/p0');
    end;
}

codeunit 51732 "NWX Trigger ByValue"
{
    Subtype = Test;

    var
        H: Codeunit "NWX Help";

    [Test]
    procedure EventFromTrigger_ByValueIntegerParam()
    var
        R: Record "NWX Row";
    begin
        H.Row(R);
        R.Validate(City, 'y1');
        H.Expect('n0/v0/c0/y0/s0/p0');
    end;
}

codeunit 51733 "NWX Own Procedure"
{
    Subtype = Test;

    var
        H: Codeunit "NWX Help";

    [Test]
    procedure EventFromOwnProcedure()
    var
        R: Record "NWX Row";
    begin
        H.Row(R);
        R.Validate(Vat, 'v1');
        H.Expect('n0/v0/c0/y0/s0/p0');
    end;
}

codeunit 51734 "NWX Codeunit ByVar"
{
    Subtype = Test;

    var
        H: Codeunit "NWX Help";

    [Test]
    procedure EventFromCodeunitByVar()
    var
        R: Record "NWX Row";
    begin
        H.Row(R);
        R.Validate(Code2, 'c1');
        H.Expect('n0/v0/c0/y0/s0/p0');
    end;
}

codeunit 51735 "NWX Record ByValue"
{
    Subtype = Test;

    var
        H: Codeunit "NWX Help";

    [Test]
    procedure EventWithRecordByValue()
    var
        R: Record "NWX Row";
    begin
        H.Row(R);
        R.Validate(Street, 's1');
        H.Expect('n0/v0/c0/y0/s0/p0');
    end;
}

codeunit 51736 "NWX Platform Modify"
{
    Subtype = Test;

    var
        H: Codeunit "NWX Help";

    [Test]
    procedure PlatformModifyEventUnderValidate()
    var
        R: Record "NWX Row";
    begin
        H.Row(R);
        R.Validate(Phone, 'p1');
        H.Expect('n0/v0/c0/y0/s0/p0');
    end;
}

codeunit 51737 "NWX Insert Five"
{
    Subtype = Test;

    var
        H: Codeunit "NWX Help";

    [Test]
    procedure InsertFiveExtensionsOneDeclaring()
    var
        F: Record "NWX Five";
    begin
        H.ResetLog();
        F.DeleteAll();
        F.Init();
        F."No." := 'A';
        F.Name := 'm';
        F.Insert(true);
        H.Expect('m');
    end;
}

codeunit 51738 "NWX Insert Two"
{
    Subtype = Test;

    var
        H: Codeunit "NWX Help";

    [Test]
    procedure InsertTwoDeclaringInOneApp()
    var
        T: Record "NWX Two";
    begin
        H.ResetLog();
        T.DeleteAll();
        T.Init();
        T."No." := 'A';
        T.Name := 'm';
        T.Insert(true);
        H.Expect('m+m');
    end;
}
