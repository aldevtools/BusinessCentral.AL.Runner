//! `Contains`, `IndexOf`, `LastIndexOf` and `Remove` on a List of XML values (al-runner issues 8165, 8173). The corpus cases of
//! "COL List Search Xml" test the served answers. Here: every answer runs through the assumption `list-search-xml`, and the
//! shapes that refuse. Lists of other types keep their answers.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::{run_in, text};

const MEMBERS: [&str; 4] = ["Contains", "IndexOf", "LastIndexOf", "Remove"];

/// Runs `body` with `L: List of [ty]` and the variables `vars`; it exits with a Text.
fn search(ty: &str, vars: &str, body: &str) -> Result<Value, Signal> {
    let src = format!(
        "codeunit 50332 T {{ procedure F(): Text var L: List of [{ty}]; Ok: Boolean; {vars} begin {body} end; }}"
    );
    run_in(&src, "T", "F")
}

/// Every member refuses to search `needle`, and names itself and `why`.
fn refuses(ty: &str, vars: &str, setup: &str, needle: &str, why: &str) {
    for member in MEMBERS {
        match search(ty, vars, &format!("{setup} exit(Format(L.{member}({needle})));")) {
            Err(Signal::Unsupported(text)) => {
                let text = text.to_string();
                assert!(
                    text.contains(&format!("List.{member} on a list of XML handles")) && text.contains(why),
                    "{ty} {setup}: {text}"
                );
            }
            other => panic!("{ty} {setup} {member}: {other:?}"),
        }
    }
}

const NOT_MEASURED: &str = "not measured";
const ONE_ARRAY: &str = "elements of one array";

#[test]
fn every_answer_is_flagged() {
    let root = "D := XmlDocument.Create(); V := XmlElement.Create('a'); D.Add(V);";
    for (ty, vars, body, answer) in [
        // corpus:"COL List Search Xml"/XmlNodeList_Search_SameVariable
        (
            "XmlNode",
            "V: XmlNode;",
            "V := XmlElement.Create('a').AsXmlNode(); L.Add(V); exit(Format(L.IndexOf(V)));".to_string(),
            "1",
        ),
        // corpus:"COL List Search Xml"/XmlElementList_Search_SameVariable: the root of a document.
        (
            "XmlElement",
            "D: XmlDocument; V: XmlElement;",
            format!("{root} L.Add(V); exit(Format(L.Remove(V)));"),
            "Yes",
        ),
        // The same after an edit, and as a statement. The runner cannot tell the edited root from the pinned one.
        (
            "XmlElement",
            "D: XmlDocument; V: XmlElement;",
            format!("{root} L.Add(V); V.SetAttribute('k', '1'); exit(Format(L.IndexOf(V)));"),
            "1",
        ),
        (
            "XmlElement",
            "D: XmlDocument; V: XmlElement;",
            format!("{root} L.Add(V); L.Remove(V); exit(Format(L.Count()));"),
            "0",
        ),
        // An element that never had a parent, and one below the root.
        (
            "XmlElement",
            "V: XmlElement;",
            "V := XmlElement.Create('a'); L.Add(V); exit(Format(L.IndexOf(V)));".to_string(),
            "1",
        ),
        (
            "XmlElement",
            "D: XmlDocument; V: XmlElement; C: XmlElement;",
            format!("{root} C := XmlElement.Create('c'); V.Add(C); L.Add(C); exit(Format(L.IndexOf(C)));"),
            "1",
        ),
        // A document filled in a variable nobody assigned.
        (
            "XmlDocument",
            "D: XmlDocument;",
            "D.Add(XmlElement.Create('a')); L.Add(D); exit(Format(L.IndexOf(D)));".to_string(),
            "1",
        ),
        // A copy of an unassigned variable cannot be told from the variable the corpus pins.
        (
            "XmlNode",
            "V: XmlNode; S: XmlNode;",
            "S := V; L.Add(V); exit(Format(L.IndexOf(S)));".to_string(),
            "1",
        ),
        // An empty list: never filled and emptied are the same here.
        (
            "XmlNode",
            "V: XmlNode;",
            "V := XmlElement.Create('a').AsXmlNode(); exit(Format(L.IndexOf(V)));".to_string(),
            "0",
        ),
    ] {
        take_hits();
        assert_eq!(text(search(ty, vars, &body)), answer, "{ty}: {body}");
        assert_eq!(take_hits(), vec![Assumption::ListSearchXml], "{ty}: {body}");
    }
}

#[test]
fn two_variables_without_an_assigned_value_refuse() {
    for ty in [
        "XmlNode",
        "XmlElement",
        "XmlDocument",
        "XmlAttribute",
        "XmlText",
        "XmlCData",
        "XmlComment",
        "XmlProcessingInstruction",
        "XmlDeclaration",
        "XmlDocumentType",
    ] {
        refuses(ty, &format!("U: {ty}; U2: {ty};"), "L.Add(U);", "U2", ONE_ARRAY);
        if ty != "XmlDocument" {
            refuses(ty, &format!("B: array[2] of {ty};"), "L.Add(B[1]);", "B[2]", ONE_ARRAY);
        }
    }
}

/// The elements of an array of XmlDocument are one object, so a search finds the other one
/// (corpus-pr2744:"COL List Search Xml States"/XmlDocumentList_Search_FilledArrayElement).
/// There is no case in which each element gets a root: the second `Add` goes to the same document and fails
/// (corpus-pr2811:"COL ASO XD Tests"/XmlDocument_Add_SecondRootThroughOtherElement).
#[test]
fn the_other_element_of_an_array_of_documents_is_found() {
    let docs = "B: array[2] of XmlDocument;";
    let fill = "B[1].Add(XmlElement.Create('a'));";
    for (setup, needle) in [
        ("L.Add(B[1]);", "B[2]"),
        (&format!("{fill} L.Add(B[1]);"), "B[2]"),
        (&format!("{fill} L.Add(B[2]);"), "B[1]"),
    ] {
        take_hits();
        let found = search(
            "XmlDocument",
            docs,
            &format!("{setup} exit(Format(L.IndexOf({needle})));"),
        );
        assert_eq!(text(found), "1", "{setup}");
        let hits = take_hits();
        for id in [Assumption::ListSearchXml, Assumption::ArrayElementsShareOneObject] {
            assert!(hits.contains(&id), "{setup}: {hits:?}");
        }
    }
}

#[test]
fn the_node_of_an_unassigned_element_refuses_against_another_value() {
    let vars = "E: XmlElement; N: XmlNode; U: XmlNode; A: XmlNode;";
    let node = "N := E.AsXmlNode(); A := XmlElement.Create('a').AsXmlNode();";
    refuses("XmlNode", vars, node, "N", NOT_MEASURED);
    for other in ["U", "A", "E.AsXmlNode()"] {
        refuses("XmlNode", vars, &format!("{node} L.Add(N);"), other, NOT_MEASURED);
    }
    refuses("XmlNode", vars, &format!("{node} L.Add(A);"), "N", NOT_MEASURED);
}

#[test]
fn a_list_of_xml_views_and_managers_refuses() {
    for ty in [
        "XmlNodeList",
        "XmlAttributeCollection",
        "XmlNamespaceManager",
        "XmlNameTable",
    ] {
        refuses(ty, &format!("V: {ty};"), "L.Add(V);", "V", NOT_MEASURED);
        refuses(ty, &format!("V: {ty};"), "", "V", NOT_MEASURED);
    }
}

/// The open probe's tests XmlDeclarationList_Search_ReadBack and _SecondDocument: BC finds the declaration through both
/// documents, the runner's second document holds a copy, so two declarations of documents refuse.
#[test]
fn a_declaration_is_found_through_its_document_and_refuses_against_that_of_another() {
    let vars = "D: XmlDocument; D2: XmlDocument; V: XmlDeclaration; W: XmlDeclaration; S: XmlDeclaration;";
    let set = "D := XmlDocument.Create(); D2 := XmlDocument.Create(); V := XmlDeclaration.Create('1.0', 'utf-8', 'yes'); \
               W := XmlDeclaration.Create('1.0', 'utf-8', 'yes'); D.SetDeclaration(V); L.Add(V);";
    for (needle, answer) in [("S", "1"), ("W", "0")] {
        take_hits();
        let body = format!("{set} D.GetDeclaration(S); exit(Format(L.IndexOf({needle})));");
        assert_eq!(text(search("XmlDeclaration", vars, &body)), answer, "{needle}");
        assert_eq!(take_hits(), vec![Assumption::ListSearchXml], "{needle}");
    }
    let second = format!("{set} D2.SetDeclaration(V); D2.GetDeclaration(S);");
    refuses("XmlDeclaration", vars, &second, "S", "XML declarations of documents");
    let nodes = "D := XmlDocument.Create(); D2 := XmlDocument.Create(); V := XmlDeclaration.Create('1.0', 'utf-8', 'yes'); \
                 D.SetDeclaration(V); D2.SetDeclaration(V); D2.GetDeclaration(S); L.Add(V.AsXmlNode());";
    refuses("XmlNode", vars, nodes, "S.AsXmlNode()", "XML declarations of documents");
}

/// The refusal comes only when the search reaches the pair, and Remove has changed nothing then.
#[test]
fn a_pair_that_refuses_counts_only_before_the_hit() {
    let vars = "V: XmlDocument; W: XmlDocument;";
    let setup = "V.Add(XmlElement.Create('a')); W.Add(XmlElement.Create('a'));";
    let found = format!("{setup} L.Add(V); L.Add(W); exit(Format(L.IndexOf(V)));");
    assert_eq!(text(search("XmlDocument", vars, &found)), "1");
    let from_the_end = format!("{setup} L.Add(V); L.Add(W); exit(Format(L.LastIndexOf(V)));");
    assert!(matches!(
        search("XmlDocument", vars, &from_the_end),
        Err(Signal::Unsupported(_))
    ));
}

#[test]
fn a_search_of_a_list_of_other_values_keeps_its_answer() {
    let texts = "L.Add('a'); L.Add('b'); L.Add('a'); exit(Format(L.Contains('a')) + '|' + Format(L.IndexOf('b')) + '|' + \
                 Format(L.LastIndexOf('a')) + '|' + Format(L.Remove('a')) + '|' + Format(L.Contains('c')) + '|' + Format(L.Count()));";
    assert_eq!(text(search("Text", "", texts)), "Yes|2|3|Yes|No|2");
    let integers = "L.Add(1); L.Add(2); exit(Format(L.Contains(2)) + '|' + Format(L.IndexOf(2)) + '|' + \
                    Format(L.LastIndexOf(3)) + '|' + Format(L.Remove(1)) + '|' + Format(L.Count()));";
    assert_eq!(text(search("Integer", "", integers)), "Yes|2|0|Yes|1");
}
