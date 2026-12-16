// Raise sites and boundaries of Error(<global Text variable>), read with GetLastErrorText(true) (corpus PR 2326; every value below
// was measured on a local BC 27.5, 28.5 and 29.0 standalone app, 2026-12-16).
// Measured as the hint: a table field's OnValidate through Validate, a page procedure, a page's OnAfterGetRecord through
// TestPage.OpenView, a test codeunit's direct asserterror, a library raise, a table OnRename trigger through Rename, an OnDelete trigger through DeleteAll and a library raise in an xmlport's OnPreXmlPort through Xmlport.Export. Measured as something else (main keeps its refusal):
// a page action's OnAction through TestPage.Invoke and a page field's OnValidate through SetValue ('Message not shown because the
// NavBaseException constructor was used without privacy classification', codes TestWrapped:Dialog and TestValidation), and a page's
// OnNewRecord through OpenNew (code Dialog:TargetInvocation). Not reachable by a probe (stay refused): an Install or Upgrade
// codeunit, and a TestRunner's OnAfterTestRun (a test cannot run a TestRunner).

table 78471 "NB Site Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[50])
        {
            trigger OnValidate()
            begin
                FieldMsg := 'Table field message';
                Error(FieldMsg);
            end;
        }
    }
    keys { key(PK; Id) { Clustered = true; } }

    var
        FieldMsg: Text;

    trigger OnDelete()
    begin
        FieldMsg := 'Table delete message';
        Error(FieldMsg);
    end;

    trigger OnRename()
    begin
        FieldMsg := 'Table rename message';
        Error(FieldMsg);
    end;
}

xmlport 78478 "NB Site Xmlport"
{
    Direction = Export;
    schema { textelement(Root) { } }

    trigger OnPreXmlPort()
    var
        Lib: Codeunit "NB Lib";
    begin
        Lib.RaiseAssign();
    end;
}

table 78472 "NB Site Plain"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[50]) { } field(3; Data; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

page 78473 "NB Site Card"
{
    PageType = Card;
    SourceTable = "NB Site Plain";

    layout
    {
        area(Content)
        {
            field(Name; Rec.Name)
            {
                trigger OnValidate()
                begin
                    PageMsg := 'Page field message';
                    Error(PageMsg);
                end;
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Boom)
            {
                trigger OnAction()
                begin
                    PageMsg := 'Page action message';
                    Error(PageMsg);
                end;
            }
        }
    }

    var
        PageMsg: Text;

    procedure RaiseInPageProc()
    begin
        PageMsg := 'Page procedure message';
        Error(PageMsg);
    end;
}

page 78474 "NB Site Card Rec"
{
    PageType = Card;
    SourceTable = "NB Site Plain";

    layout { area(Content) { field(Name; Rec.Name) { } } }

    var
        PageMsg: Text;

    trigger OnAfterGetRecord()
    begin
        PageMsg := 'After get record message';
        Error(PageMsg);
    end;
}

page 78475 "NB Site Card New"
{
    PageType = Card;
    SourceTable = "NB Site Plain";

    layout { area(Content) { field(Name; Rec.Name) { } } }

    var
        PageMsg: Text;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        PageMsg := 'New record message';
        Error(PageMsg);
    end;
}

codeunit 78476 "NB Site Install"
{
    Subtype = Install;

    var
        InstallMsg: Text;

    procedure RaiseInInstallProc()
    begin
        InstallMsg := 'Install message';
        Error(InstallMsg);
    end;
}

codeunit 78477 "NB Global Text Sites"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Hint: Label 'Use ERROR with a text constant to improve telemetry details';
        NotShown: Label 'Message not shown because the NavBaseException constructor was used without privacy classification';
        SourceMsg: Text;

    local procedure Check(Expected: Text; ExpectedFalse: Text; ExpectedCode: Text)
    begin
        if GetLastErrorText(true) <> Expected then
            Error('true form: %1', GetLastErrorText(true));
        if GetLastErrorText(false) <> ExpectedFalse then
            Error('false form: %1', GetLastErrorText(false));
        if GetLastErrorCode() <> ExpectedCode then
            Error('code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure PageAction_Invoke()
    var
        Card: TestPage "NB Site Card";
        Row: Record "NB Site Plain";
    begin
        Row.Id := 1;
        Row.Insert();
        ClearLastError();
        Card.OpenView();
        asserterror Card.Boom.Invoke();
        Check(NotShown, 'Page action message', 'TestWrapped:Dialog');
    end;

    [Test]
    procedure PageFieldValidate_SetValue()
    var
        Card: TestPage "NB Site Card";
        Row: Record "NB Site Plain";
    begin
        Row.Id := 1;
        Row.Insert();
        ClearLastError();
        Card.OpenEdit();
        asserterror Card.Name.SetValue('x');
        Check(NotShown, 'Validation error for Field: Name,  Message = ''Page field message (Select Refresh to discard errors)''', 'TestValidation');
    end;

    [Test]
    procedure TableFieldValidate()
    var
        Row: Record "NB Site Row";
    begin
        ClearLastError();
        asserterror Row.Validate(Name, 'x');
        Check(Hint, 'Table field message', 'Dialog');
    end;

    [Test]
    procedure PageProcedure()
    var
        Card: Page "NB Site Card";
    begin
        ClearLastError();
        asserterror Card.RaiseInPageProc();
        Check(Hint, 'Page procedure message', 'Dialog');
    end;

    [Test]
    procedure PageOnAfterGetRecord_OpenView()
    var
        Card: TestPage "NB Site Card Rec";
        Row: Record "NB Site Plain";
    begin
        Row.Id := 1;
        Row.Insert();
        ClearLastError();
        asserterror Card.OpenView();
        Check(Hint, 'After get record message', 'Dialog');
    end;

    [Test]
    procedure PageOnNewRecord_OpenNew()
    var
        Card: TestPage "NB Site Card New";
    begin
        ClearLastError();
        asserterror Card.OpenNew();
        Check(Hint, 'New record message', 'Dialog:TargetInvocation');
    end;

    [Test]
    procedure TestCodeunitDirectAsserterror()
    begin
        ClearLastError();
        SourceMsg := 'Test direct message';
        asserterror Error(SourceMsg);
        Check(Hint, 'Test direct message', 'Dialog');
    end;

    [Test]
    procedure InstallCodeunitProcedure()
    var
        Install: Codeunit "NB Site Install";
    begin
        ClearLastError();
        asserterror Install.RaiseInInstallProc();
        Check(Hint, 'Install message', 'Dialog');
    end;

    [TryFunction]
    local procedure TryStrSubstNoSource()
    begin
        SourceMsg := StrSubstNo('Built %1', 5);
        Error(SourceMsg);
    end;

    [Test]
    procedure PinnedShape_StrSubstNoSource()
    begin
        ClearLastError();
        if TryStrSubstNoSource() then
            Error('not raised');
        Check(Hint, 'Built 5', 'Dialog');
    end;

    [Test]
    procedure TableOnRename()
    var
        Row: Record "NB Site Row";
    begin
        Row.Id := 1;
        Row.Insert();
        ClearLastError();
        asserterror Row.Rename(2);
        Check(Hint, 'Table rename message', 'Dialog');
    end;

    [Test]
    procedure TableDeleteAll()
    var
        Row: Record "NB Site Row";
    begin
        Row.Id := 1;
        Row.Insert();
        ClearLastError();
        asserterror Row.DeleteAll(true);
        Check(Hint, 'Table delete message', 'Dialog');
    end;

    [Test]
    procedure XmlportExportLibraryRaise()
    var
        Holder: Record "NB Site Plain" temporary;
        OutS: OutStream;
    begin
        Holder.Data.CreateOutStream(OutS);
        ClearLastError();
        asserterror Xmlport.Export(Xmlport::"NB Site Xmlport", OutS);
        Check(Hint, 'Assigned message', 'Dialog');
    end;
}
