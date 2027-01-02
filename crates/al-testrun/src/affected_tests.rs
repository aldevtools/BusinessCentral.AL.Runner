//! The rule of `--affected` on hand-made stored results (ADR-050 test plan, the parts that need no compile).

use super::*;

const APP: &str = "a1";

fn header() -> Header {
    Header {
        runtime: "build-1".into(),
        options: "opts".into(),
        environment: vec!["base 27.0.0.0 h1".into(), "bc 27.0".into()],
        apps: vec![(APP.into(), "1.0.0.0".into())],
        manifests: vec!["m1".into()],
    }
}

fn obj(kind: ObjKind, id: u32, hash: &str) -> ObjectFacts {
    let uses = match kind {
        ObjKind::Table => vec![format!("table {id}")],
        ObjKind::Page => vec![format!("page {id}")],
        ObjKind::Enum => vec![format!("enum {id}")],
        _ => Vec::new(),
    };
    ObjectFacts {
        app: APP.into(),
        kind,
        id: Some(id),
        name: format!("O{id}"),
        hash: hash.into(),
        all_obj: format!("4=O{id};"),
        all_obj_caption: format!("20=O{id};"),
        metadata: format!("2=O{id};"),
        uses,
        subscribes: Vec::new(),
        global_triggers: false,
        install: false,
        test: false,
        refers: Vec::new(),
        unfollowed: Vec::new(),
    }
}

fn test_cu(id: u32, hash: &str) -> ObjectFacts {
    ObjectFacts {
        test: true,
        ..obj(ObjKind::Codeunit, id, hash)
    }
}

fn key(kind: ObjKind, id: u32) -> String {
    format!("{APP}/{} {id}", kind.label())
}

fn stored_cu(id: u32, keys: &[&str], entered: &[String]) -> StoredCodeunit {
    StoredCodeunit {
        app: APP.into(),
        id,
        name: format!("T{id}"),
        keys: keys.iter().map(|k| k.to_string()).collect(),
        entered: entered.to_vec(),
        dotnet: false,
        stubbed: false,
        ended: Ended::Normal,
        tests: vec![("Test1".into(), Outcome::Pass)],
        seed: None,
    }
}

/// A workspace of one codeunit 50000, a table 50001, an enum 50002 and the test codeunits 60000 (enters 50000),
/// 60001 (uses table 50001) and 60002 (raises an event of codeunit 50000).
fn base() -> (Stored, Vec<ObjectFacts>) {
    let objects = vec![
        obj(ObjKind::Codeunit, 50000, "c0"),
        obj(ObjKind::Table, 50001, "t1"),
        obj(ObjKind::Enum, 50002, "e2"),
        test_cu(60000, "x0"),
        test_cu(60001, "x1"),
        test_cu(60002, "x2"),
    ];
    let codeunits = vec![
        stored_cu(
            60000,
            &[],
            &[key(ObjKind::Codeunit, 50000), key(ObjKind::Codeunit, 60000)],
        ),
        stored_cu(60001, &["table 50001", "write 50001"], &[key(ObjKind::Codeunit, 60001)]),
        stored_cu(60002, &["event codeunit 50000 onfoo"], &[key(ObjKind::Codeunit, 60002)]),
    ];
    (
        Stored {
            header: header(),
            objects: objects.clone(),
            codeunits,
        },
        objects,
    )
}

fn all() -> Vec<(String, u32)> {
    [60000, 60001, 60002].iter().map(|&i| (APP.to_string(), i)).collect()
}

fn select(stored: &Stored, objects: &[ObjectFacts]) -> Selection {
    select_with(stored, objects, &all(), false, &[])
}

fn select_with(
    stored: &Stored,
    objects: &[ObjectFacts],
    codeunits: &[(String, u32)],
    include_failing: bool,
    stubbed: &[(String, u32)],
) -> Selection {
    let h = header();
    stored.select(&Current {
        header: &h,
        objects,
        codeunits,
        include_failing,
        stubbed,
        baseline: Baseline::default(),
    })
}

fn ran(s: &Selection) -> Vec<u32> {
    s.run.iter().map(|(_, id)| *id).collect()
}

fn set_hash(objects: &mut [ObjectFacts], id: u32, hash: &str) {
    objects.iter_mut().find(|o| o.id == Some(id)).expect("object").hash = hash.into();
}

#[test]
fn nothing_changed_runs_nothing() {
    // Test plan 6: a comment-only edit that moves no line leaves every hash as it was.
    let (stored, now) = base();
    let s = select(&stored, &now);
    assert_eq!(s.full, None);
    assert!(s.run.is_empty(), "{s:?}");
    assert!(s.changed.is_empty());
}

#[test]
fn a_changed_routine_runs_the_codeunits_that_entered_it() {
    // Test plan 2 and 5 (a line shift changes the hash just as an edit does).
    let (stored, mut now) = base();
    set_hash(&mut now, 50000, "c0'");
    let s = select(&stored, &now);
    assert_eq!(s.full, None);
    assert_eq!(ran(&s), vec![60000]);
    assert_eq!(s.changed, vec!["codeunit 50000 O50000".to_string()]);
}

#[test]
fn a_changed_table_runs_the_codeunits_that_used_it() {
    // Test plan 3.
    let (stored, mut now) = base();
    set_hash(&mut now, 50001, "t1'");
    assert_eq!(ran(&select(&stored, &now)), vec![60001]);
}

#[test]
fn a_table_extension_runs_the_users_of_its_table() {
    let (mut stored, mut now) = base();
    let mut ext = obj(ObjKind::TableExtension, 50010, "te");
    ext.uses = vec!["table 50001".into()];
    stored.objects.push(ext.clone());
    ext.hash = "te'".into();
    now.push(ext);
    assert_eq!(ran(&select(&stored, &now)), vec![60001]);
}

#[test]
fn a_new_subscriber_runs_the_codeunits_that_raised_its_event() {
    // Test plan 4: also an event nobody subscribed to before (the trace notes every raise).
    let (stored, mut now) = base();
    let o = now.iter_mut().find(|o| o.id == Some(50000)).expect("codeunit");
    o.hash = "c0'".into();
    o.subscribes = vec!["event codeunit 50000 onfoo".into()];
    assert_eq!(ran(&select(&stored, &now)), vec![60000, 60002]);
}

#[test]
fn a_removed_subscriber_runs_the_codeunits_that_raised_its_event() {
    let (mut stored, mut now) = base();
    stored.objects[0].subscribes = vec!["event codeunit 50000 onfoo".into()];
    set_hash(&mut now, 50000, "c0'");
    assert_eq!(ran(&select(&stored, &now)), vec![60000, 60002]);
}

#[test]
fn a_global_triggers_subscriber_runs_every_codeunit_that_wrote_a_table() {
    let (stored, mut now) = base();
    let o = now.iter_mut().find(|o| o.id == Some(50000)).expect("codeunit");
    o.hash = "c0'".into();
    o.global_triggers = true;
    assert_eq!(ran(&select(&stored, &now)), vec![60000, 60001]);
}

#[test]
fn an_object_that_refers_to_a_changed_one_counts_as_changed() {
    // Lowering reads the declarations of the objects referred to (an enum's values, a table's fields).
    let (stored, mut now) = base();
    set_hash(&mut now, 50002, "e2'");
    now[0].refers = vec![key(ObjKind::Enum, 50002)];
    assert_eq!(ran(&select(&stored, &now)), vec![60000]);
}

#[test]
fn an_added_object_is_a_full_run() {
    // Test plan 7, owner decision 4.
    let (stored, mut now) = base();
    now.push(obj(ObjKind::Codeunit, 50005, "n"));
    let s = select(&stored, &now);
    assert_eq!(s.full.as_deref(), Some("an object was added: codeunit 50005 O50005"));
    assert_eq!(ran(&s), vec![60000, 60001, 60002]);
}

#[test]
fn an_added_test_codeunit_runs_alone() {
    let (stored, mut now) = base();
    now.push(test_cu(60009, "n"));
    let mut cus = all();
    cus.push((APP.into(), 60009));
    let s = select_with(&stored, &now, &cus, false, &[]);
    assert_eq!(s.full, None);
    assert_eq!(ran(&s), vec![60009]);
}

#[test]
fn a_removed_object_is_a_full_run() {
    let (stored, mut now) = base();
    now.retain(|o| o.id != Some(50002));
    assert_eq!(
        select(&stored, &now).full.as_deref(),
        Some("an object was removed: enum 50002 O50002")
    );
}

#[test]
fn a_changed_object_of_a_kind_the_trace_does_not_follow_is_a_full_run() {
    let (mut stored, mut now) = base();
    let q = obj(ObjKind::Query, 50020, "q");
    stored.objects.push(q.clone());
    now.push(ObjectFacts { hash: "q'".into(), ..q });
    let s = select(&stored, &now);
    assert_eq!(
        s.full.as_deref(),
        Some("a changed query is not followed by the trace: query 50020 O50020")
    );
}

#[test]
fn changed_install_code_is_a_full_run() {
    let (mut stored, mut now) = base();
    stored.objects[0].install = true;
    set_hash(&mut now, 50000, "c0'");
    assert_eq!(
        select(&stored, &now).full.as_deref(),
        Some("install code changed: codeunit 50000 O50000")
    );
}

#[test]
fn a_codeunit_that_reached_dotnet_runs_in_every_narrowed_run() {
    let (mut stored, mut now) = base();
    stored.codeunits[1].dotnet = true;
    let s = select(&stored, &now);
    assert_eq!((s.full.clone(), ran(&s)), (None, vec![60001]), "no change");
    set_hash(&mut now, 50000, "c0'");
    let s = select(&stored, &now);
    assert_eq!(
        (s.full.clone(), ran(&s)),
        (None, vec![60000, 60001]),
        "a change it does not reach"
    );
}

/// Its old record says nothing of .NET, and nothing it entered or touched changed: its own code did.
#[test]
fn a_codeunit_whose_own_code_changed_runs_though_it_never_reached_dotnet() {
    let (mut stored, mut now) = base();
    stored.codeunits[1].dotnet = false;
    stored.codeunits[1].entered.clear();
    stored.codeunits[1].keys.clear();
    set_hash(&mut now, 60001, "x1'");
    assert_eq!(ran(&select(&stored, &now)), vec![60001]);
}

/// ADR-050 decision 6: the .NET marks are trusted only from the same runner build and the same dependency apps.
#[test]
fn dotnet_marks_of_another_runner_build_or_dependency_are_not_used() {
    let (mut stored, now) = base();
    stored.codeunits[1].dotnet = true;
    for change in [
        (|h: &mut Header| h.runtime = "build-0".into()) as fn(&mut Header),
        |h| h.environment[0] = "base 26.0.0.0 h0".into(),
    ] {
        let mut old = stored.clone();
        change(&mut old.header);
        let s = select(&old, &now);
        assert!(s.full.is_some(), "{s:?}");
        assert_eq!(s.run.len(), 3);
    }
}

#[test]
fn a_header_difference_is_a_full_run_with_its_reason() {
    // Test plan 8 and 12: app.json, the environment, the runtime build, a run option.
    let (stored, now) = base();
    type Change = Box<dyn Fn(&mut Header)>;
    let cases: Vec<(Change, &str)> = vec![
        (
            Box::new(|h| h.runtime = "build-2".into()),
            "the stored result was written by another runtime build",
        ),
        (
            Box::new(|h| h.apps[0].1 = "1.0.0.1".into()),
            "the workspace apps (ids or versions) changed",
        ),
        (Box::new(|h| h.manifests[0] = "m2".into()), "app.json changed"),
        (Box::new(|h| h.options = "other".into()), "a run option changed"),
        (
            Box::new(|h| h.environment[1] = "bc 27.1".into()),
            "the dependency apps or the BC build changed",
        ),
    ];
    for (change, reason) in cases {
        let mut h = header();
        change(&mut h);
        let s = stored.select(&Current {
            header: &h,
            objects: &now,
            codeunits: &all(),
            include_failing: false,
            stubbed: &[],
            baseline: Baseline::default(),
        });
        assert_eq!(s.full.as_deref(), Some(reason));
        assert_eq!(s.run.len(), 3);
    }
}

#[test]
fn include_failing_runs_a_failing_codeunit_the_change_does_not_reach() {
    // Test plan 9.
    let (mut stored, now) = base();
    stored.codeunits[2].tests[0].1 = Outcome::Fail("boom".into());
    assert!(select(&stored, &now).run.is_empty());
    assert_eq!(ran(&select_with(&stored, &now, &all(), true, &[])), vec![60002]);
}

/// A stored skip (the test runner's OnBeforeTestRun answered false) is not a failure: `--include-failing` does not run the
/// codeunit again for it (review of PR 9936).
#[test]
fn include_failing_does_not_run_a_codeunit_for_a_stored_skip() {
    let (mut stored, now) = base();
    stored.codeunits[2].tests[0].1 = Outcome::Skipped("skipped by OnBeforeTestRun".into());
    assert!(!stored.codeunits[2].failing());
    assert!(select_with(&stored, &now, &all(), true, &[]).run.is_empty());
}

#[test]
fn a_cut_or_refused_run_runs_again() {
    // Test plan 10.
    let (mut stored, now) = base();
    stored.codeunits[0].ended = Ended::Cut;
    stored.codeunits[1].tests[0].1 = Outcome::NotRun("refused".into());
    assert_eq!(ran(&select(&stored, &now)), vec![60000, 60001]);
}

/// The stored result with codeunit 60002 also reading platform table `table`.
fn reader_of(table: u32) -> (Stored, Vec<ObjectFacts>) {
    let (mut stored, now) = base();
    stored.codeunits[2].keys.push(format!("table {table}"));
    (stored, now)
}

/// Whether the reader of `table` runs after `change`.
fn reader_runs(table: u32, change: impl FnOnce(&mut Vec<ObjectFacts>)) -> bool {
    let (stored, mut now) = reader_of(table);
    assert!(!ran(&select(&stored, &now)).contains(&60002), "nothing changed");
    change(&mut now);
    let s = select(&stored, &now);
    s.full.is_some() || ran(&s).contains(&60002)
}

const ALL_OBJ: u32 = 2_000_000_038;
const WITH_CAPTION: u32 = 2_000_000_058;

fn object(objects: &mut [ObjectFacts], id: u32) -> &mut ObjectFacts {
    objects.iter_mut().find(|o| o.id == Some(id)).expect("object")
}

#[test]
fn a_reader_of_all_obj_runs_only_when_an_objects_row_changes() {
    // Test plan 11. A changed body leaves the rows of both tables as they were.
    for table in [ALL_OBJ, WITH_CAPTION] {
        assert!(!reader_runs(table, |o| set_hash(o, 50000, "c0'")), "{table}");
        let renamed = |o: &mut Vec<ObjectFacts>| {
            let f = object(o, 50000);
            f.hash = "c0'".into();
            f.all_obj = "4=New;".into();
            f.all_obj_caption = "20=New;".into();
        };
        assert!(reader_runs(table, renamed), "{table}");
    }
    let captioned = |o: &mut Vec<ObjectFacts>| {
        let f = object(o, 50001);
        f.hash = "t1'".into();
        f.all_obj_caption = "20=New caption;".into();
    };
    assert!(reader_runs(WITH_CAPTION, captioned));
    assert!(!reader_runs(ALL_OBJ, captioned));
    // A new test codeunit is a new row.
    assert!(reader_runs(ALL_OBJ, |o| o.push(test_cu(60009, "new"))));
}

#[test]
fn a_reader_of_a_registered_table_without_a_kind_list_runs_on_any_change() {
    // Page Metadata and Code Coverage: registered, no entry in `al_builtins::platform::ROW_KINDS`.
    for table in [2_000_000_138, 2_000_000_049] {
        assert_eq!(al_builtins::platform::row_kinds(table), None, "{table}");
        assert!(reader_runs(table, |o| set_hash(o, 50000, "c0'")), "{table}");
    }
}

#[test]
fn a_table_the_registry_does_not_hold_shows_no_object() {
    // `al-vm` refuses every read of a platform table without a provider (`Virtual::Unprovided`), and a table of an
    // app holds what AL wrote.
    for table in [2_000_999_999, 2_000_000_265, 50001] {
        assert!(!reader_runs(table, |o| set_hash(o, 50000, "c0'")), "{table}");
    }
}

#[test]
fn a_reader_of_a_metadata_table_runs_only_when_an_objects_row_changes() {
    const CODEUNIT_METADATA: u32 = 2_000_000_137;
    const TABLE_METADATA: u32 = 2_000_000_136;
    // A changed codeunit body leaves both tables as they were; so does a changed table body.
    for table in [CODEUNIT_METADATA, TABLE_METADATA] {
        assert!(!reader_runs(table, |o| set_hash(o, 50000, "c0'")), "{table}");
        assert!(!reader_runs(table, |o| set_hash(o, 50001, "t1'")), "{table}");
    }
    let row = |id: u32, hash: &'static str| {
        move |o: &mut Vec<ObjectFacts>| {
            let f = object(o, id);
            f.hash = hash.into();
            f.metadata = "4=true;".into();
        }
    };
    // SingleInstance of the codeunit, DataPerCompany of the table: each in its own table only.
    assert!(reader_runs(CODEUNIT_METADATA, row(50000, "c0'")));
    assert!(!reader_runs(TABLE_METADATA, row(50000, "c0'")));
    assert!(reader_runs(TABLE_METADATA, row(50001, "t1'")));
    assert!(!reader_runs(CODEUNIT_METADATA, row(50001, "t1'")));
    // The id of the table a codeunit's TableNo names, and of the page a LookupPageId names: the AllObj row.
    let listed = |id: u32, hash: &'static str| {
        move |o: &mut Vec<ObjectFacts>| {
            let f = object(o, id);
            f.hash = hash.into();
            f.all_obj = "4=New;".into();
        }
    };
    assert!(reader_runs(CODEUNIT_METADATA, listed(50001, "t1'")));
    let page = |hash: &'static str, all_obj: &'static str| {
        move |stored: &mut Stored, now: &mut Vec<ObjectFacts>| {
            stored.objects.push(obj(ObjKind::Page, 50900, "p"));
            let mut p = obj(ObjKind::Page, 50900, hash);
            p.all_obj = all_obj.into();
            now.push(p);
        }
    };
    let with = |table: u32, change: &dyn Fn(&mut Stored, &mut Vec<ObjectFacts>)| {
        let (mut stored, mut now) = reader_of(table);
        change(&mut stored, &mut now);
        let s = select(&stored, &now);
        s.full.is_some() || ran(&s).contains(&60002)
    };
    assert!(with(TABLE_METADATA, &page("p'", "4=New;")));
    assert!(!with(TABLE_METADATA, &page("p'", "4=O50900;")));
    assert!(!with(CODEUNIT_METADATA, &page("p'", "4=New;")));
    // A table extension's fields count for DataCaptionFields.
    let extension = |stored: &mut Stored, now: &mut Vec<ObjectFacts>| {
        stored.objects.push(obj(ObjKind::TableExtension, 50900, "x"));
        now.push(obj(ObjKind::TableExtension, 50900, "x'"));
    };
    assert!(with(TABLE_METADATA, &extension));
    assert!(!with(CODEUNIT_METADATA, &extension));
}

#[test]
fn a_stored_table_whose_write_checks_the_program_runs_its_reader_when_such_an_object_changes() {
    // Tenant Report Layout and Tenant Report Layout Cfg: an Insert reads the report's layouts (review round 1, HIGH 1).
    // Tenant Profile Setting: a write is linked to the All Profile row, which a profile makes.
    let runs = |table: u32, kind: ObjKind| {
        let (mut stored, mut now) = reader_of(table);
        if kind == ObjKind::Codeunit {
            set_hash(&mut now, 50000, "c0'");
        } else {
            stored.objects.push(obj(kind, 50900, "x"));
            now.push(obj(kind, 50900, "x'"));
        }
        let s = select(&stored, &now);
        s.full.is_some() || ran(&s).contains(&60002)
    };
    for table in [2_000_000_232, 2_000_000_249] {
        assert!(runs(table, ObjKind::Report), "{table}");
        assert!(runs(table, ObjKind::ReportExtension), "{table}");
        assert!(!runs(table, ObjKind::Codeunit), "{table}");
        assert!(!runs(table, ObjKind::Table), "{table}");
    }
    assert!(runs(2_000_000_083, ObjKind::Profile));
    assert!(!runs(2_000_000_083, ObjKind::Codeunit));
    // Device: an Insert asks for event subscribers, which only codeunits hold.
    assert!(runs(2_000_000_130, ObjKind::Codeunit));
    assert!(!runs(2_000_000_130, ObjKind::Table));
}

#[test]
fn a_reader_of_a_virtual_table_runs_when_an_object_of_a_kind_its_rows_are_made_from_changes() {
    const FIELD: u32 = 2_000_000_041;
    const KEY: u32 = 2_000_000_063;
    const ALL_PROFILE: u32 = 2_000_000_178;
    // The changed object: codeunit 50000 of `base`, which the reader does not enter, or an object of `kind` that
    // nothing uses.
    let runs = |table: u32, kind: ObjKind| {
        let (mut stored, mut now) = reader_of(table);
        if kind == ObjKind::Codeunit {
            set_hash(&mut now, 50000, "c0'");
        } else {
            stored.objects.push(obj(kind, 50900, "x"));
            now.push(obj(kind, 50900, "x'"));
        }
        let s = select(&stored, &now);
        s.full.is_some() || ran(&s).contains(&60002)
    };
    for (table, kind, want) in [
        (FIELD, ObjKind::Codeunit, false),
        (FIELD, ObjKind::Page, false),
        (FIELD, ObjKind::Table, true),
        (FIELD, ObjKind::TableExtension, true),
        // OptionString of an enum field names the enum's members.
        (FIELD, ObjKind::Enum, true),
        (FIELD, ObjKind::EnumExtension, true),
        (KEY, ObjKind::Codeunit, false),
        (KEY, ObjKind::Enum, false),
        (KEY, ObjKind::Table, true),
        (KEY, ObjKind::TableExtension, true),
        // All Profile: the page a RoleCenter names.
        (ALL_PROFILE, ObjKind::Codeunit, false),
        (ALL_PROFILE, ObjKind::Page, true),
        // Feature Key, Integer, Date: no object.
        (2_000_000_211, ObjKind::Table, false),
        (2_000_000_026, ObjKind::Table, false),
        (2_000_000_007, ObjKind::Codeunit, false),
    ] {
        assert_eq!(runs(table, kind), want, "table {table}, a changed {}", kind.label());
    }
}

#[test]
fn a_stored_platform_table_holds_only_what_code_wrote() {
    // API Webhook Subscription, which every table's first write reads (`GetDatabaseTableTriggerSetup`).
    assert!(!reader_runs(2_000_000_095, |o| set_hash(o, 50000, "c0'")));
}

#[test]
fn a_change_the_install_baseline_reaches_is_a_full_run() {
    let (stored, mut now) = base();
    set_hash(&mut now, 50000, "c0'");
    let h = header();
    let select = |keys: &[String], entered: &[String], now: &[ObjectFacts]| {
        stored.select(&Current {
            header: &h,
            objects: now,
            codeunits: &all(),
            include_failing: false,
            stubbed: &[],
            baseline: Baseline { keys, entered },
        })
    };
    let reason = Some("the install baseline reaches a change");
    let entered = [key(ObjKind::Codeunit, 50000)];
    assert_eq!(select(&[], &entered, &now).full.as_deref(), reason);
    assert_eq!(select(&[], &[key(ObjKind::Codeunit, 60000)], &now).full, None);
    // A subscriber the change removes is not entered any more; the event is still raised.
    object(&mut now, 50000).subscribes = vec!["event codeunit 1 oncompanyinitialize".into()];
    let raised = ["event codeunit 1 oncompanyinitialize".to_string()];
    assert_eq!(select(&raised, &[], &now).full.as_deref(), reason);
}

#[test]
fn a_changed_test_codeunit_runs() {
    let (stored, mut now) = base();
    set_hash(&mut now, 60001, "x1'");
    assert_eq!(ran(&select(&stored, &now)), vec![60001]);
}

#[test]
fn stubbed_codeunits_run_every_time() {
    // Test plan 16 (decision 8).
    let (stored, now) = base();
    let stubbed = vec![(APP.to_string(), 60001)];
    assert_eq!(ran(&select_with(&stored, &now, &all(), false, &stubbed)), vec![60001]);
}

#[test]
fn the_stubbed_codeunits_of_the_stored_run() {
    let (mut stored, _) = base();
    stored.codeunits[1].stubbed = true;
    assert_eq!(stored.stubbed(), vec![(APP.to_string(), 60001)]);
}

#[test]
fn an_unrecorded_codeunit_runs() {
    let (mut stored, now) = base();
    stored.codeunits.remove(0);
    assert_eq!(ran(&select(&stored, &now)), vec![60000]);
}

#[test]
fn the_stored_result_survives_json() {
    let (mut stored, _) = base();
    stored.codeunits[1]
        .tests
        .push(("Test2".into(), Outcome::Fail("a \"quoted\" message".into())));
    stored.codeunits[2].ended = Ended::Cut;
    stored.codeunits[2].dotnet = true;
    stored.codeunits[0].stubbed = true;
    // ADR-061 section 5: the run seed a codeunit ran with is recorded.
    stored.codeunits[1].seed = Some(4271833);
    let back = Stored::from_json(&stored.to_json()).expect("readable");
    assert_eq!(back, stored);
}

/// ADR-061 section 5: the run seed is not part of the rule; a codeunit that ran under another seed is skipped.
#[test]
fn another_run_seed_is_no_reason_to_run_again() {
    let (mut stored, now) = base();
    let before = ran(&select(&stored, &now));
    for c in &mut stored.codeunits {
        c.seed = Some(17);
    }
    assert_eq!(ran(&select(&stored, &now)), before);
}

#[test]
fn another_format_is_not_read() {
    let (stored, _) = base();
    let mut v = stored.to_json();
    v["format"] = json!(FORMAT + 1);
    assert!(Stored::from_json(&v).unwrap_err().contains("format"));
}

#[test]
fn a_narrowed_run_keeps_the_codeunits_it_did_not_run() {
    let (stored, now) = base();
    let mut again = stored_cu(60000, &["table 1"], &[]);
    again.tests[0].1 = Outcome::Fail("x".into());
    let existing: Vec<(String, u32)> = vec![(APP.into(), 60000), (APP.into(), 60001)];
    let merged = stored
        .clone()
        .merge(header(), now.clone(), &existing, vec![again.clone()], false);
    // 60002 no longer exists; 60001 is kept; 60000 is the new run.
    assert_eq!(merged.codeunits.len(), 2);
    assert_eq!(merged.codeunits[0], again);
    assert_eq!(merged.codeunits[1], stored.codeunits[1]);
    let full = stored.merge(header(), now, &existing, vec![again.clone()], true);
    assert_eq!(full.codeunits, vec![again]);
}

#[test]
fn a_changed_object_the_trace_cannot_follow_is_a_full_run() {
    let (stored, mut now) = base();
    let o = now.iter_mut().find(|o| o.id == Some(50000)).expect("codeunit");
    o.hash = "c0'".into();
    o.unfollowed = vec!["subscriber X to codeunit 1 onlogin: its raises are not noted".into()];
    assert_eq!(
        select(&stored, &now).full.as_deref(),
        Some(
            "a change of codeunit 50000 O50000 is not followed by the trace: subscriber X to codeunit 1 onlogin: its raises are not noted"
        )
    );
}

// The facts of a compiled workspace (`facts`).
const FACTS_SRC: &str = r#"
table 50300 "F Tab" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
tableextension 50301 "F TabExt" extends "F Tab" { fields { field(50000; X; Integer) { } } }
enum 50302 "F Enum" { value(0; A) { } }
codeunit 50303 "F Pub"
{
    [IntegrationEvent(false, false)]
    procedure OnFoo() begin end;
}
codeunit 50304 "F Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"F Pub", 'OnFoo', '', false, false)]
    local procedure Handle()
    var
        E: Enum "F Enum";
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"F Tab", 'OnAfterInsertEvent', '', false, false)]
    local procedure AfterInsert(var Rec: Record "F Tab"; RunTrigger: Boolean) begin end;
}
codeunit 50305 "F Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() begin end;
}
codeunit 50306 "F Test"
{
    Subtype = Test;
    [Test]
    procedure T() begin end;
}
"#;

#[test]
fn the_facts_of_a_compiled_workspace() {
    let (_ws, lowered) = al_sema::lower::compile_apps_with(
        vec![al_sema::workspace::AppSource {
            id: "A1".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("f.al".into(), FACTS_SRC.into())],
        }],
        vec![al_sema::workspace::AppKind::Workspace],
        &Default::default(),
        None,
        al_sema::check::Roots {
            object_hashes: true,
            ..Default::default()
        },
    );
    let engine = al_vm::Engine::new(lowered.program.clone(), Vec::new());
    let facts = facts(&lowered, &engine);
    let f = |id: u32| {
        facts
            .iter()
            .find(|o| o.id == Some(id))
            .unwrap_or_else(|| panic!("{id}: {facts:?}"))
    };
    assert!(facts.iter().all(|o| o.app == "a1" && o.hash.len() == 64), "{facts:?}");
    assert_eq!(f(50300).uses, vec!["table 50300".to_string()]);
    assert_eq!(f(50301).uses, vec!["table 50300".to_string()]);
    assert_eq!(f(50302).uses, vec!["enum 50302".to_string()]);
    let mut subs = f(50304).subscribes.clone();
    subs.sort();
    assert_eq!(
        subs,
        vec![
            "event codeunit 50303 onfoo".to_string(),
            "event table 50300 onafterinsertevent".to_string()
        ]
    );
    assert!(
        f(50304).refers.contains(&"a1/enum 50302".to_string()),
        "{:?}",
        f(50304).refers
    );
    assert!(f(50305).install && !f(50304).install);
    assert!(f(50306).test && !f(50303).test);
    assert!(
        facts.iter().all(|o| o.unfollowed.is_empty() && !o.global_triggers),
        "{facts:?}"
    );
}

// Its event is raised to it in a `[Test]` method only (al-vm `events/during_test.rs`), so a change of it affects the tests
// that raised the event.
#[test]
fn a_subscriber_served_during_a_test_only_subscribes() {
    let base = al_ir::BASE_APPLICATION_APP_ID;
    let app = |id: &str, deps: &[&str], src: &str| al_sema::workspace::AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![("f.al".into(), src.into())],
    };
    let publisher = r#"
codeunit 50310 "AF Base Pub"
{
    procedure Raise() begin OnPing(); end;
    [IntegrationEvent(false, false)]
    local procedure OnPing() begin end;
}
"#;
    let subscriber = r#"
codeunit 50311 "AF Ping Sub"
{
    [EventSubscriber(ObjectType::Codeunit, 50310, 'OnPing', '', false, false)]
    local procedure OnPing() begin end;
}
"#;
    let (_ws, mut lowered) = al_sema::lower::compile_apps_with(
        vec![app(base, &[], publisher), app(APP, &[base], subscriber)],
        vec![al_sema::workspace::AppKind::Workspace; 2],
        &Default::default(),
        None,
        al_sema::check::Roots {
            object_hashes: true,
            ..Default::default()
        },
    );
    let apps = &mut std::sync::Arc::make_mut(&mut lowered.program).apps;
    let publisher = apps.iter_mut().find(|a| a.id == base).expect("the base app");
    (publisher.publisher, publisher.dependency) = ("Microsoft".into(), true);
    let engine = al_vm::Engine::new(lowered.program.clone(), Vec::new());
    let facts = facts(&lowered, &engine);
    let subscriber = facts.iter().find(|o| o.id == Some(50311)).expect("the subscriber");
    assert_eq!(subscriber.subscribes, ["event codeunit 50310 onping"], "{subscriber:?}");
}
