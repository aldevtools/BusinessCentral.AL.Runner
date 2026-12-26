// Pages of one modal Worksheet or List over a temporary record with OnAfterGetRecord only, and what the page shows besides the
// record: which of them assumption list-validate-filter-get-record-only serves. Each page logs its reads.
// - Header*, GroupVisible, ActionEnabled, DataCaption: a control or property outside the repeater;
// - Row*: a control in the repeater;
// - Ext*: a page extension adds the control or the trigger.
page 50130 "WR4 HeaderWs"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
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

    local procedure Counted(): Text
    begin
        Calls += 1;
        exit(Format(Calls > 1));
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
        Calls: Integer;
}

page 50131 "WR4 PlainWs"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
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

    local procedure Counted(): Text
    begin
        Calls += 1;
        exit(Format(Calls > 1));
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
        Calls: Integer;
}

page 50132 "WR4 NewLineWs"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; HeaderTxt) { ApplicationArea = All; Editable = false; }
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

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50133 "WR4 RowWs"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(HV; HeaderTxt) { ApplicationArea = All; Editable = false; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        HeaderTxt := Rec.Tag;
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50134 "WR4 HeaderList"
{
    PageType = List;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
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

    local procedure Counted(): Text
    begin
        Calls += 1;
        exit(Format(Calls > 1));
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
        Calls: Integer;
}

page 50135 "WR4 PlainList"
{
    PageType = List;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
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

    local procedure Counted(): Text
    begin
        Calls += 1;
        exit(Format(Calls > 1));
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
        Calls: Integer;
}

page 50136 "WR4 NewLineList"
{
    PageType = List;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; HeaderTxt) { ApplicationArea = All; Editable = false; }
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

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50137 "WR4 RowList"
{
    PageType = List;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(HV; HeaderTxt) { ApplicationArea = All; Editable = false; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        HeaderTxt := Rec.Tag;
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50138 "WR4 HeaderExpr"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; 'V' + HeaderTxt) { ApplicationArea = All; }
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

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50139 "WR4 HeaderProc"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; Shown()) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        Keep(HeaderTxt);
    end;

    local procedure Shown(): Text
    begin
        exit(HeaderTxt);
    end;

    local procedure Keep(var Target: Text)
    begin
        Target := Rec.Tag;
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50140 "WR4 HeaderRecordVar"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; Held.Tag) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        Held := Rec;
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50141 "WR4 HeaderEnabled"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; OrderNo) { ApplicationArea = All; Enabled = RowOn; }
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
        RowOn := Rec.Tag <> 'B2';
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50142 "WR4 GroupVisible"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            group(Shown) { Visible = RowOn; field(HV; OrderNo) { ApplicationArea = All; } }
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
        RowOn := Rec.Tag <> 'B2';
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50143 "WR4 ActionEnabled"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;
                Enabled = RowOn;
                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        HeaderTxt := Rec.Tag;
        RowOn := Rec.Tag <> 'B2';
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50144 "WR4 DataCaption"
{
    PageType = List;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    DeleteAllowed = false;
    DataCaptionExpression = HeaderTxt;

    layout
    {
        area(Content)
        {
            field(OrderNoFld; OrderNo)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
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

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50145 "WR4 ExtHeader"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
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

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

pageextension 50145 "WR4 ExtHeader Ext" extends "WR4 ExtHeader"
{
    layout
    {
        addfirst(Content)
        {
            field(HV; 'E' + HeaderTxt) { ApplicationArea = All; }
        }
    }
}

page 50146 "WR4 ExtTrigger"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(HV; HeaderTxt) { ApplicationArea = All; Editable = false; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        HeaderTxt := Rec.Tag;
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

pageextension 50146 "WR4 ExtTrigger Ext" extends "WR4 ExtTrigger"
{
    trigger OnAfterGetRecord()
    begin
        HeaderTxt := 'E' + Rec.Tag;
    end;
}

page 50147 "WR4 HeaderRecExpr"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; 'R' + Rec.Tag) { ApplicationArea = All; }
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

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50148 "WR4 HeaderRecField"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; Rec.Note) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        Rec.Note := 'N' + Rec.Tag;
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50149 "WR4 RowRecField"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(HV; Rec.Note) { ApplicationArea = All; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        Rec.Note := 'N' + Rec.Tag;
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50150 "WR4 RowRecProc"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(HV; Rec.Note) { ApplicationArea = All; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        Rec.Stamp();
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50151 "WR4 RowClearAll"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(HV; HeaderTxt) { ApplicationArea = All; Editable = false; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        ClearAll();
        HeaderTxt := Rec.Tag;
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50152 "WR4 RowEditable"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(HV; HeaderTxt) { ApplicationArea = All; Editable = RowOn; }
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        HeaderTxt := Rec.Tag;
        RowOn := Rec.Tag <> 'B2';
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

page 50153 "WR4 HeaderListArg"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; Names.Get(1)) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Names.Add('');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        Keep(Names, Rec.Tag);
    end;

    local procedure Keep(L: List of [Text]; T: Text)
    begin
        L.Set(1, T);
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
        Names: List of [Text];
}

page 50154 "WR4 HeaderListCopy"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; Names.Get(1)) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Names.Add('');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        Keep(Rec.Tag);
    end;

    local procedure Keep(T: Text)
    var
        L: List of [Text];
    begin
        L := Names;
        L.Set(1, T);
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
        Names: List of [Text];
}

page 50155 "WR4 HeaderCuArg"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; Holder.Shown()) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        Keep(Holder, Rec.Tag);
    end;

    local procedure Keep(H: Codeunit "WR4 Holder"; T: Text)
    begin
        H.Put(T);
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
        Holder: Codeunit "WR4 Holder";
}

page 50156 "WR4 HeaderCuCopy"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; Holder.Shown()) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        Keep(Rec.Tag);
    end;

    local procedure Keep(T: Text)
    var
        H: Codeunit "WR4 Holder";
    begin
        H := Holder;
        H.Put(T);
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
        Holder: Codeunit "WR4 Holder";
}

page 50157 "WR4 HeaderCuInterface"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; Holder.Shown()) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        Keep(Holder, Rec.Tag);
    end;

    local procedure Keep(H: Interface "WR4 Keeper"; T: Text)
    begin
        H.Put(T);
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
        Holder: Codeunit "WR4 Holder";
}

page 50158 "WR4 HeaderListReturn"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; Names.Get(1)) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Names.Add('');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        GetNames().Set(1, Rec.Tag);
    end;

    local procedure GetNames(): List of [Text]
    begin
        exit(Names);
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
        Names: List of [Text];
}

page 50159 "WR4 HeaderListForeach"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; Outer.Get(1).Get(1)) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Inner: List of [Text];
    begin
        Inner.Add('');
        Outer.Add(Inner);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        Keep(Rec.Tag);
    end;

    local procedure Keep(T: Text)
    var
        Inner: List of [Text];
    begin
        foreach Inner in Outer do
            Inner.Set(1, T);
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
        Outer: List of [List of [Text]];
}

page 50162 "WR4 HeaderListChoice"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; Names.Get(1)) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Names.Add('');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        Keep(Rec.Tag);
    end;

    local procedure Keep(T: Text)
    var
        L: List of [Text];
    begin
        L := OrderNo <> 'S' ? Names : Spare;
        L.Set(1, T);
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
        Names: List of [Text];
        Spare: List of [Text];
}

interface "WR4 Keeper"
{
    procedure Put(T: Text)
}

codeunit 50103 "WR4 Holder" implements "WR4 Keeper"
{
    var
        Held: Text;

    procedure Put(T: Text)
    begin
        Held := T;
    end;

    procedure Shown(): Text
    begin
        exit(Held);
    end;
}

page 50163 "WR4 HeaderListAlias"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            field(HV; Names.Get(1)) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Names.Add('');
        Spare := Names;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        Spare.Set(1, Rec.Tag);
    end;

    protected var
        HeaderTxt: Text;

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
        Names: List of [Text];
        Spare: List of [Text];
}

page 50164 "WR4 HeaderListExt"
{
    PageType = Worksheet;
    SourceTable = "WR4 Line";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;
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
                    if OrderNo = 'F' then
                        CurrPage.Update(false);
                    if OrderNo = 'U' then
                        CurrPage.Update(true);
                end;
            }
            field(OtherFld; Other) { ApplicationArea = All; }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Names.Add('');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
        Names.Set(1, Rec.Tag);
    end;

    protected var
        HeaderTxt: Text;
        Names: List of [Text];

    var
        Held: Record "WR4 Line";
        Log: Codeunit "WR4 Log";
        OrderNo: Code[20];
        Other: Code[20];
        RowOn: Boolean;
}

pageextension 50147 "WR4 HeaderListExt Ext" extends "WR4 HeaderListExt"
{
    layout
    {
        addfirst(Content)
        {
            field(HV; ExtNames.Get(1)) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        ExtNames := Names;
    end;

    var
        ExtNames: List of [Text];
}
