// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-datacaptionexpression-property
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); own objects 82800-82815 (DKW Entry, DKW Src Type, DKW Header, DKW Line, DKW Log, DKW Mgt,
//   three DKW Sub codeunits, DKW Nav Pure/Plain, DKW Prom Pure/Plain, DKW Doc, DKW Doc Lines, DKW Tests)
// Probe: for al-runner's data caption at the open of a Worksheet (al-runner issue 9508), next to DataCaptionKeptOpen.al and
//   DataCaptionKeptOpenTriggers.al. Two pages in the shape of two Business Central pages, each as a twin: Pure (with the
//   expression) and Plain (the same page without it).
//   Shape A (Nav): Worksheet over a temporary table, InsertAllowed, DeleteAllowed and ModifyAllowed = false, SaveValues = true,
//     triggers OnInit (raises an integration event nobody subscribes to) and OnOpenPage (fills 0 to 10 rows), controls on page
//     variables with OnValidate and OnLookup, a repeater control with OnDrillDown; expression
//     `if Rec."Table Name" <> '' then exit(StrSubstNo(Lbl, Rec."Table Name")); exit('');`. Opened by a procedure of a table:
//     a local Page variable, SetDoc(Date, Code), SetRec(Variant), Run(), caught by a TestPage Trap; no other TestPage open.
//   Shape B (Prom): Worksheet over a temporary table, InsertAllowed = false, RefreshOnActivate = true, SourceTableView on a
//     non-primary key, triggers OnInit, OnOpenPage (raises an integration event with three subscribers; one sets the caption
//     text of the page's codeunit variable and inserts one row into Rec) and OnClosePage (calls the codeunit); expression `Mgt.GetCaption()`, a codeunit
//     with a Permissions property returning a Text variable. Opened by an action of a ListPart on a Document page the test
//     opened with OpenView and Filter.SetFilter: a local temporary record with three SetRange filters on non-key fields,
//     SetSource(Option), SetTableView, RunModal() as a statement; a ModalPageHandler invokes an action that inserts rows,
//     reads the controls, and invokes an action that closes the page.
// Facts: for each count of rows and each shape, what the test reads after the open (controls, rows, log, the caller's state)
//   is the same on the Pure and the Plain page; the Caption read shows what the expression returns.
// BC versions: 27.5, 28.5, 29.0

table 82800 "DKW Entry"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Table Name"; Text[100]) { }
        field(3; "No. of Records"; Integer) { }
        field(4; "Src Type"; Enum "DKW Src Type") { }
        field(5; "Src ID"; Code[20]) { }
        field(6; "Src Line"; Integer) { }
        field(7; "Ship Date"; Date) { }
        field(8; Qty; Decimal) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByDate; "Ship Date") { }
    }
}

enum 82815 "DKW Src Type"
{
    Extensible = false;

    value(0; " ") { }
    value(1; Sales) { }
    value(2; Job) { }
    value(3; Service) { }
}

table 82801 "DKW Header"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Posting Date"; Date) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    procedure NavigatePure()
    var
        NavPage: Page "DKW Nav Pure";
    begin
        NavPage.SetDoc("Posting Date", "No.");
        NavPage.SetRec(Rec);
        NavPage.Run();
    end;

    procedure NavigatePlain()
    var
        NavPage: Page "DKW Nav Plain";
    begin
        NavPage.SetDoc("Posting Date", "No.");
        NavPage.SetRec(Rec);
        NavPage.Run();
    end;
}

table 82802 "DKW Line"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Doc No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Qty; Decimal) { }
    }

    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }
}

codeunit 82803 "DKW Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        Rows: Integer;
        PurePage: Boolean;

    procedure Wipe(NewRows: Integer; NewPure: Boolean)
    begin
        Clear(Lines);
        Rows := NewRows;
        PurePage := NewPure;
    end;

    procedure RowsWanted(): Integer
    begin
        exit(Rows);
    end;

    procedure Pure(): Boolean
    begin
        exit(PurePage);
    end;

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;

    procedure Joined(): Text
    var
        Line: Text;
        Result: Text;
    begin
        foreach Line in Lines do begin
            if Result <> '' then
                Result += ' | ';
            Result += Line;
        end;
        exit(Result);
    end;
}

codeunit 82804 "DKW Mgt"
{
    Permissions = TableData "DKW Entry" = rimd;

    var
        CaptionText: Text;

    procedure SetCaption(NewCaption: Text)
    begin
        CaptionText := NewCaption;
    end;

    procedure GetCaption(): Text
    begin
        exit(CaptionText);
    end;

    procedure Cancel()
    var
        Log: Codeunit "DKW Log";
    begin
        Log.Add('cancel');
    end;
}

codeunit 82805 "DKW Sub One"
{
    [EventSubscriber(ObjectType::Page, Page::"DKW Prom Pure", 'OnOpenPageOnSetSource', '', false, false)]
    local procedure PureOnOpen(var Entry: Record "DKW Entry"; var NewSrcType: Enum "DKW Src Type"; var NewMgt: Codeunit "DKW Mgt")
    begin
        if NewSrcType <> NewSrcType::Sales then
            exit;
        NewMgt.SetCaption('Order ' + Entry.GetFilter("Src ID"));
        Entry.Init();
        Entry."Entry No." := 1;
        Entry."Src Type" := Entry.GetRangeMin("Src Type");
        Entry."Src ID" := Entry.GetRangeMin("Src ID");
        Entry."Src Line" := Entry.GetRangeMin("Src Line");
        Entry."Ship Date" := 20300102D;
        Entry.Qty := 9;
        Entry.Insert();
    end;

    [EventSubscriber(ObjectType::Page, Page::"DKW Prom Plain", 'OnOpenPageOnSetSource', '', false, false)]
    local procedure PlainOnOpen(var Entry: Record "DKW Entry"; var NewSrcType: Enum "DKW Src Type"; var NewMgt: Codeunit "DKW Mgt")
    begin
        if NewSrcType <> NewSrcType::Sales then
            exit;
        NewMgt.SetCaption('Order ' + Entry.GetFilter("Src ID"));
        Entry.Init();
        Entry."Entry No." := 1;
        Entry."Src Type" := Entry.GetRangeMin("Src Type");
        Entry."Src ID" := Entry.GetRangeMin("Src ID");
        Entry."Src Line" := Entry.GetRangeMin("Src Line");
        Entry."Ship Date" := 20300102D;
        Entry.Qty := 9;
        Entry.Insert();
    end;
}

codeunit 82806 "DKW Sub Two"
{
    [EventSubscriber(ObjectType::Page, Page::"DKW Prom Pure", 'OnOpenPageOnSetSource', '', false, false)]
    local procedure PureOnOpen(var Entry: Record "DKW Entry"; var NewSrcType: Enum "DKW Src Type"; var NewMgt: Codeunit "DKW Mgt")
    begin
        if NewSrcType <> NewSrcType::Job then
            exit;
        NewMgt.SetCaption('Job ' + Entry.GetFilter("Src ID"));
    end;

    [EventSubscriber(ObjectType::Page, Page::"DKW Prom Plain", 'OnOpenPageOnSetSource', '', false, false)]
    local procedure PlainOnOpen(var Entry: Record "DKW Entry"; var NewSrcType: Enum "DKW Src Type"; var NewMgt: Codeunit "DKW Mgt")
    begin
        if NewSrcType <> NewSrcType::Job then
            exit;
        NewMgt.SetCaption('Job ' + Entry.GetFilter("Src ID"));
    end;
}

codeunit 82807 "DKW Sub Three"
{
    [EventSubscriber(ObjectType::Page, Page::"DKW Prom Pure", 'OnOpenPageOnSetSource', '', false, false)]
    local procedure PureOnOpen(var Entry: Record "DKW Entry"; var NewSrcType: Enum "DKW Src Type"; var NewMgt: Codeunit "DKW Mgt")
    begin
        if NewSrcType <> NewSrcType::Service then
            exit;
        NewMgt.SetCaption('Service ' + Entry.GetFilter("Src ID"));
    end;

    [EventSubscriber(ObjectType::Page, Page::"DKW Prom Plain", 'OnOpenPageOnSetSource', '', false, false)]
    local procedure PlainOnOpen(var Entry: Record "DKW Entry"; var NewSrcType: Enum "DKW Src Type"; var NewMgt: Codeunit "DKW Mgt")
    begin
        if NewSrcType <> NewSrcType::Service then
            exit;
        NewMgt.SetCaption('Service ' + Entry.GetFilter("Src ID"));
    end;
}

page 82808 "DKW Nav Pure"
{
    PageType = Worksheet;
    SourceTable = "DKW Entry";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    SaveValues = true;
    AdditionalSearchTerms = 'find,search';
    Caption = 'DKW Nav Pure';
    DataCaptionExpression = GetCaptionText();
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(SearchBy)
            {
                field(DocNoCtl; DocNoFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "DKW Log";
                    begin
                        Log.Add('validate doc');
                    end;
                }
                field(DateCtl; PostingDateFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "DKW Log";
                    begin
                        Log.Add('validate date');
                    end;
                }
                field(SourceCtl; SourceName)
                {
                    ApplicationArea = All;
                    Enabled = SourceEnable;

                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        exit(false);
                    end;
                }
            }
            repeater(Lines)
            {
                Editable = false;
                field(TableCtl; Rec."Table Name") { ApplicationArea = All; }
                field(CountCtl; Rec."No. of Records")
                {
                    ApplicationArea = All;

                    trigger OnDrillDown()
                    var
                        Log: Codeunit "DKW Log";
                    begin
                        Log.Add('drill');
                    end;
                }
            }
        }
    }

    var
        DocNoFilter: Text;
        PostingDateFilter: Text;
        SourceName: Text[100];
        SourceEnable: Boolean;
        HeldRec: Variant;
        PageCaptionLbl: Label 'Find - %1';

    procedure SetDoc(PostingDate: Date; DocNo: Code[20])
    begin
        DocNoFilter := DocNo;
        PostingDateFilter := Format(PostingDate);
    end;

    procedure SetRec(SourceRecVar: Variant)
    begin
        HeldRec := SourceRecVar;
    end;

    trigger OnInit()
    begin
        SourceEnable := true;
        OnAfterOnInit(Rec);
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "DKW Log";
        i: Integer;
    begin
        Log.Add('OnOpenPage doc=' + DocNoFilter);
        for i := 1 to Log.RowsWanted() do begin
            Rec.Init();
            Rec."Entry No." := i;
            Rec."Table Name" := 'T' + Format(i);
            Rec."No. of Records" := i * 2;
            Rec.Insert();
        end;
    end;

    local procedure GetCaptionText(): Text
    begin
        if Rec."Table Name" <> '' then
            exit(StrSubstNo(PageCaptionLbl, Rec."Table Name"));
        exit('');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterOnInit(var Entry: Record "DKW Entry")
    begin
    end;
}

page 82809 "DKW Nav Plain"
{
    PageType = Worksheet;
    SourceTable = "DKW Entry";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    SaveValues = true;
    AdditionalSearchTerms = 'find,search';
    Caption = 'DKW Nav Plain';
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(SearchBy)
            {
                field(DocNoCtl; DocNoFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "DKW Log";
                    begin
                        Log.Add('validate doc');
                    end;
                }
                field(DateCtl; PostingDateFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "DKW Log";
                    begin
                        Log.Add('validate date');
                    end;
                }
                field(SourceCtl; SourceName)
                {
                    ApplicationArea = All;
                    Enabled = SourceEnable;

                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        exit(false);
                    end;
                }
            }
            repeater(Lines)
            {
                Editable = false;
                field(TableCtl; Rec."Table Name") { ApplicationArea = All; }
                field(CountCtl; Rec."No. of Records")
                {
                    ApplicationArea = All;

                    trigger OnDrillDown()
                    var
                        Log: Codeunit "DKW Log";
                    begin
                        Log.Add('drill');
                    end;
                }
            }
        }
    }

    var
        DocNoFilter: Text;
        PostingDateFilter: Text;
        SourceName: Text[100];
        SourceEnable: Boolean;
        HeldRec: Variant;

    procedure SetDoc(PostingDate: Date; DocNo: Code[20])
    begin
        DocNoFilter := DocNo;
        PostingDateFilter := Format(PostingDate);
    end;

    procedure SetRec(SourceRecVar: Variant)
    begin
        HeldRec := SourceRecVar;
    end;

    trigger OnInit()
    begin
        SourceEnable := true;
        OnAfterOnInit(Rec);
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "DKW Log";
        i: Integer;
    begin
        Log.Add('OnOpenPage doc=' + DocNoFilter);
        for i := 1 to Log.RowsWanted() do begin
            Rec.Init();
            Rec."Entry No." := i;
            Rec."Table Name" := 'T' + Format(i);
            Rec."No. of Records" := i * 2;
            Rec.Insert();
        end;
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAfterOnInit(var Entry: Record "DKW Entry")
    begin
    end;
}

page 82810 "DKW Prom Pure"
{
    PageType = Worksheet;
    SourceTable = "DKW Entry";
    SourceTableTemporary = true;
    SourceTableView = sorting("Ship Date");
    InsertAllowed = false;
    RefreshOnActivate = true;
    Caption = 'DKW Prom Pure';
    DataCaptionExpression = Mgt.GetCaption();
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(DateCtl; Rec."Ship Date") { ApplicationArea = All; Editable = false; }
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    AddRow(2, 20300103D, 4);
                    AddRow(3, 20300101D, 5);
                    Calculated := true;
                end;
            }
            action(Accept)
            {
                ApplicationArea = All;
                Enabled = AcceptEnable;

                trigger OnAction()
                begin
                    Accepted := true;
                    CurrPage.Close();
                end;
            }
        }
    }

    var
        Mgt: Codeunit "DKW Mgt";
        SrcType: Enum "DKW Src Type";
        Accepted: Boolean;
        Calculated: Boolean;
        AcceptEnable: Boolean;

    procedure SetSource(NewSrcType: Enum "DKW Src Type")
    begin
        SrcType := NewSrcType;
    end;

    trigger OnInit()
    begin
        AcceptEnable := true;
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "DKW Log";
    begin
        Log.Add('OnOpenPage');
        Calculated := false;
        Accepted := false;
        if Rec.GetFilter("Src ID") <> '' then
            OnOpenPageOnSetSource(Rec, SrcType, Mgt);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "DKW Log";
    begin
        Log.Add('OnClosePage accepted=' + Format(Accepted) + ' calc=' + Format(Calculated));
        if not Accepted then
            Mgt.Cancel();
    end;

    local procedure AddRow(EntryNo: Integer; ShipDate: Date; NewQty: Decimal)
    begin
        Rec.Init();
        Rec."Entry No." := EntryNo;
        Rec."Src Type" := Rec.GetRangeMin("Src Type");
        Rec."Src ID" := Rec.GetRangeMin("Src ID");
        Rec."Src Line" := Rec.GetRangeMin("Src Line");
        Rec."Ship Date" := ShipDate;
        Rec.Qty := NewQty;
        Rec.Insert();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnOpenPageOnSetSource(var Entry: Record "DKW Entry"; var NewSrcType: Enum "DKW Src Type"; var NewMgt: Codeunit "DKW Mgt")
    begin
    end;
}

page 82811 "DKW Prom Plain"
{
    PageType = Worksheet;
    SourceTable = "DKW Entry";
    SourceTableTemporary = true;
    SourceTableView = sorting("Ship Date");
    InsertAllowed = false;
    RefreshOnActivate = true;
    Caption = 'DKW Prom Plain';
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(DateCtl; Rec."Ship Date") { ApplicationArea = All; Editable = false; }
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Calc)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    AddRow(2, 20300103D, 4);
                    AddRow(3, 20300101D, 5);
                    Calculated := true;
                end;
            }
            action(Accept)
            {
                ApplicationArea = All;
                Enabled = AcceptEnable;

                trigger OnAction()
                begin
                    Accepted := true;
                    CurrPage.Close();
                end;
            }
        }
    }

    var
        Mgt: Codeunit "DKW Mgt";
        SrcType: Enum "DKW Src Type";
        Accepted: Boolean;
        Calculated: Boolean;
        AcceptEnable: Boolean;

    procedure SetSource(NewSrcType: Enum "DKW Src Type")
    begin
        SrcType := NewSrcType;
    end;

    trigger OnInit()
    begin
        AcceptEnable := true;
    end;

    trigger OnOpenPage()
    var
        Log: Codeunit "DKW Log";
    begin
        Log.Add('OnOpenPage');
        Calculated := false;
        Accepted := false;
        if Rec.GetFilter("Src ID") <> '' then
            OnOpenPageOnSetSource(Rec, SrcType, Mgt);
    end;

    trigger OnClosePage()
    var
        Log: Codeunit "DKW Log";
    begin
        Log.Add('OnClosePage accepted=' + Format(Accepted) + ' calc=' + Format(Calculated));
        if not Accepted then
            Mgt.Cancel();
    end;

    local procedure AddRow(EntryNo: Integer; ShipDate: Date; NewQty: Decimal)
    begin
        Rec.Init();
        Rec."Entry No." := EntryNo;
        Rec."Src Type" := Rec.GetRangeMin("Src Type");
        Rec."Src ID" := Rec.GetRangeMin("Src ID");
        Rec."Src Line" := Rec.GetRangeMin("Src Line");
        Rec."Ship Date" := ShipDate;
        Rec.Qty := NewQty;
        Rec.Insert();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnOpenPageOnSetSource(var Entry: Record "DKW Entry"; var NewSrcType: Enum "DKW Src Type"; var NewMgt: Codeunit "DKW Mgt")
    begin
    end;
}

page 82812 "DKW Doc"
{
    PageType = Document;
    SourceTable = "DKW Header";
    Caption = 'DKW Doc';
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "DKW Doc Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }
}

page 82813 "DKW Doc Lines"
{
    PageType = ListPart;
    SourceTable = "DKW Line";
    Caption = 'DKW Doc Lines';

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PromisePure)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    View: Record "DKW Entry" temporary;
                    PromPage: Page "DKW Prom Pure";
                begin
                    View.SetRange("Src Type", View."Src Type"::Sales);
                    View.SetRange("Src ID", Rec."Doc No.");
                    View.SetRange("Src Line", Rec."Line No.");
                    PromPage.SetSource(View."Src Type"::Sales);
                    PromPage.SetTableView(View);
                    PromPage.RunModal();
                end;
            }
            action(PromisePlain)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    View: Record "DKW Entry" temporary;
                    PromPage: Page "DKW Prom Plain";
                begin
                    View.SetRange("Src Type", View."Src Type"::Sales);
                    View.SetRange("Src ID", Rec."Doc No.");
                    View.SetRange("Src Line", Rec."Line No.");
                    PromPage.SetSource(View."Src Type"::Sales);
                    PromPage.SetTableView(View);
                    PromPage.RunModal();
                end;
            }
        }
    }
}

codeunit 82814 "DKW Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "DKW Log";
        Reads: Text;
        ReadCaption: Boolean;

    local procedure NavHeader(var Header: Record "DKW Header")
    begin
        Header.DeleteAll();
        Header.Init();
        Header."No." := 'DOC1';
        Header."Posting Date" := 20300105D;
        Header.Insert();
    end;

    local procedure NavRowsPure(Rows: Integer; WithCaption: Boolean): Text
    var
        Result: Text;
        Header: Record "DKW Header";
        P: TestPage "DKW Nav Pure";
        Names: Text;
    begin
        NavHeader(Header);
        Log.Wipe(Rows, true);
        P.Trap();
        Header.NavigatePure();
        Log.Add('after run');
        Result += 'doc=' + P.DocNoCtl.Value + ' # ';
        Result += 'date=' + P.DateCtl.Value + ' # ';
        Result += 'source enabled=' + Format(P.SourceCtl.Enabled()) + ' # ';
        if P.First() then
            repeat
                Names += P.TableCtl.Value + '/' + P.CountCtl.Value + ';';
            until not P.Next();
        Result += 'rows=' + Names + ' # ';
        if WithCaption then
            Result += 'caption=' + P.Caption() + ' # ';
        Result += 'log=' + Log.Joined() + ' # ';
        P.Close();
        Result += 'log after close=' + Log.Joined() + ' # ';
        exit(Result);
    end;

    local procedure NavRowsPlain(Rows: Integer): Text
    var
        Result: Text;
        Header: Record "DKW Header";
        P: TestPage "DKW Nav Plain";
        Names: Text;
    begin
        NavHeader(Header);
        Log.Wipe(Rows, false);
        P.Trap();
        Header.NavigatePlain();
        Log.Add('after run');
        Result += 'doc=' + P.DocNoCtl.Value + ' # ';
        Result += 'date=' + P.DateCtl.Value + ' # ';
        Result += 'source enabled=' + Format(P.SourceCtl.Enabled()) + ' # ';
        if P.First() then
            repeat
                Names += P.TableCtl.Value + '/' + P.CountCtl.Value + ';';
            until not P.Next();
        Result += 'rows=' + Names + ' # ';
        Result += 'log=' + Log.Joined() + ' # ';
        P.Close();
        Result += 'log after close=' + Log.Joined() + ' # ';
        exit(Result);
    end;

    [Test]
    procedure Nav_Pure_Rows0()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPure(0, false));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows= # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Plain_Rows0()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPlain(0));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows= # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Pure_Rows1()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPure(1, false));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Plain_Rows1()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPlain(1));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Pure_Rows2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPure(2, false));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Plain_Rows2()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPlain(2));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Pure_Rows3()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPure(3, false));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Plain_Rows3()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPlain(3));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Pure_Rows4()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPure(4, false));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6;T4/8; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Plain_Rows4()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPlain(4));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6;T4/8; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Pure_Rows5()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPure(5, false));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6;T4/8;T5/10; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Plain_Rows5()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPlain(5));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6;T4/8;T5/10; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Pure_Rows6()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPure(6, false));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6;T4/8;T5/10;T6/12; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Plain_Rows6()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPlain(6));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6;T4/8;T5/10;T6/12; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Pure_Rows7()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPure(7, false));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6;T4/8;T5/10;T6/12;T7/14; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Plain_Rows7()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPlain(7));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6;T4/8;T5/10;T6/12;T7/14; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Pure_Rows8()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPure(8, false));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6;T4/8;T5/10;T6/12;T7/14;T8/16; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Plain_Rows8()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPlain(8));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6;T4/8;T5/10;T6/12;T7/14;T8/16; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Pure_Rows9()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPure(9, false));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6;T4/8;T5/10;T6/12;T7/14;T8/16;T9/18; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Plain_Rows9()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPlain(9));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6;T4/8;T5/10;T6/12;T7/14;T8/16;T9/18; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Pure_Rows10()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPure(10, false));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6;T4/8;T5/10;T6/12;T7/14;T8/16;T9/18;T10/20; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Plain_Rows10()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPlain(10));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6;T4/8;T5/10;T6/12;T7/14;T8/16;T9/18;T10/20; # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Pure_Rows3_Caption()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPure(3, true));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows=T1/2;T2/4;T3/6; # caption=DKW Nav Pure - Find - T3 # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    [Test]
    procedure Nav_Pure_Rows0_Caption()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('reads', NavRowsPure(0, true));
        Observer.Expect('reads', 'doc=DOC1 # date=01/05/30 # source enabled=Yes # rows= # caption=DKW Nav Pure # log=OnOpenPage doc=DOC1 | after run # log after close=OnOpenPage doc=DOC1 | after run # ');
        Observer.Verify();
    end;

    local procedure PromDoc()
    var
        Header: Record "DKW Header";
        Line: Record "DKW Line";
    begin
        Header.DeleteAll();
        Line.DeleteAll();
        Header.Init();
        Header."No." := 'SO1';
        Header.Insert();
        Line.Init();
        Line."Doc No." := 'SO1';
        Line."Line No." := 10000;
        Line.Qty := 9;
        Line.Insert();
    end;

    [Test]
    [HandlerFunctions('HPromPure')]
    procedure Prom_Pure_Modal()
    var
        Observer: Codeunit "Probe Observer";
        Doc: TestPage "DKW Doc";
    begin
        PromDoc();
        Log.Wipe(0, true);
        Reads := '';
        ReadCaption := false;
        Doc.OpenView();
        Doc.Filter.SetFilter("No.", 'SO1');
        Doc.Lines.PromisePure.Invoke();
        Log.Add('after run');
        Observer.Observe('reads', Reads);
        Observer.Observe('log', Log.Joined());
        Observer.Observe('doc no', Doc.NoCtl.Value);
        Doc.Close();
        Observer.Expect('reads', '1/1/2030/5.00;1/2/2030/9.00;1/3/2030/4.00; srcid=SO1 accept=Yes');
        Observer.Expect('log', 'OnOpenPage | H0 | H1 | OnClosePage accepted=Yes calc=Yes | after run');
        Observer.Expect('doc no', 'SO1');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HPromPlain')]
    procedure Prom_Plain_Modal()
    var
        Observer: Codeunit "Probe Observer";
        Doc: TestPage "DKW Doc";
    begin
        PromDoc();
        Log.Wipe(0, false);
        Reads := '';
        ReadCaption := false;
        Doc.OpenView();
        Doc.Filter.SetFilter("No.", 'SO1');
        Doc.Lines.PromisePlain.Invoke();
        Log.Add('after run');
        Observer.Observe('reads', Reads);
        Observer.Observe('log', Log.Joined());
        Observer.Observe('doc no', Doc.NoCtl.Value);
        Doc.Close();
        Observer.Expect('reads', '1/1/2030/5.00;1/2/2030/9.00;1/3/2030/4.00; srcid=SO1 accept=Yes');
        Observer.Expect('log', 'OnOpenPage | H0 | H1 | OnClosePage accepted=Yes calc=Yes | after run');
        Observer.Expect('doc no', 'SO1');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('HPromPure')]
    procedure Prom_Pure_Modal_Caption()
    var
        Observer: Codeunit "Probe Observer";
        Doc: TestPage "DKW Doc";
    begin
        PromDoc();
        Log.Wipe(0, true);
        Reads := '';
        ReadCaption := true;
        Doc.OpenView();
        Doc.Filter.SetFilter("No.", 'SO1');
        Doc.Lines.PromisePure.Invoke();
        Log.Add('after run');
        Observer.Observe('reads', Reads);
        Observer.Observe('log', Log.Joined());
        Doc.Close();
        Observer.Expect('reads', '1/1/2030/5.00;1/2/2030/9.00;1/3/2030/4.00; srcid=SO1 accept=Yes cap=DKW Prom Pure - Order SO1');
        Observer.Expect('log', 'OnOpenPage | H0 | H1 | OnClosePage accepted=Yes calc=Yes | after run');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure HPromPure(var P: TestPage "DKW Prom Pure")
    begin
        Log.Add('H0');
        P.Calc.Invoke();
        if P.First() then
            repeat
                Reads += P.DateCtl.Value + '/' + P.QtyCtl.Value + ';';
            until not P.Next();
        Reads += ' srcid=' + P.Filter.GetFilter("Src ID") + ' accept=' + Format(P.Accept.Enabled());
        if ReadCaption then
            Reads += ' cap=' + P.Caption();
        Log.Add('H1');
        P.Accept.Invoke();
    end;

    [ModalPageHandler]
    procedure HPromPlain(var P: TestPage "DKW Prom Plain")
    begin
        Log.Add('H0');
        P.Calc.Invoke();
        if P.First() then
            repeat
                Reads += P.DateCtl.Value + '/' + P.QtyCtl.Value + ';';
            until not P.Next();
        Reads += ' srcid=' + P.Filter.GetFilter("Src ID") + ' accept=' + Format(P.Accept.Enabled());
        if ReadCaption then
            Reads += ' cap=' + P.Caption();
        Log.Add('H1');
        P.Accept.Invoke();
    end;
}
