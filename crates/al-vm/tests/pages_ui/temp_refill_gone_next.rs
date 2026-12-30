const PAGE: &str = r#"
table 50100 "HG Row" { fields { field(1; "Key"; Integer) { } } keys { key(PK; "Key") { Clustered = true; } } }
codeunit 50101 "HG Log"
{
    SingleInstance = true;
    var
        Entries: Text;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take() Result: Text begin Result := Entries; Entries := ''; end;
}
page 50100 "HG Sheet"
{
    PageType = Worksheet;
    SourceTable = "HG Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            field(Zone; Zone)
            {
                trigger OnValidate()
                begin
                    Log.Add('T');
                    Rec.Reset();
                    Rec.DeleteAll();
                    Insert(101);
                    Insert(102);
                    if Rec.FindFirst() then;
                    CurrPage.Update(false);
                    Log.Add('E');
                end;
            }
            repeater(Lines) { Editable = false; field(RowKey; Rec."Key") { } }
        }
    }
    actions { area(Processing) { action(Fill) { trigger OnAction() begin end; } } }
    trigger OnOpenPage()
    begin
        Insert(10);
        Insert(20);
        if Rec.FindFirst() then;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Format(Rec."Key"));
    end;

    var
        Log: Codeunit "HG Log";
        Zone: Code[10];

    local procedure Insert(NewKey: Integer)
    begin
        Rec."Key" := NewKey;
        Rec.Insert();
    end;
}
codeunit 50102 "C"
{
    procedure Go(): Text
    var
        Ws: TestPage "HG Sheet";
        Log: Codeunit "HG Log";
        Got: Text;
    begin
        Ws.OpenEdit();
        Log.Take();
        Ws.Zone.SetValue('X');
        Got := Log.Take() + '|';
        Got += Format(Ws.Next()) + Ws.RowKey.Value() + '|';
        exit(Got + Log.Take());
    end;
}
"#;

#[test]
fn next_after_a_header_refill_of_every_held_row_runs_no_row_trigger() {
    let got = al_testkit::text(al_testkit::run_in(PAGE, "C", "Go"));
    assert_eq!(got, "T;E;R101;R102;R101;|Yes102|");
}

#[test]
fn a_header_set_from_a_later_row_reads_it_first() {
    let src = PAGE.replace(
        "        Log.Take();\n        Ws.Zone",
        "        Ws.Next();\n        Log.Take();\n        Ws.Zone",
    );
    let got = al_testkit::text(al_testkit::run_in(&src, "C", "Go"));
    assert_eq!(got, "R20;T;E;R101;R102;R101;|Yes102|");
}

const NEW_KEYS: &str = "Insert(101);\n                    Insert(102);";

/// `PAGE` with `from` replaced, the client on the second row, and only the log of the SetValue.
fn set_on_the_second_row(from: &str, to: &str) -> String {
    let src = PAGE.replace(from, to).replace(
        "        Log.Take();\n        Ws.Zone",
        "        Ws.Next();\n        Log.Take();\n        Ws.Zone",
    );
    let got = al_testkit::text(al_testkit::run_in(&src, "C", "Go"));
    got.split('|').next().unwrap_or_default().to_owned()
}

#[test]
fn a_header_refill_with_the_same_keys_reads_from_the_client_row() {
    let got = set_on_the_second_row(NEW_KEYS, "Insert(10);\n                    Insert(20);");
    assert_eq!(got, "R20;T;E;R20;R20;R10;");
}

#[test]
fn a_header_trigger_that_writes_nothing_reads_nothing_after_it() {
    let got = set_on_the_second_row(
        "Rec.DeleteAll();\n                    Insert(101);\n                    Insert(102);\n                    if Rec.FindFirst() then;\n                    CurrPage.Update(false);",
        "",
    );
    assert_eq!(got, "R20;T;E;");
}

/// Not measured: main's reads.
#[test]
fn gate_a_header_refill_after_save_record_keeps_main() {
    let got = set_on_the_second_row(
        "Log.Add('T');",
        "Log.Add('T');\n                    CurrPage.SaveRecord();",
    );
    assert_eq!(got, "R20;T;E;R101;");
}

/// Not measured: main's reads.
#[test]
fn gate_a_header_refill_under_marked_only_keeps_main() {
    let got = set_on_the_second_row(
        NEW_KEYS,
        "Insert(101);\n                    Rec.Mark(true);\n                    Rec.MarkedOnly(true);",
    );
    assert_eq!(got, "R20;T;E;R101;");
}

/// The controls of the gates: each keeps main's reads.
fn with_rows(open_rows: &str, trigger: &str) -> String {
    let src = PAGE
        .replace("Insert(10);\n        Insert(20);", open_rows)
        .replace("Rec.Reset();\n                    Rec.DeleteAll();\n                    Insert(101);\n                    Insert(102);", trigger);
    let got = al_testkit::text(al_testkit::run_in(&src, "C", "Go"));
    got.split('|').next().unwrap_or_default().to_owned()
}

/// A filtered page is not the measured shape: its `CurrPage.Update` runs, whatever the trigger does to the filter.
#[test]
fn gate_a_filtered_page_whose_header_trigger_resets_keeps_main() {
    let got = with_rows(
        "Insert(10);\n        Insert(20);\n        Rec.SetRange(\"Key\", 10, 20);",
        "Rec.Reset();\n                    Rec.DeleteAll();\n                    Insert(101);\n                    Insert(102);",
    );
    assert_eq!(got, "T;E;R101;");
}

/// Not measured: main's reads.
#[test]
fn gate_one_row_modified_in_place_keeps_main() {
    let got = with_rows(
        "Insert(10);\n        Insert(20);",
        "Rec.Get(20);\n                    Rec.Modify();",
    );
    assert_eq!(got, "T;E;R10;");
}

/// Not measured: main's reads.
#[test]
fn gate_a_partly_replaced_view_keeps_main() {
    let got = with_rows(
        "Insert(10);\n        Insert(20);",
        "Rec.Get(20);\n                    Rec.Delete();\n                    Insert(30);",
    );
    assert_eq!(got, "T;E;R10;");
}

/// The page with OnAfterGetCurrRecord too: its `Next` runs triggers, and the refill's reads follow the dropped update.
#[test]
fn a_header_refill_from_a_later_row_of_a_page_with_both_triggers_reads_the_new_rows() {
    let src = PAGE.replace(
        "    var\n        Log: Codeunit \"HG Log\";\n        Zone",
        "    trigger OnAfterGetCurrRecord()\n    begin\n        Log.Add('C' + Format(Rec.\"Key\"));\n    end;\n\n    var\n        Log: Codeunit \"HG Log\";\n        Zone",
    ).replace(
        "        Log.Take();\n        Ws.Zone",
        "        Ws.Next();\n        Log.Take();\n        Ws.Zone",
    );
    let got = al_testkit::text(al_testkit::run_in(&src, "C", "Go"));
    assert_eq!(got.split('|').next(), Some("T;E;R101;R102;R101;R101;C101;"));
}

/// corpus-pr3044:"PGWR Gone AGR Tests" G_Fld_Edit_AGR_H2_S2_Kept_First_UpdT_Shows20Of2Rows.
#[test]
fn a_header_refill_with_the_same_keys_and_update_true_reads_no_row_twice() {
    let src = PAGE.replace("CurrPage.Update(false);", "CurrPage.Update(true);");
    let src = src
        .replace(NEW_KEYS, "Insert(10);\n                    Insert(20);")
        .replace(
            "        Log.Take();\n        Ws.Zone",
            "        Ws.Next();\n        Log.Take();\n        Ws.Zone",
        );
    let got = al_testkit::text(al_testkit::run_in(&src, "C", "Go"));
    assert_eq!(got.split('|').next(), Some("R20;T;E;R20;R10;"));
}

/// Three rows written back with the client on the second (corpus-pr3044:"PGWR Gone AGR Tests"
/// G_Fld_Edit_AGR_H3_S2_Kept_First_UpdF_Shows20Of3Rows), and without `CurrPage.Update` main's reads.
#[test]
fn three_kept_rows_are_served_only_after_update_false() {
    let three = "Insert(10);\n        Insert(20);\n        Insert(30);";
    let back = "Insert(10);\n                    Insert(20);\n                    Insert(30);";
    let src = PAGE
        .replace("Insert(10);\n        Insert(20);", three)
        .replace(NEW_KEYS, back)
        .replace(
            "        Log.Take();\n        Ws.Zone",
            "        Ws.Next();\n        Log.Take();\n        Ws.Zone",
        );
    let got = al_testkit::text(al_testkit::run_in(&src, "C", "Go"));
    assert_eq!(got.split('|').next(), Some("R20;T;E;R20;R20;R30;R20;R10;"));
    let no_update = src.replace("CurrPage.Update(false);", "");
    let got = al_testkit::text(al_testkit::run_in(&no_update, "C", "Go"));
    assert_eq!(got.split('|').next(), Some("R20;T;E;"));
}

/// A row OnOpenPage left Rec on, with no test move: main's reads.
#[test]
fn gate_a_client_on_a_row_the_open_positioned_keeps_main() {
    let got = with_rows(
        "Insert(10);\n        Insert(20);\n        if Rec.FindLast() then;\n        exit;",
        "Rec.Reset();\n                    Rec.DeleteAll();\n                    Insert(101);\n                    Insert(102);",
    );
    assert_eq!(got, "T;E;R101;");
}

/// Not measured: main's reads.
#[test]
fn gate_a_header_trigger_that_renames_every_row_keeps_main() {
    let got = with_rows(
        "Insert(10);\n        Insert(20);",
        "Rec.Get(10);\n                    Rec.Rename(101);\n                    Rec.Get(20);\n                    Rec.Rename(102);\n                    Rec.FindFirst();",
    );
    assert_eq!(got, "T;E;R101;");
}

/// Not measured: main's reads.
#[test]
fn gate_kept_rows_of_a_view_page_keep_main() {
    let src = PAGE
        .replace(NEW_KEYS, "Insert(10);\n                    Insert(20);")
        .replace("Ws.OpenEdit();", "Ws.OpenView();");
    let got = al_testkit::text(al_testkit::run_in(&src, "C", "Go"));
    assert_eq!(got.split('|').next(), Some("T;E;R10;"));
}

/// A SetValue the client may reject reads nothing first: a value that is no Integer, and a control that declares
/// `Editable = false`.
#[test]
fn a_rejected_header_set_from_a_later_row_reads_nothing() {
    let rejected = PAGE
        .replace("Ws.Zone.SetValue('X');", "asserterror Ws.Zone.SetValue('X');")
        .replace(
            "        Log.Take();\n        asserterror",
            "        Ws.Next();\n        Log.Take();\n        asserterror",
        );
    let typed = rejected.replace("Zone: Code[10];", "Zone: Integer;");
    let read_only = rejected.replace("asserterror ", "").replace(
        "field(Zone; Zone)\n            {",
        "field(Zone; Zone)\n            {\n                Editable = false;",
    );
    for src in [typed, read_only] {
        assert!(src.contains("Ws.Next();") && src != rejected);
        let got = al_testkit::text(al_testkit::run_in(&src, "C", "Go"));
        assert!(!got.starts_with("R20;"), "no read before the SetValue: {got}");
    }
}

/// A later row than the measured places (the third of four): main's reads, nothing before the trigger.
#[test]
fn gate_a_client_on_the_third_of_four_rows_keeps_main() {
    let src = PAGE
        .replace(
            "Insert(10);\n        Insert(20);",
            "Insert(10);\n        Insert(20);\n        Insert(30);\n        Insert(40);",
        )
        .replace(
            "        Log.Take();\n        Ws.Zone",
            "        Ws.Next();\n        Ws.Next();\n        Log.Take();\n        Ws.Zone",
        );
    let got = al_testkit::text(al_testkit::run_in(&src, "C", "Go"));
    assert_eq!(got.split('|').next(), Some("T;E;R101;"));
}

/// Not measured: a page that declares `Editable = false` keeps main's reads, nothing before the trigger.
#[test]
fn gate_a_page_that_is_not_editable_keeps_main() {
    let src = PAGE
        .replace(
            "InsertAllowed = false;",
            "Editable = false;\n    InsertAllowed = false;",
        )
        .replace(
            "        Log.Take();\n        Ws.Zone",
            "        Ws.Next();\n        Log.Take();\n        Ws.Zone",
        );
    assert!(src.contains("Editable = false;\n    InsertAllowed"));
    let got = al_testkit::text(al_testkit::run_in(&src, "C", "Go"));
    assert_eq!(got.split('|').next(), Some("T;E;R101;"));
}

/// Not measured: a page OnOpenPage or the header trigger locked by `CurrPage.Editable(false)`.
#[test]
fn gate_a_page_locked_by_code_keeps_main() {
    let later = |src: &str| {
        src.replace(
            "        Log.Take();\n        Ws.Zone",
            "        Ws.Next();\n        Log.Take();\n        Ws.Zone",
        )
    };
    let at_open = later(PAGE).replace(
        "Insert(20);\n        if Rec.FindFirst() then;",
        "Insert(20);\n        if Rec.FindFirst() then;\n        CurrPage.Editable(false);",
    );
    let in_trigger = PAGE.replace(
        "Log.Add('T');",
        "Log.Add('T');\n                    CurrPage.Editable(false);",
    );
    assert!(at_open.contains("CurrPage.Editable(false)") && in_trigger.contains("CurrPage.Editable(false)"));
    for src in [
        at_open.replace("Ws.Zone.SetValue('X');", "asserterror Ws.Zone.SetValue('X');"),
        in_trigger,
    ] {
        let got = al_testkit::run_in(&src, "C", "Go");
        let got = format!("{got:?}");
        assert!(
            !got.contains("R20;T") && !got.contains("R102;R101;"),
            "main's reads: {got}"
        );
    }
}

/// Not measured: `First` before the `Next`.
#[test]
fn gate_a_header_set_after_first_and_next_keeps_main() {
    let src = PAGE.replace(
        "        Log.Take();\n        Ws.Zone",
        "        Ws.First();\n        Ws.Next();\n        Log.Take();\n        Ws.Zone",
    );
    let got = al_testkit::text(al_testkit::run_in(&src, "C", "Go"));
    assert_eq!(got.split('|').next(), Some("T;E;R101;"));
}
