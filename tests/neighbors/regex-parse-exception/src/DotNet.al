dotnet
{
    assembly("mscorlib")
    {
        type("System.TimeSpan"; RpxTimeSpan) { }
    }

    assembly("System")
    {
        type("System.Text.RegularExpressions.Regex"; RpxRegex) { }
        type("System.Text.RegularExpressions.RegexOptions"; RpxRegexOptions) { }
    }
}

// The DotNet Regex constructor called directly with a pattern that does not parse: the one-argument and the three-argument
// overloads are measured (the three-argument one through System Application), the two-argument one (pattern and options) is not.
codeunit 50822 "RPX Direct Tests"
{
    Subtype = Test;

    [Test]
    procedure Ctor_OneArgument_InvalidPattern_AssertError()
    var
        Rx: DotNet RpxRegex;
    begin
        asserterror Rx := Rx.Regex('[a-');
        if GetLastErrorCode() <> 'DotNetInvoke:RegexParse' then
            Error('got %1', GetLastErrorCode());
    end;

    [Test]
    procedure Ctor_OneArgument_InvalidPattern_TryFunction()
    begin
        ClearLastError();
        if TryOneArgument('[a-') then
            Error('answered true');
        if GetLastErrorCode() <> 'DotNetInvoke:RegexParse' then
            Error('got %1', GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryOneArgument(Pattern: Text)
    var
        Rx: DotNet RpxRegex;
    begin
        Rx := Rx.Regex(Pattern);
    end;

    [Test]
    procedure Ctor_ThreeArguments_InvalidPattern_AssertError()
    var
        Rx: DotNet RpxRegex;
        Opts: DotNet RpxRegexOptions;
        Ts: DotNet RpxTimeSpan;
    begin
        Opts := Opts.None;
        Ts := Ts.FromSeconds(1);
        asserterror Rx := Rx.Regex('[a-', Opts, Ts);
        if GetLastErrorCode() <> 'DotNetInvoke:RegexParse' then
            Error('got %1', GetLastErrorCode());
    end;

    [Test]
    procedure Ctor_TwoArguments_InvalidPattern_AssertError()
    var
        Rx: DotNet RpxRegex;
        Opts: DotNet RpxRegexOptions;
    begin
        Opts := Opts.IgnoreCase;
        asserterror Rx := Rx.Regex('[a-', Opts);
        if GetLastErrorCode() <> 'DotNetInvoke:RegexParse' then
            Error('got %1', GetLastErrorCode());
    end;
}
