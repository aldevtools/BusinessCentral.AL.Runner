//! `moved_table_stubs_beyond_pin`: a moved-stub pair the pinned corpus measures (tests/al-language/table-objects/moved-tables/
//! MvMovedTableTests.al with the fixtures MvXaLiveTable.al and MvXbMovedStub.al, corpus PR 1363) marks nothing; each shape the
//! pin does not vary marks `moved-table-stub-of-dependency`. The corpus cannot reach this decision: it pins the run, not the mark.

use super::*;

const LIVE: &str = "table 50100 T { DataClassification = SystemMetadata; \
    fields { field(1; K; Integer) { } field(2; V; Text[30]) { } } keys { key(PK; K) { Clustered = true; } } }";

fn stub(extra_property: &str, members: &str, fields: &str) -> String {
    format!(
        "table 50100 T {{ DataClassification = SystemMetadata; ObsoleteState = Moved; ObsoleteReason = 'r'; ObsoleteTag = '1.0'; \
         MovedTo = 'live'; {extra_property} fields {{ {fields} }} keys {{ key(PK; K) {{ Clustered = true; }} }} {members} }}"
    )
}

const FIELDS: &str = "field(1; K; Integer) { } field(2; V; Text[30]) { }";

fn beyond_pin(stub_src: &str, live_src: &str, extra: &[(&str, &str)], kinds: Vec<AppKind>) -> bool {
    let mut apps = vec![
        app("live", &[], &[("l.al", live_src)]),
        app("stub", &["live"], &[("s.al", stub_src)]),
    ];
    if !extra.is_empty() {
        apps.push(app("ext", &["live", "stub"], extra));
    }
    let kinds = kinds
        .into_iter()
        .chain(std::iter::repeat(AppKind::Workspace))
        .take(apps.len())
        .collect();
    let ws = Workspace::load_apps(
        apps,
        kinds,
        &al_version::corpus_symbols(
            &al_version::BcVersion::new(27, 0),
            &al_version::ReleasedMinors::NotRecorded,
        ),
    );
    let pair = (0..ws.objects.len()).find_map(|i| Some([i, ws.moved_table_of_dependency(i)?]));
    let marked = ws.moved_table_stubs_beyond_pin();
    // Both tables of the pair or none.
    assert!(
        marked.is_empty() || marked == pair.expect("the fixture is a stub pair"),
        "{marked:?}"
    );
    !marked.is_empty()
}

fn from_source() -> Vec<AppKind> {
    vec![AppKind::Workspace; 2]
}

#[test]
fn the_pinned_pair_marks_nothing() {
    assert!(!beyond_pin(&stub("", "", FIELDS), LIVE, &[], from_source()));
}

#[test]
fn a_pair_with_a_shape_the_pin_does_not_vary_marks() {
    // The stub sets another property, holds a trigger, a procedure or a variable.
    for (property, member) in [
        ("Caption = 'x';", ""),
        ("", "trigger OnInsert() begin end;"),
        ("", "procedure P() begin end;"),
        ("", "var X: Integer;"),
    ] {
        assert!(
            beyond_pin(&stub(property, member, FIELDS), LIVE, &[], from_source()),
            "{property} {member}"
        );
    }
    // The fields differ: the stub declares one the live table does not (the pin's fixtures hold the same fields).
    let more = format!("{FIELDS} field(3; Note; Text[30]) {{ }}");
    assert!(beyond_pin(&stub("", "", &more), LIVE, &[], from_source()));
    // The live table sets another property.
    let live = LIVE.replace(
        "DataClassification = SystemMetadata;",
        "DataClassification = SystemMetadata; Caption = 'c';",
    );
    assert!(beyond_pin(&stub("", "", FIELDS), &live, &[], from_source()));
}

#[test]
fn a_live_table_from_a_dependency_package_marks() {
    let kinds = vec![AppKind::Dependency, AppKind::Workspace];
    assert!(beyond_pin(&stub("", "", FIELDS), LIVE, &[], kinds));
}

/// An extension of the table (`extensions_of` reads the pair's table by id, the stub and the live table alike) is not in the pin.
#[test]
fn a_table_extension_of_the_table_marks() {
    let ext = "tableextension 50101 E extends T { fields { field(50101; Added; Integer) { } } }";
    assert!(beyond_pin(&stub("", "", FIELDS), LIVE, &[("e.al", ext)], from_source()));
}
