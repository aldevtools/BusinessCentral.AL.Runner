// Neighbors the review of al-runner PR 9708 in merge train 9851 (2026-12-01 06:21Z) asks for, on copies of the probe's
// FactBoxes and page: cue marks no cell measures. Each test holds Business Central's answer, measured on a local BC 29.1
// container (3 runs of 3).

// The repro's third FactBox with two captioned cuegroups whose cue fields carry StyleExpr = Rec.Note instead of the page's Boolean (BC finds no Usage field on the part then, so the test does not read it).
page 85743 "LT NZ8 Rec Style Cue Usage"
{
    Caption = 'Where Used';
    Editable = false;
    Extensible = false;
    PageType = CardPart;
    SourceTable = "LT NZ8 Line";
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Usage; Usage) { ApplicationArea = All; }
            cuegroup(Drives)
            {
                Caption = 'Drives';

                field(C1; TempCounts.C1)
                {
                    Caption = 'C1';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = Rec.Note;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C2; TempCounts.C2)
                {
                    Caption = 'C2';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = Rec.Note;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C3; TempCounts.C3)
                {
                    Caption = 'C3';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = Rec.Note;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C4; TempCounts.C4)
                {
                    Caption = 'C4';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = Rec.Note;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C5; TempCounts.C5)
                {
                    Caption = 'C5';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = Rec.Note;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C6; TempCounts.C6)
                {
                    Caption = 'C6';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = Rec.Note;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C7; TempCounts.C7)
                {
                    Caption = 'C7';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = Rec.Note;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C8; TempCounts.C8)
                {
                    Caption = 'C8';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = Rec.Note;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C9; TempCounts.C9)
                {
                    Caption = 'C9';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = Rec.Note;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
            }
            cuegroup(PopulatedBy)
            {
                Caption = 'Populated By';

                field(C10; TempCounts.C10)
                {
                    Caption = 'C10';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = Rec.Note;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C11; TempCounts.C11)
                {
                    Caption = 'C11';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = Rec.Note;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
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
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NZ8 Usage Task", Parameters);
    end;

    trigger OnPageBackgroundTaskCompleted(CompletedTaskId: Integer; Results: Dictionary of [Text, Text])
    begin
        if CompletedTaskId = TaskId then
            Usage := Results.Get('Count');
    end;

    local procedure ClearCounts()
    begin
        TempCounts.C1 := 0;
    end;

    // Clears the count, which the next refresh recomputes.
    procedure ClearUsage()
    begin
        Usage := '';
    end;

    var
        TaskId: Integer;
        Usage: Text;
        TempCounts: Record "LT NZ8 Counts" temporary;
        CountsFailed: Boolean;
}

page 85744 "LT NZ8 Rec Style Cue Lines"
{
    PageType = List;
    SourceTable = "LT NZ8 Line";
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
                        Stamper: Codeunit "LT NZ8 Stamper";
                        Applier: Codeunit "LT NZ8 Applier";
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
            part(Info; "LT NZ8 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NZ8 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NZ8 Rec Style Cue Usage")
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

    local procedure StampMark(Line: Record "LT NZ8 Line")
    var
        Other: Record "LT NZ8 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 85745 "LT NZ8 Rec Style Cue Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NZ8 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NZ8 Rec Style Cue Lines", Line);
    end;
}

// The repro's third FactBox with two captioned cuegroups whose cue fields carry StyleExpr = a Text variable of the page instead of a Boolean.
page 85746 "LT NZ8 Text Style Cue Usage"
{
    Caption = 'Where Used';
    Editable = false;
    Extensible = false;
    PageType = CardPart;
    SourceTable = "LT NZ8 Line";
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Usage; Usage) { ApplicationArea = All; }
            cuegroup(Drives)
            {
                Caption = 'Drives';

                field(C1; TempCounts.C1)
                {
                    Caption = 'C1';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsStyle;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C2; TempCounts.C2)
                {
                    Caption = 'C2';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsStyle;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C3; TempCounts.C3)
                {
                    Caption = 'C3';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsStyle;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C4; TempCounts.C4)
                {
                    Caption = 'C4';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsStyle;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C5; TempCounts.C5)
                {
                    Caption = 'C5';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsStyle;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C6; TempCounts.C6)
                {
                    Caption = 'C6';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsStyle;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C7; TempCounts.C7)
                {
                    Caption = 'C7';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsStyle;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C8; TempCounts.C8)
                {
                    Caption = 'C8';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsStyle;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C9; TempCounts.C9)
                {
                    Caption = 'C9';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsStyle;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
            }
            cuegroup(PopulatedBy)
            {
                Caption = 'Populated By';

                field(C10; TempCounts.C10)
                {
                    Caption = 'C10';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsStyle;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C11; TempCounts.C11)
                {
                    Caption = 'C11';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsStyle;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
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
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NZ8 Usage Task", Parameters);
    end;

    trigger OnPageBackgroundTaskCompleted(CompletedTaskId: Integer; Results: Dictionary of [Text, Text])
    begin
        if CompletedTaskId = TaskId then
            Usage := Results.Get('Count');
    end;

    local procedure ClearCounts()
    begin
        TempCounts.C1 := 0;
    end;

    // Clears the count, which the next refresh recomputes.
    procedure ClearUsage()
    begin
        Usage := '';
    end;

    var
        TaskId: Integer;
        Usage: Text;
        TempCounts: Record "LT NZ8 Counts" temporary;
        CountsStyle: Text;
}

page 85747 "LT NZ8 Text Style Cue Lines"
{
    PageType = List;
    SourceTable = "LT NZ8 Line";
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
                        Stamper: Codeunit "LT NZ8 Stamper";
                        Applier: Codeunit "LT NZ8 Applier";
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
            part(Info; "LT NZ8 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NZ8 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NZ8 Text Style Cue Usage")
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

    local procedure StampMark(Line: Record "LT NZ8 Line")
    var
        Other: Record "LT NZ8 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 85748 "LT NZ8 Text Style Cue Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NZ8 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NZ8 Text Style Cue Lines", Line);
    end;
}

// The repro's third FactBox with a cuegroup whose drill-down cue field shows a Decimal variable instead of an Integer one.
page 85749 "LT NZ8 Decimal Cue Usage"
{
    PageType = CardPart;
    SourceTable = "LT NZ8 Line";

    layout
    {
        area(Content)
        {
            field(Usage; Usage) { ApplicationArea = All; }
            cuegroup(Counts)
            {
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
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NZ8 Usage Task", Parameters);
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
        Hits: Decimal;
}

page 85750 "LT NZ8 Decimal Cue Lines"
{
    PageType = List;
    SourceTable = "LT NZ8 Line";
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
                        Stamper: Codeunit "LT NZ8 Stamper";
                        Applier: Codeunit "LT NZ8 Applier";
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
            part(Info; "LT NZ8 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NZ8 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NZ8 Decimal Cue Usage")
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

    local procedure StampMark(Line: Record "LT NZ8 Line")
    var
        Other: Record "LT NZ8 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 85751 "LT NZ8 Decimal Cue Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NZ8 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NZ8 Decimal Cue Lines", Line);
    end;
}

// The repro's third FactBox with two drill-down fields outside a cuegroup, and no cuegroup.
page 85752 "LT NZ8 Two Bare Usage"
{
    PageType = CardPart;
    SourceTable = "LT NZ8 Line";

    layout
    {
        area(Content)
        {
            field(Usage; Usage) { ApplicationArea = All; }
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
            field(Outside; Hits)
            {
                ApplicationArea = All;
                DrillDown = true;
                Style = Unfavorable;

                trigger OnDrillDown()
                begin
                    Hits := 0;
                end;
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
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NZ8 Usage Task", Parameters);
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
        Hits: Integer;
}

page 85753 "LT NZ8 Two Bare Lines"
{
    PageType = List;
    SourceTable = "LT NZ8 Line";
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
                        Stamper: Codeunit "LT NZ8 Stamper";
                        Applier: Codeunit "LT NZ8 Applier";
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
            part(Info; "LT NZ8 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NZ8 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NZ8 Two Bare Usage")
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

    local procedure StampMark(Line: Record "LT NZ8 Line")
    var
        Other: Record "LT NZ8 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 85754 "LT NZ8 Two Bare Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NZ8 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NZ8 Two Bare Lines", Line);
    end;
}

// The repro's third FactBox with a drill-down field outside a cuegroup next to the cuegroup of the repro.
page 85755 "LT NZ8 Bare By Cue Usage"
{
    PageType = CardPart;
    SourceTable = "LT NZ8 Line";

    layout
    {
        area(Content)
        {
            field(Usage; Usage) { ApplicationArea = All; }
            field(Outside; Hits)
            {
                ApplicationArea = All;
                DrillDown = true;
                Style = Unfavorable;

                trigger OnDrillDown()
                begin
                    Hits := 0;
                end;
            }
            cuegroup(Counts)
            {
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
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NZ8 Usage Task", Parameters);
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
        Hits: Integer;
}

page 85756 "LT NZ8 Bare By Cue Lines"
{
    PageType = List;
    SourceTable = "LT NZ8 Line";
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
                        Stamper: Codeunit "LT NZ8 Stamper";
                        Applier: Codeunit "LT NZ8 Applier";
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
            part(Info; "LT NZ8 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NZ8 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NZ8 Bare By Cue Usage")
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

    local procedure StampMark(Line: Record "LT NZ8 Line")
    var
        Other: Record "LT NZ8 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 85757 "LT NZ8 Bare By Cue Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NZ8 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NZ8 Bare By Cue Lines", Line);
    end;
}

// The repro's third FactBox with a drill-down field outside a cuegroup next to the reporter's two captioned cuegroups.
page 85758 "LT NZ8 Bare By Where Usage"
{
    Caption = 'Where Used';
    Editable = false;
    Extensible = false;
    PageType = CardPart;
    SourceTable = "LT NZ8 Line";
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Usage; Usage) { ApplicationArea = All; }
            field(Outside; Hits)
            {
                ApplicationArea = All;
                DrillDown = true;
                Style = Unfavorable;

                trigger OnDrillDown()
                begin
                    Hits := 0;
                end;
            }
            cuegroup(Drives)
            {
                Caption = 'Drives';

                field(C1; TempCounts.C1)
                {
                    Caption = 'C1';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsFailed;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C2; TempCounts.C2)
                {
                    Caption = 'C2';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsFailed;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C3; TempCounts.C3)
                {
                    Caption = 'C3';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsFailed;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C4; TempCounts.C4)
                {
                    Caption = 'C4';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsFailed;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C5; TempCounts.C5)
                {
                    Caption = 'C5';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsFailed;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C6; TempCounts.C6)
                {
                    Caption = 'C6';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsFailed;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C7; TempCounts.C7)
                {
                    Caption = 'C7';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsFailed;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C8; TempCounts.C8)
                {
                    Caption = 'C8';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsFailed;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C9; TempCounts.C9)
                {
                    Caption = 'C9';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsFailed;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
            }
            cuegroup(PopulatedBy)
            {
                Caption = 'Populated By';

                field(C10; TempCounts.C10)
                {
                    Caption = 'C10';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsFailed;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
                }
                field(C11; TempCounts.C11)
                {
                    Caption = 'C11';
                    DrillDown = true;
                    Style = Unfavorable;
                    StyleExpr = CountsFailed;

                    trigger OnDrillDown()
                    begin
                        ClearCounts();
                    end;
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
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NZ8 Usage Task", Parameters);
    end;

    trigger OnPageBackgroundTaskCompleted(CompletedTaskId: Integer; Results: Dictionary of [Text, Text])
    begin
        if CompletedTaskId = TaskId then
            Usage := Results.Get('Count');
    end;

    local procedure ClearCounts()
    begin
        TempCounts.C1 := 0;
    end;

    // Clears the count, which the next refresh recomputes.
    procedure ClearUsage()
    begin
        Usage := '';
    end;

    var
        TaskId: Integer;
        Usage: Text;
        TempCounts: Record "LT NZ8 Counts" temporary;
        CountsFailed: Boolean;
        Hits: Integer;
}

page 85759 "LT NZ8 Bare By Where Lines"
{
    PageType = List;
    SourceTable = "LT NZ8 Line";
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
                        Stamper: Codeunit "LT NZ8 Stamper";
                        Applier: Codeunit "LT NZ8 Applier";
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
            part(Info; "LT NZ8 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NZ8 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NZ8 Bare By Where Usage")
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

    local procedure StampMark(Line: Record "LT NZ8 Line")
    var
        Other: Record "LT NZ8 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 85760 "LT NZ8 Bare By Where Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NZ8 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NZ8 Bare By Where Lines", Line);
    end;
}

// The repro's third FactBox with the cuegroup of the repro and its Usage field carrying StyleExpr = Rec.Note (BC finds no field of the part then, so the test reads none).
page 85761 "LT NZ8 Styled Usage Usage"
{
    PageType = CardPart;
    SourceTable = "LT NZ8 Line";

    layout
    {
        area(Content)
        {
            field(Usage; Usage) { ApplicationArea = All; StyleExpr = Rec.Note; }
            cuegroup(Counts)
            {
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
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NZ8 Usage Task", Parameters);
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
        Hits: Integer;
}

page 85762 "LT NZ8 Styled Usage Lines"
{
    PageType = List;
    SourceTable = "LT NZ8 Line";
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
                        Stamper: Codeunit "LT NZ8 Stamper";
                        Applier: Codeunit "LT NZ8 Applier";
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
            part(Info; "LT NZ8 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NZ8 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NZ8 Styled Usage Usage")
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

    local procedure StampMark(Line: Record "LT NZ8 Line")
    var
        Other: Record "LT NZ8 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 85763 "LT NZ8 Styled Usage Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NZ8 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NZ8 Styled Usage Lines", Line);
    end;
}

codeunit 85764 "LT NZ8 Cue Review Nb Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;
        TypedValue: Text;

    [Test]
    [HandlerFunctions('RecStyleCueHandler')]
    procedure NewLine_CueStyleExprOnAFieldOfRec()
    var
        Opener: Codeunit "LT NZ8 Rec Style Cue Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('TextStyleCueHandler')]
    procedure NewLine_CueStyleExprOnATextVariable()
    var
        Opener: Codeunit "LT NZ8 Text Style Cue Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('DecimalCueHandler')]
    procedure NewLine_CueFieldBoundToADecimalVariable()
    var
        Opener: Codeunit "LT NZ8 Decimal Cue Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 hits=0.00 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('TwoBareHandler')]
    procedure NewLine_TwoDrillDownFieldsOutsideACueGroup()
    var
        Opener: Codeunit "LT NZ8 Two Bare Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 hits=0 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('BareByCueHandler')]
    procedure NewLine_DrillDownFieldOutsideNextToACueGroup()
    var
        Opener: Codeunit "LT NZ8 Bare By Cue Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 hits=0 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('BareByWhereHandler')]
    procedure NewLine_DrillDownFieldOutsideNextToTwoCueGroups()
    var
        Opener: Codeunit "LT NZ8 Bare By Where Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('StyledUsageHandler')]
    procedure NewLine_CuePartOtherFieldWithStyleExpr()
    var
        Opener: Codeunit "LT NZ8 Styled Usage Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [ModalPageHandler]
    procedure RecStyleCueHandler(var Lines: TestPage "LT NZ8 Rec Style Cue Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure TextStyleCueHandler(var Lines: TestPage "LT NZ8 Text Style Cue Lines")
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
    procedure DecimalCueHandler(var Lines: TestPage "LT NZ8 Decimal Cue Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Shown += 'hits=' + Lines.Usage.Hits.Value() + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure TwoBareHandler(var Lines: TestPage "LT NZ8 Two Bare Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Shown += 'hits=' + Lines.Usage.Hits.Value() + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure BareByCueHandler(var Lines: TestPage "LT NZ8 Bare By Cue Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Shown += 'hits=' + Lines.Usage.Hits.Value() + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure BareByWhereHandler(var Lines: TestPage "LT NZ8 Bare By Where Lines")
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
    procedure StyledUsageHandler(var Lines: TestPage "LT NZ8 Styled Usage Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Lines.OK().Invoke();
    end;

    local procedure Initialize()
    var
        Line: Record "LT NZ8 Line";
        Detail: Record "LT NZ8 Detail";
        Stamp: Record "LT NZ8 Stamp";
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
        Line: Record "LT NZ8 Line";
    begin
        Line.SetRange("Group Code", 'G1');
        if Line.FindSet() then
            repeat
                Result += Line.Name + '/' + Line.Note + '/' + Line.Mark + '/' + Line.Value + '/' + Line.Shown + '/' + Line.Status + ';';
            until Line.Next() = 0;
    end;

    local procedure Details() Result: Text
    var
        Detail: Record "LT NZ8 Detail";
    begin
        if Detail.FindSet() then
            repeat
                Result += Detail.Text + ';';
            until Detail.Next() = 0;
    end;

    local procedure Stamps() Result: Text
    var
        Stamp: Record "LT NZ8 Stamp";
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
