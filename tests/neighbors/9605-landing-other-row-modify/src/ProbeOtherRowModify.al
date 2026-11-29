// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/page/page-saverecord-method
// Scope: in-scope
// local object: a List page with page code and three CardPart FactBoxes whose third enqueues a page background task, whose
//   table field's OnValidate inserts the page's new line, and whose landing control modifies an existing row of another table
//   between CurrPage.SaveRecord() and CurrPage.Update(false), are what is under test
// Fixtures used: own tables 83360 to 83363, pages 83367 to 83369, 83371, 83374 and 83377, codeunits 83364 to 83366, 83370,
//   83372, 83373, 83375 and 83378, test codeunit 83376
// Probe (al-runner issue 9605): the page of ListNewLineExtraCodeCodedRecModify.al's repro, whose Name control, between
//   CurrPage.SaveRecord() and CurrPage.Update(false), calls a codeunit that gets an existing row of another table, adds one to a
//   field, calls Modify() and reads Rec again with GetBySystemId (in place of the modify of the row through another record). A
//   variation page whose Name control modifies that row only, without reading Rec again. The repro's page again with that row
//   inserted by the test without a Commit before the open, and a copy of the repro's page that shows the row's count in a column
//   its OnAfterGetRecord reads. The page is opened with Page.RunModal on a record filtered to one empty group. Readings: what the
//   page and its parts show after each SetValue, the rows after OK, the other table's row and the stamp table. Measured on a local
//   BC 29.1 OnPrem w1 container; CI measured 27.5, 28.5 and 29.0 with the same values.
// Not measured: Modify(true) on a table with an OnModify trigger, the other row missing, and the other row being the source of a
//   FactBox part.
// BC versions: 27, 28, 29
table 83360 "LT NZ1 Line"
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
        Detail: Record "LT NZ1 Detail";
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

table 83361 "LT NZ1 Detail"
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

table 83362 "LT NZ1 Stamp"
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

table 83363 "LT NZ1 Tally"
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

// Counts a change of a line in an existing row of another table, then reads the line again.
codeunit 83364 "LT NZ1 Tallier"
{
    procedure Bump(var Line: Record "LT NZ1 Line")
    var
        Tally: Record "LT NZ1 Tally";
    begin
        Tally.Get('T');
        Tally.Hits += 1;
        Tally.Modify();
        if Line.GetBySystemId(Line.SystemId) then;
    end;
}

// Marks a line as applied, through the record it is given.
codeunit 83365 "LT NZ1 Applier"
{
    procedure Apply(var Line: Record "LT NZ1 Line")
    begin
        Line.Status := 'Applied';
        Line.Modify();
    end;
}

// Writes a stamp row for the line into another table.
codeunit 83366 "LT NZ1 Stamper"
{
    procedure Stamp(Line: Record "LT NZ1 Line")
    var
        Stamp: Record "LT NZ1 Stamp";
    begin
        Stamp.Init();
        Stamp."Line Entry No." := Line."Entry No.";
        Stamp.Text := Line.Shown;
        Stamp.Insert();
    end;
}

// FactBox 1: shows the line's fields and a variable its OnAfterGetRecord sets.
page 83367 "LT NZ1 Info"
{
    PageType = CardPart;
    SourceTable = "LT NZ1 Line";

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
page 83368 "LT NZ1 Picture"
{
    PageType = CardPart;
    SourceTable = "LT NZ1 Line";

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
page 83369 "LT NZ1 Usage"
{
    PageType = CardPart;
    SourceTable = "LT NZ1 Line";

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
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NZ1 Usage Task", Parameters);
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

codeunit 83370 "LT NZ1 Usage Task"
{
    trigger OnRun()
    var
        Detail: Record "LT NZ1 Detail";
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
// sets another field of Rec, saves the new line, modifies an existing row of another table and reads Rec again, and updates the
// page; the Value control's OnValidate sets a field through a table procedure, saves the row, reads it again, writes another table,
// passes Rec to a codeunit that sets Status and modifies it, calls a procedure of a FactBox and updates the page.
page 83371 "LT NZ1 Lines"
{
    PageType = List;
    SourceTable = "LT NZ1 Line";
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
                        Tally: Codeunit "LT NZ1 Tallier";
                    begin
                        Rec.Note := 'Resolved';
                        CurrPage.SaveRecord();
                        Tally.Bump(Rec);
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
                        Stamper: Codeunit "LT NZ1 Stamper";
                        Applier: Codeunit "LT NZ1 Applier";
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
            part(Info; "LT NZ1 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NZ1 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NZ1 Usage")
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

    local procedure StampMark(Line: Record "LT NZ1 Line")
    var
        Other: Record "LT NZ1 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 83372 "LT NZ1 Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NZ1 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NZ1 Lines", Line);
    end;
}

codeunit 83373 "LT NZ1 Mode"
{
    SingleInstance = true;

    var
        Current: Integer;

    procedure Set(NewMode: Integer)
    begin
        Current := NewMode;
    end;

    procedure Get(): Integer
    begin
        exit(Current);
    end;
}

// The variation page: the repro's page whose Name control saves, then does what the mode asks, then updates.
page 83374 "LT NZ1 Var Lines"
{
    PageType = List;
    SourceTable = "LT NZ1 Line";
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
                        Mode: Codeunit "LT NZ1 Mode";
                    begin
                        Rec.Note := 'Resolved';
                        CurrPage.SaveRecord();
                        case Mode.Get() of
                            1:
                                BumpTally();
                        end;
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
                        Stamper: Codeunit "LT NZ1 Stamper";
                        Applier: Codeunit "LT NZ1 Applier";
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
            part(Info; "LT NZ1 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NZ1 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NZ1 Usage")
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

    // Adds one to the hits of the existing row of the other table, without reading Rec again.
    local procedure BumpTally()
    var
        Tally: Record "LT NZ1 Tally";
    begin
        Tally.Get('T');
        Tally.Hits += 1;
        Tally.Modify();
    end;

    local procedure StampMark(Line: Record "LT NZ1 Line")
    var
        Other: Record "LT NZ1 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 83375 "LT NZ1 Var Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NZ1 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NZ1 Var Lines", Line);
    end;
}

codeunit 83376 "LT NZ1 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;

    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure NewLine_LandingModifiesAnotherTableRowAndReadsRecAgain_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NZ1 Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 ', Shown);
        Check('rows', 'A/Resolved//V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('tally', '1', Hits());
    end;

    [Test]
    [HandlerFunctions('VarHandler')]
    procedure NewLine_LandingModifiesAnotherTableRowOnly_ShowsAndSavesTheRow()
    begin
        Initialize();
        RunVar(1);
        Check('shown', 'name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 ', Shown);
        Check('rows', 'A/Resolved//V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('tally', '1', Hits());
    end;

    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure NewLine_LandingModifiesAnotherTableRowInsertedWithoutCommit_ShowsAndSavesTheRow()
    var
        Tally: Record "LT NZ1 Tally";
        Opener: Codeunit "LT NZ1 Opener";
    begin
        Initialize();
        Tally.Get('T');
        Tally.Delete();
        Commit();
        Tally.Init();
        Tally.Code := 'T';
        Tally.Insert();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 ', Shown);
        Check('rows', 'A/Resolved//V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('tally', '1', Hits());
    end;

    [Test]
    [HandlerFunctions('HitsHandler')]
    procedure NewLine_LandingModifiesAnotherTableRowThePageShows_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NZ1 Hits Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved///Noted/1 part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted/1 part=Resolved//A usage=2 ', Shown);
        Check('rows', 'A/Resolved//V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('tally', '1', Hits());
    end;
    [ModalPageHandler]
    procedure LinesHandler(var Lines: TestPage "LT NZ1 Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Lines.Value.SetValue('V');
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure VarHandler(var Lines: TestPage "LT NZ1 Var Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Lines.Value.SetValue('V');
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Lines.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HitsHandler(var Lines: TestPage "LT NZ1 Hits Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value() + '/' + Lines.Hits.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Lines.Value.SetValue('V');
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Kind.Value() + '/' + Lines.Hits.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Lines.OK().Invoke();
    end;
    local procedure Initialize()
    var
        Line: Record "LT NZ1 Line";
        Detail: Record "LT NZ1 Detail";
        Stamp: Record "LT NZ1 Stamp";
        Tally: Record "LT NZ1 Tally";
        Mode: Codeunit "LT NZ1 Mode";
    begin
        Line.DeleteAll();
        Detail.DeleteAll();
        Stamp.DeleteAll();
        Tally.DeleteAll();
        Tally.Code := 'T';
        Tally.Insert();
        Mode.Set(0);
        Commit();
        Shown := '';
    end;

    local procedure RunVar(M: Integer)
    var
        Mode: Codeunit "LT NZ1 Mode";
        Opener: Codeunit "LT NZ1 Var Opener";
    begin
        Mode.Set(M);
        Opener.Open('G1');
    end;

    local procedure Rows() Result: Text
    var
        Line: Record "LT NZ1 Line";
    begin
        Line.SetRange("Group Code", 'G1');
        if Line.FindSet() then
            repeat
                Result += Line.Name + '/' + Line.Note + '/' + Line.Mark + '/' + Line.Value + '/' + Line.Shown + '/' + Line.Status + ';';
            until Line.Next() = 0;
    end;

    local procedure Details() Result: Text
    var
        Detail: Record "LT NZ1 Detail";
    begin
        if Detail.FindSet() then
            repeat
                Result += Detail.Text + ';';
            until Detail.Next() = 0;
    end;

    local procedure Stamps() Result: Text
    var
        Stamp: Record "LT NZ1 Stamp";
    begin
        if Stamp.FindSet() then
            repeat
                Result += Stamp.Text + ';';
            until Stamp.Next() = 0;
    end;

    local procedure Hits(): Text
    var
        Tally: Record "LT NZ1 Tally";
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

// The repro's page with a column that shows the other table's row, read in OnAfterGetRecord.
page 83377 "LT NZ1 Hits Lines"
{
    PageType = List;
    SourceTable = "LT NZ1 Line";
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
                        Tally: Codeunit "LT NZ1 Tallier";
                    begin
                        Rec.Note := 'Resolved';
                        CurrPage.SaveRecord();
                        Tally.Bump(Rec);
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
                        Stamper: Codeunit "LT NZ1 Stamper";
                        Applier: Codeunit "LT NZ1 Applier";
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
                field(Hits; Hits) { ApplicationArea = All; Editable = false; }
            }
        }
        area(FactBoxes)
        {
            part(Info; "LT NZ1 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NZ1 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NZ1 Usage")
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
    var
        Tally: Record "LT NZ1 Tally";
    begin
        Kind := '';
        if Opened and (Rec.Note <> '') then
            Kind := 'Noted';
        Hits := '';
        if Tally.Get('T') then
            Hits := Format(Tally.Hits);
    end;

    trigger OnDeleteRecord(): Boolean
    begin
        exit(true);
    end;

    local procedure StampMark(Line: Record "LT NZ1 Line")
    var
        Other: Record "LT NZ1 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
        Hits: Text;
}

codeunit 83378 "LT NZ1 Hits Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NZ1 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NZ1 Hits Lines", Line);
    end;
}
