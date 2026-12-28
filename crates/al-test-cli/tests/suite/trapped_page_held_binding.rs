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
"#;

#[test]
fn a_trapped_page_ends_what_it_holds_at_the_testpage_close() {
    let outcomes = outcomes_in(SRC, "T");
    assert_eq!(outcomes.len(), 2);
    for (name, outcome) in outcomes {
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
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
