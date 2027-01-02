//! A codeunit whose partner login left isolated storage that the earlier logins may have left otherwise (al-runner issue
//! 10624, al-vm `login_left_storage.rs`): it runs, and a read of what is unsure is refused. Every codeunit here uses
//! isolated storage in its reach.

use crate::partner_login_later_branch::{run_beside, run_body, run_codeunit};
use al_testrun::Outcome;
use al_testrun::isolation::TestIsolation;
use al_testrun::runtime::RunOptions;

/// A login that an unlisted call (`login_touched.rs`) decides.
const UNLISTED: &str = "if Session.GetExecutionContext() <> ExecutionContext::Normal then exit;
    IsolatedStorage.Set('Stage', 'login');";

/// A call of the test that is in its reach and does not run.
const NO_READ: &str = "if N = 1 then IsolatedStorage.Get('Stage', T);";

fn outcome(login: &str, test: &str) -> Outcome {
    let rt = run_body("", "", login, &format!("{NO_READ} {test}"), &RunOptions::default());
    let [result] = rt.results() else {
        panic!("one test: {}", rt.results().len());
    };
    result.outcome.clone()
}

fn assert_refused(login: &str, test: &str, text: &str) {
    let got = outcome(login, test);
    assert!(
        matches!(&got, Outcome::NotRun(why) if why.contains(text)),
        "{login}\n{test}\n{got:?}"
    );
}

const UNSURE: &str = "a read of isolated storage after a login subscriber of a dependency app changed it";

#[test]
fn a_test_that_reads_no_key_runs() {
    assert_eq!(outcome(UNLISTED, "if 1 + 1 <> 2 then Error('sum');"), Outcome::Pass);
}

#[test]
fn a_read_of_any_key_in_any_scope_is_refused() {
    for read in [
        "IsolatedStorage.Get('Stage', T);",
        "if IsolatedStorage.Contains('Never') then;",
        "if IsolatedStorage.Delete('Stage') then;",
        "if IsolatedStorage.Get('St' + Format(N), DataScope::User, T) then;",
        "if IsolatedStorage.Contains('Stage', DataScope::Company) then;",
        "if IsolatedStorage.Contains('Stage', DataScope::CompanyAndUser) then;",
        "T := Pub.Stage();",
    ] {
        assert_refused(UNLISTED, read, UNSURE);
    }
}

#[test]
fn a_key_the_test_wrote_is_read() {
    let test = "IsolatedStorage.Set('Mine', 'x'); IsolatedStorage.Get('Mine', T); if T <> 'x' then Error(T);
        IsolatedStorage.Delete('Mine'); if IsolatedStorage.Contains('Mine') then Error('there');";
    assert_eq!(outcome(UNLISTED, test), Outcome::Pass);
}

#[test]
fn a_key_whose_write_was_taken_back_is_refused() {
    let test = "Commit(); asserterror begin IsolatedStorage.Set('Stage', 'x'); Error('back'); end;
        if IsolatedStorage.Contains('Stage') then;";
    assert_refused(UNLISTED, test, UNSURE);
}

/// What the second test of a codeunit answers when it reads the key the login writes, which the first test wrote.
fn next_test(properties: &str, opts: &RunOptions) -> Outcome {
    let codeunit = format!(
        "Subtype = Test; {properties}
        [Test] procedure A1() begin IsolatedStorage.Set('Stage', 'x'); end;
        [Test] procedure A2() var T: Text; begin if IsolatedStorage.Get('Stage', T) then; end;"
    );
    let rt = run_codeunit("", "", UNLISTED, &codeunit, opts);
    let [first, second] = rt.results() else {
        panic!("two tests: {}", rt.results().len());
    };
    assert_eq!(first.outcome, Outcome::Pass);
    second.outcome.clone()
}

#[test]
fn the_next_test_reads_a_key_only_where_the_write_stays() {
    let refused = |got: Outcome| matches!(&got, Outcome::NotRun(why) if why.contains(UNSURE));
    // TestIsolation Codeunit, the default, keeps the write.
    assert_eq!(next_test("", &RunOptions::default()), Outcome::Pass);
    let taken_back = RunOptions {
        isolation: Some(TestIsolation::Function),
        ..RunOptions::default()
    };
    assert!(refused(next_test("", &taken_back)));
    // The hub's Function isolation puts the login's value over the key: that value is unsure too.
    let hub = RunOptions {
        required_isolation: true,
        strict_order: true,
        ..RunOptions::default()
    };
    assert!(refused(next_test("RequiredTestIsolation = Function;", &hub)));
}

/// A login that counts refuses at the read too, and its codeunit runs without one.
#[test]
fn a_login_that_counts_its_logins() {
    let login = "if IsolatedStorage.Get('Stage', T) then; IsolatedStorage.Set('Stage', T + 'x');";
    assert_eq!(outcome(login, ""), Outcome::Pass);
    assert_refused(login, "T := Pub.Stage();", UNSURE);
}

/// A row that only a login without a client writes is there on BC: its table refuses.
#[test]
fn a_table_that_another_login_writes() {
    let login = "if not GuiAllowed() then begin R.K := 'LOG'; if R.Insert() then; end;
        IsolatedStorage.Set('Stage', Format(SessionId()));";
    assert_refused(login, "if R.Get('LOG') then Error('there');", NOT_RUN);
}

/// No login these runs make reaches the tenth, but the login code names the table it then writes.
#[test]
fn a_table_that_only_an_unseen_login_writes() {
    let login =
        "if IsolatedStorage.Get('Count', T) then Evaluate(N, T); N += 1; IsolatedStorage.Set('Count', Format(N));
        if N >= 10 then begin R.K := 'TEN'; if R.Insert() then; end;";
    assert_refused(login, "if R.Get('TEN') then Error('there');", NOT_RUN);
}

/// A row an unseen login wrote through a RecordRef is not detected, so no pass of such a codeunit is a clean one.
#[test]
fn every_test_of_the_codeunit_is_marked() {
    let rt = run_body("", "", UNLISTED, NO_READ, &RunOptions::default());
    let ids: Vec<_> = rt.results()[0].assumptions.iter().map(|a| a.info().id).collect();
    assert_eq!(ids, ["partner-login-isolated-storage"]);
}

/// The whole codeunit is not run, as before the rule of the read.
const NOT_RUN: &str = "not a row the run can watch";

/// A login that counts in isolated storage and runs `then` from the 50th on, which no login of these runs is.
fn from_the_50th(then: &str) -> String {
    format!(
        "if IsolatedStorage.Get('Stage', T) then Evaluate(N, T); N += 1; IsolatedStorage.Set('Stage', Format(N));
        if N >= 50 then begin {then} end;"
    )
}

/// What the login code can change besides isolated storage, whichever login does it and by whatever route.
#[test]
fn a_login_whose_code_can_change_more_than_storage() {
    let more = "codeunit 60920 Memo { SingleInstance = true; var V: Text; procedure Put(X: Text) begin V := X; end; }
        codeunit 60921 Raiser { procedure Go() begin OnGo(); end; [IntegrationEvent(false, false)] local procedure OnGo() begin end; }
        codeunit 60922 Hears { [EventSubscriber(ObjectType::Codeunit, Codeunit::Raiser, 'OnGo', '', false, false)]
            local procedure G() var M: Codeunit Memo; begin M.Put('x'); end; }
        codeunit 60923 Runs { trigger OnRun() var M: Codeunit Memo; begin M.Put('x'); end; }
        codeunit 60924 Calls { procedure Put() var M: Codeunit Memo; begin M.Put('x'); end; procedure Raise() var P: Codeunit Raiser; begin P.Go(); end;
            procedure Hide(var R: Record Row) begin R.FilterGroup(1); end; }";
    let ran: Vec<_> = [
        "Codeunit.Run(60923);",
        "C.Put();",
        "C.Raise();",
        "H.Bind();",
        "R.FilterGroup(1); R.SetRange(V, 1);",
        "R.FilterGroup(N - 49); R.SetRange(V, 1);",
        "C.Hide(R);",
        "Ref.Open(60900); Ref.FilterGroup(1);",
        "R.K := 'NEW'; R.Insert();",
        "if R.FindFirst() then R.Delete();",
        "Ref.Open(60850 + N); Ref.Insert();",
        "Randomize(5);",
        "WorkDate(20200101D);",
        "GlobalLanguage(1030);",
        "NumberSequence.Insert('S');",
    ]
    .into_iter()
    .filter_map(|then| {
        let more = format!(
            "{more} codeunit 60925 Does {{ trigger OnRun()
                var C: Codeunit Calls; H: Codeunit Holder; R: Record Row; Ref: RecordRef; N: Integer; begin {then} end; }}"
        );
        let login = from_the_50th("Codeunit.Run(Codeunit::Does);");
        let got = run_body(&more, "", &login, NO_READ, &RunOptions::default());
        let got = got.results()[0].outcome.clone();
        (!matches!(&got, Outcome::NotRun(why) if why.contains(NOT_RUN))).then(|| format!("{then}: {got:?}"))
    })
    .collect();
    assert_eq!(ran, Vec::<String>::new());
}

/// The steps of `steps` with which the codeunit is served, with the further objects `more` of the login's app and
/// `microsoft` of Microsoft's: each runs in a codeunit that the login runs from the 50th on, with the variables `vars`.
fn served<'a>(microsoft: &str, more: &str, vars: &str, steps: impl IntoIterator<Item = &'a str>) -> Vec<String> {
    let login = from_the_50th("Codeunit.Run(Codeunit::Does);");
    (steps.into_iter())
        .filter_map(|step| {
            let more = format!("{more} codeunit 60925 Does {{ trigger OnRun() var {vars} begin {step} end; }}");
            let test = format!("Subtype = Test; [Test] procedure A1() var T: Text; N: Integer; begin {NO_READ} end;");
            let got = run_beside(microsoft, &more, "", &login, &test, &RunOptions::default());
            let got = got.results()[0].outcome.clone();
            (!matches!(&got, Outcome::NotRun(why) if why.contains(NOT_RUN))).then(|| format!("{step}: {got:?}"))
        })
        .collect()
}

/// A SingleInstance codeunit keeps what its globals hold, also behind a reference: whatever route the login code takes to
/// a procedure of one that has a global, the codeunit is not run.
#[test]
fn a_login_that_reaches_a_single_instance_codeunit_with_state() {
    let more = "interface IAdd { procedure Inc(); }
        codeunit 60940 Cell implements IAdd { var V: Text; procedure Inc() begin V += 'x'; end; }
        codeunit 60941 Take { procedure Cell(C: Codeunit Cell) begin C.Inc(); end; procedure Face(I: Interface IAdd) begin I.Inc(); end;
            procedure Items(L: List of [Text]) begin L.Add('x'); end; procedure Dict(D: Dictionary of [Text, Text]) begin D.Set('x', 'x'); end;
            procedure Json(J: JsonObject) begin J.Add('x', 1); end; procedure Build(B: TextBuilder) begin B.Append('x'); end; }
        codeunit 60942 Memo implements IAdd { SingleInstance = true;
            var C: Codeunit Cell; I: Interface IAdd; L: List of [Text]; D: Dictionary of [Text, Text]; J: JsonObject; B: TextBuilder; V: Text;
            procedure Inc() begin V += 'x'; end;
            procedure Size(): Integer begin exit(StrLen(V)); end;
            procedure InCell() begin C.Inc(); end; procedure InFace() begin I.Inc(); end; procedure InItems() begin L.Add('x'); end;
            procedure InDict() begin D.Set('x', 'x'); end; procedure InJson() begin J.Add('x', 1); end; procedure InBuild() begin B.Append('x'); end;
            procedure GetCell(): Codeunit Cell begin exit(C); end; procedure GetFace(): Interface IAdd begin exit(I); end;
            procedure GetItems(): List of [Text] begin exit(L); end; procedure GetDict(): Dictionary of [Text, Text] begin exit(D); end;
            procedure GetJson(): JsonObject begin exit(J); end; procedure GetBuild(): TextBuilder begin exit(B); end;
            procedure GiveCell() var T: Codeunit Take; begin T.Cell(C); end; procedure GiveFace() var T: Codeunit Take; begin T.Face(I); end;
            procedure GiveItems() var T: Codeunit Take; begin T.Items(L); end; procedure GiveDict() var T: Codeunit Take; begin T.Dict(D); end;
            procedure GiveJson() var T: Codeunit Take; begin T.Json(J); end; procedure GiveBuild() var T: Codeunit Take; begin T.Build(B); end; }
        codeunit 60943 RunMemo { SingleInstance = true; var V: Text; trigger OnRun() begin V := 'x'; end; }";
    let vars =
        "M: Codeunit Memo; C: Codeunit Cell; I: Interface IAdd; L: List of [Text]; D: Dictionary of [Text, Text];
        J: JsonObject; B: TextBuilder; N: Integer;";
    let ran = served(
        "",
        more,
        vars,
        [
            "M.InCell();",
            "M.InFace();",
            "M.InItems();",
            "M.InDict();",
            "M.InJson();",
            "M.InBuild();",
            "C := M.GetCell(); C.Inc();",
            "I := M.GetFace(); I.Inc();",
            "L := M.GetItems(); L.Add('x');",
            "D := M.GetDict(); D.Set('x', 'x');",
            "J := M.GetJson(); J.Add('x', 1);",
            "B := M.GetBuild(); B.Append('x');",
            "M.GiveCell();",
            "M.GiveFace();",
            "M.GiveItems();",
            "M.GiveDict();",
            "M.GiveJson();",
            "M.GiveBuild();",
            "N := M.Size();",
            "M.Inc();",
            "I := M; I.Inc();",
            "Codeunit.Run(60943);",
        ],
    );
    assert_eq!(ran, Vec::<String>::new());
}

/// The code that a statement of the login sets off without a call: the subscribers of both validate events (of the app's
/// own table, a Microsoft table, a temporary record), Microsoft's subscribers, a page. Another session is not followed.
#[test]
fn a_login_whose_statements_set_off_other_code() {
    let hears = |id: u32, table: &str, event: &str| {
        format!(
            "codeunit {id} H{id} {{ [EventSubscriber(ObjectType::Table, Database::{table}, '{event}', 'V', false, false)]
                local procedure G() var M: Codeunit Memo; begin M.Put('x'); end; }}"
        )
    };
    let table = |id: u32, name: &str| {
        format!("table {id} {name} {{ fields {{ field(1; K; Code[10]) {{ }} field(2; V; Integer) {{ }} }} }}")
    };
    let memo = "codeunit 60920 Memo { SingleInstance = true; var V: Text; procedure Put(X: Text) begin V := X; end; }
        page 60948 Card { trigger OnOpenPage() var L: List of [Text]; begin L.Add('x'); end; }
        codeunit 60949 Quiet { trigger OnRun() begin end; }";
    let tables = [table(60944, "OwnBefore"), table(60945, "OwnAfter")].concat();
    let heard = [
        hears(60946, "OwnBefore", "OnBeforeValidateEvent"),
        hears(60947, "OwnAfter", "OnAfterValidateEvent"),
        hears(60950, "MsBefore", "OnBeforeValidateEvent"),
        hears(60951, "MsAfter", "OnAfterValidateEvent"),
    ]
    .concat();
    let microsoft = [
        &table(90, "MsBefore"),
        &table(91, "MsAfter"),
        "codeunit 92 MsPub { procedure Go() begin OnGo(); end; [IntegrationEvent(false, false)] local procedure OnGo() begin end; }
        codeunit 93 MsMemo { SingleInstance = true; var V: Text;
            [EventSubscriber(ObjectType::Codeunit, Codeunit::MsPub, 'OnGo', '', false, false)] local procedure G() begin V += 'x'; end; }",
    ]
    .concat();
    let vars = "OB: Record OwnBefore; OA: Record OwnAfter; MB: Record MsBefore; MA: Record MsAfter;
        TB: Record OwnBefore temporary; TA: Record OwnAfter temporary; P: Codeunit MsPub; N: Integer;";
    let ran = served(
        &microsoft,
        &[memo, &tables, &heard].concat(),
        vars,
        [
            "OB.Validate(V, 1);",
            "OA.Validate(V, 1);",
            "MB.Validate(V, 1);",
            "MA.Validate(V, 1);",
            "TB.Validate(V, 1);",
            "TA.Validate(V, 1);",
            "P.Go();",
            "Page.Run(60948);",
            "if Session.StartSession(N, 60949) then;",
        ],
    );
    assert_eq!(ran, Vec::<String>::new());
}

/// What does not last: a codeunit that is not SingleInstance, one that is and has no variable, a Validate that nothing hears.
#[test]
fn a_login_whose_code_reaches_nothing_that_lasts() {
    let more = "codeunit 60920 Plain { var V: Text; L: List of [Text]; procedure Put(X: Text) begin V := X; L.Add(X); end; }
        codeunit 60921 Single { SingleInstance = true; var Lbl: Label 'a'; procedure Put(X: Text): Text begin exit(X + Lbl); end; }";
    let steps = ["P.Put('x');", "S.Put('x');", "R.Validate(V, 1);"];
    let ran = served("", more, "P: Codeunit Plain; S: Codeunit Single; R: Record Row;", steps);
    assert_eq!(ran, steps.map(|s| format!("{s}: Pass")));
}

/// As [`served`], for login code that calls a SingleInstance codeunit whose one global H has the type `held` and whose
/// procedure runs `body`.
fn served_with_held(held: &str, body: &str) -> Vec<String> {
    let more = format!(
        "interface IDo {{ procedure Go(); }}
        codeunit 60920 Empty implements IDo {{ procedure Go() begin end; }}
        codeunit 60921 Words {{ var Lbl: Label 'a'; procedure Go(): Text begin exit(Lbl); end; }}
        codeunit 60922 Outer {{ var W: Codeunit Words; E: Codeunit Empty; procedure Go() begin W.Go(); E.Go(); end; }}
        codeunit 60923 Number {{ var N: Integer; procedure Go() begin N += 1; end; }}
        codeunit 60924 Deep {{ var W: Codeunit Words; N: Codeunit Number; procedure Go() begin N.Go(); end; }}
        codeunit 60926 Left {{ var R: Codeunit Right; procedure Go() begin end; }}
        codeunit 60927 Right {{ var L: Codeunit Left; procedure Go() begin end; }}
        codeunit 60928 Rows {{ var R: Record Row; procedure Go() begin end; }}
        codeunit 60929 Memo {{ SingleInstance = true; var H: {held}; procedure Go() begin {body} end; }}"
    );
    served("", &more, "M: Codeunit Memo;", ["M.Go();"])
}

/// A codeunit that a SingleInstance codeunit holds keeps what its own globals hold, and nothing where those are labels and
/// codeunits of that kind only.
#[test]
fn a_login_that_reaches_a_single_instance_codeunit_that_holds_a_codeunit() {
    for held in ["Codeunit Empty", "Codeunit Words", "Codeunit Outer"] {
        assert_eq!(served_with_held(held, "H.Go();"), ["M.Go();: Pass"], "{held}");
    }
    let state = [
        ("Codeunit Number", "H.Go();"),
        ("Codeunit Deep", "H.Go();"),
        ("Codeunit Left", "H.Go();"),
        ("Codeunit Rows", "H.Go();"),
        ("Codeunit Memo", ""),
        ("array[2] of Codeunit Empty", "H[1].Go();"),
        ("List of [Codeunit Empty]", ""),
        ("Interface IDo", ""),
        ("Variant", ""),
        ("Option a,b", ""),
        ("Record Row", ""),
        // Nothing calls it, so the compile does not say which globals it has.
        ("Codeunit Deep", ""),
    ];
    for (held, body) in state {
        assert_eq!(served_with_held(held, body), Vec::<String>::new(), "{held} {body}");
    }
}

/// What the login code changes only for itself: a filter in another group, a list.
#[test]
fn a_login_whose_code_changes_only_storage_and_its_own_variables() {
    let login = from_the_50th("R.FilterGroup(2); R.SetRange(V, 1); R.FilterGroup(0); L.Add('x');");
    assert_eq!(outcome(&login, ""), Outcome::Pass);
}

/// Install code that asks the login's app for the count keeps a copy, which the number of logins before it decides.
#[test]
fn install_code_that_reads_storage_after_a_login() {
    let install = |body: &str| {
        format!(
            "table 60930 Copy {{ fields {{ field(1; K; Code[10]) {{ }} field(2; V; Text[30]) {{ }} }} }}
            codeunit 60931 Inst {{ Subtype = Install;
                trigger OnInstallAppPerCompany() var C: Record Copy; P: Codeunit Pub; begin {body} C.K := 'A'; C.Insert(); end; }}
            codeunit 60932 Reads {{ trigger OnRun() var C: Record Copy; begin C.Get('A'); end; }}"
        )
    };
    let run = |body: &str| {
        let test = format!("{NO_READ} Codeunit.Run(60932);");
        let rt = run_body("", &install(body), &from_the_50th(""), &test, &RunOptions::default());
        rt.results()[0].outcome.clone()
    };
    let copied = run("if P.Stage() in ['1', '3', '5', '7'] then C.V := 'odd' else C.V := 'even';");
    assert!(
        matches!(&copied, Outcome::NotRun(why) if why.contains(NOT_RUN)),
        "{copied:?}"
    );
    // The note of reads is cleared before the test session's login, so the replay is what finds this one, also of a key
    // that no login writes.
    let asked = run("if IsolatedStorage.Contains('Never') then C.V := 'there';");
    assert!(
        matches!(&asked, Outcome::NotRun(why) if why.contains(NOT_RUN)),
        "{asked:?}"
    );
    assert_eq!(run(""), Outcome::Pass, "install code that reads no key");
}

/// A subscriber of Microsoft's to an event the login code raises writes a row at each even login and deletes it at each
/// odd one: login code that changes a table, whosever the subscriber is.
#[test]
fn a_table_that_a_microsoft_subscriber_of_the_login_code_writes() {
    let microsoft = "table 60940 Ms { fields { field(1; K; Code[10]) { } } }
        codeunit 60941 \"Ms Raise\" { procedure Go(Odd: Boolean) begin OnGo(Odd); end;
            [IntegrationEvent(false, false)] local procedure OnGo(Odd: Boolean) begin end; }
        codeunit 60942 \"Ms Hears\" { [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Ms Raise\", 'OnGo', '', false, false)]
            local procedure G(Odd: Boolean) var M: Record Ms; begin
                if not Odd then begin M.K := 'EVEN'; if M.Insert() then; end else if M.Get('EVEN') then M.Delete(); end; }";
    let more = "codeunit 60943 Tells { trigger OnRun() var M: Codeunit \"Ms Raise\"; T: Text; begin
        IsolatedStorage.Get('Stage', T); M.Go(T in ['1', '3', '5', '7', '9']); end; }";
    let login = format!("{} Codeunit.Run(Codeunit::Tells);", from_the_50th(""));
    let test = format!(
        "Subtype = Test; [Test] procedure A1() var M: Record Ms; T: Text; N: Integer;
            begin {NO_READ} if M.Get('EVEN') then; end;"
    );
    let rt = run_beside(microsoft, more, "", &login, &test, &RunOptions::default());
    let got = &rt.results()[0].outcome;
    assert!(matches!(got, Outcome::NotRun(why) if why.contains(NOT_RUN)), "{got:?}");
}

/// What only a later login leaves, each read by a test that reads no key (`partner_login_later_branch.rs` has the same
/// shapes behind the read of a key).
#[test]
fn what_else_a_later_login_leaves_is_refused_by_itself() {
    let shapes = [
        (
            "R.K := 'NEW'; if R.Insert() then;",
            "if not R.Get('NEW') then Error('no row');",
        ),
        ("H.Bind();", "if Pub.Raise() <> 'x' then Error('not bound');"),
        (
            "R.FilterGroup(1); R.SetRange(V, 1); R.FilterGroup(0);",
            "R.FilterGroup(1); if R.GetFilter(V) <> '1' then Error('no filter');",
        ),
        ("Randomize(5);", "N := Random(10);"),
    ];
    let ran: Vec<_> = shapes
        .into_iter()
        .filter_map(|(later, test)| {
            let login = format!(
                "if IsolatedStorage.Contains('Init') then begin {later} end else IsolatedStorage.Set('Init', '1');"
            );
            let got = outcome(&login, test);
            let by_itself = matches!(&got, Outcome::NotRun(why) if !why.contains(UNSURE));
            (!by_itself).then(|| format!("{later}: {got:?}"))
        })
        .collect();
    assert_eq!(ran, Vec::<String>::new());
}

/// `body` in a codeunit that reads no key, beside the test app objects `objects`, is refused by another rule than the one
/// of the read.
fn assert_refused_without_a_read(objects: &str, login: &str, body: &str) {
    let rt = run_body("", objects, login, &format!("{NO_READ} {body}"), &RunOptions::default());
    let [result] = rt.results() else {
        panic!("one test: {}", rt.results().len());
    };
    assert!(
        matches!(&result.outcome, Outcome::NotRun(why) if !why.contains(UNSURE)),
        "{login}\n{body}\n{:?}",
        result.outcome
    );
}

#[test]
fn a_modified_row_work_date_or_language_of_a_later_login_is_refused_by_itself() {
    let later = |later: &str| {
        format!("if IsolatedStorage.Contains('Init') then begin {later} end else IsolatedStorage.Set('Init', '1');")
    };
    let row = "codeunit 60950 Inst { Subtype = Install;
        trigger OnInstallAppPerCompany() var R: Record Row; begin R.K := 'OLD'; R.Insert(); end; }";
    assert_refused_without_a_read(
        row,
        &format!("if R.Get('OLD') then begin {} end;", later("R.V := 1; R.Modify();")),
        "R.Get('OLD'); if R.V <> 1 then Error('V %1', R.V);",
    );
    assert_refused_without_a_read("", &later("WorkDate(20200101D);"), "if WorkDate() = 0D then;");
    assert_refused_without_a_read("", &later("GlobalLanguage(1030);"), "if GlobalLanguage() = 0 then;");
}

/// The app under test counts the logins in a table, by its rows or by its AutoIncrement key.
#[test]
fn a_count_of_the_app_under_test_refuses_its_table() {
    for (fields, count, used) in [
        (
            "field(1; No; Integer) { } field(2; V; Integer) { }",
            "if not C.Get(1) then begin C.No := 1; C.Insert(); end; C.V += 1; C.Modify();",
            "if C.Get(1) then;",
        ),
        (
            "field(1; No; Integer) { AutoIncrement = true; }",
            "C.Insert(); C.Delete();",
            "C.Insert();",
        ),
    ] {
        let objects = format!(
            "table 60960 Cnt {{ fields {{ {fields} }} }}
            codeunit 60950 Own {{
                [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpenCompleted', '', false, false)]
                local procedure L() var C: Record Cnt; begin {count} end; }}
            codeunit 60961 Uses {{ trigger OnRun() var C: Record Cnt; begin {used} end; }}"
        );
        assert_refused_without_a_read(&objects, "IsolatedStorage.Set('Fixed', '1');", "Codeunit.Run(60961);");
    }
}

#[test]
fn what_else_of_the_session_an_unsure_codeunit_meets() {
    let global = "codeunit 60910 G { SingleInstance = true; var V: Text; procedure S(X: Text) begin V := X; end;
            procedure Get(): Text begin exit(V); end; }
        codeunit 60911 Fill { trigger OnRun() var G: Codeunit G; T: Text; begin if IsolatedStorage.Get('K', T) then; G.S('x' + T); end; }
        codeunit 60912 Use { trigger OnRun() var G: Codeunit G; begin if G.Get() = '' then Error('empty'); end; }";
    let reader =
        "codeunit 60913 Reader { trigger OnRun() var T: Text; begin if IsolatedStorage.Get('Stage', T) then; end; }";
    let session = format!(
        "{reader} codeunit 60914 Starts {{ trigger OnRun() var S: Integer; begin StartSession(S, 60913); end; }}"
    );
    let task = format!(
        "{reader} page 60916 Pg {{ trigger OnOpenPage() var Id: Integer; begin CurrPage.EnqueueBackgroundTask(Id, 60913); end; }}
        codeunit 60915 Opens {{ trigger OnRun() var P: TestPage Pg; begin P.OpenView(); P.Close(); end; }}"
    );
    let filtering = "R.SecurityFiltering(SecurityFilter::Filtered); IsolatedStorage.Set('Stage', 'login');";
    let global_login = format!("Codeunit.Run(Codeunit::Fill); {UNLISTED}");
    let run = |more: &str, objects: &str, login: &str, body: &str| {
        let rt = run_body(
            more,
            objects,
            login,
            &format!("{NO_READ} {body}"),
            &RunOptions::default(),
        );
        let [result] = rt.results() else {
            panic!("one test: {}", rt.results().len());
        };
        result.outcome.clone()
    };
    for body in [
        "Codeunit.Run(Codeunit::Use);",
        "if N = 1 then Codeunit.Run(Codeunit::Use);",
    ] {
        let got = run(global, "", &global_login, body);
        assert!(
            matches!(&got, Outcome::NotRun(why) if why.contains(NOT_RUN)),
            "{body}: {got:?}"
        );
    }
    // Base Application's login calls Record.SecurityFiltering, which is listed: the logins compare and settle.
    let own = "T := Pub.Stage(); if T <> 'login' then Error(T);";
    assert_eq!(run("", "", filtering, own), Outcome::Pass);
    let task = run("", &task, UNLISTED, "Codeunit.Run(60915);");
    assert!(
        matches!(&task, Outcome::NotRun(why) if why.contains(UNSURE)),
        "{task:?}"
    );
    let session = run("", &session, UNLISTED, "Codeunit.Run(60914);");
    assert!(
        matches!(&session, Outcome::Fail(why) if why.contains("TestIsolation set to Disabled")),
        "{session:?}"
    );
}

#[test]
fn a_table_whose_row_a_later_login_deletes() {
    let login = "if IsolatedStorage.Contains('Init') then R.DeleteAll()
        else begin IsolatedStorage.Set('Init', '1'); R.K := 'OLD'; R.Insert(); end;";
    // The whole codeunit is not run, as before the rule of the read.
    assert_refused(
        login,
        "if R.Get('OLD') then Error('there');",
        "not a row the run can watch",
    );
}

/// The binding may hang on what an earlier login stored.
#[test]
fn a_binding_of_a_login_that_read_storage() {
    let login = "if IsolatedStorage.Contains('Other') then; H.Bind();
        if Session.GetExecutionContext() = ExecutionContext::Normal then IsolatedStorage.Set('Stage', 'login');";
    assert_refused(login, "if Pub.Raise() = '' then Error('not bound');", "not pinned");
}
