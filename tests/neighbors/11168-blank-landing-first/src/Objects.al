table 79600 "NBL Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 79601 "NBL Lib"
{
    SingleInstance = true;
    procedure Start(N: Integer) var R: Record "NBL Row"; begin R.DeleteAll(); Rows := N; end;
    procedure Fill(var R: Record "NBL Row") var I: Integer;
    begin
        for I := 1 to Rows do begin R.Init(); R.Id := I; R.Insert(); end;
    end;
    var Rows: Integer;
}
page 79602 "NBL Ws"
{
    PageType = Worksheet;
    SourceTable = "NBL Row";
    InsertAllowed = false;
    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Hdr; Hdr) { trigger OnValidate() begin L.Fill(Rec); if Rec.FindFirst() then; end; }
                field(Nop; Nop) { trigger OnValidate() begin end; }
                field(Pln; Pln) { }
            }
            repeater(Rows) { field(Id; Rec.Id) { } }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Fill) { trigger OnAction() begin L.Fill(Rec); end; }
            action(Clear) { trigger OnAction() begin Rec.DeleteAll(); end; }
        }
    }
    var L: Codeunit "NBL Lib"; Hdr: Text[10]; Nop: Text[10]; Pln: Text[10];
}
page 79603 "NBL List"
{
    PageType = List;
    SourceTable = "NBL Row";
    InsertAllowed = false;
    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Hdr; Hdr) { trigger OnValidate() begin L.Fill(Rec); if Rec.FindFirst() then; end; }
                field(Nop; Nop) { trigger OnValidate() begin end; }
                field(Pln; Pln) { }
            }
            repeater(Rows) { field(Id; Rec.Id) { } }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Fill) { trigger OnAction() begin L.Fill(Rec); end; }
            action(Clear) { trigger OnAction() begin Rec.DeleteAll(); end; }
        }
    }
    var L: Codeunit "NBL Lib"; Hdr: Text[10]; Nop: Text[10]; Pln: Text[10];
}
page 79604 "NBL Plus"
{
    PageType = ListPlus;
    SourceTable = "NBL Row";
    InsertAllowed = false;
    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Hdr; Hdr) { trigger OnValidate() begin L.Fill(Rec); if Rec.FindFirst() then; end; }
                field(Nop; Nop) { trigger OnValidate() begin end; }
                field(Pln; Pln) { }
            }
            repeater(Rows) { field(Id; Rec.Id) { } }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Fill) { trigger OnAction() begin L.Fill(Rec); end; }
            action(Clear) { trigger OnAction() begin Rec.DeleteAll(); end; }
        }
    }
    var L: Codeunit "NBL Lib"; Hdr: Text[10]; Nop: Text[10]; Pln: Text[10];
}
page 79605 "NBL Find"
{
    PageType = Worksheet;
    SourceTable = "NBL Row";
    InsertAllowed = false;
    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Hdr; Hdr) { trigger OnValidate() begin L.Fill(Rec); if Rec.FindFirst() then; end; }
                field(Nop; Nop) { trigger OnValidate() begin end; }
                field(Pln; Pln) { }
            }
            repeater(Rows) { field(Id; Rec.Id) { } }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Fill) { trigger OnAction() begin L.Fill(Rec); end; }
            action(Clear) { trigger OnAction() begin Rec.DeleteAll(); end; }
        }
    }
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
    var L: Codeunit "NBL Lib"; Hdr: Text[10]; Nop: Text[10]; Pln: Text[10];
}
pageextension 79606 "NBL Ws X" extends "NBL Ws"
{
    layout { addlast(Head) { field(XHdr; XHdr) { trigger OnValidate() begin XL.Fill(Rec); if Rec.FindFirst() then; end; } } }
    var XL: Codeunit "NBL Lib"; XHdr: Text[10];
}
