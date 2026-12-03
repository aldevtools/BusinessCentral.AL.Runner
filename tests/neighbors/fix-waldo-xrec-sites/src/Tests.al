codeunit 51730 "NWX Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NWX Log";

    local procedure Row(var R: Record "NWX Row")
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

    local procedure Expect(Want: Text)
    begin
        if Log.Value() <> Want then
            Error('xRec read %1, expected %2', Log.Value(), Want);
    end;

    [Test]
    procedure EventFromTrigger_BooleanParam()
    var
        R: Record "NWX Row";
    begin
        Row(R);
        R.Validate(Name, 'n1');
        Expect('n0/v0/c0/y0/s0/p0');
    end;

    [Test]
    procedure EventFromTrigger_ByValueIntegerParam()
    var
        R: Record "NWX Row";
    begin
        Row(R);
        R.Validate(City, 'y1');
        Expect('n0/v0/c0/y0/s0/p0');
    end;

    [Test]
    procedure EventFromOwnProcedure()
    var
        R: Record "NWX Row";
    begin
        Row(R);
        R.Validate(Vat, 'v1');
        Expect('n0/v0/c0/y0/s0/p0');
    end;

    [Test]
    procedure EventFromCodeunitByVar()
    var
        R: Record "NWX Row";
    begin
        Row(R);
        R.Validate(Code2, 'c1');
        Expect('n0/v0/c0/y0/s0/p0');
    end;

    [Test]
    procedure EventWithRecordByValue()
    var
        R: Record "NWX Row";
    begin
        Row(R);
        R.Validate(Street, 's1');
        Expect('n0/v0/c0/y0/s0/p0');
    end;

    [Test]
    procedure PlatformModifyEventUnderValidate()
    var
        R: Record "NWX Row";
    begin
        Row(R);
        R.Validate(Phone, 'p1');
        Expect('n0/v0/c0/y0/s0/p0');
    end;

    [Test]
    procedure InsertFiveExtensionsOneDeclaring()
    var
        F: Record "NWX Five";
    begin
        Log.Reset();
        F.DeleteAll();
        F.Init();
        F."No." := 'A';
        F.Name := 'm';
        F.Insert(true);
        Expect('m');
    end;

    [Test]
    procedure InsertTwoDeclaringInOneApp()
    var
        T: Record "NWX Two";
    begin
        Log.Reset();
        T.DeleteAll();
        T.Init();
        T."No." := 'A';
        T.Name := 'm';
        T.Insert(true);
        Expect('m+m');
    end;
}
