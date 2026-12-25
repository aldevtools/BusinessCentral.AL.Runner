// Texts that are no JSON object: one error, InvalidJsonData.
codeunit 78642 "NB RJ Error Tests"
{
    Subtype = Test;

    var
        Reads: Codeunit "NB RJ Reads";

    [Test]
    procedure Array()
    begin
        Reads.Equal(Reads.ReadError('arr.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure Array_Utf8()
    begin
        Reads.Equal(Reads.ReadErrorUtf8('arr.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure Array_Windows()
    begin
        Reads.Equal(Reads.ReadErrorWindows('arr.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure EmptyArray()
    begin
        Reads.Equal(Reads.ReadError('emptyarr.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure Array_TextBehind()
    begin
        Reads.Equal(Reads.ReadError('arrtail.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure WholeNumber()
    begin
        Reads.Equal(Reads.ReadError('scalar.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure WholeNumber_LineFeedBehind()
    begin
        Reads.Equal(Reads.ReadError('numlf.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure Text()
    begin
        Reads.Equal(Reads.ReadError('text.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure Boolean()
    begin
        Reads.Equal(Reads.ReadError('bool.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure Null()
    begin
        Reads.Equal(Reads.ReadError('null.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure Decimal()
    begin
        Reads.Equal(Reads.ReadError('dec.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure DateLikeText()
    begin
        Reads.Equal(Reads.ReadError('date.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure LineCommentBeforeObject()
    begin
        Reads.Equal(Reads.ReadError('lead1.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure BlockCommentBeforeObject()
    begin
        Reads.Equal(Reads.ReadError('lead2.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure ByteOrderMark_Object()
    begin
        Reads.Equal(Reads.ReadError('bom.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure ByteOrderMark_Object_Utf8()
    begin
        Reads.Equal(Reads.ReadErrorUtf8('bom.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure ByteOrderMark_NoJson()
    begin
        Reads.Equal(Reads.ReadError('bomtext.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure Utf16File()
    begin
        Reads.Equal(Reads.ReadError('utf16.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure OtherCharactersNoJson()
    begin
        Reads.Equal(Reads.ReadError('umlaut.txt'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure LeadingZeroWithFraction()
    begin
        Reads.Equal(Reads.ReadError('zerofraction.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure NoBreakSpaceBeforeObject_NoEncoding()
    begin
        Reads.Equal(Reads.ReadError('nbsp.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure VerticalTabBeforeArray()
    begin
        Reads.Equal(Reads.ReadError('vtabarr.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure Utf16FileWithoutMark_Array()
    begin
        Reads.Equal(Reads.ReadError('utf16arr.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure ZeroByteBeforeArray()
    begin
        Reads.Equal(Reads.ReadError('zeroarr.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure BrokenObject_OtherCharacter()
    begin
        Reads.Equal(Reads.ReadError('brokenumlaut.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure EvenNumberOfBytes_Utf16()
    begin
        Reads.Equal(Reads.ReadErrorUtf16('even.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;
}
