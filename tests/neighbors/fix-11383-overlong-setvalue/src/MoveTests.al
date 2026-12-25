// Host moves while a part holds an entry too long for its field, and a ConfirmationDialog opened by the code of a page
// handler ("LT OVN Move Tests", "LT OVN Handler Dlg Tests"). "List_FiltNone" leaves the host's "No." out: the head keeps
// main's blank line there, BC reads ''.

codeunit 78631 "NB OVM Move Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seed()
    var
        H: Record "NB OVM Head";
        L: Record "NB OVM Line";
        N: Integer;
    begin
        H.DeleteAll();
        L.DeleteAll();
        for N := 1 to 3 do begin
            H."No." := 'H' + Format(N);
            H.Insert();
            L.Doc := H."No.";
            L.LineNo := 1;
            L.T := 'a' + Format(N);
            L.Insert();
        end;
        Commit();
    end;

    [Test]
    procedure Card_ToRec1()
    var
        P: TestPage "NB OVM Card";
        H: Record "NB OVM Head";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        H.Get('H1'); P.GoToRecord(H);
        Is('', GetLastErrorText(), 'error after the move');
        Is('H1', P."No.".Value(), 'host row');
        Is('abcd', P.Lines.T.Value(), 'part value');
        asserterror P.Close();
        Has('The length of the string is 4');
    end;

    [Test]
    procedure Card_ToKey2()
    var
        P: TestPage "NB OVM Card";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.GoToKey('H2');
        Is('The length of the string is 4, but it must be less than or equal to 2 characters. Value: abcd', GetLastErrorText(), 'error after the move');
        Is('H2', P."No.".Value(), 'host row');
        Is('abcd', P.Lines.T.Value(), 'part value');
        P.Close();
    end;

    [Test]
    procedure Card_FiltAway()
    var
        P: TestPage "NB OVM Card";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.Filter.SetFilter("No.", 'H3');
        Is('The length of the string is 4, but it must be less than or equal to 2 characters. Value: abcd', GetLastErrorText(), 'error after the move');
        Is('H3', P."No.".Value(), 'host row');
        Is('abcd', P.Lines.T.Value(), 'part value');
        P.Close();
    end;

    [Test]
    procedure Card_FiltKeep()
    var
        P: TestPage "NB OVM Card";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.Filter.SetFilter("No.", 'H1|H2');
        Is('', GetLastErrorText(), 'error after the move');
        Is('H1', P."No.".Value(), 'host row');
        Is('abcd', P.Lines.T.Value(), 'part value');
        asserterror P.Close();
        Has('The length of the string is 4');
    end;

    [Test]
    procedure Card_FiltNone()
    var
        P: TestPage "NB OVM Card";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.Filter.SetFilter("No.", 'ZZ');
        Is('The length of the string is 4, but it must be less than or equal to 2 characters. Value: abcd', GetLastErrorText(), 'error after the move');
        Is('', P."No.".Value(), 'host row');
        Is('abcd', P.Lines.T.Value(), 'part value');
        P.Close();
    end;

    [Test]
    procedure Card_Next()
    var
        P: TestPage "NB OVM Card";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.Next();
        Is('The length of the string is 4, but it must be less than or equal to 2 characters. Value: abcd', GetLastErrorText(), 'error after the move');
        Is('H2', P."No.".Value(), 'host row');
        Is('abcd', P.Lines.T.Value(), 'part value');
        P.Close();
    end;

    [Test]
    procedure List_ToRec1()
    var
        P: TestPage "NB OVM List";
        H: Record "NB OVM Head";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        H.Get('H1'); P.GoToRecord(H);
        Is('', GetLastErrorText(), 'error after the move');
        Is('H1', P."No.".Value(), 'host row');
        Is('abcd', P.Lines.T.Value(), 'part value');
        asserterror P.Close();
        Has('The length of the string is 4');
    end;

    [Test]
    procedure List_ToKey2()
    var
        P: TestPage "NB OVM List";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.GoToKey('H2');
        Is('The length of the string is 4, but it must be less than or equal to 2 characters. Value: abcd', GetLastErrorText(), 'error after the move');
        Is('H2', P."No.".Value(), 'host row');
        Is('abcd', P.Lines.T.Value(), 'part value');
        P.Close();
    end;

    [Test]
    procedure List_FiltAway()
    var
        P: TestPage "NB OVM List";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.Filter.SetFilter("No.", 'H3');
        Is('The length of the string is 4, but it must be less than or equal to 2 characters. Value: abcd', GetLastErrorText(), 'error after the move');
        Is('H3', P."No.".Value(), 'host row');
        Is('abcd', P.Lines.T.Value(), 'part value');
        P.Close();
    end;

    [Test]
    procedure List_FiltKeep()
    var
        P: TestPage "NB OVM List";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.Filter.SetFilter("No.", 'H1|H2');
        Is('', GetLastErrorText(), 'error after the move');
        Is('H1', P."No.".Value(), 'host row');
        Is('abcd', P.Lines.T.Value(), 'part value');
        asserterror P.Close();
        Has('The length of the string is 4');
    end;

    [Test]
    procedure List_FiltNone()
    var
        P: TestPage "NB OVM List";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.Filter.SetFilter("No.", 'ZZ');
        Is('The length of the string is 4, but it must be less than or equal to 2 characters. Value: abcd', GetLastErrorText(), 'error after the move');
        Is('abcd', P.Lines.T.Value(), 'part value');
        P.Close();
    end;

    [Test]
    procedure List_Next()
    var
        P: TestPage "NB OVM List";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('H1');
        P.Lines.T.SetValue('abcd');
        ClearLastError();
        P.Next();
        Is('The length of the string is 4, but it must be less than or equal to 2 characters. Value: abcd', GetLastErrorText(), 'error after the move');
        Is('H2', P."No.".Value(), 'host row');
        Is('abcd', P.Lines.T.Value(), 'part value');
        P.Close();
    end;

    local procedure Is(Expected: Text; Got: Text; What: Text)
    begin
        if Got <> Expected then
            Error('%1: <%2> expected <%3>', What, Got, Expected);
    end;

    local procedure Has(Part: Text)
    begin
        if StrPos(GetLastErrorText(), Part) = 0 then
            Error('error: <%1> expected part <%2>', GetLastErrorText(), Part);
    end;
}

codeunit 78632 "NB OVM Handler Dlg Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Kind: Integer;

    local procedure Seed()
    var
        R: Record "NB OVM Row";
    begin
        R.DeleteAll();
        R."No." := 'B1';
        R.Insert();
        R."No." := 'B2';
        R.Insert();
        Commit();
    end;

    local procedure Rows(): Integer
    var
        R: Record "NB OVM Row";
    begin
        exit(R.Count());
    end;

    local procedure Run(RunKind: Integer)
    var
        Outer: Page "NB OVM Outer";
    begin
        Seed();
        Kind := RunKind;
        Outer.RunModal();
    end;

    [ModalPageHandler]
    procedure OuterHandler(var Outer: TestPage "NB OVM Outer")
    var
        D: TestPage "NB OVM Dlg";
    begin
        D.OpenNew();
        if Kind in [1, 3] then
            D."No.".SetValue('N1');
        if Kind in [1, 2] then
            D.T.SetValue('ab')
        else
            D.T.SetValue('abcd');
        if Kind <> 4 then
            D.C.SetValue('x');
        Is('2', Format(Rows()), 'rows after the second control');
        if Kind in [1, 2] then begin
            D.Close();
            Is('2', Format(Rows()), 'rows after Close');
        end else begin
            asserterror D.Close();
            Has('The length of the string is 4');
        end;
    end;

    [Test]
    [HandlerFunctions('OuterHandler')]
    procedure Handler_Valid()
    begin
        Run(1);
    end;

    [Test]
    [HandlerFunctions('OuterHandler')]
    procedure Handler_Held()
    begin
        Run(3);
    end;

    local procedure Is(Expected: Text; Got: Text; What: Text)
    begin
        if Got <> Expected then
            Error('%1: <%2> expected <%3>', What, Got, Expected);
    end;

    local procedure Has(Part: Text)
    begin
        if StrPos(GetLastErrorText(), Part) = 0 then
            Error('error: <%1> expected part <%2>', GetLastErrorText(), Part);
    end;
}

table 78632 "NB OVM Head"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 78633 "NB OVM Line"
{
    fields
    {
        field(1; Doc; Code[10]) { }
        field(2; LineNo; Integer) { }
        field(3; T; Text[2]) { }
    }
    keys { key(PK; Doc, LineNo) { Clustered = true; } }
}

table 78634 "NB OVM Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; T; Text[2]) { }
        field(3; C; Code[2]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 78635 "NB OVM Lines"
{
    PageType = ListPart;
    SourceTable = "NB OVM Line";

    layout
    {
        area(Content)
        {
            repeater(G)
            {
                field(LineNo; Rec.LineNo) { ApplicationArea = All; }
                field(T; Rec.T) { ApplicationArea = All; }
            }
        }
    }
}

page 78636 "NB OVM Card"
{
    PageType = Card;
    SourceTable = "NB OVM Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB OVM Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); }
        }
    }
}

page 78637 "NB OVM List"
{
    PageType = List;
    SourceTable = "NB OVM Head";

    layout
    {
        area(Content)
        {
            repeater(G)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "NB OVM Lines") { ApplicationArea = All; SubPageLink = Doc = field("No."); }
        }
    }
}

page 78638 "NB OVM Dlg"
{
    PageType = ConfirmationDialog;
    SourceTable = "NB OVM Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(T; Rec.T) { ApplicationArea = All; }
            field(C; Rec.C) { ApplicationArea = All; }
        }
    }
}

page 78639 "NB OVM Outer"
{
    PageType = Card;

    layout
    {
        area(Content) { }
    }
}
