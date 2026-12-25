// An open page still holds the entry when the test method ends ("LT OVN Test End Tests"): a test that passed stays passed, a test
// that failed shows the error of that close. A failing test is refused with two holding pages ("NB OVL Tests"), with a page of a
// helper and with a page of the codeunit, also when an earlier test left that page (Pass_GlobalPage, then Fail_Later).

codeunit 78656 "NB OVT Test End Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        G: TestPage "NB OVO Card";
        G2: TestPage "NB OVO Card";

    local procedure Data()
    var
        H: Record "NB OVO Head";
    begin
        H.DeleteAll();
        H."No." := 'H1';
        H.Note := 'n1';
        H.Insert();
        Commit();
    end;

    local procedure HeldByHelper()
    var
        P: TestPage "NB OVO Card";
    begin
        P.OpenEdit();
        P.Note.SetValue('abcdefghijk');
    end;

    [Test]
    procedure Pass_Card()
    var
        P: TestPage "NB OVO Card";
    begin
        Data();
        P.OpenEdit();
        P.Note.SetValue('abcdefghijk');
    end;

    [Test]
    procedure Pass_List()
    var
        P: TestPage "NB OVO List";
    begin
        Data();
        P.OpenEdit();
        P.Note.SetValue('abcdefghijk');
    end;

    [Test]
    procedure Pass_StandardDialog()
    var
        P: TestPage "NB OVT Std";
    begin
        Data();
        P.OpenEdit();
        P.Note.SetValue('abcdefghijk');
    end;

    [Test]
    procedure Pass_ConfirmationDialog()
    var
        P: TestPage "NB OVT Conf";
    begin
        Data();
        P.OpenEdit();
        P.Note.SetValue('abcdefghijk');
    end;

    [Test]
    procedure Fail_Card()
    var
        P: TestPage "NB OVO Card";
    begin
        Data();
        P.OpenEdit();
        P.Note.SetValue('abcdefghijk');
        Error('own error');
    end;

    [Test]
    procedure Fail_List()
    var
        P: TestPage "NB OVO List";
    begin
        Data();
        P.OpenEdit();
        P.Note.SetValue('abcdefghijk');
        Error('own error');
    end;

    [Test]
    procedure Fail_StandardDialog()
    var
        P: TestPage "NB OVT Std";
    begin
        Data();
        P.OpenEdit();
        P.Note.SetValue('abcdefghijk');
        Error('own error');
    end;

    [Test]
    procedure Fail_ConfirmationDialog()
    var
        P: TestPage "NB OVT Conf";
    begin
        Data();
        P.OpenEdit();
        P.Note.SetValue('abcdefghijk');
        Error('own error');
    end;

    [Test]
    procedure Fail_AssertErrorMetNone()
    var
        P: TestPage "NB OVO Card";
    begin
        Data();
        P.OpenEdit();
        P.Note.SetValue('abcdefghijk');
        asserterror P.Note.SetValue('abcdefghijk');
    end;

    [Test]
    procedure Fail_ClosedBefore()
    var
        P: TestPage "NB OVO Card";
    begin
        Data();
        P.OpenEdit();
        P.Note.SetValue('abcdefghijk');
        asserterror P.Close();
        Error('own error');
    end;

    [Test]
    procedure Fail_HelperPage()
    begin
        Data();
        HeldByHelper();
        Error('own error');
    end;

    [Test]
    procedure Pass_TwoPages()
    var
        P: TestPage "NB OVO Card";
        Q: TestPage "NB OVO List";
    begin
        Data();
        P.OpenEdit();
        P.Note.SetValue('abcdefghijk');
        Q.OpenEdit();
        Q.Note.SetValue('abcdefghijk');
    end;

    [Test]
    procedure Pass_HelperPage()
    begin
        Data();
        HeldByHelper();
    end;

    [Test]
    procedure Fail_GlobalPage()
    begin
        Data();
        G.OpenEdit();
        G.Note.SetValue('abcdefghijk');
        Error('own error');
    end;

    [Test]
    procedure Pass_GlobalPage()
    begin
        Data();
        G2.OpenEdit();
        G2.Note.SetValue('abcdefghijk');
    end;

    [Test]
    procedure Pass_Later()
    begin
        Data();
    end;

    [Test]
    procedure Fail_Later()
    begin
        Data();
        Error('own error');
    end;
}

page 78656 "NB OVT Std"
{
    PageType = StandardDialog;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } } }
}

page 78657 "NB OVT Conf"
{
    PageType = ConfirmationDialog;
    SourceTable = "NB OVO Head";
    ApplicationArea = All;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } field(Note; Rec.Note) { ApplicationArea = All; } } }
}
