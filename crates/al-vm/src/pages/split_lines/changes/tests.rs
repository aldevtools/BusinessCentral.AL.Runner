//! What the store writes of code leave noted for an open page: `rows` lists its rows with the current one in brackets, then the
//! changes, `+` an insert, `-` a delete, `>` a rename, `*` a `DeleteAll`. BC's part of it is `../waiting/cells.txt`.

use super::*;

const SRC: &str = r#"
table 50100 Line
{
    fields { field(1; Doc; Code[10]) { } field(2; No; Integer) { } field(3; Text; Text[20]) { } }
    keys { key(PK; Doc, No) { } }
    trigger OnInsert() begin if Text = 'more' then AddMore(); end;
    trigger OnModify() begin if Text = 'more' then AddMore(); end;
    local procedure AddMore() var More: Record Line; begin More.Doc := Doc; More.No := No + 1; More.Insert(); end;
}
page 50100 Lines
{
    PageType = List; SourceTable = Line; AutoSplitKey = true; DelayedInsert = true;
    layout { area(Content) { repeater(R) { field(No; Rec.No) { } field(Text; Rec.Text) { } } } }
}
page 50101 Plain
{
    PageType = List; SourceTable = Line;
    layout { area(Content) { repeater(R) { field(No; Rec.No) { } field(Text; Rec.Text) { } } } }
}
codeunit 50100 Steps
{
    SingleInstance = true;
    var P: TestPage Lines; Q: TestPage Plain; Line: Record Line;
    local procedure Add(Doc: Code[10]; No: Integer; T: Text) begin Line.Init(); Line.Doc := Doc; Line.No := No; Line.Text := T; Line.Insert(true); end;
    procedure Rows() begin Add('A', 10000, ''); Add('A', 20000, ''); Add('A', 30000, ''); Add('B', 10000, ''); end;
    procedure Open() begin
        Rows();
        P.OpenEdit(); P.Filter.SetFilter(Doc, 'A'); P.First(); P.Next();
    end;
    procedure OpenPlain() begin Add('A', 10000, ''); Q.OpenEdit(); end;
    procedure Insert() begin Add('A', 25000, ''); end;
    procedure InsertMore() begin Add('A', 25000, 'more'); end;
    procedure InsertOther() begin Add('B', 25000, ''); end;
    procedure InsertTwice() begin Line.Get('A', 10000); if Line.Insert() then; end;
    procedure InsertTemporary() var T: Record Line temporary; begin T.Doc := 'A'; T.No := 5; T.Insert(); T.DeleteAll(); end;
    procedure Delete() begin Line.Get('A', 30000); Line.Delete(); end;
    procedure Rename() begin Line.Get('A', 10000); Line.Rename('A', 15000); end;
    procedure DeleteOther() begin Line.Get('B', 10000); Line.Delete(); end;
    procedure RenameOther() begin Line.Get('B', 10000); Line.Rename('B', 15000); end;
    procedure RenameSame() begin Line.Get('A', 10000); Line.Rename('A', 10000); end;
    procedure Modify() begin Line.Get('A', 10000); Line.Text := 'x'; Line.Modify(); end;
    procedure DeleteAll() begin Line.Reset(); Line.SetRange(No, 30000); Line.DeleteAll(); end;
    procedure DeleteNone() begin Line.Reset(); Line.SetRange(No, 1); Line.DeleteAll(); end;
    procedure TypeRow() begin P.Text.SetValue('more'); end;
    procedure TypeNew() begin P.New(); P.Text.SetValue('more'); end;
    local procedure NewAfterDeleteAll() begin
        Add('', 10, 'A'); Add('', 20, 'B'); Add('', 40, 'C'); Add('', 80, 'D'); Add('', 160, 'E');
        P.OpenEdit(); P.First();
        Line.Reset(); Line.SetRange(No, 20); Line.DeleteAll();
        P.New(); P.Text.SetValue('N');
    end;
    procedure WalkAfterDeleteAll() Shown: Text begin
        NewAfterDeleteAll(); P.First();
        repeat Shown += P.No.Value + P.Text.Value + ' '; until not P.Next();
    end;
    procedure NextAfterDeleteAll() Shown: Text begin NewAfterDeleteAll(); P.Next(); exit(P.No.Value + P.Text.Value); end;
    procedure PreviousAfterDeleteAll() Shown: Text begin NewAfterDeleteAll(); P.Previous(); exit(P.No.Value + P.Text.Value); end;
    procedure Rollback() begin Commit(); asserterror begin Insert(); Error('x'); end; end;
    procedure Filter() begin P.Filter.SetFilter(No, '>0'); end;
}
"#;

/// The session and its registered page after `open` and each of `steps`, one call each.
fn after(open: &str, steps: &[&str]) -> (Session, Option<St>) {
    let app = al_sema::workspace::AppSource {
        id: "a".into(),
        name: "a".into(),
        dependencies: vec![],
        files: vec![("f.al".into(), SRC.into())],
    };
    let (ws, lowered) = al_sema::lower::compile(vec![app], &Default::default());
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let engine = crate::Engine::new(lowered.program, Vec::new());
    let mut session = Session::new(engine);
    for step in std::iter::once(&open).chain(steps) {
        call(&mut session, step);
    }
    let pages = &session.pages.split_pages.pages;
    assert!(pages.len() <= 1);
    let page = pages.first().map(|p| p.page.upgrade().expect("the page is open"));
    (session, page)
}

fn call(session: &mut Session, step: &str) -> Value {
    let engine = session.engine();
    let object = engine.program.objects.iter().position(|o| o.name == "Steps").unwrap();
    let named = |r: &al_ir::Routine| r.name.eq_ignore_ascii_case(step);
    let routine = engine.program.objects[object].routines.iter().position(named).unwrap();
    let steps = session.codeunit_instance(object);
    let result = session.call(object, routine, steps, vec![]);
    result.unwrap_or_else(|e| panic!("{step}: {e:?}")).0
}

fn noted(page: &St) -> String {
    let split = &page.borrow().split;
    match split.notes {
        Notes::On => shown(split),
        Notes::Off | Notes::Never => "nothing".into(),
    }
}

fn notes(steps: &[&str]) -> String {
    noted(&after("Open", steps).1.expect("the page registered"))
}

fn number(key: &RowKey) -> String {
    key_number(key.last().unwrap()).unwrap().to_string()
}

fn shown(lines: &SplitLines) -> String {
    let row = |(i, row): (usize, &Option<RowKey>)| {
        let no = row.as_ref().map_or("new".into(), number);
        if i == lines.cur { format!("[{no}]") } else { no }
    };
    let change = |change: &RowChange| match change {
        RowChange::Inserted(key) => format!("+{}", number(key)),
        RowChange::Removed(key) => format!("-{}", number(key)),
        RowChange::Renamed(old, new) => format!("{}>{}", number(old), number(new)),
        RowChange::Many => "*".into(),
    };
    let rows: Vec<String> = lines.rows.iter().enumerate().map(row).collect();
    let changes: Vec<String> = lines.waiting.iter().map(change).collect();
    assert_eq!(
        lines.shown.len(),
        lines.rows.iter().flatten().count(),
        "a value for each row"
    );
    format!("{}: {}", rows.join(" "), changes.join(" "))
}

const LIST: &str = "10000 [20000] 30000:";

#[test]
fn each_write_of_code_is_noted_with_the_list_before_it() {
    for (step, change) in [
        ("Insert", "+25000"),
        ("Delete", "-30000"),
        ("Rename", "10000>15000"),
        ("DeleteAll", "*"),
        ("DeleteNone", "*"),
    ] {
        assert_eq!(notes(&[step]), format!("{LIST} {change}"), "{step}");
    }
}

#[test]
fn the_changes_stand_in_the_order_of_the_store_writes() {
    assert_eq!(
        notes(&["Insert", "Rename", "Delete"]),
        format!("{LIST} +25000 10000>15000 -30000")
    );
    assert_eq!(
        notes(&["InsertMore"]),
        format!("{LIST} +25001 +25000"),
        "OnInsert stores its row first"
    );
    assert_eq!(
        notes(&["Insert", "DeleteAll", "Rename"]),
        format!("{LIST} * 10000>15000")
    );
}

#[test]
fn a_write_that_changes_no_listed_row_is_not_noted() {
    assert_eq!(notes(&["InsertTwice"]), format!("{LIST} "));
    for step in ["InsertTemporary", "RenameSame", "Modify"] {
        assert_eq!(notes(&[step]), "nothing", "{step}");
    }
}

/// The page lists its rows only for a write that can change one of them: code may write many others while it is open.
#[test]
fn a_write_outside_the_view_lists_no_rows() {
    for step in ["InsertOther", "DeleteOther", "RenameOther"] {
        assert_eq!(notes(&[step]), "nothing", "{step}");
        assert_eq!(notes(&["Insert", step]), format!("{LIST} +25000"), "Insert, {step}");
    }
}

#[test]
fn the_save_of_the_page_is_not_noted() {
    for (step, rows) in [("TypeRow", 5), ("TypeNew", 6)] {
        let (mut session, page) = after("Open", &[step]);
        let page = page.expect("the page registered");
        session.save_row(&page).unwrap();
        assert_eq!(noted(&page), "nothing", "{step}");
        let rec = session.page_rec(&page);
        rec.borrow_mut().filters.clear();
        assert_eq!(
            session.view_rows(&rec, 10).unwrap().len(),
            rows,
            "{step}: OnInsert or OnModify stored a row"
        );
    }
}

#[test]
fn a_rollback_and_a_new_read_of_the_rows_forget_the_changes() {
    assert_eq!(notes(&["Rollback"]), "nothing");
    assert_eq!(notes(&["Insert", "Filter"]), "nothing");
}

/// `New()` after a `DeleteAll` reads the rows again and starts the line below the last one: the moves from the saved line start
/// there too (BC 28.5, cell After_V0_All20_None_Inv of corpus pull request 2824).
#[test]
fn a_line_started_after_a_delete_all_stands_below_the_last_row() {
    let shown = |step: &str| {
        let (mut session, _) = after("InsertTemporary", &[]);
        format!("{:?}", call(&mut session, step))
    };
    assert_eq!(shown("WalkAfterDeleteAll"), "Text(\"10A 40C 80D 160E 10160N 0 \")");
    assert_eq!(shown("PreviousAfterDeleteAll"), "Text(\"160E\")");
    assert_eq!(shown("NextAfterDeleteAll"), "Text(\"0\")");
}

#[test]
fn a_page_without_auto_split_key_does_not_register() {
    assert!(after("OpenPlain", &["Insert"]).1.is_none());
}
