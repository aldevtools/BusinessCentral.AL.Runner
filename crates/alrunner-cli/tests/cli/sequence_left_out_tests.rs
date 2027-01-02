//! What the later tests of a codeunit read from a number sequence under `--isolation test` when the run leaves out a test of the
//! codeunit (al-vm `storage_checkpoint/runner_rollback.rs` `Log::of`, issue 9473; corpus PR 3270, SqLeftOutFunction.al). A
//! left-out test changes nothing, and the numbers drawn before it stay drawn. Each cell is a codeunit whose tests are
//! `steps`, in order; one number (100) was taken before the run.

use super::*;

const LEFT_OUT: &str = "runner-function-left-out-test";
/// A test that is left out. It would draw 100 numbers.
const OUT: &str = "OUT";
/// Takes three numbers.
const RANGE: &str = "if NumberSequence.Range(Name, 3) = 0 then;";
const NEXT: &str = "if NumberSequence.Next(Name) = 0 then;";
const RUN: &str = "Codeunit.Run(Codeunit::\"SL Nothing\");";

/// The name; the tests before the last one; what the last one reads, or a part of its refusal; whether it passes through the assumption.
type Cell = (&'static str, &'static [&'static str], Result<u32, &'static str>, bool);

const BESIDE: Result<u32, &str> = Err("a run that leaves a test out and has a Codeunit.Run, a trapped error");

const CELLS: &[Cell] = &[
    ("L1", &[RANGE, OUT], Ok(103), true),
    ("L2", &[OUT, RANGE], Ok(103), true),
    ("L3", &[RANGE, OUT, OUT], Ok(103), true),
    ("L4", &[RANGE, OUT, NEXT, OUT], Ok(104), true),
    ("L5", &["NEXT Commit(); NEXT", OUT], Ok(102), true),
    ("L6", &["RANGE FAIL", OUT], Ok(103), true),
    ("L7", &[OUT, "RANGE FAIL"], Ok(103), true),
    ("L8", &[OUT, "READ", RANGE, OUT], Ok(103), true),
    // One Next, which a run of the whole codeunit serves by another entry.
    ("One Next", &[NEXT, OUT], Ok(101), true),
    ("Commit Next", &["Commit(); NEXT", OUT], Ok(101), true),
    // No test is left out.
    ("L9", &[RANGE, NEXT], Ok(104), false),
    // Steps those cells do not have: in the test that draws, before it, and between the draws and the read.
    ("Run", &["RANGE RUN", OUT], BESIDE, true),
    ("Run Before", &[RUN, OUT, RANGE], BESIDE, true),
    ("Run Between", &[RANGE, OUT, RUN], BESIDE, true),
    ("Trap", &["RANGE asserterror Error('trapped');", OUT], BESIDE, true),
    (
        "Restart",
        &["NumberSequence.Restart(Name, 500);", OUT],
        Err("a NumberSequence.Restart"),
        true,
    ),
];

fn source() -> String {
    let inserts: String = (0..CELLS.len())
        .map(|i| format!("NumberSequence.Insert('SL{i}', 100, 1); if NumberSequence.Next('SL{i}') = 0 then; "))
        .collect();
    let mut s = format!(
        "codeunit 50600 \"SL Install\" {{ Subtype = Install; trigger OnInstallAppPerCompany() begin {inserts}end; }}\n\
         codeunit 50601 \"SL Nothing\" {{ trigger OnRun() begin end; }}\n"
    );
    for (i, (name, tests, read, _)) in CELLS.iter().enumerate() {
        s += &format!("codeunit {} \"SL {name}\"\n{{\n    Subtype = Test;\n", 50610 + i);
        for (n, steps) in tests.iter().enumerate() {
            let body = steps
                .replace(OUT, "if NumberSequence.Range(Name, 100) = 0 then;")
                .replace("RANGE", RANGE)
                .replace("NEXT", NEXT)
                .replace("RUN", RUN)
                .replace("READ", "if NumberSequence.Current(Name) <> 100 then Error('changed');")
                .replace("FAIL", "Error('fails on purpose');")
                .replace("Name", &format!("'SL{i}'"));
            s += &format!("    [Test] procedure T{n}() begin {body} end;\n");
        }
        let last = read.unwrap_or(0);
        s += &format!(
            "    [Test] procedure Reads() begin if (NumberSequence.Current('SL{i}') <> {last}) or \
             (NumberSequence.Next('SL{i}') <> {}) then Error('not the last number'); end;\n}}\n",
            last + 1
        );
    }
    s
}

#[test]
fn a_left_out_test_changes_nothing_and_undoes_no_number() {
    let d = tempfile::tempdir().unwrap();
    let dir = d.path().join("left-out");
    write(
        &dir,
        "app.json",
        &app_json("11111111-0000-0000-0000-000000009473", "LeftOut", &[]),
    );
    write(&dir, "src/Tests.al", &source());
    let junit = dir.join("out.xml");
    let excluded: Vec<String> = (CELLS.iter().enumerate())
        .flat_map(|(i, cell)| {
            let out = cell.1.iter().enumerate().filter(|(_, steps)| **steps == OUT);
            out.map(move |(n, _)| format!("Codeunit{}.T{n}", 50610 + i))
        })
        .collect();
    for bc in ["27.5.0.0", "28.5.0.0", "29.0.0.0"] {
        let mut args = vec![
            "test",
            dir.to_str().unwrap(),
            "--no-download",
            "--output-json",
            "--isolation",
            "test",
        ];
        args.extend(["--bc-version", bc, "--junit", junit.to_str().unwrap()]);
        args.extend(excluded.iter().flat_map(|name| ["--exclude-test-exact", name.as_str()]));
        let doc = json_of(&alrunner(&args));
        let xml = std::fs::read_to_string(&junit).unwrap();
        for name in &excluded {
            assert!(!doc.to_string().contains(&format!("{name}\"")), "{bc}: {name} ran");
        }
        let mut wrong = Vec::new();
        for (i, (name, _, expected, marked)) in CELLS.iter().enumerate() {
            let read = row(&doc, &format!("Codeunit{}.Reads", 50610 + i));
            let case = format!("<testcase classname=\"SL {name}\" name=\"Reads\"");
            let ids = xml.lines().find(|l| l.contains(&case)).unwrap_or_default();
            let right = match expected {
                Ok(_) => read["status"] == "pass" && ids.contains(LEFT_OUT) == *marked,
                Err(text) => read["status"] == "error" && read.to_string().contains(text),
            };
            if !right {
                wrong.push(format!("{name}: {read}\n  {ids}"));
            }
        }
        assert!(wrong.is_empty(), "{bc}:\n{}", wrong.join("\n"));
    }
}
