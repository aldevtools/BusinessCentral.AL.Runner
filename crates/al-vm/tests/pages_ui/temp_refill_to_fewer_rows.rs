//! An action refills a temporary Worksheet of 3 or 25 rows with two rows and leaves Rec on the first (al-runner issue 6029, the
//! reporter's repro green on real BC: a First/Next walk lists only `R1 R2`). With OnAfterGetCurrRecord the reads are pinned
//! (corpus testpage/RmTempRefill.al:616 TD_RefillFewer_WithCurrRecord_3To2): Rec's row, each row of the view
//! once, then the first row twice and OnAfterGetCurrRecord. Without that trigger the client ends with the first row again
//! (:707). Rec left on another row, and a refill to more rows than a window, are refused.

const PAGE: &str = r#"
page 51495 "TF Ws"
{
    PageType = Worksheet; SourceTable = "TF Row"; SourceTableTemporary = true;
    InsertAllowed = false; ModifyAllowed = false; DeleteAllowed = false;
    layout { area(Content) { repeater(Rows) { Editable = false; field(Name; Rec.Name) { } } } }
    actions
    {
        area(Processing)
        {
            action(Refill) { trigger OnAction() begin Fill(1, 2); end; }
            action(RefillOnLast) { trigger OnAction() begin Fill(1, 2); Rec.FindLast(); end; }
            action(RefillMany) { trigger OnAction() begin Fill(101, 22); end; }
        }
    }
    trigger OnOpenPage() begin Fill(1, RowsAtOpen); end;
    trigger OnAfterGetRecord() begin L.Add('R:' + Rec.Name); end;
    CURRENT
    var L: Codeunit "TF Log"; RowsAtOpen: Integer;
    procedure SetRows(N: Integer) begin RowsAtOpen := N; end;
    local procedure Fill(From: Integer; N: Integer) var I: Integer;
    begin
        Rec.Reset(); Rec.DeleteAll();
        for I := From to From + N - 1 do begin Rec.Init(); Rec."Entry No." := I; Rec.Name := StrSubstNo('R%1', I); Rec.Insert(); end;
        if Rec.FindFirst() then;
    end;
}
table 51494 "TF Row" { fields { field(1; "Entry No."; Integer) { } field(2; Name; Text[50]) { } } keys { key(PK; "Entry No.") { } } }
codeunit 51496 "TF Log"
{
    SingleInstance = true;
    var E: Text;
    procedure Add(T: Text) begin E += T + ';'; end;
    procedure Take() R: Text begin R := E; E := ''; end;
}
codeunit 51497 C
{
    procedure Run(N: Integer; Which: Integer): Text
    var Ws: TestPage "TF Ws"; P: Page "TF Ws"; L: Codeunit "TF Log"; s: Text; Rows: Text;
    begin
        Ws.Trap(); P.SetRows(N); P.Run();
        Ws.First();
        L.Take();
        case Which of
            0: Ws.Refill.Invoke();
            1: Ws.RefillOnLast.Invoke();
            2: Ws.RefillMany.Invoke();
        end;
        s := L.Take() + '|' + Ws.Name.Value() + '|';
        if Ws.First() then repeat Rows += Ws.Name.Value() + ' '; until not Ws.Next();
        Ws.Close();
        exit(s + Rows);
    end;
    procedure Three(): Text begin exit(Run(3, 0)); end;
    procedure TwentyFive(): Text begin exit(Run(25, 0)); end;
    procedure OnLast(): Text begin exit(Run(3, 1)); end;
    procedure Many(): Text begin exit(Run(25, 2)); end;
}
"#;

fn src(current: bool) -> String {
    PAGE.replace(
        "CURRENT",
        if current {
            "trigger OnAfterGetCurrRecord() begin L.Add('C:' + Rec.Name); end;"
        } else {
            ""
        },
    )
}

fn run(current: bool, routine: &str) -> Result<al_builtins::value::Value, al_builtins::native::Signal> {
    al_testkit::run_in(&src(current), "C", routine)
}

#[test]
fn with_on_after_get_curr_record_the_client_lists_only_the_two_rows() {
    assert_eq!(
        al_testkit::text(run(true, "Three")),
        "R:R1;R:R1;R:R1;R:R2;R:R1;R:R1;C:R1;|R1|R1 R2 "
    );
    assert_eq!(
        al_testkit::text(run(true, "TwentyFive")),
        "R:R1;R:R1;R:R1;R:R2;R:R1;R:R1;C:R1;|R1|R1 R2 "
    );
}

#[test]
fn without_it_the_client_reads_rec_row_each_row_and_rec_row_again() {
    // corpus testpage/RmTempRefill.al:707 TD_RefillFewer_NoCurrRecord_3To2, after `First`.
    for routine in ["Three", "TwentyFive"] {
        assert_eq!(
            al_testkit::text(run(false, routine)),
            "R:R1;R:R1;R:R1;R:R2;R:R1;|R1|R1 R2 "
        );
    }
}

#[test]
fn rec_left_on_another_row_or_more_rows_than_a_window_are_refused() {
    for current in [true, false] {
        for routine in ["OnLast", "Many"] {
            let r = run(current, routine);
            assert!(
                matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
                "{routine} current={current}: {r:?}"
            );
        }
    }
}

#[test]
fn four_to_nineteen_new_rows_are_read_as_two_are() {
    // corpus-pr3122:"LT RM Refill Tests" TD_RefillShrink_NoCurrRecord_*; the walk runs no trigger.
    for (held, to) in [(5, 4), (10, 4), (10, 9), (25, 4), (25, 10), (25, 19)] {
        let src = src(false).replace(
            "action(RefillMany)",
            &format!("action(RefillTo) {{ trigger OnAction() begin Fill(1, {to}); end; }}\n            action(RefillMany)"),
        ).replace(
            "s := L.Take() + '|'",
            "if Which = 3 then Ws.RefillTo.Invoke();\n        s := L.Take() + '|'",
        ).replace(
            "procedure Three(): Text",
            &format!("procedure Shrink(): Text begin exit(Run({held}, 3)); end;\n    procedure Three(): Text"),
        ).replace("Ws.Close();", "Rows += '|' + L.Take();\n        Ws.Close();");
        let each: String = (2..=to).map(|i| format!("R:R{i};")).collect();
        let rows: String = (1..=to).map(|i| format!("R{i} ")).collect();
        assert_eq!(
            al_testkit::text(al_testkit::run_in(&src, "C", "Shrink")),
            format!("R:R1;R:R1;R:R1;{each}R:R1;|R1|{rows}|"),
            "{held} to {to}"
        );
    }
}

#[test]
fn four_new_rows_after_current_page_update_or_save_record_are_refused() {
    // Not measured: the actions of corpus pull request 3122 only refill.
    for call in [
        "CurrPage.Update(false);",
        "CurrPage.Update();",
        "CurrPage.SaveRecord();",
    ] {
        let src = src(false).replace(
            "action(Refill) { trigger OnAction() begin Fill(1, 2); end; }",
            &format!("action(Refill) {{ trigger OnAction() begin Fill(1, 4); {call} end; }}"),
        );
        assert!(src.contains(call));
        let r = al_testkit::run_in(&src, "C", "TwentyFive");
        assert!(
            matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
            "{call}: {r:?}"
        );
    }
}

/// Not measured past three rows: corpus pull request 3122 deletes every row and inserts the new ones with the same values,
/// and runs the page by its variable's `Run` alone.
#[test]
fn four_new_rows_from_another_change_or_run_form_are_refused() {
    let base = src(false).replace(
        "action(Refill) { trigger OnAction() begin Fill(1, 2); end; }",
        "action(Refill) { trigger OnAction() begin Fill(1, 4); end; }",
    );
    let fill = "Fill(1, 4); end; }";
    for (what, from, to) in [
        (
            "tail delete",
            fill,
            r#"Rec.SetFilter("Entry No.", '>4'); Rec.DeleteAll(); Rec.Reset(); if Rec.FindFirst() then; end; }"#,
        ),
        (
            "tail delete and Modify",
            fill,
            r#"Rec.SetFilter("Entry No.", '>4'); Rec.DeleteAll(); Rec.Reset(); if Rec.FindSet() then repeat Rec.Modify(); until Rec.Next() = 0; if Rec.FindFirst() then; end; }"#,
        ),
        (
            "tail delete and ModifyAll",
            fill,
            r#"Rec.SetFilter("Entry No.", '>4'); Rec.DeleteAll(); Rec.Reset(); Rec.ModifyAll(Name, 'x'); Rec.ModifyAll(Name, 'y'); if Rec.FindFirst() then; end; }"#,
        ),
        ("delete, insert and Modify", fill, "Fill(1, 4); Rec.Modify(); end; }"),
        ("new values", fill, "Fill(1, 4); Rec.Name := 'X'; Rec.Modify(); end; }"),
        (
            "SetRecord",
            "P.SetRows(N); P.Run();",
            "P.SetRows(N); P.SetRecord(Seed); P.Run();",
        ),
        (
            "SetTableView",
            "P.SetRows(N); P.Run();",
            "P.SetRows(N); P.SetTableView(Seed); P.Run();",
        ),
    ] {
        let src = base.replace(from, to).replace(
            "s: Text; Rows: Text;",
            r#"s: Text; Rows: Text; Seed: Record "TF Row" temporary;"#,
        );
        assert_ne!(src, base);
        let r = al_testkit::run_in(&src, "C", "TwentyFive");
        assert!(
            matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
            "{what}: {r:?}"
        );
    }
}
