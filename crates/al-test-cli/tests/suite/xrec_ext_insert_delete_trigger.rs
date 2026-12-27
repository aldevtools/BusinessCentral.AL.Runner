//! xRec in a table extension's insert and delete triggers (al-runner issue 8986). Outside the call shapes
//! `al-vm` `records/insert_delete_xrec.rs` serves (assumption `xrec-insert-delete-call`, corpus PR 1794), every read of it refuses
//! (`records/ext_trigger_xrec.rs`); main once gave `OnAfterInsert` the blank xRec of a plain call, a wrong value. The unmeasured
//! shape here is an `Insert(true)` on a record with a key that is not declared (`SetCurrentKey(Serial)`; the probe sets only declared
//! keys, XRecInsDelTests.al:881). Each test reaches one reader of the mark (`Get` and `Count` too); the triggers that do not read
//! xRec, and the pinned `OnAfterModify` (corpus:"TXT Table Trigger Tests"/TableExt_Procedure_RecIsTheExtendedRow_PassedOnAndXRec), still run, and so do
//! the methods that read neither its buffer nor its view (`TableCaption`, `FieldNo`, `FieldCaption`). In the measured call the
//! reads the probe runs (a field, `Get`, `Count`) run and the rest refuse.
use al_builtins::assumptions::Assumption;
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
    var Mode: Codeunit "Z Mode"; Other: Record "Z Row"; Via: Codeunit "Z Via";
    begin
        case Mode.Get() of
            'read': Mode.Add(Format(xRec.Serial));
            'rec': Mode.Add(Format(Rec.Serial));
            'proc': Mode.Add(Format(Rec.BaseX()));
            'cuproc': Mode.Add(Format(Via.BaseX(Rec)));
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
    var Mode: Codeunit "Z Mode";
    begin
        Quiet(How);
        exit(Mode.Take());
    end;

    procedure Quiet(How: Text)
    var Mode: Codeunit "Z Mode"; Row: Record "Z Row";
    begin
        Row.DeleteAll();
        Mode.Set(How);
        Row.Id := 1; Row.Validate(Serial, 42);
        Row.Insert(true);
        if How = 'delete' then Row.Delete(true);
        if How = 'modify' then begin Row.Serial := 43; Row.Modify(true); end;
    end;
}
codeunit 50422 "Z LogUnread" { Subtype = Test; [Test] procedure T() var S: Codeunit "Z Steps"; begin S.Quiet('read'); end; }
codeunit 50420 "Z Via" { procedure BaseX(var R: Record "Z Row"): Integer begin exit(R.BaseX()); end; }
codeunit 50421 "Z CuProc" { Subtype = Test; [Test] procedure T() var S: Codeunit "Z Steps"; begin S.Run('cuproc'); end; }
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

/// `SRC` with the insert made on a key that is not declared: no measured call, main's refusing xRec.
fn run_unmeasured(codeunit: &str) -> Vec<(String, Outcome)> {
    al_testkit::outcomes_in(
        &SRC.replace("Row.Insert(true);", "Row.SetCurrentKey(Serial); Row.Insert(true);"),
        codeunit,
    )
}

const MARK: &str = "xRec in a table extension's insert or delete trigger";

#[test]
fn every_reader_of_the_ext_trigger_xrec_refuses() {
    for codeunit in ["Z Read", "Z Copy", "Z Write", "Z Delete", "Z Get", "Z Count"] {
        let o = run_unmeasured(codeunit);
        assert!(
            matches!(o.as_slice(), [(_, Outcome::NotRun(why))] if why.contains(MARK)),
            "{codeunit}: {o:?}"
        );
    }
}

/// `SRC` with test codeunits that check the value: the xRec of the running Insert, 42, on a key that is not declared and after a
/// record method on Rec (`touched`), for a procedure called on Rec, one a codeunit calls, and a Validate its code nests (BC 28.5,
/// standalone cells "ZT Values"/Ext_key_proc, Ext_key_cuproc, Ext_key_validate, Ext_touched_proc, Ext_touched_cuproc, Ext_touched_validate).
#[test]
fn a_procedure_reads_the_insert_xrec_where_the_ext_trigger_itself_refuses() {
    let key = SRC.replace("Row.Insert(true);", "Row.SetCurrentKey(Serial); Row.Insert(true);");
    let touched = SRC.replace(
        "trigger OnInsert() begin end;",
        "trigger OnInsert() begin if Rec.IsEmpty() then; end;",
    );
    for src in [key, touched] {
        for how in ["proc", "cuproc", "validate"] {
            let test = format!(
                "codeunit 50440 \"Z Value\" {{ Subtype = Test; [Test] procedure T() var S: Codeunit \"Z Steps\"; \
                 begin if S.Run('{how}') <> '42' then Error('got ' + S.Run('{how}')); end; }}"
            );
            let o = al_testkit::outcomes_and_marks_in(&format!("{src}{test}"), "Z Value");
            assert!(
                matches!(o.as_slice(), [(_, Outcome::Pass, marks)] if marks.contains(&Assumption::XrecInnermostOperation)),
                "{how}: {o:?}"
            );
        }
    }
}

/// A table whose insert and delete triggers change Rec (42 at the call, 142 from then on) and read xRec in the way `Z Um Mode`
/// names: `V` a Validate directly in the trigger, `VV` one whose OnValidate calls a table procedure that nests another, `P` `Rec.Proc()`.
const UNMEASURED: &str = r#"
table 50450 "Z Um Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Mirror; Integer) { trigger OnValidate() var Mode: Codeunit "Z Um Mode"; begin Mode.Note(xRec.Serial); end; }
        field(4; Twice; Integer) { trigger OnValidate() begin Rec.Serial += 1000; Rec.ProcValidate(); end; }
    }
    keys { key(PK; Id) { Clustered = true; } }
    procedure Proc() var Mode: Codeunit "Z Um Mode"; begin Mode.Note(xRec.Serial); end;
    procedure ProcValidate() begin Rec.Validate(Mirror, 5); end;
    trigger OnInsert() var Mode: Codeunit "Z Um Mode"; Via: Codeunit "Z Um Via";
    begin
        if not Mode.At('OI') then exit;
        Rec.Serial += 100;
        case Mode.How() of 'V': Rec.Validate(Mirror, 5); 'VV': Rec.Validate(Twice, 5); 'P': Rec.Proc(); 'CP': Via.Proc(Rec); end;
    end;
}
tableextension 50451 "Z Um Row Ext" extends "Z Um Row"
{
    trigger OnBeforeInsert() var Mode: Codeunit "Z Um Mode"; begin if Mode.Touch() then if Rec.IsEmpty() then; end;
    trigger OnBeforeDelete() var Mode: Codeunit "Z Um Mode";
    begin
        if Mode.Touch() then if Rec.IsEmpty() then;
        if not Mode.At('BD') then exit;
        Rec.Serial += 100;
        Rec.Validate(Mirror, 5);
    end;
    trigger OnAfterInsert() var Mode: Codeunit "Z Um Mode";
    begin
        if not Mode.At('AI') then exit;
        Rec.Serial += 100;
        case Mode.How() of 'V': Rec.Validate(Mirror, 5); 'VV': Rec.Validate(Twice, 5); end;
    end;
}
codeunit 50452 "Z Um Mode"
{
    SingleInstance = true;
    var Where: Text; Reader: Text; Log: Text; Touched: Boolean;
    procedure Start(var Row: Record "Z Um Row"; T: Text; R: Text; Touch: Boolean) var All: Record "Z Um Row";
    begin All.DeleteAll(); Where := T; Reader := R; Touched := Touch; Log := ''; Row.Id := 1; Row.Serial := 42; end;
    procedure At(T: Text): Boolean begin exit(Where = T); end;
    procedure How(): Text begin exit(Reader); end;
    procedure Touch(): Boolean begin exit(Touched); end;
    procedure Note(V: Integer) begin Log += Format(V) + ';'; end;
    procedure Check(Expected: Text) begin if Log <> Expected then Error('got ' + Log); end;
}
codeunit 50455 "Z Um Via" { procedure Proc(var Row: Record "Z Um Row") begin Row.Proc(); end; }
page 50457 "Z Um Card"
{
    PageType = Card; SourceTable = "Z Um Row"; DelayedInsert = true;
    layout { area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } field(Serial; Rec.Serial) { ApplicationArea = All; } } }
}
codeunit 50453 "Z Um Page"
{
    Subtype = Test;
    var Mode: Codeunit "Z Um Mode";
    [Test] procedure Page_OI_P() begin Insert('P'); Mode.Check('0;'); end;
    [Test] procedure Page_OI_CP() begin Insert('CP'); end;
    local procedure Insert(R: Text) var Row: Record "Z Um Row"; Card: TestPage "Z Um Card";
    begin Mode.Start(Row, 'OI', R, false); Card.OpenNew(); Card.Id.SetValue(1); Card.Serial.SetValue(42); Card.Close(); end;
}
codeunit 50454 "Z Um With"
{
    Subtype = Test;
    var Mode: Codeunit "Z Um Mode";
    [Test] procedure Plain_OI_VV() var Row: Record "Z Um Row"; begin Mode.Start(Row, 'OI', 'VV', false); Row.Insert(true); Mode.Check('42;'); end;
    [Test] procedure Plain_AI_VV() var Row: Record "Z Um Row"; begin Mode.Start(Row, 'AI', 'VV', false); Row.Insert(true); Mode.Check('42;'); end;
    [Test] procedure Mark_OI_V() var Row: Record "Z Um Row"; begin Mode.Start(Row, 'OI', 'V', false); Row.Mark(true); Row.Insert(true); Mode.Check('42;'); end;
    [Test] procedure Mark_OI_P() var Row: Record "Z Um Row"; begin Mode.Start(Row, 'OI', 'P', false); Row.Mark(true); Row.Insert(true); Mode.Check('42;'); end;
    [Test] procedure Try_AI_V() var Row: Record "Z Um Row"; begin Mode.Start(Row, 'AI', 'V', false); TryInsert(Row); Mode.Check('42;'); end;
    [Test] procedure Ref_AI_V() var Row: Record "Z Um Row"; Ref: RecordRef;
    begin Mode.Start(Row, 'AI', 'V', false); Ref.GetTable(Row); Ref.Insert(true); Mode.Check('42;'); end;
    [Test] procedure Ref_BD_V() var Row: Record "Z Um Row"; Ref: RecordRef;
    begin Mode.Start(Row, 'BD', 'V', false); Row.Insert(); Ref.GetTable(Row); Ref.Delete(true); Mode.Check('42;'); end;
    [Test] procedure TryAll_BD_V() var Row: Record "Z Um Row"; begin Mode.Start(Row, 'BD', 'V', false); Row.Insert(); TryDeleteAll(Row); Mode.Check('42;'); end;
    [Test] procedure Touch_OI_V() var Row: Record "Z Um Row"; begin Mode.Start(Row, 'OI', 'V', true); Row.Insert(true); Mode.Check('42;'); end;
    [Test] procedure Touch_OI_P() var Row: Record "Z Um Row"; begin Mode.Start(Row, 'OI', 'P', true); Row.Insert(true); Mode.Check('42;'); end;
    [Test] procedure Touch_OI_CP() var Row: Record "Z Um Row"; begin Mode.Start(Row, 'OI', 'CP', true); Row.Insert(true); Mode.Check('42;'); end;
    [Test] procedure Try_OI_V() var Row: Record "Z Um Row"; begin Mode.Start(Row, 'OI', 'V', false); TryInsert(Row); Mode.Check('42;'); end;
    [Test] procedure Touch_BD_V() var Row: Record "Z Um Row";
    begin Mode.Start(Row, 'BD', 'V', true); Row.Insert(); Row.Get(1); Row.Delete(true); Mode.Check('42;'); end;
    [Test] procedure Temp_OI_P() var Row: Record "Z Um Row" temporary; begin Mode.Start(Row, 'OI', 'P', false); Row.Insert(true); Mode.Check('42;'); end;
    [TryFunction] local procedure TryInsert(var R: Record "Z Um Row") begin R.Insert(true); end;
    [TryFunction] local procedure TryDeleteAll(var R: Record "Z Um Row") begin R.DeleteAll(true); end;
}
"#;

/// Every test of `codeunit` passes with the flag of the rule of the innermost operation.
fn assert_flagged_by_the_rule(codeunit: &str, tests: usize) {
    let o = al_testkit::outcomes_and_marks_in(UNMEASURED, codeunit);
    assert_eq!(o.len(), tests, "{o:?}");
    let wrong: Vec<_> = (o.iter())
        .filter(|(_, outcome, marks)| {
            !matches!(outcome, Outcome::Pass) || !marks.contains(&Assumption::XrecInnermostOperation)
        })
        .collect();
    assert!(wrong.is_empty(), "{wrong:#?}");
}

/// An insert that a page makes is not the rule's: BC gives the page's own xRec there (0 at a new record, BC 28.5). `Rec.Proc()` in
/// the table's own OnInsert reads that 0 without the rule's flag, and a codeunit that calls the procedure refuses.
#[test]
fn a_page_insert_is_not_answered_by_the_innermost_operation() {
    let o = al_testkit::outcomes_and_marks_in(UNMEASURED, "Z Um Page");
    let [(_, proc, marks), (_, codeunit, _)] = o.as_slice() else {
        panic!("{o:?}")
    };
    assert!(
        matches!(proc, Outcome::Pass) && !marks.contains(&Assumption::XrecInnermostOperation),
        "{o:?}"
    );
    assert!(
        matches!(codeunit, Outcome::NotRun(why) if why.contains("called through other code")),
        "{o:?}"
    );
}

/// The rule answers with Rec at the call (42) in every trigger of an insert or delete statement, and the test is flagged: the
/// call in a TryFunction, on a RecordRef, a marked or a temporary record, a row of a `DeleteAll(true)`, a record method on Rec in the
/// extension's OnBefore trigger, and a Validate nested in a Validate of the trigger through a table procedure (all measured on BC 28.5).
#[test]
fn the_rule_flags_its_answer_in_every_trigger_of_a_statement() {
    assert_flagged_by_the_rule("Z Um With", 14);
}

/// The measured call (corpus PR 1794): a field read (:595), `Delete(true)` (:513), `Get` (:284) and `Count` (:262) of the extension
/// trigger's xRec run; a table procedure called on Rec straight from the trigger runs with the call's copy (assumption
/// `xrec-copy-at-call`, corpus PR 1912 XRecRecMethodsSTests.al:1162 `S_Ins_E1AI_TableProc`), and so does a Validate in it, whose
/// OnValidate gets the procedure's xRec (corpus:"XTC XRec Through Cu Tests"/OnInsert_RecProcValidates `OnInsert_RecProcValidates`); a
/// field write runs (corpus PR 2478 XRecActsTests.al), and so does a table procedure called through a codeunit (BC 28.5: 42).
/// `Copy(xRec)` runs and flags the test `xrec-rec-one-view`: corpus PR 2490 (open), the OnAfterInsert cells of codeunit
/// "XOV Tests", copy the xRec of this trigger.
#[test]
fn in_the_measured_call_the_probed_reads_run_and_the_rest_refuse() {
    for codeunit in [
        "Z Read",
        "Z Delete",
        "Z Get",
        "Z Count",
        "Z Proc",
        "Z Validate",
        "Z Write",
        "Z CuProc",
    ] {
        let o = run(codeunit);
        assert!(matches!(o.as_slice(), [(_, Outcome::Pass)]), "{codeunit}: {o:?}");
    }
    let copied = al_testkit::outcomes_and_marks_in(SRC, "Z Copy");
    assert!(
        matches!(copied.as_slice(), [(_, Outcome::Pass, marks)] if marks.contains(&Assumption::XRecRecOneView)),
        "Z Copy: {copied:?}"
    );
}

/// A `DeleteAll` row: the views are not made one, so a filter set on xRec in the row's OnDelete records no `xrec-rec-one-view`
/// (the rows `TV_DeleteAll_*` of codeunit 88802 pass on main without it). The same trigger under `Delete(true)` records it.
#[test]
fn a_delete_all_row_records_no_one_view() {
    let src = r#"
table 50430 "Z Bulk"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
    trigger OnDelete()
    var Seen: Text;
    begin
        xRec.SetRange(Id, 1);
        Seen := GetFilters();
    end;
}
codeunit 50431 "Z Bulk All" { Subtype = Test;
    [Test] procedure T() var R: Record "Z Bulk"; begin R.Id := 1; R.Insert(); R.SetFilter(Id, '1..9'); R.DeleteAll(true); end; }
codeunit 50432 "Z Bulk One" { Subtype = Test;
    [Test] procedure T() var R: Record "Z Bulk"; begin R.Id := 1; R.Insert(); R.SetFilter(Id, '1..9'); R.Delete(true); end; }
"#;
    for (codeunit, one_view) in [("Z Bulk All", false), ("Z Bulk One", true)] {
        let o = al_testkit::outcomes_and_marks_in(src, codeunit);
        assert!(
            matches!(o.as_slice(), [(_, Outcome::Pass, marks)] if marks.contains(&Assumption::XRecRecOneView) == one_view),
            "{codeunit}: {o:?}"
        );
    }
}

/// A page with no page trigger shares Rec's view with xRec in its control triggers, its actions and OnQueryClosePage.
#[test]
fn page_code_of_a_page_without_page_triggers_has_one_view() {
    let src = r#"
table 50440 "Z View"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
page 50440 "Z View Card"
{
    SourceTable = "Z View";
    layout { area(content) { field(Id; Rec.Id)
    {
        trigger OnValidate()
        begin
            xRec.SetRange(Id, 1);
            if Rec.GetFilters() = '' then Error('OnValidate');
            Rec.Reset();
        end;
    } } }
    actions { area(processing) { action(Act)
    {
        trigger OnAction()
        begin
            Rec.SetRange(Id, 2);
            if xRec.GetFilters() = '' then Error('OnAction');
            Rec.Reset();
        end;
    } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        xRec.SetRange(Id, 3);
        if Rec.GetFilters() = '' then Error('OnQueryClosePage');
    end;
}
codeunit 50441 "Z View Tests" { Subtype = Test;
    [Test] procedure T() var R: Record "Z View"; P: TestPage "Z View Card";
    begin R.Id := 1; R.Insert(); P.OpenEdit(); P.Id.SetValue(1); P.Act.Invoke(); P.Close(); end; }
"#;
    let o = al_testkit::outcomes_in(src, "Z View Tests");
    assert!(matches!(o.as_slice(), [(_, Outcome::Pass)]), "{o:?}");
}

#[test]
fn a_trigger_that_does_not_read_xrec_and_the_pinned_after_modify_run() {
    for codeunit in ["Z Rec", "Z Modify", "Z Caption"] {
        let o = run(codeunit);
        assert!(matches!(o.as_slice(), [(_, Outcome::Pass)]), "{codeunit}: {o:?}");
    }
}

/// The refusal names the first fact of the measured call shape that does not hold (diagnostics, ADR-009; al-runner issue
/// 6924): the same refusal, one text per fact (`records/ext_trigger_xrec.rs` `ExtXrecMiss`).
#[test]
fn the_refusal_names_the_fact_that_failed() {
    let not_run = |o: &[(String, Outcome)], fact: &str| {
        assert!(
            matches!(o, [(_, Outcome::NotRun(why))] if why.contains(MARK) && why.contains(fact)),
            "{fact}: {o:?}"
        );
    };
    not_run(
        &run_unmeasured("Z Read"),
        "(an adhoc key or descending order on the record)",
    );
    // The frames that hold an `Insert(true)` statement are no fact of the call (corpus PR 1910, merged, not pinned:
    // tableextension/general/LTXRFFramesTests.Codeunit.al, header "the frame makes no difference"; assumption
    // `xrec-insert-delete-call`): a procedure that declares an attribute below the statement serves.
    let attribute = SRC.replace("    procedure Run(How", "    [NonDebuggable] procedure Run(How");
    let o = al_testkit::outcomes_in(&attribute, "Z Read");
    assert!(matches!(o.as_slice(), [(_, Outcome::Pass)]), "attribute frame: {o:?}");
    let touched = SRC.replace(
        "trigger OnInsert() begin end;",
        "trigger OnInsert() begin if Rec.IsEmpty() then; end;",
    );
    not_run(
        &al_testkit::outcomes_in(&touched, "Z Read"),
        "(a record method ran on Rec since the call)",
    );
}

/// The xRec an extension's trigger reads goes into a SingleInstance codeunit's log (corpus "XB XSM Item Ext" into "XA XSM Log"):
/// a test that never reads the log passes clean; one that reads it passes flagged (`xrec-insert-delete-call`). The mark follows the
/// value the trigger wrote.
#[test]
fn the_mark_of_a_read_xrec_follows_the_log_the_trigger_wrote() {
    use al_builtins::assumptions::Assumption::XRecInsertDeleteCall;
    let marks = |codeunit: &str| {
        let o = al_testkit::outcomes_and_marks_in(SRC, codeunit);
        assert!(matches!(o.as_slice(), [(_, Outcome::Pass, _)]), "{codeunit}: {o:?}");
        o[0].2.contains(&XRecInsertDeleteCall)
    };
    assert!(!marks("Z LogUnread"), "the log is never read");
    assert!(marks("Z Read"), "the test takes the log");
}

/// A trigger that also writes Rec (what the test can read from the row) or a record of a table (a row the test can read) keeps
/// the mark at once, whether or not the log is read.
#[test]
fn a_trigger_that_writes_more_than_the_log_keeps_the_mark() {
    use al_builtins::assumptions::Assumption::XRecInsertDeleteCall;
    let rec_write = SRC.replace(
        "'read': Mode.Add(Format(xRec.Serial));",
        "'read': begin Mode.Add(Format(xRec.Serial)); Rec.Mirror := xRec.Serial; end;",
    );
    let row_write = SRC.replace(
        "'read': Mode.Add(Format(xRec.Serial));",
        "'read': begin Mode.Add(Format(xRec.Serial)); Other.Id := 7; Other.Serial := xRec.Serial; Other.Insert(); end;",
    );
    for (what, src) in [("Rec", rec_write), ("a row", row_write)] {
        let o = al_testkit::outcomes_and_marks_in(&src, "Z LogUnread");
        assert!(
            matches!(o.as_slice(), [(_, Outcome::Pass, m)] if m.contains(&XRecInsertDeleteCall)),
            "{what}: {o:?}"
        );
    }
}

/// One xRec with two assumptions keeps both ids: the Validate an extension's OnAfterInsert starts has the copy of assumption
/// `xrec-copy-at-call` (the id main gives a read in that OnValidate itself), and a SingleInstance codeunit hands it on to a
/// table procedure (`xrec-innermost-operation`, corpus PR 2671).
#[test]
fn an_unmeasured_step_on_an_assumed_xrec_keeps_both_ids() {
    let src = r#"
codeunit 50440 "Z Single" { SingleInstance = true;
    procedure Read(var R: Record "Z Both") begin R.ReadX(); end; }
codeunit 50441 "Z Plain" { procedure Read(var R: Record "Z Both") begin R.ReadX(); end; }
table 50440 "Z Both"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Mirror; Integer)
        {
            trigger OnValidate()
            var S: Codeunit "Z Single"; P: Codeunit "Z Plain";
            begin
                if Rec.Mirror = 1 then S.Read(Rec) else P.Read(Rec);
            end;
        }
        field(3; Seen; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
    procedure ReadX() begin Rec.Seen := xRec.Id; end;
}
tableextension 50440 "Z Both Ext" extends "Z Both"
{
    fields { field(50440; Step; Integer) { } }
    trigger OnAfterInsert() begin Rec.Validate(Mirror, Rec.Step); end;
}
codeunit 50442 "Z Both Single" { Subtype = Test;
    [Test] procedure T() var R: Record "Z Both"; begin R.Id := 7; R.Step := 1; R.Insert(true); if R.Seen <> 7 then Error('%1', R.Seen); end; }
codeunit 50443 "Z Both Plain" { Subtype = Test;
    [Test] procedure T() var R: Record "Z Both"; begin R.Id := 7; R.Step := 2; R.Insert(true); if R.Seen <> 7 then Error('%1', R.Seen); end; }
"#;
    for codeunit in ["Z Both Single", "Z Both Plain"] {
        let o = al_testkit::outcomes_and_marks_in(src, codeunit);
        assert!(
            matches!(o.as_slice(), [(_, Outcome::Pass, marks)] if marks.contains(&Assumption::XrecInnermostOperation)
                && marks.contains(&Assumption::XrecCopyAtCall)),
            "{codeunit}: {o:?}"
        );
    }
}
