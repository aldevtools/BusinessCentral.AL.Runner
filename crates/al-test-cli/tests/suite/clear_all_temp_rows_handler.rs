//! `ClearAll()` of a test codeunit whose global store holds temporary rows keeps them in the test function and in a handler function.
//! The store holds a Locked Label too, which no older `ClearAll()` entry takes, so assumption clear-all-keeps-temp-rows serves it
//! (handler function: open corpus pull request 2845, ClearAllVariableKindHandlerTests.al).

use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;

const SOURCE: &str = "
table 51960 TwRow { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
codeunit 51976 TwStore { var TempRow: Record TwRow temporary; Note: Label 'n', Locked = true;
    procedure Fill() begin TempRow.No := TempRow.Count() + 1; TempRow.Insert(); end;
    procedure Rows(): Integer begin exit(TempRow.Count()); end; }
codeunit 51977 TwLog { EventSubscriberInstance = Manual; var TempRow: Record TwRow temporary; Msg: Text;
    procedure Fill() begin TempRow.No := 1; TempRow.Insert(); Msg := 'm'; end;
    procedure Rows(): Integer begin exit(TempRow.Count()); end; }
codeunit 51978 TwTableNoOwner { TableNo = TwRow; var Log: Codeunit TwLog;
    trigger OnRun() begin Log.Fill(); ClearAll(); if Log.Rows() <> 1 then Error('rows=%1', Log.Rows()); end; }
codeunit 51975 TwHandlerTests { Subtype = Test; var Store: Codeunit TwStore;
    [Test] procedure InTest() begin Store.Fill(); ClearAll(); if Store.Rows() <> 1 then Error('rows=%1', Store.Rows()); end;
    [Test] [HandlerFunctions('Answer')] procedure InConfirm() var Before: Integer; begin Store.Fill(); Before := Store.Rows();
        if Confirm('q') then; Check(Before); end;
    [Test] [HandlerFunctions('Read')] procedure InMessage() var Before: Integer; begin Store.Fill(); Before := Store.Rows();
        Message('m'); Check(Before); end;
    [Test] [HandlerFunctions('Runs')] procedure InConfirmOfAnOwnerWithATableNo() begin if Confirm('q') then; end;
    local procedure Check(Before: Integer) begin if (Before = 0) or (Store.Rows() <> Before) then Error('rows=%1 > %2', Before, Store.Rows()); end;
    [ConfirmHandler] procedure Answer(Question: Text[1024]; var Reply: Boolean) begin ClearAll(); Reply := true; end;
    [MessageHandler] procedure Read(Message: Text[1024]) begin ClearAll(); end;
    [ConfirmHandler] procedure Runs(Question: Text[1024]; var Reply: Boolean) var R: Record TwRow; begin
        Codeunit.Run(Codeunit::TwTableNoOwner, R); Reply := true; end; }
";

#[test]
fn clear_all_of_a_test_codeunit_keeps_the_rows_in_the_test_function_and_in_handler_functions() {
    let got = al_testkit::outcomes_and_marks_in(SOURCE, "TwHandlerTests");
    let handler = vec![Assumption::ClearAllKeepsTempRows];
    for (name, marks) in [
        ("InTest", handler.clone()),
        ("InConfirm", handler.clone()),
        ("InMessage", handler),
        // The store and owner main already ran under its own entry keep that one entry, also inside a handler.
        (
            "InConfirmOfAnOwnerWithATableNo",
            vec![Assumption::ClearAllUnsharedTempStore],
        ),
    ] {
        let of = got.iter().find(|(n, ..)| n == name).map(|(_, o, m)| (o, m));
        assert!(matches!(of, Some((Outcome::Pass, m)) if *m == marks), "{name}: {got:?}");
    }
}
