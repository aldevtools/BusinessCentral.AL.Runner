//! A procedure of a table extension called on Rec while a page inserts the row (`al-vm` `records/page_insert_xrec.rs`): it reads
//! the xRec of the running insert trigger, the page's own.

use al_builtins::assumptions::Assumption;
use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, Manifest, RunOptions, SuiteRun};

const PART: &str = r#"
table 50600 "XPI Head" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50601 "XPI Line" { fields { field(1; "Doc No."; Code[20]) { } field(2; "Line No."; Integer) { } field(3; Qty; Integer) { } } keys { key(PK; "Doc No.", "Line No.") { Clustered = true; } } }
codeunit 50602 "XPI Log" { SingleInstance = true; var Log: Text; procedure Add(V: Text) begin Log += V + ';'; end; procedure Take(): Text var R: Text; begin R := Log; Log := ''; exit(R); end; }
tableextension 50603 "XPI Line Ext" extends "XPI Line"
{
    procedure ExtProc(): Text begin exit(Format(xRec.Qty)); end;
    trigger OnBeforeInsert() var Log: Codeunit "XPI Log"; begin Log.Add('BI ' + Format(xRec.Qty) + ' ' + Rec.ExtProc()); end;
    trigger OnInsert() var Log: Codeunit "XPI Log"; begin Log.Add('OI ' + Format(xRec.Qty) + ' ' + Rec.ExtProc()); end;
    trigger OnAfterInsert() var Log: Codeunit "XPI Log"; begin Log.Add('AI ' + Format(xRec.Qty) + ' ' + Rec.ExtProc()); end;
}
page 50604 "XPI Lines"
{
    PageType = ListPart; SourceTable = "XPI Line"; AutoSplitKey = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
}
page 50605 "XPI Doc"
{
    PageType = Card; SourceTable = "XPI Head"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "XPI Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
}
codeunit 50606 "XPI Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    var Log: Codeunit "XPI Log";
    local procedure Lines(Count: Integer): Text
    var Head: Record "XPI Head"; Line: Record "XPI Line"; Doc: TestPage "XPI Doc"; I: Integer;
    begin
        Head.DeleteAll(); Line.DeleteAll();
        Head."No." := 'H1'; Head.Insert();
        Log.Take();
        Doc.OpenEdit(); Doc.GoToRecord(Head);
        for I := 1 to Count do begin Doc.Lines.New(); Doc.Lines.Qty.SetValue(40 + I); end;
        Doc.Close();
        exit(Log.Take());
    end;
    [Test] procedure OneLine() var Got: Text; begin Got := Lines(1); if Got <> 'BI 0 0;OI 0 0;AI 0 0;' then Error('GOT %1', Got); end;
    [Test] procedure TwoLines() var Got: Text; begin Got := Lines(2); if Got <> 'BI 0 0;OI 0 0;AI 0 0;BI 41 41;OI 41 41;AI 41 41;' then Error('GOT %1', Got); end;
}
"#;

/// `Rec.ExtProc()` in the insert triggers of an extension while a linked list part inserts its line (assumption
/// `xrec-ext-triggers-part-caller`, corpus PR 2803).
#[test]
fn an_extension_procedure_reads_the_xrec_of_a_part_insert() {
    let o = al_testkit::outcomes_and_marks_in(PART, "XPI Tests");
    assert_eq!(o.len(), 2, "{o:?}");
    for (test, outcome, marks) in &o {
        assert!(matches!(outcome, Outcome::Pass), "{test}: {outcome:?}");
        assert_eq!(marks, &[Assumption::XRecExtTriggersPartCaller], "{test}");
    }
}

const SAVE: &str = r#"
table 50610 "XPS Head" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { Clustered = true; } } }
table 50611 "XPS Line" { fields { field(1; "Doc No."; Code[20]) { } field(2; "Line No."; Integer) { } field(3; Qty; Integer) { } } keys { key(PK; "Doc No.", "Line No.") { Clustered = true; } } }
codeunit 50612 "XPS Log" { SingleInstance = true; var Log: Text; Ask: Text; procedure Start(A: Text) begin Ask := A; Log := ''; end; procedure Asks(A: Text): Boolean begin exit(Ask = A); end; procedure Add(V: Text) begin Log += V + ';'; end; procedure Dump(): Text begin exit(Log); end; }
codeunit 50613 "XPS Caller" { procedure Call(var L: Record "XPS Line"): Text begin exit(L.ExtProc()); end; }
tableextension 50614 "XPS Line Ext" extends "XPS Line"
{
    procedure ExtProc(): Text begin exit(Format(xRec.Qty)); end;
    procedure Own(): Text begin exit(Rec.ExtProc()); end;
    procedure Rewrite() begin xRec.Qty := 9; end;
    trigger OnBeforeModify() var Log: Codeunit "XPS Log"; begin Log.Add('BM ' + Format(xRec.Qty) + ' ' + Read()); end;
    trigger OnModify() var Log: Codeunit "XPS Log"; begin Log.Add('OM ' + Format(xRec.Qty) + ' ' + Read()); end;
    trigger OnAfterModify() var Log: Codeunit "XPS Log"; begin Log.Add('AM ' + Format(xRec.Qty) + ' ' + Read()); end;
    local procedure Read(): Text
    var Log: Codeunit "XPS Log"; Caller: Codeunit "XPS Caller";
    begin
        if Log.Asks('codeunit') then exit(Caller.Call(Rec));
        if Log.Asks('rec') then exit(Rec.ExtProc());
        if Log.Asks('own') then exit(Own());
        if Log.Asks('rewrite') then begin Rec.Rewrite(); exit(Format(xRec.Qty)); end;
        exit('-');
    end;
}
page 50615 "XPS Card" { PageType = Card; SourceTable = "XPS Line"; ApplicationArea = All; UsageCategory = None; layout { area(Content) { field(Qty; Rec.Qty) { ApplicationArea = All; } } } }
page 50616 "XPS List" { PageType = List; SourceTable = "XPS Line"; ApplicationArea = All; UsageCategory = None; layout { area(Content) { repeater(Rows) { field(Qty; Rec.Qty) { ApplicationArea = All; } } } } }
page 50617 "XPS Lines" { PageType = ListPart; SourceTable = "XPS Line"; ApplicationArea = All; UsageCategory = None; layout { area(Content) { repeater(Rows) { field(Qty; Rec.Qty) { ApplicationArea = All; } } } } }
page 50618 "XPS Doc" { PageType = Card; SourceTable = "XPS Head"; ApplicationArea = All; UsageCategory = None; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "XPS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } } }
codeunit 50619 "XPS Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    local procedure Save(On: Text; Ask: Text; Want: Text)
    var Head: Record "XPS Head"; Line: Record "XPS Line"; Card: TestPage "XPS Card"; List: TestPage "XPS List"; Doc: TestPage "XPS Doc"; Log: Codeunit "XPS Log"; Got: Text;
    begin
        Head.DeleteAll(); Line.DeleteAll();
        Head."No." := 'H1'; Head.Insert();
        Line."Doc No." := 'H1'; Line."Line No." := 1; Line.Qty := 5; Line.Insert();
        Log.Start(Ask);
        case On of
            'card': begin Card.OpenEdit(); Card.GoToRecord(Line); Card.Qty.SetValue(7); Card.Close(); end;
            'list': begin List.OpenEdit(); List.GoToRecord(Line); List.Qty.SetValue(7); List.Close(); end;
            'part': begin Doc.OpenEdit(); Doc.GoToRecord(Head); Doc.Lines.First(); Doc.Lines.Qty.SetValue(7); Doc.Close(); end;
        end;
        Got := Log.Dump();
        if Got <> Want then Error('GOT %1', Got);
    end;
    [Test] procedure CardRec() begin Save('card', 'rec', 'BM 5 5;OM 5 5;AM 5 5;'); end;
    [Test] procedure CardOwn() begin Save('card', 'own', 'BM 5 5;OM 5 5;AM 5 5;'); end;
    [Test] procedure ListRec() begin Save('list', 'rec', 'BM 5 5;OM 5 5;AM 5 5;'); end;
    [Test] procedure PartRec() begin Save('part', 'rec', 'BM 5 5;OM 5 5;AM 5 5;'); end;
    [Test] procedure CardCodeunit() begin Save('card', 'codeunit', 'BM 5 5;OM 5 5;AM 5 5;'); end;
    [Test] procedure CardRewrite() begin Save('card', 'rewrite', 'BM 5 5;OM 5 5;AM 5 5;'); end;
    [Test] procedure CardTriggerAlone() begin Save('card', '', 'BM 5 -;OM 5 -;AM 5 -;'); end;
    [Test] procedure ListTriggerAlone() begin Save('list', '', 'BM 5 -;OM 5 -;AM 5 -;'); end;
    [Test] procedure PartTriggerAlone() begin Save('part', '', 'BM 5 -;OM 5 -;AM 5 -;'); end;
}
"#;

/// `Rec.ExtProc()` in the modify triggers of an extension while a card, a list or a linked list part saves an edited row
/// (assumption `xrec-ext-triggers-part-caller`, corpus PR 2803 `ModifyXRec_*`); the trigger's own read of xRec has no assumption.
/// Through a codeunit the one rule answers (`CardCodeunit`).
/// No cell writes to xRec there, so a write stays in the procedure (`CardRewrite`).
#[test]
fn an_extension_procedure_reads_the_xrec_of_a_page_save() {
    let o = al_testkit::outcomes_and_marks_in(SAVE, "XPS Tests");
    assert_eq!(o.len(), 9, "{o:?}");
    for (test, outcome, marks) in &o {
        assert!(matches!(outcome, Outcome::Pass), "{test}: {outcome:?}");
        let calls = !test.ends_with("TriggerAlone") && test != "CardRewrite";
        let want: &[Assumption] = if test == "CardCodeunit" {
            &[Assumption::XrecInnermostOperation]
        } else if calls {
            &[Assumption::XRecExtTriggersPartCaller]
        } else {
            &[]
        };
        assert_eq!(marks, want, "{test}");
    }
}

const BASE_APPLICATION: &str = "437dbf0e-84ff-417a-965d-ed2bb9650972";

const LOCATION: &str = r#"
table 14 Location { fields { field(1; Code; Code[10]) { } field(2; Name; Text[100]) { } } keys { key(PK; Code) { Clustered = true; } } }
"#;

const CARD: &str = r#"
codeunit 50600 "XPC Mode" { SingleInstance = true; var Mode: Text; Log: Text; procedure Set(M: Text) begin Mode := M; Log := ''; end; procedure Get(): Text begin exit(Mode); end; procedure Add(V: Text) begin Log += V + ';'; end; procedure Dump(): Text begin exit(Log); end; }
interface "XPC IReader" { procedure Read(var Loc: Record Location); }
codeunit 50601 "XPC Reader" implements "XPC IReader"
{
    procedure Read(var Loc: Record Location) var Mode: Codeunit "XPC Mode"; begin Mode.Add('p ' + Loc.ExtProc()); end;
    procedure Two(var Loc: Record Location) begin Read(Loc); end;
    procedure Three(var Loc: Record Location) begin Two(Loc); end;
    procedure View(var Loc: Record Location) var Mode: Codeunit "XPC Mode"; begin Mode.Add('v ' + Loc.ExtView()); end;
    procedure Write(var Loc: Record Location) var Mode: Codeunit "XPC Mode"; begin Loc.ExtWrite(); Mode.Add('w ' + Loc.ExtProc()); end;
}
tableextension 50602 "XPC Location Ext" extends Location
{
    fields { field(50600; "XPC Check"; Integer) { trigger OnValidate() var Mode: Codeunit "XPC Mode"; Reader: Codeunit "XPC Reader"; begin case Mode.Get() of 'inside': Reader.Read(Rec); 'insideview': Reader.View(Rec); 'insidewrite': Reader.Write(Rec); end; end; } }
    procedure ExtProc(): Text begin exit(xRec.Name); end;
    procedure ExtView(): Text begin exit('<' + xRec.GetFilters() + '> ' + xRec.GetPosition(false) + ' ' + xRec.CurrentKey()); end;
    procedure ExtWrite() begin xRec.Name := 'W'; end;
    trigger OnBeforeInsert() var Mode: Codeunit "XPC Mode"; Reader: Codeunit "XPC Reader"; begin if Mode.Get() = 'before' then Reader.Read(Rec); end;
    trigger OnInsert() var Mode: Codeunit "XPC Mode"; Reader: Codeunit "XPC Reader"; begin if Mode.Get() = 'insert' then Reader.Read(Rec); end;
    trigger OnAfterInsert()
    var Mode: Codeunit "XPC Mode"; Reader: Codeunit "XPC Reader"; IReader: Interface "XPC IReader";
    begin
        Mode.Add('x ' + xRec.Name);
        case Mode.Get() of
            'one': Reader.Read(Rec);
            'two': Reader.Two(Rec);
            'three': Reader.Three(Rec);
            'interface': begin IReader := Reader; IReader.Read(Rec); end;
            'validate': begin Rec.Validate("XPC Check", 1); Reader.Read(Rec); end;
            'inside', 'insideview', 'insidewrite': Rec.Validate("XPC Check", 1);
            'view': Reader.View(Rec);
            'filteredview': begin Rec.SetRange(Name, 'DEF'); Reader.View(Rec); end;
            'write': Reader.Write(Rec);
            'direct': Mode.Add('p ' + Rec.ExtProc());
        end;
    end;
}
page 50603 "XPC Card"
{
    PageType = Card; SourceTable = Location; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Code; Rec.Code) { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Rec.Name := 'DEF'; end;
}
codeunit 50604 "XPC Tests"
{
    Subtype = Test; TestPermissions = Disabled;
    local procedure Insert(M: Text) begin Insert(M, 'x DEF;p DEF;'); end;
    local procedure Insert(M: Text; Want: Text)
    var Loc: Record Location; Card: TestPage "XPC Card"; Mode: Codeunit "XPC Mode";
    begin
        Loc.DeleteAll(); Mode.Set(M);
        Card.OpenNew(); Card.Code.SetValue('XPC1'); Card.Close();
        if Mode.Dump() <> Want then Error('GOT %1', Mode.Dump());
    end;
    [Test] procedure OneCodeunit() begin Insert('one'); end;
    [Test] procedure TwoProcedures() begin Insert('two'); end;
    [Test] procedure ThreeProcedures() begin Insert('three'); end;
    [Test] procedure ThroughInterface() begin Insert('interface'); end;
    [Test] procedure AfterAValidate() begin Insert('validate'); end;
    [Test] procedure InsideAValidate() begin Insert('inside'); end;
    [Test] procedure View() begin Insert('view', 'x DEF;v <> Field1=0() Code;'); end;
    [Test] procedure ViewInsideAValidate() begin Insert('insideview', 'x DEF;v <> Field1=0() Code;'); end;
    [Test] procedure ViewOfAFilteredRec() begin Insert('filteredview', 'x DEF;v <Name: DEF> Field1=0() Code;'); end;
    [Test] procedure RefusedDirect() begin Insert('direct'); end;
    [Test] procedure RefusedWrite() begin Insert('write'); end;
    [Test] procedure RefusedWriteInsideAValidate() begin Insert('insidewrite'); end;
    [Test] procedure RefusedOnBeforeInsert() begin Insert('before'); end;
    [Test] procedure RefusedOnInsert() begin Insert('insert'); end;
}
"#;

/// The tests of [`CARD`] against a Base Application that holds Location alone.
fn card_run() -> CorpusRuntime {
    let app = |id: &str, name: &str, deps: &[&str], src: &str| AppSource {
        id: id.into(),
        name: name.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{name}.al"), src.into())],
    };
    let manifest = |publisher: &str| Manifest {
        publisher: publisher.into(),
        version: "1.0.0.0".into(),
        ..Default::default()
    };
    CorpusRuntime::try_run_suites_with(
        vec![
            app("main", "Main", &[BASE_APPLICATION], CARD),
            app(BASE_APPLICATION, "Base Application", &[], LOCATION),
        ],
        vec![al_sema::AppKind::Workspace, al_sema::AppKind::Dependency],
        &[manifest("Me"), manifest("Microsoft")],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    )
    .expect("the run starts")
}

/// A codeunit that got Rec by `var` in the extension's OnAfterInsert calls the procedure while a card inserts a Location row
/// (assumption `xrec-ext-trigger-chain-page-caller`, corpus PR 2485): its xRec has the page's fields and the view of a record variable.
/// Not measured there, so refused: `Rec.ExtProc()` from the trigger itself, a write to xRec, and the call in the two earlier triggers.
#[test]
fn an_extension_procedure_reads_the_xrec_of_a_card_insert_through_a_codeunit() {
    let rt = card_run();
    assert_eq!(rt.results().len(), 14, "{:?}", rt.results());
    let chain = [
        Assumption::XRecExtTriggersPageCaller,
        Assumption::XRecExtTriggerChainPageCaller,
    ];
    for r in rt.results() {
        if r.test.starts_with("Refused") {
            assert!(matches!(&r.outcome, Outcome::NotRun(_)), "{}: {:?}", r.test, r.outcome);
            continue;
        }
        assert_eq!(r.outcome, Outcome::Pass, "{}", r.test);
        let ids: Vec<_> = chain.iter().filter(|a| r.assumptions.contains(a)).collect();
        assert_eq!(ids.len(), 2, "{}: {:?}", r.test, r.assumptions);
    }
}
