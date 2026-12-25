// Names of columns over normal fields that stay as on main.
codeunit 50121 "QFNB Kept Tests"
{
    Subtype = Test;

    [Test]
    procedure Name()
    var
        Q: Query "QFNB Normal";
    begin
        AreEqual('S Parent', Q.ColumnCaption(PlainName));
        Q.SetRange(PlainName, 'X');
        AreEqual('S Parent: X', Q.GetFilters());
    end;

    [Test]
    procedure FieldCaption()
    var
        Q: Query "QFNB Normal";
    begin
        AreEqual('Text Caption', Q.ColumnCaption(FieldCaption));
        Q.SetRange(FieldCaption, 'X');
        AreEqual('Text Caption: X', Q.GetFilters());
    end;

    [Test]
    procedure OwnCaption()
    var
        Q: Query "QFNB Normal";
    begin
        AreEqual('Own Caption', Q.ColumnCaption(OwnCaption));
        Q.SetRange(OwnCaption, 'X');
        AreEqual('Own Caption: X', Q.GetFilters());
    end;

    [Test]
    procedure OwnCaptionOverArea3()
    var
        Q: Query "QFNB Normal";
    begin
        AreEqual('Own Area 3', Q.ColumnCaption(Area3Own));
        Q.SetRange(Area3Own, 'X');
        AreEqual('Own Area 3: X', Q.GetFilters());
    end;

    [Test]
    procedure CountMethodCaption()
    var
        Q: Query "QFNB Method";
    begin
        AreEqual('Rows Caption', Q.ColumnCaption(Rows));
        Q.SetRange(Rows, 1);
        AreEqual('Rows Caption: 1', Q.GetFilters());
    end;

    [Test]
    procedure EnglishCaptionML()
    var
        Q: Query "QFNB Normal";
    begin
        AreEqual('English Caption', Q.ColumnCaption(TwoLanguages));
        Q.SetRange(TwoLanguages, 'X');
        AreEqual('English Caption: X', Q.GetFilters());
    end;

    [Test]
    procedure JoinedNormal()
    var
        Q: Query "QFNB Joined";
    begin
        AreEqual('Plain Caption', Q.ColumnCaption(InnerPlain));
        Q.SetRange(InnerPlain, 'X');
        AreEqual('Plain Caption: X', Q.GetFilters());
    end;

    [Test]
    procedure NormalSystemField()
    var
        Q: Query "QFNB Normal";
    begin
        AreEqual('Created By', Q.ColumnCaption(CreatedBy));
    end;

    [Test]
    procedure SumMethod()
    var
        Q: Query "QFNB Method";
    begin
        AreEqual('SumFlow', Q.ColumnCaption(SumFlow));
        Q.SetRange(SumFlow, 1);
        AreEqual('SumFlow: 1', Q.GetFilters());
    end;

    // Not measured (BC may translate it): main's answer stays.
    [Test]
    procedure NormalSystemFieldFrench()
    var
        Q: Query "QFNB Normal";
    begin
        GlobalLanguage(1036);
        AreEqual('Created By', Q.ColumnCaption(CreatedBy));
    end;

    // Not measured in the corpus: main's answer stays.
    [Test]
    procedure NormalCaptionMLFrench()
    var
        Q: Query "QFNB Normal";
    begin
        GlobalLanguage(1036);
        AreEqual('English Caption', Q.ColumnCaption(TwoLanguages));
    end;

    [Test]
    procedure NormalEnglishOnlyGerman()
    var
        Q: Query "QFNB Normal";
    begin
        GlobalLanguage(1031);
        AreEqual('English Only', Q.ColumnCaption(EnglishOnly));
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}
