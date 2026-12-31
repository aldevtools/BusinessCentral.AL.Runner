//! A document that the import rule of al-vm `xmlports/namespace_import.rs` does not decide has the answer of the port's lowering
//! without that rule (`ir::XmlPort::without_rule`), and is not counted as an assumed pass:
//! - a Direction = Both port with UseDefaultNamespace and named prefixes fails every import
//!   (corpus:"LT XDN Namespace Tests"/XDN_TextLeaf_Import);
//! - a port that names `''` and has no `""` entry is refused.

use al_testrun::Outcome;

const SRC: &str = r#"
table 50280 "XR Blob" { fields { field(1; K; Integer) { } field(2; B; Blob) { } } keys { key(PK; K) { } } }
xmlport 50281 "XR Default" { Direction = Both; Format = Xml; UseRequestPage = false; Encoding = UTF8;
    DefaultNamespace = 'urn:d'; UseDefaultNamespace = true; Namespaces = ns1 = 'urn:1', ns2 = 'urn:1';
    schema { textelement(Root) { textelement(A) { NamespacePrefix = ns1; } textelement(B) { } } } }
xmlport 50282 "XR Blank" { Direction = Import; Format = Xml; UseRequestPage = false; Encoding = UTF8;
    Namespaces = ns1 = 'urn:1';
    schema { textelement(Root) { tableelement(R; "XR Blob") { NamespacePrefix = ''; UseTemporary = true;
        fieldelement(K; R.K) { NamespacePrefix = ns1; } } } } }
codeunit 50283 T { Subtype = Test;
    local procedure Import(Id: Integer; Xml: Text)
    var R: Record "XR Blob" temporary; OutS: OutStream; InS: InStream;
    begin
        R.B.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText(Xml);
        R.B.CreateInStream(InS, TextEncoding::UTF8);
        Xmlport.Import(Id, InS);
    end;
    local procedure DefaultFails(Xml: Text)
    begin
        asserterror Import(50281, Xml);
        if GetLastErrorText() <> 'The prefix  is not defined in the Namespaces property of the XMLPort.' then Error(GetLastErrorText());
    end;
    [Test] procedure DefaultOtherRoot() begin DefaultFails('<Other xmlns="urn:d"/>'); end;
    [Test] procedure DefaultUnreadable() begin DefaultFails('<Root'); end;
    [Test] procedure DefaultTextFirst() begin DefaultFails('<Root xmlns="urn:d" xmlns:ns1="urn:1">x<ns1:A>a</ns1:A><B>b</B></Root>'); end;
    [Test] procedure BlankOtherRoot() begin Import(50282, '<Other/>'); end;
    [Test] procedure BlankUnreadable() begin Import(50282, '<Root'); end;
    [Test] procedure BlankEmpty() begin Import(50282, ''); end;
    [Test] procedure BlankTextFirst() begin Import(50282, '<Root xmlns:ns1="urn:1">x<R><ns1:K>1</ns1:K></R></Root>'); end;
}
"#;

#[test]
fn a_document_outside_the_rule_has_the_answer_of_the_port_without_it() {
    let got = al_testkit::outcomes_and_marks_alone_in(SRC, "T");
    assert_eq!(got.len(), 7);
    for (name, outcome, marks) in got {
        if name.starts_with("Default") {
            assert_eq!(outcome, Outcome::Pass, "{name}");
            assert!(marks.is_empty(), "{name}: {marks:?}");
        } else {
            assert!(
                matches!(&outcome, Outcome::NotRun(why) if why.contains("NamespacePrefix `` is not a declared namespace (not pinned)")),
                "{name}: {outcome:?}"
            );
        }
    }
}
