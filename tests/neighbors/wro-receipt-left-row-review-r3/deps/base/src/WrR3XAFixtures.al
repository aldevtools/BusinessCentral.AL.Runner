// Base pages of the other-app extension cells (al-runner issue 6924). The pageextensions live in the test app.
table 51000 "LT XA WR3 Line"
{
    fields
    {
        field(1; "Document No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(6; Tag; Code[10]) { }
    }
    keys { key(PK; "Document No.", "Line No.") { Clustered = true; } }
}

// singleinstance-shared-on-purpose: pages, extensions and tests share this log; each test empties it with Take() first.
codeunit 51000 "LT XA WR3 Log"
{
    SingleInstance = true;
    var
        Buffer: Text;

    procedure Add(Token: Text)
    begin
        if Buffer <> '' then
            Buffer += ' ';
        Buffer += Token;
    end;

    procedure Take() Result: Text
    begin
        Result := Buffer;
        Buffer := '';
    end;
}

page 51000 "LT XA WR3 Plain"
{
    PageType = Worksheet;
    SourceTable = "LT XA WR3 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        Log.Add('[' + Rec.Tag);
                        Rec.SetRange("Document No.");
                        if OrderNo <> 'X' then
                            Rec.SetRange("Document No.", OrderNo);
                        CurrPage.Update(false);
                        Log.Add(']' + Rec.Tag);
                    end;
                }
            }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;

    var
        Log: Codeunit "LT XA WR3 Log";
        OrderNo: Code[20];

    procedure SetLinesToDisplay(var TempLine: Record "LT XA WR3 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;
}

page 51001 "LT XA WR3 Ext"
{
    PageType = Worksheet;
    SourceTable = "LT XA WR3 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        Log.Add('[' + Rec.Tag);
                        Rec.SetRange("Document No.");
                        if OrderNo <> 'X' then
                            Rec.SetRange("Document No.", OrderNo);
                        CurrPage.Update(false);
                        Log.Add(']' + Rec.Tag);
                    end;
                }
            }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;

    var
        Log: Codeunit "LT XA WR3 Log";
        OrderNo: Code[20];

    procedure SetLinesToDisplay(var TempLine: Record "LT XA WR3 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;
}

page 51002 "LT XA WR3 ExtF"
{
    PageType = Worksheet;
    SourceTable = "LT XA WR3 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        Log.Add('[' + Rec.Tag);
                        Rec.SetRange("Document No.");
                        if OrderNo <> 'X' then
                            Rec.SetRange("Document No.", OrderNo);
                        CurrPage.Update(false);
                        Log.Add(']' + Rec.Tag);
                    end;
                }
            }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;

    var
        Log: Codeunit "LT XA WR3 Log";
        OrderNo: Code[20];

    procedure SetLinesToDisplay(var TempLine: Record "LT XA WR3 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;
}
