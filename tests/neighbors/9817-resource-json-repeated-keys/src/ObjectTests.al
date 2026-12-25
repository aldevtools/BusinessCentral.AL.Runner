// Objects main refuses and the change reads.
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
}
