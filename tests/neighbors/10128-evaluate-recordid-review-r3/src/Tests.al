// TestPermissions = Disabled, the shape corpus PR 1906 measures.
codeunit 51344 "NB10128R3 Caller"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure DoGetLocal(var RR: RecordRef; R: RecordId)
    begin
        RR.Get(R);
    end;

    [TryFunction]
    local procedure TryGet(var RR: RecordRef; R: RecordId)
    begin
        RR.Get(R);
    end;

    [Test]
    procedure InTest_Open_TextCaller()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        RR.Open(Database::"NB10128R3 Tab");
        asserterror RR.Get(R);
        L.ExpectCaller('Test Runner - Mgt');
    end;

    [Test]
    procedure InTest_Unopened_TextCaller()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        asserterror RR.Get(R);
        L.ExpectCaller('Test Runner - Mgt');
    end;

    [Test]
    procedure InTest_Blank_TextCaller()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
    begin
        RR.Open(Database::"NB10128R3 Tab");
        asserterror RR.Get(R);
        L.ExpectCaller('Test Runner - Mgt');
    end;

    [Test]
    procedure InProc_Open_TextCaller()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        RR.Open(Database::"NB10128R3 Tab");
        asserterror DoGetLocal(RR, R);
        L.ExpectCaller('NB10128R3 Caller');
    end;

    [Test]
    procedure OtherCu_Open_TextCaller()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        RR.Open(Database::"NB10128R3 Tab");
        asserterror L.DoGet(RR, R);
        L.ExpectCaller('NB10128R3 Caller');
    end;

    [Test]
    procedure CodeunitRun_Open_TextCaller()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
        Runner: Codeunit "NB10128R3 Run";
    begin
        Evaluate(R, '98765');
        Runner.SetUp(R, true);
        if Runner.Run() then
            Error('ran');
        L.ExpectCaller('NB10128R3 Caller');
    end;

    [Test]
    procedure TryFunction_Open_TextCaller()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        RR.Open(Database::"NB10128R3 Tab");
        if TryGet(RR, R) then
            Error('no error');
        L.ExpectCaller('NB10128R3 Caller');
    end;

    [Test]
    procedure Subscriber_Open_TextCaller()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        RR.Open(Database::"NB10128R3 Tab");
        asserterror L.RaiseEvent(RR, R);
        L.ExpectCaller('NB10128R3 Caller');
    end;

    [Test]
    procedure Subscriber_Unopened_TextCaller()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        asserterror L.RaiseEvent(RR, R);
        L.ExpectCaller('NB10128R3 Caller');
    end;

    [Test]
    procedure InTest_Open_ErrorObject()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        RR.Open(Database::"NB10128R3 Tab");
        asserterror RR.Get(R);
        L.ExpectErrorObject();
    end;

    [Test]
    procedure InTest_Blank_ErrorObject()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
    begin
        asserterror RR.Get(R);
        L.ExpectErrorObject();
    end;

    [Test]
    procedure InTest_Format_ErrorObject()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        asserterror RR.Get(R);
        if L.FormatErrorObject() = '' then
            Error('empty');
    end;
}

// TestPermissions not set (Restrictive): not measured, main's answer.
codeunit 51345 "NB10128R3 Restr"
{
    Subtype = Test;

    [Test]
    procedure InTest_Open_TextCaller()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        RR.Open(Database::"NB10128R3 Tab");
        asserterror RR.Get(R);
        L.ExpectCaller('Test Runner - Mgt');
    end;

    [Test]
    procedure InTest_Unopened_TextCaller()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        asserterror RR.Get(R);
        L.ExpectCaller('Test Runner - Mgt');
    end;

    [Test]
    procedure OtherCu_Open_TextCaller()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        RR.Open(Database::"NB10128R3 Tab");
        asserterror L.DoGet(RR, R);
        L.ExpectCaller('NB10128R3 Restr');
    end;

    [Test]
    procedure InTest_Unopened_ErrorObject()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        asserterror RR.Get(R);
        L.ExpectErrorObject();
    end;
}

// A TestPermissions attribute on the test method: not measured, main's answer.
codeunit 51346 "NB10128R3 MethodPerm"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [TestPermissions(TestPermissions::Restrictive)]
    procedure InTest_Open_TextCaller()
    var
        L: Codeunit "NB10128R3 Lib";
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        RR.Open(Database::"NB10128R3 Tab");
        asserterror RR.Get(R);
        L.ExpectCaller('Test Runner - Mgt');
    end;
}
