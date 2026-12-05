// Each shape that reaches the part's CurrPage.Update has its own codeunit: on main the Update panicked, and a panic stops the
// tests after it in its codeunit. The controls that never reached the Update share the last codeunit.
codeunit 79910 "NSP Action Update"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The reporter's shape, the reporter's pages under other names: a host action calls the part's procedure, which runs
    // CurrPage.Update(false). Served under assumption sourceless-part-own-update.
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

codeunit 79911 "NSP OpenEdit Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The reporter's pages opened with OpenEdit: the reporter measured OpenView only. Refused.
    [Test]
    procedure ListHostOpenEdit_Action_UpdateFalse()
    var
        Check: Codeunit "NSP Check";
        RowList: TestPage "NSP Row List";
    begin
        Check.SeedRows();
        RowList.OpenEdit();
        RowList.First();
        RowList.ShowMessage.Invoke();
        Check.Expect(RowList.MessagePart.MessageText.Value(), 'Hello from R1');
        RowList.Close();
    end;
}

codeunit 79912 "NSP Trapped Run Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The reporter's host run by Page.Run and trapped by the test: not measured on the reporter's pages. Refused.
    [Test]
    procedure TrappedListHost_Action_UpdateFalse()
    var
        Check: Codeunit "NSP Check";
        RowList: TestPage "NSP Row List";
    begin
        Check.SeedRows();
        RowList.Trap();
        Page.Run(Page::"NSP Row List");
        RowList.First();
        RowList.ShowMessage.Invoke();
        Check.Expect(RowList.MessagePart.MessageText.Value(), 'Hello from R1');
        RowList.Close();
    end;
}

codeunit 79913 "NSP Card Host Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The reporter's part on a Card host with OnAfterGetCurrRecord and a part with a source table: pages no cell
    // measures. Refused.
    [Test]
    procedure CardHostWithCurrRec_Action_UpdateFalse()
    var
        Check: Codeunit "NSP Check";
        RowCard: TestPage "NSP Row Card";
    begin
        Check.SeedRows();
        RowCard.OpenView();
        RowCard.First();
        RowCard.ShowMessage.Invoke();
        Check.Expect(RowCard.MessagePart.MessageText.Value(), 'Hello from R1');
        RowCard.Close();
    end;
}

codeunit 79914 "NSP Controls"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // A part over no table whose procedure runs no Update: never asked to keep a view, the same on main and head.
    [Test]
    procedure CardHost_QuietPartAction_NoUpdate()
    var
        Check: Codeunit "NSP Check";
        RowCard: TestPage "NSP Row Card";
    begin
        Check.SeedRows();
        RowCard.OpenView();
        RowCard.First();
        RowCard.ShowQuiet.Invoke();
        Check.Expect(RowCard.QuietPart.QuietText.Value(), 'Hello from R1');
        RowCard.Close();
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
