// The test codeunit names no subscriber codeunit and no log (al-runner issue 12564).
codeunit 50130 "N Bound Tests"
{
    Subtype = Test;
    var
        Help: Codeunit "N Help";

    local procedure Check(Want: Integer; Got: Integer) begin if Want <> Got then Error('want %1 calls, got %2', Want, Got); end;

    local procedure Save(Rep: Integer; Fmt: ReportFormat)
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        Ok: Boolean;
    begin
        TempBlob.CreateOutStream(O);
        Ok := Report.SaveAs(Rep, '', Fmt, O);
    end;

    local procedure BoundSave(Rep: Integer; Fmt: ReportFormat)
    begin
        Help.Reset();
        Help.BindReady();
        Save(Rep, Fmt);
        Check(1, Help.Calls());
    end;

    [Test] procedure Rdlc_Pdf() begin BoundSave(Report::"N Rdlc", ReportFormat::Pdf); end;
    [Test] procedure Word_Word() begin BoundSave(Report::"N Word", ReportFormat::Word); end;
    [Test] procedure Word_Html() begin BoundSave(Report::"N Word", ReportFormat::Html); end;
    [Test] procedure Excel_Excel() begin BoundSave(Report::"N Excel", ReportFormat::Excel); end;
    // Main raises the event for an RDLC report saved as Xml.
    [Test] procedure Rdlc_Xml() begin BoundSave(Report::"N Rdlc", ReportFormat::Xml); end;
    // Main raises nothing for a report without a layout and does not refuse (runner PR 12547 serves it).
    [Test] procedure NoLayout_Xml() begin BoundSave(Report::"N No Layout", ReportFormat::Xml); end;

    [Test]
    procedure Word_Html_SingleInstanceBinder()
    var
        Shared: Codeunit "N Shared Help";
    begin
        Help.Reset();
        Shared.BindReady();
        Save(Report::"N Word", ReportFormat::Html);
        Shared.UnbindReady();
        Check(1, Help.Calls());
    end;

    [Test] procedure Word_Run() begin Help.Reset(); Help.BindReady(); Report.Run(Report::"N Word", false); Check(1, Help.Calls()); end;
    [Test] procedure Caption_Bound() var T: Text; begin Help.Reset(); Help.BindCaption(); T := CaptionClassTranslate('3,N one'); Check(1, Help.Calls()); end;
    [Test] procedure Caption_NeverBound() var T: Text; begin Help.Reset(); T := CaptionClassTranslate('3,N two'); T := CaptionClassTranslate('3,N two'); Check(0, Help.Calls()); end;
    [Test] procedure Caption_TranslatedBeforeTheBind() var T: Text; begin Help.Reset(); T := CaptionClassTranslate('3,N three'); Help.BindCaption(); T := CaptionClassTranslate('3,N three'); Check(1, Help.Calls()); end;

    local procedure ShowAmount()
    var
        R: Record "N Row";
        L: TestPage "N List";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Amount := 1234.5;
        R.Insert();
        L.OpenEdit();
        if L.AmountCtl.Value() <> '1,234.50' then
            Error('got %1', L.AmountCtl.Value());
    end;

    [Test] procedure Format_Bound() begin Help.Reset(); Help.BindFormat(); ShowAmount(); end;
    [Test] procedure Format_NeverBound() begin Help.Reset(); ShowAmount(); end;
}

// Apart from the tests above: a refused test can leave the SingleInstance binder's subscriber bound.
codeunit 50129 "N Unbound Tests"
{
    Subtype = Test;
    var
        Help: Codeunit "N Help";

    local procedure Save()
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        Ok: Boolean;
    begin
        TempBlob.CreateOutStream(O);
        Ok := Report.SaveAs(Report::"N Word", '', ReportFormat::Html, O);
        if Help.Calls() <> 0 then
            Error('the subscriber was called');
    end;

    [Test] procedure Word_Html_NeverBound() begin Save(); end;
    [Test] procedure Word_Html_UnboundBefore() begin Help.BindReady(); Help.UnbindReady(); Save(); end;
}

// The control: the test codeunit declares the subscriber codeunit, which main sees already.
codeunit 50131 "N Declared Tests"
{
    Subtype = Test;

    [Test]
    procedure Word_Html_Declared()
    var
        Ready: Codeunit "N Ready Sub";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        Ok: Boolean;
    begin
        BindSubscription(Ready);
        TempBlob.CreateOutStream(O);
        Ok := Report.SaveAs(Report::"N Word", '', ReportFormat::Html, O);
        Error('the save ran');
    end;
}
