// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-al-literals
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// Verbatim text literals (@'...') where a plain literal converts to Char (al-runner issue 10185). Each cell runs the verbatim form and,
// next to it, the same statement with a plain literal ("... plain"). A one-character verbatim literal is a Char exactly like a plain
// one: assignment to Char, Integer, Decimal, Byte, Option and a Char array; Char arithmetic (Ch - @'A', @'A' + Ch); comparison, in-set
// and case labels; for-loop bounds; a Char parameter and a Char return value; a Variant holds it as a Char. An empty or longer verbatim
// literal is Text (Ch + @'' and Ch + @'AB' concatenate). Compile errors: must-not-compile cases 4013 to 4017.
// Probe: standalone app on local BC 29.0, 28.5 and 27.5 (BC on Linux, the corpus CI setup); every literal asserted below is what
// those tiers produced. The corpus CI matrix confirms it.
// BC versions: 27, 28, 29
codeunit 78132 "LT VL Char Conversions"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Assign_OneChar_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveCells(Observer, 'char|char plain|integer|integer plain|decimal|decimal plain|byte|byte plain|option|option plain|guid|guid plain|code|char array|char array plain');
        Observer.Expect('char', 'a 97');
        Observer.Expect('char plain', 'a 97');
        Observer.Expect('integer', '97');
        Observer.Expect('integer plain', '97');
        Observer.Expect('decimal', '49');
        Observer.Expect('decimal plain', '49');
        Observer.Expect('byte', 'a');
        Observer.Expect('byte plain', 'a');
        Observer.Expect('option', '66');
        Observer.Expect('option plain', '66');
        Observer.Expect('guid', '{00000000-0000-0000-0000-000000000001}');
        Observer.Expect('guid plain', '{00000000-0000-0000-0000-000000000001}');
        Observer.Expect('code', 'ABC');
        Observer.Expect('char array', '113');
        Observer.Expect('char array plain', '113');
        Observer.Verify();
    end;

    [Test]
    procedure Arithmetic_Char_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveCells(Observer, 'char minus|char minus plain|lit plus char|lit plus char plain|char plus empty|char plus empty plain|char plus two|char plus two plain|int plus lit|int plus lit plain|char plus lit|char plus lit plain');
        Observer.Expect('char minus', '2');
        Observer.Expect('char minus plain', '2');
        Observer.Expect('lit plus char', '132');
        Observer.Expect('lit plus char plain', '132');
        Observer.Expect('char plus empty', 'C');
        Observer.Expect('char plus empty plain', 'C');
        Observer.Expect('char plus two', 'CAB');
        Observer.Expect('char plus two plain', 'CAB');
        Observer.Expect('int plus lit', '98');
        Observer.Expect('int plus lit plain', '98');
        Observer.Expect('char plus lit', '132');
        Observer.Expect('char plus lit plain', '132');
        Observer.Verify();
    end;

    [Test]
    procedure Compare_Char_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveCells(Observer, 'char equals|char equals plain|char less|char less plain|int equals|int equals plain|text equals empty|in set|in set plain|case char|case char plain|case text|char equals text var');
        Observer.Expect('char equals', 'Yes');
        Observer.Expect('char equals plain', 'Yes');
        Observer.Expect('char less', 'Yes');
        Observer.Expect('char less plain', 'Yes');
        Observer.Expect('int equals', 'Yes');
        Observer.Expect('int equals plain', 'Yes');
        Observer.Expect('text equals empty', 'Yes');
        Observer.Expect('in set', 'Yes');
        Observer.Expect('in set plain', 'Yes');
        Observer.Expect('case char', 'matched');
        Observer.Expect('case char plain', 'matched');
        Observer.Expect('case text', 'matched');
        Observer.Expect('char equals text var', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Flow_Char_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveCells(Observer, 'for|for plain|char param|char param plain|char exit|char exit plain|text param');
        Observer.Expect('for', 'abc');
        Observer.Expect('for plain', 'abc');
        Observer.Expect('char param', '97');
        Observer.Expect('char param plain', '97');
        Observer.Expect('char exit', '122');
        Observer.Expect('char exit plain', '122');
        Observer.Expect('text param', 'a''b|3');
        Observer.Verify();
    end;

    [Test]
    procedure Variant_And_Text_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveCells(Observer, 'variant one|variant one plain|variant two|variant empty|strsubstno|error|concat|strlen quote|format|text empty len|message text');
        Observer.Expect('variant one', 'char=Yes text=No code=No value=a');
        Observer.Expect('variant one plain', 'char=Yes text=No code=No value=a');
        Observer.Expect('variant two', 'char=No text=Yes code=No value=ab');
        Observer.Expect('variant empty', 'char=No text=Yes code=No value=');
        Observer.Expect('strsubstno', '1-b');
        Observer.Expect('error', 'error: E 1');
        Observer.Expect('concat', 'abc');
        Observer.Expect('strlen quote', '3');
        Observer.Expect('format', 'x');
        Observer.Expect('text empty len', '0');
        Observer.Expect('message text', 'p and q');
        Observer.Verify();
    end;

    local procedure ObserveCells(var Observer: Codeunit "Probe Observer"; Names: Text)
    var
        Name: Text;
        Res: Text;
    begin
        foreach Name in Names.Split('|') do begin
            Res := '';
            ClearLastError();
            if Cell(Name, Res) then
                Observer.Observe(Name, Res)
            else
                Observer.Observe(Name, 'error: ' + GetLastErrorText());
        end;
    end;

    [TryFunction]
    local procedure Cell(Name: Text; var Res: Text)
    var
        Ch: Char;
        I: Integer;
        D: Decimal;
        By: Byte;
        O: Option A,B;
        G: Guid;
        C: Code[10];
        A: array[2] of Char;
        T: Text;
        V: Variant;
    begin
        Ch := 'C';
        case Name of
            'char':
                begin
                    Ch := @'a';
                    I := Ch;
                    Res := Format(Ch) + ' ' + Format(I);
                end;
            'char plain':
                begin
                    Ch := 'a';
                    I := Ch;
                    Res := Format(Ch) + ' ' + Format(I);
                end;
            'integer':
                begin
                    I := @'a';
                    Res := Format(I);
                end;
            'integer plain':
                begin
                    I := 'a';
                    Res := Format(I);
                end;
            'decimal':
                begin
                    D := @'1';
                    Res := Format(D, 0, 9);
                end;
            'decimal plain':
                begin
                    D := '1';
                    Res := Format(D, 0, 9);
                end;
            'byte':
                begin
                    By := @'a';
                    Res := Format(By);
                end;
            'byte plain':
                begin
                    By := 'a';
                    Res := Format(By);
                end;
            'option':
                begin
                    O := @'B';
                    I := O;
                    Res := Format(I);
                end;
            'option plain':
                begin
                    O := 'B';
                    I := O;
                    Res := Format(I);
                end;
            'guid':
                begin
                    G := @'{00000000-0000-0000-0000-000000000001}';
                    Res := Format(G);
                end;
            'guid plain':
                begin
                    G := '{00000000-0000-0000-0000-000000000001}';
                    Res := Format(G);
                end;
            'code':
                begin
                    C := @'abc';
                    Res := C;
                end;
            'char array':
                begin
                    A[1] := @'q';
                    I := A[1];
                    Res := Format(I);
                end;
            'char array plain':
                begin
                    A[1] := 'q';
                    I := A[1];
                    Res := Format(I);
                end;
            'char minus':
                begin
                    I := Ch - @'A';
                    Res := Format(I);
                end;
            'char minus plain':
                begin
                    I := Ch - 'A';
                    Res := Format(I);
                end;
            'lit plus char':
                Res := Format(@'A' + Ch);
            'lit plus char plain':
                Res := Format('A' + Ch);
            'char plus empty':
                Res := Format(Ch + @'');
            'char plus empty plain':
                Res := Format(Ch + '');
            'char plus two':
                Res := Format(Ch + @'AB');
            'char plus two plain':
                Res := Format(Ch + 'AB');
            'int plus lit':
                begin
                    I := 1 + @'a';
                    Res := Format(I);
                end;
            'int plus lit plain':
                begin
                    I := 1 + 'a';
                    Res := Format(I);
                end;
            'char plus lit':
                Res := Format(Ch + @'A');
            'char plus lit plain':
                Res := Format(Ch + 'A');
            'char equals':
                Res := Format(Ch = @'C');
            'char equals plain':
                Res := Format(Ch = 'C');
            'char less':
                Res := Format(Ch < @'D');
            'char less plain':
                Res := Format(Ch < 'D');
            'int equals':
                begin
                    I := 97;
                    Res := Format(I = @'a');
                end;
            'int equals plain':
                begin
                    I := 97;
                    Res := Format(I = 'a');
                end;
            'text equals empty':
                Res := Format(T = @'');
            'in set':
                Res := Format(Ch in [@'B', @'C']);
            'in set plain':
                Res := Format(Ch in ['B', 'C']);
            'case char':
                case Ch of
                    @'C':
                        Res := 'matched';
                    else
                        Res := 'else';
                end;
            'case char plain':
                case Ch of
                    'C':
                        Res := 'matched';
                    else
                        Res := 'else';
                end;
            'case text':
                begin
                    T := 'a';
                    case T of
                        @'a':
                            Res := 'matched';
                        else
                            Res := 'else';
                    end;
                end;
            'char equals text var':
                begin
                    T := @'C';
                    Res := Format(Ch = T);
                end;
            'for':
                for Ch := @'a' to @'c' do
                    Res += Format(Ch);
            'for plain':
                for Ch := 'a' to 'c' do
                    Res += Format(Ch);
            'char param':
                Res := Format(CharParam(@'a'));
            'char param plain':
                Res := Format(CharParam('a'));
            'char exit':
                begin
                    I := CharExit();
                    Res := Format(I);
                end;
            'char exit plain':
                begin
                    I := CharExitPlain();
                    Res := Format(I);
                end;
            'text param':
                Res := TextParam(@'a''b');
            'variant one':
                begin
                    V := @'a';
                    Res := VariantKind(V);
                end;
            'variant one plain':
                begin
                    V := 'a';
                    Res := VariantKind(V);
                end;
            'variant two':
                begin
                    V := @'ab';
                    Res := VariantKind(V);
                end;
            'variant empty':
                begin
                    V := @'';
                    Res := VariantKind(V);
                end;
            'strsubstno':
                Res := StrSubstNo(@'%1-%2', 1, 'b');
            'error':
                Error(@'E %1', 1);
            'concat':
                Res := @'a' + 'b' + @'c';
            'strlen quote':
                Res := Format(StrLen(@'a''b'));
            'format':
                Res := Format(@'x');
            'text empty len':
                Res := Format(StrLen(@''));
            'message text':
                begin
                    T := @'%1 and %2';
                    Res := StrSubstNo(T, 'p', 'q');
                end;
            else
                Error('unknown cell %1', Name);
        end;
    end;

    local procedure CharParam(X: Char): Integer
    begin
        exit(X);
    end;

    local procedure CharExit(): Char
    begin
        exit(@'z');
    end;

    local procedure CharExitPlain(): Char
    begin
        exit('z');
    end;

    local procedure TextParam(X: Text): Text
    begin
        exit(X + '|' + Format(StrLen(X)));
    end;

    local procedure VariantKind(V: Variant): Text
    begin
        exit(StrSubstNo('char=%1 text=%2 code=%3 value=%4', V.IsChar(), V.IsText(), V.IsCode(), Format(V)));
    end;
}
