//! A journal batch switch: an insert-allowed Worksheet (AutoSplitKey, DelayedInsert) whose header control's OnValidate calls
//! CurrPage.SaveRecord, sets the batch filter in filter group 2, moves Rec with Find('-') and calls CurrPage.Update(false) (the
//! General Journal shape). A batch with rows reads as the pinned refresh after a filter change; an empty batch shows the new-row
//! line, OnNewRecord and OnAfterGetCurrRecord twice (corpus master 97c29f86, pages/journal-batch-switch/
//! corpus:"LT Y17 JB Tests"/UpdWs_BatchSwitch_ToBatchWithRows UpdWs_BatchSwitch_ToBatchWithRows, corpus:"LT Y17 JB Tests"/UpdWs_BatchSwitch_ToEmptyBatch UpdWs_BatchSwitch_ToEmptyBatch).

const SRC: &str = r#"
table 51530 "JB Line"
{
    fields { field(1; "Batch Name"; Code[10]) { } field(2; "Line No."; Integer) { } field(3; "No."; Code[20]) { } }
    keys { key(PK; "Batch Name", "Line No.") { } }
}
codeunit 51531 "JB Log"
{
    SingleInstance = true;
    var E: Text;
    procedure Add(T: Text) begin E += T + ';'; end;
    procedure Take() R: Text begin R := E; E := ''; end;
}
page 51532 "JB Ws"
{
    PageType = Worksheet; SourceTable = "JB Line"; AutoSplitKey = true; DelayedInsert = true;
    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(CurrentBatch; CurrentBatch)
                {
                    trigger OnValidate()
                    begin
                        L.Add('V:start ' + Format(Rec."Line No."));
                        CurrPage.SaveRecord();
                        SetBatch();
                        CurrPage.Update(false);
                        L.Add('V:done ' + Format(Rec."Line No."));
                    end;
                }
            }
            repeater(Rows) { field("Line No."; Rec."Line No.") { } field("No."; Rec."No.") { } }
        }
    }
    var L: Codeunit "JB Log"; CurrentBatch: Code[10];
    trigger OnOpenPage() begin CurrentBatch := 'B1'; SetBatch(); end;
    trigger OnAfterGetRecord() begin L.Add('R:' + Rec."Batch Name" + '/' + Format(Rec."Line No.")); end;
    trigger OnAfterGetCurrRecord() begin L.Add('C:' + Rec."Batch Name" + '/' + Format(Rec."Line No.")); end;
    trigger OnNewRecord(BelowxRec: Boolean) begin L.Add('N:' + Rec."Batch Name" + '/' + Format(Rec."Line No.") + ' below=' + Format(BelowxRec)); end;
    local procedure SetBatch()
    begin
        Rec.FilterGroup := 2; Rec.SetRange("Batch Name", CurrentBatch); Rec.FilterGroup := 0;
        if Rec.Find('-') then;
    end;
}
codeunit 51533 C
{
    local procedure Add(B: Code[10]; N: Integer; No: Code[20])
    var Line: Record "JB Line";
    begin
        Line."Batch Name" := B; Line."Line No." := N; Line."No." := No; Line.Insert();
    end;
    local procedure Switch(Batch: Code[10]): Text
    var W: TestPage "JB Ws"; L: Codeunit "JB Log"; Line: Record "JB Line"; s: Text;
    begin
        Line.DeleteAll();
        Add('B1', 10000, 'A'); Add('B1', 20000, 'C'); Add('B1', 30000, 'E'); Add('B2', 10000, 'B'); Add('B2', 20000, 'D');
        W.OpenEdit(); W.GoToKey('B1', 20000); L.Take();
        W.CurrentBatch.SetValue(Batch);
        s := L.Take() + '|' + W."Line No.".Value() + '/' + W."No.".Value();
        s += '|' + Format(W.Next()) + '/' + W."Line No.".Value() + ':' + L.Take();
        W.Close();
        exit(s + '|' + Format(Line.Count()));
    end;
    local procedure SwitchFromEmpty(Batch: Code[10]): Text
    var W: TestPage "JB Ws"; L: Codeunit "JB Log"; Line: Record "JB Line"; s: Text;
    begin
        Line.DeleteAll();
        Add('B2', 10000, 'B');
        W.OpenEdit(); L.Take();
        W.CurrentBatch.SetValue(Batch);
        s := L.Take() + '|' + W."Line No."."Value"();
        W.Close();
        exit(s);
    end;
    procedure EmptyToEmpty(): Text begin exit(SwitchFromEmpty('B3')); end;
    procedure EmptyToRows(): Text begin exit(SwitchFromEmpty('B2')); end;
    procedure ToRows(): Text begin exit(Switch('B2')); end;
    procedure ToEmpty(): Text begin exit(Switch('B3')); end;
}
"#;

fn run(routine: &str) -> String {
    al_testkit::text(al_testkit::run_in(SRC, "C", routine))
}

#[test]
fn a_switch_to_a_batch_with_rows_reads_them_as_the_refresh_after_a_filter_change() {
    assert_eq!(
        run("ToRows"),
        "V:start 20000;V:done 10000;R:B2/10000;R:B2/20000;R:B2/10000;R:B2/10000;C:B2/10000;|10000/B\
         |Yes/20000:R:B2/20000;R:B2/20000;C:B2/20000;|5"
    );
}

#[test]
fn a_switch_to_an_empty_batch_shows_the_new_row_line() {
    assert_eq!(
        run("ToEmpty"),
        "V:start 20000;V:done 20000;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;|0/|No/0:|5"
    );
}

/// From the untouched new-row line of an empty batch to another empty batch: the page shows the new-row line of the new batch,
/// OnNewRecord and OnAfterGetCurrRecord twice with the batch of the new filter (measured by corpus pull request 1282,
/// corpus:"LT EE Batch Switch Tests" JournalWs_EmptyToEmpty_ThenAction `V:start;V:done;N:T1/B/L2;C:B/L2;
/// N:T1/B/L2;C:B/L2;`, current `T1/B/L2/0`; al-runner issue 6924). The probe does not log BelowxRec: `below=Yes` is what the
/// pinned switch from a stored row gives (corpus:"LT Y17 JB Tests"/UpdWs_BatchSwitch_ToEmptyBatch).
#[test]
fn a_switch_from_the_new_row_line_of_an_empty_batch_to_another_empty_batch_shows_the_new_row_line_of_that_batch() {
    assert_eq!(
        run("EmptyToEmpty"),
        "V:start 0;V:done 0;N:B3/0 below=Yes;C:B3/0;N:B3/0 below=Yes;C:B3/0;|0"
    );
}

#[test]
fn a_switch_from_the_new_row_line_of_an_empty_batch_to_a_batch_with_rows_still_reads_them() {
    assert_eq!(
        run("EmptyToRows"),
        "V:start 0;V:done 10000;R:B2/10000;R:B2/10000;C:B2/10000;|10000"
    );
}
