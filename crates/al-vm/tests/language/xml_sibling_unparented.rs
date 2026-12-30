//! Sibling operations (`AddAfterSelf`, `AddBeforeSelf`, `ReplaceWith`) on an element, attribute or document without a
//! parent (corpus:"LT XmT Element", corpus:"LT P97 Attr Edit", corpus:"LT P97 Doc Edit", corpus:"LT P97 Doc Misc").

use al_testkit::text;

fn run(body: &str) -> String {
    let src = format!(
        "codeunit 50100 C {{ procedure F(): Text var E: XmlElement; A: XmlAttribute; Doc: XmlDocument; N: XmlNode; I: Integer; S: Text; begin {body} end; }}"
    );
    text(al_testkit::run_with(&src, "C", "F", vec![]).map(|(v, _)| v))
}

const MSG: &str = "The requested operation cannot be performed in this context.";

#[test]
fn a_lone_element_raises_invalid_operation_for_an_element_argument() {
    // corpus:"LT XmT Element"/AddAfterSelf_Root_Error `lone_after`, `lone_before`; ReplaceWith_Root_Unparented `lone`.
    let r = run("E := XmlElement.Create('lone');
         asserterror E.AddAfterSelf(XmlElement.Create('b')); S := GetLastErrorText() + '/' + GetLastErrorCode();
         asserterror E.AddBeforeSelf(XmlElement.Create('b')); S += '|' + GetLastErrorText();
         asserterror E.ReplaceWith(XmlElement.Create('b')); S += '|' + GetLastErrorText(); exit(S);");
    assert_eq!(r, format!("{MSG}/InvalidOperation|{MSG}|{MSG}"));
}

#[test]
fn a_detached_attribute_raises_invalid_operation_for_any_argument() {
    // corpus:"LT P97 Attr Edit"/AddAfterSelf_Detached_Kinds `k14` (an unassigned XmlNode), *_Detached_Typed `t10` (an Integer).
    let r = run("A := XmlAttribute.Create('x', '2');
         asserterror A.AddAfterSelf(N); S := GetLastErrorText() + '/' + GetLastErrorCode();
         I := 42; asserterror A.AddBeforeSelf(I); S += '|' + GetLastErrorText();
         asserterror A.ReplaceWith('plain text'); S += '|' + GetLastErrorText(); exit(S);");
    assert_eq!(r, format!("{MSG}/InvalidOperation|{MSG}|{MSG}"));
}

#[test]
fn a_document_raises_invalid_operation_but_an_unassigned_node_argument_first() {
    // corpus:"LT P97 Doc Edit"/AddAfterSelf_RootOnly_Kinds `k1`, `k14`; AddBeforeSelf_RootOnly_Typed `t10`.
    let r = run("Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('r'));
         asserterror Doc.AddAfterSelf(XmlElement.Create('e')); S := GetLastErrorText() + '/' + GetLastErrorCode();
         I := 42; asserterror Doc.AddBeforeSelf(I); S += '|' + GetLastErrorText();
         asserterror Doc.ReplaceWith(N); S += '|' + GetLastErrorText() + '/' + GetLastErrorCode(); exit(S);");
    assert_eq!(
        r,
        format!(
            "{MSG}/InvalidOperation|{MSG}|Microsoft.Dynamics.Nav.Runtime.NavXmlNode variable not initialized./NotInitialized"
        )
    );
}

#[test]
fn a_root_whose_document_variable_is_gone_keeps_its_document() {
    // corpus:"LT XmT Element"/AddAfterSelf_Root_Error AddAfterSelf_Root_Error: BC keeps the document of a root alive after the local document
    // variable is gone, so the root is a document's root, not a lone element, and its AddAfterSelf of a comment is the
    // document's.
    let src = "codeunit 50100 C {
        local procedure Load(var Root: XmlElement) var Doc: XmlDocument; begin XmlDocument.ReadFrom('<a/>', Doc); Doc.GetRoot(Root); end;
        procedure F(): Text var E: XmlElement; D: XmlDocument; S: Text; begin Load(E); E.AddAfterSelf(XmlComment.Create('c')); E.GetDocument(D); D.WriteTo(S); exit(S); end; }";
    let r = al_testkit::run_with(src, "C", "F", vec![]).map(|(v, _)| al_testkit::text(Ok(v)));
    assert_eq!(
        r.ok().as_deref(),
        Some("<?xml version=\"1.0\" encoding=\"utf-16\"?>\r\n<a />\r\n<!--c-->")
    );
}

#[test]
fn an_integer_argument_of_a_sibling_operation_becomes_its_text() {
    // corpus:"LT P104 Tree1 CData"/P104_AddAfterSelf_Contents#'c8' `c8` (AddAfterSelf(42)), corpus:"LT P104 Tree1 CData"/P104_AddBeforeSelf_Contents#'c8' (AddBeforeSelf(42)),
    // corpus:"LT P104 Tree2 Text"/P104_ReplaceWith_Contents (ReplaceWith(42)).
    let r = run(
        "Doc := XmlDocument.Create(); E := XmlElement.Create('r'); E.Add(XmlComment.Create('a')); Doc.Add(E);
         E.GetChildNodes().Get(1, N); N.AddAfterSelf(42); N.AddBeforeSelf(7); N.ReplaceWith(5); E.WriteTo(S); exit(S);",
    );
    assert_eq!(r, "<r>7542</r>");
}

#[test]
fn an_integer_of_four_digits_and_one_next_to_an_element_become_their_text() {
    // BC 28.5 standalone app (al-runner pull request 11781): AddAfterSelf(1000) on a comment writes `1000`, with no digit
    // grouping; AddAfterSelf(42) on an element child writes `42` behind it. Both under `xml-content-of-values`.
    for (child, value, expected) in [
        ("XmlComment.Create('a')", "1000", "<r>\r\n  <!--a-->1000</r>"),
        ("XmlElement.Create('a')", "42", "<r>\r\n  <a />42</r>"),
    ] {
        let r = run(&format!(
            "E := XmlElement.Create('r'); E.Add({child}); E.GetChildNodes().Get(1, N); N.AddAfterSelf({value}); E.WriteTo(S); exit(S);"
        ));
        assert_eq!(r, expected);
    }
}

/// The number of child nodes of `<r>` after `call` on the XmlText `x` in it, and whether `xml-content-of-values` ran.
fn nodes_behind_text(call: &str) -> (String, bool) {
    al_builtins::assumptions::clear_hits();
    let r = run(&format!(
        "E := XmlElement.Create('r'); E.Add(XmlText.Create('x')); E.GetChildNodes().Get(1, N); N.{call}; exit(Format(E.GetChildNodes().Count()));"
    ));
    let flagged = al_builtins::assumptions::take_hits()
        .iter()
        .any(|a| a.info().id == "xml-content-of-values");
    (r, flagged)
}

#[test]
fn a_sibling_call_without_a_value_keeps_its_strings_as_nodes() {
    // corpus:"LT P104 Tree1 CData"/P104_AddAfterSelf_Contents and P104_AddAfterSelf_OtherValues pass through these calls
    // without an assumption (al-runner issue 11782 is the join BC makes).
    for call in ["AddAfterSelf('plain text')", "AddAfterSelf(42)"] {
        assert_eq!(nodes_behind_text(call), ("2".to_string(), false), "{call}");
    }
}

#[test]
fn a_sibling_call_with_a_value_joins_its_strings() {
    // corpus PR 2762, `TextReceiver_IntegerAndTextSiblings_NodeCount`.
    assert_eq!(
        nodes_behind_text("AddAfterSelf('s', 20260305D)"),
        ("1".to_string(), true)
    );
}

#[test]
fn an_unassigned_node_argument_of_a_text_like_node_raises_not_initialized() {
    // corpus:"LT P90 CData Edit"/AfterSelf_UninitialisedArgument AfterSelf_UninitialisedArgument (attached `j0`, detached `j1`).
    let src =
        "codeunit 50100 C { procedure F(): Text var E: XmlElement; C: XmlCData; N: XmlNode; S: Text; T: Text; begin
        asserterror XmlCData.Create('x').AddAfterSelf(N); S := GetLastErrorText() + '/' + GetLastErrorCode();
        C := XmlCData.Create('x'); E := XmlElement.Create('r'); E.Add(C);
        asserterror C.ReplaceWith(N); S += '|' + GetLastErrorCode(); E.WriteTo(T); exit(S + '|' + T); end; }";
    let r = text(al_testkit::run_with(src, "C", "F", vec![]).map(|(v, _)| v));
    assert_eq!(
        r,
        "Microsoft.Dynamics.Nav.Runtime.NavXmlNode variable not initialized./NotInitialized|NotInitialized|<r><![CDATA[x]]></r>"
    );
}

fn run_cdata(body: &str) -> String {
    let src = format!(
        "codeunit 50100 C {{ procedure F(): Text var R: XmlElement; X: XmlCData; P: XmlElement; S: Text; T: Text; begin
         R := XmlElement.Create('r'); R.Add(XmlElement.Create('a')); X := XmlCData.Create('x'); R.Add(X); R.Add(XmlElement.Create('b'));
         {body} end; }}"
    );
    text(al_testkit::run_with(&src, "C", "F", vec![]).map(|(v, _)| v))
}

#[test]
fn an_attribute_among_sibling_content_stops_after_the_nodes_before_it() {
    // corpus:"LT P90 CData Edit"/AfterSelf_ThreeNodes_OneInvalid AfterSelf_ThreeNodes_OneInvalid `t1_6_3`.
    let r = run_cdata(
        "asserterror X.AddAfterSelf(XmlElement.Create('e1'), XmlAttribute.Create('a6', '1'), XmlComment.Create('c3'));
         S := GetLastErrorCode(); R.WriteTo(T); exit(S + '|' + T);",
    );
    assert_eq!(r, "Argument|<r>\r\n  <a /><![CDATA[x]]><e1 /><b /></r>");
}

#[test]
fn replace_with_removes_a_text_like_node_first() {
    // P90CDataEdit.al:681 ReplaceWith_Attached_InvalidKinds `k6`; ReplaceWith_Attached_ExistingNodes `k11`;
    // corpus:"LT P104 Tree2 Comment"/P104_ReplaceWith_Contents#'c15' `c15` (an empty text adds nothing).
    let r = run_cdata(
        "asserterror X.ReplaceWith(XmlAttribute.Create('a6', '1')); S := GetLastErrorCode() + '|' + Format(X.GetParent(P));
         R.WriteTo(T); S += '|' + T; R.Add(X); X.ReplaceWith(X); S += '|' + Format(X.GetParent(P));
         X.ReplaceWith(''); R.WriteTo(T); exit(S + '|' + T);",
    );
    assert_eq!(
        r,
        "Argument|No|<r>\r\n  <a />\r\n  <b />\r\n</r>|Yes|<r>\r\n  <a />\r\n  <b />\r\n</r>"
    );
}

#[test]
fn a_sibling_operation_on_an_attribute_is_refused_with_its_text() {
    // xml/edit.rs `position_in_parent`: an attribute has an owner element but is no child of it; no corpus case
    // pins a sibling operation there. ADR-071 step 1 keeps this text while the site gets a key.
    let src = "codeunit 50100 C { procedure F(): Text var E: XmlElement; A: XmlAttribute; begin
        E := XmlElement.Create('r'); A := XmlAttribute.Create('x', '2'); E.Add(A);
        A.AddAfterSelf(XmlElement.Create('b')); exit('ok'); end; }";
    let r = al_testkit::run_with(src, "C", "F", vec![]).map(|(v, _)| v);
    match r {
        Err(al_builtins::native::Signal::Unsupported(why)) => {
            assert_eq!(why, "a sibling operation on an attribute or declaration")
        }
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_refused_xml_sibling_operation_carries_its_key() {
    // ADR-071 step 1: the proof site of the refusal key registry (al-builtins/src/refusals/).
    let src = "codeunit 50100 C { procedure F(): Text var E: XmlElement; A: XmlAttribute; begin
        E := XmlElement.Create('r'); A := XmlAttribute.Create('x', '2'); E.Add(A);
        A.AddBeforeSelf(XmlElement.Create('b')); exit('ok'); end; }";
    let r = al_testkit::run_with(src, "C", "F", vec![]).map(|(v, _)| v);
    match r {
        Err(al_builtins::native::Signal::Unsupported(why)) => {
            assert_eq!(why.key(), "xml.sibling.attribute-or-declaration");
            assert_eq!(why.area(), "xml");
        }
        other => panic!("{other:?}"),
    }
}
