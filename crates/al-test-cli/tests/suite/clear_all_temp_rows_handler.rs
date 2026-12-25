//! `ClearAll()` of a test codeunit whose global store holds temporary rows keeps them in the test function and in a handler function.
//! The test function is pinned (ClearAllTempStoreInTest.al, codeunit 88038), so it passes clean; a handler function is not (open corpus
//! pull request 2845, ClearAllVariableKindHandlerTests.al), so it carries assumption clear-all-keeps-temp-rows.

use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;

const SOURCE: &str = "
table 51960 TwRow { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
codeunit 51976 TwStore { var TempRow: Record TwRow temporary;
    procedure Fill() begin TempRow.No := TempRow.Count() + 1; TempRow.Insert(); end;
    procedure Rows(): Integer begin exit(TempRow.Count()); end; }
codeunit 51975 TwHandlerTests { Subtype = Test; var Store: Codeunit TwStore;
    [Test] procedure InTest() begin Store.Fill(); ClearAll(); if Store.Rows() <> 1 then Error('rows=%1', Store.Rows()); end;
    [Test] [HandlerFunctions('Answer')] procedure InConfirm() var Before: Integer; begin Store.Fill(); Before := Store.Rows();
        if Confirm('q') then; Check(Before); end;
    [Test] [HandlerFunctions('Read')] procedure InMessage() var Before: Integer; begin Store.Fill(); Before := Store.Rows();
        Message('m'); Check(Before); end;
    local procedure Check(Before: Integer) begin if (Before = 0) or (Store.Rows() <> Before) then Error('rows=%1 > %2', Before, Store.Rows()); end;
    [ConfirmHandler] procedure Answer(Question: Text[1024]; var Reply: Boolean) begin ClearAll(); Reply := true; end;
    [MessageHandler] procedure Read(Message: Text[1024]) begin ClearAll(); end; }
";

#[test]
fn clear_all_of_a_test_codeunit_keeps_the_rows_and_is_an_assumption_in_a_handler_function() {
    let got = al_testkit::outcomes_and_marks_in(SOURCE, "TwHandlerTests");
    let handler = vec![Assumption::ClearAllKeepsTempRows];
    for (name, marks) in [
        ("InTest", vec![]),
        ("InConfirm", handler.clone()),
        ("InMessage", handler),
    ] {
        let of = got.iter().find(|(n, ..)| n == name).map(|(_, o, m)| (o, m));
        assert!(matches!(of, Some((Outcome::Pass, m)) if *m == marks), "{name}: {got:?}");
    }
}
