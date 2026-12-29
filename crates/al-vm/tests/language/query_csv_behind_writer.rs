//! `Query.SaveAsCsv` behind bytes: served only where writers of the writer matrix set the stream's position (corpus PR 2976;
//! assumption `xml-write-declared-encoding`), main's refusal otherwise. `Write(Boolean)` and a second OutStream are not in it.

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
}
"#;

#[test]
fn a_csv_behind_a_measured_writer_is_served_and_behind_another_is_refused_as_before() {
    let run = |routine: &str| Built::from_source(SRC).run_in("CW Probe", routine);
    // `ABC` and the header line `Id` with its line break.
    assert_eq!(text(run("Measured")), "7");
    for routine in ["Unmeasured", "SecondStream"] {
        let refused = run(routine);
        assert!(
            matches!(&refused, Err(Signal::Unsupported(why)) if why.contains("holds bytes already")),
            "{routine}: {refused:?}"
        );
    }
}
