// A record of a table with TableType = CRM moved by value, with no table connection (V: corpus PR 2527, CrmRecordToVariant.al; W: corpus PR
// 2562, CrmRecordMoves.al; the cell of each test is in its name). "Filled": a Variant that took the record while a test connection was the default one, which is gone since.
table 50900 "NBC Row"
{
    TableType = CRM;
    fields
    {
        field(1; K; Guid) { }
        field(2; A; Integer) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}
table 50905 "NBC Ordinary"
{
    fields { field(2; A; Integer) { } }
    keys { key(PK; A) { Clustered = true; } }
}
interface "NBC ITake"
{
    procedure Take(Value: Variant);
}
codeunit 50901 "NBC Log"
{
    SingleInstance = true;
    var
        Ran: Boolean;

    procedure Set(NewRan: Boolean) begin Ran := NewRan; end;
    procedure Get(): Boolean begin exit(Ran); end;
}
codeunit 50902 "NBC Callee" implements "NBC ITake"
{
    procedure Take(Value: Variant) var Log: Codeunit "NBC Log"; begin Log.Set(true); end;

    [InternalEvent(false)]
    internal procedure OnTake(Value: Variant) begin end;

    [InternalEvent(false)]
    internal procedure OnVarRecordByValue(var Row: Record "NBC Row") begin end;

    [InternalEvent(false)]
    internal procedure OnVarRecordByVar(var Row: Record "NBC Row") begin end;

    [InternalEvent(false)]
    internal procedure OnVarVariant(var Value: Variant) begin end;

    [InternalEvent(false)]
    internal procedure OnRecords(Rows: array[2] of Record "NBC Row") begin end;
}
codeunit 50903 "NBC Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBC Callee", 'OnTake', '', false, false)]
    local procedure OnTake(Value: Variant) var Log: Codeunit "NBC Log"; begin Log.Set(true); end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBC Callee", 'OnVarRecordByValue', '', false, false)]
    local procedure TakesByValue(Row: Record "NBC Row") var Log: Codeunit "NBC Log"; begin Log.Set(true); end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBC Callee", 'OnVarRecordByVar', '', false, false)]
    local procedure TakesByVar(var Row: Record "NBC Row") var Log: Codeunit "NBC Log"; begin Log.Set(true); end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBC Callee", 'OnVarVariant', '', false, false)]
    local procedure TakesVariantByValue(Value: Variant) var Log: Codeunit "NBC Log"; begin Log.Set(true); end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBC Callee", 'OnRecords', '', false, false)]
    local procedure TakesRecords(Rows: array[2] of Record "NBC Row") var Log: Codeunit "NBC Log"; begin Log.Set(true); end;
}
codeunit 50904 "NBC Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NBC Log";
        GlobalRow: Record "NBC Row";
        GlobalHolder: Variant;
        Source: Variant;

    [Test] procedure V1_FilledToLocalVariant() begin Raises('V1', false); end;
    [Test] procedure V2_FilledToGlobalVariant() begin Raises('V2', false); end;
    [Test] procedure V3_FilledToVarParameter() begin Runs('V3', true); end;
    [Test] procedure V4_FilledCopiedInCallee() begin Raises('V4', true); end;
    [Test] procedure V5_FilledToValueParameter() begin Raises('V5', false); end;
    [Test] procedure V6_RecordToValueParameterVariable() begin Raises('V6', true); end;
    [Test] procedure V7_GlobalRecordToLocalVariant() begin Raises('V7', false); end;
    [Test] procedure V8_VarRecordParameterToLocalVariant() begin Raises('V8', true); end;
    [Test] procedure V9_RecordToOtherCodeunit() begin Raises('V9', false); end;
    [Test] procedure V10_RecordToPublisher() begin Raises('V10', false); end;
    [Test] procedure V11_FilledLocalToLocalVariant() begin Raises('V11', false); end;
    [Test] procedure V12_FilledLocalToValueParameter() begin Raises('V12', false); end;
    [Test] procedure V13_RecordToValueRecordParameter() begin Raises('V13', false); end;
    [Test] procedure V14_ValueParameterToLocalVariant() begin Raises('V14', true); end;
    [Test] procedure V15_ExitRecordIntoLocalVariant() begin Raises('V15', true); end;
    [Test] procedure V16_ExitFilledIntoLocalVariant() begin Raises('V16', true); end;
    [Test] procedure V17_RecordToArrayElement() begin Raises('V17', false); end;
    [Test] procedure V18_RecordToInterface() begin Raises('V18', false); end;
    [Test] procedure V20_TemporaryRecord() begin Runs('V20', false); end;
    [Test] procedure V22_ExitRecordDiscarded() begin Raises('V22', true); end;
    [Test] procedure V23_ExitFilledDiscarded() begin Raises('V23', true); end;
    [Test] procedure V24_FilledToValueRecordParameter() begin Raises('V24', false); end;
    [Test] procedure V25_TemporaryRecordToPublisher() begin Runs('V25', true); end;

    [Test] procedure W1_RecordResultDiscarded() begin Raises('W1', true); end;
    [Test] procedure W2_RecordResultToRecord() begin Raises('W2', true); end;
    [Test] procedure W3_RecordResultToLocalVariant() begin Raises('W3', true); end;
    [Test] procedure W4_RecordResultToArrayElement() begin Raises('W4', true); end;
    [Test] procedure W5_RecordResultToValueParameter() begin Raises('W5', true); end;
    [Test] procedure W6_RecordResultToValueRecordParameter() begin Raises('W6', true); end;
    [Test] procedure W7_NamedRecordResultToLocalVariant() begin Raises('W7', true); end;
    [Test] procedure W8_RecordToRecord() begin Raises('W8', false); end;
    [Test] procedure W9_StoredToTemporaryParameter() begin Raises('W9', false); end;
    [Test] procedure W10_TemporaryToTemporaryParameter() begin Runs('W10', true); end;
    [Test] procedure W11_VarPublisher_ValueSubscriber() begin Raises('W11', false); end;
    [Test] procedure W12_VarPublisher_VarSubscriber() begin Runs('W12', true); end;
    [Test] procedure W13_VarVariantPublisher_ValueSubscriber() begin Raises('W13', false); end;
    [Test] procedure W14_RecordsToValueArrayParameter() begin Raises('W14', false); end;
    [Test] procedure W15_RecordsToVarArrayParameter() begin Runs('W15', true); end;
    [Test] procedure W16_FilledElementToValueArrayParameter() begin Raises('W16', false); end;
    [Test] procedure W20_NamedVariantResultFilledThenDisconnected() begin Raises('W20', true); end;
    [Test] procedure W21_NamedRecordResultDiscarded() begin Runs('W21', true); end;
    [Test] procedure W22_BareExitDiscarded() begin Runs('W22', true); end;
    [Test] procedure W23_StoredToTemporary() begin Raises('W23', false); end;
    [Test] procedure W24_TemporaryToStored() begin Raises('W24', false); end;
    [Test] procedure W25_RecordToRecordArrayElement() begin Raises('W25', false); end;
    [Test] procedure W26_ExitTemporaryDiscarded() begin Raises('W26', true); end;
    [Test] procedure W29_RecordToItself() begin Raises('W29', false); end;
    [Test] procedure W30_CopyIntoTemporary() begin Raises('W30', false); end;
    [Test] procedure W31_TransferFieldsIntoTemporary() begin Raises('W31', false); end;
    [Test] procedure W32_ExitStoredFromTemporaryResult() begin Raises('W32', true); end;
    [Test] procedure W33_RecordsToPublisherWithArray() begin Raises('W33', false); end;
    [Test] procedure W34_ExitTemporaryFromTemporaryResult() begin Runs('W34', true); end;
    [Test] procedure W35_TemporaryToValueRecordParameter() begin Raises('W35', false); end;
    [Test] procedure W36_TemporaryToTemporary() begin Runs('W36', false); end;
    [Test] procedure W37_NamedVariantResultDiscarded() begin Runs('W37', true); end;
    [Test] procedure W38_TemporaryInVariantToStored() begin Raises('W38', false); end;
    [Test] procedure W39_CopyTemporaryIntoTemporary() begin Runs('W39', false); end;
    [Test] procedure W40_TransferFieldsIntoOrdinaryTable() begin Raises('W40', false); end;

    [Test]
    procedure W27_ExitRecordResult_VarParameterKeepsItsValue()
    var
        OtherRow: Record "NBC Row";
        Number: Integer;
    begin
        Start();
        asserterror OtherRow := CountAndGetRow(Number);
        Check(true);
        if Number <> 1 then
            Error('number: %1', Number);
    end;

    [Test]
    procedure V19_RecordToUsedTryFunction()
    var
        Row: Record "NBC Row";
    begin
        Start();
        if TryTake(Row) then
            Error('the TryFunction returned true');
        Check(false);
    end;

    // The error an `exit` raises is an error of its procedure: what the procedure gave its var parameter stays, and the call stack names it.
    [Test]
    procedure W18_ExitRecord_VarParameterKeepsItsValue()
    var
        Dest: Variant;
        Number: Integer;
    begin
        Start();
        asserterror Dest := CountAndReturnRow(Number);
        Check(true);
        if Number <> 1 then
            Error('number: %1', Number);
    end;

    [Test]
    procedure W19_ExitRecord_CallStackNamesTheProcedure()
    var
        Dest: Variant;
        Number: Integer;
    begin
        Start();
        asserterror Dest := CountAndReturnRow(Number);
        if StrPos(GetLastErrorCallStack(), 'CountAndReturnRow') = 0 then
            Error('call stack: %1', GetLastErrorCallStack());
    end;

    // The controls: a default test connection, so every move runs.
    [Test] procedure Connected_ToLocalVariant() begin Start(); Connect(); Act('V7'); end;
    [Test] procedure Connected_ToOtherCodeunit() begin Start(); Connect(); Act('V9'); if not Log.Get() then Error('it did not run'); end;
    [Test] procedure Connected_RecordToRecord() begin Start(); Connect(); Act('W8'); end;
    [Test] procedure Connected_RecordResultToRecord() begin Start(); Connect(); Act('W2'); end;
    [Test] procedure Connected_RecordsToValueArrayParameter() begin Start(); Connect(); Act('W14'); end;

    local procedure Raises(Cell: Text; Ran: Boolean)
    begin
        Start();
        Fill(Source);
        asserterror begin
            Act(Cell);
            Error('it did not raise');
        end;
        Check(Ran);
    end;

    local procedure Runs(Cell: Text; Ran: Boolean)
    begin
        Start();
        Fill(Source);
        Act(Cell);
        if Log.Get() <> Ran then
            Error('ran: %1', Log.Get());
    end;

    local procedure Check(Ran: Boolean)
    begin
        if GetLastErrorCode() <> 'Argument' then
            Error('%1: %2', GetLastErrorCode(), GetLastErrorText());
        if Log.Get() <> Ran then
            Error('ran: %1', Log.Get());
    end;

    local procedure Act(Cell: Text)
    var
        Row: Record "NBC Row";
        TemporaryRow: Record "NBC Row" temporary;
        Callee: Codeunit "NBC Callee";
        Taker: Interface "NBC ITake";
        Dest: Variant;
        Held: Variant;
        Holders: array[2] of Variant;
        OtherRow: Record "NBC Row";
        OtherTemporaryRow: Record "NBC Row" temporary;
        Ordinary: Record "NBC Ordinary";
        Rows: array[2] of Record "NBC Row";
        Number: Integer;
    begin
        case Cell of
            'V1': Dest := Source;
            'V2': GlobalHolder := Source;
            'V3': Ignore(Source);
            'V4': CopyInside(Source);
            'V5': IgnoreValue(Source);
            'V6': AssignToParameter(Number);
            'V7': Dest := GlobalRow;
            'V8': AssignFromParameter(Row);
            'V9': Callee.Take(Row);
            'V10': Callee.OnTake(Row);
            'V11': begin Fill(Held); Dest := Held; end;
            'V12': begin Fill(Held); IgnoreValue(Held); end;
            'V13': IgnoreRecord(Row);
            'V14': begin Connect(); Held := Row; DisconnectThenCopy(Held); end;
            'V15': Dest := ReturnRow();
            'V16': Dest := ReturnSource();
            'V17': Holders[1] := Row;
            'V18': begin Taker := Callee; Taker.Take(Row); end;
            'V20': begin Dest := TemporaryRow; Held := Dest; end;
            'V22': ReturnRow();
            'V23': ReturnSource();
            'V24': IgnoreRecord(Source);
            'V25': Callee.OnTake(TemporaryRow);
            'W1': GetRow();
            'W2': OtherRow := GetRow();
            'W3': Dest := GetRow();
            'W4': Holders[1] := GetRow();
            'W5': IgnoreValue(GetRow());
            'W6': IgnoreRecord(GetRow());
            'W7': Dest := GetNamedRow();
            'W8': OtherRow := Row;
            'W9': IgnoreTemporary(Row);
            'W10': IgnoreTemporary(TemporaryRow);
            'W11': Callee.OnVarRecordByValue(Row);
            'W12': Callee.OnVarRecordByVar(Row);
            'W13': Callee.OnVarVariant(Source);
            'W14': IgnoreRecords(Rows);
            'W15': IgnoreRecordsByVar(Rows);
            'W16': begin Fill(Holders[1]); IgnoreVariants(Holders); end;
            'W20': Dest := NamedVariantResult();
            'W21': GetNamedRow();
            'W22': GetRowByBareExit();
            'W23': TemporaryRow := Row;
            'W24': Row := TemporaryRow;
            'W25': Rows[1] := Row;
            'W26': GetTemporaryRow();
            'W29': Row := Row;
            'W30': TemporaryRow.Copy(Row);
            'W31': TemporaryRow.TransferFields(Row);
            'W32': GetTemporaryDeclared();
            'W33': Callee.OnRecords(Rows);
            'W34': GetTemporaryFromTemporary();
            'W35': IgnoreRecord(TemporaryRow);
            'W36': OtherTemporaryRow := TemporaryRow;
            'W37': NamedVariantResult();
            'W38': begin Dest := TemporaryRow; Row := Dest; end;
            'W39': OtherTemporaryRow.Copy(TemporaryRow);
            'W40': Ordinary.TransferFields(Row);
        end;
    end;

    local procedure Ignore(var Value: Variant) begin Log.Set(true); end;
    local procedure IgnoreValue(Value: Variant) begin Log.Set(true); end;
    local procedure IgnoreRecord(Row: Record "NBC Row") begin Log.Set(true); end;
    local procedure CopyInside(var Value: Variant) var Copied: Variant; begin Log.Set(true); Copied := Value; end;
    local procedure AssignToParameter(Value: Variant) var Row: Record "NBC Row"; begin Log.Set(true); Value := Row; end;
    local procedure AssignFromParameter(var Row: Record "NBC Row") var Dest: Variant; begin Log.Set(true); Dest := Row; end;
    local procedure DisconnectThenCopy(Value: Variant) var Copied: Variant; begin Log.Set(true); Disconnect(); Copied := Value; end;
    local procedure ReturnRow(): Variant var Row: Record "NBC Row"; begin Log.Set(true); exit(Row); end;
    local procedure CountAndReturnRow(var Number: Integer): Variant var Row: Record "NBC Row"; begin Log.Set(true); Number := 1; exit(Row); end;
    local procedure ReturnSource(): Variant begin Log.Set(true); exit(Source); end;
    local procedure GetRow(): Record "NBC Row" var Row: Record "NBC Row"; begin Log.Set(true); exit(Row); end;
    local procedure GetRowByBareExit(): Record "NBC Row" begin Log.Set(true); exit; end;
    local procedure GetTemporaryRow(): Record "NBC Row" var TemporaryRow: Record "NBC Row" temporary; begin Log.Set(true); exit(TemporaryRow); end;
    local procedure GetTemporaryFromTemporary(): Record "NBC Row" temporary var TemporaryRow: Record "NBC Row" temporary; begin Log.Set(true); exit(TemporaryRow); end;
    local procedure GetTemporaryDeclared(): Record "NBC Row" temporary var Row: Record "NBC Row"; begin Log.Set(true); exit(Row); end;
    local procedure CountAndGetRow(var Number: Integer): Record "NBC Row" var Row: Record "NBC Row"; begin Log.Set(true); Number := 1; exit(Row); end;
    local procedure GetNamedRow() Result: Record "NBC Row" begin Log.Set(true); end;
    local procedure NamedVariantResult() Result: Variant var Row: Record "NBC Row"; begin Log.Set(true); Connect(); Result := Row; Disconnect(); end;
    local procedure IgnoreTemporary(Row: Record "NBC Row" temporary) begin Log.Set(true); end;
    local procedure IgnoreRecords(Rows: array[2] of Record "NBC Row") begin Log.Set(true); end;
    local procedure IgnoreRecordsByVar(var Rows: array[2] of Record "NBC Row") begin Log.Set(true); end;
    local procedure IgnoreVariants(Values: array[2] of Variant) begin Log.Set(true); end;
    [TryFunction] local procedure TryTake(Value: Variant) begin Log.Set(true); end;

    local procedure Start() begin Disconnect(); Clear(GlobalHolder); Clear(Source); Log.Set(false); ClearLastError(); end;

    local procedure Fill(var Value: Variant) var Row: Record "NBC Row"; begin Connect(); Value := Row; Disconnect(); end;

    local procedure Connect()
    begin
        RegisterTableConnection(TableConnectionType::CRM, 'NBC', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'NBC');
    end;

    local procedure Disconnect()
    begin
        if HasTableConnection(TableConnectionType::CRM, 'NBC') then
            UnregisterTableConnection(TableConnectionType::CRM, 'NBC');
    end;
}
