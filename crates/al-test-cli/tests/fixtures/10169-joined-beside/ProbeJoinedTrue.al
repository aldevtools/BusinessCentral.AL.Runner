// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-visible-property
// Scope: in-scope
// local object: the sorted List pages with page code and three CardPart FactBoxes of
//   ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (pull request 1908), whose action's
//   Visible joins two comparisons that are true on the new line, beside an array element control, a cuegroup FactBox, a
//   FactBox enqueuing through a procedure, a later Value control whose TableRelation has three field and three const
//   conditions, and controls with literal properties, each alone and all at once, are what is under test
// Fixtures used: own pages 52450, 52452, 52454, 52456, 52458, 52460, 52462, 52464, 52467, 52469, 52472, 52474,
//   codeunits 52451, 52453, 52455, 52457, 52459, 52461, 52463, 52465, 52468, 52470, 52473, 52475, test codeunits 52466,
//   52471, 52476; the LT NW4, LT NW5 and LT NW6 enums, tables, parts and codeunits of
//   ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al
// Probe (al-runner issue 10169, its open items "action Visible joined with or beside an array-element control and a
//   cue-group FactBox" (earlier 10114), "action Visible joined with or beside the later Value control's TableRelation"
//   (earlier 10116) and "the six items above come from one partner page and pass only together"; review of corpus pull
//   request 1908, 2026-12-04: every cell of 1908 reads the action's Visible() No): every And and Or page of
//   ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (pull request 1908) copied with
//   MarkLine's Visible set to the true joined forms of ListNewLineExtraCodeCodedActionVisibleJoined.al (pull request
//   1720), (Rec.Source = Rec.Source::None) and (Rec."Source No." <> 1) (:581) and (Rec.Source = Rec.Source::None) or
//   (Rec.Source = Rec.Source::Copied) (:595), each true on the new line, with every cell of 1908 copied onto its page's
//   copy. The expected values are those of 1908, with the action's Visible() read Yes after each SetValue. Measured on
//   a local BC 29.1 OnPrem w1 container (29.1.57326.57497, 3 runs of 3).
// Not measured: an action invoked; a joined form whose value changes while the page is open beside these facts
//   (ListNewLineExtraCodeCodedActionVisibleJoinedChanged.al reads it on the plain page since pull request 1907); an or
//   form true only by its second comparison; which of the partner's controls carry which of the other properties (here
//   the first eleven carry all of them, as in 1908); the six-condition relation on the sorted page with every property
//   kind without the other facts (al-runner issue 10022, pull request 1897:
//   ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSixShapes.al :55835, prefix LT NU6); other relation
//   condition counts, a landing control with a TableRelation, and a table field with a TableRelation of its own beside
//   a joined Visible; a joined Visible on another action or with another operator than and/or.
// BC versions: 27, 28, 29

// LT NV4: the eight LT NW4 pages of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (each
// clause of the issue alone and the three at once, :602-:2275 there) with the true joined forms, and the cells of LT
// NW4 Tests (:2511) on them.

// The LT NW4 Array And page of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (:602)
// with MarkLine's Visible (Rec.Source = Rec.Source::None) and (Rec."Source No." <> 1), true on the new line, as
// ListNewLineExtraCodeCodedActionVisibleJoined.al :581.
page 52450 "LT NV4 Array And Lines"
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

codeunit 52451 "LT NV4 Array And Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NV4 Array And Lines", Line);
    end;
}

// The LT NW4 Array Or page of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (:841) with
// MarkLine's Visible (Rec.Source = Rec.Source::None) or (Rec.Source = Rec.Source::Copied), true on the new line, as
// ListNewLineExtraCodeCodedActionVisibleJoined.al :595.
page 52452 "LT NV4 Array Or Lines"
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

codeunit 52453 "LT NV4 Array Or Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NV4 Array Or Lines", Line);
    end;
}

// The LT NW4 Cue And page of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (:1080) with
// MarkLine's Visible (Rec.Source = Rec.Source::None) and (Rec."Source No." <> 1), true on the new line, as
// ListNewLineExtraCodeCodedActionVisibleJoined.al :581.
page 52454 "LT NV4 Cue And Lines"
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

codeunit 52455 "LT NV4 Cue And Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NV4 Cue And Lines", Line);
    end;
}

// The LT NW4 Cue Or page of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (:1319) with
// MarkLine's Visible (Rec.Source = Rec.Source::None) or (Rec.Source = Rec.Source::Copied), true on the new line, as
// ListNewLineExtraCodeCodedActionVisibleJoined.al :595.
page 52456 "LT NV4 Cue Or Lines"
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

codeunit 52457 "LT NV4 Cue Or Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NV4 Cue Or Lines", Line);
    end;
}

// The LT NW4 Indirect And page of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (:1558)
// with MarkLine's Visible (Rec.Source = Rec.Source::None) and (Rec."Source No." <> 1), true on the new line, as
// ListNewLineExtraCodeCodedActionVisibleJoined.al :581.
page 52458 "LT NV4 Indirect And Lines"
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

codeunit 52459 "LT NV4 Indirect And Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NV4 Indirect And Lines", Line);
    end;
}

// The LT NW4 Indirect Or page of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (:1797)
// with MarkLine's Visible (Rec.Source = Rec.Source::None) or (Rec.Source = Rec.Source::Copied), true on the new line,
// as ListNewLineExtraCodeCodedActionVisibleJoined.al :595.
page 52460 "LT NV4 Indirect Or Lines"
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

codeunit 52461 "LT NV4 Indirect Or Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NV4 Indirect Or Lines", Line);
    end;
}

// The LT NW4 Three And page of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (:2036)
// with MarkLine's Visible (Rec.Source = Rec.Source::None) and (Rec."Source No." <> 1), true on the new line, as
// ListNewLineExtraCodeCodedActionVisibleJoined.al :581.
page 52462 "LT NV4 Three And Lines"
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

codeunit 52463 "LT NV4 Three And Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NV4 Three And Lines", Line);
    end;
}

// The LT NW4 Three Or page of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (:2275)
// with MarkLine's Visible (Rec.Source = Rec.Source::None) or (Rec.Source = Rec.Source::Copied), true on the new line,
// as ListNewLineExtraCodeCodedActionVisibleJoined.al :595.
page 52464 "LT NV4 Three Or Lines"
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

codeunit 52465 "LT NV4 Three Or Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NV4 Three Or Lines", Line);
    end;
}

// The cells of LT NW4 Tests (:2511 there) on the pages above, each with its expected values and the action's Visible()
// read after each SetValue.
codeunit 52466 "LT NV4 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;
        TypedValue: Text;

    [Test]
    [HandlerFunctions('ArrayAndHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithAndBesideArrayElementControl_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV4 Array And Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('ArrayOrHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithOrBesideArrayElementControl_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV4 Array Or Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('CueAndHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithAndBesideCueGroupFactBox_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV4 Cue And Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('CueOrHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithOrBesideCueGroupFactBox_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV4 Cue Or Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('IndirectAndHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithAndBesideFactBoxEnqueuingThroughProcedure_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV4 Indirect And Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('IndirectOrHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithOrBesideFactBoxEnqueuingThroughProcedure_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV4 Indirect Or Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('ThreeAndHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithAndBesideArrayElementAndCueGroupFactBoxEnqueuingThroughProcedure_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV4 Three And Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('ThreeOrHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithOrBesideArrayElementAndCueGroupFactBoxEnqueuingThroughProcedure_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV4 Three Or Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [ModalPageHandler]
    procedure ArrayAndHandler(var Lines: TestPage "LT NV4 Array And Lines")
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
    procedure ArrayOrHandler(var Lines: TestPage "LT NV4 Array Or Lines")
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
    procedure CueAndHandler(var Lines: TestPage "LT NV4 Cue And Lines")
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
    procedure CueOrHandler(var Lines: TestPage "LT NV4 Cue Or Lines")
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
    procedure IndirectAndHandler(var Lines: TestPage "LT NV4 Indirect And Lines")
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
    procedure IndirectOrHandler(var Lines: TestPage "LT NV4 Indirect Or Lines")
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
    procedure ThreeAndHandler(var Lines: TestPage "LT NV4 Three And Lines")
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
    procedure ThreeOrHandler(var Lines: TestPage "LT NV4 Three Or Lines")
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

// LT NV5: the two LT NW5 pages of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (the
// six-condition relation alone, :3090 and :3245 there) with the true joined forms, and the sixteen cells of LT NW5
// Tests (:3397) on them.

// The LT NW5 And page of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (:3090) with
// MarkLine's Visible (Rec.Source = Rec.Source::None) and (Rec."Source No." <> 1), true on the new line, as
// ListNewLineExtraCodeCodedActionVisibleJoined.al :581.
page 52467 "LT NV5 And Lines"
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

codeunit 52468 "LT NV5 And Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW5 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NV5 And Lines", Line);
    end;
}

// The LT NW5 Or page of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (:3245) with
// MarkLine's Visible (Rec.Source = Rec.Source::None) or (Rec.Source = Rec.Source::Copied), true on the new line, as
// ListNewLineExtraCodeCodedActionVisibleJoined.al :595.
page 52469 "LT NV5 Or Lines"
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

codeunit 52470 "LT NV5 Or Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW5 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NV5 Or Lines", Line);
    end;
}

// The cells of LT NW5 Tests (:3397 there) on the pages above, each with its expected values and the action's Visible()
// read after each SetValue.
codeunit 52471 "LT NV5 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;
        TypedValue: Text;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithAndBesideLaterSetValueRelatedNoRowFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV5 And Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithAndBesideLaterSetValueRelatedRowOfTheLineFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV5 And Opener";
    begin
        Initialize();
        AddChoice(0, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithAndBesideLaterSetValueRelatedRowInactiveFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV5 And Opener";
    begin
        Initialize();
        AddChoice(0, false, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithAndBesideLaterSetValueRelatedRowOfOtherLineFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV5 And Opener";
    begin
        Initialize();
        AddChoice(1, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'other', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithAndBesideLaterSetValueRelatedRowOfTheLineInOtherCaseFieldWithCode_KeepsTypedValue()
    var
        Opener: Codeunit "LT NV5 And Opener";
    begin
        Initialize();
        AddChoice(0, true, 'v');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithAndBesideLaterSetValueRelatedRowOfTheLineStartsWithTypedFieldWithCode_KeepsTypedValue()
    var
        Opener: Codeunit "LT NV5 And Opener";
    begin
        Initialize();
        AddChoice(0, true, 'VX');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithAndBesideLaterSetValueRelatedRowInOtherSlotFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV5 And Opener";
    begin
        Initialize();
        AddSlotChoice(0, 1, false);
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithAndBesideLaterSetValueRelatedRowBlockedFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV5 And Opener";
    begin
        Initialize();
        AddSlotChoice(0, 0, true);
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithOrBesideLaterSetValueRelatedNoRowFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV5 Or Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithOrBesideLaterSetValueRelatedRowOfTheLineFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV5 Or Opener";
    begin
        Initialize();
        AddChoice(0, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithOrBesideLaterSetValueRelatedRowInactiveFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV5 Or Opener";
    begin
        Initialize();
        AddChoice(0, false, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithOrBesideLaterSetValueRelatedRowOfOtherLineFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV5 Or Opener";
    begin
        Initialize();
        AddChoice(1, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'other', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithOrBesideLaterSetValueRelatedRowOfTheLineInOtherCaseFieldWithCode_KeepsTypedValue()
    var
        Opener: Codeunit "LT NV5 Or Opener";
    begin
        Initialize();
        AddChoice(0, true, 'v');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithOrBesideLaterSetValueRelatedRowOfTheLineStartsWithTypedFieldWithCode_KeepsTypedValue()
    var
        Opener: Codeunit "LT NV5 Or Opener";
    begin
        Initialize();
        AddChoice(0, true, 'VX');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithOrBesideLaterSetValueRelatedRowInOtherSlotFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV5 Or Opener";
    begin
        Initialize();
        AddSlotChoice(0, 1, false);
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_ActionVisibleJoinedTrueWithOrBesideLaterSetValueRelatedRowBlockedFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV5 Or Opener";
    begin
        Initialize();
        AddSlotChoice(0, 0, true);
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [ModalPageHandler]
    procedure AndHandler(var Lines: TestPage "LT NV5 And Lines")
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
    procedure OrHandler(var Lines: TestPage "LT NV5 Or Lines")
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

// LT NV6: the two LT NW6 pages of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (every
// fact at once, :4160 and :4545 there) with the true joined forms, and the sixteen cells of LT NW6 Tests (:4921) on
// them.

// The LT NW6 And page of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (:4160) with
// MarkLine's Visible (Rec.Source = Rec.Source::None) and (Rec."Source No." <> 1), true on the new line, as
// ListNewLineExtraCodeCodedActionVisibleJoined.al :581.
page 52472 "LT NV6 And Lines"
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

codeunit 52473 "LT NV6 And Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW6 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NV6 And Lines", Line);
    end;
}

// The LT NW6 Or page of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (:4545) with
// MarkLine's Visible (Rec.Source = Rec.Source::None) or (Rec.Source = Rec.Source::Copied), true on the new line, as
// ListNewLineExtraCodeCodedActionVisibleJoined.al :595.
page 52474 "LT NV6 Or Lines"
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

codeunit 52475 "LT NV6 Or Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NW6 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NV6 Or Lines", Line);
    end;
}

// The cells of LT NW6 Tests (:4921 there) on the pages above, each with its expected values and the action's Visible()
// read after each SetValue.
codeunit 52476 "LT NV6 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;
        TypedValue: Text;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedTrueWithAndLaterSetValueRelatedNoRow_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV6 And Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedTrueWithAndLaterSetValueRelatedRowOfTheLine_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV6 And Opener";
    begin
        Initialize();
        AddChoice(0, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedTrueWithAndLaterSetValueRelatedRowInactive_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV6 And Opener";
    begin
        Initialize();
        AddChoice(0, false, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedTrueWithAndLaterSetValueRelatedRowOfOtherLine_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV6 And Opener";
    begin
        Initialize();
        AddChoice(1, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'other', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedTrueWithAndLaterSetValueRelatedRowOfTheLineInOtherCase_KeepsTypedValue()
    var
        Opener: Codeunit "LT NV6 And Opener";
    begin
        Initialize();
        AddChoice(0, true, 'v');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedTrueWithAndLaterSetValueRelatedRowOfTheLineStartsWithTyped_KeepsTypedValue()
    var
        Opener: Codeunit "LT NV6 And Opener";
    begin
        Initialize();
        AddChoice(0, true, 'VX');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedTrueWithAndLaterSetValueRelatedRowInOtherSlot_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV6 And Opener";
    begin
        Initialize();
        AddSlotChoice(0, 1, false);
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('AndHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedTrueWithAndLaterSetValueRelatedRowBlocked_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV6 And Opener";
    begin
        Initialize();
        AddSlotChoice(0, 0, true);
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedTrueWithOrLaterSetValueRelatedNoRow_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV6 Or Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedTrueWithOrLaterSetValueRelatedRowOfTheLine_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV6 Or Opener";
    begin
        Initialize();
        AddChoice(0, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedTrueWithOrLaterSetValueRelatedRowInactive_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV6 Or Opener";
    begin
        Initialize();
        AddChoice(0, false, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedTrueWithOrLaterSetValueRelatedRowOfOtherLine_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV6 Or Opener";
    begin
        Initialize();
        AddChoice(1, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'other', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedTrueWithOrLaterSetValueRelatedRowOfTheLineInOtherCase_KeepsTypedValue()
    var
        Opener: Codeunit "LT NV6 Or Opener";
    begin
        Initialize();
        AddChoice(0, true, 'v');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedTrueWithOrLaterSetValueRelatedRowOfTheLineStartsWithTyped_KeepsTypedValue()
    var
        Opener: Codeunit "LT NV6 Or Opener";
    begin
        Initialize();
        AddChoice(0, true, 'VX');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedTrueWithOrLaterSetValueRelatedRowInOtherSlot_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV6 Or Opener";
    begin
        Initialize();
        AddSlotChoice(0, 1, false);
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('OrHandler')]
    procedure NewLine_EveryFactWithActionVisibleJoinedTrueWithOrLaterSetValueRelatedRowBlocked_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NV6 Or Opener";
    begin
        Initialize();
        AddSlotChoice(0, 0, true);
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A visible=Yes value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 visible=Yes remark= comment= comment2= comment3= comment4= comment5= ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [ModalPageHandler]
    procedure AndHandler(var Lines: TestPage "LT NV6 And Lines")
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
    procedure OrHandler(var Lines: TestPage "LT NV6 Or Lines")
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
