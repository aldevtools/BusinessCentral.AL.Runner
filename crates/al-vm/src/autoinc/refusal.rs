//! Why a `Truncate` cannot run, in BC's order, and how that reaches AL: `false` with the text in GetLastErrorText when
//! the result is used, else the error. Entry points: `truncate_refusal`, `refuse_truncate`, `gate_truncate_try_function`.
//!
//! Temporary and virtual tables: corpus:"Probe CalcFields Truncate"/Truncate_Refusals_Texts, corpus:"LT P163 Truncate Guards".
//! The other reasons with a used result, manual subscribers and the order of two reasons: assumption
//! truncate-refusal-answers-false.

use crate::Session;
use crate::records::Rec;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, Signal};
use al_builtins::value::{RtType, Value};
use al_data::TableDef;

/// The lower-case names of the tables with a subscriber to OnBeforeDelete or OnAfterDelete; `true`: one is static.
pub(crate) type DeleteSubscribers = std::collections::HashMap<String, bool>;

#[derive(Clone, Copy, PartialEq, Eq)]
enum Reason {
    Temporary,
    VirtualTable,
    TryFunction,
    DeleteSubscriber,
    Media,
    FlowFieldFilter,
}

/// One refusal of a `Truncate`. `assumed`: a shape no corpus case pins even as a statement.
#[derive(Clone, Copy)]
pub(crate) struct Refusal {
    reason: Reason,
    assumed: bool,
}

fn al_error(message: &str, code_read_hit: Option<Assumption>) -> AlError {
    AlError {
        message: message.into(),
        code: "DB:Ok".into(),
        code_read_hit,
        call_stack: String::new(),
        ..Default::default()
    }
}

impl Refusal {
    fn error(self) -> AlError {
        match self.reason {
            Reason::Temporary => al_error("Temporary tables does not support truncation.", None),
            // Another computed table is refused by the store.
            Reason::VirtualTable => al_error(
                "The table does not support truncation.",
                Some(Assumption::TruncateVirtualTableCode),
            ),
            // corpus:"Test Record Truncate Try"; the code is pinned after the runner's corpus pin
            // (corpus-pr2487:"LT IX Truncate"/TryFunctionCode).
            Reason::TryFunction => al_error(
                "Truncate is not supported in try functions.",
                Some(Assumption::TruncateTryFunctionCode),
            ),
            // corpus:"Test Record Truncate Guards"/Truncate_TableWithDeleteEventSubscriber_IsRefused.
            Reason::DeleteSubscriber => al_error(
                "Truncate is not supported when the OnBeforeDelete and/or OnAfterDelete event is subscribed. Please remove the events subscriptions or use DeleteAll.",
                Some(Assumption::TruncateRefusalAnswersFalse),
            ),
            // corpus:"LT PnC Truncate"/Truncate_MediaTable, corpus:"LT P163 Truncate Guards".
            Reason::Media => al_error(
                "Truncate is not supported when the field has Media and/or MediaSet fields.",
                None,
            ),
            // corpus:"Test Record Truncate Guards"/Truncate_WithFilterOnAFlowField_IsRefused.
            Reason::FlowFieldFilter => al_error(
                "Truncate does not support filters on FlowFields.",
                Some(Assumption::TruncateRefusalAnswersFalse),
            ),
        }
    }
}

impl Session {
    /// The first reason BC has to refuse a `Truncate` of `rec` on `t`, if any.
    ///
    /// The order when two hold (a temporary record comes before all; a virtual table was not measured against the rest):
    /// used TryFunction before every other reason,
    /// corpus-pr3113:"LT TRF Pair Tests"/StatementInUsedTry_MediaAndStaticSubscriber,
    /// corpus-pr3113:"LT TRF Pair Tests"/UsedInUsedTry_FlowFilter;
    /// then the delete subscriber, static or manual,
    /// corpus-pr3113:"LT TRF Pair Tests"/MediaAndStaticSubscriber_Statement,
    /// corpus-pr3113:"LT TRF Pair Tests"/MediaSetAndStaticSubscriber_Statement,
    /// corpus-pr3113:"LT TRF Pair Tests"/MediaAndManualSubscriber_Statement,
    /// corpus-pr3113:"LT TRF Pair Tests"/FlowFilterAndManualSubscriber_Statement;
    /// then Media or MediaSet before the FlowField filter,
    /// corpus-pr3113:"LT TRF Media Tests"/MediaFieldAndFlowFilter_Used_NamesTheMediaField.
    pub(crate) fn truncate_refusal(&mut self, t: &TableDef, rec: &Rec) -> Result<Option<Refusal>, Signal> {
        let refusal = |reason, assumed| Ok(Some(Refusal { reason, assumed }));
        if rec.borrow().temporary {
            return refusal(Reason::Temporary, false);
        }
        let object = &self.engine.program.objects[t.object as usize];
        if matches!(
            object.id.and_then(al_builtins::platform::virtual_table),
            Some(al_builtins::platform::Virtual::Integer | al_builtins::platform::Virtual::AllObj)
        ) {
            return refusal(Reason::VirtualTable, false);
        }
        let media = object.table.as_ref().is_some_and(|s| {
            use al_builtins::library_kind::LibraryKind as K;
            (s.fields.iter()).any(|f| matches!(f.ty, RtType::Library(K::Media | K::MediaSet)))
        });
        // corpus:"Test Record Truncate Try"/Truncate_NestedInsideATryFunction_IsRefused: inherited by called frames.
        if self.used_try_running() {
            return refusal(Reason::TryFunction, media);
        }
        // A subscriber that was not compiled is a subscriber to BC all the same.
        let undeclared = ["onbeforedeleteevent", "onafterdeleteevent"]
            .iter()
            .any(|e| self.engine.events.missing_for(t.object as usize, e, None).is_some());
        let has_static = self
            .engine
            .delete_subscribed
            .get_or_init(|| tables_with_delete_subscribers(&self.engine.program))
            .get(&t.name.to_ascii_lowercase())
            .copied();
        if undeclared || has_static.is_some() {
            return refusal(Reason::DeleteSubscriber, media || has_static == Some(false));
        }
        if media {
            return refusal(Reason::Media, false);
        }
        // With OnDatabaseDelete enabled the FlowField filter is not measured (`truncate` refuses it as unsupported).
        if !self.split_filters(rec)?.1.is_empty() && !self.global_enabled(t, crate::globaltriggers::GlobalOp::Delete)? {
            return refusal(Reason::FlowFieldFilter, false);
        }
        Ok(None)
    }

    /// A refused `Truncate` whose result is used starts no write transaction (assumption
    /// truncate-refusal-answers-false). A virtual table keeps the write start: nobody measured it.
    pub(crate) fn truncate_answers_without_write(&mut self, t: &TableDef, rec: &Rec) -> Result<bool, Signal> {
        Ok(self.ret_used
            && self
                .truncate_refusal(t, rec)?
                .is_some_and(|r| r.reason != Reason::VirtualTable))
    }

    /// What AL sees of a refused `Truncate`: nothing is written.
    pub(crate) fn refuse_truncate(&mut self, refusal: Refusal) -> Result<Value, Signal> {
        let pinned_when_used = matches!(refusal.reason, Reason::Temporary | Reason::VirtualTable);
        if refusal.assumed || (self.ret_used && !pinned_when_used) {
            assume(Assumption::TruncateRefusalAnswersFalse);
        }
        if self.ret_used {
            self.replace_last_error(refusal.error());
            return Ok(Value::Boolean(false));
        }
        Err(Signal::Error(Box::new(refusal.error())))
    }

    /// The `Truncate` error in a TryFunction whose result is used, raised before a permission denial (corpus PR 2487).
    /// A TryFunction whose result is not used is an ordinary call (corpus:"LT CU Try Tests"/TryInsertThenError_StatementForm).
    pub(crate) fn gate_truncate_try_function(&self) -> Result<(), Signal> {
        if !self.used_try_running() {
            return Ok(());
        }
        let refusal = Refusal {
            reason: Reason::TryFunction,
            assumed: false,
        };
        Err(Signal::Error(Box::new(refusal.error())))
    }
}

/// The delete-event subscribers by table, manual ones included: BC refuses for a manual one, bound or not (assumption
/// truncate-refusal-answers-false). Reads every routine's attributes, so it is asked once per engine.
pub(crate) fn tables_with_delete_subscribers(program: &al_ir::Program) -> DeleteSubscribers {
    let mut tables = DeleteSubscribers::new();
    // The heads: every routine with an `EventSubscriber` attribute is among their event routines (ADR-054).
    for o in program.objects.heads() {
        let is_static = !al_ir::ObjectFacts::of_properties(&o.properties).manual_subscriber;
        for a in o.events.iter().flat_map(|r| &r.attributes) {
            if !a.name.eq_ignore_ascii_case("EventSubscriber") {
                continue;
            }
            let text = a.text.to_ascii_lowercase();
            let parts: Vec<&str> = text.split(',').map(|p| p.trim().trim_matches('\'')).collect();
            if text.contains("objecttype::table")
                && parts
                    .get(2)
                    .is_some_and(|e| matches!(*e, "onbeforedeleteevent" | "onafterdeleteevent"))
            {
                if let Some(table) = parts.get(1) {
                    let name = table.trim_start_matches("database::").trim_matches('"').to_string();
                    *tables.entry(name).or_default() |= is_static;
                }
            }
        }
    }
    tables
}
