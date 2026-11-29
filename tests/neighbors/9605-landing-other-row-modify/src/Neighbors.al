// Neighbors of ListNewLineExtraCodeCodedOtherRowModify.al (al-runner issue 9605): between the landing control's
// CurrPage.SaveRecord() and CurrPage.Update(false), other writes than one Modify of a row of another table stored before the page
// opened, and that Modify seen by a bound subscriber, on a copy of the probe's page over its table and parts. Each test holds
// Business Central's answer, measured on a local BC 29.1 container (3 runs of 3).

// The probe's variation page, whose Name control saves, then does what the mode asks, then updates.
page 83632 "LT NZ1 Nb Lines"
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
                        if Mode.Get() = 5 then
                            InsertTally('U');
                        CurrPage.SaveRecord();
                        case Mode.Get() of
                            1:
                                InsertTally('U');
                            2:
                                begin
                                    BumpTally('T');
                                    BumpTally('T');
                                end;
                            3:
                                DeleteTally('T');
                            4:
                                begin
                                    BumpTally('T');
                                    StampMark(Rec);
                                end;
                            5:
                                BumpTally('U');
                            6:
                                begin
                                    BumpTally('T');
                                    Rec.Mark := 'Late';
                                end;
                            7:
                                RenameDetail(Rec);
                            8:
                                RenameTally();
                            9:
                                ModifyAllTally();
                            10:
                                BumpTallyThroughRecordRef();
                            11:
                                begin
                                    BumpTally('T');
                                    Commit();
                                end;
                            12:
                                BumpTally('T');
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

    local procedure InsertTally(Code: Code[10])
    var
        Tally: Record "LT NZ1 Tally";
    begin
        Tally.Code := Code;
        Tally.Insert();
    end;

    local procedure BumpTally(Code: Code[10])
    var
        Tally: Record "LT NZ1 Tally";
    begin
        Tally.Get(Code);
        Tally.Hits += 1;
        Tally.Modify();
    end;

    local procedure DeleteTally(Code: Code[10])
    var
        Tally: Record "LT NZ1 Tally";
    begin
        Tally.Get(Code);
        Tally.Delete();
    end;

    local procedure RenameTally()
    var
        Tally: Record "LT NZ1 Tally";
    begin
        Tally.Get('T');
        Tally.Rename('U');
    end;

    local procedure ModifyAllTally()
    var
        Tally: Record "LT NZ1 Tally";
    begin
        Tally.SetRange(Code, 'T');
        Tally.ModifyAll(Hits, 5);
    end;

    local procedure BumpTallyThroughRecordRef()
    var
        Ref: RecordRef;
        Hits: FieldRef;
    begin
        Ref.Open(Database::"LT NZ1 Tally");
        Ref.FindFirst();
        Hits := Ref.Field(2);
        Hits.Value := 1;
        Ref.Modify();
    end;

    // Modifies the first detail row the table field's OnValidate inserted for the line before the save.
    local procedure RenameDetail(Line: Record "LT NZ1 Line")
    var
        Detail: Record "LT NZ1 Detail";
    begin
        Detail.SetRange("Line Entry No.", Line."Entry No.");
        Detail.FindFirst();
        Detail.Text := 'Late';
        Detail.Modify();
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

codeunit 83633 "LT NZ1 Nb Opener"
{
    procedure Open(GroupCode: Code[10])
    var
        Line: Record "LT NZ1 Line";
    begin
        Line.SetRange("Group Code", GroupCode);
        Page.RunModal(Page::"LT NZ1 Nb Lines", Line);
    end;
}

codeunit 83634 "LT NZ1 Nb Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Shown: Text;

    [Test]
    [HandlerFunctions('NbHandler')]
    procedure NewLine_LandingInsertsAnotherTableRowBetweenSaveAndUpdate()
    begin
        Run(1);
        Check('name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 rows=A/Resolved//V/Value V/Applied; tally=T:0;U:0;', Result());
    end;

    [Test]
    [HandlerFunctions('NbHandler')]
    procedure NewLine_LandingModifiesAnotherTableRowTwice()
    begin
        Run(2);
        Check('name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 rows=A/Resolved//V/Value V/Applied; tally=T:2;', Result());
    end;

    [Test]
    [HandlerFunctions('NbHandler')]
    procedure NewLine_LandingDeletesAnotherTableRow()
    begin
        Run(3);
        Check('name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 rows=A/Resolved//V/Value V/Applied; tally=', Result());
    end;

    [Test]
    [HandlerFunctions('NbHandler')]
    procedure NewLine_LandingModifiesAnotherTableRowAndTheRow()
    begin
        Run(4);
        Check('name=A/Resolved/Stamped//Noted part=Resolved/Stamped/A value=A/Resolved/Stamped/V/Value V/Applied/Noted part=Resolved/Stamped/A usage=2 rows=A/Resolved/Stamped/V/Value V/Applied; tally=T:1;', Result());
    end;

    [Test]
    [HandlerFunctions('NbHandler')]
    procedure NewLine_LandingModifiesAnotherTableRowItInsertedBeforeTheSave()
    begin
        Run(5);
        Check('name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 rows=A/Resolved//V/Value V/Applied; tally=T:0;U:1;', Result());
    end;

    [Test]
    [HandlerFunctions('NbHandler')]
    procedure NewLine_LandingModifiesAnotherTableRowThenSetsAFieldOfRec()
    begin
        Run(6);
        Check('name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 rows=A/Resolved//V/Value V/Applied; tally=T:1;', Result());
    end;

    [Test]
    [HandlerFunctions('NbHandler')]
    procedure NewLine_LandingModifiesAnotherTableRowTheValidationInserted()
    begin
        Run(7);
        Check('name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 rows=A/Resolved//V/Value V/Applied; tally=T:0; details=Late;A2;', Result() + ' details=' + Details());
    end;

    [Test]
    [HandlerFunctions('NbHandler')]
    procedure NewLine_LandingRenamesAnotherTableRow()
    begin
        Run(8);
        Check('name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 rows=A/Resolved//V/Value V/Applied; tally=U:0;', Result());
    end;

    [Test]
    [HandlerFunctions('NbHandler')]
    procedure NewLine_LandingModifiesAnotherTableRowWithModifyAll()
    begin
        Run(9);
        Check('name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 rows=A/Resolved//V/Value V/Applied; tally=T:5;', Result());
    end;

    [Test]
    [HandlerFunctions('NbHandler')]
    procedure NewLine_LandingModifiesAnotherTableRowThroughARecordRef()
    begin
        Run(10);
        Check('name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 rows=A/Resolved//V/Value V/Applied; tally=T:1;', Result());
    end;

    [Test]
    [HandlerFunctions('NbHandler')]
    procedure NewLine_LandingModifiesAnotherTableRowThenCommits()
    begin
        Run(11);
        Check('name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 rows=A/Resolved//V/Value V/Applied; tally=T:1;', Result());
    end;

    [Test]
    [HandlerFunctions('NbHandler')]
    procedure NewLine_LandingModifiesAnotherTableRowABoundSubscriberSees()
    var
        Subscriber: Codeunit "LT NZ1 Nb Subscriber";
    begin
        BindSubscription(Subscriber);
        Run(12);
        UnbindSubscription(Subscriber);
        Check('name=A/Resolved///Noted part=Resolved//A value=A/Resolved//V/Value V/Applied/Noted part=Resolved//A usage=2 rows=A/Resolved//V/Value V/Applied; tally=T:1; seen=1', Result() + ' seen=' + Format(Subscriber.Seen()));
    end;

    [ModalPageHandler]
    procedure NbHandler(var Lines: TestPage "LT NZ1 Nb Lines")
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

    local procedure Run(M: Integer)
    var
        Line: Record "LT NZ1 Line";
        Detail: Record "LT NZ1 Detail";
        Stamp: Record "LT NZ1 Stamp";
        Tally: Record "LT NZ1 Tally";
        Mode: Codeunit "LT NZ1 Mode";
        Opener: Codeunit "LT NZ1 Nb Opener";
    begin
        Line.DeleteAll();
        Detail.DeleteAll();
        Stamp.DeleteAll();
        Tally.DeleteAll();
        Tally.Code := 'T';
        Tally.Insert();
        Mode.Set(M);
        Commit();
        Shown := '';
        Opener.Open('G1');
    end;

    // What the page showed, the stored line and the other table's rows.
    local procedure Result() Text: Text
    var
        Line: Record "LT NZ1 Line";
        Tally: Record "LT NZ1 Tally";
    begin
        Text := Shown + 'rows=';
        Line.SetRange("Group Code", 'G1');
        if Line.FindSet() then
            repeat
                Text += Line.Name + '/' + Line.Note + '/' + Line.Mark + '/' + Line.Value + '/' + Line.Shown + '/' + Line.Status + ';';
            until Line.Next() = 0;
        Text += ' tally=';
        if Tally.FindSet() then
            repeat
                Text += Tally.Code + ':' + Format(Tally.Hits) + ';';
            until Tally.Next() = 0;
    end;

    local procedure Details() Text: Text
    var
        Detail: Record "LT NZ1 Detail";
    begin
        if Detail.FindSet() then
            repeat
                Text += Detail.Text + ';';
            until Detail.Next() = 0;
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, found <%2>.', Expected, Actual);
    end;
}

// Counts the modifies of the other table's rows while a test binds it.
codeunit 83635 "LT NZ1 Nb Subscriber"
{
    EventSubscriberInstance = Manual;

    var
        Count: Integer;

    [EventSubscriber(ObjectType::Table, Database::"LT NZ1 Tally", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnAfterModifyTally(var Rec: Record "LT NZ1 Tally")
    begin
        Count += 1;
    end;

    procedure Seen(): Integer
    begin
        exit(Count);
    end;
}
