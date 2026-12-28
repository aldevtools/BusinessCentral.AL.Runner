// Part pages that differ from "Nb Actions" (CardPart) or "Nb Lines" (ListPart) in one fact each.

table 78622 "Nb Log"
{
    fields { field(1; "Entry No."; Integer) { AutoIncrement = true; } }
    keys { key(PK; "Entry No.") { } }
}

page 78660 "Nb Cue Row"
{
    PageType = CardPart;
    SourceTable = "Nb Header";
    layout { area(Content) { field(NewPackage; Count) { trigger OnDrillDown() var Worker: Codeunit "Nb Drill"; begin Worker.Drill(Rec); CurrPage.Update(false); end; } } }
    trigger OnAfterGetRecord()
    begin
    end;

    var
        Count: Integer;
}

page 78661 "Nb Cue Curr"
{
    PageType = CardPart;
    SourceTable = "Nb Header";
    layout { area(Content) { field(NewPackage; Count) { trigger OnDrillDown() var Worker: Codeunit "Nb Drill"; begin Worker.Drill(Rec); CurrPage.Update(false); end; } } }
    trigger OnAfterGetCurrRecord()
    begin
    end;

    var
        Count: Integer;
}

page 78662 "Nb Cue Open"
{
    PageType = CardPart;
    SourceTable = "Nb Header";
    layout { area(Content) { field(NewPackage; Count) { trigger OnDrillDown() var Worker: Codeunit "Nb Drill"; begin Worker.Drill(Rec); CurrPage.Update(false); end; } } }
    trigger OnOpenPage()
    begin
    end;

    var
        Count: Integer;
}

page 78663 "Nb Cue Ext"
{
    PageType = CardPart;
    SourceTable = "Nb Header";
    layout { area(Content) { field(NewPackage; Count) { trigger OnDrillDown() var Worker: Codeunit "Nb Drill"; begin Worker.Drill(Rec); CurrPage.Update(false); end; } } }
    var
        Count: Integer;
}

pageextension 78660 "Nb Cue Ext Ext" extends "Nb Cue Ext"
{
    var
        Unused: Integer;
}

page 78664 "Nb Cue Sub"
{
    PageType = CardPart;
    SourceTable = "Nb Header";
    layout { area(Content) { field(NewPackage; Count) { trigger OnDrillDown() var Worker: Codeunit "Nb Drill"; begin Worker.Drill(Rec); CurrPage.Update(false); end; } } }
    var
        Count: Integer;
}

codeunit 78650 "Nb Part Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"Nb Cue Sub", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure AfterGetCurr(var Rec: Record "Nb Header")
    begin
    end;
}

codeunit 78651 "Nb Drill"
{
    procedure Drill(var Rec: Record "Nb Header")
    var
        Header: Record "Nb Header";
    begin
        Rec.FilterGroup(4);
        Header.Get(Rec.GetRangeMax("No."));
        Rec.FilterGroup(0);
        Header."Package Code" := 'SECOND';
        Header.Modify(true);
    end;
}

page 78665 "Nb Find Lines"
{
    PageType = ListPart;
    SourceTable = "Nb Line";
    layout { area(Content) { repeater(Lines) { field(LineNo; Rec."Line No.") { } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;
}

page 78666 "Nb Next Lines"
{
    PageType = ListPart;
    SourceTable = "Nb Line";
    layout { area(Content) { repeater(Lines) { field(LineNo; Rec."Line No.") { } } } }
    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;
}

page 78667 "Nb Open Lines"
{
    PageType = ListPart;
    SourceTable = "Nb Line";
    layout { area(Content) { repeater(Lines) { field(LineNo; Rec."Line No.") { } } } }
    trigger OnOpenPage()
    begin
    end;
}

page 78668 "Nb Ext Lines"
{
    PageType = ListPart;
    SourceTable = "Nb Line";
    layout { area(Content) { repeater(Lines) { field(LineNo; Rec."Line No.") { } } } }
}

pageextension 78661 "Nb Ext Lines Ext" extends "Nb Ext Lines"
{
    var
        Unused: Integer;
}
