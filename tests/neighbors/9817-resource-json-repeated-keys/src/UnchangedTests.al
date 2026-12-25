// Shapes main answers; the answer stays.
codeunit 78643 "NB RJ Unchanged Tests"
{
    Subtype = Test;

    var
        Reads: Codeunit "NB RJ Reads";

    [Test]
    procedure KeysInOtherCase()
    begin
        Reads.Equal(Reads.Read('case.json'), '{"k":1,"K":2}');
    end;

    [Test]
    procedure PlainObject()
    begin
        Reads.Equal(Reads.Read('plain.json'), '{"a":{"b":1},"c":[1,2]}');
    end;

    [Test]
    procedure PlainObject_BlanksAround()
    begin
        Reads.Equal(Reads.Read('blanks.json'), '{"x":1}');
    end;

    [Test]
    procedure TextBehindObject()
    begin
        Reads.Equal(Reads.Read('tail.json'), '{"x":1}');
    end;

    [Test]
    procedure TrailingComma()
    begin
        Reads.Equal(Reads.Read('comma.json'), '{"x":1}');
    end;

    [Test]
    procedure NoJson()
    begin
        Reads.Equal(Reads.ReadError('text.txt'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure BrokenObject()
    begin
        Reads.Equal(Reads.ReadError('broken.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure BlanksOnly()
    begin
        Reads.Equal(Reads.ReadError('blankonly.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure ReadFromText_RepeatedKey_Directly()
    begin
        Reads.Equal(Reads.ReadFromText('{"a":1,"a":2}'), '{"a":2}');
    end;

    [Test]
    procedure ReadFromText_Array()
    begin
        Reads.Equal(Reads.ReadFromTextError('[1]'), 'InvalidJsonType|JSON tokens of type ''Array'' are not supported by this implementation.');
    end;

    [Test]
    procedure ReadFromText_WholeNumber()
    begin
        Reads.Equal(Reads.ReadFromTextError('42'), 'InvalidJsonType|JSON tokens of type ''Integer'' are not supported by this implementation.');
    end;

    [Test]
    procedure OtherCharacterInText_Utf8()
    begin
        Reads.Equal(Reads.ReadUtf8('umlautvalue.json'), '{"x":"ä"}');
    end;

    [Test]
    procedure ReadFromText_NumberWithLeadingZeros()
    begin
        Reads.Equal(Reads.ReadFromText('{"a":007}'), '{"a":7}');
    end;

    [Test]
    procedure ReadFromText_SignedNumberWithLeadingZero()
    begin
        Reads.Equal(Reads.ReadFromText('{"a":-010}'), '{"a":-10}');
    end;
}
