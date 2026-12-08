dotnet
{
    assembly("System")
    {
        type("System.Text.RegularExpressions.Regex"; RpxRegex) { }
        type("System.Text.RegularExpressions.RegexOptions"; RpxRegexOptions) { }
    }
}

// The DotNet Regex constructor called directly with a pattern that does not parse: one argument is the shape the corpus
// measured, two arguments (pattern and options) is not.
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
