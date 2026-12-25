table 50867 "SVX Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; "No.") { } }
}

codeunit 50868 "SVX Log"
{
    SingleInstance = true;

    var
        Seen: Text;

    procedure Add(Entry: Text)
    begin
        Seen += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Seen;
        Seen := '';
    end;
}

report 50867 "SVX Saved"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "SVX Row") { }
    }

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(BaseNo; BaseNo) { ApplicationArea = All; }
            }
        }
    }

    var
        BaseNo: Integer;
}

reportextension 50867 "SVX Saved Ext" extends "SVX Saved"
{
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                group(Added)
                {
                    field(Flag; Flag) { ApplicationArea = All; }
                    field(Note; Note) { ApplicationArea = All; }
                    field(Quantity; Quantity) { ApplicationArea = All; }
                }
            }
        }
    }

    trigger OnPreReport()
    var
        Log: Codeunit "SVX Log";
    begin
        Log.Add(StrSubstNo('%1/%2/%3', Format(Flag, 0, 9), Note, Quantity));
        if Note = 'raise' then
            Error('from the report');
    end;

    procedure SetFlag(NewFlag: Boolean)
    begin
        Flag := NewFlag;
    end;

    procedure SetQuantity(NewQuantity: Decimal)
    begin
        Quantity := NewQuantity;
    end;

    procedure SetNote(NewNote: Text[30])
    begin
        Note := NewNote;
    end;

    procedure NoteToReader()
    begin
        ReadOnly(Note);
    end;

    procedure NoteToWriter(NewNote: Text[30])
    begin
        Write(Note, NewNote);
    end;

    local procedure ReadOnly(var Value: Text[30])
    begin
    end;

    local procedure Write(var Value: Text[30]; NewValue: Text[30])
    begin
        Value := NewValue;
    end;

    var
        Flag: Boolean;
        Note: Text[30];
        Quantity: Decimal;
}

report 50875 "SVX Timed"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "SVX Row") { }
    }

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content) { }
        }
    }
}

reportextension 50875 "SVX Timed Ext" extends "SVX Timed"
{
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(At; At) { ApplicationArea = All; }
            }
        }
    }

    trigger OnPreReport()
    begin
    end;

    var
        At: Time;
}

report 50876 "SVX Viewed"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Row; "SVX Row")
        {
            DataItemTableView = sorting("No.") where("No." = filter(1 ..));

            column(No; "No.") { }
        }
    }

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(BaseNo; BaseNo) { ApplicationArea = All; }
            }
        }
    }

    var
        BaseNo: Integer;
}

reportextension 50876 "SVX Viewed Ext" extends "SVX Viewed"
{
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                group(Added)
                {
                    field(Flag; Flag) { ApplicationArea = All; }
                    field(Note; Note) { ApplicationArea = All; }
                    field(Quantity; Quantity) { ApplicationArea = All; }
                }
            }
        }
    }

    trigger OnPreReport()
    var
        Log: Codeunit "SVX Log";
    begin
        Log.Add(StrSubstNo('%1/%2/%3', Format(Flag, 0, 9), Note, Quantity));
    end;

    procedure SetNote(NewNote: Text[30])
    begin
        Note := NewNote;
    end;

    procedure NoteContains(Part: Text)
    begin
        if Note.Contains(Part) then;
    end;

    var
        Flag: Boolean;
        Note: Text[30];
        Quantity: Decimal;
}

codeunit 50867 "SVX Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "SVX Log";
        Mode: Option Read,SetMeasured,SetQuantity,SetThenError,ErrorOnly,SetThenLeave,LeaveOnly,Clean;
        TypeFilter: Boolean;
        StoreFlag: Boolean;
        StoreNote: Text[30];
        StoreQuantity: Decimal;

    local procedure RunWith(NewMode: Option)
    begin
        Commit();
        Mode := NewMode;
        Report.RunModal(Report::"SVX Saved");
    end;

    local procedure Same(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('%1, expected %2', Actual, Expected);
    end;

    // First: no earlier test has stored a value.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure ProcedureOfTheExtension_NothingStored_RunReadsIt()
    var
        Saved: Report "SVX Saved";
    begin
        Log.Take();
        Saved.SetFlag(true);
        Commit();
        Mode := Mode::Read;
        Saved.RunModal();
        Same('true//0;');
        RunWith(Mode::Clean);
    end;

    // The shape of corpus codeunit 84549 SaveValues_ExtensionFields_SecondRun, in a group.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Ok_FlagAndText_NextRunReadsThem()
    begin
        RunWith(Mode::Clean);
        Log.Take();
        RunWith(Mode::SetMeasured);
        RunWith(Mode::Read);
        Same('true/x/0;true/x/0;');
        RunWith(Mode::Clean);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Ok_DecimalSet_NextRunReadsIt()
    begin
        RunWith(Mode::Clean);
        RunWith(Mode::SetQuantity);
        Log.Take();
        RunWith(Mode::Read);
        Same('false//2.5;');
        RunWith(Mode::Clean);
    end;

    // Time is a type the probe does not measure.
    [Test]
    [HandlerFunctions('TimedHandler')]
    procedure Refuses_Ok_TimeSet()
    begin
        Commit();
        Report.RunModal(Report::"SVX Timed");
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure HandlerError_NothingSet_ReachesTheTest()
    begin
        asserterror RunWith(Mode::ErrorOnly);
        if GetLastErrorText() <> 'from the handler' then
            Error(GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Refuses_HandlerError_FlagSet()
    begin
        RunWith(Mode::Clean);
        asserterror RunWith(Mode::SetThenError);
        Log.Take();
        RunWith(Mode::Read);
        Same('false//0;');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure LeftOpen_NothingSet_RunsNothing()
    begin
        Log.Take();
        RunWith(Mode::LeaveOnly);
        Same('');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Refuses_LeftOpen_FlagSet()
    begin
        RunWith(Mode::Clean);
        RunWith(Mode::SetThenLeave);
        Log.Take();
        RunWith(Mode::Read);
        Same('false//0;');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure ProcedureOfTheExtension_WinsOverTheStoredValue()
    var
        Saved: Report "SVX Saved";
    begin
        RunWith(Mode::SetMeasured);
        Saved.SetFlag(false);
        Commit();
        Log.Take();
        Mode := Mode::Read;
        Saved.RunModal();
        RunWith(Mode::Read);
        Same('false/x/0;false/x/0;');
        RunWith(Mode::Clean);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure ProcedureOfTheExtension_WinsOverAStoredDecimal()
    var
        Saved: Report "SVX Saved";
    begin
        RunWith(Mode::SetQuantity);
        Saved.SetQuantity(1);
        Commit();
        Log.Take();
        Mode := Mode::Read;
        Saved.RunModal();
        Same('false//1;');
        RunWith(Mode::Clean);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure RunModalAfterAHandlerError_ShowsTheStoredValues()
    var
        Saved: Report "SVX Saved";
    begin
        RunWith(Mode::SetMeasured);
        Saved.SetNote('caller');
        Commit();
        Mode := Mode::ErrorOnly;
        asserterror Saved.RunModal();
        Commit();
        Log.Take();
        Mode := Mode::Read;
        Saved.RunModal();
        Same('true/x/0;');
        RunWith(Mode::Clean);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure RunModalAfterAHandlerError_KeepsWhatTheCallerWritesBetween()
    var
        Saved: Report "SVX Saved";
    begin
        RunWith(Mode::SetMeasured);
        Commit();
        Mode := Mode::ErrorOnly;
        asserterror Saved.RunModal();
        Saved.SetNote('between');
        Commit();
        Log.Take();
        Mode := Mode::Read;
        Saved.RunModal();
        Same('true/between/0;');
        RunWith(Mode::Clean);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Refuses_RunAfterAHandlerError()
    var
        Saved: Report "SVX Saved";
    begin
        RunWith(Mode::SetMeasured);
        Commit();
        Mode := Mode::ErrorOnly;
        asserterror Saved.RunModal();
        Commit();
        Log.Take();
        Mode := Mode::Read;
        Saved.Run();
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Refuses_RunModalAfterAnErrorInTheRun()
    var
        Saved: Report "SVX Saved";
    begin
        Saved.SetNote('raise');
        Commit();
        Log.Take();
        Mode := Mode::Read;
        asserterror Saved.RunModal();
        Commit();
        Log.Take();
        Mode := Mode::Read;
        Saved.RunModal();
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure RunWithoutThePage_OverAStoredValue_RunsWithIt()
    var
        Saved: Report "SVX Saved";
    begin
        RunWith(Mode::SetMeasured);
        Commit();
        Log.Take();
        Mode := Mode::Read;
        Saved.UseRequestPage(false);
        Saved.RunModal();
        Same('true/x/0;');
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure RunWithoutThePage_WhatTheCallerWroteStays()
    var
        Saved: Report "SVX Saved";
    begin
        RunWith(Mode::SetMeasured);
        Commit();
        Log.Take();
        Mode := Mode::Read;
        Saved.UseRequestPage(false);
        Saved.SetFlag(false);
        Saved.SetNote('caller');
        Saved.RunModal();
        Same('false/caller/0;');
        RunWith(Mode::Clean);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure VarArgumentWithoutAWrite_StoredValueWins()
    var
        Saved: Report "SVX Saved";
    begin
        RunWith(Mode::SetMeasured);
        Saved.NoteToReader();
        Commit();
        Log.Take();
        Mode := Mode::Read;
        Saved.RunModal();
        Same('true/x/0;');
        RunWith(Mode::Clean);
    end;

    [Test]
    [HandlerFunctions('PageHandler')]
    procedure VarArgumentThatWrites_WinsOverTheStoredValue()
    var
        Saved: Report "SVX Saved";
    begin
        RunWith(Mode::SetMeasured);
        Saved.NoteToWriter('written');
        Commit();
        Log.Take();
        Mode := Mode::Read;
        Saved.RunModal();
        Same('true/written/0;');
        RunWith(Mode::Clean);
    end;

    [Test]
    [HandlerFunctions('ViewedHandler')]
    procedure SaveAs_OverAStoredDataItemViewAlone()
    var
        Viewed: Report "SVX Viewed";
    begin
        StoreViewed(true, '', 0, false);
        SaveViewed(Viewed);
        Same('true//0;');
    end;

    [Test]
    [HandlerFunctions('ViewedHandler')]
    procedure SaveAs_TheCallersValueStaysOverTheStoredOne()
    var
        Viewed: Report "SVX Viewed";
    begin
        StoreViewed(true, 'x', 0, false);
        Viewed.SetNote('caller');
        SaveViewed(Viewed);
        Same('true/caller/0;');
    end;

    [Test]
    [HandlerFunctions('ViewedHandler')]
    procedure SaveAs_AfterABuiltinReadTheVariable_HasTheStoredValues()
    var
        Viewed: Report "SVX Viewed";
    begin
        StoreViewed(true, 'x', 0, false);
        Viewed.NoteContains('q');
        SaveViewed(Viewed);
        Same('true/x/0;');
    end;

    [Test]
    [HandlerFunctions('ViewedHandler')]
    procedure SaveAs_OverAStoredDataItemFilter()
    var
        Row: Record "SVX Row";
        Viewed: Report "SVX Viewed";
        Data: Text;
    begin
        Row.DeleteAll();
        InsertRow(1);
        InsertRow(3);
        StoreViewed(true, '', 0, true);
        // The stored filter 1..2 leaves only row 1.
        Data := SaveViewed(Viewed);
        if (StrPos(Data, '>1<') = 0) or (StrPos(Data, '>3<') <> 0) then
            Error('the stored filter does not hold: %1', Data);
    end;

    [Test]
    [HandlerFunctions('ViewedHandler')]
    procedure SaveAs_OverAStoredDecimal_HasTheStoredValue()
    var
        Viewed: Report "SVX Viewed";
    begin
        StoreViewed(false, '', 2.5, false);
        SaveViewed(Viewed);
        Same('false//2.5;');
    end;

    [Test]
    [HandlerFunctions('ViewedHandler')]
    procedure StaticSaveAs_OverAStoredValue_StartsFromTheFirstValues()
    var
        Sink: Record "SVX Row";
        Out: OutStream;
    begin
        StoreViewed(true, 'x', 0, false);
        Sink.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"SVX Viewed", '', ReportFormat::Xml, Out);
        Same('false//0;');
    end;

    // Stores by SaveAsXml from the request page.
    local procedure StoreViewed(NewFlag: Boolean; NewNote: Text[30]; NewQuantity: Decimal; NewFilter: Boolean)
    begin
        Commit();
        StoreFlag := NewFlag;
        StoreNote := NewNote;
        StoreQuantity := NewQuantity;
        TypeFilter := NewFilter;
        Report.RunModal(Report::"SVX Viewed");
        Commit();
        Log.Take();
    end;

    local procedure InsertRow(No: Integer)
    var
        Row: Record "SVX Row";
    begin
        Row."No." := No;
        Row.Insert();
    end;

    local procedure SaveViewed(var Viewed: Report "SVX Viewed") Data: Text
    var
        Sink: Record "SVX Row";
        Out: OutStream;
        Source: InStream;
        Line: Text;
    begin
        Sink.Data.CreateOutStream(Out);
        Viewed.SaveAs('', ReportFormat::Xml, Out);
        Sink.Data.CreateInStream(Source);
        while not Source.EOS() do begin
            Source.ReadText(Line);
            Data += Line;
        end;
    end;

    [RequestPageHandler]
    procedure ViewedHandler(var RequestPage: TestRequestPage "SVX Viewed")
    begin
        RequestPage.Flag.SetValue(StoreFlag);
        RequestPage.Note.SetValue(StoreNote);
        RequestPage.Quantity.SetValue(StoreQuantity);
        if TypeFilter then
            RequestPage.Row.SetFilter("No.", '1..2')
        else
            RequestPage.Row.SetFilter("No.", '');
        RequestPage.SaveAsXml('p.xml', 'd.xml');
    end;

    [RequestPageHandler]
    procedure PageHandler(var RequestPage: TestRequestPage "SVX Saved")
    begin
        case Mode of
            Mode::SetMeasured:
                begin
                    RequestPage.Flag.SetValue(true);
                    RequestPage.Note.SetValue('x');
                end;
            Mode::Clean:
                begin
                    RequestPage.Flag.SetValue(false);
                    RequestPage.Note.SetValue('');
                    RequestPage.Quantity.SetValue(0);
                end;
            Mode::SetQuantity:
                RequestPage.Quantity.SetValue(2.5);
            Mode::SetThenError, Mode::SetThenLeave:
                RequestPage.Flag.SetValue(true);
        end;
        if Mode in [Mode::SetThenError, Mode::ErrorOnly] then
            Error('from the handler');
        if not (Mode in [Mode::SetThenLeave, Mode::LeaveOnly]) then
            RequestPage.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure TimedHandler(var RequestPage: TestRequestPage "SVX Timed")
    begin
        RequestPage.At.SetValue(120000T);
        RequestPage.OK().Invoke();
    end;
}
