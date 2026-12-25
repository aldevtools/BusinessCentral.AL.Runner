// Shapes the change refuses. The expected '?' is never compared.
codeunit 78644 "NB RJ Refused Tests"
{
    Subtype = Test;

    var
        Reads: Codeunit "NB RJ Reads";

    [Test]
    procedure Utf16File_NamedUtf16()
    begin
        Reads.Equal(Reads.ReadUtf16('utf16.json'), '?');
    end;

    [Test]
    procedure ObjectOfOddLength_Utf16()
    begin
        Reads.Equal(Reads.ReadUtf16('bom.json'), '?');
    end;

    [Test]
    procedure ZeroBytesBetweenTokens()
    begin
        Reads.Equal(Reads.Read('zero.json'), '?');
    end;

    [Test]
    procedure ObjectWithOtherCharacterOutsideString()
    begin
        Reads.Equal(Reads.Read('umlautkey.json'), '?');
    end;

    [Test]
    procedure ZeroByteBeforeObject()
    begin
        Reads.Equal(Reads.Read('zerolead.json'), '?');
    end;

    [Test]
    procedure LineCommentBehindColon()
    begin
        Reads.Equal(Reads.Read('commentcolon.json'), '?');
    end;

    [Test]
    procedure ReadFromText_OtherLetterInKeyWithoutQuotes()
    begin
        Reads.Equal(Reads.ReadFromText('{ä:1}'), '?');
    end;
}
