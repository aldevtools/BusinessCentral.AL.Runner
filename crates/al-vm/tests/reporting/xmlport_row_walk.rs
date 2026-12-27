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
    let rows = |pre: &str| {
        format!(
            r#"tableelement(C; "EB Row") {{ fieldelement(I; C.Id) {{ }}
                trigger OnPreXmlItem() var L: Codeunit "EB Log"; begin L.Add('pre'); {pre} end;
                trigger OnAfterGetRecord() var L: Codeunit "EB Log"; begin L.Add(Format(C.Id)); end; }}"#
        )
    };
    let nested = format!(
        r#"tableelement(P; "EB Par") {{ fieldelement(K; P.Id) {{ }} {} {} }} {}"#,
        rows("if P.Id = 1 then currXMLport.Break();"),
        logged("A"),
        logged("Z")
    );
    assert_eq!(elements(&nested, THREE_ROWS, ""), "pre pre 10 20 30 A Z post");
    let below_root = format!("{} {}", rows("currXMLport.Break();"), logged("Z"));
    assert_eq!(elements(&below_root, THREE_ROWS, ""), "pre post");
}

/// Not measured, so main's answer: after a Break in OnPreXmlItem of a linked element, a temporary one or one over the Integer
/// table, the siblings are passed (issue 12245).
#[test]
fn a_break_in_a_linked_temporary_or_integer_element_still_passes_the_siblings() {
    for (element, fields) in [
        (r#"tableelement(C; "EB Row") { LinkTable = P;"#, "C.Id"),
        (r#"tableelement(C; "EB Row") { UseTemporary = true;"#, "C.Id"),
        ("tableelement(C; Integer) {", "C.Number"),
    ] {
        let nested = format!(
            r#"tableelement(P; "EB Par") {{ fieldelement(K; P.Id) {{ }} {element} fieldelement(I; {fields}) {{ }}
                trigger OnPreXmlItem() var L: Codeunit "EB Log"; begin L.Add('pre'); currXMLport.Break(); end; }} {} }}"#,
            logged("A")
        );
        assert_eq!(elements(&nested, THREE_ROWS, ""), "pre A pre A post", "{element}");
    }
}

/// Not measured, so main's answer: an element linked to the one before it keeps the key SetTableView left.
#[test]
fn an_order_view_of_a_sibling_linked_element_keeps_the_key_of_set_table_view() {
    let schema = r#"tableelement(P; "EB Par") { fieldelement(K; P.Id) { } }
        tableelement(C; "EB Row") { LinkTable = P; LinkFields = ParentId = field(Id); SourceTableView = order(descending);
        fieldelement(I; C.Id) { }
        trigger OnPreXmlItem() var L: Codeunit "EB Log"; begin L.Add(C.CurrentKey()); end; }"#;
    let rows = "for I := 1 to 3 do begin N.Id := I * 10; N.ParentId := 2; N.Val := 4 - I; N.Insert(); end;";
    let seen = elements(schema, rows, "V.SetCurrentKey(Val); Port.SetTableView(V);");
    assert!(seen.starts_with("Val"), "{seen}");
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
    let schema = r#"tableelement(C; "EB Row") { SourceTableView = order(descending); fieldelement(I; C.Id) { }
        trigger OnPreXmlItem() var L: Codeunit "EB Log"; begin L.Add(C.CurrentKey() + ' ' + Format(C.Ascending())); end;
        trigger OnAfterGetRecord() var L: Codeunit "EB Log"; begin L.Add(Format(C.Id)); end; }"#;
    assert_eq!(
        elements(schema, THREE_ROWS, "V.SetCurrentKey(Val); Port.SetTableView(V);"),
        "Id No 30 20 10 post"
    );
}
