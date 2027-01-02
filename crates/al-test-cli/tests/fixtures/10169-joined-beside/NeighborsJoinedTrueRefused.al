// Neighbors of al-runner issue 10169 beyond the true-form follow-up of corpus pull request 1908, one per refusal the
// runner change names on 1908's pages with the true joined forms: the Array And page of LT NV4 whose Name OnValidate
// also sets "Source No." to 1, so MarkLine's Visible turns false at the landing; the Array Or page of LT NV4 with
// the or form's two comparisons swapped, so it is true on the new line only by its second comparison; and the LT NV4
// Array And page itself with ClearNote's Visible() read beside MarkLine's. Each was run on a
// local BC 29.1 OnPrem w1 container, 3 runs of 3, and passes there, showing and saving the row:
// - Changing: MarkLine's Visible() reads No after each SetValue.
// - Or Second: MarkLine's Visible() reads Yes after each SetValue.
// - Other Action: MarkLine's and ClearNote's Visible() read Yes after each SetValue.
// The runner refuses each all the same: the corpus does not measure these shapes, and the assumption
// list-new-line-extra-code-coded-joined-visible-beside covers only the shapes the corpus measures.

// The LT NV4 Array And page with "Source No." set to 1 in the Name OnValidate.
page 50140 "LT NV9 Changing Lines"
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
                        Rec."Source No." := 1;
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

codeunit 50141 "LT NV9 Changing Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NV9 Changing Lines", Line);
    end;
}

// The LT NV4 Array Or page with the or form true only by its second comparison on the new line.
page 50142 "LT NV9 Or Second Lines"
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
                    Visible = (Rec.Source = Rec.Source::Copied) or (Rec.Source = Rec.Source::None);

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

codeunit 50143 "LT NV9 Or Second Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NV9 Or Second Lines", Line);
    end;
}

codeunit 50144 "LT NV9 True Neighbor Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;
        TypedValue: Text;

    [Test]
    [HandlerFunctions('ChangingHandler')]
    procedure NewLine_ActionVisibleJoinedTurnsFalseAtTheLandingBesideArrayElementControl()
    var
        Opener: Codeunit "LT NV9 Changing Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=No value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=No ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('OrSecondHandler')]
    procedure NewLine_ActionVisibleOrTrueOnlyByItsSecondComparisonBesideArrayElementControl()
    var
        Opener: Codeunit "LT NV9 Or Second Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('OtherActionHandler')]
    procedure NewLine_OtherActionVisibleReadBesideActionVisibleJoinedTrueWithAnd()
    var
        Opener: Codeunit "LT NV4 Array And Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes clear=Yes value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=Yes clear=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [ModalPageHandler]
    procedure OtherActionHandler(var Lines: TestPage "LT NV4 Array And Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Shown += 'clear=' + Format(Lines.ClearNote.Visible()) + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Shown += 'visible=' + Format(Lines.MarkLine.Visible()) + ' ';
        Shown += 'clear=' + Format(Lines.ClearNote.Visible()) + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ChangingHandler(var Lines: TestPage "LT NV9 Changing Lines")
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
    procedure OrSecondHandler(var Lines: TestPage "LT NV9 Or Second Lines")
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
