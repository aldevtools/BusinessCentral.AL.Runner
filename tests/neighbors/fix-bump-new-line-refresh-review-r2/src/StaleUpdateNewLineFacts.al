// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpage-data-type
// Scope: in-scope
// Fixtures used: Probe Observer (69160); own objects table 74573, pages 74574 - 74578, codeunits 74579 - 74580
// Probe: al-runner PR 10282 review. StaleUpdateNewLine.al shows that after a failed control OnValidate on the untouched new-row line
//   of an empty view the TestPage reads blank controls and Next returns false. These cells change one fact of that shape at a time,
//   on copies of its Worksheet (the batch to open is set by the test): which control fails, the page code, rows in the view, the page
//   as a ListPart in a card, a temporary source table. Ws_EmptyBatch_Boom is the base shape on these objects.
//   Log: B:start/B:error around the failing Boom, D: the Description OnValidate, L.No: the table OnValidate of "No.", R: OnAfterGetRecord,
//   C: OnAfterGetCurrRecord, N: OnNewRecord, I: OnInsertRecord, L.OnInsert/L.OnModify: table triggers.
// Facts (measured on BC 27.5, 28.5 and 29.0, the same on all three):
//   - Base shape on these objects, the bare page (no record triggers, Boom only errors), the ListPart in a card and the temporary
//     source table: after the failed Boom every control reads blank, Next returns false, nothing is stored.
//   - A failed field-bound control (the table OnValidate of "No." or the page OnValidate of Description) does not blank the page:
//     "Line No." reads 0, the failed value is gone, Next returns false. The same on the new-row line below rows.
//   - With rows in the view the failed Boom does not blank the page: on stored row B2/10000 the row stays and Next moves to 20000;
//     on the new-row line below the rows (P.New()) the page reads stored row B2/10000 again (R, C) and Next moves to 20000.
// Round-2 cells (al-runner PR 10282 review; PartMethod_*, Reopen_Part_*, Reopen_Ws_ReadNew, Plain_*):
//   - Part: the same as the Worksheet. New raises ClientInsertDenied; First, Last, Previous, GoToKey and GoToRecord return false;
//     Filter.SetFilter runs the new-row triggers twice and stays blank; Expand does nothing; SetValue on "No." raises TestRowNotFound;
//     AssertEquals(0) fails (Actual ''); "No." Editable false; AsInteger and AsDecimal give 0. Without the failed Boom the part is normal.
//   - Close of the host and OpenEdit clears the blank state on part and Worksheet. A Plain List (no source filter) whose view gets rows
//     and then is empty again is blank again after a failed Boom; without the failed Boom it is not.
//   - AsBoolean, AsDate on the part: false and 0D after the failed Boom, conversion errors without it.
// BC versions: 27, 28, 29

table 74573 "LT FUG Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Batch Name"; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; "No."; Code[20])
        {
            trigger OnValidate()
            begin
                Log.Add('L.No:' + "No.");
                if "No." = 'BOOM' then
                    Error('LT FUG field boom');
                if "No." = 'QUIET' then
                    Error('');
            end;
        }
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
        Log: Codeunit "LT FUG Log";
}

// The base Worksheet of StaleUpdateNewLine.al without the batch control: it opens on the batch the test sets (B3 is empty).
// Boom fails always; Description has a page OnValidate that fails on BOOM; "No." fails on BOOM in the table.
page 74574 "LT FUG Worksheet"
{
    PageType = Worksheet;
    SourceTable = "LT FUG Line";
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
                field(Boom; Boom)
                {
                    ApplicationArea = All;
                    Caption = 'Boom';

                    trigger OnValidate()
                    begin
                        Log.Add('B:start ' + Format(Rec."Line No."));
                        Log.Add('B:error');
                        Error('LT FUG boom');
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

                    trigger OnValidate()
                    begin
                        Log.Add('D:' + Rec.Description);
                        if Rec.Description = 'BOOM' then
                            Error('LT FUG control boom');
                    end;
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrentBatch := Log.StartBatch();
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
        Log: Codeunit "LT FUG Log";
        CurrentBatch: Code[10];
        Boom: Integer;
}

// Other page code: no record triggers and no log; OnOpenPage sets the filter, Boom only raises an error.
page 74575 "LT FUG Bare Worksheet"
{
    PageType = Worksheet;
    SourceTable = "LT FUG Line";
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
                field(Boom; Boom)
                {
                    ApplicationArea = All;
                    Caption = 'Boom';

                    trigger OnValidate()
                    begin
                        Error('LT FUG boom');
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
        Rec.FilterGroup := 2;
        Rec.SetRange("Batch Name", 'B3');
        Rec.FilterGroup := 0;
    end;

    var
        Boom: Integer;
}

// The LT FUG Worksheet with a temporary source table (it starts empty).
page 74576 "LT FUG Temp Worksheet"
{
    PageType = Worksheet;
    SourceTable = "LT FUG Line";
    SourceTableTemporary = true;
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
                field(Boom; Boom)
                {
                    ApplicationArea = All;
                    Caption = 'Boom';

                    trigger OnValidate()
                    begin
                        Log.Add('B:start ' + Format(Rec."Line No."));
                        Log.Add('B:error');
                        Error('LT FUG boom');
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
        CurrentBatch := Log.StartBatch();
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
        Log: Codeunit "LT FUG Log";
        CurrentBatch: Code[10];
        Boom: Integer;
}

// The LT FUG Worksheet body as a ListPart.
page 74577 "LT FUG Part"
{
    PageType = ListPart;
    SourceTable = "LT FUG Line";
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(Boom; Boom)
                {
                    ApplicationArea = All;
                    Caption = 'Boom';

                    trigger OnValidate()
                    begin
                        Log.Add('B:start ' + Format(Rec."Line No."));
                        Log.Add('B:error');
                        Error('LT FUG boom');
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
        CurrentBatch := Log.StartBatch();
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
        Log: Codeunit "LT FUG Log";
        CurrentBatch: Code[10];
        Boom: Integer;
}

// A card without a source table that hosts LT FUG Part.
page 74578 "LT FUG Host"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(Lines; "LT FUG Part")
            {
                ApplicationArea = All;
            }
        }
    }
}

// A List over "LT FUG Line" without a source filter and without OnOpenPage: a test filter alone decides whether the view has rows.
page 74581 "LT FUG Plain List"
{
    PageType = List;
    SourceTable = "LT FUG Line";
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
                field(Boom; Boom)
                {
                    ApplicationArea = All;
                    Caption = 'Boom';

                    trigger OnValidate()
                    begin
                        Log.Add('B:start ' + Format(Rec."Line No."));
                        Log.Add('B:error');
                        Error('LT FUG boom');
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
            }
        }
    }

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

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('I:' + Rec."Batch Name" + '/' + Format(Rec."Line No."));
        exit(true);
    end;

    var
        Log: Codeunit "LT FUG Log";
        Boom: Integer;
}

// The log of the LT FUG pages and the batch they open on. Used by test codeunit 74580 only.
codeunit 74579 "LT FUG Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        Batch: Code[10];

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

    procedure SetStartBatch(NewBatch: Code[10])
    begin
        Batch := NewBatch;
    end;

    procedure StartBatch(): Code[10]
    begin
        exit(Batch);
    end;
}

codeunit 74580 "LT FUG Failed Step Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "LT FUG Log";

    local procedure Seed(StartBatch: Code[10])
    var
        Line: Record "LT FUG Line";
    begin
        Line.DeleteAll();
        AddLine('B1', 10000, 'A');
        AddLine('B2', 10000, 'B');
        AddLine('B2', 20000, 'D');
        Log.SetStartBatch(StartBatch);
        Log.Take();
    end;

    local procedure AddLine(Batch: Code[10]; LineNo: Integer; No: Code[20])
    var
        Line: Record "LT FUG Line";
    begin
        Line."Batch Name" := Batch;
        Line."Line No." := LineNo;
        Line."No." := No;
        Line.Description := 'd' + No;
        Line.Insert();
    end;

    local procedure StoredLines(): Text
    var
        Line: Record "LT FUG Line";
        Result: Text;
    begin
        if Line.FindSet() then
            repeat
                Result += Line."Batch Name" + '/' + Format(Line."Line No.") + '/' + Line."No." + '/' + Line.Description + ';';
            until Line.Next() = 0;
        exit(Result);
    end;

    // Step 0: Boom.SetValue(1); 1: "No.".SetValue('BOOM') (the table field OnValidate errors); 2: Description.SetValue('BOOM') (the page control OnValidate errors).
    [TryFunction]
    local procedure TryFail(var P: TestPage "LT FUG Worksheet"; Step: Integer)
    begin
        case Step of
            0:
                P.Boom.SetValue(1);
            1:
                P."No.".SetValue('BOOM');
            2:
                P.Description.SetValue('BOOM');
        end;
    end;

    // Opens LT FUG Worksheet on StartBatch, optionally moves to the new-row line with P.New(), then runs the failing step.
    local procedure RunWs(StartBatch: Code[10]; WithNew: Boolean; Step: Integer)
    var
        P: TestPage "LT FUG Worksheet";
        Ok: Boolean;
    begin
        Seed(StartBatch);
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        if WithNew then begin
            P.New();
            Observer.Observe('new', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        end;
        Ok := TryFail(P, Step);
        Observer.Observe('fail', Format(Ok));
        if not Ok then
            Observer.ObserveError('fail error');
        Observer.Observe('fail log', Log.Take());
        Observer.Observe('after fail', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value() + ':' + Log.Take());
        Observer.Observe('stored after fail', StoredLines());
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('close log', Log.Take());
        Observer.Observe('stored', StoredLines());
    end;

    [TryFunction]
    local procedure TryBoomBare(var P: TestPage "LT FUG Bare Worksheet")
    begin
        P.Boom.SetValue(1);
    end;

    [TryFunction]
    local procedure TryBoomTemp(var P: TestPage "LT FUG Temp Worksheet")
    begin
        P.Boom.SetValue(1);
    end;

    [TryFunction]
    local procedure TryBoomPart(var P: TestPage "LT FUG Host")
    begin
        P.Lines.Boom.SetValue(1);
    end;

    // Control: the base shape on the LT FUG objects (new-row line of the empty batch B3, Boom fails).
    [Test]
    procedure Ws_EmptyBatch_Boom()
    begin
        RunWs('B3', false, 0);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('fail', 'No');
        Observer.Expect('fail error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
        Observer.Expect('fail error|code', 'TestValidation');
        Observer.Expect('fail log', 'B:start 0;B:error');
        Observer.Expect('after fail', '//:');
        Observer.Expect('stored after fail', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // The failed step is a field-bound control: the table field OnValidate of "No." errors.
    [Test]
    procedure Ws_EmptyBatch_TableFieldError()
    begin
        RunWs('B3', false, 1);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('fail', 'No');
        Observer.Expect('fail error|text', 'Validation error for Field: No.,  Message = ''LT FUG field boom''');
        Observer.Expect('fail error|code', 'TestValidation');
        Observer.Expect('fail log', 'L.No:BOOM');
        Observer.Expect('after fail', '0//:');
        Observer.Expect('stored after fail', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // The failed step is a field-bound control: the page control OnValidate of Description errors.
    [Test]
    procedure Ws_EmptyBatch_PageFieldError()
    begin
        RunWs('B3', false, 2);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('fail', 'No');
        Observer.Expect('fail error|text', 'Validation error for Field: Description,  Message = ''LT FUG control boom''');
        Observer.Expect('fail error|code', 'TestValidation');
        Observer.Expect('fail log', 'D:BOOM');
        Observer.Expect('after fail', '0//:');
        Observer.Expect('stored after fail', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Rows in the view: the page opens on batch B2 and stands on stored row B2/10000 when Boom fails.
    [Test]
    procedure Ws_RowsBatch_OnRow_Boom()
    begin
        RunWs('B2', false, 0);
        Observer.Expect('open', '10000/B:R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('fail', 'No');
        Observer.Expect('fail error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
        Observer.Expect('fail error|code', 'TestValidation');
        Observer.Expect('fail log', 'B:start 10000;B:error');
        Observer.Expect('after fail', '10000/B/dB:');
        Observer.Expect('stored after fail', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Rows in the view: the page opens on batch B2, P.New() moves to the new-row line, then Boom fails.
    [Test]
    procedure Ws_RowsBatch_NewLine_Boom()
    begin
        RunWs('B2', true, 0);
        Observer.Expect('open', '10000/B:R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('new', '0/:N:B2/0 below=Yes;C:B2/0');
        Observer.Expect('fail', 'No');
        Observer.Expect('fail error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
        Observer.Expect('fail error|code', 'TestValidation');
        Observer.Expect('fail log', 'B:start 0;B:error;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('after fail', '10000/B/dB:');
        Observer.Expect('stored after fail', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/20000/D:R:B2/20000;R:B2/20000;C:B2/20000');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Rows in the view: on the new-row line below the rows of B2, the table field OnValidate of "No." errors.
    [Test]
    procedure Ws_RowsBatch_NewLine_TableFieldError()
    begin
        RunWs('B2', true, 1);
        Observer.Expect('open', '10000/B:R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('new', '0/:N:B2/0 below=Yes;C:B2/0');
        Observer.Expect('fail', 'No');
        Observer.Expect('fail error|text', 'Validation error for Field: No.,  Message = ''LT FUG field boom''');
        Observer.Expect('fail error|code', 'TestValidation');
        Observer.Expect('fail log', 'L.No:BOOM');
        Observer.Expect('after fail', '0//:');
        Observer.Expect('stored after fail', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Other page code: a page without record triggers whose Boom OnValidate only errors, on the new-row line of the empty batch B3.
    [Test]
    procedure Bare_EmptyBatch_Boom()
    var
        P: TestPage "LT FUG Bare Worksheet";
        Ok: Boolean;
    begin
        Seed('B3');
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value());
        Ok := TryBoomBare(P);
        Observer.Observe('fail', Format(Ok));
        if not Ok then
            Observer.ObserveError('fail error');
        Observer.Observe('after fail', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value());
        Observer.Observe('stored after fail', StoredLines());
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value());
        P.Close();
        Observer.Observe('stored', StoredLines());
        Observer.Expect('open', '0/');
        Observer.Expect('fail', 'No');
        Observer.Expect('fail error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
        Observer.Expect('fail error|code', 'TestValidation');
        Observer.Expect('after fail', '//');
        Observer.Expect('stored after fail', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // A temporary source table: the page opens empty on the new-row line, then Boom fails.
    [Test]
    procedure Temp_EmptyBatch_Boom()
    var
        P: TestPage "LT FUG Temp Worksheet";
        Ok: Boolean;
    begin
        Seed('B3');
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Ok := TryBoomTemp(P);
        Observer.Observe('fail', Format(Ok));
        if not Ok then
            Observer.ObserveError('fail error');
        Observer.Observe('fail log', Log.Take());
        Observer.Observe('after fail', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value() + ':' + Log.Take());
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('close log', Log.Take());
        Observer.Observe('stored', StoredLines());
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('fail', 'No');
        Observer.Expect('fail error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
        Observer.Expect('fail error|code', 'TestValidation');
        Observer.Expect('fail log', 'B:start 0;B:error');
        Observer.Expect('after fail', '//:');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // The page as a part: LT FUG Part in a card host, on the new-row line of the empty batch B3, then Boom fails.
    [Test]
    procedure Part_EmptyBatch_Boom()
    var
        P: TestPage "LT FUG Host";
        Ok: Boolean;
    begin
        Seed('B3');
        P.OpenEdit();
        Observer.Observe('open', P.Lines."Line No.".Value() + '/' + P.Lines."No.".Value() + ':' + Log.Take());
        Ok := TryBoomPart(P);
        Observer.Observe('fail', Format(Ok));
        if not Ok then
            Observer.ObserveError('fail error');
        Observer.Observe('fail log', Log.Take());
        Observer.Observe('after fail', P.Lines."Line No.".Value() + '/' + P.Lines."No.".Value() + '/' + P.Lines.Description.Value() + ':' + Log.Take());
        Observer.Observe('stored after fail', StoredLines());
        Observer.Observe('next', Format(P.Lines.Next()) + '/' + P.Lines."Line No.".Value() + '/' + P.Lines."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('close log', Log.Take());
        Observer.Observe('stored', StoredLines());
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('fail', 'No');
        Observer.Expect('fail error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
        Observer.Expect('fail error|code', 'TestValidation');
        Observer.Expect('fail log', 'B:start 0;B:error');
        Observer.Expect('after fail', '//:');
        Observer.Expect('stored after fail', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Round-2 cells (al-runner PR 10282 review): TestPart methods after the failed Boom, Close and a new open, rows that come back.

    // Runs one method on the part (Method: see the PartMethod_* tests).
    [TryFunction]
    local procedure TryStepPart(var P: TestPage "LT FUG Host"; Method: Integer; var Result: Text)
    var
        Line: Record "LT FUG Line";
    begin
        Result := '';
        case Method of
            1:
                P.Lines.New();
            2:
                Result := Format(P.Lines.First());
            3:
                Result := Format(P.Lines.Last());
            4:
                Result := Format(P.Lines.Previous());
            5:
                Result := Format(P.Lines.GoToKey('B3', 0));
            6:
                Result := Format(P.Lines.GoToKey('B2', 10000));
            7:
                begin
                    Line.Get('B2', 10000);
                    Result := Format(P.Lines.GoToRecord(Line));
                end;
            8:
                P.Lines.Filter.SetFilter("Batch Name", 'B2');
            9:
                P.Lines.Expand(true);
            10:
                P.Lines."No.".SetValue('X');
            11:
                P.Lines."Line No.".AssertEquals(0);
            12:
                P.Lines."No.".AssertEquals('');
            13:
                Result := Format(P.Lines."No.".Editable()) + '/' + Format(P.Lines."No.".Visible()) + '/' + Format(P.Lines."No.".Enabled());
            14:
                Result := Format(P.Lines.Editable());
            15:
                Result := Format(P.Lines."Line No.".AsInteger()) + '/' + Format(P.Lines."Line No.".AsDecimal());
            16:
                Result := Format(P.Lines."No.".AsBoolean());
            17:
                Result := Format(P.Lines."Line No.".AsDate() = 0D) + '/' + Format(P.Lines."Line No.".AsDate());
            18:
                P.Lines."No.".SetValue('BOOM');
            19:
                P.Lines."No.".SetValue('QUIET');
        end;
    end;

    // Opens the host on the new-row line of the empty batch B3 in the part, lets the part's Boom OnValidate fail if asked, then runs one part method.
    local procedure PartMethod(Method: Integer; WithBoom: Boolean)
    var
        P: TestPage "LT FUG Host";
        Ok: Boolean;
        Result: Text;
    begin
        Seed('B3');
        P.OpenEdit();
        Observer.Observe('open', P.Lines."Line No.".Value() + '/' + P.Lines."No.".Value() + ':' + Log.Take());
        if WithBoom then begin
            Ok := TryBoomPart(P);
            Observer.Observe('boom', Format(Ok));
            if not Ok then
                Observer.ObserveError('boom error');
            Observer.Observe('boom log', Log.Take());
            Observer.Observe('after boom', P.Lines."Line No.".Value() + '/' + P.Lines."No.".Value() + ':' + Log.Take());
        end;
        Ok := TryStepPart(P, Method, Result);
        Observer.Observe('step', Format(Ok));
        if Ok then
            Observer.Observe('result', Result)
        else
            Observer.ObserveError('step error');
        Observer.Observe('step log', Log.Take());
        Observer.Observe('after step', P.Lines."Line No.".Value() + '/' + P.Lines."No.".Value() + '/' + P.Lines.Description.Value() + ':' + Log.Take());
        Observer.Observe('stored after step', StoredLines());
        Observer.Observe('next', Format(P.Lines.Next()) + '/' + P.Lines."Line No.".Value() + '/' + P.Lines."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('close log', Log.Take());
        Observer.Observe('stored', StoredLines());
    end;

    // Part: after the failed Boom on the new-row line of the empty batch B3, P.Lines.New().
    [Test]
    procedure PartMethod_New()
    begin
        PartMethod(1, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'No');
        Observer.Expect('step error|text', 'New method failed because Insert is not allowed. Page = LT FUG Part, Id = 74577.');
        Observer.Expect('step error|code', 'DB:ClientInsertDenied');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Part: after the failed Boom, P.Lines.First().
    [Test]
    procedure PartMethod_First()
    begin
        PartMethod(2, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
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

    // Part: after the failed Boom, P.Lines.Last().
    [Test]
    procedure PartMethod_Last()
    begin
        PartMethod(3, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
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

    // Part: after the failed Boom, P.Lines.Previous().
    [Test]
    procedure PartMethod_Previous()
    begin
        PartMethod(4, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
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

    // Part: after the failed Boom, P.Lines.GoToKey('B3', 0) (the new-row line).
    [Test]
    procedure PartMethod_GoToKeyNewLine()
    begin
        PartMethod(5, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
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

    // Part: after the failed Boom, P.Lines.GoToKey('B2', 10000) (a stored row outside the view).
    [Test]
    procedure PartMethod_GoToKeyStored()
    begin
        PartMethod(6, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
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

    // Part: after the failed Boom, P.Lines.GoToRecord of stored row B2/10000.
    [Test]
    procedure PartMethod_GoToRecordStored()
    begin
        PartMethod(7, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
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

    // Part: after the failed Boom, P.Lines.Filter.SetFilter("Batch Name", 'B2').
    [Test]
    procedure PartMethod_FilterSetFilter()
    begin
        PartMethod(8, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '');
        Observer.Expect('step log', 'N:/0 below=Yes;C:/0;N:/0 below=Yes;C:/0');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Part: after the failed Boom, P.Lines.Expand(true).
    [Test]
    procedure PartMethod_Expand()
    begin
        PartMethod(9, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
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

    // Part: after the failed Boom, P.Lines."Line No.".AssertEquals(0).
    [Test]
    procedure PartMethod_AssertEqualsZero()
    begin
        PartMethod(11, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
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

    // Part: after the failed Boom, P.Lines."No.".AssertEquals('').
    [Test]
    procedure PartMethod_AssertEqualsBlank()
    begin
        PartMethod(12, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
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

    // Part: after the failed Boom, P.Lines."No.".Editable(), Visible(), Enabled().
    [Test]
    procedure PartMethod_ControlState()
    begin
        PartMethod(13, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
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

    // Part: after the failed Boom, P.Lines.Editable().
    [Test]
    procedure PartMethod_Editable()
    begin
        PartMethod(14, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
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

    // Part: after the failed Boom, AsInteger and AsDecimal of P.Lines."Line No.".
    [Test]
    procedure PartMethod_AsIntegerDecimal()
    begin
        PartMethod(15, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '0/0');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Part, control without the failed Boom: P.Lines.New().
    [Test]
    procedure PartMethod_New_NoBoom()
    begin
        PartMethod(1, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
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

    // Part, control without the failed Boom: P.Lines.Previous().
    [Test]
    procedure PartMethod_Previous_NoBoom()
    begin
        PartMethod(4, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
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

    // Part, control without the failed Boom: P.Lines.Filter.SetFilter("Batch Name", 'B2').
    [Test]
    procedure PartMethod_FilterSetFilter_NoBoom()
    begin
        PartMethod(8, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '');
        Observer.Expect('step log', 'N:/0 below=Yes;C:/0;N:/0 below=Yes;C:/0;N:/0 below=Yes;C:/0');
        Observer.Expect('after step', '0//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Part, control without the failed Boom: P.Lines."No.".SetValue('X').
    [Test]
    procedure PartMethod_SetValueFieldControl_NoBoom()
    begin
        PartMethod(10, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '');
        Observer.Expect('step log', 'L.No:X');
        Observer.Expect('after step', '0/X/:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'Yes/0/:I:B3/10000;L.OnInsert:B3/10000;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;B3/10000/X/;');
        Observer.Verify();
    end;

    // Part, control without the failed Boom: P.Lines."Line No.".AssertEquals(0).
    [Test]
    procedure PartMethod_AssertEqualsZero_NoBoom()
    begin
        PartMethod(11, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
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

    // Part, control without the failed Boom: P.Lines."No.".Editable(), Visible(), Enabled().
    [Test]
    procedure PartMethod_ControlState_NoBoom()
    begin
        PartMethod(13, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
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

    // Part, control without the failed Boom: P.Lines."No.".AsBoolean().
    // Refused on main and head alike (the PR body lists it); not a test here.
    procedure PartMethod_AsBoolean_NoBoom()
    begin
        PartMethod(16, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('step', 'No');
        Observer.Expect('step error|text', 'Invalid Conversion. Source: String, Destination: NavBoolean.');
        Observer.Expect('step error|code', 'Argument');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '0//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Opens the host, lets the part's Boom OnValidate fail if asked, closes the host and opens it again with OpenEdit on the same variable;
    // then reads the part, its "No." Editable, optionally runs the part's New, and Next.
    local procedure ReopenPart(WithBoom: Boolean; DoNew: Boolean)
    var
        P: TestPage "LT FUG Host";
        Ok: Boolean;
        Result: Text;
    begin
        Seed('B3');
        P.OpenEdit();
        Observer.Observe('open', P.Lines."Line No.".Value() + '/' + P.Lines."No.".Value() + ':' + Log.Take());
        if WithBoom then begin
            Ok := TryBoomPart(P);
            Observer.Observe('boom', Format(Ok));
            if not Ok then
                Observer.ObserveError('boom error');
            Observer.Observe('after boom', P.Lines."Line No.".Value() + '/' + P.Lines."No.".Value() + ':' + Log.Take());
        end;
        P.Close();
        Observer.Observe('close log', Log.Take());
        P.OpenEdit();
        Observer.Observe('reopen', P.Lines."Line No.".Value() + '/' + P.Lines."No.".Value() + '/' + P.Lines.Description.Value() + ':' + Log.Take());
        Observer.Observe('editable', Format(P.Lines."No.".Editable()) + '/' + Format(P.Lines.Editable()));
        if DoNew then begin
            Ok := TryStepPart(P, 1, Result);
            Observer.Observe('new', Format(Ok));
            if not Ok then
                Observer.ObserveError('new error');
            Observer.Observe('after new', P.Lines."Line No.".Value() + '/' + P.Lines."No.".Value() + ':' + Log.Take());
        end;
        Observer.Observe('next', Format(P.Lines.Next()) + '/' + P.Lines."Line No.".Value() + '/' + P.Lines."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('stored', StoredLines());
    end;

    // Part: failed Boom, Close the host, OpenEdit again: the part's controls, Editable and Next.
    [Test]
    procedure Reopen_Part_Read()
    begin
        ReopenPart(true, false);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('after boom', '/:B:start 0;B:error');
        Observer.Expect('close log', '');
        Observer.Expect('reopen', '0//:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('editable', 'Yes/Yes');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Part: failed Boom, Close the host, OpenEdit again, then the part's New.
    [Test]
    procedure Reopen_Part_New()
    begin
        ReopenPart(true, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('after boom', '/:B:start 0;B:error');
        Observer.Expect('close log', '');
        Observer.Expect('reopen', '0//:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('editable', 'Yes/Yes');
        Observer.Expect('new', 'Yes');
        Observer.Expect('after new', '0/:N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Opens LT FUG Worksheet on the empty batch B3, lets Boom fail, Close, OpenEdit again: the controls, Editable, New and Next.
    [Test]
    procedure Reopen_Ws_ReadNew()
    var
        P: TestPage "LT FUG Worksheet";
        Ok: Boolean;
    begin
        Seed('B3');
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Ok := TryFail(P, 0);
        Observer.Observe('boom', Format(Ok));
        if not Ok then
            Observer.ObserveError('boom error');
        Observer.Observe('after boom', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('close log', Log.Take());
        P.OpenEdit();
        Observer.Observe('reopen', P."Line No.".Value() + '/' + P."No.".Value() + '/' + P.Description.Value() + ':' + Log.Take());
        Observer.Observe('editable', Format(P."No.".Editable()) + '/' + Format(P.Editable()));
        Ok := TryNewWsG(P);
        Observer.Observe('new', Format(Ok));
        if not Ok then
            Observer.ObserveError('new error');
        Observer.Observe('after new', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('stored', StoredLines());
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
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

    [TryFunction]
    local procedure TryNewWsG(var P: TestPage "LT FUG Worksheet")
    begin
        P.New();
    end;

    [TryFunction]
    local procedure TryBoomPlain(var P: TestPage "LT FUG Plain List")
    begin
        P.Boom.SetValue(1);
    end;

    [TryFunction]
    local procedure TryNewPlain(var P: TestPage "LT FUG Plain List")
    begin
        P.New();
    end;

    // Opens LT FUG Plain List (no source filter), filters it on the empty batch B9, lets Boom fail if asked, filters on B2 (rows),
    // then on the empty batch B8 again; reads the controls and the log after each step, then "No." Editable, New and Next.
    local procedure PlainRowsBack(WithBoom: Boolean)
    var
        P: TestPage "LT FUG Plain List";
        Ok: Boolean;
    begin
        Seed('B3');
        P.OpenEdit();
        Observer.Observe('open', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Filter.SetFilter("Batch Name", 'B9');
        Observer.Observe('empty', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        if WithBoom then begin
            Ok := TryBoomPlain(P);
            Observer.Observe('boom', Format(Ok));
            if not Ok then
                Observer.ObserveError('boom error');
            Observer.Observe('boom log', Log.Take());
            Observer.Observe('after boom', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        end;
        P.Filter.SetFilter("Batch Name", 'B2');
        Observer.Observe('rows', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Filter.SetFilter("Batch Name", 'B8');
        Observer.Observe('empty again', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Observer.Observe('editable', Format(P."No.".Editable()));
        Ok := TryNewPlain(P);
        Observer.Observe('new', Format(Ok));
        if not Ok then
            Observer.ObserveError('new error');
        Observer.Observe('after new', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Observe('close log', Log.Take());
        Observer.Observe('stored', StoredLines());
    end;

    // Plain List: empty filter, failed Boom, a filter with rows, an empty filter again.
    [Test]
    procedure Plain_RowsBack_Boom()
    begin
        PlainRowsBack(true);
        Observer.Expect('open', '10000/A:R:B1/10000;R:B2/10000;R:B2/20000;R:B1/10000;R:B1/10000;C:B1/10000');
        Observer.Expect('empty', '0/:N:B9/0 below=Yes;C:B9/0;N:B9/0 below=Yes;C:B9/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('rows', '10000/B:R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('empty again', '/:N:B8/0 below=Yes;C:B8/0');
        Observer.Expect('editable', 'No');
        Observer.Expect('new', 'No');
        Observer.Expect('new error|text', 'New method failed because Insert is not allowed. Page = LT FUG Plain List, Id = 74581.');
        Observer.Expect('new error|code', 'DB:ClientInsertDenied');
        Observer.Expect('after new', '/:');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Plain List, control without the failed Boom: empty filter, a filter with rows, an empty filter again.
    [Test]
    procedure Plain_RowsBack_NoBoom()
    begin
        PlainRowsBack(false);
        Observer.Expect('open', '10000/A:R:B1/10000;R:B2/10000;R:B2/20000;R:B1/10000;R:B1/10000;C:B1/10000');
        Observer.Expect('empty', '0/:N:B9/0 below=Yes;C:B9/0;N:B9/0 below=Yes;C:B9/0');
        Observer.Expect('rows', '10000/B:R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000');
        Observer.Expect('empty again', '0/:N:B8/0 below=Yes;C:B8/0;N:B8/0 below=Yes;C:B8/0');
        Observer.Expect('editable', 'Yes');
        Observer.Expect('new', 'Yes');
        Observer.Expect('after new', '0/:N:B8/0 below=Yes;C:B8/0');
        Observer.Expect('next', 'No/0/:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Plain List: empty filter B9, failed Boom, then the empty filter B8 without rows in between.
    [Test]
    procedure Plain_EmptyToEmpty_Boom()
    var
        P: TestPage "LT FUG Plain List";
        Ok: Boolean;
    begin
        Seed('B3');
        P.OpenEdit();
        Log.Take();
        P.Filter.SetFilter("Batch Name", 'B9');
        Observer.Observe('empty', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Ok := TryBoomPlain(P);
        Observer.Observe('boom', Format(Ok));
        Observer.Observe('after boom', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Filter.SetFilter("Batch Name", 'B8');
        Observer.Observe('empty again', P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        Observer.Observe('next', Format(P.Next()) + '/' + P."Line No.".Value() + '/' + P."No.".Value() + ':' + Log.Take());
        P.Close();
        Observer.Expect('empty', '0/:N:B9/0 below=Yes;C:B9/0;N:B9/0 below=Yes;C:B9/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('after boom', '/:B:start 0;B:error');
        Observer.Expect('empty again', '/:N:B8/0 below=Yes;C:B8/0');
        Observer.Expect('next', 'No//:');
        Observer.Verify();
    end;

    // Part: after the failed Boom, P.Lines."No.".SetValue('BOOM') (the table OnValidate of "No." errors).
    [Test]
    procedure PartMethod_SetValueTableError()
    begin
        PartMethod(18, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'No');
        Observer.Expect('step error|text', 'The row does not exist on the TestPage.');
        Observer.Expect('step error|code', 'TestRowNotFound');
        Observer.Expect('step log', 'L.No:BOOM');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Part: after the failed Boom, P.Lines."No.".SetValue('QUIET') (the table OnValidate of "No." raises Error('')).
    // The empty error ends the step quietly: SetValue returns, the page stays blank, nothing is stored.
    [Test]
    procedure PartMethod_SetValueTableEmptyError()
    begin
        PartMethod(19, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', '');
        Observer.Expect('step log', 'L.No:QUIET');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Part: after the failed Boom, P.Lines."No.".AsBoolean().
    [Test]
    procedure PartMethod_AsBoolean()
    begin
        PartMethod(16, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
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

    // Part: after the failed Boom, P.Lines."Line No.".AsDate().
    [Test]
    procedure PartMethod_AsDate()
    begin
        PartMethod(17, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'Yes');
        Observer.Expect('result', 'Yes/');
        Observer.Expect('step log', '');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;

    // Part: after the failed Boom, P.Lines."No.".SetValue('X').
    [Test]
    procedure PartMethod_SetValueFieldControl()
    begin
        PartMethod(10, true);
        Observer.Expect('open', '0/:N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0');
        Observer.Expect('boom', 'No');
        Observer.Expect('boom error|text', 'Validation error for Field: Boom,  Message = ''LT FUG boom''');
        Observer.Expect('boom error|code', 'TestValidation');
        Observer.Expect('boom log', 'B:start 0;B:error');
        Observer.Expect('after boom', '/:');
        Observer.Expect('step', 'No');
        Observer.Expect('step error|text', 'The row does not exist on the TestPage.');
        Observer.Expect('step error|code', 'TestRowNotFound');
        Observer.Expect('step log', 'L.No:X');
        Observer.Expect('after step', '//:');
        Observer.Expect('stored after step', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Expect('next', 'No//:');
        Observer.Expect('close log', '');
        Observer.Expect('stored', 'B1/10000/A/dA;B2/10000/B/dB;B2/20000/D/dD;');
        Observer.Verify();
    end;
}
