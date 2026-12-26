//! Neighbors of the cells the corpus measures on handles nobody opened or assigned (corpus:"LT UH Unopened RecordRef",
//! corpus:"LT UH Unassigned XmlElement", corpus:"LT UH Untouched Streams"): a shape the probe did not measure keeps the
//! answer it had before (a refusal), and a RecordRef closed after it was open keeps the answers main gave a RecordRef not open.
//! The measured cells themselves are the corpus cases.

use al_builtins::assumptions::take_hits;
use al_builtins::native::Signal;
use al_builtins::value::Value;

const TABLE: &str = "table 50100 Row { fields { field(1; Id; Integer) { } field(2; Pic; Media) { } field(3; Pics; MediaSet) { } field(4; Data; Blob) { } field(5; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } } }";

fn run(body: &str) -> Result<Value, Signal> {
    let src = format!("{TABLE} codeunit 50101 C {{ {body} }}");
    al_testkit::run_with(&src, "C", "F", vec![]).map(|(v, _)| v)
}

fn refused(body: &str) {
    let r = run(body);
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{body}: {r:?}");
}

#[test]
fn members_measured_only_on_a_recordref_never_opened_refuse_once_it_was_closed() {
    for call in ["B := RR.FindLast();", "B := RR.Next() = 0;", "T := RR.GetFilters();"] {
        refused(&format!(
            "procedure F(): Text var RR: RecordRef; B: Boolean; T: Text; begin RR.Open(50100); RR.Close(); {call} end;"
        ));
    }
}

#[test]
fn forms_and_arguments_the_probe_did_not_use_refuse_on_a_recordref_never_opened() {
    for call in [
        // Statement forms of members measured with the result used.
        "RR.FindSet();",
        "RR.FindFirst();",
        // Arguments the probe did not pass.
        "KR := RR.KeyIndex(2);",
        "RR.SetLoadFields(1, 2);",
        "B := RR.FindSet(true);",
        // A temporary record as the source of CopyLinks.
        "RR.CopyLinks(Tmp);",
    ] {
        refused(&format!(
            "procedure F(): Text var RR: RecordRef; KR: KeyRef; Tmp: Record Row temporary; B: Boolean; begin {call} end;"
        ));
    }
}

#[test]
fn a_closed_recordref_keeps_the_answers_of_a_recordref_not_open() {
    let r = run("procedure F(): Text
        var
            RR: RecordRef;
            Id: RecordId;
            T: Text;
        begin
            RR.Open(50100);
            RR.Close();
            T := Format(RR.Number()) + '|' + Format(RR.Get(Id)) + '|' + Format(RR) + '|';
            asserterror T := RR.Name();
            T += GetLastErrorCode() + '|';
            RR.Close();
            exit(T + Format(RR.Number()));
        end;");
    assert_eq!(al_testkit::text(r), "0|No||RecordNotOpened|0");
}

#[test]
fn gettable_of_a_variant_refuses_values_and_states_the_probe_did_not_measure() {
    for (setup, value) in [
        ("", "'x'"),
        ("", "6"),
        ("", "1.5"),
        // A RecordRef that was open, closed, and one open.
        ("RR.Open(50100); RR.Close();", "''"),
        ("RR.Open(50100);", "''"),
    ] {
        refused(&format!(
            "procedure F(): Text var RR: RecordRef; V: Variant; begin {setup} V := {value}; RR.GetTable(V); end;"
        ));
    }
}

#[test]
fn keyref_members_with_other_arguments_refuse() {
    refused("procedure F(): Text var KR: KeyRef; FR: FieldRef; begin FR := KR.FieldIndex(2); end;");
}

#[test]
fn xml_element_members_in_forms_the_probe_did_not_use_refuse() {
    for call in ["Nodes := E.GetChildElements('a');", "B := E.HasAttributes();"] {
        refused(&format!(
            "procedure F(): Text var E: XmlElement; Nodes: XmlNodeList; B: Boolean; begin {call} end;"
        ));
    }
}

#[test]
fn stream_shapes_the_probe_did_not_use_refuse() {
    for call in [
        // A cleared InStream, not one never created.
        "Clear(InS); InS.ResetPosition();",
        // Media imports with other arguments, as a statement, and into a field that holds a media.
        "G := R.Pic.ImportStream(InS, 'other');",
        "R.Pic.ImportStream(InS, 'icon');",
        "G := R.Pics.ImportStream(InS, 'icon', 'image/png');",
        "R.Data.CreateOutStream(O); O.WriteText('x'); R.Data.CreateInStream(Src); G := R.Pic.ImportStream(Src, 'a'); G := R.Pic.ImportStream(InS, 'icon');",
    ] {
        refused(&format!(
            "procedure F(): Text var R: Record Row; InS: InStream; Src: InStream; O: OutStream; G: Guid; begin {call} end;"
        ));
    }
}

/// What left a RecordRef not open decides which members run: each state runs the members the corpus measured in it
/// (corpus:"LT RUO Not Open Tests", corpus:"LT RUO Closed KeyIndex Tests", corpus:"LT UH RecordRef After Calls"/AfterFailedOpen_Members)
/// and refuses the ones it measured in another state only.
#[test]
fn a_member_runs_only_in_the_not_open_states_it_was_measured_in() {
    let closed = "RR.Open(50100); RR.Close();";
    let failed_open = "asserterror RR.Open(99999999);";
    let blank_get = "B := RR.Get(Id);";
    let missed_get = "R.Id := 7; Id := R.RecordId(); B := RR.Get(Id);";
    let f = |setup: &str, call: &str| {
        run(&format!(
            "procedure F(): Text var RR: RecordRef; R2: RecordRef; KR: KeyRef; R: Record Row; Id: RecordId; B: Boolean;
            begin {setup} asserterror begin {call} end; exit(Format(RR.Number()) + '|' + GetLastErrorText() + '|' + GetLastErrorCode()); end;"
        ))
    };
    let (duplicate, key_index, find_last) = ("R2 := RR.Duplicate();", "KR := RR.KeyIndex(1);", "B := RR.FindLast();");
    for (setup, call) in [
        ("", duplicate),
        ("RR.Open(0);", duplicate),
        (closed, duplicate),
        (blank_get, duplicate),
        (missed_get, duplicate),
        (closed, key_index),
        ("RR.Close();", key_index),
        ("RR.Close(); RR.Open(0);", key_index),
        (failed_open, key_index),
        (missed_get, key_index),
        (failed_open, find_last),
        (missed_get, find_last),
        // Another form of Open(0) keeps the members main answered, and so does every closed state.
        ("RR.Open(0, true);", find_last),
        ("RR.Open(0, false);", key_index),
        ("RR.Open(0, false, CompanyName());", "B := RR.FieldCount() = 0;"),
        (failed_open, "B := RR.FindFirst();"),
        ("RR.Open(50100, true); RR.Close();", "B := RR.FindFirst();"),
    ] {
        take_hits();
        let r = f(setup, call);
        assert_eq!(
            al_testkit::text(r),
            "0|The record is not open.|RecordNotOpened",
            "{setup} {call}"
        );
        // The caller an `Open` of a missing table names is an assumption of its own; the member adds none.
        assert!(setup == failed_open || take_hits().is_empty(), "{setup} {call}");
    }
    for (setup, call) in [
        (failed_open, duplicate),
        ("RR.Open(0, true);", duplicate),
        ("RR.Open(0, false);", duplicate),
        ("RR.Open(0, false, CompanyName());", duplicate),
        ("RR.Open(0, true);", "B := RR.FindFirst();"),
        ("RR.Close(); RR.Open(0, true);", key_index),
        ("asserterror RR.Open(50100, false, 'No such company');", key_index),
        ("RR.Close();", duplicate),
        ("RR.Close(); RR.Open(0);", duplicate),
        ("RR.Open(50100); Clear(RR);", duplicate),
        ("RR.Open(50100, true); RR.Close();", duplicate),
        ("RR.Open(50100); RR.Close(); RR.Close();", duplicate),
        ("RR.Open(50100); RR.Close(); RR.Open(0);", key_index),
        (blank_get, key_index),
        (blank_get, find_last),
        (closed, "RR.FilterGroup(0);"),
        (closed, "RR.AddLoadFields(1, 2);"),
        (closed, "RR.Mark(true);"),
        (closed, "RR.MarkedOnly(true);"),
    ] {
        let r = f(setup, call);
        assert!(matches!(r, Err(Signal::Unsupported(_))), "{setup} {call}: {r:?}");
    }
}

#[test]
fn copylinks_sources_the_probe_did_not_pass_refuse() {
    for (setup, call) in [
        // A Variant that holds a Record.
        ("V := R;", "RR.CopyLinks(V);"),
        // A source with a filter, and one standing on a stored row.
        ("R.SetRange(Id, 1);", "RR.CopyLinks(R);"),
        ("R.Id := 1; R.Insert(); R.Get(1);", "RR.CopyLinks(R);"),
        ("Src.Open(50100); Src.Field(1).SetRange(1);", "RR.CopyLinks(Src);"),
    ] {
        refused(&format!(
            "procedure F(): Text var RR: RecordRef; Src: RecordRef; R: Record Row; V: Variant; begin {setup} {call} end;"
        ));
    }
}

/// The cells of corpus:"LT UH Streams After Import" are the measured shapes; each line here differs from one of them in one fact.
#[test]
fn uses_of_a_record_after_an_uncreated_import_the_probe_did_not_measure_refuse() {
    let new = "R.Id := 1; G := R.Pic.ImportStream(InS, 'icon');";
    let inserted = "R.Id := 1; R.Insert(); G := R.Pic.ImportStream(InS, 'icon');";
    for (import, call) in [
        // The state of the record the import goes into.
        ("R.Id := 1; R.Insert(false); G := R.Pic.ImportStream(InS, 'icon');", ""),
        (
            "R.Id := 1; R.Insert(); R.Get(1); G := R.Pic.ImportStream(InS, 'icon');",
            "",
        ),
        (
            "R.Id := 1; R.Insert(); Commit(); G := R.Pic.ImportStream(InS, 'icon');",
            "",
        ),
        (
            "R.Id := 1; R.Insert(); R.SetRange(Id, 1); G := R.Pic.ImportStream(InS, 'icon');",
            "",
        ),
        (
            "R.Id := 1; R.Insert(); R2.Id := 2; R2.Insert(); G := R.Pic.ImportStream(InS, 'icon');",
            "",
        ),
        ("T.Id := 1; T.Insert(); G := T.Pic.ImportStream(InS, 'icon');", ""),
        ("GR.Id := 1; GR.Insert(); G := GR.Pic.ImportStream(InS, 'icon');", ""),
        (
            "R.SetRange(Id, 1); G := R.Pic.ImportStream(InS, 'icon');",
            "B := R.Pic.HasValue();",
        ),
        (
            "GR.Id := 1; G := GR.Pic.ImportStream(InS, 'icon');",
            "B := GR.Pic.HasValue();",
        ),
        (
            "R.Id := 1; R.Insert(); R.Name := 'x'; G := R.Pic.ImportStream(InS, 'icon');",
            "",
        ),
        (
            "R.Id := 1; R.Name := 'x'; R.Insert(); G := R.Pic.ImportStream(InS, 'icon');",
            "",
        ),
        (
            "R.Id := 1; R.Insert(); R.Id := 2; G := R.Pic.ImportStream(InS, 'icon');",
            "",
        ),
        ("T.Name := 'x'; G := T.Pic.ImportStream(InS, 'icon');", ""),
        (
            "R.Name := 'x'; G := R.Pic.ImportStream(InS, 'icon');",
            "B := R.Pic.HasValue();",
        ),
        ("R.Name := 'x'; G := R.Pic.ImportStream(InS, 'icon');", "R.Insert();"),
        // The three argument form is measured for its answer only, on a new record.
        (
            "G := R.Pic.ImportStream(InS, 'icon', 'image/png');",
            "B := R.Pic.HasValue();",
        ),
        ("G := R.Pic.ImportStream(InS, 'icon', 'image/png');", "R.Insert();"),
        (
            "R.Id := 1; R.Insert(); G := R.Pic.ImportStream(InS, 'icon', 'image/png');",
            "",
        ),
        ("G := T.Pic.ImportStream(InS, 'icon', 'image/png');", ""),
        // Reads: another field, another method, the field's value itself, and the MediaId of a set outside a new record.
        (new, "N := R.Pics.Count();"),
        (new, "N := R.Id;"),
        (new, "R2.Pic := R.Pic;"),
        (new, "Txt := Format(R.Pic);"),
        (
            "R.Id := 1; R.Insert(); G := R.Pics.ImportStream(InS, 'icon');",
            "G := R.Pics.MediaId();",
        ),
        ("G := T.Pics.ImportStream(InS, 'icon');", "G := T.Pics.MediaId();"),
        // Something between the import and the read or the write.
        (new, "R.Name := 'x'; B := R.Pic.HasValue();"),
        (new, "R.Pic := R2.Pic; B := R.Pic.HasValue();"),
        (new, "R.SetRange(Id, 1); B := R.Pic.HasValue();"),
        (new, "Clear(R); B := R.Pic.HasValue();"),
        (new, "R.Insert(); B := R.Pic.HasValue();"),
        (inserted, "R.Modify(); B := R.Pic.HasValue();"),
        (new, "R.Name := 'x'; R.Insert();"),
        (new, "Commit(); B := R.Pic.HasValue();"),
        (new, "R2.Id := 2; R2.Insert(); B := R.Pic.HasValue();"),
        (new, "R2.Id := 2; R2.Insert(); R.Insert();"),
        (new, "Commit(); R.Insert();"),
        (inserted, "Commit(); R.Modify();"),
        (inserted, "R.Modify(); R.Modify();"),
        // Other forms of the write, and writes that fail.
        (new, "R.Insert(false);"),
        (new, "R.Insert(true);"),
        (new, "B := R.Insert();"),
        (new, "R.Modify();"),
        (new, "R2.Id := 1; R2.Insert(); R.Insert();"),
        (new, "R2.Id := 1; R2.Insert(); asserterror R.Insert();"),
        (inserted, "R.Modify(false);"),
        (inserted, "B := R.Modify();"),
        (inserted, "R2.Get(1); R2.Delete(); asserterror R.Modify();"),
        (inserted, "R2.Get(1); R2.Name := 'x'; R2.Modify(); R.Modify();"),
        (
            "R.Id := 1; R.Insert(); G := R.Pics.ImportStream(InS, 'icon');",
            "R.Modify();",
        ),
        ("T.Id := 1; G := T.Pic.ImportStream(InS, 'icon');", "T.Insert();"),
        // A copy of the record.
        (new, "R2 := R; R2.Insert();"),
        (new, "R2.TransferFields(R); R2.Insert();"),
        (new, "R2.Copy(R); R2.Insert();"),
        (new, "RR.GetTable(R); RR.Insert();"),
        (new, "V := R; R2 := V; R2.Insert();"),
        (new, "Keep(R);"),
        (new, "B := Has(R);"),
        // Another record written into the variable.
        (new, "R := R2; B := R.Pic.HasValue();"),
        (new, "R := R2; R.Insert();"),
        (new, "R := R; B := R.Pic.HasValue();"),
        (new, "V := R2; R := V; B := R.Pic.HasValue();"),
        (inserted, "R := R2; R.Modify();"),
        // A rollback after the Insert or after the import.
        (
            "R.Id := 1; R.Insert(); asserterror Error('x'); G := R.Pic.ImportStream(InS, 'icon');",
            "",
        ),
        (new, "asserterror Error('x'); B := R.Pic.HasValue();"),
        (new, "asserterror Error('x'); R.Insert();"),
        (inserted, "asserterror Error('x'); R.Modify();"),
        // The Insert before the import as an expression.
        (
            "R.Id := 1; if R.Insert() then; G := R.Pic.ImportStream(InS, 'icon');",
            "",
        ),
        ("R.Id := 1; B := R.Insert(); G := R.Pic.ImportStream(InS, 'icon');", ""),
        // A variable of another call, a key never assigned, a method before the import.
        ("R.Id := 1; ImportAndRead(R);", ""),
        ("GR.Id := 1; ImportAndRead(GR);", ""),
        (new, "B := HasByVar(R);"),
        ("G := R.Pic.ImportStream(InS, 'icon');", "B := R.Pic.HasValue();"),
        (
            "R.SetCurrentKey(Id); R.Id := 1; G := R.Pic.ImportStream(InS, 'icon');",
            "B := R.Pic.HasValue();",
        ),
    ] {
        refused(&format!(
            "var GR: Record Row;
            procedure F(): Text var R: Record Row; R2: Record Row; T: Record Row temporary; RR: RecordRef; V: Variant; InS: InStream; G: Guid; B: Boolean; N: Integer; Txt: Text; begin {import} {call} end;
            local procedure Keep(R: Record Row) begin R.Insert(); end;
            local procedure Has(R: Record Row): Boolean begin exit(R.Pic.HasValue()); end;
            local procedure HasByVar(var R: Record Row): Boolean begin exit(R.Pic.HasValue()); end;
            local procedure ImportAndRead(var R: Record Row) var InS: InStream; G: Guid; B: Boolean; begin G := R.Pic.ImportStream(InS, 'icon'); B := R.Pic.HasValue(); end;"
        ));
    }
}

/// The control of the test above: its two imports, used as corpus:"LT UH Streams After Import" uses them, run clean.
#[test]
fn the_measured_uses_after_an_uncreated_import_run() {
    for (call, answer) in [
        (
            "R.Id := 1; G := R.Pic.ImportStream(InS, 'icon'); T := Format(R.Pic.HasValue()); R.Insert();",
            "No",
        ),
        (
            "R.Id := 1; R.Insert(); G := R.Pic.ImportStream(InS, 'icon'); R.Modify(); R2.Get(1); T := Format(R2.Pic.HasValue());",
            "No",
        ),
        (
            "R.Id := 1; G := R.Pics.ImportStream(InS, 'icon'); T := Format(R.Pics.MediaId()); R.Insert();",
            "{00000000-0000-0000-0000-000000000000}",
        ),
    ] {
        take_hits();
        let r = run(&format!(
            "procedure F(): Text var R: Record Row; R2: Record Row; InS: InStream; G: Guid; T: Text; begin {call} exit(T); end;"
        ));
        let hits = take_hits();
        assert!(hits.is_empty(), "{call}: {hits:?}");
        assert_eq!(al_testkit::text(r), answer, "{call}");
    }
}

/// The control of the tests above: the measured shapes, built the same way, raise BC's error (or answer) instead of refusing.
#[test]
fn the_measured_shapes_run_in_this_harness() {
    for (vars, call, code) in [
        ("RR: RecordRef; B: Boolean;", "B := RR.FindLast();", "RecordNotOpened"),
        (
            "RR: RecordRef; B: Boolean;",
            "RR.Open(50100); RR.Close(); B := RR.FindFirst();",
            "RecordNotOpened",
        ),
        ("RR: RecordRef; R: Record Row;", "RR.CopyLinks(R);", "RecordNotOpened"),
        (
            "RR: RecordRef; Src: RecordRef;",
            "Src.Open(50100); RR.CopyLinks(Src);",
            "RecordNotOpened",
        ),
        (
            "RR: RecordRef; R: Record Row;",
            "RR.Open(50100); RR.Close(); RR.CopyLinks(R);",
            "RecordNotOpened",
        ),
        ("RR: RecordRef; V: Variant;", "V := ''; RR.GetTable(V);", "Conversion"),
        ("KR: KeyRef; FR: FieldRef;", "FR := KR.FieldIndex(1);", "NotInitialized"),
        ("E: XmlElement;", "E.SetAttribute('a', 'b');", "NotInitialized"),
        ("InS: InStream;", "InS.ResetPosition();", "NotInitialized"),
    ] {
        let r = run(&format!(
            "procedure F(): Text var {vars} begin asserterror begin {call} end; exit(GetLastErrorCode()); end;"
        ));
        assert_eq!(al_testkit::text(r), code, "{call}");
    }
    let r = run(
        "procedure F(): Text var R: Record Row; InS: InStream; begin exit(Format(R.Pic.ImportStream(InS, 'icon'))); end;",
    );
    assert_eq!(al_testkit::text(r), "{00000000-0000-0000-0000-000000000000}");
}

/// A copy or whole-buffer read of a record after a media import from an uncreated stream refuses, also when a later test of the
/// codeunit reaches the copy through a global (the codeunit's globals outlive a test: `L1` and `L2` stand for two tests).
#[test]
fn the_buffer_of_an_uncreated_import_is_not_handed_on_through_a_recordref_or_format() {
    for (l1, l2) in [
        // GetTable of the record (Record and Variant argument), then a field read of the copy in the same and in a later test.
        ("RR.GetTable(R); FR := RR.Field(2); G := FR.Value;", ""),
        ("RR.GetTable(R); G := RR.FieldIndex(2).Value;", ""),
        ("V := R; RR.GetTable(V); FR := RR.Field(2); G := FR.Value;", ""),
        ("GRR.GetTable(R);", "FR := GRR.Field(2); G := FR.Value;"),
        // GetTable, then SetTable into a record and Insert in a later test.
        ("GRR.GetTable(R);", "GRR.SetTable(R2); R2.Insert();"),
        // Format of the record, in the same and in a later test.
        ("T := Format(R);", ""),
        ("GR.Id := 7; G := GR.Pic.ImportStream(InS, 'icon');", "T := Format(GR);"),
    ] {
        refused(&format!(
            "var GRR: RecordRef; GR: Record Row;
            procedure F(): Text begin L1(); L2(); end;
            local procedure L1() var R: Record Row; RR: RecordRef; FR: FieldRef; V: Variant; InS: InStream; G: Guid; T: Text;
            begin R.Id := 5; G := R.Pic.ImportStream(InS, 'icon'); {l1} end;
            local procedure L2() var R2: Record Row; FR: FieldRef; G: Guid; T: Text; begin {l2} end;"
        ));
    }
}

/// ModifyAll and DeleteAll on a record after a media import from an uncreated stream run: they write no value of its buffer.
#[test]
fn modifyall_and_deleteall_on_the_record_of_an_uncreated_import_run() {
    for call in ["R.ModifyAll(Name, 'x');", "R.DeleteAll();"] {
        let r = run(&format!(
            "procedure F(): Text var R: Record Row; InS: InStream; G: Guid; begin R.Id := 1; G := R.Pic.ImportStream(InS, 'icon'); {call} exit('ran'); end;"
        ));
        assert_eq!(al_testkit::text(r), "ran", "{call}");
    }
}

/// The control of the test above: Format of a record whose mark leaves its fields readable (SetCurrentKey on a Media field, whose
/// GetTable refuses as before) keeps its answer, and GetTable of a record nobody imported into still copies it.
#[test]
fn format_and_gettable_of_records_without_a_refusing_mark_keep_their_answer() {
    let r = run("procedure F(): Text var R: Record Row; begin R.Id := 3; R.SetCurrentKey(Pic); exit(Format(R)); end;");
    assert!(al_testkit::text(r).starts_with('3'));
    refused("procedure F(): Text var R: Record Row; RR: RecordRef; begin R.SetCurrentKey(Pic); RR.GetTable(R); end;");
    let r = run(
        "procedure F(): Text var R: Record Row; RR: RecordRef; begin R.Id := 4; RR.GetTable(R); exit(Format(RR.Field(1).Value)); end;",
    );
    assert_eq!(al_testkit::text(r), "4");
}

/// The states UhUntouchedStreamsAfter.al (codeunit 66996) measures: a RecordRef after Open(0) and after Open then
/// Clear raises "The record is not open." on the never-opened members, a KeyRef that held a key raises NotInitialized on Active
/// after Clear. Each runs clean (no assumption).
#[test]
fn the_states_after_open_zero_and_clear_answer_as_measured() {
    for (setup, call, text) in [
        ("RR.Open(0);", "B := RR.FindLast();", "The record is not open."),
        (
            "RR.Open(50100); Clear(RR);",
            "T := RR.GetFilters();",
            "The record is not open.",
        ),
        (
            "RR.Open(50100); Clear(RR);",
            "KR := RR.KeyIndex(1);",
            "The record is not open.",
        ),
        (
            "RR.Open(50100); KR := RR.KeyIndex(1); Clear(KR);",
            "B := KR.Active();",
            "Microsoft.Dynamics.Nav.Runtime.NavKeyRef variable not initialized.",
        ),
    ] {
        take_hits();
        let r = run(&format!(
            "procedure F(): Text var RR: RecordRef; KR: KeyRef; B: Boolean; T: Text; N: Integer;
            begin {setup} asserterror begin {call} end; exit(GetLastErrorText() + '|' + GetLastErrorCode()); end;"
        ));
        let hits = take_hits();
        assert!(hits.is_empty(), "{setup} {call}: {hits:?}");
        let code = if text.starts_with("The record") {
            "RecordNotOpened"
        } else {
            "NotInitialized"
        };
        assert_eq!(al_testkit::text(r), format!("{text}|{code}"), "{setup} {call}");
    }
}

/// Members no probe measures after Clear and after Open(0) (FindFirst and ReadPermission are measured after Open(0),
/// corpus:"LT RUO Not Open Tests"/State_OpenZero), and the sequences around them it did not use, keep their
/// answer before the probe (a refusal): the members corpus:"LT UH Unopened RecordRef" measured on a RecordRef never opened and closed, FieldCount
/// after Clear, Clear of a RecordRef never opened, Open(0) after Clear, and a failed Open after Clear.
#[test]
fn recordref_members_not_measured_after_clear_or_open_zero_refuse() {
    for setup in ["RR.Open(0);", "RR.Open(50100); Clear(RR);"] {
        for call in [
            "B := RR.FindSet();",
            "B := RR.WritePermission();",
            "RR.CopyLinks(R);",
            "RR.CopyLinks(Src);",
        ] {
            refused(&format!(
                "procedure F(): Text var RR: RecordRef; Src: RecordRef; R: Record Row; B: Boolean; begin Src.Open(50100); {setup} {call} end;"
            ));
        }
    }
    for (setup, call) in [
        ("RR.Open(50100); Clear(RR);", "N := RR.FieldCount();"),
        ("RR.Open(50100); Clear(RR);", "B := RR.ReadPermission();"),
        ("RR.Open(50100); Clear(RR);", "B := RR.FindFirst();"),
        ("Clear(RR);", "B := RR.FindLast();"),
        ("Clear(RR);", "B := RR.FindSet();"),
        ("RR.Open(50100); Clear(RR); RR.Open(0);", "B := RR.FindLast();"),
        ("RR.Open(0); RR.Open(0);", "B := RR.FindLast();"),
        (
            "RR.Open(50100); Clear(RR); asserterror RR.Open(99999999);",
            "B := RR.FindLast();",
        ),
        ("RR.Open(50100); RR.Close(); Clear(RR);", "T := RR.GetFilters();"),
    ] {
        refused(&format!(
            "procedure F(): Text var RR: RecordRef; B: Boolean; T: Text; N: Integer; begin {setup} {call} end;"
        ));
    }
}

/// After Clear and after Open(0) a RecordRef keeps the answers main gave a RecordRef not open: Number, Format and the members of
/// corpus:"LT RfT Open" Closed_Errors. FieldCount after Open(0) is pinned (corpus:"LT RfT Open"/Open_Zero_Members) and runs clean.
#[test]
fn recordref_after_clear_or_open_zero_keeps_the_answers_of_one_not_open() {
    for setup in ["RR.Open(0);", "RR.Open(50100); Clear(RR);"] {
        let r = run(&format!(
            "procedure F(): Text var RR: RecordRef; T: Text; begin {setup}
            T := Format(RR.Number()) + '|' + Format(RR) + '|';
            asserterror T := RR.Name();
            exit(T + GetLastErrorCode()); end;"
        ));
        assert_eq!(al_testkit::text(r), "0||RecordNotOpened", "{setup}");
    }
    take_hits();
    let r = run(
        "procedure F(): Text var RR: RecordRef; N: Integer; begin RR.Open(0); asserterror N := RR.FieldCount(); exit(GetLastErrorCode()); end;",
    );
    assert_eq!(al_testkit::text(r), "RecordNotOpened");
    assert!(take_hits().is_empty());
}

/// A KeyRef after Clear: only Active is asserted by UhUntouchedStreamsAfter.al (FieldCount was observed, not asserted). FieldIndex(1), Record
/// and FieldCount refuse, and so does Active on a KeyRef cleared while it held nothing.
#[test]
fn keyref_members_not_measured_after_clear_refuse() {
    for call in ["N := KR.FieldCount();", "FR := KR.FieldIndex(1);", "R2 := KR.Record();"] {
        refused(&format!(
            "procedure F(): Text var RR: RecordRef; R2: RecordRef; KR: KeyRef; FR: FieldRef; N: Integer;
            begin RR.Open(50100); KR := RR.KeyIndex(1); Clear(KR); {call} end;"
        ));
    }
    refused("procedure F(): Text var KR: KeyRef; B: Boolean; begin Clear(KR); B := KR.Active(); end;");
}

/// A KeyRef that held a key, after Clear: UhUntouchedStreamsAfter.al measures Active only on the cleared local variable itself
/// (UhUntouchedStreamsAfter.al:285-299 `TryKeyRef`, test :418). A copy by assignment, a by-value or `var` parameter, a global and
/// an array element keep their answer before the probe (a refusal); the cleared local itself runs clean.
#[test]
fn keyref_active_after_clear_runs_only_on_the_cleared_local() {
    let setup = "RR.Open(50100); KR := RR.KeyIndex(1); Clear(KR);";
    for body in [
        format!("procedure F(): Text var RR: RecordRef; KR: KeyRef; KR2: KeyRef; B: Boolean; begin {setup} KR2 := KR; B := KR2.Active(); end;"),
        format!("procedure F(): Text var RR: RecordRef; KR: KeyRef; KR2: KeyRef; B: Boolean; begin {setup} KR2 := KR; KR := RR.KeyIndex(1); B := KR2.Active(); end;"),
        format!("procedure F(): Text var RR: RecordRef; KR: KeyRef; V: Variant; KR2: KeyRef; B: Boolean; begin {setup} V := KR; KR2 := V; B := KR2.Active(); end;"),
        format!("procedure F(): Text var RR: RecordRef; KR: KeyRef; B: Boolean; begin {setup} B := G(KR); end; procedure G(K: KeyRef): Boolean begin exit(K.Active()); end;"),
        format!("procedure F(): Text var RR: RecordRef; KR: KeyRef; B: Boolean; begin {setup} B := H(KR); end; procedure H(var K: KeyRef): Boolean begin exit(K.Active()); end;"),
        "var KR: KeyRef; procedure F(): Text var RR: RecordRef; B: Boolean; begin RR.Open(50100); KR := RR.KeyIndex(1); Clear(KR); B := KR.Active(); end;".to_string(),
        "procedure F(): Text var RR: RecordRef; KR: array[2] of KeyRef; B: Boolean; begin RR.Open(50100); KR[1] := RR.KeyIndex(1); Clear(KR[1]); B := KR[1].Active(); end;".to_string(),
    ] {
        refused(&body);
    }
    take_hits();
    let r = run(&format!(
        "procedure F(): Text var RR: RecordRef; KR: KeyRef; KR2: KeyRef; B: Boolean;
        begin {setup} KR2 := KR; asserterror B := KR.Active(); exit(GetLastErrorCode()); end;"
    ));
    assert_eq!(al_testkit::text(r), "NotInitialized");
    assert!(take_hits().is_empty());
}

/// GetTable of a Variant that holds no record on a RecordRef after Clear or Open(0): no probe measured it, so every value keeps its
/// answer before the probe (a refusal).
#[test]
fn gettable_of_a_variant_after_clear_or_open_zero_refuses() {
    for setup in ["RR.Open(50100); Clear(RR);", "RR.Open(0);"] {
        for value in ["''", "'abc'", "5", "'ALT Universal'"] {
            refused(&format!(
                "procedure F(): Text var RR: RecordRef; V: Variant; begin {setup} V := {value}; RR.GetTable(V); end;"
            ));
        }
        refused(&format!(
            "procedure F(): Text var RR: RecordRef; V: Variant; begin {setup} RR.GetTable(V); end;"
        ));
    }
}

/// GetTable of a Variant that holds a value corpus:"RRF GetTable Variant Kinds"/GetTable_VariantWithAValue_TryFunction did not hand over keeps main's refusal: false, another
/// date, a RecordId of another table, and the measured values on a RecordRef that was opened.
#[test]
fn gettable_of_a_variant_with_an_unmeasured_value_refuses() {
    for value in ["false", "DMY2Date(2, 2, 2020)", "R.RecordId()"] {
        refused(&format!(
            "procedure F(): Text var RR: RecordRef; V: Variant; R: Record Row; begin R.Id := 1; R.Insert(); V := {value}; RR.GetTable(V); end;"
        ));
    }
    for value in ["true", "G", "DMY2Date(1, 2, 2020)"] {
        refused(&format!(
            "procedure F(): Text var RR: RecordRef; V: Variant; G: Guid; begin RR.Open(50100); V := {value}; RR.GetTable(V); end;"
        ));
    }
}

/// GetTable of a Variant that holds the RecordId of table 60000 with key 1 raises the Conversion error where the probe's row
/// exists (corpus:"RRF GetTable Variant Kinds"/GetTable_VariantWithAValue_TryFunction); with no such row it keeps main's refusal.
#[test]
fn gettable_of_a_variant_record_id_needs_the_row() {
    let src = |insert: &str| {
        format!(
            "table 60000 \"ALT Universal\" {{ fields {{ field(1; \"Entry No.\"; Integer) {{ }} }} keys {{ key(PK; \"Entry No.\") {{ Clustered = true; }} }} }}
            codeunit 50101 C {{ procedure F() var RR: RecordRef; V: Variant; R: Record \"ALT Universal\"; begin
                R.\"Entry No.\" := 1; {insert} V := R.RecordId(); RR.GetTable(V); end; }}"
        )
    };
    let r = al_testkit::run_with(&src(""), "C", "F", vec![]).map(|(v, _)| v);
    assert!(matches!(r, Err(Signal::Unsupported(_))), "{r:?}");
    let r = al_testkit::run_with(&src("R.Insert();"), "C", "F", vec![]).map(|(v, _)| v);
    assert!(matches!(&r, Err(Signal::Error(e)) if e.code == "Conversion"), "{r:?}");
}
