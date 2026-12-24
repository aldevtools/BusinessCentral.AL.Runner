codeunit 50101 T2
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('H4')]
    procedure T4()
    begin
        Report.Run(Report::R4);
    end;

    [Test]
    [HandlerFunctions('H5')]
    procedure T5()
    begin
        Report.Run(Report::R5);
    end;

    [RequestPageHandler]
    procedure H4(var P: TestRequestPage R4)
    begin
        if P.I.AsInteger() <> 3 then
            Error('int %1', P.I.Value());
        P.T.SetValue('abc');
        if P.T.Value() <> 'abc' then
            Error('text %1', P.T.Value());
        P.O.SetValue('B');
        if P.O.Value() <> 'B' then
            Error('opt %1', P.O.Value());
        P.Arr.SetValue(2.5);
        if P.Arr.AsDecimal() <> 2.5 then
            Error('arr %1', P.Arr.Value());
        if not P.V.Visible() then
            Error('vis');
        if not P.V.Enabled() then
            Error('en');
        P.I.SetValue(0);
        if P.V.Enabled() then
            Error('en2');
        if not P.C.Editable() then
            Error('ed');
        P.C.SetValue('x');
        if P.C.Value() <> 'X' then
            Error('code %1', P.C.Value());
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure H5(var P: TestRequestPage R5)
    begin
        P.X.SetValue(7);
        if P.X.AsInteger() <> 7 then
            Error('ext');
        P.OK().Invoke();
    end;

}
