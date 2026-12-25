// Shapes no corpus test measures: main refuses them, and so does the change. The expected '?' is never compared.
codeunit 78643 "NB RJ Refused Tests"
{
    Subtype = Test;

    var
        Reads: Codeunit "NB RJ Reads";

    [Test]
    procedure RepeatedKey_OtherMemberBetween()
    begin
        Reads.Equal(Reads.Read('between.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_NotTheFirstMember()
    begin
        Reads.Equal(Reads.Read('second.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_Text()
    begin
        Reads.Equal(Reads.Read('dup-text.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_TextThenNumber()
    begin
        Reads.Equal(Reads.Read('dup-textthennumber.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_NumberThenText()
    begin
        Reads.Equal(Reads.Read('dup-numberthentext.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_Decimal()
    begin
        Reads.Equal(Reads.Read('dup-decimal.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_Boolean()
    begin
        Reads.Equal(Reads.Read('dup-boolean.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_Null()
    begin
        Reads.Equal(Reads.Read('dup-null.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_Object()
    begin
        Reads.Equal(Reads.Read('dup-object.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_Array()
    begin
        Reads.Equal(Reads.Read('dup-array.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_InNestedObject()
    begin
        Reads.Equal(Reads.Read('nested.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_InArrayElement()
    begin
        Reads.Equal(Reads.Read('inarray.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_Utf8()
    begin
        Reads.Equal(Reads.ReadUtf8('dup.json'), '?');
    end;

    [Test]
    procedure EmptyArrayRoot()
    begin
        Reads.Equal(Reads.Read('emptyarr.json'), '?');
    end;

    [Test]
    procedure ArrayRoot_Utf8()
    begin
        Reads.Equal(Reads.ReadUtf8('arr.json'), '?');
    end;

    [Test]
    procedure ArrayRoot_TextAfterIt()
    begin
        Reads.Equal(Reads.Read('arrtail.json'), '?');
    end;

    [Test]
    procedure WholeNumberRoot_Utf8()
    begin
        Reads.Equal(Reads.ReadUtf8('scalar.json'), '?');
    end;

    [Test]
    procedure Root_Text()
    begin
        Reads.Equal(Reads.Read('root-text.json'), '?');
    end;

    [Test]
    procedure Root_Decimal()
    begin
        Reads.Equal(Reads.Read('root-decimal.json'), '?');
    end;

    [Test]
    procedure Root_Boolean()
    begin
        Reads.Equal(Reads.Read('root-boolean.json'), '?');
    end;

    [Test]
    procedure Root_Null()
    begin
        Reads.Equal(Reads.Read('root-null.json'), '?');
    end;

    [Test]
    procedure Root_DateLikeText()
    begin
        Reads.Equal(Reads.Read('root-dateliketext.json'), '?');
    end;

    [Test]
    procedure Root_VersionLikeText()
    begin
        Reads.Equal(Reads.Read('root-versionliketext.json'), '?');
    end;

    [Test]
    procedure ByteOrderMark_Array()
    begin
        Reads.Equal(Reads.Read('bomarr.json'), '?');
    end;

    [Test]
    procedure ByteOrderMark_Number()
    begin
        Reads.Equal(Reads.Read('bomnum.json'), '?');
    end;

    [Test]
    procedure ByteOrderMark_NoJson()
    begin
        Reads.Equal(Reads.Read('bomtext.json'), '?');
    end;

    [Test]
    procedure ByteOrderMark_RepeatedKey()
    begin
        Reads.Equal(Reads.Read('bomdup.json'), '?');
    end;

    [Test]
    procedure ByteOrderMark_Windows()
    begin
        Reads.Equal(Reads.ReadWindows('bom.json'), '?');
    end;

    [Test]
    procedure OtherCharactersNoJson()
    begin
        Reads.Equal(Reads.Read('umlaut.txt'), '?');
    end;

    [Test]
    procedure ReadFromText_RepeatedKeyWithMemberBetween()
    begin
        Reads.Equal(Reads.ReadFromText('{"k":1,"b":0,"k":2}'), '?');
    end;

    [Test]
    procedure RepeatedKey_ValueWithSign()
    begin
        Reads.Equal(Reads.Read('signed.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_ValueWithExponent()
    begin
        Reads.Equal(Reads.Read('exponent.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_ValueBeyondInteger()
    begin
        Reads.Equal(Reads.Read('beyond.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_WithoutQuotes()
    begin
        Reads.Equal(Reads.Read('unquoted.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_BlankBetween()
    begin
        Reads.Equal(Reads.Read('blank.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_LineFeedAfterRoot()
    begin
        Reads.Equal(Reads.Read('duplf.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_CommentInside()
    begin
        Reads.Equal(Reads.Read('comment.json'), '?');
    end;

    [Test]
    procedure ArrayRoot_LineFeedAfterIt()
    begin
        Reads.Equal(Reads.Read('arrlf.json'), '?');
    end;

    [Test]
    procedure ArrayRoot_TrailingComma()
    begin
        Reads.Equal(Reads.Read('arrcomma.json'), '?');
    end;

    [Test]
    procedure ArrayRoot_RepeatedKeyInside()
    begin
        Reads.Equal(Reads.Read('arrdup.json'), '?');
    end;

    [Test]
    procedure Root_WholeNumberLineFeed()
    begin
        Reads.Equal(Reads.Read('numlf.json'), '?');
    end;

    [Test]
    procedure Root_NegativeNumber()
    begin
        Reads.Equal(Reads.Read('negative.json'), '?');
    end;

    [Test]
    procedure Root_NumberBeyondInteger()
    begin
        Reads.Equal(Reads.Read('big.json'), '?');
    end;

    [Test]
    procedure ByteOrderMark_AsciiObject()
    begin
        Reads.Equal(Reads.Read('bomascii.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_ThreeTimes()
    begin
        Reads.Equal(Reads.Read('dup3.json'), '?');
    end;
}
