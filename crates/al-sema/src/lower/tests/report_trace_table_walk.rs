//! `ir::Report::request_page_trace_tables` holds object indices, so the reference walk visits them: lowering's
//! `localize` and link's `rewrite` renumber what the walk visits (al-ir `walk.rs`, `walk_report`).
use super::*;
use al_ir::walk::{ExpansionSite, RefVisitor, TableOf, walk_object};

#[derive(Default)]
struct Objects(Vec<usize>);

impl RefVisitor for Objects {
    fn object(&mut self, r: &mut usize) {
        self.0.push(*r);
    }
    fn routine(&mut self, _: &mut usize, _: usize) {}
    fn field(&mut self, _: &mut usize, _: TableOf) {}
    fn expansion(&mut self, _: usize, _: ExpansionSite<'_>) {}
    fn control(&mut self, _: &mut usize) {}
}

/// The shared trace of the corpus fixture (corpus tests/al-language-support/_fixtures/SHTrace.Codeunit.al), a report whose
/// extension's request page triggers log through it.
const SRC: &str = r#"
table 50100 "Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
table 50105 "SH Trace Entry" { fields { field(1; Seq; Integer) { AutoIncrement = true; } field(2; Line; Text[250]) { } }
  keys { key(PK; Seq) { } } }
codeunit 50101 "Log" { SingleInstance = true; var Lines: List of [Text]; AlsoToTable: Boolean;
  procedure Add(Line: Text) var Entry: Record "SH Trace Entry"; begin Lines.Add(Line);
    if AlsoToTable then begin Entry.Line := CopyStr(Line, 1, MaxStrLen(Entry.Line)); Entry.Insert(); end; end; }
report 50102 "R" { ProcessingOnly = true; dataset { dataitem(Row; "Row") { } }
  requestpage { layout { area(Content) { field(F1; Opt) { ApplicationArea = All;
    trigger OnValidate() begin L.Add('base validate'); end; } } }
    trigger OnOpenPage() begin L.Add('base open'); end; }
  trigger OnPreReport() begin L.Add('base pre'); end;
  var L: Codeunit "Log"; Opt: Boolean; }
reportextension 50103 "E" extends "R" { requestpage { layout { modify(F1) { trigger OnAfterValidate() begin P('ext after'); end; } }
  trigger OnOpenPage() begin P('ext open'); end;
  local procedure P(W: Text) var Lg: Codeunit "Log"; begin Lg.Add(W); end; }
  trigger OnPreReport() begin EL.Add('ext pre note=' + Note); end;
  procedure SetNote(N: Text) begin Note := N; end;
  var EL: Codeunit "Log"; Note: Text; Flag: Boolean; }
"#;

#[test]
fn the_walk_visits_the_trace_table_of_the_request_page() {
    let (_, l) = lower_src(SRC);
    let mut program = (*l.program).clone();
    let report = program
        .objects
        .iter_mut()
        .find(|o| o.report.is_some())
        .expect("the report");
    let tables = report.report.as_ref().unwrap().request_page_trace_tables.clone();
    assert!(!tables.is_empty(), "the admitted trace tables");
    let mut seen = Objects::default();
    walk_object(report, &mut seen);
    for t in &tables {
        assert!(seen.0.contains(&(*t as usize)), "{:?} lacks {t}", seen.0);
    }
}
