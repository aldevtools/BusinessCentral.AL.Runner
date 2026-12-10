// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-al-literals
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// Verbatim text literals (@'...') as the text of a Label and of a TextConst (al-runner issue 10185). The value is the text between
// the quotes, with a doubled quote read as one quote, exactly as a plain literal: Locked, Comment (itself a verbatim literal),
// MaxLength (the text is cut to MaxLength, compiler warning AL0650), %1 placeholders through StrSubstNo, an empty literal, a multi-line
// literal (LF in this file; the CRLF form is VerbatimLiteralCrlf.al), several TextConst languages under GlobalLanguage 1033 and 1031.
// Probe: standalone app on local BC 29.0, 28.5 and 27.5 (BC on Linux, the corpus CI setup); every literal asserted below is what
// those tiers produced. The corpus CI matrix confirms it.
// BC versions: 27, 28, 29
codeunit 78130 "LT VL Declarations"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        LPlain: Label @'abc';
        LLocked: Label @'abc', Locked = true;
        LPct: Label @'v %1', Comment = '%1 = a number';
        LPct2: Label @'%1-%2', Locked = true;
        LEmptyMax: Label @'', MaxLength = 5;
        LEmptyPlain: Label '';
        LOverMax: Label @'abcdef', MaxLength = 3;
        LMulti: Label @'a
b';
        LQuote: Label @'it''s';
        LBackslash: Label @'a\b';
        LCommentVerbatim: Label 'x', Comment = @'c';
        LAll: Label @'abc', Comment = @'c', Locked = true, MaxLength = 10;
        TcEnu: TextConst ENU = @'abc';
        TcTwo: TextConst DEU = @'x', ENU = @'y''z';
        TcEmpty: TextConst ENU = @'';
        TcEmptyPlain: TextConst ENU = '';
        TcMixed: TextConst DEU = 'x', ENU = @'y';
        TcOnlyDeu: TextConst DEU = @'nur';
        TcMulti: TextConst ENU = @'a
b';
        TcPct: TextConst ENU = @'t %1';

    [Test]
    procedure Label_Values_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
        T: Text;
    begin
        T := LPlain;
        Observer.Observe('plain', T);
        Observer.Observe('plain len', Format(StrLen(LPlain)));
        Observer.Observe('plain format', Format(LPlain));
        T := LLocked;
        Observer.Observe('locked', T);
        Observer.Observe('locked len', Format(StrLen(LLocked)));
        T := LQuote;
        Observer.Observe('quote', T);
        Observer.Observe('quote len', Format(StrLen(LQuote)));
        T := LBackslash;
        Observer.Observe('backslash', T);
        Observer.Observe('backslash len', Format(StrLen(LBackslash)));
        T := LCommentVerbatim;
        Observer.Observe('comment verbatim', T);
        T := LAll;
        Observer.Observe('all properties', T);
        T := LMulti;
        Observer.Observe('multi lf', T);
        Observer.Observe('multi lf len', Format(StrLen(LMulti)));
        Observer.Observe('concat', LPlain + '|' + LLocked);
        Observer.Observe('equals text', Format(LPlain = 'abc'));
        Observer.Expect('plain', 'abc');
        Observer.Expect('plain len', '3');
        Observer.Expect('plain format', 'abc');
        Observer.Expect('locked', 'abc');
        Observer.Expect('locked len', '3');
        Observer.Expect('quote', 'it''s');
        Observer.Expect('quote len', '4');
        Observer.Expect('backslash', 'a\b');
        Observer.Expect('backslash len', '3');
        Observer.Expect('comment verbatim', 'x');
        Observer.Expect('all properties', 'abc');
        Observer.Expect('multi lf', 'a\nb');
        Observer.Expect('multi lf len', '3');
        Observer.Expect('concat', 'abc|abc');
        Observer.Expect('equals text', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Label_StrSubstNo_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('pct one arg', StrSubstNo(LPct, 7));
        Observer.Observe('pct no arg', StrSubstNo(LPct));
        Observer.Observe('pct text arg', StrSubstNo(LPct, 'w'));
        Observer.Observe('pct2 two args', StrSubstNo(LPct2, 1, 'b'));
        Observer.Observe('pct2 one arg', StrSubstNo(LPct2, 1));
        Observer.Observe('pct raw', Format(LPct));
        Observer.Observe('textconst pct', StrSubstNo(TcPct, 5));
        Observer.Expect('pct one arg', 'v 7');
        Observer.Expect('pct no arg', 'v %1');
        Observer.Expect('pct text arg', 'v w');
        Observer.Expect('pct2 two args', '1-b');
        Observer.Expect('pct2 one arg', '1-%2');
        Observer.Expect('pct raw', 'v %1');
        Observer.Expect('textconst pct', 't 5');
        Observer.Verify();
    end;

    [Test]
    procedure Label_Empty_MaxLength_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
        T: Text;
        V: Variant;
    begin
        T := LEmptyMax;
        Observer.Observe('empty', '[' + T + ']');
        Observer.Observe('empty len', Format(StrLen(LEmptyMax)));
        Observer.Observe('empty equals', Format(LEmptyMax = ''));
        V := LEmptyMax;
        Observer.Observe('empty variant istext', Format(V.IsText()));
        Observer.Observe('empty variant format', '[' + Format(V) + ']');
        V := LEmptyPlain;
        Observer.Observe('plain empty variant istext', Format(V.IsText()));
        V := LPlain;
        Observer.Observe('variant istext', Format(V.IsText()));
        Observer.Observe('variant iscode', Format(V.IsCode()));
        T := LOverMax;
        Observer.Observe('over max', T);
        Observer.Observe('over max len', Format(StrLen(LOverMax)));
        Observer.Expect('empty', '[]');
        Observer.Expect('empty len', '0');
        Observer.Expect('empty equals', 'Yes');
        Observer.Expect('empty variant istext', 'No');
        Observer.Expect('empty variant format', '[]');
        Observer.Expect('plain empty variant istext', 'No');
        Observer.Expect('variant istext', 'No');
        Observer.Expect('variant iscode', 'No');
        Observer.Expect('over max', 'abc');
        Observer.Expect('over max len', '3');
        Observer.Verify();
    end;

    [Test]
    procedure TextConst_Values_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
        T: Text;
        V: Variant;
    begin
        T := TcEnu;
        Observer.Observe('enu', T);
        Observer.Observe('enu len', Format(StrLen(TcEnu)));
        Observer.Observe('enu format', Format(TcEnu));
        T := TcTwo;
        Observer.Observe('two', T);
        Observer.Observe('two len', Format(StrLen(TcTwo)));
        T := TcEmpty;
        Observer.Observe('empty', '[' + T + ']');
        Observer.Observe('empty len', Format(StrLen(TcEmpty)));
        V := TcEmpty;
        Observer.Observe('empty variant istext', Format(V.IsText()));
        Observer.Observe('empty variant format', '[' + Format(V) + ']');
        V := TcEmptyPlain;
        Observer.Observe('plain empty variant istext', Format(V.IsText()));
        V := TcEnu;
        Observer.Observe('variant istext', Format(V.IsText()));
        T := TcMixed;
        Observer.Observe('mixed', T);
        T := TcOnlyDeu;
        Observer.Observe('only deu', T);
        T := TcMulti;
        Observer.Observe('multi lf', T);
        Observer.Observe('multi lf len', Format(StrLen(TcMulti)));
        Observer.Expect('enu', 'abc');
        Observer.Expect('enu len', '3');
        Observer.Expect('enu format', 'abc');
        Observer.Expect('two', 'y''z');
        Observer.Expect('two len', '3');
        Observer.Expect('empty', '[]');
        Observer.Expect('empty len', '0');
        Observer.Expect('empty variant istext', 'No');
        Observer.Expect('empty variant format', '[]');
        Observer.Expect('plain empty variant istext', 'No');
        Observer.Expect('variant istext', 'No');
        Observer.Expect('mixed', 'y');
        Observer.Expect('only deu', 'nur');
        Observer.Expect('multi lf', 'a\nb');
        Observer.Expect('multi lf len', '3');
        Observer.Verify();
    end;

    [Test]
    procedure TextConst_GlobalLanguage_Deu_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
        OldLanguage: Integer;
        T: Text;
    begin
        OldLanguage := GlobalLanguage();
        GlobalLanguage(1031);
        T := TcTwo;
        Observer.Observe('deu two', T);
        T := TcMixed;
        Observer.Observe('deu mixed', T);
        T := TcOnlyDeu;
        Observer.Observe('deu only deu', T);
        T := TcEnu;
        Observer.Observe('deu enu', T);
        T := LPlain;
        Observer.Observe('deu label', T);
        GlobalLanguage(OldLanguage);
        T := TcTwo;
        Observer.Observe('back two', T);
        Observer.Expect('deu two', 'x');
        Observer.Expect('deu mixed', 'x');
        Observer.Expect('deu only deu', 'nur');
        Observer.Expect('deu enu', 'abc');
        Observer.Expect('deu label', 'abc');
        Observer.Expect('back two', 'y''z');
        Observer.Verify();
    end;
}
