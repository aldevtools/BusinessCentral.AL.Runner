//! al-runner issue 12352: a page that `Page.Run(Id, Rec)` showed and `TestPage.Trap()` caught ends the manual bindings its
//! globals hold when the TestPage closes (corpus:"Test Event Manual Binding", Contract 11). The record makes the page
//! instance before the trap takes it, and so does a `Page` variable that bound before its `Run()`.

use al_test_cli::report::Outcome;
use al_testkit::{outcomes_and_marks_in, outcomes_in};

const SRC: &str = r#"
table 99710 "TB Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 99711 "TB Log" { SingleInstance = true; var N: Integer; procedure Reset() begin N := 0; end; procedure Hit() begin N += 1; end; procedure Hits(): Integer begin exit(N); end; }
codeunit 99712 "TB Pub" { procedure Raise() begin OnRaise(); end; [IntegrationEvent(false, false)] local procedure OnRaise() begin end; }
codeunit 99713 "TB Sub"
{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"TB Pub", 'OnRaise', '', false, false)]
    local procedure OnRaise() var Log: Codeunit "TB Log"; begin Log.Hit(); end;
}
codeunit 99714 "TB Holder" { var Sub: Codeunit "TB Sub"; procedure Hold() begin BindSubscription(Sub); end; }
page 99715 "TB Card"
{
    PageType = Card; SourceTable = "TB Row";
    layout { area(Content) { field(IdF; Rec.Id) { } } }
    var Holder: Codeunit "TB Holder";
    trigger OnOpenPage() begin Holder.Hold(); end;
}
page 99716 "TB Plain"
{
    PageType = Card; SourceTable = "TB Row";
    layout { area(Content) { field(IdF; Rec.Id) { } } }
    var Holder: Codeunit "TB Holder";
    procedure Hold() begin Holder.Hold(); end;
}
codeunit 99717 T
{
    Subtype = Test;
    var Pub: Codeunit "TB Pub"; Log: Codeunit "TB Log";

    [Test]
    procedure RunWithRecord()
    var Row: Record "TB Row"; P: TestPage "TB Card";
    begin
        Log.Reset();
        P.Trap();
        Page.Run(Page::"TB Card", Row);
        Pub.Raise();
        P.Close();
        Pub.Raise();
        if Log.Hits() <> 1 then Error('hits %1', Log.Hits());
    end;

    [Test]
    procedure VariableBoundBeforeTrappedRun()
    var P: TestPage "TB Plain"; V: Page "TB Plain";
    begin
        Log.Reset();
        V.Hold();
        P.Trap();
        V.Run();
        Pub.Raise();
        P.Close();
        Pub.Raise();
        if Log.Hits() <> 1 then Error('hits %1', Log.Hits());
    end;
}
page 99718 "TB Stays"
{
    PageType = Card; SourceTable = "TB Row";
    layout { area(Content) { field(IdF; Rec.Id) { } } }
    var Holder: Codeunit "TB Holder";
    trigger OnOpenPage() begin Holder.Hold(); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(false); end;
}
codeunit 99719 R
{
    Subtype = Test;
    var Pub: Codeunit "TB Pub"; Log: Codeunit "TB Log";

    [Test]
    procedure CloseRefused()
    var Row: Record "TB Row"; P: TestPage "TB Stays";
    begin
        Log.Reset();
        P.Trap();
        Page.Run(Page::"TB Stays", Row);
        if TryClose(P) then;
        Pub.Raise();
        Clear(P);
        Pub.Raise();
        if Log.Hits() <> 2 then Error('hits %1', Log.Hits());
    end;

    [TryFunction]
    local procedure TryClose(var P: TestPage "TB Stays") begin P.Close(); end;
}
codeunit 99720 Q
{
    Subtype = Test;

    [Test]
    procedure NoEventAfterClose()
    var Row: Record "TB Row"; P: TestPage "TB Card"; Pub: Codeunit "TB Pub";
    begin
        P.Trap();
        Page.Run(Page::"TB Card", Row);
        Pub.Raise();
        P.Close();
    end;
}
codeunit 99721 U
{
    Subtype = Test;
    var Fail: Boolean;

    [Test]
    [HandlerFunctions('PlainHandler')]
    procedure HandlerErrorThenTrappedRun()
    var P: TestPage "TB Plain"; V: Page "TB Plain"; Pub: Codeunit "TB Pub";
    begin
        V.Hold();
        Commit();
        Fail := true;
        asserterror V.Run();
        P.Trap();
        V.Run();
        Pub.Raise();
    end;

    [PageHandler]
    procedure PlainHandler(var TP: TestPage "TB Plain")
    begin
        if Fail then begin
            Fail := false;
            Error('handler failed');
        end;
    end;
}
codeunit 99722 H
{
    Subtype = Test;
    var Pub: Codeunit "TB Pub"; Log: Codeunit "TB Log";

    [Test]
    procedure EventAfterTheHelperReturned()
    begin
        Log.Reset();
        OpenAndClose();
        Pub.Raise();
        if Log.Hits() <> 0 then Error('hits %1', Log.Hits());
    end;

    [Test]
    procedure EventInALaterTest()
    begin
        Log.Reset();
        Pub.Raise();
        if Log.Hits() <> 0 then Error('hits %1', Log.Hits());
    end;

    local procedure OpenAndClose()
    var Row: Record "TB Row"; P: TestPage "TB Card";
    begin
        P.Trap();
        Page.Run(Page::"TB Card", Row);
        P.Close();
    end;
}
page 99723 "TB Part"
{
    PageType = CardPart; SourceTable = "TB Row";
    layout { area(Content) { field(IdF; Rec.Id) { } } }
    var Holder: Codeunit "TB Holder";
    trigger OnOpenPage() begin Holder.Hold(); end;
}
codeunit 99724 K
{
    Subtype = Test;
    var Pub: Codeunit "TB Pub"; Log: Codeunit "TB Log";

    [Test]
    procedure PageTypeNoCellMeasured()
    var Row: Record "TB Row"; P: TestPage "TB Part";
    begin
        Log.Reset();
        P.Trap();
        Page.Run(Page::"TB Part", Row);
        Pub.Raise();
        P.Close();
        Pub.Raise();
        if Log.Hits() <> 2 then Error('hits %1', Log.Hits());
    end;
}
"#;

fn ids(marks: &[al_builtins::assumptions::Assumption]) -> Vec<&'static str> {
    marks.iter().map(|a| a.info().id).collect()
}

/// The event after the close reaches no subscriber, and the pass is flagged: it is the event the ended binding changes.
#[test]
fn a_trapped_page_ends_what_it_holds_at_the_testpage_close() {
    let outcomes = outcomes_and_marks_in(SRC, "T");
    assert_eq!(outcomes.len(), 2);
    for (name, outcome, marks) in outcomes {
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert_eq!(ids(&marks), ["page-binding-trap-close"], "{name}");
    }
}

/// The mark outlives the page: an event after the TestPage variable is gone, also in a later test of the codeunit.
#[test]
fn an_event_after_the_page_is_gone_is_still_flagged() {
    let outcomes = outcomes_and_marks_in(SRC, "H");
    assert_eq!(outcomes.len(), 2);
    for (name, outcome, marks) in outcomes {
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert_eq!(ids(&marks), ["page-binding-trap-close"], "{name}");
    }
}

/// A page type no cell measured keeps the binding after the close, with no mark.
#[test]
fn a_trapped_page_of_an_unmeasured_type_keeps_the_binding() {
    for (name, outcome, marks) in outcomes_and_marks_in(SRC, "K") {
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert!(marks.is_empty(), "{name}: {marks:?}");
    }
}

#[test]
fn a_close_no_event_follows_is_not_flagged() {
    for (name, outcome, marks) in outcomes_and_marks_in(SRC, "Q") {
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert!(marks.is_empty(), "{name}: {marks:?}");
    }
}

/// A binding whose holder is unknown stays refused: the trap does not give it an answer.
#[test]
fn a_trapped_run_keeps_the_refusal_of_an_unknown_holder() {
    for (name, outcome) in outcomes_in(SRC, "U") {
        assert!(matches!(outcome, Outcome::NotRun(_)), "{name}: {outcome:?}");
    }
}

/// A refused close leaves the binding of such a page as any unheld binding: a clean pass.
#[test]
fn a_refused_close_of_a_trapped_page_keeps_the_binding_without_a_mark() {
    for (name, outcome, marks) in outcomes_and_marks_in(SRC, "R") {
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert!(marks.is_empty(), "{name}: {marks:?}");
    }
}
