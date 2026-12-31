//! `Query.SaveAsCsv` into a stream that holds a writer's content is refused: only a second save with nothing written
//! between the two is served.

use al_builtins::native::Signal;
use al_testkit::{Built, text};

const SRC: &str = r#"
table 50100 "CW Own"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50101 "CW Blob"
{
    TableType = Temporary;
    fields { field(1; Id; Integer) { } field(2; Content; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

query 50100 "CW Query"
{
    elements { dataitem(D; "CW Own") { column(Id; Id) { } } }
}

codeunit 50100 "CW Probe"
{
    procedure Measured(): Text
    var
        Q: Query "CW Query";
        TempBlob: Record "CW Blob" temporary;
        Out: OutStream;
    begin
        TempBlob.Content.CreateOutStream(Out);
        Out.WriteText('ABC');
        Q.SaveAsCsv(Out);
        exit(Format(TempBlob.Content.Length));
    end;

    procedure Unmeasured()
    var
        Q: Query "CW Query";
        TempBlob: Record "CW Blob" temporary;
        Out: OutStream;
    begin
        TempBlob.Content.CreateOutStream(Out);
        Out.Write(true);
        Q.SaveAsCsv(Out);
    end;

    procedure SecondStream()
    var
        Q: Query "CW Query";
        TempBlob: Record "CW Blob" temporary;
        First: OutStream;
        Second: OutStream;
    begin
        TempBlob.Content.CreateOutStream(First);
        First.WriteText('ABC');
        TempBlob.Content.CreateOutStream(Second);
        Second.WriteText('D');
        Q.SaveAsCsv(Second);
    end;

    // The write goes over the first file and leaves the length: the second save is still behind a writer's content.
    procedure OverTheFirstFile()
    var
        Q: Query "CW Query";
        TempBlob: Record "CW Blob" temporary;
        Out: OutStream;
    begin
        TempBlob.Content.CreateOutStream(Out);
        Q.SaveAsCsv(Out);
        Out.WriteText('X');
        Q.SaveAsCsv(Out);
    end;

    procedure Twice(): Text
    var
        Q: Query "CW Query";
        TempBlob: Record "CW Blob" temporary;
        Out: OutStream;
    begin
        TempBlob.Content.CreateOutStream(Out);
        Q.SaveAsCsv(Out);
        Q.SaveAsCsv(Out);
        exit(Format(TempBlob.Content.Length));
    end;
}
"#;

/// Served or refused per row as main answers it (the neighbor rows `WDE Two Saves`, run on main's binary).
/// `S<n>` saves and `W<n>` writes through OutStream `n`, `N<n>` creates it anew; `1:` has one OutStream, `2:` two.
const MAIN_SERVES: &[&str] = &[
    "1:S1",
    "1:S1,S1",
    "1:S1,S1,S1",
    "1:S1,N1,S1",
    "1:S1,N1,W1,S1",
    "1:S1,W1,N1,S1",
    "2:S1",
    "2:S2",
    "2:S1,S1",
    "2:S1,S2",
    "2:S2,S1",
    "2:S2,S2",
    "2:S1,S1,S1",
    "2:S1,S2,S1",
    "2:S2,S1,S2",
    "2:S2,S2,S1",
    "2:S1,S1,S2",
    "2:S2,S1,S1",
    "2:S1,N2,S2",
    "2:S1,N2,S1",
    "2:S1,N2,W2,S2",
    "2:S1,N2,W2,S1",
    "2:S1,W1,N2,S2",
];

const MAIN_REFUSES: &[&str] = &[
    "1:W1,S1",
    "1:S1,W1,S1",
    "1:S1,S1,W1,S1",
    "2:W1,S2",
    "2:W2,S1",
    "2:S1,W1,S1",
    "2:S1,W1,S2",
    "2:S1,W2,S1",
    "2:S1,W2,S2",
    "2:S2,W1,S1",
    "2:S2,W1,S2",
    "2:S2,W2,S1",
    "2:S2,W2,S2",
    "2:S1,S2,W1,S2",
    "2:S2,S1,W2,S1",
    "2:S1,S2,W2,S2",
];

#[test]
fn a_second_csv_answers_as_on_main() {
    let mut source = SRC.to_string() + "codeunit 50101 \"CW Table\"\n{\n";
    let rows: Vec<(&str, bool)> = MAIN_SERVES
        .iter()
        .map(|row| (*row, true))
        .chain(MAIN_REFUSES.iter().map(|row| (*row, false)))
        .collect();
    for (at, (row, _)) in rows.iter().enumerate() {
        let (streams, steps) = row.split_once(':').unwrap();
        source += &format!(
            "procedure R{at}()\nvar Q: Query \"CW Query\"; TempBlob: Record \"CW Blob\" temporary; \
             S1: OutStream; S2: OutStream;\nbegin\nTempBlob.Content.CreateOutStream(S1);\n"
        );
        if streams == "2" {
            source += "TempBlob.Content.CreateOutStream(S2);\n";
        }
        for step in steps.split(',') {
            let (op, stream) = step.split_at(1);
            source += &match op {
                "S" => format!("Q.SaveAsCsv(S{stream});\n"),
                "W" => format!("S{stream}.WriteText('Z');\n"),
                _ => format!("TempBlob.Content.CreateOutStream(S{stream});\n"),
            };
        }
        source += "end;\n";
    }
    source += "}\n";
    let other: Vec<String> = rows
        .iter()
        .enumerate()
        .filter_map(|(at, (row, served))| {
            let answer = Built::from_source(&source).run_in("CW Table", &format!("R{at}"));
            let as_main = match &answer {
                Ok(_) => *served,
                Err(Signal::Unsupported(_)) => !*served,
                Err(_) => false,
            };
            (!as_main).then(|| format!("{row} (main serves: {served}): {:?}", answer.err()))
        })
        .collect();
    assert!(other.is_empty(), "{}", other.join("\n"));
}

#[test]
fn a_csv_behind_a_writer_is_refused() {
    let run = |routine: &str| Built::from_source(SRC).run_in("CW Probe", routine);
    // The header line `Id` with its line break: the second save replaces the first.
    assert_eq!(text(run("Twice")), "4");
    for routine in ["Measured", "Unmeasured", "SecondStream", "OverTheFirstFile"] {
        let refused = run(routine);
        assert!(
            matches!(&refused, Err(Signal::Unsupported(why)) if why.contains("holds bytes already")),
            "{routine}: {refused:?}"
        );
    }
}
