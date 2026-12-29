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
