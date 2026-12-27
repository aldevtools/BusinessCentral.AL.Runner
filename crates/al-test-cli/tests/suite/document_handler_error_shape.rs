//! The close of a Document with hidden parts after its ModalPageHandler raised an error (al-runner issue 7473) runs only in
//! the shape of corpus:"CEM Document Tests" (crates/al-vm/src/pages/document_handler_error.rs
//! `document_close_pinned`). "D Doc" is page CEM Doc of corpus:page:"CEM Doc" with other names: it closes as the corpus
//! pins it. Every page that differs from it in one fact (no part, one part, `Editable = false`, `ModifyAllowed = false`,
//! `CurrPage.Update(false)`, an OnValidate that raises, one more trigger) and every handler outside the pinned modes
//! (al-runner PR 7816 review, round 3) keeps main's behavior: main's result where main ran it, else a refusal.

use al_testrun::Outcome;

const HEAD: &str = r#"
table 50500 "D Code" { fields { field(1; "Code"; Code[10]) { } } keys { key(PK; "Code") { } } }
table 50501 "D Row"
{
    fields { field(1; "Code"; Code[10]) { } field(2; Name; Text[30]) { } field(3; Note; Text[30]) { } field(4; Ref; Code[10]) { TableRelation = "D Code"; } }
    keys { key(PK; "Code") { } }
    trigger OnModify() var L: Codeunit "D Log"; begin L.Add('T-mod ' + Rec.Name); if Rec.Name = 'FAILMOD' then Error('table modify refused'); end;
}
table 50502 "D Line"
{
    fields { field(1; DocCode; Code[10]) { } field(2; LineNo; Integer) { } field(3; Qty; Decimal) { } field(4; Pieces; Integer) { } }
    keys { key(PK; DocCode, LineNo) { } }
    trigger OnModify() var L: Codeunit "D Log"; begin L.Add('L-mod'); L.Refuse(Rec.Qty = -1); if Rec.Pieces = -1 then Error('line modify refused'); end;
}
codeunit 50506 "D Fail" { trigger OnRun() begin Error('unrelated'); end; }
codeunit 50503 "D Log"
{
    SingleInstance = true;
    var L: Text; F: Text;
    procedure Set(NF: Text) begin F := NF; L := ''; end;
    procedure Add(T: Text) begin L += T + '; '; end;
    procedure Take(): Text var T: Text; begin T := L; L := ''; exit(T); end;
    procedure Query(A: Action): Boolean begin Add('Q ' + Format(A)); if F = 'query' then Error('query error'); if F = 'veto' then exit(false); exit(true); end;
    procedure Refuse(Now: Boolean) var R: Record "D Row"; begin if not Now then exit; if F = 'empty' then Error(''); if F = 'area' then ApplicationArea('#D'); if F = 'storage' then IsolatedStorage.Set('k', 'v'); if F = 'lock' then R.LockTable(); if F = 'delete' then begin R.SetRange("Code", 'NONE'); R.DeleteAll(); end; if F = 'read' then if R.FindFirst() then; if F = 'info' then Error(ErrorInfo.Create('line modify refused')); if F = 'commit' then begin R."Code" := 'W'; R.Insert(); Commit(); end; if F = 'write' then begin R."Code" := 'W'; R.Insert(); end; Error('line modify refused'); end;
    procedure Closed() begin Add('C'); if F = 'close' then Error('close error'); end;
}
codeunit 50509 "D Manual" { EventSubscriberInstance = Manual; }
page 50504 "D Lines" { PageType = ListPart; SourceTable = "D Line"; layout { area(Content) { repeater(R) { field(LineNo; Rec.LineNo) { } field(Qty; Rec.Qty) { } field(Pieces; Rec.Pieces) { } } } } }
report 50507 "D Ask" { ProcessingOnly = true; UseRequestPage = true; requestpage { layout { area(Content) { } } } }
report 50508 "D Plain" { ProcessingOnly = true; UseRequestPage = false; trigger OnPreReport() var L: Codeunit "D Log"; begin L.Add('plain'); end; }
page 50505 "D Info" { PageType = CardPart; SourceTable = "D Row"; layout { area(Content) { field(Note; Rec.Note) { } } } }
"#;

const LINES: &str = r#"part(Lines; "D Lines") { ApplicationArea = All; SubPageLink = DocCode = field("Code"); }"#;
const FACTBOXES: &str = r#"area(FactBoxes) { part(Info; "D Info") { ApplicationArea = All; SubPageLink = "Code" = field("Code"); } part(Hidden; "D Info") { ApplicationArea = All; Visible = false; SubPageLink = "Code" = field("Code"); } part(Extra; "D Info") { ApplicationArea = All; Visible = ExtraVisible; } }"#;
const UPDATE: &str = "CurrPage.Update();";

/// The pages: name, page properties, the body of Name's OnValidate, the content part, the factboxes, more triggers.
const PAGES: [(&str, &str, &str, &str, &str, &str); 8] = [
    ("Doc", "", UPDATE, LINES, FACTBOXES, ""),
    ("NoParts", "", UPDATE, "", "", ""),
    ("OneVis", "", UPDATE, LINES, "", ""),
    ("RO", "Editable = false;", UPDATE, LINES, FACTBOXES, ""),
    ("UpdFalse", "", "CurrPage.Update(false);", LINES, FACTBOXES, ""),
    ("NoMod", "ModifyAllowed = false;", UPDATE, LINES, FACTBOXES, ""),
    (
        "ValErr",
        "",
        "if Rec.Name = 'BAD' then Error('validate refused');",
        LINES,
        FACTBOXES,
        "",
    ),
    (
        "Agcr",
        "",
        UPDATE,
        LINES,
        FACTBOXES,
        "trigger OnAfterGetCurrRecord() begin end;",
    ),
];

/// Handler modes of "D Doc" that type into a line: 12 as mode 12 of `CemDocModal`, the others differ from it in one fact.
const DOC_LINE_MODES: &str = r#"
        12, 60..67, 69, 80..90, 93..95: begin P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); end;
        50: begin asserterror Error('unrelated'); P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); end;
        68: begin Insert(); Commit(); P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); end;
        70: begin P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); Message('after'); end;
        71: begin P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); IsolatedStorage.Set('k', 'v'); end;
        72: begin P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); Other.LockTable(); end;
        73: begin P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); Mode := 0; end;
        74: begin Message('before'); P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); end;
        75: begin IsolatedStorage.Set('k', 'v'); P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); end;
        76: begin Other.LockTable(); P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); end;
        77: begin Other.SetRange("Code", 'NONE'); Other.DeleteAll(); P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); end;
        78: begin if Other.FindFirst() then; P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); end;
        91: begin BindSubscription(Manual); P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); end;
        92: begin ApplicationArea('#D'); P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); end;
        51: begin P.Lines.First(); P.Lines.Qty.SetValue(-1); P.Cancel().Invoke(); end;
        52: begin P.Lines.First(); P.Lines.Pieces.SetValue(-1); P.OK().Invoke(); end;
        53: begin P.Lines.First(); P.Lines.Qty.SetValue(-1); PressOk(P); end;
        54: begin P.Lines.First(); P.Lines.Qty.SetValue(-1); if TryOk(P) then; end;
        55: begin P.Lines.First(); P.Lines.Qty.SetValue(-1); asserterror P.OK().Invoke(); end;
        56: begin P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); Error('handler error'); end;
        57: begin P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); asserterror Error('unrelated'); end;
        58: begin P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); Insert(); end;
        59: begin P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); Log.Add(P.Name.Value()); end;"#;

fn page(id: usize, (name, props, validate, lines, factboxes, more): (&str, &str, &str, &str, &str, &str)) -> String {
    let line_mode = match name {
        "Doc" => DOC_LINE_MODES,
        _ if lines.is_empty() => "",
        _ => "12: begin P.Lines.First(); P.Lines.Qty.SetValue(-1); P.OK().Invoke(); end;",
    };
    format!(
        r#"
page {id} "D {name}"
{{
    PageType = Document; SourceTable = "D Row"; ApplicationArea = All; UsageCategory = None; {props}
    layout
    {{
        area(Content)
        {{
            group(General)
            {{
                field("Code"; Rec."Code") {{ ApplicationArea = All; }}
                field(Name; Rec.Name) {{ ApplicationArea = All; trigger OnValidate() begin {validate} end; }}
                field(Ref; Rec.Ref) {{ ApplicationArea = All; }}
            }}
            {lines}
        }}
        {factboxes}
    }}
    var Log: Codeunit "D Log"; ExtraVisible: Boolean;
    trigger OnModifyRecord(): Boolean begin Log.Add('M'); exit(true); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(Log.Query(CloseAction)); end;
    trigger OnClosePage() begin Log.Closed(); end;
    {more}
}}
[ModalPageHandler] procedure H{name}(var P: TestPage "D {name}")
var J: JsonObject; Manual: Codeunit "D Manual"; Other: Record "D Row";
begin
    case Mode of
        7: Error('handler error');
        8: P.Name.SetValue('FAILMOD');
        {line_mode}
        13: begin P.Next(); Error('handler error'); end;
        20: P.Ref.SetValue('NOPE');
        21: P.Name.SetValue('BAD');
        22: begin P.Name.SetValue('X'); Error('handler error'); end;
        30: begin asserterror P.Name.SetValue('FAILMOD'); Error('handler error'); end;
        33: begin asserterror Error('unrelated'); Error('handler error'); end;
        35: begin asserterror Error('unrelated'); ClearLastError(); Error('handler error'); end;
        37: begin if TryFail() then; ClearLastError(); Error('handler error'); end;
        38: begin if Codeunit.Run(Codeunit::"D Fail") then; ClearLastError(); Error('handler error'); end;
        39: begin ClearLastError(); Error('handler error'); end;
        41: begin if J.ReadFrom('x') then; ClearLastError(); Error('handler error'); end;
        45: begin asserterror Error('unrelated'); P.Name.SetValue('FAILMOD'); end;
        46: P.OK().Invoke();
        47: begin asserterror Error('unrelated'); P.OK().Invoke(); end;
        48: begin Swallow(); Error('handler error'); end;
    end;
end;
"#
    )
}

/// Runs, in a program of its own, a test that opens page "D `name`" by the static `Page.RunModal` with failure `fail` of
/// the log codeunit switched on and handler mode `mode`, and observes the error text, its code and the trigger log.
fn run(name: &str, fail: &str, mode: i32) -> Outcome {
    let mut pages = String::new();
    let mut handlers = String::new();
    for (i, p) in PAGES.into_iter().enumerate() {
        let src = page(50510 + i, p);
        let (pg, handler) = src.split_once("[ModalPageHandler]").expect("page and handler");
        pages += pg;
        handlers += "[ModalPageHandler]";
        handlers += handler;
    }
    let modal = format!("Res := Page.RunModal(Page::\"D {name}\", Row);");
    let run = match mode {
        63 => "Res := RunBelow(Row);",
        65 => "AssertedBelow(Row);",
        83 => "for I := 1 to 1 do Res := Page.RunModal(Page::\"D Doc\", Row);",
        _ => &modal,
    };
    let before = match mode {
        62 => modal.as_str(),
        80 => "Row.LockTable();",
        81 => "Second.SetRange(\"Code\", 'NONE'); Second.DeleteAll();",
        82 => "Row.Name := 'other';",
        84 => "Copy.GetTable(Row);",
        93 => "Row.SetRange(\"Code\", 'R1');",
        94 => "Row.Mark(true);",
        95 => "Row.Ascending(false);",
        _ => "",
    };
    let after = match mode {
        60 => "Log.Add(Format(Database.IsInWriteTransaction()));",
        61 => "Log.Add(GetLastErrorText());",
        64 => "Res := Page.RunModal(Page::\"D NoParts\", Second);",
        90 => "Res := Page.RunModal(Page::\"D Doc\", Second);",
        66 => "Report.RunModal(Report::\"D Ask\");",
        67 => "Report.RunModal(Report::\"D Plain\");",
        85 => "Log.Add(Row.GetFilters());",
        86 => "Log.Add(Row.Name);",
        87 => "Res := Page.RunModal(Page::\"D Doc\", Row);",
        88 => "Commit(); Log.Add(Format(Database.MinimumActiveRowVersion()));",
        _ => "",
    };
    let more_handlers = match mode {
        70 | 74 => ",Msg",
        64 => ",HNoParts",
        _ => "",
    };
    let tail = if mode == 89 { " + Row.Name" } else { "" };
    let model = if mode == 69 {
        "[TransactionModel(TransactionModel::None)]"
    } else {
        ""
    };
    let src = format!(
        r#"{HEAD}{pages}
codeunit 50590 "D Tests"
{{
    Subtype = Test;
    var Log: Codeunit "D Log"; Mode: Integer;
    [Test] procedure Before() begin Seed(); end;
    [Test] {model} [HandlerFunctions('H{name}{more_handlers}')]
    procedure T()
    var Row: Record "D Row"; Second: Record "D Row"; Copy: RecordRef; I: Integer; Res: Action;
    begin
        Second.Get('R1');
        if {mode} <> 69 then Seed();
        Row.Get('R1');
        Log.Set('{fail}'); Mode := {mode}; ClearLastError();
        if Mode = 39 then asserterror Error('earlier');
        {before}
        asserterror begin
            {run}
            {after}
            Error('RunModal %1', Res);
        end;
        Error('OBS %1 | %2 | %3', GetLastErrorText(), GetLastErrorCode(), Log.Take(){tail});
    end;
    local procedure Seed()
    var Row: Record "D Row"; C: Record "D Code"; Line: Record "D Line";
    begin
        Row.DeleteAll(); C.DeleteAll(); Line.DeleteAll();
        Row."Code" := 'R1'; Row.Name := 'start'; Row.Insert(); C."Code" := 'C1'; C.Insert();
        Line.DocCode := 'R1'; Line.LineNo := 1; Line.Qty := 1; Line.Insert(); Commit();
    end;
    [TryFunction] local procedure TryFail() begin Error('unrelated'); end;
    local procedure RunBelow(var Row: Record "D Row"): Action begin exit(Page.RunModal(Page::"D {name}", Row)); end;
    local procedure AssertedBelow(var Row: Record "D Row") var Res: Action; begin asserterror begin Res := Page.RunModal(Page::"D {name}", Row); Error('below'); end; end;
    local procedure PressOk(var P: TestPage "D Doc") begin P.OK().Invoke(); end;
    [TryFunction] local procedure TryOk(var P: TestPage "D Doc") begin P.OK().Invoke(); end;
    local procedure Insert() var R: Record "D Row"; begin R."Code" := 'W'; R.Insert(); end;
    local procedure Swallow() begin asserterror Error('unrelated'); ClearLastError(); end;
    [MessageHandler] procedure Msg(T: Text) begin end;
    {handlers}
}}
"#
    );
    let o = al_testkit::outcomes_in(&src, "D Tests");
    o.into_iter().last().expect("two tests").1
}

fn assert_refused(name: &str, fail: &str, mode: i32, reason: &str) {
    match run(name, fail, mode) {
        Outcome::NotRun(why) => assert!(why.contains(reason), "{name} {fail} {mode}: {why}"),
        other => panic!("{name} {fail} {mode}: {other:?}"),
    }
}

const MODIFY_REFUSED: &str =
    "Validation error for Field: Name,  Message = 'table modify refused (Select Refresh to discard errors)'";

#[test]
fn the_pinned_shape_closes_as_the_corpus_pins() {
    assert_eq!(
        run("Doc", "none", 7),
        Outcome::Fail("OBS handler error | Dialog | Q LookupCancel; C; ".into())
    );
    assert_eq!(
        run("Doc", "none", 8),
        Outcome::Fail(format!("OBS {MODIFY_REFUSED} | TestValidation | M; T-mod FAILMOD; "))
    );
    assert_eq!(
        run("Doc", "query", 7),
        Outcome::Fail("OBS Unhandled UI: Message query error | MissingUIHandler | Q LookupCancel; ".into())
    );
}

/// A page that differs from CEM Doc in one fact keeps main's behavior (al-runner PR 7816 review, round 3: main's result
/// where main ran the test, else main's refusal).
#[test]
fn a_page_outside_the_pinned_shape_keeps_mains_behavior() {
    // Without parts the page's own close code runs after the handler's error (assumption
    // `modal-handler-error-close-outside-lookup`, BC cells D0_SA_Herr_Allow and, for the record form, C0_SRA_Herr_Allow).
    assert_eq!(
        run("NoParts", "none", 7),
        Outcome::Fail("OBS handler error | Dialog | Q LookupCancel; C; ".into())
    );
    assert_refused("NoParts", "close", 0, "an error in OnClosePage");
    assert_eq!(
        run("OneVis", "none", 8),
        Outcome::Fail(format!(
            "OBS {MODIFY_REFUSED} | TestValidation | M; T-mod FAILMOD; Q LookupCancel; C; "
        ))
    );
    for name in ["RO", "UpdFalse", "NoMod"] {
        assert_refused(name, "none", 7, "not pinned");
    }
    assert_refused("ValErr", "none", 21, "not pinned");
    assert_refused("Agcr", "none", 8, "with an unsaved row or a hidden part");
}

/// A handler outside the pinned modes of `CemDocModal` keeps main's refusal: a value typed before the handler's own error,
/// a value of another field that its relation refused, and a move.
#[test]
fn a_handler_outside_the_pinned_modes_keeps_mains_refusal() {
    for mode in [13, 20, 22] {
        assert_refused("Doc", "none", mode, "with an unsaved row or a hidden part");
    }
}

/// A handler that caught an error before it handled the page closes it as one that caught none (al-runner issue 8729;
/// assumption `page-handler-caught-error-close`): before its own error, whatever way it caught one (corpus PR 1524,
/// CemHandlerCaughtErrors.al:398-:433: asserterror, a TryFunction, ClearLastError after the catch, `Codeunit.Run` and
/// `JsonObject.ReadFrom` with their result used, a procedure that catches); before a failed SetValue (mode 45, as mode 8) and
/// OK whose OnQueryClosePage message nobody handled (47, as 46; corpus PR 1531, CemDocumentCaughtTests.al, every test of
/// corpus:"CEM Document Tests" with a caught error first). A value typed before the handler's own error (30) keeps the refusal it
/// has with nothing caught.
#[test]
fn a_handler_that_caught_an_error_first_closes_as_one_that_caught_none() {
    for mode in [33, 35, 37, 38, 41, 48] {
        assert_eq!(
            run("Doc", "none", mode),
            Outcome::Fail("OBS handler error | Dialog | Q LookupCancel; C; ".into()),
            "mode {mode}"
        );
    }
    assert_eq!(run("Doc", "none", 45), run("Doc", "none", 8));
    assert_eq!(run("Doc", "query", 47), run("Doc", "query", 46));
    assert_refused("Doc", "none", 30, "with an unsaved row or a hidden part");
}

/// A handler that caught nothing keeps the pinned result: a last error from before RunModal that the handler clears, and
/// OK whose OnQueryClosePage message nobody handled (corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerOk_QueryCloseError HandlerOk_QueryCloseError).
#[test]
fn a_handler_that_caught_nothing_keeps_the_pinned_result() {
    assert_eq!(
        run("Doc", "none", 39),
        Outcome::Fail("OBS handler error | Dialog | Q LookupCancel; C; ".into())
    );
    assert_eq!(
        run("Doc", "query", 46),
        Outcome::Fail("OBS Unhandled UI: Message query error | TestWrapped:MissingUIHandler | Q LookupOK; ".into())
    );
}

/// OnQueryClosePage vetoes the close the platform asks after the handler's error (document_handler_error.rs
/// `close_document_after_handler_error`): not pinned.
#[test]
fn the_pinned_shape_refuses_a_veto_after_the_handlers_error() {
    assert_refused("Doc", "veto", 7, "whose close then failed or was refused");
}

/// OK in the handler after the ListPart line's save failed: RunModal answers None without an error and no close trigger runs
/// (corpus:"CEM Document Tests"/DocumentStaticRunModal_HandlerLineRefusesOk_NoError and its QueryCloseError and
/// ClosePageError siblings), also after an error the handler caught first (corpus:"CEM Caught Document Tests").
#[test]
fn ok_over_a_refused_line_answers_none() {
    for (fail, mode) in [("none", 12), ("query", 12), ("close", 12), ("none", 50)] {
        assert_eq!(
            run("Doc", fail, mode),
            Outcome::Fail("OBS RunModal None | Dialog | L-mod; ".into()),
            "{fail} {mode}"
        );
    }
}

/// What differs from those cells in one fact keeps main's refusal (document_handler_error.rs `line_refused_at_ok_pinned`):
/// Cancel (51), a value of another type (52), OK in a procedure (53), a TryFunction (54) or an asserterror (55) of the
/// handler, RunModal outside the asserterror (62) or a frame below it (63), an asserterror of a procedure the test calls (65),
/// a write and a Commit before the first page call (68), TransactionModel None (69, whose test cannot write, so the rows come from the test before),
/// an error without a text or of an ErrorInfo, a trigger that wrote, committed, locked, read a table, called IsolatedStorage
/// or DeleteAll of no row.
#[test]
fn ok_over_a_refused_line_outside_the_cells_keeps_mains_refusal() {
    for mode in [51, 52, 53, 54, 55, 62, 63, 65, 68, 69] {
        assert_refused("Doc", "none", mode, "inside the handler");
    }
    for fail in [
        "empty", "info", "write", "commit", "area", "storage", "lock", "delete", "read",
    ] {
        assert_refused("Doc", fail, 12, "inside the handler");
    }
}

/// A handler that does anything after OK (an error 56, a caught error 57, a write 58, a read of the page 59, a Message 70,
/// IsolatedStorage.Set 71, LockTable 72, an assignment 73) or anything but page calls before it (74 to 78, the last a read
/// of a table; BindSubscription 91, ApplicationArea 92) keeps main's refusal, as does a test that locked (80) or called DeleteAll of no row (81) before the run,
/// or whose transaction already holds such a refused save (90).
#[test]
fn a_handler_that_does_more_than_the_cells_keeps_mains_refusal() {
    for mode in [56, 57, 58, 59, 70, 71, 72, 73, 74, 75, 76, 77, 78, 80, 81, 90, 91, 92] {
        assert_refused("Doc", "none", mode, "inside the handler");
    }
}

/// No cell reads the record given to RunModal after this close: a test method that names it later keeps main's refusal (its
/// filters 85, a field 86, the record of another run 87, after the asserterror 89), and so does one whose later reads are
/// not followed (a field assigned 82, a loop 83, a RecordRef of it 84). The cells' record has no filter (93), mark (94) or order
/// (95) of its own.
#[test]
fn a_record_read_after_ok_over_a_refused_line_keeps_mains_refusal() {
    for mode in [82, 83, 84, 85, 86, 87, 89, 93, 94, 95] {
        assert_refused("Doc", "none", mode, "inside the handler");
    }
}

/// What the cells do not show after RunModal answered None is refused: whether a write transaction is open (60), the last
/// error (61), the row version after a Commit (88), a report run with its request page (66), which BC stops in a write
/// transaction (corpus:"Test TxModel Report Run"/TxReportRun_Test05_RequestPageReportRunModalWithPendingWriteIsRefused).
/// A report without one runs whether or not a write is pending (67,
/// corpus:"Test TxModel Report Run"/TxReportRun_Test03_PlainReportWithPendingWriteRunsAndIsNotACommit), and so does the next
/// modal run (64, corpus:"Test TxModel RunModal"/Test03_AsserterrorAfterAModalRunStillRollsBackTheWriteMadeBeforeIt).
#[test]
fn what_follows_ok_over_a_refused_line_is_refused() {
    for mode in [60, 66] {
        assert_refused("Doc", "none", mode, "starts a write transaction");
    }
    assert_eq!(
        run("Doc", "none", 67),
        Outcome::Fail("OBS RunModal None | Dialog | L-mod; plain; ".into())
    );
    assert_eq!(
        run("Doc", "none", 64),
        Outcome::Fail("OBS RunModal LookupCancel | Dialog | L-mod; Q LookupCancel; C; ".into())
    );
    assert_refused("Doc", "none", 88, "MinimumActiveRowVersion");
    assert_refused(
        "Doc",
        "none",
        61,
        "GetLastErrorText of an error whose text is not pinned",
    );
}
