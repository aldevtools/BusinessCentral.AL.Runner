// An open CRM record (al-runner issue 10886) through a RecordRef and a FieldRef, more methods of a record, and CopyFilters (corpus PR 2590,
// CrmRecordRefMoves.al). Bound is a stored record used while connected, Fresh one never used, Temporary a temporary one.
codeunit 50909 "NBR Tests"
{
    Subtype = Test;

    [Test] procedure RefCopy_Temporary_FromFresh() begin CopyRef('Temporary', 'Fresh', false, false, 'Connection'); end;
    [Test] procedure RefCopy_Temporary_FromFresh_Share() begin CopyRef('Temporary', 'Fresh', true, false, 'Connection'); end;
    [Test] procedure RefCopy_Temporary_FromBound() begin CopyRef('Temporary', 'Bound', false, false, ''); end;
    [Test] procedure RefCopy_Temporary_FromBound_Share() begin CopyRef('Temporary', 'Bound', true, false, 'Share'); end;
    [Test] procedure RefCopy_Temporary_FromTemporary() begin CopyRef('Temporary', 'Temporary', false, false, ''); end;
    [Test] procedure RefCopy_Temporary_FromTemporary_Share() begin CopyRef('Temporary', 'Temporary', true, false, ''); end;
    [Test] procedure RefCopy_Temporary_FromRefBound() begin CopyRef('Temporary', 'RefBound', false, false, ''); end;
    [Test] procedure RefCopy_Temporary_FromRefBound_Share() begin CopyRef('Temporary', 'RefBound', true, false, 'Share'); end;
    [Test] procedure RefCopy_Temporary_FromRefTemporary() begin CopyRef('Temporary', 'RefTemporary', false, false, ''); end;
    [Test] procedure RefCopy_Temporary_FromRefTemporary_Share() begin CopyRef('Temporary', 'RefTemporary', true, false, ''); end;
    [Test] procedure Ref_Init() begin Method('Ref_Init', ''); end;
    [Test] procedure Ref_SetRecFilter() begin Method('Ref_SetRecFilter', ''); end;
    [Test] procedure Ref_GetPosition() begin Method('Ref_GetPosition', ''); end;
    [Test] procedure Ref_SetPosition() begin Method('Ref_SetPosition', ''); end;
    [Test] procedure Ref_GetView() begin Method('Ref_GetView', ''); end;
    [Test] procedure Ref_SetView() begin Method('Ref_SetView', ''); end;
    [Test] procedure Ref_FieldSetRange() begin Method('Ref_FieldSetRange', ''); end;
    [Test] procedure Ref_FieldSetFilter() begin Method('Ref_FieldSetFilter', ''); end;
    [Test] procedure Ref_FieldGetFilter() begin Method('Ref_FieldGetFilter', ''); end;
    [Test] procedure Ref_FieldGetRangeMin() begin Method('Ref_FieldGetRangeMin', ''); end;
    [Test] procedure Ref_FieldGetRangeMax() begin Method('Ref_FieldGetRangeMax', ''); end;
    [Test] procedure Ref_FieldTestField() begin Method('Ref_FieldTestField', ''); end;
    [Test] procedure Ref_FieldValue() begin Method('Ref_FieldValue', ''); end;
    [Test] procedure Ref_Mark() begin Method('Ref_Mark', ''); end;
    [Test] procedure Ref_MarkedOnly() begin Method('Ref_MarkedOnly', ''); end;
    [Test] procedure Ref_ClearMarks() begin Method('Ref_ClearMarks', ''); end;
    [Test] procedure Ref_CurrentKey() begin Method('Ref_CurrentKey', ''); end;
    [Test] procedure Ref_Ascending() begin Method('Ref_Ascending', ''); end;
    [Test] procedure Ref_Close() begin Method('Ref_Close', ''); end;
    [Test] procedure Ref_FieldValidate() begin Method('Ref_FieldValidate', 'Connection'); end;
    [Test] procedure Ref_Modify() begin Method('Ref_Modify', 'Connection'); end;
    [Test] procedure Record_SetRecFilter() begin Method('Record_SetRecFilter', ''); end;
    [Test] procedure Record_GetFilter() begin Method('Record_GetFilter', ''); end;
    [Test] procedure Record_GetRangeMin() begin Method('Record_GetRangeMin', ''); end;
    [Test] procedure Record_GetRangeMax() begin Method('Record_GetRangeMax', ''); end;
    [Test] procedure Record_FilterGroup() begin Method('Record_FilterGroup', ''); end;
    [Test] procedure Record_CurrentKey() begin Method('Record_CurrentKey', ''); end;
    [Test] procedure Record_Ascending() begin Method('Record_Ascending', ''); end;
    [Test] procedure Record_FieldActive() begin Method('Record_FieldActive', ''); end;
    [Test] procedure Record_IsTemporary() begin Method('Record_IsTemporary', ''); end;
    [Test] procedure Record_TableName() begin Method('Record_TableName', ''); end;
    [Test] procedure Record_FieldName() begin Method('Record_FieldName', ''); end;
    [Test] procedure Record_GetView() begin Method('Record_GetView', ''); end;
    [Test] procedure Record_SetView() begin Method('Record_SetView', ''); end;
    [Test] procedure Record_GetPosition() begin Method('Record_GetPosition', ''); end;
    [Test] procedure Record_SetPosition() begin Method('Record_SetPosition', ''); end;
    [Test] procedure Record_Mark() begin Method('Record_Mark', ''); end;
    [Test] procedure Record_MarkedOnly() begin Method('Record_MarkedOnly', ''); end;
    [Test] procedure Record_SetLoadFields() begin Method('Record_SetLoadFields', ''); end;
    [Test] procedure Record_SetAscending() begin Method('Record_SetAscending', ''); end;
    [Test] procedure Record_ClearMarks() begin Method('Record_ClearMarks', ''); end;
    [Test] procedure CopyFilters_Fresh_FromFresh() begin Filters('Fresh', 'Fresh', false, 'Connection'); end;
    [Test] procedure CopyFilters_Fresh_FromBound() begin Filters('Fresh', 'Bound', false, 'Connection'); end;
    [Test] procedure CopyFilters_Fresh_FromTemporary() begin Filters('Fresh', 'Temporary', false, 'Connection'); end;
    [Test] procedure CopyFilters_Bound_FromFresh() begin Filters('Bound', 'Fresh', false, 'Connection'); end;
    [Test] procedure CopyFilters_Bound_FromBound() begin Filters('Bound', 'Bound', false, ''); end;
    [Test] procedure CopyFilters_Bound_FromTemporary() begin Filters('Bound', 'Temporary', false, ''); end;
    [Test] procedure CopyFilters_Temporary_FromFresh() begin Filters('Temporary', 'Fresh', false, 'Connection'); end;
    [Test] procedure CopyFilters_Temporary_FromBound() begin Filters('Temporary', 'Bound', false, ''); end;
    [Test] procedure CopyFilters_Temporary_FromTemporary() begin Filters('Temporary', 'Temporary', false, ''); end;
    [Test] procedure CopyFilter_Bound_FromFresh() begin Filters('Bound', 'Fresh', true, 'Connection'); end;
    [Test] procedure CopyFilter_Fresh_FromBound() begin Filters('Fresh', 'Bound', true, 'Connection'); end;
    [Test] procedure CopyFilter_Bound_FromBound() begin Filters('Bound', 'Bound', true, ''); end;
    [Test] procedure CopyFilter_Fresh_FromOrdinary() begin Filters('Fresh', 'Ordinary', true, 'Connection'); end;
    [Test] procedure CopyFilter_Bound_FromOrdinary() begin Filters('Bound', 'Ordinary', true, ''); end;
    [Test] procedure CopyFilter_Ordinary_FromBound() begin Filters('Ordinary', 'Bound', true, ''); end;
    [Test] procedure CopyFilter_Ordinary_FromFresh() begin Filters('Ordinary', 'Fresh', true, 'Connection'); end;
    [Test] procedure CopyFilter_Temporary_FromFresh() begin Filters('Temporary', 'Fresh', true, 'Connection'); end;

    // main refuses these: they stay last, so that no other test runs after a refused one.
    [Test] procedure RefCopy_Bound_FromFresh() begin CopyRef('Bound', 'Fresh', false, false, 'Connection'); end;
    [Test] procedure RefCopy_Bound_FromFresh_Share() begin CopyRef('Bound', 'Fresh', true, false, 'Connection'); end;
    [Test] procedure RefCopy_Bound_FromBound() begin CopyRef('Bound', 'Bound', false, false, ''); end;
    [Test] procedure RefCopy_Bound_FromBound_Share() begin CopyRef('Bound', 'Bound', true, false, 'Share'); end;
    [Test] procedure RefCopy_Bound_FromTemporary() begin CopyRef('Bound', 'Temporary', false, false, ''); end;
    [Test] procedure RefCopy_Bound_FromTemporary_Share() begin CopyRef('Bound', 'Temporary', true, false, 'Share'); end;
    [Test] procedure RefCopy_Bound_FromRefBound() begin CopyRef('Bound', 'RefBound', false, false, ''); end;
    [Test] procedure RefCopy_Bound_FromRefBound_Share() begin CopyRef('Bound', 'RefBound', true, false, 'Share'); end;
    [Test] procedure RefCopy_Bound_FromRefTemporary() begin CopyRef('Bound', 'RefTemporary', false, false, ''); end;
    [Test] procedure RefCopy_Bound_FromRefTemporary_Share() begin CopyRef('Bound', 'RefTemporary', true, false, 'Share'); end;
    [Test] procedure RefCopy_Connected_Bound_FromFresh() begin CopyRef('Bound', 'Fresh', false, true, ''); end;
    [Test] procedure RefCopy_Connected_Bound_FromBound() begin CopyRef('Bound', 'Bound', false, true, ''); end;
    [Test] procedure RefCopy_Connected_Bound_FromTemporary() begin CopyRef('Bound', 'Temporary', false, true, ''); end;
    [Test] procedure Connected_GetPosition() begin Method('Connected_GetPosition', ''); end;
    [Test] procedure Connected_SetPosition() begin Method('Connected_SetPosition', ''); end;
    [Test] procedure Connected_GetView() begin Method('Connected_GetView', ''); end;
    [Test] procedure Connected_SetView() begin Method('Connected_SetView', ''); end;
    [Test] procedure Connected_Mark() begin Method('Connected_Mark', ''); end;
    [Test] procedure Connected_MarkedOnly() begin Method('Connected_MarkedOnly', ''); end;
    [Test] procedure Connected_ClearMarks() begin Method('Connected_ClearMarks', ''); end;
    [Test] procedure Connected_FieldActive() begin Method('Connected_FieldActive', ''); end;
    [Test] procedure Connected_SetAscending() begin Method('Connected_SetAscending', ''); end;
    [Test] procedure Connected_SetLoadFields() begin Method('Connected_SetLoadFields', ''); end;
    [Test] procedure Connected_MarkedOnlyCount() begin Method('Connected_MarkedOnlyCount', ''); end;
    [Test] procedure Connected_LoadFieldsGet() begin Method('Connected_LoadFieldsGet', ''); end;

    local procedure CopyRef(Receiver: Text; Source: Text; Share: Boolean; Connected: Boolean; Expected: Text)
    var
        Fresh: Record "NBC Row";
        Bound: Record "NBC Row";
        Mine: Record "NBC Row";
        TemporaryRow: Record "NBC Row" temporary;
        MyTemporary: Record "NBC Row" temporary;
        Ref: RecordRef;
        SourceRef: RecordRef;
        A: Integer;
        Want: Integer;
    begin
        Connect();
        Mine.A := 5;
        Bound.A := 1;
        TemporaryRow.A := 1;
        if Receiver = 'Temporary' then Ref.GetTable(MyTemporary) else Ref.GetTable(Mine);
        if Source = 'RefTemporary' then SourceRef.GetTable(TemporaryRow) else SourceRef.GetTable(Bound);
        if not Connected then
            Disconnect();
        ClearLastError();
        asserterror begin
            case true of
                (Source = 'Fresh') and Share: Ref.Copy(Fresh, true);
                (Source = 'Fresh'): Ref.Copy(Fresh);
                (Source = 'Bound') and Share: Ref.Copy(Bound, true);
                (Source = 'Bound'): Ref.Copy(Bound);
                (Source = 'Temporary') and Share: Ref.Copy(TemporaryRow, true);
                (Source = 'Temporary'): Ref.Copy(TemporaryRow);
                Share: Ref.Copy(SourceRef, true);
                else Ref.Copy(SourceRef);
            end;
            Error('it ran');
        end;
        Check(Expected);
        if Expected <> '' then
            exit;
        if Source <> 'Fresh' then
            Want := 1;
        A := Ref.Field(2).Value;
        if (A <> Want) or (Ref.IsTemporary() <> (Receiver = 'Temporary')) then
            Error('A %1, temporary %2', A, Ref.IsTemporary());
    end;

    local procedure Method(Cell: Text; Expected: Text)
    var
        Bound: Record "NBC Row";
        Fresh: Record "NBC Row";
        Other: Record "NBC Row";
        Ref: RecordRef;
        Got: Text;
        Want: Text;
    begin
        Connect();
        Bound.A := 1;
        Ref.GetTable(Bound);
        Disconnect();
        ClearLastError();
        asserterror begin
            case Cell of
                'Ref_Init': begin Ref.Init(); Got := Format(Ref.Field(2).Value); Want := '0'; end;
                'Ref_SetRecFilter': begin Ref.SetRecFilter(); Got := Format(Ref.HasFilter()); Want := 'Yes'; end;
                'Ref_GetPosition': begin Got := CopyStr(Ref.GetPosition(), 1, 8); Want := 'K=CONST('; end;
                'Ref_SetPosition': Ref.SetPosition(Ref.GetPosition());
                'Ref_GetView': begin Got := Ref.GetView(); Want := 'VERSION(1) SORTING(K)'; end;
                'Ref_SetView': Ref.SetView('');
                'Ref_FieldSetRange': begin Ref.Field(2).SetRange(3); Got := Ref.GetFilters(); Want := 'A: 3'; end;
                'Ref_FieldSetFilter': begin Ref.Field(2).SetFilter('>3'); Got := Ref.GetFilters(); Want := 'A: >3'; end;
                'Ref_FieldGetFilter': begin Ref.Field(2).SetRange(3); Got := Ref.Field(2).GetFilter(); Want := '3'; end;
                'Ref_FieldGetRangeMin': begin Ref.Field(2).SetRange(3); Got := Format(Ref.Field(2).GetRangeMin()); Want := '3'; end;
                'Ref_FieldGetRangeMax': begin Ref.Field(2).SetRange(3, 5); Got := Format(Ref.Field(2).GetRangeMax()); Want := '5'; end;
                'Ref_FieldTestField': Ref.Field(2).TestField(1);
                'Ref_FieldValue': begin Ref.Field(2).Value := 4; Got := Format(Ref.Field(2).Value); Want := '4'; end;
                'Ref_Mark': begin Ref.Mark(true); Got := Format(Ref.Mark()); Want := 'Yes'; end;
                'Ref_MarkedOnly': begin Ref.MarkedOnly(true); Got := Format(Ref.MarkedOnly()); Want := 'Yes'; end;
                'Ref_ClearMarks': Ref.ClearMarks();
                'Ref_CurrentKey': begin Got := Ref.CurrentKey(); Want := 'K'; end;
                'Ref_Ascending': begin Ref.Ascending(false); Got := Format(Ref.Ascending()); Want := 'No'; end;
                'Ref_Close': Ref.Close();
                'Ref_FieldValidate': Ref.Field(2).Validate(4);
                'Ref_Modify': Ref.Modify();
                'Record_SetRecFilter': begin Bound.SetRecFilter(); Got := Format(Bound.HasFilter()); Want := 'Yes'; end;
                'Record_GetFilter': begin Bound.SetRange(A, 3); Got := Bound.GetFilter(A); Want := '3'; end;
                'Record_GetRangeMin': begin Bound.SetRange(A, 3); Got := Format(Bound.GetRangeMin(A)); Want := '3'; end;
                'Record_GetRangeMax': begin Bound.SetRange(A, 3, 5); Got := Format(Bound.GetRangeMax(A)); Want := '5'; end;
                'Record_FilterGroup': begin Bound.FilterGroup(2); Got := Format(Bound.FilterGroup()); Want := '2'; end;
                'Record_CurrentKey': begin Got := Bound.CurrentKey(); Want := 'K'; end;
                'Record_Ascending': begin Got := Format(Bound.Ascending()); Want := 'Yes'; end;
                'Record_FieldActive': begin Got := Format(Bound.FieldActive(A)); Want := 'Yes'; end;
                'Record_IsTemporary': begin Got := Format(Bound.IsTemporary()); Want := 'No'; end;
                'Record_TableName': begin Got := Bound.TableName(); Want := 'NBC Row'; end;
                'Record_FieldName': begin Got := Bound.FieldName(A); Want := 'A'; end;
                'Record_GetView': begin Got := Bound.GetView(); Want := 'VERSION(1) SORTING(K)'; end;
                'Record_SetView': Bound.SetView('');
                'Record_GetPosition': begin Got := CopyStr(Bound.GetPosition(), 1, 8); Want := 'K=CONST('; end;
                'Record_SetPosition': Bound.SetPosition(Bound.GetPosition());
                'Record_Mark': Bound.Mark(true);
                'Record_MarkedOnly': Bound.MarkedOnly(true);
                'Record_ClearMarks': Bound.ClearMarks();
                'Record_SetLoadFields': Bound.SetLoadFields(A);
                'Record_SetAscending': begin Bound.SetAscending(K, false); Got := Format(Bound.GetAscending(K)); Want := 'No'; end;
                'Connected_GetPosition': begin Connect(); Got := CopyStr(Bound.GetPosition(), 1, 8); Want := 'K=CONST('; end;
                'Connected_SetPosition': begin Connect(); Bound.SetPosition(Bound.GetPosition()); end;
                'Connected_GetView': begin Connect(); Got := Bound.GetView(); Want := 'VERSION(1) SORTING(K)'; end;
                'Connected_SetView': begin Connect(); Bound.SetView(''); end;
                'Connected_Mark': begin Connect(); Bound.Mark(true); Got := Format(Bound.Mark()); Want := 'Yes'; end;
                'Connected_MarkedOnly': begin Connect(); Bound.MarkedOnly(true); Got := Format(Bound.MarkedOnly()); Want := 'Yes'; end;
                'Connected_ClearMarks': begin Connect(); Bound.ClearMarks(); end;
                'Connected_FieldActive': begin Connect(); Got := Format(Bound.FieldActive(A)); Want := 'Yes'; end;
                'Connected_SetAscending': begin Connect(); Bound.SetAscending(K, false); Got := Format(Bound.GetAscending(K)); Want := 'No'; end;
                'Connected_SetLoadFields': begin Connect(); Bound.SetLoadFields(A); end;
                'Connected_MarkedOnlyCount': begin Connect(); Clear(Bound); Bound.Insert(); Clear(Bound); Bound.Insert(); Bound.Mark(true); Bound.MarkedOnly(true); Got := Format(Bound.Count()); Want := '1'; end;
                'Connected_LoadFieldsGet': begin Connect(); Fresh.A := 7; Fresh.Insert(); Other.SetLoadFields(K); Other.Get(Fresh.K); Got := Format(Other.A); Want := '7'; end;
                else Error('no cell %1', Cell);
            end;
            Error('it ran');
        end;
        Check(Expected);
        if Got <> Want then
            Error('%1, expected %2', Got, Want);
    end;

    local procedure Filters(Receiver: Text; Source: Text; OneField: Boolean; Expected: Text)
    var
        Fresh: Record "NBC Row";
        Fresh2: Record "NBC Row";
        Bound: Record "NBC Row";
        Bound2: Record "NBC Row";
        TemporaryRow: Record "NBC Row" temporary;
        TemporaryRow2: Record "NBC Row" temporary;
        Ordinary: Record "NBC Ordinary";
        Ordinary2: Record "NBC Ordinary";
    begin
        Connect();
        Bound.A := 1;
        Bound2.SetRange(A, 3);
        TemporaryRow2.SetRange(A, 3);
        Ordinary.SetRange(A, 3);
        Disconnect();
        ClearLastError();
        asserterror begin
            case Receiver + Source + Format(OneField) of
                'FreshFreshNo': Fresh.CopyFilters(Fresh2);
                'FreshBoundNo': Fresh.CopyFilters(Bound2);
                'FreshTemporaryNo': Fresh.CopyFilters(TemporaryRow2);
                'BoundFreshNo': Bound.CopyFilters(Fresh2);
                'BoundBoundNo': Bound.CopyFilters(Bound2);
                'BoundTemporaryNo': Bound.CopyFilters(TemporaryRow2);
                'TemporaryFreshNo': TemporaryRow.CopyFilters(Fresh2);
                'TemporaryBoundNo': TemporaryRow.CopyFilters(Bound2);
                'TemporaryTemporaryNo': TemporaryRow.CopyFilters(TemporaryRow2);
                'BoundFreshYes': Fresh2.CopyFilter(A, Bound.A);
                'FreshBoundYes': Bound2.CopyFilter(A, Fresh.A);
                'BoundBoundYes': Bound2.CopyFilter(A, Bound.A);
                'FreshOrdinaryYes': Ordinary.CopyFilter(A, Fresh.A);
                'BoundOrdinaryYes': Ordinary.CopyFilter(A, Bound.A);
                'OrdinaryBoundYes': Bound2.CopyFilter(A, Ordinary2.A);
                'OrdinaryFreshYes': Fresh2.CopyFilter(A, Ordinary2.A);
                'TemporaryFreshYes': Fresh2.CopyFilter(A, TemporaryRow.A);
                else Error('no cell');
            end;
            Error('it ran');
        end;
        Check(Expected);
        if (Expected = '') and (Bound.GetFilters() + TemporaryRow.GetFilters() + Ordinary2.GetFilters() <> 'A: 3') then
            Error('filters %1 %2', Bound.GetFilters(), TemporaryRow.GetFilters());
    end;

    /// Expected: empty when it runs, Connection or Share for the two errors.
    local procedure Check(Expected: Text)
    var
        Got: Text;
    begin
        case true of
            GetLastErrorText() = 'it ran': Got := '';
            (GetLastErrorCode() = 'Argument') and (StrPos(GetLastErrorText(), 'Table connection') = 1): Got := 'Connection';
            (GetLastErrorCode() = 'Argument') and (StrPos(GetLastErrorText(), 'The COPY function') = 1): Got := 'Share';
            else Got := GetLastErrorCode() + ' ' + GetLastErrorText();
        end;
        if Got <> Expected then
            Error('expected "%1", got "%2"', Expected, Got);
    end;

    local procedure Connect()
    begin
        if HasTableConnection(TableConnectionType::CRM, 'NBR') then
            Disconnect();
        RegisterTableConnection(TableConnectionType::CRM, 'NBR', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'NBR');
    end;

    local procedure Disconnect()
    begin
        UnregisterTableConnection(TableConnectionType::CRM, 'NBR');
    end;
}
