// A field loaded later on a record of another company (al-runner issue 11100). The names are the cells of corpus PR 2461; the Same_ tests
// give the same answer on main and here.
table 53800 "NLL Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Amount; Integer) { }
        field(4; Data; Blob) { }
    }
    keys { key(PK; Id) { } }
}
table 53801 "NLL Shared"
{
    DataPerCompany = false;
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { } }
}
codeunit 53802 "NLL Tests"
{
    Subtype = Test;

    var
        OtherCo: Label 'NLL Other Co', Locked = true;

    [Test]
    procedure L1() begin Equal(RunL1(), 'other'); end;

    [Test]
    procedure L2() begin Equal(RunL2(), 'other'); end;

    [Test]
    procedure L3() begin Equal(RunL3(), 'other'); end;

    [Test]
    procedure L4() begin Equal(RunL4(), 'other;other2;only;'); end;

    [Test]
    procedure L6() begin Equal(RunL6(), 'Yes|other'); end;

    [Test]
    procedure L7() begin Equal(RunL7(), 'No|other|Yes'); end;

    [Test]
    procedure L8() begin Equal(RunL8(), 'own/10 other/5'); end;

    [Test]
    procedure L9() begin Equal(RunL9(), 'only'); end;

    [Test]
    procedure L10() begin Equal(RunL10(), 'No||InconsistentRead|The field ''$systemId'' on table ''NLL Row'' has changed in the database between initial and J'); end;

    [Test]
    procedure L11() begin Equal(RunL11(), 'No||InconsistentRead|The field ''$systemId'' on table ''NLL Row'' has changed in the database between initial and J'); end;

    [Test]
    procedure L12() begin Equal(RunL12(), 'No||JustInTimeFieldLoad|JIT loading of field(s): ''Name'' failed for table: ''NLL Row'' identification values: ''Id=''1'''); end;

    [Test]
    procedure L13() begin Equal(RunL13(), 'No||InconsistentRead|The field ''SystemCreatedAt'' on table ''NLL Row'' has changed in the database between initial'); end;

    [Test]
    procedure G1() begin Equal(RunG1(), 'JustInTimeFieldLoad|JIT loading of field(s): ''Name'' failed for table: ''NLL Row'' identification values: ''Id=''1'''''); end;

    [Test]
    procedure G2() begin Equal(RunG2(), 'other'); end;

    [Test]
    procedure G3() begin Equal(RunG3(), 'JustInTimeFieldLoad|JIT loading of field(s): ''Name'' failed for table: ''NLL Row'' identification values: ''Id=''1'''''); end;

    [Test]
    procedure G4() begin Equal(RunG4(), 'JustInTimeFieldLoad|JIT loading of field(s): ''Name, Amount'' failed for table: ''NLL Row'' identification values: ''Id=''1'''''); end;

    [Test]
    procedure RF1() begin Equal(RunRF1(), 'other'); end;

    [Test]
    procedure RF2() begin Equal(RunRF2(), 'other'); end;

    [Test]
    procedure Same_OwnCompany() begin Equal(RunC2(), 'own'); end;

    [Test]
    procedure Same_SharedTable() begin Equal(RunShared(), 'shared'); end;

    [Test]
    procedure Same_Temporary() begin Equal(RunTemp(), 'temp'); end;

    [Test]
    procedure B1() begin Equal(RunB1(), 'blob-other'); end;

    local procedure Setup()
    var
        Row: Record "NLL Row";
    begin
        Row.DeleteAll();
        Row.ChangeCompany(OtherCo);
        Row.DeleteAll();
        InsertRow('', 1, 'own', 10);
        InsertRow('', 2, 'own2', 20);
        InsertRow(OtherCo, 1, 'other', 200);
        InsertRow(OtherCo, 2, 'other2', 400);
        InsertRow(OtherCo, 3, 'only', 600);
    end;

    local procedure InsertRow(InCompany: Text; Id: Integer; Name: Text; Amount: Integer)
    var
        Row: Record "NLL Row";
    begin
        if InCompany <> '' then
            Row.ChangeCompany(InCompany);
        Row.Id := Id;
        Row.Name := Name;
        Row.Amount := Amount;
        Row.Insert();
    end;

    local procedure GetPartial(var Row: Record "NLL Row"; InCompany: Text)
    begin
        if InCompany <> '' then
            Row.ChangeCompany(InCompany);
        Row.SetLoadFields(Id);
        Row.Get(1);
    end;

    local procedure DeleteRow(InCompany: Text)
    var
        Row: Record "NLL Row";
    begin
        if InCompany <> '' then
            Row.ChangeCompany(InCompany);
        Row.Get(1);
        Row.Delete();
    end;

    local procedure Describe(InCompany: Text): Text
    var
        Row: Record "NLL Row";
    begin
        if InCompany <> '' then
            Row.ChangeCompany(InCompany);
        Row.Get(1);
        exit(Row.Name + '/' + Format(Row.Amount));
    end;

    [TryFunction]
    local procedure TryReadName(var Row: Record "NLL Row"; var Value: Text)
    begin
        Value := Row.Name;
    end;

    local procedure Tried(var Row: Record "NLL Row"): Text
    var
        Value: Text;
        Read: Boolean;
    begin
        ClearLastError();
        Read := TryReadName(Row, Value);
        exit(Format(Read) + '|' + Value + '|' + GetLastErrorCode() + '|' + CopyStr(GetLastErrorText(), 1, 90));
    end;

    local procedure LastError(): Text begin exit(GetLastErrorCode() + '|' + GetLastErrorText()); end;

    local procedure RunL1(): Text var Row: Record "NLL Row"; begin Setup(); GetPartial(Row, OtherCo); exit(Row.Name); end;
    local procedure RunL2(): Text
    var
        Row: Record "NLL Row";
    begin
        Setup();
        Row.SetLoadFields(Id);
        Row.ChangeCompany(OtherCo);
        Row.Get(1);
        exit(Row.Name);
    end;
    local procedure RunL3(): Text
    var
        Row: Record "NLL Row";
    begin
        Setup();
        Row.ChangeCompany(OtherCo);
        Row.SetLoadFields(Id);
        Row.FindFirst();
        exit(Row.Name);
    end;
    local procedure RunL4() Names: Text
    var
        Row: Record "NLL Row";
    begin
        Setup();
        Row.ChangeCompany(OtherCo);
        Row.SetLoadFields(Id);
        if Row.FindSet() then
            repeat
                Names += Row.Name + ';';
            until Row.Next() = 0;
    end;
    local procedure RunL6(): Text
    var
        Row: Record "NLL Row";
        Loaded: Boolean;
    begin
        Setup();
        GetPartial(Row, OtherCo);
        Loaded := Row.LoadFields(Name);
        exit(Format(Loaded) + '|' + Row.Name);
    end;
    local procedure RunL7(): Text
    var
        Row: Record "NLL Row";
        Before: Boolean;
        Value: Text;
    begin
        Setup();
        GetPartial(Row, OtherCo);
        Before := Row.AreFieldsLoaded(Name);
        Value := Row.Name;
        exit(Format(Before) + '|' + Value + '|' + Format(Row.AreFieldsLoaded(Name)));
    end;
    local procedure RunL8(): Text
    var
        Row: Record "NLL Row";
    begin
        Setup();
        GetPartial(Row, OtherCo);
        Row.Amount := 5;
        Row.Modify();
        exit(Describe('') + ' ' + Describe(OtherCo));
    end;
    local procedure RunL9(): Text
    var
        Row: Record "NLL Row";
    begin
        Setup();
        Row.ChangeCompany(OtherCo);
        Row.SetLoadFields(Id);
        Row.Get(3);
        exit(Row.Name);
    end;
    local procedure RunL10(): Text var Row: Record "NLL Row"; begin Setup(); GetPartial(Row, ''); Row.ChangeCompany(OtherCo); exit(Tried(Row)); end;
    local procedure RunL11(): Text var Row: Record "NLL Row"; begin Setup(); GetPartial(Row, OtherCo); Row.ChangeCompany(CompanyName()); exit(Tried(Row)); end;
    local procedure RunL12(): Text var Row: Record "NLL Row"; begin Setup(); GetPartial(Row, ''); DeleteRow(OtherCo); Row.ChangeCompany(OtherCo); exit(Tried(Row)); end;
    local procedure RunG1(): Text
    var
        Row: Record "NLL Row";
        Value: Text;
    begin
        Setup();
        GetPartial(Row, OtherCo);
        DeleteRow(OtherCo);
        asserterror Value := Row.Name;
        exit(LastError());
    end;
    local procedure RunG2(): Text var Row: Record "NLL Row"; begin Setup(); GetPartial(Row, OtherCo); DeleteRow(''); exit(Row.Name); end;
    local procedure RunG3(): Text
    var
        Row: Record "NLL Row";
    begin
        Setup();
        GetPartial(Row, OtherCo);
        DeleteRow(OtherCo);
        asserterror Row.Validate(Name, 'changed');
        exit(LastError());
    end;
    local procedure RunG4(): Text
    var
        Row: Record "NLL Row";
    begin
        Setup();
        GetPartial(Row, OtherCo);
        DeleteRow(OtherCo);
        asserterror Row.Rename(5);
        exit(LastError());
    end;
    local procedure RunRF1(): Text
    var
        RR: RecordRef;
    begin
        Setup();
        RR.Open(Database::"NLL Row", false, OtherCo);
        RR.SetLoadFields(1);
        RR.FindFirst();
        exit(Format(RR.Field(2).Value));
    end;
    local procedure RunRF2(): Text
    var
        Row: Record "NLL Row";
        RR: RecordRef;
    begin
        Setup();
        GetPartial(Row, OtherCo);
        RR.GetTable(Row);
        exit(Format(RR.Field(2).Value));
    end;
    local procedure RunC2(): Text var Row: Record "NLL Row"; begin Setup(); GetPartial(Row, ''); exit(Row.Name); end;
    local procedure SameRows(OtherName: Text; Pause: Integer)
    var
        Row: Record "NLL Row";
        SameId: Guid;
        I: Integer;
    begin
        Evaluate(SameId, '{5A0D3C71-2B4E-4F19-9C6A-7E1B8D2A1110}');
        for I := 1 to 2 do begin
            Clear(Row);
            if I = 2 then
                Row.ChangeCompany(OtherCo);
            Row.Get(1);
            Row.Delete();
            Row.Name := 'own';
            if I = 2 then
                Row.Name := OtherName;
            Row.Amount := 10;
            Row.SystemId := SameId;
            Sleep(Pause);
            Row.Insert(false, true);
        end;
    end;
    local procedure RunL13(): Text var Row: Record "NLL Row"; begin Setup(); SameRows('other', 100); GetPartial(Row, ''); Row.ChangeCompany(OtherCo); exit(Tried(Row)); end;
    local procedure RunShared(): Text
    var
        Row: Record "NLL Shared";
    begin
        Setup();
        Row.Id := 1;
        Row.Name := 'shared';
        Row.Insert();
        Clear(Row);
        Row.ChangeCompany(OtherCo);
        Row.SetLoadFields(Id);
        Row.Get(1);
        exit(Row.Name);
    end;
    local procedure RunTemp(): Text
    var
        Row: Record "NLL Row" temporary;
    begin
        Setup();
        Row.Id := 1;
        Row.Name := 'temp';
        Row.Insert();
        Clear(Row);
        Row.ChangeCompany(OtherCo);
        Row.SetLoadFields(Id);
        Row.Get(1);
        exit(Row.Name);
    end;

    local procedure RunB1(): Text
    var
        Row: Record "NLL Row";
        OutStr: OutStream;
        InStr: InStream;
        Value: Text;
    begin
        Setup();
        Row.ChangeCompany(OtherCo);
        Row.Get(1);
        Row.Data.CreateOutStream(OutStr);
        OutStr.WriteText('blob-other');
        Row.Modify();
        Clear(Row);
        GetPartial(Row, OtherCo);
        Row.CalcFields(Data);
        Row.Data.CreateInStream(InStr);
        InStr.ReadText(Value);
        exit(Value);
    end;

    local procedure Equal(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, expected %2', Got, Want);
    end;
}
