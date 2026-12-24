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

#[test]
fn a_request_page_control_bound_to_a_request_page_variable_reads_and_writes_it() {
    let rt = CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), SRC.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        None,
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions::default(),
    );
    let o = rt.first_outcome(&CaseId {
        codeunit: 50521,
        name: "SetTheVariables".into(),
    });
    assert_eq!(o, Outcome::Pass, "{o:?}");
}
