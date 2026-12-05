table 73680 "LT FU Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Batch Name"; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; "No."; Code[20]) { }
        field(4; Description; Text[30]) { }
    }
    keys
    {
        key(PK; "Batch Name", "Line No.") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Log.Add('L.OnInsert:' + "Batch Name" + '/' + Format("Line No."));
    end;

    trigger OnModify()
    begin
        Log.Add('L.OnModify:' + "Batch Name" + '/' + Format("Line No.") + '/' + Description);
    end;

    var
        Log: Codeunit "LT FU Log";
}

page 73682 "LT FU Worksheet"
{
    PageType = Worksheet;
    SourceTable = "LT FU Line";
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(CurrentBatch; CurrentBatch)
                {
                    ApplicationArea = All;
                    Caption = 'Batch';

                    // The batch switch of Y50UpdateFromNewLine.al with the steps the test picks: an optional first CurrPage.SaveRecord(),
                    // the batch filter in filter group 2 and Find('-'), an optional change of Rec.Description in code, then the second step.
                    trigger OnValidate()
                    begin
                        Log.Add('V:start ' + Format(Rec."Line No."));
                        if Log.FirstSave() then
                            CurrPage.SaveRecord();
                        SetBatch();
                        if Log.Touch() then
                            Rec.Description := 'code';
                        case Log.Second() of
                            1:
                                CurrPage.SaveRecord();
                            2:
                                CurrPage.Update(true);
                            3:
                                CurrPage.Update(false);
                        end;
                        Log.Add('V:done ' + Format(Rec."Line No."));
                    end;
                }
                field(Boom; Boom)
                {
                    ApplicationArea = All;
                    Caption = 'Boom';

                    // The earlier step: always ends with an error, after the step the test picks.
                    trigger OnValidate()
                    begin
                        Log.Add('B:start ' + Format(Rec."Line No."));
                        case Log.BoomMode() of
                            1:
                                CurrPage.Update(true);
                            2:
                                CurrPage.Update(false);
                            3:
                                CurrPage.SaveRecord();
                        end;
                        Log.Add('B:error');
                        Error('LT FU boom');
                    end;
                }
            }
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.")
                {
                    ApplicationArea = All;
                }
                field("No."; Rec."No.")
                {
                    ApplicationArea = All;
                }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrentBatch := 'B3';
        SetBatch();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."Batch Name" + '/' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec."Batch Name" + '/' + Format(Rec."Line No."));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N:' + Rec."Batch Name" + '/' + Format(Rec."Line No.") + ' below=' + Format(BelowxRec));
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M:' + Rec."Batch Name" + '/' + Format(Rec."Line No.") + '/' + Rec.Description + ' x=' + xRec."Batch Name" + '/' + Format(xRec."Line No."));
        exit(true);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('I:' + Rec."Batch Name" + '/' + Format(Rec."Line No."));
        exit(true);
    end;

    local procedure SetBatch()
    begin
        Rec.FilterGroup := 2;
        Rec.SetRange("Batch Name", CurrentBatch);
        Rec.FilterGroup := 0;
        if Rec.Find('-') then;
    end;

    var
        Log: Codeunit "LT FU Log";
        CurrentBatch: Code[10];
        Boom: Integer;
}

page 73683 "LT FU List"
{
    PageType = List;
    SourceTable = "LT FU Line";
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(CurrentBatch; CurrentBatch)
                {
                    ApplicationArea = All;
                    Caption = 'Batch';

                    // The batch switch of Y50UpdateFromNewLine.al with the steps the test picks: an optional first CurrPage.SaveRecord(),
                    // the batch filter in filter group 2 and Find('-'), an optional change of Rec.Description in code, then the second step.
                    trigger OnValidate()
                    begin
                        Log.Add('V:start ' + Format(Rec."Line No."));
                        if Log.FirstSave() then
                            CurrPage.SaveRecord();
                        SetBatch();
                        if Log.Touch() then
                            Rec.Description := 'code';
                        case Log.Second() of
                            1:
                                CurrPage.SaveRecord();
                            2:
                                CurrPage.Update(true);
                            3:
                                CurrPage.Update(false);
                        end;
                        Log.Add('V:done ' + Format(Rec."Line No."));
                    end;
                }
                field(Boom; Boom)
                {
                    ApplicationArea = All;
                    Caption = 'Boom';

                    // The earlier step: always ends with an error, after the step the test picks.
                    trigger OnValidate()
                    begin
                        Log.Add('B:start ' + Format(Rec."Line No."));
                        case Log.BoomMode() of
                            1:
                                CurrPage.Update(true);
                            2:
                                CurrPage.Update(false);
                            3:
                                CurrPage.SaveRecord();
                        end;
                        Log.Add('B:error');
                        Error('LT FU boom');
                    end;
                }
            }
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.")
                {
                    ApplicationArea = All;
                }
                field("No."; Rec."No.")
                {
                    ApplicationArea = All;
                }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrentBatch := 'B3';
        SetBatch();
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec."Batch Name" + '/' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec."Batch Name" + '/' + Format(Rec."Line No."));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N:' + Rec."Batch Name" + '/' + Format(Rec."Line No.") + ' below=' + Format(BelowxRec));
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('M:' + Rec."Batch Name" + '/' + Format(Rec."Line No.") + '/' + Rec.Description + ' x=' + xRec."Batch Name" + '/' + Format(xRec."Line No."));
        exit(true);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('I:' + Rec."Batch Name" + '/' + Format(Rec."Line No."));
        exit(true);
    end;

    local procedure SetBatch()
    begin
        Rec.FilterGroup := 2;
        Rec.SetRange("Batch Name", CurrentBatch);
        Rec.FilterGroup := 0;
        if Rec.Find('-') then;
    end;

    var
        Log: Codeunit "LT FU Log";
        CurrentBatch: Code[10];
        Boom: Integer;
}

// The log and the steps of the LT FU pages. Used by test codeunit 73684 only.
codeunit 73681 "LT FU Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        DoFirstSave: Boolean;
        SecondStep: Integer;
        DoTouch: Boolean;
        Boom: Integer;

    procedure Add(Entry: Text)
    begin
        if Entries <> '' then
            Entries += ';';
        Entries += Entry;
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;

    // NewSecond 0: none, 1: CurrPage.SaveRecord(), 2: CurrPage.Update(true), 3: CurrPage.Update(false).
    // NewBoom 0: error only, 1: CurrPage.Update(true) then error, 2: CurrPage.Update(false) then error, 3: CurrPage.SaveRecord() then error.
    procedure SetSteps(NewFirstSave: Boolean; NewSecond: Integer; NewTouch: Boolean; NewBoom: Integer)
    begin
        DoFirstSave := NewFirstSave;
        SecondStep := NewSecond;
        DoTouch := NewTouch;
        Boom := NewBoom;
    end;

    procedure FirstSave(): Boolean
    begin
        exit(DoFirstSave);
    end;

    procedure Second(): Integer
    begin
        exit(SecondStep);
    end;

    procedure Touch(): Boolean
    begin
        exit(DoTouch);
    end;

    procedure BoomMode(): Integer
    begin
        exit(Boom);
    end;
}

