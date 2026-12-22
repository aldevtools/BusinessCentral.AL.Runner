// Review round 1 neighbors of al-runner issue 10025 (runner PR 10061): Rec of a ListPart that shows no row on a Card host.
// Q parts have the four logging triggers of corpus PR 1850 (NoRowPartListTemp.al:87-130); R parts have none (the reporter's form).
// Each test reads the part's Rec through a procedure of the part from a host action, unless its name says otherwise.

table 79600 "NB R1 Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 79601 "NB R1 Row"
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

table 79602 "NB R1 Bool Key Row"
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
        key(PK; "Item No.", "Show Line") { Clustered = true; }
    }
}

table 79603 "NB R1 Other Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Item No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Line; Integer) { DataClassification = SystemMetadata; }
    }
    keys
    {
        key(PK; "Item No.", Line) { Clustered = true; }
    }
}

codeunit 79604 "NB R1 Log"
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

codeunit 79605 "NB R1 Store"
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

page 79610 "NB R1 Q View"
{
    PageType = ListPart;
    SourceTable = "NB R1 Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = true;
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
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('OOP=' + Snap());
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('AGCR=' + Snap());
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('NEW=' + Snap());
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat + '/' + Format(Rec.Kind));
    end;
}

page 79611 "NB R1 Q Plain"
{
    PageType = ListPart;
    SourceTable = "NB R1 Row";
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
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('OOP=' + Snap());
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('AGCR=' + Snap());
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('NEW=' + Snap());
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat + '/' + Format(Rec.Kind));
    end;
}

page 79612 "NB R1 Q Bool Key"
{
    PageType = ListPart;
    SourceTable = "NB R1 Bool Key Row";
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
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('OOP=' + Snap());
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('AGCR=' + Snap());
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('NEW=' + Snap());
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat + '/' + Format(Rec.Kind));
    end;
}

page 79613 "NB R1 Q AutoSplit"
{
    PageType = ListPart;
    SourceTable = "NB R1 Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableView = where("Show Line" = const(true));
    AutoSplitKey = true;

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
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('OOP=' + Snap());
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('AGR=' + Snap());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('AGCR=' + Snap());
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('NEW=' + Snap());
    end;

    procedure Snap(): Text
    begin
        exit(Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line") + '/' + Rec.Cat + '/' + Format(Rec.Kind));
    end;
}

page 79614 "NB R1 Q Agcr Copy"
{
    PageType = ListPart;
    SourceTable = "NB R1 Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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

    var
        Copied: Code[20];

    trigger OnAfterGetCurrRecord()
    begin
        Copied := Rec."Item No.";
    end;

    procedure Snap(): Text
    begin
        exit(Copied + '|' + Rec."Item No.");
    end;
}

page 79615 "NB R1 R View"
{
    PageType = ListPart;
    SourceTable = "NB R1 Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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

page 79616 "NB R1 R Other"
{
    PageType = ListPart;
    SourceTable = "NB R1 Other Row";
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
            }
        }
    }
}

page 79620 "NB R1 H Q View"
{
    PageType = Card;
    SourceTable = "NB R1 Host";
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
            part(P; "NB R1 Q View")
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
                    Store: Codeunit "NB R1 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79621 "NB R1 H Q Plain"
{
    PageType = Card;
    SourceTable = "NB R1 Host";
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
            part(P; "NB R1 Q Plain")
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
                    Store: Codeunit "NB R1 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79622 "NB R1 H Q Bool Key"
{
    PageType = Card;
    SourceTable = "NB R1 Host";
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
            part(P; "NB R1 Q Bool Key")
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
                    Store: Codeunit "NB R1 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79623 "NB R1 H Q SubView"
{
    PageType = Card;
    SourceTable = "NB R1 Host";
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
            part(P; "NB R1 Q View")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
                SubPageView = where(Cat = const('X'));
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
                    Store: Codeunit "NB R1 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79624 "NB R1 H Q AutoSplit"
{
    PageType = Card;
    SourceTable = "NB R1 Host";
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
            part(P; "NB R1 Q AutoSplit")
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
                    Store: Codeunit "NB R1 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79625 "NB R1 H Q Agcr"
{
    PageType = Card;
    SourceTable = "NB R1 Host";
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
            part(P; "NB R1 Q Agcr Copy")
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
                    Store: Codeunit "NB R1 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79626 "NB R1 H R View"
{
    PageType = Card;
    SourceTable = "NB R1 Host";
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
            part(P; "NB R1 R View")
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
                    Store: Codeunit "NB R1 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

page 79627 "NB R1 H R Two Tables"
{
    PageType = Card;
    SourceTable = "NB R1 Host";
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
            part(P; "NB R1 R View")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
            part(O; "NB R1 R Other")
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
                    Store: Codeunit "NB R1 Store";
                begin
                    Store.SetRead(CurrPage.P.Page.Snap());
                end;
            }
        }
    }
}

codeunit 79630 "NB R1 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ProbeView_KeyValue()
    var
        Store: Codeunit "NB R1 Store";
        Host: TestPage "NB R1 H Q View";
    begin
        // The probe form on an InsertAllowed part on a view host (NoRowPartInsertAllowed.al:1118 Rec_LI_L2_V1_A): served.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H1/0/No//0', Store.GetRead());
    end;

    [Test]
    procedure ProbeEdit_KeyValue()
    var
        Store: Codeunit "NB R1 Store";
        Host: TestPage "NB R1 H Q View";
    begin
        // The probe form on an edit host: served.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenEdit();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H1/0/No//0', Store.GetRead());
    end;

    [Test]
    procedure ProbeGoToKey_KeyValue()
    var
        Store: Codeunit "NB R1 Store";
        Host: TestPage "NB R1 H Q Plain";
    begin
        // GoToKey as the first step of a view host, on an InsertAllowed part (NoRowPartInsertAllowed.al:873 Rec_LI_L1_V0_A, :903-916): served.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.GoToKey('H2');
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H2/0/No//0', Store.GetRead());
    end;

    [Test]
    procedure BooleanKeyConstLink_KeepsMain()
    var
        Store: Codeunit "NB R1 Store";
        Host: TestPage "NB R1 H Q Bool Key";
    begin
        // A Boolean key field linked by const(true): no cell has it, main.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No//0', Store.GetRead());
    end;

    [Test]
    procedure ViewAndSubPageView_KeepsMain()
    var
        Store: Codeunit "NB R1 Store";
        Host: TestPage "NB R1 H Q SubView";
    begin
        // A SourceTableView and a SubPageView together: no cell has both, main.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No//0', Store.GetRead());
    end;

    [Test]
    procedure ViewGoToKeyTwice_KeepsMain()
    var
        Store: Codeunit "NB R1 Store";
        Host: TestPage "NB R1 H Q Plain";
    begin
        // A second GoToKey: not measured, main.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.GoToKey('H2');
        Host.GoToKey('H1');
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No//0', Store.GetRead());
    end;

    [Test]
    procedure ViewNextThenGoToKey_KeepsMain()
    var
        Store: Codeunit "NB R1 Store";
        Host: TestPage "NB R1 H Q Plain";
    begin
        // A GoToKey after Next: not measured, main.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.Next();
        Host.GoToKey('H1');
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No//0', Store.GetRead());
    end;

    [Test]
    procedure ViewAgcrCopiesRec_KeepsMain()
    var
        Store: Codeunit "NB R1 Store";
        Host: TestPage "NB R1 H Q Agcr";
    begin
        // An OnAfterGetCurrRecord that copies Rec into a global, edit host: not the probe body, main.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenEdit();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('H1|H1', Store.GetRead());
    end;

    [Test]
    procedure ViewAutoSplitKey_KeepsMain()
    var
        Store: Codeunit "NB R1 Store";
        Host: TestPage "NB R1 H Q AutoSplit";
    begin
        // A part with AutoSplitKey: no cell sets it, main.
        Seed();
        Store.SetRead('NOT READ');
        Host.OpenView();
        Host.ReadPart.Invoke();
        Host.Close();
        Check('/0/No//0', Store.GetRead());
    end;

    [Test]
    procedure ReporterRoute_KeyValue()
    begin
        // The reporter's route and form (al-runner issue 10025, PartWithAViewAndANonKeyLinkHandsTheLinkedNo): served.
        Check('H1/0/No', RunTrapped(false));
    end;

    [Test]
    procedure ViewPartNeverRead_StaysClean()
    begin
        // The reporter's route, the test reads only a host field: the part's Rec is never read, a clean pass.
        Check('NOT READ', RunTrapped(true));
    end;

    [Test]
    [HandlerFunctions('ReadPartModal')]
    procedure ViewHostRunModal_KeepsMain()
    var
        HostRec: Record "NB R1 Host";
        Store: Codeunit "NB R1 Store";
        HostPage: Page "NB R1 H R View";
    begin
        // The reporter's form on a host run by RunModal: not measured, main.
        Seed();
        Store.SetRead('NOT READ');
        HostRec.Get('H1');
        HostRec.SetRecFilter();
        HostPage.SetTableView(HostRec);
        HostPage.SetRecord(HostRec);
        HostPage.RunModal();
        Check('/0/No', Store.GetRead());
    end;

    [Test]
    procedure ViewHostTwoPartTables_KeepsMain()
    var
        HostRec: Record "NB R1 Host";
        Store: Codeunit "NB R1 Store";
        HostPage: Page "NB R1 H R Two Tables";
        Host: TestPage "NB R1 H R Two Tables";
    begin
        // The reporter's route with a second part over another table: not measured, main.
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

    [ModalPageHandler]
    procedure ReadPartModal(var Host: TestPage "NB R1 H R View")
    begin
        Host.ReadPart.Invoke();
    end;

    local procedure RunTrapped(HostFieldOnly: Boolean): Text
    var
        HostRec: Record "NB R1 Host";
        Store: Codeunit "NB R1 Store";
        HostPage: Page "NB R1 H R View";
        Host: TestPage "NB R1 H R View";
    begin
        Seed();
        Store.SetRead('NOT READ');
        HostRec.Get('H1');
        HostRec.SetRecFilter();
        HostPage.SetTableView(HostRec);
        HostPage.SetRecord(HostRec);
        Host.Trap();
        HostPage.Run();
        if HostFieldOnly then
            Check('H1', Host.NoCtl.Value())
        else
            Host.ReadPart.Invoke();
        Host.Close();
        exit(Store.GetRead());
    end;

    local procedure Seed()
    var
        HostRec: Record "NB R1 Host";
    begin
        HostRec.DeleteAll();
        HostRec."No." := 'H1';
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
