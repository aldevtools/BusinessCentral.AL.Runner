//! A request page control whose source or property expression names a variable of the request page's own `var` section
//! reads and writes that variable (al-runner issue 11500). The routines made for the control stand outside the
//! `requestpage` section, where the plain name was not found.

use al_sema::workspace::AppSource;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun};
use al_testrun::{CaseId, Outcome};

const SRC: &str = r#"
codeunit 50520 "RPV Log" { SingleInstance = true; var Seen: Text; procedure Put(T: Text) begin Seen := T; end; procedure Get(): Text begin exit(Seen); end; }
report 50520 "RPV Report" { ProcessingOnly = true;
    requestpage { layout { area(Content) {
                field(F; Flag) { }
                field(N; Note) { Visible = Flag; Enabled = Num > 0; Editable = Flag; }
                field(E; Arr[2]) { } } }
        var Flag: Boolean; Note: Text; Num: Integer; Arr: array[2] of Integer;
        trigger OnOpenPage() begin Flag := true; Num := 1; end;
        trigger OnQueryClosePage(CloseAction: Action): Boolean var L: Codeunit "RPV Log"; begin L.Put(StrSubstNo('%1|%2|%3', Flag, Note, Arr[2])); exit(true); end; } }
codeunit 50521 "T"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('Fill')]
    procedure SetTheVariables()
    var L: Codeunit "RPV Log";
    begin
        Report.Run(Report::"RPV Report");
        if L.Get() <> 'Yes|hello|7' then Error('seen %1', L.Get());
    end;
    [RequestPageHandler]
    procedure Fill(var P: TestRequestPage "RPV Report")
    begin
        if not (P.N.Visible() and P.N.Enabled() and P.N.Editable()) then Error('props');
        P.N.SetValue('hello');
        P.E.SetValue(7);
        if P.E.AsInteger() <> 7 then Error('element %1', P.E.Value());
        P.OK().Invoke();
    end;
}
"#;

fn run(source: &str) -> CorpusRuntime {
    CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), source.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    )
}

fn passes(rt: &CorpusRuntime, codeunit: u32, name: &str) {
    let o = rt.first_outcome(&CaseId {
        codeunit,
        name: name.into(),
    });
    assert_eq!(o, Outcome::Pass, "{name}: {o:?}");
}

#[test]
fn a_request_page_control_bound_to_a_request_page_variable_reads_and_writes_it() {
    passes(&run(SRC), 50521, "SetTheVariables");
}

// corpus-pr2680:"LT RQ ReqPage Tests"
const ORDER: &str = r#"
table 50520 "RPV Row" { fields { field(1; Id; Code[10]) { } field(2; Name; Text[50]) { } } keys { key(PK; Id) { } } }
codeunit 50520 "RPV Log" { SingleInstance = true; var Seen: Text; procedure Put(T: Text) begin Seen += T; end; procedure Get(): Text begin exit(Seen); end; procedure Reset() begin Seen := ''; end; }
report 50522 "RPV Base" { ProcessingOnly = true;
    requestpage { layout { area(Content) { field(G; X) { } } }
        var X: Text;
        protected var Z: Text;
        trigger OnOpenPage() begin Z := 'z0'; X := 'rp0'; end;
        trigger OnQueryClosePage(CloseAction: Action): Boolean var L: Codeunit "RPV Log"; begin L.Put(X + '|' + Z); exit(true); end; }
    protected var Other: Text; }
reportextension 50523 "RPV Ext" extends "RPV Base" { requestpage { layout { addlast(Content) { field(FZ; Z) { } } } } }
report 50524 "RPV Field" { ProcessingOnly = true;
    requestpage { SourceTable = "RPV Row"; layout { area(Content) { field(F; Name) { } } }
        var Name: Text;
        trigger OnOpenPage() begin Rec.Id := 'A'; Rec.Name := 'fld0'; Rec.Insert(); end; } }
report 50525 "RPV No Row" { ProcessingOnly = true;
    requestpage { SourceTable = "RPV Row"; SourceTableTemporary = true; layout { area(Content) { field(Note; Note) { } field(Flag; Flag) { } field(Next; Num + 1) { } field(G; Global) { } } }
        var Note: Text; Flag: Boolean; Num: Integer;
        trigger OnOpenPage() begin Note := 'o0'; Flag := true; Num := 5; Global := 'g0'; end;
        trigger OnQueryClosePage(CloseAction: Action): Boolean var L: Codeunit "RPV Log"; begin L.Put(Note + '|' + Format(Flag, 0, 9)); exit(true); end; }
    var Global: Text; }
codeunit 50526 "T"
{
    Subtype = Test;
    [Test]
    [HandlerFunctions('Base')]
    procedure Protected()
    var L: Codeunit "RPV Log";
    begin
        Report.Run(Report::"RPV Base");
        if L.Get() <> 'rp0|z1' then Error('seen %1', L.Get());
    end;
    [RequestPageHandler]
    procedure Base(var P: TestRequestPage "RPV Base")
    begin
        if P.FZ.Value() <> 'z0' then Error('FZ %1', P.FZ.Value());
        P.FZ.SetValue('z1');
        P.OK().Invoke();
    end;
    [Test]
    [HandlerFunctions('Field')]
    procedure FieldWins()
    begin
        Report.Run(Report::"RPV Field");
    end;
    [RequestPageHandler]
    procedure Field(var P: TestRequestPage "RPV Field")
    begin
        if P.F.Value() <> 'fld0' then Error('F %1', P.F.Value());
        P.OK().Invoke();
    end;
    [Test]
    [HandlerFunctions('NoRow')]
    procedure BlankUntilWritten()
    var L: Codeunit "RPV Log";
    begin
        L.Reset();
        Report.Run(Report::"RPV No Row");
        if L.Get() <> '|||;o0|No|6|g0;o0|false' then Error('seen %1', L.Get());
    end;
    [RequestPageHandler]
    procedure NoRow(var P: TestRequestPage "RPV No Row")
    var L: Codeunit "RPV Log";
    begin
        L.Put(StrSubstNo('%1|%2|%3|%4;', P.Note.Value(), P.Flag.Value(), P.Next.Value(), P.G.Value()));
        P.Flag.SetValue(false);
        L.Put(StrSubstNo('%1|%2|%3|%4;', P.Note.Value(), P.Flag.Value(), P.Next.Value(), P.G.Value()));
        P.OK().Invoke();
    end;
}
"#;

#[test]
fn a_request_page_control_names_the_field_then_its_own_variable_and_reads_blank_without_a_row() {
    let rt = run(ORDER);
    for name in ["Protected", "FieldWins", "BlankUntilWritten"] {
        passes(&rt, 50526, name);
    }
}

#[test]
fn an_extension_control_does_not_see_a_request_page_variable_that_is_not_protected() {
    let source = ORDER
        .replace("field(FZ; Z) { }", "field(FZ; X2) { }")
        .replace("var X: Text;", "var X: Text; X2: Text;");
    let rt = run(&source);
    let o = rt.first_outcome(&CaseId {
        codeunit: 50526,
        name: "Protected".into(),
    });
    assert!(matches!(o, Outcome::NotRun { .. } | Outcome::Fail { .. }), "{o:?}");
}
