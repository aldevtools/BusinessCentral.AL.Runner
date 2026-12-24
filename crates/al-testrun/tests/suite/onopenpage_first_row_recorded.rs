//! Which assumption a List or ListPart left on the first row with a changed count over the counted table's first key field
//! records (al-runner issue 11156): the recorded id, which the corpus cannot observe.

use al_builtins::assumptions::Assumption;
use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};

const SOURCE: &str = r#"
table 72900 "FR Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
        field(3; Lines; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("FR Other" where("Row No." = field("No.")));
        }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 72901 "FR Other"
{
    fields
    {
        field(1; "Row No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
    }
    keys { key(PK; "Row No.", "Line No.") { Clustered = true; } }
}

page 72902 "FR Part"
{
    PageType = ListPart;
    SourceTable = "FR Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'R1';
        Rec.Insert();
        Rec."No." := 'R2';
        Rec.Insert();
        Rec.FindFirst();
        Rec.CalcFields(Lines);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 72903 "FR Calculated"
{
    PageType = List;
    SourceTable = "FR Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'R1';
        Rec.Insert();
        Rec."No." := 'R2';
        Rec.Insert();
        Rec.FindFirst();
        Rec.CalcFields(Lines);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        if Which = '=>' then
            exit(Rec.FindSet());
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 72904 "FR Assigned"
{
    PageType = List;
    SourceTable = "FR Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'R1';
        Rec.Insert();
        Rec."No." := 'R2';
        Rec.Insert();
        Rec.FindFirst();
        Rec.Lines := 7;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        if Which = '=>' then
            exit(Rec.FindSet());
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 72905 "FR Assigned Plain"
{
    PageType = List;
    SourceTable = "FR Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'R1';
        Rec.Insert();
        Rec."No." := 'R2';
        Rec.Insert();
        Rec.FindFirst();
        Rec.Lines := 7;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 72906 "FR Host"
{
    PageType = Card;
    SourceTable = "FR Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(HostNoCtl; Rec."No.") { }
            part(Lines; "FR Part") { }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;
}

codeunit 72907 "FR Tests"
{
    Subtype = Test;

    local procedure CountOneRow()
    var
        Other: Record "FR Other";
    begin
        Other.DeleteAll();
        Other."Row No." := 'R1';
        Other."Line No." := 1;
        Other.Insert();
    end;

    [Test]
    procedure PartPlain()
    var
        P: TestPage "FR Host";
    begin
        CountOneRow();
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure ListCalculatedFindSet()
    var
        P: TestPage "FR Calculated";
    begin
        CountOneRow();
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure ListAssignedFindSet()
    var
        P: TestPage "FR Assigned";
    begin
        CountOneRow();
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure ListAssignedPlain()
    var
        P: TestPage "FR Assigned Plain";
    begin
        CountOneRow();
        P.OpenView();
        P.Close();
    end;
}

codeunit 72908 "FR Log"
{
    SingleInstance = true;
    var
        Entries: Text;

    procedure Clear() begin Entries := ''; end;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Dump(): Text begin exit(Entries); end;
}

page 72909 "FR Count Control"
{
    PageType = List;
    SourceTable = "FR Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
                field(LinesCtl; Rec.Lines) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'R1';
        Rec.Insert();
        Rec."No." := 'R2';
        Rec.Insert();
        Rec.FindFirst();
        Rec.CalcFields(Lines);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(true);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "FR Log";
    begin
        Log.Add(Rec."No." + '=' + Format(Rec.Lines));
    end;
}

page 72911 "FR Count Expression"
{
    PageType = List;
    SourceTable = "FR Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
                field(LinesCtl; Format(Rec.Lines)) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'R1';
        Rec.Insert();
        Rec."No." := 'R2';
        Rec.Insert();
        Rec.FindFirst();
        Rec.CalcFields(Lines);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(true);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "FR Log";
    begin
        Log.Add(Rec."No." + '=' + Format(Rec.Lines));
    end;
}

codeunit 72910 "FR Control Tests"
{
    Subtype = Test;

    [Test]
    procedure ControlShowsTheCount()
    var
        Other: Record "FR Other";
        Log: Codeunit "FR Log";
        P: TestPage "FR Count Control";
    begin
        Other.DeleteAll();
        Other."Row No." := 'R1';
        Other."Line No." := 1;
        Other.Insert();
        Log.Clear();
        P.OpenView();
        P.Close();
        if StrPos(Log.Dump(), 'R1=0') <> 0 then
            Error('log %1', Log.Dump());
    end;

    [Test]
    procedure ExpressionShowsTheCount()
    var
        Other: Record "FR Other";
        Log: Codeunit "FR Log";
        P: TestPage "FR Count Expression";
    begin
        Other.DeleteAll();
        Other."Row No." := 'R1';
        Other."Line No." := 1;
        Other.Insert();
        Log.Clear();
        P.OpenView();
        P.Close();
        if StrPos(Log.Dump(), 'R1=0') = 0 then
            Error('log %1', Log.Dump());
    end;
}
page 72912 "FR Stored Flow Control"
{
    PageType = List;
    SourceTable = "FR Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
                field(LinesCtl; Rec.Lines) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'R1';
        Rec.Insert();
        Rec."No." := 'R2';
        Rec.Insert();
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 72913 "FR Stored Expression"
{
    PageType = List;
    SourceTable = "FR Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
                field(NameCtl; Format(Rec.Name)) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'R1';
        Rec.Insert();
        Rec."No." := 'R2';
        Rec.Insert();
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

page 72915 "FR Stored No Flow"
{
    PageType = List;
    SourceTable = "FR Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { }
                field(NameCtl; Rec.Name) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'R1';
        Rec.Insert();
        Rec."No." := 'R2';
        Rec.Insert();
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        if Which = '=>' then
            exit(false);
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    begin
    end;
}

codeunit 72914 "FR Stored Tests"
{
    Subtype = Test;

    [Test]
    procedure StoredFlowControl()
    var
        P: TestPage "FR Stored Flow Control";
    begin
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure StoredExpressionControl()
    var
        P: TestPage "FR Stored Expression";
    begin
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure StoredStoredControl()
    var
        P: TestPage "FR Stored No Flow";
    begin
        P.OpenView();
        P.Close();
    end;
}
"#;

/// Whether each test of `SOURCE` passed, and recorded the first-row rule's and the other answers' assumption.
fn recorded(tests: &[&str]) -> Vec<(bool, bool, bool)> {
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), SOURCE.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    );
    tests
        .iter()
        .map(|test| {
            let r = rt
                .results()
                .iter()
                .find(|t| t.test == *test)
                .unwrap_or_else(|| panic!("no result for {test}"));
            (
                matches!(r.outcome, Outcome::Pass),
                r.assumptions.contains(&Assumption::OnopenpageFirstRowFindForward),
                r.assumptions.contains(&Assumption::OnopenpageFirstRowOtherAnswers),
            )
        })
        .collect()
}

/// A plain body on the only ListPart over a calculated count: only corpus PR 2630 measures it. An assigned count with an
/// answer 2249 does not measure keeps `=><`; with the plain body it stays on the first-row rule alone.
#[test]
fn a_changed_count_records_what_measured_it() {
    assert_eq!(
        recorded(&[
            "PartPlain",
            "ListCalculatedFindSet",
            "ListAssignedFindSet",
            "ListAssignedPlain",
        ]),
        [
            (true, true, true),
            (true, true, true),
            (true, false, false),
            (true, true, false),
        ]
    );
}

/// A count a control shows with true and no find at `=>`: only corpus PR 2666 measures it.
#[test]
fn a_count_a_control_shows_records_the_other_answers() {
    assert_eq!(
        recorded(&["ControlShowsTheCount", "ExpressionShowsTheCount"]),
        [(true, true, true), (true, true, true)]
    );
}

/// Over an exact row, a control that may show a FlowField OnOpenPage did not calculate has no cell with the other answers:
/// such a page keeps `=><`. A control on a stored field does not.
#[test]
fn a_control_that_may_show_a_flow_field_keeps_the_old_ask() {
    assert_eq!(
        recorded(&["StoredFlowControl", "StoredExpressionControl", "StoredStoredControl"]),
        [(true, false, false), (true, false, false), (true, true, true)]
    );
}
