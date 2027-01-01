// An element inside the `<source>` of a unit: BC drops the file. Texts without a unit there read as before.
codeunit 52184 "TIB Source Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure G_FileDropped()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1038);
        A := R.FieldCaption(SourceMarkup);
        Same('SourceMarkup source', A);
    end;

    [Test]
    procedure G_TextWithoutUnit()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1038);
        A := R.FieldCaption(SourceNoUnit);
        Same('SourceNoUnit source', A);
    end;

    [Test]
    procedure X_FileDropped()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1040);
        A := R.FieldCaption(SourceMarkup);
        Same('SourceMarkup source', A);
    end;

    [Test]
    procedure X_TextWithoutUnit()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1040);
        A := R.FieldCaption(SourceNoUnit);
        Same('SourceNoUnit source', A);
    end;

    [Test]
    procedure PrimaryLanguage_OwnFileRead()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1043);
        A := R.FieldCaption(SourceMarkup);
        Same('SourceMarkup nl', A);
    end;

    [Test]
    procedure PrimaryLanguage_FileOfSwissFrenchDropped()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(4108);
        A := R.FieldCaption(SourceMarkup);
        Same('SourceMarkup fr', A);
    end;

    [Test]
    procedure Comment_UnitCounts()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1043);
        A := R.FieldCaption(SourceComment);
        Same('SourceComment nl', A);
    end;

    [Test]
    procedure AltTransAndNote_UnitCounts()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1043);
        A := R.FieldCaption(SourceAlt);
        Same('SourceAlt nl', A);
    end;

    // Last: `main` refuses it, and a refused test flags the ones after it.
    [Test]
    procedure SecondFileOfTheCulture()
    var
        R: Record "TIB Row";
        A: Text;
    begin
        GlobalLanguage(1035);
        A := R.FieldCaption(SourceMarkup);
        Same('SourceMarkup fi 2', A);
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        GlobalLanguage(1033);
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}
