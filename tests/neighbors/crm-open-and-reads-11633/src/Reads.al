codeunit 50926 "NCO Open Tests"
{
    Subtype = Test;

    var
        Lib: Codeunit "NCO Lib";
        Global: RecordRef;

    // The text of an ordinary table's error uses its caption.
    [Test] procedure Plain_CurrentKeyIndex_ErrorNamesTheCaption()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NCO Plain");
        asserterror Ref.CurrentKeyIndex(9);
        if StrPos(GetLastErrorText(), 'A Plain Caption') = 0 then
            Error('other text: %1', GetLastErrorText());
    end;

    [Test] procedure Open_SecondKey_Order()
    var
        Ref: RecordRef;
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row");
        Ref.CurrentKeyIndex(2);
        Lib.Same(Walk(Ref), 'three two one ');
    end;

    [Test] procedure Open_SetView_Order()
    var
        Ref: RecordRef;
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row");
        Ref.SetView('sorting(Amount) order(descending) where(Amount=filter(>10))');
        Lib.Same(Walk(Ref), 'one two ');
    end;

    [Test] procedure Open_KeyCount_TwoDeclared()
    var
        Ref: RecordRef;
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row");
        Lib.Same(Format(Ref.KeyCount()), '2');
    end;

    [Test] procedure Open_KeyIndexThree_Raises()
    var
        Ref: RecordRef;
        KeyR: KeyRef;
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row");
        asserterror KeyR := Ref.KeyIndex(3);
        if GetLastErrorText() = '' then
            Error('no text');
    end;

    [Test] procedure Open_Global_KeptAcrossCalls()
    begin
        Lib.Seed();
        Global.Open(Database::"NCO Row");
        Lib.Disconnect('A');
        Lib.Same(Walk(Global), 'one two three ');
        Global.Close();
    end;

    [Test] procedure Open_Array()
    var
        Refs: array[2] of RecordRef;
    begin
        Lib.Seed();
        Refs[2].Open(Database::"NCO Row");
        Lib.Same(Walk(Refs[2]), 'one two three ');
    end;

    [Test] procedure Open_InRun()
    begin
        Lib.Seed();
        Commit();
        if Codeunit.Run(Codeunit::"NCO Open In Run") then;
        Lib.Same(GetLastErrorText(), 'three');
    end;

    [Test] procedure Open_TwoRefs_SameRows()
    var
        A: RecordRef;
        B: RecordRef;
    begin
        Lib.Seed();
        A.Open(Database::"NCO Row");
        B.Open(Database::"NCO Row");
        A.FindFirst();
        A.Delete();
        Lib.Same(Format(B.Count()), '2');
    end;

    [Test] procedure Open_FieldRefCalcField()
    var
        Ref: RecordRef;
        Entries: FieldRef;
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row");
        Ref.FindFirst();
        Entries := Ref.Field(4);
        Entries.CalcField();
        Lib.Same(Format(Entries.Value()), '2');
    end;

    [Test] procedure Find_WordInVariable()
    var
        Row: Record "NCO Row";
        Word: Text;
    begin
        Lib.Seed();
        Word := '+';
        Row.Find(Word);
        Lib.Same(Row.Name, 'three');
    end;

    [Test] procedure Find_Plus_SecondKey()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.SetCurrentKey(Amount);
        Row.Find('+');
        Lib.Same(Row.Name, 'one');
    end;

    [Test] procedure Find_Greater_Descending()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.Get(Lib.IdOf(2));
        Row.Ascending(false);
        Row.Find('>');
        Lib.Same(Row.Name, 'one');
    end;

    [Test] procedure Find_Less_Filtered_None()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.SetRange(Amount, 20);
        Row.FindFirst();
        Lib.Same(Format(Row.Find('<')), Format(false));
    end;

    [Test] procedure Find_Missing_Statement_Raises()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.SetRange(Name, 'none');
        asserterror Row.Find('+');
        if GetLastErrorCode() <> 'DB:NothingInsideFilter' then
            Error('other code: %1', GetLastErrorCode());
    end;

    [Test] procedure Find_ThenNext()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.Find('-');
        Row.Next(2);
        Lib.Same(Row.Name, 'three');
    end;

    [Test] procedure CalcFields_FlowFilter()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.Get(Lib.IdOf(1));
        Row.SetRange("Entry Filter", 2);
        Row.CalcFields(Entries);
        Lib.Same(Format(Row.Entries), '1');
    end;

    [Test] procedure SetAutoCalcFields_Loop()
    var
        Row: Record "NCO Row";
        Got: Text;
    begin
        Lib.Seed();
        Row.SetAutoCalcFields(Entries);
        Row.Find('-');
        repeat
            Got += Format(Row.Entries);
        until Row.Next() = 0;
        Lib.Same(Got, '210');
    end;

    [Test] procedure SetAutoCalcFields_NoConnection_Loop()
    var
        Row: Record "NCO Row";
        Got: Text;
    begin
        Lib.Seed();
        Row.SetAutoCalcFields(Entries);
        Row.Find('-');
        Lib.Disconnect('A');
        repeat
            Got += Format(Row.Entries);
        until Row.Next() = 0;
        Lib.Same(Got, '210');
    end;

    [Test] procedure SetLoadFields_ThenModify()
    var
        Row: Record "NCO Row";
        Check: Record "NCO Row";
    begin
        Lib.Seed();
        Row.SetLoadFields(Name);
        Row.FindLast();
        Row.Name := 'new';
        Row.Modify();
        Check.Get(Lib.IdOf(3));
        Lib.Same(StrSubstNo('%1 %2', Check.Name, Check.Amount), 'new 10');
    end;

    [Test] procedure SetLoadFields_Assigned_KeepsAmount()
    var
        Row: Record "NCO Row";
        Other: Record "NCO Row";
    begin
        Lib.Seed();
        Row.SetLoadFields(Name);
        Row.FindFirst();
        Other := Row;
        Lib.Same(Format(Other.Amount), '30');
    end;

    [Test] procedure ChangeCompany_Own_Count()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.ChangeCompany(CompanyName());
        Lib.Same(Format(Row.Count()), '3');
    end;

    [Test] procedure Open_InsertThenRecordReads()
    var
        Ref: RecordRef;
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row");
        Ref.Field(1).Value := Lib.IdOf(4);
        Ref.Field(2).Validate('four');
        Ref.Insert();
        Row.Get(Lib.IdOf(4));
        Lib.Same(StrSubstNo('%1 %2', Row.Name, Row.Amount), 'four 100');
    end;

    [Test] procedure Open_GetBySystemId()
    var
        Ref: RecordRef;
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row");
        if Ref.GetBySystemId(CreateGuid()) then;
    end;

    [Test] procedure Open_GetBySystemId_Own()
    var
        Row: Record "NCO Row";
        Ref: RecordRef;
    begin
        Lib.Seed();
        Row.FindLast();
        Ref.Open(Database::"NCO Row");
        Lib.Same(Format(Ref.GetBySystemId(Row.SystemId)) + Format(IsNullGuid(Row.SystemId)), 'YesYes');
    end;

    [Test] procedure Open_SystemIdField()
    var
        Ref: RecordRef;
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row");
        Ref.FindFirst();
        Lib.Same(Format(Ref.Field(Ref.SystemIdNo()).Value()), '{00000000-0000-0000-0000-000000000000}');
    end;

    [Test] procedure Insert_KeptEmpty_Twice()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.K := Lib.IdOf(5);
        Row.Insert(false, true);
        Row.K := Lib.IdOf(6);
        Row.Insert(false, true);
        Lib.Same(Format(Row.Count()) + Format(IsNullGuid(Row.SystemId)), '5Yes');
    end;

    [Test] procedure Insert_KeptEmpty_Twice_Ref()
    var
        Ref: RecordRef;
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row");
        Ref.Field(1).Value := Lib.IdOf(5);
        Ref.Insert(false, true);
        Ref.Field(1).Value := Lib.IdOf(6);
        Lib.Same(Format(Ref.Insert(false, true)) + Format(Ref.Count()), 'Yes5');
    end;

    [Test] procedure Insert_KeptSame_Twice()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.SystemId := Lib.IdOf(9);
        Row.K := Lib.IdOf(5);
        Row.Insert(false, true);
        Row.K := Lib.IdOf(6);
        Lib.Same(Format(Row.Insert(false, true)) + Format(Row.Count()), 'Yes5');
    end;

    [Test] procedure SetLoadFields_Temporary_Result()
    var
        Temp: Record "NCO Row" temporary;
    begin
        Lib.Same(Format(Temp.SetLoadFields(Name)), 'No');
    end;

    [Test] procedure SystemId_Filter_Null()
    var
        Row: Record "NCO Row";
        Empty: Guid;
    begin
        Lib.Seed();
        Row.SetRange(SystemId, Empty);
        Lib.Same(Format(Row.Count()), '3');
    end;

    [Test] procedure SystemId_Filter_GivenNotKept()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.K := Lib.IdOf(7);
        Row.SystemId := Lib.IdOf(9);
        Row.Insert();
        Row.SetRange(SystemId, Lib.IdOf(9));
        Lib.Same(Format(Row.Count()), '1');
    end;

    [Test] procedure SystemId_IntoTemporary()
    var
        Row: Record "NCO Row";
        Temp: Record "NCO Row" temporary;
    begin
        Lib.Seed();
        Row.FindFirst();
        Temp := Row;
        Temp.Insert();
        Clear(Temp);
        Temp.FindFirst();
        Lib.Same(Format(IsNullGuid(Temp.SystemId)), 'Yes');
    end;

    [Test] procedure SystemId_ThroughVariant()
    var
        Row: Record "NCO Row";
        Other: Record "NCO Row";
        Any: Variant;
    begin
        Lib.Seed();
        Row.FindFirst();
        Any := Row;
        Other := Any;
        Lib.Same(Format(IsNullGuid(Other.SystemId)), 'Yes');
    end;

    [Test] procedure SystemId_ByValue()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.FindFirst();
        Lib.Same(Format(HasNoId(Row)), 'Yes');
    end;

    [Test] procedure SystemId_AfterRollback()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Commit();
        Row.FindFirst();
        asserterror Error('x');
        Lib.Same(Format(IsNullGuid(Row.SystemId)), 'Yes');
    end;

    [Test] procedure SystemId_FieldRef_Filter()
    var
        Ref: RecordRef;
        Id: FieldRef;
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row");
        Id := Ref.Field(Ref.SystemIdNo());
        Id.SetFilter('<>%1', Lib.IdOf(0));
        Lib.Same(Format(Ref.IsEmpty()), 'Yes');
    end;

    [Test] procedure SystemId_ManyFields()
    var
        Wide: Record "NCO Wide";
    begin
        Lib.Seed();
        Wide.K := Lib.IdOf(1);
        Wide.Insert();
        Wide.FindFirst();
        Lib.Same(Format(IsNullGuid(Wide.SystemId)), 'Yes');
    end;

    [Test] procedure LockTable_Count()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.LockTable();
        Lib.Same(Format(Row.Count()), '3');
    end;

    [Test] procedure CountApprox_Filtered()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.SetFilter(Amount, '>10');
        Lib.Same(Format(Row.CountApprox()), '2');
    end;

    local procedure HasNoId(Row: Record "NCO Row"): Boolean
    begin
        exit(IsNullGuid(Row.SystemId));
    end;

    local procedure Walk(var Ref: RecordRef) Got: Text
    begin
        if Ref.FindSet() then
            repeat
                Got += Format(Ref.Field(2).Value()) + ' ';
            until Ref.Next() = 0;
    end;
}
