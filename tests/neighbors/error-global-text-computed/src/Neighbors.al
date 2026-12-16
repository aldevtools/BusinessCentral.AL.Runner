// Error(<variable of the object>) read with GetLastErrorText(true). Pinned: a global Text variable of a codeunit, one argument,
// in a TryFunction (corpus:"LT SN LET More Forms"/ErrorOfGlobalFieldCallAndLocalLabel_ExcludeFlag, errors/last-error/SnLastErrorTextMoreForms.al:49-104).
// Assumed (error-global-text-forms, corpus PR 2326): the other catch routes, substitution arguments, a bounded Text, a retained
// global, a SingleInstance codeunit and a table trigger. Neighbors: a global Code variable (unmeasured, refused as on main), a local
// Text and a global Label (main), a record field and FieldError of a global Text (refused as on main).

table 78460 "NB Row"
{
    fields { field(1; Name; Text[50]) { } }
}

codeunit 78461 "NB Global Text Error"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        GlobalText: Text;

    [TryFunction]
    local procedure TryGlobalText()
    begin
        GlobalText := 'Global text message';
        Error(GlobalText);
    end;

    [Test]
    procedure GlobalText_Pinned()
    begin
        ClearLastError();
        if TryGlobalText() then
            Error('not raised');
        if GetLastErrorText(true) <> 'Use ERROR with a text constant to improve telemetry details' then
            Error('true form: %1', GetLastErrorText(true));
        if GetLastErrorText(false) <> 'Global text message' then
            Error('false form: %1', GetLastErrorText(false));
        if GetLastErrorCode() <> 'Dialog' then
            Error('code: %1', GetLastErrorCode());
    end;
}

table 78463 "NB Trig Row"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[50]) { } }
    keys { key(PK; Id) { Clustered = true; } }

    var
        TrigMsg: Text;

    trigger OnInsert()
    begin
        TrigMsg := 'Trigger global message';
        Error(TrigMsg);
    end;
}

codeunit 78464 "NB Lib"
{
    var
        GlobalMsg: Text;
        BoundMsg: Text[20];
        Code20: Code[20];

    procedure SetUnbounded()
    begin
        GlobalMsg := 'Retained message';
    end;

    procedure RaiseNoAssign()
    begin
        Error(GlobalMsg);
    end;

    procedure RaiseAssign()
    begin
        GlobalMsg := 'Assigned message';
        Error(GlobalMsg);
    end;

    procedure RaiseAssignOneArg()
    begin
        GlobalMsg := 'Failed %1';
        Error(GlobalMsg, 7);
    end;

    procedure RaiseAssignTwoArgs()
    begin
        GlobalMsg := 'Failed %1 and %2';
        Error(GlobalMsg, 7, 'x');
    end;

    procedure RaiseAssignZeroArgsPercent()
    begin
        GlobalMsg := 'Failed %1';
        Error(GlobalMsg);
    end;

    procedure RaiseBounded()
    begin
        BoundMsg := 'Bounded message';
        Error(BoundMsg);
    end;

    procedure RaiseBoundedArg()
    begin
        BoundMsg := 'Bounded %1';
        Error(BoundMsg, 5);
    end;

    procedure RaiseCode()
    begin
        Code20 := 'CODEVAL';
        Error(Code20);
    end;

    procedure DirectAsserterror(): Text
    begin
        GlobalMsg := 'Direct message';
        asserterror Error(GlobalMsg);
        exit(GetLastErrorText(true) + '|' + GetLastErrorText(false) + '|' + GetLastErrorCode());
    end;

    [TryFunction]
    procedure TryAssign()
    begin
        GlobalMsg := 'Try message';
        Error(GlobalMsg);
    end;

    [TryFunction]
    procedure TryOneArg()
    begin
        RaiseAssignOneArg();
    end;
}

codeunit 78465 "NB Single"
{
    SingleInstance = true;

    var
        GlobalMsg: Text;

    procedure SetUnbounded()
    begin
        GlobalMsg := 'Single retained';
    end;

    procedure RaiseNoAssign()
    begin
        Error(GlobalMsg);
    end;

    procedure RaiseAssign()
    begin
        GlobalMsg := 'Single assigned';
        Error(GlobalMsg);
    end;
}

codeunit 78466 "NB Runner"
{
    var
        GlobalMsg: Text;

    trigger OnRun()
    begin
        GlobalMsg := 'Run message';
        Error(GlobalMsg);
    end;
}

codeunit 78467 "NB Global Text Forms"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        TestGlobal: Text;

    local procedure Expect(Label: Text; ExpectedFalse: Text)
    begin
        if GetLastErrorText(true) <> 'Use ERROR with a text constant to improve telemetry details' then
            Error('%1 true form: %2', Label, GetLastErrorText(true));
        if GetLastErrorText(false) <> ExpectedFalse then
            Error('%1 false form: %2', Label, GetLastErrorText(false));
        if GetLastErrorCode() <> 'Dialog' then
            Error('%1 code: %2', Label, GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryTestGlobal()
    begin
        TestGlobal := 'Test global message';
        Error(TestGlobal);
    end;

    [Test]
    procedure TryUsed_TestCodeunitGlobal()
    begin
        ClearLastError();
        if TryTestGlobal() then
            Error('not raised');
        Expect('try used', 'Test global message');
    end;

    [Test]
    procedure DirectAsserterror_TestCodeunitGlobal()
    begin
        ClearLastError();
        TestGlobal := 'Direct test global';
        asserterror Error(TestGlobal);
        Expect('direct asserterror', 'Direct test global');
    end;

    [Test]
    procedure DirectAsserterror_LibraryGlobal()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        if Lib.DirectAsserterror() <> 'Use ERROR with a text constant to improve telemetry details|Direct message|Dialog' then
            Error('direct in library: %1', Lib.DirectAsserterror());
    end;

    [Test]
    procedure AsserterrorOfLibraryCall()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        asserterror Lib.RaiseAssign();
        Expect('asserterror lib call', 'Assigned message');
    end;

    [Test]
    procedure TryFunctionUsed_Library()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        if Lib.TryAssign() then
            Error('not raised');
        Expect('lib try used', 'Try message');
    end;

    [Test]
    procedure CodeunitRun_Boolean()
    begin
        ClearLastError();
        if Codeunit.Run(Codeunit::"NB Runner") then
            Error('not raised');
        Expect('Codeunit.Run', 'Run message');
    end;

    [Test]
    procedure OneSubstitutionArgument()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        asserterror Lib.RaiseAssignOneArg();
        Expect('one argument', 'Failed 7');
    end;

    [Test]
    procedure TwoSubstitutionArguments()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        asserterror Lib.RaiseAssignTwoArgs();
        Expect('two arguments', 'Failed 7 and x');
    end;

    [Test]
    procedure PercentTemplateWithoutArguments()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        asserterror Lib.RaiseAssignZeroArgsPercent();
        Expect('no arguments', 'Failed %1');
    end;

    [Test]
    procedure OneArgumentThroughTryFunction()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        if Lib.TryOneArg() then
            Error('not raised');
        Expect('one argument try', 'Failed 7');
    end;

    [Test]
    procedure BoundedText()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        asserterror Lib.RaiseBounded();
        Expect('bounded', 'Bounded message');
    end;

    [Test]
    procedure BoundedTextWithArgument()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        asserterror Lib.RaiseBoundedArg();
        Expect('bounded argument', 'Bounded 5');
    end;

    [Test]
    procedure RetainedFromEarlierCall()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        Lib.SetUnbounded();
        asserterror Lib.RaiseNoAssign();
        Expect('retained', 'Retained message');
    end;

    [Test]
    procedure NeverAssigned_Empty()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        asserterror Lib.RaiseNoAssign();
        if GetLastErrorText(true) <> '' then
            Error('true form: %1', GetLastErrorText(true));
        if GetLastErrorText(false) <> '' then
            Error('false form: %1', GetLastErrorText(false));
        if GetLastErrorCode() <> 'Dialog' then
            Error('code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure SingleInstanceAssigned()
    var
        S: Codeunit "NB Single";
    begin
        ClearLastError();
        asserterror S.RaiseAssign();
        Expect('single assigned', 'Single assigned');
    end;

    [Test]
    procedure SingleInstanceRetained()
    var
        S: Codeunit "NB Single";
    begin
        ClearLastError();
        S.SetUnbounded();
        asserterror S.RaiseNoAssign();
        Expect('single retained', 'Single retained');
    end;

    [Test]
    procedure TableTriggerGlobal()
    var
        Row: Record "NB Trig Row";
    begin
        ClearLastError();
        Row.Id := 1;
        asserterror Row.Insert(true);
        Expect('table trigger', 'Trigger global message');
    end;
}

codeunit 78462 "NB Other Error Forms"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        GlobalCode: Code[20];
        GlobalMsg: Text;
        GlobalLabel: Label 'Global label message';

    [TryFunction]
    local procedure TryGlobalCode()
    begin
        GlobalCode := 'GLOBALCODE';
        Error(GlobalCode);
    end;

    [TryFunction]
    local procedure TryLocalText()
    var
        Msg: Text;
    begin
        Msg := 'Local text message';
        Error(Msg);
    end;

    [TryFunction]
    local procedure TryGlobalLabel()
    begin
        Error(GlobalLabel);
    end;

    [TryFunction]
    local procedure TryFieldErrorGlobalText()
    var
        Row: Record "NB Row";
    begin
        Row.Name := 'x';
        GlobalMsg := 'Field error message';
        Row.FieldError(Name, GlobalMsg);
    end;

    [TryFunction]
    local procedure TryRecordField()
    var
        Row: Record "NB Row";
    begin
        Row.Name := 'Field message';
        Error(Row.Name);
    end;

    [Test]
    procedure GlobalCode_Neighbor()
    begin
        ClearLastError();
        if TryGlobalCode() then
            Error('not raised');
        if GetLastErrorText(true) <> 'Use ERROR with a text constant to improve telemetry details' then
            Error('true form: %1', GetLastErrorText(true));
    end;

    [Test]
    procedure LocalText_Main()
    begin
        ClearLastError();
        if TryLocalText() then
            Error('not raised');
        if GetLastErrorText(true) <> 'Use ERROR with a text constant to improve telemetry details' then
            Error('true form: %1', GetLastErrorText(true));
    end;

    [Test]
    procedure GlobalLabel_Main()
    begin
        ClearLastError();
        if TryGlobalLabel() then
            Error('not raised');
        if GetLastErrorText(true) <> 'Global label message' then
            Error('true form: %1', GetLastErrorText(true));
    end;

    [Test]
    procedure RecordField_StaysRefused()
    begin
        ClearLastError();
        if TryRecordField() then
            Error('not raised');
        if GetLastErrorText(true) <> 'Use ERROR with a text constant to improve telemetry details' then
            Error('true form: %1', GetLastErrorText(true));
    end;

    [Test]
    procedure FieldErrorGlobalText_StaysRefused()
    begin
        ClearLastError();
        if TryFieldErrorGlobalText() then
            Error('not raised');
        if GetLastErrorText(true) = '' then
            Error('empty');
    end;
}
