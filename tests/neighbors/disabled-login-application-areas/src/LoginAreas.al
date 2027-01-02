// The application areas the login set, in test codeunits under Disabled isolation (assumption
// `disabled-login-application-areas`). Every expected value but those of the Main_ tests is a measured cell.
page 50100 "DLA Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoneCtl; V) { Caption = 'NoneCtl'; }
            field(SuiteCtl; V) { ApplicationArea = Suite; Caption = 'SuiteCtl'; }
            field(AdvancedCtl; V) { ApplicationArea = Advanced; Caption = 'AdvancedCtl'; }
            field(OwnCtl; V) { ApplicationArea = DLAOwn; Caption = 'OwnCtl'; }
        }
    }

    var
        V: Text;
}

page 50101 "DLA No Area"
{
    PageType = Card;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoneCtl; A) { Caption = 'NoneCtl'; }
            field(AllCtl; B) { ApplicationArea = All; Caption = 'AllCtl'; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(NoneAct) { Caption = 'NoneAct'; }
        }
    }

    trigger OnOpenPage()
    begin
        A := 'a';
        B := 'b';
    end;

    var
        A: Text;
        B: Text;
}

codeunit 50100 "DLA Check"
{
    procedure IsLoginList(Areas: Text; Place: Text)
    begin
        if (StrLen(Areas) < 100) or (StrPos(Areas, '#Basic,#Suite') <> 1) then
            Error('%1: expected the list of the login, but got <%2>', Place, Areas);
    end;

    procedure Same(Expected: Text; Actual: Text; Place: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected <%2>, but got <%3>', Place, Expected, Actual);
    end;
}

codeunit 50101 "DLA Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Check: Codeunit "DLA Check";
        AtOnRun: Text;

    trigger OnRun()
    begin
        AtOnRun := ApplicationArea();
    end;

    [Test]
    procedure A1_OnRunAndFirstTest_LoginList()
    begin
        Check.IsLoginList(AtOnRun, 'OnRun');
        Check.Same(AtOnRun, ApplicationArea(), 'first test');
        ApplicationArea('#Suite');
    end;

    [Test]
    procedure A2_AfterATestThatSet_LoginList()
    begin
        Check.Same(AtOnRun, ApplicationArea(), 'after a test that set #Suite');
        ApplicationArea('');
    end;

    [Test]
    procedure A3_AfterATestThatEmptied_LoginList()
    begin
        Check.Same(AtOnRun, ApplicationArea(), 'after a test that set the empty text');
        asserterror SetAndFail();
    end;

    local procedure SetAndFail()
    begin
        ApplicationArea('#Basic');
        Error('on purpose');
    end;

    [Test]
    procedure A4_Page_ControlOutsideTheList_NotFound()
    var
        Card: TestPage "DLA Card";
    begin
        Card.OpenEdit();
        if Card.NoneCtl.Visible() then;
        if Card.SuiteCtl.Visible() then;
        asserterror if Card.AdvancedCtl.Visible() then;
        Check.Same('TestFieldNotFound', GetLastErrorCode(), 'Advanced');
        asserterror if Card.OwnCtl.Visible() then;
        Check.Same('TestFieldNotFound', GetLastErrorCode(), 'own area');
        Card.Close();
    end;

    [Test]
    procedure A5_Page_AreasEmptied_EveryControlFound()
    var
        Card: TestPage "DLA Card";
    begin
        ApplicationArea('');
        Card.OpenEdit();
        if Card.AdvancedCtl.Visible() then;
        if Card.OwnCtl.Visible() then;
        Card.Close();
    end;

    [Test]
    procedure A6_PageWithoutArea_ControlWithoutArea_NotFound()
    var
        Card: TestPage "DLA No Area";
    begin
        Card.OpenEdit();
        asserterror if Card.NoneCtl.Visible() then;
        Check.Same('TestFieldNotFound', GetLastErrorCode(), 'Visible');
        asserterror Check.Same('', Card.NoneCtl.Value(), 'the value was read');
        Check.Same('TestFieldNotFound', GetLastErrorCode(), 'Value');
        asserterror Card.NoneCtl.SetValue('new');
        Check.Same('TestFieldNotFound', GetLastErrorCode(), 'SetValue');
        asserterror Card.NoneAct.Invoke();
        Check.Same('TestActionNotFound', GetLastErrorCode(), 'Invoke');
        Card.AllCtl.SetValue('new');
        Check.Same('new', Card.AllCtl.Value(), 'control with All');
        Card.Close();
    end;

    [Test]
    procedure A7_SetupRowsDeleted_OldListInThisTest()
    var
        Setup: Record "Application Area Setup";
    begin
        Setup.DeleteAll();
        Commit();
        Check.Same(AtOnRun, ApplicationArea(), 'after the delete');
    end;

    [Test]
    procedure A8_SetupRowsDeleted_OldListInTheNextTest()
    begin
        Check.Same(AtOnRun, ApplicationArea(), 'the test after the delete');
        ApplicationArea('#Suite');
    end;
}

codeunit 50102 "DLA OnRun Sets"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Check: Codeunit "DLA Check";
        AtOnRun: Text;

    trigger OnRun()
    begin
        AtOnRun := ApplicationArea();
        ApplicationArea('#Basic');
    end;

    [Test]
    procedure B1_FirstTest_ValueOfOnRun()
    begin
        Check.IsLoginList(AtOnRun, 'OnRun after a codeunit that set #Suite and deleted the rows');
        Check.Same('#Basic', ApplicationArea(), 'first test');
    end;

    [Test]
    procedure B2_SecondTest_LoginList()
    begin
        Check.Same(AtOnRun, ApplicationArea(), 'second test');
    end;
}

codeunit 50104 "DLA OnRun Empties"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Check: Codeunit "DLA Check";

    trigger OnRun()
    begin
        ApplicationArea('');
    end;

    [Test]
    procedure D1_FirstTest_Empty()
    begin
        Check.Same('', ApplicationArea(), 'first test');
    end;

    [Test]
    procedure D2_SecondTest_LoginList()
    begin
        Check.IsLoginList(ApplicationArea(), 'second test');
    end;
}

codeunit 50103 "DLA Codeunit Isolation"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Check: Codeunit "DLA Check";

    trigger OnRun()
    begin
        ApplicationArea('#Basic');
    end;

    [Test]
    procedure Main_C1_OtherIsolation_Empty()
    begin
        Check.Same('', ApplicationArea(), 'first test');
    end;
}
