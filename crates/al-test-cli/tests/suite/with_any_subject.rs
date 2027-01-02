//! al-runner issue 12504: `with X do` for a subject that is no record variable. Each expected value is BC's, from
//! corpus-pr3073:"WOBFlow" (F07, F08, F10, F24) and corpus-pr3073:"WOBNames" (N01, N13, N15, N16, N18), under
//! assumption with-any-subject. Errors and coverage name the line the statement is written on, as for `X.Name`.

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const OBJECTS: &str = "
    table 63140 \"W Row\" { fields { field(1; \"No.\"; Code[10]) { } field(2; Name; Text[50]) { } }
        keys { key(PK; \"No.\") { } } }
    page 63141 \"W Page\" { PageType = Card; SourceTable = \"W Row\"; Caption = 'PageCap';
        layout { area(Content) { field(NameCtl; Rec.Name) { ApplicationArea = All; } } } }
    page 63150 \"W Part\" { PageType = ListPart; SourceTable = \"W Row\";
        layout { area(Content) { repeater(R) { field(PartNo; Rec.\"No.\") { ApplicationArea = All; } } } } }
    page 63151 \"W Host\" { PageType = Card;
        layout { area(Content) { part(Sub; \"W Part\") { ApplicationArea = All; } group(Grp) { } } } }
    query 63142 \"W Query\" { elements { dataitem(R; \"W Row\") { column(NoCol; \"No.\") { } } } }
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
    interface \"W IFace\" { procedure Four(): Integer; }
    codeunit 63152 \"W Impl\" implements \"W IFace\" { procedure Four(): Integer begin exit(4); end; }
    codeunit 63145 T { Subtype = Test;
        var Made: Integer; NoCol: Text;

        local procedure Want(Got: Text; Expected: Text) begin
            if Got <> Expected then Error('got %1, BC gives %2', Got, Expected);
        end;
        local procedure MakeSub() C: Codeunit \"W Sub\" begin Made += 1; end;
        local procedure MakeText(): Text begin Made += 1; exit('m' + Format(Made)); end;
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
        [Test] procedure TestPartRepeaterVsLocal() var Row: Record \"W Row\"; P: TestPage \"W Host\"; R: Text; begin
            Row.DeleteAll(); Row.\"No.\" := 'A'; Row.Insert(); P.OpenEdit();
            with P.Sub do begin First(); R := PartNo.Value(); end;
            Want(R, 'A');
        end;
        [Test] procedure UnmeasuredGroup() var P: TestPage \"W Host\"; Grp: Text; begin
            P.OpenEdit();
            with P do Grp := 'x';
        end;
        [Test] procedure EvalCountCodeunitResult() var R: Integer; begin
            Made := 0;
            with MakeSub() do begin SetNum(1); SetNum(GetNum() + 1); R := GetNum(); end;
            Want(Format(R) + '/' + Format(Made), '0/4');
        end;
        local procedure MakeIFace() I: Interface \"W IFace\"; var C: Codeunit \"W Impl\"; begin I := C; end;
        [Test] procedure InterfaceSubjects() var I: Interface \"W IFace\"; A: array[1] of Interface \"W IFace\"; R: Text; begin
            I := MakeIFace(); A[1] := I;
            with I do R := Format(Four());
            with MakeIFace() do R += Format(Four());
            with A[1] do R += Format(Four());
            Want(R, '444');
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
        [Test] procedure UnmeasuredInside() var C: Codeunit \"W Sub\"; X: XmlDocumentType; begin
            with C do with X do SetName('a'); end;
        [Test] procedure Unmeasured() var X: XmlDocumentType; begin with X do SetName('a'); end;
        [Test] procedure Other() begin end;
        [Test] procedure ValueSubjects() var V: Text; I: Integer; Info: ErrorInfo; Year: Integer; D: Date; R: Text; begin
            V := 'Ab'; I := 41; Year := 1; D := 20240315D;
            with V do begin R := ToUpper(); V := 'zz'; R += '/' + ToUpper(); end;
            with I do begin I := 42; R += '/' + ToText(); end;
            with D do R += '/' + Format(Year);
            with Info do begin Message := 'set'; R += '/' + Message; end;
            Want(R + '/' + Info.Message, 'AB/ZZ/42/2024/set/set');
        end;
        [Test] procedure FunctionResultText() var R: Text; begin
            Made := 0;
            with MakeText() do R := ToUpper() + '/' + ToUpper();
            with MakeText() do begin end;
            Want(R + '/' + Format(Made), 'M1/M2/2');
        end;
        [Test] procedure StaticClass() var G: Guid; R: Text; begin
            with System do R := Format(IsNullGuid(G)) + '/' + Format(Round(1.6, 1));
            with ProductName do R += '/' + Short();
            Want(R, 'Yes/2/' + ProductName.Short());
        end;
        [Test] procedure BaseVariable() var P: Page \"W Base\"; begin Want(P.BaseList(), '2/99'); end;
        [Test] procedure ThisGlobalVariable() var C: Codeunit \"W This\"; begin Want(C.GlobalVsLocal(), '7/100'); end;
        [Test] procedure ThisLocalProcedure() var C: Codeunit \"W This\"; begin Want(C.LocalProcVsLocal(), 'local/lproc'); end;
        [Test] procedure ThisGlobalProcedure() var C: Codeunit \"W This\"; begin Want(C.GlobalProcVsLocal(), 'gproc/this'); end;
        [Test] procedure ThisInsideOuter() var C: Codeunit \"W This\"; begin Want(C.InsideOuter(), 'outer/7/this'); end;
        [Test] procedure CurrPageInsideWith() var P: Page \"W Held\"; begin Want(Format(P.Nested()), '5'); end;
        [Test] procedure ParenthesizedCodeunit()var C: Codeunit \"W Sub\"; begin with (C) do SetNum(1); end;
    }
    page 63154 \"W Held\" { PageType = Card; protected var Held: Codeunit \"W Sub\";
        procedure Nested() R: Integer var C: Codeunit \"W Sub2\"; begin
            Held.SetNum(5);
            with C do with CurrPage.Held do R := GetNum();
        end;
    }
    page 63148\"W Base\" { PageType = Card; protected var Items: List of [Integer]; }
    pageextension 63149 \"W Base Ext\" extends \"W Base\" {
        procedure BaseList() R: Text var Count: Integer; begin
            Count := 99;
            with Items do begin Add(1); Add(2); R := Format(Count); end;
            R += '/' + Format(Count);
        end;
    }
    codeunit 63146 \"W Outer\" {
        procedure LProc(): Text begin exit('outer'); end;
        procedure IProc(): Text begin exit('outer'); end;
        procedure Num(): Integer begin exit(7); end;
    }
    codeunit 63147 \"W This\" {
        var Num: Integer;
        procedure GProc(): Text begin exit('gproc'); end;
        internal procedure IProc(): Text begin exit('this'); end;
        local procedure LProc(): Text begin exit('lproc'); end;
        procedure GlobalVsLocal() R: Text var Num: Integer; begin
            this.Num := 100; Num := 7;
            with this do R := Format(Num) + '/' + Format(this.Num);
        end;
        procedure LocalProcVsLocal() R: Text var LProc: Text; begin
            LProc := 'local';
            with this do R := LProc + '/' + LProc();
        end;
        procedure GlobalProcVsLocal() R: Text var GProc: Text; IProc: Text; begin
            GProc := 'local'; IProc := 'local';
            with this do R := GProc + '/' + IProc;
        end;
        procedure InsideOuter() R: Text var Outer: Codeunit \"W Outer\"; begin
            Num := 100;
            with Outer do with this do R := LProc() + '/' + Format(Num) + '/' + IProc();
        end;
    }";

#[test]
fn a_with_over_any_measured_subject_gives_bc_s_result() {
    for (name, outcome, marks) in al_testkit::outcomes_and_marks_alone_in(OBJECTS, "T") {
        let flagged = marks.contains(&Assumption::WithAnySubject);
        assert_eq!(
            flagged,
            outcome == Outcome::Pass && name != "Other",
            "{name}: {marks:?}"
        );
        match &*name {
            // The refusal names the statement that has no pin, not the codeunit around it.
            "Unmeasured" | "UnmeasuredInside" => assert!(
                matches!(&outcome, Outcome::NotRun(why) if why.contains("with on a value of type XmlDocumentType")),
                "{name}: {outcome:?}"
            ),
            // A repeater is no member (standalone cell T15); a group was not measured.
            "UnmeasuredGroup" => assert!(
                matches!(&outcome, Outcome::NotRun(why) if why.contains("with on a value of type TestPage")),
                "{name}: {outcome:?}"
            ),
            _ => assert_eq!(outcome, Outcome::Pass, "{name}"),
        }
    }
}

/// A record subject that is written without a call or an index is the record itself: it runs as before and carries no
/// assumption.
#[test]
fn a_with_over_a_record_without_a_call_or_an_index_is_no_assumed_step() {
    let objects = "
    table 63152 \"W Plain\" { fields { field(1; \"No.\"; Code[10]) { } } keys { key(PK; \"No.\") { } }
        procedure Own(): Code[10] begin with this do exit(\"No.\"); end; }
    codeunit 63153 T { Subtype = Test;
        [Test] procedure Parenthesized() var Row: Record \"W Plain\"; begin
            with (Row) do \"No.\" := 'A';
            if Row.\"No.\" <> 'A' then Error('x');
        end;
        [Test] procedure ThisInATable() var Row: Record \"W Plain\"; begin
            Row.\"No.\" := 'B';
            if Row.Own() <> 'B' then Error('x');
        end;
    }";
    for (name, outcome, marks) in al_testkit::outcomes_and_marks_alone_in(objects, "T") {
        assert_eq!(outcome, Outcome::Pass, "{name}");
        assert!(!marks.contains(&Assumption::WithAnySubject), "{name}: {marks:?}");
    }
}

/// Parentheses around a subject change nothing, for every kind of subject (BC 28.5 standalone cells R01 to R21, assumption
/// with-any-subject).
#[test]
fn parentheses_around_a_with_subject_change_nothing() {
    let objects = "
    codeunit 63154 \"W Paren\" {
        procedure Mark(): Integer begin exit(4); end;
        procedure Two() R: Integer begin with ((this)) do R := Mark(); end;
    }
    codeunit 63155 T { Subtype = Test;
        var Count: Integer;
        [Test] procedure Variable() var C: Codeunit \"W Paren\"; begin
            with (C) do if Mark() <> 4 then Error('x');
            with ((C)) do if Mark() <> 4 then Error('x');
        end;
        [Test] procedure This() var C: Codeunit \"W Paren\"; begin
            if C.Two() <> 4 then Error('x');
        end;
        [Test] procedure Value() var L: List of [Text]; begin
            Count := 99;
            with (L) do begin Add('a'); if Count <> 1 then Error('x'); end;
        end;
        [Test] procedure TypeName() begin
            with (Session) do if ApplicationArea() <> '' then Error('x');
        end;
    }";
    for (name, outcome, marks) in al_testkit::outcomes_and_marks_alone_in(objects, "T") {
        assert_eq!(outcome, Outcome::Pass, "{name}");
        assert!(marks.contains(&Assumption::WithAnySubject), "{name}: {marks:?}");
    }
}

/// The runner's Test ID and Method ID are its own numbers, so a local that keeps one may only be used in the measured
/// ways (`al-sema` lower/coverage_ids.rs). The uses after the `with` statement count as much as those in it.
#[test]
fn a_coverage_id_kept_in_a_with_is_refused_for_its_use_after_the_statement() {
    // The ids and field numbers of the platform's tables; the suite runs without the System app.
    let src = "
    table 2000000288 \"Code Coverage Test Lookup\" { fields { field(1; \"Test ID\"; Integer) { } field(3; \"Method ID\"; Integer) { } } }
    table 2000000289 \"Code Coverage Tests Run\" { fields { field(1; \"Test ID\"; Integer) { } field(3; \"Method ID\"; Integer) { } } }
    codeunit 63152 \"H Sub\" { procedure OnlySub() begin end; }
    codeunit 63153 H { Subtype = Test;
        [Test] procedure MethodIdShown() var C: Codeunit \"H Sub\"; R: Record \"Code Coverage Test Lookup\"; X: Integer; begin
            with C do X := R.\"Method ID\";
            if Format(X) = '' then;
        end;
        [Test] procedure MethodIdShownBefore() var C: Codeunit \"H Sub\"; R: Record \"Code Coverage Test Lookup\"; X: Integer; begin
            if Format(X) = '' then;
            with C do begin OnlySub(); X := R.\"Method ID\"; end;
        end;
        [Test] procedure TestIdShown() var C: Codeunit \"H Sub\"; R: Record \"Code Coverage Tests Run\"; X: Integer; begin
            with C do X := R.\"Test ID\";
            if Format(X) = '' then;
        end;
        [Test] procedure MethodIdCompared() var C: Codeunit \"H Sub\"; R: Record \"Code Coverage Test Lookup\"; X: Integer; begin
            with C do begin X := R.\"Method ID\"; end;
            if X = 7 then;
        end;
        [Test] procedure TestIdCompared() var C: Codeunit \"H Sub\"; R: Record \"Code Coverage Tests Run\"; X: Integer; begin
            with C do begin X := R.\"Test ID\"; end;
            if X = 1 then;
        end;
    }";
    for (name, outcome, _) in al_testkit::outcomes_and_marks_alone_in(src, "H") {
        let want = match &*name {
            "MethodIdShown" | "MethodIdShownBefore" => Some("the value of the Code Coverage Method ID is not pinned"),
            "TestIdShown" => Some("keeps the Test ID in a variable that is used in another way"),
            _ => None,
        };
        match want {
            Some(why) => assert!(
                matches!(&outcome, Outcome::NotRun(w) if w.contains(why)),
                "{name}: {outcome:?}"
            ),
            None => assert_eq!(outcome, Outcome::Pass, "{name}"),
        }
    }
}

/// The same code twice, line by line: once with `with C do`, once with `C.` before each name.
fn boom(written: (&str, &str, &str)) -> String {
    let (open, q, close) = written;
    format!(
        "codeunit 63150 \"P Sub\" {{
    procedure Num(): Integer begin exit(1); end;
    procedure Boom(N: Integer) begin Error('boom %1', N); end;
}}
codeunit 63151 P {{
    procedure Run() var C: Codeunit \"P Sub\"; I: Integer; begin
        {open}
            I :=
                {q}Num();
            if I = 1 then
                {q}Boom(I);
        {close}
    end;
    procedure Stack(): Text begin asserterror Run(); exit(GetLastErrorCallStack()); end;
}}"
    )
}

/// The error's call stack, and how often the statement on each line of the body of `Run` ran.
fn stack_and_hits(src: &str) -> (String, std::collections::BTreeMap<u32, u32>) {
    let mut built = al_testkit::Built::from_source(src);
    built.session.enable_coverage();
    let stack = al_testkit::text(built.run_in("P", "Stack"));
    let hits: std::collections::HashMap<u32, u32> = built.session.take_coverage().into_iter().collect();
    let statements = al_testrun::coverage::statements(&built.lowered.program, |_| true, |a| a);
    let body = statements
        .iter()
        .filter(|s| s.scope == "Run" && (8..=11).contains(&s.line))
        .map(|s| (s.line, hits.get(&s.pos).copied().unwrap_or(0)))
        .collect();
    (stack, body)
}

#[test]
fn an_error_and_coverage_in_a_with_over_a_codeunit_name_the_written_lines() {
    let with = stack_and_hits(&boom(("with C do begin", "", "end;")));
    let dotted = stack_and_hits(&boom(("begin", "C.", "end;")));
    assert_eq!(with, dotted);
    assert_eq!(with.1, [(8, 1), (10, 1), (11, 1)].into(), "{}", with.0);
    assert!(with.0.contains("line"), "{}", with.0);
}
