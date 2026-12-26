//! `Page.RunModal(Id, Rec)` whose handler answers OK on a lookup page that shows no row (an empty view of a list that has no
//! new-row line, corpus:"Test Modal New Row Line"/NotEditable_RunModalById_HasNoNewRowLine NotEditable_RunModalById_HasNoNewRowLine), and a page variable
//! in lookup mode on such a view. Also the flag of the record a cancelled lookup hands back after its row left the view.

use al_builtins::assumptions::Assumption::ModalBuiltinOkCancelShapes;
use al_test_cli::report::Outcome;

const OBJECTS: &str = r#"
table 62700 "LNR Row"
{
    LookupPageId = "LNR List";
    fields { field(1; "No."; Code[20]) { } field(2; Grp; Code[10]) { } }
    keys { key(PK; "No.") { } }
}
page 62701 "LNR List"
{
    PageType = List; SourceTable = "LNR Row"; Editable = false; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(NoCtl; Rec."No.") { } } } }
}
page 62703 "LNR Plain List"
{
    PageType = List; SourceTable = "LNR Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(NoCtl; Rec."No.") { } field(GrpCtl; Rec.Grp) { } } } }
}
"#;

fn outcomes(tests: &str) -> Vec<(String, Outcome)> {
    let src = format!("{OBJECTS}\ncodeunit 62702 T {{ Subtype = Test; {tests} }}");
    al_testkit::outcomes_in(&src, "T")
}

// OK on that page has no OK action: the call fails with TestActionNotFound and Rec comes back without its filters, its values
// kept (corpus PR 896, corpus:"LT Y9 Lookup No Row" Y9_Lookup_RunModalIdRec_FilteredToNoRow_Ok,
// _EmptyTable_PrefilledRec_Ok, _EmptyTable_ReadOnlyList_Ok: a page id). On a row it is LookupOK with that row. Page.RunModal(0, Rec)
// with a filter in group 0 only is refused (`lookup_page_from_table`, corpus:"LT Y14 LK Tests").
#[test]
fn ok_on_a_static_lookup_page_without_a_row_is_not_found() {
    let o = outcomes(
        "[Test] [HandlerFunctions('OkHandler')] procedure EmptyView() var R: Record \"LNR Row\"; begin
             R.DeleteAll();
             R.\"No.\" := 'A'; R.Grp := 'X'; R.Insert();
             R.SetRange(Grp, 'NONE');
             asserterror if Page.RunModal(Page::\"LNR List\", R) = Action::LookupOK then Error('ok');
             if GetLastErrorText() <> 'The built-in action = OK is not found on the page.' then Error('text %1', GetLastErrorText());
             if GetLastErrorCode() <> 'TestActionNotFound' then Error('code %1', GetLastErrorCode());
             if R.GetFilters() <> '' then Error('filters %1', R.GetFilters());
             if R.\"No.\" <> 'A' then Error('rec');
         end;
         [Test] [HandlerFunctions('OkHandler')] procedure OnARow() var R: Record \"LNR Row\"; begin
             R.DeleteAll();
             R.\"No.\" := 'A'; R.Grp := 'X'; R.Insert();
             R.\"No.\" := 'B'; R.Grp := 'X'; R.Insert();
             R.SetRange(Grp, 'X');
             if Page.RunModal(0, R) <> Action::LookupOK then Error('answer');
             if R.\"No.\" <> 'A' then Error('rec %1', R.\"No.\");
         end;
         [ModalPageHandler] procedure OkHandler(var P: TestPage \"LNR List\") begin P.First(); P.OK().Invoke(); end;",
    );
    assert_eq!(o[0].1, Outcome::Pass, "{:?}", o[0]);
    assert_eq!(o[1].1, Outcome::Pass, "{:?}", o[1]);
}

// corpus:"LT P129 Page Misc"/TV_GetRecord_AfterLookupOk_FilteredToNoRow TV_GetRecord_AfterLookupOk_FilteredToNoRow and corpus:"LT P129 Page Misc"/TV_GetRecord_AfterSetRecordAndLookupOk_FilteredToNoRow
// TV_GetRecord_AfterSetRecordAndLookupOk_FilteredToNoRow: a list page variable with LookupMode(true) whose view shows no row has
// no OK action (TestActionNotFound); Cancel closes it with LookupCancel.
#[test]
fn ok_of_a_lookup_mode_list_variable_that_shows_no_row_is_not_found() {
    let o = outcomes(
        "[Test] [HandlerFunctions('TryOkHandler')] procedure NoRow() var R: Record \"LNR Row\"; Pg: Page \"LNR List\"; begin
             R.DeleteAll();
             R.\"No.\" := 'A'; R.Grp := 'X'; R.Insert();
             R.SetRange(Grp, 'NONE');
             Pg.SetTableView(R);
             Pg.LookupMode(true);
             if Pg.RunModal() <> Action::LookupCancel then Error('answer');
         end;
         [ModalPageHandler] procedure TryOkHandler(var P: TestPage \"LNR List\") begin
             asserterror P.OK().Invoke();
             if GetLastErrorText() <> 'The built-in action = OK is not found on the page.' then Error('text %1', GetLastErrorText());
             if GetLastErrorCode() <> 'TestActionNotFound' then Error('code %1', GetLastErrorCode());
             P.Cancel().Invoke();
         end;",
    );
    assert_eq!(o[0].1, Outcome::Pass, "{:?}", o[0]);
}

// testpage/P129PageMisc.al:675-818 (writer TV, corpus master 44b64f47): a Page variable of a list with no Editable
// property, filtered with SetTableView to no row of a table that has rows. In lookup mode the handler's OK is not found
// (TestActionNotFound) and RunModal answers LookupCancel; GetRecord afterwards hands back the blank record whatever the record held,
// also after SetRecord of a row, after a plain OK and after Cancel.
#[test]
fn get_record_of_a_page_closed_on_no_row_of_a_table_with_rows_is_blank() {
    let o = outcomes(
        "local procedure Seed() var R: Record \"LNR Row\"; begin
             R.DeleteAll(); R.\"No.\" := 'A'; R.Grp := 'X'; R.Insert(); R.\"No.\" := 'B'; R.Grp := 'Y'; R.Insert();
         end;
         local procedure After(var Pg: Page \"LNR Plain List\"): Text var R: Record \"LNR Row\"; begin
             R.\"No.\" := 'Q'; R.Grp := 'Q'; Pg.GetRecord(R); exit('no=' + R.\"No.\" + '|grp=' + R.Grp);
         end;
         local procedure NoRow(var Pg: Page \"LNR Plain List\") var R: Record \"LNR Row\"; begin
             R.SetRange(Grp, 'NONE'); Pg.SetTableView(R);
         end;
         [Test] [HandlerFunctions('PlainOkH')] procedure PlainOk() var Pg: Page \"LNR Plain List\"; begin
             Seed(); NoRow(Pg);
             if Pg.RunModal() <> Action::OK then Error('answer');
             if After(Pg) <> 'no=|grp=' then Error('got %1', After(Pg));
         end;
         [Test] [HandlerFunctions('LookupOkH')] procedure LookupOkAfterSetRecord() var Pg: Page \"LNR Plain List\"; R: Record \"LNR Row\"; begin
             Seed(); R.Get('B'); Pg.SetRecord(R); NoRow(Pg); Pg.LookupMode(true);
             if Pg.RunModal() <> Action::LookupCancel then Error('answer');
             if Seen <> 'TestActionNotFound' then Error('seen %1', Seen);
             if After(Pg) <> 'no=|grp=' then Error('got %1', After(Pg));
         end;
         [ModalPageHandler] procedure PlainOkH(var P: TestPage \"LNR Plain List\") begin P.OK().Invoke(); end;
         [ModalPageHandler] procedure LookupOkH(var P: TestPage \"LNR Plain List\") begin
             if P.First() then Error('row');
             asserterror P.OK().Invoke(); Seen := GetLastErrorCode(); P.Cancel().Invoke();
         end;
         var Seen: Text;",
    );
    for (n, r) in &o {
        assert_eq!(*r, Outcome::Pass, "{n}");
    }
}

// corpus:"LT THR Tests"/PageVariable_LookupMode_HandlerSetRecord_LookupOK, corpus:"LT THR Tests"/PageVariable_LookupMode_HandlerSetRecord_Cancel (PageVariable_LookupMode_HandlerSetRecord_LookupOK, _Cancel):
// a Page-typed handler that calls SetRecord leaves that record on the page; GetRecord afterwards hands it back, for LookupOK and
// Cancel. A view the test set with SetTableView does not bound the page's Rec (corpus:"LT THR Tests"/SettableView_ThenAssignRecOutsideView
// SettableView_ThenAssignRecOutsideView), so the same holds after SetTableView.
#[test]
fn get_record_after_a_typed_handler_set_the_record() {
    let o = outcomes(
        "local procedure Seed() var R: Record \"LNR Row\"; begin
             R.DeleteAll(); R.\"No.\" := 'A'; R.Grp := 'X'; R.Insert(); R.\"No.\" := 'B'; R.Grp := 'X'; R.Insert();
         end;
         [Test] [HandlerFunctions('SetB')] procedure LookupOk() var Pg: Page \"LNR Plain List\"; R: Record \"LNR Row\"; begin
             Seed(); R.Get('A'); Reply := Action::LookupOK; Pg.LookupMode(true); Pg.SetRecord(R);
             if Pg.RunModal() <> Action::LookupOK then Error('answer');
             Clear(R); Pg.GetRecord(R); if R.\"No.\" <> 'B' then Error('got %1', R.\"No.\");
         end;
         [Test] [HandlerFunctions('SetB')] procedure CancelAfterView() var Pg: Page \"LNR Plain List\"; R: Record \"LNR Row\"; begin
             Seed(); Reply := Action::Cancel; R.SetRange(Grp, 'X'); Pg.SetTableView(R); Pg.LookupMode(true);
             if Pg.RunModal() <> Action::Cancel then Error('answer');
             Clear(R); Pg.GetRecord(R); if R.\"No.\" <> 'B' then Error('got %1', R.\"No.\");
         end;
         [ModalPageHandler] procedure SetB(var P: Page \"LNR Plain List\"; var Response: Action) var R: Record \"LNR Row\"; begin
             R.Get('B'); P.SetRecord(R); Response := Reply;
         end;
         var Reply: Action;",
    );
    for (n, r) in &o {
        assert_eq!(*r, Outcome::Pass, "{n}");
    }
}

// A page that showed a row when it opened, whose row the handler took out of the view before OK, has OK and answers LookupOK
// (measured in a BC container; the same state in corpus PR 2804 `LookupOkShapes*.al`, not pinned).
#[test]
fn ok_on_a_static_lookup_whose_row_left_the_view_answers_lookup_ok() {
    let o = outcomes(
        "[Test] [HandlerFunctions('DeleteThenOkHandler')] procedure RowLeft() var R: Record \"LNR Row\"; begin
             R.DeleteAll();
             R.\"No.\" := 'A'; R.Grp := 'X'; R.Insert();
             R.SetRange(Grp, 'X');
             if Page.RunModal(0, R) <> Action::LookupOK then Error('answer');
         end;
         [ModalPageHandler] procedure DeleteThenOkHandler(var P: TestPage \"LNR List\") var R: Record \"LNR Row\"; begin
             R.Get('A'); R.Grp := 'Y'; R.Modify(); P.OK().Invoke(); end;",
    );
    assert_eq!(o[0].1, Outcome::Pass, "{:?}", o[0]);
}

// The handler changes the shown row out of the view and cancels: the record holds the filtered value and no key (assumption
// `modal-builtin-ok-cancel-shapes`, measured in a BC container). The read of the record flags the test, not the write of it.
#[test]
fn a_record_handed_back_by_a_cancelled_lookup_flags_at_its_read() {
    let src = format!(
        "{OBJECTS}\ncodeunit 62702 T {{ Subtype = Test;
         local procedure Cancelled(var R: Record \"LNR Row\") begin
             R.DeleteAll(); R.\"No.\" := 'A'; R.Grp := 'X'; R.Insert(); R.SetRange(Grp, 'X');
             if Page.RunModal(Page::\"LNR Plain List\", R) <> Action::LookupCancel then Error('answer');
         end;
         [Test] [HandlerFunctions('LeaveThenCancel')] procedure Read() var R: Record \"LNR Row\"; begin
             Cancelled(R);
             if (R.\"No.\" <> '') or (R.Grp <> 'X') then Error('rec %1 %2', R.\"No.\", R.Grp);
         end;
         [Test] [HandlerFunctions('LeaveThenCancel')] procedure NeverRead() var R: Record \"LNR Row\"; begin
             Cancelled(R);
             R.Reset();
             if R.Count() <> 1 then Error('count');
         end;
         [Test] [HandlerFunctions('LeaveThenCancel')] procedure ReadAfterGet() var R: Record \"LNR Row\"; begin
             Cancelled(R);
             R.Get('A');
             if R.Grp <> 'Y' then Error('grp %1', R.Grp);
         end;
         [Test] [HandlerFunctions('LeaveThenCancel')] procedure ReadKeptField() var R: Record \"LNR Row\"; begin
             Cancelled(R);
             if R.Grp <> 'X' then Error('grp');
             R.TestField(Grp, 'X');
             R.TestField(Grp);
         end;
         [Test] [HandlerFunctions('LeaveThenCancel')] procedure TestFieldOfChangedField() var R: Record \"LNR Row\"; begin
             Cancelled(R);
             R.TestField(\"No.\", '');
         end;
         [Test] [HandlerFunctions('LeaveThenCancel')] procedure FailedTestFieldOfKeptField() var R: Record \"LNR Row\"; begin
             Cancelled(R);
             asserterror R.TestField(Grp, 'Y');
         end;
         [Test] [HandlerFunctions('LeaveThenCancel')] procedure FieldRefOfChangedField() var R: Record \"LNR Row\"; RR: RecordRef; begin
             Cancelled(R);
             RR.GetTable(R);
             if Format(RR.Field(1).Value()) <> '' then Error('no');
         end;
         [ModalPageHandler] procedure LeaveThenCancel(var P: TestPage \"LNR Plain List\") var R: Record \"LNR Row\"; begin
             R.Get('A'); R.Grp := 'Y'; R.Modify(); P.Cancel().Invoke(); end; }}"
    );
    let flagged: Vec<(String, bool)> = al_testkit::outcomes_and_marks_alone_in(&src, "T")
        .into_iter()
        .map(|(name, outcome, marks)| {
            assert_eq!(outcome, Outcome::Pass, "{name}");
            (name, marks.contains(&ModalBuiltinOkCancelShapes))
        })
        .collect();
    // A field the write left with its value is no read of the handed record; a failing TestField names its key.
    let expected = [
        ("Read", true),
        ("NeverRead", false),
        ("ReadAfterGet", false),
        ("ReadKeptField", false),
        ("TestFieldOfChangedField", true),
        ("FailedTestFieldOfKeptField", true),
        ("FieldRefOfChangedField", true),
    ];
    assert_eq!(flagged, expected.map(|(n, f)| (n.to_string(), f)));
}

/// Pages of the assumption's rule for which no cell measures an action that takes the row out of the view: a Card with code per
/// row or with a part, and a StandardDialog with and without a repeater. They answer by the rule before the assumption.
#[test]
fn an_action_that_takes_the_row_out_keeps_the_earlier_rule_where_no_cell_measures_the_page() {
    let page = |id: u32, name: &str, page_type: &str, content: &str, code: &str| {
        format!(
            "page {id} \"{name}\" {{ PageType = {page_type}; SourceTable = \"LNR Row\";
               layout {{ area(Content) {{ {content} }} }}
               actions {{ area(Processing) {{
                 action(DoDel) {{ trigger OnAction() var R: Record \"LNR Row\"; begin R.Get(Rec.\"No.\"); R.Delete(); CurrPage.Update(false); end; }}
                 action(DoOut) {{ trigger OnAction() var R: Record \"LNR Row\"; begin R.Get(Rec.\"No.\"); R.Grp := 'Y'; R.Modify(); CurrPage.Update(false); end; }} }} }}
               {code} var N: Integer; }}\n"
        )
    };
    let fields = "group(G) { field(\"No.\"; Rec.\"No.\") { } }";
    let pages = [
        page(62721, "LNR Row Code", "Card", fields, "trigger OnAfterGetRecord() begin N += 1; end;"),
        page(62722, "LNR Row Dialog", "StandardDialog", "repeater(G) { field(\"No.\"; Rec.\"No.\") { } }", ""),
        page(
            62723,
            "LNR Part Card",
            "Card",
            "group(G) { field(\"No.\"; Rec.\"No.\") { } } part(P; \"LNR Part\") { }",
            "",
        ),
        page(62725, "LNR Plain Dialog", "StandardDialog", fields, ""),
        "page 62724 \"LNR Part\" { PageType = CardPart; SourceTable = \"LNR Row\"; layout { area(Content) { field(\"No.\"; Rec.\"No.\") { } } } }\n".into(),
    ]
    .concat();
    let test = |name: &str, page: &str, action: &str| {
        format!(
            "[Test] [HandlerFunctions('{name}H')] procedure {name}() var R: Record \"LNR Row\"; begin
               R.DeleteAll(); R.\"No.\" := 'A'; R.Grp := 'X'; R.Insert(); R.SetRange(Grp, 'X');
               if Page.RunModal(Page::\"{page}\", R) = Action::None then Error('answer');
               Error('%1/%2', R.\"No.\", R.Grp); end;
             [ModalPageHandler] procedure {name}H(var P: TestPage \"{page}\") begin P.{action}.Invoke(); end;\n"
        )
    };
    let tests = [
        test("RowCodeDel", "LNR Row Code", "DoDel"),
        test("RowCodeOut", "LNR Row Code", "DoOut"),
        test("DialogDel", "LNR Row Dialog", "DoDel"),
        test("DialogOut", "LNR Row Dialog", "DoOut"),
        test("PlainDialogDel", "LNR Plain Dialog", "DoDel"),
        test("PlainDialogOut", "LNR Plain Dialog", "DoOut"),
        test("PartDel", "LNR Part Card", "DoDel"),
        test("PartOut", "LNR Part Card", "DoOut"),
    ]
    .concat();
    let src = format!("{OBJECTS}\n{pages}codeunit 62720 T {{ Subtype = Test;\n{tests} }}");
    let answers: Vec<(String, String, bool)> = al_testkit::outcomes_and_marks_alone_in(&src, "T")
        .into_iter()
        .map(|(name, outcome, marks)| {
            let Outcome::Fail(text) = outcome else {
                panic!("{name}: {outcome:?}")
            };
            let rec = text.lines().next().unwrap_or_default().to_string();
            (name, rec, marks.contains(&ModalBuiltinOkCancelShapes))
        })
        .collect();
    for (name, rec, flagged) in answers {
        assert_eq!((rec.as_str(), flagged), ("A/X", false), "{name}");
    }
}

// The close leaves out the filters that came with the record of SetRecord only while page code wrote no filter on their fields:
// no cell measures a page whose OnOpenPage does, so it keeps the row it showed, as before the rule. The control is a page that
// writes none (corpus PR 2804, cells VR1 of the matrix `record-after-close`).
#[test]
fn a_filter_the_page_writes_on_a_field_the_set_record_record_filters_keeps_the_earlier_rule() {
    let grp = "R.SetRange(Grp, 'X');";
    let shapes = [
        ("Same", grp, "Rec.SetRange(Grp, 'X');"),
        ("SameText", grp, "Rec.SetFilter(Grp, '%1', 'X');"),
        ("Dropped", grp, "Rec.SetRange(Grp);"),
        ("DroppedText", grp, "Rec.SetFilter(Grp, '');"),
        ("ResetFirst", grp, "Rec.Reset(); Rec.SetRange(Grp, 'X');"),
        (
            "OtherGroup",
            grp,
            "Rec.FilterGroup(2); Rec.SetRange(Grp, 'X'); Rec.FilterGroup(0);",
        ),
        ("OneCopied", grp, "R.SetRange(Grp, 'X'); R.CopyFilter(Grp, Rec.Grp);"),
        ("AllCopied", grp, "R.SetRange(Grp, 'X'); Rec.CopyFilters(R);"),
        ("View", grp, "Rec.SetView('WHERE(Grp=CONST(X))');"),
        (
            "Key",
            "R.SetRange(\"No.\", 'A', 'B');",
            "Rec.SetRange(\"No.\", 'A', 'B');",
        ),
        ("Control", grp, ""),
    ];
    let (mut pages, mut tests) = (String::new(), String::new());
    for (i, (name, given, open)) in shapes.iter().enumerate() {
        for (j, (page_type, content)) in [("List", "repeater(G)"), ("Card", "group(G)")].iter().enumerate() {
            let id = 62730 + 2 * i + j;
            let page = format!("LNR {name} {page_type}");
            pages += &format!(
                "page {id} \"{page}\" {{ PageType = {page_type}; SourceTable = \"LNR Row\";
                   layout {{ area(Content) {{ {content} {{ field(\"No.\"; Rec.\"No.\") {{ }} }} }} }}
                   trigger OnOpenPage() var R: Record \"LNR Row\"; begin {open} end; }}\n"
            );
            tests += &format!(
                "[Test] [HandlerFunctions('{name}{page_type}H')] procedure {name}{page_type}()
                 var R: Record \"LNR Row\"; P: Page \"{page}\"; begin
                   R.DeleteAll(); R.\"No.\" := 'A'; R.Grp := 'X'; R.Insert(); R.\"No.\" := 'B'; R.Insert();
                   R.Get('A'); {given}
                   P.SetRecord(R); P.LookupMode(true); if P.RunModal() <> Action::LookupCancel then Error('answer');
                   Clear(R); P.GetRecord(R); Error('%1/%2', R.\"No.\", R.Grp); end;
                 [ModalPageHandler] procedure {name}{page_type}H(var P: TestPage \"{page}\") var R: Record \"LNR Row\"; begin
                   R.Get('A'); R.Grp := 'Y'; R.Modify(); P.Cancel().Invoke(); end;\n"
            );
        }
    }
    let src = format!("{OBJECTS}\n{pages}codeunit 62720 T {{ Subtype = Test;\n{tests} }}");
    let mut answers = Vec::new();
    for (name, outcome, marks) in al_testkit::outcomes_and_marks_alone_in(&src, "T") {
        let Outcome::Fail(text) = outcome else {
            panic!("{name}: {outcome:?}")
        };
        let rec = text.lines().next().unwrap_or_default().to_string();
        answers.push((name, rec, marks.contains(&ModalBuiltinOkCancelShapes)));
    }
    for (name, rec, flagged) in answers {
        let want = if name.starts_with("Control") {
            ("A/Y", true)
        } else {
            ("A/X", false)
        };
        assert_eq!((rec.as_str(), flagged), want, "{name}");
    }
}
