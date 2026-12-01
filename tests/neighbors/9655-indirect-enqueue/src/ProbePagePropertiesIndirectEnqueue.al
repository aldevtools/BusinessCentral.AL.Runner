// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-page-background-tasks
// Scope: in-scope
// local object: List pages with page code and three CardPart FactBoxes whose third enqueues a page background task through a
//   procedure of the part, whose table field's OnValidate inserts the page's new line, with the properties a real page has, are
//   what is under test
// Fixtures used: own tables 85250 to 85252, pages 85255 to 85257, 85259, 85261 to 85264, 85266, 85268, 85270, codeunits 85253
//   and 85254, 85258, 85260, 85265, 85267, 85269, 85271, test codeunits 85272
// Probe (review of al-runner PR 9713, 2026-11-30): the objects and tests of ListNewLineExtraCodeCodedPageProperties.al (prefix
//   LT NY1: every kind of property at once, and each kind alone), line for line, with one fact changed: each third FactBox
//   enqueues its page background task from OnAfterGetCurrRecord through a local procedure of the part, EnqueueCount, as
//   ListNewLineExtraCodeCodedIndirectEnqueue.al :588 does. The readings and the expected values are those of
//   ListNewLineExtraCodeCodedPageProperties.al.
// Not measured: the procedure called twice or in a loop, a TryFunction procedure, a procedure whose result the trigger uses, a
//   procedure of another object that enqueues.
// BC versions: 27, 28, 29 (CI measured 27.5, 28.5 and 29.0 with the same values as a local BC 29.1 OnPrem w1 container)
table 85250 "LT NY1 Line"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Group Code"; Code[10]) { }
        field(2; "Entry No."; Integer) { AutoIncrement = true; }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            begin
                if "Entry No." = 0 then
                    Insert(true);
                CopyDefaults();
            end;
        }
        field(4; Note; Text[30]) { }
        field(5; Mark; Text[30]) { }
        field(6; Value; Text[30]) { }
        field(7; Shown; Text[30]) { }
        field(8; Status; Text[10]) { }
        field(9; "Style Text"; Text[30]) { }
    }

    keys
    {
        key(PK; "Group Code", "Entry No.") { Clustered = true; }
    }

    // Sets the field that shows the value, as the page's Value control asks.
    procedure ApplyValue()
    begin
        Shown := 'Value ' + Value;
    end;

    // Writes the default detail rows of the line into another table.
    local procedure CopyDefaults()
    var
        Detail: Record "LT NY1 Detail";
        Index: Integer;
    begin
        for Index := 1 to 2 do begin
            Detail.Init();
            Detail."Entry No." := 0;
            Detail."Line Entry No." := "Entry No.";
            Detail.Text := Name + Format(Index);
            Detail.Insert();
        end;
    end;
}

table 85251 "LT NY1 Detail"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; "Line Entry No."; Integer) { }
        field(3; Text; Text[30]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

table 85252 "LT NY1 Stamp"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; "Line Entry No."; Integer) { }
        field(3; Text; Text[30]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

// Marks a line as applied, through the record it is given.
codeunit 85253 "LT NY1 Applier"
{
    procedure Apply(var Line: Record "LT NY1 Line")
    begin
        Line.Status := 'Applied';
        Line.Modify();
    end;
}

// Writes a stamp row for the line into another table.
codeunit 85254 "LT NY1 Stamper"
{
    procedure Stamp(Line: Record "LT NY1 Line")
    var
        Stamp: Record "LT NY1 Stamp";
    begin
        Stamp.Init();
        Stamp."Line Entry No." := Line."Entry No.";
        Stamp.Text := Line.Shown;
        Stamp.Insert();
    end;
}

// FactBox 1: shows the line's fields and a variable its OnAfterGetRecord sets.
page 85255 "LT NY1 Info"
{
    Caption = 'Line Info';
    Editable = false;
    PageType = CardPart;
    SourceTable = "LT NY1 Line";
    UsageCategory = None;
    ApplicationArea = All;
    Extensible = false;

    layout
    {
        area(Content)
        {
            field(Note; Rec.Note) { ApplicationArea = All; Caption = 'Note'; ToolTip = 'Specifies the note.'; }
            field(Mark; Rec.Mark) { ApplicationArea = All; Caption = 'Mark'; ToolTip = 'Specifies the mark.'; }
            field(Info; Info) { ApplicationArea = All; MultiLine = true; ShowCaption = false; ToolTip = 'Specifies the name.'; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Info := Rec.Name;
    end;

    var
        Info: Text;
}

// FactBox 2: a field and an action.
page 85256 "LT NY1 Picture"
{
    Caption = 'Line Picture';
    Editable = false;
    PageType = CardPart;
    SourceTable = "LT NY1 Line";
    UsageCategory = None;
    ApplicationArea = All;
    Extensible = false;

    layout
    {
        area(Content)
        {
            field(Value; Rec.Value) { ApplicationArea = All; ShowCaption = false; ToolTip = 'Specifies the value.'; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ClearValue)
            {
                ApplicationArea = All;
                Caption = 'Clear Value';
                Image = Delete;
                ToolTip = 'Clears the value.';

                trigger OnAction()
                begin
                    Rec.Value := '';
                    Rec.Modify();
                end;
            }
        }
    }
}

// FactBox 3: counts the line's detail rows in a page background task.
page 85257 "LT NY1 Usage"
{
    Caption = 'Line Usage';
    Editable = false;
    Extensible = false;
    PageType = CardPart;
    SourceTable = "LT NY1 Line";
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Counts)
            {
                Caption = 'Counts';
                field(Usage; Usage)
                {
                    ApplicationArea = All;
                    Caption = 'Usage';
                    ToolTip = 'Specifies how many detail rows the line has.';
                    StyleExpr = UsageStyle;

                    trigger OnDrillDown()
                    begin
                        Message(Usage);
                    end;
                }
                field(Total; TempTotal."Entry No.")
                {
                    ApplicationArea = All;
                    Caption = 'Total';
                    ToolTip = 'Specifies a total.';
                    StyleExpr = UsageStyle;
                }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        Usage := '';
        if Rec."Entry No." = 0 then
            exit;
        EnqueueCount();
    end;

    local procedure EnqueueCount()
    var
        Parameters: Dictionary of [Text, Text];
    begin
        Parameters.Add('Entry', Format(Rec."Entry No."));
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NY1 Usage Task", Parameters);
    end;

    trigger OnPageBackgroundTaskCompleted(CompletedTaskId: Integer; Results: Dictionary of [Text, Text])
    begin
        if CompletedTaskId = TaskId then
            Usage := Results.Get('Count');
    end;

    // Clears the count, which the next refresh recomputes.
    procedure ClearUsage()
    begin
        Usage := '';
    end;

    var
        TaskId: Integer;
        Usage: Text;
        UsageStyle: Text;
        TempTotal: Record "LT NY1 Detail" temporary;
}

codeunit 85258 "LT NY1 Usage Task"
{
    trigger OnRun()
    var
        Detail: Record "LT NY1 Detail";
        EntryNo: Integer;
        Results: Dictionary of [Text, Text];
    begin
        Evaluate(EntryNo, Page.GetBackgroundParameters().Get('Entry'));
        Detail.SetRange("Line Entry No.", EntryNo);
        Results.Add('Count', Format(Detail.Count()));
        Page.SetBackgroundTaskResult(Results);
    end;
}

// A List page with OnOpenPage, OnAfterGetRecord and OnDeleteRecord, actions and three FactBoxes, whose page, controls, actions
// and parts also carry captions, tooltips, images, styles, Visible, Editable and Enabled expressions, a CaptionClass, promoted
// and prompting actions, a Notes part and an UpdatePropagation: the Name control's OnValidate sets another field of Rec, saves the
// new line, modifies the row through another record and updates the page; the Value control's OnValidate sets a field through a
// table procedure, saves the row, reads it again, writes another table, passes Rec to a codeunit that sets Status and modifies it,
// calls a procedure of a FactBox and updates the page.
page 85259 "LT NY1 Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NY1 Line";
    UsageCategory = None;
    ApplicationArea = All;
    Extensible = false;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                IndentationColumn = 0;
                Caption = 'Lines';
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;
                    StyleExpr = Rec."Style Text";
                    ToolTip = 'Specifies the name.';

                    trigger OnValidate()
                    begin
                        Rec.Note := 'Resolved';
                        CurrPage.SaveRecord();
                        StampMark(Rec);
                        CurrPage.Update(false);
                    end;
                }
                field(Note; Rec.Note)
                {
                    ApplicationArea = All;
                    Caption = 'Note';
                    ToolTip = 'Specifies the note.';
                    Visible = NoteVisible;
                }
                field(Mark; Rec.Mark)
                {
                    ApplicationArea = All;
                    Caption = 'Mark';
                    Visible = (Rec.Status <> 'Hidden');
                }
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;
                    Editable = ValueEditable;

                    trigger OnValidate()
                    var
                        Stamper: Codeunit "LT NY1 Stamper";
                        Applier: Codeunit "LT NY1 Applier";
                    begin
                        Rec.ApplyValue();
                        CurrPage.SaveRecord();
                        Rec.GetBySystemId(Rec.SystemId);
                        Stamper.Stamp(Rec);
                        Applier.Apply(Rec);
                        CurrPage.Usage.Page.ClearUsage();
                        CurrPage.Update(false);
                    end;
                }
                field(Shown; Rec.Shown)
                {
                    ApplicationArea = All;
                    Caption = 'Shown';
                    Style = Strong;
                    DrillDown = false;
                    Lookup = false;
                }
                field(Status; Rec.Status)
                {
                    ApplicationArea = All;
                    Caption = 'Status';
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(EntryNo; Rec."Entry No.")
                {
                    ApplicationArea = All;
                    Caption = 'Entry No.';
                    BlankZero = true;
                    Editable = false;
                }
                field(Kind; Kind)
                {
                    ApplicationArea = All;
                    CaptionClass = KindHeader[1];
                    Editable = false;
                    ToolTip = 'Specifies the kind.';
                }
            }
        }
        area(FactBoxes)
        {
            systempart(Notes; Notes)
            {
                ApplicationArea = All;
            }
            part(Info; "LT NY1 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NY1 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NY1 Usage")
            {
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            group(Process)
            {
                Caption = 'Process';

                action(MarkLine)
                {
                    ApplicationArea = All;
                    Caption = 'Mark Line';
                    Image = Approve;
                    ToolTip = 'Marks the line.';
                    Visible = NoteVisible;

                    trigger OnAction()
                    begin
                        StampMark(Rec);
                        CurrPage.Update(false);
                    end;
                }
                action(ClearNote)
                {
                    ApplicationArea = All;
                    Caption = 'Clear Note';
                    Enabled = NoteVisible;
                    Image = Delete;
                    ToolTip = 'Clears the note.';

                    trigger OnAction()
                    begin
                        Rec.Note := '';
                        CurrPage.Update(true);
                    end;
                }
            }
        }
        area(Prompting)
        {
            action(Suggest)
            {
                ApplicationArea = All;
                Caption = 'Suggest';
                Image = Sparkle;
                ToolTip = 'Suggests lines.';
                Visible = SuggestVisible;

                trigger OnAction()
                begin
                end;
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Process';
                actionref(MarkLine_Promoted; MarkLine) { }
                actionref(ClearNote_Promoted; ClearNote) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Opened := true;
        NoteVisible := true;
        SuggestVisible := false;
    end;

    trigger OnAfterGetRecord()
    begin
        Kind := '';
        if Opened and (Rec.Note <> '') then
            Kind := 'Noted';
        ValueEditable := true;
        KindHeader[1] := 'Kind';
    end;

    trigger OnDeleteRecord(): Boolean
    begin
        exit(true);
    end;

    local procedure StampMark(Line: Record "LT NY1 Line")
    var
        Other: Record "LT NY1 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        NoteVisible: Boolean;
        SuggestVisible: Boolean;
        ValueEditable: Boolean;
        Kind: Text;
        KindHeader: array[2] of Text[30];
}

codeunit 85260 "LT NY1 Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NY1 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NY1 Lines", Line);
    end;
}

// The parts of the repro of al-runner issue 8849, with no property but PageType and SourceTable: FactBox 1.
page 85261 "LT NY1 Plain Info"
{
    PageType = CardPart;
    SourceTable = "LT NY1 Line";

    layout
    {
        area(Content)
        {
            field(Note; Rec.Note) { ApplicationArea = All; }
            field(Mark; Rec.Mark) { ApplicationArea = All; }
            field(Info; Info) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Info := Rec.Name;
    end;

    var
        Info: Text;
}

// FactBox 2, plain.
page 85262 "LT NY1 Plain Picture"
{
    PageType = CardPart;
    SourceTable = "LT NY1 Line";

    layout
    {
        area(Content)
        {
            field(Value; Rec.Value) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ClearValue)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Value := '';
                    Rec.Modify();
                end;
            }
        }
    }
}

// FactBox 3, plain: counts the line's detail rows in a page background task.
page 85263 "LT NY1 Plain Usage"
{
    PageType = CardPart;
    SourceTable = "LT NY1 Line";

    layout
    {
        area(Content)
        {
            field(Usage; Usage) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        Usage := '';
        if Rec."Entry No." = 0 then
            exit;
        EnqueueCount();
    end;

    local procedure EnqueueCount()
    var
        Parameters: Dictionary of [Text, Text];
    begin
        Parameters.Add('Entry', Format(Rec."Entry No."));
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NY1 Usage Task", Parameters);
    end;

    trigger OnPageBackgroundTaskCompleted(CompletedTaskId: Integer; Results: Dictionary of [Text, Text])
    begin
        if CompletedTaskId = TaskId then
            Usage := Results.Get('Count');
    end;

    // Clears the count, which the next refresh recomputes.
    procedure ClearUsage()
    begin
        Usage := '';
    end;

    var
        TaskId: Integer;
        Usage: Text;
}

// The page of the repro of al-runner issue 8849 with the page's own properties of the repro (Caption, Editable, Extensible)
// and the repeater's (IndentationColumn, Caption), and the plain parts.
page 85264 "LT NY1 Page Lines"
{
    PageType = List;
    SourceTable = "LT NY1 Line";
    AutoSplitKey = true;
    ApplicationArea = All;
    UsageCategory = None;
    Caption = 'Lines';
    Editable = true;
    Extensible = false;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                IndentationColumn = 0;
                Caption = 'Lines';
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Note := 'Resolved';
                        CurrPage.SaveRecord();
                        StampMark(Rec);
                        CurrPage.Update(false);
                    end;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field(Mark; Rec.Mark) { ApplicationArea = All; }
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Stamper: Codeunit "LT NY1 Stamper";
                        Applier: Codeunit "LT NY1 Applier";
                    begin
                        Rec.ApplyValue();
                        CurrPage.SaveRecord();
                        Rec.GetBySystemId(Rec.SystemId);
                        Stamper.Stamp(Rec);
                        Applier.Apply(Rec);
                        CurrPage.Usage.Page.ClearUsage();
                        CurrPage.Update(false);
                    end;
                }
                field(Shown; Rec.Shown) { ApplicationArea = All; }
                field(Status; Rec.Status) { ApplicationArea = All; }
                field(Kind; Kind) { ApplicationArea = All; Editable = false; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "LT NY1 Plain Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NY1 Plain Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NY1 Plain Usage")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(MarkLine)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    StampMark(Rec);
                    CurrPage.Update(false);
                end;
            }
            action(ClearNote)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Note := '';
                    CurrPage.Update(true);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Opened := true;
    end;

    trigger OnAfterGetRecord()
    begin
        Kind := '';
        if Opened and (Rec.Note <> '') then
            Kind := 'Noted';
    end;

    trigger OnDeleteRecord(): Boolean
    begin
        exit(true);
    end;

    local procedure StampMark(Line: Record "LT NY1 Line")
    var
        Other: Record "LT NY1 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 85265 "LT NY1 Page Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NY1 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NY1 Page Lines", Line);
    end;
}

// The page of the repro of al-runner issue 8849 with the control properties of the repro (Caption, ToolTip, StyleExpr,
// Style, BlankZero, DrillDown, Lookup, ObsoleteState, CaptionClass, Visible and Editable expressions), and the plain parts.
page 85266 "LT NY1 Control Lines"
{
    PageType = List;
    SourceTable = "LT NY1 Line";
    AutoSplitKey = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;
                    StyleExpr = Rec."Style Text";
                    ToolTip = 'Specifies the name.';

                    trigger OnValidate()
                    begin
                        Rec.Note := 'Resolved';
                        CurrPage.SaveRecord();
                        StampMark(Rec);
                        CurrPage.Update(false);
                    end;
                }
                field(Note; Rec.Note)
                {
                    ApplicationArea = All;
                    Caption = 'Note';
                    ToolTip = 'Specifies the note.';
                    Visible = NoteVisible;
                }
                field(Mark; Rec.Mark)
                {
                    ApplicationArea = All;
                    Caption = 'Mark';
                    Visible = (Rec.Status <> 'Hidden');
                }
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;
                    Editable = ValueEditable;

                    trigger OnValidate()
                    var
                        Stamper: Codeunit "LT NY1 Stamper";
                        Applier: Codeunit "LT NY1 Applier";
                    begin
                        Rec.ApplyValue();
                        CurrPage.SaveRecord();
                        Rec.GetBySystemId(Rec.SystemId);
                        Stamper.Stamp(Rec);
                        Applier.Apply(Rec);
                        CurrPage.Usage.Page.ClearUsage();
                        CurrPage.Update(false);
                    end;
                }
                field(Shown; Rec.Shown)
                {
                    ApplicationArea = All;
                    Caption = 'Shown';
                    Style = Strong;
                    DrillDown = false;
                    Lookup = false;
                }
                field(Status; Rec.Status)
                {
                    ApplicationArea = All;
                    Caption = 'Status';
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(EntryNo; Rec."Entry No.")
                {
                    ApplicationArea = All;
                    Caption = 'Entry No.';
                    BlankZero = true;
                    Editable = false;
                }
                field(Kind; Kind)
                {
                    ApplicationArea = All;
                    CaptionClass = KindHeader[1];
                    Editable = false;
                    ToolTip = 'Specifies the kind.';
                }
            }
        }
        area(FactBoxes)
        {
            part(Info; "LT NY1 Plain Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NY1 Plain Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NY1 Plain Usage")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(MarkLine)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    StampMark(Rec);
                    CurrPage.Update(false);
                end;
            }
            action(ClearNote)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Note := '';
                    CurrPage.Update(true);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Opened := true;
        NoteVisible := true;
    end;

    trigger OnAfterGetRecord()
    begin
        Kind := '';
        if Opened and (Rec.Note <> '') then
            Kind := 'Noted';
        ValueEditable := true;
        KindHeader[1] := 'Kind';
    end;

    trigger OnDeleteRecord(): Boolean
    begin
        exit(true);
    end;

    local procedure StampMark(Line: Record "LT NY1 Line")
    var
        Other: Record "LT NY1 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
        NoteVisible: Boolean;
        ValueEditable: Boolean;
        KindHeader: array[2] of Text[30];
}

codeunit 85267 "LT NY1 Control Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NY1 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NY1 Control Lines", Line);
    end;
}

// The page of the repro of al-runner issue 8849 with the actions of the repro (a group, Caption, Image, ToolTip, Visible and
// Enabled expressions, a Prompting action, promoted actionrefs), and the plain parts.
page 85268 "LT NY1 Action Lines"
{
    PageType = List;
    SourceTable = "LT NY1 Line";
    AutoSplitKey = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Note := 'Resolved';
                        CurrPage.SaveRecord();
                        StampMark(Rec);
                        CurrPage.Update(false);
                    end;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field(Mark; Rec.Mark) { ApplicationArea = All; }
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Stamper: Codeunit "LT NY1 Stamper";
                        Applier: Codeunit "LT NY1 Applier";
                    begin
                        Rec.ApplyValue();
                        CurrPage.SaveRecord();
                        Rec.GetBySystemId(Rec.SystemId);
                        Stamper.Stamp(Rec);
                        Applier.Apply(Rec);
                        CurrPage.Usage.Page.ClearUsage();
                        CurrPage.Update(false);
                    end;
                }
                field(Shown; Rec.Shown) { ApplicationArea = All; }
                field(Status; Rec.Status) { ApplicationArea = All; }
                field(Kind; Kind) { ApplicationArea = All; Editable = false; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "LT NY1 Plain Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NY1 Plain Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NY1 Plain Usage")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            group(Process)
            {
                Caption = 'Process';

                action(MarkLine)
                {
                    ApplicationArea = All;
                    Caption = 'Mark Line';
                    Image = Approve;
                    ToolTip = 'Marks the line.';
                    Visible = NoteVisible;

                    trigger OnAction()
                    begin
                        StampMark(Rec);
                        CurrPage.Update(false);
                    end;
                }
                action(ClearNote)
                {
                    ApplicationArea = All;
                    Caption = 'Clear Note';
                    Enabled = NoteVisible;
                    Image = Delete;
                    ToolTip = 'Clears the note.';

                    trigger OnAction()
                    begin
                        Rec.Note := '';
                        CurrPage.Update(true);
                    end;
                }
            }
        }
        area(Prompting)
        {
            action(Suggest)
            {
                ApplicationArea = All;
                Caption = 'Suggest';
                Image = Sparkle;
                ToolTip = 'Suggests lines.';
                Visible = SuggestVisible;

                trigger OnAction()
                begin
                end;
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Process';
                actionref(MarkLine_Promoted; MarkLine) { }
                actionref(ClearNote_Promoted; ClearNote) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Opened := true;
        NoteVisible := true;
        SuggestVisible := false;
    end;

    trigger OnAfterGetRecord()
    begin
        Kind := '';
        if Opened and (Rec.Note <> '') then
            Kind := 'Noted';
    end;

    trigger OnDeleteRecord(): Boolean
    begin
        exit(true);
    end;

    local procedure StampMark(Line: Record "LT NY1 Line")
    var
        Other: Record "LT NY1 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
        NoteVisible: Boolean;
        SuggestVisible: Boolean;
}

codeunit 85269 "LT NY1 Action Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NY1 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NY1 Action Lines", Line);
    end;
}

// The page of the repro of al-runner issue 8849 with the FactBoxes area of the repro (a Notes systempart, UpdatePropagation
// = SubPart, a part without ApplicationArea) over the repro's parts with their properties.
page 85270 "LT NY1 Part Lines"
{
    PageType = List;
    SourceTable = "LT NY1 Line";
    AutoSplitKey = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.Note := 'Resolved';
                        CurrPage.SaveRecord();
                        StampMark(Rec);
                        CurrPage.Update(false);
                    end;
                }
                field(Note; Rec.Note) { ApplicationArea = All; }
                field(Mark; Rec.Mark) { ApplicationArea = All; }
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Stamper: Codeunit "LT NY1 Stamper";
                        Applier: Codeunit "LT NY1 Applier";
                    begin
                        Rec.ApplyValue();
                        CurrPage.SaveRecord();
                        Rec.GetBySystemId(Rec.SystemId);
                        Stamper.Stamp(Rec);
                        Applier.Apply(Rec);
                        CurrPage.Usage.Page.ClearUsage();
                        CurrPage.Update(false);
                    end;
                }
                field(Shown; Rec.Shown) { ApplicationArea = All; }
                field(Status; Rec.Status) { ApplicationArea = All; }
                field(Kind; Kind) { ApplicationArea = All; Editable = false; }
            }
        }
        area(FactBoxes)
        {
            systempart(Notes; Notes)
            {
                ApplicationArea = All;
            }
            part(Info; "LT NY1 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NY1 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NY1 Usage")
            {
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(MarkLine)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    StampMark(Rec);
                    CurrPage.Update(false);
                end;
            }
            action(ClearNote)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Note := '';
                    CurrPage.Update(true);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Opened := true;
    end;

    trigger OnAfterGetRecord()
    begin
        Kind := '';
        if Opened and (Rec.Note <> '') then
            Kind := 'Noted';
    end;

    trigger OnDeleteRecord(): Boolean
    begin
        exit(true);
    end;

    local procedure StampMark(Line: Record "LT NY1 Line")
    var
        Other: Record "LT NY1 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 85271 "LT NY1 Part Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NY1 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NY1 Part Lines", Line);
    end;
}

codeunit 85272 "LT NY1 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;
        TypedValue: Text;

    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure NewLine_PageWithCaptionsStylesAndPropertyExpressions_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NY1 Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure NewLine_PageWithItsOwnPageProperties_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NY1 Page Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('ControlHandler')]
    procedure NewLine_PageWithControlProperties_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NY1 Control Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('ActionHandler')]
    procedure NewLine_PageWithActionProperties_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NY1 Action Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('PartHandler')]
    procedure NewLine_PageWithPartProperties_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NY1 Part Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [ModalPageHandler]
    procedure LinesHandler(var Lines: TestPage "LT NY1 Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PageHandler(var Lines: TestPage "LT NY1 Page Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ControlHandler(var Lines: TestPage "LT NY1 Control Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ActionHandler(var Lines: TestPage "LT NY1 Action Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PartHandler(var Lines: TestPage "LT NY1 Part Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Lines.OK().Invoke();
    end;

    local procedure Initialize()
    var
        Line: Record "LT NY1 Line";
        Detail: Record "LT NY1 Detail";
        Stamp: Record "LT NY1 Stamp";
    begin
        Line.DeleteAll();
        Detail.DeleteAll();
        Stamp.DeleteAll();
        Commit();
        Shown := '';
        TypedValue := 'V';
    end;

    local procedure Rows() Result: Text
    var
        Line: Record "LT NY1 Line";
    begin
        Line.SetRange("Group Code", 'G1');
        if Line.FindSet() then
            repeat
                Result += Line.Name + '/' + Line.Note + '/' + Line.Mark + '/' + Line.Value + '/' + Line.Shown + '/' + Line.Status + ';';
            until Line.Next() = 0;
    end;

    local procedure Details() Result: Text
    var
        Detail: Record "LT NY1 Detail";
    begin
        if Detail.FindSet() then
            repeat
                Result += Detail.Text + ';';
            until Detail.Next() = 0;
    end;

    local procedure Stamps() Result: Text
    var
        Stamp: Record "LT NY1 Stamp";
    begin
        if Stamp.FindSet() then
            repeat
                Result += Stamp.Text + ';';
            until Stamp.Next() = 0;
    end;


    local procedure Check(What: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected <%2>, found <%3>.', What, Expected, Actual);
    end;
}
