// One test per shape, each in a codeunit of its own (a refused test leaves its codeunit's later tests not run).

codeunit 97650 "NMU Bind Init SaveAs"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Bind_Init_SaveAs()
    var
        Log: Codeunit "NMU Log ML";
        Mode: Codeunit "NMU Mode";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Mode.SetMode(1);
        if not Report.SaveAs(Report::"NMU Bind Rep", '', ReportFormat::Pdf, OutS) then
            Error('SaveAs returned false');
    end;
}

codeunit 97651 "NMU Bind Pre SaveAs"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Bind_Pre_SaveAs()
    var
        Log: Codeunit "NMU Log ML";
        Mode: Codeunit "NMU Mode";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Mode.SetMode(2);
        if not Report.SaveAs(Report::"NMU Bind Rep", '', ReportFormat::Pdf, OutS) then
            Error('SaveAs returned false');
    end;
}

codeunit 97652 "NMU Bind Item SaveAs"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Bind_Item_SaveAs()
    var
        Log: Codeunit "NMU Log ML";
        Mode: Codeunit "NMU Mode";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Mode.SetMode(3);
        if not Report.SaveAs(Report::"NMU Bind Rep", '', ReportFormat::Pdf, OutS) then
            Error('SaveAs returned false');
    end;
}

codeunit 97653 "NMU Bind Post SaveAs"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Bind_Post_SaveAs()
    var
        Log: Codeunit "NMU Log ML";
        Mode: Codeunit "NMU Mode";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Mode.SetMode(4);
        if not Report.SaveAs(Report::"NMU Bind Rep", '', ReportFormat::Pdf, OutS) then
            Error('SaveAs returned false');
    end;
}

codeunit 97654 "NMU Bind Init Run"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Bind_Init_Run()
    var
        Log: Codeunit "NMU Log ML";
        Mode: Codeunit "NMU Mode";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        Mode.SetMode(1);
        Report.Run(Report::"NMU Bind Rep", false, false);
    end;

}

codeunit 97655 "NMU Bind Pre Run"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Bind_Pre_Run()
    var
        Log: Codeunit "NMU Log ML";
        Mode: Codeunit "NMU Mode";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        Mode.SetMode(2);
        Report.Run(Report::"NMU Bind Rep", false, false);
    end;

}

codeunit 97656 "NMU Bind Item Run"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Bind_Item_Run()
    var
        Log: Codeunit "NMU Log ML";
        Mode: Codeunit "NMU Mode";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        Mode.SetMode(3);
        Report.Run(Report::"NMU Bind Rep", false, false);
    end;

}

codeunit 97657 "NMU Bind Post Run"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Bind_Post_Run()
    var
        Log: Codeunit "NMU Log ML";
        Mode: Codeunit "NMU Mode";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        Mode.SetMode(4);
        Report.Run(Report::"NMU Bind Rep", false, false);
    end;

}

codeunit 97658 "NMU Bind Init Page"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Bind_Init_Page()
    var
        Log: Codeunit "NMU Log ML";
        Mode: Codeunit "NMU Mode";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        Mode.SetMode(1);
        Report.Run(Report::"NMU Bind Rep", true, false);
    end;

    [RequestPageHandler]
    procedure Handler(var RP: TestRequestPage "NMU Bind Rep")
    begin
        RP.SaveAsPdf('nmu-bind.pdf');
    end;
}

codeunit 97659 "NMU Bind Pre Page"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Bind_Pre_Page()
    var
        Log: Codeunit "NMU Log ML";
        Mode: Codeunit "NMU Mode";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        Mode.SetMode(2);
        Report.Run(Report::"NMU Bind Rep", true, false);
    end;

    [RequestPageHandler]
    procedure Handler(var RP: TestRequestPage "NMU Bind Rep")
    begin
        RP.SaveAsPdf('nmu-bind.pdf');
    end;
}

codeunit 97660 "NMU Bind Item Page"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Bind_Item_Page()
    var
        Log: Codeunit "NMU Log ML";
        Mode: Codeunit "NMU Mode";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        Mode.SetMode(3);
        Report.Run(Report::"NMU Bind Rep", true, false);
    end;

    [RequestPageHandler]
    procedure Handler(var RP: TestRequestPage "NMU Bind Rep")
    begin
        RP.SaveAsPdf('nmu-bind.pdf');
    end;
}

codeunit 97661 "NMU Bind Post Page"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Bind_Post_Page()
    var
        Log: Codeunit "NMU Log ML";
        Mode: Codeunit "NMU Mode";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        Mode.SetMode(4);
        Report.Run(Report::"NMU Bind Rep", true, false);
    end;

    [RequestPageHandler]
    procedure Handler(var RP: TestRequestPage "NMU Bind Rep")
    begin
        RP.SaveAsPdf('nmu-bind.pdf');
    end;
}

codeunit 97670 "NMU Translate Bind Translate"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Translate_Bind_Translate()
    var
        Log: Codeunit "NMU Log MC";
        Subs: Codeunit "NMU Manual Caption";
        First: Text;
        Second: Text;
    begin
        First := CaptionClassTranslate('3,Lit cap');
        BindSubscription(Subs);
        Second := CaptionClassTranslate('3,Lit cap');
        UnbindSubscription(Subs);
        if First <> Second then
            Error('%1 <> %2', First, Second);
    end;
}

codeunit 97671 "NMU Translate Bind Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Translate_Bind_OtherText()
    var
        Log: Codeunit "NMU Log MC";
        Subs: Codeunit "NMU Manual Caption";
        First: Text;
        Second: Text;
    begin
        First := CaptionClassTranslate('3,Lit cap');
        BindSubscription(Subs);
        Second := CaptionClassTranslate('3,Other cap');
        UnbindSubscription(Subs);
        if First = Second then
            Error('same');
    end;
}

codeunit 97672 "NMU Translate Twice Unbound"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Translate_Twice_Unbound()
    var
        Log: Codeunit "NMU Log MC";
        Subs: Codeunit "NMU Manual Caption";
    begin
        if CaptionClassTranslate('3,Lit cap') <> CaptionClassTranslate('3,Lit cap') then
            Error('differ');
    end;
}

codeunit 97673 "NMU Page Open Bind Stmt"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Page_Open_Bind_Statement()
    var
        Log: Codeunit "NMU Log MC";
        Subs: Codeunit "NMU Manual Caption";
        Card: TestPage "NMU Card";
        First: Text;
        Second: Text;
    begin
        Card.OpenView();
        Card.Close();
        BindSubscription(Subs);
        Second := CaptionClassTranslate('3,Lit cap');
        UnbindSubscription(Subs);
    end;
}

codeunit 97674 "NMU Page Cap Bind Stmt"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Page_Caption_Bind_Statement()
    var
        Log: Codeunit "NMU Log MC";
        Subs: Codeunit "NMU Manual Caption";
        Card: TestPage "NMU Card";
        First: Text;
        Second: Text;
    begin
        Card.OpenView();
        First := Card.ClsCtl.Caption();
        BindSubscription(Subs);
        Second := CaptionClassTranslate('3,Lit cap');
        UnbindSubscription(Subs);
        Card.Close();
    end;
}

codeunit 97675 "NMU Page Open Stmt Unbound"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Page_Open_Statement_Unbound()
    var
        Log: Codeunit "NMU Log MC";
        Subs: Codeunit "NMU Manual Caption";
        Card: TestPage "NMU Card";
        First: Text;
        Second: Text;
    begin
        Card.OpenView();
        Second := CaptionClassTranslate('3,Lit cap');
        Card.Close();
    end;
}

codeunit 97676 "NMU Page Open Bind Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Page_Open_Bind_Other_Statement()
    var
        Log: Codeunit "NMU Log MC";
        Subs: Codeunit "NMU Manual Caption";
        Card: TestPage "NMU Card";
        First: Text;
        Second: Text;
    begin
        Card.OpenView();
        Card.Close();
        BindSubscription(Subs);
        Second := CaptionClassTranslate('3,Other cap');
        UnbindSubscription(Subs);
    end;
}

codeunit 97677 "NMU Lang Item SaveAs"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Lang_Item_SaveAs()
    var
        Log: Codeunit "NMU Log ML";
        Mode: Codeunit "NMU Mode";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        TempRow.Data.CreateOutStream(OutS);
        Mode.SetMode(5);
        Report.SaveAs(Report::"NMU Bind Rep", '', ReportFormat::Pdf, OutS);
        GlobalLanguage(1033);
    end;
}

codeunit 97678 "NMU Lang Item Run"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Lang_Item_Run()
    var
        Log: Codeunit "NMU Log ML";
        Mode: Codeunit "NMU Mode";
        TempRow: Record "NMU Row" temporary;
        OutS: OutStream;
    begin
        Mode.SetMode(5);
        Report.Run(Report::"NMU Bind Rep", false, false);
        GlobalLanguage(1033);
    end;
}
