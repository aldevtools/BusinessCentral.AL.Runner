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
            DataItemLink = Tm = R.Tm; SqlJoinType = LeftOuterJoin;
            column(Sid; Id) { } } } } }
}
codeunit 69970 "TF Test"
{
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
        P.Id := Id; P.Tm := Tm; P.Insert();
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

/// Parent 1 has no child, so the third dataitem links from a missing row. A Time link there is not measured: it refuses when
/// a row holds the default value, and only then.
#[test]
fn a_link_from_a_missing_row_refuses_when_a_row_holds_the_default() {
    assert_eq!(
        refusal(run(SRC, "LinkFromMissingRow")),
        "a link that reads a dataitem without a row, where a row holds the default value (not measured)"
    );
    assert_eq!(text(run(SRC, "LinkFromMissingRowWithoutDefaultRow")), "1:0:0 ");
}

/// The unlinked rows are found by comparing values: the case counts, trailing blanks do not
/// (corpus-pr3045:"LT OL Link Tests"/MissingLink_Text_ComparesDefault_TrailingBlanksIgnored).
#[test]
fn a_right_join_keeps_which_text_rows_count_as_unlinked() {
    assert_eq!(text(run(SRC, "RightByNote")), "0:13 1:11 1:15 2:12 3:14 ");
}
