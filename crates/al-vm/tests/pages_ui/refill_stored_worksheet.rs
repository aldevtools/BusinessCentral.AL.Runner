//! A header field's OnValidate fills the stored table of a Worksheet that was empty at the open and runs
//! `CurrPage.Update(false)` (al-runner issue 12411), on a page with OnAfterGetRecord only. The expected reads are those of
//! BC 28.5 in the cells each test names.

const PAGE: &str = r#"
page 51605 "SW Ws"
{
    PageType = Worksheet; SourceTable = "SW Row"; InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(Zone; Zone) { trigger OnValidate() begin Fill(); end; }
            field(Other; Other) { trigger OnValidate() begin end; }
            repeater(Rows) { Editable = false; TREE field(LineNo; Rec."Line No.") { } field(Shown; SHOWN) { } }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Nop) { trigger OnAction() begin end; }
            action(Refill) { trigger OnAction() begin Fill(); end; }
            action(Upd) { trigger OnAction() begin CurrPage.Update(false); end; }
            action(Save) { trigger OnAction() begin CurrPage.Update(true); end; }
            action(Change) { trigger OnAction() begin Rec.Indent := 7; Rec.Modify(); end; }
            action(SaveRec) { trigger OnAction() begin CurrPage.SaveRecord(); end; }
            action(Assign) { trigger OnAction() begin Rec.Indent := 7; end; }
            action(AssignUpd) { trigger OnAction() begin Rec.Indent := 7; CurrPage.Update(false); end; }
            action(Mark)
            {
                trigger OnAction()
                begin
                    if Rec.Get(102) then Rec.Mark(true); if Rec.Get(103) then Rec.Mark(true); if Rec.Get(101) then;
                    Rec.MarkedOnly(true);
                end;
            }
        }
    }
    GETREC
    var L: Codeunit "SW Log"; Zone: Code[10]; Other: Code[10]; Shown: Integer;
    local procedure Fill() var I: Integer;
    begin
        Rec.DeleteAll();
        for I := 101 to 160 do if I <= L.Last() then begin Rec."Line No." := I; Rec.Indent := (I - 101) mod 3; Rec.Tens := I * 10; Rec.Insert(); end;
        if Rec.Get(L.Stand()) then;
        case L.Mode() of
            1: CurrPage.Update(false);
            2: CurrPage.Update(true);
        end;
    end;
}
table 51604 "SW Row" { fields { field(1; "Line No."; Integer) { } field(2; Indent; Integer) { } field(3; Tens; Integer) { } } keys { key(PK; "Line No.") { } } }
codeunit 51606 "SW Log"
{
    SingleInstance = true;
    var E: Text; LastNo: Integer; StandNo: Integer; UpdateMode: Integer;
    procedure Set(NewLast: Integer; NewStand: Integer) begin LastNo := NewLast; StandNo := NewStand; E := ''; UpdateMode := 1; end;
    procedure SetMode(NewMode: Integer) begin UpdateMode := NewMode; end;
    procedure Mode(): Integer begin exit(UpdateMode); end;
    procedure Last(): Integer begin exit(LastNo); end;
    procedure Stand(): Integer begin exit(StandNo); end;
    procedure Add(T: Text) begin E += T + ';'; end;
    procedure Take() R: Text begin R := E; E := ''; end;
}
codeunit 51607 C
{
    var Ws: TestPage "SW Ws"; L: Codeunit "SW Log"; Row: Record "SW Row"; Out: Text;
    local procedure Open(NewLast: Integer; NewStand: Integer)
    begin Row.DeleteAll(); L.Set(NewLast, NewStand); Ws.OpenEdit(); Ws.Zone.SetValue('X'); Note(); end;
    local procedure Note() begin Out += Ws.LineNo.Value() + '/' + Ws.Shown.Value() + '{' + L.Take() + '} '; end;
    local procedure Done(): Text begin Ws.Close(); exit(Out + 'close{' + L.Take() + '}'); end;
    procedure CloseOnLater(): Text begin Open(103, 102); exit(Done()); end;
    procedure OtherField(): Text begin Open(103, 102); Ws.Other.SetValue('X'); Note(); exit(Done()); end;
    procedure Twice(): Text begin Open(103, 101); Ws.First(); Ws.Next(); Ws.Zone.SetValue('X'); Note(); exit(Done()); end;
    procedure Tree(): Text begin Open(105, 102); Ws.Next(); Note(); exit(Done()); end;
    procedure TreeTwice(): Text begin Open(105, 101); Ws.Next(); Ws.Zone.SetValue('X'); Note(); exit(Done()); end;
    procedure ActionAfterMove(): Text begin Open(103, 101); Ws.Next(); Ws.Nop.Invoke(); Note(); exit(Done()); end;
    procedure ActionOnReadRow(): Text begin Open(103, 101); Ws.Nop.Invoke(); Note(); exit(Done()); end;
    procedure ActionMarks(): Text begin Open(103, 101); Ws.Mark.Invoke(); Note(); Ws.Next(); Note(); exit(Done()); end;
    procedure ActionChanges(): Text begin Open(103, 101); Ws.Change.Invoke(); Note(); exit(Done()); end;
    procedure ChangedThenFilled(): Text begin Open(103, 101); Ws.Change.Invoke(); L.SetMode(0); Ws.Zone.SetValue('X'); exit(Done()); end;
    procedure ActionSaves(): Text begin Open(103, 101); Ws.Save.Invoke(); exit(Done()); end;
    procedure ActionSavesRecord(): Text begin Open(103, 101); Ws.SaveRec.Invoke(); exit(Done()); end;
    procedure ActionAssigns(): Text begin Open(103, 101); Ws.Assign.Invoke(); exit(Done()); end;
    procedure ActionAssignsAndUpdates(): Text begin Open(103, 101); Ws.AssignUpd.Invoke(); exit(Done()); end;
    procedure TempAssigns(): Text
    begin L.Set(103, 101); L.SetMode(0); Ws.OpenEdit(); Ws.Zone.SetValue('X'); Ws.Assign.Invoke(); Note(); exit(Done()); end;
    procedure Filter(): Text
    begin Open(105, 101); Ws.Filter.SetFilter("Line No.", '102..104'); Note(); Ws.Next(); Ws.Next(); Note(); exit(Done()); end;
    procedure PastTheLoad(): Text
    var I: Integer;
    begin
        Open(121, 101); Out := '';
        for I := 1 to 18 do Ws.Next(); Note(); Ws.Next(); Note(); Ws.Next(); Note(); exit(Done());
    end;
    procedure LastOfTwoLoads(): Text begin Open(123, 101); Out := ''; Ws.Last(); Note(); exit(Done()); end;
    procedure FourFills(): Text
    begin
        Open(103, 101); L.Set(105, 101); Ws.Zone.SetValue('X'); L.Take(); L.Set(102, 101); Ws.Zone.SetValue('X'); Note();
        L.Set(104, 101); Ws.Zone.SetValue('X'); Note(); exit(Done());
    end;
    procedure NoUpdateAgain(): Text
    begin
        Open(103, 101); Ws.Next(); L.SetMode(0); Ws.Zone.SetValue('X'); Out := Ws.LineNo.Value();
        Ws.First(); Out += ' ' + Ws.LineNo.Value(); Ws.Next(); exit(Out + ' ' + Ws.LineNo.Value());
    end;
    procedure NoUpdateEmpty(): Text begin Open(103, 101); L.Set(0, 0); L.SetMode(0); Ws.Zone.SetValue('X'); exit(Done()); end;
    procedure ActionAfterSave(): Text
    begin L.Set(103, 101); L.SetMode(2); Ws.OpenEdit(); Ws.Zone.SetValue('X'); Ws.Nop.Invoke(); exit(Done()); end;
    procedure ActionLater(): Text begin Open(103, 101); Ws.Zone.SetValue('X'); Ws.Nop.Invoke(); exit(Ws.LineNo.Value()); end;
    procedure ThirdFill(): Text begin Open(103, 101); Ws.Zone.SetValue('X'); Ws.Zone.SetValue('Y'); exit(Done()); end;
    procedure ActionRefills(): Text begin Open(103, 101); Ws.Refill.Invoke(); exit(Done()); end;
    procedure ActionUpdates(): Text begin Open(103, 101); Ws.Upd.Invoke(); exit(Done()); end;
    procedure ActionKept(): Text begin Open(103, 102); Ws.Nop.Invoke(); exit(Ws.LineNo.Value()); end;
    local procedure Saved(NewLast: Integer): Text
    begin
        Row.DeleteAll(); L.Set(103, 101); L.SetMode(2); Ws.OpenEdit(); Ws.Zone.SetValue('X'); Ws.Next();
        L.Set(NewLast, 101); L.SetMode(2); Ws.Zone.SetValue('X'); Note(); exit(Out);
    end;
    procedure SavedMore(): Text begin exit(Saved(105)); end;
    procedure SavedFewer(): Text begin exit(Saved(102)); end;
    procedure SavedSame(): Text begin exit(Saved(103)); end;
}
"#;

const GET_RECORD: &str =
    "trigger OnAfterGetRecord() begin Shown := Rec.\"Line No.\" * 10; L.Add('R' + Format(Rec.\"Line No.\")); end;";

#[derive(Clone, Copy)]
enum Layout {
    Flat,
    Tree,
    Indented,
}

fn page(layout: Layout, get_record: bool) -> String {
    let layout = match layout {
        Layout::Flat => "",
        Layout::Tree => "ShowAsTree = true; IndentationColumn = Rec.Indent; IndentationControls = LineNo;",
        Layout::Indented => "IndentationColumn = Rec.Indent; IndentationControls = LineNo;",
    };
    PAGE.replace("SHOWN", "Rec.Tens")
        .replace("TREE", layout)
        .replace("GETREC", if get_record { GET_RECORD } else { "" })
}

fn run(tree: bool, routine: &str) -> String {
    let layout = if tree { Layout::Tree } else { Layout::Flat };
    al_testkit::text(al_testkit::run_in(&page(layout, true), "C", routine))
}

fn refused(layout: Layout, get_record: bool, routine: &str) {
    refused_page(&page(layout, get_record), routine);
}

fn refused_page(src: &str, routine: &str) {
    let why = al_testkit::refusal(al_testkit::run_in(src, "C", routine));
    assert!(
        why.contains("CurrPage.Update on a page that shows no row"),
        "{routine}: {why}"
    );
}

fn answered(layout: Layout, get_record: bool, routine: &str) -> String {
    al_testkit::text(al_testkit::run_in(&page(layout, get_record), "C", routine))
}

/// Cell `Same_NoUpd`: a second fill without `CurrPage.Update` shows what one with it shows.
#[test]
fn a_second_fill_without_update_keeps_the_row_of_the_client() {
    assert_eq!(answered(Layout::Flat, false, "NoUpdateAgain"), "102 101 102");
    assert_eq!(answered(Layout::Flat, true, "NoUpdateAgain"), "102 101 102");
}

#[test]
fn the_unmeasured_steps_after_a_fill_are_refused() {
    refused(Layout::Flat, false, "NoUpdateEmpty");
    for action in [
        "ActionSaves",
        "ActionSavesRecord",
        "ActionAssigns",
        "ActionAssignsAndUpdates",
    ] {
        refused(Layout::Flat, false, action);
        refused(Layout::Flat, true, action);
    }
}

/// Cells `MS0` and `T3m`: BC ends with "Page cannot be saved" when the row of the client changed and the fill runs no
/// `CurrPage.Update`. That error is not built.
#[test]
fn a_fill_without_update_over_a_changed_client_row_is_refused() {
    refused(Layout::Flat, false, "ChangedThenFilled");
    refused(Layout::Flat, true, "ChangedThenFilled");
}

/// Cell `K0`: a column over a page variable shows what the first OnAfterGetRecord of the row left, which is not built.
#[test]
fn a_page_variable_column_with_the_row_trigger_is_refused() {
    let src = page(Layout::Flat, true).replace("Rec.Tens) { }", "Shown) { }");
    refused_page(&src, "CloseOnLater");
}

/// Cells `T3` and `T4`: every later fill reads as the second one.
#[test]
fn a_third_and_a_fourth_fill_read_as_the_second() {
    assert_eq!(answered(Layout::Flat, false, "ThirdFill"), "101/1010{} close{}");
    assert_eq!(
        run(false, "FourFills"),
        "101/1010{R101;R102;R103;R101;} 101/1010{R101;R102;R101;} 101/1010{R101;R102;R103;R104;R101;} close{}"
    );
}

/// Cells `A3` and `50122 Action_AfterNext`: the client reads its row once more before the action when the last
/// OnAfterGetRecord ran for another row.
#[test]
fn an_action_after_a_move_reads_the_unread_row_first() {
    assert_eq!(
        run(false, "ActionOnReadRow"),
        "101/1010{R101;R102;R103;R101;} 101/1010{R101;R101;R101;R102;R103;R101;} close{}"
    );
    assert_eq!(
        run(false, "ActionAfterMove"),
        "101/1010{R101;R102;R103;R101;} 102/1020{R102;R102;R102;R102;R103;R102;R101;} close{R102;}"
    );
}

/// Cells `M1` and `M0`: an action that writes the row ends with the load of any action.
#[test]
fn an_action_that_writes_loads_the_page_again() {
    assert_eq!(
        run(false, "ActionChanges"),
        "101/1010{R101;R102;R103;R101;} 101/1010{R101;R101;R101;R102;R103;R101;} close{}"
    );
    assert_eq!(answered(Layout::Flat, false, "ActionRefills"), "101/1010{} close{}");
}

/// Cell `Bm`: an action that turned MarkedOnly on shows the marked rows.
#[test]
fn an_action_that_turned_marked_only_on_shows_the_marked_rows() {
    assert_eq!(
        run(false, "ActionMarks"),
        "101/1010{R101;R102;R103;R101;} 102/1020{R101;R102;R102;R103;R102;} 103/1030{} close{R103;}"
    );
}

/// Cells `Ga` and `Ga2`: a test filter reads the rows of the view and not the first one again.
#[test]
fn a_test_filter_reads_each_row_of_the_view_once() {
    assert_eq!(
        run(false, "Filter"),
        "101/1010{R101;R102;R103;R104;R105;R101;} 102/1020{R102;R103;R104;} 104/1040{} close{}"
    );
}

/// Cells `E21` and `E60L`: Next onto the last held row loads from the row before it; Last reads that row and all after it.
#[test]
fn moves_past_the_load_read_as_on_the_page_of_the_walk_cells() {
    assert_eq!(
        run(false, "PastTheLoad"),
        "119/1190{} 120/1200{R119;R120;R121;} 121/1210{} close{}"
    );
    assert_eq!(run(false, "LastOfTwoLoads"), "123/1230{R120;R121;R122;R123;} close{}");
}

/// An action without a row trigger stays on Rec's row: after a fill with `Update(false)` or `Update(true)`, on an indented
/// page, and when it runs `CurrPage.Update(false)` itself (cell `50117 Action_N5_A`).
#[test]
fn an_action_that_leaves_the_rows_is_answered() {
    assert_eq!(answered(Layout::Flat, false, "ActionKept"), "102");
    assert_eq!(answered(Layout::Flat, false, "ActionAfterSave"), "close{}");
    assert_eq!(answered(Layout::Flat, false, "ActionUpdates"), "101/1010{} close{}");
    assert_eq!(answered(Layout::Indented, false, "ActionKept"), "102");
    assert_eq!(answered(Layout::Indented, false, "ActionLater"), "101");
}

/// Cells `Close_Get` and `Other_Get`: the client reads its row again when the server read another row last.
#[test]
fn close_and_another_header_field_read_the_row_of_the_client() {
    assert_eq!(
        run(false, "CloseOnLater"),
        "102/1020{R102;R103;R102;R101;} close{R102;}"
    );
    assert_eq!(
        run(false, "OtherField"),
        "102/1020{R102;R103;R102;R101;} 102/1020{R102;} close{}"
    );
}

/// Cell `Twice_AfterNext`: the second fill keeps the client on its row though Rec is on the first.
#[test]
fn a_second_fill_keeps_the_row_of_the_client() {
    assert_eq!(
        run(false, "Twice"),
        "101/1010{R101;R102;R103;R101;} 102/1020{R102;R102;R102;R103;R102;R101;} close{R102;}"
    );
}

/// Cells `E_More_UpdT`, `E_Fewer_UpdT` and `E_Same_UpdT`: with `CurrPage.Update(true)` the second fill reads the client's
/// row once before the other rows. With OnAfterGetRecord it is not measured on an indented page or a tree.
#[test]
fn a_saved_second_fill_reads_the_row_of_the_client_once() {
    let flat = |routine| answered(Layout::Flat, true, routine);
    assert_eq!(flat("SavedMore"), "102/1020{R102;R102;R103;R104;R105;R102;R101;} ");
    assert_eq!(flat("SavedFewer"), "102/1020{R102;R102;R101;} ");
    assert_eq!(flat("SavedSame"), "102/1020{R102;R102;R103;R102;R101;} ");
    refused(Layout::Indented, true, "SavedSame");
    refused(Layout::Tree, true, "SavedSame");
}

/// Cells `N5_A_Get` and `Twice_N5_A` of the tree: nothing is expanded and the client stands on the first row, also with Rec on
/// a hidden row; a second fill keeps its row.
#[test]
fn a_tree_shows_its_first_row_and_keeps_the_row_at_a_second_fill() {
    assert_eq!(
        run(true, "Tree"),
        "101/1010{R102;R103;R104;R105;R102;R101;} 104/1040{} close{R104;}"
    );
    assert_eq!(
        run(true, "TreeTwice"),
        "101/1010{R101;R102;R103;R104;R105;R101;} 104/1040{R104;R104;R104;R105;R104;R103;R102;R101;} close{R104;}"
    );
}

/// A temporary tree keeps its answer for an action that assigns Rec without storing it.
#[test]
fn an_action_that_assigns_a_temporary_row_is_answered() {
    let src = page(Layout::Tree, false).replace(
        "SourceTable = \"SW Row\";",
        "SourceTable = \"SW Row\"; SourceTableTemporary = true;",
    );
    let out = al_testkit::text(al_testkit::run_in(&src, "C", "TempAssigns"));
    assert_eq!(out, "101/1010{} close{}");
}
