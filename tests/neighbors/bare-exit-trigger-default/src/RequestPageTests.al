// Its own codeunit, run last: main leaves this request page open.
codeunit 78661 "Neighbors Bare Exit RP Tests"
{
    Subtype = Test;

    var
        S: Codeunit "Neighbors BE State";

    [Test]
    [HandlerFunctions('ReportHandler')]
    procedure CloseBareRequestPage()
    begin
        S.Init('');
        Report.RunModal(Report::"Neighbors BE Report", true);
        if S.Trace() <> 'q;pre;' then
            Error('got <%1>', S.Trace());
    end;

    [RequestPageHandler]
    procedure ReportHandler(var R: TestRequestPage "Neighbors BE Report")
    begin
        R.OK().Invoke();
    end;
}
