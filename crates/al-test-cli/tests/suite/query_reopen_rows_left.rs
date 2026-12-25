//! A second Open on a query that was read from while rows were left, with no filter change between (al-runner issue 7827).
//! Pinned by codeunit "QRY Reopen Rows Left Tests" (corpus:"QRY Reopen Rows Left Tests"/RowsLeft_OpenStatement_ThenReadAll and its
//! siblings), corpus:"W7 Query Lifecycle"/Open_AfterTheFirstRead, corpus:"LT XpT Query Basic"/Open_TwiceAfterRead and
//! corpus:"LT Query Closed After Last Row"/Query_RowsLeft_OpenAgainAndSetRange: the query starts over. Each case below is one
//! neighbor: a chain of the pinned steps runs clean, a fact only the open probe measures runs on assumption
//! `query-reopen-rows-left`, and any other refuses.

use al_builtins::assumptions::Assumption::{QueryReopenRowsLeft, QuerySaveEndsOpenRows};
use al_testkit::outcomes_and_marks_in;
use al_testrun::Outcome;

const OBJECTS: &str = r#"
table 62810 "QR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Grp; Code[10]) { }
        field(3; Amt; Decimal) { }
        field(4; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("QR Row" where(Grp = field(Grp))); }
        field(5; Grp20; Code[20]) { }
        field(6; Txt; Text[50]) { }
        field(7; Flag; Boolean) { }
        field(8; Day; Date) { }
        field(9; Num; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
tableextension 62814 "QR Ext Row Ext" extends "QR Ext Row" { fields { field(62814; More; Integer) { } } }
table 62815 "QR Ext Row" { fields { field(1; Id; Integer) { } field(2; Grp; Code[10]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 62816 "QR Shared Row" { DataPerCompany = false; fields { field(1; Id; Integer) { } field(2; Grp; Code[10]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 62813 "QR Child"
{
    fields { field(1; Id; Integer) { } field(2; RowId; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
query 62811 "QR Rows" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp) { } } } }
query 62820 "QR Trig" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { } } }
    trigger OnBeforeOpen()
    var R: Record "QR Row"; C: Record "QR Child";
    begin
        Opens += 1;
        if Opens < 2 then exit;
        case Mode of
            1: CurrQuery.SetRange(Id, 2);
            9: CurrQuery.SetRange(Id);
            10: CurrQuery.SetFilter(Id, '2..');
            11: CurrQuery.TopNumberOfRows(1);
            13: if TryFail() then;
            14: if TryLimit() then;
            12: Seen := CurrQuery.TopNumberOfRows();
            2: if CurrQuery.Read() then;
            3: Seen := CurrQuery.Id;
            4: Error('stop');
            5: begin R.Id := 9; R.Insert(); end;
            6: Commit();
            7: Filter := CurrQuery.GetFilters();
            8: if C.FindFirst() then Seen := C.Id;
        end;
    end;
    var Opens: Integer; Mode: Integer; Seen: Integer; Filter: Text;
    [TryFunction] local procedure TryFail() begin Error('stop'); end;
    [TryFunction] local procedure TryLimit() begin CurrQuery.TopNumberOfRows(-1); end;
    procedure SetMode(M: Integer) begin Mode := M; end;
    procedure Count(): Integer begin exit(Opens); end;
    procedure Again() begin CurrQuery.Open(); end;
}
query 62839 "QR NoType" { elements { dataitem(Row; "QR Row") { column(Id; Id) { } filter(CntF; Amt) { } column(Txt; Txt) { } } } }
query 62840 "QR Types" { QueryType = normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Amt; Amt) { } column(Flag; Flag) { } column(Txt; Txt) { } column(Grp; Grp20) { } } } }
query 62841 "QR IdSum" { QueryType = Normal; elements { dataitem(Row; "QR Row") { filter(IdFilter; Id) { } column(Id; Id) { } column(Total; Id) { Method = Sum; } } } }
query 62821 "QR Filt" { QueryType = Normal; elements { dataitem(Row; "QR Row") { DataItemTableFilter = Id = filter(> 0); column(Id; Id) { } column(Grp; Grp) { } } } }
query 62822 "QR Top" { QueryType = Normal; TopNumberOfRows = 3; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp) { } } } }
query 62823 "QR Order" { QueryType = Normal; OrderBy = ascending(Id); elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp) { } } } }
query 62824 "QR Flow" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp) { } column(Cnt; Cnt) { } } } }
query 62825 "QR Three" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp) { } column(Amt; Amt) { } } } }
query 62826 "QR VarProc" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp) { } } } var N: Integer; procedure Bump() begin N += 1; end; }
query 62827 "QR Var" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp) { } } } var N: Integer; }
query 62828 "QR Join" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp) { } dataitem(Child; "QR Child") { DataItemLink = RowId = Row.Id; column(ChildId; Id) { } } } } }
query 62829 "QR Sum" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp) { } column(Amt; Amt) { Method = Sum; } } } }
query 62830 "QR ColFilter" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { ColumnFilter = Id = filter(> 0); } column(Grp; Grp) { } } } }
query 62831 "QR FilterEl" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp) { } filter(AmtF; Amt) { } } } }
query 62832 "QR ReadState" { QueryType = Normal; ReadState = ReadUncommitted; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp) { } } } }
query 62833 "QR Caption" { QueryType = Normal; Caption = 'Rows'; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp) { } } } }
query 62834 "QR ColCaption" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { Caption = 'The Id'; } column(Grp; Grp) { } } } }
query 62835 "QR ColDescr" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { Description = 'x'; } column(Grp; Grp) { } } } }
query 62836 "QR Code20" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp20) { } } } }
query 62837 "QR InnerRoot" { QueryType = Normal; elements { dataitem(Row; "QR Row") { SqlJoinType = InnerJoin; column(Id; Id) { } column(Grp; Grp) { } } } }
query 62838 "QR Swapped" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Grp; Grp) { } column(Id; Id) { } } } }
query 62842 "QR Day" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp) { } column(Day; Day) { } } } }
query 62843 "QR Ext" { QueryType = Normal; elements { dataitem(Row; "QR Ext Row") { column(Id; Id) { } column(Grp; Grp) { } } } }
query 62844 "QR Shared" { QueryType = Normal; elements { dataitem(Row; "QR Shared Row") { column(Id; Id) { } column(Grp; Grp) { } } } }
query 62845 "QR Count" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp) { } column(Cnt) { Method = Count; } } } }
query 62846 "QR Max" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Amt) { Method = Max; } } } }
query 62847 "QR TwoGroups" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp) { } column(Total; Num) { Method = Sum; } } } }
query 62848 "QR Reverse" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { ReverseSign = true; } column(Grp; Grp) { } } } }
query 62849 "QR ElFilter" { QueryType = Normal; elements { dataitem(Row; "QR Row") { column(Id; Id) { } column(Grp; Grp) { } filter(IdF; Id) { ColumnFilter = IdF = filter(> 0); } } } }
"#;

/// Which outcome a case must have.
#[derive(Clone, Copy, Debug)]
enum Want {
    /// Runs to its end (each case checks its rows itself), without the assumption.
    Pass,
    /// Runs to its end on the assumption.
    Probed,
    /// Runs to its end on the assumption of a save that ended the rows, without this one.
    Saved,
    /// Refuses the second Open.
    Refused,
    /// Refuses in or after the OnBeforeOpen trigger of the second Open.
    Trigger,
}

/// Cleared, Open, one Read and one column read.
const PRE: &str = "Seed(); Q.Open(); Q.Read(); Rows := Format(Q.Id);";
/// The query was started over: every row, from the first.
const ALL: &str = "ReadAll(); Check('1,2,3,');";

/// Runs each case as one test procedure of one codeunit and checks its outcome.
fn check(globals: &str, cases: &[(&str, String, Want)]) {
    let mut procs = String::new();
    for (name, body, _) in cases {
        procs.push_str(&format!(
            "[Test] procedure {name}() var R: Record \"QR Row\"; C: Record \"QR Child\"; L: Query \"QR Rows\"; T: Query \"QR Trig\"; S: Query \"QR IdSum\"; O: OutStream; I: Integer; B: Codeunit \"QR Blob\"; begin {body} end;\n"
        ));
    }
    let src = format!(
        r#"{OBJECTS}
table 62850 "QR Blob Row" {{ fields {{ field(1; Id; Integer) {{ }} field(2; Data; Blob) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}
codeunit 62850 "QR Blob" {{ var X: Record "QR Blob Row"; procedure Out(var O: OutStream) begin X.Data.CreateOutStream(O); end; }}
table 62851 "QR Opener" {{ fields {{ field(1; Id; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }}
    procedure OpenIt(var P: Query "QR Rows") begin P.Open(); end; }}
codeunit 62812 T
{{
    Subtype = Test;
    var Q: Query "QR Rows"; Q2: Query "QR Rows"; A: array[2] of Query "QR Rows";
        [SecurityFiltering(SecurityFilter::Filtered)] D: Query "QR Rows";
        Opener: Record "QR Opener"; {globals} Rows: Text;

    local procedure Seed()
    var R: Record "QR Row"; C: Record "QR Child"; E: Record "QR Ext Row"; H: Record "QR Shared Row"; I: Integer;
    begin
        R.DeleteAll(); C.DeleteAll(); E.DeleteAll(); H.DeleteAll();
        for I := 1 to 3 do begin
            R.Id := I; R.Grp := 'A'; if I = 3 then R.Grp := 'B'; R.Grp20 := R.Grp; R.Amt := I; R.Num := I; R.Insert();
            C.Id := I; C.RowId := I; C.Insert();
            E.Id := I; E.Grp := R.Grp; E.Insert(); H.Id := I; H.Grp := R.Grp; H.Insert();
        end;
        Clear(Q);
        Rows := '';
    end;
    local procedure ReadAll() begin Rows := ''; while Q.Read() do Rows += Format(Q.Id) + ','; end;
    local procedure Check(Want: Text) begin if Rows <> Want then Error('rows %1', Rows); end;
    local procedure OpenIn(var P: Query "QR Rows") begin P.Open(); end;
    local procedure ByValue(P: Query "QR Rows") begin P.Open(); end;
    local procedure ByValueThenVar(P: Query "QR Rows") begin OpenIn(P); end;
    [TryFunction] local procedure TryFail() begin Error('stop'); end;
    [TryFunction] local procedure TryOpen() begin Q.Open(); end;
    {procs}
}}"#
    );
    let outcomes = outcomes_and_marks_in(&src, "T");
    let mut wrong = Vec::new();
    for (name, body, want) in cases {
        let (_, o, marks) = outcomes
            .iter()
            .find(|(n, ..)| n == name)
            .unwrap_or_else(|| panic!("no outcome for {name}"));
        let marked = marks.contains(&QueryReopenRowsLeft);
        let ok = match want {
            Want::Pass => *o == Outcome::Pass && !marked,
            Want::Probed => *o == Outcome::Pass && marked,
            Want::Saved => *o == Outcome::Pass && !marked && marks.contains(&QuerySaveEndsOpenRows),
            Want::Refused => matches!(o, Outcome::NotRun(why) if why.contains("already open and was read from")),
            Want::Trigger => matches!(o, Outcome::NotRun(why) if why.contains("opened again while rows were left")),
        };
        if !ok {
            wrong.push(format!("{name} ({body}) wants {want:?}, got {o:?}, marked: {marked}"));
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

#[test]
fn a_second_open_while_rows_are_left_starts_the_query_over() {
    let run = |name, body: String| (name, body, Want::Pass);
    let after = |name, tail: &str| (name, format!("{PRE} Q.Open(); {tail}"), Want::Pass);
    check(
        "NoType: Query \"QR NoType\"; Types: Query \"QR Types\";",
        &[
            after("Statement", ALL),
            run("ResultUsed", format!("{PRE} if not Q.Open() then Error('open'); {ALL}")),
            run("InATryFunction", format!("{PRE} if not TryOpen() then Error('open'); {ALL}")),
            run("ThroughAVarParameter", format!("{PRE} OpenIn(Q); {ALL}")),
            run("NoColumnRead", format!("Seed(); Q.Open(); Q.Read(); Q.Open(); {ALL}")),
            run("TwoRowsRead", format!("{PRE} Q.Read(); Q.Open(); {ALL}")),
            run(
                "LocalVariable",
                "Seed(); L.Open(); L.Read(); L.Open(); L.Read(); if L.Id <> 1 then Error('%1', L.Id);".into(),
            ),
            run("ReadOpenReadOpen", format!("{PRE} Q.Open(); Q.Read(); Q.Open(); {ALL}")),
            run("AfterAnEarlierRun", format!("Seed(); Q.Open(); ReadAll(); Q.Open(); Q.Read(); Q.Open(); {ALL}")),
            run("AfterAClose", format!("{PRE} Q.Close(); Q.Open(); Q.Read(); Q.Open(); {ALL}")),
            run("ACaughtTryErrorBeforeOpen", format!("Seed(); if TryFail() then; Q.Open(); Q.Read(); Q.Open(); {ALL}")),
            // Reads of the query's names and filters change nothing.
            run(
                "GettersBetween",
                format!("{PRE} Rows := Q.GetFilters() + Q.ColumnName(Id) + Format(Q.TopNumberOfRows()); Q.Open(); {ALL}"),
            ),
            // The filter is gone again before the first Open: the state is the one without a filter.
            run(
                "FilterSetAndRemoved",
                format!("Seed(); Q.SetRange(Grp, 'A'); Q.SetRange(Grp); Q.Open(); Q.Read(); Q.Open(); {ALL}"),
            ),
            after("ThirdOpen", &format!("Q.Open(); {ALL}")),
            after("ReadToTheEndThenOpen", &format!("ReadAll(); Q.Open(); {ALL}")),
            after("Close", "Q.Close(); ReadAll(); Check('');"),
            after("SetFilter", "Q.SetFilter(Grp, 'B'); Q.Open(); ReadAll(); Check('3,');"),
            after("SetRange", "Q.SetRange(Grp, 'B'); Q.Open(); ReadAll(); Check('3,');"),
            after("Cleared", &format!("Clear(Q); Q.Open(); {ALL}")),
            after("TopNumberOfRows", "Q.TopNumberOfRows(1); Q.Open(); ReadAll(); Check('1,');"),
            run(
                "OneInsert",
                format!("{PRE} R.Id := 4; R.Insert(); Q.Open(); ReadAll(); Check('1,2,3,4,');"),
            ),
            run(
                "OneInsertBeforeTheRowsRead",
                format!("{PRE} R.Id := -1; R.Insert(); Q.Open(); ReadAll(); Check('-1,1,2,3,');"),
            ),
            run(
                "QueryWithoutQueryType",
                "Seed(); NoType.Open(); NoType.Read(); NoType.Open(); NoType.Read(); if NoType.Id <> 1 then Error('%1', NoType.Id);".into(),
            ),
            run(
                "EveryMeasuredColumnType",
                "Seed(); Types.Open(); Types.Read(); Types.Open(); Types.Read(); if Types.Amt <> 1 then Error('%1', Types.Amt);".into(),
            ),
            run(
                "TriggerRunsAgain",
                "Seed(); T.Open(); T.Read(); T.Open(); if T.Count() <> 2 then Error('%1', T.Count()); T.Read(); if T.Id <> 1 then Error('%1', T.Id);".into(),
            ),
            run(
                "TriggerReadsATable",
                "Seed(); T.SetMode(8); T.Open(); T.Read(); T.Open(); T.Read(); if T.Id <> 1 then Error('%1', T.Id);".into(),
            ),
        ],
    );
}

/// The reporter's query: a filter set before the first Open, a Sum column beside the filtered column, results used.
#[test]
fn the_query_of_the_report_runs() {
    let body = "Seed(); S.SetFilter(IdFilter, '2|3'); if not S.Open() then Error('open 1'); if not S.Read() then Error('read 1'); \
                if not S.Open() then Error('open 2'); if not S.Read() then Error('read 2'); if S.Total <> 2 then Error('%1', S.Total);";
    check("", &[("Reported", body.into(), Want::Pass)]);
}

#[test]
fn a_second_open_with_one_probed_fact_starts_over_on_the_assumption() {
    let run = |name, body: &str| (name, body.to_string(), Want::Probed);
    let between = |name, what: &str, rows: &str| {
        let body = format!("{PRE} {what} Q.Open(); ReadAll(); Check('{rows}');");
        (name, body, Want::Probed)
    };
    let before = |name, what: &str, rows: &str| {
        let body = format!("Seed(); {what} Q.Open(); Q.Read(); Q.Open(); ReadAll(); Check('{rows}');");
        (name, body, Want::Probed)
    };
    let by = |name, what: &str| (name, format!("{PRE} {what} {ALL}"), Want::Probed);
    let one = |q: &str| format!("{q}.Read(); if {q}.Id <> 1 then Error('%1', {q}.Id);");
    let var = |name, q: &str, open: &str| {
        let body = format!("Seed(); {q}.Open(); {q}.Read(); {open} {}", one(q));
        (name, body, Want::Probed)
    };
    let all = "1,2,3,";
    check(
        "",
        &[
            between("LastRowRead", "Q.Read(); Q.Read();", all),
            between(
                "TwoInserts",
                "R.Id := 4; R.Insert(); R.Id := 5; R.Insert();",
                "1,2,3,4,5,",
            ),
            between("AModify", "R.Get(2); R.Amt := 9; R.Modify();", all),
            between("ADelete", "R.Get(2); R.Delete();", "1,3,"),
            between("ADeleteAll", "R.SetRange(Id, 2); R.DeleteAll();", "1,3,"),
            between("ARename", "R.Get(2); R.Rename(8);", "1,3,8,"),
            // A write before a further Read is seen too, not only one after the last Read.
            between("AModifyThenARead", "R.Get(2); R.Amt := 9; R.Modify(); Q.Read();", all),
            between("ADeleteThenARead", "R.Get(3); R.Delete(); Q.Read();", "1,2,"),
            between(
                "TwoInsertsThenARead",
                "R.Id := 4; R.Insert(); R.Id := 5; R.Insert(); Q.Read();",
                "1,2,3,4,5,",
            ),
            between(
                "AnInsertThenARead",
                "R.Id := 4; R.Insert(); Q.Read(); R.Id := 5; R.Insert();",
                "1,2,3,4,5,",
            ),
            between("OneInsertThenARead", "R.Id := 4; R.Insert(); Q.Read();", "1,2,3,4,"),
            between("ACaughtTryError", "if TryFail() then;", all),
            run(
                "ACaughtTryErrorBeforeTheFirstRead",
                &format!("Seed(); Q.Open(); if TryFail() then; Q.Read(); Q.Open(); {ALL}"),
            ),
            between("AWriteToAnotherTable", "C.Id := 9; C.Insert();", all),
            between("ACommit", "Commit();", all),
            between("AnInsertAndACommit", "R.Id := 4; R.Insert(); Commit();", "1,2,3,4,"),
            run(
                "ARollback",
                &format!("Seed(); Commit(); Q.Open(); Q.Read(); asserterror Error('x'); Q.Open(); {ALL}"),
            ),
            run(
                "ARollbackOfAnInsert",
                &format!(
                    "Seed(); Commit(); Q.Open(); Q.Read(); R.Id := 4; R.Insert(); asserterror Error('x'); Q.Open(); {ALL}"
                ),
            ),
            between("ACommitThenARead", "Commit(); Q.Read();", all),
            // A save that wrote nothing leaves the rows (corpus pull request 2777, "Query Save That Fails").
            between(
                "ASaveThatFails",
                "B.Out(O); if Q.SaveAsCsv(O, 0, '') then Error('saved');",
                all,
            ),
            between(
                "SecurityFilteringSet",
                "Q.SecurityFiltering(SecurityFilter::Filtered);",
                all,
            ),
            before("TopNumberOfRowsBefore", "Q.TopNumberOfRows(2);", "1,2,"),
            before(
                "SecurityFilteringBefore",
                "Q.SecurityFiltering(SecurityFilter::Filtered);",
                all,
            ),
            before("SetRangeOnAColumn", "Q.SetRange(Grp, 'A');", "1,2,"),
            before("SetFilterOnAColumn", "Q.SetFilter(Grp, 'A');", "1,2,"),
            run(
                "SetRangeOnAFilterElement",
                "Seed(); S.SetRange(IdFilter, 2, 3); S.Open(); S.Read(); S.Open(); S.Read(); if S.Id <> 2 then Error('%1', S.Id);",
            ),
            run(
                "PlaceholderFilterOnAFilterElement",
                "Seed(); S.SetFilter(IdFilter, '%1|%2', 2, 3); S.Open(); S.Read(); S.Open(); S.Read(); if S.Id <> 2 then Error('%1', S.Id);",
            ),
            var("AnInsertAndASum", "S", "R.Id := 4; R.Insert(); S.Open();"),
            var("AnArrayElement", "A[1]", "A[1].Open();"),
            var("AnArrayElementAsVar", "A[1]", "OpenIn(A[1]);"),
            by("ByValueParameter", "ByValue(Q);"),
            by("ByValueParameterAsVar", "ByValueThenVar(Q);"),
            by("AssignedVariable", "Q2 := Q; Q2.Open();"),
            by("AssignedFromVariable", "Q2 := Q; Q.Open();"),
            var("DeclaredSecurityFiltering", "D", "D.Open();"),
            var("DeclaredSecurityFilteringAsVar", "D", "OpenIn(D);"),
            by("OpenedInTableCode", "Opener.OpenIt(Q);"),
        ],
    );
}

#[test]
fn a_second_open_with_one_unmeasured_fact_refuses() {
    check(
        "",
        &[(
            "OpenedInItsOwnCode",
            "Seed(); T.Open(); T.Read(); T.Again();".into(),
            Want::Refused,
        )],
    );
}

/// A save that succeeds ends the rows and runs OnBeforeOpen, so the next `Open` is no second `Open` while rows are left, and
/// a filter the trigger sets in the save is none that it sets at one (corpus pull request 2777, "Query Save While Open").
#[test]
fn an_open_after_a_save_that_ended_the_rows_rests_on_the_save() {
    let save = |name, method: &str| {
        let body = format!("Seed(); Q.Open(); Q.Read(); B.Out(O); Q.{method}(O); Q.Open(); {ALL}");
        (name, body, Want::Saved)
    };
    let trigger = "Seed(); T.SetMode(1); T.Open(); T.Read(); B.Out(O); T.SaveAsCsv(O); T.Open(); T.Read(); if T.Id <> 2 then Error('%1', T.Id);";
    check(
        "",
        &[
            save("Xml", "SaveAsXml"),
            save("Json", "SaveAsJson"),
            save("Csv", "SaveAsCsv"),
            ("ATriggerThatSetsAFilter", trigger.into(), Want::Saved),
        ],
    );
}

#[test]
fn an_on_before_open_that_does_more_refuses_at_the_second_open() {
    let modes = [
        ("Reads", 2),
        ("ReadsAColumn", 3),
        ("Raises", 4),
        ("Writes", 5),
        ("Commits", 6),
        ("ReadsTheFilters", 7),
        ("ReadsTheRowLimit", 12),
        ("CatchesAnError", 13),
        ("CatchesTheErrorOfARowLimit", 14),
    ];
    let cases: Vec<_> = modes
        .iter()
        .map(|(name, mode)| {
            let body = format!("Seed(); T.SetMode({mode}); T.Open(); T.Read(); T.Open();");
            (*name, body, Want::Trigger)
        })
        .collect();
    check("", &cases);
    let body = "Seed(); T.SetMode(1); T.Open(); T.Read(); T.Open(); T.Read(); if T.Id <> 2 then Error('%1', T.Id);";
    let clears = "Seed(); T.SetMode(9); T.SetRange(Id, 2); T.Open(); T.Read(); T.Open(); T.Read(); if T.Id <> 1 then Error('%1', T.Id);";
    let text = "Seed(); T.SetMode(10); T.Open(); T.Read(); T.Open(); T.Read(); if T.Id <> 2 then Error('%1', T.Id);";
    let limit = "Seed(); T.SetMode(11); T.Open(); T.Read(); T.Open(); T.Read(); if T.Id <> 1 then Error('%1', T.Id); if T.Read() then Error('limit');";
    let cases = [
        ("SetsAFilter", body),
        ("ClearsAFilter", clears),
        ("SetsATextFilter", text),
        ("SetsTheRowLimit", limit),
    ];
    check("", &cases.map(|(name, body)| (name, body.to_string(), Want::Probed)));
}

#[test]
fn a_query_object_with_one_other_fact_runs_on_the_assumption_or_refuses() {
    let unmeasured = ["InnerRoot"];
    let variants = [
        ("Filt", "QR Filt"),
        ("Top", "QR Top"),
        ("Order", "QR Order"),
        ("Flow", "QR Flow"),
        ("Join", "QR Join"),
        ("SumDecimal", "QR Sum"),
        ("Count", "QR Count"),
        ("Max", "QR Max"),
        ("TwoGroups", "QR TwoGroups"),
        ("ColFilter", "QR ColFilter"),
        ("ElFilter", "QR ElFilter"),
        ("ReadState", "QR ReadState"),
        ("Caption", "QR Caption"),
        ("ColCaption", "QR ColCaption"),
        ("ColDescr", "QR ColDescr"),
        ("Reverse", "QR Reverse"),
        ("InnerRoot", "QR InnerRoot"),
        ("Day", "QR Day"),
        ("Ext", "QR Ext"),
        ("Shared", "QR Shared"),
    ];
    let globals: String = variants.iter().map(|(v, q)| format!("V{v}: Query \"{q}\"; ")).collect();
    let names: Vec<String> = variants.iter().map(|(v, _)| format!("Query{v}")).collect();
    let cases: Vec<_> = (variants.iter().zip(&names))
        .map(|((v, _), name)| {
            let again = format!("V{v}.Open(); V{v}.Read(); if V{v}.Id <> I then Error('%1', V{v}.Id);");
            let body = format!("Seed(); V{v}.Open(); V{v}.Read(); I := V{v}.Id; {again}");
            let want = if unmeasured.contains(v) {
                Want::Refused
            } else {
                Want::Probed
            };
            (name.as_str(), body, want)
        })
        .collect();
    check(&globals, &cases);
}

/// The global keeps its open query into the next test of the codeunit: another test method opened it.
#[test]
fn the_next_test_opens_the_query_again_on_the_assumption() {
    check(
        "",
        &[
            ("EndsWithRowsLeft", PRE.into(), Want::Pass),
            ("NextTest", format!("Q.Open(); {ALL}"), Want::Probed),
        ],
    );
}

/// A page background task's codeunit reads by rules of its own (al-vm `query_cache`): its second Open is a probed cell.
#[test]
fn a_page_background_task_opens_the_query_again_on_the_assumption() {
    let src = format!(
        r#"{OBJECTS}
page 62852 "QR Card" {{ PageType = Card; SourceTable = "QR Row"; layout {{ area(Content) {{ field(Id; Rec.Id) {{ }} }} }} }}
codeunit 62853 "QR Worker"
{{
    trigger OnRun()
    var Q: Query "QR Rows"; Result: Dictionary of [Text, Text];
    begin
        Q.Open(); Q.Read();
        if Page.GetBackgroundParameters().ContainsKey('again') then begin Q.Read(); Q.Open(); Q.Read(); end;
        Result.Add('id', Format(Q.Id));
        Page.SetBackgroundTaskResult(Result);
    end;
}}
codeunit 62812 T
{{
    Subtype = Test;
    local procedure Run(Key: Text)
    var R: Record "QR Row"; Card: TestPage "QR Card"; Parameters: Dictionary of [Text, Text]; Results: Dictionary of [Text, Text];
    begin
        if R.IsEmpty() then begin R.Id := 1; R.Insert(); R.Id := 2; R.Insert(); Commit(); end;
        Parameters.Add(Key, '');
        Card.OpenView();
        Results := Card.RunPageBackgroundTask(Codeunit::"QR Worker", Parameters, true);
        if Results.Get('id') <> '1' then Error('%1', Results.Get('id'));
    end;
    [Test] procedure Once() begin Run('once'); end;
    [Test] procedure Again() begin Run('again'); end;
}}"#
    );
    let outcomes = outcomes_and_marks_in(&src, "T");
    for (name, on_the_assumption) in [("Once", false), ("Again", true)] {
        let (_, o, marks) = outcomes.iter().find(|(n, ..)| n == name).expect(name);
        assert_eq!(*o, Outcome::Pass, "{name}");
        assert_eq!(marks.contains(&QueryReopenRowsLeft), on_the_assumption, "{name}");
    }
}
