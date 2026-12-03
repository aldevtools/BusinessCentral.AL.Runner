//! xRec in a table extension's insert and delete triggers (al-runner issue 8986): the operation's one xRec (al-vm
//! `records/xrec.rs`, assumption `xrec-one-per-operation`, corpus PR 1864). Each test reaches one reader of it (a field read,
//! a copy, a write, `Delete`, `Get`, `Count`); each runs and flags the test, also for an `Insert(true)` on a key that is not
//! declared. A table procedure called on Rec straight from the trigger (not the chain of corpus PR 1794 through a local
//! procedure of the extension) keeps main's refusing xRec, as does a Validate in it. The triggers that do not read xRec, and the pinned `OnAfterModify`
//! (table-objects/extensions/TestTableExtensionTableTriggers_Tests.al:183), run unflagged.
use al_testrun::Outcome;

const SRC: &str = r#"
codeunit 50400 "Z Mode" { SingleInstance = true; var M: Text; Log: Text;
    procedure Set(V: Text) begin M := V; Log := ''; end; procedure Get(): Text begin exit(M); end;
    procedure Add(V: Text) begin Log += V; end; procedure Take(): Text begin exit(Log); end; }
table 50401 "Z Row"
{
    fields { field(1; Id; Integer) { } field(2; Serial; Integer) { }
        field(3; Mirror; Integer) { trigger OnValidate() var Mode: Codeunit "Z Mode"; begin Mode.Add(Format(xRec.Serial)); end; } }
    keys { key(PK; Id) { Clustered = true; } }
    procedure BaseX(): Integer begin exit(xRec.Serial); end;
    procedure SetMirror(V: Integer) begin Validate(Mirror, V); end;
}
tableextension 50402 "Z Ext" extends "Z Row"
{
    trigger OnBeforeInsert() begin end;
    trigger OnInsert() begin end;
    trigger OnBeforeDelete() begin end;
    trigger OnAfterDelete() begin end;
    trigger OnAfterInsert()
    var Mode: Codeunit "Z Mode"; Other: Record "Z Row";
    begin
        case Mode.Get() of
            'read': Mode.Add(Format(xRec.Serial));
            'rec': Mode.Add(Format(Rec.Serial));
            'proc': Mode.Add(Format(Rec.BaseX()));
            'copy': begin Other.Copy(xRec); Mode.Add('c'); end;
            'write': begin xRec.Serial := 1; Mode.Add('w'); end;
            'get': begin xRec.Get(Rec.Id); Mode.Add(Format(xRec.Serial)); end;
            'count': Mode.Add(Format(xRec.Count()));
            'validate': Rec.SetMirror(5);
            'caption': Mode.Add(xRec.TableCaption() + Format(xRec.FieldNo(Serial)) + xRec.FieldCaption(Serial));
        end;
    end;
    trigger OnDelete()
    var Mode: Codeunit "Z Mode";
    begin
        if Mode.Get() = 'delete' then Mode.Add(Format(xRec.Serial));
    end;
    trigger OnAfterModify()
    var Mode: Codeunit "Z Mode";
    begin
        if Mode.Get() = 'modify' then Mode.Add(Format(xRec.Serial));
    end;
}
codeunit 50403 "Z Steps"
{
    procedure Run(How: Text): Text
    var Mode: Codeunit "Z Mode"; Row: Record "Z Row";
    begin
        Row.DeleteAll();
        Mode.Set(How);
        Row.Id := 1; Row.Validate(Serial, 42);
        Row.Insert(true);
        if How = 'delete' then Row.Delete(true);
        if How = 'modify' then begin Row.Serial := 43; Row.Modify(true); end;
        exit(Mode.Take());
    end;
}
codeunit 50404 "Z Read" { Subtype = Test; [Test] procedure T() var S: Codeunit "Z Steps"; begin S.Run('read'); end; }
codeunit 50405 "Z Proc" { Subtype = Test; [Test] procedure T() var S: Codeunit "Z Steps"; begin S.Run('proc'); end; }
codeunit 50406 "Z Copy" { Subtype = Test; [Test] procedure T() var S: Codeunit "Z Steps"; begin S.Run('copy'); end; }
codeunit 50407 "Z Write" { Subtype = Test; [Test] procedure T() var S: Codeunit "Z Steps"; begin S.Run('write'); end; }
codeunit 50408 "Z Delete" { Subtype = Test; [Test] procedure T() var S: Codeunit "Z Steps"; begin S.Run('delete'); end; }
codeunit 50411 "Z Get" { Subtype = Test; [Test] procedure T() var S: Codeunit "Z Steps"; begin S.Run('get'); end; }
codeunit 50412 "Z Count" { Subtype = Test; [Test] procedure T() var S: Codeunit "Z Steps"; begin S.Run('count'); end; }
codeunit 50413 "Z Validate" { Subtype = Test; [Test] procedure T() var S: Codeunit "Z Steps"; begin S.Run('validate'); end; }
codeunit 50414 "Z Caption" { Subtype = Test;
    [Test] procedure T() var S: Codeunit "Z Steps"; begin if S.Run('caption') <> 'Z Row2Serial' then Error('other'); end; }
codeunit 50409 "Z Rec" { Subtype = Test;
    [Test] procedure T() var S: Codeunit "Z Steps"; begin if S.Run('rec') <> '42' then Error('other'); end; }
codeunit 50410 "Z Modify" { Subtype = Test;
    [Test] procedure T() var S: Codeunit "Z Steps"; begin if S.Run('modify') <> '43' then Error('other'); end; }
"#;

fn run(codeunit: &str) -> Vec<(String, Outcome)> {
    al_testkit::outcomes_in(SRC, codeunit)
}

/// The readers of the extension trigger's xRec (al-vm `records/xrec.rs`, assumption `xrec-one-per-operation`): in the call
/// corpus PR 1864 measures (XRecWholeTests.al Row_Fresh_InsertTrue:177, Row_Fresh_DeleteTrue:284) and with the insert on a key
/// that is not declared, each runs and is flagged.
#[test]
fn every_reader_of_the_ext_trigger_xrec_runs_flagged() {
    use al_builtins::assumptions::Assumption::XrecOnePerOperation as A;
    let mut wrong = Vec::new();
    for codeunit in ["Z Read", "Z Copy", "Z Write", "Z Delete", "Z Get", "Z Count"] {
        for src in [
            SRC.to_string(),
            SRC.replace("Row.Insert(true);", "Row.SetCurrentKey(Serial); Row.Insert(true);"),
        ] {
            let o = al_testkit::outcomes_and_marks_in(&src, codeunit);
            if !matches!(o.as_slice(), [(_, Outcome::Pass, m)] if m.as_slice() == [A]) {
                wrong.push(format!("{codeunit}: {o:?}"));
            }
        }
    }
    assert!(wrong.is_empty(), "{}", wrong.join("\n"));
}

/// A table procedure called on Rec straight from the extension trigger (`Rec.BaseX()`), and a Validate in one whose trigger
/// reads xRec (`Rec.SetMirror`): main's refusing xRec (`running_call_xrec.rs`); corpus PR 1794 measures only the call through
/// a local procedure of the extension (al-vm `records/nested_validate.rs` `ext_trigger_local_call`).
#[test]
fn a_procedure_or_validate_the_ext_trigger_calls_keeps_mains_refusal() {
    for (codeunit, src) in ["Z Proc", "Z Validate"].into_iter().flat_map(|c| {
        [
            (c, SRC.to_string()),
            (
                c,
                SRC.replace("Row.Insert(true);", "Row.SetCurrentKey(Serial); Row.Insert(true);"),
            ),
        ]
    }) {
        let o = al_testkit::outcomes_in(&src, codeunit);
        assert!(
            matches!(o.as_slice(), [(_, Outcome::NotRun(why))] if why.contains("xRec in a table extension's insert or delete trigger")),
            "{codeunit}: {o:?}"
        );
    }
}

#[test]
fn a_trigger_that_does_not_read_xrec_and_the_pinned_after_modify_run() {
    for codeunit in ["Z Rec", "Z Modify", "Z Caption"] {
        let o = run(codeunit);
        assert!(matches!(o.as_slice(), [(_, Outcome::Pass)]), "{codeunit}: {o:?}");
    }
}
