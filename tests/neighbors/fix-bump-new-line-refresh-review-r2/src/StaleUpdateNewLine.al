// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/page/page-saverecord-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160); own objects table 73680, pages 73682 - 73683, codeunits 73681, 73684
// Probe: al-runner issue 8523. The batch switch from the new-row line of an empty batch (Y50UpdateFromNewLine.al pins it with a final
//   CurrPage.Update(false) or Update(true)), with the other second steps (CurrPage.SaveRecord(), none) and with or without the first
//   CurrPage.SaveRecord(), each after an earlier step on the same open page: a control whose OnValidate errors, alone or after
//   CurrPage.Update(true), Update(false) or SaveRecord(). Does the page modify the row Find('-') moved Rec onto (OnModifyRecord, the
//   table's OnModify), and what is stored. Rows: B1 10000 A; B2 10000 B, 20000 D; B3 none (the page opens on B3).
//   Log: V:start/V:done <Line No.> around the batch OnValidate, B:start/B:error around the failing one, R: OnAfterGetRecord,
//   C: OnAfterGetCurrRecord, N: OnNewRecord, M: OnModifyRecord (Rec and xRec), I: OnInsertRecord, L.*: table triggers.
// Facts (measured on BC 28.5; 27.5 and 29.0 see the pull request):
//   - A CurrPage.SaveRecord() or CurrPage.Update(true) after Find('-') moved Rec from the new-row line onto stored row B2/10000 modifies
//     that row inside the OnValidate: OnModifyRecord (xRec still the new line B3/0) and the table's OnModify run, with or without the
//     first SaveRecord, with or without an earlier step, on Worksheet and List. A Description that code set is stored. Update(false)
//     and no second step modify nothing.
//   - Which earlier step failed does not matter: an OnValidate that only errors gives the same result as one that called
//     Update(true), Update(false) or SaveRecord() before its error (none of those ran: no reads, no save).
//   - After any failed earlier step the TestPage shows blank controls, and a batch OnValidate that ends without CurrPage.Update
//     (SaveRecord or nothing as the second step) reads no rows: the page stays blank and Next returns false. With Update(true) or
//     Update(false) it reads the view as without the earlier step.
//   - Without the first SaveRecord and without an earlier step, Update(false) or no second step lands on the new-row line of B2.
// BC versions: 27, 28, 29
// Later cells (al-runner PR 10282 review; codeunit 73684 from Method_Ws_AssertEqualsZero on; same on 27.5, 28.5 and 29.0):
//   - After the failed Boom (error only) on the untouched new-row line of the empty batch B3, on Worksheet and List alike:
//     every control reads blank and AsInteger/AsDecimal of "Line No." give 0; AssertEquals(0) fails (Actual = ''), AssertEquals('') passes;
//     SetValue on the field-bound "No." raises TestRowNotFound; ValidationErrorCount is 1 and GetValidationError(1) the message;
//     a second failed Boom runs its OnValidate again and stays blank; First, Last, Previous, GoToRecord and GoToKey (stored row or
//     new line) return false; Filter.SetFilter runs OnNewRecord and OnAfterGetCurrRecord with a blank batch and stays blank; Expand
//     does nothing; New raises DB:ClientInsertDenied; Caption and Editable are unchanged; "No." reads Editable false (true without the
//     failed Boom). No method reads rows, Next stays false, nothing is stored. The _NoBoom tests are the controls without the failure.
//   - The same blank state after an earlier successful CurrentBatch write, First or Next before the Boom, OpenView, and (List) OpenNew;
//     a Worksheet does not support OpenNew (NotSupportedPageViewMode).
//   - Not blank when rows are in the view: on stored row B2/10000 the failed Boom keeps the row and Next moves on; on the new-row line
//     below the rows of B2 it reads the page onto B2/20000 (R, C) and Next returns false.
//   - List with Boom modes 0, 2 and 3: the same as the Worksheet cells above (blank after any failed step; SaveRecord or no second step
//     stays blank with Next false; Update(true) or Update(false) reads B2 again).
//   StaleUpdateNewLineFacts.al has the cells that need other objects (field-bound errors, other page code, part, temporary table).
// Round-2 cells (al-runner PR 10282 review; Entry_*, Reopen_*, RowsBack_*, As_*; same on 27.5, 28.5 and 29.0):
//   - Entry error: Boom.SetValue('abc') (Integer control) or a 14-character CurrentBatch.SetValue (Code[10]) blanks the page like a
//     failed OnValidate ("Line No." reads ''). A following Update(true) or Update(false) then reads B2 as after the failed OnValidate;
//     no second step or SaveRecord stays blank. The overlong CurrentBatch followed by Update lands on the new-row line of B2.
//   - Close and OpenEdit on the same variable clears the blank state (Line No. 0, "No." Editable true, New works), on Worksheet and List.
//   - Rows come back and then an empty view again: the page is blank again, "No." Editable false, New raises ClientInsertDenied.
//   - As* readers: after the failed Boom AsBoolean returns false, AsDate 0D and AsTime 0T on "No." and "Line No."; without the failed
//     Boom the readers raise conversion errors (Argument). AsDateTime is not measured: it throws a CLR exception that neither a
//     TryFunction nor asserterror catches, so a runtime must refuse it.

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

codeunit 73684 "LT FU NewLine Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "LT FU Log";

    local procedure Seed(FirstSave: Boolean; Second: Integer; Touch: Boolean; BoomMode: Integer)
    var
        Line: Record "LT FU Line";
    begin
        Line.DeleteAll();
        AddLine('B1', 10000, 'A');
        AddLine('B2', 10000, 'B');
        AddLine('B2', 20000, 'D');
        Log.SetSteps(FirstSave, Second, Touch, BoomMode);
        Log.Take();
    end;

    local procedure AddLine(Batch: Code[10]; LineNo: Integer; No: Code[20])
    var
        Line: Record "LT FU Line";
    begin
        Line."Batch Name" := Batch;
        Line."Line No." := LineNo;
        Line."No." := No;
        Line.Description := 'd' + No;
        Line.Insert();
    end;

    local procedure StoredLines(): Text
    var
        Line: Record "LT FU Line";
        Result: Text;
    begin
        if Line.FindSet() then
            repeat
                Result += Line."Batch Name" + '/' + Format(Line."Line No.") + '/' + Line."No." + '/' + Line.Description + ';';
            until Line.Next() = 0;
        exit(Result);
    end;

    [TryFunction]
    local procedure TryBoomWs(var P: TestPage "LT FU Worksheet")
    begin
        P.Boom.SetValue(1);
    end;

    [TryFunction]
    local procedure TrySetBatchWs(var P: TestPage "LT FU Worksheet"; Batch: Text)
    begin
        P.CurrentBatch.SetValue(Batch);
    end;

    // Opens the page on the new-row line of the empty batch B3, runs the earlier step if asked, then switches to batch B2.
    local procedure RunWs(FirstSave: Boolean; Second: Integer; Touch: Boolean; WithBoom: Boolean; BoomMode: Integer)
    var
        P: TestPage "LT FU Worksheet";
        Ok: Boolean;
    begin
        Seed(FirstSave, Second, Touch, BoomMode);
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        if WithBoom then begin
            Ok := TryBoomWs(P);
            Observer.Observe('boom', Format(Ok));
            if not Ok then
                Observer.ObserveError('boom error');
            Observer.Observe('boom log', Log.Take());
            Observer.Observe('after boom', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
            Observer.Observe('stored after boom', StoredLines());
        end;
        Ok := TrySetBatchWs(P, 'B2');
        Observer.Observe('validate', Format(Ok));
        if not Ok then
            Observer.ObserveError('validate error');
        Observer.Observe('validate log', Log.Take());
        Observer.Observe('current', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value() + ':' + Log.Take());
        Observer.Observe('stored after validate', StoredLines());
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('close log', Log.Take());
        Observer.Observe('stored', StoredLines());
    end;

    [TryFunction]
    local procedure TryBoomList(var P: TestPage "LT FU List")
    begin
        P.Boom.SetValue(1);
    end;

    [TryFunction]
    local procedure TrySetBatchList(var P: TestPage "LT FU List"; Batch: Text)
    begin
        P.CurrentBatch.SetValue(Batch);
    end;

    // Opens the page on the new-row line of the empty batch B3, runs the earlier step if asked, then switches to batch B2.
    local procedure RunList(FirstSave: Boolean; Second: Integer; Touch: Boolean; WithBoom: Boolean; BoomMode: Integer)
    var
        P: TestPage "LT FU List";
        Ok: Boolean;
    begin
        Seed(FirstSave, Second, Touch, BoomMode);
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        if WithBoom then begin
            Ok := TryBoomList(P);
            Observer.Observe('boom', Format(Ok));
            if not Ok then
                Observer.ObserveError('boom error');
            Observer.Observe('boom log', Log.Take());
            Observer.Observe('after boom', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
            Observer.Observe('stored after boom', StoredLines());
        end;
        Ok := TrySetBatchList(P, 'B2');
        Observer.Observe('validate', Format(Ok));
        if not Ok then
            Observer.ObserveError('validate error');
        Observer.Observe('validate log', Log.Take());
        Observer.Observe('current', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value() + ':' + Log.Take());
        Observer.Observe('stored after validate', StoredLines());
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('close log', Log.Take());
        Observer.Observe('stored', StoredLines());
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then CurrPage.SaveRecord(); earlier step: none.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure Ws_Save_SaveRecord_NoEarlierStep()
    begin
        RunWs(true, 1, false, false, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then CurrPage.SaveRecord(); earlier step: an OnValidate that only errors.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure Ws_Save_SaveRecord_AfterErrorOnly()
    begin
        RunWs(true, 1, false, true, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then CurrPage.SaveRecord(); earlier step: CurrPage.Update(true) then an error.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure Ws_Save_SaveRecord_AfterFailedUpdateTrue()
    begin
        RunWs(true, 1, false, true, 1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then CurrPage.SaveRecord(); earlier step: CurrPage.Update(false) then an error.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure Ws_Save_SaveRecord_AfterFailedUpdateFalse()
    begin
        RunWs(true, 1, false, true, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then CurrPage.SaveRecord(); earlier step: CurrPage.SaveRecord() then an error.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure Ws_Save_SaveRecord_AfterFailedSaveRecord()
    begin
        RunWs(true, 1, false, true, 3);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(true); earlier step: none.
    [Test]
    procedure Ws_Save_UpdateTrue_NoEarlierStep()
    begin
        RunWs(true, 2, false, false, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(true); earlier step: an OnValidate that only errors.
    [Test]
    procedure Ws_Save_UpdateTrue_AfterErrorOnly()
    begin
        RunWs(true, 2, false, true, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(true); earlier step: CurrPage.Update(true) then an error.
    [Test]
    procedure Ws_Save_UpdateTrue_AfterFailedUpdateTrue()
    begin
        RunWs(true, 2, false, true, 1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(true); earlier step: CurrPage.Update(false) then an error.
    [Test]
    procedure Ws_Save_UpdateTrue_AfterFailedUpdateFalse()
    begin
        RunWs(true, 2, false, true, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(true); earlier step: CurrPage.SaveRecord() then an error.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure Ws_Save_UpdateTrue_AfterFailedSaveRecord()
    begin
        RunWs(true, 2, false, true, 3);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(false); earlier step: none.
    [Test]
    procedure Ws_Save_UpdateFalse_NoEarlierStep()
    begin
        RunWs(true, 3, false, false, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(false); earlier step: an OnValidate that only errors.
    [Test]
    procedure Ws_Save_UpdateFalse_AfterErrorOnly()
    begin
        RunWs(true, 3, false, true, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(false); earlier step: CurrPage.Update(true) then an error.
    [Test]
    procedure Ws_Save_UpdateFalse_AfterFailedUpdateTrue()
    begin
        RunWs(true, 3, false, true, 1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(false); earlier step: CurrPage.Update(false) then an error.
    [Test]
    procedure Ws_Save_UpdateFalse_AfterFailedUpdateFalse()
    begin
        RunWs(true, 3, false, true, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(false); earlier step: CurrPage.SaveRecord() then an error.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure Ws_Save_UpdateFalse_AfterFailedSaveRecord()
    begin
        RunWs(true, 3, false, true, 3);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then no second step; earlier step: none.
    [Test]
    procedure Ws_Save_NoSecond_NoEarlierStep()
    begin
        RunWs(true, 0, false, false, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then no second step; earlier step: an OnValidate that only errors.
    [Test]
    procedure Ws_Save_NoSecond_AfterErrorOnly()
    begin
        RunWs(true, 0, false, true, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then no second step; earlier step: CurrPage.Update(true) then an error.
    [Test]
    procedure Ws_Save_NoSecond_AfterFailedUpdateTrue()
    begin
        RunWs(true, 0, false, true, 1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then no second step; earlier step: CurrPage.Update(false) then an error.
    [Test]
    procedure Ws_Save_NoSecond_AfterFailedUpdateFalse()
    begin
        RunWs(true, 0, false, true, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, then no second step; earlier step: CurrPage.SaveRecord() then an error.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure Ws_Save_NoSecond_AfterFailedSaveRecord()
    begin
        RunWs(true, 0, false, true, 3);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: SetBatch, then CurrPage.SaveRecord(); earlier step: none.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure Ws_NoSave_SaveRecord_NoEarlierStep()
    begin
        RunWs(false, 1, false, false, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: SetBatch, then CurrPage.SaveRecord(); earlier step: an OnValidate that only errors.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure Ws_NoSave_SaveRecord_AfterErrorOnly()
    begin
        RunWs(false, 1, false, true, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: SetBatch, then CurrPage.SaveRecord(); earlier step: CurrPage.Update(true) then an error.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure Ws_NoSave_SaveRecord_AfterFailedUpdateTrue()
    begin
        RunWs(false, 1, false, true, 1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: SetBatch, then CurrPage.SaveRecord(); earlier step: CurrPage.Update(false) then an error.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure Ws_NoSave_SaveRecord_AfterFailedUpdateFalse()
    begin
        RunWs(false, 1, false, true, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: SetBatch, then CurrPage.Update(true); earlier step: none.
    [Test]
    procedure Ws_NoSave_UpdateTrue_NoEarlierStep()
    begin
        RunWs(false, 2, false, false, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: SetBatch, then CurrPage.Update(true); earlier step: an OnValidate that only errors.
    [Test]
    procedure Ws_NoSave_UpdateTrue_AfterErrorOnly()
    begin
        RunWs(false, 2, false, true, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: SetBatch, then CurrPage.Update(true); earlier step: CurrPage.Update(true) then an error.
    [Test]
    procedure Ws_NoSave_UpdateTrue_AfterFailedUpdateTrue()
    begin
        RunWs(false, 2, false, true, 1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: SetBatch, then CurrPage.Update(true); earlier step: CurrPage.Update(false) then an error.
    [Test]
    procedure Ws_NoSave_UpdateTrue_AfterFailedUpdateFalse()
    begin
        RunWs(false, 2, false, true, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: SetBatch, then CurrPage.Update(false); earlier step: none.
    [Test]
    procedure Ws_NoSave_UpdateFalse_NoEarlierStep()
    begin
        RunWs(false, 3, false, false, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000;N:B2/0 below=Yes;C:B2/0');
        Observer.Expect('current', '0//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: SetBatch, then CurrPage.Update(false); earlier step: an OnValidate that only errors.
    [Test]
    procedure Ws_NoSave_UpdateFalse_AfterErrorOnly()
    begin
        RunWs(false, 3, false, true, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: SetBatch, then CurrPage.Update(false); earlier step: CurrPage.Update(true) then an error.
    [Test]
    procedure Ws_NoSave_UpdateFalse_AfterFailedUpdateTrue()
    begin
        RunWs(false, 3, false, true, 1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: SetBatch, then CurrPage.Update(false); earlier step: CurrPage.Update(false) then an error.
    [Test]
    procedure Ws_NoSave_UpdateFalse_AfterFailedUpdateFalse()
    begin
        RunWs(false, 3, false, true, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: SetBatch, then no second step; earlier step: none.
    [Test]
    procedure Ws_NoSave_NoSecond_NoEarlierStep()
    begin
        RunWs(false, 0, false, false, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000;N:B2/0 below=Yes;C:B2/0');
        Observer.Expect('current', '0//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: SetBatch, then no second step; earlier step: an OnValidate that only errors.
    [Test]
    procedure Ws_NoSave_NoSecond_AfterErrorOnly()
    begin
        RunWs(false, 0, false, true, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: SetBatch, then no second step; earlier step: CurrPage.Update(true) then an error.
    [Test]
    procedure Ws_NoSave_NoSecond_AfterFailedUpdateTrue()
    begin
        RunWs(false, 0, false, true, 1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: SetBatch, then no second step; earlier step: CurrPage.Update(false) then an error.
    [Test]
    procedure Ws_NoSave_NoSecond_AfterFailedUpdateFalse()
    begin
        RunWs(false, 0, false, true, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List page: first CurrPage.SaveRecord(), SetBatch, then CurrPage.SaveRecord(); earlier step: none.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure List_Save_SaveRecord_NoEarlierStep()
    begin
        RunList(true, 1, false, false, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List page: first CurrPage.SaveRecord(), SetBatch, then CurrPage.SaveRecord(); earlier step: CurrPage.Update(true) then an error.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure List_Save_SaveRecord_AfterFailedUpdateTrue()
    begin
        RunList(true, 1, false, true, 1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List page: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(true); earlier step: none.
    [Test]
    procedure List_Save_UpdateTrue_NoEarlierStep()
    begin
        RunList(true, 2, false, false, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List page: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(true); earlier step: CurrPage.Update(true) then an error.
    [Test]
    procedure List_Save_UpdateTrue_AfterFailedUpdateTrue()
    begin
        RunList(true, 2, false, true, 1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, Rec.Description := 'code', then CurrPage.SaveRecord(); earlier step: none.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure Ws_Save_SaveRecord_CodeChange_NoEarlierStep()
    begin
        RunWs(true, 1, true, false, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/code x=B3/0;L.OnModify:B2/10000/code;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/code:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/code;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/code;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, Rec.Description := 'code', then CurrPage.SaveRecord(); earlier step: CurrPage.Update(true) then an error.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure Ws_Save_SaveRecord_CodeChange_AfterFailedUpdateTrue()
    begin
        RunWs(true, 1, true, true, 1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/code x=B3/0;L.OnModify:B2/10000/code;V:done 10000;R:B2/10000;C:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/code:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/code;B2/20000/D/dD;');
        Observer.Expect('next', 'No/10000/B:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/code;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, Rec.Description := 'code', then CurrPage.Update(true); earlier step: none.
    [Test]
    procedure Ws_Save_UpdateTrue_CodeChange_NoEarlierStep()
    begin
        RunWs(true, 2, true, false, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/code x=B3/0;L.OnModify:B2/10000/code;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/code:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/code;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/code;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, Rec.Description := 'code', then CurrPage.Update(true); earlier step: CurrPage.Update(true) then an error.
    [Test]
    procedure Ws_Save_UpdateTrue_CodeChange_AfterFailedUpdateTrue()
    begin
        RunWs(true, 2, true, true, 1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/code x=B3/0;L.OnModify:B2/10000/code;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/code:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/code;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/code;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, Rec.Description := 'code', then no second step; earlier step: none.
    [Test]
    procedure Ws_Save_NoSecond_CodeChange_NoEarlierStep()
    begin
        RunWs(true, 0, true, false, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: first CurrPage.SaveRecord(), SetBatch, Rec.Description := 'code', then no second step; earlier step: CurrPage.Update(true) then an error.
    [Test]
    procedure Ws_Save_NoSecond_CodeChange_AfterFailedUpdateTrue()
    begin
        RunWs(true, 0, true, true, 1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Runs one TestPage method on the page the test left after the failed Boom (Method: see the Method_Ws_* tests).
    [TryFunction]
    local procedure TryStepWs(var P: TestPage "LT FU Worksheet"; Method: Integer; var Result: Text)
    var
        Line: Record "LT FU Line";
    begin
        Result := '';
        case Method of
            1:
                begin
                    P."Line No.".AssertEquals(0);
                end;
            2:
                begin
                    P."No.".AssertEquals('');
                end;
            3:
                begin
                    P."No.".SetValue('X');
                end;
            4:
                begin
                    Result := Format(P.ValidationErrorCount());
                end;
            5:
                begin
                    Result := P.GetValidationError(1);
                end;
            6:
                begin
                    P.Boom.SetValue(1);
                end;
            7:
                begin
                    Result := Format(P."Line No.".AsInteger());
                end;
            8:
                begin
                    Result := Format(P."Line No.".AsDecimal());
                end;
            9:
                begin
                    Result := Format(P.First());
                end;
            10:
                begin
                    Result := Format(P.Last());
                end;
            11:
                begin
                    Result := Format(P.Previous());
                end;
            12:
                begin
                    Line.Get('B2', 10000);
                    Result := Format(P.GoToRecord(Line));
                end;
            13:
                begin
                    Result := Format(P.GoToKey('B2', 10000));
                end;
            14:
                begin
                    Result := Format(P.GoToKey('B3', 0));
                end;
            15:
                begin
                    P.Filter.SetFilter("Batch Name", 'B2');
                end;
            16:
                begin
                    P.Expand(true);
                end;
            17:
                begin
                    P.New();
                end;
            18:
                begin
                    Result := P.Caption();
                end;
            19:
                begin
                    Result := Format(P.Editable());
                end;
            20:
                begin
                    Result := Format(P."No.".Editable()) + '/' + Format(P."No.".Visible()) + '/' + Format(P."No.".Enabled());
                end;
        end;
    end;

    // Opens the page on the new-row line of the empty batch B3, lets the Boom OnValidate fail (error only) if asked, then runs one TestPage method.
    local procedure MethodWs(Method: Integer; WithBoom: Boolean)
    var
        P: TestPage "LT FU Worksheet";
        Ok: Boolean;
        Result: Text;
    begin
        Seed(false, 0, false, 0);
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        if WithBoom then begin
            Ok := TryBoomWs(P);
            Observer.Observe('boom', Format(Ok));
            if not Ok then
                Observer.ObserveError('boom error');
            Observer.Observe('boom log', Log.Take());
            Observer.Observe('after boom', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        end;
        Ok := TryStepWs(P, Method, Result);
        Observer.Observe('step', Format(Ok));
        if Ok then
            Observer.Observe('result', Result)
        else
            Observer.ObserveError('step error');
        Observer.Observe('step log', Log.Take());
        Observer.Observe('after step', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value() + ':' + Log.Take());
        Observer.Observe('stored after step', StoredLines());
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('close log', Log.Take());
        Observer.Observe('stored', StoredLines());
    end;

    [TryFunction]
    local procedure TryOpenNewWs(var P: TestPage "LT FU Worksheet")
    begin
        P.OpenNew();
    end;

    // Changes one fact of the base shape (Fact: see the Fact_Ws_* tests), then lets the Boom OnValidate fail (error only).
    local procedure FactWs(Fact: Integer)
    var
        P: TestPage "LT FU Worksheet";
        Ok: Boolean;
    begin
        Seed(false, 0, false, 0);
        case Fact of
            6:
                Log.SetSteps(false, 3, false, 0);
            7:
                Log.SetSteps(false, 3, false, 0);
            8:
                Log.SetSteps(false, 3, false, 0);
        end;
        case Fact of
            4:
                P.OpenView();
            5:
                if not TryOpenNewWs(P) then begin
                    Observer.ObserveError('open new error');
                    exit;
                end;
            else
                P.OpenEdit();
        end;
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        case Fact of
            1:
                begin
                    Ok := TrySetBatchWs(P, 'B3');
                    Observer.Observe('pre', Format(Ok));
                end;
            2:
                begin
                    Observer.Observe('pre', Format(P.First()));
                end;
            3:
                begin
                    Observer.Observe('pre', Format(P.Next()));
                end;
            6:
                begin
                    Ok := TrySetBatchWs(P, 'B2');
                    Observer.Observe('pre', Format(Ok));
                end;
            7:
                begin
                    Ok := TrySetBatchWs(P, 'B2');
                    P.New();
                    Observer.Observe('pre', Format(Ok));
                end;
            8:
                begin
                    Ok := TrySetBatchWs(P, 'B2');
                    Observer.Observe('pre', Format(Ok) + '/' + Format(P.First()));
                end;
        end;
        Observer.Observe('pre log', Log.Take());
        Observer.Observe('before boom', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Ok := TryBoomWs(P);
        Observer.Observe('boom', Format(Ok));
        if not Ok then
            Observer.ObserveError('boom error');
        Observer.Observe('boom log', Log.Take());
        Observer.Observe('after boom', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value() + ':' + Log.Take());
        Observer.Observe('stored after boom', StoredLines());
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('close log', Log.Take());
        Observer.Observe('stored', StoredLines());
    end;

    // Runs one TestPage method on the page the test left after the failed Boom (Method: see the Method_List_* tests).
    [TryFunction]
    local procedure TryStepList(var P: TestPage "LT FU List"; Method: Integer; var Result: Text)
    var
        Line: Record "LT FU Line";
    begin
        Result := '';
        case Method of
            1:
                begin
                    P."Line No.".AssertEquals(0);
                end;
            2:
                begin
                    P."No.".AssertEquals('');
                end;
            3:
                begin
                    P."No.".SetValue('X');
                end;
            4:
                begin
                    Result := Format(P.ValidationErrorCount());
                end;
            5:
                begin
                    Result := P.GetValidationError(1);
                end;
            6:
                begin
                    P.Boom.SetValue(1);
                end;
            7:
                begin
                    Result := Format(P."Line No.".AsInteger());
                end;
            8:
                begin
                    Result := Format(P."Line No.".AsDecimal());
                end;
            9:
                begin
                    Result := Format(P.First());
                end;
            10:
                begin
                    Result := Format(P.Last());
                end;
            11:
                begin
                    Result := Format(P.Previous());
                end;
            12:
                begin
                    Line.Get('B2', 10000);
                    Result := Format(P.GoToRecord(Line));
                end;
            13:
                begin
                    Result := Format(P.GoToKey('B2', 10000));
                end;
            14:
                begin
                    Result := Format(P.GoToKey('B3', 0));
                end;
            15:
                begin
                    P.Filter.SetFilter("Batch Name", 'B2');
                end;
            16:
                begin
                    P.Expand(true);
                end;
            17:
                begin
                    P.New();
                end;
            18:
                begin
                    Result := P.Caption();
                end;
            19:
                begin
                    Result := Format(P.Editable());
                end;
            20:
                begin
                    Result := Format(P."No.".Editable()) + '/' + Format(P."No.".Visible()) + '/' + Format(P."No.".Enabled());
                end;
        end;
    end;

    // Opens the page on the new-row line of the empty batch B3, lets the Boom OnValidate fail (error only) if asked, then runs one TestPage method.
    local procedure MethodList(Method: Integer; WithBoom: Boolean)
    var
        P: TestPage "LT FU List";
        Ok: Boolean;
        Result: Text;
    begin
        Seed(false, 0, false, 0);
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        if WithBoom then begin
            Ok := TryBoomList(P);
            Observer.Observe('boom', Format(Ok));
            if not Ok then
                Observer.ObserveError('boom error');
            Observer.Observe('boom log', Log.Take());
            Observer.Observe('after boom', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        end;
        Ok := TryStepList(P, Method, Result);
        Observer.Observe('step', Format(Ok));
        if Ok then
            Observer.Observe('result', Result)
        else
            Observer.ObserveError('step error');
        Observer.Observe('step log', Log.Take());
        Observer.Observe('after step', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value() + ':' + Log.Take());
        Observer.Observe('stored after step', StoredLines());
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('close log', Log.Take());
        Observer.Observe('stored', StoredLines());
    end;

    [TryFunction]
    local procedure TryOpenNewList(var P: TestPage "LT FU List")
    begin
        P.OpenNew();
    end;

    // Changes one fact of the base shape (Fact: see the Fact_List_* tests), then lets the Boom OnValidate fail (error only).
    local procedure FactList(Fact: Integer)
    var
        P: TestPage "LT FU List";
        Ok: Boolean;
    begin
        Seed(false, 0, false, 0);
        case Fact of
            6:
                Log.SetSteps(false, 3, false, 0);
            7:
                Log.SetSteps(false, 3, false, 0);
            8:
                Log.SetSteps(false, 3, false, 0);
        end;
        case Fact of
            4:
                P.OpenView();
            5:
                if not TryOpenNewList(P) then begin
                    Observer.ObserveError('open new error');
                    exit;
                end;
            else
                P.OpenEdit();
        end;
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        case Fact of
            1:
                begin
                    Ok := TrySetBatchList(P, 'B3');
                    Observer.Observe('pre', Format(Ok));
                end;
            2:
                begin
                    Observer.Observe('pre', Format(P.First()));
                end;
            3:
                begin
                    Observer.Observe('pre', Format(P.Next()));
                end;
            6:
                begin
                    Ok := TrySetBatchList(P, 'B2');
                    Observer.Observe('pre', Format(Ok));
                end;
            7:
                begin
                    Ok := TrySetBatchList(P, 'B2');
                    P.New();
                    Observer.Observe('pre', Format(Ok));
                end;
            8:
                begin
                    Ok := TrySetBatchList(P, 'B2');
                    Observer.Observe('pre', Format(Ok) + '/' + Format(P.First()));
                end;
        end;
        Observer.Observe('pre log', Log.Take());
        Observer.Observe('before boom', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Ok := TryBoomList(P);
        Observer.Observe('boom', Format(Ok));
        if not Ok then
            Observer.ObserveError('boom error');
        Observer.Observe('boom log', Log.Take());
        Observer.Observe('after boom', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value() + ':' + Log.Take());
        Observer.Observe('stored after boom', StoredLines());
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('close log', Log.Take());
        Observer.Observe('stored', StoredLines());
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P."Line No.".AssertEquals(0).
    [Test]
    procedure Method_Ws_AssertEqualsZero()
    begin
        MethodWs(1, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'No');
        Observer.Expect('step error|text', 'AssertEquals for Field: Line No. Expected = ''0'', Actual = ''''');
        Observer.Expect('step error|code', 'TestAssertEquals');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P."No.".AssertEquals('').
    [Test]
    procedure Method_Ws_AssertEqualsBlank()
    begin
        MethodWs(2, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P.ValidationErrorCount().
    [Test]
    procedure Method_Ws_ValidationErrorCount()
    begin
        MethodWs(4, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '1');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P.GetValidationError(1).
    [Test]
    procedure Method_Ws_GetValidationError()
    begin
        MethodWs(5, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'LT FU boom');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, a second failed Boom.
    [Test]
    procedure Method_Ws_SecondBoom()
    begin
        MethodWs(6, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'No');
        Observer.Expect('step error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('step error|code', 'TestValidation');
        Observer.Expect('step log', 'B:start 0;B:error');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P."Line No.".AsInteger().
    [Test]
    procedure Method_Ws_AsInteger()
    begin
        MethodWs(7, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '0');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P."Line No.".AsDecimal().
    [Test]
    procedure Method_Ws_AsDecimal()
    begin
        MethodWs(8, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '0');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P.First().
    [Test]
    procedure Method_Ws_First()
    begin
        MethodWs(9, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'No');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P.Last().
    [Test]
    procedure Method_Ws_Last()
    begin
        MethodWs(10, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'No');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P.Previous().
    [Test]
    procedure Method_Ws_Previous()
    begin
        MethodWs(11, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'No');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P.GoToRecord on the stored row B2/10000.
    [Test]
    procedure Method_Ws_GoToRecordStored()
    begin
        MethodWs(12, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'No');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P.GoToKey('B2', 10000).
    [Test]
    procedure Method_Ws_GoToKeyStored()
    begin
        MethodWs(13, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'No');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P.GoToKey('B3', 0).
    [Test]
    procedure Method_Ws_GoToKeyNewLine()
    begin
        MethodWs(14, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'No');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P.Filter.SetFilter("Batch Name", 'B2').
    [Test]
    procedure Method_Ws_FilterSetFilter()
    begin
        MethodWs(15, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '');
        Observer.Expect('step log', 'N:/0 below=Yes;C:/0');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P.Expand(true).
    [Test]
    procedure Method_Ws_Expand()
    begin
        MethodWs(16, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P.New().
    [Test]
    procedure Method_Ws_New()
    begin
        MethodWs(17, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'No');
        Observer.Expect('step error|text', 'New method failed because Insert is not allowed. Page = LT FU Worksheet, Id = 73682.');
        Observer.Expect('step error|code', 'DB:ClientInsertDenied');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P.Caption().
    [Test]
    procedure Method_Ws_Caption()
    begin
        MethodWs(18, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'LT FU Worksheet');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P.Editable().
    [Test]
    procedure Method_Ws_Editable()
    begin
        MethodWs(19, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'Yes');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P."No.".Editable(), Visible(), Enabled().
    [Test]
    procedure Method_Ws_ControlState()
    begin
        MethodWs(20, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'No/Yes/Yes');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet, control without the failed Boom: on the new-row line of the empty batch B3, P."Line No.".AssertEquals(0).
    [Test]
    procedure Method_Ws_AssertEqualsZero_NoBoom()
    begin
        MethodWs(1, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '0//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet, control without the failed Boom: on the new-row line of the empty batch B3, P."No.".SetValue('X') on a field-bound control.
    [Test]
    procedure Method_Ws_SetValueFieldControl_NoBoom()
    begin
        MethodWs(3, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '0/X/:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/0/:I:B3/10000;L.OnInsert:B3/10000;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;B3/10000/X/;');
        Observer.Verify();
    end;

    // Worksheet, control without the failed Boom: on the new-row line of the empty batch B3, P.Previous().
    [Test]
    procedure Method_Ws_Previous_NoBoom()
    begin
        MethodWs(11, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'No');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '0//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet, control without the failed Boom: on the new-row line of the empty batch B3, P.New().
    [Test]
    procedure Method_Ws_New_NoBoom()
    begin
        MethodWs(17, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '');
        Observer.Expect('step log', 'N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('after step', '0//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet, control without the failed Boom: on the new-row line of the empty batch B3, P."No.".Editable(), Visible(), Enabled().
    [Test]
    procedure Method_Ws_ControlState_NoBoom()
    begin
        MethodWs(20, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'Yes/Yes/Yes');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '0//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P.New() outside a TryFunction.
    // The stored rows after the asserterror are not read: they differ between a standalone app and the corpus app.
    [Test]
    procedure Method_Ws_NewPlain()
    var
        P: TestPage "LT FU Worksheet";
    begin
        Seed(false, 0, false, 0);
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        if TryBoomWs(P) then;
        Observer.ObserveError('boom error');
        Observer.Observe('boom log', Log.Take());
        asserterror P.New();
        Observer.ObserveError('new error');
        Observer.Observe('after new', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('new error|text', 'New method failed because Insert is not allowed. Page = LT FU Worksheet, Id = 73682.');
        Observer.Expect('new error|code', 'DB:ClientInsertDenied');
        Observer.Expect('after new', '/:');
        Observer.Expect('next', 'No//:');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P."Line No.".AssertEquals(0).
    [Test]
    procedure Method_List_AssertEqualsZero()
    begin
        MethodList(1, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'No');
        Observer.Expect('step error|text', 'AssertEquals for Field: Line No. Expected = ''0'', Actual = ''''');
        Observer.Expect('step error|code', 'TestAssertEquals');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P."No.".AssertEquals('').
    [Test]
    procedure Method_List_AssertEqualsBlank()
    begin
        MethodList(2, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P.ValidationErrorCount().
    [Test]
    procedure Method_List_ValidationErrorCount()
    begin
        MethodList(4, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '1');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P.GetValidationError(1).
    [Test]
    procedure Method_List_GetValidationError()
    begin
        MethodList(5, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'LT FU boom');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, a second failed Boom.
    [Test]
    procedure Method_List_SecondBoom()
    begin
        MethodList(6, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'No');
        Observer.Expect('step error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('step error|code', 'TestValidation');
        Observer.Expect('step log', 'B:start 0;B:error');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P."Line No.".AsInteger().
    [Test]
    procedure Method_List_AsInteger()
    begin
        MethodList(7, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '0');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P."Line No.".AsDecimal().
    [Test]
    procedure Method_List_AsDecimal()
    begin
        MethodList(8, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '0');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P.First().
    [Test]
    procedure Method_List_First()
    begin
        MethodList(9, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'No');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P.Last().
    [Test]
    procedure Method_List_Last()
    begin
        MethodList(10, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'No');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P.Previous().
    [Test]
    procedure Method_List_Previous()
    begin
        MethodList(11, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'No');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P.GoToRecord on the stored row B2/10000.
    [Test]
    procedure Method_List_GoToRecordStored()
    begin
        MethodList(12, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'No');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P.GoToKey('B2', 10000).
    [Test]
    procedure Method_List_GoToKeyStored()
    begin
        MethodList(13, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'No');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P.GoToKey('B3', 0).
    [Test]
    procedure Method_List_GoToKeyNewLine()
    begin
        MethodList(14, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'No');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P.Filter.SetFilter("Batch Name", 'B2').
    [Test]
    procedure Method_List_FilterSetFilter()
    begin
        MethodList(15, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '');
        Observer.Expect('step log', 'N:/0 below=Yes;C:/0');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P.Expand(true).
    [Test]
    procedure Method_List_Expand()
    begin
        MethodList(16, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P.New().
    [Test]
    procedure Method_List_New()
    begin
        MethodList(17, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'No');
        Observer.Expect('step error|text', 'New method failed because Insert is not allowed. Page = LT FU List, Id = 73683.');
        Observer.Expect('step error|code', 'DB:ClientInsertDenied');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P.Caption().
    [Test]
    procedure Method_List_Caption()
    begin
        MethodList(18, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'LT FU List');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P.Editable().
    [Test]
    procedure Method_List_Editable()
    begin
        MethodList(19, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'Yes');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P."No.".Editable(), Visible(), Enabled().
    [Test]
    procedure Method_List_ControlState()
    begin
        MethodList(20, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'No/Yes/Yes');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List, control without the failed Boom: on the new-row line of the empty batch B3, P."Line No.".AssertEquals(0).
    [Test]
    procedure Method_List_AssertEqualsZero_NoBoom()
    begin
        MethodList(1, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '0//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List, control without the failed Boom: on the new-row line of the empty batch B3, P."No.".SetValue('X') on a field-bound control.
    [Test]
    procedure Method_List_SetValueFieldControl_NoBoom()
    begin
        MethodList(3, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '0/X/:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/0/:I:B3/10000;L.OnInsert:B3/10000;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;B3/10000/X/;');
        Observer.Verify();
    end;

    // List, control without the failed Boom: on the new-row line of the empty batch B3, P.Previous().
    [Test]
    procedure Method_List_Previous_NoBoom()
    begin
        MethodList(11, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'No');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '0//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List, control without the failed Boom: on the new-row line of the empty batch B3, P.New().
    [Test]
    procedure Method_List_New_NoBoom()
    begin
        MethodList(17, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '');
        Observer.Expect('step log', 'N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('after step', '0//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List, control without the failed Boom: on the new-row line of the empty batch B3, P."No.".Editable(), Visible(), Enabled().
    [Test]
    procedure Method_List_ControlState_NoBoom()
    begin
        MethodList(20, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'Yes/Yes/Yes');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '0//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P.New() outside a TryFunction.
    // The stored rows after the asserterror are not read: they differ between a standalone app and the corpus app.
    [Test]
    procedure Method_List_NewPlain()
    var
        P: TestPage "LT FU List";
    begin
        Seed(false, 0, false, 0);
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        if TryBoomList(P) then;
        Observer.ObserveError('boom error');
        Observer.Observe('boom log', Log.Take());
        asserterror P.New();
        Observer.ObserveError('new error');
        Observer.Observe('after new', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('new error|text', 'New method failed because Insert is not allowed. Page = LT FU List, Id = 73683.');
        Observer.Expect('new error|code', 'DB:ClientInsertDenied');
        Observer.Expect('after new', '/:');
        Observer.Expect('next', 'No//:');
        Observer.Verify();
    end;

    // Worksheet: the failed Boom (error only) with one changed fact: a successful CurrentBatch.SetValue('B3') (no second step) before the failed Boom.
    [Test]
    procedure Fact_Ws_EarlierBatchWrite()
    begin
        FactWs(1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('pre', 'Yes');
        Observer.Expect('pre log', 'V:start 0;V:done 0');
        Observer.Expect('before boom', '0/:');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '//:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: the failed Boom (error only) with one changed fact: P.First() before the failed Boom.
    [Test]
    procedure Fact_Ws_FirstBefore()
    begin
        FactWs(2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('pre', 'No');
        Observer.Expect('pre log', '');
        Observer.Expect('before boom', '0/:');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '//:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: the failed Boom (error only) with one changed fact: P.Next() before the failed Boom.
    [Test]
    procedure Fact_Ws_NextBefore()
    begin
        FactWs(3);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('pre', 'No');
        Observer.Expect('pre log', '');
        Observer.Expect('before boom', '0/:');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '//:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: the failed Boom (error only) with one changed fact: the page opened with OpenView.
    [Test]
    procedure Fact_Ws_OpenView()
    begin
        FactWs(4);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('pre log', '');
        Observer.Expect('before boom', '0/:');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '//:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: the failed Boom (error only) with one changed fact: the page opened with OpenNew.
    [Test]
    procedure Fact_Ws_OpenNew()
    begin
        FactWs(5);
        Observer.Expect('open new error|text', 'The view mode ''Create'' is not supported by the page ID ''73682''.');
        Observer.Expect('open new error|code', 'NotSupportedPageViewMode');
        Observer.Verify();
    end;

    // Worksheet: the failed Boom (error only) with one changed fact: the page stands on the new-row line below the rows of B2 (CurrentBatch.SetValue('B2') with CurrPage.Update(false)) before the failed Boom.
    [Test]
    procedure Fact_Ws_NewLineAfterUpdate()
    begin
        FactWs(6);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('pre', 'Yes');
        Observer.Expect('pre log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000;N:B2/0 below=Yes;C:B2/0');
        Observer.Expect('before boom', '0/:');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error;R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('after boom', '20000/D/dD:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/20000/D:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: the failed Boom (error only) with one changed fact: the page stands on the new-row line below the rows of B2 (CurrentBatch.SetValue('B2') with CurrPage.Update(false), then P.New()) before the failed Boom.
    [Test]
    procedure Fact_Ws_NewLineBelowRows()
    begin
        FactWs(7);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('pre', 'Yes');
        Observer.Expect('pre log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000;N:B2/0 below=Yes;C:B2/0;N:B2/0 below=Yes;C:B2/0');
        Observer.Expect('before boom', '0/:');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error;R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('after boom', '20000/D/dD:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/20000/D:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: the failed Boom (error only) with one changed fact: the page stands on stored row B2/10000 (CurrentBatch.SetValue('B2') with CurrPage.Update(false), then P.First()) before the failed Boom.
    [Test]
    procedure Fact_Ws_OnStoredRow()
    begin
        FactWs(8);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('pre', 'Yes/Yes');
        Observer.Expect('pre log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000;N:B2/0 below=Yes;C:B2/0;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('before boom', '10000/B:');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 10000;B:error');
        Observer.Expect('after boom', '10000/B/dB:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: the failed Boom (error only) with one changed fact: a successful CurrentBatch.SetValue('B3') (no second step) before the failed Boom.
    [Test]
    procedure Fact_List_EarlierBatchWrite()
    begin
        FactList(1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('pre', 'Yes');
        Observer.Expect('pre log', 'V:start 0;V:done 0');
        Observer.Expect('before boom', '0/:');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '//:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: the failed Boom (error only) with one changed fact: P.First() before the failed Boom.
    [Test]
    procedure Fact_List_FirstBefore()
    begin
        FactList(2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('pre', 'No');
        Observer.Expect('pre log', '');
        Observer.Expect('before boom', '0/:');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '//:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: the failed Boom (error only) with one changed fact: P.Next() before the failed Boom.
    [Test]
    procedure Fact_List_NextBefore()
    begin
        FactList(3);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('pre', 'No');
        Observer.Expect('pre log', '');
        Observer.Expect('before boom', '0/:');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '//:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: the failed Boom (error only) with one changed fact: the page opened with OpenView.
    [Test]
    procedure Fact_List_OpenView()
    begin
        FactList(4);
        Observer.Expect('open', '/:');
        Observer.Expect('pre log', '');
        Observer.Expect('before boom', '/:');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '//:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: the failed Boom (error only) with one changed fact: the page opened with OpenNew.
    [Test]
    procedure Fact_List_OpenNew()
    begin
        FactList(5);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('pre log', '');
        Observer.Expect('before boom', '0/:');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '//:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: the failed Boom (error only) with one changed fact: the page stands on the new-row line below the rows of B2 (CurrentBatch.SetValue('B2') with CurrPage.Update(false)) before the failed Boom.
    [Test]
    procedure Fact_List_NewLineAfterUpdate()
    begin
        FactList(6);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('pre', 'Yes');
        Observer.Expect('pre log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000;N:B2/0 below=Yes;C:B2/0');
        Observer.Expect('before boom', '0/:');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error;R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('after boom', '20000/D/dD:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/20000/D:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: the failed Boom (error only) with one changed fact: the page stands on the new-row line below the rows of B2 (CurrentBatch.SetValue('B2') with CurrPage.Update(false), then P.New()) before the failed Boom.
    [Test]
    procedure Fact_List_NewLineBelowRows()
    begin
        FactList(7);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('pre', 'Yes');
        Observer.Expect('pre log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000;N:B2/0 below=Yes;C:B2/0;N:B2/0 below=Yes;C:B2/0');
        Observer.Expect('before boom', '0/:');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error;R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('after boom', '20000/D/dD:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/20000/D:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: the failed Boom (error only) with one changed fact: the page stands on stored row B2/10000 (CurrentBatch.SetValue('B2') with CurrPage.Update(false), then P.First()) before the failed Boom.
    [Test]
    procedure Fact_List_OnStoredRow()
    begin
        FactList(8);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('pre', 'Yes/Yes');
        Observer.Expect('pre log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000;N:B2/0 below=Yes;C:B2/0;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('before boom', '10000/B:');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 10000;B:error');
        Observer.Expect('after boom', '10000/B/dB:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: first CurrPage.SaveRecord(), SetBatch, then no second step; earlier step: an OnValidate that only errors.
    [Test]
    procedure List_Save_NoSecond_AfterErrorOnly()
    begin
        RunList(true, 0, false, true, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: first CurrPage.SaveRecord(), SetBatch, then no second step; earlier step: CurrPage.Update(false) then an error.
    [Test]
    procedure List_Save_NoSecond_AfterFailedUpdateFalse()
    begin
        RunList(true, 0, false, true, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: first CurrPage.SaveRecord(), SetBatch, then no second step; earlier step: CurrPage.SaveRecord() then an error.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure List_Save_NoSecond_AfterFailedSaveRecord()
    begin
        RunList(true, 0, false, true, 3);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: first CurrPage.SaveRecord(), SetBatch, then CurrPage.SaveRecord(); earlier step: an OnValidate that only errors.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure List_Save_SaveRecord_AfterErrorOnly()
    begin
        RunList(true, 1, false, true, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: first CurrPage.SaveRecord(), SetBatch, then CurrPage.SaveRecord(); earlier step: CurrPage.Update(false) then an error.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure List_Save_SaveRecord_AfterFailedUpdateFalse()
    begin
        RunList(true, 1, false, true, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: first CurrPage.SaveRecord(), SetBatch, then CurrPage.SaveRecord(); earlier step: CurrPage.SaveRecord() then an error.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure List_Save_SaveRecord_AfterFailedSaveRecord()
    begin
        RunList(true, 1, false, true, 3);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(true); earlier step: an OnValidate that only errors.
    [Test]
    procedure List_Save_UpdateTrue_AfterErrorOnly()
    begin
        RunList(true, 2, false, true, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(true); earlier step: CurrPage.Update(false) then an error.
    [Test]
    procedure List_Save_UpdateTrue_AfterFailedUpdateFalse()
    begin
        RunList(true, 2, false, true, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(true); earlier step: CurrPage.SaveRecord() then an error.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure List_Save_UpdateTrue_AfterFailedSaveRecord()
    begin
        RunList(true, 2, false, true, 3);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(false); earlier step: an OnValidate that only errors.
    [Test]
    procedure List_Save_UpdateFalse_AfterErrorOnly()
    begin
        RunList(true, 3, false, true, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(false); earlier step: CurrPage.Update(false) then an error.
    [Test]
    procedure List_Save_UpdateFalse_AfterFailedUpdateFalse()
    begin
        RunList(true, 3, false, true, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: first CurrPage.SaveRecord(), SetBatch, then CurrPage.Update(false); earlier step: CurrPage.SaveRecord() then an error.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure List_Save_UpdateFalse_AfterFailedSaveRecord()
    begin
        RunList(true, 3, false, true, 3);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: SetBatch, then no second step; earlier step: an OnValidate that only errors.
    [Test]
    procedure List_NoSave_NoSecond_AfterErrorOnly()
    begin
        RunList(false, 0, false, true, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: SetBatch, then CurrPage.SaveRecord(); earlier step: an OnValidate that only errors.
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure List_NoSave_SaveRecord_AfterErrorOnly()
    begin
        RunList(false, 1, false, true, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: SetBatch, then CurrPage.Update(true); earlier step: an OnValidate that only errors.
    [Test]
    procedure List_NoSave_UpdateTrue_AfterErrorOnly()
    begin
        RunList(false, 2, false, true, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: SetBatch, then CurrPage.Update(false); earlier step: an OnValidate that only errors.
    [Test]
    procedure List_NoSave_UpdateFalse_AfterErrorOnly()
    begin
        RunList(false, 3, false, true, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('stored after boom', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Round-2 cells (al-runner PR 10282 review): entry errors, Close and a new open, rows that come back, the As* readers.

    // Kind 1: Boom.SetValue('abc') (Boom is an Integer: the value is refused before any OnValidate runs);
    // Kind 2: CurrentBatch.SetValue with 14 characters (CurrentBatch is a Code[10]: refused before its OnValidate runs).
    [TryFunction]
    local procedure TryEntryWs(var P: TestPage "LT FU Worksheet"; Kind: Integer)
    begin
        case Kind of
            1:
                P.Boom.SetValue('abc');
            2:
                P.CurrentBatch.SetValue('B2345678901234');
        end;
    end;

    [TryFunction]
    local procedure TryEntryList(var P: TestPage "LT FU List"; Kind: Integer)
    begin
        case Kind of
            1:
                P.Boom.SetValue('abc');
            2:
                P.CurrentBatch.SetValue('B2345678901234');
        end;
    end;

    // Opens the page on the new-row line of the empty batch B3, lets an entry fail (Kind), then switches to batch B2 with the second step Second.
    local procedure EntryWs(Kind: Integer; Second: Integer)
    var
        P: TestPage "LT FU Worksheet";
        Ok: Boolean;
    begin
        Seed(false, Second, false, 0);
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Ok := TryEntryWs(P, Kind);
        Observer.Observe('entry', Format(Ok));
        if not Ok then
            Observer.ObserveError('entry error');
        Observer.Observe('entry log', Log.Take());
        Observer.Observe('after entry', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Boom.Value() + '/' + P.CurrentBatch.Value() + ':' + Log.Take());
        Ok := TrySetBatchWs(P, 'B2');
        Observer.Observe('validate', Format(Ok));
        if not Ok then
            Observer.ObserveError('validate error');
        Observer.Observe('validate log', Log.Take());
        Observer.Observe('current', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value() + ':' + Log.Take());
        Observer.Observe('stored after validate', StoredLines());
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('close log', Log.Take());
        Observer.Observe('stored', StoredLines());
    end;

    local procedure EntryList(Kind: Integer; Second: Integer)
    var
        P: TestPage "LT FU List";
        Ok: Boolean;
    begin
        Seed(false, Second, false, 0);
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Ok := TryEntryList(P, Kind);
        Observer.Observe('entry', Format(Ok));
        if not Ok then
            Observer.ObserveError('entry error');
        Observer.Observe('entry log', Log.Take());
        Observer.Observe('after entry', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Boom.Value() + '/' + P.CurrentBatch.Value() + ':' + Log.Take());
        Ok := TrySetBatchList(P, 'B2');
        Observer.Observe('validate', Format(Ok));
        if not Ok then
            Observer.ObserveError('validate error');
        Observer.Observe('validate log', Log.Take());
        Observer.Observe('current', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value() + ':' + Log.Take());
        Observer.Observe('stored after validate', StoredLines());
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('close log', Log.Take());
        Observer.Observe('stored', StoredLines());
    end;

    // Worksheet: Boom.SetValue('abc') fails at entry, then the batch switch to B2 with CurrPage.Update(true).
    [Test]
    procedure Entry_Ws_BoomText_UpdateTrue()
    begin
        EntryWs(1, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('entry', 'No');
        Observer.Expect('entry error|text', 'Validation error for Field: Boom,  Message = ''Your entry of ''abc'' is not an acceptable value for ''Boom''. The value "abc" can''t be evaluated into type Integer.''');
        Observer.Expect('entry error|code', 'TestValidation');
        Observer.Expect('entry log', '');
        Observer.Expect('after entry', '//0/B3:');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: CurrentBatch.SetValue with 14 characters fails at entry, then the batch switch to B2 with CurrPage.Update(true).
    [Test]
    procedure Entry_Ws_BatchTooLong_UpdateTrue()
    begin
        EntryWs(2, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('entry', 'No');
        Observer.Expect('entry error|text', 'Validation error for Field: CurrentBatch,  Message = ''The length of the string is 14, but it must be less than or equal to 10 characters. Value: B2345678901234''');
        Observer.Expect('entry error|code', 'TestValidation');
        Observer.Expect('entry log', '');
        Observer.Expect('after entry', '//0/B3:');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;N:B2/0 below=Yes;C:B2/0;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000;N:B2/0 below=Yes;C:B2/0');
        Observer.Expect('current', '0//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: Boom.SetValue('abc') fails at entry, then the batch switch to B2 with CurrPage.Update(false).
    [Test]
    procedure Entry_Ws_BoomText_UpdateFalse()
    begin
        EntryWs(1, 3);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('entry', 'No');
        Observer.Expect('entry error|text', 'Validation error for Field: Boom,  Message = ''Your entry of ''abc'' is not an acceptable value for ''Boom''. The value "abc" can''t be evaluated into type Integer.''');
        Observer.Expect('entry error|code', 'TestValidation');
        Observer.Expect('entry log', '');
        Observer.Expect('after entry', '//0/B3:');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: Boom.SetValue('abc') fails at entry, then the batch switch to B2 without a second step.
    [Test]
    procedure Entry_Ws_BoomText_NoSecond()
    begin
        EntryWs(1, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('entry', 'No');
        Observer.Expect('entry error|text', 'Validation error for Field: Boom,  Message = ''Your entry of ''abc'' is not an acceptable value for ''Boom''. The value "abc" can''t be evaluated into type Integer.''');
        Observer.Expect('entry error|code', 'TestValidation');
        Observer.Expect('entry log', '');
        Observer.Expect('after entry', '//0/B3:');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: Boom.SetValue('abc') fails at entry, then the batch switch to B2 with CurrPage.SaveRecord().
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure Entry_Ws_BoomText_SaveRecord()
    begin
        EntryWs(1, 1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('entry', 'No');
        Observer.Expect('entry error|text', 'Validation error for Field: Boom,  Message = ''Your entry of ''abc'' is not an acceptable value for ''Boom''. The value "abc" can''t be evaluated into type Integer.''');
        Observer.Expect('entry error|code', 'TestValidation');
        Observer.Expect('entry log', '');
        Observer.Expect('after entry', '//0/B3:');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: Boom.SetValue('abc') fails at entry, then the batch switch to B2 with CurrPage.Update(true).
    [Test]
    procedure Entry_List_BoomText_UpdateTrue()
    begin
        EntryList(1, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('entry', 'No');
        Observer.Expect('entry error|text', 'Validation error for Field: Boom,  Message = ''Your entry of ''abc'' is not an acceptable value for ''Boom''. The value "abc" can''t be evaluated into type Integer.''');
        Observer.Expect('entry error|code', 'TestValidation');
        Observer.Expect('entry log', '');
        Observer.Expect('after entry', '//0/B3:');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: CurrentBatch.SetValue with 14 characters fails at entry, then the batch switch to B2 with CurrPage.Update(true).
    [Test]
    procedure Entry_List_BatchTooLong_UpdateTrue()
    begin
        EntryList(2, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('entry', 'No');
        Observer.Expect('entry error|text', 'Validation error for Field: CurrentBatch,  Message = ''The length of the string is 14, but it must be less than or equal to 10 characters. Value: B2345678901234''');
        Observer.Expect('entry error|code', 'TestValidation');
        Observer.Expect('entry log', '');
        Observer.Expect('after entry', '//0/B3:');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;N:B2/0 below=Yes;C:B2/0;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000;N:B2/0 below=Yes;C:B2/0');
        Observer.Expect('current', '0//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: Boom.SetValue('abc') fails at entry, then the batch switch to B2 with CurrPage.Update(false).
    [Test]
    procedure Entry_List_BoomText_UpdateFalse()
    begin
        EntryList(1, 3);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('entry', 'No');
        Observer.Expect('entry error|text', 'Validation error for Field: Boom,  Message = ''Your entry of ''abc'' is not an acceptable value for ''Boom''. The value "abc" can''t be evaluated into type Integer.''');
        Observer.Expect('entry error|code', 'TestValidation');
        Observer.Expect('entry log', '');
        Observer.Expect('after entry', '//0/B3:');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('current', '10000/B/dB:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: CurrentBatch.SetValue with 14 characters fails at entry, then the batch switch to B2 with CurrPage.Update(false).
    [Test]
    procedure Entry_List_BatchTooLong_UpdateFalse()
    begin
        EntryList(2, 3);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('entry', 'No');
        Observer.Expect('entry error|text', 'Validation error for Field: CurrentBatch,  Message = ''The length of the string is 14, but it must be less than or equal to 10 characters. Value: B2345678901234''');
        Observer.Expect('entry error|code', 'TestValidation');
        Observer.Expect('entry log', '');
        Observer.Expect('after entry', '//0/B3:');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000;N:B2/0 below=Yes;C:B2/0;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000;N:B2/0 below=Yes;C:B2/0');
        Observer.Expect('current', '0//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: Boom.SetValue('abc') fails at entry, then the batch switch to B2 without a second step.
    [Test]
    procedure Entry_List_BoomText_NoSecond()
    begin
        EntryList(1, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('entry', 'No');
        Observer.Expect('entry error|text', 'Validation error for Field: Boom,  Message = ''Your entry of ''abc'' is not an acceptable value for ''Boom''. The value "abc" can''t be evaluated into type Integer.''');
        Observer.Expect('entry error|code', 'TestValidation');
        Observer.Expect('entry log', '');
        Observer.Expect('after entry', '//0/B3:');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: Boom.SetValue('abc') fails at entry, then the batch switch to B2 with CurrPage.SaveRecord().
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure Entry_List_BoomText_SaveRecord()
    begin
        EntryList(1, 1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('entry', 'No');
        Observer.Expect('entry error|text', 'Validation error for Field: Boom,  Message = ''Your entry of ''abc'' is not an acceptable value for ''Boom''. The value "abc" can''t be evaluated into type Integer.''');
        Observer.Expect('entry error|code', 'TestValidation');
        Observer.Expect('entry log', '');
        Observer.Expect('after entry', '//0/B3:');
        Observer.Expect('validate', 'Yes');
        Observer.Expect('validate log', 'V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000');
        Observer.Expect('current', '//:');
        Observer.Expect('stored after validate', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Opens the page on the new-row line of the empty batch B3, lets the Boom OnValidate fail if asked, closes the page and opens it again
    // with OpenEdit on the same variable; then reads the controls, "No." Editable, optionally runs New, and Next.
    local procedure ReopenWs(WithBoom: Boolean; DoNew: Boolean)
    var
        P: TestPage "LT FU Worksheet";
        Ok: Boolean;
        Result: Text;
    begin
        Seed(false, 0, false, 0);
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        if WithBoom then begin
            Ok := TryBoomWs(P);
            Observer.Observe('boom', Format(Ok));
            if not Ok then
                Observer.ObserveError('boom error');
            Observer.Observe('after boom', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        end;
        P.Close();
        Observer.Observe('close log', Log.Take());
        P.OpenEdit();
        Observer.Observe('reopen', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value() + ':' + Log.Take());
        Observer.Observe('editable', Format(P."No.".Editable()) + '/' + Format(P.Editable()));
        if DoNew then begin
            Ok := TryStepWs(P, 17, Result);
            Observer.Observe('new', Format(Ok));
            if not Ok then
                Observer.ObserveError('new error');
            Observer.Observe('after new', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        end;
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('stored', StoredLines());
    end;

    local procedure ReopenList(WithBoom: Boolean; DoNew: Boolean)
    var
        P: TestPage "LT FU List";
        Ok: Boolean;
        Result: Text;
    begin
        Seed(false, 0, false, 0);
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        if WithBoom then begin
            Ok := TryBoomList(P);
            Observer.Observe('boom', Format(Ok));
            if not Ok then
                Observer.ObserveError('boom error');
            Observer.Observe('after boom', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        end;
        P.Close();
        Observer.Observe('close log', Log.Take());
        P.OpenEdit();
        Observer.Observe('reopen', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value() + ':' + Log.Take());
        Observer.Observe('editable', Format(P."No.".Editable()) + '/' + Format(P.Editable()));
        if DoNew then begin
            Ok := TryStepList(P, 17, Result);
            Observer.Observe('new', Format(Ok));
            if not Ok then
                Observer.ObserveError('new error');
            Observer.Observe('after new', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        end;
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('stored', StoredLines());
    end;

    // Worksheet: failed Boom, Close, OpenEdit again: the controls, Editable and Next.
    [Test]
    procedure Reopen_Ws_Read()
    begin
        ReopenWs(true, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('after boom', '/:B:start 0;B:error');
        Observer.Expect('close log', '');
        Observer.Expect('reopen', '0//:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('editable', 'Yes/Yes');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: failed Boom, Close, OpenEdit again, then New.
    [Test]
    procedure Reopen_Ws_New()
    begin
        ReopenWs(true, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('after boom', '/:B:start 0;B:error');
        Observer.Expect('close log', '');
        Observer.Expect('reopen', '0//:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('editable', 'Yes/Yes');
        Observer.Expect('new', 'Yes');
        Observer.Expect('after new', '0/:N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet, control without the failed Boom: Close, OpenEdit again, then New.
    [Test]
    procedure Reopen_Ws_New_NoBoom()
    begin
        ReopenWs(false, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('close log', '');
        Observer.Expect('reopen', '0//:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('editable', 'Yes/Yes');
        Observer.Expect('new', 'Yes');
        Observer.Expect('after new', '0/:N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: failed Boom, Close, OpenEdit again: the controls, Editable and Next.
    [Test]
    procedure Reopen_List_Read()
    begin
        ReopenList(true, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('after boom', '/:B:start 0;B:error');
        Observer.Expect('close log', '');
        Observer.Expect('reopen', '0//:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('editable', 'Yes/Yes');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: failed Boom, Close, OpenEdit again, then New.
    [Test]
    procedure Reopen_List_New()
    begin
        ReopenList(true, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('after boom', '/:B:start 0;B:error');
        Observer.Expect('close log', '');
        Observer.Expect('reopen', '0//:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('editable', 'Yes/Yes');
        Observer.Expect('new', 'Yes');
        Observer.Expect('after new', '0/:N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List, control without the failed Boom: Close, OpenEdit again, then New.
    [Test]
    procedure Reopen_List_New_NoBoom()
    begin
        ReopenList(false, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('close log', '');
        Observer.Expect('reopen', '0//:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('editable', 'Yes/Yes');
        Observer.Expect('new', 'Yes');
        Observer.Expect('after new', '0/:N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Opens the page on the new-row line of the empty batch B3, lets the Boom OnValidate fail, switches to batch B2 (rows) and then back
    // to the empty batch B3, both with the second step Second.
    local procedure RowsThenEmptyWs(Second: Integer)
    var
        P: TestPage "LT FU Worksheet";
        Ok: Boolean;
    begin
        Seed(false, Second, false, 0);
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Ok := TryBoomWs(P);
        Observer.Observe('boom', Format(Ok));
        if not Ok then
            Observer.ObserveError('boom error');
        Observer.Observe('after boom', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Observer.Observe('rows', Format(TrySetBatchWs(P, 'B2')) + ':' + Log.Take());
        Observer.Observe('on rows', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Observer.Observe('empty', Format(TrySetBatchWs(P, 'B3')) + ':' + Log.Take());
        Observer.Observe('on empty', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value() + ':' + Log.Take());
        Observer.Observe('editable', Format(P."No.".Editable()));
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('stored', StoredLines());
    end;

    local procedure RowsThenEmptyList(Second: Integer)
    var
        P: TestPage "LT FU List";
        Ok: Boolean;
    begin
        Seed(false, Second, false, 0);
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Ok := TryBoomList(P);
        Observer.Observe('boom', Format(Ok));
        if not Ok then
            Observer.ObserveError('boom error');
        Observer.Observe('after boom', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Observer.Observe('rows', Format(TrySetBatchList(P, 'B2')) + ':' + Log.Take());
        Observer.Observe('on rows', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Observer.Observe('empty', Format(TrySetBatchList(P, 'B3')) + ':' + Log.Take());
        Observer.Observe('on empty', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value() + ':' + Log.Take());
        Observer.Observe('editable', Format(P."No.".Editable()));
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('stored', StoredLines());
    end;

    // Worksheet: failed Boom, batch B2 then B3, each with CurrPage.Update(true).
    [Test]
    procedure RowsBack_Ws_UpdateTrue()
    begin
        RowsThenEmptyWs(2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('after boom', '/:B:start 0;B:error');
        Observer.Expect('rows', 'Yes:V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('on rows', '10000/B:');
        Observer.Expect('empty', 'Yes:V:start 10000;V:done 10000;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('on empty', '//:');
        Observer.Expect('editable', 'No');
        Observer.Expect('next', 'No//:');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: failed Boom, batch B2 then B3, each with CurrPage.Update(false).
    [Test]
    procedure RowsBack_Ws_UpdateFalse()
    begin
        RowsThenEmptyWs(3);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('after boom', '/:B:start 0;B:error');
        Observer.Expect('rows', 'Yes:V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('on rows', '10000/B:');
        Observer.Expect('empty', 'Yes:V:start 10000;V:done 10000;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('on empty', '//:');
        Observer.Expect('editable', 'No');
        Observer.Expect('next', 'No//:');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: failed Boom, batch B2 then B3, each with CurrPage.Update(true).
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure RowsBack_List_UpdateTrue()
    begin
        RowsThenEmptyList(2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('after boom', '/:B:start 0;B:error');
        Observer.Expect('rows', 'Yes:V:start 0;M:B2/10000/dB x=B3/0;L.OnModify:B2/10000/dB;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('on rows', '10000/B:');
        Observer.Expect('empty', 'Yes:V:start 10000;V:done 10000;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('on empty', '//:');
        Observer.Expect('editable', 'No');
        Observer.Expect('next', 'No//:');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // List: failed Boom, batch B2 then B3, each with CurrPage.Update(false).
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure RowsBack_List_UpdateFalse()
    begin
        RowsThenEmptyList(3);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('after boom', '/:B:start 0;B:error');
        Observer.Expect('rows', 'Yes:V:start 0;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('on rows', '10000/B:');
        Observer.Expect('empty', 'Yes:V:start 10000;V:done 10000;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('on empty', '//:');
        Observer.Expect('editable', 'No');
        Observer.Expect('next', 'No//:');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Reader 1-6: AsBoolean, AsDate and AsTime of "No." (Code) and of "Line No." (Integer). AsDateTime is not measured: on a TestPage
    // field it raises a CLR exception (NullReferenceException when blank, InvalidCastException otherwise) that neither a TryFunction nor
    // asserterror catches, so the test fails in every state.
    [TryFunction]
    local procedure TryAsWs(var P: TestPage "LT FU Worksheet"; Reader: Integer; var Result: Text)
    begin
        Result := '';
        case Reader of
            1:
                Result := Format(P."No.".AsBoolean());
            2:
                Result := Format(P."Line No.".AsBoolean());
            3:
                Result := Format(P."No.".AsDate() = 0D) + '/' + Format(P."No.".AsDate());
            4:
                Result := Format(P."Line No.".AsDate() = 0D) + '/' + Format(P."Line No.".AsDate());
            5:
                Result := Format(P."No.".AsTime() = 0T) + '/' + Format(P."No.".AsTime());
            6:
                Result := Format(P."Line No.".AsTime() = 0T) + '/' + Format(P."Line No.".AsTime());
        end;
    end;

    [TryFunction]
    local procedure TryAsList(var P: TestPage "LT FU List"; Reader: Integer; var Result: Text)
    begin
        Result := '';
        case Reader of
            1:
                Result := Format(P."No.".AsBoolean());
            2:
                Result := Format(P."Line No.".AsBoolean());
            3:
                Result := Format(P."No.".AsDate() = 0D) + '/' + Format(P."No.".AsDate());
            4:
                Result := Format(P."Line No.".AsDate() = 0D) + '/' + Format(P."Line No.".AsDate());
            5:
                Result := Format(P."No.".AsTime() = 0T) + '/' + Format(P."No.".AsTime());
            6:
                Result := Format(P."Line No.".AsTime() = 0T) + '/' + Format(P."Line No.".AsTime());
        end;
    end;

    local procedure AsName(Reader: Integer): Text
    begin
        case Reader of
            1:
                exit('No. AsBoolean');
            2:
                exit('Line No. AsBoolean');
            3:
                exit('No. AsDate');
            4:
                exit('Line No. AsDate');
            5:
                exit('No. AsTime');
            6:
                exit('Line No. AsTime');
        end;
    end;

    // Opens the page on the new-row line of the empty batch B3, lets the Boom OnValidate fail if asked, then runs the readers First to Last.
    local procedure AsReadersWs(WithBoom: Boolean; First: Integer; Last: Integer)
    var
        P: TestPage "LT FU Worksheet";
        Reader: Integer;
        Result: Text;
    begin
        Seed(false, 0, false, 0);
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        if WithBoom then begin
            Observer.Observe('boom', Format(TryBoomWs(P)));
            Observer.Observe('after boom', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        end;
        for Reader := First to Last do
            if TryAsWs(P, Reader, Result) then
                Observer.Observe(AsName(Reader), Result)
            else
                Observer.ObserveError(AsName(Reader));
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
    end;

    local procedure AsReadersList(WithBoom: Boolean; First: Integer; Last: Integer)
    var
        P: TestPage "LT FU List";
        Reader: Integer;
        Result: Text;
    begin
        Seed(false, 0, false, 0);
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        if WithBoom then begin
            Observer.Observe('boom', Format(TryBoomList(P)));
            Observer.Observe('after boom', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        end;
        for Reader := First to Last do
            if TryAsList(P, Reader, Result) then
                Observer.Observe(AsName(Reader), Result)
            else
                Observer.ObserveError(AsName(Reader));
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
    end;

    // Worksheet, control without the failed Boom: AsBoolean and AsDate of "No." and "Line No.".
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure As_Ws_BooleanDate_NoBoom()
    begin
        AsReadersWs(false, 1, 4);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('No. AsBoolean|text', 'Invalid Conversion. Source: String, Destination: NavBoolean.');
        Observer.Expect('No. AsBoolean|code', 'Argument');
        Observer.Expect('Line No. AsBoolean|text', 'Invalid Conversion. Source: Int32, Destination: NavBoolean.');
        Observer.Expect('Line No. AsBoolean|code', 'Argument');
        Observer.Expect('No. AsDate|text', 'Invalid Conversion. Source: String, Destination: NavDate.');
        Observer.Expect('No. AsDate|code', 'Argument');
        Observer.Expect('Line No. AsDate', 'Yes/');
        Observer.Expect('next', 'No/0/:');
        Observer.Verify();
    end;

    // Worksheet, control without the failed Boom: AsTime of "No." and "Line No.".
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure As_Ws_Time_NoBoom()
    begin
        AsReadersWs(false, 5, 6);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('No. AsTime|text', 'The input string '''' was not in a correct format.');
        Observer.Expect('No. AsTime|code', 'AL:Format');
        Observer.Expect('Line No. AsTime', 'Yes/');
        Observer.Expect('next', 'No/0/:');
        Observer.Verify();
    end;

    // List, control without the failed Boom: AsBoolean and AsDate of "No." and "Line No.".
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure As_List_BooleanDate_NoBoom()
    begin
        AsReadersList(false, 1, 4);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('No. AsBoolean|text', 'Invalid Conversion. Source: String, Destination: NavBoolean.');
        Observer.Expect('No. AsBoolean|code', 'Argument');
        Observer.Expect('Line No. AsBoolean|text', 'Invalid Conversion. Source: Int32, Destination: NavBoolean.');
        Observer.Expect('Line No. AsBoolean|code', 'Argument');
        Observer.Expect('No. AsDate|text', 'Invalid Conversion. Source: String, Destination: NavDate.');
        Observer.Expect('No. AsDate|code', 'Argument');
        Observer.Expect('Line No. AsDate', 'Yes/');
        Observer.Expect('next', 'No/0/:');
        Observer.Verify();
    end;

    // List, control without the failed Boom: AsTime of "No." and "Line No.".
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure As_List_Time_NoBoom()
    begin
        AsReadersList(false, 5, 6);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('No. AsTime|text', 'The input string '''' was not in a correct format.');
        Observer.Expect('No. AsTime|code', 'AL:Format');
        Observer.Expect('Line No. AsTime', 'Yes/');
        Observer.Expect('next', 'No/0/:');
        Observer.Verify();
    end;

    // List: after the failed Boom, AsBoolean and AsDate of "No." and "Line No.".
    [Test]
    procedure As_List_BooleanDate()
    begin
        AsReadersList(true, 1, 4);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('after boom', '/:B:start 0;B:error');
        Observer.Expect('No. AsBoolean', 'No');
        Observer.Expect('Line No. AsBoolean', 'No');
        Observer.Expect('No. AsDate', 'Yes/');
        Observer.Expect('Line No. AsDate', 'Yes/');
        Observer.Expect('next', 'No//:');
        Observer.Verify();
    end;

    // List: after the failed Boom, AsTime of "No." and "Line No.".
    [Test]
    procedure As_List_Time()
    begin
        AsReadersList(true, 5, 6);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('after boom', '/:B:start 0;B:error');
        Observer.Expect('No. AsTime', 'Yes/');
        Observer.Expect('Line No. AsTime', 'Yes/');
        Observer.Expect('next', 'No//:');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom, AsBoolean and AsDate of "No." and "Line No.".
    [Test]
    procedure As_Ws_BooleanDate()
    begin
        AsReadersWs(true, 1, 4);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('after boom', '/:B:start 0;B:error');
        Observer.Expect('No. AsBoolean', 'No');
        Observer.Expect('Line No. AsBoolean', 'No');
        Observer.Expect('No. AsDate', 'Yes/');
        Observer.Expect('Line No. AsDate', 'Yes/');
        Observer.Expect('next', 'No//:');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom, AsTime of "No." and "Line No.".
    [Test]
    procedure As_Ws_Time()
    begin
        AsReadersWs(true, 5, 6);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('after boom', '/:B:start 0;B:error');
        Observer.Expect('No. AsTime', 'Yes/');
        Observer.Expect('Line No. AsTime', 'Yes/');
        Observer.Expect('next', 'No//:');
        Observer.Verify();
    end;

    // List: after the failed Boom on the new-row line of the empty batch B3, P."No.".SetValue('X') on a field-bound control.
    [Test]
    procedure Method_List_SetValueFieldControl()
    begin
        MethodList(3, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'No');
        Observer.Expect('step error|text', 'The row does not exist on the TestPage.');
        Observer.Expect('step error|code', 'TestRowNotFound');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Worksheet: after the failed Boom on the new-row line of the empty batch B3, P."No.".SetValue('X') on a field-bound control.
    [Test]
    procedure Method_Ws_SetValueFieldControl()
    begin
        MethodWs(3, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FU boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'No');
        Observer.Expect('step error|text', 'The row does not exist on the TestPage.');
        Observer.Expect('step error|code', 'TestRowNotFound');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;
}
