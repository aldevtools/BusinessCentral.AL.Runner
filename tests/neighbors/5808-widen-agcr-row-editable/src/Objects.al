// The pages of the neighbor tests: the shapes corpus PRs 2147 and 2180 measured (a flat Worksheet and a tree Worksheet whose
// repeater has a control with Editable = IsOrderRow, the variable set in OnAfterGetRecord) and pages that change one fact of them.
table 58080 "NB5808 Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; "Code"; Code[10]) { }
        field(3; Kind; Option) { OptionMembers = Header,Order,Comment; }
        field(4; Indentation; Integer) { }
        field(5; Quantity; Integer) { }
        field(6; "Row Count"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB5808 Row");
        }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }

    // Groups groups of three rows: H<G> Header at level 0, O<G> Order and C<G> Comment at level 1. Leaves Rec on the first.
    procedure FillGroups(Groups: Integer)
    var
        G: Integer;
    begin
        Rec.DeleteAll();
        for G := 1 to Groups do begin
            AddRow(G * 3 - 2, 'H' + Format(G), Rec.Kind::Header, 0, G * 100);
            AddRow(G * 3 - 1, 'O' + Format(G), Rec.Kind::Order, 1, G * 100 + 1);
            AddRow(G * 3, 'C' + Format(G), Rec.Kind::Comment, 1, G * 100 + 2);
        end;
        if Rec.FindFirst() then;
    end;

    // Rows rows of the kinds above, in groups of three, the last group cut short.
    procedure FillRows(Rows: Integer)
    var
        i: Integer;
        G: Integer;
    begin
        Rec.DeleteAll();
        for i := 1 to Rows do begin
            G := (i + 2) div 3;
            case i mod 3 of
                1:
                    AddRow(i, 'H' + Format(G), Rec.Kind::Header, 0, i);
                2:
                    AddRow(i, 'O' + Format(G), Rec.Kind::Order, 1, i);
                0:
                    AddRow(i, 'C' + Format(G), Rec.Kind::Comment, 1, i);
            end;
        end;
        if Rec.FindFirst() then;
    end;

    // A row the actions of the pages below insert: N<line no>, an Order row at level 1.
    procedure AddLine(LineNo: Integer)
    begin
        AddRow(LineNo, 'N' + Format(LineNo), Rec.Kind::Order, 1, LineNo);
    end;

    local procedure AddRow(LineNo: Integer; RowCode: Code[10]; RowKind: Option; Indent: Integer; Qty: Integer)
    begin
        Rec.Init();
        Rec."Line No." := LineNo;
        Rec."Code" := RowCode;
        Rec.Kind := RowKind;
        Rec.Indentation := Indent;
        Rec.Quantity := Qty;
        Rec.Insert();
    end;
}

// The page triggers that ran: R<code> for OnAfterGetRecord, C<code> for OnAfterGetCurrRecord.
codeunit 58081 "NB5808 Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        PendingLineNo: Integer;

    // The Line No. of the row the InsertRow actions insert.
    procedure SetPending(LineNo: Integer)
    begin
        PendingLineNo := LineNo;
    end;

    procedure Pending(): Integer
    begin
        exit(PendingLineNo);
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    // Takes a row by var and leaves it as it was.
    procedure Keep(var Row: Record "NB5808 Row")
    begin
    end;

    procedure Take() Taken: Text
    begin
        Taken := Entries;
        Entries := '';
    end;
}

// The measured flat shape (corpus PR 2147 page 69871): a stored Worksheet whose rows the test inserts.
page 58082 "NB5808 Flat"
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

// The measured tree shape (corpus PR 2147 page 69891): a temporary tree Worksheet filled in OnOpenPage, with
// OnAfterGetCurrRecord.
page 58083 "NB5808 Tree"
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
                field(QtyCtl; Rec.Quantity)
                {
                    ApplicationArea = All;
                    Editable = IsOrderRow;
                }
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
        IsOrderRow: Boolean;
}

// The flat page with an Editable expression over a field of Rec instead of a page variable (corpus PR 2180 page 69864: reads on).
page 58084 "NB5808 Rec Expr"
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
                    Editable = Rec.Kind = Rec.Kind::Order;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
}

// The flat page with an Enabled expression only (corpus PR 2180 page 69865: reads on).
page 58085 "NB5808 Enabled Only"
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
                    Enabled = IsOrderRow;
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

// The flat page serving its rows from OnFindRecord and OnNextRecord (not measured: no read on).
page 58086 "NB5808 Find"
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

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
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
        IsOrderRow: Boolean;
}

// The flat page with the new-row line: InsertAllowed left on, opened for edit (corpus PR 2147 page 69879 over 30 rows, corpus
// PR 2180 page 69860 over 60 rows).
page 58087 "NB5808 Flat New Line"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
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

// The flat page over a view SourceTableView filters (not measured: no read on, as on main).
page 58088 "NB5808 Filtered"
{
    PageType = Worksheet;
    SourceTable = "NB5808 Row";
    SourceTableView = where(Quantity = filter(> 0));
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

// The flat page as the part of a ListPlus host (not measured: no read on).
page 58089 "NB5808 Host"
{
    PageType = ListPlus;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(Lines; "NB5808 Flat") { ApplicationArea = All; }
        }
    }
}

// The Editable expression on a field below the repeater only (corpus PR 2180 page 69868: no read on, as on main).
page 58093 "NB5808 Outside"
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
            }
            group(Below)
            {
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

// The flat page whose OnOpenPage sets a range of Line No. (corpus PR 2180 page 69854, view 1: reads on from the first row of
// the range).
page 58094 "NB5808 Ranged"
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

    trigger OnOpenPage()
    begin
        Rec.SetRange("Line No.", 11, 40);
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
        IsOrderRow: Boolean;
}

// The flat page without OnAfterGetCurrRecord (corpus PR 2180 page 69859).
page 58095 "NB5808 Flat NoAgcr"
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

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;
}

// The flat page with no Editable or Enabled expression but StyleExpr = RowStyle, a Text variable OnAfterGetRecord sets (corpus
// PR 2180 page 67142): it reads on.
page 58096 "NB5808 Style Expr"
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
                    StyleExpr = RowStyle;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        if Rec.Kind = Rec.Kind::Order then
            RowStyle := 'Strong'
        else
            RowStyle := 'Standard';
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
        RowStyle: Text;
}

// The flat page with Visible = ShowQty, set in OnOpenPage, and no other expression (corpus PR 2180 page 67143): no read on.
page 58097 "NB5808 Visible Expr"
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
                    Visible = ShowQty;
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        ShowQty := true;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
        ShowQty: Boolean;
}

// The flat page with Editable = false and no expression (corpus PR 2180 page 67144): no read on.
page 58098 "NB5808 Editable Literal"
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
                    Editable = false;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
}

// The flat page with the Editable expression on a field hidden by Visible = false (corpus PR 2190 page 53914: no read on).
page 58099 "NB5808 Hidden"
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
                    Visible = false;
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

// The flat page with Visible = true on the field with the Editable expression: not measured, main's read.
page 58100 "NB5808 Visible True"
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
                    Visible = true;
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

// The flat page with no expression; page extension 58102 adds a field with one (corpus PR 2190 53915, 53916: reads on).
page 58101 "NB5808 Ext Base"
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
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; }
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

// A field with an Editable expression over a variable of the extension, which its OnAfterGetRecord sets.
pageextension 58102 "NB5808 Ext Field" extends "NB5808 Ext Base"
{
    layout
    {
        addlast(Rows)
        {
            field(ExtQtyCtl; Rec.Quantity)
            {
                ApplicationArea = All;
                Editable = ExtIsOrderRow;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        ExtIsOrderRow := Rec.Kind = Rec.Kind::Order;
    end;

    var
        ExtIsOrderRow: Boolean;
}

// The flat page with no expression; page extension 58104 adds a field with a StyleExpr: not measured, main's read.
page 58103 "NB5808 Style Base"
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
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        if IsOrderRow then
            BaseStyle := 'Strong'
        else
            BaseStyle := 'Standard';
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;

    protected var
        BaseStyle: Text;
}

// A field with StyleExpr = BaseStyle, a protected Text variable of the page its OnAfterGetRecord sets.
pageextension 58104 "NB5808 Ext Style" extends "NB5808 Style Base"
{
    layout
    {
        addlast(Rows)
        {
            field(ExtQtyCtl; Rec.Quantity)
            {
                ApplicationArea = All;
                StyleExpr = BaseStyle;
            }
        }
    }
}

// The flat page with actions: InsertRow inserts the row Log.Pending() names, FlipEdit flips IsOrderRow (corpus PR 2190 page 53923).
page 58105 "NB5808 Actions"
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

    actions
    {
        area(Processing)
        {
            action(InsertRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NB5808 Row";
                begin
                    Row.AddLine(Log.Pending());
                end;
            }
            action(FlipEdit)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    IsOrderRow := not IsOrderRow;
                end;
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

// 58105 as a List: the refresh after its action is not measured, main's.
page 58106 "NB5808 List Actions"
{
    PageType = List;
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

    actions
    {
        area(Processing)
        {
            action(InsertRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NB5808 Row";
                begin
                    Row.AddLine(Log.Pending());
                end;
            }
            action(FlipEdit)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    IsOrderRow := not IsOrderRow;
                end;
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

// 58105 without OnAfterGetCurrRecord: the refresh after its action is not measured, main's.
page 58107 "NB5808 NoAgcr Actions"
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

    actions
    {
        area(Processing)
        {
            action(InsertRow)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NB5808 Row";
                begin
                    Row.AddLine(Log.Pending());
                end;
            }
            action(FlipEdit)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    IsOrderRow := not IsOrderRow;
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Log.Add('R' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
        IsOrderRow: Boolean;
}

// The tree page 58083 with the action FlipEdit (corpus PR 2190 page 53924).
page 58108 "NB5808 Tree Actions"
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
                field(QtyCtl; Rec.Quantity)
                {
                    ApplicationArea = All;
                    Editable = IsOrderRow;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(FlipEdit)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    IsOrderRow := not IsOrderRow;
                end;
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
        IsOrderRow: Boolean;
}
