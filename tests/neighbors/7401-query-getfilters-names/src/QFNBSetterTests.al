codeunit 50137 "QFNB Setter Tests"
{
    Subtype = Test;

    [Test]
    procedure FlowNColourEnglish()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1033);
        AreEqual('Color name', Q.ColumnCaption(NColour));
    end;

    [Test]
    procedure NormalNColourEnglish()
    var
        Q: Query "QFNB Setter Normal";
    begin
        InLanguage(1033);
        AreEqual('Color name', Q.ColumnCaption(NColour));
    end;

    [Test]
    procedure FlowNColourBritish()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(2057);
        AreEqual('Colour', Q.ColumnCaption(NColour));
    end;

    [Test]
    procedure NormalNColourBritish()
    var
        Q: Query "QFNB Setter Normal";
    begin
        InLanguage(2057);
        AreEqual('Colour', Q.ColumnCaption(NColour));
    end;

    [Test]
    procedure FlowNOneEnglish()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1033);
        AreEqual('One First', Q.ColumnCaption(NOne));
    end;

    [Test]
    procedure NormalNOneEnglish()
    var
        Q: Query "QFNB Setter Normal";
    begin
        InLanguage(1033);
        AreEqual('One First', Q.ColumnCaption(NOne));
    end;

    [Test]
    procedure FlowNOneGerman()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1031);
        AreEqual('One Base German', Q.ColumnCaption(NOne));
    end;

    [Test]
    procedure NormalNOneGerman()
    var
        Q: Query "QFNB Setter Normal";
    begin
        InLanguage(1031);
        AreEqual('One Base German', Q.ColumnCaption(NOne));
    end;

    [Test]
    procedure FlowNTwoEnglish()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1033);
        AreEqual('Two Last', Q.ColumnCaption(NTwo));
    end;

    [Test]
    procedure NormalNTwoEnglish()
    var
        Q: Query "QFNB Setter Normal";
    begin
        InLanguage(1033);
        AreEqual('Two Last', Q.ColumnCaption(NTwo));
    end;

    [Test]
    procedure FlowNTwoGerman()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1031);
        AreEqual('Two First German', Q.ColumnCaption(NTwo));
    end;

    [Test]
    procedure NormalNTwoGerman()
    var
        Q: Query "QFNB Setter Normal";
    begin
        InLanguage(1031);
        AreEqual('Two First German', Q.ColumnCaption(NTwo));
    end;

    [Test]
    procedure FlowNTwoFrench()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1036);
        AreEqual('Two Last French', Q.ColumnCaption(NTwo));
    end;

    [Test]
    procedure NormalNTwoFrench()
    var
        Q: Query "QFNB Setter Normal";
    begin
        InLanguage(1036);
        AreEqual('Two Last French', Q.ColumnCaption(NTwo));
    end;

    [Test]
    procedure FlowNUnitEnglish()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1033);
        AreEqual('Unit First', Q.ColumnCaption(NUnit));
    end;

    [Test]
    procedure NormalNUnitEnglish()
    var
        Q: Query "QFNB Setter Normal";
    begin
        InLanguage(1033);
        AreEqual('Unit First', Q.ColumnCaption(NUnit));
    end;

    [Test]
    procedure FlowNUnitGerman()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1031);
        AreEqual('Unit Last German', Q.ColumnCaption(NUnit));
    end;

    [Test]
    procedure NormalNUnitGerman()
    var
        Q: Query "QFNB Setter Normal";
    begin
        InLanguage(1031);
        AreEqual('Unit Last German', Q.ColumnCaption(NUnit));
    end;

    [Test]
    procedure FlowNOwnEnglish()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1033);
        AreEqual('Own Of Extension', Q.ColumnCaption(NOwn));
    end;

    [Test]
    procedure NormalNOwnEnglish()
    var
        Q: Query "QFNB Setter Normal";
    begin
        InLanguage(1033);
        AreEqual('Own Of Extension', Q.ColumnCaption(NOwn));
    end;

    [Test]
    procedure FlowBAddedEnglish()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1033);
        AreEqual('Added Caption', Q.ColumnCaption(BAdded));
    end;

    [Test]
    procedure NormalBAddedEnglish()
    var
        Q: Query "QFNB Base Normal";
    begin
        InLanguage(1033);
        AreEqual('Added Caption', Q.ColumnCaption(BAdded));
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
