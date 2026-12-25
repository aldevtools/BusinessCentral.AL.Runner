// The shapes of corpus "LT NRS Resource Tests"/GetResourceAsJson_Values_TestSession.
codeunit 78641 "NB RJ Served Tests"
{
    Subtype = Test;

    var
        Reads: Codeunit "NB RJ Reads";

    [Test]
    procedure RepeatedFirstKey_KeepsLastValue()
    begin
        Reads.Equal(Reads.Read('dup.json'), '{"k":2,"b":0,"a":0}');
    end;

    [Test]
    procedure RepeatedOnlyKey_KeepsLastValue()
    begin
        Reads.Equal(Reads.Read('duponly.json'), '{"k":2}');
    end;

    [Test]
    procedure ArrayRoot_InvalidJsonData()
    begin
        Reads.Equal(Reads.ReadError('arr.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure WholeNumberRoot_InvalidJsonData()
    begin
        Reads.Equal(Reads.ReadError('scalar.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure ByteOrderMark_InvalidJsonData()
    begin
        Reads.Equal(Reads.ReadError('bom.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;

    [Test]
    procedure ByteOrderMark_Utf8_InvalidJsonData()
    begin
        Reads.Equal(Reads.ReadErrorUtf8('bom.json'), 'InvalidJsonData|The data does not represent a valid JSON token.');
    end;
}
