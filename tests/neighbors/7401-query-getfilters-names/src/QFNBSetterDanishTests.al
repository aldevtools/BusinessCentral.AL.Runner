// The da-DK file of this app. Main refuses most of these, so they have a codeunit of their own.
codeunit 50138 "QFNB Setter Danish Tests"
{
    Subtype = Test;

    [Test]
    procedure NormalBPlainDanish()
    var
        Q: Query "QFNB Base Normal";
    begin
        InLanguage(1030);
        AreEqual('Plain Caption', Q.ColumnCaption(BPlain));
    end;

    [Test]
    procedure FlowNUnitDanish()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1030);
        AreEqual('Unit First da', Q.ColumnCaption(NUnit));
    end;

    [Test]
    procedure NormalNUnitDanish()
    var
        Q: Query "QFNB Setter Normal";
    begin
        InLanguage(1030);
        AreEqual('Unit First da', Q.ColumnCaption(NUnit));
    end;

    [Test]
    procedure FlowNOwnDanish()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1030);
        AreEqual('Own da', Q.ColumnCaption(NOwn));
    end;

    [Test]
    procedure NormalNOwnDanish()
    var
        Q: Query "QFNB Setter Normal";
    begin
        InLanguage(1030);
        AreEqual('Own da', Q.ColumnCaption(NOwn));
    end;

    [Test]
    procedure FlowNPlainDanish()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1030);
        AreEqual('Plain Of Extension', Q.ColumnCaption(NPlain));
    end;

    [Test]
    procedure NormalNPlainDanish()
    var
        Q: Query "QFNB Setter Normal";
    begin
        InLanguage(1030);
        AreEqual('Plain Of Extension', Q.ColumnCaption(NPlain));
    end;

    [Test]
    procedure FlowBAddedDanish()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1030);
        AreEqual('Added da', Q.ColumnCaption(BAdded));
    end;

    [Test]
    procedure NormalBAddedDanish()
    var
        Q: Query "QFNB Base Normal";
    begin
        InLanguage(1030);
        AreEqual('Added da', Q.ColumnCaption(BAdded));
    end;

    [Test]
    procedure FlowBPlainDanish()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1030);
        AreEqual('Plain Caption', Q.ColumnCaption(BPlain));
    end;

    [Test]
    procedure FlowBaseTextDanish()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1030);
        AreEqual('Changed da', Q.ColumnCaption(BaseText));
    end;

    [Test]
    procedure NormalBaseTextDanish()
    var
        Q: Query "QFNB Base Normal";
    begin
        InLanguage(1030);
        AreEqual('Changed da', Q.ColumnCaption(BaseText));
    end;

    // The unit was written for an earlier Caption, so it does not count.
    [Test]
    procedure FlowNStaleDanish()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1030);
        AreEqual('New Caption', Q.ColumnCaption(NStale));
    end;

    [Test]
    procedure NormalNStaleDanish()
    var
        Q: Query "QFNB Setter Normal";
    begin
        InLanguage(1030);
        AreEqual('New Caption', Q.ColumnCaption(NStale));
    end;

    // The unit was written for an earlier Caption of the extension, so it does not count.
    [Test]
    procedure FlowNOneDanish()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1030);
        AreEqual('One First', Q.ColumnCaption(NOne));
    end;

    [Test]
    procedure NormalNOneDanish()
    var
        Q: Query "QFNB Setter Normal";
    begin
        InLanguage(1030);
        AreEqual('One First', Q.ColumnCaption(NOne));
    end;

    // The session of each test codeunit starts in 1033, and every test here sets its own language.
    local procedure InLanguage(LanguageId: Integer)
    begin
        GlobalLanguage(LanguageId);
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        GlobalLanguage(1033);
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}
