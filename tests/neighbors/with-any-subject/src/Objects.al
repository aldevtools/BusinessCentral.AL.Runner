table 63200 "NW Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

page 63201 "NW Page"
{
    PageType = Card;
    SourceTable = "NW Row";
    layout
    {
        area(Content)
        {
            field(NameCtl; Rec.Name) { ApplicationArea = All; }
        }
    }
}

query 63202 "NW Query"
{
    elements
    {
        dataitem(R; "NW Row")
        {
            column(NoCol; "No.") { }
        }
    }
}

report 63203 "NW Report"
{
    ProcessingOnly = true;
    procedure Seven(): Integer
    begin
        exit(7);
    end;
}

xmlport 63204 "NW Port"
{
    schema
    {
        textelement(Root) { }
    }
    procedure Nine(): Integer
    begin
        exit(9);
    end;
}

page 63230 "NW Part"
{
    PageType = ListPart;
    SourceTable = "NW Row";
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(PartNo; Rec."No.") { }
            }
        }
    }
}

page 63231 "NW Host"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            part(Sub; "NW Part") { }
            group(Grp) { }
        }
    }
}

page 63232 "NW Protected"
{
    PageType = Card;

    protected var
        Held: Codeunit "NW Sub";

    procedure NestedCurrPage() R: Integer
    var
        C: Codeunit "NW Sub";
    begin
        Held.SetNum(5);
        with C do
            with CurrPage.Held do
                R := GetNum();
    end;
}

pageextension 63233 "NW Protected Ext" extends "NW Protected"
{
    procedure ThroughCurrPage(): Integer
    begin
        with CurrPage.Held do
            exit(GetNum());
    end;
}

interface "NW IFace"
{
    procedure Four(): Integer;
}

codeunit 63205 "NW Sub" implements "NW IFace"
{
    var
        Num: Integer;

    procedure SetNum(N: Integer)
    begin
        Num := N;
    end;

    procedure GetNum(): Integer
    begin
        exit(Num);
    end;

    procedure Four(): Integer
    begin
        exit(4);
    end;

    procedure Boom()
    begin
        Error('boom');
    end;
}
