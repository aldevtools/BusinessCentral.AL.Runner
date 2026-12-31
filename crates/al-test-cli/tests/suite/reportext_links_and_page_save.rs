//! Report extensions: the item a DataItemLinkReference may name, the extensions a save from the request page's handler runs, and
//! the order where an app that does not extend the report stands between two that do (al-runner issue 10582; measured on a local
//! BC with standalone apps, corpus pull request 3054).

use crate::reportext_xapp_order::{Hits, run_marked};
use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

type Apps<'a> = &'a [(&'a str, &'a [usize])];

fn marked(apps: Apps) -> (Vec<(String, Outcome)>, Hits) {
    let names: Vec<String> = (0..apps.len()).map(|i| format!("app{i}")).collect();
    run_marked(apps, &names)
}

fn passes_with(apps: Apps, expected: &[Assumption], what: &str) {
    let (outcomes, hits) = marked(apps);
    assert!(matches!(&outcomes[..], [(_, Outcome::Pass)]), "{what}: {outcomes:?}");
    let ids: Vec<Assumption> = hits.into_iter().flat_map(|(_, ids)| ids).collect();
    for id in expected {
        assert!(ids.contains(id), "{what}: {ids:?}");
    }
    if expected.is_empty() {
        assert!(ids.is_empty(), "{what}: {ids:?}");
    }
    let layouts = Assumption::ReportExtensionLayoutProperties;
    assert_eq!(ids.contains(&layouts), expected.contains(&layouts), "{what}: {ids:?}");
}

const BASE: &str = r#"
table 62800 "LS Doc" { fields { field(1; No; Integer) { } field(2; HeadNo; Integer) { } } keys { key(PK; No) { } } }
codeunit 62801 "LS Log"
{
    SingleInstance = true;
    var L: Text;
    procedure Add(E: Text) begin L += E + ';'; end;
    procedure Take() T: Text begin T := L; L := ''; end;
}
report 62802 "LS Report"
{
    ProcessingOnly = PROCESSING;
    dataset
    {
        dataitem(Root; "LS Doc")
        {
            DataItemTableView = where(HeadNo = const(0));
            column(RootNo; No) { }
            dataitem(Mid; "LS Doc")
            {
                DataItemLink = HeadNo = field(No);
                dataitem(Par; "LS Doc")
                {
                    DataItemLink = HeadNo = field(No);
                    dataitem(Anchor; "LS Doc") { DataItemLink = HeadNo = field(No); trigger OnAfterGetRecord() var Log: Codeunit "LS Log"; begin Log.Add('anchor'); end; }
                }
            }
        }
    }
    requestpage { }
}
"#;

fn base() -> String {
    BASE.replace("PROCESSING", "true")
}

fn item(name: &str, reference: &str, nested: &str) -> String {
    format!(
        r#"dataitem({name}; "LS Doc") {{ DataItemLinkReference = {reference}; DataItemLink = HeadNo = field(No);
            trigger OnAfterGetRecord() var Log: Codeunit "LS Log"; begin Log.Add('{name}=' + Format({name}.No)); end; {nested} }}"#
    )
}

fn link_test(expected: &str) -> String {
    format!(
        r#"
codeunit 62890 T
{{
    Subtype = Test;
    local procedure Doc(No: Integer; HeadNo: Integer) var D: Record "LS Doc"; begin D.No := No; D.HeadNo := HeadNo; D.Insert(); end;
    [Test] procedure Run()
    var Log: Codeunit "LS Log"; Rep: Report "LS Report"; Got: Text;
    begin
        Doc(1, 0); Doc(11, 1); Doc(111, 11); Doc(1111, 111); Doc(11111, 1111);
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Got := Log.Take();
        if Got <> '{expected}' then Error('trace: %1', Got);
    end;
}}"#
    )
}

/// An added item links to its parent or to any item of the report above it, at each place and nested in an item of its own
/// (cells B1_LinkNoForeignItem and B2 of the local BC run: each item has the rows of the record its reference names).
#[test]
fn an_added_item_links_to_any_item_it_stands_in() {
    let apps = |block: &str, trace: &str, flagged: bool| {
        let source = format!(
            "{} reportextension 62810 E extends \"LS Report\" {{ dataset {{ {block} }} }}",
            base()
        );
        let test = link_test(trace);
        let expected: &[Assumption] = if flagged {
            &[Assumption::ReportDependencySiblingItems]
        } else {
            &[]
        };
        passes_with(&[(&source, &[]), (&test, &[0])], expected, block);
    };
    for (reference, no) in [("Par", 1111), ("Mid", 111), ("Root", 11)] {
        let one = item("X", reference, "");
        apps(&format!("addfirst(Par) {{ {one} }}"), &format!("X={no};anchor;"), true);
        apps(&format!("addlast(Par) {{ {one} }}"), &format!("anchor;X={no};"), true);
        // The pin has this place with a reference to the parent (corpus:reportextension:"RPT Parent Link Extension").
        apps(
            &format!("addbefore(Anchor) {{ {one} }}"),
            &format!("X={no};anchor;"),
            reference != "Par",
        );
        apps(
            &format!("addafter(Anchor) {{ {one} }}"),
            &format!("anchor;X={no};"),
            true,
        );
        let nested = item("Own", "Par", &one);
        apps(
            &format!("addlast(Par) {{ {nested} }}"),
            &format!("anchor;Own=1111;X={no};"),
            true,
        );
    }
    let own = item("Own", "Par", &item("X", "Own", ""));
    apps(&format!("addlast(Par) {{ {own} }}"), "anchor;Own=1111;X=11111;", true);
}

/// A consumer nests an item in an item of an extension of its own app and names that item (cell C5_LinkOwnerLower).
#[test]
fn an_item_added_last_in_another_extensions_item_links_to_it() {
    let source = format!(
        r#"{} reportextension 62810 Owner extends "LS Report" {{ dataset {{ addlast(Par) {{ {} }} }} }}
        reportextension 62811 Consumer extends "LS Report" {{ dataset {{ addlast(Itm) {{ {} }} }} }}"#,
        base(),
        item("Itm", "Par", ""),
        item("Sub", "Itm", "")
    );
    let test = link_test("anchor;Itm=1111;Sub=11111;");
    passes_with(
        &[(&source, &[]), (&test, &[0])],
        &[Assumption::ReportDependencySiblingItems],
        "same app",
    );
}

/// The links to items above keep their rows in an extension that also places items by another extension's item (cell B2).
#[test]
fn a_consumer_of_another_extensions_item_links_above_its_parent() {
    let source = format!(
        r#"{} reportextension 62810 Owner extends "LS Report" {{ dataset {{ addlast(Par) {{ {} }} }} }}
        reportextension 62811 Consumer extends "LS Report" {{ dataset {{ addafter(Itm) {{ {} }} addlast(Par) {{ {} }} }} }}"#,
        base(),
        item("Itm", "Par", ""),
        item("Y", "Root", ""),
        item("X", "Mid", "")
    );
    let test = link_test("anchor;Itm=1111;Y=11;X=111;");
    passes_with(
        &[(&source, &[]), (&test, &[0])],
        &[Assumption::ReportDependencySiblingItems],
        "B2",
    );
}

/// An extension cannot name the item of a same-app extension with a higher object id: BC rejects it (AL0699).
#[test]
fn an_item_of_an_extension_with_a_higher_object_id_is_refused() {
    for block in ["addafter(Itm)", "addlast(Itm)", "modify(Itm)"] {
        let body = if block.starts_with("modify") {
            "trigger OnAfterAfterGetRecord() begin end;".to_string()
        } else {
            item("Sub", "Itm", "")
        };
        let source = format!(
            r#"{} reportextension 62811 Owner extends "LS Report" {{ dataset {{ addlast(Par) {{ {} }} }} }}
            reportextension 62810 Consumer extends "LS Report" {{ dataset {{ {block} {{ {body} }} }} }}"#,
            base(),
            item("Itm", "Par", "")
        );
        let test = link_test("anchor;");
        let (outcomes, _) = marked(&[(&source, &[]), (&test, &[0])]);
        assert!(
            matches!(&outcomes[..], [(_, Outcome::NotRun(why))] if why.contains("AL0699")),
            "{block}: {outcomes:?}"
        );
    }
}

/// An extension of the report with a column, an item and a trigger, with a `requestpage` section or without one.
fn saved(id: u32, tag: &str, page: bool) -> String {
    let section = if page {
        format!(
            r#"requestpage {{ trigger OnOpenPage() var Log: Codeunit "LS Log"; begin Log.Add('open{tag}'); end; }}"#
        )
    } else {
        String::new()
    };
    format!(
        r#"reportextension {id} "LS Ext {tag}" extends "LS Report"
        {{
            dataset
            {{
                add(Root) {{ column(C{tag}; 7) {{ }} }}
                addlast(Root) {{ dataitem(I{tag}; "LS Doc") {{ DataItemTableView = where(No = const(1)); column(N{tag}; No) {{ }}
                    trigger OnAfterGetRecord() var Log: Codeunit "LS Log"; begin Log.Add('i{tag}'); end; }} }}
            }}
            {section}
            trigger OnPreReport() var Log: Codeunit "LS Log"; begin Log.Add('pre{tag}'); end;
        }}"#
    )
}

fn save_test(expected: &str, columns: &[&str]) -> String {
    let checks: String = columns
        .iter()
        .map(|c| format!("if not Xml.Contains('{c}') then Error('no {c}: %1', Xml); "))
        .collect();
    format!(
        r#"
codeunit 62890 T
{{
    Subtype = Test;
    [Test] [HandlerFunctions('Page')] procedure Run()
    var D: Record "LS Doc"; Log: Codeunit "LS Log"; Rep: Report "LS Report"; Got: Text; Xml: Text; Line: Text; F: File; S: InStream;
    begin
        D.No := 1; D.Insert(); Commit();
        Rep.RunModal();
        Got := Log.Take();
        if Got <> '{expected}' then Error('trace: %1', Got);
        F.Open(TemporaryPath() + 'ls-data.xml');
        F.CreateInStream(S);
        while not S.EOS() do begin S.ReadText(Line); Xml += Line; end;
        F.Close();
        {checks}
    end;
    [RequestPageHandler] procedure Page(var RequestPage: TestRequestPage "LS Report")
    begin
        RequestPage.SaveAsXml(TemporaryPath() + 'ls-params.xml', TemporaryPath() + 'ls-data.xml');
    end;
}}"#
    )
}

/// SaveAsXml of the request page's handler runs every extension of the report, in the report's order, whether it has a
/// `requestpage` section or not (cells A_* of the local BC run). An extension on the page alone does not need that assumption.
#[test]
fn a_save_from_the_request_page_runs_every_extension() {
    let base = BASE.replace("PROCESSING", "false");
    let both = &["CA", "CB", "NA", "NB"];
    // (page section of A, of B, the ids of A and B, the trace); B depends on A.
    for (a_page, b_page, a_id, b_id, trace) in [
        (false, false, 62820, 62821, "preA;preB;iA;iB;"),
        (false, false, 62821, 62820, "preA;preB;iA;iB;"),
        (true, false, 62820, 62821, "openA;preA;preB;iA;iB;"),
        (true, false, 62821, 62820, "openA;preA;preB;iA;iB;"),
        (false, true, 62820, 62821, "openB;preA;preB;iA;iB;"),
        (false, true, 62821, 62820, "openB;preA;preB;iA;iB;"),
    ] {
        let (a, b) = (saved(a_id, "A", a_page), saved(b_id, "B", b_page));
        let test = save_test(trace, both);
        passes_with(
            &[(&base, &[]), (&a, &[0]), (&b, &[0, 1]), (&test, &[0, 1, 2])],
            &[Assumption::ReportExtensionLayoutProperties],
            &format!("{a_page} {b_page} {a_id} {b_id}"),
        );
    }
    for (page, trace, assumed) in [
        (false, "preA;iA;", &[Assumption::ReportExtensionLayoutProperties][..]),
        (true, "openA;preA;iA;", &[Assumption::RpextRequestPageSteps][..]),
    ] {
        let a = saved(62820, "A", page);
        let test = save_test(trace, &["CA", "NA"]);
        passes_with(
            &[(&base, &[]), (&a, &[0]), (&test, &[0, 1])],
            assumed,
            &format!("one {page}"),
        );
    }
}

fn pre(id: u32, tag: &str) -> String {
    format!(
        r#"reportextension {id} "LS Ext {tag}" extends "LS Report" {{ trigger OnPreReport() var Log: Codeunit "LS Log"; begin Log.Add('{tag}'); end; }}"#
    )
}

const NOTHING: &str = "codeunit ID \"LS Between ID\" { }";

fn between(id: u32) -> String {
    NOTHING.replace("ID", &id.to_string())
}

/// `D` extends the report and depends on `A` and `B` through apps that do not: the two keep the order in which D's dependencies
/// lead to them, wherever D sorts (cells D1, D2 and D5). The app ids are `app0`, `app1` and so on, by place in the list.
#[test]
fn an_app_between_a_dependent_and_its_dependencies_decides_their_order() {
    let base = base();
    let (a, b, d, x, y) = (
        pre(62831, "a"),
        pre(62830, "b"),
        pre(62832, "d"),
        between(62841),
        between(62842),
    );
    // app1 = Y, app2 = B, app3 = A, app4 = X, app5 = D: Y sorts first.
    let b_first = link_test("b;a;d;anchor;");
    passes_with(
        &[
            (&base, &[]),
            (&y, &[2]),
            (&b, &[0]),
            (&a, &[0]),
            (&x, &[3]),
            (&d, &[0, 1, 2, 3, 4]),
            (&b_first, &[0, 1, 2, 3, 4, 5]),
        ],
        &[Assumption::ReportExtIndependentAppOrder],
        "Y first",
    );
    // app1 = X, app2 = B, app3 = A, app4 = Y, app5 = D: X sorts first, B before A, D last (D5).
    let a_first = link_test("a;b;d;anchor;");
    passes_with(
        &[
            (&base, &[]),
            (&x, &[3]),
            (&b, &[0]),
            (&a, &[0]),
            (&y, &[2]),
            (&d, &[0, 1, 4]),
            (&a_first, &[0, 1, 2, 3, 4, 5]),
        ],
        &[Assumption::ReportExtIndependentAppOrder],
        "X first",
    );
    // A fourth extending app without a path, after D by app id (corpus pull request 3054, BC cell K02).
    let c = pre(62833, "c");
    let c_last = link_test("a;b;d;c;anchor;");
    passes_with(
        &[
            (&base, &[]),
            (&x, &[3]),
            (&b, &[0]),
            (&a, &[0]),
            (&y, &[2]),
            (&d, &[0, 1, 4]),
            (&c, &[0]),
            (&c_last, &[0, 1, 2, 3, 4, 5, 6]),
        ],
        &[Assumption::ReportExtIndependentAppOrder],
        "a fourth extending app",
    );
}
