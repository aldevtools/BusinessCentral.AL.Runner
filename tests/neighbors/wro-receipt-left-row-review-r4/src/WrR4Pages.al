// A modal Card or ListPlus over a temporary record with OnAfterGetRecord only: assumption list-validate-filter-get-record-only
// serves the Worksheet and the List, never these two page types (al-runner issue 11905). Every test here has the result of main;
// Business Central's result is not measured.
// - *_true: CurrPage.Update(true) in the OnValidate of a header control, with and without a repeater;
// - New_*, Typed_*, Write_*: a header control over a page variable shows the variable as it is.
table 50100 "WR4 Line"
{
    fields
    {
        field(1; "Document No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(6; Tag; Code[10]) { }
    }
    keys { key(PK; "Document No.", "Line No.") { Clustered = true; } }
}

codeunit 50100 "WR4 Log"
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

page 50110 "WR4 Card Rep"
{
    PageType = Card;
    SourceTable = "WR4 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field(OrderNoFld; OrderNo)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; HeaderTxt) { ApplicationArea = All; Editable = false; }
            field(HW; Counted()) { ApplicationArea = All; Editable = false; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        HeaderTxt := Rec.Tag;
    end;

    var
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        HeaderTxt: Text;
        Calls: Integer;

    local procedure Counted(): Text
    begin
        Calls += 1;
        exit(Format(Calls > 1));
    end;
}

page 50111 "WR4 Card Plain"
{
    PageType = Card;
    SourceTable = "WR4 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field(OrderNoFld; OrderNo)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; HeaderTxt) { ApplicationArea = All; Editable = false; }
            field(HW; Counted()) { ApplicationArea = All; Editable = false; }
            field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        HeaderTxt := Rec.Tag;
    end;

    var
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        HeaderTxt: Text;
        Calls: Integer;

    local procedure Counted(): Text
    begin
        Calls += 1;
        exit(Format(Calls > 1));
    end;
}

page 50112 "WR4 LPlus Rep"
{
    PageType = ListPlus;
    SourceTable = "WR4 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field(OrderNoFld; OrderNo)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; HeaderTxt) { ApplicationArea = All; Editable = false; }
            field(HW; Counted()) { ApplicationArea = All; Editable = false; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        HeaderTxt := Rec.Tag;
    end;

    var
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        HeaderTxt: Text;
        Calls: Integer;

    local procedure Counted(): Text
    begin
        Calls += 1;
        exit(Format(Calls > 1));
    end;
}

page 50113 "WR4 LPlus Plain"
{
    PageType = ListPlus;
    SourceTable = "WR4 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field(OrderNoFld; OrderNo)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; HeaderTxt) { ApplicationArea = All; Editable = false; }
            field(HW; Counted()) { ApplicationArea = All; Editable = false; }
            field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        HeaderTxt := Rec.Tag;
    end;

    var
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        HeaderTxt: Text;
        Calls: Integer;

    local procedure Counted(): Text
    begin
        Calls += 1;
        exit(Format(Calls > 1));
    end;
}

page 50114 "WR4 Card New"
{
    PageType = Card;
    SourceTable = "WR4 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field(OrderNoFld; OrderNo)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; HeaderTxt) { ApplicationArea = All; Editable = false; }
            field(HW; Counted()) { ApplicationArea = All; Editable = false; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        HeaderTxt := Rec.Tag;
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;

    var
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        HeaderTxt: Text;
        Calls: Integer;

    local procedure Counted(): Text
    begin
        Calls += 1;
        exit(Format(Calls > 1));
    end;
}

page 50115 "WR4 LPlus New"
{
    PageType = ListPlus;
    SourceTable = "WR4 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field(OrderNoFld; OrderNo)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; HeaderTxt) { ApplicationArea = All; Editable = false; }
            field(HW; Counted()) { ApplicationArea = All; Editable = false; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        HeaderTxt := Rec.Tag;
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;

    var
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        HeaderTxt: Text;
        Calls: Integer;

    local procedure Counted(): Text
    begin
        Calls += 1;
        exit(Format(Calls > 1));
    end;
}
