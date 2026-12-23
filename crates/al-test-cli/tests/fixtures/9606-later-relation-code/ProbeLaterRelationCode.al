// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/properties/devenv-tablerelation-property
// Scope: in-scope
// local object: a List page with page code and three CardPart FactBoxes whose third enqueues a page background task, whose
//   table field's OnValidate inserts the page's new line, and whose later control carries a filtered TableRelation over a table
//   field with an OnValidate of its own, are what is under test
// Fixtures used: own tables 83580 to 83583, pages 83586 to 83588 and 83590, codeunits 83584, 83585, 83589 and 83591, test
//   codeunit 83592
// Probe (al-runner issue 9606): the page of ListNewLineExtraCodeCodedRecModify.al's repro, whose Value control declares
//   TableRelation = "LT NZ4 Choice".Value where("Group Code" = field("Group Code"), "Line Entry No." = field("Entry No."),
//   Active = const(true)), and whose table field Value has an OnValidate of its own that clears Shown and sets Checked, a field
//   only it writes, which the page shows. After the new line lands, the test types V into Value: with no choice row, with an
//   active choice row V of the line, with an inactive one, with an active choice row V of another line, and with an active
//   choice row of the line that holds v (another case) or VX (starts with V). The page is opened with Page.RunModal on a record
//   filtered to one empty group. Readings: what the page and its parts show after each SetValue, the rows after OK, the detail
//   and stamp tables, and, in the cells with a choice row, whether that row's line is the saved line (same or other). In every
//   cell the page shows and saves the typed V and the table trigger's Checked. Measured on a local BC 29.1 OnPrem w1
//   container; CI measured 27.5, 28.5 and 29.0 with the same values.
// Not measured: a TableRelation on the table field instead of the page control, ValidateTableRelation = false, and a relation
//   to a field that is not part of the related table's key.
// BC versions: 27, 28, 29
table 83580 "LT NZ4 Line"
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
        Detail: Record "LT NZ4 Detail";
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

table 83581 "LT NZ4 Detail"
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

table 83582 "LT NZ4 Stamp"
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

// The values a line may choose from; the page's Value control looks them up. The test keeps it empty.
table 83583 "LT NZ4 Choice"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Group Code"; Code[10]) { }
        field(2; "Line Entry No."; Integer) { }
        field(3; Value; Text[30]) { }
        field(4; Active; Boolean) { }
    }

    keys
    {
        key(PK; "Group Code", "Line Entry No.", Value) { Clustered = true; }
    }
}

// Marks a line as applied, through the record it is given.
codeunit 83584 "LT NZ4 Applier"
{
    procedure Apply(var Line: Record "LT NZ4 Line")
    begin
        Line.Status := 'Applied';
        Line.Modify();
    end;
}

// Writes a stamp row for the line into another table.
codeunit 83585 "LT NZ4 Stamper"
{
    procedure Stamp(Line: Record "LT NZ4 Line")
    var
        Stamp: Record "LT NZ4 Stamp";
    begin
        Stamp.Init();
        Stamp."Line Entry No." := Line."Entry No.";
        Stamp.Text := Line.Shown;
        Stamp.Insert();
    end;
}

// FactBox 1: shows the line's fields and a variable its OnAfterGetRecord sets.
page 83586 "LT NZ4 Info"
{
    PageType = CardPart;
    SourceTable = "LT NZ4 Line";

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
page 83587 "LT NZ4 Picture"
{
    PageType = CardPart;
    SourceTable = "LT NZ4 Line";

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
page 83588 "LT NZ4 Usage"
{
    PageType = CardPart;
    SourceTable = "LT NZ4 Line";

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
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"LT NZ4 Usage Task", Parameters);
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

codeunit 83589 "LT NZ4 Usage Task"
{
    trigger OnRun()
    var
        Detail: Record "LT NZ4 Detail";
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
// control, which carries a TableRelation filtered on the line, shows a table field with an OnValidate of its own; its OnValidate
// sets a field through a table procedure, saves the row, reads it again, writes another table, passes Rec to a
// codeunit that sets Status and modifies it, calls a procedure of a FactBox and updates the page.
page 83590 "LT NZ4 Lines"
{
    PageType = List;
    SourceTable = "LT NZ4 Line";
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
                    TableRelation = "LT NZ4 Choice".Value where("Group Code" = field("Group Code"), "Line Entry No." = field("Entry No."), Active = const(true));

                    trigger OnValidate()
                    var
                        Stamper: Codeunit "LT NZ4 Stamper";
                        Applier: Codeunit "LT NZ4 Applier";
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
            part(Info; "LT NZ4 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NZ4 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NZ4 Usage")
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

    local procedure StampMark(Line: Record "LT NZ4 Line")
    var
        Other: Record "LT NZ4 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 83591 "LT NZ4 Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NZ4 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NZ4 Lines", Line);
    end;
}

codeunit 83592 "LT NZ4 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;
        TypedValue: Text;

    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure NewLine_LaterSetValueRelatedNoRowFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NZ4 Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure NewLine_LaterSetValueRelatedRowOfTheLineFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NZ4 Opener";
    begin
        Initialize();
        AddChoice(0, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure NewLine_LaterSetValueRelatedRowInactiveFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NZ4 Opener";
    begin
        Initialize();
        AddChoice(0, false, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
    end;

    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure NewLine_LaterSetValueRelatedRowOfOtherLineFieldWithCode_ShowsAndSavesTheRow()
    var
        Opener: Codeunit "LT NZ4 Opener";
    begin
        Initialize();
        AddChoice(1, true, 'V');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'other', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure NewLine_LaterSetValueRelatedRowOfTheLineInOtherCaseFieldWithCode_KeepsTypedValue()
    var
        Opener: Codeunit "LT NZ4 Opener";
    begin
        Initialize();
        AddChoice(0, true, 'v');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [Test]
    [HandlerFunctions('LinesHandler')]
    procedure NewLine_LaterSetValueRelatedRowOfTheLineStartsWithTypedFieldWithCode_KeepsTypedValue()
    var
        Opener: Codeunit "LT NZ4 Opener";
    begin
        Initialize();
        AddChoice(0, true, 'VX');
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Checked/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied/Checked;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('choice', 'same', ChoiceLine());
    end;

    [ModalPageHandler]
    procedure LinesHandler(var Lines: TestPage "LT NZ4 Lines")
    begin
        Lines.New();
        Lines.Name.SetValue('A');
        Shown += 'name=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' ';
        Lines.Value.SetValue(TypedValue);
        Shown += 'value=' + Lines.Name.Value() + '/' + Lines.Note.Value() + '/' + Lines.Mark.Value() + '/' + Lines.Value.Value() + '/' + Lines.Shown.Value() + '/' + Lines.Status.Value() + '/' + Lines.Checked.Value() + '/' + Lines.Kind.Value();
        Shown += ' part=' + Lines.Info.Note.Value() + '/' + Lines.Info.Mark.Value() + '/' + Lines.Info.Info.Value() + ' usage=' + Lines.Usage.Usage.Value() + ' ';
        Lines.OK().Invoke();
    end;

    local procedure Initialize()
    var
        Line: Record "LT NZ4 Line";
        Detail: Record "LT NZ4 Detail";
        Stamp: Record "LT NZ4 Stamp";
        Choice: Record "LT NZ4 Choice";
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
        Line: Record "LT NZ4 Line";
    begin
        Line.SetRange("Group Code", 'G1');
        if Line.FindSet() then
            repeat
                Result += Line.Name + '/' + Line.Note + '/' + Line.Mark + '/' + Line.Value + '/' + Line.Shown + '/' + Line.Status + '/' + Line.Checked + ';';
            until Line.Next() = 0;
    end;

    local procedure Details() Result: Text
    var
        Detail: Record "LT NZ4 Detail";
    begin
        if Detail.FindSet() then
            repeat
                Result += Detail.Text + ';';
            until Detail.Next() = 0;
    end;

    local procedure Stamps() Result: Text
    var
        Stamp: Record "LT NZ4 Stamp";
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
        Line: Record "LT NZ4 Line";
        Choice: Record "LT NZ4 Choice";
    begin
        Line."Group Code" := 'G0';
        Line.Insert();
        Choice."Group Code" := 'G1';
        Choice."Line Entry No." := Line."Entry No." + 1 + Offset;
        Choice.Value := Value;
        Choice.Active := Active;
        Choice.Insert();
        Line.Delete();
        Commit();
    end;

    // Whether the choice row's line is the line the page saved: same or other.
    local procedure ChoiceLine(): Text
    var
        Line: Record "LT NZ4 Line";
        Choice: Record "LT NZ4 Choice";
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
