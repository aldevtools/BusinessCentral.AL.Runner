//! `Language` and `FormatRegion` of a report variable outside a run, and the two that its triggers set. Entry points:
//! `variable_language`, `variable_format_region`, `start_report_language` (al-vm `reports.rs`).

use super::*;
use al_builtins::assumptions::{Assumption, assume};

impl Session {
    /// The report variable `receiver` when no report runs: `Language` and `FormatRegion` are kept with it.
    pub(super) fn variable_outside_run(&self, receiver: &Option<Value>) -> Option<Inst> {
        match receiver {
            Some(Value::Codeunit(rc)) if self.report.report_preview_pinned.is_empty() => Some(rc.clone()),
            _ => None,
        }
    }

    /// `Language` (`set` is `None`) and `Language := set` of report variable `inst` outside a run.
    pub(super) fn variable_language(&mut self, inst: &Inst, set: Option<&Value>) -> Result<Value, Signal> {
        self.culture_first_use(inst)?;
        if let (None, Some(n)) = (set, self.language_after_save(inst)) {
            return Ok(Value::Integer(n));
        }
        let i = self.variable_culture(inst)?;
        match set {
            None => {
                let culture = &self.report.variable_culture[i];
                if let Some(n) = culture.language {
                    return Ok(Value::Integer(n));
                }
                // Nobody set one: -1, also in a session with another language and after a SaveAs
                // (corpus-pr2829:"LT RLF Tests"/FirstUse_NoInitReport, FirstUse_SessionLanguage1031, FirstUse_ReadAfterSaveAs_NoneSet).
                let n = culture.trigger_language.unwrap_or(-1);
                assume(Assumption::ReportVariableCultureFirstUse);
                Ok(Value::Integer(n))
            }
            Some(Value::Integer(0)) => Err(crate::transactions::al_error_code(
                "Invalid language ID supplied: 0.",
                "Argument",
            )),
            Some(Value::Integer(n)) if *n > 0 && *n <= 0xFFFF => {
                self.report.variable_culture[i].language = Some(*n);
                Ok(Value::Null)
            }
            Some(other) => unsupported(format!(
                "Language := {} on a report variable (only a language id from 1 to 65535 is pinned there)",
                other.describe()
            )),
        }
    }

    /// `FormatRegion` (`set` is `None`) and `FormatRegion := set` of report variable `inst` outside a run: `de-DE` is kept with
    /// the variable, read back, and the region of its SaveAs (corpus:"W3 ObjId Probe"/RB_SaveAs_ReportVariableFormatRegionDeDE).
    /// Another region is not pinned there.
    pub(super) fn variable_format_region(&mut self, inst: &Inst, set: Option<&Value>) -> Result<Value, Signal> {
        self.culture_first_use(inst)?;
        let i = self.variable_culture(inst)?;
        let culture = &mut self.report.variable_culture[i];
        match set {
            None => {
                if culture.region.is_none() && culture.trigger_region.is_some() {
                    assume(Assumption::ReportVariableCultureFirstUse);
                }
                let region = culture.region.as_ref().or(culture.trigger_region.as_ref());
                Ok(Value::Text(region.cloned().unwrap_or_default().into()))
            }
            Some(Value::Text(t) | Value::Code(t)) if t.as_str() == "de-DE" => {
                culture.region = Some(t.to_string());
                Ok(Value::Null)
            }
            Some(other) => unsupported(format!(
                "FormatRegion := {} on a report variable (only 'de-DE' is pinned there)",
                match other {
                    Value::Text(t) | Value::Code(t) => format!("'{t}'"),
                    other => other.describe(),
                }
            )),
        }
    }

    /// `Language` and `FormatRegion`, read or set, are a first use of report variable `inst`, also after a Run, which makes the
    /// variable new again: a report with an OnInitReport runs it there (assumption `report-variable-culture-first-use`). What
    /// the trigger did waits in `init_quit`: every later method runs as if it were the first use ([`Self::is_first_use`]) and
    /// takes that instead of the trigger. After an error the next use runs the trigger again.
    fn culture_first_use(&mut self, inst: &Inst) -> Result<(), Signal> {
        let object = inst.borrow().object as usize;
        let report = self.engine.program.objects[object].report.as_ref();
        if report.is_none_or(|r| r.on_init.is_none()) || self.culture_ran_init(inst) || !self.is_first_use(inst) {
            return Ok(());
        }
        assume(Assumption::ReportVariableCultureFirstUse);
        let ran = self.report_init_by(inst, ReportStart::Culture);
        // No report runs around it (`variable_outside_run`), so this is the region the trigger set.
        let region = self.report.format_region.take();
        let quit = ran.inspect_err(|_| inst.borrow_mut().initialized = false)?;
        let i = self.variable_culture(inst)?;
        let culture = &mut self.report.variable_culture[i];
        culture.init_quit = Some(quit);
        culture.trigger_region = region;
        Ok(())
    }

    /// Whether the next use of report variable `inst` is its first: a new variable, one a Run made new again (a second Run runs
    /// OnInitReport again: corpus:"LT RpT Trigger Order"/VariableRun_Twice_InitReportEachTime,
    /// corpus:"LT PnH Ext Tests"/One_Extension_Variable_RunTwice_ExtensionGlobals; so does a procedure called after a Run:
    /// corpus:"LT P84 RptSnd Tests"/Triggers_Run_SenderInEachTrigger, corpus:"PA Report Contracts"/ReportVariable_RunTwice_GlobalsReset),
    /// or one only `Language` or `FormatRegion` used.
    pub(super) fn is_first_use(&self, inst: &Inst) -> bool {
        if std::mem::take(&mut inst.borrow_mut().rerun) {
            inst.borrow_mut().initialized = false;
        }
        !inst.borrow().initialized || self.culture_ran_init(inst)
    }

    /// Whether `Language` or `FormatRegion` ran the OnInitReport of `inst` and no later method took it.
    fn culture_ran_init(&self, inst: &Inst) -> bool {
        self.variable_culture_of(inst)
            .is_some_and(|(i, ..)| self.report.variable_culture[i].init_quit.is_some())
    }

    /// Whether the OnInitReport that `Language` or `FormatRegion` ran on `inst` quit the report, taken by the first method after
    /// it (`report_init_by`). A region the trigger set is refused there, as in an OnInitReport that this method runs itself.
    pub(super) fn take_culture_init(&mut self, inst: &Inst) -> Result<Option<bool>, Signal> {
        let Some((i, ..)) = self.variable_culture_of(inst) else {
            return Ok(None);
        };
        let culture = &mut self.report.variable_culture[i];
        let quit = culture.init_quit.take();
        match culture.trigger_region.as_deref() {
            Some(t) if quit.is_some() && t != "en-US" => format_region::region_outside_run(t),
            _ => Ok(quit),
        }
    }

    /// The language set on `inst` before a SaveAs, which the variable still has after it (assumption
    /// `report-variable-culture-first-use`). Only for a variable without a region of its own; the rest is refused.
    fn language_after_save(&self, inst: &Inst) -> Option<i32> {
        let (i, language, region) = self.variable_culture_of(inst)?;
        if !self.report.variable_culture[i].spent || region.is_some() {
            return None;
        }
        let n = language?;
        assume(Assumption::ReportVariableCultureFirstUse);
        Some(n)
    }

    /// The index of `inst` in `variable_culture`, added when missing. A variable whose language or region a SaveAs already
    /// used is refused: what it keeps after that run is not pinned.
    fn variable_culture(&mut self, inst: &Inst) -> Result<usize, Signal> {
        self.report.variable_culture.retain(|c| c.inst.strong_count() > 0);
        if let Some((i, ..)) = self.variable_culture_of(inst) {
            if self.report.variable_culture[i].spent {
                return unsupported(
                    "Language or FormatRegion of a report variable after a SaveAs that used them (not pinned)",
                );
            }
            return Ok(i);
        }
        self.report.variable_culture.push(crate::state::VariableCulture {
            inst: Rc::downgrade(inst),
            language: None,
            region: None,
            spent: false,
            trigger_language: None,
            trigger_region: None,
            init_quit: None,
        });
        Ok(self.report.variable_culture.len() - 1)
    }

    /// The language and region set on report variable `inst` outside a run, if any.
    pub(super) fn variable_culture_of(&self, inst: &Inst) -> Option<(usize, Option<i32>, Option<String>)> {
        self.report
            .variable_culture
            .iter()
            .position(|c| c.inst.upgrade().is_some_and(|x| Rc::ptr_eq(&x, inst)))
            .map(|i| {
                let c = &self.report.variable_culture[i];
                (i, c.language, c.region.clone())
            })
    }

    /// Starts the language of an OnInitReport: none of its own, and it reads the one of the report around it. Returns that
    /// report's `curr_report_language` and `run_language` for [`Self::keep_init_language`].
    pub(super) fn enter_init_language(&mut self) -> (Option<i32>, Option<i32>) {
        let outer = (self.report.curr_report_language.take(), self.report.run_language);
        self.report.run_language = outer.0.or(outer.1);
        outer
    }

    /// Ends an OnInitReport of `inst`: the language it set, or none, stays with the instance, and the code around it gets its
    /// own languages `outer` back.
    pub(super) fn keep_init_language(&mut self, inst: &Inst, outer: (Option<i32>, Option<i32>)) -> Result<(), Signal> {
        let set = std::mem::replace(&mut self.report.curr_report_language, outer.0);
        self.report.run_language = outer.1;
        if set.is_some() || self.variable_culture_of(inst).is_some() {
            let i = self.variable_culture(inst)?;
            self.report.variable_culture[i].trigger_language = set;
            self.report.variable_culture[i].trigger_region = None;
        }
        Ok(())
    }

    /// Ends a Run or RunModal of `inst`, before the code around it gets its own culture back: the language and the region its
    /// triggers set stay with the instance (assumption `report-variable-culture-first-use`). After a Run the variable is a new
    /// instance, so only a RunModal shows them. A region the property gave the run is not one a trigger set.
    pub(super) fn keep_run_culture(&mut self, inst: &Inst) -> Result<(), Signal> {
        let language = self.report.curr_report_language;
        let region = self
            .report
            .format_region
            .clone()
            .filter(|_| !self.report.region_property);
        if language.is_some() || region.is_some() {
            let i = self.variable_culture(inst)?;
            self.report.variable_culture[i].trigger_language = language;
            self.report.variable_culture[i].trigger_region = region;
        }
        Ok(())
    }

    /// Starts the language of a run of `inst` (assumption `report-language-member-column`): none of its own where the variable
    /// has one (`Language :=` runs OnInitReport first, so it is the later of the two), else the one its OnInitReport set, else,
    /// for a SaveAs in a trigger of a SaveAs, the one of the report around it. Returns the language of the run around it, which
    /// the caller puts back.
    pub(super) fn start_report_language(&mut self, inst: &Inst) -> Result<Option<i32>, Signal> {
        use crate::state::ReportStart::SaveAs;
        let (variable, init) = match self.variable_culture_of(inst) {
            Some((i, language, _)) => (language, self.report.variable_culture[i].trigger_language),
            None => (None, None),
        };
        let around = self
            .report
            .curr_report_language
            .filter(|_| matches!(self.report.report_preview_pinned.as_slice(), [.., SaveAs, SaveAs]));
        let start = init.or(around).filter(|_| variable.is_none());
        let outer = std::mem::replace(&mut self.report.curr_report_language, start);
        if let Some(n) = start {
            if n != self.global_language() {
                assume(Assumption::ReportLanguageMemberColumn);
            }
            self.saveas_language_set(n, inst)?;
        }
        Ok(outer)
    }
}
