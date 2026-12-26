// Files of an app that BC drops beside regular ones: the text comes from the file of the language, else of its primary language, else from
// the en-US file, else it is the source. A file of another region does not count.
// The Austrian tests are last: `main` refuses them, and a refused test flags the ones after it.
codeunit 52185 "TIB Dropped Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure German_LostField()
    var
        R: Record "TDF Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption("Lost");
        Same('Lost field en', A);
    end;

    [Test]
    procedure German_LostValue()
    var
        A: Text;
    begin
        GlobalLanguage(1031);
        A := Format("TDF Enum"::"Lost");
        Same('Lost value en', A);
    end;

    [Test]
    procedure German_LostLabel()
    var
        T: Codeunit "TDF Texts";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := T.Label('Lost');
        Same('Lost label en', A);
    end;

    [Test]
    procedure French_LostField()
    var
        R: Record "TDF Row";
        A: Text;
    begin
        GlobalLanguage(1036);
        A := R.FieldCaption("Lost");
        Same('Lost field en', A);
    end;

    [Test]
    procedure French_LostValue()
    var
        A: Text;
    begin
        GlobalLanguage(1036);
        A := Format("TDF Enum"::"Lost");
        Same('Lost value en', A);
    end;

    [Test]
    procedure French_LostLabel()
    var
        T: Codeunit "TDF Texts";
        A: Text;
    begin
        GlobalLanguage(1036);
        A := T.Label('Lost');
        Same('Lost label en', A);
    end;

    [Test]
    procedure Spanish_RegionField()
    var
        R: Record "TDF Row";
        A: Text;
    begin
        GlobalLanguage(3082);
        A := R.FieldCaption("Region");
        Same('Region field', A);
    end;

    [Test]
    procedure Spanish_RegionValue()
    var
        A: Text;
    begin
        GlobalLanguage(3082);
        A := Format("TDF Enum"::"Region");
        Same('Region value', A);
    end;

    [Test]
    procedure Spanish_RegionLabel()
    var
        T: Codeunit "TDF Texts";
        A: Text;
    begin
        GlobalLanguage(3082);
        A := T.Label('Region');
        Same('Region label', A);
    end;

    [Test]
    procedure Mexican_RegionField()
    var
        R: Record "TDF Row";
        A: Text;
    begin
        GlobalLanguage(2058);
        A := R.FieldCaption("Region");
        Same('Region field es', A);
    end;

    [Test]
    procedure Mexican_RegionValue()
    var
        A: Text;
    begin
        GlobalLanguage(2058);
        A := Format("TDF Enum"::"Region");
        Same('Region value es', A);
    end;

    [Test]
    procedure Mexican_RegionLabel()
    var
        T: Codeunit "TDF Texts";
        A: Text;
    begin
        GlobalLanguage(2058);
        A := T.Label('Region');
        Same('Region label es', A);
    end;

    [Test]
    procedure German_NoneField()
    var
        R: Record "TDF Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption("None");
        Same('None field', A);
    end;

    [Test]
    procedure German_NoneValue()
    var
        A: Text;
    begin
        GlobalLanguage(1031);
        A := Format("TDF Enum"::"None");
        Same('None value', A);
    end;

    [Test]
    procedure German_NoneLabel()
    var
        T: Codeunit "TDF Texts";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := T.Label('None');
        Same('None label', A);
    end;

    [Test]
    procedure Austrian_LostField()
    var
        R: Record "TDF Row";
        A: Text;
    begin
        GlobalLanguage(3079);
        A := R.FieldCaption("Lost");
        Same('Lost field en', A);
    end;

    [Test]
    procedure Austrian_LostValue()
    var
        A: Text;
    begin
        GlobalLanguage(3079);
        A := Format("TDF Enum"::"Lost");
        Same('Lost value en', A);
    end;

    [Test]
    procedure Austrian_LostLabel()
    var
        T: Codeunit "TDF Texts";
        A: Text;
    begin
        GlobalLanguage(3079);
        A := T.Label('Lost');
        Same('Lost label en', A);
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        GlobalLanguage(1033);
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}
