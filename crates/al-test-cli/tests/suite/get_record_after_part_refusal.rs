//! Page.GetRecord after a part's OnQueryClosePage refused or raised at the handler's OK (al-vm `pages/page_get_record.rs`,
//! `hand_back_after_part_ended_ok`): a List or Worksheet with a repeater hands back the first row of its filtered view, a
//! page without one the row it is on. Every shape no cell measured keeps the answer from before: the row the page is on
//! after a false answer, a refusal after a part's error.

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;
use al_testkit::outcomes_and_marks_in;

const SRC: &str = r#"
table 50100 "GR Row" { fields { field(1; Id; Integer) { } field(2; Name; Text[20]) { } } keys { key(PK; Id) { } } }
codeunit 50101 "GR Ctl"
{
    SingleInstance = true;
    var Move: Text; Ending: Text;
    procedure Arm(NewMove: Text; NewEnding: Text) begin Move := NewMove; Ending := NewEnding; end;
    procedure GetMove(): Text begin exit(Move); end;
    procedure PartQuery(): Boolean begin if Ending = 'raise' then Error('PARTERR'); exit(Ending <> 'refuse'); end;
    procedure HostQuery(): Boolean begin exit(Ending <> 'host'); end;
}
page 50100 "GR Part"
{
    PageType = ListPart; SourceTable = "GR Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } } }
    trigger OnQueryClosePage(A: Action): Boolean var C: Codeunit "GR Ctl"; begin exit(C.PartQuery()); end;
}
page 50101 "GR List"
{
    PageType = List; SourceTable = "GR Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Nm; Rec.Name) { } } part(P; "GR Part") { } } }
    trigger OnQueryClosePage(A: Action): Boolean var C: Codeunit "GR Ctl"; begin exit(C.HostQuery()); end;
}
page 50102 "GR Card Rep"
{
    PageType = Card; SourceTable = "GR Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } field(Nm; Rec.Name) { } } part(P; "GR Part") { } } }
}
page 50103 "GR Card"
{
    PageType = Card; SourceTable = "GR Row";
    layout { area(Content) { field(Id; Rec.Id) { } field(Nm; Rec.Name) { } part(P; "GR Part") { } } }
}
page 50104 "GR Wks"
{
    PageType = Worksheet; SourceTable = "GR Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } part(P; "GR Part") { } } }
}
page 50105 "GR Doc"
{
    PageType = Document; SourceTable = "GR Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } part(P; "GR Part") { } } }
}
page 50106 "GR Open"
{
    PageType = List; SourceTable = "GR Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } part(P; "GR Part") { } } }
    trigger OnOpenPage() begin Rec.FindLast(); end;
}
page 50107 "GR Sub"
{
    PageType = List; SourceTable = "GR Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } part(P; "GR Part") { } } }
}
codeunit 50103 "GR Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"GR Sub", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpen(var Rec: Record "GR Row") begin Rec.FindLast(); end;
}
page 50108 "GR Temp"
{
    PageType = List; SourceTable = "GR Row"; SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } part(P; "GR Part") { } } }
    procedure Put() var I: Integer; begin for I := 1 to 5 do begin Rec.Id := I; Rec.Insert(); end; end;
}
table 50101 "GR Pick" { LookupPageId = "GR Pick List"; fields { field(1; Id; Code[10]) { } } keys { key(PK; Id) { } } }
page 50109 "GR Pick List"
{
    PageType = List; SourceTable = "GR Pick";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } part(P; "GR Part") { } } }
}
page 50110 "GR Pick Host"
{
    PageType = Card;
    layout { area(Content) { field(V; Picked) { TableRelation = "GR Pick"; } } }
    var Picked: Code[10];
}
codeunit 50102 "GR Tests"
{
    Subtype = Test;
    local procedure Fill(NewMove: Text; NewEnding: Text)
    var R: Record "GR Row"; C: Codeunit "GR Ctl"; I: Integer;
    begin
        R.DeleteAll();
        for I := 1 to 5 do begin R.Id := I; R.Name := 'N' + Format(I); R.Insert(); end;
        // The handler's asserterror rolls back what is not committed.
        Commit();
        C.Arm(NewMove, NewEnding);
    end;
    local procedure List(NewMove: Text; NewEnding: Text; View: Text; SetRow: Integer; Expected: Text)
    var P: Page "GR List"; R: Record "GR Row"; V: Record "GR Row";
    begin
        Fill(NewMove, NewEnding);
        V.SetFilter(Id, View);
        P.SetTableView(V);
        if SetRow <> 0 then begin R.Get(SetRow); P.SetRecord(R); end;
        P.LookupMode(true);
        P.RunModal();
        Clear(R);
        P.GetRecord(R);
        if Format(R.Id) + R.Name <> Expected then Error('%1%2, expected %3', R.Id, R.Name, Expected);
    end;
    [Test] [HandlerFunctions('HList')] procedure List_Move_Refuse() begin List('4', 'refuse', '', 0, '1N1'); end;
    [Test] [HandlerFunctions('HList')] procedure List_Last_Refuse() begin List('last', 'refuse', '', 0, '1N1'); end;
    [Test] [HandlerFunctions('HList')] procedure List_Set_Refuse() begin List('', 'refuse', '', 3, '1N1'); end;
    [Test] [HandlerFunctions('HList')] procedure List_View_Refuse() begin List('4', 'refuse', '2..', 0, '2N2'); end;
    [Test] [HandlerFunctions('HList')] procedure List_ViewSet_Refuse() begin List('4', 'refuse', '2..', 3, '2N2'); end;
    [Test] [HandlerFunctions('HList')] procedure List_Move_Raise() begin List('4', 'raise', '', 0, '1N1'); end;
    [Test] [HandlerFunctions('HList,Msg')] procedure List_Move_RaiseShown() begin List('4', 'raise', '', 0, '1N1'); end;
    [Test] [HandlerFunctions('HList')] procedure List_Edit_Refuse() begin List('edit', 'refuse', '', 3, '3EDIT'); end;
    [Test] [HandlerFunctions('HList')] procedure List_Move_Host() begin List('4', 'host', '', 0, '4N4'); end;
    [Test] [HandlerFunctions('HList')] procedure List_Move_Close() begin List('4', '', '', 0, '4N4'); end;
    [Test] [HandlerFunctions('HList')] procedure Same_Row_Refuse() begin List('', 'refuse', '', 0, '1N1'); end;
    [Test] [HandlerFunctions('HCardRep')] procedure CardRepeater_Move_Refuse()
    var P: Page "GR Card Rep"; R: Record "GR Row";
    begin
        Fill('4', 'refuse'); P.LookupMode(true); P.RunModal(); P.GetRecord(R);
        if R.Id <> 4 then Error('%1, expected 4', R.Id);
    end;
    [Test] [HandlerFunctions('HList')] procedure List_Edit_Raise() begin List('edit', 'raise', '', 3, '3EDIT'); end;
    [Test] [HandlerFunctions('HList')] procedure List_GoToRec_Refuse() begin List('gorec', 'refuse', '', 0, '4N4'); end;
    [Test] [HandlerFunctions('HList')] procedure List_Filter_Refuse() begin List('filter', 'refuse', '', 0, '4N4'); end;
    [Test] [HandlerFunctions('HOpen')] procedure Open_Move_Refuse()
    var P: Page "GR Open"; R: Record "GR Row";
    begin
        Fill('', 'refuse'); P.LookupMode(true); P.RunModal(); P.GetRecord(R);
        if R.Id <> 4 then Error('%1, expected 4', R.Id);
    end;
    [Test] [HandlerFunctions('HSub')] procedure Sub_Move_Refuse()
    var P: Page "GR Sub"; R: Record "GR Row";
    begin
        Fill('', 'refuse'); P.LookupMode(true); P.RunModal(); P.GetRecord(R);
        if R.Id <> 4 then Error('%1, expected 4', R.Id);
    end;
    [Test] [HandlerFunctions('HTemp')] procedure Temp_Move_Refuse()
    var P: Page "GR Temp"; R: Record "GR Row" temporary;
    begin
        Fill('', 'refuse'); P.Put(); P.LookupMode(true); P.RunModal(); P.GetRecord(R);
        if R.Id <> 4 then Error('%1, expected 4', R.Id);
    end;
    [Test] [HandlerFunctions('HPick')] procedure Variable_Lookup_Raise()
    var H: TestPage "GR Pick Host"; K: Record "GR Pick";
    begin
        Fill('', 'raise'); K.Id := 'A'; K.Insert(); Commit();
        H.OpenEdit(); H.V.Lookup();
        if H.V.Value() <> '' then Error('written %1', H.V.Value());
    end;
    [ModalPageHandler] procedure HOpen(var P: TestPage "GR Open")
    begin P.GoToKey(4); asserterror begin P.OK().Invoke(); Error('returned'); end; end;
    [ModalPageHandler] procedure HSub(var P: TestPage "GR Sub")
    begin P.GoToKey(4); asserterror begin P.OK().Invoke(); Error('returned'); end; end;
    [ModalPageHandler] procedure HTemp(var P: TestPage "GR Temp")
    begin P.GoToKey(4); asserterror begin P.OK().Invoke(); Error('returned'); end; end;
    [ModalPageHandler] procedure HPick(var P: TestPage "GR Pick List")
    begin asserterror begin P.OK().Invoke(); Error('returned'); end; end;
    [Test] [HandlerFunctions('HCard')] procedure Card_Move_Refuse()
    var P: Page "GR Card"; R: Record "GR Row";
    begin
        Fill('4', 'refuse'); P.LookupMode(true); P.RunModal(); P.GetRecord(R);
        if R.Id <> 4 then Error('%1, expected 4', R.Id);
    end;
    local procedure Wks(NewMove: Text; NewEnding: Text; Expected: Integer)
    var P: Page "GR Wks"; R: Record "GR Row";
    begin
        Fill(NewMove, NewEnding); P.LookupMode(true); P.RunModal(); P.GetRecord(R);
        if R.Id <> Expected then Error('%1, expected %2', R.Id, Expected);
    end;
    local procedure Doc(NewMove: Text; NewEnding: Text; Expected: Integer)
    var P: Page "GR Doc"; R: Record "GR Row";
    begin
        Fill(NewMove, NewEnding); P.LookupMode(true); P.RunModal(); P.GetRecord(R);
        if R.Id <> Expected then Error('%1, expected %2', R.Id, Expected);
    end;
    [Test] [HandlerFunctions('HWks')] procedure Wks_Last_Refuse() begin Wks('last', 'refuse', 0); end;
    [Test] [HandlerFunctions('HWks')] procedure Wks_Last_Raise() begin Wks('last', 'raise', 0); end;
    [Test] [HandlerFunctions('HWks')] procedure Wks_Move_Refuse() begin Wks('4', 'refuse', 1); end;
    [Test] [HandlerFunctions('HWks')] procedure Wks_Key5_Refuse() begin Wks('5', 'refuse', 5); end;
    [Test] [HandlerFunctions('HWks')] procedure Wks_Key5_Raise() begin Wks('5', 'raise', 5); end;
    [Test] [HandlerFunctions('HDoc')] procedure Doc_Last_Refuse() begin Doc('last', 'refuse', 5); end;
    [Test] [HandlerFunctions('HDoc')] procedure Doc_Last_Raise() begin Doc('last', 'raise', 5); end;
    [Test] [HandlerFunctions('HDoc')] procedure Doc_Move_Refuse() begin Doc('4', 'refuse', 4); end;
    [Test] [HandlerFunctions('HDoc')] procedure Doc_Move_Raise() begin Doc('4', 'raise', 4); end;
    [Test] [HandlerFunctions('HCardRep')] procedure CardRepeater_Last_Refuse()
    var P: Page "GR Card Rep"; R: Record "GR Row";
    begin
        Fill('last', 'refuse'); P.LookupMode(true); P.RunModal(); P.GetRecord(R);
        if R.Id <> 5 then Error('%1, expected 5', R.Id);
    end;
    [Test] [HandlerFunctions('HWks')] procedure Wks_ReKey_Refuse() begin Wks('rekey', 'refuse', 5); end;
    [ModalPageHandler] procedure HWks(var P: TestPage "GR Wks")
    var C: Codeunit "GR Ctl";
    begin
        case C.GetMove() of
            '4': P.GoToKey(4);
            '5': P.GoToKey(5);
            'last': P.Last();
            'rekey':
                begin
                    P.Last();
                    P.GoToKey(1);
                    P.GoToKey(5);
                end;
        end;
        asserterror begin P.OK().Invoke(); Error('returned'); end;
    end;
    [ModalPageHandler] procedure HDoc(var P: TestPage "GR Doc")
    var C: Codeunit "GR Ctl";
    begin
        case C.GetMove() of
            '4': P.GoToKey(4);
            'last': P.Last();
        end;
        asserterror begin P.OK().Invoke(); Error('returned'); end;
    end;
    [ModalPageHandler] procedure HList(var P: TestPage "GR List")
    var C: Codeunit "GR Ctl"; R: Record "GR Row";
    begin
        case C.GetMove() of
            '4': P.GoToKey(4);
            'last': P.Last();
            'edit': P.Nm.SetValue('EDIT');
            'gorec':
                begin
                    R.Get(4);
                    P.GoToRecord(R);
                end;
            'filter':
                begin
                    P.Filter.SetFilter(Id, '2..');
                    P.GoToKey(4);
                end;
        end;
        asserterror begin P.OK().Invoke(); Error('returned'); end;
    end;
    [ModalPageHandler] procedure HCardRep(var P: TestPage "GR Card Rep")
    var C: Codeunit "GR Ctl";
    begin
        if C.GetMove() = 'last' then P.Last() else P.GoToKey(4);
        asserterror begin P.OK().Invoke(); Error('returned'); end;
    end;
    [ModalPageHandler] procedure HCard(var P: TestPage "GR Card")
    begin P.GoToKey(4); asserterror begin P.OK().Invoke(); Error('returned'); end; end;
    [MessageHandler] procedure Msg(M: Text) begin end;
}
"#;

#[test]
fn a_page_with_a_repeater_hands_back_the_first_row_of_its_view() {
    let outcomes = outcomes_and_marks_in(SRC, "GR Tests");
    assert_eq!(outcomes.len(), 31);
    let mut wrong = Vec::new();
    for (name, outcome, marks) in outcomes {
        // A raise on a row, page or step BC was not asked, and on a variable control's lookup: main refused it.
        if matches!(
            name.as_str(),
            "Wks_Key5_Raise" | "Doc_Last_Raise" | "Doc_Move_Raise" | "List_Edit_Raise" | "Variable_Lookup_Raise"
        ) {
            if !matches!(outcome, Outcome::NotRun(_)) {
                wrong.push(format!("{name}: {outcome:?}, expected a refusal"));
            }
            continue;
        }
        if !matches!(outcome, Outcome::Pass) {
            wrong.push(format!("{name}: {outcome:?}"));
            continue;
        }
        // Raises and the first row are under the assumption; a refusal that answers as before is not.
        let served = name.contains("Raise") || name.contains("Refuse") && !name.contains("Edit");
        let unchanged = [
            "Same_Row_Refuse",
            "Card_Move_Refuse",
            "Wks_Key5_Refuse",
            "Doc_Last_Refuse",
            "Doc_Move_Refuse",
            "CardRepeater_Move_Refuse",
            "CardRepeater_Last_Refuse",
            "Wks_ReKey_Refuse",
            "List_GoToRec_Refuse",
            "List_Filter_Refuse",
            "Open_Move_Refuse",
            "Sub_Move_Refuse",
            "Temp_Move_Refuse",
        ];
        let served = served && !unchanged.contains(&name.as_str());
        if marks.contains(&Assumption::PartCloseOrderLastFirst) != served {
            wrong.push(format!("{name}: marks {marks:?}"));
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}
