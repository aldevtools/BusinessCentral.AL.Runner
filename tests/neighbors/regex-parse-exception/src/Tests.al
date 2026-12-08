// System Application's Regex codeunit with a pattern that does not parse, caught three ways, next to the calls
// main already runs: a valid pattern, and an invalid one through Replace and Split.
codeunit 50820 "RPX Tests"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    local procedure Shape(): Text
    begin
        exit(GetLastErrorCode() + '|' + Format(GetLastErrorText().StartsWith(
            'A call to System.Text.RegularExpressions.Regex failed with this message: ')));
    end;

    [Test]
    procedure IsMatch_InvalidPattern_AssertError()
    var
        Regex: Codeunit Regex;
    begin
        asserterror Regex.IsMatch('ABC', '[invalid(');
        Check(Shape(), 'DotNetInvoke:RegexParse|Yes');
    end;

    [Test]
    procedure IsMatch_InvalidPattern_TryFunction()
    var
        Matched: Boolean;
    begin
        ClearLastError();
        Check(Format(TryIsMatch('ABC', '(unclosed', Matched)) + '|' + Shape(), 'No|DotNetInvoke:RegexParse|Yes');
    end;

    [Test]
    procedure IsMatch_InvalidPattern_Uncaught()
    var
        Regex: Codeunit Regex;
    begin
        Regex.IsMatch('ABC', '[invalid(');
    end;

    [Test]
    procedure Replace_InvalidPattern_AssertError()
    var
        Regex: Codeunit Regex;
    begin
        asserterror Regex.Replace('ABC', '[invalid(', 'x');
        Check(Shape(), 'DotNetInvoke:RegexParse|Yes');
    end;

    [TryFunction]
    local procedure TryIsMatch(Input: Text; Pattern: Text; var Matched: Boolean)
    var
        Regex: Codeunit Regex;
    begin
        Matched := Regex.IsMatch(Input, Pattern);
    end;
}

// A valid pattern, apart from the tests main refuses.
codeunit 50821 "RPX Neighbor Tests"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure IsMatch_ValidPattern()
    var
        Regex: Codeunit Regex;
    begin
        Check(Format(Regex.IsMatch('ABC', '^A[B-C]+$')), 'Yes');
    end;
}
