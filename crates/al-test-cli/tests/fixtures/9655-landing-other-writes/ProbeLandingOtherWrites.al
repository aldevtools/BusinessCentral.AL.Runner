// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-modifyall-method
// Scope: in-scope
// local object: a List page with page code and three CardPart FactBoxes whose third enqueues a page background task, whose
//   table field's OnValidate inserts the page's new line, and whose landing control's OnValidate writes rows of other tables
//   and of its own between the save and the update, are what is under test
// Fixtures used: own tables 83900 to 83904, pages 83908 to 83910, 83912, 83915, 83918, 83921, 83924, codeunits 83905 to 83907,
//   83911, 83913 and 83914, 83916 and 83917, 83919 and 83920, 83922 and 83923, 83925, test codeunit 83926
// Probe (al-runner issue 9655): the page of ListNewLineExtraCodeCodedRecModify.al's repro whose Name control, between
//   CurrPage.SaveRecord() and CurrPage.Update(false), passes Rec to a codeunit, Recalc, that writes five times: a Modify of a
//   Tally row the test committed, a Modify of the same row through a second record, two ModifyAll calls on the page's table
//   filtered to lines of the group with a Status (none has one), with RunTrigger false, and a Modify of a Ledger row the test
//   committed; then it reads Rec again with GetBySystemId. Four variations of Recalc, each on a copy of the page, keep one
//   part: the two Modify calls of the Tally row, the two ModifyAll calls, one Modify of a Tally row and one of a Ledger row,
//   and the two ModifyAll calls with RunTrigger true. Each page is opened with Page.RunModal on a record filtered to one empty
//   group. Readings: what the page and its parts show after each SetValue, the rows after OK, the detail, stamp and tally
//   tables. Measured on a local BC 29.1 OnPrem w1 container.
// Not measured: a ModifyAll that matches a row, a Modify with RunTrigger true, a row inserted or deleted, a Commit, a
//   RecordRef.
// BC versions: 27, 28, 29
table 83900 "LT NX2 Line"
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
        Detail: Record "LT NX2 Detail";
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

table 83901 "LT NX2 Detail"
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

table 83902 "LT NX2 Stamp"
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

table 83903 "LT NX2 Tally"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Hits; Integer) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 83904 "LT NX2 Ledger"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Text; Text[30]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

// Recalculates after a change of a line: counts it in an existing row of another table and saves that row once more through a
// second record, marks the lines of its group that carry a Status as done, saves an existing row of a third table, and reads the
// line again.
codeunit 83905 "LT NX2 Recalc"
{
    procedure Run(var Line: Record "LT NX2 Line")
    var
        Tally: Record "LT NX2 Tally";
        TallyAgain: Record "LT NX2 Tally";
        Other: Record "LT NX2 Line";
        Ledger: Record "LT NX2 Ledger";
    begin
        Tally.Get('T');
        Tally.Hits += 1;
        Tally.Modify();
        TallyAgain.Get('T');
        TallyAgain.Modify();
        Other.SetRange("Group Code", Line."Group Code");
        Other.SetFilter(Status, '<>%1', '');
        Other.ModifyAll(Mark, 'Done', false);
        Other.ModifyAll(Status, 'Done', false);
        Ledger.Get('L');
        Ledger.Modify();
        if Line.GetBySystemId(Line.SystemId) then;
    end;
}

// Marks a line as applied, through the record it is given.
codeunit 83906 "LT NX2 Applier"
{
    procedure Apply(var Line: Record "LT NX2 Line")
    begin
        Line.Status := 'Applied';
        Line.Modify();
    end;
}

// Writes a stamp row for the line into another table.
codeunit 83907 "LT NX2 Stamper"
{
    procedure Stamp(Line: Record "LT NX2 Line")
    var
        Stamp: Record "LT NX2 Stamp";
    begin
        Stamp.Init();
        Stamp."Line Entry No." := Line."Entry No.";
        Stamp.Text := Line.Shown;
        Stamp.Insert();
    end;
}

// FactBox 1: shows the line's fields and a variable its OnAfterGetRecord sets.
page 83908 "LT NX2 Info"
{
    PageType = CardPart;
    SourceTable = "LT NX2 Line";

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
page 83909 "LT NX2 Picture"
{
    PageType = CardPart;
    SourceTable = "LT NX2 Line";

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
page 83910 "LT NX2 Usage"
{
    PageType = CardPart;
    SourceTable = "LT NX2 Line";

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
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NX2 Usage Task", Parameters);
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

codeunit 83911 "LT NX2 Usage Task"
{
    trigger OnRun()
    var
        Detail: Record "LT NX2 Detail";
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
// sets another field of Rec, saves the new line, recalculates (five writes) and updates the page; the Value
// control's OnValidate sets a field through a table procedure, saves the row, reads it again, writes another table, passes Rec to
// a codeunit that sets Status and modifies it, calls a procedure of a FactBox and updates the page.
page 83912 "LT NX2 Lines"
{
    PageType = List;
    SourceTable = "LT NX2 Line";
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
                    var
                        Recalc: Codeunit "LT NX2 Recalc";
                    begin
                        Rec.Note := 'Resolved';
                        CurrPage.SaveRecord();
                        Recalc.Run(Rec);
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
                        Stamper: Codeunit "LT NX2 Stamper";
                        Applier: Codeunit "LT NX2 Applier";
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
            part(Info; "LT NX2 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NX2 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NX2 Usage")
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

    local procedure StampMark(Line: Record "LT NX2 Line")
    var
        Other: Record "LT NX2 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 83913 "LT NX2 Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NX2 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NX2 Lines", Line);
    end;
}

// The probe's Recalc with only the two Modify calls of one Tally row, through two records.
codeunit 83914 "LT NX2 Twice Recalc"
{
    procedure Run(var Line: Record "LT NX2 Line")
    var
        Tally: Record "LT NX2 Tally";
        TallyAgain: Record "LT NX2 Tally";
        Other: Record "LT NX2 Line";
        Ledger: Record "LT NX2 Ledger";
    begin
        Tally.Get('T');
        Tally.Hits += 1;
        Tally.Modify();
        TallyAgain.Get('T');
        TallyAgain.Modify();
        if Line.GetBySystemId(Line.SystemId) then;
    end;
}

// The probe's page whose control calls the Twice Recalc codeunit.
page 83915 "LT NX2 Twice Lines"
{
    PageType = List;
    SourceTable = "LT NX2 Line";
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
                    var
                        Recalc: Codeunit "LT NX2 Twice Recalc";
                    begin
                        Rec.Note := 'Resolved';
                        CurrPage.SaveRecord();
                        Recalc.Run(Rec);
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
                        Stamper: Codeunit "LT NX2 Stamper";
                        Applier: Codeunit "LT NX2 Applier";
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
            part(Info; "LT NX2 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NX2 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NX2 Usage")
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

    local procedure StampMark(Line: Record "LT NX2 Line")
    var
        Other: Record "LT NX2 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 83916 "LT NX2 Twice Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NX2 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NX2 Twice Lines", Line);
    end;
}

// The probe's Recalc with only the two ModifyAll calls of the lines.
codeunit 83917 "LT NX2 Bulk Recalc"
{
    procedure Run(var Line: Record "LT NX2 Line")
    var
        Tally: Record "LT NX2 Tally";
        TallyAgain: Record "LT NX2 Tally";
        Other: Record "LT NX2 Line";
        Ledger: Record "LT NX2 Ledger";
    begin
        Other.SetRange("Group Code", Line."Group Code");
        Other.SetFilter(Status, '<>%1', '');
        Other.ModifyAll(Mark, 'Done', false);
        Other.ModifyAll(Status, 'Done', false);
        if Line.GetBySystemId(Line.SystemId) then;
    end;
}

// The probe's page whose control calls the Bulk Recalc codeunit.
page 83918 "LT NX2 Bulk Lines"
{
    PageType = List;
    SourceTable = "LT NX2 Line";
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
                    var
                        Recalc: Codeunit "LT NX2 Bulk Recalc";
                    begin
                        Rec.Note := 'Resolved';
                        CurrPage.SaveRecord();
                        Recalc.Run(Rec);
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
                        Stamper: Codeunit "LT NX2 Stamper";
                        Applier: Codeunit "LT NX2 Applier";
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
            part(Info; "LT NX2 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NX2 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NX2 Usage")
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

    local procedure StampMark(Line: Record "LT NX2 Line")
    var
        Other: Record "LT NX2 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 83919 "LT NX2 Bulk Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NX2 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NX2 Bulk Lines", Line);
    end;
}

// The probe's Recalc with one Modify of a Tally row and one of a Ledger row.
codeunit 83920 "LT NX2 Two Tables Recalc"
{
    procedure Run(var Line: Record "LT NX2 Line")
    var
        Tally: Record "LT NX2 Tally";
        TallyAgain: Record "LT NX2 Tally";
        Other: Record "LT NX2 Line";
        Ledger: Record "LT NX2 Ledger";
    begin
        Tally.Get('T');
        Tally.Hits += 1;
        Tally.Modify();
        Ledger.Get('L');
        Ledger.Modify();
        if Line.GetBySystemId(Line.SystemId) then;
    end;
}

// The probe's page whose control calls the Two Tables Recalc codeunit.
page 83921 "LT NX2 Two Tables Lines"
{
    PageType = List;
    SourceTable = "LT NX2 Line";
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
                    var
                        Recalc: Codeunit "LT NX2 Two Tables Recalc";
                    begin
                        Rec.Note := 'Resolved';
                        CurrPage.SaveRecord();
                        Recalc.Run(Rec);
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
                        Stamper: Codeunit "LT NX2 Stamper";
                        Applier: Codeunit "LT NX2 Applier";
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
            part(Info; "LT NX2 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NX2 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NX2 Usage")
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

    local procedure StampMark(Line: Record "LT NX2 Line")
    var
        Other: Record "LT NX2 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 83922 "LT NX2 Two Tables Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NX2 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NX2 Two Tables Lines", Line);
    end;
}

// The probe's Recalc with only the two ModifyAll calls of the lines, with RunTrigger true.
codeunit 83923 "LT NX2 Bulk Trigger Recalc"
{
    procedure Run(var Line: Record "LT NX2 Line")
    var
        Tally: Record "LT NX2 Tally";
        TallyAgain: Record "LT NX2 Tally";
        Other: Record "LT NX2 Line";
        Ledger: Record "LT NX2 Ledger";
    begin
        Other.SetRange("Group Code", Line."Group Code");
        Other.SetFilter(Status, '<>%1', '');
        Other.ModifyAll(Mark, 'Done', true);
        Other.ModifyAll(Status, 'Done', true);
        if Line.GetBySystemId(Line.SystemId) then;
    end;
}

// The probe's page whose control calls the Bulk Trigger Recalc codeunit.
page 83924 "LT NX2 Bulk Trigger Lines"
{
    PageType = List;
    SourceTable = "LT NX2 Line";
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
                    var
                        Recalc: Codeunit "LT NX2 Bulk Trigger Recalc";
                    begin
                        Rec.Note := 'Resolved';
                        CurrPage.SaveRecord();
                        Recalc.Run(Rec);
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
                        Stamper: Codeunit "LT NX2 Stamper";
                        Applier: Codeunit "LT NX2 Applier";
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
            part(Info; "LT NX2 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NX2 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NX2 Usage")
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

    local procedure StampMark(Line: Record "LT NX2 Line")
    var
        Other: Record "LT NX2 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 83925 "LT NX2 Bulk Trigger Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NX2 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NX2 Bulk Trigger Lines", Line);
    end;
}

codeunit 83926 "LT NX2 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;
        TypedValue: Text;

    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure NewLine_LandingWritesFiveTimesBetweenSaveAndUpdate_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NX2 Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 ', Shown);
        Check('rows', 'A/Resolved//V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('tally', '1', TallyHits());
    end;

    [Test]
    [HandlerFunctions('TwiceHandler')]
    procedure NewLine_LandingModifiesOneOtherRowThroughTwoRecordsBetweenSaveAndUpdate_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NX2 Twice Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 ', Shown);
        Check('rows', 'A/Resolved//V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('tally', '1', TallyHits());
    end;

    [Test]
    [HandlerFunctions('BulkHandler')]
    procedure NewLine_LandingModifyAllsOfThePageTableMatchingNoRowBetweenSaveAndUpdate_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NX2 Bulk Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 ', Shown);
        Check('rows', 'A/Resolved//V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('tally', '0', TallyHits());
    end;

    [Test]
    [HandlerFunctions('TwoTablesHandler')]
    procedure NewLine_LandingModifiesRowsOfTwoOtherTablesBetweenSaveAndUpdate_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NX2 Two Tables Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 ', Shown);
        Check('rows', 'A/Resolved//V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('tally', '1', TallyHits());
    end;

    [Test]
    [HandlerFunctions('BulkTriggerHandler')]
    procedure NewLine_LandingModifyAllsWithRunTriggerMatchingNoRowBetweenSaveAndUpdate_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NX2 Bulk Trigger Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 ', Shown);
        Check('rows', 'A/Resolved//V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('tally', '0', TallyHits());
    end;

    [ModalPageHandler]
    procedure LinesHandler(var Lines: TestPage "LT NX2 Lines")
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
    procedure TwiceHandler(var Lines: TestPage "LT NX2 Twice Lines")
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
    procedure BulkHandler(var Lines: TestPage "LT NX2 Bulk Lines")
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
    procedure TwoTablesHandler(var Lines: TestPage "LT NX2 Two Tables Lines")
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
    procedure BulkTriggerHandler(var Lines: TestPage "LT NX2 Bulk Trigger Lines")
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
        Line: Record "LT NX2 Line";
        Detail: Record "LT NX2 Detail";
        Stamp: Record "LT NX2 Stamp";
        Tally: Record "LT NX2 Tally";
        Ledger: Record "LT NX2 Ledger";
    begin
        Line.DeleteAll();
        Detail.DeleteAll();
        Stamp.DeleteAll();
        Tally.DeleteAll();
        Ledger.DeleteAll();
        Tally.Code := 'T';
        Tally.Insert();
        Ledger.Code := 'L';
        Ledger.Insert();
        Commit();
        Shown := '';
        TypedValue := 'V';
    end;

    local procedure Rows() Result: Text
    var
        Line: Record "LT NX2 Line";
    begin
        Line.SetRange("Group Code", 'G1');
        if Line.FindSet() then
            repeat
                Result += Line.Name + '/' + Line.Note + '/' + Line.Mark + '/' + Line.Value + '/' + Line.Shown + '/' + Line.Status + ';';
            until Line.Next() = 0;
    end;

    local procedure Details() Result: Text
    var
        Detail: Record "LT NX2 Detail";
    begin
        if Detail.FindSet() then
            repeat
                Result += Detail.Text + ';';
            until Detail.Next() = 0;
    end;

    local procedure Stamps() Result: Text
    var
        Stamp: Record "LT NX2 Stamp";
    begin
        if Stamp.FindSet() then
            repeat
                Result += Stamp.Text + ';';
            until Stamp.Next() = 0;
    end;

    local procedure TallyHits(): Text
    var
        Tally: Record "LT NX2 Tally";
    begin
        Tally.Get('T');
        exit(Format(Tally.Hits));
    end;


    local procedure Check(What: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected <%2>, found <%3>.', What, Expected, Actual);
    end;
}
