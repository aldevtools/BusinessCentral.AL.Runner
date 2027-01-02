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

    // InsertWithSystemId keeps the id in every table: it is read without the assumption.
    [Test] procedure Insert_Kept_Read_Clean()
    var
        Row: Record "NCO Row";
    begin
        InsertKept(Row);
        Lib.Same(Format(Row.SystemId = Lib.IdOf(9)), 'Yes');
    end;

    [Test] procedure Insert_Kept_Get_Clean()
    var
        Row: Record "NCO Row";
        Other: Record "NCO Row";
    begin
        InsertKept(Row);
        Other.Get(Row.K);
        Lib.Same(Format(Other.SystemId = Lib.IdOf(9)), 'Yes');
    end;

    [Test] procedure Insert_Kept_Filter_Clean()
    var
        Row: Record "NCO Row";
        Other: Record "NCO Row";
    begin
        InsertKept(Row);
        Other.SetRange(SystemId, Lib.IdOf(9));
        Lib.Same(Format(Other.Count()), '1');
    end;

    local procedure InsertKept(var Row: Record "NCO Row")
    begin
        Lib.Connect('A');
        Row.K := Lib.IdOf(1);
        Row.SystemId := Lib.IdOf(9);
        Row.Insert(false, true);
    end;

    // A temporary record of any table loads whole rows.
    [Test] procedure Temporary_SetLoadFields_Clean()
    var
        Temp: Record "NCO Row" temporary;
    begin
        AddTemp(Temp);
        Temp.SetLoadFields(Name);
        Temp.Get(Lib.IdOf(1));
        Lib.Same(Temp.Name + Format(Temp.Amount) + Format(Temp.AreFieldsLoaded(Amount)), 'one30Yes');
    end;

    local procedure AddTemp(var Temp: Record "NCO Row" temporary)
    begin
        Temp.K := Lib.IdOf(1);
        Temp.Name := 'one';
        Temp.Amount := 30;
        Temp.Insert();
        Clear(Temp);
    end;

    [Test] procedure Insert_Kept_Filter_AmongOthers_Clean()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.K := Lib.IdOf(7);
        Row.SystemId := Lib.IdOf(9);
        Row.Insert(false, true);
        Row.SetRange(SystemId, Lib.IdOf(9));
        Lib.Same(Format(Row.Count()), '1');
    end;

    // InsertWithSystemId keeps the id in every table, so the answer of main stays a clean pass.
    [Test] procedure GetBySystemId_Bound_Kept()
    var
        Row: Record "NCO Row";
        Ref: RecordRef;
    begin
        InsertKept(Row);
        Ref.GetTable(Row);
        Lib.Same(Format(Ref.GetBySystemId(Lib.IdOf(9))), 'Yes');
    end;

    [Test] procedure Insert_KeptEmpty_Once_Clean()
    var
        Row: Record "NCO Row";
    begin
        Lib.Connect('A');
        Row.K := Lib.IdOf(5);
        Row.Insert(false, true);
        Lib.Same(Format(Row.Count()), '1');
    end;

    [Test] procedure Links_Bound_None_Clean()
    var
        Row: Record "NCO Row";
        Ref: RecordRef;
    begin
        Lib.Seed();
        Row.FindFirst();
        Ref.GetTable(Row);
        Lib.Same(Format(Ref.HasLinks()), 'No');
    end;

    // A table with its links per company, beside the change.
    [Test] procedure Links_Plain_DeleteLink_Clean()
    var
        Plain: Record "NCO Plain";
    begin
        Plain.DeleteAll();
        Plain.K := 1;
        Plain.Insert();
        Plain.DeleteLinks();
        Plain.DeleteLink(Plain.AddLink('https://example.com'));
        Lib.Same(Format(Plain.HasLinks()), 'No');
    end;
}
