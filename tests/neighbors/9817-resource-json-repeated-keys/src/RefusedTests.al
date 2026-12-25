// Shapes the change refuses. The expected '?' is never compared.
codeunit 78644 "NB RJ Refused Tests"
{
    Subtype = Test;

    var
        Reads: Codeunit "NB RJ Reads";

    [Test]
    procedure RepeatedKey_MemberBetween_NotTheFirst()
    begin
        Reads.Equal(Reads.Read('second.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween_Text()
    begin
        Reads.Equal(Reads.Read('between-text.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween_NumberThenText()
    begin
        Reads.Equal(Reads.Read('between-numberthentext.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween_TextThenNumber()
    begin
        Reads.Equal(Reads.Read('between-textthennumber.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween_Decimal()
    begin
        Reads.Equal(Reads.Read('between-decimal.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween_Null()
    begin
        Reads.Equal(Reads.Read('between-null.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween_Object()
    begin
        Reads.Equal(Reads.Read('between-object.json'), '?');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween_Array()
    begin
        Reads.Equal(Reads.Read('between-array.json'), '?');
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
    procedure RepeatedKey_MemberBetween_ByStream()
    begin
        Reads.Equal(Reads.ReadFromStream('streamdup.json'), '?');
    end;

    [Test]
    procedure ReadFromText_Token_RepeatedKey()
    begin
        Reads.Equal(Reads.ReadTokenFromText('{"a":1,"b":2,"a":3}'), '?');
    end;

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
    procedure RepeatedKey_TwoDifferentKeys()
    begin
        Reads.Equal(Reads.Read('tworepeats.json'), '?');
    end;

    [Test]
    procedure FormFeedBeforeObject()
    begin
        Reads.Equal(Reads.Read('formfeed.json'), '?');
    end;

    [Test]
    procedure NoBreakSpaceBeforeObject()
    begin
        Reads.Equal(Reads.Read('nbsp.json'), '?');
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
}
