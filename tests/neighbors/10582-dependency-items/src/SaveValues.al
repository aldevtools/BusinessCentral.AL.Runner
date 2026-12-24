table 50867 "SVX Row"
{
    fields { field(1; "No."; Integer) { } }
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
                    field(At; At) { ApplicationArea = All; }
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

    procedure SetFlag(NewFlag: Boolean)
    begin
        Flag := NewFlag;
    end;

    procedure SetQuantity(NewQuantity: Decimal)
    begin
        Quantity := NewQuantity;
    end;

    var
        Flag: Boolean;
        Note: Text[30];
        Quantity: Decimal;
        At: Time;
}

codeunit 50867 "SVX Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "SVX Log";
        Mode: Option Read,SetMeasured,SetQuantity,SetThenError,ErrorOnly,SetThenLeave,LeaveOnly,Clean,SetTime;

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
    [HandlerFunctions('PageHandler')]
    procedure Refuses_Ok_TimeSet()
    begin
        RunWith(Mode::SetTime);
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
    procedure HandlerError_FlagSet_KeepsTheStoredValue()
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
    procedure LeftOpen_FlagSet_KeepsTheStoredValue()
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

    // A Decimal that a procedure sets before the run is a value the probe does not measure.
    [Test]
    [HandlerFunctions('PageHandler')]
    procedure Refuses_ProcedureOfTheExtension_OverAStoredDecimal()
    var
        Saved: Report "SVX Saved";
    begin
        RunWith(Mode::SetQuantity);
        Saved.SetQuantity(1);
        Commit();
        Mode := Mode::Read;
        Saved.RunModal();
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
            Mode::SetTime:
                RequestPage.At.SetValue(120000T);
            Mode::SetThenError, Mode::SetThenLeave:
                RequestPage.Flag.SetValue(true);
        end;
        if Mode in [Mode::SetThenError, Mode::ErrorOnly] then
            Error('from the handler');
        if not (Mode in [Mode::SetThenLeave, Mode::LeaveOnly]) then
            RequestPage.OK().Invoke();
    end;
}
