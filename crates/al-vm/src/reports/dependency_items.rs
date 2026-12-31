//! Resolves report extension data items and binds the records their owners supply.
//!
//! data items a report extension of a dependency app adds and a consumer extension names (ADR-075).
//! `item_anchor` maps an IR anchor to the running item, `bind_report_item_aliases` points the
//! consumer's names at the owner's records, and `admit_start` decides for each start of such a report
//! (`ir::Report::dependency_items`) whether it runs. al-sema `reports::dependency_dataset_items` decides
//! which items a consumer sees.
use super::*;

/// The refusal of `Run` whose request page closed with OK. BC 28.5 runs the triggers as RunModal does, but the report variable
/// holds nothing of the run afterwards (corpus-pr2727:"RMI Run Added DataItems"/Run_Ok_DemandAll): not implemented.
const RUN_WITH_OK: &str = "Run of a report variable with dependency report data items, after OK on its request page (not pinned: \
     corpus codeunit 68756 \"RMI Run Added DataItems\", tests Run_Ok_DemandAll, Run_Ok_DemandAssemblyComponents and \
     Run_Ok_RequestPageFieldOfTheExtension)";

const NOT_MEASURED_START: &str = "dependency report data items beside a data item of the report require Report.SaveAs to an XML \
     stream with empty parameters and no RecordRef (of a report variable: for added columns only), or Run or RunModal of a \
     report variable with its request page";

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
    /// `Report.SaveAs(Id, ..)`. `plain_xml`: `plain_xml_save`.
    SaveById { plain_xml: bool },
    /// `SaveAs` of a report variable.
    SaveVariable { plain_xml: bool },
    /// `Run` or `RunModal` of a report variable. `page`: code outside the report calls it, and its request page opens.
    RunVariable { page: bool },
    /// The request page of that `Run` or `RunModal` (`modal`) closed.
    PageClosed { modal: bool, closed: RequestClosed },
    /// A method or a procedure sets a report variable up or reads it. The start that follows has its own check.
    Variable,
    /// Every other start: by id other than SaveAs, Execute, Print, RunRequestPage, WordXmlPart, a SaveAs in another format and a
    /// SaveAs from the request page's handler.
    Other,
}

/// What the extensions of a report do with data items that extensions of other apps add.
#[derive(Clone, Copy, PartialEq, Eq)]
enum ForeignItems {
    /// They name none.
    Unused,
    /// They name an item added with addlast (corpus:"RPT Dependency Tests").
    AddedLast,
    /// Every item they name stands beside a data item of the report (assumption `report-dependency-sibling-items`).
    /// `modified`: one has a `modify` of such an item, not only added columns.
    BesideBase { modified: bool },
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

    /// What CurrReport.Break and Skip do in `trigger` of a `modify` of the item at `anchor`, when that item stands beside a data
    /// item of the report. Each serves one call (corpus-pr2717:"RMI Modify Added DataItems", the four cells
    /// ModifyAddedDataItem_BreakIn* and ModifyAddedDataItem_SkipIn*): Break before or after OnPreDataItem leaves the item
    /// without rows, Skip before or after OnAfterGetRecord changes nothing. The item's own trigger and every later trigger still
    /// run, as for an item of the report (corpus:"LT P129 Report Ext Break"/P129_ReportExtension_BreakAndSkip).
    /// Not measured: a run that writes a dataset, and Skip on an item with items nested in it. None: main's answer.
    pub(super) fn modify_trigger_kind(
        &self,
        run: &Run,
        r: ItemRef,
        anchor: ir::ItemAnchor,
        trigger: ModifyTrigger,
    ) -> Option<TrigKind> {
        if self.beside_base(anchor) != Some(true) {
            return None;
        }
        Some(match trigger {
            ModifyTrigger::BeforePre | ModifyTrigger::AfterPre if !run.dataset => TrigKind::Modify(Flow::Break),
            ModifyTrigger::BeforeRow | ModifyTrigger::AfterRow if !run.dataset && run.children(r).is_empty() => {
                TrigKind::Modify(Flow::Skip)
            }
            _ => TrigKind::Other,
        })
    }

    fn foreign_items(&self, object: usize) -> ForeignItems {
        let objects = &self.engine.program.objects;
        let Some(report) = objects[object].report.as_ref().filter(|r| r.dependency_items) else {
            return ForeignItems::Unused;
        };
        let uses = |anchors: &mut dyn Iterator<Item = ir::ItemAnchor>| {
            anchors
                .filter_map(|anchor| self.beside_base(anchor))
                .collect::<Vec<_>>()
        };
        let exts = || report.extensions.iter().map(|&e| self.lowered_report_ext(e));
        let modified = uses(&mut exts().flat_map(|x| x.modifies.iter().map(|m| m.item)));
        let columns = uses(&mut exts().flat_map(|x| x.adds.iter().map(|a| a.item)));
        if modified.iter().chain(&columns).all(|beside| *beside) {
            ForeignItems::BesideBase {
                modified: !modified.is_empty(),
            }
        } else {
            ForeignItems::AddedLast
        }
    }

    /// Whether `start` of report `object` runs (ADR-075, amendment of 2026-12-24). A report whose extensions name no data item
    /// of another extension starts as every report does.
    /// An addlast item: only the static SaveAs (corpus:"RPT Dependency Tests"/Report_SaveAs_DependencyExtension_UsesOwnedDataItem,
    /// corpus:"RPT Dependency Tests"/Report_SaveAs_RisingDependencyExtension_UsesOwnedDataItem).
    /// An item beside a data item of the report: that SaveAs; SaveAs of a variable for added columns
    /// (corpus-pr2717:"RMI Modify Added DataItems"/ColumnOnAddedDataItem_ServiceLedgerEntry_DatasetHoldsOneValuePerRow); RunModal of
    /// a variable with its request page, closed by OK
    /// (corpus-pr2717:"RMI Modify Added DataItems"/ModifyAddedDataItem_RequestPageFieldOfTheExtension_TriggersReadTheValueSetInTheHandler);
    /// and Run of a variable with its request page, closed by Cancel or by an error of the handler
    /// (corpus:"Rpt Multi-Line DataItem View").
    pub(crate) fn admit_start(&self, object: usize, start: Start) -> Result<(), Signal> {
        match (self.foreign_items(object), start) {
            (ForeignItems::Unused, _) | (_, Start::SaveById { plain_xml: true }) => Ok(()),
            (ForeignItems::AddedLast, _) => unsupported(
                "dependency report data items require static Report.SaveAs to an XML stream with empty parameters and no RecordRef",
            ),
            (ForeignItems::BesideBase { modified: false }, Start::SaveVariable { plain_xml: true })
            | (
                ForeignItems::BesideBase { .. },
                Start::Variable
                | Start::RunVariable { page: true }
                | Start::PageClosed {
                    closed: RequestClosed::Cancel,
                    ..
                }
                | Start::PageClosed {
                    modal: true,
                    closed: RequestClosed::Ok,
                },
            ) => Ok(()),
            (
                ForeignItems::BesideBase { .. },
                Start::PageClosed {
                    modal: false,
                    closed: RequestClosed::Ok,
                },
            ) => unsupported(RUN_WITH_OK),
            (ForeignItems::BesideBase { .. }, _) => unsupported(NOT_MEASURED_START),
        }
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
        let page = window && !Rc::ptr_eq(inst, running) && !self.has_page_handler(UiKind::Report, object);
        self.admit_start(schema.object, Start::RunVariable { page })?;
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
    /// (assumption `report-extension-layout-properties`, corpus pull request 3053, codeunit 98366). The id is set only for
    /// an extension outside the page that changes the run.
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

/// The arguments of the SaveAs the cells of `admit_start` call: to XML, into a stream, empty parameters, no RecordRef.
pub(super) fn plain_xml_save(format: &str, parameters: &str, record_ref: Option<&Value>, target: &SaveTarget) -> bool {
    format == "Xml" && parameters.is_empty() && record_ref.is_none() && matches!(target, SaveTarget::Stream(_))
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
    /// Runs one trigger of the `modify` blocks of item `r`, through the extensions in their order. Returns whether one of them
    /// called CurrReport.Break; every extension still gets its trigger.
    pub(super) fn modify_triggers(
        &mut self,
        run: &Run,
        r: ItemRef,
        modifies: &[(usize, &ir::ReportExtModify)],
        trigger: ModifyTrigger,
    ) -> Result<bool, Signal> {
        let mut broke = false;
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
            match self.modify_trigger_kind(run, r, m.item, trigger) {
                Some(kind) => {
                    let flow = self.report_trigger_call(*e, t, ext_inst.clone(), kind)?;
                    if flow.is_some() {
                        self.cleared_report_extension_asked_flow();
                    }
                    broke |= flow == Some(Flow::Break);
                }
                None => {
                    self.call(*e, t, ext_inst.clone(), Vec::new())?;
                }
            }
        }
        Ok(broke)
    }

    /// `OnPreDataItem` of item `r`: the extensions' OnBeforePreDataItem, the `base` trigger (object, routine, instance)
    /// and their OnAfterPreDataItem, which a base Quit skips. Returns what the base trigger asked for and whether an
    /// extension called CurrReport.Break.
    pub(super) fn pre_item_triggers(
        &mut self,
        run: &Run,
        r: ItemRef,
        modifies: &[(usize, &ir::ReportExtModify)],
        report: &Inst,
        base: Option<(usize, usize, Inst)>,
    ) -> Result<(Option<Flow>, bool), Signal> {
        let mut broke = false;
        let flow = self.report_item_group(report, |s| {
            broke = s.modify_triggers(run, r, modifies, ModifyTrigger::BeforePre)?;
            let flow = match base {
                Some((object, t, inst)) => s.report_trigger_call(object, t, inst, TrigKind::PreItem)?,
                None => None,
            };
            if flow != Some(Flow::Quit) {
                broke |= s.modify_triggers(run, r, modifies, ModifyTrigger::AfterPre)?;
            }
            Ok(flow)
        })?;
        Ok((flow, broke))
    }

    /// `OnAfterGetRecord` of item `r`, as [`Session::pre_item_triggers`]: the extensions' OnAfterAfterGetRecord runs when
    /// the base trigger asked for nothing.
    pub(super) fn item_row_triggers(
        &mut self,
        run: &Run,
        r: ItemRef,
        modifies: &[(usize, &ir::ReportExtModify)],
        report: &Inst,
        base: Option<(usize, usize, Inst)>,
    ) -> Result<Option<Flow>, Signal> {
        self.report_item_group(report, |s| {
            s.modify_triggers(run, r, modifies, ModifyTrigger::BeforeRow)?;
            let flow = match base {
                Some((object, t, inst)) => s.report_trigger_call(object, t, inst, TrigKind::Row)?,
                None => None,
            };
            if flow.is_none() {
                s.modify_triggers(run, r, modifies, ModifyTrigger::AfterRow)?;
            }
            Ok(flow)
        })
    }
}
