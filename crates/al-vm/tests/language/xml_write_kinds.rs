//! `WriteTo` of attributes, document types made without a subset, and `WriteTo(XmlWriteOptions, Text)` (corpus
//! corpus:"LT P97 Attr WriteTo", xml/lt-xml-remaining-node-methods/P104Write*.al, corpus:"LT XmT Doc ReadWrite").

use al_testkit::text;

fn run(body: &str) -> String {
    let src = format!(
        "codeunit 50100 C {{ procedure F(): Text var A: XmlAttribute; Dt: XmlDocumentType; Doc: XmlDocument; Opt: XmlWriteOptions; C: XmlComment; S: Text; T: Text; begin {body} end; }}"
    );
    text(al_testkit::run_with(&src, "C", "F", vec![]).map(|(v, _)| v))
}

#[test]
fn an_attribute_on_its_own_is_written_name_equals_value() {
    // corpus:"LT P97 Attr WriteTo"/WriteTo_Text_Kinds WriteTo_Text_Kinds `t1`, `t3`, `t7`, `newline_tab`.
    let r = run("A := XmlAttribute.Create('a', 'plain'); A.WriteTo(S);
         A := XmlAttribute.Create('a', '<&>\"x'); A.WriteTo(T); S += '|' + T;
         A := XmlAttribute.CreateNamespaceDeclaration('n', 'urn:n'); A.WriteTo(T); exit(S + '|' + T);");
    assert_eq!(r, "a=\"plain\"|a=\"&lt;&amp;&gt;&quot;x\"|xmlns:n=\"urn:n\"");
}

#[test]
fn a_document_type_made_without_a_subset_is_written_without_brackets() {
    // corpus:"LT P104 Write DocType"/P104_Text_Detached#'v1_m1' `v1_m1`, corpus:"LT P104 Write DocType"/P104_Text_Detached#'v2_m1' `v2_m1`, corpus:"LT P104 Write DocType"/P104_Text_Detached#'v3_m1' `v3_m1`; corpus:"LT P104 DocType Create" `doc1`.
    let r = run(
        "Dt := XmlDocumentType.Create('r'); Dt.WriteTo(S);
         Dt := XmlDocumentType.Create('r', 'pub'); Dt.WriteTo(T); S += '|' + T;
         Dt := XmlDocumentType.Create('r', 'pub', 'sys.dtd'); Dt.WriteTo(T); S += '|' + T;
         Doc := XmlDocument.Create(); Doc.Add(XmlDocumentType.Create('r')); Doc.Add(XmlElement.Create('r')); Doc.WriteTo(T);
         exit(S + '|' + T);",
    );
    assert_eq!(
        r,
        "<!DOCTYPE r >|<!DOCTYPE r PUBLIC \"pub\" \"\">|<!DOCTYPE r PUBLIC \"pub\" \"sys.dtd\">|<?xml version=\"1.0\" encoding=\"utf-16\"?>\r\n<!DOCTYPE r >\r\n<r />"
    );
}

#[test]
fn write_options_unindent_a_document_and_leave_a_comment_alone() {
    // xml/XmlDocReadWrite.al:392 WriteTo_Options `preserve_true`, `preserve_false`; corpus:"LT P104 Write Comment" `m2`.
    let r = run(
        "XmlDocument.ReadFrom('<a><b>1</b><c/></a>', Doc); Opt.PreserveWhitespace(true); Doc.WriteTo(Opt, S);
         Opt.PreserveWhitespace(false); Doc.WriteTo(Opt, T); S += '|' + T;
         C := XmlComment.Create('c'); Opt.PreserveWhitespace(true); C.WriteTo(Opt, T); exit(S + '|' + T);",
    );
    assert_eq!(
        r,
        "<?xml version=\"1.0\" encoding=\"utf-16\"?><a><b>1</b><c /></a>|<?xml version=\"1.0\" encoding=\"utf-16\"?>\r\n<a>\r\n  <b>1</b>\r\n  <c />\r\n</a>|<!--c-->"
    );
}

#[test]
fn preserve_whitespace_false_on_new_options_writes_unindented() {
    // corpus:"LT P97 Doc WriteTo"/WriteTo_TextOptions_Variants WriteTo_TextOptions_Variants `drop2`; XmlDocReadWrite.al:392 `preserve_false` after `true`.
    let r = run(
        "Doc := XmlDocument.Create(); Doc.Add(XmlElement.Create('r', XmlElement.Create('c')));
         Opt.PreserveWhitespace(false); Doc.WriteTo(Opt, S);
         Opt.PreserveWhitespace(true); Opt.PreserveWhitespace(false); Doc.WriteTo(Opt, T); exit(S + '|' + T);",
    );
    assert_eq!(
        r,
        "<?xml version=\"1.0\" encoding=\"utf-16\"?><r><c /></r>|<?xml version=\"1.0\" encoding=\"utf-16\"?>\r\n<r>\r\n  <c />\r\n</r>"
    );
}

#[test]
fn attributes_are_removed_by_object_name_or_namespace_and_a_missing_one_is_ignored() {
    // corpus:"LT P104 AttrCollection"/P104_Remove_Attribute P104_Remove_Attribute, corpus:"LT P104 AttrCollection"/P104_Remove_ByName_Overloads P104_Remove_ByName_Overloads; corpus:"LT AY Xml Remove Ns Attribute"/RemoveAttribute_ByName_PrefixedPA, corpus:"LT AY Xml Remove Ns Attribute"/RemoveAttribute_ByLocalNameAndNamespace_1.
    let src = "codeunit 50100 C { procedure F(): Text var Doc: XmlDocument; E: XmlElement; A: XmlAttribute; S: Text; T: Text; begin
        XmlDocument.ReadFrom('<r xmlns:p=\"urn:p\" p:a=\"1\" a=\"3\" b=\"4\"/>', Doc); Doc.GetRoot(E);
        E.Attributes().Get('b', A); E.Attributes().Remove(A); E.RemoveAttribute('zz'); E.Attributes().Remove('missing', 'urn:y');
        E.RemoveAttribute('a', 'urn:p'); asserterror E.RemoveAttribute('p:a'); S := GetLastErrorCode(); E.WriteTo(T);
        exit(S + '|' + T + '|' + A.Value()); end; }";
    let r = text(al_testkit::run_with(src, "C", "F", vec![]).map(|(v, _)| v));
    assert_eq!(r, "Xml:Xml|<r xmlns:p=\"urn:p\" a=\"3\" />|4");
}

#[test]
fn a_processing_instruction_target_is_checked_and_its_end_marker_is_split() {
    // corpus:"LT XmT Nodes"/PI_Create `empty_target`, `xml_target`, `space_target`; corpus:"LT P90 PI Read"/SetValue_Special_2 `pi-end-doc`.
    let r = run(
        "asserterror XmlProcessingInstruction.Create('', 'd'); S := GetLastErrorCode();
         asserterror XmlProcessingInstruction.Create('xml', 'd'); S += '|' + GetLastErrorCode();
         asserterror XmlProcessingInstruction.Create('a b', 'd'); S += '|' + GetLastErrorCode();
         XmlProcessingInstruction.Create('t', '?>').WriteTo(T); exit(S + '|' + T);",
    );
    assert_eq!(r, "Argument|Argument|Xml:Xml|<?t ? >?>");
}

const STREAM: &str = r#"
table 50311 B { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { } } }

codeunit 50312 Z
{
    procedure AttributeOnce(): Integer
    var R: Record B; OutS: OutStream; A: XmlAttribute;
    begin
        R.Data.CreateOutStream(OutS); A := XmlAttribute.Create('a', 'plain'); A.WriteTo(OutS);
        R.CalcFields(Data); exit(R.Data.Length);
    end;

    procedure AttributeTwice(): Integer
    var R: Record B; OutS: OutStream; A: XmlAttribute;
    begin
        R.Data.CreateOutStream(OutS); A := XmlAttribute.Create('a', 'plain'); A.WriteTo(OutS); A.WriteTo(OutS);
        exit(R.Data.Length);
    end;

    procedure DocTypeTwice(): Integer
    var R: Record B; OutS: OutStream; Dt: XmlDocumentType;
    begin
        R.Data.CreateOutStream(OutS); Dt := XmlDocumentType.Create('r'); Dt.WriteTo(OutS); Dt.WriteTo(OutS);
        exit(R.Data.Length);
    end;

    procedure Latin1DocumentWithEuro(): Integer
    var R: Record B; OutS: OutStream; D: XmlDocument;
    begin
        D := XmlDocument.Create(); D.SetDeclaration(XmlDeclaration.Create('1.0', 'iso-8859-1', ''));
        D.Add(XmlElement.Create('r', '', '€')); R.Data.CreateOutStream(OutS); D.WriteTo(OutS);
        exit(R.Data.Length);
    end;

    procedure AttributeThenComment(): Integer
    var R: Record B; OutS: OutStream;
    begin
        R.Data.CreateOutStream(OutS); XmlAttribute.Create('x', 'one').WriteTo(OutS); XmlComment.Create('two').WriteTo(OutS);
        exit(R.Data.Length);
    end;

    procedure ElementThenComment(): Integer
    var R: Record B; OutS: OutStream;
    begin
        R.Data.CreateOutStream(OutS); XmlElement.Create('r').WriteTo(OutS); XmlComment.Create('two').WriteTo(OutS);
        exit(R.Data.Length);
    end;

    procedure StoppedThenValid(): Integer
    var R: Record B; OutS: OutStream; C: Text[1];
    begin
        C[1] := 1; R.Data.CreateOutStream(OutS);
        asserterror XmlElement.Create('r', '', C).WriteTo(OutS); XmlElement.Create('r').WriteTo(OutS);
        exit(R.Data.Length);
    end;

    procedure AttributeAfterText(): Integer
    var R: Record B; OutS: OutStream; A: XmlAttribute;
    begin
        R.Data.CreateOutStream(OutS); OutS.WriteText('x'); A := XmlAttribute.Create('a', 'plain'); A.WriteTo(OutS);
        exit(R.Data.Length);
    end;
}
"#;

#[test]
fn an_attribute_written_into_a_fresh_stream_is_its_markup() {
    // P97AttrWrite.al:150 WriteTo_OutStream: `a="plain"` is 9 bytes.
    let r = al_testkit::run_in(STREAM, "Z", "AttributeOnce");
    assert!(matches!(r, Ok(al_builtins::value::Value::Integer(9))), "{r:?}");
}

#[test]
fn an_attribute_written_after_text_or_an_attribute_lands_at_the_position_and_moves_it() {
    // Assumed `xml-stream-states`: the attribute's bytes go to the stream's position without a byte order mark and move it past
    // them, after WriteText('x') (corpus PR 1867, XmlWriteToStreamWriters.al:416 'prefix 1': 1 + 9) and after one attribute
    // (corpus:"LT P97 Attr WriteTo"/WriteTo_OutStream_AppendsToStream WriteTo_OutStream_AppendsToStream: 9 + 9).
    for (routine, length) in [("AttributeAfterText", 10), ("AttributeTwice", 18)] {
        let r = al_testkit::run_in(STREAM, "Z", routine);
        assert!(
            matches!(r, Ok(al_builtins::value::Value::Integer(n)) if n == length),
            "{routine}: {r:?}"
        );
    }
}

#[test]
fn a_second_write_of_a_document_type_into_the_same_stream_is_refused() {
    // Only a stream nothing was written to is pinned for this kind (corpus:"LT P104 Write DocType"/P104_Stream_Detached): whether a second WriteTo
    // writes over the first or appends is not.
    let r = al_testkit::run_in(STREAM, "Z", "DocTypeTwice");
    assert!(matches!(&r, Err(al_builtins::native::Signal::Unsupported(_))), "{r:?}");
}

#[test]
fn an_iso_8859_1_document_with_a_character_that_encoding_has_no_byte_for_is_refused() {
    // XmlWriteToStreamWriters.al `DeclarationLatin1_*` (corpus PR 1867) writes only characters ISO-8859-1 has a byte for;
    // every other ISO-8859-1 document keeps main's refusal.
    let r = al_testkit::run_in(STREAM, "Z", "Latin1DocumentWithEuro");
    assert!(
        matches!(&r, Err(al_builtins::native::Signal::Unsupported(m)) if m.contains("does not declare encoding utf-8")),
        "{r:?}"
    );
}

#[test]
fn a_second_write_of_a_pair_not_measured_runs_main_s_write_from_main_s_position() {
    // Assumed `xml-stream-states`: the attribute (7 bytes, no mark) leaves the position at 7 where main's write leaves it at 0;
    // the comment after it is no pair 77587 measured, so it writes as on main, from 0 (13 bytes over the 7). After an element
    // main's position is past it, and main refuses the comment.
    let r = al_testkit::run_in(STREAM, "Z", "AttributeThenComment");
    assert!(matches!(r, Ok(al_builtins::value::Value::Integer(13))), "{r:?}");
    let r = al_testkit::run_in(STREAM, "Z", "ElementThenComment");
    assert!(
        matches!(&r, Err(al_builtins::native::Signal::Unsupported(m)) if m.contains("on a stream that was written to")),
        "{r:?}"
    );
}

#[test]
fn a_write_right_after_one_that_stopped_is_refused_outside_the_measured_shapes() {
    // The stopped element kept its bytes up to the value (77583 `element`, XmlWriteToStreamWriters.al:206: 26 bytes, main 37):
    // main's state is not there, and a valid WriteTo right after it is not measured.
    let r = al_testkit::run_in(STREAM, "Z", "StoppedThenValid");
    assert!(
        matches!(&r, Err(al_builtins::native::Signal::Unsupported(m)) if m.contains("right after a WriteTo that stopped")),
        "{r:?}"
    );
}
