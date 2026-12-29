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
