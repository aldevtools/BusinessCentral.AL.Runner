codeunit 50910 "NCT Tests"
{
    Subtype = Test;

    // Kept: no trigger runs, or the record is temporary. First, because a pass after a refused test is flagged on main.
    [Test] procedure Insert_False() begin Stored('Insert false', '', ''); end;
    [Test] procedure Modify_False() begin Stored('Modify false', '', ''); end;

    [Test]
    procedure Insert_True_NoTrigger()
    var P: Record "NCT Plain";
    begin
        Connect(); P.K := CreateGuid(); P.Name := 'a'; P.Insert(true);
        Same(P.Name, 'a'); Same(Format(P.Count()), '1');
        Disconnect();
    end;

    [Test]
    procedure Temporary_Insert_True()
    var T: Record "NCT Row" temporary;
    begin
        T.K := CreateGuid(); T.Name := 'a'; T.SetAct('read xRec'); T.Insert(true);
        Same(T.GetLog(), 'insert;'); Same(Format(T.Count()), '1');
    end;

    [Test]
    procedure Temporary_Rename_ReadsKey()
    var T: Record "NCT Row" temporary;
    begin
        T.K := CreateGuid(); T.Insert(false); T.SetAct('read key'); T.Rename(CreateGuid());
        Same(T.Note, 'No');
    end;

    [Test]
    procedure DeleteAll_False()
    var R: Record "NCT Row";
    begin
        Connect(); NewRow(R); R.Insert(false); R.DeleteAll(false);
        Same(Format(R.Count()), '0');
        Disconnect();
    end;

    // Served: the pinned statements, and trigger code that reads and writes the variable.
    [Test] procedure Insert_True() begin Stored('Insert', '', 'insert trigger'); end;
    [Test] procedure Insert_True_EmptyKey() begin Stored('Insert empty', '', 'insert trigger'); end;
    [Test] procedure Modify_True() begin Stored('Modify', '', 'modify trigger'); end;
    [Test] procedure Rename_InTryFunction() begin Stored('Try rename', '', 'rename trigger'); end;
    [Test] procedure Insert_ReadsName() begin Stored('Insert', 'read name', '<a>'); end;
    [Test] procedure Insert_ReadsPresetKey() begin Stored('Insert', 'read key', 'No'); end;
    [Test] procedure Modify_ReadsKey() begin Stored('Modify', 'read key', 'No'); end;
    [Test] procedure Insert_WritesOrdinaryTable() begin Stored('Insert', 'ordinary table', '1'); end;

    [Test]
    procedure Delete_True()
    var R: Record "NCT Row";
    begin
        Connect(); NewRow(R); R.Insert(false);
        R.Delete(true);
        Same(R.GetLog(), 'delete;');
        Same(Format(R.Count()), '0');
        Disconnect();
    end;

    // The first write asks the setup of the database events; the order against the trigger is not pinned, so the test does not read it.
    [Test]
    procedure Insert_AsksSetup()
    var A: Record "NCT Asked"; Log: Codeunit "NCT Setup Log"; Seen: Text;
    begin
        Connect(); A.K := CreateGuid(); if Log.Take() <> '' then; A.Insert(true); Seen := Log.Take();
        Same(Format(Seen.Contains('trigger;') and Seen.Contains('setup;')), 'Yes'); Disconnect();
    end;

    // Refused, on main too: what the cells do not measure.
    [Test] procedure Insert_ReturnValueUsed() begin Stored('Insert guarded', '', 'insert trigger'); end;
    [Test] procedure Insert_WithSystemId() begin Stored('Insert with id', '', 'insert trigger'); end;
    [Test] procedure Insert_Duplicate() begin Stored('Insert twice', '', 'insert trigger'); end;
    [Test] procedure Rename_Statement() begin Stored('Rename', '', 'rename trigger'); end;
    [Test] procedure Rename_TryResultUnused() begin Stored('Rename unused try', '', 'rename trigger'); end;
    [Test] procedure Insert_InTryFunction() begin Stored('Insert in try', '', 'insert trigger'); end;
    [Test] procedure Rename_ToTheSameKey() begin Stored('Rename to itself', '', 'rename trigger'); end;
    [Test] procedure Modify_MissingRow() begin Stored('Modify missing', '', 'modify trigger'); end;
    [Test] procedure Insert_ByRecordRef() begin Stored('Insert by ref', '', 'insert trigger'); end;
    [Test] procedure DeleteAll_True() begin Stored('DeleteAll', '', '<none>'); end;
    [Test] procedure Insert_OtherDefault() begin Stored('Insert other default', '', 'insert trigger'); end;
    [Test] procedure InsertEmpty_ReadsKey() begin Stored('Insert empty', 'read key', 'Yes'); end;
    [Test] procedure Rename_ReadsKey() begin Stored('Try rename', 'read key', 'No'); end;
    [Test] procedure Rename_KeyByRecordId() begin Stored('Try rename', 'key by RecordId', ''); end;
    [Test] procedure Rename_KeyByRecordRef() begin Stored('Try rename', 'key by RecordRef', ''); end;
    [Test] procedure Insert_WritesKey() begin Stored('Insert', 'write key', ''); end;
    [Test] procedure Modify_WritesKey() begin Stored('Modify', 'write key', ''); end;
    [Test] procedure Insert_ReadsXRec() begin Stored('Insert', 'read xRec', ''); end;
    [Test] procedure Modify_ReadsXRec() begin Stored('Modify', 'read xRec', 'b'); end;
    [Test] procedure Modify_ReadsXRecInProcedure() begin Stored('Modify', 'read xRec in procedure', ''); end;
    [Test] procedure Rename_ReadsXRec() begin Stored('Try rename', 'read xRec', 'a'); end;
    [Test] procedure Insert_ReadsSystemId() begin Stored('Insert', 'read SystemId', 'No'); end;
    [Test] procedure Insert_ValidateReadsXRec() begin Stored('Insert', 'validate', 'a'); end;
    [Test] procedure Modify_ValidateReadsXRec() begin Stored('Modify', 'validate', 'b'); end;
    [Test] procedure Rename_ValidateReadsXRec() begin Stored('Try rename', 'validate', 'a'); end;
    [Test] procedure Delete_ValidateReadsXRec() begin Stored('Delete', 'validate', 'a'); end;
    [Test] procedure Modify_WritesSystemId() begin Stored('Modify', 'write SystemId', ''); end;
    [Test] procedure Insert_CountsRows() begin Stored('Insert', 'count rows', '0'); end;
    [Test] procedure Insert_WritesOtherCrmTable() begin Stored('Insert', 'other CRM table', '1'); end;
    [Test] procedure Modify_Raises() begin Stored('Modify', 'raise', ''); end;
    [Test] procedure Insert_Unregisters() begin Stored('Insert', 'unregister', ''); end;

    [Test]
    procedure Insert_IntegerKey_SetupRaises()
    var I: Record "NCT Integer Key";
    begin
        Connect(); asserterror I.Insert(true); Same(GetLastErrorText(), 'raised'); Disconnect();
    end;

    [Test]
    procedure Insert_ExtensionTrigger()
    var E: Record "NCT Extended";
    begin
        Connect(); E.K := CreateGuid(); E.Insert(true); Same(E.Name, 'extension'); Disconnect();
    end;

    [Test]
    procedure Insert_Subscriber()
    var L: Record "NCT Listened";
    begin
        Connect(); L.K := CreateGuid(); L.Insert(true); Same(L.Name, 'trigger'); Disconnect();
    end;

    // Runs How with Act as the trigger's work and compares Note, on the variable and in the stored row.
    local procedure Stored(How: Text; Act: Text; Expected: Text)
    var
        R: Record "NCT Row";
        S: Record "NCT Row";
        Ref: RecordRef;
        Ok: Boolean;
    begin
        Connect();
        NewRow(R);
        if not How.StartsWith('Insert') and (How <> 'Modify missing') then
            R.Insert(false);
        R.SetAct(Act);
        case How of
            'Insert': R.Insert(true);
            'Insert false': R.Insert(false);
            'Insert empty': begin Clear(R.K); R.Insert(true); if IsNullGuid(R.K) then Error('no key'); end;
            'Insert guarded': Ok := R.Insert(true);
            'Insert with id': R.Insert(true, true);
            'Insert in try': if not TryInsert(R) then Error(GetLastErrorText());
            'Insert twice': begin R.Insert(true); R.Insert(true); end;
            'Insert by ref': begin Ref.GetTable(R); Ref.Insert(true); Ref.SetTable(R); end;
            'Insert other default': begin Use('NCT2'); R.Insert(true); end;
            'Modify': begin R.Name := 'b'; R.Modify(true); end;
            'Modify false': begin R.Name := 'b'; R.Modify(false); end;
            'Modify missing': R.Modify(true);
            'Rename': R.Rename(CreateGuid());
            'Rename unused try': TryRename(R, CreateGuid());
            'Rename to itself': if not TryRename(R, R.K) then Error(GetLastErrorText());
            'Try rename': if not TryRename(R, CreateGuid()) then Error(GetLastErrorText());
            'Delete': R.Delete(true);
            'DeleteAll': R.DeleteAll(true);
        end;
        Same(R.Note, Expected);
        if S.Get(R.K) then Same(S.Note, Expected) else Same('<none>', Expected);
        Same(Format(S.Count()), '1');
        Disconnect();
    end;

    [TryFunction] local procedure TryRename(var R: Record "NCT Row"; NewKey: Guid) begin R.Rename(NewKey); end;

    [TryFunction] local procedure TryInsert(var R: Record "NCT Row") begin R.Insert(true); end;

    local procedure NewRow(var R: Record "NCT Row") begin R.K := CreateGuid(); R.Name := 'a'; end;

    local procedure Same(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    local procedure Connect() begin Disconnect(); Use('NCT'); end;

    local procedure Use(Name: Text)
    begin
        RegisterTableConnection(TableConnectionType::CRM, Name, '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, Name);
    end;

    local procedure Disconnect()
    begin
        Drop('NCT'); Drop('NCT2');
    end;

    local procedure Drop(Name: Text)
    begin
        if HasTableConnection(TableConnectionType::CRM, Name) then UnregisterTableConnection(TableConnectionType::CRM, Name);
    end;
}
