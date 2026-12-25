//! `ClearAll()` of a test codeunit whose global store holds temporary rows keeps them in the test function and in a handler function
//! (open corpus pull request 2845, ClearAllHandlerTests.al PageUnused :28; assumption clear-all-keeps-temp-rows).

use al_testrun::Outcome;

const SOURCE: &str = "
table 51960 TwRow { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
codeunit 51976 TwStore { var TempRow: Record TwRow temporary;
    procedure Fill() begin TempRow.No := TempRow.Count() + 1; TempRow.Insert(); end;
    procedure Rows(): Integer begin exit(TempRow.Count()); end; }
codeunit 51975 TwHandlerTests { Subtype = Test; var Store: Codeunit TwStore;
    [Test] procedure InTest() begin Store.Fill(); ClearAll(); if Store.Rows() <> 1 then Error('rows=%1', Store.Rows()); end;
    [Test] [HandlerFunctions('Answer')] procedure InHandler() var Before: Integer; begin Store.Fill(); Before := Store.Rows();
        if Confirm('q') then; if (Before = 0) or (Store.Rows() <> Before) then Error('rows=%1 > %2', Before, Store.Rows()); end;
    [ConfirmHandler] procedure Answer(Question: Text[1024]; var Reply: Boolean) begin ClearAll(); Reply := true; end; }
";

#[test]
fn clear_all_of_a_test_codeunit_keeps_the_rows_in_its_handler_function_too() {
    let got = al_testkit::outcomes_in(SOURCE, "TwHandlerTests");
    for name in ["InTest", "InHandler"] {
        let of = got.iter().find(|(n, _)| n == name).map(|(_, o)| o);
        assert!(matches!(of, Some(Outcome::Pass)), "{name}: {got:?}");
    }
}
