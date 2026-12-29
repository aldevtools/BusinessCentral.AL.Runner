//! al-runner issue 12504: `with X do` for a subject that is no record variable. Each test is one cell of the probe
//! "Probe With Xml ClearAll" (its name without the number: F07, F08, F09, F10, F16, F24, N01, N13, N15, N16, N18), with
//! BC's result as the expected value.

use al_test_cli::report::Outcome;

const OBJECTS: &str = "
    table 63140 \"W Row\" { fields { field(1; \"No.\"; Code[10]) { } field(2; Name; Text[50]) { } }
        keys { key(PK; \"No.\") { } } }
    page 63141 \"W Page\" { PageType = Card; SourceTable = \"W Row\"; Caption = 'PageCap';
        layout { area(Content) { field(NameCtl; Rec.Name) { ApplicationArea = All; } } } }
    query 63142 \"W Query\" { elements { dataitem(Row; \"W Row\") { column(NoCol; \"No.\") { } } } }
    codeunit 63143 \"W Sub\" {
        var Num: Integer;
        procedure SetNum(N: Integer) begin Num := N; end;
        procedure GetNum(): Integer begin exit(Num); end;
        procedure OnlySub(): Text begin exit('onlysub' + Format(Num)); end;
        procedure LocalName(): Text begin exit('subject'); end;
    }
    codeunit 63144 \"W Sub2\" {
        var Num: Integer;
        procedure SetNum(N: Integer) begin Num := 1000 + N; end;
        procedure GetNum(): Integer begin exit(Num); end;
        procedure Only2(): Text begin exit('only2'); end;
    }
    codeunit 63145 T { Subtype = Test;
        var Made: Integer; NoCol: Text;

        local procedure Want(Got: Text; Expected: Text) begin
            if Got <> Expected then Error('got %1, BC gives %2', Got, Expected);
        end;
        local procedure MakeSub() C: Codeunit \"W Sub\" begin Made += 1; end;
        local procedure MakeRow() R: Record \"W Row\" begin Made += 1; R.\"No.\" := 'M' + Format(Made); R.Name := 'made'; end;

        [Test] procedure TestPageSet() var Row: Record \"W Row\"; S: TestPage \"W Page\"; begin
            Row.\"No.\" := 'A'; Row.Insert();
            with S do begin OpenEdit(); NameCtl.SetValue('typed'); Close(); end;
            Row.Get('A');
            Want(Row.Name, 'typed');
        end;
        [Test] procedure TestPageControlVsLocal() var Row: Record \"W Row\"; S: TestPage \"W Page\"; NameCtl: Text; R: Text; begin
            Row.DeleteAll(); Row.\"No.\" := 'A'; Row.Name := 'ctlvalue'; Row.Insert(); NameCtl := 'local';
            with S do begin OpenView(); R := NameCtl.Value; Close(); end;
            Want(R, 'ctlvalue');
        end;
        [Test] procedure EvalCountCodeunitResult() var R: Integer; begin
            Made := 0;
            with MakeSub() do begin SetNum(1); SetNum(GetNum() + 1); R := GetNum(); end;
            Want(Format(R) + '/' + Format(Made), '0/4');
        end;
        [Test] procedure EvalCountRecordResult() var R: Text; begin
            Made := 0;
            with MakeRow() do begin Name := 'changed'; R := \"No.\" + '/' + Name; end;
            Want(R + '/' + Format(Made), 'M2/made/3');
        end;
        [Test] procedure EvalEmptyBlock() begin
            Made := 0;
            with MakeSub() do begin end;
            Want(Format(Made), '0');
        end;
        [Test] procedure OtherTypes() var L: List of [Integer]; D: Dictionary of [Integer, Integer]; J: JsonObject;
            T: TextBuilder; E: XmlElement; Ref: RecordRef; R: Text; begin
            with L do begin Add(1); Add(2); R := Format(Count); end;
            with D do begin Add(1, 2); R += '/' + Format(Count); end;
            with J do begin Add('a', 1); R += '/' + Format(Contains('a')); end;
            with T do begin Append('ab'); R += '/' + ToText() + Format(Length); end;
            E := XmlElement.Create('e');
            with E do begin SetAttribute('a', 'b'); R += '/' + Name; end;
            with Ref do begin Open(63140); R += '/' + Format(Number); Close(); end;
            Want(R + '/' + Format(L.Count) + '/' + Format(T.Length), '2/1/Yes/ab2/e/63140/2/2');
        end;
        [Test] procedure CodeunitProcedureVsLocal() var C: Codeunit \"W Sub\"; LocalName: Text; R: Text; begin
            LocalName := 'local';
            with C do R := LocalName;
            Want(R, 'subject');
        end;
        [Test] procedure QueryColumnVsGlobal() var Row: Record \"W Row\"; S: Query \"W Query\"; R: Text; begin
            Row.DeleteAll(); Row.\"No.\" := 'COL'; Row.Insert(); NoCol := 'global';
            with S do begin Open(); if Read() then R := NoCol; Close(); end;
            Want(R, 'COL');
        end;
        [Test] procedure NestedCodeunits() var A: Codeunit \"W Sub\"; B: Codeunit \"W Sub2\"; R: Text; begin
            with A do with B do begin SetNum(2); R := Format(GetNum()) + '/' + OnlySub() + '/' + Only2(); end;
            Want(R + '/a=' + Format(A.GetNum()) + '/b=' + Format(B.GetNum()), '1002/onlysub0/only2/a=0/b=1002');
        end;
        [Test] procedure CodeunitInsideRecord() var C: Codeunit \"W Sub\"; Row: Record \"W Row\"; R: Text; begin
            C.SetNum(3);
            with Row do with C do R := Format(GetNum()) + '/' + OnlySub() + '/' + Format(StrLen(\"No.\"));
            Want(R, '3/onlysub3/0');
        end;
        [Test] procedure CodeunitInsideArrayElement() var C: Codeunit \"W Sub\"; Rows: array[2] of Record \"W Row\"; R: Text; begin
            C.SetNum(3); Rows[2].\"No.\" := 'AB';
            with Rows[2] do with C do R := Format(GetNum()) + '/' + OnlySub() + '/' + Format(StrLen(\"No.\"));
            Want(R, '3/onlysub3/2');
        end;
        [Test] procedure UnmeasuredInside() var C: Codeunit \"W Sub\"; F: FieldRef; begin with C do with F do Want(Name(), ''); end;
        [Test] procedure Unmeasured() var S: SessionSettings; begin with S do Init(); end;
        [Test] procedure Other() begin end;
    }";

#[test]
fn a_with_over_any_measured_subject_gives_bc_s_result() {
    for (name, outcome) in al_testkit::outcomes_in(OBJECTS, "T") {
        match &*name {
            "Unmeasured" | "UnmeasuredInside" => {
                assert!(
                    matches!(&outcome, Outcome::NotRun(why) if why.contains("with on a value of type")),
                    "{name}: {outcome:?}"
                )
            }
            _ => assert_eq!(outcome, Outcome::Pass, "{name}"),
        }
    }
}
