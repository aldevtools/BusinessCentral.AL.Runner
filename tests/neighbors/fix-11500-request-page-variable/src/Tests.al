codeunit 50100 T
{
    Subtype = Test;

    var
        Got: Boolean;

    [Test]
    [HandlerFunctions('H1')]
    procedure T1()
    begin
        Report.Run(Report::R1);
        if not Got then
            Error('lost');
    end;

    [Test]
    [HandlerFunctions('H2')]
    procedure T2()
    begin
        Report.Run(Report::R2);
        if not Got then
            Error('lost');
    end;

    [Test]
    [HandlerFunctions('H3')]
    procedure T3()
    begin
        Report.Run(Report::R3);
        if not Got then
            Error('lost');
    end;

    [RequestPageHandler]
    procedure H1(var P: TestRequestPage R1)
    begin
        P.A.SetValue(true);
        Got := P.A.AsBoolean();
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure H2(var P: TestRequestPage R2)
    begin
        P.A.SetValue(true);
        Got := P.A.AsBoolean();
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure H3(var P: TestRequestPage R3)
    begin
        P.A.SetValue(true);
        Got := P.A.AsBoolean();
        P.B.SetValue(false);
        Got := Got and not P.A.AsBoolean();
        P.C.SetValue(true);
        Got := Got and P.C.AsBoolean();
        P.OK().Invoke();
    end;
}
