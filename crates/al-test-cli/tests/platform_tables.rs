//! Platform tables (ADR-013 decision 7, ADR-019): the registry of native providers is bound to
//! the real declarations in the platform `System` app, and a provider never stands in for AL
//! that exists.
//!
//! Needs the pinned build's Microsoft files in the artifact cache (`al_testfiles`: `System.app` and the source
//! archives of the Microsoft apps); a missing file fails the test with the command that fetches it.

use al_builtins::platform::{Provider, REGISTRY};
use al_deps::package::read_package;
use al_syntax::{ast, scan::scan};
use al_test_cli::report::Outcome;
use al_test_cli::runtime::run_codeunit;
use al_vm::Engine;
use std::path::PathBuf;

fn system_app_files() -> Vec<(String, String)> {
    let bytes = std::fs::read(al_testfiles::system_app()).unwrap();
    read_package(&bytes).expect("System.app reads").1
}

fn symbols() -> std::collections::BTreeSet<String> {
    ["BC27PLUS".to_string()].into()
}

#[test]
fn every_registry_entry_is_a_bodiless_table_of_the_system_app_with_that_id_and_name() {
    let files = system_app_files();
    let syms = symbols();
    for (id, name, provider) in REGISTRY {
        let mut found = Vec::new();
        for (path, src) in &files {
            if !src.contains(&id.to_string()) {
                continue;
            }
            let parse = al_syntax::parse(src, &syms);
            let root = ast::SourceFile::cast(parse.syntax()).unwrap();
            for o in root.objects() {
                if o.kind() == "table" && o.id() == Some(*id) {
                    found.push((path.clone(), o));
                }
            }
        }
        assert_eq!(
            found.len(),
            1,
            "{name} ({id}) must be declared once in System.app: {found:?}",
            found = found.iter().map(|f| &f.0).collect::<Vec<_>>()
        );
        let (path, o) = &found[0];
        assert!(
            o.name().eq_ignore_ascii_case(name),
            "{path}: the registry names {id} `{name}`, the declaration `{}`",
            o.name()
        );
        // A platform table has no AL body: the platform has the behaviour (ADR-013 decision 7).
        assert!(
            ast::routines_in(o.syntax()).is_empty(),
            "{path}: {name} has code, so it is AL that exists and may not be replaced natively ({provider:?})"
        );
    }
}

#[test]
#[ignore = "scans 9500 files: cargo test --release -p al-test-cli --test platform_tables -- --ignored"]
fn no_other_app_supplies_a_table_under_a_registered_id_or_name() {
    let syms = symbols();
    // The Microsoft apps the corpus runs on besides the System app, by name: the cache holds them as source archives,
    // and a filter on a file extension that matches nothing would scan nothing and pass.
    let mut scanned = 0;
    for app in [
        al_testfiles::SYSTEM_APPLICATION,
        al_testfiles::BUSINESS_FOUNDATION,
        al_testfiles::BASE_APPLICATION,
    ] {
        let path = al_testfiles::file(app);
        let files = al_testfiles::sources(app);
        scanned += files.len();
        for (file, src) in files {
            for o in scan(&src, &syms).objects.iter().filter(|o| o.kind == "table") {
                for (id, name, _) in REGISTRY {
                    assert!(
                        o.id != Some(*id) && !o.name.eq_ignore_ascii_case(name),
                        "{}: {file} declares table `{}` ({:?}), which the platform registry owns ({name}, {id})",
                        path.display(),
                        o.name,
                        o.id
                    );
                }
            }
        }
    }
    assert!(
        scanned >= 9000,
        "only {scanned} files of the Microsoft apps were scanned"
    );
}

/// Outcomes of the test codeunit in `main`, compiled over the real platform `System` app.
fn outcomes(main: &str) -> Vec<(String, Outcome)> {
    outcomes_with(main, al_sema::check::Roots::default())
}

/// [`outcomes`] with the demand roots chosen: `eager` compiles every table of the System app.
fn outcomes_with(main: &str, roots: al_sema::check::Roots) -> Vec<(String, Outcome)> {
    outcomes_app("main", main, roots)
}

/// [`outcomes_with`] with the id of the app under test chosen (a platform table lists apps by Guid).
fn outcomes_app(app_id: &str, main: &str, roots: al_sema::check::Roots) -> Vec<(String, Outcome)> {
    outcomes_bc(app_id, main, roots, "27.5.0.0")
}

/// [`outcomes_app`] run as BC build `bc` (the System app stays the one of the corpus packages).
fn outcomes_bc(app_id: &str, main: &str, roots: al_sema::check::Roots, bc: &str) -> Vec<(String, Outcome)> {
    outcomes_over(app_id, main, None, roots, bc)
}

/// [`outcomes_bc`] with a dependency app `dep` (its source) besides the System app, which the app under test depends on.
fn outcomes_over(
    app_id: &str,
    main: &str,
    dep: Option<&str>,
    roots: al_sema::check::Roots,
    bc: &str,
) -> Vec<(String, Outcome)> {
    let (engine, l) = engine_over(app_id, main, dep, roots, bc);
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == "T")
        .expect("test codeunit T");
    run_codeunit(&engine, &l, oi)
}

/// The engine [`outcomes_over`] runs its tests on, with the compiled program.
fn engine_over(
    app_id: &str,
    main: &str,
    dep: Option<&str>,
    roots: al_sema::check::Roots,
    bc: &str,
) -> (std::sync::Arc<Engine>, al_sema::lower::Lowered) {
    engine_with_layouts(app_id, main, dep, roots, bc, Vec::new(), None)
}

/// [`engine_over`] with layout files (path as `LayoutFile` writes it, content) in the app under test.
fn engine_with_layouts(
    app_id: &str,
    main: &str,
    dep: Option<&str>,
    roots: al_sema::check::Roots,
    bc: &str,
    layouts: Vec<(String, Vec<u8>)>,
    description: Option<&str>,
) -> (std::sync::Arc<Engine>, al_sema::lower::Lowered) {
    engine_on_platform(app_id, main, dep, roots, bc, layouts, description, "1.0.0.0")
}

/// [`engine_with_layouts`] with `platform` as the version of the System app (a run's System.app has the platform build).
#[allow(clippy::too_many_arguments)]
fn engine_on_platform(
    app_id: &str,
    main: &str,
    dep: Option<&str>,
    roots: al_sema::check::Roots,
    bc: &str,
    layouts: Vec<(String, Vec<u8>)>,
    description: Option<&str>,
    platform: &str,
) -> (std::sync::Arc<Engine>, al_sema::lower::Lowered) {
    use al_sema::workspace::{AppKind, AppSource};
    let app = |id: &str, name: &str, deps: &[&str], files: Vec<(String, String)>| AppSource {
        id: id.into(),
        name: name.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files,
    };
    let deps: &[&str] = if dep.is_some() { &[DEP_APP_ID] } else { &[] };
    let mut apps = vec![
        app(app_id, "main", deps, vec![("main.al".into(), main.into())]),
        app(al_sema::workspace::PLATFORM_APP_ID, "System", &[], system_app_files()),
    ];
    let mut kinds = vec![AppKind::Workspace, AppKind::Dependency];
    if let Some(dep) = dep {
        apps.push(app(DEP_APP_ID, "dep", &[], vec![("dep.al".into(), dep.into())]));
        kinds.push(AppKind::Dependency);
    }
    let (_, l) = al_sema::lower::compile_apps_with(apps, kinds, &symbols(), None, roots);
    let blocked = engine_blocked(&l);
    // The two sources above carry no manifest, so no version; the app tables list an app only with one.
    let mut program = (*l.program).clone();
    for a in program.apps.iter_mut().filter(|a| a.version.is_empty()) {
        a.version = if a.id == al_sema::workspace::PLATFORM_APP_ID {
            platform
        } else {
            "1.0.0.0"
        }
        .into();
    }
    // An app id that starts with `ms-` stands for a Microsoft app (the System Application).
    for a in program
        .apps
        .iter_mut()
        .filter(|a| a.id == app_id && app_id.starts_with("ms-"))
    {
        a.publisher = "Microsoft".into();
    }
    if let Some(a) = program.apps.iter_mut().find(|a| a.id == app_id) {
        a.layout_files = layouts;
        a.description = description.map(String::from);
    }
    let engine = Engine::with_target(
        std::sync::Arc::new(program),
        blocked,
        Some(al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap())),
    );
    (engine, l)
}

/// The routines of `l` that are not run, as the engine takes them.
fn engine_blocked(l: &al_sema::lower::Lowered) -> Vec<Vec<Option<String>>> {
    l.unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect()
}

/// [`engine_over`] (BC 27.5, no dependency) with the manifest description of the app under test.
fn engine_described(app_id: &str, main: &str, description: &str) -> (std::sync::Arc<Engine>, al_sema::lower::Lowered) {
    engine_with_layouts(
        app_id,
        main,
        None,
        al_sema::check::Roots::default(),
        "27.5.0.0",
        Vec::new(),
        Some(description),
    )
}

/// The outcomes of the test codeunit `T` of `l`.
fn run_all(engine: &std::sync::Arc<Engine>, l: &al_sema::lower::Lowered) -> Vec<(String, Outcome)> {
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == "T")
        .expect("test codeunit T");
    run_codeunit(engine, l, oi)
}

fn not_run(o: &[(String, Outcome)], test: &str) -> String {
    match o.iter().find(|(n, _)| n == test).map(|(_, o)| o) {
        Some(Outcome::NotRun(why)) => why.clone(),
        other => panic!("{test} was expected to be refused, got {other:?}"),
    }
}

#[test]
fn a_platform_table_with_no_provider_is_refused_where_code_uses_it_and_names_table_and_id() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure UsesATableWithNoProvider() var P: Record "License Information"; begin if P.IsEmpty() then; end; }"#,
    );
    let why = not_run(&o, "UsesATableWithNoProvider");
    assert!(
        why.contains("platform table 'License Information' (2000000040) has no provider"),
        "{why}"
    );
}

/// Signup Context and Document Service are empty on a fresh tenant and take Insert, Modify, Delete and DeleteAll without
/// triggers (onprem corpus:"PZ Platform Survey"/PlatformTable_DocumentService, corpus:"PZ Platform Survey"/PlatformTable_SignupContext; corpus:"W4 Platform Tests"/PlatformTablesWithoutProvider_ReadCounts, count 0). Document
/// Service's Insert with triggers raises the TestField error of an empty Folder (onprem corpus:"LT PT OnPrem Tables"/DocumentService_InsertModifyDelete);
/// with a Folder, and Modify or Delete with triggers, it is not pinned: refused.
#[test]
fn signup_context_and_document_service_are_stored_tables() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Signup() var S: Record "Signup Context"; begin if not S.IsEmpty() then Error('rows'); S.KeyName := 'k'; S.Value := 'v'; S.Insert();
    S.Value := 'w'; S.Modify(); S.Get('k'); if S.Value <> 'w' then Error('value'); S.Delete(); S.Insert(); S.DeleteAll(); if S.Count() <> 0 then Error('count'); end;
  [Test] procedure DocService() var D: Record "Document Service"; begin if not D.IsEmpty() then Error('rows');
    D."Service ID" := 'LTPT'; D.Description := 'LT PT Service'; asserterror D.Insert(true);
    if GetLastErrorText() <> 'Folder must have a value in Document Service: Service ID=LTPT. It cannot be zero or empty.' then Error(GetLastErrorText());
    if GetLastErrorCode() <> 'TestField' then Error(GetLastErrorCode()); if not D.IsEmpty() then Error('inserted');
    D.Insert(); D.Description := 'Renamed'; D.Modify(); D.Delete(); D.Insert(); D.DeleteAll(); end;
  [Test] procedure DocServiceWithFolder() var D: Record "Document Service"; begin D."Service ID" := 'X'; D.Folder := 'f'; D.Insert(true); end; }"#,
    );
    passes(&o, "Signup");
    passes(&o, "DocService");
    let why = not_run(&o, "DocServiceWithFolder");
    assert!(why.contains("Document Service"), "{why}");
}

/// Webhook Subscription and Webhook Notification are ordinary tables, empty on a fresh tenant, that take Insert, Modify,
/// Delete and DeleteAll with and without triggers, as Microsoft's PayPal Payments Standard tests use them (corpus master onprem
/// metadata/platform-tables/Y35StoredTables.al pins them; the assumption `webhook-tables-stored` that stood in is gone):
/// a pass relies on no assumption. A row read back holds 'NAV' as Application ID and inserts again.
#[test]
fn webhook_tables_are_stored_tables() {
    let src = r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Writes() var W: Record "Webhook Subscription"; begin if not W.IsEmpty() then Error('rows');
    W."Subscription ID" := 'acct'; W.Endpoint := 'https://x/notify'; W."Created By" := 'https://paypal'; W."Company Name" := 'C';
    if not W.Insert() then Error('insert'); if W.Insert() then Error('duplicate');
    W.SetFilter("Subscription ID", '@ACCT'); W.SetFilter("Created By", '*paypal*'); if W.IsEmpty() then Error('filter');
    W.FindFirst(); W."Company Name" := 'D'; W.Modify(true); W.Delete(true); if not W.IsEmpty() then Error('delete');
    W.Reset(); W.Insert(); W.DeleteAll(true); if W.Count() <> 0 then Error('count'); end;
  [Test] procedure Notification() var N: Record "Webhook Notification"; O: OutStream; begin if not N.IsEmpty() then Error('rows');
    N.Init(); N.Validate(ID, CreateGuid()); N.Validate("Subscription ID", 'acct'); N.Notification.CreateOutStream(O); O.WriteText('{}');
    N.Insert(); if N.Count() <> 1 then Error('count'); N.DeleteAll(); if not N.IsEmpty() then Error('delete'); end;
  [Test] procedure Temporary() var W: Record "Webhook Subscription" temporary; begin W."Subscription ID" := 'a'; W.Insert(); end; }"#;
    let (engine, l) = engine_over("main", src, None, al_sema::check::Roots::default(), FALLBACK_BC);
    let oi = l.program.objects.iter().position(|o| o.name == "T").expect("T");
    let mut hits = Vec::new();
    let out = al_testrun::runtime::run_codeunit_full(
        &engine,
        &l,
        oi,
        None,
        al_testrun::isolation::TestIsolation::Disabled,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        None,
        al_testrun::host::RunClock::begin(),
    );
    let flagged = |n: &str| hits.iter().any(|(h, m)| h == n && !m.is_empty());
    let get = |n: &str| out.iter().find(|(x, _)| x == n).map(|(_, o)| o.clone()).expect(n);
    assert_eq!(get("Writes"), Outcome::Pass);
    assert!(!flagged("Writes"), "Writes flagged");
    assert_eq!(get("Notification"), Outcome::Pass);
    assert!(!flagged("Notification"), "Notification flagged");
    assert_eq!(get("Temporary"), Outcome::Pass);
    assert!(!flagged("Temporary"), "a temporary record relies on nothing");
}

/// Tenant Profile Page Metadata is an ordinary table, empty on a fresh tenant (onprem corpus:"LT PT OnPrem Tables"/TenantProfilePageMetadata_InsertModifyDelete;
/// corpus:"PZ Platform Survey"/PlatformTable_TenantProfilePageMetadata). A rename of a tenant profile in All Profile carries its rows to the new Profile ID and
/// leaves the rows of another profile (onprem corpus:"Test Tenant Profile Rename"/AllProfileRename_TenantProfile_CarriesTenantProfilePageMetadataWithIt). An Insert with an empty Profile
/// ID crashes the tier (the file header of corpus:"PZ Platform Survey"): refused; so is a Delete of an All Profile row that still has page metadata.
#[test]
fn tenant_profile_page_metadata_follows_the_rename_of_its_profile() {
    let o = outcomes(
        r#"page 50010 "RC" { PageType = RoleCenter; }
codeunit 50000 "T" { Subtype = Test;
  local procedure Profile(Id: Code[30]) var A: Record "All Profile"; begin A.Init(); A.Scope := A.Scope::Tenant; A."Profile ID" := Id;
    A.Description := 'x'; A."Role Center ID" := 50010; A.Enabled := false; A.Insert(); end;
  local procedure Meta(Id: Code[30]) var M: Record "Tenant Profile Page Metadata"; E: Guid; begin M.Init(); M."App ID" := E; M."Profile ID" := Id;
    M.Owner := M.Owner::Tenant; M."Page ID" := 50010; M.Insert(); end;
  [Test] procedure Rename() var A: Record "All Profile"; M: Record "Tenant Profile Page Metadata"; E: Guid; begin
    if not M.IsEmpty() then Error('rows'); Profile('OLD'); Profile('OTHER'); Meta('OLD'); Meta('OTHER');
    A.Get(A.Scope::Tenant, E, 'OLD'); A.Rename(A.Scope::Tenant, E, 'NEW');
    M.SetRange("Profile ID", 'NEW'); if M.Count() <> 1 then Error('new'); M.SetRange("Profile ID", 'OLD'); if M.Count() <> 0 then Error('old');
    M.SetRange("Profile ID", 'OTHER'); if M.Count() <> 1 then Error('other'); end;
  [Test] procedure EmptyProfileId() var M: Record "Tenant Profile Page Metadata"; begin M.Init(); M."Page ID" := 1; M.Insert(); end;
  [Test] procedure DeleteWithMetadata() var A: Record "All Profile"; E: Guid; begin Profile('DEL'); Meta('DEL'); A.Get(A.Scope::Tenant, E, 'DEL'); A.Delete(); end; }"#,
    );
    passes(&o, "Rename");
    assert!(not_run(&o, "EmptyProfileId").contains("Profile ID"));
    assert!(not_run(&o, "DeleteWithMetadata").contains("Tenant Profile Page Metadata"));
}

// A name that ends in a dot (`Agent Task Timeline Step Det.`; before natives round 3 `Table Synch. Setup`, before gap cycle 6
// `Metadata Permission Set Rel.`, 23 of Microsoft's permission tests) is a platform table with no provider, not an object
// outside the workspace.
#[test]
fn a_platform_table_whose_name_ends_in_a_dot_names_the_missing_provider() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure UsesIt() var P: Record "Agent Task Timeline Step Det."; begin if P.IsEmpty() then; end; }"#,
    );
    let why = not_run(&o, "UsesIt");
    assert!(
        why.contains("platform table 'Agent Task Timeline Step Det.' (") && why.contains("has no provider"),
        "{why}"
    );
}

#[test]
fn a_virtual_platform_table_is_read_but_cannot_be_written() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure ReadsTheIntegerTable() var I: Record Integer; begin I.SetRange(Number, 3, 5); if I.Count() <> 3 then Error('count %1', I.Count()); end;
  [Test] procedure WritesTheIntegerTable() var I: Record Integer; begin I.Number := 7; I.Insert(); end; }"#,
    );
    assert!(
        o.iter()
            .any(|(n, o)| n == "ReadsTheIntegerTable" && *o == Outcome::Pass),
        "{o:?}"
    );
    let why = not_run(&o, "WritesTheIntegerTable");
    assert!(why.contains("virtual table 'Integer'"), "{why}");
}

// Microsoft's Tests-ERM `Initialize` sets Feature Key ReminderTermsCommunicationTexts to None and calls Modify (243 tests were
// refused with "Modify on virtual table 'Feature Key'"). Enabled is the only writable column; a change stays for later reads
// (assumed, docs/probes-needed.md). A change to one read-only column raises the error naming its caption, code DB:Ok
// (corpus:"LT P81 Feature Key Modify"/FeatureKey_Modify_ReadOnlyColumns); a change to two of them is not pinned: refused.
#[test]
fn a_feature_key_enabled_can_be_modified_and_reads_back_and_another_column_raises() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure ModifyUnchanged() var K: Record "Feature Key"; begin K.FindFirst(); K.Enabled := K.Enabled; K.Modify(); end;
  [Test] procedure ModifyEnabledReadsBack() var K: Record "Feature Key"; W: Record "Feature Key"; N: Option; begin
    K.FindFirst(); if K.Enabled = K.Enabled::None then K.Enabled := K.Enabled::"All Users" else K.Enabled := K.Enabled::None;
    N := K.Enabled; K.Modify(); W.Get(K.ID); if W.Enabled <> N then Error('read back %1', W.Enabled); end;
  [Test] procedure ModifyAnotherColumn() var K: Record "Feature Key"; begin K.FindFirst(); K."Is One Way" := not K."Is One Way";
    asserterror K.Modify();
    if GetLastErrorText() <> 'Sorry, but the task couldn''t be completed because it tried to change the "Is One Way" field of the feature key, which cannot be changed. Contact your administrator or application developer.' then Error(GetLastErrorText());
    if GetLastErrorCode() <> 'DB:Ok' then Error(GetLastErrorCode());
    K.FindFirst(); K."Mandatory By" := 'x'; asserterror K.Modify();
    if StrPos(GetLastErrorText(), '"Approximate mandatory date"') = 0 then Error(GetLastErrorText()); end;
  [Test] procedure ModifyTwoColumns() var K: Record "Feature Key"; begin K.FindFirst(); K."Is One Way" := not K."Is One Way";
    K."Can Try" := not K."Can Try"; K.Modify(); end; }"#,
    );
    for t in ["ModifyUnchanged", "ModifyEnabledReadsBack", "ModifyAnotherColumn"] {
        assert!(o.iter().any(|(n, o)| n == t && *o == Outcome::Pass), "{t}: {o:?}");
    }
    let why = not_run(&o, "ModifyTwoColumns");
    assert!(why.contains("Feature Key"), "{why}");
}

/// Feature Key Description, "Learn More Link" and "Description In English" of the keys corpus:"LT BA Feature Key Texts"
/// pins (the same on 27.5, 28.5 and 29.0); on a list the corpus did not measure row by row (27.0) of another key they are
/// unknown, so a read is refused.
#[test]
fn feature_key_texts_are_pinned_for_five_keys() {
    let src = r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Pinned() var K: Record "Feature Key"; begin K.Get('SalesPrices');
    if K.Description <> 'Feature Update: New sales pricing experience' then Error(K.Description);
    if K."Learn More Link" <> 'https://go.microsoft.com/fwlink/?linkid=2136722' then Error(K."Learn More Link");
    if K."Description In English" <> K.Description then Error(K."Description In English"); end;
  [Test] procedure Other() var K: Record "Feature Key"; begin K.Get('AdvancedTellMe'); if K.Description = '' then; end; }"#;
    let o = outcomes_bc("main", src, al_sema::check::Roots::default(), "27.0.0.0");
    passes(&o, "Pinned");
    let why = not_run(&o, "Other");
    assert!(why.contains("Description"), "{why}");
}

/// The text columns of every key of the lists 27.5, 28.5 and 29.0 (corpus record/FeatureKeyTexts275.al:41, :72, :103,
/// FeatureKeyTexts285.al, FeatureKeyRowsReads290.al:56, :88): the text is per list, AdvancedTellMe reads '(preview)' on
/// 27.5 and 28.5 and without it on 29.0, and 29.0 has the Learn More Link 'TODO' for AcceleratedDepreciation.
#[test]
fn feature_key_texts_of_every_key_follow_the_list() {
    let src = r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Tell() var K: Record "Feature Key"; begin K.Get('AdvancedTellMe');
    if K.Description <> 'Feature: Advanced Tell Me (preview)' then Error(K.Description);
    if K."Description In English" <> 'Feature: Advanced Tell Me (preview)' then Error(K."Description In English");
    if K."Learn More Link" <> 'https://go.microsoft.com/fwlink/?linkid=2331650' then Error(K."Learn More Link"); end;
  [Test] procedure TellNoPreview() var K: Record "Feature Key"; begin K.Get('AdvancedTellMe');
    if K.Description <> 'Feature: Advanced Tell Me' then Error(K.Description);
    if K."Description In English" <> 'Feature: Advanced Tell Me' then Error(K."Description In English"); end;
  [Test] procedure Mcp() var K: Record "Feature Key"; begin K.Get('EnableMcpAccess');
    if K.Description <> 'Feature: Enable MCP Server access' then Error(K.Description);
    if K."Learn More Link" <> 'https://go.microsoft.com/fwlink/?linkid=2336932' then Error(K."Learn More Link"); end;
  [Test] procedure Soap() var K: Record "Feature Key"; begin K.Get('ConcealedMaskType');
    if K.Description <> 'Feature: Introduce UI support for masking sensitive data.' then Error(K.Description); end;
  [Test] procedure Depreciation() var K: Record "Feature Key"; begin K.Get('AcceleratedDepreciation');
    if K.Description <> 'Feature Update: Accelerated Depreciation' then Error(K.Description);
    if K."Learn More Link" <> 'TODO' then Error(K."Learn More Link"); end; }"#;
    let roots = al_sema::check::Roots::default;
    // The other tests fail on a list: the text differs, or the key is not in it.
    for (bc, pass) in [
        ("27.5.0.0", &["Tell", "Mcp", "Soap"][..]),
        ("28.5.0.0", &["Tell", "Soap"][..]),
        ("29.0.0.0", &["TellNoPreview", "Depreciation"][..]),
    ] {
        let o = outcomes_bc("main", src, roots(), bc);
        for t in pass {
            passes(&o, t);
        }
        for (n, out) in &o {
            assert!(
                pass.contains(&n.as_str()) || !matches!(out, Outcome::Pass),
                "{bc}: {n} must not pass"
            );
        }
    }
}

/// Truncate of the computed tables Integer and AllObj raises "The table does not support truncation." and, with the result used,
/// answers false and keeps the rows (corpus:"Probe CalcFields Truncate"/Truncate_Refusals_Texts; record/crud/
/// corpus:"LT P163 Truncate Guards"/P163_Truncate_VirtualTable_BQ).
#[test]
fn truncate_of_a_computed_table_raises_the_pinned_error() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure AllObjRaises() var A: Record AllObj; begin asserterror A.Truncate();
    if GetLastErrorText() <> 'The table does not support truncation.' then Error(GetLastErrorText()); end;
  [Test] procedure IntegerAnswersFalse() var I: Record Integer; Ok: Boolean; begin I.SetRange(Number, 1, 5); Ok := I.Truncate();
    if Ok then Error('true'); if GetLastErrorText() <> 'The table does not support truncation.' then Error(GetLastErrorText());
    if I.Count() <> 5 then Error('rows'); end; }"#,
    );
    passes(&o, "AllObjRaises");
    passes(&o, "IntegerAnswersFalse");
}

/// Windows Language and Language Selection are read-only: Insert (with and without triggers), Modify and Delete of a row that
/// exists and DeleteAll raise "The <table> table is read-only." with code DB:Ok, and change nothing (metadata/platform-tables/
/// AgPlatformReadOnly.al:14-55; corpus:"LT PT Cloud Tables"/LanguageSelection_InsertModifyDelete). A Modify of a row that does not exist is
/// not pinned: refused.
#[test]
fn writes_to_a_read_only_computed_table_raise_the_pinned_error() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  local procedure Check(Table: Text) begin
    if GetLastErrorText() <> 'The ' + Table + ' table is read-only.' then Error(GetLastErrorText());
    if GetLastErrorCode() <> 'DB:Ok' then Error(GetLastErrorCode()); end;
  [Test] procedure WindowsLanguage() var W: Record "Windows Language"; begin
    W."Language ID" := 99999; W.Name := 'x'; asserterror W.Insert(); Check('Windows Language');
    asserterror W.Insert(true); Check('Windows Language');
    W.Get(1033); W.Name := 'changed'; asserterror W.Modify(); Check('Windows Language');
    asserterror W.Delete(); Check('Windows Language');
    Clear(W); asserterror W.DeleteAll(); Check('Windows Language');
    W.Get(1033); if W.Name <> 'English (United States)' then Error(W.Name); if W.Get(99999) then Error('inserted'); end;
  [Test] procedure LanguageSelectionMissingRow() var L: Record "Language Selection"; begin
    L.Name := 'LT PT Language'; L."Language Tag" := 'lt-PT'; asserterror L.Insert(); Check('Language Selection');
    L.SetRange(Name, 'LT PT Language'); asserterror L.DeleteAll(); Check('Language Selection'); end;
  [Test] procedure ModifyOfAMissingRow() var L: Record "Language Selection"; begin L.Name := 'LT PT Language'; L.Modify(); end; }"#,
    );
    passes(&o, "WindowsLanguage");
    passes(&o, "LanguageSelectionMissingRow");
    assert!(not_run(&o, "ModifyOfAMissingRow").contains("does not exist"));
}

// metadata/platform-tables/AwTests.al:557-576: on the corpus CI (Linux) a Feature Key change survives the rollback of an
// asserterror. That is a Linux suspect until the Windows nightly confirms it: the rollback of an uncommitted change is refused.
#[test]
fn a_rollback_of_an_uncommitted_feature_key_change_is_refused() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure RolledBack() var K: Record "Feature Key"; begin
    asserterror begin K.FindFirst(); if K.Enabled = K.Enabled::None then K.Enabled := K.Enabled::"All Users" else K.Enabled := K.Enabled::None;
      K.Modify(); Error('undo'); end; end;
  [Test] procedure UnchangedRolledBack() var K: Record "Feature Key"; begin
    asserterror begin K.FindFirst(); K.Modify(); Error('undo'); end; end; }"#,
    );
    let why = not_run(&o, "RolledBack");
    assert!(why.contains("Feature Key"), "{why}");
    passes(&o, "UnchangedRolledBack");
}

#[test]
fn a_column_nothing_pins_is_refused_where_code_reads_it() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure ReadsAPinnedColumn() var F: Record Field; begin F.SetRange(TableNo, 50000); if F.IsEmpty() then; end;
  [Test] procedure ReadsAnUnpinnedColumn() var R: Record "Report Metadata"; L: Integer; begin L := R.MaxRows; end; }"#,
    );
    // The corpus pins every Field column up to 28 (corpus:"PZ Field Obsolete Rows"/FieldRows_AllColumns_OfLivePendingAndRemovedField); Report Metadata
    // MaxRows (19) is read by no corpus test.
    let why = not_run(&o, "ReadsAnUnpinnedColumn");
    assert!(why.contains("column 19 of platform table 'Report Metadata'"), "{why}");
    assert!(
        !matches!(o.iter().find(|(n, _)| n == "ReadsAPinnedColumn").map(|(_, o)| o), Some(Outcome::NotRun(w)) if w.contains("column")),
        "{o:?}"
    );
}

// Business Foundation's table extensions on "Source Code" declare fields with `ObsoleteState = Moved`; Base
// Application's Dimension Management scans the Field table for all tables. A moved field has no row in the Field
// table, a pending one has (corpus:"PX2 Misc Probe"/FieldTable_MovedAndPendingField, BC 27.5 and 29.0).
#[test]
fn a_moved_field_has_no_row_in_the_field_table_and_a_scan_of_all_fields_runs() {
    let o = outcomes(
        r#"table 50001 "Moved Host" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
tableextension 50002 "Moved Ext" extends "Moved Host" { fields {
  field(50000; Gone; Boolean) { ObsoleteState = Moved; ObsoleteReason = 'x'; ObsoleteTag = '1'; MovedTo = '437dbf0e-84ff-417a-965d-ed2bb9650972'; }
  field(50001; Soon; Boolean) { ObsoleteState = Pending; ObsoleteReason = 'x'; ObsoleteTag = '1'; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure ScansAllFields() var F: Record Field; begin F.SetRange(Class, F.Class::Normal); if F.FindSet() then repeat until F.Next() = 0; end;
  [Test] procedure MovedHasNoRow() var F: Record Field; begin F.SetRange(TableNo, 50001); F.SetRange("No.", 50000); if F.FindFirst() then Error('moved field listed'); end;
  [Test] procedure PendingHasARow() var F: Record Field; begin F.SetRange(TableNo, 50001); F.SetRange("No.", 50001); if not F.FindFirst() then Error('pending field missing'); end; }"#,
    );
    passes(&o, "ScansAllFields");
    passes(&o, "MovedHasNoRow");
    passes(&o, "PendingHasARow");
}

// A field with ObsoleteState = PendingMove has a Field row whose ObsoleteState is ordinal 3, beyond the members
// No,Pending,Removed of Field.ObsoleteState: Format prints `3`, and a filter `<> Removed` keeps the row. Windows BC 29.0
// probe (corpus branch winprobe-wc6, tests/wc6-probe/ContosoProbe.al, cu 61320 CS_FieldRowPendingMove), assumption
// field-obsolete-state-pending-move. Power BI Report embeddings' PowerBI Reports Setup."Subs. Billing Report Name";
// Dimension Management.FillNormalFieldBuffer scans the Field table with that filter.
#[test]
fn a_pending_move_field_has_a_field_row_with_obsolete_state_3() {
    let o = outcomes(
        r#"table 50001 "Pm Host" { fields { field(1; Id; Integer) { }
  field(3; Moving; Text[30]) { ObsoleteState = PendingMove; ObsoleteReason = 'Moved to another app.'; ObsoleteTag = '1.0'; MovedTo = '437dbf0e-84ff-417a-965d-ed2bb9650972'; } }
  keys { key(PK; Id) { } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Row() var F: Record Field; s: Text; begin
    if not F.Get(50001, 3) then Error('no row');
    s := Format(F.ObsoleteState) + '/' + Format(F.ObsoleteState, 0, 2) + '/' + F.ObsoleteReason;
    if s <> '3/3/Moved to another app.' then Error(s); end;
  [Test] procedure NotRemovedKeepsIt() var F: Record Field; n: Integer; begin
    F.SetRange(TableNo, 50001); F.SetRange(Class, F.Class::Normal); n := F.Count();
    F.SetFilter(ObsoleteState, '<>%1', F.ObsoleteState::Removed);
    if (F.Count() <> n) or (n < 2) then Error(Format(F.Count()) + '/' + Format(n));
    F.SetRange("No.", 3); if not F.FindFirst() then Error('not found'); end; }"#,
    );
    passes(&o, "Row");
    passes(&o, "NotRemovedKeepsIt");
}

// The Field table answers the rowversion row (No. 0, `timestamp`, BigInteger, Normal, Len 8, Enabled) only to a FieldName
// filter, on a table with a key over SystemRowVersion and on one without (corpus:"LT AJ Misc"/QT_FieldTable_NoKeyOnRowVersion_Control, helper
// QtFieldTableAnswers corpus:"LT AJ Misc"/QtFieldTableAnswers). Get(table, 0), a No. = 0 filter, a Type filter, a FieldName filter on another name and a
// TableNo-only scan do not see it (same helper; RaFieldScan corpus:"LT AJ Misc"/RA_FieldTable_ScanByTableNo_OwnKeyOnRowVersion, corpus:"LT AJ Misc"/RA_FieldTable_ScanByTableNo_KeyOnRowVersionFromTableExtension, corpus:"LT AJ Misc"/RA_FieldTable_ScanByTableNo_NoKeyOnRowVersion_Control; metadata/W6FieldKeyRows.al:263-270). Only the shape
// TableNo plus FieldName = 'timestamp' (:405-406) is pinned: another filter next to them, or a pattern, is refused.
#[test]
fn the_rowversion_row_of_the_field_table_answers_only_a_fieldname_filter() {
    let o = outcomes(
        r#"table 50003 "Rv Host" { fields { field(1; Id; Integer) { } field(2; Txt; Text[10]) { } }
  keys { key(PK; Id) { } key(Rv; SystemRowVersion) { } } }
table 50004 "No Rv" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50000 "T" { Subtype = Test;
  local procedure Answers(Tab: Integer): Text var F: Record Field; s: Text; begin
    if F.Get(Tab, 0) then s := 'found|' else s := 'not found|';
    F.SetRange(TableNo, Tab); F.SetRange(FieldName, 'timestamp');
    if F.FindSet() then repeat s += Format(F."No.") + ':' + F.FieldName + ':' + Format(F.Type) + ':' + Format(F.Class) + ':' + Format(F.Len) + ':' + Format(F.Enabled) + ';'; until F.Next() = 0;
    F.SetRange(FieldName, 'SystemRowVersion'); s += '|' + Format(F.Count());
    F.SetRange(FieldName); F.SetRange("No.", 0); s += '|' + Format(F.Count());
    F.SetRange("No."); F.SetRange(Type, F.Type::BigInteger); s += '|' + Format(F.Count());
    F.SetRange(Type); F.FindFirst(); s += '|' + Format(F."No.");
    exit(s); end;
  [Test] procedure WithKey() begin if Answers(50003) <> 'not found|0:timestamp:BigInteger:Normal:8:Yes;|0|0|0|1' then Error(Answers(50003)); end;
  [Test] procedure WithoutKey() begin if Answers(50004) <> 'not found|0:timestamp:BigInteger:Normal:8:Yes;|0|0|0|1' then Error(Answers(50004)); end;
  [Test] procedure OtherName() var F: Record Field; begin F.SetRange(TableNo, 50003); F.SetRange(FieldName, 'Txt'); F.FindFirst(); if F."No." <> 2 then Error('wrong'); end;
  [Test] procedure Pattern() var F: Record Field; begin F.SetRange(TableNo, 50003); F.SetFilter(FieldName, 'time*'); if F.Count() = 0 then; end;
  [Test] procedure ExtraFilter() var F: Record Field; begin F.SetRange(TableNo, 50004); F.SetRange(FieldName, 'timestamp'); F.SetRange(Class, F.Class::Normal); if F.Count() = 0 then; end;
  [Test] procedure UnpinnedColumn() var F: Record Field; begin F.SetRange(TableNo, 50004); F.SetRange(FieldName, 'timestamp'); F.FindFirst(); if IsNullGuid(F."App Package ID") then; end; }"#,
    );
    // A wildcard filter on the name does not see the row, and a Class filter next to the name keeps it
    // (corpus:"LT AJ Misc"/SG_FieldTable_RowVersion_NameWithOtherFilters, expected at corpus:"LT AJ Misc"/SG_FieldTable_RowVersion_NameWithOtherFilters).
    for t in ["WithKey", "WithoutKey", "OtherName", "Pattern", "ExtraFilter"] {
        passes(&o, t);
    }
    // Field Caption of the row is pinned (corpus:"LT AJ Misc"/SgAllColumns, corpus:"LT AJ Misc"/SG_FieldTable_RowVersion_AllColumns); App Package ID is not.
    let why = not_run(&o, "UnpinnedColumn");
    assert!(why.contains("timestamp"), "UnpinnedColumn: {why}");
}

// An alternative of names does not see the rowversion row (corpus:"LT FTS Timestamp Row Types"/ObserveTable with
// corpus:"LT FTS Timestamp Row Types"/FieldTable_TimestampRow_OwnTemporaryTypeTable, `timestamp|Id`), nor does one wildcard (corpus:"LT FTS Timestamp Row Types"/ObserveTable with corpus:"LT FTS Timestamp Row Types"/FieldTable_TimestampRow_OwnTemporaryTypeTable) or one case-insensitive name (corpus:"LT AJ Misc"/SG_FieldTable_RowVersion_NameWithOtherFilters). An
// alternative with a wildcard or a case-insensitive part is not pinned and refuses (review of pull request 7828).
#[test]
fn an_alternative_with_a_wildcard_or_a_case_insensitive_name_refuses_on_the_rowversion_row() {
    let o = outcomes(
        r#"table 50005 "Fna Row" { fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { } } }
codeunit 50000 "T" { Subtype = Test;
  local procedure Rows(F: Text): Text var Fld: Record Field; R: Text; begin
    Fld.SetRange(TableNo, 50005); Fld.SetFilter(FieldName, F);
    if Fld.FindSet() then repeat R += Format(Fld."No.") + ':' + Fld.FieldName + ';'; until Fld.Next() = 0;
    exit(R); end;
  [Test] procedure TwoNames() begin if Rows('timestamp|Id') <> '1:Id;' then Error('got %1', Rows('timestamp|Id')); end;
  [Test] procedure NameOrWildcard() begin Rows('timestamp|*Na*'); end;
  [Test] procedure WildcardOrWildcard() begin Rows('*stamp*|*Na*'); end;
  [Test] procedure NameOrCaseInsensitive() begin Rows('timestamp|@TIMESTAMP'); end; }"#,
    );
    passes(&o, "TwoNames");
    for t in ["NameOrWildcard", "WildcardOrWildcard", "NameOrCaseInsensitive"] {
        let why = not_run(&o, t);
        assert!(why.contains("alternative"), "{t}: {why}");
    }
}

// al-runner issue 8462: an alternative of names and wildcards none of which matches `timestamp`, with or without regard
// to case, cannot keep the rowversion row whether or not its lookup sees it, so the other rows are answered as on main
// before the row existed. A part that matches `timestamp` in any case, and a part of other letters, still refuse.
#[test]
fn an_alternative_that_cannot_match_timestamp_answers_without_the_rowversion_row() {
    let o = outcomes(
        r#"table 50110 "FW Entry" { fields { field(1; "Entry No."; Integer) { } field(2; Description; Text[100]) { }
  field(10; KeyField1; Code[50]) { } field(11; KeyField2; Code[50]) { } } keys { key(PK; "Entry No.") { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  local procedure Rows(F: Text): Text var Fld: Record Field; R: Text; begin
    Fld.SetRange(TableNo, Database::"FW Entry"); Fld.SetFilter(FieldName, F); Fld.SetLoadFields("No.", FieldName);
    if Fld.FindSet() then repeat R += Fld.FieldName + ';'; until Fld.Next() = 0;
    exit(R); end;
  [Test] procedure ReporterShape() var Fld: Record Field; R: Text; begin
    Fld.SetRange(TableNo, Database::"FW Entry"); Fld.SetFilter(FieldName, '%1|%2', 'Description', 'KeyField*');
    if Fld.FindSet() then repeat R += Fld.FieldName + ';'; until Fld.Next() = 0;
    if R <> 'Description;KeyField1;KeyField2;' then Error('got %1', R);
    if Fld.Count() <> 3 then Error('count %1', Fld.Count()); end;
  [Test] procedure CaseInsensitivePart() begin if Rows('Description|@keyfield*') <> 'Description;KeyField1;KeyField2;' then Error('got %1', Rows('Description|@keyfield*')); end;
  [Test] procedure WildcardMatchesTimestamp() begin Rows('Description|*stamp'); end;
  [Test] procedure WildcardMatchesTimestampWithoutCase() begin Rows('Description|TIME*'); end;
  [Test] procedure NameIsTimestampWithoutCase() begin Rows('TIMESTAMP|Key*'); end;
  [Test] procedure PartOfOtherLetters() begin Rows('Beschreibung|Schlüssel*'); end; }"#,
    );
    passes(&o, "ReporterShape");
    passes(&o, "CaseInsensitivePart");
    for t in [
        "WildcardMatchesTimestamp",
        "WildcardMatchesTimestampWithoutCase",
        "NameIsTimestampWithoutCase",
        "PartOfOtherLetters",
    ] {
        let why = not_run(&o, t);
        assert!(why.contains("alternative"), "{t}: {why}");
    }
}

// The rowversion row is pinned for TableType Normal, Temporary and CRM and for the platform tables User, Field, Integer and Date
// (corpus:"LT FTS Timestamp Row Types"); another TableType and another platform table refuse.
#[test]
fn the_rowversion_row_of_an_unpinned_table_type_refuses() {
    let o = outcomes(
        r#"table 50006 "Tt Temp" { TableType = Temporary; fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
table 50007 "Tt Ext" { TableType = ExternalSQL; fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50000 "T" { Subtype = Test;
  local procedure Count(Tab: Integer): Integer var Fld: Record Field; begin
    Fld.SetRange(TableNo, Tab); Fld.SetRange(FieldName, 'timestamp'); exit(Fld.Count()); end;
  [Test] procedure Temporary() begin if Count(50006) <> 1 then Error('got %1', Count(50006)); end;
  [Test] procedure ExternalSql() begin Count(50007); end;
  [Test] procedure CompanyTable() begin Count(2000000006); end; }"#,
    );
    passes(&o, "Temporary");
    for t in ["ExternalSql", "CompanyTable"] {
        let why = not_run(&o, t);
        assert!(why.contains("pinned only for tables with TableType"), "{t}: {why}");
    }
}

#[test]
fn registry_providers_are_virtual_or_stored() {
    for (_, name, p) in REGISTRY {
        assert!(matches!(p, Provider::Virtual(_) | Provider::Stored), "{name}");
    }
}

fn passes(o: &[(String, Outcome)], test: &str) {
    match o.iter().find(|(n, _)| n == test).map(|(_, o)| o) {
        Some(Outcome::Pass) => {}
        other => panic!("{test} was expected to pass, got {other:?}"),
    }
}

#[test]
fn the_session_starts_with_its_company_user_and_super_row() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure CompanyRow() var C: Record Company; begin if not C.Get(CompanyName()) then Error('no company row'); end;
  [Test] procedure UserRow() var U: Record User; begin if not U.Get(UserSecurityId()) then Error('no user row'); if U."User Name" <> UserId() then Error('name %1', U."User Name"); end;
  [Test] procedure SuperRow() var A: Record "Access Control"; begin A.SetRange("User Security ID", UserSecurityId()); A.SetRange("Role ID", 'SUPER'); if A.IsEmpty() then Error('no SUPER'); end; }"#,
    );
    for t in ["CompanyRow", "UserRow", "SuperRow"] {
        passes(&o, t);
    }
}

#[test]
fn record_links_are_rows_of_the_record_link_table() {
    let o = outcomes(
        r#"table 50001 "Host" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure AddHasDelete() var H: Record "Host"; L: Record "Record Link"; Id: Integer; begin
    H."No." := 1; H.Insert();
    if H.HasLinks() then Error('links before');
    Id := H.AddLink('https://example.com', 'D');
    if not H.HasLinks() then Error('no links after AddLink');
    L.Get(Id);
    if L.URL1 <> 'https://example.com' then Error('url');
    H.DeleteLinks();
    if H.HasLinks() then Error('links after DeleteLinks');
  end; }"#,
    );
    passes(&o, "AddHasDelete");
}

// Gen. Jnl.-Post Line PostBankAcc does `BankAccLedgEntry.CopyLinks(GenJnlLine)` for a journal line without links, in
// about 330 Microsoft tests: the copy of nothing is nothing, not the "There is no Record Link within the filter" error
// an unused FindSet would raise.
#[test]
fn copying_the_links_of_a_record_without_links_copies_nothing() {
    let o = outcomes(
        r#"table 50001 "Host" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure CopyNothing() var A: Record "Host"; B: Record "Host"; begin
    A."No." := 1; A.Insert(); B."No." := 2; B.Insert();
    B.CopyLinks(A);
    if B.HasLinks() then Error('links appeared');
    A.AddLink('https://example.com', 'D');
    B.CopyLinks(A);
    if not B.HasLinks() then Error('links not copied');
  end; }"#,
    );
    passes(&o, "CopyNothing");
}

/// Corpus PR 2687, codeunit "WB6 Rename Company Tests": a `Rename` of a record that `ChangeCompany` or
/// `RecordRef.Open` moved to another company moves that company's links of a per-company table, and every link of
/// another table. Every pass is flagged.
#[test]
fn a_rename_in_another_company_moves_that_companys_links() {
    let src = r#"table 50001 "Host" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50002 "Shared" { DataPerCompany = false; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  local procedure Company() var C: Record Company; L: Record "Record Link"; H: Record "Host"; S: Record "Shared"; begin
    if not C.Get('OTHER CO') then begin C.Name := 'OTHER CO'; C.Insert(); end;
    L.DeleteAll(); H.DeleteAll(); S.DeleteAll(); H.ChangeCompany('OTHER CO'); H.DeleteAll(); end;
  local procedure Other(var H: Record "Host") begin H.ChangeCompany('OTHER CO'); H."No." := 1; H.Insert(); end;
  local procedure Link(Id: RecordId; Tag: Text; Co: Text) var L: Record "Record Link"; begin
    L."Record ID" := Id; L.URL1 := Tag; L.Company := Co; L."Link ID" := 0; L.Insert(); end;
  local procedure Keys() T: Text var L: Record "Record Link"; begin
    if L.FindSet() then repeat T += L.URL1 + '@' + Format(L."Record ID") + ';'; until L.Next() = 0; end;
  local procedure Expect(Want: Text) begin if Keys() <> Want then Error('links %1', Keys()); end;
  [Test] procedure NoLinks() var H: Record "Host"; begin Company(); Other(H); H.Rename(2); Expect(''); end;
  [Test] procedure EveryCompany() var H, Home: Record "Host"; begin Company(); Other(H); Home."No." := 1; Home.Insert();
    Link(H.RecordId(), 'o1', 'OTHER CO'); Link(Home.RecordId(), 'h', CompanyName()); Link(H.RecordId(), 'blank', ''); Link(H.RecordId(), 'o2', 'OTHER CO');
    H.Rename(2); Expect('o1@Host: 2;h@Host: 1;blank@Host: 1;o2@Host: 2;'); H.Rename(3); Expect('o1@Host: 3;h@Host: 1;blank@Host: 1;o2@Host: 3;'); end;
  [Test] procedure OnlyHomeLinks() var H, Home: Record "Host"; begin Company(); Other(H); Home."No." := 1; Home.Insert(); Home.AddLink('h', 'H');
    H.Rename(2); Expect('h@Host: 1;'); end;
  [Test] procedure SharedTable() var S: Record "Shared"; begin Company(); S.ChangeCompany('OTHER CO'); S."No." := 1; S.Insert();
    Link(S.RecordId(), 'h', CompanyName()); Link(S.RecordId(), 'o', 'OTHER CO'); Link(S.RecordId(), 'blank', '');
    S.Rename(2); Expect('h@Shared: 2;o@Shared: 2;blank@Shared: 2;'); end;
  [Test] procedure ByRecordRef() var H: Record "Host"; R: RecordRef; K: FieldRef; begin Company(); Other(H); Link(H.RecordId(), 'o', 'OTHER CO');
    R.Open(Database::"Host", false, 'OTHER CO'); K := R.Field(1); K.Value := 1; R.Find('='); R.Rename(2); Expect('o@Host: 2;'); R.Close();
    R.Open(Database::"Host"); R.ChangeCompany('OTHER CO'); K := R.Field(1); K.Value := 2; R.Find('='); R.Rename(3); Expect('o@Host: 3;'); end;
  [Test] procedure TemporaryNoLinks() var H: Record "Host" temporary; begin Company(); H.ChangeCompany('OTHER CO'); H."No." := 1; H.Insert(); H.Rename(2); Expect(''); end;
  [Test] procedure TemporaryWithLinks() var H: Record "Host" temporary; begin Company(); H.ChangeCompany('OTHER CO'); H."No." := 1; H.Insert();
    Link(H.RecordId(), 'o', 'OTHER CO'); H.Rename(2); end; }"#;
    let out = ext_event_hits(src, None);
    let get = |n: &str| out.iter().find(|(x, _, _)| x == n).cloned().expect(n);
    const ID: &str = "rename-other-company-moves-links";
    for t in [
        "NoLinks",
        "TemporaryNoLinks",
        "EveryCompany",
        "OnlyHomeLinks",
        "SharedTable",
        "ByRecordRef",
    ] {
        let (_, o, ids) = get(t);
        assert_eq!(o, Outcome::Pass, "{t}");
        assert!(ids.contains(&ID), "{t} not flagged");
    }
    let (_, o, _) = get("TemporaryWithLinks");
    assert!(
        matches!(&o, Outcome::NotRun(why) if why.contains("Rename of a temporary record in another company")),
        "{o:?}"
    );
}

/// Corpus PR 2687, codeunit "WB7 Rename Cascade Tests": a `Rename` of a `DataPerCompany = false` row reaches the
/// related rows of every company, and a related row whose primary key the rename changes takes its record links along,
/// those of its own company for a per-company table and every one for another. A pass is flagged only when rows of
/// another company exist, or a link moved.
#[test]
fn a_rename_takes_related_rows_of_every_company_and_their_links_along() {
    let src = r#"table 50001 "Shared" { DataPerCompany = false; fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50002 "Line" { fields { field(1; Ref; Code[10]) { TableRelation = "Shared"; } field(2; "No."; Integer) { } } keys { key(PK; Ref, "No.") { Clustered = true; } } }
table 50003 "Host" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50004 "Sub" { fields { field(1; Ref; Code[10]) { TableRelation = "Host"; } field(2; "No."; Integer) { } } keys { key(PK; Ref, "No.") { Clustered = true; } } }
table 50005 "SharedSub" { DataPerCompany = false; fields { field(1; Ref; Code[10]) { TableRelation = "Host"; } field(2; "No."; Integer) { } } keys { key(PK; Ref, "No.") { Clustered = true; } } }
table 50006 "Wide" { DataPerCompany = false; fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50007 "Narrow" { fields { field(1; E; Integer) { } field(2; Ref; Code[2]) { TableRelation = "Wide"; } } keys { key(PK; E) { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure KeyDoesNotConvert() var W: Record "Wide"; N: Record "Narrow"; C: Record Company; begin
    if not C.Get('OTHER CO') then begin C.Name := 'OTHER CO'; C.Insert(); end;
    W.DeleteAll(); W."No." := 'A'; W.Insert(); N.ChangeCompany('OTHER CO'); N.DeleteAll(); N.E := 1; N.Ref := 'A'; N.Insert(); W.Rename('LONGKEY'); end;
  local procedure Company() var C: Record Company; L: Record "Record Link"; P: Record "Shared"; N: Record "Line"; H: Record "Host"; S: Record "Sub"; X: Record "SharedSub"; begin
    if not C.Get('OTHER CO') then begin C.Name := 'OTHER CO'; C.Insert(); end;
    L.DeleteAll(); P.DeleteAll(); N.DeleteAll(); H.DeleteAll(); S.DeleteAll(); X.DeleteAll();
    N.ChangeCompany('OTHER CO'); N.DeleteAll(); H.ChangeCompany('OTHER CO'); H.DeleteAll(); S.ChangeCompany('OTHER CO'); S.DeleteAll(); end;
  local procedure Link(Id: RecordId; Tag: Text; Co: Text) var L: Record "Record Link"; begin
    L."Record ID" := Id; L.URL1 := Tag; L.Company := Co; L."Link ID" := 0; L.Insert(); end;
  local procedure Keys() T: Text var L: Record "Record Link"; begin
    if L.FindSet() then repeat T += L.URL1 + '@' + Format(L."Record ID") + ';'; until L.Next() = 0; end;
  local procedure Line(Co: Text) var N: Record "Line"; begin N.ChangeCompany(Co); N.Ref := 'A'; N."No." := 1; N.Insert(); end;
  local procedure RefOf(Co: Text): Text var N: Record "Line"; begin N.ChangeCompany(Co); if N.FindFirst() then exit(N.Ref); end;
  local procedure Shared(Switched: Boolean; Home: Boolean; Other: Boolean) var P: Record "Shared"; begin
    Company(); P."No." := 'A'; P.Insert();
    if Home then Line(CompanyName()); if Other then Line('OTHER CO');
    if Switched then P.ChangeCompany('OTHER CO');
    P.Get('A'); P.Rename('B');
    if Home and (RefOf(CompanyName()) <> 'B') then Error('home %1', RefOf(CompanyName()));
    if Other and (RefOf('OTHER CO') <> 'B') then Error('other %1', RefOf('OTHER CO')); end;
  [Test] procedure SwitchedBoth() begin Shared(true, true, true); end;
  [Test] procedure PlainHomeOnly() begin Shared(false, true, false); end;
  local procedure ChildLinks(Switched: Boolean) var H: Record "Host"; S: Record "Sub"; X: Record "SharedSub"; Want: Text; begin
    Company();
    if Switched then begin H.ChangeCompany('OTHER CO'); S.ChangeCompany('OTHER CO'); end;
    H."No." := 'A'; H.Insert(); S.Ref := 'A'; S."No." := 1; S.Insert(); X.Ref := 'A'; X."No." := 1; X.Insert();
    Link(S.RecordId(), 'h', CompanyName()); Link(S.RecordId(), 'o', 'OTHER CO'); Link(S.RecordId(), 'b', '');
    Link(X.RecordId(), 'xh', CompanyName()); Link(X.RecordId(), 'xo', 'OTHER CO'); Link(X.RecordId(), 'xb', '');
    H.Rename('B');
    if Switched then Want := 'h@Sub: A,1;o@Sub: B,1;b@Sub: A,1;xh@SharedSub: B,1;xo@SharedSub: B,1;xb@SharedSub: B,1;'
    else Want := 'h@Sub: A,1;o@Sub: A,1;b@Sub: A,1;xh@SharedSub: A,1;xo@SharedSub: A,1;xb@SharedSub: A,1;';
    if Keys() <> Want then Error('links %1', Keys()); end;
  [Test] procedure ChildLinksOwn() begin ChildLinks(false); end;
  [Test] procedure ChildLinksSwitched() begin ChildLinks(true); end;
  [Test] procedure ChildWithoutLinks() var H: Record "Host"; S: Record "Sub"; begin
    Company(); H."No." := 'A'; H.Insert(); S.Ref := 'A'; S."No." := 1; S.Insert(); H.Rename('B');
    if not S.Get('B', 1) then Error('not followed'); end;
  [Test] procedure PlainBoth() begin Shared(false, true, true); end;
  [Test] procedure PlainOtherOnly() begin Shared(false, false, true); end; }"#;
    let out = ext_event_hits(src, None);
    let get = |n: &str| out.iter().find(|(x, _, _)| x == n).cloned().expect(n);
    const WALK: &str = "rename-shared-row-walks-every-company";
    const LINKS: &str = "rename-followed-row-moves-links";
    for t in ["PlainBoth", "PlainOtherOnly"] {
        let (_, o, _) = get(t);
        assert!(
            matches!(&o, Outcome::NotRun(why) if why.contains("holds rows in another company")),
            "{t}: {o:?}"
        );
    }
    for (t, walk, links) in [
        ("SwitchedBoth", true, false),
        ("PlainHomeOnly", false, false),
        ("ChildLinksOwn", false, false),
        ("ChildLinksSwitched", false, true),
        ("ChildWithoutLinks", false, false),
    ] {
        let (_, o, ids) = get(t);
        assert_eq!(o, Outcome::Pass, "{t}");
        assert_eq!((ids.contains(&WALK), ids.contains(&LINKS)), (walk, links), "{t}");
    }
    let (_, o, _) = get("KeyDoesNotConvert");
    assert!(
        matches!(&o, Outcome::NotRun(why) if why.contains("holds rows in another company")),
        "{o:?}"
    );
}

/// Corpus PR 2687, codeunit "WB7 Rename Cascade Tests" (Triggers_*): a table extension's `OnAfterRename` runs while the
/// related rows still hold the old value; then each related row raises `OnAfterModifyEvent` (xRec with the new value) or,
/// when its key changes, `OnAfterRenameEvent` (xRec with the old key), RunTrigger false; then the renamed table's
/// `OnAfterRenameEvent`. The Before events of related rows are not measured: none is raised, and only a subscriber of one flags the pass.
#[test]
fn a_rename_raises_the_related_rows_events_after_the_extensions_on_after_rename() {
    let src = r#"table 50001 "Host" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50002 "Sub" { fields { field(1; "No."; Integer) { } field(2; Ref; Code[10]) { TableRelation = "Host"; } } keys { key(PK; "No.") { Clustered = true; } } }
table 50003 "Line" { fields { field(1; Ref; Code[10]) { TableRelation = "Host"; } field(2; "No."; Integer) { } } keys { key(PK; Ref, "No.") { Clustered = true; } } }
table 50004 "Log" { fields { field(1; "No."; Integer) { AutoIncrement = true; } field(2; T; Text[100]) { } } keys { key(PK; "No.") { } } }
table 50005 "Quiet" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50006 "QuietSub" { fields { field(1; "No."; Integer) { } field(2; Ref; Code[10]) { TableRelation = "Quiet"; } } keys { key(PK; "No.") { Clustered = true; } } }
table 50007 "Early" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50008 "EarlySub" { fields { field(1; "No."; Integer) { } field(2; Ref; Code[10]) { TableRelation = "Early"; } } keys { key(PK; "No.") { Clustered = true; } } }
table 50009 "Both" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50010 "BothLine" { fields { field(1; Ref; Code[10]) { TableRelation = "Both"; } } keys { key(PK; Ref) { Clustered = true; } } }
tableextension 50000 "Host Ext" extends "Host" {
  trigger OnAfterRename() var S: Record "Sub"; L: Codeunit "Logs"; begin S.ChangeCompany(Rec.CurrentCompany()); if S.FindFirst() then L.Add('ext ' + S.Ref) else L.Add('ext'); end; }
codeunit 50001 "Logs" {
  procedure Add(T: Text) var L: Record "Log"; begin L.T := CopyStr(T, 1, 100); L.Insert(); end;
  [EventSubscriber(ObjectType::Table, Database::"Sub", OnAfterModifyEvent, '', false, false)] local procedure Modified(var Rec: Record "Sub"; var xRec: Record "Sub"; RunTrigger: Boolean)
  begin if RunTrigger then Add('trigger'); Add('modify ' + xRec.Ref + '>' + Rec.Ref + ' ' + Format(Rec."No.")); end;
  [EventSubscriber(ObjectType::Table, Database::"Line", OnAfterRenameEvent, '', false, false)] local procedure Renamed(var Rec: Record "Line"; var xRec: Record "Line"; RunTrigger: Boolean)
  begin if RunTrigger then Add('trigger'); Add('rename ' + xRec.Ref + '>' + Rec.Ref); end;
  [EventSubscriber(ObjectType::Table, Database::"Host", OnAfterRenameEvent, '', false, false)] local procedure Hosted(var Rec: Record "Host"; var xRec: Record "Host")
  begin Add('after ' + xRec."No." + '>' + Rec."No."); end;
  [EventSubscriber(ObjectType::Table, Database::"EarlySub", OnBeforeModifyEvent, '', false, false)] local procedure Before(var Rec: Record "EarlySub")
  begin Add('before'); end;
  [EventSubscriber(ObjectType::Table, Database::"BothLine", OnBeforeRenameEvent, '', false, false)] local procedure BeforeKey(var Rec: Record "BothLine")
  begin Add('before'); end;
  [EventSubscriber(ObjectType::Table, Database::"BothLine", OnAfterRenameEvent, '', false, false)] local procedure AfterKey(var Rec: Record "BothLine"; var xRec: Record "BothLine")
  begin Add('rename ' + xRec.Ref + '>' + Rec.Ref); end; }
codeunit 50000 "T" { Subtype = Test;
  local procedure Log() T: Text var L: Record "Log"; begin if L.FindSet() then repeat T += L.T + ';'; until L.Next() = 0; L.DeleteAll(); end;
  local procedure Company() var C: Record Company; L: Record "Log"; begin
    if not C.Get('OTHER CO') then begin C.Name := 'OTHER CO'; C.Insert(); end; L.DeleteAll(); end;
  local procedure Run(Switched: Boolean; Rows: Boolean; Want: Text) var H: Record "Host"; S: Record "Sub"; N: Record "Line"; Got: Text; begin
    Company(); if Switched then begin H.ChangeCompany('OTHER CO'); S.ChangeCompany('OTHER CO'); N.ChangeCompany('OTHER CO'); end;
    H.DeleteAll(); S.DeleteAll(); N.DeleteAll(); H."No." := 'A'; H.Insert();
    if Rows then begin S."No." := 1; S.Ref := 'A'; S.Insert(); S."No." := 2; S.Insert(); N.Ref := 'A'; N."No." := 1; N.Insert(); end;
    H.Rename('B'); Got := Log(); if Got <> Want then Error('%1', Got); end;
  [Test] procedure Own() begin Run(false, true, 'ext B;after A>B;'); end;
  [Test] procedure Switched() var L: Record "Record Link"; begin Run(true, true, 'ext A;modify B>B 1;modify B>B 2;rename A>B;after A>B;'); end;
  local procedure Shape(Switched: Boolean; NewNo: Code[10]) var H: Record "Acting"; S: Record "ActingSub"; begin
    Company(); if Switched then begin H.ChangeCompany('OTHER CO'); S.ChangeCompany('OTHER CO'); end;
    H.DeleteAll(); S.DeleteAll(); H."No." := 'A'; H.Insert(); S."No." := 1; S.Ref := 'A'; S.Insert(); H.Rename(NewNo); end;
  [Test] procedure OwnRewrite() begin Shape(false, 'REWRITE'); end;
  [Test] procedure OwnDelete() begin Shape(false, 'DELETE'); end;
  [Test] procedure OwnRaise() begin Shape(false, 'RAISE'); end;
  [Test] procedure SwitchedRaise() begin asserterror Shape(true, 'RAISE'); if GetLastErrorText() <> 'found' then Error('%1', GetLastErrorText()); end;
  [Test] procedure SwitchedRead() begin Shape(true, 'READ'); end;
  [Test] procedure NoRows() begin Run(false, false, 'ext;after A>B;'); end;
  [Test] procedure NoListeners() var H: Record "Quiet"; S: Record "QuietSub"; begin
    H."No." := 'A'; H.Insert(); S."No." := 1; S.Ref := 'A'; S.Insert(); H.Rename('B'); S.Get(1); if S.Ref <> 'B' then Error('not followed'); end;
  [Test] procedure BeforeAndAfter() var H: Record "Both"; N: Record "BothLine"; Got: Text; begin
    Company(); H."No." := 'A'; H.Insert(); N.Ref := 'A'; N.Insert(); H.Rename('B'); Got := Log(); if Got <> '' then Error('%1', Got); end;
  [Test] procedure OnlyBefore() var H: Record "Early"; S: Record "EarlySub"; begin
    Company(); H."No." := 'A'; H.Insert(); S."No." := 1; S.Ref := 'A'; S.Insert(); H.Rename('B'); if Log() <> '' then Error('raised'); end;
  [Test] procedure SwitchedRewrite() begin Shape(true, 'REWRITE'); end;
  [Test] procedure SwitchedDelete() begin Shape(true, 'DELETE'); end;
  [Test] procedure SwitchedAgain() begin Shape(true, 'AGAIN'); end;
  [Test] procedure SwitchedWriteRaise() begin asserterror Shape(true, 'WRITERAISE'); end; }
table 50011 "Acting" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50012 "ActingSub" { fields { field(1; "No."; Integer) { } field(2; Ref; Code[10]) { TableRelation = "Acting"; } field(3; Note; Code[10]) { } } keys { key(PK; "No.") { Clustered = true; } } }
tableextension 50001 "Acting Ext" extends "Acting" {
  trigger OnAfterRename() var S: Record "ActingSub"; begin S.ChangeCompany(Rec.CurrentCompany()); S.SetRange(Ref, xRec."No.");
    case Rec."No." of 'REWRITE': S.ModifyAll(Note, 'X'); 'DELETE': S.DeleteAll(); 'RAISE': if not S.IsEmpty() then Error('found'); 'AGAIN': Rec.Rename('C');
      'WRITERAISE': begin S.ModifyAll(Note, 'X'); Error('found'); end; end; end; }"#;
    let out = ext_event_hits(src, None);
    let get = |n: &str| out.iter().find(|(x, _, _)| x == n).cloned().expect(n);
    const EVENTS: &str = "rename-raises-related-row-events";
    const ORDER: &str = "rename-ext-after-runs-before-related-rows";
    // The session company keeps what it did: clean, the related rows first and no event of theirs.
    for t in [
        "Own",
        "OwnRewrite",
        "OwnDelete",
        "OwnRaise",
        "NoRows",
        "NoListeners",
        "OnlyBefore",
        "BeforeAndAfter",
    ] {
        let (_, o, ids) = get(t);
        assert_eq!(o, Outcome::Pass, "{t}");
        assert!(ids.is_empty(), "{t}: {ids:?}");
    }
    for (t, events) in [("Switched", true), ("SwitchedRaise", false), ("SwitchedRead", false)] {
        let (_, o, ids) = get(t);
        assert_eq!(o, Outcome::Pass, "{t}");
        assert_eq!((ids.contains(&EVENTS), ids.contains(&ORDER)), (events, true), "{t}");
    }
    for t in [
        "SwitchedRewrite",
        "SwitchedDelete",
        "SwitchedAgain",
        "SwitchedWriteRaise",
    ] {
        let (_, o, _) = get(t);
        assert!(
            matches!(&o, Outcome::NotRun(why) if why.contains("OnAfterRename wrote")),
            "{t}: {o:?}"
        );
    }
}

#[test]
fn date_and_time_zone_and_windows_language_answer_from_their_pins() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure MondayWeek() var D: Record Date; begin D.SetRange("Period Type", D."Period Type"::Week); D.SetRange("Period Start", DMY2Date(19, 1, 2026)); if not D.FindFirst() then Error('no week'); if D."Period No." <> 4 then Error('week %1', D."Period No."); end;
  [Test] procedure ZonesNumbered() var Z: Record "Time Zone"; N: Integer; begin if Z.Count() < 2 then Error('few'); Z.FindSet(); repeat N += 1; if Z."No." <> N then Error('gap'); until Z.Next() = 0; end;
  [Test] procedure English() var W: Record "Windows Language"; begin if not W.Get(1033) then Error('no 1033'); if W."Language Tag" <> 'en-US' then Error('tag'); if W.Get(999999) then Error('999999'); end; }"#,
    );
    for t in ["MondayWeek", "ZonesNumbered", "English"] {
        passes(&o, t);
    }
}

/// A major the corpus table of Windows Language (corpus:"LT Y39 WinLang Table", BC 27 to 29) does not cover: the
/// runtime keeps its older rows for it, and the tests of those rows run on it (`al_test_cli::windows_language`).
const FALLBACK_BC: &str = "30.0.0.0";

// Windows Language: the file header of corpus:"Test Windows Language Table" pins the columns of the culture (Language ID, Primary Language
// ID, Name, Abbreviated Name, Primary CodePage, Language Tag). corpus:"LT AG Win Lang" pins more: the row
// of each of the DemoTool's 54 codes, found by Abbreviated Name with a count of 1 (QX_WindowsLanguage_ByAbbreviatedName_Part1-3),
// "Globally Enabled" true on every row (its count is the table's, corpus:"LT AG Win Lang"/QX_WindowsLanguage_GloballyEnabledAndStxFileExist) and "STX File Exist" true for 1030, 1031, 1033,
// 1036 and 2057 (corpus:"LT AG Win Lang"/QX_WindowsLanguage_GloballyEnabledAndStxFileExist), "Localization Exist" true for 1031, 1033, 1036, 1040 and 2057
// (corpus:"LT P128 Win Lang"/P128_WindowsLanguage_FlagsPerRow). Any other column, and "STX File Exist" of any other row, is refused, not answered with a blank
// (the DemoTool's Demo Data Setup."Data Language ID" TableRelation filters on both).
#[test]
fn windows_language_answers_the_pinned_columns_and_refuses_the_rest() {
    let o = outcomes_bc(
        "main",
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure PinnedColumns() var W: Record "Windows Language"; begin W.SetFilter("Language ID", '1031|1033|2057'); W.SetRange("Abbreviated Name", 'ENU'); if not W.FindFirst() then Error('no ENU'); if W."Language ID" <> 1033 then Error('id'); end;
  [Test] procedure FilterOnGloballyEnabledAndStx() var W: Record "Windows Language"; begin W.SetRange("Language ID", 1033); W.SetRange("Globally Enabled", true); W.SetRange("STX File Exist", true); if not W.FindFirst() then Error('no 1033'); if not W."STX File Exist" then Error('stx'); end;
  [Test] procedure ByAbbreviatedName() var W: Record "Windows Language"; N: Integer; begin W.SetCurrentKey("Abbreviated Name"); W.SetFilter("Abbreviated Name", 'NOR'); if W.Count() <> 1 then Error('count'); W.FindSet(); repeat N += 1; until W.Next() = 0; if N <> 1 then Error('walk'); if W."Language ID" <> 1044 then Error('id'); if W.Name <> 'Norwegian Bokmål (Norway)' then Error('name'); if W."Primary CodePage" <> '850' then Error('cp'); if W."Language Tag" <> 'nb-NO' then Error('tag'); end;
  [Test] procedure ReadOfSTXFileExistOfAnotherRow() var W: Record "Windows Language"; begin W.Get(3079); if W."STX File Exist" then; end;
  [Test] procedure FilterOnEnabled() var W: Record "Windows Language"; begin W.SetRange("Language ID", 1033); W.SetRange(Enabled, true); if W.FindFirst() then; end;
  [Test] procedure StxCountOfAKnownRange() var W: Record "Windows Language"; begin W.SetFilter("Language ID", '1031|3079'); W.SetRange("STX File Exist", true); if W.Count() = 0 then; end;
  [Test] procedure LocalizationOf1040() var W: Record "Windows Language"; begin W.Get(1040); if not W."Localization Exist" then Error('loc'); end;
  [Test] procedure LocalizationOf1030() var W: Record "Windows Language"; begin W.Get(1030); if W."Localization Exist" then; end;
  [Test] procedure AnAbbreviationNotPinned() var W: Record "Windows Language"; begin W.SetFilter("Abbreviated Name", 'ARA'); if W.FindFirst() then; end; }"#,
        al_sema::check::Roots::default(),
        FALLBACK_BC,
    );
    for t in [
        "PinnedColumns",
        "FilterOnGloballyEnabledAndStx",
        "ByAbbreviatedName",
        "LocalizationOf1040",
    ] {
        passes(&o, t);
    }
    for t in [
        "ReadOfSTXFileExistOfAnotherRow",
        "FilterOnEnabled",
        "StxCountOfAKnownRange",
        "AnAbbreviationNotPinned",
        "LocalizationOf1030",
    ] {
        let why = not_run(&o, t);
        assert!(
            why.contains("Windows Language") || why.contains("not pinned"),
            "{t}: {why}"
        );
    }
}

// Windows Language ids the corpus pins as no row: 1, 127 and 4096 (record/P129WindowsLanguage.al:63-96),
// 1, 2, 7, 9, 10 and 12 (record/P137WindowsLanguage.al:24-54). Get of one of them is false; an id next to
// them (3, 4095) is still refused.
#[test]
fn windows_language_get_of_a_pinned_absent_id_is_false() {
    let o = outcomes_bc(
        "main",
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Absent() var W: Record "Windows Language"; begin if W.Get(1) then Error('1'); if W.Get(2) then Error('2'); if W.Get(7) then Error('7'); if W.Get(9) then Error('9'); if W.Get(10) then Error('10'); if W.Get(12) then Error('12'); if W.Get(127) then Error('127'); if W.Get(4096) then Error('4096'); end;
  [Test] procedure NextToAbsent() var W: Record "Windows Language"; begin if W.Get(3) then; end;
  [Test] procedure Below4096() var W: Record "Windows Language"; begin if W.Get(4095) then; end; }"#,
        al_sema::check::Roots::default(),
        FALLBACK_BC,
    );
    passes(&o, "Absent");
    for t in ["NextToAbsent", "Below4096"] {
        let why = not_run(&o, t);
        assert!(why.contains("whether language"), "{t}: {why}");
    }
}

// Windows Language 12297 (English (Zimbabwe)): one row, Abbreviated Name ENW, Globally Enabled, no STX file
// (corpus:"LT WC Unpinned Singles"/WC_WindowsLanguage_12297, al-runner issue 6322). Its code page and tag are not pinned: a read of one is refused.
#[test]
fn windows_language_12297_is_a_pinned_row() {
    let o = outcomes_bc(
        "main",
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Row() var W: Record "Windows Language"; begin W.SetRange("Language ID", 12297); if W.Count() <> 1 then Error('count'); W.FindFirst(); if (W.Name <> 'English (Zimbabwe)') or (W."Abbreviated Name" <> 'ENW') or not W."Globally Enabled" or W."STX File Exist" then Error('row'); W.SetRange("Globally Enabled", true); if W.IsEmpty() then Error('empty'); if W.Count() <> 1 then Error('count enabled'); end;
  [Test] procedure CodePage() var W: Record "Windows Language"; begin W.Get(12297); if W."Primary CodePage" = '' then; end;
  [Test] procedure Tag() var W: Record "Windows Language"; begin W.Get(12297); if W."Language Tag" = '' then; end; }"#,
        al_sema::check::Roots::default(),
        FALLBACK_BC,
    );
    passes(&o, "Row");
    for t in ["CodePage", "Tag"] {
        let why = not_run(&o, t);
        assert!(why.contains("language 12297"), "{t}: {why}");
    }
}

// Windows Language rows 2107 (Sami, Northern (Sweden)) and 9225 (English (Caribbean)): the reporter's BC 29 measurement
// (al-runner issue 6558; pinned since corpus 7f7cdc2a by record/table-properties/). The repro: an enabled filter on the id is not
// empty, and Get answers the row with the measured values.
#[test]
fn windows_language_2107_and_9225_are_rows() {
    let o = outcomes_bc(
        "main",
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure EnabledFilter2107() var W: Record "Windows Language"; begin W.SetRange("Globally Enabled", true); W.SetRange("Language ID", 2107); if W.IsEmpty() then Error('empty'); end;
  [Test] procedure EnabledFilter9225() var W: Record "Windows Language"; begin W.SetRange("Globally Enabled", true); W.SetRange("Language ID", 9225); if W.IsEmpty() then Error('empty'); end;
  [Test] procedure Get2107() var W: Record "Windows Language"; begin if not W.Get(2107) then Error('no row'); if (W."Primary Language ID" <> 1083) or (W.Name <> 'Sami, Northern (Sweden)') or (W."Abbreviated Name" <> 'SMF') or (W."Primary CodePage" <> '850') or (W."Language Tag" <> 'se-SE') then Error('row'); end;
  [Test] procedure Get9225() var W: Record "Windows Language"; begin if not W.Get(9225) then Error('no row'); if (W."Primary Language ID" <> 1033) or (W.Name <> 'English (Caribbean)') or (W."Abbreviated Name" <> 'ENB') or (W."Primary CodePage" <> '850') or (W."Language Tag" <> 'en-029') then Error('row'); end; }"#,
        al_sema::check::Roots::default(),
        "29.0.0.0",
    );
    for t in ["EnabledFilter2107", "EnabledFilter9225", "Get2107", "Get9225"] {
        passes(&o, t);
    }
}

// License Permission: the two rows corpus:"LT PT Cloud Tables"/LicensePermission_InsertModifyDelete pins, and the rows
// corpus:"LT AG License Permission"/LicensePermission_CodeunitRows_ByKey reads by key (Codeunit 410 'Update Analysis View', which Cash Flow
// Wksh.-Register Batch reads while the Contoso company is built). Any other object is refused, because the table lists
// the permissions of the license and nothing pins them.
#[test]
fn license_permission_answers_its_two_pinned_rows_and_refuses_the_rest() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure FirstRow() var L: Record "License Permission"; begin if not L.FindFirst() then Error('empty'); if (L."Object Type" <> L."Object Type"::TableData) or (L."Object Number" <> 0) or (L."Read Permission" <> L."Read Permission"::" ") then Error('first'); end;
  [Test] procedure PinnedTableRow() var L: Record "License Permission"; begin L.SetRange("Object Type", L."Object Type"::Table); L.SetRange("Object Number", 99999); if L.Count() <> 1 then Error('count'); if not L.FindFirst() then Error('find'); if (L."Read Permission" <> L."Read Permission"::Yes) or (L."Execute Permission" <> L."Execute Permission"::Yes) or (L."Limited Usage Permission" <> L."Limited Usage Permission"::" ") then Error('perms'); if not L.Get(L."Object Type"::Table, 99999) then Error('get'); end;
  [Test] procedure PinnedCodeunitRows() var L: Record "License Permission"; begin if not L.Get(L."Object Type"::Codeunit, 410) then Error('410'); if (L."Read Permission" <> L."Read Permission"::Yes) or (L."Insert Permission" <> L."Insert Permission"::Yes) or (L."Modify Permission" <> L."Modify Permission"::Yes) or (L."Delete Permission" <> L."Delete Permission"::Yes) or (L."Execute Permission" <> L."Execute Permission"::Yes) or (L."Limited Usage Permission" <> L."Limited Usage Permission"::" ") then Error('perms'); if not L.Get(L."Object Type"::Page, 21) then Error('page'); if not L.Get(L."Object Type"::System, 1) then Error('system'); end;
  [Test] procedure ANegativeNumberIsNotPinned() var L: Record "License Permission"; begin L.Get(L."Object Type"::Codeunit, -411); end;
  [Test] procedure ACountOfEverythingIsNotPinned() var L: Record "License Permission"; begin if L.Count() = 0 then; end; }"#,
    );
    passes(&o, "FirstRow");
    passes(&o, "PinnedTableRow");
    passes(&o, "PinnedCodeunitRows");
    for t in ["ANegativeNumberIsNotPinned", "ACountOfEverythingIsNotPinned"] {
        let why = not_run(&o, t);
        assert!(why.contains("License Permission"), "{t}: {why}");
    }
}

// Language Selection: every row and column of a fresh tenant (metadata/platform-tables/PlatformRowsLanguageSelection.al:572-918,
// 248 rows on every major, :567). Base Application's Customer.UpdateFormatRegion reads it by Language ID (DemoTool).
// The Name of a row in another session language is not pinned: refused.
#[test]
fn language_selection_lists_the_pinned_rows_per_major() {
    let src = r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Count() var L: Record "Language Selection"; begin if L.Count() <> 248 then Error('count %1', L.Count()); end;
  [Test] procedure FirstRow() var L: Record "Language Selection"; begin L.FindFirst(); if (L."Language Tag" <> 'af-ZA') or (L.Name <> 'Afrikaans (South Africa)') or (L."Language ID" <> 1078) or (L."Abbreviated Name" <> 'AFK') or L.Enabled then Error('first %1', L."Language Tag"); end;
  [Test] procedure ByLanguageId() var L: Record "Language Selection"; begin L.SetRange("Language ID", 1031); L.FindFirst(); if (L."Language Tag" <> 'de-DE') or (L."Primary Language ID" <> 1031) or not L.Enabled then Error('de %1', L."Language Tag"); end;
  [Test] procedure QucName() var L: Record "Language Selection"; begin L.SetRange("Language Tag", 'quc-Latn-GT'); L.FindFirst(); if L.Name <> 'K''iche'' (Guatemala)' then Error('quc %1', L.Name); end;
  [Test] procedure ZhTw() var L: Record "Language Selection"; begin L.SetRange("Language Tag", 'zh-TW'); if L.IsEmpty() then Error('no zh-TW'); end;
  [Test] procedure OtherLanguage() var L: Record "Language Selection"; begin GlobalLanguage(1053); if L.FindFirst() then; end; }"#;
    for version in ["29.0.0.0", "27.5.0.0"] {
        let o = outcomes_bc("main", src, al_sema::check::Roots::default(), version);
        for t in ["Count", "FirstRow", "ByLanguageId", "QucName", "ZhTw"] {
            passes(&o, t);
        }
        let why = not_run(&o, "OtherLanguage");
        assert!(why.contains("Language Selection"), "{why}");
    }
}

#[test]
fn a_permission_set_is_listed_with_its_caption_and_assignable_default() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
permissionset 50002 "My Set" { Caption = 'My Set Caption'; Assignable = true; Permissions = tabledata "Thing" = RIMD; }
permissionset 50003 "No Assign" { Permissions = tabledata "Thing" = r; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Listed() var M: Record "Metadata Permission Set"; begin M.SetRange("Role ID", 'MY SET'); M.FindFirst(); if M.Name <> 'My Set Caption' then Error('name'); if not M.Assignable then Error('assignable'); end;
  [Test] procedure UndeclaredIsNotAssignable() var M: Record "Metadata Permission Set"; begin M.SetRange("Role ID", 'NO ASSIGN'); M.FindFirst(); if M.Assignable then Error('assignable'); if M.Name <> 'NO ASSIGN' then Error('name %1', M.Name); end;
  [Test] procedure Grants() var P: Record "Metadata Permission"; begin P.SetRange("Role ID", 'MY SET'); if P.Count() <> 1 then Error('count'); P.FindFirst(); if P."Insert Permission" <> P."Insert Permission"::Yes then Error('insert'); if P."Object Type" <> P."Object Type"::"Table Data" then Error('type'); end; }"#,
    );
    for t in ["Listed", "UndeclaredIsNotAssignable", "Grants"] {
        passes(&o, t);
    }
}

/// Gap cycle G9: "Security Filter" (14) of the Metadata Permission rows of an app permission set is blank, plain and with
/// format 9, and Permission Manager's GenerateHashForPermissionSet text is composed from it (permissions/
/// corpus:"W6 Permission Columns" Y17_MetadataPermission_SecurityFilter_OwnSet, _AllSets, corpus master 97c29f86). Table Metadata
/// InherentPermissions (19) is `X` for a table that declares X and blank for one that declares none
/// (Y17_TableMetadata_InherentPermissions); any other value is not pinned.
#[test]
fn metadata_permission_security_filter_and_table_metadata_inherent_permissions() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50004 "Thing X" { InherentPermissions = X; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50005 "Thing RX" { InherentPermissions = RX; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
permissionset 50002 "My Set" { Assignable = true; Permissions = tabledata "Thing" = RIMD, tabledata "Thing X" = R, table "Thing" = X; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure SecurityFilter() var P: Record "Metadata Permission"; S: Text; begin
    P.SetRange("Role ID", 'MY SET'); P.FindSet();
    repeat S += '[' + Format(P."Security Filter") + '|' + Format(P."Security Filter", 0, 9) + ']'; until P.Next() = 0;
    if S <> '[|][|][|]' then Error('%1', S); end;
  [Test] procedure InherentX() var M: Record "Table Metadata"; begin
    M.Get(50004); if M.InherentPermissions <> 'X' then Error('x %1', M.InherentPermissions);
    M.Get(50001); if M.InherentPermissions <> '' then Error('none %1', M.InherentPermissions); end;
  [Test] procedure InherentRX() var M: Record "Table Metadata"; begin
    M.Get(50005); if M.InherentPermissions <> '' then; end; }"#,
    );
    passes(&o, "SecurityFilter");
    passes(&o, "InherentX");
    assert!(not_run(&o, "InherentRX").contains("InherentPermissions"));
}

#[test]
fn this_ready_isolation_member_and_filter_group_setter_lower() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  local procedure Twice(N: Integer): Integer begin exit(N * 2); end;
  [Test] procedure ThisCall() begin if this.Twice(2) <> 4 then Error('this'); end;
  [Test] procedure Setters() var R: Record "Thing"; begin R.ReadIsolation := R.ReadIsolation::ReadUnCommitted; R.FilterGroup := 2; if R.FilterGroup <> 2 then Error('group'); end; }"#,
    );
    passes(&o, "ThisCall");
    passes(&o, "Setters");
}

/// Compiling every table of the System app (eager) must not make the Key table panic on a platform
/// table that has no provider: it has no usable members, so it has no fields and no keys, and its
/// Key rows are refused like those of any table nothing compiled. The tables with a real
/// declaration still answer (corpus:"Test Key Virtual Table"/Initialize, corpus:"Test Key Virtual Table"/Record_Key_OnTheProbeTable_ReturnsOneRowPerDeclaredKey).
#[test]
fn the_key_table_survives_an_eager_compile_of_platform_tables_without_a_provider() {
    let o = outcomes_with(
        r#"table 50001 "Probe" { fields { field(1; A; Integer) { } field(2; B; Integer) { } }
  keys { key(PK; A) { Clustered = true; } key(S; B, A) { } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure CountsTheDeclaredKeysAndTheSystemIdKey() var K: Record "Key"; begin
    K.SetRange(TableNo, Database::"Probe");
    if K.Count() <> 3 then Error('count %1', K.Count()); end; }"#,
        al_sema::check::Roots {
            eager: true,
            ..Default::default()
        },
    );
    passes(&o, "CountsTheDeclaredKeysAndTheSystemIdKey");
}

/// Change Log Management assigns `xRecRef.ReadIsolation` on a RecordRef parameter (Base
/// Application, ChangeLogManagement.Codeunit.al). Assigning it compiles and runs on a parameter
/// and on a local RecordRef, as the corpus pins for a plain one (corpus:"Test Record Lock"/Record_ReadIsolation_Set_IsCallable,
/// corpus:"Test BC Locking Contracts"/ReadIsolation_Default_IsCallable, both `*_IsCallable`).
#[test]
fn read_isolation_is_assignable_on_a_recordref_parameter_and_a_local_one() {
    let o = outcomes(
        r#"table 50002 "Probe" { fields { field(1; A; Integer) { } } keys { key(PK; A) { } } }
codeunit 50001 "H" {
  procedure OnParam(var RecRef: RecordRef; xRecRef: RecordRef) begin xRecRef.ReadIsolation := xRecRef.ReadIsolation::ReadCommitted; end;
  procedure OnLocal() var R: RecordRef; begin R.Open(50002); R.ReadIsolation := R.ReadIsolation::ReadCommitted; end; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Param() var H: Codeunit H; R: RecordRef; begin R.Open(50002); H.OnParam(R, R); end;
  [Test] procedure Local() var H: Codeunit H; begin H.OnLocal(); end; }"#,
    );
    passes(&o, "Param");
    passes(&o, "Local");
}

/// `Database::"X"` is the table's id, a constant of its declaration. A platform table nothing
/// provides rows for is refused where code reads or writes it as a record, not where code only
/// names its id (Base Application's Change Log Management lists such tables by id).
#[test]
fn the_id_of_a_platform_table_with_no_provider_can_be_named() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure NamesTheId() var Id: Integer; begin Id := Database::"License Information"; if Id <> 2000000040 then Error('id %1', Id); end;
  [Test] procedure ReadingTheRowsIsStillRefused() var P: Record "License Information"; begin if P.IsEmpty() then; end; }"#,
    );
    passes(&o, "NamesTheId");
    let why = not_run(&o, "ReadingTheRowsIsStillRefused");
    assert!(why.contains("has no provider"), "{why}");
}

/// Report Layout List CaptionML (4) is blank for an RDLC, Word or Excel layout that declares none, with or without a Caption
/// (corpus:"LT AW Layout Tests"/LayoutList_ExcelSheetsTrue, corpus:"LT AW Layout Tests"/LayoutList_ExcelSheetsFalse, corpus:"LT AW Layout Tests"/LayoutList_ExcelSheetsOmittedNoCaption; metadata/platform-tables/UgReportLayoutList.al:103, :137); a
/// declared CaptionML is pinned by no corpus test: refused.
#[test]
fn report_layout_list_caption_ml_is_blank_when_not_declared() {
    let o = outcomes(
        r#"report 50002 "R" { UseRequestPage = false; dataset { dataitem(I; Integer) { } }
  rendering { layout(L1) { Type = Excel; LayoutFile = 'a.xlsx'; Caption = 'Captioned'; } layout(L2) { Type = RDLC; LayoutFile = 'b.rdl'; }
    layout(L3) { Type = Word; LayoutFile = 'c.docx'; CaptionML = ENU = 'x'; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Blank() var L: Record "Report Layout List"; begin L.SetRange("Report ID", 50002);
    L.SetRange(Name, 'L1'); L.FindFirst(); if L.CaptionML <> '' then Error('l1');
    L.SetRange(Name, 'L2'); L.FindFirst(); if L.CaptionML <> '' then Error('l2'); end;
  [Test] procedure Declared() var L: Record "Report Layout List"; begin L.SetRange("Report ID", 50002);
    L.SetRange(Name, 'L3'); L.FindFirst(); if L.CaptionML <> '' then; end; }"#,
    );
    passes(&o, "Blank");
    let why = not_run(&o, "Declared");
    assert!(why.contains("CaptionML"), "{why}");
}

/// Report Layout List of an RDLC, Word or Excel layout of a report of the app under test: Custom Type (8) the null Guid, MIME Type
/// (9) blank, Layout Publisher (13) `<app name> by <publisher>`, ReportIsInstalled (15) Yes (metadata/platform-tables/
/// UgReportLayoutList.al:106-113, :140-147; corpus:"LT AW Layout Tests"/LayoutList_ExcelSheetsTrue, corpus:"LT AW Layout Tests"/LayoutList_ExcelSheetsFalse, corpus:"LT AW Layout Tests"/LayoutList_ExcelSheetsOmittedNoCaption); User Defined (14) No for an Excel
/// layout too (corpus:"LT AW Layout Tests"/LayoutList_ExcelSheetsTrue).
#[test]
fn report_layout_list_columns_of_an_own_layout() {
    let o = outcomes_app(
        "ms-own",
        r#"report 50002 "R" { UseRequestPage = false; dataset { dataitem(I; Integer) { } }
  rendering { layout(L1) { Type = Excel; LayoutFile = 'a.xlsx'; } layout(L2) { Type = RDLC; LayoutFile = 'b.rdl'; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Columns() var L: Record "Report Layout List"; N: Text; begin L.SetRange("Report ID", 50002); L.FindSet();
    repeat
      if not IsNullGuid(L."Custom Type") then Error('custom type'); if L."MIME Type" <> '' then Error('mime');
      if L."Layout Publisher" <> 'main by Microsoft' then Error('publisher %1', L."Layout Publisher");
      if not L.ReportIsInstalled then Error('installed'); if L."User Defined" then Error('user defined'); N += L.Name;
    until L.Next() = 0;
    if N <> 'L1L2' then Error(N); end; }"#,
        al_sema::check::Roots::default(),
    );
    passes(&o, "Columns");
}

/// A reportextension's RDLCLayout, WordLayout or ExcelLayout property is a row of the report it extends: the file as written,
/// the format, and the sheet configuration Default (corpus:"LT Y Report Ext Tests"/ReportExtension_RDLCLayout_IsSelectedAndUsed,
/// corpus:"LT Y Report Ext Tests"/ReportExtension_WordLayout_IsSelectedAndUsed, corpus:"LT Y Report Ext Tests"/ReportExtension_ExcelLayout_IsSelectedAndUsed, `multi=0`). The extension's layout is no row of
/// the extension's own id.
#[test]
fn report_layout_list_row_of_a_reportextension_layout_property() {
    let o = outcomes_app(
        "ms-ext-prop",
        r#"report 50002 "R" { UseRequestPage = false; dataset { dataitem(I; Integer) { } } }
reportextension 50003 "RX" extends "R" { RDLCLayout = './x.rdlc'; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Row() var L: Record "Report Layout List"; begin L.SetRange("Report ID", 50002);
    if L.Count() <> 1 then Error('count %1', L.Count());
    L.FindFirst();
    if L.Name <> './x.rdlc' then Error('name %1', L.Name);
    if L."Layout Format" <> L."Layout Format"::RDLC then Error('format');
    if L.ExcelLayoutMultipleDataSheets <> L.ExcelLayoutMultipleDataSheets::Default then Error('sheets');
    L.SetRange("Report ID", 50003);
    if not L.IsEmpty() then Error('own id'); end; }"#,
        al_sema::check::Roots::default(),
    );
    passes(&o, "Row");
}

/// Report Layout List, Report Metadata and Report Data Items (corpus:"Test Source Rpt Layout Flags",
/// corpus:"Test Precompiled Rpt Layouts", corpus:"Test Report Metadata Columns").
#[test]
fn a_report_is_listed_with_its_layouts_metadata_and_data_items() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Integer) { } field(2; Kind; Option) { OptionMembers = A,B; } field(3; Name; Text[30]) { } }
  keys { key(PK; "No.") { Clustered = true; } key(ByName; Name, Kind) { } } }
report 50002 "R" { UseRequestPage = false; ProcessingOnly = false;
  dataset { dataitem(Thing; Thing) { DataItemTableView = sorting(Name, Kind) order(descending); RequestFilterFields = Name, "No.";
    dataitem(Child; Thing) { DataItemLink = "No." = field("No."); } } }
  rendering { layout(L1) { Type = Excel; LayoutFile = 'a.xlsx'; ExcelLayoutMultipleDataSheets = true; }
    layout(L2) { Type = Word; LayoutFile = 'b.docx'; ObsoleteState = Pending; ObsoleteReason = 'x'; ObsoleteTag = '1'; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Layouts() var L: Record "Report Layout List"; begin L.SetRange("Report ID", 50002); if L.Count() <> 2 then Error('count %1', L.Count());
    L.SetRange(Name, 'L1'); L.FindFirst(); if L."Layout Format" <> L."Layout Format"::Excel then Error('format'); if L.IsObsolete then Error('obsolete');
    if L.ExcelLayoutMultipleDataSheets <> L.ExcelLayoutMultipleDataSheets::"Multiple data sheets" then Error('sheets');
    L.SetRange(Name, 'L2'); L.FindFirst(); if not L.IsObsolete then Error('not obsolete');
    // A layout with no Caption or Summary reads its name for both (session-system/PWPlatformTables.al:126-139).
    if L.Caption <> 'L2' then Error('caption [%1]', L.Caption); if L.Description <> 'L2' then Error('description'); end;
  [Test] procedure Metadata() var M: Record "Report Metadata"; begin M.Get(50002); if M.ProcessingOnly then Error('processing'); if M.UseRequestPage then Error('request page'); if M.FirstDataItemTableID <> Database::Thing then Error('table'); end;
  [Test] procedure DataItems() var D: Record "Report Data Items"; begin D.SetRange("Report ID", 50002); if D.Count() <> 2 then Error('count'); D.SetRange(Name, 'Thing'); D.FindFirst();
    if D.Name <> 'Thing' then Error('name'); if D."Indentation Level" <> 0 then Error('indent'); if D."Request Filter Fields" <> '3,1' then Error('rff %1', D."Request Filter Fields");
    if D."Sorting Fields" <> '3,2' then Error('sorting %1', D."Sorting Fields"); if D."Data Item Table View" <> 'SORTING(Field3,Field2) ORDER(1)' then Error('view %1', D."Data Item Table View");
    D.SetRange(Name, 'Child'); D.FindFirst(); if D.Name <> 'Child' then Error('child'); if D."Indentation Level" <> 1 then Error('child indent'); end; }"#,
    );
    for t in ["Layouts", "Metadata", "DataItems"] {
        passes(&o, t);
    }
}

/// Report Metadata TransactionType (11) is UpdateNoLocks for a report that declares none
/// (corpus:"LT P175 Report Metadata"/P175_Meta_ProcessingOnly_Part1, corpus:"LT P175 Report Metadata"/P175_Meta_Rdlc_Part1, corpus:"LT P175 Report Metadata"/P175_Meta_Multi_Part1). A declared one is pinned by no
/// corpus test: reading it is refused.
#[test]
fn report_metadata_transaction_type_is_update_no_locks_when_not_declared() {
    let o = outcomes(
        r#"report 50002 "Plain" { ProcessingOnly = true; }
report 50003 "Snap" { ProcessingOnly = true; TransactionType = Snapshot; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Undeclared() var M: Record "Report Metadata"; begin M.Get(50002); if Format(M.TransactionType) <> 'UpdateNoLocks' then Error('got %1', M.TransactionType); end;
  [Test] procedure Declared() var M: Record "Report Metadata"; begin M.Get(50003); if Format(M.TransactionType) = '' then; end; }"#,
    );
    passes(&o, "Undeclared");
    let why = not_run(&o, "Declared");
    assert!(why.contains("TransactionType"), "{why}");
}

/// Report Metadata EnableExternalAssemblies (8) is No for a report that declares none (reports/runtime/
/// corpus:"LT Y Report Props Tests"/FormatRegion_DeDE_XmlAndFormat); a declared one is pinned by no corpus test, so reading it is refused.
#[test]
fn report_metadata_enable_external_assemblies_is_refused_when_declared() {
    let o = outcomes(
        r#"report 50002 "Plain" { ProcessingOnly = true; }
report 50003 "Ext" { ProcessingOnly = true; EnableExternalAssemblies = true; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Undeclared() var M: Record "Report Metadata"; begin M.Get(50002); if M.EnableExternalAssemblies then Error('yes'); end;
  [Test] procedure Declared() var M: Record "Report Metadata"; begin M.Get(50003); if M.EnableExternalAssemblies then; end; }"#,
    );
    passes(&o, "Undeclared");
    let why = not_run(&o, "Declared");
    assert!(why.contains("EnableExternalAssemblies"), "{why}");
}

/// Report Metadata EnableHyperLinks (7), ShowPrintStatus (10) and PreviewMode (15) of a report that declares none of
/// them read No, Yes and Normal (corpus:"LT P175 Report Metadata"/P175_Meta_ProcessingOnly_Part1); a declared one
/// is pinned by no corpus test: refused.
#[test]
fn report_metadata_hyperlinks_print_status_preview_mode_defaults() {
    let o = outcomes(
        r#"report 50004 "Plain" { ProcessingOnly = true; }
report 50005 "Declared" { ProcessingOnly = true; ShowPrintStatus = false; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Undeclared() var M: Record "Report Metadata"; begin M.Get(50004);
    if M.EnableHyperLinks then Error('links'); if not M.ShowPrintStatus then Error('status');
    if M.PreviewMode <> M.PreviewMode::Normal then Error('preview'); end;
  [Test] procedure DeclaredStatus() var M: Record "Report Metadata"; begin M.Get(50005); if M.ShowPrintStatus then; end; }"#,
    );
    passes(&o, "Undeclared");
    let why = not_run(&o, "DeclaredStatus");
    assert!(why.contains("ShowPrintStatus"), "{why}");
}

/// Report Metadata UseSystemPrinter (5) is the property as declared: Yes for true, No for false (misc/lt-y13-triage/
/// corpus:"LT Y13 SP Tests"/Y13_SP_Metadata, corpus master). A report that does not declare it reads No (metadata/
/// corpus:"LT P175 Report Metadata"/P175_Meta_ProcessingOnly_Part1, corpus:"LT P175 Report Metadata"/P175_Meta_Rdlc_Part1).
#[test]
fn report_metadata_use_system_printer_is_the_declared_value() {
    let o = outcomes(
        r#"report 50002 "On" { ProcessingOnly = true; UseSystemPrinter = true; }
report 50003 "Off" { ProcessingOnly = true; UseSystemPrinter = false; }
report 50004 "Plain" { ProcessingOnly = true; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Declared() var M: Record "Report Metadata"; begin M.Get(50002); if not M.UseSystemPrinter then Error('on'); M.Get(50003); if M.UseSystemPrinter then Error('off'); end;
  [Test] procedure Undeclared() var M: Record "Report Metadata"; begin M.Get(50004); if M.UseSystemPrinter then Error('plain'); end; }"#,
    );
    passes(&o, "Declared");
    passes(&o, "Undeclared");
}

/// Field ExternalName (10) is blank and SQLDataType (23) Varchar for a Text field that declares neither
/// (corpus:"PZ Field Obsolete Rows"/FieldRows_AllColumns_OfLivePendingAndRemovedField). A declared ExternalName and the SQLDataType of any other type are
/// pinned by no corpus test: reading them is refused.
#[test]
fn field_external_name_and_sql_data_type_are_answered_only_where_pinned() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Integer) { } field(2; Name; Text[30]) { } field(3; Ext; Text[30]) { ExternalName = 'ext_col'; } }
  keys { key(PK; "No.") { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure TextField() var F: Record Field; begin F.Get(50001, 2); if F.ExternalName <> '' then Error('ext'); if Format(F.SQLDataType) <> 'Varchar' then Error('sql %1', F.SQLDataType); end;
  [Test] procedure DeclaredExternalName() var F: Record Field; begin F.Get(50001, 3); if F.ExternalName = '' then; end;
  [Test] procedure IntegerSqlDataType() var F: Record Field; begin F.Get(50001, 1); if Format(F.SQLDataType) = '' then; end; }"#,
    );
    passes(&o, "TextField");
    let why = not_run(&o, "DeclaredExternalName");
    assert!(why.contains("ExternalName"), "{why}");
    let why = not_run(&o, "IntegerSqlDataType");
    assert!(why.contains("SQLDataType"), "{why}");
}

/// XmlPort Metadata and Query Metadata (corpus:"Test XmlPort Metadata VT",
/// corpus:"Test Query Metadata VT").
#[test]
fn xmlports_and_queries_are_listed_from_their_declarations() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
xmlport 50002 "X" { Caption = 'X Caption'; Direction = Export; Format = VariableText; UseRequestPage = false; TransactionType = Browse; TextEncoding = UTF16;
  schema { textelement(Root) { tableelement(Row; Thing) { fieldelement(No; Row."No.") { } } } } }
query 50003 "Q" { QueryType = API; APIPublisher = 'pub'; APIGroup = 'grp'; APIVersion = 'v2.0'; EntityName = 'q'; EntitySetName = 'qs';
  elements { dataitem(Thing; Thing) { column(No; "No.") { } } } }
query 50004 "Plain" { elements { dataitem(Thing; Thing) { column(No; "No.") { } } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure XmlPort() var M: Record "XmlPort Metadata"; begin M.Get(50002); if M.Name <> 'X' then Error('name'); if M.Caption <> 'X Caption' then Error('caption'); if M.UseRequestPage then Error('request page');
    if M.Direction <> M.Direction::Export then Error('direction'); if M.Format <> M.Format::VariableText then Error('format'); if M.TransactionType <> M.TransactionType::Browse then Error('tx'); if M.TextEncoding <> M.TextEncoding::UTF16 then Error('enc'); if M.Get(50009) then Error('invented'); end;
  [Test] procedure Query() var M: Record "Query Metadata"; P: Record "Query Metadata"; begin M.Get(50003); if M.APIPublisher <> 'pub' then Error('publisher'); if M.APIVersion <> 'v2.0' then Error('version'); if M.EntitySetName <> 'qs' then Error('set');
    P.Get(50004); if P.APIPublisher <> '' then Error('plain publisher'); if P.Caption <> 'Plain' then Error('caption %1', P.Caption); end; }"#,
    );
    passes(&o, "XmlPort");
    passes(&o, "Query");
}

/// The APIVersion column holds two to four declared versions (corpus PageMetadataMultiApiVersion.al, assumption
/// `api-version-list-comma-joined`); five are not measured, so a read of the column is refused while another column of
/// the same row still reads.
#[test]
fn an_api_object_with_five_versions_refuses_its_api_version_column_only() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
page 50002 "P" { PageType = API; APIPublisher = 'pub'; APIGroup = 'grp'; APIVersion = 'v1.0', 'v2.0', 'v3.0', 'v4.0', 'beta'; EntityName = 'p'; EntitySetName = 'ps';
  SourceTable = Thing; DelayedInsert = true; ODataKeyFields = "No."; layout { area(Content) { field(no; Rec."No.") { } } } }
query 50003 "Q" { QueryType = API; APIPublisher = 'pub'; APIGroup = 'grp'; APIVersion = 'v1.0', 'v2.0', 'v3.0', 'v4.0', 'beta'; EntityName = 'q'; EntitySetName = 'qs';
  elements { dataitem(Thing; Thing) { column(No; "No.") { } } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure PageVersion() var M: Record "Page Metadata"; begin M.Get(50002); if M.APIVersion = '' then Error('empty'); end;
  [Test] procedure PageName() var M: Record "Page Metadata"; begin M.Get(50002); if M.Name <> 'P' then Error('name'); end;
  [Test] procedure QueryVersion() var M: Record "Query Metadata"; begin M.Get(50003); if M.APIVersion = '' then Error('empty'); end;
  [Test] procedure QueryName() var M: Record "Query Metadata"; begin M.Get(50003); if M.Name <> 'Q' then Error('name'); end; }"#,
    );
    for test in ["PageVersion", "QueryVersion"] {
        let why = not_run(&o, test);
        assert!(why.contains("APIVersion declares 5 versions"), "{test}: {why}");
    }
    passes(&o, "PageName");
    passes(&o, "QueryName");
}

/// An xmlport that leaves `Encoding` out reads UTF16 (corpus:"Probe Metadata Defaults"/XmlPortMetadata_PropertiesLeftOut_HaveTheirDefaults),
/// not UTF8; one that declares it is not pinned and its row is refused.
#[test]
fn an_xmlport_without_an_encoding_property_reads_utf16() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
xmlport 50002 "X" { schema { textelement(Root) { tableelement(Row; Thing) { fieldelement(No; Row."No.") { } } } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Default() var M: Record "XmlPort Metadata"; begin M.Get(50002); if M.Encoding <> M.Encoding::UTF16 then Error('encoding'); end; }"#,
    );
    passes(&o, "Default");
}

/// "Page Metadata"."CardPageID" is the id of the page named in CardPageId and 0 when the page states none
/// (corpus:"Probe Page Close Selection"/PageMetadata_CardPageId_IsTheStatedPageOrZero).
#[test]
fn a_pages_card_page_id_is_the_stated_page_or_zero() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
page 50002 "Card" { PageType = Card; SourceTable = Thing; CardPageId = "Card"; layout { area(Content) { field(No; Rec."No.") { } } } }
page 50003 "List" { PageType = List; SourceTable = Thing; CardPageId = "Card"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { } } } } }
page 50004 "Plain List" { PageType = List; SourceTable = Thing; layout { area(Content) { repeater(R) { field(No; Rec."No.") { } } } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure CardPage() var M: Record "Page Metadata"; begin
    M.Get(50003); if M.CardPageID <> 50002 then Error('list %1', M.CardPageID);
    M.Get(50002); if M.CardPageID <> 50002 then Error('card %1', M.CardPageID);
    M.Get(50004); if M.CardPageID <> 0 then Error('plain %1', M.CardPageID); end; }"#,
    );
    passes(&o, "CardPage");
}

/// "Page Metadata" reads a property as the page's extensions leave it: one extension's value wins over the page's
/// (pages/extensions/ZPageExtProps.al:629, 685-1110), an extension of another page changes nothing, and two
/// extensions that set it are not pinned, so a read of that column is refused (the rest of the row is served, al-runner issue 6251).
#[test]
fn a_page_metadata_property_is_the_one_extension_value_and_two_extensions_are_refused() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
page 50002 "Card" { PageType = Card; SourceTable = Thing; layout { area(Content) { field(No; Rec."No.") { } } } }
page 50003 "Other" { PageType = Card; SourceTable = Thing; InsertAllowed = false; layout { area(Content) { field(No; Rec."No.") { } } } }
page 50004 "Twice" { PageType = Card; SourceTable = Thing; layout { area(Content) { field(No; Rec."No.") { } } } }
pageextension 50010 "Card Ext" extends "Card" { InsertAllowed = false; }
pageextension 50011 "Twice A" extends "Twice" { ModifyAllowed = false; }
pageextension 50012 "Twice B" extends "Twice" { ModifyAllowed = false; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure OneExtension() var M: Record "Page Metadata"; begin
    M.Get(50002); if M.InsertAllowed then Error('card'); if not M.ModifyAllowed then Error('card modify');
    M.Get(50003); if M.InsertAllowed then Error('other'); end;
  [Test] procedure TwoExtensions() var M: Record "Page Metadata"; begin
    M.Get(50004); if M.Name <> 'Twice' then Error('name'); if M.ModifyAllowed then; end; }"#,
    );
    passes(&o, "OneExtension");
    let why = match o.iter().find(|(n, _)| n == "TwoExtensions").map(|(_, o)| o) {
        Some(Outcome::NotRun(why) | Outcome::Fail(why)) => why.clone(),
        other => panic!("TwoExtensions was expected to be refused, got {other:?}"),
    };
    assert!(why.contains("2 page extensions set ModifyAllowed"), "{why}");
}

/// Page Action (corpus:"Test Page Action Virtual Table"): the area is a container row, a group and its
/// actions nest under it.
#[test]
fn a_pages_actions_are_rows_nested_under_their_area_and_group() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
page 50002 "P" { PageType = Card; SourceTable = Thing; layout { area(Content) { field(No; Rec."No.") { } } }
  actions { area(Processing) { group(G) { action(A) { RunObject = page P; } action(B) { } } } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Nesting() var G: Record "Page Action"; A: Record "Page Action"; C: Record "Page Action"; begin
    G.SetRange("Page ID", 50002); G.SetRange(Name, 'G'); G.FindFirst();
    C.SetRange("Page ID", 50002); C.SetRange("Action ID", G."Parent Action ID"); C.FindFirst();
    if C.Indentation <> 0 then Error('container'); if G.Indentation <> 1 then Error('group');
    if C."Action Type" = G."Action Type" then Error('types');
    A.SetRange("Page ID", 50002); A.SetRange(Name, 'A'); A.FindFirst();
    if A.Indentation <> 2 then Error('action'); if A."Parent Action ID" <> G."Action ID" then Error('parent'); if A.RunObjectID <> 50002 then Error('run object');
    A.SetRange(Name, 'B'); A.FindFirst(); if A.RunObjectID <> 0 then Error('plain run object'); end; }"#,
    );
    passes(&o, "Nesting");
}

/// Page Action of a page with area(Promoted) (corpus:"LT Y72 Action Control Rows"
/// PageAction_FilterByName_ActionRef): no row is named after an actionref or an area, the referenced action has its one row, and
/// a read that may see the area's other rows refuses.
#[test]
fn a_promoted_area_is_seen_by_name_only() {
    let o = outcomes(
        r#"page 50001 "Target" { PageType = Card; }
page 50002 "P" { PageType = Card;
  actions { area(Processing) { action(Tools) { RunObject = page Target; } } area(Promoted) { actionref(Tools_Promoted; Tools) { } } } }
codeunit 50000 "T" { Subtype = Test;
  local procedure ByName(Name: Text): Text var A: Record "Page Action"; begin
    A.SetRange("Page ID", 50002); A.SetRange(Name, Name); if A.IsEmpty() then exit('empty'); A.FindFirst(); exit(Format(A.Count()) + '/' + Format(A.RunObjectID)); end;
  [Test] procedure Names() begin
    if ByName('Tools') + '|' + ByName('Tools_Promoted') + '|' + ByName('Processing') <> '1/50001|empty|empty' then Error('%1', ByName('Tools')); end;
  [Test] procedure All() var A: Record "Page Action"; begin A.SetRange("Page ID", 50002); if A.Count() = 0 then; end; }"#,
    );
    passes(&o, "Names");
    assert!(not_run(&o, "All").contains("Promoted area"));
}

/// Page Control Field of a control bound to a quoted field of a record variable: FieldNo 0, the source expression as written
/// (corpus:"LT Y72 Action Control Rows" PageControl_RecVarQuotedSpacedField).
#[test]
fn a_record_variable_field_with_a_quoted_name_is_named_as_written() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Code[20]) { } field(2; "Phone No."; Text[30]) { } } keys { key(PK; "No.") { Clustered = true; } } }
page 50002 "P" { PageType = Card; SourceTable = Thing;
  layout { area(Content) { field(ContactPhone; Contact."Phone No.") { Editable = false; } } }
  var Contact: Record Thing; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Row() var C: Record "Page Control Field"; begin
    C.SetRange(PageNo, 50002); C.SetRange(ControlName, 'ContactPhone'); C.FindFirst();
    if StrSubstNo('%1|%2|%3', C.FieldNo, C.SourceExpression, C.Editable) <> '0|Contact."Phone No."|false' then
      Error('%1|%2|%3', C.FieldNo, C.SourceExpression, C.Editable); end; }"#,
    );
    passes(&o, "Row");
}

/// Event Subscription (corpus:"Test Event Subscription VT"): rows of compiled subscribers.
#[test]
fn event_subscribers_are_rows_keyed_by_codeunit_and_function() {
    let o = outcomes(
        r#"codeunit 50001 "Pub" { [IntegrationEvent(false, false)] procedure OnThing() begin end; [BusinessEvent(false)] procedure OnBusiness() begin end; }
codeunit 50002 "Sub" {
  [EventSubscriber(ObjectType::Codeunit, Codeunit::"Pub", 'OnThing', '', false, false)] local procedure H1() begin end;
  [EventSubscriber(ObjectType::Codeunit, Codeunit::"Pub", 'OnBusiness', '', false, false)] local procedure H2() begin end; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Rows() var E: Record "Event Subscription"; begin
    E.SetRange("Subscriber Codeunit ID", 50002); if E.Count() <> 2 then Error('count %1', E.Count());
    E.Get(50002, 'H1'); if E."Published Function" <> 'OnThing' then Error('function'); if E."Event Type" <> E."Event Type"::Integration then Error('type');
    if E."Publisher Object Type" <> E."Publisher Object Type"::Codeunit then Error('object type'); if E."Publisher Object ID" <> 50001 then Error('object id'); if not E.Active then Error('active');
    E.Get(50002, 'H2'); if E."Event Type" <> E."Event Type"::Business then Error('business');
    if E.Get(50002, 'Nope') then Error('invented'); E.SetRange("Subscriber Codeunit ID", 50001); if not E.IsEmpty() then Error('publisher'); end; }"#,
    );
    passes(&o, "Rows");
}

/// A table trigger event bound to a field is published as `<event> - <field>`
/// (corpus:"Probe Metadata Defaults"/EventSubscription_TableEvents_AreTriggerEventsNamedAsWritten).
#[test]
fn a_validate_subscription_on_a_field_names_the_field_in_the_published_function() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Integer) { } field(2; Txt; Text[10]) { } } keys { key(PK; "No.") { Clustered = true; } } }
codeunit 50002 "Sub" {
  [EventSubscriber(ObjectType::Table, Database::"Thing", 'OnAfterInsertEvent', '', false, false)] local procedure H1() begin end;
  [EventSubscriber(ObjectType::Table, Database::"Thing", 'OnBeforeValidateEvent', 'Txt', false, false)] local procedure H2() begin end; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Rows() var E: Record "Event Subscription"; begin
    E.Get(50002, 'H1'); if E."Published Function" <> 'OnAfterInsertEvent' then Error('plain %1', E."Published Function");
    E.Get(50002, 'H2'); if E."Published Function" <> 'OnBeforeValidateEvent - Txt' then Error('field %1', E."Published Function"); end; }"#,
    );
    passes(&o, "Rows");
}

/// Table Relations Metadata "Table Name" (12), "Field Name" (13), "Related Table Name" (14) and "Related Field Name" (15) are
/// the declared names of the own table and field and of the related ones (corpus:"LT PnE Platform Probes"/TableRelations_FilterConditions).
/// Of the rows of SystemCreatedBy and SystemModifiedBy they are not pinned: refused.
#[test]
fn table_relations_metadata_names_the_tables_and_fields() {
    let o = outcomes(
        r#"table 50001 "Target" { fields { field(1; "Code"; Code[20]) { } } keys { key(PK; "Code") { Clustered = true; } } }
table 50002 "Source" { fields { field(1; Id; Integer) { } field(5; Ref; Code[20]) { TableRelation = "Target"; } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Names() var M: Record "Table Relations Metadata"; begin M.SetRange("Table ID", 50002); M.SetRange("Field No.", 5); M.FindFirst();
    if M."Table Name" <> 'Source' then Error('table %1', M."Table Name"); if M."Field Name" <> 'Ref' then Error('field');
    if M."Related Table Name" <> 'Target' then Error('related'); if M."Related Field Name" <> 'Code' then Error('related field'); end;
  [Test] procedure SystemRow() var M: Record "Table Relations Metadata"; begin M.SetRange("Table ID", 50002); M.SetRange("Field No.", 2000000002);
    M.FindFirst(); if M."Related Table Name" = '' then; end; }"#,
    );
    passes(&o, "Names");
    let why = not_run(&o, "SystemRow");
    assert!(why.contains("Related Table Name"), "{why}");
}

/// Table Relations Metadata "Condition Value" of a `filter(...)` condition on an enum field is the members' values joined by `|`,
/// and on an Integer field the alternatives joined by `|` without the spaces (corpus:"LT PnE Platform Probes"/TableRelations_FilterConditions,
/// `filter(Alpha | Beta)` reads `0|1`, `filter(5 | 7)` reads `5|7`, `filter('A' | 'B')` reads `A|B`); one quoted literal keeps
/// its bars (`filter('X|Y')` is `X|Y`).
#[test]
fn table_relations_condition_value_of_an_enum_and_an_integer_filter() {
    let o = outcomes(
        r#"enum 50003 "Kinds" { value(0; Alpha) { } value(1; Beta) { } value(2; Gamma) { } }
table 50001 "Target" { fields { field(1; "Code"; Code[10]) { } } keys { key(PK; "Code") { Clustered = true; } } }
table 50002 "Source" { fields { field(1; Id; Integer) { } field(2; Kind; Enum "Kinds") { } field(3; IntKind; Integer) { }
  field(5; Ref; Code[10]) { TableRelation = if (Kind = filter(Alpha | Beta)) "Target".Code; }
  field(6; Ref2; Code[10]) { TableRelation = if (IntKind = filter(5 | 7)) "Target".Code; } field(4; CodeKind; Code[10]) { }
  field(7; Ref3; Code[10]) { TableRelation = if (CodeKind = filter('A' | 'B')) "Target".Code; }
  field(8; Ref4; Code[10]) { TableRelation = if (CodeKind = filter('X|Y')) "Target".Code; } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Values() var M: Record "Table Relations Metadata"; begin M.SetRange("Table ID", 50002);
    M.SetRange("Field No.", 5); M.FindFirst(); if M."Condition Value" <> '0|1' then Error('enum %1', M."Condition Value");
    M.SetRange("Field No.", 6); M.FindFirst(); if M."Condition Value" <> '5|7' then Error('int %1', M."Condition Value");
    M.SetRange("Field No.", 7); M.FindFirst(); if M."Condition Value" <> 'A|B' then Error('code %1', M."Condition Value");
    M.SetRange("Field No.", 8); M.FindFirst(); if M."Condition Value" <> 'X|Y' then Error('quoted %1', M."Condition Value"); end; }"#,
    );
    passes(&o, "Values");
}

/// Table Relations Metadata (corpus:"Test Table Relations Metadata"), including a
/// condition that is a `filter(...)`, which the runtime's own relation check does not understand.
#[test]
fn table_relations_are_rows_per_arm_and_condition() {
    let src = r#"table 50001 "Parent" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50002 "Parent B" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50003 "Child" { fields { field(1; "Entry No."; Integer) { } field(2; Kind; Option) { OptionMembers = A,B; } field(3; Doc; Option) { OptionMembers = X,Y; }
    field(4; Plain; Code[20]) { TableRelation = Parent.Code; } field(5; Soft; Code[20]) { }
    field(6; Cond; Code[20]) { TableRelation = if (Kind = const(A)) Parent.Code else "Parent B".Code; }
    field(7; Filtered; Code[20]) { TableRelation = if (Kind = const(A), Doc = filter(<> X)) Parent where(Code = filter(<> '')); } }
  keys { key(PK; "Entry No.") { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Rows() var R: Record "Table Relations Metadata"; begin
    R.SetRange("Table ID", 50003); R.SetRange("Field No.", 4); if R.Count() <> 1 then Error('plain'); R.FindFirst(); if R."Related Table ID" <> 50001 then Error('table'); if R."Related Field No." <> 1 then Error('field');
    R.SetRange("Field No.", 5); if not R.IsEmpty() then Error('soft');
    R.SetRange("Field No.", 6); if R.Count() <> 2 then Error('cond'); R.FindSet(); if R."Relation No." <> 1 then Error('first'); if R."Condition Field No." <> 2 then Error('cond field'); R.Next(); if R."Related Table ID" <> 50002 then Error('else');
    R.SetRange("Field No.", 7); if R.Count() <> 2 then Error('two conditions %1', R.Count()); R.FindFirst(); if R."Condition Field No." <> 2 then Error('first condition'); R.Next(); if R."Condition Field No." <> 3 then Error('second condition'); end;
  [Test] procedure FieldRelation() var F: Record "Field"; begin F.Get(50003, 7); if F.RelationTableNo <> 0 then Error('filtered relation %1', F.RelationTableNo); end;
  [Test] procedure FieldRelationFieldNo() var F: Record "Field"; begin F.Get(50003, 7); if F.RelationFieldNo <> 0 then Error('filtered relation field %1', F.RelationFieldNo); end;
  [Test] procedure ConditionalRelation() var F: Record "Field"; begin F.Get(50003, 6); if (F.RelationTableNo <> 0) or (F.RelationFieldNo <> 0) then Error('conditional relation reads 0/0'); end; }"#;
    let o = outcomes(src);
    // One `if` branch with a const and a filter condition reads 0 and 0 as every conditional relation does, through assumption
    // `relation-columns-filter-branch` (corpus PR 2287: FieldRelationFieldNoMoreShapes.al, FieldTable_Conditional_ConstFilterOneBranch).
    let hits = ext_event_hits(src, None);
    for name in ["FieldRelation", "FieldRelationFieldNo"] {
        let (_, o, ids) = hits.iter().find(|(n, _, _)| n == name).expect(name);
        assert_eq!(*o, Outcome::Pass, "{name}: {o:?}");
        assert_eq!(*ids, ["relation-columns-filter-branch"], "{name}");
    }
    // corpus:"Probe Metadata Declaration"/Field_RelationTableAndField_PlainAndConditional, corpus:"Probe Metadata Declaration"/Key_MaintainSIFTIndexAndObsoleteState_FromTheDeclaration.
    passes(&o, "ConditionalRelation");
    passes(&o, "Rows");
}

/// al-runner #8297: a `const(Member)` condition that a table extension sets, on an Enum field of the table whose enum the
/// extension's file cannot name (no `using` of its namespace), rests on assumption `relation-condition-enum-of-declaring-file`
/// (corpus PR 1437, merged, not pinned yet: table-objects/extensions/ExtRelationEnumNamespace_Tests.al:297 and :353): the Table Relations Metadata row lists the member's ordinal and the Field row
/// RelationTableNo 0, and a read of either marks the assumption.
#[test]
fn the_metadata_rows_of_an_extension_condition_on_an_unnamed_enum_are_flagged() {
    let dep = r#"namespace T.Journal;
enum 50003 "Kinds" { value(0; " ") { } value(1; Production) { } }
table 50002 "Line" { fields { field(1; Id; Integer) { } field(2; Kind; Enum "Kinds") { } field(3; "Order No."; Code[20]) { } }
  keys { key(PK; Id) { Clustered = true; } } }"#;
    let src = r#"namespace T.Mfg;
table 50001 "Order" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { Clustered = true; } } }
tableextension 50001 "Line Ext" extends T.Journal."Line" { fields { modify("Order No.") { TableRelation = if (Kind = const(Production)) "Order"."No."; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Value() var M: Record "Table Relations Metadata"; begin M.SetRange("Table ID", 50002); M.SetRange("Field No.", 3);
    M.FindFirst(); if M."Condition Value" <> '1' then Error('value %1', M."Condition Value"); end;
  [Test] procedure FieldRow() var F: Record Field; begin F.Get(50002, 3);
    if F.RelationTableNo <> 0 then Error('table %1', F.RelationTableNo); end; }"#;
    let out = ext_event_hits(src, Some(dep));
    for name in ["Value", "FieldRow"] {
        let (_, o, ids) = out.iter().find(|(n, _, _)| n == name).expect(name);
        assert_eq!(*o, Outcome::Pass, "{name}: {o:?}");
        assert!(
            ids.contains(&"relation-condition-enum-of-declaring-file"),
            "{name}: {ids:?}"
        );
    }
}

/// A tableextension `modify(..) { TableRelation }` on a field whose base relation is unconditional: the Field row keeps
/// the base's table when the extension adds an unconditional relation (corpus:"Test TableExt Field Relation"/TableExt_ModifyTableRelation_Unconditional_ValidateUsesWhichTable)
/// or a conditional one with an else arm (corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseUnconditional_ExtElseArm_XY). Its RelationFieldNo is 0
/// through assumption `relation-field-no-without-field` (corpus PR 2287: FieldRelationFieldNoMoreShapes.al, FieldTable_Modify_VendorThenVendor).
/// An extension relation without an else arm over a relation onto a table of the same app: the only cell of that shape,
/// FieldTable_Modify_VendorThenConditional, relates to a table of Base Application, so no measured family holds it and the
/// row keeps main's refusal (owner's decision on PR 10861, 2026-12-18).
/// A conditional base relation reads 0 (corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseConditional_ExtUnconditional_XY, corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseElseArm_ExtConditional_XY, corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_TwoExtensions_Conditional_XY, corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_TwoExtensions_Unconditional_XY).
/// A base relation that names a field, its table's key field or another, and an extension relation that ends in a condition:
/// no cell (FieldTable_Modify_VendorThenConditional names no field), so both relation columns are refused. The row's
/// other columns read.
#[test]
fn field_row_of_an_unconditional_base_relation_modified_by_an_extension() {
    let src = r#"table 50001 "A" { fields { field(1; Code; Code[20]) { } field(2; Name; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50002 "B" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50003 "Base" { fields { field(1; Id; Integer) { } field(2; Kind; Option) { OptionMembers = X,Y,Z; }
    field(3; Uncond; Code[20]) { TableRelation = A; } field(4; Else; Code[20]) { TableRelation = A; } field(5; NoElse; Code[20]) { TableRelation = A; }
    field(6; CondBase; Code[20]) { TableRelation = if (Kind = const(X)) A; }
    field(7; KeyFieldNoElse; Code[20]) { TableRelation = A.Code; } field(8; OtherFieldNoElse; Code[20]) { TableRelation = A.Name; } }
  keys { key(PK; Id) { Clustered = true; } } }
tableextension 50004 "Ext" extends "Base" { fields { modify(Uncond) { TableRelation = B; }
    modify(Else) { TableRelation = if (Kind = const(Y)) B else B; } modify(NoElse) { TableRelation = if (Kind = const(Y)) B; } modify(CondBase) { TableRelation = B; }
    modify(KeyFieldNoElse) { TableRelation = if (Kind = const(Y)) B; } modify(OtherFieldNoElse) { TableRelation = if (Kind = const(Y)) B; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Uncond() var F: Record "Field"; begin F.Get(50003, 3); if F.RelationTableNo <> 50001 then Error('uncond %1', F.RelationTableNo); end;
  [Test] procedure UncondFieldNo() var F: Record "Field"; begin F.Get(50003, 3); if F.RelationFieldNo <> 0 then Error('uncond field %1', F.RelationFieldNo); end;
  [Test] procedure ElseArm() var F: Record "Field"; begin F.Get(50003, 4); if F.RelationTableNo <> 50001 then Error('else %1', F.RelationTableNo); end;
  [Test] procedure NoElse() var F: Record "Field"; begin F.Get(50003, 5); if F.RelationTableNo <> 50001 then Error('noelse %1', F.RelationTableNo); end;
  [Test] procedure CondBase() var F: Record "Field"; begin F.Get(50003, 6); if (F.RelationTableNo <> 0) or (F.RelationFieldNo <> 0) then Error('condbase %1', F.RelationTableNo); end;
  [Test] procedure OtherColumn() var F: Record "Field"; begin F.Get(50003, 5); if F.FieldName <> 'NoElse' then Error('name %1', F.FieldName); end;
  [Test] procedure KeyFieldNoElse() var F: Record "Field"; begin F.Get(50003, 7); if F.RelationFieldNo = 0 then; end;
  [Test] procedure OtherFieldNoElse() var F: Record "Field"; begin F.Get(50003, 8); if F.RelationFieldNo = 0 then; end; }"#;
    let o = outcomes(src);
    passes(&o, "Uncond");
    passes(&o, "ElseArm");
    let hits = ext_event_hits(src, None);
    let (_, o_field_no, ids) = hits
        .iter()
        .find(|(n, _, _)| n == "UncondFieldNo")
        .expect("UncondFieldNo");
    assert_eq!(*o_field_no, Outcome::Pass, "UncondFieldNo: {o_field_no:?}");
    assert_eq!(*ids, ["relation-field-no-without-field"], "UncondFieldNo");
    // A conditional base relation reads 0 whatever the extension adds (:368, :409, :450, :491).
    passes(&o, "CondBase");
    passes(&o, "OtherColumn");
    for name in ["NoElse", "KeyFieldNoElse", "OtherFieldNoElse"] {
        let why = not_run(&o, name);
        assert!(why.contains("ends in a condition"), "{name}: {why}");
    }
}

/// A relation the runner cannot read, or whose table is not in the program, leaves the two relation columns of the Field row
/// unknown: a read of one is refused, the row's other columns read. The compiler checks both relations, so no corpus case can hold them.
#[test]
fn field_row_of_a_relation_the_runner_cannot_read_reads_its_other_columns() {
    let src = r#"table 50001 "H" { fields { field(1; Id; Integer) { } field(2; NoTable; Code[20]) { TableRelation = "Not There"; }
  field(3; NoField; Code[20]) { TableRelation = if (Nope = const(1)) "H"; } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Names() var F: Record "Field"; begin F.Get(50001, 2); F.TestField(FieldName, 'NoTable'); F.Get(50001, 3); F.TestField(FieldName, 'NoField'); end;
  [Test] procedure NoTableTable() var F: Record "Field"; begin F.Get(50001, 2); if F.RelationTableNo = 0 then; end;
  [Test] procedure NoTableField() var F: Record "Field"; begin F.Get(50001, 2); if F.RelationFieldNo = 0 then; end;
  [Test] procedure NoFieldTable() var F: Record "Field"; begin F.Get(50001, 3); if F.RelationTableNo = 0 then; end;
  [Test] procedure NoFieldField() var F: Record "Field"; begin F.SetRange(TableNo, 50001); F.SetRange("No.", 3); F.SetRange(RelationFieldNo, 0); if F.FindFirst() then; end; }"#;
    let o = outcomes(src);
    passes(&o, "Names");
    for (name, text) in [
        ("NoTableTable", "`Not There` is not compiled"),
        ("NoTableField", "`Not There` is not compiled"),
        ("NoFieldTable", "whose TableRelation is not understood"),
        ("NoFieldField", "whose TableRelation is not understood"),
    ] {
        let why = not_run(&o, name);
        assert!(why.contains(text), "{name}: {why}");
    }
}

/// The code coverage tables hold nothing until a recording starts; after one they hold what ran
/// (corpus:"Test Code Coverage Table", corpus:"Test Code Coverage Per Test"). `Line No.` is a source line.
#[test]
fn code_coverage_tables_hold_what_was_recorded_and_delete_all_empties_them() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  procedure Initialize() var C: Record "Code Coverage"; R: Record "Code Coverage Tests Run"; L: Record "Code Coverage Test Lookup"; begin CodeCoverageLog(false, false); C.DeleteAll(); R.DeleteAll(); L.DeleteAll(); end;
  procedure Branch(V: Integer): Integer
  begin
    if V > 1 then
      exit(1);
    exit(0);
  end;
  [Test] procedure EmptyAtFirst() var C: Record "Code Coverage"; begin if not C.IsEmpty() then Error('rows'); end;
  [Test] procedure RowsAfterRecording()
  var C: Record "Code Coverage";
  begin Initialize();
    CodeCoverageLog(true, false); Branch(5); CodeCoverageLog(false, false);
    C.SetRange("Object Type", C."Object Type"::Codeunit); C.SetRange("Object ID", 50000);
    C.SetRange("Line Type", C."Line Type"::"Trigger/Function"); C.SetRange("Line No.", 3);
    if C.IsEmpty() then Error('declaration row');
    C.SetRange("Line Type", C."Line Type"::Code); C.SetRange("Line No.", 6);
    C.FindFirst(); if C."No. of Hits" = 0 then Error('hit');
    C.SetRange("Line No.", 7);
    C.FindFirst(); if C."No. of Hits" <> 0 then Error('not hit');
  end;
  [Test] procedure NothingRecordedWhileOff()
  var C: Record "Code Coverage";
  begin Initialize();
    Branch(5); C.SetRange("Object ID", 50000);
    if not C.IsEmpty() then Error('rows');
  end;
  [Test] procedure DeleteAllEmptiesIt() var C: Record "Code Coverage"; begin Initialize(); CodeCoverageLog(true, false); Branch(1); CodeCoverageLog(false, false); C.DeleteAll(); if not C.IsEmpty() then Error('rows'); end;
  [Test] procedure AFilteredDeleteAllLeavesTheOtherRows() var C: Record "Code Coverage"; begin Initialize(); CodeCoverageLog(true, false); Branch(1); CodeCoverageLog(false, false); C.SetRange("Object ID", 1); C.DeleteAll(); C.Reset(); if C.IsEmpty() then Error('gone'); end;
  [Test] procedure ARecordingAfterDeleteAllStartsFromNothing()
  var C: Record "Code Coverage";
  begin Initialize();
    CodeCoverageLog(true, false); Branch(1); CodeCoverageLog(false, false); C.DeleteAll();
    CodeCoverageLog(true, false); CodeCoverageLog(false, false);
    C.SetRange("Object ID", 50000); C.SetRange("Line No.", 6);
    if not C.IsEmpty() then Error('old rows came back');
  end; }"#,
    );
    passes(&o, "EmptyAtFirst");
    passes(&o, "RowsAfterRecording");
    passes(&o, "NothingRecordedWhileOff");
    passes(&o, "DeleteAllEmptiesIt");
    passes(&o, "AFilteredDeleteAllLeavesTheOtherRows");
    passes(&o, "ARecordingAfterDeleteAllStartsFromNothing");
}

/// corpus:"Probe Coverage Line Text": the `begin` and `end` lines have `Empty` rows, every row's `Line` holds the
/// platform's text for an app without source, and the status is Covered, Not Covered or Non Applicable.
#[test]
fn code_coverage_rows_of_an_app_without_source_hold_the_platform_text_and_a_status() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  procedure Branch(V: Integer): Integer
  begin
    if V > 1 then
      exit(1);
    exit(0);
  end;
  [Test] procedure Rows()
  var C: Record "Code Coverage"; Rows: Text;
  begin
    CodeCoverageLog(false, false); C.DeleteAll();
    CodeCoverageLog(true, false); Branch(5); CodeCoverageLog(false, false);
    C.SetRange("Object ID", 50000); C.SetRange("Line No.", 2, 7);
    C.FindSet();
    repeat
      if not C.Line.StartsWith('The extension that declares this object has its manifest property ShowMyCode') then Error('line text %1', C.Line);
      Rows += Format(C."Line No.") + ' ' + Format(C."Line Type") + ' ' + Format(C."No. of Hits") + ' ' + Format(C."Code Coverage Status") + '|';
    until C.Next() = 0;
    if Rows <> '2 Trigger/Function 0 Non Applicable|3 Empty 0 Non Applicable|4 Code 1 Covered|5 Code 1 Covered|6 Code 0 Not Covered|7 Empty 0 Non Applicable|' then Error(Rows);
  end; }"#,
    );
    passes(&o, "Rows");
}

/// A `[Test]` procedure that starts while recording has a Tests Run row, and the methods that run
/// inside it a Test Lookup row each; a call outside any test leaves none
/// (corpus:"Test Code Coverage Per Test").
#[test]
fn code_coverage_notes_the_tests_that_start_while_recording() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  procedure Initialize() var C: Record "Code Coverage"; R: Record "Code Coverage Tests Run"; L: Record "Code Coverage Test Lookup"; begin CodeCoverageLog(false, false); C.DeleteAll(); R.DeleteAll(); L.DeleteAll(); end;
  procedure Helper(): Integer begin exit(1); end;
  [Test] procedure Inner() begin Helper(); end;
  [Test] procedure ATestStartedWhileRecording()
  var R: Record "Code Coverage Tests Run"; L: Record "Code Coverage Test Lookup";
  begin Initialize();
    CodeCoverageLog(true, false); Inner(); CodeCoverageLog(false, false);
    R.SetRange("Object ID", 50000);
    if R.Count() <> 1 then Error('one test row');
    R.FindFirst(); if R."Method Name" <> 'Inner' then Error('name');
    L.SetRange("Object ID", 50000); L.SetRange("Test ID", R."Test ID");
    if L.Count() <> 1 then Error('one method inside the test');
    L.FindFirst(); if L."Method ID" = R."Method ID" then Error('the test itself is no method inside it');
  end;
  [Test] procedure ACallOutsideAnyTest()
  var R: Record "Code Coverage Tests Run"; L: Record "Code Coverage Test Lookup";
  begin Initialize();
    CodeCoverageLog(true, false); Helper(); CodeCoverageLog(false, false);
    R.SetRange("Object ID", 50000); L.SetRange("Object ID", 50000);
    if not R.IsEmpty() then Error('tests run');
    if not L.IsEmpty() then Error('lookup');
  end; }"#,
    );
    passes(&o, "ATestStartedWhileRecording");
    passes(&o, "ACallOutsideAnyTest");
}

/// All Profile (corpus:"Test All Profile Table"): stored and seeded from the profile objects. The delete
/// rule for an installed app's row needs an app with a GUID id: the corpus pins it.
#[test]
fn a_profile_object_is_a_row_and_a_tenant_row_can_be_added_and_removed() {
    let o = outcomes(
        r#"page 50001 "Center" { PageType = RoleCenter; }
profile "My Profile" { Caption = 'My Caption'; RoleCenter = Center; Enabled = true; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Present() var P: Record "All Profile"; begin P.SetRange("Profile ID", 'My Profile'); P.FindFirst(); if P.Caption <> 'My Caption' then Error('caption'); if P."Role Center ID" <> 50001 then Error('role center'); end;
  [Test] procedure TenantRow() var P: Record "All Profile"; begin P.Scope := P.Scope::Tenant; P."Profile ID" := 'Mine'; P.Caption := 'Mine'; P.Enabled := false; P.Insert(); P.Get(P.Scope::Tenant, P."App ID", 'Mine'); P.Delete(); if P.Get(P.Scope::Tenant, P."App ID", 'Mine') then Error('still there'); end; }"#,
    );
    passes(&o, "Present");
    passes(&o, "TenantRow");
}

/// Base Application's `profile "ORDER PROCESSOR"` names its role center by page id (`RoleCenter = 9006;`): the row
/// exists with that id (about 320 Microsoft tests start with `AllProfile.SetRange("Profile ID", 'ORDER PROCESSOR')`).
#[test]
fn a_profile_that_names_its_role_center_by_page_id_is_a_row() {
    let o = outcomes(
        r#"page 50001 "Center" { PageType = RoleCenter; }
profile "BY ID" { RoleCenter = 50001; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure ById() var P: Record "All Profile"; begin P.SetRange("Profile ID", 'BY ID'); P.FindFirst(); if P."Role Center ID" <> 50001 then Error('role center %1', P."Role Center ID"); end; }"#,
    );
    passes(&o, "ById");
}

/// A platform table nothing provides rows for is still a table: a temporary record of it holds what
/// AL inserts, a variable that is declared and never read does not stop the code that has it, and
/// only a read or write of its persistent rows is refused, naming table and id. The corpus pins that
/// `temporary` borrows the shape of a platform table and the provider never sees the record
/// (corpus:"Test Temporary Virtual Tbl Rec", for Field, Date and Aggregate Permission Set);
/// WMS Management keeps its error log in `Record "License Information" temporary`.
#[test]
fn a_platform_table_without_provider_works_as_a_temporary_record_and_is_refused_otherwise() {
    let o = outcomes(
        r#"codeunit 50001 "Holder" { var L: Record "License Information" temporary; G: Record "License Information";
  procedure Log(N: Integer; T: Text) begin L."Line No." := N; L.Text := CopyStr(T, 1, 250); L.Insert(); end;
  procedure Count(): Integer begin exit(L.Count()); end; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure TemporaryRoundTrips() var H: Codeunit Holder; begin H.Log(1, 'a'); H.Log(2, 'b'); if H.Count() <> 2 then Error('count %1', H.Count()); end;
  [Test] procedure DeclaredAndNeverRead() var G: Record "License Information"; begin end;
  [Test] procedure PersistentReadIsRefused() var G: Record "License Information"; begin if G.Get(1) then; end;
  [Test] procedure PersistentWriteIsRefused() var L: Record "License Information"; begin L."Line No." := 1; L.Insert(); end; }"#,
    );
    passes(&o, "TemporaryRoundTrips");
    passes(&o, "DeclaredAndNeverRead");
    for t in ["PersistentReadIsRefused", "PersistentWriteIsRefused"] {
        let why = not_run(&o, t);
        assert!(why.contains("has no provider"), "{t}: {why}");
    }
    let why = not_run(&o, "PersistentReadIsRefused");
    assert!(
        why.contains("platform table 'License Information' (2000000040)"),
        "{why}"
    );
}

/// Columns that the declaration describes, filled from it: the caption, card page and editability of
/// a page, and the table name, caption, class and enabled flag of a field. Not pinned by a corpus
/// test: Page Management reads CardPageID off the lookup page and Microsoft's tests read the others
/// (docs/probes-needed.md, "Probe batch 5").
#[test]
fn declared_caption_card_page_class_and_enabled_are_read_from_the_declaration() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Integer) { Caption = 'Number'; } field(2; Total; Decimal) { FieldClass = FlowField; CalcFormula = count(Thing); Caption = 'The total'; }
    field(3; Filt; Integer) { FieldClass = FlowFilter; } field(4; Off; Integer) { Enabled = false; } field(5; Plain; Text[10]) { } }
  keys { key(PK; "No.") { Clustered = true; } } }
page 50002 "Thing Card" { PageType = Card; SourceTable = Thing; Caption = 'A card'; }
page 50003 "Thing List" { PageType = List; SourceTable = Thing; CardPageID = "Thing Card"; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Pages() var M: Record "Page Metadata"; begin M.Get(50003); if M.CardPageID <> 50002 then Error('card %1', M.CardPageID); if M.Caption <> 'Thing List' then Error('caption %1', M.Caption);
    M.Get(50002); if M.CardPageID <> 0 then Error('no card'); if M.Caption <> 'A card' then Error('card caption %1', M.Caption); end;
  [Test] procedure Fields() var F: Record "Field"; begin
    F.Get(50001, 1); if F.TableName <> 'Thing' then Error('table name'); if F."Field Caption" <> 'Number' then Error('caption %1', F."Field Caption"); if F.Class <> F.Class::Normal then Error('class'); if not F.Enabled then Error('enabled');
    F.Get(50001, 2); if F.Class <> F.Class::FlowField then Error('flowfield'); if F."Field Caption" <> 'The total' then Error('total caption');
    F.Get(50001, 3); if F.Class <> F.Class::FlowFilter then Error('flowfilter'); if F."Field Caption" <> 'Filt' then Error('name as caption');
    F.Get(50001, 4); if F.Enabled then Error('disabled'); end; }"#,
    );
    passes(&o, "Pages");
    passes(&o, "Fields");
}

/// A key states `MaintainSIFTIndex` and `ObsoleteState`, a table its `DrillDownPageId`; the tables
/// report them (probe batch 5: no corpus test reads them).
#[test]
fn a_keys_sift_flag_and_obsolete_state_and_a_tables_drill_down_page_are_read_from_the_declaration() {
    let o = outcomes(
        r#"table 50001 "Thing" { DrillDownPageId = "Thing List"; fields { field(1; "No."; Integer) { } field(2; Amt; Decimal) { } }
  keys { key(PK; "No.") { Clustered = true; } key(S1; Amt) { MaintainSIFTIndex = false; } key(S2; Amt, "No.") { SumIndexFields = "No."; ObsoleteState = Pending; ObsoleteReason = 'x'; ObsoleteTag = '1'; } } }
page 50002 "Thing List" { PageType = List; SourceTable = Thing; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Keys() var K: Record "Key"; begin K.SetRange(TableNo, 50001); K.SetRange("No.", 1); K.FindFirst(); if K.MaintainSIFTIndex then Error('default sift'); if K.ObsoleteState <> K.ObsoleteState::No then Error('default state');
    K.SetRange("No.", 2); K.FindFirst(); if K.MaintainSIFTIndex then Error('sift'); K.SetRange("No.", 3); K.FindFirst(); if not K.MaintainSIFTIndex then Error('sum index fields'); if K.ObsoleteState <> K.ObsoleteState::Pending then Error('pending'); end;
  [Test] procedure Table() var M: Record "Table Metadata"; begin M.Get(50001); if M.DrillDownPageId <> 50002 then Error('drill down %1', M.DrillDownPageId); end; }"#,
    );
    passes(&o, "Keys");
    passes(&o, "Table");
}

#[test]
fn a_published_application_row_passes_the_tenant_filter_of_the_retention_policy_module() {
    // corpus:"Test Reten Pol Allowed Tables": Base Application registers table 405 only when
    // System Application finds its Published Application row through
    // SetFilter("Tenant ID", '%1|%2', '', TenantId). The row must therefore satisfy that filter. The row of an app
    // under test carries TenantId() (onprem corpus:"PZ Published App Columns"/TenantId_OfCorpusAndMicrosoftApps), so the filter names
    // it as Microsoft's code does.
    let o = outcomes_app(
        "5d86850b-0d76-4eca-bd7b-951ad998e997",
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure OwnRowPassesTheTenantFilter() var P: Record "Published Application"; begin
    P.SetRange(ID, '5d86850b-0d76-4eca-bd7b-951ad998e997');
    P.SetFilter("Tenant ID", '%1|%2', '', TenantId());
    if not P.FindFirst() then Error('no row'); end; }"#,
        al_sema::check::Roots::default(),
    );
    passes(&o, "OwnRowPassesTheTenantFilter");
}

/// A relation whose condition is `Kind = filter(A | B)` lists one row with Condition Type FILTER and the member
/// ordinals joined by `|` (corpus:"PW Platform Tables Probe"/TableRelationsMetadata_FilterCondition, BC 27.5).
#[test]
fn a_filter_condition_of_option_members_lists_the_ordinals() {
    let o = outcomes(
        r#"table 50001 "Target" { fields { field(1; Id; Code[10]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50002 "Source" { fields { field(1; Id; Integer) { } field(2; Kind; Option) { OptionMembers = A,B,C; }
    field(3; Ref; Code[10]) { TableRelation = if (Kind = filter(A | B)) Target.Id; } }
  keys { key(PK; Id) { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Rows() var R: Record "Table Relations Metadata"; begin
    R.SetRange("Table ID", 50002); R.SetRange("Field No.", 3); R.FindFirst();
    if R."Condition Field No." <> 2 then Error('field %1', R."Condition Field No.");
    if Format(R."Condition Type") <> 'FILTER' then Error('type %1', Format(R."Condition Type"));
    if R."Condition Value" <> '0|1' then Error('value %1', R."Condition Value"); end; }"#,
    );
    passes(&o, "Rows");
}

/// corpus:"Probe Type Forms"/FormatRecord_AssignmentCopiesBlobBytes (BC 27.5): a record assigned from one that
/// was never inserted shows its Blob as filled, and CalcFields then reads the Blob back empty (no stored row).
#[test]
fn calc_fields_of_a_blob_whose_row_is_not_stored_leaves_it_empty() {
    let o = outcomes(
        r#"table 50001 "Blobby" { fields { field(1; Id; Integer) { } field(2; Pic; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Copy() var R: Record "Blobby"; C: Record "Blobby"; Out: OutStream; Ins: InStream; T: Text; begin
    R.Id := 1; R.Pic.CreateOutStream(Out); Out.WriteText('abc'); C := R;
    if not C.Pic.HasValue() then Error('copy has no blob'); C.CalcFields(Pic); C.Pic.CreateInStream(Ins); Ins.ReadText(T);
    if T <> '' then Error('blob %1', T); end; }"#,
    );
    passes(&o, "Copy");
}

/// A filter on "Number of Calls" or "Active Manual Instances" is answered from the session's counts
/// (corpus:"PW Platform Tables Probe"/EventSubscription_FilterOnNumberOfCalls, BC 27.5 observes it).
#[test]
fn event_subscriptions_can_be_filtered_on_the_session_counts() {
    let o = outcomes(
        r#"codeunit 50001 "Pub" { [IntegrationEvent(false, false)] procedure OnThing() begin end; procedure Raise() begin OnThing(); end; }
codeunit 50002 "Sub" { [EventSubscriber(ObjectType::Codeunit, Codeunit::"Pub", 'OnThing', '', false, false)] local procedure H1() begin end; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Counts() var E: Record "Event Subscription"; P: Codeunit "Pub"; begin
    E.SetFilter("Number of Calls", '>0'); if E.Count() <> 0 then Error('before %1', E.Count());
    P.Raise(); E.Reset(); E.SetFilter("Number of Calls", '>0'); E.SetRange("Subscriber Codeunit ID", 50002);
    if E.Count() <> 1 then Error('after %1', E.Count()); E.FindFirst(); if E."Number of Calls" <> 1 then Error('calls');
    E.Reset(); E.SetRange("Subscriber Codeunit ID", 50002); E.SetRange("Active Manual Instances", 0); if E.Count() <> 1 then Error('manual'); end; }"#,
    );
    passes(&o, "Counts");
}

/// Tenant Web Service and Web Service take Insert, Modify and Delete from AL
/// (corpus:"PZ Platform Survey"/PlatformTable_TenantWebService, corpus:"PZ Platform Survey"/PlatformTable_WebService). A fresh tenant holds 64 Tenant Web Service rows, every
/// column pinned (corpus:"LT AD Plat Rows WebSvc", count corpus:"LT AD Plat Rows WebSvc"/Count_TenantWebService). Microsoft's DemoTool (Create
/// Web Services) calls CreateTenantWebService for page 89, which finds 'Job List' (onprem metadata/PtWebServiceRows.al:229).
#[test]
fn tenant_web_service_holds_the_rows_of_a_fresh_tenant_and_takes_writes() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Writes() var R: Record "Tenant Web Service"; W: Record "Web Service"; begin
    R.Init(); R."Object Type" := R."Object Type"::Page; R."Service Name" := 'Zed'; R.Insert();
    R."Object ID" := 21; R.Modify(); if not R.Get(R."Object Type"::Page, 'Zed') then Error('lost'); R.Delete();
    W.Init(); W."Object Type" := W."Object Type"::Page; W."Service Name" := 'Zed'; W.Insert(); W.Delete(); end;
  [Test] procedure Rows() var R: Record "Tenant Web Service"; begin if R.Count() <> 64 then Error('count %1', R.Count());
    R.FindFirst(); if (R."Object Type" <> R."Object Type"::Codeunit) or (R."Service Name" <> 'WorkflowActionResponse') or (R."Object ID" <> 1544) or not R.Published then Error('first');
    if not R.Get(R."Object Type"::Page, 'Job List') then Error('89'); if (R."Object ID" <> 89) or R.ExcludeNonEditableFlowFields then Error('id');
    if R.Get(R."Object Type"::Page, 'Nope') then Error('nope'); end; }"#,
    );
    passes(&o, "Writes");
    passes(&o, "Rows");
}

// A fresh tenant also holds 402 Tenant Web Service Columns and 29 Tenant Web Service OData rows (System Application tables 6711,
// 6710; onprem metadata/PtWebServiceRows.al:237 and :267, 'counts before' 17|64|402|29), which rows is not pinned: the runtime starts them
// empty, so a read of rows the session did not write is refused, as for Tenant Web Service Filter (6712), whose rows nothing pins.
#[test]
fn tenant_web_service_columns_odata_and_filter_refuse_reads_of_rows_they_do_not_hold() {
    let o = outcomes(
        r#"table 6710 "Tenant Web Service OData" { fields { field(1; TenantWebServiceID; RecordId) { } } keys { key(PK; TenantWebServiceID) { } } }
table 6711 "Tenant Web Service Columns" { fields { field(1; "Entry ID"; Integer) { } field(2; "Data Item"; Integer) { } } keys { key(PK; "Entry ID") { } } }
table 6712 "Tenant Web Service Filter" { fields { field(1; "Entry ID"; Integer) { } } keys { key(PK; "Entry ID") { } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Writes() var C: Record "Tenant Web Service Columns"; begin C."Entry ID" := 7; C.Insert(); if not C.Get(7) then Error('lost'); C.Delete(); end;
  [Test] procedure ColumnsCount() var C: Record "Tenant Web Service Columns"; begin if C.Count() < 0 then; end;
  [Test] procedure ODataCount() var D: Record "Tenant Web Service OData"; begin if D.IsEmpty() then; end;
  [Test] procedure FilterFind() var F: Record "Tenant Web Service Filter"; begin if F.FindFirst() then; end; }"#,
    );
    passes(&o, "Writes");
    for t in ["ColumnsCount", "ODataCount", "FilterFind"] {
        let why = not_run(&o, t);
        assert!(why.contains("Tenant Web Service"), "{t}: {why}");
    }
}

// Web Service on a fresh tenant: 17 rows, every column (corpus:"LT PT Web Service Rows"/WebService_Content,
// WebService_Content). Microsoft's DemoTool (Create Web Services) calls CreateWebService for page 42, which finds SalesOrder.
#[test]
fn web_service_holds_the_rows_of_a_fresh_tenant() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Rows() var W: Record "Web Service"; begin if W.Count() <> 17 then Error('count %1', W.Count()); W.FindFirst();
    if (W."Object Type" <> W."Object Type"::Codeunit) or (W."Service Name" <> 'CompanySetupService') or (W."Object ID" <> 1801) or not W.Published or W.ExcludeFieldsOutsideRepeater then Error('first');
    W.FindLast(); if (W."Service Name" <> 'TopCustomerOverview') or (W."Object ID" <> 100) then Error('last');
    if not W.Get(W."Object Type"::Page, 'SalesOrder') then Error('42'); if W."Object ID" <> 42 then Error('id');
    if W.Get(W."Object Type"::Page, 'Nope') then Error('nope'); end; }"#,
    );
    passes(&o, "Rows");
}

// Tenant Report Layout Selection on a fresh tenant: four rows, blank company and user, the layout names, the Base Application's
// App ID (corpus:"LT PT Cloud Tables"/QX_TenantReportLayoutSelection_RowsAndDemoShape, QX_TenantReportLayoutSelection_RowsAndDemoShape).
// Insert(true) of an existing key answers false, Modify(true) true: Microsoft's DemoTool (Create Custom Report Layout) does that.
#[test]
fn tenant_report_layout_selection_holds_the_rows_of_a_fresh_tenant() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure AppId() var S: Record "Tenant Report Layout Selection"; begin S.FindSet(); repeat if Format(S."App ID") <> '{437DBF0E-84FF-417A-965D-ED2BB9650972}' then Error(Format(S."Report ID")); until S.Next() = 0; end;
  [Test] procedure Rows() var S: Record "Tenant Report Layout Selection"; B: Guid; begin if S.Count() <> 4 then Error('count');
    if not S.Get(1302, '', B) then Error('1302'); if S."Layout Name" <> 'StandardSalesProFormaInv.docx' then Error('name');
    if S.Get(1302, CompanyName(), B) then Error('company'); S.FindLast(); if S."Layout Name" <> 'StandardSalesInvoiceBlueSimple.docx' then Error('last');
    S.Init(); S."Report ID" := 1306; S."Layout Name" := 'X.docx'; if S.Insert(true) then Error('insert'); if not S.Modify(true) then Error('modify');
    S.Get(1306, '', B); if S."Layout Name" <> 'X.docx' then Error('modified'); end; }"#,
    );
    passes(&o, "Rows");
    // corpus:"LT AD Plat Rows Layout"/Rows_TenantReportLayoutSelection_01: the Base Application's id on every row.
    passes(&o, "AppId");
}

// OData Edm Type on a fresh tenant: six keys (PtCloudTables.al:435-492, QX_ODataEdmType_RowsAndEdmXml) with their Description
// and Edm Xml (:533-606). An own row inserts, reads back and deletes as in any table.
#[test]
fn odata_edm_type_holds_the_keys_of_a_fresh_tenant() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Keys() var E: Record "OData Edm Type"; K: Text; begin if E.Count() <> 6 then Error('count'); E.FindSet(); repeat K += E."Key" + ','; until E.Next() = 0;
    if K <> 'BOOKINGSDATE,DIMENSION,DOCUMENTLINEOBJECTDETAILS,ITEM-UOM,ITEM-UOM-CONVERSION,POSTALADDRESS,' then Error(K);
    if E.Get('LTQX') then Error('get'); E.Init(); E."Key" := 'LTQX'; E.Description := 'd'; E.Insert(true); E.Get('LTQX'); if E.Description <> 'd' then Error('d'); E.Delete(); end;
  [Test] procedure Description() var E: Record "OData Edm Type"; begin E.Get('DIMENSION'); if E.Description <> 'Graph CDM - Dimension complex type.' then Error(E.Description); end;
  [Test] procedure EdmXml() var E: Record "OData Edm Type"; InS: InStream; T: Text; begin E.SetAutoCalcFields("Edm Xml"); E.Get('BOOKINGSDATE');
    E."Edm Xml".CreateInStream(InS, TextEncoding::UTF8); InS.ReadText(T);
    if T <> '<ComplexType Name="dateTimeTimeZoneType">  <Property Name="dateTime" Type="Edm.String" Nullable="false" />  <Property Name="timeZone" Type="Edm.String" /></ComplexType>' then Error(T); end; }"#,
    );
    passes(&o, "Keys");
    // PtCloudTables.al:533 RE_ODataEdmType_FreshDescriptions, :572 RE_ODataEdmType_EdmXml_BookingsDate.
    passes(&o, "Description");
    passes(&o, "EdmXml");
}

/// Field.IsPartOfPrimaryKey (column 28) is read in AL code: true for a field of the primary key
/// (corpus:"LT PM Values Tests"/FieldTable_IsPartOfPrimaryKey_OwnTable, corpus:"LT PM Values Tests"/FieldTable_IsPartOfPrimaryKey_BaseApp).
#[test]
fn is_part_of_primary_key_is_read_from_the_primary_key() {
    let o = outcomes(
        r#"table 50001 "K" { fields { field(1; A; Integer) {} field(2; B; Code[10]) {} field(3; C; Text[30]) {} } keys { key(PK; A, B) { Clustered = true; } key(S; C) {} } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Reads() var F: Record Field; begin
    F.SetRange(TableNo, 50001); F.SetRange(IsPartOfPrimaryKey, true); if F.Count() <> 2 then Error('count %1', F.Count());
    F.Reset(); F.Get(50001, 3); if F.IsPartOfPrimaryKey then Error('C is not in the key'); F.Get(50001, 2); if not F.IsPartOfPrimaryKey then Error('B is'); end; }"#,
    );
    passes(&o, "Reads");
}

/// Page Metadata InsertAllowed, ModifyAllowed and DeleteAllowed (columns 16 to 18): Yes unless the page
/// declares false; a page extension's literal wins over the base page's
/// (corpus:"LT Z Page Ext Props Tests"/ZDeleteAllowed_1, corpus:"LT Z Page Ext Props Tests"/TryD2, corpus:"LT Z Page Ext Props Tests"/ZDeleteAllowed_2, corpus:"LT Z Page Ext Props Tests"/TryD3, corpus:"LT Z Page Ext Props Tests"/ZDeleteAllowed_3, corpus:"LT Z Page Ext Props Tests"/TryD4, corpus:"LT Z Page Ext Props Tests"/ZDeleteAllowed_4, corpus:"LT Z Page Ext Props Tests"/TryI1, corpus:"LT Z Page Ext Props Tests"/ZInsertAllowed_1, corpus:"LT Z Page Ext Props Tests"/TryI2, corpus:"LT Z Page Ext Props Tests"/ZInsertAllowed_2, corpus:"LT Z Page Ext Props Tests"/TryI3, corpus:"LT Z Page Ext Props Tests"/ZInsertAllowed_3, corpus:"LT Z Page Ext Props Tests"/TryI4, corpus:"LT Z Page Ext Props Tests"/ZInsertAllowed_4, corpus:"LT Z Page Ext Props Tests"/TryM1, corpus:"LT Z Page Ext Props Tests"/TryCloseM1, corpus:"LT Z Page Ext Props Tests"/ZModifyAllowed_1, corpus:"LT Z Page Ext Props Tests"/TryM2, corpus:"LT Z Page Ext Props Tests"/TryCloseM2, corpus:"LT Z Page Ext Props Tests"/ZModifyAllowed_2, corpus:"LT Z Page Ext Props Tests"/TryM3, corpus:"LT Z Page Ext Props Tests"/TryCloseM3, corpus:"LT Z Page Ext Props Tests"/ZModifyAllowed_3, corpus:"LT Z Page Ext Props Tests"/TryM4, corpus:"LT Z Page Ext Props Tests"/TryCloseM4, corpus:"LT Z Page Ext Props Tests"/ZModifyAllowed_4, ZDeleteAllowed_1 to ZModifyAllowed_4).
/// Two extensions that set the same property are not pinned and are refused.
#[test]
fn page_metadata_allowed_columns_follow_the_page_and_its_extension() {
    let o = outcomes(
        r#"page 50010 "B1" { PageType = List; }
pageextension 50011 "E1" extends "B1" { DeleteAllowed = false; }
page 50012 "B2" { PageType = List; InsertAllowed = false; ModifyAllowed = false; }
pageextension 50013 "E2" extends "B2" { InsertAllowed = true; }
page 50014 "B3" { PageType = List; }
page 50015 "B4" { PageType = List; }
pageextension 50016 "E4a" extends "B4" { DeleteAllowed = false; }
pageextension 50017 "E4b" extends "B4" { DeleteAllowed = true; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure ExtensionFalse() var M: Record "Page Metadata"; begin M.Get(50010); if not M.InsertAllowed or not M.ModifyAllowed or M.DeleteAllowed then Error('x'); end;
  [Test] procedure BaseFalseExtensionTrue() var M: Record "Page Metadata"; begin M.Get(50012); if not M.InsertAllowed or M.ModifyAllowed or not M.DeleteAllowed then Error('x'); end;
  [Test] procedure Plain() var M: Record "Page Metadata"; begin M.Get(50014); if not (M.InsertAllowed and M.ModifyAllowed and M.DeleteAllowed) then Error('x'); end;
  [Test] procedure TwoExtensions() var M: Record "Page Metadata"; begin M.Get(50015); if M.DeleteAllowed then; end; }"#,
    );
    for t in ["ExtensionFalse", "BaseFalseExtensionTrue", "Plain"] {
        passes(&o, t);
    }
    let why = not_run(&o, "TwoExtensions");
    assert!(
        why.contains("DeleteAllowed") && why.contains("50015") || why.contains("B4"),
        "{why}"
    );
}

/// A column of a platform row whose value nothing pins is unknown: a dynamic read of it (FieldRef.Value, Format, a filter on
/// it, TransferFields into another type, a read or a filter on a copy) is refused and names the table and the field, while
/// the other columns, FindSet and Count of the same rows run, a copy can be stored, and a value written into the buffer
/// reads back. ExternalName (10) of the Field table is pinned blank for a field that declares none
/// (corpus:"PZ Field Obsolete Rows"/FieldRows_AllColumns_OfLivePendingAndRemovedField); for the field that declares one it is unknown.
#[test]
fn an_unknown_column_of_a_platform_row_is_refused_where_it_is_read_dynamically() {
    let o = outcomes(
        r#"table 50003 "Buf" { fields { field(1; TableNo; Integer) { } field(2; "No."; Integer) { } field(9; "Type Name"; Text[30]) { } field(40; Ext; Integer) { ExternalName = 'ext'; } field(10; ExternalName; Text[100]) { } }
  keys { key(PK; TableNo, "No.") { Clustered = true; } } }
table 50004 "Buf2" { fields { field(1; TableNo; Integer) { } field(2; "No."; Integer) { } field(10; ExternalName; Text[20]) { } }
  keys { key(PK; TableNo, "No.") { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure OtherColumnsAndCountRun() var F: Record Field; R: RecordRef; N: Integer; begin
    F.SetRange(TableNo, 50003); F.SetRange("No.", 1, 40); if F.Count() <> 5 then Error('count %1', F.Count()); F.FindSet();
    repeat N += 1; until F.Next() = 0; if N <> 5 then Error('n');
    F.Get(50003, 9); R.GetTable(F); if Format(R.Field(9).Value) <> 'Text30' then Error('text %1', R.Field(9).Value);
    F.Get(50003, 40); R.GetTable(F); if Format(R.Field(4).Value) <> 'Ext' then Error('name %1', R.Field(4).Value); end;
  [Test] procedure FieldRefValue() var F: Record Field; R: RecordRef; T: Text; begin
    F.Get(50003, 40); R.GetTable(F); T := R.Field(10).Value; end;
  [Test] procedure FormatFieldRef() var F: Record Field; R: RecordRef; FR: FieldRef; begin
    F.Get(50003, 40); R.GetTable(F); FR := R.Field(10); if Format(FR) = 'x' then; end;
  [Test] procedure FilterOnIt() var R: RecordRef; begin
    R.Open(Database::Field); R.Field(1).SetRange(50003); R.Field(10).SetRange('Integer'); if R.IsEmpty() then; end;
  [Test] procedure TransferFieldsCarriesIt() var F: Record Field; B: Record Buf temporary; begin
    F.Get(50003, 40); B.TransferFields(F); B.Insert(); end;
  [Test] procedure TransferFieldsThenRead() var F: Record Field; B: Record Buf temporary; X: Text; begin
    F.Get(50003, 40); B.TransferFields(F); X := B.ExternalName; end;
  [Test] procedure TransferFieldsIntoAnotherType() var F: Record Field; B: Record Buf2 temporary; begin
    F.Get(50003, 40); B.TransferFields(F); end;
  [Test] procedure CopiedIntoATemporaryRecord() var F: Record Field; T: Record Field temporary; begin
    F.Get(50003, 40); T := F; T.Insert(); F.Get(50003, 9); T := F; T.Insert();
    T.SetRange(TableNo, 50003); if T.Count() <> 2 then Error('copies %1', T.Count()); T.Get(50003, 9); end;
  [Test] procedure CopyFilteredOnIt() var F: Record Field; T: Record Field temporary; R: RecordRef; begin
    F.Get(50003, 40); T := F; T.Insert(); R.GetTable(T); R.Field(10).SetRange('Integer'); if R.IsEmpty() then; end;
  [Test] procedure CopyReadBack() var F: Record Field; T: Record Field temporary; R: RecordRef; X: Text; begin
    F.Get(50003, 40); T := F; T.Insert(); T.Get(50003, 40); R.GetTable(T); X := R.Field(10).Value; end;
  [Test] procedure WrittenReadsBack() var F: Record Field; R: RecordRef; begin
    F.Get(50003, 40); R.GetTable(F); R.Field(10).Value := 'mine';
    if Format(R.Field(10).Value) <> 'mine' then Error('read back'); end; }"#,
    );
    passes(&o, "OtherColumnsAndCountRun");
    passes(&o, "WrittenReadsBack");
    // A copy of the row can be stored and counted; a filter on the column, or a read of it, is refused there too.
    passes(&o, "CopiedIntoATemporaryRecord");
    passes(&o, "TransferFieldsCarriesIt");
    for t in [
        "FieldRefValue",
        "FormatFieldRef",
        "FilterOnIt",
        "TransferFieldsThenRead",
        "TransferFieldsIntoAnotherType",
        "CopyFilteredOnIt",
        "CopyReadBack",
    ] {
        let why = not_run(&o, t);
        assert!(
            why.contains("field 'ExternalName' of platform table 'Field' is not known"),
            "{t}: {why}"
        );
    }
}

/// "Type Name" of the Field table is the type's name, with the length of a Text or Code, for every type a table field can
/// have (corpus:"LT BA Field Type Name"/BaFieldTypeName_Scalars, corpus:"LT BA Field Type Name"/BaFieldTypeName_Others; an enum reads `Option`). OptimizeForTextSearch declared on a Code
/// field reads as declared (record/LtAkFulltext.al:141-170).
#[test]
fn field_type_name_is_pinned_for_every_type() {
    let o = outcomes(
        r#"enum 50001 "E" { value(0; A) { } }
table 50006 "Types" { fields { field(1; FInteger; Integer) { } field(2; FCode; Code[20]) { } field(3; FDecimal; Decimal) { }
  field(4; FOption; Option) { OptionMembers = A,B; } field(5; FEnum; Enum "E") { } field(6; FBoolean; Boolean) { }
  field(7; FDate; Date) { } field(8; FDateTime; DateTime) { } field(9; FTime; Time) { } field(10; FGuid; Guid) { }
  field(11; FBlob; Blob) { } field(12; FMedia; Media) { } field(13; FMediaSet; MediaSet) { } field(14; FBigInteger; BigInteger) { }
  field(15; FDuration; Duration) { } field(16; FDateFormula; DateFormula) { } field(17; FRecordId; RecordId) { }
  field(18; FText; Text[100]) { } field(19; FTableFilter; TableFilter) { }
  field(20; FCodeFts; Code[30]) { OptimizeForTextSearch = true; } field(21; FCodePlain; Code[30]) { } }
  keys { key(PK; FInteger) { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure TypeNames() var F: Record Field; R: Text; begin
    F.SetRange(TableNo, 50006); F.SetRange("No.", 1, 19); F.FindSet();
    repeat R += F.FieldName + ':' + F."Type Name" + '/' + Format(F.Len) + ' '; until F.Next() = 0;
    if R <> 'FInteger:Integer/4 FCode:Code20/20 FDecimal:Decimal/12 FOption:Option/4 FEnum:Option/4 FBoolean:Boolean/4 FDate:Date/4 FDateTime:DateTime/8 FTime:Time/4 FGuid:GUID/16 FBlob:BLOB/8 FMedia:Media/16 FMediaSet:MediaSet/16 FBigInteger:BigInteger/8 FDuration:Duration/8 FDateFormula:DateFormula/32 FRecordId:RecordID/448 FText:Text100/100 FTableFilter:TableFilter/504 ' then Error(R); end;
  [Test] procedure CodeFieldOptimizeForTextSearch() var F: Record Field; begin
    F.Get(50006, 20); if not F.OptimizeForTextSearch then Error('declared');
    F.Get(50006, 21); if F.OptimizeForTextSearch then Error('plain'); end; }"#,
    );
    passes(&o, "TypeNames");
    passes(&o, "CodeFieldOptimizeForTextSearch");
}

/// A column of a table of `PINNED_COLUMNS` that the list does not name is unknown in every row the provider lists
/// (`platform::mark_unpinned`): a dynamic read of it is refused, the pinned columns of the same row read as before.
/// Column 14 of Table Metadata is not pinned (column 7 is since corpus bump 27); ID (1) and Name (3) are (corpus:"Test Table Metadata Virt Tbl").
#[test]
fn an_unpinned_column_of_a_listed_platform_table_is_unknown_in_every_row() {
    let o = outcomes(
        r#"table 50005 "Probe Tbl" { fields { field(1; K; Integer) { } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure PinnedColumnReads() var M: Record "Table Metadata"; R: RecordRef; begin
    M.Get(50005); R.GetTable(M);
    if Format(R.Field(3).Value) <> 'Probe Tbl' then Error('name %1', R.Field(3).Value); end;
  [Test] procedure UnpinnedColumnIsRefused() var M: Record "Table Metadata"; R: RecordRef; T: Text; begin
    M.Get(50005); R.GetTable(M); T := Format(R.Field(14).Value); end; }"#,
    );
    passes(&o, "PinnedColumnReads");
    let why = not_run(&o, "UnpinnedColumnIsRefused");
    assert!(
        why.contains("platform table 'Table Metadata' is not known for any row"),
        "{why}"
    );
}

/// CodeUnit Metadata TestType (9) and RequiredTestIsolation (10) read the codeunit's declared properties; a test
/// codeunit without them reads UnitTest and None (corpus:"LT X Object Props Tests"/TestCodeunits_TestTypeAndRequiredTestIsolation_InMetadata, corpus:"LT X Object Props Tests"/TestCodeunits_TestTypeAndRequiredTestIsolation_InMetadata2, corpus:"LT X Object Props Tests"/TestCodeunits_TestTypeAndRequiredTestIsolation_InMetadata3).
#[test]
fn codeunit_metadata_reads_the_declared_test_type_and_isolation() {
    let o = outcomes(
        r#"codeunit 50001 "Int" { Subtype = Test; TestType = IntegrationTest; RequiredTestIsolation = Disabled; }
codeunit 50002 "Unc" { Subtype = Test; TestType = Uncategorized; RequiredTestIsolation = Codeunit; }
codeunit 50003 "Ai" { Subtype = Test; TestType = AITest; RequiredTestIsolation = Function; }
codeunit 50004 "Def" { Subtype = Test; }
codeunit 50000 "T" { Subtype = Test;
  local procedure Facts(Id: Integer): Text var M: Record "CodeUnit Metadata"; begin
    M.Get(Id); exit(Format(M.TestType) + '|' + Format(M.RequiredTestIsolation) + '|' + Format(M.TestType, 0, 2) + '|' + Format(M.RequiredTestIsolation, 0, 2)); end;
  [Test] procedure Integration() begin if Facts(50001) <> 'IntegrationTest|Disabled|2|1' then Error('%1', Facts(50001)); end;
  [Test] procedure Uncategorized() begin if Facts(50002) <> 'Uncategorized|Codeunit|3|2' then Error('%1', Facts(50002)); end;
  [Test] procedure AiTest() begin if Facts(50003) <> 'AITest|Function|4|3' then Error('%1', Facts(50003)); end;
  [Test] procedure Defaults() begin if Facts(50004) <> 'UnitTest|None|1|0' then Error('%1', Facts(50004)); end; }"#,
    );
    for t in ["Integration", "Uncategorized", "AiTest", "Defaults"] {
        passes(&o, t);
    }
}

/// Field.OptimizeForTextSearch (62) is the declared property of a Text or Code field (record/LtAkFulltext.al:119,
/// :122, :167); the property on another type is pinned by no test, so a read of it is refused.
#[test]
fn field_optimize_for_text_search_reads_the_declared_property_of_a_text_field() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Integer) { } field(2; Txt; Text[30]) { OptimizeForTextSearch = true; }
  field(3; Plain; Text[30]) { } field(4; Num; Integer) { OptimizeForTextSearch = true; } }
  keys { key(PK; "No.") { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Declared() var F: Record Field; begin F.Get(50001, 2); if not F.OptimizeForTextSearch then Error('declared'); end;
  [Test] procedure NotDeclared() var F: Record Field; begin F.Get(50001, 3); if F.OptimizeForTextSearch then Error('plain'); end;
  [Test] procedure OnInteger() var F: Record Field; begin F.Get(50001, 4); if F.OptimizeForTextSearch then; end; }"#,
    );
    passes(&o, "Declared");
    passes(&o, "NotDeclared");
    let why = not_run(&o, "OnInteger");
    assert!(why.contains("OptimizeForTextSearch"), "{why}");
}

/// AllObj holds a TableData row next to every Table row (corpus:"LT P163 AllObj Namespace"/PW_AllObj_RowsOfTheNamespace:
/// the rows with a table's id are its TableData and its Table row), so a read over every object type counts both.
#[test]
fn an_all_obj_read_over_every_object_type_counts_the_table_data_row() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure TableTypeCounts() var A: Record AllObj; begin A.SetRange("Object Type", A."Object Type"::Table); A.SetRange("Object ID", 50001); if A.Count() <> 1 then Error('%1', A.Count()); end;
  [Test] procedure AnyTypeCount() var A: Record AllObj; begin A.SetRange("Object ID", 50001); if A.Count() <> 2 then Error('%1', A.Count()); end; }"#,
    );
    passes(&o, "TableTypeCounts");
    passes(&o, "AnyTypeCount");
}

/// The test session's own Session row: Login Type "Username and Password" (ordinal 2), and "Application Name" the
/// Active Session "Client Type" of the web client (corpus:"W6 Session TimeZone"/Session_OwnRow_HostColumns, corpus:"W5 Session Facts Tests"/ClientType_CurrentAndDefault,
/// corpus:"Test Session Virtual Table"/SessionTable_MySessionRow_ApplicationNameIsActiveSessionsClientType).
#[test]
fn the_session_row_is_a_web_client_session_logged_in_by_user_name_and_password() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure LoginType() var S: Record Session; begin S.SetRange("My Session", true); S.FindFirst();
    if Format(S."Login Type") <> 'Username and Password' then Error('%1', S."Login Type");
    if Format(S."Login Type", 0, 2) <> '2' then Error('ordinal'); end;
  [Test] procedure ClientType() var A: Record "Active Session"; begin A.Get(ServiceInstanceId(), SessionId());
    if A."Client Type" <> A."Client Type"::"Web Client" then Error('%1', A."Client Type"); end; }"#,
    );
    passes(&o, "LoginType");
    passes(&o, "ClientType");
}

/// Code Coverage Tests Run "Method ID" is one number for every test procedure, not below 1000: 469735107
/// (corpus:"PW Code Coverage Rows Probe"/NestedTest_TestsRunAndLookupRows; corpus:"W6 Code Coverage Ids"/MethodId_SameBody_DifferentNames_TestsRunRows, corpus:"W6 Code Coverage Ids"/MethodId_TestsRunVersusTestLookup, corpus:"W6 Code Coverage Ids"/MethodId_SameProcedure_TwoRecordings). Only comparisons of it run; a read
/// that shows it is refused (see a_tests_run_method_id_is_refused_where_its_number_would_show).
#[test]
fn code_coverage_tests_run_method_id_is_the_one_number_of_a_test_procedure() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  procedure Initialize() var C: Record "Code Coverage"; R: Record "Code Coverage Tests Run"; L: Record "Code Coverage Test Lookup"; begin CodeCoverageLog(false, false); C.DeleteAll(); R.DeleteAll(); L.DeleteAll(); end;
  [Test] procedure One() begin if StrLen('x') = 0 then Error('x'); end;
  [Test] procedure Two() begin if StrLen('xyz') = 0 then Error('x'); end;
  [Test] procedure Ids()
  var R: Record "Code Coverage Tests Run"; A: Integer;
  begin Initialize();
    CodeCoverageLog(true, false); One(); CodeCoverageLog(false, false);
    R.SetRange("Object ID", 50000); R.SetRange("Method Name", 'One'); R.FindFirst(); A := R."Method ID";
    // Two tests in one recording share a Test ID, which the runtime's table cannot hold: one recording each.
    Initialize(); CodeCoverageLog(true, false); Two(); CodeCoverageLog(false, false);
    R.SetRange("Method Name", 'Two'); R.FindFirst();
    if (A <> 469735107) or (R."Method ID" <> A) then Error('the ids differ');
  end; }"#,
    );
    passes(&o, "Ids");
}

/// Published Application.Description (15) holds the manifest's description as UTF-8 text (onprem
/// corpus:"PZ Published App Columns"/TenantVisible_Installed_AndDescription_OfWellKnownApps). An app whose manifest description is not known (here the System app,
/// whose source carries no manifest) is refused rather than answered blank, and so is the Description of the row of the
/// Application aggregate, which the program has no app for.
#[test]
fn published_application_description_is_the_manifest_text() {
    let mut src = String::from(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Name() var A: Record "Published Application"; begin A.SetRange(ID, 'a1b2c3d4-e5f6-7890-abcd-ef1234567890'); A.FindFirst(); if A.Name <> 'main' then Error('%1', A.Name); end;
  [Test] procedure Description() var A: Record "Published Application"; InS: InStream; T: Text; begin A.SetRange(ID, 'a1b2c3d4-e5f6-7890-abcd-ef1234567890'); A.FindFirst();
    A.CalcFields(Description); if not A.Description.HasValue() then Error('no value');
    A.Description.CreateInStream(InS, TextEncoding::UTF8); InS.ReadText(T, 40); if T <> 'Ground-up test suite covering the in-sco' then Error(T); end;
  [Test] procedure NotKnown() var A: Record "Published Application"; begin A.SetRange(Name, 'System'); A.FindFirst(); A.CalcFields(Description); if A.Description.HasValue() then; end;
  [Test] procedure ApplicationRow() var A: Record "Published Application"; begin A.SetRange(ID, 'c1335042-3002-4257-bf8a-75c898ccb1b8'); A.FindFirst(); A.CalcFields(Description); if A.Description.HasValue() then; end;
  [Test] procedure OtherName() var A: Record "Published Application"; begin A.SetRange(Name, 'main'); if A.Count() <> 1 then Error('count'); end; }"#,
    );
    src.push('\n');
    let (engine, l) = engine_described(
        "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
        &src,
        "Ground-up test suite covering the in-scope AL language",
    );
    let o = run_all(&engine, &l);
    passes(&o, "Name");
    passes(&o, "Description");
    let why = not_run(&o, "NotKnown");
    assert!(why.contains("Description"), "{why}");
    // The Application aggregate has no app in the program; a tier always publishes it (corpus:"PZ Published App Columns"/TenantVisible_Installed_AndDescription_OfWellKnownApps).
    // Its row is listed, but the content of its Description is not pinned (application_row.rs).
    let why = not_run(&o, "ApplicationRow");
    assert!(why.contains("Description") && why.contains("Application app"), "{why}");
    passes(&o, "OtherName");
}

/// AllObjWithCaption: the Object Subtype of a CDS table is `CRM` (assumption `cds-table-object-subtype`, corpus PR 2743).
/// A read of its row or a filter on the column is flagged; a count of the rows is not
/// (corpus:"LT CM Install"/CountOwnObjects counts the app's objects,
/// record/table-properties/UTableCdsOrdinals.al:9 declares a CDS table).
#[test]
fn a_cds_tables_object_subtype_is_crm_and_reading_its_row_is_flagged() {
    let o = hits_as(
        r#"table 50001 "Cds Thing" { TableType = CDS; ExternalName = 'cdsthing'; fields { field(1; Id; Guid) { ExternalName = 'cdsthingid'; } }
  keys { key(PK; Id) { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure CountByName() var A: Record AllObjWithCaption; begin A.SetRange("Object ID", 50001); A.SetRange("Object Name", 'Cds Thing'); if A.Count() <> 2 then Error('count %1', A.Count()); end;
  [Test] procedure ReadSubtype() var A: Record AllObjWithCaption; begin A.Get(A."Object Type"::Table, 50001); if A."Object Subtype" <> 'CRM' then Error('%1', A."Object Subtype"); end;
  [Test] procedure FilterSubtype() var A: Record AllObjWithCaption; begin A.SetRange("Object ID", 50001); A.SetRange("Object Subtype", 'CRM'); if A.Count() <> 2 then Error('count %1', A.Count()); end; }"#,
        None,
        "27.5.0.0",
    );
    for (name, outcome, hits) in &o {
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        let flagged = hits.contains(&"cds-table-object-subtype");
        assert_eq!(flagged, name != "CountByName", "{name}: {hits:?}");
    }
}

/// An install codeunit that cannot run (here: Confirm, which raises CallbackNotAllowed in install code) is a refused step
/// (ADR-083): a test that touches the tables it could have written runs after it, flagged `ran-after-refused-step`.
/// AllObj and AllObjWithCaption are listed from the compiled objects only, so an install that reads them changes nothing
/// a test reads there: a test that reads them runs unflagged (corpus:"LT CM Install"/CountOwnObjects reads AllObjWithCaption
/// and then calls Confirm).
/// No reader of AllObjWithCaption is flagged, whoever lists it first: not a reader of a Codeunit row, and not one of the
/// app and namespace columns of a TableData row, which are pinned
/// (corpus:"LT P163 AllObj Namespace"/Y79_AllObjWithCaption_TableDataRow_AppColumns; al-runner issues 11152, 9953).
#[test]
fn every_reader_of_all_obj_with_caption_is_a_clean_pass() {
    let o = hits_as(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure FirstReader() var A: Record AllObjWithCaption; begin A.Get(A."Object Type"::Codeunit, 50000); end;
  [Test] procedure SecondReader() var A: Record AllObjWithCaption; begin A.Get(A."Object Type"::Codeunit, 50000); end;
  [Test] procedure ColumnReader() var A: Record AllObjWithCaption; G: Guid; begin A.Get(A."Object Type"::TableData, 2000000006); G := A."App Package ID"; end; }"#,
        None,
        "27.5.0.0",
    );
    for (name, outcome, hits) in &o {
        assert!(
            matches!(outcome, Outcome::Pass) && hits.is_empty(),
            "{name}: {outcome:?} {hits:?}"
        );
    }
    assert_eq!(o.len(), 3);
}

/// A mark made while a kept listing is built (here the order of `Á` and `À` in layout names) is every reader's, the one
/// that built it included (al-runner issue 11152).
#[test]
fn every_reader_of_a_kept_listing_takes_the_marks_of_its_build() {
    let o = hits_as(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure FirstReader() var L: Record "Report Layout List"; begin L.SetRange("Report ID", 50001); L.FindFirst(); end;
  [Test] procedure SecondReader() var L: Record "Report Layout List"; begin L.SetRange("Report ID", 50001); L.FindFirst(); end; }
report 50001 "R" { DefaultRenderingLayout = "Alpha"; dataset { dataitem(I; Integer) { } }
  rendering { layout("Alpha") { Type = RDLC; LayoutFile = './a.rdlc'; } layout("Á") { Type = RDLC; LayoutFile = './b.rdlc'; } layout("À") { Type = RDLC; LayoutFile = './c.rdlc'; } } }"#,
        None,
        "27.5.0.0",
    );
    for (name, outcome, hits) in &o {
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert!(hits.contains(&"latin-accent-order"), "{name}: {hits:?}");
    }
    assert_eq!(o.len(), 2);
}

#[test]
fn an_install_that_cannot_run_flags_the_tests_after_it_and_not_the_object_listings() {
    let o = hits_as(
        r#"table 50001 "Seed" { fields { field(1; Code; Code[30]) { } } keys { key(PK; Code) { Clustered = true; } } }
codeunit 50002 "Inst" { Subtype = Install;
  trigger OnInstallAppPerCompany() var A: Record AllObjWithCaption; S: Record Seed; begin S.Code := Format(A.Count()); S.Insert(); if Confirm('q') then; end; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure ReadsAllObj() var A: Record AllObjWithCaption; begin A.Get(A."Object Type"::Table, 50001); end;
  [Test] procedure ReadsSeed() var S: Record Seed; begin if S.FindFirst() then; end; }"#,
        None,
        "27.5.0.0",
    );
    let get = |n: &str| o.iter().find(|(x, _, _)| x == n).cloned().expect(n);
    assert_eq!(
        (get("ReadsAllObj").1, get("ReadsAllObj").2),
        (Outcome::Pass, Vec::<&str>::new())
    );
    // ADR-083: the install wrote Seed before it was refused, so a test that reads Seed runs after that step, flagged.
    assert_eq!(
        (get("ReadsSeed").1, get("ReadsSeed").2),
        (Outcome::Pass, vec!["ran-after-refused-step"])
    );
}

/// Table Metadata DataCaptionFields lists the ids of the fields named, a table extension's included; LinkedObject reads the
/// property (corpus:"LT X Table Props Tests"/TableProperties_Metadata_LookupDrillDownDataCaption).
#[test]
fn table_metadata_reads_data_caption_fields_of_an_extension_and_linked_object() {
    let o = outcomes(
        r#"table 50001 Thing { fields { field(1; "No."; Integer) { } field(2; A; Text[10]) { } field(4; B; Text[10]) { } } keys { key(PK; "No.") { } } }
tableextension 50003 ThingX extends Thing { DataCaptionFields = "No.", B; }
table 50004 Linked { LinkedObject = true; fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Meta() var M: Record "Table Metadata"; begin M.Get(50001); if M.DataCaptionFields <> '1,4' then Error('fields %1', M.DataCaptionFields);
    if M.LinkedObject then Error('linked'); M.Get(50004); if not M.LinkedObject then Error('not linked'); end; }"#,
    );
    passes(&o, "Meta");
}

/// The session reads the database of the oracle: `CRONUS`, in the Session and the Active Session
/// row (corpus:"LT AW Session Tests"/Session_OwnRow_HostColumnValues, corpus:"LT AW Session Tests"/ActiveSession_OwnRow_HostColumnValues).
#[test]
fn the_session_rows_name_the_cronus_database() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure SessionRow() var S: Record Session; begin S.SetRange("My Session", true); S.FindFirst(); if S."Database Name" <> 'CRONUS' then Error('%1', S."Database Name"); end;
  [Test] procedure ActiveSessionRow() var A: Record "Active Session"; begin A.Get(ServiceInstanceId(), SessionId()); if A."Database Name" <> 'CRONUS' then Error('%1', A."Database Name"); end; }"#,
    );
    passes(&o, "SessionRow");
    passes(&o, "ActiveSessionRow");
}

/// A table the app declares with `ObsoleteState = Moved` is not in the runtime app: AllObj has no row for it and
/// `RecordRef.Open` fails with AL:MetadataNotFound (metadata/platform-tables/AwTests.al:413-442). Issued by the test
/// method itself, the text names the test runner (corpus:"LT AW Moved Tests"/MovedTable_OwnApp_ReadAndWrite, corpus bump 34;
/// `the_missing_object_text_carries_the_emit_version_of_the_build`); issued from a helper it is not pinned and a read of
/// it is refused. A record operation on the table is not pinned and is refused.
#[test]
fn a_moved_table_has_no_all_obj_row_and_does_not_open() {
    let o = outcomes(
        r#"table 50001 "Moved" { ObsoleteState = Moved; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; MovedTo = '11111111-2222-3333-4444-555555555555'; fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure NoAllObjRow() var A: Record AllObj; begin A.SetRange("Object Type", A."Object Type"::Table); A.SetRange("Object ID", 50001); if A.Count() <> 0 then Error('rows %1', A.Count()); end;
  [Test] procedure OpenFails() var RR: RecordRef; begin asserterror RR.Open(50001); if GetLastErrorCode() <> 'AL:MetadataNotFound' then Error('code %1', GetLastErrorCode()); end;
  [Test] procedure OpenTextViaHelper() var H: Codeunit "H"; begin asserterror H.Open(50001); if GetLastErrorText() = '' then; end;
  [Test] procedure RecordUse() var M: Record "Moved"; begin if M.IsEmpty() then; end; }
codeunit 50002 "H" { procedure Open(No: Integer) var RR: RecordRef; begin RR.Open(No); end; }"#,
    );
    passes(&o, "NoAllObjRow");
    passes(&o, "OpenFails");
    assert!(not_run(&o, "OpenTextViaHelper").contains("not pinned"));
    assert!(not_run(&o, "RecordUse").contains("ObsoleteState = Moved"));
}

/// The number in the missing-object text is the emit version of the run's build (al-vm `emit_version`;
/// corpus:"LT P160 Emit Version"/MissingTablePageReport_SameNumber), here on the moved-table shape of
/// `a_moved_table_has_no_all_obj_row_and_does_not_open`. Without the number the error is still raised on every build: a test
/// that reads its code passes, one that reads its text is refused.
#[test]
fn the_missing_object_text_carries_the_emit_version_of_the_build() {
    let src = |n: &str| {
        format!(
            r#"table 50001 "Moved" {{ ObsoleteState = Moved; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; MovedTo = '11111111-2222-3333-4444-555555555555'; fields {{ field(1; Id; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
codeunit 50000 "T" {{ Subtype = Test;
  [Test] procedure OpenCode() var RR: RecordRef; begin asserterror RR.Open(50001); if GetLastErrorCode() <> 'AL:MetadataNotFound' then Error('%1', GetLastErrorCode()); end;
  [Test] procedure OpenText() var RR: RecordRef; begin asserterror RR.Open(50001); if GetLastErrorText() <> 'You tried to invoke the Table object with the ID 50001 from the object Test Runner - Mgt. An object with that ID does not exist in the current application compiled with emit version {n}.' then Error('%1', GetLastErrorText()); end;
  [Test] procedure OpenTextWithStack() var RR: RecordRef; begin asserterror RR.Open(50001); if GetLastErrorText(true) = '' then; end;
  [Test] procedure OpenUncaught() var RR: RecordRef; begin RR.Open(50001); end; }}"#
        )
    };
    let run = |bc: &str, n: Option<u32>| {
        let (mut engine, l) = engine_over("main", &src(&n.unwrap_or(0).to_string()), None, Default::default(), bc);
        if let Some(n) = n {
            std::sync::Arc::get_mut(&mut engine)
                .expect("a fresh engine")
                .emit_version = al_vm::emit_version::EmitVersion::known(n);
        }
        run_all(&engine, &l)
    };
    for (bc, n) in [("27.5.0.0", 27024), ("28.4.0.0", 28015), ("29.1.0.0", 29022)] {
        let o = run(bc, Some(n));
        passes(&o, "OpenCode");
        passes(&o, "OpenText");
    }
    for bc in ["28.4.0.0", "29.1.0.0"] {
        let o = run(bc, None);
        passes(&o, "OpenCode");
        for reads_text in ["OpenText", "OpenUncaught"] {
            assert!(
                not_run(&o, reads_text).contains("emit version of the run's BC build, which is not known"),
                "{o:?}"
            );
        }
        // Refused with or without the number: the flag's form of the text is not pinned for this error.
        not_run(&o, "OpenTextWithStack");
    }
}

/// BC 29 adds four FlowFields to every table, listed in the Field table after SystemModifiedBy: 2000000005
/// SystemCreatedByUserName and 2000000007 SystemModifiedByUserName (Text 50), 2000000006 SystemCreatedByFullName and
/// 2000000008 SystemModifiedByFullName (Text 80) (corpus:"W6 System Field Stamps"/UserNameSystemFields_NormalAndTemporaryRecord; corpus:"W6 Field Key Rows":
/// 167-168, corpus:"W6 Field Key Rows"/Field_And_Key_Rows_OfATableNothingReaches). Their other columns: Enabled, Type Name Text50/Text80, Field Caption 'Created By (User Name)' and so on,
/// DataClassification SystemMetadata, all others blank or zero (Access and IsAllowedInCustomizations count as pinned once the
/// corpus bump regenerates `pinned_columns.rs`) (corpus master
/// corpus:"LT Y35 UN Field Rows" C305_UserNameFieldRows_OwnTable). Their package ids differ
/// from field 1's for a table of the app under test, and what they are is not pinned: refused. A FieldRef to one reads its
/// value only after CalcField (the value before it is not pinned and is refused; refs.rs `user_name_fieldref_op`).
#[test]
fn bc_29_lists_the_user_name_system_fields_in_the_field_table() {
    let src = r#"table 50001 "R" { fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure TextCount() var F: Record Field; begin F.SetRange(TableNo, 50001); F.SetRange(Type, F.Type::Text); if F.Count() <> 5 then Error('count %1', F.Count()); end;
  [Test] procedure Names() var F: Record Field; N: Text; begin F.SetRange(TableNo, 50001); F.SetFilter("No.", '>=%1', 2000000004); if F.FindSet() then repeat N += F.FieldName + ';' until F.Next() = 0; if N <> 'SystemModifiedBy;SystemCreatedByUserName;SystemCreatedByFullName;SystemModifiedByUserName;SystemModifiedByFullName;' then Error('%1', N); end;
  [Test] procedure Columns() var F: Record Field; begin F.Get(50001, 2000000006); if (F.Len <> 80) or (F.Class <> F.Class::FlowField) or (F.Type <> F.Type::Text) then Error('columns'); end;
  [Test] procedure RelationAndState() var F: Record Field; begin F.SetRange(TableNo, 50001); F.SetFilter("No.", '>=%1', 2000000005); F.SetFilter(RelationTableNo, '<>0'); if not F.IsEmpty() then Error('relation'); F.SetRange(RelationTableNo); F.SetRange(ObsoleteState, F.ObsoleteState::Removed); if not F.IsEmpty() then Error('removed'); end;
  [Test] procedure Caption() var F: Record Field; begin F.Get(50001, 2000000006); if F."Field Caption" <> 'Created By (Full Name)' then Error('%1', F."Field Caption"); end;
  [Test] procedure AllColumns() var F: Record Field; begin F.Get(50001, 2000000007);
      if (F.TableName <> 'R') or not F.Enabled or (F."Type Name" <> 'Text50') or (F.ExternalName <> '') or (F."Field Caption" <> 'Modified By (User Name)') then Error('a');
      if (F.RelationFieldNo <> 0) or (F.SQLDataType <> 0) or (F.OptionString <> '') or (F.ObsoleteReason <> '') then Error('b');
      if (F.DataClassification <> F.DataClassification::SystemMetadata) or F.IsPartOfPrimaryKey or F.OptimizeForTextSearch then Error('c');
      F.SetRange(TableNo, 50001); F.SetRange(DataClassification, F.DataClassification::EndUserIdentifiableInformation); if not F.IsEmpty() then Error('euii'); end;
  [Test] procedure Package() var F: Record Field; begin F.Get(50001, 2000000005); if IsNullGuid(F."App Package ID") then; end;
  [Test] procedure FieldRef() var R: Record R; RR: RecordRef; begin RR.GetTable(R); if Format(RR.Field(2000000005).Value()) = '' then; end; }"#;
    let o = outcomes_bc("main", src, al_sema::check::Roots::default(), "29.0.0.0");
    passes(&o, "TextCount");
    passes(&o, "Names");
    passes(&o, "Columns");
    passes(&o, "RelationAndState");
    passes(&o, "Caption");
    passes(&o, "AllColumns");
    assert!(not_run(&o, "Package").contains("not known"), "{o:?}");
    assert!(not_run(&o, "FieldRef").contains("before CalcField"));
    // BC 27 has none of them (corpus:"W6 Field Key Rows"/Field_Type_ComparedWithMembers).
    let o = outcomes(&src.replace("<> 5", "<> 1"));
    passes(&o, "TextCount");
}

/// The Field rows of SystemId and the audit fields carry the platform's own DataClassification whatever the table declares
/// (CustomerContent, ToBeClassified or nothing): EndUserPseudonymousIdentifiers (4) for SystemId (2000000000), SystemCreatedBy
/// (2000000002) and SystemModifiedBy (2000000004); SystemMetadata (6) for SystemCreatedAt (2000000001) and SystemModifiedAt
/// (2000000003), by `Get` and in a `SetRange(TableNo)` walk, on BC 27.5, 28.5 and 29.0 alike (corpus
/// corpus:"LT R6890 System Field Class"/R6890_SystemFieldRows_CustomerContentTable, corpus:"LT R6890 System Field Class"/R6890_SystemFieldRows_NoClassificationTable, corpus:"LT R6890 System Field Class"/R6890_SystemFieldRows_ToBeClassifiedTable, al-runner issue 6890).
#[test]
fn system_field_rows_carry_the_platforms_data_classification() {
    let src = r#"table 50001 "RCC" { DataClassification = CustomerContent; fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
table 50002 "RNone" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
table 50003 "RTbc" { DataClassification = ToBeClassified; fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
codeunit 50000 "T" { Subtype = Test;
  procedure Check(TableNo: Integer) var F: Record Field; N: Text; begin
      F.Get(TableNo, 2000000000); if F.DataClassification <> F.DataClassification::EndUserPseudonymousIdentifiers then Error('systemid %1', F.DataClassification);
      F.Get(TableNo, 2000000001); if F.DataClassification <> F.DataClassification::SystemMetadata then Error('createdat %1', F.DataClassification);
      F.Get(TableNo, 2000000002); if F.DataClassification <> F.DataClassification::EndUserPseudonymousIdentifiers then Error('createdby %1', F.DataClassification);
      F.Get(TableNo, 2000000003); if F.DataClassification <> F.DataClassification::SystemMetadata then Error('modifiedat %1', F.DataClassification);
      F.Get(TableNo, 2000000004); if F.DataClassification <> F.DataClassification::EndUserPseudonymousIdentifiers then Error('modifiedby %1', F.DataClassification);
      Clear(F); F.SetRange(TableNo, TableNo); F.SetRange("No.", 2000000000, 2000000004); F.SetRange(DataClassification, F.DataClassification::SystemMetadata);
      if F.FindSet() then repeat N += Format(F."No.") + ',' until F.Next() = 0;
      if N <> '2000000001,2000000003,' then Error('metadata walk %1', N);
      F.SetRange(DataClassification, F.DataClassification::EndUserPseudonymousIdentifiers); N := '';
      if F.FindSet() then repeat N += Format(F."No.") + ',' until F.Next() = 0;
      if N <> '2000000000,2000000002,2000000004,' then Error('pseudonymous walk %1', N);
  end;
  [Test] procedure CustomerContentTable() begin Check(50001); end;
  [Test] procedure NoClassificationTable() begin Check(50002); end;
  [Test] procedure ToBeClassifiedTable() begin Check(50003); end; }"#;
    for ver in ["27.5.0.0", "29.0.0.0"] {
        let o = outcomes_bc("main", src, al_sema::check::Roots::default(), ver);
        passes(&o, "CustomerContentTable");
        passes(&o, "NoClassificationTable");
        passes(&o, "ToBeClassifiedTable");
    }
}

/// The SystemId of a Field row is not the null Guid: the Field table's number, the table's number and the field's number as
/// little-endian bytes, then four zero bytes (corpus:"LT WC Field Row Copy"/WC_FieldRow_Copy_Ordinary, corpus:"LT WC Field Row Copy"/WC_FieldRow_Copy_UserNameSystemFields on BC 29, al-runner issue 6313).
/// A copy of the row of a user-name system field into a temporary Field record inserts with it (corpus:"LT WC Field Row Copy"/WC_FieldRow_Copy_UserNameSystemFields) and so does every
/// row of a table (corpus:"LT WC Field Row Copy"/WC_FieldRow_Copy_AllFieldsOfTable).
#[test]
fn a_field_row_has_its_system_id_and_its_temporary_copy_inserts() {
    let src = r#"table 90646 "R" { fields { field(1; "No."; Code[20]) { } field(2; Description; Text[50]) { } } keys { key(PK; "No.") { } } }
codeunit 50000 "T" { Subtype = Test;
  procedure Copy(No: Integer): Text var F: Record Field; TempF: Record Field temporary; begin F.Get(90646, No); TempF := F; TempF.Insert(); TempF.Get(90646, No); exit(Format(TempF.SystemId)); end;
  [Test] procedure Ordinary() begin if Copy(2) <> '{77359429-6216-0001-0200-000000000000}' then Error('%1', Copy(2)); end;
  [Test] procedure UserName() begin if Copy(2000000005) <> '{77359429-6216-0001-0594-357700000000}' then Error('%1', Copy(2000000005)); if Copy(2000000008) <> '{77359429-6216-0001-0894-357700000000}' then Error('%1', Copy(2000000008)); end;
  [Test] procedure AllFields() var F: Record Field; TempF: Record Field temporary; begin F.SetRange(TableNo, 90646); F.FindSet(); repeat TempF := F; TempF.Insert(); until F.Next() = 0; if (F.Count() <> 11) or (TempF.Count() <> 11) then Error('%1 %2', F.Count(), TempF.Count()); end; }"#;
    let o = outcomes_bc("main", src, al_sema::check::Roots::default(), "29.0.0.0");
    passes(&o, "Ordinary");
    passes(&o, "UserName");
    passes(&o, "AllFields");
}

/// The Field SystemId rule is measured on BC 28 and 29 for tables below and above 65536, fields 2000000000-2 and, on 29,
/// fields 2000000005-8 (corpus:"LT Y2 Field Row SystemId", corpus:"LT WC Field Row Copy"/WC_FieldRow_Copy_Ordinary, corpus:"LT WC Field Row Copy"/WC_FieldRow_Copy_UserNameSystemFields), and for
/// fields 2000000003-4 (corpus:"LT Y70 Probes"/FieldRow_PendingMove, corpus:"LT Y70 Probes"/FieldCount, corpus:"LT Y70 Probes"/FieldRow_SystemFieldSystemId, corpus:"LT Y70 Probes"/ObserveFieldRow, corpus:"LT Y70 Probes"/ReadUncommitted_NoWriteTransaction): every read is a clean pass. On BC 27 every Field row's SystemId is the null Guid (corpus:"LT Y2 Field Row SystemId", the `#else` branches).
#[test]
fn every_field_row_system_id_read_is_a_clean_pass() {
    let src = r#"table 90646 "R" { fields { field(1; "No."; Code[20]) { } field(2; Description; Text[50]) { } } keys { key(PK; "No.") { } } }
table 50001 "S" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Measured() var F: Record Field; begin F.Get(90646, 2); if Format(F.SystemId) <> '{77359429-6216-0001-0200-000000000000}' then Error('%1', F.SystemId); end;
  [Test] procedure BelowTableNo65536() var F: Record Field; begin F.Get(50001, 1); if Format(F.SystemId) <> '{77359429-C351-0000-0100-000000000000}' then Error('%1', F.SystemId); end;
  [Test] procedure SystemIdRow() var F: Record Field; begin F.Get(90646, 2000000000); if IsNullGuid(F.SystemId) then Error('null'); end;
  [Test] procedure ModifiedAtRow() var F: Record Field; begin F.Get(90646, 2000000003); if IsNullGuid(F.SystemId) then Error('null'); end; }"#;
    let src27 = r#"table 90646 "R" { fields { field(1; "No."; Code[20]) { } field(2; Description; Text[50]) { } } keys { key(PK; "No.") { } } }
table 50001 "S" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Above() var F: Record Field; begin F.Get(90646, 2); if not IsNullGuid(F.SystemId) then Error('%1', F.SystemId); end;
  [Test] procedure Below() var F: Record Field; begin F.Get(50001, 1); if not IsNullGuid(F.SystemId) then Error('%1', F.SystemId); end;
  [Test] procedure SystemIdRow() var F: Record Field; begin F.Get(90646, 2000000000); if not IsNullGuid(F.SystemId) then Error('%1', F.SystemId); end;
  [Test] procedure GetByNullSystemId() var F: Record Field; G: Guid; begin if not F.GetBySystemId(G) then Error('not found'); if (F.TableNo <> 50001) or (F."No." <> 1) then Error('%1 %2', F.TableNo, F."No."); end; }"#;
    let flagged = |src: &str, bc: &str| {
        let (engine, l) = engine_over("main", src, None, al_sema::check::Roots::default(), bc);
        let oi = l.program.objects.iter().position(|o| o.name == "T").expect("T");
        let mut hits = Vec::new();
        let out = al_testrun::runtime::run_codeunit_full(
            &engine,
            &l,
            oi,
            None,
            al_testrun::isolation::TestIsolation::Disabled,
            None,
            &mut Vec::new(),
            &mut Vec::new(),
            &mut hits,
            None,
            al_testrun::host::RunClock::begin(),
        );
        out.iter()
            .map(|(n, o)| {
                (
                    n.clone(),
                    *o == Outcome::Pass,
                    hits.iter().any(|(h, m)| h == n && !m.is_empty()),
                )
            })
            .collect::<Vec<_>>()
    };
    for bc in ["29.0.0.0", "28.5.0.0"] {
        assert_eq!(
            flagged(src, bc),
            vec![
                ("Measured".to_string(), true, false),
                ("BelowTableNo65536".to_string(), true, false),
                ("SystemIdRow".to_string(), true, false),
                ("ModifiedAtRow".to_string(), true, false),
            ],
            "{bc}"
        );
    }
    assert_eq!(
        flagged(src27, "27.5.0.0"),
        vec![
            ("Above".to_string(), true, false),
            ("Below".to_string(), true, false),
            ("SystemIdRow".to_string(), true, false),
            ("GetByNullSystemId".to_string(), true, false),
        ]
    );
}

/// A Tests Run row's `Test ID` is the same in two recordings of one test and is not 1
/// (corpus:"W6 Code Coverage Ids"/MethodId_SameProcedure_TwoRecordings); four tests recorded together share one Test ID (corpus:"W6 Code Coverage Ids"/MethodId_SameBody_DifferentNames_TestsRunRows), which
/// the runtime's Tests Run table, keyed by Test ID alone, cannot hold: a read of the per-test tables is refused then.
#[test]
fn a_tests_run_row_keeps_its_test_id_across_recordings_and_several_recorded_tests_are_refused() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  procedure Initialize() var C: Record "Code Coverage"; R: Record "Code Coverage Tests Run"; L: Record "Code Coverage Test Lookup"; begin CodeCoverageLog(false, false); C.DeleteAll(); R.DeleteAll(); L.DeleteAll(); end;
  [Test] procedure Helper() begin if StrLen('x') = 0 then Error('x'); end;
  [Test] procedure Helper2() begin if StrLen('x') = 0 then Error('x'); end;
  [Test] procedure TwoRecordings()
  var R: Record "Code Coverage Tests Run"; First: Integer;
  begin Initialize(); CodeCoverageLog(true, false); Helper(); CodeCoverageLog(false, false);
    R.FindFirst(); First := R."Test ID";
    Initialize(); CodeCoverageLog(true, false); Helper(); CodeCoverageLog(false, false);
    R.FindFirst(); if R."Test ID" <> First then Error('changed'); if R."Test ID" = 1 then Error('one');
  end;
  [Test] procedure TwoTests()
  var R: Record "Code Coverage Tests Run";
  begin Initialize(); CodeCoverageLog(true, false); Helper(); Helper2(); CodeCoverageLog(false, false);
    if R.Count() <> 2 then Error('rows');
  end;
  [Test] procedure TwoTestsCodeCoverageRows()
  var C: Record "Code Coverage";
  begin Initialize(); CodeCoverageLog(true, false); Helper(); Helper2(); CodeCoverageLog(false, false);
    C.SetRange("Object ID", 50000); if C.IsEmpty() then Error('rows');
  end; }"#,
    );
    passes(&o, "TwoRecordings");
    assert!(not_run(&o, "TwoTests").contains("Test ID"));
    passes(&o, "TwoTestsCodeCoverageRows");
}

/// The corpus pins only shapes of the Test ID: equal between recordings and rows, and not 1 (corpus:"W6 Code Coverage Ids":
/// 111-112, corpus:"W6 Code Coverage Ids"/MethodId_SameProcedure_TwoRecordings; corpus:"Test Code Coverage Per Test"/TestLookup_TestStartedWhileRecording_HasTheMethodItRan filters the lookup rows by it). Any other read of its value
/// (formatted, compared with another number, a filter or a key of a literal, a FieldRef) would show the runtime's own
/// number: refused.
#[test]
fn a_read_of_the_exact_test_id_value_is_refused_and_the_pinned_shapes_run() {
    let rec = "Initialize(); CodeCoverageLog(true, false); Helper(); CodeCoverageLog(false, false); R.FindFirst();";
    let src = r#"codeunit 50000 "T" { Subtype = Test;
  procedure Initialize() var C: Record "Code Coverage"; R: Record "Code Coverage Tests Run"; L: Record "Code Coverage Test Lookup"; begin CodeCoverageLog(false, false); C.DeleteAll(); R.DeleteAll(); L.DeleteAll(); end;
  procedure Inner() begin if StrLen('x') = 0 then Error('x'); end;
  [Test] procedure Helper() begin Inner(); end;
  [Test] procedure Formatted() var R: Record "Code Coverage Tests Run"; begin REC if Format(R."Test ID") = '' then; end;
  [Test] procedure ComparedWithTwo() var R: Record "Code Coverage Tests Run"; begin REC if R."Test ID" = 2 then; end;
  [Test] procedure Ordered() var R: Record "Code Coverage Tests Run"; begin REC if R."Test ID" > 1 then; end;
  [Test] procedure HolderFormatted() var R: Record "Code Coverage Tests Run"; X: Integer; begin REC X := R."Test ID"; if Format(X) = '' then; end;
  [Test] procedure LookupFormatted() var R: Record "Code Coverage Tests Run"; L: Record "Code Coverage Test Lookup"; begin REC L.FindFirst(); if Format(L."Test ID") = '' then; end;
  [Test] procedure FilterLiteral() var R: Record "Code Coverage Tests Run"; begin REC R.SetRange("Test ID", 2); if R.IsEmpty() then; end;
  [Test] procedure FilterText() var R: Record "Code Coverage Tests Run"; begin REC R.SetFilter("Test ID", '>1'); if R.IsEmpty() then; end;
  [Test] procedure GetLiteral() var R: Record "Code Coverage Tests Run"; begin REC if R.Get(2) then; end;
  [Test] procedure FieldRefValue() var R: Record "Code Coverage Tests Run"; RR: RecordRef; begin REC RR.GetTable(R); if Format(RR.Field(1).Value()) = '' then; end;
  [Test] procedure PinnedShapes()
  var R: Record "Code Coverage Tests Run"; L: Record "Code Coverage Test Lookup"; First: Integer;
  begin REC First := R."Test ID";
    REC if R."Test ID" - First <> 0 then Error('changed'); if R."Test ID" <> First then Error('differs');
    if (R."Test ID" = 1) or (First = 1) then Error('one');
    L.SetRange("Test ID", R."Test ID"); if L.Count() <> 1 then Error('lookup %1', L.Count());
  end; }"#
        .replace("REC", rec);
    let o = outcomes(&src);
    for t in [
        "Formatted",
        "ComparedWithTwo",
        "Ordered",
        "HolderFormatted",
        "LookupFormatted",
        "FilterLiteral",
        "FilterText",
        "GetLiteral",
        "FieldRefValue",
    ] {
        let why = not_run(&o, t);
        assert!(why.contains("Test ID") && why.contains("not pinned"), "{t}: {why}");
    }
    passes(&o, "PinnedShapes");
}

/// BC's test environment has the Test Runner app's codeunits 130450-130455 (corpus:"LT BA TP Env":
/// 26-28). A run that finds no package of that app (this one has no dependency apps) refuses an AllObj read that may land
/// on one of them; ids BC's test environment lacks (130301 there) still answer.
#[test]
fn all_obj_refuses_the_test_runner_codeunits_it_does_not_load() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure RunnerCodeunit() var A: Record AllObj; begin if A.Get(A."Object Type"::Codeunit, 130451) then; end;
  [Test] procedure OtherCodeunit() var A: Record AllObj; begin if A.Get(A."Object Type"::Codeunit, 130301) then Error('row'); end; }"#,
    );
    assert!(not_run(&o, "RunnerCodeunit").contains("Test Runner"));
    passes(&o, "OtherCodeunit");
}

/// A tableextension's Caption is the table's Object Caption in AllObjWithCaption and its Table Metadata Caption; the row of the
/// tableextension itself names it by its name (corpus:"TableExt Field Modify"/TableExt_CaptionProperty_TableCaptionAndMetadata).
#[test]
fn a_table_extension_caption_is_the_object_caption_of_the_table() {
    let o = outcomes(
        r#"table 50005 "Probe Base" { fields { field(1; K; Integer) { } } }
tableextension 50006 "Probe Base Ext" extends "Probe Base" { Caption = 'Probe Ext Caption'; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Captions() var A: Record AllObjWithCaption; M: Record "Table Metadata"; begin
    A.Get(A."Object Type"::Table, 50005); if A."Object Caption" <> 'Probe Ext Caption' then Error('table %1', A."Object Caption");
    A.Get(A."Object Type"::TableExtension, 50006); if A."Object Caption" <> 'Probe Base Ext' then Error('ext %1', A."Object Caption");
    M.Get(50005); if M.Caption <> 'Probe Ext Caption' then Error('metadata %1', M.Caption); end; }"#,
    );
    passes(&o, "Captions");
}

/// Table Metadata.Caption (a Text[80] field) holds a 120-character caption whole (corpus:"LT CY Long Caption Probe":
/// 47-58); a longer caption is not pinned and its read is refused.
#[test]
fn table_metadata_holds_a_caption_of_120_characters_whole() {
    let long = "c".repeat(120);
    let longer = "d".repeat(121);
    let o = outcomes(&format!(
        r#"table 50005 "Probe Long" {{ Caption = '{long}'; fields {{ field(1; K; Integer) {{ }} }} }}
table 50006 "Probe Longer" {{ Caption = '{longer}'; fields {{ field(1; K; Integer) {{ }} }} }}
codeunit 50000 "T" {{ Subtype = Test;
  [Test] procedure Whole() var M: Record "Table Metadata"; begin M.Get(50005); if StrLen(M.Caption) <> 120 then Error('len %1', StrLen(M.Caption)); end;
  [Test] procedure Longer() var M: Record "Table Metadata"; T: Text; begin M.Get(50006); T := M.Caption; end; }}"#
    ));
    passes(&o, "Whole");
    let why = not_run(&o, "Longer");
    assert!(why.contains("120"), "{why}");
}

/// The Field table's FieldName is cut to its 30 characters; FieldName() and FieldRef.Name give the whole name
/// (corpus:"TableExt Field Modify"/TableExt_FieldNameLongerThan30_NameAndValue).
#[test]
fn the_field_table_cuts_a_field_name_to_30_characters() {
    let o = outcomes(
        r#"table 50005 "Probe Base" { fields { field(1; K; Integer) { } } }
tableextension 50006 "Probe Base Ext" extends "Probe Base" { fields { field(50006; "Probe Field Name Longer Than Thirty"; Integer) { } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Cut() var F: Record Field; R: Record "Probe Base"; begin
    F.Get(50005, 50006); if F.FieldName <> 'Probe Field Name Longer Than T' then Error('field table %1', F.FieldName);
    if R.FieldName("Probe Field Name Longer Than Thirty") <> 'Probe Field Name Longer Than Thirty' then Error('fieldname'); end; }"#,
    );
    passes(&o, "Cut");
}

/// The Field table's App Package ID and App Runtime Package ID are the table's AllObj ones after FindFirst and Next; a Get gives
/// them for a Base Application table but leaves them null for a table of the app under test
/// (corpus:"LT PM Values Tests"/BrObservePackageIds, corpus:"LT PM Values Tests"/FieldTable_AppPackageIds_AfterGetFindAndNext).
#[test]
fn field_table_package_ids_follow_allobj_except_get_on_an_own_table() {
    let o = outcomes_app(
        "0f6a8f8e-0d43-4a0e-9bb3-1c3a6e2b5d71",
        r#"table 50005 "Probe Base" { fields { field(1; K; Integer) { } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Ids() var F: Record Field; A: Record AllObj; begin
    A.Get(A."Object Type"::Table, 50005);
    F.Get(50005, 1); if not IsNullGuid(F."App Package ID") or not IsNullGuid(F."App Runtime Package ID") then Error('get not null');
    Clear(F); F.SetRange(TableNo, 50005); F.FindFirst();
    if F."App Package ID" <> A."App Package ID" then Error('findfirst pkg');
    if F."App Runtime Package ID" <> A."App Runtime Package ID" then Error('findfirst runtime');
    if IsNullGuid(F."App Package ID") then Error('findfirst null');
    F.Get(50005, 1); if F.Next(1) <> 0 then F.Next(-1);
    if F."App Package ID" <> A."App Package ID" then Error('next pkg'); end; }"#,
        al_sema::check::Roots::default(),
    );
    passes(&o, "Ids");
}

/// ADR-046 decision 4a: in the default mode (one company), a read of the Company table that could list a company the
/// runtime does not know is refused; a read filtered to one known name is answered. The corpus database holds a second
/// company (corpus:"LT BF Install Tests"/Companies_OfTheDatabase_NamesInKeyOrder), which this runtime does not have.
#[test]
fn company_table_reads_that_could_list_another_company_are_refused() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure FindSetAll() var C: Record Company; begin if C.FindSet() then; end;
  [Test] procedure CountAll() var C: Record Company; begin if C.Count() = 0 then; end;
  [Test] procedure FilteredToSession() var C: Record Company; begin C.SetRange(Name, CompanyName()); if not C.FindFirst() then Error('none'); if C.Count() <> 1 then Error('count'); end;
  [Test] procedure GetSession() var C: Record Company; begin if not C.Get(CompanyName()) then Error('no row'); end; }"#,
    );
    // Count stays answered: refusing it loses the baseline case corpus:"PA Misc Contracts"/Company_Names.
    passes(&o, "CountAll");
    assert!(
        not_run(&o, "FindSetAll").contains("ADR-046"),
        "FindSetAll: {}",
        not_run(&o, "FindSetAll")
    );
    passes(&o, "FilteredToSession");
    passes(&o, "GetSession");
}

// corpus:"PW Code Coverage Rows Probe"/NestedTest_TestsRunAndLookupRows: BC's Test Lookup "Method ID" is a compiler-assigned id (31658110 for
// `RecordedInner`) whose rule is not known, so a read that shows it is refused; comparing it with another id is kept
// (corpus:"Test Code Coverage Per Test"/TestLookup_TestStartedWhileRecording_HasTheMethodItRan, corpus:"W6 Code Coverage Ids"/MethodId_TestsRunVersusTestLookup).
#[test]
fn a_test_lookup_method_id_is_refused_where_its_number_would_show() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure ShowsIt() var L: Record "Code Coverage Test Lookup"; T: Text; begin if L.FindFirst() then T := StrSubstNo('%1', L."Method ID"); end;
  [Test] procedure ComparesIt() var L: Record "Code Coverage Test Lookup"; R: Record "Code Coverage Tests Run"; B: Boolean; begin if L.FindFirst() then B := L."Method ID" = R."Method ID"; end; }"#,
    );
    let why = not_run(&o, "ShowsIt");
    assert!(why.contains("Method ID is not pinned"), "{why}");
    assert!(
        !matches!(
            o.iter().find(|(n, _)| n == "ComparesIt").map(|(_, o)| o),
            Some(Outcome::NotRun(_))
        ),
        "{o:?}"
    );
}

// corpus:"PW Code Coverage Rows Probe"/NestedTest_TestsRunAndLookupRows and test-framework/code-coverage/PxCodeCoverageIds.al:186: BC's Tests Run "Method ID" is a number per test
// whose rule is not known; the runtime's constant would show. A comparison, also through an Integer local that is only compared,
// is kept (corpus:"W6 Code Coverage Ids"/MethodId_SameBody_DifferentNames_TestsRunRows, corpus:"W6 Code Coverage Ids"/MethodId_TestsRunVersusTestLookup, corpus:"W6 Code Coverage Ids"/MethodId_SameProcedure_TwoRecordings).
#[test]
fn a_tests_run_method_id_is_refused_where_its_number_would_show() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure ShowsIt() var R: Record "Code Coverage Tests Run"; T: Text; begin if R.FindFirst() then T := StrSubstNo('%1', R."Method ID"); end;
  [Test] procedure HoldsAndShowsIt() var R: Record "Code Coverage Tests Run"; Id: Integer; T: Text; begin if R.FindFirst() then Id := R."Method ID"; T := Format(Id); end;
  [Test] procedure HoldsAndComparesIt() var R: Record "Code Coverage Tests Run"; Id: Integer; B: Boolean; begin if R.FindFirst() then Id := R."Method ID"; B := Id < 1000; B := R."Method ID" = Id; end; }"#,
    );
    for t in ["ShowsIt", "HoldsAndShowsIt"] {
        let why = not_run(&o, t);
        assert!(why.contains("Method ID is not pinned"), "{why}");
    }
    assert!(
        !matches!(
            o.iter().find(|(n, _)| n == "HoldsAndComparesIt").map(|(_, o)| o),
            Some(Outcome::NotRun(_))
        ),
        "{o:?}"
    );
}

// "Agent Task".TaskExists (System Application, through "Agent Task Impl.".TaskExists): IsEmpty on the virtual table Agent Task
// after two SetRange calls and ReadIsolation fails with the agent service's error, code DB:Ok (metadata/session-system/
// corpus:"LT RH Agent Session"/RH_AgentTask_TaskExistsUnknownAgent RH_AgentTask_TaskExistsUnknownAgent), from a partner app too. An operation no probe covers
// (Modify) stays refused.
#[test]
fn agent_task_is_empty_from_microsoft_code_reports_agents_unavailable() {
    let src = r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure TaskExists() var Exists: Boolean; begin
      ClearLastError();
      if TryTaskExists(Exists) then Error('no error');
      if Exists then Error('exists');
      if GetLastErrorText() <> 'Agents are temporarily unavailable. Please try again later. You can check the Business Central Admin Center and Microsoft 365 Service Health dashboard for updates.' then Error(GetLastErrorText());
      if GetLastErrorCode() <> 'DB:Ok' then Error(GetLastErrorCode());
  end;
  [TryFunction] local procedure TryTaskExists(var Exists: Boolean) var AgentTask: Record "Agent Task"; begin
      AgentTask.SetRange("Agent User Security ID", CreateGuid());
      AgentTask.ReadIsolation(IsolationLevel::ReadCommitted);
      AgentTask.SetRange("External ID", 'missing');
      Exists := not AgentTask.IsEmpty();
  end;
  [Test] procedure TaskModify() var AgentTask: Record "Agent Task"; begin AgentTask.Modify(); end; }"#;
    let o = outcomes_app("ms-sysapp", src, al_sema::check::Roots::default());
    assert_eq!(
        o.iter().find(|(n, _)| n == "TaskExists").map(|(_, o)| o),
        Some(&Outcome::Pass),
        "{o:?}"
    );
    assert!(not_run(&o, "TaskModify").contains("has no provider"));
    // The same from this app (corpus:"LT Y35 Agent Api" C302_AgentTaskDirect_Reads).
    passes(&outcomes(src), "TaskExists");
}

// Application Object Metadata of a query and Microsoft's QueryMetadataReader over its Metadata Blob (ODataUtility.
// GetTenantWebServiceMetadata): one entry per column in query order, FieldNo the source field (0 for Method = Count),
// TableNo the data item's table, FieldName the column name (corpus tests/al-language-onprem-dotnet/dotnet/dotnet/
// corpus:"LT RE Query Metadata Shapes"/RE_QueryMetadataReader_FlowFieldNestedCount, dotnet/dotnet/QxDotNetDemoShapes.al:150-182). The Blob's bytes are not pinned: a read
// of them is refused, as is the Metadata of another object type.
const QUERY_METADATA_SRC: &str = r#"
dotnet { assembly("Microsoft.Dynamics.Nav.Client.BusinessChart") {
    type("Microsoft.Dynamics.Nav.Client.BusinessChart.QueryMetadataReader"; QueryMetadataReader) { }
    type("Microsoft.Dynamics.Nav.Client.BusinessChart.QueryFields"; QueryFields) { }
} }
table 50001 "QM Header" { fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { }
    field(3; "Line Total"; Decimal) { FieldClass = FlowField; CalcFormula = sum("QM Line".Amount where("Header Id" = field(Id))); }
    field(4; "Line Count"; Integer) { FieldClass = FlowField; CalcFormula = count("QM Line" where("Header Id" = field(Id))); } }
    keys { key(PK; Id) { } } }
table 50002 "QM Line" { fields { field(1; "Header Id"; Integer) { } field(2; "Line No."; Integer) { } field(3; Amount; Decimal) { }
    field(4; Description; Text[50]) { } } keys { key(PK; "Header Id", "Line No.") { } } }
query 50003 "QM Query" { elements { dataitem(Head; "QM Header") {
    column(HeadId; Id) { } column(HeadName; Name) { } column(LineTotal; "Line Total") { } column(LineCountFlow; "Line Count") { }
    dataitem(Line; "QM Line") { DataItemLink = "Header Id" = Head.Id;
        column(LineDescription; Description) { } column(LineAmount; Amount) { } column(Lines) { Method = Count; } } } } }
codeunit 50000 "T" { Subtype = Test;
  local procedure Open(ObjType: Option; Id: Integer; var M: Record "Application Object Metadata"; var I: InStream)
  var AllObj: Record AllObj;
  begin
    AllObj.Get(ObjType, Id);
    M.Get(AllObj."App Runtime Package ID", ObjType, Id);
    if not M.Metadata.HasValue() then Error('no metadata');
    M.CalcFields(Metadata);
    M.Metadata.CreateInStream(I, TextEncoding::Windows);
  end;
  [Test] procedure ReadsTheColumns()
  var M: Record "Application Object Metadata"; I: InStream; R: DotNet QueryMetadataReader; F: DotNet QueryFields; Result: Text; n: Integer;
  begin
    Open(9, 50003, M, I);
    R := R.FromStream(I);
    if IsNull(R) then Error('null');
    for n := 0 to R.Fields().Count() - 1 do begin
      F := R.Fields().Item(n);
      Result += '[' + Format(F.FieldNo()) + '|' + Format(F.TableNo()) + '|' + F.FieldName() + ']';
    end;
    if Result <> '[1|50001|HeadId][2|50001|HeadName][3|50001|LineTotal][4|50001|LineCountFlow][4|50002|LineDescription][3|50002|LineAmount][0|50002|Lines]' then
      Error(Result);
  end;
  [Test] procedure ReadsTheBytes()
  var M: Record "Application Object Metadata"; I: InStream; T: Text;
  begin
    Open(9, 50003, M, I);
    I.ReadText(T);
  end;
  [Test] procedure OfATable()
  var M: Record "Application Object Metadata"; I: InStream;
  begin
    Open(1, 50001, M, I);
  end;
}
"#;

#[test]
fn application_object_metadata_of_a_query_feeds_the_query_metadata_reader_and_its_bytes_are_refused() {
    let o = outcomes(QUERY_METADATA_SRC);
    assert!(
        o.iter().any(|(n, o)| n == "ReadsTheColumns" && *o == Outcome::Pass),
        "{o:?}"
    );
    let why = not_run(&o, "ReadsTheBytes");
    assert!(why.contains("Application Object Metadata"), "{why}");
    let why = not_run(&o, "OfATable");
    assert!(why.contains("Application Object Metadata"), "{why}");
}

// A dependency app's query that the test names only by its id, read through Application Object Metadata and the
// QueryMetadataReader (corpus:"LT RE Query Metadata Shapes"/RJ_QueryMetadataReader_AggregateMethods, Base
// Application's query 51 read by ODataUtility.GetTenantWebServiceMetadata). The demand-driven compile must hold the
// query as the complete compile does (ADR-013 decision 6): the Application Object Metadata row of every query exists in
// both, so its Metadata must read alike.
#[test]
fn a_dependency_query_named_only_by_id_reads_its_metadata_alike_in_the_demand_driven_and_the_complete_compile() {
    let dep = r#"
table 50001 "QM Header" { fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { } } }
query 50003 "QM Query" { elements { dataitem(Head; "QM Header") { column(HeadId; Id) { } column(HeadName; Name) { } } } }
"#;
    let main = r#"
dotnet { assembly("Microsoft.Dynamics.Nav.Client.BusinessChart") {
    type("Microsoft.Dynamics.Nav.Client.BusinessChart.QueryMetadataReader"; QueryMetadataReader) { }
    type("Microsoft.Dynamics.Nav.Client.BusinessChart.QueryFields"; QueryFields) { }
} }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure ReadsTheColumns()
  var AllObj: Record AllObj; M: Record "Application Object Metadata"; I: InStream; R: DotNet QueryMetadataReader; F: DotNet QueryFields;
      Result: Text; n: Integer; Id: Integer;
  begin
    Id := 50000 + 3;
    AllObj.Get(AllObj."Object Type"::Query, Id);
    M.Get(AllObj."App Runtime Package ID", M."Object Type"::Query, Id);
    M.CalcFields(Metadata);
    M.Metadata.CreateInStream(I, TextEncoding::Windows);
    R := R.FromStream(I);
    for n := 0 to R.Fields().Count() - 1 do begin
      F := R.Fields().Item(n);
      Result += '[' + Format(F.FieldNo()) + '|' + Format(F.TableNo()) + '|' + F.FieldName() + ']';
    end;
    if Result <> '[1|50001|HeadId][2|50001|HeadName]' then
      Error(Result);
  end;
}
"#;
    let run = |eager: bool| {
        outcomes_over(
            "main",
            main,
            Some(dep),
            al_sema::check::Roots {
                eager,
                ..Default::default()
            },
            "27.5.0.0",
        )
    };
    let (demand, eager) = (run(false), run(true));
    assert_eq!(demand, eager, "the demand-driven compile differs from the complete one");
    passes(&demand, "ReadsTheColumns");
}

/// "Page Metadata".SourceTableView for a view with sorting, order and several conditions, as BC formats it (corpus
/// corpus:"W2 Meta Tests"/SourceTableView_Shapes SourceTableView_Shapes, corpus:"W2 Meta Tests"/RP_LookupPageSortedBySecondaryKey_CardPageId RP_LookupPageSortedBySecondaryKey_CardPageId; al-runner issue
/// 5758). `order(ascending)` adds nothing (corpus:"LT AW Page Meta Tests"/PageMetadata_SourceTableView_SortingOrderTwoConditions); a const of a lower-case Code value is
/// not pinned and stays refused.
#[test]
fn a_source_table_view_with_sorting_order_and_conditions_reads_as_bc_formats_it() {
    let list = |id: u32, view: &str| {
        format!(
            "page {id} \"MW {id}\" {{ PageType = List; SourceTable = \"MW Src\"; SourceTableView = {view}; layout {{ area(Content) {{ repeater(R) {{ field(F1; Rec.F1) {{ }} }} }} }} }}\n"
        )
    };
    let mut src = String::from(
        "table 50001 \"MW Src\" { fields { field(1; F1; Integer) { } field(2; F2; Integer) { } field(3; F3; Text[10]) { } field(4; \"Code\"; Code[10]) { } } keys { key(PK; F1) { } key(K3; F3) { } key(K2; F2, F1) { } } }\n",
    );
    for (id, view) in [
        (50011, "sorting(F1) order(descending) where(F2 = const(1))"),
        (50012, "where(F2 = const(1), F3 = const('x'))"),
        (50013, "sorting(F3)"),
        (50014, "order(descending)"),
        (50015, "where(F2 = filter(1 .. 5))"),
        (50016, "sorting(F3) where(F3 = const('a b'))"),
        (50017, "sorting(F2, F1) order(descending)"),
        (50018, "order(ascending)"),
        (50019, "where(\"Code\" = const('x'))"),
    ] {
        src.push_str(&list(id, view));
    }
    src.push_str(
        r#"codeunit 50000 "T" { Subtype = Test;
  local procedure V(Id: Integer): Text var M: Record "Page Metadata"; begin M.Get(Id); exit(M.SourceTableView); end;
  [Test] procedure Pinned() var S: Text; begin
    S := V(50011) + '|' + V(50012) + '|' + V(50013) + '|' + V(50014) + '|' + V(50015) + '|' + V(50016) + '|' + V(50017);
    if S <> 'SORTING(Field1) ORDER(1) WHERE(Field2=CONST(1))|WHERE(Field2=CONST(1),Field3=CONST(x))|SORTING(Field3) |ORDER(1) |WHERE(Field2=FILTER(1..5))|SORTING(Field3) WHERE(Field3=CONST(a b))|SORTING(Field2,Field1) ORDER(1) ' then
      Error('%1', S); end;
  [Test] procedure Ascending() begin if V(50018) <> '' then Error('%1', V(50018)); end;
  [Test] procedure CodeConst() begin V(50019); end; }"#,
    );
    let o = outcomes(&src);
    passes(&o, "Pinned");
    passes(&o, "Ascending");
    let got = o.iter().find(|(n, _)| n == "CodeConst").map(|(_, o)| o);
    assert!(matches!(got, Some(Outcome::NotRun(_))), "CodeConst: {got:?}");
}

/// "Page Metadata".Editable is the page's declared Editable, Yes when it declares none (corpus:"W2 Meta Tests"/RP_LookupPageSortedBySecondaryKey_CardPageId
/// RP_LookupPageSortedBySecondaryKey_CardPageId: `one_editable` No for a List with Editable = false, `card_editable` Yes).
#[test]
fn a_pages_editable_column_is_its_declared_editable() {
    let o = outcomes(
        r#"table 50001 "Thing" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { Clustered = true; } } }
page 50002 "Card" { PageType = Card; SourceTable = Thing; layout { area(Content) { field(No; Rec."No.") { } } } }
page 50003 "List" { PageType = List; SourceTable = Thing; Editable = false; layout { area(Content) { repeater(R) { field(No; Rec."No.") { } } } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Editable() var M: Record "Page Metadata"; begin
    M.Get(50002); if not M.Editable then Error('card');
    M.Get(50003); if M.Editable then Error('list'); end; }"#,
    );
    passes(&o, "Editable");
}

// al-runner issue 5790: Feature Key rows per minor (corpus:"PF Feature Key Probe"/ExpectedRows). 28.1 to 28.5 have one list,
// 28.0 another (SemanticMetadataSearch All Users); 27.0 differs from 27.3 and 27.5 in the same row; a minor the corpus
// did not measure (27.1, 29.2) inherits the nearest measured minor at or below it (owner 2026-12-01, ADR-015 amendment).
#[test]
fn feature_key_rows_follow_the_measured_minors() {
    let main = r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Concurrent() var K: Record "Feature Key"; begin
    if not K.Get('ConcurrentInventoryPosting') then Error('no row');
    if Format(K.Enabled) <> 'All Users' then Error('enabled %1', K.Enabled); end;
  [Test] procedure SemanticAllUsers() var K: Record "Feature Key"; begin
    K.Get('SemanticMetadataSearch');
    if Format(K.Enabled) <> 'All Users' then Error('enabled %1', K.Enabled); end;
  [Test] procedure SemanticNone() var K: Record "Feature Key"; begin
    K.Get('SemanticMetadataSearch');
    if Format(K.Enabled) <> 'None' then Error('enabled %1', K.Enabled); end; }"#;
    let roots = al_sema::check::Roots::default;
    let outcome = |o: &[(String, Outcome)], test: &str| o.iter().find(|(n, _)| n == test).map(|(_, o)| o.clone());
    for (bc, semantic) in [
        ("28.1.0.0", "SemanticNone"),
        ("28.4.0.0", "SemanticNone"),
        ("28.0.0.0", "SemanticAllUsers"),
        ("27.0.0.0", "SemanticNone"),
        ("27.3.0.0", "SemanticAllUsers"),
        ("29.0.0.0", "SemanticAllUsers"),
    ] {
        let o = outcomes_bc("main", main, roots(), bc);
        assert_eq!(outcome(&o, "Concurrent"), Some(Outcome::Pass), "{bc}: {o:?}");
        assert_eq!(outcome(&o, semantic), Some(Outcome::Pass), "{bc}: {o:?}");
    }
    // An unmeasured minor runs with the list of the nearest measured one at or below it: 27.1 the 27.0 list, 28.6 and 29.2
    // the newest of their measured predecessors, 30.0 the newest list of all.
    for (bc, semantic) in [
        ("27.1.0.0", "SemanticNone"),
        ("27.4.0.0", "SemanticAllUsers"),
        ("28.6.0.0", "SemanticNone"),
        ("29.2.0.0", "SemanticAllUsers"),
        ("30.0.0.0", "SemanticAllUsers"),
    ] {
        let o = outcomes_bc("main", main, roots(), bc);
        assert_eq!(outcome(&o, "Concurrent"), Some(Outcome::Pass), "{bc}: {o:?}");
        assert_eq!(outcome(&o, semantic), Some(Outcome::Pass), "{bc}: {o:?}");
    }
}

// al-runner issue 8192: the Feature Key list follows the platform build (the System app's version), not the application
// minor. Application 29.1 on platform 29.0.57943 or 29.0.58337 serves the
// 29.0 rows and NewNotificationBar on the assumption feature-key-rows-container-measured (corpus PR 1484,
// record/FeatureKeyRowsReads291.al): every read of the table marks it, also one that finds no row, and the Description
// columns of FEATURE_KEY_TEXTS are served, and the Description of all 14 keys (FeatureKeyRowsReads291.al:81). Application 29.0 on any other platform keeps main's 13 rows unflagged
// (corpus:"PF Feature Key Probe" RowsE, measured on platform 29.0.55782); application 29.1 on any other platform build
// inherits the nearest measured (minor, build) at or below it (see below).
#[test]
fn feature_key_rows_follow_the_platform_build() {
    let src = r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Bar() var K: Record "Feature Key"; begin
    if not K.Get('NewNotificationBar') then Error('no row');
    if Format(K.Enabled) <> 'All Users' then Error('enabled %1', K.Enabled);
    if K."Mandatory By Version" <> '30.0' then Error('version %1', K."Mandatory By Version");
    if K."Mandatory By" <> '2027 Wave 1 (from April to September 2027)' then Error(K."Mandatory By");
    if not K."Can Try" or K."Is One Way" or K."Data Update Required" then Error('flags'); end;
  [Test] procedure BarTexts() var K: Record "Feature Key"; begin
    K.Get('NewNotificationBar');
    if K.Description <> 'Feature: New notification bar' then Error(K.Description);
    if K."Description In English" <> 'Feature: New notification bar' then Error(K."Description In English");
    if K."Learn More Link" <> 'https://go.microsoft.com/fwlink/?LinkId=2384311' then Error(K."Learn More Link"); end;
  [Test] procedure Concurrent() var K: Record "Feature Key"; begin
    if not K.Get('ConcurrentInventoryPosting') then Error('no row');
    if K."Mandatory By Version" <> '31.0' then Error('version %1', K."Mandatory By Version"); end;
  [Test] procedure RowCount() var K: Record "Feature Key"; begin
    if K.Count() <> 14 then Error('count %1', K.Count()); end;
  [Test] procedure Order() var K: Record "Feature Key"; begin
    K.SetFilter(ID, '%1|%2|%3', 'FullTextSearch', 'NewNotificationBar', 'SalesPrices');
    K.FindSet(); if K.ID <> 'FullTextSearch' then Error(K.ID);
    K.Next(); if K.ID <> 'NewNotificationBar' then Error(K.ID);
    K.Next(); if K.ID <> 'SalesPrices' then Error(K.ID); end;
  [Test] procedure MissingKey() var K: Record "Feature Key"; begin
    if K.Get('AutomaticAccountCodes') then Error('row'); end;
  [Test] procedure NoneCounted() var K: Record "Feature Key"; begin
    K.SetRange("Mandatory By Version", '32.0');
    if K.Count() <> 0 then Error('count %1', K.Count()); end;
  [Test] procedure Texts() var K: Record "Feature Key"; begin
    K.Get('SalesPrices');
    if K.Description <> 'Feature Update: New sales pricing experience' then Error(K.Description); end;
  [Test] procedure AllDescriptions() var K: Record "Feature Key"; begin
    K.Get('AdvancedTellMe');
    if K.Description <> 'Feature: Advanced Tell Me' then Error(K.Description);
    K.Get('SemanticMetadataSearch');
    if K.Description <> 'Feature: Preview semantic similarity search on application metadata.' then Error(K.Description);
    K.Get('ConcurrentInventoryPosting');
    if K.Description <> 'Feature Update: Enable multiple users to post item ledger entries and value entries at the same time' then Error(K.Description); end; }"#;
    let a = al_builtins::assumptions::Assumption::FeatureKeyRowsContainerMeasured;
    let inherits = al_builtins::assumptions::Assumption::VersionInheritsNearestMeasured;
    let run = |bc: &str, platform: &str| {
        let roots = al_sema::check::Roots::default();
        let (engine, l) = engine_on_platform("main", src, None, roots, bc, Vec::new(), None, platform);
        let oi = l.program.objects.iter().position(|o| o.name == "T").expect("T");
        let mut hits = Vec::new();
        let out = al_testrun::runtime::run_codeunit_full(
            &engine,
            &l,
            oi,
            None,
            al_testrun::isolation::TestIsolation::Disabled,
            None,
            &mut Vec::new(),
            &mut Vec::new(),
            &mut hits,
            None,
            al_testrun::host::RunClock::begin(),
        );
        (out, hits)
    };
    let mut wrong = Vec::new();
    // The 14 rows, every read flagged.
    for (bc, platform) in [("29.1.0.0", "29.0.57943.0"), ("29.1.0.0", "29.0.58337.0")] {
        let (out, hits) = run(bc, platform);
        assert_eq!(out.len(), 9, "{bc} on {platform}: {out:?}");
        for (n, o) in &out {
            let flagged = hits.iter().any(|(h, m)| h == n && m.contains(&a));
            if *o != Outcome::Pass || !flagged || hits.iter().any(|(_, m)| m.contains(&inherits)) {
                wrong.push(format!("{bc} on {platform} {n}: {o:?}, flagged {flagged}"));
            }
        }
    }
    // Main's 13 rows, nothing flagged: no NewNotificationBar.
    for platform in [
        "29.0.55782.0",
        "29.0.56212.0",
        "29.0.56480.0",
        "29.0.57943.0",
        "29.0.61000.0",
        "1.0.0.0",
    ] {
        let (out, hits) = run("29.0.0.0", platform);
        for (n, o) in &out {
            let ok = match n.as_str() {
                "Bar" | "BarTexts" | "RowCount" | "Order" => matches!(o, Outcome::Fail(_)),
                // AllDescriptions passes on the 13-row list: FeatureKeyRowsReads290.al:87-99 pins the Description of every key.
                _ => *o == Outcome::Pass,
            };
            if !ok || hits.iter().any(|(_, m)| m.contains(&a) || m.contains(&inherits)) {
                wrong.push(format!("29.0 on {platform} {n}: {o:?}"));
            }
        }
    }
    // Unmeasured builds of 29.1 and later inherit the nearest measured (application minor, platform build) at or below
    // them (owner 2026-12-01, ADR-015 amendment): the 14 rows from platform 29.0.57943 on (and from 29.2), the 13 rows of 29.0
    // below it and where the platform build is not known.
    for (bc, platform, fourteen) in [
        ("29.1.0.0", "29.0.56212.0", false),
        ("29.1.0.0", "29.0.55782.0", false),
        ("29.1.0.0", "29.0.56480.0", false),
        ("29.1.0.0", "29.0.61000.0", true),
        ("29.1.0.0", "1.0.0.0", false),
        ("29.2.0.0", "29.0.58337.0", true),
    ] {
        let (out, hits) = run(bc, platform);
        for (n, o) in &out {
            let ok = match n.as_str() {
                "Bar" | "BarTexts" | "RowCount" | "Order" if !fourteen => matches!(o, Outcome::Fail(_)),
                _ => *o == Outcome::Pass,
            };
            // Every read marks the inheritance; the 14 rows rest on their own assumption too.
            let marks = |a| hits.iter().any(|(h, m)| h == n && m.contains(&a));
            if !ok || !marks(inherits) || marks(a) != fourteen {
                wrong.push(format!("{bc} on {platform} {n}: {o:?}"));
            }
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}

// al-runner issue 9942: `--bc-version 29.1` resolves to build 29.1.57326.59053, platform 29.0.59011, which no corpus case
// measured. Company-Initialize reads the Feature Key table (`Feature Management Impl.`.IsEnabled, al-runner issue 8192),
// so on main that install root stopped ("18 of 19 install roots") and every test reading the table was not run. The
// platform build inherits the nearest measured one below it, 29.0.58337 (owner 2026-12-01, assumption
// version-inherits-nearest-measured): the install root runs to its end and the test passes, both flagged.
#[test]
fn an_unmeasured_platform_build_runs_company_initialize_and_feature_key_reads_flagged() {
    let dep = r#"table 50001 "Init Marker" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { } } }
codeunit 2 "Company-Initialize" { trigger OnRun() var K: Record "Feature Key"; M: Record "Init Marker"; begin
    if K.IsEmpty() then Error('no feature keys');
    M.Code := 'DONE'; M.Insert(); end; }"#;
    let src = r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Bar() var K: Record "Feature Key"; begin
    if not K.Get('NewNotificationBar') then Error('no row'); end; }"#;
    let inherits = "version-inherits-nearest-measured";
    let roots = al_sema::check::Roots {
        baseline: true,
        ..Default::default()
    };
    let (engine, l) = engine_on_platform(
        "main",
        src,
        Some(dep),
        roots,
        "29.1.0.0",
        Vec::new(),
        None,
        "29.0.59011.0",
    );
    let run = al_testrun::baseline::run(&engine, &l, None, al_testrun::host::RunClock::begin()).expect("baseline");
    assert_eq!((run.ran, run.total), (1, 1), "{:?}", run.notes);
    let ids = al_testrun::baseline::assumption_ids(&run.notes);
    assert!(ids.iter().any(|i| i == inherits), "{:?}", run.notes);
    let oi = l.program.objects.iter().position(|o| o.name == "T").expect("T");
    let mut hits = Vec::new();
    let out = al_testrun::runtime::run_codeunit_full(
        &engine,
        &l,
        oi,
        None,
        al_testrun::isolation::TestIsolation::Disabled,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        None,
        al_testrun::host::RunClock::begin(),
    );
    assert_eq!(out, vec![("Bar".to_string(), Outcome::Pass)]);
    let marks: Vec<&str> = hits.iter().flat_map(|(_, m)| m.iter().map(|a| a.info().id)).collect();
    assert!(marks.contains(&inherits), "{marks:?}");
}

// al-runner issue 5786: a control with `Editable = Rec."Allow Edit"`: its row and its Visible column are served, and the
// Editable column reads `"Allow Edit"` (corpus:"LT P132 Ctl Tests"/P132_RV_RecFieldExpressions).
#[test]
fn page_control_field_serves_the_row_of_a_control_with_an_editable_expression() {
    let o = outcomes(
        r#"table 50105 "Repro Cost Line 50105"
{
    fields { field(1; "Entry No."; Integer) { } field(2; Quantity; Decimal) { } field(3; "Allow Edit"; Boolean) { } }
    keys { key(PK; "Entry No.") { } }
}
page 50106 "Repro Cost Line List 50106"
{
    PageType = List;
    SourceTable = "Repro Cost Line 50105";
    layout { area(Content) { repeater(Lines) {
        field("Entry No."; Rec."Entry No.") { }
        field(HiddenQuantity; Rec.Quantity) { Editable = Rec."Allow Edit"; Visible = false; }
    } } }
}
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure VisibleFalse() var P: Record "Page Control Field"; IsVisible: Boolean; begin
    P.SetRange(PageNo, Page::"Repro Cost Line List 50106");
    P.SetRange(ControlName, 'HiddenQuantity');
    if not P.FindFirst() then Error('no row');
    if not Evaluate(IsVisible, P.Visible) then Error('not a Boolean: %1', P.Visible);
    if IsVisible then Error('visible %1', P.Visible); end;
  [Test] procedure EditableRead() var P: Record "Page Control Field"; begin
    P.SetRange(PageNo, Page::"Repro Cost Line List 50106");
    P.SetRange(ControlName, 'HiddenQuantity');
    P.FindFirst();
    if P.Editable <> '"Allow Edit"' then Error('editable %1', P.Editable); end; }"#,
    );
    assert!(
        o.iter().any(|(n, o)| n == "VisibleFalse" && *o == Outcome::Pass),
        "{o:?}"
    );
    passes(&o, "EditableRead");
}

/// Active Session takes an Insert: the row is stored next to the session's own, Get, Count, Modify and Delete see it, a
/// rollback removes it, and the Session table does not list it (metadata/platform-tables/RvActiveSessionWrites.al:42-240,
/// AL Runner issue 5807). A duplicate key answers false with an error whose text is not pinned (:136); its statement form
/// and a write to the session's own row are not pinned.
#[test]
fn an_active_session_insert_is_stored_and_read_back() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  local procedure Copy(var A: Record "Active Session"; Id: Integer; U: Text) begin A.Get(ServiceInstanceId(), SessionId()); A.Validate("Session ID", Id); A.Validate("Session Unique ID", CreateGuid()); A.Validate("User ID", U); end;
  [Test] procedure InsertGet() var A: Record "Active Session"; B: Record "Active Session"; N: Integer; begin N := A.Count(); Copy(A, -1000001, 'OTHER');
    if not A.Insert(false) then Error('insert'); if not B.Get(ServiceInstanceId(), -1000001) then Error('get'); if B."User ID" <> 'OTHER' then Error('user');
    if A.Count() - N <> 1 then Error('count'); B.SetRange("Session ID", -1000001); if B.Count() <> 1 then Error('filtered'); end;
  [Test] procedure InitRow() var A: Record "Active Session"; B: Record "Active Session"; begin A.Init(); A."Server Instance ID" := ServiceInstanceId(); A."Session ID" := -1000003; A."User ID" := 'INIT';
    if not A.Insert() then Error('insert'); B.Get(ServiceInstanceId(), -1000003); if not IsNullGuid(B."Session Unique ID") then Error('uid');
    if Format(B."Client Type") <> 'Windows Client' then Error('%1', B."Client Type"); if B."Database Name" <> '' then Error('db'); end;
  [Test] procedure Duplicate() var A: Record "Active Session"; begin A.Get(ServiceInstanceId(), SessionId()); if A.Insert(false) then Error('own'); end;
  [Test] procedure ModifyDelete() var A: Record "Active Session"; B: Record "Active Session"; begin Copy(A, -1000004, 'BEFORE'); A.Insert(false); A."User ID" := 'AFTER';
    if not A.Modify(false) then Error('modify'); B.Get(ServiceInstanceId(), -1000004); if B."User ID" <> 'AFTER' then Error('after');
    if not A.Delete(false) then Error('delete'); if B.Get(ServiceInstanceId(), -1000004) then Error('found'); if not B.Get(ServiceInstanceId(), SessionId()) then Error('own'); end;
  [Test] procedure Rollback() var B: Record "Active Session"; H: Codeunit H; begin asserterror H.InsertFail(); if B.Get(ServiceInstanceId(), -1000005) then Error('kept'); end;
  [Test] procedure NotInSession() var A: Record "Active Session"; S: Record Session; begin Copy(A, -1000006, 'V'); A.Insert(false); S.SetRange("Connection ID", -1000006); if S.Count() <> 0 then Error('session'); end;
  [Test] procedure DuplicateStatement() var A: Record "Active Session"; begin A.Get(ServiceInstanceId(), SessionId()); A.Insert(false); end;
  [Test] procedure ModifyOwn() var A: Record "Active Session"; begin A.Get(ServiceInstanceId(), SessionId()); A."User ID" := 'X'; A.Modify(false); end; }
codeunit 50001 H { procedure InsertFail() var A: Record "Active Session"; begin A.Get(ServiceInstanceId(), SessionId()); A."Session ID" := -1000005; A.Insert(false); Error('fail'); end; }"#,
    );
    for t in [
        "InsertGet",
        "InitRow",
        "Duplicate",
        "ModifyDelete",
        "Rollback",
        "NotInSession",
    ] {
        passes(&o, t);
    }
    not_run(&o, "DuplicateStatement");
    not_run(&o, "ModifyOwn");
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure DuplicateText() var A: Record "Active Session"; begin A.Get(ServiceInstanceId(), SessionId()); if not A.Insert(false) then if GetLastErrorText() = '' then Error('empty'); end; }"#,
    );
    not_run(&o, "DuplicateText");
}

// Agent.GetDisplayName, GetUserName and IsActive (System Application, through "Agent Impl.".GetAgent): Get on the platform table
// Agent fails with the agent service's error, code DB:Ok, for a new and for a null id, also inside a TryFunction
// (corpus:"LT RH Agent Session"/RV_Agent_GetDisplayNameUnknownAgent, corpus:"LT RH Agent Session"/RV_Agent_UnknownAgentTryAndOtherReads, AL Runner issue 5787), from a partner app too. An operation no
// probe covers (Delete) stays refused.
#[test]
fn agent_get_from_microsoft_code_reports_agents_unavailable() {
    let src = r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure GetAgent() var Exists: Boolean; N: Guid; begin
      ClearLastError();
      if TryGet(CreateGuid()) then Error('no error');
      if GetLastErrorText() <> 'Agents are temporarily unavailable. Please try again later. You can check the Business Central Admin Center and Microsoft 365 Service Health dashboard for updates.' then Error(GetLastErrorText());
      if GetLastErrorCode() <> 'DB:Ok' then Error(GetLastErrorCode());
      if TryGet(N) then Error('null id');
  end;
  [TryFunction] local procedure TryGet(Id: Guid) var Agent: Record Agent; begin
      if not Agent.Get(Id) then Error('not found');
  end;
  [Test] procedure AgentDelete() var Agent: Record Agent; begin Agent.Delete(); end; }"#;
    let o = outcomes_app("ms-sysapp", src, al_sema::check::Roots::default());
    assert_eq!(
        o.iter().find(|(n, _)| n == "GetAgent").map(|(_, o)| o),
        Some(&Outcome::Pass),
        "{o:?}"
    );
    assert!(not_run(&o, "AgentDelete").contains("has no provider"));
    // The same from this app (onprem corpus:"LT Y35 Agent Direct" C302_AgentDirect_Reads).
    passes(&outcomes(src), "GetAgent");
}

// NavUserAccountHelper.IsPermissionSetAssigned(user, company, role, app id, scope), which "User Permissions".
// HasUserPermissionSetAssigned asks when no Access Control row of company '' or the given company matches: false for a set not
// held, a row for another company and a row with another app id (corpus:"LT RV Permission Set Assigned",
// AL Runner issue 5796). A row that would match is found by "User Permissions" first: what the member answers then is not pinned.
#[test]
fn is_permission_set_assigned_answers_false_where_no_row_assigns_the_set() {
    let head = r#"dotnet { assembly("Microsoft.Dynamics.Nav.NavUserAccount") { Culture = 'neutral'; PublicKeyToken = '31bf3856ad364e35';
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper"; "NavUserAccountHelper") { } } }
codeunit 50001 "H" {
  procedure Has(Company: Text; AppId: Guid): Boolean var H: DotNet NavUserAccountHelper; A: Record "Access Control"; begin
      exit(H.IsPermissionSetAssigned(UserSecurityId(), Company, 'LTSET', AppId, A.Scope::System)); end;
  procedure Assign(Company: Text; AppId: Guid) var A: Record "Access Control"; begin
      A."User Security ID" := UserSecurityId(); A."Role ID" := 'LTSET'; A."Company Name" := Company; A.Scope := A.Scope::System; A."App ID" := AppId; A.Insert(); end; }
codeunit 50000 "T" { Subtype = Test; var H: Codeunit "H"; N: Guid;
"#;
    let run = |body: &str| outcomes(&format!("{head}  [Test] procedure P() begin {body} end; }}"));
    passes(
        &run("if H.Has(CompanyName(), N) or H.Has('', N) then Error('held');"),
        "P",
    );
    passes(
        &run(
            "H.Assign('Other', N); if H.Has('', N) or H.Has(CompanyName(), N) then Error('elsewhere'); if H.Has('Other', CreateGuid()) then Error('app id');",
        ),
        "P",
    );
    for body in [
        "H.Assign('Other', N); if H.Has('Other', N) then;",
        "H.Assign('', N); if H.Has('Other', N) then;",
        "H.Assign('Other', N); if H.Has('OTHER', N) then;",
    ] {
        not_run(&run(body), "P");
    }
}

// NavUserAccountHelper.GetPermissionSetRelations walks the Metadata Permission Set Rel. rows on real BC as an open corpus probe
// measured it (issue 10439, corpus PR 2029; assumption `permission-set-relations`): depth first, each node's relations in the
// order of the related Role ID, App ID and scope, a set that two parents include listed under both, a negative depth and an
// unknown role answering none, a scope other than System and Tenant failing, and every measured item field. A Tenant edge back
// onto the path is left out (measured); a Metadata one refuses, since only an extension merge can form it (the separate test
// below). The corpus cells are not in the pinned tree, so this test registers the shapes on the runtime's own app.
const PERMISSION_SET_RELATION_SOURCE: &str = r#"dotnet { assembly("Microsoft.Dynamics.Nav.NavUserAccount") {
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper"; "NavUserAccountHelper") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation"; "NavPermissionSetRelation") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation[]"; "NavPermissionSetRelationArray") { } } }
permissionset 50001 "LTPS ROOT" { IncludedPermissionSets = "LTPS A", "LTPS MID", "LTPS Z"; ExcludedPermissionSets = "LTPS X"; }
permissionset 50002 "LTPS A" { }
permissionset 50003 "LTPS MID" { IncludedPermissionSets = "LTPS ALEAF", "LTPS DEEP"; }
permissionset 50004 "LTPS DEEP" { IncludedPermissionSets = "LTPS ALEAF", "LTPS DEEPLEAF"; }
permissionset 50005 "LTPS ALEAF" { }
permissionset 50006 "LTPS X" { }
permissionset 50007 "LTPS Z" { }
permissionset 50008 "LTPS DEEPLEAF" { }
codeunit 50000 "T" { Subtype = Test; TestPermissions = Disabled;
  local procedure Demand() var R: Record "Metadata Permission Set Rel."; begin if R.Count() < 0 then; end;
  local procedure Call(App: Guid; Scope: Integer; Depth: Integer): Text
  var H: DotNet NavUserAccountHelper; Arr: DotNet NavPermissionSetRelationArray; Rel: DotNet NavPermissionSetRelation;
      S: Text; I: Integer;
  begin
    Demand();
    Arr := H.GetPermissionSetRelations('LTPS ROOT', App, Scope, Depth);
    S := 'n=' + Format(Arr.Length);
    for I := 0 to Arr.Length - 1 do begin
      Rel := Arr.GetValue(I);
      S += '|' + Rel.RoleId + '>' + Rel.RelatedRoleId + '/' + Format(Rel.Scope) + '/' + Format(Rel.RelatedScope) + '/' + Format(Rel.RelationType) + '/' + Format(Rel.Indent);
    end;
    exit(S);
  end;
  local procedure Echo(App: Guid): Text
  var H: DotNet NavUserAccountHelper; Arr: DotNet NavPermissionSetRelationArray; Rel: DotNet NavPermissionSetRelation;
  begin
    Demand();
    Arr := H.GetPermissionSetRelations('LTPS ROOT', App, 0, 1);
    if Arr.Length = 0 then exit('n=0');
    Rel := Arr.GetValue(0);
    if Rel.AppId = App then exit('echo') else exit('stored');
  end;
  [Test] procedure DepthZero() var N: Guid; S: Text; begin S := Call(N, 0, 0); if S <> 'n=4|LTPS ROOT>LTPS A/0/0/0/0|LTPS ROOT>LTPS MID/0/0/0/0|LTPS ROOT>LTPS X/0/0/1/0|LTPS ROOT>LTPS Z/0/0/0/0' then Error('%1', S); end;
  [Test] procedure DepthOne() var N: Guid; S: Text; begin S := Call(N, 0, 1); if S <> 'n=6|LTPS ROOT>LTPS A/0/0/0/0|LTPS ROOT>LTPS MID/0/0/0/0|LTPS MID>LTPS ALEAF/0/0/0/1|LTPS MID>LTPS DEEP/0/0/0/1|LTPS ROOT>LTPS X/0/0/1/0|LTPS ROOT>LTPS Z/0/0/0/0' then Error('%1', S); end;
  [Test] procedure DepthTwo() var N: Guid; S: Text; begin S := Call(N, 0, 2); if S <> 'n=8|LTPS ROOT>LTPS A/0/0/0/0|LTPS ROOT>LTPS MID/0/0/0/0|LTPS MID>LTPS ALEAF/0/0/0/1|LTPS MID>LTPS DEEP/0/0/0/1|LTPS DEEP>LTPS ALEAF/0/0/0/2|LTPS DEEP>LTPS DEEPLEAF/0/0/0/2|LTPS ROOT>LTPS X/0/0/1/0|LTPS ROOT>LTPS Z/0/0/0/0' then Error('%1', S); end;
  [Test] procedure NegativeDepth() var N: Guid; S: Text; begin S := Call(N, 0, -1); if S <> 'n=0' then Error('%1', S); end;
  [Test] procedure UnknownScope() var N: Guid; begin
    asserterror Call(N, 2, 0);
    if GetLastErrorCode() <> 'DotNetInvoke:NotImplemented' then Error('code %1', GetLastErrorCode());
    if GetLastErrorText() <> 'A call to Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper.GetPermissionSetRelations failed with this message: Scope' then Error('%1', GetLastErrorText());
    asserterror Call(N, -1, 0); end;
  [Test] procedure NullAppIdEchoesTheArgument() var N, S: Guid; begin
    Evaluate(S, '63ca2fa4-4f03-4f2b-a480-172fef340d3f');
    if Echo(N) <> 'echo' then Error('null %1', Echo(N));
    if Echo(S) <> 'echo' then Error('system app %1', Echo(S)); end;
  [Test] procedure NullAppIdWithAnUnmeasuredAppRefuses() var O: Guid; begin
    Evaluate(O, '22222222-2222-2222-2222-222222222222');
    Call(O, 0, 0); end;
  [Test] procedure StatusRefuses() var N: Guid; H: DotNet NavUserAccountHelper; Arr: DotNet NavPermissionSetRelationArray;
      Rel: DotNet NavPermissionSetRelation; S: Text;
  begin
    Arr := H.GetPermissionSetRelations('LTPS ROOT', N, 0, 0); Rel := Arr.GetValue(0); S := Format(Rel.Status); end;
  [Test] procedure GetValueOutOfRangeRefuses() var N: Guid; H: DotNet NavUserAccountHelper; Arr: DotNet NavPermissionSetRelationArray;
      Rel: DotNet NavPermissionSetRelation;
  begin
    Arr := H.GetPermissionSetRelations('LTPS ROOT', N, 0, 0); Rel := Arr.GetValue(9); end;
  [Test] procedure TenantRowsUnderTwoAppIds_Refused() var N, A1, A2: Guid; R: Record "Tenant Permission Set Rel.";
  begin
    Evaluate(A1, '11111111-1111-1111-1111-111111111111'); Evaluate(A2, '22222222-2222-2222-2222-222222222222');
    R."App ID" := A1; R."Role ID" := 'LTPS ROOT'; R."Related App ID" := A1; R."Related Role ID" := 'NB39 X'; R."Related Scope" := 1; R.Insert();
    R.Init(); R."App ID" := A2; R."Role ID" := 'LTPS ROOT'; R."Related App ID" := A2; R."Related Role ID" := 'NB39 Y'; R."Related Scope" := 1; R.Insert();
    Call(N, 1, 1); end;
  [Test] procedure Order_UnmeasuredCharacter_Refused() var N: Guid; R: Record "Tenant Permission Set Rel.";
  begin
    R."Role ID" := 'LTPS ROOT'; R."Related App ID" := N; R."Related Role ID" := 'LTPS A@'; R."Related Scope" := 1; R.Insert();
    R.Init(); R."Role ID" := 'LTPS ROOT'; R."Related App ID" := N; R."Related Role ID" := 'LTPS A!'; R."Related Scope" := 1; R.Insert();
    Call(N, 1, 1); end;
}"#;

#[test]
fn get_permission_set_relations_walks_as_the_probe_measured_and_refuses_the_rest() {
    let o = outcomes(PERMISSION_SET_RELATION_SOURCE);
    for t in [
        "DepthZero",
        "DepthOne",
        "DepthTwo",
        "NegativeDepth",
        "UnknownScope",
        "NullAppIdEchoesTheArgument",
    ] {
        passes(&o, t);
    }
    assert!(not_run(&o, "NullAppIdWithAnUnmeasuredAppRefuses").contains("null App ID"));
    assert!(not_run(&o, "StatusRefuses").contains("permission math"));
    assert!(not_run(&o, "GetValueOutOfRangeRefuses").contains("out of range"));
    assert!(not_run(&o, "TenantRowsUnderTwoAppIds_Refused").contains("two App IDs"));
    assert!(not_run(&o, "Order_UnmeasuredCharacter_Refused").contains("sort position was not measured"));
}

/// The App ID argument of a Metadata set that is not the set's app: 27.5 and 28.5 ignore it and echo it on the root items,
/// 29.0 answers none (corpus PR 2029 M_AppMismatch; `al_version::permission_set_relations_ignore_app_id`).
#[test]
fn get_permission_set_relations_serves_the_app_id_argument_by_version() {
    const APP: &str = "11111111-1111-1111-1111-111111111111";
    let source = |want: &str| {
        format!(
            r#"dotnet {{ assembly("Microsoft.Dynamics.Nav.NavUserAccount") {{
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper"; "NavUserAccountHelper") {{ }}
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation"; "NavPermissionSetRelation") {{ }}
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation[]"; "NavPermissionSetRelationArray") {{ }} }} }}
permissionset 50001 "LTPS ROOT" {{ IncludedPermissionSets = "LTPS A"; }}
permissionset 50002 "LTPS A" {{ }}
codeunit 50000 "T" {{ Subtype = Test; TestPermissions = Disabled;
  [Test] procedure Mismatch() var H: DotNet NavUserAccountHelper; Arr: DotNet NavPermissionSetRelationArray;
      Rel: DotNet NavPermissionSetRelation; O: Guid; R: Record "Metadata Permission Set Rel.";
  begin
    if R.Count() < 0 then;
    Evaluate(O, '22222222-2222-2222-2222-222222222222');
    Arr := H.GetPermissionSetRelations('LTPS ROOT', O, 0, 1);
    if Arr.Length = 0 then begin if '{want}' <> 'n=0' then Error('none'); exit; end;
    Rel := Arr.GetValue(0);
    if ('{want}' = 'echo') <> (Rel.AppId = O) then Error('app id');
  end; }}"#
        )
    };
    let roots = al_sema::check::Roots::default();
    passes(
        &outcomes_bc(APP, &source("echo"), roots.clone(), "27.5.0.0"),
        "Mismatch",
    );
    passes(
        &outcomes_bc(APP, &source("echo"), roots.clone(), "28.5.0.0"),
        "Mismatch",
    );
    passes(&outcomes_bc(APP, &source("n=0"), roots, "29.0.0.0"), "Mismatch");
}

// A Metadata permission set that extensions of another app extend (corpus PR 2029, LtPsOtherAppExtensions.al, cells X_*): the
// extension's includes are listed with the set's own, one item per include, the set's own exclude stays, and only the set with
// a row the pins do not cover refuses. The direct read of the table keeps refusing such a set. The sets live in a dependency
// app; the extensions live in the app under test.
const OTHER_APP_EXTENSION_SETS: &str = r#"permissionset 50100 "EX ROOT" { IncludedPermissionSets = "EX A", "EX DEEP"; ExcludedPermissionSets = "EX X"; }
permissionset 50101 "EX A" { }
permissionset 50102 "EX DEEP" { IncludedPermissionSets = "EX A"; }
permissionset 50103 "EX X" { }
permissionset 50104 "EX CLEAN" { IncludedPermissionSets = "EX A"; }
permissionset 50105 "EX BROKEN" { IncludedPermissionSets = "EX MISSING"; }
permissionset 50106 "EX DUPB" { IncludedPermissionSets = "EX LEAF"; }
permissionset 50107 "EX LEAF" { }
permissionset 50108 "EX DUP2" { IncludedPermissionSets = "EX LEAF"; }
permissionset 50109 "EX ADD1" { }
permissionset 50110 "EX DUPX" { ExcludedPermissionSets = "EX ADD1"; }
permissionset 50111 "EX ADD2" { }
permissionset 50113 "EX TWOONE" { IncludedPermissionSets = "EX A"; }
permissionset 50114 "EX THREE" { IncludedPermissionSets = "EX A"; }
permissionsetextension 50112 "EX EXT SAME DUP2" extends "EX DUP2" { IncludedPermissionSets = "EX ADD1"; }"#;

/// The id of the dependency app the other-app extension tests depend on (a real Guid, so a relation row can name it).
const DEP_APP_ID: &str = "33333333-3333-3333-3333-333333333333";

const OTHER_APP_EXTENSION_SOURCE: &str = r#"dotnet { assembly("Microsoft.Dynamics.Nav.NavUserAccount") {
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper"; "NavUserAccountHelper") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation"; "NavPermissionSetRelation") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation[]"; "NavPermissionSetRelationArray") { } } }
permissionsetextension 50200 "EX EXT MAIN ROOT" extends "EX ROOT" { IncludedPermissionSets = "EX A", "EX ADD2"; }
permissionsetextension 50201 "EX EXT MAIN DUPB" extends "EX DUPB" { IncludedPermissionSets = "EX LEAF"; }
permissionsetextension 50202 "EX EXT MAIN DUP2" extends "EX DUP2" { IncludedPermissionSets = "EX ADD1"; }
permissionsetextension 50203 "EX EXT MAIN DUPX" extends "EX DUPX" { IncludedPermissionSets = "EX ADD1"; }
permissionsetextension 50204 "EX EXT MAIN TWOONE A" extends "EX TWOONE" { IncludedPermissionSets = "EX ADD1"; }
permissionsetextension 50205 "EX EXT MAIN TWOONE B" extends "EX TWOONE" { IncludedPermissionSets = "EX ADD2"; }
permissionsetextension 50206 "EX EXT MAIN THREE A" extends "EX THREE" { IncludedPermissionSets = "EX ADD1"; }
permissionsetextension 50207 "EX EXT MAIN THREE B" extends "EX THREE" { IncludedPermissionSets = "EX ADD2"; }
permissionsetextension 50208 "EX EXT MAIN THREE C" extends "EX THREE" { IncludedPermissionSets = "EX ADD1"; }
codeunit 50000 "T" { Subtype = Test; TestPermissions = Disabled;
  local procedure Walk(Role: Text; App: Guid; Scope: Integer; Depth: Integer): Text
  var H: DotNet NavUserAccountHelper; Arr: DotNet NavPermissionSetRelationArray; Rel: DotNet NavPermissionSetRelation;
      S: Text; I: Integer; R: Record "Metadata Permission Set Rel.";
  begin
    R.SetRange("Role ID", 'EX NO SUCH SET'); if R.Count() < 0 then;
    Arr := H.GetPermissionSetRelations(Role, App, Scope, Depth);
    S := 'n=' + Format(Arr.Length);
    for I := 0 to Arr.Length - 1 do begin
      Rel := Arr.GetValue(I);
      S += '|' + Rel.RoleId + '>' + Rel.RelatedRoleId + '/' + Format(Rel.Scope) + '/' + Format(Rel.RelatedScope) + '/' + Format(Rel.RelationType) + '/' + Format(Rel.Indent);
    end;
    exit(S);
  end;
  [Test] procedure ExtendedRoot() var N: Guid; S: Text; begin
    S := Walk('EX ROOT', N, 0, 2);
    if S <> 'n=5|EX ROOT>EX A/0/0/0/0|EX ROOT>EX ADD2/0/0/0/0|EX ROOT>EX DEEP/0/0/0/0|EX DEEP>EX A/0/0/0/1|EX ROOT>EX X/0/0/1/0' then Error('%1', S); end;
  [Test] procedure IncludeNamedTwice() var N: Guid; S: Text; begin
    S := Walk('EX DUPB', N, 0, 1);
    if S <> 'n=1|EX DUPB>EX LEAF/0/0/0/0' then Error('%1', S); end;
  [Test] procedure ExcludedStays() var N: Guid; S: Text; begin
    S := Walk('EX DUPX', N, 0, 1);
    if S <> 'n=1|EX DUPX>EX ADD1/0/0/1/0' then Error('%1', S); end;
  [Test] procedure TwoExtensionsOneInclude() var N: Guid; S: Text; begin
    S := Walk('EX DUP2', N, 0, 1);
    if S <> 'n=2|EX DUP2>EX ADD1/0/0/0/0|EX DUP2>EX LEAF/0/0/0/0' then Error('%1', S); end;
  [Test] procedure TwoExtensionsOneOtherApp() var N: Guid; S: Text; begin
    S := Walk('EX TWOONE', N, 0, 1);
    if S <> 'n=3|EX TWOONE>EX A/0/0/0/0|EX TWOONE>EX ADD1/0/0/0/0|EX TWOONE>EX ADD2/0/0/0/0' then Error('%1', S); end;
  [Test] procedure ThreeExtensionsServed() var N: Guid; S: Text; begin
    S := Walk('EX THREE', N, 0, 1);
    if S <> 'n=3|EX THREE>EX A/0/0/0/0|EX THREE>EX ADD1/0/0/0/0|EX THREE>EX ADD2/0/0/0/0' then Error('%1', S); end;
  [Test] procedure TenantSetIncludesExtendedSet() var N: Guid; R: Record "Tenant Permission Set Rel."; S: Text; D: Guid;
  begin
    Evaluate(D, '33333333-3333-3333-3333-333333333333');
    R."Role ID" := 'EX TEN'; R."Related App ID" := D; R."Related Role ID" := 'EX ROOT'; R."Related Scope" := 0; R.Insert();
    S := Walk('EX TEN', N, 1, 2);
    if S <> 'n=6|EX TEN>EX ROOT/1/0/0/0|EX ROOT>EX A/0/0/0/1|EX ROOT>EX ADD2/0/0/0/1|EX ROOT>EX DEEP/0/0/0/1|EX DEEP>EX A/0/0/0/2|EX ROOT>EX X/0/0/1/1' then Error('%1', S); end;
  [Test] procedure UnrelatedSetStillServed() var N: Guid; S: Text; begin
    S := Walk('EX CLEAN', N, 0, 1);
    if S <> 'n=1|EX CLEAN>EX A/0/0/0/0' then Error('%1', S);
    S := Walk('EX BROKEN', N, 0, 1); end;
  [Test] procedure DirectReadRefused() var N: Guid; R: Record "Metadata Permission Set Rel.";
  begin
    R.SetRange("Role ID", 'EX ROOT'); if R.Count() < 0 then; end;
}"#;

#[test]
fn get_permission_set_relations_serves_a_set_that_another_apps_extension_extends() {
    const APP: &str = "11111111-1111-1111-1111-111111111111";
    let o = outcomes_over(
        APP,
        OTHER_APP_EXTENSION_SOURCE,
        Some(OTHER_APP_EXTENSION_SETS),
        al_sema::check::Roots::default(),
        "27.5.0.0",
    );
    for t in [
        "ExtendedRoot",
        "IncludeNamedTwice",
        "ExcludedStays",
        "TenantSetIncludesExtendedSet",
        "TwoExtensionsOneInclude",
        "TwoExtensionsOneOtherApp",
        "ThreeExtensionsServed",
    ] {
        passes(&o, t);
    }
    assert!(not_run(&o, "UnrelatedSetStillServed").contains("which is not one set"));
    assert!(not_run(&o, "DirectReadRefused").contains("has an extension in another app"));
}

// The role argument the walk compares with the stored keys. Only an ASCII name in another case was measured
// (corpus PR 2029 M_Role_LowerCase). The Unicode case folding of a non-ASCII name, the Code comparison of a leading or trailing
// blank and the truncation of a 31 or 40 character argument were not probed, so the walk refuses them at both scopes; cells
// for these shapes are proposed in corpus PR 2029 (review of PR 10443).
const ROLE_ARGUMENT_SOURCE: &str = r#"dotnet { assembly("Microsoft.Dynamics.Nav.NavUserAccount") {
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper"; "NavUserAccountHelper") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation"; "NavPermissionSetRelation") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation[]"; "NavPermissionSetRelationArray") { } } }
permissionset 50001 "LTPS ROOT" { IncludedPermissionSets = "LTPS A"; }
permissionset 50002 "LTPS A" { }
permissionset 50003 "LTPS ÄRGER" { IncludedPermissionSets = "LTPS A"; }
codeunit 50000 "T" { Subtype = Test; TestPermissions = Disabled;
  local procedure Call(Role: Text; Scope: Integer; Depth: Integer): Text
  var H: DotNet NavUserAccountHelper; Arr: DotNet NavPermissionSetRelationArray; N: Guid; S: Text; I: Integer;
      Rel: DotNet NavPermissionSetRelation; R: Record "Metadata Permission Set Rel.";
  begin
    R.SetRange("Role ID", 'LTPS NO SUCH SET'); if R.Count() < 0 then;
    Arr := H.GetPermissionSetRelations(Role, N, Scope, Depth);
    S := 'n=' + Format(Arr.Length);
    for I := 0 to Arr.Length - 1 do begin
      Rel := Arr.GetValue(I);
      S += '|' + Rel.RoleId + '>' + Rel.RelatedRoleId;
    end;
    exit(S);
  end;
  [Test] procedure AsciiLowerCaseServed() begin
    if Call('ltps root', 0, 0) <> 'n=1|LTPS ROOT>LTPS A' then Error('ascii lower case'); end;
  [Test] procedure NonAsciiLowerCaseAtSystem() begin Call('ltps ärger', 0, 0); end;
  [Test] procedure NonAsciiLowerCaseAtTenant() begin Call('ltps ärger', 1, 0); end;
  [Test] procedure LeadingBlankAtSystem() begin Call(' LTPS ROOT', 0, 0); end;
  [Test] procedure TrailingBlankAtTenant() begin Call('LTPS ROOT ', 1, 0); end;
  [Test] procedure ThirtyOneAtSystem() begin Call('LTPS ROOT0123456789012345678901', 0, 0); end;
  [Test] procedure ThirtyOneAtTenant() begin Call('LTPS ROOT0123456789012345678901', 1, 0); end;
  [Test] procedure FortyAtSystem() begin Call('LTPS ROOT0123456789012345678901234567890123456789', 0, 0); end;
}"#;

#[test]
fn get_permission_set_relations_refuses_the_unmeasured_role_arguments() {
    let o = outcomes(ROLE_ARGUMENT_SOURCE);
    passes(&o, "AsciiLowerCaseServed");
    for t in ["NonAsciiLowerCaseAtSystem", "NonAsciiLowerCaseAtTenant"] {
        assert!(not_run(&o, t).contains("non-ASCII character"), "{t}");
    }
    for t in ["LeadingBlankAtSystem", "TrailingBlankAtTenant"] {
        assert!(not_run(&o, t).contains("leading or trailing blank"), "{t}");
    }
    for t in ["ThirtyOneAtSystem", "ThirtyOneAtTenant", "FortyAtSystem"] {
        assert!(not_run(&o, t).contains("longer than 30 characters"), "{t}");
    }
}

// The cells of corpus PR 2029 ran under TestPermissions = Disabled without an active mock. A Restrictive test codeunit,
// an active mock and any grant shape (direct, indirect, missing) refuse until measured (review of PR 10443, HIGH 2).
const RESTRICTIVE_SOURCE: &str = r#"dotnet { assembly("Microsoft.Dynamics.Nav.NavUserAccount") {
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper"; "NavUserAccountHelper") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation"; "NavPermissionSetRelation") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation[]"; "NavPermissionSetRelationArray") { } } }
permissionset 50001 "LTPS ROOT" { IncludedPermissionSets = "LTPS A"; }
permissionset 50002 "LTPS A" { }
codeunit 50000 "T" { Subtype = Test; TestPermissions = Restrictive;
  [Test] procedure ServedUnderRestrictive()
  var H: DotNet NavUserAccountHelper; Arr: DotNet NavPermissionSetRelationArray; N: Guid;
      R: Record "Metadata Permission Set Rel.";
  begin
    R.SetRange("Role ID", 'LTPS NO SUCH SET'); if R.Count() < 0 then;
    Arr := H.GetPermissionSetRelations('LTPS ROOT', N, 0, 0);
    if Arr.Length <> 1 then Error('%1', Arr.Length);
  end;
}"#;

const PERMISSIONS_MOCK_SOURCE: &str = r#"dotnet { assembly("Microsoft.Dynamics.Nav.NavUserAccount") {
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper"; "NavUserAccountHelper") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation"; "NavPermissionSetRelation") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation[]"; "NavPermissionSetRelationArray") { } }
    assembly("Microsoft.Dynamics.Nav.PermissionTestHelper") {
      type("Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper"; "PermissionTestHelper") { } } }
permissionset 50001 "LTPS ROOT" { IncludedPermissionSets = "LTPS A"; }
permissionset 50002 "LTPS A" { }
permissionset 50010 "LTPS PTREAD" { Assignable = true; Permissions = tabledata "Metadata Permission Set Rel." = R, tabledata "Tenant Permission Set Rel." = R; }
codeunit 131006 "Permissions Mock" { SingleInstance = true;
  var P: DotNet PermissionTestHelper; Started: Boolean;
  procedure Start() begin P := P.PermissionTestHelper(); Started := true; end;
  procedure Set(RoleID: Code[30]) begin if not Started then exit; P.Clear(); P.AddEffectivePermissionSet(RoleID); end;
  procedure Stop() begin if not Started then exit; Started := false; P.Dispose(); end; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure ServedUnderMock()
  var H: DotNet NavUserAccountHelper; Arr: DotNet NavPermissionSetRelationArray; N: Guid;
      Mock: Codeunit "Permissions Mock"; R: Record "Metadata Permission Set Rel.";
  begin
    R.SetRange("Role ID", 'LTPS NO SUCH SET'); if R.Count() < 0 then;
    Mock.Start();
    Mock.Set('LTPS PTREAD');
    Arr := H.GetPermissionSetRelations('LTPS ROOT', N, 0, 0);
    Mock.Stop();
    if Arr.Length <> 1 then Error('%1', Arr.Length);
  end;
}"#;

#[test]
fn get_permission_set_relations_refuses_a_restrictive_and_a_permissions_mock_session() {
    let why = not_run(&outcomes(RESTRICTIVE_SOURCE), "ServedUnderRestrictive");
    assert!(why.contains("restricted permission session"), "{why}");
    let why = not_run(&outcomes(PERMISSIONS_MOCK_SOURCE), "ServedUnderMock");
    assert!(why.contains("restricted permission session"), "{why}");
    assert!(why.contains("direct Read"), "{why}");
}

// A Metadata cycle that only the merge of another app's extension forms: the extension adds a set that includes the base set.
// The Tenant chain cycle was measured and is left out; the Metadata one was not, so it refuses (review of PR 10443).
const METADATA_CYCLE_SETS: &str = r#"permissionset 50100 "CY BASE" { }
permissionset 50101 "CY ADD" { IncludedPermissionSets = "CY BASE"; }"#;

const METADATA_CYCLE_SOURCE: &str = r#"dotnet { assembly("Microsoft.Dynamics.Nav.NavUserAccount") {
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper"; "NavUserAccountHelper") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation"; "NavPermissionSetRelation") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation[]"; "NavPermissionSetRelationArray") { } } }
permissionsetextension 50200 "CY EXT" extends "CY BASE" { IncludedPermissionSets = "CY ADD"; }
codeunit 50000 "T" { Subtype = Test; TestPermissions = Disabled;
  local procedure Walk(Role: Text; App: Guid; Scope: Integer; Depth: Integer): Text
  var H: DotNet NavUserAccountHelper; Arr: DotNet NavPermissionSetRelationArray; S: Text; I: Integer;
      Rel: DotNet NavPermissionSetRelation; R: Record "Metadata Permission Set Rel.";
  begin
    R.SetRange("Role ID", 'CY NO SUCH SET'); if R.Count() < 0 then;
    Arr := H.GetPermissionSetRelations(Role, App, Scope, Depth);
    S := 'n=' + Format(Arr.Length);
    for I := 0 to Arr.Length - 1 do begin
      Rel := Arr.GetValue(I);
      S += '|' + Rel.RoleId + '>' + Rel.RelatedRoleId + '/' + Format(Rel.Indent);
    end;
    exit(S);
  end;
  [Test] procedure CycleThroughExtension() var N: Guid; begin Walk('CY BASE', N, 0, 5); end;
  [Test] procedure TenantCycleStillLeftOut() var N: Guid; S: Text; R: Record "Tenant Permission Set Rel.";
  begin
    R."Role ID" := 'CY TEN A'; R."Related App ID" := N; R."Related Role ID" := 'CY TEN B'; R."Related Scope" := 1; R.Insert();
    R.Init(); R."Role ID" := 'CY TEN B'; R."Related App ID" := N; R."Related Role ID" := 'CY TEN A'; R."Related Scope" := 1; R.Insert();
    S := Walk('CY TEN A', N, 1, 4);
    if S <> 'n=1|CY TEN A>CY TEN B/0' then Error('%1', S);
  end;
}"#;

#[test]
fn get_permission_set_relations_refuses_a_metadata_cycle_through_an_extension() {
    const APP: &str = "11111111-1111-1111-1111-111111111111";
    let o = outcomes_over(
        APP,
        METADATA_CYCLE_SOURCE,
        Some(METADATA_CYCLE_SETS),
        al_sema::check::Roots::default(),
        "27.5.0.0",
    );
    passes(&o, "TenantCycleStillLeftOut");
    assert!(
        not_run(&o, "CycleThroughExtension").contains("cycle no probe measured"),
        "{:?}",
        o
    );
}

// A caller whose only access is the member: it never reads a Metadata Permission Set Rel. record, so demand does not compile
// the virtual table. The member builds the rows from the catalog, so it must still answer (review of PR 10443, HIGH 1).
const MEMBER_ONLY_SOURCE: &str = r#"dotnet { assembly("Microsoft.Dynamics.Nav.NavUserAccount") {
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper"; "NavUserAccountHelper") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation"; "NavPermissionSetRelation") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation[]"; "NavPermissionSetRelationArray") { } } }
permissionset 50001 "LTPS ROOT" { IncludedPermissionSets = "LTPS A"; }
permissionset 50002 "LTPS A" { }
codeunit 50000 "T" { Subtype = Test; TestPermissions = Disabled;
  [Test] procedure ServedWithoutTheTableCompiled()
  var H: DotNet NavUserAccountHelper; Arr: DotNet NavPermissionSetRelationArray; N: Guid;
  begin
    Arr := H.GetPermissionSetRelations('LTPS ROOT', N, 0, 0);
    if Arr.Length <> 1 then Error('%1', Arr.Length);
  end;
}"#;

#[test]
fn get_permission_set_relations_serves_when_only_the_member_is_used() {
    passes(&outcomes(MEMBER_ONLY_SOURCE), "ServedWithoutTheTableCompiled");
}

// The shapes the review of PR 10443 names as unmeasured: a bad scope beside another argument whose precedence was not
// measured (HIGH 4), a stored Relation Type or Related Scope outside the measured ordinals (HIGH 5), a shared unmeasured
// character before a sibling difference (HIGH 7), and maxLevel -2147483648 (HIGH 8). Each refuses.
const REFUSAL_SOURCE: &str = r#"dotnet { assembly("Microsoft.Dynamics.Nav.NavUserAccount") {
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper"; "NavUserAccountHelper") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation"; "NavPermissionSetRelation") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation[]"; "NavPermissionSetRelationArray") { } } }
permissionset 50001 "LTPS ROOT" { IncludedPermissionSets = "LTPS A"; }
permissionset 50002 "LTPS A" { }
permissionset 50010 "LTPS L1" { IncludedPermissionSets = "LTPS L2"; }
permissionset 50011 "LTPS L2" { IncludedPermissionSets = "LTPS L3"; }
permissionset 50012 "LTPS L3" { IncludedPermissionSets = "LTPS L4"; }
permissionset 50013 "LTPS L4" { IncludedPermissionSets = "LTPS L5"; }
permissionset 50014 "LTPS L5" { IncludedPermissionSets = "LTPS L6"; }
permissionset 50015 "LTPS L6" { IncludedPermissionSets = "LTPS L7"; }
permissionset 50016 "LTPS L7" { }
codeunit 50000 "T" { Subtype = Test; TestPermissions = Disabled;
  local procedure Call(Role: Text; Scope: Integer; Depth: Integer): Text
  var H: DotNet NavUserAccountHelper; Arr: DotNet NavPermissionSetRelationArray; N: Guid; S: Text; I: Integer;
      Rel: DotNet NavPermissionSetRelation;
  begin
    Arr := H.GetPermissionSetRelations(Role, N, Scope, Depth);
    S := 'n=' + Format(Arr.Length);
    for I := 0 to Arr.Length - 1 do begin
      Rel := Arr.GetValue(I); S += '|' + Rel.RoleId + '>' + Rel.RelatedRoleId;
    end;
    exit(S);
  end;
  [Test] procedure ScopeWithEmptyRoleRefuses() begin Call('', 2, 0); end;
  [Test] procedure ScopeWithNegativeDepthRefuses() begin Call('LTPS ROOT', 2, -1); end;
  [Test] procedure ScopeOrdinalThreeRefuses() begin Call('LTPS ROOT', 3, 0); end;
  [Test] procedure ScopeDepthOneRefuses() begin Call('LTPS ROOT', 2, 1); end;
  [Test] procedure ScopeAbsentRoleRefuses() begin Call('LTPS NOSUCH', 2, 0); end;
  [Test] procedure ScopeNonNilAppRefuses() var H: DotNet NavUserAccountHelper; Arr: DotNet NavPermissionSetRelationArray; A: Guid;
  begin
    Evaluate(A, '22222222-2222-2222-2222-222222222222');
    Arr := H.GetPermissionSetRelations('LTPS ROOT', A, 2, 0);
  end;
  [Test] procedure DepthFourServed() var S: Text;
  begin
    S := Call('LTPS L1', 0, 4);
    if S <> 'n=5|LTPS L1>LTPS L2|LTPS L2>LTPS L3|LTPS L3>LTPS L4|LTPS L4>LTPS L5|LTPS L5>LTPS L6' then Error('%1', S);
  end;
  [Test] procedure DepthFiveServed() var S: Text;
  begin
    S := Call('LTPS L1', 0, 5);
    if S <> 'n=6|LTPS L1>LTPS L2|LTPS L2>LTPS L3|LTPS L3>LTPS L4|LTPS L4>LTPS L5|LTPS L5>LTPS L6|LTPS L6>LTPS L7' then Error('%1', S);
  end;
  [Test] procedure DepthSixAndLargeServed() var S: Text;
  begin
    S := Call('LTPS L1', 0, 6);
    if S <> 'n=6|LTPS L1>LTPS L2|LTPS L2>LTPS L3|LTPS L3>LTPS L4|LTPS L4>LTPS L5|LTPS L5>LTPS L6|LTPS L6>LTPS L7' then Error('%1', S);
    S := Call('LTPS L1', 0, 2147483647);
    if S <> 'n=6|LTPS L1>LTPS L2|LTPS L2>LTPS L3|LTPS L3>LTPS L4|LTPS L4>LTPS L5|LTPS L5>LTPS L6|LTPS L6>LTPS L7' then Error('%1', S);
  end;
  [Test] procedure TenantDepthFiveServed() var N: Guid; R: Record "Tenant Permission Set Rel."; S: Text; I: Integer;
  begin
    for I := 1 to 6 do begin
      R.Init();
      R."Role ID" := CopyStr('LTPS TL' + Format(I), 1, 30);
      R."Related App ID" := N;
      R."Related Role ID" := CopyStr('LTPS TL' + Format(I + 1), 1, 30);
      R."Related Scope" := 1;
      R.Type := 0;
      R.Insert();
    end;
    S := Call('LTPS TL1', 1, 5);
    if S <> 'n=6|LTPS TL1>LTPS TL2|LTPS TL2>LTPS TL3|LTPS TL3>LTPS TL4|LTPS TL4>LTPS TL5|LTPS TL5>LTPS TL6|LTPS TL6>LTPS TL7' then Error('%1', S);
  end;
  [Test] procedure TenantBadRelatedScopeRefuses() var N: Guid; R: Record "Tenant Permission Set Rel.";
  begin
    R."Role ID" := 'LTPS BAD'; R."Related App ID" := N; R."Related Role ID" := 'LTPS A'; R."Related Scope" := 2; R.Type := 0; R.Insert();
    Call('LTPS BAD', 1, 1);
  end;
  [Test] procedure TenantBadTypeRefuses() var N: Guid; R: Record "Tenant Permission Set Rel.";
  begin
    R."Role ID" := 'LTPS BAD'; R."Related App ID" := N; R."Related Role ID" := 'LTPS A'; R."Related Scope" := 1; R.Type := 2; R.Insert();
    Call('LTPS BAD', 1, 1);
  end;
  [Test] procedure TenantSharedUnmeasuredPrefixRefuses() var N: Guid; R: Record "Tenant Permission Set Rel.";
  begin
    R."Role ID" := 'LTPS PAR'; R."Related App ID" := N; R."Related Role ID" := 'LTPS B@A'; R."Related Scope" := 1; R.Type := 0; R.Insert();
    R.Init();
    R."Role ID" := 'LTPS PAR'; R."Related App ID" := N; R."Related Role ID" := 'LTPS B@B'; R."Related Scope" := 1; R.Type := 0; R.Insert();
    Call('LTPS PAR', 1, 1);
  end;
  [Test] procedure TenantNullSystemRowRefuses() var N: Guid; R: Record "Tenant Permission Set Rel."; Seen: Codeunit "Rel Insert Seen";
  begin
    Seen.Reset();
    R."Role ID" := 'LTPS NS'; R."Related App ID" := N; R."Related Role ID" := 'LTPS A'; R."Related Scope" := 0; R.Type := 0;
    asserterror R.Insert();
    if GetLastErrorCode <> 'DB:Ok' then Error('code %1', GetLastErrorCode);
    if GetLastErrorText <> 'The field ''App ID'' cannot be empty for permission sets of scope ''System''.' then Error('text %1', GetLastErrorText);
    if Seen.Count() <> 1 then Error('before events %1', Seen.Count());
  end;
  [Test] procedure TenantNullSystemRowOtherShapes() var N: Guid; R: Record "Tenant Permission Set Rel."; T: Record "Tenant Permission Set Rel." temporary;
  begin
    R."Role ID" := 'LTPS NO'; R."Related App ID" := N; R."Related Scope" := 0; R.Type := 0;
    R."Related Role ID" := 'SUPER'; R.Insert();
    R."Related Role ID" := 'SECURITY'; R.Insert();
    R."Related Role ID" := 'LTPS B'; R.Type := 1; R.Insert();
    T := R; T.Type := 0; T.Insert();
    R."Related Role ID" := 'LTPS C'; R.Type := 0; if not R.Insert() then Error('result');
    GlobalLanguage(1031);
    R."Related Role ID" := 'LTPS A'; R.Type := 0; R.Insert();
  end;
  [Test] procedure TenantNullSystemRowWalkRefuses() var N: Guid; R: Record "Tenant Permission Set Rel.";
  begin
    R."Role ID" := 'LTPS NW'; R."Related App ID" := N; R."Related Role ID" := 'LTPS A'; R."Related Scope" := 0; R.Type := 1; R.Insert();
    Call('LTPS NW', 1, 1);
  end;
  [Test] procedure TenantEqualNamesBothTenantServed() var N: Guid; R: Record "Tenant Permission Set Rel."; S: Text; O: Guid;
  begin
    Evaluate(O, '22222222-2222-2222-2222-222222222222');
    R."Role ID" := 'LTPS EQROOT'; R."Related App ID" := N; R."Related Role ID" := 'LTPS EQ'; R."Related Scope" := 1; R.Type := 0; R.Insert();
    R.Init();
    R."Role ID" := 'LTPS EQROOT'; R."Related App ID" := O; R."Related Role ID" := 'LTPS EQ'; R."Related Scope" := 1; R.Type := 0; R.Insert();
    S := Call('LTPS EQROOT', 1, 0);
    if S <> 'n=2|LTPS EQROOT>LTPS EQ|LTPS EQROOT>LTPS EQ' then Error('%1', S);
  end;
}
codeunit 50098 "Rel Insert Seen" { SingleInstance = true;
  var N: Integer;
  [EventSubscriber(ObjectType::Table, Database::"Tenant Permission Set Rel.", 'OnBeforeInsertEvent', '', false, false)]
  local procedure Before() begin N += 1; end;
  procedure Count(): Integer begin exit(N); end;
  procedure Reset() begin N := 0; end;
}"#;

#[test]
fn get_permission_set_relations_refuses_the_unmeasured_argument_and_row_shapes() {
    let o = outcomes(REFUSAL_SOURCE);
    assert!(
        not_run(&o, "ScopeWithEmptyRoleRefuses").contains("empty Role ID"),
        "{:?}",
        o
    );
    assert!(
        not_run(&o, "ScopeWithNegativeDepthRefuses").contains("negative maxLevel"),
        "{:?}",
        o
    );
    let why = not_run(&o, "ScopeOrdinalThreeRefuses");
    assert!(why.contains("scope 3 at maxLevel 0"), "{why}");
    let why = not_run(&o, "ScopeDepthOneRefuses");
    assert!(why.contains("scope 2 at maxLevel 1"), "{why}");
    let why = not_run(&o, "ScopeAbsentRoleRefuses");
    assert!(why.contains("absent Role ID"), "{why}");
    let why = not_run(&o, "ScopeNonNilAppRefuses");
    assert!(why.contains("non-null App ID"), "{why}");
    for t in [
        "DepthFourServed",
        "DepthFiveServed",
        "DepthSixAndLargeServed",
        "TenantDepthFiveServed",
        "TenantEqualNamesBothTenantServed",
    ] {
        passes(&o, t);
    }
    passes(&o, "TenantNullSystemRowRefuses");
    // Not this error on BC (SUPER, SECURITY: another text, al-runner issue 10493) or not measured: the insert is accepted.
    passes(&o, "TenantNullSystemRowOtherShapes");
    let why = not_run(&o, "TenantNullSystemRowWalkRefuses");
    assert!(why.contains("Related Scope System and no Related App ID"), "{why}");
    assert!(
        not_run(&o, "TenantBadRelatedScopeRefuses").contains("Related Scope 2"),
        "{:?}",
        o
    );
    assert!(not_run(&o, "TenantBadTypeRefuses").contains("Type 2"), "{:?}", o);
    assert!(
        not_run(&o, "TenantSharedUnmeasuredPrefixRefuses").contains("sort position was not measured"),
        "{:?}",
        o
    );
}

// The member answers the same under a mock session only when its sets grant everything (None, as `SUPER` does). A mock that
// assigns a set lacking the metadata and tenant grants leaves a restricted session, whose result the probe did not measure:
// the member refuses (review of PR 10443, HIGH 6).
const RESTRICTED_MOCK_SOURCE: &str = r#"dotnet { assembly("Microsoft.Dynamics.Nav.NavUserAccount") {
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavUserAccountHelper"; "NavUserAccountHelper") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation"; "NavPermissionSetRelation") { }
    type("Microsoft.Dynamics.Nav.NavUserAccount.NavPermissionSetRelation[]"; "NavPermissionSetRelationArray") { } }
    assembly("Microsoft.Dynamics.Nav.PermissionTestHelper") {
      type("Microsoft.Dynamics.Nav.Runtime.PermissionTestHelper"; "PermissionTestHelper") { } } }
permissionset 50001 "LTPS ROOT" { IncludedPermissionSets = "LTPS A"; }
permissionset 50002 "LTPS A" { }
codeunit 131006 "Permissions Mock" { SingleInstance = true;
  var P: DotNet PermissionTestHelper; Started: Boolean;
  procedure Start() begin P := P.PermissionTestHelper(); Started := true; end;
  procedure SetLimited(RoleID: Code[30]) begin if not Started then exit; P.Clear(); P.AddEffectivePermissionSet(RoleID); end;
  procedure Stop() begin if not Started then exit; Started := false; P.Dispose(); end; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure RefusesUnderARestrictedSession()
  var H: DotNet NavUserAccountHelper; Arr: DotNet NavPermissionSetRelationArray; N: Guid; Mock: Codeunit "Permissions Mock";
  begin
    Mock.Start();
    Mock.SetLimited('LTPS ROOT');
    Arr := H.GetPermissionSetRelations('LTPS ROOT', N, 0, 0);
    Mock.Stop();
    if Arr.Length <> 0 then Error('served');
  end;
}"#;

#[test]
fn get_permission_set_relations_refuses_a_restricted_mock_session() {
    let why = not_run(&outcomes(RESTRICTED_MOCK_SOURCE), "RefusesUnderARestrictedSession");
    assert!(why.contains("restricted"), "{why}");
}

// Page Control Field reports a Visible, Enabled or Editable expression as text: a page variable as p<id>p<id><Name>, a source
// table field as its name (quoted only when it needs quotes), with `not`, `and` and a comparison with a number written out
// (corpus:"LT P132 Ctl Tests"/P132_VisibleExpressions, corpus:"LT P132 Ctl Tests"/P132_EnabledEditableExpressions, corpus:"LT P132 Ctl Tests"/P132_GroupWithVisibleExpression, corpus:"LT P132 Ctl Tests"/ReadRvControl, corpus:"LT P132 Ctl Tests"/P132_RV_RecFieldExpressions, AL Runner issue 5786). Other expression shapes are not pinned.
#[test]
fn page_control_field_reports_expressions_as_bc_writes_them() {
    let src = r#"table 50001 "Line" { fields { field(1; "No."; Integer) { } field(2; "Allow Edit"; Boolean) { } field(3; Flag; Boolean) { } field(4; Quantity; Decimal) { } } keys { key(PK; "No.") { } } }
page 50002 "Lines" { PageType = List; SourceTable = "Line"; layout { area(Content) { repeater(R) {
    field(A; Rec.Quantity) { Editable = Rec."Allow Edit"; Visible = false; }
    field(B; Rec.Quantity) { Editable = not Rec."Allow Edit"; }
    field(C; Rec.Quantity) { Editable = Rec.Quantity > 0; Enabled = Rec.Flag; }
    field(D; Rec.Quantity) { Editable = Rec.Flag and EditAllowed; Visible = not ShowIt; }
    field(E; Rec.Quantity) { Visible = ShowIt and Rec.Flag; }
    field(F; Rec.Quantity) { Editable = Rec.Flag or ShowIt; } } } }
  var EditAllowed: Boolean; ShowIt: Boolean; }
codeunit 50000 "T" { Subtype = Test;
  local procedure Row(Name: Text; var P: Record "Page Control Field") begin P.SetRange(PageNo, 50002); P.SetRange(ControlName, Name); P.FindFirst(); end;
  [Test] procedure Pinned() var P: Record "Page Control Field"; begin
    Row('A', P); if (P.Editable <> '"Allow Edit"') or (P.Visible <> 'false') or (P.Enabled <> 'true') then Error('A %1 %2 %3', P.Editable, P.Visible, P.Enabled);
    Row('B', P); if P.Editable <> 'not "Allow Edit"' then Error('B %1', P.Editable);
    Row('C', P); if (P.Editable <> 'Quantity > 0') or (P.Enabled <> 'Flag') then Error('C %1 %2', P.Editable, P.Enabled);
    Row('D', P); if (P.Editable <> 'Flag and p50002p50002EditAllowed') or (P.Visible <> 'not p50002p50002ShowIt') then Error('D %1 %2', P.Editable, P.Visible);
    Row('E', P); if P.Visible <> 'p50002p50002ShowIt and Flag' then Error('E %1', P.Visible); end;
  [Test] procedure NotPinned() var P: Record "Page Control Field"; begin Row('F', P); if P.Editable = '' then; end;
  [Test] procedure WalkInKeyOrder() var P: Record "Page Control Field"; N: Integer; begin P.SetRange(PageNo, 50002); P.FindSet(); repeat N += 1; until P.Next() = 0; if N <> 6 then Error('%1', N); end;
  [Test] procedure WalkInKeyOrderReadsExpression() var P: Record "Page Control Field"; begin P.SetRange(PageNo, 50002); P.FindSet(); repeat if P.Editable = '' then; until P.Next() = 0; end;
  [Test] procedure WalkBySequence() var P: Record "Page Control Field"; N: Integer; begin P.SetRange(PageNo, 50002); P.SetCurrentKey(Sequence); P.FindSet();
    repeat N += 1; until P.Next() = 0; if N <> 6 then Error('%1', N); end; }"#;
    let o = outcomes(src);
    passes(&o, "Pinned");
    not_run(&o, "NotPinned");
    // The rows of one page come in ControlId order, an id the compiler derives (corpus:"Test Page Control Fld PageExt"/QZ_PageExtMoves_PageControlFieldRows):
    // a walk in key order over two controls of a page is not pinned and stays as it was before (a baseline case walks so), but
    // the expression columns of its rows are refused; one in Sequence order is pinned
    // (corpus:"Probe Relations Sequence"/PageControlField_Sequence_FollowsDeclarationOrderFromZero).
    passes(&o, "WalkInKeyOrder");
    assert!(not_run(&o, "WalkInKeyOrderReadsExpression").contains("ControlId"));
    passes(&o, "WalkBySequence");
}

// The row of a control bound to an expression shape of al-runner issue 7442 is served when a read picks it alone
// (corpus:"PG PcfExpr Tests"/Card_NotAndComparisonControls_Rows, corpus:"PG PcfExpr Tests"/Card_ArithmeticAndTextControls_Rows), but BC lists a page's rows in ControlId order, which the runtime
// does not follow (corpus:"PG PcfExpr Tests"/FilterOnFieldNoZero_PageWithExpressionControls_ControlNames): a walk in key order over two controls of the page may count the rows and read FieldNo, and a read
// of the ControlName, SourceExpression or Sequence of such a row is refused. A field-bound row keeps its name in that walk
// (corpus:"Test Page Control Fld PageExt"/Record_PageControlField_PageExtensionControls_AreMergedWithTheBasePages).
#[test]
fn a_walk_in_key_order_refuses_the_name_of_an_expression_shape_row() {
    let src = r#"table 50001 "Line" { fields { field(1; "No."; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; "No.") { } } }
page 50002 "Lines" { PageType = List; SourceTable = "Line"; layout { area(Content) { repeater(R) {
    field(Compare; Rec.Qty > 0) { }
    field(Negate; -Rec.Qty) { } } } } }
page 50003 "Plain" { PageType = List; SourceTable = "Line"; layout { area(Content) { repeater(R) {
    field(NoCtl; Rec."No.") { }
    field(QtyCtl; Rec.Qty) { } } } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Alone() var P: Record "Page Control Field"; begin P.SetRange(PageNo, 50002); P.SetRange(ControlName, 'Negate'); P.FindFirst();
    if (P.SourceExpression <> '-Rec.Qty') or (P.FieldNo <> 0) or (P.Sequence <> 1) then Error('%1 %2 %3', P.SourceExpression, P.FieldNo, P.Sequence); end;
  [Test] procedure WalkCounts() var P: Record "Page Control Field"; N: Integer; begin P.SetRange(PageNo, 50002); P.FindSet();
    repeat N += 1; if P.FieldNo <> 0 then Error('%1', P.FieldNo); until P.Next() = 0; if N <> 2 then Error('%1', N); end;
  [Test] procedure WalkReadsName() var P: Record "Page Control Field"; Names: Text; begin P.SetRange(PageNo, 50002); P.FindSet();
    repeat Names += P.ControlName; until P.Next() = 0; end;
  [Test] procedure WalkReadsSource() var P: Record "Page Control Field"; Names: Text; begin P.SetRange(PageNo, 50002); P.FindSet();
    repeat Names += P.SourceExpression; until P.Next() = 0; end;
  [Test] procedure WalkFieldRows() var P: Record "Page Control Field"; Names: Text; begin P.SetRange(PageNo, 50003); P.FindSet();
    repeat Names += P.ControlName + ' '; until P.Next() = 0; if StrLen(Names) <> 13 then Error(Names); end; }"#;
    let o = outcomes(src);
    passes(&o, "Alone");
    passes(&o, "WalkCounts");
    assert!(not_run(&o, "WalkReadsName").contains("ControlId"));
    assert!(not_run(&o, "WalkReadsSource").contains("ControlId"));
    passes(&o, "WalkFieldRows");
}

// al-runner issue 5842 (the reporter's run on real BC 29.0.54011.55407, 2/2 tests): the row of a control bound to an element
// of a page array (`Costs[1]`) has no source field and reports the expression as written; the other rows of the page are
// served beside it. Pinned by corpus:"LT SC Control Field Arr Tests" (also run below). A call expression is not pinned and stays refused.
#[test]
fn page_control_field_serves_the_row_of_an_array_element_control() {
    let o = outcomes(
        r#"table 50100 "Repro Cost Line 50100"
{
    fields { field(1; "Entry No."; Integer) { } field(2; Quantity; Decimal) { } }
    keys { key(PK; "Entry No.") { } }
}
page 50101 "Repro Cost Line List 50101"
{
    PageType = List;
    SourceTable = "Repro Cost Line 50100";
    layout { area(Content) { repeater(Lines) {
        field("Entry No."; Rec."Entry No.") { }
        field(HiddenQuantity; Rec.Quantity) { Visible = false; }
        field(CostOne; Costs[1]) { Caption = 'Cost 1'; Editable = false; }
    } } }
    var Costs: array[2] of Decimal;
}
page 50103 "Repro Cost Line List 50103"
{
    PageType = List;
    SourceTable = "Repro Cost Line 50100";
    layout { area(Content) { repeater(Lines) {
        field(CostText; Format(Costs[1])) { }
    } } }
    var Costs: array[2] of Decimal;
}
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure HiddenControlReportsVisibleFalse() var P: Record "Page Control Field"; IsVisible: Boolean; begin
    P.SetRange(PageNo, Page::"Repro Cost Line List 50101");
    P.SetRange(ControlName, 'HiddenQuantity');
    if not P.FindFirst() then Error('no row');
    if not Evaluate(IsVisible, P.Visible) then Error('not a Boolean: %1', P.Visible);
    if IsVisible then Error('visible %1', P.Visible); end;
  [Test] procedure ArrayElementControlRow() var P: Record "Page Control Field"; Actual: Text; Expected: Text; begin
    P.SetRange(PageNo, Page::"Repro Cost Line List 50101");
    P.SetRange(ControlName, 'CostOne');
    if not P.FindFirst() then Error('no row');
    Actual := StrSubstNo('TableNo=%1 FieldNo=%2 Enabled=[%3] Editable=[%4] Visible=[%5] SourceExpression=[%6] OptionString=[%7] Sequence=%8',
        P.TableNo, P.FieldNo, P.Enabled, P.Editable, P.Visible, P.SourceExpression, P.OptionString, P.Sequence);
    Expected := 'TableNo=50100 FieldNo=0 Enabled=[true] Editable=[false] Visible=[true] SourceExpression=[Costs[1]] OptionString=[] Sequence=2';
    if Actual <> Expected then Error('Expected %1, got %2', Expected, Actual); end;
  [Test] procedure OtherExpressionRefused() var P: Record "Page Control Field"; begin
    P.SetRange(PageNo, Page::"Repro Cost Line List 50103");
    P.FindFirst();
    if P.SourceExpression = '' then; end;
  [Test] procedure OtherExpressionRowIsServed() var P: Record "Page Control Field"; begin
    P.SetRange(PageNo, Page::"Repro Cost Line List 50103");
    P.FindFirst();
    if (P.ControlName <> 'CostText') or (P.FieldNo <> 0) or (P.Sequence <> 0) then Error('row %1 %2 %3', P.ControlName, P.FieldNo, P.Sequence); end; }"#,
    );
    passes(&o, "HiddenControlReportsVisibleFalse");
    passes(&o, "ArrayElementControlRow");
    passes(&o, "OtherExpressionRowIsServed");
    let why = not_run(&o, "OtherExpressionRefused");
    assert!(why.contains("SourceExpression"), "{why}");
}

// al-runner issue 6284: the row of a control bound to a built-in call (`field(companyName; CompanyName)`) is served with
// FieldNo 0, so a walk over the page's controls or a filter on FieldNo finds the two table-bound controls
// (corpus:"LT WB PX Tests"/FieldNumbersOfAnApiPageWithABuiltInControl, corpus:"LT WB PX Tests"/FilterToTableBoundControlsOnly, corpus branch al-runtime-rs-staging-wb at a07787b2, not yet on master).
// What BC stores in SourceExpression for a call is not pinned: a read of it is refused, as is an undeclared Editable.
#[test]
fn page_control_field_serves_the_row_of_a_control_bound_to_a_built_in_call() {
    let o = outcomes(
        r#"table 50100 "PX Entry" { fields { field(1; "No."; Code[20]) { } field(2; Amount; Decimal) { } } keys { key(PK; "No.") { Clustered = true; } } }
page 50100 "PX Entries API"
{
    PageType = API; APIPublisher = 'repro'; APIGroup = 'repro'; APIVersion = 'v1.0'; EntityName = 'entry'; EntitySetName = 'entries';
    SourceTable = "PX Entry"; DelayedInsert = true;
    layout { area(Content) { repeater(Lines) {
        field(number; Rec."No.") { }
        field(amount; Rec.Amount) { }
        field(companyName; CompanyName) { }
    } } }
}
codeunit 50101 "T" { Subtype = Test;
  [Test] procedure FieldNumbersOfAnApiPageWithABuiltInControl() var PageControlField: Record "Page Control Field"; Bound: Integer; begin
    PageControlField.SetRange(PageNo, Page::"PX Entries API");
    PageControlField.FindSet();
    repeat
        if PageControlField.FieldNo <> 0 then
            Bound += 1;
    until PageControlField.Next() = 0;
    if Bound <> 2 then
        Error('got %1', Bound); end;
  [Test] procedure FilterToTableBoundControlsOnly() var PageControlField: Record "Page Control Field"; begin
    PageControlField.SetRange(PageNo, Page::"PX Entries API");
    PageControlField.SetFilter(FieldNo, '<>0');
    if PageControlField.Count() <> 2 then
        Error('got %1', PageControlField.Count()); end;
  [Test] procedure SourceExpressionOfTheCallIsRefused() var P: Record "Page Control Field"; begin
    P.SetRange(PageNo, Page::"PX Entries API");
    P.SetRange(ControlName, 'companyName');
    P.FindFirst();
    if P.SourceExpression = '' then; end;
  [Test] procedure EditableOfTheCallIsRefused() var P: Record "Page Control Field"; begin
    P.SetRange(PageNo, Page::"PX Entries API");
    P.SetRange(ControlName, 'companyName');
    P.FindFirst();
    if P.Editable = '' then; end; }"#,
    );
    passes(&o, "FieldNumbersOfAnApiPageWithABuiltInControl");
    passes(&o, "FilterToTableBoundControlsOnly");
    for t in ["SourceExpressionOfTheCallIsRefused", "EditableOfTheCallIsRefused"] {
        let why = not_run(&o, t);
        assert!(why.contains("not pinned"), "{t}: {why}");
    }
}

// al-runner issue 6368: the rows of controls bound to a procedure call (a source-table method `Rec.DisplayCode()`, a codeunit
// variable's method with and without an argument) and to a built-in call with an argument list: FieldNo 0, Editable False,
// SourceExpression the call as written with `Rec.` kept; a field control drops `Rec.` (corpus:"LT X3 PCF Call Controls"/ApiPage_CallControlRows,
// corpus:"LT X3 PCF Call Controls"/ApiPage_FilterToTableBoundControls, corpus PR 874, branch al-runtime-rs-staging-x3 at 83d0857d, not yet on master). A call written with a space or a
// single quote, and a bare name such as `CompanyName`, still refuse SourceExpression and Editable (how BC writes them is not pinned).
#[test]
fn page_control_field_serves_rows_of_controls_bound_to_procedure_calls() {
    let o = outcomes(
        r#"table 50100 "PX Entry" { fields { field(1; "No."; Code[20]) { } field(2; Kind; Option) { OptionMembers = Sale,Purchase; } } keys { key(PK; "No.") { Clustered = true; } }
  procedure DisplayCode(): Code[20] begin exit("No."); end; }
codeunit 50102 "PX Names" { procedure NameOf(No: Code[20]): Text begin exit('Name ' + No); end; procedure Fixed(): Text begin exit('Fixed'); end; }
page 50100 "PX Entries API"
{
    PageType = API; APIPublisher = 'repro'; APIGroup = 'repro'; APIVersion = 'v1.0'; EntityName = 'entry'; EntitySetName = 'entries';
    SourceTable = "PX Entry"; DelayedInsert = true;
    layout { area(Content) { repeater(Lines) {
        field(number; Rec."No.") { }
        field(kindText; Format(Rec.Kind)) { }
        field(displayCode; Rec.DisplayCode()) { }
        field(name; Names.NameOf(Rec."No.")) { }
        field(fixedName; Names.Fixed()) { }
        field(spaced; Names.NameOf(Rec."No." )) { }
    } } }
    var Names: Codeunit "PX Names";
}
codeunit 50101 "T" { Subtype = Test;
  local procedure Row(ControlName: Text): Text var P: Record "Page Control Field"; begin
    P.SetRange(PageNo, Page::"PX Entries API");
    P.SetRange(ControlName, ControlName);
    P.FindFirst();
    exit(StrSubstNo('%1|%2|%3|%4|%5|%6|%7', P.TableNo, P.FieldNo, P.Enabled, P.Editable, P.Visible, P.SourceExpression, P.OptionString)); end;
  [Test] procedure FieldNumbers() var P: Record "Page Control Field"; Bound: Integer; begin
    P.SetRange(PageNo, Page::"PX Entries API");
    P.FindSet();
    repeat
        if P.FieldNo <> 0 then
            Bound += 1;
    until P.Next() = 0;
    if Bound <> 1 then
        Error('got %1', Bound);
    P.SetRange(FieldNo, 0);
    if P.Count() <> 5 then
        Error('zero %1', P.Count()); end;
  [Test] procedure CallRows() begin
    if Row('kindText') <> '50100|0|true|False|true|Format(Rec.Kind)|' then Error(Row('kindText'));
    if Row('displayCode') <> '50100|0|true|False|true|Rec.DisplayCode()|' then Error(Row('displayCode'));
    if Row('name') <> '50100|0|true|False|true|Names.NameOf(Rec."No.")|' then Error(Row('name'));
    if Row('fixedName') <> '50100|0|true|False|true|Names.Fixed()|' then Error(Row('fixedName')); end;
  [Test] procedure SpacedCallSourceExpressionIsRefused() begin
    if Row('spaced') = '' then; end; }"#,
    );
    passes(&o, "FieldNumbers");
    passes(&o, "CallRows");
    let why = not_run(&o, "SpacedCallSourceExpressionIsRefused");
    assert!(why.contains("not pinned"), "{why}");
}

// The corpus writer's probe of al-runner issue 5842 (corpus branch al-runtime-rs-staging-pub-sc @2150ff97, green on BC 27.5, 28.5
// and 29.0), a copy in fixtures/outside-sc with a stand-in for the Assert codeunit, until the corpus bump lands.
#[test]
fn page_control_field_array_source_probe_passes() {
    let src = format!(
        "{}\n{}",
        include_str!("fixtures/outside-sc/TestPageControlFieldArraySource.al")
            .replace("codeunit 89002 \"LT SC Control Field Arr Tests\"", "codeunit 89002 T"),
        include_str!("fixtures/outside-sc/Assert.al")
    );
    let o = outcomes(&src);
    assert_eq!(o.len(), 5, "{o:?}");
    for (n, _) in &o {
        passes(&o, n);
    }
}

/// A `Get` of a Field row builds the rows of that one key with the code of the full listing instead of listing every
/// field of every table (the conference demo: one FieldCaption listed 44,400 rows). The answer must be the listing's for
/// every key: normal, FlowField, FlowFilter, enum, relation and obsolete fields, a tableextension's fields, the
/// platform tables (compiled and not), the rowversion and user-name system rows, and keys the listing lacks.
#[test]
fn field_get_by_key_matches_the_listing() {
    let src = r#"enum 50010 "Kind" { value(0; A) { } value(1; B) { } }
table 50001 "Other" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { Clustered = true; } } }
table 50002 "Probe" { DataClassification = CustomerContent;
  fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { Caption = 'The Name'; }
    field(3; Total; Decimal) { FieldClass = FlowField; CalcFormula = count("Other"); }
    field(4; DateFilter; Date) { FieldClass = FlowFilter; }
    field(5; Kind; Enum "Kind") { } field(6; Rel; Code[20]) { TableRelation = "Other"; }
    field(7; Old; Integer) { ObsoleteState = Pending; ObsoleteReason = 'old'; }
    field(8; Gone; Integer) { ObsoleteState = Moved; ObsoleteReason = 'moved'; }
    field(9; Opt; Option) { OptionMembers = X,Y,Z; } field(10; Bad; Code[20]) { TableRelation = if (Kind = const(A)) "Other"; } }
  keys { key(PK; Id, Name) { Clustered = true; } } }
tableextension 50003 "Probe Ext" extends "Probe" { fields { field(50000; Extra; Text[50]) { } modify(Rel) { TableRelation = "Other"; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Caption() var F: Record "Field"; begin F.Get(50002, 2); if F."Field Caption" <> 'The Name' then Error('c'); end; }"#;
    let extra = [
        (50002, 99),
        (50002, 8),
        (50002, 0),
        (49999, 1),
        (-1, 1),
        (50002, 2_000_000_005),
        (2_000_000_006, 1),
    ];
    for (roots, bc) in [
        (al_sema::check::Roots::default(), "27.5.0.0"),
        (al_sema::check::Roots::default(), "29.0.0.0"),
        (
            al_sema::check::Roots {
                eager: true,
                ..Default::default()
            },
            "27.5.0.0",
        ),
    ] {
        let (engine, _) = engine_over("main", src, None, roots, bc);
        let pairs = al_vm::field_get_by_key_pairs(&engine, &extra).expect("the Field table is listed");
        assert!(pairs.len() > 100, "{bc}: only {} keys", pairs.len());
        let differences: Vec<String> = pairs
            .iter()
            .filter_map(|(pk, by_listing, by_key)| {
                let (a, b) = (format!("{by_listing:?}"), format!("{by_key:?}"));
                (a != b).then(|| format!("{pk:?}: listing {a}, by key {b}"))
            })
            .collect();
        assert!(
            differences.is_empty(),
            "{bc}: {} differences: {:#?}",
            differences.len(),
            &differences[..differences.len().min(5)]
        );
    }
    passes(&outcomes(src), "Caption");
}

/// "Page Metadata".SourceTableView of a page whose view is `where(<Date field> = filter(<> ''))` is returned and names the
/// field (testpage/CdTestPageLeads.al:890 SH_SourceTableView_DateFilterBlank_PageMetadata).
#[test]
fn a_not_blank_date_view_is_in_page_metadata() {
    let o = outcomes(
        r#"table 50001 "Entry" { fields { field(1; "No."; Integer) { } field(2; "Starting Date"; Date) { } } keys { key(PK; "No.") { Clustered = true; } } }
page 50002 "Dated" { PageType = List; SourceTable = Entry; SourceTableView = where("Starting Date" = filter(<> ''));
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } } } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure NotBlank() var M: Record "Page Metadata"; begin
    M.Get(50002); if M.SourceTableView <> 'WHERE(Field2=FILTER(<>''''))' then Error('view %1', M.SourceTableView); end; }"#,
    );
    passes(&o, "NotBlank");
}

/// "Page Metadata".SourceTableView of a Date field filtered blank, `filter('')` or `filter(0D)`, reads `FILTER('')`, and
/// `const(0D)` reads the blank date as `CONST(0001-01-01T00:00:00.0000000)`
/// (testpage/CdTestPageLeads.al:890 SH_SourceTableView_DateFilterBlank_PageMetadata).
#[test]
fn a_blank_date_view_is_in_page_metadata() {
    let o = outcomes(
        r#"table 50001 "Entry" { fields { field(1; "No."; Integer) { } field(2; "Starting Date"; Date) { } } keys { key(PK; "No.") { Clustered = true; } } }
page 50002 "Blank" { PageType = List; SourceTable = Entry; SourceTableView = where("Starting Date" = filter(''));
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } } } } }
page 50003 "Zero" { PageType = List; SourceTable = Entry; SourceTableView = where("Starting Date" = filter(0D));
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } } } } }
page 50004 "Const" { PageType = List; SourceTable = Entry; SourceTableView = where("Starting Date" = const(0D));
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } } } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Blank() var M: Record "Page Metadata"; begin
    M.Get(50002); if M.SourceTableView <> 'WHERE(Field2=FILTER(''''))' then Error('view %1', M.SourceTableView);
    M.Get(50003); if M.SourceTableView <> 'WHERE(Field2=FILTER(''''))' then Error('view %1', M.SourceTableView);
    M.Get(50004); if M.SourceTableView <> 'WHERE(Field2=CONST(0001-01-01T00:00:00.0000000))' then Error('view %1', M.SourceTableView); end; }"#,
    );
    passes(&o, "Blank");
}

/// "Page Metadata".SourceTableView of a page whose view is `where(<Decimal field> = const(0))` is returned and names the field
/// (al-runner issue 6030; corpus:"LT CD TestPage Leads" TD_SourceTableView_Const_Decimal). A fractional value
/// is not built yet and refused.
#[test]
fn a_decimal_const_view_is_in_page_metadata() {
    let o = outcomes(
        r#"table 50001 "Entry" { fields { field(1; "No."; Integer) { } field(5; "Output Qty"; Decimal) { } } keys { key(PK; "No.") { Clustered = true; } } }
page 50002 "Zero" { PageType = List; SourceTable = Entry; SourceTableView = where("Output Qty" = const(0));
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } } } } }
page 50003 "Half" { PageType = List; SourceTable = Entry; SourceTableView = where("Output Qty" = const(1.5));
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { } } } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Zero() var M: Record "Page Metadata"; begin
    M.Get(50002); if M.SourceTableView <> 'WHERE(Field5=CONST(0))' then Error('view %1', M.SourceTableView); end;
  [Test] procedure Half() var M: Record "Page Metadata"; begin
    M.Get(50003); if M.SourceTableView = '' then Error('empty'); end; }"#,
    );
    passes(&o, "Zero");
    assert!(not_run(&o, "Half").contains("SourceTableView"), "{o:?}");
}

/// order(ascending) adds nothing, a Code const reads without its quotes and a Decimal `filter(> 0)` reads `FILTER(>0)`
/// (corpus:"LT AW Page Meta Tests"/PageMetadata_SourceTableView_SortingOrderTwoConditions PageMetadata_SourceTableView_SortingOrderTwoConditions).
#[test]
fn ascending_code_const_and_decimal_greater_filter_are_in_page_metadata() {
    let o = outcomes(
        r#"table 50001 "Src" { fields { field(1; Id; Integer) { } field(2; Code; Code[20]) { } field(3; Amount; Decimal) { } field(4; Status; Option) { OptionMembers = Open,Released,Closed; } } keys { key(PK; Id) { } key(K2; Code, Amount) { } key(K3; Amount) { } } }
page 50002 "Asc" { PageType = List; SourceTable = Src; SourceTableView = sorting(Code, Amount) order(ascending) where(Id = filter(1 .. 10), Code = const('A'));
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } } } }
page 50003 "Desc" { PageType = List; SourceTable = Src; SourceTableView = sorting(Amount) order(descending) where(Status = const(Released), Amount = filter(> 0));
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Views() var M: Record "Page Metadata"; begin
    M.Get(50002); if M.SourceTableView <> 'SORTING(Field2,Field3) WHERE(Field1=FILTER(1..10),Field2=CONST(A))' then Error('asc %1', M.SourceTableView);
    M.Get(50003); if M.SourceTableView <> 'SORTING(Field3) ORDER(1) WHERE(Field4=CONST(1),Field3=FILTER(>0))' then Error('desc %1', M.SourceTableView); end; }"#,
    );
    passes(&o, "Views");
}

// Outside issues (al-runner), kept as regression tests.
/// Issue 6214: `License Permission.Get` of an object number answers what the corpus pins, read by key:
/// - corpus:"LT AG License Permission" LicensePermission_ByKey_CustomerAndIsvRanges (corpus PR 809): Codeunit
///   50000, 70000123, 2000000000 and Table 70000123 every permission `Yes`, Codeunit 0 every permission blank.
/// - permissions/permission-sets/SsLicensePermissionObjects.al (corpus branch al-runtime-rs-staging-ss1030 at c36d14ea, not yet on master):
///   TableData, Table, Report, Codeunit, XMLport, Page and Query at 50123, 99999 and 70000456 every permission `Yes` and
///   Limited Usage blank (:22-33); at 100000 `Yes`, at 1999999999 and 2147483647 blank, at 2000000001 `Yes` but Table
///   Delete blank (:94-117); Limited Usage is not read there and stays unknown. Page at 2000000000 and 2000000001 differs
///   by major (:103-115) and is refused.
///
/// TableData and Table at eight numbers of the ISV and customer ranges are pinned (permissions/permission-sets/SsLicensePermissionObjects.al:56-87,
/// corpus PR 852). When the run has loaded no license file (ADR-060), no other number is served: other numbers, other types and a negative number
/// are refused. With a license, see `license_permission_answers_from_the_loaded_license`.
const ISSUE_6214_OBJECTS: &str = "
codeunit 50000 \"T\" {
    Subtype = Test;

    local procedure Describe(ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber; No: Integer): Text
    var
        LicensePermission: Record \"License Permission\";
    begin
        if not LicensePermission.Get(ObjType, No) then
            exit('absent');
        exit(StrSubstNo('R=%1 I=%2 M=%3 D=%4 X=%5', LicensePermission.\"Read Permission\", LicensePermission.\"Insert Permission\",
            LicensePermission.\"Modify Permission\", LicensePermission.\"Delete Permission\", LicensePermission.\"Execute Permission\"));
    end;

    [Test]
    procedure IsvAndCustomerRanges()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
        Res: Text;
    begin
        Res := Describe(ObjType::Codeunit, 50000) + '|' + Describe(ObjType::Table, 70000123) + '|' + Describe(ObjType::Codeunit, 2000000000)
            + '|' + Describe(ObjType::Codeunit, 0);
        if Res <> 'R=Yes I=Yes M=Yes D=Yes X=Yes|R=Yes I=Yes M=Yes D=Yes X=Yes|R=Yes I=Yes M=Yes D=Yes X=Yes|R=  I=  M=  D=  X= ' then
            Error('got %1', Res);
    end;

    [Test]
    procedure OtherNumberOfTheIsvRange()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
    begin
        if Describe(ObjType::Codeunit, 70012345) <> 'R=Yes I=Yes M=Yes D=Yes X=Yes' then
            Error('got %1', Describe(ObjType::Codeunit, 70012345));
    end;

    [Test]
    procedure PinnedUnusedNumbers()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
        LicensePermission: Record \"License Permission\";
        Res: Text;
    begin
        Res := Describe(ObjType::Table, 70000456) + '|' + Describe(ObjType::XMLport, 50123) + '|' + Describe(ObjType::Query, 99999)
            + '|' + Describe(ObjType::TableData, 70000456);
        if Res <> 'R=Yes I=Yes M=Yes D=Yes X=Yes|R=Yes I=Yes M=Yes D=Yes X=Yes|R=Yes I=Yes M=Yes D=Yes X=Yes|R=Yes I=Yes M=Yes D=Yes X=Yes' then
            Error('got %1', Res);
        LicensePermission.Get(ObjType::Table, 70000456);
        if Format(LicensePermission.\"Limited Usage Permission\") <> ' ' then
            Error('limited %1', LicensePermission.\"Limited Usage Permission\");
    end;

    [Test]
    procedure TopOfTheRange()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
        Res: Text;
    begin
        Res := Describe(ObjType::Report, 100000) + '|' + Describe(ObjType::Codeunit, 1999999999) + '|' + Describe(ObjType::Table, 2147483647)
            + '|' + Describe(ObjType::Table, 2000000001) + '|' + Describe(ObjType::XMLport, 2000000000);
        if Res <> 'R=Yes I=Yes M=Yes D=Yes X=Yes|R=  I=  M=  D=  X= |R=  I=  M=  D=  X= |R=Yes I=Yes M=Yes D=  X=Yes|R=Yes I=Yes M=Yes D=Yes X=Yes' then
            Error('got %1', Res);
    end;

    [Test]
    procedure LimitedUsageAtTheTop()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
        LicensePermission: Record \"License Permission\";
    begin
        LicensePermission.Get(ObjType::Codeunit, 1999999999);
        if Format(LicensePermission.\"Limited Usage Permission\") = 'x' then
            Error('unreachable');
    end;

    [Test]
    procedure PageAtTheTop()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
    begin
        Describe(ObjType::Page, 2000000000);
    end;

    [Test]
    procedure BetweenTheRanges()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
    begin
        Describe(ObjType::Codeunit, 150000000);
    end;

    [Test]
    procedure OtherTableNumber()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
    begin
        if Describe(ObjType::Table, 70012345) <> 'R=Yes I=Yes M=Yes D=Yes X=Yes' then
            Error('got %1', Describe(ObjType::Table, 70012345));
    end;

    [Test]
    procedure IsvTableDataNumbers()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
    begin
        if Describe(ObjType::TableData, 70000500) + '|' + Describe(ObjType::TableData, 99999999) <> 'R=Yes I=Yes M=Yes D=Yes X=Yes|R=Yes I=Yes M=Yes D=Yes X=Yes' then
            Error('got %1', Describe(ObjType::TableData, 70000500));
    end;

    [Test]
    procedure OtherTableDataNumber()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
    begin
        Describe(ObjType::TableData, 70012345);
    end;

    [Test]
    procedure OtherXmlPortNumber()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
    begin
        Describe(ObjType::XMLport, 70012345);
    end;

    [Test]
    procedure NegativeNumber()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
    begin
        Describe(ObjType::Codeunit, -1);
    end;
}";

#[test]
fn issue_6214_license_permission_of_any_object_number() {
    let o = outcomes(ISSUE_6214_OBJECTS);
    for t in [
        "IsvAndCustomerRanges",
        "PinnedUnusedNumbers",
        "TopOfTheRange",
        "IsvTableDataNumbers",
        // Page 2000000000 is all Yes before BC 28 (permissions/permission-sets/SsLicensePermissionObjects.al:106-109); this run is 27.5.
        "PageAtTheTop",
    ] {
        passes(&o, t);
    }
    // ADR-060: with no license file loaded, only the pinned rows are served; `license-permission-any-object` is retired.
    for t in [
        "OtherNumberOfTheIsvRange",
        "OtherTableNumber",
        "BetweenTheRanges",
        "OtherTableDataNumber",
        "OtherXmlPortNumber",
        "NegativeNumber",
    ] {
        let why = not_run(&o, t);
        assert!(why.contains("License Permission"), "{t}: {why}");
    }
    let why = not_run(&o, "LimitedUsageAtTheTop");
    assert!(why.contains("Limited Usage Permission"), "{why}");
}

/// Issue 6218: a lookup by `ID` of a Windows time zone finds one row; an id that is no Windows zone finds none
/// (corpus:"LT AT Time Zone Numbering" UQ_TimeZone_LookupById). Since corpus PR 829 the whole table is pinned
/// (corpus:"LT UV Time Zone Rows": 144 rows, `Arabian Standard Time` = No. 83 at corpus:"LT UV Time Zone Rows"/TimeZone_Rows073To084, `W. Europe Standard
/// Time` = No. 55 at corpus:"LT UV Time Zone Rows"/TimeZone_Rows049To060), so the `No.` of every zone is served.
const ISSUE_6218_OBJECTS: &str = "
codeunit 50000 \"T\" {
    Subtype = Test;

    local procedure ById(ZoneId: Text): Text
    var
        TimeZone: Record \"Time Zone\";
    begin
        TimeZone.SetRange(ID, ZoneId);
        if TimeZone.FindFirst() then
            exit('present, ID ' + TimeZone.ID + ', count ' + Format(TimeZone.Count()));
        exit('absent');
    end;

    [Test]
    procedure WindowsZoneIdIsInTimeZoneTable()
    var
        TimeZone: Record \"Time Zone\";
    begin
        TimeZone.SetRange(ID, 'Arabian Standard Time');
        if TimeZone.IsEmpty() then
            Error('Arabian Standard Time is not in the Time Zone table');
        if ById('Tokyo Standard Time') <> 'present, ID Tokyo Standard Time, count 1' then
            Error('Tokyo: %1', ById('Tokyo Standard Time'));
        if ById('No Such Standard Time') <> 'absent' then
            Error('unknown: %1', ById('No Such Standard Time'));
    end;

    [Test]
    procedure OtherWindowsZone()
    var
        TimeZone: Record \"Time Zone\";
    begin
        TimeZone.SetRange(ID, 'Romance Standard Time');
        if TimeZone.Count() <> 1 then
            Error('count %1', TimeZone.Count());
    end;

    [Test]
    procedure NumberOfEveryZoneIsServed()
    var
        TimeZone: Record \"Time Zone\";
    begin
        TimeZone.SetRange(ID, 'Arabian Standard Time');
        TimeZone.FindFirst();
        if TimeZone.\"No.\" <> 83 then
            Error('Arabian No. %1', TimeZone.\"No.\");
        TimeZone.Reset();
        if TimeZone.Count() <> 144 then
            Error('count %1', TimeZone.Count());
        TimeZone.Get(55);
        if TimeZone.ID <> 'W. Europe Standard Time' then
            Error('55: %1', TimeZone.ID);
        TimeZone.Get(142);
        if TimeZone.\"Display Name\" <> '(UTC+13:00) Nuku''alofa' then
            Error('142: %1', TimeZone.\"Display Name\");
    end;
}";

#[test]
fn issue_6218_time_zone_lookup_by_windows_id() {
    let o = outcomes(ISSUE_6218_OBJECTS);
    passes(&o, "WindowsZoneIdIsInTimeZoneTable");
    passes(&o, "OtherWindowsZone");
    passes(&o, "NumberOfEveryZoneIsServed");
}

/// al-runner issue 6251: a page whose SourceTableView has a shape that is not pinned (here three Option members) leaves only its
/// SourceTableView column unknown. A filtered read that leaves the page out, and a Get of it that reads other columns, are
/// served; a read of its SourceTableView is still refused. `filter(<option name>)` reads `FILTER(<ordinal>)`
/// (corpus:"LT SS Page Meta Filter View"/PageMetadata_SourceTableView_FilterShapes).
#[test]
fn page_metadata_serves_the_rows_beside_a_page_whose_view_is_not_pinned() {
    let o = outcomes(
        r#"table 50100 "PM Document" { fields { field(1; "Document Type"; Option) { OptionMembers = Quote,Order,Invoice; } field(2; "No."; Code[20]) { } }
    keys { key(PK; "Document Type", "No.") { Clustered = true; } } }
page 50100 "PM Quotes" { PageType = List; SourceTable = "PM Document"; SourceTableView = where("Document Type" = filter(Quote|Order|Invoice));
    layout { area(Content) { repeater(Lines) { field("No."; Rec."No.") { } } } } }
page 50102 "PM Only Quotes" { PageType = List; SourceTable = "PM Document"; SourceTableView = where("Document Type" = filter(Quote));
    layout { area(Content) { repeater(Lines) { field("No."; Rec."No.") { } } } } }
page 50101 "PM Documents API" { PageType = API; APIPublisher = 'repro'; APIGroup = 'repro'; APIVersion = 'v1.0'; EntityName = 'document';
    EntitySetName = 'documents'; SourceTable = "PM Document"; DelayedInsert = true;
    layout { area(Content) { repeater(Lines) { field(number; Rec."No.") { } } } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure FilterOnApiPagesOfATable() var M: Record "Page Metadata"; begin
    M.SetRange(PageType, M.PageType::API); M.SetRange(SourceTable, Database::"PM Document"); M.FindFirst();
    if M.ID <> Page::"PM Documents API" then Error('got %1', M.ID); end;
  [Test] procedure GetReadsOtherColumns() var M: Record "Page Metadata"; begin
    M.Get(Page::"PM Quotes"); if M.SourceTable <> Database::"PM Document" then Error('got %1', M.SourceTable); end;
  [Test] procedure ViewRead() var M: Record "Page Metadata"; begin
    M.Get(Page::"PM Quotes"); if M.SourceTableView = '' then Error('empty view'); end;
  [Test] procedure PinnedViewRead() var M: Record "Page Metadata"; begin
    M.Get(Page::"PM Only Quotes"); if M.SourceTableView <> 'WHERE(Field1=FILTER(0))' then Error('got %1', M.SourceTableView); end;
  [Test] procedure FilterOnView() var M: Record "Page Metadata"; begin
    M.SetRange(SourceTable, Database::"PM Document"); M.SetFilter(SourceTableView, '<>%1', ''); if M.FindFirst() then; end; }"#,
    );
    passes(&o, "FilterOnApiPagesOfATable");
    passes(&o, "GetReadsOtherColumns");
    passes(&o, "PinnedViewRead");
    assert!(not_run(&o, "ViewRead").contains("filter(Quote|Order|Invoice)"), "{o:?}");
    assert!(
        not_run(&o, "FilterOnView").contains("filter(Quote|Order|Invoice)"),
        "{o:?}"
    );
}

/// al-runner issue 6251 follow-up: a page whose PageType is not pinned (System Application's "Power BI Element Addin Host" is a
/// `UserControlHost`) leaves only its PageType column unknown. A read that filters on PageType and on SourceTable, which the
/// page does not match, is served; a read of its PageType is refused.
#[test]
fn page_metadata_serves_the_rows_beside_a_page_whose_page_type_is_not_pinned() {
    let o = outcomes(
        r#"table 50100 "PM Document" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { Clustered = true; } } }
page 50100 "PM Host" { PageType = UserControlHost; layout { area(Content) { } } }
page 50101 "PM Documents API" { PageType = API; APIPublisher = 'repro'; APIGroup = 'repro'; APIVersion = 'v1.0'; EntityName = 'document';
    EntitySetName = 'documents'; SourceTable = "PM Document"; DelayedInsert = true;
    layout { area(Content) { repeater(Lines) { field(number; Rec."No.") { } } } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure FilterOnApiPagesOfATable() var M: Record "Page Metadata"; begin
    M.SetRange(PageType, M.PageType::API); M.SetRange(SourceTable, Database::"PM Document"); M.FindFirst();
    if M.ID <> Page::"PM Documents API" then Error('got %1', M.ID); end;
  [Test] procedure GetReadsName() var M: Record "Page Metadata"; begin
    M.Get(Page::"PM Host"); if M.Name <> 'PM Host' then Error('got %1', M.Name); end;
  [Test] procedure TypeRead() var M: Record "Page Metadata"; begin
    M.Get(Page::"PM Host"); if M.PageType = M.PageType::API then Error('api'); end; }"#,
    );
    passes(&o, "FilterOnApiPagesOfATable");
    passes(&o, "GetReadsName");
    assert!(not_run(&o, "TypeRead").contains("UserControlHost"), "{o:?}");
}

/// The engine of [`engine_over`] with a license loaded (ADR-060).
fn outcomes_licensed(main: &str, license: &[u8], bc: &str) -> Vec<(String, Outcome)> {
    let (mut engine, l) = engine_over("main", main, None, al_sema::check::Roots::default(), bc);
    std::sync::Arc::get_mut(&mut engine).expect("a fresh engine").license = Some(std::sync::Arc::new(
        al_host::license::parse(license).expect("the synthetic license parses"),
    ));
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == "T")
        .expect("test codeunit T");
    run_codeunit(&engine, &l, oi)
}

/// A synthetic license (made-up ranges, no signature; no real license file is ever a fixture, ADR-060 Conformance).
/// TableData and TableDescription differ, so a Table row shows which list answers it.
fn synthetic_license() -> Vec<u8> {
    al_host::license::synthetic::file(
        "Synthetic Licensee",
        "1/2/2040",
        &[
            (
                "Codeunit",
                &[(1, 999, 31), (5000, 5999, 16), (2000000000, 2000000300, 31)],
            ),
            ("TableData", &[(1, 50, 31), (60, 70, 449), (2000000000, 2000000300, 31)]),
            ("TableDescription", &[(1, 999, 31), (2000000000, 2000000300, 31)]),
            (
                "Page",
                &[(1, 999, 31), (1000, 1999, 512 | 31), (2000000000, 2000000300, 31)],
            ),
            ("Report", &[(1, 999, 3)]),
            ("XMLPort", &[(1, 999, 31)]),
            ("Query", &[(1, 999, 31)]),
            ("System", &[(1, 999, 31)]),
            ("LimitedUsageTable", &[(18, 18, 64)]),
        ],
    )
}

const LICENSED_OBJECTS: &str = "
codeunit 50000 \"T\" {
    Subtype = Test;

    local procedure Describe(ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber; No: Integer): Text
    var
        L: Record \"License Permission\";
    begin
        if not L.Get(ObjType, No) then
            exit('absent');
        exit(StrSubstNo('%1%2%3%4%5', Format(L.\"Read Permission\", 0, 9), Format(L.\"Insert Permission\", 0, 9),
            Format(L.\"Modify Permission\", 0, 9), Format(L.\"Delete Permission\", 0, 9), Format(L.\"Execute Permission\", 0, 9)));
    end;

    local procedure Ids(var L: Record \"License Permission\"): Text
    var
        R: Text;
    begin
        if L.FindSet() then
            repeat
                R += Format(L.\"Object Number\") + ',';
            until L.Next() = 0;
        exit(R);
    end;

    [Test]
    procedure ByKey()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
        Res: Text;
    begin
        Res := Describe(ObjType::Codeunit, 999) + '|' + Describe(ObjType::Codeunit, 1000) + '|' + Describe(ObjType::Codeunit, 5500)
            + '|' + Describe(ObjType::Codeunit, 0) + '|' + Describe(ObjType::Codeunit, 1999999999) + '|' + Describe(ObjType::Table, 500)
            + '|' + Describe(ObjType::TableData, 500) + '|' + Describe(ObjType::Page, 70000123);
        if Res <> '11111|00000|00001|00000|00000|11111|00000|00000' then
            Error('got %1', Res);
    end;

    [Test]
    procedure SystemRangeFromThePins()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
        Res: Text;
    begin
        Res := Describe(ObjType::Table, 2000000001) + '|' + Describe(ObjType::Codeunit, 2000000000) + '|' + Describe(ObjType::Page, 2000000000)
            + '|' + Describe(ObjType::Codeunit, 2147483647) + '|' + Describe(ObjType::Query, 2000000001);
        if Res <> '11101|11111|00001|00000|00000' then
            Error('got %1', Res);
    end;

    [Test]
    procedure RangeReadsAndCount()
    var
        L: Record \"License Permission\";
    begin
        L.SetRange(\"Object Type\", L.\"Object Type\"::Codeunit);
        L.SetRange(\"Object Number\", 998, 1002);
        if Ids(L) <> '998,999,1000,1001,1002,' then
            Error('ids %1', Ids(L));
        if L.Count() <> 5 then
            Error('count %1', L.Count());
        L.SetRange(\"Object Number\", 400, 420);
        if L.Count() <> 21 then
            Error('count 21: %1', L.Count());
        L.FindLast();
        if L.\"Object Number\" <> 420 then
            Error('last %1', L.\"Object Number\");
    end;

    [Test]
    procedure FirstRowsOfTheTable()
    var
        L: Record \"License Permission\";
    begin
        L.FindSet();
        if (L.\"Object Type\" <> L.\"Object Type\"::TableData) or (L.\"Object Number\" <> 0) or (L.\"Read Permission\" <> L.\"Read Permission\"::\" \") then
            Error('first');
        L.Next();
        if (L.\"Object Number\" <> 1) or (L.\"Read Permission\" <> L.\"Read Permission\"::Yes) then
            Error('second');
    end;

    [Test]
    procedure UnpinnedSystemNumber()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
    begin
        Describe(ObjType::Codeunit, 2000000005);
    end;

    [Test]
    procedure NegativeNumber()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
    begin
        if Describe(ObjType::Codeunit, -1) <> 'absent' then
            Error('a row');
    end;

    [Test]
    procedure PartialMask()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
    begin
        if Describe(ObjType::Report, 5) <> '11000' then
            Error('partial mask: %1', Describe(ObjType::Report, 5));
    end;

    [Test]
    procedure IndirectMask()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
    begin
        if Describe(ObjType::TableData, 65) <> '12220' then
            Error('indirect mask: %1', Describe(ObjType::TableData, 65));
    end;

    [Test]
    procedure UnpinnedBit()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
    begin
        Describe(ObjType::Page, 1500);
    end;

    [Test]
    procedure FieldNumberType()
    var
        ObjType: Option TableData,\"Table\",Form,\"Report\",Dataport,\"Codeunit\",\"XMLport\",MenuSuite,\"Page\",\"Query\",System,FieldNumber;
    begin
        if Describe(ObjType::FieldNumber, 5) <> '00000' then
            Error('field number');
    end;

    [Test]
    procedure LimitedUsageOfAnotherLicense()
    var
        L: Record \"License Permission\";
    begin
        L.Get(L.\"Object Type\"::TableData, 18);
        if Format(L.\"Limited Usage Permission\") = 'x' then
            Error('unreachable');
    end;

    [Test]
    procedure RangeIntoTheSystemRange()
    var
        L: Record \"License Permission\";
    begin
        L.SetRange(\"Object Type\", L.\"Object Type\"::Codeunit);
        L.SetFilter(\"Object Number\", '>=1999999999');
        if L.Count() = 0 then;
    end;

    [Test]
    procedure FilterOnAPermission()
    var
        L: Record \"License Permission\";
    begin
        L.SetRange(\"Object Type\", L.\"Object Type\"::Codeunit);
        L.SetRange(\"Read Permission\", L.\"Read Permission\"::Yes);
        L.FindFirst();
        if L.\"Object Number\" <> 1 then
            Error('first %1', L.\"Object Number\");
    end;
}";

/// ADR-060: with a license loaded, License Permission answers every number below the system range from the license
/// (a range's mask, every permission blank outside every range), Table from TableDescription, Execute alone from bit 16;
/// the system range only where the corpus pins it (Table 2000000001 Delete blank, permissions/permission-sets/SsLicensePermissionObjects.al:118;
/// Page 2000000000 Execute only from BC 28, :106-109; 2147483647 blank, :99-103), narrowed by the license (Query 2000000001
/// is outside every Query range of this license). Range reads and counts within one object type are served.
#[test]
fn license_permission_answers_from_the_loaded_license() {
    let o = outcomes_licensed(LICENSED_OBJECTS, &synthetic_license(), "29.0.0.0");
    for t in [
        "ByKey",
        "SystemRangeFromThePins",
        "RangeReadsAndCount",
        "FirstRowsOfTheTable",
        // Corpus PR 900: a negative number has no row, FieldNumber comes from the FieldNo list, and a filter on a
        // permission column is served (see `license_permission_answers_the_shapes_corpus_pr_900_pins`).
        "NegativeNumber",
        "FieldNumberType",
        "FilterOnAPermission",
        // The license facts of ADR-060 (BC 28.5, a customer license, 2026-11-06, owner decision): one bit per letter,
        // Indirect five places higher.
        "PartialMask",
        "IndirectMask",
    ] {
        passes(&o, t);
    }
    for (t, why_has) in [
        ("UnpinnedSystemNumber", "system object range"),
        ("UnpinnedBit", "not pinned"),
        ("LimitedUsageOfAnotherLicense", "limited-usage list"),
        ("RangeIntoTheSystemRange", "system object range"),
    ] {
        let why = not_run(&o, t);
        assert!(why.contains(why_has), "{t}: {why}");
    }
}

/// License Permission in the shapes corpus PR 900 pins (metadata/platform-tables/LicensePermissionRows.al), served from a
/// synthetic license: negative numbers have no row and a range skips them (:164-190); a filter on a permission column is
/// answered from the license ranges (:108-133, :195-262); the system range is served at the pinned numbers (:280-290) with
/// BC's narrowings (Table Delete blank, :316-338; Page 2000000002/2000000004/2000000100 Execute only, :438-468) and, between
/// them, the Execute column alone (SystemRange_Bounds, :550-591: TableData 2000000110 without Execute). Anything else in the
/// system range, a filter on another column and a cross-column OR stay refused.
const LICENSED_SHAPES: &str = "
codeunit 50000 \"T\" {
    Subtype = Test;

    local procedure Describe(ObjType: Integer; No: Integer): Text
    var
        L: Record \"License Permission\";
    begin
        if not L.Get(ObjType, No) then
            exit('absent');
        exit(StrSubstNo('%1%2%3%4%5', Format(L.\"Read Permission\", 0, 9), Format(L.\"Insert Permission\", 0, 9),
            Format(L.\"Modify Permission\", 0, 9), Format(L.\"Delete Permission\", 0, 9), Format(L.\"Execute Permission\", 0, 9)));
    end;

    local procedure Ids(var L: Record \"License Permission\"): Text
    var
        R: Text;
    begin
        if L.FindSet() then
            repeat
                R += Format(L.\"Object Number\") + ',';
            until L.Next() = 0;
        exit(R);
    end;

    [Test]
    procedure NegativeNumbersHaveNoRow()
    var
        L: Record \"License Permission\";
    begin
        if Describe(5, -1) + Describe(0, -1) + Describe(8, -2147483647) <> 'absentabsentabsent' then
            Error('get');
        L.SetRange(\"Object Type\", L.\"Object Type\"::Codeunit);
        L.SetRange(\"Object Number\", -3, 3);
        if Ids(L) <> '0,1,2,3,' then
            Error('ids %1', Ids(L));
        L.SetRange(\"Object Number\", -10, -1);
        if L.Count() <> 0 then
            Error('count %1', L.Count());
    end;

    [Test]
    procedure FilterOnAPermissionColumn()
    var
        L: Record \"License Permission\";
    begin
        L.SetRange(\"Object Type\", L.\"Object Type\"::Codeunit);
        L.SetRange(\"Object Number\", 1, 6000);
        L.SetRange(\"Execute Permission\", L.\"Execute Permission\"::Yes);
        L.SetRange(\"Read Permission\", L.\"Read Permission\"::\" \");
        if L.Count() <> 1000 then
            Error('count %1', L.Count());
        L.FindFirst();
        if L.\"Object Number\" <> 5000 then
            Error('first %1', L.\"Object Number\");
        L.FindLast();
        if L.\"Object Number\" <> 5999 then
            Error('last %1', L.\"Object Number\");
        L.SetRange(\"Read Permission\", L.\"Read Permission\"::Yes);
        L.SetRange(\"Insert Permission\", L.\"Insert Permission\"::Indirect);
        if L.FindFirst() then
            Error('indirect %1', L.\"Object Number\");
    end;

    [Test]
    procedure SystemRangeAtThePinnedNumbers()
    var
        Res: Text;
    begin
        Res := Describe(1, 2000000004) + '|' + Describe(0, 2000000004) + '|' + Describe(8, 2000000004) + '|' + Describe(8, 2000000100)
            + '|' + Describe(8, 2000000150) + '|' + Describe(5, 2000000500) + '|' + Describe(10, 2000000001) + '|' + Describe(11, 2000000002)
            + '|' + Describe(11, 1);
        if Res <> '11101|11111|00001|00001|11111|00000|00000|00000|00000' then
            Error('got %1', Res);
    end;

    [Test]
    procedure SystemRangeBounds()
    var
        L: Record \"License Permission\";
    begin
        L.SetRange(\"Object Type\", L.\"Object Type\"::Codeunit);
        L.SetRange(\"Object Number\", 2000000000, 2000001000);
        L.SetRange(\"Execute Permission\", L.\"Execute Permission\"::Yes);
        L.FindLast();
        if L.\"Object Number\" <> 2000000300 then
            Error('codeunit last %1', L.\"Object Number\");
        L.SetRange(\"Execute Permission\", L.\"Execute Permission\"::\" \");
        L.FindFirst();
        if L.\"Object Number\" <> 2000000301 then
            Error('codeunit first %1', L.\"Object Number\");
        L.SetRange(\"Object Type\", L.\"Object Type\"::TableData);
        L.FindFirst();
        if L.\"Object Number\" <> 2000000110 then
            Error('tabledata first %1', L.\"Object Number\");
        L.SetRange(\"Execute Permission\", L.\"Execute Permission\"::Yes);
        L.FindLast();
        if L.\"Object Number\" <> 2000000300 then
            Error('tabledata last %1', L.\"Object Number\");
    end;

    [Test]
    procedure OtherColumnBetweenThePinnedNumbers()
    begin
        Describe(5, 2000000005);
    end;

    [Test]
    procedure FilterOnOtherColumnInTheSystemRange()
    var
        L: Record \"License Permission\";
    begin
        L.SetRange(\"Object Type\", L.\"Object Type\"::Codeunit);
        L.SetRange(\"Object Number\", 2000000003, 2000000005);
        L.SetRange(\"Read Permission\", L.\"Read Permission\"::Yes);
        if L.FindFirst() then;
    end;

    [Test]
    procedure ExecuteOfTableDataInTheUnpinnedStretch()
    var
        L: Record \"License Permission\";
    begin
        L.SetRange(\"Object Type\", L.\"Object Type\"::TableData);
        L.SetRange(\"Object Number\", 2000000120, 2000000130);
        L.SetRange(\"Execute Permission\", L.\"Execute Permission\"::Yes);
        if L.FindFirst() then;
    end;

    [Test]
    procedure ExecuteOfMenuSuiteInTheSystemRange()
    var
        L: Record \"License Permission\";
    begin
        L.SetRange(\"Object Type\", L.\"Object Type\"::MenuSuite);
        L.SetRange(\"Object Number\", 2000000000, 2000001000);
        L.SetRange(\"Execute Permission\", L.\"Execute Permission\"::Yes);
        if L.FindLast() then;
    end;

    [Test]
    procedure PastTheProbedSystemNumbers()
    var
        L: Record \"License Permission\";
    begin
        L.SetRange(\"Object Type\", L.\"Object Type\"::Codeunit);
        L.SetFilter(\"Object Number\", '>=1999999999');
        if L.Count() = 0 then;
    end;

    [Test]
    procedure CrossColumnOr()
    var
        L: Record \"License Permission\";
    begin
        L.SetRange(\"Object Type\", L.\"Object Type\"::Codeunit);
        L.FilterGroup(-1);
        L.SetRange(\"Read Permission\", L.\"Read Permission\"::Yes);
        L.SetRange(\"Execute Permission\", L.\"Execute Permission\"::Yes);
        if L.FindFirst() then;
    end;
}";

#[test]
fn license_permission_answers_the_shapes_corpus_pr_900_pins() {
    let o = outcomes_licensed(LICENSED_SHAPES, &synthetic_license(), "29.0.0.0");
    for t in [
        "NegativeNumbersHaveNoRow",
        "FilterOnAPermissionColumn",
        "SystemRangeAtThePinnedNumbers",
        "SystemRangeBounds",
    ] {
        passes(&o, t);
    }
    for (t, why_has) in [
        ("OtherColumnBetweenThePinnedNumbers", "system object range"),
        ("FilterOnOtherColumnInTheSystemRange", "system object range"),
        ("ExecuteOfTableDataInTheUnpinnedStretch", "system object range"),
        ("ExecuteOfMenuSuiteInTheSystemRange", "system object range"),
        ("PastTheProbedSystemNumbers", "system object range"),
        ("CrossColumnOr", "FilterGroup(-1)"),
    ] {
        let why = not_run(&o, t);
        assert!(why.contains(why_has), "{t}: {why}");
    }
    // BC 27: Page 2000000002 and 2000000004 are all Yes, 2000000100 Execute only (corpus:"LT Y4 LicPerm System"/SystemRange_Page).
    let o27 = outcomes_licensed(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Pages() var L: Record "License Permission"; begin
    L.Get(L."Object Type"::Page, 2000000002); if L."Read Permission" <> L."Read Permission"::Yes then Error('2');
    L.Get(L."Object Type"::Page, 2000000004); if L."Delete Permission" <> L."Delete Permission"::Yes then Error('4');
    L.Get(L."Object Type"::Page, 2000000100); if (L."Read Permission" <> L."Read Permission"::" ") or (L."Execute Permission" <> L."Execute Permission"::Yes) then Error('100'); end; }"#,
        &synthetic_license(),
        "27.5.0.0",
    );
    passes(&o27, "Pages");
}

/// The license files of the extracted BC artifacts on this machine (`~/.bcartifacts.cache/sandbox/<build>/w1/*.bclicense`),
/// or the files `AL_ARTIFACT_LICENSES` names (separated by `:`). Read in place, never copied (ADR-060).
fn artifact_licenses() -> Vec<PathBuf> {
    if let Some(v) = std::env::var_os("AL_ARTIFACT_LICENSES") {
        return std::env::split_paths(&v).filter(|p| p.is_file()).collect();
    }
    let Some(root) = al_deps::cache::bcartifacts_sandbox_from_env() else {
        return Vec::new();
    };
    let mut out: Vec<PathBuf> = std::fs::read_dir(&root)
        .into_iter()
        .flatten()
        .flatten()
        .flat_map(|b| std::fs::read_dir(b.path().join("w1")).into_iter().flatten().flatten())
        .map(|e| e.path())
        .filter(|p| p.extension().is_some_and(|x| x.eq_ignore_ascii_case("bclicense")))
        .collect();
    out.sort();
    out
}

/// ADR-060 Conformance: the reader, given the license of the BC artifacts, produces every row the corpus pins (with the
/// pinned overrides of the system range), for each major. Runs only where an artifact license is on this machine;
/// skipped with a reason otherwise (no license file is ever a fixture).
#[test]
fn the_artifact_license_gives_every_pinned_row() {
    let files = artifact_licenses();
    if files.is_empty() {
        eprintln!("skipped: no license of an extracted BC artifact on this machine (set AL_ARTIFACT_LICENSES)");
        return;
    }
    for f in files {
        let bytes = std::fs::read(&f).unwrap();
        for bc in ["27.5.0.0", "28.5.0.0", "29.0.0.0"] {
            let o = outcomes_licensed(ISSUE_6214_OBJECTS, &bytes, bc);
            for t in [
                "IsvAndCustomerRanges",
                "OtherNumberOfTheIsvRange",
                "PinnedUnusedNumbers",
                "TopOfTheRange",
                "LimitedUsageAtTheTop",
                "PageAtTheTop",
                "BetweenTheRanges",
                "OtherTableNumber",
                "IsvTableDataNumbers",
                "OtherTableDataNumber",
                "OtherXmlPortNumber",
            ] {
                match o.iter().find(|(n, _)| n == t).map(|(_, o)| o) {
                    Some(Outcome::Pass) => {}
                    other => panic!("{} on {bc}: {t} got {other:?}", f.display()),
                }
            }
            // A negative number has no row (corpus PR 900, corpus:"LT Y4 LicPerm Rows"/LicensePermission_NegativeNumbers).
            passes(&o, "NegativeNumber");
            let first = outcomes_licensed(
                r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure FirstRows() var L: Record "License Permission"; begin L.FindSet(); if (L."Object Number" <> 0) or (L."Read Permission" <> L."Read Permission"::" ") then Error('row 1'); L.Next(); if (L."Object Number" <> 1) or (L."Execute Permission" <> L."Execute Permission"::Yes) or (L."Limited Usage Permission" <> L."Limited Usage Permission"::" ") then Error('row 2'); end;
  [Test] procedure CodeunitRange() var L: Record "License Permission"; begin L.SetRange("Object Type", L."Object Type"::Codeunit); L.SetRange("Object Number", 400, 420); if L.Count() <> 21 then Error('count'); end;
  [Test] procedure Table18() var L: Record "License Permission"; begin L.Get(L."Object Type"::TableData, 18); if L."Limited Usage Permission" <> L."Limited Usage Permission"::" " then Error('limited'); end; }"#,
                &bytes,
                bc,
            );
            for t in ["FirstRows", "CodeunitRange", "Table18"] {
                passes(&first, t);
            }
        }
    }
}

/// The Published Function of a page action event is `<event> - <control id of the action>`, the id of the declaring object (a
/// page extension for an action it adds) and the action name (corpus master, corpus PR 886:
/// corpus:"LT Y7 Action Published Fn"/Y7_ActionEvent_PublishedFunction_PerAction; the ids there are those of objects
/// 91355 and 91357, so the test uses the same ids).
#[test]
fn a_page_action_event_names_the_control_id_of_the_action() {
    let o = outcomes(
        r#"table 91354 "Row" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { Clustered = true; } } }
page 91355 "Page A" { PageType = Card; SourceTable = "Row"; layout { area(Content) { field("No."; Rec."No.") { } } }
  actions { area(Processing) { action(SendIt) { trigger OnAction() begin end; } action("My Action") { trigger OnAction() begin end; }
    group(Grp) { action(GroupedAction) { trigger OnAction() begin end; } } } } }
pageextension 91357 "Page A Ext" extends "Page A" { actions { addlast(Processing) { action(ExtAction) { trigger OnAction() begin end; } } } }
codeunit 50002 "Sub" {
  [EventSubscriber(ObjectType::Page, Page::"Page A", OnBeforeActionEvent, 'SendIt', false, false)] local procedure H1() begin end;
  [EventSubscriber(ObjectType::Page, Page::"Page A", OnAfterActionEvent, 'SendIt', false, false)] local procedure H2() begin end;
  [EventSubscriber(ObjectType::Page, Page::"Page A", OnBeforeActionEvent, 'My Action', false, false)] local procedure H3() begin end;
  [EventSubscriber(ObjectType::Page, Page::"Page A", OnBeforeActionEvent, 'GroupedAction', false, false)] local procedure H4() begin end;
  [EventSubscriber(ObjectType::Page, Page::"Page A", OnAfterActionEvent, 'ExtAction', false, false)] local procedure H5() begin end; }
codeunit 50000 "T" { Subtype = Test;
  local procedure Fn(Name: Text): Text var E: Record "Event Subscription"; begin E.Get(50002, Name); exit(E."Published Function"); end;
  [Test] procedure Rows() begin
    if Fn('H1') <> 'OnBeforeActionEvent - 610383273' then Error('H1 %1', Fn('H1'));
    if Fn('H2') <> 'OnAfterActionEvent - 610383273' then Error('H2 %1', Fn('H2'));
    if Fn('H3') <> 'OnBeforeActionEvent - 455536332' then Error('H3 %1', Fn('H3'));
    if Fn('H4') <> 'OnBeforeActionEvent - 553585230' then Error('H4 %1', Fn('H4'));
    if Fn('H5') <> 'OnAfterActionEvent - 1998974045' then Error('H5 %1', Fn('H5')); end; }"#,
    );
    passes(&o, "Rows");
}

/// The Published Function of a page field's validate event is `<event> - <control id of the field>`, the id of the declaring
/// object (a page extension for a field it adds) and the control name, the same number for Before and After
/// (corpus:"LT Y11 PTE Rows"/PageTriggerRows_FieldValidateCard, corpus:"LT Y11 PTE Rows"/PageTriggerRows_FieldValidateGroupExtAndList; corpus:"LT PEN Tests";
/// the ids are those of objects 91511, 91512 and 91513, so the test uses the same ids). "Originating Package ID" is a Guid that
/// changes with every publish (the Probe Observer scrubs it, corpus:"LT PnE Event Sub Rows"/EventSubscription_PageFieldSubscriber): the subscriber app's package id.
#[test]
fn a_page_field_event_names_the_control_id_of_the_field() {
    let o = outcomes_app(
        "8b4b1c2e-1f7a-4c39-9d5e-3a6f2b7c9d01",
        r#"table 91510 "Row" { fields { field(1; "Code"; Code[20]) { } field(2; Name; Text[30]) { } field(3; "Unit Price"; Decimal) { } field(4; Extra; Text[30]) { } }
  keys { key(PK; "Code") { Clustered = true; } } }
page 91511 "Card" { PageType = Card; SourceTable = "Row"; layout { area(Content) { field("Code"; Rec."Code") { } field(Name; Rec.Name) { }
  group(Prices) { field("Unit Price"; Rec."Unit Price") { } } } } }
page 91512 "List" { PageType = List; SourceTable = "Row"; layout { area(Content) { repeater(Lines) { field(Name; Rec.Name) { } field(ListName; Rec.Name) { } } } } }
pageextension 91513 "Card Ext" extends "Card" { layout { addlast(Content) { field(Extra; Rec.Extra) { } } } }
codeunit 50002 "Sub" {
  [EventSubscriber(ObjectType::Page, Page::"Card", OnBeforeValidateEvent, 'Name', false, false)] local procedure H1() begin end;
  [EventSubscriber(ObjectType::Page, Page::"Card", OnAfterValidateEvent, 'Name', false, false)] local procedure H2() begin end;
  [EventSubscriber(ObjectType::Page, Page::"Card", OnAfterValidateEvent, 'Unit Price', false, false)] local procedure H3() begin end;
  [EventSubscriber(ObjectType::Page, Page::"Card", OnAfterValidateEvent, 'Extra', false, false)] local procedure H4() begin end;
  [EventSubscriber(ObjectType::Page, Page::"List", OnAfterValidateEvent, 'ListName', false, false)] local procedure H5() begin end; }
codeunit 50000 "T" { Subtype = Test;
  local procedure Fn(Name: Text): Text var E: Record "Event Subscription"; begin E.Get(50002, Name); exit(E."Published Function"); end;
  [Test] procedure Rows() begin
    if Fn('H1') <> 'OnBeforeValidateEvent - 818325649' then Error('H1 %1', Fn('H1'));
    if Fn('H2') <> 'OnAfterValidateEvent - 818325649' then Error('H2 %1', Fn('H2'));
    if Fn('H3') <> 'OnAfterValidateEvent - 503518781' then Error('H3 %1', Fn('H3'));
    if Fn('H4') <> 'OnAfterValidateEvent - 1531586016' then Error('H4 %1', Fn('H4'));
    if Fn('H5') <> 'OnAfterValidateEvent - 1677490222' then Error('H5 %1', Fn('H5')); end;
  [Test] procedure PackageId() var E: Record "Event Subscription"; begin E.Get(50002, 'H1');
    if IsNullGuid(E."Originating Package ID") then Error('null'); end; }"#,
        al_sema::check::Roots::default(),
    );
    passes(&o, "Rows");
    passes(&o, "PackageId");
}

/// AllObjWithCaption of a table whose own Caption one tableextension overrides is not measured (al-runner issue 6378 pins
/// the error texts, TableCaption and RecordRef.Caption only): the read of its Object Caption stays refused.
#[test]
fn all_obj_with_caption_of_a_table_captioned_over_its_own_stays_refused() {
    let o = outcomes(
        r#"table 50001 Wc { Caption = 'Work Center'; fields { field(1; No; Code[20]) { } } keys { key(PK; No) { } } }
tableextension 50002 WcExt extends Wc { Caption = 'Repro Work Center Extension'; }
codeunit 50100 T { Subtype = Test;
  [Test] procedure ReadCaption() var A: Record AllObjWithCaption; begin A.Get(A."Object Type"::Table, 50001); if A."Object Caption" = '' then; end; }"#,
    );
    assert!(!o.is_empty());
    for (n, r) in o {
        assert!(
            matches!(&r, Outcome::NotRun(why) if why.contains("caption")),
            "{n}: {r:?}"
        );
    }
}

/// al-runner #6410: Windows Language."Primary Language ID" is the LCID of the primary culture, measured on the reporter's
/// real-BC run and by writer Y11 (corpus branch al-runtime-rs-staging-y11, corpus:"LT Y11 WinLang Primary"), which is not in
/// the pinned corpus yet: the values run on assumption windows-language-primary-language-id. A row not measured (9226)
/// leaves the column unknown.
#[test]
fn windows_language_primary_language_id_is_the_primary_culture_lcid_on_an_assumption() {
    let src = r#"codeunit 50000 "T" { Subtype = Test;
  procedure Check(Id: Integer; Expected: Integer) var W: Record "Windows Language"; begin W.Get(Id); W.TestField("Primary Language ID", Expected); end;
  [Test] procedure Measured() begin Check(1030, 1030); Check(1031, 1031); Check(1033, 1033); Check(3079, 1031); Check(2057, 1033); Check(2070, 1046); Check(1044, 1044); end;
  [Test] procedure ByFilter() var W: Record "Windows Language"; begin W.SetRange("Primary Language ID", 1031); W.SetRange("Language ID", 3079); if W.Count() <> 1 then Error('count %1', W.Count()); end;
  [Test] procedure NotMeasured() var W: Record "Windows Language"; begin W.Get(9226); if W."Primary Language ID" = 0 then; end; }"#;
    let (engine, l) = engine_over("main", src, None, al_sema::check::Roots::default(), FALLBACK_BC);
    let oi = l.program.objects.iter().position(|o| o.name == "T").expect("T");
    let mut hits = Vec::new();
    let out = al_testrun::runtime::run_codeunit_full(
        &engine,
        &l,
        oi,
        None,
        al_testrun::isolation::TestIsolation::Disabled,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        None,
        al_testrun::host::RunClock::begin(),
    );
    let a = al_builtins::assumptions::Assumption::WindowsLanguagePrimaryLanguageId;
    for (n, o) in &out {
        if n == "NotMeasured" {
            assert!(matches!(o, Outcome::NotRun(_)), "{n}: {o:?}");
            continue;
        }
        assert_eq!(*o, Outcome::Pass, "{n}: {o:?}");
        assert!(hits.iter().any(|(h, m)| h == n && m.contains(&a)), "{n} not flagged");
    }
}

/// al-runner #6411: the Event Subscription row of a subscriber to a page trigger event. A page field's OnAfterValidateEvent
/// and OnOpenPageEvent (corpus:"LT PnE Event Sub Rows"/EventSubscription_PageFieldSubscriber, corpus:"LT PnE Event Sub Rows"/EventSubscription_TableFieldAndPageOpenSubscriber), OnBeforeValidateEvent and OnAfterGetCurrRecordEvent
/// (corpus:"LT Y11 PTE Rows"/PageTriggerRows_FieldValidateCard, corpus:"LT Y11 PTE Rows"/PageTriggerRows_FieldValidateGroupExtAndList, corpus:"LT Y11 PTE Rows"/PageTriggerRows_RecordTriggers) are pinned: no row runs on an assumption. The
/// number in a field event's Published Function is the field's control id (`a_page_field_event_names_the_control_id_of_the_field`).
#[test]
fn page_trigger_event_subscription_rows_are_pinned() {
    let src = r#"table 50100 "ES Row" { fields { field(1; Code; Code[10]) { } field(2; Name; Text[30]) { } } keys { key(PK; Code) { Clustered = true; } } }
page 50100 "ES Card" { PageType = Card; SourceTable = "ES Row"; layout { area(Content) { field(Code; Rec.Code) { } field(Name; Rec.Name) { } } } }
codeunit 50100 "ES After" {
  [EventSubscriber(ObjectType::Page, Page::"ES Card", OnAfterValidateEvent, 'Name', true, true)] local procedure OnAfterValidateName(var Rec: Record "ES Row") begin end;
  [EventSubscriber(ObjectType::Page, Page::"ES Card", OnOpenPageEvent, '', true, true)] local procedure OnOpen() begin end; }
codeunit 50101 "ES Before" {
  [EventSubscriber(ObjectType::Page, Page::"ES Card", OnBeforeValidateEvent, 'Name', true, true)] local procedure OnBeforeValidateName(var Rec: Record "ES Row") begin end;
  [EventSubscriber(ObjectType::Page, Page::"ES Card", OnAfterGetCurrRecordEvent, '', true, true)] local procedure OnCurr() begin end; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure PinnedRows() var E: Record "Event Subscription"; begin E.SetRange("Subscriber Codeunit ID", 50100); E.SetRange(Active, false); if not E.IsEmpty() then Error('inactive'); E.SetRange(Active, true); E.SetRange("Event Type", E."Event Type"::Trigger); E.SetRange("Publisher Object Type", E."Publisher Object Type"::Page); if E.Count() <> 2 then Error('count %1', E.Count()); E.Get(50100, 'OnOpen'); if E."Published Function" <> 'OnOpenPageEvent' then Error('pf %1', E."Published Function"); end;
  [Test] procedure MeasuredRows() var E: Record "Event Subscription"; begin E.SetRange("Subscriber Codeunit ID", 50101); E.SetRange(Active, true); E.SetRange("Event Type", E."Event Type"::Trigger); if E.Count() <> 2 then Error('count %1', E.Count()); E.Get(50101, 'OnCurr'); if E."Published Function" <> 'OnAfterGetCurrRecordEvent' then Error('pf %1', E."Published Function"); if E."Publisher Object ID" <> 50100 then Error('id'); end;
  [Test] procedure FieldEventNumber() var E: Record "Event Subscription"; begin E.Get(50100, 'OnAfterValidateName'); if E."Published Function" = '' then Error('blank'); end; }"#;
    let (engine, l) = engine_over("main", src, None, al_sema::check::Roots::default(), FALLBACK_BC);
    let oi = l.program.objects.iter().position(|o| o.name == "T").expect("T");
    let mut hits = Vec::new();
    let out = al_testrun::runtime::run_codeunit_full(
        &engine,
        &l,
        oi,
        None,
        al_testrun::isolation::TestIsolation::Disabled,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        None,
        al_testrun::host::RunClock::begin(),
    );
    let flagged = |n: &str| hits.iter().any(|(h, m)| h == n && !m.is_empty());
    let get = |n: &str| out.iter().find(|(x, _)| x == n).map(|(_, o)| o.clone()).expect(n);
    for n in ["PinnedRows", "MeasuredRows", "FieldEventNumber"] {
        assert_eq!(get(n), Outcome::Pass, "{n}");
        assert!(!flagged(n), "{n}");
    }
}

/// The objects of the Event Subscription tests of al-runner issue 8060, the shapes of corpus PR 1412
/// (events/extension-events/ExtensionEventSubscriptionRows.al:14-94): a table, a page and a report, an extension of each that
/// declares events, and neighbors the probe does not hold.
const EXT_EVENT_OBJECTS: &str = r#"table 50100 "EE Row" { fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { Clustered = true; } } }
page 50100 "EE Card" { PageType = Card; SourceTable = "EE Row"; layout { area(Content) { field(Code; Rec.Code) { } } } }
report 50100 "EE Report" { ProcessingOnly = true; dataset { dataitem(I; Integer) { } } }
tableextension 50100 "EE Row Ext" extends "EE Row" {
  [IntegrationEvent(false, false)] local procedure OnTableExtEvent(Code: Code[10]) begin end;
  [IntegrationEvent(true, false)] local procedure OnTableExtSenderEvent(Code: Code[10]) begin end;
  [BusinessEvent(false)] local procedure OnTableExtBusinessEvent(Code: Code[10]) begin end;
  [IntegrationEvent(false, true)] local procedure OnTableExtGlobalEvent(Code: Code[10]) begin end;
  [BusinessEvent(true)] local procedure OnTableExtBusinessSenderEvent(Code: Code[10]) begin end;
  [InternalEvent(false)] local procedure OnTableExtInternalEvent(Code: Code[10]) begin end; }
pageextension 50100 "EE Card Ext" extends "EE Card" {
  [IntegrationEvent(false, false)] local procedure OnPageExtEvent(Code: Code[10]) begin end; }
reportextension 50100 "EE Report Ext" extends "EE Report" {
  [IntegrationEvent(false, false)] local procedure OnReportExtEvent(Code: Code[10]) begin end; }
"#;

/// Runs test codeunit `T` of `src` and gives each test's outcome and whether it passed through any assumption.
fn ext_event_outcomes(src: &str, dep: Option<&str>) -> Vec<(String, Outcome, bool)> {
    ext_event_hits(src, dep)
        .into_iter()
        .map(|(n, o, ids)| (n, o, !ids.is_empty()))
        .collect()
}

/// Runs test codeunit `T` of `src` and gives each test's outcome and the ids of the assumptions it passed through.
fn ext_event_hits(src: &str, dep: Option<&str>) -> Vec<(String, Outcome, Vec<&'static str>)> {
    hits_as(src, dep, FALLBACK_BC)
}

/// [`ext_event_hits`] run as BC build `bc`.
fn hits_as(src: &str, dep: Option<&str>, bc: &str) -> Vec<(String, Outcome, Vec<&'static str>)> {
    let (engine, l) = engine_over("main", src, dep, al_sema::check::Roots::default(), bc);
    let oi = l.program.objects.iter().position(|o| o.name == "T").expect("T");
    let mut hits = Vec::new();
    let out = al_testrun::runtime::run_codeunit_full(
        &engine,
        &l,
        oi,
        None,
        al_testrun::isolation::TestIsolation::Disabled,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        None,
        al_testrun::host::RunClock::begin(),
    );
    out.into_iter()
        .map(|(n, o)| {
            let ids = hits
                .iter()
                .filter(|(h, _)| *h == n)
                .flat_map(|(_, m)| m.iter().map(|a| a.info().id))
                .collect();
            (n, o, ids)
        })
        .collect()
}

/// The Microsoft Tests-Misc cell `extension_event_subscription_row_of_a_page_in_another_app`: the reads codeunit 134299 makes,
/// a filter on Active = No and on a non-blank Error Information that rules the row out, pass through assumption
/// `extension-event-subscriber-active` alone; a read that counts the row rests on the rule of any app too.
fn assert_tests_misc_cell(out: &[(String, Outcome, Vec<&'static str>)]) {
    let get = |n: &str| out.iter().find(|(x, _, _)| x == n).cloned().expect(n);
    for n in ["Inactive", "NoErrors"] {
        let (_, o, ids) = get(n);
        assert_eq!(o, Outcome::Pass, "{n}");
        assert_eq!(ids, ["extension-event-subscriber-active"], "{n} must be a flagged pass");
    }
    let (_, o, ids) = get("Counted");
    assert_eq!(o, Outcome::Pass, "Counted");
    assert_eq!(
        ids,
        ["extension-event-row-of-any-app", "extension-event-subscriber-active"],
        "Counted"
    );
}

/// Every test passes, and only through assumption `extension-event-row-of-any-app`.
fn assert_rows_of_any_app(out: &[(String, Outcome, Vec<&'static str>)]) {
    assert!(!out.is_empty());
    for (n, o, ids) in out {
        assert_eq!(*o, Outcome::Pass, "{n}");
        assert_eq!(*ids, ["extension-event-row-of-any-app"], "{n} must be a flagged pass");
    }
}

/// The test procedure `name` that checks the row of subscriber `routine` of codeunit `id` against `want` (the columns of
/// corpus:"LT EER Rows"/Dump but the app name) and, when `count` is given, how many rows the codeunit has.
fn ext_event_row_test(name: &str, id: u32, routine: &str, want: &str, count: Option<u32>) -> String {
    let count = count.map_or(String::new(), |n| {
        format!("E.Reset(); E.SetRange(\"Subscriber Codeunit ID\", {id}); if E.Count() <> {n} then Error('count %1', E.Count());")
    });
    format!(
        "  [Test] procedure {name}() var E: Record \"Event Subscription\"; T: Text; begin E.Get({id}, '{routine}');
    T := StrSubstNo('%1;%2;%3;%4;%5;%6;%7;%8', E.\"Event Type\", E.\"Publisher Object Type\", E.\"Publisher Object ID\", E.\"Published Function\", E.Active, E.\"Error Information\", E.\"Subscriber Instance\", E.\"Active Manual Instances\");
    if T <> '{want}' then Error('%1', T); {count} end;\n"
    )
}

fn assert_clean_passes(out: &[(String, Outcome, bool)]) {
    assert!(!out.is_empty());
    for (n, o, flagged) in out {
        assert_eq!(*o, Outcome::Pass, "{n}");
        assert!(!*flagged, "{n} must pass without the assumption");
    }
}

fn assert_refused(out: &[(String, Outcome, bool)]) {
    assert!(!out.is_empty());
    for (n, o, _) in out {
        assert!(matches!(o, Outcome::NotRun(_)), "{n}: {o:?}");
    }
}

/// al-runner #8060, the cells of one app that corpus PR 1412 measures (pinned; corpus:"LT EER Rows"
/// corpus:"LT EER Rows", identical on BC 27.5, 28.5 and 29.0): the whole row of a subscriber to an event that a table, page or report
/// extension declares, an integration event with and without IncludeSender, a business event, a subscriber with both Skip flags
/// true, and a manual subscriber; Count of a codeunit's rows; Active = No and a non-blank Error Information count no row
/// (corpus:"LT EER Rows"/EER_InactiveAndErrorFilters). Each passes without an assumption: the cells are pinned.
#[test]
fn extension_event_subscription_rows_of_one_app() {
    let subs = r#"
codeunit 50101 "EE Table Sub" {
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnTableExtEvent', '', false, false)] local procedure OnInt(Code: Code[10]) begin end;
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnTableExtSenderEvent', '', false, false)] local procedure OnSender(var Sender: Record "EE Row"; Code: Code[10]) begin end;
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnTableExtBusinessEvent', '', false, false)] local procedure OnBusiness(Code: Code[10]) begin end;
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnTableExtEvent', '', true, true)] local procedure OnSkip(Code: Code[10]) begin end; }
codeunit 50102 "EE Page Sub" {
  [EventSubscriber(ObjectType::Page, Page::"EE Card", 'OnPageExtEvent', '', false, false)] local procedure OnPage(Code: Code[10]) begin end; }
codeunit 50103 "EE Report Sub" {
  [EventSubscriber(ObjectType::Report, Report::"EE Report", 'OnReportExtEvent', '', false, false)] local procedure OnReport(Code: Code[10]) begin end; }
codeunit 50104 "EE Manual Sub" { EventSubscriberInstance = Manual;
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnTableExtEvent', '', false, false)] local procedure OnManual(Code: Code[10]) begin end; }
"#;
    let row = |kind: &str, ty: &str, id: u32, f: &str, inst: &str| format!("{kind};{ty};{id};{f};Yes;;{inst};0");
    let tests = [
        ext_event_row_test("TableInt", 50101, "OnInt", &row("Integration", "Table", 50100, "OnTableExtEvent", "Static-Automatic"), Some(4)),
        ext_event_row_test("TableSender", 50101, "OnSender", &row("Integration", "Table", 50100, "OnTableExtSenderEvent", "Static-Automatic"), None),
        ext_event_row_test("TableBusiness", 50101, "OnBusiness", &row("Business", "Table", 50100, "OnTableExtBusinessEvent", "Static-Automatic"), None),
        ext_event_row_test("TableSkip", 50101, "OnSkip", &row("Integration", "Table", 50100, "OnTableExtEvent", "Static-Automatic"), None),
        ext_event_row_test("Page", 50102, "OnPage", &row("Integration", "Page", 50100, "OnPageExtEvent", "Static-Automatic"), Some(1)),
        ext_event_row_test("Report", 50103, "OnReport", &row("Integration", "Report", 50100, "OnReportExtEvent", "Static-Automatic"), Some(1)),
        ext_event_row_test("Manual", 50104, "OnManual", &row("Integration", "Table", 50100, "OnTableExtEvent", "Manual"), None),
        "  [Test] procedure Filters() var E: Record \"Event Subscription\"; begin E.SetRange(\"Subscriber Codeunit ID\", 50101, 50104); E.SetRange(Active, false); if E.Count() <> 0 then Error('inactive');
    E.SetRange(Active); E.SetFilter(\"Error Information\", '<>%1', ''); if E.Count() <> 0 then Error('error'); end;\n".to_string(),
    ]
    .concat();
    let src = format!("{EXT_EVENT_OBJECTS}{subs}codeunit 50000 \"T\" {{ Subtype = Test;\n{tests}}}");
    assert_clean_passes(&ext_event_outcomes(&src, None));
}

/// al-runner #8060, the columns the session changes. Corpus PR 1412 reads "Active Manual Instances" 0 of the manual subscriber
/// with no instance bound (corpus:"LT EER Rows"/EER_TableExtIntegration_ManualSubscriber) and never reads "Number of Calls". On the row a read
/// of "Active Manual Instances" while an instance of the subscriber codeunit is bound refuses (the rest of the row answers, and
/// after the unbind the column reads 0 again), and so do a read of and a filter on "Number of Calls". A codeunit event's
/// subscriber keeps main's answer.
#[test]
fn extension_event_subscription_row_columns_the_session_changes() {
    let subs = r#"
codeunit 50101 "EE Table Sub" {
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnTableExtEvent', '', false, false)] local procedure OnInt(Code: Code[10]) begin end; }
codeunit 50104 "EE Manual Sub" { EventSubscriberInstance = Manual;
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnTableExtEvent', '', false, false)] local procedure OnManual(Code: Code[10]) begin end; }
codeunit 50110 "EE Plain Pub" {
  [IntegrationEvent(false, false)] procedure OnPlain() begin end; }
codeunit 50111 "EE Plain Sub" {
  [EventSubscriber(ObjectType::Codeunit, Codeunit::"EE Plain Pub", 'OnPlain', '', false, false)] local procedure OnPlainSub() begin end; }
"#;
    let tests = r#"
  [Test] procedure BoundRow() var M: Codeunit "EE Manual Sub"; E: Record "Event Subscription"; begin BindSubscription(M); E.Get(50104, 'OnManual'); if E."Published Function" <> 'OnTableExtEvent' then Error('function'); end;
  [Test] procedure BoundInstances() var M: Codeunit "EE Manual Sub"; E: Record "Event Subscription"; begin BindSubscription(M); E.Get(50104, 'OnManual'); if E."Active Manual Instances" <> 1 then Error('instances'); end;
  [Test] procedure Unbound() var M: Codeunit "EE Manual Sub"; E: Record "Event Subscription"; begin BindSubscription(M); UnbindSubscription(M); E.Get(50104, 'OnManual'); if E."Active Manual Instances" <> 0 then Error('instances'); end;
  [Test] procedure Calls() var E: Record "Event Subscription"; begin E.Get(50101, 'OnInt'); if E."Number of Calls" <> 0 then Error('calls'); end;
  [Test] procedure CallsFilter() var E: Record "Event Subscription"; begin E.SetRange("Subscriber Codeunit ID", 50101); E.SetRange("Number of Calls", 0); if E.IsEmpty() then Error('calls'); end;
  [Test] procedure PlainCalls() var E: Record "Event Subscription"; begin E.Get(50111, 'OnPlainSub'); if E."Number of Calls" <> 0 then Error('calls'); end;
"#;
    let src = format!("{EXT_EVENT_OBJECTS}{subs}codeunit 50000 \"T\" {{ Subtype = Test;\n{tests}}}");
    let hits = ext_event_hits(&src, None);
    let out: Vec<_> = hits
        .iter()
        .map(|(n, o, ids)| (n.clone(), o.clone(), !ids.is_empty()))
        .collect();
    let get = |n: &str| out.iter().find(|(x, _, _)| x == n).cloned().expect(n);
    let ids_of = |n: &str| hits.iter().find(|(x, _, _)| x == n).expect(n).2.clone();
    assert_clean_passes(&[get("BoundRow")]);
    // Unbound runs after the refused BoundInstances, a step whose state it shares (ADR-083): it passes, flagged.
    assert_eq!(
        (get("Unbound").1, ids_of("Unbound")),
        (Outcome::Pass, vec!["ran-after-refused-step"]),
        "Unbound runs after a refused test"
    );
    assert_refused(&[get("BoundInstances"), get("Calls"), get("CallsFilter")]);
    assert_eq!(
        (get("PlainCalls").1, ids_of("PlainCalls")),
        (Outcome::Pass, vec!["ran-after-refused-step"]),
        "main's answer; flagged only as a test after a refused one (ADR-083)"
    );
}

/// al-runner #8060, object facts corpus PR 1412 holds by one value each: a table of no TableType (ExtensionEventSubscriptionRows.al
/// :14-24), a Card page (:26-29), a ProcessingOnly report (:41-44), local event procedures (:52-94), subscriber codeunits without
/// Subtype or SingleInstance (:96-150), and the event's name as declared. A Temporary table, a Test subscriber codeunit and a
/// subscriber that writes the name in other case keep main's refusal: no cell of corpus PRs 3116 and 3117 has them.
#[test]
fn extension_event_subscription_row_of_unmeasured_objects_stays_refused() {
    let objects = r#"
table 50200 "EE Temp" { TableType = Temporary; fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { Clustered = true; } } }
tableextension 50200 "EE Temp Ext" extends "EE Temp" {
  [IntegrationEvent(false, false)] local procedure OnTempExtEvent(Code: Code[10]) begin end; }
codeunit 50201 "EE Temp Sub" {
  [EventSubscriber(ObjectType::Table, Database::"EE Temp", 'OnTempExtEvent', '', false, false)] local procedure OnTemp(Code: Code[10]) begin end; }
codeunit 50206 "EE Test Sub" { Subtype = Test;
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnTableExtEvent', '', false, false)] local procedure OnTest(Code: Code[10]) begin end; }
codeunit 50207 "EE Case Sub" {
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'ontableextevent', '', false, false)] local procedure OnCase(Code: Code[10]) begin end; }
"#;
    let tests = [50201, 50206, 50207]
        .into_iter()
        .map(|id| {
            format!(
                "  [Test] procedure Sub{id}() var E: Record \"Event Subscription\"; begin E.SetRange(\"Subscriber Codeunit ID\", {id}); E.SetRange(Active, false); if not E.IsEmpty() then Error('inactive'); end;\n"
            )
        })
        .collect::<String>();
    let src = format!("{EXT_EVENT_OBJECTS}{objects}codeunit 50000 \"T\" {{ Subtype = Test;\n{tests}}}");
    let out = ext_event_outcomes(&src, None);
    assert_eq!(out.len(), 3);
    assert_refused(&out);
}

/// al-runner #8557 (corpus PR 3116, codeunits "EVT EVR Row Matrix Tests" and "EVT EVR Row Access Tests"): a manual
/// subscriber with a Skip flag, one that is also SingleInstance, and business events of any access follow the rule of the
/// row, on a page, a table and a report with a dataset
/// (corpus-pr3116:"EVT EVR Row Access Tests"/ReportExtensionBusinessEvents).
#[test]
fn extension_event_subscription_row_of_manual_and_business_subscribers() {
    let objects = r#"
page 50201 "EE Center" { PageType = RoleCenter; }
pageextension 50201 "EE Center Ext" extends "EE Center" {
  [BusinessEvent(false)] procedure OnOpen() begin end;
  [BusinessEvent(false)] internal procedure OnInside() begin end;
  [BusinessEvent(false)] protected procedure OnDerived() begin end; }
codeunit 50202 "EE Business Sub" {
  [EventSubscriber(ObjectType::Page, Page::"EE Center", 'OnOpen', '', false, false)] local procedure OnOpen() begin end; }
codeunit 50203 "EE Manual Skip Sub" { EventSubscriberInstance = Manual;
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnTableExtEvent', '', true, true)] local procedure OnSkip(Code: Code[10]) begin end; }
codeunit 50204 "EE Manual Single Sub" { EventSubscriberInstance = Manual; SingleInstance = true;
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnTableExtEvent', '', false, false)] local procedure OnSingle(Code: Code[10]) begin end; }
codeunit 50205 "EE Internal Business Sub" {
  [EventSubscriber(ObjectType::Page, Page::"EE Center", 'OnInside', '', false, false)] local procedure OnInside() begin end; }
codeunit 50206 "EE Protected Business Sub" {
  [EventSubscriber(ObjectType::Page, Page::"EE Center", 'OnDerived', '', false, false)] local procedure OnDerived() begin end; }
report 50202 "EE Printed" { dataset { dataitem(I; Integer) { } } }
reportextension 50202 "EE Printed Ext" extends "EE Printed" {
  [BusinessEvent(false)] local procedure OnPrinted() begin end; }
codeunit 50207 "EE Printed Sub" {
  [EventSubscriber(ObjectType::Report, Report::"EE Printed", 'OnPrinted', '', false, false)] local procedure OnPrinted() begin end; }
page 50203 "EE Plain" { SourceTable = "EE Row"; layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } } }
pageextension 50203 "EE Plain Ext" extends "EE Plain" {
  [BusinessEvent(false)] local procedure OnPlain() begin end; }
codeunit 50208 "EE Plain Sub" { SingleInstance = false;
  [EventSubscriber(ObjectType::Page, Page::"EE Plain", 'OnPlain', '', true, false)] local procedure OnPlain() begin end; }
"#;
    let served = [
        (50202, "OnOpen", "Business;Page;50201;OnOpen;Yes;;Static-Automatic"),
        (50203, "OnSkip", "Integration;Table;50100;OnTableExtEvent;Yes;;Manual"),
        (50204, "OnSingle", "Integration;Table;50100;OnTableExtEvent;Yes;;Manual"),
        (50205, "OnInside", "Business;Page;50201;OnInside;Yes;;Static-Automatic"),
        (
            50206,
            "OnDerived",
            "Business;Page;50201;OnDerived;Yes;;Static-Automatic",
        ),
        (
            50207,
            "OnPrinted",
            "Business;Report;50202;OnPrinted;Yes;;Static-Automatic",
        ),
        (50208, "OnPlain", "Business;Page;50203;OnPlain;Yes;;Static-Automatic"),
    ]
    .map(|(id, routine, want)| ext_event_row_test(&format!("Sub{id}"), id, routine, &format!("{want};0"), Some(1)))
    .concat();
    let src = format!("{EXT_EVENT_OBJECTS}{objects}codeunit 50000 \"T\" {{ Subtype = Test;\n{served}}}");
    assert_rows_of_any_app(&ext_event_hits(&src, None));
}

/// al-runner #8060, the reporter's shape (corpus:"LT EER Rows"/EER_TableExtIntegration_BaseTableInOtherApp): a table extension of a table of another
/// app declares an integration event, a subscriber of the extension's app binds to the base table. Pinned, no assumption.
#[test]
fn extension_event_subscription_row_of_a_table_in_another_app() {
    let dep = r#"table 50100 "EE Row" { fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { Clustered = true; } } }"#;
    let main = format!(
        r#"tableextension 50150 "EE Row Ext" extends "EE Row" {{
  [IntegrationEvent(false, false)] local procedure OnTableExtEvent(Code: Code[10]) begin end; }}
codeunit 50151 "EE Table Sub" {{
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnTableExtEvent', '', false, false)] local procedure OnInt(Code: Code[10]) begin end; }}
codeunit 50000 "T" {{ Subtype = Test;
{}  [Test] procedure Inactive() var E: Record "Event Subscription"; begin E.SetRange("Subscriber Codeunit ID", 50151); E.SetRange(Active, false); if not E.IsEmpty() then Error('inactive'); end; }}"#,
        ext_event_row_test(
            "CrossApp",
            50151,
            "OnInt",
            "Integration;Table;50100;OnTableExtEvent;Yes;;Static-Automatic;0",
            Some(1)
        )
    );
    assert_clean_passes(&ext_event_outcomes(&main, Some(dep)));
}

/// al-runner #8557, the whole row and the number of rows in one app: a Worksheet page
/// (corpus-pr3117:"EVT EPK Row Tests"/EventRow_WorksheetPage_Local_Plain_Active), a SingleInstance subscriber
/// (corpus-pr3117:"EVT EPK Row Tests"/EventRow_Table_Local_SingleInstance_Active), a manual subscriber to a Card page's event
/// (corpus-pr3117:"EVT EPK Row Tests"/EventRow_CardPage_Local_Manual_Active), and one Skip flag true
/// (corpus-pr3116:"EVT EVR Row Tests"/EventRow_Document_SkipFlags_PlainSubscriber).
#[test]
fn extension_event_subscription_row_of_the_measured_kinds() {
    let objects = r#"
page 50201 "EE Sheet" { PageType = Worksheet; SourceTable = "EE Row"; layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } } }
pageextension 50201 "EE Sheet Ext" extends "EE Sheet" {
  [IntegrationEvent(false, false)] local procedure OnSheetExtEvent(Code: Code[10]) begin end; }
codeunit 50202 "EE Sheet Sub" {
  [EventSubscriber(ObjectType::Page, Page::"EE Sheet", 'OnSheetExtEvent', '', false, false)] local procedure OnSheet(Code: Code[10]) begin end; }
codeunit 50205 "EE Single Sub" { SingleInstance = true;
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnTableExtEvent', '', false, false)] local procedure OnSingle(Code: Code[10]) begin end; }
codeunit 50104 "EE License Sub" {
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnTableExtEvent', '', true, false)] local procedure OnLicense(Code: Code[10]) begin end; }
codeunit 50105 "EE Manual Page Sub" { EventSubscriberInstance = Manual;
  [EventSubscriber(ObjectType::Page, Page::"EE Card", 'OnPageExtEvent', '', false, false)] local procedure OnManual(Code: Code[10]) begin end; }
"#;
    let tests = [
        (50202, "OnSheet", "Page;50201;OnSheetExtEvent;Yes;;Static-Automatic"),
        (50205, "OnSingle", "Table;50100;OnTableExtEvent;Yes;;Static-Automatic"),
        (50104, "OnLicense", "Table;50100;OnTableExtEvent;Yes;;Static-Automatic"),
        (50105, "OnManual", "Page;50100;OnPageExtEvent;Yes;;Manual"),
    ]
    .map(|(id, routine, want)| ext_event_row_test(routine, id, routine, &format!("Integration;{want};0"), Some(1)))
    .concat();
    let src = format!("{EXT_EVENT_OBJECTS}{objects}codeunit 50000 \"T\" {{ Subtype = Test;\n{tests}}}");
    assert_rows_of_any_app(&ext_event_hits(&src, None));
}

/// al-runner #8060, an integration event with GlobalVarAccess has no cell and keeps main's refusal, also for a filter on
/// Active.
#[test]
fn extension_event_subscription_row_outside_the_measured_cells_stays_refused() {
    let subs = r#"
codeunit 50101 "EE Global Sub" {
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnTableExtGlobalEvent', '', false, false)] local procedure OnGlobal(Code: Code[10]) begin end; }
"#;
    let test = "  [Test] procedure Global() var E: Record \"Event Subscription\"; begin E.SetRange(\"Subscriber Codeunit ID\", 50101); E.SetRange(Active, false); if not E.IsEmpty() then Error('inactive'); end;\n";
    let src = format!("{EXT_EVENT_OBJECTS}{subs}codeunit 50000 \"T\" {{ Subtype = Test;\n{test}}}");
    assert_refused(&ext_event_outcomes(&src, None));
}

/// al-runner #8557: internal events and business events with IncludeSender follow the rule of the row
/// (corpus-pr3116:"EVT EVR Row Access Tests"/TableExtensionBusinessAndInternalEvents).
#[test]
fn extension_event_subscription_row_of_internal_and_sender_events() {
    let subs = r#"
codeunit 50102 "EE Business Sender Sub" {
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnTableExtBusinessSenderEvent', '', false, false)] local procedure OnBusiness(var Sender: Record "EE Row"; Code: Code[10]) begin end; }
codeunit 50103 "EE Internal Sub" {
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnTableExtInternalEvent', '', false, false)] local procedure OnInternal(Code: Code[10]) begin end; }
"#;
    let tests = [
        (
            50102,
            "OnBusiness",
            "Business;Table;50100;OnTableExtBusinessSenderEvent",
        ),
        (50103, "OnInternal", "Internal;Table;50100;OnTableExtInternalEvent"),
    ]
    .map(|(id, routine, want)| {
        ext_event_row_test(
            routine,
            id,
            routine,
            &format!("{want};Yes;;Static-Automatic;0"),
            Some(1),
        )
    })
    .concat();
    let src = format!("{EXT_EVENT_OBJECTS}{subs}codeunit 50000 \"T\" {{ Subtype = Test;\n{tests}}}");
    assert_rows_of_any_app(&ext_event_hits(&src, None));
}

/// al-runner #8557: the access modifier, IncludeSender, the subscriber's app and the base object's app do not change the row
/// (corpus PR 2787). The table and report extensions are in the dependency, the subscribers in the main app; the page
/// extension is in the main app, over a page of the dependency.
#[test]
fn extension_event_subscription_row_of_a_subscriber_in_another_app() {
    let dep = r#"table 50100 "EE Row" { fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { Clustered = true; } } }
page 50100 "EE Card" { PageType = Card; SourceTable = "EE Row"; layout { area(Content) { field(Code; Rec.Code) { } } } }
report 50100 "EE Report" { ProcessingOnly = true; dataset { dataitem(I; Integer) { } } }
tableextension 50120 "EE Row Ext" extends "EE Row" {
  [IntegrationEvent(true, false)] internal procedure OnInternalSender(Code: Code[10]) begin end;
  [IntegrationEvent(false, false)] procedure OnPublicEvent(Code: Code[10]) begin end;
  [BusinessEvent(false)] local procedure OnBusinessEvent(Code: Code[10]) begin end; }
reportextension 50120 "EE Report Ext" extends "EE Report" {
  [IntegrationEvent(false, false)] local procedure OnReportExtEvent(Code: Code[10]) begin end; }"#;
    let row = |kind: &str, object: &str, id: u32, event: &str| {
        format!("{kind};{object};{id};{event};Yes;;Static-Automatic;0")
    };
    let main = format!(
        r#"pageextension 50120 "EE Card Ext" extends "EE Card" {{
  [IntegrationEvent(false, false)] internal procedure OnCardEvent(Code: Code[10]) begin end; }}
codeunit 50151 "EE Other App Sub" {{
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnInternalSender', '', false, false)] local procedure OnSender(var Sender: Record "EE Row"; Code: Code[10]) begin end;
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnPublicEvent', '', true, true)] local procedure OnPub(Code: Code[10]) begin end;
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnBusinessEvent', '', false, false)] local procedure OnBusiness(Code: Code[10]) begin end; }}
codeunit 50152 "EE Card Sub" {{
  [EventSubscriber(ObjectType::Page, Page::"EE Card", 'OnCardEvent', '', false, false)] local procedure OnCard(Code: Code[10]) begin end; }}
codeunit 50153 "EE Report Sub" {{
  [EventSubscriber(ObjectType::Report, Report::"EE Report", 'OnReportExtEvent', '', false, false)] local procedure OnReport(Code: Code[10]) begin end; }}
codeunit 50000 "T" {{ Subtype = Test;
{}{}{}  [Test] procedure ReportExt() var E: Record "Event Subscription"; begin E.SetRange("Subscriber Codeunit ID", 50153); E.SetRange(Active, false); if not E.IsEmpty() then Error('inactive'); end; }}"#,
        ext_event_row_test(
            "InternalSender",
            50151,
            "OnSender",
            &row("Integration", "Table", 50100, "OnInternalSender"),
            Some(3)
        ),
        ext_event_row_test(
            "Business",
            50151,
            "OnBusiness",
            &row("Business", "Table", 50100, "OnBusinessEvent"),
            None
        ),
        ext_event_row_test(
            "Card",
            50152,
            "OnCard",
            &row("Integration", "Page", 50100, "OnCardEvent"),
            Some(1)
        ),
    );
    let out = ext_event_hits(&main, Some(dep));
    assert_eq!(out.len(), 4);
    assert_rows_of_any_app(&out);
}

/// al-runner #8557: a table of another app, an extension with an `internal` event with IncludeSender, a subscriber of the
/// extension's app.
#[test]
fn extension_event_subscription_row_of_an_internal_sender_event_on_a_table_of_another_app() {
    let dep = r#"table 50100 "EE Row" { fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { Clustered = true; } } }"#;
    let main = format!(
        r#"tableextension 50150 "EE Row Ext" extends "EE Row" {{
  [IntegrationEvent(true, false)] internal procedure OnInternalSender(Code: Code[10]) begin end; }}
codeunit 50151 "EE Table Sub" {{
  [EventSubscriber(ObjectType::Table, Database::"EE Row", 'OnInternalSender', '', false, false)] local procedure OnSender(var Sender: Record "EE Row"; Code: Code[10]) begin end; }}
codeunit 50000 "T" {{ Subtype = Test;
{}}}"#,
        ext_event_row_test(
            "InternalSender",
            50151,
            "OnSender",
            "Integration;Table;50100;OnInternalSender;Yes;;Static-Automatic;0",
            Some(1)
        )
    );
    for (n, o, ids) in ext_event_hits(&main, Some(dep)) {
        assert_eq!(o, Outcome::Pass, "{n}");
        assert_eq!(ids, ["extension-event-row-of-any-app"], "{n} must be a flagged pass");
    }
}

/// al-runner #8060, a cell only Microsoft's Tests-Misc measures and no probe holds: a page extension of a dependency's page
/// declares the event, a subscriber of the same app with SkipOnMissingLicense and SkipOnMissingPermission true (Base
/// Application's "Serv. Integration Mgt." on System Application's ListPart "Retention Policy Setup Lines"). The reads codeunit
/// 134299 makes are flagged passes ([`assert_tests_misc_cell`]). A Card page of another app and a Card page of the same app,
/// both flags true, follow the rule of any app: the page type and the apps are cells of corpus PR 3117, the flags of corpus
/// PR 2787 (corpus-pr2787:"EVT ESX Row Tests"/EventRow_XaTable_SkipFlags_Active).
#[test]
fn extension_event_subscription_row_of_a_page_in_another_app() {
    let dep = r#"table 50100 "EE Row" { fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { Clustered = true; } } }
page 50100 "EE Card" { PageType = ListPart; SourceTable = "EE Row"; layout { area(Content) { field(Code; Rec.Code) { } } } }"#;
    let main = r#"pageextension 50150 "EE Card Ext" extends "EE Card" {
  [IntegrationEvent(false, false)] local procedure OnPageExtEvent(Code: Code[10]) begin end; }
codeunit 50151 "EE Measured Sub" {
  [EventSubscriber(ObjectType::Page, Page::"EE Card", 'OnPageExtEvent', '', true, true)] local procedure OnPageExt(Code: Code[10]) begin end; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Inactive() var E: Record "Event Subscription"; begin E.SetRange("Subscriber Codeunit ID", 50151); E.SetRange(Active, false); if not E.IsEmpty() then Error('inactive'); end;
  [Test] procedure NoErrors() var E: Record "Event Subscription"; begin E.SetRange("Subscriber Codeunit ID", 50151); E.SetFilter("Error Information", '<>%1', ''); if E.Count() <> 0 then Error('errors'); end;
  [Test] procedure Counted() var E: Record "Event Subscription"; begin E.SetRange("Subscriber Codeunit ID", 50151); if E.Count() <> 1 then Error('count'); end; }"#;
    assert_tests_misc_cell(&ext_event_hits(main, Some(dep)));
    let card = dep.replace("PageType = ListPart", "PageType = Card");
    assert_rows_of_any_app(&ext_event_hits(main, Some(&card)));
    let src = format!(
        r#"{EXT_EVENT_OBJECTS}
codeunit 50101 "EE Page Sub" {{
  [EventSubscriber(ObjectType::Page, Page::"EE Card", 'OnPageExtEvent', '', true, true)] local procedure OnPageExt(Code: Code[10]) begin end; }}
codeunit 50000 "T" {{ Subtype = Test;
  [Test] procedure OneAppFlagsTrue() var E: Record "Event Subscription"; begin E.SetRange("Subscriber Codeunit ID", 50101); E.SetRange(Active, false); if not E.IsEmpty() then Error('inactive'); end; }}"#
    );
    assert_rows_of_any_app(&ext_event_hits(&src, None));
}

/// al-runner #8060 and #9625: a page extension of a List page of the same app declares the event, a subscriber of that app with
/// both Skip flags false (Base Application's "Check Dimensions".OnOpenRelatedRecord on "Error Messages", pageextension 705, a
/// Tests-Misc cell). Corpus PR 1947 measures the whole row (events/extension-events/ExtensionEventSubscriptionList.al:115), so
/// every read, the count too, is a pass flagged by assumption `extension-event-subscriber-active`.
#[test]
fn extension_event_subscription_row_of_a_list_page_of_the_same_app() {
    let src = r#"table 50100 "EE Row" { fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { Clustered = true; } } }
page 50100 "EE List" { PageType = List; SourceTable = "EE Row"; layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } } }
pageextension 50150 "EE List Ext" extends "EE List" {
  [IntegrationEvent(false, false)] local procedure OnListExtEvent(Code: Code[10]) begin end; }
codeunit 50151 "EE List Sub" {
  [EventSubscriber(ObjectType::Page, Page::"EE List", 'OnListExtEvent', '', false, false)] local procedure OnListExt(Code: Code[10]) begin end; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Inactive() var E: Record "Event Subscription"; begin E.SetRange("Subscriber Codeunit ID", 50151); E.SetRange(Active, false); if not E.IsEmpty() then Error('inactive'); end;
  [Test] procedure NoErrors() var E: Record "Event Subscription"; begin E.SetRange("Subscriber Codeunit ID", 50151); E.SetFilter("Error Information", '<>%1', ''); if E.Count() <> 0 then Error('errors'); end;
  [Test] procedure Counted() var E: Record "Event Subscription"; begin E.SetRange("Subscriber Codeunit ID", 50151); if E.Count() <> 1 then Error('count'); end; }"#;
    for (n, o, ids) in ext_event_hits(src, None) {
        assert_eq!(o, Outcome::Pass, "{n}");
        assert_eq!(ids, ["extension-event-subscriber-active"], "{n} must be a flagged pass");
    }
}

/// al-runner issue 8557: a page extension of a dependency app declares the event and nothing else uses the page, so only the
/// read of Event Subscription asks for the extension's shape (corpus PR 2787, codeunit 80094).
#[test]
fn extension_event_subscription_row_of_a_dependency_page_extension_of_an_unused_page() {
    let dep = r#"table 50100 "EE Row" { fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { Clustered = true; } } }
page 50100 "EE Card" { PageType = Card; SourceTable = "EE Row"; layout { area(Content) { field(Code; Rec.Code) { } } } }
pageextension 50150 "EE Card Ext" extends "EE Card" {
  [IntegrationEvent(false, false)] procedure OnDepPageEvent(Code: Code[10]) begin end; }"#;
    let main = format!(
        r#"codeunit 50151 "EE Page Sub" {{
  [EventSubscriber(ObjectType::Page, Page::"EE Card", 'OnDepPageEvent', '', false, false)] local procedure OnDep(Code: Code[10]) begin end; }}
codeunit 50000 "T" {{ Subtype = Test;
{}}}"#,
        ext_event_row_test(
            "DependencyPage",
            50151,
            "OnDep",
            "Integration;Page;50100;OnDepPageEvent;Yes;;Static-Automatic;0",
            Some(1)
        )
    );
    for (n, o, ids) in ext_event_hits(&main, Some(dep)) {
        assert_eq!(o, Outcome::Pass, "{n}");
        assert_eq!(ids, ["extension-event-row-of-any-app"], "{n} must be a flagged pass");
    }
    // A List page's cell rests on corpus PR 1947 too: every read of the row carries both ids.
    let list = dep.replace("PageType = Card", "PageType = List");
    for (n, o, ids) in ext_event_hits(&main, Some(&list)) {
        assert_eq!(o, Outcome::Pass, "{n}");
        assert_eq!(
            ids,
            ["extension-event-row-of-any-app", "extension-event-subscriber-active"],
            "{n}"
        );
    }
}

// reports/runtime/Y6TenantReportLayoutRows.al:16-89 (corpus master): Tenant Report Layout holds no row of a
// report of the app under test on a fresh tenant; a row whose Layout is the report's own RDLC layout (Report.RdlcLayout) inserts
// (true), keeps a blank Company Name and MIME Type and the null App ID, and a second Insert answers false. The rows a fresh
// tenant holds for other reports, and an Insert of another layout, are not pinned.
#[test]
fn tenant_report_layout_takes_a_row_with_the_reports_own_rdlc_layout() {
    let main = r#"
report 50001 "R" { DefaultRenderingLayout = L; dataset { dataitem(I; Integer) { } } rendering { layout(L) { Type = RDLC; LayoutFile = './r.rdlc'; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Fresh() var L: Record "Tenant Report Layout"; begin L.SetRange("Report ID", 50001);
    if L.Count() <> 0 then Error('count'); if L.FindFirst() then Error('first'); end;
  [Test] procedure Insert() var L: Record "Tenant Report Layout"; InS: InStream; begin
    L.Init(); L."Report ID" := 50001; L.Name := 'N'; L."Layout Format" := L."Layout Format"::RDLC;
    Report.RdlcLayout(50001, InS); L.Layout.ImportStream(InS, 'x');
    if not L.Layout.HasValue() then Error('value');
    if not L.Insert() then Error('insert'); L.SetRange("Report ID", 50001); if L.Count() <> 1 then Error('rows');
    L.FindFirst(); if (L."Company Name" <> '') or (L."MIME Type" <> '') or not IsNullGuid(L."App ID") then Error('stored');
    if L.Insert() then Error('second'); L.DeleteAll(); if L.Count() <> 0 then Error('deleted'); end;
  [Test] procedure Unfiltered() var L: Record "Tenant Report Layout"; begin if L.Count() = 0 then; end;
  [Test] procedure OtherLayout() var L: Record "Tenant Report Layout"; begin
    L.Init(); L."Report ID" := 50001; L.Name := 'N'; L."Layout Format" := L."Layout Format"::RDLC; L.Insert(); end;
  [Test] procedure WordRow() var L: Record "Tenant Report Layout"; begin
    L.Init(); L."Report ID" := 50001; L.Name := 'N'; L."Layout Format" := L."Layout Format"::Word; L.Insert(); end;
  [Test] procedure OtherReport() var L: Record "Tenant Report Layout"; InS: InStream; begin
    L.Init(); L."Report ID" := 1306; L.Name := 'N'; L."Layout Format" := L."Layout Format"::RDLC;
    Report.RdlcLayout(50001, InS); L.Layout.ImportStream(InS, 'x'); L.Insert(); end;
}"#;
    let rdlc = b"<?xml version=\"1.0\"?><Report xmlns=\"http://schemas.microsoft.com/sqlserver/reporting/2016/01/reportdefinition\"></Report>".to_vec();
    let (engine, l) = engine_with_layouts(
        "main",
        main,
        None,
        al_sema::check::Roots::default(),
        "27.5.0.0",
        vec![("r.rdlc".into(), rdlc)],
        None,
    );
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == "T")
        .expect("test codeunit T");
    let o = run_codeunit(&engine, &l, oi);
    passes(&o, "Fresh");
    passes(&o, "Insert");
    // corpus:"LT TRL Resource Rows"/FreshTenant_AllRows: a fresh tenant holds no row, filtered or not.
    passes(&o, "Unfiltered");
    assert!(not_run(&o, "OtherLayout").contains("Tenant Report Layout"));
    // The refusal names which part of the row is not pinned (al-runner issue 6924: waldo's 173 tests insert Word rows).
    assert!(
        not_run(&o, "WordRow").contains("a row without a Layout"),
        "{}",
        not_run(&o, "WordRow")
    );
    assert!(
        not_run(&o, "OtherReport").contains("a report the app and its dependencies do not declare"),
        "{}",
        not_run(&o, "OtherReport")
    );
}

// corpus:"LT TRL Resource Rows" (corpus master, al-runner issue 6924, waldo): Insert of a Tenant Report Layout row with a
// Word or Custom layout takes the row, reads back its pinned fields (Custom as External), Get and SetRange find it by name,
// Delete removes it; the stored bytes of a Word row are rewritten by BC (not pinned), so a look at them is refused, while a
// Custom row gives its bytes back unchanged (corpus:"LT TRL Resource Rows"/Insert_Custom_NoType_MsReport, corpus:"LT TRL Resource Rows"/Insert_Custom_UnknownType_MsReport).
#[test]
fn tenant_report_layout_takes_word_and_custom_rows() {
    let main = r#"
report 50001 "R" { DefaultRenderingLayout = D; dataset { dataitem(I; Integer) { } } rendering { layout(D) { Type = Word; LayoutFile = './r.docx'; } } }
table 50002 "Holder" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 50000 "T" { Subtype = Test;
  local procedure Row(var L: Record "Tenant Report Layout"; Kind: Option; Name: Text[250])
  var InS: InStream; begin
    L.Init(); L."Report ID" := 50001; L.Name := Name; L."Layout Format" := Kind;
    if not Report.WordLayout(50001, InS) then Error('stream'); L.Layout.ImportStream(InS, 'x'); end;
  [Test] procedure WordRow() var L: Record "Tenant Report Layout"; R: Record "Tenant Report Layout"; begin
    Row(L, L."Layout Format"::Word, 'W'); if not L.Insert() then Error('insert');
    if R.Count() <> 1 then Error('count'); if not R.Get(50001, 'W') then Error('get');
    if (Format(R."Layout Format") <> 'Word') or (R."Company Name" <> '') or (R."MIME Type" <> '') or (R.Description <> '') or not IsNullGuid(R."App ID") or not R.Layout.HasValue() then Error('stored');
    R.SetRange(Name, 'W'); if not R.FindFirst() then Error('find'); R.Delete(); if R.Count() <> 0 then Error('deleted'); end;
  [Test] procedure WordExport() var L: Record "Tenant Report Layout"; R: Record "Tenant Report Layout"; H: Record "Holder" temporary; O: OutStream; begin
    Row(L, L."Layout Format"::Word, 'W2'); L.Insert(); R.Get(50001, 'W2'); H.Data.CreateOutStream(O); R.Layout.ExportStream(O); H.CalcFields(Data); if H.Data.Length() = 0 then; end;
  [Test] procedure CustomRow() var L: Record "Tenant Report Layout"; R: Record "Tenant Report Layout"; H: Record "Holder" temporary; O: OutStream; begin
    Row(L, L."Layout Format"::Custom, 'C'); if not L.Insert() then Error('insert');
    R.Get(50001, 'C'); if Format(R."Layout Format") <> 'External' then Error('format %1', Format(R."Layout Format"));
    H.Data.CreateOutStream(O); if not R.Layout.ExportStream(O) then Error('export'); if H.Data.Length() <> 3 then Error('length'); end;
  [Test] procedure BadBytes() var L: Record "Tenant Report Layout"; InS: InStream; begin
    L.Init(); L."Report ID" := 50001; L.Name := 'B'; L."Layout Format" := L."Layout Format"::Excel;
    if Report.WordLayout(50001, InS) then; L.Layout.ImportStream(InS, 'x'); L."Layout Format" := L."Layout Format"::RDLC; L.Insert(); end;
}"#;
    let (engine, l) = engine_with_layouts(
        "main",
        main,
        None,
        al_sema::check::Roots::default(),
        "27.5.0.0",
        vec![("r.docx".into(), b"PK\x03".to_vec())],
        None,
    );
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == "T")
        .expect("test codeunit T");
    let o = run_codeunit(&engine, &l, oi);
    passes(&o, "WordRow");
    passes(&o, "CustomRow");
    assert!(
        not_run(&o, "WordExport").contains("stored layout bytes of a Tenant Report Layout row"),
        "{}",
        not_run(&o, "WordExport")
    );
    assert!(
        not_run(&o, "BadBytes").contains("do not match its format"),
        "{}",
        not_run(&o, "BadBytes")
    );
}

// Gap cycle G9: a user-defined layout (a Tenant Report Layout row) is a row of Report Layout List: Caption the layout's name,
// Runtime Package ID and Application ID the null guid, Description as stored, Report Name the report's Caption, Layout
// Publisher blank, User Defined Yes, ReportIsInstalled Yes (corpus:"LT UG Report Layout List"
// Y17_ReportLayoutList_UserDefinedRow, corpus master 97c29f86).
#[test]
fn a_tenant_report_layout_row_is_a_user_defined_row_of_report_layout_list() {
    let main = r#"
report 50001 "R" { Caption = 'R Caption'; DefaultRenderingLayout = L; dataset { dataitem(I; Integer) { } } rendering { layout(L) { Type = RDLC; LayoutFile = './r.rdlc'; } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure UserRow() var L: Record "Tenant Report Layout"; R: Record "Report Layout List"; InS: InStream; begin
    L.Init(); L."Report ID" := 50001; L.Name := 'User'; L."Layout Format" := L."Layout Format"::RDLC; L.Description := 'Desc';
    Report.RdlcLayout(50001, InS); L.Layout.ImportStream(InS, 'x'); L.Insert();
    R.SetRange("Report ID", 50001); if R.Count() <> 2 then Error('count %1', R.Count());
    R.SetRange(Name, 'User'); R.FindFirst();
    if R.Caption <> 'User' then Error('caption %1', R.Caption);
    if not IsNullGuid(R."Runtime Package ID") or not IsNullGuid(R."Application ID") then Error('ids');
    if R.Description <> 'Desc' then Error('description %1', R.Description);
    if R."Report Name" <> 'R Caption' then Error('report name %1', R."Report Name");
    if R."Layout Publisher" <> '' then Error('publisher %1', R."Layout Publisher");
    if not R."User Defined" or not R.ReportIsInstalled then Error('flags');
    if R."Layout Format" <> R."Layout Format"::RDLC then Error('format');
    if (R.CaptionML <> '') or (R."MIME Type" <> '') or not IsNullGuid(R."Custom Type") then Error('blank');
    L.SetRange("Report ID", 50001); L.DeleteAll(); R.SetRange(Name); if R.Count() <> 1 then Error('after delete %1', R.Count()); end;
}"#;
    let rdlc = b"<?xml version=\"1.0\"?><Report xmlns=\"http://schemas.microsoft.com/sqlserver/reporting/2016/01/reportdefinition\"></Report>".to_vec();
    let (engine, l) = engine_with_layouts(
        "main",
        main,
        None,
        al_sema::check::Roots::default(),
        "27.5.0.0",
        vec![("r.rdlc".into(), rdlc)],
        None,
    );
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == "T")
        .expect("test codeunit T");
    let o = run_codeunit(&engine, &l, oi);
    passes(&o, "UserRow");
}

// On the corpus containers every read and every insert of the agent tables fails with the agent service's error, code DB:Ok,
// and leaves no write transaction, from this app as from the System Application's Agent API: Agent (FindSet with a filter,
// FindFirst, IsEmpty, Count, FindLast, Get, Insert(true), Insert()), Agent Task (FindSet, Count, Get, Insert), Agent Task
// Message (FindSet, Insert) and Agent Access Control (FindSet) (onprem corpus:"LT Y35 Agent Direct"
// C302_AgentDirect_FindSetFiltered, _Reads, _Inserts; corpus:"LT Y35 Agent Api" C302_AgentTaskDirect_Reads,
// _Inserts, C302_AgentApi_Create). A temporary record is an ordinary temporary table. Other operations stay refused.
#[test]
fn every_read_and_insert_of_the_agent_tables_reports_agents_unavailable() {
    let unavailable = "Agents are temporarily unavailable. Please try again later. You can check the Business Central Admin Center and Microsoft 365 Service Health dashboard for updates.";
    let src = format!(
        r#"codeunit 50000 "T" {{ Subtype = Test;
  local procedure Check(Ran: Boolean) begin
      if Ran then Error('no error');
      if GetLastErrorText() <> '{unavailable}' then Error(GetLastErrorText());
      if GetLastErrorCode() <> 'DB:Ok' then Error(GetLastErrorCode());
      if Database.IsInWriteTransaction() then Error('write transaction');
      ClearLastError();
  end;
  [TryFunction] local procedure AgentFindSet() var A: Record Agent; begin A.SetFilter("User Name", '%1|%2', 'A', 'B'); A.FindSet(); end;
  [TryFunction] local procedure AgentFindFirst() var A: Record Agent; begin A.SetFilter("User Name", 'X'); A.FindFirst(); end;
  [TryFunction] local procedure AgentFindLast() var A: Record Agent; begin A.FindLast(); end;
  [TryFunction] local procedure AgentIsEmpty() var A: Record Agent; begin if A.IsEmpty() then; end;
  [TryFunction] local procedure AgentCount() var A: Record Agent; begin if A.Count() = 0 then; end;
  [TryFunction] local procedure AgentGet() var A: Record Agent; begin if A.Get(CreateGuid()) then; end;
  [TryFunction] local procedure TaskFindSet() var T: Record "Agent Task"; begin if T.FindSet() then; end;
  [TryFunction] local procedure TaskCount() var T: Record "Agent Task"; begin if T.Count() = 0 then; end;
  [TryFunction] local procedure TaskGet() var T: Record "Agent Task"; begin if T.Get(1) then; end;
  [TryFunction] local procedure MessageFindSet() var M: Record "Agent Task Message"; begin if M.FindSet() then; end;
  [TryFunction] local procedure AccessFindSet() var C: Record "Agent Access Control"; begin if C.FindSet() then; end;
  [Test] procedure Reads() begin
      Check(AgentFindSet()); Check(AgentFindFirst()); Check(AgentFindLast()); Check(AgentIsEmpty()); Check(AgentCount());
      Check(AgentGet()); Check(TaskFindSet()); Check(TaskCount()); Check(TaskGet()); Check(MessageFindSet()); Check(AccessFindSet());
  end;
  [Test] procedure Inserts() var A: Record Agent; T: Record "Agent Task"; M: Record "Agent Task Message"; begin
      A.Init(); A."User Name" := 'LT'; asserterror A.Insert(true); Check(false);
      asserterror A.Insert(); Check(false);
      asserterror T.Insert(); Check(false);
      asserterror M.Insert(); Check(false);
  end;
  [Test] procedure Temporary() var A: Record Agent temporary; begin A.Init(); A."User Name" := 'LT'; A.Insert(); if not A.FindFirst() then Error('temp'); end;
  [Test] procedure ModifyStaysRefused() var A: Record Agent; begin A.Modify(); end; }}"#
    );
    let o = outcomes(&src);
    for t in ["Reads", "Inserts", "Temporary"] {
        passes(&o, t);
    }
    assert!(not_run(&o, "ModifyStaysRefused").contains("has no provider"), "{o:?}");
    let o = outcomes_app("ms-sysapp", &src, al_sema::check::Roots::default());
    for t in ["Reads", "Inserts"] {
        passes(&o, t);
    }
}

// Webhook Subscription, Webhook Notification, MCP Configuration Tool and Privacy Notice Approval are ordinary stored tables,
// empty on the corpus containers (corpus master onprem metadata/platform-tables/Y35StoredTables.al, main
// corpus:"LT Y35 Privacy Approval"). The platform fills a blank "Application ID" of a webhook
// subscription with 'NAV' (C303_Webhook_RowsAndWrites); one AL sets is not pinned. A Delete of an MCP Configuration that has
// tools deletes them on BC 27.5 and keeps them from BC 28 (C303_McpTool_ParentChecks): on the BC 27 table set (the tool table
// has no "API Version") it is refused. Privacy Notice's FlowFields read the approvals per exact User SID (C303_PrivacyNotice_
// FlowFields).
#[test]
fn the_webhook_mcp_tool_and_privacy_approval_tables_are_stored() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure Webhook() var S: Record "Webhook Subscription"; R: Record "Webhook Subscription"; begin
      if not S.IsEmpty() then Error('start');
      S."Subscription ID" := 'A'; S.Endpoint := 'e'; S."Created By" := 'X PAYPAL Y'; if not S.Insert() then Error('insert');
      if S.Insert() then Error('duplicate');
      R.Get('A', 'e'); if R."Application ID" <> 'NAV' then Error('%1', R."Application ID");
      R.SetFilter("Created By", '@*paypal*'); if R.Count() <> 1 then Error('filter'); R.Reset(); R.DeleteAll(); if not R.IsEmpty() then Error('left'); end;
  [Test] procedure WebhookAppId() var S: Record "Webhook Subscription"; begin S."Subscription ID" := 'B'; S."Application ID" := 'OWN'; S.Insert(); end;
  [Test] procedure Notification() var N: Record "Webhook Notification"; begin N.ID := CreateGuid(); N."Subscription ID" := 'S'; N."Sequence Number" := 7; N.Insert(); N.Reset(); if N.Count() <> 1 then Error('count'); end;
  [Test] procedure Tool() var T: Record "MCP Configuration Tool"; R: Record "MCP Configuration Tool"; begin
      T.ID := CreateGuid(); T."Object Type" := T."Object Type"::Page; T."Object ID" := 1; T."Allow Read" := true; T.Insert();
      if not R.GetBySystemId(T.SystemId) then Error('systemid'); R."Allow Delete" := true; R.Modify(); R.SetRange(ID, T.ID); R.ModifyAll("Allow Read", false);
      R.Get(T.ID, T."Object Type", 1); if R."Allow Read" or not R."Allow Delete" then Error('row'); R.Delete(); end;
  [Test] procedure ConfigDeleteWithTools() var C: Record "MCP Configuration"; T: Record "MCP Configuration Tool"; begin
      C.Name := 'LT'; C.Insert(); T.ID := C.SystemId; T."Object ID" := 1; T.Insert(); C.Delete(); end;
  [Test] procedure ConfigDeleteWithoutTools() var C: Record "MCP Configuration"; begin C.Name := 'LT'; C.Insert(); C.Delete(); end;
  [Test] procedure Approval() var A: Record "Privacy Notice Approval"; N: Record "Privacy Notice"; Admin: Guid; begin
      N.ID := 'LT'; N.Insert(); A.ID := 'LT'; A."User SID" := Admin; A.Approved := true; A.Insert();
      if not IsNullGuid(A."Approver User SID") then Error('approver');
      N.SetRange("User SID Filter", Admin); N.CalcFields(Enabled, Disabled); if not N.Enabled or N.Disabled then Error('admin');
      N.SetRange("User SID Filter", UserSecurityId()); N.CalcFields(Enabled, Disabled); if N.Enabled or N.Disabled then Error('user');
      A.SetRange(ID, 'LT'); A.DeleteAll(); if not A.IsEmpty() then Error('left'); end; }"#,
    );
    for t in [
        "Webhook",
        "Notification",
        "Tool",
        "ConfigDeleteWithoutTools",
        "Approval",
    ] {
        passes(&o, t);
    }
    assert!(not_run(&o, "WebhookAppId").contains("Application ID"), "{o:?}");
    assert!(
        not_run(&o, "ConfigDeleteWithTools").contains("MCP Configuration"),
        "{o:?}"
    );
}

/// al-runner issue 6716: a page whose source table BC 29 ships twice under one id (Base Application's `ObsoleteState =
/// Moved` copy and its Business Foundation target) reads its view against the target. The moved copy is not in the
/// runtime app (corpus:"LT AW Moved Tests"/MovedTable_OwnApp_ReadAndWrite, corpus:"LT AW Moved Tests"/MovedTable_BaseApp_NoSeries_AllObjRows), so its fields never stand in for the target's.
#[test]
fn page_metadata_reads_the_source_table_view_against_the_table_a_moved_copy_points_to() {
    let o = outcomes_over(
        "main",
        r#"table 231 "Reason Code" { ObsoleteState = Moved; MovedTo = 'f3552374-a1f2-4356-848e-196002525837';
  fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { Clustered = true; } } }
page 50002 "Reasons" { PageType = List; SourceTable = "Reason Code"; SourceTableView = where(Description = const('X'));
  layout { area(Content) { repeater(R) { field(C; Rec.Code) { } } } } }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure View() var M: Record "Page Metadata"; begin
    M.Get(50002); if M.SourceTableView = '' then Error('no view'); if M.SourceTable <> 231 then Error('table %1', M.SourceTable); end; }"#,
        Some(
            r#"table 231 "Reason Code" { fields { field(1; Code; Code[10]) { } field(2; Description; Text[100]) { } }
  keys { key(PK; Code) { Clustered = true; } } }"#,
        ),
        al_sema::check::Roots::default(),
        "29.0.0.0",
    );
    passes(&o, "View");
}

/// al-runner issue 6662: a User whose "Authentication Email" is a formatted Guid ('{...}@EXAMPLE.COM') was refused as not
/// pinned. Corpus writer Y66 measured it on real BC 27.5, 28.5 and 29.0: the insert succeeds and the address is kept as given
/// (corpus:"LT Y66 Auth Email Local Part"/Y66_AuthEmail_ReporterShape, corpus branch
/// pinned since corpus master 34ca226f). The reporter's snippet, plus a read
/// back, on BC 29 and 27.
#[test]
fn a_user_whose_authentication_email_has_a_formatted_guid_local_part_is_inserted_and_kept() {
    let main = r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure ReporterShape()
  var User: Record User; Reader: Record User;
  begin
    User.Init();
    User."User Name" := CopyStr(Format(CreateGuid()), 1, MaxStrLen(User."User Name"));
    User."Authentication Email" := User."User Name" + '@' + 'EXAMPLE.COM';
    User."User Security ID" := CreateGuid();
    User.Insert();
    Reader.Get(User."User Security ID");
    if Reader."Authentication Email" <> User."User Name" + '@EXAMPLE.COM' then
      Error('stored %1', Reader."Authentication Email");
  end; }"#;
    for bc in ["29.0.0.0", "27.5.0.0"] {
        let o = outcomes_bc("main", main, al_sema::check::Roots::default(), bc);
        assert_eq!(o, vec![("ReporterShape".to_string(), Outcome::Pass)], "{bc}");
    }
}

// reports/request-page/Y86LayoutStreams.al:82 Y86_RdlcLayout_StreamIsTheFile and :230
// Y86_RdlcLayout_FieldsSectionFollowsTheDataset: the Report.RdlcLayout stream is the layout file with its Fields list replaced by
// the report's columns (`<Fields />` for none), in the file's indent and CRLF line ends.
#[test]
fn the_rdlc_layout_stream_carries_the_report_columns_in_its_fields_list() {
    let main = r#"
report 50001 "NoCols" { DefaultRenderingLayout = L; dataset { dataitem(I; Integer) { } } rendering { layout(L) { Type = RDLC; LayoutFile = './r.rdlc'; } } }
report 50002 "Cols" { DefaultRenderingLayout = L; dataset { dataitem(I; Integer) { column(NumberCol; I.Number) { } column(TextCol; 'abc') { } } } rendering { layout(L) { Type = RDLC; LayoutFile = './r.rdlc'; } } }
report 50003 "Dec" { DefaultRenderingLayout = L; dataset { dataitem(I; Integer) { column(Amt; 1.5) { } } } rendering { layout(L) { Type = RDLC; LayoutFile = './r.rdlc'; } } }
codeunit 50000 "T" { Subtype = Test;
  local procedure Lines(Id: Integer): Text var InS: InStream; Line: Text; All: Text; begin Report.RdlcLayout(Id, InS); while not InS.EOS() do begin InS.ReadText(Line); All += Line + '|'; end; exit(All); end;
  [Test] procedure NoColumns() begin if Lines(50001) <> '<Report>|  <DataSets>|      <Fields />|    </DataSet>|</Report>|' then Error(Lines(50001)); end;
  [Test] procedure Columns() begin
    if Lines(50002) <> '<Report>|  <DataSets>|      <Fields>|        <Field Name="NumberCol">|          <DataField>NumberCol</DataField>|        </Field>|        <Field Name="TextCol">|          <DataField>TextCol</DataField>|        </Field>|      </Fields>|    </DataSet>|</Report>|' then Error(Lines(50002)); end;
  [Test] procedure DecimalColumn() begin Lines(50003); end;
}"#;
    let rdlc = b"<Report>\r\n  <DataSets>\r\n      <Fields>\r\n        <Field Name=\"A\">\r\n          <DataField>A</DataField>\r\n        </Field>\r\n      </Fields>\r\n    </DataSet>\r\n</Report>".to_vec();
    let (engine, l) = engine_with_layouts(
        "main",
        main,
        None,
        al_sema::check::Roots::default(),
        "27.5.0.0",
        vec![("r.rdlc".into(), rdlc)],
        None,
    );
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == "T")
        .expect("test codeunit T");
    let o = run_codeunit(&engine, &l, oi);
    passes(&o, "NoColumns");
    passes(&o, "Columns");
    assert!(not_run(&o, "DecimalColumn").contains("column Amt"));
}

// A not-equal filter on FieldName, an `&` of them, a comparison and a range leave out the timestamp row, with or without the
// Class, Enabled and ObsoleteState filters (al-runner issue 6995; corpus:"LT R6 Field Name Filter"/NotEqual_FourAuditNames, corpus:"LT R6 Field Name Filter"/NotEqual_OneName, corpus:"LT R6 Field Name Filter"/OtherOperators, staging r6980). The rows
// from 2000000005 on (SystemCreatedByUserName and the like, which BC 29 adds) are left out, as in the probe.
#[test]
fn not_equal_filters_on_the_field_name_leave_out_the_rowversion_row() {
    let o = outcomes(
        r#"table 50005 "Ne Probe" { fields { field(1; "Code"; Code[10]) { } field(2; Name; Text[30]) { } field(3; Amount; Decimal) { } }
  keys { key(PK; "Code") { } } }
codeunit 50000 "T" { Subtype = Test;
  local procedure Rows(var Fld: Record Field): Text var s: Text; begin
    if not Fld.FindSet() then exit('none');
    repeat if Fld."No." < 2000000005 then s += Format(Fld."No.") + ':' + Fld.FieldName + ' '; until Fld.Next() = 0;
    exit(s.TrimEnd()); end;
  [Test] procedure FourNames() var Fld: Record Field; s: Text; begin
    Fld.SetRange(TableNo, 50005);
    Fld.SetFilter(FieldName, '<>%1&<>%2&<>%3&<>%4', 'SystemCreatedAt', 'SystemModifiedAt', 'SystemCreatedBy', 'SystemModifiedBy');
    s := Rows(Fld);
    Fld.SetRange(Class, Fld.Class::Normal); Fld.SetRange(Enabled, true); Fld.SetRange(ObsoleteState, Fld.ObsoleteState::No);
    s += '|' + Rows(Fld);
    if s <> '1:Code 2:Name 3:Amount 2000000000:$systemId|1:Code 2:Name 3:Amount 2000000000:$systemId' then Error(s); end;
  [Test] procedure OtherForms() var Fld: Record Field; s: Text; begin
    Fld.SetRange(TableNo, 50005);
    Fld.SetFilter(FieldName, '<>%1', 'timestamp'); s := Rows(Fld);
    Fld.SetFilter(FieldName, '<%1', 'Name'); s += '|' + Rows(Fld);
    Fld.SetFilter(FieldName, '%1..%2', 'A', 'z'); s += '|' + Rows(Fld);
    if s <> '1:Code 2:Name 3:Amount 2000000000:$systemId 2000000001:SystemCreatedAt 2000000002:SystemCreatedBy 2000000003:SystemModifiedAt 2000000004:SystemModifiedBy|1:Code 3:Amount 2000000000:$systemId|1:Code 2:Name 3:Amount 2000000001:SystemCreatedAt 2000000002:SystemCreatedBy 2000000003:SystemModifiedAt 2000000004:SystemModifiedBy' then Error(s); end; }"#,
    );
    for t in ["FourNames", "OtherForms"] {
        passes(&o, t);
    }
}

// The platform renders the layout Tenant Report Layout Selection names for the report. A Pdf save writes a placeholder only
// while that layout is an RDLC or Word layout of the report (ADR-040 amendment "A placeholder PDF"); an Excel layout writes no
// output on BC (corpus:"LT AM Report Output Tests"/ExcelLayout_SaveAsPdf ExcelLayout_SaveAsPdf), so a selection of one refuses.
// The report writes one dataset row: a save of a Word report with no row is a separate rule (`report_save` rows with no dataset row, refused but for
// the pinned Html-to-stream shape), and this test is about the layout selection.
#[test]
fn a_pdf_save_follows_tenant_report_layout_selection_or_refuses() {
    let o = outcomes(
        r#"table 50001 "R Row" { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } keys { key(PK; Id) { } } }
report 50002 "R Word" { UsageCategory = None; DefaultRenderingLayout = WordOne;
  dataset { dataitem(D; "R Row") { column(Id; Id) { } } }
  rendering { layout(WordOne) { Type = Word; LayoutFile = 'W.docx'; } layout(ExcelOne) { Type = Excel; LayoutFile = 'X.xlsx'; } } }
codeunit 50000 "T" { Subtype = Test;
  local procedure Save(Name: Text) var S: Record "Tenant Report Layout Selection"; R: Record "R Row"; Row: Record "R Row"; Out: OutStream; begin
    Row.DeleteAll(); Row.Id := 1; Row.Insert();
    S.SetRange("Report ID", Report::"R Word"); S.DeleteAll(); S.Reset();
    S."Report ID" := Report::"R Word"; S."Layout Name" := CopyStr(Name, 1, MaxStrLen(S."Layout Name")); S.Insert();
    R.Data.CreateOutStream(Out); if not Report.SaveAs(Report::"R Word", '', ReportFormat::Pdf, Out) then Error('false'); end;
  [Test] procedure WordSelected() begin Save('WordOne'); end;
  [Test] procedure ExcelSelected() begin Save('ExcelOne'); end;
  [Test] procedure UnknownSelected() begin Save('Elsewhere.docx'); end; }"#,
    );
    passes(&o, "WordSelected");
    for t in ["ExcelSelected", "UnknownSelected"] {
        match o.iter().find(|(n, _)| n == t).map(|(_, o)| o) {
            Some(Outcome::NotRun(why)) => assert!(why.contains("Tenant Report Layout Selection"), "{t}: {why}"),
            other => panic!("{t}: expected a refusal, got {other:?}"),
        }
    }
}

// The Field table's Class column is an Option field, not a FieldClass value: it shows the member name in formats 0 and 1 and
// the number in 2 and 9; Evaluate reads `3` into it and shows 3, rejects the name KeyFieldReference, and its error lists the
// members joined by `,` (format-evaluate/SoEvaluateSystemOptions.al:3826 FormatOfFieldTableClassColumn, :3843
// FieldTableClassColumn_Evaluate; BC 27.5, 28.5 and 29.0).
#[test]
fn the_class_column_of_the_field_table_formats_and_evaluates_as_an_option_field() {
    let o = outcomes(
        r#"table 50001 "Cls Host" { fields { field(1; Id; Integer) { } field(2; Amt; Decimal) { FieldClass = FlowField; CalcFormula = sum("Cls Host".Id); }
  field(3; Flt; Integer) { FieldClass = FlowFilter; } } keys { key(PK; Id) { } } }
codeunit 50000 "T" { Subtype = Test;
  local procedure S(var F: Record Field): Text begin
    exit(Format(F.Class) + '|' + Format(F.Class, 0, 0) + '|' + Format(F.Class, 0, 1) + '|' + Format(F.Class, 0, 2) + '|' + Format(F.Class, 0, 9)); end;
  local procedure Check(Got: Text; Want: Text) begin if Got <> Want then Error('%1 <> %2', Got, Want); end;
  [Test] procedure Formats() var F: Record Field; begin
    F.Get(50001, 1); Check(S(F), 'Normal|Normal|Normal|0|0');
    F.Get(50001, 2); Check(S(F), 'FlowField|FlowField|FlowField|1|1');
    F.Get(50001, 3); Check(S(F), 'FlowFilter|FlowFilter|FlowFilter|2|2'); end;
  [Test] procedure Evaluates() var F: Record Field; Ok: Boolean; begin
    F.Get(50001, 1);
    Ok := Evaluate(F.Class, 'KeyFieldReference'); Check(Format(Ok) + '/' + S(F), 'No/Normal|Normal|Normal|0|0');
    Ok := Evaluate(F.Class, '3'); Check(Format(Ok) + '/' + S(F), 'Yes/3|3|3|3|3');
    Ok := Evaluate(F.Class, 'FlowField'); Check(Format(Ok) + '/' + S(F), 'Yes/FlowField|FlowField|FlowField|1|1');
    Ok := Evaluate(F.Class, '2', 9); Check(Format(Ok) + '/' + S(F), 'Yes/FlowFilter|FlowFilter|FlowFilter|2|2');
    asserterror Evaluate(F.Class, 'zzz');
    Check(GetLastErrorText() + '/' + GetLastErrorCode(), '''zzz'' is not an option. The existing options are: Normal,FlowField,FlowFilter/InvalidOptionString'); end; }"#,
    );
    passes(&o, "Formats");
    passes(&o, "Evaluates");
}

/// Server Instance (2000000112) is an OnPrem-scope table: `RecordRef.Open` of it from an app that is not OnPrem is not pinned
/// (a sibling OnPrem table fails for a Cloud app from BC 28 on, al-language-onprem corpus:"LT PT Cloud Runner OnPrem"/CloudRunner_RefusesOnPremTables), so it
/// is refused and its row is not read (`Reaches` makes the table part of the program, as in an app that also reads it by
/// name). The OnPrem read is the corpus case Y21_ServerInstance_OwnRow
/// (al-language-onprem metadata/platform-tables/Y21EnvColumnsOnPrem.al:276-301).
#[test]
fn recordref_open_of_server_instance_from_an_app_that_is_not_onprem_is_refused() {
    let o = outcomes(
        r#"codeunit 50000 "T" { Subtype = Test;
  [Test] procedure OpenByNumber() var R: RecordRef; begin R.Open(2000000112); if R.Count() <> 1 then Error('count'); end;
  procedure Reaches() var S: Record "Server Instance"; begin if S.IsEmpty() then; end; }"#,
    );
    let why = not_run(&o, "OpenByNumber");
    assert!(
        why.contains("RecordRef.Open(2000000112), an OnPrem platform table, from an app whose target is not known"),
        "{why}"
    );
}

// A Tenant Media row an AL Insert(false) stored: Get, TestField and Delete() of it are pinned (streams/media/
// corpus:"LT Y48 Tenant Media Rows"/Record_Insert_TenantMediaDescriptionOnly_ReadsBack); every other write and every read of the table while it is there is refused, as is
// any other insert shape. A table without such a row keeps main's result.
#[test]
fn a_stored_tenant_media_row_allows_only_the_measured_calls() {
    let o = outcomes(
        r#"table 50800 "P Row" { fields { field(1; "No."; Integer) { } field(2; Pic; Media) { } field(3; Pics; MediaSet) { } }
  keys { key(PK; "No.") { } } }
table 50811 "P BlobT" { TableType = Temporary; fields { field(1; K; Integer) { } field(2; B; Blob) { } } keys { key(PK; K) { } } }
codeunit 50000 "T" { Subtype = Test; TestPermissions = Disabled;
  local procedure Ins(Id: Guid) var TM: Record "Tenant Media"; begin
    TM.Init(); TM.ID := Id; TM.Description := 'Synthetic description'; TM.Insert(false); end;
  local procedure SetPic(Id: Guid) var R: Record "P Row"; RR: RecordRef; begin
    R."No." := 1; R.Insert(); RR.GetTable(R); RR.Field(R.FieldNo(Pic)).Value(Id); RR.Modify(); end;
  local procedure Stream(var T: Record "P BlobT"; var I: InStream) var O: OutStream; begin
    T.B.CreateOutStream(O); O.WriteText('hello'); T.B.CreateInStream(I); end;
  [Test] procedure Measured() var TM: Record "Tenant Media"; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de01'); Clear(TM); TM.Get('eb5700b7-a069-42c4-a86e-404e2839de01');
    TM.TestField(Description, 'Synthetic description'); TM.Delete(); end;
  [Test] procedure ModifyAfterInsert() var TM: Record "Tenant Media"; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de02'); TM.Get('eb5700b7-a069-42c4-a86e-404e2839de02');
    TM."Mime Type" := 'text/plain'; TM.Modify(); end;
  [Test] procedure ModifyAllAfterInsert() var TM: Record "Tenant Media"; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de03'); TM.SetRange(ID, 'eb5700b7-a069-42c4-a86e-404e2839de03');
    TM.ModifyAll(Description, 'changed'); end;
  [Test] procedure RecordRefModifyAfterInsert() var TM: Record "Tenant Media"; RR: RecordRef; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de04'); TM.Get('eb5700b7-a069-42c4-a86e-404e2839de04');
    TM.Description := 'changed'; RR.GetTable(TM); RR.Modify(); end;
  [Test] procedure FindFirstAfterInsert() var TM: Record "Tenant Media"; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de05'); TM.SetRange(ID, 'eb5700b7-a069-42c4-a86e-404e2839de05'); TM.FindFirst(); end;
  [Test] procedure CountAfterInsert() var TM: Record "Tenant Media"; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de06'); if TM.Count() = 0 then Error('none'); end;
  [Test] procedure IsEmptyAfterInsert() var TM: Record "Tenant Media"; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de07'); if TM.IsEmpty() then Error('empty'); end;
  [Test] procedure DeleteTrueAfterInsert() var TM: Record "Tenant Media"; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de08'); TM.Get('eb5700b7-a069-42c4-a86e-404e2839de08'); TM.Delete(true); end;
  [Test] procedure CalcFieldsAfterInsert() var TM: Record "Tenant Media"; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de09'); TM.Get('eb5700b7-a069-42c4-a86e-404e2839de09'); TM.CalcFields(Content);
    if TM.Content.HasValue() then Error('content'); end;
  [Test] procedure InsertTwice() var TM: Record "Tenant Media"; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de10'); Ins('eb5700b7-a069-42c4-a86e-404e2839de10'); end;
  [Test] procedure InsertWithMimeType() var TM: Record "Tenant Media"; begin
    TM.Init(); TM.ID := 'eb5700b7-a069-42c4-a86e-404e2839de11'; TM.Description := 'd'; TM."Mime Type" := 'text/plain';
    TM.Insert(false); end;
  [Test] procedure InsertTrue() var TM: Record "Tenant Media"; begin
    TM.Init(); TM.ID := 'eb5700b7-a069-42c4-a86e-404e2839de12'; TM.Description := 'd'; TM.Insert(true); end;
  [Test] procedure InsertNoArgument() var TM: Record "Tenant Media"; begin
    TM.Init(); TM.ID := 'eb5700b7-a069-42c4-a86e-404e2839de13'; TM.Description := 'd'; TM.Insert(); end;
  [Test] procedure InsertReturnUsed() var TM: Record "Tenant Media"; begin
    TM.Init(); TM.ID := 'eb5700b7-a069-42c4-a86e-404e2839de16'; TM.Description := 'd'; if not TM.Insert(false) then Error('no'); end;
  [Test] procedure DeleteReturnUsed() var TM: Record "Tenant Media"; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de17'); TM.Get('eb5700b7-a069-42c4-a86e-404e2839de17'); if not TM.Delete() then Error('no'); end;
  [Test] procedure RecordRefInsert() var RR: RecordRef; FR: FieldRef; begin
    RR.Open(2000000184); RR.Init(); FR := RR.Field(1); FR.Value(CreateGuid()); FR := RR.Field(2); FR.Value('d'); RR.Insert(false); end;
  [Test] procedure RecordRefDeleteAfterInsert() var RR: RecordRef; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de18'); RR.Open(2000000184);
    RR.Field(1).SetRange('eb5700b7-a069-42c4-a86e-404e2839de18'); RR.FindFirst(); RR.Delete(); end;
  [Test] procedure RecordRefGetAfterInsert() var RR: RecordRef; TM: Record "Tenant Media"; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de19'); TM.ID := 'eb5700b7-a069-42c4-a86e-404e2839de19'; RR.Open(2000000184);
    if not RR.Get(TM.RecordId) then Error('notfound'); end;
  [Test] procedure FindEqualsAfterInsert() var TM: Record "Tenant Media"; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de20'); TM.ID := 'eb5700b7-a069-42c4-a86e-404e2839de20'; if not TM.Find('=') then Error('notfound'); end;
  [Test] procedure FindAfterInsert() var TM: Record "Tenant Media"; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de21'); TM.ID := 'eb5700b7-a069-42c4-a86e-404e2839de21'; if not TM.Find() then Error('notfound'); end;
  [Test] procedure MediaSetInsertOfStoredId() var R: Record "P Row"; Id: Guid; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de22'); R."No." := 1; Id := 'eb5700b7-a069-42c4-a86e-404e2839de22'; R.Pics.Insert(Id); end;
  [Test] procedure DeleteRowHoldingStoredId() var R: Record "P Row"; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de23'); SetPic('eb5700b7-a069-42c4-a86e-404e2839de23'); R.Get(1); R.Delete(); end;
  [Test] procedure ModifyReplacingStoredId() var R: Record "P Row"; T: Record "P BlobT"; I: InStream; begin
    Ins('eb5700b7-a069-42c4-a86e-404e2839de24'); SetPic('eb5700b7-a069-42c4-a86e-404e2839de24'); R.Get(1); Stream(T, I);
    R.Pic.ImportStream(I, 'desc', 'text/plain'); R.Modify(); end;
  [Test] procedure CountWithoutInsert() var TM: Record "Tenant Media"; begin
    TM.SetRange(ID, 'eb5700b7-a069-42c4-a86e-404e2839de14'); if not TM.IsEmpty() then Error('rows'); end;
  [Test] procedure DeleteAllWithoutInsert() var TM: Record "Tenant Media"; begin
    TM.SetRange(ID, 'eb5700b7-a069-42c4-a86e-404e2839de15'); TM.DeleteAll(); end; }"#,
    );
    passes(&o, "Measured");
    let refused = |t: &str| matches!(o.iter().find(|(n, _)| n == t).map(|(_, o)| o), Some(Outcome::NotRun(_)));
    let ran: Vec<&str> = [
        "ModifyAfterInsert",
        "ModifyAllAfterInsert",
        "RecordRefModifyAfterInsert",
        "FindFirstAfterInsert",
        "CountAfterInsert",
        "IsEmptyAfterInsert",
        "DeleteTrueAfterInsert",
        "CalcFieldsAfterInsert",
        "InsertTwice",
        "InsertWithMimeType",
        "InsertTrue",
        "InsertNoArgument",
        "InsertReturnUsed",
        "DeleteReturnUsed",
        "RecordRefInsert",
        "RecordRefDeleteAfterInsert",
        "RecordRefGetAfterInsert",
        "FindEqualsAfterInsert",
        "FindAfterInsert",
        "MediaSetInsertOfStoredId",
        "DeleteRowHoldingStoredId",
        "ModifyReplacingStoredId",
    ]
    .into_iter()
    .filter(|t| !refused(t))
    .collect();
    assert!(ran.is_empty(), "must be refused: {ran:?}\n{o:?}");
    // Main's results without a stored row: an empty filtered read and DeleteAll (corpus:"LT Y48 Tenant Media Rows"/Initialize).
    passes(&o, "CountWithoutInsert");
    passes(&o, "DeleteAllWithoutInsert");
}

/// Main's results while no AL Insert stored a Tenant Media row: MediaSet.Insert of an unknown id answers false, the Delete of
/// the row that holds an imported media removes its Tenant Media row, a Find('=') and a RecordRef.Get of an unknown id
/// answer false.
#[test]
fn without_a_stored_tenant_media_row_media_and_reads_keep_their_answers() {
    let o = outcomes(
        r#"table 50800 "P Row" { fields { field(1; "No."; Integer) { } field(2; Pic; Media) { } field(3; Pics; MediaSet) { } }
  keys { key(PK; "No.") { } } }
table 50811 "P BlobT" { TableType = Temporary; fields { field(1; K; Integer) { } field(2; B; Blob) { } } keys { key(PK; K) { } } }
codeunit 50000 "T" { Subtype = Test; TestPermissions = Disabled;
  [Test] procedure MediaSetInsertOfUnknownId() var R: Record "P Row"; Id: Guid; begin
    Id := 'eb5700b7-a069-42c4-a86e-404e2839de25'; R."No." := 1; if R.Pics.Insert(Id) then Error('inserted'); end;
  [Test] procedure DeleteRowHoldingImportedMedia() var R: Record "P Row"; TM: Record "Tenant Media"; T: Record "P BlobT"; I: InStream; O: OutStream; M: Guid; begin
    R."No." := 1; R.Insert(); T.B.CreateOutStream(O); O.WriteText('hello'); T.B.CreateInStream(I);
    R.Pic.ImportStream(I, 'desc', 'text/plain'); R.Modify(); M := R.Pic.MediaId(); R.Delete(); if TM.Get(M) then Error('still there'); end;
  [Test] procedure FindEqualsOfUnknownId() var TM: Record "Tenant Media"; begin
    TM.ID := 'eb5700b7-a069-42c4-a86e-404e2839de26'; if TM.Find('=') then Error('found'); end;
  [Test] procedure RecordRefGetOfUnknownId() var TM: Record "Tenant Media"; RR: RecordRef; begin
    TM.ID := 'eb5700b7-a069-42c4-a86e-404e2839de27'; RR.Open(2000000184); if RR.Get(TM.RecordId) then Error('found'); end; }"#,
    );
    for t in [
        "MediaSetInsertOfUnknownId",
        "DeleteRowHoldingImportedMedia",
        "FindEqualsOfUnknownId",
        "RecordRefGetOfUnknownId",
    ] {
        passes(&o, t);
    }
}

/// The objects a package without AL source lists: kind, name (`Namespace.Name` for one in a namespace), id.
type Listed<'a> = &'a [(al_ir::ObjKind, &'a str, i32)];

/// A run whose app under test depends on the packages without AL source `packages` (name, their objects).
fn engine_beside_packages(
    main_source: &str,
    packages: &[(&str, Listed)],
) -> (std::sync::Arc<Engine>, al_sema::lower::Lowered) {
    engine_beside_packages_and(main_source, packages, &[])
}

/// [`engine_beside_packages`] with the loaded apps `loaded` (app id, source, whether the app under test depends on it).
/// The compile knows
/// the packages, as the compile of a run does (`Workspace::set_unsourced`).
fn engine_beside_packages_and(
    main_source: &str,
    packages: &[(&str, Listed)],
    loaded: &[(&str, &str, bool)],
) -> (std::sync::Arc<Engine>, al_sema::lower::Lowered) {
    use al_sema::workspace::{AppKind, AppSource, Workspace};
    let mut unsourced = al_ir::UnsourcedObjects::default();
    for (name, objects) in packages {
        unsourced.packages.push(al_ir::UnsourcedPackage {
            app_id: (*name).into(),
            name: (*name).into(),
            publisher: "Vendor".into(),
            objects: objects
                .iter()
                .map(|&(kind, full, id)| {
                    let (namespace, name) = full.rsplit_once('.').unwrap_or(("", full));
                    al_ir::UnsourcedObject {
                        kind,
                        namespace: namespace.into(),
                        name: name.into(),
                        id,
                    }
                })
                .collect(),
        });
    }
    let app = |id: &str, deps: Vec<String>, files: Vec<(String, String)>| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps,
        files,
    };
    let depends = packages
        .iter()
        .map(|(name, _)| (*name).to_string())
        .chain(loaded.iter().filter(|l| l.2).map(|l| l.0.to_string()))
        .collect();
    let mut apps = vec![
        app("main", depends, vec![("main.al".into(), main_source.into())]),
        app(al_sema::workspace::PLATFORM_APP_ID, Vec::new(), system_app_files()),
    ];
    let mut kinds = vec![AppKind::Workspace, AppKind::Dependency];
    for (id, source, _) in loaded {
        apps.push(app(id, Vec::new(), vec![(format!("{id}.al"), (*source).into())]));
        kinds.push(AppKind::Dependency);
    }
    let unsourced = std::sync::Arc::new(unsourced);
    let mut ws = Workspace::load_apps(apps, kinds, &symbols());
    ws.set_unsourced(unsourced.clone());
    let target = al_version::Target::for_bc(al_version::BcVersion::parse("27.5.0.0").unwrap());
    let catalog = al_builtins::catalog::Catalog::for_target(&target);
    let (_, l) = al_sema::lower::compile_loaded(ws, Default::default(), &catalog, Default::default());
    let blocked = engine_blocked(&l);
    let mut engine = Engine::with_target(l.program.clone(), blocked, Some(target));
    std::sync::Arc::get_mut(&mut engine)
        .expect("a new engine")
        .unsourced_objects = unsourced;
    (engine, l)
}

/// Subscribers to a publisher of the run (`Own`), to a codeunit and a table no loaded app has (`Far`, `Row`).
const BESIDE_A_PACKAGE: &str = r#"codeunit 50001 "Pub" { [IntegrationEvent(false, false)] procedure OnThing() begin end; }
page 50003 "Own Page" { PageType = Card; }
codeunit 50002 "Sub" {
  [EventSubscriber(ObjectType::Codeunit, Codeunit::"Pub", 'OnThing', '', false, false)] local procedure Own() begin end;
  [EventSubscriber(ObjectType::Codeunit, Codeunit::"Vendor Events", 'OnThing', '', false, false)] local procedure Far() begin end; }
"#;

/// Al-runner issue 12091 (ADR-013, amendment 2026-12-26): the publisher's ID comes from the package's symbol file.
#[test]
fn an_event_subscription_row_has_the_publisher_id_of_a_package_without_source() {
    let main = format!(
        r#"{BESIDE_A_PACKAGE}
codeunit 50004 "Sub Rows" {{
  [EventSubscriber(ObjectType::Table, Database::"Vendor Rows", 'OnAfterInsertEvent', '', false, false)] local procedure Row() begin end; }}
codeunit 50000 "T" {{ Subtype = Test;
  [Test] procedure Trigger() var E: Record "Event Subscription"; begin
    E.Get(50004, 'Row'); if E."Publisher Object ID" <> 50341 then Error('id %1', E."Publisher Object ID"); end;
  [Test] procedure ByOwnId() var E: Record "Event Subscription"; begin
    E.SetRange("Publisher Object ID", Codeunit::"Pub"); if E.Count() <> 1 then Error('count %1', E.Count()); end;
  [Test] procedure ByItsId() var E: Record "Event Subscription"; begin
    E.SetRange("Publisher Object ID", 50340); if E.FindFirst() then; end; }}"#
    );
    let objects: Listed = &[
        (al_ir::ObjKind::Codeunit, "Vendor Events", 50340),
        (al_ir::ObjKind::Table, "Vendor Rows", 50341),
    ];
    let (engine, l) = engine_beside_packages(&main, &[("Vendor", objects)]);
    let o = run_all(&engine, &l);
    passes(&o, "Trigger");
    passes(&o, "ByOwnId");
    assert!(not_run(&o, "ByItsId").contains("Vendor Events"), "{o:?}");

    // The same program in a run with no package: the listing of the run before is not this run's.
    let e = Engine::with_target(engine.program.clone(), engine_blocked(&l), engine.target.clone());
    let o = run_all(&e, &l);
    assert!(not_run(&o, "Trigger").contains("Vendor Rows"), "{o:?}");
}

/// Al-runner issue 12091: a publisher no package declares, or that two declare, has no known ID. An equality on the ID
/// of an object the run holds cannot match its row; every other read that reaches the row is refused.
#[test]
fn a_filter_on_a_loaded_object_leaves_out_the_row_of_an_unknown_publisher() {
    let filters: &[(&str, &str)] = &[
        ("Own", r#"E.SetRange("Publisher Object ID", Codeunit::"Pub");"#),
        (
            "Typed",
            r#"E.SetRange("Publisher Object Type", E."Publisher Object Type"::Codeunit); E.SetRange("Publisher Object ID", 50001);"#,
        ),
        ("Text", r#"E.SetFilter("Publisher Object ID", '50001');"#),
    ];
    let refused: &[(&str, &str)] = &[
        ("All", ""),
        (
            "TypeOnly",
            r#"E.SetRange("Publisher Object Type", E."Publisher Object Type"::Codeunit);"#,
        ),
        ("NotLoaded", r#"E.SetRange("Publisher Object ID", 50999);"#),
        ("PageId", r#"E.SetRange("Publisher Object ID", Page::"Own Page");"#),
        ("Either", r#"E.SetFilter("Publisher Object ID", '50001|50999');"#),
        ("Range", r#"E.SetRange("Publisher Object ID", 50000, 50001);"#),
        ("Not", r#"E.SetFilter("Publisher Object ID", '<>50340');"#),
    ];
    let tests: String = filters
        .iter()
        .map(|(name, f)| {
            format!(
                r#"[Test] procedure {name}() var E: Record "Event Subscription"; begin {f}
  if E.Count() <> 1 then Error('count %1', E.Count()); if not E.FindSet() then Error('none'); E.TestField("Subscriber Function", 'Own'); if E.Next() <> 0 then Error('next'); end;
"#
            )
        })
        .chain(refused.iter().map(|(name, f)| {
            format!(r#"[Test] procedure {name}() var E: Record "Event Subscription"; begin {f} if E.Count() = 0 then; end;
"#)
        }))
        .collect();
    let main = format!(
        r#"{BESIDE_A_PACKAGE}
codeunit 50000 "T" {{ Subtype = Test;
  [Test] procedure ByKey() var E: Record "Event Subscription"; begin E.Get(50002, 'Far'); end;
{tests} }}"#
    );
    let twice: Listed = &[(al_ir::ObjKind::Codeunit, "Vendor Events", 50340)];
    let again: Listed = &[(al_ir::ObjKind::Codeunit, "Vendor Events", 50343)];
    for packages in [&[][..], &[("One", twice), ("Two", again)][..]] {
        let (engine, l) = engine_beside_packages(&main, packages);
        let o = run_all(&engine, &l);
        for (name, _) in filters {
            passes(&o, name);
        }
        for name in refused.iter().map(|r| r.0).chain(["ByKey"]) {
            let why = not_run(&o, name);
            assert!(
                why.contains("publisher no codeunit named `Vendor Events`"),
                "{name}: {why}"
            );
        }
    }
}

/// Al-runner issue 12091: the row and `Codeunit::"X"` name one publisher. A loaded app that the subscriber's app does not
/// depend on declares a codeunit of the same name as the package the app depends on: the app's code, and so BC's binding,
/// sees only the package's (ADR-013, amendment 2026-12-26).
#[test]
fn an_event_subscription_row_names_the_publisher_the_subscribers_app_sees() {
    let tests = r#"codeunit 50002 "Sub" {
  [EventSubscriber(ObjectType::Table, Database::"X", 'OnAfterInsertEvent', '', false, false)] local procedure Row() begin end; }
codeunit 50004 "Own Events Sub" {
  [EventSubscriber(ObjectType::Codeunit, Codeunit::"Y", 'OnThing', '', false, false)] local procedure Far() begin end; }
table 50005 "Z" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }
codeunit 50006 "Own Sub" {
  [EventSubscriber(ObjectType::Table, Database::"Z", 'OnAfterInsertEvent', '', false, false)] local procedure Own() begin end; }
codeunit 50000 "T" { Subtype = Test;
  [Test] procedure OwnBesideNamesake() var E: Record "Event Subscription"; begin
    E.Get(50006, 'Own'); if E."Publisher Object ID" <> Database::"Z" then Error('id %1', E."Publisher Object ID"); end;
  [Test] procedure Literal() var Id: Integer; begin
    Id := Database::"X"; if Id <> 50341 then Error('id %1', Id); end;
  [Test] procedure Row() var E: Record "Event Subscription"; begin
    E.Get(50002, 'Row'); if E."Publisher Object ID" <> Database::"X" then Error('id %1', E."Publisher Object ID"); end;
  [Test] procedure ByLiteral() var E: Record "Event Subscription"; begin
    E.SetRange("Publisher Object ID", Database::"X"); if E.Count() <> 1 then Error('count %1', E.Count()); end;
  [Test] procedure UnknownKind() var E: Record "Event Subscription"; begin E.Get(50004, 'Far'); end; }"#;
    let objects: Listed = &[
        (al_ir::ObjKind::Table, "X", 50341),
        (al_ir::ObjKind::Codeunit, "Y", 50340),
    ];
    let other = r#"table 60000 "X" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }
codeunit 60001 "Y" { [IntegrationEvent(false, false)] procedure OnThing() begin end; }
table 60002 "Z" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }"#;
    let (engine, l) = engine_beside_packages_and(tests, &[("Vendor", objects)], &[("other", other, false)]);
    let o = run_all(&engine, &l);
    for t in ["Literal", "Row", "ByLiteral", "OwnBesideNamesake"] {
        passes(&o, t);
    }
    // The row is the package's codeunit's, so the loaded namesake's event attribute does not answer for it.
    let why = not_run(&o, "UnknownKind");
    assert!(why.contains("the kind of event `OnThing` of codeunit `Y`"), "{why}");
}

/// A loaded app with a table and a codeunit whose names a subscriber writes in another namespace.
const NAMESAKES: &str = r#"namespace Other;
table 60000 "X" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }
codeunit 60001 "Y" { [IntegrationEvent(false, false)] procedure OnThing() begin end; }"#;

/// Subscribers to `Vendor.X` and `Vendor.Y`, the second `manual` or not, which write what they were raised by.
fn subscribers_to_vendor(manual: &str) -> String {
    format!(
        r#"table 50008 "Log" {{ fields {{ field(1; "No."; Integer) {{ }} }} keys {{ key(PK; "No.") {{ }} }} }}
codeunit 50002 "Sub" {{ {manual}
  [EventSubscriber(ObjectType::Table, Database::Vendor.X, 'OnAfterInsertEvent', '', false, false)] local procedure Row() var L: Record "Log"; begin L."No." := 1; L.Insert(); end;
  [EventSubscriber(ObjectType::Codeunit, Codeunit::Vendor.Y, 'OnThing', '', false, false)] local procedure Far() var L: Record "Log"; begin L."No." := 2; L.Insert(); end; }}"#
    )
}

/// Al-runner issue 12091: a written namespace names the publisher, as it does in `Database::Vendor.X`. A loaded object of
/// the same name in another namespace is not the package's: its events do not reach the subscriber, and the row has the
/// package's ID (ADR-013, amendment 2026-12-26).
#[test]
fn a_qualified_publisher_of_a_package_is_not_a_loaded_namesake() {
    let main = format!(
        r#"{}
codeunit 50000 "T" {{ Subtype = Test;
  [Test] procedure Row() var E: Record "Event Subscription"; begin
    E.Get(50002, 'Row'); if E."Publisher Object ID" <> 50341 then Error('id %1', E."Publisher Object ID"); end;
  [Test] procedure ByLiteral() var E: Record "Event Subscription"; begin
    E.SetRange("Publisher Object ID", Database::Vendor.X); if E.Count() <> 1 then Error('count %1', E.Count()); end;
  [Test] procedure CodeunitRow() var E: Record "Event Subscription"; begin E.Get(50002, 'Far'); end;
  [Test] procedure NotRun() var R: Record Other.X; C: Codeunit Other.Y; L: Record "Log"; begin
    R.Insert(true); C.OnThing(); if not L.IsEmpty() then Error('ran'); end; }}"#,
        subscribers_to_vendor("")
    );
    let objects: Listed = &[
        (al_ir::ObjKind::Table, "Vendor.X", 50341),
        (al_ir::ObjKind::Codeunit, "Vendor.Y", 50340),
    ];
    let (engine, l) = engine_beside_packages_and(&main, &[("Vendor", objects)], &[("other", NAMESAKES, true)]);
    let o = run_all(&engine, &l);
    for t in ["Row", "ByLiteral", "NotRun"] {
        passes(&o, t);
    }
    // The package's codeunit is the publisher, so the kind of its event is not known.
    let why = not_run(&o, "CodeunitRow");
    assert!(why.contains("the kind of event `OnThing` of codeunit `Y`"), "{why}");
}

/// The same program with `Vendor` loaded from source: the written namespace picks among the two objects of each name
/// (corpus:"LT SN Using Tests"/SubscriberViaUsing_PingAlpha, qualified names of codeunits; a table's pick is the
/// assumption the twin cells run through).
#[test]
fn a_qualified_publisher_loaded_from_source_is_not_run_by_its_namesake() {
    let vendor = r#"namespace Vendor;
table 50341 "X" { fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }
codeunit 50340 "Y" { [IntegrationEvent(false, false)] procedure OnThing() begin end; }"#;
    let main = format!(
        r#"{}
codeunit 50000 "T" {{ Subtype = Test;
  [Test] procedure NotRun() var S: Codeunit "Sub"; R: Record Other.X; C: Codeunit Other.Y; L: Record "Log"; begin
    BindSubscription(S); R.Insert(true); C.OnThing(); if not L.IsEmpty() then Error('ran'); end;
  [Test] procedure Runs() var S: Codeunit "Sub"; R: Record Vendor.X; C: Codeunit Vendor.Y; L: Record "Log"; begin
    BindSubscription(S); R.Insert(true); C.OnThing(); if L.Count() <> 2 then Error('ran %1', L.Count()); end; }}"#,
        subscribers_to_vendor("EventSubscriberInstance = Manual;")
    );
    let loaded = &[("vendor", vendor, true), ("other", NAMESAKES, true)];
    let (engine, l) = engine_beside_packages_and(&main, &[], loaded);
    let o = run_all(&engine, &l);
    passes(&o, "NotRun");
    passes(&o, "Runs");
}

/// Al-runner issue 12091: the page trigger, field validate and action event rows of a page only a package lists. Each
/// column that is served is what the same subscriber gives for a loaded page; the control number in Published Function
/// is not in a symbol file, so that column is refused.
#[test]
fn the_page_event_rows_of_a_package_page_match_a_loaded_page() {
    let events: &[(&str, &str, &str)] = &[
        ("Open", "OnOpenPageEvent", ""),
        ("Validate", "OnAfterValidateEvent", "Name"),
        ("Action", "OnAfterActionEvent", "Act"),
    ];
    let subscribers: String = events
        .iter()
        .flat_map(|(name, event, element)| {
            [("Own", "Own Card"), ("Far", "Vendor Card")].map(|(side, page)| {
                format!(
                    r#"  [EventSubscriber(ObjectType::Page, Page::"{page}", '{event}', '{element}', false, false)] local procedure {name}{side}() begin end;
"#
                )
            })
        })
        .collect();
    let tests: String = events
        .iter()
        .map(|(name, _, _)| {
            format!(
                r#"[Test] procedure {name}Columns() var L, P: Record "Event Subscription"; begin
  L.Get(50002, '{name}Own'); P.Get(50002, '{name}Far');
  if P."Publisher Object ID" <> 50350 then Error('id %1', P."Publisher Object ID");
  P.TestField("Publisher Object Type", L."Publisher Object Type"); P.TestField("Event Type", L."Event Type");
  P.TestField(Active, L.Active); P.TestField("Error Information", L."Error Information");
  P.TestField("Subscriber Instance", L."Subscriber Instance");
  P.TestField("Originating App Name", L."Originating App Name");
  P.TestField("Originating Package ID", L."Originating Package ID");
  P.TestField("Number of Calls", L."Number of Calls");
  P.TestField("Active Manual Instances", L."Active Manual Instances"); end;
[Test] procedure {name}Function() var P: Record "Event Subscription"; T: Text; begin
  P.Get(50002, '{name}Far'); T := P."Published Function"; Error('%1', T); end;
"#
            )
        })
        .collect();
    let main_source = format!(
        r#"table 50010 "Row" {{ fields {{ field(1; "Name"; Text[10]) {{ }} }} keys {{ key(PK; "Name") {{ }} }} }}
page 50003 "Own Card" {{ PageType = Card; SourceTable = "Row";
  layout {{ area(Content) {{ field(Name; Rec."Name") {{ }} }} }}
  actions {{ area(Processing) {{ action(Act) {{ }} }} }} }}
codeunit 50002 "Sub" {{
{subscribers} }}
codeunit 50000 "T" {{ Subtype = Test;
{tests} }}"#
    );
    let objects: Listed = &[(al_ir::ObjKind::Page, "Vendor Card", 50350)];
    let (engine, l) = engine_beside_packages(&main_source, &[("Vendor", objects)]);
    let o = run_all(&engine, &l);
    for (name, _, _) in events {
        passes(&o, &format!("{name}Columns"));
    }
    let failed = |test: &str| match o.iter().find(|(n, _)| n == test) {
        Some((_, Outcome::Fail(why))) => why.clone(),
        other => panic!("{test}: {other:?}"),
    };
    assert!(failed("OpenFunction").starts_with("OnOpenPageEvent"), "{o:?}");
    for test in ["ValidateFunction", "ActionFunction"] {
        let why = not_run(&o, test);
        assert!(why.contains("the number in `"), "{test}: {why}");
    }
}
