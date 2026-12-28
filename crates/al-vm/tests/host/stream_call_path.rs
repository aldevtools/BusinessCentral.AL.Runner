//! `InStream.Read`, `OutStream.Write` and `TextBuilder.Append` on a local variable run in place (`Session::run_in_place_builtin`,
//! the native on the local in place); on a global they run on `run_builtin`. Both give the same results, the raise of a read
//! after the end included, and the local stays usable after it (a `var` parameter too).

use al_testkit::text;

fn src(local: bool) -> String {
    let (decl, globals) = if local {
        ("Rec: Record B temporary; OutS: OutStream; InS: InStream;", "")
    } else {
        ("", "var Rec: Record B temporary; OutS: OutStream; InS: InStream;")
    };
    format!(
        r#"
table 50196 B {{ TableType = Temporary; fields {{ field(1; Id; Integer) {{ }} field(2; Data; Blob) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
codeunit 50196 C
{{
    {globals}

    procedure F(): Text
    var
        {decl} By: Byte; I: Integer; N: Integer; D: Decimal; R: Text;
    begin
        Rec.Data.CreateOutStream(OutS);
        for I := 1 to 5 do begin By := 64 + I; N := OutS.Write(By); end;
        R += Format(N) + ';';
        D := 1.5;
        OutS.Write(D);
        Rec.Data.CreateInStream(InS);
        for I := 1 to 5 do begin N := InS.Read(By); R += Format(N) + ':' + Format(By) + ';'; end;
        N := InS.Read(D);
        R += Format(N) + ':' + Format(D) + ';';
        N := InS.Read(By);
        R += Format(N) + ':' + Format(By) + ';';
        asserterror InS.Read(By);
        R += GetLastErrorCode() + ';' + Format(InS.EOS()) + ';';
        Rec.Data.CreateInStream(InS);
        ReadOne(InS, R);
        ReadOne(InS, R);
        exit(R);
    end;

    local procedure ReadOne(var S: InStream; var R: Text)
    var
        By: Byte; N: Integer;
    begin
        N := S.Read(By);
        R += Format(N) + ':' + Format(By) + ';';
    end;
}}
"#
    )
}

/// A TextBuilder appended to as a local or as a global, shared with a second variable, through a `var` parameter and with
/// its own text.
fn builder_src(local: bool) -> String {
    let (decl, globals) = if local {
        ("Tb: TextBuilder; Other: TextBuilder;", "")
    } else {
        ("", "var Tb: TextBuilder; Other: TextBuilder;")
    };
    format!(
        r#"
codeunit 50196 C
{{
    {globals}

    procedure F(): Text
    var
        {decl} T: Text; C: Code[10]; I: Integer; Ok: Boolean;
    begin
        T := 'é😀';
        C := 'ab';
        Ok := Tb.Append('');
        for I := 1 to 3 do Tb.Append(CopyStr('abc', I, 1));
        Other := Tb;
        Tb.Append(T);
        Tb.AppendLine(C);
        Tb.AppendLine();
        Add(Tb);
        Tb.Append(Tb.ToText());
        exit(Format(Ok) + ';' + Format(Tb.Length()) + ';' + Format(Tb.Capacity()) + ';' + Tb.ToText() + ';' + Other.ToText());
    end;

    local procedure Add(var B: TextBuilder)
    begin
        B.Append('z');
    end;
}}
"#
    )
}

#[test]
fn a_local_text_builder_appends_as_a_global_one() {
    let run = |local| text(al_testkit::run_in(&builder_src(local), "C", "F"));
    let global = run(false);
    assert!(global.contains("abcé😀AB\r\n\r\nzabcé😀AB\r\n\r\nz"), "{global:?}");
    assert_eq!(run(true), global);
}

/// An appended `CopyStr` that raises leaves the builder as it was, and one that cuts the builder's own text appends the text
/// as it was before the call.
#[test]
fn a_copystr_that_raises_or_reads_the_builder_appends_as_before() {
    let src = |local: bool| {
        let (decl, globals) = if local {
            ("Tb: TextBuilder; ", "")
        } else {
            ("", "var Tb: TextBuilder;")
        };
        format!(
            r#"
codeunit 50196 C
{{
    {globals}

    procedure F(): Text
    var
        {decl}Zero: Integer; R: Text;
    begin
        Tb.Append('abc');
        asserterror Tb.Append(CopyStr('xyz', Zero, 1));
        R := Tb.ToText() + ';' + Format(GetLastErrorText() <> '') + ';';
        asserterror Tb.AppendLine(CopyStr('xyz', 1, Zero - 1));
        R += Tb.ToText() + ';';
        Tb.Append(CopyStr(Tb.ToText(), 2, 2));
        R += Tb.ToText() + ';';
        Tb.Append(CopyStr('xyz', Tb.Length(), 1));
        Tb.Append(CopyStr('xyz', Zero + 1, 2));
        Tb.AppendLine(CopyStr('xyz', 3));
        exit(R + Tb.ToText());
    end;
}}
"#
        )
    };
    let run = |local| text(al_testkit::run_in(&src(local), "C", "F"));
    let global = run(false);
    assert_eq!(global, "abc;Yes;abc;abcbc;abcbcxyz\r\n");
    assert_eq!(run(true), global);
}

fn run(local: bool) -> String {
    text(al_testkit::run_in(&src(local), "C", "F"))
}

#[test]
fn a_local_stream_reads_and_writes_as_a_global_one() {
    let global = run(false);
    assert_eq!(run(true), global);
    // The result main gives; the literal was taken from a run of main.
    assert_eq!(
        global,
        "1;1:A;1:B;1:C;1:D;1:E;12:1.5;0:\0;InvalidStreamData;Yes;1:A;1:B;"
    );
}
