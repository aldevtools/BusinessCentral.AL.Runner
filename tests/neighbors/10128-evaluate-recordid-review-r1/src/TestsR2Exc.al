// Review round 2, H5: GetLastErrorObject after RecordRef.Get of a RecordId of no table (corpus PR 1877,
// RecordRefGetNoTableErrorObject.al). Main refuses each read: each test is a codeunit of its own, so it marks no other test.
codeunit 51329 "NB10128R R2 Exc"
{
    procedure Crlf(): Text
    var
        T: Text[2];
    begin
        T[1] := 13;
        T[2] := 10;
        exit(T);
    end;

    procedure AppText(N: Text): Text
    begin
        exit(Crlf() + '      The metadata object Table ' + N + ' was not found.' + Crlf() +
            '      The application might be incompatible with the current compiler. Please unpublish the application that contains the application object Table ' + N + ' and republish it. ' + Crlf() +
            '      Or, run a technical upgrade of the application database with the ''Force'' flag set.' + Crlf() + '    ');
    end;

    procedure SysText(N: Text): Text
    begin
        exit(Crlf() + '      The system metadata object Table ' + N + ' was not found.' + Crlf() +
            '      Your database is older than what the system application compiled with the current compiler supports.' + Crlf() +
            '      Please trigger a technical upgrade of the application database with the ''Force'' flag set.' + Crlf() + '    ');
    end;

    procedure Expect(Actual: Text; Wanted: Text)
    begin
        if Actual <> Wanted then
            Error('got <%1>, wanted <%2>', Actual, Wanted);
    end;

    procedure ClassOf(): Text
    var
        Ex: DotNet NB10128RExc;
    begin
        Ex := GetLastErrorObject();
        exit(Ex.GetType().FullName);
    end;

    procedure MessageOf(): Text
    var
        Ex: DotNet NB10128RExc;
    begin
        Ex := GetLastErrorObject();
        exit(Ex.Message);
    end;

    [TryFunction]
    procedure TryGet(var RR: RecordRef; R: RecordId; var Found: Boolean)
    begin
        Found := RR.Get(R);
    end;

    procedure GetInProc(var RR: RecordRef; R: RecordId): Boolean
    begin
        exit(RR.Get(R));
    end;
}

codeunit 51330 "NB10128R R2 Exc 1"
{
    Subtype = Test;

    [Test]
    procedure RecRefGet_Used_InTest_Unopened_ErrorObject()
    var
        X: Codeunit "NB10128R R2 Exc";
        R: RecordId;
        RR: RecordRef;
        Ex: DotNet NB10128RExc;
        Found: Boolean;
    begin
        Evaluate(R, '98765');
        Found := RR.Get(R);
        X.Expect(X.ClassOf(), 'Microsoft.Dynamics.Nav.Types.NavMetadataNotFoundException');
        X.Expect(X.MessageOf(), X.AppText('98765'));
    end;
}

codeunit 51331 "NB10128R R2 Exc 2"
{
    Subtype = Test;

    [Test]
    procedure RecRefGet_Used_InTest_Open_ErrorObject()
    var
        X: Codeunit "NB10128R R2 Exc";
        R: RecordId;
        RR: RecordRef;
        Ex: DotNet NB10128RExc;
        Found: Boolean;
    begin
        Evaluate(R, '98765');
        RR.Open(Database::"NB10128R Int");
        Found := RR.Get(R);
        X.Expect(X.ClassOf(), 'Microsoft.Dynamics.Nav.Types.NavMetadataNotFoundException');
        X.Expect(X.MessageOf(), X.AppText('98765'));
    end;
}

codeunit 51332 "NB10128R R2 Exc 3"
{
    Subtype = Test;

    [Test]
    procedure RecRefGet_Used_InTry_System_ErrorObject()
    var
        X: Codeunit "NB10128R R2 Exc";
        R: RecordId;
        RR: RecordRef;
        Ex: DotNet NB10128RExc;
        Found: Boolean;
    begin
        Evaluate(R, '2000000000');
        if X.TryGet(RR, R, Found) then;
        X.Expect(X.ClassOf(), 'Microsoft.Dynamics.Nav.Types.NavMetadataNotFoundException');
        X.Expect(X.MessageOf(), X.SysText('2000000000'));
    end;
}

codeunit 51333 "NB10128R R2 Exc 4"
{
    Subtype = Test;

    [Test]
    procedure RecRefGet_Used_InProc_ErrorObject()
    var
        X: Codeunit "NB10128R R2 Exc";
        R: RecordId;
        RR: RecordRef;
        Ex: DotNet NB10128RExc;
        Found: Boolean;
    begin
        Evaluate(R, '98765');
        Found := X.GetInProc(RR, R);
        X.Expect(X.ClassOf(), 'Microsoft.Dynamics.Nav.Types.NavMetadataNotFoundException');
    end;
}

codeunit 51334 "NB10128R R2 Exc 5"
{
    Subtype = Test;

    [Test]
    procedure RecRefGet_Used_InnerException_ErrorObject()
    var
        X: Codeunit "NB10128R R2 Exc";
        R: RecordId;
        RR: RecordRef;
        Ex: DotNet NB10128RExc;
        Found: Boolean;
    begin
        Evaluate(R, '98765');
        Found := RR.Get(R);
        Ex := GetLastErrorObject();
        if not IsNull(Ex.InnerException) then
            Error('inner');
    end;
}

codeunit 51335 "NB10128R R2 Exc 6"
{
    Subtype = Test;

    [Test]
    procedure RecRefGet_Used_Format_ErrorObject()
    var
        X: Codeunit "NB10128R R2 Exc";
        R: RecordId;
        RR: RecordRef;
        Ex: DotNet NB10128RExc;
        Found: Boolean;
    begin
        Evaluate(R, '98765');
        Found := RR.Get(R);
        Ex := GetLastErrorObject();
        if Format(Ex) = '' then
            Error('empty');
    end;
}

codeunit 51336 "NB10128R R2 Exc 7"
{
    Subtype = Test;

    [Test]
    procedure RecRefGet_AssertError_Unopened_ErrorObject()
    var
        X: Codeunit "NB10128R R2 Exc";
        R: RecordId;
        RR: RecordRef;
        Ex: DotNet NB10128RExc;
        Found: Boolean;
    begin
        Evaluate(R, '98765');
        asserterror RR.Get(R);
        X.Expect(X.ClassOf(), 'Microsoft.Dynamics.Nav.Types.Exceptions.NavALException');
        X.Expect(X.MessageOf(), GetLastErrorText());
    end;
}

codeunit 51337 "NB10128R R2 Exc 8"
{
    Subtype = Test;

    [Test]
    procedure RecRefGet_AssertError_Open_System_ErrorObject()
    var
        X: Codeunit "NB10128R R2 Exc";
        R: RecordId;
        RR: RecordRef;
        Ex: DotNet NB10128RExc;
        Found: Boolean;
    begin
        Evaluate(R, '2000000000');
        RR.Open(Database::"NB10128R Int");
        asserterror RR.Get(R);
        X.Expect(X.ClassOf(), 'Microsoft.Dynamics.Nav.Types.Exceptions.NavALException');
        X.Expect(X.MessageOf(), GetLastErrorText());
    end;
}

codeunit 51338 "NB10128R R2 Exc 9"
{
    Subtype = Test;

    [Test]
    procedure RecRefGet_AssertError_InnerException_ErrorObject()
    var
        X: Codeunit "NB10128R R2 Exc";
        R: RecordId;
        RR: RecordRef;
        Ex: DotNet NB10128RExc;
        Found: Boolean;
    begin
        Evaluate(R, '98765');
        asserterror RR.Get(R);
        Ex := GetLastErrorObject();
        if IsNull(Ex.InnerException) then
            Error('no inner');
    end;
}

codeunit 51339 "NB10128R R2 Exc 10"
{
    Subtype = Test;

    [Test]
    procedure RecRefGet_AssertError_Blank_ErrorObject()
    var
        X: Codeunit "NB10128R R2 Exc";
        R: RecordId;
        RR: RecordRef;
        Ex: DotNet NB10128RExc;
        Found: Boolean;
    begin
        asserterror RR.Get(R);
        X.Expect(X.ClassOf(), 'Microsoft.Dynamics.Nav.Types.Exceptions.NavALException');
    end;
}
