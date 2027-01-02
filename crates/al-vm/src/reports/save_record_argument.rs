//! The RecordRef argument of a `Report.SaveAs` to a stream where BC stops the save for it: a Variant that holds another value than a
//! RecordRef, and a RecordRef of a table no data item of the report reads. Entry points: `save_variant_argument` (before the
//! platform's own method starts), and `save_table_not_read` with `answer_table_not_read` (after OnInitReport, before the layout and
//! the parameters are read). Pinned for the static form as Pdf and Xml without parameters (corpus:"SXT SaveAs Other Table Tests");
//! the other shapes run through the assumption `saveas-record-argument`. Where the save without this module raises the same error,
//! it still does, without a mark (`ends_in_no_data_item`).

use super::kept_end::End;
use super::*;
use al_builtins::assumptions::{self, Assumption, HitBits};
use al_builtins::native::{AlError, unpinned_text_error};
use al_builtins::text::Txt;

const ENGLISH: i32 = 1033;
const GERMAN: i32 = 1031;
const PROBE: &str = "saveas-record-argument";

/// A `Report.SaveAs` to a stream, as the two rules read it.
#[derive(Clone, Copy)]
pub(super) struct RecordSave<'a> {
    pub by_variable: bool,
    pub parameters: &'a Txt,
    pub format: &'a str,
    pub record_ref: Option<&'a Value>,
    pub result_used: bool,
}

impl<'a> RecordSave<'a> {
    /// `at`: 0 for a report variable, 1 for the static form.
    pub(super) fn of(
        at: usize,
        parameters: &'a Txt,
        format: &'a str,
        record_ref: Option<&'a Value>,
        result_used: bool,
    ) -> Self {
        RecordSave {
            by_variable: at == 0,
            parameters,
            format,
            record_ref,
            result_used,
        }
    }
}

/// A table no data item of the report reads, of a save BC's answer is measured for ([`Session::save_table_not_read`]).
#[derive(Clone, Copy)]
pub(super) struct NotRead {
    table: u32,
    /// The marks of the check for subscribers, which count only where this module answers.
    marks: HitBits,
}

impl Session {
    /// A Variant that holds a record or a value of a simple type, handed on as the RecordRef, raises TypeConversion, also where the
    /// result is used, and whatever the report is: the static form before anything runs, the variable form after OnInitReport and the request page's OnInit
    /// (corpus:"SXT SaveAs Other Table Tests"/SaveAs_OtherTable_VariantOfRecord,
    /// corpus:"SXT SaveAs Other Table Tests"/SaveAs_DataItemTable_VariantOfRecord_Control). An unassigned Variant and one that
    /// holds an object of a platform type keep the refusal of `report_set_view`. `report`: none for a number no report has.
    pub(super) fn save_variant_argument(
        &self,
        report: Option<&ir::Report>,
        call: RecordSave<'_>,
    ) -> Result<(), Signal> {
        let Some(error) = call.record_ref.and_then(al_builtins::conv::variant_into_record_ref) else {
            return Ok(());
        };
        let record = match call.record_ref {
            Some(Value::Record(rec)) => self.plain_record(&rec.borrow()),
            _ => false,
        };
        if !(record && report.is_some_and(|r| self.record_save_is_pinned(r, call))) {
            assumptions::assume(Assumption::SaveasRecordArgument);
        }
        Err(match error {
            Signal::Error(e) => {
                let german = || al_builtins::conv::record_ref_conversion_text(GERMAN);
                Signal::Error(Box::new(self.in_session_language(*e, german)))
            }
            other => other,
        })
    }

    /// [`Self::save_variant_argument`] on report variable `inst`: the request page's OnInit runs before the raise where nothing ran it
    /// yet (an error it raises goes first), also after CurrReport.Quit in OnInitReport, and the next start of the variable does not run it again. With SaveValues that
    /// next start reads the stored values.
    pub(super) fn save_variant_on_variable(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        quit: bool,
        call: RecordSave<'_>,
    ) -> Result<(), Signal> {
        let (answer, marks) = assumptions::with_marks_apart(|| self.save_variant_argument(Some(schema.report()), call));
        let Err(mut error) = answer else {
            return Ok(());
        };
        if self.page_init_end_is_kept(inst) {
            // An earlier save on the variable went on as without this module, and so does this one.
            assumptions::assume(Assumption::SaveasRecordArgument);
            return Ok(());
        }
        let same = |w: &std::rc::Weak<RefCell<Instance>>| w.as_ptr() == Rc::as_ptr(inst);
        let ran = self.report.report_started.iter().any(|(w, _)| same(w))
            || self.report.report_save_tried.iter().any(same)
            || self.request_page_init_done(inst);
        if !ran {
            match self.request_page_init_at_first_use(inst) {
                Err(Signal::Error(e)) if !quit && init_error_is_measured(&e) => error = Signal::Error(e),
                Err(end @ (Signal::Error(_) | Signal::Unsupported(_))) => {
                    self.report.rp_init_done.retain(|w| !same(w));
                    self.page_init_not_measured(inst, end);
                    return Ok(());
                }
                ran => ran?,
            }
        }
        assumptions::add_hit_bits(marks);
        Err(error)
    }

    /// The table of the RecordRef where no data item of the report or of its extensions reads it and BC's answer to the save is
    /// measured. `None`: the save goes on as without this rule, also while a subscriber the test can see listens to an event BC
    /// raises around the save and this runtime does not.
    pub(super) fn save_table_not_read(
        &self,
        inst: &Inst,
        schema: &Schema,
        call: RecordSave<'_>,
        (target, custom): (&SaveTarget, bool),
    ) -> Result<Option<NotRead>, Signal> {
        let Some(view) = call.record_ref.and_then(open_record_ref) else {
            return Ok(None);
        };
        let table = view.borrow().table;
        let report = schema.report();
        let culture = report.format_region.is_some() || self.variable_culture_of(inst).is_some();
        if custom
            || matches!(target, SaveTarget::File(_))
            || report.processing_only
            || culture
            || property_gates::save_as_declaration_refusals(schema).is_err()
            || self.report_reads(schema, table)
        {
            return Ok(None);
        }
        let (seen, marks) = assumptions::with_marks_apart(|| self.save_event_seen(schema, call));
        if seen {
            return Ok(None);
        }
        Ok(Some(NotRead { table, marks }))
    }

    /// Whether a subscriber the test can see listens to an event of this save: for Xml BC raises SubstituteReport alone, and only for
    /// the static form; for the other formats the layout events. An RDLC report's SubstituteReport is raised before this
    /// (`save_as_raises_events`), but with an empty RecordRef where BC hands over the table, so it counts as well.
    fn save_event_seen(&self, schema: &Schema, call: RecordSave<'_>) -> bool {
        let since = self.since(self.bound_at(), self.design_time_selection().is_some());
        if call.format != "Xml" {
            let own = self.report_management_object();
            return (self.refuse_layout_event_subscribers(schema, "a save", &[], own, since)).is_err();
        }
        !call.by_variable
            && !matches!(
                self.render_event_subscriber(schema, "substitutereport", None, since),
                Ok(None)
            )
    }

    /// Whether the save without this rule reaches the same ReportNoDataItem as BC, before its format and layout are judged
    /// (`report_save_core` asks that afterwards): the statement form, with no OnInit of the request page left to run, a layout of
    /// some kind, and next to parameters only a RecordRef `report_record_ref` reads. Such a save keeps its way.
    pub(super) fn ends_in_no_data_item(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        call: RecordSave<'_>,
    ) -> Result<bool, Signal> {
        let engine = self.engine.clone();
        let page = engine.program.objects[schema.object].page.as_ref();
        let page_init = page.is_some_and(|p| p.triggers.iter().any(|(n, _)| n == "oninit"));
        if call.result_used
            || (page_init && !self.request_page_init_done(inst))
            || self.platform_text_language() == Some(GERMAN)
            || (call.format != "Xml" && self.no_valid_layout(schema)?.is_some())
        {
            return Ok(false);
        }
        let form = match call.by_variable {
            true => RefCall::VariableSaveAs,
            false => RefCall::StaticSaveAs,
        };
        let end = self.report_record_ref(inst, schema, call.record_ref, !call.parameters.is_empty(), form);
        Ok(matches!(end, Err(Signal::Error(_))))
    }

    /// The answer of a save over `table`, which no data item reads ([`Self::save_table_not_read`]): ReportNoDataItem, raised by the
    /// statement form and held as the last error of the false answer
    /// (corpus:"SXT SaveAs Other Table Tests"/SaveAs_OtherTable_RecordRef,
    /// corpus:"SXT SaveAs Other Table Tests"/SaveAs_OtherTable_VariantOfRecordRef). It comes after OnInitReport and the request
    /// page's OnInit, and before the parameters, the layout and the format are looked at. An error of either trigger goes first, and the
    /// static form with its result used answers false for it (corpus-pr3288:"SRE SaveAs Record Edge Tests"). `quit`: OnInitReport of the report variable quit the report.
    pub(super) fn answer_table_not_read(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        mut quit: bool,
        call: RecordSave<'_>,
        NotRead { table, marks }: NotRead,
    ) -> Result<Option<Value>, Signal> {
        if !call.by_variable {
            quit = match self.report_init(inst) {
                Err(Signal::Error(e)) if init_error_is_measured(&e) => {
                    // The statement form raises it without this rule too, unless the format ends the save before OnInitReport.
                    if call.result_used || self.format_unsupported_by_layout(schema, call.format) {
                        assumptions::add_hit_bits(marks);
                        assumptions::assume(Assumption::SaveasRecordArgument);
                    }
                    return self.false_or_raise(e, call.result_used).map(Some);
                }
                Err(end @ (Signal::Error(_) | Signal::Unsupported(_))) => {
                    if self.format_unsupported_by_layout(schema, call.format) {
                        // Without this rule the save ends before OnInitReport.
                        assumptions::assume(Assumption::SaveasRecordArgument);
                    }
                    self.keep_end(inst, End::Init(Err(end)));
                    return Ok(None);
                }
                init => init?,
            };
        }
        if quit {
            let answer = self.quit_over_table_not_read(inst, schema)?;
            if answer.is_some() {
                assumptions::add_hit_bits(marks);
            } else if !call.by_variable {
                self.keep_end(inst, End::Init(Ok(true)));
            }
            return Ok(answer);
        }
        let page_error = match self.request_page_init_unshown(inst, schema) {
            Err(Signal::Error(e)) if init_error_is_measured(&e) => Some(e),
            Err(end @ (Signal::Error(_) | Signal::Unsupported(_))) => {
                self.page_init_not_measured(inst, end);
                return Ok(None);
            }
            ran => {
                ran?;
                None
            }
        };
        if call.by_variable {
            // After a Quit the variable counts as one whose save ended early: a second save is refused (`save_variable_start`).
            self.report_mark_started(inst, Started::SaveAs);
        }
        assumptions::add_hit_bits(marks);
        let plain = (call.record_ref.and_then(open_record_ref)).is_some_and(|view| self.plain_record(&view.borrow()));
        if !(plain && self.record_save_is_pinned(schema.report(), call)) {
            assumptions::assume(Assumption::SaveasRecordArgument);
        }
        if let Some(e) = page_error {
            return self.false_or_raise(e, call.result_used && !call.by_variable).map(Some);
        }
        match self.report_no_data_item(schema, table) {
            Signal::Error(e) => {
                let german = || {
                    let o = &self.engine.program.objects[table as usize];
                    let id = crate::object_ids::declared_id(o.id).unwrap_or_default();
                    format!(
                        "Der Bericht {} hat kein DataItem, das die in der SetTableView-Funktion definierte Tabelle (Tabelle {id} {}) nutzt.",
                        schema.name(),
                        o.name
                    )
                };
                let e = Box::new(self.in_session_language(*e, german));
                self.false_or_raise(e, call.result_used).map(Some)
            }
            refusal => Err(refusal),
        }
    }

    /// CurrReport.Quit in OnInitReport ends such a save without an error, after the page's OnInit; its result is false
    /// (corpus-pr3288:"SRE SaveAs Record Edge Tests").
    pub(super) fn quit_over_table_not_read(&mut self, inst: &Inst, schema: &Schema) -> Result<Option<Value>, Signal> {
        match self.request_page_init_unshown(inst, schema) {
            Err(end @ (Signal::Error(_) | Signal::Unsupported(_))) => {
                self.page_init_not_measured(inst, end);
                return Ok(None);
            }
            ran => ran?,
        };
        assumptions::assume(Assumption::SaveasRecordArgument);
        Ok(Some(Value::Boolean(false)))
    }

    /// The request page's OnInit ended in something no cell holds: the save goes on as without this module. That way may not run the
    /// trigger, so the pass is marked.
    fn page_init_not_measured(&mut self, inst: &Inst, end: Signal) {
        assumptions::assume(Assumption::SaveasRecordArgument);
        self.keep_end(inst, End::PageInit(end));
    }

    /// A record as the pinned calls hand it over: of an ordinary application table, without a filter, a mark or another view.
    fn plain_record(&self, s: &al_builtins::value::RecordState) -> bool {
        self.application_table(s.table as usize)
            && crate::records::plain_view(s)
            && s.filters.is_empty()
            && s.marks.is_empty()
    }

    /// The report of a static call, none for a number no report has.
    pub(super) fn save_report_of(&self, number: Option<&Value>) -> Option<&ir::Report> {
        let Some(Value::Integer(n)) = number else { return None };
        let objects = &self.engine.program.objects;
        objects[report_numbered(objects, *n)?].report.as_ref()
    }

    /// Whether a data item of the report, or one a reportextension adds, is over `table`.
    fn report_reads(&self, schema: &Schema, table: u32) -> bool {
        let over = |i: &ir::ReportItem| i.table == Some(table as usize);
        let report = schema.report();
        report.items.iter().any(over)
            || (report.extensions.iter())
                .filter_map(|&e| self.engine.program.objects[e].report_ext.as_ref())
                .any(|x| x.added.iter().any(|a| over(&a.item)))
    }

    /// The calls and the report of corpus:"SXT SaveAs Other Table Tests"/SaveAs_OtherTable_RecordRef and its siblings: static, no
    /// parameters, Pdf or Xml, no open write transaction, English, corpus:report:"RXD Decl Word" (a Word layout, one data item, no
    /// report trigger, no extension). The record itself: `plain_record`.
    fn record_save_is_pinned(&self, report: &ir::Report, call: RecordSave<'_>) -> bool {
        !call.by_variable
            && call.parameters.is_empty()
            && matches!(call.format, "Pdf" | "Xml")
            && self.platform_text_language() == Some(ENGLISH)
            && matches!(self.in_write_transaction(), Ok(false))
            && report.default_layout_kind == "word"
            && report.items.len() == 1
            && report.extensions.is_empty()
            && report.extension_layouts.is_empty()
            && !report.processing_only
            && !report.has_request_page
            && [report.on_init, report.on_pre, report.on_post, report.on_pre_rendering] == [None; 4]
    }

    /// `e` as it is in English, or with its German text (corpus-pr2894:"SXT SaveAs Other Table Tests"/SaveAs_GlobalLanguage1031); in another language BC translates the text, which no cell holds, so only the code can be read.
    fn in_session_language(&self, mut e: AlError, german: impl FnOnce() -> String) -> AlError {
        match self.platform_text_language() {
            Some(ENGLISH) => e,
            Some(GERMAN) => {
                e.message = german();
                e
            }
            _ => unpinned_text_error(&e.code, PROBE),
        }
    }
}

/// The errors the cells raise in OnInitReport and in the request page's OnInit: `Error` with and without a text, a missing record, a
/// division by zero and TestField (corpus-pr3288:"SRE SaveAs Record Edge Tests").
fn init_error_is_measured(e: &AlError) -> bool {
    save_trigger_error::literal_error(e) || matches!(&*e.code, "DB:RecordNotFound" | "AL:DivideByZero" | "TestField")
}

/// The record of an open RecordRef.
fn open_record_ref(v: &Value) -> Option<Rc<RefCell<al_builtins::value::RecordState>>> {
    let Value::Library(_, h) = v else { return None };
    match &*h.borrow() {
        al_builtins::value::LibraryValue::RecordRef(rec) => Some(rec.clone()),
        _ => None,
    }
}
