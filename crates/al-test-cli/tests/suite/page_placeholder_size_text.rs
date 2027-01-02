//! A number computed from the byte size of a placeholder report output is unknown, and the run refuses only where a test or a
//! trigger sees it (al-runner issue 11423, `al_builtins::unknown_number`). The largest user is a page part that computes the text
//! of a size control from the stored size of an attachment in OnAfterGetRecord. Rust tests: no answer of Business Central is
//! asked, only that nothing unknown is seen.

use al_testrun::Outcome;

const SRC: &str = r#"
table 50970 "PSA File"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[50]) { }
        field(3; Data; Blob) { }
        field(4; Bytes; Integer) { }
        field(5; Shown; Decimal) { }
        field(6; Note; Text[2048]) { }
    }
    keys { key(PK; Id) { } }
}

table 50971 "PSA Other"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

report 50971 "PSA Word"
{
    UsageCategory = None;
    DefaultRenderingLayout = WordOne;
    dataset { dataitem(T; "PSA Other") { column(Id; Id) { } } }
    rendering { layout(WordOne) { Type = Word; LayoutFile = 'PsaWord.docx'; } }
}

codeunit 50972 "PSA Size"
{
    procedure Size(): Integer
    var Tmp: Record "PSA File" temporary; Out: OutStream; Row: Record "PSA Other";
    begin
        if Row.IsEmpty() then Row.Insert();
        Tmp.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"PSA Word", '', ReportFormat::Html, Out);
        exit(Tmp.Data.Length());
    end;

    procedure Shown(Bytes: Integer): Text
    var Amount: Decimal; UnitName: Text; ShownLbl: Label '%1 %2';
    begin
        Amount := Bytes / 1024;
        if Amount < 1024 then
            UnitName := 'KB'
        else begin
            Amount := Amount / 1024;
            UnitName := 'MB'
        end;
        exit(StrSubstNo(ShownLbl, Round(Amount, 1, '>'), UnitName));
    end;
}

page 50973 "PSA Files"
{
    PageType = ListPart;
    SourceTable = "PSA File";
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Name; Rec.Name) { }
                field(SizeShown; SizeShown) { }
                field(UnitShown; UnitShown) { }
                field(Kilo; Kilo) { }
            }
        }
    }
    var SizeShown: Text; UnitShown: Text; Kilo: Decimal;

    trigger OnAfterGetRecord()
    var S: Codeunit "PSA Size";
    begin
        SizeShown := S.Shown(Rec.Bytes);
        Kilo := Rec.Bytes / 1024;
        if Kilo > 1024 then
            UnitShown := 'large'
        else
            UnitShown := 'small';
    end;
}

page 50974 "PSA Host"
{
    PageType = Card;
    SourceTable = "PSA File";
    layout { area(Content) { field(Id; Rec.Id) { } part(Files; "PSA Files") { } } }
}

codeunit 50975 "PSA Page Tests"
{
    Subtype = Test;

    local procedure Seed(Unknown: Boolean)
    var F: Record "PSA File"; S: Codeunit "PSA Size";
    begin
        F.DeleteAll();
        F.Id := 1; F.Name := 'a.pdf'; F.Bytes := 2048; if Unknown then F.Bytes := S.Size(); F.Insert();
        F.Id := 2; F.Name := 'b.pdf'; F.Bytes := 3 * 1024 * 1024; if Unknown then F.Bytes := S.Size(); F.Insert();
    end;

    [Test]
    procedure RowsMovedAndNothingRead()
    var P: TestPage "PSA Host";
    begin
        Seed(true);
        P.OpenEdit();
        P.Files.First();
        if P.Files.Name.Value() <> 'a.pdf' then Error('first: %1', P.Files.Name.Value());
        if not P.Files.Next() then Error('no second row');
        if P.Files.Name.Value() <> 'b.pdf' then Error('second: %1', P.Files.Name.Value());
        P.Close();
    end;

    [Test]
    procedure TextFromLocalsRead()
    var P: TestPage "PSA Host";
    begin
        Seed(true);
        P.OpenEdit();
        P.Files.First();
        if P.Files.SizeShown.Value() = '2 KB' then;
    end;

    [Test]
    procedure TextOfAGlobalRead()
    var P: TestPage "PSA Host";
    begin
        Seed(true);
        P.OpenEdit();
        P.Files.First();
        if P.Files.UnitShown.Value() = 'small' then;
    end;

    [Test]
    procedure TextAsserted()
    var P: TestPage "PSA Host";
    begin
        Seed(true);
        P.OpenEdit();
        P.Files.First();
        P.Files.SizeShown.AssertEquals('2 KB');
    end;

    [Test]
    procedure NumberRead()
    var P: TestPage "PSA Host";
    begin
        Seed(true);
        P.OpenEdit();
        P.Files.First();
        if P.Files.Kilo.Value() = '2' then;
    end;

    [Test]
    procedure KnownSizesRead()
    var P: TestPage "PSA Host";
    begin
        Seed(false);
        P.OpenEdit();
        P.Files.First();
        P.Files.SizeShown.AssertEquals('2 KB');
        P.Files.UnitShown.AssertEquals('small');
        P.Files.Next();
        P.Files.SizeShown.AssertEquals('3 MB');
        P.Files.UnitShown.AssertEquals('large');
    end;
}

codeunit 50976 "PSA Served"
{
    Subtype = Test;
    var S: Codeunit "PSA Size"; GlobalText: Text; GlobalNumber: Decimal;

    [Test]
    procedure ArithmeticAgainstZero()
    var X: Decimal; I: Integer; B: BigInteger;
    begin
        X := S.Size() / 1024;
        if not (X > 0) then Error('quotient');
        if X = 0 then Error('quotient zero');
        X := X * 3 + 1;
        if X <= 0 then Error('product and sum');
        X := -X;
        if X >= 0 then Error('minus');
        if Abs(X) <= 0 then Error('abs');
        if Round(Abs(X), 1, '>') <= 0 then Error('round');
        if Power(S.Size(), 2) <= 0 then Error('power');
        I := S.Size() - 1;
        I := S.Size() div 2;
        I := S.Size() mod 1000;
        B := S.Size();
        B := B * 1000 + 5;
        if B <= 0 then Error('BigInteger');
    end;

    [Test]
    procedure BranchesAssignOtherVariables()
    var A: Text; B: Text; N: Integer; Untouched: Text;
    begin
        N := 4;
        Untouched := 'kept';
        if S.Size() > 1000 then A := 'x' else begin B := 'y'; N := 5; end;
        if Untouched <> 'kept' then Error('untouched: %1', Untouched);
        if N <= 0 then Error('4 and 5 are both greater than 0');
    end;

    [Test]
    procedure KnownConditionKeepsItsValues()
    var A: Text;
    begin
        if S.Size() > 0 then A := 'x' else A := 'y';
        if A <> 'x' then Error('A: %1', A);
    end;

    [Test]
    procedure CaseOnTheSize()
    var A: Text; B: Text; N: Integer;
    begin
        N := S.Size();
        case S.Size() of
            1: A := 'one';
            2 .. 1000, 1024: begin A := 'some'; B := 'b'; end;
            else A := 'many';
        end;
        case true of
            N < 1000: A := 'small';
            else A := 'large';
        end;
    end;

    [Test]
    procedure NestedAndCombined()
    var X: Decimal; N: Integer; A: Text;
    begin
        N := 1;
        X := S.Size() / 1024;
        if X >= 1024 then begin
            X := X / 1024;
            if X >= 1024 then begin X := X / 1024; A := 'GB'; end else A := 'MB';
        end else
            if N = 1 then A := 'KB' else A := '';
        if (X > 10) and not (X > 20) then A := 'between';
        if X in [10 .. 20] then A := 'between';
        if X <= 0 then Error('X is greater than 0 in every branch');
    end;

    [Test]
    procedure GlobalsAssigned()
    begin
        GlobalText := 'old';
        if S.Size() > 1024 then begin GlobalText := 'new'; GlobalNumber := 2; end else GlobalNumber := 1;
        if GlobalNumber <= 0 then Error('1 and 2 are both greater than 0');
    end;

    [Test]
    procedure BranchesAmongOtherStatements()
    var I: Integer; N: Integer; M: Integer; A: Text;
    begin
        for I := 1 to 3 do begin
            if I in [2 .. 3] then A += 'x';
            if S.Size() > I then N := I else N := I + 1;
            case I of
                1: M += 1;
                else M += 10;
            end;
        end;
        asserterror Error('between');
        if S.Size() > 0 then A += 'y';
        if (M <> 21) or (A <> 'xxy') then Error('M %1 A %2', M, A);
        if N <= 0 then Error('3 and 4 are both greater than 0');
    end;

    [Test]
    procedure OneArmAndSafeDivisors()
    var A: Text; N: Integer; D: Decimal; I: Integer;
    begin
        I := S.Size();
        if S.Size() > 1000 then A := 'x';
        case S.Size() of
            1: N := 7 div 1;
            2: N := 7 div -2;
        end;
        if S.Size() > 1000 then D := I / 1 else D := I / -2;
        if N < 0 then N := 0;
        N := Round(S.Size() / 1024, 1);
        N := Abs(Round(S.Size() / 1024, 10, '<'));
        N := I div 2;
    end;

    [Test]
    procedure TextsMade()
    var A: Text; B: Text;
    begin
        A := Format(S.Size());
        B := 'size: ' + A;
        A += ' bytes';
        B := StrSubstNo('%1, %2', A, S.Size() / 1024);
        A := S.Shown(S.Size());
    end;
}

report 50978 "PSA Dataset"
{
    UsageCategory = None;
    dataset { dataitem(T; "PSA Other") { column(SizeText; SizeText) { } } }
    var SizeText: Text;
    trigger OnPreReport()
    var S: Codeunit "PSA Size";
    begin
        SizeText := Format(S.Size());
    end;
}

xmlport 50979 "PSA Export"
{
    schema
    {
        textelement(Root)
        {
            textelement(SizeText)
            {
                trigger OnBeforePassVariable()
                var S: Codeunit "PSA Size";
                begin
                    SizeText := Format(S.Size());
                end;
            }
        }
    }
}

page 50980 "PSA Captioned"
{
    layout { area(Content) { field(Shown; Shown) { CaptionClass = Class; } } }
    var Shown: Text; Class: Text;
    trigger OnOpenPage()
    var S: Codeunit "PSA Size";
    begin
        Class := '3,' + Format(S.Size());
    end;
}

codeunit 50981 "PSA Single"
{
    SingleInstance = true;
    var Held: Integer;
    procedure Run(Bytes: Integer)
    begin
        if Bytes > 1000 then Held := 1 else Held := 2;
    end;
}

codeunit 50977 "PSA Refused"
{
    Subtype = Test;
    var S: Codeunit "PSA Size"; Calls: Integer;

    local procedure Called(): Text begin Calls += 1; exit('called'); end;
    local procedure IsLarge(Large: Boolean): Boolean begin exit(Large); end;

    [Test] procedure BranchCalls() var A: Text; begin if S.Size() > 1000 then A := Called() else A := 'y'; end;
    [Test] procedure BranchCallsAlone() begin if S.Size() > 1000 then Called(); end;
    [Test] procedure BranchExits() begin if S.Size() > 1000 then exit; end;
    [Test] procedure BranchErrors() begin if S.Size() > 1000 then Error('large'); end;
    [Test] procedure BranchWritesField() var F: Record "PSA File"; begin if S.Size() > 1000 then F.Name := 'x' else F.Name := 'y'; end;
    [Test] procedure BranchAssignsBoolean() var B: Boolean; begin if S.Size() > 1000 then B := true; end;
    [Test] procedure BranchAssignsElement() var A: array[2] of Text; begin if S.Size() > 1000 then A[1] := 'x'; end;
    [Test] procedure BranchCouldOverflow() var N: Integer; begin N := 2147483647; if S.Size() > 1000 then N := N + 1; end;
    [Test] procedure BranchCouldDivideByZero() var N: Decimal; Z: Decimal; begin if S.Size() > 1000 then N := 1 / Z; end;
    [Test] procedure CaseBranchCalls() var A: Text; begin case S.Size() of 1: A := 'x'; 2: A := Called(); end; end;
    [Test] procedure CaseLabelCalls() var A: Text; begin case S.Size() of 1: A := 'x'; StrLen(Called()): A := 'y'; end; end;
    [Test] procedure ConditionInCall() var A: Text; begin if IsLarge(S.Size() > 1000) then A := 'x' else A := 'y'; end;
    [Test] procedure ConditionWithCall() var A: Text; begin if (S.Size() > 1000) and IsLarge(true) then A := 'x' else A := 'y'; end;
    [Test] procedure LoopCondition() var N: Integer; begin while S.Size() > N + 1000 do N += 1000; end;
    [Test] procedure BooleanStored() var B: Boolean; begin B := S.Size() > 1000; end;
    [Test] procedure TextAfterBranchCompared() var A: Text; begin if S.Size() > 1000 then A := 'x' else A := 'y'; if A = 'x' then Error('x'); end;
    [Test] procedure OldTextMayStay() var A: Text; begin A := 'old'; if S.Size() > 1000 then A := 'new'; if A = 'old' then Error('old'); end;
    [Test] procedure NumberAfterBranchCompared() var N: Integer; begin if S.Size() > 1000 then N := 1 else N := 2; if N = 1 then Error('1'); end;
    [Test] procedure TextInError() begin Error(S.Shown(S.Size())); end;
    [Test] procedure TextInMessage() begin Message(S.Shown(S.Size())); end;
    [Test] procedure TextIntoField() var F: Record "PSA File"; begin F.Note := S.Shown(S.Size()); end;
    [Test] procedure TextIntoShortText() var A: Text[30]; begin A := S.Shown(S.Size()); end;
    [Test] procedure TextLength() begin if StrLen(S.Shown(S.Size())) > 3 then; end;
    [Test] procedure AppendThenError() var A: Text; begin A := Format(S.Size()); A += ' bytes'; Error(A); end;
    [Test] procedure AppendSizeTextThenCompared() var A: Text; begin A := 'a'; A += Format(S.Size()); if A = 'a1' then Error('1'); end;
    [Test] procedure AppendToShortText() var A: Text[10]; begin A := 'a'; A += Format(S.Size()); end;
    [Test] procedure AppendToField() var F: Record "PSA File"; begin F.Note += S.Shown(S.Size()); end;
    [Test] procedure SizeTextCharRead() var A: Text; begin A := Format(S.Size()); if A[1] = '1' then Error('1'); end;
    [Test] procedure SizeTextInDataset() var Tmp: Record "PSA File" temporary; Out: OutStream; begin if S.Size() = 0 then; Tmp.Data.CreateOutStream(Out); Report.SaveAs(Report::"PSA Dataset", '', ReportFormat::Xml, Out); end;
    [Test] procedure SizeTextInXmlPort() var Tmp: Record "PSA File" temporary; Out: OutStream; begin Tmp.Data.CreateOutStream(Out); Xmlport.Export(Xmlport::"PSA Export", Out); end;
    [Test] procedure CaptionClassRead() var P: TestPage "PSA Captioned"; begin P.OpenView(); if P.Shown.Caption() = '1' then; end;
    [Test] procedure ComputedIntoField() var F: Record "PSA File"; begin F.Shown := S.Size() / 1024; end;
    [Test] procedure IntegerSumOverflow() var N: Integer; begin N := S.Size() + 1; end;
    [Test] procedure IntegerProductOverflow() var N: Integer; begin N := S.Size() * 2; end;
    [Test] procedure DecimalIntoIntegerOverflow() var N: Integer; D: Decimal; begin D := S.Size(); D := D * 2; N := D; end;
    [Test] procedure PowerOverflow() var D: Decimal; begin D := Power(S.Size(), 9); end;
    [Test] procedure DividedByTheSize() var D: Decimal; begin D := 1 / S.Size(); end;
    [Test] procedure ModuloTheSize() var N: Integer; begin N := 100 mod S.Size(); end;
    [Test] procedure DifferenceAgainstZero() begin if S.Size() - 1 = 0 then Error('one byte'); end;
    [Test] procedure RoundToZero() begin if Round(S.Size() / 1024, 1) = 0 then Error('zero'); end;
    [Test] procedure RoundPrecisionUnknown() var D: Decimal; begin D := Round(10, S.Size()); end;

    [Test] procedure BranchMessages() begin if S.Size() > 1000 then Message('large'); end;
    [Test] procedure TernaryOnTheSize() var A: Text; begin A := S.Size() > 1000 ? 'x' : 'y'; end;
    [Test] procedure BranchSingleInstanceGlobal() var Single: Codeunit "PSA Single"; begin Single.Run(S.Size()); end;
    [Test] procedure ElseCouldOverflow() var N: Integer; M: Integer; begin N := 2147483647; if S.Size() > 1000 then M := 1 else M := N + 1; end;
    [Test] procedure ElseCouldDivideByZero() var N: Decimal; Z: Decimal; begin if S.Size() > 1000 then N := 1 else N := 1 / Z; end;
    [Test] procedure BranchDividesByZeroConstant() var N: Integer; begin if S.Size() > 1000 then N := 1 div 0; end;
    [Test] procedure BranchDividesByMinusOne() var N: Integer; M: Integer; begin M := 5; if S.Size() > 1000 then N := M div -1; end;
    [Test] procedure BranchTakesModOfMinusOne() var N: Integer; M: Integer; begin M := 5; if S.Size() > 1000 then N := M mod -1; end;
    [Test] procedure BranchDividesByVariable() var N: Decimal; D: Decimal; begin D := 2; if S.Size() > 1000 then N := 10 / D; end;
    [Test] procedure BranchRoundsByVariable() var N: Decimal; P: Decimal; begin P := 1; if S.Size() > 1000 then N := Round(2.5, P); end;
    [Test] procedure BranchRaisesPower() var N: Decimal; K: Integer; begin K := 2; if S.Size() > 1000 then N := Power(2, K); end;
    [Test] procedure BranchHasTernary() var A: Text; F: Boolean; begin if S.Size() > 1000 then A := F ? 'x' : 'y'; end;
    [Test] procedure BranchAssignsShortText() var A: Text[3]; begin if S.Size() > 1000 then A := 'x' else A := 'y'; end;
    [Test] procedure HalfIntoInteger() var N: Integer; begin N := (S.Size() - 1) * 0.5; end;
    [Test] procedure ThirdOfRemainderIntoInteger() var N: Integer; begin N := (S.Size() mod 3) / 3; end;
    [Test] procedure HullWithAHalfIntoInteger() var D: Decimal; N: Integer; begin case S.Size() of 1: D := 0; 2: D := 1; else D := 0.5; end; N := D; end;
    [Test] procedure FineRoundIntoBigInteger() var B: BigInteger; begin B := Round(S.Size() / 1024, 0.01); end;
    [Test] procedure StoreInBlob() var F: Record "PSA File" temporary; O: OutStream; begin F.Data.CreateOutStream(O); O.WriteText(Format(S.Size())); end;
    [Test] procedure StoreInFileStream() var Fl: File; O: OutStream; begin Fl.Create('out/psa.bin'); Fl.CreateOutStream(O); O.Write(S.Size() / 1024); end;
    [Test] procedure StoreInIsolatedStorage() begin IsolatedStorage.Set('k', Format(S.Size())); end;
    [Test] procedure StoreInVariant() var V: Variant; begin V := S.Size() / 1024; end;
    [Test] procedure StoreTextInVariant() var V: Variant; begin V := Format(S.Size()); end;
}
"#;

const SIZE: &str = "the byte size of a placeholder";

fn assert_pass(codeunit: &str) {
    let all = al_testkit::outcomes_in(SRC, codeunit);
    let wrong: Vec<_> = all.iter().filter(|(_, o)| *o != Outcome::Pass).collect();
    assert!(!all.is_empty() && wrong.is_empty(), "not passed: {wrong:#?}");
}

fn refused(o: &Outcome) -> bool {
    matches!(o, Outcome::NotRun(why) if why.contains(SIZE))
}

#[test]
fn a_part_that_computes_a_size_text_nobody_reads_runs() {
    let all = al_testkit::outcomes_in(SRC, "PSA Page Tests");
    let wrong: Vec<_> = all
        .iter()
        .filter(|(n, o)| match n.as_str() {
            "TextFromLocalsRead" | "TextOfAGlobalRead" | "TextAsserted" | "NumberRead" => !refused(o),
            _ => *o != Outcome::Pass,
        })
        .collect();
    assert!(all.len() == 6 && wrong.is_empty(), "wrong: {wrong:#?}");
}

#[test]
fn an_unknown_number_stays_unknown_until_it_is_seen() {
    assert_pass("PSA Served");
}

#[test]
fn a_look_at_an_unknown_number_refuses() {
    let all = al_testkit::outcomes_in(SRC, "PSA Refused");
    // Where the refusal is made at the place that would show the value, its text names the place.
    let wrong: Vec<_> = all
        .iter()
        .filter(|(n, o)| {
            let place = match n.as_str() {
                "SizeTextInXmlPort" => "an XmlPort exports",
                "CaptionClassRead" => "CaptionClass",
                // The index read refuses any text with a character the runtime does not know.
                "SizeTextCharRead" => return !matches!(o, Outcome::NotRun(why) if why.contains("indexing Text")),
                _ => "",
            };
            !refused(o) || !matches!(o, Outcome::NotRun(why) if why.contains(place))
        })
        .collect();
    assert!(
        all.len() == 63 && wrong.is_empty(),
        "{} tests, not refused: {wrong:#?}",
        all.len()
    );
}
