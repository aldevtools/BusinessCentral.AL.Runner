//! Page.GetRecord after a part ended a ModalPageHandler's OK (al-vm `pages/page_get_record.rs`): the row the page is on,
//! and after a part's error, a subscriber's error or a subscriber's veto a refusal on every page other than a Card
//! without a repeater (runner issue 12511).

use al_test_cli::report::Outcome;
use al_testkit::outcomes_in;

const SRC: &str = r#"
table 50100 "GR Row" { fields { field(1; Id; Integer) { } field(2; Name; Text[10]) { } } keys { key(PK; Id) { } } }
codeunit 50101 "GR Ctl"
{
    SingleInstance = true;
    var Ending: Text;
    procedure Arm(NewEnding: Text) begin Ending := NewEnding; end;
    procedure PartQuery(): Boolean
    begin
        if Ending = 'raise' then Error('PARTERR');
        if Ending = 'confirm' then if Confirm('PARTQ') then;
        exit(not (Ending in ['refuse', 'refuseraise', 'refuseempty', 'refuseveto']));
    end;
    procedure Subscriber(var AllowClose: Boolean)
    begin
        if Ending = 'refuseraise' then Error('SUBERR');
        if Ending = 'refuseempty' then Error('');
        if Ending in ['veto', 'refuseveto'] then AllowClose := false;
    end;
}
page 50100 "GR Part"
{
    PageType = ListPart; SourceTable = "GR Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } } }
    trigger OnQueryClosePage(A: Action): Boolean var C: Codeunit "GR Ctl"; begin exit(C.PartQuery()); end;
}
codeunit 50103 "GR Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"GR Part", 'OnQueryClosePageEvent', '', false, false)]
    local procedure OnQuery(var AllowClose: Boolean) var C: Codeunit "GR Ctl"; begin C.Subscriber(AllowClose); end;
}
page 50101 "GR List"
{
    PageType = List; SourceTable = "GR Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } part(P; "GR Part") { } } }
}
page 50102 "GR Card"
{
    PageType = Card; SourceTable = "GR Row";
    layout { area(Content) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } part(P; "GR Part") { } } }
}
page 50103 "GR Document"
{
    PageType = Document; SourceTable = "GR Row";
    layout { area(Content) { field(Id; Rec.Id) { } part(P; "GR Part") { } } }
}
codeunit 50102 "GR Tests"
{
    Subtype = Test;
    local procedure Fill(NewEnding: Text)
    var R: Record "GR Row"; C: Codeunit "GR Ctl"; I: Integer;
    begin
        R.DeleteAll();
        for I := 1 to 5 do begin R.Id := I; R.Insert(); end;
        // The handler's asserterror rolls back what is not committed.
        Commit();
        C.Arm(NewEnding);
    end;
    local procedure List(NewEnding: Text)
    var P: Page "GR List"; R: Record "GR Row";
    begin
        Fill(NewEnding); P.LookupMode(true); P.RunModal(); P.GetRecord(R);
        if R.Id <> 4 then Error('%1, expected 4', R.Id);
    end;
    local procedure Card(NewEnding: Text)
    var P: Page "GR Card"; R: Record "GR Row";
    begin
        Fill(NewEnding); P.LookupMode(true); P.RunModal(); P.GetRecord(R);
        if R.Id <> 4 then Error('%1, expected 4', R.Id);
    end;
    [Test] [HandlerFunctions('HList')] procedure List_Refuse() begin List('refuse'); end;
    [Test] [HandlerFunctions('HList')] procedure List_RefuseThenSubscriberRaises() begin List('refuseraise'); end;
    [Test] [HandlerFunctions('HList')] procedure List_Raise() begin List('raise'); end;
    [Test] [HandlerFunctions('HList,Msg')] procedure List_RaiseShown() begin List('raise'); end;
    [Test] [HandlerFunctions('HList')] procedure List_Confirm() begin List('confirm'); end;
    [Test] [HandlerFunctions('HList')] procedure List_Veto() begin List('veto'); end;
    [Test] [HandlerFunctions('HCard')] procedure Card_Raise() begin Card('raise'); end;
    [Test] [HandlerFunctions('HCard')] procedure Card_Veto() begin Card('veto'); end;
    [Test] [HandlerFunctions('HList')] procedure List_RefuseThenSubscriberRaisesEmpty() begin List('refuseempty'); end;
    [Test] [HandlerFunctions('HList')] procedure List_RefuseThenSubscriberVetoes() begin List('refuseveto'); end;
    [Test] [HandlerFunctions('HCard')] procedure Card_Refuse() begin Card('refuse'); end;
    [Test] [HandlerFunctions('HCard')] procedure Card_RefuseThenSubscriberRaises() begin Card('refuseraise'); end;
    [Test] [HandlerFunctions('HDocument')] procedure Document_Raise()
    var P: Page "GR Document"; R: Record "GR Row";
    begin Fill('raise'); P.LookupMode(true); P.RunModal(); P.GetRecord(R); end;
    [Test] [HandlerFunctions('HDocument')] procedure Document_RefuseThenSubscriberRaises()
    var P: Page "GR Document"; R: Record "GR Row";
    begin
        Fill('refuseraise'); P.LookupMode(true); P.RunModal(); P.GetRecord(R);
        if R.Id <> 4 then Error('%1, expected 4', R.Id);
    end;
    [ModalPageHandler] procedure HDocument(var P: TestPage "GR Document")
    begin P.GoToKey(4); asserterror begin P.OK().Invoke(); Error('returned'); end; end;
    [ModalPageHandler] procedure HList(var P: TestPage "GR List")
    begin P.GoToKey(4); asserterror begin P.OK().Invoke(); Error('returned'); end; end;
    [ModalPageHandler] procedure HCard(var P: TestPage "GR Card")
    begin P.GoToKey(4); asserterror begin P.OK().Invoke(); Error('returned'); end; end;
    [MessageHandler] procedure Msg(M: Text) begin end;
}
"#;

#[test]
fn get_record_after_a_part_error_or_veto_is_served_on_a_card_without_a_repeater_only() {
    let outcomes = outcomes_in(SRC, "GR Tests");
    assert_eq!(outcomes.len(), 14);
    let mut wrong = Vec::new();
    for (name, outcome) in outcomes {
        // A Card keeps the current row. On a List a trigger's false answer, alone or followed by what the handler never
        // sees, keeps main's answer too.
        let refused = !name.starts_with("Card_")
            && !matches!(
                name.as_str(),
                "List_Refuse"
                    | "List_RefuseThenSubscriberRaisesEmpty"
                    | "List_RefuseThenSubscriberVetoes"
                    | "Document_RefuseThenSubscriberRaises"
            );
        let ok = if refused {
            matches!(&outcome, Outcome::NotRun(why) if format!("{why:?}").contains("GetRecord"))
        } else {
            matches!(outcome, Outcome::Pass)
        };
        if !ok {
            wrong.push(format!("{name}: {outcome:?}"));
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}
