//! `XmlElement.IsEmpty` of an element parsed from `<a></a>` (corpus:"LT XmT Element"/IsEmpty_States IsEmpty_States pins No)
//! after a child was added to it and removed again: the end-tag mark goes with the last child (XmlEmptyStringStates.al
//! `Element_ReplaceNodes_ParsedEndTag`).

use al_testkit::text;

fn run(body: &str) -> String {
    let src = format!(
        "codeunit 50100 C {{ procedure F(): Text var Doc: XmlDocument; R: XmlElement; E: XmlElement; C: XmlElement; N: XmlNode; S: Text; W: Text; begin {body} end; }}"
    );
    text(al_testkit::run_with(&src, "C", "F", vec![]).map(|(v, _)| v))
}

#[test]
fn a_parsed_open_element_is_not_empty() {
    // corpus:"LT XmT Element"/IsEmpty_States IsEmpty_States.
    let r = run("XmlDocument.ReadFrom('<a></a>', Doc); Doc.GetRoot(E); exit(Format(E.IsEmpty()));");
    assert_eq!(r, "No");
}

#[test]
fn a_parsed_open_element_after_a_child_was_added_and_removed_is_empty() {
    let r = run(
        "XmlDocument.ReadFrom('<a></a>', Doc); Doc.GetRoot(E); C := XmlElement.Create('b'); E.Add(C); C.Remove();
         E.WriteTo(W); exit(Format(E.IsEmpty()) + ' ' + W);",
    );
    assert_eq!(r, "Yes <a />");
}

#[test]
fn a_copy_of_it_keeps_that_answer() {
    // Add of an element that has a parent adds a copy.
    let r = run("XmlDocument.ReadFrom('<r><a></a></r>', Doc); Doc.GetRoot(R); R.SelectSingleNode('a', N); E := N.AsXmlElement();
         C := XmlElement.Create('b'); E.Add(C); C.Remove(); R.Add(E); R.GetChildElements().Get(2, N);
         exit(Format(N.AsXmlElement().IsEmpty()) + ' ' + Format(R.GetChildElements().Count()));");
    assert_eq!(r, "Yes 2");
}

#[test]
fn a_nested_one_one_with_an_attribute_and_a_namespaced_one_answer_no_too() {
    // Measured on BC 27.5, 28.5 and 29.0 (corpus-pr2393:"LT PnA Xml Empty Text" `read3`..`read5`; flagged xml-empty-string-content).
    let r = run("XmlDocument.ReadFrom('<r><a></a></r>', Doc); Doc.GetRoot(R); R.SelectSingleNode('a', N); S := Format(N.AsXmlElement().IsEmpty());
         XmlDocument.ReadFrom('<a x=\"1\"></a>', Doc); Doc.GetRoot(E); S += ' ' + Format(E.IsEmpty());
         XmlDocument.ReadFrom('<p:a xmlns:p=\"u\"></p:a>', Doc); Doc.GetRoot(E); S += ' ' + Format(E.IsEmpty()); exit(S);");
    assert_eq!(r, "No No No");
}
