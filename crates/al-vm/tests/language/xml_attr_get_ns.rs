//! XmlAttributeCollection.Get by a plain name when an attribute of that name is in a namespace: it is not found, pinned for
//! SetAttribute with the result used (corpus:"LT XmT Attributes"/SetGet_Attribute_Namespace `get_no_ns`) and assumed otherwise
//! (`xml-attribute-get-by-name`). A name that is no XML name refuses.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;

const SRC: &str = r#"
codeunit 69978 C
{
    procedure Answer(): Text
    var
        E: XmlElement;
        A: XmlAttribute;
    begin
        E := XmlElement.Create('e');
        E.SetAttribute('a', 'urn:x', '1');
        exit(Format(E.Attributes().Get('a', A)));
    end;

    procedure Plain(): Text
    var
        E: XmlElement;
        A: XmlAttribute;
    begin
        E := XmlElement.Create('e');
        E.SetAttribute('a', '2');
        E.Attributes().Get('a', A);
        exit(A.Value());
    end;

    procedure DefaultDecl(): Text
    var
        Doc: XmlDocument;
        E: XmlElement;
        A: XmlAttribute;
    begin
        XmlDocument.ReadFrom('<e xmlns="urn:d" a="1"/>', Doc);
        Doc.GetRoot(E);
        if E.Attributes().Get('xmlns', A) then
            exit(A.Value());
        exit('not found');
    end;

    procedure CreatedThenAdded(): Text
    var
        E: XmlElement;
        A: XmlAttribute;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('a', 'urn:x', '1'));
        exit(Format(E.Attributes().Get('a', A)));
    end;

    procedure CreatedThenAddedStatement(): Text
    var
        E: XmlElement;
        A: XmlAttribute;
    begin
        E := XmlElement.Create('e');
        E.Add(XmlAttribute.Create('a', 'urn:x', '1'));
        E.Attributes().Get('a', A);
        exit(A.Value());
    end;

    procedure Statement()
    var
        E: XmlElement;
        A: XmlAttribute;
    begin
        E := XmlElement.Create('e');
        E.SetAttribute('a', 'urn:x', '1');
        E.Attributes().Get('a', A);
    end;
}
"#;

#[test]
fn a_namespaced_attribute_is_not_found_by_its_plain_name() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "Answer")), "No");
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "Plain")), "2");
}

/// A default namespace declaration has no prefix and is found by `xmlns` (corpus:"LT XmT Attributes"/Attribute_Xmlns_Handling `get_xmlns`: Yes).
#[test]
fn a_default_namespace_declaration_is_found_by_xmlns() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "DefaultDecl")), "urn:d");
}

const MISS: &str = "The XML node with the name 'a' could not be found.";

/// The open probe "XML Attribute Get By Name", its tests of SetAttribute and Create: a miss as a statement raises.
#[test]
fn the_statement_raises_and_a_created_attribute_is_not_found() {
    for (case, answer) in [
        ("Statement", None),
        ("CreatedThenAdded", Some("No")),
        ("CreatedThenAddedStatement", None),
    ] {
        take_hits();
        let r = al_testkit::run_in(SRC, "C", case);
        match answer {
            Some(text) => assert_eq!(al_testkit::text(r), text, "{case}"),
            None => assert!(
                matches!(&r, Err(Signal::Error(e)) if e.message == MISS),
                "{case}: {r:?}"
            ),
        }
        assert_eq!(take_hits(), vec![Assumption::XmlAttributeGetByName], "{case}");
    }
}

/// Answers the corpus pins stay clean.
#[test]
fn a_pinned_answer_is_clean() {
    for case in ["Answer", "Plain", "DefaultDecl"] {
        take_hits();
        al_testkit::run_in(SRC, "C", case).unwrap();
        assert!(take_hits().is_empty(), "{case}");
    }
}

/// BC stops the test at a name that is no XML name, so there is no answer to give. A prefixed name was found before.
#[test]
fn a_name_that_is_no_xml_name_refuses() {
    for name in [
        "p:a", "a:", ":a", "", " ", "a b", "1a", "a²", "{}a", "{urn:p}", "{urn:p", "@a",
    ] {
        let src = format!(
            "codeunit 69979 D {{ procedure F(): Text var Doc: XmlDocument; E: XmlElement; A: XmlAttribute; begin \
             XmlDocument.ReadFrom('<e xmlns:p=\"urn:p\" p:a=\"1\"/>', Doc); Doc.GetRoot(E); \
             exit(Format(E.Attributes().Get('{name}', A))); end; }}"
        );
        let r = al_testkit::run_in(&src, "D", "F");
        assert!(
            matches!(&r, Err(Signal::Unsupported(m)) if m.contains("no XML name")),
            "{name}: {r:?}"
        );
    }
}

/// The runner reads no name with a combining mark, so a Get by one can only miss, as on BC (the open probe, `CombiningMark_Found`).
#[test]
fn a_name_with_a_combining_mark_misses() {
    let src = "codeunit 69980 D { procedure F(): Text var E: XmlElement; A: XmlAttribute; begin \
               E := XmlElement.Create('e'); E.SetAttribute('e', '1'); exit(Format(E.Attributes().Get('e\u{301}', A))); end; }";
    assert_eq!(al_testkit::text(al_testkit::run_in(src, "D", "F")), "No");
}
