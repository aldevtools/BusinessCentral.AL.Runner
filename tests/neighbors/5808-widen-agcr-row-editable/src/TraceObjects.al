// The pages of the check whether the OnAfterGetRecord runs of the open's read on leave a trace (al-vm pages/open_read_on.rs
// `read_on_leaves_a_trace`): "NB5808 Rec Expr" with an Editable expression over a field of Rec, and OnAfterGetRecord doing
// one thing that outlives it, or nothing.

// OnAfterGetRecord writes a local variable only: no trace.
page 58127 "NB5808 No Trace"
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
    var
        IsOrder: Boolean;
    begin
        IsOrder := Rec.Kind = Rec.Kind::Order;
    end;
}

// OnAfterGetRecord writes a variable of the page.
page 58128 "NB5808 Global Trace"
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
        LastRead := Rec."Code";
    end;

    var
        LastRead: Code[10];
}

// OnAfterGetRecord writes the SingleInstance log.
page 58129 "NB5808 Single Trace"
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

    var
        Log: Codeunit "NB5808 Log";
}

// OnAfterGetRecord inserts a row of another table.
page 58130 "NB5808 Db Trace"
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
    var
        Mark: Record "NB5808 Read Mark";
    begin
        Mark."Line No." := Rec."Line No.";
        if Mark.Insert() then;
    end;
}

// The rows "NB5808 Db Trace" marks as read.
table 58131 "NB5808 Read Mark"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

// OnAfterGetRecord shows a message.
page 58132 "NB5808 Message Trace"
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
        Message('R%1', Rec."Code");
    end;
}

// OnAfterGetRecord calls a procedure of the page that writes a variable of the page.
page 58133 "NB5808 Callee Trace"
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
        NoteRead();
    end;

    local procedure NoteRead()
    begin
        LastRead := Rec."Code";
    end;

    var
        LastRead: Code[10];
}

// No trace of its own; codeunit 58135 writes the SingleInstance log in its OnAfterGetRecordEvent subscriber.
page 58134 "NB5808 Sub Trace"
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
    var
        IsOrder: Boolean;
    begin
        IsOrder := Rec.Kind = Rec.Kind::Order;
    end;
}

// The subscriber of page 58134.
codeunit 58135 "NB5808 Trace Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NB5808 Sub Trace", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure OnAfterGetRecordEvent(var Rec: Record "NB5808 Row")
    var
        Log: Codeunit "NB5808 Log";
    begin
        Log.Add('S' + Rec."Code");
    end;
}

// No trace of its own; page extension 58137 writes the SingleInstance log in its OnAfterGetRecord.
page 58136 "NB5808 Ext Trace Base"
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
    var
        IsOrder: Boolean;
    begin
        IsOrder := Rec.Kind = Rec.Kind::Order;
    end;
}

// An extension's OnAfterGetRecord that writes the SingleInstance log.
pageextension 58137 "NB5808 Ext Trace" extends "NB5808 Ext Trace Base"
{
    trigger OnAfterGetRecord()
    begin
        Log.Add('E' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
}

// A codeunit callee that writes the database, called from OnAfterGetRecord without passing Rec.
codeunit 58138 "NB5808 Db Writer"
{
    procedure MarkRow(LineNo: Integer)
    var
        Mark: Record "NB5808 Read Mark";
    begin
        Mark."Line No." := LineNo;
        if Mark.Insert() then;
    end;
}

// OnAfterGetRecord calls a codeunit that writes another table: reads on (effects/table_write.rs).
page 58139 "NB5808 Db Callee Trace"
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
    var
        Writer: Codeunit "NB5808 Db Writer";
    begin
        Writer.MarkRow(Rec."Line No.");
    end;
}

// OnAfterGetRecord modifies another row of the source table through another record variable: reads on (corpus PR 2580
// DirectMod30_OpenLast).
page 58140 "NB5808 Other Modify"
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
    var
        Other: Record "NB5808 Row";
    begin
        if Other.Get(Rec."Line No." + 20) then begin
            Other.Quantity := 99;
            Other.Modify();
        end;
    end;
}

// OnAfterGetRecord calls Commit: keeps main's read (effects/table_write.rs).
page 58141 "NB5808 Commit Trace"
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
        Commit();
        Log.Add('R' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
}

// Writes a later row of the source table: what a row trigger reaches through Codeunit.Run below.
codeunit 58146 "NB5808 Row Writer"
{
    trigger OnRun()
    var
        Row: Record "NB5808 Row";
    begin
        if Row.Get(21) then begin
            Row.Quantity := 99;
            Row.Modify();
        end;
    end;
}

// Another table whose OnValidate writes the source table.
table 58147 "NB5808 Validated"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Source; Integer)
        {
            trigger OnValidate()
            var
                Row: Record "NB5808 Row";
            begin
                if Row.Get(Source) then begin
                    Row.Quantity := 99;
                    Row.Modify();
                end;
            end;
        }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

// OnAfterGetRecord runs a codeunit instance, whose OnRun modifies a source row: reads on (corpus PR 2580 RunInstMod30_OpenLast).
page 58142 "NB5808 Run Instance"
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
        Writer.Run();
        Log.Add('R' + Rec."Code");
    end;

    var
        Writer: Codeunit "NB5808 Row Writer";
        Log: Codeunit "NB5808 Log";
}

// The same by codeunit id.
page 58143 "NB5808 Run By Id"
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
        Codeunit.Run(Codeunit::"NB5808 Row Writer");
        Log.Add('R' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
}

// OnAfterGetRecord validates a field of another table, whose OnValidate writes the source table: keeps main's read.
page 58144 "NB5808 Validate"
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
        Validated.Validate(Source, 21);
        Log.Add('R' + Rec."Code");
    end;

    var
        Validated: Record "NB5808 Validated";
        Log: Codeunit "NB5808 Log";
}

// OnAfterGetRecord truncates rows of the source table (none here): reads on (corpus PR 2580 TruncLater30_OpenLast).
page 58145 "NB5808 Truncate"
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
    var
        Other: Record "NB5808 Row";
    begin
        Other.SetRange("Line No.", 999999);
        Other.Truncate();
        Log.Add('R' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
}

// OnAfterGetRecord reads another table by Get, which fails for a row the open reads only when it reads on.
page 58148 "NB5808 Missing Mark"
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
        Mark.Get(Rec."Line No.");
    end;

    var
        Mark: Record "NB5808 Read Mark";
}

// OnAfterGetRecord reads a field caption, whose CaptionClass would run AL code: keeps main's read.
page 58149 "NB5808 Field Caption"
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
        if Rec.FieldCaption(Quantity) = '' then;
        Log.Add('R' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
}

// OnAfterGetCurrRecord writes the source table (not measured): keeps main's read.
page 58146 "NB5808 Agcr Write"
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
    var
        Other: Record "NB5808 Row";
    begin
        if Other.Get(21) then
            Other.Modify();
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
}

// OnAfterGetRecord runs DeleteAll on the source table itself, not through a codeunit (not measured): keeps main's read.
page 58147 "NB5808 Page Delete"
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
    var
        Other: Record "NB5808 Row";
    begin
        Other.SetRange("Line No.", 999999);
        Other.DeleteAll();
        Log.Add('R' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
}

// OnAfterGetRecord validates a key field of the source table (not measured): keeps main's read.
page 58131 "NB5808 Key Validate"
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
    var
        Other: Record "NB5808 Row";
    begin
        if Other.Get(21) then
            Other.Validate("Line No.");
        Log.Add('R' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
}

// A row trigger that writes the source table, with a refresh after an action (not measured): the refresh keeps main's rows.
page 58113 "NB5808 Write Actions"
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

    actions
    {
        area(Processing)
        {
            action(FlipEdit)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        Other: Record "NB5808 Row";
    begin
        if Other.Get(21) then
            Other.Modify();
        Log.Add('R' + Rec."Code");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."Code");
    end;

    var
        Log: Codeunit "NB5808 Log";
}

// Without OnAfterGetCurrRecord, Editable over a field of Rec: reads on, and Editable() on the row opened on answers as before.
page 58080 "NB5808 NoAgcr RecExpr"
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
        Flag := Rec.Kind = Rec.Kind::Order;
    end;

    var
        Flag: Boolean;
}

// Without OnAfterGetCurrRecord, Editable over a field of Rec and a page variable: keeps main's read.
page 58081 "NB5808 NoAgcr Mixed"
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
                    Editable = (Rec.Kind = Rec.Kind::Order) and Flag;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Flag := Rec.Kind = Rec.Kind::Order;
    end;

    var
        Flag: Boolean;
}

// Without OnAfterGetCurrRecord, a repeater control over a page variable: keeps main's read.
page 58090 "NB5808 NoAgcr Var Field"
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
                field(FlagCtl; Flag) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Flag := Rec.Kind = Rec.Kind::Order;
    end;

    var
        Flag: Boolean;
}

// Without OnAfterGetCurrRecord, one Editable over a field of Rec and one over a page variable: reads on.
page 58091 "NB5808 NoAgcr Both Kinds"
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
                field(KindCtl; Rec.Kind)
                {
                    ApplicationArea = All;
                    Editable = Flag;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Flag := Rec.Kind = Rec.Kind::Order;
    end;

    var
        Flag: Boolean;
}

// Editable over a field of Rec with OnAfterGetCurrRecord.
page 58102 "NB5808 Agcr RecExpr"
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
        Flag := Rec.Kind = Rec.Kind::Order;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Flag := true;
    end;

    var
        Flag: Boolean;
}

// The same, the expression over a page variable.
page 58104 "NB5808 Agcr VarExpr"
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
                    Editable = Flag;
                }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Flag := Rec.Kind = Rec.Kind::Order;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Seen := true;
    end;

    var
        Flag: Boolean;
        Seen: Boolean;
}
