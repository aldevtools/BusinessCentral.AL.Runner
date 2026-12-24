//! The objects of the cells that measured the save of a host's edit at the first call on its part without a link (al-runner
//! issues 10511 and 10725, `unlinked_part_saves_host_edit.rs`), line for line as `pinned_body.rs` renders them, with what each
//! host table's save measured: it stores the edit, or its triggers fail and BC swallows the error (`part_save_swallowed.rs`).
//! Review of runner PR 10823 (round 1, H1 and H3): a gate on trigger names served host tables whose OnModify or OnValidate
//! did more than the cells' and host pages whose OnModifyRecord did more than log.
//!
//! The cells: corpus PR 2213 (pages/parts/NewHostTypedPartCallShapes.al, merged, not yet in the pin), corpus PR 2053
//! (pages/parts/TypedHostPartReadSaves.al) and corpus PR 2142 (pages/parts/NewHostTypedAfterPartRead.al), each the same on
//! every supported major. Name slots: `«T»` the host's table, `«L»` the part's table, `«P»` the part page, `«W»` the log
//! codeunit, `«M»` the table the failing triggers write or read. A host in the FactBoxes (Save_*_FactBox) is no cell: it
//! saves nothing at the call, which is main's path. The "LT NTC Exists" host (Held_Fail_*_Exists) is no cell either: its
//! duplicate Insert's error waits for a later read.
//!
//! Entry point: `part_call_save_cell` (by `unlinked_part_saves_host_edit.rs` `unlinked_part_call_saves`).

use super::pinned_body::{
    Callees, Names, callee_declarations_are, callees_deep_are, object_named, page_lines, page_table, table_lines,
};
use super::*;

/// What the save of a measured host's edit at the part's first call does.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum CallSave {
    /// The edit is stored (Save_*, TypedHost_*_PartVisible_SavesTheEdit, TypedSave_*).
    Saves,
    /// The host table's triggers fail, and BC swallows the error (Fail_*, TypedFail_*).
    Fails(SwallowedSave),
}

/// The host page of a cell, around its fields and its part.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum HostPage {
    /// The part is the ListPart "Lines" (pages 59320-59322 "LT NTC Plain *").
    Plain,
    /// The part is the CardPart "Line Card" (pages 59326-59328 "LT NTC CardPart *").
    CardPart,
    /// The part declares a SubPageView (pages 59329-59331 "LT NTC View *").
    View,
    /// The page declares an OnModifyRecord that logs (pages 59332-59334 "LT NTC Trigger *").
    Trigger,
}

/// One measured host table, with the host pages and page types the cells opened over it.
struct Cell {
    table: &'static [&'static str],
    /// The table has the fields Code2 and Qty after No. and Name, and the page shows them.
    wide: bool,
    types: &'static [&'static str],
    pages: &'static [HostPage],
    save: CallSave,
}

const ALL_TYPES: &[&str] = &["ListPlus", "Card", "Document"];

/// The cells. Corpus PR 2213, codeunit 59350 "LT NTC Tests" Save_{ListPlus,Card,Document}_* (the plain, CardPart, View and
/// Trigger pages over "LT NTC Host", the Validated pages over "LT NTC Validated Host"); codeunits 59351-59354 and 59394-59398,
/// Fail_*; corpus PR 2053 codeunit 78098 "LT HPS Tests" TypedHost_{ListPlus,Document}_PartVisible_SavesTheEdit; corpus PR 2142
/// codeunit 78384 "LT NTS Tests" TypedSave_* and TypedFail_*.
const CELLS: &[Cell] = &[
    Cell {
        table: NTC_HOST,
        wide: true,
        types: ALL_TYPES,
        pages: &[HostPage::Plain, HostPage::CardPart, HostPage::View, HostPage::Trigger],
        save: CallSave::Saves,
    },
    Cell {
        table: NTC_VALIDATED_HOST,
        wide: true,
        types: ALL_TYPES,
        pages: &[HostPage::Plain],
        save: CallSave::Saves,
    },
    Cell {
        table: HPS_HOST,
        wide: false,
        types: &["ListPlus", "Document"],
        pages: &[HostPage::Plain],
        save: CallSave::Saves,
    },
    Cell {
        table: NTS_HOST,
        wide: false,
        types: ALL_TYPES,
        pages: &[HostPage::Plain],
        save: CallSave::Saves,
    },
    Cell {
        table: NTC_FAIL_HOST,
        wide: true,
        types: ALL_TYPES,
        pages: &[HostPage::Plain],
        save: CallSave::Fails(SwallowedSave::PlainError),
    },
    Cell {
        table: NTC_FAIL_VALIDATED_HOST,
        wide: true,
        types: ALL_TYPES,
        pages: &[HostPage::Plain],
        save: CallSave::Fails(SwallowedSave::ValidatedError),
    },
    Cell {
        table: NTC_TESTFIELD_HOST,
        wide: true,
        types: ALL_TYPES,
        pages: &[HostPage::Plain],
        save: CallSave::Fails(SwallowedSave::TestField),
    },
    Cell {
        table: NTC_WRITING_HOST,
        wide: true,
        types: ALL_TYPES,
        pages: &[HostPage::Plain],
        save: CallSave::Fails(SwallowedSave::Other),
    },
    Cell {
        table: NTC_CHANGING_HOST,
        wide: true,
        types: ALL_TYPES,
        pages: &[HostPage::Plain],
        save: CallSave::Fails(SwallowedSave::Other),
    },
    Cell {
        table: NTC_DIVZERO_HOST,
        wide: true,
        types: ALL_TYPES,
        pages: &[HostPage::Plain],
        save: CallSave::Fails(SwallowedSave::Other),
    },
    Cell {
        table: NTC_FIELDERROR_HOST,
        wide: true,
        types: ALL_TYPES,
        pages: &[HostPage::Plain],
        save: CallSave::Fails(SwallowedSave::Other),
    },
    Cell {
        table: NTC_NOTFOUND_HOST,
        wide: true,
        types: ALL_TYPES,
        pages: &[HostPage::Plain],
        save: CallSave::Fails(SwallowedSave::Other),
    },
    Cell {
        table: NTC_ERRORINFO_HOST,
        wide: true,
        types: ALL_TYPES,
        pages: &[HostPage::Plain],
        save: CallSave::Fails(SwallowedSave::Other),
    },
    Cell {
        table: NTS_FAIL_HOST,
        wide: false,
        types: ALL_TYPES,
        pages: &[HostPage::Plain],
        save: CallSave::Fails(SwallowedSave::Other),
    },
];

/// The procedures the cells' triggers call, at any depth: the log's Add and the host table's Show.
const CALLEES: &[&str] = &[
    "\"«W»\".Add: begin Entries := (Entries + (Entry + ';')); end",
    "\"«T»\".Show: begin exit(((((((Rec.\"No.\" + '/') + Rec.\"Name\") + '/') + Rec.\"Code2\") + '/') + \
     Format(Rec.\"Qty\"))); end",
];

/// Their signatures, and the declarations of their objects: the log (codeunit 59302 "LT NTC Log") and the host table.
const SIGNATURES: &[&str] = &["\"«W»\".Add(Entry: Text)", "\"«T»\".Show(): Text"];
pub(super) const LOG: &[&str] = &["SingleInstance = true", "var Entries: Text"];

/// The lines of a cell's host page of type `ty`.
fn host_page(ty: &str, wide: bool, page: HostPage) -> Vec<String> {
    let mut lines = vec![
        format!("PageType = {ty}"),
        "SourceTable = \"«T»\"".to_string(),
        "UsageCategory = None".to_string(),
        "group General in - {}".to_string(),
        "field No. in General = No. {applicationarea=All}".to_string(),
        "field Name in General = Name {applicationarea=All}".to_string(),
    ];
    if wide {
        lines.push("field Code2 in General = Code2 {applicationarea=All}".to_string());
        lines.push("field Qty in General = Qty {applicationarea=All}".to_string());
    }
    lines.push(
        match page {
            HostPage::View => {
                "part Lines in - page «P» {applicationarea=All; subpageview=where(\"Line No.\" = const(1))}"
            }
            _ => "part Lines in - page «P» {applicationarea=All}",
        }
        .to_string(),
    );
    match page {
        HostPage::Plain | HostPage::CardPart | HostPage::View => {}
        HostPage::Trigger => lines.push(
            "trigger onmodifyrecord: var Log: Codeunit \"«W»\"; begin Log.Add(('P.OnModifyRecord:' + Rec.\"Name\")); \
             exit(true); end"
                .to_string(),
        ),
    }
    lines
}

impl Session {
    /// The cell top-level host `host` and its part `part` are: what the save of the host's edit at the part's first call
    /// does; `None` for any other page, table or procedure. Names are free through the slots; every line of the pages, the
    /// tables and the procedures is compared with equality, and nothing subscribes to their events.
    pub(super) fn part_call_save_cell(&self, host: &St, part: &St) -> Option<CallSave> {
        let engine = self.engine();
        let program = &engine.program;
        let host_object = host.borrow().object as usize;
        let part_object = part.borrow().object as usize;
        let host_table = page_table(program, host_object)?;
        let part_table = page_table(program, part_object)?;
        let mut callees = Callees::new();
        let host_lines = page_lines(program, host_object, &mut callees)?;
        let part_lines = page_lines(program, part_object, &mut callees)?;
        let host_table_lines = table_lines(program, host_table, &mut callees)?;
        let part_table_lines = table_lines(program, part_table, &mut callees)?;
        if [host_object, part_object, host_table, part_table]
            .iter()
            .any(|&o| engine.events.any_subscriber_of(o))
        {
            return None;
        }
        let read = |cell: &Cell, ty: &str, page: HostPage| {
            let names = &mut Names::default();
            let want = host_page(ty, cell.wide, page);
            let want: Vec<&str> = want.iter().map(String::as_str).collect();
            let part_want = if page == HostPage::CardPart {
                LINE_CARD_PAGE
            } else {
                LINES_PAGE
            };
            names.lines_are(&host_lines, &want)
                && names.lines_are(&part_lines, part_want)
                && names.bound('P') == Some(program.objects[part_object].name.as_str())
                && names.lines_are(&host_table_lines, cell.table)
                && names.lines_are(&part_table_lines, LINE_TABLE)
                && callees_deep_are(&engine, &callees, CALLEES, names)
                && callee_declarations_are(&engine, host_table, None, &callees, SIGNATURES, &[LOG, &[]], names)
                && names.bound('M').map(str::to_string).is_none_or(|m| {
                    object_named(program, &m, ir::ObjKind::Table).is_some_and(|o| {
                        !engine.events.any_subscriber_of(o)
                            && table_lines(program, o, &mut Callees::new())
                                .is_some_and(|l| names.lines_are(&l, MARK_TABLE))
                    })
                })
        };
        CELLS
            .iter()
            .find(|cell| {
                cell.types
                    .iter()
                    .any(|ty| cell.pages.iter().any(|&page| read(cell, ty, page)))
            })
            .map(|cell| cell.save)
    }
}

/// corpus PR 2213 table 59300 "LT NTC Host".
const NTC_HOST: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Name\": Text[30]",
    "field 3 \"Code2\": Code[20]",
    "field 4 \"Qty\": Integer",
    "key \"No.\" {Clustered=true}",
    "trigger OnInsert: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnInsert:' + Show())); end",
    "trigger OnModify: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnModify:' + Show())); end",
    "trigger OnRename: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnRename:' + xRec.\"No.\") + '>') + Rec.\"No.\")); end",
    "procedure Show: begin exit(((((((Rec.\"No.\" + '/') + Rec.\"Name\") + '/') + Rec.\"Code2\") + '/') + Format(Rec.\"Qty\"))); end",
];

/// corpus PR 2213 table 59303 "LT NTC Validated Host".
const NTC_VALIDATED_HOST: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Name\": Text[30]",
    "field 3 \"Code2\": Code[20]",
    "field 4 \"Qty\": Integer",
    "key \"No.\" {Clustered=true}",
    "trigger \"Name\".OnValidate: var Log: Codeunit \"«W»\"; begin Log.Add(('H.Name.OnValidate:' + Rec.\"Name\")); end",
    "trigger OnInsert: var Log: Codeunit \"«W»\"; begin Log.Add(((((((('H.OnInsert:' + Rec.\"No.\") + '/') + Rec.\"Name\") + '/') + Rec.\"Code2\") + '/') + Format(Rec.\"Qty\"))); end",
    "trigger OnModify: var Log: Codeunit \"«W»\"; begin Log.Add(((((((('H.OnModify:' + Rec.\"No.\") + '/') + Rec.\"Name\") + '/') + Rec.\"Code2\") + '/') + Format(Rec.\"Qty\"))); end",
];

/// corpus PR 2053 (pages/parts/TypedHostPartReadSaves.al) table 78092 "LT HPS Host".
const HPS_HOST: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Name\": Text[30]",
    "key \"No.\" {Clustered=true}",
    "trigger OnInsert: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnInsert:' + Rec.\"No.\") + '/') + Rec.\"Name\")); end",
    "trigger OnModify: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnModify:' + Rec.\"No.\") + '/') + Rec.\"Name\")); end",
];

/// corpus PR 2142 (pages/parts/NewHostTypedAfterPartRead.al) table 78373 "LT NTS Host".
const NTS_HOST: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Name\": Text[30]",
    "key \"No.\" {Clustered=true}",
    "trigger OnInsert: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnInsert:' + Rec.\"No.\") + '/') + Rec.\"Name\")); end",
    "trigger OnModify: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnModify:' + Rec.\"No.\") + '/') + Rec.\"Name\")); end",
    "trigger OnRename: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnRename:' + xRec.\"No.\") + '>') + Rec.\"No.\")); end",
];

/// corpus PR 2213 table 59304 "LT NTC Fail Host".
const NTC_FAIL_HOST: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Name\": Text[30]",
    "field 3 \"Code2\": Code[20]",
    "field 4 \"Qty\": Integer",
    "key \"No.\" {Clustered=true}",
    "trigger OnInsert: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnInsert:' + Show())); end",
    "trigger OnModify: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnModify:' + Show())); Error('LT NTC OnModify failed'); end",
    "trigger OnRename: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnRename:' + xRec.\"No.\") + '>') + Rec.\"No.\")); end",
    "procedure Show: begin exit(((((((Rec.\"No.\" + '/') + Rec.\"Name\") + '/') + Rec.\"Code2\") + '/') + Format(Rec.\"Qty\"))); end",
];

/// corpus PR 2213 table 59375 "LT NTC Fail Validated Host".
const NTC_FAIL_VALIDATED_HOST: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Name\": Text[30]",
    "field 3 \"Code2\": Code[20]",
    "field 4 \"Qty\": Integer",
    "key \"No.\" {Clustered=true}",
    "trigger \"Name\".OnValidate: var Log: Codeunit \"«W»\"; begin Log.Add(('H.Name.OnValidate:' + Rec.\"Name\")); end",
    "trigger OnInsert: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnInsert:' + Show())); end",
    "trigger OnModify: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnModify:' + Show())); Error('LT NTC OnModify failed'); end",
    "trigger OnRename: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnRename:' + xRec.\"No.\") + '>') + Rec.\"No.\")); end",
    "procedure Show: begin exit(((((((Rec.\"No.\" + '/') + Rec.\"Name\") + '/') + Rec.\"Code2\") + '/') + Format(Rec.\"Qty\"))); end",
];

/// corpus PR 2213 table 59305 "LT NTC TestField Host".
const NTC_TESTFIELD_HOST: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Name\": Text[30]",
    "field 3 \"Code2\": Code[20]",
    "field 4 \"Qty\": Integer",
    "key \"No.\" {Clustered=true}",
    "trigger OnInsert: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnInsert:' + Show())); end",
    "trigger OnModify: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnModify:' + Show())); Rec.TestField(field#2); end",
    "trigger OnRename: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnRename:' + xRec.\"No.\") + '>') + Rec.\"No.\")); end",
    "procedure Show: begin exit(((((((Rec.\"No.\" + '/') + Rec.\"Name\") + '/') + Rec.\"Code2\") + '/') + Format(Rec.\"Qty\"))); end",
];

/// corpus PR 2213 table 59306 "LT NTC Writing Host".
const NTC_WRITING_HOST: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Name\": Text[30]",
    "field 3 \"Code2\": Code[20]",
    "field 4 \"Qty\": Integer",
    "key \"No.\" {Clustered=true}",
    "trigger OnInsert: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnInsert:' + Show())); end",
    "trigger OnModify: var Log: Codeunit \"«W»\"; Mark: Record \"«M»\"; begin Log.Add(('H.OnModify:' + Show())); Mark.\"Id\" := 1; Mark.Insert(); Error('LT NTC OnModify failed'); end",
    "trigger OnRename: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnRename:' + xRec.\"No.\") + '>') + Rec.\"No.\")); end",
    "procedure Show: begin exit(((((((Rec.\"No.\" + '/') + Rec.\"Name\") + '/') + Rec.\"Code2\") + '/') + Format(Rec.\"Qty\"))); end",
];

/// corpus PR 2213 table 59307 "LT NTC Changing Host".
const NTC_CHANGING_HOST: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Name\": Text[30]",
    "field 3 \"Code2\": Code[20]",
    "field 4 \"Qty\": Integer",
    "key \"No.\" {Clustered=true}",
    "trigger OnInsert: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnInsert:' + Show())); end",
    "trigger OnModify: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnModify:' + Show())); Rec.\"Code2\" := 'M'; Error('LT NTC OnModify failed'); end",
    "trigger OnRename: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnRename:' + xRec.\"No.\") + '>') + Rec.\"No.\")); end",
    "procedure Show: begin exit(((((((Rec.\"No.\" + '/') + Rec.\"Name\") + '/') + Rec.\"Code2\") + '/') + Format(Rec.\"Qty\"))); end",
];

/// corpus PR 2213 table 59370 "LT NTC DivZero Host".
const NTC_DIVZERO_HOST: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Name\": Text[30]",
    "field 3 \"Code2\": Code[20]",
    "field 4 \"Qty\": Integer",
    "key \"No.\" {Clustered=true}",
    "trigger OnInsert: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnInsert:' + Show())); end",
    "trigger OnModify: var Log: Codeunit \"«W»\"; Zero: Integer; begin Log.Add(('H.OnModify:' + Show())); Rec.\"Qty\" := (1 div Zero); end",
    "trigger OnRename: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnRename:' + xRec.\"No.\") + '>') + Rec.\"No.\")); end",
    "procedure Show: begin exit(((((((Rec.\"No.\" + '/') + Rec.\"Name\") + '/') + Rec.\"Code2\") + '/') + Format(Rec.\"Qty\"))); end",
];

/// corpus PR 2213 table 59371 "LT NTC FieldError Host".
const NTC_FIELDERROR_HOST: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Name\": Text[30]",
    "field 3 \"Code2\": Code[20]",
    "field 4 \"Qty\": Integer",
    "key \"No.\" {Clustered=true}",
    "trigger OnInsert: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnInsert:' + Show())); end",
    "trigger OnModify: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnModify:' + Show())); Rec.FieldError(field#2); end",
    "trigger OnRename: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnRename:' + xRec.\"No.\") + '>') + Rec.\"No.\")); end",
    "procedure Show: begin exit(((((((Rec.\"No.\" + '/') + Rec.\"Name\") + '/') + Rec.\"Code2\") + '/') + Format(Rec.\"Qty\"))); end",
];

/// corpus PR 2213 table 59372 "LT NTC NotFound Host".
const NTC_NOTFOUND_HOST: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Name\": Text[30]",
    "field 3 \"Code2\": Code[20]",
    "field 4 \"Qty\": Integer",
    "key \"No.\" {Clustered=true}",
    "trigger OnInsert: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnInsert:' + Show())); end",
    "trigger OnModify: var Log: Codeunit \"«W»\"; Mark: Record \"«M»\"; begin Log.Add(('H.OnModify:' + Show())); Mark.Get(99); end",
    "trigger OnRename: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnRename:' + xRec.\"No.\") + '>') + Rec.\"No.\")); end",
    "procedure Show: begin exit(((((((Rec.\"No.\" + '/') + Rec.\"Name\") + '/') + Rec.\"Code2\") + '/') + Format(Rec.\"Qty\"))); end",
];

/// corpus PR 2213 table 59374 "LT NTC ErrorInfo Host".
const NTC_ERRORINFO_HOST: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Name\": Text[30]",
    "field 3 \"Code2\": Code[20]",
    "field 4 \"Qty\": Integer",
    "key \"No.\" {Clustered=true}",
    "trigger OnInsert: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnInsert:' + Show())); end",
    "trigger OnModify: var Log: Codeunit \"«W»\"; begin Log.Add(('H.OnModify:' + Show())); Error(CreateLiteral('LT NTC OnModify failed')); end",
    "trigger OnRename: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnRename:' + xRec.\"No.\") + '>') + Rec.\"No.\")); end",
    "procedure Show: begin exit(((((((Rec.\"No.\" + '/') + Rec.\"Name\") + '/') + Rec.\"Code2\") + '/') + Format(Rec.\"Qty\"))); end",
];

/// corpus PR 2142 table 78380 "LT NTS Fail Host".
const NTS_FAIL_HOST: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"No.\": Code[20]",
    "field 2 \"Name\": Text[30]",
    "key \"No.\" {Clustered=true}",
    "trigger OnInsert: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnInsert:' + Rec.\"No.\") + '/') + Rec.\"Name\")); end",
    "trigger OnModify: var Log: Codeunit \"«W»\"; begin Log.Add(((('H.OnModify:' + Rec.\"No.\") + '/') + Rec.\"Name\")); Error('LT NTS OnModify failed'); end",
];

/// corpus PR 2213 table 59301 "LT NTC Line" (78093 "LT HPS Line" and 78374 "LT NTS Line" read the same).
const LINE_TABLE: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"Line No.\": Integer",
    "field 2 \"Note\": Text[30]",
    "key \"Line No.\" {Clustered=true}",
];

/// corpus PR 2213 table 59308 "LT NTC Mark".
const MARK_TABLE: &[&str] = &[
    "DataClassification = SystemMetadata",
    "field 1 \"Id\": Integer",
    "key \"Id\" {Clustered=true}",
];

/// corpus PR 2213 page 59310 "LT NTC Lines" (78095 "LT HPS Lines" and 78376 "LT NTS Lines" read the same).
const LINES_PAGE: &[&str] = &[
    "PageType = ListPart",
    "SourceTable = \"«L»\"",
    "UsageCategory = None",
    "repeater Rows in - {}",
    "field Line No. in Rows = Line No. {applicationarea=All}",
    "field Note in Rows = Note {applicationarea=All}",
];

/// corpus PR 2213 page 59311 "LT NTC Line Card".
const LINE_CARD_PAGE: &[&str] = &[
    "PageType = CardPart",
    "SourceTable = \"«L»\"",
    "UsageCategory = None",
    "field Line No. in - = Line No. {applicationarea=All}",
    "field Note in - = Note {applicationarea=All}",
];
