//! A Label or TextConst declared with a multiline text literal `@'...'` (al-runner issue 10185): its text is the text
//! between the quotes, a doubled quote read as one and the source line ends kept, as for the literal in an expression
//! (language/PLiteralExpressions.al:152-173 LF, corpus:"LT BU Multiline CRLF"/LT_BU_Literal_MultilineTextCrlfSource CRLF), cut by MaxLength as a
//! plain Label is (corpus:"LT TxC Label Attributes"/Label_MaxLength). The declaration forms are measured by corpus pull request 1892
//! (assumption `verbatim-literal-positions`, text/verbatim-literals/VerbatimLiteralDeclarations.al:41-193).

use al_testkit::{run_in, text};

/// The text and StrLen of `Lbl`, declared `decl` as a global (`Global`) and as a local (`Local`).
fn read(decl: &str) -> (String, String) {
    let src = format!(
        "codeunit 50110 C {{\n    var Lbl: {decl};\n    procedure Global(): Text begin exit(Lbl + '|' + Format(StrLen(Lbl))); end;\n    procedure Local(): Text\n    var Lbl: {decl};\n    begin exit(Lbl + '|' + Format(StrLen(Lbl))); end;\n}}\n"
    );
    (text(run_in(&src, "C", "Global")), text(run_in(&src, "C", "Local")))
}

fn both(decl: &str, want: &str) {
    let (g, l) = read(decl);
    assert_eq!((g.as_str(), l.as_str()), (want, want), "{decl}");
}

#[test]
fn a_verbatim_label_reads_as_the_text_between_the_quotes() {
    both("Label @'abc', Locked = true", "abc|3");
    both("Label @'abc'", "abc|3");
    both("Label @'abc', Comment = 'a note'", "abc|3");
}

#[test]
fn an_empty_verbatim_label_is_empty() {
    both("Label @''", "|0");
}

#[test]
fn a_doubled_quote_in_a_verbatim_label_is_one_quote() {
    both("Label @'it''s', Locked = true", "it's|4");
}

#[test]
fn a_verbatim_label_keeps_the_source_line_ends() {
    both("Label @'a\nb', Locked = true", "a\nb|3");
    both("Label @'a\r\nb', Locked = true", "a\r\nb|4");
}

#[test]
fn maxlength_cuts_a_verbatim_label() {
    both("Label @'abc', MaxLength = 2", "ab|2");
    both("Label @'abc', Comment = 'x', MaxLength = 2, Locked = true", "ab|2");
}

#[test]
fn a_verbatim_textconst_reads_as_the_text_between_the_quotes() {
    both("TextConst ENU = @'abc'", "abc|3");
}

#[test]
fn a_verbatim_textconst_in_several_languages_reads_the_enu_text() {
    both("TextConst DEU = @'x', ENU = @'y''z'", "y'z|3");
    both("TextConst ENU = @''", "|0");
}

#[test]
fn strsubstno_fills_a_verbatim_label() {
    let src = "codeunit 50110 C {\n    var Lbl: Label @'v %1', Locked = true;\n    procedure P(): Text begin exit(StrSubstNo(Lbl, 7)); end;\n}\n";
    assert_eq!(text(run_in(src, "C", "P")), "v 7");
}
