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
}
tableextension 50602 "XPC Location Ext" extends Location
{
    fields { field(50600; "XPC Check"; Integer) { trigger OnValidate() var Mode: Codeunit "XPC Mode"; Reader: Codeunit "XPC Reader"; begin if Mode.Get() = 'inside' then Reader.Read(Rec); end; } }
    procedure ExtProc(): Text begin exit(xRec.Name); end;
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
            'inside': Rec.Validate("XPC Check", 1);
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
    local procedure Insert(M: Text)
    var Loc: Record Location; Card: TestPage "XPC Card"; Mode: Codeunit "XPC Mode";
    begin
        Loc.DeleteAll(); Mode.Set(M);
        Card.OpenNew(); Card.Code.SetValue('XPC1'); Card.Close();
        if Mode.Dump() <> 'x DEF;p DEF;' then Error('GOT %1', Mode.Dump());
    end;
    [Test] procedure OneCodeunit() begin Insert('one'); end;
    [Test] procedure TwoProcedures() begin Insert('two'); end;
    [Test] procedure ThreeProcedures() begin Insert('three'); end;
    [Test] procedure ThroughInterface() begin Insert('interface'); end;
    [Test] procedure AfterAValidate() begin Insert('validate'); end;
    [Test] procedure InsideAValidate() begin Insert('inside'); end;
    [Test] procedure DirectFromTheTrigger() begin Insert('direct'); end;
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
/// (assumption `xrec-ext-trigger-chain-page-caller`, corpus PR 2485). `Rec.ExtProc()` from the trigger itself is not measured there.
#[test]
fn an_extension_procedure_reads_the_xrec_of_a_card_insert_through_a_codeunit() {
    let rt = card_run();
    assert_eq!(rt.results().len(), 7, "{:?}", rt.results());
    let chain = [
        Assumption::XRecExtTriggersPageCaller,
        Assumption::XRecExtTriggerChainPageCaller,
    ];
    for r in rt.results() {
        let refused = matches!(&r.outcome, Outcome::NotRun(_));
        assert_eq!(refused, r.test == "DirectFromTheTrigger", "{}: {:?}", r.test, r.outcome);
        assert!(refused || r.outcome == Outcome::Pass, "{}: {:?}", r.test, r.outcome);
        let ids: Vec<_> = chain.iter().filter(|a| r.assumptions.contains(a)).collect();
        assert!(
            refused || (ids.len(), r.assumptions.len()) == (2, 2),
            "{}: {:?}",
            r.test,
            r.assumptions
        );
    }
}
