// A List opened with OpenEdit, Lookup() on a TableRelation field of its repeater, a handler of the lookup page that only calls
// Close() (corpus PR 2349). The lookup pages "NB9 Look <v>" differ in one fact each: code that runs nothing between the open and
// the close of the handler (actions, views, a card with code, code of the related table, a page extension that adds a field, a
// FlowField, a hidden control with a trigger, OnAfterGetCurrRecord) and code that runs (OnInit, OnOpenPage, OnAfterGetRecord,
// OnQueryClosePage, OnClosePage, a page extension with a trigger) or a control kind the cells did not measure (a part, a
// variable, an action of an extension, a visible field with a trigger). The hosts differ in their page and key. The code that
// must not run is told apart from the rest by the test result (served or not run). A row the gate refuses asserts nothing about the
// host or the field: BC's answer there is not measured, the row keeps main's. Handler_ReadsAfterClose and Handler_ClosesTwice
// fail the same way on main ("The TestPage is not open.").

codeunit 53671 "NB9 Eff"
{
    var
        Kept: Text;

    procedure Ins()
    var
        R: Record "NB9 Rel b";
    begin
        R.Init();
        R."No." := 'X1';
        R.Insert(false);
    end;

    procedure Change()
    var
        R: Record "NB9 Rel b";
    begin
        R.Get('R1');
        R.Name := 'changed';
        R.Modify(false);
    end;

    procedure Del()
    var
        R: Record "NB9 Rel b";
    begin
        R.Get('R1');
        R.Delete(false);
    end;

    procedure HostIns()
    var
        H: Record "NB9 Host";
    begin
        H.Init();
        H."Key A" := 'H1';
        H.Insert(false);
    end;

    procedure DoCommit()
    begin
        Commit();
    end;

    procedure Mid()
    begin
        Ins();
    end;

    procedure Deep()
    begin
        Mid();
    end;

    procedure InsDel()
    var
        R: Record "NB9 Rel b";
    begin
        Ins();
        R.Get('X1');
        R.Delete(false);
    end;

    procedure Read()
    var
        R: Record "NB9 Rel b";
    begin
        R.Get('R1');
    end;

    procedure Store()
    begin
        Kept := 'stored';
    end;

    procedure Temp()
    var
        T: Record "NB9 Rel b" temporary;
    begin
        T.Init();
        T."No." := 'T1';
        T.Insert(false);
    end;

    procedure Fail()
    begin
        Error('callee failed');
    end;

    procedure Say()
    begin
        Message('said');
    end;

    procedure Publish()
    begin
        OnPublish();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPublish()
    begin
    end;

    procedure RunOther()
    begin
        Codeunit.Run(Codeunit::"NB9 Runner");
    end;
}

codeunit 53672 "NB9 Eff Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB9 Eff", 'OnPublish', '', false, false)]
    local procedure ChangeOnPublish()
    var
        R: Record "NB9 Rel b";
    begin
        if R.Get('R1') then begin
            R.Name := 'changed by a subscriber';
            R.Modify(false);
        end;
    end;
}

codeunit 53673 "NB9 Runner"
{
    trigger OnRun()
    var
        R: Record "NB9 Rel b";
    begin
        if R.Get('R1') then begin
            R.Name := 'changed by a run';
            R.Modify(false);
        end;
    end;
}

codeunit 53600 "NB9 Seen"
{
    SingleInstance = true;

    var
        Opened: Boolean;
        Shown: Text;

    procedure Mark(Value: Boolean)
    begin
        Opened := Value;
    end;

    procedure Take() Result: Boolean
    begin
        Result := Opened;
        Opened := false;
    end;

    procedure Touch()
    begin
    end;

    procedure Keep(Value: Text)
    begin
        Shown := Value;
    end;
}

table 53601 "NB9 Child"
{
    fields
    {
        field(1; Parent; Code[20]) { }
        field(2; Id; Integer) { }
    }
    keys
    {
        key(PK; Parent, Id) { Clustered = true; }
    }
}

table 53610 "NB9 Rel b"
{
    LookupPageId = "NB9 Look b";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53611 "NB9 Rel n"
{
    LookupPageId = "NB9 Look n";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53612 "NB9 Rel a"
{
    LookupPageId = "NB9 Look a";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53613 "NB9 Rel t"
{
    LookupPageId = "NB9 Look t";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(3; Blocked; Boolean)
        {
            trigger OnValidate()
            begin
                Never();
            end;

            trigger OnLookup()
            begin
                Never();
            end;
        }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Never();
    end;

    trigger OnModify()
    begin
        Never();
    end;

    trigger OnDelete()
    begin
        Never();
    end;

    trigger OnRename()
    begin
        Never();
    end;

    procedure Never()
    begin
        Error('related table code ran');
    end;
}

table 53614 "NB9 Rel e"
{
    LookupPageId = "NB9 Look e";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53615 "NB9 Rel f"
{
    LookupPageId = "NB9 Look f";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(4; "Child Count"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB9 Child" where(Parent = field("No.")));
        }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53616 "NB9 Rel g"
{
    LookupPageId = "NB9 Look g";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53617 "NB9 Rel o"
{
    LookupPageId = "NB9 Look o";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53618 "NB9 Rel r"
{
    LookupPageId = "NB9 Look r";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53619 "NB9 Rel q"
{
    LookupPageId = "NB9 Look q";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53620 "NB9 Rel c"
{
    LookupPageId = "NB9 Look c";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53621 "NB9 Rel i"
{
    LookupPageId = "NB9 Look i";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53622 "NB9 Rel x"
{
    LookupPageId = "NB9 Look x";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53623 "NB9 Rel u"
{
    LookupPageId = "NB9 Look u";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53624 "NB9 Rel p"
{
    LookupPageId = "NB9 Look p";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53625 "NB9 Rel v"
{
    LookupPageId = "NB9 Look v";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53626 "NB9 Rel m"
{
    LookupPageId = "NB9 Look m";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53627 "NB9 Rel d"
{
    LookupPageId = "NB9 Look d";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 53628 "NB9 Rel w"
{
    LookupPageId = "NB9 Look w";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 53630 "NB9 Look b"
{
    PageType = List;
    SourceTable = "NB9 Rel b";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    CardPageId = "NB9 Card b";

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 53631 "NB9 Look n"
{
    PageType = List;
    SourceTable = "NB9 Rel n";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 53632 "NB9 Look a"
{
    PageType = List;
    SourceTable = "NB9 Rel a";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    CardPageId = "NB9 Card a";

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Navigation)
        {
            action(Open)
            {
                ApplicationArea = All;
                RunObject = page "NB9 Card a";
                RunPageLink = "No." = field("No.");
            }
            action(Reset)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Error('action code ran');
                end;
            }
        }
        area(Promoted)
        {
            group(Process)
            {
                actionref(ResetPromoted; Reset) { }
            }
        }
    }

    views
    {
        view(Named)
        {
            Filters = where("No." = filter(<> ''));
        }
    }
}

page 53633 "NB9 Look t"
{
    PageType = List;
    SourceTable = "NB9 Rel t";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 53634 "NB9 Look e"
{
    PageType = List;
    SourceTable = "NB9 Rel e";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 53635 "NB9 Look f"
{
    PageType = List;
    SourceTable = "NB9 Rel f";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field("Child Count"; Rec."Child Count") { }
                field(Hidden; Rec."No.")
                {
                    Visible = false;

                    trigger OnValidate()
                    begin
                        Error('hidden control code ran');
                    end;
                }
            }
        }
    }
}

page 53636 "NB9 Look g"
{
    PageType = List;
    SourceTable = "NB9 Rel g";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        Seen.Touch();
    end;
}

page 53637 "NB9 Look o"
{
    PageType = List;
    SourceTable = "NB9 Rel o";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Seen.Touch();
    end;

    var
        Seen: Codeunit "NB9 Seen";
}

page 53638 "NB9 Look r"
{
    PageType = List;
    SourceTable = "NB9 Rel r";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Seen.Touch();
    end;

    var
        Seen: Codeunit "NB9 Seen";
}

page 53639 "NB9 Look q"
{
    PageType = List;
    SourceTable = "NB9 Rel q";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Seen.Touch();
        exit(true);
    end;

    var
        Seen: Codeunit "NB9 Seen";
}

page 53640 "NB9 Look c"
{
    PageType = List;
    SourceTable = "NB9 Rel c";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnClosePage()
    begin
        Seen.Touch();
    end;

    var
        Seen: Codeunit "NB9 Seen";
}

page 53641 "NB9 Look i"
{
    PageType = List;
    SourceTable = "NB9 Rel i";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    trigger OnInit()
    begin
        Seen.Touch();
    end;

    var
        Seen: Codeunit "NB9 Seen";
}

page 53642 "NB9 Look x"
{
    PageType = List;
    SourceTable = "NB9 Rel x";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 53643 "NB9 Look u"
{
    PageType = List;
    SourceTable = "NB9 Rel u";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 53644 "NB9 Look p"
{
    PageType = List;
    SourceTable = "NB9 Rel p";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
            part(Sub; "NB9 Part") { }
        }
    }
}

page 53645 "NB9 Look v"
{
    PageType = List;
    SourceTable = "NB9 Rel v";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Calc; Calc) { }
            }
        }
    }

    var
        Calc: Text[30];
}

page 53646 "NB9 Look m"
{
    PageType = List;
    SourceTable = "NB9 Rel m";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Navigation)
        {
            action(Base)
            {
                ApplicationArea = All;
            }
        }
    }
}

page 53647 "NB9 Look d"
{
    PageType = List;
    SourceTable = "NB9 Rel d";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

page 53648 "NB9 Look w"
{
    PageType = List;
    SourceTable = "NB9 Rel w";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field(Shown; Rec.Name)
                {
                    trigger OnValidate()
                    begin
                        Seen.Touch();
                    end;
                }
            }
        }
    }

    var
        Seen: Codeunit "NB9 Seen";
}

page 53660 "NB9 Card a"
{
    PageType = Card;
    SourceTable = "NB9 Rel a";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            field(Name; Rec.Name) { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Check)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Error('card action ran');
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Error('card OnOpenPage ran');
    end;

    trigger OnAfterGetRecord()
    begin
        Error('card OnAfterGetRecord ran');
    end;
}

page 53661 "NB9 Card b"
{
    PageType = Card;
    SourceTable = "NB9 Rel b";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
        }
    }
}

page 53662 "NB9 Part"
{
    PageType = ListPart;
    SourceTable = "NB9 Rel p";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
            }
        }
    }
}

pageextension 53663 "NB9 Look e Ext" extends "NB9 Look e"
{
    layout
    {
        addlast(Group)
        {
            field("Name Ext"; Rec.Name) { ApplicationArea = All; }
        }
    }
}

pageextension 53664 "NB9 Look x Ext" extends "NB9 Look x"
{
    trigger OnOpenPage()
    begin
        Seen.Touch();
    end;

    var
        Seen: Codeunit "NB9 Seen";
}

pageextension 53665 "NB9 Look m Ext" extends "NB9 Look m"
{
    actions
    {
        addlast(Navigation)
        {
            action(Extra)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Error('extension action ran');
                end;
            }
        }
    }
}

tableextension 53666 "NB9 Rel t Ext" extends "NB9 Rel t"
{
    fields
    {
        field(53667; "Ext Mark"; Text[20])
        {
            trigger OnValidate()
            begin
                Error('table extension code ran');
            end;
        }
    }

    trigger OnModify()
    begin
        Error('table extension OnModify ran');
    end;
}

codeunit 53668 "NB9 Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NB9 Rel t", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnModifyRelT(var Rec: Record "NB9 Rel t")
    begin
        Error('subscriber ran');
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB9 Host S", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpenHostS(var Rec: Record "NB9 Host")
    begin
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB9 Look s", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpenLookS(var Rec: Record "NB9 Rel s")
    begin
    end;
}

table 53669 "NB9 Rel s"
{
    LookupPageId = "NB9 Look s";

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 53670 "NB9 Look s"
{
    PageType = List;
    SourceTable = "NB9 Rel s";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
            }
        }
    }
}

table 53680 "NB9 Host"
{
    fields
    {
        field(1; "Key A"; Code[20]) { }
        field(10; "R b"; Code[20]) { TableRelation = "NB9 Rel b"."No."; }
        field(11; "R n"; Code[20]) { TableRelation = "NB9 Rel n"."No."; }
        field(12; "R a"; Code[20]) { TableRelation = "NB9 Rel a"."No."; }
        field(13; "R t"; Code[20]) { TableRelation = "NB9 Rel t"."No."; }
        field(14; "R e"; Code[20]) { TableRelation = "NB9 Rel e"."No."; }
        field(15; "R f"; Code[20]) { TableRelation = "NB9 Rel f"."No."; }
        field(16; "R g"; Code[20]) { TableRelation = "NB9 Rel g"."No."; }
        field(17; "R o"; Code[20]) { TableRelation = "NB9 Rel o"."No."; }
        field(18; "R r"; Code[20]) { TableRelation = "NB9 Rel r"."No."; }
        field(19; "R q"; Code[20]) { TableRelation = "NB9 Rel q"."No."; }
        field(20; "R c"; Code[20]) { TableRelation = "NB9 Rel c"."No."; }
        field(21; "R i"; Code[20]) { TableRelation = "NB9 Rel i"."No."; }
        field(22; "R x"; Code[20]) { TableRelation = "NB9 Rel x"."No."; }
        field(23; "R u"; Code[20]) { TableRelation = "NB9 Rel u"."No."; }
        field(24; "R p"; Code[20]) { TableRelation = "NB9 Rel p"."No."; }
        field(25; "R v"; Code[20]) { TableRelation = "NB9 Rel v"."No."; }
        field(26; "R m"; Code[20]) { TableRelation = "NB9 Rel m"."No."; }
        field(27; "R d"; Code[20]) { TableRelation = "NB9 Rel d"."No."; }
        field(28; "R w"; Code[20]) { TableRelation = "NB9 Rel w"."No."; }
        field(29; "R s"; Code[20]) { TableRelation = "NB9 Rel s"."No."; }
        field(30; "R ctl"; Code[20]) { }
        field(31; Kind; Option) { OptionMembers = B,N; }
        field(32; "R if"; Code[20]) { TableRelation = if (Kind = const(B)) "NB9 Rel b"."No." else "NB9 Rel n"."No."; }
        field(34; "R int"; Integer) { TableRelation = "NB9 Rel int"."No."; }
        field(35; "R c10"; Code[10]) { TableRelation = "NB9 Rel b"."No."; }
        field(36; "R nf"; Code[20]) { TableRelation = "NB9 Rel b"; }
        field(37; Note; Text[50]) { }
        field(38; "R ff"; Code[20]) { FieldClass = FlowFilter; TableRelation = "NB9 Rel b"."No."; }
        field(33; "R wh"; Code[20]) { TableRelation = "NB9 Rel b"."No." where(Name = const('')); }
    }
    keys
    {
        key(PK; "Key A") { Clustered = true; }
    }
}

table 53681 "NB9 HostF"
{
    fields
    {
        field(1; "Key A"; Code[20]) { }
        field(10; "R b"; Code[20]) { TableRelation = "NB9 Rel b"."No."; }
        field(11; "R n"; Code[20]) { TableRelation = "NB9 Rel n"."No."; }
        field(12; "R a"; Code[20]) { TableRelation = "NB9 Rel a"."No."; }
        field(13; "R t"; Code[20]) { TableRelation = "NB9 Rel t"."No."; }
        field(14; "R e"; Code[20]) { TableRelation = "NB9 Rel e"."No."; }
        field(15; "R f"; Code[20]) { TableRelation = "NB9 Rel f"."No."; }
        field(16; "R g"; Code[20]) { TableRelation = "NB9 Rel g"."No."; }
        field(17; "R o"; Code[20]) { TableRelation = "NB9 Rel o"."No."; }
        field(18; "R r"; Code[20]) { TableRelation = "NB9 Rel r"."No."; }
        field(19; "R q"; Code[20]) { TableRelation = "NB9 Rel q"."No."; }
        field(20; "R c"; Code[20]) { TableRelation = "NB9 Rel c"."No."; }
        field(21; "R i"; Code[20]) { TableRelation = "NB9 Rel i"."No."; }
        field(22; "R x"; Code[20]) { TableRelation = "NB9 Rel x"."No."; }
        field(23; "R u"; Code[20]) { TableRelation = "NB9 Rel u"."No."; }
        field(24; "R p"; Code[20]) { TableRelation = "NB9 Rel p"."No."; }
        field(25; "R v"; Code[20]) { TableRelation = "NB9 Rel v"."No."; }
        field(26; "R m"; Code[20]) { TableRelation = "NB9 Rel m"."No."; }
        field(27; "R d"; Code[20]) { TableRelation = "NB9 Rel d"."No."; }
        field(28; "R w"; Code[20]) { TableRelation = "NB9 Rel w"."No."; }
        field(29; "R s"; Code[20]) { TableRelation = "NB9 Rel s"."No."; }
        field(5; Flag; Boolean)
        {
            trigger OnValidate()
            begin
                Helper();
            end;
        }
        field(6; "Rel Name"; Text[50])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("NB9 Rel b".Name where("No." = field("R b")));
        }
    }
    keys
    {
        key(PK; "Key A") { Clustered = true; }
    }

    local procedure Helper()
    begin
        Error('host field code ran');
    end;
}

page 53682 "NB9 Host P"
{
    PageType = List;
    SourceTable = "NB9 Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("Key A"; Rec."Key A") { }
                field("R b"; Rec."R b") { }
                field("R n"; Rec."R n") { }
                field("R a"; Rec."R a") { }
                field("R t"; Rec."R t") { }
                field("R e"; Rec."R e") { }
                field("R f"; Rec."R f") { }
                field("R g"; Rec."R g") { }
                field("R o"; Rec."R o") { }
                field("R r"; Rec."R r") { }
                field("R q"; Rec."R q") { }
                field("R c"; Rec."R c") { }
                field("R i"; Rec."R i") { }
                field("R x"; Rec."R x") { }
                field("R u"; Rec."R u") { }
                field("R p"; Rec."R p") { }
                field("R v"; Rec."R v") { }
                field("R m"; Rec."R m") { }
                field("R d"; Rec."R d") { }
                field("R w"; Rec."R w") { }
                field("R s"; Rec."R s") { }
                field("R ctl"; Rec."R ctl") { TableRelation = "NB9 Rel b"."No."; }
                field("R if"; Rec."R if") { }
                field("R wh"; Rec."R wh") { }
                field(Note; Rec.Note) { }
                field("R ff"; Rec."R ff") { }
                field("R nf"; Rec."R nf") { }
                field("R int"; Rec."R int") { }
                field("R c10"; Rec."R c10") { }
            }
        }
    }
}

page 53683 "NB9 Host R"
{
    PageType = List;
    SourceTable = "NB9 HostF";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("Key A"; Rec."Key A") { }
                field("R b"; Rec."R b") { Visible = ShowRel; }
                field("R n"; Rec."R n") { Visible = ShowRel; }
                field("R a"; Rec."R a") { Visible = ShowRel; }
                field("R t"; Rec."R t") { Visible = ShowRel; }
                field("R e"; Rec."R e") { Visible = ShowRel; }
                field("R f"; Rec."R f") { Visible = ShowRel; }
                field("R g"; Rec."R g") { Visible = ShowRel; }
                field("R o"; Rec."R o") { Visible = ShowRel; }
                field("R r"; Rec."R r") { Visible = ShowRel; }
                field("R q"; Rec."R q") { Visible = ShowRel; }
                field("R c"; Rec."R c") { Visible = ShowRel; }
                field("R i"; Rec."R i") { Visible = ShowRel; }
                field("R x"; Rec."R x") { Visible = ShowRel; }
                field("R u"; Rec."R u") { Visible = ShowRel; }
                field("R p"; Rec."R p") { Visible = ShowRel; }
                field("R v"; Rec."R v") { Visible = ShowRel; }
                field("R m"; Rec."R m") { Visible = ShowRel; }
                field("R d"; Rec."R d") { Visible = ShowRel; }
                field("R w"; Rec."R w") { Visible = ShowRel; }
                field("R s"; Rec."R s") { Visible = ShowRel; }
                field("Rel Name"; Rec."Rel Name") { }
            }
        }
    }

    var
        ShowRel: Boolean;

    trigger OnOpenPage()
    begin
        ShowRel := Rec.GetFilter("Key A") = '';
    end;
}

page 53684 "NB9 Host X"
{
    PageType = List;
    SourceTable = "NB9 Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("Key A"; Rec."Key A") { }
                field("R b"; Rec."R b") { }
                field("R n"; Rec."R n") { }
                field("R a"; Rec."R a") { }
                field("R t"; Rec."R t") { }
                field("R e"; Rec."R e") { }
                field("R f"; Rec."R f") { }
                field("R g"; Rec."R g") { }
                field("R o"; Rec."R o") { }
                field("R r"; Rec."R r") { }
                field("R q"; Rec."R q") { }
                field("R c"; Rec."R c") { }
                field("R i"; Rec."R i") { }
                field("R x"; Rec."R x") { }
                field("R u"; Rec."R u") { }
                field("R p"; Rec."R p") { }
                field("R v"; Rec."R v") { }
                field("R m"; Rec."R m") { }
                field("R d"; Rec."R d") { }
                field("R w"; Rec."R w") { }
                field("R s"; Rec."R s") { }
            }
        }
    }
}

page 53688 "NB9 Host S"
{
    PageType = List;
    SourceTable = "NB9 Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("Key A"; Rec."Key A") { }
                field("R b"; Rec."R b") { }
                field("R n"; Rec."R n") { }
                field("R a"; Rec."R a") { }
                field("R t"; Rec."R t") { }
                field("R e"; Rec."R e") { }
                field("R f"; Rec."R f") { }
                field("R g"; Rec."R g") { }
                field("R o"; Rec."R o") { }
                field("R r"; Rec."R r") { }
                field("R q"; Rec."R q") { }
                field("R c"; Rec."R c") { }
                field("R i"; Rec."R i") { }
                field("R x"; Rec."R x") { }
                field("R u"; Rec."R u") { }
                field("R p"; Rec."R p") { }
                field("R v"; Rec."R v") { }
                field("R m"; Rec."R m") { }
                field("R d"; Rec."R d") { }
                field("R w"; Rec."R w") { }
                field("R s"; Rec."R s") { }
            }
        }
    }
}

pageextension 53685 "NB9 Host X Ext" extends "NB9 Host X"
{
    layout
    {
        addlast(Group)
        {
            field("Key Ext"; Rec."Key A") { ApplicationArea = All; }
        }
    }
}

table 53686 "NB9 HostK"
{
    fields
    {
        field(1; "Key A"; Code[20]) { TableRelation = "NB9 Rel b"."No."; }
        field(2; "Key B"; Code[20]) { TableRelation = "NB9 Rel n"."No."; }
        field(3; Note; Text[50]) { }
    }
    keys
    {
        key(PK; "Key A", "Key B") { Clustered = true; }
    }
}

page 53687 "NB9 Host K"
{
    PageType = List;
    SourceTable = "NB9 HostK";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("Key A"; Rec."Key A") { }
                field("Key B"; Rec."Key B") { }
                field(Note; Rec.Note) { }
            }
        }
    }
}

table 53687 "NB9 Host M"
{
    fields
    {
        field(1; "Key A"; Code[20]) { }
        field(2; "R md"; Code[20]) { }
    }
    keys
    {
        key(PK; "Key A") { Clustered = true; }
    }
}
tableextension 53668 "NB9 Host M Ext" extends "NB9 Host M"
{
    fields
    {
        modify("R md")
        {
            TableRelation = "NB9 Rel b"."No.";
        }
    }
}
page 53689 "NB9 Host M P"
{
    PageType = List;
    SourceTable = "NB9 Host M";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("Key A"; Rec."Key A") { }
                field("R md"; Rec."R md") { }
            }
        }
    }
}

table 53688 "NB9 Rel int"
{
    LookupPageId = "NB9 Look int";

    fields
    {
        field(1; "No."; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    procedure Note()
    begin
    end;
}
page 53690 "NB9 Look int"
{
    PageType = List;
    SourceTable = "NB9 Rel int";
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("No."; Rec."No.") { }
            }
        }
    }
}
page 53691 "NB9 Host Fact"
{
    PageType = CardPart;
    SourceTable = "NB9 Host";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field("Key A"; Rec."Key A") { }
        }
    }
}

page 53692 "NB9 H Trigger"
{
    PageType = List;
    SourceTable = "NB9 Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("R b"; Rec."R b") { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;
}

page 53693 "NB9 H Temp"
{
    PageType = List;
    SourceTable = "NB9 Host";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("R b"; Rec."R b") { }
            }
        }
    }
}

page 53694 "NB9 H Part"
{
    PageType = List;
    SourceTable = "NB9 Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("R b"; Rec."R b") { }
            }
        }
        area(FactBoxes)
        {
            part(Fact; "NB9 Host Fact") { }
        }
    }
}

page 53695 "NB9 H Action"
{
    PageType = List;
    SourceTable = "NB9 Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("R b"; Rec."R b") { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Go)
            {
                trigger OnAction()
                begin
                end;
            }
        }
    }
}

page 53696 "NB9 H Property"
{
    PageType = List;
    SourceTable = "NB9 Host";
    ApplicationArea = All;
    UsageCategory = None;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("R b"; Rec."R b") { }
            }
        }
    }
}

page 53697 "NB9 H NotEditable"
{
    PageType = List;
    SourceTable = "NB9 Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("R b"; Rec."R b") { Editable = false; }
            }
        }
    }
}

page 53698 "NB9 H Outside"
{
    PageType = List;
    SourceTable = "NB9 Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Plain)
            {
                field("R b"; Rec."R b") { }
            }
        }
    }
}

page 53699 "NB9 H Other Trigger"
{
    PageType = List;
    SourceTable = "NB9 Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("R b"; Rec."R b") { }
                field("Key A"; Rec."Key A")
                {
                    trigger OnValidate()
                    begin
                    end;
                }
            }
        }
    }
}

codeunit 53674 "NB9 Count"
{
    procedure Storage()
    begin
        IsolatedStorage.Set('nb9', '1');
    end;

    procedure Numbers()
    begin
        NumberSequence.Insert('nb9seq');
    end;

    procedure Bind()
    var
        Events: Codeunit "NB9 Manual";
    begin
        Held := Events;
        BindSubscription(Held);
    end;

    procedure Day()
    begin
        WorkDate(20260101D);
    end;

    procedure Language()
    begin
        GlobalLanguage(1031);
    end;

    procedure Caught()
    begin
        if Raise() then;
    end;

    [TryFunction]
    local procedure Raise()
    begin
        Error('nb9');
    end;

    procedure Trapped()
    begin
        Page.Run(Page::"NB9 Host Fact");
    end;

    procedure OwnTrap()
    begin
        Held2.Trap();
        Page.Run(Page::"NB9 Host Fact");
    end;

    procedure Draw()
    begin
        Kept := Random(10);
    end;

    procedure Forget()
    begin
        ClearLastError();
    end;

    var
        Held: Codeunit "NB9 Manual";
        Held2: TestPage "NB9 Host Fact";
        Kept: Integer;
}
codeunit 53675 "NB9 Manual"
{
    EventSubscriberInstance = Manual;
}

table 53691 "NB9 Host Ext"
{
    fields
    {
        field(1; "Key A"; Code[20]) { }
        field(2; "R b"; Code[20]) { TableRelation = "NB9 Rel b"."No."; }
    }
    keys
    {
        key(PK; "Key A") { Clustered = true; }
    }
}
page 53664 "NB9 Host Ext P"
{
    PageType = List;
    SourceTable = "NB9 Host Ext";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("Key A"; Rec."Key A") { }
                field("R b"; Rec."R b") { }
            }
        }
    }
}

table 53692 "NB9 Host Sub"
{
    fields
    {
        field(1; "Key A"; Code[20]) { }
        field(2; "R b"; Code[20]) { TableRelation = "NB9 Rel b"."No."; }
    }
    keys
    {
        key(PK; "Key A") { Clustered = true; }
    }
}
page 53665 "NB9 Host Sub P"
{
    PageType = List;
    SourceTable = "NB9 Host Sub";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("Key A"; Rec."Key A") { }
                field("R b"; Rec."R b") { }
            }
        }
    }
}

tableextension 53669 "NB9 Host Ext Ext" extends "NB9 Host Ext"
{
    fields
    {
        field(53669; "Ext Mark"; Text[20]) { }
    }
}
codeunit 53676 "NB9 Host Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NB9 Host Sub", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnInsertHost(var Rec: Record "NB9 Host Sub")
    begin
    end;
}

table 53693 "NB9 Host Tmp"
{
    TableType = Temporary;

    fields
    {
        field(1; "Key A"; Code[20]) { }
        field(2; "R b"; Code[20]) { TableRelation = "NB9 Rel b"."No."; }
    }
    keys
    {
        key(PK; "Key A") { Clustered = true; }
    }
}

page 53666 "NB9 H Tmp Table"
{
    PageType = List;
    SourceTable = "NB9 Host Tmp";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("Key A"; Rec."Key A") { }
                field("R b"; Rec."R b") { }
            }
        }
    }
}

page 53667 "NB9 H Locked"
{
    PageType = List;
    SourceTable = "NB9 Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("Key A"; Rec."Key A") { }
                field("R b"; Rec."R b") { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;
}
