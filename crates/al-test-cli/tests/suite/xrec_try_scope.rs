//! A TryFunction whose result is used, around an insert or delete statement: the try scope is the only fact of the
//! statement that the runner answers for there (assumption `xrec-innermost-operation`, corpus PR 2671). Where another
//! fact is unmeasured as well, the statement gets the answer it gets outside the TryFunction.

use al_testkit::{blocked, compile};
use al_testrun::isolation::TestIsolation;

const SRC: &str = r##"
table 2000000006 Company { fields { field(1; Name; Text[30]) { } } keys { key(PK; Name) { } } }
codeunit 50200 "TS Log"
{
    SingleInstance = true;
    var Log: Text;
    procedure Note(V: Integer) begin Log += Format(V) + ';'; end;
    procedure Take() Got: Text begin Got := Log; Log := ''; end;
}
table 50201 "TS Row"
{
    fields { field(1; Id; Integer) { } field(2; Serial; Integer) { } }
    keys { key(PK; Id) { } }
    procedure Proc() var L: Codeunit "TS Log"; begin L.Note(xRec.Serial); end;
    trigger OnInsert()
    var Other: array[1] of Record "TS Row";
    begin
        if Rec.Id <> 3 then exit;
        Other[1].Id := 4; Other[1].Serial := 7; Other[1].Insert(true);
    end;
}
tableextension 50202 "TS Row Ext" extends "TS Row"
{
    trigger OnBeforeInsert() begin if Rec.Id <> 3 then begin Rec.Serial += 100; Rec.Proc(); end; end;
    trigger OnBeforeDelete() begin Rec.Serial += 100; Rec.Proc(); end;
}
table 50205 "TS Host"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
    trigger OnInsert()
    var R: Record "TS Row"; Doer: Codeunit "TS Do";
    begin if Rec.Id = 1 then R.DeleteAll(true) else if not Doer.TryDeleteAll(R) then Error(GetLastErrorText()); end;
}
codeunit 50203 "TS Do"
{
    [TryFunction] procedure TryInsert(var R: Record "TS Row") begin R.Insert(true); end;
    [TryFunction] procedure TryDeleteAll(var R: Record "TS Row") begin R.DeleteAll(true); end;
    [TryFunction] procedure TryDelete(var R: Record "TS Row") begin R.Delete(true); end;
    local procedure Change() var S: Record "TS Row"; begin S.Get(1); S.Serial := 9; S.Modify(); end;
    procedure Go(Fact: Text; InTry: Boolean)
    var R: Record "TS Row"; L: Codeunit "TS Log"; C: Record Company; Host: Record "TS Host";
    begin
        if not C.Get('Other') then begin C.Name := 'Other'; C.Insert(); end;
        R.DeleteAll(); R.Id := 1; R.Serial := 42;
        case Fact of
            'Company': R.ChangeCompany('Other');
            'Nested': R.Id := 3;
            'All': begin
                R.Insert(); L.Take();
                if InTry then begin if not TryDeleteAll(R) then Error(GetLastErrorText()); end else R.DeleteAll(true);
                exit;
            end;
            'Frame': begin
                R.Insert(); L.Take();
                if InTry then Host.Id := 2 else Host.Id := 1;
                Host.DeleteAll(); Host.Insert(true);
                exit;
            end;
            'Load': begin
                R.Insert(); R.SetLoadFields(Id); R.Get(1); Change(); R.Serial := 5;
                L.Take();
                if InTry then begin if not TryDelete(R) then Error(GetLastErrorText()); end else R.Delete(true);
                exit;
            end;
        end;
        L.Take();
        if InTry then begin if not TryInsert(R) then Error(GetLastErrorText()); end else R.Insert(true);
    end;
}
codeunit 50204 "TS Tests"
{
    Subtype = Test;
    [Test] procedure Direct_Company() begin Run('Company', false); end;
    [Test] procedure Try_Company() begin Run('Company', true); end;
    [Test] procedure Direct_Nested() begin Run('Nested', false); end;
    [Test] procedure Try_Nested() begin Run('Nested', true); end;
    [Test] procedure Direct_All() begin Run('All', false); end;
    [Test] procedure Try_All() begin Run('All', true); end;
    [Test] procedure Direct_Frame() begin Run('Frame', false); end;
    [Test] procedure Try_Frame() begin Run('Frame', true); end;
    [Test] procedure Direct_Load() begin Run('Load', false); end;
    [Test] procedure Try_Load() begin Run('Load', true); end;
    local procedure Run(Fact: Text; InTry: Boolean)
    var Doer: Codeunit "TS Do"; L: Codeunit "TS Log";
    begin
        Doer.Go(Fact, InTry);
        Error('GOT %1', L.Take());
    end;
}
"##;

#[test]
fn a_try_function_answers_no_fact_but_its_scope() {
    let l = compile(SRC);
    let mut engine = al_vm::Engine::new(l.program.clone(), blocked(&l));
    std::sync::Arc::get_mut(&mut engine)
        .expect("engine")
        .write_in_try_allowed = true;
    let codeunit = (l.program.objects.iter())
        .position(|o| o.name == "TS Tests")
        .expect("test codeunit");
    let mut hits = Vec::new();
    let o =
        al_testrun::runtime::run_codeunit_each_test_alone(&engine, &l, codeunit, TestIsolation::Function, &mut hits);
    let of = |name: &str| {
        let outcome = o.iter().find(|(n, _)| n == name).map(|(_, o)| format!("{o:?}"));
        outcome.expect("test")
    };
    let facts = ["Company", "Nested", "Load", "All", "Frame"];
    let got: Vec<_> = facts.map(|f| (f, of(&format!("Try_{f}")))).into();
    let outside: Vec<_> = facts.map(|f| (f, of(&format!("Direct_{f}")))).into();
    assert_eq!(got, outside);
}
