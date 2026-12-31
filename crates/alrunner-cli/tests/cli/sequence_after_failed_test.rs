//! What the later tests of a codeunit read from a number sequence under `--isolation test` after a test that failed, after a report
//! with steps of its own, and after a row written under TransactionModel::AutoRollback (al-vm
//! `storage_checkpoint/runner_rollback.rs` `Stretch::forms`, issue 10628; corpus PRs 3105 and 3133). No number is undone.
//! Each cell is a codeunit, as in `sequence_beside_steps.rs`: `before`, `draws`, `between`, then the read, which
//! checks the value: one number (100) was taken before the run.

use super::*;

struct Cell {
    name: &'static str,
    before: &'static str,
    draws: &'static str,
    between: &'static str,
    /// The test that runs under TransactionModel::AutoRollback, if any.
    rollback: &'static str,
    last: u32,
    /// The assumption of the form the read passes through, or a part of the refusal's text.
    read_is: Result<&'static str, &'static str>,
}

const FAILED: Result<&str, &str> = Ok("runner-function-failed-test");
const STEPS: Result<&str, &str> = Ok("runner-function-report-steps");
const ROW: Result<&str, &str> = Ok("runner-function-auto-rollback-row");
/// A sequence a run or a trapped error serves: no mark of a form ([`FORMS`]) beside it.
const RUN: Result<&str, &str> = Ok("runner-function-codeunit-run");
const TRAP: Result<&str, &str> = Ok("runner-function-trapped-error");
const FORMS: [Result<&str, &str>; 3] = [FAILED, STEPS, ROW];
const PAGE: Result<&str, &str> = Err("has a page or TestPage operation");
const MODEL: Result<&str, &str> = Err("no cell has a step under a TransactionModel other than AutoCommit");

const fn cell(name: &'static str, draws: &'static str, last: u32, read_is: Result<&'static str, &'static str>) -> Cell {
    Cell {
        name,
        before: "",
        draws,
        between: "",
        rollback: "",
        last,
        read_is,
    }
}

const fn before(before: &'static str, cell: Cell) -> Cell {
    Cell { before, ..cell }
}

const fn between(between: &'static str, cell: Cell) -> Cell {
    Cell { between, ..cell }
}

const CELLS: &[Cell] = &[
    // The drawing test fails itself.
    cell("Next Fails", "NEXT FAIL", 101, FAILED),
    cell("Commits Fail", "Commit(); NEXT Commit(); NEXT FAIL", 102, FAILED),
    cell("Range Fails", "RANGE FAIL", 103, FAILED),
    cell("Rows Fail", "ROW NEXT ROW FAIL", 101, FAILED),
    // A test before it fails, without and with a row.
    before("FAIL", cell("After Failed", "Commit(); NEXT", 101, FAILED)),
    before("ROW FAIL", cell("After Failed Row", "Commit(); NEXT", 101, FAILED)),
    // Both, in both orders, and twice.
    before("RANGE FAIL", cell("Failed Draw Then Draw", "RANGE", 106, FAILED)),
    before("RANGE", cell("Draw Then Failed Draw", "RANGE FAIL", 106, FAILED)),
    before("RANGE FAIL", cell("Two Failed Draws", "RANGE FAIL", 106, FAILED)),
    // A test between the draws and the read fails and never touches the sequence.
    between("FAIL", cell("Failed Between", "RANGE", 103, FAILED)),
    between("ROW FAIL", cell("Failed Row Between", "RANGE", 103, FAILED)),
    // A failed test with a run that did nothing.
    cell(
        "Run Then Fails",
        "Commit(); Codeunit.Run(Codeunit::\"SF Ends Well\"); NEXT FAIL",
        101,
        FAILED,
    ),
    // A run that wrote rows: before the draws, with and without a Commit() after it, and beside them.
    before(
        "ROW Codeunit.Run(Codeunit::\"SF Writes\"); FAIL",
        cell("After Failed Run", "Commit(); NEXT", 101, FAILED),
    ),
    before(
        "ROW Codeunit.Run(Codeunit::\"SF Writes\"); FAIL",
        cell("After Failed Run No Commit", "RANGE NEXT ROW", 104, FAILED),
    ),
    cell(
        "Row Run Range Fail",
        "ROW Codeunit.Run(Codeunit::\"SF Writes\"); RANGE FAIL",
        103,
        FAILED,
    ),
    cell(
        "Commit Run Range Fail",
        "Commit(); Codeunit.Run(Codeunit::\"SF Writes\"); RANGE FAIL",
        103,
        FAILED,
    ),
    cell(
        "Range Run Fail",
        "RANGE Codeunit.Run(Codeunit::\"SF Writes\"); FAIL",
        103,
        FAILED,
    ),
    cell(
        "Guarded Run Range Fail",
        "if not Codeunit.Run(Codeunit::\"SF Writes\") then Error('the run failed'); RANGE FAIL",
        103,
        FAILED,
    ),
    // Two runs, a run that writes nothing, and a Commit(), a draw, a run or an error inside the run.
    cell(
        "Two Runs Fail",
        "RANGE Codeunit.Run(Codeunit::\"SF Writes\"); Codeunit.Run(Codeunit::\"SF Writes\"); FAIL",
        103,
        FAILED,
    ),
    cell(
        "Empty Run Fails",
        "RANGE Codeunit.Run(Codeunit::\"SF Ends Well\"); FAIL",
        103,
        FAILED,
    ),
    cell(
        "Run Commits Fails",
        "RANGE Codeunit.Run(Codeunit::\"SF Writes And Commits\"); FAIL",
        103,
        FAILED,
    ),
    cell(
        "Run Draws Fails",
        "RANGE Codeunit.Run(Codeunit::\"SF Draws\"); FAIL",
        104,
        FAILED,
    ),
    cell(
        "Run Runs Fails",
        "RANGE Codeunit.Run(Codeunit::\"SF Runs Writes\"); FAIL",
        103,
        FAILED,
    ),
    cell(
        "Run Itself Fails",
        "RANGE Codeunit.Run(Codeunit::\"SF Writes And Fails\"); FAIL",
        103,
        FAILED,
    ),
    cell(
        "Trap Then Fails",
        "RANGE asserterror Error('trapped'); FAIL",
        103,
        FAILED,
    ),
    cell(
        "Report Then Fails",
        "RANGE Report.Run(Report::\"SF Quiet\", false); FAIL",
        103,
        FAILED,
    ),
    cell("Save Then Fails", "RANGE Steps.SaveQuiet(); FAIL", 103, FAILED),
    // A row, a draw in the asserterror, a second one, no draw, another call, a report that draws.
    cell(
        "Row Trap Fails",
        "ROW RANGE asserterror Error('trapped'); FAIL",
        103,
        FAILED,
    ),
    cell(
        "Trapped Draw Fails",
        "RANGE asserterror Steps.DrawThenFail(); FAIL",
        104,
        FAILED,
    ),
    cell(
        "Two Traps Fail",
        "RANGE asserterror Error('one'); asserterror Error('two'); FAIL",
        103,
        FAILED,
    ),
    before(
        "asserterror Error('trapped'); FAIL",
        cell("After Failed Trap", "RANGE", 103, FAILED),
    ),
    cell(
        "Modal Then Fails",
        "RANGE Report.RunModal(Report::\"SF Quiet\", false); FAIL",
        103,
        FAILED,
    ),
    cell(
        "Drawing Report Fails",
        "RANGE Report.Run(Report::\"SF Draws\", false); FAIL",
        104,
        FAILED,
    ),
    before(
        "Report.Run(Report::\"SF Quiet\", false); FAIL",
        cell("After Failed Report", "RANGE", 103, FAILED),
    ),
    // Steps inside a report: a Commit(), a run, a guarded run, two trapped errors, another report. The test takes a Range: `next_kept`
    // already serves some of these after Nexts alone.
    cell(
        "Report Commits",
        "RANGE Report.Run(Report::\"SF Commits\", false);",
        104,
        STEPS,
    ),
    cell(
        "Report Runs",
        "RANGE Report.Run(Report::\"SF Runs\", false);",
        105,
        STEPS,
    ),
    cell(
        "Report Runs Guarded",
        "RANGE Report.Run(Report::\"SF Runs Guarded\", false);",
        105,
        STEPS,
    ),
    cell(
        "Report Failed Run",
        "RANGE Report.Run(Report::\"SF Failed Run\", false);",
        105,
        STEPS,
    ),
    cell(
        "Report Trap",
        "RANGE Report.Run(Report::\"SF Trap\", false);",
        105,
        STEPS,
    ),
    cell(
        "Report Inner",
        "RANGE Report.Run(Report::\"SF Inner\", false);",
        105,
        STEPS,
    ),
    // Report.SaveAs as Xml, whose data item runs a codeunit that draws, changes the row and commits.
    cell("Report Saved", "ROW RANGE Commit(); Steps.Save();", 105, STEPS),
    cell("Report Saved Commits", "RANGE Steps.SaveCommits();", 103, STEPS),
    // By Report.RunModal, inside an unguarded and a guarded run, and a run inside a run of the report.
    cell(
        "Report Modal",
        "RANGE Steps.Use(Name); Report.RunModal(Report::\"SF Commits\", false);",
        104,
        STEPS,
    ),
    cell(
        "Report Modal Runs",
        "RANGE Report.RunModal(Report::\"SF Runs\", false);",
        105,
        STEPS,
    ),
    cell(
        "Report In Run",
        "RANGE Commit(); Steps.Use(Name); Codeunit.Run(Codeunit::\"SF Reports\");",
        104,
        STEPS,
    ),
    cell(
        "Report In Guarded Run",
        "RANGE Commit(); if not Codeunit.Run(Codeunit::\"SF Reports\") then Error('the run failed');",
        104,
        STEPS,
    ),
    cell(
        "Report Runs In Run",
        "RANGE Commit(); Codeunit.Run(Codeunit::\"SF Reports Runs\");",
        105,
        STEPS,
    ),
    cell(
        "Report Nested Run",
        "RANGE Report.Run(Report::\"SF Nested Run\", false);",
        105,
        STEPS,
    ),
    // A row under AutoRollback, before the draws and between them and the read.
    Cell {
        rollback: "A_Before",
        ..before("ROW", cell("Rollback Row", "Commit(); NEXT", 101, ROW))
    },
    Cell {
        rollback: "A_Before",
        ..before("ROW", cell("Rollback Row No Commit", "RANGE", 103, ROW))
    },
    Cell {
        rollback: "C_Between",
        ..between("ROW", cell("Rollback Row Between", "RANGE", 103, ROW))
    },
    // Three steps of each kind before the failure, a failed guarded run that commits, and failed tests between the draws and the read.
    cell(
        "Many Steps Fail",
        "ROW RANGE Codeunit.Run(Codeunit::\"SF Writes And Commits\"); asserterror Steps.DrawThenFail(); Report.Run(Report::\"SF Inner\", false); Codeunit.Run(Codeunit::\"SF Draws\"); asserterror Error('two'); Report.Run(Report::\"SF Quiet\", false); ROW FAIL",
        107,
        FAILED,
    ),
    cell(
        "Commits Then Run Fails",
        "RANGE Commit(); if Codeunit.Run(Codeunit::\"SF Commits And Fails\") then Error('ended well'); FAIL",
        103,
        FAILED,
    ),
    between(
        "ROW Commit(); Codeunit.Run(Codeunit::\"SF Writes\"); asserterror Error('trapped'); FAIL",
        cell("Failed Steps Between", "RANGE", 103, FAILED),
    ),
    // A run beside the draws, and then a failed test: the read passes through the mark of the failure too.
    between(
        "FAIL",
        cell(
            "Run Failed Between",
            "Codeunit.Run(Codeunit::\"SF Writes\"); RANGE",
            103,
            FAILED,
        ),
    ),
    // A report, plain and with a Commit(), between the draws and the read.
    between(
        "Report.Run(Report::\"SF Quiet\", false); Report.Run(Report::\"SF Commits\", false);",
        cell("Reports Between", "RANGE", 104, STEPS),
    ),
    // No test ends a sequence that a run or a trapped error serves, on main too: these tests add no mark.
    Cell {
        rollback: "C_Between",
        ..between(
            "",
            cell(
                "Run Idle Rollback Between",
                "Codeunit.Run(Codeunit::\"SF Writes\"); RANGE",
                103,
                RUN,
            ),
        )
    },
    Cell {
        rollback: "C_Between",
        ..between(
            "ROW",
            cell(
                "Run Rollback Row Between",
                "Codeunit.Run(Codeunit::\"SF Writes\"); RANGE",
                103,
                RUN,
            ),
        )
    },
    between(
        "Report.Run(Report::\"SF Quiet\", false);",
        cell(
            "Run Report Between",
            "Codeunit.Run(Codeunit::\"SF Writes\"); RANGE",
            103,
            RUN,
        ),
    ),
    Cell {
        rollback: "C_Between",
        ..between(
            "ROW",
            cell(
                "Trap Rollback Row Between",
                "RANGE asserterror Error('trapped');",
                103,
                TRAP,
            ),
        )
    },
    between(
        "Report.Run(Report::\"SF Quiet\", false);",
        cell("Trap Report Between", "RANGE asserterror Error('trapped');", 103, TRAP),
    ),
    // Main refused the read after an empty test under AutoRollback here: it has the mark.
    Cell {
        rollback: "C_Between",
        ..between("", cell("Idle Rollback Between", "RANGE", 103, ROW))
    },
    // An asserterror inside a run, alone and inside a report.
    cell("Trap In Run", "RANGE Codeunit.Run(Codeunit::\"SF Traps\");", 103, TRAP),
    cell(
        "Report Trap In Run",
        "RANGE Report.Run(Report::\"SF Runs Trap\", false);",
        103,
        STEPS,
    ),
    Cell {
        rollback: "A_Before",
        ..before(
            "if NumberSequence.Current(Name) = 0 then; ROW",
            cell("Rollback Reads", "RANGE", 103, ROW),
        )
    },
    // No cell: a step in a report saved as Pdf, a failed test with a page, before the draws too, one under AutoRollback, and a draw under it.
    cell(
        "Pdf Report Commits",
        "ROW RANGE Steps.SavePdf();",
        104,
        Err("another report inside a report that is saved as Pdf"),
    ),
    cell("Page Fails", "RANGE Steps.OpenPage(); FAIL", 103, PAGE),
    before("Steps.OpenPage(); FAIL", cell("After Failed Page", "RANGE", 103, PAGE)),
    between(
        "Steps.OpenPage(); FAIL",
        cell("Failed Page Between", "RANGE FAIL", 103, PAGE),
    ),
    between(
        "Steps.OpenPage();",
        cell(
            "Failed Run Page Between",
            "Codeunit.Run(Codeunit::\"SF Writes\"); RANGE FAIL",
            103,
            PAGE,
        ),
    ),
    Cell {
        rollback: "B_Draws",
        ..cell("Rollback Fails", "RANGE FAIL", 103, MODEL)
    },
    Cell {
        rollback: "A_Before",
        ..before("ROW FAIL", cell("After Rollback Failed", "RANGE", 103, MODEL))
    },
];

const OBJECTS: &str = r#"
table 50600 "SF Row" { fields { field(1; Id; Integer) { AutoIncrement = true; } field(2; Content; Blob) { } field(3; Done; Boolean) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 50601 "SF Names"
{
    SingleInstance = true;
    var Name: Text;
    procedure Use(NewName: Text) begin Name := NewName; end;
    procedure Draw() begin if NumberSequence.Next(Name) = 0 then; end;
}
codeunit 50602 "SF Ends Well" { trigger OnRun() begin end; }
codeunit 50603 "SF Draws" { trigger OnRun() var Names: Codeunit "SF Names"; begin Names.Draw(); end; }
codeunit 50604 "SF Draws And Fails" { trigger OnRun() var Names: Codeunit "SF Names"; begin Names.Draw(); Error('the run fails'); end; }
codeunit 50605 "SF Runs A Run" { trigger OnRun() begin Codeunit.Run(Codeunit::"SF Draws"); end; }
codeunit 50606 "SF Reports" { trigger OnRun() begin Report.Run(Report::"SF Commits", false); end; }
codeunit 50607 "SF Changes"
{
    TableNo = "SF Row";
    trigger OnRun() var Names: Codeunit "SF Names"; begin Names.Draw(); Rec.Done := true; Rec.Modify(); Commit(); end;
}
codeunit 50610 "SF Writes" { trigger OnRun() var Row: Record "SF Row"; begin Row.Insert(); end; }
codeunit 50611 "SF Writes And Commits" { trigger OnRun() var Row: Record "SF Row"; begin Row.Insert(); Commit(); end; }
codeunit 50612 "SF Runs Writes" { trigger OnRun() begin Codeunit.Run(Codeunit::"SF Writes"); end; }
codeunit 50613 "SF Writes And Fails" { trigger OnRun() var Row: Record "SF Row"; begin Row.Insert(); Error('the run fails'); end; }
codeunit 50614 "SF Reports Runs" { trigger OnRun() begin Report.Run(Report::"SF Runs", false); end; }
codeunit 50615 "SF Commits And Fails" { trigger OnRun() var Row: Record "SF Row"; begin Row.Insert(); Commit(); Error('the run fails'); end; }
codeunit 50616 "SF Traps" { trigger OnRun() begin asserterror Error('trapped in a run'); end; }
report 50613 "SF Printed"
{
    UseRequestPage = false; DefaultRenderingLayout = Printed;
    dataset { dataitem(R; "SF Row") { column(Id; Id) { } } }
    rendering { layout(Printed) { Type = Word; LayoutFile = './src/printed.docx'; } }
    trigger OnPreReport() var Names: Codeunit "SF Names"; begin Commit(); Names.Draw(); end;
}
report 50612 "SF Runs Trap"
{
    ProcessingOnly = true; UseRequestPage = false;
    trigger OnPreReport() begin Codeunit.Run(Codeunit::"SF Traps"); end;
}
page 50600 "SF Card" { PageType = Card; SourceTable = "SF Row"; layout { area(Content) { field(Id; Rec.Id) { } } } }
report 50609 "SF Draws"
{
    ProcessingOnly = true; UseRequestPage = false;
    trigger OnPreReport() var Names: Codeunit "SF Names"; begin Names.Draw(); end;
}
report 50611 "SF Saved Commits"
{
    UseRequestPage = false;
    dataset { dataitem(R; "SF Row") { column(Id; Id) { } } }
    trigger OnPostReport() begin Commit(); end;
}
report 50610 "SF Reads"
{
    UseRequestPage = false;
    dataset { dataitem(R; "SF Row") { column(Id; Id) { } } }
}
report 50600 "SF Quiet" { ProcessingOnly = true; UseRequestPage = false; }
report 50601 "SF Commits"
{
    ProcessingOnly = true; UseRequestPage = false;
    trigger OnPreReport() var Names: Codeunit "SF Names"; begin Commit(); Names.Draw(); end;
}
report 50602 "SF Runs"
{
    ProcessingOnly = true; UseRequestPage = false;
    trigger OnPreReport() var Names: Codeunit "SF Names"; begin Codeunit.Run(Codeunit::"SF Draws"); Names.Draw(); end;
}
report 50603 "SF Runs Guarded"
{
    ProcessingOnly = true; UseRequestPage = false;
    trigger OnPreReport() var Names: Codeunit "SF Names"; begin if not Codeunit.Run(Codeunit::"SF Draws") then Error('failed'); Names.Draw(); end;
}
report 50604 "SF Failed Run"
{
    ProcessingOnly = true; UseRequestPage = false;
    trigger OnPreReport() var Names: Codeunit "SF Names"; begin if Codeunit.Run(Codeunit::"SF Draws And Fails") then Error('ended well'); Names.Draw(); end;
}
report 50605 "SF Trap"
{
    ProcessingOnly = true; UseRequestPage = false;
    trigger OnPreReport() var Names: Codeunit "SF Names"; begin asserterror DrawThenFail(); Names.Draw(); end;
    local procedure DrawThenFail() var Names: Codeunit "SF Names"; begin Names.Draw(); Error('trapped'); end;
}
report 50606 "SF Inner"
{
    ProcessingOnly = true; UseRequestPage = false;
    trigger OnPreReport() var Names: Codeunit "SF Names"; begin Report.Run(Report::"SF Commits", false); Names.Draw(); end;
}
report 50607 "SF Nested Run"
{
    ProcessingOnly = true; UseRequestPage = false;
    trigger OnPreReport() var Names: Codeunit "SF Names"; begin Codeunit.Run(Codeunit::"SF Runs A Run"); Names.Draw(); end;
}
report 50608 "SF Dataset"
{
    UseRequestPage = false;
    dataset
    {
        dataitem(R; "SF Row")
        {
            column(Id; Id) { }
            trigger OnAfterGetRecord() begin Codeunit.Run(Codeunit::"SF Changes", R); end;
        }
    }
    trigger OnPostReport() var Names: Codeunit "SF Names"; begin Names.Draw(); end;
}
codeunit 50608 "SF Steps"
{
    procedure Use(Name: Text) var Names: Codeunit "SF Names"; begin Names.Use(Name); end;

    procedure OpenPage() var Card: TestPage "SF Card"; begin Card.OpenView(); Card.Close(); end;

    procedure WriteRow() var Row: Record "SF Row"; begin Row.Insert(); end;

    procedure DrawThenFail() var Names: Codeunit "SF Names"; begin Names.Draw(); Error('trapped'); end;

    procedure SavePdf()
    var
        Row: Record "SF Row" temporary;
        Target: OutStream;
    begin
        Row.Content.CreateOutStream(Target);
        if not Report.SaveAs(Report::"SF Printed", '', ReportFormat::Pdf, Target) then
            Error('not saved');
    end;

    procedure SaveCommits()
    var
        Row: Record "SF Row" temporary;
        Target: OutStream;
    begin
        Row.Content.CreateOutStream(Target);
        if not Report.SaveAs(Report::"SF Saved Commits", '', ReportFormat::Xml, Target) then
            Error('not saved');
    end;

    procedure SaveQuiet()
    var
        Row: Record "SF Row" temporary;
        Target: OutStream;
    begin
        Row.Content.CreateOutStream(Target);
        if not Report.SaveAs(Report::"SF Reads", '', ReportFormat::Xml, Target) then
            Error('not saved');
    end;

    procedure Save()
    var
        Row: Record "SF Row" temporary;
        Target: OutStream;
    begin
        Row.Content.CreateOutStream(Target);
        if not Report.SaveAs(Report::"SF Dataset", '', ReportFormat::Xml, Target) then
            Error('not saved');
    end;
}
"#;

fn body(cell: usize, steps: &str) -> String {
    let steps = steps
        .replace("NEXT", "if NumberSequence.Next(Name) = 0 then;")
        .replace("RANGE", "if NumberSequence.Range(Name, 3) = 0 then;")
        .replace("ROW", "Steps.WriteRow();")
        .replace("FAIL", "Error('fails on purpose');");
    format!(
        "Steps.Use('SF{cell}'); {}",
        steps.replace("Name", &format!("'SF{cell}'"))
    )
}

fn source() -> String {
    let mut s = OBJECTS.to_string();
    let inserts: String = (0..CELLS.len())
        .map(|i| format!("NumberSequence.Insert('SF{i}', 100, 1); if NumberSequence.Next('SF{i}') = 0 then; "))
        .collect();
    s += &format!(
        "codeunit 50609 \"SF Install\" {{ Subtype = Install; trigger OnInstallAppPerCompany() begin {inserts}end; }}\n"
    );
    for (i, c) in CELLS.iter().enumerate() {
        let test = |name: &str, body: &str| {
            let model = match c.rollback == name {
                true => " [TransactionModel(TransactionModel::AutoRollback)]",
                false => "",
            };
            format!("    [Test]{model} procedure {name}() var Steps: Codeunit \"SF Steps\"; begin {body} end;\n")
        };
        let read = format!(
            "if (NumberSequence.Current('SF{i}') <> {}) or (NumberSequence.Next('SF{i}') <> {}) then Error('undone');",
            c.last,
            c.last + 1
        );
        s += &format!("codeunit {} \"SF {}\"\n{{\n    Subtype = Test;\n", 50620 + i, c.name);
        s += &test("A_Before", &body(i, c.before));
        s += &test("B_Draws", &body(i, c.draws));
        s += &test("C_Between", &body(i, c.between));
        s += &test("D_Reads", &read);
        s += "}\n";
    }
    s
}

#[test]
fn no_number_is_undone_beside_a_failed_test_a_report_with_steps_or_a_rolled_back_row() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("failed");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000010628", "Failed", &[]),
    );
    write(&dir, "src/Tests.al", &source());
    write(&dir, "src/printed.docx", "the layout is not read");
    let junit = dir.join("out.xml");
    // BC 30 has no cell and inherits those of BC 29.
    for bc in ["27.5.0.0", "28.5.0.0", "29.0.0.0", "30.0.0.0"] {
        let o = alrunner(&[
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--output-json",
            "--isolation",
            "test",
            "--bc-version",
            bc,
            "--junit",
            junit.to_str().unwrap(),
        ]);
        let doc = json_of(&o);
        let xml = std::fs::read_to_string(&junit).unwrap();
        let mut wrong = Vec::new();
        for (i, c) in CELLS.iter().enumerate() {
            let of = |test: &str| row(&doc, &format!("Codeunit{}.{test}", 50620 + i));
            for (test, steps) in [("A_Before", c.before), ("B_Draws", c.draws), ("C_Between", c.between)] {
                let expected = if steps.contains("FAIL") { "fail" } else { "pass" };
                if of(test)["status"] != expected {
                    wrong.push(format!("{}: {test} {}", c.name, of(test)));
                }
            }
            let read = of("D_Reads");
            let case = format!("<testcase classname=\"SF {}\" name=\"D_Reads\"", c.name);
            let ids = xml.lines().find(|l| l.contains(&case)).unwrap_or_default();
            let refused = read["status"] == "error" && read.to_string().contains("not measured");
            let right = match c.read_is {
                Ok(id) => {
                    let form = |f: &Result<&str, &str>| f.is_ok_and(|f| ids.contains(f));
                    read["status"] == "pass"
                        && ids.contains(id)
                        && (FORMS.contains(&c.read_is) || !FORMS.iter().any(form))
                }
                Err(text) => refused && read.to_string().contains(text),
            };
            if !right {
                wrong.push(format!("{}: read {read}\n  {ids}", c.name));
            }
        }
        assert!(wrong.is_empty(), "{bc}:\n{}", wrong.join("\n"));
    }
}
