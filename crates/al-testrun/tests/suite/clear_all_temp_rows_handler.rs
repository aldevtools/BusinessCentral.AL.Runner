//! `ClearAll()` of a test codeunit whose global store holds temporary rows: it runs in the test function and is refused in a handler
//! function, which no cell of corpus pull request 2845 measures (assumption clear-all-keeps-temp-rows).

use al_testrun::Outcome;

const SOURCE: &str = "
table 51960 TwRow { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
codeunit 51976 TwStore { var TempRow: Record TwRow temporary;
    procedure Fill() begin TempRow.No := TempRow.Count() + 1; TempRow.Insert(); end;
    procedure Rows(): Integer begin exit(TempRow.Count()); end; }
codeunit 51975 TwHandlerTests { Subtype = Test; var Store: Codeunit TwStore;
    [Test] procedure InTest() begin Store.Fill(); ClearAll(); if Store.Rows() <> 1 then Error('rows=%1', Store.Rows()); end;
    [Test] [HandlerFunctions('Answer')] procedure InHandler() begin Store.Fill(); if Confirm('q') then; end;
    [ConfirmHandler] procedure Answer(Question: Text[1024]; var Reply: Boolean) begin ClearAll(); Reply := true; end; }
";

#[test]
fn clear_all_of_a_test_codeunit_refuses_in_its_handler_function_only() {
    let got = al_testkit::outcomes_in(SOURCE, "TwHandlerTests");
    let of = |name: &str| got.iter().find(|(n, _)| n == name).map(|(_, o)| o);
    assert!(matches!(of("InTest"), Some(Outcome::Pass)), "{got:?}");
    let why = "ClearAll of a test codeunit in a handler function is not measured";
    assert!(
        matches!(of("InHandler"), Some(Outcome::NotRun(w)) if w.contains(why)),
        "{got:?}"
    );
}
