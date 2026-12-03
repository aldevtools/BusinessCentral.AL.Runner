// Review round 1 of PR 10196 (issue 10185): [Scope(@'Cloud')] does not compile on BC (AL0112, must-not-compile 4010 of corpus
// pull request 1892). Main compiles it and runs the test; head stops the app with AL0112.
codeunit 50120 "Verbatim Scope"
{
    Subtype = Test;

    [Scope(@'Cloud')]
    procedure ScopedVerbatim(): Integer
    begin
        exit(1);
    end;

    [Test]
    procedure ScopeCloudVerbatimDoesNotCompile()
    begin
        if ScopedVerbatim() <> 1 then
            Error('expected 1');
    end;
}
