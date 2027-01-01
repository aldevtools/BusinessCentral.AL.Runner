// Shapes next to the change that answer as on main, among them ordinary tables.
codeunit 50925 "NCO Same Tests"
{
    Subtype = Test;

    var
        Lib: Codeunit "NCO Lib";

    [Test] procedure Plain_KeyCount()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NCO Plain");
        Lib.Same(Format(Ref.KeyCount()), '2');
    end;

    [Test] procedure Plain_LoadFields()
    var
        Row: Record "NCO Plain";
    begin
        Lib.Same(Format(Row.SetLoadFields(Name)), Format(true));
    end;

    [Test] procedure Plain_FindDash()
    var
        Row: Record "NCO Plain";
    begin
        Row.DeleteAll();
        Lib.Same(Format(Row.Find('-')), Format(false));
    end;

    [Test] procedure Open_NoConnectionEver_Raises()
    var
        Ref: RecordRef;
    begin
        asserterror Ref.Open(Database::"NCO Row");
        if StrPos(GetLastErrorText(), 'must be registered using RegisterTableConnection') = 0 then
            Error('other text: %1', GetLastErrorText());
    end;

    [Test] procedure Open_Temporary_FieldCount()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NCO Row", true);
        Lib.Same(Format(Ref.FieldCount()), '7');
    end;

    [Test] procedure CurrentCompany_FreshNoConnection_Raises()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Lib.Disconnect('A');
        asserterror Lib.Same(Row.CurrentCompany(), '');
        if StrPos(GetLastErrorText(), 'must be registered using RegisterTableConnection') = 0 then
            Error('other text: %1', GetLastErrorText());
    end;

    [Test] procedure GetTable_GetBySystemId()
    var
        Row: Record "NCO Row";
        Ref: RecordRef;
    begin
        Lib.Seed();
        Row.FindFirst();
        Ref.GetTable(Row);
        Lib.Same(Format(Ref.GetBySystemId(CreateGuid())), Format(false));
    end;

    [Test] procedure GetTable_GetBySystemId_Own()
    var
        Row: Record "NCO Row";
        Ref: RecordRef;
    begin
        Lib.Seed();
        Row.FindLast();
        Ref.GetTable(Row);
        Lib.Same(Format(Ref.GetBySystemId(Row.SystemId)) + Format(IsNullGuid(Row.SystemId)), 'YesYes');
    end;

    // Nothing reads the SystemId: a clean pass stays clean.
    [Test] procedure Insert_Read_Modify_Delete_Clean()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.FindFirst();
        Row.Amount := 1;
        Row.Modify();
        Row.Delete();
        Lib.Same(Format(Row.Count()), '2');
    end;
}
