//! Resolves report extension data items and binds the records their owners supply.
//!
//! data items a report extension of a dependency app adds and a consumer extension names (ADR-075).
//! `item_anchor` maps an IR anchor to the running item, `bind_report_item_aliases` points the
//! consumer's names at the owner's records, and `admit_start` decides for each start of such a report
//! (`ir::Report::dependency_items`) whether it runs. al-sema `reports::dependency_dataset_items` decides
//! which items a consumer sees.
use super::*;
use al_builtins::assumptions::{Assumption, assume};

const NOT_MEASURED_START: &str = "a report whose extension uses a data item of another extension starts only with SaveAs to an \
     XML stream with empty parameters, Run, RunModal, or Execute by id with empty parameters (not measured)";

pub(super) fn item_anchor(report: &ir::Report, owner: usize, anchor: ir::ItemAnchor) -> Option<ItemRef> {
    match anchor {
        ir::ItemAnchor::Base(item) => Some(ItemRef::Base(item)),
        ir::ItemAnchor::Added(item) => Some(ItemRef::Added(owner, item)),
        ir::ItemAnchor::Foreign(item) => report
            .extensions
            .iter()
            .position(|&e| e == item.extension)
            .map(|k| ItemRef::Added(k, item.item)),
    }
}

impl Session {
    pub(super) fn bind_report_item_aliases(
        &self,
        report: &ir::Report,
        inst: &Inst,
        ext_inst: &Inst,
        eir: &ir::ReportExt,
        exts: &[(Inst, usize)],
    ) -> Result<(), Signal> {
        for &(anchor, slot) in &eir.aliases {
            let record = match anchor {
                ir::ItemAnchor::Base(item) => {
                    let base_slot = report.items[item].slot.expect("an alias has a record");
                    inst.borrow().globals[base_slot].clone()
                }
                ir::ItemAnchor::Foreign(item) => {
                    let (owner, e) = exts
                        .iter()
                        .find(|(_, e)| *e == item.extension)
                        .ok_or_else(|| Signal::unsupported("the owner of a report data item did not load"))?;
                    let owner_ir = self.engine.program.objects[*e]
                        .report_ext
                        .as_ref()
                        .expect("a report data item has a report extension owner");
                    let owner_slot = owner_ir.added[item.item]
                        .item
                        .slot
                        .ok_or_else(|| Signal::unsupported("a dependency report data item has no record slot"))?;
                    owner.borrow().globals[owner_slot].clone()
                }
                ir::ItemAnchor::Added(_) => unreachable!("an extension owns its local records"),
            };
            ext_inst.borrow_mut().globals[slot] = record;
        }
        Ok(())
    }
}

/// How code starts a report, or uses a report variable without a start.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum Start {
    /// `Report.SaveAs(Id, ..)`.
    SaveById(SaveShape),
    /// `SaveAs` of a report variable.
    SaveVariable(SaveShape),
    /// `Run` or `RunModal` of a report variable, with or without its request page. `outside`: code outside the report calls it,
    /// and no [ReportHandler] takes it.
    RunVariable { outside: bool },
    /// `Report.Run` or `Report.RunModal` by id that no [ReportHandler] takes, and `Report.Execute` by id with empty parameters and
    /// no RecordRef.
    ById,
    /// The request page of a run closed. `modal`: a RunModal, of a variable or by id.
    PageClosed { modal: bool, closed: RequestClosed },
    /// `SaveAsXml` of the request page's handler.
    SaveAsXmlFromPage,
    /// A method or a procedure sets a report variable up or reads it. The start that follows has its own check.
    Variable,
    /// Every other start: Print, WordXmlPart, Execute of a variable, a SaveAs in another format, SaveAsPdf or SaveAsExcel from the
    /// request page's handler, and RunRequestPage and Execute with parameters: BC's parameters text names the added items too
    /// (corpus-pr3054:"RXI Tests"/S12_RunRequestPageThenExecute), `request_parameters` writes only the items of the report.
    Other,
}

/// The arguments of a SaveAs.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum SaveShape {
    /// To XML, into a stream, with empty parameters and no RecordRef.
    PlainXml,
    /// The same with a RecordRef.
    RecordRefXml,
    Other,
}

/// What the extensions of a report do with data items that extensions of other apps add.
#[derive(Clone, Copy, PartialEq, Eq)]
enum ForeignItems {
    /// They name none.
    Unused,
    /// They name an item added with addlast (corpus:"RPT Dependency Tests").
    AddedLast,
    /// Every item they name stands beside a data item of the report.
    BesideBase,
}

impl Session {
    fn lowered_report_ext(&self, extension: usize) -> &ir::ReportExt {
        let ext = self.engine.program.objects[extension].report_ext.as_ref();
        ext.expect("a report names only extensions that were lowered")
    }

    /// Whether the item another extension adds at `anchor` stands beside a data item of the report. None: no such item.
    fn beside_base(&self, anchor: ir::ItemAnchor) -> Option<bool> {
        let ir::ItemAnchor::Foreign(f) = anchor else {
            return None;
        };
        Some(
            self.lowered_report_ext(f.extension).added[f.item]
                .place
                .is_beside_base_item(),
        )
    }

    /// What CurrReport.Break and Skip do in `trigger` of a `modify` of an item another extension adds. Each serves one call
    /// (corpus-pr2717:"RMI Modify Added DataItems", the four cells ModifyAddedDataItem_BreakIn* and
    /// ModifyAddedDataItem_SkipIn*; with a dataset and a nested item corpus-pr3054:"RXI Tests" I12 to I14): Break
    /// before or after OnPreDataItem leaves the item without rows; Skip before or after OnAfterGetRecord leaves the row out of the
    /// dataset, and the items nested in the item do not run for it. The item's own trigger and every later trigger still run, as
    /// for an item of the report (corpus:"LT P129 Report Ext Break"/P129_ReportExtension_BreakAndSkip).
    /// None: an item of the report itself, or of the extension's own.
    fn modify_trigger_kind(anchor: ir::ItemAnchor, trigger: ModifyTrigger) -> Option<TrigKind> {
        if !matches!(anchor, ir::ItemAnchor::Foreign(_)) {
            return None;
        }
        Some(match trigger {
            ModifyTrigger::BeforePre | ModifyTrigger::AfterPre => TrigKind::Modify(Flow::Break),
            ModifyTrigger::BeforeRow | ModifyTrigger::AfterRow => TrigKind::Modify(Flow::Skip),
            ModifyTrigger::BeforePost | ModifyTrigger::AfterPost => TrigKind::Other,
        })
    }

    fn foreign_items(&self, object: usize) -> ForeignItems {
        let objects = &self.engine.program.objects;
        let Some(report) = objects[object].report.as_ref().filter(|r| r.dependency_items) else {
            return ForeignItems::Unused;
        };
        let beside = report.extensions.iter().all(|&e| {
            let x = self.lowered_report_ext(e);
            let anchors = x.modifies.iter().map(|m| m.item).chain(x.adds.iter().map(|a| a.item));
            anchors
                .filter_map(|anchor| self.beside_base(anchor))
                .all(|beside| beside)
        });
        if beside {
            ForeignItems::BesideBase
        } else {
            ForeignItems::AddedLast
        }
    }

    /// Whether `start` of report `object` runs (ADR-075, amendment of 2026-12-29). A report whose extensions name no data item
    /// of another extension starts as every report does.
    /// The static SaveAs is pinned (corpus:"RPT Dependency Tests"/Report_SaveAs_DependencyExtension_UsesOwnedDataItem,
    /// corpus:"RPT Dependency Tests"/Report_SaveAs_RisingDependencyExtension_UsesOwnedDataItem). Every other start rests on
    /// `report-dependency-sibling-items`: corpus-pr2717:"RMI Modify Added DataItems" (SaveAs and RunModal of a variable),
    /// corpus:"Rpt Multi-Line DataItem View" (Run closed by Cancel or by an error of the handler),
    /// corpus-pr2727:"RMI Run Added DataItems" (Run closed by OK, the variable is empty afterwards), and
    /// corpus-pr3054:"RXI Tests" S01 to S14 (the starts by id, without the request page, with a RecordRef and SaveAsXml of the
    /// handler).
    pub(crate) fn admit_start(&self, object: usize, start: Start) -> Result<(), Signal> {
        if self.foreign_items(object) == ForeignItems::Unused || start == Start::SaveById(SaveShape::PlainXml) {
            return Ok(());
        }
        match start {
            Start::SaveById(SaveShape::RecordRefXml)
            | Start::SaveVariable(SaveShape::PlainXml)
            | Start::RunVariable { outside: true }
            | Start::ById
            | Start::SaveAsXmlFromPage
            | Start::Variable
            | Start::PageClosed {
                closed: RequestClosed::Ok | RequestClosed::Cancel,
                ..
            }
            | Start::PageClosed {
                modal: true,
                closed: RequestClosed::SavedAsXml,
            } => {
                assume(Assumption::ReportDependencySiblingItems);
                Ok(())
            }
            _ => unsupported(NOT_MEASURED_START),
        }
    }

    /// `admit_start` for `Report.Execute(Id, parameters, ?RecordRef)`; `parameters` is None for the empty text.
    pub(super) fn admit_execute_by_id(
        &self,
        object: usize,
        parameters: Option<&str>,
        record_ref: Option<&Value>,
    ) -> Result<(), Signal> {
        let plain = parameters.is_none() && record_ref.is_none();
        self.admit_start(object, if plain { Start::ById } else { Start::Other })
    }

    /// `admit_start` for the start `id` names by report number. SaveAs and Execute have their own check, where their arguments
    /// are known.
    pub(super) fn admit_start_by_number(&self, id: al_ir::BuiltinId, object: usize) -> Result<(), Signal> {
        let start = match id {
            ids::REPORT_SAVEAS_2 | ids::REPORT_EXECUTE_3 => return Ok(()),
            ids::REPORT_RUN_3 | ids::REPORT_RUNMODAL_3 if !self.has_page_handler(UiKind::Report, object as u32) => {
                Start::ById
            }
            _ => Start::Other,
        };
        self.admit_start(object, start)
    }

    /// `admit_start` for the request page of the running report, which closed.
    pub(super) fn admit_page_closed(&self, object: usize, closed: RequestClosed) -> Result<(), Signal> {
        let modal = self.report.run_modal;
        self.admit_start(object, Start::PageClosed { modal, closed })
    }

    /// `admit_start` for the methods of a report variable that start the report and are not measured. Run, RunModal and SaveAs
    /// have their own check, where their request page and their arguments are known.
    pub(super) fn admit_variable_method(&self, id: al_ir::BuiltinId, receiver: &Option<Value>) -> Result<(), Signal> {
        match (receiver, id) {
            (
                Some(Value::Codeunit(inst)),
                ids::REPORT_EXECUTE_1
                | ids::REPORT_PRINT_1
                | ids::REPORT_RUNREQUESTPAGE_1
                | ids::REPORT_SAVEASEXCEL_1
                | ids::REPORT_SAVEASHTML_1
                | ids::REPORT_SAVEASPDF_1
                | ids::REPORT_SAVEASWORD_1
                | ids::REPORT_SAVEASXML_1
                | ids::REPORT_WORDXMLPART_1,
            ) => self.admit_start(inst.borrow().object as usize, Start::Other),
            _ => Ok(()),
        }
    }

    /// Whether Run or RunModal of the variable `inst`, called by code of `running`, opens its request page, after `admit_start`.
    /// A [ReportHandler] gets the report instead of the page.
    pub(super) fn variable_run_window(&self, inst: &Inst, running: &Inst, schema: &Schema) -> Result<bool, Signal> {
        let window = self.clientless_request_page_guard(Self::report_shows_page(inst, schema)?, schema)?;
        let object = inst.borrow().object;
        let outside = !Rc::ptr_eq(inst, running) && !self.has_page_handler(UiKind::Report, object);
        self.admit_start(schema.object, Start::RunVariable { outside })?;
        Ok(window)
    }

    pub(super) fn dataset_extension_instance(&mut self, inst: &Inst, extension: usize) -> Result<Inst, Signal> {
        let object = inst.borrow().object as usize;
        if self.foreign_items(object) == ForeignItems::AddedLast {
            // The static XML path already ran OnInitReport. This is dataset setup, not a report-variable call.
            Ok(self.report_extension_state(inst, extension))
        } else {
            self.report_extension_instance(inst, extension)
        }
    }

    pub(crate) fn report_extension_state(&mut self, base: &Inst, ext: usize) -> Inst {
        if let Some((_, inst)) = base.borrow().exts.iter().find(|(e, _)| *e as usize == ext) {
            return inst.clone();
        }
        let inst = self.extension_instance(ext, base);
        base.borrow_mut().exts.push((ext as u32, inst.clone()));
        inst
    }

    /// The extensions, with their instances on `base`, that a save from the report's request page handler runs: every one of
    /// `extensions`, also one that adds nothing to the page (`on_page`), with its columns, data items and triggers
    /// (assumption `report-extension-layout-properties`, corpus pull request 3053, codeunit 98366, and
    /// corpus-pr3054:"RXI Tests"/S13_RunModalPageSaveAsXml). The id is set only for an extension outside the page that
    /// changes the run.
    pub(crate) fn request_page_extensions(
        &mut self,
        base: &Inst,
        extensions: &[usize],
        on_page: &[usize],
    ) -> Vec<(Inst, usize)> {
        use al_builtins::assumptions::{Assumption, assume};
        let program = &self.engine.program;
        let changes_the_run = |e: &usize| {
            program.objects[*e].report_ext.as_ref().is_some_and(|x| {
                x.on_pre.is_some()
                    || x.on_post.is_some()
                    || x.on_pre_rendering.is_some()
                    || !(x.modifies.is_empty() && x.added.is_empty() && x.adds.is_empty())
            })
        };
        if extensions.iter().any(|e| !on_page.contains(e) && changes_the_run(e)) {
            assume(Assumption::ReportExtensionLayoutProperties);
        }
        (extensions.iter())
            .map(|&e| (self.report_extension_state(base, e), e))
            .collect()
    }
}

/// Which SaveAs of the cells of `admit_start` these arguments are.
pub(super) fn save_shape(format: &str, parameters: &str, record_ref: Option<&Value>, target: &SaveTarget) -> SaveShape {
    let xml = format == "Xml" && parameters.is_empty() && matches!(target, SaveTarget::Stream(_));
    match (xml, record_ref) {
        (true, None) => SaveShape::PlainXml,
        (true, Some(_)) => SaveShape::RecordRefXml,
        (false, _) => SaveShape::Other,
    }
}

impl Session {
    // A report variable remembers an earlier SaveAs or Execute on the same instance.
    pub(super) fn save_variable_start(&mut self, inst: &Inst, result_used: bool) -> Result<Option<Value>, Signal> {
        let ran = |list: &Vec<std::rc::Weak<std::cell::RefCell<Instance>>>| {
            list.iter().any(|w| w.upgrade().is_some_and(|i| Rc::ptr_eq(&i, inst)))
        };
        let tried = ran(&self.report.report_save_tried);
        if self.report_started_before(inst, running::Started::SaveAs) {
            if !result_used {
                return unsupported("a second SaveAs on one report variable, with the answer dropped (not pinned)");
            }
            // The text is pinned (PnBReportSaveAs.al:387), and the code (:749-750, :755-756 PW_SecondSaveAs_LastErrorCode).
            self.last_error = running::already_run_error();
            return Ok(Some(Value::Boolean(false)));
        }
        if tried {
            return unsupported("a second SaveAs on one report variable after the first ended early (not pinned)");
        }
        self.report.report_save_tried.retain(|w| w.strong_count() > 0);
        self.report.report_save_tried.push(Rc::downgrade(inst));
        Ok(None)
    }
}

impl Session {
    /// Runs one trigger of the `modify` blocks of an item, through the extensions in their order. Returns whether one of them
    /// called CurrReport.Break or Skip, as `modify_trigger_kind` serves it there; every extension still gets its trigger.
    pub(super) fn modify_triggers(
        &mut self,
        run: &Run,
        modifies: &[(usize, &ir::ReportExtModify)],
        trigger: ModifyTrigger,
    ) -> Result<bool, Signal> {
        let mut left = false;
        for &(k, m) in modifies {
            let routine = match trigger {
                ModifyTrigger::BeforePre => m.before_pre,
                ModifyTrigger::AfterPre => m.after_pre,
                ModifyTrigger::BeforeRow => m.before,
                ModifyTrigger::AfterRow => m.after,
                ModifyTrigger::BeforePost => m.before_post,
                ModifyTrigger::AfterPost => m.after_post,
            };
            let Some(t) = routine else { continue };
            let (ext_inst, e) = &run.exts[k];
            match Self::modify_trigger_kind(m.item, trigger) {
                Some(kind) => {
                    if self.report_trigger_call(*e, t, ext_inst.clone(), kind)?.is_some() {
                        assume(Assumption::ReportDependencySiblingItems);
                        left = true;
                    }
                }
                None => {
                    self.call(*e, t, ext_inst.clone(), Vec::new())?;
                }
            }
        }
        Ok(left)
    }
}
