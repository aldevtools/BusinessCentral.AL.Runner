//! The own text of a container text element in an export is served only in the shape corpus PR 2280 measures
//! (XpNestedNsOwnTextTests.al XNS_O1_Export: DefaultNamespace with UseDefaultNamespace = true, Encoding UTF8; assumption
//! `xmlport-container-own-text`). UseDefaultNamespace alone (BC's own namespace of the port) is not measured and is refused.

use al_testkit::{refusal, text};

fn run_go(props: &str) -> Result<al_builtins::value::Value, al_builtins::native::Signal> {
    let src = format!(
        r#"
table 72 "XO Blob" {{ fields {{ field(1; Id; Integer) {{ }} field(2; Data; Blob) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
xmlport 73 "XO Port"
{{
    Direction = Export; Format = Xml; Encoding = UTF8; UseRequestPage = false; {props}
    schema
    {{
        textelement(Doc)
        {{
            textelement(Grp)
            {{
                textelement(Leaf) {{ trigger OnBeforePassVariable() begin Leaf := 'l'; end; }}
                trigger OnBeforePassVariable() begin Grp := 'own'; end;
            }}
        }}
    }}
}}
codeunit 74 "XO Run"
{{
    procedure Go(): Text
    var XP: XmlPort "XO Port"; B: Record "XO Blob" temporary; OutS: OutStream; InS: InStream; L: Text; R: Text;
    begin
        B.Id := 1; B.Insert(); B.Data.CreateOutStream(OutS); XP.SetDestination(OutS); XP.Export();
        B.Data.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin InS.ReadText(L); R += L + '|'; end;
        exit(R);
    end;
}}
"#
    );
    al_testkit::run_in(&src, "XO Run", "Go")
}

#[test]
fn own_text_with_a_declared_default_namespace_is_served() {
    let out = text(run_go("DefaultNamespace = 'urn:o'; UseDefaultNamespace = true;"));
    assert!(out.contains("own"), "{out}");
}

#[test]
fn own_text_with_use_default_namespace_alone_is_refused() {
    let why = refusal(run_go("UseDefaultNamespace = true;"));
    assert!(why.contains("own text"), "{why}");
}
