//! al-runner issue 10375: a metadata section out of its object kind's order is AL0926 at its keyword, and a table body
//! that does not start with `fields` gives three AL0104 (alcodes/member_order.rs, assumption `section-order`); a
//! property after a member that is not a property is AL0104 and AL0198 at its name, or, right after a var section,
//! AL0104, AL0107 and AL0104 at its `=` (assumption `property-after-section`). The shapes are cut from must-not-compile
//! cases 4200-4310 of corpus pull request 1982 and 4330-4420 of corpus pull request 1992, not pinned yet; each test
//! names its cases, and each pairs a rejected shape with the same object in its right order. The corpus bump that pins
//! those cases deletes these tests with the two assumptions.

use super::*;

/// The AL0926, AL0198, AL0107 and AL0104 of `src`, each as its code and the offset it names.
fn order(src: &str) -> Vec<(String, usize)> {
    let ws = load(&[src]);
    check_workspace(&ws)
        .into_iter()
        .filter(|d| ["AL0926", "AL0198", "AL0107", "AL0104"].contains(&d.code))
        .map(|d| (d.code.to_string(), d.offset))
        .collect()
}

/// The AL0926 messages of `src`.
fn messages(src: &str) -> Vec<String> {
    let ws = load(&[src]);
    check_workspace(&ws)
        .into_iter()
        .filter(|d| d.code == "AL0926")
        .map(|d| d.message.to_string())
        .collect()
}

/// Where the `nth` (from 0) `word` of `src` starts.
fn at(src: &str, word: &str, nth: usize) -> usize {
    src.match_indices(word)
        .nth(nth)
        .map(|(i, _)| i)
        .expect("word in source")
}

fn al0926(src: &str, word: &str, nth: usize) -> (String, usize) {
    ("AL0926".to_string(), at(src, word, nth))
}

// Cases 4200 and 4218: actions before layout is AL0926 at layout, named lowercase whatever its case, with the page list.
#[test]
fn page_actions_before_layout() {
    let bad = "page 50000 P { Actions { } LAYOUT { } }";
    assert_eq!(order(bad), vec![al0926(bad, "LAYOUT", 0)]);
    assert_eq!(
        messages(bad),
        vec![
            "The 'layout' section is not valid here. In a page object, the expected section order is: layout, actions, views, analysisviews. Metadata sections must appear before var declarations, triggers, and procedures."
        ]
    );
    assert!(order("page 50000 P { layout { } actions { } var X: Integer; procedure A() begin end; }").is_empty());
}

// Cases 4206, 4208, 4209, 4210 and 4213: a section twice, or after a var section, trigger or procedure, ends the
// metadata part, and every listed section after it is AL0926, also one in order.
#[test]
fn page_metadata_part_ends_at_a_repeat_or_a_code_member() {
    let twice = "page 50000 P { layout { } layout { } actions { } }";
    assert_eq!(
        order(twice),
        vec![al0926(twice, "layout", 1), al0926(twice, "actions", 0)]
    );
    for code in [
        "var X: Integer;",
        "trigger OnOpenPage() begin end;",
        "procedure A() begin end;",
    ] {
        let after = format!("page 50000 P {{ {code} layout {{ }} actions {{ }} }}");
        assert_eq!(
            order(&after),
            vec![al0926(&after, "layout", 0), al0926(&after, "actions", 0)],
            "{code}"
        );
    }
}

// Cases 4219 and 4223: a page extension and a page customization take the page list under their own kind word.
#[test]
fn page_extension_and_customization_actions_before_layout() {
    for (head, kind) in [
        ("pageextension 50000 E extends P", "pageextension"),
        ("pagecustomization C customizes P", "pagecustomization"),
    ] {
        let bad = format!("{head} {{ actions {{ }} layout {{ }} }}");
        assert_eq!(order(&bad), vec![al0926(&bad, "layout", 0)]);
        assert!(messages(&bad)[0].contains(&format!("In a {kind} object")));
        assert!(order(&format!("{head} {{ layout {{ }} actions {{ }} }}")).is_empty());
    }
}

// Cases 4224 and 4233: a report and a report extension, requestpage before dataset.
#[test]
fn report_and_report_extension_requestpage_before_dataset() {
    for head in ["report 50000 R", "reportextension 50000 E extends R"] {
        let bad = format!("{head} {{ requestpage {{ }} dataset {{ }} }}");
        assert_eq!(order(&bad), vec![al0926(&bad, "dataset", 0)]);
        let good = format!("{head} {{ dataset {{ }} requestpage {{ }} rendering {{ }} labels {{ }} var X: Integer; }}");
        assert!(order(&good).is_empty());
    }
}

// Cases 4229 and 4232: the request page of a report in its place is checked against its own list.
#[test]
fn request_page_in_its_place_checks_its_own_order() {
    let bad = "report 50000 R { dataset { } requestpage { actions { } layout { } } }";
    assert_eq!(order(bad), vec![al0926(bad, "layout", 0)]);
    assert!(messages(bad)[0].contains("In a requestpage object, the expected section order is: layout, actions."));
    assert!(order("report 50000 R { dataset { } requestpage { layout { } actions { } } }").is_empty());
}

// Cases 4306, 4308, 4309 and 4310: a request page out of its place is AL0926 itself, and its inner order is not checked.
#[test]
fn request_page_out_of_its_place_leaves_its_inner_order() {
    for before in [
        "var X: Integer;",
        "rendering { }",
        "requestpage { }",
        "procedure A() begin end;",
    ] {
        let bad = format!("report 50000 R {{ dataset {{ }} {before} requestpage {{ actions {{ }} layout {{ }} }} }}");
        let n = usize::from(before.starts_with("requestpage"));
        assert_eq!(order(&bad), vec![al0926(&bad, "requestpage", n)], "{before}");
    }
}

// Cases 4236 and 4240: an xmlport's requestpage before its schema, and a query's elements twice.
#[test]
fn xmlport_and_query_order() {
    let xmlport = "xmlport 50000 X { requestpage { } schema { } }";
    assert_eq!(order(xmlport), vec![al0926(xmlport, "schema", 0)]);
    assert!(order("xmlport 50000 X { schema { } requestpage { } }").is_empty());
    let query = "query 50000 Q { elements { } elements { } }";
    assert_eq!(order(query), vec![al0926(query, "elements", 1)]);
    assert!(order("query 50000 Q { elements { } procedure A() begin end; }").is_empty());
}

// Case 4242: a table body that starts with keys gives the three AL0104 at keys, and fields after it is AL0926.
#[test]
fn table_without_fields_first() {
    let bad = "table 50000 T { Caption = 'T'; keys { } fields { } }";
    let keys = at(bad, "keys", 0);
    assert_eq!(
        order(bad),
        vec![
            ("AL0104".to_string(), keys),
            ("AL0104".to_string(), keys),
            ("AL0104".to_string(), keys),
            al0926(bad, "fields", 0),
        ]
    );
    assert!(order("table 50000 T { Caption = 'T'; fields { } keys { } fieldgroups { } }").is_empty());
}

// Cases 4243, 4244 and 4247: a table body that starts with a var section, a trigger or an attributed procedure gives the
// three AL0104 at it (at the `[` of the attribute), and fields after it is AL0926.
#[test]
fn table_starting_with_a_code_member() {
    for (member, first) in [
        ("var X: Integer;", "var"),
        ("trigger OnInsert() begin end;", "trigger"),
        ("[NonDebuggable] procedure A() begin end;", "["),
    ] {
        let bad = format!("table 50000 T {{ {member} fields {{ }} }}");
        let start = at(&bad, first, 0);
        assert_eq!(
            order(&bad),
            vec![
                ("AL0104".to_string(), start),
                ("AL0104".to_string(), start),
                ("AL0104".to_string(), start),
                al0926(&bad, "fields", 0),
            ],
            "{member}"
        );
    }
}

// Case 4216: a protected var section ends the metadata part like a var section.
#[test]
fn page_protected_var_before_actions() {
    let bad = "page 50000 P { layout { } protected var X: Integer; actions { } }";
    assert_eq!(order(bad), vec![al0926(bad, "actions", 0)]);
}

// Cases 4245 and 4307: an empty table body gives the first two AL0104 at its `}` and the third at the next token, the
// keyword of the next object, or the end of the file when no token follows.
#[test]
fn table_with_an_empty_body() {
    let src = "table 50000 T { }\ncodeunit 50001 C { }";
    let close = at(src, "}", 0);
    let next = at(src, "codeunit", 0);
    assert_eq!(
        order(src),
        vec![
            ("AL0104".to_string(), close),
            ("AL0104".to_string(), close),
            ("AL0104".to_string(), next)
        ]
    );
    let last = "table 50000 T { }\n";
    let close = at(last, "}", 0);
    assert_eq!(
        order(last),
        vec![
            ("AL0104".to_string(), close),
            ("AL0104".to_string(), close),
            ("AL0104".to_string(), last.len())
        ]
    );
}

// Case 4251: a table extension needs no fields section; keys before fields is AL0926 at fields only.
#[test]
fn table_extension_keys_before_fields() {
    let bad = "tableextension 50000 E extends T { keys { } fields { } }";
    assert_eq!(order(bad), vec![al0926(bad, "fields", 0)]);
    assert!(order("tableextension 50000 E extends T { keys { } procedure A() begin end; }").is_empty());
}

/// AL0104 `'}' expected` and AL0198 at `offset`.
fn pair(offset: usize) -> Vec<(String, usize)> {
    vec![("AL0104".to_string(), offset), ("AL0198".to_string(), offset)]
}

/// AL0104, AL0107 and AL0104 at `offset`, a property read as a variable declaration.
fn trio(offset: usize) -> Vec<(String, usize)> {
    ["AL0104", "AL0107", "AL0104"].map(|c| (c.to_string(), offset)).to_vec()
}

// Cases 4330, 4333, 4334, 4337, 4361, 4364 and 4420: a property after a section, trigger, procedure or enum value is the
// pair at its name, nothing after it in the object is judged, and the next object is judged as usual.
#[test]
fn property_after_a_member_ends_the_object() {
    let bad = "page 50000 P { layout { } Caption = 'A'; Editable = false; actions { } layout { } }";
    assert_eq!(order(bad), pair(at(bad, "Caption", 0)));
    for (src, name) in [
        (
            "page 50000 P { trigger OnOpenPage() begin end; Caption = 'A'; }",
            "Caption",
        ),
        (
            "codeunit 50000 C { procedure A() begin end; Subtype = Normal; }",
            "Subtype",
        ),
        ("enum 50000 E { value(0; A) { } Extensible = true; }", "Extensible"),
    ] {
        assert_eq!(order(src), pair(at(src, name, 0)), "{src}");
    }
    let next =
        "page 50000 P { layout { } Caption = 'A'; }\ncodeunit 50001 C { procedure A() begin end; Subtype = Normal; }";
    assert_eq!(
        order(next),
        [pair(at(next, "Caption", 0)), pair(at(next, "Subtype", 0))].concat()
    );
    assert!(order("page 50000 P { Caption = 'A'; Editable = false; layout { } actions { } }").is_empty());
}

// Cases 4369, 4371 and 4344: a property after a trigger or a control in a nested body is the pair, and the object's own
// members after it are not judged.
#[test]
fn property_after_a_member_in_a_nested_body() {
    let bad = "page 50000 P { layout { area(Content) { field(A; B) { trigger OnValidate() begin end; Caption = 'A'; } } } Caption = 'B'; }";
    assert_eq!(order(bad), pair(at(bad, "Caption", 0)));
    let area = "page 50000 P { layout { area(Content) { field(A; B) { } Caption = 'A'; } } }";
    assert_eq!(order(area), pair(at(area, "Caption", 0)));
    assert!(order("page 50000 P { layout { area(Content) { Caption = 'A'; field(A; B) { Caption = 'B'; trigger OnValidate() begin end; } } } }").is_empty());
}

// Cases 4396, 4402, 4405, 4408 and 4409: a property right after a var section is the trio at its `=`, and the body goes
// on: a later AL0926 (which silences the properties after it), or the pair after a procedure, is still given.
#[test]
fn property_after_var_reads_as_a_variable() {
    let two = "page 50000 P { var X: Integer; Caption = 'A'; Editable = false; }";
    assert_eq!(order(two), [trio(at(two, "=", 0)), trio(at(two, "=", 1))].concat());
    let protected = "page 50000 P { protected var X: Integer; Caption = 'A'; }";
    assert_eq!(order(protected), trio(at(protected, "=", 0)));
    let section = "page 50000 P { var X: Integer; Caption = 'A'; actions { } Editable = false; }";
    assert_eq!(
        order(section),
        [trio(at(section, "=", 0)), vec![al0926(section, "actions", 0)]].concat()
    );
    let routine = "page 50000 P { var X: Integer; Caption = 'A'; procedure A() begin end; Editable = false; }";
    assert_eq!(
        order(routine),
        [trio(at(routine, "=", 0)), pair(at(routine, "Editable", 0))].concat()
    );
}

// Cases 4381, 4385, 4388 and 4395: after an AL0926 no property in the rest of that body or a body nested there is judged,
// a property right after var included.
#[test]
fn properties_after_an_al0926_are_not_judged() {
    let bad = "page 50000 P { actions { } layout { area(Content) { field(A; B) { trigger OnValidate() begin end; Caption = 'A'; } } } Caption = 'B'; var X: Integer; Editable = false; }";
    assert_eq!(order(bad), vec![al0926(bad, "layout", 0)]);
}

// Cases 4393 and 4394: an AL0926 in a request page leaves the report's own members judged.
#[test]
fn al0926_in_a_request_page_leaves_the_report_judged() {
    let bad = "report 50000 R { dataset { } requestpage { actions { } layout { } Caption = 'A'; } Caption = 'B'; }";
    assert_eq!(
        order(bad),
        [vec![al0926(bad, "layout", 0)], pair(at(bad, "Caption", 1))].concat()
    );
}

// Case 4356: the three AL0104 of a table without fields first leave the later properties judged.
#[test]
fn table_without_fields_first_then_a_property() {
    let bad = "table 50000 T { keys { } Caption = 'A'; }";
    let keys = at(bad, "keys", 0);
    assert_eq!(
        order(bad),
        [vec![("AL0104".to_string(), keys); 3], pair(at(bad, "Caption", 0))].concat()
    );
}
