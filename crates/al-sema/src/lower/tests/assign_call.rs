//! `X.M := v` of a builtin method (al-runner issue 9465, `check/assign_call.rs`): a measured form lowers to exactly what
//! the call statement `X.M(v)` lowers to, every other form stays refused.
use super::*;

const OBJECTS: &str = "
table 50100 T { fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } } keys { key(PK; Id) { } } }
table 50101 Own { fields { field(1; Id; Integer) { } } procedure FindSet(Value: Boolean) begin end; }
codeunit 50101 Runner { TableNo = T; trigger OnRun() begin end; }
codeunit 50102 Sub { EventSubscriberInstance = Manual; }
";
const VARS: &str = "Row: Record T; Temp: Record T temporary; Rows: array[2] of Record T; OwnRow: Record Own;
    RR: RecordRef; FR: FieldRef; Info: ErrorInfo; Txt: Text; Short: Text[10]; Cod: Code[10]; Separators: List of [Text];
    Chars: List of [Char]; Run1: Codeunit Runner; Sub1: Codeunit Sub; B: TextBuilder; Doc: XmlDocument; E: XmlElement;
    N: Integer; Flag: Boolean; V: Variant; G: Guid; Why: Label 'why';";

fn routine(ws: &Workspace, l: &Lowered, object: &str, name: &str) -> String {
    let at = ws.objects.iter().position(|o| o.name.as_str() == object).unwrap();
    let r = l.program.objects[at]
        .routines
        .iter()
        .position(|r| r.name == name)
        .unwrap();
    match l.unsupported[at][r].as_slice() {
        [] => format!("{:?}", l.program.objects[at].routines[r].body),
        why => format!("REFUSED {why:?}"),
    }
}

/// `statement` as the only statement of a codeunit's procedure.
fn in_codeunit(statement: &str) -> String {
    let (ws, l) = lower_src(&format!(
        "{OBJECTS} codeunit 50100 C {{ var GlobalRow: Record T; procedure P(var ByVar: Record T; ByValue: Integer) var {VARS} begin {statement}; end; }}"
    ));
    routine(&ws, &l, "C", "P")
}

/// `statement` as the only statement of a trigger of a page, or of a page extension.
fn in_page(kind: &str, statement: &str, own: &str) -> String {
    let source_table = if kind == PAGE { "SourceTable = T;" } else { "" };
    let (ws, l) = lower_src(&format!(
        "{OBJECTS} page 50100 Base {{ SourceTable = T; }}
         {kind} {{ {source_table} trigger OnOpenPage() var V: Variant; Run1: Codeunit Runner; begin {statement}; end; {own} }}"
    ));
    routine(&ws, &l, "P", "OnOpenPage")
}

const PAGE: &str = "page 50101 P";
const PAGE_EXTENSION: &str = "pageextension 50101 P extends Base";

#[test]
fn a_measured_assignment_lowers_as_the_call_statement() {
    for (target, value) in [
        ("Row.Get", "2"),
        ("Row.Get", "ByValue"),
        ("Row.Get", "'Q'"),
        ("Row.Get", "Cod"),
        ("ByVar.Get", "Row.Id"),
        ("GlobalRow.Get", "2"),
        ("Temp.Get", "2"),
        ("Row.FindSet", "true"),
        ("ByVar.FindSet", "Flag"),
        ("FR.FieldError", "'must be probed'"),
        ("FR.FieldError", "Txt"),
        ("FR.FieldError", "Info"),
        ("Txt.Split", "','"),
        ("Txt.Split", "Short"),
        ("Txt.Split", "Separators"),
        ("Cod.Split", "','"),
        ("B.Capacity", "200"),
        ("B.Length", "2"),
        ("Doc.GetRoot", "E"),
        ("Run1.Run", "Row"),
        ("Run1.Run", "ByVar"),
        ("Session.BindSubscription", "Sub1"),
        ("Session.UnbindSubscription", "Sub1"),
        ("BindSubscription", "Sub1"),
        ("UnbindSubscription", "Sub1"),
    ] {
        let call = in_codeunit(&format!("{target}({value})"));
        assert!(call.contains("Builtin"), "{target}({value}): {call}");
        assert_eq!(
            in_codeunit(&format!("{target} := {value}")),
            call,
            "{target} := {value}"
        );
    }
    for (kind, target) in [(PAGE, "CurrPage.Update"), (PAGE, "Update")] {
        for value in ["true", "false"] {
            let call = in_page(kind, &format!("{target}({value})"), "");
            assert!(call.contains("Builtin"), "{target}({value}): {call}");
            assert_eq!(
                in_page(kind, &format!("{target} := {value}"), ""),
                call,
                "{target} := {value}"
            );
        }
    }
}

/// `Rec` and `xRec` of the object's code and `CurrPage.Update` of a page extension wait for corpus PR 2737.
#[test]
fn an_assignment_of_the_objects_own_record_is_the_call_and_flagged() {
    for (kind, target, value) in [
        (PAGE, "Rec.Get", "2"),
        (PAGE, "Rec.FindSet", "true"),
        (PAGE, "xRec.Get", "2"),
        (PAGE, "Run1.Run", "Rec"),
        (PAGE_EXTENSION, "CurrPage.Update", "true"),
        (PAGE_EXTENSION, "CurrPage.Update", "false"),
    ] {
        let call = in_page(kind, &format!("{target}({value})"), "");
        assert!(call.contains("Builtin") && !call.contains("Assume"), "{call}");
        let assigned = in_page(kind, &format!("{target} := {value}"), "");
        assert_eq!(
            assigned.replace("Assume(BuiltinAssignOwnRecord), ", ""),
            call,
            "{target} := {value}"
        );
        assert_ne!(assigned, call, "{target} := {value} is not flagged");
    }
}

#[test]
fn a_form_the_corpus_does_not_measure_stays_refused() {
    for statement in [
        // Another type of the right side.
        "Row.Get := Row.RecordId()",
        "Row.Get := G",
        "Row.Get := V",
        "Row.FindSet := V",
        "FR.FieldError := Why",
        "FR.FieldError := Cod",
        "Txt.Split := Chars",
        // No variable where the call takes one.
        "Run1.Run := Rows[1]",
        "Run1.Run := (Row)",
        // A record of another table than TableNo, a codeunit without TableNo.
        "Run1.Run := OwnRow",
        "Sub1.Run := Row",
        // Another receiver.
        "Rows[1].Get := 2",
        "RR.FindSet := true",
        "Why.Split := ','",
        "OwnRow.FindSet := true",
        // Another method.
        "Row.Insert := true",
        "Row.FindFirst := true",
        // The bare name, supplied by a `with` statement.
        "with Row do FindSet := true",
    ] {
        let out = in_codeunit(statement);
        assert!(
            out.starts_with("REFUSED") && out.contains("is not assignable"),
            "{statement}: {out}"
        );
    }
    for (kind, statement, own) in [
        (PAGE_EXTENSION, "Update := true", ""),
        (PAGE_EXTENSION, "Rec.Get := 2", ""),
        (PAGE_EXTENSION, "Run1.Run := Rec", ""),
        (PAGE, "xRec.FindSet := true", ""),
        (PAGE, "Run1.Run := xRec", ""),
        (PAGE, "CurrPage.Update := V", ""),
    ] {
        let out = in_page(kind, statement, own);
        assert!(
            out.starts_with("REFUSED") && out.contains("is not assignable"),
            "{statement}: {out}"
        );
    }
    // The page's own procedure of the name takes the bare name.
    let own = "local procedure Update(Value: Boolean) begin end;";
    let out = in_page(PAGE, "Update := true", own);
    assert_eq!(out, in_page(PAGE, "Update(true)", own));
    assert!(!out.contains("Page.Update"), "{out}");
}

/// A report's data item and an XMLport's elements are globals of the object that no `var` section declares.
#[test]
fn an_implicit_variable_of_a_report_or_xmlport_stays_refused() {
    let report = "report 50100 P { dataset { dataitem(Item; T) { } }";
    let xmlport = "xmlport 50100 P { schema { textelement(Root) { tableelement(Item; T) { } } }";
    for (object, statement, served) in [
        (report, "Item.Get := 2", false),
        (report, "Item.FindSet := true", false),
        (report, "Run1.Run := Item", false),
        (report, "Own.Get := 2", true),
        (report, "Run1.Run := Own", true),
        (xmlport, "Item.Get := 2", false),
        (xmlport, "Root.Split := ','", false),
        (xmlport, "Own.Get := 2", true),
    ] {
        let (ws, l) = lower_src(&format!(
            "{OBJECTS} {object} var Own: Record T; Run1: Codeunit Runner; procedure Q() begin {statement}; end; }}"
        ));
        let out = routine(&ws, &l, "P", "Q");
        assert_eq!(!out.starts_with("REFUSED"), served, "{statement}: {out}");
        assert!(served || out.contains("is not assignable"), "{statement}: {out}");
    }
}

/// The diagnostics of `statement` in a codeunit's procedure, without their places.
fn diagnostics(statement: &str) -> Vec<String> {
    let src = format!("{OBJECTS} codeunit 50100 C {{ procedure P() var {VARS} begin {statement}; end; }}");
    let app = AppSource {
        id: "a".into(),
        name: "a".into(),
        dependencies: vec![],
        files: vec![("f.al".to_string(), src)],
    };
    let ws = Workspace::load(vec![app], &Default::default());
    let members = crate::members::build(&ws);
    let checked = crate::check::check(&ws, &members, &al_builtins::catalog::Catalog::load());
    checked
        .diagnostics
        .iter()
        .map(|d| format!("{} {}", d.code, d.message))
        .collect()
}

#[test]
fn an_assignment_reports_what_the_call_reports_and_once() {
    for (target, value) in [
        ("Row.Get", "Missing"),
        ("Row.Get", "Row.Missing"),
        ("Row.FindSet", "Missing"),
        ("Run1.Run", "OwnRow"),
        ("Run1.Run", "Row"),
        ("BindSubscription", "Run1"),
    ] {
        assert_eq!(
            diagnostics(&format!("{target} := {value}")),
            diagnostics(&format!("{target}({value})")),
            "{target} := {value}"
        );
    }
}
