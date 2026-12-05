//! The probe's logging cards (corpus pages/parts/PartRefillCurrRec.al, pages 91149-91153; al-runner issue 10260): what the
//! part's filter groups 4 and 0 hold at each refill, after the open of a card with OnAfterGetCurrRecord, after a refill from
//! the host field's OnValidate, and after a move (`pages::part_kept_view`).

use al_testkit::{run_in, text};

const SRC: &str = r#"
table 69980 "PG PRC Host"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[20]) { } field(2; Description; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 69981 "PG PRC Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Item No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; "Show Line"; Boolean) { }
        field(4; "Show Component Line"; Boolean) { }
        field(5; "Hide Line by Filter"; Boolean) { }
    }
    keys { key(PK; "Item No.", "Line No.") { Clustered = true; } }
}
page 69982 "PG PRC Log Lines"
{
    PageType = ListPart;
    SourceTable = "PG PRC Row";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Item No."; Rec."Item No.") { ApplicationArea = All; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }
    procedure Refill(PGPRCHost: Record "PG PRC Host")
    var
        PGPRCLog: Codeunit "PG PRC Log";
    begin
        PGPRCLog.Add('RF(' + PGPRCHost."No." + ')' + LinkFilters());
        Rec.Reset();
        PGPRCLog.Add('reset' + LinkFilters());
        Rec.SetRange("Item No.", PGPRCHost."No.");
        Rec.DeleteAll();
        Rec.Init();
        Rec."Item No." := PGPRCHost."No.";
        Rec."Line No." := 10000;
        Rec."Show Line" := true;
        Rec."Show Component Line" := true;
        Rec."Hide Line by Filter" := false;
        Rec.Insert();
        Rec.SetRange("Show Line", true);
        Rec.SetRange("Show Component Line", true);
        Rec.SetRange("Hide Line by Filter", false);
        PGPRCLog.Add('n=' + Format(Rec.Count()));
        CurrPage.Update(false);
    end;
    local procedure LinkFilters(): Text
    var
        Group4: Text;
        Group0: Text;
    begin
        Rec.FilterGroup(4);
        Group4 := Rec.GetFilter("Item No.");
        Rec.FilterGroup(0);
        Group0 := Rec.GetFilter("Item No.");
        exit('[g4=' + Group4 + ',g0=' + Group0 + ']');
    end;
}
page 69983 "PG PRC Log Card"
{
    PageType = Card;
    SourceTable = "PG PRC Host";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = Documents;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(RequiredQty; RequiredQty)
                {
                    ApplicationArea = All;
                    Caption = 'Required Quantity';
                    trigger OnValidate()
                    var
                        PGPRCLog: Codeunit "PG PRC Log";
                    begin
                        PGPRCLog.Add('VAL(' + Rec."No." + ')');
                        CurrPage.Lines.Page.Refill(Rec);
                    end;
                }
            }
            part(Lines; "PG PRC Log Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."),
                              "Show Line" = const(true),
                              "Show Component Line" = const(true);
            }
        }
    }
    trigger OnAfterGetRecord()
    var
        PGPRCLog: Codeunit "PG PRC Log";
    begin
        PGPRCLog.Add('AGR(' + Rec."No." + ')');
        if Rec."No." <> RefilledItemNo then begin
            RefilledItemNo := Rec."No.";
            CurrPage.Lines.Page.Refill(Rec);
        end;
    end;
    trigger OnAfterGetCurrRecord()
    var
        PGPRCLog: Codeunit "PG PRC Log";
    begin
        PGPRCLog.Add('AGCR(' + Rec."No." + ')');
    end;
    var
        RefilledItemNo: Code[20];
        RequiredQty: Decimal;
}
codeunit 69984 "PG PRC Log"
{
    SingleInstance = true;
    var
        Entries: Text;
    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;
    procedure Take(): Text
    var
        Taken: Text;
    begin
        Taken := Entries;
        Entries := '';
        exit(Taken);
    end;
}
page 69985 "PG PRC Log Plain Card"
{
    PageType = Card;
    SourceTable = "PG PRC Host";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = Documents;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(RequiredQty; RequiredQty)
                {
                    ApplicationArea = All;
                    Caption = 'Required Quantity';
                    trigger OnValidate()
                    var
                        PGPRCLog: Codeunit "PG PRC Log";
                    begin
                        PGPRCLog.Add('VAL(' + Rec."No." + ')');
                        CurrPage.Lines.Page.Refill(Rec);
                    end;
                }
            }
            part(Lines; "PG PRC Log Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."),
                              "Show Line" = const(true),
                              "Show Component Line" = const(true);
            }
        }
    }
    trigger OnAfterGetRecord()
    var
        PGPRCLog: Codeunit "PG PRC Log";
    begin
        PGPRCLog.Add('AGR(' + Rec."No." + ')');
        if Rec."No." <> RefilledItemNo then begin
            RefilledItemNo := Rec."No.";
            CurrPage.Lines.Page.Refill(Rec);
        end;
    end;
    var
        RefilledItemNo: Code[20];
        RequiredQty: Decimal;
}
codeunit 69986 C
{
    var
        PGPRCLog: Codeunit "PG PRC Log";

    // PartRefillCurrRec.al GoToRecord_LogCard_RefillOnI1_LogsKeptView.
    procedure LogCardRefill(): Text
    var
        P: TestPage "PG PRC Log Card";
        Seen: Text;
    begin
        OpenLogCard(P);
        Seen := 'open:' + PGPRCLog.Take();
        P.RequiredQty.SetValue(5);
        Seen += '|set:' + PGPRCLog.Take();
        P.GoToRecord(Host('I2'));
        Seen += '|goto:' + PGPRCLog.Take();
        exit(Seen + '|first=' + FirstOfLog(P) + ':' + PGPRCLog.Take());
    end;

    // PartRefillCurrRec.al GoToRecord_LogCard_NoRefillOnI1_LogsOpenView.
    procedure LogCardNoRefill(): Text
    var
        P: TestPage "PG PRC Log Card";
        Seen: Text;
    begin
        OpenLogCard(P);
        Seen := 'open:' + PGPRCLog.Take();
        P.GoToRecord(Host('I2'));
        Seen += '|goto:' + PGPRCLog.Take();
        exit(Seen + '|first=' + FirstOfLog(P) + ':' + PGPRCLog.Take());
    end;

    // PartRefillCurrRec.al GoToRecord_LogPlainCard_RefillOnI1_LogsLastRefill.
    procedure PlainCardRefill(): Text
    var
        P: TestPage "PG PRC Log Plain Card";
        Seen: Text;
    begin
        OpenLogPlainCard(P);
        Seen := 'open:' + PGPRCLog.Take();
        P.RequiredQty.SetValue(5);
        Seen += '|set:' + PGPRCLog.Take();
        P.GoToRecord(Host('I2'));
        Seen += '|goto:' + PGPRCLog.Take();
        exit(Seen + '|first=' + FirstOfLogPlain(P) + ':' + PGPRCLog.Take());
    end;

    // GoToRecord_LogCard_NoRefillOnI1_ThenSetOnI2_LogsOpenView (corpus PR 1953).
    procedure LogCardNoRefillThenSetOnI2(): Text
    var
        P: TestPage "PG PRC Log Card";
        Seen: Text;
    begin
        OpenLogCard(P);
        Seen := 'open:' + PGPRCLog.Take();
        P.GoToRecord(Host('I2'));
        Seen += '|goto:' + PGPRCLog.Take();
        P.RequiredQty.SetValue(5);
        Seen += '|set:' + PGPRCLog.Take();
        exit(Seen + '|first=' + FirstOfLog(P) + ':' + PGPRCLog.Take());
    end;

    // SetTwice_LogPlainCard_RefillOnI1_LogsSecondRefill (corpus PR 1953).
    procedure PlainCardSetTwice(): Text
    var
        P: TestPage "PG PRC Log Plain Card";
        Seen: Text;
    begin
        OpenLogPlainCard(P);
        Seen := 'open:' + PGPRCLog.Take();
        P.RequiredQty.SetValue(5);
        Seen += '|set:' + PGPRCLog.Take();
        P.RequiredQty.SetValue(6);
        Seen += '|set2:' + PGPRCLog.Take();
        exit(Seen + '|first=' + FirstOfLogPlain(P) + ':' + PGPRCLog.Take());
    end;

    // OpenEdit_LogCard_SetOnI1_LogsOpenView (corpus PR 1953).
    procedure LogCardOpenEdit(): Text
    var
        P: TestPage "PG PRC Log Card";
        H: Record "PG PRC Host";
        Seen: Text;
    begin
        H."No." := 'I1';
        H.Insert();
        H."No." := 'I2';
        H.Insert();
        P.OpenEdit();
        Seen := 'open:' + P."No.".Value() + ':' + PGPRCLog.Take();
        P.RequiredQty.SetValue(5);
        Seen += '|set:' + PGPRCLog.Take();
        exit(Seen + '|first=' + FirstOfLog(P) + ':' + PGPRCLog.Take());
    end;

    // SetTwice_LogPlainCard_PartSameValueFirst_LogsSecondRefill (corpus PR 1953).
    procedure PlainCardSameValueSetTwice(): Text
    var
        P: TestPage "PG PRC Log Plain Card";
        Seen: Text;
    begin
        OpenLogPlainCard(P);
        Seen := 'open:' + PGPRCLog.Take();
        P.Lines."Line No.".SetValue(10000);
        Seen += '|same:' + PGPRCLog.Take();
        P.RequiredQty.SetValue(5);
        Seen += '|set:' + PGPRCLog.Take();
        P.RequiredQty.SetValue(6);
        Seen += '|set2:' + PGPRCLog.Take();
        exit(Seen + '|first=' + FirstOfLogPlain(P) + ':' + PGPRCLog.Take());
    end;

    // GoToRecord_LogCard_PartSameValueFirst_RefillOnI1_LogsKeptView (corpus PR 1953).
    procedure LogCardSameValueRefill(): Text
    var
        P: TestPage "PG PRC Log Card";
        Seen: Text;
    begin
        OpenLogCard(P);
        Seen := 'open:' + PGPRCLog.Take();
        P.Lines."Line No.".SetValue(10000);
        Seen += '|same:' + PGPRCLog.Take();
        P.RequiredQty.SetValue(5);
        Seen += '|set:' + PGPRCLog.Take();
        P.GoToRecord(Host('I2'));
        Seen += '|goto:' + PGPRCLog.Take();
        exit(Seen + '|first=' + FirstOfLog(P) + ':' + PGPRCLog.Take());
    end;

    // Not measured: another key typed into the part's link field before the field's first refill.
    procedure PlainCardOtherKeySetTwice(): Text
    var
        P: TestPage "PG PRC Log Plain Card";
        Seen: Text;
    begin
        OpenLogPlainCard(P);
        Seen := 'open:' + PGPRCLog.Take();
        P.Lines."Item No.".SetValue('I2');
        Seen += '|other:' + PGPRCLog.Take();
        P.RequiredQty.SetValue(5);
        Seen += '|set:' + PGPRCLog.Take();
        P.RequiredQty.SetValue(6);
        Seen += '|set2:' + PGPRCLog.Take();
        exit(Seen);
    end;

    // Not measured: the part filtered by the test before the field's first refill, then the field set three times.
    procedure PlainCardFilteredSetThrice(): Text
    var
        P: TestPage "PG PRC Log Plain Card";
        Seen: Text;
    begin
        OpenLogPlainCard(P);
        Seen := 'open:' + PGPRCLog.Take();
        P.Lines.Filter.SetFilter("Line No.", '10000');
        P.RequiredQty.SetValue(5);
        Seen += '|set:' + PGPRCLog.Take();
        P.RequiredQty.SetValue(6);
        Seen += '|set2:' + PGPRCLog.Take();
        P.RequiredQty.SetValue(7);
        Seen += '|set3:' + PGPRCLog.Take();
        exit(Seen);
    end;

    local procedure OpenLogCard(var P: TestPage "PG PRC Log Card")
    var
        H: Record "PG PRC Host";
        CardPage: Page "PG PRC Log Card";
    begin
        ViewOnI1(H);
        CardPage.SetTableView(H);
        CardPage.SetRecord(H);
        P.Trap();
        CardPage.Run();
    end;

    local procedure OpenLogPlainCard(var P: TestPage "PG PRC Log Plain Card")
    var
        H: Record "PG PRC Host";
        CardPage: Page "PG PRC Log Plain Card";
    begin
        ViewOnI1(H);
        CardPage.SetTableView(H);
        CardPage.SetRecord(H);
        P.Trap();
        CardPage.Run();
    end;

    local procedure ViewOnI1(var H: Record "PG PRC Host")
    begin
        H."No." := 'I1';
        H.Insert();
        H."No." := 'I2';
        H.Insert();
        H.SetFilter("No.", 'I1|I2');
        H.FindFirst();
    end;

    local procedure FirstOfLog(var P: TestPage "PG PRC Log Card"): Text
    begin
        if not P.Lines.First() then
            exit('no row');
        exit(P.Lines."Item No.".Value());
    end;

    local procedure FirstOfLogPlain(var P: TestPage "PG PRC Log Plain Card"): Text
    begin
        if not P.Lines.First() then
            exit('no row');
        exit(P.Lines."Item No.".Value());
    end;

    local procedure Host(No: Code[20]) H: Record "PG PRC Host"
    begin
        H.Get(No);
    end;
}
"#;

/// The logs BC wrote at the open of each logging card (`GoToRecord_LogCard_RefillOnI1_LogsKeptView`,
/// `GoToRecord_LogPlainCard_RefillOnI1_LogsLastRefill`).
const OPEN_CURR: &str = "open:AGR(I1);RF(I1)[g4=,g0=];reset[g4=,g0=];n=1;AGCR(I1);";
const OPEN_PLAIN: &str = "open:AGR(I1);RF(I1)[g4=,g0=];reset[g4=,g0=];n=1;";

/// PartRefillCurrRec.al GoToRecord_LogCard_RefillOnI1_LogsKeptView: after the open of the card with OnAfterGetCurrRecord the
/// part holds no group-0 filter (`set:...[g4=I1,g0=]`), after the refill from the field the link is back (`RF(I2)[g4=I1,...`),
/// and after the move the kept view hides I2's row.
#[test]
fn the_logging_card_logs_the_opened_view_and_the_link_again() {
    assert_eq!(
        text(run_in(SRC, "C", "LogCardRefill")),
        format!(
            "{OPEN_CURR}|set:VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;|goto:AGR(I1);AGCR(I1);AGR(I2);\
             RF(I2)[g4=I1,g0=I1];reset[g4=,g0=];n=1;AGCR(I2);|first=no row:"
        )
    );
}

/// PartRefillCurrRec.al GoToRecord_LogCard_NoRefillOnI1_LogsOpenView: the move's refill reads no group-0 filter.
#[test]
fn the_logging_card_without_a_refill_logs_the_opened_view_at_the_move() {
    assert_eq!(
        text(run_in(SRC, "C", "LogCardNoRefill")),
        format!("{OPEN_CURR}|goto:AGR(I1);AGCR(I1);AGR(I2);RF(I2)[g4=I1,g0=];reset[g4=,g0=];n=1;AGCR(I2);|first=I2:")
    );
}

/// PartRefillCurrRec.al GoToRecord_LogPlainCard_RefillOnI1_LogsLastRefill: the card without OnAfterGetCurrRecord keeps the
/// refill's filters at the open, and the link is back after the refill from the field.
#[test]
fn the_plain_logging_card_logs_the_link_again() {
    assert_eq!(
        text(run_in(SRC, "C", "PlainCardRefill")),
        format!(
            "{OPEN_PLAIN}|set:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;|goto:AGR(I1);AGR(I2);\
             RF(I2)[g4=I1,g0=I1];reset[g4=,g0=];n=1;|first=I2:"
        )
    );
}

/// GoToRecord_LogCard_NoRefillOnI1_ThenSetOnI2_LogsOpenView: after GoToRecord(I2) the card with OnAfterGetCurrRecord sets the part
/// back to the view it opened with, though no Update kept one (`set:VAL(I2);RF(I2)[g4=I2,g0=]`).
#[test]
fn the_logging_card_sets_the_opened_view_back_at_a_move_without_a_keep() {
    assert_eq!(
        text(run_in(SRC, "C", "LogCardNoRefillThenSetOnI2")),
        format!(
            "{OPEN_CURR}|goto:AGR(I1);AGCR(I1);AGR(I2);RF(I2)[g4=I1,g0=];reset[g4=,g0=];n=1;AGCR(I2);\
             |set:VAL(I2);RF(I2)[g4=I2,g0=];reset[g4=,g0=];n=1;|first=I2:"
        )
    );
}

/// SetTwice_LogPlainCard_RefillOnI1_LogsSecondRefill: the link is back right after the first refill from the field, before any
/// move (`set2:VAL(I1);RF(I1)[g4=I1,g0=I1]`).
#[test]
fn the_plain_logging_card_reads_the_link_at_the_second_refill() {
    assert_eq!(
        text(run_in(SRC, "C", "PlainCardSetTwice")),
        format!(
            "{OPEN_PLAIN}|set:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;\
             |set2:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;|first=I1:"
        )
    );
}

/// OpenEdit_LogCard_SetOnI1_LogsOpenView: the opened view comes back at the open by OpenEdit too.
#[test]
fn the_logging_card_opened_by_open_edit_logs_the_opened_view() {
    assert_eq!(
        text(run_in(SRC, "C", "LogCardOpenEdit")),
        "open:I1:AGR(I1);RF(I1)[g4=,g0=];reset[g4=,g0=];n=1;AGCR(I1);|set:VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;|first=I1:"
    );
}

/// SetTwice_LogPlainCard_PartWriteFirst_LogsSecondRefill and _PartSameValueFirst_: a value typed into the part before the
/// field's first refill changes nothing, the link is back at the second refill.
#[test]
fn a_part_write_before_the_first_refill_still_gets_the_link_again() {
    assert_eq!(
        text(run_in(SRC, "C", "PlainCardSameValueSetTwice")),
        format!(
            "{OPEN_PLAIN}|same:|set:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;\
             |set2:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;|first=I1:"
        )
    );
}

/// GoToRecord_LogCard_PartWriteFirst_RefillOnI1_LogsKeptView and _PartSameValueFirst_: the same log as without the write, and no
/// row after the move.
#[test]
fn a_part_write_before_the_first_refill_still_shows_no_row_after_the_move() {
    assert_eq!(
        text(run_in(SRC, "C", "LogCardSameValueRefill")),
        format!(
            "{OPEN_CURR}|same:|set:VAL(I1);RF(I1)[g4=I1,g0=];reset[g4=,g0=];n=1;|goto:AGR(I1);AGCR(I1);AGR(I2);\
             RF(I2)[g4=I1,g0=I1];reset[g4=,g0=];n=1;AGCR(I2);|first=no row:"
        )
    );
}

/// Not measured: another key typed into the part's link field before the field's first refill (the cells type only the host
/// row key, SetTwice_LogPlainCard_PartLinkValueFirst_LogsSecondRefill) is refused, as on main: the part's save of the row
/// whose key changed is not pinned.
#[test]
fn another_key_in_the_part_link_field_before_the_first_refill_is_refused() {
    let r = run_in(SRC, "C", "PlainCardOtherKeySetTwice");
    assert!(
        matches!(&r, Err(al_builtins::native::Signal::Unsupported(m)) if m.contains("a page saves a changed row that is no longer stored")),
        "{r:?}"
    );
}

/// Not measured: a part the test filtered before the field's first refill keeps main's path at every later refill, though
/// each refill's Update keeps a view (review round 1: the gate read "untouched since the last keep").
#[test]
fn a_part_filtered_before_the_first_refill_keeps_mains_link() {
    assert_eq!(
        text(run_in(SRC, "C", "PlainCardFilteredSetThrice")),
        "open:AGR(I1);RF(I1)[g4=,g0=];reset[g4=,g0=];n=1;|set:VAL(I1);RF(I1)[g4=I1,g0=I1];reset[g4=,g0=];n=1;\
         |set2:VAL(I1);RF(I1)[g4=,g0=I1];reset[g4=,g0=];n=1;|set3:VAL(I1);RF(I1)[g4=,g0=I1];reset[g4=,g0=];n=1;"
    );
}
