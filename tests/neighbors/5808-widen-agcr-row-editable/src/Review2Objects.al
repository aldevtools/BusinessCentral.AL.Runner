// The shapes of the second review of runner PR 10748.
table 58160 "NB5808 R2 Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Kind; Option) { OptionMembers = Header,Order,Comment; }
        field(3; Quantity; Integer) { }
        field(4; Indentation; Integer) { }
        field(5; "Empty Check"; Integer)
        {
            trigger OnValidate()
            begin
            end;
        }
        field(6; "Other Check"; Integer)
        {
            trigger OnValidate()
            var
                Mark: Record "NB5808 R2 Mark";
            begin
                Mark.Insert();
            end;
        }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }

    procedure CalcStatus()
    begin
        "Empty Check" := 1;
    end;

    procedure StepOn()
    begin
        if Next() = 0 then;
    end;

    procedure Narrow()
    begin
        SetRange(Kind);
    end;

    procedure Bump()
    begin
        Quantity += 1;
        Modify();
    end;

    procedure CalcStatusDeeper()
    begin
        CalcStatus();
    end;

    procedure IsPositive(): Boolean
    begin
        exit(Quantity > 0);
    end;

    procedure InsertNumbered(I: Integer)
    begin
        Init();
        "Line No." := I;
        Kind := (I - 1) mod 3;
        if Kind <> Kind::Header then
            Indentation := 1
        else
            Indentation := 0;
        Quantity := I;
        Insert();
    end;
}

table 58161 "NB5808 R2 Mark"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 58160 "NB5808 R2 Trace"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        AlsoToTable: Boolean;

    procedure WriteTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;

    procedure Add(Line: Text)
    var
        Mark: Record "NB5808 R2 Mark";
    begin
        Lines.Add(Line);
        if AlsoToTable then
            Mark.Insert();
    end;

    procedure Reset()
    begin
        Clear(Lines);
        AlsoToTable := false;
    end;

    procedure Runs() Found: Integer
    var
        Line: Text;
    begin
        foreach Line in Lines do
            if Line = 'R' then
                Found += 1;
    end;
}

// The same trace, which the program switches on (a page trigger and a test).
codeunit 58163 "NB5808 R2 Trace On"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        AlsoToTable: Boolean;

    procedure WriteTable(On: Boolean)
    begin
        AlsoToTable := On;
    end;

    procedure Add(Line: Text)
    var
        Mark: Record "NB5808 R2 Mark";
    begin
        Lines.Add(Line);
        if AlsoToTable then
            Mark.Insert();
    end;

    procedure Reset()
    begin
        Clear(Lines);
        AlsoToTable := false;
    end;

    procedure Runs() Found: Integer
    var
        Line: Text;
    begin
        foreach Line in Lines do
            if Line = 'R' then
                Found += 1;
    end;
}

codeunit 58162 "NB5808 R2 Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NB5808 R2 Sub Write", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure OnAfterGetRecordEvent(var Rec: Record "NB5808 R2 Row")
    var
        Mark: Record "NB5808 R2 Mark";
    begin
        Mark.Insert();
    end;
}

// Validate of a field whose OnValidate writes no row (al-vm effects/table_write.rs `on_validate`): main's read.
page 58160 "NB5808 R2 Validate Empty"
{
    PageType = Worksheet;
    SourceTable = "NB5808 R2 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; Editable = IsOrderRow; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Rec.Validate("Empty Check", 1);
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C');
    end;

    var
        Trace: Codeunit "NB5808 R2 Trace";
        IsOrderRow: Boolean;
}

// The same with an OnValidate that writes another table only.
page 58161 "NB5808 R2 Validate Other"
{
    PageType = Worksheet;
    SourceTable = "NB5808 R2 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; Editable = IsOrderRow; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Rec.Validate("Other Check", 1);
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C');
    end;

    var
        Trace: Codeunit "NB5808 R2 Trace";
        IsOrderRow: Boolean;
}

// A tree whose row trigger writes another table (al-vm pages/open_read_on.rs `row_triggers`): main's read.
page 58162 "NB5808 R2 Tree Write"
{
    PageType = Worksheet;
    SourceTable = "NB5808 R2 Row";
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
                IndentationControls = LineCtl;
                ShowAsTree = true;
                TreeInitialState = ExpandAll;

                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; Editable = IsOrderRow; }
            }
        }
    }

    trigger OnOpenPage()
    var
        I: Integer;
    begin
        for I := 1 to 60 do
            Rec.InsertNumbered(I);
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    var
        Mark: Record "NB5808 R2 Mark";
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Mark.Insert();
        Trace.Add('R');
    end;

    var
        Trace: Codeunit "NB5808 R2 Trace";
        IsOrderRow: Boolean;
}

// A tree whose row trigger writes a table only when the trace is told to (the shape of corpus PR 2147's trees).
page 58163 "NB5808 R2 Tree Trace"
{
    PageType = Worksheet;
    SourceTable = "NB5808 R2 Row";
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
                IndentationControls = LineCtl;
                ShowAsTree = true;
                TreeInitialState = ExpandAll;

                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; Editable = IsOrderRow; }
            }
        }
    }

    trigger OnOpenPage()
    var
        I: Integer;
    begin
        for I := 1 to 60 do
            Rec.InsertNumbered(I);
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C');
    end;

    var
        Trace: Codeunit "NB5808 R2 Trace";
        IsOrderRow: Boolean;
}

// The same, OnAfterGetCurrRecord switching on the trace OnAfterGetRecord adds to.
page 58164 "NB5808 R2 Tree Switch"
{
    PageType = Worksheet;
    SourceTable = "NB5808 R2 Row";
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
                IndentationControls = LineCtl;
                ShowAsTree = true;
                TreeInitialState = ExpandAll;

                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; Editable = IsOrderRow; }
            }
        }
    }

    trigger OnOpenPage()
    var
        I: Integer;
    begin
        for I := 1 to 60 do
            Rec.InsertNumbered(I);
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.WriteTable(true);
    end;

    var
        Trace: Codeunit "NB5808 R2 Trace On";
        IsOrderRow: Boolean;
}

// Row triggers writing another table, and a refresh after an action: main's rows.
page 58165 "NB5808 R2 Refresh Write"
{
    PageType = Worksheet;
    SourceTable = "NB5808 R2 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; Editable = IsOrderRow; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Flip)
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
    var
        Mark: Record "NB5808 R2 Mark";
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Mark.Insert();
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C');
    end;

    var
        Trace: Codeunit "NB5808 R2 Trace";
        IsOrderRow: Boolean;
}

// OnAfterGetCurrRecord writing another table: main's read.
page 58166 "NB5808 R2 Agcr Write"
{
    PageType = Worksheet;
    SourceTable = "NB5808 R2 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; Editable = IsOrderRow; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    var
        Mark: Record "NB5808 R2 Mark";
    begin
        Mark.Insert();
        Trace.Add('C');
    end;

    var
        Trace: Codeunit "NB5808 R2 Trace";
        IsOrderRow: Boolean;
}

// A subscriber of OnAfterGetRecordEvent writing another table: main's read.
page 58167 "NB5808 R2 Sub Write"
{
    PageType = Worksheet;
    SourceTable = "NB5808 R2 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; Editable = IsOrderRow; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C');
    end;

    var
        Trace: Codeunit "NB5808 R2 Trace";
        IsOrderRow: Boolean;
}

// A stored table without code, as the pages of that shape have.
table 58162 "NB5808 R2 Plain"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(3; Quantity; Integer) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

// A List of the shape that grows one block on main (al-vm pages/grow_block.rs `page_grows_one_block`), with a StyleExpr of a
// Text variable: main's rows.
page 58168 "NB5808 R2 Grow Style"
{
    PageType = List;
    SourceTable = "NB5808 R2 Plain";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; StyleExpr = RowStyle; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        RowStyle := 'Strong';
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C');
    end;

    var
        Trace: Codeunit "NB5808 R2 Trace";
        RowStyle: Text;
}

// The tree behind the trace the test switches on.
page 58169 "NB5808 R2 Tree Trace On"
{
    PageType = Worksheet;
    SourceTable = "NB5808 R2 Row";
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
                IndentationControls = LineCtl;
                ShowAsTree = true;
                TreeInitialState = ExpandAll;

                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; Editable = IsOrderRow; }
            }
        }
    }

    trigger OnOpenPage()
    var
        I: Integer;
    begin
        for I := 1 to 60 do
            Rec.InsertNumbered(I);
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C');
    end;

    var
        Trace: Codeunit "NB5808 R2 Trace On";
        IsOrderRow: Boolean;
}

// A table procedure called on Rec: a field assignment.
page 58170 "NB5808 R2 Proc Assigns"
{
    PageType = Worksheet;
    SourceTable = "NB5808 R2 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; Editable = IsOrderRow; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Rec.CalcStatus();
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C');
    end;

    var
        Trace: Codeunit "NB5808 R2 Trace";
        IsOrderRow: Boolean;
}

// A table procedure called on Rec: Next.
page 58171 "NB5808 R2 Proc Steps"
{
    PageType = Worksheet;
    SourceTable = "NB5808 R2 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; Editable = IsOrderRow; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Rec.StepOn();
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C');
    end;

    var
        Trace: Codeunit "NB5808 R2 Trace";
        IsOrderRow: Boolean;
}

// A table procedure called on Rec: SetRange.
page 58172 "NB5808 R2 Proc Filters"
{
    PageType = Worksheet;
    SourceTable = "NB5808 R2 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; Editable = IsOrderRow; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Rec.Narrow();
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C');
    end;

    var
        Trace: Codeunit "NB5808 R2 Trace";
        IsOrderRow: Boolean;
}

// A table procedure called on Rec: a write of the row itself.
page 58173 "NB5808 R2 Proc Modifies"
{
    PageType = Worksheet;
    SourceTable = "NB5808 R2 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; Editable = IsOrderRow; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Rec.Bump();
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C');
    end;

    var
        Trace: Codeunit "NB5808 R2 Trace";
        IsOrderRow: Boolean;
}

// A table procedure called on Rec: a procedure calling one that assigns.
page 58174 "NB5808 R2 Proc Nested"
{
    PageType = Worksheet;
    SourceTable = "NB5808 R2 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; Editable = IsOrderRow; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        Rec.CalcStatusDeeper();
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C');
    end;

    var
        Trace: Codeunit "NB5808 R2 Trace";
        IsOrderRow: Boolean;
}

// A table procedure called on Rec: reads only.
page 58175 "NB5808 R2 Proc Reads"
{
    PageType = Worksheet;
    SourceTable = "NB5808 R2 Row";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineCtl; Rec."Line No.") { ApplicationArea = All; }
                field(QtyCtl; Rec.Quantity) { ApplicationArea = All; Editable = IsOrderRow; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        IsOrderRow := Rec.Kind = Rec.Kind::Order;
        if Rec.IsPositive() then;
        Trace.Add('R');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Trace.Add('C');
    end;

    var
        Trace: Codeunit "NB5808 R2 Trace";
        IsOrderRow: Boolean;
}
