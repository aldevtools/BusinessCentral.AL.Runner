//! The Which of the first OnFindRecord of an open whose OnOpenPage left Rec on a row of its view (al-runner issue 10481).
//!
//! A page that declares OnFindRecord is asked `=><` when it opens (`page_first_row`). When its own code (OnOpenPage, or
//! OnInit on a database source) left Rec on a stored row it is asked `=>` instead, in two shapes:
//! - pinned: a List (no host) whose Rec is past the first row of its view (pages/list-order/AiListOrderTests.al:851, :871):
//!   `onopenpage_left_rec_past_the_first_row`;
//! - assumed until corpus PRs 2044 (merged as 01525ff), 2072 (merged as e5f2752) and 2141 are in the corpus pin
//!   (`onopenpage-first-row-find-forward`): Rec on the first row of its view, in the cells those probes measured
//!   (`onopenpage_left_rec_on_the_first_row`).
//!
//! Every other shape with Rec on the first row keeps `=><`, main's answer, until a probe measures it. Entry point:
//! `Session::onopenpage_row_asks_forward`.

use super::*;
use al_builtins::record_op::RecordOp;

impl Session {
    /// Whether the open's first OnFindRecord of `st` gets `=>` because its OnOpenPage left Rec on a stored row (see the
    /// module header). Not in lookup mode; the caller asks only for a page that declares OnFindRecord.
    pub(super) fn onopenpage_row_asks_forward(&mut self, st: &St) -> Result<bool, Signal> {
        if st.borrow().lookup || !self.is_list(st) {
            return Ok(false);
        }
        Ok(self.onopenpage_left_rec_past_the_first_row(st)? || self.onopenpage_left_rec_on_the_first_row(st)?)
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
    /// (merged as e5f2752) and 2141 measured, none in the corpus pin yet (2141's cells are cited where they are checked:
    /// `rec_holds_its_stored_row`, `host_measured`, `later_part_measured`). Lines of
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
    /// above leaves.
    fn onopenpage_left_rec_on_the_first_row(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.page_code_measured(st) || st.borrow().onopenpage_kept_rec || !self.first_row_route_measured(st) {
            return Ok(false);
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
        let served = view_measured
            && self.rec_on_a_stored_row(st)?
            && self.rec_holds_its_stored_row(&rec)?
            && self.on_first_row_of_view(&rec)?;
        if served {
            // Not pinned yet: corpus PRs 2044, 2072 and 2141 (`onopenpage-first-row-find-forward`).
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::OnopenpageFirstRowFindForward);
        }
        Ok(served)
    }

    /// The page of `st` is unextended with no subscriber and declares OnOpenPage, OnFindRecord, OnNextRecord and
    /// OnAfterGetRecord, and no other trigger but an OnInit on a database source (:1125, :1146): the triggers of the cells.
    fn page_code_measured(&self, st: &St) -> bool {
        const ROW_TRIGGERS: [&str; 4] = ["onopenpage", "onfindrecord", "onnextrecord", "onaftergetrecord"];
        let temporary = self.page_rec(st).borrow().temporary;
        let engine = self.engine();
        let triggers = &page_of(&engine, st).triggers;
        let others_measured = triggers
            .iter()
            .all(|(n, _)| ROW_TRIGGERS.contains(&n.as_str()) || (n == "oninit" && !temporary));
        drop(engine);
        others_measured && ROW_TRIGGERS.iter().all(|t| self.declares(st, t)) && self.unextended_unsubscribed(st)
    }

    /// Rec's buffer holds its row as stored (found again on a copy), every field equal, FlowFields, FlowFilters and
    /// system fields too: what every source of the cells leaves, a read, an Insert, a shared `Copy`, or a `Copy(Buffer,
    /// false)` (OpenFirstRowCopyAndMoves.al at 25ff25fa, corpus PR 2141, :715 RealList_OpenView_CopyNoShareFirstRow).
    /// One difference is measured: on a temporary source, the SystemRowVersion that a `Copy(Buffer, false)` brought in
    /// from another temporary store whose Buffer held its stored row (:778 List_OpenView_CopyNoShareFirstRow), while the
    /// buffer still holds exactly that value, with no method called on it, no read into it and no field of it written
    /// since, and the row of Rec's own store is not written since (`RecordState::copied_row_version`,
    /// `forget_copied_row_version`, `copied_row_versions`). A stale or assigned SystemRowVersion, before or after the
    /// Copy, a buffer read or changed since (a field assigned or validated, a FlowField calculated, any other method,
    /// the record assigned), or a primary key assigned with no read, is not measured.
    fn rec_holds_its_stored_row(&mut self, rec: &Rec) -> Result<bool, Signal> {
        let probe = Rc::new(RefCell::new(rec.borrow().clone()));
        self.ret_used = true;
        if !matches!(
            self.record_op(RecordOp::Find, &probe, &mut [Value::Text("=".into())])?,
            Value::Boolean(true)
        ) {
            return Ok(false);
        }
        let table = self.table(rec)?;
        let (stored, buffer) = (probe.borrow(), rec.borrow());
        // The SystemRowVersion a Copy without sharing brought in, still held, over an own row not written since.
        let version = |fields: &[Value]| crate::stale_rename::row_version(&table, fields);
        let carried = buffer.temporary
            && buffer
                .copied_row_version
                .is_some_and(|(v, own)| version(&buffer.fields) == Some(v) && version(&stored.fields) == Some(own));
        Ok(table.fields.iter().enumerate().all(|(i, f)| {
            (carried && f.id == crate::hostvalues::SYSTEM_ROW_VERSION)
                || Self::same_values(&stored.fields[i..=i], &buffer.fields[i..=i])
        }))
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
    /// read; or a ListPart over a temporary source without a SubPageLink, at its first fill after its own OnOpenPage,
    /// in a plain Card over a temporary source that the test opened with OpenView and that stands on a row (:899
    /// Host_OpenView_PartFirstRow), with the host code and controls of `host_measured`, and no database write since the
    /// host began to open its parts.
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
        // No database write since the host began to open its parts (a later part's code is held to the measured bodies by
        // `later_part_measured`; corpus PR 2156 measures a database write there, :1103, :1127, :1148).
        st.borrow().part_first_fill == Some(self.tx.write_counts.all)
            // The part over a temporary source, as in every host cell (corpus PR 2156 :1083 measures one over a database
            // table).
            && self.page_rec(st).borrow().temporary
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
            && self.host_measured(h.object as usize, control)
    }

    /// The host (object `object`) of the part in control `control` has the code and controls of the cells. Triggers: at
    /// most an OnOpenPage and an OnAfterGetRecord with an empty body (:899 one OnOpenPage that inserts the host's row;
    /// :989 none; :1008 that OnOpenPage and an empty OnAfterGetRecord). Controls: fields bound to a field of Rec, with
    /// no trigger and no property given by an expression; the part, unlinked; after it, other unlinked parts
    /// (`later_part_measured`), any number: none, one, two and three read the same (:899, :1186
    /// HostTwoParts_OpenView_PartFirstRow; OpenFirstRowCopyAndMoves.al at 25ff25fa, corpus PR 2141, :900
    /// HostThreeParts_OpenView_PartFirstRow, :919 HostFourParts_OpenView_PartFirstRow). Host code that runs before the
    /// part's first fill (a host OnAfterGetRecord with code, a field expression) is not served: there :1027 and :1046
    /// measure a Get and a `CurrPage.Update(false)` of the part from the host's OnAfterGetRecord, and :1167 that Update
    /// from a field expression, whose reads the runner does not give yet.
    fn host_measured(&self, object: usize, control: usize) -> bool {
        let objects = &self.engine.program.objects;
        let o = &objects[object];
        let Some(page) = o.page.as_ref() else { return false };
        let empty = |r: usize| {
            o.routines[r]
                .body
                .stmts()
                .iter()
                .all(|s| matches!(s, al_ir::Stmt::Pos(_)))
        };
        let triggers_measured = page
            .triggers
            .iter()
            .all(|(n, r)| n == "onopenpage" || (n == "onaftergetrecord" && empty(*r)));
        let unlinked = |c: &al_ir::Control| c.part_link.as_ref().is_none_or(|l| l.entries.is_empty());
        let controls_measured = page.controls.iter().enumerate().all(|(i, c)| {
            let plain = c.triggers.is_empty()
                && c.ext_triggers.is_empty()
                && c.props.iter().all(|(_, v)| matches!(v, al_ir::PropVal::Lit(_)));
            plain
                && match c.kind {
                    al_ir::ControlKind::Group => true,
                    al_ir::ControlKind::Field => matches!(c.binding, al_ir::Binding::Field(_)),
                    al_ir::ControlKind::Part => {
                        unlinked(c)
                            && (i == control
                                || (i > control && c.part_page.is_some_and(|p| self.later_part_measured(p))))
                    }
                    _ => false,
                }
        });
        triggers_measured && controls_measured
    }

    /// A later part's page (object `object`) is as the cells' second part: a ListPart over a temporary source whose
    /// table runs no trigger, declaring no property but the plain ones and SourceTableTemporary; a repeater and fields
    /// of Rec, with no trigger and no property given by an expression; no subscriber; no procedure, and no trigger but
    /// OnOpenPage, of its own or of at most one page extension of its own app that adds no control and no procedure;
    /// that code one of the measured bodies (`later_part_code_measured`). Its OnOpenPage runs before the measured
    /// part's first fill (`open_parts`), and what it writes the first part may read there; BC asks `=>` all the same
    /// (OpenFirstRowCopyAndMoves.al at 25ff25fa, corpus PR 2141, :836 HostTwoParts_OpenView_PlainSecondPart, :857
    /// _SecondPartWritesFlag and :878 _SecondPartExtensionWritesFlag, `F:=>=Yes@B`).
    fn later_part_measured(&self, object: usize) -> bool {
        let table_measured = self
            .object_source_table(object)
            .is_some_and(|t| self.table_runs_no_trigger(t));
        let engine = self.engine();
        let objects = &engine.program.objects;
        let o = &objects[object];
        let Some(p) = o.page.as_ref() else { return false };
        let listpart =
            matches!(&engine.object_facts[object].page_type, Some(al_ir::PageType::Other(t)) if t == "listpart");
        let temporary = o
            .properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("sourcetabletemporary") && v.trim().eq_ignore_ascii_case("true"));
        let properties = o.properties.iter().all(|(k, _)| {
            let k = k.to_ascii_lowercase();
            crate::pages::pinned_shape::PLAIN_PROPERTIES.contains(&k.as_str()) || k == "sourcetabletemporary"
        });
        let controls = p.controls.iter().all(|c| {
            c.owner.is_none()
                && c.triggers.is_empty()
                && c.ext_triggers.is_empty()
                && c.props.iter().all(|(_, v)| matches!(v, al_ir::PropVal::Lit(_)))
                && match c.kind {
                    al_ir::ControlKind::Repeater | al_ir::ControlKind::Group => c.binding == al_ir::Binding::None,
                    al_ir::ControlKind::Field => matches!(c.binding, al_ir::Binding::Field(_)),
                    _ => false,
                }
        });
        let extension = match p.extensions.as_slice() {
            [] => true,
            [e] => objects[*e].app == o.app && objects[*e].routines.iter().all(|r| r.is_trigger),
            _ => false,
        };
        let repeater = p.controls.iter().any(|c| c.kind == al_ir::ControlKind::Repeater);
        let triggers = o.routines.iter().all(|r| r.is_trigger)
            && p.triggers.iter().all(|(n, _)| n == "onopenpage")
            && p.ext_triggers.iter().all(|(n, _, _)| n == "onopenpage");
        table_measured
            && listpart
            && temporary
            && properties
            && controls
            && repeater
            && extension
            && triggers
            && !engine.events.any_subscriber_of(object)
            && self.later_part_code_measured(object)
    }

    /// The code of a later part (object `object`) reads, line for line (`pinned_body`), as one of the measured pairs of
    /// its own OnOpenPage and its extension's, and the procedure it calls is a SingleInstance codeunit's SetFlag that
    /// only keeps its argument (OpenFirstRowCopyAndMoves.al at 25ff25fa, corpus PR 2141): :836 an Insert of its own row
    /// alone, :857 that Insert and a SetFlag, :878 that Insert, and a SetFlag in the extension's OnOpenPage. Any other
    /// code (a database write, a CurrPage call, a Commit, a Message, ...; corpus PR 2156 measures some of them) is not
    /// served.
    fn later_part_code_measured(&self, object: usize) -> bool {
        use crate::pages::pinned_body::{Names, callees_are, routine_text};
        const INSERT: &str = "begin Rec.Init(); Rec.\"No.\" := 'B1'; Rec.Insert(); end";
        const INSERT_FLAG: &str =
            "var «V»: Codeunit \"«T»\"; begin Rec.Init(); Rec.\"No.\" := 'B1'; Rec.Insert(); «V».SetFlag('B'); end";
        const FLAG: &str = "var «V»: Codeunit \"«T»\"; begin «V».SetFlag('B'); end";
        const SET_FLAG: &str = "\"«T»\".SetFlag: begin Flag := NewFlag; end";
        let engine = self.engine();
        let program = &engine.program;
        let Some(p) = program.objects[object].page.as_ref() else {
            return false;
        };
        let mut callees = Vec::new();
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
        let pair = match (own.as_slice(), ext.as_slice()) {
            ([Some(o)], []) => names.line_is(o, INSERT) || names.line_is(o, INSERT_FLAG),
            ([Some(o)], [Some(e)]) => names.line_is(o, INSERT) && names.line_is(e, FLAG),
            _ => false,
        };
        pair && callees_are(&engine, &callees, &[SET_FLAG], &mut names)
            && callees.iter().all(|(c, _)| engine.object_facts[*c].single_instance)
    }
}
