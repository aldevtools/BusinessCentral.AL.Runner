//! al-runner issue 10375: a metadata section out of its object kind's order is AL0926 at its keyword, and a table body
//! that does not start with `fields` gives three AL0104 (alcodes/member_order.rs, assumption `section-order`); a
//! property in a body that takes no property, or after a member that is not a property, is AL0104 and AL0198 at its
//! name, or, right after a var section, AL0104, AL0107 and AL0104 at its `=`, and for names also AL0104 and AL0107 at
//! its `;` (assumption `property-after-section`). The shapes are cut from must-not-compile
//! cases 4200-4310 of corpus pull request 1982 and 4330-4658 of corpus pull request 1992, not pinned yet; each test
//! names its cases, and each pairs a rejected shape with the same object in its right order. The corpus bump that pins
//! those cases deletes these tests with the two assumptions.

use super::*;

/// The AL0926, AL0198, AL0107 and AL0104 of `src`, each as its code and the offset it names.
fn order(src: &str) -> Vec<(String, usize)> {
    let ws = load(&[src]);
    check_workspace(&ws)
        .into_iter()
        .filter(|d| ["AL0926", "AL0198", "AL0107", "AL0104", "AL0519"].contains(&d.code))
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

/// The AL0926, AL0198, AL0107, AL0104 and AL0519 of `src` compiled for BC `major`.
fn order_on(src: &str, major: u16) -> Vec<(String, usize)> {
    let mut ws = load(&[src]);
    ws.set_bc_major(Some(major));
    check_workspace(&ws)
        .into_iter()
        .filter(|d| ["AL0926", "AL0198", "AL0107", "AL0104", "AL0519"].contains(&d.code))
        .map(|d| (d.code.to_string(), d.offset))
        .collect()
}

// Corpus PR 1982 cases 4780-4885: the compilers of BC 27 and 28 have no AL0926. The first section out of its place, in
// the object body or in a request page (4809), is the pair at its keyword and ends the object; the table AL0104 of a
// missing `fields` come first (4821). BC 29 gives AL0926 there (4200).
#[test]
fn before_bc_29_a_section_out_of_its_place_ends_the_object() {
    let page = "page 50000 P { actions { } layout { } Caption = 'A'; views { } }";
    let request = "report 50000 R { dataset { } requestpage { actions { } layout { } } rendering { } dataset { } }";
    let table = "table 50000 T { keys { } fields { } }";
    for major in [27, 28] {
        assert_eq!(order_on(page, major), pair(at(page, "layout", 0)), "{major}");
        assert_eq!(order_on(request, major), pair(at(request, "layout", 0)), "{major}");
        let mut missing = order_on(table, major);
        assert_eq!(missing.split_off(3), pair(at(table, "fields", 0)), "{major}");
    }
    assert_eq!(
        order_on(page, 29),
        vec![al0926(page, "layout", 0), al0926(page, "views", 0)]
    );
}

// Where `var_recovery` serves no reading of a section after a var section (a `[` there, which no case reaches),
// AL0926 stays on BC 27 and 28 too, and the object is still rejected.
#[test]
fn an_unserved_reading_after_var_keeps_al0926() {
    let unserved = "page 50000 P { var X: Integer; layout { [ } }";
    for major in [27, 28, 29] {
        assert_eq!(
            order_on(unserved, major),
            vec![al0926(unserved, "layout", 0)],
            "{major}"
        );
    }
}

// The positions the corpus check does not compare, as AL 16.4 (BC 27) and AL 17.0 (BC 28) give them for these sources
// (columns of one line, measured 2026-12-08). In a request page's own var section the first `}` ends the request page
// and the next one the object (5023-5046); a report column's routine the workspace adds is no token alc reads (4956);
// BC 27 reads `analysisviews` with content as a property up to the first `}` (5047-5049).
#[test]
fn the_readings_after_var_and_of_analysisviews_give_alcs_positions() {
    let request = "report 50000 R { requestpage { var X: Integer; layout { area(Content) { } } } }";
    let dataset = "table 50001 T { fields { field(1; Id; Integer) { } } }\nreport 50000 R { var X: Integer; dataset { dataitem(D; T) { column(C; Id) { } } } }";
    let views = "page 50000 P { analysisviews { analysisview(X) { } } analysisviews { } }";
    let line2 = dataset.find('\n').unwrap() + 1;
    let cols = |base: usize, cols: &[(&str, usize)]| -> Vec<(String, usize)> {
        cols.iter().map(|&(c, col)| (c.to_string(), base + col - 1)).collect()
    };
    let three = ["AL0104", "AL0107", "AL0104"];
    let request_want = cols(0, &[three.map(|c| (c, 55)), three.map(|c| (c, 69))].concat())
        .into_iter()
        .chain(cols(0, &[("AL0198", 77)]))
        .collect::<Vec<_>>();
    let mut dataset_want = Vec::new();
    for (codes, col) in [
        (&three[..], 42),
        (&three[..], 52),
        (&three[..2], 54),
        (&three[..], 57),
        (&three[..], 67),
    ] {
        dataset_want.extend(cols(line2, &codes.iter().map(|&c| (c, col)).collect::<Vec<_>>()));
    }
    dataset_want.extend(cols(line2, &[("AL0104", 69), ("AL0107", 69)]));
    dataset_want.extend(cols(line2, &three.map(|c| (c, 73))));
    dataset_want.extend(cols(line2, &[("AL0198", 79)]));
    // The codes and offsets of a compile on `major`, each offset in the author's text: the workspace's parse holds the
    // routines it added, which the diagnostics' offsets count.
    let in_source = |src: &str, major: u16| -> Vec<(String, usize)> {
        let mut ws = load(&[src]);
        ws.set_bc_major(Some(major));
        let added = ws.synthetic(0).to_vec();
        check_workspace(&ws)
            .into_iter()
            .map(|d| {
                let shift: usize = added
                    .iter()
                    .filter(|&&(_, end)| end <= d.offset)
                    .map(|&(a, b)| b - a)
                    .sum();
                (d.code.to_string(), d.offset - shift)
            })
            .collect()
    };
    for major in [27, 28] {
        assert_eq!(in_source(request, major), request_want, "{major}");
        assert_eq!(in_source(dataset, major), dataset_want, "{major}");
    }
    assert_eq!(
        in_source(views, 27),
        cols(0, &[("AL0124", 16), ("AL0104", 30), ("AL0104", 50), ("AL0198", 52)])
    );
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

// Cases 4422, 4511, 4421 and 4440: a body that takes no property gives the pair for a property first or late; no case
// measures a rendering's layout, so it is not judged.
#[test]
fn a_body_that_takes_no_property() {
    for bad in [
        "page 50000 P { layout { Caption = 'A'; } }",
        "table 50000 T { fields { Caption = 'A'; } }",
        "page 50000 P { layout { area(Content) { } Caption = 'A'; } }",
        "pageextension 50000 E extends P { layout { addlast(Content) { } Caption = 'A'; } }",
    ] {
        assert_eq!(order(bad), pair(at(bad, "Caption", 0)), "{bad}");
    }
    assert!(order("report 50000 R { rendering { layout(L) { Type = Word; LayoutFile = 'L.docx'; } } }").is_empty());
}

// Cases 4437 and 4510: a view and an xmlport text attribute take properties first only.
#[test]
fn properties_first_in_a_view_and_a_text_attribute() {
    let view = "page 50000 P { views { view(V) { layout { } Caption = 'A'; } } }";
    assert_eq!(order(view), pair(at(view, "Caption", 0)));
    assert!(order("page 50000 P { views { view(V) { Caption = 'A'; layout { } } } }").is_empty());
    let attribute = "xmlport 50000 X { schema { textelement(R) { textattribute(A) { trigger OnAfterAssignVariable() begin end; Occurrence = Optional; } } } }";
    assert_eq!(order(attribute), pair(at(attribute, "Occurrence", 0)));
}

// No case measures a late property in a part, or a property after a var section of a request page: the walk gives
// nothing there and judges nothing more in the object.
#[test]
fn an_unmeasured_late_property_leaves_the_object_unchecked() {
    for src in [
        "page 50000 P { layout { area(Content) { part(A; B) { trigger OnX() begin end; Caption = 'A'; } } } Caption = 'B'; }",
        "report 50000 R { requestpage { var X: Integer; Caption = 'A'; } Caption = 'B'; }",
    ] {
        assert_eq!(order(src), vec![], "{src}");
    }
}

// Cases 4423, 4434, 4378, 4377 and 4499: a late property in a nested body after a member a case puts before it
// there is the pair.
#[test]
fn a_late_property_after_a_measured_member_is_the_pair() {
    for src in [
        "page 50000 P { layout { area(Content) { group(G) { field(A; B) { } Caption = 'A'; } } } }",
        "page 50000 P { actions { area(Promoted) { actionref(A; B) { } Caption = 'A'; } } }",
        "query 50000 Q { elements { dataitem(D; T) { column(A; B) { } Caption = 'A'; } } }",
        "xmlport 50000 X { schema { textelement(R) { tableelement(T; T) { fieldelement(A; T.A) { } Caption = 'A'; } } } }",
        "tableextension 50000 E extends T { fieldgroups { addlast(DropDown; A) { } Caption = 'A'; } }",
    ] {
        assert_eq!(order(src), pair(at(src, "Caption", 0)), "{src}");
    }
}

// No case puts a part before a late property in a group, or a modify in a page extension's layout, so a late property
// after one, or after a measured member that follows one, is not judged, and nothing more in the object.
#[test]
fn a_late_property_after_an_unmeasured_member_is_not_judged() {
    for src in [
        "page 50000 P { layout { area(Content) { group(G) { part(A; B) { } Caption = 'A'; } } } Caption = 'B'; }",
        "page 50000 P { layout { area(Content) { group(G) { part(A; B) { } field(C; D) { } Caption = 'A'; } } } Caption = 'B'; }",
        "pageextension 50000 E extends P { layout { addlast(Content) { } modify(F) { } Caption = 'A'; } }",
    ] {
        assert_eq!(order(src), vec![], "{src}");
    }
}

// Cases 4375 and 4479: a late property after a report or report extension column. The workspace splices a routine in
// after each column for its source; the walk passes over it as the compilers never see it. Only the codes are compared,
// as the offsets after a report column are off (al-runner issue 8083).
#[test]
fn a_late_property_after_a_report_column_is_judged() {
    for src in [
        "report 50000 R { dataset { dataitem(D; T) { column(A; B) { } DataItemTableView = sorting(A); } } }",
        "reportextension 50000 E extends R { dataset { add(D) { column(A; B) { } Caption = 'A'; } } }",
    ] {
        let codes: Vec<String> = order(src).into_iter().map(|(code, _)| code).collect();
        assert_eq!(codes, ["AL0104", "AL0198"], "{src}");
    }
}

// The object keywords the walk reads as such are the list of AL0198's message.
#[test]
fn object_keywords_are_al0198s_list() {
    let list = crate::alcodes::member_order::AL0198
        .split_once('(')
        .and_then(|(_, rest)| rest.strip_suffix(')'));
    assert_eq!(
        list.map(|l| l.split(", ").collect::<Vec<_>>()),
        Some(crate::alcodes::member_order::OBJECT_KEYWORDS.to_vec())
    );
}

// A keyword is measured per context (case 4556: a modify in a page extension's layout; 4440, 4554: a page extension's
// layout and its view's layout): no case measures a modify in a page or page extension view's layout, a page
// customization view's layout or an addlast in a table extension's fieldgroups, so the walk gives nothing there and
// judges nothing more in the object.
#[test]
fn a_keyword_measured_in_another_context_is_not_judged() {
    let measured =
        "pageextension 50000 E extends P { layout { modify(F) { trigger OnX() begin end; Caption = 'A'; } } }";
    assert_eq!(order(measured), pair(at(measured, "Caption", 0)));
    let view_layout =
        "pageextension 50000 E extends P { views { addlast { view(V) { layout { modify(F) { } Caption = 'A'; } } } } }";
    assert_eq!(order(view_layout), pair(at(view_layout, "Caption", 0)));
    for src in [
        "page 50000 P { views { view(V) { layout { modify(F) { trigger OnX() begin end; Caption = 'A'; } } } } Caption = 'B'; }",
        "pageextension 50000 E extends P { views { addlast { view(V) { layout { modify(F) { trigger OnX() begin end; Caption = 'A'; } } } } } }",
        "pagecustomization 50000 C customizes P { views { addlast { view(V) { layout { modify(F) { } Caption = 'A'; } } } } }",
        "tableextension 50000 E extends T { fieldgroups { addlast(Brick) { Caption = 'A'; } } }",
    ] {
        assert_eq!(order(src), vec![], "{src}");
    }
}

// Cases 4514, 4517, 4518, 4519 and 4604: after a var section, names give the three at the `=`, then AL0104 and AL0107
// at the `;`; a text with a Comment or Locked, true or false, gives the three at each `=`.
#[test]
fn property_after_var_by_value() {
    for names in [
        "page 50000 P { var X: Boolean; Editable = X; }",
        "page 50000 P { var X: Boolean; DataCaptionFields = Id, Name; }",
    ] {
        let semicolon = at(names, ";", 1);
        let tail = vec![("AL0104".to_string(), semicolon), ("AL0107".to_string(), semicolon)];
        assert_eq!(order(names), [trio(at(names, "=", 0)), tail].concat(), "{names}");
    }
    for text in [
        "page 50000 P { var X: Boolean; AdditionalSearchTerms = 'A', Comment = 'B'; }",
        "page 50000 P { var X: Boolean; AdditionalSearchTerms = 'A', Locked = true; }",
        "page 50000 P { var X: Boolean; AdditionalSearchTerms = 'A', Locked = false; }",
    ] {
        assert_eq!(
            order(text),
            [trio(at(text, "=", 0)), trio(at(text, "=", 1))].concat(),
            "{text}"
        );
    }
}

// No case measures a sorting or a negative decimal after a var section: the walk gives nothing there and judges nothing
// more in the object.
#[test]
fn property_after_var_of_an_unmeasured_value() {
    for value in ["SourceTableView = sorting(Id)", "Caption = -1.5"] {
        let src = format!("page 50000 P {{ var X: Boolean; {value}; procedure A() begin end; Editable = false; }}");
        assert_eq!(order(&src), vec![], "{src}");
    }
}

// Cases 4624-4631: a literal, a name and a text with a Comment after the var section give in the codeunit, table,
// report, query, table extension, page extension, report extension and xmlport (with its schema first) what they give
// in a page.
#[test]
fn property_after_var_in_every_measured_kind() {
    for head in [
        "codeunit 50000 C {",
        "table 50000 T { fields { field(1; Id; Integer) { } }",
        "report 50000 R {",
        "query 50000 Q { elements { dataitem(D; T) { } }",
        "tableextension 50000 E extends T {",
        "pageextension 50000 E extends P {",
        "reportextension 50000 E extends R {",
        "xmlport 50000 X { schema { textelement(R) { } }",
    ] {
        let src = format!(
            "{head} var X: Integer; Editable = false; LookupPageId = ReadOnlyMode; AdditionalSearchTerms = 'A', Comment = 'B'; }}"
        );
        let name_end = at(&src, "ReadOnlyMode;", 0) + "ReadOnlyMode".len();
        let tail = vec![("AL0104".to_string(), name_end), ("AL0107".to_string(), name_end)];
        let expected = [0, 1, 2, 3].map(|n| trio(at(&src, "=", n)));
        let [literal, name, text, comment] = expected;
        assert_eq!(order(&src), [literal, name, tail, text, comment].concat(), "{src}");
    }
}

// No case measures a var section in a page customization, an enum, an enum extension, an interface or a control
// add-in: the walk gives nothing for a property after one.
#[test]
fn property_after_var_in_an_unmeasured_kind_is_not_judged() {
    for head in [
        "pagecustomization 50000 C customizes P {",
        "enum 50000 E {",
        "enumextension 50000 E extends F {",
        "interface I {",
        "controladdin A {",
    ] {
        let src = format!("{head} var X: Integer; Caption = 'A'; procedure A(); Editable = false; }}");
        let given: Vec<_> = order(&src)
            .into_iter()
            .filter(|(_, offset)| *offset > at(&src, "Caption", 0))
            .collect();
        assert_eq!(given, vec![], "{src}");
    }
}

// The object body takes a late property only after the members its kind's row lists, each with its case (4330-4368,
// 4632-4653). No case puts a page's analysisviews before a late property, so the walk gives nothing there, while the
// same property after views is the pair (4332).
#[test]
fn late_property_after_an_unlisted_object_member_is_not_judged() {
    let unlisted = "page 50000 P { layout { } analysisviews { } Editable = false; }";
    assert_eq!(order(unlisted), vec![]);
    let listed = "page 50000 P { layout { } views { } Editable = false; }";
    let pair = at(listed, "Editable", 0);
    assert_eq!(
        order(listed),
        vec![("AL0104".to_string(), pair), ("AL0198".to_string(), pair)]
    );
}

// A body whose keyword no case measures in its context leaves its own nested bodies unchecked too: `field` is measured
// in a page extension (4530), but not under a `grid`, which no page extension case holds. The chain of rule 3 needs
// both steps measured. Under a measured parent the same field gets the pair (4448, 4530).
#[test]
fn late_property_under_an_unmeasured_parent_is_not_judged() {
    let field = "field(N; Rec.Name) { trigger OnValidate() begin end; Caption = 'Late'; }";
    let unmeasured =
        format!("pageextension 50000 E extends P {{ layout {{ addlast(Content) {{ grid(G) {{ {field} }} }} }} }}");
    assert_eq!(order(&unmeasured), vec![]);
    let measured = format!("pageextension 50000 E extends P {{ layout {{ addlast(Content) {{ {field} }} }} }}");
    let pair = at(&measured, "Caption", 0);
    assert_eq!(
        order(&measured),
        vec![("AL0104".to_string(), pair), ("AL0198".to_string(), pair)]
    );
}

// Cases 4596, 4597, 4602, 4617-4619, and 4620-4623 (the keyword table alone, first, in the middle and last): a keyword
// alc reads as a name there gives what a name gives, a type word (`temporary`, `not`, `array`) included. A word of
// PARAM_NAME_KEYWORDS or an access modifier, which those cases leave out, and a text with both a Comment and Locked are
// not served: the walk gives nothing there.
#[test]
fn property_after_var_of_a_keyword_word() {
    for names in [
        "page 50000 P { var X: Boolean; Editable = if; }",
        "page 50000 P { var X: Boolean; Editable = this; }",
        "page 50000 P { var X: Boolean; DataCaptionFields = Id, repeat; }",
        "page 50000 P { var X: Boolean; Editable = temporary; }",
        "page 50000 P { var X: Boolean; DataCaptionFields = Id, not, Name; }",
        "page 50000 P { var X: Boolean; DataCaptionFields = array, Id; }",
    ] {
        let semicolon = at(names, ";", 1);
        let tail = vec![("AL0104".to_string(), semicolon), ("AL0107".to_string(), semicolon)];
        assert_eq!(order(names), [trio(at(names, "=", 0)), tail].concat(), "{names}");
    }
    for value in [
        "Editable = area",
        "Editable = local",
        "DataCaptionFields = Id, local",
        "DataCaptionFields = Id, begin",
        "AdditionalSearchTerms = 'A', Comment = 'B', Locked = true",
    ] {
        let src = format!("page 50000 P {{ var X: Boolean; {value}; procedure A() begin end; Editable = false; }}");
        assert_eq!(order(&src), vec![], "{src}");
    }
}

/// The AL0124, AL0169, AL0335, AL0365 and `'tabledata' expected` of `src` after table `T`, the checks that skip what alc
/// does not read.
fn judged(src: &str) -> Vec<String> {
    let ws = load(&["table 50000 T { fields { field(1; Id; Integer) { } } }", src]);
    check_workspace(&ws)
        .into_iter()
        .filter(|d| {
            ["AL0124", "AL0169", "AL0335", "AL0365"].contains(&d.code) || d.message.contains("'tabledata' expected")
        })
        .map(|d| d.code.to_string())
        .collect()
}

// Cases 4641-4644 and 4654-4657: a property alc reads as a variable declaration after var, or skips after the pair,
// gives none of its own diagnostics, nested ones included, and neither does a member it skips (AL0335 in 4657). Each
// property before the member gives its code (the controls of 4654-4657 on 27, 28 and 29 give AL0124, AL0365, AL0169
// and AL0335).
#[test]
fn properties_alc_does_not_read_are_not_judged() {
    let xmlport = "xmlport 50001 X { schema { textelement(R) { tableelement(Row; T) {";
    let (query, cross) = (
        "query 50001 Q { elements { dataitem(Row; T) {",
        "query 50001 Q { elements { dataitem(P; T) { dataitem(C; T) { SqlJoinType = CrossJoin;",
    );
    let (action, trigger) = (
        "page 50001 P { actions { area(Processing) { action(A) {",
        "trigger OnAction() begin end;",
    );
    let skipped = "textelement(A) { } textattribute(B) { }";
    let cases: [(&str, &str, &str); 9] = [
        (
            "codeunit 50001 C { var X: Integer; Caption = 'A'; }",
            "codeunit 50001 C { Caption = 'A'; var X: Integer; }",
            "AL0124",
        ),
        (
            "codeunit 50001 C { procedure A() begin end; Caption = 'A'; }",
            "codeunit 50001 C { Caption = 'A'; procedure A() begin end; }",
            "AL0124",
        ),
        (
            "codeunit 50001 C { var X: Integer; Permissions = ReadOnlyMode; }",
            "codeunit 50001 C { Permissions = ReadOnlyMode; var X: Integer; }",
            "AL0104",
        ),
        (
            &format!("{xmlport} fieldelement(Id; Row.Id) {{ }} AutoCalcField = true; }} }} }} }}"),
            &format!("{xmlport} AutoCalcField = true; fieldelement(Id; Row.Id) {{ }} }} }} }} }}"),
            "AL0124",
        ),
        (
            &format!("{query} column(Id; Id) {{ }} OrderBy = ascending(Id); }} }} }}"),
            &format!("{query} OrderBy = ascending(Id); column(Id; Id) {{ }} }} }} }}"),
            "AL0124",
        ),
        (
            &format!("{cross} column(Id; Id) {{ }} DataItemLink = Id = P.Id; }} }} }} }}"),
            &format!("{cross} DataItemLink = Id = P.Id; column(Id; Id) {{ }} }} }} }} }}"),
            "AL0365",
        ),
        (
            "page 50001 P { var X: Integer; PageType = Sideways; }",
            "page 50001 P { PageType = Sideways; var X: Integer; }",
            "AL0169",
        ),
        (
            &format!("{action} {trigger} Gesture = Sideways; }} }} }} }}"),
            &format!("{action} Gesture = Sideways; {trigger} }} }} }} }}"),
            "AL0169",
        ),
        (
            &format!(
                "xmlport 50001 X {{ schema {{ textelement(R) {{ tableelement(Row; T) {{ }} MinOccurs = Zero; {skipped} }} }} }}"
            ),
            &format!(
                "xmlport 50001 X {{ schema {{ textelement(R) {{ MinOccurs = Zero; tableelement(Row; T) {{ }} {skipped} }} }} }}"
            ),
            "AL0335",
        ),
    ];
    for (late, early, code) in cases {
        assert_eq!(judged(late), Vec::<String>::new(), "{late}");
        assert_eq!(judged(early), vec![code.to_string()], "{early}");
    }
}

// Case 4656 in a grown check (ADR-063): an object the object rules kept from the check before is not walked by them, so
// AL0169 walks it for its own `Unread` and still gives nothing for the property read as a variable; the control gives it.
#[test]
fn a_kept_object_skips_what_alc_does_not_read() {
    for (src, codes) in [
        ("page 50001 P { var X: Integer; PageType = Sideways; }", vec![]),
        ("page 50001 P { PageType = Sideways; var X: Integer; }", vec!["AL0169"]),
    ] {
        let ws = load(&["table 50000 T { fields { field(1; Id; Integer) { } } }", src]);
        let (_, _, after) = check_workspace_parts(&ws, ws.objects.len());
        let got: Vec<_> = after.iter().filter(|d| d.code == "AL0169").map(|d| d.code).collect();
        assert_eq!(got, codes, "{src}");
    }
}

// Cases 4527, 4528 and 4529: skipped text with a string, a comment or a Record variable gives the pair only; one with a
// name that is an object keyword is not measured, and the walk gives nothing.
#[test]
fn text_skipped_after_the_pair() {
    for src in [
        "page 50000 P { layout { } Caption = 'A'; procedure A() begin Message('page 50001'); end; }",
        "page 50000 P { layout { } Caption = 'A'; // page 50001\n procedure A() begin end; }",
        "page 50000 P { layout { } Caption = 'A'; var R: Record T; }",
    ] {
        assert_eq!(order(src), pair(at(src, "Caption", 0)), "{src}");
    }
    let keyword =
        "page 50000 P { layout { } Caption = 'A'; actions { area(Processing) { action(A) { RunObject = page Q; } } } }";
    assert!(order(keyword).is_empty());
}
