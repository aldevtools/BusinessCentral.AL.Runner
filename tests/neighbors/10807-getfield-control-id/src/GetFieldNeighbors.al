// Neighbors of the pinned TestPage.GetField shapes of al-runner issue 10807 (pages/get_field_cells.rs). The _Measured tests have
// the shape of a cell of corpus codeunits "LT GFI Tests" and "LT GFI Owner Tests"; every other test changes one fact a gate reads
// and keeps main's answer. The tests stand in this order: shapes main answers, measured shapes, refused shapes, because a refused
// step flags every test that runs after it. The numbers are the ids the compiler gives the controls (object id and control name).

table 70400 "NB GF Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[50]) { DataClassification = SystemMetadata; }
        field(3; Qty; Integer) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 70401 "NB GF Sheet"
{
    PageType = Worksheet;
    SourceTable = "NB GF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
            action(HiddenAct)
            {
                ApplicationArea = All;
                Visible = false;

                trigger OnAction()
                begin
                end;
            }
            action(PlainAct)
            {
                Caption = 'Plain';

                trigger OnAction()
                begin
                end;
            }
            action(RunAct)
            {
                ApplicationArea = All;
                RunObject = page "NB GF List";
            }
        }
        area(Promoted)
        {
            actionref(ActRef; Act) { }
            actionref(HiddenActRef; HiddenAct) { }
            actionref(PlainActRef; PlainAct) { }
            actionref(RunActRef; RunAct) { }
            actionref(VisibleActRef; Act) { Visible = true; }
            group(Grouped)
            {
                actionref(GroupedActRef; Act) { }
            }
        }
    }
}

pageextension 70402 "NB GF Sheet Ext" extends "NB GF Sheet"
{
    actions
    {
        addlast(Processing)
        {
            action(ExtAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
            action(ExtHiddenAct)
            {
                ApplicationArea = All;
                Visible = false;

                trigger OnAction()
                begin
                end;
            }
        }
        addlast(Promoted)
        {
            actionref(ExtActRef; ExtAct) { }
            actionref(ExtOfBaseRef; Act) { }
        }
    }
}

page 70403 "NB GF List"
{
    PageType = List;
    SourceTable = "NB GF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
        area(Promoted)
        {
            actionref(ActRef; Act) { }
        }
    }
}

page 70404 "NB GF Lines Part"
{
    PageType = ListPart;
    SourceTable = "NB GF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

page 70405 "NB GF Captioned Part"
{
    PageType = ListPart;
    Caption = 'Captioned';
    SourceTable = "NB GF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

page 70406 "NB GF Card Part"
{
    PageType = CardPart;
    SourceTable = "NB GF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Inner)
            {
                field(PartName; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

pageextension 70407 "NB GF Card Part Ext" extends "NB GF Card Part"
{
    layout
    {
        addlast(Inner)
        {
            field(PartExt; Rec.Qty) { ApplicationArea = All; }
            field(PartExtNoArea; Rec.Qty) { }
            field(PartExtHidden; Rec.Qty) { ApplicationArea = All; Visible = false; }
            field(PartExtVariable; PartText) { ApplicationArea = All; }
        }
        addlast(Content)
        {
            field(PartExtNoGroup; Rec.Qty) { ApplicationArea = All; }
        }
    }

    var
        PartText: Text;
}

page 70408 "NB GF Card"
{
    PageType = Card;
    SourceTable = "NB GF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "NB GF Lines Part") { }
            part(LinkedLines; "NB GF Lines Part") { SubPageLink = "No." = field("No."); }
            part(NamedLines; "NB GF Lines Part") { Caption = 'Named'; }
            part(CaptionedLines; "NB GF Captioned Part") { }
            part(Details; "NB GF Card Part") { }
            fixed(FixedPart)
            {
                field(FixedName; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(FactLines; "NB GF Lines Part") { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
        area(Promoted)
        {
            actionref(ActRef; Act) { }
        }
    }
}

pageextension 70415 "NB GF Card Ext" extends "NB GF Card"
{
    layout
    {
        addlast(General)
        {
            field(CardExt; Rec.Qty) { ApplicationArea = All; }
        }
        addlast(Content)
        {
            part(ExtLines; "NB GF Lines Part") { }
        }
    }
}

page 70416 "NB GF Plain Sheet"
{
    PageType = Worksheet;
    SourceTable = "NB GF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
        area(Promoted)
        {
            actionref(ActRef; Act) { }
        }
    }
}

page 70417 "NB GF Plain Card"
{
    PageType = Card;
    SourceTable = "NB GF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Sub; "NB GF Lines Part") { }
        }
    }
}

page 70409 "NB GF Host"
{
    PageType = Card;
    SourceTable = "NB GF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Part; "NB GF Card Part") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
            part(UnlinkedPart; "NB GF Card Part") { ApplicationArea = All; }
            part(ConstPart; "NB GF Card Part") { ApplicationArea = All; SubPageLink = "No." = const('R1'); }
            part(NoAreaPart; "NB GF Card Part") { SubPageLink = "No." = field("No."); }
            part(TwoLinksPart; "NB GF Card Part") { ApplicationArea = All; SubPageLink = "No." = field("No."), Name = field(Name); }
            part(PlainPart; "NB GF Plain Card Part") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
        }
        area(FactBoxes)
        {
            part(FactPart; "NB GF Card Part") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
        }
    }
}

pageextension 70410 "NB GF Host Ext" extends "NB GF Host"
{
    layout
    {
        addlast(General)
        {
            field(HostExt; Rec.Qty) { ApplicationArea = All; }
            field(HostExtNoArea; Rec.Qty) { }
            field(HostExtHidden; Rec.Qty) { ApplicationArea = All; Visible = false; }
            field(HostExtVariable; HostText) { ApplicationArea = All; }
        }
        addlast(Content)
        {
            part(ExtPart; "NB GF Card Part") { ApplicationArea = All; SubPageLink = "No." = field("No."); }
        }
    }

    actions
    {
        addlast(Processing)
        {
            action(HostExtAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    var
        HostText: Text;
}

page 70411 "NB GF Role"
{
    PageType = RoleCenter;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(RoleCenter)
        {
            part(Part; "NB GF Card Part") { ApplicationArea = All; }
        }
    }
}

page 70412 "NB GF Cue Role"
{
    PageType = RoleCenter;
    SourceTable = "NB GF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(CueName; Rec.Name) { }
                field(CueNo; Rec."No.") { }
                field(CueQty; Rec.Qty) { }
                field(CueFixed; FixedText) { }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                field(WideQty; Rec.Qty) { }
                field(WideName; Rec.Name) { }
            }
            group(Outside)
            {
                field(OutsideName; Rec.Name) { }
            }
        }
    }

    var
        FixedText: Text;
}

page 70418 "NB GF Plain Card Part"
{
    PageType = CardPart;
    SourceTable = "NB GF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Inner)
            {
                field(PartName; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

page 70419 "NB GF Ext Part Role"
{
    PageType = RoleCenter;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(RoleCenter)
        {
        }
    }
}

pageextension 70421 "NB GF Ext Part Role Ext" extends "NB GF Ext Part Role"
{
    layout
    {
        addlast(RoleCenter)
        {
            part(Part; "NB GF Card Part") { ApplicationArea = All; }
        }
    }
}

pageextension 70422 "NB GF Base Role Ext" extends "NB GF Base Role"
{
    layout
    {
        addlast(RoleCenter)
        {
            part(Part; "NB GF Card Part") { ApplicationArea = All; }
        }
    }
}

page 70423 "NB GF Extended Role"
{
    PageType = RoleCenter;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(RoleCenter)
        {
            part(Part; "NB GF Card Part") { ApplicationArea = All; }
        }
    }
}

pageextension 70424 "NB GF Extended Role Ext" extends "NB GF Extended Role"
{
    actions
    {
        addlast(Processing)
        {
            action(RoleAct)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }
}

page 70425 "NB GF Row Role"
{
    PageType = RoleCenter;
    SourceTable = "NB GF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(RoleCenter)
        {
            part(Part; "NB GF Card Part") { ApplicationArea = All; }
        }
    }
}

page 70426 "NB GF No Area Role"
{
    PageType = RoleCenter;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(RoleCenter)
        {
            part(Part; "NB GF Card Part") { }
        }
    }
}

pageextension 70427 "NB GF Base Part Ext" extends "NB GF Base Card Part"
{
    layout
    {
        addlast(Inner)
        {
            field(BaseExt; Rec.Qty) { ApplicationArea = All; }
        }
    }
}

page 70428 "NB GF Base Part Role"
{
    PageType = RoleCenter;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(RoleCenter)
        {
            part(Part; "NB GF Base Card Part") { ApplicationArea = All; }
        }
    }
}

pageextension 70429 "NB GF Base Sheet Ext" extends "NB GF Base Sheet"
{
    layout
    {
        addlast(Lines)
        {
            field(Foreign; Rec.Qty) { ApplicationArea = All; }
        }
    }
}

pageextension 70430 "NB GF Base Card Ext" extends "NB GF Base Card"
{
    layout
    {
        addlast(General)
        {
            field(Foreign; Rec.Qty) { ApplicationArea = All; }
        }
    }
}

pageextension 70431 "NB GF Base Own Part Ext" extends "NB GF Base Own Part"
{
    layout
    {
        addlast(Inner)
        {
            field(Foreign; Rec.Qty) { ApplicationArea = All; }
        }
    }
}

page 70413 "NB GF Host List"
{
    PageType = List;
    SourceTable = "NB GF Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Part; "NB GF Card Part") { ApplicationArea = All; }
        }
    }
}

pageextension 70414 "NB GF Host List Ext" extends "NB GF Host List"
{
    layout
    {
        addlast(Lines)
        {
            field(HostExt; Rec.Qty) { ApplicationArea = All; }
        }
    }
}

codeunit 70420 "NB GF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "NB GF Row";
        Shown: Text;

    local procedure Initialize()
    begin
        Row.DeleteAll();
        Row."No." := 'R1';
        Row.Name := 'Alpha';
        Row.Qty := 5;
        Row.Insert();
        Commit();
        Shown := 'not read';
    end;

    local procedure Expect(Expected: Text)
    begin
        if Shown <> Expected then
            Error('expected [%1], read [%2]', Expected, Shown);
    end;

    local procedure ExpectNotFound()
    begin
        if GetLastErrorCode() <> 'TestFieldNotFound' then
            Error('expected TestFieldNotFound, got [%1]', GetLastErrorCode());
    end;

    [Test]
    procedure List_OwnActionRef()
    var
        Pg: TestPage "NB GF List";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.GetField(1111876898).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Card_OwnActionRef()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.GetField(1307583183).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_PartExtField_OnHost()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.GetField(697773783).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure CueRole_TextByName_NoRow()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Row.DeleteAll();
        Pg.OpenView();
        Shown := Pg.CueName.Value();
        Expect('');
    end;

    [Test]
    procedure Sheet_OwnActionRef_Measured()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        Shown := Pg.GetField(453173904).Value();
        Expect('');
    end;

    [Test]
    procedure Sheet_ExtActionRef_Measured()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        Shown := Pg.GetField(1386603562).Value();
        Expect('');
    end;

    [Test]
    procedure Sheet_ExtActionRefByPageId_Measured()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.GetField(758843719).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Sheet_ExtAction_Measured()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.GetField(2042084797).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Card_PartCaption_Measured()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Pg.OpenView();
        Shown := Pg.GetField(888894517).Caption();
        Expect('NB GF Lines Part');
    end;

    [Test]
    procedure Card_PartVisible_Measured()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Pg.OpenView();
        Shown := Format(Pg.GetField(888894517).Visible());
        Expect('Yes');
    end;

    [Test]
    procedure Host_ExtFieldByExtId_Measured()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.Part.GetField(1563914358).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_ExtFieldByHostId_Measured()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.Part.GetField(1915419242).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Role_PartExtFieldByExtId_Measured()
    var
        Pg: TestPage "NB GF Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(697773783).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Role_PartExtFieldByPartId_Measured()
    var
        Pg: TestPage "NB GF Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(993317222).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure CueRole_TextByName_Measured()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.CueName.Value();
        ExpectNotFound();
    end;

    [Test]
    procedure CueRole_TextById_Measured()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(75947561).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure CueRole_WideIntegerByName_Measured()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.WideQty.Value();
        ExpectNotFound();
    end;

    [Test]
    procedure CueRole_WideIntegerById_Measured()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(2144247094).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Sheet_OwnActionRef_OpenView()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenView();
        Shown := Pg.GetField(453173904).Value();
        Expect('');
    end;

    [Test]
    procedure Sheet_ActionRefOfHiddenAction()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        Shown := Pg.GetField(850964606).Value();
        Expect('');
    end;

    [Test]
    procedure Sheet_ActionRefOfActionWithoutArea()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        Shown := Pg.GetField(1369529754).Value();
        Expect('');
    end;

    [Test]
    procedure Sheet_ActionRefOfRunObject()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        Shown := Pg.GetField(688511921).Value();
        Expect('');
    end;

    [Test]
    procedure Sheet_ActionRefWithVisible()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        Shown := Pg.GetField(655946582).Value();
        Expect('');
    end;

    [Test]
    procedure Sheet_ActionRefInGroup()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        Shown := Pg.GetField(2050031098).Value();
        Expect('');
    end;

    [Test]
    procedure Sheet_ExtActionRefOfBaseAction()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        Shown := Pg.GetField(520262352).Value();
        Expect('');
    end;

    [Test]
    procedure Sheet_ExtHiddenAction()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.GetField(202382095).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Sheet_ExtActionByPageId()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.GetField(1518728760).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Sheet_ActionRef_Caption()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        Shown := Pg.GetField(453173904).Caption();
        Expect('Act');
    end;

    [Test]
    procedure Sheet_ActionRef_Visible()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        Shown := Format(Pg.GetField(453173904).Visible());
        Expect('Yes');
    end;

    [Test]
    procedure Sheet_ActionRef_SetValue()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        Pg.GetField(453173904).SetValue('x');
    end;

    [Test]
    procedure Sheet_ActionRef_AssignValue()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        Pg.GetField(453173904).Value := 'x';
    end;

    [Test]
    [HandlerFunctions('SheetHandler')]
    procedure Sheet_OwnActionRef_ModalPageHandler()
    begin
        Initialize();
        Page.RunModal(Page::"NB GF Sheet");
        Expect('');
    end;

    [ModalPageHandler]
    procedure SheetHandler(var Pg: TestPage "NB GF Sheet")
    begin
        Shown := Pg.GetField(453173904).Value();
    end;

    [Test]
    procedure SheetWithoutExtension_OwnActionRef()
    var
        Pg: TestPage "NB GF Plain Sheet";
    begin
        Initialize();
        Pg.OpenEdit();
        Shown := Pg.GetField(1305963854).Value();
        Expect('');
    end;

    [Test]
    procedure CardWithoutExtension_PartCaption()
    var
        Pg: TestPage "NB GF Plain Card";
    begin
        Initialize();
        Pg.OpenView();
        Shown := Pg.GetField(688232868).Caption();
        Expect('NB GF Lines Part');
    end;

    [Test]
    procedure Card_PartCaption_OpenEdit()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Pg.OpenEdit();
        Shown := Pg.GetField(888894517).Caption();
        Expect('NB GF Lines Part');
    end;

    [Test]
    procedure Card_PartVisible_OpenEdit()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Pg.OpenEdit();
        Shown := Format(Pg.GetField(888894517).Visible());
        Expect('Yes');
    end;

    [Test]
    procedure Card_PartEnabled()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Pg.OpenView();
        Shown := Format(Pg.GetField(888894517).Enabled());
        Expect('Yes');
    end;

    [Test]
    procedure Card_LinkedPartCaption()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Pg.OpenView();
        Shown := Pg.GetField(2120459250).Caption();
        Expect('NB GF Lines Part');
    end;

    [Test]
    procedure Card_NamedPartCaption()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Pg.OpenView();
        Shown := Pg.GetField(902667208).Caption();
        Expect('Named');
    end;

    [Test]
    procedure Card_CaptionedPartCaption()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Pg.OpenView();
        Shown := Pg.GetField(713680940).Caption();
        Expect('Captioned');
    end;

    [Test]
    procedure Card_CardPartCaption()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Pg.OpenView();
        Shown := Pg.GetField(730250884).Caption();
        Expect('NB GF Card Part');
    end;

    [Test]
    procedure Card_FactBoxPartCaption()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Pg.OpenView();
        Shown := Pg.GetField(699930963).Caption();
        Expect('NB GF Lines Part');
    end;

    [Test]
    procedure Card_FixedCaption()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Pg.OpenView();
        Shown := Pg.GetField(2012205817).Caption();
        Expect('FixedPart');
    end;

    [Test]
    procedure Card_PartCaption_NoRow()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Row.DeleteAll();
        Pg.OpenView();
        Shown := Pg.GetField(888894517).Caption();
        Expect('NB GF Lines Part');
    end;

    [Test]
    procedure Host_ExtField_OpenView()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.Part.GetField(1563914358).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_ExtFieldWithoutArea()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.Part.GetField(1348503792).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_ExtAction()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.Part.GetField(1235906696).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_ExtFieldHiddenByExtId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.Part.GetField(548662356).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_ExtFieldHiddenByHostId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.Part.GetField(1189964468).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Role_PartExtFieldHiddenByExtId()
    var
        Pg: TestPage "NB GF Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(1231817621).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Role_PartExtFieldHiddenByPartId()
    var
        Pg: TestPage "NB GF Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(395318204).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_ExtFieldVariableByExtId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.Part.GetField(1244849768).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_ExtFieldVariableByHostId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.Part.GetField(911148088).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Role_PartExtFieldVariableByExtId()
    var
        Pg: TestPage "NB GF Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(1859094697).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Role_PartExtFieldVariableByPartId()
    var
        Pg: TestPage "NB GF Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(1866439000).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Role_PartExtFieldOutsideGroup()
    var
        Pg: TestPage "NB GF Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(543371279).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure RoleExtPart_PartExtFieldByExtId()
    var
        Pg: TestPage "NB GF Ext Part Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(697773783).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure RoleExtPart_PartExtFieldByPartId()
    var
        Pg: TestPage "NB GF Ext Part Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(993317222).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure ForeignRoleExtPart_PartExtFieldByExtId()
    var
        Pg: TestPage "NB GF Base Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(697773783).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure ForeignRoleExtPart_PartExtFieldByPartId()
    var
        Pg: TestPage "NB GF Base Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(993317222).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure RoleWithExtension_PartExtFieldByExtId()
    var
        Pg: TestPage "NB GF Extended Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(697773783).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure RoleWithExtension_PartExtFieldByPartId()
    var
        Pg: TestPage "NB GF Extended Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(993317222).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure RoleWithSourceTable_PartExtFieldByExtId()
    var
        Pg: TestPage "NB GF Row Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(697773783).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure RoleWithSourceTable_PartExtFieldByPartId()
    var
        Pg: TestPage "NB GF Row Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(993317222).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure RolePartWithoutArea_PartExtFieldByExtId()
    var
        Pg: TestPage "NB GF No Area Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(697773783).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure RolePartWithoutArea_PartExtFieldByPartId()
    var
        Pg: TestPage "NB GF No Area Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(993317222).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure RoleForeignPart_PartExtFieldByExtId()
    var
        Pg: TestPage "NB GF Base Part Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(760271345).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure RoleForeignPart_PartExtFieldByPartId()
    var
        Pg: TestPage "NB GF Base Part Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(1854544002).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_ExtPart_ExtFieldByExtId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.ExtPart.GetField(1563914358).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_ExtPart_ExtFieldByHostId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.ExtPart.GetField(1915419242).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_UnlinkedPart_ExtFieldByExtId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.UnlinkedPart.GetField(1563914358).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_UnlinkedPart_ExtFieldByHostId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.UnlinkedPart.GetField(1915419242).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_ConstPart_ExtFieldByExtId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.ConstPart.GetField(1563914358).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_ConstPart_ExtFieldByHostId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.ConstPart.GetField(1915419242).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_NoAreaPart_ExtFieldByExtId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.NoAreaPart.GetField(1563914358).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_NoAreaPart_ExtFieldByHostId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.NoAreaPart.GetField(1915419242).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_PlainPart_ExtFieldByExtId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.PlainPart.GetField(1563914358).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_PlainPart_ExtFieldByHostId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.PlainPart.GetField(1915419242).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_TwoLinksPart_ExtFieldByExtId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.TwoLinksPart.GetField(1563914358).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_TwoLinksPart_ExtFieldByHostId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.TwoLinksPart.GetField(1915419242).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_FactPart_ExtFieldByExtId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.FactPart.GetField(1563914358).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Host_FactPart_ExtFieldByHostId()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.FactPart.GetField(1915419242).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Card_ExtPartCaptionByExtId()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(269617242).Caption();
        ExpectNotFound();
    end;

    [Test]
    procedure Card_ExtPartCaptionByCardId()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(985088414).Caption();
        ExpectNotFound();
    end;

    [Test]
    procedure Card_ExtPartVisibleByExtId()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Format(Pg.GetField(269617242).Visible());
        ExpectNotFound();
    end;

    [Test]
    procedure Card_ExtPartVisibleByCardId()
    var
        Pg: TestPage "NB GF Card";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Format(Pg.GetField(985088414).Visible());
        ExpectNotFound();
    end;

    [Test]
    procedure ForeignExtension_OwnActionRef()
    var
        Reads: Codeunit "NB GF Base Reads";
    begin
        Initialize();
        Shown := Reads.OwnActionRef();
        Expect('');
    end;

    [Test]
    procedure ForeignExtension_PartCaption()
    var
        Reads: Codeunit "NB GF Base Reads";
    begin
        Initialize();
        Shown := Reads.PartCaption();
        Expect('NB GF Base Lines Part');
    end;

    [Test]
    procedure ForeignExtension_PartVisible()
    var
        Reads: Codeunit "NB GF Base Reads";
    begin
        Initialize();
        Shown := Reads.PartVisible();
        Expect('Yes');
    end;

    [Test]
    procedure ForeignExtension_HostExtFieldByExtId()
    var
        Reads: Codeunit "NB GF Base Reads";
    begin
        Initialize();
        asserterror Shown := Reads.HostExtFieldByExtId();
        ExpectNotFound();
    end;

    [Test]
    procedure ForeignExtension_HostExtFieldByHostId()
    var
        Reads: Codeunit "NB GF Base Reads";
    begin
        Initialize();
        asserterror Shown := Reads.HostExtFieldByHostId();
        ExpectNotFound();
    end;

    [Test]
    procedure Sheet_OwnActionRef_NoRow()
    var
        Pg: TestPage "NB GF Sheet";
    begin
        Initialize();
        Row.DeleteAll();
        Pg.OpenEdit();
        Shown := Pg.GetField(453173904).Value();
        Expect('');
    end;

    [Test]
    procedure Host_ExtField_NoRow()
    var
        Pg: TestPage "NB GF Host";
    begin
        Initialize();
        Row.DeleteAll();
        Pg.OpenEdit();
        asserterror Shown := Pg.Part.GetField(1563914358).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure HostList_ExtField()
    var
        Pg: TestPage "NB GF Host List";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.Part.GetField(1830610574).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Role_PartExtField_OpenEdit()
    var
        Pg: TestPage "NB GF Role";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.GetField(697773783).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Role_PartExtFieldWithoutArea()
    var
        Pg: TestPage "NB GF Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(1062753073).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure Role_PartOwnField()
    var
        Pg: TestPage "NB GF Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(2124067976).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure CueRole_CodeByName()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.CueNo.Value();
        ExpectNotFound();
    end;

    [Test]
    procedure CueRole_CodeById()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(1357351385).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure CueRole_IntegerById()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(1944105906).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure CueRole_WideTextById()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(1382734259).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure CueRole_VariableByName()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.CueFixed.Value();
        ExpectNotFound();
    end;

    [Test]
    procedure CueRole_VariableById()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(2113034600).Value();
        ExpectNotFound();
    end;

    [Test]
    procedure CueRole_OutsideCuegroupById()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Pg.OpenView();
        Shown := Pg.GetField(152380711).Value();
        Expect('Alpha');
    end;

    [Test]
    procedure CueRole_TextByName_OpenEdit()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Pg.OpenEdit();
        asserterror Shown := Pg.CueName.Value();
        ExpectNotFound();
    end;

    [Test]
    procedure CueRole_TextById_Caption()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(75947561).Caption();
        ExpectNotFound();
    end;

    [Test]
    procedure CueRole_TextById_ValueThrownAway()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Pg.OpenView();
        Pg.GetField(75947561).Value();
    end;

    [Test]
    procedure CueRole_TextById_AssignValue()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Pg.OpenView();
        Pg.GetField(75947561).Value := 'x';
    end;

    [Test]
    procedure CueRole_TextById_NoRow()
    var
        Pg: TestPage "NB GF Cue Role";
    begin
        Initialize();
        Row.DeleteAll();
        Pg.OpenView();
        asserterror Shown := Pg.GetField(75947561).Value();
        ExpectNotFound();
    end;
}
