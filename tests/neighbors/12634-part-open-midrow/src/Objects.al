table 54000 "NB34 Head" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { } } }
table 54001 "NB34 Row" { fields { field(1; "Line No."; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; "Line No.") { } } }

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
