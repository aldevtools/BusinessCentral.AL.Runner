//! A page action that saves, and the calls after it (issue 10550). A list that never had MarkedOnly on keeps no marked view:
//! it is saved and refreshed as any list. The last test is the delete after SaveRecord on a list whose Rec has MarkedOnly.

use al_builtins::assumptions::{Assumption, take_hits};

const SRC: &str = r#"
table 51520 "MS Row"
{
    fields { field(1; Id; Integer) { } field(2; Txt; Text[30]) { } }
    keys { key(PK; Id) { } }
}
page 51521 "MS List"
{
    PageType = List;
    SourceTable = "MS Row";
    layout { area(Content) { repeater(R) { field(IdF; Rec.Id) { } field(TxtF; Rec.Txt) { } } } }
    actions
    {
        area(Processing)
        {
            action(SaveThenAssign)
            {
                trigger OnAction() begin CurrPage.SaveRecord(); Rec.Txt := 'x'; end;
            }
            action(UpdateThenAssign)
            {
                trigger OnAction() begin CurrPage.Update(true); Rec.Txt := 'x'; end;
            }
            action(SaveThenModify)
            {
                trigger OnAction()
                var Other: Record "MS Row";
                begin CurrPage.SaveRecord(); Other.Get(Rec.Id); Other.Txt := 'done'; Other.Modify(); end;
            }
            action(MarkSaveDelete)
            {
                trigger OnAction()
                var Other: Record "MS Row";
                begin Rec.MarkedOnly(true); CurrPage.SaveRecord(); Other.Get(Rec.Id); Other.Delete(); end;
            }
            action(Again) { trigger OnAction() begin end; }
        }
    }
    trigger OnAfterGetRecord() begin end;
}
page 51523 "MS Open Marked"
{
    PageType = List;
    SourceTable = "MS Row";
    layout { area(Content) { repeater(R) { field(IdF; Rec.Id) { } field(TxtF; Rec.Txt) { } } } }
    actions
    {
        area(Processing)
        {
            action(SaveThenAssign)
            {
                trigger OnAction() begin CurrPage.SaveRecord(); Rec.Txt := 'x'; end;
            }
        }
    }
    trigger OnOpenPage() begin Rec.Get(2); Rec.Mark(true); Rec.Get(3); Rec.Mark(true); Rec.MarkedOnly(true); Rec.FindFirst(); end;
    trigger OnAfterGetRecord() begin end;
}
page 51524 "MS Bare List"
{
    PageType = List;
    SourceTable = "MS Row";
    layout { area(Content) { repeater(R) { field(IdF; Rec.Id) { } field(TxtF; Rec.Txt) { } } } }
    actions
    {
        area(Processing)
        {
            action(MarkSaveDelete)
            {
                trigger OnAction()
                var Other: Record "MS Row";
                begin Rec.MarkedOnly(true); CurrPage.SaveRecord(); Other.Get(Rec.Id); Other.Delete(); end;
            }
        }
    }
    trigger OnOpenPage() begin Rec.Get(2); Rec.Mark(true); Rec.Get(3); Rec.Mark(true); Rec.FindFirst(); end;
}
codeunit 51522 "MS Test"
{
    local procedure Open(var P: TestPage "MS List")
    var R: Record "MS Row"; i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 3 do begin R.Id := i; R.Txt := 't' + Format(i); R.Insert(); end;
        P.OpenEdit();
    end;

    local procedure Later(var P: TestPage "MS List"): Text
    var T: Text; R: Record "MS Row";
    begin
        P.Again.Invoke();
        T := P.TxtF.Value();
        P.Next();
        T += ' ' + P.TxtF.Value();
        R.Get(3);
        P.GoToRecord(R);
        T += ' ' + P.TxtF.Value();
        P.Filter.SetFilter(Id, '1..2');
        P.First();
        exit(T + ' ' + P.TxtF.Value());
    end;

    local procedure Assigned(var P: TestPage "MS List"): Text
    var T: Text;
    begin
        T := P.TxtF.Value();
        P.Next();
        P.First();
        exit(T + ' ' + P.TxtF.Value() + ' ' + Later(P));
    end;

    procedure SaveShows(): Text
    var P: TestPage "MS List";
    begin
        Open(P);
        P.SaveThenAssign.Invoke();
        exit(Assigned(P));
    end;

    procedure UpdateShows(): Text
    var P: TestPage "MS List";
    begin
        Open(P);
        P.UpdateThenAssign.Invoke();
        exit(Assigned(P));
    end;

    procedure Deleted(): Text
    var P: TestPage "MS List";
    begin
        Open(P);
        P.MarkSaveDelete.Invoke();
        P.Close();
        exit('closed');
    end;

    local procedure Fill()
    var R: Record "MS Row"; i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 3 do begin R.Id := i; R.Txt := 't' + Format(i); R.Insert(); end;
    end;

    procedure OpenMarked(): Text
    var P: TestPage "MS Open Marked"; T: Text; R: Record "MS Row";
    begin
        Fill();
        P.OpenEdit();
        P.SaveThenAssign.Invoke();
        T := P.TxtF.Value();
        P.Next();
        T += ' ' + P.TxtF.Value();
        R.Get(3);
        P.GoToRecord(R);
        T += ' ' + P.TxtF.Value();
        P.Filter.SetFilter(Id, '3');
        P.First();
        exit(T + ' ' + P.TxtF.Value());
    end;

    procedure BareDeleted(): Text
    var P: TestPage "MS Bare List";
    begin
        Fill();
        P.OpenEdit();
        P.MarkSaveDelete.Invoke();
        P.First();
        exit(P.TxtF.Value());
    end;

    procedure Modified(): Text
    var P: TestPage "MS List";
    begin
        Open(P);
        P.SaveThenModify.Invoke();
        exit(P.TxtF.Value());
    end;
}
"#;

#[test]
fn a_save_on_a_list_without_marked_only_leaves_every_later_call() {
    // origin/main's answers for the same source (al-runner of e3ec13b2a9).
    for (name, main) in [("SaveShows", "x t1 x t2 t3 x"), ("UpdateShows", "t1 x t1 t2 t3 t1")] {
        take_hits();
        let got = al_testkit::text(al_testkit::run_in(SRC, "MS Test", name));
        assert_eq!(got, main, "{name}");
        assert!(!take_hits().contains(&Assumption::MarkedOnlyActionRows), "{name}");
    }
}

/// MarkedOnly on since OnOpenPage, or a list without row triggers: main's save and refresh, without the id.
#[test]
fn a_save_outside_a_marked_view_of_an_action_keeps_mains_answers() {
    for (name, main) in [("OpenMarked", "x t3 t3 t3"), ("BareDeleted", "t2")] {
        take_hits();
        let got = al_testkit::text(al_testkit::run_in(SRC, "MS Test", name));
        assert_eq!(got, main, "{name}");
        assert!(!take_hits().contains(&Assumption::MarkedOnlyActionRows), "{name}");
    }
}

#[test]
fn a_row_changed_through_another_variable_after_a_save_is_shown_as_stored() {
    let got = al_testkit::text(al_testkit::run_in(SRC, "MS Test", "Modified"));
    assert_eq!(got, "done");
}

/// A list that held every row before the action keeps the refresh of any action after the delete (corpus pull request 2675,
/// `G_1u_NSDn_Close`), so a test that only closes the page is not flagged.
#[test]
fn a_delete_after_save_record_on_a_list_that_held_every_row_takes_mains_refresh() {
    take_hits();
    let got = al_testkit::text(al_testkit::run_in(SRC, "MS Test", "Deleted"));
    assert_eq!(got, "closed");
    assert!(!take_hits().contains(&Assumption::MarkedOnlyActionRows));
}
