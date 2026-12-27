//! The xRec of table code. What a Validate hands its triggers (`RecordOp::Validate`): nested in a Validate of the same record,
//! in a plain table procedure call, in a page's OnModifyRecord, else the record before the call. What a table procedure called
//! on a record value (`Rec.Proc()`) runs with (`table_proc_xrec`, by `call_site` in `interp.rs`). Where a Validate was called
//! from (`ValidateSite`, `validate_at`). What a table procedure called on a record through other code sees while a call on the
//! same record runs: `running_call_xrec.rs` (corpus:"XTC XRec Through Cu Tests", corpus:"XRS Tests").
//!
//! The xRec of table code: the before-image a Validate hands its triggers (nested, plain table
//! procedure, page OnModifyRecord) and the caller's xRec a table procedure called on a record value
//! shares (the page's Rec from page code; Rec from a field OnValidate of the table or a field
//! OnValidate / modify OnAfterValidate of its table extensions, al-runner issues 7785 and 7792;
//! called from code other than the table and its extensions: `records/running_call_xrec.rs`). Every
//! Validate names its call site (`ValidateSite`) and the call-stack depth its trigger runs at; only
//! one un-nested `Record.Validate` from AL code is the pinned clean path (`sole_validate_from_al`),
//! every other site keeps the assumption mark. A Validate the table's own code nests in a running Validate of the same
//! record variable gets the outer Validate's own xRec handle in the measured nest (`nested_validate_xrec`), else a copy of
//! the outer before-image. Entry points: `validate_at`, `platform_validate`, `outer_validate_before`,
//! `validate_before_image`, `nested_validate_xrec`, `while_validating` (by the Validate arm of `records/op_inner.rs`),
//! `table_proc_xrec` and `ProcXrec` (by `call_site` in `interp.rs`).

use crate::records::Rec;
use crate::{Frame, Session};
use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_builtins::record_fields::Fields;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, Value, VersionHow, VersionSource, VersionVia};
use al_ir::ObjKind;
use std::rc::Rc;

/// The `RecordState::unpinned_buffer` reason of the blank xRec of a table procedure called on a record through other code while a
/// trigger or procedure of the same record runs with an xRec that is not blank (`Session::running_call_xrec`): BC hands that
/// call's xRec on in the shapes corpus:"XTC XRec Through Cu Tests" and corpus:"XRS Tests" pin;
/// here a read of it refuses.
pub(crate) const XREC_OF_RUNNING_CALL: &str = "xRec in a table procedure called through other code on a record whose trigger or procedure runs: real BC hands it the running call's xRec in the shapes XRecTableProcThroughCodeunit.al and XRecTableProcThroughSubscriber.al pin, this shape is not run";

/// How many Validates of one record record/validate/XRecNestedValidateShapes.al ran in one another (the two-level cells
/// `Validate_TwoLevel*_OneXRec`, :1292-1387: "Item No." nests Mode, which nests Grade); the nested one is the third at most.
pub(super) const NESTED_VALIDATES_MEASURED: usize = 3;

/// The before-image a Validate hands its triggers as xRec: the field values, and the `RecordState::unpinned_buffer` reason
/// the xRec gets (the procedure xRec's mark when `records.rs` `unmeasured_xrec_mark` holds for it, `validate_before_image`).
pub(crate) type BeforeImage = (Vec<Value>, Option<&'static str>);

/// The xRec a table procedure called on a record value runs with ([`Session::table_proc_xrec`]).
pub(crate) enum ProcXrec {
    /// The caller's xRec handle, shared.
    Shared(Rec),
    /// The running trigger's xRec handle, shared for reading: a Validate the table's own code nested runs, whose xRec here is a
    /// copy of the outer Validate's, so an assignment to it or a filter on it refuses when the call returns
    /// (`running_call_xrec.rs` `XREC_CHANGED_UNDER_NESTED_VALIDATE`).
    SharedReadOnly(Rec),
    /// The blank xRec of a plain call (`enter_record`).
    Plain,
    /// The xRec of a plain call holding a copy of the running write trigger's xRec values (`running_call_xrec.rs`
    /// `write_trigger_own_call_xrec` and `through_write_trigger`): a read gets the trigger's values; an assignment or a filter
    /// stays in the procedure, as on a plain call.
    PlainWith(Fields),
    /// The xRec of a plain call filled with the copy of a running call of `write_call_xrec.rs` (`WriteCall::fill`), by where
    /// the caller stands in the call.
    OfWriteCall(Rc<super::write_call_xrec::WriteCall>, super::write_call_xrec::CopyPlace),
    /// The xRec of a plain call holding a copy of these values under this `RecordState::unpinned_buffer` mark (`None`: every use
    /// runs), a read of it flagging the test under this assumption (`RecordState::buffer_assumption`): the xRec of the
    /// extension trigger a page's write runs (`write_call_xrec/ext_trigger_chain.rs`, `page_insert_xrec.rs`).
    PlainMarked(Fields, Option<&'static str>, al_builtins::assumptions::Assumption),
    /// The blank xRec of a plain call, marked with this `RecordState::unpinned_buffer` reason ([`XREC_OF_RUNNING_CALL`], or
    /// an `ext_trigger_xrec.rs` `ExtXrecMiss` mark).
    PlainUnpinned(&'static str),
}

/// The call site of a Validate of a record field. Each caller names its own (`Session::validate_at`); a Validate that names none
/// has none. Only `AlRecordValidate` is a site the corpus measures for `Session::table_proc_xrec`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum ValidateSite {
    /// `Record.Validate(Field)` or `Record.Validate(Field, Value)` that AL code calls
    /// (corpus:"XTP XRec Table Proc Tests"/Stored, corpus:"XTP XRec Table Proc Tests"/Fresh).
    AlRecordValidate,
    /// `Record.Validate(Field, Value)` with the value written as a Variant.
    AlRecordValidateVariant,
    /// `FieldRef.Validate`.
    FieldRef,
    /// The write of a TestPage control (SetValue and the like). `new_line_of_trapped_static_card`: the control is on the line
    /// `New()` started on a Card that a static `Page.Run(Id, Rec)` opened and `TestPage.Trap()` caught
    /// (`Session::new_line_of_trapped_static_card`). `after_go_to_key_on_card`: the control is written on a Card right after
    /// `GoToKey`, the test's only call since the open (`Session::write_after_go_to_key_on_card`).
    TestPageControl {
        new_line_of_trapped_static_card: bool,
        /// Control edit on the saved row created by New on a trapped Card with two linked parts.
        trapped_multi_part_card_new_edit: bool,
        after_go_to_key_on_card: bool,
        /// The control is on the line of a List page that a static `Page.Run(Id, Rec)` opened and `TestPage.Trap()` caught:
        /// `New()` or `First()` and then this write (`Session::trapped_static_list_line`, assumption `by-value-hand-on-view`).
        trapped_static_list_line: bool,
    },
    /// The field element or attribute of an XmlPort import.
    XmlPortField,
    /// A part's link value stamped on its new line.
    PartLink,
    /// The filter value stamped on the blank Rec an action left.
    ActionStamp,
}

/// A Validate that runs (`Session::validate_sites`).
pub(crate) struct ValidateRun {
    /// The record's handle.
    pub(crate) handle: usize,
    /// The call site (`Session::take_validate_site`).
    pub(crate) site: Option<ValidateSite>,
    /// Whether the Validate hands a new value (`Validate(Field, Value)`).
    pub(crate) with_value: bool,
    /// The depth of `call_stack` its trigger runs at (the frame's index from the outside in).
    pub(crate) depth: usize,
    /// The xRec it hands its trigger and events.
    pub(crate) xrec: Rec,
    /// The record it validates (`xrec_view_to_rec.rs`).
    pub(crate) rec: std::rc::Weak<std::cell::RefCell<RecordState>>,
    /// The record's fields when its triggers start, the new value in.
    pub(crate) entered: Vec<Value>,
    /// The record methods that write the record or read it again run on it since (`Session::note_record_op_under_validate`),
    /// and the builtins that wrote into a field of it (`Session::note_builtin_field_write`, `Session::note_by_ref_write`,
    /// `Session::note_blob_load_under_validate`), in order, the first [`TOUCHES_KEPT`] of them (`ValidateRun::touched`).
    pub(crate) touches: Vec<Touch>,
    /// The OnBeforeValidateEvent returned with the fields in `entered`, the field having no table extension validate trigger
    /// (`Session::validate_event`).
    pub(crate) kept_by_before_event: bool,
    /// Whether another record's fields replaced the record's own since the Validate started
    /// (`Session::note_fields_from_other_record`: an assignment or a write-back, `RecordRef.SetTable`, `Page.GetRecord`,
    /// `Page.SetSelectionFilter`, `TransferFields`); no cell of assumption `xrec-table-proc-routes` measures those writers.
    pub(crate) whole_write: bool,
    /// The source of the row version the record's buffer held when the Validate started (`HeldVersion::source`): a nested
    /// Validate shares the xRec only while the buffer still holds it (`Session::nested_validate_xrec`).
    pub(crate) version_at_start: Option<Rc<VersionSource>>,
    /// The event publishers (object, routine) AL code raised since the Validate started, each with how often
    /// (`Session::note_raise_under_validate`); read by `routes_subscriber_set` (xrec_route_cells.rs).
    pub(crate) raises: Vec<(usize, usize, u32)>,
    /// The touches and whole writes of the record while no Validate of it nested in this one ran: what this Validate's own
    /// level did, each nested Validate seen only as its own touch (`Session::validated_by_codeunit_steps`, xrec_route_cells.rs).
    pub(crate) own_level: OwnLevel,
    /// The end of the write log and the facts of the buffer's origin (`Session::origin_facts`) when the Validate started: what
    /// the buffer was then, asked only when a table procedure reads xRec after a nested trigger wrote the row
    /// (`Session::after_nested_write`, running_call_xrec.rs).
    pub(crate) at_start: (
        crate::state::WriteLogMark,
        Option<super::running_call_xrec::OriginFacts>,
    ),
}

/// What a running Validate's own level did to the record (`ValidateRun::own_level`), every touch kept in order.
#[derive(Default)]
pub(crate) struct OwnLevel {
    pub(crate) touches: Vec<Touch>,
    /// Where another record's fields replaced the record's own (`Session::note_fields_from_other_record`): each a `Touch`
    /// without a record method, with its writer.
    pub(crate) whole_writes: Vec<(Touch, WholeWriter)>,
}

/// The writer of a whole record into a record variable (`Session::note_fields_from_other_record`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum WholeWriter {
    /// An assignment or a write-back (`interp.rs` `write_as_general`).
    Assignment,
    /// `Record.TransferFields` (`recmeta.rs`).
    TransferFields,
    /// `RecordRef.SetTable` (`refs.rs`).
    SetTable,
    /// `Page.GetRecord` (`page_get_record.rs`) and `Page.SetSelectionFilter` (`pageops.rs`).
    Page,
}

/// How many touches a `ValidateRun` keeps: one more than the longest sequence a cell measured (`xrec_route_cells.rs`
/// `validated_by_codeunit`), so a longer sequence matches none.
const TOUCHES_KEPT: usize = 4;

/// A Validate's field position, its call site (`Session::validate_at`) and whether it hands a value (`Touch::validate`).
pub(crate) type ValidateCall = (usize, Option<ValidateSite>, bool);

/// A record method or a builtin's field write on a record while a Validate of it runs (`ValidateRun::touches`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) struct Touch {
    /// The record method; `None` for a builtin that wrote into a field (through its receiver or a by-reference argument) and
    /// for the load of a Blob field.
    pub(crate) op: Option<RecordOp>,
    /// The `call_stack` depth when it ran: the index of the frame that called it, plus one.
    pub(crate) depth: usize,
    /// The object and the routine of the frame that called it, and whether that frame runs as an event.
    pub(crate) caller: Option<(usize, usize, bool)>,
    /// For a Validate: what it validates and from where.
    pub(crate) validate: Option<ValidateCall>,
    /// The RunTrigger argument of an Insert, Modify or Delete; false for other touches.
    pub(crate) run_trigger: bool,
}

impl ValidateRun {
    /// Whether a record method that writes the record or reads it again ran on it, or a builtin wrote into a field of it,
    /// since the Validate started.
    pub(crate) fn touched(&self) -> bool {
        !self.touches.is_empty()
    }

    /// How often AL code raised the event publisher `publisher` (object, routine) since the Validate started.
    pub(crate) fn raises_of(&self, publisher: (usize, usize)) -> u32 {
        self.raises
            .iter()
            .find(|(o, r, _)| (*o, *r) == publisher)
            .map_or(0, |(_, _, n)| *n)
    }
}

impl Session {
    /// The xRec handle a Validate hands its triggers and validate events: `xrec_handle` of the before-image's values, with the
    /// image's `unpinned_buffer` reason when it has one (so a read of a running call's xRec refuses).
    pub(crate) fn validate_xrec_handle(rec: &Rec, before: &BeforeImage) -> Rec {
        let xrec = Self::xrec_handle(rec, before.0.clone());
        if before.1.is_some() {
            xrec.borrow_mut().unpinned_buffer = before.1;
        }
        xrec
    }

    /// Validates a field of `rec` (`args`: the field's position, then the value if one is given) from the call site `site`.
    /// The site is handed to the Validate this call starts and to no other (`take_validate_site`).
    pub(crate) fn validate_at(&mut self, site: ValidateSite, rec: &Rec, args: &mut [Value]) -> Result<Value, Signal> {
        self.validate_site = Some((Rc::as_ptr(rec) as usize, site));
        let r = match site {
            ValidateSite::AlRecordValidate | ValidateSite::AlRecordValidateVariant => {
                self.record_op_from_al(RecordOp::Validate, rec, args)
            }
            _ => self.record_op(RecordOp::Validate, rec, args),
        };
        self.validate_site = None;
        r
    }

    /// [`Session::validate_at`] for the platform's own Validate of the field at `pos` with `value`.
    pub(crate) fn platform_validate(
        &mut self,
        site: ValidateSite,
        rec: &Rec,
        pos: usize,
        value: Value,
    ) -> Result<Value, Signal> {
        self.validate_at(site, rec, &mut [Value::Integer(pos as i32), value])
    }

    /// The record's handle and the call site of the Validate of `rec` that starts now: the site `validate_at` named for this
    /// record, `None` when the Validate did not come through it.
    pub(crate) fn take_validate_site(&mut self, rec: &Rec) -> (usize, Option<ValidateSite>) {
        let handle = Rc::as_ptr(rec) as usize;
        let site = self.validate_site.take().filter(|(h, _)| *h == handle);
        (handle, site.map(|(_, s)| s))
    }

    /// Runs `hooks` (the triggers and events of a Validate of `rec`) with the Validate noted as running: its `entry`
    /// (`take_validate_site`) in `validate_sites` with the depth of the call stack its trigger runs at, the xRec `xrec` it hands
    /// its trigger, whether it hands a new value (`with_value`) and the record's fields, and, for the outermost Validate of the
    /// record, its before-image `outermost` in `validating`.
    pub(crate) fn while_validating<T>(
        &mut self,
        entry: (usize, Option<ValidateSite>),
        with_value: bool,
        rec: &Rec,
        xrec: &Rec,
        outermost: Option<BeforeImage>,
        hooks: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        let pushed = outermost.is_some();
        if let Some(before) = outermost {
            self.validating.push((entry.0, before));
        }
        self.validate_sites.push(ValidateRun {
            handle: entry.0,
            site: entry.1,
            with_value,
            depth: self.call_stack.len(),
            xrec: xrec.clone(),
            rec: Rc::downgrade(rec),
            entered: rec.borrow().fields.to_vec(),
            touches: Vec::new(),
            kept_by_before_event: false,
            whole_write: false,
            version_at_start: rec.borrow().version_entry.0.as_ref().map(|h| Rc::clone(&h.source)),
            raises: Vec::new(),
            own_level: OwnLevel::default(),
            at_start: (self.tx.write_log_mark(), Self::origin_facts(&rec.borrow())),
        });
        let r = hooks(self);
        self.validate_sites.pop();
        if pushed {
            self.validating.pop();
        }
        r
    }

    /// Whether the one Validate of the record at `handle` that runs now is a `Record.Validate` AL code called: the call site
    /// corpus:"XTP XRec Table Proc Tests" measures (corpus:"XTP XRec Table Proc Tests"/Stored, corpus:"XTP XRec Table Proc Tests"/Fresh, called from a test codeunit, no Validate of the
    /// record nested in another).
    pub(super) fn sole_validate_from_al(&self, handle: usize) -> bool {
        self.sole_validate_from_al_depth(handle).is_some()
    }

    /// [`Session::sole_validate_from_al`], with the Validate's trigger running in frame `depth` (from the outside in).
    pub(super) fn sole_validate_from_al_at(&self, handle: usize, depth: usize) -> bool {
        self.sole_validate_from_al_depth(handle) == Some(depth)
    }

    /// How many Validates of the record at `handle` run now, when each is a `Record.Validate` AL code called and the
    /// innermost one's trigger runs in frame `depth` (from the outside in); `None` otherwise. One is the
    /// [`Session::sole_validate_from_al_at`] shape; two or more is a `Record.Validate` inside another `Record.Validate` of
    /// the same record, the inner statement run by a routine of the cells ([`Session::validate_statement_has_cells`]; corpus PR 2060,
    /// ByValueHandOnView.al :2540).
    pub(super) fn al_validates_at(&self, handle: usize, depth: usize) -> Option<usize> {
        let (mut count, mut last) = (0, None);
        for v in self.validate_sites.iter().filter(|v| v.handle == handle) {
            if v.site != Some(ValidateSite::AlRecordValidate) || !self.validate_statement_has_cells(v.depth) {
                return None;
            }
            (count, last) = (count + 1, Some(v.depth));
        }
        (last? == depth).then_some(count)
    }

    /// Whether the moment the `Record.Validate` statement whose trigger runs in frame `depth` runs in is one the cells of
    /// assumption `by-value-validate-hand-on` have (corpus PR 2060 at c8127ce14): every frame from the test method up is the
    /// frame of a codeunit (a procedure, a subscriber, a TryFunction, a ModalPageHandler, OnRun: :699-1832, :2225-2266,
    /// ByValueHandOnEdgeCells.al :1379-1402), a table (a procedure, OnInsert, OnModify, OnDelete, OnRename, a field's
    /// OnValidate: :2489-2564, :1425-1494), or the OnAction of a page action (:2421-2466) and the procedures of that page it calls. The frames of the test runner below the test method
    /// are not read. The answer does not depend on how many calls lie between a trigger and the statement. Kept as main answers:
    /// a report other than [`Session::report_frame_has_cells`] names, a query, an XmlPort,
    /// and a page's OnAfterGetRecord (:1553-1573: the page whose Rec it is has no route to read while it opens, and its cells
    /// have no filter a copy could lose).
    fn validate_statement_has_cells(&self, depth: usize) -> bool {
        let routine_at = |i: usize| self.frames.get(i).zip(self.call_stack.get(i));
        let is_test_method = |i: usize| {
            routine_at(i).is_some_and(|(&o, f)| {
                (self.engine.program.objects[o].routines[f.routine].attributes.iter())
                    .any(|a| a.name.eq_ignore_ascii_case("Test"))
            })
        };
        let Some(first) = (0..depth).find(|&i| is_test_method(i)) else {
            return false;
        };
        (first..depth).all(|i| {
            let Some((&o, f)) = routine_at(i) else {
                return false;
            };
            let object = &self.engine.program.objects[o];
            match object.kind {
                ObjKind::Codeunit | ObjKind::Table => true,
                // A procedure or a run trigger of a report of one data item (corpus PR 2268,
                // record/filters/ByValueReportCaller.al).
                ObjKind::Report => self.report_frame_has_cells(o, f.routine),
                // A procedure of a page called from a measured action of the same page answers as the action does.
                ObjKind::Page => {
                    self.page_action_at(i)
                        || (!object.routines[f.routine].is_trigger
                            && (first..i).any(|j| {
                                self.frames[j] == o
                                    && std::ptr::eq(self.call_stack[j].instance, f.instance)
                                    && self.page_action_at(j)
                            }))
                }
                _ => false,
            }
        })
    }

    /// Whether routine `routine` of report `o` is one the cells of corpus PR 2268 start the Validate from, or call it through
    /// (record/filters/ByValueReportCaller.al with ByValueReportCallerObjects.al): a procedure, OnPreReport, OnPostReport or
    /// a trigger of the data item, in a report of one data item that no reportextension changes. OnInitReport, a request
    /// page's trigger and a report of several data items have no cell.
    fn report_frame_has_cells(&self, o: usize, routine: usize) -> bool {
        let object = &self.engine.program.objects[o];
        let Some(report) = &object.report else {
            return false;
        };
        let [item] = report.items.as_slice() else {
            return false;
        };
        let run_triggers = [
            report.on_pre,
            report.on_post,
            item.on_pre,
            item.on_after_get,
            item.on_post,
        ];
        report.extensions.is_empty() && (!object.routines[routine].is_trigger || run_triggers.contains(&Some(routine)))
    }

    /// Whether the code of a page runs now (a frame of a page object is on the stack): a page's action or a procedure of it.
    pub(super) fn validate_runs_under_page_code(&self) -> bool {
        self.frames
            .iter()
            .any(|&o| self.engine.program.objects[o].kind == ObjKind::Page)
    }

    /// Whether exactly two Validates of the record at `handle` run now, both a `Record.Validate` AL code called, the outer one's
    /// trigger in frame `outer` and the nested one's in frame `inner` (record/validate/XRecValidateSteps.al `Inner_Rename` :442,
    /// corpus PR 1885: the nested trigger's Rename, `Session::rename_in_nested_trigger`).
    pub(super) fn two_validates_from_al_at(&self, handle: usize, (outer, inner): (usize, usize)) -> bool {
        (self.validate_sites.iter())
            .filter(|v| v.handle == handle)
            .map(|v| matches!(v.site, Some(ValidateSite::AlRecordValidate)).then_some(v.depth))
            .eq([Some(outer), Some(inner)])
    }

    /// [`Session::sole_validate_from_al_at`] for the Validate of a TestPage control on the line of a trapped static list
    /// (`ValidateSite::TestPageControl::trapped_static_list_line`, and no other page flag).
    pub(super) fn sole_validate_list_line_at(&self, handle: usize, depth: usize) -> bool {
        matches!(
            self.sole_validate_run(handle),
            Some(ValidateRun {
                site: Some(ValidateSite::TestPageControl {
                    new_line_of_trapped_static_card: false,
                    after_go_to_key_on_card: false,
                    trapped_multi_part_card_new_edit: false,
                    trapped_static_list_line: true,
                }),
                depth: d,
                ..
            }) if *d == depth
        )
    }

    /// The call site of the one Validate of the record at `handle` that runs now; `None` when none runs, when one is nested
    /// in another, or when the site is not named.
    pub(super) fn sole_validate_site(&self, handle: usize) -> Option<&ValidateSite> {
        self.sole_validate_run(handle)?.site.as_ref()
    }

    /// The one Validate of the record at `handle` that runs now; `None` when none runs or when one is nested in another.
    pub(super) fn sole_validate_run(&self, handle: usize) -> Option<&ValidateRun> {
        let mut running = self.validate_sites.iter().filter(|v| v.handle == handle);
        match (running.next(), running.next()) {
            (Some(run), None) => Some(run),
            _ => None,
        }
    }

    /// Notes that record method `method` runs on `rec`: when it writes the record (its buffer or its row) or reads it again,
    /// each running Validate of it counts as touched (`ValidateRun::touched`). The match names every method, so a new one
    /// must choose. A method that only reads the buffer or the view (TestField, GetFilter, FieldCaption), sets the view, the
    /// key or the fields to load (SetRange, SetCurrentKey, SetLoadFields), or works on the record's links or the table does
    /// not. CalcFields of FlowFields changes FlowFields only, which shows in the fields (`ValidateRun::entered`); its load of a
    /// Blob field touches (`Session::note_blob_load_under_validate`). CalcSums writes Normal fields, so it touches (review of
    /// PR 9063, round 3).
    pub(crate) fn note_record_op_under_validate(&mut self, method: RecordOp, rec: &Rec, args: &[Value]) {
        use RecordOp::*;
        let writes_or_reads = match method {
            CalcSums | ChangeCompany | Clear | Copy | Delete | DeleteAll | Find | FindFirst | FindLast | FindSet
            | Get | GetBySystemId | Init | Insert | LoadFields | Modify | ModifyAll | Next | Rename | SetPosition
            | TransferFields | Truncate | Validate => true,
            AddLink | AddLoadFields | AreFieldsLoaded | Ascending | CalcFields | ClearMarks | Consistent
            | CopyFilter | CopyFilters | CopyLinks | Count | CountApprox | CurrentCompany | CurrentKey | DeleteLink
            | DeleteLinks | FieldActive | FieldCaption | FieldError | FieldName | FieldNo | FilterGroup
            | GetAscending | GetFilter | GetFilters | GetPosition | GetRangeMax | GetRangeMin | GetView | HasFilter
            | HasLinks | IsDirty | IsEmpty | IsTemporary | LockTable | Mark | MarkedOnly | ReadConsistency
            | ReadIsolation | ReadPermission | RecordId | RecordLevelLocking | Relation | Reset | SecurityFiltering
            | SetAscending | SetAutoCalcFields | SetBaseLoadFields | SetCurrentKey | SetFilter | SetLoadFields
            | SetRange | SetRecFilter | SetView | TableCaption | TableName | TestField | WritePermission => false,
        };
        if writes_or_reads {
            let validate = (method == Validate).then(|| {
                let handle = Rc::as_ptr(rec) as usize;
                let site = self.validate_site.filter(|(h, _)| *h == handle).map(|(_, s)| s);
                super::arg_pos(args, 0)
                    .ok()
                    .map(|pos| (pos, site, args.get(1).is_some()))
            });
            let run_trigger = matches!(method, Insert | Modify | Delete) && super::arg_bool(args, 0).unwrap_or(false);
            self.mark_validates_touched(rec, Some(method), validate.flatten(), run_trigger);
        }
    }

    /// Notes a builtin call (`exec/run.rs` `run_builtin`) that writes into a field of a record through its receiver: each
    /// running Validate of that record counts as touched. The calls: `Blob.CreateOutStream`, `Blob.Import` (review of PR
    /// 9063, round 3); `Media.ImportStream`, `Media.ImportFile`, `MediaSet.ImportStream`, `MediaSet.ImportFile`,
    /// `MediaSet.Insert`, `MediaSet.Remove` (issue 9161). A list, because a receiver is written back after every method, a
    /// reading one (`HasValue`, `Count`) too. No cell of assumption `xrec-table-proc-routes` writes a field these ways.
    pub(crate) fn note_builtin_field_write(
        &mut self,
        site: &crate::exec::BuiltinSite,
        f: &mut Frame,
    ) -> Result<(), Signal> {
        use al_builtins::builtin_id::ids;
        let writes = matches!(
            site.id,
            ids::BLOB_CREATEOUTSTREAM_1
                | ids::BLOB_IMPORT_1
                | ids::MEDIA_IMPORTSTREAM_1
                | ids::MEDIA_IMPORTSTREAM_2
                | ids::MEDIA_IMPORTFILE_1
                | ids::MEDIASET_IMPORTSTREAM_1
                | ids::MEDIASET_IMPORTFILE_1
                | ids::MEDIASET_INSERT_1
                | ids::MEDIASET_REMOVE_1
        );
        match &site.receiver_arg {
            Some(al_ir::Arg::Ref(place)) if writes => self.note_by_ref_write(place, f),
            _ => Ok(()),
        }
    }

    /// Notes a by-reference write into `place` while a Validate runs: when `place` is a field of a record, each running
    /// Validate of that record counts as touched. The one note for every by-reference write-back of a native call: a
    /// builtin's operands (`interp.rs` `builtin_write_back`, shared by `run_native` and `run_stream_builtin`: `Evaluate`,
    /// `Clear`, `InStream.ReadText`, `Dictionary.Get` into a field and the like), a builtin's receiver
    /// (`note_builtin_field_write`), and a DotNet member's `var` arguments (`dotnet/mod.rs`: a registry member with
    /// `call_ref` such as `Dictionary.TryGetValue`, and the by-reference values the .NET sidecar returns such as
    /// `Int32.TryParse`) (issue 9161, reviews of PR 9163). No cell of assumption `xrec-table-proc-routes` writes a field
    /// through one.
    /// It also marks a bound `var` Decimal parameter written (`var_decimal_field::mark_place_written`, issue 9548).
    pub(crate) fn note_by_ref_write(&mut self, place: &al_ir::Place, f: &mut Frame) -> Result<(), Signal> {
        crate::var_decimal_field::mark_place_written(f, place);
        if self.validate_sites.is_empty() {
            return Ok(());
        }
        if let al_ir::Place::Field(base, _) = place
            && let Value::Record(rc) = self.read(base, f)?
        {
            self.mark_validates_touched(&rc, None, None, false);
        }
        Ok(())
    }

    /// Notes that AL code raised the event publisher `routine` of object `object` (`dispatch.rs` `publish`), on every running
    /// Validate of any record.
    pub(crate) fn note_raise_under_validate(&mut self, object: usize, routine: usize) {
        for v in &mut self.validate_sites {
            match v.raises.iter_mut().find(|(o, r, _)| (*o, *r) == (object, routine)) {
                Some((_, _, n)) => *n = n.saturating_add(1),
                None => v.raises.push((object, routine, 1)),
            }
        }
    }

    /// Notes that `CalcFields` loaded a Blob field of `rec` from its stored row (`flowfields.rs` `calc_fields_asked`): a
    /// Normal field written, so each running Validate of it counts as touched (issue 9161).
    pub(crate) fn note_blob_load_under_validate(&mut self, rec: &Rec) {
        self.mark_validates_touched(rec, None, None, false);
    }

    /// Notes the touch `op` (`validate`: the Validate's field, site and value) on each running Validate of `rec`.
    fn mark_validates_touched(
        &mut self,
        rec: &Rec,
        op: Option<RecordOp>,
        validate: Option<ValidateCall>,
        run_trigger: bool,
    ) {
        let touch = Touch {
            run_trigger,
            ..self.touch_here(op, validate)
        };
        self.for_each_validate_of(rec, |v, innermost| {
            if v.touches.len() < TOUCHES_KEPT {
                v.touches.push(touch);
            }
            if innermost {
                v.own_level.touches.push(touch);
            }
        });
    }

    /// Runs `note` on each running Validate of `rec`, telling it whether it is the innermost one (`ValidateRun::own_level`).
    fn for_each_validate_of(&mut self, rec: &Rec, mut note: impl FnMut(&mut ValidateRun, bool)) {
        let handle = Rc::as_ptr(rec) as usize;
        let innermost = self.validate_sites.iter().rposition(|v| v.handle == handle);
        for (i, v) in self.validate_sites.iter_mut().enumerate() {
            if v.handle == handle {
                note(v, Some(i) == innermost);
            }
        }
    }

    /// The touch `op` (`validate`: the Validate's field, site and value) called by the innermost frame.
    fn touch_here(&self, op: Option<RecordOp>, validate: Option<ValidateCall>) -> Touch {
        let caller = self
            .frames
            .last()
            .zip(self.call_stack.last())
            .map(|(&o, f)| (o, f.routine, f.event));
        Touch {
            op,
            depth: self.call_stack.len(),
            caller,
            validate,
            run_trigger: false,
        }
    }

    /// Puts `fields`, taken from another record, into the record `rec` (its state `d`, borrowed) in place of its own, and notes
    /// that (`Session::note_fields_from_other_record`). The one owner for each writer of a whole record into a record variable
    /// that is no record method (those note `Session::note_record_op_under_validate`): an assignment and a write-back
    /// (`interp.rs` `write_as_general`), `RecordRef.SetTable` (`refs.rs`), `Page.GetRecord` (`page_get_record.rs`) and
    /// `Page.SetSelectionFilter` (`pageops.rs`). It also notes the write on a running `Insert(true)` or `Delete(true)` of `rec`
    /// (`Session::note_ext_before_touch`). An assignment then puts its source's version in place of the marked one. Returns
    /// the fields it replaced.
    pub(crate) fn replace_record_fields(
        &mut self,
        rec: &Rec,
        d: &mut RecordState,
        fields: Fields,
        writer: WholeWriter,
    ) -> Fields {
        self.note_fields_from_other_record(rec, d, writer);
        self.end_codeunit_read_in(None, d);
        super::row_source::after_whole_write(d, writer == WholeWriter::Assignment);
        super::handed_back::end(d);
        self.note_record_touch(None, rec, &[]);
        // `TransferFields(Src, false)` leaves xRec the copy of the call (act 13, XRecRecMethodsSObjects.al:54).
        if writer != WholeWriter::TransferFields {
            self.note_write_call_touch(None, rec);
        }
        std::mem::replace(&mut d.fields, fields)
    }

    /// Notes that another record's fields went into the record `rec` (its state `d`, borrowed), which keeps its row version:
    /// on every running Validate of `rec` (`ValidateRun::whole_write`), on the buffer's row version
    /// (`HeldVersion::fields_replaced`) and on the buffer (`RecordState::fields_from_other`, until a `Clear`), and ends its note of an import (`uncreated_import.rs`). The writers: `Session::replace_record_fields` and `Record.TransferFields`
    /// (`recmeta.rs`), which keeps the version unless it takes the key from a record of the same table.
    pub(crate) fn note_fields_from_other_record(&mut self, rec: &Rec, d: &mut RecordState, writer: WholeWriter) {
        let write = self.touch_here(None, None);
        self.for_each_validate_of(rec, |v, innermost| {
            v.whole_write = true;
            if innermost {
                v.own_level.whole_writes.push((write, writer));
            }
        });
        if let Some(h) = d.version_entry.0.as_mut() {
            h.fields_replaced = true;
        }
        d.fields_from_other = true;
        d.uncreated_import.end();
    }

    /// The depth of the call stack the trigger of the one Validate of the record at `handle` runs at, when that Validate is a
    /// `Record.Validate` AL code called and no other Validate of the record runs.
    fn sole_validate_from_al_depth(&self, handle: usize) -> Option<usize> {
        match self.sole_validate_run(handle)? {
            &ValidateRun {
                site: Some(ValidateSite::AlRecordValidate),
                depth,
                ..
            } => Some(depth),
            _ => None,
        }
    }

    /// The caller's xRec that a procedure of table `object`, called on the record `rc` from the code running in frame `f`,
    /// shares: the caller's own xRec handle when the call is one of these, `None` otherwise (a plain call, whose xRec is the
    /// blank record `enter_record` makes: corpus:"PW Table Globals Probe"/XRecPlainProc_ChangedInMemory_NotModified, corpus:"PW Table Globals Probe"/XRecPlainProc_AfterGet, corpus:"PW Table Globals Probe"/XRecPlainProc_AfterModify, corpus:"PW Table Globals Probe"/XRecPlainProc_GlobalsSetThroughXRecStayVisible, corpus:"PW Table Globals Probe"/Rename_OnRenameSeesTheVariablesGlobals XRecPlainProc_*).
    /// - Page code calls it on the page's Rec (`Rec.InitType()`): the page's xRec, as the page's triggers see it (Sales
    ///   Invoice Subform.OnNewRecord calls Rec.InitType, which copies xRec.Type; pages/xrec-in-table-procedure/
    ///   corpus:"LT XRP Tests" `proc xRec=2/22/two`).
    /// - Measured, for the call site `ValidateSite::AlRecordValidate` alone (`sole_validate_from_al`): a field OnValidate of the
    ///   table, or a field OnValidate or OnAfterValidate of one of its table extensions, calls a procedure of the base table on
    ///   Rec (`Rec.Proc()`, `this.Proc()` or unqualified): the trigger's xRec, on a stored and on a fresh record; what the
    ///   procedure assigns to xRec shows in the trigger after the call (record/validate/XRecTableProcCalls.al:186-339, al-runner
    ///   issues 7785 and 7792; the unqualified call from the table: corpus:table:"LT BP xRec Proc Row", corpus:"Test xRec Contracts"/TableProcedure_xRecAndCurrFieldNo_ExternalAndInternalCall_BP).
    /// - Not measured, at every other call site of the Validate (a TestPage write, FieldRef.Validate, a Variant value, an XmlPort
    ///   field, a part's link, an action's stamp, a Validate nested in another of the record, a site that names none): the same
    ///   call from the table's own field OnValidate. Microsoft's Subscription Billing test Service Object
    ///   Test.CheckChangeServiceObjectSN needs the trigger's xRec, so it is taken on assumption
    ///   `xrec-table-proc-from-field-validate` (al-runner issue 7785), and only when that xRec holds other values than the blank
    ///   record a plain call gets (else the two read the same).
    ///
    /// A call from the table's own OnInsert, OnModify or OnDelete or a table extension's OnBeforeModify, in the chains
    /// corpus:"XTC XRec Through Cu Tests" pins (`Rec.Proc()`, corpus:"XTC XRec Through Cu Tests"/OnInsert_RecProc, corpus:"XTC XRec Through Cu Tests"/OnInsert_RecProcValidates, corpus:"XTC XRec Through Cu Tests"/OnModify_Codeunit, corpus:"XTC XRec Through Cu Tests"/OnModify_RecProc, corpus:"XTC XRec Through Cu Tests"/OnModify_RecProcValidates, corpus:"XTC XRec Through Cu Tests"/OnDelete_Codeunit, corpus:"XTC XRec Through Cu Tests"/OnDelete_RecProc, corpus:"XTC XRec Through Cu Tests"/OnDelete_RecProcValidates, corpus:"XTC XRec Through Cu Tests"/ExtOnBeforeModify_RecProc, corpus:"XTC XRec Through Cu Tests"/ExtOnBeforeModify_RecProcValidates): a copy of the trigger's xRec
    /// values (`running_call_xrec.rs` `write_trigger_own_call_xrec`). Every other call from the table's or a table extension's
    /// own code keeps the blank xRec of a plain call, unprobed (those triggers on other buffers or through other procedures,
    /// OnRename, OnBeforeValidate, another record variable, a table extension's own procedure, a table extension's trigger at a
    /// call site that is not measured). A subscriber of a validate event calling it on Rec: [`Session::validate_event_xrec`].
    /// A call from other code: [`Session::running_call_xrec`].
    pub(crate) fn table_proc_xrec(&mut self, object: usize, rc: &Rec, f: &Frame) -> ProcXrec {
        if let Some(x) = self.frame_xrec(object, rc, f) {
            return ProcXrec::Shared(x);
        }
        if let Some(x) = self.validate_event_xrec(object, rc, f) {
            return ProcXrec::Shared(x);
        }
        match self.running_call_xrec(object, rc, f) {
            // A table procedure called on a record variable after its Rename (`xrec_operation.rs`, clause (2)).
            ProcXrec::Plain => self
                .rename_rest_xrec(object, rc)
                .map_or(ProcXrec::Plain, ProcXrec::PlainWith),
            other => other,
        }
    }

    /// The caller's xRec of [`Session::table_proc_xrec`] that the code running in frame `f` holds (the cases listed there).
    fn frame_xrec(&mut self, object: usize, rc: &Rec, f: &Frame) -> Option<Rec> {
        let from_al_validate = self.sole_validate_from_al(Rc::as_ptr(rc) as usize);
        let (caller_xrec, measured) = {
            let fi = f.instance.borrow();
            let objects = &self.engine.program.objects;
            let o = &objects[fi.object as usize];
            let (Value::Record(caller_rec), Value::Record(caller_xrec)) =
                (&fi.globals[o.rec_slot?], &fi.globals[o.xrec_slot?])
            else {
                return None;
            };
            if !Rc::ptr_eq(caller_rec, rc) {
                return None;
            }
            if o.kind == ObjKind::Page {
                return Some(caller_xrec.clone());
            }
            let trigger = objects[f.object].routines.get(f.routine).filter(|r| r.is_trigger)?;
            let field_on_validate = trigger.field.is_some() && trigger.name.eq_ignore_ascii_case("OnValidate");
            // The table's own field OnValidate.
            let own =
                o.kind == ObjKind::Table && f.object == object && fi.object as usize == object && field_on_validate;
            let owner = |x: usize| self.table_or_its_extension(x, object);
            let modify = trigger.container.as_ref().is_some_and(|(sec, _)| sec == "modify");
            let measured = from_al_validate
                && objects[object].kind == ObjKind::Table
                && owner(f.object)
                && owner(fi.object as usize)
                && (field_on_validate || (modify && trigger.name.eq_ignore_ascii_case("OnAfterValidate")));
            if !measured && !own {
                return None;
            }
            (caller_xrec.clone(), measured)
        };
        if measured {
            return Some(caller_xrec);
        }
        let blank = self.initial_fields(rc.borrow().table as usize);
        let differs = !Self::same_values(&caller_xrec.borrow().fields, &blank);
        (differs && assumptions::hit(Assumption::XrecTableProcFromFieldValidate)).then_some(caller_xrec)
    }

    /// Whether object `x` is table `object` itself or one of its table extensions.
    pub(super) fn table_or_its_extension(&self, x: usize, object: usize) -> bool {
        x == object || self.objects_extension_of(x, object)
    }

    /// Whether object `x` is a table extension of table `table`.
    pub(super) fn objects_extension_of(&self, x: usize, table: usize) -> bool {
        let objects = &self.engine.program.objects;
        objects[x].kind == ObjKind::TableExtension && objects[x].extends_id == objects[table].id
    }

    /// The before-image of the innermost running Validate of the record at `handle`, when the Validate about to start is
    /// nested in it by the table's own code: it then sees that before-image as xRec (record/TestXRecContracts.al:133, a
    /// Validate that the table's OnValidate trigger nests). `None` when no Validate of the record runs, or when other code
    /// nests it (an event subscriber of the validate events, a codeunit that OnValidate calls): that Validate sees the
    /// record as it is when it starts, as an unnested one does (corpus:"LT VS Validate In Subscriber"
    /// AfterValidateSubscriber_* `B(rec=BLUE,x=BLUE)`, corpus:"LT VS Validate In Subscriber"/OnValidate_CodeunitValidatesSameFieldAgain
    /// OnValidate_CodeunitValidatesSameFieldAgain `B(rec=INNER,x=BLUE)`; al-runner issue 6924 item 3.9).
    /// A part's link stamp is the platform's own Validate: it sees the blank line it pushed whatever code runs
    /// (corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_New_ThenType `T.Doc.V(H1 x= ln=0)`). A Validate that other
    /// code nests in the stamp sees the record as it is, as in any other Validate (corpus PR 2803, codeunit "TBL QXT Tests").
    pub(crate) fn outer_validate_before(
        &self,
        handle: usize,
        site: Option<ValidateSite>,
        table_object: usize,
    ) -> Option<BeforeImage> {
        let (_, before) = self.validating.iter().rev().find(|(h, _)| *h == handle)?;
        let own = self
            .frames
            .last()
            .is_some_and(|&o| self.table_or_its_extension(o, table_object));
        let stamp = site == Some(ValidateSite::PartLink) && self.link_stamp(handle).is_some();
        (own || stamp).then(|| before.clone())
    }

    /// The xRec handle a Validate of `rec` (at `handle`, called from `site`, `with_value` whether it hands a new value,
    /// `before` its `validate_before_image`) hands
    /// its triggers and validate events when the table's own code nests it in a running Validate of the same record variable:
    /// the outer Validate's own handle, so the whole nest has one xRec and every writer (a trigger, a table extension validate
    /// trigger, a validate event subscriber, a table procedure) is seen by every later reader at every level. Pinned for one
    /// nest by corpus:"XRS Tests"/Subscriber_VarRec_NestedOuterAssignsXRecFirst, corpus:"XRS Tests"/Subscriber_VarRec_NestedInnerAssignsXRecFirst, corpus:"XRS Tests"/Subscriber_VarRec_NestedProcedureFiltersXRec, corpus:"XRS Tests"/Subscriber_VarRec_NestedThroughRecDotProcedure (assign before the nest corpus:"XRS Tests"/Subscriber_VarRec_NestedOuterAssignsXRecFirst, assign in it corpus:"XRS Tests"/Subscriber_VarRec_NestedInnerAssignsXRecFirst,
    /// filter in it corpus:"XRS Tests"/Subscriber_VarRec_NestedProcedureFiltersXRec) and across the other nests corpus:"XNV Tests" measured
    /// (corpus:"XNV Tests"/Validate_OneProcOuterAssigns_OneXRec, corpus:"XNV Tests"/Validate_TwoLevelInnerAssigns_OneXRec,
    /// corpus:"XNV Tests"/Validate_FromMessageHandler_OneXRec), each fact of `nest_shape_measured` by equality. `None`, the
    /// caller's own copy of the outer before-image (`validate_before_image`), for every other nest: no cell measures them.
    /// While a write trigger of a CRM table runs on `rec`, an xRec whose reads refuse: no cell reads one there (`crm/triggers.rs`).
    pub(crate) fn nested_validate_xrec(
        &self,
        handle: usize,
        site: Option<ValidateSite>,
        with_value: bool,
        rec: &Rec,
        before: &BeforeImage,
    ) -> Option<Rec> {
        let table = rec.borrow().table as usize;
        if let Some(mark @ crate::crm::XREC_OF_CRM_TRIGGER) = self.ext_trigger_xrec_running(table, rec) {
            let image = (rec.borrow().fields.to_vec(), Some(mark));
            return Some(Self::validate_xrec_handle(rec, &image));
        }
        if self.link_stamp(handle).is_some() {
            return self.stamp_xrec(handle, site, rec, before);
        }
        let from_al = Some(ValidateSite::AlRecordValidate);
        if site != from_al || !with_value {
            return None;
        }
        let runs: Vec<&ValidateRun> = self.validate_sites.iter().filter(|v| v.handle == handle).collect();
        let (first, innermost) = (runs.first()?, runs.last()?);
        let (o, i) = (innermost.depth, self.call_stack.len());
        if o >= i || i != self.frames.len() {
            return None;
        }
        let measured = runs.len() < NESTED_VALIDATES_MEASURED
            && runs.iter().all(|r| Rc::ptr_eq(&r.xrec, &first.xrec))
            && self.nest_shape_measured(rec, &runs)
            && super::XrecView::of(&first.xrec.borrow()).untouched();
        measured.then(|| first.xrec.clone())
    }

    /// Whether the Validates `runs` of one record `rec` (the innermost one's trigger in frame `o`, the code running now in
    /// frame `i - 1`) are the nest record/validate/XRecNestedValidateShapes.al measured, corpus:"XNV Tests": every
    /// fact by equality, the record untouched, or holding the view the one-view rule copied to it
    /// (`xrec_view_to_rec`, assumption `xrec-rec-one-view`): without that rule the record is untouched. The one place that says what the measured nest is; `nested_validate_xrec` and
    /// `xrec_view_to_rec` both read it.
    pub(super) fn nest_shape_measured(&self, rec: &Rec, runs: &[&ValidateRun]) -> bool {
        let (Some(first), Some(innermost)) = (runs.first(), runs.last()) else {
            return false;
        };
        let from_al = Some(ValidateSite::AlRecordValidate);
        let table = rec.borrow().table as usize;
        let (o, i) = (innermost.depth, self.call_stack.len());
        first.site == from_al
            && first.with_value
            && self.outer_callers_measured(first.depth)
            && self.field_on_validate_at(table, o)
            && i - o - 1 <= super::running_call_xrec::NESTING_PROCEDURES_MEASURED
            && self.own_procedures_between(table, o, i)
            && ((o + 1)..i).all(|d| self.routine_at(d).1.attributes.is_empty())
            && Self::buffer_of_own_insert(&rec.borrow())
            && self.buffer_version_measured(&rec.borrow(), first.depth, runs)
            && (super::XrecView::of(&rec.borrow()).untouched()
                || rec.borrow().view_assumptions.contains(&Assumption::XRecRecOneView))
    }

    /// Whether the buffer `r` of the nest whose outermost Validate's trigger runs in frame `o` (the nest's Validates `runs`)
    /// holds a row version as the cells of record/validate/XRecNestedValidateShapes.al did, each inserting in the test that
    /// validates: the version its own variable's Insert gave it in the running test, with no guarded Insert that answered
    /// false, no Delete and no other record's fields written into the buffer since (`HeldVersion::fields_replaced`: `:=`,
    /// RecordRef.SetTable, Page.GetRecord, Page.SetSelectionFilter, TransferFields), the variable's later Modify, Rename and
    /// reads each giving it a new version source (every cell but one inserts with the variable it validates, :775); or that
    /// version taken by `:=` straight from that variable, validated from a `[MessageHandler]`
    /// (Validate_FromMessageHandler_OneXRec, :1876), with no guarded Insert of that variable that answered false before
    /// the `:=` either (`HeldVersion::failed_insert_before_copy`; :1876 has none). In both, the buffer holds when the
    /// nested Validate starts the version source it held when the outermost one started (`ValidateRun::version_at_start`),
    /// and no running Validate of the nest saw another record's fields written into the record (`ValidateRun::whole_write`).
    pub(super) fn buffer_version_measured(&self, r: &RecordState, o: usize, runs: &[&ValidateRun]) -> bool {
        let Some(h) = r.version_entry.0.as_ref() else {
            return false;
        };
        let same_test = h.source.tests == self.pages.test_methods_started;
        let kept = runs[0]
            .version_at_start
            .as_ref()
            .is_some_and(|s| Rc::ptr_eq(s, &h.source));
        let no_whole_write = runs.iter().all(|v| !v.whole_write);
        let arm = match (
            h.via,
            h.source.how,
            h.failed_inserts,
            h.failed_insert_before_copy,
            h.deleted,
            h.fields_replaced,
            h.carried_from,
        ) {
            (VersionVia::Own, VersionHow::OwnInsert, 0, false, false, false, None) => true,
            (VersionVia::Assigned, VersionHow::OwnInsert, 0, false, false, false, Some(VersionVia::Own)) => {
                self.attribute_names(o - 1) == ["messagehandler"]
            }
            _ => false,
        };
        arm && same_test && kept && no_whole_write
    }

    /// The attribute names of the routine in frame `d`, lowercase and sorted.
    fn attribute_names(&self, d: usize) -> Vec<String> {
        let mut n: Vec<String> = self
            .routine_at(d)
            .1
            .attributes
            .iter()
            .map(|a| a.name.to_ascii_lowercase())
            .collect();
        n.sort();
        n
    }

    /// Whether the trigger of the outermost Validate of a nest, in frame `o`, is called as record/validate/
    /// XRecNestedValidateShapes.al measured (corpus:"XNV Tests"): from the `[Test]` procedure of a test
    /// codeunit (also one naming handlers, no other attribute), directly or through one procedure of that codeunit with no
    /// attribute (corpus:"XRS Tests"/Subscriber_VarRec_NestedOuterAssignsXRecFirst, corpus:"XRS Tests"/ValidateItemAndObserve), `[TryFunction]` (under no other try scope; its result
    /// used, or as a statement, which the runner does not tell apart) or `[MessageHandler]`; no event or trigger frame between.
    pub(super) fn outer_callers_measured(&self, o: usize) -> bool {
        let base = self.test_frame_base();
        if !(base + 1..=base + 2).contains(&o) {
            return false;
        }
        let first = self.frames[base];
        let tries = (base..o)
            .filter(|&d| self.attribute_names(d) == ["tryfunction"])
            .count();
        Self::is_test_codeunit(&self.engine.program.objects[first])
            && self.tx.try_depth == tries
            && (base..o).all(|d| {
                let measured: &[&[&str]] = if d == base {
                    &[&["test"], &["handlerfunctions", "test"]]
                } else {
                    &[&[], &["tryfunction"], &["messagehandler"]]
                };
                self.frames[d] == first
                    && !self.call_stack[d].event
                    && !self.routine_at(d).1.is_trigger
                    && measured.iter().any(|m| self.attribute_names(d) == *m)
            })
    }

    /// The before-image a Validate of `rec` (at `handle`) hands its triggers as xRec, `outer` being `outer_validate_before` and
    /// `with_value` whether the Validate hands a new value.
    /// In a table procedure that no operation of the record called (a plain call, whose xRec is a blank record:
    /// `enter_record`), a Validate of the procedure's own Rec passes that xRec, not the record as it is
    /// (corpus:"LT UP This Field Tests"/UP_This_ValidateTestFieldCompound: `this.Validate(Qty, 5)` after
    /// Qty := 3 sees old=0, and `this.Qty := 7; this.Validate(this.Qty)` sees old=0). In the page's OnModifyRecord a Validate
    /// of the page's Rec passes the page's xRec or is refused (`pages/modify_record_xrec.rs`). Called from other code, the xRec is the record
    /// before the call (corpus:"Test xRec Contracts"/OnValidate_NonNested_InnerTrigger_SeesCurrentBeforeImage, corpus:"Probe Table Events").
    /// The blank xRec of a call [`Session::running_call_xrec`] marked stands for the running call's xRec: the before-image keeps
    /// the mark, so the triggers' and validate events' read of xRec refuses, and a Validate nested in them by the table's code
    /// gets it again (`outer`).
    pub(crate) fn validate_before_image(
        &self,
        handle: usize,
        outer: Option<BeforeImage>,
        rec: &Rec,
        with_value: bool,
    ) -> Result<BeforeImage, Signal> {
        if let Some(b) = outer {
            return Ok(b);
        }
        let depth = self.call_stack.len();
        if let Some(x) = self
            .plain_proc_xrec
            .last()
            .filter(|(h, d, _)| *h == handle && *d == depth)
        {
            let x = x.2.borrow();
            let mark = x.unpinned_buffer.filter(|m| super::unmeasured_xrec_mark(m));
            return Ok((x.fields.to_vec(), mark));
        }
        let before = rec.borrow().fields.clone();
        let image = self
            .modify_record_validate_xrec(handle, &before, with_value)?
            .unwrap_or(before.into_vec());
        Ok((image, None))
    }
}
