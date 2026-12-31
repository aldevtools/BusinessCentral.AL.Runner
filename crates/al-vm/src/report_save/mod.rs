//! The answer of a rendering save as one table of cells (ADR-040 amendment 2026-11-13, part 1).
//!
//! A save as Pdf, Word, Excel or Html computes one fact vector ([`facts::Facts`]; each group has one owner: the call here, the
//! report `fact_report`, the layout selection `fact_selection`, the run `fact_run`) and looks it up in the table (`cells`,
//! `lookup`). The row says whether the save answers false at once, runs and writes a placeholder, answers after a run that wrote
//! no dataset row, or refuses; which layout events a visible subscriber refuses; and whether the rgba replace of `Email
//! Message.Create` is measured on the Html it writes. No row: the save refuses and names the facts no row has. A save no row
//! of the table is about at all keeps the ADR-040 allow-list's answer (run, write nothing).
//!
//! Step 1 round 1 moves today's cells into the table without changing an answer; the writing of the output stays in
//! `report_placeholder`.
//!
//! `facts.rs` the fact vector and its words; one owner per group: `fact_report.rs` (default layout,
//! declaration, data items, triggers, extensions, a sole layout, init triggers), `fact_selection.rs` (layout selection, the stored
//! row, rows naming the report and the temporary selection of A7, from the answers of
//! SelectReportLayoutCode and SelectedBuiltinLayoutType raised to Base Application's
//! ReportManagement; no read of table 9651), `fact_run.rs` (rows, `rgba(` in the dataset); `cell.rs`
//! the row shape; `cells.rs` the rows with their corpus lines; `cells_decl.rs` the rows of a report
//! whose `WordLayout` and `RDLCLayout` properties declare its layouts (corpus pull request 1381); `cells_items.rs` the
//! rows of two or three top-level data items, or nested items whose top item breaks, with no row; `cells_platform_first.rs` the rows where the platform's check
//! comes before any trigger (corpus pull request 1579); `cells_rgba_trees.rs` the rgba replace on the Html of a data item tree (corpus pull request 1952);
//! `lookup.rs` the exact lookup (overlapping rows nest, the most specific answers), the miss reason
//! (facts never measured, nearest rows) and the rgba reason; `events.rs` the layout-event subscribers
//! that refuse; `errors.rs` the error texts; `mod.rs` `save_before_run` (called by `reports.rs`
//! `report_save_as` and `pages/request.rs`), `save_after_run`, `format_unsupported_by_layout`,
//! `refuse_run_layout_events`.

mod cell;
mod cells;
mod cells_decl;
mod cells_items;
mod cells_platform_first;
mod cells_rgba_trees;
mod custom_layout;
pub(crate) mod document_ready;
mod errors;
mod events;
pub(crate) use events::{ReadySeen, Since};
mod fact_report;
mod fact_run;
mod fact_selection;
pub(crate) use fact_selection::layout_type;
mod facts;
mod html_cell;
mod lookup;

#[cfg(test)]
mod tests;
#[cfg(test)]
mod tests_rgba;

use std::sync::Arc;

use crate::dispatch::BoundAt;
pub(crate) use crate::report_placeholder::Format;
use crate::report_placeholder::SaveOutput;
use crate::report_render::SaveCall;
use crate::reports::{SaveTarget, Schema};
use crate::{Session, Signal};
use al_builtins::native::AlError;
pub(crate) use cell::Renders;
use cell::{Answer, Cell, Events};
pub(crate) use fact_report::{ReportFacts, report_facts as report_facts_of};
pub(crate) use facts::{
    AnswerForm, Call, DataItems, Decl, Declares, Extensions, Facts, Kind, Selection, Stored, Target,
};

/// A save that runs: its facts, to look up again after the run.
#[derive(Clone, Debug)]
pub(crate) struct Plan {
    facts: Facts,
    /// The layout a temporary selection named.
    selected: Option<Arc<str>>,
    /// `fact_selection::SelectionFacts::row_kind`.
    row_kind: Option<Arc<str>>,
    /// The data items of a run that writes no dataset row, when they differ (`fact_report::ReportFacts::empty_tree`).
    empty_tree: Option<DataItems>,
    /// The `events` of the rows the run can end in, and the bindings when the
    /// save was checked: a bind during the run is checked again where BC raises the events (`Session::save_after_run`).
    events: Vec<Events>,
    since: events::Since,
}

impl Plan {
    /// The fact vector of the save before the run.
    pub(crate) fn facts(&self) -> &Facts {
        &self.facts
    }

    pub(crate) fn format(&self) -> Format {
        self.facts.format
    }

    /// The selection this save read by raising SelectReportLayoutCode, with the row's layout kind; `None`: it raised nothing.
    pub(crate) fn read_selection(&self) -> Option<(Selection, Option<&str>)> {
        let f = &self.facts;
        reaches_selection(f.processing_only, f.custom, f.company_build).then(|| (f.selection, self.row_kind()))
    }

    /// The layout kind the one row of the report selects (`fact_selection::SelectionFacts::row_kind`).
    pub(crate) fn row_kind(&self) -> Option<&str> {
        self.row_kind.as_deref()
    }
}

/// Whether the plan of a save reaches the layout selection, where SelectReportLayoutCode is raised (`fact_selection`).
fn reaches_selection(processing_only: bool, custom: bool, company_build: bool) -> bool {
    !processing_only && !custom && !company_build
}

/// What a save does before the run.
pub(crate) enum BeforeRun {
    /// Run the report, then [`Session::save_after_run`].
    Run(Plan),
    /// Run and write the Xml dataset.
    Dataset,
    /// Run and write nothing.
    Discard,
    /// Answer false with this error in `GetLastErrorText`; nothing runs and nothing is written.
    False(Box<AlError>),
}

/// What a save that ran writes or answers.
pub(crate) enum AfterRun {
    /// Write the placeholder of the format, rendered by this layout; `rgba` the row's rgba column; `html_cell` whether the
    /// whole fact vector after the run is the one of the Html hash cells (`html_cell::HTML_HASH_CELL`), with no layout named.
    Write {
        renders: Renders,
        selected: Option<Arc<str>>,
        rgba: al_builtins::rendered_text::RgbaReplace,
        html_cell: bool,
    },
    /// The answer, with nothing written (the last error is set).
    Answer(bool),
}

fn what(facts: &Facts, schema: &Schema) -> String {
    match facts.answer {
        // The request page form names its call, as main's refusal did (`TestRequestPage.SaveAsPdf`).
        AnswerForm::None => format!(
            "TestRequestPage.SaveAs{} of report \"{}\"",
            facts.format.name(),
            schema.name()
        ),
        _ => format!(
            "Report.SaveAs as {} of report \"{}\"",
            facts.format.name(),
            schema.name()
        ),
    }
}

/// The save's target as a fact.
fn target_fact(target: &SaveTarget) -> Target {
    match target {
        SaveTarget::Stream(_) => Target::Stream,
        SaveTarget::File(_) => Target::File,
    }
}

/// The call fact of a save to a stream from what `Session::save_call` took of it (`None`: a save to a file or a request page's).
fn call_fact(save_call: Option<SaveCall>) -> Call {
    match save_call.map(|c| (c.by_number, c.parameters, c.record_ref)) {
        Some((true, false, false)) => Call::StaticPlain,
        Some((true, false, true)) => Call::StaticRecordRef,
        _ => Call::Other,
    }
}

impl Session {
    /// The facts of a save of `schema` as `format` to `target` by `call`, taken as `answer`, before the run. `custom`: a
    /// layout of Type Custom renders.
    fn save_facts(
        &mut self,
        schema: &Schema,
        format: Format,
        (target, call): (&SaveTarget, Call),
        answer: AnswerForm,
        custom: bool,
    ) -> Result<Plan, Signal> {
        let r = fact_report::report_facts(&self.engine.program, schema);
        let target = target_fact(target);
        let reaches = reaches_selection(r.processing_only, custom, self.company_build);
        let sel = self.selection_fact(schema, reaches.then_some(r.declares))?;
        // A row naming a Word or RDLC layout on a report whose default layout is Excel: Pdf and Word render the row's layout.
        let row_on_excel = matches!(format, Format::Pdf | Format::Word)
            && target == Target::Stream
            && matches!(call, Call::StaticPlain | Call::Other)
            && answer == AnswerForm::Used
            && r.kind == Kind::Excel
            && r.extensions == Extensions::None
            && r.declares == Declares::Other
            && reaches
            && sel.selection == Selection::OtherKind
            && matches!(sel.row_kind.as_deref(), Some("word" | "rdlc"));
        let (selection, stored) = if row_on_excel {
            (Selection::RowOnExcel, Stored::None)
        } else {
            (sel.selection, sel.stored)
        };
        let facts = Facts {
            format,
            target,
            call,
            answer,
            kind: r.kind,
            layout: r.layout,
            decl: r.decl,
            declares: r.declares,
            file: r.file,
            processing_only: r.processing_only,
            data_items: r.data_items,
            extensions: r.extensions,
            triggers: r.triggers,
            sole_layout: r.sole_layout,
            own_layout: r.own_layout,
            init_triggers: r.init_triggers,
            stated_tree: r.stated_tree,
            custom,
            company_build: self.company_build,
            listed: self.output_is_ignored(schema),
            selection,
            stored,
            named: None,
            rows: None,
            dataset_rgba: None,
        };
        Ok(Plan {
            facts,
            selected: sel.selected,
            row_kind: sel.row_kind,
            empty_tree: r.empty_tree,
            events: Vec::new(),
            since: self.since(self.bound_at(), sel.held),
        })
    }

    /// What a save as `format` (not Xml) does before the report runs.
    pub(crate) fn save_before_run(
        &mut self,
        schema: &Schema,
        format: Format,
        how: (&SaveTarget, Call),
        answer: AnswerForm,
        custom: bool,
    ) -> Result<BeforeRun, Signal> {
        let mut plan = self.save_facts(schema, format, how, answer, custom)?;
        let facts = plan.facts;
        let table: &[Cell] = &cells::CELLS;
        match lookup::before_run(table, &facts) {
            lookup::Before::Answer(row) => {
                self.check_events(schema, &facts, row.events, plan.since)?;
                mark(row);
                match row.answer {
                    Answer::False(e) => Ok(BeforeRun::False(Box::new(errors::error_of(
                        e,
                        self.object_id_of(schema.object as u32)?,
                        format,
                    )))),
                    Answer::Refuse(why) => Err(Signal::unsupported(format!("{}, {why}", what(&facts, schema)))),
                    Answer::Dataset => Ok(BeforeRun::Dataset),
                    Answer::Discard => Ok(BeforeRun::Discard),
                    _ => unreachable!("a row that answers before the run"),
                }
            }
            lookup::Before::Run(all) => {
                for row in &all {
                    self.check_render_events(schema, &facts, row.events, plan.since)?;
                }
                plan.events = all.iter().map(|row| row.events).collect();
                refuse_unmeasured_data_items_before_false(&all, &facts, schema, &self.engine.tables)?;
                // When every row the run can end in marks the same assumption (a stored selection, a temporary
                // selection), it is marked now, as main did; otherwise the row the run ends in marks it.
                if let Some(a) = lookup::one_mark_after_any_run(table, &facts, plan.empty_tree) {
                    al_builtins::assumptions::assume(a);
                }
                Ok(BeforeRun::Run(plan))
            }
            lookup::Before::Miss(miss) => {
                // A save the table has no row about keeps the ADR-040 allow-list's answer (`Session::output_is_ignored`).
                if facts.listed && !lookup::knows(table, &facts) {
                    return Ok(BeforeRun::Discard);
                }
                Err(Signal::unsupported(miss.reason(&what(&facts, schema))))
            }
        }
    }

    /// What a `Report.SaveAs` (static or on a variable) as `format` (not Xml) writes once it runs, or the error of a false
    /// answer without a run.
    pub(crate) fn static_or_variable_save(
        &mut self,
        schema: &Schema,
        format: &str,
        (target, save_call): (&SaveTarget, Option<SaveCall>),
        result_used: bool,
        custom: bool,
    ) -> Result<Result<SaveOutput, AlError>, Signal> {
        let Some(format) = Format::from_name(format) else {
            return Err(Signal::unsupported(format!(
                "Report.SaveAs of \"{}\" as {format}",
                schema.name()
            )));
        };
        let answer = if result_used {
            AnswerForm::Used
        } else {
            AnswerForm::Statement
        };
        Ok(Ok(
            match self.save_before_run(schema, format, (target, call_fact(save_call)), answer, custom)? {
                BeforeRun::Run(plan) => SaveOutput::Rendered(Box::new(plan)),
                BeforeRun::Dataset => SaveOutput::Dataset,
                BeforeRun::Discard => SaveOutput::Discard,
                // A statement raises the error (corpus:"RXD Decl Layout Tests"/SaveAs_RdlcCompany_TempEmpty_Html, corpus:"RXD Decl Layout Tests"/SaveAs_NoRow_TempGuid_Excel).
                BeforeRun::False(e) if answer == AnswerForm::Statement => return Err(Signal::Error(e)),
                BeforeRun::False(e) => return Ok(Err(*e)),
            },
        ))
    }

    /// What a save that ran writes or answers: the row of its facts with the run's (`rows` dataset rows, the Xml `dataset`).
    pub(crate) fn save_after_run(
        &mut self,
        plan: &Plan,
        schema: &Schema,
        dataset: &[u8],
        rows: usize,
    ) -> Result<AfterRun, Signal> {
        // A subscriber bound inside a report trigger (the first check ran before the run) is seen where BC raises the events.
        if self.bound_at() != plan.since.at {
            self.check_plan_events(schema, plan)?;
        }
        let facts = self.after_run_facts(plan, schema, dataset, rows)?;
        let row = lookup::after_run(&cells::CELLS, &facts)
            .map_err(|miss| Signal::unsupported(miss.reason(&what(&facts, schema))))?;
        mark(row);
        let used = facts.answer == AnswerForm::Used;
        let empty = || errors::error_of(cell::ErrorId::ResultEmpty, 0, facts.format);
        match row.answer {
            Answer::Placeholder(renders) => Ok(AfterRun::Write {
                renders,
                selected: plan.selected.clone(),
                rgba: if let Some(a) = row.rgba_awaits {
                    al_builtins::rendered_text::RgbaReplace::Awaiting(a)
                } else if row.rgba {
                    al_builtins::rendered_text::RgbaReplace::Measured
                } else {
                    al_builtins::rendered_text::RgbaReplace::NotMeasured(lookup::rgba_reason(&cells::CELLS, &facts))
                },
                html_cell: html_cell::is_hash_cell(&facts) && plan.selected.is_none(),
            }),
            Answer::Empty if used => {
                self.replace_last_error(empty());
                Ok(AfterRun::Answer(false))
            }
            Answer::Empty => Err(Signal::Error(Box::new(empty()))),
            Answer::FalseKeepError => Ok(AfterRun::Answer(false)),
            Answer::TrueNothing => Ok(AfterRun::Answer(true)),
            Answer::FalseAfterRun(e) => {
                let error = errors::error_of(e, self.object_id_of(schema.object as u32)?, facts.format);
                if !used {
                    return Err(Signal::Error(Box::new(error)));
                }
                self.replace_last_error(error);
                Ok(AfterRun::Answer(false))
            }
            Answer::Refuse(why) => Err(Signal::unsupported(format!("{}, {why}", what(&facts, schema)))),
            Answer::False(_) | Answer::Dataset | Answer::Discard => unreachable!("rows read no run fact"),
        }
    }

    /// Keeps the plan of a save that renders (`output`) on the dataset of its run.
    pub(crate) fn keep_render_plan(&mut self, output: Option<&SaveOutput>) {
        if let (Some(SaveOutput::Rendered(plan)), Some(dataset)) = (output, &mut self.report.dataset) {
            dataset.plan = Some(plan.clone());
        }
    }

    /// The checks of the events of a save that renders, as [`Session::save_before_run`] made them, against what is there
    /// now or was since the save started.
    fn check_plan_events(&self, schema: &Schema, plan: &Plan) -> Result<(), Signal> {
        for events in &plan.events {
            self.check_render_events(schema, &plan.facts, *events, plan.since)?;
        }
        Ok(())
    }

    /// The end of a save's render, however it ends: state ReportManagement's subscribers would read and no cell measures,
    /// there at any moment since the start, refuses the save. A save that makes no document has no plan.
    pub(crate) fn refuse_state_at_end_of_save(&self, schema: &Schema) -> Result<(), Signal> {
        let Some(plan) = self.report.dataset.as_ref().and_then(|d| d.plan.as_deref()) else {
            return Ok(());
        };
        if self.report_management_state_unmeasured(schema, plan.since)? {
            self.check_plan_events(schema, plan)?;
        }
        Ok(())
    }

    /// [`Session::check_events`] for a save that goes on to its render: the event `document_ready` raises is no reason.
    fn check_render_events(
        &self,
        schema: &Schema,
        facts: &Facts,
        events: Events,
        since: events::Since,
    ) -> Result<(), Signal> {
        match events {
            Events::NotRaised([]) if document_ready::renders_a_document(facts) => {
                if self.after_document_ready_is_seen(since.at) {
                    use al_builtins::assumptions::{Assumption, assume};
                    assume(Assumption::ReportDocumentReadyEvent);
                }
                self.check_events(schema, facts, Events::NotRaised(&[document_ready::SERVED]), since)
            }
            _ => self.check_events(schema, facts, events, since),
        }
    }

    fn check_events(&self, schema: &Schema, facts: &Facts, events: Events, since: events::Since) -> Result<(), Signal> {
        match events {
            Events::NotRaised(except) => self.refuse_layout_event_subscribers(
                schema,
                &format!("Report.SaveAs as {}", facts.format.name()),
                except,
                self.report_management_object(),
                since,
            ),
            Events::NotChecked => Ok(()),
        }
    }

    /// Whether a static SaveAs as `format` is one the default layout cannot give, so it raises SubstituteReport and nothing
    /// after it (corpus:"LT AM Rdlc Output Tests"/TextRdlc_SaveAsHtml_IsRefused `SubstituteReport(79256,SaveAs,req=Yes);`;
    /// corpus:"LT AM Report Output Tests"/WordLayout_SaveAsExcel, corpus:"LT AM Report Output Tests"/ExcelLayout_SaveAsPdf `SubstituteReport(7925N,SaveAs,req=Yes);`): a row of the table answers it with
    /// `ReportUnsupportedFormat` without reading the selection.
    pub(crate) fn format_unsupported_by_layout(&self, schema: &Schema, format: &str) -> bool {
        let Some(format) = Format::from_name(format) else {
            return false;
        };
        let r = fact_report::report_facts(&self.engine.program, schema);
        cells::CELLS.iter().any(|c| {
            use cell::K::{Is, Unread};
            c.answer == Answer::False(cell::ErrorId::UnsupportedFormat)
                && c.key.stored == Unread
                && c.key.format == Is(format)
                && (c.key.kind == Unread || c.key.kind == Is(r.kind))
                && (c.key.layout == Unread || c.key.layout == Is(r.layout))
                && c.key.processing_only == Is(r.processing_only)
        })
    }

    /// Refuses a Run, RunModal or Execute of a report that renders while a subscriber the test can see listens to a layout
    /// event other than SubstituteReport.
    pub(crate) fn refuse_run_layout_subscribers(&self, schema: &Schema, since: Since) -> Result<(), Signal> {
        let except: &[&str] = if self.run_makes_a_document(schema) {
            &["substitutereport", document_ready::SERVED]
        } else {
            &["substitutereport"]
        };
        self.refuse_layout_event_subscribers(schema, "a run", except, None, since)
    }

    /// The same for a run whose events are served (`report_placeholder::run_events`): only the layout events it does not
    /// raise refuse it.
    pub(crate) fn refuse_unserved_layout_events(&self, schema: &Schema, since: Since) -> Result<(), Signal> {
        const RAISED: &[&str] = &[
            "substitutereport",
            "selectreportlayoutcode",
            "onselectreportlayoutcode",
            "hascustomlayout",
            "onafterhascustomlayout",
            "selectedbuiltinlayouttype",
            "applicationreportmergestrategy",
            "onintermediatedocumentready",
            "onafterintermediatedocumentready",
            "ondocumentready",
            "onafterdocumentready",
        ];
        self.refuse_layout_event_subscribers(schema, "a run", RAISED, None, since)
    }

    /// [`Session::refuse_run_layout_subscribers`], and while a layout selection may pick another layout than an RDLC or Word
    /// layout of the report (`report_placeholder::run`; it joins the table in round 3).
    pub(crate) fn refuse_run_layout_events(&mut self, schema: &Schema, at: BoundAt) -> Result<(), Signal> {
        self.refuse_run_layout_subscribers(schema, self.since(at, false))?;
        let selection = self.selection_fact(schema, None)?.selection;
        if matches!(selection, Selection::None | Selection::SameKind | Selection::OtherKind) {
            return Ok(());
        }
        Err(Signal::unsupported(format!(
            "a run of report \"{}\" while the layout selection is {} (BC may render another layout, and an Excel one writes \
             no output; this runtime answers only for the report's own layout)",
            schema.name(),
            facts::Describe::describe(&selection)
        )))
    }
}

/// Refuses a run that can end in a false answer after the run unless every data item is as the cells of those rows ran it
/// (`fact_report::data_items_as_measured_for_false`): whether BC runs a data item trigger or a computed column source before
/// it answers false is not measured.
fn refuse_unmeasured_data_items_before_false(
    rows: &[&Cell],
    facts: &Facts,
    schema: &Schema,
    tables: &crate::tables::Tables,
) -> Result<(), Signal> {
    let Some(row) = rows.iter().find(|c| matches!(c.answer, Answer::FalseAfterRun(_))) else {
        return Ok(());
    };
    if fact_report::data_items_as_measured_for_false(schema, tables) {
        return Ok(());
    }
    Err(Signal::unsupported(format!(
        "{} while a data item declares a trigger or a column whose source is not a stored field of its table: not \
         measured on BC (the cells of {} ran a data item without either)",
        what(facts, schema),
        row.evidence.cite()
    )))
}

fn mark(row: &Cell) {
    if let Some(a) = row.evidence.marks() {
        al_builtins::assumptions::assume(a);
    }
}
