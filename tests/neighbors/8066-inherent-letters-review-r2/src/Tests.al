codeunit 78960 "NR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Insert_LetterOnPageCaller()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op0(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op0(Company: Text)
    var
        P: Page "NR Page Caller";
    begin
        P.Run();
        Error('NR ok');
    end;

    [Test]
    procedure Insert_LetterOnXmlPortCaller()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op1(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op1(Company: Text)
    var
        P: XmlPort "NR Port";
    begin
        P.Run();
        Error('NR ok');
    end;

    [Test]
    procedure CalcSums_LetterAndTableProperty()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op2(Company);
        Error(Steps.Done(Company));
    end;

    [InherentPermissions(PermissionObjectType::TableData, Database::"NR Prop R", 'r')]
    local procedure Op2(Company: Text)
    var
        Row: Record "NR Prop R";
    begin
        Row.CalcSums(Value);
        Error('NR ok');
    end;

    [Test]
    procedure CalcSums_Denied_OtherCompany()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := Steps.OtherCompany();
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op3(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op3(Company: Text)
    var
        Row: Record "NR Row";
    begin
        Row.ChangeCompany(Company);
        Row.CalcSums(Value);
        Error('NR ok');
    end;

    [Test]
    procedure Insert_Denied_OtherCompany()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := Steps.OtherCompany();
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op4(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op4(Company: Text)
    var
        Row: Record "NR Row";
    begin
        Row.ChangeCompany(Company);
        Row.Id := 5;
        Row.Insert();
        Error('NR ok');
    end;

    [Test]
    procedure FieldRefCalcSum_NoRow()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op5(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op5(Company: Text)
    var
        Ref: RecordRef;
        F: FieldRef;
    begin
        Ref.Open(Database::"NR Row");
        F := Ref.Field(1);
        F.SetRange(99);
        F := Ref.Field(2);
        F.CalcSum();
        Error('NR ok');
    end;

    [Test]
    procedure CalcSums_NoRow()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op6(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op6(Company: Text)
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, 99);
        Row.CalcSums(Value);
        Error('NR ok');
    end;

    [Test]
    procedure FindSet_NoRow()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op7(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op7(Company: Text)
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, 99);
        Row.FindSet();
        Error('NR ok');
    end;

    [Test]
    procedure FindLast_NoRow()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op8(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op8(Company: Text)
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, 99);
        Row.FindLast();
        Error('NR ok');
    end;

    [Test]
    procedure Count_NoRow()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op9(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op9(Company: Text)
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, 99);
        if Row.Count() = 0 then;
        Error('NR ok');
    end;

    [Test]
    procedure IsEmpty_NoRow()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op10(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op10(Company: Text)
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, 99);
        if Row.IsEmpty() then;
        Error('NR ok');
    end;

    [Test]
    procedure Next_NoRow()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op11(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op11(Company: Text)
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, 99);
        if Row.Next() = 0 then;
        Error('NR ok');
    end;

    [Test]
    procedure Modify_MissingRow()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op12(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op12(Company: Text)
    var
        Row: Record "NR Row";
    begin
        Row.Id := 99;
        Row.Modify();
        Error('NR ok');
    end;

    [Test]
    procedure Delete_MissingRow()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op13(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op13(Company: Text)
    var
        Row: Record "NR Row";
    begin
        Row.Id := 99;
        Row.Delete();
        Error('NR ok');
    end;

    [Test]
    procedure Rename_MissingRow()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op14(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op14(Company: Text)
    var
        Row: Record "NR Row";
    begin
        Row.Id := 99;
        Row.Rename(6);
        Error('NR ok');
    end;

    [Test]
    procedure Insert_ExistingKey()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op15(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op15(Company: Text)
    var
        Row: Record "NR Row";
    begin
        Row.Id := 1;
        Row.Insert();
        Error('NR ok');
    end;

    [Test]
    procedure ModifyAll_NoRow()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op16(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op16(Company: Text)
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, 99);
        Row.ModifyAll(Value, 7);
        Error('NR ok');
    end;

    [Test]
    procedure DeleteAll_NoRow()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op17(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op17(Company: Text)
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, 99);
        Row.DeleteAll();
        Error('NR ok');
    end;

    [Test]
    procedure Truncate_NoRow()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op18(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op18(Company: Text)
    var
        Row: Record "NR Row";
    begin
        Row.SetRange(Id, 99);
        Row.Truncate();
        Error('NR ok');
    end;

    [Test]
    procedure Truncate_EmptyTable()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op19(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op19(Company: Text)
    var
        Row: Record "NR Empty";
    begin
        Row.Truncate();
        Error('NR ok');
    end;

    [Test]
    procedure Truncate_Denied_InTry()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op20(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op20(Company: Text)
    var
        Row: Record "NR Row";
    begin
        if not Try20() then
            Error('trapped %1', GetLastErrorText());
        Error('NR ok');
    end;

    [TryFunction]
    local procedure Try20()
    var
        Row: Record "NR Row";
    begin
        Row.Truncate();
    end;

    [Test]
    procedure Insert_Denied_InTry()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op21(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op21(Company: Text)
    var
        Row: Record "NR Row";
    begin
        if not Try21() then
            Error('trapped %1', GetLastErrorText());
        Error('NR ok');
    end;

    [TryFunction]
    local procedure Try21()
    var
        Row: Record "NR Row";
    begin
        Row.Id := 5;
        Row.Insert();
    end;

    [Test]
    procedure DeleteAll_NoMatch_Trigger()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op22(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op22(Company: Text)
    var
        Row: Record "NR Trig";
    begin
        Row.SetRange(Id, 99);
        Row.DeleteAll(true);
        Error('NR ok');
    end;

    [Test]
    procedure DeleteAll_NoMatch_Trigger_NotRun()
    var
        Steps: Codeunit "NR Steps";
        Company: Text;
    begin
        Company := '';
        Steps.Seed(Company);
        Steps.Lower();
        asserterror Op23(Company);
        Error(Steps.Done(Company));
    end;

    local procedure Op23(Company: Text)
    var
        Row: Record "NR Trig";
    begin
        Row.SetRange(Id, 99);
        Row.DeleteAll(false);
        Error('NR ok');
    end;

    [Test]
    procedure RefTruncate_NoRowSelected()
    var
        Steps: Codeunit "NR Steps";
    begin
        Steps.Seed('');
        Steps.Lower();
        asserterror RefTruncateNoRow();
        Error(Steps.Done(''));
    end;

    local procedure RefTruncateNoRow()
    var
        Ref: RecordRef;
        F: FieldRef;
    begin
        Ref.Open(Database::"NR Row");
        F := Ref.Field(1);
        F.SetRange(99);
        Ref.Truncate();
        Error('NR ok');
    end;

    [Test]
    procedure Truncate_Denied_UnusedTry()
    var
        Steps: Codeunit "NR Steps";
    begin
        Steps.Seed('');
        Steps.Lower();
        asserterror TryTruncate();
        Error(Steps.Done(''));
    end;

    [Test]
    procedure Truncate_Allowed_UnusedTry()
    var
        Steps: Codeunit "NR Steps";
        Row: Record "NR Row";
    begin
        Steps.Seed('');
        TryTruncate();
        if not Row.IsEmpty() then
            Error('NR rows left');
    end;

    [TryFunction]
    local procedure TryTruncate()
    var
        Row: Record "NR Row";
    begin
        Row.Truncate();
    end;
}
