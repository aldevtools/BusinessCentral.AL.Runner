// Neighbors of the Internal ErrorInfo shapes: each property shape (Build) on each path (Raise, Try, Object, ...). A shape is "bare" when
// the correlation id has no braces, "braced" when it has them, with the line break (LF) or the backslash before it.
// Every expected value is what a local BC gives. The Changed_* tests change one after it was collected (same id: the one it had;
// Changed_Client*: collected, raised or given to TestField as a Client error, then Internal again;
// Same_*: a property written with the value it has; Restored_*: written with another value and back),
// the Before_* tests write a property twice, or raise one another way, before its first use;
// the Passed_* tests go on with the variable that was given to the collected error;
// Default_*: a property written once with the value a fresh one has; AfterRaise_*: raised, then a property written, then used again;
// Order_*: built in another way than the pinned tests do; Returned_*: a returned one in other scopes or used twice; Read_*: its other
// properties;
// EIN Kept: one kept in a global and read in a later test;
// the Held_* tests raise or collect one while the scope holds other errors.
dotnet
{
    assembly("mscorlib") { type("System.Exception"; EinExc) { } }
}

table 78660 "EIN Row"
{
    fields { field(1; "No."; Integer) { } field(2; "Text"; Text[20]) { } }
    keys { key(PK; "No.") { } }
}

codeunit 78661 "EIN Shapes"
{
    procedure Build(Kind: Integer; Collectible: Boolean): ErrorInfo
    var
        EI: ErrorInfo;
        Dim: Dictionary of [Text, Text];
    begin
        Dim.Add('k', 'v');
        case Kind of
            0:
                begin
                    EI.Message('m');
                end;
            2:
                begin
                    EI.Message('m');
                    EI.DetailedMessage('d');
                end;
            3:
                begin
                    EI.DetailedMessage('d');
                end;
            4:
                begin
                    EI.Message('m');
                    EI.DataClassification(DataClassification::SystemMetadata);
                end;
            5:
                begin
                    EI.Message('m');
                    EI.Verbosity(Verbosity::Warning);
                end;
            6:
                begin
                    EI.DataClassification(DataClassification::EndUserIdentifiableInformation);
                end;
            7:
                begin
                    EI.Message('m');
                    EI.DataClassification(DataClassification::ToBeClassified);
                    EI.Verbosity(Verbosity::Critical);
                end;
            8:
                begin
                    EI.Message('m');
                    EI.DetailedMessage('d');
                    EI.DataClassification(DataClassification::AccountData);
                end;
            9:
                begin
                    EI.Message('m');
                    EI.Title('t');
                end;
            10:
                begin
                    EI.Message('m');
                    EI.TableId(Database::"EIN Row");
                end;
            11:
                begin
                    EI.Message('m');
                    EI.Title('t');
                    EI.PageNo(22);
                end;
            12:
                begin
                    EI.Title('t');
                end;
            13:
                begin
                    EI.Message('m');
                    EI.CustomDimensions(Dim);
                end;
            14:
                begin
                    EI.Message('m');
                    EI.DetailedMessage('d');
                    EI.DataClassification(DataClassification::SystemMetadata);
                end;
        end;
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(Collectible);
        exit(EI);
    end;

    procedure Shape(T: Text): Text
    var
        P: Integer;
        Kind: Text;
        Lbl: Label 'Correlation ID: ', Locked = true;
    begin
        P := StrPos(T, Lbl);
        if P = 0 then
            exit('no id: ' + T);
        if T[P - 1] = 10 then
            Kind := 'LF '
        else
            Kind := Format(T[P - 1]) + ' ';
        if T[P + StrLen(Lbl)] = '{' then
            exit(Kind + 'braced');
        exit(Kind + 'bare');
    end;

    [TryFunction]
    procedure TryRaise(EI: ErrorInfo)
    begin
        Error(EI);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure Collect(EI: ErrorInfo): ErrorInfo
    begin
        Error(EI);
        exit(GetCollectedErrors(true).Get(1));
    end;

    // Collects EI while the scope holds a Client error for each C of Held and an Internal one for each I (T with a Title, D with
    // CustomDimensions); the last collected.
    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure CollectHeld(Held: Text; EI: ErrorInfo): ErrorInfo
    var
        Client: ErrorInfo;
        Errors: List of [ErrorInfo];
        I: Integer;
    begin
        Client.Message('client');
        Client.Collectible(true);
        for I := 1 to StrLen(Held) do
            case Held[I] of
                'C':
                    Error(Client);
                'I':
                    Error(Build(0, true));
                'T':
                    Error(Build(9, true));
                'D':
                    Error(Build(13, true));
            end;
        Error(EI);
        Errors := GetCollectedErrors(true);
        exit(Errors.Get(Errors.Count()));
    end;

    procedure IdOf(T: Text): Text
    begin
        exit(DelChr(CopyStr(T, StrPos(T, 'Correlation ID: ') + 16), '=', '{}'));
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure Leave(EI: ErrorInfo)
    begin
        Error(EI);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure CollectPassed(var EI: ErrorInfo): ErrorInfo
    begin
        Error(EI);
        exit(GetCollectedErrors(true).Get(1));
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure TestFieldPassed(var EI: ErrorInfo): ErrorInfo
    var
        Row: Record "EIN Row";
    begin
        Row.TestField("Text", EI);
        exit(GetCollectedErrors(true).Get(1));
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure RaiseInScope(var EI: ErrorInfo)
    begin
        Error(EI);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure CollectTestField(EI: ErrorInfo): ErrorInfo
    var
        Row: Record "EIN Row";
    begin
        Row.TestField("Text", EI);
        exit(GetCollectedErrors(true).Get(1));
    end;
}

codeunit 78662 "EIN Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        S: Codeunit "EIN Shapes";

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    [Test]
    procedure Fresh_Raise()
    begin
        asserterror Error(S.Build(0, false));
        Check(S.Shape(GetLastErrorText()) + '|' + Format(StrPos(GetLastErrorText(true), 'personal data removed') > 0), '\ bare|Yes');
    end;

    [Test]
    procedure Fresh_Try()
    begin
        if S.TryRaise(S.Build(0, false)) then;
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Fresh_Object()
    var
        Exc: DotNet EinExc;
    begin
        asserterror Error(S.Build(0, false));
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Fresh_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(0, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Fresh_EndOfScope()
    begin
        asserterror S.Leave(S.Build(0, true));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Fresh_RaisedAgain()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(0, true));
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Fresh_TestField()
    var
        C: ErrorInfo;
    begin
        C := S.CollectTestField(S.Build(0, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure NoMessage_Raise()
    begin
        asserterror Error(S.Build(1, false));
        Check(S.Shape(GetLastErrorText()) + '|' + Format(StrPos(GetLastErrorText(true), 'personal data removed') > 0), '\ bare|Yes');
    end;

    [Test]
    procedure NoMessage_Try()
    begin
        if S.TryRaise(S.Build(1, false)) then;
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure NoMessage_Object()
    var
        Exc: DotNet EinExc;
    begin
        asserterror Error(S.Build(1, false));
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure NoMessage_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(1, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure NoMessage_EndOfScope()
    begin
        asserterror S.Leave(S.Build(1, true));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure NoMessage_RaisedAgain()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(1, true));
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure NoMessage_TestField()
    var
        C: ErrorInfo;
    begin
        C := S.CollectTestField(S.Build(1, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure MessageAndDetail_Raise()
    begin
        asserterror Error(S.Build(2, false));
        Check(S.Shape(GetLastErrorText()) + '|' + Format(StrPos(GetLastErrorText(true), 'personal data removed') > 0), '\ bare|Yes');
    end;

    [Test]
    procedure MessageAndDetail_Try()
    begin
        if S.TryRaise(S.Build(2, false)) then;
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure MessageAndDetail_Object()
    var
        Exc: DotNet EinExc;
    begin
        asserterror Error(S.Build(2, false));
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure MessageAndDetail_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(2, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure MessageAndDetail_EndOfScope()
    begin
        asserterror S.Leave(S.Build(2, true));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure MessageAndDetail_RaisedAgain()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(2, true));
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure MessageAndDetail_TestField()
    var
        C: ErrorInfo;
    begin
        C := S.CollectTestField(S.Build(2, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure DetailOnly_Raise()
    begin
        asserterror Error(S.Build(3, false));
        Check(S.Shape(GetLastErrorText()) + '|' + Format(StrPos(GetLastErrorText(true), 'personal data removed') > 0), '\ bare|Yes');
    end;

    [Test]
    procedure DetailOnly_Try()
    begin
        if S.TryRaise(S.Build(3, false)) then;
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure DetailOnly_Object()
    var
        Exc: DotNet EinExc;
    begin
        asserterror Error(S.Build(3, false));
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure DetailOnly_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(3, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure DetailOnly_EndOfScope()
    begin
        asserterror S.Leave(S.Build(3, true));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure DetailOnly_RaisedAgain()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(3, true));
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure DetailOnly_TestField()
    var
        C: ErrorInfo;
    begin
        C := S.CollectTestField(S.Build(3, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure SystemMetadata_Raise()
    begin
        asserterror Error(S.Build(4, false));
        Check(S.Shape(GetLastErrorText()) + '|' + Format(StrPos(GetLastErrorText(true), 'personal data removed') > 0), '\ bare|Yes');
    end;

    [Test]
    procedure SystemMetadata_Try()
    begin
        if S.TryRaise(S.Build(4, false)) then;
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure SystemMetadata_Object()
    var
        Exc: DotNet EinExc;
    begin
        asserterror Error(S.Build(4, false));
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure SystemMetadata_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(4, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure SystemMetadata_EndOfScope()
    begin
        asserterror S.Leave(S.Build(4, true));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure SystemMetadata_RaisedAgain()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(4, true));
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure SystemMetadata_TestField()
    var
        C: ErrorInfo;
    begin
        C := S.CollectTestField(S.Build(4, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure VerbosityWarning_Raise()
    begin
        asserterror Error(S.Build(5, false));
        Check(S.Shape(GetLastErrorText()) + '|' + Format(StrPos(GetLastErrorText(true), 'personal data removed') > 0), '\ bare|Yes');
    end;

    [Test]
    procedure VerbosityWarning_Try()
    begin
        if S.TryRaise(S.Build(5, false)) then;
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure VerbosityWarning_Object()
    var
        Exc: DotNet EinExc;
    begin
        asserterror Error(S.Build(5, false));
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure VerbosityWarning_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(5, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure VerbosityWarning_EndOfScope()
    begin
        asserterror S.Leave(S.Build(5, true));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure VerbosityWarning_RaisedAgain()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(5, true));
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure VerbosityWarning_TestField()
    var
        C: ErrorInfo;
    begin
        C := S.CollectTestField(S.Build(5, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure EndUserIdentifiable_NoMessage_Raise()
    begin
        asserterror Error(S.Build(6, false));
        Check(S.Shape(GetLastErrorText()) + '|' + Format(StrPos(GetLastErrorText(true), 'personal data removed') > 0), '\ bare|Yes');
    end;

    [Test]
    procedure EndUserIdentifiable_NoMessage_Try()
    begin
        if S.TryRaise(S.Build(6, false)) then;
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure EndUserIdentifiable_NoMessage_Object()
    var
        Exc: DotNet EinExc;
    begin
        asserterror Error(S.Build(6, false));
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure EndUserIdentifiable_NoMessage_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(6, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure EndUserIdentifiable_NoMessage_EndOfScope()
    begin
        asserterror S.Leave(S.Build(6, true));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure EndUserIdentifiable_NoMessage_RaisedAgain()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(6, true));
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure EndUserIdentifiable_NoMessage_TestField()
    var
        C: ErrorInfo;
    begin
        C := S.CollectTestField(S.Build(6, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure ToBeClassified_Critical_Raise()
    begin
        asserterror Error(S.Build(7, false));
        Check(S.Shape(GetLastErrorText()) + '|' + Format(StrPos(GetLastErrorText(true), 'personal data removed') > 0), '\ bare|Yes');
    end;

    [Test]
    procedure ToBeClassified_Critical_Try()
    begin
        if S.TryRaise(S.Build(7, false)) then;
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure ToBeClassified_Critical_Object()
    var
        Exc: DotNet EinExc;
    begin
        asserterror Error(S.Build(7, false));
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure ToBeClassified_Critical_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(7, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure ToBeClassified_Critical_EndOfScope()
    begin
        asserterror S.Leave(S.Build(7, true));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure ToBeClassified_Critical_RaisedAgain()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(7, true));
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure ToBeClassified_Critical_TestField()
    var
        C: ErrorInfo;
    begin
        C := S.CollectTestField(S.Build(7, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AccountData_Detail_Raise()
    begin
        asserterror Error(S.Build(8, false));
        Check(S.Shape(GetLastErrorText()) + '|' + Format(StrPos(GetLastErrorText(true), 'personal data removed') > 0), '\ bare|Yes');
    end;

    [Test]
    procedure AccountData_Detail_Try()
    begin
        if S.TryRaise(S.Build(8, false)) then;
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure AccountData_Detail_Object()
    var
        Exc: DotNet EinExc;
    begin
        asserterror Error(S.Build(8, false));
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure AccountData_Detail_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(8, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AccountData_Detail_EndOfScope()
    begin
        asserterror S.Leave(S.Build(8, true));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure AccountData_Detail_RaisedAgain()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(8, true));
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure AccountData_Detail_TestField()
    var
        C: ErrorInfo;
    begin
        C := S.CollectTestField(S.Build(8, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Title_Raise()
    begin
        asserterror Error(S.Build(9, false));
        Check(S.Shape(GetLastErrorText()) + '|' + Format(StrPos(GetLastErrorText(true), 'personal data removed') > 0), '\ bare|Yes');
    end;

    [Test]
    procedure Title_Try()
    begin
        if S.TryRaise(S.Build(9, false)) then;
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Title_Object()
    var
        Exc: DotNet EinExc;
    begin
        asserterror Error(S.Build(9, false));
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Title_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(9, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Title_EndOfScope()
    begin
        asserterror S.Leave(S.Build(9, true));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Title_RaisedAgain()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(9, true));
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Title_TestField()
    var
        C: ErrorInfo;
    begin
        C := S.CollectTestField(S.Build(9, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure TableId_Raise()
    begin
        asserterror Error(S.Build(10, false));
        Check(S.Shape(GetLastErrorText()) + '|' + Format(StrPos(GetLastErrorText(true), 'personal data removed') > 0), '\ bare|Yes');
    end;

    [Test]
    procedure TableId_Try()
    begin
        if S.TryRaise(S.Build(10, false)) then;
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure TableId_Object()
    var
        Exc: DotNet EinExc;
    begin
        asserterror Error(S.Build(10, false));
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure TableId_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(10, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure TableId_EndOfScope()
    begin
        asserterror S.Leave(S.Build(10, true));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure TableId_RaisedAgain()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(10, true));
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure TableId_TestField()
    var
        C: ErrorInfo;
    begin
        C := S.CollectTestField(S.Build(10, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure TwoProperties_Raise()
    begin
        asserterror Error(S.Build(11, false));
        Check(S.Shape(GetLastErrorText()) + '|' + Format(StrPos(GetLastErrorText(true), 'personal data removed') > 0), '\ bare|Yes');
    end;

    [Test]
    procedure TwoProperties_Try()
    begin
        if S.TryRaise(S.Build(11, false)) then;
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure TwoProperties_Object()
    var
        Exc: DotNet EinExc;
    begin
        asserterror Error(S.Build(11, false));
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure TwoProperties_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(11, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure TwoProperties_EndOfScope()
    begin
        asserterror S.Leave(S.Build(11, true));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure TwoProperties_RaisedAgain()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(11, true));
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure TwoProperties_TestField()
    var
        C: ErrorInfo;
    begin
        C := S.CollectTestField(S.Build(11, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Title_NoMessage_Raise()
    begin
        asserterror Error(S.Build(12, false));
        Check(S.Shape(GetLastErrorText()) + '|' + Format(StrPos(GetLastErrorText(true), 'personal data removed') > 0), '\ bare|Yes');
    end;

    [Test]
    procedure Title_NoMessage_Try()
    begin
        if S.TryRaise(S.Build(12, false)) then;
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Title_NoMessage_Object()
    var
        Exc: DotNet EinExc;
    begin
        asserterror Error(S.Build(12, false));
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Title_NoMessage_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(12, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Title_NoMessage_EndOfScope()
    begin
        asserterror S.Leave(S.Build(12, true));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Title_NoMessage_RaisedAgain()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(12, true));
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Title_NoMessage_TestField()
    var
        C: ErrorInfo;
    begin
        C := S.CollectTestField(S.Build(12, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Dimensions_Raise()
    begin
        asserterror Error(S.Build(13, false));
        Check(S.Shape(GetLastErrorText()) + '|' + Format(StrPos(GetLastErrorText(true), 'personal data removed') > 0), '\ bare|Yes');
    end;

    [Test]
    procedure Dimensions_Try()
    begin
        if S.TryRaise(S.Build(13, false)) then;
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Dimensions_Object()
    var
        Exc: DotNet EinExc;
    begin
        asserterror Error(S.Build(13, false));
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Dimensions_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(13, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Dimensions_EndOfScope()
    begin
        asserterror S.Leave(S.Build(13, true));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Dimensions_RaisedAgain()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(13, true));
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Dimensions_TestField()
    var
        C: ErrorInfo;
    begin
        C := S.CollectTestField(S.Build(13, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure SystemMetadata_Detail_Raise()
    begin
        asserterror Error(S.Build(14, false));
        Check(S.Shape(GetLastErrorText()) + '|' + Format(StrPos(GetLastErrorText(true), 'personal data removed') > 0), '\ bare|Yes');
    end;

    [Test]
    procedure SystemMetadata_Detail_Try()
    begin
        if S.TryRaise(S.Build(14, false)) then;
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure SystemMetadata_Detail_Object()
    var
        Exc: DotNet EinExc;
    begin
        asserterror Error(S.Build(14, false));
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure SystemMetadata_Detail_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(14, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure SystemMetadata_Detail_EndOfScope()
    begin
        asserterror S.Leave(S.Build(14, true));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure SystemMetadata_Detail_RaisedAgain()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(14, true));
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure SystemMetadata_Detail_TestField()
    var
        C: ErrorInfo;
    begin
        C := S.CollectTestField(S.Build(14, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Changed_Message_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Message('x');
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Changed_Message_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Message('x');
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_Message_TestField()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Message('x');
        C := S.CollectTestField(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_Message_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Message('x');
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Changed_NoMessage_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Message('');
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Changed_NoMessage_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Message('');
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_NoMessage_TestField()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Message('');
        C := S.CollectTestField(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_NoMessage_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Message('');
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Changed_Detail_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DetailedMessage('d');
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Changed_Detail_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DetailedMessage('d');
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_Detail_TestField()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DetailedMessage('d');
        C := S.CollectTestField(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_Detail_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DetailedMessage('d');
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Changed_Verbosity_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Verbosity(Verbosity::Verbose);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Changed_Verbosity_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Verbosity(Verbosity::Verbose);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_Verbosity_TestField()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Verbosity(Verbosity::Verbose);
        C := S.CollectTestField(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_Verbosity_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Verbosity(Verbosity::Verbose);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Changed_DataClassification_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DataClassification(DataClassification::SystemMetadata);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Changed_DataClassification_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DataClassification(DataClassification::SystemMetadata);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_DataClassification_TestField()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DataClassification(DataClassification::SystemMetadata);
        C := S.CollectTestField(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_DataClassification_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DataClassification(DataClassification::SystemMetadata);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Changed_Title_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Title('t');
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Changed_Title_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Title('t');
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_Title_TestField()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Title('t');
        C := S.CollectTestField(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_Title_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Title('t');
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Changed_ByTestField_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.CollectTestField(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Changed_ByTestField_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.CollectTestField(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_ByTestField_TestField()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.CollectTestField(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C := S.CollectTestField(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_ByTestField_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.CollectTestField(S.Build(0, true));
        Id := S.IdOf(C.Message);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Held_C_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.CollectHeld('C', S.Build(0, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Held_C_Raise()
    var
        C: ErrorInfo;
    begin
        asserterror C := S.CollectHeld('C', S.Build(0, false));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Held_CC_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.CollectHeld('CC', S.Build(0, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Held_CC_Raise()
    var
        C: ErrorInfo;
    begin
        asserterror C := S.CollectHeld('CC', S.Build(0, false));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Held_I_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.CollectHeld('I', S.Build(0, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Held_I_Raise()
    var
        C: ErrorInfo;
    begin
        asserterror C := S.CollectHeld('I', S.Build(0, false));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Held_CI_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.CollectHeld('CI', S.Build(0, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Held_CI_Raise()
    var
        C: ErrorInfo;
    begin
        asserterror C := S.CollectHeld('CI', S.Build(0, false));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Held_IC_Collected()
    var
        C: ErrorInfo;
    begin
        C := S.CollectHeld('IC', S.Build(0, true));
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Held_IC_Raise()
    var
        C: ErrorInfo;
    begin
        asserterror C := S.CollectHeld('IC', S.Build(0, false));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;


    [Test]
    procedure Changed_ClientCollected_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Client);
        C := S.Collect(C);
        C.ErrorType(ErrorType::Internal);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_ClientCollected_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Client);
        C := S.Collect(C);
        C.ErrorType(ErrorType::Internal);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Changed_ClientCollected_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Client);
        C := S.Collect(C);
        C.ErrorType(ErrorType::Internal);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Changed_ClientCollected_TestField()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Client);
        C := S.Collect(C);
        C.ErrorType(ErrorType::Internal);
        C := S.CollectTestField(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_ClientRaised_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Client);
        C.Collectible(false);
        asserterror Error(C);
        C.Collectible(true);
        C.ErrorType(ErrorType::Internal);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_ClientRaised_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Client);
        C.Collectible(false);
        asserterror Error(C);
        C.Collectible(true);
        C.ErrorType(ErrorType::Internal);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Changed_ClientRaised_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Client);
        C.Collectible(false);
        asserterror Error(C);
        C.Collectible(true);
        C.ErrorType(ErrorType::Internal);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Changed_ClientRaised_TestField()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Client);
        C.Collectible(false);
        asserterror Error(C);
        C.Collectible(true);
        C.ErrorType(ErrorType::Internal);
        C := S.CollectTestField(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_ClientTestField_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Client);
        C := S.CollectTestField(C);
        C.ErrorType(ErrorType::Internal);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Changed_ClientTestField_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Client);
        C := S.CollectTestField(C);
        C.ErrorType(ErrorType::Internal);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Changed_ClientTestField_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Client);
        C := S.CollectTestField(C);
        C.ErrorType(ErrorType::Internal);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Changed_ClientTestField_TestField()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Client);
        C := S.CollectTestField(C);
        C.ErrorType(ErrorType::Internal);
        C := S.CollectTestField(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Same_Message_Collected()
    var
        C: ErrorInfo;
        Id: Text;
        Text: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        Text := C.Message;
        C.Message(Text);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Same_Message_Raise()
    var
        C: ErrorInfo;
        Id: Text;
        Text: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        Text := C.Message;
        C.Message(Text);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Same_Message_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
        Text: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        Text := C.Message;
        C.Message(Text);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Restored_Message_Collected()
    var
        C: ErrorInfo;
        Id: Text;
        Text: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        Text := C.Message;
        C.Message('x');
        C.Message(Text);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Restored_Message_Raise()
    var
        C: ErrorInfo;
        Id: Text;
        Text: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        Text := C.Message;
        C.Message('x');
        C.Message(Text);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Restored_Message_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
        Text: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        Text := C.Message;
        C.Message('x');
        C.Message(Text);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Same_Title_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Title('');
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Same_Title_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Title('');
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Same_Title_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Title('');
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Restored_Title_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Title('t');
        C.Title('');
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Restored_Title_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Title('t');
        C.Title('');
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Restored_Title_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Title('t');
        C.Title('');
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Same_Detail_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DetailedMessage('');
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Same_Detail_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DetailedMessage('');
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Same_Detail_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DetailedMessage('');
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Restored_Detail_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DetailedMessage('d');
        C.DetailedMessage('');
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Restored_Detail_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DetailedMessage('d');
        C.DetailedMessage('');
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Restored_Detail_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DetailedMessage('d');
        C.DetailedMessage('');
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Same_ControlName_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ControlName('');
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Same_ControlName_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ControlName('');
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Same_ControlName_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ControlName('');
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Restored_ControlName_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ControlName('c');
        C.ControlName('');
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Restored_ControlName_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ControlName('c');
        C.ControlName('');
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Restored_ControlName_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ControlName('c');
        C.ControlName('');
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Same_TableId_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.TableId(0);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Same_TableId_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.TableId(0);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Same_TableId_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.TableId(0);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Restored_TableId_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.TableId(Database::"EIN Row");
        C.TableId(0);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Restored_TableId_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.TableId(Database::"EIN Row");
        C.TableId(0);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Restored_TableId_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.TableId(Database::"EIN Row");
        C.TableId(0);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Same_FieldNo_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.FieldNo(0);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Same_FieldNo_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.FieldNo(0);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Same_FieldNo_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.FieldNo(0);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Restored_FieldNo_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.FieldNo(2);
        C.FieldNo(0);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Restored_FieldNo_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.FieldNo(2);
        C.FieldNo(0);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Restored_FieldNo_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.FieldNo(2);
        C.FieldNo(0);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Same_PageNo_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.PageNo(0);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Same_PageNo_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.PageNo(0);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Same_PageNo_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.PageNo(0);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Restored_PageNo_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.PageNo(22);
        C.PageNo(0);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Restored_PageNo_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.PageNo(22);
        C.PageNo(0);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Restored_PageNo_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.PageNo(22);
        C.PageNo(0);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Same_DataClassification_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DataClassification(DataClassification::CustomerContent);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Same_DataClassification_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DataClassification(DataClassification::CustomerContent);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Same_DataClassification_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DataClassification(DataClassification::CustomerContent);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Restored_DataClassification_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DataClassification(DataClassification::SystemMetadata);
        C.DataClassification(DataClassification::CustomerContent);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Restored_DataClassification_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DataClassification(DataClassification::SystemMetadata);
        C.DataClassification(DataClassification::CustomerContent);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Restored_DataClassification_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.DataClassification(DataClassification::SystemMetadata);
        C.DataClassification(DataClassification::CustomerContent);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Same_Verbosity_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Verbosity(Verbosity::Error);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Same_Verbosity_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Verbosity(Verbosity::Error);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Same_Verbosity_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Verbosity(Verbosity::Error);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Restored_Verbosity_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Verbosity(Verbosity::Warning);
        C.Verbosity(Verbosity::Error);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Restored_Verbosity_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Verbosity(Verbosity::Warning);
        C.Verbosity(Verbosity::Error);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Restored_Verbosity_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Verbosity(Verbosity::Warning);
        C.Verbosity(Verbosity::Error);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Same_ErrorType_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Internal);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Same_ErrorType_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Internal);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Same_ErrorType_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Internal);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Restored_ErrorType_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Client);
        C.ErrorType(ErrorType::Internal);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Restored_ErrorType_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Client);
        C.ErrorType(ErrorType::Internal);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Restored_ErrorType_EndOfScope()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.ErrorType(ErrorType::Client);
        C.ErrorType(ErrorType::Internal);
        asserterror S.Leave(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|Yes');
    end;

    [Test]
    procedure Held_T_Collected()
    begin
        Check(S.Shape(S.CollectHeld('T', S.Build(0, true)).Message), 'LF bare');
    end;

    [Test]
    procedure Held_T_Raise()
    var
        C: ErrorInfo;
    begin
        asserterror C := S.CollectHeld('T', S.Build(0, false));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Held_D_Collected()
    begin
        Check(S.Shape(S.CollectHeld('D', S.Build(0, true)).Message), 'LF bare');
    end;

    [Test]
    procedure Held_D_Raise()
    var
        C: ErrorInfo;
    begin
        asserterror C := S.CollectHeld('D', S.Build(0, false));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Held_TT_Collected()
    begin
        Check(S.Shape(S.CollectHeld('TT', S.Build(0, true)).Message), 'LF bare');
    end;

    [Test]
    procedure Held_TT_Raise()
    var
        C: ErrorInfo;
    begin
        asserterror C := S.CollectHeld('TT', S.Build(0, false));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Held_TC_Collected()
    begin
        Check(S.Shape(S.CollectHeld('TC', S.Build(0, true)).Message), 'LF bare');
    end;

    [Test]
    procedure Held_TC_Raise()
    var
        C: ErrorInfo;
    begin
        asserterror C := S.CollectHeld('TC', S.Build(0, false));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Held_IT_Collected()
    begin
        Check(S.Shape(S.CollectHeld('IT', S.Build(0, true)).Message), 'LF bare');
    end;

    [Test]
    procedure Held_IT_Raise()
    var
        C: ErrorInfo;
    begin
        asserterror C := S.CollectHeld('IT', S.Build(0, false));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Held_TI_Collected()
    begin
        Check(S.Shape(S.CollectHeld('TI', S.Build(0, true)).Message), 'LF bare');
    end;

    [Test]
    procedure Held_TI_Raise()
    var
        C: ErrorInfo;
    begin
        asserterror C := S.CollectHeld('TI', S.Build(0, false));
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Before_Title_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.Title('t');
        EI.Title('');
        EI.ErrorType(ErrorType::Internal);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Before_Title_Raise()
    var
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.Title('t');
        EI.Title('');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Before_ControlName_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.ControlName('c');
        EI.ControlName('');
        EI.ErrorType(ErrorType::Internal);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Before_ControlName_Raise()
    var
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.ControlName('c');
        EI.ControlName('');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Before_TableId_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.TableId(18);
        EI.TableId(0);
        EI.ErrorType(ErrorType::Internal);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Before_TableId_Raise()
    var
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.TableId(18);
        EI.TableId(0);
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Before_FieldNo_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.FieldNo(2);
        EI.FieldNo(0);
        EI.ErrorType(ErrorType::Internal);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Before_FieldNo_Raise()
    var
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.FieldNo(2);
        EI.FieldNo(0);
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Before_PageNo_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.PageNo(21);
        EI.PageNo(0);
        EI.ErrorType(ErrorType::Internal);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Before_PageNo_Raise()
    var
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.PageNo(21);
        EI.PageNo(0);
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Before_DetailedMessage_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.DetailedMessage('d');
        EI.DetailedMessage('');
        EI.ErrorType(ErrorType::Internal);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Before_DetailedMessage_Raise()
    var
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.DetailedMessage('d');
        EI.DetailedMessage('');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Before_Message_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.Message('x');
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Before_Message_Raise()
    var
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.Message('x');
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Before_Verbosity_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.Verbosity(Verbosity::Warning);
        EI.Verbosity(Verbosity::Error);
        EI.ErrorType(ErrorType::Internal);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Before_Verbosity_Raise()
    var
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.Verbosity(Verbosity::Warning);
        EI.Verbosity(Verbosity::Error);
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Before_DataClassification_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.DataClassification(DataClassification::AccountData);
        EI.DataClassification(DataClassification::SystemMetadata);
        EI.ErrorType(ErrorType::Internal);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Before_DataClassification_Raise()
    var
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.DataClassification(DataClassification::AccountData);
        EI.DataClassification(DataClassification::SystemMetadata);
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Before_SameTwice_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.DataClassification(DataClassification::SystemMetadata);
        EI.DataClassification(DataClassification::SystemMetadata);
        EI.ErrorType(ErrorType::Internal);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Before_SameTwice_Raise()
    var
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.DataClassification(DataClassification::SystemMetadata);
        EI.DataClassification(DataClassification::SystemMetadata);
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Before_ErrorType_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.ErrorType(ErrorType::Client);
        EI.ErrorType(ErrorType::Internal);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Before_ErrorType_Raise()
    var
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.ErrorType(ErrorType::Client);
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Before_ClientFirst_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.ErrorType(ErrorType::Client);
        EI.ErrorType(ErrorType::Internal);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Before_ClientFirst_Raise()
    var
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', true);
        EI.ErrorType(ErrorType::Client);
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Before_ClientRaised_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', false);
        asserterror Error(EI);
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Before_ClientRaised_Raise()
    var
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', false);
        asserterror Error(EI);
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Before_ClientTestField_Collected()
    var
        Row: Record "EIN Row";
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', false);
        asserterror Row.TestField(Text, 'x', EI);
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Before_ClientTestField_Raise()
    var
        Row: Record "EIN Row";
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', false);
        asserterror Row.TestField(Text, 'x', EI);
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Before_ClientFieldError_Collected()
    var
        Row: Record "EIN Row";
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', false);
        asserterror Row.FieldError(Text, EI);
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Before_ClientFieldError_Raise()
    var
        Row: Record "EIN Row";
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', false);
        asserterror Row.FieldError(Text, EI);
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Before_NestedRaise_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', false);
        EI.ErrorType(ErrorType::Internal);
        asserterror S.RaiseInScope(EI);
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Before_NestedRaise_Raise()
    var
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m', false);
        EI.ErrorType(ErrorType::Internal);
        asserterror S.RaiseInScope(EI);
        EI.Collectible(true);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Passed_Error_Message()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
        Id: Text;
    begin
        EI := S.Build(0, true);
        C := S.CollectPassed(EI);
        Id := S.IdOf(C.Message);
        Check(EI.Message, 'm');
    end;

    [Test]
    procedure Passed_Error_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
        Id: Text;
    begin
        EI := S.Build(0, true);
        C := S.CollectPassed(EI);
        Id := S.IdOf(C.Message);
        C := S.Collect(EI);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Passed_Error_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
        Id: Text;
    begin
        EI := S.Build(0, true);
        C := S.CollectPassed(EI);
        Id := S.IdOf(C.Message);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Passed_Error_Raise()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
        Id: Text;
    begin
        EI := S.Build(0, true);
        C := S.CollectPassed(EI);
        Id := S.IdOf(C.Message);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Passed_TestField_Message()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
        Id: Text;
    begin
        EI := S.Build(0, true);
        C := S.TestFieldPassed(EI);
        Id := S.IdOf(C.Message);
        Check(EI.Message, 'm');
    end;

    [Test]
    procedure Passed_TestField_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
        Id: Text;
    begin
        EI := S.Build(0, true);
        C := S.TestFieldPassed(EI);
        Id := S.IdOf(C.Message);
        C := S.Collect(EI);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Passed_TestField_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
        Id: Text;
    begin
        EI := S.Build(0, true);
        C := S.TestFieldPassed(EI);
        Id := S.IdOf(C.Message);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Passed_TestField_Raise()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
        Id: Text;
    begin
        EI := S.Build(0, true);
        C := S.TestFieldPassed(EI);
        Id := S.IdOf(C.Message);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Default_Title_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Title('');
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_Title_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Title('');
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Default_Title_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Title('');
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_Title_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Title('');
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_Title_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Title('');
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_Title_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Title('');
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_ControlName_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.ControlName('');
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_ControlName_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.ControlName('');
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Default_ControlName_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.ControlName('');
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_ControlName_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.ControlName('');
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_ControlName_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.ControlName('');
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_ControlName_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.ControlName('');
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_TableId_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.TableId(0);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_TableId_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.TableId(0);
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Default_TableId_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.TableId(0);
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_TableId_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.TableId(0);
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_TableId_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.TableId(0);
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_TableId_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.TableId(0);
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_FieldNo_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.FieldNo(0);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_FieldNo_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.FieldNo(0);
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Default_FieldNo_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.FieldNo(0);
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_FieldNo_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.FieldNo(0);
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_FieldNo_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.FieldNo(0);
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_FieldNo_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.FieldNo(0);
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_PageNo_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.PageNo(0);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_PageNo_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.PageNo(0);
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Default_PageNo_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.PageNo(0);
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_PageNo_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.PageNo(0);
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_PageNo_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.PageNo(0);
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_PageNo_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.PageNo(0);
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_DetailedMessage_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DetailedMessage('');
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_DetailedMessage_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DetailedMessage('');
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Default_DetailedMessage_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DetailedMessage('');
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_DetailedMessage_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DetailedMessage('');
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_DetailedMessage_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DetailedMessage('');
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_DetailedMessage_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DetailedMessage('');
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_DataClassification_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DataClassification(DataClassification::CustomerContent);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_DataClassification_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DataClassification(DataClassification::CustomerContent);
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Default_DataClassification_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DataClassification(DataClassification::CustomerContent);
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_DataClassification_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DataClassification(DataClassification::CustomerContent);
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_DataClassification_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DataClassification(DataClassification::CustomerContent);
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_DataClassification_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DataClassification(DataClassification::CustomerContent);
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_Verbosity_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Verbosity(Verbosity::Error);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_Verbosity_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Verbosity(Verbosity::Error);
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Default_Verbosity_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Verbosity(Verbosity::Error);
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_Verbosity_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Verbosity(Verbosity::Error);
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_Verbosity_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Verbosity(Verbosity::Error);
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_Verbosity_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Verbosity(Verbosity::Error);
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_Message_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.Message('');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_Message_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.Message('');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Default_Message_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_Message_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.Message('');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Default_Message_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Default_Message_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_DataClassification_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.DataClassification(DataClassification::SystemMetadata);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure AfterRaise_DataClassification_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.DataClassification(DataClassification::SystemMetadata);
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_DataClassification_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.DataClassification(DataClassification::SystemMetadata);
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_DataClassification_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.DataClassification(DataClassification::SystemMetadata);
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure AfterRaise_DataClassification_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.DataClassification(DataClassification::SystemMetadata);
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_DataClassification_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.DataClassification(DataClassification::SystemMetadata);
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_Verbosity_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Verbosity(Verbosity::Warning);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure AfterRaise_Verbosity_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Verbosity(Verbosity::Warning);
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_Verbosity_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Verbosity(Verbosity::Warning);
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_Verbosity_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Verbosity(Verbosity::Warning);
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure AfterRaise_Verbosity_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Verbosity(Verbosity::Warning);
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_Verbosity_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Verbosity(Verbosity::Warning);
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_DetailedMessage_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.DetailedMessage('d');
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure AfterRaise_DetailedMessage_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.DetailedMessage('d');
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_DetailedMessage_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.DetailedMessage('d');
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_DetailedMessage_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.DetailedMessage('d');
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure AfterRaise_DetailedMessage_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.DetailedMessage('d');
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_DetailedMessage_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.DetailedMessage('d');
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_Message_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Message('m');
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure AfterRaise_Message_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Message('m');
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_Message_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Message('m');
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_Message_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Message('m');
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure AfterRaise_Message_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Message('m');
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_Message_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Message('m');
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_Nothing_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure AfterRaise_Nothing_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_Nothing_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_Nothing_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure AfterRaise_Nothing_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure AfterRaise_Nothing_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Order_Create_Raise()
    var
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Order_Create_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI := ErrorInfo.Create('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Order_Create_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Order_Create_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Order_Create_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Order_Create_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI := ErrorInfo.Create('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Order_MessageLast_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.ErrorType(ErrorType::Internal);
        EI.Message('m');
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Order_MessageLast_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.ErrorType(ErrorType::Internal);
        EI.Message('m');
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Order_MessageLast_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.ErrorType(ErrorType::Internal);
        EI.Message('m');
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Order_MessageLast_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.ErrorType(ErrorType::Internal);
        EI.Message('m');
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Order_MessageLast_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.ErrorType(ErrorType::Internal);
        EI.Message('m');
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Order_MessageLast_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.ErrorType(ErrorType::Internal);
        EI.Message('m');
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Order_DetailLast_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DetailedMessage('d');
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Order_DetailLast_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DetailedMessage('d');
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Order_DetailLast_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DetailedMessage('d');
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Order_DetailLast_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DetailedMessage('d');
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Order_DetailLast_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DetailedMessage('d');
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Order_DetailLast_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.DetailedMessage('d');
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Order_CollectibleFirst_Raise()
    var
        EI: ErrorInfo;
    begin
        EI.Collectible(true);
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Order_CollectibleFirst_Object()
    var
        EI: ErrorInfo;
        Exc: DotNet EinExc;
    begin
        EI.Collectible(true);
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(false);
        asserterror Error(EI);
        Exc := GetLastErrorObject();
        Check(S.Shape(Exc.Message), 'LF bare');
    end;

    [Test]
    procedure Order_CollectibleFirst_Collected()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Collectible(true);
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        C := S.Collect(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Order_CollectibleFirst_EndOfScope()
    var
        EI: ErrorInfo;
    begin
        EI.Collectible(true);
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        asserterror S.Leave(EI);
        Check(S.Shape(GetLastErrorText()), '\ bare');
    end;

    [Test]
    procedure Order_CollectibleFirst_CollectedAgain()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Collectible(true);
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        C := S.Collect(EI);
        C := S.Collect(C);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Order_CollectibleFirst_TestField()
    var
        EI: ErrorInfo;
        C: ErrorInfo;
    begin
        EI.Collectible(true);
        EI.Message('m');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        C := S.CollectTestField(EI);
        Check(S.Shape(C.Message), 'LF bare');
    end;

    [Test]
    procedure Returned_Held_Collected()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C := S.CollectHeld('C', C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Returned_Held_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Collectible(false);
        asserterror C := S.CollectHeld('C', C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Returned_Second_CollectedAgain()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.CollectHeld('C', S.Build(0, true));
        Id := S.IdOf(C.Message);
        C := S.Collect(C);
        Check(S.Shape(C.Message) + '|' + Format(S.IdOf(C.Message) = Id), 'LF bare|Yes');
    end;

    [Test]
    procedure Returned_Second_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.CollectHeld('C', S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Collectible(false);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Returned_Twice_Raise()
    var
        C: ErrorInfo;
        Id: Text;
    begin
        C := S.Collect(S.Build(0, true));
        Id := S.IdOf(C.Message);
        C.Collectible(false);
        asserterror Error(C);
        asserterror Error(C);
        Check(S.Shape(GetLastErrorText()) + '|' + Format(S.IdOf(GetLastErrorText()) = Id), '\ bare|No');
    end;

    [Test]
    procedure Read_Returned_DetailedMessage()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(2, true));
        Check(C.DetailedMessage, 'd');
    end;

    [Test]
    procedure Read_Returned_Title()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(0, true));
        Check(C.Title, '');
    end;

    [Test]
    procedure Read_Returned_DataClassification()
    var
        C: ErrorInfo;
    begin
        C := S.Collect(S.Build(4, true));
        Check(Format(C.DataClassification), 'SystemMetadata');
    end;

    [Test]
    procedure Read_Raised_Title()
    var
        EI: ErrorInfo;
    begin
        EI := S.Build(0, false);
        asserterror Error(EI);
        Check(EI.Title, '');
    end;
}

// A test keeps an ErrorInfo in a global (_1_), the next one reads it (_2_): main marks the first one only.
codeunit 78663 "EIN Kept"
{
    Subtype = Test;

    var
        S: Codeunit "EIN Shapes";
        Kept: ErrorInfo;

    [Test]
    procedure Raised_Title_1_Keep()
    var
        EI: ErrorInfo;
    begin
        EI := S.Build(0, false);
        asserterror Error(EI);
        Kept := EI;
    end;

    [Test]
    procedure Raised_Title_2_Read()
    begin
        if Kept.Title <> '' then
            Error('%1', Kept.Title);
    end;

    [Test]
    procedure Raised_Message_1_Keep()
    var
        EI: ErrorInfo;
    begin
        EI := S.Build(0, false);
        asserterror Error(EI);
        Kept := EI;
    end;

    [Test]
    procedure Raised_Message_2_Read()
    begin
        if Kept.Message <> 'm' then
            Error('%1', Kept.Message);
    end;

    [Test]
    procedure Given_Message_1_Keep()
    var
        EI: ErrorInfo;
    begin
        EI := S.Build(0, true);
        S.Collect(EI);
        Kept := EI;
    end;

    [Test]
    procedure Given_Message_2_Read()
    begin
        if Kept.Message <> 'm' then
            Error('%1', Kept.Message);
    end;

    [Test]
    procedure Given_Title_1_Keep()
    var
        EI: ErrorInfo;
    begin
        EI := S.Build(0, true);
        S.Collect(EI);
        Kept := EI;
    end;

    [Test]
    procedure Given_Title_2_Read()
    begin
        if Kept.Title <> '' then
            Error('%1', Kept.Title);
    end;

    [Test]
    procedure Returned_Title_1_Keep()
    var
        EI: ErrorInfo;
    begin
        EI := S.Collect(S.Build(0, true));
        Kept := EI;
    end;

    [Test]
    procedure Returned_Title_2_Read()
    begin
        if Kept.Title <> '' then
            Error('%1', Kept.Title);
    end;

    [Test]
    procedure Returned_ErrorType_1_Keep()
    var
        EI: ErrorInfo;
    begin
        EI := S.Collect(S.Build(0, true));
        Kept := EI;
    end;

    [Test]
    procedure Returned_ErrorType_2_Read()
    begin
        if Format(Kept.ErrorType) <> 'Internal' then
            Error('%1', Format(Kept.ErrorType));
    end;

    [Test]
    procedure Returned_MessageWritten_1_Keep()
    var
        EI: ErrorInfo;
    begin
        EI := S.Collect(S.Build(0, true));
        EI.Message('n');
        Kept := EI;
    end;

    [Test]
    procedure Returned_MessageWritten_2_Read()
    begin
        if Kept.Message <> 'n' then
            Error('%1', Kept.Message);
    end;
}
