//! The states of an XmlNameTable the corpus does not measure refuse, and never answer (al-builtins `xml/name_table.rs`; what is
//! measured: corpus:"LT XmT XPath Namespaces"/NameTable_Basics and Y29_NameTable_AssignForm_*). The same for the other shapes of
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
fn a_table_answers_only_where_it_is_measured() {
    assert_eq!(
        text(run("NT.Add('abc'); exit(Format(NT.Get('abc', Txt)) + Txt);")),
        "Yesabc"
    );
    let state = "XmlNameTable.Get in a state of the table, or of a name, that is not pinned";
    for (body, why) in [
        ("NT.Add('abc'); exit(Format(NT.Get('x', Txt)));", state),
        ("exit(Format(NT.Get('', Txt)));", state),
        ("exit(Format(Doc.NameTable().Get('a', Txt)));", state),
        (
            "Mgr.NameTable(NT); Mgr.AddNamespace('p', 'u'); exit(Format(NT.Get('p', Txt)));",
            state,
        ),
        (
            "NT.Add('abc'); NT.Get('abc', Txt); exit(Txt);",
            "XmlNameTable.Get with its result unused (not pinned)",
        ),
        (
            "Txt := 'z'; exit(Format(NT.Get('abc', Txt)));",
            "XmlNameTable.Get of a missing name into a variable that holds a text (not pinned)",
        ),
        (
            "NT := Doc.NameTable(); exit(NT.Add('x'));",
            "XmlNameTable.Add on the table of a document or a namespace manager (not pinned)",
        ),
        (
            "NT := Mgr.NameTable(); exit('');",
            "XmlNamespaceManager.NameTable read back (not pinned)",
        ),
    ] {
        match run(body) {
            Err(s @ Signal::Unsupported(_)) => assert_eq!(s.describe(), why, "{body}"),
            other => panic!("{body}: {other:?}"),
        }
    }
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
