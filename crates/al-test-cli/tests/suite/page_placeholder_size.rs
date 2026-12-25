//! ADR-040 amendment 2026-11-12b, point 4: a page compares its row with xRec and with the stored row to see what changed, and
//! `Modify` compares the record with the stored row. A placeholder's size equals a copy of itself (amendment 2026-12-24); a
//! comparison with another size or number has no answer, so the test that made one is refused, whichever step made it: an action,
//! a field, a modal page under a handler, the close at the end of the test, or a `Modify`. Rust tests: the corpus has no case
//! that puts BC's size on a page.

use al_testrun::Outcome;

const SRC: &str = r#"
table 50960 "PSP Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Integer) { }
        field(3; Txt; Text[30]) { }
        field(4; Data; Blob) { }
    }
    keys { key(PK; Id) { } }
    trigger OnModify()
    var L: Record "PSP Log";
    begin
        L.Id := L.Count() + 1;
        L.Insert();
    end;
}

table 50961 "PSP Log"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

table 50962 "PSP Other"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}

report 50963 "PSP Word"
{
    UsageCategory = None;
    DefaultRenderingLayout = WordOne;
    dataset { dataitem(T; "PSP Other") { column(Id; Id) { } } }
    rendering { layout(WordOne) { Type = Word; LayoutFile = 'PspWord.docx'; } }
}

codeunit 50964 "PSP Size"
{
    // The size of an Html placeholder.
    procedure Size(): Integer
    var Tmp: Record "PSP Row" temporary; Out: OutStream;
    begin
        Tmp.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"PSP Word", '', ReportFormat::Html, Out);
        exit(Tmp.Data.Length());
    end;
}

page 50965 "PSP Card"
{
    PageType = Card;
    SourceTable = "PSP Row";
    layout { area(Content) { field(Id; Rec.Id) { } field(Txt; Rec.Txt) { } } }
    actions
    {
        area(Processing)
        {
            action(SetSize) { trigger OnAction() var S: Codeunit "PSP Size"; begin Rec.Amount := S.Size(); end; }
            action(Refresh) { trigger OnAction() begin CurrPage.Update(); end; }
            action(SetEight) { trigger OnAction() begin Rec.Amount := 8; end; }
        }
    }
}

page 50966 "PSP Lines"
{
    PageType = ListPart;
    SourceTable = "PSP Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } field(Txt; Rec.Txt) { } } } }
}

page 50967 "PSP Host"
{
    PageType = Card;
    SourceTable = "PSP Other";
    layout { area(Content) { field(Id; Rec.Id) { } part(Lines; "PSP Lines") { } } }
}

// A table without a Blob: two Blobs of a page row are never found equal, so a row that has one is always saved.
table 50970 "PSP Plain"
{
    fields { field(1; Id; Integer) { } field(2; Amount; Integer) { } }
    keys { key(PK; Id) { } }
    trigger OnModify()
    var L: Record "PSP Log";
    begin
        L.Id := L.Count() + 1;
        L.Insert();
    end;
}

page 50971 "PSP Plain Card"
{
    PageType = Card;
    SourceTable = "PSP Plain";
    layout { area(Content) { field(Id; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(SetSize) { trigger OnAction() var S: Codeunit "PSP Size"; begin Rec.Amount := S.Size(); end; }
            action(Refresh) { trigger OnAction() begin CurrPage.Update(); end; }
        }
    }
}

codeunit 50968 "PSP Tests"
{
    Subtype = Test;

    local procedure Seed(WithSize: Boolean)
    var R: Record "PSP Row"; L: Record "PSP Log"; O: Record "PSP Other"; S: Codeunit "PSP Size";
    begin
        L.DeleteAll(); R.DeleteAll(); O.DeleteAll();
        O.Id := 1; O.Insert();
        R.Id := 1;
        if WithSize then R.Amount := S.Size() else R.Amount := 7;
        R.Insert();
        R.Id := 2; R.Amount := 7; R.Insert();
    end;

    local procedure Check(Condition: Boolean)
    begin
        if not Condition then Error('check failed');
    end;

    [Test]
    procedure ActionTwiceThenFieldRead()
    var P: TestPage "PSP Card"; L: Record "PSP Log";
    begin
        Seed(false);
        P.OpenEdit();
        P.SetSize.Invoke();
        P.SetSize.Invoke();
        P.Txt.Value();
        Check(L.Count() >= 0);
    end;

    [Test]
    procedure ActionThenSetValueAndClose()
    var P: TestPage "PSP Card";
    begin
        Seed(false);
        P.OpenEdit();
        P.SetSize.Invoke();
        P.Txt.SetValue('x');
        P.Close();
    end;

    [Test]
    procedure ActionThenTestEnds()
    var P: TestPage "PSP Card";
    begin
        Seed(false);
        P.OpenEdit();
        P.SetSize.Invoke();
        P.Txt.SetValue('x');
    end;

    [Test]
    [HandlerFunctions('SetSizeTwiceAndOk')]
    procedure ModalPageUnderHandler()
    var R: Record "PSP Row";
    begin
        Seed(false);
        R.Get(1);
        Page.RunModal(Page::"PSP Card", R);
    end;

    [ModalPageHandler]
    procedure SetSizeTwiceAndOk(var P: TestPage "PSP Card")
    begin
        P.SetSize.Invoke();
        P.SetSize.Invoke();
        P.OK().Invoke();
    end;

}

// Two sizes with an origin each: the row holds one, an action or the test sets another. A codeunit each, because a refused test
// taints the tests after it in its codeunit.
codeunit 50972 "PSP Page Size Tests"
{
    Subtype = Test;

    [Test]
    procedure PageRowSetToAnotherSize()
    var P: TestPage "PSP Plain Card"; R: Record "PSP Plain"; O: Record "PSP Other"; S: Codeunit "PSP Size";
    begin
        O.Id := 1; O.Insert();
        R.Id := 1; R.Amount := S.Size(); R.Insert();
        P.OpenEdit();
        P.SetSize.Invoke();
        P.Close();
    end;
}

codeunit 50973 "PSP Modify Size Tests"
{
    Subtype = Test;

    [Test]
    procedure ModifyWithAnotherSize()
    var R: Record "PSP Plain"; O: Record "PSP Other"; S: Codeunit "PSP Size";
    begin
        O.Id := 1; O.Insert();
        R.Id := 1; R.Amount := S.Size(); R.Insert();
        R.Get(1);
        R.Amount := S.Size();
        R.Modify();
    end;
}

// What runs (a session of its own): the same steps with an ordinary number, a page that only shows a row holding the size, and
// comparisons of the size with a copy of itself.
codeunit 50969 "PSP Neighbor Tests"
{
    Subtype = Test;

    local procedure Seed(WithSize: Boolean)
    var R: Record "PSP Row"; L: Record "PSP Log"; O: Record "PSP Other"; S: Codeunit "PSP Size";
    begin
        L.DeleteAll(); R.DeleteAll(); O.DeleteAll();
        O.Id := 1; O.Insert();
        R.Id := 1;
        if WithSize then R.Amount := S.Size() else R.Amount := 7;
        R.Insert();
        R.Id := 2; R.Amount := 7; R.Insert();
    end;

    [Test]
    procedure OrdinaryNumberTwice()
    var P: TestPage "PSP Card"; L: Record "PSP Log";
    begin
        Seed(false);
        P.OpenEdit();
        P.SetEight.Invoke();
        P.SetEight.Invoke();
        P.Txt.Value();
        if L.Count() <> 1 then Error('log rows: %1', L.Count());
    end;

    // The page compares its unedited row with its own copy of it, so it saves nothing.
    [Test]
    procedure UpdateOfUneditedRowHoldingTheSize()
    var P: TestPage "PSP Plain Card"; L: Record "PSP Log"; R: Record "PSP Plain"; S: Codeunit "PSP Size";
    begin
        L.DeleteAll();
        R.DeleteAll();
        R.Id := 1; R.Amount := S.Size(); R.Insert();
        P.OpenEdit();
        P.GoToRecord(R);
        P.Refresh.Invoke();
        if P.Id.Value() <> '1' then Error('id: %1', P.Id.Value());
        P.Close();
        if L.Count() <> 0 then Error('log rows: %1', L.Count());
    end;

    local procedure RowsLoggedByUpdate(WithSize: Boolean): Integer
    var P: TestPage "PSP Card"; L: Record "PSP Log"; R: Record "PSP Row";
    begin
        Seed(WithSize);
        R.Get(1);
        P.OpenEdit();
        P.GoToRecord(R);
        P.Refresh.Invoke();
        P.Close();
        exit(L.Count());
    end;

    // A row with a Blob goes through Modify: the size gives what an ordinary number gives.
    [Test]
    procedure UpdateOfUneditedBlobRow()
    var Ordinary: Integer; Held: Integer;
    begin
        Ordinary := RowsLoggedByUpdate(false);
        Held := RowsLoggedByUpdate(true);
        if Held <> Ordinary then Error('log rows: %1 and %2', Held, Ordinary);
    end;

    // BC 28.5, probe cell w3 "PartRowEditedAndLeft": 1 log row, row 1 has the text and its Amount, row 2 is unchanged.
    [Test]
    procedure PartRowEditedAndLeft()
    var H: TestPage "PSP Host"; L: Record "PSP Log"; R: Record "PSP Row"; Before: Integer;
    begin
        Seed(true);
        R.Get(1);
        Before := R.Amount;
        H.OpenEdit();
        H.Lines.First();
        H.Lines.Txt.SetValue('x');
        H.Lines.Next();
        if L.Count() <> 1 then Error('log rows: %1', L.Count());
        R.Get(1);
        if R.Txt <> 'x' then Error('text: %1', R.Txt);
        if R.Amount <> Before then Error('another amount');
        R.Get(2);
        if (R.Txt <> '') or (R.Amount <> 7) then Error('row 2: %1 %2', R.Txt, R.Amount);
    end;

    // Modify compares the record with the stored row, which holds the size it was given.
    [Test]
    procedure ModifyOfRowHoldingTheSize()
    var R: Record "PSP Plain"; Before: Integer; S: Codeunit "PSP Size";
    begin
        R.DeleteAll();
        R.Id := 1; R.Amount := S.Size(); R.Insert();
        Before := R.Amount;
        R.Get(1);
        R.Modify();
        R.Get(1);
        if R.Amount <> Before then Error('another amount');
    end;

    [Test]
    procedure ViewOfRowHoldingTheSize()
    var P: TestPage "PSP Card"; R: Record "PSP Row";
    begin
        Seed(true);
        R.Get(1);
        P.OpenView();
        P.GoToRecord(R);
        if P.Id.Value() <> '1' then Error('id: %1', P.Id.Value());
        P.Close();
    end;
}
"#;

const SIZE: &str = "the byte size of a placeholder";

fn outcomes() -> Vec<(String, Outcome)> {
    al_testkit::outcomes_in(SRC, "PSP Tests")
}

fn outcome_of<'a>(all: &'a [(String, Outcome)], name: &str) -> &'a Outcome {
    &all.iter()
        .find(|(n, _)| n == name)
        .unwrap_or_else(|| panic!("no test {name} in {all:?}"))
        .1
}

#[test]
fn placeholder_size_compared_by_a_page_refuses_the_test() {
    let all = outcomes();
    let wrong: Vec<String> = [
        "ActionTwiceThenFieldRead",
        "ActionThenSetValueAndClose",
        "ActionThenTestEnds",
        "ModalPageUnderHandler",
    ]
    .iter()
    .filter_map(|n| match outcome_of(&all, n) {
        Outcome::NotRun(why) if why.contains(SIZE) => None,
        other => Some(format!("{n}: {other:?}")),
    })
    .collect();
    assert!(wrong.is_empty(), "not refused:\n{}", wrong.join("\n"));
}

#[test]
fn a_page_row_and_modify_refuse_two_sizes() {
    for (codeunit, test) in [
        ("PSP Page Size Tests", "PageRowSetToAnotherSize"),
        ("PSP Modify Size Tests", "ModifyWithAnotherSize"),
    ] {
        let all = al_testkit::outcomes_in(SRC, codeunit);
        assert!(
            matches!(outcome_of(&all, test), Outcome::NotRun(why) if why.contains(SIZE)),
            "{all:?}"
        );
    }
}

#[test]
fn placeholder_size_equals_its_copy_in_a_page_row_and_in_modify() {
    let all = al_testkit::outcomes_in(SRC, "PSP Neighbor Tests");
    assert_eq!(all.len(), 6);
    let wrong: Vec<_> = all.iter().filter(|(_, o)| *o != Outcome::Pass).collect();
    assert!(wrong.is_empty(), "{wrong:#?}");
}
