//! Runner pull request 12230: a missing id (AL0114), an enum value without a number (AL0114 and AL0104) and a trigger
//! its place does not have (AL0162, the AL0104 and AL0198 pair, AL0612), next to an error at which the compiler stops
//! reading. Each source is one cell compiled alone with the AL compilers of the 27 series to the 30 series, which agree
//! on the codes and positions below; "not judged" marks a shape for which only the absence of the new checks is kept.
//! The corpus holds one declaration per place and no combination (must-not-compile 5500-5522), so a bump that pins
//! those cases leaves these tests.

use super::*;

/// Each diagnostic of `src` in the order given, as `line:column code`.
fn found_for(major: u16, src: &str) -> Vec<String> {
    let mut ws = load(&[src]);
    ws.set_bc_major(Some(major));
    let members = crate::members::build(&ws);
    crate::check::check(&ws, &members, &Catalog::load())
        .diagnostics
        .iter()
        .map(|d| {
            let before = &src[..d.offset];
            let column = before.len() - before.rfind('\n').map_or(0, |i| i + 1) + 1;
            format!("{}:{column} {}", before.matches('\n').count() + 1, d.code)
        })
        .collect()
}

/// [`found_for`] where every major gives the same.
fn found(src: &str) -> Vec<String> {
    let all = [27, 28, 29].map(|major| found_for(major, src));
    assert!(all.iter().all(|f| *f == all[0]), "{all:?}");
    all[0].clone()
}

const NOTHING: &[&str] = &[];

// The id slot is the word after the keyword: the number of the target is no id, and a number too large for an id is one.
#[test]
fn only_the_slot_after_the_keyword_is_an_id() {
    let page = "page 50001 P { layout { area(Content) { } } }\n";
    assert_eq!(
        found(&format!("{page}pageextension X extends 50001 {{ }}")),
        ["2:15 AL0114"]
    );
    assert_eq!(
        found(&format!("{page}pageextension X extends P {{ }}")),
        ["2:15 AL0114"]
    );
    assert_eq!(
        found(&format!("{page}pageextension 50002 X extends 50001 {{ }}")),
        NOTHING
    );
    assert_eq!(found("codeunit \"50110\" { }"), ["1:10 AL0114"]);
    assert_eq!(
        found(
            "enum E implements I { value(0; A) { Implementation = I = C; } }\ninterface I { }\ncodeunit 50000 C implements I { }"
        ),
        ["1:6 AL0114"]
    );
    // The compiler gives AL0103 at the number, which is another rule's.
    let too_large = found("codeunit 99999999999999999999 X { }");
    assert!(!too_large.contains(&"1:10 AL0114".to_string()), "{too_large:?}");
}

// A quoted name is compared with its quotes, and `Variable::Event` is no name.
#[test]
fn a_quoted_trigger_name_is_no_trigger_of_the_list() {
    let codeunit = |name: &str| {
        found(&format!(
            "codeunit 50010 X\n{{\n    trigger {name}()\n    begin\n    end;\n}}"
        ))
    };
    assert_eq!(codeunit("\"OnRun\""), ["3:13 AL0162"]);
    assert_eq!(codeunit("\"Timer::Elapsed\""), ["3:13 AL0162"]);
    assert_eq!(codeunit("onrun"), NOTHING);
    assert_eq!(codeunit("OnInsert"), ["3:13 AL0162"]);
}

const T: &str = "    trigger OnFoo() begin end;\n";

fn enumeration(members: &str) -> String {
    format!("enum 50010 X\n{{\n{members}}}")
}

// An enum ends at its first member out of place, a property or a trigger: one pair, and nothing after it.
#[test]
fn an_enum_ends_at_the_first_member_out_of_place() {
    let late = "    Extensible = true;\n";
    let good = "    value(0; A) { }\n";
    let bare = "    value(B) { }\n";
    let pair = |line: usize| vec![format!("{line}:5 AL0104"), format!("{line}:5 AL0198")];
    // A property before every value is in place, so the trigger ends the enum.
    assert_eq!(found(&enumeration(&format!("{late}{T}"))), pair(4));
    assert_eq!(found(&enumeration(&format!("{T}{late}"))), pair(3));
    assert_eq!(found(&enumeration(&format!("{good}{late}{T}{bare}"))), pair(4));
    assert_eq!(found(&enumeration(&format!("{T}{good}{bare}"))), pair(3));
    let before = [vec!["3:11 AL0114".to_string(), "3:11 AL0104".to_string()], pair(4)].concat();
    assert_eq!(found(&enumeration(&format!("{bare}{T}{bare}"))), before);
}

// A trigger is judged up to the member at which the compiler stops reading the object, and none after it.
#[test]
fn a_trigger_after_the_end_of_the_object_is_not_judged() {
    let page = |members: &str| format!("page 50010 X\n{{\n    layout {{ area(Content) {{ }} }}\n{members}}}");
    let late = "    Caption = 'x';\n";
    assert_eq!(
        found(&page(&format!("{T}{late}"))),
        ["4:13 AL0162", "5:5 AL0104", "5:5 AL0198"]
    );
    assert_eq!(
        found(&page(&format!("    actions {{ }}\n{late}{T}"))),
        ["5:5 AL0104", "5:5 AL0198"]
    );
    let both = page(&format!("{T}    actions {{ }}\n    trigger OnBar() begin end;\n"));
    assert_eq!(found_for(28, &both), ["4:13 AL0162", "5:5 AL0104", "5:5 AL0198"]);
    assert_eq!(found_for(29, &both), ["4:13 AL0162", "5:5 AL0926"]);
}

// A section out of its place in a request page skips the rest of that page, from the 29 series on, and not the report.
#[test]
fn a_misplaced_section_skips_only_the_body_it_lies_in() {
    let src = "report 50010 X\n{\n    dataset { }\n    requestpage\n    {\n        actions { }\n        layout { }\n        \
               trigger OnFoo() begin end;\n    }\n    trigger OnBar() begin end;\n}";
    assert_eq!(found_for(28, src), ["7:9 AL0104", "7:9 AL0198"]);
    assert_eq!(found_for(29, src), ["7:9 AL0926", "10:13 AL0162"]);
}

// An enum value by its name alone, bare or quoted, and one with an empty slot.
#[test]
fn an_enum_value_without_a_number() {
    let value = |args: &str| {
        found(&enumeration(&format!(
            "    value({args}) {{ }}\n    value(9; Z) {{ }}\n"
        )))
    };
    assert_eq!(value("A"), ["3:11 AL0114", "3:11 AL0104"]);
    assert_eq!(value("\"A B\""), ["3:11 AL0114", "3:11 AL0104"]);
    assert_eq!(value("\"5\""), ["3:11 AL0114", "3:11 AL0104"]);
    assert_eq!(value("; A"), ["3:11 AL0114"]);
    assert_eq!(value("; \"A B\""), ["3:11 AL0114"]);
    assert_eq!(value("0; A"), NOTHING);
}

// AL0612 is an error of a later stage: at the name of a trigger with a body, and gone with an error of the first stage.
#[test]
fn an_interface_trigger() {
    let interface = |member: &str| format!("interface X\n{{\n    {member}\n}}\n");
    assert_eq!(found(&interface("trigger Foo() begin end;")), ["3:13 AL0612"]);
    assert_eq!(found(&interface("trigger \"OnRun\"() begin end;")), ["3:13 AL0612"]);
    let other = "codeunit 50011 C\n{\n    trigger OnFoo() begin end;\n}";
    assert_eq!(
        found(&format!("{}{other}", interface("trigger Foo() begin end;"))),
        ["7:13 AL0162"]
    );
    let without_id = "codeunit C { }";
    assert_eq!(
        found(&format!("{}{without_id}", interface("trigger Foo() begin end;"))),
        ["5:10 AL0114"]
    );
}

// Not judged: the shapes in which the compiler gives other errors at a trigger, too or instead.
#[test]
fn shapes_that_no_check_serves_give_none_of_the_new_errors() {
    let new = |src: &str| -> Vec<String> {
        let judged = ["AL0104", "AL0114", "AL0162", "AL0198", "AL0612"];
        let mut all = found(src);
        all.retain(|f| judged.iter().any(|code| f.ends_with(code)));
        all
    };
    // An interface trigger with a var section (AL0584), with an attribute (AL0187), of a variable's event (AL0461),
    // without a body (AL0104 at the next word), and next to a procedure with a body (AL0585).
    for member in [
        "trigger Foo() var I: Integer; begin end;",
        "[Obsolete('x')] trigger Foo() begin end;",
        "trigger Foo::Bar() begin end;",
        "trigger Foo();",
        "procedure M() begin end; trigger Foo() begin end;",
    ] {
        assert_eq!(new(&format!("interface X {{ {member} }}")), NOTHING, "{member}");
    }
    // A procedure ends an enum, and so does a trigger that skips the keyword of an object (AL0114 at `X` and more).
    assert_eq!(
        new(&enumeration(&format!("    procedure M() begin end;\n{T}"))),
        NOTHING
    );
    let skips_a_keyword = "    trigger OnFoo() var C: Codeunit X; begin end;\n    value(B) { }\n";
    assert_eq!(new(&enumeration(skips_a_keyword)), NOTHING);
    // A file with an error of the runner's own parser.
    let broken = format!("page 50010 X\n{{\n    Caption 'x';\n{T}}}");
    assert!(!new(&broken).iter().any(|f| f.ends_with("AL0162")));
}
