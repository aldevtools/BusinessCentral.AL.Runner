//! A Label or TextConst that went into a Variant as a TextConstant (`Variant.FromTextConstant#1`): what each reader of the
//! Variant then gets. The kind tests and `Format(V)` read the TextConstant (corpus:"LT VaT TextConst"/PW_TextConst_In_Variant_OtherIsTests,
//! corpus:"LT VaM Is Matrix"/Simple_Kinds); every other reader of a Label gets the Text it got before the TextConstant
//! existed; every other reader of a TextConst is refused.

use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
use al_builtins::native::Signal;
use al_builtins::value::Value;

fn out(r: Result<Value, Signal>) -> String {
    match r {
        Err(Signal::Error(e)) => e.message.to_string(),
        Err(Signal::Unsupported(why)) => format!("refused:{why}"),
        other => format!("{other:?}"),
    }
}

/// A test codeunit whose [Test] procedure `F` runs `body` after `V := Src`, with `Src` declared `decl`.
fn run(decl: &str, body: &str) -> String {
    let src = format!(
        r#"
table 50300 "TC Row"
{{
    fields
    {{
        field(1; Name; Text[50]) {{ }}
        field(2; CodeF; Code[10]) {{ }}
    }}
    keys {{ key(PK; Name) {{ }} }}
}}
codeunit 50301 T
{{
    Subtype = Test;
    var
        Src: {decl};

    [Test]
    procedure F()
    var
        V: Variant;
        Row: Record "TC Row";
        RR: RecordRef;
        FR: FieldRef;
        T: Text;
    begin
        V := Src;
        {body}
    end;
}}
"#
    );
    out(al_testkit::run_in(&src, "T", "F"))
}

const LABEL: &str = "Label 'abc'";
const TEXTCONST: &str = "TextConst ENU = 'abc'";

#[test]
fn a_label_text_constant_reads_as_its_text_outside_the_kind_tests() {
    let cases = [
        ("if V.IsTextConstant() then Error('R=TC'); Error('R=other');", "R=TC"),
        ("Error('R=' + Format(V));", "R=abc"),
        ("Row.SetFilter(Name, V); Error('R=' + Row.GetFilter(Name));", "R=abc"),
        ("Error('R=[' + Format(V, 5) + ']');", "R=[abc  ]"),
        ("Error('R=[' + Format(V, 2) + ']');", "R=[ab]"),
        ("Row.Name := V; Error('R=' + Row.Name);", "R=abc"),
        (
            "RR.Open(Database::\"TC Row\"); FR := RR.Field(1); FR.Value := V; Error('R=' + Format(FR.Value));",
            "R=abc",
        ),
        (
            "RR.Open(Database::\"TC Row\"); FR := RR.Field(1); FR.SetFilter(V); Error('R=' + FR.GetFilter());",
            "R=abc",
        ),
        ("Error('R=' + Format(StrLen(V)));", "R=3"),
        ("T := V; Error('R=' + T);", "R=abc"),
    ];
    for (body, want) in cases {
        assert_eq!(run(LABEL, body), want, "{body}");
    }
    // A view text from a Label: the filter of the view.
    let view = "Label 'WHERE(Name=FILTER(abc))'";
    assert_eq!(run(view, "Row.SetView(V); Error('R=' + Row.GetFilter(Name));"), "R=abc");
}

#[test]
fn a_textconst_text_constant_is_read_only_by_the_pinned_readers() {
    // Pinned: the kind tests, Format, a Text and a Code variable (corpus:"LT VaT TextConst"/TextConst_In_Variant, corpus:"LT VaT TextConst"/PW_TextConst_In_Variant_OtherIsTests).
    for (body, want) in [
        ("if V.IsTextConstant() then Error('R=TC'); Error('R=other');", "R=TC"),
        ("Error('R=' + Format(V));", "R=abc"),
        ("T := V; Error('R=' + T);", "R=abc"),
    ] {
        assert_eq!(run(TEXTCONST, body), want, "{body}");
    }
    for body in [
        "Error('R=' + Format(StrLen(V)));",
        "Row.SetFilter(Name, V); Error('R=' + Row.GetFilter(Name));",
        "Error('R=[' + Format(V, 5) + ']');",
        "Row.Name := V; Error('R=' + Row.Name);",
        "RR.Open(Database::\"TC Row\"); FR := RR.Field(1); FR.Value := V; Error('R=' + Format(FR.Value));",
    ] {
        let r = run(TEXTCONST, body);
        assert!(r.starts_with("refused:") && r.contains("TextConst"), "{body}: {r}");
    }
}

/// A test codeunit whose [Test] procedure `F` runs `body` after `V := Src`, with a List `Li` and a Dictionary `D` that
/// each hold the Variant 'new'.
fn run_collections(decl: &str, body: &str) -> String {
    let src = format!(
        "codeunit 50302 T {{ Subtype = Test; var Src: {decl}; \
         [Test] procedure F() var V: Variant; X: Variant; Li: List of [Variant]; D: Dictionary of [Text, Variant]; \
         begin X := 'new'; Li.Add(X); D.Add('k', X); V := Src; {body} \
         if V.IsTextConstant() then Error('TC:' + Format(V)); if V.IsText() then Error('T:' + Format(V)); Error('?'); end; }}"
    );
    out(al_testkit::run_in(&src, "T", "F"))
}

#[test]
fn a_label_text_constant_compares_as_its_text() {
    // Before the TextConstant existed a Label in a Variant was a Text, and an operator compared it as one.
    for (body, want) in [
        ("if V = 'abc' then Error('R=eq'); Error('R=ne');", "R=eq"),
        ("if V <> '' then Error('R=ne'); Error('R=eq');", "R=ne"),
        ("if V < 'abd' then Error('R=lt'); Error('R=ge');", "R=lt"),
    ] {
        assert_eq!(run(LABEL, body), want, "{body}");
    }
    let r = run(TEXTCONST, "if V = 'abc' then Error('R=eq'); Error('R=ne');");
    assert!(r.starts_with("refused:") && r.contains("TextConst"), "{r}");
}

#[test]
fn a_label_text_constant_handed_by_reference_to_a_builtin_is_a_text() {
    // A Label goes to the builtin as the Text it was before the TextConstant existed; the builtin writes the Variant back.
    assert_eq!(run_collections(LABEL, "Li.Get(1, V);"), "T:new");
    assert_eq!(run_collections(LABEL, "D.Get('k', V);"), "T:new");
    // A TextConst by reference: the builtin may write the argument back, and what the Variant holds then is not pinned.
    for body in ["Li.Get(1, V);", "D.Get('k', V);", "Evaluate(V, 'xyz');"] {
        let r = run_collections(TEXTCONST, body);
        assert!(r.starts_with("refused:") && r.contains("by reference"), "{body}: {r}");
    }
}

/// A codeunit with `Subtype = Test` (`subtype`) whose procedure `F` (with `attrs`) runs `body`; `Shape(V)` says what a
/// Variant holds.
fn sites(subtype: &str, attrs: &str, decl: &str, body: &str) -> String {
    let src = format!(
        "codeunit 50200 C {{ {subtype} var Simple: {decl}; G: Variant; \
         local procedure Take(V: Variant): Text begin exit(Shape(V)); end; \
         [TryFunction] local procedure TakeTry(V: Variant) begin Error(Shape(V)); end; \
         procedure TakePublic(V: Variant): Text begin exit(Shape(V)); end; \
         procedure Give(): Variant begin exit(Simple); end; \
         local procedure Shape(V: Variant): Text begin if V.IsTextConstant() then exit('TC:' + Format(V)); \
         if V.IsText() then exit('T:' + Format(V)); exit('?'); end; \
         {attrs} procedure F() var V: Variant; begin {body} end; }}"
    );
    out(al_testkit::run_in(&src, "C", "F"))
}

/// Each step is pinned: a Label or an ENU TextConst becomes a TextConstant (corpus:"LT VaM Is Matrix"/Simple_Kinds,
/// corpus:"LT VaT TextConst"/PW_TextConst_In_Variant_OtherIsTests), and a Variant parameter, return value or variable keeps
/// it (the same case, `throughParameterAndReturn`; corpus:"LT Y81 Label Variant 1" routes 8 and 13).
#[test]
fn a_text_constant_goes_into_a_variant_at_every_site() {
    let run = |decl: &str, body: &str| sites("Subtype = Test;", "[Test]", decl, body);
    for decl in [TEXTCONST, LABEL, "Label 'abc', MaxLength = 10"] {
        for body in [
            "V := Simple; Error(Shape(V));",
            "Error(Take(Simple));",
            "Error(TakePublic(Simple));",
            "TakeTry(Simple);",
            "V := Give(); Error(Shape(V));",
            "G := Simple; Error(Shape(G));",
        ] {
            assert_eq!(run(decl, body), "TC:abc", "{decl} {body}");
        }
    }
    // An empty text is a TextConstant too (text/verbatim-literals/VerbatimLiteralDeclarations.al:109).
    for decl in ["Label ''", "Label '', MaxLength = 5", "TextConst ENU = ''"] {
        assert_eq!(run(decl, "V := Simple; Error(Shape(V));"), "TC:", "{decl}");
    }
    // The routine and its object do not matter.
    for (subtype, attrs) in [("", ""), ("Subtype = Test;", ""), ("", "[TryFunction]")] {
        for decl in [LABEL, TEXTCONST] {
            let r = sites(subtype, attrs, decl, "V := Simple; Error(Shape(V));");
            assert_eq!(r, "TC:abc", "{subtype} {attrs} {decl}");
        }
    }
    // A TextConst of another form is refused, and so is one that `+=` adds to a Variant.
    for (decl, body) in [
        ("TextConst ENU = 'abc', DEU = 'Hallo'", "V := Simple; Error(Shape(V));"),
        ("TextConst ENU = 'abc', Comment = 'c'", "V := Simple; Error(Shape(V));"),
        ("TextConst DEU = 'Hallo'", "Error(Take(Simple));"),
    ] {
        let r = run(decl, body);
        assert!(
            r.starts_with("refused:") && r.contains("TextConst"),
            "{decl} {body}: {r}"
        );
    }
    // A TextConst read as a text stays supported.
    assert_eq!(run(TEXTCONST, "Error(Simple);"), "abc");
}

/// A Label with `Locked` or `Comment` answers the kind tests as any Label does, and only a test that asks them runs
/// through the assumption (corpus PR 2825 LabelInVariantSources.al Label_GlobalLocked, Label_GlobalComment).
#[test]
fn a_label_with_locked_or_comment_is_flagged_only_when_its_kind_is_asked() {
    let run = |decl: &str, body: &str| {
        clear_hits();
        (sites("Subtype = Test;", "[Test]", decl, body), take_hits())
    };
    for decl in ["Label 'abc', Locked = true", "Label 'abc', Comment = 'c'"] {
        let (r, ids) = run(decl, "V := Simple; Error(Shape(V));");
        assert_eq!(r, "TC:abc", "{decl}");
        assert!(ids.contains(&Assumption::LabelPropertyVariantKind), "{decl}: {ids:?}");
        let (r, ids) = run(decl, "V := Simple; if V.IsCode() then Error('code'); Error(Format(V));");
        assert_eq!(r, "abc", "{decl}");
        assert!(!ids.contains(&Assumption::LabelPropertyVariantKind), "{decl}: {ids:?}");
    }
    let (_, ids) = run(LABEL, "V := Simple; Error(Shape(V));");
    assert!(ids.is_empty(), "{ids:?}");
}

#[test]
fn a_label_in_a_table_procedure_is_a_text_constant() {
    let src = "table 50202 R { fields { field(1; K; Integer) { } } \
               procedure F() var V: Variant; L: Label 'abc'; begin V := L; if V.IsText() then Error('T'); \
               if V.IsTextConstant() then Error('TC'); Error('other'); end; }";
    assert_eq!(out(al_testkit::run_in(src, "R", "F")), "TC");
}
