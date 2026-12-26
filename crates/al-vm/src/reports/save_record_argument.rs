//! The RecordRef argument of a `Report.SaveAs` to a stream where BC stops the save for it: a Variant that holds another value than a
//! RecordRef, and a RecordRef of a table no data item of the report reads. Entry points: `save_variant_argument` (before the
//! platform's own method starts) and `save_over_other_table` (after OnInitReport, before the layout and the parameters are read).
//! Pinned for the static form as Pdf and Xml without parameters (corpus:"SXT SaveAs Other Table Tests"); every other shape runs
//! through the assumption `saveas-record-argument`.

use super::*;
use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::{AlError, unpinned_text_error};
use al_builtins::text::Txt;

const ENGLISH: i32 = 1033;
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
            Some(Value::Record(rec)) => plain_record(&rec.borrow()),
            _ => false,
        };
        if !(record && report.is_some_and(|r| self.record_save_is_pinned(r, call))) {
            assumptions::assume(Assumption::SaveasRecordArgument);
        }
        Err(match error {
            Signal::Error(e) => Signal::Error(Box::new(self.english_text_only(*e))),
            other => other,
        })
    }

    /// [`Self::save_variant_argument`] on report variable `inst`: the request page's OnInit runs before the raise where nothing ran it
    /// yet, and the next start of the variable does not run it again. `quit`: OnInitReport quit the report; whether the page's OnInit
    /// then runs is not measured.
    pub(super) fn save_variant_on_variable(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        quit: bool,
        call: RecordSave<'_>,
    ) -> Result<(), Signal> {
        let Err(error) = self.save_variant_argument(Some(schema.report()), call) else {
            return Ok(());
        };
        let same = |w: &std::rc::Weak<RefCell<Instance>>| w.as_ptr() == Rc::as_ptr(inst);
        let ran = self.report.report_started.iter().any(|(w, _)| same(w))
            || self.report.report_save_tried.iter().any(same)
            || self.request_page_init_done(inst);
        if !ran {
            if quit && schema.report().has_request_page {
                return unsupported(
                    "a SaveAs with a Variant after CurrReport.Quit in OnInitReport of a report with a request page (not pinned)",
                );
            }
            if self.object_saves_values(schema.object) {
                return unsupported(
                    "a SaveAs with a Variant on a report variable whose request page has SaveValues (when the stored values are read is not pinned)",
                );
            }
            self.request_page_init_at_first_use(inst)?;
        }
        Err(error)
    }

    /// The answer of a save with a RecordRef of a table that no data item of the report or of its extensions reads:
    /// ReportNoDataItem, raised by the statement form and held as the last error of the false answer
    /// (corpus:"SXT SaveAs Other Table Tests"/SaveAs_OtherTable_RecordRef,
    /// corpus:"SXT SaveAs Other Table Tests"/SaveAs_OtherTable_VariantOfRecordRef). It comes after OnInitReport and the request
    /// page's OnInit, and before the parameters, the layout and the format are looked at. `None`: the save goes on.
    /// `quit`: OnInitReport of the report variable quit the report.
    pub(super) fn save_over_other_table(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        quit: bool,
        call: RecordSave<'_>,
        target: &SaveTarget,
    ) -> Result<Option<Value>, Signal> {
        let Some(view) = call.record_ref.and_then(open_record_ref) else {
            return Ok(None);
        };
        let table = view.borrow().table;
        let report = schema.report();
        let culture = report.format_region.is_some() || self.variable_culture_of(inst).is_some();
        if quit
            || matches!(target, SaveTarget::File(_))
            || report.processing_only
            || culture
            || self.report_reads(schema, table)
        {
            return Ok(None);
        }
        self.by_value_view_handed(&view, || "a report's table view of a record".into())?;
        // For Xml BC raises no layout event, and SubstituteReport only for the static form.
        if call.format != "Xml" || !(call.by_variable || report.layout == ir::ReportLayout::Rdlc) {
            let what = format!("Report.SaveAs as {}", call.format);
            self.refuse_layout_event_subscribers(schema, &what, &[], None, self.bound_at())?;
        }
        let pinned = plain_record(&view.borrow()) && self.record_save_is_pinned(report, call);
        if call.by_variable {
            self.report_mark_started(inst, Started::SaveAs);
        } else {
            // An error in OnInitReport is answered as in a save without the record, which never gets that far.
            let failed =
                save_trigger_error::FailedSave::of(call.format, 1, (target, call.parameters, None), call.result_used);
            match self.static_save_init(inst, &failed)? {
                Ok(false) => {}
                Ok(true) => {
                    return unsupported("CurrReport.Quit in OnInitReport of a SaveAs over another table (not pinned)");
                }
                Err(answer) => return Ok(Some(answer)),
            }
        }
        if !pinned {
            assumptions::assume(Assumption::SaveasRecordArgument);
        }
        self.request_page_init_unshown(inst, schema)?;
        match self.report_no_data_item(schema, table) {
            Signal::Error(e) => {
                let e = Box::new(self.english_text_only(*e));
                self.false_or_raise(e, call.result_used).map(Some)
            }
            refusal => Err(refusal),
        }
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

    /// `e` as it is in English; in another language BC translates the text, which no pin holds, so only the code can be read.
    fn english_text_only(&self, e: AlError) -> AlError {
        match self.platform_text_language() {
            Some(ENGLISH) => e,
            _ => unpinned_text_error(&e.code, PROBE),
        }
    }
}

/// A record as the pinned calls hand it over: of a database table, without a filter, a mark or another view.
fn plain_record(s: &al_builtins::value::RecordState) -> bool {
    crate::records::plain_view(s) && s.filters.is_empty() && s.marks.is_empty()
}

/// The record of an open RecordRef.
fn open_record_ref(v: &Value) -> Option<Rc<RefCell<al_builtins::value::RecordState>>> {
    let Value::Library(_, h) = v else { return None };
    match &*h.borrow() {
        al_builtins::value::LibraryValue::RecordRef(rec) => Some(rec.clone()),
        _ => None,
    }
}
