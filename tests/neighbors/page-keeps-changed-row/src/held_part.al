// The part of a Card on a held row at First and Last without another row (cells PSN_Edge_First, PSN_Edge_LastNN, PXN_Edge_First
// and PXN_Edge_LastNN of corpus PR 3198). "NB HP Host" and "NB HP Closed" are the cells' Card. Every page after them flips one fact.
// On every page the step reads the part as it does without a held row, also where BC leaves it unread (issue 13025).
codeunit 50131 "NB HP Work"
{
    SingleInstance = true;

    var
        Shared: Record "NB Row" temporary;

    procedure Fill(var Rec: Record "NB Row")
    var
        I: Integer;
    begin
        for I := 1 to 3 do begin
            Rec.Init();
            Rec."No." := I;
            Rec.Status := 'p' + Format(I);
            Rec.Insert();
        end;
        Rec.FindFirst();
    end;

    procedure Share(var Rec: Record "NB Row")
    begin
        Shared.Copy(Rec, true);
    end;

    procedure WriteShared()
    begin
        Shared.Get(2);
        Shared.Status := 'other';
        Shared.Modify();
    end;
}

page 50131 "NB HP Lines"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { } } } }
    var H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
    trigger OnAfterGetRecord() var L: Codeunit "NB Log"; begin L.Add('PR' + Format(Rec."No.")); end;
    trigger OnAfterGetCurrRecord() var L: Codeunit "NB Log"; begin L.Add('PC' + Format(Rec."No.")); end;
    procedure Touch() begin end;
}

page 50132 "NB HP Host"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
}

page 50133 "NB HP Closed"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    ModifyAllowed = false;
    InsertAllowed = false;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
}

page 50134 "NB HP Database"
{
    PageType = Card;
    SourceTable = "NB Row";
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Lines") { } } }
    var W: Codeunit "NB Work";
}

page 50135 "NB HP After Get"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
    trigger OnAfterGetRecord() var L: Codeunit "NB Log"; begin L.Add('HR' + Format(Rec."No.")); end;
}

page 50136 "NB HP Closed After Get"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    ModifyAllowed = false;
    InsertAllowed = false;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
    trigger OnAfterGetRecord() var L: Codeunit "NB Log"; begin L.Add('HR' + Format(Rec."No.")); end;
}

page 50137 "NB HP No Delete"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    DeleteAllowed = false;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
}

page 50138 "NB HP Extended"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
}

pageextension 50138 "NB HP Extension" extends "NB HP Extended"
{
    layout { addlast(Content) { field(Extra; Rec.Status) { ApplicationArea = All; } } }
}

page 50139 "NB HP Part Control"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Lines") { Editable = false; } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
}

page 50140 "NB HP Calls Part"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); CurrPage.Lines.Page.Touch(); end; } part(Lines; "NB HP Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
}

page 50141 "NB HP Database Lines"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { } } } }
    trigger OnAfterGetRecord() var L: Codeunit "NB Log"; begin L.Add('PR' + Format(Rec."No.")); end;
    trigger OnAfterGetCurrRecord() var L: Codeunit "NB Log"; begin L.Add('PC' + Format(Rec."No.")); end;
}

page 50142 "NB HP No Insert Lines"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { } } } }
    var H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
    trigger OnAfterGetRecord() var L: Codeunit "NB Log"; begin L.Add('PR' + Format(Rec."No.")); end;
    trigger OnAfterGetCurrRecord() var L: Codeunit "NB Log"; begin L.Add('PC' + Format(Rec."No.")); end;
}

page 50143 "NB HP Find Lines"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { } } } }
    var H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
    trigger OnAfterGetRecord() var L: Codeunit "NB Log"; begin L.Add('PR' + Format(Rec."No.")); end;
    trigger OnAfterGetCurrRecord() var L: Codeunit "NB Log"; begin L.Add('PC' + Format(Rec."No.")); end;
}

page 50144 "NB HP Counting Lines"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { } } } }
    var H: Codeunit "NB HP Work"; N: Integer;
    trigger OnOpenPage() begin H.Fill(Rec); end;
    trigger OnAfterGetRecord() var L: Codeunit "NB Log"; begin N += 1; L.Add('PR' + Format(N)); end;
    trigger OnAfterGetCurrRecord() var L: Codeunit "NB Log"; begin L.Add('PC' + Format(Rec."No.")); end;
}

page 50145 "NB HP Variable Lines"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { } field(Num; N) { } } } }
    var H: Codeunit "NB HP Work"; N: Integer;
    trigger OnOpenPage() begin H.Fill(Rec); end;
    trigger OnAfterGetRecord() var L: Codeunit "NB Log"; begin L.Add('PR' + Format(Rec."No.")); end;
    trigger OnAfterGetCurrRecord() var L: Codeunit "NB Log"; begin L.Add('PC' + Format(Rec."No.")); end;
}

table 50146 "NB HP Counted"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("NB Row"); }
    }
    keys { key(PK; "No.") { } }
}

page 50146 "NB HP Counted Lines"
{
    PageType = ListPart;
    SourceTable = "NB HP Counted";
    SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Cnt; Rec.Cnt) { } } } }
    trigger OnOpenPage() begin Rec."No." := 1; Rec.Insert(); end;
    trigger OnAfterGetRecord() var L: Codeunit "NB Log"; begin L.Add('PR' + Format(Rec."No.")); end;
    trigger OnAfterGetCurrRecord() var L: Codeunit "NB Log"; begin L.Add('PC' + Format(Rec."No.")); end;
}

page 50147 "NB HP Shared Lines"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { } } } }
    var H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); H.Share(Rec); end;
    trigger OnAfterGetRecord() var L: Codeunit "NB Log"; begin L.Add('PR' + Format(Rec."No.")); end;
    trigger OnAfterGetCurrRecord() var L: Codeunit "NB Log"; begin L.Add('PC' + Format(Rec."No.")); end;
}

page 50148 "NB HP Last Row Lines"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } field(Status; Rec.Status) { } } } }
    var H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); Rec.FindLast(); end;
    trigger OnAfterGetRecord() var L: Codeunit "NB Log"; begin L.Add('PR' + Format(Rec."No.")); end;
    trigger OnAfterGetCurrRecord() var L: Codeunit "NB Log"; begin L.Add('PC' + Format(Rec."No.")); end;
}

// The Cards below are the cells' Card, each with one of the flipped parts.
page 50149 "NB HP Over Database"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Database Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
}

page 50150 "NB HP Over No Insert"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP No Insert Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
}

page 50151 "NB HP Over Find"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Find Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
}

page 50152 "NB HP Over Counting"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Counting Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
}

page 50153 "NB HP Over Variable"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Variable Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
}

page 50154 "NB HP Over Counted"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Counted Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
}

page 50155 "NB HP Over Shared"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); H.WriteShared(); end; } part(Lines; "NB HP Shared Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
}

page 50156 "NB HP Over Last Row"
{
    PageType = Card;
    SourceTable = "NB Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Last Row Lines") { } } }
    var W: Codeunit "NB Work"; H: Codeunit "NB HP Work";
    trigger OnOpenPage() begin H.Fill(Rec); end;
}

// Parts the Card fills in its OnAfterGetRecord, over the database: without triggers (the clean passes of review round 13), and with
// both find triggers, with and without OnAfterGetRecord. The fill at the open leaves Rec on row AtOpen (0: no rows), every later fill on row 3.
codeunit 50157 "NB HP Fills"
{
    SingleInstance = true;

    var
        N: Integer;
        AtOpen: Integer;

    procedure Start(NewAtOpen: Integer)
    begin
        N := 0;
        AtOpen := NewAtOpen;
    end;

    procedure Fill(var Rec: Record "NB Quiet")
    var
        I: Integer;
        Pos: Integer;
    begin
        N += 1;
        Pos := 3;
        if N = 1 then
            Pos := AtOpen;
        Rec.DeleteAll();
        if Pos = 0 then
            exit;
        for I := 1 to 3 do begin
            Rec."No." := I;
            Rec.Insert();
        end;
        Rec.Get(Pos);
    end;
}

page 50157 "NB HP Plain Filled Lines"
{
    PageType = ListPart;
    SourceTable = "NB Quiet";
    SourceTableTemporary = true;
    InsertAllowed = false;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } } } }
    var F: Codeunit "NB HP Fills";
    procedure Fill() begin F.Fill(Rec); end;
}

page 50158 "NB HP Plain Filled"
{
    PageType = Card;
    SourceTable = "NB Row";
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Plain Filled Lines") { } } }
    var W: Codeunit "NB Work";
    trigger OnAfterGetRecord() begin CurrPage.Lines.Page.Fill(); end;
}

page 50159 "NB HP Plain Filled Closed"
{
    PageType = Card;
    SourceTable = "NB Row";
    ModifyAllowed = false;
    InsertAllowed = false;
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Plain Filled Lines") { } } }
    var W: Codeunit "NB Work";
    trigger OnAfterGetRecord() begin CurrPage.Lines.Page.Fill(); end;
}

page 50160 "NB HP Both Lines"
{
    PageType = ListPart;
    SourceTable = "NB Quiet";
    SourceTableTemporary = true;
    InsertAllowed = false;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } } } }
    var F: Codeunit "NB HP Fills";
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
    procedure Fill() begin F.Fill(Rec); end;
}

page 50161 "NB HP Both Filled"
{
    PageType = Card;
    SourceTable = "NB Row";
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Both Lines") { } } }
    var W: Codeunit "NB Work";
    trigger OnAfterGetRecord() begin CurrPage.Lines.Page.Fill(); end;
}

page 50162 "NB HP Both Get Lines"
{
    PageType = ListPart;
    SourceTable = "NB Quiet";
    SourceTableTemporary = true;
    InsertAllowed = false;
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } } } }
    var F: Codeunit "NB HP Fills";
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
    trigger OnAfterGetRecord() begin end;
    procedure Fill() begin F.Fill(Rec); end;
}

page 50163 "NB HP Both Get Filled"
{
    PageType = Card;
    SourceTable = "NB Row";
    layout { area(Content) { field(No; Rec."No.") { } field(DD; 'd') { trigger OnDrillDown() begin W.Change(Rec); end; } part(Lines; "NB HP Both Get Lines") { } } }
    var W: Codeunit "NB Work";
    trigger OnAfterGetRecord() begin CurrPage.Lines.Page.Fill(); end;
}
