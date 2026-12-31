//! The layout events BC raises around a render that this runtime does not raise: a subscriber the test can see refuses the
//! save or run (the `events` column of a row, `cell::Events`).

use super::Schema;
use crate::dispatch::BoundAt;
use crate::{Session, Signal};

/// The events of codeunit "Reporting Triggers" BC raises around a render (reports/layouts-saveas, events/platform-
/// triggers/PeVTests.al:721 `saveas static html`: SubstituteReport, SelectReportLayoutCode, HasCustomLayout,
/// SelectedBuiltinLayoutType, ApplicationReportMergeStrategy; :750 OnDocumentReady after a render), and the ones
/// Base Application answers for a render (FetchReportLayoutByCode, OnIntermediateDocumentReady, GetCompanyMetadata).
/// This runtime raises none of them for a placeholder, except OnDocumentReady where `document_ready` serves it.
const LAYOUT_EVENTS: &[(&str, &str)] = &[
    ("substitutereport", "SubstituteReport"),
    ("selectreportlayoutcode", "SelectReportLayoutCode"),
    ("hascustomlayout", "HasCustomLayout"),
    ("selectedbuiltinlayouttype", "SelectedBuiltinLayoutType"),
    ("applicationreportmergestrategy", "ApplicationReportMergeStrategy"),
    ("ondocumentready", "OnDocumentReady"),
    ("onintermediatedocumentready", "OnIntermediateDocumentReady"),
    ("fetchreportlayoutbycode", "FetchReportLayoutByCode"),
    ("getcompanymetadata", "GetCompanyMetadata"),
];

/// The integration events Base Application's ReportManagement raises from its subscribers to [`LAYOUT_EVENTS`]: a
/// subscriber to one of them would see the call. The forwards of the printer and download events of a run are with those
/// events (`report_placeholder::run_events`).
const REPORT_MANAGEMENT_EVENTS: &[&str] = &[
    "onaftersubstitutereport",
    "onselectreportlayoutcode",
    "onafterhascustomlayout",
    "onafterdocumentready",
    "onafterintermediatedocumentready",
    "onfetchreportlayoutbycode",
];

/// The forwards of ReportManagement whose raise no cell measures: OnGetFilename (no cell subscribes to GetFilename), and
/// the merger event (the RDLC cells of corpus:"LT V Platform Event Tests"/PW_RaisedEvents_RunRunModal do not log it; no
/// other layout is measured). While one is heard, ReportManagement's own subscribers count like any other.
const UNMEASURED_FORWARDS: &[&str] = &["ongetfilename", "oncustomdocumentmergerex"];

const REPORT_MANAGEMENT: &str = "ReportManagement";

/// [`Session::document_ready_seen`].
#[derive(PartialEq, Eq)]
pub(crate) enum ReadySeen {
    No,
    /// A subscriber the test codeunit names.
    Named,
    /// Only a bound Manual one it does not name.
    BoundOnly,
}

/// What a check of the events of a render knows from when the run or save started.
#[derive(Clone, Copy, Debug)]
pub(crate) struct Since {
    /// The manual bindings the first check read.
    pub at: BoundAt,
    /// ReportManagement's own subscribers are not exempt whatever the state is now: a save held a design-time layout
    /// selection before its selection events, which clear it, or a run raises no events while somebody listens
    /// (`report_placeholder::run_events`, `since_unserved`).
    pub held: bool,
    /// `ReportState::management_state_seen` then.
    pub seen: u64,
}

impl Session {
    pub(crate) fn since(&self, at: BoundAt, held: bool) -> Since {
        let seen = self.report.management_state_seen;
        Since { at, held, seen }
    }

    /// The state ReportManagement's own subscribers would read and no cell measures, as it is now: a design-time layout
    /// selection held, or a layout or printer selection row for the report.
    ///
    /// Read only where it decides something: it ends the exemption of ReportManagement's own subscribers, which count only
    /// for a test that sees one of them.
    fn has_report_management_state(&self, schema: &Schema) -> Result<bool, Signal> {
        let reporting = crate::events::unraised_key(al_ir::REPORTING_CODEUNIT);
        let own = self.report_management_object();
        let seen = (self.engine.events)
            .unraised_subscriber(&reporting, None, None, &|u| {
                Some(u.object) == own && self.unraised_seen(u)
            })
            .is_some();
        Ok(seen && (self.design_time_selection().is_some() || self.has_layout_or_printer_row(schema)?))
    }

    /// Records the state at a moment of a render a later trigger may take it away from: after OnPreReport, and where the
    /// document is made, before and after its event and ahead of OnPostReport.
    pub(crate) fn note_report_management_state(&mut self, schema: &Schema) -> Result<(), Signal> {
        let there = !schema.report().output.is_empty() && self.has_report_management_state(schema)?;
        self.report.management_state_seen += u64::from(there);
        Ok(())
    }

    /// Whether that state was there at any moment BC may read it: before the selection events (`held`), at a moment recorded
    /// `since` then, or now. The one answer every check of a render takes.
    pub(crate) fn report_management_state_unmeasured(&self, schema: &Schema, since: Since) -> Result<bool, Signal> {
        let seen = since.held || self.report.management_state_seen != since.seen;
        Ok(seen || self.has_report_management_state(schema)?)
    }

    /// Base Application's ReportManagement, while its own subscribers to a platform event of a render refuse neither a save
    /// nor a run of `schema`: in the 27, 28 and 29 series none of them writes to the database or errors on an empty table
    /// for a report, and each one only reads and calls integration events of ReportManagement, which have their own check
    /// (assumption `report-run-without-output`; SelectReportLayoutCode also clears "Design-time Report Selection").
    ///
    /// `None` (the subscribers count like any other) in a state no cell measures: one of [`UNMEASURED_FORWARDS`] heard,
    /// another subscriber to the platform event GetFilename, or [`Session::report_management_state_unmeasured`].
    /// A save does not raise GetFilename and no list of refused events has it, so a save that goes on would skip it
    /// silently. A served run raises it (`report_placeholder::file_name`) and keeps the refusal of main here.
    pub(crate) fn report_management_exempt(&self, schema: &Schema, since: Since) -> Result<Option<usize>, Signal> {
        let own = self.report_management_object();
        let heard = UNMEASURED_FORWARDS.iter().any(|e| {
            self.unraised_subscriber_since("reportmanagement", Some(e), None, since.at)
                .is_some()
        });
        let reporting = crate::events::unraised_key(al_ir::REPORTING_CODEUNIT);
        let named = (self.unraised_subscriber_since(&reporting, Some("getfilename"), own, since.at)).is_some();
        if heard || named || self.report_management_state_unmeasured(schema, since)? {
            return Ok(None);
        }
        Ok(own)
    }

    /// Whether a subscriber the test can see listens to platform event `key` and refuses it, ReportManagement's own aside
    /// where [`Session::report_management_exempt`] holds. `raised_to` is the object the caller raises the event to itself.
    /// A call that goes on only because of the exemption is flagged.
    pub(crate) fn render_event_subscriber(
        &self,
        schema: &Schema,
        key: &str,
        raised_to: Option<usize>,
        since: Since,
    ) -> Result<Option<&str>, Signal> {
        let reporting = crate::events::unraised_key(al_ir::REPORTING_CODEUNIT);
        let heard = |but| {
            self.unraised_subscriber_since(&reporting, Some(key), but, since.at)
                .map(|(_, sub)| sub)
        };
        let Some(sub) = heard(raised_to) else {
            return Ok(None);
        };
        let Some(exempt) = self.report_management_exempt(schema, since)? else {
            return Ok(Some(sub));
        };
        let other = heard(Some(exempt));
        if other.is_none() {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportRunWithoutOutput);
        }
        Ok(other)
    }

    /// Refuses `what` while a subscriber the test can see listens to a layout event this runtime does not raise (`except`, and
    /// [`Session::report_management_exempt`]; `report_management` is the object `fact_selection` raises
    /// `al_ir::REPORT_MANAGEMENT_LAYOUT_EVENTS` to).
    pub(crate) fn refuse_layout_event_subscribers(
        &self,
        schema: &Schema,
        what: &str,
        except: &[&str],
        report_management: Option<usize>,
        since: Since,
    ) -> Result<(), Signal> {
        if let Some(who) = self.layout_event_subscriber(schema, except, report_management, since)? {
            return Err(Signal::unsupported(format!(
                "{what} of report \"{}\" with {who} (BC raises the layout events around a render; this runtime \
                 writes a placeholder or answers without a render and raises none of them)",
                schema.name()
            )));
        }
        Ok(())
    }

    /// Who listens to OnDocumentReady, or to the event ReportManagement raises from it, as the test can see it (`raised`:
    /// the save raises the event; `at`: the bindings when the run started). Base Application always subscribes to it, which
    /// no test sees.
    pub(crate) fn document_ready_seen(&self, raised: bool, at: BoundAt) -> ReadySeen {
        let reporting = crate::events::unraised_key(al_ir::REPORTING_CODEUNIT);
        let listens = |counts: &dyn Fn(&crate::events::Unraised) -> bool| {
            [
                (reporting.as_str(), "ondocumentready"),
                ("reportmanagement", "onafterdocumentready"),
            ]
            .iter()
            .any(|&(publisher, event)| {
                (self.engine.events)
                    .unraised_subscriber(publisher, Some(event), None, &|u| {
                        counts(u) && self.unraised_active(u, at)
                    })
                    .is_some()
            })
        };
        match raised {
            true if listens(&|u| self.test_declares(u)) => ReadySeen::Named,
            true if listens(&|u| self.unraised_seen(u)) => ReadySeen::BoundOnly,
            _ => ReadySeen::No,
        }
    }

    /// Whether a subscriber the test can see listens to either event of [`Session::document_ready_seen`].
    pub(crate) fn document_ready_is_seen(&self, at: BoundAt) -> bool {
        self.document_ready_seen(true, at) != ReadySeen::No
    }

    /// The first subscriber to a layout event (other than those in `except`, and ReportManagement's own) that refuses a
    /// placeholder, as text for a refusal.
    fn layout_event_subscriber(
        &self,
        schema: &Schema,
        except: &[&str],
        report_management: Option<usize>,
        since: Since,
    ) -> Result<Option<String>, Signal> {
        let events = &self.engine.events;
        // A subscriber the test cannot see (it names neither the subscriber's codeunit nor a SingleInstance codeunit the
        // subscriber holds) cannot tell whether the event ran, as for CaptionClassTranslate (`Registry::unraised_subscriber`).
        for (key, name) in LAYOUT_EVENTS.iter().filter(|(k, _)| !except.contains(k)) {
            let raised = al_ir::REPORT_MANAGEMENT_LAYOUT_EVENTS
                .iter()
                .any(|e| e.eq_ignore_ascii_case(key));
            let raised_to = report_management.filter(|_| raised);
            if let Some(sub) = self.render_event_subscriber(schema, key, raised_to, since)? {
                return Ok(Some(format!("a subscriber to {name} ({sub})")));
            }
            let key = (crate::events::REPORTING_TRIGGERS, key.to_string());
            if let Some(m) = events.missing.get(&key).and_then(|list| {
                list.iter()
                    .find(|m| !m.subscriber.contains(&format!("\"{REPORT_MANAGEMENT}\"")))
            }) {
                return Ok(Some(format!("a subscriber to {name} ({})", m.subscriber)));
            }
        }
        Ok(REPORT_MANAGEMENT_EVENTS
            .iter()
            .filter(|e| !except.contains(e))
            .find_map(|e| {
                self.unraised_subscriber_since("reportmanagement", Some(e), None, since.at)
                    .map(|(_, sub)| format!("a subscriber to ReportManagement's {e} ({sub})"))
            }))
    }
}
