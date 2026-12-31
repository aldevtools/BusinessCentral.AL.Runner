table 54600 "N31 Row"
{
    fields { field(1; "Entry No."; Integer) { } field(2; Name; Text[20]) { } }
    keys { key(PK; "Entry No.") { } }
}

codeunit 54601 "N31 Log"
{
    SingleInstance = true;
    var
        Entries: Text;

    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take() Result: Text begin Result := Entries; Entries := ''; end;
}

page 54602 "N31 Sheet"
{
    PageType = Worksheet;
    SourceTable = "N31 Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;

    layout { area(Content) { repeater(Lines) { Editable = false; field(Name; Rec.Name) { } } } }
    actions
    {
        area(Processing)
        {
            action(DeleteTail) { trigger OnAction() begin Rec.SetFilter("Entry No.", '>%1', NewRows); Rec.DeleteAll(); Rec.Reset(); if Rec.FindFirst() then; end; }
            action(NewValues) { trigger OnAction() begin Fill(1, NewRows); Rec.Name := 'X'; Rec.Modify(); end; }
            action(RefillTo) { trigger OnAction() begin Fill(1, NewRows); if RecOnLast then Rec.FindLast(); end; }
        }
    }
    trigger OnOpenPage() begin if HeldRows = 0 then begin HeldRows := 10; NewRows := 4; end; Fill(1, HeldRows); end;
    trigger OnAfterGetRecord() begin Log.Add('R:' + Rec.Name); end;
    var
        Log: Codeunit "N31 Log";
        HeldRows: Integer;
        NewRows: Integer;
        RecOnLast: Boolean;

    procedure SetRows(Held: Integer; New: Integer; OnLast: Boolean) begin HeldRows := Held; NewRows := New; RecOnLast := OnLast; end;

    local procedure Fill(From: Integer; Count: Integer)
    var
        I: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for I := From to From + Count - 1 do begin
            Rec.Init();
            Rec."Entry No." := I;
            Rec.Name := StrSubstNo('R%1', I);
            Rec.Insert();
        end;
        if Rec.FindFirst() then;
    end;
}
page 54603 "N31 Agcr"
{
    PageType = Worksheet;
    SourceTable = "N31 Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;

    layout { area(Content) { repeater(Lines) { Editable = false; field(Name; Rec.Name) { } } } }
    actions
    {
        area(Processing)
        {
            action(DeleteTail) { trigger OnAction() begin Rec.SetFilter("Entry No.", '>%1', NewRows); Rec.DeleteAll(); Rec.Reset(); if Rec.FindFirst() then; end; }
            action(NewValues) { trigger OnAction() begin Fill(1, NewRows); Rec.Name := 'X'; Rec.Modify(); end; }
            action(RefillTo) { trigger OnAction() begin Fill(1, NewRows); if RecOnLast then Rec.FindLast(); end; }
        }
    }
    trigger OnOpenPage() begin if HeldRows = 0 then begin HeldRows := 10; NewRows := 4; end; Fill(1, HeldRows); end;
    trigger OnAfterGetRecord() begin Log.Add('R:' + Rec.Name); end;
    trigger OnAfterGetCurrRecord() begin Log.Add('C:' + Rec.Name); end;
    var
        Log: Codeunit "N31 Log";
        HeldRows: Integer;
        NewRows: Integer;
        RecOnLast: Boolean;

    procedure SetRows(Held: Integer; New: Integer; OnLast: Boolean) begin HeldRows := Held; NewRows := New; RecOnLast := OnLast; end;

    local procedure Fill(From: Integer; Count: Integer)
    var
        I: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for I := From to From + Count - 1 do begin
            Rec.Init();
            Rec."Entry No." := I;
            Rec.Name := StrSubstNo('R%1', I);
            Rec.Insert();
        end;
        if Rec.FindFirst() then;
    end;
}
page 54604 "N31 Plain"
{
    PageType = ListPlus;
    SourceTable = "N31 Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;

    layout { area(Content) { repeater(Lines) { Editable = false; field(Name; Rec.Name) { } } } }
    actions
    {
        area(Processing)
        {
            action(DeleteTail) { trigger OnAction() begin Rec.SetFilter("Entry No.", '>%1', NewRows); Rec.DeleteAll(); Rec.Reset(); if Rec.FindFirst() then; end; }
            action(NewValues) { trigger OnAction() begin Fill(1, NewRows); Rec.Name := 'X'; Rec.Modify(); end; }
            action(RefillTo) { trigger OnAction() begin Fill(1, NewRows); if RecOnLast then Rec.FindLast(); end; }
        }
    }
    trigger OnOpenPage() begin if HeldRows = 0 then begin HeldRows := 10; NewRows := 4; end; Fill(1, HeldRows); end;
    trigger OnAfterGetRecord() begin Log.Add('R:' + Rec.Name); end;
    var
        Log: Codeunit "N31 Log";
        HeldRows: Integer;
        NewRows: Integer;
        RecOnLast: Boolean;

    procedure SetRows(Held: Integer; New: Integer; OnLast: Boolean) begin HeldRows := Held; NewRows := New; RecOnLast := OnLast; end;

    local procedure Fill(From: Integer; Count: Integer)
    var
        I: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        for I := From to From + Count - 1 do begin
            Rec.Init();
            Rec."Entry No." := I;
            Rec.Name := StrSubstNo('R%1', I);
            Rec.Insert();
        end;
        if Rec.FindFirst() then;
    end;
}

page 54607 "N31 Host"
{
    PageType = Card;
    ApplicationArea = All;

    layout { area(Content) { } }
    actions { area(Processing) { action(OpenSheet) { RunObject = page "N31 Sheet"; } } }
}
