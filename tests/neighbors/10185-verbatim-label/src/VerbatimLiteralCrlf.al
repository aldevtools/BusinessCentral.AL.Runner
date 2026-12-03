// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-al-literals
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// Multi-line verbatim literals (@'...') as Label and TextConst text in a source file with CRLF line endings (al-runner issue 10185).
// THIS FILE MUST KEEP CRLF LINE ENDINGS (the LF form is in VerbatimLiteralDeclarations.al). The text keeps CR LF.
// Probe: standalone app on local BC 29.0, 28.5 and 27.5 (BC on Linux, the corpus CI setup); every literal asserted below is what
// those tiers produced. The corpus CI matrix confirms it.
// BC versions: 27, 28, 29
codeunit 78133 "LT VL Crlf Declarations"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        LMulti: Label @'a
b';
        LMultiLocked: Label @'first
    second', Locked = true;
        TcMulti: TextConst ENU = @'a
b';
        TcMultiTwo: TextConst DEU = @'x
y', ENU = @'p
q';

    [Test]
    procedure Label_TextConst_Crlf_Verbatim()
    var
        Observer: Codeunit "Probe Observer";
        T: Text;
        Code2: Integer;
    begin
        T := LMulti;
        Observer.Observe('label', T);
        Observer.Observe('label len', Format(StrLen(T)));
        Code2 := T[2];
        Observer.Observe('label char 2', Format(Code2));
        T := LMultiLocked;
        Observer.Observe('label locked', T);
        Observer.Observe('label locked len', Format(StrLen(T)));
        T := TcMulti;
        Observer.Observe('textconst', T);
        Observer.Observe('textconst len', Format(StrLen(T)));
        T := TcMultiTwo;
        Observer.Observe('textconst two', T);
        Observer.Observe('textconst two len', Format(StrLen(T)));
        Observer.Expect('label', 'a\r\nb');
        Observer.Expect('label len', '4');
        Observer.Expect('label char 2', '13');
        Observer.Expect('label locked', 'first\r\n    second');
        Observer.Expect('label locked len', '17');
        Observer.Expect('textconst', 'a\r\nb');
        Observer.Expect('textconst len', '4');
        Observer.Expect('textconst two', 'p\r\nq');
        Observer.Expect('textconst two len', '4');
        Observer.Verify();
    end;
}
