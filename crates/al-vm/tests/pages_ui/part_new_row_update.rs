//! `CurrPage.Update` of a control's OnValidate on a part's new row (src/pages/part_new_row_update.rs), one test per rule. The
//! expected log of a measured shape is Business Central's (assumption `new-part-row-update`, corpus pull request 2724: the
//! cell named at each test, measured on 28.5). A gate test holds main's answer for a shape that keeps it.
//! The log: New, the Item SetValue, the row shown, the Qty SetValue, the row shown, Close, the stored rows.

use al_builtins::native::Signal;
use al_builtins::value::Value;
use al_testkit::{run_in, text};

const SRC: &str = r#"
table 51600 "NR Head" { fields { field(1; "No."; Code[20]) { } field(2; Total; Integer) { } } keys { key(PK; "No.") { } } }
table 51601 "NR Line"
{
    fields { field(1; "Doc No."; Code[20]) { } field(2; "Line No."; Integer) { } field(3; Item; Code[10]) { } field(4; Qty; Integer) { } }
    keys { key(PK; "Doc No.", "Line No.") { } }
    trigger OnInsert() var Log: Codeunit "NR Log"; begin Log.Add('T.INS(' + Format("Line No.") + ' ' + Item + ' q=' + Format(Qty) + ')'); end;
    trigger OnModify() var Log: Codeunit "NR Log"; begin Log.Add('T.MOD(' + Format("Line No.") + ' ' + Item + ' q=' + Format(Qty) + ')'); end;
}
codeunit 51602 "NR Log"
{
    SingleInstance = true;
    var Lines: List of [Text]; SaveArg: Boolean; Flags: Text;
    procedure Setup(NewSaveArg: Boolean; NewFlags: Text) begin Clear(Lines); SaveArg := NewSaveArg; Flags := NewFlags; end;
    procedure Add(Line: Text) begin Lines.Add(Line); end;
    procedure Take() Result: Text
    var Line: Text;
    begin
        foreach Line in Lines do begin
            if Result <> '' then Result += ' ';
            Result += Line;
        end;
        Clear(Lines);
    end;
    procedure Save(): Boolean begin exit(SaveArg); end;
    procedure Is(Name: Text): Boolean begin exit(StrPos(Flags, Name) > 0); end;
}
page 51603 "NR Lines"
{
    PageType = ListPart; SourceTable = "NR Line"; AutoSplitKey = true; DelayedInsert = true;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineNoF; Rec."Line No.") { }
                field(ItemF; Rec.Item)
                {
                    trigger OnValidate()
                    var Head: Record "NR Head";
                    begin
                        Log.Add('L.V(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' x=' + xRec.Item + ')');
                        if Log.Is('HOST') then begin Head.Get('H1'); Head.Total += 1; Head.Modify(false); end;
                        CurrPage.Update(Log.Save());
                        Log.Add('L.V.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
                    end;
                }
                field(QtyF; Rec.Qty)
                {
                    trigger OnValidate() begin Log.Add('L.Q(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')'); end;
                }
            }
        }
    }
    var Log: Codeunit "NR Log";
    trigger OnAfterGetRecord() begin Log.Add('L.AGR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ' x=' + Format(xRec."Line No.") + ')'); end;
    @AGCR@
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin Log.Add('L.INSR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')'); exit(not Log.Is('DENY')); end;
    trigger OnModifyRecord(): Boolean begin Log.Add('L.MODR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')'); end;
}
page 51604 "NR Other"
{
    PageType = ListPart; SourceTable = "NR Line";
    layout { area(Content) { repeater(Rows) { field(LineNoF; Rec."Line No.") { } field(ItemF; Rec.Item) { } } } }
    var Log: Codeunit "NR Log";
    trigger OnAfterGetRecord() begin Log.Add('O.AGR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ' x=' + Format(xRec."Line No.") + ')'); end;
    @OTHER_TRIGGER@
}
page 51605 "NR Box"
{
    PageType = CardPart; SourceTable = "NR Head";
    layout { area(Content) { field(TotalF; Rec.Total) { } } }
    var Log: Codeunit "NR Log";
    trigger OnAfterGetRecord() begin Log.Add('B.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')'); end;
    trigger OnAfterGetCurrRecord() begin Log.Add('B.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')'); end;
}
page 51606 "NR Host"
{
    PageType = @HOST@; SourceTable = "NR Head";
    layout
    {
        area(Content)
        {
            @GROUP@ { field(NoF; Rec."No.") { } field(TotalF; Rec.Total) { } }
            part(Lines; "NR Lines") { SubPageLink = "Doc No." = field("No."); @BOTH@ }
            @PARTS@
        }
    }
    var Log: Codeunit "NR Log";
    trigger OnAfterGetRecord() begin Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')'); end;
    trigger OnAfterGetCurrRecord() begin Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')'); end;
}
codeunit 51607 "NR Test"
{
    procedure Run(): Text
    var Head: Record "NR Head"; Line: Record "NR Line"; Log: Codeunit "NR Log"; Host: TestPage "NR Host"; R: Text; i: Integer;
    begin
        for i := 1 to @BEFORE@ do begin Head."No." := 'A' + Format(i); Head.Total := 1; Head.Insert(false); end;
        for i := 1 to @HEADS@ do begin Head."No." := 'H' + Format(i); Head.Total := 1; Head.Insert(false); end;
        for i := 1 to @ROWS@ do begin
            Line."Doc No." := 'H1'; Line."Line No." := i * 10000; Line.Item := 'R' + Format(i); Line.Qty := i; Line.Insert(false);
        end;
        Log.Setup(@SAVE@, '@FLAGS@');
        Host.OpenEdit();
        Host.GoToKey('H1');
        @STAND@
        Log.Take();
        Host.Lines.New(); R := Log.Take();
        Host.Lines.ItemF.SetValue('NEW'); R += '|' + Log.Take();
        R += '|' + Shown(Host) + Log.Take();
        Host.Lines.QtyF.SetValue(7); R += '|' + Log.Take();
        R += '|' + Shown(Host) + Log.Take();
        Host.Close(); R += '|' + Log.Take();
        R += '|rows';
        if Line.FindSet() then
            repeat R += ' ' + Format(Line."Line No.") + ':' + Line.Item + ':' + Format(Line.Qty); until Line.Next() = 0;
        Head.FindSet();
        repeat R += ' ' + Head."No." + ':t=' + Format(Head.Total); until Head.Next() = 0;
        exit(R);
    end;

    local procedure Shown(var Host: TestPage "NR Host"): Text
    begin
        exit('line=' + Host.Lines.LineNoF.Value() + ' item=' + Host.Lines.ItemF.Value() + ' qty=' + Host.Lines.QtyF.Value());
    end;
}
"#;

const AGCR: &str = r#"trigger OnAfterGetCurrRecord() begin Log.Add('L.AGCR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ' x=' + Format(xRec."Line No.") + ')'); end;"#;
const OTHER_FIND: &str = r#"trigger OnFindRecord(Which: Text): Boolean var Found: Boolean; begin Found := Rec.Find(Which); Log.Add('O.FIND(' + Which + ' ' + Format(Found, 0, 9) + ' ' + Format(Rec."Line No.") + ')'); exit(Found); end;"#;

/// One page set and one run of it.
struct Cell {
    host: &'static str,
    /// `H1` and the rows after it in key order.
    host_rows: u8,
    /// Rows before `H1` in key order: the host stands on a later row.
    host_before: u8,
    /// Stored rows of the part.
    part_rows: u8,
    both: bool,
    /// The part has OnAfterGetCurrRecord.
    agcr: bool,
    /// A second part (and a FactBox); its OnAfterGetCurrRecord or OnFindRecord.
    other: Option<&'static str>,
    /// The row the second part stands on.
    other_row: u8,
    /// `CurrPage.Update(true)`.
    save: bool,
    flags: &'static str,
}

const CARD_BOTH: Cell = Cell {
    host: "Card",
    host_rows: 1,
    host_before: 0,
    part_rows: 3,
    both: true,
    agcr: true,
    other: None,
    other_row: 1,
    save: true,
    flags: "",
};

fn log(c: Cell) -> String {
    text(run(c))
}

fn run(c: Cell) -> Result<Value, Signal> {
    let parts = match c.other {
        Some(_) => {
            r#"part(Other; "NR Other") { SubPageLink = "Doc No." = field("No."); } part(Box; "NR Box") { SubPageLink = "No." = field("No."); }"#
        }
        None => "",
    };
    let src = SRC
        .replace("@AGCR@", if c.agcr { AGCR } else { "" })
        .replace("@OTHER_TRIGGER@", c.other.unwrap_or(""))
        .replace("@HOST@", c.host)
        .replace(
            "@GROUP@",
            if c.host == "List" || c.host == "Worksheet" {
                "repeater(General)"
            } else {
                "group(General)"
            },
        )
        .replace("@BOTH@", if c.both { "UpdatePropagation = Both;" } else { "" })
        .replace("@PARTS@", parts)
        .replace("@HEADS@", &c.host_rows.to_string())
        .replace("@BEFORE@", &c.host_before.to_string())
        .replace("@ROWS@", &c.part_rows.to_string())
        .replace("@SAVE@", if c.save { "true" } else { "false" })
        .replace("@FLAGS@", c.flags)
        .replace("@STAND@", &"Host.Other.Next(); ".repeat(usize::from(c.other_row - 1)));
    run_in(&src, "NR Test", "Run")
}
const OTHER_AGCR: &str = r#"trigger OnAfterGetCurrRecord() begin Log.Add('O.AGCR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ' x=' + Format(xRec."Line No.") + ')'); end;"#;

/// `A_Card_H1_Both_Row1_UT_Ins_Same`.
#[test]
fn update_true_with_both_stores_the_row_after_the_host_read() {
    assert_eq!(
        log(Cell {
            flags: "ITEM",
            ..CARD_BOTH
        }),
        concat!(
            "L.AGCR(0  q=0 x=0)",
            "|L.V(0 NEW x=) L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0) L.V.end(15000 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(15000 NEW q=0 x=0) L.AGR(20000 R2 q=2 x=15000) L.AGR(30000 R3 q=3 x=20000) L.AGR(15000 NEW q=0 x=30000) L.AGR(10000 R1 q=1 x=15000) L.AGR(15000 NEW q=0 x=10000) L.AGR(15000 NEW q=0 x=15000) L.AGCR(15000 NEW q=0 x=15000)",
            "|line=15000 item=NEW qty=0",
            "|L.Q(15000 NEW q=7)",
            "|line=15000 item=NEW qty=7",
            "|L.MODR(15000 NEW q=7) T.MOD(15000 NEW q=7)",
            "|rows 10000:R1:1 15000:NEW:7 20000:R2:2 30000:R3:3 H1:t=1"
        )
    );
}

/// `A_Card_H1_Both_Row1_UT_Deny_Same`.
#[test]
fn a_refused_insert_moves_to_the_row_below() {
    assert_eq!(
        log(Cell {
            flags: "ITEM DENY",
            ..CARD_BOTH
        }),
        concat!(
            "L.AGCR(0  q=0 x=0)",
            "|L.V(0 NEW x=) L.INSR(15000 NEW q=0) L.V.end(15000 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=0) L.AGR(30000 R3 q=3 x=20000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=15000)",
            "|line=20000 item=R2 qty=2",
            "|L.Q(20000 R2 q=7)",
            "|line=20000 item=R2 qty=7",
            "|L.MODR(20000 R2 q=7) T.MOD(20000 R2 q=7)",
            "|rows 10000:R1:1 20000:R2:7 30000:R3:3 H1:t=1"
        )
    );
}

/// `A_Card_H1_Both_Row1_UF_Ins_Same`.
#[test]
fn update_false_with_both_keeps_the_typed_line() {
    assert_eq!(
        log(Cell {
            save: false,
            flags: "ITEM",
            ..CARD_BOTH
        }),
        concat!(
            "L.AGCR(0  q=0 x=0)",
            "|L.V(0 NEW x=) L.V.end(0 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1)",
            "|line=0 item=NEW qty=0",
            "|L.Q(0 NEW q=7)",
            "|line=0 item=NEW qty=7",
            "|L.INSR(15000 NEW q=7) T.INS(15000 NEW q=7)",
            "|rows 10000:R1:1 15000:NEW:7 20000:R2:2 30000:R3:3 H1:t=1"
        )
    );
}

/// `A_Card_H1_Def_Row1_UF_Ins_Same`.
#[test]
fn update_false_without_both_drops_the_line() {
    assert_eq!(
        log(Cell {
            both: false,
            save: false,
            flags: "ITEM",
            ..CARD_BOTH
        }),
        concat!(
            "L.AGCR(0  q=0 x=0)",
            "|L.V(0 NEW x=) L.V.end(0 NEW) L.AGR(10000 R1 q=1 x=0) L.AGR(10000 R1 q=1 x=10000) L.AGR(20000 R2 q=2 x=10000) L.AGR(30000 R3 q=3 x=20000) L.AGR(10000 R1 q=1 x=30000) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=10000) L.AGCR(0  q=0 x=0)",
            "|line=0 item= qty=0",
            "|L.Q(0  q=7)",
            "|line=0 item= qty=7",
            "|L.INSR(40000  q=7) T.INS(40000  q=7)",
            "|rows 10000:R1:1 20000:R2:2 30000:R3:3 40000::7 H1:t=1"
        )
    );
}

/// `A_List_H3_Both_Row1_UF_Ins_Same`.
#[test]
fn a_list_host_reads_every_row_of_its_view() {
    assert_eq!(
        log(Cell {
            host: "List",
            host_rows: 3,
            save: false,
            flags: "ITEM",
            ..CARD_BOTH
        }),
        concat!(
            "L.AGCR(0  q=0 x=0)",
            "|L.V(0 NEW x=) L.V.end(0 NEW) H.AGR(t=1 x.t=1) H.AGR(t=1 x.t=1) H.AGR(t=1 x.t=1) H.AGR(t=1 x.t=1) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1)",
            "|line=0 item=NEW qty=0",
            "|L.Q(0 NEW q=7)",
            "|line=0 item=NEW qty=7",
            "|L.INSR(15000 NEW q=7) T.INS(15000 NEW q=7)",
            "|rows 10000:R1:1 15000:NEW:7 20000:R2:2 30000:R3:3 H1:t=1 H2:t=1 H3:t=1"
        )
    );
}

/// `A_ListPlus_H1_Both_Row1_UT_Deny_Same`.
#[test]
fn a_refused_insert_on_a_list_plus_host_moves_to_the_row_below() {
    assert_eq!(
        log(Cell {
            host: "ListPlus",
            flags: "ITEM DENY",
            ..CARD_BOTH
        }),
        concat!(
            "L.AGCR(0  q=0 x=0)",
            "|L.V(0 NEW x=) L.INSR(15000 NEW q=0) L.V.end(15000 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(20000 R2 q=2 x=0) L.AGR(30000 R3 q=3 x=20000) L.AGR(20000 R2 q=2 x=30000) L.AGR(10000 R1 q=1 x=20000) L.AGR(20000 R2 q=2 x=10000) L.AGR(20000 R2 q=2 x=20000) L.AGCR(20000 R2 q=2 x=15000)",
            "|line=20000 item=R2 qty=2",
            "|L.Q(20000 R2 q=7)",
            "|line=20000 item=R2 qty=7",
            "|L.MODR(20000 R2 q=7) T.MOD(20000 R2 q=7)",
            "|rows 10000:R1:1 20000:R2:7 30000:R3:3 H1:t=1"
        )
    );
}

/// `C_NoAgcrFindR2_Card_UF_Ins_Same`.
#[test]
fn another_part_without_current_read_runs_on_find_record_from_its_later_row() {
    assert_eq!(
        log(Cell {
            other: Some(OTHER_FIND),
            other_row: 2,
            save: false,
            flags: "ITEM",
            ..CARD_BOTH
        }),
        concat!(
            "L.AGCR(0  q=0 x=0)",
            "|L.V(0 NEW x=) L.V.end(0 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) O.AGR(20000 R2 q=2 x=10000) O.FIND(=> true 20000) O.AGR(20000 R2 q=2 x=20000) O.AGR(30000 R3 q=3 x=20000) O.AGR(20000 R2 q=2 x=30000) O.AGR(10000 R1 q=1 x=20000) B.AGR(t=1 x.t=1) B.AGCR(t=1 x.t=1)",
            "|line=0 item=NEW qty=0",
            "|L.Q(0 NEW q=7)",
            "|line=0 item=NEW qty=7",
            "|L.INSR(15000 NEW q=7) T.INS(15000 NEW q=7) O.AGR(20000 R2 q=2 x=10000)",
            "|rows 10000:R1:1 15000:NEW:7 20000:R2:2 30000:R3:3 H1:t=1"
        )
    );
}

/// `D_Agcr_Card_3First_UT_Same`: a view of more than one row moves to the row below too.
#[test]
fn a_refused_insert_beside_a_second_part_serves_more_than_one_row() {
    let got = log(Cell {
        both: false,
        other: Some(OTHER_AGCR),
        flags: "ITEM DENY",
        ..CARD_BOTH
    });
    assert_eq!(got.split('|').nth(2), Some("line=20000 item=R2 qty=2"), "{got}");
}

/// `L_Worksheet_Def_45rM_Key_*`, `A_Worksheet_R31of45_Def_Row1_UT_Ins_Chg`: without Both the host reads its row alone, at any
/// place of a view of any length.
#[test]
fn a_list_host_without_both_is_served_on_a_later_row_of_a_long_view() {
    let got = log(Cell {
        host: "Worksheet",
        host_before: 30,
        host_rows: 15,
        both: false,
        flags: "ITEM HOST",
        ..CARD_BOTH
    });
    let item = got.split('|').nth(1).unwrap_or_default();
    assert_eq!(item.matches("H.AGR(").count(), 1, "{got}");
    assert!(item.contains("H.AGR(t=2 x.t=1) H.AGCR(t=2 x.t=1)"), "{got}");
}

/// `W_Worksheet_45_22_Key`: 21 rows before the host's row, of which it reads one load (43 reads; every row back would be 44).
#[test]
fn a_list_host_with_both_reads_one_load_of_the_rows_before() {
    let got = log(Cell {
        host: "Worksheet",
        host_before: 21,
        host_rows: 24,
        flags: "ITEM",
        ..CARD_BOTH
    });
    let item = got.split('|').nth(1).unwrap_or_default();
    assert_eq!(item.matches("H.AGR(").count(), 43, "{got}");
}

/// `W_Worksheet_45_45_Key`: Business Central reads on there, by a rule that is not built. Refused, as on main.
#[test]
fn gate_a_list_host_with_both_near_the_end_of_a_long_view_keeps_main() {
    let r = run(Cell {
        host: "Worksheet",
        host_before: 44,
        host_rows: 1,
        flags: "ITEM",
        ..CARD_BOTH
    });
    assert!(matches!(&r, Err(Signal::Unsupported(_))), "{r:?}");
}

/// Not measured: main's log (no read before the Qty OnValidate).
#[test]
fn gate_a_part_without_current_read_with_both_and_update_true_keeps_main() {
    assert_eq!(
        log(Cell {
            agcr: false,
            flags: "ITEM",
            ..CARD_BOTH
        }),
        concat!(
            "",
            "|L.V(0 NEW x=) L.INSR(15000 NEW q=0) T.INS(15000 NEW q=0) L.V.end(15000 NEW) H.AGR(t=1 x.t=1) H.AGCR(t=1 x.t=1) L.AGR(15000 NEW q=0 x=10000) L.AGR(20000 R2 q=2 x=15000) L.AGR(30000 R3 q=3 x=20000) L.AGR(15000 NEW q=0 x=30000) L.AGR(10000 R1 q=1 x=15000) L.AGR(15000 NEW q=0 x=10000) L.AGR(15000 NEW q=0 x=15000)",
            "|line=15000 item=NEW qty=0",
            "|L.Q(15000 NEW q=7)",
            "|line=15000 item=NEW qty=7",
            "|L.MODR(15000 NEW q=7) T.MOD(15000 NEW q=7)",
            "|rows 10000:R1:1 15000:NEW:7 20000:R2:2 30000:R3:3 H1:t=1"
        )
    );
}

/// Not measured (a later row of a host view longer than one load): main's log, the last row as xRec and no O.* and B.* reads.
#[test]
fn gate_an_unpinned_host_with_a_changed_row_does_not_read_other_parts() {
    let got = log(Cell {
        host: "Worksheet",
        host_before: 30,
        host_rows: 15,
        other: Some(OTHER_AGCR),
        save: false,
        flags: "ITEM HOST",
        ..CARD_BOTH
    });
    let steps: Vec<&str> = got.split('|').collect();
    assert_eq!(
        steps[..2],
        [
            "L.AGCR(0  q=0 x=30000)",
            "L.V(0 NEW x=R3) L.V.end(0 NEW) H.AGR(t=2 x.t=1) H.AGCR(t=2 x.t=1)",
        ]
    );
}

/// `A_Worksheet_R1of45_Both_Row1_UF_Ins_Same`: the rows of the first load, then the row twice.
#[test]
fn a_list_host_reads_the_rows_of_its_first_load() {
    let got = log(Cell {
        host: "Worksheet",
        host_rows: 45,
        save: false,
        flags: "ITEM",
        ..CARD_BOTH
    });
    let reads = "H.AGR(t=1 x.t=1) ".repeat(22);
    assert_eq!(
        got.split('|').nth(1),
        Some(format!("L.V(0 NEW x=) L.V.end(0 NEW) {reads}H.AGCR(t=1 x.t=1)").as_str())
    );
}

/// `A_Worksheet_R3of4_Both_Row1_UT_Ins_Chg`: the row, the rows after it, the row, the rows before it, the row twice.
#[test]
fn a_list_host_on_a_later_row_reads_the_rows_around_it() {
    let got = log(Cell {
        host: "Worksheet",
        host_before: 2,
        host_rows: 2,
        flags: "ITEM HOST",
        ..CARD_BOTH
    });
    let mut steps = got.split('|');
    assert_eq!(steps.next(), Some("L.AGCR(0  q=0 x=0)"));
    assert!(
        steps.next().is_some_and(|item| item.contains(concat!(
            "L.V.end(15000 NEW) H.AGR(t=2 x.t=1) H.AGR(t=1 x.t=2) H.AGR(t=2 x.t=1) H.AGR(t=1 x.t=2) ",
            "H.AGR(t=1 x.t=1) H.AGR(t=2 x.t=1) H.AGR(t=2 x.t=2) H.AGCR(t=2 x.t=1) L.AGR(15000"
        ))),
        "{got}"
    );
}

/// `D_LinkAgcr_Document_Same`: the refused insert moves to the row below; the second part reads nothing.
#[test]
fn a_refused_insert_beside_a_second_part_without_both_moves_to_the_row_below() {
    let got = log(Cell {
        host: "Document",
        part_rows: 1,
        both: false,
        other: Some(OTHER_AGCR),
        flags: "ITEM DENY",
        ..CARD_BOTH
    });
    assert_eq!(
        got.split('|').nth(1),
        Some(
            "L.V(0 NEW x=) L.INSR(20000 NEW q=0) L.V.end(20000 NEW) L.AGR(10000 R1 q=1 x=0) L.AGR(10000 R1 q=1 x=10000) L.AGCR(10000 R1 q=1 x=20000)"
        )
    );
}

/// `A_Worksheet_R3of4_Def_Row1_UT_Ins_Chg`: on a later row the host's OnAfterGetCurrRecord sees the row read before as xRec, not
/// the blank one it sees on its first row.
#[test]
fn a_list_host_on_a_later_row_keeps_its_xrec_without_both() {
    let got = log(Cell {
        host: "Worksheet",
        host_before: 2,
        host_rows: 2,
        both: false,
        flags: "ITEM HOST",
        ..CARD_BOTH
    });
    let item = got.split('|').nth(1).unwrap_or_default();
    assert!(item.ends_with("H.AGR(t=2 x.t=1) H.AGCR(t=2 x.t=1)"), "{got}");
}
