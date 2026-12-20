// One test per shape, each in a codeunit of its own (a refused test leaves its codeunit's later tests not run).

codeunit 97620 "NMU Layout Unbound"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Layout_Unbound()
    var
        Log: Codeunit "NMU Log ML";
        Subs: Codeunit "NMU Manual Layout";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        TempRow.Data.CreateOutStream(OutS);
        if not Report.SaveAs(Report::"NMU Rep", '', ReportFormat::Pdf, OutS) then
            Error('SaveAs returned false');
        if not TempRow.Data.HasValue() then
            Error('no document');
    end;
}

codeunit 97621 "NMU Layout Bound"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Layout_Bound()
    var
        Log: Codeunit "NMU Log ML";
        Subs: Codeunit "NMU Manual Layout";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        TempRow.Data.CreateOutStream(OutS);
        BindSubscription(Subs);
        if not Report.SaveAs(Report::"NMU Rep", '', ReportFormat::Pdf, OutS) then
            Error('SaveAs returned false');
        UnbindSubscription(Subs);
        if not TempRow.Data.HasValue() then
            Error('no document');
    end;
}

codeunit 97622 "NMU Layout AfterUnbind"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Layout_AfterUnbind()
    var
        Log: Codeunit "NMU Log ML";
        Subs: Codeunit "NMU Manual Layout";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        TempRow.Data.CreateOutStream(OutS);
        BindSubscription(Subs);
        UnbindSubscription(Subs);
        if not Report.SaveAs(Report::"NMU Rep", '', ReportFormat::Pdf, OutS) then
            Error('SaveAs returned false');
        if not TempRow.Data.HasValue() then
            Error('no document');
    end;
}

codeunit 97623 "NMU Layout Static"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Layout_Static()
    var
        Log: Codeunit "NMU Log SL";
        Subs: Codeunit "NMU Static Layout";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        TempRow.Data.CreateOutStream(OutS);
        if not Report.SaveAs(Report::"NMU Rep", '', ReportFormat::Pdf, OutS) then
            Error('SaveAs returned false');
        if not TempRow.Data.HasValue() then
            Error('no document');
    end;
}

codeunit 97630 "NMU Caption Unbound"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Caption_Unbound()
    var
        Log: Codeunit "NMU Log MC";
        Subs: Codeunit "NMU Manual Caption";
        Row: Record "NMU Row";
        Card: TestPage "NMU Card";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Card.OpenView();
        if Card.ClsCtl.Caption() <> 'Lit cap' then
            Error('caption was %1', Card.ClsCtl.Caption());
        Card.Close();
    end;
}

codeunit 97631 "NMU Caption Bound"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Caption_Bound()
    var
        Log: Codeunit "NMU Log MC";
        Subs: Codeunit "NMU Manual Caption";
        Row: Record "NMU Row";
        Card: TestPage "NMU Card";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        BindSubscription(Subs);
        Card.OpenView();
        if Card.ClsCtl.Caption() <> 'Lit cap' then
            Error('caption was %1', Card.ClsCtl.Caption());
        Card.Close();
        UnbindSubscription(Subs);
    end;
}

codeunit 97632 "NMU Caption AfterUnbind"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Caption_AfterUnbind()
    var
        Log: Codeunit "NMU Log MC";
        Subs: Codeunit "NMU Manual Caption";
        Row: Record "NMU Row";
        Card: TestPage "NMU Card";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        BindSubscription(Subs);
        UnbindSubscription(Subs);
        Card.OpenView();
        if Card.ClsCtl.Caption() <> 'Lit cap' then
            Error('caption was %1', Card.ClsCtl.Caption());
        Card.Close();
    end;
}

codeunit 97633 "NMU Caption Static"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Caption_Static()
    var
        Log: Codeunit "NMU Log SC";
        Subs: Codeunit "NMU Static Caption";
        Row: Record "NMU Row";
        Card: TestPage "NMU Card";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Card.OpenView();
        if Card.ClsCtl.Caption() <> 'Lit cap' then
            Error('caption was %1', Card.ClsCtl.Caption());
        Card.Close();
    end;
}
