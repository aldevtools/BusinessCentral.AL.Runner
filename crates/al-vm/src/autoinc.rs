//! `AutoIncrement` fields: a per-table counter kept outside the store.
//!
//! Pinned by corpus:"Test AutoIncrement Contracts", corpus:"Test AutoInc Explicit Key",
//! corpus:"Test AutoInc Counter Edge" and corpus:"Test Temp Table Contracts"; what they leave open is refused.
//!
//! AutoIncrement fields: taking the next value, explicit keys, the restart by Truncate. Entry points:
//! `auto_increment_field`, `take_auto_increment`, `truncate`.

use crate::Session;
use al_builtins::assumptions::Assumption;
use al_builtins::native::{AlError, Signal, unsupported};
use al_builtins::ops;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;

/// The AutoIncrement counters by company ("" for a table that is not per company) and table object index.
pub(crate) type Counters = std::collections::HashMap<(String, u32), Counter>;

/// One table's AutoIncrement counter.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) struct Counter {
    /// The last value handed out.
    pub(crate) last: i64,
    /// Where a `Truncate` moved the counter by the unmeasured restart (`restart_truncated`): the value it would hold
    /// otherwise, restarted by `Truncate(true)` alone. An insert that takes a number is flagged for it. `None` where
    /// both give the same next number.
    pub(crate) unrestarted: Option<i64>,
}

impl Counter {
    pub(crate) fn new(last: i64, unrestarted: i64) -> Self {
        Counter {
            last,
            unrestarted: (unrestarted != last).then_some(unrestarted),
        }
    }

    /// The value without the unmeasured restart after one more Truncate. `restarted`: by `Truncate(true)`.
    fn unrestarted_after(self, restarted: bool) -> i64 {
        if restarted {
            0
        } else {
            self.unrestarted.unwrap_or(self.last)
        }
    }
}

/// The session's AutoIncrement counters at one point ([`Session::auto_increment_counters`]).
#[derive(Clone, Debug)]
pub struct AutoIncrementCounters(Counters);

fn number(v: &Value) -> Option<i64> {
    match v {
        Value::Integer(i) => Some(i64::from(*i)),
        Value::BigInteger(i) => Some(*i),
        _ => None,
    }
}

impl Session {
    /// The AutoIncrement counters now. They are kept outside the store, so a store snapshot does not hold them: a caller
    /// that sets the session back to before code ran at all (al-testrun `baseline_roots.rs`) takes these too.
    pub fn auto_increment_counters(&self) -> AutoIncrementCounters {
        AutoIncrementCounters(self.autoinc.clone())
    }

    /// Puts back the AutoIncrement counters of `c` ([`Session::auto_increment_counters`]).
    pub fn restore_auto_increment_counters(&mut self, c: AutoIncrementCounters) {
        self.autoinc = c.0;
    }

    /// The tables (object index) whose AutoIncrement counter differs between this session and `other`, in any company: the
    /// next value an insert there takes differs. al-testrun runtime/held_login.rs `against_fresh` counts them with the
    /// tables whose rows differ (runner issue 10078).
    pub fn auto_increment_tables_differing(&self, other: &Session) -> std::collections::BTreeSet<u32> {
        let (mine, theirs) = (&self.autoinc, &other.autoinc);
        (mine
            .iter()
            .filter(|(k, v)| theirs.get(*k).map(|c| c.last) != Some(v.last)))
        .chain(theirs.iter().filter(|(k, _)| !mine.contains_key(*k)))
        .map(|((_, t), _)| *t)
        .collect()
    }

    /// The AutoIncrement field of the table, if it has one this runtime can drive.
    pub(crate) fn auto_increment_field(&self, t: &TableDef) -> Result<Option<usize>, Signal> {
        let schema = self.engine.program.objects[t.object as usize]
            .table
            .as_ref()
            .expect("table");
        let mut auto = schema.fields.iter().enumerate().filter(|(_, f)| f.auto_increment);
        let Some((pos, f)) = auto.next() else { return Ok(None) };
        if auto.next().is_some() {
            return unsupported("a table with several AutoIncrement fields");
        }
        if !matches!(f.ty, RtType::Integer | RtType::BigInteger) {
            return unsupported("an AutoIncrement field that is not an Integer or BigInteger");
        }
        Ok(Some(pos))
    }

    fn counter_slot(t: &TableDef, company: &str) -> (String, u32) {
        (
            if t.per_company {
                company.to_string()
            } else {
                String::new()
            },
            t.object,
        )
    }

    /// The AutoIncrement counter of a table: what this session has handed out, else the largest
    /// value among the restored rows (test data), else 0. A restored identity column continues
    /// above its rows.
    fn counter(&self, t: &TableDef, slot: &(String, u32)) -> Counter {
        self.autoinc.get(slot).copied().unwrap_or_else(|| {
            let floor = (self.store.backed_rows(&slot.0, t.object)).map_or(0, |r| r.auto_increment_floor());
            Counter::new(floor, floor)
        })
    }

    /// Gives a zero key the next counter value (corpus
    /// corpus:"Test AutoIncrement Contracts"/AutoIncrement_Insert_AssignsPositiveEntryNo: setting the key to 0 requests a new value).
    /// Returns whether a value was taken.
    pub(crate) fn take_auto_increment(
        &mut self,
        t: &TableDef,
        field: usize,
        row: &mut [Value],
        company: &str,
    ) -> Result<bool, Signal> {
        if number(&row[field]).unwrap_or(0) != 0 {
            return Ok(false);
        }
        let slot = Self::counter_slot(t, company);
        let counter = self.counter(t, &slot);
        let next = counter.last + 1;
        if counter.unrestarted.is_some() {
            al_builtins::assumptions::assume(Assumption::TruncateReseedsCounter);
        }
        // An Integer key past Int32 does not wrap: on BC the Insert ends the transaction and the test fails, which no
        // AL code can catch and no passing test can pin (the file header of corpus:"Test AutoInc Counter Edge"). An AL error here
        // would be caught by `asserterror` and pass a test BC fails, so the Insert is refused (al-runner issue 5521).
        if t.fields[field].ty == RtType::Integer && next > i64::from(i32::MAX) {
            return unsupported(format!(
                "Insert into table '{}': the next value of the Integer AutoIncrement field '{}' is past 2147483647; BC ends the transaction and fails the test, which AL code cannot catch (record/TestAutoIncrementEdges.al:21-22)",
                t.name, t.fields[field].name
            ));
        }
        row[field] = ops::convert(Value::BigInteger(next), &t.fields[field].ty)?;
        let unrestarted = counter.unrestarted.map_or(next, |u| u + 1);
        self.autoinc.insert(slot, Counter::new(next, unrestarted));
        Ok(true)
    }

    /// After a successful Insert with a key the caller (or OnInsert) chose: a key above
    /// the counter raises it, one at or below leaves it (corpus:"Test AutoInc Explicit Key"/AutoInc_CallerKeyAboveCounter_NextZeroKeyFollowsIt, corpus:"Test AutoInc Explicit Key"/AutoInc_OnInsertAssignedKeyEqualToNext_NextZeroKeyDoesNotCollide).
    pub(crate) fn note_explicit_key(&mut self, t: &TableDef, field: usize, row: &[Value], company: &str) {
        let Some(k) = number(&row[field]) else { return };
        let slot = Self::counter_slot(t, company);
        let cur = self.counter(t, &slot);
        let raised = Counter::new(cur.last.max(k), cur.unrestarted.unwrap_or(cur.last).max(k));
        if raised != cur {
            self.autoinc.insert(slot, raised);
        }
    }

    /// `Truncate`: deletes the rows of the view without triggers and, with `reset` (no argument or `true`), restarts the
    /// AutoIncrement counter after the highest value left (`restart_truncated`). Guards the
    /// corpus pins raise their message; the rest of the guards BC runs are refused.
    pub(crate) fn truncate(
        &mut self,
        t: &TableDef,
        rec: &crate::records::Rec,
        reset: bool,
        argument: bool,
    ) -> Result<Value, Signal> {
        let error = |message: &str| -> Result<Value, Signal> {
            Err(Signal::Error(Box::new(AlError {
                message: message.into(),
                code: String::new(),
                call_stack: String::new(),
                ..Default::default()
            })))
        };
        // Texts and code: corpus:"Probe CalcFields Truncate"/Truncate_Refusals_Texts.
        if rec.borrow().temporary {
            let e = AlError {
                message: "Temporary tables does not support truncation.".into(),
                code: "DB:Ok".into(),
                call_stack: String::new(),
                ..Default::default()
            };
            // With the result used it answers false, keeps the rows and leaves the text in GetLastErrorText
            // (corpus:"LT P163 Truncate Guards"/P163_Truncate_Temporary_ReturnValueUsed_BQ).
            if self.ret_used {
                self.last_error = e;
                return Ok(Value::Boolean(false));
            }
            return Err(Signal::Error(Box::new(e)));
        }
        let has_media = self.engine.program.objects[t.object as usize]
            .table
            .as_ref()
            .is_some_and(|s| {
                s.fields.iter().any(|f| {
                    matches!(
                        &f.ty,
                        RtType::Library(
                            al_builtins::library_kind::LibraryKind::Media
                                | al_builtins::library_kind::LibraryKind::MediaSet
                        )
                    )
                })
            });
        if has_media {
            // Code DB:Ok (corpus:"LT PnC Truncate"/Truncate_MediaTable, Truncate_MediaTable_Empty;
            // corpus:"LT P163 Truncate Guards"/P163_Truncate_MediaSetTable_AndFilters).
            return Err(Signal::Error(Box::new(AlError {
                message: "Truncate is not supported when the field has Media and/or MediaSet fields.".into(),
                code: "DB:Ok".into(),
                call_stack: String::new(),
                ..Default::default()
            })));
        }
        // corpus:"Test Record Truncate Try"/Truncate_NestedInsideATryFunction_IsRefused: the scope is inherited by called frames.
        // The computed tables Integer and AllObj: with the result used it answers false, keeps the rows and leaves the text in
        // GetLastErrorText (corpus:"Probe CalcFields Truncate"/Truncate_Refusals_Texts; corpus:"LT P163 Truncate Guards":
        // 222-237). Its code is DB:Ok (assumption truncate-virtual-table-code); another computed table is refused by the store.
        if matches!(
            self.engine.program.objects[t.object as usize]
                .id
                .and_then(al_builtins::platform::virtual_table),
            Some(al_builtins::platform::Virtual::Integer | al_builtins::platform::Virtual::AllObj)
        ) {
            let e = AlError {
                message: "The table does not support truncation.".into(),
                code: "DB:Ok".into(),
                code_read_hit: Some(Assumption::TruncateVirtualTableCode),
                call_stack: String::new(),
                ..Default::default()
            };
            if self.ret_used {
                self.last_error = e;
                return Ok(Value::Boolean(false));
            }
            return Err(Signal::Error(Box::new(e)));
        }
        self.gate_truncate_try_function()?;
        // A subscriber that was not compiled is a subscriber to BC all the same.
        let undeclared_delete_subscriber = ["onbeforedeleteevent", "onafterdeleteevent"]
            .iter()
            .any(|e| self.engine.events.missing_for(t.object as usize, e, None).is_some());
        if undeclared_delete_subscriber || self.delete_event_subscribed(&t.name) {
            return error(
                "Truncate is not supported when the OnBeforeDelete and/or OnAfterDelete event is subscribed. Please remove the events subscriptions or use DeleteAll.",
            );
        }
        let (filters, flow_field_filters) = self.split_filters(rec)?;
        // With OnDatabaseDelete enabled through GetDatabaseTableTriggerSetup, an unfiltered Truncate whose result is not used
        // deletes every row and raises no database or global delete event (corpus:"W4 GT Tests"/Truncate_WithDatabaseDeleteEnabled
        // Truncate_WithDatabaseDeleteEnabled, on BC 27.5, 28.5 and 29). A filter or a used result is not pinned there.
        if (self.ret_used || !filters.is_empty() || !flow_field_filters.is_empty())
            && self.global_enabled(t, crate::globaltriggers::GlobalOp::Delete)?
        {
            if !flow_field_filters.is_empty() {
                return unsupported(format!(
                    "Truncate on {}, which has the OnDatabaseDelete event enabled (whether BC refuses it is not pinned)",
                    t.name
                ));
            }
            // A filter or a used result deletes the same rows and raises no event either
            // (corpus-pr3011:"LT Marks Trunc Global"/GlobalAssigned_OffFilter).
            al_builtins::assumptions::assume(Assumption::TruncateDatabaseDeleteEnabled);
        }
        if !flow_field_filters.is_empty() {
            return error("Truncate does not support filters on FlowFields.");
        }
        let cx = self.cx_for(rec, t)?;
        // A filter on a normal field limits what Truncate deletes (corpus
        // corpus:"Probe CalcFields Truncate"/Truncate_WithFilterOnANormalField_RemovesOnlyTheFilteredRows).
        let slot = Self::counter_slot(t, &cx.company);
        let counter = self.counter(t, &slot);
        self.truncate_undo.entry(slot.clone()).or_insert(counter);
        self.writes.delete();
        let restarts = self.truncate_rows(t, rec, &cx, &filters)?;
        let restarts = reset && restarts;
        self.restart_truncated(
            t,
            rec,
            &cx,
            restarts,
            counter.last,
            counter.unrestarted_after(argument && reset),
        )?;
        // A temporary record was refused above; an install Truncate leaves an unseeded table unseeded, as DeleteAll does.
        self.forget_install_emptied(&cx, t, false);
        Ok(Value::Boolean(true))
    }

    /// The AutoIncrement counter after a `Truncate`. One that `restarts` it continues after the highest value the table
    /// still holds, filtered or unmarked rows included, and at 1 with none above 0; any other keeps `counter`
    /// (corpus:"Test AutoIncrement Contracts"/AutoIncrement_SecondInsert_WithPKReset_AssignsNewValue,
    /// corpus-pr3011:"LT Marks Trunc Counter"/Counter_Plain_Last, Counter_ResetTrue_FilterLast,
    /// corpus-pr3011:"LT Trunc Gap Counter"/Negative_Kept).
    /// `unrestarted`: [`Counter::unrestarted`] after this Truncate.
    fn restart_truncated(
        &mut self,
        t: &TableDef,
        rec: &crate::records::Rec,
        cx: &al_data::AccessContext,
        restarts: bool,
        kept: i64,
        unrestarted: i64,
    ) -> Result<(), Signal> {
        // A table whose AutoIncrement fields are refused takes no value from the counter.
        let Some(field) = self.auto_increment_field(t).ok().flatten() else {
            return Ok(());
        };
        let next_from = if restarts {
            let highest = (self.store_for(rec)?).read_silently(|s| s.highest_of(cx, t, |row| number(&row[field])));
            highest.unwrap_or(0).max(0)
        } else {
            kept
        };
        self.autoinc
            .insert(Self::counter_slot(t, &cx.company), Counter::new(next_from, unrestarted));
        Ok(())
    }

    /// `Truncate` inside a TryFunction whose result is used raises its own error (corpus:"Test Record Truncate Try"), also
    /// before a permission denial (corpus PR 2487). A TryFunction whose result is not used is an ordinary call
    /// (corpus:"LT CU Try Tests"/TryInsertThenError_StatementForm), so Truncate runs there.
    pub(crate) fn gate_truncate_try_function(&self) -> Result<(), Signal> {
        if !self.used_try_running() {
            return Ok(());
        }
        Err(Signal::Error(Box::new(AlError {
            message: "Truncate is not supported in try functions.".into(),
            // Pinned after the runner's corpus pin (corpus-pr2487:"LT IX Truncate"/TryFunctionCode): marked where it is read.
            code: "DB:Ok".into(),
            code_read_hit: Some(Assumption::TruncateTryFunctionCode),
            call_stack: String::new(),
            ..Default::default()
        })))
    }

    /// Whether a non-manual subscriber listens to the table's OnBeforeDelete or OnAfterDelete event.
    fn delete_event_subscribed(&self, table: &str) -> bool {
        self.engine
            .delete_subscribed
            .get_or_init(|| tables_with_delete_subscribers(&self.engine.program))
            .contains(&table.to_ascii_lowercase())
    }

    /// A Modify may not change an AutoIncrement field outside the primary key (record/TestAutoIncrementEdges.al:552-566, and :583-600
    /// after a TransferFields from another row). Pinned on a database table without triggers: with a trigger, an event subscriber or
    /// a database trigger the order of the check is not known, and on a temporary record nothing is pinned.
    pub(crate) fn check_modify_auto_increment(
        &mut self,
        t: &TableDef,
        rec: &crate::records::Rec,
        old: &[Value],
        run: bool,
    ) -> Result<(), Signal> {
        let Some(field) = self.auto_increment_field(t)? else {
            return Ok(());
        };
        let new = rec.borrow().fields.clone();
        if t.keys[0].contains(&field) || number(&old[field]) == number(&new[field]) {
            return Ok(());
        }
        let mut trigger = run && self.table_trigger(t, "OnModify").is_some();
        for n in ["OnBeforeModify", "OnModify", "OnAfterModify"] {
            trigger |= run && !self.ext_triggers(t, n).is_empty();
        }
        if rec.borrow().temporary
            || trigger
            || self.listened(t, "onbeforemodifyevent", None)?
            || self.listened(t, "onaftermodifyevent", None)?
            || self.global_enabled(t, crate::globaltriggers::GlobalOp::Modify)?
        {
            return unsupported(
                "a Modify that changes an AutoIncrement field of a temporary record or a table with triggers or events (not pinned)",
            );
        }
        let br = crate::records::BR;
        Err(Signal::Error(Box::new(AlError {
            message: format!(
                "You cannot change the value of an AutoIncrement field.{br}{br}Field: {}{br}Table: {}{br}{br}Identification fields and values:{br}{}",
                t.fields[field].name,
                self.caption(t),
                self.identification(t, &new)?
            ),
            code: "DB:ModifyOnIdentityField".into(),
            call_stack: String::new(),
            ..Default::default()
        })))
    }

    /// Rename may not change an AutoIncrement value (corpus:"Test AutoInc Explicit Key"/AutoInc_DeleteAll_DoesNotRewindCounter,
    /// corpus:"Test AutoInc Counter Edge"/AutoInc_Rename_OfAKeyFieldOtherThanTheAutoIncrementOne_IsAccepted).
    pub(crate) fn check_rename_auto_increment(&self, t: &TableDef, old: &[Value], new: &[Value]) -> Result<(), Signal> {
        let Some(field) = self.auto_increment_field(t)? else {
            return Ok(());
        };
        if t.keys[0].contains(&field) && number(&old[field]) != number(&new[field]) {
            // Layout and code: corpus:"Probe CalcFields Truncate":
            // AutoIncrement_Rename_FullTextAndCode (the key shown is the new one).
            let br = crate::records::BR;
            return Err(Signal::Error(Box::new(AlError {
                message: format!(
                    "You cannot change the value of an AutoIncrement field.{br}{br}Field: {}{br}Table: {}{br}{br}Identification fields and values:{br}{}",
                    t.fields[field].name,
                    self.caption(t),
                    self.identification(t, new)?
                ),
                code: "DB:ModifyOnIdentityField".into(),
                call_stack: String::new(),
                ..Default::default()
            })));
        }
        Ok(())
    }
}

/// The lower-case names of the tables a non-manual subscriber listens to the OnBeforeDelete or
/// OnAfterDelete event of. Reads every routine's attributes, so it is asked once per engine.
pub(crate) fn tables_with_delete_subscribers(program: &al_ir::Program) -> std::collections::HashSet<String> {
    let mut tables = std::collections::HashSet::new();
    // The heads: every routine with an `EventSubscriber` attribute is among their event routines (ADR-054).
    for o in program.objects.heads() {
        let manual = al_ir::ObjectFacts::of_properties(&o.properties).manual_subscriber;
        if manual {
            continue;
        }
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
                    tables.insert(table.trim_start_matches("database::").trim_matches('"').to_string());
                }
            }
        }
    }
    tables
}
