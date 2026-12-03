// Neighbors of al-runner issue 10025: Rec of a ListPart that shows no row, on a Card host, read by a host action.
// Each test changes one fact of the served cells (corpus PR 1850) and reads the part's Rec as Item No./Line/Show Line/Cat.

table 79500 "NB NRP Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Num; Integer) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 79501 "NB NRP Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Item No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Line; Integer) { DataClassification = SystemMetadata; }
        field(3; "Show Line"; Boolean) { DataClassification = SystemMetadata; }
        field(4; Cat; Code[10]) { DataClassification = SystemMetadata; }
        field(5; Kind; Integer) { DataClassification = SystemMetadata; }
        field(6; Opt; Option) { OptionMembers = A,B; DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Item No.", Line) { Clustered = true; }
    }
}

codeunit 79502 "NB NRP Store"
{
    SingleInstance = true;
    var
        Read: Text;

    procedure SetRead(Value: Text)
    begin
        Read := Value;
    end;

    procedure GetRead(): Text
    begin
        exit(Read);
    end;
}

page 79510 "NB NRP P Plain"
{
    PageType = ListPart;
    SourceTable = "NB NRP Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ItemCtl; Rec."Item No.") { ApplicationArea = All; }
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }


    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat);
    end;
}

page 79511 "NB NRP P ViewShow"
{
    PageType = ListPart;
    SourceTable = "NB NRP Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    SourceTableView = where("Show Line" = const(true));

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ItemCtl; Rec."Item No.") { ApplicationArea = All; }
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }


    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat);
    end;
}

page 79512 "NB NRP P ViewKeyRange"
{
    PageType = ListPart;
    SourceTable = "NB NRP Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    SourceTableView = where("Item No." = filter('H1|H2'));

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ItemCtl; Rec."Item No.") { ApplicationArea = All; }
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }


    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat);
    end;
}

page 79513 "NB NRP P ViewKeyConst"
{
    PageType = ListPart;
    SourceTable = "NB NRP Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    SourceTableView = where("Item No." = const('H1'));

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ItemCtl; Rec."Item No.") { ApplicationArea = All; }
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }


    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat);
    end;
}

page 79514 "NB NRP P ViewSorted"
{
    PageType = ListPart;
    SourceTable = "NB NRP Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    SourceTableView = sorting(Line) where("Show Line" = const(true));

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ItemCtl; Rec."Item No.") { ApplicationArea = All; }
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }


    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat);
    end;
}

page 79515 "NB NRP P ViewNew"
{
    PageType = ListPart;
    SourceTable = "NB NRP Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    SourceTableView = where("Show Line" = const(true));

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ItemCtl; Rec."Item No.") { ApplicationArea = All; }
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat);
    end;
}

page 79516 "NB NRP P ViewPopulate"
{
    PageType = ListPart;
    SourceTable = "NB NRP Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    SourceTableView = where("Show Line" = const(true));
    PopulateAllFields = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ItemCtl; Rec."Item No.") { ApplicationArea = All; }
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }


    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat);
    end;
}

page 79517 "NB NRP P CodeGroup0"
{
    PageType = ListPart;
    SourceTable = "NB NRP Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ItemCtl; Rec."Item No.") { ApplicationArea = All; }
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Cat, '');
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat);
    end;
}

page 79518 "NB NRP P ViewCodeGroup2"
{
    PageType = ListPart;
    SourceTable = "NB NRP Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    SourceTableView = where("Show Line" = const(true));

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ItemCtl; Rec."Item No.") { ApplicationArea = All; }
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Kind, 0);
        Rec.FilterGroup(0);
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat);
    end;
}

page 79519 "NB NRP P CardPartView"
{
    PageType = CardPart;
    SourceTable = "NB NRP Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    SourceTableView = where("Show Line" = const(true));

    layout
    {
        area(Content)
        {
            field(ItemCtl; Rec."Item No.") { ApplicationArea = All; }
        }
    }


    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat);
    end;
}

page 79530 "NB NRP H 0"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P ViewShow")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), "Show Line" = const(true);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79531 "NB NRP H 1"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P ViewShow")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), "Show Line" = const(true);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79532 "NB NRP H 2"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P ViewShow")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79533 "NB NRP H 3"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), "Show Line" = const(true);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79534 "NB NRP H 4"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), Cat = const('X');
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79535 "NB NRP H 5"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P ViewShow")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), Line = field(Num);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79536 "NB NRP H 6"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P ViewShow")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = filter('H1|H2');
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79537 "NB NRP H 7"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P ViewKeyRange")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79538 "NB NRP H 8"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P ViewKeyConst")
            {
                ApplicationArea = All;
                SubPageLink = "Show Line" = const(true);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79539 "NB NRP H 9"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
                SubPageView = where("Show Line" = const(true));
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79540 "NB NRP H 10"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
                SubPageView = sorting(Line) where("Show Line" = const(true));
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79541 "NB NRP H 11"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P ViewSorted")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79542 "NB NRP H 12"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P ViewNew")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79543 "NB NRP H 13"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P ViewPopulate")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79544 "NB NRP H 14"
{
    PageType = Document;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P ViewShow")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79545 "NB NRP H 15"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), Opt = const(B);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79546 "NB NRP H 16"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P CodeGroup0")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79547 "NB NRP H 17"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P ViewCodeGroup2")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79548 "NB NRP H 18"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P CardPartView")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79549 "NB NRP H 19"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

codeunit 79529 "NB NRP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;


    [Test]
    procedure ViewAndNonKeyLink_KeyValue()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 0";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H1/0/No/', Store.GetRead());
    end;

    [Test]
    procedure ViewAndNonKeyLink_Edit_KeyValue()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 1";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenEdit();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H1/0/No/', Store.GetRead());
    end;

    [Test]
    procedure ViewOnly_KeyValue()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 2";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H1/0/No/', Store.GetRead());
    end;

    [Test]
    procedure NonKeyConstLink_KeyValue()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 3";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H1/0/No/', Store.GetRead());
    end;

    [Test]
    procedure NonKeyCodeLink_CatStaysBlank()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 4";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H1/0/No/', Store.GetRead());
    end;

    [Test]
    procedure SecondKeyFieldAndView_BothValues()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 5";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H1/10/No/', Store.GetRead());
    end;

    [Test]
    procedure KeyRangeLinkAndView_Blank()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 6";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No/', Store.GetRead());
    end;

    [Test]
    procedure ViewRangeOnKey_Blank()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 7";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No/', Store.GetRead());
    end;

    [Test]
    procedure KeyConstViewNonKeyLink_KeyValue()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 8";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H1/0/No/', Store.GetRead());
    end;

    [Test]
    procedure SubPageViewNonKey_KeyValue()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 9";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H1/0/No/', Store.GetRead());
    end;

    [Test]
    procedure SubPageViewSorted_KeepsBlank()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 10";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No/', Store.GetRead());
    end;

    [Test]
    procedure ViewSorted_KeepsBlank()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 11";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No/', Store.GetRead());
    end;

    [Test]
    procedure ViewOnNewRecord_KeyValue()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 12";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H1/0/No/', Store.GetRead());
    end;

    [Test]
    procedure ViewOnNewRecord_GoToKey_KeyValue()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 12";
    begin
        Seed();
        Host.OpenView();
        Host.GoToKey('H2');
        Store.SetRead('NOT READ');
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H2/0/No/', Store.GetRead());
    end;

    [Test]
    procedure ViewOnNewRecord_EditGoToKey_KeepsBlank()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 12";
    begin
        // GoToKey of a host opened for edit is not measured: main's blank record.
        Seed();
        Host.OpenEdit();
        Host.GoToKey('H2');
        Store.SetRead('NOT READ');
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No/', Store.GetRead());
    end;

    [Test]
    procedure ViewNewSubscriber_KeepsBlank()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 20";
    begin
        // An OnNewRecord subscriber on the part is not measured: main's blank record.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No/', Store.GetRead());
    end;

    [Test]
    procedure ViewNewRecordInPageExtension_KeepsBlank()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 21";
    begin
        // An OnNewRecord declared in a page extension is not measured: main's blank record.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No/', Store.GetRead());
    end;

    [Test]
    procedure ViewPopulateAllFields_KeepsBlank()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 13";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No/', Store.GetRead());
    end;

    [Test]
    procedure ViewDocumentHost_KeepsBlank()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 14";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No/', Store.GetRead());
    end;

    [Test]
    procedure OptionNonKeyLink_KeepsBlank()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 15";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No/', Store.GetRead());
    end;

    [Test]
    procedure CodeFilterGroup0_KeepsBlank()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 16";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No/', Store.GetRead());
    end;

    [Test]
    procedure ViewCodeFilterGroup2_KeepsBlank()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 17";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No/', Store.GetRead());
    end;

    [Test]
    procedure CardPartView_KeepsBlank()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 18";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No/', Store.GetRead());
    end;

    [Test]
    procedure PlainKeyLink_KeyValue()
    var
        Store: Codeunit "NB NRP Store";
        Host: TestPage "NB NRP H 19";
    begin
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H1/0/No/', Store.GetRead());
    end;

    local procedure Seed()
    var
        Host: Record "NB NRP Host";
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Num := 10;
        Host.Insert();
        Host."No." := 'H2';
        Host.Num := 20;
        Host.Insert();
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;
}

codeunit 79528 "NB NRP New Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NB NRP P ViewSub", 'OnNewRecordEvent', '', false, false)]
    local procedure OnNew(var Rec: Record "NB NRP Row"; BelowxRec: Boolean; var xRec: Record "NB NRP Row")
    begin
    end;
}

page 79520 "NB NRP P ViewSub"
{
    PageType = ListPart;
    SourceTable = "NB NRP Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    SourceTableView = where("Show Line" = const(true));

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ItemCtl; Rec."Item No.") { ApplicationArea = All; }
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }


    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat);
    end;
}

page 79550 "NB NRP H 20"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P ViewSub")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79521 "NB NRP P ViewExt"
{
    PageType = ListPart;
    SourceTable = "NB NRP Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    SourceTableView = where("Show Line" = const(true));

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ItemCtl; Rec."Item No.") { ApplicationArea = All; }
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }

    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat);
    end;
}

pageextension 79552 "NB NRP P ViewExt Ext" extends "NB NRP P ViewExt"
{
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;
}

page 79551 "NB NRP H 21"
{
    PageType = Card;
    SourceTable = "NB NRP Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(P; "NB NRP P ViewExt")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadPart)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Store: Codeunit "NB NRP Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}
