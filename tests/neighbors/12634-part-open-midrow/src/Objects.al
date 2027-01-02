table 54000 "NB34 Head" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { } } }
table 54001 "NB34 Row" { fields { field(1; "Line No."; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; "Line No.") { } key(ByQty; Qty) { } } }

codeunit 54000 "NB34 Setup"
{
    SingleInstance = true;
    var
        Rows: Integer;
        Pos: Integer;
        OnOpen: Boolean;

    procedure Set(NewRows: Integer; NewPos: Integer; NewOnOpen: Boolean)
    begin
        Rows := NewRows;
        Pos := NewPos;
        OnOpen := NewOnOpen;
    end;

    procedure RowCount(): Integer
    begin
        exit(Rows);
    end;

    procedure Position(): Integer
    begin
        exit(Pos);
    end;

    procedure FillOnOpen(): Boolean
    begin
        exit(OnOpen);
    end;
}

page 54001 "NB34 Lines"
{
    PageType = ListPart;
    SourceTable = "NB34 Row";
    SourceTableTemporary = true;

    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } field(Qty; Rec.Qty) { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    begin
    end;

    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
        LineNo: Integer;
    begin
        Rec.DeleteAll();
        for LineNo := 1 to Setup.RowCount() do begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        Rec.Get(Setup.Position());
    end;
}

page 54022 "NB34 Lines Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Lines") { } } }
    actions { area(Processing) { action(Shut) { trigger OnAction() begin CurrPage.Close(); end; } } }
    trigger OnOpenPage()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;

    trigger OnAfterGetRecord()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if not Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;
}

page 54002 "NB34 Card Part"
{
    PageType = CardPart;
    SourceTable = "NB34 Row";
    SourceTableTemporary = true;

    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    begin
    end;

    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
        LineNo: Integer;
    begin
        Rec.DeleteAll();
        for LineNo := 1 to Setup.RowCount() do begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        Rec.Get(Setup.Position());
    end;
}

page 54023 "NB34 Card Part Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Card Part") { } } }
    trigger OnOpenPage()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;

    trigger OnAfterGetRecord()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if not Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;
}

page 54003 "NB34 Find Only"
{
    PageType = ListPart;
    SourceTable = "NB34 Row";
    SourceTableTemporary = true;

    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnAfterGetRecord()
    begin
    end;

    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
        LineNo: Integer;
    begin
        Rec.DeleteAll();
        for LineNo := 1 to Setup.RowCount() do begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        Rec.Get(Setup.Position());
    end;
}

page 54024 "NB34 Find Only Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Find Only") { } } }
    trigger OnOpenPage()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;

    trigger OnAfterGetRecord()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if not Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;
}

page 54004 "NB34 Desc"
{
    PageType = ListPart;
    SourceTable = "NB34 Row";
    SourceTableTemporary = true;
    SourceTableView = sorting("Line No.") order(descending);

    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    begin
    end;

    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
        LineNo: Integer;
    begin
        Rec.DeleteAll();
        for LineNo := 1 to Setup.RowCount() do begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        Rec.Get(Setup.Position());
    end;
}

page 54025 "NB34 Desc Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Desc") { } } }
    trigger OnOpenPage()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;

    trigger OnAfterGetRecord()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if not Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;
}

page 54005 "NB34 Curr"
{
    PageType = ListPart;
    SourceTable = "NB34 Row";
    SourceTableTemporary = true;

    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    begin
    end;
    trigger OnAfterGetCurrRecord()
    begin
    end;

    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
        LineNo: Integer;
    begin
        Rec.DeleteAll();
        for LineNo := 1 to Setup.RowCount() do begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        Rec.Get(Setup.Position());
    end;
}

page 54026 "NB34 Curr Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Curr") { } } }
    trigger OnOpenPage()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;

    trigger OnAfterGetRecord()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if not Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;
}

page 54006 "NB34 Self"
{
    PageType = ListPart;
    SourceTable = "NB34 Row";
    SourceTableTemporary = true;

    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        Fill();
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    begin
    end;

    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
        LineNo: Integer;
    begin
        Rec.DeleteAll();
        for LineNo := 1 to Setup.RowCount() do begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        Rec.Get(Setup.Position());
    end;
}

page 54027 "NB34 Self Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Self") { } } }
}

page 54028 "NB34 Sheet Host"
{
    PageType = Worksheet;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Lines") { } } }
    trigger OnAfterGetRecord()
    begin
        CurrPage.P.Page.Fill();
    end;
}

page 54029 "NB34 Two Parts Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P0; "NB34 Lines") { } part(P1; "NB34 Lines") { } } }
    trigger OnAfterGetRecord()
    begin
        CurrPage.P0.Page.Fill(); CurrPage.P1.Page.Fill();
    end;
}

page 54030 "NB34 Three Parts Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P0; "NB34 Lines") { } part(P1; "NB34 Lines") { } part(P2; "NB34 Lines") { } } }
    trigger OnAfterGetRecord()
    begin
        CurrPage.P0.Page.Fill(); CurrPage.P1.Page.Fill(); CurrPage.P2.Page.Fill();
    end;
}

table 54002 "NB34 Blob Row" { fields { field(1; "Line No."; Integer) { } field(2; Qty; Integer) { } field(3; Note; Blob) { } } keys { key(PK; "Line No.") { } } }

page 54007 "NB34 No Row Trigger"
{
    PageType = ListPart;
    SourceTable = "NB34 Row";
    SourceTableTemporary = true;

    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } field(Qty; Rec.Qty) { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
        LineNo: Integer;
    begin
        Rec.DeleteAll();
        for LineNo := 1 to Setup.RowCount() do begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        Rec.Get(Setup.Position());
    end;
}

page 54031 "NB34 No Row Trigger Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 No Row Trigger") { } } }
    actions { area(Processing) { action(Shut) { trigger OnAction() begin CurrPage.Close(); end; } } }
    trigger OnOpenPage()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;

    trigger OnAfterGetRecord()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if not Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;
}

page 54008 "NB34 Blob Lines"
{
    PageType = ListPart;
    SourceTable = "NB34 Blob Row";
    SourceTableTemporary = true;

    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } field(Qty; Rec.Qty) { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    begin
    end;

    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
        LineNo: Integer;
    begin
        Rec.DeleteAll();
        for LineNo := 1 to Setup.RowCount() do begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        Rec.Get(Setup.Position());
    end;
}

page 54032 "NB34 Blob Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Blob Lines") { } } }
    actions { area(Processing) { action(Shut) { trigger OnAction() begin CurrPage.Close(); end; } } }
    trigger OnOpenPage()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;

    trigger OnAfterGetRecord()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if not Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;
}

page 54009 "NB34 Key Lines"
{
    PageType = ListPart;
    SourceTable = "NB34 Row";
    SourceTableTemporary = true;

    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } field(Qty; Rec.Qty) { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    begin
        if Rec."Line No." = 2 then
            Rec."Line No." := 20;
    end;

    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
        LineNo: Integer;
    begin
        Rec.DeleteAll();
        for LineNo := 1 to Setup.RowCount() do begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        Rec.Get(Setup.Position());
    end;
}

page 54033 "NB34 Key Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Key Lines") { } } }
    actions { area(Processing) { action(Shut) { trigger OnAction() begin CurrPage.Close(); end; } } }
    trigger OnOpenPage()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;

    trigger OnAfterGetRecord()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if not Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;
}

page 54010 "NB34 View Lines"
{
    PageType = ListPart;
    SourceTable = "NB34 Row";
    SourceTableTemporary = true;

    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } field(Qty; Rec.Qty) { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        if Steps < 0 then
            Rec.SetFilter("Line No.", '>0');
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    begin
    end;

    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
        LineNo: Integer;
    begin
        Rec.DeleteAll();
        for LineNo := 1 to Setup.RowCount() do begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        Rec.Get(Setup.Position());
    end;
}

page 54034 "NB34 View Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 View Lines") { } } }
    actions { area(Processing) { action(Shut) { trigger OnAction() begin CurrPage.Close(); end; } } }
    trigger OnOpenPage()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;

    trigger OnAfterGetRecord()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if not Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;
}

page 54011 "NB34 Hide Lines"
{
    PageType = ListPart;
    SourceTable = "NB34 Row";
    SourceTableTemporary = true;

    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } field(Qty; Rec.Qty) { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    begin
    end;

    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
        LineNo: Integer;
    begin
        Rec.DeleteAll();
        for LineNo := 1 to Setup.RowCount() do begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        Rec.Get(Setup.Position());
    end;
}

page 54035 "NB34 Hide Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } field(Toggle; Show) { } part(P; "NB34 Hide Lines") { Visible = Show; } } }
    actions { area(Processing) { action(Shut) { trigger OnAction() begin CurrPage.Close(); end; } } }
    var
        Show: Boolean;

    trigger OnInit()
    begin
        Show := true;
    end;

    trigger OnOpenPage()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;

    trigger OnAfterGetRecord()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if not Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;
}

page 54012 "NB34 Veto Lines"
{
    PageType = ListPart;
    SourceTable = "NB34 Row";
    SourceTableTemporary = true;

    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } field(Qty; Rec.Qty) { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    begin
    end;

    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
        LineNo: Integer;
    begin
        Rec.DeleteAll();
        for LineNo := 1 to Setup.RowCount() do begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        Rec.Get(Setup.Position());
    end;
}

page 54036 "NB34 Veto Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Veto Lines") { } } }
    actions { area(Processing) { action(Shut) { trigger OnAction() begin CurrPage.Close(); end; } } }
    var
        Vetoed: Boolean;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        if Vetoed then
            exit(true);
        Vetoed := true;
        exit(false);
    end;

    trigger OnOpenPage()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;

    trigger OnAfterGetRecord()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        if not Setup.FillOnOpen() then
            CurrPage.P.Page.Fill();
    end;
}

page 54013 "NB34 Stored Lines"
{
    PageType = ListPart;
    SourceTable = "NB34 Row";

    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } field(Qty; Rec.Qty) { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    begin
    end;

    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
    begin
        Rec.Get(Setup.Position());
    end;
}

page 54037 "NB34 Stored Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Stored Lines") { } } }
    trigger OnAfterGetRecord()
    begin
        CurrPage.P.Page.Fill();
    end;
}

page 54014 "NB34 Sorted Lines"
{
    PageType = ListPart;
    SourceTable = "NB34 Row";
    SourceTableTemporary = true;
    SourceTableView = sorting(Qty);

    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } field(Qty; Rec.Qty) { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    begin
    end;

    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
        LineNo: Integer;
    begin
        Rec.DeleteAll();
        for LineNo := 1 to Setup.RowCount() do begin
            Rec."Line No." := LineNo;
            Rec.Qty := LineNo * 3 mod 7;
            Rec.Insert();
        end;
        Rec.Get(Setup.Position());
    end;
}

page 54038 "NB34 Sorted Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Sorted Lines") { } } }
    trigger OnAfterGetRecord()
    begin
        CurrPage.P.Page.Fill();
    end;
}

page 54039 "NB34 Narrow Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Linked Lines") { SubPageView = where("Line No." = filter(2 .. 4)); } } }
    trigger OnAfterGetRecord()
    begin
        CurrPage.P.Page.Fill();
    end;
}

page 54041 "NB34 Provider Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Lines") { } part(Q; "NB34 Card Part") { Provider = P; SubPageLink = Qty = field(Qty); } } }
    trigger OnAfterGetRecord()
    begin
        CurrPage.P.Page.Fill();
    end;
}

page 54016 "NB34 Linked Lines"
{
    PageType = ListPart;
    SourceTable = "NB34 Row";
    SourceTableTemporary = true;

    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } field(Qty; Rec.Qty) { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    begin
    end;

    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
        LineNo: Integer;
    begin
        Rec.DeleteAll();
        for LineNo := 1 to Setup.RowCount() do begin
            Rec."Line No." := LineNo;
            Rec.Qty := LineNo * 3 mod 7;
            Rec.Insert();
        end;
        Rec.Get(Setup.Position());
    end;
}

page 54042 "NB34 Linked Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Linked Lines") { SubPageLink = "Line No." = filter(2 .. 4); } } }
    trigger OnAfterGetRecord()
    begin
        CurrPage.P.Page.Fill();
    end;
}

page 54043 "NB34 Provided Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Lines") { } part(Q; "NB34 Linked Lines") { Provider = P; SubPageLink = "Line No." = filter(2 .. 4); } } }
    trigger OnAfterGetRecord()
    begin
        CurrPage.P.Page.Fill();
        CurrPage.Q.Page.Fill();
    end;
}

report 54000 "NB34 Report"
{
    ProcessingOnly = true;
    dataset { dataitem(Head; "NB34 Head") { column(No; "No.") { } } }
    requestpage { layout { area(Content) { } } }
}

codeunit 54003 "NB34 Reads"
{
    SingleInstance = true;
    var
        Count: Integer;

    procedure Add()
    begin
        Count += 1;
    end;

    procedure Total(): Integer
    begin
        exit(Count);
    end;
}

page 54017 "NB34 Counted Lines"
{
    PageType = ListPart;
    SourceTable = "NB34 Row";
    SourceTableTemporary = true;
    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    var
        Reads: Codeunit "NB34 Reads";
    begin
        Reads.Add();
    end;

    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
        LineNo: Integer;
    begin
        Rec.DeleteAll();
        for LineNo := 1 to Setup.RowCount() do begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        Rec.Get(Setup.Position());
    end;
}

page 54044 "NB34 Counted Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Counted Lines") { } } }
    trigger OnAfterGetRecord()
    begin
        CurrPage.P.Page.Fill();
    end;
}

page 54018 "NB34 Filtering Lines"
{
    PageType = ListPart;
    SourceTable = "NB34 Row";
    SourceTableTemporary = true;
    layout { area(Content) { repeater(Rows) { field(LineNo; Rec."Line No.") { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        Rec.SetRange("Line No.", 1, 3);
        exit(Rec.Find(Which));
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
    trigger OnAfterGetRecord()
    var
        Reads: Codeunit "NB34 Reads";
    begin
        Reads.Add();
    end;

    procedure Fill()
    var
        Setup: Codeunit "NB34 Setup";
        LineNo: Integer;
    begin
        Rec.DeleteAll();
        for LineNo := 1 to Setup.RowCount() do begin
            Rec."Line No." := LineNo;
            Rec.Insert();
        end;
        Rec.Get(Setup.Position());
    end;
}

page 54045 "NB34 Filtering Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Filtering Lines") { } } }
    trigger OnAfterGetRecord()
    begin
        CurrPage.P.Page.Fill();
    end;
}

page 54046 "NB34 Outside Host"
{
    PageType = Card;
    SourceTable = "NB34 Head";
    layout { area(Content) { field(No; Rec."No.") { } part(P; "NB34 Counted Lines") { SubPageView = where("Line No." = filter(1 .. 3)); } } }
    trigger OnAfterGetRecord()
    begin
        CurrPage.P.Page.Fill();
    end;
}

