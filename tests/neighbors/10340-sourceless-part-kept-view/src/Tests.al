// Each shape that reaches the part's CurrPage.Update has its own codeunit: on main the Update panicked, and a panic stops the
// tests after it in its codeunit. The controls that never panicked share the last codeunit.
codeunit 79910 "NSP Action Update"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The reporter's shape: a host action calls the part's procedure, which runs CurrPage.Update(false). Served under
    // assumption sourceless-part-own-update.
    [Test]
    procedure ListHost_Action_UpdateFalse()
    var
        Check: Codeunit "NSP Check";
        RowList: TestPage "NSP Row List";
    begin
        Check.SeedRows();
        RowList.OpenView();
        RowList.First();
        RowList.ShowMessage.Invoke();
        Check.Expect(RowList.MessagePart.MessageText.Value(), 'Hello from R1');
        RowList.Close();
    end;
}

codeunit 79911 "NSP Action Update Saved"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The part's Update(true): measured, served.
    [Test]
    procedure ListHost_Action_UpdateTrue()
    var
        Check: Codeunit "NSP Check";
        RowList: TestPage "NSP Row List";
    begin
        Check.SeedRows();
        RowList.OpenView();
        RowList.First();
        RowList.ShowMessageSaved.Invoke();
        Check.Expect(RowList.MessagePart.MessageText.Value(), 'Hello from R1');
        RowList.Close();
    end;
}

codeunit 79912 "NSP Validate Update"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The other route that asks a part to keep its view, a host control's OnValidate (over a page variable): measured.
    [Test]
    procedure ListHost_FieldValidate_UpdateFalse()
    var
        Check: Codeunit "NSP Check";
        RowList: TestPage "NSP Row List";
    begin
        Check.SeedRows();
        RowList.OpenEdit();
        RowList.First();
        RowList.Note.SetValue('Typed');
        Check.Expect(RowList.MessagePart.MessageText.Value(), 'Typed');
        RowList.Close();
    end;
}

codeunit 79913 "NSP Move After Update"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A Card host that declares OnAfterGetCurrRecord, then a host move: measured, served; the part keeps its text.
    [Test]
    procedure CardHostWithCurrRec_Action_ThenNext()
    var
        Check: Codeunit "NSP Check";
        RowCard: TestPage "NSP Row Card";
    begin
        Check.SeedRows();
        RowCard.OpenView();
        RowCard.First();
        RowCard.ShowMessage.Invoke();
        RowCard.Next();
        Check.Expect(RowCard."No.".Value(), 'R2');
        Check.Expect(RowCard.MessagePart.MessageText.Value(), 'Hello from R1');
        RowCard.Close();
    end;
}

codeunit 79917 "NSP Trapped Variable Run"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The host run by a Page variable's Run() and trapped: a route the probe does not measure, refused.
    [Test]
    procedure TrappedVariableRun_Action_UpdateFalse()
    var
        Check: Codeunit "NSP Check";
        RowListPage: Page "NSP Row List";
        RowList: TestPage "NSP Row List";
    begin
        Check.SeedRows();
        RowList.Trap();
        RowListPage.Run();
        RowList.First();
        RowList.ShowMessage.Invoke();
        Check.Expect(RowList.MessagePart.MessageText.Value(), 'Hello from R1');
        RowList.Close();
    end;
}

codeunit 79914 "NSP Controls"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // No Update in the part: never asked to keep a view, the same on main and head.
    [Test]
    procedure ListHost_Action_NoUpdate()
    var
        Check: Codeunit "NSP Check";
        RowList: TestPage "NSP Row List";
    begin
        Check.SeedRows();
        RowList.OpenView();
        RowList.First();
        RowList.ShowMessageQuiet.Invoke();
        Check.Expect(RowList.MessagePart.MessageText.Value(), 'Hello from R1');
        RowList.Close();
    end;

    // A part with a source table on a host with OnAfterGetCurrRecord: the guard lets it keep its view, as on main.
    [Test]
    procedure CardHostWithCurrRec_SourcedPartUpdate_ThenNext()
    var
        Check: Codeunit "NSP Check";
        RowCard: TestPage "NSP Row Card";
    begin
        Check.SeedRows();
        RowCard.OpenView();
        RowCard.First();
        RowCard.RefreshSourced.Invoke();
        RowCard.Next();
        Check.Expect(RowCard.Sourced.First(), true);
        Check.Expect(RowCard.Sourced."No.".Value(), 'R2');
        RowCard.Close();
    end;
}

codeunit 79915 "NSP Check"
{
    procedure SeedRows()
    var
        Row: Record "NSP Row";
    begin
        Row.DeleteAll();
        Row."No." := 'R1';
        Row.Message := 'Hello from R1';
        Row.Insert();
        Row."No." := 'R2';
        Row.Message := 'Hello from R2';
        Row.Insert();
    end;

    procedure Expect(Actual: Variant; Expected: Variant)
    begin
        if Format(Actual) <> Format(Expected) then
            Error('Expected %1, found %2.', Expected, Actual);
    end;
}
