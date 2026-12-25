// Shapes nobody measured: refused. Main gives the FlowField's own caption for those over a FlowField.
codeunit 50122 "QFNB Refused Tests"
{
    Subtype = Test;

    [Test]
    procedure NormalNoComma()
    var
        Q: Query "QFNB Normal";
    begin
        AreEqual('x', Q.ColumnCaption(NoComma));
        Q.SetRange(NoComma, 'X');
        AreEqual('x: X', Q.GetFilters());
    end;

    [Test]
    procedure LookupNoComma()
    var
        Q: Query "QFNB Flow";
    begin
        AreEqual('x', Q.ColumnCaption(NoComma));
    end;

    [Test]
    procedure MaxSystemFieldFrench()
    var
        Q: Query "QFNB Flow";
    begin
        GlobalLanguage(1036);
        AreEqual('x', Q.ColumnCaption(Created));
    end;

    [Test]
    procedure LookupCaptionMLFrench()
    var
        Q: Query "QFNB Flow";
    begin
        GlobalLanguage(1036);
        AreEqual('x', Q.ColumnCaption(TwoLanguages));
    end;

    [Test]
    procedure LookupEnglishOnlyGerman()
    var
        Q: Query "QFNB Flow";
    begin
        GlobalLanguage(1031);
        AreEqual('x', Q.ColumnCaption(EnglishOnly));
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}
