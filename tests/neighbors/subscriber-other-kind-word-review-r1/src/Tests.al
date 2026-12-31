// Raising the event alone must reach the subscriber of the dependency app, so no other test may use these objects, and
// flags.txt turns the compile cache off (with it the whole dependency app is compiled).
codeunit 53950 "NB KW Dep Tests"
{
    Subtype = Test;

    [Test]
    procedure Call_DepSubscriber_SameId()
    var
        WithTheId: Codeunit "NB KW Dep Id";
    begin
        Check(WithTheId.Raise(), 'DepReportWord;');
    end;

    [Test]
    procedure Call_DepSubscriber_SameName()
    var
        WithTheName: Codeunit "NB KW Dep Rep 2";
    begin
        Check(WithTheName.Raise(), '');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got <%1> expected <%2>', Actual, Expected);
    end;
}
