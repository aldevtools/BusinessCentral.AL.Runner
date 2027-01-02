// The rows of an open CRM record (al-runner issue 10886): those of the table connection that was the default at its first use (corpus PR 2581,
// CrmRecordMoveOrder.al C11 to C18, F1, R7 and G1 to G12; corpus PR 2598, CrmRecordRowsAfterMove.al). Connection A has two rows, B three.
table 50910 "NBW Row"
{
    TableType = CRM;
    fields
    {
        field(1; K; Guid) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 50911 "NBW Tests"
{
    Subtype = Test;

    [Test] procedure NoConnection_IsEmpty() begin Rows('IsEmpty', '', 'No'); end;
    [Test] procedure NoConnection_Count() begin Rows('Count', '', '2'); end;
    [Test] procedure NoConnection_FindFirst() begin Rows('FindFirst', '', 'found'); end;
    [Test] procedure NoConnection_FindLast() begin Rows('FindLast', '', 'found'); end;
    [Test] procedure NoConnection_FindSetNext() begin Rows('FindSetNext', '', '2'); end;
    [Test] procedure NoConnection_Get() begin Rows('Get', '', '1'); end;
    [Test] procedure NoConnection_Insert() begin Rows('Insert', '', '3'); end;
    [Test] procedure NoConnection_Delete() begin Rows('Delete', '', '1'); end;
    [Test] procedure NoConnection_DeleteAll() begin Rows('DeleteAll', '', '0'); end;
    [Test] procedure NoConnection_RefCount() begin Rows('RefCount', '', '2'); end;
    [Test] procedure NoConnection_OtherRecord() begin Rows('OtherRecord', '', '2'); end;
    [Test] procedure NoConnection_Find() begin Rows('Find', '', 'found'); end;
    [Test] procedure TryFails_Insert() begin Kept('', 'Try'); end;
    [Test] procedure OtherDefault_IsEmpty() begin Rows('IsEmpty', 'B', 'No'); end;
    [Test] procedure OtherDefault_Count() begin Rows('Count', 'B', '2'); end;
    [Test] procedure OtherDefault_FindFirst() begin Rows('FindFirst', 'B', 'found'); end;
    [Test] procedure OtherDefault_FindLast() begin Rows('FindLast', 'B', 'found'); end;
    [Test] procedure OtherDefault_FindSetNext() begin Rows('FindSetNext', 'B', '2'); end;
    [Test] procedure OtherDefault_Get() begin Rows('Get', 'B', '1'); end;
    [Test] procedure OtherDefault_Insert() begin Rows('Insert', 'B', '3'); end;
    [Test] procedure OtherDefault_Delete() begin Rows('Delete', 'B', '1'); end;
    [Test] procedure OtherDefault_DeleteAll() begin Rows('DeleteAll', 'B', '0'); end;
    [Test] procedure OtherDefault_RefCount() begin Rows('RefCount', 'B', '2'); end;
    [Test] procedure OtherDefault_OtherRecord() begin Rows('OtherRecord', 'B', '2'); end;
    [Test] procedure SameNameAgain_Count() begin Rows('Count', 'A', '2'); end;
    [Test] procedure SameNameAgain_FreshCount() begin Rows('FreshCount', 'A', '0'); end;
    [Test] procedure NoConnection_Modify_Raises() begin Refused('Modify'); end;
    [Test] procedure NoConnection_Rename_Raises() begin Refused('Rename'); end;
    [Test] procedure OtherDefault_Modify() begin Rows('Modify', 'B', 'changed'); end;
    [Test] procedure OtherDefault_Rename() begin Rows('Rename', 'B', '2'); end;
    [Test] procedure OtherDefault_Validate() begin Rows('Validate', 'B', '2'); end;
    [Test] procedure Move_Variant() begin Move('Variant', false, 3); end;
    [Test] procedure Move_Variant_Gone() begin Move('Variant', true, 3); end;
    [Test] procedure Move_GetTable() begin Move('GetTable', false, 3); end;
    [Test] procedure Move_GetTable_Gone() begin Move('GetTable', true, 3); end;
    [Test] procedure Move_SetTableFresh() begin Move('SetTableFresh', false, 3); end;
    [Test] procedure Move_SetTableFresh_Gone() begin Move('SetTableFresh', true, 3); end;
    [Test] procedure Move_SetTableOpen() begin Move('SetTableOpen', false, 3); end;
    [Test] procedure Move_SetTableOpen_Gone() begin Move('SetTableOpen', true, 3); end;
    [Test] procedure Move_Parameter() begin Move('Parameter', false, 3); end;
    [Test] procedure Move_Parameter_Gone() begin Move('Parameter', true, 3); end;
    [Test] procedure Move_Result() begin Move('Result', false, 3); end;
    [Test] procedure Move_Result_Gone() begin Move('Result', true, 3); end;
    [Test] procedure Move_ResultVariable() begin Move('ResultVariable', false, 3); end;
    [Test] procedure Move_ResultVariable_Gone() begin Move('ResultVariable', true, 3); end;
    [Test] procedure Move_AssignFresh() begin Move('AssignFresh', false, 3); end;
    [Test] procedure Move_AssignFresh_Gone() begin Move('AssignFresh', true, 3); end;
    [Test] procedure Move_AssignOpen() begin Move('AssignOpen', false, 3); end;
    [Test] procedure Move_AssignOpen_Gone() begin Move('AssignOpen', true, 3); end;
    [Test] procedure Move_TransferFieldsOpen() begin Move('TransferFieldsOpen', false, 3); end;
    [Test] procedure Move_TransferFieldsOpen_Gone() begin Move('TransferFieldsOpen', true, 3); end;
    [Test] procedure Move_Duplicate() begin Move('Duplicate', false, 3); end;
    [Test] procedure Move_Duplicate_Gone() begin Move('Duplicate', true, 3); end;
    [Test] procedure Move_Source() begin Move('Source', false, 2); end;
    [Test] procedure Move_Source_Gone() begin Move('Source', true, 2); end;
    [Test] procedure Move_Clear() begin Move('Clear', false, 2); end;
    [Test] procedure Move_Clear_Gone() begin Move('Clear', true, 2); end;
    [Test] procedure Move_ResetInit() begin Move('ResetInit', false, 2); end;
    [Test] procedure Move_ResetInit_Gone() begin Move('ResetInit', true, 2); end;
    [Test] procedure Move_AssignFromOther() begin Move('AssignFromOther', false, 2); end;
    [Test] procedure Move_AssignFromOther_Gone() begin Move('AssignFromOther', true, 2); end;
    [Test] procedure Target_SetTable() begin Target('SetTable', 1); end;
    [Test] procedure Target_Copy() begin Target('Copy', 1); end;
    [Test] procedure Target_TransferFields() begin Target('TransferFields', 1); end;
    [Test] procedure Target_RefCopy() begin Target('RefCopy', 1); end;
    [Test] procedure Target_SetTableIntoVariantRef() begin Target('SetTableIntoVariantRef', 1); end;
    [Test] procedure Run_Succeeds() begin Target('Run', 1); end;
    [Test] procedure Run_Fails() begin Target('RunFails', 1); end;
    [Test] procedure NamedResult_AtEnd() begin Target('NamedAtEnd', 1); end;
    [Test] procedure NamedResult_BareExit() begin Target('NamedBareExit', 1); end;
    [Test] procedure NamedResult_ToFresh() begin Target('NamedToFresh', 2); end;
    [Test] [HandlerFunctions('OkRequest')] procedure SavedValues_NextRun() begin SavedValues(); end;
    // main refuses these.
    [Test] procedure Error_Insert() begin Kept('Insert', 'Error'); end;
    [Test] procedure Error_Modify() begin Kept('Modify', 'Error'); end;
    [Test] procedure Error_DeleteAll() begin Kept('DeleteAll', 'Error'); end;
    [Test] procedure RunFails_Insert() begin Kept('', 'Run'); end;
    [Test] procedure GetFails_Insert() begin Kept('Insert', 'Get'); end;
    [Test] procedure DuplicateInsert_Insert() begin Kept('Insert', 'Duplicate'); end;
    [Test] procedure TestFieldFails_Insert() begin Kept('Insert', 'TestField'); end;
    [Test] procedure Move_CopyFresh() begin Move('CopyFresh', false, 3); end;
    [Test] procedure Move_CopyFresh_Gone() begin Move('CopyFresh', true, 3); end;
    [Test] procedure Move_CopyOpen() begin Move('CopyOpen', false, 3); end;
    [Test] procedure Move_CopyOpen_Gone() begin Move('CopyOpen', true, 3); end;
    [Test] procedure Move_RefCopyOpen() begin Move('RefCopyOpen', false, 3); end;
    [Test] procedure Move_RefCopyOpen_Gone() begin Move('RefCopyOpen', true, 3); end;

    // Bound is opened under A. Then: no connection, B as the default, or A registered again.
    local procedure Rows(Cell: Text; Now: Text; Expected: Text)
    var
        Fresh: Record "NBW Row";
        Bound: Record "NBW Row";
        Other: Record "NBW Row";
        Check: Record "NBW Row";
        Ref: RecordRef;
        Id: Guid;
        N: Integer;
        Got: Text;
    begin
        Connect('A');
        AddRow(Bound, 'a1');
        Id := Bound.K;
        AddRow(Bound, 'a2');
        if Other.IsEmpty() then Error('no rows');
        if Check.IsEmpty() then Error('no rows');
        Ref.GetTable(Bound);
        Disconnect('A');
        if Now <> '' then
            Connect(Now);
        case Cell of
            'IsEmpty': Got := Format(Bound.IsEmpty());
            'Count': Got := Format(Bound.Count());
            'FindFirst': begin Bound.FindFirst(); if Bound.Name in ['a1', 'a2'] then Got := 'found'; end;
            'Find': if Bound.Find('-') then Got := 'found';
            'FindLast': begin Bound.FindLast(); if Bound.Name in ['a1', 'a2'] then Got := 'found'; end;
            'FindSetNext': begin if Bound.FindSet() then repeat N += 1; until Bound.Next() = 0; Got := Format(N); end;
            'Get': begin Bound.Get(Id); Got := CopyStr(Bound.Name, 2); end;
            'Insert': begin AddRow(Bound, 'a3'); Got := Format(Check.Count()); end;
            'Delete': begin Bound.Delete(); Got := Format(Check.Count()); end;
            'DeleteAll': begin Bound.DeleteAll(); Got := Format(Check.Count()); end;
            'RefCount': Got := Format(Ref.Count());
            'OtherRecord': Got := Format(Other.Count());
            'FreshCount': Got := Format(Fresh.Count());
            'Modify': begin Bound.Name := 'changed'; Bound.Modify(); Check.Get(Bound.K); Got := Check.Name; end;
            'Rename': begin Bound.Rename(CreateGuid()); Check.Get(Bound.K); Got := Format(Check.Count()); end;
            'Validate': begin Bound.Validate(Name, 'x'); Got := Format(Bound.Count()); end;
            else Error('no cell');
        end;
        if Got <> Expected then
            Error('%1, expected %2', Got, Expected);
        if Now = 'B' then
            if not Fresh.IsEmpty() then
                Error('a row under B');
        if Now <> '' then
            Disconnect(Now);
    end;

    // A SaveValues request page stores the data item's record of the run under A. The run under B reads the rows of B.
    local procedure SavedValues()
    var
        Row: Record "NBW Row";
        RowB: Record "NBW Row";
        First: Report "NBW Saved Rows";
        Second: Report "NBW Saved Rows";
    begin
        Connect('A');
        AddRow(Row, 'a1');
        Commit();
        First.RunModal();
        if First.RowsRead() <> 1 then
            Error('first run: %1, expected 1', First.RowsRead());
        Connect('B');
        AddRow(RowB, 'b1');
        AddRow(RowB, 'b2');
        Commit();
        Second.RunModal();
        if Second.RowsRead() <> 2 then
            Error('second run: %1, expected 2', Second.RowsRead());
        Disconnect('A');
        Disconnect('B');
    end;

    [RequestPageHandler]
    procedure OkRequest(var Request: TestRequestPage "NBW Saved Rows")
    begin
        Request.OK().Invoke();
    end;

    // Bound is opened under A (one row), OpenB under B (two rows), which is the default: what Bound, or a RecordRef of it, counts afterwards.
    local procedure Target(Cell: Text; Expected: Integer)
    var
        Bound: Record "NBW Row";
        OpenB: Record "NBW Row";
        Fresh: Record "NBW Row";
        RefA: RecordRef;
        RefB: RecordRef;
        Held: Variant;
        N: Integer;
    begin
        Connect('A');
        AddRow(Bound, 'a1');
        RefA.GetTable(Bound);
        Held := RefA;
        Connect('B');
        AddRow(OpenB, 'b1');
        AddRow(OpenB, 'b2');
        RefB.GetTable(OpenB);
        Commit();
        case Cell of
            'SetTable': begin RefB.SetTable(Bound); N := Bound.Count(); end;
            'Copy': begin Bound.Copy(OpenB); N := Bound.Count(); end;
            'TransferFields': begin Bound.TransferFields(OpenB); N := Bound.Count(); end;
            'RefCopy': begin RefA.Copy(OpenB); N := RefA.Count(); end;
            'SetTableIntoVariantRef': begin RefB.SetTable(Held); N := RefA.Count(); end;
            'Run': begin if not Codeunit.Run(Codeunit::"NBW Count Run", Bound) then Error('it failed'); Bound.TestField(Name, '1'); N := Bound.Count(); end;
            'RunFails': begin Bound.Name := 'fail'; if Codeunit.Run(Codeunit::"NBW Count Run", Bound) then Error('it ran'); if GetLastErrorText() <> '1' then Error('callee: %1', GetLastErrorText()); N := Bound.Count(); end;
            'NamedAtEnd': N := NamedAtEnd().Count();
            'NamedBareExit': N := NamedBareExit().Count();
            'NamedToFresh': begin Fresh := NamedAtEnd(); N := Fresh.Count(); end;
        end;
        if N <> Expected then
            Error('%1, expected %2', N, Expected);
        Disconnect('A');
        Disconnect('B');
    end;

    local procedure NamedAtEnd() Result: Record "NBW Row"
    var
        Row: Record "NBW Row";
    begin
        Connect('A');
        AddRow(Result, 'a1');
        Connect('B');
        AddRow(Row, 'b1');
        AddRow(Row, 'b2');
    end;

    local procedure NamedBareExit() Result: Record "NBW Row"
    var
        Row: Record "NBW Row";
    begin
        Connect('A');
        AddRow(Result, 'a1');
        Connect('B');
        AddRow(Row, 'b1');
        AddRow(Row, 'b2');
        exit;
    end;

    // One write to the rows of A, then an error that is caught: the write stays.
    local procedure Kept(Write: Text; Failure: Text)
    var
        Bound: Record "NBW Row";
        Other: Record "NBW Row";
        Expected: Integer;
    begin
        Connect('A');
        AddRow(Bound, 'a1');
        Commit();
        Expected := 1;
        case Write of
            'Insert': begin AddRow(Bound, 'a2'); Expected := 2; end;
            'Modify': begin Bound.Name := 'changed'; Bound.Modify(); end;
            'DeleteAll': begin Bound.DeleteAll(); Expected := 0; end;
            else Expected := 2;
        end;
        case Failure of
            'Error': asserterror Error('x');
            'Run': if Codeunit.Run(Codeunit::"NBW Insert Fails") then Error('it ran');
            'Try': if TryInsertFails() then Error('it ran');
            'Get': asserterror Other.Get(CreateGuid());
            'Duplicate': asserterror Bound.Insert();
            'TestField': asserterror Bound.TestField(Name, 'other');
        end;
        if Bound.Count() <> Expected then
            Error('%1 rows, expected %2', Bound.Count(), Expected);
        if Write = 'Modify' then begin
            Bound.Name := '';
            Bound.FindFirst();
            Bound.TestField(Name, 'changed');
        end;
        Disconnect('A');
    end;

    [TryFunction]
    local procedure TryInsertFails()
    var
        Row: Record "NBW Row";
    begin
        AddRow(Row, 'a2');
        Error('x');
    end;

    local procedure Refused(Cell: Text)
    var
        Bound: Record "NBW Row";
    begin
        Connect('A');
        AddRow(Bound, 'a1');
        Disconnect('A');
        if Cell = 'Modify' then
            asserterror Bound.Modify()
        else
            asserterror Bound.Rename(CreateGuid());
        if StrPos(GetLastErrorText(), 'Table connection') <> 1 then
            Error('text: %1', GetLastErrorText());
    end;

    // Bound is opened under A, OpenB under B, which is the default. Then the move, and the Count of the receiver.
    local procedure Move(Cell: Text; Gone: Boolean; Expected: Integer)
    var
        Bound: Record "NBW Row";
        OpenB: Record "NBW Row";
        Fresh: Record "NBW Row";
        Ref: RecordRef;
        Ref2: RecordRef;
        Held: Variant;
        N: Integer;
    begin
        Connect('A');
        AddRow(Bound, 'a1');
        AddRow(Bound, 'a2');
        Connect('B');
        AddRow(OpenB, 'b1');
        AddRow(OpenB, 'b2');
        AddRow(OpenB, 'b3');
        if Gone then
            Disconnect('A');
        case Cell of
            'Variant': begin Held := Bound; Fresh := Held; N := Fresh.Count(); end;
            'GetTable': begin Ref.GetTable(Bound); N := Ref.Count(); end;
            'SetTableFresh': begin Ref.GetTable(Bound); Ref.SetTable(Fresh); N := Fresh.Count(); end;
            'SetTableOpen': begin Ref.GetTable(Bound); Ref.SetTable(OpenB); N := OpenB.Count(); end;
            'Parameter': N := CountOf(Bound);
            'Result': N := Return(Bound).Count();
            'ResultVariable': begin Fresh := Return(Bound); N := Fresh.Count(); end;
            'AssignFresh': begin Fresh := Bound; N := Fresh.Count(); end;
            'AssignOpen': begin OpenB := Bound; N := OpenB.Count(); end;
            'CopyFresh': begin Fresh.Copy(Bound); N := Fresh.Count(); end;
            'CopyOpen': begin OpenB.Copy(Bound); N := OpenB.Count(); end;
            'TransferFieldsOpen': begin OpenB.TransferFields(Bound); N := OpenB.Count(); end;
            'Duplicate': begin Ref.GetTable(Bound); Ref2 := Ref.Duplicate(); N := Ref2.Count(); end;
            'RefCopyOpen': begin Ref.GetTable(OpenB); Ref.Copy(Bound); N := Ref.Count(); end;
            'Source': begin OpenB := Bound; N := Bound.Count(); end;
            'Clear': begin Clear(Bound); N := Bound.Count(); end;
            'ResetInit': begin Bound.Reset(); Bound.Init(); N := Bound.Count(); end;
            'AssignFromOther': begin Bound := OpenB; N := Bound.Count(); end;
            else Error('no cell');
        end;
        if N <> Expected then
            Error('%1, expected %2', N, Expected);
        Disconnect('A');
        Disconnect('B');
    end;

    local procedure CountOf(Row: Record "NBW Row"): Integer begin exit(Row.Count()); end;
    local procedure Return(var Row: Record "NBW Row"): Record "NBW Row" begin exit(Row); end;

    local procedure AddRow(var Row: Record "NBW Row"; Name: Text[30])
    begin
        Clear(Row.K);
        Row.Name := Name;
        Row.Insert();
    end;

    local procedure Connect(Name: Text)
    begin
        Disconnect(Name);
        RegisterTableConnection(TableConnectionType::CRM, Name, '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, Name);
    end;

    local procedure Disconnect(Name: Text)
    begin
        if HasTableConnection(TableConnectionType::CRM, Name) then
            UnregisterTableConnection(TableConnectionType::CRM, Name);
    end;
}

codeunit 50912 "NBW Insert Fails"
{
    trigger OnRun()
    var
        Row: Record "NBW Row";
    begin
        Row.Name := 'a2';
        Row.Insert();
        Error('x');
    end;
}

codeunit 50913 "NBW Count Run"
{
    TableNo = "NBW Row";

    trigger OnRun()
    begin
        if Rec.Name = 'fail' then
            Error(Format(Rec.Count()));
        Rec.Name := Format(Rec.Count());
    end;
}

report 50914 "NBW Saved Rows"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Item; "NBW Row")
        {
            RequestFilterFields = Name;
        }
    }
    requestpage { SaveValues = true; }

    trigger OnInitReport()
    begin
        // Opens the record before the request page takes over the stored one.
        if Item.Count() < 0 then;
    end;

    trigger OnPreReport()
    begin
        Found := Item.Count();
    end;

    procedure RowsRead(): Integer
    begin
        exit(Found);
    end;

    var
        Found: Integer;
}
