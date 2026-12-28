//! The measured rules of an error in a company-open subscriber of a started session, one test per rule or rule pair
//! (BC 28.5 and 29.0; corpus-pr2924:"LT SIE Tests", codeunit 96157). The rule numbers count the measured rules of al-runner
//! pull request 12131. The statement form of a failed open (rules 4 to 6) is al-runner issue 12200.
use super::*;

const EVENTS: [&str; 4] = [
    "OnAfterInitialization",
    "OnCompanyOpen",
    "OnAfterLogin",
    "OnCompanyOpenCompleted",
];

/// The subscriber codeunit `id` of `event`: Company Triggers raises two of the events, System Initialization the two others.
fn on(id: u32, event: &str, body: &str) -> String {
    let src = sub(id, event, body);
    match event {
        "OnAfterInitialization" | "OnAfterLogin" => {
            src.replace("Codeunit::\"Company Triggers\"", "Codeunit::\"System Initialization\"")
        }
        _ => src,
    }
}

fn note(text: &str) -> String {
    format!("L.Id := 0; L.E := '{text}'; L.Insert();")
}

/// One subscriber of each event that notes its number, except `event`, whose body is `body`.
fn four(event: &str, body: &str) -> Vec<String> {
    (EVENTS.iter().zip(1..))
        .map(|(e, n)| match *e == event {
            true => on(50960 + n, e, body),
            false => on(50960 + n, e, &note(&n.to_string())),
        })
        .collect()
}

/// Rules 2 and 3 for OnAfterInitialization: the open fails, no later step and no OnRun happen, committed rows stay, every
/// uncommitted write of the started session goes back
/// (corpus-pr2924:"LT SIE Tests"/OnAfterInitialization_ErrorAfterCommit_Function, OnAfterInitialization_Error_Function).
#[test]
fn an_on_after_initialization_error_keeps_committed_rows_only() {
    let body = format!("{} Commit(); {} Error('no');", note("committed"), note("gone"));
    assert_eq!(
        started_after_microsoft(&four("OnAfterInitialization", &body)),
        "false:committed;"
    );
}

/// Rules 7 and 8 for OnAfterInitialization and OnCompanyOpen: the function form, also inside a TryFunction, keeps the earlier
/// last error; the SessionId variable takes the failed session's own id, old value 0 or -5
/// (corpus-pr2924:"LT SIE Tests"/OnAfterInitialization_Error_FunctionInTry, OnCompanyOpen_Error_FunctionInTry,
/// OnAfterInitialization_Error_Function_IdWasZero, OnCompanyOpen_Error_Function_IdWasZero).
#[test]
fn a_failed_open_keeps_the_last_error_and_gives_its_id() {
    let starter = "codeunit 50949 Kept {
        procedure Start(): Text var Id: Integer; A: Boolean; begin
            asserterror Error('earlier');
            A := StartSession(Id, Codeunit::Started);
            exit(Format(A, 0, 9) + ':' + Format(Id - SessionId()) + ':' + GetLastErrorText());
        end;
        [TryFunction] local procedure Try(var Id: Integer) var A: Boolean; begin A := StartSession(Id, Codeunit::Started); end;
        procedure StartInTry(): Text var Id: Integer; T: Boolean; begin
            Id := -5;
            asserterror Error('earlier');
            T := Try(Id);
            exit(Format(T, 0, 9) + ':' + Format(Id - SessionId()) + ':' + GetLastErrorText());
        end;
    }";
    for event in ["OnAfterInitialization", "OnCompanyOpen"] {
        let subs = four(event, "Error('boom');").concat();
        let src = format!("{BASE} {starter} {subs}");
        let apps: [App<'_>; 2] = [("S", &[], SYSTEM_INITIALIZATION, false), ("A", &[0], &src, true)];
        let ids = [al_ir::SYSTEM_APPLICATION_APP_ID.to_string(), "app1".to_string()];
        for (routine, expected) in [("Start", "false:1:earlier"), ("StartInTry", "true:1:earlier")] {
            let mut s = session_of(program_with_ids(&ids, &apps));
            assert_eq!(call_of(&mut s, "Kept", routine), expected, "{event} {routine}");
        }
    }
}

/// Rules 9 and 10: an error of an OnAfterLogin or OnCompanyOpenCompleted subscriber is swallowed; only its uncommitted writes
/// go back, its committed row stays, the other steps and OnRun happen
/// (corpus-pr2924:"LT SIE Tests"/OnAfterLogin_ErrorAfterCommit_Function, OnCompanyOpenCompleted_ErrorAfterCommit_Function).
#[test]
fn an_error_after_the_open_ends_its_subscriber_only() {
    let body = format!("{} Commit(); {} Error('no');", note("kept"), note("gone"));
    for (event, expected) in [
        ("OnAfterLogin", "true:1;2;kept;4;run;"),
        ("OnCompanyOpenCompleted", "true:1;2;3;kept;run;"),
    ] {
        assert_eq!(started_after_microsoft(&four(event, &body)), expected, "{event}");
    }
}

/// Rule 9, the other forms: nothing is raised, so the statement returns and `asserterror` finds nothing to catch
/// (corpus-pr2924:"LT SIE Tests"/OnAfterLogin_Error_Statement, OnCompanyOpenCompleted_Error_Statement).
#[test]
fn a_swallowed_error_leaves_asserterror_nothing_to_catch() {
    for event in ["OnAfterLogin", "OnCompanyOpenCompleted"] {
        let subs = four(event, "Error('no');").concat();
        let src = format!("{BASE} {subs}");
        let apps: [App<'_>; 2] = [("S", &[], SYSTEM_INITIALIZATION, false), ("A", &[0], &src, true)];
        let ids = [al_ir::SYSTEM_APPLICATION_APP_ID.to_string(), "app1".to_string()];
        let mut s = session_of(program_with_ids(&ids, &apps));
        call_starter(&mut s, "StartStatement").expect("the statement returns");
        let mut s = session_of(program_with_ids(&ids, &apps));
        let raised = call_starter(&mut s, "StartAsserted");
        assert!(matches!(raised, Err(Signal::Error(_))), "{event}: {raised:?}");
    }
}

/// Rule 12: `asserterror` in a subscriber leaves the open going and takes back every uncommitted write of the started session
/// so far: in OnCompanyOpen also the one of OnAfterInitialization, which shares its transaction
/// (corpus-pr2924:"LT SIE Tests"/OnAfterInitialization_CaughtByAssertError_Function and the same case of the three other events).
#[test]
fn asserterror_in_a_subscriber_rolls_back_what_the_session_has_not_committed() {
    let body = format!("{} asserterror Error('no');", note("gone"));
    for (event, expected) in [
        ("OnAfterInitialization", "true:2;3;4;run;"),
        ("OnCompanyOpen", "true:3;4;run;"),
        ("OnAfterLogin", "true:1;2;4;run;"),
        ("OnCompanyOpenCompleted", "true:1;2;3;run;"),
    ] {
        assert_eq!(started_after_microsoft(&four(event, &body)), expected, "{event}");
    }
}

/// Rule 13: two subscribers of OnAfterInitialization or OnCompanyOpen: an error of the first stops the second, whose
/// committed row would otherwise stay; an error of the second takes the first's write back
/// (corpus-pr2924:"LT SIE Tests"/OnAfterInitialization_TwoSubscribers_Sub1Raises and Sub2Raises, the same of OnCompanyOpen).
#[test]
fn two_subscribers_of_the_open_fail_together() {
    let stays = format!("{} Commit();", note("second"));
    for event in ["OnAfterInitialization", "OnCompanyOpen"] {
        let first_raises = [on(50971, event, "Error('no');"), on(50972, event, &stays)];
        assert_eq!(started_after_microsoft(&first_raises), "false:", "{event}");
        let second_raises = [on(50971, event, &note("first")), on(50972, event, "Error('no');")];
        assert_eq!(started_after_microsoft(&second_raises), "false:", "{event}");
    }
}

/// Rule 14: two subscribers of OnAfterLogin or OnCompanyOpenCompleted: whichever raises, the other runs and keeps its write
/// (corpus-pr2924:"LT SIE Tests"/OnAfterLogin_TwoSubscribers_Sub1Raises and Sub2Raises, the same of OnCompanyOpenCompleted).
#[test]
fn two_subscribers_after_the_open_fail_alone() {
    let raises = format!("{} Error('no');", note("gone"));
    for event in ["OnAfterLogin", "OnCompanyOpenCompleted"] {
        for (first, second, expected) in [
            (&raises, &note("second"), "true:second;run;"),
            (&note("first"), &raises, "true:first;run;"),
        ] {
            let subs = [on(50971, event, first), on(50972, event, second)];
            assert_eq!(started_after_microsoft(&subs), expected, "{event}");
        }
    }
}

/// Rules 15 and 16: every new session has a larger id than every earlier one, also a session started by a subscriber of any
/// of the four events or by OnRun; a start that fails uses up its id
/// (corpus-pr2924:"LT SIE Tests", the SessionIds_ cases).
#[test]
fn each_new_session_has_a_larger_id() {
    let code = "codeunit 50947 Noted { trigger OnRun() begin end; }
        codeunit 50948 Twice { procedure Start(): Text var S: Record Seen; A: Record Arm; X: Integer; Y: Integer; T: Text; R: Boolean; begin
            A.Insert(); Commit();
            R := StartSession(X, Codeunit::Noted);
            A.Delete(); Commit();
            R := StartSession(Y, Codeunit::Nests);
            T := Format(X, 0, 9) + ';' + Format(Y, 0, 9) + ';';
            if S.FindSet() then repeat T += S.E + ';'; until S.Next() = 0;
            StartSession(X, Codeunit::Noted);
            exit(T + Format(X, 0, 9));
        end; }";
    let nest =
        "Commit(); if StartSession(I, Codeunit::Noted) then begin L.Id := 0; L.E := Format(I, 0, 9); L.Insert(); end;";
    let fails = on(50973, "OnCompanyOpen", "if not A.IsEmpty() then Error('no');")
        .replace("I: Integer;", "I: Integer; A: Record Arm;");
    for event in EVENTS.iter().copied().chain(["OnRun"]) {
        let (on_run, nests) = match event {
            "OnRun" => (nest, String::new()),
            _ => {
                let body = format!("if A.IsEmpty() and O.IsEmpty() then begin O.Insert(); {nest} end;");
                let armed = on(50974, event, &body).replace("I: Integer;", "I: Integer; A: Record Arm;");
                ("", armed)
            }
        };
        let cu =
            format!("codeunit 50908 Nests {{ trigger OnRun() var L: Record Seen; I: Integer; begin {on_run} end; }}");
        let src = format!("{BASE} {code} {cu} {fails} {nests}");
        let apps: [App<'_>; 2] = [("S", &[], SYSTEM_INITIALIZATION, false), ("A", &[0], &src, true)];
        let ids = [al_ir::SYSTEM_APPLICATION_APP_ID.to_string(), "app1".to_string()];
        let mut s = session_of(program_with_ids(&ids, &apps));
        let test = s.session_id();
        let out = call_of(&mut s, "Twice", "Start");
        let got: Vec<i32> = (out.split(';')).map(|id| id.parse().expect("an id")).collect();
        // The failed start, the second one, the one it starts, the last one.
        assert_eq!(got.len(), 4, "{event}: {out}");
        assert!(test < got[0] && got.windows(2).all(|w| w[0] < w[1]), "{event}: {out}");
    }
}

/// An error of a subscriber of any of the four events takes back what is pending, also when the subscriber wrote no row
/// (measured on BC 28.5, al-runner pull request 12131: the same for all four events; assumption
/// `started-session-company-open`).
#[test]
fn a_subscriber_error_takes_back_isolated_storage_without_a_row() {
    let starter = "codeunit 50949 Iso {
        procedure Start(): Text var Id: Integer; A: Boolean; V: Text; begin
            IsolatedStorage.Set('old', 'old'); Commit();
            A := StartSession(Id, Codeunit::Started);
            if not IsolatedStorage.Get('old', V) then V := 'gone';
            exit(Format(A, 0, 9) + ':' + Format(IsolatedStorage.Contains('k'), 0, 9) + ':' + V
                + ':' + Format(IsolatedStorage.Contains('kept'), 0, 9));
        end;
    }";
    for event in EVENTS {
        // The open fails for the first two events; the two others swallow the error.
        let ok = matches!(event, "OnAfterLogin" | "OnCompanyOpenCompleted");
        for (body, expected) in [
            ("IsolatedStorage.Set('k', 'v'); Error('boom');", "false:old:false"),
            ("IsolatedStorage.Delete('old'); Error('boom');", "false:old:false"),
            ("IsolatedStorage.Set('old', 'new'); Error('boom');", "false:old:false"),
            (
                "IsolatedStorage.Set('kept', 'v'); Commit(); IsolatedStorage.Set('k', 'v'); Error('boom');",
                "false:old:true",
            ),
        ] {
            let src = format!("{BASE} {starter} {}", four(event, body).concat());
            let apps: [App<'_>; 2] = [("S", &[], SYSTEM_INITIALIZATION, false), ("A", &[0], &src, true)];
            let ids = [al_ir::SYSTEM_APPLICATION_APP_ID.to_string(), "app1".to_string()];
            let mut s = session_of(program_with_ids(&ids, &apps));
            assert_eq!(
                call_of(&mut s, "Iso", "Start"),
                format!("{ok}:{expected}"),
                "{event} {body}"
            );
        }
    }
}

/// What a session with `body` as the only subscriber of `event` leaves: the answer of `StartSession`, the rows, the tasks.
fn tasks_after(event: &str, body: &str) -> String {
    let starter = "codeunit 50949 Counts {
        procedure Start(): Text var Id: Integer; A: Boolean; T: Record \"Scheduled Task\"; L: Record Seen; S: Text; begin
            A := StartSession(Id, Codeunit::Started);
            if L.FindSet() then repeat S += L.E + ';'; until L.Next() = 0;
            exit(Format(A, 0, 9) + ':' + S + Format(T.Count()));
        end;
    }";
    // Stands for the platform table, which this harness does not load.
    let table = "table 2000000175 \"Scheduled Task\" { fields { field(1; ID; Guid) { } field(2; \"User ID\"; Guid) { } } keys { key(PK; ID) { } } }";
    let src = format!("{BASE} {table} {starter} {}", on(50961, event, body));
    let apps: [App<'_>; 2] = [("S", &[], SYSTEM_INITIALIZATION, false), ("A", &[0], &src, true)];
    let ids = [al_ir::SYSTEM_APPLICATION_APP_ID.to_string(), "app1".to_string()];
    call_of(&mut session_of(program_with_ids(&ids, &apps)), "Counts", "Start")
}

/// A task of an OnAfterInitialization or OnCompanyOpen subscriber that ends without an error is committed with the open
/// (BC 28.5, al-runner pull request 12131, assumption `started-session-company-open`). Beside another write, and in an
/// isolated subscriber, it has no reading: the session runs as if no subscriber had.
#[test]
fn a_task_of_the_open_is_committed_only_where_measured() {
    let task = "TaskScheduler.CreateTask(0, 0);";
    for event in ["OnAfterInitialization", "OnCompanyOpen"] {
        assert_eq!(tasks_after(event, task), "true:run;1", "{event}");
        let beside = format!("{task} {}", note("row"));
        assert_eq!(tasks_after(event, &beside), "true:run;0", "{event} beside a row");
    }
    for event in ["OnAfterLogin", "OnCompanyOpenCompleted"] {
        assert_eq!(tasks_after(event, task), "true:run;0", "{event}");
    }
}

/// What `StartSession` leaves when the starter committed one task before it: the answer, the rows, the tasks; then the
/// starter cancels its task, which no session may have touched.
fn changed_tasks_after(event: &str, body: &str) -> String {
    let starter = "codeunit 50949 Changes {
        procedure Start(): Text var Id: Integer; A: Boolean; H: Record Held; T: Record \"Scheduled Task\"; L: Record Seen; S: Text; begin
            H.G := TaskScheduler.CreateTask(0, 0); H.Insert(); Commit();
            A := StartSession(Id, Codeunit::Started);
            if L.FindSet() then repeat S += L.E + ';'; until L.Next() = 0;
            S := Format(A, 0, 9) + ':' + S + Format(T.Count());
            exit(S + ':' + Format(TaskScheduler.CancelTask(H.G), 0, 9));
        end;
    }
    table 50950 Held { fields { field(1; Id; Integer) { } field(2; G; Guid) { } } keys { key(PK; Id) { } } }";
    let table = "table 2000000175 \"Scheduled Task\" { fields { field(1; ID; Guid) { } field(2; \"User ID\"; Guid) { } } keys { key(PK; ID) { } } }";
    let subscriber = on(50961, event, body).replace("I: Integer;", "I: Integer; H: Record Held; G: Guid;");
    let src = format!("{BASE} {table} {starter} {subscriber}");
    let apps: [App<'_>; 2] = [("S", &[], SYSTEM_INITIALIZATION, false), ("A", &[0], &src, true)];
    let ids = [al_ir::SYSTEM_APPLICATION_APP_ID.to_string(), "app1".to_string()];
    let mut s = session_of(program_with_ids(&ids, &apps));
    let left = call_of(&mut s, "Changes", "Start");
    let restored = hit_bits().has(Assumption::TaskCancelRolledBack);
    assert!(!restored, "{event} {body}: the undone open left a cancellation behind");
    left
}

/// Only a task the open creates is measured. A subscriber that cancels a task or makes one ready, also beside a task it
/// creates, has no reading in any of the four events, with or without an error: the session runs as if no subscriber had.
#[test]
fn another_change_of_the_tasks_in_the_open_keeps_mains_answer() {
    let cancel = "H.Get(0); TaskScheduler.CancelTask(H.G);";
    let create = "G := TaskScheduler.CreateTask(0, 0);";
    for body in [
        cancel.to_string(),
        "H.Get(0); TaskScheduler.SetTaskReady(H.G);".to_string(),
        format!("{cancel} {create}"),
        format!("{create} TaskScheduler.CancelTask(G);"),
    ] {
        for event in EVENTS {
            for end in ["", " Error('no');"] {
                let body = format!("{body}{end}");
                assert_eq!(changed_tasks_after(event, &body), "true:run;1:true", "{event} {body}");
            }
        }
    }
}

/// What a session leaves when the subscriber of `event` raises an isolated event of its own app, whose subscriber's body
/// is `body`: the answer of `StartSession`, the rows, whether key `k` is there and what key `old` holds.
fn own_event_after(event: &str, body: &str) -> String {
    let starter = "codeunit 50949 Own {
        procedure Start(): Text var Id: Integer; A: Boolean; L: Record Seen; S: Text; V: Text; begin
            IsolatedStorage.Set('old', 'old'); Commit();
            A := StartSession(Id, Codeunit::Started);
            if L.FindSet() then repeat S += L.E + ';'; until L.Next() = 0;
            if not IsolatedStorage.Get('old', V) then V := 'gone';
            exit(Format(A, 0, 9) + ':' + S + Format(IsolatedStorage.Contains('k'), 0, 9) + ':' + V);
        end;
        procedure Raise() begin OnOwn(); end;
        [IntegrationEvent(false, false, true)] local procedure OnOwn() begin end;
    }";
    let listener = format!(
        "codeunit 50951 Listens {{ [EventSubscriber(ObjectType::Codeunit, Codeunit::Own, 'OnOwn', '', false, false)] local procedure S() begin {body} end; }}"
    );
    let raises = format!("Own.Raise(); {}", note("after"));
    let subscriber = on(50961, event, &raises).replace("I: Integer;", "I: Integer; Own: Codeunit Own;");
    let src = format!("{BASE} {starter} {listener} {subscriber}");
    let apps: [App<'_>; 2] = [("S", &[], SYSTEM_INITIALIZATION, false), ("A", &[0], &src, true)];
    let ids = [al_ir::SYSTEM_APPLICATION_APP_ID.to_string(), "app1".to_string()];
    call_of(&mut session_of(program_with_ids(&ids, &apps)), "Own", "Start")
}

/// An isolated event a company-open subscriber raises itself: what its failing subscriber did to isolated storage is not
/// measured, so the session runs as if no subscriber had. Without such a change, or without an error, it is served.
#[test]
fn an_own_isolated_event_in_the_open_takes_no_isolated_storage_back() {
    for event in EVENTS {
        for change in [
            "IsolatedStorage.Set('k', 'v');",
            "IsolatedStorage.Delete('old');",
            "IsolatedStorage.Set('old', 'new');",
            "IsolatedStorage.Set('k', 'v'); Commit();",
        ] {
            let body = format!("{change} Error('no');");
            assert_eq!(own_event_after(event, &body), "true:run;false:old", "{event} {body}");
        }
        assert_eq!(
            own_event_after(event, "Error('no');"),
            "true:after;run;false:old",
            "{event}"
        );
        let stays = "IsolatedStorage.Set('k', 'v');";
        assert_eq!(own_event_after(event, stays), "true:after;run;true:old", "{event}");
    }
}

/// An open that al-runner does not serve (a subscriber that sleeps) is as if no subscriber had run: its isolated storage
/// change is neither noted for the key nor counted.
#[test]
fn an_unserved_open_leaves_no_isolated_change_noted() {
    let starter = "codeunit 50949 Iso {
        procedure Start(): Text var Id: Integer; begin if StartSession(Id, Codeunit::Started) then; end;
    }";
    let body = "IsolatedStorage.Set('k', 'v'); Sleep(1);";
    let src = format!("{BASE} {starter} {}", four("OnCompanyOpen", body).concat());
    let apps: [App<'_>; 2] = [("S", &[], SYSTEM_INITIALIZATION, false), ("A", &[0], &src, true)];
    let ids = [al_ir::SYSTEM_APPLICATION_APP_ID.to_string(), "app1".to_string()];
    let mut s = session_of(program_with_ids(&ids, &apps));
    let before = s.isolated_left();
    call_of(&mut s, "Iso", "Start");
    assert_eq!(s.isolated_left().changed(), al_vm::IsoScope::default());
    assert!(!s.isolated_changed_outside_tests_since(&before));
}
