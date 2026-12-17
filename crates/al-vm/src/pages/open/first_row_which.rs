//! The Which of the first OnFindRecord of an open whose OnOpenPage left Rec on a row of its view (al-runner issue 10481).
//!
//! A page that declares OnFindRecord is asked `=><` when it opens (`page_first_row`). When its own code (OnOpenPage, or
//! OnInit on a database source) left Rec on a stored row it is asked `=>` instead, in two shapes:
//! - pinned: a List (no host) whose Rec is past the first row of its view (pages/list-order/AiListOrderTests.al:851, :871):
//!   `onopenpage_left_rec_past_the_first_row`;
//! - assumed until corpus PRs 2044 (merged as 01525ff), 2072 (merged as e5f2752), 2141 (merged as 9a79f35) and 2156
//!   (merged as 342302b) are in the corpus pin (`onopenpage-first-row-find-forward`): Rec on the first row of its view,
//!   in the cells those probes measured (`onopenpage_left_rec_on_the_first_row`).
//!
//! Every other shape with Rec on the first row keeps `=><`, main's answer, until a probe measures it. On the first row, only
//! OnFindRecord code whose every outcome the cells measure is served, read before it runs (`first_find_measured`,
//! `first_find_body.rs`); every other code keeps `=><`. Entry points: `Session::onopenpage_row_asks_forward`,
//! `Session::open_find`.

use super::*;
use al_builtins::record_op::RecordOp;
use al_builtins::value::RtType;

/// The types of the fields the cells' inserts write.
const CODE_10: RtType = RtType::Code(Some(10));
const TEXT_30: RtType = RtType::Text(Some(30));

/// Which rule of this module, if any, asks the open's first OnFindRecord `=>`.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(in crate::pages) enum Forward {
    No,
    PastTheFirstRow,
    OnTheFirstRow(FirstRowAsk),
}

/// What the cells measure of the answer to the first-row `=>` in the shape of this open (`open_find`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(in crate::pages) struct FirstRowAsk {
    /// A false answer is asked again with `=><` (corpus PR 2249, the false-answer cells).
    miss_asks_again: bool,
    /// A true answer may land on the last row of the view (corpus PR 2249, the cells whose OnFindRecord reads the last row).
    last_row_measured: bool,
    /// Rec's buffer is exactly its stored row (`Held::Exactly`): a true answer with no read leaves what a find would.
    buffer_as_stored: bool,
}

/// The one field of Rec's buffer that differs from its stored row in a measured shape (`rec_holds_its_stored_row`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Held {
    /// None: every field as stored.
    Exactly,
    /// An assigned SystemId.
    SystemId,
    /// A count over the counted table's first key field (`Lines` of corpus PR 2249).
    CountFirstKey,
    /// A count over a field outside the counted table's key (`LinesAlt` of corpus PR 2249).
    CountOther,
    /// Another measured field: a Date FlowFilter, a Blob not loaded, a Copy's SystemRowVersion.
    Other,
}

impl Session {
    /// Whether the open's first OnFindRecord of `st` gets `=>` because its OnOpenPage left Rec on a stored row (see the
    /// module header), and by which rule. Not in lookup mode; the caller asks only for a page that declares OnFindRecord.
    pub(super) fn onopenpage_row_asks_forward(&mut self, st: &St) -> Result<Forward, Signal> {
        if st.borrow().lookup || !self.is_list(st) {
            return Ok(Forward::No);
        }
        Ok(if self.onopenpage_left_rec_past_the_first_row(st)? {
            Forward::PastTheFirstRow
        } else if let Some(ask) = self.onopenpage_left_rec_on_the_first_row(st)? {
            Forward::OnTheFirstRow(ask)
        } else {
            Forward::No
        })
    }

    /// The open's first find with `which`. On the first-row rule (`ask`), only the outcomes the cells measure are served; every
    /// other is refused (review round 17), whatever OnFindRecord's body does:
    /// - the view (filters, key, order, marks) as it was before OnFindRecord ran: every cell's body finds within it;
    /// - a true answer with Rec on the row OnOpenPage left it on (corpus PRs 2044, 2072, 2141, 2156 and 2249, `Rec.Find(Which)`
    ///   from the first row), or on the last row of the view where the cells' body reads it (corpus PR 2249: `Rec.FindLast()`
    ///   on a count, `RealList_OpenView_CalcLines` and the other `*_OpenView_CalcLines`, `_SetLines`, `_CalcAlt`, `_SetAlt`,
    ///   and on an assigned SystemId, `*B_OpenView_SetSystemId`; `F:=>=Yes:R3;R:R3;N:1=0;...`, the page on R3);
    /// - a false answer asked again with `=><` (corpus PR 2249, an OnFindRecord that answers false to `=>` on a List opened
    ///   with OpenView: `List_OpenView_SetSystemId` and the other three `*_OpenView_SetSystemId` with an assigned SystemId,
    ///   `F:=>=No:R1;V:0/0/assigned;F:=><=Yes:R1;R:R1;...`; `ListB_OpenView_CalcLines` and the other `*B_OpenView_CalcLines`
    ///   and `*B_OpenView_SetLines` with a count, `F:=>=No:R1;V:1/0/other;F:=><=Yes:R1;...`), which finds the row Rec stood on.
    ///
    /// Only code whose every outcome is one of these takes this rule (`first_find_measured`, read before the call); the checks
    /// below are guards that no served code reaches.
    pub(in crate::pages) fn open_find(
        &mut self,
        st: &St,
        which: &str,
        ask: Option<FirstRowAsk>,
    ) -> Result<bool, Signal> {
        let Some(ask) = ask else {
            return self.nav_find(st, which);
        };
        let rec = self.page_rec(st);
        let before = rec.borrow().clone();
        let stood = self.row_key(&rec)?;
        if self.nav_find(st, which)? {
            self.first_find_kept_view(&before, &rec)?;
            if Self::same_key(&stood, &self.row_key(&rec)?)
                || (ask.last_row_measured && self.on_last_row_of_view(&rec)?)
            {
                return Ok(true);
            }
            return unsupported(
                "an open's first OnFindRecord that answered true to `=>` with Rec on a row no cell measures (not pinned)",
            );
        }
        self.first_find_kept_view(&before, &rec)?;
        if !ask.miss_asks_again {
            return unsupported(
                "an open's first OnFindRecord that answered false to `=>` on the first row of its view, in a shape no cell measures (not pinned)",
            );
        }
        // Not pinned yet: corpus PR 2249 (`onopenpage-first-row-forward-miss-asks-again`).
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OnopenpageFirstRowForwardMissAsksAgain);
        let found = self.nav_find(st, "=><")?;
        self.first_find_kept_view(&before, &rec)?;
        if found && Self::same_key(&stood, &self.row_key(&rec)?) {
            return Ok(true);
        }
        unsupported(
            "an open's first OnFindRecord that answered false to `=>` and then found nothing or another row than the first for `=><` (not pinned)",
        )
    }

    /// Refuses when the first OnFindRecord changed the view of Rec (filters, filter group, key, order, marks) from `before`:
    /// every cell's body finds within the view the open gave it.
    fn first_find_kept_view(&self, before: &RecordState, rec: &Rec) -> Result<(), Signal> {
        let after = rec.borrow();
        let kept = crate::records::same_filters(&before.filters, &after.filters)
            && before.filter_group == after.filter_group
            && before.key == after.key
            && before.adhoc == after.adhoc
            && before.ascending == after.ascending
            && before.field_descending == after.field_descending
            && before.marked_only == after.marked_only
            && before.marks.len() == after.marks.len()
            && before
                .marks
                .iter()
                .zip(&after.marks)
                .all(|(a, b)| Self::same_values(a, b));
        if kept {
            return Ok(());
        }
        unsupported(
            "an open's first OnFindRecord that changed the view of Rec (filters, key, order or marks) (not pinned)",
        )
    }

    /// Whether the OnOpenPage of a page of its own left Rec on a row of its view, with a primary key that is not blank, other than
    /// the first row of the view (the shape of AiListOrderTests.al:851, :871).
    fn onopenpage_left_rec_past_the_first_row(&mut self, st: &St) -> Result<bool, Signal> {
        if st.borrow().host.is_some() || !self.declares(st, "onopenpage") {
            return Ok(false);
        }
        if !self.rec_on_a_stored_row(st)? {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        Ok(!self.on_first_row_of_view(&rec)?)
    }

    /// Rec's primary key is not blank and names a stored row of its view (found on a copy, so Rec does not move).
    fn rec_on_a_stored_row(&mut self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let key = self.row_key(&rec)?;
        let table = self.table(&rec)?;
        let blank: Vec<Value> = table.keys[0]
            .iter()
            .map(|&f| self.default_value(&table.fields[f].ty))
            .collect();
        if Self::same_key(&key, &blank) {
            return Ok(false);
        }
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        Ok(matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".into())])?,
            Value::Boolean(true)
        ))
    }

    /// Rec left on the first row of its view as the page opens, in the shapes corpus PRs 2044 (merged as 01525ff), 2072
    /// (merged as e5f2752), 2141 (merged as 9a79f35) and 2156 (merged as 342302b) measured, none in the corpus pin yet
    /// (2141's and 2156's cells are cited where they are checked: `rec_holds_its_stored_row`, `first_row_route_measured`,
    /// `host_measured`, `later_part`). Lines of
    /// pages/onopenpage-moves-rec/OpenFirstRowWhich.al at e5f2752 on corpus master (2044's cells and 2072's), the same
    /// on 27.5, 28.5 and 29.0: the open's first OnFindRecord gets `=>` (`F:=>=Yes;R:R1;...`) whatever placed Rec on the
    /// first row and whatever the route:
    /// - routes: :814 List_OpenView_FirstRow, :844 List_OpenEdit_FirstRow, :861 List_Run_FirstRow (`Page.Run` behind
    ///   `TestPage.Trap`), :880 List_RunModal_FirstRow (static `Page.RunModal` under a ModalPageHandler), the hosts of
    ///   `first_row_route_measured`; the first open of the page in the session too (:782 List_OpenView_FirstRow_NoWarmOpen),
    ///   so the runner, which does not tell them apart, needs no fact for it;
    /// - sources, on a temporary source: `FindFirst` (:814), `Get` (:918), `Find('-')` (:1065), `FindSet` (:1075),
    ///   `FindLast` and `Next(-1)` twice (:1085), `GetBySystemId` (:1095), Insert alone (:959 one row, :979 R3, R2, R1),
    ///   `FindFirst` in a view of one row (:969), `Find('=')` (:1105), `Rec.Copy(Buffer, true)` with no read on Rec
    ///   (:1115); on a database source `FindFirst` in OnOpenPage (:938) or in OnInit, OnOpenPage leaving Rec or finding
    ///   again (:1125, :1146);
    /// - views: no filter, or on the temporary source `SetRange("No.", 'R2', 'R3')` on the one-field primary key (:928,
    ///   `F:=>=Yes;R:R2;...`).
    ///
    /// The facts every cell shares, each checked: the page unextended with no subscriber, declaring OnOpenPage,
    /// OnFindRecord, OnNextRecord and OnAfterGetRecord and no other trigger but an OnInit on a database source; on a
    /// temporary source its OnOpenPage moved Rec (`onopenpage_kept_rec`); the view in its primary key, ascending in
    /// every field, with no mark; Rec's buffer the stored row (`rec_holds_its_stored_row`), the state every source
    /// above leaves. Served, it gives what the cells measure of the answer in this shape (`FirstRowAsk`, `open_find`).
    fn onopenpage_left_rec_on_the_first_row(&mut self, st: &St) -> Result<Option<FirstRowAsk>, Signal> {
        if !self.page_code_measured(st) || st.borrow().onopenpage_kept_rec || !self.first_row_route_measured(st) {
            return Ok(None);
        }
        let rec = self.page_rec(st);
        let pk = self.table(&rec)?.keys[0].clone();
        let view_measured = {
            let r = rec.borrow();
            let filters_measured = match r.filters.as_slice() {
                [] => true,
                [f] => {
                    r.temporary
                        && f.group == 0
                        && pk == [f.field]
                        && !f.typed_equal_ends
                        && matches!(f.expr, al_builtins::filter::FilterExpr::Range(Some(_), Some(_)))
                }
                _ => false,
            };
            r.key == 0
                && r.ascending
                && r.field_descending == 0
                && filters_measured
                && r.marks.is_empty()
                && !r.marked_only
        };
        // The one route the cells measure a buffer that differs from its stored row on: a List the test opened with
        // OpenView (`rec_holds_its_stored_row`).
        let list_open_view = {
            let s = st.borrow();
            s.host.is_none() && s.opened_by_test && !s.caught_by_trap && s.mode == PageMode::View
        };
        if !view_measured || !self.rec_on_a_stored_row(st)? {
            return Ok(None);
        }
        let Some(held) = self.rec_holds_its_stored_row(&rec, list_open_view)? else {
            return Ok(None);
        };
        if !self.on_first_row_of_view(&rec)? {
            return Ok(None);
        }
        // The cells of corpus PR 2249 are Lists opened with OpenView. Their false answers hold an assigned SystemId or a count
        // over the counted table's first key field; their bodies read the last row on a SystemId or either count.
        let counted = matches!(held, Held::CountFirstKey | Held::CountOther);
        let ask = FirstRowAsk {
            miss_asks_again: list_open_view && matches!(held, Held::SystemId | Held::CountFirstKey),
            last_row_measured: list_open_view && (held == Held::SystemId || counted),
            buffer_as_stored: held == Held::Exactly,
        };
        if !self.first_find_measured(st, ask) {
            return Ok(None);
        }
        // Not pinned yet: corpus PRs 2044, 2072, 2141, 2156 and 2249 (`onopenpage-first-row-find-forward`).
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OnopenpageFirstRowFindForward);
        Ok(Some(ask))
    }

    /// Whether every outcome OnFindRecord's code can reach, read before it runs (`first_find_body`), is one the cells measure
    /// in this shape (`ask`): found with Rec on its row (every cell); found with Rec on the last row where #2249's body reads
    /// it; not found where #2249 asks again, then found on its row for `=><`. Any other code keeps main's `=><`: once it ran
    /// with `=>`, main's path cannot be taken up again (review round 17).
    fn first_find_measured(&self, st: &St, ask: FirstRowAsk) -> bool {
        use super::first_find_body::{Answer, Ask, first_find_outcomes};
        let engine = self.engine();
        let page = st.borrow().object as usize;
        let routine = page_of(&engine, st)
            .triggers
            .iter()
            .find(|(n, _)| n == "onfindrecord")
            .map(|&(_, r)| r);
        let (Some(routine), Some(rec_slot)) = (routine, engine.program.objects[page].rec_slot) else {
            return false;
        };
        let read = |a| first_find_outcomes(&engine.program, page, routine, rec_slot, a).ok();
        let Some(first) = read(Ask::Forward) else {
            return false;
        };
        let mut again = false;
        for o in first {
            let measured = match (o.answer, o.read) {
                // Every cell's find, from the first row; a constant true after a read lands the same way.
                (Answer::Found | Answer::True, true) => !o.moved || ask.last_row_measured,
                // A true answer with no read: Rec as OnOpenPage left it, the stored row only when its buffer is exactly it.
                (Answer::True, false) => ask.buffer_as_stored,
                // A false answer without a find, where #2249 asks again.
                (Answer::Other, false) => {
                    again = true;
                    ask.miss_asks_again
                }
                // A false answer after a find (round 18, HIGH 1): no cell has one.
                _ => false,
            };
            if !measured {
                return false;
            }
        }
        // The `=><` after a false answer finds the row Rec stood on, as every false-answer cell.
        !again
            || read(Ask::Again).is_some_and(|o| {
                o.iter()
                    .all(|o| o.read && !o.moved && matches!(o.answer, Answer::Found | Answer::True))
            })
    }

    /// The page of `st` is unextended with no subscriber and declares OnOpenPage, OnFindRecord, OnNextRecord and
    /// OnAfterGetRecord, and no other trigger but an OnInit on a List over a database source (:1125, :1146; no part of a
    /// cell has one): the triggers of the cells.
    fn page_code_measured(&self, st: &St) -> bool {
        const ROW_TRIGGERS: [&str; 4] = ["onopenpage", "onfindrecord", "onnextrecord", "onaftergetrecord"];
        let database_list = !self.page_rec(st).borrow().temporary && st.borrow().host.is_none();
        let engine = self.engine();
        let triggers = &page_of(&engine, st).triggers;
        let others_measured = triggers
            .iter()
            .all(|(n, _)| ROW_TRIGGERS.contains(&n.as_str()) || (n == "oninit" && database_list));
        drop(engine);
        others_measured && ROW_TRIGGERS.iter().all(|t| self.declares(st, t)) && self.unextended_unsubscribed(st)
    }

    /// Rec's buffer holds its row as stored (found again on a copy), every field (`Held::Exactly`), or one field differs
    /// (which: `Held`), else `None`. The row as stored, every field: what every source of the cells leaves,
    /// a read, an Insert, a shared `Copy`, or a `Copy(Buffer, false)` (OpenFirstRowCopyAndMoves.al, corpus PR 2141, merged
    /// as 9a79f35, :715 RealList_OpenView_CopyNoShareFirstRow). On a List the test opened with OpenView (`list_open_view`),
    /// the one route the cells measure it on, one field may differ, of a kind a cell measured, on a temporary source and
    /// on a database one alike (OpenFirstRowLaterParts.al, corpus PR 2156, merged as 342302b; RealList_* on a database
    /// source, List_* on a temporary one):
    /// - a FlowField of the cells' kind, an Integer `count`, calculated (:1562, :1835) or assigned (:1585, :1858), or a
    ///   FlowFilter of the cells' type, a Date, assigned (:1608, :1881);
    /// - SystemId assigned (:1631, :1904);
    /// - on a temporary source, the SystemRowVersion that a `Copy(Buffer, false)` brought in from another temporary store
    ///   whose Buffer held its stored row (2141 :778 List_OpenView_CopyNoShareFirstRow), while the buffer still holds
    ///   exactly that value, with no method called on it, no read into it and no field of it written since, and the row
    ///   of Rec's own store is not written since (`RecordState::copied_row_version`, `forget_copied_row_version`,
    ///   `copied_row_versions`);
    /// - on a database source, a Blob field as a read leaves it, not loaded and not written since (2156 :1654
    ///   BlobList_OpenView_FirstRow; the runner hands each read its own copy, so it never equals the stored one).
    ///
    /// Two fields that differ, any other field that differs (a field of the table, a primary key assigned with no read,
    /// another FlowField or FlowFilter, another system field, a SystemRowVersion assigned or stale), or a field that
    /// differs on another route, is not measured. Which code made the difference is not a fact: the Which is decided before
    /// the read, from the buffer as it stands then.
    fn rec_holds_its_stored_row(&mut self, rec: &Rec, list_open_view: bool) -> Result<Option<Held>, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        if !matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".into())])?,
            Value::Boolean(true)
        ) {
            return Ok(None);
        }
        let table = self.table(rec)?;
        let (stored, buffer) = (probe.borrow(), rec.borrow());
        // The SystemRowVersion a Copy without sharing brought in, still held, over an own row not written since.
        let version = |fields: &[Value]| crate::stale_rename::row_version(&table, fields);
        let carried = buffer.temporary
            && buffer
                .copied_row_version
                .is_some_and(|(v, own)| version(&buffer.fields) == Some(v) && version(&stored.fields) == Some(own));
        let differs: Vec<usize> = (0..table.fields.len())
            .filter(|&i| !Self::same_values(&stored.fields[i..=i], &buffer.fields[i..=i]))
            .collect();
        let engine = self.engine();
        let schema = engine.program.objects[table.object as usize].table.as_ref();
        // The cells' FlowField counts the rows of another table keyed by a Code[10] and an Integer field, whose Code[10]
        // field the one condition ties to Rec's one-field Code[10] primary key: its first key field (`count("LT OFX Other"
        // where("Row No." = field("No.")))`, #2156 :1562, :1585) or a field outside its key (`count("LT OFY Other"
        // where("Alt No." = field("No.")))`, corpus PR 2249 `*_OpenView_CalcAlt`, `*_OpenView_SetAlt`).
        let flow_measured = |i: usize| {
            schema.and_then(|s| s.fields.get(i)).is_some_and(|f| match &f.calc {
                Some(c) => {
                    c.method == al_ir::CalcMethod::Count
                        && !c.negate
                        && f.ty == al_builtins::value::RtType::Integer
                        && c.table != table.object as usize
                        && matches!(c.conds.as_slice(), [al_ir::CalcCond { field: target, value: al_ir::CalcValue::Field(k) }]
                            if table.keys[0] == [*k]
                                && stored_field_is(&engine.program, table.object as usize, *k, &CODE_10)
                                && stored_field_is(&engine.program, c.table, *target, &CODE_10)
                                && keyed_as_counted(&engine.program, c.table))
                }
                None => f.flow_filter && f.ty == al_builtins::value::RtType::Date,
            })
        };
        let measured = |i: usize| {
            let f = &table.fields[i];
            match &buffer.fields[i] {
                Value::Blob(b) if !buffer.temporary => {
                    let b = b.borrow();
                    !b.loaded && !b.written
                }
                _ => {
                    (!f.stored && flow_measured(i))
                        || f.id == crate::hostvalues::SYSTEM_ID
                        || (carried && f.id == crate::hostvalues::SYSTEM_ROW_VERSION)
                }
            }
        };
        // Which measured field it is: SystemId, or a count whose one condition targets the counted table's first key field
        // (`Lines` of corpus PR 2249) or another field (`LinesAlt`).
        let held = |i: usize| {
            if table.fields[i].id == crate::hostvalues::SYSTEM_ID {
                return Held::SystemId;
            }
            let calc = schema.and_then(|s| s.fields.get(i)).and_then(|f| f.calc.as_ref());
            match calc.map(|c| (c.method, c.table, c.conds.as_slice())) {
                Some((al_ir::CalcMethod::Count, counted, [al_ir::CalcCond { field: target, .. }])) => {
                    if first_key_field(&engine.program, counted) == Some(*target) {
                        Held::CountFirstKey
                    } else {
                        Held::CountOther
                    }
                }
                _ => Held::Other,
            }
        };
        Ok(match differs.as_slice() {
            [] => Some(Held::Exactly),
            [i] if list_open_view && measured(*i) => Some(held(*i)),
            _ => None,
        })
    }

    /// What a `Copy(Source, false)` of record `s` into record `d` (before its fields move) keeps for
    /// `rec_holds_its_stored_row`: with both temporary, in two stores, and `s` holding its stored row exactly (as the
    /// FindFirst of :778 leaves it), the SystemRowVersion it brings in and the version of that row in `d`'s own store.
    pub(crate) fn copied_row_versions(
        &self,
        t: &al_data::TableDef,
        s: &RecordState,
        d: &RecordState,
        share: bool,
    ) -> Option<(i64, i64)> {
        use al_data::Store;
        let (Some(from), Some(own)) = (s.temp_id.as_ref().map(|i| i.id()), d.temp_id.as_ref().map(|i| i.id())) else {
            return None;
        };
        if share || from == own {
            return None;
        }
        let pk = t.primary_key(&s.fields);
        let stored = |id: u64| self.temps.get(&id).and_then(|m| m.get(&self.cx, t, &pk).ok().flatten());
        let source_row = stored(from)?;
        if !Self::same_values(&source_row, &s.fields) {
            return None;
        }
        let own_row = stored(own)?;
        let version = |fields: &[Value]| crate::stale_rename::row_version(t, fields);
        Some((version(&s.fields)?, version(&own_row)?))
    }

    /// The open of `st` is one of the measured routes: a List of its own opened by the test's OpenView or OpenEdit, by
    /// a trapped static `Page.Run(Id)` or by a static `Page.RunModal(Id)` whose result is not used, in the open's own
    /// read; or a ListPart without a SubPageLink, at its first fill after its own OnOpenPage, in a plain Card over a
    /// temporary source that the test opened with OpenView and that stands on a row (:899 Host_OpenView_PartFirstRow),
    /// with the host code and controls of `host_measured`. The part over a temporary source or over a database table
    /// (OpenFirstRowLaterParts.al, corpus PR 2156, merged as 342302b, :1316 RealPartHostTwoParts_OpenView_PlainLaterPart
    /// and the other RealPartHost cells); its own open wrote no database row, as in every cell.
    fn first_row_route_measured(&self, st: &St) -> bool {
        let page_type = self.engine.object_facts[st.borrow().object as usize].page_type.clone();
        let host = st.borrow().host.clone();
        let Some((host, control)) = host else {
            let s = st.borrow();
            let route = (s.opened_by_test && !s.caught_by_trap && matches!(s.mode, PageMode::View | PageMode::Edit))
                || (s.caught_by_trap && s.trapped_run == Some(crate::pages::PageRunCall::StaticWithoutRecord))
                || (s.modal && s.modal_run == ModalRun::Static && !s.static_run_record);
            return page_type == Some(al_ir::PageType::List) && s.before_first_open_row && route;
        };
        let Some(host) = host.upgrade() else { return false };
        let h = host.borrow();
        // No database write by the part's own open (and no OnInit on it, `page_code_measured`): no cell writes there. A later
        // part's code is held to the measured bodies, database writes among them (`later_part_code`).
        st.borrow().part_first_fill == Some(0)
            && matches!(&page_type, Some(al_ir::PageType::Other(t)) if t == "listpart")
            && self.engine.object_facts[h.object as usize].page_type == Some(al_ir::PageType::Card)
            && h.host.is_none()
            && h.opened_by_test
            && h.mode == PageMode::View
            // On no row the runner reads no row of the part (`page_first_row_from`, the pinned
            // PartLineBeforeHostKey.al:1797), so no Which is asked, though :989 HostNoRow_OpenView_PartFirstRow measures a
            // read from `=>` there.
            && h.cursor == Cursor::Row
            && self.page_rec(&host).borrow().temporary
            && self.unextended_unsubscribed(&host)
            && self.object_source_table(st.borrow().object as usize).is_some_and(|table| {
                let first = FirstPart { temporary: self.page_rec(st).borrow().temporary, table };
                self.host_measured(h.object as usize, control, first)
            })
    }

    /// The host (object `object`) of the part in control `control` has the code and controls of the cells. Triggers: at
    /// most an OnOpenPage that inserts the host's own row and calls nothing (`HOST_OPEN`: :899 and every host of 2072,
    /// 2141 and 2156) and an OnAfterGetRecord with an empty body (:1008); no OnOpenPage (:989) leaves the host on no row.
    /// Its table runs no trigger and nothing subscribes to it. Controls (`plain_control`): fields bound to a normal field
    /// of Rec (`binds_a_stored_field`); the part, unlinked; after it, other unlinked parts
    /// (`later_part`) each of a kind measured next to the first part (`later_parts_measured`). Host code that runs before the part's first fill
    /// (a host OnAfterGetRecord with code, a field expression) is not served: there :1027 and :1046 measure a Get and a
    /// `CurrPage.Update(false)` of the part from the host's OnAfterGetRecord, and :1167 that Update from a field
    /// expression, whose reads the runner does not give yet.
    fn host_measured(&self, object: usize, control: usize, first: FirstPart) -> bool {
        use crate::pages::pinned_body::{Names, routine_text};
        const HOST_OPEN: &str = "begin Rec.Init(); Rec.\"No.\" := '«a»'; Rec.Insert(); end";
        let Some(table) = self.object_source_table(object) else {
            return false;
        };
        let program = &self.engine.program;
        let o = &program.objects[object];
        let Some(page) = o.page.as_ref() else { return false };
        let empty = |r: usize| {
            o.routines[r]
                .body
                .stmts()
                .iter()
                .all(|s| matches!(s, al_ir::Stmt::Pos(_)))
        };
        let inserts_its_row = |r: usize| {
            let mut callees = Vec::new();
            routine_text(program, object, r, &mut callees)
                .is_some_and(|t| callees.is_empty() && Names::default().line_is(&t, HOST_OPEN))
        };
        let triggers_measured = page
            .triggers
            .iter()
            .all(|(n, r)| (n == "onopenpage" && inserts_its_row(*r)) || (n == "onaftergetrecord" && empty(*r)));
        let unlinked = |c: &al_ir::Control| c.part_link.as_ref().is_none_or(|l| l.entries.is_empty());
        let mut later = Vec::new();
        for (i, c) in page.controls.iter().enumerate() {
            let measured = plain_control(c)
                && match c.kind {
                    al_ir::ControlKind::Group => true,
                    al_ir::ControlKind::Field => self.binds_a_stored_field(table, c),
                    al_ir::ControlKind::Part if unlinked(c) && i == control => true,
                    al_ir::ControlKind::Part if unlinked(c) && i > control => c
                        .part_page
                        .and_then(|p| self.later_part(p, first))
                        .map(|k| later.push(k))
                        .is_some(),
                    _ => false,
                };
            if !measured {
                return false;
            }
        }
        // The host's insert raises its table's events (`records.rs`), whose subscribers would run before the part's write
        // count starts: no cell has one, nor a trigger on that table.
        triggers_measured
            && self.table_runs_no_trigger(table)
            && self.table_declares(table, &[("No.", CODE_10)], &["No."])
            && later_parts_measured(first.temporary, &later)
    }

    /// The kind of a later part's page (object `object`) when it is one the cells measured (lines of
    /// OpenFirstRowCopyAndMoves.al, corpus PR 2141, merged as 9a79f35, and of OpenFirstRowLaterParts.al, corpus PR 2156,
    /// merged as 342302b, on corpus master; each 2156 line names the cell with the first part over a temporary table, then
    /// the one over a database table), each page with the code its cells ran (`later_part_code`):
    /// - a ListPart over a temporary source with a repeater and any measured body (2141 :836, :857, :878; 2156 :1296 -
    ///   :1418, :1478 - :1518, :1674, :1743 - :1789);
    /// - a CardPart over a temporary source, no repeater, the Insert of its own row (2156 :1438 / :1697);
    /// - a ListPart over a database table other than the first part's, with a repeater and no code (2156 :1458 / :1720).
    ///
    /// Each declares no property but the plain ones and SourceTableTemporary; its controls are a repeater, groups and fields
    /// of Rec (`plain_control`); its table runs no trigger; nothing subscribes to it; it has no procedure and no trigger but
    /// OnOpenPage; its extensions, of its own app, declare no property and only triggers. Its OnOpenPage runs before the
    /// measured part's first fill (`open_parts`), and what it writes the first part may read there (2156 :1339 `R:R4` in
    /// the first find); BC asks `=>` all the same.
    fn later_part(&self, object: usize, first: FirstPart) -> Option<LaterPart> {
        let table = self.object_source_table(object)?;
        let engine = self.engine();
        let objects = &engine.program.objects;
        let o = &objects[object];
        let p = o.page.as_ref()?;
        let page_type =
            |name: &str| matches!(&engine.object_facts[object].page_type, Some(al_ir::PageType::Other(t)) if t == name);
        let temporary = o
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("sourcetabletemporary") && v.trim().eq_ignore_ascii_case("true"));
        let properties = o.properties.iter().all(|(k, _)| {
            let k = k.to_ascii_lowercase();
            crate::pages::pinned_shape::PLAIN_PROPERTIES.contains(&k.as_str()) || k == "sourcetabletemporary"
        });
        let controls = p.controls.iter().all(|c| {
            plain_control(c)
                && match c.kind {
                    al_ir::ControlKind::Repeater | al_ir::ControlKind::Group => {
                        c.owner.is_none() && c.binding == al_ir::Binding::None
                    }
                    al_ir::ControlKind::Field => self.binds_a_stored_field(table, c),
                    _ => false,
                }
        });
        // Beside its triggers, an extension holds only the routines the lowering makes for a control's source
        // (`__source_*`, al-sema `pages::synthetic_name`), which a control bound to a field of Rec never runs.
        let extensions_of_its_app = p.extensions.iter().all(|e| {
            objects[*e].app == o.app
                && objects[*e].properties.is_empty()
                && (objects[*e].routines.iter()).all(|r| r.is_trigger || r.name.starts_with("__source"))
        });
        let repeater = p.controls.iter().any(|c| c.kind == al_ir::ControlKind::Repeater);
        let triggers = o.routines.iter().all(|r| r.is_trigger)
            && p.triggers.iter().all(|(n, _)| n == "onopenpage")
            && p.ext_triggers.iter().all(|(n, _, _)| n == "onopenpage");
        let page_measured = self.table_runs_no_trigger(table)
            && properties
            && controls
            && extensions_of_its_app
            && triggers
            && !engine.events.any_subscriber_of(object);
        if !page_measured {
            return None;
        }
        let body = self.later_part_code(object, first)?;
        // The Insert of its own row writes "No." as the cells' tables declare it.
        if body != Body::None && !self.table_declares(table, &[("No.", CODE_10)], &["No."]) {
            return None;
        }
        match (page_type("listpart"), page_type("cardpart"), temporary, body) {
            (true, _, true, Body::None) => None,
            (true, _, true, body) if repeater => Some(LaterPart::List(body)),
            (_, true, true, Body::Plain) if !repeater && p.extensions.is_empty() => Some(LaterPart::Card),
            (true, _, false, Body::None) if repeater && table != first.table => Some(LaterPart::DatabaseList),
            _ => None,
        }
    }

    /// The code of a later part (object `object`) when it reads, line for line (`pinned_body`), as one of the measured
    /// bodies (lines as at `later_part`): no code (2156 :1458); its own OnOpenPage the Insert of its own row (2141 :836;
    /// 2156 :1296), with a SetFlag (2141 :857), an Insert of R4 into the first part's table (2156 :1339), an Insert into
    /// another table (2156 :1367 / :1392) or `CurrPage.Update(false)` (2156 :1418 / :1674); beside that Insert, a SetFlag
    /// in its one extension, which adds no control (2141 :878), or an AddFlag in each of its extensions (2156 :1478 /
    /// :1743 two, :1498 / :1766 three), the one extension adding a field (2156 :1518 / :1789). The procedures they call are
    /// those of a SingleInstance codeunit, declared as in the cells (`declared_callees_are`), and every table a body or
    /// those procedures declare a record of runs no trigger and is the first part's table for the R4 body and another one
    /// for the Insert into another table, as in the cells. Any other code (a Modify, a Delete, a Commit, a Message, another
    /// CurrPage call, ...) is not served. Which first part each body was measured next to is `later_parts_measured`'s.
    fn later_part_code(&self, object: usize, first: FirstPart) -> Option<Body> {
        use crate::pages::pinned_body::{Names, declared_callees_are, routine_text};
        const OWN: [(&str, Body); 5] = [
            ("begin Rec.Init(); Rec.\"No.\" := 'B1'; Rec.Insert(); end", Body::Plain),
            (
                "var «V»: Codeunit \"«T»\"; begin Rec.Init(); Rec.\"No.\" := 'B1'; Rec.Insert(); «V».SetFlag('B'); end",
                Body::SetFlag,
            ),
            (
                "var «W»: Record \"«R»\"; «V»: Codeunit \"«T»\"; begin Rec.Init(); Rec.\"No.\" := 'B1'; Rec.Insert(); \
                 «V».Insert(«W», 'R4', 'delta'); end",
                Body::InsertIntoFirstTable,
            ),
            (
                "var «V»: Codeunit \"«T»\"; begin Rec.Init(); Rec.\"No.\" := 'B1'; Rec.Insert(); «V».InsertOther('B1', 10); end",
                Body::InsertIntoOtherTable,
            ),
            (
                "begin Rec.Init(); Rec.\"No.\" := 'B1'; Rec.Insert(); CurrPage.Update(false); end",
                Body::Update,
            ),
        ];
        const SET_FLAG: &str = "var «V»: Codeunit \"«T»\"; begin «V».SetFlag('B'); end";
        const ADD_FLAG: &str = "var «V»: Codeunit \"«T»\"; begin «V».AddFlag('«a»'); end";
        const FLAG: &[&str] = &["var Flag: Text"];
        const CALLEES: [(&str, &[&str]); 4] = [
            ("\"«T»\".SetFlag(NewFlag: Text): begin Flag := NewFlag; end", FLAG),
            (
                "\"«T»\".AddFlag(Letter: Text): begin Flag := (Flag + Letter); end",
                FLAG,
            ),
            (
                "\"«T»\".Insert(var Row: Record \"«R»\"; No: Code[10]; RowName: Text[30]): begin Row.Init(); \
                 Row.\"No.\" := No; Row.\"Name\" := RowName; Row.Insert(); end",
                &[],
            ),
            (
                "\"«T»\".InsertOther(RowNo: Code[10]; LineNo: Integer): var Other: Record \"«O»\"; begin Other.Init(); \
                 Other.\"Row No.\" := RowNo; Other.\"Line No.\" := LineNo; Other.Insert(); end",
                &[],
            ),
        ];
        let engine = self.engine();
        let program = &engine.program;
        let p = program.objects[object].page.as_ref()?;
        let mut callees = Vec::new();
        let mut routines: Vec<(usize, usize)> = p.triggers.iter().map(|(_, r)| (object, *r)).collect();
        routines.extend(p.ext_triggers.iter().map(|(_, e, r)| (*e, *r)));
        let own: Vec<_> = p
            .triggers
            .iter()
            .map(|(_, r)| routine_text(program, object, *r, &mut callees))
            .collect();
        let ext: Vec<_> = p
            .ext_triggers
            .iter()
            .map(|(_, e, r)| routine_text(program, *e, *r, &mut callees))
            .collect();
        let mut names = Names::default();
        // Each extension's own names: AddFlag's letter differs from one to the next.
        let every_ext_is = |want: &str| {
            ext.iter()
                .all(|e| e.as_deref().is_some_and(|e| Names::default().line_is(e, want)))
        };
        let no_ext_control = p.controls.iter().all(|c| c.owner.is_none());
        let body = match own.as_slice() {
            [] if ext.is_empty() => Body::None,
            [Some(o)] if ext.is_empty() => OWN.iter().find(|(w, _)| names.line_is(o, w))?.1,
            [Some(o)] if names.line_is(o, OWN[0].0) => {
                if ext.len() == 1 && no_ext_control && every_ext_is(SET_FLAG) {
                    Body::SetFlagExtension
                } else if (ext.len() == 1 || no_ext_control) && every_ext_is(ADD_FLAG) {
                    Body::AddFlagExtensions
                } else {
                    return None;
                }
            }
            _ => return None,
        };
        routines.extend(callees.iter().copied());
        let tables = self.record_tables(&routines)?;
        // The tables the writes go to, declared as the cells' (LT OFX Row for R4, LT OFX Other for the other row).
        let targets = match body {
            Body::InsertIntoFirstTable => {
                tables.iter().all(|t| *t == first.table)
                    && self.table_declares(first.table, &[("No.", CODE_10), ("Name", TEXT_30)], &["No."])
            }
            Body::InsertIntoOtherTable => tables.iter().all(|t| {
                *t != first.table
                    && self.table_declares(
                        *t,
                        &[("Row No.", CODE_10), ("Line No.", RtType::Integer)],
                        &["Row No.", "Line No."],
                    )
            }),
            _ => true,
        };
        let measured = targets
            && declared_callees_are(&engine, &callees, &CALLEES, &mut names)
            && callees.iter().all(|(c, _)| engine.object_facts[*c].single_instance)
            && tables.iter().all(|t| self.table_runs_no_trigger(*t));
        measured.then_some(body)
    }

    /// Table `table` declares each field of `written` (name, type) as a normal field, a primary key of exactly the fields
    /// `key`, and no InitValue or AutoIncrement on any field: the declarations that decide what a matched Insert stores, as
    /// the cells' tables have them (OpenFirstRowLaterParts.al LT OFX Row, LT OFX Other; review of al-runner PR 10506, rounds
    /// 15 and 16).
    fn table_declares(&self, table: usize, written: &[(&str, RtType)], key: &[&str]) -> bool {
        let engine = self.engine();
        let Some(t) = engine.program.objects[table].table.as_ref() else {
            return false;
        };
        let named = |n: &str| t.fields.iter().find(|f| f.name.eq_ignore_ascii_case(n));
        written
            .iter()
            .all(|(n, ty)| named(n).is_some_and(|f| f.stored && f.ty == *ty))
            && t.keys.first().is_some_and(|k| {
                k.len() == key.len()
                    && k.iter()
                        .zip(key)
                        .all(|(&i, n)| t.fields[i].name.eq_ignore_ascii_case(n))
            })
            && t.fields
                .iter()
                .all(|f| f.init.is_none() && f.init_text.is_none() && !f.auto_increment)
    }

    /// Control `c` of a page over table `table` is bound to a normal field of Rec, of a type the cells bind (Code, Text,
    /// Integer): showing it reads nothing more (a FlowField would be calculated as the row is shown, `rows.rs`).
    fn binds_a_stored_field(&self, table: usize, c: &al_ir::Control) -> bool {
        use al_builtins::value::RtType;
        let al_ir::Binding::Field(pos) = c.binding else {
            return false;
        };
        let engine = self.engine();
        let field = engine.program.objects[table]
            .table
            .as_ref()
            .and_then(|t| t.fields.get(pos));
        field.is_some_and(|f| {
            f.stored && f.calc.is_none() && matches!(f.ty, RtType::Code(_) | RtType::Text(_) | RtType::Integer)
        })
    }

    /// The tables that routines `routines` (object, routine) declare a record of, as a local or a parameter: the bodies of
    /// `later_part_code` write those tables.
    fn record_tables(&self, routines: &[(usize, usize)]) -> Option<Vec<usize>> {
        let engine = self.engine();
        let mut tables = Vec::new();
        for &(o, r) in routines {
            let routine = engine.program.objects[o].routines.get(r)?;
            tables.extend(routine.locals.iter().filter_map(|l| match l.ty {
                al_builtins::value::RtType::Record(t, _) => Some(t as usize),
                _ => None,
            }));
        }
        Some(tables)
    }
}

/// The first part of a host, as its later parts' cells relate to it: over a temporary source or a database table, and which.
#[derive(Clone, Copy)]
struct FirstPart {
    temporary: bool,
    table: usize,
}

/// The code of a later part, by the measured body it reads as (`later_part_code`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Body {
    None,
    Plain,
    SetFlag,
    SetFlagExtension,
    InsertIntoFirstTable,
    InsertIntoOtherTable,
    Update,
    AddFlagExtensions,
}

/// A later part's page as a cell measured it (`later_part`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum LaterPart {
    List(Body),
    Card,
    DatabaseList,
}

/// The later parts `later` next to a first part over a temporary source (`first_temporary`) or a database table: each of
/// a kind a cell measured next to that first part. Next to a temporary one every kind but the R4 writer (:1186; 2141 :836
/// to :878; the 2156 cells with that first part); next to one over a database table every kind but the SetFlag ones (the
/// RealPartHost cells of 2156). How many there are is a count, never a shape (CLAUDE.md, hard rule 3): none, one, two and
/// three read the same (:899, :1186, 2141 :900, :919), so any number of them, of any of those kinds, is served (review of
/// al-runner PR 10506, round 14). Two later parts that write one shared state are not a count: the order of their writes
/// decides what it holds (a SetFlag then an AddFlag leave `Ba`, the other order `B`), and each cell has one writer of the
/// flag, so at most one later part writes it (round 15).
fn later_parts_measured(first_temporary: bool, later: &[LaterPart]) -> bool {
    let writes_the_flag = |k: &&LaterPart| {
        matches!(
            k,
            LaterPart::List(Body::SetFlag | Body::SetFlagExtension | Body::AddFlagExtensions)
        )
    };
    later.iter().filter(writes_the_flag).count() <= 1
        && later.iter().all(|k| match k {
            LaterPart::List(Body::InsertIntoFirstTable) => !first_temporary,
            LaterPart::List(Body::SetFlag | Body::SetFlagExtension) => first_temporary,
            _ => true,
        })
}

/// The first field of the primary key of table `table`.
fn first_key_field(program: &al_ir::Program, table: usize) -> Option<usize> {
    program
        .objects
        .get(table)?
        .table
        .as_ref()?
        .keys
        .first()?
        .first()
        .copied()
}

/// Table `table` has the primary key of the cells' counted tables: a Code[10] field and an Integer field (LT OFX Other,
/// LT OFY Other: `key(PK; "Row No.", "Line No.")`; review of al-runner PR 10506, round 16).
fn keyed_as_counted(program: &al_ir::Program, table: usize) -> bool {
    let key = program
        .objects
        .get(table)
        .and_then(|o| o.table.as_ref())
        .and_then(|t| t.keys.first());
    matches!(key.map(Vec::as_slice), Some(&[code, integer])
        if stored_field_is(program, table, code, &CODE_10) && stored_field_is(program, table, integer, &RtType::Integer))
}

/// Field `field` of table `table` is a normal field of type `ty`.
fn stored_field_is(program: &al_ir::Program, table: usize, field: usize, ty: &RtType) -> bool {
    program
        .objects
        .get(table)
        .and_then(|o| o.table.as_ref())
        .and_then(|t| t.fields.get(field))
        .is_some_and(|f| f.stored && f.ty == *ty)
}

/// A control as every cell writes it: no trigger, and no property but a literal ApplicationArea, of its own or from an
/// extension's `modify` (no Visible, Enabled, Editable or Caption: no cell sets one).
fn plain_control(c: &al_ir::Control) -> bool {
    c.triggers.is_empty()
        && c.ext_triggers.is_empty()
        && c.caption_modifies.is_empty()
        && c.ext_replaced.is_empty()
        && c.props
            .iter()
            .all(|(k, v)| k == "applicationarea" && matches!(v, al_ir::PropVal::Lit(_)))
}
