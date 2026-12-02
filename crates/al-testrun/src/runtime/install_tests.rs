// The scans of production code stop at the first `#[cfg(test)]` of a file; a test module in a file of its own starts with one.
#![cfg(test)]
//! Install code before the tests: install codeunits, "Extension Triggers" and "Company Triggers" subscribers, their
//! order and session, and the work date the test session starts on.
use super::app_outcomes_tests::outcomes_and_hits_of_apps;
use super::tests::outcomes;
use super::*;
use al_sema::workspace::AppSource;

#[test]
fn install_codeunits_run_before_the_tests() {
    // OnInstallAppPerDatabase has no company, so it writes a DataPerCompany = false table; the per-company trigger writes a
    // per-company one.
    let o = outcomes("table 60900 S { DataPerCompany = false; fields { field(1; K; Code[10]) { } } }
            table 60901 C { fields { field(1; K; Code[10]) { } } }
            codeunit 60901 Inst { Subtype = Install;
                trigger OnInstallAppPerCompany() var R: Record C; begin R.K := 'CO'; R.Insert(); end;
                trigger OnInstallAppPerDatabase() var R: Record S; begin R.K := 'DB'; R.Insert(); end; }
            codeunit 60102 T { Subtype = Test;
                [Test] procedure A() var R: Record S; C: Record C; begin if (R.Count() <> 1) or (C.Count() <> 1) then Error('install did not run'); end; }");
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

/// The outcomes of the test codeunit `codeunit` of a program of several apps (id, dependencies, source), in order.
fn outcomes_of_apps(apps: &[(&str, &[&str], &str)], codeunit: &str) -> Vec<(String, Outcome)> {
    let (ws, l) = al_sema::lower::compile(
        apps.iter()
            .map(|(id, deps, src)| AppSource {
                id: (*id).into(),
                name: (*id).into(),
                dependencies: deps.iter().map(|d| (*d).to_string()).collect(),
                files: vec![(format!("{id}.al"), (*src).into())],
            })
            .collect(),
        &Default::default(),
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let blocked = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let engine = Engine::new(l.program.clone(), blocked);
    let oi = l.program.objects.iter().position(|o| o.name == codeunit).unwrap();
    run_codeunit(&engine, &l, oi)
}

// ADR-046 decision 1: an ordinary codeunit's subscribers to "Extension Triggers" run at its app's install
// (corpus:"LT V Subs"/ExtInstallPerCompany, corpus:"LT V Subs"/ExtInstallPerDatabase, corpus:"LT V Platform Event Tests"/EventLog_RowsWrittenBeforeTheTestSessionStarted): the per-company one in the session company,
// the per-database one with CompanyName() empty (corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder, `blank`).
#[test]
fn an_extension_triggers_subscriber_of_the_app_runs_per_company_then_per_database() {
    let o = outcomes(
        "table 60900 Db { DataPerCompany = false; fields { field(1; K; Code[10]) { } field(2; Info; Text[50]) { } } }
            table 60903 Co { fields { field(1; K; Code[10]) { } field(2; Info; Text[50]) { } } }
            codeunit 60905 Subs {
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Extension Triggers\", 'OnInstallAppPerCompany', '', false, false)]
                local procedure PerCompany() var R: Record Co; begin R.K := 'CO'; R.Info := CompanyName(); R.Insert(); end;
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Extension Triggers\", 'OnInstallAppPerDatabase', '', false, false)]
                local procedure PerDatabase() var R: Record Db; begin R.K := 'DB'; R.Info := CompanyName(); R.Insert(); end; }
            codeunit 60102 T { Subtype = Test;
                [Test] procedure PerCompanyRow() var R: Record Co; begin R.Get('CO'); if R.Info <> CompanyName() then Error('company %1', R.Info); end;
                [Test] procedure PerDatabaseRow() var R: Record Db; begin R.Get('DB'); if R.Info <> '' then Error('company %1', R.Info); end; }",
    );
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
}

// ADR-046 amendment 4 (owner, 2026-10-30), replacing decision 4c: the default mode models a database with one company.
// Per-company install code runs once, in that company, so a shared table that code writes holds one write, and every
// read of it is answered.
#[test]
fn a_shared_table_that_per_company_install_code_writes_holds_one_write_in_the_default_mode() {
    let o = outcomes(
        "table 60900 Log { DataPerCompany = false; fields { field(1; K; Code[10]) { } } }
            codeunit 60905 Subs {
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Extension Triggers\", 'OnInstallAppPerCompany', '', false, false)]
                local procedure PerCompany() var R: Record Log; begin R.K := 'CO'; R.Insert(); end; }
            codeunit 60102 T { Subtype = Test;
                [Test] procedure Counts() var R: Record Log; begin if R.Count() <> 1 then Error('rows'); end;
                [Test] procedure GetsItsRow() var R: Record Log; begin R.Get('CO'); end;
                [Test] procedure Inserts() var R: Record Log; begin R.K := 'T'; R.Insert(); end; }",
    );
    for (name, x) in &o {
        assert_eq!(*x, Outcome::Pass, "{name}: {o:?}");
    }
}

// ADR-046 amendment 3: install codeunit triggers and Extension Triggers subscribers of one app run as one sequence in
// ascending codeunit id, across the 65536 id boundary (corpus PR 810, writer UR, branch al-runtime-rs-staging-ur 1ac158e1,
// tests/al-language/install-upgrade/install-order/UrBlockOrderTests.al:59-81, 50300 50301 50302 before 90511 90512 90515).
// A table two such routines write (a), the tables a routine writes that reads what the other writes (b), and those of
// routines sharing a SingleInstance codeunit (c) are answered; until that file is in the pinned corpus it is a flagged pass.
#[test]
fn tables_whose_install_rows_depend_on_the_order_of_the_routines_follow_ascending_id_across_blocks() {
    let main = "table 60900 Both { fields { field(1; K; Code[10]) { } } }
            table 60901 Src { fields { field(1; K; Code[10]) { } } }
            table 60902 Dst { fields { field(1; K; Code[10]) { } } }
            table 60903 ViaState { fields { field(1; K; Code[10]) { } } }
            codeunit 60906 State { SingleInstance = true; var N: Integer; procedure Next(): Integer begin N += 1; exit(N); end; }
            codeunit 70905 Subs {
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Extension Triggers\", 'OnInstallAppPerCompany', '', false, false)]
                local procedure PerCompany() var B: Record Both; S: Record Src; D: Record Dst; St: Codeunit State;
                begin B.K := 'S'; B.Insert(); D.K := Format(S.Count()) + '-' + Format(St.Next()); D.Insert(); end; }
            codeunit 60907 Inst { Subtype = Install;
                trigger OnInstallAppPerCompany() var B: Record Both; S: Record Src; V: Record ViaState; St: Codeunit State;
                begin B.K := 'I'; B.Insert(); S.K := 'S'; S.Insert(); V.K := Format(St.Next()); V.Insert(); end; }
            codeunit 60102 T { Subtype = Test;
                [Test] procedure ReadsBoth() var R: Record Both; begin if R.Count() <> 2 then Error('rows'); end;
                [Test] procedure ReadsDst() var R: Record Dst; begin R.FindFirst(); if R.K <> '1-2' then Error('%1', R.K); end;
                [Test] procedure ReadsViaState() var R: Record ViaState; begin R.FindFirst(); if R.K <> '1' then Error('%1', R.K); end; }";
    let (o, hits) = outcomes_and_hits_of_apps(&[("main", &[], main)], "T");
    for (n, r) in &o {
        assert_eq!(*r, Outcome::Pass, "{n}: {o:?}");
    }
    // The order is pinned (corpus:"LT UR Block Order Tests"/MainApp_InstallRoutines_OrderAcrossIdBlocks): no pass rests on an assumption.
    for (n, h) in &hits {
        assert!(h.is_empty(), "{n}: {hits:?}");
    }
}

// ADR-046 amendment 3: ids above 99999 could not be published on the sandbox (the file header of corpus:"LT UR Block Order Tests"), so the order of
// a routine with such an id against another is the same integer comparison, under assumption
// `install-order-ids-above-probed-range`.
#[test]
fn install_routines_with_ids_above_99999_run_in_ascending_id_as_an_assumption() {
    let main = "table 60900 Log { fields { field(1; Id; Integer) { AutoIncrement = true; } field(2; Names; Text[100]) { } } }
            codeunit 60906 State { SingleInstance = true; var N: Text; procedure Add(X: Text): Text begin N += X; exit(N); end; }
            codeunit 130000 High { Subtype = Install;
                trigger OnInstallAppPerCompany() var L: Record Log; S: Codeunit State; begin L.Names := S.Add('H'); L.Insert(); end; }
            codeunit 70000 Mid { Subtype = Install;
                trigger OnInstallAppPerCompany() var L: Record Log; S: Codeunit State; begin L.Names := S.Add('M'); L.Insert(); end; }
            codeunit 60100 Low { Subtype = Install;
                trigger OnInstallAppPerCompany() var L: Record Log; S: Codeunit State; begin L.Names := S.Add('L'); L.Insert(); end; }
            codeunit 60102 T { Subtype = Test;
                [Test] procedure Order() var R: Record Log; begin R.FindLast(); if R.Names <> 'LMH' then Error('%1', R.Names); end; }";
    let (o, hits) = outcomes_and_hits_of_apps(&[("main", &[], main)], "T");
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert!(hits[0].1.contains(&"install-order-ids-above-probed-range"), "{hits:?}");
}

// ADR-046 amendment 3: the order of two subscribers of one codeunit to one install event is not pinned (every pin has
// one subscriber per codeunit), so a table both write stays refused (A2 a).
#[test]
fn a_table_two_install_subscribers_of_one_codeunit_write_is_not_known() {
    let o = outcomes(
        "table 60900 Both { fields { field(1; K; Code[10]) { } } }
            codeunit 70905 Subs {
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Extension Triggers\", 'OnInstallAppPerCompany', '', false, false)]
                local procedure One() var B: Record Both; begin B.K := 'A'; B.Insert(); end;
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Extension Triggers\", 'OnInstallAppPerCompany', '', false, false)]
                local procedure Two() var B: Record Both; begin B.K := 'B'; B.Insert(); end; }
            codeunit 60102 T { Subtype = Test;
                [Test] procedure ReadsBoth() var R: Record Both; begin if R.Count() <> 2 then Error('rows'); end; }",
    );
    assert!(
        matches!(&o[0].1, Outcome::NotRun(r) if r.contains("subscribers of one codeunit") && r.contains("not pinned")),
        "{o:?}"
    );
}

// ADR-046 amendment 1, A2 d (kept by amendment 3 where the order is not pinned): SystemRowVersion orders rows across tables
// (the file header of corpus:"LT BF Install Tests"), so in an app with two install routines in one part in different
// blocks of 65536 ids, the row version of a row install code wrote shows their order. A row
// the test wrote itself is answered.
#[test]
fn the_row_version_of_an_install_row_is_refused_when_the_order_of_the_routines_is_not_known() {
    let o = outcomes(
        "table 60900 A { fields { field(1; K; Code[10]) { } } }
            table 60901 B { fields { field(1; K; Code[10]) { } } }
            codeunit 60907 Inst { Subtype = Install;
                trigger OnInstallAppPerCompany() var R: Record A; begin R.K := 'A'; R.Insert(); end; }
            codeunit 70905 Subs {
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Extension Triggers\", 'OnInstallAppPerCompany', '', false, false)]
                local procedure PerCompany() var R: Record B; begin R.K := 'B'; R.Insert(); end; }
            codeunit 60102 T { Subtype = Test;
                [Test] procedure GetsTheRow() var R: Record A; begin R.Get('A'); end;
                [Test] procedure ReadsItsVersion() var R: Record A; V: BigInteger; begin R.Get('A'); V := R.SystemRowVersion; end;
                [Test] procedure ReadsOwnRowVersion() var R: Record A; V: BigInteger; begin R.K := 'T'; R.Insert(); V := R.SystemRowVersion; if V = 0 then Error('no version'); end; }",
    );
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert!(
        matches!(&o[1].1, Outcome::NotRun(r) if r.contains("SystemRowVersion") && r.contains("not pinned")),
        "{o:?}"
    );
    assert_eq!(o[2].1, Outcome::Pass, "{o:?}");
}

// ADR-046 amendment 3: install codeunits of one app run in ascending object id in each company and in the per-database
// part, whatever their names and source order, and a SingleInstance codeunit's state carries from one to the next and
// starts again per part (corpus PR 807, writer UM, branch al-runtime-rs-staging-pub-um e3b2eedf,
// corpus:"LT UM Install Order Tests"/InstallCodeunits_OneApp_RunOrderPerPart; fact 5 for subscribers between them,
// corpus:"LT BF Install Tests"/InstallOrder_AllInstallRows_InSystemRowVersionOrder). Until that file is in the pinned corpus a test that reads what
// they wrote is a flagged pass.
#[test]
fn install_routines_of_one_app_run_in_ascending_object_id_and_share_single_instance_state() {
    let main = "table 60430 Log { fields { field(1; Id; Integer) { AutoIncrement = true; } field(2; Names; Text[250]) { } field(3; Calls; Integer) { } } }
        table 60429 DbLog { DataPerCompany = false; fields { field(1; Id; Integer) { AutoIncrement = true; } field(2; Names; Text[250]) { } } }
        codeunit 60436 State { SingleInstance = true; var Names: Text; Calls: Integer;
            procedure Append(N: Text): Text begin Calls += 1; Names += N + ';'; exit(Names); end;
            procedure CallCount(): Integer begin exit(Calls); end; }
        codeunit 60437 Writer {
            procedure Co(N: Text) var R: Record Log; S: Codeunit State; begin R.Names := S.Append(N); R.Calls := S.CallCount(); R.Insert(); end;
            procedure Db(N: Text) var R: Record DbLog; S: Codeunit State; begin R.Names := S.Append(N); R.Insert(); end; }
        codeunit 60435 \"Zz Install\" { Subtype = Install;
            trigger OnInstallAppPerCompany() var W: Codeunit Writer; begin W.Co('Zz'); end;
            trigger OnInstallAppPerDatabase() var W: Codeunit Writer; begin W.Db('Zz'); end; }
        codeunit 60433 \"Cu Install\" { Subtype = Install;
            trigger OnInstallAppPerCompany() var W: Codeunit Writer; begin W.Co('Cu'); end;
            trigger OnInstallAppPerDatabase() var W: Codeunit Writer; begin W.Db('Cu'); end; }
        codeunit 60431 \"Mu Install\" { Subtype = Install;
            trigger OnInstallAppPerCompany() var W: Codeunit Writer; begin W.Co('Mu'); end;
            trigger OnInstallAppPerDatabase() var W: Codeunit Writer; begin W.Db('Mu'); end; }
        codeunit 60438 Subs {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Extension Triggers\", 'OnInstallAppPerCompany', '', false, false)]
            local procedure PerCompany() var W: Codeunit Writer; begin W.Co('Sub'); end; }
        codeunit 60434 \"Ay Install\" { Subtype = Install;
            trigger OnInstallAppPerCompany() var W: Codeunit Writer; begin W.Co('Ay'); end;
            trigger OnInstallAppPerDatabase() var W: Codeunit Writer; begin W.Db('Ay'); end; }
        codeunit 60432 \"b Install\" { Subtype = Install;
            trigger OnInstallAppPerCompany() var W: Codeunit Writer; begin W.Co('b'); end;
            trigger OnInstallAppPerDatabase() var W: Codeunit Writer; begin W.Db('b'); end; }
        codeunit 60102 T { Subtype = Test;
            [Test] procedure PerCompanyOrder() var R: Record Log; Seen: Text;
            begin R.SetCurrentKey(Id); if R.FindSet() then repeat Seen += R.Names + '|' + Format(R.Calls) + ' '; until R.Next() = 0;
                if Seen <> 'Mu;|1 Mu;b;|2 Mu;b;Cu;|3 Mu;b;Cu;Ay;|4 Mu;b;Cu;Ay;Zz;|5 Mu;b;Cu;Ay;Zz;Sub;|6 ' then Error('%1', Seen); end;
            [Test] procedure PerDatabaseOrder() var R: Record DbLog;
            begin R.FindLast(); if R.Names <> 'Mu;b;Cu;Ay;Zz;' then Error('%1', R.Names); end; }";
    let (o, hits) = outcomes_and_hits_of_apps(&[("main", &[], main)], "T");
    for (n, r) in &o {
        assert_eq!(*r, Outcome::Pass, "{n}: {o:?}");
    }
    // The order is pinned (corpus:"LT UR Block Order Tests"/MainApp_InstallRoutines_OrderAcrossIdBlocks): no pass rests on an assumption.
    for (n, h) in &hits {
        assert!(h.is_empty(), "{n}: {hits:?}");
    }
}

// ADR-046 amendment 1, A4 items 1 and 2: the install runs in a session of its own, not the test session
// (corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder), and a SingleInstance codeunit starts again in each company and in
// the per-database part (`counter=1` in rows #1, #4 and #7, corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder); the test session does not see the
// install run's SingleInstance state (corpus:"LT V Platform Event Tests"/EventLog_RowsWrittenBeforeTheTestSessionStarted).
#[test]
fn the_install_session_is_its_own_and_single_instance_state_starts_again_per_part() {
    let o = outcomes(
        "table 60900 Db { DataPerCompany = false; fields { field(1; K; Code[10]) { } field(2; N; Integer) { } } }
            table 60901 Co { fields { field(1; K; Code[10]) { } field(2; N; Integer) { } field(3; Sid; Integer) { } } }
            codeunit 60906 State { SingleInstance = true; var N: Integer; procedure Next(): Integer begin N += 1; exit(N); end; }
            codeunit 60907 Inst { Subtype = Install;
                trigger OnInstallAppPerCompany() var R: Record Co; S: Codeunit State; begin R.K := 'CO'; R.N := S.Next(); R.Sid := SessionId(); R.Insert(); end;
                trigger OnInstallAppPerDatabase() var R: Record Db; S: Codeunit State; begin R.K := 'DB'; R.N := S.Next(); R.Insert(); end; }
            codeunit 60102 T { Subtype = Test;
                [Test] procedure PerCompanyCounter() var R: Record Co; begin R.Get('CO'); if R.N <> 1 then Error('counter %1', R.N); end;
                [Test] procedure PerDatabaseCounter() var R: Record Db; begin R.Get('DB'); if R.N <> 1 then Error('counter %1', R.N); end;
                [Test] procedure TestSessionCounter() var S: Codeunit State; begin if S.Next() <> 1 then Error('counter'); end;
                [Test] procedure NotTheTestSession() var R: Record Co; begin R.Get('CO'); if (R.Sid = SessionId()) or (R.Sid <= 0) then Error('session %1', R.Sid); end; }",
    );
    for (n, r) in &o {
        assert_eq!(*r, Outcome::Pass, "{n}: {o:?}");
    }
}

// ADR-046 amendment 1, A3: one app's whole install (per company, then per database) ends before the next app's begins
// (corpus:"LT BF Install Tests"/InstallOrder_AllInstallRows_InSystemRowVersionOrder, the fixture app's three rows come first), in dependency order.
#[test]
fn two_apps_under_test_install_one_after_the_other() {
    let dep = "table 60900 DbA { DataPerCompany = false; fields { field(1; K; Code[10]) { } } }
        codeunit 60901 InstA { Subtype = Install;
            trigger OnInstallAppPerDatabase() var R: Record DbA; begin R.K := 'A'; R.Insert(); end; }";
    let main = "table 60910 CoB { fields { field(1; K; Code[10]) { } } }
        codeunit 60911 InstB { Subtype = Install;
            trigger OnInstallAppPerCompany() var A: Record DbA; R: Record CoB; begin if A.Get('A') then R.K := 'SEEN' else R.K := 'NOT'; R.Insert(); end; }
        codeunit 60912 T { Subtype = Test;
            [Test] procedure SawTheFirstApp() var R: Record CoB; begin R.Get('SEEN'); end; }";
    let o = outcomes_of_apps(&[("dep", &[], dep), ("main", &["dep"], main)], "T");
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
}

// ADR-046 amendment 1, A4 item 4: the install session raises Company Triggers OnCompanyOpen and OnCompanyOpenCompleted in
// each company before the install routines run there, and not in the per-database part
// (corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder, `company open calls=2` and `=0`, subscribers at
// corpus:"LT BF Company Open Subs").
#[test]
fn company_triggers_run_in_the_install_session_before_the_per_company_routines() {
    let o = outcomes(
        "table 60900 Db { DataPerCompany = false; fields { field(1; K; Code[10]) { } field(2; N; Integer) { } } }
            table 60901 Co { fields { field(1; K; Code[10]) { } field(2; N; Integer) { } } }
            codeunit 60906 Opens { SingleInstance = true; var N: Integer; procedure Add() begin N += 1; end; procedure Calls(): Integer begin exit(N); end; }
            codeunit 60908 OpenSubs {
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
                local procedure Open() var S: Codeunit Opens; begin S.Add(); end;
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
                local procedure Completed() var S: Codeunit Opens; begin S.Add(); end; }
            codeunit 60907 Inst { Subtype = Install;
                trigger OnInstallAppPerCompany() var R: Record Co; S: Codeunit Opens; begin R.K := 'CO'; R.N := S.Calls(); R.Insert(); end;
                trigger OnInstallAppPerDatabase() var R: Record Db; S: Codeunit Opens; begin R.K := 'DB'; R.N := S.Calls(); R.Insert(); end; }
            codeunit 60102 T { Subtype = Test;
                [Test] procedure PerCompany() var R: Record Co; begin R.Get('CO'); if R.N <> 2 then Error('calls %1', R.N); end;
                [Test] procedure PerDatabase() var R: Record Db; begin R.Get('DB'); if R.N <> 0 then Error('calls %1', R.N); end; }",
    );
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
}

// ADR-046 amendment 1, A4 item 4: the install session of an app raises Company Triggers OnCompanyOpen and
// OnCompanyOpenCompleted to the subscribers of an app installed earlier too (probe Q3,
// events/subscriber-order/BwSubscriberOrderTests.al:24-33, :74-104; install-upgrade/IcInstallCanCreateTaskTests.al:180-181).
// A per-company install routine that reads what another app's subscriber wrote sees it, and a test that reads what it
// wrote is a clean pass.
#[test]
fn company_triggers_of_other_installed_apps_run_in_the_install_session() {
    let dep = "table 60900 Feature { fields { field(1; K; Code[10]) { } } }
        codeunit 60901 DepOpen {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
            local procedure Open() var F: Record Feature; begin F.K := 'F'; if F.Insert() then; end; }";
    let main = "table 60910 Log { fields { field(1; K; Code[10]) { } field(2; Seen; Boolean) { } } }
        table 60913 Other { fields { field(1; K; Code[10]) { } } }
        codeunit 60911 Inst { Subtype = Install;
            trigger OnInstallAppPerCompany() var F: Record Feature; L: Record Log; begin L.K := 'L'; L.Seen := F.Get('F'); L.Insert(); end; }
        codeunit 60912 T { Subtype = Test;
            [Test] procedure ReadsWhatTheInstallSaw() var L: Record Log; begin L.Get('L'); if not L.Seen then Error('not seen'); end;
            [Test] procedure TouchesNoneOfIt() var O: Record Other; begin O.K := 'X'; O.Insert(); end; }";
    let (o, hits) = outcomes_and_hits_of_apps(&[("dep", &[], dep), ("main", &["dep"], main)], "T");
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    let of = |n: &str| hits.iter().find(|(t, _)| t == n).map(|(_, h)| h.clone());
    assert_eq!(of("ReadsWhatTheInstallSaw"), None, "{hits:?}");
    assert_eq!(of("TouchesNoneOfIt"), None, "{hits:?}");
}

// The order in which the install session raises one Company Triggers event to the subscribers of two different apps is
// not pinned (`install-company-triggers-cross-app-order`): when one of them writes a table the other reads, what they and
// the install routines that read it write is a flagged pass. Here the pair is of two dependency apps, which the test
// session does not raise OnCompanyOpen to (`open_test_session_company`): a test that touches none of it is a clean pass.
#[test]
fn company_triggers_subscribers_of_two_dependency_apps_that_share_a_table_flag_what_reaches_them() {
    let dep_a = "table 60900 Feature { fields { field(1; K; Code[10]) { } } }
        codeunit 60901 DepOpen {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
            local procedure Open() var F: Record Feature; begin F.K := 'F'; if F.Insert() then; end; }";
    let dep_b = "table 60920 Shared { fields { field(1; K; Code[10]) { } field(2; Seen; Boolean) { } } }
        codeunit 60921 DepBOpen {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
            local procedure Open() var F: Record Feature; S: Record Shared; begin S.K := 'S'; S.Seen := F.Get('F'); if S.Insert() then; end; }";
    let main = "table 60910 Log { fields { field(1; K; Code[10]) { } field(2; Seen; Boolean) { } } }
        table 60913 Other { fields { field(1; K; Code[10]) { } } }
        codeunit 60911 Inst { Subtype = Install;
            trigger OnInstallAppPerCompany() var S: Record Shared; L: Record Log; begin L.K := 'L'; L.Seen := S.Get('S'); L.Insert(); end; }
        codeunit 60912 T { Subtype = Test;
            [Test] procedure ReadsWhatTheInstallSaw() var L: Record Log; begin L.Get('L'); if not L.Seen then Error('not seen'); end;
            [Test] procedure TouchesNoneOfIt() var O: Record Other; begin O.K := 'X'; O.Insert(); end; }";
    let apps: [(&str, &[&str], &str); 3] = [
        ("dep_a", &[], dep_a),
        ("dep_b", &["dep_a"], dep_b),
        ("main", &["dep_a", "dep_b"], main),
    ];
    let (o, hits) = outcomes_and_hits_of_apps(&apps, "T");
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    let of = |n: &str| hits.iter().find(|(t, _)| t == n).map(|(_, h)| h.clone());
    assert_eq!(
        of("ReadsWhatTheInstallSaw"),
        Some(vec!["install-company-triggers-cross-app-order"]),
        "{hits:?}"
    );
    assert_eq!(of("TouchesNoneOfIt"), None, "{hits:?}");
}

// The pair of a dependency app's and the app under test's subscriber: the test session raises OnCompanyOpen to the app
// under test's subscribers again, before the first test (`open_test_session_company`), and that one touches the shared
// table, so the company open of every test relies on the order (main's result: every test of the session is flagged).
#[test]
fn company_triggers_subscribers_of_two_apps_that_share_a_table_are_a_flagged_pass() {
    let dep = "table 60900 Feature { fields { field(1; K; Code[10]) { } } }
        codeunit 60901 DepOpen {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
            local procedure Open() var F: Record Feature; begin F.K := 'F'; if F.Insert() then; end; }";
    let main = "table 60910 Log { fields { field(1; K; Code[10]) { } field(2; Seen; Boolean) { } } }
        table 60913 Other { fields { field(1; K; Code[10]) { } } }
        codeunit 60911 MainOpen {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
            local procedure Open() var F: Record Feature; L: Record Log; begin L.K := 'L'; L.Seen := F.Get('F'); if L.Insert() then; end; }
        codeunit 60914 Inst { Subtype = Install;
            trigger OnInstallAppPerCompany() var O: Record Other; begin end; }
        codeunit 60912 T { Subtype = Test;
            [Test] procedure ReadsWhatTheSubscriberWrote() var L: Record Log; begin L.Get('L'); if not L.Seen then Error('not seen'); end;
            [Test] procedure TouchesNoneOfIt() var O: Record Other; begin O.K := 'X'; O.Insert(); end; }";
    let (o, hits) = outcomes_and_hits_of_apps(&[("dep", &[], dep), ("main", &["dep"], main)], "T");
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    let of = |n: &str| hits.iter().find(|(t, _)| t == n).map(|(_, h)| h.clone());
    assert_eq!(
        of("ReadsWhatTheSubscriberWrote"),
        Some(vec!["install-company-triggers-cross-app-order"]),
        "{hits:?}"
    );
    assert_eq!(
        of("TouchesNoneOfIt"),
        Some(vec!["install-company-triggers-cross-app-order"]),
        "{hits:?}"
    );
}

// ADR-046 amendment 1, A4 item 4: when a Company Triggers subscriber of any installed app cannot run in this runtime, the
// install session stops there as for the app's own subscribers: what the subscribers did is rolled back. ADR-083 decision
// 2: the app's per-company install routines run after it, and a test that touches what they or the subscribers write runs
// marked. The per-database part, which raises no Company Triggers, runs clean.
#[test]
fn when_another_apps_company_triggers_subscriber_cannot_run_the_per_company_install_runs_marked() {
    let dep = "table 60900 Feature { fields { field(1; K; Code[10]) { } } }
        codeunit 60901 DepOpen {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
            local procedure Open() var F: Record Feature; begin F.K := 'F'; F.Insert(); end; }
        codeunit 60902 DepOpenLater {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
            local procedure Open() begin Debugger.Deactivate(); end; }";
    let main = "table 60910 Log { fields { field(1; K; Code[10]) { } field(2; Seen; Boolean) { } } }
        table 60913 Other { DataPerCompany = false; fields { field(1; K; Code[10]) { } } }
        codeunit 60911 Inst { Subtype = Install;
            trigger OnInstallAppPerCompany() var L: Record Log; begin L.K := 'L'; L.Insert(); end; }
        codeunit 60914 InstOther { Subtype = Install;
            trigger OnInstallAppPerDatabase() var O: Record Other; begin O.K := 'O'; O.Insert(); end; }
        codeunit 60912 T { Subtype = Test;
            [Test] procedure ReadsWhatTheInstallWrote() var L: Record Log; begin L.FindFirst(); end;
            [Test] procedure ReadsWhatTheSubscriberWrote() var F: Record Feature; begin F.FindFirst(); end;
            [Test] procedure ReadsTheOtherRow() var O: Record Other; begin O.Get('O'); end; }";
    let (o, hits) = outcomes_and_hits_of_apps(&[("dep", &[], dep), ("main", &["dep"], main)], "T");
    let of = |n: &str| hits.iter().find(|(t, _)| t == n).map(|(_, h)| h.clone());
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert_eq!(
        of("ReadsWhatTheInstallWrote"),
        Some(vec!["ran-after-refused-step"]),
        "{hits:?}"
    );
    assert!(
        matches!(&o[1].1, Outcome::Fail(m) if m.starts_with("The Feature table is empty.\nran after refused install code (Company Triggers subscriber codeunit \"DepOpen\".Open")
            && m.contains("DepOpenLater.Open")),
        "{o:?}"
    );
    assert_eq!(o[2].1, Outcome::Pass, "{o:?}");
    assert_eq!(of("ReadsTheOtherRow"), None, "{hits:?}");
}

// Al-runner issue 5751: install code runs without a client. A plain Message does not stop it, GuiAllowed() is false,
// CurrentClientType() is SOAP, StrMenu, Confirm and Page.Run raise CallbackNotAllowed, Dialog, Hyperlink and
// Notification.Send do nothing (corpus:"LT RL Install Ui Tests"/InstallSubscriber_PlainMessageAndOtherUi, corpus:"LT RL Install Ui Tests"/InstallSubscriberPerDatabase_PlainMessage; Confirm, Page.RunModal with a write open and
// a Commit in a TryFunction: corpus:"LT CM Install Leads"/Item41_InstallCode_CallsInATryFunction).
#[test]
fn install_code_runs_without_a_client() {
    let o = outcomes(
        "table 60900 Seed { fields { field(1; K; Code[30]) { } field(2; Txt; Text[2048]) { } } }
            table 60901 SeedDb { DataPerCompany = false; fields { field(1; K; Code[30]) { } field(2; Txt; Text[2048]) { } } }
            page 60903 \"Ui Page\" { PageType = Card; SourceTable = Seed; layout { area(Content) { field(K; Rec.K) { } } } }
            codeunit 60902 Subs {
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Extension Triggers\", 'OnInstallAppPerCompany', '', false, false)]
                local procedure PerCompany() var Dlg: Dialog; begin
                    Add('GUI', Format(GuiAllowed())); Add('CLIENT', Format(CurrentClientType()));
                    ClearLastError(); Message('install message %1', 1); Add('AFTER', 'reached'); Add('LASTERR', GetLastErrorText());
                    if GuiAllowed() then Add('GUARD', 'taken') else Add('GUARD', 'skipped');
                    Add('STRMENU', Outcome(TryStrMenu())); Add('CONFIRM', Outcome(TryConfirm()));
                    Add('DIALOG', Outcome(TryDialog(Dlg))); Add('PAGE', Outcome(TryPageRun()));
                    Add('LINK', Outcome(TryLink())); Add('NOTE', Outcome(TryNote())); Add('MODAL', Outcome(TryModal()));
                    Add('COMMIT', Outcome(TryCommit())); Add('AFTERCOMMIT', 'reached'); end;
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Extension Triggers\", 'OnInstallAppPerDatabase', '', false, false)]
                local procedure PerDatabase() var R: Record SeedDb; begin
                    Message('per database'); R.K := 'GUI'; R.Txt := Format(GuiAllowed()); R.Insert(); end;
                local procedure Outcome(Ok: Boolean): Text var T: Text; begin
                    if Ok then T := 'ok' else T := 'error: ' + GetLastErrorText() + ' | code: ' + GetLastErrorCode(); ClearLastError(); exit(T); end;
                [TryFunction] local procedure TryStrMenu() begin if StrMenu('one,two', 2, 'pick one') = 0 then; end;
                [TryFunction] local procedure TryConfirm() begin if Confirm('sure?') then; end;
                [TryFunction] local procedure TryDialog(var Dlg: Dialog) begin Dlg.Open('dialog #1####'); Dlg.Update(1, 'x'); Dlg.Close(); end;
                [TryFunction] local procedure TryPageRun() begin Page.Run(Page::\"Ui Page\"); end;
                [TryFunction] local procedure TryCommit() begin Commit(); end;
                [TryFunction] local procedure TryModal() begin Page.RunModal(Page::\"Ui Page\"); end;
                [TryFunction] local procedure TryLink() begin Hyperlink('https://example.com'); end;
                [TryFunction] local procedure TryNote() var N: Notification; begin N.Message('note'); N.Send(); end;
                local procedure Add(K: Code[30]; T: Text) var R: Record Seed; begin R.K := K; R.Txt := T; if R.Insert() then; end; }
            codeunit 60102 T { Subtype = Test;
                local procedure S(K: Code[30]): Text var R: Record Seed; begin if not R.Get(K) then exit('<missing>'); exit(R.Txt); end;
                local procedure Is(K: Code[30]; Expected: Text) begin if S(K) <> Expected then Error('%1: %2', K, S(K)); end;
                [Test] procedure PerCompany() begin
                    Is('GUI', 'No'); Is('CLIENT', 'SOAP'); Is('AFTER', 'reached'); Is('LASTERR', ''); Is('GUARD', 'skipped');
                    Is('STRMENU', 'error: Microsoft Dynamics 365 Business Central Data Services attempted to issue a client callback to show a selection menu: pick one (CodeUnit 60902 Subs). Client callbacks are not supported on Microsoft Dynamics 365 Business Central Data Services. | code: CallbackNotAllowed');
                    Is('CONFIRM', 'error: Microsoft Dynamics 365 Business Central Data Services attempted to issue a client callback to show a confirmation dialog box: sure? (CodeUnit 60902 Subs). Client callbacks are not supported on Microsoft Dynamics 365 Business Central Data Services. | code: CallbackNotAllowed');
                    Is('DIALOG', 'ok');
                    Is('PAGE', 'error: Microsoft Dynamics 365 Business Central Data Services attempted to issue a client callback to run page 60903 Ui Page. Client callbacks are not supported on Microsoft Dynamics 365 Business Central Data Services. | code: CallbackNotAllowed');
                    Is('LINK', 'ok'); Is('NOTE', 'ok');
                    Is('MODAL', 'error: An error occurred and the transaction is stopped. Contact your administrator or partner for further assistance. | code: DB:Ok');
                    Is('COMMIT', 'ok'); Is('AFTERCOMMIT', 'reached'); end;
                [Test] procedure PerDatabase() var R: Record SeedDb; begin R.Get('GUI'); if R.Txt <> 'No' then Error('%1', R.Txt); end;
                [Test] procedure TestHasAClient() begin if not GuiAllowed() then Error('no client'); end; }",
    );
    for (n, r) in &o {
        assert_eq!(*r, Outcome::Pass, "{n}: {o:?}");
    }
}

// The reporter's shape of al-runner issue 5751: an install codeunit writes its setup row, then shows a Message, plain or
// behind `if GuiAllowed()` (pins as above, corpus:"LT RL Install Ui Tests"/InstallSubscriber_PlainMessageAndOtherUi).
#[test]
fn an_install_codeunit_that_shows_a_message_keeps_its_setup_row() {
    let o = outcomes(
        "table 60900 Setup { fields { field(1; K; Code[10]) { } field(2; Gui; Boolean) { } } }
            codeunit 60907 Inst { Subtype = Install;
                trigger OnInstallAppPerCompany() var R: Record Setup; begin
                    R.K := 'PLAIN'; R.Gui := GuiAllowed(); R.Insert(); Message('Setup done.');
                    if GuiAllowed() then Message('Guarded.');
                    R.K := 'AFTER'; R.Insert(); end; }
            codeunit 60102 T { Subtype = Test;
                [Test] procedure SetupRowStays() var R: Record Setup; begin R.Get('PLAIN'); R.Get('AFTER'); end;
                [Test] procedure GuiAllowedIsFalseInInstallCode() var R: Record Setup; begin R.Get('PLAIN'); if R.Gui then Error('GuiAllowed'); end; }",
    );
    for (n, r) in &o {
        assert_eq!(*r, Outcome::Pass, "{n}: {o:?}");
    }
}

// Al-runner issue 5743: when the test session opens the company, Base Application's LogInManagement sets WorkDate to
// GetDefaultWorkDate() (the last G/L entry's date in a demo company), so OnRun and the first test see that date
// (corpus:"LT RL WorkDate Start Tests"/WorkDateAtCodeunitStart); install code still sees today (errors/
// corpus:"LT RL Install Ui Tests"/InstallSubscriber_PlainMessageAndOtherUi). Here codeunit 40 stands in for Base Application's.
#[test]
fn the_test_session_starts_on_the_login_work_date() {
    let o = outcomes(
        "table 60900 Seen { fields { field(1; K; Code[10]) { } field(2; D; Date) { } field(3; IsToday; Boolean) { } } }
            codeunit 40 LogInManagement {
                procedure GetDefaultWorkDate(): Date begin exit(20240115D); end; }
            codeunit 60907 Inst { Subtype = Install;
                trigger OnInstallAppPerCompany() var R: Record Seen; begin R.K := 'INSTALL'; R.IsToday := WorkDate() = Today(); R.Insert(); end; }
            codeunit 60102 T { Subtype = Test;
                var OnRunDate: Date;
                trigger OnRun() begin OnRunDate := WorkDate(); end;
                [Test] procedure OnRunAndTest() begin
                    if OnRunDate <> 20240115D then Error('OnRun %1', OnRunDate);
                    if WorkDate() <> 20240115D then Error('test %1', WorkDate()); end;
                [Test] procedure InstallSawToday() var R: Record Seen; begin R.Get('INSTALL'); if not R.IsToday then Error('install'); end; }",
    );
    for (n, r) in &o {
        assert_eq!(*r, Outcome::Pass, "{n}: {o:?}");
    }
}
