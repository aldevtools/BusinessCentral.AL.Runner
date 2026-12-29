//! Which rows the joins of a query read (al-vm `query_join`): a child row the ColumnFilter rejects is not read, so a Time in it
//! that rounded past the day refuses nothing; and which rows a right outer join returns as unlinked.

use al_testkit::{refusal, run, text};

const SRC: &str = r#"
table 69970 "TF Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Tm; Time) { }
        field(3; Note; Text[30]) { }
        field(4; Df; DateFormula) { }
        field(5; At; DateTime) { }
    }
    keys { key(PK; Id) { } key(TmKey; Tm) { } }
}
table 69971 "TF Parent"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Tm; Time) { }
        field(4; Df; DateFormula) { }
        field(5; At; DateTime) { }
    }
    keys { key(PK; Id) { } }
}
query 69970 "TF Blank Note"
{
    OrderBy = ascending(Pid);
    elements { dataitem(P; "TF Parent") { column(Pid; Id) { } dataitem(R; "TF Row") {
        DataItemLink = Id = P.Id; SqlJoinType = LeftOuterJoin;
        filter(NoteF; Note) { ColumnFilter = NoteF = const(''); } column(Rid; Id) { } } } }
}
query 69971 "TF Right By Note"
{
    elements { dataitem(P; "TF Parent") { column(Pid; Id) { } dataitem(R; "TF Row") {
        DataItemLink = Note = P.Note; SqlJoinType = RightOuterJoin;
        column(Rid; Id) { } } } }
}
query 69972 "TF Full Then Note"
{
    OrderBy = ascending(Pid);
    elements { dataitem(P; "TF Parent") { column(Pid; Id) { } dataitem(R; "TF Row") {
        DataItemLink = Id = P.Id; SqlJoinType = FullOuterJoin;
        column(Rid; Id) { } dataitem(S; "TF Parent") {
            DataItemLink = Df = R.Df; SqlJoinType = LeftOuterJoin;
            column(Sid; Id) { } } } } }
}
query 69973 "TF Full On DateTime"
{
    elements { dataitem(P; "TF Parent") { column(Pid; Id) { } dataitem(R; "TF Row") {
        DataItemLink = Id = P.Id; SqlJoinType = LeftOuterJoin;
        filter(NoteF; Note) { ColumnFilter = NoteF = const(''); } column(Rid; Id) { }
        dataitem(S; "TF Row") {
            DataItemLink = At = R.At; SqlJoinType = FullOuterJoin;
            column(Sid; Id) { } dataitem(T; "TF Parent") {
                DataItemLink = Id = S.Id; SqlJoinType = LeftOuterJoin;
                column(Tid; Id) { } } } } } }
}
query 69974 "TF Skip By DateTime"
{
    elements { dataitem(P; "TF Parent") { column(Pid; Id) { } dataitem(R; "TF Row") {
        DataItemLink = Id = P.Id; SqlJoinType = LeftOuterJoin;
        column(Rid; Id) { } dataitem(S; "TF Parent") {
            DataItemLink = At = P.At; SqlJoinType = LeftOuterJoin;
            column(Sid; Id) { } } } } }
}
query 69975 "TF Skip Missing And Present"
{
    OrderBy = ascending(Pid);
    elements { dataitem(P; "TF Parent") { column(Pid; Id) { } dataitem(R; "TF Row") {
        DataItemLink = Id = P.Id; SqlJoinType = LeftOuterJoin;
        filter(NoteF; Note) { ColumnFilter = NoteF = const(''); } column(Rid; Id) { }
        dataitem(S; "TF Row") {
            DataItemLink = Note = P.Note; SqlJoinType = LeftOuterJoin;
            column(Sid; Id) { } dataitem(T; "TF Parent") {
                DataItemLink = Id = P.Id; SqlJoinType = LeftOuterJoin;
                column(Tid; Id) { } } } } } }
}
query 69976 "TF Skip Below Matching Child"
{
    OrderBy = ascending(Pid);
    elements { dataitem(P; "TF Parent") { column(Pid; Id) { } dataitem(R; "TF Row") {
        DataItemLink = Id = P.Id; SqlJoinType = LeftOuterJoin;
        filter(NoteF; Note) { ColumnFilter = NoteF = const(''); } column(Rid; Id) { }
        dataitem(S; "TF Row") {
            DataItemLink = Note = R.Note; SqlJoinType = LeftOuterJoin;
            column(Sid; Id) { } dataitem(T; "TF Parent") {
                DataItemLink = Id = P.Id; SqlJoinType = LeftOuterJoin;
                column(Tid; Id) { } } } } } }
}
codeunit 69970 "TF Test"
{
    local procedure Skip() Out: Text
    var Q: Query "TF Skip Missing And Present";
    begin
        Q.Open();
        while Q.Read() do
            Out += StrSubstNo('%1:%2:%3:%4 ', Q.Pid, Q.Rid, Q.Sid, Q.Tid);
    end;

    local procedure SkipBelowChild() Out: Text
    var Q: Query "TF Skip Below Matching Child";
    begin
        Q.Open();
        while Q.Read() do
            Out += StrSubstNo('%1:%2:%3:%4 ', Q.Pid, Q.Rid, Q.Sid, Q.Tid);
    end;

    procedure SkipPastPresentChild(): Text
    begin
        AddParent(1, 'abc'); Add(11, 0T, 'abc');
        exit(Skip());
    end;

    procedure SkipPastTwoMissing(): Text
    begin
        AddParent(1, 'abc'); AddParent(2, 'abc'); Add(2, 0T, '');
        AddParent(3, 'none');
        Add(11, 0T, 'abc');
        exit(Skip());
    end;

    procedure SkipBelowDefaultChild(): Text
    begin
        AddParent(1, ''); Add(9, 0T, '');
        exit(SkipBelowChild());
    end;

    procedure SkipBelowNoDefaultChild(): Text
    begin
        AddParent(1, '');
        exit(SkipBelowChild());
    end;

    procedure FullJoinInTheMiddle() Out: Text
    var Q: Query "TF Full On DateTime";
    begin
        AddParent(1, '');
        Q.Open();
        while Q.Read() do
            Out += StrSubstNo('%1:%2:%3:%4 ', Q.Pid, Q.Rid, Q.Sid, Q.Tid);
    end;

    procedure SkipByDateTime() Out: Text
    var Q: Query "TF Skip By DateTime";
    begin
        AddParent(1, '');
        Q.Open();
        while Q.Read() do
            Out += StrSubstNo('%1:%2:%3 ', Q.Pid, Q.Rid, Q.Sid);
    end;

    local procedure ByFull() Out: Text
    var Q: Query "TF Full Then Note";
    begin
        Q.Open();
        while Q.Read() do
            Out += StrSubstNo('%1:%2:%3 ', Q.Pid, Q.Rid, Q.Sid);
    end;

    procedure LinkFromMissingRow(): Text
    begin
        AddParent(1, '');
        exit(ByFull());
    end;

    procedure LinkFromMissingRowWithoutDefaultRow(): Text
    begin
        AddParentAt(1, 120000T);
        exit(ByFull());
    end;

    local procedure AddParentAt(Id: Integer; Tm: Time)
    var P: Record "TF Parent";
    begin
        P.Id := Id; P.Tm := Tm; Evaluate(P.Df, '<1D>'); P.Insert();
    end;

    local procedure Add(Id: Integer; Tm: Time; Note: Text[30])
    var R: Record "TF Row";
    begin
        R.Id := Id; R.Tm := Tm; R.Note := Note; R.Insert();
    end;

    local procedure AddParent(Id: Integer; Note: Text[30])
    var P: Record "TF Parent";
    begin
        P.Id := Id; P.Note := Note; P.Insert();
    end;

    local procedure ByNote() Out: Text
    var Q: Query "TF Blank Note";
    begin
        AddParent(1, ''); AddParent(2, ''); AddParent(3, '');
        Q.Open();
        while Q.Read() do
            Out += StrSubstNo('%1:%2 ', Q.Pid, Q.Rid);
    end;

    procedure OrdinaryTimes(): Text
    begin
        Add(2, 120000T, ''); Add(3, 120000T, 'X');
        exit(ByNote());
    end;

    procedure RolledTimeOnTheRejectedChild(): Text
    begin
        Add(2, 120000T, ''); Add(3, 235959.999T, 'X');
        exit(ByNote());
    end;

    procedure RolledTimeOnThePassingChild(): Text
    begin
        Add(2, 235959.999T, ''); Add(3, 120000T, 'X');
        exit(ByNote());
    end;

    procedure RightByNote() Out: Text
    var Q: Query "TF Right By Note";
    begin
        AddParent(1, 'abc'); AddParent(2, 'ABC'); AddParent(3, '');
        Add(11, 0T, 'abc'); Add(12, 0T, 'ABC'); Add(13, 0T, 'Abc'); Add(14, 0T, ''); Add(15, 0T, 'abc ');
        Q.Open();
        while Q.Read() do
            Out += StrSubstNo('%1:%2 ', Q.Pid, Q.Rid);
    end;
}
"#;

/// Parent 1 has no child, the child of 2 passes, the child of 3 fails the filter.
#[test]
fn a_rolled_time_in_a_child_the_filter_rejects_is_not_read() {
    assert_eq!(text(run(SRC, "OrdinaryTimes")), "1:0 2:2 ");
    assert_eq!(text(run(SRC, "RolledTimeOnTheRejectedChild")), "1:0 2:2 ");
}

#[test]
fn a_rolled_time_in_a_child_that_passes_refuses() {
    assert_eq!(
        refusal(run(SRC, "RolledTimeOnThePassingChild")),
        "a query over a Time stored as 23:59:59.999 (not probed)"
    );
}

/// Parent 1 has no child, so the third dataitem links from a missing row. A DateFormula link there is not measured: it
/// refuses when a row holds the default value, and only then.
#[test]
fn a_link_from_a_missing_row_refuses_when_a_row_holds_the_default() {
    assert_eq!(
        refusal(run(SRC, "LinkFromMissingRow")),
        "a link that reads a dataitem without a row, where a row holds the default value (not measured)"
    );
    assert_eq!(text(run(SRC, "LinkFromMissingRowWithoutDefaultRow")), "1:0:0 ");
}

/// A full outer join in the middle: the childless parent keeps its row under the child's blank filter, and the DateTime link
/// below it compares the default
/// (corpus-pr3045:"LT SK Tests"/FullJoinBelowMissingChild_DateTime).
#[test]
fn a_full_join_on_a_datetime_below_a_filtered_join_keeps_the_childless_parent() {
    assert_eq!(text(run(SRC, "FullJoinInTheMiddle")), "1:0:0:0 ");
}

/// A link that skips the missing child reads the parent's DateTime
/// (corpus-pr3045:"LT SK Tests"/SkipAndChildLink_DateTime).
#[test]
fn a_datetime_link_past_a_missing_child_reads_the_parent() {
    assert_eq!(text(run(SRC, "SkipByDateTime")), "1:0:1 ");
}

/// The unlinked rows are found by comparing values: the case counts, trailing blanks do not
/// (corpus-pr3045:"LT OL Link Tests"/MissingLink_Text_ComparesDefault_TrailingBlanksIgnored).
#[test]
fn a_right_join_keeps_which_text_rows_count_as_unlinked() {
    assert_eq!(text(run(SRC, "RightByNote")), "0:13 1:11 1:15 2:12 3:14 ");
}

/// A link that passes over the missing child and a child with a row counts only the missing one: the steps of
/// corpus-pr3045:"LT SK Tests"/SkipLink_Code, then an ordinary link further out (assumption
/// `query-outer-join-column-filter`).
#[test]
fn a_link_past_a_missing_and_a_present_child_leaves_the_join_outer() {
    assert_eq!(text(run(SRC, "SkipPastPresentChild")), "1:0:11:1 ");
    assert_eq!(text(run(SRC, "SkipBelowDefaultChild")), "1:0:9:1 ");
}

/// Where the rows read make a link pass over two missing dataitems (not measured), the query keeps the inner join for
/// every parent.
#[test]
fn a_link_past_two_missing_children_keeps_the_inner_join() {
    assert_eq!(text(run(SRC, "SkipPastTwoMissing")), "2:2:11:2 ");
    assert_eq!(text(run(SRC, "SkipBelowNoDefaultChild")), "");
}
