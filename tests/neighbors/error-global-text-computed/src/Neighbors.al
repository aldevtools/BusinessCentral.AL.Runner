// Error(<variable of the object>) read with GetLastErrorText(true). Pinned: a global unbounded Text of a codeunit that states
// Subtype = Test and TestPermissions = Disabled, one argument, assigned in the body of a local TryFunction whose result the caller
// uses (corpus:"LT SN LET More Forms"/ErrorOfGlobalFieldCallAndLocalLabel_ExcludeFlag, errors/last-error/SnLastErrorTextMoreForms.al:49-104).
// Assumed (error-global-text-forms, corpus PR 2326): every other catch route, a message retained from an earlier call, any number of
// Integer, Decimal, Boolean, Date or Text substitution arguments, a bounded Text, a SingleInstance codeunit, a table (trigger or
// procedure), a page trigger and an event subscriber. Clean as on main: an empty message, a read of the false form or the code alone.
// Neighbors that keep main's refusal: a Code operand, a report trigger, a record field and FieldError of a global Text.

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

    trigger OnModify()
    begin
        TrigMsg := 'Modify trigger message';
        Error(TrigMsg);
    end;

    trigger OnDelete()
    begin
        TrigMsg := 'Delete trigger message';
        Error(TrigMsg);
    end;

    procedure RaiseInProcedure()
    begin
        TrigMsg := 'Table procedure message';
        Error(TrigMsg);
    end;
}

page 78468 "NB Card"
{
    PageType = Card;
    SourceTable = "NB Trig Row";

    layout { area(Content) { field(Name; Rec.Name) { } } }

    var
        PageMsg: Text;

    trigger OnOpenPage()
    begin
        PageMsg := 'Page trigger message';
        Error(PageMsg);
    end;
}

codeunit 78469 "NB Subscriber"
{
    EventSubscriberInstance = StaticAutomatic;

    var
        SubMsg: Text;

    [EventSubscriber(ObjectType::Table, Database::"NB Trig Row", 'OnAfterRenameEvent', '', false, false)]
    local procedure RaiseOnRename()
    begin
        SubMsg := 'Subscriber message';
        Error(SubMsg);
    end;
}

report 78470 "NB Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    var
        ReportMsg: Text;

    trigger OnPreReport()
    begin
        ReportMsg := 'Report trigger message';
        Error(ReportMsg);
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

    procedure RaiseAssignThreeArgs()
    begin
        GlobalMsg := 'Failed %1 and %2 and %3';
        Error(GlobalMsg, 7, 'x', 9);
    end;

    procedure RaiseAssignFiveMixedArgs()
    begin
        GlobalMsg := 'F %1 %2 %3 %4 %5';
        Error(GlobalMsg, 7, 'x', 1.5, 20261231D, true);
    end;

    procedure RaiseAssignTenArgs()
    begin
        GlobalMsg := 'T %1 %2 %3 %4 %5 %6 %7 %8 %9 %10';
        Error(GlobalMsg, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10);
    end;

    procedure RaiseCodeOperand()
    var
        Operand: Code[10];
    begin
        GlobalMsg := 'Code operand %1';
        Operand := 'ABC';
        Error(GlobalMsg, Operand);
    end;


    [TryFunction]
    procedure TryNoAssign()
    begin
        Error(GlobalMsg);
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
    procedure DiscardedTryFunction_OuterAsserterror()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        asserterror Lib.TryAssign();
        Expect('discarded try', 'Try message');
    end;

    [Test]
    procedure TryUsed_RetainedGlobal()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        Lib.SetUnbounded();
        if Lib.TryNoAssign() then
            Error('not raised');
        Expect('try retained', 'Retained message');
    end;

    [Test]
    procedure PinnedShape_FalseReadOnly()
    begin
        ClearLastError();
        if TryTestGlobal() then
            Error('not raised');
        if GetLastErrorText(false) <> 'Test global message' then
            Error('false form: %1', GetLastErrorText(false));
    end;

    [Test]
    procedure PinnedShape_CodeReadOnly()
    begin
        ClearLastError();
        if TryTestGlobal() then
            Error('not raised');
        if GetLastErrorCode() <> 'Dialog' then
            Error('code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure LibraryRaise_FalseReadOnly()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        asserterror Lib.RaiseAssign();
        if GetLastErrorText(false) <> 'Assigned message' then
            Error('false form: %1', GetLastErrorText(false));
    end;

    [Test]
    procedure LibraryRaise_CodeReadOnly()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        asserterror Lib.RaiseAssign();
        if GetLastErrorCode() <> 'Dialog' then
            Error('code: %1', GetLastErrorCode());
    end;

    [Test]
    procedure ThreeSubstitutionArguments()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        asserterror Lib.RaiseAssignThreeArgs();
        Expect('three arguments', 'Failed 7 and x and 9');
    end;

    [Test]
    procedure FiveMixedOperandTypes()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        asserterror Lib.RaiseAssignFiveMixedArgs();
        Expect('five mixed', 'F 7 x 1.5 12/31/26 Yes');
    end;

    [Test]
    procedure TenSubstitutionArguments()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        asserterror Lib.RaiseAssignTenArgs();
        Expect('ten arguments', 'T 1 2 3 4 5 6 7 8 9 10');
    end;

    [Test]
    procedure CodeOperand_StaysRefused()
    var
        Lib: Codeunit "NB Lib";
    begin
        ClearLastError();
        asserterror Lib.RaiseCodeOperand();
        if GetLastErrorText(true) = '' then
            Error('empty');
    end;

    [Test]
    procedure TableOnModifyTrigger()
    var
        Row: Record "NB Trig Row";
    begin
        ClearLastError();
        Row.Id := 2;
        Row.Insert(false);
        asserterror Row.Modify(true);
        Expect('table OnModify', 'Modify trigger message');
    end;

    [Test]
    procedure TableOnDeleteTrigger()
    var
        Row: Record "NB Trig Row";
    begin
        ClearLastError();
        Row.Id := 3;
        Row.Insert(false);
        asserterror Row.Delete(true);
        Expect('table OnDelete', 'Delete trigger message');
    end;

    [Test]
    procedure TableProcedure()
    var
        Row: Record "NB Trig Row";
    begin
        ClearLastError();
        asserterror Row.RaiseInProcedure();
        Expect('table procedure', 'Table procedure message');
    end;

    [Test]
    procedure PageOnOpenPageTrigger()
    var
        Card: TestPage "NB Card";
    begin
        ClearLastError();
        asserterror Card.OpenView();
        Expect('page trigger', 'Page trigger message');
    end;

    [Test]
    procedure EventSubscriber()
    var
        Row: Record "NB Trig Row";
        Sub: Codeunit "NB Subscriber";
    begin
        ClearLastError();
        Row.Id := 4;
        Row.Insert(false);
        asserterror Row.Rename(5);
        Expect('subscriber', 'Subscriber message');
    end;

    [Test]
    procedure ReportTrigger_StaysRefused()
    begin
        ClearLastError();
        asserterror Report.Run(Report::"NB Report");
        if GetLastErrorText(true) = '' then
            Error('empty');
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
