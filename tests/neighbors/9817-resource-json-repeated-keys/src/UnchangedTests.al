// Shapes main answers; the answer stays.
codeunit 78642 "NB RJ Unchanged Tests"
{
    Subtype = Test;

    var
        Reads: Codeunit "NB RJ Reads";

    [Test]
    procedure KeysInOtherCase_AreTwoKeys()
    begin
        Reads.Equal(Reads.Read('case.json'), '{"k":1,"K":2}');
    end;

    [Test]
    procedure PlainObject()
    begin
        Reads.Equal(Reads.Read('plain.json'), '{"a":{"b":1},"c":[1,2]}');
    end;

    [Test]
    procedure PlainObject_Utf8()
    begin
        Reads.Equal(Reads.ReadUtf8('plain.json'), '{"a":{"b":1},"c":[1,2]}');
    end;

    [Test]
    procedure TextThatIsNoJson_InvalidJsonData()
    begin
        Reads.Equal(Reads.ReadError('text.txt'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure ReadFromText_RepeatedKey()
    begin
        Reads.Equal(Reads.ReadFromText('{"a":1,"a":2}'), '{"a":2}');
    end;
}
