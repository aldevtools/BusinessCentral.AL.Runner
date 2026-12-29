//! `pages/part_find_again_at_open.rs` over non-probe pages: a Card opened with OpenView a second time in the session whose
//! unlinked ListPart on its first row received one `CurrPage.Update(false)` during the host's open row read reads the part
//! a second time.

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_builtins::value::Value;

const SRC: &str = r#"
codeunit 71200 "PF Log"
{
    SingleInstance = true;
    var
        Entries: Text;
        RowsMode: Integer;

    procedure Clear() begin Entries := ''; end;
    procedure Add(S: Text) begin Entries := Entries + S + ';'; end;
    procedure Dump(): Text begin exit(Entries); end;
    procedure SetMode(M: Integer) begin RowsMode := M; end;
    procedure Mode(): Integer begin exit(RowsMode); end;
}

table 71201 "PF Stored Host"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Title; Text[30]) { }
        field(3; Note; Text[30]) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

table 71202 "PF Part Row"
{
    fields
    {
        field(1; "Doc Code"; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Label; Text[20]) { }
    }
    keys { key(PK; "Doc Code", "Line No.") { Clustered = true; } }
}

page 71203 "PF FactBox"
{
    PageType = CardPart;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    layout { area(Content) { field(Title; Rec.Title) { ApplicationArea = All; } } }
}

page 71204 "PF Five Row Part"
{
    PageType = ListPart;
    SourceTable = "PF Part Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Label; Rec.Label) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "PF Log";
        TempLog: Codeunit "PF Temp Log";
        ListLog: Codeunit "PF List Log";
        InitLog: Codeunit "PF Init Log";
        AssignLog: Codeunit "PF Assign Log";
        DeleteAllLog: Codeunit "PF DeleteAll Log";

    trigger OnOpenPage()
    var
        I: Integer;
        Count: Integer;
    begin
        if Log.Mode() = 2 then
            exit;
        if Log.Mode() = 1 then
            Count := 25
        else
            Count := 5;
        for I := 1 to Count do begin
            Rec.Init();
            Rec."Doc Code" := 'H1';
            Rec."Line No." := I * 10;
            Rec.Label := 'L' + Format(I);
            Rec.Insert();
        end;
        if Log.Mode() = 1 then begin
            Rec."Line No." := 20;
            Rec.Find('=');
        end else
            Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Ok: Boolean;
    begin
        Ok := Rec.Find(Which);
        Log.Add('F:' + Which + '=' + Format(Ok));
        TempLog.Add();
        ListLog.Add();
        InitLog.Add();
        AssignLog.Add();
        DeleteAllLog.Add();
        exit(Ok);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."Line No."));
    end;

    procedure AskOnce()
    begin
        Log.Add('U');
        CurrPage.Update(false);
    end;

    procedure AskTwice()
    begin
        Log.Add('U1');
        CurrPage.Update(false);
        Log.Add('U2');
        CurrPage.Update(false);
    end;

    procedure AskSave()
    begin
        Log.Add('US');
        CurrPage.Update(true);
    end;
}

page 71205 "PF Linked Part"
{
    PageType = ListPart;
    SourceTable = "PF Part Row";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "PF Log";

    trigger OnFindRecord(Which: Text): Boolean
    var
        Ok: Boolean;
    begin
        Ok := Rec.Find(Which);
        Log.Add('LF:' + Which + '=' + Format(Ok));
        exit(Ok);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('LN:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('LR:' + Format(Rec."Line No."));
    end;

    procedure AskOnce()
    begin
        Log.Add('LU');
        CurrPage.Update(false);
    end;
}

// Non-probe Card over a stored table with OnOpenPage code, three fields and a FactBox, whose OnAfterGetRecord asks Update(false).
page 71206 "PF Card Stored"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            field(Title; Rec.Title) { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            part(Lines; "PF Five Row Part") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(FB; "PF FactBox")
            {
                ApplicationArea = All;
                SubPageLink = Code = field(Code);
            }
        }
    }

    trigger OnOpenPage()
    begin
        OpenRan := true;
    end;

    trigger OnAfterGetRecord()
    begin
        if OpenRan then
            CurrPage.Lines.Page.AskOnce();
    end;

    var
        OpenRan: Boolean;
}

page 71208 "PF Card Linked"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PF Linked Part")
            {
                ApplicationArea = All;
                SubPageLink = "Doc Code" = field(Code);
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskOnce();
    end;
}

page 71209 "PF List Host"
{
    PageType = List;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Code; Rec.Code) { ApplicationArea = All; } }
            part(Lines; "PF Five Row Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskOnce();
    end;
}

page 71210 "PF Card Two Asks"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PF Five Row Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskTwice();
    end;
}

page 71211 "PF Card Save Ask"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PF Five Row Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskSave();
    end;
}

page 71213 "PF Curr Part"
{
    PageType = ListPart;
    SourceTable = "PF Part Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Label; Rec.Label) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "PF Log";

    trigger OnOpenPage()
    var
        I: Integer;
        Count: Integer;
    begin
        if Log.Mode() = 2 then
            exit;
        if Log.Mode() = 1 then
            Count := 25
        else
            Count := 5;
        for I := 1 to Count do begin
            Rec.Init();
            Rec."Doc Code" := 'H1';
            Rec."Line No." := I * 10;
            Rec.Label := 'L' + Format(I);
            Rec.Insert();
        end;
        if Log.Mode() = 1 then begin
            Rec."Line No." := 20;
            Rec.Find('=');
        end else
            Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Ok: Boolean;
    begin
        Ok := Rec.Find(Which);
        Log.Add('F:' + Which + '=' + Format(Ok));
        exit(Ok);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."Line No."));
    end;

    procedure AskOnce()
    begin
        Log.Add('U');
        CurrPage.Update(false);
    end;

    procedure AskTwice()
    begin
        Log.Add('U1');
        CurrPage.Update(false);
        Log.Add('U2');
        CurrPage.Update(false);
    end;

    procedure AskSave()
    begin
        Log.Add('US');
        CurrPage.Update(true);
    end;
}

page 71214 "PF Many Part"
{
    PageType = ListPart;
    SourceTable = "PF Part Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Label; Rec.Label) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "PF Log";

    trigger OnOpenPage()
    var
        I: Integer;
        Count: Integer;
    begin
        if Log.Mode() = 2 then
            exit;
        if Log.Mode() = 1 then
            Count := 25
        else
            Count := 25;
        for I := 1 to Count do begin
            Rec.Init();
            Rec."Doc Code" := 'H1';
            Rec."Line No." := I * 10;
            Rec.Label := 'L' + Format(I);
            Rec.Insert();
        end;
        if Log.Mode() = 1 then begin
            Rec."Line No." := 20;
            Rec.Find('=');
        end else
            Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Ok: Boolean;
    begin
        Ok := Rec.Find(Which);
        Log.Add('F:' + Which + '=' + Format(Ok));
        exit(Ok);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."Line No."));
    end;

    procedure AskOnce()
    begin
        Log.Add('U');
        CurrPage.Update(false);
    end;

    procedure AskTwice()
    begin
        Log.Add('U1');
        CurrPage.Update(false);
        Log.Add('U2');
        CurrPage.Update(false);
    end;

    procedure AskSave()
    begin
        Log.Add('US');
        CurrPage.Update(true);
    end;
}

page 71215 "PF Find Once Part"
{
    PageType = ListPart;
    SourceTable = "PF Part Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Label; Rec.Label) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "PF Log";

    trigger OnOpenPage()
    var
        I: Integer;
        Count: Integer;
    begin
        if Log.Mode() = 2 then
            exit;
        if Log.Mode() = 1 then
            Count := 25
        else
            Count := 5;
        for I := 1 to Count do begin
            Rec.Init();
            Rec."Doc Code" := 'H1';
            Rec."Line No." := I * 10;
            Rec.Label := 'L' + Format(I);
            Rec.Insert();
        end;
        if Log.Mode() = 1 then begin
            Rec."Line No." := 20;
            Rec.Find('=');
        end else
            Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Ok: Boolean;
    begin
        Ok := false;
        if Which <> '=>' then
            Ok := Rec.Find(Which);
        Log.Add('F:' + Which + '=' + Format(Ok));
        exit(Ok);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."Line No."));
    end;

    procedure AskOnce()
    begin
        Log.Add('U');
        CurrPage.Update(false);
    end;

    procedure AskTwice()
    begin
        Log.Add('U1');
        CurrPage.Update(false);
        Log.Add('U2');
        CurrPage.Update(false);
    end;

    procedure AskSave()
    begin
        Log.Add('US');
        CurrPage.Update(true);
    end;
}

page 71216 "PF Card Curr"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PF Curr Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskOnce();
    end;
}

page 71217 "PF Card Many"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PF Many Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskOnce();
    end;
}

page 71218 "PF Card Find Once"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PF Find Once Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskOnce();
    end;
}

page 71219 "PF Card FactBox List"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(Lines; "PF Five Row Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskOnce();
    end;
}

page 71220 "PF Card Two Parts"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PF Five Row Part") { ApplicationArea = All; }
            part(More; "PF Five Row Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskOnce();
        CurrPage.More.Page.AskOnce();
    end;
}

page 71223 "PF Ext Part"
{
    PageType = ListPart;
    SourceTable = "PF Part Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Label; Rec.Label) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "PF Log";

    trigger OnOpenPage()
    var
        I: Integer;
        Count: Integer;
    begin
        if Log.Mode() = 2 then
            exit;
        if Log.Mode() = 1 then
            Count := 25
        else
            Count := 5;
        for I := 1 to Count do begin
            Rec.Init();
            Rec."Doc Code" := 'H1';
            Rec."Line No." := I * 10;
            Rec.Label := 'L' + Format(I);
            Rec.Insert();
        end;
        if Log.Mode() = 1 then begin
            Rec."Line No." := 20;
            Rec.Find('=');
        end else
            Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Ok: Boolean;
    begin
        Ok := Rec.Find(Which);
        Log.Add('F:' + Which + '=' + Format(Ok));
        exit(Ok);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('N:' + Format(Steps) + '=' + Format(Moved));
        exit(Moved);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Format(Rec."Line No."));
    end;

    procedure AskOnce()
    begin
        Log.Add('U');
        CurrPage.Update(false);
    end;

    procedure AskTwice()
    begin
        Log.Add('U1');
        CurrPage.Update(false);
        Log.Add('U2');
        CurrPage.Update(false);
    end;

    procedure AskSave()
    begin
        Log.Add('US');
        CurrPage.Update(true);
    end;
}

pageextension 71224 "PF Ext Part Curr" extends "PF Ext Part"
{
    trigger OnAfterGetCurrRecord()
    begin
    end;
}

page 71225 "PF Card Ext"
{
    PageType = Card;
    SourceTable = "PF Stored Host";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "PF Ext Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.AskOnce();
    end;
}

codeunit 71226 "PF Other"
{
    SingleInstance = true;
    var
        Kept: Integer;

    procedure Put() begin Kept := 7; end;
    procedure Get(): Integer begin exit(Kept); end;
}

table 71227 "PF Entry"
{
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 71228 "PF Temp Log"
{
    SingleInstance = true;
    var
        Entry: Record "PF Entry" temporary;

    procedure Add() begin Entry.Init(); Entry."No." += 1; Entry.Insert(); end;
    procedure Total(): Integer begin exit(Entry.Count()); end;
}

codeunit 71229 "PF List Log"
{
    SingleInstance = true;
    var
        Entries: List of [Integer];

    procedure Add() begin Entries.Add(1); end;
    procedure Total(): Integer begin exit(Entries.Count()); end;
}

codeunit 71230 "PF Init Log"
{
    SingleInstance = true;
    var
        Entry: Record "PF Entry" temporary;

    procedure Add() begin Entry.Init(); end;
    procedure Total(): Integer begin exit(Entry.Count()); end;
}

codeunit 71231 "PF Assign Log"
{
    SingleInstance = true;
    var
        Entry: Record "PF Entry" temporary;

    procedure Add() begin Entry."No." := 5; end;
    procedure Total(): Integer begin exit(Entry.Count()); end;
}

codeunit 71232 "PF DeleteAll Log"
{
    SingleInstance = true;
    var
        Entry: Record "PF Entry" temporary;

    procedure Add() begin Entry.DeleteAll(); end;
    procedure Total(): Integer begin exit(Entry.Count()); end;
}

codeunit 71212 "PF Runner"
{
    local procedure SeedOne()
    var
        H: Record "PF Stored Host";
        L: Record "PF Part Row";
        Log: Codeunit "PF Log";
    begin
        H.DeleteAll();
        L.DeleteAll();
        H.Init(); H.Code := 'H1'; H.Title := 'One'; H.Note := 'N1'; H.Insert();
        Log.SetMode(0);
        Log.Clear();
    end;

    local procedure SeedTwo()
    var
        H: Record "PF Stored Host";
        Log: Codeunit "PF Log";
    begin
        H.DeleteAll();
        H.Init(); H.Code := 'H1'; H.Title := 'One'; H.Insert();
        H.Init(); H.Code := 'H2'; H.Title := 'Two'; H.Insert();
        Log.SetMode(0);
        Log.Clear();
    end;

    procedure CardStored_ColdAndWarm(): Text
    var
        C: TestPage "PF Card Stored";
        Log: Codeunit "PF Log";
        Cold: Text;
        Warm: Text;
    begin
        SeedOne();
        C.OpenView();
        Cold := Log.Dump();
        C.Close();
        Log.Clear();
        C.OpenView();
        Warm := Log.Dump();
        C.Close();
        exit(Cold + '|' + Warm);
    end;

    procedure LinkedPart_Reopen(): Text
    var
        C: TestPage "PF Card Linked";
        L: Record "PF Part Row";
        Log: Codeunit "PF Log";
    begin
        SeedOne();
        L.Init(); L."Doc Code" := 'H1'; L."Line No." := 10; L.Insert();
        L.Init(); L."Doc Code" := 'H1'; L."Line No." := 20; L.Insert();
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        C.Close();
        exit(Log.Dump());
    end;

    procedure ListHost_Reopen(): Text
    var
        P: TestPage "PF List Host";
        Log: Codeunit "PF Log";
    begin
        SeedOne();
        P.OpenView();
        P.Close();
        Log.Clear();
        P.OpenView();
        P.Close();
        exit(Log.Dump());
    end;

    procedure TwoAsks_Reopen(): Text
    var
        C: TestPage "PF Card Two Asks";
        Log: Codeunit "PF Log";
    begin
        SeedOne();
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        C.Close();
        exit(Log.Dump());
    end;

    procedure SaveAsk_Reopen(): Text
    var
        C: TestPage "PF Card Save Ask";
        Log: Codeunit "PF Log";
    begin
        SeedOne();
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        C.Close();
        exit(Log.Dump());
    end;

    procedure PartNotOnFirstRow_Reopen(): Text
    var
        C: TestPage "PF Card Stored";
        Log: Codeunit "PF Log";
    begin
        SeedOne();
        Log.SetMode(1);
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        C.Close();
        exit(Log.Dump());
    end;

    procedure EmptyPart_Reopen(): Text
    var
        C: TestPage "PF Card Stored";
        Log: Codeunit "PF Log";
    begin
        SeedOne();
        Log.SetMode(2);
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        C.Close();
        exit(Log.Dump());
    end;

    procedure CurrPart_Reopen(): Text
    var
        C: TestPage "PF Card Curr";
        Log: Codeunit "PF Log";
    begin
        SeedOne();
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        C.Close();
        exit(Log.Dump());
    end;

    procedure ManyRows_Reopen(): Text
    var
        C: TestPage "PF Card Many";
        Log: Codeunit "PF Log";
    begin
        SeedOne();
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        C.Close();
        exit(Log.Dump());
    end;

    procedure FindOnce_Reopen(): Text
    var
        C: TestPage "PF Card Find Once";
        Log: Codeunit "PF Log";
    begin
        SeedOne();
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        C.Close();
        exit(Log.Dump());
    end;

    procedure FactBoxList_Reopen(): Text
    var
        C: TestPage "PF Card FactBox List";
        Log: Codeunit "PF Log";
    begin
        SeedOne();
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        C.Close();
        exit(Log.Dump());
    end;

    procedure TwoParts_Reopen(): Text
    var
        C: TestPage "PF Card Two Parts";
        Log: Codeunit "PF Log";
    begin
        SeedOne();
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        C.Close();
        exit(Log.Dump());
    end;

    procedure AfterOpenEdit_Reopen(): Text
    var
        C: TestPage "PF Card Stored";
        Log: Codeunit "PF Log";
    begin
        SeedOne();
        C.OpenEdit();
        C.Close();
        Log.Clear();
        C.OpenView();
        C.Close();
        exit(Log.Dump());
    end;

    procedure ExtPart_Reopen(): Text
    var
        C: TestPage "PF Card Ext";
        Log: Codeunit "PF Log";
    begin
        SeedOne();
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        C.Close();
        exit(Log.Dump());
    end;

    procedure UntouchedSingle_Step1()
    var
        Other: Codeunit "PF Other";
    begin
        Other.Put();
        RetainedLog_Step1();
    end;

    procedure UntouchedSingle_Step2(): Text
    var
        Other: Codeunit "PF Other";
    begin
        exit(Format(Other.Get()));
    end;

    procedure TempLog_Read(): Integer
    var
        TempLog: Codeunit "PF Temp Log";
    begin
        exit(TempLog.Total());
    end;

    procedure ListLog_Read(): Integer
    var
        ListLog: Codeunit "PF List Log";
    begin
        exit(ListLog.Total());
    end;

    procedure InitLog_Read(): Integer
    var
        Log: Codeunit "PF Init Log";
    begin
        exit(Log.Total());
    end;

    procedure AssignLog_Read(): Integer
    var
        Log: Codeunit "PF Assign Log";
    begin
        exit(Log.Total());
    end;

    procedure DeleteAllLog_Read(): Integer
    var
        Log: Codeunit "PF DeleteAll Log";
    begin
        exit(Log.Total());
    end;

    procedure RetainedLog_Step1()
    var
        C: TestPage "PF Card Stored";
        Log: Codeunit "PF Log";
    begin
        SeedOne();
        C.OpenView();
        C.Close();
        Log.Clear();
        C.OpenView();
        C.Close();
    end;

    procedure RetainedLog_Step2(): Text
    var
        Log: Codeunit "PF Log";
    begin
        exit(Log.Dump());
    end;
}
"#;

const FIVE_ROW_BLOCK: &str = "F:=><=Yes;R:10;N:1=1;R:20;N:1=1;R:30;N:1=1;R:40;N:1=1;R:50;N:1=0;R:10;N:-1=0;";
const FIVE_ROW_SECOND: &str = "F:=>=Yes;R:10;N:1=1;R:20;N:1=1;R:30;N:1=1;R:40;N:1=1;R:50;N:1=0;R:10;N:-1=0;";

fn run_with_hits(proc_name: &str) -> (Result<Value, Signal>, bool) {
    assumptions::clear_hits();
    let r = al_testkit::run_in(SRC, "PF Runner", proc_name);
    let hit = assumptions::take_hits().contains(&Assumption::HostOpenReadPartFindsAgain);
    (r, hit)
}

#[test]
fn non_probe_card_with_factbox_and_five_row_part_reads_twice_on_reopen_only() {
    let (v, hit) = run_with_hits("CardStored_ColdAndWarm");
    let want = format!("U;{FIVE_ROW_BLOCK}|U;{FIVE_ROW_BLOCK}{FIVE_ROW_SECOND}");
    assert_eq!(al_testkit::text(v), want);
    assert!(hit);
}

#[test]
fn keep_main_for_linked_list_two_asks_update_true_and_second_row() {
    let (v, hit) = run_with_hits("LinkedPart_Reopen");
    assert_eq!(
        al_testkit::text(v),
        "LU;LF:=><=Yes;LR:10;LN:1=1;LR:20;LN:1=0;LR:10;LN:-1=0;"
    );
    assert!(!hit);

    let (v, hit) = run_with_hits("ListHost_Reopen");
    assert_eq!(al_testkit::text(v), format!("U;{FIVE_ROW_BLOCK}"));
    assert!(!hit);

    let (v, hit) = run_with_hits("TwoAsks_Reopen");
    assert_eq!(al_testkit::text(v), format!("U1;U2;{FIVE_ROW_BLOCK}"));
    assert!(!hit);

    let (v, hit) = run_with_hits("SaveAsk_Reopen");
    assert_eq!(al_testkit::text(v), format!("US;{FIVE_ROW_BLOCK}"));
    assert!(!hit);

    let (v, hit) = run_with_hits("PartNotOnFirstRow_Reopen");
    let s = al_testkit::text(v);
    assert!(s.starts_with("U;F:=><=Yes;R:20;"));
    assert_eq!(s.matches("F:=>=Yes;").count(), 0);
    assert!(!hit);

    let (v, hit) = run_with_hits("EmptyPart_Reopen");
    assert_eq!(al_testkit::text(v), "U;F:=><=No;");
    assert!(!hit);
}

// A part whose find answers no row the second time keeps its first read; the open does not fail.
#[test]
fn a_second_find_that_answers_no_row_keeps_the_first_read() {
    let (v, hit) = run_with_hits("FindOnce_Reopen");
    assert_eq!(al_testkit::text(v), format!("U;{FIVE_ROW_BLOCK}F:=>=No;"));
    assert!(hit);
}

#[test]
fn an_unmeasured_part_or_earlier_open_reads_once() {
    for proc_name in [
        "CurrPart_Reopen",
        "ExtPart_Reopen",
        "ManyRows_Reopen",
        "FactBoxList_Reopen",
        "TwoParts_Reopen",
        "AfterOpenEdit_Reopen",
    ] {
        let (v, hit) = run_with_hits(proc_name);
        let log = al_testkit::text(v);
        assert_eq!(log.matches("F:=>=").count(), 0, "{proc_name}: {log}");
        assert!(!hit, "{proc_name}");
    }
}

#[test]
fn retained_single_instance_log_carries_assumption_when_read_later() {
    let mut b = al_testkit::Built::from_source(SRC);
    assumptions::clear_hits();
    b.run_in("PF Runner", "RetainedLog_Step1").expect("step 1");
    assumptions::clear_hits();
    let v = b.run_in("PF Runner", "RetainedLog_Step2");
    let hit = assumptions::take_hits().contains(&Assumption::HostOpenReadPartFindsAgain);
    assert_eq!(al_testkit::text(v), format!("U;{FIVE_ROW_BLOCK}{FIVE_ROW_SECOND}"));
    assert!(hit);
}

#[test]
fn a_single_instance_the_second_read_does_not_write_carries_no_assumption() {
    let mut b = al_testkit::Built::from_source(SRC);
    b.run_in("PF Runner", "UntouchedSingle_Step1").expect("step 1");
    assumptions::clear_hits();
    let v = b.run_in("PF Runner", "UntouchedSingle_Step2");
    let hit = assumptions::take_hits().contains(&Assumption::HostOpenReadPartFindsAgain);
    assert_eq!(al_testkit::text(v), "7");
    assert!(!hit);
}

#[test]
fn a_single_instance_the_second_read_writes_in_place_keeps_the_assumption() {
    for read in [
        "TempLog_Read",
        "ListLog_Read",
        "InitLog_Read",
        "AssignLog_Read",
        "DeleteAllLog_Read",
    ] {
        let mut b = al_testkit::Built::from_source(SRC);
        b.run_in("PF Runner", "RetainedLog_Step1").expect("step 1");
        assumptions::clear_hits();
        b.run_in("PF Runner", read).expect("read");
        let hit = assumptions::take_hits().contains(&Assumption::HostOpenReadPartFindsAgain);
        assert!(hit, "{read}");
    }
}
