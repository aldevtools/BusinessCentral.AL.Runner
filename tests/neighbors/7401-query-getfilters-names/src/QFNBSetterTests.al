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

    // The first report replaces the session's language while it has the same one. The second report is not touched by that.
    [Test]
    procedure FlowNTwoFrenchInTheNextReport()
    var
        First: Report "QFNB Session Language";
        Next: Report "QFNB Session Language";
        Names: List of [Text];
    begin
        InLanguage(1036);
        First.Prepare(1036, 1031, false, Names);
        First.Run();
        Next.Prepare(1036, 0, false, Names);
        Next.Run();
        AreEqual('Two Last French', Names.Get(1));
    end;

    // The en-US file has a unit for an earlier Caption.
    [Test]
    procedure FlowNStaleEnglish()
    var
        Q: Query "QFNB Setter Flow";
    begin
        InLanguage(1033);
        AreEqual('New Caption', Q.ColumnCaption(NStale));
    end;

    // The error takes back the language that the failed statements set.
    [Test]
    procedure FlowSystemFieldAfterACaughtError()
    var
        Q: Query "QFNB Flow";
    begin
        GlobalLanguage(1036);
        asserterror begin
            GlobalLanguage(1031);
            Error('x');
        end;
        AreEqual('Créé à', Q.ColumnCaption(Created));
    end;

    // Main refuses these beside an en-US file, so they come last.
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
