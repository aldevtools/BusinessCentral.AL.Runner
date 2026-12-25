//! A page action that saves on a list that never had MarkedOnly on, and the calls after it (issue 10550). The list keeps no
//! marked view, and what code changes in the stored row after the save is what the list shows.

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
            action(Again) { trigger OnAction() begin end; }
        }
    }
    trigger OnAfterGetRecord() begin end;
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

    procedure Save(): Text
    var P: TestPage "MS List";
    begin
        Open(P);
        P.SaveThenAssign.Invoke();
        exit(Later(P));
    end;

    procedure Update(): Text
    var P: TestPage "MS List";
    begin
        Open(P);
        P.UpdateThenAssign.Invoke();
        exit(Later(P));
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
    for name in ["Save", "Update"] {
        let got = al_testkit::text(al_testkit::run_in(SRC, "MS Test", name));
        assert_eq!(got, "t1 t2 t3 t1", "{name}");
    }
}

#[test]
fn a_row_changed_through_another_variable_after_a_save_is_shown_as_stored() {
    let got = al_testkit::text(al_testkit::run_in(SRC, "MS Test", "Modified"));
    assert_eq!(got, "done");
}
