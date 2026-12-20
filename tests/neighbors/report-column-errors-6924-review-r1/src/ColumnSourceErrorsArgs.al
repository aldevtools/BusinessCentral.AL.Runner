// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-report-object
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/report/report-saveas-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// local object: the table 64000, enum 64001, codeunit 64002, reports 64003-64014 and the test codeunit 64022 of this file.
// Probe (al-runner issues 6924 and 10990, a partner suite): follow-up of ColumnSourceErrors.al and ColumnSourceErrorsMore.al.
//   Those measured an error raised INSIDE the called procedure of a column source. This file measures where else the error can
//   come from in a column whose source is a call, each step on its own (Report.SaveAs as Xml, in a TryFunction as a statement
//   and as Ok := Report.SaveAs; one report per call target):
//   - Arg_<Target>_<Kind>: the error is raised while an ARGUMENT of the call is evaluated, not inside the called procedure.
//     Target: Report (a procedure of the report), Cu (a procedure of a codeunit variable), Rec (a method of a global Record variable).
//     Kind: Op (Integer div 0 in the argument), Substring (a Text.Substring out of range), TextLen (a Text value longer than the
//     Text[5] parameter), Enum (Enum.FromInteger of a value that is not defined), NestErr (the argument is a procedure call that
//     raises Error), NestEval (the argument is a procedure call whose Evaluate of a text into an Integer raises), Ok (no error).
//   - NoArgs_<Target>_<Form>: a call without arguments, Form Paren (Fail()) or Bare (Fail, no parentheses), with the error and without.
//   - Info_<What>: Error(ErrorInfo) in the procedure of the column, with an empty Message and with other properties set.
// Result (measured on BC 27.5, 28.5 and 29.0): an error raised while an argument of the call is evaluated is wrapped like an error
//   raised inside the called procedure, for the three targets (a procedure of the report, of a codeunit variable, of a global Record
//   variable): text "The SourceExpr for report control '<column>' is not valid. The following error occurred: <message>", code
//   ReportSourceExpression. The statement raises it; Ok := Report.SaveAs answers false and leaves it as the last error (the
//   TryFunction succeeds). The messages are the ones the same error has outside a report: "Attempted to divide by zero." (Op),
//   "startIndex cannot be larger than length of string. (Parameter 'startIndex')" (Substring), "The length of the string is 10, but it
//   must be less than or equal to 5 characters. Value: abcdefghij" (TextLen), the Error text of the nested procedure (NestErr), "The
//   value "x" can't be evaluated into type Integer." (NestEval). Enum.FromInteger(99) of an undefined value raises nothing: the column
//   is written with 99. Exception: the operator error (Op) leaves BC 27.5 unwrapped, with the message alone and code AL:DivideByZero,
//   and Ok := Report.SaveAs raises it too (the TryFunction fails). A call without arguments (Fail() and Fail) behaves like a call with
//   arguments, in both forms and for all three targets. Error(ErrorInfo) without a Message (no property set, an empty Message, with a
//   Title, a DetailedMessage, a custom dimension and a Verbosity, or with Collectible) gives the message "Exception of type
//   'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException' was thrown.", wrapped as above, as Error('') does.
// Not measured
// BC versions: 27-29

table 64000 "RPT ColErr Arg Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { DataClassification = SystemMetadata; }
        field(2; Divisor; Integer) { DataClassification = SystemMetadata; }
        field(3; Txt; Text[10]) { DataClassification = SystemMetadata; }
        field(4; Start; Integer) { DataClassification = SystemMetadata; }
        field(5; Long; Text[50]) { DataClassification = SystemMetadata; }
        field(6; Kind; Integer) { DataClassification = SystemMetadata; }
        field(7; Nest; Integer) { DataClassification = SystemMetadata; }
        field(8; Mode; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure TakeInt(N: Integer): Text
    begin
        exit('I' + Format(N));
    end;

    procedure TakeText(T: Text): Text
    begin
        exit('T' + T);
    end;

    procedure TakeShort(T: Text[5]): Text
    begin
        exit('S' + T);
    end;

    procedure TakeKind(K: Enum "RPT ColErr Arg Kind"): Text
    begin
        exit('K' + Format(K));
    end;

    procedure Inner(Mode: Integer): Integer
    var
        I: Integer;
    begin
        case Mode of
            1:
                Error('Inner failed');
            2:
                Evaluate(I, 'x');
        end;
        exit(7);
    end;

    procedure Info(Mode: Integer; No: Integer): Text
    var
        Err: ErrorInfo;
    begin
        case Mode of
            1:
                Error(Err);
            2:
                begin
                    Err.Message := '';
                    Error(Err);
                end;
            3:
                begin
                    Err.Message := '';
                    Err.Title := 'Info title';
                    Error(Err);
                end;
            4:
                begin
                    Err.Message := '';
                    Err.DetailedMessage := 'Info detail';
                    Error(Err);
                end;
            5:
                begin
                    Err.Message := '';
                    Err.CustomDimensions.Add('k', 'v');
                    Err.Verbosity := Verbosity::Warning;
                    Error(Err);
                end;
            6:
                begin
                    Err.Title := 'Info title';
                    Err.DetailedMessage := 'Info detail';
                    Err.Collectible := true;
                    Error(Err);
                end;
        end;
        exit('Info ' + Format(No));
    end;

    procedure NoArgs(): Text
    var
        Look: Record "RPT ColErr Arg Row";
    begin
        Look.Get(1);
        if Look.Divisor = 0 then
            Error('No-arg failure');
        exit('NoArgs ok');
    end;
}

enum 64001 "RPT ColErr Arg Kind"
{
    value(0; Zero) { }
    value(1; One) { }
}

codeunit 64002 "RPT ColErr Arg Meth"
{
    procedure TakeInt(N: Integer): Text
    begin
        exit('I' + Format(N));
    end;

    procedure TakeText(T: Text): Text
    begin
        exit('T' + T);
    end;

    procedure TakeShort(T: Text[5]): Text
    begin
        exit('S' + T);
    end;

    procedure TakeKind(K: Enum "RPT ColErr Arg Kind"): Text
    begin
        exit('K' + Format(K));
    end;

    procedure Inner(Mode: Integer): Integer
    var
        I: Integer;
    begin
        case Mode of
            1:
                Error('Inner failed');
            2:
                Evaluate(I, 'x');
        end;
        exit(7);
    end;

    procedure Info(Mode: Integer; No: Integer): Text
    var
        Err: ErrorInfo;
    begin
        case Mode of
            1:
                Error(Err);
            2:
                begin
                    Err.Message := '';
                    Error(Err);
                end;
            3:
                begin
                    Err.Message := '';
                    Err.Title := 'Info title';
                    Error(Err);
                end;
            4:
                begin
                    Err.Message := '';
                    Err.DetailedMessage := 'Info detail';
                    Error(Err);
                end;
            5:
                begin
                    Err.Message := '';
                    Err.CustomDimensions.Add('k', 'v');
                    Err.Verbosity := Verbosity::Warning;
                    Error(Err);
                end;
            6:
                begin
                    Err.Title := 'Info title';
                    Err.DetailedMessage := 'Info detail';
                    Err.Collectible := true;
                    Error(Err);
                end;
        end;
        exit('Info ' + Format(No));
    end;

    procedure NoArgs(): Text
    var
        Look: Record "RPT ColErr Arg Row";
    begin
        Look.Get(1);
        if Look.Divisor = 0 then
            Error('No-arg failure');
        exit('NoArgs ok');
    end;
}

report 64003 "RPT ColErr Arg Report"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Arg Row")
        {
            column(Id; Row.Id) { }
            column(Op; TakeInt(Row.Id div Row.Divisor)) { }
            column(Sub; TakeText(Row.Txt.Substring(Row.Start))) { }
            column(Len; TakeShort(Row.Long)) { }
            column(Conv; TakeKind(Enum::"RPT ColErr Arg Kind".FromInteger(Row.Kind))) { }
            column(Nes; TakeInt(Inner(Row.Nest))) { }
        }
    }

    procedure TakeInt(N: Integer): Text
    begin
        exit('I' + Format(N));
    end;

    procedure TakeText(T: Text): Text
    begin
        exit('T' + T);
    end;

    procedure TakeShort(T: Text[5]): Text
    begin
        exit('S' + T);
    end;

    procedure TakeKind(K: Enum "RPT ColErr Arg Kind"): Text
    begin
        exit('K' + Format(K));
    end;

    procedure Inner(Mode: Integer): Integer
    var
        I: Integer;
    begin
        case Mode of
            1:
                Error('Inner failed');
            2:
                Evaluate(I, 'x');
        end;
        exit(7);
    end;

    procedure Info(Mode: Integer; No: Integer): Text
    var
        Err: ErrorInfo;
    begin
        case Mode of
            1:
                Error(Err);
            2:
                begin
                    Err.Message := '';
                    Error(Err);
                end;
            3:
                begin
                    Err.Message := '';
                    Err.Title := 'Info title';
                    Error(Err);
                end;
            4:
                begin
                    Err.Message := '';
                    Err.DetailedMessage := 'Info detail';
                    Error(Err);
                end;
            5:
                begin
                    Err.Message := '';
                    Err.CustomDimensions.Add('k', 'v');
                    Err.Verbosity := Verbosity::Warning;
                    Error(Err);
                end;
            6:
                begin
                    Err.Title := 'Info title';
                    Err.DetailedMessage := 'Info detail';
                    Err.Collectible := true;
                    Error(Err);
                end;
        end;
        exit('Info ' + Format(No));
    end;

    procedure NoArgs(): Text
    begin
        if Row.Divisor = 0 then
            Error('No-arg failure');
        exit('NoArgs ok');
    end;
}

report 64004 "RPT ColErr Arg Cu"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Arg Row")
        {
            column(Id; Row.Id) { }
            column(Op; Meth.TakeInt(Row.Id div Row.Divisor)) { }
            column(Sub; Meth.TakeText(Row.Txt.Substring(Row.Start))) { }
            column(Len; Meth.TakeShort(Row.Long)) { }
            column(Conv; Meth.TakeKind(Enum::"RPT ColErr Arg Kind".FromInteger(Row.Kind))) { }
            column(Nes; Meth.TakeInt(Meth.Inner(Row.Nest))) { }
        }
    }

    var
        Meth: Codeunit "RPT ColErr Arg Meth";
}

report 64005 "RPT ColErr Arg Rec"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Arg Row")
        {
            column(Id; Row.Id) { }
            column(Op; Tbl.TakeInt(Row.Id div Row.Divisor)) { }
            column(Sub; Tbl.TakeText(Row.Txt.Substring(Row.Start))) { }
            column(Len; Tbl.TakeShort(Row.Long)) { }
            column(Conv; Tbl.TakeKind(Enum::"RPT ColErr Arg Kind".FromInteger(Row.Kind))) { }
            column(Nes; Tbl.TakeInt(Tbl.Inner(Row.Nest))) { }
        }
    }

    var
        Tbl: Record "RPT ColErr Arg Row";
}

report 64006 "RPT ColErr Info Report"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Arg Row")
        {
            column(Id; Row.Id) { }
            column(Val; Info(Row.Mode, Row.Id)) { }
        }
    }

    procedure TakeInt(N: Integer): Text
    begin
        exit('I' + Format(N));
    end;

    procedure TakeText(T: Text): Text
    begin
        exit('T' + T);
    end;

    procedure TakeShort(T: Text[5]): Text
    begin
        exit('S' + T);
    end;

    procedure TakeKind(K: Enum "RPT ColErr Arg Kind"): Text
    begin
        exit('K' + Format(K));
    end;

    procedure Inner(Mode: Integer): Integer
    var
        I: Integer;
    begin
        case Mode of
            1:
                Error('Inner failed');
            2:
                Evaluate(I, 'x');
        end;
        exit(7);
    end;

    procedure Info(Mode: Integer; No: Integer): Text
    var
        Err: ErrorInfo;
    begin
        case Mode of
            1:
                Error(Err);
            2:
                begin
                    Err.Message := '';
                    Error(Err);
                end;
            3:
                begin
                    Err.Message := '';
                    Err.Title := 'Info title';
                    Error(Err);
                end;
            4:
                begin
                    Err.Message := '';
                    Err.DetailedMessage := 'Info detail';
                    Error(Err);
                end;
            5:
                begin
                    Err.Message := '';
                    Err.CustomDimensions.Add('k', 'v');
                    Err.Verbosity := Verbosity::Warning;
                    Error(Err);
                end;
            6:
                begin
                    Err.Title := 'Info title';
                    Err.DetailedMessage := 'Info detail';
                    Err.Collectible := true;
                    Error(Err);
                end;
        end;
        exit('Info ' + Format(No));
    end;

    procedure NoArgs(): Text
    begin
        if Row.Divisor = 0 then
            Error('No-arg failure');
        exit('NoArgs ok');
    end;
}

report 64007 "RPT ColErr Info Cu"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Arg Row")
        {
            column(Id; Row.Id) { }
            column(Val; Meth.Info(Row.Mode, Row.Id)) { }
        }
    }

    var
        Meth: Codeunit "RPT ColErr Arg Meth";
}

report 64008 "RPT ColErr Info Rec"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Arg Row")
        {
            column(Id; Row.Id) { }
            column(Val; Tbl.Info(Row.Mode, Row.Id)) { }
        }
    }

    var
        Tbl: Record "RPT ColErr Arg Row";
}

report 64009 "RPT ColErr NoArgs Report Paren"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Arg Row")
        {
            column(Id; Row.Id) { }
            column(Val; NoArgs()) { }
        }
    }

    procedure TakeInt(N: Integer): Text
    begin
        exit('I' + Format(N));
    end;

    procedure TakeText(T: Text): Text
    begin
        exit('T' + T);
    end;

    procedure TakeShort(T: Text[5]): Text
    begin
        exit('S' + T);
    end;

    procedure TakeKind(K: Enum "RPT ColErr Arg Kind"): Text
    begin
        exit('K' + Format(K));
    end;

    procedure Inner(Mode: Integer): Integer
    var
        I: Integer;
    begin
        case Mode of
            1:
                Error('Inner failed');
            2:
                Evaluate(I, 'x');
        end;
        exit(7);
    end;

    procedure Info(Mode: Integer; No: Integer): Text
    var
        Err: ErrorInfo;
    begin
        case Mode of
            1:
                Error(Err);
            2:
                begin
                    Err.Message := '';
                    Error(Err);
                end;
            3:
                begin
                    Err.Message := '';
                    Err.Title := 'Info title';
                    Error(Err);
                end;
            4:
                begin
                    Err.Message := '';
                    Err.DetailedMessage := 'Info detail';
                    Error(Err);
                end;
            5:
                begin
                    Err.Message := '';
                    Err.CustomDimensions.Add('k', 'v');
                    Err.Verbosity := Verbosity::Warning;
                    Error(Err);
                end;
            6:
                begin
                    Err.Title := 'Info title';
                    Err.DetailedMessage := 'Info detail';
                    Err.Collectible := true;
                    Error(Err);
                end;
        end;
        exit('Info ' + Format(No));
    end;

    procedure NoArgs(): Text
    begin
        if Row.Divisor = 0 then
            Error('No-arg failure');
        exit('NoArgs ok');
    end;
}

report 64010 "RPT ColErr NoArgs Report Bare"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Arg Row")
        {
            column(Id; Row.Id) { }
            column(Val; NoArgs) { }
        }
    }

    procedure TakeInt(N: Integer): Text
    begin
        exit('I' + Format(N));
    end;

    procedure TakeText(T: Text): Text
    begin
        exit('T' + T);
    end;

    procedure TakeShort(T: Text[5]): Text
    begin
        exit('S' + T);
    end;

    procedure TakeKind(K: Enum "RPT ColErr Arg Kind"): Text
    begin
        exit('K' + Format(K));
    end;

    procedure Inner(Mode: Integer): Integer
    var
        I: Integer;
    begin
        case Mode of
            1:
                Error('Inner failed');
            2:
                Evaluate(I, 'x');
        end;
        exit(7);
    end;

    procedure Info(Mode: Integer; No: Integer): Text
    var
        Err: ErrorInfo;
    begin
        case Mode of
            1:
                Error(Err);
            2:
                begin
                    Err.Message := '';
                    Error(Err);
                end;
            3:
                begin
                    Err.Message := '';
                    Err.Title := 'Info title';
                    Error(Err);
                end;
            4:
                begin
                    Err.Message := '';
                    Err.DetailedMessage := 'Info detail';
                    Error(Err);
                end;
            5:
                begin
                    Err.Message := '';
                    Err.CustomDimensions.Add('k', 'v');
                    Err.Verbosity := Verbosity::Warning;
                    Error(Err);
                end;
            6:
                begin
                    Err.Title := 'Info title';
                    Err.DetailedMessage := 'Info detail';
                    Err.Collectible := true;
                    Error(Err);
                end;
        end;
        exit('Info ' + Format(No));
    end;

    procedure NoArgs(): Text
    begin
        if Row.Divisor = 0 then
            Error('No-arg failure');
        exit('NoArgs ok');
    end;
}

report 64011 "RPT ColErr NoArgs Cu Paren"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Arg Row")
        {
            column(Id; Row.Id) { }
            column(Val; Meth.NoArgs()) { }
        }
    }

    var
        Meth: Codeunit "RPT ColErr Arg Meth";
}

report 64012 "RPT ColErr NoArgs Cu Bare"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Arg Row")
        {
            column(Id; Row.Id) { }
            column(Val; Meth.NoArgs) { }
        }
    }

    var
        Meth: Codeunit "RPT ColErr Arg Meth";
}

report 64013 "RPT ColErr NoArgs Rec Paren"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Arg Row")
        {
            column(Id; Row.Id) { }
            column(Val; Tbl.NoArgs()) { }
        }
    }

    var
        Tbl: Record "RPT ColErr Arg Row";
}

report 64014 "RPT ColErr NoArgs Rec Bare"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RPT ColErr Arg Row")
        {
            column(Id; Row.Id) { }
            column(Val; Tbl.NoArgs) { }
        }
    }

    var
        Tbl: Record "RPT ColErr Arg Row";
}

codeunit 64022 "RPT ColErr Arg Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";

    // One row, Id 1, with the fields of the cell; the other fields hold values that raise nothing.
    local procedure Initialize(Kind: Text)
    var
        Row: Record "RPT ColErr Arg Row";
    begin
        Row.DeleteAll();
        Observer.Discard();
        Row.Init();
        Row.Id := 1;
        Row.Divisor := 1;
        Row.Txt := 'abc';
        Row.Start := 1;
        Row.Long := 'abc';
        Row.Kind := 0;
        Row.Nest := 0;
        case Kind of
            'Op':
                Row.Divisor := 0;
            'Substring':
                Row.Start := 20;
            'TextLen':
                Row.Long := 'abcdefghij';
            'Enum':
                Row.Kind := 99;
            'NestErr':
                Row.Nest := 1;
            'NestEval':
                Row.Nest := 2;
        end;
        Row.Insert();
    end;

    local procedure InitializeMode(Mode: Integer; Divisor: Integer)
    var
        Row: Record "RPT ColErr Arg Row";
    begin
        Row.DeleteAll();
        Observer.Discard();
        Row.Init();
        Row.Id := 1;
        Row.Mode := Mode;
        Row.Divisor := Divisor;
        Row.Insert();
    end;

    local procedure Columns(var TempBlob: Codeunit "Temp Blob"): Text
    var
        InStr: InStream;
        Line: Text;
        Result: Text;
    begin
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        while not InStr.EOS() do begin
            InStr.ReadText(Line);
            Line := Line.Trim();
            if Line.StartsWith('<Column ') and not Line.StartsWith('<Column name="Id"') then
                Result += '[' + Line + ']';
        end;
        exit(Result);
    end;

    [TryFunction]
    local procedure TryStmt(ReportId: Integer; var Result: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(ReportId, '', ReportFormat::Xml, OutStr);
        Result := Columns(TempBlob);
    end;

    [TryFunction]
    local procedure TryBool(ReportId: Integer; var Ok: Boolean; var Result: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        Ok := Report.SaveAs(ReportId, '', ReportFormat::Xml, OutStr);
        Result := Columns(TempBlob);
    end;

    // Report.SaveAs as a statement, then as Ok := Report.SaveAs, each in a TryFunction.
    local procedure RunBoth(ReportId: Integer)
    var
        Result: Text;
        Ok: Boolean;
        Done: Boolean;
    begin
        ClearLastError();
        Done := TryStmt(ReportId, Result);
        Observer.Observe('stmt|try', Format(Done));
        Observer.Observe('stmt|columns', Result);
        Observer.ObserveError('stmt');
        ClearLastError();
        Result := '';
        Done := TryBool(ReportId, Ok, Result);
        Observer.Observe('bool|try', Format(Done));
        Observer.Observe('bool|ok', Format(Ok));
        Observer.Observe('bool|columns', Result);
        Observer.ObserveError('bool');
    end;


































    local procedure InfoOne(ReportId: Integer; Name: Text)
    var
        Result: Text;
    begin
        ClearLastError();
        if TryStmt(ReportId, Result) then
            Observer.Observe(Name + '|columns', Result)
        else
            Observer.ObserveError(Name);
    end;

    local procedure NoArgsOne(ReportId: Integer; Name: Text)
    var
        Result: Text;
    begin
        ClearLastError();
        if TryStmt(ReportId, Result) then
            Observer.Observe(Name + '|columns', Result)
        else
            Observer.ObserveError(Name);
    end;


    [Test]
    procedure Arg_Report_Enum()
    // CLAIM: a column whose source is a call of a procedure of the report whose argument raises: Enum.FromInteger of an undefined value leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('Enum');
        RunBoth(Report::"RPT ColErr Arg Report");
        Observer.Expect('stmt|try', 'Yes');
        Observer.Expect('stmt|columns', '[<Column name="Op">I1</Column>][<Column name="Sub">Tabc</Column>][<Column name="Len">Sabc</Column>][<Column name="Conv">K99</Column>][<Column name="Nes">I7</Column>]');
        Observer.Expect('stmt|text', '');
        Observer.Expect('stmt|code', '');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'Yes');
        Observer.Expect('bool|columns', '[<Column name="Op">I1</Column>][<Column name="Sub">Tabc</Column>][<Column name="Len">Sabc</Column>][<Column name="Conv">K99</Column>][<Column name="Nes">I7</Column>]');
        Observer.Expect('bool|text', '');
        Observer.Expect('bool|code', '');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Cu_Ok()
    // CLAIM: a column whose source is a call of a procedure of a codeunit variable, with no error in the argument leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('Ok');
        RunBoth(Report::"RPT ColErr Arg Cu");
        Observer.Expect('stmt|try', 'Yes');
        Observer.Expect('stmt|columns', '[<Column name="Op">I1</Column>][<Column name="Sub">Tabc</Column>][<Column name="Len">Sabc</Column>][<Column name="Conv">KZero</Column>][<Column name="Nes">I7</Column>]');
        Observer.Expect('stmt|text', '');
        Observer.Expect('stmt|code', '');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'Yes');
        Observer.Expect('bool|columns', '[<Column name="Op">I1</Column>][<Column name="Sub">Tabc</Column>][<Column name="Len">Sabc</Column>][<Column name="Conv">KZero</Column>][<Column name="Nes">I7</Column>]');
        Observer.Expect('bool|text', '');
        Observer.Expect('bool|code', '');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Cu_Enum()
    // CLAIM: a column whose source is a call of a procedure of a codeunit variable whose argument raises: Enum.FromInteger of an undefined value leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('Enum');
        RunBoth(Report::"RPT ColErr Arg Cu");
        Observer.Expect('stmt|try', 'Yes');
        Observer.Expect('stmt|columns', '[<Column name="Op">I1</Column>][<Column name="Sub">Tabc</Column>][<Column name="Len">Sabc</Column>][<Column name="Conv">K99</Column>][<Column name="Nes">I7</Column>]');
        Observer.Expect('stmt|text', '');
        Observer.Expect('stmt|code', '');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'Yes');
        Observer.Expect('bool|columns', '[<Column name="Op">I1</Column>][<Column name="Sub">Tabc</Column>][<Column name="Len">Sabc</Column>][<Column name="Conv">K99</Column>][<Column name="Nes">I7</Column>]');
        Observer.Expect('bool|text', '');
        Observer.Expect('bool|code', '');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Rec_Ok()
    // CLAIM: a column whose source is a call of a method of a global Record variable, with no error in the argument leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('Ok');
        RunBoth(Report::"RPT ColErr Arg Rec");
        Observer.Expect('stmt|try', 'Yes');
        Observer.Expect('stmt|columns', '[<Column name="Op">I1</Column>][<Column name="Sub">Tabc</Column>][<Column name="Len">Sabc</Column>][<Column name="Conv">KZero</Column>][<Column name="Nes">I7</Column>]');
        Observer.Expect('stmt|text', '');
        Observer.Expect('stmt|code', '');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'Yes');
        Observer.Expect('bool|columns', '[<Column name="Op">I1</Column>][<Column name="Sub">Tabc</Column>][<Column name="Len">Sabc</Column>][<Column name="Conv">KZero</Column>][<Column name="Nes">I7</Column>]');
        Observer.Expect('bool|text', '');
        Observer.Expect('bool|code', '');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Rec_Enum()
    // CLAIM: a column whose source is a call of a method of a global Record variable whose argument raises: Enum.FromInteger of an undefined value leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('Enum');
        RunBoth(Report::"RPT ColErr Arg Rec");
        Observer.Expect('stmt|try', 'Yes');
        Observer.Expect('stmt|columns', '[<Column name="Op">I1</Column>][<Column name="Sub">Tabc</Column>][<Column name="Len">Sabc</Column>][<Column name="Conv">K99</Column>][<Column name="Nes">I7</Column>]');
        Observer.Expect('stmt|text', '');
        Observer.Expect('stmt|code', '');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'Yes');
        Observer.Expect('bool|columns', '[<Column name="Op">I1</Column>][<Column name="Sub">Tabc</Column>][<Column name="Len">Sabc</Column>][<Column name="Conv">K99</Column>][<Column name="Nes">I7</Column>]');
        Observer.Expect('bool|text', '');
        Observer.Expect('bool|code', '');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Report_Ok()
    // CLAIM: a column whose source is a call of a procedure of the report, with no error in the argument leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('Ok');
        RunBoth(Report::"RPT ColErr Arg Report");
        Observer.Expect('stmt|try', 'Yes');
        Observer.Expect('stmt|columns', '[<Column name="Op">I1</Column>][<Column name="Sub">Tabc</Column>][<Column name="Len">Sabc</Column>][<Column name="Conv">KZero</Column>][<Column name="Nes">I7</Column>]');
        Observer.Expect('stmt|text', '');
        Observer.Expect('stmt|code', '');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'Yes');
        Observer.Expect('bool|columns', '[<Column name="Op">I1</Column>][<Column name="Sub">Tabc</Column>][<Column name="Len">Sabc</Column>][<Column name="Conv">KZero</Column>][<Column name="Nes">I7</Column>]');
        Observer.Expect('bool|text', '');
        Observer.Expect('bool|code', '');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Report_Op()
    // CLAIM: a column whose source is a call of a procedure of the report whose argument raises: an Integer div 0 leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('Op');
        RunBoth(Report::"RPT ColErr Arg Report");
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|columns', '');
#if BC28PLUS
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Op'' is not valid. The following error occurred: Attempted to divide by zero.');
#else
        Observer.Expect('stmt|text', 'Attempted to divide by zero.');
#endif
#if BC28PLUS
        Observer.Expect('stmt|code', 'ReportSourceExpression');
#else
        Observer.Expect('stmt|code', 'AL:DivideByZero');
#endif
#if BC28PLUS
        Observer.Expect('bool|try', 'Yes');
#else
        Observer.Expect('bool|try', 'No');
#endif
        Observer.Expect('bool|ok', 'No');
        Observer.Expect('bool|columns', '');
#if BC28PLUS
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Op'' is not valid. The following error occurred: Attempted to divide by zero.');
#else
        Observer.Expect('bool|text', 'Attempted to divide by zero.');
#endif
#if BC28PLUS
        Observer.Expect('bool|code', 'ReportSourceExpression');
#else
        Observer.Expect('bool|code', 'AL:DivideByZero');
#endif
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Report_Substring()
    // CLAIM: a column whose source is a call of a procedure of the report whose argument raises: a Text.Substring out of range leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('Substring');
        RunBoth(Report::"RPT ColErr Arg Report");
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|columns', '');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Sub'' is not valid. The following error occurred: startIndex cannot be larger than length of string. (Parameter ''startIndex'')');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'No');
        Observer.Expect('bool|columns', '');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Sub'' is not valid. The following error occurred: startIndex cannot be larger than length of string. (Parameter ''startIndex'')');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Report_TextLen()
    // CLAIM: a column whose source is a call of a procedure of the report whose argument raises: a Text longer than the Text[5] parameter leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('TextLen');
        RunBoth(Report::"RPT ColErr Arg Report");
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|columns', '');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Len'' is not valid. The following error occurred: The length of the string is 10, but it must be less than or equal to 5 characters. Value: abcdefghij');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'No');
        Observer.Expect('bool|columns', '');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Len'' is not valid. The following error occurred: The length of the string is 10, but it must be less than or equal to 5 characters. Value: abcdefghij');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Report_NestErr()
    // CLAIM: a column whose source is a call of a procedure of the report whose argument raises: a nested procedure call that raises Error leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('NestErr');
        RunBoth(Report::"RPT ColErr Arg Report");
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|columns', '');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Nes'' is not valid. The following error occurred: Inner failed');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'No');
        Observer.Expect('bool|columns', '');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Nes'' is not valid. The following error occurred: Inner failed');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Report_NestEval()
    // CLAIM: a column whose source is a call of a procedure of the report whose argument raises: a nested procedure call whose Evaluate raises leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('NestEval');
        RunBoth(Report::"RPT ColErr Arg Report");
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|columns', '');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Nes'' is not valid. The following error occurred: The value "x" can''t be evaluated into type Integer.');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'No');
        Observer.Expect('bool|columns', '');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Nes'' is not valid. The following error occurred: The value "x" can''t be evaluated into type Integer.');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Cu_Op()
    // CLAIM: a column whose source is a call of a procedure of a codeunit variable whose argument raises: an Integer div 0 leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('Op');
        RunBoth(Report::"RPT ColErr Arg Cu");
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|columns', '');
#if BC28PLUS
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Op'' is not valid. The following error occurred: Attempted to divide by zero.');
#else
        Observer.Expect('stmt|text', 'Attempted to divide by zero.');
#endif
#if BC28PLUS
        Observer.Expect('stmt|code', 'ReportSourceExpression');
#else
        Observer.Expect('stmt|code', 'AL:DivideByZero');
#endif
#if BC28PLUS
        Observer.Expect('bool|try', 'Yes');
#else
        Observer.Expect('bool|try', 'No');
#endif
        Observer.Expect('bool|ok', 'No');
        Observer.Expect('bool|columns', '');
#if BC28PLUS
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Op'' is not valid. The following error occurred: Attempted to divide by zero.');
#else
        Observer.Expect('bool|text', 'Attempted to divide by zero.');
#endif
#if BC28PLUS
        Observer.Expect('bool|code', 'ReportSourceExpression');
#else
        Observer.Expect('bool|code', 'AL:DivideByZero');
#endif
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Cu_Substring()
    // CLAIM: a column whose source is a call of a procedure of a codeunit variable whose argument raises: a Text.Substring out of range leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('Substring');
        RunBoth(Report::"RPT ColErr Arg Cu");
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|columns', '');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Sub'' is not valid. The following error occurred: startIndex cannot be larger than length of string. (Parameter ''startIndex'')');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'No');
        Observer.Expect('bool|columns', '');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Sub'' is not valid. The following error occurred: startIndex cannot be larger than length of string. (Parameter ''startIndex'')');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Cu_TextLen()
    // CLAIM: a column whose source is a call of a procedure of a codeunit variable whose argument raises: a Text longer than the Text[5] parameter leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('TextLen');
        RunBoth(Report::"RPT ColErr Arg Cu");
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|columns', '');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Len'' is not valid. The following error occurred: The length of the string is 10, but it must be less than or equal to 5 characters. Value: abcdefghij');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'No');
        Observer.Expect('bool|columns', '');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Len'' is not valid. The following error occurred: The length of the string is 10, but it must be less than or equal to 5 characters. Value: abcdefghij');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Cu_NestErr()
    // CLAIM: a column whose source is a call of a procedure of a codeunit variable whose argument raises: a nested procedure call that raises Error leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('NestErr');
        RunBoth(Report::"RPT ColErr Arg Cu");
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|columns', '');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Nes'' is not valid. The following error occurred: Inner failed');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'No');
        Observer.Expect('bool|columns', '');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Nes'' is not valid. The following error occurred: Inner failed');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Cu_NestEval()
    // CLAIM: a column whose source is a call of a procedure of a codeunit variable whose argument raises: a nested procedure call whose Evaluate raises leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('NestEval');
        RunBoth(Report::"RPT ColErr Arg Cu");
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|columns', '');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Nes'' is not valid. The following error occurred: The value "x" can''t be evaluated into type Integer.');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'No');
        Observer.Expect('bool|columns', '');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Nes'' is not valid. The following error occurred: The value "x" can''t be evaluated into type Integer.');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Rec_Op()
    // CLAIM: a column whose source is a call of a method of a global Record variable whose argument raises: an Integer div 0 leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('Op');
        RunBoth(Report::"RPT ColErr Arg Rec");
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|columns', '');
#if BC28PLUS
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Op'' is not valid. The following error occurred: Attempted to divide by zero.');
#else
        Observer.Expect('stmt|text', 'Attempted to divide by zero.');
#endif
#if BC28PLUS
        Observer.Expect('stmt|code', 'ReportSourceExpression');
#else
        Observer.Expect('stmt|code', 'AL:DivideByZero');
#endif
#if BC28PLUS
        Observer.Expect('bool|try', 'Yes');
#else
        Observer.Expect('bool|try', 'No');
#endif
        Observer.Expect('bool|ok', 'No');
        Observer.Expect('bool|columns', '');
#if BC28PLUS
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Op'' is not valid. The following error occurred: Attempted to divide by zero.');
#else
        Observer.Expect('bool|text', 'Attempted to divide by zero.');
#endif
#if BC28PLUS
        Observer.Expect('bool|code', 'ReportSourceExpression');
#else
        Observer.Expect('bool|code', 'AL:DivideByZero');
#endif
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Rec_Substring()
    // CLAIM: a column whose source is a call of a method of a global Record variable whose argument raises: a Text.Substring out of range leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('Substring');
        RunBoth(Report::"RPT ColErr Arg Rec");
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|columns', '');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Sub'' is not valid. The following error occurred: startIndex cannot be larger than length of string. (Parameter ''startIndex'')');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'No');
        Observer.Expect('bool|columns', '');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Sub'' is not valid. The following error occurred: startIndex cannot be larger than length of string. (Parameter ''startIndex'')');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Rec_TextLen()
    // CLAIM: a column whose source is a call of a method of a global Record variable whose argument raises: a Text longer than the Text[5] parameter leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('TextLen');
        RunBoth(Report::"RPT ColErr Arg Rec");
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|columns', '');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Len'' is not valid. The following error occurred: The length of the string is 10, but it must be less than or equal to 5 characters. Value: abcdefghij');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'No');
        Observer.Expect('bool|columns', '');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Len'' is not valid. The following error occurred: The length of the string is 10, but it must be less than or equal to 5 characters. Value: abcdefghij');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Rec_NestErr()
    // CLAIM: a column whose source is a call of a method of a global Record variable whose argument raises: a nested procedure call that raises Error leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('NestErr');
        RunBoth(Report::"RPT ColErr Arg Rec");
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|columns', '');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Nes'' is not valid. The following error occurred: Inner failed');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'No');
        Observer.Expect('bool|columns', '');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Nes'' is not valid. The following error occurred: Inner failed');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Arg_Rec_NestEval()
    // CLAIM: a column whose source is a call of a method of a global Record variable whose argument raises: a nested procedure call whose Evaluate raises leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction, as a statement and as Ok := Report.SaveAs.
    begin
        Initialize('NestEval');
        RunBoth(Report::"RPT ColErr Arg Rec");
        Observer.Expect('stmt|try', 'No');
        Observer.Expect('stmt|columns', '');
        Observer.Expect('stmt|text', 'The SourceExpr for report control ''Nes'' is not valid. The following error occurred: The value "x" can''t be evaluated into type Integer.');
        Observer.Expect('stmt|code', 'ReportSourceExpression');
        Observer.Expect('bool|try', 'Yes');
        Observer.Expect('bool|ok', 'No');
        Observer.Expect('bool|columns', '');
        Observer.Expect('bool|text', 'The SourceExpr for report control ''Nes'' is not valid. The following error occurred: The value "x" can''t be evaluated into type Integer.');
        Observer.Expect('bool|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Info_Mode2()
    // CLAIM: Error(ErrorInfo) with Message set to an empty text in the procedure of a column source (a procedure of the report, of a codeunit variable and of a global Record variable) leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction (statement form).
    begin
        InitializeMode(2, 1);
        InfoOne(Report::"RPT ColErr Info Report", 'report');
        InfoOne(Report::"RPT ColErr Info Cu", 'cu');
        InfoOne(Report::"RPT ColErr Info Rec", 'rec');
        Observer.Expect('report|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('report|code', 'ReportSourceExpression');
        Observer.Expect('cu|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('cu|code', 'ReportSourceExpression');
        Observer.Expect('rec|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('rec|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Info_Mode3()
    // CLAIM: Error(ErrorInfo) with an empty Message and a Title in the procedure of a column source (a procedure of the report, of a codeunit variable and of a global Record variable) leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction (statement form).
    begin
        InitializeMode(3, 1);
        InfoOne(Report::"RPT ColErr Info Report", 'report');
        InfoOne(Report::"RPT ColErr Info Cu", 'cu');
        InfoOne(Report::"RPT ColErr Info Rec", 'rec');
        Observer.Expect('report|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('report|code', 'ReportSourceExpression');
        Observer.Expect('cu|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('cu|code', 'ReportSourceExpression');
        Observer.Expect('rec|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('rec|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Info_Mode4()
    // CLAIM: Error(ErrorInfo) with an empty Message and a DetailedMessage in the procedure of a column source (a procedure of the report, of a codeunit variable and of a global Record variable) leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction (statement form).
    begin
        InitializeMode(4, 1);
        InfoOne(Report::"RPT ColErr Info Report", 'report');
        InfoOne(Report::"RPT ColErr Info Cu", 'cu');
        InfoOne(Report::"RPT ColErr Info Rec", 'rec');
        Observer.Expect('report|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('report|code', 'ReportSourceExpression');
        Observer.Expect('cu|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('cu|code', 'ReportSourceExpression');
        Observer.Expect('rec|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('rec|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Info_Mode5()
    // CLAIM: Error(ErrorInfo) with an empty Message, a custom dimension and a Verbosity in the procedure of a column source (a procedure of the report, of a codeunit variable and of a global Record variable) leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction (statement form).
    begin
        InitializeMode(5, 1);
        InfoOne(Report::"RPT ColErr Info Report", 'report');
        InfoOne(Report::"RPT ColErr Info Cu", 'cu');
        InfoOne(Report::"RPT ColErr Info Rec", 'rec');
        Observer.Expect('report|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('report|code', 'ReportSourceExpression');
        Observer.Expect('cu|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('cu|code', 'ReportSourceExpression');
        Observer.Expect('rec|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('rec|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Info_Mode6()
    // CLAIM: Error(ErrorInfo) with no Message but a Title, a DetailedMessage and Collectible in the procedure of a column source (a procedure of the report, of a codeunit variable and of a global Record variable) leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction (statement form).
    begin
        InitializeMode(6, 1);
        InfoOne(Report::"RPT ColErr Info Report", 'report');
        InfoOne(Report::"RPT ColErr Info Cu", 'cu');
        InfoOne(Report::"RPT ColErr Info Rec", 'rec');
        Observer.Expect('report|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('report|code', 'ReportSourceExpression');
        Observer.Expect('cu|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('cu|code', 'ReportSourceExpression');
        Observer.Expect('rec|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('rec|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure NoArgs_Report_Paren()
    // CLAIM: a column whose source is a call without arguments (with parentheses) of a procedure of the report writes its value when the call raises nothing, and leaves the text and code observed here when it raises, Report.SaveAs as Xml in a TryFunction (statement form).
    begin
        InitializeMode(0, 1);
        Observer.Observe('ok', '');
        NoArgsOne(Report::"RPT ColErr NoArgs Report Paren", 'noerr');
        InitializeMode(0, 0);
        NoArgsOne(Report::"RPT ColErr NoArgs Report Paren", 'err');
        Observer.Expect('err|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: No-arg failure');
        Observer.Expect('err|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure NoArgs_Report_Bare()
    // CLAIM: a column whose source is a call without arguments (without parentheses) of a procedure of the report writes its value when the call raises nothing, and leaves the text and code observed here when it raises, Report.SaveAs as Xml in a TryFunction (statement form).
    begin
        InitializeMode(0, 1);
        Observer.Observe('ok', '');
        NoArgsOne(Report::"RPT ColErr NoArgs Report Bare", 'noerr');
        InitializeMode(0, 0);
        NoArgsOne(Report::"RPT ColErr NoArgs Report Bare", 'err');
        Observer.Expect('err|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: No-arg failure');
        Observer.Expect('err|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure NoArgs_Cu_Paren()
    // CLAIM: a column whose source is a call without arguments (with parentheses) of a procedure of a codeunit variable writes its value when the call raises nothing, and leaves the text and code observed here when it raises, Report.SaveAs as Xml in a TryFunction (statement form).
    begin
        InitializeMode(0, 1);
        Observer.Observe('ok', '');
        NoArgsOne(Report::"RPT ColErr NoArgs Cu Paren", 'noerr');
        InitializeMode(0, 0);
        NoArgsOne(Report::"RPT ColErr NoArgs Cu Paren", 'err');
        Observer.Expect('err|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: No-arg failure');
        Observer.Expect('err|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure NoArgs_Cu_Bare()
    // CLAIM: a column whose source is a call without arguments (without parentheses) of a procedure of a codeunit variable writes its value when the call raises nothing, and leaves the text and code observed here when it raises, Report.SaveAs as Xml in a TryFunction (statement form).
    begin
        InitializeMode(0, 1);
        Observer.Observe('ok', '');
        NoArgsOne(Report::"RPT ColErr NoArgs Cu Bare", 'noerr');
        InitializeMode(0, 0);
        NoArgsOne(Report::"RPT ColErr NoArgs Cu Bare", 'err');
        Observer.Expect('err|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: No-arg failure');
        Observer.Expect('err|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure NoArgs_Rec_Paren()
    // CLAIM: a column whose source is a call without arguments (with parentheses) of a method of a global Record variable writes its value when the call raises nothing, and leaves the text and code observed here when it raises, Report.SaveAs as Xml in a TryFunction (statement form).
    begin
        InitializeMode(0, 1);
        Observer.Observe('ok', '');
        NoArgsOne(Report::"RPT ColErr NoArgs Rec Paren", 'noerr');
        InitializeMode(0, 0);
        NoArgsOne(Report::"RPT ColErr NoArgs Rec Paren", 'err');
        Observer.Expect('err|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: No-arg failure');
        Observer.Expect('err|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure NoArgs_Rec_Bare()
    // CLAIM: a column whose source is a call without arguments (without parentheses) of a method of a global Record variable writes its value when the call raises nothing, and leaves the text and code observed here when it raises, Report.SaveAs as Xml in a TryFunction (statement form).
    begin
        InitializeMode(0, 1);
        Observer.Observe('ok', '');
        NoArgsOne(Report::"RPT ColErr NoArgs Rec Bare", 'noerr');
        InitializeMode(0, 0);
        NoArgsOne(Report::"RPT ColErr NoArgs Rec Bare", 'err');
        Observer.Expect('err|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: No-arg failure');
        Observer.Expect('err|code', 'ReportSourceExpression');
        Observer.Verify();
    end;

    [Test]
    procedure Info_Mode1()
    // CLAIM: Error(ErrorInfo) with no property set in the procedure of a column source (a procedure of the report, of a codeunit variable and of a global Record variable) leaves the text and code observed here, Report.SaveAs as Xml in a TryFunction (statement form).
    begin
        InitializeMode(1, 1);
        InfoOne(Report::"RPT ColErr Info Report", 'report');
        InfoOne(Report::"RPT ColErr Info Cu", 'cu');
        InfoOne(Report::"RPT ColErr Info Rec", 'rec');
        Observer.Expect('report|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('report|code', 'ReportSourceExpression');
        Observer.Expect('cu|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('cu|code', 'ReportSourceExpression');
        Observer.Expect('rec|text', 'The SourceExpr for report control ''Val'' is not valid. The following error occurred: Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException'' was thrown.');
        Observer.Expect('rec|code', 'ReportSourceExpression');
        Observer.Verify();
    end;
}
