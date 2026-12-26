// Shapes nobody measured: refused. Main gives the FlowField's own caption for those over a FlowField.
codeunit 50122 "QFNB Refused Tests"
{
    Subtype = Test;

    [Test]
    procedure MaxSystemFieldCzech()
    var
        Q: Query "QFNB Flow";
        Language: Integer;
    begin
        Language := GlobalLanguage();
        GlobalLanguage(1029);
        AreEqual('x', Q.ColumnCaption(Created));
        GlobalLanguage(Language);
    end;

    [Test]
    procedure LookupCaptionMLChinese()
    var
        Q: Query "QFNB Flow";
        Language: Integer;
    begin
        Language := GlobalLanguage();
        GlobalLanguage(2052);
        AreEqual('x', Q.ColumnCaption(TwoLanguages));
        GlobalLanguage(Language);
    end;

    // The language of the running report was the session's until a report inside it changed the session's.
    [Test]
    procedure LookupLanguageReplacedInInnerReport()
    var
        Outer: Report "QFNB Session Language";
        Names: List of [Text];
    begin
        GlobalLanguage(1036);
        Outer.Prepare(1036, 1031, true, Names);
        Outer.Run();
        GlobalLanguage(1033);
        AreEqual('x', Names.Get(1));
    end;

    // The Swedish file of the base app was written for an app of another name: BC takes its unit, beside a CaptionML too.
    [Test]
    procedure LookupCaptionMLFileOfAnotherAppSwedish()
    var
        Q: Query "QFNB Setter Flow";
        Language: Integer;
    begin
        Language := GlobalLanguage();
        GlobalLanguage(1053);
        AreEqual('Base Two sv', Q.ColumnCaption(BaseTwoLanguages));
        GlobalLanguage(Language);
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}
