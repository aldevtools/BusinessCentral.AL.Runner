// A codeunit of its own: a test that runs after a refused one carries a mark of that.
codeunit 63234 "NW Refused Tests"
{
    Subtype = Test;

    [Test]
    procedure TestPartRepeaterIsNoMember()
    var
        P: TestPage "NW Host";
        R: Text;
    begin
        P.OpenEdit();
        with P.Sub do
            R := 'local';
        if R <> 'local' then
            Error('got %1', R);
    end;

    [Test]
    procedure RefusedTestPageGroup()
    var
        P: TestPage "NW Host";
        Grp: Text;
    begin
        P.OpenEdit();
        with P do
            Grp := 'x';
    end;

    [Test]
    procedure RefusedXmlDocumentType()
    var
        X: XmlDocumentType;
    begin
        with X do
            SetName('a');
    end;

    [Test]
    procedure RefusedInstanceMethodAfterTypeName()
    var
        N: XmlNode;
    begin
        with XmlElement do
            N := AsXmlNode();
    end;

    [Test]
    procedure RefusedDatabaseTypeName()
    var
        R: Text;
    begin
        with Database do
            R := CompanyName();
    end;

    [Test]
    procedure RefusedBasePageVariableThroughCurrPage()
    var
        P: Page "NW Protected";
        N: Integer;
    begin
        N := P.ThroughCurrPage();
    end;

    [Test]
    procedure RefusedCodeunitInParentheses()
    var
        C: Codeunit "NW Sub";
    begin
        with (C) do
            SetNum(1);
    end;

    // Same names as members of the refused subjects, so that main compiles the app.
    local procedure SetName(Name: Text)
    begin
    end;

    local procedure AsXmlNode() N: XmlNode
    begin
    end;
}
