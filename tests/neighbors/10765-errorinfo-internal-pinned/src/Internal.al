// Neighbors of the Internal ErrorInfo shapes: each property shape (Build) on each path (Raise, Try, Object, ...). A shape is "bare" when
// the correlation id has no braces, "braced" when it has them, with the line break (LF) or the backslash before it.
// Every expected value is what a local BC gives. The shapes nobody pinned keep main's answer, the braced id, and fail here and on main.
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

    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure Leave(EI: ErrorInfo)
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

}
