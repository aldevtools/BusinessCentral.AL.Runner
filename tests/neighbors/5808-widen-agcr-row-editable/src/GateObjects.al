// The pages of the checks that keep a shape no cell measures on main's read (al-vm pages/open_read_on.rs `row_triggers_may_touch_rec`,
// `page_facts_as_measured`, the owner of a tree's control): each changes one fact of "NB5808 Flat" or "NB5808 Tree".

// OnAfterGetRecord reads Rec again with Get.
page 58109 "NB5808 Trig Get"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity)
                {
                    ApplicationArea = All;
                    Editable = IsOrderRow;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        if Rec.Get(Rec."Line No.") then;
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;
}

// OnAfterGetCurrRecord reads Rec again with Get.
page 58110 "NB5808 Agcr Get"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity)
                {
                    ApplicationArea = All;
                    Editable = IsOrderRow;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        if Rec.Get(Rec."Line No.") then;
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;
}

// OnAfterGetRecord calls a procedure of the page that reads Rec again with Get.
page 58111 "NB5808 Callee Get"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity)
                {
                    ApplicationArea = All;
                    Editable = IsOrderRow;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        ReadAgain();
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    local procedure ReadAgain()
    begin
        if Rec.Get(Rec."Line No.") then;
    end;

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;
}

// The flat page; page extension 58113 reads Rec again with Get in its OnAfterGetRecord.
page 58112 "NB5808 Ext Trig Base"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity)
                {
                    ApplicationArea = All;
                    Editable = IsOrderRow;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;
}

// An extension's OnAfterGetRecord that reads Rec again with Get.
pageextension 58113 "NB5808 Ext Trig" extends "NB5808 Ext Trig Base"
{
    trigger OnAfterGetRecord()
    begin
        if Rec.Get(Rec."Line No.") then;
    end;
}

// The flat page; codeunit 58122 reads Rec again with Get in its OnAfterGetRecordEvent subscriber.
page 58114 "NB5808 Sub Get"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity)
                {
                    ApplicationArea = All;
                    Editable = IsOrderRow;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;
}

// OnAfterGetRecord hands Rec on by var.
page 58115 "NB5808 By Var"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity)
                {
                    ApplicationArea = All;
                    Editable = IsOrderRow;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Log.Keep(Rec);
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;
}

// OnAfterGetRecord writes a field of Rec.
page 58116 "NB5808 Field Write"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity)
                {
                    ApplicationArea = All;
                    Editable = IsOrderRow;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Rec.Quantity := Rec.Quantity;
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;
}

// OnAfterGetCurrRecord runs ClearAll.
page 58117 "NB5808 Clear All"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity)
                {
                    ApplicationArea = All;
                    Editable = IsOrderRow;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        ClearAll();
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;
}

// OnAfterGetRecord raises an event of the page that codeunit 58122 subscribes to.
page 58118 "NB5808 Raises"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity)
                {
                    ApplicationArea = All;
                    Editable = IsOrderRow;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        OnRowRead(Rec);
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRowRead(var Row: Record "NB5808 Row")
    begin
    end;

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;
}

// Editable = false on the page.
page 58119 "NB5808 Page Editable"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
    InsertAllowed = false;
    Editable = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity)
                {
                    ApplicationArea = All;
                    Editable = IsOrderRow;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;
}

// DelayedInsert on the page.
page 58120 "NB5808 Delayed Insert"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
    InsertAllowed = false;
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity)
                {
                    ApplicationArea = All;
                    Editable = IsOrderRow;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;
}

// AutoSplitKey on the page.
page 58121 "NB5808 Auto Split"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
    InsertAllowed = false;
    AutoSplitKey = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity)
                {
                    ApplicationArea = All;
                    Editable = IsOrderRow;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;
}

// The subscribers of pages 58114 and 58118: each reads the row again with Get.
codeunit 58122 "NB5808 Row Subscribers"
{
    [EventSubscriber(ObjectType::Page, Page::"NB5808 Sub Get", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure OnAfterGetRecordEvent(var Rec: Record "NB5808 Row")
    begin
        if Rec.Get(Rec."Line No.") then;
    end;

    [EventSubscriber(ObjectType::Page, Page::"NB5808 Raises", 'OnRowRead', '', false, false)]
    local procedure OnRowRead(var Row: Record "NB5808 Row")
    begin
        if Row.Get(Row."Line No.") then;
    end;
}

// Editable = true on the repeater.
page 58123 "NB5808 Repeater Editable"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                Editable = true;
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity)
                {
                    ApplicationArea = All;
                    Editable = IsOrderRow;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;
}

// A FlowField in the repeater.
page 58124 "NB5808 Flow Field"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity)
                {
                    ApplicationArea = All;
                    Editable = IsOrderRow;
                }
                field(CountCtl; Rec."Row Count") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;
}

// The tree without an expression of its own; page extension 58126 adds a field whose Editable names its protected variable.
page 58125 "NB5808 Tree Ext Base"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                IndentationColumn = Rec.Indentation;
                IndentationControls = CodeCtl;
                ShowAsTree = true;
                TreeInitialState = ExpandAll;

                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FillGroups(10);
    end;

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";

    protected var
        IsOrderRow: Boolean;
}

// A field of an extension on the tree, with an Editable expression over the base page's protected variable.
pageextension 58126 "NB5808 Tree Ext Field" extends "NB5808 Tree Ext Base"
{
    layout
    {
        addlast(Rows)
        {
            field(ExtQtyCtl; Rec.Quantity)
            {
                ApplicationArea = All;
                Editable = IsOrderRow;
            }
        }
    }
}
