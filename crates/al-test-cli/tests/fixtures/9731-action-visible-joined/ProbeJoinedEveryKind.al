// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/properties/devenv-visible-property
// Scope: in-scope
// local object: List pages with page code and three CardPart FactBoxes whose third enqueues a page background task, whose table
//   field's OnValidate inserts the page's new line, with every kind of page, control, action and part property, with and
//   without a sorted SourceTableView, and whose action's Visible joins two comparisons, are what is under test
// Fixtures used: own enums 87574, 87591, 87751, tables 87575 to 87577, 87592 to 87594, 87752 to 87754, pages 87580 to 87582,
//   87584, 87587, 87589, 87597 to 87599, 87601, 87604, 87606, 87757 to 87759, 87761, 87763, 87766, 87768, codeunits 87578 and
//   87579, 87583, 87585, 87588, 87590, 87595 and 87596, 87600, 87602, 87605, 87607, 87755 and 87756, 87760, 87762, 87764,
//   87767, 87769, test codeunits 87586, 87603, 87765
// Probe (coordinator review of al-runner pull request 9735, 2026-12-02): the objects of
//   ListNewLineExtraCodeCodedPageProperties.al (pull request 1682, prefix LT NQ3 here) for its page with every property kind
//   (:294) and its cell :1304, and of ListNewLineExtraCodeCodedSortedViewPageProperties.al (pull request 1761, prefix LT NQ4
//   here) for its sorted page with every property kind and its cell :1318, line for line, with the Source enum and the Source
//   and Source No. fields of ListNewLineExtraCodeCodedActionVisibleJoined.al (pull request 1720, :20, :51-:52) added, and
//   copies of each page and cell whose MarkLine action's Visible is one of 1720's two joined forms instead of NoteVisible:
//   (Rec.Source = Rec.Source::Manual) and (Rec."Source No." <> 0) (:553) and (Rec.Source = Rec.Source::Manual) or (Rec.Source =
//   Rec.Source::Copied) (:567), each false on the new line. Their other pages and cells are left out. The readings and the
//   expected values are those of 1682 and 1761. And ListNewLineExtraCodeCodedActionVisibleJoined.al whole (prefix LT NQ5 here),
//   its objects and its four cells (:553-:595, the joined forms false and true on the new line), line for line, with the sorted
//   view of ListNewLineExtraCodeCodedSortedViewPageProperties.al added to every page: a Sort No. field numbered by OnInsert, a
//   key on Group Code and Sort No., SourceTableView = sorting("Sort No.") order(ascending). Measured on a local BC 29.1 OnPrem
//   w1 container.
// Not measured: an action invoked or read; the joined forms true on the new line on the pages with every property kind, or
//   changed while the page is open on these pages (1809 measures that on the plain page); other joins.
// BC versions: 27, 28, 29
// The values of the line's Source, as in ListNewLineExtraCodeCodedActionVisibleJoined.al :20.
enum 87574 "LT NQ3 Source"
{
    Extensible = false;

    value(0; None) { }
    value(1; Manual) { }
    value(2; Copied) { }
}

table 87575 "LT NQ3 Line"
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
        field(10; Source; Enum "LT NQ3 Source") { }
        field(11; "Source No."; Integer) { }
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
        Detail: Record "LT NQ3 Detail";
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

table 87576 "LT NQ3 Detail"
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

table 87577 "LT NQ3 Stamp"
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
codeunit 87578 "LT NQ3 Applier"
{
    procedure Apply(var Line: Record "LT NQ3 Line")
    begin
        Line.Status := 'Applied';
        Line.Modify();
    end;
}

// Writes a stamp row for the line into another table.
codeunit 87579 "LT NQ3 Stamper"
{
    procedure Stamp(Line: Record "LT NQ3 Line")
    var
        Stamp: Record "LT NQ3 Stamp";
    begin
        Stamp.Init();
        Stamp."Line Entry No." := Line."Entry No.";
        Stamp.Text := Line.Shown;
        Stamp.Insert();
    end;
}

// FactBox 1: shows the line's fields and a variable its OnAfterGetRecord sets.
page 87580 "LT NQ3 Info"
{
    Caption = 'Line Info';
    Editable = false;
    PageType = CardPart;
    SourceTable = "LT NQ3 Line";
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
page 87581 "LT NQ3 Picture"
{
    Caption = 'Line Picture';
    Editable = false;
    PageType = CardPart;
    SourceTable = "LT NQ3 Line";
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
page 87582 "LT NQ3 Usage"
{
    Caption = 'Line Usage';
    Editable = false;
    Extensible = false;
    PageType = CardPart;
    SourceTable = "LT NQ3 Line";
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
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NQ3 Usage Task", Parameters);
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
        TempTotal: Record "LT NQ3 Detail" temporary;
}

codeunit 87583 "LT NQ3 Usage Task"
{
    trigger OnRun()
    var
        Detail: Record "LT NQ3 Detail";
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
page 87584 "LT NQ3 Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NQ3 Line";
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
                        Stamper: Codeunit "LT NQ3 Stamper";
                        Applier: Codeunit "LT NQ3 Applier";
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
            part(Info; "LT NQ3 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NQ3 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NQ3 Usage")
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

    local procedure StampMark(Line: Record "LT NQ3 Line")
    var
        Other: Record "LT NQ3 Line";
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

codeunit 87585 "LT NQ3 Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NQ3 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NQ3 Lines", Line);
    end;
}

codeunit 87586 "LT NQ3 Tests"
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
        Opener: Codeunit "LT NQ3 Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_PageWithEveryPropertyKindAndActionVisibleJoinedWithAnd_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NQ3 And Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_PageWithEveryPropertyKindAndActionVisibleJoinedWithOr_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NQ3 Or Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [ModalPageHandler]
    procedure LinesHandler(var Lines: TestPage "LT NQ3 Lines")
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
    procedure AndHandler(var Lines: TestPage "LT NQ3 And Lines")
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
    procedure OrHandler(var Lines: TestPage "LT NQ3 Or Lines")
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
        Line: Record "LT NQ3 Line";
        Detail: Record "LT NQ3 Detail";
        Stamp: Record "LT NQ3 Stamp";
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
        Line: Record "LT NQ3 Line";
    begin
        Line.SetRange("Group Code", 'G1');
        if Line.FindSet() then
            repeat
                Result += Line.Name + '/' + Line.Note + '/' + Line.Mark + '/' + Line.Value + '/' + Line.Shown + '/' + Line.Status + ';';
            until Line.Next() = 0;
    end;

    local procedure Details() Result: Text
    var
        Detail: Record "LT NQ3 Detail";
    begin
        if Detail.FindSet() then
            repeat
                Result += Detail.Text + ';';
            until Detail.Next() = 0;
    end;

    local procedure Stamps() Result: Text
    var
        Stamp: Record "LT NQ3 Stamp";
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

// The page with every property kind whose MarkLine action's Visible is (Rec.Source = Rec.Source::Manual) and (Rec."Source No."
// <> 0), false on the new line, as ListNewLineExtraCodeCodedActionVisibleJoined.al :553.
page 87587 "LT NQ3 And Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NQ3 Line";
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
                        Stamper: Codeunit "LT NQ3 Stamper";
                        Applier: Codeunit "LT NQ3 Applier";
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
            part(Info; "LT NQ3 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NQ3 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NQ3 Usage")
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

    local procedure StampMark(Line: Record "LT NQ3 Line")
    var
        Other: Record "LT NQ3 Line";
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

codeunit 87588 "LT NQ3 And Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NQ3 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NQ3 And Lines", Line);
    end;
}

// The page with every property kind whose MarkLine action's Visible is (Rec.Source = Rec.Source::Manual) or (Rec.Source =
// Rec.Source::Copied), false on the new line, as ListNewLineExtraCodeCodedActionVisibleJoined.al :567.
page 87589 "LT NQ3 Or Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NQ3 Line";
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
                        Stamper: Codeunit "LT NQ3 Stamper";
                        Applier: Codeunit "LT NQ3 Applier";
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
            part(Info; "LT NQ3 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NQ3 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NQ3 Usage")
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

    local procedure StampMark(Line: Record "LT NQ3 Line")
    var
        Other: Record "LT NQ3 Line";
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

codeunit 87590 "LT NQ3 Or Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NQ3 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NQ3 Or Lines", Line);
    end;
}

// The same on the sorted page of ListNewLineExtraCodeCodedSortedViewPageProperties.al (prefix LT NQ4 here).
// The values of the line's Source, as in ListNewLineExtraCodeCodedActionVisibleJoined.al :20.
enum 87591 "LT NQ4 Source"
{
    Extensible = false;

    value(0; None) { }
    value(1; Manual) { }
    value(2; Copied) { }
}

table 87592 "LT NQ4 Line"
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
        field(11; Source; Enum "LT NQ4 Source") { }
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
        Last: Record "LT NQ4 Line";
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
        Detail: Record "LT NQ4 Detail";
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

table 87593 "LT NQ4 Detail"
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

table 87594 "LT NQ4 Stamp"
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
codeunit 87595 "LT NQ4 Applier"
{
    procedure Apply(var Line: Record "LT NQ4 Line")
    begin
        Line.Status := 'Applied';
        Line.Modify();
    end;
}

// Writes a stamp row for the line into another table.
codeunit 87596 "LT NQ4 Stamper"
{
    procedure Stamp(Line: Record "LT NQ4 Line")
    var
        Stamp: Record "LT NQ4 Stamp";
    begin
        Stamp.Init();
        Stamp."Line Entry No." := Line."Entry No.";
        Stamp.Text := Line.Shown;
        Stamp.Insert();
    end;
}

// FactBox 1: shows the line's fields and a variable its OnAfterGetRecord sets.
page 87597 "LT NQ4 Info"
{
    Caption = 'Line Info';
    Editable = false;
    PageType = CardPart;
    SourceTable = "LT NQ4 Line";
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
page 87598 "LT NQ4 Picture"
{
    Caption = 'Line Picture';
    Editable = false;
    PageType = CardPart;
    SourceTable = "LT NQ4 Line";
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
page 87599 "LT NQ4 Usage"
{
    Caption = 'Line Usage';
    Editable = false;
    Extensible = false;
    PageType = CardPart;
    SourceTable = "LT NQ4 Line";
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
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NQ4 Usage Task", Parameters);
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
        TempTotal: Record "LT NQ4 Detail" temporary;
}

codeunit 87600 "LT NQ4 Usage Task"
{
    trigger OnRun()
    var
        Detail: Record "LT NQ4 Detail";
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
page 87601 "LT NQ4 Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NQ4 Line";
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
                        Stamper: Codeunit "LT NQ4 Stamper";
                        Applier: Codeunit "LT NQ4 Applier";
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
            part(Info; "LT NQ4 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NQ4 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NQ4 Usage")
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

    local procedure StampMark(Line: Record "LT NQ4 Line")
    var
        Other: Record "LT NQ4 Line";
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

codeunit 87602 "LT NQ4 Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NQ4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NQ4 Lines", Line);
    end;
}

codeunit 87603 "LT NQ4 Tests"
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
        Opener: Codeunit "LT NQ4 Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_PageWithEveryPropertyKindAndActionVisibleJoinedWithAnd_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NQ4 And Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_PageWithEveryPropertyKindAndActionVisibleJoinedWithOr_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NQ4 Or Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [ModalPageHandler]
    procedure LinesHandler(var Lines: TestPage "LT NQ4 Lines")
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
    procedure AndHandler(var Lines: TestPage "LT NQ4 And Lines")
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
    procedure OrHandler(var Lines: TestPage "LT NQ4 Or Lines")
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
        Line: Record "LT NQ4 Line";
        Detail: Record "LT NQ4 Detail";
        Stamp: Record "LT NQ4 Stamp";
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
        Line: Record "LT NQ4 Line";
    begin
        Line.SetRange("Group Code", 'G1');
        if Line.FindSet() then
            repeat
                Result += Line.Name + '/' + Line.Note + '/' + Line.Mark + '/' + Line.Value + '/' + Line.Shown + '/' + Line.Status + ';';
            until Line.Next() = 0;
    end;

    local procedure Details() Result: Text
    var
        Detail: Record "LT NQ4 Detail";
    begin
        if Detail.FindSet() then
            repeat
                Result += Detail.Text + ';';
            until Detail.Next() = 0;
    end;

    local procedure Stamps() Result: Text
    var
        Stamp: Record "LT NQ4 Stamp";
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

// The page with every property kind whose MarkLine action's Visible is (Rec.Source = Rec.Source::Manual) and (Rec."Source No."
// <> 0), false on the new line, as ListNewLineExtraCodeCodedActionVisibleJoined.al :553.
page 87604 "LT NQ4 And Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NQ4 Line";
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
                        Stamper: Codeunit "LT NQ4 Stamper";
                        Applier: Codeunit "LT NQ4 Applier";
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
            part(Info; "LT NQ4 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NQ4 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NQ4 Usage")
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

    local procedure StampMark(Line: Record "LT NQ4 Line")
    var
        Other: Record "LT NQ4 Line";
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

codeunit 87605 "LT NQ4 And Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NQ4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NQ4 And Lines", Line);
    end;
}

// The page with every property kind whose MarkLine action's Visible is (Rec.Source = Rec.Source::Manual) or (Rec.Source =
// Rec.Source::Copied), false on the new line, as ListNewLineExtraCodeCodedActionVisibleJoined.al :567.
page 87606 "LT NQ4 Or Lines"
{
    AutoSplitKey = true;
    Caption = 'Lines';
    Editable = true;
    PageType = List;
    SourceTable = "LT NQ4 Line";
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
                        Stamper: Codeunit "LT NQ4 Stamper";
                        Applier: Codeunit "LT NQ4 Applier";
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
            part(Info; "LT NQ4 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
                UpdatePropagation = SubPart;
            }
            part(Picture; "LT NQ4 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NQ4 Usage")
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

    local procedure StampMark(Line: Record "LT NQ4 Line")
    var
        Other: Record "LT NQ4 Line";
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

codeunit 87607 "LT NQ4 Or Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NQ4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NQ4 Or Lines", Line);
    end;
}

// ListNewLineExtraCodeCodedActionVisibleJoined.al whole, with the sorted view on every page (prefix LT NQ5 here).
enum 87751 "LT NQ5 Source"
{
    Extensible = false;

    value(0; None) { }
    value(1; Manual) { }
    value(2; Copied) { }
}

table 87752 "LT NQ5 Line"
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
        field(9; Source; Enum "LT NQ5 Source") { }
        field(10; "Source No."; Integer) { }
        field(11; "Sort No."; Integer) { }
    }

    keys
    {
        key(PK; "Group Code", "Entry No.") { Clustered = true; }
        key(BySort; "Group Code", "Sort No.") { }
    }

    // Numbers a new line after the last line of its group.
    trigger OnInsert()
    var
        Last: Record "LT NQ5 Line";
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
        Detail: Record "LT NQ5 Detail";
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

table 87753 "LT NQ5 Detail"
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

table 87754 "LT NQ5 Stamp"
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
codeunit 87755 "LT NQ5 Applier"
{
    procedure Apply(var Line: Record "LT NQ5 Line")
    begin
        Line.Status := 'Applied';
        Line.Modify();
    end;
}

// Writes a stamp row for the line into another table.
codeunit 87756 "LT NQ5 Stamper"
{
    procedure Stamp(Line: Record "LT NQ5 Line")
    var
        Stamp: Record "LT NQ5 Stamp";
    begin
        Stamp.Init();
        Stamp."Line Entry No." := Line."Entry No.";
        Stamp.Text := Line.Shown;
        Stamp.Insert();
    end;
}

// FactBox 1: shows the line's fields and a variable its OnAfterGetRecord sets.
page 87757 "LT NQ5 Info"
{
    PageType = CardPart;
    SourceTable = "LT NQ5 Line";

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
page 87758 "LT NQ5 Picture"
{
    PageType = CardPart;
    SourceTable = "LT NQ5 Line";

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
page 87759 "LT NQ5 Usage"
{
    PageType = CardPart;
    SourceTable = "LT NQ5 Line";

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
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NQ5 Usage Task", Parameters);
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

codeunit 87760 "LT NQ5 Usage Task"
{
    trigger OnRun()
    var
        Detail: Record "LT NQ5 Detail";
        EntryNo: Integer;
        Results: Dictionary of [Text, Text];
    begin
        Evaluate(EntryNo, Page.GetBackgroundParameters().Get('Entry'));
        Detail.SetRange("Line Entry No.", EntryNo);
        Results.Add('Count', Format(Detail.Count()));
        Page.SetBackgroundTaskResult(Results);
    end;
}

// A List page with OnOpenPage, OnAfterGetRecord and OnDeleteRecord, actions and three FactBoxes: the Name control's OnValidate
// sets another field of Rec, saves the new line, modifies the row through another record and updates the page; the Value
// control's OnValidate sets a field through a table procedure, saves the row, reads it again, writes another table, passes Rec to
// a codeunit that sets Status and modifies it, calls a procedure of a FactBox and updates the page. The MarkLine action's Visible
// joins a comparison of an enum field with one of its values and a comparison of an Integer field with 0 with and.
page 87761 "LT NQ5 Lines"
{
    PageType = List;
    SourceTable = "LT NQ5 Line";
    SourceTableView = sorting("Sort No.") order(ascending);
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
                        Stamper: Codeunit "LT NQ5 Stamper";
                        Applier: Codeunit "LT NQ5 Applier";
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
            part(Info; "LT NQ5 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NQ5 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NQ5 Usage")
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

    local procedure StampMark(Line: Record "LT NQ5 Line")
    var
        Other: Record "LT NQ5 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 87762 "LT NQ5 Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NQ5 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NQ5 Lines", Line);
    end;
}

// The probe's page whose MarkLine action's Visible joins two comparisons of the enum field with its values with or.
page 87763 "LT NQ5 Or Lines"
{
    PageType = List;
    SourceTable = "LT NQ5 Line";
    SourceTableView = sorting("Sort No.") order(ascending);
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
                        Stamper: Codeunit "LT NQ5 Stamper";
                        Applier: Codeunit "LT NQ5 Applier";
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
            part(Info; "LT NQ5 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NQ5 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NQ5 Usage")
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

    local procedure StampMark(Line: Record "LT NQ5 Line")
    var
        Other: Record "LT NQ5 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 87764 "LT NQ5 Or Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NQ5 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NQ5 Or Lines", Line);
    end;
}

codeunit 87765 "LT NQ5 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;
        TypedValue: Text;

    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure NewLine_ActionVisibleJoinsTwoComparisonsWithAnd_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NQ5 Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinsTwoComparisonsWithOr_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NQ5 Or Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('AndTrueHandler')]
    procedure NewLine_ActionVisibleAndTrueOnTheNewLine_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NQ5 And True Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('OrTrueHandler')]
    procedure NewLine_ActionVisibleOrTrueOnTheNewLine_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NQ5 Or True Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [ModalPageHandler]
    procedure LinesHandler(var Lines: TestPage "LT NQ5 Lines")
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
    procedure OrHandler(var Lines: TestPage "LT NQ5 Or Lines")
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
    procedure AndTrueHandler(var Lines: TestPage "LT NQ5 And True Lines")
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
    procedure OrTrueHandler(var Lines: TestPage "LT NQ5 Or True Lines")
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
        Line: Record "LT NQ5 Line";
        Detail: Record "LT NQ5 Detail";
        Stamp: Record "LT NQ5 Stamp";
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
        Line: Record "LT NQ5 Line";
    begin
        Line.SetRange("Group Code", 'G1');
        if Line.FindSet() then
            repeat
                Result += Line.Name + '/' + Line.Note + '/' + Line.Mark + '/' + Line.Value + '/' + Line.Shown + '/' + Line.Status + ';';
            until Line.Next() = 0;
    end;

    local procedure Details() Result: Text
    var
        Detail: Record "LT NQ5 Detail";
    begin
        if Detail.FindSet() then
            repeat
                Result += Detail.Text + ';';
            until Detail.Next() = 0;
    end;

    local procedure Stamps() Result: Text
    var
        Stamp: Record "LT NQ5 Stamp";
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

// The probe's page whose MarkLine action's Visible joins the enum comparison and the Integer comparison with and, true on the new line (Source None, Source No. 0).
page 87766 "LT NQ5 And True Lines"
{
    PageType = List;
    SourceTable = "LT NQ5 Line";
    SourceTableView = sorting("Sort No.") order(ascending);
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
                        Stamper: Codeunit "LT NQ5 Stamper";
                        Applier: Codeunit "LT NQ5 Applier";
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
            part(Info; "LT NQ5 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NQ5 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NQ5 Usage")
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
                Visible = (Rec.Source = Rec.Source::None) and (Rec."Source No." <> 1);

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

    local procedure StampMark(Line: Record "LT NQ5 Line")
    var
        Other: Record "LT NQ5 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 87767 "LT NQ5 And True Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NQ5 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NQ5 And True Lines", Line);
    end;
}

// The probe's page whose MarkLine action's Visible joins two comparisons of the enum field with or, true on the new line (Source None).
page 87768 "LT NQ5 Or True Lines"
{
    PageType = List;
    SourceTable = "LT NQ5 Line";
    SourceTableView = sorting("Sort No.") order(ascending);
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
                        Stamper: Codeunit "LT NQ5 Stamper";
                        Applier: Codeunit "LT NQ5 Applier";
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
            part(Info; "LT NQ5 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NQ5 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NQ5 Usage")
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
                Visible = (Rec.Source = Rec.Source::None) or (Rec.Source = Rec.Source::Copied);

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

    local procedure StampMark(Line: Record "LT NQ5 Line")
    var
        Other: Record "LT NQ5 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 87769 "LT NQ5 Or True Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NQ5 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NQ5 Or True Lines", Line);
    end;
}
