// Objects main refuses, raises for or reads as another value, and the change reads.
codeunit 78641 "NB RJ Object Tests"
{
    Subtype = Test;

    var
        Reads: Codeunit "NB RJ Reads";

    [Test]
    procedure RepeatedKey_Directly()
    begin
        Reads.Equal(Reads.Read('dup.json'), '{"k":2,"b":0,"a":0}');
    end;

    [Test]
    procedure RepeatedKey_Directly_Utf8()
    begin
        Reads.Equal(Reads.ReadUtf8('dup.json'), '{"k":2,"b":0,"a":0}');
    end;

    [Test]
    procedure RepeatedKey_Directly_ThreeTimes()
    begin
        Reads.Equal(Reads.Read('dup3.json'), '{"k":3,"b":0}');
    end;

    [Test]
    procedure RepeatedKey_Directly_TextValues()
    begin
        Reads.Equal(Reads.Read('duptext.json'), '{"k":"y"}');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween()
    begin
        Reads.Equal(Reads.Read('between.json'), '{"a":3,"b":2}');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween_Utf8()
    begin
        Reads.Equal(Reads.ReadUtf8('between.json'), '{"a":3,"b":2}');
    end;

    [Test]
    procedure LineCommentBehindObject()
    begin
        Reads.Equal(Reads.Read('objcomment.json'), '{"x":1}');
    end;

    [Test]
    procedure ReadFromText_RepeatedKey_MemberBetween()
    begin
        Reads.Equal(Reads.ReadFromText('{"a":1,"b":2,"a":3}'), '{"a":3,"b":2}');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween_NotTheFirst()
    begin
        Reads.Equal(Reads.Read('second.json'), '{"z":0,"a":3,"b":2}');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween_Text()
    begin
        Reads.Equal(Reads.Read('between-text.json'), '{"a":"y","b":0}');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween_NumberThenText()
    begin
        Reads.Equal(Reads.Read('between-numberthentext.json'), '{"a":"y","b":0}');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween_TextThenNumber()
    begin
        Reads.Equal(Reads.Read('between-textthennumber.json'), '{"a":1,"b":0}');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween_Decimal()
    begin
        Reads.Equal(Reads.Read('between-decimal.json'), '{"a":2.5,"b":0}');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween_Null()
    begin
        Reads.Equal(Reads.Read('between-null.json'), '{"a":null,"b":0}');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween_Object()
    begin
        Reads.Equal(Reads.Read('between-object.json'), '{"a":{"y":2},"b":0}');
    end;

    [Test]
    procedure RepeatedKey_MemberBetween_Array()
    begin
        Reads.Equal(Reads.Read('between-array.json'), '{"a":[2],"b":0}');
    end;

    [Test]
    procedure RepeatedKey_InNestedObject()
    begin
        Reads.Equal(Reads.Read('nested.json'), '{"o":{"k":2}}');
    end;

    [Test]
    procedure RepeatedKey_InArrayElement()
    begin
        Reads.Equal(Reads.Read('inarray.json'), '{"o":[{"k":2,"b":0}]}');
    end;

    [Test]
    procedure RepeatedKey_TwoDifferentKeys()
    begin
        Reads.Equal(Reads.Read('tworepeats.json'), '{"a":3,"b":4}');
    end;

    [Test]
    procedure VerticalTabBeforeObject()
    begin
        Reads.Equal(Reads.Read('vtab.json'), '{"x":1}');
    end;

    [Test]
    procedure FormFeedBeforeObject()
    begin
        Reads.Equal(Reads.Read('formfeed.json'), '{"x":1}');
    end;

    [Test]
    procedure NoBreakSpaceBeforeObject_Utf8()
    begin
        Reads.Equal(Reads.ReadUtf8('nbsp.json'), '{"x":1}');
    end;

    [Test]
    procedure EmptyElement_First()
    begin
        Reads.Equal(Reads.Read('leadcomma.json'), '{"a":[undefined,1]}');
    end;

    [Test]
    procedure EmptyElement_Between()
    begin
        Reads.Equal(Reads.Read('twocommas.json'), '{"a":[1,undefined,2]}');
    end;

    [Test]
    procedure Infinity()
    begin
        Reads.Equal(Reads.Read('infinity.json'), '{"a":"Infinity"}');
    end;

    [Test]
    procedure RawTabInText()
    begin
        Reads.Equal(Reads.Read('rawtab.json'), '{"a":"x\ty"}');
    end;

    [Test]
    procedure FormFeedBehindColon()
    begin
        Reads.Equal(Reads.Read('ffcolon.json'), '{"a":1}');
    end;

    [Test]
    procedure LineCommentBehindBrace()
    begin
        Reads.Equal(Reads.Read('commentopen.json'), '{"a":1}');
    end;

    [Test]
    procedure OctalNumber()
    begin
        Reads.Equal(Reads.Read('octal.json'), '{"a":8}');
    end;

    [Test]
    procedure LeadingPoint()
    begin
        Reads.Equal(Reads.Read('point.json'), '{"a":0.5}');
    end;

    [Test]
    procedure DollarInKeyWithoutQuotes()
    begin
        Reads.Equal(Reads.Read('dollarkey.json'), '{"$a":1}');
    end;

    [Test]
    procedure ZeroByteBehindObject()
    begin
        Reads.Equal(Reads.Read('zerobehind.json'), '{"x":1}');
    end;

    [Test]
    procedure OtherCharacterInText_NoEncoding()
    begin
        Reads.Equal(Reads.Read('umlautvalue.json'), '{"x":"Ã¤"}');
    end;

    [Test]
    procedure ReadFromStream_RepeatedKey_MemberBetween()
    begin
        Reads.Equal(Reads.ReadFromStream('streamdup.json'), '{"a":3,"b":2}');
    end;

    [Test]
    procedure ReadFromStream_VerticalTab()
    begin
        Reads.Equal(Reads.ReadFromStream('vtab.json'), '{"x":1}');
    end;

    [Test]
    procedure ReadFromText_Token_RepeatedKey()
    begin
        Reads.Equal(Reads.ReadTokenFromText('{"a":1,"b":2,"a":3}'), '{"a":3,"b":2}');
    end;

    [Test]
    procedure ReadFromText_OctalNumber()
    begin
        Reads.Equal(Reads.ReadFromText('{"a":010}'), '{"a":8}');
    end;

    [Test]
    procedure ReadFromText_NumbersNotJson()
    begin
        Reads.Equal(Reads.ReadFromText('{"a":.5,"b":5.,"c":0x10,"d":undefined}'), '{"a":0.5,"b":5.0,"c":16,"d":undefined}');
    end;

    [Test]
    procedure ReadFromText_LeadingZeroPointAndExponent()
    begin
        Reads.Equal(Reads.ReadFromText('{"a":-01.,"b":-01.5E1,"c":-05E+1,"d":-08.e-1}'), '{"a":-1.0,"b":-15.0,"c":-50.0,"d":-0.8}');
    end;

    [Test]
    procedure ReadFromText_CapitalExponent()
    begin
        Reads.Equal(Reads.ReadFromText('{"a":.5E1,"b":5.E1,"c":-.5E-1}'), '{"a":5.0,"b":50.0,"c":-0.05}');
    end;

    [Test]
    procedure ReadFromText_Token_Elements()
    begin
        Reads.Equal(Reads.ReadTokenFromText('[,.5,010,-Infinity]'), '[undefined,0.5,8,"-Infinity"]');
    end;

    [Test]
    procedure ReadFromText_KeyWithoutQuotes()
    begin
        Reads.Equal(Reads.ReadFromText('{1a:1,$b:2}'), '{"1a":1,"$b":2}');
    end;
}
