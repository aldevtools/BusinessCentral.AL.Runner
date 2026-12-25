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

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}
