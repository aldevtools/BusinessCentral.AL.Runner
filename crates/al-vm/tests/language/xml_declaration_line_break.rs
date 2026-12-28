//! The line end between an XML declaration and a document whose first child is a text (al-runner issue 12359), with the
//! cells measured for corpus PR 3025: the indented form ends the declaration's line after the document's own declaration,
//! the unindented form never does. Assumed `xml-declaration-line-break`; one single line end read after a read declaration
//! and written indented is pinned (corpus:"LT XmT Doc ReadWrite"/WriteTo_OutStream_RoundTrip `reread_out`).

use al_builtins::assumptions::{Assumption, take_hits};
use al_testkit::text;

const UTF8: &str = "<?xml version=\"1.0\" encoding=\"utf-8\"?>";
const WRITER: &str = "<?xml version=\"1.0\" encoding=\"utf-16\"?>";

/// Reads `declaration`, the characters `codes` and `<a/>` as a document and writes it, without options or keeping
/// whitespace. Returns the text and whether the write was flagged.
fn write(declaration: &str, codes: &[u8], keep_whitespace: bool) -> (String, bool) {
    let mut chars = String::new();
    for (i, code) in codes.iter().enumerate() {
        chars.push_str(&format!("C[{}] := {code}; ", i + 1));
    }
    let options = if keep_whitespace { "W, " } else { "" };
    let src = format!(
        "codeunit 50100 C {{ procedure F(): Text var W: XmlWriteOptions; Doc: XmlDocument; C: Text[2]; T: Text;
            begin
                {chars}
                W.PreserveWhitespace(true);
                XmlDocument.ReadFrom('{declaration}' + C + '<a/>', Doc);
                Doc.WriteTo({options}T);
                exit(T);
            end; }}"
    );
    take_hits();
    let written = text(al_testkit::run_with(&src, "C", "F", vec![]).map(|(v, _)| v));
    (written, take_hits().contains(&Assumption::XmlDeclarationLineBreak))
}

#[test]
fn the_indented_form_ends_the_declaration_line_before_any_leading_text() {
    for (codes, kept) in [
        (&[13u8, 10][..], "\r\n\r\n"),
        (&[10, 10], "\r\n\r\n\r\n"),
        (&[32], "\r\n "),
        (&[9], "\r\n\t"),
    ] {
        let (written, _) = write(UTF8, codes, false);
        assert_eq!(written, format!("{UTF8}{kept}<a />"), "{codes:?}");
    }
    assert!(!write(UTF8, &[10], false).1, "one line end is pinned");
    assert!(write(UTF8, &[32], false).1);
}

#[test]
fn the_unindented_form_writes_no_added_line_end() {
    assert_eq!(write(UTF8, &[13, 10], true), (format!("{UTF8}\r\n<a />"), true));
    assert_eq!(write(UTF8, &[32], true), (format!("{UTF8} <a />"), false));
}

/// A character XML 1.0 does not allow: the runner writes it where BC raises, so the text keeps what it was.
#[test]
fn a_document_with_a_disallowed_character_keeps_one_line_end_in_both_forms() {
    for (code, expected) in [(10u8, "\r\n\r\n"), (32, " ")] {
        let src = format!(
            "codeunit 50100 C {{ procedure F(): Text var W: XmlWriteOptions; Doc: XmlDocument; Root: XmlElement; C: Text[1]; B: Text[1]; T: Text;
                begin
                    C[1] := {code};
                    B[1] := 1;
                    W.PreserveWhitespace(true);
                    XmlDocument.ReadFrom('{UTF8}' + C + '<a/>', Doc);
                    Doc.GetRoot(Root);
                    Root.Add(XmlText.Create(B));
                    Doc.WriteTo(W, T);
                    exit(T);
                end; }}"
        );
        take_hits();
        let written = text(al_testkit::run_with(&src, "C", "F", vec![]).map(|(v, _)| v));
        assert_eq!(written, format!("{UTF8}{expected}<a>\u{1}</a>"), "{code}");
        assert!(!take_hits().contains(&Assumption::XmlDeclarationLineBreak), "{code}");
    }
}

/// The same for a value an element holds: an attribute, its namespace, a namespace declaration and the element's own
/// namespace. `(leading text, indented)` are the two places where the rule differs from the older answer.
#[test]
fn a_disallowed_character_in_an_element_value_keeps_the_older_line_end() {
    for edit in [
        "Root.SetAttribute('x', B);",
        "Root.SetAttribute('x', B, 'v');",
        "Root.Add(XmlAttribute.CreateNamespaceDeclaration('p', B));",
        "Root.Add(XmlElement.Create('c', B));",
    ] {
        for (code, indented, line_end) in [(10u8, false, "\r\n\r\n"), (32, true, " ")] {
            let again = if indented { "W.PreserveWhitespace(false);" } else { "" };
            let src = format!(
                "codeunit 50100 C {{ procedure F(): Text var W: XmlWriteOptions; Doc: XmlDocument; Root: XmlElement; C: Text[1]; B: Text[1]; T: Text;
                    begin
                        C[1] := {code};
                        B[1] := 1;
                        W.PreserveWhitespace(true);
                        {again}
                        XmlDocument.ReadFrom('{UTF8}' + C + '<a/>', Doc);
                        Doc.GetRoot(Root);
                        {edit}
                        Doc.WriteTo(W, T);
                        exit(T);
                    end; }}"
            );
            take_hits();
            let written = text(al_testkit::run_with(&src, "C", "F", vec![]).map(|(v, _)| v));
            assert!(
                written.starts_with(&format!("{UTF8}{line_end}<")),
                "{edit} {code}: {written:?}"
            );
            assert!(
                !take_hits().contains(&Assumption::XmlDeclarationLineBreak),
                "{edit} {code}"
            );
        }
    }
}

/// The same for a text no element holds: a document type's system identifier and the three values of a declaration.
#[test]
fn a_disallowed_character_in_a_document_type_or_declaration_keeps_the_older_line_end() {
    // The second value is what one LF gives: the added line end belongs to a read declaration, not one AL sets.
    for (edit, after_lf) in [
        (
            "Root.AddBeforeSelf(XmlDocumentType.Create('a', '', B, ''));",
            "\r\n\r\n",
        ),
        (
            "Doc.SetDeclaration(XmlDeclaration.Create('1.0' + B, 'utf-8', ''));",
            "\r\n",
        ),
        (
            "Doc.SetDeclaration(XmlDeclaration.Create('1.0', 'utf-8' + B, ''));",
            "\r\n",
        ),
        ("Doc.SetDeclaration(XmlDeclaration.Create('1.0', 'utf-8', B));", "\r\n"),
    ] {
        for (code, indented, line_end) in [(10u8, false, after_lf), (32, true, " ")] {
            let again = if indented { "W.PreserveWhitespace(false);" } else { "" };
            let src = format!(
                "codeunit 50100 C {{ procedure F(): Text var W: XmlWriteOptions; Doc: XmlDocument; Root: XmlElement; C: Text[1]; B: Text[1]; T: Text;
                    begin
                        C[1] := {code};
                        B[1] := 1;
                        W.PreserveWhitespace(true);
                        {again}
                        XmlDocument.ReadFrom('{UTF8}' + C + '<a/>', Doc);
                        Doc.GetRoot(Root);
                        {edit}
                        Doc.WriteTo(W, T);
                        exit(T);
                    end; }}"
            );
            take_hits();
            let written = text(al_testkit::run_with(&src, "C", "F", vec![]).map(|(v, _)| v));
            let after = written.split_once("?>").map_or("", |(_, rest)| rest);
            assert!(after.starts_with(&format!("{line_end}<")), "{edit} {code}: {written:?}");
            assert!(
                !take_hits().contains(&Assumption::XmlDeclarationLineBreak),
                "{edit} {code}"
            );
        }
    }
}

#[test]
fn without_a_read_encoding_nothing_is_added() {
    for declaration in ["", "<?xml version=\"1.0\"?>", "<?xml version=\"1.0\" encoding=\"\"?>"] {
        assert_eq!(
            write(declaration, &[13, 10], false),
            (format!("{WRITER}\r\n<a />"), false),
            "{declaration:?}"
        );
    }
}
