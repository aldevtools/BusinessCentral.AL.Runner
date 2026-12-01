// Neighbors of the review of al-runner PR 9721 (2026-11-30 09:31Z): write sequences between the save and the update that
// no cell of ListNewLineExtraCodeCodedLandingOtherWrites.al measures, on copies of the probe's page. Each test holds
// Business Central's answer, measured on a local BC 29.1 container (3 runs of 3).

// A table with one row stored before the open, which the Three Tables Recalc modifies.
table 84189 "LT NX2 Spare"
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

// The probe's Recalc with one Modify of an existing row of each of three other tables.
codeunit 84180 "LT NX2 Three Tables Recalc"
{
    procedure Run(var Line: Record "LT NX2 Line")
    var
        Tally: Record "LT NX2 Tally";
        Other: Record "LT NX2 Line";
        Ledger: Record "LT NX2 Ledger";
        Spare: Record "LT NX2 Spare";
    begin
        Tally.Get('T');
        Tally.Hits += 1;
        Tally.Modify();
        Ledger.Get('L');
        Ledger.Modify();
        Spare.Get('S');
        Spare.Modify();
        if Line.GetBySystemId(Line.SystemId) then;
    end;
}

page 84181 "LT NX2 Three Tables Lines"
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
                        Recalc: Codeunit "LT NX2 Three Tables Recalc";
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

codeunit 84182 "LT NX2 Three Tables Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NX2 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NX2 Three Tables Lines", Line);
    end;
}

// The probe's Recalc with one Modify of an existing row of another table and one ModifyAll of the page's table that matches no row.
codeunit 84183 "LT NX2 Modify And Bulk Recalc"
{
    procedure Run(var Line: Record "LT NX2 Line")
    var
        Tally: Record "LT NX2 Tally";
        Other: Record "LT NX2 Line";
        Ledger: Record "LT NX2 Ledger";
        Spare: Record "LT NX2 Spare";
    begin
        Tally.Get('T');
        Tally.Hits += 1;
        Tally.Modify();
        Other.SetRange("Group Code", Line."Group Code");
        Other.SetFilter(Status, '<>%1', '');
        Other.ModifyAll(Mark, 'Done', false);
        if Line.GetBySystemId(Line.SystemId) then;
    end;
}

page 84184 "LT NX2 Modify And Bulk Lines"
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
                        Recalc: Codeunit "LT NX2 Modify And Bulk Recalc";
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

codeunit 84185 "LT NX2 Modify And Bulk Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NX2 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NX2 Modify And Bulk Lines", Line);
    end;
}

// The probe's Recalc with two Modify calls of one row of another table through the same record.
codeunit 84186 "LT NX2 Same Record Recalc"
{
    procedure Run(var Line: Record "LT NX2 Line")
    var
        Tally: Record "LT NX2 Tally";
        Other: Record "LT NX2 Line";
        Ledger: Record "LT NX2 Ledger";
        Spare: Record "LT NX2 Spare";
    begin
        Tally.Get('T');
        Tally.Hits += 1;
        Tally.Modify();
        Tally.Modify();
        if Line.GetBySystemId(Line.SystemId) then;
    end;
}

page 84187 "LT NX2 Same Record Lines"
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
                        Recalc: Codeunit "LT NX2 Same Record Recalc";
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

codeunit 84188 "LT NX2 Same Record Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NX2 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NX2 Same Record Lines", Line);
    end;
}

codeunit 84190 "LT NX2 Sequence Nb Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;
        TypedValue: Text;

    [Test]
    [HandlerFunctions('ThreeTablesHandler')]
    procedure NewLine_LandingModifiesRowsOfThreeOtherTablesBetweenSaveAndUpdate()
    var
        Opener: Codeunit "LT NX2 Three Tables Opener";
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
    [HandlerFunctions('ModifyAndBulkHandler')]
    procedure NewLine_LandingModifiesAnotherRowAndModifyAllMatchingNoRowBetweenSaveAndUpdate()
    var
        Opener: Codeunit "LT NX2 Modify And Bulk Opener";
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
    [HandlerFunctions('SameRecordHandler')]
    procedure NewLine_LandingModifiesOneOtherRowTwiceThroughOneRecordBetweenSaveAndUpdate()
    var
        Opener: Codeunit "LT NX2 Same Record Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 ', Shown);
        Check('rows', 'A/Resolved//V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('tally', '1', TallyHits());
    end;

    [ModalPageHandler]
    procedure ThreeTablesHandler(var Lines: TestPage "LT NX2 Three Tables Lines")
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
    procedure ModifyAndBulkHandler(var Lines: TestPage "LT NX2 Modify And Bulk Lines")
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
    procedure SameRecordHandler(var Lines: TestPage "LT NX2 Same Record Lines")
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
        Spare: Record "LT NX2 Spare";
    begin
        Line.DeleteAll();
        Detail.DeleteAll();
        Stamp.DeleteAll();
        Tally.DeleteAll();
        Ledger.DeleteAll();
        Spare.DeleteAll();
        Tally.Code := 'T';
        Tally.Insert();
        Ledger.Code := 'L';
        Ledger.Insert();
        Spare.Code := 'S';
        Spare.Insert();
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
