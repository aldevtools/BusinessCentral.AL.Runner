// Shapes that nothing measures: refused before and after.
codeunit 50927 "NCO Refused Tests"
{
    Subtype = Test;

    var
        Lib: Codeunit "NCO Lib";

    [Test] procedure Find_OtherWord()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        if Row.Find('<>') then;
    end;

    [Test] procedure CalcFields_FlowFieldOverCrm()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.FindFirst();
        Row.CalcFields("Same Kind");
    end;

    [Test] procedure CalcFields_OrdinaryFlowFieldOverCrm()
    var
        Side: Record "NCO Side";
    begin
        Lib.Seed();
        Side.FindFirst();
        Side.CalcFields("Crm Rows");
    end;

    [Test] procedure SetAutoCalcFields_NormalField_Used()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        if Row.SetAutoCalcFields(Name) then;
    end;

    [Test] procedure ReadIsolation_Set()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.ReadIsolation := IsolationLevel::ReadCommitted;
    end;

    [Test] procedure ChangeCompany_Missing()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        if Row.ChangeCompany('No Such Company') then;
    end;

    [Test] procedure Open_MissingCompany()
    var
        Ref: RecordRef;
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row", false, 'No Such Company');
    end;

    [Test] procedure Open_InsertTrue_OwnTrigger()
    var
        Ref: RecordRef;
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row");
        Ref.Field(1).Value := Lib.IdOf(4);
        Ref.Field(2).Validate('four');
        Ref.Insert(true);
        Row.Get(Lib.IdOf(4));
        Lib.Same(StrSubstNo('%1 %2', Row.Name, Row.Amount), 'four 1100');
    end;

    [Test] procedure CalcFields_FlowFilterField()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.FindFirst();
        Row.CalcFields("Entry Filter");
    end;

    [Test] procedure SetAutoCalcFields_FlowFilterField()
    var
        Ref: RecordRef;
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row");
        Ref.SetAutoCalcFields(5);
    end;

    [Test] procedure LockTable_Argument()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.LockTable(true);
    end;

    [Test] procedure SystemId_ClearedByTrigger_Kept()
    var
        Row: Record "NCO Cleared";
        Empty: Guid;
    begin
        Lib.Connect('A');
        Row.K := Lib.IdOf(1);
        Row.SystemId := Lib.IdOf(9);
        Row.Insert(true, true);
        Row.SetRange(SystemId, Empty);
        Lib.Same(Format(Row.Count()), '1');
    end;

    [Test] procedure SystemId_ClearedByTrigger_Given()
    var
        Row: Record "NCO Cleared";
        Empty: Guid;
    begin
        Lib.Connect('A');
        Row.K := Lib.IdOf(1);
        Row.SystemId := Lib.IdOf(9);
        Row.Insert(true);
        Row.SetRange(SystemId, Empty);
        Lib.Same(Format(Row.Count()), '1');
    end;

    [Test] procedure ChangeCompany_RefGetBySystemId()
    var
        Row: Record "NCO Row";
        Ref: RecordRef;
    begin
        Lib.Seed();
        Row.ChangeCompany(OtherCompany());
        Ref.GetTable(Row);
        if Ref.GetBySystemId(Lib.IdOf(9)) then;
    end;

    [Test] procedure ChangeCompany_RefCalcField()
    var
        Row: Record "NCO Row";
        Ref: RecordRef;
    begin
        Lib.Seed();
        Row.ChangeCompany(OtherCompany());
        Ref.GetTable(Row);
        Ref.Field(4).CalcField();
    end;

    [Test] procedure RefCalcField_FlowFilterField()
    var
        Ref: RecordRef;
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row");
        Ref.FindFirst();
        Ref.Field(5).CalcField();
    end;

    [Test] procedure RefCalcField_FlowFieldOverCrm()
    var
        Ref: RecordRef;
    begin
        Lib.Seed();
        Ref.Open(Database::"NCO Row");
        Ref.FindFirst();
        Ref.Field(7).CalcField();
    end;

    [Test] procedure Rename_WithLink()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.FindFirst();
        Row.AddLink('https://example.com');
        Row.Rename(Lib.IdOf(8));
    end;

    [Test] procedure ChangeCompany_AddLink()
    var
        Row: Record "NCO Row";
    begin
        Lib.Seed();
        Row.FindFirst();
        Row.ChangeCompany(OtherCompany());
        Row.AddLink('https://example.com');
    end;

    [Test] procedure ChangeCompany_RefHasLinks()
    var
        Row: Record "NCO Row";
        Ref: RecordRef;
    begin
        Lib.Seed();
        Row.FindFirst();
        Row.ChangeCompany(OtherCompany());
        Ref.GetTable(Row);
        if Ref.HasLinks() then;
    end;

    [Test] procedure ChangeCompany_CopyLinksFrom()
    var
        Row: Record "NCO Row";
        Other: Record "NCO Row";
    begin
        Lib.Seed();
        Row.FindFirst();
        Row.AddLink('https://example.com');
        Row.ChangeCompany(OtherCompany());
        Other.FindLast();
        Other.CopyLinks(Row);
    end;

    [Test] procedure InTrigger_CalcFieldsBlob()
    var
        Row: Record "NCO Trigger Reads";
    begin
        Modify(Row, Row.Kind::Blob);
    end;

    [Test] procedure InTrigger_RefCalcFieldBlob()
    var
        Row: Record "NCO Trigger Reads";
    begin
        Modify(Row, Row.Kind::BlobRef);
    end;

    [Test] procedure InTrigger_RefCalcSum()
    var
        Row: Record "NCO Trigger Reads";
    begin
        Modify(Row, Row.Kind::Sum);
    end;

    [Test] procedure InTrigger_RefGetBySystemId()
    var
        Row: Record "NCO Trigger Reads";
    begin
        Modify(Row, Row.Kind::Id);
    end;

    local procedure Modify(var Row: Record "NCO Trigger Reads"; Kind: Option)
    begin
        Lib.Connect('A');
        Row.K := Lib.IdOf(1);
        Row.Insert();
        Row.Kind := Kind;
        Row.Modify(true);
    end;

    local procedure OtherCompany(): Text[30]
    var
        Company: Record Company;
    begin
        Company.Name := 'NCO Other';
        if Company.Insert() then;
        exit(Company.Name);
    end;
}
