//! Host values end to end: the clock, the identity and the system field stamps (ADR-006, ADR-013).
//! Each test names the corpus test that pins the behaviour it asserts.

use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_sema::workspace::AppSource;
use al_vm::{Engine, Session};

const TABLE: &str = r#"
table 50900 "ALT T"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Amount; Integer) { }
        field(3; Note; Text[30]) { }
    }
    keys { key(PK; "No.") { } }
}
table 50902 "ALT FF" { fields { field(1; K; Integer) { } field(2; Flt; Integer) { FieldClass = FlowFilter; } field(3; Txt; Text[10]) { } } keys { key(PK; K) { } } }
table 50903 "ALT FF2" { fields { field(1; K; Integer) { } field(2; FltA; Integer) { FieldClass = FlowFilter; } field(3; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("ALT T"); } field(4; FltB; Integer) { FieldClass = FlowFilter; } field(5; Txt; Text[10]) { } } keys { key(PK; K) { } } }
table 50904 "ALT Blb" { fields { field(1; K; Integer) { } field(2; Pic; Blob) { } } keys { key(PK; K) { } } }
table 50905 "ALT Dt" { fields { field(1; K; Integer) { } field(2; At; DateTime) { } } keys { key(PK; K) { } } }
table 50906 "ALT Tm" { fields { field(1; K; Integer) { } field(2; T; Time) { } field(3; At; DateTime) { } } keys { key(PK; K) { } } }
table 2000000006 "ALT Company" { fields { field(1; Name; Text[30]) { } field(8000; Id; Guid) { } } keys { key(PK; Name) { } } }
table 81900 "ALT HGA Row" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[50]) { } field(3; Qty; Integer) { } } keys { key(PK; "No.") { } } }
table 126723 "ALT Plus Row" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { } } }
table 50901 "ALT Temp" { TableType = Temporary; fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
"#;

fn compile(body: &str) -> (std::sync::Arc<Engine>, usize) {
    let src = format!("{TABLE}\ncodeunit 50100 C {{ {body} }}");
    let (ws, l) = al_sema::lower::compile(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("f.al".into(), src)],
        }],
        &Default::default(),
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let blocked: Vec<Vec<Option<String>>> = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let oi = l.program.objects.iter().position(|o| o.name == "C").unwrap();
    for (ri, r) in l.program.objects[oi].routines.iter().enumerate() {
        if let Some(Some(why)) = blocked.get(oi).and_then(|o| o.get(ri)) {
            panic!("{} is blocked: {why}", r.name);
        }
    }
    (Engine::new(l.program, blocked), oi)
}

fn call(s: &mut Session, oi: usize, routine: &str) -> Result<Value, Signal> {
    let ri = s.engine.program.objects[oi]
        .routines
        .iter()
        .position(|r| r.name == routine)
        .unwrap();
    let inst = s.instance(oi);
    s.call(oi, ri, inst, vec![]).map(|(v, _)| v)
}

fn run(body: &str) -> Result<Value, Signal> {
    let (engine, oi) = compile(body);
    call(&mut Session::new(engine), oi, "F")
}

/// `procedure F(): Text var <vars> begin <body> end;`
fn text(vars: &str, body: &str) -> String {
    match run(&format!("procedure F(): Text var {vars} begin {body} end;")) {
        Ok(Value::Text(t)) => t.to_string(),
        other => panic!("{other:?}"),
    }
}

fn truth(vars: &str, body: &str) -> bool {
    text(vars, &format!("exit(Format({body}));")) == "Yes"
}

// ---------------------------------------------------------------- the clock

#[test]
fn today_time_and_current_datetime_come_from_one_instant() {
    // corpus:"Test Session Evaluate Regional"/TestSession_EvaluateIntoDateTime_UsesSessionRegionalPatterns, corpus:"Test Session Evaluate Regional"/TestSession_EvaluateIntoDateAndTime_Succeed, corpus:"Test DateTime Contracts"/CalcDate_CM_ReturnsEndOfCurrentMonth:
    // the three views of the clock agree.
    assert!(truth("D: DateTime;", "DT2Date(CurrentDateTime()) = Today()"));
    assert!(truth("", "CurrentDateTime() <> 0DT"));
    assert!(truth("", "Today() <> 0D"));
    assert!(truth("", "Time() <> 0T"));
}

#[test]
fn the_default_host_clock_is_frozen_at_a_known_instant() {
    // ADR-006: tests are deterministic by default. The instant is al-host's default.
    assert_eq!(text("", "exit(Format(Today(), 0, 9));"), "2024-01-15");
    assert_eq!(
        text("", "exit(Format(CurrentDateTime(), 0, 9));"),
        "2024-01-15T12:00:00Z"
    );
}

#[test]
fn sleep_moves_the_clock_by_the_time_waited() {
    // corpus:"Test Record SystemId"/Record_Rename_MovesSystemModifiedAtPastItsPreRenameValue and others call Sleep(200) between two writes and expect
    // the second stamp to be later.
    assert_eq!(
        text(
            "A: DateTime; B: DateTime;",
            "A := CurrentDateTime(); Sleep(200); B := CurrentDateTime(); exit(Format(B - A = 201));"
        ),
        "Yes"
    );
}

#[test]
fn the_clock_never_reads_earlier_than_the_last_stamp() {
    // ADR-045 item 4 and its 2026-10-27 amendment: a stamp written between two reads of the clock lies between them. Stamps are strictly increasing
    // (corpus:"Test Record SystemId"/Record_Rename_MovesSystemModifiedAtPastItsPreRenameValue, corpus:"Test xRec Stamp Fields"/XRecStamp_Modify_RecModifiedAtNotYetRestampedInOnModify), so many writes between two reads move the stamps past
    // the clock; the clock then answers the last stamp. SystemCreatedAt is the current time
    // (corpus:"Probe System Field Stamps"/Insert_StampsBothFieldsWithTheUtcClock_SystemIdIsSetBeforeOnInsert, within 5 seconds of a read before the insert).
    assert_eq!(
        text(
            "R: Record \"ALT T\"; I: Integer; Last: DateTime;",
            "for I := 1 to 50 do begin R.Init(); R.\"No.\" := I; R.Insert(); end; Last := R.SystemCreatedAt; \
             exit(Format(CurrentDateTime() >= Last) + Format(CurrentDateTime() > Last));"
        ),
        "YesYes"
    );
}

#[test]
fn a_stamp_is_a_value_the_datetime_column_holds() {
    // A DateTime field keeps 1/300 s (corpus:"LT P130 Date Filters"/BT_DateTimeAndTime_MillisecondsAfterWrite, corpus:"LT P130 Date Filters"/BT_DateTimeFilter_999Milliseconds). Whether a record's buffer holds
    // a stamp rounded is not pinned (sqltime.rs `store`), so a stamp is always a value the column holds as it is: copied into
    // a DateTime field and read back, it is still equal.
    assert_eq!(
        text(
            "R: Record \"ALT T\"; D: Record \"ALT Dt\"; I: Integer;",
            "for I := 1 to 20 do begin R.Init(); R.\"No.\" := I; R.Insert(); D.K := I; D.At := R.SystemCreatedAt; D.Insert(); \
             D.Get(I); if D.At <> R.SystemCreatedAt then exit('No ' + Format(I)); end; exit('Yes');"
        ),
        "Yes"
    );
}

#[test]
fn a_time_read_from_the_clock_right_after_a_write_is_not_always_a_value_the_column_holds() {
    // al-runner issue 6524: BC's clock is the wall clock, so a Time read right after a write comes back from the column
    // (1/300 s, corpus:"LT P130 Date Filters"/BT_DateTimeAndTime_MillisecondsAfterWrite, corpus:"LT P130 Date Filters"/BT_DateTimeFilter_999Milliseconds) changed in 11 and 16 of 20 samples. Here the clock catches up with the stamp
    // (ADR-045 amendment 2026-10-27) and lands 0 to 2 ms past it, two times in three off the column's grid (amendment
    // 2026-10-31).
    assert_eq!(
        text(
            "R: Record \"ALT Tm\"; I: Integer; KeptT: Time; KeptAt: DateTime; ChangedT: Integer; ChangedAt: Integer;",
            "for I := 1 to 20 do begin R.Init(); R.K := I; R.Insert(); R.T := Time(); R.Modify(); KeptT := R.T; R.Get(I); \
             if R.T <> KeptT then ChangedT += 1; \
             R.At := CurrentDateTime(); R.Modify(); KeptAt := R.At; R.Get(I); if R.At <> KeptAt then ChangedAt += 1; Sleep(20); end; \
             exit(Format(ChangedT > 0) + Format(ChangedAt > 0));"
        ),
        "YesYes"
    );
}

#[test]
fn every_read_of_the_clock_is_one_millisecond_later_than_the_last() {
    // ADR-045: a read moves the clock on by one step. corpus:"W5 Session Facts Tests"/Clock_ReadingsAgree and
    // corpus:"PA Misc Contracts"/Clock_TodayTimeNow_Consistency only rely on "later".
    assert_eq!(
        text(
            "A: DateTime; B: DateTime;",
            "A := CurrentDateTime(); B := CurrentDateTime(); exit(Format(B - A = 1));"
        ),
        "Yes"
    );
    // Time() and CurrentDateTime() read the same clock: the read in between counts.
    assert_eq!(
        text(
            "A: DateTime; T: Time; B: DateTime;",
            "A := CurrentDateTime(); T := Time(); B := CurrentDateTime(); exit(Format(B - A = 2));"
        ),
        "Yes"
    );
    // Sleep(0) moves nothing; the reads around it are one step apart.
    assert_eq!(
        text(
            "A: DateTime; B: DateTime;",
            "A := CurrentDateTime(); Sleep(0); B := CurrentDateTime(); exit(Format(B - A = 1));"
        ),
        "Yes"
    );
}

#[test]
fn work_date_defaults_to_today_and_can_be_set() {
    // corpus:"Test Session Functions"/Session_WorkDate_ReturnsDate (non-zero), corpus:"Test Session Functions"/Session_SetWorkDate_ChangesWorkDate (set and read back),
    // corpus:"Test TestPage Temporal Value"/TemporalSetValue_PageVariableDateControlTakesTheWorkingDateShorthand (WorkDate is the working date shorthand).
    assert!(truth("", "WorkDate() = Today()"));
    assert!(truth("", "WorkDate() <> 0D"));
    assert_eq!(
        text(
            "Old: Date;",
            "Old := WorkDate(); WorkDate(20240101D); exit(Format(WorkDate(), 0, 9));"
        ),
        "2024-01-01"
    );
}

#[test]
fn work_date_of_the_undefined_date_resets_to_today() {
    // corpus:"PA Misc Contracts"/WorkDate_SetUndefined (`after_set_0D_minus_today` is 0).
    assert_eq!(text("", "WorkDate(0D); exit(Format(WorkDate() - Today()));"), "0");
}

// ---------------------------------------------------------------- the identity

#[test]
fn user_id_is_the_fixed_test_user() {
    // corpus:"Test Session Functions"/Session_UserId_ReturnsNonEmpty, corpus:"Test Session Functions"/Session_UserIdConsistent_ReturnsSameValue: not empty and stable (ADR-013 decision 9).
    assert_eq!(text("", "exit(UserId());"), "TESTUSER");
}

#[test]
fn user_security_id_is_the_fixed_guid() {
    // corpus:"USI Tests"/UserSecurityId_IsNotTheEmptyGuid, corpus:"USI Tests"/UserSecurityId_IsStableAcrossCallsAndObjects: not empty and stable (ADR-013 decision 9).
    assert_eq!(
        text("", "exit(Format(UserSecurityId(), 0, 9));"),
        "{C0A1BDFA-0000-0000-0000-545553545553}"
    );
    assert!(truth("", "not IsNullGuid(Database.UserSecurityId())"));
    assert!(truth("", "UserSecurityId() = Database.UserSecurityId()"));
}

#[test]
fn session_and_service_instance_ids_are_positive() {
    // corpus:"Test Session Identity Values".
    assert!(truth("", "ServiceInstanceId() > 0"));
    assert!(truth("", "Database.ServiceInstanceId() = ServiceInstanceId()"));
    assert!(truth("", "SessionId() > 0"));
    assert!(truth("", "Database.SessionId() = SessionId()"));
}

#[test]
fn tenant_id_is_not_empty() {
    // corpus:"Test Database Extended"/Database_TenantId_NotThrow.
    assert!(truth("", "Database.TenantId() <> ''"));
}

#[test]
fn serial_number_is_stable_not_blank_and_at_most_250_long() {
    // corpus:"LT P95 Db SerialNumber"/DbSerialNumber (al-runner issue 6055).
    assert!(truth("S: Text;", "Database.SerialNumber() = Database.SerialNumber()"));
    assert!(truth("", "Database.SerialNumber() <> ''"));
    assert!(truth("", "StrLen(Database.SerialNumber()) <= 250"));
}

#[test]
fn platform_answers_of_a_test_session() {
    // corpus:"Test BC Platform Contracts"/GuiAllowed_InTestContext_ReturnsTrue, corpus:"Test BC Platform Contracts"/IsServiceTier_InTestContext_ReturnsTrue, corpus:"Test BC Platform Contracts"/WindowsLanguage_ReturnsPositiveId, corpus:"Test Final Coverage"/WindowsLanguage_WithSystemPrefix_ReturnsNonNegative, corpus:"Test Final Coverage"/WindowsLanguage_WithoutSystemPrefix_ReturnsNonNegative.
    assert!(truth("", "GuiAllowed()"));
    assert!(truth("", "IsServiceTier()"));
    assert!(truth("", "WindowsLanguage() > 0"));
    assert!(truth("", "GlobalLanguage() > 0"));
}

#[test]
fn global_language_can_be_set() {
    // corpus:"Test SessionSettings"/SessionSettings_RequestSessionUpdate_DoesNotChangeTheRunningSessionLanguage reads it; setting it is the other form of the builtin.
    assert_eq!(
        text("", "GlobalLanguage(1031); exit(Format(GlobalLanguage()));"),
        "1031"
    );
}

#[test]
fn global_language_can_be_assigned_like_a_property() {
    // `GlobalLanguage := Id` is the other spelling of `GlobalLanguage(Id)`; System Application's
    // "Reten. Pol. Telemetry Impl." sets and restores it that way. The setter itself is pinned by
    // corpus:"Test SessionSettings"/SessionSettings_RequestSessionUpdate_DoesNotChangeTheRunningSessionLanguage.
    assert_eq!(
        text(
            "Saved: Integer;",
            "Saved := GlobalLanguage(); GlobalLanguage := 1031; exit(Format(Saved) + '>' + Format(GlobalLanguage));"
        ),
        "1033>1031"
    );
}

#[test]
fn client_types_are_callable() {
    // The test session is a web client session whose default client type is Windows
    // (corpus:"W5 Session Facts Tests"/ClientType_CurrentAndDefault; callable: corpus:"Test Session Extended"/Session_CurrentClientType_ReturnsEnum, corpus:"Test Session Extended"/Session_DefaultClientType_ReturnsEnum).
    assert!(truth("C: ClientType;", "Session.CurrentClientType() = ClientType::Web"));
    assert!(truth(
        "C: ClientType;",
        "Session.DefaultClientType() = ClientType::Windows"
    ));
}

// ---------------------------------------------------------------- system field stamps

const STAMPS: &str = "
procedure Stamps(): Text
var R: Record \"ALT T\";
begin
    R.\"No.\" := 1;
    R.Insert();
    exit(Format(R.SystemCreatedAt, 0, 9) + '|' + Format(R.SystemModifiedAt, 0, 9) + '|' + Format(R.SystemCreatedBy, 0, 9) + '|' + Format(R.SystemModifiedBy, 0, 9));
end;
";

#[test]
fn insert_stamps_all_four_fields() {
    // corpus:"Test Transaction Contracts"/SystemModifiedAt_Set_On_Insert, corpus:"Test Transaction Contracts"/SystemModifiedAt_Changes_On_Modify, corpus:"Test Transaction Contracts"/SystemCreatedAt_Set_On_Insert, corpus:"Test BC System Field Contracts"/SystemCreatedBy_AfterInsert_IsUserSecurityId, corpus:"Test BC System Field Contracts"/SystemModifiedBy_AfterInsert_IsUserSecurityId:
    // the stamps are the clock and UserSecurityId().
    let (engine, oi) = compile(STAMPS);
    let v = call(&mut Session::new(engine), oi, "Stamps").unwrap();
    let Value::Text(t) = v else { panic!() };
    assert_eq!(
        t,
        "2024-01-15T12:00:00Z|2024-01-15T12:00:00Z|{C0A1BDFA-0000-0000-0000-545553545553}|{C0A1BDFA-0000-0000-0000-545553545553}"
    );
}

#[test]
fn a_changing_modify_moves_modified_and_keeps_created() {
    // corpus:"Test Record SystemId"/Record_Modify_WithAChangedField_MovesSystemModifiedAt, corpus:"Test Transaction Contracts"/SystemCreatedAt_Does_Not_Change_On_Modify.
    let t = text(
        "R: Record \"ALT T\"; C0: DateTime; M0: DateTime;",
        "R.\"No.\" := 1; R.Insert(); R.Get(1); C0 := R.SystemCreatedAt; M0 := R.SystemModifiedAt; \
         Sleep(200); R.Amount := 8; R.Modify(); R.Get(1); \
         exit(Format(R.SystemCreatedAt = C0) + Format(R.SystemModifiedAt > M0));",
    );
    assert_eq!(t, "YesYes");
}

#[test]
fn a_modify_that_changes_nothing_does_not_stamp() {
    // corpus:"Test Record SystemId"/Record_Modify_WithNoFieldChanged_LeavesSystemModifiedAt, corpus:"Test Record SystemId"/Record_Modify_FieldAssignedItsCurrentValue_LeavesSystemModifiedAt.
    let t = text(
        "R: Record \"ALT T\"; M0: DateTime;",
        "R.\"No.\" := 1; R.Amount := 7; R.Insert(); R.Get(1); M0 := R.SystemModifiedAt; \
         Sleep(200); R.Modify(); R.Get(1); exit(Format(R.SystemModifiedAt = M0));",
    );
    assert_eq!(t, "Yes");
    let t = text(
        "R: Record \"ALT T\"; M0: DateTime;",
        "R.\"No.\" := 1; R.Amount := 7; R.Insert(); R.Get(1); M0 := R.SystemModifiedAt; \
         Sleep(200); R.Amount := 7; R.Modify(); R.Get(1); exit(Format(R.SystemModifiedAt = M0));",
    );
    assert_eq!(t, "Yes");
}

#[test]
fn rename_stamps_modified_even_to_the_same_key_and_keeps_created() {
    // corpus:"Test Record SystemId"/Record_Rename_MovesSystemModifiedAtPastItsPreRenameValue, corpus:"Test Record SystemId"/Record_Rename_StampsSystemModifiedByWithUserSecurityId, corpus:"Test Record SystemId"/Record_Rename_KeepsSystemCreatedAtAndSystemId, corpus:"Test Record SystemId"/Record_Rename_ToTheSameKey_MovesSystemModifiedAt, corpus:"Test Record SystemId"/Initialize.
    let t = text(
        "R: Record \"ALT T\"; C0: DateTime; M0: DateTime; B0: Guid;",
        "R.\"No.\" := 504; R.Insert(); R.Get(504); C0 := R.SystemCreatedAt; M0 := R.SystemModifiedAt; B0 := R.SystemCreatedBy; \
         Sleep(200); R.Rename(504); Clear(R); R.Get(504); \
         exit(Format(R.SystemModifiedAt > M0) + Format(R.SystemCreatedAt = C0) + Format(R.SystemCreatedBy = B0) + Format(R.SystemModifiedBy = UserSecurityId()));",
    );
    assert_eq!(t, "YesYesYesYes");
}

#[test]
fn two_writes_in_one_millisecond_still_get_distinct_increasing_stamps() {
    // corpus:"Test Record SystemId"/Record_Modify_AfterKeySetToAnotherRow_TargetKeepsItsOwnSystemCreatedAt and corpus:"Test xRec Stamp Fields"/XRecStamp_Modify_RecModifiedAtNotYetRestampedInOnModify need strictly later stamps.
    // With a frozen clock the second write is within the same instant.
    let t = text(
        "R: Record \"ALT T\"; A: DateTime; B: DateTime;",
        "R.\"No.\" := 1; R.Insert(); A := R.SystemModifiedAt; R.Amount := 1; R.Modify(); B := R.SystemModifiedAt; exit(Format(B > A));",
    );
    assert_eq!(t, "Yes");
}

#[test]
fn the_insert_trigger_and_before_event_see_default_stamps_the_buffer_has_them_after() {
    // corpus:"Test xRec Stamp Fields"/XRecStamp_Insert_XRecAutoIncrementKeyIsZeroInOnInsert, corpus:"Test xRec Stamp Fields"/XRecStamp_Insert_RecSystemStampsNotYetWrittenInOnInsert: Rec carries no stamp inside OnInsert; the stamps are
    // written below the trigger and the buffer has them when Insert returns.
    let t = text(
        "R: Record \"ALT T\";",
        "R.\"No.\" := 1; Clear(R.SystemCreatedAt); R.Insert(); exit(Format(R.SystemCreatedAt <> 0DT));",
    );
    assert_eq!(t, "Yes");
}

#[test]
fn temporary_records_are_not_stamped() {
    // Assumption (docs/probes-needed.md): the SQL layer writes the stamps, a temporary record
    // never reaches it. Source: AL Runner RowVersionPatches.cs (NCL decompilation).
    let t = text(
        "R: Record \"ALT Temp\" temporary;",
        "R.K := 1; R.Insert(); exit(Format(R.SystemCreatedAt = 0DT) + Format(IsNullGuid(R.SystemCreatedBy)));",
    );
    assert_eq!(t, "YesYes");
}

// ---------------------------------------------------------------- SessionSettings.Init

#[test]
fn session_settings_init_reads_language_locale_and_time_zone_from_the_host() {
    // corpus:"Test SessionSettings"/SessionSettings_Init_ChangesAPristineInstance, corpus:"Test SessionSettings"/SessionSettings_Init_IsRepeatableWithinOneSession, corpus:"Test SessionSettings"/SessionSettings_Init_PopulatesAPositiveLanguageId, corpus:"Test SessionSettings"/SessionSettings_Init_PopulatesANonEmptyTimeZone, corpus:"Test SessionSettings"/SessionSettings_Init_OverwritesValuesAssignedBeforehand: Init populates a positive language id and a
    // non-empty time zone, overwrites what was set before, and is repeatable. The values are the
    // host's (en-US, UTC), the zone the runtime models (docs/probes-needed.md "Dates").
    assert_eq!(
        text(
            "S: SessionSettings;",
            "S.TimeZone('Sentinel'); S.LanguageId(1030); S.Init(); \
             exit(Format(S.LanguageId()) + '|' + Format(S.LocaleId()) + '|' + S.TimeZone() + '|' + S.Company());"
        ),
        "1033|1033|UTC|"
    );
    assert_eq!(
        text(
            "A: SessionSettings; B: SessionSettings;",
            "A.Init(); B.TimeZone('x'); B.Init(); exit(Format(Format(A) = Format(B)));"
        ),
        "Yes"
    );
}

#[test]
fn company_name_is_the_hosts_company() {
    // corpus:"Test Session Functions"/Session_CompanyName_ReturnsNonEmpty (not empty), corpus:"Test Database"/Database_CurrentCompany_MatchesCompanyName (equals
    // CurrentCompany); the name is the oracle's (corpus:"Probe Environment Contracts"/UserPermissions_And_AzureAdUserManagement_Answers).
    assert_eq!(text("", "exit(CompanyName());"), "CRONUS International Ltd.");
    assert!(truth("R: Record \"ALT T\";", "R.CurrentCompany() = CompanyName()"));
}

// ---------------------------------------------------------------- mutation-testing additions

#[test]
fn time_is_the_time_of_day_of_the_frozen_clock() {
    // The default instant is 12:00:00.000 UTC; Time() is the offset into the day, one-based
    // because 0T is the undefined time (Value::Time(0)).
    assert!(truth("", "Time() = 120000T"));
    assert!(truth("", "Time() > 115959.999T"));
    assert!(truth("", "Time() < 120000.001T"));
}

#[test]
fn sleep_of_zero_is_allowed_and_a_negative_wait_is_refused() {
    // Only a non-negative wait is pinned (hostvalues.rs); zero changes nothing.
    assert_eq!(
        text(
            "A: DateTime;",
            "A := CurrentDateTime(); Sleep(0); exit(Format(CurrentDateTime() - A = 1));"
        ),
        "Yes"
    );
    match run("procedure F() begin Sleep(-1); end;") {
        Err(Signal::Unsupported(m)) => assert!(m.contains("non-negative"), "{m}"),
        other => panic!("{other:?}"),
    }
}

// corpus:"LT PlT Session"/GlobalLanguage_InvalidIds (GlobalLanguage_InvalidIds): 0, -1 and 99999 raise NotSupportedLanguage and
// leave the language unchanged, and so do 1000, 4096, 8192, 9999, 32767 and 65535 (corpus:"LT PlT Session"/GlobalLanguage_PositiveIds, GlobalLanguage_PositiveIds); other ids
// that are not positive are not pinned.
#[test]
fn global_language_raises_for_the_pinned_invalid_ids() {
    for bad in ["0", "-1", "99999", "1000", "4096", "8192", "9999", "32767", "65535"] {
        match run(&format!("procedure F() begin GlobalLanguage({bad}); end;")) {
            Err(Signal::Error(e)) => {
                assert_eq!(
                    e.message,
                    format!(
                        "'{bad}' is not a valid language code. You must specify a locale identifier (LCID) or code in the format of language-country/region, such as en-US, de-DE, or da-DK."
                    )
                );
                assert_eq!(e.code, "NotSupportedLanguage");
            }
            other => panic!("{bad}: {other:?}"),
        }
    }
    let r = run("[TryFunction] local procedure TrySet() begin GlobalLanguage(0); end; \
         procedure F(): Text var Old: Integer; begin Old := GlobalLanguage(); \
         exit(Format(TrySet()) + Format(GlobalLanguage() = Old)); end;");
    assert!(matches!(&r, Ok(Value::Text(t)) if t.as_str() == "NoYes"), "{r:?}");
    match run("procedure F() begin GlobalLanguage(-2); end;") {
        Err(Signal::Unsupported(m)) => assert!(m.contains("are pinned"), "{m}"),
        other => panic!("{other:?}"),
    }
}

// corpus:"Test Session Complete"/Session_IsSessionActive_InvalidSession_ReturnsFalse: an id no session has is not active; corpus:"LT PlT Session"/SessionId_Relations
// (SessionId_Relations): the running session is.
#[test]
fn is_session_active_is_false_for_an_unknown_id_and_true_for_the_running_session() {
    let r = run("procedure F(): Boolean begin exit(Session.IsSessionActive(99999)); end;");
    assert!(matches!(r, Ok(Value::Boolean(false))), "{r:?}");
    let r = run("procedure F(): Boolean begin exit(Session.IsSessionActive(Database.SessionId())); end;");
    assert!(matches!(r, Ok(Value::Boolean(true))), "{r:?}");
}

// ------------------------------------------------------------------ the transaction type

// corpus:"Probe ClearAll TxType"/ClearAll_InASingleInstanceCodeunit_ResetsItsGlobals, corpus:"Probe ClearAll TxType"/ClearAll_InATable_ResetsGlobalsAndKeepsTheFields, corpus:"Probe ClearAll TxType"/ClearAll_InAPage_ResetsGlobalsAndKeepsRec and corpus:"Probe System Enum Members"/CurrentTransactionType_DefaultSetBeforeAnyCall (BC 27.5): a
// test starts as UpdateNoLocks (not Update), and a set before any database call takes effect.
#[test]
fn the_transaction_type_starts_as_update_no_locks_and_a_set_before_any_call_takes_effect() {
    assert_eq!(
        text(
            "",
            "exit(Format(Database.CurrentTransactionType()) + Format(Database.CurrentTransactionType(), 0, 2));"
        ),
        "UpdateNoLocks0"
    );
    assert_eq!(
        text(
            "",
            "Database.CurrentTransactionType(TransactionType::Report); \
             exit(Format(Database.CurrentTransactionType()) + '|' + Format(Database.CurrentTransactionType(), 0, 2));"
        ),
        "Report|4"
    );
}

// The ordinals: UpdateNoLocks 0, Update 1, Snapshot 2, Browse 3, Report 4 (corpus:"Probe System Enum Members"/TransactionType_MembersAndOrdinals).
#[test]
fn the_transaction_type_members_have_the_platforms_ordinals() {
    assert_eq!(
        text(
            "",
            "exit(Format(TransactionType::Update, 0, 2) + Format(TransactionType::Snapshot, 0, 2) + Format(TransactionType::Report, 0, 2) + Format(TransactionType::UpdateNoLocks, 0, 2) + Format(TransactionType::Browse, 0, 2));"
        ),
        "12403"
    );
}

// corpus:"Probe System Enum Members"/ClientType_MembersAndOrdinals: ClientType ordinals, with gaps.
#[test]
fn the_client_type_members_have_the_platforms_ordinals() {
    let body = [
        "Default",
        "Windows",
        "SOAP",
        "OData",
        "Api",
        "Background",
        "Management",
        "Web",
        "Tablet",
        "Phone",
        "Desktop",
        "ChildSession",
        "ODataV4",
    ]
    .iter()
    .map(|m| format!("Format(ClientType::{m}, 0, 2) + ','"))
    .collect::<Vec<_>>()
    .join(" + ");
    assert_eq!(text("", &format!("exit({body});")), "1,2,4,5,14,7,8,3,9,10,11,15,13,");
}

// corpus:"Probe System Enum Members"/CurrentTransactionType_SetAfterReadOnlyAndAfterCommit, which runs at the Update the test before it left: after a read at Update a set of
// Report reads as Update, and the Commit leaves Update as the type of the next transaction, which a set changes again. A
// Report set before the read is kept by the Commit as well (corpus pull request 1488, record/TxTypeUpdateReport.al:610-620
// TxU25).
#[test]
fn a_set_after_a_read_and_after_a_commit() {
    assert_eq!(
        text(
            "R: Record \"ALT T\";",
            "Database.CurrentTransactionType(TransactionType::Update); if R.FindFirst() then; \
             Database.CurrentTransactionType(TransactionType::Report); exit(Format(Database.CurrentTransactionType()));"
        ),
        "Update"
    );
    assert_eq!(
        text(
            "R: Record \"ALT T\";",
            "Database.CurrentTransactionType(TransactionType::Report); if R.FindFirst() then; Commit(); \
             exit(Format(Database.CurrentTransactionType()));"
        ),
        "Report"
    );
    assert_eq!(
        text(
            "R: Record \"ALT T\";",
            "Commit(); Database.CurrentTransactionType(TransactionType::Browse); \
             exit(Format(Database.CurrentTransactionType()));"
        ),
        "Browse"
    );
}

// :114-141 and :143-161: after a write call (also a DeleteAll that finds no row) the type stays as it was, a set to
// Report or to the same type goes through without effect, and a set to Update raises
// DB:CannotChangeTransactionType.
#[test]
fn after_a_write_a_set_is_ignored_or_refused() {
    let out = text(
        "R: Record \"ALT T\"; S: Text;",
        "R.\"No.\" := 1; R.Insert(); S := Format(Database.CurrentTransactionType()); \
         Database.CurrentTransactionType(TransactionType::Report); S += '|' + Format(Database.CurrentTransactionType()); \
         Database.CurrentTransactionType(TransactionType::UpdateNoLocks); \
         asserterror Database.CurrentTransactionType(TransactionType::Update); \
         exit(S + '|' + GetLastErrorCode() + '|' + GetLastErrorText() + '|' + Format(Database.CurrentTransactionType()));",
    );
    assert_eq!(
        out,
        "UpdateNoLocks|UpdateNoLocks|DB:CannotChangeTransactionType|The transaction type cannot be changed after a transaction has started.\\\\A transaction starts when the first database operation, such as FIND, NEXT, INSERT, DELETE, MODIFY, SUM, or COUNT, is run.\\\\The error occurred because the transaction type was changed from UpdateNoLocks to Update.|UpdateNoLocks"
    );
    // A DeleteAll of no row starts it as well; a Commit keeps Update (the test before that test left it), and a set to
    // Snapshot after the write is ignored (corpus:"Probe ClearAll TxType"/CurrentTransactionType_StartsAsUpdateNoLocks_WithTheDocumentedMembers, corpus:"Probe ClearAll TxType"/CurrentTransactionType_AfterAWrite_IsUpdate_AndASetIsIgnored).
    let out = text(
        "R: Record \"ALT T\";",
        "R.SetRange(\"No.\", -77); R.DeleteAll(); Database.CurrentTransactionType(TransactionType::Report); \
         exit(Format(Database.CurrentTransactionType()));",
    );
    assert_eq!(out, "UpdateNoLocks");
    let out = text(
        "R: Record \"ALT T\";",
        "Database.CurrentTransactionType(TransactionType::Update); Commit(); R.DeleteAll(); \
         Database.CurrentTransactionType(TransactionType::Snapshot); exit(Format(Database.CurrentTransactionType()));",
    );
    assert_eq!(out, "Update");
}

#[test]
fn hyperlink_raises_unhandled_ui_when_it_runs() {
    // corpus:"Probe ClearAll Key Hyperlink"/Hyperlink_InTestRun_Outcome, corpus:"Probe ClearAll Key Hyperlink"/TryHyperlink (BC 27.5): there is no handler for a Hyperlink, so a
    // call raises `Unhandled UI: Hyperlink <url>` with the code MissingUIHandler; a routine that only
    // mentions it runs.
    assert_eq!(
        text("", "if false then Hyperlink('https://example.com'); exit('ran');"),
        "ran"
    );
    assert_eq!(
        text(
            "",
            "asserterror Hyperlink('https://example.com/probe'); exit(GetLastErrorText() + '|' + GetLastErrorCode());"
        ),
        "Unhandled UI: Hyperlink https://example.com/probe|MissingUIHandler"
    );
}

// ---------------------------------------------------------------- randomness
// No corpus test pins `Random` or `Randomize`; the range 1..MaxNumber is the documented one
// (corpus/scripts/al-surface.json, system-random-method) and the rest is recorded in
// docs/probes-needed.md ("Probe batch 4"). The reference sequences are .NET's `new Random(seed)`.

#[test]
fn random_stays_in_the_documented_range() {
    assert_eq!(
        text(
            "I: Integer; N: Integer; Bad: Integer;",
            "for I := 1 to 500 do begin N := Random(10); if (N < 1) or (N > 10) then Bad += 1; end; exit(Format(Bad));"
        ),
        "0"
    );
    assert_eq!(text("", "exit(Format(Random(1)));"), "1");
}

#[test]
fn a_seeded_sequence_repeats_and_follows_dotnets_random() {
    // `new Random(42)`: Next(100)+1, Next(1000)+1, Next(7)+1 = 67, 141, 1.
    assert_eq!(
        text(
            "",
            "Randomize(42); exit(Format(Random(100)) + ',' + Format(Random(1000)) + ',' + Format(Random(7)));"
        ),
        "67,141,1"
    );
    assert_eq!(
        text(
            "",
            "Randomize(1); exit(Format(Random(100)) + ',' + Format(Random(1000)) + ',' + Format(Random(7)));"
        ),
        "25,111,4"
    );
    assert_eq!(
        text(
            "A: Integer; B: Integer;",
            "Randomize(7); A := Random(1000000); Randomize(7); B := Random(1000000); exit(Format(A = B));"
        ),
        "Yes"
    );
}

#[test]
fn the_sequence_without_a_seed_is_the_same_in_every_session() {
    // ADR-009: determinism where BC's unseeded sequence is not observable.
    let first = text("", "exit(Format(Random(1000000)) + ',' + Format(Random(1000000)));");
    let second = text("", "exit(Format(Random(1000000)) + ',' + Format(Random(1000000)));");
    assert_eq!(first, second);
}

#[test]
fn randomize_without_a_seed_moves_to_a_new_sequence() {
    // BC draws a fresh seed from the clock, so two calls differ; here the seed is a counter.
    assert_eq!(
        text(
            "A: Integer; B: Integer;",
            "Randomize(); A := Random(1000000); Randomize(); B := Random(1000000); exit(Format(A <> B));"
        ),
        "Yes"
    );
}

#[test]
fn zero_and_negative_bounds_follow_the_service_tier() {
    // Not pinned by the corpus (docs/probes-needed.md): 0 acts as 1, a negative bound as its
    // absolute value, as in ALSystemNumeric.ALRandom.
    assert_eq!(text("", "exit(Format(Random(0)));"), "1");
    assert_eq!(
        text(
            "I: Integer; N: Integer; Bad: Integer;",
            "for I := 1 to 300 do begin N := Random(-5); if (N < 1) or (N > 5) then Bad += 1; end; exit(Format(Bad));"
        ),
        "0"
    );
}

// corpus:"Probe Random Seeded"/Random_SmallestInteger_Overflows (BC 27.5): the bound -2147483648 has no absolute value.
#[test]
fn random_of_the_smallest_integer_overflows() {
    let r = run("procedure F() var N: Integer; begin N := Random(-2147483647 - 1); end;");
    let Err(Signal::Error(e)) = r else {
        panic!("expected an AL error, got {r:?}")
    };
    assert_eq!(e.message, "Arithmetic operation resulted in an overflow.");
    assert_eq!(e.code, "AL:Overflow");
}

// ---------------------------------------------------------------- Guids
// The corpus pins that CreateGuid is not null and differs on each call (corpus:"Test Guid"/Guid_CreateGuid_ReturnsNonEmpty, corpus:"Test Guid"/Guid_CreateGuid_UniqueEachCall, corpus:"Test Guid"/Guid_EmptyGuid_IsEmpty).
// Microsoft's Tests-ERM take the first 20 characters of `Format(CreateGuid())` as a key
// (Pos. Pay Test Unit, ERM Delete Documents), so the first bytes must differ too. The version and
// variant bits are an assumption (docs/probes-needed.md, "Probe batch 6"): BC's CreateGuid is
// the platform's random (version 4, RFC 4122) Guid.

const GUID_SCAN: &str = "I: Integer; G: Text; Seen: List of [Text]; Bad: Integer; Dup: Integer;";

/// 300 Guids: how many break the `{xxxxxxxx-xxxx-4xxx-[89AB]xxx-...}` form, how many repeat the
/// first 20 characters of an earlier one.
fn guid_scan(body_after: &str) -> String {
    text(
        GUID_SCAN,
        &format!(
            "for I := 1 to 300 do begin G := Format({body_after}); \
             if (StrLen(G) <> 38) or (CopyStr(G, 16, 1) <> '4') or (StrPos('89AB', CopyStr(G, 21, 1)) = 0) then Bad += 1; \
             if Seen.Contains(CopyStr(G, 1, 20)) then Dup += 1 else Seen.Add(CopyStr(G, 1, 20)); end; \
             exit(Format(Bad) + '/' + Format(Dup));"
        ),
    )
}

#[test]
fn create_guid_is_random_looking_in_every_byte_with_version_4_bits() {
    assert_eq!(guid_scan("CreateGuid()"), "0/0");
}

#[test]
fn create_sequential_guid_has_the_same_form() {
    assert_eq!(guid_scan("Guid.CreateSequentialGuid()"), "0/0");
}

#[test]
fn the_system_id_of_an_inserted_row_is_random_looking_but_not_version_4() {
    // corpus:"Probe Guid Form"/SystemId_OfNewRows_IsNotVersion4:
    // the version and variant positions vary, and the first 20 characters never repeat.
    let r = text(
        "I: Integer; T: Record \"ALT T\"; Seen: List of [Text]; Bad: Integer; Dup: Integer; G: Text;",
        "for I := 1 to 300 do begin T.Init(); T.\"No.\" := I; T.Insert(); G := Format(T.SystemId); \
         if (CopyStr(G, 16, 1) <> '4') or (StrPos('89AB', CopyStr(G, 21, 1)) = 0) then Bad += 1; \
         if Seen.Contains(CopyStr(G, 1, 20)) then Dup += 1 else Seen.Add(CopyStr(G, 1, 20)); end; \
         exit(Format(Bad) + '/' + Format(Dup));",
    );
    let (bad, dup) = r.split_once('/').expect("bad/dup");
    assert!(bad.parse::<u32>().unwrap() > 200, "{r}");
    assert_eq!(dup, "0", "{r}");
}

fn first_guids(seed: Option<i32>) -> String {
    let (engine, oi) = compile("procedure F(): Text begin exit(Format(CreateGuid()) + Format(CreateGuid())); end;");
    let mut host = al_host::Host::deterministic();
    if let Some(s) = seed {
        host.random_seed = s;
    }
    match call(&mut Session::with_host(engine, host), oi, "F") {
        Ok(Value::Text(t)) => t.to_string(),
        other => panic!("{other:?}"),
    }
}

#[test]
fn the_guid_sequence_is_the_same_in_every_session_and_follows_the_host_seed() {
    // ADR-009: BC's Guids are random, which AL cannot tell from a seeded sequence.
    assert_eq!(first_guids(None), first_guids(None));
    assert_eq!(first_guids(Some(5)), first_guids(Some(5)));
    assert_ne!(first_guids(Some(5)), first_guids(Some(6)));
}

// ---------------------------------------------------------------- refusal texts

#[test]
fn format_of_a_value_without_a_text_form_names_its_type_not_its_contents() {
    // Tests-ERM refused 198 tests with a message that dumped the whole record (`Format of
    // Record(RefCell { value: RecordState { ... } })`). The reason is a type name: it groups, and
    // it fits on a line.
    for (vars, body, kind) in [
        ("L: List of [Integer];", "exit(Format(L));", "a List"),
        (
            "D: Dictionary of [Integer, Integer];",
            "exit(Format(D));",
            "a Dictionary",
        ),
    ] {
        let r = run(&format!("procedure F(): Text var {vars} begin {body} end;"));
        let Err(Signal::Unsupported(m)) = r else {
            panic!("{kind}: {r:?}");
        };
        assert!(
            m.contains(kind) && !m.contains("RefCell") && !m.contains('{'),
            "{kind}: {m}"
        );
    }
}

#[test]
fn format_of_a_record_joins_the_formats_of_its_fields_by_tab() {
    // corpus:"Probe Format Record"/FormatRecord_IsTheFieldsJoinedByTab_FlowFieldsLast, corpus:"Probe Format Record"/TabText, corpus:"Probe Format Record"/FormatRecord_ClearedRecord_ShowsInitialValues, corpus:"Probe Format Record"/FormatRecord_DiffersWithAnyOneField_AndNotForCopies.
    let t = text(
        "R: Record \"ALT T\"; Ref: RecordRef;",
        "R.\"No.\" := 5; R.Amount := 2; R.Note := 'x'; Ref.GetTable(R); \
         if Format(R) <> Format(Ref) then exit('ref differs'); exit(Format(R));",
    );
    assert_eq!(t, "5\t2\tx");
}

// corpus:"Probe Type Forms"/FormatRecord_WithFlowFilter_BeforeAndAfterSetRange (BC 27.5): a FlowFilter field is
// the last of the text, with the value it holds (0), whatever filter was set on it.
#[test]
fn format_of_a_record_ends_with_its_flow_filter_fields_at_their_value() {
    assert_eq!(
        text(
            "R: Record \"ALT FF\"; S: Text;",
            "R.K := 1; R.Txt := 'x'; R.Insert(); R.Get(1); S := Format(R); R.SetRange(Flt, 3); S += '|' + Format(R); \
             R.SetRange(Flt, 3, 8); S += '|' + Format(R); exit(S);"
        ),
        "1\tx\t0|1\tx\t0|1\tx\t0"
    );
}

// corpus:"LT PnE Record Misc"/FormatRecord_FlowFilterPlacement `afterCalc`: after the stored fields come all
// FlowFilter fields, then the FlowFields, whatever their field numbers.
#[test]
fn format_of_a_record_puts_flow_filter_fields_before_flow_fields() {
    assert_eq!(
        text(
            "R: Record \"ALT FF2\"; T: Record \"ALT T\";",
            "T.\"No.\" := 1; T.Insert(); R.K := 1; R.Txt := 'n'; R.Insert(); R.Get(1); R.CalcFields(Cnt); exit(Format(R));"
        ),
        "1\tn\t0\t0\t1"
    );
}

// corpus:"LT P94 Session Start": StopSession of an id no session has answers false; the running
// session's own id is refused.
#[test]
fn stop_session_is_false_for_an_unknown_id_and_refused_for_the_running_session() {
    let r = run("procedure F(): Boolean begin exit(Session.StopSession(99999)); end;");
    assert!(matches!(r, Ok(Value::Boolean(false))), "{r:?}");
    let r = run("procedure F(): Boolean begin exit(Session.StopSession(0, 'why')); end;");
    assert!(matches!(r, Ok(Value::Boolean(false))), "{r:?}");
    let r = run("procedure F(): Boolean begin exit(Session.StopSession(Database.SessionId())); end;");
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
}

// ADR-042: GetUrl(ClientType::Web) is the host's server base address as set. It is the user's own input, so it carries no
// assumption mark (owner, 2026-11-04, al-runner issue 6924).
fn get_url(body: &str, url: Option<&str>) -> Result<Value, Signal> {
    let (engine, oi) = compile(&format!("procedure F(): Text begin {body} end;"));
    let mut host = al_host::Host::deterministic();
    if let Some(u) = url {
        host = host.with_server_url(u);
    }
    al_builtins::assumptions::clear_hits();
    call(&mut Session::with_host(engine, host), oi, "F")
}

#[test]
fn geturl_web_is_the_host_server_address_without_an_assumption_mark() {
    let r = get_url("exit(GetUrl(ClientType::Web));", None);
    assert!(
        matches!(&r, Ok(Value::Text(t)) if &**t == "http://localhost:8080/BC"),
        "{r:?}"
    );
    assert_eq!(al_builtins::assumptions::take_hits(), vec![]);
    let r = get_url("exit(GetUrl(ClientType::Web));", Some("https://bc.example:7048/BC1/"));
    assert!(
        matches!(&r, Ok(Value::Text(t)) if &**t == "https://bc.example:7048/BC1/"),
        "{r:?}"
    );
}

// corpus:"LT P95 GetUrl Company"/GetUrl_Company_Variants, corpus:"LT GetUrl Shape"/GetUrl_Web_CurrentCompanyShape: the query after
// the host's address, with the company encoded.
#[test]
fn geturl_with_a_company_or_an_object_builds_the_pinned_query() {
    for (body, want) in [
        (
            "exit(GetUrl(ClientType::Web, 'My Company'));",
            "http://localhost:8080/BC/?company=My%20Company",
        ),
        (
            "exit(GetUrl(ClientType::Web, 'A&B'));",
            "http://localhost:8080/BC/?company=A%26B",
        ),
        ("exit(GetUrl(ClientType::Web, ''));", "http://localhost:8080/BC"),
        (
            "exit(GetUrl(ClientType::Web, 'C', ObjectType::Page, 21));",
            "http://localhost:8080/BC/?company=C&page=21",
        ),
        (
            "exit(GetUrl(ClientType::Web, '', ObjectType::Report, 6));",
            "http://localhost:8080/BC/?report=6",
        ),
        ("exit(GetUrl(ClientType::Web, 'C', ObjectType::Codeunit, 80));", ""),
        ("exit(GetUrl(ClientType::Web, 'C', ObjectType::Page, 0));", ""),
    ] {
        let r = get_url(body, None);
        assert!(matches!(&r, Ok(Value::Text(t)) if &**t == want), "{body}: {r:?}");
    }
}

// corpus:"LT GetUrl Shape"/QA_GetUrl_Web_NoArgument_Whole (QA_GetUrl_Web_NoArgument_Whole `default alone`): GetUrl(ClientType::Default)
// alone is the web address with the scheme dynamicsnav and the path followed by `//`. Only an http address and only the
// form without arguments are pinned; the rest is refused.
#[test]
fn geturl_default_alone_is_the_dynamicsnav_form_of_the_address() {
    // The Web host name with port 7085 (session-system/session/GetUrlShape.al:465, 467 `default`, `windows`); no assumption
    // marks it.
    for body in [
        "exit(GetUrl(ClientType::Default));",
        "exit(GetUrl(ClientType::Windows));",
    ] {
        let r = get_url(body, None);
        assert!(
            matches!(&r, Ok(Value::Text(t)) if &**t == "dynamicsnav://localhost:7085/BC//"),
            "{body}: {r:?}"
        );
        assert_eq!(al_builtins::assumptions::take_hits(), vec![], "{body}");
    }
    for (body, url) in [
        (
            "exit(GetUrl(ClientType::Default));",
            Some("https://bc.example:7048/BC1"),
        ),
        ("exit(GetUrl(ClientType::Windows, 'A&B'));", None),
        ("exit(GetUrl(ClientType::Default, 'C', ObjectType::Table, 18));", None),
        ("exit(GetUrl(ClientType::Default, 'C', ObjectType::Page, 0));", None),
        (
            "exit(GetUrl(ClientType::Default, 'C', ObjectType::Codeunit, 80));",
            None,
        ),
    ] {
        let r = get_url(body, url);
        assert!(
            matches!(&r, Err(Signal::Unsupported(w)) if w.contains("GetUrl")),
            "{body}: {r:?}"
        );
    }
}

// corpus:"LT T GetUrl Tests"/GetUrl_ClientDefault (GetUrl_ClientDefault): the Default forms with a company and a page or report are
// `dynamicsnav://<address>/<company>/` followed by `runpage?page=N` or `runreport?report=N`; the company is percent-encoded
// (only the space is pinned).
#[test]
fn geturl_default_with_a_company_or_an_object_builds_the_pinned_path() {
    for (body, want) in [
        (
            "exit(GetUrl(ClientType::Default, 'My Company'));",
            "dynamicsnav://localhost:7085/BC/My%20Company/",
        ),
        (
            "exit(GetUrl(ClientType::Default, ''));",
            "dynamicsnav://localhost:7085/BC//",
        ),
        (
            "exit(GetUrl(ClientType::Default, '', ObjectType::Page, 21));",
            "dynamicsnav://localhost:7085/BC//runpage?page=21",
        ),
        (
            "exit(GetUrl(ClientType::Default, 'My Company', ObjectType::Report, 69367));",
            "dynamicsnav://localhost:7085/BC/My%20Company/runreport?report=69367",
        ),
    ] {
        let r = get_url(body, None);
        assert!(matches!(&r, Ok(Value::Text(t)) if &**t == want), "{body}: {r:?}");
    }
}

// session-system/session/GetUrlShape.al:374-379 (GU6924_ServiceForms_ShareWebHost) and :397-405 (_WithObject_ShareWebHost):
// the service forms share the Web scheme, host and instance; SOAP has port 7047, OData, ODataV4 and Api 7048; with an object
// the empty text. No assumption marks them.
#[test]
fn geturl_service_forms_share_the_web_host_with_their_own_port() {
    for (body, want) in [
        ("exit(GetUrl(ClientType::SOAP));", "http://bcserver:7047/BC/WS/Services"),
        ("exit(GetUrl(ClientType::OData));", "http://bcserver:7048/BC/ODataV4"),
        ("exit(GetUrl(ClientType::ODataV4));", "http://bcserver:7048/BC/ODataV4"),
        ("exit(GetUrl(ClientType::Api));", "http://bcserver:7048/BC/api/"),
        (
            "exit(GetUrl(ClientType::SOAP, 'My Company'));",
            "http://bcserver:7047/BC/WS/My%20Company/Services",
        ),
        (
            "exit(GetUrl(ClientType::ODataV4, 'My Company'));",
            "http://bcserver:7048/BC/ODataV4/Company('My%20Company')",
        ),
        ("exit(GetUrl(ClientType::SOAP, '', ObjectType::Page, 21));", ""),
        ("exit(GetUrl(ClientType::Api, '', ObjectType::Page, 21));", ""),
    ] {
        let r = get_url(body, Some("http://bcserver:8080/BC"));
        assert!(matches!(&r, Ok(Value::Text(t)) if &**t == want), "{body}: {r:?}");
        assert_eq!(al_builtins::assumptions::take_hits(), vec![], "{body}");
    }
}

// session-system/session/GetUrlShape.al:424, 429 (GU6924_Current_EqualsWhichForm): in a test session GetUrl(ClientType::Current)
// is the Web answer, alone and with a page; no assumption marks these two forms. With a company the answer is still marked
// with the assumption geturl-current-is-web.
#[test]
fn geturl_current_answers_as_web() {
    for (body, want) in [
        ("exit(GetUrl(ClientType::Current));", "http://localhost:8080/BC"),
        (
            "exit(GetUrl(ClientType::Current, '', ObjectType::Page, 21));",
            "http://localhost:8080/BC/?page=21",
        ),
    ] {
        let r = get_url(body, None);
        assert!(matches!(&r, Ok(Value::Text(t)) if &**t == want), "{body}: {r:?}");
        assert_eq!(al_builtins::assumptions::take_hits(), vec![], "{body}");
    }
    let r = get_url("exit(GetUrl(ClientType::Current, 'My Company'));", None);
    assert!(
        matches!(&r, Ok(Value::Text(t)) if &**t == "http://localhost:8080/BC/?company=My%20Company"),
        "{r:?}"
    );
    assert_eq!(
        al_builtins::assumptions::take_hits(),
        vec![al_builtins::assumptions::Assumption::GetUrlCurrentIsWeb]
    );
}

// The host part of the other client types, and a character the corpus does not pin in a company, are refused.
#[test]
fn geturl_of_another_client_type_or_an_unpinned_character_is_refused() {
    for body in [
        "exit(GetUrl(ClientType::Phone, 'C', ObjectType::Table, 18));",
        "exit(GetUrl(ClientType::Tablet, 'C', ObjectType::Page, 0));",
        "exit(GetUrl(ClientType::Desktop, 'A&B'));",
        "exit(GetUrl(ClientType::Background, 'C', ObjectType::Page, 21));",
        "exit(GetUrl(ClientType::SOAP, 'C', ObjectType::Table, 18));",
        "exit(GetUrl(ClientType::Web, 'A`B'));",
    ] {
        let r = get_url(body, None);
        assert!(
            matches!(&r, Err(Signal::Unsupported(w)) if w.contains("GetUrl")),
            "{body}: {r:?}"
        );
    }
}

// corpus:"LT Foreach Text"/Foreach_Text_Char_Order: a Text visits its characters in order, a Code in upper case.
#[test]
fn foreach_over_a_text_visits_each_character() {
    let r = run(
        "procedure F(): Text var T: Text; Ch: Char; V: Text; begin T := 'a+b'; foreach Ch in T do V += Format(Ch) + ','; exit(V); end;",
    );
    assert!(matches!(&r, Ok(Value::Text(t)) if &**t == "a,+,b,"), "{r:?}");
}

// corpus:"LT Evaluate Wide Decimal"/Evaluate_Decimal_IntegerDigits: 15 digits before the point read, 16 do not.
#[test]
fn evaluate_decimal_takes_fifteen_integer_digits_and_not_sixteen() {
    let r = run(
        "procedure F(): Text var D: Decimal; A: Boolean; B: Boolean; begin A := Evaluate(D, '999999999999999'); B := Evaluate(D, '1000000000000000'); exit(Format(A) + Format(B)); end;",
    );
    assert!(matches!(&r, Ok(Value::Text(t)) if &**t == "YesNo"), "{r:?}");
}

// types/page-style/PageStyle.al: the members have the ordinals 1 to 11 and a fresh variable is 0.
#[test]
fn page_style_members_and_default() {
    let r = run(
        "procedure F(): Text var S: PageStyle; begin exit(Format(PageStyle::Subordinate, 0, 2) + Format(PageStyle::None) + Format(S)); end;",
    );
    assert!(matches!(&r, Ok(Value::Text(t)) if &**t == "11None0"), "{r:?}");
}

// corpus:"LT SecretText From Text"/SecretStrSubstNo_TextArgument `text_var_in_template`.
#[test]
fn secret_str_subst_no_takes_a_text_variable() {
    let r = run(
        "procedure F(): Boolean var P: Text; S: SecretText; begin P := 'v'; S := SecretStrSubstNo('x=%1', P); exit(S.IsEmpty()); end;",
    );
    assert!(matches!(r, Ok(Value::Boolean(false))), "{r:?}");
}

// corpus:"LT T GetUrl Tests"/GetUrl_Web_ReportQueryCodeunitWithRecord GetUrl_Web_ReportQueryCodeunitWithRecord: a report, a query or a codeunit
// with a record and UseFilters false has no address, the empty text. A query with UseFilters true is empty too: probe cells M1 (Query, every id, forms 5, false and true; corpus PR 2365 GetUrlMissingIdsAndStates.al `RecordFormsId99999`), assumption `geturl-page-record-five-arguments`.
#[test]
fn geturl_of_report_query_or_codeunit_with_a_record_is_empty_and_a_query_with_filters_is_empty_too() {
    for obj in ["Report, 6", "Query, 9150", "Codeunit, 80"] {
        let body = format!(
            "var R: Record \"ALT T\"; begin exit(GetUrl(ClientType::Web, 'C', ObjectType::{obj}, R, false)); end;"
        );
        let (engine, oi) = compile(&format!("procedure F(): Text {body}"));
        let r = call(&mut Session::with_host(engine, al_host::Host::deterministic()), oi, "F");
        assert!(matches!(&r, Ok(Value::Text(t)) if t.is_empty()), "{obj}: {r:?}");
    }
    let body =
        "var R: Record \"ALT T\"; begin exit(GetUrl(ClientType::Web, 'C', ObjectType::Query, 9150, R, true)); end;";
    let (engine, oi) = compile(&format!("procedure F(): Text {body}"));
    let r = call(&mut Session::with_host(engine, al_host::Host::deterministic()), oi, "F");
    assert!(matches!(&r, Ok(Value::Text(t)) if t.is_empty()), "{r:?}");
}

// corpus:"LT PnE Record Misc"/TestField_Blob `af219`: an error inside ASSERTERROR rolls the Insert back, and a
// later CalcFields of the Blob finds no row, so the content a stream wrote is gone.
#[test]
fn calcfields_of_a_blob_of_a_rolled_back_row_empties_the_blob() {
    assert_eq!(
        text(
            "R: Record \"ALT Blb\"; Out: OutStream; S: Text;",
            "R.K := 1; R.Insert(); asserterror R.TestField(Pic); R.Pic.CreateOutStream(Out); Out.WriteText('x'); \
             R.CalcFields(Pic); if R.Pic.HasValue() then S := 'kept' else S := 'empty'; exit(S);"
        ),
        "empty"
    );
}

#[test]
fn random_of_a_decimal() {
    // corpus:"LT AJ Scalars"/Random_Decimal_0_4, corpus:"LT AJ Scalars"/Random_Decimal_1_0, corpus:"LT AJ Scalars"/Random_Decimal_1_5, corpus:"LT AJ Scalars"/Random_Decimal_2_5, corpus:"LT AJ Scalars"/Random_Decimal_2_9, corpus:"LT AJ Scalars"/Random_Decimal_3_0, corpus:"LT AJ Scalars"/QrNn: a whole Decimal draws as that Integer, a fraction is the conversion error.
    assert_eq!(text("D: Decimal;", "D := 1.0; exit(Format(Random(D)));"), "1");
    match run("procedure F(): Text var D: Decimal; I: Integer; begin D := 2.5; I := Random(D); exit(''); end;") {
        Err(Signal::Error(e)) => {
            assert_eq!(e.code, "ConversionCast");
            assert_eq!(
                e.message,
                "Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 2.5 to System.Int32."
            );
        }
        other => panic!("{other:?}"),
    }
}

// corpus:"LT T GetUrl Tests"/GetUrl_ClientPhone, corpus:"LT T GetUrl Tests"/GetUrl_ClientTablet, corpus:"LT T GetUrl Tests"/GetUrl_ClientDesktop (GetUrl_ClientPhone, Tablet, Desktop): `ms-dynamicsnav://` and the address, then the
// web query without a `/`; corpus:"LT T GetUrl Tests"/GetUrl_ClientWindows (GetUrl_ClientWindows): the Default text; corpus:"LT P95 GetUrl CT Background",
// corpus:"LT P95 GetUrl CT Management", corpus:"LT P95 GetUrl CT NAS"/GetUrl_NAS: the empty text.
#[test]
fn geturl_of_the_other_client_types_builds_the_pinned_text() {
    for (body, want) in [
        ("exit(GetUrl(ClientType::Phone));", "ms-dynamicsnav://localhost:8080/BC"),
        (
            "exit(GetUrl(ClientType::Tablet, 'My Company'));",
            "ms-dynamicsnav://localhost:8080/BC?company=My%20Company",
        ),
        (
            "exit(GetUrl(ClientType::Desktop, '', ObjectType::Page, 21));",
            "ms-dynamicsnav://localhost:8080/BC?page=21",
        ),
        (
            "exit(GetUrl(ClientType::Phone, 'My Company', ObjectType::Report, 69367));",
            "ms-dynamicsnav://localhost:8080/BC?company=My%20Company&report=69367",
        ),
        (
            "exit(GetUrl(ClientType::Windows, 'My Company', ObjectType::Page, 21));",
            "dynamicsnav://localhost:7085/BC/My%20Company/runpage?page=21",
        ),
        ("exit(GetUrl(ClientType::Background));", ""),
        ("exit(GetUrl(ClientType::Management, 'My Company'));", ""),
        ("exit(GetUrl(ClientType::NAS, ''));", ""),
    ] {
        let r = get_url(body, None);
        assert!(matches!(&r, Ok(Value::Text(t)) if &**t == want), "{body}: {r:?}");
    }
}

// corpus:"LT T GetUrl Tests"/GetUrl_Web_CompanyCharacters (GetUrl_Web_CompanyCharacters): only letters, digits and - . _ ~ stay unencoded.
#[test]
fn geturl_web_encodes_every_other_printable_character() {
    for (company, want) in [
        ("CRONUS USA, Inc.", "CRONUS%20USA%2C%20Inc."),
        ("A_B", "A_B"),
        ("A-B.C~D", "A-B.C~D"),
        ("A*B$C", "A%2AB%24C"),
        ("A[B]{C}", "A%5BB%5D%7BC%7D"),
        ("A|B^C", "A%7CB%5EC"),
        ("A\"B", "A%22B"),
    ] {
        let body = format!("exit(GetUrl(ClientType::Web, '{company}'));");
        let want = format!("http://localhost:8080/BC/?company={want}");
        let r = get_url(&body, None);
        assert!(matches!(&r, Ok(Value::Text(t)) if **t == *want), "{body}: {r:?}");
    }
}

// metadata/session-system/TGetUrl.al:481-559 on corpus master (TV_GetUrl_ClientSOAP, _ClientOData, _ClientODataV4, _ClientApi):
// the service client types answer the host's address (host and instance masked there) with their path, a company in it, and
// the empty text for an object. Api with a company (an id the pins mask) and the forms no pin shows are refused.
// The service address is not the web address: the pins mask the web address as <base> first and the service texts show
// http://<host>/<instance>/..., so their host part differs from the web one (TGetUrl.al:95-102, 504, 521, 487). The ports
// 7047 (SOAP) and 7048 (OData, ODataV4, Api) are BC's defaults and part of assumption `geturl-web-base-address`.
#[test]
fn geturl_of_the_service_client_types_builds_the_pinned_addresses() {
    for (body, want) in [
        (
            "exit(GetUrl(ClientType::SOAP));",
            "http://localhost:7047/BC/WS/Services",
        ),
        (
            "exit(GetUrl(ClientType::SOAP, 'My Company'));",
            "http://localhost:7047/BC/WS/My%20Company/Services",
        ),
        (
            "exit(GetUrl(ClientType::SOAP, ''));",
            "http://localhost:7047/BC/WS/Services",
        ),
        ("exit(GetUrl(ClientType::OData));", "http://localhost:7048/BC/ODataV4"),
        (
            "exit(GetUrl(ClientType::ODataV4, 'My Company'));",
            "http://localhost:7048/BC/ODataV4/Company('My%20Company')",
        ),
        (
            "exit(GetUrl(ClientType::ODataV4, ''));",
            "http://localhost:7048/BC/ODataV4",
        ),
        ("exit(GetUrl(ClientType::Api));", "http://localhost:7048/BC/api/"),
        ("exit(GetUrl(ClientType::Api, ''));", "http://localhost:7048/BC/api/"),
        ("exit(GetUrl(ClientType::SOAP, '', ObjectType::Page, 21));", ""),
        (
            "exit(GetUrl(ClientType::OData, 'My Company', ObjectType::Report, 69367));",
            "",
        ),
        (
            "exit(GetUrl(ClientType::SOAP, 'My Company', ObjectType::Codeunit, 69366));",
            "",
        ),
        (
            "exit(GetUrl(ClientType::ODataV4, 'My Company', ObjectType::Query, 69376));",
            "",
        ),
        (
            "exit(GetUrl(ClientType::ODataV4, 'CRONUS International Ltd.', ObjectType::Page, 21));",
            "",
        ),
    ] {
        let r = get_url(body, None);
        assert!(matches!(&r, Ok(Value::Text(t)) if &**t == want), "{body}: {r:?}");
    }
    for body in [
        "exit(GetUrl(ClientType::Api, 'My Company'));",
        "exit(GetUrl(ClientType::SOAP, 'A&B'));",
        "exit(GetUrl(ClientType::SOAP, 'CRONUS International Ltd.'));",
        "exit(GetUrl(ClientType::OData, 'My Company', ObjectType::Codeunit, 69366));",
        "exit(GetUrl(ClientType::Api, '', ObjectType::Query, 69376));",
    ] {
        let r = get_url(body, None);
        assert!(matches!(&r, Err(Signal::Unsupported(_))), "{body}: {r:?}");
    }
}

/// al-runner issue 6301: `Sleep(D)` with a Duration waits D's milliseconds, the Integer the Duration converts to
/// (corpus:"LT P85 Duration Convert"/DateTimeMinusDateTime_To_Integer).
#[test]
fn sleep_takes_a_duration_as_its_milliseconds() {
    assert_eq!(
        text(
            "A: DateTime; B: DateTime; D: Duration;",
            "D := 200; A := CurrentDateTime(); Sleep(D); B := CurrentDateTime(); exit(Format(B - A = 201));"
        ),
        "Yes"
    );
    assert_eq!(
        text(
            "A: DateTime; D: Duration;",
            "A := CurrentDateTime(); Sleep(D); exit(Format(CurrentDateTime() - A = 1));"
        ),
        "Yes"
    );
}

// ---------------------------------------------------------------- the run seed (ADR-061)

const SEEDED: &str = r#"
procedure Draw(): Text
var
    G: Guid;
begin
    G := CreateGuid();
    exit(Format(Random(1000000)) + ' ' + Format(Random(1000000)) + ' ' + Format(G));
end;
procedure Unseeded(): Text
begin
    Randomize();
    exit(Format(Random(1000000)));
end;
procedure Seed7(): Integer
begin
    Randomize(7);
    exit(Random(100));
end;
procedure Next(): Text
begin
    exit(Format(Random(1000)) + ' ' + Format(Random(7)) + ' ' + Format(Random(1000000)));
end;
"#;

/// A session on a host with run seed `seed` whose test method `method` of codeunit 50100 has begun.
fn seeded_session(engine: &std::sync::Arc<Engine>, seed: i32) -> Session {
    let host = al_host::Host {
        run_seed: seed,
        ..Default::default()
    };
    Session::with_host(engine.clone(), host)
}

fn draw(s: &mut Session, oi: usize, method: &str, routine: &str) -> String {
    s.seed_test_method(50100, method, true, true);
    match call(s, oi, routine) {
        Ok(v) => format!("{v:?}"),
        other => panic!("{other:?}"),
    }
}

#[test]
fn the_same_run_seed_gives_a_test_method_the_same_numbers_and_guids() {
    let (engine, oi) = compile(SEEDED);
    let mut full = seeded_session(&engine, 4271833);
    let a = draw(&mut full, oi, "A", "Draw");
    let b = draw(&mut full, oi, "B", "Draw");
    assert_ne!(a, b, "two methods draw their own values");
    // `--seed N --test B`: B alone sees what it saw after A.
    let mut alone = seeded_session(&engine, 4271833);
    assert_eq!(draw(&mut alone, oi, "B", "Draw"), b);
    // The derived seed is v2's: the first number is `new Random(Derive(seed, 50100, "A")).Next(1000000) + 1`.
    let mut rng = al_host::random::NetRandom::new(al_host::seed::derive(4271833, 50100, "A"));
    assert!(
        a.starts_with(&format!("Text(\"{} ", rng.next_below(1000000) + 1)),
        "{a}"
    );
}

#[test]
fn another_run_seed_gives_other_numbers_and_guids() {
    let (engine, oi) = compile(SEEDED);
    let one = draw(&mut seeded_session(&engine, 1), oi, "A", "Draw");
    let two = draw(&mut seeded_session(&engine, 2), oi, "A", "Draw");
    let (n1, g1) = one.rsplit_once(' ').unwrap();
    let (n2, g2) = two.rsplit_once(' ').unwrap();
    assert_ne!(n1, n2);
    assert_ne!(g1, g2);
}

#[test]
fn randomize_without_a_seed_reseeds_from_the_tests_derived_seed() {
    let (engine, oi) = compile(SEEDED);
    let a = draw(&mut seeded_session(&engine, 9), oi, "A", "Unseeded");
    assert_eq!(draw(&mut seeded_session(&engine, 9), oi, "A", "Unseeded"), a);
    assert_ne!(draw(&mut seeded_session(&engine, 10), oi, "A", "Unseeded"), a);
}

/// corpus:"Probe Random Seeded"/RJ_Randomize_Seed7_InOneTest, corpus:"Probe Random Seeded"/RJ_Randomize_Seed7_RandomInTheNextTest: after `Randomize(7)` in one test, `Random` in the next test of the
/// codeunit goes on with seed 7's sequence, whatever the run seed.
#[test]
fn randomize_with_a_seed_carries_over_to_the_next_test_for_every_run_seed() {
    let (engine, oi) = compile(SEEDED);
    for seed in [1, 4271833, 0, i32::MAX] {
        let mut s = seeded_session(&engine, seed);
        assert_eq!(draw(&mut s, oi, "RJ_Randomize_Seed7_InOneTest", "Seed7"), "Integer(39)");
        assert_eq!(
            draw(&mut s, oi, "RJ_Randomize_Seed7_RandomInTheNextTest", "Next"),
            "Text(\"872 5 52262\")"
        );
    }
}

// corpus:"LT SC GetUrl Enum Key": the bookmark of a key of an Enum or Option field and a
// Code[20] field: the first field as 0x00 0x8b and the enum's value (the option's ordinal) in four bytes, an empty Code after it
// as nothing.
#[test]
fn geturl_bookmarks_a_key_of_an_enum_or_option_and_a_code() {
    let src = r#"
enum 91260 "LT SC Url Kind" { value(0; First) { } value(1; Second) { } value(5; Fifth) { } }
table 91261 "LT SC Url Enum Row" { fields { field(1; Kind; Enum "LT SC Url Kind") { } field(2; Code; Code[20]) { } } keys { key(PK; Kind, Code) { } } }
table 91262 "LT SC Url Option Row" { fields { field(1; Kind; Option) { OptionMembers = First,Second,Fifth; } field(2; Code; Code[20]) { } } keys { key(PK; Kind, Code) { } } }
table 91265 "LT SC Url Enum Only" { fields { field(1; Kind; Enum "LT SC Url Kind") { } } keys { key(PK; Kind) { } } }
codeunit 50100 C
{
    local procedure Tail(Url: Text): Text begin exit(CopyStr(Url, StrPos(Url, 'bookmark='))); end;
    procedure E(): Text
    var Row: Record "LT SC Url Enum Row"; R: Text;
    begin
        Row.Kind := Row.Kind::First; Row.Code := 'A1';
        R := Tail(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 22, Row, false));
        Row.Kind := Row.Kind::Fifth; Row.Code := '';
        R += ' ' + Tail(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 22, Row, false));
        Row.Kind := Row.Kind::Second; Row.Code := '106001';
        exit(R + ' ' + Tail(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 22, Row, false)));
    end;
    procedure Digits()
    var Row: Record "LT SC Url Enum Row"; T: Text;
    begin
        Row.Code := '1-2';
        T := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 22, Row, false);
    end;
    procedure O(): Text
    var Row: Record "LT SC Url Option Row";
    begin
        Row.Kind := Row.Kind::Fifth; Row.Code := 'A1';
        exit(Tail(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 22, Row, false)));
    end;
    procedure Only(): Text
    var Row: Record "LT SC Url Enum Only";
    begin
        exit(Tail(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 22, Row, false)));
    end;
}
"#;
    assert_eq!(
        al_testkit::text(al_testkit::run(src, "E")),
        "bookmark=21%3bfWQBAACLAAAAAAJ7%2f0EAMQ%3d%3d bookmark=17%3bfWQBAACLBQAAAAJ7 bookmark=29%3bfWQBAACLAQAAAAJ7BjEAMAA2ADAAMAAx"
    );
    // Purchase Header `order 106001` (GetUrlBookmarkEnumKey.al:149) on the own table; digits only of any length and digits with letters are pinned too (:218-233); a digit then another character is not.
    assert!(matches!(al_testkit::run(src, "Digits"), Err(Signal::Unsupported(_))));
    assert_eq!(
        al_testkit::text(al_testkit::run(src, "O")),
        "bookmark=21%3bfmQBAACLAgAAAAJ7%2f0EAMQ%3d%3d"
    );
    // An enum as the only key field: corpus:"LT Y6 GetUrl Digit Code"/EnumOnlyKey (`geturl_bookmarks_a_digit_code_key_and_an_enum_only_key`).
    assert_eq!(al_testkit::text(al_testkit::run(src, "Only")), "bookmark=12%3bgWQBAACL");
}

// corpus:"LT SC GetUrl Enum Key"/GetUrl_PurchaseHeader_SevenDigits_UsesCompositeBookmark, corpus:"LT SC GetUrl Enum Key"/GetUrl_PurchaseHeader_DigitThenLetter_UsesCompositeBookmark (Purchase Header, enum + Code key): a Code of seven digits
// is marked 0x07 (`1234567`), a digit followed by a letter 0xff (`1A`). Other digit-leading forms stay refused.
#[test]
fn geturl_composite_enum_code_key_marks_seven_digits_and_digit_then_letter() {
    let src = r#"
enum 91310 "LT Z7 Url Kind" { value(0; Quote) { } value(1; Order) { } }
table 91311 "LT Z7 Url Row" { fields { field(1; Kind; Enum "LT Z7 Url Kind") { } field(2; Code; Code[20]) { } } keys { key(PK; Kind, Code) { } } }
codeunit 50100 C
{
    local procedure Tail(Url: Text): Text begin exit(CopyStr(Url, StrPos(Url, 'bookmark='))); end;
    local procedure Url(No: Code[20]): Text
    var Row: Record "LT Z7 Url Row";
    begin
        Row.Kind := Row.Kind::Order; Row.Code := No;
        exit(Tail(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 22, Row, false)));
    end;
    procedure Pinned(): Text begin exit(Url('1234567') + ' ' + Url('1A')); end;
    procedure Seven(): Text begin exit(Url('12345678')); end;
    procedure Mixed(): Text begin exit(Url('1A2')); end;
    procedure Dash() begin Url('1-2'); end;
}
"#;
    assert_eq!(
        al_testkit::text(al_testkit::run(src, "Pinned")),
        "bookmark=31%3br2QBAACLAQAAAAJ7BzEAMgAzADQANQA2ADc%3d bookmark=21%3br2QBAACLAQAAAAJ7%2fzEAQQ%3d%3d"
    );
    // corpus:"LT SC GetUrl Enum Key"/EnumAndCodeKey_OwnTable_NumericAndMixedCodes: eight digits are marked 0x08, `1A2` 0xff.
    assert!(al_testkit::text(al_testkit::run(src, "Seven")).ends_with("AAJ7CDEAMgAzADQANQA2ADcAOA%3d%3d"));
    assert!(al_testkit::text(al_testkit::run(src, "Mixed")).ends_with("AAJ7%2fzEAQQAy"));
    // A digit then a character that is no letter or digit is not pinned in a composite key.
    assert!(matches!(al_testkit::run(src, "Dash"), Err(Signal::Unsupported(_))));
}

// corpus:"LT Y6 GetUrl Digit Code" (corpus master): the bookmark of a key of one Code[20]
// field that starts with a digit. All digits: the marker byte is the digit count (`1` 01, `12345` 05, `007` 03), then the UTF-16
// text. Digits followed by other characters: 0xff, as for a Code that starts with a letter. An Enum as the only key field: the
// value's number with its zero bytes dropped (`pWQBAACL` for 0). An Option as the only key field is not pinned.
#[test]
fn geturl_bookmarks_a_digit_code_key_and_an_enum_only_key() {
    let src = r#"
table 91300 "LT Y6 Url Code Row" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { } } }
enum 91302 "LT Y6 Url Kind" { value(0; First) { } value(1; Second) { } value(5; Fifth) { } }
table 91301 "LT Y6 Url Enum Only" { fields { field(1; Kind; Enum "LT Y6 Url Kind") { } } keys { key(PK; Kind) { } } }
table 91299 "LT Y6 Url Option Only" { fields { field(1; Kind; Option) { OptionMembers = First,Second; } } keys { key(PK; Kind) { } } }
codeunit 50100 C
{
    local procedure Tail(Url: Text): Text begin exit(CopyStr(Url, StrPos(Url, 'bookmark='))); end;
    local procedure Url(No: Code[20]): Text
    var Row: Record "LT Y6 Url Code Row";
    begin
        Row.Code := No;
        exit(Tail(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 22, Row, false)));
    end;
    procedure Codes(): Text
    begin
        exit(Url('1') + ' ' + Url('007') + ' ' + Url('12345678901234567890') + ' ' + Url('1A') + ' ' + Url('1 2'));
    end;
    procedure Enums(): Text
    var Row: Record "LT Y6 Url Enum Only"; R: Text;
    begin
        R := Tail(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 22, Row, false));
        Row.Kind := Row.Kind::Fifth;
        exit(R + ' ' + Tail(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 22, Row, false)));
    end;
    procedure Option()
    var Row: Record "LT Y6 Url Option Only"; T: Text;
    begin
        T := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 22, Row, false);
    end;
}
"#;
    assert_eq!(
        al_testkit::text(al_testkit::run(src, "Codes")),
        "bookmark=13%3bpGQBAAJ7ATE%3d bookmark=17%3bpGQBAAJ7AzAAMAA3 \
         bookmark=51%3bpGQBAAJ7FDEAMgAzADQANQA2ADcAOAA5ADAAMQAyADMANAA1ADYANwA4ADkAMA%3d%3d \
         bookmark=15%3bpGQBAAJ7%2fzEAQQ%3d%3d bookmark=17%3bpGQBAAJ7%2fzEAIAAy"
    );
    assert_eq!(
        al_testkit::text(al_testkit::run(src, "Enums")),
        "bookmark=12%3bpWQBAACL bookmark=12%3bpWQBAACLBQ%3d%3d"
    );
    assert!(matches!(al_testkit::run(src, "Option"), Err(Signal::Unsupported(_))));
}

const AFTER_WRITE: &str = r#"
procedure Reads(): Text
var
    R: Record "ALT Tm";
    I: Integer;
    Ms: Integer;
    OffGrid: Integer;
    Values: TextBuilder;
begin
    for I := 1 to 3000 do begin
        R.Init();
        R.K := I;
        R.Insert();
        Ms := (Time() - 000000T) mod 1000;
        if not (Ms mod 10 in [0, 3, 7]) then
            OffGrid += 1;
        Values.Append(Format(Ms) + ',');
    end;
    exit(Format(OffGrid) + '|' + Values.ToText());
end;
"#;

#[test]
fn about_two_thirds_of_clock_reads_right_after_a_write_are_off_the_grid_and_the_seed_repeats_them() {
    // ADR-045 amendment 2026-10-31 (owner): after a write the clock lands 0 to 2 ms past the stamp, drawn from the run
    // seed, so about two thirds of reads right after a write are off the SQL column's 1/300 s grid (BC: 55 % and 80 %
    // measured, al-runner issue 6524), and the same seed gives the same values.
    let (engine, oi) = compile(AFTER_WRITE);
    let reads = |seed: i32| {
        let mut s = seeded_session(&engine, seed);
        s.seed_test_method(50100, "AfterWrite", true, true);
        match call(&mut s, oi, "Reads") {
            Ok(Value::Text(t)) => t.to_string(),
            other => panic!("{other:?}"),
        }
    };
    let one = reads(4271833);
    let (off, _) = one.split_once('|').unwrap();
    let share = off.parse::<f64>().unwrap() / 3000.0;
    assert!((0.62..0.71).contains(&share), "off the grid: {share}");
    assert_eq!(reads(4271833), one, "the same seed gives the same clock values");
    assert_ne!(reads(4271834), one, "another seed gives other clock values");
}

// Corpus branch al-runtime-rs-staging-r6985, corpus:"R7002 GetUrl Default Company" (al-runner issue 7002): the Default
// form writes the company percent-encoded as the Web form does ('CRONUS International Ltd.' keeps its dot), and a page with a record
// and UseFilters true adds `&$filter=` with the encoded filter text, or nothing without a filter. Windows is probed apart (corpus:"LT P95 GetUrl Objects").
#[test]
fn geturl_default_encodes_any_company_and_writes_the_filter_of_a_record() {
    let src = r#"
table 50101 "Gu Row" { fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { } } }
codeunit 50100 C
{
    procedure D(): Text
    var Row: Record "Gu Row"; R: Text;
    begin
        Row.Id := 3; Row.Name := 'Alpha'; Row.Insert();
        R := GetUrl(ClientType::Default, 'CRONUS International Ltd.');
        R += '|' + GetUrl(ClientType::Default, 'O''Neil & Co.', ObjectType::Page, 21);
        R += '|' + GetUrl(ClientType::Default, 'A,B/(C)+#%?=:Müller');
        R += '|' + GetUrl(ClientType::Default, 'CRONUS International Ltd.', ObjectType::Page, 21, Row, true);
        Row.SetRange(Name, 'Alpha');
        exit(R + '|' + GetUrl(ClientType::Default, '', ObjectType::Page, 21, Row, true));
    end;
    procedure WindowsCompany(): Text begin exit(GetUrl(ClientType::Windows, 'A,B')); end;
}
"#;
    assert_eq!(
        al_testkit::text(al_testkit::run(src, "D")),
        "dynamicsnav://localhost:7085/BC/CRONUS%20International%20Ltd./\
         |dynamicsnav://localhost:7085/BC/O%27Neil%20%26%20Co./runpage?page=21\
         |dynamicsnav://localhost:7085/BC/A%2CB%2F%28C%29%2B%23%25%3F%3D%3AM%C3%BCller/\
         |dynamicsnav://localhost:7085/BC/CRONUS%20International%20Ltd./runpage?page=21\
         |dynamicsnav://localhost:7085/BC//runpage?page=21&$filter=%27Name%27%20IS%20%27Alpha%27"
    );
    // Windows is probed for letters, digits, space and the dot only (corpus:"LT P95 GetUrl Objects", al-runner issue 7370); a comma is refused.
    let r = al_testkit::run(src, "WindowsCompany");
    assert!(
        matches!(&r, Err(Signal::Unsupported(w)) if w.contains("Windows")),
        "WindowsCompany: {r:?}"
    );
}

// corpus:"LT P95 GetUrl Objects" (corpus PR 1248; al-runner issues 7370 and 7429):
// GetUrl_DefaultClientTypeFunction_PageRecord_1-3 (Windows, the company of the corpus, a page with a record and UseFilters true;
// a report with a record) and GetUrl_ObjectIdZero_Record_1-2 (page 0 or less with a record), CY_GetUrl_ServiceClients_UseFilters_
// And_TypeWithoutId (a service type with UseFilters true, an object type without an id).
#[test]
fn geturl_windows_with_filters_and_the_forms_without_an_address() {
    let call_f = call;
    let with_rec = |call: &str| {
        let (engine, oi) = compile(&format!(
            "procedure F(): Text var R: Record \"ALT T\"; begin R.SetRange(\"No.\", 1, 5); exit({call}); end;"
        ));
        call_f(&mut Session::with_host(engine, al_host::Host::deterministic()), oi, "F")
    };
    let windows = with_rec("GetUrl(DefaultClientType(), 'CRONUS International Ltd.', ObjectType::Page, 21, R, true)");
    assert!(
        matches!(&windows, Ok(Value::Text(t)) if t.ends_with("/CRONUS%20International%20Ltd./runpage?page=21&$filter=%27No.%27%20IS%20%271..5%27")),
        "{windows:?}"
    );
    for call in [
        "GetUrl(ClientType::Windows, CompanyName(), ObjectType::Report, 101, R, true)",
        "GetUrl(ClientType::Windows, CompanyName(), ObjectType::Report, 101, R, false)",
        "GetUrl(ClientType::Web, CompanyName(), ObjectType::Page, 0, R, true)",
        "GetUrl(ClientType::Web, CompanyName(), ObjectType::Page, -1, R, false)",
        "GetUrl(ClientType::Default, CompanyName(), ObjectType::Page, 0, R, true)",
        "GetUrl(ClientType::Windows, CompanyName(), ObjectType::Page, 0, R, true)",
        "GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, 0, R, true)",
        "GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, 0, R, false)",
        "GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, 21, R, true)",
        "GetUrl(ClientType::Api, CompanyName(), ObjectType::Page, 21, R, true)",
        "GetUrl(ClientType::OData, CompanyName(), ObjectType::Table, 18)",
        "GetUrl(ClientType::Web, CompanyName(), ObjectType::Page)",
        "GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page)",
    ] {
        let r = with_rec(call);
        assert!(matches!(&r, Ok(Value::Text(t)) if t.is_empty()), "{call}: {r:?}");
    }
}

// Corpus PR 2113 (job "BC HttpsUrls") and the probe apps al-language-https-geturl-hosts-a to -f (assumption `geturl-public-base-urls`):
// a host with measured public base addresses answers the measured cells, flagged; every other setting shape, client type, company and
// argument list is refused.
const COMPANY_STANDIN: &str = "\"ALT Company\"";

fn get_url_public(body: &str, urls: Option<al_host::PublicBaseUrls>) -> Result<Value, Signal> {
    get_url_public_rows(body, &["My Company", "Other Company"], urls)
}

// `rows` are the names of the Company rows the program inserts first, besides the session company.
fn get_url_public_rows(body: &str, rows: &[&str], urls: Option<al_host::PublicBaseUrls>) -> Result<Value, Signal> {
    let inserts: String = rows
        .iter()
        .map(|n| format!("C.Init(); C.Name := '{n}'; C.Insert();"))
        .collect();
    // A stand-in of the platform table Company (the unit test program has no platform tables); the session's own row is seeded.
    let (engine, oi) = compile(&format!(
        "procedure F(): Text var C: Record {COMPANY_STANDIN}; R: Record \"ALT HGA Row\"; TR: Record \"ALT HGA Row\" temporary; P: Record \"ALT Plus Row\"; I: Record \"ALT T\"; RR: RecordRef; begin {inserts} {body} end;"
    ));
    let host = al_host::Host::deterministic().with_public_base_urls(urls);
    al_builtins::assumptions::clear_hits();
    call(&mut Session::with_host(engine, host), oi, "F")
}

fn urls(web: &str, win: &str, soap: &str, odata: &str) -> al_host::PublicBaseUrls {
    al_host::PublicBaseUrls {
        web: web.into(),
        win: win.into(),
        soap: soap.into(),
        odata: odata.into(),
    }
}

fn measured_urls() -> al_host::PublicBaseUrls {
    urls(
        "https://web.example.com/BC/",
        "https://win.example.com:8443/BC/",
        "https://soap.example.com:7047/BC/WS/",
        "https://odata.example.com:7048/BC/OData/",
    )
}

// Set A of the probe: paths of `/` only (the instance BC for Win, SOAP and OData, none for Web), no ports.
fn set_a() -> al_host::PublicBaseUrls {
    urls(
        "https://a-web.test/",
        "https://a-win.test/",
        "https://a-soap.test/",
        "https://a-odata.test/",
    )
}

// Set F: http for Web and SOAP, an upper case scheme and host, an instance in mixed case, more path segments, the port 65535.
fn set_f() -> al_host::PublicBaseUrls {
    urls(
        "http://f-web.test/Inst",
        "HTTPS://F-Win.Test/Inst/Sub/Deep",
        "http://f-soap.test/Inst/Other/",
        "https://f-odata.test:65535/Inst/Other/x",
    )
}

fn assert_served(set: al_host::PublicBaseUrls, cells: &[(&str, &str)]) {
    for (call, want) in cells {
        let r = get_url_public(&format!("exit({call});"), Some(set.clone()));
        assert!(matches!(&r, Ok(Value::Text(t)) if &**t == *want), "{call}: {r:?}");
        assert_eq!(al_builtins::assumptions::take_hits().len(), 1, "{call}");
    }
}

#[test]
fn geturl_with_the_measured_public_base_addresses_serves_the_cells_flagged() {
    assert_served(
        measured_urls(),
        &[
            ("GetUrl(ClientType::Default)", "https://win.example.com:8443/BC//"),
            ("GetUrl(ClientType::Web)", "https://web.example.com:443/BC"),
            ("GetUrl(ClientType::Tablet)", "ms-dynamicsnav://web.example.com:443/BC"),
            (
                "GetUrl(ClientType::Tablet, 'My Company')",
                "ms-dynamicsnav://web.example.com:443/BC?company=My%20Company",
            ),
            (
                "GetUrl(ClientType::SOAP, 'My Company')",
                "https://soap.example.com:7047/BC/WS/My%20Company/Services",
            ),
            ("GetUrl(ClientType::Api)", "https://odata.example.com:7048/BC/api/"),
            (
                "GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21)",
                "https://web.example.com:443/BC/?company=My%20Company&page=21",
            ),
            (
                "GetUrl(ClientType::Windows, 'My Company', ObjectType::Page, 21)",
                "https://win.example.com:8443/BC/My%20Company/runpage?page=21",
            ),
            (
                "GetUrl(ClientType::Windows, 'My Company', ObjectType::Report, 6)",
                "https://win.example.com:8443/BC/My%20Company/runreport?report=6",
            ),
            ("GetUrl(ClientType::ODataV4, 'My Company', ObjectType::Page, 21)", ""),
            ("GetUrl(ClientType::Web, 'My Company', ObjectType::Codeunit, 1)", ""),
        ],
    );
}

#[test]
fn geturl_with_a_setting_without_an_instance_or_port_serves_the_cells_of_set_a() {
    assert_served(
        set_a(),
        &[
            ("GetUrl(ClientType::Default)", "https://a-win.test:443/BC//"),
            ("GetUrl(ClientType::Web)", "https://a-web.test:443/"),
            (
                "GetUrl(ClientType::Current, 'My Company')",
                "https://a-web.test:443/?company=My%20Company",
            ),
            (
                "GetUrl(ClientType::Phone, 'My Company', ObjectType::Page, 21)",
                "ms-dynamicsnav://a-web.test:443/?company=My%20Company&page=21",
            ),
            ("GetUrl(ClientType::SOAP)", "https://a-soap.test:443/BC/WS/Services"),
            (
                "GetUrl(ClientType::OData, 'My Company')",
                "https://a-odata.test:443/BC/ODataV4/Company('My%20Company')",
            ),
            (
                "GetUrl(ClientType::Default, '', ObjectType::Page, 21)",
                "https://a-win.test:443/BC//runpage?page=21",
            ),
            (
                "GetUrl(ClientType::Web, '', ObjectType::Page, 21)",
                "https://a-web.test:443/?page=21",
            ),
            (
                "GetUrl(ClientType::Windows, 'My Company', ObjectType::Table, 18)",
                "https://a-win.test:443/BC/My%20Company/runtable?table=18",
            ),
            (
                "GetUrl(ClientType::Default, 'My Company', ObjectType::Codeunit, 1)",
                "https://a-win.test:443/BC/My%20Company/runcodeunit?codeunit=1",
            ),
            ("GetUrl(ClientType::OData, 'My Company', ObjectType::Query, 9150)", ""),
        ],
    );
}

#[test]
fn geturl_with_http_case_and_more_path_serves_the_cells_of_set_f() {
    assert_served(
        set_f(),
        &[
            ("GetUrl(ClientType::Default)", "https://f-win.test:443/Inst//"),
            ("GetUrl(ClientType::Web)", "http://f-web.test:80/Inst"),
            ("GetUrl(ClientType::Tablet)", "ms-dynamicsnav://f-web.test:80/Inst"),
            ("GetUrl(ClientType::SOAP)", "http://f-soap.test:80/Inst/WS/Services"),
            ("GetUrl(ClientType::Api)", "https://f-odata.test:65535/Inst/api/"),
            (
                "GetUrl(ClientType::Web, 'My Company')",
                "http://f-web.test:80/Inst/?company=My%20Company",
            ),
            (
                "GetUrl(ClientType::Tablet, 'My Company')",
                "ms-dynamicsnav://f-web.test:80/Inst?company=My%20Company",
            ),
        ],
    );
}

#[test]
fn geturl_with_other_public_base_addresses_or_cells_is_refused() {
    // A setting shape no probe measured: a leading zero in the port, an IPv6 host, a query, a fragment, a path-less setting,
    // an instance `bc` in a mixed case, an empty first segment, a user, an http Win or OData setting, no scheme, an empty port.
    for (field, bad) in [
        ("web", "https://web.example.com:0443/BC/"),
        ("web", "https://[::1]:443/BC/"),
        ("web", "https://web.example.com/BC/?x=1"),
        ("web", "https://web.example.com/BC/#x"),
        ("web", "https://web.example.com"),
        ("web", "https://web.example.com/Bc/"),
        ("web", "https://web.example.com//x"),
        ("web", "https://u@web.example.com/BC/"),
        ("web", "https://web.example.com:/BC/"),
        ("web", "https://web.example.com:65536/BC/"),
        // A character no cell measured in a host. Every other host follows .NET's rule (the table test of geturl/address.rs);
        // the length above 4000 characters is checked below.
        ("web", "https://a%41.test/BC/"),
        ("web", "https://web.example.com/BC//x"),
        ("web", "web.example.com/BC/"),
        ("win", "http://win.example.com:8443/BC/"),
        ("odata", "http://odata.example.com:7048/BC/OData/"),
    ] {
        let mut other = measured_urls();
        match field {
            "web" => other.web = bad.into(),
            "win" => other.win = bad.into(),
            _ => other.odata = bad.into(),
        }
        // The setting the client type reads: Web the Web setting, Default the Win setting, OData the OData setting.
        let client = match field {
            "web" => "Web",
            "win" => "Default",
            _ => "OData",
        };
        let r = get_url_public(&format!("exit(GetUrl(ClientType::{client}));"), Some(other));
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{bad}: {r:?}");
    }
    // Calls no cell measures on the public tier: two leading blanks of an Api name, a table with SOAP, a page with a layout and a
    // text that is no record.
    for call in [
        "GetUrl(ClientType::Api, '  My Company')",
        "GetUrl(ClientType::SOAP, 'My Company', ObjectType::Table, 18)",
        "GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, 'x', true, 'Layout')",
    ] {
        let r = get_url_public(&format!("exit({call});"), Some(measured_urls()));
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{call}: {r:?}");
    }
    // A page with a record and a layout name: the 7-argument Web form of the tier without the settings (the layout changes
    // nothing, corpus:"LT P95 GetUrl Layout"/GetUrl_Record_Layout) is written on the base of the setting.
    let with_layout = get_url_public(
        &format!("{ROW} exit(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, R, false, 'Layout'));"),
        Some(measured_urls()),
    );
    let without = get_url_public(
        &format!("{ROW} exit(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, R, false));"),
        Some(measured_urls()),
    );
    assert!(
        matches!(&without, Ok(Value::Text(t)) if t.contains("bookmark=")),
        "{without:?}"
    );
    assert_eq!(format!("{with_layout:?}"), format!("{without:?}"));
}

// Hosts read back from the settings of a BC 28.5 service tier (runner PR 10703): the ends of the IPv4 forms, the
// 256-character limit of a name that is no DNS name, `loopback`. An empty expectation is the empty text.
#[test]
fn geturl_writes_a_host_as_the_tier_does() {
    let (a63, a64, a192) = ("a".repeat(63), "a".repeat(64), "a".repeat(192));
    let short = format!("{a64}.{}", "a".repeat(191));
    let long = format!("{a64}.{a192}");
    let dns = format!("{a63}.{a63}.{a63}.{a63}.{a63}");
    for (host, written) in [
        ("0", "0.0.0.0"),
        ("0x0", "0.0.0.0"),
        ("0x1", "0.0.0.1"),
        ("0xff", "0.0.0.255"),
        ("010", "0.0.0.8"),
        ("0377.1", "255.0.0.1"),
        ("255.1", "255.0.0.1"),
        ("255.255.1", "255.255.0.1"),
        ("1.2.65535", "1.2.255.255"),
        ("1.16777215", "1.255.255.255"),
        ("4294967295", "255.255.255.255"),
        ("4294967296", "4294967296"),
        ("0x7f.0.0.256", "0x7f.0.0.256"),
        ("999.1.1.1", "999.1.1.1"),
        ("1.2.3.999", "1.2.3.999"),
        ("1.2.3.4.", "1.2.3.4."),
        ("_a.test", "_a.test"),
        ("loopback", "localhost"),
        ("a.a.-a", ""),
        ("XN--nxasmq6b.test", "xn--nxasmq6b.test"),
        ("-a.xn--a", "-a.xn--a"),
        ("xn--a.test", "xn--a.test"),
        (short.as_str(), short.as_str()),
        (dns.as_str(), dns.as_str()),
        (long.as_str(), ""),
    ] {
        let mut urls = measured_urls();
        urls.web = format!("https://{host}/BC/");
        let expected = if written.is_empty() {
            String::new()
        } else {
            format!("https://{written}:443/BC")
        };
        let r = get_url_public("exit(GetUrl(ClientType::Web));", Some(urls));
        assert!(matches!(&r, Ok(Value::Text(t)) if **t == *expected), "{host}: {r:?}");
    }
    let mut urls = measured_urls();
    urls.web = format!("https://{}/BC/", "a".repeat(4001));
    let r = get_url_public("exit(GetUrl(ClientType::Web));", Some(urls));
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
}

// Cells `Report1_NoCompany`, `Session_Name_One_Trailing_Blank`, `Unknown_Name` and `Page21_Unknown_And_Blanks` of
// tests/al-language-https-geturl-shapes-a (corpus PR 2402), BC 27.5, 28.5 and 29.0, with the host of `measured_urls`.
#[test]
fn geturl_serves_the_cells_of_the_empty_company_and_of_names_no_row_has() {
    assert_served(
        measured_urls(),
        &[
            // Report1_NoCompany.
            (
                "GetUrl(ClientType::Default, '', ObjectType::Report, 1)",
                "https://win.example.com:8443/BC//runreport?report=1",
            ),
            (
                "GetUrl(ClientType::Web, '', ObjectType::Report, 1)",
                "https://web.example.com:443/BC/?report=1",
            ),
            // Session_Name_One_Trailing_Blank.
            (
                "GetUrl(ClientType::Web, 'My Company ')",
                "https://web.example.com:443/BC/?company=My%20Company%20",
            ),
            // Unknown_Name and Page21_Unknown_And_Blanks.
            (
                "GetUrl(ClientType::Web, 'No Such Company 123')",
                "https://web.example.com:443/BC/?company=No%20Such%20Company%20123",
            ),
            (
                "GetUrl(ClientType::Tablet, 'No Such Company 123')",
                "ms-dynamicsnav://web.example.com:443/BC?company=No%20Such%20Company%20123",
            ),
            ("GetUrl(ClientType::Api, 'No Such Company 123')", ""),
        ],
    );
    let r = get_url_public(
        "exit(GetUrl(ClientType::Default, 'No Such Company 123', ObjectType::Page, 21));",
        Some(measured_urls()),
    );
    assert!(
        matches!(&r, Ok(Value::Text(t)) if &**t == "https://win.example.com:8443/BC/No%20Such%20Company%20123/runpage?page=21"),
        "{r:?}"
    );
}

// Round 3 of the review. Corpus PR 2402, set A (ports 1, 79, 9 and 43), BC 27.5, 28.5 and 29.0.
#[test]
fn geturl_with_the_ports_of_probe_set_a_serves_them_flagged() {
    let set = urls(
        "https://s-web.test:1/",
        "https://s-win.test:79/BC/",
        "https://s-soap.test:9/BC",
        "https://s-odata.test:43/BC",
    );
    assert_served(
        set,
        &[
            ("GetUrl(ClientType::Default)", "https://s-win.test:79/BC//"),
            ("GetUrl(ClientType::Web)", "https://s-web.test:1/"),
            ("GetUrl(ClientType::SOAP)", "https://s-soap.test:9/BC/WS/Services"),
            ("GetUrl(ClientType::OData)", "https://s-odata.test:43/BC/ODataV4"),
            ("GetUrl(ClientType::Api)", "https://s-odata.test:43/BC/api/"),
            (
                "GetUrl(ClientType::Default, 'My Company')",
                "https://s-win.test:79/BC/My%20Company/",
            ),
        ],
    );
}

// Report 1 and Codeunit 6 on the probe branch: the same texts as Report 6 and Codeunit 1.
#[test]
fn geturl_of_report_1_and_codeunit_6_answers_as_report_6_and_codeunit_1() {
    assert_served(
        measured_urls(),
        &[
            (
                "GetUrl(ClientType::Default, 'My Company', ObjectType::Report, 1)",
                "https://win.example.com:8443/BC/My%20Company/runreport?report=1",
            ),
            (
                "GetUrl(ClientType::Default, 'My Company', ObjectType::Codeunit, 6)",
                "https://win.example.com:8443/BC/My%20Company/runcodeunit?codeunit=6",
            ),
            ("GetUrl(ClientType::Web, 'My Company', ObjectType::Codeunit, 6)", ""),
            ("GetUrl(ClientType::SOAP, 'My Company', ObjectType::Report, 1)", ""),
        ],
    );
}

// Cells `Session_Name_Leading_Blank`, `Session_Name_Two_Trailing_Blanks` and `Unknown_Name` (shapes A): Api gives the empty text for a
// name no row has, ignores trailing blanks. A name of blanks only, and one leading blank with a row, have no cell and are refused.
#[test]
fn geturl_api_with_blanks_in_the_name_follows_the_cells() {
    for (name, rows) in [(" No Such Company", &[][..]), ("My Company ", &[][..])] {
        let r = get_url_public_rows(
            &format!("exit(GetUrl(ClientType::Api, '{name}'));"),
            rows,
            Some(measured_urls()),
        );
        assert!(matches!(&r, Ok(Value::Text(t)) if t.is_empty()), "{name}: {r:?}");
    }
    let r = get_url_public_rows(
        "exit(GetUrl(ClientType::Api, 'My Company  ') = GetUrl(ClientType::Api, 'My Company'));",
        &["My Company"],
        Some(measured_urls()),
    );
    assert!(matches!(&r, Ok(Value::Text(t)) if &**t == "Yes"), "{r:?}");
    for name in [" ", "  ", " My Company"] {
        let r = get_url_public_rows(
            &format!("exit(GetUrl(ClientType::Api, '{name}'));"),
            &["My Company", " My Company"],
            Some(measured_urls()),
        );
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{name:?}: {r:?}");
    }
}

#[test]
fn geturl_in_a_web_service_session_is_refused() {
    let (engine, oi) = compile(&format!(
        "procedure F(): Text var C: Record {COMPANY_STANDIN}; begin C.Init(); C.Name := 'My Company'; C.Insert(); exit(GetUrl(ClientType::Default)); end;"
    ));
    let host = al_host::Host::deterministic().with_public_base_urls(Some(measured_urls()));
    let mut session = Session::with_host(engine, host);
    session.set_clientless_session(true);
    let r = call(&mut session, oi, "F");
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
}

#[test]
fn geturl_without_public_base_addresses_keeps_the_http_forms() {
    let r = get_url_public("exit(GetUrl(ClientType::Web));", None);
    assert!(
        matches!(&r, Ok(Value::Text(t)) if &**t == "http://localhost:8080/BC"),
        "{r:?}"
    );
    assert_eq!(al_builtins::assumptions::take_hits(), vec![]);
}

// Round 3 of the review: every company is a row, a table of the probe's shape only, only the measured argument forms.
const ROW: &str = "R.Init(); R.\"No.\" := 'A1'; R.Name := 'Alpha'; RR.GetTable(R);";

// The session company has a row of its own (the seed): cell `Session_Name_Exact` (shapes A).
#[test]
fn geturl_with_the_session_company_serves_it_in_the_query() {
    let r = get_url_public_rows(
        "exit(GetUrl(ClientType::Web, CompanyName()));",
        &[],
        Some(measured_urls()),
    );
    assert!(matches!(&r, Ok(Value::Text(t)) if t.contains("?company=")), "{r:?}");
}

#[test]
fn geturl_with_a_record_of_the_probe_shape_serves_the_bookmark_and_the_filter_flagged() {
    let bm = "bookmark=15%3b7D8BAAJ7%2f0EAMQ%3d%3d";
    let win = "https://win.example.com:8443/BC/My%20Company/runpage?page=21";
    let web = "https://web.example.com:443/BC/?company=My%20Company&page=21";
    let page = |c: &str, tail: &str| format!("GetUrl(ClientType::{c}, 'My Company', ObjectType::Page, 21, {tail})");
    let filtered = "R.SetRange(Name, 'Alpha');";
    for (setup, call, want) in [
        ("", page("Default", "R"), format!("{win}&{bm}")),
        ("", page("Default", "RR"), format!("{win}&{bm}")),
        ("", page("Web", "R, false"), format!("{web}&{bm}")),
        (
            filtered,
            page("Default", "R, true"),
            format!("{win}&$filter=%27Name%27%20IS%20%27Alpha%27"),
        ),
        (
            filtered,
            page("Web", "R, true"),
            format!("{web}&filter=%27Name%27%20IS%20%27Alpha%27"),
        ),
    ] {
        let r = get_url_public(&format!("{ROW} {setup} exit({call});"), Some(measured_urls()));
        assert!(matches!(&r, Ok(Value::Text(t)) if **t == *want), "{call}: {r:?}");
        let hits = al_builtins::assumptions::take_hits();
        assert!(
            hits.contains(&al_builtins::assumptions::Assumption::GetUrlPublicBaseUrls),
            "{call}: {hits:?}"
        );
    }
}

// The filter shapes of the cells `Text_Field`, `Integer_Field`, `Two_Fields`, `Wildcards` and `No_Filter_And_Marked_Only`, the RecordRef
// states of `Open_False_*`, `Open_True_*` and `Closed_5Args_*` (shapes A), Web form, with the host of `measured_urls`.
#[test]
fn geturl_with_the_record_forms_of_the_cells_serves_them() {
    let page = |tail: &str| format!("GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, {tail})");
    let web = "https://web.example.com:443/BC/?company=My%20Company&page=21";
    let filter = |f: &str| format!("{web}&filter={f}");
    for (setup, call, want) in [
        (
            "R.SetRange(Qty, 5);",
            page("R, true"),
            filter("%27Qty%27%20IS%20%275%27"),
        ),
        (
            "R.SetRange(Name, 'Alpha'); R.SetRange(Qty, 5);",
            page("R, true"),
            filter("%27Name%27%20IS%20%27Alpha%27%20AND%20%27Qty%27%20IS%20%275%27"),
        ),
        (
            "R.SetFilter(Name, 'A*');",
            page("R, true"),
            filter("%27Name%27%20IS%20%27A%2A%27"),
        ),
        ("", page("R, true"), web.to_string()),
        ("", page("RR, true"), web.to_string()),
        ("RR.Close();", page("RR"), String::new()),
    ] {
        let r = get_url_public(&format!("{ROW} {setup} exit({call});"), Some(measured_urls()));
        assert!(
            matches!(&r, Ok(Value::Text(t)) if **t == *want),
            "{setup} {call}: {r:?}"
        );
    }
}

// Cells `Record_Plus_1` to `_4` and `Record_Slash_1` to `_4` (shapes A, GetUrlShapesAPrefix.al): `+` and `/` of the Base64 text are percent-encoded.
#[test]
fn geturl_with_a_plus_in_the_bookmark_writes_it_percent_encoded() {
    let r = get_url_public(
        &format!("{ROW} P.\"No.\" := 'A1'; exit(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, P));"),
        Some(measured_urls()),
    );
    assert!(
        matches!(&r, Ok(Value::Text(t)) if t.contains("bookmark=15%3bA%2b8BAAJ7")),
        "{r:?}"
    );
}

// Cells `Base_Default_To_Web` and `Company_Default_To_Web` of shapes B and C, and `Base_SOAP_To_Api` (BC 28 and 29) (corpus PR 2402):
// one trailing dot of a host is kept with the port added; an empty label anywhere else gives the empty text.
#[test]
fn geturl_with_a_host_with_an_empty_label_follows_the_cells() {
    let one = |web: &str, win: &str, soap: &str, odata: &str, call: &str| {
        let r = get_url_public(&format!("exit({call});"), Some(urls(web, win, soap, odata)));
        match r {
            Ok(Value::Text(t)) => t.to_string(),
            other => panic!("{call}: {other:?}"),
        }
    };
    let good = "https://g.test/";
    assert_eq!(
        one(good, "https://win./BC/", good, good, "GetUrl(ClientType::Default)"),
        "https://win.:443/BC//"
    );
    assert_eq!(
        one("https://b..web.test/", good, good, good, "GetUrl(ClientType::Web)"),
        ""
    );
    assert_eq!(
        one(
            good,
            "https://c..win.test/BC/",
            good,
            good,
            "GetUrl(ClientType::Default)"
        ),
        ""
    );
    assert_eq!(
        one("https://c-web.test./", good, good, good, "GetUrl(ClientType::Web)"),
        "https://c-web.test.:443/"
    );
    assert_eq!(
        one(
            "https://c-web.test./",
            good,
            good,
            good,
            "GetUrl(ClientType::Web, 'My Company')"
        ),
        "https://c-web.test.:443/?company=My%20Company"
    );
    assert_eq!(
        one(good, good, "https://.soap.test/BC", good, "GetUrl(ClientType::SOAP)"),
        ""
    );
    assert_eq!(
        one(good, good, "https://soap.test../BC", good, "GetUrl(ClientType::SOAP)"),
        ""
    );
    assert_eq!(
        one(good, good, good, "https://odata.test../BC", "GetUrl(ClientType::OData)"),
        ""
    );
    assert_eq!(
        one(good, good, good, "https://.odata.test/BC", "GetUrl(ClientType::Api)"),
        ""
    );
    // The empty label decides first (cells `a-..test`, `-a..test`, `a..-b.test` of the bounds probe): the other labels are not read.
    for host in ["a-..test", "-a..test", "a..-b.test", "10.1..3", "0x7f..1"] {
        let r = get_url_public(
            "exit(GetUrl(ClientType::Web));",
            Some(urls(
                &format!("https://{host}/BC/"),
                "https://w.test/",
                "https://s.test/",
                "https://o.test/",
            )),
        );
        assert!(matches!(&r, Ok(Value::Text(t)) if t.is_empty()), "{host}: {r:?}");
    }
}

// Bounds probe (corpus PR 2402): hosts of one label of 256 characters and of labels of 63 up to 4000 are written as they are;
// no octet bound; IPv4 shorthands are written as the dotted quad. Which other hosts have an address: `address.rs`, `host_shape`.
#[test]
fn geturl_with_host_bounds_and_ipv4_shorthands_follows_the_cells() {
    let label = |n: usize| "a".repeat(n);
    let long_host = std::iter::repeat_n(label(63), 62).collect::<Vec<_>>().join(".");
    assert!(long_host.len() <= 4000 && long_host.len() > 3900);
    let mut cells: Vec<(String, String)> = Vec::new();
    for host in [
        format!("{}.test", label(63)),
        format!("{}.test", label(64)),
        label(256),
        long_host.clone(),
        "0.0.0.0".into(),
        "255.255.255.255".into(),
        "1.2.3.0".into(),
        "1.2.3.255".into(),
        "1.2.3.256".into(),
        "256.2.3.4".into(),
        "999.1.1.1".into(),
        "1.2.3.4.5".into(),
    ] {
        cells.push((host.clone(), host));
    }
    for (host, canonical) in [
        ("1.2.3", "1.2.0.3"),
        ("1.2", "1.0.0.2"),
        ("1", "0.0.0.1"),
        ("127.1", "127.0.0.1"),
        ("0x7f.0.0.1", "127.0.0.1"),
        ("16909060", "1.2.3.4"),
    ] {
        cells.push((host.into(), canonical.into()));
    }
    for (host, want) in cells {
        let r = get_url_public(
            "exit(GetUrl(ClientType::Web));",
            Some(urls(
                &format!("https://{host}/BC/"),
                "https://w.test/",
                "https://s.test/",
                "https://o.test/",
            )),
        );
        let want = format!("https://{want}:443/BC");
        assert!(matches!(&r, Ok(Value::Text(t)) if **t == *want), "{host}: {r:?}");
    }
    // From 257 characters a label gives the empty text, on each setting (the four are read apart).
    let long = format!("https://{}.test/BC/", label(257));
    for (client, set) in [
        (
            "Web",
            urls(&long, "https://w.test/", "https://s.test/", "https://o.test/"),
        ),
        (
            "Default",
            urls("https://w.test/", &long, "https://s.test/", "https://o.test/"),
        ),
        (
            "SOAP",
            urls("https://w.test/", "https://w.test/", &long, "https://o.test/"),
        ),
        (
            "OData",
            urls("https://w.test/", "https://w.test/", "https://s.test/", &long),
        ),
    ] {
        let r = get_url_public(&format!("exit(GetUrl(ClientType::{client}));"), Some(set));
        assert!(matches!(&r, Ok(Value::Text(t)) if t.is_empty()), "{client}: {r:?}");
    }
    // Above 4000 characters of host nothing is measured.
    let huge = std::iter::repeat_n(label(63), 64).collect::<Vec<_>>().join(".");
    let r = get_url_public(
        "exit(GetUrl(ClientType::Web));",
        Some(urls(
            &format!("https://{huge}/BC/"),
            "https://w.test/",
            "https://s.test/",
            "https://o.test/",
        )),
    );
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
}

// Cells `Closed_5Args_Default_To_Web`, `Closed_5Args_SOAP_To_Api` and `Closed_5Args_Current_To_Desktop` (shapes A): a RecordRef that is not
// open gives the empty text for the 11 client types; the last error is the one of the tier without the settings (P109_GetUrl_Overload3_ClosedRecordRef).
#[test]
fn geturl_with_a_closed_recordref_is_empty_with_the_last_error_of_the_tier_without_settings() {
    for urls in [None, Some(measured_urls())] {
        for client in [
            "Default", "Windows", "Web", "Current", "SOAP", "OData", "ODataV4", "Api", "Tablet", "Phone", "Desktop",
        ] {
            let r = get_url_public(
                &format!(
                    "RR.Close(); exit(GetUrl(ClientType::{client}, 'My Company', ObjectType::Page, 21, RR) + '|' + GetLastErrorCode());"
                ),
                urls.clone(),
            );
            assert!(
                matches!(&r, Ok(Value::Text(t)) if &**t == "|RecordNotOpened"),
                "{client} {}: {r:?}",
                urls.is_some()
            );
        }
    }
}

// Bounds probe cells R4, R5 and R6 (corpus PR 2402, tests/al-language-https-geturl-shapes-a codeunits 200108 and
// 200109): a temporary Record or RecordRef.Open(.., true) behaves as a stored one. Page 21 is not published: the empty text for the four
// service client types. Page 42 is published: an address with the service name, which is not built (refused). A closed RecordRef is the
// empty text for every client type, also for the published page 42.
#[test]
fn geturl_with_a_temporary_record_or_a_closed_recordref_follows_the_cells() {
    for client in ["SOAP", "OData", "ODataV4", "Api"] {
        for rec in ["R", "TR", "RR"] {
            let setup = if rec == "RR" { "RR.Open(81900, true);" } else { "" };
            let r = get_url_public(
                &format!("{setup} exit(GetUrl(ClientType::{client}, 'My Company', ObjectType::Page, 21, {rec}));"),
                Some(measured_urls()),
            );
            assert!(
                matches!(&r, Ok(Value::Text(t)) if t.is_empty()),
                "{client} {rec}: {r:?}"
            );
            assert!(
                al_builtins::assumptions::take_hits()
                    .contains(&al_builtins::assumptions::Assumption::GetUrlPublicBaseUrls)
            );
            let r = get_url_public(
                &format!("{setup} exit(GetUrl(ClientType::{client}, 'My Company', ObjectType::Page, 42, {rec}));"),
                Some(measured_urls()),
            );
            assert!(
                matches!(r, Err(Signal::Unsupported(_))),
                "{client} {rec} published: {r:?}"
            );
        }
    }
    for client in ["Web", "SOAP", "OData", "ODataV4", "Api", "Default"] {
        let r = get_url_public(
            &format!("exit(GetUrl(ClientType::{client}, 'My Company', ObjectType::Page, 42, RR));"),
            Some(measured_urls()),
        );
        assert!(
            matches!(&r, Ok(Value::Text(t)) if t.is_empty()),
            "{client} closed published: {r:?}"
        );
    }
}

// The rows `Background`, `Management` and `NAS` have no cell on the public tier (main answers the empty text without the settings).
#[test]
fn geturl_with_background_management_or_nas_on_the_public_tier_is_refused() {
    for client in ["Background", "Management", "NAS"] {
        let r = get_url_public(&format!("exit(GetUrl(ClientType::{client}));"), Some(measured_urls()));
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{client}: {r:?}");
        let r = get_url_public(&format!("exit(GetUrl(ClientType::{client}));"), None);
        assert!(matches!(&r, Ok(Value::Text(t)) if t.is_empty()), "{client}: {r:?}");
    }
}
