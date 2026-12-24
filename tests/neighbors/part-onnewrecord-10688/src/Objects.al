table 79870 "PNE Hdr"
{
    fields { field(1; "Code"; Code[20]) { } field(2; Other; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 79871 "PNE Line"
{
    fields
    {
        field(1; "Header Code"; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Descr; Text[50]) { }
        field(4; Req; Code[10]) { }
        field(5; Other; Code[20]) { }
    }
    keys { key(PK; "Header Code", "Line No.") { Clustered = true; } }
}

codeunit 79870 "PNE Fire"
{
    SingleInstance = true;

    var
        Kind: Integer;

    procedure Arm(NewKind: Integer)
    begin
        Kind := NewKind;
    end;

    procedure Fire(var Line: Record "PNE Line")
    var
        Hdr: Record "PNE Hdr";
        Info: ErrorInfo;
    begin
        case Kind of
            1:
                Error('boom');
            2:
                Hdr.Get('NOPE');
            3:
                Line.FieldError(Req);
            4:
                begin
                    Info.Message := 'info';
                    Error(Info);
                end;
        end;
    end;
}

page 79870 "PNE Part"
{
    PageType = ListPart;
    SourceTable = "PNE Line";
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(HC; Rec."Header Code") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Fire: Codeunit "PNE Fire";
    begin
        Fire.Fire(Rec);
    end;
}

page 79871 "PNE Extended Part"
{
    PageType = ListPart;
    SourceTable = "PNE Line";
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(HC; Rec."Header Code") { }
                field(Descr; Rec.Descr) { }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    var
        Fire: Codeunit "PNE Fire";
    begin
        Fire.Fire(Rec);
    end;
}

pageextension 79870 "PNE Part Ext" extends "PNE Extended Part"
{
    trigger OnOpenPage()
    begin
    end;
}

page 79872 "PNE List"
{
    PageType = List;
    SourceTable = "PNE Hdr";

    layout
    {
        area(Content)
        {
            repeater(Rows) { field("Code"; Rec."Code") { } }
            part(Lines; "PNE Part") { SubPageLink = "Header Code" = field("Code"); }
        }
    }
}

page 79873 "PNE Card"
{
    PageType = Card;
    SourceTable = "PNE Hdr";

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { }
            part(Lines; "PNE Part") { SubPageLink = "Header Code" = field("Code"); }
        }
    }
}

page 79874 "PNE Document"
{
    PageType = Document;
    SourceTable = "PNE Hdr";

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { }
            part(Lines; "PNE Part") { SubPageLink = "Header Code" = field("Code"); }
        }
    }
}

page 79875 "PNE Ext List"
{
    PageType = List;
    SourceTable = "PNE Hdr";

    layout
    {
        area(Content)
        {
            repeater(Rows) { field("Code"; Rec."Code") { } }
            part(Lines; "PNE Extended Part") { SubPageLink = "Header Code" = field("Code"); }
        }
    }
}

page 79876 "PNE Two Link List"
{
    PageType = List;
    SourceTable = "PNE Hdr";

    layout
    {
        area(Content)
        {
            repeater(Rows) { field("Code"; Rec."Code") { } }
            part(Lines; "PNE Part") { SubPageLink = "Header Code" = field("Code"), Other = field(Other); }
        }
    }
}
