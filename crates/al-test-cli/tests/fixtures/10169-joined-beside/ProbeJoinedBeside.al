// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-visible-property
// Scope: in-scope
// local object: sorted List pages with page code and three CardPart FactBoxes whose third enqueues a page background task,
//   whose table field's OnValidate inserts the page's new line, and whose action's Visible joins two comparisons, beside an
//   array element control, a cuegroup FactBox, a FactBox enqueuing through a procedure, a later Value control whose
//   TableRelation has three field and three const conditions, and controls with literal properties, each alone and all at
//   once, are what is under test
// Fixtures used: own enums 54600, 54630, 54646, tables 54601 to 54603, 54631 to 54634, 54647 to 54650, pages 54606 to 54608,
//   54610 to 54613, 54615, 54617, 54619, 54621, 54623, 54625, 54627, 54637 to 54639, 54641, 54643, 54653 to 54655, 54657,
//   54659, codeunits 54604 and 54605, 54609, 54614, 54616, 54618, 54620, 54622, 54624, 54626, 54628, 54635 and 54636, 54640,
//   54642, 54644, 54651 and 54652, 54656, 54658, 54660, test codeunits 54629, 54645, 54661
// Probe (al-runner issue 10169, its open items "action Visible joined with or beside an array-element control and a
//   cue-group FactBox" (earlier 10114), "action Visible joined with or beside the later Value control's TableRelation"
//   (earlier 10116) and "the six items above come from one partner page and pass only together"): each fact alone beside
//   both joined forms of ListNewLineExtraCodeCodedActionVisibleJoined.al (pull request 1720), (Rec.Source =
//   Rec.Source::Manual) and (Rec."Source No." <> 0) (:553) and (Rec.Source = Rec.Source::Manual) or (Rec.Source =
//   Rec.Source::Copied) (:567), each false on the new line, and all of them at once, built line for line from merged cells.
//   LT NW4: the objects of the sorted page with every property kind of
//   ListNewLineExtraCodeCodedPagePropertiesActionVisibleJoined.al (pull request 1853, prefix LT NQ4 there, :1164-:2313),
//   whose And (:1841) and Or (:2079) pages are copied with one change each: the Kind control bound to Kind[1] of an
//   array[2] of Text[30] with its CaptionClass KindHeader[1] (the fact of ListNewLineExtraCodeCodedArrayElementControl.al,
//   pull request 1693, on the control the partner page binds), the third FactBox's Counts group made a cuegroup, keeping
//   its Caption and Total control, with the Hits field of ListNewLineExtraCodeCodedCueGroupPart.al (pull request 1694,
//   :200-:210) added and the Text control Usage outside it as there (:197), the third FactBox enqueuing through a local
//   procedure as ListNewLineExtraCodeCodedIndirectEnqueue.al (pull request 1695, :202-:205) does, and the three at once
//   (the page of the partner's repro without its literal control); the cell and readings of 1853's sorted every-kind cells.
//   LT NW5: the objects and the eight cells of ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al (pull
//   request 1845, prefix LT NS3 there), whose page (:296) is copied with MarkLine's Visible set to each joined form, with
//   1720's Source enum and Source and Source No. fields added. LT NW6: the objects of LT NW4 with 1845's Choice table, the
//   Value field's OnValidate and the Checked and Slot No. fields, and an And and an Or page carrying every fact: Kind[1],
//   the cuegroup FactBox enqueuing through a procedure, 1845's Value control (:328-:334) and Checked control, and before
//   the Value control the partner page's fourteen literal controls as the Many page of LT NB0 in
//   ListNewLineExtraCodeCodedSortedViewLiteralFacts.al (same pull request) carries them (Remark with Editable = true and
//   Style = None, five with Editable = true alone, eight with Visible = false and Editable = true), eleven of them also
//   with a Caption, DrillDown = false, Lookup = false, a Visible expression (not on the hidden ones) and the Obsolete
//   properties as LT NA0's All pages there, with 1845's eight cells each. Every handler also reads MarkLine's Visible()
//   after each SetValue, as 1809 and 1853 do since pull request 1907, and LT NW6's handlers read the six visible
//   literal controls before OK, as LT NB0's Many cell does. The expected values are those of 1853 and 1845, with these
//   readings added. Each literal fact alone is measured in ListNewLineExtraCodeCodedSortedViewLiteralFacts.al. Measured
//   on a local BC 29.1 OnPrem w1 container (29.1.57326.57497).
// Not measured: an action invoked; the joined forms true on the new line; which of the partner's controls carry which
//   of the other properties (here the first eleven carry all of them); the six-condition relation on the sorted page with
//   every property kind without the other facts (al-runner issue 10022, pull request 1897:
//   ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSixShapes.al :55835, prefix LT NU6); other relation
//   condition counts, a landing control with a TableRelation, and a table field with a TableRelation of its own beside a
//   joined Visible; a joined Visible on another action or with another operator than and/or.
// BC versions: 27, 28, 29

// LT NW4: each clause of the issue alone beside the joined Visible. The objects of the sorted page with every property
// kind of ListNewLineExtraCodeCodedPagePropertiesActionVisibleJoined.al (prefix LT NQ4 there, from :1164) line for line,
// with its And and Or pages copied once per clause: an array element control
// (ListNewLineExtraCodeCodedArrayElementControl.al), a cuegroup FactBox (ListNewLineExtraCodeCodedCueGroupPart.al), a
// FactBox enqueuing through a procedure (ListNewLineExtraCodeCodedIndirectEnqueue.al), and the three at once.
// The values of the line's Source, as in ListNewLineExtraCodeCodedActionVisibleJoined.al :20.
enum 54600 "LT NW4 Source"
{
    Extensible = false;

    value(0; None) { }
    value(1; Manual) { }
    value(2; Copied) { }
}

table 54601 "LT NW4 Line"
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
        field(10; "Sort No."; Integer) { }
        field(11; Source; Enum "LT NW4 Source") { }
        field(12; "Source No."; Integer) { }
    }

    keys
    {
        key(PK; "Group Code", "Entry No.") { Clustered = true; }
        key(BySort; "Group Code", "Sort No.") { }
    }

    // Numbers a new line after the last line of its group.
    trigger OnInsert()
    var
        Last: Record "LT NW4 Line";
    begin
        Last.SetCurrentKey("Sort No.");
        Last.SetRange("Group Code", "Group Code");
        if Last.FindLast() then
            "Sort No." := Last."Sort No." + 10;
    end;

    // Sets the field that shows the value, as the page's Value control asks.
    procedure ApplyValue()
    begin
        Shown := 'Value ' + Value;
    end;

    // Writes the default detail rows of the line into another table.
    local procedure CopyDefaults()
    var
        Detail: Record "LT NW4 Detail";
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

table 54602 "LT NW4 Detail"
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

table 54603 "LT NW4 Stamp"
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
codeunit 54604 "LT NW4 Applier"
{
    procedure Apply(var Line: Record "LT NW4 Line")
    begin
        Line.Status := 'Applied';
        Line.Modify();
    end;
}

// Writes a stamp row for the line into another table.
codeunit 54605 "LT NW4 Stamper"
{
    procedure Stamp(Line: Record "LT NW4 Line")
    var
        Stamp: Record "LT NW4 Stamp";
    begin
        Stamp.Init();
        Stamp."Line Entry No." := Line."Entry No.";
        Stamp.Text := Line.Shown;
        Stamp.Insert();
    end;
}

// FactBox 1: shows the line's fields and a variable its OnAfterGetRecord sets.
page 54606 "LT NW4 Info"
{
    Caption = 'Line Info';
    Editable = false;
    PageType = CardPart;
    SourceTable = "LT NW4 Line";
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
page 54607 "LT NW4 Picture"
{
    Caption = 'Line Picture';
    Editable = false;
    PageType = CardPart;
    SourceTable = "LT NW4 Line";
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
page 54608 "LT NW4 Usage"
{
    Caption = 'Line Usage';
    Editable = false;
    Extensible = false;
    PageType = CardPart;
    SourceTable = "LT NW4 Line";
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
    var
        Parameters: Dictionary of [Text, Text];
    begin
        Usage := '';
        if Rec."Entry No." = 0 then
            exit;
        Parameters.Add('Entry', Format(Rec."Entry No."));
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NW4 Usage Task", Parameters);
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
        TempTotal: Record "LT NW4 Detail" temporary;
}

codeunit 54609 "LT NW4 Usage Task"
{
    trigger OnRun()
    var
        Detail: Record "LT NW4 Detail";
        EntryNo: Integer;
        Results: Dictionary of [Text, Text];
    begin
        Evaluate(EntryNo, Page.GetBackgroundParameters().Get('Entry'));
        Detail.SetRange("Line Entry No.", EntryNo);
        Results.Add('Count', Format(Detail.Count()));
        Page.SetBackgroundTaskResult(Results);
    end;
}

// FactBox 3 with a cuegroup: the Usage part of the sorted page with every property kind, whose Counts group is a cuegroup with
// its Caption and its Total control, and with the Integer field Hits of ListNewLineExtraCodeCodedCueGroupPart.al (:200-:210:
// DrillDown = true, Style = Unfavorable and an OnDrillDown) added before Total; the Text control Usage stands outside the
// cuegroup, as there (:197), with all its properties and its OnDrillDown.
page 54610 "LT NW4 Cue Usage"
{
    Caption = 'Line Usage';
    Editable = false;
    Extensible = false;
    PageType = CardPart;
    SourceTable = "LT NW4 Line";
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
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
            cuegroup(Counts)
            {
                Caption = 'Counts';
                field(Hits; Hits)
                {
                    ApplicationArea = All;
                    DrillDown = true;
                    Style = Unfavorable;

                    trigger OnDrillDown()
                    begin
                        Hits := 0;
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
    var
        Parameters: Dictionary of [Text, Text];
    begin
        Usage := '';
        if Rec."Entry No." = 0 then
            exit;
        Parameters.Add('Entry', Format(Rec."Entry No."));
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NW4 Usage Task", Parameters);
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
        TempTotal: Record "LT NW4 Detail" temporary;
        Hits: Integer;
}

// FactBox 3 enqueuing through a procedure: the Usage part of the sorted page with every property kind, whose
// OnAfterGetCurrRecord enqueues its page background task through a local procedure, StartCount, as
// ListNewLineExtraCodeCodedIndirectEnqueue.al's EnqueueCount does (:202, :205).
page 54611 "LT NW4 Indirect Usage"
{
    Caption = 'Line Usage';
    Editable = false;
    Extensible = false;
    PageType = CardPart;
    SourceTable = "LT NW4 Line";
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
        StartCount();
    end;

    // Enqueues the count of the line's detail rows.
    local procedure StartCount()
    var
        Parameters: Dictionary of [Text, Text];
    begin
        Parameters.Add('Entry', Format(Rec."Entry No."));
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NW4 Usage Task", Parameters);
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
        TempTotal: Record "LT NW4 Detail" temporary;
}

// FactBox 3 with both: the cuegroup of the Cue Usage part and the procedure of the Indirect Usage part.
page 54612 "LT NW4 Cue Indirect Usage"
{
    Caption = 'Line Usage';
    Editable = false;
    Extensible = false;
    PageType = CardPart;
    SourceTable = "LT NW4 Line";
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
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
            cuegroup(Counts)
            {
                Caption = 'Counts';
                field(Hits; Hits)
                {
                    ApplicationArea = All;
                    DrillDown = true;
                    Style = Unfavorable;

                    trigger OnDrillDown()
                    begin
                        Hits := 0;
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
        StartCount();
    end;

    // Enqueues the count of the line's detail rows.
    local procedure StartCount()
    var
        Parameters: Dictionary of [Text, Text];
    begin
        Parameters.Add('Entry', Format(Rec."Entry No."));
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NW4 Usage Task", Parameters);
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
        TempTotal: Record "LT NW4 Detail" temporary;
        Hits: Integer;
}

// The And page of the sorted page with every property kind (MarkLine's Visible (Rec.Source = Rec.Source::Manual) and
// (Rec."Source No." <> 0), false on the new line, as ListNewLineExtraCodeCodedActionVisibleJoined.al :553), whose Kind control
// shows Kind[1], an element of an array[2] of Text[30], with its CaptionClass KindHeader[1].
page 54613 "LT NW4 Array And Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NW4 Line";
    SourceTableView = sorting("Sort No.") order(ascending);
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
                        Stamper: Codeunit "LT NW4 Stamper";
                        Applier: Codeunit "LT NW4 Applier";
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
                field(Kind; Kind[1])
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
            part(Info; "LT NW4 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NW4 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NW4 Usage")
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
                    Visible = (Rec.Source = Rec.Source::Manual) and (Rec."Source No." <> 0);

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
        Kind[1] := '';
        if Opened and (Rec.Note <> '') then
            Kind[1] := 'Noted';
        ValueEditable := true;
        KindHeader[1] := 'Kind';
    end;

    trigger OnDeleteRecord(): Boolean
    begin
        exit(true);
    end;

    local procedure StampMark(Line: Record "LT NW4 Line")
    var
        Other: Record "LT NW4 Line";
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
        Kind: array[2] of Text[30];
        KindHeader: array[2] of Text[30];
}

codeunit 54614 "LT NW4 Array And Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NW4 Array And Lines", Line);
    end;
}

// The Or page of the sorted page with every property kind (MarkLine's Visible (Rec.Source = Rec.Source::Manual) or (Rec.Source
// = Rec.Source::Copied), false on the new line, as ListNewLineExtraCodeCodedActionVisibleJoined.al :567), whose Kind control
// shows Kind[1], an element of an array[2] of Text[30], with its CaptionClass KindHeader[1].
page 54615 "LT NW4 Array Or Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NW4 Line";
    SourceTableView = sorting("Sort No.") order(ascending);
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
                        Stamper: Codeunit "LT NW4 Stamper";
                        Applier: Codeunit "LT NW4 Applier";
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
                field(Kind; Kind[1])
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
            part(Info; "LT NW4 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NW4 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NW4 Usage")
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
                    Visible = (Rec.Source = Rec.Source::Manual) or (Rec.Source = Rec.Source::Copied);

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
        Kind[1] := '';
        if Opened and (Rec.Note <> '') then
            Kind[1] := 'Noted';
        ValueEditable := true;
        KindHeader[1] := 'Kind';
    end;

    trigger OnDeleteRecord(): Boolean
    begin
        exit(true);
    end;

    local procedure StampMark(Line: Record "LT NW4 Line")
    var
        Other: Record "LT NW4 Line";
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
        Kind: array[2] of Text[30];
        KindHeader: array[2] of Text[30];
}

codeunit 54616 "LT NW4 Array Or Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NW4 Array Or Lines", Line);
    end;
}

// The And page of the sorted page with every property kind (MarkLine's Visible (Rec.Source = Rec.Source::Manual) and
// (Rec."Source No." <> 0), false on the new line, as ListNewLineExtraCodeCodedActionVisibleJoined.al :553), whose third FactBox
// is the Cue Usage part.
page 54617 "LT NW4 Cue And Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NW4 Line";
    SourceTableView = sorting("Sort No.") order(ascending);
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
                        Stamper: Codeunit "LT NW4 Stamper";
                        Applier: Codeunit "LT NW4 Applier";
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
            part(Info; "LT NW4 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NW4 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NW4 Cue Usage")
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
                    Visible = (Rec.Source = Rec.Source::Manual) and (Rec."Source No." <> 0);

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

    local procedure StampMark(Line: Record "LT NW4 Line")
    var
        Other: Record "LT NW4 Line";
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

codeunit 54618 "LT NW4 Cue And Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NW4 Cue And Lines", Line);
    end;
}

// The Or page of the sorted page with every property kind (MarkLine's Visible (Rec.Source = Rec.Source::Manual) or (Rec.Source
// = Rec.Source::Copied), false on the new line, as ListNewLineExtraCodeCodedActionVisibleJoined.al :567), whose third FactBox
// is the Cue Usage part.
page 54619 "LT NW4 Cue Or Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NW4 Line";
    SourceTableView = sorting("Sort No.") order(ascending);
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
                        Stamper: Codeunit "LT NW4 Stamper";
                        Applier: Codeunit "LT NW4 Applier";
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
            part(Info; "LT NW4 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NW4 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NW4 Cue Usage")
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
                    Visible = (Rec.Source = Rec.Source::Manual) or (Rec.Source = Rec.Source::Copied);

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

    local procedure StampMark(Line: Record "LT NW4 Line")
    var
        Other: Record "LT NW4 Line";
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

codeunit 54620 "LT NW4 Cue Or Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NW4 Cue Or Lines", Line);
    end;
}

// The And page of the sorted page with every property kind (MarkLine's Visible (Rec.Source = Rec.Source::Manual) and
// (Rec."Source No." <> 0), false on the new line, as ListNewLineExtraCodeCodedActionVisibleJoined.al :553), whose third FactBox
// is the Indirect Usage part.
page 54621 "LT NW4 Indirect And Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NW4 Line";
    SourceTableView = sorting("Sort No.") order(ascending);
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
                        Stamper: Codeunit "LT NW4 Stamper";
                        Applier: Codeunit "LT NW4 Applier";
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
            part(Info; "LT NW4 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NW4 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NW4 Indirect Usage")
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
                    Visible = (Rec.Source = Rec.Source::Manual) and (Rec."Source No." <> 0);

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

    local procedure StampMark(Line: Record "LT NW4 Line")
    var
        Other: Record "LT NW4 Line";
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

codeunit 54622 "LT NW4 Indirect And Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NW4 Indirect And Lines", Line);
    end;
}

// The Or page of the sorted page with every property kind (MarkLine's Visible (Rec.Source = Rec.Source::Manual) or (Rec.Source
// = Rec.Source::Copied), false on the new line, as ListNewLineExtraCodeCodedActionVisibleJoined.al :567), whose third FactBox
// is the Indirect Usage part.
page 54623 "LT NW4 Indirect Or Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NW4 Line";
    SourceTableView = sorting("Sort No.") order(ascending);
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
                        Stamper: Codeunit "LT NW4 Stamper";
                        Applier: Codeunit "LT NW4 Applier";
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
            part(Info; "LT NW4 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NW4 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NW4 Indirect Usage")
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
                    Visible = (Rec.Source = Rec.Source::Manual) or (Rec.Source = Rec.Source::Copied);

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

    local procedure StampMark(Line: Record "LT NW4 Line")
    var
        Other: Record "LT NW4 Line";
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

codeunit 54624 "LT NW4 Indirect Or Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NW4 Indirect Or Lines", Line);
    end;
}

// The And page of the sorted page with every property kind (MarkLine's Visible (Rec.Source = Rec.Source::Manual) and
// (Rec."Source No." <> 0), false on the new line, as ListNewLineExtraCodeCodedActionVisibleJoined.al :553), with the three
// facts of the pages above at once: the Kind[1] control and the Cue Indirect Usage part.
page 54625 "LT NW4 Three And Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NW4 Line";
    SourceTableView = sorting("Sort No.") order(ascending);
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
                        Stamper: Codeunit "LT NW4 Stamper";
                        Applier: Codeunit "LT NW4 Applier";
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
                field(Kind; Kind[1])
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
            part(Info; "LT NW4 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NW4 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NW4 Cue Indirect Usage")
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
                    Visible = (Rec.Source = Rec.Source::Manual) and (Rec."Source No." <> 0);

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
        Kind[1] := '';
        if Opened and (Rec.Note <> '') then
            Kind[1] := 'Noted';
        ValueEditable := true;
        KindHeader[1] := 'Kind';
    end;

    trigger OnDeleteRecord(): Boolean
    begin
        exit(true);
    end;

    local procedure StampMark(Line: Record "LT NW4 Line")
    var
        Other: Record "LT NW4 Line";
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
        Kind: array[2] of Text[30];
        KindHeader: array[2] of Text[30];
}

codeunit 54626 "LT NW4 Three And Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NW4 Three And Lines", Line);
    end;
}

// The Or page of the sorted page with every property kind (MarkLine's Visible (Rec.Source = Rec.Source::Manual) or (Rec.Source
// = Rec.Source::Copied), false on the new line, as ListNewLineExtraCodeCodedActionVisibleJoined.al :567), with the three facts
// of the pages above at once: the Kind[1] control and the Cue Indirect Usage part.
page 54627 "LT NW4 Three Or Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NW4 Line";
    SourceTableView = sorting("Sort No.") order(ascending);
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
                        Stamper: Codeunit "LT NW4 Stamper";
                        Applier: Codeunit "LT NW4 Applier";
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
                field(Kind; Kind[1])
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
            part(Info; "LT NW4 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NW4 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NW4 Cue Indirect Usage")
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
                    Visible = (Rec.Source = Rec.Source::Manual) or (Rec.Source = Rec.Source::Copied);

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
        Kind[1] := '';
        if Opened and (Rec.Note <> '') then
            Kind[1] := 'Noted';
        ValueEditable := true;
        KindHeader[1] := 'Kind';
    end;

    trigger OnDeleteRecord(): Boolean
    begin
        exit(true);
    end;

    local procedure StampMark(Line: Record "LT NW4 Line")
    var
        Other: Record "LT NW4 Line";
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
        Kind: array[2] of Text[30];
        KindHeader: array[2] of Text[30];
}

codeunit 54628 "LT NW4 Three Or Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NW4 Three Or Lines", Line);
    end;
}

codeunit 54629 "LT NW4 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;
        TypedValue: Text;

    [Test]
    [HandlerFunctions('ArrayAndHandler')]
    procedure NewLine_ActionVisibleJoinedWithAndBesideArrayElementControl_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW4 Array And Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('ArrayOrHandler')]
    procedure NewLine_ActionVisibleJoinedWithOrBesideArrayElementControl_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW4 Array Or Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('CueAndHandler')]
    procedure NewLine_ActionVisibleJoinedWithAndBesideCueGroupFactBox_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW4 Cue And Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('CueOrHandler')]
    procedure NewLine_ActionVisibleJoinedWithOrBesideCueGroupFactBox_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW4 Cue Or Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('IndirectAndHandler')]
    procedure NewLine_ActionVisibleJoinedWithAndBesideFactBoxEnqueuingThroughProcedure_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW4 Indirect And Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('IndirectOrHandler')]
    procedure NewLine_ActionVisibleJoinedWithOrBesideFactBoxEnqueuingThroughProcedure_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW4 Indirect Or Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('ThreeAndHandler')]
    procedure NewLine_ActionVisibleJoinedWithAndBesideArrayElementAndCueGroupFactBoxEnqueuingThroughProcedure_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW4 Three And Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('ThreeOrHandler')]
    procedure NewLine_ActionVisibleJoinedWithOrBesideArrayElementAndCueGroupFactBoxEnqueuingThroughProcedure_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW4 Three Or Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [ModalPageHandler]
    procedure ArrayAndHandler(var Lines: TestPage "LT NW4 Array And Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ArrayOrHandler(var Lines: TestPage "LT NW4 Array Or Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure CueAndHandler(var Lines: TestPage "LT NW4 Cue And Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure CueOrHandler(var Lines: TestPage "LT NW4 Cue Or Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure IndirectAndHandler(var Lines: TestPage "LT NW4 Indirect And Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure IndirectOrHandler(var Lines: TestPage "LT NW4 Indirect Or Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ThreeAndHandler(var Lines: TestPage "LT NW4 Three And Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ThreeOrHandler(var Lines: TestPage "LT NW4 Three Or Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.OK().Invoke();
    end;

    local procedure Initialize()
    var
        Line: Record "LT NW4 Line";
        Detail: Record "LT NW4 Detail";
        Stamp: Record "LT NW4 Stamp";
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
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", 'G1');
        if Line.FindSet() then
            repeat
                Result += Line.Name + '/' + Line.Note + '/' + Line.Mark + '/' + Line.Value + '/' + Line.Shown + '/' + Line.Status + ';';
            until Line.Next() = 0;
    end;

    local procedure Details() Result: Text
    var
        Detail: Record "LT NW4 Detail";
    begin
        if Detail.FindSet() then
            repeat
                Result += Detail.Text + ';';
            until Detail.Next() = 0;
    end;

    local procedure Stamps() Result: Text
    var
        Stamp: Record "LT NW4 Stamp";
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

// LT NW5: the six-condition relation alone beside the joined Visible. The objects of
// ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al (prefix LT NS3 there) line for line, with the Source enum
// and the Source and Source No. fields of ListNewLineExtraCodeCodedActionVisibleJoined.al.
// The values of the line's Source, as in ListNewLineExtraCodeCodedActionVisibleJoined.al :20.
enum 54630 "LT NW5 Source"
{
    Extensible = false;

    value(0; None) { }
    value(1; Manual) { }
    value(2; Copied) { }
}

table 54631 "LT NW5 Line"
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
        field(6; Value; Text[30])
        {
            trigger OnValidate()
            begin
                Shown := '';
                Checked := 'Checked';
            end;
        }
        field(7; Shown; Text[30]) { }
        field(8; Status; Text[10]) { }
        // Written only by the OnValidate of Value.
        field(9; Checked; Text[10]) { }
        field(10; "Sort No."; Integer) { }
        field(11; "Slot No."; Integer) { }
        field(12; Source; Enum "LT NW5 Source") { }
        field(13; "Source No."; Integer) { }
    }

    keys
    {
        key(PK; "Group Code", "Entry No.") { Clustered = true; }
        key(BySort; "Group Code", "Sort No.") { }
    }

    // Numbers a new line after the last line of its group.
    trigger OnInsert()
    var
        Last: Record "LT NW5 Line";
    begin
        Last.SetCurrentKey("Sort No.");
        Last.SetRange("Group Code", "Group Code");
        if Last.FindLast() then
            "Sort No." := Last."Sort No." + 10;
    end;

    // Sets the field that shows the value, as the page's Value control asks.
    procedure ApplyValue()
    begin
        Shown := 'Value ' + Value;
    end;

    // Writes the default detail rows of the line into another table.
    local procedure CopyDefaults()
    var
        Detail: Record "LT NW5 Detail";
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

table 54632 "LT NW5 Detail"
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

table 54633 "LT NW5 Stamp"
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

// The values a line may choose from; the page's Value control looks them up. Each cell but the first adds one row.
table 54634 "LT NW5 Choice"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Group Code"; Code[10]) { }
        field(2; "Line Entry No."; Integer) { }
        field(3; Value; Text[30]) { }
        field(4; Active; Boolean) { }
        field(5; "Slot No."; Integer) { }
        field(6; Blocked; Boolean) { }
        field(7; "Choice Type"; Option) { OptionMembers = Free,Listed; }
    }

    keys
    {
        key(PK; "Group Code", "Line Entry No.", Value) { Clustered = true; }
    }
}

// Marks a line as applied, through the record it is given.
codeunit 54635 "LT NW5 Applier"
{
    procedure Apply(var Line: Record "LT NW5 Line")
    begin
        Line.Status := 'Applied';
        Line.Modify();
    end;
}

// Writes a stamp row for the line into another table.
codeunit 54636 "LT NW5 Stamper"
{
    procedure Stamp(Line: Record "LT NW5 Line")
    var
        Stamp: Record "LT NW5 Stamp";
    begin
        Stamp.Init();
        Stamp."Line Entry No." := Line."Entry No.";
        Stamp.Text := Line.Shown;
        Stamp.Insert();
    end;
}

// FactBox 1: shows the line's fields and a variable its OnAfterGetRecord sets.
page 54637 "LT NW5 Info"
{
    PageType = CardPart;
    SourceTable = "LT NW5 Line";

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

// FactBox 2: a field and an action.
page 54638 "LT NW5 Picture"
{
    PageType = CardPart;
    SourceTable = "LT NW5 Line";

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

// FactBox 3: counts the line's detail rows in a page background task.
page 54639 "LT NW5 Usage"
{
    PageType = CardPart;
    SourceTable = "LT NW5 Line";

    layout
    {
        area(Content)
        {
            field(Usage; Usage) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        Parameters: Dictionary of [Text, Text];
    begin
        Usage := '';
        if Rec."Entry No." = 0 then
            exit;
        Parameters.Add('Entry', Format(Rec."Entry No."));
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NW5 Usage Task", Parameters);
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

codeunit 54640 "LT NW5 Usage Task"
{
    trigger OnRun()
    var
        Detail: Record "LT NW5 Detail";
        EntryNo: Integer;
        Results: Dictionary of [Text, Text];
    begin
        Evaluate(EntryNo, Page.GetBackgroundParameters().Get('Entry'));
        Detail.SetRange("Line Entry No.", EntryNo);
        Results.Add('Count', Format(Detail.Count()));
        Page.SetBackgroundTaskResult(Results);
    end;
}

// The page of ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al (:296), whose Value control carries the
// TableRelation with three field and three const conditions, with MarkLine's Visible (Rec.Source = Rec.Source::Manual) and
// (Rec."Source No." <> 0), false on the new line, as ListNewLineExtraCodeCodedActionVisibleJoined.al :553.
page 54641 "LT NW5 And Lines"
{
    PageType = List;
    SourceTable = "LT NW5 Line";
    SourceTableView = sorting("Sort No.") order(ascending);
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
                    Editable = ValueEditable;
                    Lookup = false;
                    ToolTip = 'Specifies the value.';
                    TableRelation = "LT NW5 Choice".Value where("Group Code" = field("Group Code"), "Line Entry No." = field("Entry No."), "Slot No." = field("Slot No."), Active = const(true), Blocked = const(false), "Choice Type" = const(Listed));

                    trigger OnValidate()
                    var
                        Stamper: Codeunit "LT NW5 Stamper";
                        Applier: Codeunit "LT NW5 Applier";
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
                field(Checked; Rec.Checked) { ApplicationArea = All; }
                field(Kind; Kind) { ApplicationArea = All; Editable = false; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "LT NW5 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NW5 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NW5 Usage")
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
                Visible = (Rec.Source = Rec.Source::Manual) and (Rec."Source No." <> 0);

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
        ValueEditable := true;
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

    local procedure StampMark(Line: Record "LT NW5 Line")
    var
        Other: Record "LT NW5 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        ValueEditable: Boolean;
        Kind: Text;
}

codeunit 54642 "LT NW5 And Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW5 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NW5 And Lines", Line);
    end;
}

// The page of ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al (:296), whose Value control carries the
// TableRelation with three field and three const conditions, with MarkLine's Visible (Rec.Source = Rec.Source::Manual) or
// (Rec.Source = Rec.Source::Copied), false on the new line, as ListNewLineExtraCodeCodedActionVisibleJoined.al :567.
page 54643 "LT NW5 Or Lines"
{
    PageType = List;
    SourceTable = "LT NW5 Line";
    SourceTableView = sorting("Sort No.") order(ascending);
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
                    Editable = ValueEditable;
                    Lookup = false;
                    ToolTip = 'Specifies the value.';
                    TableRelation = "LT NW5 Choice".Value where("Group Code" = field("Group Code"), "Line Entry No." = field("Entry No."), "Slot No." = field("Slot No."), Active = const(true), Blocked = const(false), "Choice Type" = const(Listed));

                    trigger OnValidate()
                    var
                        Stamper: Codeunit "LT NW5 Stamper";
                        Applier: Codeunit "LT NW5 Applier";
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
                field(Checked; Rec.Checked) { ApplicationArea = All; }
                field(Kind; Kind) { ApplicationArea = All; Editable = false; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "LT NW5 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NW5 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NW5 Usage")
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
                Visible = (Rec.Source = Rec.Source::Manual) or (Rec.Source = Rec.Source::Copied);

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
        ValueEditable := true;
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

    local procedure StampMark(Line: Record "LT NW5 Line")
    var
        Other: Record "LT NW5 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        ValueEditable: Boolean;
        Kind: Text;
}

codeunit 54644 "LT NW5 Or Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW5 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NW5 Or Lines", Line);
    end;
}

codeunit 54645 "LT NW5 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;
        TypedValue: Text;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_ActionVisibleJoinedWithAndBesideLaterSetValueRelatedNoRowFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW5 And Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_ActionVisibleJoinedWithAndBesideLaterSetValueRelatedRowOfTheLineFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW5 And Opener";
    begin
        Initialize();
        AddChoice(0, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_ActionVisibleJoinedWithAndBesideLaterSetValueRelatedRowInactiveFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW5 And Opener";
    begin
        Initialize();
        AddChoice(0, false, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_ActionVisibleJoinedWithAndBesideLaterSetValueRelatedRowOfOtherLineFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW5 And Opener";
    begin
        Initialize();
        AddChoice(1, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'other', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_ActionVisibleJoinedWithAndBesideLaterSetValueRelatedRowOfTheLineInOtherCaseFieldWithCode_KeepsTypedValue()
    var
        Opener: Codeunit "LT NW5 And Opener";
    begin
        Initialize();
        AddChoice(0, true, 'v');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_ActionVisibleJoinedWithAndBesideLaterSetValueRelatedRowOfTheLineStartsWithTypedFieldWithCode_KeepsTypedValue()
    var
        Opener: Codeunit "LT NW5 And Opener";
    begin
        Initialize();
        AddChoice(0, true, 'VX');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_ActionVisibleJoinedWithAndBesideLaterSetValueRelatedRowInOtherSlotFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW5 And Opener";
    begin
        Initialize();
        AddSlotChoice(0, 1, false);
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_ActionVisibleJoinedWithAndBesideLaterSetValueRelatedRowBlockedFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW5 And Opener";
    begin
        Initialize();
        AddSlotChoice(0, 0, true);
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinedWithOrBesideLaterSetValueRelatedNoRowFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW5 Or Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinedWithOrBesideLaterSetValueRelatedRowOfTheLineFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW5 Or Opener";
    begin
        Initialize();
        AddChoice(0, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinedWithOrBesideLaterSetValueRelatedRowInactiveFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW5 Or Opener";
    begin
        Initialize();
        AddChoice(0, false, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinedWithOrBesideLaterSetValueRelatedRowOfOtherLineFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW5 Or Opener";
    begin
        Initialize();
        AddChoice(1, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'other', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinedWithOrBesideLaterSetValueRelatedRowOfTheLineInOtherCaseFieldWithCode_KeepsTypedValue()
    var
        Opener: Codeunit "LT NW5 Or Opener";
    begin
        Initialize();
        AddChoice(0, true, 'v');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinedWithOrBesideLaterSetValueRelatedRowOfTheLineStartsWithTypedFieldWithCode_KeepsTypedValue()
    var
        Opener: Codeunit "LT NW5 Or Opener";
    begin
        Initialize();
        AddChoice(0, true, 'VX');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinedWithOrBesideLaterSetValueRelatedRowInOtherSlotFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW5 Or Opener";
    begin
        Initialize();
        AddSlotChoice(0, 1, false);
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinedWithOrBesideLaterSetValueRelatedRowBlockedFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW5 Or Opener";
    begin
        Initialize();
        AddSlotChoice(0, 0, true);
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [ModalPageHandler]
    procedure AndHandler(var Lines: TestPage "LT NW5 And Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Checked.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure OrHandler(var Lines: TestPage "LT NW5 Or Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Checked.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.OK().Invoke();
    end;

    local procedure Initialize()
    var
        Line: Record "LT NW5 Line";
        Detail: Record "LT NW5 Detail";
        Stamp: Record "LT NW5 Stamp";
        Choice: Record "LT NW5 Choice";
    begin
        Line.DeleteAll();
        Detail.DeleteAll();
        Stamp.DeleteAll();
        Choice.DeleteAll();
        Commit();
        Shown := '';
        TypedValue := 'V';
    end;

    local procedure Rows() Result: Text
    var
        Line: Record "LT NW5 Line";
    begin
        Line.SetRange("Group Code", 'G1');
        if Line.FindSet() then
            repeat
                Result += Line.Name + '/' + Line.Note + '/' + Line.Mark + '/' + Line.Value + '/' + Line.Shown + '/' + Line.Status + '/' + Line.Checked + ';';
            until Line.Next() = 0;
    end;

    local procedure Details() Result: Text
    var
        Detail: Record "LT NW5 Detail";
    begin
        if Detail.FindSet() then
            repeat
                Result += Detail.Text + ';';
            until Detail.Next() = 0;
    end;

    local procedure Stamps() Result: Text
    var
        Stamp: Record "LT NW5 Stamp";
    begin
        if Stamp.FindSet() then
            repeat
                Result += Stamp.Text + ';';
            until Stamp.Next() = 0;
    end;

    // Inserts the choice Value for group G1 and the line the next new line becomes plus Offset, active or not: the line's
    // AutoIncrement number is read from a row inserted and deleted in another group first.
    local procedure AddChoice(Offset: Integer; Active: Boolean; Value: Text[30])
    var
        Line: Record "LT NW5 Line";
        Choice: Record "LT NW5 Choice";
    begin
        Line."Group Code" := 'G0';
        Line.Insert();
        Choice."Group Code" := 'G1';
        Choice."Line Entry No." := Line."Entry No." + 1 + Offset;
        Choice.Value := Value;
        Choice.Active := Active;
        Choice."Choice Type" := Choice."Choice Type"::Listed;
        Choice.Insert();
        Line.Delete();
        Commit();
    end;

    // Whether the choice row's line is the line the page saved: same or other.
    local procedure AddSlotChoice(Offset: Integer; Slot: Integer; Blocked: Boolean)
    var
        Line: Record "LT NW5 Line";
        Choice: Record "LT NW5 Choice";
    begin
        Line."Group Code" := 'G0';
        Line.Insert();
        Choice."Group Code" := 'G1';
        Choice."Line Entry No." := Line."Entry No." + 1 + Offset;
        Choice.Value := 'V';
        Choice.Active := true;
        Choice."Slot No." := Slot;
        Choice.Blocked := Blocked;
        Choice."Choice Type" := Choice."Choice Type"::Listed;
        Choice.Insert();
        Line.Delete();
        Commit();
    end;

    local procedure ChoiceLine(): Text
    var
        Line: Record "LT NW5 Line";
        Choice: Record "LT NW5 Choice";
    begin
        Line.SetRange("Group Code", 'G1');
        if not (Line.FindFirst() and Choice.FindFirst()) then
            exit('none');
        if Choice."Line Entry No." = Line."Entry No." then
            exit('same');
        exit('other');
    end;

    local procedure Check(What: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected <%2>, found <%3>.', What, Expected, Actual);
    end;
}

// LT NW6: every fact at once beside the joined Visible: the objects of LT NW4 with the Choice table and the Value field's
// OnValidate of LT NW5, and an And and an Or page carrying the array element control, the cuegroup FactBox enqueuing through
// a procedure, the six-condition relation and the partner page's fourteen literal controls.
// The values of the line's Source, as in ListNewLineExtraCodeCodedActionVisibleJoined.al :20.
enum 54646 "LT NW6 Source"
{
    Extensible = false;

    value(0; None) { }
    value(1; Manual) { }
    value(2; Copied) { }
}

table 54647 "LT NW6 Line"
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
        field(6; Value; Text[30])
        {
            trigger OnValidate()
            begin
                Shown := '';
                Checked := 'Checked';
            end;
        }
        field(7; Shown; Text[30]) { }
        field(8; Status; Text[10]) { }
        field(9; "Style Text"; Text[30]) { }
        field(10; "Sort No."; Integer) { }
        field(11; Source; Enum "LT NW6 Source") { }
        field(12; "Source No."; Integer) { }
        // Written only by the OnValidate of Value.
        field(13; Checked; Text[10]) { }
        field(14; "Slot No."; Integer) { }
        field(15; Remark; Text[30]) { }
        field(16; Comment; Text[30]) { }
        field(17; Hint; Text[30]) { }
        field(18; Comment2; Text[30]) { }
        field(19; Comment3; Text[30]) { }
        field(20; Comment4; Text[30]) { }
        field(21; Comment5; Text[30]) { }
        field(22; Hint2; Text[30]) { }
        field(23; Hint3; Text[30]) { }
        field(24; Hint4; Text[30]) { }
        field(25; Hint5; Text[30]) { }
        field(26; Hint6; Text[30]) { }
        field(27; Hint7; Text[30]) { }
        field(28; Hint8; Text[30]) { }
    }

    keys
    {
        key(PK; "Group Code", "Entry No.") { Clustered = true; }
        key(BySort; "Group Code", "Sort No.") { }
    }

    // Numbers a new line after the last line of its group.
    trigger OnInsert()
    var
        Last: Record "LT NW6 Line";
    begin
        Last.SetCurrentKey("Sort No.");
        Last.SetRange("Group Code", "Group Code");
        if Last.FindLast() then
            "Sort No." := Last."Sort No." + 10;
    end;

    // Sets the field that shows the value, as the page's Value control asks.
    procedure ApplyValue()
    begin
        Shown := 'Value ' + Value;
    end;

    // Writes the default detail rows of the line into another table.
    local procedure CopyDefaults()
    var
        Detail: Record "LT NW6 Detail";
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

table 54648 "LT NW6 Detail"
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

table 54649 "LT NW6 Stamp"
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

// The values a line may choose from; the page's Value control looks them up. Each cell but the first adds one row.
table 54650 "LT NW6 Choice"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Group Code"; Code[10]) { }
        field(2; "Line Entry No."; Integer) { }
        field(3; Value; Text[30]) { }
        field(4; Active; Boolean) { }
        field(5; "Slot No."; Integer) { }
        field(6; Blocked; Boolean) { }
        field(7; "Choice Type"; Option) { OptionMembers = Free,Listed; }
    }

    keys
    {
        key(PK; "Group Code", "Line Entry No.", Value) { Clustered = true; }
    }
}

// Marks a line as applied, through the record it is given.
codeunit 54651 "LT NW6 Applier"
{
    procedure Apply(var Line: Record "LT NW6 Line")
    begin
        Line.Status := 'Applied';
        Line.Modify();
    end;
}

// Writes a stamp row for the line into another table.
codeunit 54652 "LT NW6 Stamper"
{
    procedure Stamp(Line: Record "LT NW6 Line")
    var
        Stamp: Record "LT NW6 Stamp";
    begin
        Stamp.Init();
        Stamp."Line Entry No." := Line."Entry No.";
        Stamp.Text := Line.Shown;
        Stamp.Insert();
    end;
}

// FactBox 1: shows the line's fields and a variable its OnAfterGetRecord sets.
page 54653 "LT NW6 Info"
{
    Caption = 'Line Info';
    Editable = false;
    PageType = CardPart;
    SourceTable = "LT NW6 Line";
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
page 54654 "LT NW6 Picture"
{
    Caption = 'Line Picture';
    Editable = false;
    PageType = CardPart;
    SourceTable = "LT NW6 Line";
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

// FactBox 3: the Usage part of the sorted page with every property kind with the cuegroup and the procedure of LT NW4's Cue
// Indirect Usage part.
page 54655 "LT NW6 Usage"
{
    Caption = 'Line Usage';
    Editable = false;
    Extensible = false;
    PageType = CardPart;
    SourceTable = "LT NW6 Line";
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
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
            cuegroup(Counts)
            {
                Caption = 'Counts';
                field(Hits; Hits)
                {
                    ApplicationArea = All;
                    DrillDown = true;
                    Style = Unfavorable;

                    trigger OnDrillDown()
                    begin
                        Hits := 0;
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
        StartCount();
    end;

    // Enqueues the count of the line's detail rows.
    local procedure StartCount()
    var
        Parameters: Dictionary of [Text, Text];
    begin
        Parameters.Add('Entry', Format(Rec."Entry No."));
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NW6 Usage Task", Parameters);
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
        TempTotal: Record "LT NW6 Detail" temporary;
        Hits: Integer;
}

codeunit 54656 "LT NW6 Usage Task"
{
    trigger OnRun()
    var
        Detail: Record "LT NW6 Detail";
        EntryNo: Integer;
        Results: Dictionary of [Text, Text];
    begin
        Evaluate(EntryNo, Page.GetBackgroundParameters().Get('Entry'));
        Detail.SetRange("Line Entry No.", EntryNo);
        Results.Add('Count', Format(Detail.Count()));
        Page.SetBackgroundTaskResult(Results);
    end;
}

// The And page of the sorted page with every property kind (MarkLine's Visible (Rec.Source = Rec.Source::Manual) and
// (Rec."Source No." <> 0), false on the new line, as ListNewLineExtraCodeCodedActionVisibleJoined.al :553) with every fact of
// the probe at once: the Kind[1] control of LT NW4's Array pages, the Usage part above, the Value control of
// ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al (:328-:334: Lookup = false, a ToolTip and the TableRelation
// with three field and three const conditions) over a table field with an OnValidate of its own, a Checked control, and before
// the Value control the fourteen literal controls of LT NB0's Many page of ListNewLineExtraCodeCodedSortedViewLiteralFacts.al
// (Remark with Editable = true and Style = None, Comment to Comment5 with Editable = true alone, Hint to Hint8 with Visible =
// false and Editable = true), eleven of them (Remark, Comment to Comment5, Hint to Hint5) also with a Caption, DrillDown =
// false, Lookup = false, a Visible expression (not on the hidden ones) and the Obsolete properties, as LT NA0's All pages.
page 54657 "LT NW6 And Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NW6 Line";
    SourceTableView = sorting("Sort No.") order(ascending);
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
                field(Remark; Rec.Remark)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Remark';
                    Editable = true;
                    Style = None;
                    DrillDown = false;
                    Lookup = false;
                    Visible = (Rec.Status <> 'Hidden');
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Comment; Rec.Comment)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Comment';
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    Visible = (Rec.Status <> 'Hidden');
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Comment2; Rec.Comment2)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Comment2';
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    Visible = (Rec.Status <> 'Hidden');
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Comment3; Rec.Comment3)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Comment3';
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    Visible = (Rec.Status <> 'Hidden');
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Comment4; Rec.Comment4)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Comment4';
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    Visible = (Rec.Status <> 'Hidden');
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Comment5; Rec.Comment5)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Comment5';
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    Visible = (Rec.Status <> 'Hidden');
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Hint; Rec.Hint)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Hint';
                    Visible = false;
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Hint2; Rec.Hint2)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Hint2';
                    Visible = false;
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Hint3; Rec.Hint3)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Hint3';
                    Visible = false;
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Hint4; Rec.Hint4)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Hint4';
                    Visible = false;
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Hint5; Rec.Hint5)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Hint5';
                    Visible = false;
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Hint6; Rec.Hint6) { ApplicationArea = All; Visible = false; Editable = true; }
                field(Hint7; Rec.Hint7) { ApplicationArea = All; Visible = false; Editable = true; }
                field(Hint8; Rec.Hint8) { ApplicationArea = All; Visible = false; Editable = true; }
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;
                    Editable = ValueEditable;
                    Lookup = false;
                    ToolTip = 'Specifies the value.';
                    TableRelation = "LT NW6 Choice".Value where("Group Code" = field("Group Code"), "Line Entry No." = field("Entry No."), "Slot No." = field("Slot No."), Active = const(true), Blocked = const(false), "Choice Type" = const(Listed));

                    trigger OnValidate()
                    var
                        Stamper: Codeunit "LT NW6 Stamper";
                        Applier: Codeunit "LT NW6 Applier";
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
                field(Checked; Rec.Checked) { ApplicationArea = All; }
                field(EntryNo; Rec."Entry No.")
                {
                    ApplicationArea = All;
                    Caption = 'Entry No.';
                    BlankZero = true;
                    Editable = false;
                }
                field(Kind; Kind[1])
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
            part(Info; "LT NW6 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NW6 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NW6 Usage")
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
                    Visible = (Rec.Source = Rec.Source::Manual) and (Rec."Source No." <> 0);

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
        Kind[1] := '';
        if Opened and (Rec.Note <> '') then
            Kind[1] := 'Noted';
        ValueEditable := true;
        KindHeader[1] := 'Kind';
    end;

    trigger OnDeleteRecord(): Boolean
    begin
        exit(true);
    end;

    local procedure StampMark(Line: Record "LT NW6 Line")
    var
        Other: Record "LT NW6 Line";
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
        Kind: array[2] of Text[30];
        KindHeader: array[2] of Text[30];
}

codeunit 54658 "LT NW6 And Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW6 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NW6 And Lines", Line);
    end;
}

// The Or page of the sorted page with every property kind (MarkLine's Visible (Rec.Source = Rec.Source::Manual) or (Rec.Source
// = Rec.Source::Copied), false on the new line, as ListNewLineExtraCodeCodedActionVisibleJoined.al :567) with every fact of the
// probe at once: the Kind[1] control of LT NW4's Array pages, the Usage part above, the Value control of
// ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al (:328-:334: Lookup = false, a ToolTip and the TableRelation
// with three field and three const conditions) over a table field with an OnValidate of its own, a Checked control, and before
// the Value control the fourteen literal controls of LT NB0's Many page of ListNewLineExtraCodeCodedSortedViewLiteralFacts.al
// (Remark with Editable = true and Style = None, Comment to Comment5 with Editable = true alone, Hint to Hint8 with Visible =
// false and Editable = true), eleven of them (Remark, Comment to Comment5, Hint to Hint5) also with a Caption, DrillDown =
// false, Lookup = false, a Visible expression (not on the hidden ones) and the Obsolete properties, as LT NA0's All pages.
page 54659 "LT NW6 Or Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NW6 Line";
    SourceTableView = sorting("Sort No.") order(ascending);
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
                field(Remark; Rec.Remark)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Remark';
                    Editable = true;
                    Style = None;
                    DrillDown = false;
                    Lookup = false;
                    Visible = (Rec.Status <> 'Hidden');
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Comment; Rec.Comment)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Comment';
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    Visible = (Rec.Status <> 'Hidden');
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Comment2; Rec.Comment2)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Comment2';
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    Visible = (Rec.Status <> 'Hidden');
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Comment3; Rec.Comment3)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Comment3';
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    Visible = (Rec.Status <> 'Hidden');
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Comment4; Rec.Comment4)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Comment4';
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    Visible = (Rec.Status <> 'Hidden');
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Comment5; Rec.Comment5)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Comment5';
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    Visible = (Rec.Status <> 'Hidden');
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Hint; Rec.Hint)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Hint';
                    Visible = false;
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Hint2; Rec.Hint2)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Hint2';
                    Visible = false;
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Hint3; Rec.Hint3)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Hint3';
                    Visible = false;
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Hint4; Rec.Hint4)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Hint4';
                    Visible = false;
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Hint5; Rec.Hint5)
                {
                    ApplicationArea = All;
                    Caption = 'Caption of Hint5';
                    Visible = false;
                    Editable = true;
                    DrillDown = false;
                    Lookup = false;
                    ObsoleteState = Pending;
                    ObsoleteTag = '1.0';
                    ObsoleteReason = 'Kept for older layouts.';
                }
                field(Hint6; Rec.Hint6) { ApplicationArea = All; Visible = false; Editable = true; }
                field(Hint7; Rec.Hint7) { ApplicationArea = All; Visible = false; Editable = true; }
                field(Hint8; Rec.Hint8) { ApplicationArea = All; Visible = false; Editable = true; }
                field(Value; Rec.Value)
                {
                    ApplicationArea = All;
                    Editable = ValueEditable;
                    Lookup = false;
                    ToolTip = 'Specifies the value.';
                    TableRelation = "LT NW6 Choice".Value where("Group Code" = field("Group Code"), "Line Entry No." = field("Entry No."), "Slot No." = field("Slot No."), Active = const(true), Blocked = const(false), "Choice Type" = const(Listed));

                    trigger OnValidate()
                    var
                        Stamper: Codeunit "LT NW6 Stamper";
                        Applier: Codeunit "LT NW6 Applier";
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
                field(Checked; Rec.Checked) { ApplicationArea = All; }
                field(EntryNo; Rec."Entry No.")
                {
                    ApplicationArea = All;
                    Caption = 'Entry No.';
                    BlankZero = true;
                    Editable = false;
                }
                field(Kind; Kind[1])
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
            part(Info; "LT NW6 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NW6 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NW6 Usage")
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
                    Visible = (Rec.Source = Rec.Source::Manual) or (Rec.Source = Rec.Source::Copied);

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
        Kind[1] := '';
        if Opened and (Rec.Note <> '') then
            Kind[1] := 'Noted';
        ValueEditable := true;
        KindHeader[1] := 'Kind';
    end;

    trigger OnDeleteRecord(): Boolean
    begin
        exit(true);
    end;

    local procedure StampMark(Line: Record "LT NW6 Line")
    var
        Other: Record "LT NW6 Line";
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
        Kind: array[2] of Text[30];
        KindHeader: array[2] of Text[30];
}

codeunit 54660 "LT NW6 Or Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW6 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NW6 Or Lines", Line);
    end;
}

codeunit 54661 "LT NW6 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;
        TypedValue: Text;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedWithAndLaterSetValueRelatedNoRow_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW6 And Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedWithAndLaterSetValueRelatedRowOfTheLine_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW6 And Opener";
    begin
        Initialize();
        AddChoice(0, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedWithAndLaterSetValueRelatedRowInactive_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW6 And Opener";
    begin
        Initialize();
        AddChoice(0, false, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedWithAndLaterSetValueRelatedRowOfOtherLine_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW6 And Opener";
    begin
        Initialize();
        AddChoice(1, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'other', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedWithAndLaterSetValueRelatedRowOfTheLineInOtherCase_KeepsTypedValue()
    var
        Opener: Codeunit "LT NW6 And Opener";
    begin
        Initialize();
        AddChoice(0, true, 'v');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedWithAndLaterSetValueRelatedRowOfTheLineStartsWithTyped_KeepsTypedValue()
    var
        Opener: Codeunit "LT NW6 And Opener";
    begin
        Initialize();
        AddChoice(0, true, 'VX');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedWithAndLaterSetValueRelatedRowInOtherSlot_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW6 And Opener";
    begin
        Initialize();
        AddSlotChoice(0, 1, false);
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedWithAndLaterSetValueRelatedRowBlocked_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW6 And Opener";
    begin
        Initialize();
        AddSlotChoice(0, 0, true);
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedWithOrLaterSetValueRelatedNoRow_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW6 Or Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedWithOrLaterSetValueRelatedRowOfTheLine_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW6 Or Opener";
    begin
        Initialize();
        AddChoice(0, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedWithOrLaterSetValueRelatedRowInactive_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW6 Or Opener";
    begin
        Initialize();
        AddChoice(0, false, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedWithOrLaterSetValueRelatedRowOfOtherLine_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW6 Or Opener";
    begin
        Initialize();
        AddChoice(1, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'other', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedWithOrLaterSetValueRelatedRowOfTheLineInOtherCase_KeepsTypedValue()
    var
        Opener: Codeunit "LT NW6 Or Opener";
    begin
        Initialize();
        AddChoice(0, true, 'v');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedWithOrLaterSetValueRelatedRowOfTheLineStartsWithTyped_KeepsTypedValue()
    var
        Opener: Codeunit "LT NW6 Or Opener";
    begin
        Initialize();
        AddChoice(0, true, 'VX');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedWithOrLaterSetValueRelatedRowInOtherSlot_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW6 Or Opener";
    begin
        Initialize();
        AddSlotChoice(0, 1, false);
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedWithOrLaterSetValueRelatedRowBlocked_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NW6 Or Opener";
    begin
        Initialize();
        AddSlotChoice(0, 0, true);
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=No remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [ModalPageHandler]
    procedure AndHandler(var Lines: TestPage "LT NW6 And Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Checked.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Shown += 'remark=' + Lines.Remark.Value() + ' ';
        Shown += 'comment=' + Lines.Comment.Value() + ' ';
        Shown += 'comment2=' + Lines.Comment2.Value() + ' ';
        Shown += 'comment3=' + Lines.Comment3.Value() + ' ';
        Shown += 'comment4=' + Lines.Comment4.Value() + ' ';
        Shown += 'comment5=' + Lines.Comment5.Value() + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure OrHandler(var Lines: TestPage "LT NW6 Or Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Checked.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Shown += 'remark=' + Lines.Remark.Value() + ' ';
        Shown += 'comment=' + Lines.Comment.Value() + ' ';
        Shown += 'comment2=' + Lines.Comment2.Value() + ' ';
        Shown += 'comment3=' + Lines.Comment3.Value() + ' ';
        Shown += 'comment4=' + Lines.Comment4.Value() + ' ';
        Shown += 'comment5=' + Lines.Comment5.Value() + ' ';
        Lines.OK().Invoke();
    end;

    local procedure Initialize()
    var
        Line: Record "LT NW6 Line";
        Detail: Record "LT NW6 Detail";
        Stamp: Record "LT NW6 Stamp";
        Choice: Record "LT NW6 Choice";
    begin
        Line.DeleteAll();
        Detail.DeleteAll();
        Stamp.DeleteAll();
        Choice.DeleteAll();
        Commit();
        Shown := '';
        TypedValue := 'V';
    end;

    local procedure Rows() Result: Text
    var
        Line: Record "LT NW6 Line";
    begin
        Line.SetRange("Group Code", 'G1');
        if Line.FindSet() then
            repeat
                Result += Line.Name + '/' + Line.Note + '/' + Line.Mark + '/' + Line.Value + '/' + Line.Shown + '/' + Line.Status + '/' + Line.Checked + ';';
            until Line.Next() = 0;
    end;

    local procedure Details() Result: Text
    var
        Detail: Record "LT NW6 Detail";
    begin
        if Detail.FindSet() then
            repeat
                Result += Detail.Text + ';';
            until Detail.Next() = 0;
    end;

    local procedure Stamps() Result: Text
    var
        Stamp: Record "LT NW6 Stamp";
    begin
        if Stamp.FindSet() then
            repeat
                Result += Stamp.Text + ';';
            until Stamp.Next() = 0;
    end;

    // Inserts the choice Value for group G1 and the line the next new line becomes plus Offset, active or not: the line's
    // AutoIncrement number is read from a row inserted and deleted in another group first.
    local procedure AddChoice(Offset: Integer; Active: Boolean; Value: Text[30])
    var
        Line: Record "LT NW6 Line";
        Choice: Record "LT NW6 Choice";
    begin
        Line."Group Code" := 'G0';
        Line.Insert();
        Choice."Group Code" := 'G1';
        Choice."Line Entry No." := Line."Entry No." + 1 + Offset;
        Choice.Value := Value;
        Choice.Active := Active;
        Choice."Choice Type" := Choice."Choice Type"::Listed;
        Choice.Insert();
        Line.Delete();
        Commit();
    end;

    // Whether the choice row's line is the line the page saved: same or other.
    local procedure AddSlotChoice(Offset: Integer; Slot: Integer; Blocked: Boolean)
    var
        Line: Record "LT NW6 Line";
        Choice: Record "LT NW6 Choice";
    begin
        Line."Group Code" := 'G0';
        Line.Insert();
        Choice."Group Code" := 'G1';
        Choice."Line Entry No." := Line."Entry No." + 1 + Offset;
        Choice.Value := 'V';
        Choice.Active := true;
        Choice."Slot No." := Slot;
        Choice.Blocked := Blocked;
        Choice."Choice Type" := Choice."Choice Type"::Listed;
        Choice.Insert();
        Line.Delete();
        Commit();
    end;

    local procedure ChoiceLine(): Text
    var
        Line: Record "LT NW6 Line";
        Choice: Record "LT NW6 Choice";
    begin
        Line.SetRange("Group Code", 'G1');
        if not (Line.FindFirst() and Choice.FindFirst()) then
            exit('none');
        if Choice."Line Entry No." = Line."Entry No." then
            exit('same');
        exit('other');
    end;

    local procedure Check(What: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected <%2>, found <%3>.', What, Expected, Actual);
    end;
}
