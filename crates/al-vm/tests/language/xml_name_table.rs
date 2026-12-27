//! The names of an XmlNameTable the corpus does not measure refuse, and never answer (al-builtins `xml/name_table.rs`; what is
//! measured: that file's header). The same for the other shapes of
//! Format of an XML value (`xml/format_node.rs`).

use al_builtins::describe::Describe;
use al_builtins::native::Signal;
use al_testkit::{run_in, text};

fn run(body: &str) -> Result<al_builtins::value::Value, Signal> {
    let src = format!(
        "codeunit 69865 T {{ procedure F(): Text var Doc: XmlDocument; Mgr: XmlNamespaceManager; NT: XmlNameTable; E: XmlElement; \
         V: Variant; Txt: Text; begin XmlDocument.ReadFrom('<a/>', Doc); {body} end; }}"
    );
    run_in(&src, "T", "F")
}

#[test]
fn the_table_of_a_document_with_more_than_one_element_answers_only_for_added_names() {
    for body in [
        "XmlDocument.ReadFrom('<a><b/></a>', Doc); exit(Format(Doc.NameTable().Get('b', Txt)));",
        "Doc := XmlDocument.Create(); exit(Format(Doc.NameTable().Get('b', Txt)));",
        "Doc.GetRoot(E); E.SetAttribute('x', '1'); exit(Format(Doc.NameTable().Get('b', Txt)));",
        "XmlDocument.ReadFrom('<a><b/></a>', Doc); Mgr.NameTable(Doc.NameTable()); exit(Format(Mgr.NameTable().Get('b', Txt)));",
    ] {
        match run(body) {
            Err(s @ Signal::Unsupported(_)) => assert_eq!(
                s.describe(),
                "XmlNameTable.Get of a name on the table of a document that is more than one element (not pinned)",
                "{body}"
            ),
            other => panic!("{body}: {other:?}"),
        }
    }
    assert_eq!(
        text(run(
            "XmlDocument.ReadFrom('<a><b/></a>', Doc); NT := Doc.NameTable(); NT.Add('x'); exit(Format(NT.Get('x', Txt)) + Txt);"
        )),
        "Yesx"
    );
}

#[test]
fn format_of_an_unmeasured_xml_value_refuses() {
    for body in [
        "V := Doc; exit(Format(V));",
        "exit(Format(Doc, 0, 9));",
        "exit(StrSubstNo('%1', Doc));",
        "E := XmlElement.Create('e'); exit(Format(E));",
        "XmlDocument.ReadFrom('<a><b/></a>', Doc); exit(Format(Doc));",
        "exit(Format(XmlText.Create('a&b')));",
    ] {
        let got = run(body);
        assert!(matches!(got, Err(Signal::Unsupported(_))), "{body}: {got:?}");
    }
}
