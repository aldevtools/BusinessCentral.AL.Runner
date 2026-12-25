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

    [Test]
    procedure NormalEnglishOnlyGerman()
    var
        Q: Query "QFNB Normal";
        Language: Integer;
    begin
        Language := GlobalLanguage();
        GlobalLanguage(1031);
        AreEqual('English Only', Q.ColumnCaption(EnglishOnly));
        GlobalLanguage(Language);
    end;

    [Test]
    procedure FlowFilterElements()
    var
        Q: Query "QFNB Flow";
    begin
        AreEqual('Filter Caption', Q.ColumnCaption(FlowFilterElement));
        Clear(Q);
        Q.SetFilter(FlowFilterElement, 'X');
        AreEqual('Filter Caption: X', Q.GetFilters());
        AreEqual('Element Caption', Q.ColumnCaption(FlowFilterCaption));
        Clear(Q);
        Q.SetFilter(FlowFilterCaption, 'X');
        AreEqual('Element Caption: X', Q.GetFilters());
    end;

    [Test]
    procedure NormalCaptionThenGerman()
    var
        Q: Query "QFNB Normal";
    begin
        AreEqual('Base Caption', Q.ColumnCaption(ThenGerman));
        Clear(Q);
        Q.SetFilter(ThenGerman, 'X');
        AreEqual('Base Caption: X', Q.GetFilters());
    end;

    // Not measured on BC: main's answer stays.
    [Test]
    procedure NormalSystemFieldCzech()
    var
        Q: Query "QFNB Normal";
        Language: Integer;
    begin
        Language := GlobalLanguage();
        GlobalLanguage(1029);
        AreEqual('Created By', Q.ColumnCaption(CreatedBy));
        GlobalLanguage(Language);
    end;

    // BC gives `Base Two sv` (QFNB Refused Tests, the same shape over a FlowField). Main's refusal stays.
    [Test]
    procedure NormalCaptionMLFileOfAnotherAppSwedish()
    var
        Q: Query "QFNB Base Normal";
        Language: Integer;
    begin
        Language := GlobalLanguage();
        GlobalLanguage(1053);
        AreEqual('Base Two Swedish', Q.ColumnCaption(BaseTwoLanguages));
        GlobalLanguage(Language);
    end;

    // BC gives `Base German` (local BC, no corpus cell): the merged table keeps the last CaptionML only, for FieldCaption too.
    // Main's answer stays until the merge itself changes.
    [Test]
    procedure NormalSystemFieldInGermanReport()
    var
        R: Report "QFNB Language";
        Names: List of [Text];
    begin
        R.SetUp(1031, false, false, Names);
        R.Run();
        AreEqual('Created By', Names.Get(1));
    end;

    [Test]
    procedure NormalSystemFieldLanguageOfCalledProcedure()
    var
        Q: Query "QFNB Normal";
        Caption: Text;
    begin
        SetLanguage(1031);
        Caption := Q.ColumnCaption(CreatedBy);
        SetLanguage(1033);
        AreEqual('Created By', Caption);
    end;

    // Two extensions set the Caption: the last one counts, as on main.
    [Test]
    procedure NormalTwoExtensions()
    var
        Q: Query "QFNB Twice Normal";
    begin
        AreEqual('Twice Second', Q.ColumnCaption(Twice));
    end;

    // The en-US file has a unit for an earlier Caption.
    [Test]
    procedure NormalStaleUnitEnglish()
    var
        Q: Query "QFNB Setter Normal";
    begin
        AreEqual('New Caption', Q.ColumnCaption(NStale));
    end;

    [Test]
    procedure NormalStaleUnitOfAnExtensionEnglish()
    var
        Q: Query "QFNB Setter Normal";
    begin
        AreEqual('One First', Q.ColumnCaption(NOne));
    end;

    [Test]
    procedure NormalSystemFieldAfterACaughtError()
    var
        Q: Query "QFNB Normal";
        Caption: Text;
    begin
        asserterror SetLanguageAndFail(1031);
        Caption := Q.ColumnCaption(CreatedBy);
        SetLanguage(1033);
        AreEqual('Created By', Caption);
    end;

    [Test]
    procedure LeavesTheSessionInGerman()
    begin
        GlobalLanguage(1031);
    end;

    [Test]
    procedure NormalSystemFieldInTheNextTest()
    var
        Q: Query "QFNB Normal";
        Caption: Text;
    begin
        Caption := Q.ColumnCaption(CreatedBy);
        SetLanguage(1033);
        AreEqual('Created By', Caption);
    end;

    local procedure SetLanguageAndFail(LanguageId: Integer)
    begin
        GlobalLanguage(LanguageId);
        Error('x');
    end;

    local procedure SetLanguage(LanguageId: Integer)
    begin
        GlobalLanguage(LanguageId);
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}
