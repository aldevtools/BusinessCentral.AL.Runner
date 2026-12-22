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

    [Test]
    procedure Control_Used_Own() begin Equal(RunCall('Used', '', '', 'Plain'), 'Yes|Yes'); end;

    [Test]
    procedure Modify_ToOther() begin Equal(RunCall('Modify', '', OtherCo, 'Plain'), 'DB:RecordChanged'); end;

    [Test]
    procedure Modify_ToOwn() begin Equal(RunCall('Modify', OtherCo, '', 'Plain'), 'done own/77 other/200'); end;

    [Test]
    procedure Read_ToOther_WithoutBlob() begin Equal(RunCall('ReadName', '', OtherCo, 'NoBlob'), 'InconsistentRead|Data|Name'); end;

    [Test]
    procedure Read_Own_SameId() begin Equal(RunCall('ReadName', '', '', 'AgainSameId'), 'InconsistentRead|SystemCreatedAt|Name'); end;

    [Test]
    procedure Read_Own_SameIdWithoutBlob() begin Equal(RunCall('ReadName', '', '', 'AgainNoBlob'), 'InconsistentRead|Data|Name'); end;

    [Test]
    procedure Read_Other_SameId() begin Equal(RunCall('ReadName', OtherCo, OtherCo, 'AgainSameId'), 'InconsistentRead|SystemCreatedAt|Name'); end;

    [Test]
    procedure Read_Other_SameIdWithoutBlob() begin Equal(RunCall('ReadName', OtherCo, OtherCo, 'AgainNoBlob'), 'InconsistentRead|Data|Name'); end;

    [Test]
    procedure LoadFields_ToOther_OtherId() begin Equal(RunCall('LoadFields', '', OtherCo, 'Plain'), 'InconsistentRead|$systemId|Name'); end;

    [Test]
    procedure LoadFields_ToOther_SameId() begin Equal(RunCall('LoadFields', '', OtherCo, 'SameId'), 'InconsistentRead|SystemCreatedAt|Name'); end;

    [Test]
    procedure LoadFields_ToOwn_OtherId() begin Equal(RunCall('LoadFields', OtherCo, '', 'Plain'), 'InconsistentRead|$systemId|Name'); end;

    [Test]
    procedure LoadFields_ToOwn_SameId() begin Equal(RunCall('LoadFields', OtherCo, '', 'SameId'), 'InconsistentRead|SystemCreatedAt|Name'); end;

    [Test]
    procedure Validate_ToOther_OtherId() begin Equal(RunCall('Validate', '', OtherCo, 'Plain'), 'InconsistentRead|$systemId|Name'); end;

    [Test]
    procedure Validate_ToOther_SameId() begin Equal(RunCall('Validate', '', OtherCo, 'SameId'), 'InconsistentRead|SystemCreatedAt|Name'); end;

    [Test]
    procedure Validate_ToOwn_OtherId() begin Equal(RunCall('Validate', OtherCo, '', 'Plain'), 'InconsistentRead|$systemId|Name'); end;

    [Test]
    procedure Validate_ToOwn_SameId() begin Equal(RunCall('Validate', OtherCo, '', 'SameId'), 'InconsistentRead|SystemCreatedAt|Name'); end;

    [Test]
    procedure Rename_ToOther_OtherId() begin Equal(RunCall('Rename', '', OtherCo, 'Plain'), 'InconsistentRead|$systemId|Name, Amount'); end;

    [Test]
    procedure Rename_ToOther_SameId() begin Equal(RunCall('Rename', '', OtherCo, 'SameId'), 'InconsistentRead|SystemCreatedAt|Name, Amount'); end;

    [Test]
    procedure Rename_ToOwn_OtherId() begin Equal(RunCall('Rename', OtherCo, '', 'Plain'), 'InconsistentRead|$systemId|Name, Amount'); end;

    [Test]
    procedure Rename_ToOwn_SameId() begin Equal(RunCall('Rename', OtherCo, '', 'SameId'), 'InconsistentRead|SystemCreatedAt|Name, Amount'); end;

    [Test]
    procedure Delete_ToOther_OtherId() begin Equal(RunCall('Delete', '', OtherCo, 'Plain'), 'InconsistentRead|$systemId|Name, Amount'); end;

    [Test]
    procedure Delete_ToOther_SameId() begin Equal(RunCall('Delete', '', OtherCo, 'SameId'), 'InconsistentRead|SystemCreatedAt|Name, Amount'); end;

    [Test]
    procedure Delete_ToOwn_OtherId() begin Equal(RunCall('Delete', OtherCo, '', 'Plain'), 'InconsistentRead|$systemId|Name, Amount'); end;

    [Test]
    procedure Delete_ToOwn_SameId() begin Equal(RunCall('Delete', OtherCo, '', 'SameId'), 'InconsistentRead|SystemCreatedAt|Name, Amount'); end;

    [Test]
    procedure Delete_ToOther_Gone() begin Equal(RunCall('Delete', '', OtherCo, 'Gone'), 'JustInTimeFieldLoad|Name, Amount'); end;

    [Test]
    procedure Delete_Other_Gone() begin Equal(RunCall('Delete', OtherCo, OtherCo, 'Gone'), 'JustInTimeFieldLoad|Name, Amount'); end;

    [Test]
    procedure Delete_Own_Gone() begin Equal(RunCall('Delete', '', '', 'Gone'), 'JustInTimeFieldLoad|Name, Amount'); end;

    [Test]
    procedure Rename_Own_Gone() begin Equal(RunCall('Rename', '', '', 'Gone'), 'JustInTimeFieldLoad|Name, Amount'); end;

    [Test]
    procedure Rename_Own_GoneBlobOnly() begin Equal(RunCall('Rename', '', '', 'GoneBlobOnly'), 'DB:RecordNotFound'); end;

    [Test]
    procedure Rename_Other_GoneBlobOnly() begin Equal(RunCall('Rename', OtherCo, OtherCo, 'GoneBlobOnly'), 'DB:RecordNotFound'); end;

    [Test]
    procedure Read_ToOwn_BlobOnlyThere() begin Equal(RunCall('ReadName', OtherCo, '', 'NoBlob'), 'InconsistentRead|Data|Name'); end;

    [Test]
    procedure DeleteStatement_Own_Gone() begin Equal(RunCall('DeleteStatement', '', '', 'Gone'), 'JustInTimeFieldLoad|Name, Amount'); end;

    [Test]
    procedure DeleteStatement_ToOther_OtherId() begin Equal(RunCall('DeleteStatement', '', OtherCo, 'Plain'), 'InconsistentRead|$systemId|Name, Amount'); end;

    [Test]
    procedure Used_ToOther_OtherId() begin Equal(RunCall('Used', '', OtherCo, 'Plain'), 'InconsistentRead|$systemId|Name'); end;

    [Test]
    procedure Used_ToOther_SameId() begin Equal(RunCall('Used', '', OtherCo, 'SameId'), 'InconsistentRead|SystemCreatedAt|Name'); end;

    [Test]
    procedure Used_Own_Reinserted() begin Equal(RunCall('Used', '', '', 'AgainOtherId'), 'InconsistentRead|$systemId|Name'); end;

    [Test]
    procedure LoadFields_Own_Gone() begin Equal(RunCall('LoadFields', '', '', 'Gone'), 'JustInTimeFieldLoad|Name'); end;

    [Test]
    procedure Used_Own_Gone() begin Equal(RunCall('Used', '', '', 'Gone'), 'No|No'); end;

    [Test]
    procedure LoadFields_Other_Gone() begin Equal(RunCall('LoadFields', OtherCo, OtherCo, 'Gone'), 'JustInTimeFieldLoad|Name'); end;

    [Test]
    procedure Used_Other_Gone() begin Equal(RunCall('Used', OtherCo, OtherCo, 'Gone'), 'No|No'); end;

    [Test]
    procedure LoadFields_ToOther_Gone() begin Equal(RunCall('LoadFields', '', OtherCo, 'Gone'), 'JustInTimeFieldLoad|Name'); end;

    [Test]
    procedure Used_ToOther_Gone() begin Equal(RunCall('Used', '', OtherCo, 'Gone'), 'No|No'); end;

    [Test]
    procedure LoadFields_Own_Reinserted() begin Equal(RunCall('LoadFields', '', '', 'AgainOtherId'), 'InconsistentRead|$systemId|Name'); end;

    [Test]
    procedure Validate_Own_Reinserted() begin Equal(RunCall('Validate', '', '', 'AgainOtherId'), 'InconsistentRead|$systemId|Name'); end;

    [Test]
    procedure Rename_Own_Reinserted() begin Equal(RunCall('Rename', '', '', 'AgainOtherId'), 'InconsistentRead|$systemId|Name, Amount'); end;

    [Test]
    procedure Delete_Own_Reinserted() begin Equal(RunCall('Delete', '', '', 'AgainOtherId'), 'InconsistentRead|$systemId|Name, Amount'); end;

    [Test]
    procedure LoadFields_Other_Reinserted() begin Equal(RunCall('LoadFields', OtherCo, OtherCo, 'AgainOtherId'), 'InconsistentRead|$systemId|Name'); end;

    [Test]
    procedure Validate_Other_Reinserted() begin Equal(RunCall('Validate', OtherCo, OtherCo, 'AgainOtherId'), 'InconsistentRead|$systemId|Name'); end;

    [Test]
    procedure Rename_Other_Reinserted() begin Equal(RunCall('Rename', OtherCo, OtherCo, 'AgainOtherId'), 'InconsistentRead|$systemId|Name, Amount'); end;

    [Test]
    procedure Delete_Other_Reinserted() begin Equal(RunCall('Delete', OtherCo, OtherCo, 'AgainOtherId'), 'InconsistentRead|$systemId|Name, Amount'); end;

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

    // CallName on a partial record of row 1, fetched in the company Fetched; the call reaches the row of the company Reached.
    local procedure RunCall(CallName: Text; Fetched: Text; Reached: Text; State: Text): Text
    var
        Row: Record "NLL Row";
        Parts: List of [Text];
        Answer: Text;
    begin
        SetupBlobs(State);
        if Fetched <> '' then
            Row.ChangeCompany(Fetched);
        if State = 'GoneBlobOnly' then
            Row.SetLoadFields(Name, Amount)
        else
            Row.SetLoadFields(Id);
        Row.Get(1);
        case State of
            'Gone', 'GoneBlobOnly':
                DeleteRow(Reached);
            'AgainSameId':
                Again(Reached, 'b', true);
            'AgainNoBlob':
                Again(Reached, '', true);
            'AgainOtherId':
                Again(Reached, 'b', false);
        end;
        if Reached <> Fetched then
            if Reached = '' then
                Row.ChangeCompany(CompanyName())
            else
                Row.ChangeCompany(Reached);
        Commit();
        asserterror begin
            CallOn(Row, CallName);
            Answer := 'done ' + Describe('') + ' ' + Describe(OtherCo);
            Error('');
        end;
        if Answer <> '' then
            exit(Answer);
        // The code, then the quoted parts: the field that differs and the fields that were to load.
        Parts := GetLastErrorText().Split('''');
        case GetLastErrorCode() of
            'InconsistentRead':
                exit('InconsistentRead|' + Parts.Get(2) + '|' + Parts.Get(6));
            'JustInTimeFieldLoad':
                exit('JustInTimeFieldLoad|' + Parts.Get(2));
        end;
        if CallName = 'Used' then
            exit(GetLastErrorText());
        exit(GetLastErrorCode());
    end;

    local procedure CallOn(var Row: Record "NLL Row"; CallName: Text)
    var
        Value: Text;
        Loaded: Boolean;
    begin
        case CallName of
            'ReadName':
                Value := Row.Name;
            'LoadFields':
                Row.LoadFields(Name);
            'Validate':
                Row.Validate(Name, 'val');
            'Rename':
                Row.Rename(9);
            'Delete':
                if Row.Delete() then;
            'DeleteStatement':
                Row.Delete();
            'Used':
                begin
                    Loaded := Row.LoadFields(Name);
                    Error('%1|%2', Loaded, Row.AreFieldsLoaded(Name));
                end;
            'Modify':
                begin
                    Row.Amount := 77;
                    Row.Modify();
                end;
        end;
    end;

    local procedure SetupBlobs(State: Text)
    var
        Row: Record "NLL Row";
    begin
        Setup();
        DeleteRow('');
        DeleteRow(OtherCo);
        InsertBlobRow('', 'own', 10, 'b', State = 'SameId');
        Sleep(20);
        if State = 'NoBlob' then
            InsertBlobRow(OtherCo, 'other', 200, '', false)
        else
            InsertBlobRow(OtherCo, 'other', 200, 'b', State = 'SameId');
        if State in ['AgainSameId', 'AgainNoBlob', 'AgainOtherId'] then begin
            Again('', 'b', true);
            Again(OtherCo, 'b', true);
            Sleep(20);
        end;
    end;

    local procedure Again(InCompany: Text; Data: Text; SameId: Boolean)
    begin
        DeleteRow(InCompany);
        InsertBlobRow(InCompany, 'again', 5, Data, SameId);
    end;

    local procedure InsertBlobRow(InCompany: Text; Name: Text; Amount: Integer; Data: Text; SameId: Boolean)
    var
        Row: Record "NLL Row";
        Id: Guid;
        OutStr: OutStream;
    begin
        if InCompany <> '' then
            Row.ChangeCompany(InCompany);
        Row.Id := 1;
        Row.Name := CopyStr(Name, 1, 30);
        Row.Amount := Amount;
        if Data <> '' then begin
            Row.Data.CreateOutStream(OutStr);
            OutStr.WriteText(Data);
        end;
        if SameId then
            Evaluate(Id, '{5A0D3C71-2B4E-4F19-9C6A-7E1B8D2A1110}')
        else
            Id := CreateGuid();
        Row.SystemId := Id;
        Row.Insert(false, true);
    end;

    local procedure Equal(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, expected %2', Got, Want);
    end;
}
