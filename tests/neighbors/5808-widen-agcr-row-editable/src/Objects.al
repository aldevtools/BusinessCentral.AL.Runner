// The pages of the neighbor tests: the shapes corpus PR 2147 measured (a flat Worksheet and a tree Worksheet whose repeater
// has a control with Editable = IsOrderRow, the variable set in OnAfterGetRecord) and pages that change one fact of them.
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
    begin
        Rec.DeleteAll();
        for i := 1 to Rows do
            case i mod 3 of
                1:
                    AddRow(i, 'H' + Format(i), Rec.Kind::Header, 0, i);
                2:
                    AddRow(i, 'O' + Format(i), Rec.Kind::Order, 1, i);
                0:
                    AddRow(i, 'C' + Format(i), Rec.Kind::Comment, 1, i);
            end;
        if Rec.FindFirst() then;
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

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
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

// The flat page with an Editable expression over a field of Rec instead of a page variable (not measured: no read on).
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

// The flat page with an Enabled expression only (not measured: no read on).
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

// The flat page with the new-row line: InsertAllowed left on, opened for edit (measured over 30 rows, corpus PR 2147 page
// 69879; Last after a read on that stopped after one block is not).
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

// The flat page over a filtered view (SourceTableView with a WHERE; not measured: no read on).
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
