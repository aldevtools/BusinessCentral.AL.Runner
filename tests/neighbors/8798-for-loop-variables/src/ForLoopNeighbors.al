// The `for` shapes next to the new compile errors. All of them compile on main and on the head.
// Valid loops first: a pass after a refused test is flagged.
codeunit 77160 "NB FL Tests"
{
    Subtype = Test;

    var
        GlobalT: Text;
        GlobalC: Char;

    [Test]
    procedure Valid_CharOneCharBounds()
    var
        c: Char;
        n: Integer;
    begin
        for c := '0' to '4' do
            n += 1;
        if n <> 5 then
            Error('n %1', n);
    end;

    [Test]
    procedure Valid_IntegerLoop()
    var
        i: Integer;
        n: Integer;
    begin
        for i := 1 to 3 do
            n += 1;
        if n <> 3 then
            Error('n %1', n);
    end;

    [Test]
    procedure Text_DownTo()
    var
        t: Text;
    begin
        for t := 3 downto 1 do;
    end;

    [Test]
    procedure TextWithLength_To()
    var
        t: Text[10];
    begin
        for t := 1 to 3 do;
    end;

    [Test]
    procedure Code_To()
    var
        k: Code[10];
    begin
        for k := 1 to 3 do;
    end;

    [Test]
    procedure TextArrayElement_To()
    var
        t: array[2] of Text;
    begin
        for t[1] := 1 to 3 do;
    end;

    [Test]
    procedure Char_LongStart()
    var
        c: Char;
    begin
        for c := '45' to 'z' do;
    end;

    [Test]
    procedure Char_EmptyEnd()
    var
        c: Char;
    begin
        for c := 'a' to '' do;
    end;

    [Test]
    procedure Char_DownTo_LongEnd()
    var
        c: Char;
    begin
        for c := 'z' downto '45' do;
    end;

    [Test]
    procedure Char_DownTo_EmptyStart()
    var
        c: Char;
    begin
        for c := '' downto 'a' do;
    end;

    [Test]
    procedure Char_VariableStart_LongEnd()
    var
        c: Char;
        first: Char;
    begin
        for c := first to '45' do;
    end;

    [Test]
    procedure Char_EmptyStart_VariableEnd()
    var
        c: Char;
        last: Char;
    begin
        for c := '' to last do;
    end;

    [Test]
    procedure CharArrayElement_LongEnd()
    var
        c: array[2] of Char;
    begin
        for c[1] := '0' to '45' do;
    end;

    [Test]
    procedure GlobalText_To()
    begin
        for GlobalT := 1 to 3 do;
    end;

    [Test]
    procedure GlobalChar_LongEnd()
    begin
        for GlobalC := '0' to '45' do;
    end;

    [Test]
    procedure ParameterText_To()
    var
        t: Text;
    begin
        LoopText(t);
    end;

    local procedure LoopText(var t: Text)
    begin
        for t := 1 to 3 do;
    end;

    [Test]
    procedure ReturnValueText_To()
    begin
        LoopReturn();
    end;

    local procedure LoopReturn() t: Text
    begin
        for t := 1 to 3 do;
    end;

    [Test]
    procedure Text_VariableBounds()
    var
        t: Text;
        a: Text;
        b: Text;
    begin
        for t := a to b do;
    end;

    [Test]
    procedure Text_MixedBounds()
    var
        t: Text;
    begin
        for t := '0' to 3 do;
    end;

    [Test]
    procedure Text_LongLiteralBounds()
    var
        t: Text;
    begin
        for t := '' to '45' do;
    end;

    [Test]
    procedure Char_ThreeCharacterEnd()
    var
        c: Char;
    begin
        for c := '0' to '456' do;
    end;
}
