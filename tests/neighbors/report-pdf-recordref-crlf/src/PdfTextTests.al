codeunit 69663 "RNR Pdf Plain Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PdfOfPlainComputedText()
    var
        Fixture: Codeunit "RNR Pdf Text Fixture";
    begin
        Fixture.WithRecordRef('plain');
    end;
}

codeunit 69664 "RNR Pdf Pair Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PdfOfComputedCrLf()
    var
        Fixture: Codeunit "RNR Pdf Text Fixture";
    begin
        Fixture.WithRecordRef('pair');
    end;
}

codeunit 69665 "RNR Pdf Pairs Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PdfOfRepeatedComputedCrLf()
    var
        Fixture: Codeunit "RNR Pdf Text Fixture";
    begin
        Fixture.WithRecordRef('two pairs');
    end;
}

codeunit 69666 "RNR Pdf Bare Cr Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PdfOfComputedBareCr()
    var
        Fixture: Codeunit "RNR Pdf Text Fixture";
    begin
        Fixture.WithRecordRef('bare CR');
    end;
}

codeunit 69667 "RNR Pdf Bare Lf Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PdfOfComputedBareLf()
    var
        Fixture: Codeunit "RNR Pdf Text Fixture";
    begin
        Fixture.WithRecordRef('bare LF');
    end;
}

codeunit 69668 "RNR Pdf Trailing Pair Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PdfOfTrailingCrLf()
    var
        Fixture: Codeunit "RNR Pdf Text Fixture";
    begin
        Fixture.WithRecordRef('trailing pair');
    end;
}

codeunit 69669 "RNR Pdf Stored Pair Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PdfOfStoredCrLf()
    var
        Fixture: Codeunit "RNR Pdf Text Fixture";
    begin
        Fixture.WithStoredCrLf();
    end;
}

codeunit 69670 "RNR Pdf No Ref Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PdfOfCrLfWithoutRecordRef()
    var
        Fixture: Codeunit "RNR Pdf Text Fixture";
    begin
        Fixture.WithoutRecordRef();
    end;
}

codeunit 69671 "RNR Xml With Ref Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure XmlOfCrLfWithRecordRef()
    var
        Fixture: Codeunit "RNR Pdf Text Fixture";
    begin
        Fixture.AsXml();
    end;
}
