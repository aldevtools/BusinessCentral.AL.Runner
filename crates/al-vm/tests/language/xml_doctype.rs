//! `XmlDocumentType` (corpus xml/xml/*; the corpus cases are the full oracle).

use al_testkit::text;

fn run(body: &str) -> String {
    let src = format!(
        "codeunit 50100 C {{ procedure F(): Text var Dt: XmlDocumentType; Doc: XmlDocument; S: Text; T: Text; begin {body} end; }}"
    );
    text(al_testkit::run_with(&src, "C", "F", vec![]).map(|(v, _)| v))
}

#[test]
fn a_document_type_is_made_read_written_and_added_to_a_document() {
    // corpus:"LT P83 DocType Create"/Create_FourArguments, corpus:"LT P83 DocType In Doc"/DocumentCreate_WithDocType.
    assert_eq!(
        run("Dt := XmlDocumentType.Create('a', 'p', 's.dtd', '<!ELEMENT a EMPTY>'); Dt.GetName(S); Dt.GetSystemId(T); S += '|' + T;
             Doc := XmlDocument.Create(Dt); Doc.Add(XmlElement.Create('a')); Doc.WriteTo(T);
             exit(S + '|' + T + '|' + Format(Doc.GetChildNodes().Count()));"),
        "a|s.dtd|<?xml version=\"1.0\" encoding=\"utf-16\"?>\r\n<!DOCTYPE a PUBLIC \"p\" \"s.dtd\"[<!ELEMENT a EMPTY>]>\r\n<a />|2"
    );
}

#[test]
fn a_bad_name_raises_the_xml_exception_and_a_second_type_or_one_after_the_root_is_refused() {
    // corpus:"LT P83 DocType Errors"/Create_InvalidNames; corpus:"LT P83 DocType In Doc"/DocumentAdd_DocType, DocumentAdd_DocTypeAfterRoot.
    assert_eq!(
        run("asserterror Dt := XmlDocumentType.Create('a b', '', '', ''); S := GetLastErrorText(); Doc := XmlDocument.Create(); Doc.Add(XmlDocumentType.Create('a', '', '', ''));
             asserterror Doc.Add(XmlDocumentType.Create('b', '', '', '')); T := GetLastErrorText(); exit(S + '|' + T);"),
        "The following exception was encountered when processing XML data: 'The ' ' character, hexadecimal value 0x20, cannot be included in a name.' at line 0 and position 2.|The requested operation cannot be performed in this context."
    );
}

#[test]
fn a_getter_of_an_absent_property_raises_as_a_statement() {
    // corpus:"LT P83 DocType Create"/Create_NameOnly (af103), corpus:"LT P83 DocType Errors"/Uninitialised_Getters.
    // GetName of a name-only type answers, and the GetPublicId statement raises: corpus PR 3237, "XDTP Parts",
    // Create1_NothingPresent, WithStatementCallsGetName, AbsentGetterAsStatementRaises.
    assert_eq!(
        run(
            "Dt := XmlDocumentType.Create('html'); Dt.GetName(T); asserterror Dt.GetPublicId(S); S := GetLastErrorText(); Clear(Dt); asserterror Dt.GetName(T); exit(S + '|' + GetLastErrorText());"
        ),
        "Exception of type 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLMemberNotInitializedException' was thrown.|Microsoft.Dynamics.Nav.Runtime.NavXmlDocumentType variable not initialized."
    );
}

/// Name, then public identifier, system identifier and subset as `value` or `-` (the getter answered false and left the
/// variable), then the markup (assumption `xml-document-type-optional-parts`).
fn members(make: &str) -> String {
    run(&format!(
        "{make}; Dt.GetName(S); T := 'K'; if Dt.GetPublicId(T) then S += '|' + T else S += '|-' + T;
         T := 'K'; if Dt.GetSystemId(T) then S += '|' + T else S += '|-' + T;
         T := 'K'; if Dt.GetInternalSubset(T) then S += '|' + T else S += '|-' + T;
         Dt.WriteTo(T); exit(S + '|' + T);"
    ))
}

#[test]
fn each_identifier_and_the_subset_are_absent_or_present() {
    for (make, want) in [
        ("Dt := XmlDocumentType.Create('r')", "r|-K|-K|-K|<!DOCTYPE r >"),
        (
            "Dt := XmlDocumentType.Create('r', 'p')",
            "r|p|-K|-K|<!DOCTYPE r PUBLIC \"p\" \"\">",
        ),
        (
            "Dt := XmlDocumentType.Create('r', 'p', 's')",
            "r|p|s|-K|<!DOCTYPE r PUBLIC \"p\" \"s\">",
        ),
        (
            "Dt := XmlDocumentType.Create('r', '')",
            "r||-K|-K|<!DOCTYPE r PUBLIC \"\" \"\">",
        ),
        (
            "Dt := XmlDocumentType.Create('r', '', '')",
            "r|||-K|<!DOCTYPE r PUBLIC \"\" \"\">",
        ),
        (
            "Dt := XmlDocumentType.Create('r'); Dt.SetName('n')",
            "n|-K|-K|-K|<!DOCTYPE n >",
        ),
        (
            "Dt := XmlDocumentType.Create('r'); Dt.SetPublicId('p')",
            "r|p|-K|-K|<!DOCTYPE r PUBLIC \"p\" \"\">",
        ),
        (
            "Dt := XmlDocumentType.Create('r'); Dt.SetPublicId('')",
            "r||-K|-K|<!DOCTYPE r PUBLIC \"\" \"\">",
        ),
        (
            "Dt := XmlDocumentType.Create('r'); Dt.SetSystemId('s')",
            "r|-K|s|-K|<!DOCTYPE r SYSTEM \"s\">",
        ),
        (
            "Dt := XmlDocumentType.Create('r'); Dt.SetInternalSubset('i')",
            "r|-K|-K|i|<!DOCTYPE r [i]>",
        ),
        (
            "Dt := XmlDocumentType.Create('r'); Dt.SetInternalSubset('')",
            "r|-K|-K||<!DOCTYPE r []>",
        ),
        (
            "Dt := XmlDocumentType.Create('r', 'p'); Dt.SetSystemId('s')",
            "r|p|s|-K|<!DOCTYPE r PUBLIC \"p\" \"s\">",
        ),
        (
            "Dt := XmlDocumentType.Create('r', 'p', 's'); Dt.SetInternalSubset('i')",
            "r|p|s|i|<!DOCTYPE r PUBLIC \"p\" \"s\"[i]>",
        ),
    ] {
        assert_eq!(members(make), want, "{make}");
    }
}

#[test]
fn a_write_after_a_setter_emptied_the_system_identifier_of_three_arguments_is_flagged() {
    // Assumption `xml-document-type-optional-parts` (corpus PR 3237): `SetSystemId('')` is flagged on a write and on Format,
    // `Create` with an empty system identifier is not.
    let hit = |body: &str| {
        al_builtins::assumptions::clear_hits();
        run(&format!("{body} exit(T);"));
        al_builtins::assumptions::hit_bits()
            .has(al_builtins::assumptions::Assumption::XmlDocumentTypeOptionalParts)
    };
    let emptied = "Dt := XmlDocumentType.Create('r', 'p', 's'); Dt.SetSystemId('');";
    assert!(hit(&format!("{emptied} Dt.WriteTo(T);")));
    assert!(hit(&format!("{emptied} T := Format(Dt);")));
    assert!(!hit("Dt := XmlDocumentType.Create('r', 'p', ''); Dt.WriteTo(T);"));
    assert!(!hit(&format!("{emptied} Dt.SetSystemId('s'); Dt.WriteTo(T);")));
}

#[test]
fn a_detached_text_cdata_comment_or_pi_raises_invalid_operation_for_sibling_operations_and_remove() {
    // xml/lt-xml-cdata-comment-pi-text/P90*Edit.al:AfterSelf_Detached_*, BeforeSelf_Detached_*, ReplaceWith_Detached_*,
    // Remove_Detached_Twice.
    let msg = "The requested operation cannot be performed in this context.";
    let r = run(
        "asserterror XmlCData.Create('x').AddAfterSelf(XmlComment.Create('c')); S := GetLastErrorText();
         asserterror XmlComment.Create('x').AddBeforeSelf(XmlComment.Create('c')); S += '|' + GetLastErrorText();
         asserterror XmlText.Create('x').ReplaceWith(XmlComment.Create('c')); S += '|' + GetLastErrorText();
         asserterror XmlCData.Create('x').Remove(); S += '|' + GetLastErrorText(); exit(S);",
    );
    assert_eq!(r, format!("{msg}|{msg}|{msg}|{msg}"));
}

#[test]
fn select_single_node_without_a_match_raises_in_the_statement_form_and_a_declaration_added_to_an_element_is_text() {
    // corpus:"LT P90 Text Read"/SelectSingle_Absolute_2 `x2` (InvalidXPathSelection);
    // corpus:"LT P90 CData Edit"/AfterSelf_Attached_InvalidKinds `k7`.
    let src = "codeunit 50100 C { procedure F(): Text var Doc: XmlDocument; E: XmlElement; N: XmlNode; S: Text; T: Text; begin
        Doc := XmlDocument.Create(); E := XmlElement.Create('r'); Doc.Add(E);
        asserterror Doc.SelectSingleNode('/r/comment()', N); S := GetLastErrorText() + '|' + GetLastErrorCode();
        E.Add(XmlDeclaration.Create('1.0', 'utf-8', 'yes')); E.WriteTo(T); exit(S + '|' + T); end; }";
    assert_eq!(
        al_testkit::text(al_testkit::run_with(src, "C", "F", vec![]).map(|(v, _)| v)),
        "The XPath query '/r/comment()' does not match any nodes.|InvalidXPathSelection|<r>&lt;?xml version=\"1.0\" encoding=\"utf-8\" standalone=\"yes\"?&gt;</r>"
    );
}

#[test]
fn xml_sibling_and_content_rules_of_the_p90_families() {
    // corpus:"LT P90 CData Edit"/AfterSelf_Attached_InvalidKinds `k6` (an attribute as a sibling: Argument), AfterSelf_Attached_ExistingNodes
    // `k12` (a copy of the parent inside mixed content is written inline); corpus:"LT PnA Xml NodeAdds" `declaration-into-document` (Argument).
    let src = "codeunit 50100 C { procedure F(): Text var Doc: XmlDocument; R: XmlElement; X: XmlCData; S: Text; T: Text; begin
        Doc := XmlDocument.Create(); R := XmlElement.Create('r'); Doc.Add(R); R.Add(XmlElement.Create('a')); X := XmlCData.Create('x'); R.Add(X);
        asserterror X.AddAfterSelf(XmlAttribute.Create('a', '1')); S := GetLastErrorCode();
        asserterror Doc.Add(XmlDeclaration.Create('1.0', 'utf-8', 'yes')); S += '|' + GetLastErrorCode();
        X.AddAfterSelf(R.AsXmlNode()); Doc.WriteTo(T); exit(S + '|' + T); end; }";
    assert_eq!(
        al_testkit::text(al_testkit::run_with(src, "C", "F", vec![]).map(|(v, _)| v)),
        "Argument|Argument|<?xml version=\"1.0\" encoding=\"utf-16\"?>\r\n<r>\r\n  <a /><![CDATA[x]]><r><a /><![CDATA[x]]></r></r>"
    );
}
