// Review round 1 of al-runner PR 10732: the shapes the review named next to the pinned one. Each test asserts what BC gives
// (corpus PR 2161, pages/parts/PartEditableMatrix.al, the same on BC 27.5, 28.5 and 29.0) or what head refuses.

// The pinned layout with other expressions beside the pinned `Editable = LinesFlag` (OnAfterGetRecord from Rec.Flag).
page 50723 "NPX Head Card Mix"
{
    PageType = Card;
    SourceTable = "NPX Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(EdNot; "NPX Lines") { SubPageLink = Head = field("No."); Editable = not LinesFlag; }
            part(EdRec; "NPX Lines") { SubPageLink = Head = field("No."); Editable = Rec.Flag; }
            part(LitEn; "NPX Lines") { SubPageLink = Head = field("No."); Editable = false; Enabled = LinesFlag; }
        }
    }
    trigger OnAfterGetRecord() begin LinesFlag := Rec.Flag; end;
    var LinesFlag: Boolean;
}

// The pinned layout with the variable set by an action.
page 50724 "NPX Head Card Act"
{
    PageType = Card;
    SourceTable = "NPX Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Lines; "NPX Lines") { SubPageLink = Head = field("No."); Editable = LinesFlag; }
        }
    }
    actions { area(Processing) { action(OpenLines) { trigger OnAction() begin LinesFlag := true; end; } } }
    var LinesFlag: Boolean;
}

// A part page with an action.
page 50725 "NPX Lines Act"
{
    PageType = ListPart;
    SourceTable = "NPX Line";
    layout { area(Content) { repeater(Rows) { field(Quantity; Rec.Quantity) { } } } }
    actions { area(Processing) { action(Mark) { trigger OnAction() begin end; } } }
}

page 50726 "NPX Card Act"
{
    PageType = Card;
    layout { area(Content) { part(Lines; "NPX Lines Act") { Enabled = false; } } }
}

// The pinned layout with a part inside a group that says Editable = false, one inside a group that says Enabled = false, and
// three inside groups that say a literal true beside a literal false (review round 4).
page 50727 "NPX Head Card Group"
{
    PageType = Card;
    SourceTable = "NPX Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            group(Locked)
            {
                Editable = false;
                part(Lines; "NPX Lines") { SubPageLink = Head = field("No."); Editable = LinesFlag; }
            }
            group(Off)
            {
                Enabled = false;
                part(ActLines; "NPX Lines Act") { SubPageLink = Head = field("No."); Editable = LinesFlag; }
            }
            group(Mixed)
            {
                Editable = true;
                Enabled = false;
                part(MixLines; "NPX Lines Act") { SubPageLink = Head = field("No."); Editable = LinesFlag; }
            }
            group(OuterTrue)
            {
                Editable = true;
                group(InnerOff)
                {
                    Enabled = false;
                    part(NestLines; "NPX Lines Act") { SubPageLink = Head = field("No."); Editable = LinesFlag; }
                }
            }
            group(Reverse)
            {
                Editable = false;
                Enabled = true;
                part(RevLines; "NPX Lines Act") { SubPageLink = Head = field("No."); Editable = LinesFlag; }
            }
        }
    }
    trigger OnAfterGetRecord() begin LinesFlag := Rec.Flag; end;
    var LinesFlag: Boolean;
}

// The reporter's Card (no source table) on a page that says Editable = false.
page 50728 "NPX Card Locked"
{
    PageType = Card;
    Editable = false;
    layout { area(Content) { part(Lines; "NPX Lines") { Enabled = Reason <> ''; } } }
    var Reason: Text[100];
}

// An Integer compare and an `and` on the reporter's Card.
page 50729 "NPX Card Int And"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            part(EdInt; "NPX Lines") { Editable = Level > 0; }
            part(EdAnd; "NPX Lines") { Editable = (Level > 0) and (Reason <> ''); }
        }
    }
    var Reason: Text[100]; Level: Integer;
}

// A copy of the pinned host that a page extension adds a part control to (the pinned host itself stays without one).
page 50730 "NPX Head Card Base"
{
    PageType = Card;
    SourceTable = "NPX Head";
    layout { area(Content) { field("No."; Rec."No.") { } } }
}

pageextension 50710 "NPX Head Card Base Ext" extends "NPX Head Card Base"
{
    layout { addlast(Content) { part(ExtLines; "NPX Lines") { ApplicationArea = All; SubPageLink = Head = field("No."); Editable = ExtFlag; } } }
    var ExtFlag: Boolean;
}

codeunit 50717 "NPX Review"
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
        Line."No." := 'L1';
        Line.Head := 'H1';
        Line.Insert();
        Line."No." := 'L2';
        Line.Head := 'H2';
        Line.Insert();
    end;

    // HIGH 1: `not LinesFlag` on the pinned layout (PartEditableMatrix.al CardLnkLP_AfterGetRecord EdNot: Yes on H1).
    [Test]
    procedure PinnedLayout_NotFlag()
    var
        TP: TestPage "NPX Head Card Mix";
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Check(TP.EdNot.Quantity.Editable(), true, 'Editable()');
    end;

    // HIGH 1: `Rec.Flag` on the pinned layout (CardLnkLP_Validate EdRec: No on H1).
    [Test]
    procedure PinnedLayout_RecField()
    var
        TP: TestPage "NPX Head Card Mix";
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Check(TP.EdRec.Quantity.Editable(), false, 'Editable()');
    end;

    // HIGH 1: the literal Editable = false beside an Enabled expression (CardLnkLP_AfterGetRecord EdLitEnVar: No, No on H1).
    [Test]
    procedure PinnedLayout_LiteralBesideEnabled()
    var
        TP: TestPage "NPX Head Card Mix";
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Check(TP.LitEn.Quantity.Editable(), false, 'Editable()');
    end;

    // HIGH 1: the variable set by an action (CardLnkLP_Action EdVar: Yes after OpenAll).
    [Test]
    procedure PinnedLayout_ActionSetter()
    var
        TP: TestPage "NPX Head Card Act";
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H1');
        TP.OpenLines.Invoke();
        Check(TP.Lines.Quantity.Editable(), true, 'Editable()');
    end;

    // HIGH 2: an Integer compare and an `and` (CardNoSrcLP_Validate EdInt, EdAnd: No while false).
    [Test]
    procedure IntegerCompare_False()
    var
        TP: TestPage "NPX Card Int And";
    begin
        Seed();
        TP.OpenEdit();
        Check(TP.EdInt.Quantity.Editable(), false, 'Editable()');
    end;

    [Test]
    procedure And_False()
    var
        TP: TestPage "NPX Card Int And";
    begin
        Seed();
        TP.OpenEdit();
        Check(TP.EdAnd.Quantity.Editable(), false, 'Editable()');
    end;

    // HIGH 4: an action of the part behind Enabled = false (Mark reads Yes in every cell).
    [Test]
    procedure PartAction_EnabledLiteral()
    var
        TP: TestPage "NPX Card Act";
    begin
        Seed();
        TP.OpenEdit();
        Check(TP.Lines.Mark.Enabled(), true, 'Enabled()');
    end;

    // HIGH 5: OpenView, then the Edit action, on the pinned layout (Pinned_OpenViewThenEdit EdVar: No).
    [Test]
    procedure PinnedLayout_ViewThenEdit()
    var
        TP: TestPage "NPX Head Card";
    begin
        Seed();
        TP.OpenView();
        TP.GoToKey('H1');
        TP.Edit().Invoke();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    // HIGH 5: the host on no row (Pinned_HostOnNoRow EdVar: No).
    [Test]
    procedure PinnedLayout_HostOnNoRow()
    var
        Head: Record "NPX Head";
        TP: TestPage "NPX Head Card";
    begin
        Seed();
        Head.DeleteAll();
        TP.OpenEdit();
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;

    // HIGH 5: a part control a page extension adds (Extension_Actions ExtEd: No while ExtFlag is false).
    [Test]
    procedure ExtensionPart_False()
    var
        TP: TestPage "NPX Head Card Base";
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H1');
        Check(TP.ExtLines.Quantity.Editable(), false, 'Editable()');
    end;

    // HIGH 6: a field that says Editable = false itself, under OpenView behind a true expression on a page without a source
    // table (CardNoSrcLP_ViewOnOpen EdVar: "No." No).
    [Test]
    procedure OpenView_True_OwnReadOnlyField()
    var
        TP: TestPage "NPX Card OnOpen";
    begin
        Seed();
        TP.OpenView();
        Check(TP.Lines."No.".Editable(), false, 'Editable()');
    end;

    // OpenView behind a true expression on a host with a source table (CardLnkLP_ViewOnOpen EdVar: No).
    [Test]
    procedure OpenView_True_SourceHost()
    var
        TP: TestPage "NPX Head Card";
    begin
        Seed();
        TP.OpenView();
        TP.GoToKey('H2');
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;
}

// The shapes head refuses, kept apart so no served test runs after a refused one.
codeunit 50718 "NPX Review Refused"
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
        Line."No." := 'L1';
        Line.Head := 'H1';
        Line.Insert();
        Line."No." := 'L2';
        Line.Head := 'H2';
        Line.Insert();
    end;

    // The part inside a group that says Editable = false, behind a true expression: BC reads No (GrpEdOff_Action), head
    // refuses (the runner's own answer leaves the group out, al-runner issue 10734).
    [Test]
    procedure Group_EditableFalse()
    var
        TP: TestPage "NPX Head Card Group";
    begin
        Seed();
        TP.OpenEdit();
        TP.GoToKey('H2');
        Check(TP.Lines.Quantity.Editable(), false, 'Editable()');
    end;
}
