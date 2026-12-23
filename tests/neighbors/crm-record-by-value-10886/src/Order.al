// Where a move of a CRM record needs the connection and which error comes first (corpus PR 2581, CrmRecordMoveOrder.al; the cell of each
// test is in its name). "Fresh": a stored record never used; "open": one used while a test connection was the default one, which is gone since.
codeunit 50906 "NBO Publisher"
{
    [InternalEvent(false)] internal procedure OnE1(Rows: array[2] of Record "NBC Row") begin end;
    [InternalEvent(false)] internal procedure OnE2(Values: array[2] of Variant) begin end;
    [InternalEvent(false)] internal procedure OnE3(Values: array[2] of Variant) begin end;
    [InternalEvent(false)] internal procedure OnE4(var Rows: array[2] of Record "NBC Row") begin end;
    [InternalEvent(false)] internal procedure OnE5(var Values: array[2] of Variant) begin end;
    [InternalEvent(false)] internal procedure OnE6(Row: Record "NBC Row") begin end;
    [InternalEvent(false)] internal procedure OnE7(Value: Variant) begin end;
    [InternalEvent(false)] internal procedure OnE9(Row: Record "NBC Row") begin end;
    [InternalEvent(false)] internal procedure OnE10(var Row: Record "NBC Row") begin end;
    [InternalEvent(false)] internal procedure OnE11(Rows: array[2] of Record "NBC Row") begin end;
}
codeunit 50907 "NBO Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBO Publisher", 'OnE3', '', false, false)]
    local procedure TakesE3(Values: array[2] of Variant) begin end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBO Publisher", 'OnE4', '', false, false)]
    local procedure TakesE4(Rows: array[2] of Record "NBC Row") begin end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBO Publisher", 'OnE5', '', false, false)]
    local procedure TakesE5(Values: array[2] of Variant) begin end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBO Publisher", 'OnE9', '', false, false)]
    local procedure TakesE9(Row: Record "NBC Row") begin end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBO Publisher", 'OnE10', '', false, false)]
    local procedure TakesE10(Row: Record "NBC Row") begin end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBO Publisher", 'OnE11', '', false, false)]
    local procedure TakesE11(Rows: array[2] of Record "NBC Row") begin end;
}
codeunit 50908 "NBO Tests"
{
    Subtype = Test;

    [Test] procedure Copy_Connected_FreshIntoTemporary() begin CopyConnected('Temporary', 'Fresh'); end;
    [Test] procedure E1_RecordsToPublisherNoSubscriber() begin Is('E1', ''); end;
    [Test] procedure E2_VariantsToPublisherNoSubscriber() begin Is('E2', ''); end;
    [Test] procedure E3_VariantsToPublisherAndSubscriber() begin Is('E3', 'Argument'); end;
    [Test] procedure E4_VarRecordsPublisher_ValueSubscriber() begin Is('E4', 'Argument'); end;
    [Test] procedure E5_VarVariantsPublisher_ValueSubscriber() begin Is('E5', 'Argument'); end;
    [Test] procedure E6_RecordToPublisherNoSubscriber() begin Is('E6', ''); end;
    [Test] procedure E7_FilledToPublisherNoSubscriber() begin Is('E7', ''); end;
    [Test] procedure E8_TemporaryToPublisherNoSubscriber() begin Is('E8', ''); end;
    [Test] procedure E9_TemporaryToPublisherAndSubscriber() begin Is('E9', 'Argument'); end;
    [Test] procedure E10_TemporaryToVarPublisher_ValueSubscriber() begin Is('E10', 'Argument'); end;
    [Test] procedure E11_RecordsToPublisherAndSubscriber() begin Is('E11', 'Argument'); end;
    [Test] procedure E12_TemporaryRecordsToValueArrayParameter() begin Is('E12', 'Argument'); end;
    [Test] procedure T1_FilledToOtherTable() begin Is('T1', 'NotSupportedOperation'); end;
    [Test] procedure T2_FilledToOtherTable_Connected() begin Is('T2', 'NotSupportedOperation'); end;
    [Test] procedure T3_TemporaryInVariantToOtherTable() begin Is('T3', 'NotSupportedOperation'); end;
    [Test] procedure T4_TemporaryInVariantToOtherTable_Connected() begin Is('T4', 'NotSupportedOperation'); end;
    [Test] procedure T5_FilledToFresh() begin Is('T5', 'Argument'); end;
    [Test] procedure T6_FilledToFresh_Connected() begin Is('T6', ''); end;
    [Test] procedure T7_OtherTableInVariantToFresh() begin Is('T7', 'NotSupportedOperation'); end;
    [Test] procedure T8_OtherTableInVariantToFresh_Connected() begin Is('T8', 'NotSupportedOperation'); end;
    [Test] procedure B1_OpenToOpen() begin Is('B1', ''); end;
    [Test] procedure B2_OpenToFresh() begin Is('B2', 'Argument'); end;
    [Test] procedure B3_FreshToOpen() begin Is('B3', 'Argument'); end;
    [Test] procedure B4_TemporaryToOpen() begin Is('B4', ''); end;
    [Test] procedure B5_OpenToVariant() begin Is('B5', 'Argument'); end;
    [Test] procedure B6_FilledToOpen() begin Is('B6', ''); end;
    [Test] procedure B7_OpenToValueRecordParameter() begin Is('B7', 'Argument'); end;
    [Test] procedure B8_OpenToTemporaryParameter() begin Is('B8', ''); end;
    [Test] procedure B9_OpenToValueVariantParameter() begin Is('B9', 'Argument'); end;
    [Test] procedure B10_ExitOpen() begin Is('B10', 'Argument'); end;
    [Test] procedure B11_OpenTransferredToTemporary() begin Is('B11', ''); end;
    [Test] procedure B12_TemporaryTransferredToOpen() begin Is('B12', ''); end;
    [Test] procedure B13_GetTableOfOpen() begin Is('B13', 'Argument'); end;
    [Test] procedure B14_OpenRecordsToValueArrayParameter() begin Is('B14', 'Argument'); end;
    [Test] procedure B15_OpenToSubscriber() begin Is('B15', 'Argument'); end;
    [Test] procedure B16_ClearOpensNothing() begin Is('B16', 'Argument'); end;
    [Test] procedure B17_InitOpens() begin Is('B17', ''); end;
    [Test] procedure B18_FieldReadOpens() begin Is('B18', ''); end;
    [Test] procedure B19_ResetOpens() begin Is('B19', ''); end;
    [Test] procedure B20_SetRangeOpens() begin Is('B20', ''); end;
    [Test] procedure B21_AssignmentToItOpens() begin Is('B21', ''); end;
    [Test] procedure B22_VarParameterOpensNothing() begin Is('B22', 'Argument'); end;
    [Test] procedure B23_ClearWithoutConnectionKeepsOpen() begin Is('B23', ''); end;
    [Test] procedure B24_ClearKeepsOpen() begin Is('B24', ''); end;
    [Test] procedure B25_WriteFresh() begin Is('B25', 'Argument'); end;
    [Test] procedure B26_WriteOpen() begin Is('B26', ''); end;
    [Test] procedure B27_ReadFresh() begin Is('B27', 'Argument'); end;
    [Test] procedure B28_FilterFresh() begin Is('B28', 'Argument'); end;
    [Test] procedure D1_AssignmentFromItOpens() begin Is('D1', ''); end;
    [Test] procedure D9_IsEmptyOpens() begin Is('D9', ''); end;
    [Test] procedure D14_TableCaptionOpens() begin Is('D14', ''); end;
    [Test] procedure C1_ReadOpen() begin Is('C1', ''); end;
    [Test] procedure C2_InitOpen() begin Is('C2', ''); end;
    [Test] procedure C3_ResetOpen() begin Is('C3', ''); end;
    [Test] procedure C4_SetRangeOpen() begin Is('C4', ''); end;
    [Test] procedure C5_SetFilterOpen() begin Is('C5', ''); end;
    [Test] procedure C6_GetFiltersOpen() begin Is('C6', ''); end;
    [Test] procedure C7_ValidateOpen() begin Is('C7', 'Argument'); end;
    [Test] procedure C8_TestFieldOpen() begin Is('C8', ''); end;
    [Test] procedure C9_TableCaptionOpen() begin Is('C9', ''); end;
    [Test] procedure C10_FieldNoOpen() begin Is('C10', ''); end;
    [Test] procedure C17_ModifyOpen() begin Is('C17', 'Argument'); end;
    [Test] procedure C19_SetCurrentKeyOpen() begin Is('C19', ''); end;
    [Test] procedure C20_RecordIdOpen() begin Is('C20', ''); end;
    [Test] procedure C22_CopyFiltersOpen() begin Is('C22', ''); end;
    [Test] procedure C24_FieldCaptionOpen() begin Is('C24', ''); end;
    [Test] procedure C25_HasFilterOpen() begin Is('C25', ''); end;

    [Test] procedure Copy_TemporaryIntoTemporary() begin CopyIs('Temporary', 'Temporary', '', ''); end;
    [Test] procedure Copy_FreshIntoTemporary() begin CopyIs('Temporary', 'Fresh', 'Connection', 'Connection'); end;
    [Test] procedure Copy_OpenIntoTemporary() begin CopyIs('Temporary', 'Open', '', 'Share'); end;
    [Test] procedure Copy_TemporaryIntoFresh() begin CopyIs('Fresh', 'Temporary', 'Connection', 'Connection'); end;
    [Test] procedure Copy_FreshIntoFresh() begin CopyIs('Fresh', 'Fresh', 'Connection', 'Connection'); end;
    [Test] procedure Copy_OpenIntoFresh() begin CopyIs('Fresh', 'Open', 'Connection', 'Connection'); end;
    [Test] procedure Copy_TemporaryIntoOpen() begin CopyIs('Open', 'Temporary', '', 'Share'); end;
    [Test] procedure Copy_FreshIntoOpen() begin CopyIs('Open', 'Fresh', 'Connection', 'Connection'); end;
    [Test] procedure Copy_OpenIntoOpen() begin CopyIs('Open', 'Open', '', 'Share'); end;

    [Test] procedure R1_OpenRef_FieldRead() begin Is('R1', ''); end;
    [Test] procedure R2_OpenRef_Reset() begin Is('R2', ''); end;
    [Test] procedure R3_OpenRef_SetTableIntoFresh() begin Is('R3', 'Argument'); end;
    [Test] procedure R4_OpenRef_SetTableIntoOpen() begin Is('R4', ''); end;
    [Test] procedure R8_OpenRef_Duplicate() begin Is('R8', 'Argument'); end;
    // With the connection every copy runs, and only ShareTable raises. main refuses these: they stay last, so that no other test runs after
    // a refused one.
    [Test] procedure D5_CopyIntoItOpens() begin Is('D5', ''); end;
    [Test] procedure Copy_Connected_TemporaryIntoFresh() begin CopyConnected('Fresh', 'Temporary'); end;
    [Test] procedure Copy_Connected_FreshIntoFresh() begin CopyConnected('Fresh', 'Fresh'); end;

    local procedure Is(Cell: Text; Expected: Text)
    begin
        Disconnect();
        ClearLastError();
        asserterror begin
            Act(Cell);
            Error('it ran');
        end;
        Check(Expected);
    end;

    local procedure Check(Expected: Text)
    begin
        if (Expected = '') and (GetLastErrorText() = 'it ran') then
            exit;
        if (Expected = '') or (GetLastErrorCode() <> Expected) then
            Error('expected "%1": %2 %3', Expected, GetLastErrorCode(), GetLastErrorText());
        if (Expected = 'Argument') and (StrPos(GetLastErrorText(), 'Table connection') <> 1) then
            Error('text: %1', GetLastErrorText());
    end;

    local procedure Act(Cell: Text)
    var
        Fresh: Record "NBC Row";
        Bound: Record "NBC Row";
        Bound2: Record "NBC Row";
        Rows: array[2] of Record "NBC Row";
        FreshRows: array[2] of Record "NBC Row";
        TemporaryRow: Record "NBC Row" temporary;
        TemporaryRows: array[2] of Record "NBC Row" temporary;
        Ordinary: Record "NBC Ordinary";
        Publisher: Codeunit "NBO Publisher";
        Ref: RecordRef;
        Ref2: RecordRef;
        Values: array[2] of Variant;
        Filled: Variant;
        Held: Variant;
        Number: Integer;
        Txt: Text;
    begin
        Connect();
        Bound.A := 1;
        Bound2.A := 2;
        Rows[1].A := 1;
        Rows[2].A := 1;
        Filled := Bound;
        Values[1] := Bound;
        if CopyStr(Cell, 1, 1) = 'R' then
            Ref.GetTable(Bound);
        if CopyStr(Cell, 1, 1) in ['B', 'D'] then
            OpenBy(Cell, Fresh, Bound);
        Disconnect();
        case Cell of
            'E1': Publisher.OnE1(FreshRows);
            'E2': Publisher.OnE2(Values);
            'E3': Publisher.OnE3(Values);
            'E4': Publisher.OnE4(FreshRows);
            'E5': Publisher.OnE5(Values);
            'E6': Publisher.OnE6(Fresh);
            'E7': Publisher.OnE7(Filled);
            'E8': Publisher.OnE6(TemporaryRow);
            'E9': Publisher.OnE9(TemporaryRow);
            'E10': Publisher.OnE10(TemporaryRow);
            'E11': Publisher.OnE11(FreshRows);
            'E12': TakeRecords(TemporaryRows);
            'T1': Ordinary := Filled;
            'T2': begin Connect(); Ordinary := Filled; end;
            'T3': begin Held := TemporaryRow; Ordinary := Held; end;
            'T4': begin Connect(); Held := TemporaryRow; Ordinary := Held; end;
            'T5': Fresh := Filled;
            'T6': begin Connect(); Fresh := Filled; end;
            'T7': begin Held := Ordinary; Fresh := Held; end;
            'T8': begin Connect(); Held := Ordinary; Fresh := Held; end;
            'B1': Bound2 := Bound;
            'B2': Fresh := Bound;
            'B3': Bound := Fresh;
            'B4': Bound := TemporaryRow;
            'B5': Held := Bound;
            'B6': Bound := Filled;
            'B7': TakeRecord(Bound);
            'B8': TakeTemporary(Bound);
            'B9': TakeVariant(Bound);
            'B10': Bound2 := Return(Bound);
            'B11': TemporaryRow.TransferFields(Bound);
            'B12': Bound.TransferFields(TemporaryRow);
            'B13': Ref.GetTable(Bound);
            'B14': TakeRecords(Rows);
            'B15': Publisher.OnE9(Bound);
            'B23': begin Clear(Bound); TemporaryRow.Copy(Bound); end;
            'B24': TemporaryRow.Copy(Bound);
            'B25': Fresh.A := 1;
            'B26': begin Bound.A := 7; Connect(); if Bound.A <> 7 then Error('A: %1', Bound.A); end;
            'B27': Number := Fresh.A;
            'B28': Fresh.SetRange(A, 1);
            'C1': if Bound.A <> 1 then Error('A: %1', Bound.A);
            'C2': Bound.Init();
            'C3': Bound.Reset();
            'C4': Bound.SetRange(A, 1);
            'C5': Bound.SetFilter(A, '1');
            'C6': Txt := Bound.GetFilters();
            'C7': Bound.Validate(A, 1);
            'C8': Bound.TestField(A);
            'C9': Txt := Bound.TableCaption();
            'C10': Number := Bound.FieldNo(A);
            'C17': Bound.Modify();
            'C19': Bound.SetCurrentKey(K);
            'C20': Txt := Format(Bound.RecordId());
            'C22': Bound2.CopyFilters(Bound);
            'C24': Txt := Bound.FieldCaption(A);
            'R1': if Format(Ref.Field(2).Value) <> '1' then Error('A: %1', Ref.Field(2).Value);
            'R2': Ref.Reset();
            'R3': Ref.SetTable(Fresh);
            'R4': begin Ref.SetTable(Bound2); if Bound2.A <> 1 then Error('A: %1', Bound2.A); end;
            'R8': Ref2 := Ref.Duplicate();
            'C25': if Bound.HasFilter() then Error('a filter');
            else TemporaryRow.Copy(Fresh);
        end;
    end;

    // One thing done to a fresh record while connected; `Act` then copies from it without the connection.
    local procedure OpenBy(Cell: Text; var Fresh: Record "NBC Row"; var Bound: Record "NBC Row")
    var
        TemporaryRow: Record "NBC Row" temporary;
        Number: Integer;
        Txt: Text;
    begin
        case Cell of
            'B16': Clear(Fresh);
            'B17': Fresh.Init();
            'B18': Number := Fresh.A;
            'B19': Fresh.Reset();
            'B20': Fresh.SetRange(A, 1);
            'B21': Fresh := TemporaryRow;
            'B22': TakeVar(Fresh);
            'B24': Clear(Bound);
            'D1': Bound := Fresh;
            'D5': Fresh.Copy(TemporaryRow);
            'D9': if Fresh.IsEmpty() then;
            'D14': Txt := Fresh.TableCaption();
        end;
    end;

    local procedure CopyIs(Receiver: Text; Source: Text; Plain: Text; Shared: Text)
    begin
        CopyOne(Receiver, Source, 0, false, Plain);
        CopyOne(Receiver, Source, 1, false, Plain);
        CopyOne(Receiver, Source, 2, false, Shared);
    end;

    local procedure CopyConnected(Receiver: Text; Source: Text)
    begin
        CopyOne(Receiver, Source, 0, true, '');
        CopyOne(Receiver, Source, 1, true, '');
        CopyOne(Receiver, Source, 2, true, 'Share');
    end;

    // Share: 0 omitted, 1 false, 2 true.
    local procedure CopyOne(Receiver: Text; Source: Text; Share: Integer; Connected: Boolean; Expected: Text)
    var
        TemporaryTarget: Record "NBC Row" temporary;
        Target: Record "NBC Row";
        TemporarySource: Record "NBC Row" temporary;
        StoredSource: Record "NBC Row";
        Actual: Text;
    begin
        Disconnect();
        Connect();
        if Receiver = 'Open' then
            Target.A := 1;
        if Source = 'Open' then
            StoredSource.A := 5;
        TemporarySource.A := 5;
        if not Connected then
            Disconnect();
        asserterror begin
            case true of
                (Receiver = 'Temporary') and (Source = 'Temporary'):
                    case Share of
                        0: TemporaryTarget.Copy(TemporarySource);
                        1: TemporaryTarget.Copy(TemporarySource, false);
                        2: TemporaryTarget.Copy(TemporarySource, true);
                    end;
                Receiver = 'Temporary':
                    case Share of
                        0: TemporaryTarget.Copy(StoredSource);
                        1: TemporaryTarget.Copy(StoredSource, false);
                        2: TemporaryTarget.Copy(StoredSource, true);
                    end;
                Source = 'Temporary':
                    case Share of
                        0: Target.Copy(TemporarySource);
                        1: Target.Copy(TemporarySource, false);
                        2: Target.Copy(TemporarySource, true);
                    end;
                else
                    case Share of
                        0: Target.Copy(StoredSource);
                        1: Target.Copy(StoredSource, false);
                        2: Target.Copy(StoredSource, true);
                    end;
            end;
            Error('it ran');
        end;
        case true of
            GetLastErrorText() = 'it ran': Actual := '';
            StrPos(GetLastErrorText(), 'Table connection') = 1: Actual := 'Connection';
            StrPos(GetLastErrorText(), 'The COPY function') = 1: Actual := 'Share';
            else Actual := GetLastErrorText();
        end;
        if Actual <> Expected then
            Error('share %1: expected "%2", got "%3"', Share, Expected, Actual);
        Disconnect();
    end;

    local procedure TakeRecord(Row: Record "NBC Row") begin end;
    local procedure TakeTemporary(Row: Record "NBC Row" temporary) begin end;
    local procedure TakeVariant(Value: Variant) begin end;
    local procedure TakeVar(var Row: Record "NBC Row") begin end;
    local procedure TakeRecords(Rows: array[2] of Record "NBC Row") begin end;
    local procedure Return(var Row: Record "NBC Row"): Record "NBC Row" begin exit(Row); end;

    local procedure Connect()
    begin
        RegisterTableConnection(TableConnectionType::CRM, 'NBO', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'NBO');
    end;

    local procedure Disconnect()
    begin
        if HasTableConnection(TableConnectionType::CRM, 'NBO') then
            UnregisterTableConnection(TableConnectionType::CRM, 'NBO');
    end;
}
