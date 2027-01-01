//! The modal list with OnAfterGetRecord only (al-runner issue 6924): the page facts of the cell of assumption
//! `list-validate-filter-get-record-only` (`get_record_only_cell`), and the one owner of the client's late read of the shown
//! row (`read_unread_row`): the test client runs OnAfterGetRecord for the row it shows before a SetValue, before an action and
//! at Close when the page's last OnAfterGetRecord ran for another row (`PageState::agr_row`).

use super::pinned_shape::TestCall;
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FieldFilter;
use al_builtins::page_op::PageMethod;
use al_ir::{Expr, Place};
use std::collections::HashSet;

/// The variables of a page that some of its routines use.
#[derive(Default)]
struct PageVars {
    /// Loaded, or handed on by `var`.
    read: HashSet<usize>,
    /// Assigned, handed on by `var`, or loaded when its type is one object under several names (`shares_object`): a routine
    /// that holds such an object can change it in more ways than this scan sees. One such variable in the set puts every
    /// such variable of the page in it.
    set: HashSet<usize>,
    /// A `ClearAll()` resets every variable.
    clear_all: bool,
    /// `set` holds a variable of the page whose type `shares_object`, other than Rec.
    sets_shared: bool,
    /// A variable that a page extension declares, whose type `shares_object`, is read: `read` does not list it.
    reads_shared_of_extension: bool,
}

impl PageVars {
    /// The uses in the routines `follow` (object, routine) of page `page` or of its extensions, and in every procedure of the
    /// page and its extensions they call.
    fn of(program: &ir::Program, page: usize, follow: Vec<(usize, usize)>) -> PageVars {
        Self::scan(program, page, follow, false)
    }

    /// `of`; with `rec_copies_read`, Rec handed by value to a codeunit's procedure that only reads its fields is not
    /// set by it (`only_reads_fields`).
    /// Every other load of Rec as a whole (a table procedure's receiver, a builtin's argument, an assignment) still sets it.
    fn scan(program: &ir::Program, page: usize, mut follow: Vec<(usize, usize)>, rec_copies_read: bool) -> PageVars {
        let copy_of_rec = program.objects[page].rec_slot.filter(|_| rec_copies_read);
        let mut out = PageVars::default();
        let mut seen = HashSet::new();
        let extensions = program.objects[page].page.as_ref().map_or(&[][..], |p| &p.extensions);
        let globals = &program.objects[page].globals;
        let (mut rec_loads, mut rec_handed) = (0, 0);
        while let Some((object, routine)) = follow.pop() {
            if !seen.insert((object, routine)) {
                continue;
            }
            let var = |p: &Place| match crate::capture::root_place(p) {
                Place::Global(n) if object == page => Some(*n),
                Place::BaseGlobal(n) if object != page => Some(*n),
                _ => None,
            };
            // The lowering refuses such a type behind `ExtGlobal` today, a variable of another extension.
            let shared_of_extension = |p: &Place| {
                let (owner, n) = match crate::capture::root_place(p) {
                    Place::Global(n) if object != page => (object, *n),
                    Place::ExtGlobal(owner, n) => (*owner, *n),
                    _ => return false,
                };
                shares_object(&program.objects[owner].globals[n].ty)
            };
            let body = program.objects[object].routines[routine].body.stmts();
            out.clear_all |= crate::effects::calls_clear_all(body);
            al_ir::types::stmt_assigns(body, &mut |p, _| out.set.extend(var(p)));
            al_ir::types::for_each_expr_post(body, &mut |e| {
                al_ir::types::expr_refs(e, &mut |p| {
                    out.set.extend(var(p));
                    out.read.extend(var(p));
                    out.reads_shared_of_extension |= shared_of_extension(p);
                });
                match e {
                    Expr::Load(p) => {
                        out.read.extend(var(p));
                        out.reads_shared_of_extension |= shared_of_extension(p);
                        // A field of a record is loaded as a value of its own.
                        let whole = !matches!(p, Place::Field(..));
                        if whole && copy_of_rec.is_some() && var(p) == copy_of_rec {
                            rec_loads += 1;
                        } else {
                            out.set
                                .extend(var(p).filter(|n| whole && shares_object(&globals[*n].ty)));
                        }
                    }
                    Expr::Call {
                        object: called,
                        routine,
                        ..
                    } if *called == page || extensions.contains(called) => follow.push((*called, *routine)),
                    Expr::Call {
                        object: called,
                        routine,
                        args,
                        ..
                    } if program.objects[*called].kind == al_ir::ObjKind::Codeunit => {
                        let callee = &program.objects[*called].routines[*routine];
                        for (i, a) in args.iter().enumerate() {
                            let ir::Arg::Value(e) = a else { continue };
                            let hands_rec = matches!(e.unconverted(), Expr::Load(p)
                                if copy_of_rec.is_some() && var(p) == copy_of_rec && !matches!(p, Place::Field(..)));
                            if hands_rec && only_reads_fields(callee, i) {
                                rec_handed += 1;
                            }
                        }
                    }
                    _ => {}
                }
            });
        }
        if rec_loads > rec_handed {
            out.set.extend(copy_of_rec);
        }
        // Two page variables may hold one object (`Spare := Names` in OnOpenPage), so a change through one shows in every
        // other. Rec is left out: the trigger sets it only as itself.
        let rec = program.objects[page].rec_slot;
        let shared = |n: usize| Some(n) != rec && shares_object(&globals[n].ty);
        out.sets_shared = out.set.iter().any(|n| shared(*n));
        if out.sets_shared {
            out.set.extend((0..globals.len()).filter(|n| shared(*n)));
        }
        out
    }
}

/// Whether parameter `param` of `routine` is a by-value Record whose body only reads its fields: the measured callee
/// (corpus PR 3082 `IsBike`). Writing to it, a method or table procedure on it, or handing it on is not measured.
fn only_reads_fields(routine: &ir::Routine, param: usize) -> bool {
    // An attribute may be an event publisher, whose subscribers' bodies are not read here.
    if !routine.attributes.is_empty() {
        return false;
    }
    if routine.by_var.get(param) != Some(&false) || !matches!(routine.locals[param].ty, RtType::Record(..)) {
        return false;
    }
    let is_param = |p: &Place| matches!(crate::capture::root_place(p), Place::Local(n) if *n == param);
    let body = routine.body.stmts();
    let mut reads_only = true;
    al_ir::types::stmt_assigns(body, &mut |p, _| reads_only &= !is_param(p));
    al_ir::types::for_each_expr_post(body, &mut |e| {
        al_ir::types::expr_refs(e, &mut |p| reads_only &= !is_param(p));
        if let Expr::Load(p) = e {
            reads_only &= !is_param(p) || matches!(p, Place::Field(..));
        }
    });
    reads_only
}

/// Whether a variable of type `ty` loaded as a whole may be the same object as the variable it came from. A value type is a
/// copy, an array of one too (corpus:"W5 Clear Tests"/Clear_ArrayPassedByValue). The match names every type, so that a new one
/// has to choose. A Record counts, as nothing here measures one handed on whole.
fn shares_object(ty: &RtType) -> bool {
    match ty {
        RtType::Array(_, element) => shares_object(element),
        RtType::Variant
        | RtType::List(_)
        | RtType::Dictionary(..)
        | RtType::Record(..)
        | RtType::Codeunit(_)
        | RtType::TestPage(_)
        | RtType::Page(_)
        | RtType::Query(_)
        | RtType::Interface(_)
        | RtType::Library(_)
        | RtType::DotNet(_) => true,
        RtType::Boolean
        | RtType::Integer
        | RtType::BigInteger
        | RtType::Decimal
        | RtType::Byte
        | RtType::Char
        | RtType::Text(_)
        | RtType::Code(_)
        | RtType::Date
        | RtType::Time
        | RtType::DateTime
        | RtType::Duration
        | RtType::Guid
        | RtType::DateFormula
        | RtType::Option(_)
        | RtType::Enum(_) => false,
    }
}

impl Session {
    /// Whether page `st` is the page of the WR cells of corpus pull request 2571 (WrTests.al, variants W, X, L and LX), every
    /// fact by equality with the probe:
    /// - the page: OnAfterGetRecord and none of OnAfterGetCurrRecord, OnNewRecord, OnFindRecord and OnNextRecord (own or from
    ///   an extension), no part, no subscriber; run modally over a temporary record;
    /// - Rec's view: the primary key ascending, no mark, filter group 0, every filter in filter group 0 on a stored field;
    /// - the page type: Worksheet or List. A Card and a ListPlus read one more row, the one Rec stood on before OnOpenPage, and
    ///   keep the answer of every other page (al-runner issue 11905);
    /// - OnAfterGetRecord sets no field of Rec and no page variable that a control outside the repeater shows
    ///   (`row_trigger_sets_rec_or_header_value`).
    ///
    /// The number of rows (1 to 45), the page's extensions (none, one, two), `InsertAllowed` and LookupMode give the same reads
    /// in every cell and are not read here. From the blank row of a view left without rows a page that offers the new line stays
    /// on that line, any other stands on the last row (`validate_refresh_start`, `get_record_only_from_blank_row`).
    pub(super) fn get_record_only_cell(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.get_record_only_triggers(st) {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let object = st.borrow().object as usize;
        let page_type = matches!(
            self.engine().object_facts[object].page_type,
            Some(al_ir::PageType::Worksheet | al_ir::PageType::List)
        );
        let page = page_type && {
            let s = st.borrow();
            s.modal && s.host.is_none() && s.parts.is_empty() && s.hidden_parts.is_empty() && rec.borrow().temporary
        };
        if !page || self.engine().events.any_subscriber_of(object) || self.row_trigger_sets_rec_or_header_value(st) {
            return Ok(false);
        }
        let table = self.table(&rec)?;
        let r = rec.borrow();
        let view = Self::primary_key_view(&r) && Self::group_0_on_stored_fields(&table, &r.filters);
        drop(r);
        // A row that is gone from a view that still fills a load is in no cell.
        let on_row = st.borrow().cursor == Cursor::Row;
        Ok(view && !(on_row && self.stored_row(&rec)?.is_none() && fills_a_load(self.view_row_count(st)? as usize)))
    }

    /// Whether OnAfterGetRecord may set Rec itself, or a page variable that a control outside the repeater (a header field, a
    /// group, the repeater itself, an action) or the page's DataCaptionExpression shows, as its value or through a property.
    /// Such a page keeps the answer of every other page (al-runner issue 11905):
    /// - The client shows the header control with the value of the row the page stands on (BC 28.5, a page over
    ///   `HeaderTxt := Rec.Tag`), while the reads of this cell leave the variable at the last row read. A control in the
    ///   repeater shows its own row's value and does not count (WrPages.al:59 and :121).
    /// - A field of Rec that the trigger sets is in no measured cell. The reads of this cell leave it blank after a refresh, for
    ///   a control in the repeater too.
    pub(super) fn row_trigger_sets_rec_or_header_value(&self, st: &St) -> bool {
        self.row_trigger_sets(st, false)
    }

    /// `row_trigger_sets_rec_or_header_value`; with `rec_copies_read`, handing Rec on by value does not set it.
    pub(super) fn row_trigger_sets(&self, st: &St, rec_copies_read: bool) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let object = st.borrow().object as usize;
        let Some((_, trigger)) = page.triggers.iter().find(|(n, _)| n == "onaftergetrecord") else {
            return false;
        };
        let row = PageVars::scan(&engine.program, object, vec![(object, *trigger)], rec_copies_read);
        let sets_rec = engine.program.objects[object]
            .rec_slot
            .is_none_or(|rec| row.set.contains(&rec));
        if row.clear_all || sets_rec {
            return true;
        }
        let mut shown: Vec<(usize, usize)> = engine.program.objects[object]
            .routines
            .iter()
            .position(|r| r.name == ir::DATA_CAPTION_ROUTINE)
            .map(|r| (object, r))
            .into_iter()
            .collect();
        for (_, c) in page
            .controls
            .iter()
            .enumerate()
            .filter(|(i, _)| !self.in_repeater(st, *i))
        {
            if matches!(c.binding.var_slot(c.owner), Some((slot, None)) if row.set.contains(&slot)) {
                return true;
            }
            let owner = c.owner.unwrap_or(object);
            if let ir::Binding::Expr(r) = c.binding {
                shown.push((owner, r));
            }
            shown.extend(c.props.iter().filter_map(|(_, v)| match v {
                ir::PropVal::Lit(_) => None,
                ir::PropVal::Routine(r) => Some((owner, *r)),
                ir::PropVal::Ext(o, r) => Some((*o, *r)),
            }));
        }
        let header = PageVars::of(&engine.program, object, shown);
        // An extension variable may hold the object of a page variable (`ExtNames := Names` in its OnOpenPage).
        let through_extension = row.sets_shared && header.reads_shared_of_extension;
        through_extension || !header.read.is_disjoint(&row.set)
    }

    /// Every filter of `filters` stands in filter group 0 on a stored field: the filters the WR cells set.
    pub(super) fn group_0_on_stored_fields(table: &al_data::TableDef, filters: &[FieldFilter]) -> bool {
        filters.iter().all(|f| f.group == 0 && table.fields[f.field].stored)
    }

    /// The page reads the row it shows (one OnAfterGetRecord) when it holds no edit, stands on a stored row and its last
    /// OnAfterGetRecord ran for another row (`holds_read_row`); `true` when it read. The one owner of that rule. Its callers say on which page and before which call: `validate_view_read_row` (ListValidateFilterRefresh.al:832, :1003, :1037, :1381, :1397, :1413) and
    /// `get_record_only_read_row`.
    pub(super) fn read_unread_row(&mut self, st: &St) -> Result<bool, Signal> {
        let shape = {
            let s = st.borrow();
            !s.dirty && !s.draft && s.cursor == Cursor::Row && s.open
        };
        let rec = self.page_rec(st);
        if !shape || self.stored_row(&rec)?.is_none() {
            return Ok(false);
        }
        if self.holds_read_row(st, &rec)? {
            return Ok(false);
        }
        self.populate_current(st)?;
        Ok(true)
    }

    /// Whether the last OnAfterGetRecord of page `st` ran for the row `rec` stands on.
    fn holds_read_row(&mut self, st: &St, rec: &Rc<RefCell<RecordState>>) -> Result<bool, Signal> {
        let key = self.row_key(rec)?;
        Ok(st.borrow().agr_row.as_ref().is_some_and(|k| Self::same_key(k, &key)))
    }

    /// The late read after a GoToKey moved a list without OnAfterGetCurrRecord, before an action, at OK of a lookup page and
    /// at Close: the page reads its row, as before this module, except that the read of a row the client already holds is left
    /// out where the probe measured that (assumption `list-validate-filter-get-record-only`): on the page of
    /// `get_record_only_cell`, and at Close (`close`) on the stored list of `goto_close_list`.
    pub(super) fn read_after_goto_move(&mut self, st: &St, close: bool) -> Result<(), Signal> {
        let rec = self.page_rec(st);
        if self.stored_row(&rec)?.is_none() {
            return Ok(());
        }
        if self.holds_read_row(st, &rec)? && (self.get_record_only_cell(st)? || close && self.goto_close_list(st)?) {
            assume(Assumption::ListValidateFilterGetRecordOnly);
            return Ok(());
        }
        self.populate_current(st)
    }

    /// The read of Close after a GoToKey moved a list without OnAfterGetCurrRecord. A GoToKey that read nothing (`quiet`):
    /// `read_after_goto_move`. After one that loaded rows the list of `goto_close_list` reads the row it stands on unless the
    /// load ended on it (corpus pull request 2703, "LT WR3 H5 View Tests" and "LT WR3 H5 Edit Tests": H5_45_middle
    /// `go:A19..A40 close:A23`, H5_45_far `close:A44`, against H5_45_last `go:A19..A40 A39..A45 close:`); every other list reads
    /// nothing, as before.
    ///
    /// The read after a loading GoToKey is a chain of pinned steps, so it sets no assumption (CLAUDE.md rule 3):
    /// - Close reads a row the last OnAfterGetRecord did not run for: corpus:"LT QG GoToKey Next Call"/Plain_GoToKey_ThenClose
    ///   (QgGoToKeyNextCall.al:278);
    /// - which row a loading GoToKey reads last: codeunit 68335;
    /// - the real chain: the 28 H5 cells of corpus pull request 2703.
    ///
    /// After a header filter that `opened_row.rs` served, `filter_new_line.rs` owns the read of Close, as without a GoToKey
    /// (corpus PR 3115, "LT ORQ Tests": the cells `3.*.1.*`, `3.*.5.*`, `5.*.1.*` and `5.*.5.*`).
    pub(super) fn read_at_close_after_goto(&mut self, st: &St, quiet: bool) -> Result<(), Signal> {
        if Self::opened_row_filtered(st) {
            return Ok(());
        }
        if quiet {
            return self.read_after_goto_move(st, true);
        }
        if self.goto_close_list(st)? {
            self.read_unread_row(st)?;
        }
        Ok(())
    }

    /// The block a GoToKey that found its row ends with: `block`, the one it read, or, when it found the row among the rows
    /// held, the one that starts there on the list of `goto_close_list`, onto the last row of a full load with more rows after
    /// it (corpus pull request 2703, "LT WR3 H5 View Tests": H5_21_far `go:A19 A20 A21`, against H5_20_last `go:` and
    /// H5_21_middle `go:`).
    pub(super) fn goto_block_with_held_row(
        &mut self,
        st: &St,
        block: &mut Option<(bool, Vec<Value>)>,
    ) -> Result<Option<(bool, Vec<Value>)>, Signal> {
        if block.is_none() {
            let key = self.row_key(&self.page_rec(st))?;
            self.row_one_list_after_goto(st, &key)?;
            let at_last = {
                let s = st.borrow();
                s.window.at(&key).is_some_and(|at| s.window.loads_on_at(at))
            };
            if at_last && self.goto_close_list(st)? && self.view_row_count(st)? as usize > st.borrow().window.len() {
                assume(Assumption::ListValidateFilterGetRecordOnly);
                *block = Some((true, key));
            }
        }
        Ok(block.clone())
    }

    /// Whether page `st` is the list of the H5 cells (page "P2 AGR"), every fact by equality: a List page over a stored table
    /// that the test opened with OpenEdit or OpenView, with OnAfterGetRecord only (`get_record_only_triggers`), no part, no
    /// page extension, no subscriber, Editable and InsertAllowed left as declared by default, Rec on the unfiltered primary
    /// key ascending without marks, and no earlier test call but the open, GoToKey, Last, a value read and the Close
    /// (an action between keeps main's read: corpus:"ARPM Precompiled Tests"/PrecompiledRunPageModeView_OpensTheTargetReadOnly). After Last under OpenEdit the page reads at Close as before (H5_agr_edit_20 `close=ok::A1`;
    /// under OpenView it reads nothing, H5_agr_view_20). The trigger of the H5 page only logs the row: one that sets Rec or a
    /// value the header shows keeps the earlier reads (`row_trigger_sets_rec_or_header_value`).
    fn goto_close_list(&mut self, st: &St) -> Result<bool, Signal> {
        if !self.get_record_only_triggers(st) {
            return Ok(false);
        }
        let object = st.borrow().object as usize;
        let rec = self.page_rec(st);
        let opened = {
            let s = st.borrow();
            let open = s.test_open_view() || s.test_open_edit() && !self.called_last_before(st);
            let calls = !s.tree_calls_unknown
                && s.tree_calls.iter().all(|c| {
                    c.part.is_none()
                        && matches!(
                            c.call,
                            TestCall::Read
                                | TestCall::Page(
                                    PageMethod::OpenEdit
                                        | PageMethod::OpenView
                                        | PageMethod::GoToKey
                                        | PageMethod::Last
                                        | PageMethod::Close
                                )
                        )
                });
            open && calls && s.parts.is_empty() && s.hidden_parts.is_empty() && !rec.borrow().temporary
        };
        let page = opened
            && self.engine().object_facts[object].page_type == Some(al_ir::PageType::List)
            && page_of(&self.engine(), st).extensions.is_empty()
            && !self.engine().events.any_subscriber_of(object)
            && !self.page_property_is(st, "Editable", "false")
            && !self.page_property_is(st, "InsertAllowed", "false")
            && !self.row_trigger_sets_rec_or_header_value(st);
        let r = rec.borrow();
        Ok(page && Self::primary_key_view(&r) && r.filters.is_empty())
    }

    /// The page itself declares OnAfterGetRecord, no extension does, and neither declares OnAfterGetCurrRecord, OnNewRecord,
    /// OnFindRecord or OnNextRecord, over a source table.
    fn get_record_only_triggers(&self, st: &St) -> bool {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let own = page.triggers.iter().any(|(n, _)| n == "onaftergetrecord")
            && !page.ext_triggers.iter().any(|(n, _, _)| n == "onaftergetrecord");
        let others = ["onaftergetcurrrecord", "onnewrecord", "onfindrecord", "onnextrecord"]
            .map(|t| self.declares_or_ext_declares(st, t));
        own && others == [false; 4] && self.has_source(st)
    }

    /// Rec's view is the primary key ascending, without marks, in filter group 0.
    pub(super) fn primary_key_view(r: &RecordState) -> bool {
        r.marks.is_empty()
            && !r.marked_only
            && r.key == 0
            && r.adhoc.is_none()
            && r.ascending
            && r.field_descending == 0
            && r.filter_group == 0
    }

    /// `read_unread_row` on the page of `get_record_only_cell`, before the calls the WR cells measure it at: a SetValue (of a
    /// header field and of a repeater field), an action, and Close (corpus pull request 2571, WrTests.al, variant W:
    /// WR_W_Lookup_MidOrdP2 `all=A3:A3 [A3`, WR_W_Lookup_Clear run 2 `res=LookupOK:B5` after the rows walk, WR_W_Lookup_OrdP2
    /// run 1 `res=` empty, the action's log having ended on the shown row). GoToKey, Next, First and the walk over the rows read
    /// nothing there.
    pub(super) fn get_record_only_read_row(&mut self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        let reads = matches!(
            call,
            Some(TestCall::Write(_) | TestCall::Other(PageMethod::Invoke) | TestCall::Page(PageMethod::Close))
        );
        let filter_line_reads =
            call == Some(TestCall::Other(PageMethod::Invoke)) && Self::opened_row_read_at_action(st);
        if !reads || filter_line_reads || !st.borrow().open || !self.get_record_only_cell(st)? {
            return Ok(());
        }
        if self.read_unread_row(st)? {
            assume(Assumption::ListValidateFilterGetRecordOnly);
        }
        Ok(())
    }

    /// Whether an action on page `st` reads the rows as from a later row also when the page stands on the first row of its
    /// view: on the page of `get_record_only_cell` (WrTests.al, variant W: WR_W_Lookup_OrdP2 `all=` after the action
    /// `B1 B1 B2 B3 B4 B5 B1`). A view of one row reads the same on both routes (WR_W_Lookup_OrdP2DateTwo `A3 A3`, H3_1_Open)
    /// and `read_page_again` keeps the read of its window there, unflagged, as it does on every other list.
    pub(super) fn get_record_only_rereads(&mut self, st: &St) -> Result<bool, Signal> {
        let cell = self.get_record_only_cell(st)?;
        if cell {
            assume(Assumption::ListValidateFilterGetRecordOnly);
        }
        Ok(cell)
    }

    /// Whether the read of the window ends with its rows, without the read of the first row again: on the page of
    /// `get_record_only_cell`, when a filter of the test page reads the view again from its first row (`opening` outside the
    /// open's own read; WrTests.al, variant W: WR_W_Lookup_FsItem `fsno:I3=ok:A3:A3 B3`, WR_W_Lookup_FsDocClear
    /// `fsdoc:P2=ok:B1:B1 B2 B3 B4 B5`, against the open `O A1 .. B5 A1`).
    pub(super) fn get_record_only_filter_refill(&mut self, st: &St, opening: bool) -> Result<bool, Signal> {
        let refill = {
            let s = st.borrow();
            opening && !s.open_read && s.open
        };
        Ok(refill && self.get_record_only_rereads(st)?)
    }

    /// Whether the refresh after the header OnValidate, from the blank row of a view left without rows to a view with rows
    /// again, stands on the last row of the view and reads the rows upwards from it: on the page of `get_record_only_cell`
    /// (WrTests.al, variant W: WR_W_Lookup_OrdNoneBlank `ord:=ok:B5:[ ] B5 B4 B3 B2 B1 A5 A4 A3 A2 A1`, then
    /// `next=No:B5:`; the same in variant X). A page with both row triggers stands on the first row (`row_from_blank_row`).
    pub(super) fn get_record_only_from_blank_row(&mut self, st: &St) -> Result<bool, Signal> {
        let blank = {
            let s = st.borrow();
            s.cursor == Cursor::None && s.window.is_empty() && !s.dirty && !s.draft
        };
        Ok(blank && self.get_record_only_rereads(st)?)
    }

    /// Whether the refresh after the header OnValidate leaves the next refresh its reads: on the page of
    /// `get_record_only_cell` the second header OnValidate in a row reads the view again (WrTests.al, variant W:
    /// WR_W_Lookup_OrdP2Blank `ord:P2=ok:B1:[A1 ]A1 B1 B2 B3 B4 B5 B1`, then `ord:=ok:B1:[B1 ]B1 B1 B2 B3 B4 B5 B1 A5 A4 A3 A2 A1`;
    /// the same in variant X). On every other list the note of `read_list_again_from_row_in_view` stays.
    pub(super) fn get_record_only_next_refresh_reads(&mut self, st: &St) -> Result<bool, Signal> {
        self.get_record_only_rereads(st)
    }

    /// Whether SetValue of control `idx` ends with TestRowNotFound after the control's OnValidate ran with the entry: a control
    /// in the repeater bound to a page variable, on the page of `get_record_only_cell` while it shows the blank row of a view
    /// without rows (corpus pull request 2571, the TrySelect step after two Next calls that answered No:
    /// WR_W_NoLookup_OrdNone, WR_L_Lookup_OrdNone and WR_LX_Lookup_OrdNone `sel=TestRowNotFound::v:`, then `got=,`: the
    /// OnValidate logged and stored the blank row). A control bound to a field of Rec raises before its validation:
    /// `shows_no_row`.
    pub(super) fn get_record_only_no_row(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        let var_in_repeater = {
            let engine = self.engine();
            matches!(page_of(&engine, st).controls[idx].binding, ir::Binding::Var(_)) && self.in_repeater(st, idx)
        };
        let blank = {
            let s = st.borrow();
            s.cursor == Cursor::None && s.window.is_empty() && !s.dirty && !s.draft && !s.gone_blank_shows_line
        };
        if !var_in_repeater || !blank || !self.has_source(st) || self.view_row_count(st)? != 0 {
            return Ok(false);
        }
        self.get_record_only_rereads(st)
    }
}
