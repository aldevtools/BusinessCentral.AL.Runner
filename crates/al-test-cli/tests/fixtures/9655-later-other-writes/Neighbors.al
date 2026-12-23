// Neighbors of ListNewLineExtraCodeCodedLaterOtherWrites.al (al-runner issue 9655), on copies of the probe's page over
// its table and parts. Each test holds Business Central's answer, measured on a local BC 29.1 container (3 runs of 3).

// The probe's Recalc with one Modify of a Tally row with RunTrigger true.
codeunit 83980 "LT NX3 Triggered Recalc"
{
    procedure Run(var Line: Record "LT NX3 Line")
    var
        Tally: Record "LT NX3 Tally";
        TallyAgain: Record "LT NX3 Tally";
        Other: Record "LT NX3 Line";
        Ledger: Record "LT NX3 Ledger";
    begin
        Tally.Get('T');
        Tally.Hits += 1;
        Tally.Modify(true);
        if Line.GetBySystemId(Line.SystemId) then;
    end;
}

// The probe's page whose control calls the Triggered Recalc codeunit.
page 83981 "LT NX3 Triggered Lines"
{
    PageType = List;
    SourceTable = "LT NX3 Line";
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
                        Stamper: Codeunit "LT NX3 Stamper";
                        Applier: Codeunit "LT NX3 Applier";
                        Recalc: Codeunit "LT NX3 Triggered Recalc";
                    begin
                        Rec.ApplyValue();
                        CurrPage.SaveRecord();
                        Rec.GetBySystemId(Rec.SystemId);
                        Stamper.Stamp(Rec);
                        Applier.Apply(Rec);
                        Recalc.Run(Rec);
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
            part(Info; "LT NX3 Info")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Picture; "LT NX3 Picture")
            {
                ApplicationArea = All;
                SubPageLink = "Group Code" = field("Group Code"), "Entry No." = field("Entry No.");
            }
            part(Usage; "LT NX3 Usage")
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

    local procedure StampMark(Line: Record "LT NX3 Line")
    var
        Other: Record "LT NX3 Line";
    begin
        Other.Get(Line."Group Code", Line."Entry No.");
        Other.Mark := 'Stamped';
        Other.Modify();
    end;

    var
        Opened: Boolean;
        Kind: Text;
}

codeunit 83982 "LT NX3 Triggered Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NX3 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NX3 Triggered Lines", Line);
    end;
}

codeunit 83983 "LT NX3 Nb Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;
        TypedValue: Text;

    [Test]
    [HandlerFunctions('TriggeredHandler')]
    procedure NewLine_LaterSetValueModifiesAnOtherRowWithRunTriggerBetweenSaveAndUpdate()
    var
        Opener: Codeunit "LT NX3 Triggered Opener";
    begin
        Initialize();
        Opener.Open('G1');
        Check('shown', 'name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 ', Shown);
        Check('rows', 'A/Resolved/Stamped/V/Value V/Applied;', Rows());
        Check('details', 'A1;A2;', Details());
        Check('stamps', 'Value V;', Stamps());
        Check('tally', '1', TallyHits());
    end;

    [ModalPageHandler]
    procedure TriggeredHandler(var Lines: TestPage "LT NX3 Triggered Lines")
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
        Line: Record "LT NX3 Line";
        Detail: Record "LT NX3 Detail";
        Stamp: Record "LT NX3 Stamp";
        Tally: Record "LT NX3 Tally";
        Ledger: Record "LT NX3 Ledger";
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
        Line: Record "LT NX3 Line";
    begin
        Line.SetRange("Group Code", 'G1');
        if Line.FindSet() then
            repeat
                Result += Line.Name + '/' + Line.Note + '/' + Line.Mark + '/' + Line.Value + '/' + Line.Shown + '/' + Line.Status + ';';
            until Line.Next() = 0;
    end;

    local procedure Details() Result: Text
    var
        Detail: Record "LT NX3 Detail";
    begin
        if Detail.FindSet() then
            repeat
                Result += Detail.Text + ';';
            until Detail.Next() = 0;
    end;

    local procedure Stamps() Result: Text
    var
        Stamp: Record "LT NX3 Stamp";
    begin
        if Stamp.FindSet() then
            repeat
                Result += Stamp.Text + ';';
            until Stamp.Next() = 0;
    end;

    local procedure TallyHits(): Text
    var
        Tally: Record "LT NX3 Tally";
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
