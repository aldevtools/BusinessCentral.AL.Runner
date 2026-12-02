// Review round 2 neighbors of al-runner issue 10025 (runner PR 10061): Rec of a ListPart that shows no row on a Card host.
// Q parts have the four logging triggers of corpus PR 1850 (NoRowPartListTemp.al:87-118); R parts have none (the reporter's form).
// Each test reads the part's Rec through a procedure of the part from a host action. The _KeepsMain tests are shapes outside the
// measured cells (part kind x link x view, a host without triggers): they keep main's blank Rec.

table 79700 "NB R2 Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Alt; Code[10]) { DataClassification = SystemMetadata; }
        field(3; Num; Integer) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 79701 "NB R2 Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Item No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Line; Integer) { DataClassification = SystemMetadata; }
        field(3; "Show Line"; Boolean) { DataClassification = SystemMetadata; }
        field(4; Cat; Code[10]) { DataClassification = SystemMetadata; }
        field(5; Kind; Integer) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Item No.", Line) { Clustered = true; }
    }
}

codeunit 79702 "NB R2 Log"
{
    SingleInstance = true;

    var
        Buf: Text;

    procedure Add(Entry: Text)
    begin
        if Buf <> '' then
            Buf += ';';
        Buf += Entry;
    end;
}

codeunit 79703 "NB R2 Store"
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

page 79710 "NB R2 Q Stored V5"
{
    PageType = ListPart;
    SourceTable = "NB R2 Row";
    ApplicationArea = All;
    UsageCategory = None;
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

    trigger OnOpenPage()
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('OOP=' + Snap());
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('AGCR=' + Snap());
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('NEW=' + Snap());
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat + '/' + Format(Rec.Kind));
    end;
}

page 79711 "NB R2 Q Insert"
{
    PageType = ListPart;
    SourceTable = "NB R2 Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = true;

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
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('OOP=' + Snap());
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('AGCR=' + Snap());
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('NEW=' + Snap());
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat + '/' + Format(Rec.Kind));
    end;
}

page 79712 "NB R2 Q Temp V1"
{
    PageType = ListPart;
    SourceTable = "NB R2 Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('OOP=' + Snap());
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('AGCR=' + Snap());
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('NEW=' + Snap());
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat + '/' + Format(Rec.Kind));
    end;
}

page 79713 "NB R2 Q Stored V1"
{
    PageType = ListPart;
    SourceTable = "NB R2 Row";
    ApplicationArea = All;
    UsageCategory = None;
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
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('OOP=' + Snap());
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('AGCR=' + Snap());
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('NEW=' + Snap());
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat + '/' + Format(Rec.Kind));
    end;
}

page 79714 "NB R2 R Stored"
{
    PageType = ListPart;
    SourceTable = "NB R2 Row";
    SourceTableView = where("Show Line" = const(true));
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
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line"));
    end;
}

page 79715 "NB R2 R Insert"
{
    PageType = ListPart;
    SourceTable = "NB R2 Row";
    SourceTableTemporary = true;
    SourceTableView = where("Show Line" = const(true));
    InsertAllowed = true;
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
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line"));
    end;
}

page 79720 "NB R2 H Stored V5"
{
    PageType = Card;
    SourceTable = "NB R2 Host";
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
            part(P; "NB R2 Q Stored V5")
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
                    Store: Codeunit "NB R2 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79721 "NB R2 H Insert L8"
{
    PageType = Card;
    SourceTable = "NB R2 Host";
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
            part(P; "NB R2 Q Insert")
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
                    Store: Codeunit "NB R2 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79722 "NB R2 H Line Const"
{
    PageType = Card;
    SourceTable = "NB R2 Host";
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
            part(P; "NB R2 Q Temp V1")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), Line = const(10);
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
                    Store: Codeunit "NB R2 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79723 "NB R2 H Trigger"
{
    PageType = Card;
    SourceTable = "NB R2 Host";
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
            part(P; "NB R2 Q Temp V1")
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
                    Store: Codeunit "NB R2 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('hAGCR=' + CurrPage.P.Page.Snap());
    end;
}

page 79724 "NB R2 H Stored V1"
{
    PageType = Card;
    SourceTable = "NB R2 Host";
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
            part(P; "NB R2 Q Stored V1")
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
                    Store: Codeunit "NB R2 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79725 "NB R2 H R Stored"
{
    PageType = Card;
    SourceTable = "NB R2 Host";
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
            part(P; "NB R2 R Stored")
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
                    Store: Codeunit "NB R2 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79726 "NB R2 H R Insert"
{
    PageType = Card;
    SourceTable = "NB R2 Host";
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
            part(P; "NB R2 R Insert")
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
                    Store: Codeunit "NB R2 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79716 "NB R2 Q Insert Unset"
{
    PageType = ListPart;
    SourceTable = "NB R2 Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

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
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('OOP=' + Snap());
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('AGCR=' + Snap());
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('NEW=' + Snap());
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat + '/' + Format(Rec.Kind));
    end;
}

page 79727 "NB R2 H Insert Unset"
{
    PageType = Card;
    SourceTable = "NB R2 Host";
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
            part(P; "NB R2 Q Insert Unset")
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
                    Store: Codeunit "NB R2 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79717 "NB R2 Q Delete True"
{
    PageType = ListPart;
    SourceTable = "NB R2 Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = true;
    DeleteAllowed = true;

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
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('OOP=' + Snap());
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('AGCR=' + Snap());
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('NEW=' + Snap());
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat + '/' + Format(Rec.Kind));
    end;
}

page 79728 "NB R2 H Delete True"
{
    PageType = Card;
    SourceTable = "NB R2 Host";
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
            part(P; "NB R2 Q Delete True")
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
                    Store: Codeunit "NB R2 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79718 "NB R2 Q Stored False"
{
    PageType = ListPart;
    SourceTable = "NB R2 Row";
    SourceTableTemporary = false;
    ApplicationArea = All;
    UsageCategory = None;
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
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('OOP=' + Snap());
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('AGCR=' + Snap());
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB R2 Log";
    begin
        Log.Add('NEW=' + Snap());
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat + '/' + Format(Rec.Kind));
    end;
}

page 79729 "NB R2 H Stored False"
{
    PageType = Card;
    SourceTable = "NB R2 Host";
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
            part(P; "NB R2 Q Stored False")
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
                    Store: Codeunit "NB R2 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

codeunit 79730 "NB R2 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ProbeStoredKeyConstView_KeepsMain()
    var
        Store: Codeunit "NB R2 Store";
        Host: TestPage "NB R2 H Stored V5";
    begin
        // A stored part (LR) with a SourceTableView const on the key (V5): only the temporary part (LT) has V5, main.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No//0', Store.GetRead());
    end;

    [Test]
    procedure ProbeInsertSecondKeyLink_KeepsMain()
    var
        Store: Codeunit "NB R2 Store";
        Host: TestPage "NB R2 H Insert L8";
    begin
        // An InsertAllowed part (LI) linked on both key fields (L8): only LT has L8, main.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No//0', Store.GetRead());
    end;

    [Test]
    procedure ProbeIntegerKeyConstLink_KeepsMain()
    var
        Store: Codeunit "NB R2 Store";
        Host: TestPage "NB R2 H Line Const";
    begin
        // An LT part linked by a const on the Integer key field: none of L1 to L12, main.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No//0', Store.GetRead());
    end;

    [Test]
    procedure ProbeHostWithTrigger_KeepsMain()
    var
        Store: Codeunit "NB R2 Store";
        Host: TestPage "NB R2 H Trigger";
    begin
        // An LT V1 part under L2 on a host whose OnAfterGetCurrRecord calls the part: no cell's host declares a trigger, main.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No//0', Store.GetRead());
    end;

    [Test]
    procedure ProbeStoredMeasured_KeyValue()
    var
        Store: Codeunit "NB R2 Store";
        Host: TestPage "NB R2 H Stored V1";
    begin
        // A stored part (LR) under L2 with V1, a cell of NoRowPartListTable.al: served.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H1/0/No//0', Store.GetRead());
    end;

    [Test]
    procedure ReporterStoredPart_KeepsMain()
    var
        HostRec: Record "NB R2 Host";
        Store: Codeunit "NB R2 Store";
        HostPage: Page "NB R2 H R Stored";
        Host: TestPage "NB R2 H R Stored";
    begin
        // The reporter's form and route on a stored part: the reporter's parts are temporary, main.
        Seed();
        Store.SetRead('NOT READ');
        HostRec.Get('H1');
        HostRec.SetRecFilter();
        HostPage.SetTableView(HostRec);
        HostPage.SetRecord(HostRec);
        Host.Trap();
        HostPage.Run();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No', Store.GetRead());
    end;

    [Test]
    procedure ReporterInsertAllowedPart_KeepsMain()
    var
        HostRec: Record "NB R2 Host";
        Store: Codeunit "NB R2 Store";
        HostPage: Page "NB R2 H R Insert";
        Host: TestPage "NB R2 H R Insert";
    begin
        // The reporter's form and route on a part with InsertAllowed true: the reporter's parts have InsertAllowed false, so
        // not this entry's cell; main's path for the part's new-row line on the edit host gives the key value.
        Seed();
        Store.SetRead('NOT READ');
        HostRec.Get('H1');
        HostRec.SetRecFilter();
        HostPage.SetTableView(HostRec);
        HostPage.SetRecord(HostRec);
        Host.Trap();
        HostPage.Run();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H1/0/No', Store.GetRead());
    end;

    [Test]
    procedure ProbeInsertUnsetPart_KeepsMain()
    var
        Store: Codeunit "NB R2 Store";
        Host: TestPage "NB R2 H Insert Unset";
    begin
        // A temporary part that writes neither InsertAllowed nor DeleteAllowed, L1 V0: every LI page writes InsertAllowed = true,
        // so an unset InsertAllowed is no kind (not read as its default true), main.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No//0', Store.GetRead());
    end;

    [Test]
    procedure ProbeDeleteWrittenTrue_KeepsMain()
    var
        Store: Codeunit "NB R2 Store";
        Host: TestPage "NB R2 H Delete True";
    begin
        // An LI part (temporary, InsertAllowed true) that also writes DeleteAllowed = true, L1 V0: the LI pages do not write
        // DeleteAllowed, so this written form is no kind, main.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No//0', Store.GetRead());
    end;

    [Test]
    procedure ProbeStoredWrittenFalse_KeepsMain()
    var
        Store: Codeunit "NB R2 Store";
        Host: TestPage "NB R2 H Stored False";
    begin
        // An LR part (InsertAllowed false, DeleteAllowed false) that also writes SourceTableTemporary = false, L1 V0: the LR
        // pages do not write SourceTableTemporary, so this written form is no kind, main.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No//0', Store.GetRead());
    end;

    local procedure Seed()
    var
        HostRec: Record "NB R2 Host";
        RowRec: Record "NB R2 Row";
    begin
        RowRec.DeleteAll();
        HostRec.DeleteAll();
        HostRec."No." := 'H1';
        HostRec.Alt := 'X';
        HostRec.Num := 10;
        HostRec.Insert();
        HostRec."No." := 'H2';
        HostRec.Insert();
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;
}
