//! What a report does after the Preview or the Print action closed its request page (`pages/request_preview_print.rs` owns the
//! actions): once the handler ended, the report runs as after OK and writes no output (`report_placeholder/run.rs`).
//! `CurrReport.Preview()` answers Yes in it after Preview and No after Print, and each row's columns are evaluated after
//! OnAfterGetRecord (corpus:"W3 ObjId Probe"/QV_Preview_Run_PreviewAction, corpus:"W3 ObjId Probe"/QV_Preview_Run_PrintAction, an
//! RDLC report with one data item and an OnQueryClosePage that lets the page close). The other shapes run under the assumption
//! `request-page-preview-print`. Entry point: `report_after_preview_print`.

use super::*;

impl Session {
    /// The run after the Preview (`preview`) or Print action. A report without a valid layout ends here with ReportNoLayout, as
    /// after OK (corpus:"W3 ObjId Probe"/Preview_RequestPagePreviewAction, corpus:"W3 Order Probe"/Run_PrintActionOfTheRequestPage: a
    /// `Report.Run` of a report without OnQueryClosePage).
    pub(super) fn report_after_preview_print(
        &mut self,
        run: &mut Run,
        schema: &Schema,
        preview: bool,
    ) -> Result<bool, Signal> {
        let name = if preview { "Preview" } else { "Print" };
        if let Some(e) = self.no_valid_layout(schema)? {
            return Err(Signal::Error(Box::new(e)));
        }
        // An Excel rendering default fails as a run does (`run_without_output`).
        if let Some(why) = schema
            .report()
            .output
            .first()
            .filter(|_| schema.report().excel_rendering_default())
        {
            return self.run_without_output(schema, why).map(|()| true);
        }
        let unmeasured = if schema.report().output.is_empty() {
            Some("which has neither a layout nor a column".to_string())
        } else if !matches!(schema.report().default_layout_kind.as_str(), "rdlc" | "word") {
            Some("whose default layout is neither RDLC nor Word".to_string())
        } else if schema.report().on_pre_rendering.is_some()
            || (0..run.exts.len()).any(|k| run.ext_ir(k).is_some_and(|x| x.on_pre_rendering.is_some()))
        {
            Some("with OnPreRendering".to_string())
        } else {
            unmeasured_columns(run)
        };
        if let Some(what) = unmeasured {
            return unsupported(format!(
                "a run of report \"{}\", {what}, after the {name} action of its request page (not pinned)",
                schema.name()
            ));
        }
        self.refuse_document_subscriber(schema)?;
        // The language or region the run starts with, or a trigger set before the page closed.
        if self.report.curr_report_language.or(self.report.run_language).is_some()
            || self.report.format_region.is_some()
        {
            return self.refuse_culture_after_action().map(|_| false);
        }
        run.columns = Some(std::cell::Cell::new(false));
        let running = self.report.report_running.last_mut();
        running.expect("a report is running").preview_action = Some(preview);
        self.report_after_page(run, schema)
    }

    /// The action that closed the request page of the run whose own code is running, Preview (true) or Print (false): not in
    /// another way to start a report below that run, nor in its OnInitReport.
    pub(super) fn preview_action(&self) -> Option<bool> {
        let own = self.report.report_preview_pinned.last() == Some(&crate::state::ReportStart::Run);
        self.report.report_running.last().filter(|_| own)?.preview_action
    }

    /// `CurrReport.Language` and `CurrReport.FormatRegion` in a run after the Preview or Print action, read or set there or set
    /// before it.
    pub(super) fn refuse_culture_after_action(&self) -> Result<Value, Signal> {
        unsupported(
            "CurrReport.Language or CurrReport.FormatRegion in a run after the Preview or Print action of its request page (not pinned)",
        )
    }

    /// Refuses a run after one of the two actions while a subscriber the test can see listens for the document BC makes.
    fn refuse_document_subscriber(&self, schema: &Schema) -> Result<(), Signal> {
        let at = self.bound_at();
        if self.after_document_ready_is_seen(at) || self.document_ready_is_seen(at) {
            return unsupported(format!(
                "a run of report \"{}\" after the Preview or Print action of its request page, with a subscriber to the event of \
                 its document (not pinned)",
                schema.name()
            ));
        }
        Ok(())
    }

    /// After the data items: a render without a row of a top-level item that has a column, or holds an item that has one, raises
    /// ReportResultEmpty before OnPostReport
    /// (assumption `request-page-preview-print`, measured for a Word layout; the text and the code as in
    /// corpus:"RX Layout Selection Tests"/NoRow_WordLayout_Pdf). A run that quits in a row ends without it.
    pub(super) fn refuse_or_raise_empty(&self, run: &Run, schema: &Schema) -> Result<(), Signal> {
        let Some(rendered) = &run.columns else {
            return Ok(());
        };
        // A trigger may have bound one.
        self.refuse_document_subscriber(schema)?;
        if rendered.get() {
            return Ok(());
        }
        let items = run.all_items();
        let unmeasured = |&r: &ItemRef| columns_of(run, r).any(|(_, object, _)| object != run.object);
        if schema.report().default_layout_kind != "word" || items.is_empty() || items.iter().any(unmeasured) {
            return unsupported(format!(
                "a run of report \"{}\" without a row that counts after the Preview or Print action, with a \
                 layout that is not Word, no data item or a column of an extension (not pinned)",
                schema.name()
            ));
        }
        Err(Signal::Error(Box::new(crate::report_save::empty_result())))
    }

    /// Evaluates the columns of the current row of item `r`; the values go nowhere.
    pub(super) fn evaluate_columns(&mut self, run: &Run, r: ItemRef) -> Result<(), Signal> {
        if let Some(rendered) = &run.columns {
            let counts = run.item(r).parent.is_none() && carries_column(run, r);
            rendered.set(rendered.get() || counts);
        }
        for (inst, object, column) in columns_of(run, r) {
            // A column that only reads a value shows nothing to a test, and may stand where BC evaluates it at another time.
            let Some(routine) = column.routine.filter(|_| observable(run, object, column)) else {
                continue;
            };
            match self.call(object, routine, inst.clone(), Vec::new()) {
                Err(Signal::Error(e)) => {
                    return unsupported(format!(
                        "an error in report column {} in a run after the Preview or Print action (not pinned): {}",
                        column.name, e.message
                    ));
                }
                other => other?,
            };
        }
        Ok(())
    }
}

/// Whether item `r` of the report, or one of its items below it, has a column. An item an extension adds does not count: what a row
/// gives only through it is not measured.
fn carries_column(run: &Run, r: ItemRef) -> bool {
    matches!(r, ItemRef::Base(_))
        && (!run.item(r).columns.is_empty() || run.children(r).into_iter().any(|c| carries_column(run, c)))
}

/// The columns of item `r`, the report's own and those its extensions add, each with the instance and object that own it.
fn columns_of(run: &Run, r: ItemRef) -> impl Iterator<Item = (&Inst, usize, &ir::ReportColumn)> {
    let (owner, object) = run.owner(r);
    let own = run.item(r).columns.iter().map(move |c| (owner, object, c));
    let added = run.item_additions(r).flat_map(|(k, add)| {
        let (inst, e) = &run.exts[k];
        add.columns.iter().map(move |c| (inst, *e, c))
    });
    own.chain(added)
}

/// Whether evaluating `column` may run code or raise, so that a test can see when it happens.
fn observable(run: &Run, object: usize, column: &ir::ReportColumn) -> bool {
    column.routine.is_none_or(|r| {
        !run.engine.program.objects[object].routines[r]
            .body
            .read(|stmts| matches!(stmts, [ir::Stmt::Exit(Some(e))] if column_source_error::constant_or_place(e)))
    })
}

/// Why the columns of the run are in a shape no test measured. Measured are columns of the report itself, on data items that hold
/// no other one: a nested item's row evaluates the columns of the items around it again.
fn unmeasured_columns(run: &Run) -> Option<String> {
    let items = run.all_items();
    let nested = items.iter().any(|&r| !run.children(r).is_empty());
    for &r in &items {
        if run.item(r).print_only_if_detail {
            return Some("with a data item that has PrintOnlyIfDetail".to_string());
        }
        for (_, object, c) in columns_of(run, r) {
            let name = &c.name;
            if let Some(why) = c.unsupported.as_ref() {
                return Some(format!("whose column {name} is refused ({why})"));
            }
            if c.format_routine.is_some() {
                return Some(format!("whose column {name} has an AutoFormatExpression"));
            }
            if flow_field(run, r, c) {
                return Some(format!("whose column {name} is a FlowField"));
            }
            if !observable(run, object, c) {
                continue;
            }
            if nested {
                return Some(format!("with nested data items, whose column {name} is an expression"));
            }
            if object != run.object {
                return Some(format!("whose column {name}, an expression, comes from an extension"));
            }
        }
    }
    None
}

/// Whether the column is a field of its data item that is calculated.
fn flow_field(run: &Run, r: ItemRef, c: &ir::ReportColumn) -> bool {
    let table = run
        .item(r)
        .table
        .and_then(|t| run.engine.program.objects[t].table.as_ref());
    match (table, c.field.or(c.item_field)) {
        (Some(t), Some(p)) => !t.fields[p].stored,
        _ => false,
    }
}
