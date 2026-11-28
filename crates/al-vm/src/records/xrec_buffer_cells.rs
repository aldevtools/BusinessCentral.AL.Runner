//! The buffers record/validate/XRecTableProcThroughCodeunit.al measured the chain through a procedure of the table on after
//! writes of the open transaction (`Session::pinned_buffer_cell`, by `measured_buffer` in `running_call_xrec.rs`): one entry
//! per corpus cell (`CELLS`), with the facts of the buffer's origin and the exact list of the writes since the last Commit,
//! oldest first. A buffer is one of them when its origin has the entry's facts, the write log since the last Commit holds
//! the entry's writes and nothing else (every table, every key, length included, each Modify changing the cell's fields
//! only), and no write followed the read. The rules
//! main has for the own Insert and `AfterGet` buffers stay in `running_call_xrec.rs`.

use super::running_call_xrec::{AFTER_GET, OriginFacts};
use super::stale_rule::same_key;
use crate::Session;
use crate::state::{TxWrite, TxWriteKind};
use al_builtins::value::{ReadBy, RecordState, Value};

/// The record variable that wrote a write of a cell: the one the cell's `AfterInsert` ran on (`Item`, :336-345), or another one
/// (`Other`, :797-799 and :817-819). The two are different variables, and neither is the variable whose Validate runs (`Read`).
#[derive(Clone, Copy)]
enum Writer {
    Item = 0,
    Other = 1,
}

/// One write of a cell: its kind, its writer and the fields it changed (`TxWrite::changed`, id and name; empty for an Insert and
/// a DeleteAll). Every write of the cells is a Record write of the validated record's table in the session's own company, not
/// through a RecordRef, with RunTrigger false and no filter or MarkedOnly on the record; an Insert or a Modify writes the
/// validated row; a DeleteAll writes the whole table and its rows add no write of their own.
#[derive(Clone, Copy)]
struct CellWrite {
    kind: TxWriteKind,
    writer: Writer,
    changed: &'static [(u32, &'static str)],
}

/// `Item.DeleteAll()` of `AfterInsert` (:338).
const DELETE_ALL: CellWrite = CellWrite {
    kind: TxWriteKind::DeleteAll,
    writer: Writer::Item,
    changed: &[],
};

/// `Item.Insert(false)` of `AfterInsert` (:343).
const INSERT: CellWrite = CellWrite {
    kind: TxWriteKind::Insert,
    writer: Writer::Item,
    changed: &[],
};

/// `Other.Modify(false)` of the row after `Other.Note := 'm'` (:798-799, :818-819): it changes the field Note (4, :84) only.
const MODIFY_BY_OTHER: CellWrite = CellWrite {
    kind: TxWriteKind::Modify,
    writer: Writer::Other,
    changed: &[(4, "Note")],
};

/// A cell: the facts of the buffer's origin (`origin_facts`) and the writes since the last Commit, oldest first.
struct BufferCell {
    origin: OriginFacts,
    writes: &'static [CellWrite],
}

/// The cells, each read by a Get or a FindFirst after its writes; every one hands on the trigger's xRec (the file's facts,
/// :26-28).
const CELLS: [BufferCell; 4] = [
    // `Way3_FindFirst` :759-771: `AfterInsert(Item)`, then `Read.FindFirst()`.
    BufferCell {
        origin: (true, true, false, false, false, ReadBy::AlFindFirst),
        writes: &[DELETE_ALL, INSERT],
    },
    // `Way3_GetOfCommittedRow` :774-787: `AfterInsert(Item)`, `Commit()`, then `Read.Get('T1')`.
    BufferCell {
        origin: (false, false, false, false, false, ReadBy::Get),
        writes: &[],
    },
    // `Way3_GetOfCommittedRowModifiedByOther` :790-807: `AfterInsert(Item)`, `Commit()`, `Other.Get('T1')`,
    // `Other.Modify(false)`, then `Read.Get('T1')`.
    BufferCell {
        origin: AFTER_GET,
        writes: &[MODIFY_BY_OTHER],
    },
    // `Way3_GetOfInsertedRowModifiedByOther` :810-826: `AfterInsert(Item)`, `Other.Get('T1')`, `Other.Modify(false)`, then
    // `Read.Get('T1')`.
    BufferCell {
        origin: AFTER_GET,
        writes: &[DELETE_ALL, INSERT, MODIFY_BY_OTHER],
    },
];

impl Session {
    /// Whether the buffer `r` of the record variable `reader` is one of `CELLS`: not temporary, in the session's own company;
    /// no rollback since the last Commit; every store write since then noted (`stale_writes_noted`); the read that gave the
    /// buffer its origin took place in the open transaction after every write of it (`RowOrigin::read_at`); the origin has
    /// the cell's facts and the write log is the cell's writes (`writes_are`, through `row_writes`).
    pub(super) fn pinned_buffer_cell(&self, r: &RecordState, reader: usize) -> bool {
        let read_at = r.row_origin.and_then(|o| o.read_at);
        let read_last = read_at
            .and_then(|at| self.tx.writes_since(at))
            .is_some_and(<[_]>::is_empty);
        let facts = Self::origin_facts(r);
        let fields = self
            .engine
            .tables
            .get(r.table as usize)
            .and_then(|t| t.as_deref())
            .map_or(&[][..], |t| &t.fields);
        (r.temporary, r.company.is_none(), self.tx.rolled_back, read_last) == (false, true, false, true)
            && CELLS.iter().any(|c| {
                facts == Some(c.origin)
                    && self.row_writes(r, |log, table, _, pk| {
                        writes_are(log, c.writes, (table, pk, reader), fields)
                    })
            })
    }
}

/// Whether `log` holds the writes `cell` lists and nothing else, in the same order (`CellWrite`), on the row of `pk` in
/// `table` (whose fields are `fields`), and the writers are as many different variables as the cell names, none of them
/// `reader`.
fn writes_are(
    log: &[TxWrite],
    cell: &[CellWrite],
    (table, pk, reader): (u32, &[Value], usize),
    fields: &[al_data::FieldDef],
) -> bool {
    let mut writers: [Option<usize>; 2] = [None; 2];
    let each = log.len() == cell.len()
        && log.iter().zip(cell).all(|(w, c)| {
            let delete_all = c.kind == TxWriteKind::DeleteAll;
            let key: &[Value] = if delete_all { &[] } else { pk };
            let s = w.bulk_shape;
            let facts = (
                w.kind,
                w.table,
                w.company.is_none(),
                w.through_recordref,
                (s.filtered, s.marked_only, s.argument),
                w.bulk.map(|b| b.entries),
                w.by.map(|b| b.run_trigger),
            );
            facts
                == (
                    c.kind,
                    table,
                    true,
                    false,
                    (false, false, false),
                    delete_all.then_some(0),
                    Some(false),
                )
                && same_key(&w.pk, key)
                && changed_fields(w, fields).eq(c.changed.iter().copied())
                && w.by
                    .is_some_and(|b| *writers[c.writer as usize].get_or_insert(b.writer) == b.writer)
        });
    let named: Vec<usize> = writers.iter().flatten().copied().chain([reader]).collect();
    let distinct: std::collections::BTreeSet<usize> = named.iter().copied().collect();
    each && distinct.len() == named.len()
}

/// The fields the write `w` changed (`TxWrite::changed`), as id and name of the table's `fields`.
fn changed_fields<'a>(w: &'a TxWrite, fields: &'a [al_data::FieldDef]) -> impl Iterator<Item = (u32, &'a str)> + 'a {
    w.changed
        .iter()
        .map(|id| (*id, fields.iter().find(|f| f.id == *id).map_or("", |f| f.name.as_str())))
}
