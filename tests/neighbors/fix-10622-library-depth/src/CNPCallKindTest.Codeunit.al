// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160) and the "CNP Call" objects of ClearSharedCodeunitCallKinds.al
// Probe: which kinds of calls may stand between a [Test] method and the library that runs the holder of a never-called
// register, one kind per cell (see ClearSharedCodeunitCallKinds.al). Every cell runs its path twice: mode 1, the owner writes
// Cnt 21 right after its ClearAll; mode 2, the owner runs the register right after its ClearAll and the library runs it again.
// Readings as in "CNP Path Test" (88422): owner, end, after, second, cleared, entries. al-runner issues 10622 and 11337.
// local object: the test commits, and the calls under test are those of the objects of ClearSharedCodeunitCallKinds.al.
// BC versions: 27, 28, 29
codeunit 84857 "CNP Call Check"
{
    procedure Start(Mode: Integer; ArmedName: Text)
    var
        Entry: Record "CNC Reg Entry";
        Journal: Record "CNP Call Journal";
        Row: Record "CNP Call Trigger";
        Impl: Codeunit "CNC I";
        Spy: Codeunit "CNP Call Spy";
        Switch: Codeunit "CNP Call Switch";
        UomMgt: Codeunit "CNC U";
    begin
        Switch.Arm('');
        Entry.DeleteAll();
        if Mode = 2 then begin
            Entry."No." := 4;
            Entry.Runs := 0;
            Entry.Insert();
        end;
        Journal.DeleteAll();
        Journal."No." := 1;
        Journal.Insert();
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
        UomMgt.Set(280);
        Impl.SetFlag(true);
        Spy.Reset(Mode);
        Commit();
        Switch.Arm(ArmedName);
    end;

    procedure ObserveWrite(var Observer: Codeunit "Probe Observer")
    begin
        Observe(Observer, 'write', 'result,owner,end,after,cleared');
        Observer.Expect('write result', 'true');
        Observer.Expect('write owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('write end', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('write after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('write cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('write entries', 'entries[]');
    end;

    procedure ObserveRun(var Observer: Codeunit "Probe Observer")
    begin
        ExpectRun(Observer);
        Observer.Expect('run entries', 'entries[4:0;5:1;6:1;]');
    end;

    procedure ObserveRunAfterError(var Observer: Codeunit "Probe Observer")
    // The error rolls back the library's own run of the register, which no Commit followed.
    begin
        ExpectRun(Observer);
        Observer.Expect('run entries', 'entries[4:0;5:1;]');
    end;

    procedure ObserveError(var Observer: Codeunit "Probe Observer"; Mode: Integer)
    var
        Name: Text;
    begin
        Name := StrSubstNo('error %1', Mode);
        Observer.Observe(Name, GetLastErrorText());
        Observer.Expect(Name, 'after the holder');
        ClearLastError();
    end;

    local procedure ExpectRun(var Observer: Codeunit "Probe Observer")
    begin
        Observe(Observer, 'run', 'result,owner,end,after,second,cleared');
        Observer.Expect('run result', 'true');
        Observer.Expect('run owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('run end', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('run after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('run second', 'reg[6,1,7,,,1,reg label,reg plain,true]');
        Observer.Expect('run cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
    end;

    local procedure Observe(var Observer: Codeunit "Probe Observer"; Step: Text; Names: Text)
    var
        Entry: Record "CNC Reg Entry";
        Spy: Codeunit "CNP Call Spy";
        Name: Text;
        Result: Text;
    begin
        foreach Name in Names.Split(',') do
            Observer.Observe(Step + ' ' + Name, Spy.View(Name));
        if Entry.FindSet() then
            repeat
                Result += StrSubstNo('%1:%2;', Entry."No.", Entry.Runs);
            until Entry.Next() = 0;
        Observer.Observe(Step + ' entries', 'entries[' + Result + ']');
    end;
}

codeunit 84855 "CNP Call Kind Test"
{
    Subtype = Test;

    [Test]
    procedure TableProcedure_Stored()
    // CLAIM: a table procedure on a stored record calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Journal: Record "CNP Call Journal";
    begin
        Check.Start(1, '');
        Journal.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Journal.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TableProcedure_Temporary()
    // CLAIM: a table procedure on a temporary record calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Journal: Record "CNP Call Journal" temporary;
    begin
        Check.Start(1, '');
        Journal.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Journal.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TableExtProcedure_Stored()
    // CLAIM: a table extension procedure on a stored record calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Argument: Record "CNP Call Argument";
    begin
        Check.Start(1, '');
        Argument.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Argument.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TableExtLocalInterface_Stored()
    // CLAIM: a table extension procedure on a stored record calls a codeunit through a local interface variable, which calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Argument: Record "CNP Call Argument";
    begin
        Check.Start(1, '');
        Argument.PostPickThroughLocalInterface();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Argument.PostPickThroughLocalInterface();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TableExtGlobalInterface_Stored()
    // CLAIM: a table extension procedure on a stored record sets an interface variable that is a global of the table extension and calls a codeunit through it, which calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Argument: Record "CNP Call Argument";
    begin
        Check.Start(1, '');
        Argument.PostPickThroughGlobalInterface();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Argument.PostPickThroughGlobalInterface();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TableExtProcedure_Temporary()
    // CLAIM: a table extension procedure on a temporary record calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Argument: Record "CNP Call Argument" temporary;
    begin
        Check.Start(1, '');
        Argument.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Argument.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TableExtLocalInterface_Temporary()
    // CLAIM: a table extension procedure on a temporary record calls a codeunit through a local interface variable, which calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Argument: Record "CNP Call Argument" temporary;
    begin
        Check.Start(1, '');
        Argument.PostPickThroughLocalInterface();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Argument.PostPickThroughLocalInterface();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TableExtGlobalInterface_Temporary()
    // CLAIM: a table extension procedure on a temporary record sets an interface variable that is a global of the table extension and calls a codeunit through it, which calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Argument: Record "CNP Call Argument" temporary;
    begin
        Check.Start(1, '');
        Argument.PostPickThroughGlobalInterface();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Argument.PostPickThroughGlobalInterface();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PageProcedure()
    // CLAIM: a page procedure calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: Page "CNP Call Page";
    begin
        Check.Start(1, '');
        Target.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Target.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PageExtProcedure()
    // CLAIM: a page extension procedure calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: Page "CNP Call Page";
    begin
        Check.Start(1, '');
        Target.PostPickFromExt();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Target.PostPickFromExt();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure ReportProcedure()
    // CLAIM: a report procedure calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: Report "CNP Call Report";
    begin
        Check.Start(1, '');
        Target.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Target.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure ReportExtProcedure()
    // CLAIM: a report extension procedure calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: Report "CNP Call Report";
    begin
        Check.Start(1, '');
        Target.PostPickFromExt();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Target.PostPickFromExt();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure XmlPortProcedure()
    // CLAIM: an xmlport procedure calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: XmlPort "CNP Call XmlPort";
    begin
        Check.Start(1, '');
        Target.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Target.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure QueryProcedure()
    // CLAIM: a query procedure calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: Query "CNP Call Query";
    begin
        Check.Start(1, '');
        Target.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Target.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure SingleInstanceCodeunit()
    // CLAIM: a procedure of a SingleInstance codeunit calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: Codeunit "CNP Call Single";
    begin
        Check.Start(1, '');
        Target.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Target.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TableNoCodeunit()
    // CLAIM: a procedure of a codeunit with a TableNo calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: Codeunit "CNP Call TableNo";
    begin
        Check.Start(1, '');
        Target.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Target.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure NormalCodeunit()
    // CLAIM: a procedure of a codeunit with Subtype Normal calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: Codeunit "CNP Call Normal";
    begin
        Check.Start(1, '');
        Target.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Target.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure OtherTestCodeunit()
    // CLAIM: a public procedure of another test codeunit calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: Codeunit "CNP Call Open Test";
    begin
        Check.Start(1, '');
        Target.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Target.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure CodeunitCollectingErrors()
    // CLAIM: a procedure with ErrorBehavior Collect calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: Codeunit "CNP Call Relay";
    begin
        Check.Start(1, '');
        Target.PostPickCollecting();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Target.PostPickCollecting();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure InterfaceVariable()
    // CLAIM: the test calls a codeunit through a local interface variable, which calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Relay: Codeunit "CNP Call Relay";
        Poster: Interface "CNP Call Poster";
    begin
        Check.Start(1, '');
        Poster := Relay;
        Poster.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Poster := Relay;
        Poster.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure InterfaceEnumValue()
    // CLAIM: the test calls the codeunit that an enum value implements an interface with, which calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Poster: Interface "CNP Call Poster";
    begin
        Check.Start(1, '');
        Poster := Enum::"CNP Call Posters"::Relay;
        Poster.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Poster := Enum::"CNP Call Posters"::Relay;
        Poster.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure LibraryGlobalHolder()
    // CLAIM: the library holds the holder in a global and runs it by a Run whose result it uses; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: Codeunit "CNP Call Library Global";
    begin
        Check.Start(1, '');
        Target.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Target.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure AssertErrorLibrary()
    // CLAIM: asserterror calls the library, which raises an error after the holder has run; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Library: Codeunit "CNP Call Library";
    begin
        Check.Start(1, '');
        asserterror Library.PostPickThenError();
        Check.ObserveError(Observer, 1);
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        asserterror Library.PostPickThenError();
        Check.ObserveError(Observer, 2);
        Check.ObserveRunAfterError(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure Chain_Stored()
    // CLAIM: the full chain: a table extension procedure on a stored record sets a global interface variable, a codeunit is called through it, a table procedure calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Argument: Record "CNP Call Argument";
    begin
        Check.Start(1, '');
        Argument.PostChain();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Argument.PostChain();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure Chain_AssertError_Stored()
    // CLAIM: the full chain: a table extension procedure on a stored record sets a global interface variable, a codeunit is called through it, a table procedure calls the library; asserterror calls the chain, which raises an error after the holder has run; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Argument: Record "CNP Call Argument";
    begin
        Check.Start(1, '');
        asserterror Argument.PostChainThenError();
        Check.ObserveError(Observer, 1);
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        asserterror Argument.PostChainThenError();
        Check.ObserveError(Observer, 2);
        Check.ObserveRunAfterError(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure Chain_Temporary()
    // CLAIM: the full chain: a table extension procedure on a temporary record sets a global interface variable, a codeunit is called through it, a table procedure calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Argument: Record "CNP Call Argument" temporary;
    begin
        Check.Start(1, '');
        Argument.PostChain();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Argument.PostChain();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure Chain_AssertError_Temporary()
    // CLAIM: the full chain: a table extension procedure on a temporary record sets a global interface variable, a codeunit is called through it, a table procedure calls the library; asserterror calls the chain, which raises an error after the holder has run; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Argument: Record "CNP Call Argument" temporary;
    begin
        Check.Start(1, '');
        asserterror Argument.PostChainThenError();
        Check.ObserveError(Observer, 1);
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        asserterror Argument.PostChainThenError();
        Check.ObserveError(Observer, 2);
        Check.ObserveRunAfterError(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure OnRunStatement()
    // CLAIM: the OnRun of a codeunit, run by Run, calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Runner: Codeunit "CNP Call Run";
    begin
        Check.Start(1, '');
        Runner.Run();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Runner.Run();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure OnRunGuarded()
    // CLAIM: the OnRun of a codeunit, run by a Run whose result is used, calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Runner: Codeunit "CNP Call Run";
    begin
        Check.Start(1, '');
        if not Runner.Run() then
            Error(GetLastErrorText());
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        if not Runner.Run() then
            Error(GetLastErrorText());
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure OnRunById()
    // CLAIM: the OnRun of a codeunit, run by Codeunit.Run, calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
    begin
        Check.Start(1, '');
        Codeunit.Run(Codeunit::"CNP Call Run");
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Codeunit.Run(Codeunit::"CNP Call Run");
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure OnRunByIdGuarded()
    // CLAIM: the OnRun of a codeunit, run by a Codeunit.Run whose result is used, calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
    begin
        Check.Start(1, '');
        if not Codeunit.Run(Codeunit::"CNP Call Run") then
            Error(GetLastErrorText());
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        if not Codeunit.Run(Codeunit::"CNP Call Run") then
            Error(GetLastErrorText());
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure OnRunTableNo()
    // CLAIM: the OnRun of a codeunit with a TableNo calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Row: Record "CKK Row" temporary;
        Runner: Codeunit "CNP Call TableNo";
    begin
        Check.Start(1, '');
        Runner.Run(Row);
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Runner.Run(Row);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TableOnInsert_Stored()
    // CLAIM: the OnInsert trigger of a table on a stored record calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Row: Record "CNP Call Trigger";
    begin
        Check.Start(1, 'OnInsert');
        Row.Init();
        Row."No." := 2;
        Row.Insert(true);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'OnInsert');
        Row.Init();
        Row."No." := 2;
        Row.Insert(true);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure FieldOnValidate_Stored()
    // CLAIM: the OnValidate trigger of a field on a stored record calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Row: Record "CNP Call Trigger";
    begin
        Check.Start(1, 'FieldOnValidate');
        Row.Validate(Txt, 'a');
        Check.ObserveWrite(Observer);
        Check.Start(2, 'FieldOnValidate');
        Row.Validate(Txt, 'a');
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TableOnInsert_Temporary()
    // CLAIM: the OnInsert trigger of a table on a temporary record calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Row: Record "CNP Call Trigger" temporary;
    begin
        Check.Start(1, 'OnInsert');
        Row.DeleteAll();
        Row.Init();
        Row."No." := 2;
        Row.Insert(true);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'OnInsert');
        Row.DeleteAll();
        Row.Init();
        Row."No." := 2;
        Row.Insert(true);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure FieldOnValidate_Temporary()
    // CLAIM: the OnValidate trigger of a field on a temporary record calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Row: Record "CNP Call Trigger" temporary;
    begin
        Check.Start(1, 'FieldOnValidate');
        Row.Validate(Txt, 'a');
        Check.ObserveWrite(Observer);
        Check.Start(2, 'FieldOnValidate');
        Row.Validate(Txt, 'a');
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TableOnModify()
    // CLAIM: the OnModify trigger of a table calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Row: Record "CNP Call Trigger";
    begin
        Check.Start(1, 'OnModify');
        Row.Get(1);
        Row.Modify(true);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'OnModify');
        Row.Get(1);
        Row.Modify(true);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TableOnDelete()
    // CLAIM: the OnDelete trigger of a table calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Row: Record "CNP Call Trigger";
    begin
        Check.Start(1, 'OnDelete');
        Row.Get(1);
        Row.Delete(true);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'OnDelete');
        Row.Get(1);
        Row.Delete(true);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TableOnRename()
    // CLAIM: the OnRename trigger of a table calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Row: Record "CNP Call Trigger";
    begin
        Check.Start(1, 'OnRename');
        Row.Get(1);
        Row.Rename(3);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'OnRename');
        Row.Get(1);
        Row.Rename(3);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TableExtOnAfterInsert()
    // CLAIM: the OnAfterInsert trigger of a table extension calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Row: Record "CNP Call Trigger";
    begin
        Check.Start(1, 'ExtOnAfterInsert');
        Row.Init();
        Row."No." := 2;
        Row.Insert(true);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'ExtOnAfterInsert');
        Row.Init();
        Row."No." := 2;
        Row.Insert(true);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TableExtOnAfterValidate()
    // CLAIM: the OnAfterValidate trigger of a table extension calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Row: Record "CNP Call Trigger";
    begin
        Check.Start(1, 'ExtOnAfterValidate');
        Row.Validate(Txt, 'a');
        Check.ObserveWrite(Observer);
        Check.Start(2, 'ExtOnAfterValidate');
        Row.Validate(Txt, 'a');
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure SubscriberIntegrationEvent()
    // CLAIM: a subscriber of an integration event calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Publisher: Codeunit "CNP Call Publisher";
    begin
        Check.Start(1, 'OnIntegration');
        Publisher.RaiseIntegration();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'OnIntegration');
        Publisher.RaiseIntegration();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure SubscriberBusinessEvent()
    // CLAIM: a subscriber of a business event calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Publisher: Codeunit "CNP Call Publisher";
    begin
        Check.Start(1, 'OnBusiness');
        Publisher.RaiseBusiness();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'OnBusiness');
        Publisher.RaiseBusiness();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure SubscriberInternalEvent()
    // CLAIM: a subscriber of an internal event calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Publisher: Codeunit "CNP Call Publisher";
    begin
        Check.Start(1, 'OnInternal');
        Publisher.RaiseInternal();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'OnInternal');
        Publisher.RaiseInternal();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure SubscriberIsolatedEvent()
    // CLAIM: a subscriber of an isolated integration event calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Publisher: Codeunit "CNP Call Publisher";
    begin
        Check.Start(1, 'OnIsolated');
        Publisher.RaiseIsolated();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'OnIsolated');
        Publisher.RaiseIsolated();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure SubscriberManualBinding()
    // CLAIM: a manually bound subscriber calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Publisher: Codeunit "CNP Call Publisher";
        Subscriber: Codeunit "CNP Call Manual Sub";
    begin
        Check.Start(1, 'OnIntegrationManual');
        BindSubscription(Subscriber);
        Publisher.RaiseIntegration();
        UnbindSubscription(Subscriber);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'OnIntegrationManual');
        BindSubscription(Subscriber);
        Publisher.RaiseIntegration();
        UnbindSubscription(Subscriber);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure SubscriberTableInsertEvent()
    // CLAIM: a subscriber of the OnAfterInsertEvent of a table calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Row: Record "CNP Call Trigger";
    begin
        Check.Start(1, 'OnAfterInsertEvent');
        Row.Init();
        Row."No." := 2;
        Row.Insert(true);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'OnAfterInsertEvent');
        Row.Init();
        Row."No." := 2;
        Row.Insert(true);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure SubscriberFieldValidateEvent()
    // CLAIM: a subscriber of the OnAfterValidateEvent of a field calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Row: Record "CNP Call Trigger";
    begin
        Check.Start(1, 'OnAfterValidateEvent');
        Row.Validate(Txt, 'a');
        Check.ObserveWrite(Observer);
        Check.Start(2, 'OnAfterValidateEvent');
        Row.Validate(Txt, 'a');
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;
}

codeunit 84856 "CNP Call Open Test"
{
    Subtype = Test;

    [Test]
    procedure PageOnInit()
    // CLAIM: the OnInit trigger of a page opened by a TestPage calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Page";
    begin
        Check.Start(1, 'PageOnInit');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PageOnInit');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PageOnOpenPage()
    // CLAIM: the OnOpenPage trigger of a page opened by a TestPage calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Page";
    begin
        Check.Start(1, 'PageOnOpenPage');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PageOnOpenPage');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PageExtOnOpenPage()
    // CLAIM: the OnOpenPage trigger of a page extension calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Page";
    begin
        Check.Start(1, 'PageExtOnOpenPage');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PageExtOnOpenPage');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure SubscriberPageOpenEvent()
    // CLAIM: a subscriber of the OnOpenPageEvent of a page calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Page";
    begin
        Check.Start(1, 'OnOpenPageEvent');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'OnOpenPageEvent');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PageOnAfterGetRecord()
    // CLAIM: the OnAfterGetRecord trigger of a page calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Page";
    begin
        Check.Start(1, 'PageOnAfterGetRecord');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PageOnAfterGetRecord');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PageOnClosePage()
    // CLAIM: the OnClosePage trigger of a page calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Page";
    begin
        Check.Start(1, 'PageOnClosePage');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PageOnClosePage');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PageOnAction()
    // CLAIM: the OnAction trigger of a page action calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Page";
    begin
        Check.Start(1, 'PageOnAction');
        Target.OpenEdit();
        Target.PostNow.Invoke();
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PageOnAction');
        Target.OpenEdit();
        Target.PostNow.Invoke();
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PageExtOnAction()
    // CLAIM: the OnAction trigger of a page extension action calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Page";
    begin
        Check.Start(1, 'PageExtOnAction');
        Target.OpenEdit();
        Target.PostFromExt.Invoke();
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PageExtOnAction');
        Target.OpenEdit();
        Target.PostFromExt.Invoke();
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PageOnValidate()
    // CLAIM: the OnValidate trigger of a page field calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Page";
    begin
        Check.Start(1, 'PageOnValidate');
        Target.OpenEdit();
        Target.Txt.SetValue('a');
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PageOnValidate');
        Target.OpenEdit();
        Target.Txt.SetValue('a');
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PageOnDrillDown()
    // CLAIM: the OnDrillDown trigger of a page field calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Page";
    begin
        Check.Start(1, 'PageOnDrillDown');
        Target.OpenEdit();
        Target.Txt.DrillDown();
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PageOnDrillDown');
        Target.OpenEdit();
        Target.Txt.DrillDown();
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PageOnModifyRecord()
    // CLAIM: the OnModifyRecord trigger of a page calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Page";
    begin
        Check.Start(1, 'PageOnModifyRecord');
        Target.OpenEdit();
        Target.Txt.SetValue('a');
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PageOnModifyRecord');
        Target.OpenEdit();
        Target.Txt.SetValue('a');
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('CloseModalPage')]
    procedure PageRunModalOnOpenPage()
    // CLAIM: the OnOpenPage trigger of a page opened by RunModal calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
    begin
        Check.Start(1, 'PageOnOpenPage');
        Page.RunModal(Page::"CNP Call Page");
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PageOnOpenPage');
        Page.RunModal(Page::"CNP Call Page");
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PostingModalPage')]
    procedure ModalPageHandler()
    // CLAIM: a [ModalPageHandler] calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
    begin
        Check.Start(1, '');
        Page.RunModal(Page::"CNP Call Page");
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Page.RunModal(Page::"CNP Call Page");
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PostingPage')]
    procedure PageHandler()
    // CLAIM: a [PageHandler] calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
    begin
        Check.Start(1, '');
        Page.Run(Page::"CNP Call Page");
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Page.Run(Page::"CNP Call Page");
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PostingStrMenu')]
    procedure StrMenuHandler()
    // CLAIM: a [StrMenuHandler] calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
    begin
        Check.Start(1, '');
        if StrMenu('a,b') <> 1 then
            Error('no choice');
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        if StrMenu('a,b') <> 1 then
            Error('no choice');
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PostingRequestPage')]
    procedure RequestPageHandler()
    // CLAIM: a [RequestPageHandler] calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
    begin
        Check.Start(1, '');
        Report.Run(Report::"CNP Call Report");
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Report.Run(Report::"CNP Call Report");
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PostingReport')]
    procedure ReportHandler()
    // CLAIM: a [ReportHandler] calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
    begin
        Check.Start(1, '');
        Report.Run(Report::"CNP Call Report");
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Report.Run(Report::"CNP Call Report");
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PostingNotification')]
    procedure SendNotificationHandler()
    // CLAIM: a [SendNotificationHandler] calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Note: Notification;
    begin
        Check.Start(1, '');
        Note.Message('a');
        Note.Send();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Note.Message('a');
        Note.Send();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PostingHyperlink')]
    procedure HyperlinkHandler()
    // CLAIM: a [HyperlinkHandler] calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
    begin
        Check.Start(1, '');
        Hyperlink('https://example.com');
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Hyperlink('https://example.com');
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure ReportOnPreReport()
    // CLAIM: the OnPreReport trigger of a report calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
    begin
        Check.Start(1, 'ReportOnPreReport');
        Report.Run(Report::"CNP Call Report", false);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'ReportOnPreReport');
        Report.Run(Report::"CNP Call Report", false);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure ReportExtOnPreReport()
    // CLAIM: the OnPreReport trigger of a report extension calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
    begin
        Check.Start(1, 'ReportExtOnPreReport');
        Report.Run(Report::"CNP Call Report", false);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'ReportExtOnPreReport');
        Report.Run(Report::"CNP Call Report", false);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure ReportOnAfterGetRecord()
    // CLAIM: the OnAfterGetRecord trigger of a report data item calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
    begin
        Check.Start(1, 'ReportOnAfterGetRecord');
        Report.Run(Report::"CNP Call Report", false);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'ReportOnAfterGetRecord');
        Report.Run(Report::"CNP Call Report", false);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure XmlPortOnPreXmlPort()
    // CLAIM: the OnPreXmlPort trigger of an xmlport calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Data: Record "CNP Call Journal" temporary;
        Stream: OutStream;
    begin
        Check.Start(1, 'XmlPortOnPreXmlPort');
        Data.Data.CreateOutStream(Stream);
        XmlPort.Export(XmlPort::"CNP Call XmlPort", Stream);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'XmlPortOnPreXmlPort');
        Data.Data.CreateOutStream(Stream);
        XmlPort.Export(XmlPort::"CNP Call XmlPort", Stream);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure XmlPortOnAfterGetRecord()
    // CLAIM: the OnAfterGetRecord trigger of an xmlport table element calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Data: Record "CNP Call Journal" temporary;
        Stream: OutStream;
    begin
        Check.Start(1, 'XmlPortOnAfterGetRecord');
        Data.Data.CreateOutStream(Stream);
        XmlPort.Export(XmlPort::"CNP Call XmlPort", Stream);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'XmlPortOnAfterGetRecord');
        Data.Data.CreateOutStream(Stream);
        XmlPort.Export(XmlPort::"CNP Call XmlPort", Stream);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure QueryOnBeforeOpen()
    // CLAIM: the OnBeforeOpen trigger of a query calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: Query "CNP Call Query";
    begin
        Check.Start(1, 'QueryOnBeforeOpen');
        Target.Open();
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'QueryOnBeforeOpen');
        Target.Open();
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure CloseModalPage(var Target: TestPage "CNP Call Page")
    begin
        Target.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure PostingModalPage(var Target: TestPage "CNP Call Page")
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
        Target.OK().Invoke();
    end;

    [PageHandler]
    procedure PostingPage(var Target: TestPage "CNP Call Page")
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
        Target.Close();
    end;

    [StrMenuHandler]
    procedure PostingStrMenu(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
        Choice := 1;
    end;

    [RequestPageHandler]
    procedure PostingRequestPage(var Target: TestRequestPage "CNP Call Report")
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
        Target.OK().Invoke();
    end;

    [ReportHandler]
    procedure PostingReport(var Target: Report "CNP Call Report")
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;

    [SendNotificationHandler]
    procedure PostingNotification(var Note: Notification): Boolean
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;

    [HyperlinkHandler]
    procedure PostingHyperlink(Address: Text[1024])
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;

    procedure PostPick()
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
    end;
}
