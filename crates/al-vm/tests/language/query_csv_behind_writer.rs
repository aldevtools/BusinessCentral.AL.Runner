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
