//! What the later tests of a codeunit read from a number sequence under `--isolation test` when the drawing test, or one before
//! it, also runs a report or traps an error at a deeper level (al-vm `storage_checkpoint/runner_rollback.rs`, issue 10628).
//! Each cell is a codeunit: `before` is a test before the draws, `draws` the drawing test, `between` a test between it and the
//! read. The sequence starts at 100, so `last` is the value of `Current` that the reading test expects.

use super::*;

struct Cell {
    name: &'static str,
    before: &'static str,
    draws: &'static str,
    between: &'static str,
    /// The test that runs under TransactionModel::AutoRollback, if any.
    rollback: &'static str,
    last: u32,
    /// The assumption the read passes through, or the end of the refusal's text.
    read: Result<&'static str, &'static str>,
}

const REPORT: Result<&str, &str> = Ok("runner-function-report-run");
const TRAP: Result<&str, &str> = Ok("runner-function-trapped-error");
const ROUTE: &str = "a report run by another call than Report.Run, Report.RunModal or a Report.SaveAs of the report's number \
     without parameters as Xml or Pdf";
const IN_TRY: &str = "a report run inside a TryFunction whose result is used";
const RANGE: Result<&str, &str> = Ok("runner-function-range-commit");
const MODEL: Result<&str, &str> = Err("a step under a TransactionModel other than AutoCommit");
const DRAW: &str = "Commit(); if NumberSequence.Next(Name) = 0 then;";

const fn cell(name: &'static str, draws: &'static str, last: u32, read: Result<&'static str, &'static str>) -> Cell {
    Cell {
        name,
        before: "",
        draws,
        between: "",
        rollback: "",
        last,
        read,
    }
}

const CELLS: &[Cell] = &[
    // corpus PR 2437, SqReportsAndDrawsFunction.al, J3, J4 and J5: a report beside Range(3), Next.
    cell(
        "Report First",
        "Report.Run(Report::\"SB Quiet\", false); if NumberSequence.Range(Name, 3) = 0 then;",
        103,
        REPORT,
    ),
    cell(
        "Report After",
        "if NumberSequence.Range(Name, 3) = 0 then; Report.Run(Report::\"SB Writes\", false);",
        103,
        REPORT,
    ),
    // R1, R2 and R3 of SqSendFormsFunction.al: directly, in a guarded run that ends well, and in one that fails.
    cell("Report Direct", "DRAW Commit(); Steps.Save();", 101, REPORT),
    cell(
        "Report In Run",
        "DRAW Commit(); if not Codeunit.Run(Codeunit::\"SB Saves\") then Error('failed');",
        101,
        REPORT,
    ),
    cell(
        "Report In Failed Run",
        "DRAW Commit(); if Codeunit.Run(Codeunit::\"SB Saves And Fails\") then Error('ended well');",
        101,
        REPORT,
    ),
    // H1: the report runs in a test before the draws.
    Cell {
        before: "Report.Run(Report::\"SB Quiet\", false);",
        ..cell(
            "Report Before",
            "if NumberSequence.Range(Name, 3) = 0 then;",
            103,
            REPORT,
        )
    },
    // B1, B2 and B2B of SqSendFormsFunction.al: a guarded run that fails inside an asserterror.
    cell("Send", "DRAW asserterror Steps.Send();", 101, TRAP),
    cell(
        "Send Thrice",
        "DRAW DRAW DRAW asserterror Steps.WellThenSend();",
        103,
        TRAP,
    ),
    // D1: a guarded run traps the failure of the guarded run in it and ends well, inside an asserterror; M5 without one.
    cell("Mail", "DRAW asserterror Steps.SendMail();", 101, TRAP),
    cell(
        "Inner Run Fails",
        "DRAW Commit(); if not Codeunit.Run(Codeunit::\"SB Dispatcher\") then Error('failed');",
        101,
        TRAP,
    ),
    // N1 of corpus PR 2346, SqAssertErrorRunFunction.al: an asserterror inside an asserterror.
    cell(
        "Nested Trap",
        "if NumberSequence.Range(Name, 3) = 0 then; asserterror Steps.Nested();",
        103,
        TRAP,
    ),
    // No cell: main's refusal stays.
    cell(
        "Report Commits",
        "DRAW Report.Run(Report::\"SB Commits\", false);",
        101,
        Err("a Commit(), a Codeunit.Run, a trapped error or another report inside a report"),
    ),
    cell(
        "Report Fails",
        "DRAW Commit(); asserterror Report.Run(Report::\"SB Fails\", false);",
        101,
        Err("a report that raised an error"),
    ),
    // E1 and E2 of SqSendFormsFunction.al: a test under AutoRollback before the draws, empty or on temporary records only.
    Cell {
        rollback: "A_Before",
        ..cell("Rollback Empty", "DRAW", 101, RANGE)
    },
    Cell {
        rollback: "A_Before",
        before: "Steps.Temporary();",
        ..cell("Rollback Temporary", "DRAW", 101, RANGE)
    },
    // No cell: one that writes a row, that reads the sequence or that draws, and one between the draws and the read.
    Cell {
        rollback: "A_Before",
        before: "Steps.WriteRow();",
        ..cell("Rollback Row", "DRAW", 101, MODEL)
    },
    Cell {
        rollback: "A_Before",
        before: "if NumberSequence.Current(Name) = 0 then;",
        ..cell("Rollback Reads", "DRAW", 101, MODEL)
    },
    Cell {
        rollback: "B_Draws",
        ..cell(
            "Rollback Draws",
            "if NumberSequence.Range(Name, 3) = 0 then;",
            103,
            MODEL,
        )
    },
    Cell {
        rollback: "C_Between",
        ..cell("Rollback Between", "DRAW", 101, MODEL)
    },
    // The routes no cell has: on a report variable, Execute, Print, a SaveAs method of a format, and a SaveAs with parameters.
    cell("Report Variable", "DRAW Steps.RunVariable();", 101, Err(ROUTE)),
    cell(
        "Report Execute",
        "DRAW Report.Execute(Report::\"SB Quiet\", '');",
        101,
        Err(ROUTE),
    ),
    cell(
        "Report Print",
        "DRAW Report.Print(Report::\"SB Printer\", '');",
        101,
        Err(ROUTE),
    ),
    cell("Report Save Variable", "DRAW Steps.SaveVariable();", 101, Err(ROUTE)),
    // A TryFunction whose result is used around the report: in the drawing test, with one that fails, and in a test before.
    cell(
        "Report In Try",
        "DRAW Commit(); if not Steps.TryRun() then Error('failed');",
        101,
        Err(IN_TRY),
    ),
    cell(
        "Failed Report In Try",
        "DRAW Commit(); if Steps.TryRunFails() then Error('ended well');",
        101,
        Err(IN_TRY),
    ),
    Cell {
        before: "if not Steps.TryRun() then Error('failed');",
        ..cell(
            "Report In Try Before",
            "if NumberSequence.Range(Name, 3) = 0 then;",
            103,
            Err(IN_TRY),
        )
    },
    Cell {
        between: "Report.Run(Report::\"SB Quiet\", false);",
        ..cell(
            "Report Between",
            "if NumberSequence.Range(Name, 3) = 0 then;",
            103,
            Err("a report run between the draws and a read"),
        )
    },
];

const OBJECTS: &str = r#"
table 50600 "SB Row" { fields { field(1; Id; Integer) { AutoIncrement = true; } field(2; Content; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }
report 50601 "SB Quiet" { ProcessingOnly = true; UseRequestPage = false; dataset { dataitem(R; "SB Row") { } } }
report 50602 "SB Writes"
{
    ProcessingOnly = true; UseRequestPage = false;
    dataset { dataitem(R; "SB Row") { } }
    trigger OnPostReport() var Row: Record "SB Row"; begin Row.Insert(); end;
}
report 50603 "SB Commits"
{
    ProcessingOnly = true; UseRequestPage = false;
    dataset { dataitem(R; "SB Row") { } }
    trigger OnPostReport() begin Commit(); end;
}
report 50604 "SB Fails"
{
    ProcessingOnly = true; UseRequestPage = false;
    dataset { dataitem(R; "SB Row") { } }
    trigger OnPostReport() begin Error('the report fails'); end;
}
report 50613 "SB Printer" { ProcessingOnly = true; UseRequestPage = false; UseSystemPrinter = true; dataset { dataitem(R; "SB Row") { } } }
report 50605 "SB Dataset" { UseRequestPage = false; dataset { dataitem(R; "SB Row") { column(Id; Id) { } } } }
codeunit 50606 "SB Saves" { trigger OnRun() var Steps: Codeunit "SB Steps"; begin Steps.Save(); end; }
codeunit 50607 "SB Saves And Fails" { trigger OnRun() var Steps: Codeunit "SB Steps"; begin Steps.Save(); Error('the run fails'); end; }
codeunit 50608 "SB Fails" { trigger OnRun() begin Error('the run fails'); end; }
codeunit 50609 "SB Ends Well" { trigger OnRun() begin end; }
codeunit 50610 "SB Dispatcher" { trigger OnRun() begin Commit(); if Codeunit.Run(Codeunit::"SB Fails") then Error('ended well'); Commit(); end; }
codeunit 50611 "SB Steps"
{
    procedure Save()
    var
        Row: Record "SB Row" temporary;
        Target: OutStream;
    begin
        Row.Content.CreateOutStream(Target);
        if not Report.SaveAs(Report::"SB Dataset", '', ReportFormat::Xml, Target) then
            Error('not saved');
    end;

    procedure Temporary()
    var
        Row: Record "SB Row" temporary;
    begin
        Row.Id := 1;
        Row.Insert(true);
        Row.Modify();
        Row.Delete();
    end;

    procedure WriteRow() var Row: Record "SB Row"; begin Row.Insert(); end;

    procedure RunVariable() var Quiet: Report "SB Quiet"; begin Quiet.UseRequestPage(false); Quiet.Run(); end;

    procedure SaveVariable()
    var
        Row: Record "SB Row" temporary;
        Dataset: Report "SB Dataset";
        Target: OutStream;
    begin
        Row.Content.CreateOutStream(Target);
        if not Dataset.SaveAs('', ReportFormat::Xml, Target) then
            Error('not saved');
    end;

    [TryFunction]
    procedure TryRun() begin Report.Run(Report::"SB Quiet", false); end;

    [TryFunction]
    procedure TryRunFails() begin Report.Run(Report::"SB Fails", false); end;

    procedure Send() begin Commit(); if not Codeunit.Run(Codeunit::"SB Fails") then Error('the send fails'); end;

    procedure WellThenSend() begin Commit(); if not Codeunit.Run(Codeunit::"SB Ends Well") then Error('failed'); Send(); end;

    procedure SendMail() begin Commit(); if not Codeunit.Run(Codeunit::"SB Dispatcher") then Error('failed'); Error('the mail was not sent'); end;

    procedure Nested() begin asserterror Error('inner'); Error('outer'); end;
}
"#;

fn source() -> String {
    let mut s = OBJECTS.to_string();
    let inserts: String = (0..CELLS.len())
        .map(|i| format!("NumberSequence.Insert('SB{i}', 100, 1); if NumberSequence.Next('SB{i}') = 0 then; "))
        .collect();
    s += &format!(
        "codeunit 50612 \"SB Install\" {{ Subtype = Install; trigger OnInstallAppPerCompany() begin {inserts}end; }}\n"
    );
    for (i, c) in CELLS.iter().enumerate() {
        let test = |name: &str, body: &str| {
            let body = body.replace("DRAW", DRAW).replace("Name", &format!("'SB{i}'"));
            let model = match c.rollback == name {
                true => " [TransactionModel(TransactionModel::AutoRollback)]",
                false => "",
            };
            format!("    [Test]{model} procedure {name}() var Steps: Codeunit \"SB Steps\"; begin {body} end;\n")
        };
        let read = format!("if NumberSequence.Current(Name) <> {} then Error('current');", c.last);
        s += &format!("codeunit {} \"SB {}\"\n{{\n    Subtype = Test;\n", 50620 + i, c.name);
        s += &test("A_Before", c.before);
        s += &test("B_Draws", c.draws);
        s += &test("C_Between", c.between);
        s += &test("D_Reads", &read);
        s += "}\n";
    }
    s
}

#[test]
fn the_draws_beside_a_report_or_a_deeper_trapped_error() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("beside");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000010953", "Beside", &[]),
    );
    write(&dir, "src/Tests.al", &source());
    let junit = dir.join("out.xml");
    for bc in ["27.5.0.0", "28.5.0.0", "29.0.0.0"] {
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
            let draws = of("B_Draws");
            let read = of("D_Reads");
            let case = format!("<testcase classname=\"SB {}\" name=\"D_Reads\"", c.name);
            let ids = xml.lines().find(|l| l.contains(&case)).unwrap_or_default();
            let right = match c.read {
                Ok(id) => read["status"] == "pass" && ids.contains(id),
                Err(text) => read["status"] == "error" && read.to_string().contains(text),
            };
            if !right || draws["status"] != "pass" {
                wrong.push(format!("{}: draws {draws}\n  read {read}\n  {ids}", c.name));
            }
        }
        assert!(wrong.is_empty(), "{bc}:\n{}", wrong.join("\n"));
    }
}
