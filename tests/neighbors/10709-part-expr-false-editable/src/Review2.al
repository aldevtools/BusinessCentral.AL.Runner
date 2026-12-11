// Review round 2 of al-runner PR 10732: the cells next to round 1's. Each test asserts what BC gives (corpus PRs 2161 and
// 2166, pages/parts/PartEditableMatrix.al and PartEditableFlips.al, the same on BC 27.5, 28.5 and 29.0) or, where no probe
// measures the cell, what main gives.

// The reporter's Tests-ERM shape: a Document with a source table, a linked ListPart behind a page variable.
page 50731 "NPX Head Doc"
{
    PageType = Document;
    SourceTable = "NPX Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Lines; "NPX Lines") { SubPageLink = Head = field("No."); Editable = LinesFlag; }
        }
    }
    trigger OnAfterGetRecord() begin LinesFlag := Rec.Flag; end;
    var LinesFlag: Boolean;
}

// The pinned host with a page property the pin's host does not have.
page 50732 "NPX Head Card Modify Off"
{
    PageType = Card;
    SourceTable = "NPX Head";
    ApplicationArea = All;
    UsageCategory = None;
    ModifyAllowed = false;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Lines; "NPX Lines") { SubPageLink = Head = field("No."); Editable = LinesFlag; }
        }
    }
    trigger OnAfterGetRecord() begin LinesFlag := Rec.Flag; end;
    var LinesFlag: Boolean;
}

// The pinned layout on a page that says Editable = true, with a linked CardPart beside.
page 50733 "NPX Head Card Ed True"
{
    PageType = Card;
    SourceTable = "NPX Head";
    Editable = true;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Lines; "NPX Lines") { SubPageLink = Head = field("No."); Editable = LinesFlag; }
            part(CardLines; "NPX Line Card") { SubPageLink = Head = field("No."); Editable = LinesFlag; }
        }
    }
    trigger OnAfterGetRecord() begin LinesFlag := Rec.Flag; end;
    var LinesFlag: Boolean;
}

// The pinned layout with its parts inside a group that says Editable = true.
page 50734 "NPX Head Card Group True"
{
    PageType = Card;
    SourceTable = "NPX Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            group(Open)
            {
                Editable = true;
                part(Lit; "NPX Lines") { SubPageLink = Head = field("No."); Editable = false; }
                part(Lines; "NPX Lines") { SubPageLink = Head = field("No."); Editable = LinesFlag; }
            }
        }
    }
    trigger OnAfterGetRecord() begin LinesFlag := Rec.Flag; end;
    var LinesFlag: Boolean;
}

// A Card with a source table and an unlinked ListPart, the variable set by an action: the Edit action is no flip a probe
// measures there.
page 50735 "NPX Head Card Unlinked"
{
    PageType = Card;
    SourceTable = "NPX Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Lines; "NPX Lines Act") { Editable = LinesFlag; Enabled = LinesFlag; }
        }
    }
    actions { area(Processing) { action(OpenLines) { trigger OnAction() begin LinesFlag := true; end; } } }
    var LinesFlag: Boolean;
}

// A part page that says Editable = false.
page 50736 "NPX Lines Locked"
{
    PageType = ListPart;
    SourceTable = "NPX Line";
    Editable = false;
    layout { area(Content) { repeater(Rows) { field(Quantity; Rec.Quantity) { } } } }
}

// The reporter's Card with that part page, the reason set by an action.
page 50737 "NPX Card Locked Part"
{
    PageType = Card;
    layout { area(Content) { part(Lines; "NPX Lines Locked") { Editable = Reason <> ''; } } }
    actions { area(Processing) { action(SetReason) { trigger OnAction() begin Reason := 'Winter break'; end; } } }
    var Reason: Text[100];
}

codeunit 50738 "NPX Review 2"
{
    Subtype = Test;

    local procedure Check(Got: Boolean; Want: Boolean; What: Text)
    begin
        if Got <> Want then
            Error('%1: got %2, want %3', What, Got, Want);
    end;

    local procedure Seed()
    var
        Line: Record "NPX Line";
        Head: Record "NPX Head";
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Head."No." := 'H2';
        Head.Flag := true;
        Head.Insert();
        Head."No." := 'H3';
        Head.Flag := false;
        Head.Insert();
        Head."No." := 'H4';
        Head.Flag := true;
        Head.Insert();
        Line."No." := 'L1';
        Line.Head := 'H1';
        Line.Insert();
        Line."No." := 'L2';
        Line.Head := 'H2';
        Line.Insert();
    end;

    // Round 1 refused the mode switch there. The View action on the reporter's Card (PartEditableFlips.al
    // CardNoSrcLP_Base_ViewAction EdVar: No). The Edit action does not exist on a page without a source table.
    [Test]
    procedure Sourceless_EditThenView()
    var
        TP: TestPage "NPX Card";
    begin
        Seed();
        TP.OpenEdit();
        TP.View().Invoke();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    // Round 1 refused it. Two flips: the host on no row, then the Edit action (CardLnkLP_Base_HostNoRowEdit EdVar: No).
    [Test]
    procedure PinnedLayout_HostOnNoRowViewThenEdit()
    var
        Head: Record "NPX Head";
        TP: TestPage "NPX Head Card";
    begin
        Seed();
        Head.DeleteAll();
        TP.OpenView();
        TP.Edit().Invoke();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    // Round 1 refused it. A page that says Editable = false (CardNoSrcLP_HostEdOff_Action EnVar: Enabled() No).
    [Test]
    procedure Sourceless_PageNotEditable()
    var
        TP: TestPage "NPX Card Locked";
    begin
        Seed();
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Enabled(), false, 'Enabled()');
    end;

    // HIGH 1: the Tests-ERM shape with an empty lines part, the variable false (DocLnkLP_Base_EmptyPart EdVar: No).
    [Test]
    procedure Document_EmptyPart_False()
    var
        TP: TestPage "NPX Head Doc";
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H3');
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    // HIGH 1: the same with the variable true (DocLnkLP_Base_EmptyPart EdVar after OpenAll).
    [Test]
    procedure Document_EmptyPart_True()
    var
        TP: TestPage "NPX Head Doc";
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H4');
        Check(TP.Lines.Quantity.Editable(), true, 'Editable()');
    end;

    // HIGH 1: the literal Editable = false inside a group that says Editable = true: No, pinned (ReadOnlyPartSetValue).
    [Test]
    procedure GroupTrue_Literal()
    var
        TP: TestPage "NPX Head Card Group True";
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H2');
        Check(TP.Lit.Quantity.Editable(), false, 'Editable()');
    end;

    // HIGH 1: the literal Editable = false on a part on no row: No, pinned (ReadOnlyPartSetValue).
    [Test]
    procedure EmptyPart_Literal()
    var
        Line: Record "NPX Line";
        TP: TestPage "NPX Card Ed Lit";
    begin
        Seed();
        Line.DeleteAll();
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    // A group that says Editable = true leaves the part control's answer (CardLnkLP_GrpEdOn_Action EdVar: No).
    [Test]
    procedure GroupTrue_False()
    var
        TP: TestPage "NPX Head Card Group True";
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    // HIGH 2: a page that says Editable = true is no flip; with the Edit action on a part on no row
    // (CardLnkLP_HostEdOn_EditAction, CardLnkLP_Base_EmptyPartEdit EdVar: No).
    [Test]
    procedure EditableTrue_EmptyPart_ViewThenEdit()
    var
        TP: TestPage "NPX Head Card Ed True";
    begin
        Seed();
        TP.OpenView();
        TP.GoToKey('H3');
        TP.Edit().Invoke();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    // HIGH 4: a host with ModifyAllowed = false is no pinned cell: flagged (the variable false: No).
    [Test]
    procedure PinnedLayout_ModifyAllowedFalse()
    var
        TP: TestPage "NPX Head Card Modify Off";
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    // HIGH 1: the Edit action on a Card with an unlinked ListPart, no probe measures it: as on main, a true expression is no
    // property (assumption part-field-under-true-part-expression).
    [Test]
    procedure Unlinked_ViewThenEdit_True()
    var
        TP: TestPage "NPX Head Card Unlinked";
    begin
        Seed();
        TP.OpenView();
        TP.GoToKey('H1');
        TP.Edit().Invoke();
        TP.OpenLines.Invoke();
        Check(TP.Lines.Quantity.Editable(), true, 'Editable()');
    end;

    // HIGH 1: under OpenView on a page without a source table, a field read-only through its part page: as on main, No.
    [Test]
    procedure OpenView_True_PartPageReadOnly()
    var
        TP: TestPage "NPX Card Locked Part";
    begin
        Seed();
        TP.OpenView();
        TP.SetReason.Invoke();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;
}

// HIGH 3: an action of the part on a flip no probe measures (the Edit action on the unlinked Card), the Enabled expression
// false: as on main, refused. A field of a CardPart that shows no row behind a true expression: BC reads No
// (PartEditableFlips.al CardLnkCP_Base_EmptyPart), the runner's own answer is Yes: refused. Kept apart so no served test
// runs after a refused one.
codeunit 50739 "NPX Review 2 Kept"
{
    Subtype = Test;

    [Test]
    procedure Unlinked_ViewThenEdit_ActionEnabled()
    var
        Head: Record "NPX Head";
        TP: TestPage "NPX Head Card Unlinked";
    begin
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        TP.OpenView();
        TP.GoToKey('H1');
        TP.Edit().Invoke();
        if not TP.Lines.Mark.Enabled() then
            Error('Enabled(): got No, want Yes');
    end;

    [Test]
    procedure Card_EmptyCardPart_True()
    var
        Line: Record "NPX Line";
        Head: Record "NPX Head";
        TP: TestPage "NPX Head Card Ed True";
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        Head."No." := 'H4';
        Head.Flag := true;
        Head.Insert();
        TP.OpenEdit();
        TP.GoToKey('H4');
        if TP.CardLines.Quantity.Editable() then
            Error('Editable(): got Yes, want No');
    end;
}
