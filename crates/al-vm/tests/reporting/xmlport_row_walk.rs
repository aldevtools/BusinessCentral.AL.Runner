//! The rows an export writes of a table element whose OnAfterGetRecord moves its own record, or changes its filters, key or
//! direction: BC reads each next row from the record as the triggers left it. Values: the cells of
//! corpus-pr2583:"REC FG1 R9 Moved Row Tests", measured on BC 28.5 and 29.0.

use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
use al_builtins::native::Signal;
use al_testkit::{run, text};

const SRC: &str = r#"
table 60100 "RW Blob" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { } } }
table 60101 "RW Row"
{
    fields { field(1; Id; Integer) { } field(2; ParentId; Integer) { } field(3; Val; Integer) { } }
    keys { key(PK; Id) { } key(K2; Val) { } }
}
table 60102 "RW Par" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
xmlport 60103 "RW Port"
{
    Direction = Export; UseRequestPage = false; Encoding = UTF8;
    schema { textelement(R) { @SCHEMA@ } }
    var Calls: Integer; Seen: Text;

    procedure Result(): Text begin exit(Seen); end;

    local procedure Ins(NewId: Integer)
    var N: Record "RW Row";
    begin N.Id := NewId; N.ParentId := 1; N.Val := 9; N.Insert(); end;

    local procedure Move()
    begin
        Seen += 'row' + Format(C.Id) + ' ';
        Calls += 1;
        if Calls > 20 then Error('loop %1', Seen);
        if Calls = 1 then begin @BODY@ end;
    end;
}
codeunit 60104 C
{
    local procedure Row(Id: Integer; ParentId: Integer; Val: Integer)
    var N: Record "RW Row";
    begin N.Id := Id; N.ParentId := ParentId; N.Val := Val; N.Insert(); end;

    procedure Export(): Text
    var B: Record "RW Blob" temporary; P: Record "RW Par"; Port: Xmlport "RW Port"; OutS: OutStream; I: Integer; Vals: List of [Integer];
    begin
        Vals.Add(2); Vals.Add(4); Vals.Add(1); Vals.Add(3);
        for I := 1 to @ROWS@ do begin
            Row(I * 10, 1, Vals.Get(I));
            if @LINKED@ then Row(100 + I * 10, 2, Vals.Get(I));
        end;
        for I := 1 to @PARENTS@ do begin P.Id := I; P.Insert(); end;
        B.Data.CreateOutStream(OutS);
        Port.SetDestination(OutS);
        Port.Export();
        exit(Port.Result());
    end;
}
"#;

/// The position of the element in the schema.
#[derive(Clone, Copy, PartialEq)]
enum At {
    /// Below a text element.
    Text,
    /// Below a table element, without LinkTable.
    Unlinked,
    /// Below a table element, linked to it.
    Linked,
}

fn source(at: At, max: &str, rows: u32, parents: u32, body: &str) -> String {
    let link = if at == At::Linked {
        "LinkTable = P; LinkFields = ParentId = field(Id);"
    } else {
        ""
    };
    let child = format!(
        r#"tableelement(C; "RW Row") {{ MinOccurs = Once; MaxOccurs = {max}; {link} fieldelement(I; C.Id) {{ }}
            trigger OnAfterGetRecord() begin Move(); end; }}
        textelement(A) {{ trigger OnBeforePassVariable() begin
            Seen += 'after' + Format(C.Id) + '(' + C.GetFilters() + '|' + C.CurrentKey() + '|' + Format(C.Ascending()) + ') '; end; }}"#
    );
    let schema = match at {
        At::Text => child,
        _ => format!(r#"tableelement(P; "RW Par") {{ fieldelement(K; P.Id) {{ }} {child} }}"#),
    };
    SRC.replace("@SCHEMA@", &schema)
        .replace("@BODY@", body)
        .replace("@ROWS@", &rows.to_string())
        .replace("@PARENTS@", &parents.to_string())
        .replace(
            "@LINKED@",
            if at == At::Linked && parents == 2 {
                "true"
            } else {
                "false"
            },
        )
}

/// What the triggers of an export saw, and whether it ran through the assumption.
fn export(at: At, max: &str, rows: u32, parents: u32, body: &str) -> (String, bool) {
    clear_hits();
    let seen = text(run(&source(at, max, rows, parents, body), "Export"));
    let assumed = take_hits().contains(&Assumption::GroupOneFilterFormsOtherVariable);
    (seen.trim_end().to_string(), assumed)
}

#[test]
fn an_unbounded_element_reads_on_from_the_record_as_the_trigger_left_it() {
    let cells = [
        ("if C.Next() = 0 then;", "row10 row30 row40 after40(|Id|Yes)"),
        ("if C.Get(30) then;", "row10 row40 after40(|Id|Yes)"),
        ("Ins(5); C.Get(5);", "row10 row10 row20 row30 row40 after40(|Id|Yes)"),
        ("C.Id := 25;", "row10 row30 row40 after40(|Id|Yes)"),
        ("C.Id := 5;", "row10 row10 row20 row30 row40 after40(|Id|Yes)"),
        (
            "C.SetRange(Id, 25, 99);",
            "row10 row30 row40 after40(Id: 25..99|Id|Yes)",
        ),
        ("C.SetRange(Id, C.Id);", "row10 after10(Id: 10|Id|Yes)"),
        ("C.SetCurrentKey(Val);", "row10 row40 row20 after20(|Val|Yes)"),
        ("C.Ascending(false);", "row10 after10(|Id|No)"),
    ];
    for at in [At::Text, At::Unlinked, At::Linked] {
        for (body, seen) in cells {
            // The cells of a linked element list its link filter in none of these: it is not in group 0.
            assert_eq!(export(at, "Unbounded", 4, 1, body), (seen.to_string(), true), "{body}");
        }
    }
}

#[test]
fn a_trigger_that_leaves_the_next_row_the_same_runs_through_no_assumption() {
    let rest = "row10 row20 row30 after30(|Id|Yes)".to_string();
    for body in [
        "",
        "C.Val := 7;",
        "C.Val := 7; C.Modify();",
        "Ins(5);",
        "C.SetRange(Id, 0, 99); C.SetRange(Id);",
    ] {
        assert_eq!(
            export(At::Text, "Unbounded", 3, 1, body),
            (rest.clone(), false),
            "{body}"
        );
    }
}

#[test]
fn the_next_parents_pass_of_an_unlinked_element_starts_with_the_first_key_and_direction() {
    let cells = [
        (
            "Once",
            "C.SetCurrentKey(Val);",
            "row10 after20(|Val|Yes) row10 after20(|Id|Yes)",
        ),
        (
            "Once",
            "C.Ascending(false);",
            "row10 after10(|Id|No) row10 after20(|Id|Yes)",
        ),
        (
            "Once",
            "Ins(5); C.Ascending(false);",
            "row10 after5(|Id|No) row5 after10(|Id|Yes)",
        ),
        (
            "Unbounded",
            "C.SetCurrentKey(Val);",
            "row10 row20 after20(|Val|Yes) row10 row20 row30 after30(|Id|Yes)",
        ),
        (
            "Unbounded",
            "C.Ascending(false);",
            "row10 after10(|Id|No) row10 row20 row30 after30(|Id|Yes)",
        ),
        (
            "Unbounded",
            "Ins(5); C.Ascending(false);",
            "row10 row5 after5(|Id|No) row5 row10 row20 row30 after30(|Id|Yes)",
        ),
    ];
    for (max, body, seen) in cells {
        assert_eq!(
            export(At::Unlinked, max, 3, 2, body),
            (seen.to_string(), true),
            "{max} {body}"
        );
    }
}

/// corpus-pr2583:"REC FG1 R10 Element Row Tests" Break_SetKey (the key set in OnPreXmlItem of one pass), BC 28.5.
#[test]
fn a_key_set_in_on_pre_xml_item_orders_the_rows_of_its_own_pass() {
    let src = source(At::Unlinked, "Unbounded", 3, 2, "").replace(
        "trigger OnAfterGetRecord() begin Move();",
        "trigger OnPreXmlItem() begin if P.Id = 1 then C.SetCurrentKey(Val); end; trigger OnAfterGetRecord() begin Move();",
    );
    let seen = text(run(&src, "Export"));
    assert_eq!(
        seen.trim_end(),
        "row30 row10 row20 after20(|Val|Yes) row10 row20 row30 after30(|Id|Yes)"
    );
}

/// No cell sets the key in OnPreXmlItem of two passes, so that stays refused.
#[test]
fn a_key_set_in_on_pre_xml_item_of_a_second_pass_is_not_measured() {
    for pre in [
        "C.SetCurrentKey(Val);",
        "C.Ascending(false);",
        "C.SetCurrentKey(Val); currXMLport.Break();",
    ] {
        let src = source(At::Unlinked, "Unbounded", 3, 2, "").replace(
            "trigger OnAfterGetRecord() begin Move();",
            &format!("trigger OnPreXmlItem() begin {pre} end; trigger OnAfterGetRecord() begin Move();"),
        );
        let why = match run(&src, "Export") {
            Err(Signal::Unsupported(why)) => why.to_string(),
            other => panic!("{pre}: expected a refusal, got {other:?}"),
        };
        assert!(
            why.contains("a key or direction other than at the first pass"),
            "{pre}: {why}"
        );
    }
}

#[test]
fn a_reset_or_clear_in_a_linked_element_drops_the_link_for_the_rest_of_the_pass() {
    let last = "after130(|Id|Yes) row110 row120 row130 after130(|Id|Yes)";
    for (body, first) in [
        ("C.Reset();", "row10 row20 row30 row110 row120 row130"),
        ("Clear(C);", "row10 row10 row20 row30 row110 row120 row130"),
    ] {
        assert_eq!(
            export(At::Linked, "Unbounded", 3, 2, body),
            (format!("{first} {last}"), true),
            "{body}"
        );
    }
}

/// The rows of a temporary table have a change count of their own, and a row a trigger inserts ahead is read as in a database table
/// (cell `InsAft`).
#[test]
fn a_row_inserted_ahead_into_the_elements_table_is_read() {
    let seen = "row10 row15 row20 row30 after30(|Id|Yes)";
    assert_eq!(
        export(At::Text, "Unbounded", 3, 1, "Ins(15);"),
        (seen.to_string(), true)
    );
    let fill =
        "trigger OnPreXmlItem() begin C.Id := 10; C.Insert(); C.Id := 20; C.Insert(); C.Id := 30; C.Insert(); end;
        trigger OnAfterGetRecord() begin Move();";
    let temporary = |body| {
        source(At::Text, "Unbounded; UseTemporary = true", 0, 1, body)
            .replace("trigger OnAfterGetRecord() begin Move();", fill)
    };
    let ahead = "C.Id := 15; C.Insert(); C.Id := 10; C.Find();";
    assert_eq!(text(run(&temporary(ahead), "Export")).trim_end(), seen);
    assert_eq!(
        text(run(&temporary(""), "Export")).trim_end(),
        "row10 row20 row30 after30(|Id|Yes)"
    );
}

/// Two parents, three unlinked rows, ids 10, 20 and 30. Each trigger writes its name into the trace.
const ELEMENTS: &str = r#"
table 60105 "EB Row" { fields { field(1; Id; Integer) { } field(2; ParentId; Integer) { } field(3; Val; Integer) { } }
    keys { key(PK; Id) { } key(K2; Val) { } } }
table 60106 "EB Par" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
table 2000000026 Integer { fields { field(1; Number; Integer) { } } keys { key(PK; Number) { } } }
table 60107 "EB Blob" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { } } }
codeunit 60108 "EB Log"
{
    SingleInstance = true;
    var Seen: Text;
    procedure Add(T: Text) begin Seen += T + ' '; end;
    procedure Result(): Text begin exit(Seen); end;
   }
xmlport 60109 "EB Port"
{
    Direction = Export; UseRequestPage = false; Encoding = UTF8;
    schema { textelement(R) { @SCHEMA@ } }
    trigger OnPostXmlPort() var L: Codeunit "EB Log"; begin L.Add('post'); end;
}
codeunit 60110 C
{
    procedure Export(): Text
    var B: Record "EB Blob" temporary; N: Record "EB Row"; P: Record "EB Par"; V: Record "EB Row"; Port: Xmlport "EB Port";
        L: Codeunit "EB Log"; OutS: OutStream; I: Integer;
    begin
        @FILL@
        for I := 1 to 2 do begin P.Id := I; P.Insert(); end;
        B.Data.CreateOutStream(OutS);
        Port.SetDestination(OutS);
        @BEFORE@
        Port.Export();
        exit(L.Result());
    end;
}
"#;

const THREE_ROWS: &str = "for I := 1 to 3 do begin N.Id := I * 10; N.Val := 4 - I; N.Insert(); end;";

fn elements(schema: &str, fill: &str, before: &str) -> String {
    let src = ELEMENTS.replace("@SCHEMA@", schema).replace("@FILL@", fill);
    text(run(&src.replace("@BEFORE@", before), "Export"))
        .trim_end()
        .to_string()
}

fn logged(name: &str) -> String {
    format!(
        "textelement({name}) {{ trigger OnBeforePassVariable() var L: Codeunit \"EB Log\"; begin L.Add('{name}'); end; }}"
    )
}

/// corpus-pr2583:"REC FG1 R10 Element Row Tests" Break_NextPass_After_SetKey, BC 28.5.
#[test]
fn a_break_in_on_pre_xml_item_ends_the_content_of_the_parent() {
    // The breaking element, what follows it in P, and the trace of the second parent's followers (cells B_ZeroNT_C, B_OnceT_C and
    // B_FTD_C of the pull request's table; the linked one is B_LinkTTFD_C).
    let field = format!("{FIELD_AFTER} {}", logged("A"));
    for (props, after, seen) in [
        ("MinOccurs = Zero;", logged("A"), "pre pre 10 20 30 A Z post"),
        (
            "MinOccurs = Once; MaxOccurs = Once;",
            logged("A"),
            "pre pre 10 A Z post",
        ),
        (UNBOUNDED, field.clone(), "pre pre 10 20 30 F A Z post"),
        (LINKED, field, "pre pre 10 20 30 F A Z post"),
    ] {
        let port = format!(
            "{} {}",
            below_parent("", &breaking("P.Id = 1", props), &after),
            logged("Z")
        );
        assert_eq!(elements(&port, ROWS_OF_TWO, ""), seen, "{props} {after}");
    }
    let below_root = format!("{} {}", breaking("true", ""), logged("Z"));
    assert_eq!(elements(&below_root, THREE_ROWS, ""), "pre post");
}

const UNBOUNDED: &str = "MinOccurs = Once; MaxOccurs = Unbounded;";
const LINKED: &str = "LinkTable = P; LinkFields = ParentId = field(Id); MinOccurs = Once; MaxOccurs = Unbounded;";
const ROWS_OF_TWO: &str = "for I := 1 to 3 do begin N.Id := I * 10; N.ParentId := 2; N.Val := 4 - I; N.Insert(); end;";
const FIELD_AFTER: &str =
    r#"fieldelement(F; P.Id) { trigger OnBeforePassField() var L: Codeunit "EB Log"; begin L.Add('F'); end; }"#;

/// A table element C with the properties `props` that breaks in OnPreXmlItem when `when` holds.
fn breaking(when: &str, props: &str) -> String {
    format!(
        r#"tableelement(C; "EB Row") {{ {props} fieldelement(I; C.Id) {{ }}
            trigger OnPreXmlItem() var L: Codeunit "EB Log"; begin L.Add('pre'); if {when} then currXMLport.Break(); end;
            trigger OnAfterGetRecord() var L: Codeunit "EB Log"; begin L.Add(Format(C.Id)); end; }}"#
    )
}

fn below_parent(props: &str, element: &str, after: &str) -> String {
    format!(r#"tableelement(P; "EB Par") {{ {props} fieldelement(K; P.Id) {{ }} {element} {after} }}"#)
}

/// One property off a measured cell, so main's answer: the siblings after the Break are passed (issue 12245).
#[test]
fn a_break_in_an_element_no_cell_measured_still_passes_the_siblings() {
    let (cell, a) = (breaking("true", UNBOUNDED), logged("A"));
    let both = "pre A pre A post";
    let integer = cell.replace(r#""EB Row""#, "Integer").replace("C.Id", "C.Number");
    let no_row_trigger = cell.split("trigger OnAfterGetRecord").next().unwrap().to_string() + "}";
    for (parent, element, after, seen) in [
        ("MaxOccurs = Once;", cell.clone(), a.clone(), "pre A post"),
        ("MaxOccurs = Unbounded;", cell.clone(), a.clone(), both),
        ("MinOccurs = Zero;", cell.clone(), a.clone(), both),
        ("", breaking("true", ""), a.clone(), both),
        ("", breaking("true", "LinkTable = P;"), a.clone(), both),
        (
            "",
            breaking("true", &format!("UseTemporary = true; {UNBOUNDED}")),
            a.clone(),
            both,
        ),
        ("", integer, a.clone(), both),
        ("", no_row_trigger, a.clone(), both),
        ("", cell.clone(), format!("textelement(Q) {{ }} {a}"), both),
        ("", cell, format!("fieldelement(Q; P.Id) {{ }} {a}"), both),
    ] {
        let port = below_parent(parent, &element, &after);
        assert_eq!(elements(&port, THREE_ROWS, ""), seen, "{port}");
    }
}

/// A table element C with the properties `props` that logs its key and direction at the start of a pass, and its rows.
fn ordered(props: &str) -> String {
    format!(
        r#"tableelement(C; "EB Row") {{ {props}
            fieldelement(I; C.Id) {{ trigger OnBeforePassField() var L: Codeunit "EB Log"; begin L.Add(Format(C.Id)); end; }}
            trigger OnPreXmlItem() var L: Codeunit "EB Log"; begin L.Add(C.CurrentKey() + ' ' + Format(C.Ascending())); end; }}"#
    )
}

fn linked(view: &str) -> String {
    ordered(&format!(
        "LinkTable = P; LinkFields = ParentId = field(Id); SourceTableView = {view};"
    ))
}

const BY_VAL: &str = "V.SetCurrentKey(Val); Port.SetTableView(V);";
const WHERE: &str = "where(Val = filter(> 1))";

/// One property off a measured cell, so main's answer: the element keeps the key SetTableView left (issue 12245).
#[test]
fn an_order_view_of_an_element_no_cell_measured_keeps_the_key_of_set_table_view() {
    let sibling = format!("{} {}", below_parent("", "", ""), linked("order(descending)"));
    let row_trigger = ordered("SourceTableView = order(descending);").replacen(
        "trigger OnPreXmlItem",
        "trigger OnAfterGetRecord() begin end; trigger OnPreXmlItem",
        1,
    );
    for port in [
        sibling,
        row_trigger,
        ordered(&format!("SourceTableView = order(ascending) {WHERE};")),
        ordered("UseTemporary = true; SourceTableView = order(ascending);"),
        ordered(&format!(
            "UseTemporary = true; SourceTableView = order(descending) {WHERE};"
        )),
        ordered("MaxOccurs = Unbounded; SourceTableView = order(descending);"),
        ordered("SourceTableView = order(descending);") + &logged("A"),
        below_parent("", &linked("order(ascending)"), ""),
        below_parent("MaxOccurs = Unbounded;", &linked("order(descending)"), ""),
    ] {
        let seen = elements(&port, ROWS_OF_TWO, BY_VAL);
        assert!(seen.starts_with("Val"), "{seen}: {port}");
    }
}

/// The `order(..)` rule is an Xml export's: a text format with a SourceTableView is refused before any order is applied.
#[test]
fn an_order_view_in_a_text_format_is_refused() {
    let src = ELEMENTS
        .replace("Encoding = UTF8;", "Format = VariableText;")
        .replace(
            "textelement(R) { @SCHEMA@ }",
            r#"tableelement(C; "EB Row") { SourceTableView = order(descending); fieldelement(I; C.Id) { } }"#,
        )
        .replace("@FILL@", THREE_ROWS)
        .replace("@BEFORE@", "");
    let why = match run(&src, "Export") {
        Err(Signal::Unsupported(why)) => why.to_string(),
        other => panic!("expected a refusal, got {other:?}"),
    };
    assert!(why.contains("a Format other than Xml"), "{why}");
}

/// corpus-pr2583:"REC FG1 R10 Element Row Tests" Linked_DescV_None and the `order(..)` view cells, BC 28.5.
#[test]
fn an_order_without_a_sorting_gives_the_primary_key_over_the_view_of_set_table_view() {
    // Cells V_TopDesc, V_TopAsc, V_TopWhere, V_NoLink, V_LinkFields and V_LinkWhere with SetTableView by Val (KeyVal). The rows'
    // Val is 2, 3 and 1 for each parent.
    let rows =
        "for I := 1 to 6 do begin N.Id := I * 10; N.ParentId := 1 + I div 4; N.Val := 1 + I mod 3; N.Insert(); end;";
    for (port, seen) in [
        (
            ordered("SourceTableView = order(descending);"),
            "Id No 60 50 40 30 20 10 post",
        ),
        (
            ordered("SourceTableView = order(ascending);"),
            "Id Yes 10 20 30 40 50 60 post",
        ),
        (
            ordered(&format!("SourceTableView = order(descending) {WHERE};")),
            "Id No 50 40 20 10 post",
        ),
        (
            below_parent("", &ordered("SourceTableView = order(descending);"), ""),
            "Id No 60 50 40 30 20 10 Id No 60 50 40 30 20 10 post",
        ),
        (
            below_parent("", &linked("order(descending)"), ""),
            "Id No 30 20 10 Id No 60 50 40 post",
        ),
        (
            below_parent("", &linked(&format!("order(descending) {WHERE}")), ""),
            "Id No 20 10 Id No 50 40 post",
        ),
    ] {
        assert_eq!(elements(&port, rows, BY_VAL), seen, "{port}");
    }
}

/// Not measured, so main's refusal: `order(..)` with a WHERE on an element without LinkFields below a table element.
#[test]
fn an_order_view_with_a_filter_of_an_element_without_link_fields_is_refused() {
    for (link, refusal) in [
        ("", "without a sorting"),
        ("LinkTable = P;", "LinkTable without LinkFields"),
    ] {
        let element = ordered(&format!("{link} SourceTableView = order(descending) {WHERE};"));
        let src = ELEMENTS.replace("@SCHEMA@", &below_parent("", &element, ""));
        let src = src.replace("@FILL@", ROWS_OF_TWO).replace("@BEFORE@", BY_VAL);
        match run(&src, "Export") {
            Err(Signal::Unsupported(why)) => assert!(why.to_string().contains(refusal), "{why}"),
            other => panic!("expected a refusal, got {other:?}"),
        }
    }
}
