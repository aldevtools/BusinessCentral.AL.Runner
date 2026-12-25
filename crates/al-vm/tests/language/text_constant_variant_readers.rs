//! A Label or TextConst that went into a Variant as a TextConstant (`Variant.FromTextConstant#1`): what each reader of the
//! Variant then gets. The kind tests and `Format(V)` read the TextConstant (corpus:"LT VaT TextConst"/PW_TextConst_In_Variant_OtherIsTests,
//! corpus:"LT VaM Is Matrix"/Simple_Kinds); every other reader of a Label gets the Text it got before the TextConstant
//! existed; every other reader of a TextConst is refused.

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
    // A TextConst of another form is refused.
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

/// A Label with `Locked` or `Comment` stays a Text in a Variant, as on main; BC makes it a TextConstant (corpus PR 2825
/// LabelInVariantSources.al Label_GlobalLocked, Label_GlobalComment; #7987).
#[test]
fn a_label_with_locked_or_comment_stays_a_text() {
    for decl in ["Label 'abc', Locked = true", "Label 'abc', Comment = 'c'"] {
        for body in ["V := Simple; Error(Shape(V));", "Error(Take(Simple));"] {
            let r = sites("Subtype = Test;", "[Test]", decl, body);
            assert_eq!(r, "T:abc", "{decl} {body}");
        }
    }
}

#[test]
fn a_label_in_a_table_procedure_is_a_text_constant() {
    let src = "table 50202 R { fields { field(1; K; Integer) { } } \
               procedure F() var V: Variant; L: Label 'abc'; begin V := L; if V.IsText() then Error('T'); \
               if V.IsTextConstant() then Error('TC'); Error('other'); end; }";
    assert_eq!(out(al_testkit::run_in(src, "R", "F")), "TC");
}

/// A Label a Variant holds raises what the Text 'abc' (or 'true') raises, text, code and `GetLastErrorText(true)`: BC 28.5 run of
/// corpus PR 2825 (LabelInVariantReaders.al Read_Condition, Read_IntoInteger, Read_IntoRecord). Into a Record the error names
/// the TextConstant.
#[test]
fn a_label_raises_the_errors_of_a_text() {
    // The `(true)` text is asked only where BC measured it (`I := V`); elsewhere the runner refuses it.
    let error_of = |label: bool, text: &str, body: &str| {
        let detailed = if body == "I := V;" {
            " + '|' + GetLastErrorText(true)"
        } else {
            ""
        };
        let src = format!(
            "table 50300 \"TC Row\" {{ fields {{ field(1; Name; Text[50]) {{ }} }} keys {{ key(PK; Name) {{ }} }} }}
            codeunit 50301 T {{ Subtype = Test; var Src: Label '{text}';
            [Test] procedure F() var V: Variant; T: Text; I: Integer; Row: Record \"TC Row\"; Ref: RecordRef; Id: RecordId;
            begin T := '{text}'; if {label} then V := Src else V := T; asserterror {body}
            Error('R=' + GetLastErrorText() + '|' + GetLastErrorCode(){detailed}); end; }}"
        );
        out(al_testkit::run_in(&src, "T", "F"))
    };
    for (text, body) in [
        ("true", "if V then Error('is true');"),
        ("abc", "I := V;"),
        ("abc", "Ref := V;"),
        ("abc", "Id := V;"),
    ] {
        let label = error_of(true, text, body);
        assert!(label.starts_with("R=") && label.len() > 10, "{body}: {label}");
        assert_eq!(label, error_of(false, text, body), "{body}");
    }
    let nav = "Microsoft.Dynamics.Nav.Runtime";
    for (label, kind) in [(true, "NavTextConstant"), (false, "NavText")] {
        let r = error_of(label, "abc", "Row := V;");
        let want = format!("R=Unable to convert from {nav}.{kind} to {nav}.INavRecordHandle.|Conversion");
        assert!(r.starts_with(&want), "{r}");
    }
}

/// A global Variant and the `var` parameter it is passed to are one variable, whatever it holds and gets: BC 28.5 run of corpus
/// PR 2825 (LabelInVariantReaders.al Alias_OwnProcedure).
#[test]
fn a_global_variant_with_a_text_constant_is_one_variable_with_its_var_parameter() {
    let run = |start: &str, body: &str| {
        let src = format!(
            "codeunit 50200 C {{ Subtype = Test; var Lbl: Label 'abc'; Txc: TextConst ENU = 'abc'; G: Variant;
            local procedure Shape(V: Variant): Text begin if V.IsTextConstant() then exit('TC:' + Format(V));
            if V.IsText() then exit('T:' + Format(V)); exit('?' + Format(V)); end;
            local procedure ByParameter(var P: Variant; New: Variant) begin P := New; Error(Shape(G)); end;
            local procedure ByGlobal(var P: Variant; New: Variant) begin G := New; Error(Shape(P)); end;
            [Test] procedure F() var T: Text; begin T := 'new'; {start} {body} end; }}"
        );
        out(al_testkit::run_in(&src, "C", "F"))
    };
    for start in ["", "G := Lbl;", "G := Txc;", "G := 1;"] {
        for (body, want) in [
            ("ByParameter(G, T);", "T:new"),
            ("ByGlobal(G, T);", "T:new"),
            ("ByParameter(G, Lbl);", "TC:abc"),
            ("ByGlobal(G, Lbl);", "TC:abc"),
        ] {
            assert_eq!(run(start, body), want, "{start} {body}");
        }
    }
}

/// What a subscriber wrote into the publisher's Variant before its error stays, a Label and a TextConst too: BC 28.5 run of corpus
/// PR 2825 (LabelInVariantReaders.al Subscriber_AssertError, Subscriber_TryFunction, Subscriber_Isolated).
#[test]
fn a_text_constant_a_subscriber_wrote_before_its_error_stays() {
    let run = |start: &str, write: &str| {
        let src = format!(
            "codeunit 50210 P {{ [IntegrationEvent(false, false)] procedure OnWrite(var V: Variant) begin end; }}
            codeunit 50211 S {{ var Lbl: Label 'abc'; Txc: TextConst ENU = 'abc';
            [EventSubscriber(ObjectType::Codeunit, Codeunit::P, 'OnWrite', '', false, false)]
            local procedure Handle(var V: Variant) var T: Text; begin T := 'abc'; V := {write}; Error('stop'); end; }}
            codeunit 50212 C {{ Subtype = Test; var Lbl: Label 'abc'; Other: Label 'def'; Txc: TextConst ENU = 'abc';
            [Test] procedure F() var P: Codeunit P; V: Variant; T: Text; begin T := 'abc'; {start}
            asserterror P.OnWrite(V);
            if V.IsTextConstant() then Error('TC:' + Format(V)); if V.IsText() then Error('T:' + Format(V)); Error('?' + Format(V)); end; }}"
        );
        out(al_testkit::run_in(&src, "C", "F"))
    };
    for start in ["", "V := 1;", "V := T;", "V := Lbl;", "V := Other;", "V := Txc;"] {
        for (write, want) in [("Lbl", "TC:abc"), ("Txc", "TC:abc"), ("T", "T:abc")] {
            assert_eq!(run(start, write), want, "{start} {write}");
        }
    }
}

/// A Label that the subscriber found and left is no write, so no assumption is asked; a Label it wrote asks it.
#[test]
fn an_unchanged_text_constant_is_no_subscriber_write() {
    use al_builtins::assumptions::{Assumption, take_hits};
    let hits = |line: &str| {
        let src = format!(
            "codeunit 50210 P {{ [IntegrationEvent(false, false)] procedure OnWrite(var V: Variant) begin end; }}
            codeunit 50211 S {{ var Lbl: Label 'def';
            [EventSubscriber(ObjectType::Codeunit, Codeunit::P, 'OnWrite', '', false, false)]
            local procedure Handle(var V: Variant) begin {line} Error('stop'); end; }}
            codeunit 50212 C {{ Subtype = Test; var Lbl: Label 'abc';
            [Test] procedure F() var P: Codeunit P; V: Variant; begin V := Lbl; asserterror P.OnWrite(V); end; }}"
        );
        take_hits();
        al_testkit::run_in(&src, "C", "F").unwrap();
        take_hits().contains(&Assumption::SubscriberErrorKeepsVarWrites)
    };
    assert!(!hits(""));
    assert!(hits("V := Lbl;"));
}

/// `in` and `case` read a Label a Variant holds as its text: `T in [V]` and `case T of V` with a Text T answer as for a Variant
/// that holds a Text (BC 28.5 run of corpus PR 2825, LabelInVariantReaders, tests Read_TextInVariants and
/// Read_CaseOfVariant). With the Label on the left of `in`, BC raises (Read_VariantIn).
#[test]
fn a_label_is_read_by_in_and_case() {
    const RAISES: &str = "Unable to compare operands of type NavVariant with NavVariant.";
    for (want, body) in [
        ("yes", "if T in [V] then Error('yes'); Error('no');"),
        ("no", "T := 'abd'; if T in [V, 'x'] then Error('yes'); Error('no');"),
        ("yes", "case T of V: Error('yes'); end; Error('no');"),
        ("no", "T := 'abd'; case T of V: Error('yes'); end; Error('no');"),
        ("yes", "if T in [V..'abd'] then Error('yes'); Error('no');"),
        (RAISES, "if V in ['abc', 'def'] then Error('yes'); Error('no');"),
        (RAISES, "if V in ['abb'..'abd'] then Error('yes'); Error('no');"),
    ] {
        for value in ["Src", "'abc'"] {
            let body = format!("T := 'abc'; V := {value}; {body}");
            // A Text in the Variant on the left of `in` answers as before (issue 11966).
            let want = if want == RAISES && value != "Src" { "yes" } else { want };
            assert_eq!(run("Label 'abc'", &body), want, "{body}");
        }
    }
}

/// The empty global Variant of another instance: reaching it by its name while the call runs is refused, as for a Text.
/// An empty one of the same instance is assumed one variable (corpus PR 2825, Alias_OwnProcedure), and a run is flagged
/// only when the parameter or the global got a value.
#[test]
fn an_empty_global_variant_passed_by_var() {
    use al_builtins::assumptions::{Assumption, take_hits};
    let run = |body: &str| {
        let src = format!(
            "codeunit 50201 B {{ procedure Look(var V: Variant; Main: Codeunit C) begin if Main.Held() then Error('x'); end; }}
            codeunit 50200 C {{ Subtype = Test; var G: Variant;
            procedure Held(): Boolean begin exit(G.IsText()); end;
            local procedure Idle() begin end;
            local procedure Reads(var V: Variant) begin Idle(); if G.IsText() then Error('x'); Idle(); end;
            local procedure Writes(var V: Variant) begin V := 'new'; if not G.IsText() then Error('two'); end;
            local procedure WritesThenCalls(var V: Variant) begin V := 'new'; Idle(); end;
            local procedure WritesGlobal(var V: Variant) begin G := 'new'; if not V.IsText() then Error('two'); end;
            local procedure Resets(var V: Variant) begin ClearAll(); end;
            [Test] procedure F() var B: Codeunit B; This: Codeunit C; begin Clear(G); {body} end; }}"
        );
        take_hits();
        let got = al_testkit::run_in(&src, "C", "F");
        let hit = take_hits().contains(&Assumption::EmptyGlobalVariantVarIsOneVariable);
        (got.err().map(|e| out(Err(e))), hit)
    };
    assert_eq!(run("Reads(G);"), (None, false));
    assert_eq!(run("Resets(G);"), (None, false));
    for body in ["Writes(G);", "WritesThenCalls(G);", "WritesGlobal(G);"] {
        assert_eq!(run(body), (None, true), "{body}");
    }
    let (other, _) = run("B.Look(G, This);");
    assert!(other.is_some_and(|e| e.starts_with("refused:")));
}
