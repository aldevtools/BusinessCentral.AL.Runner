//! The table's own `OnInsert`, `OnModify`, `OnDelete` and `OnRename` on a `TableType = CRM` table through a table connection.
//!
//! Pinned (corpus:"SES CRM Triggered Tests"): `Insert(true)`, `Modify(true)`, `Delete(true)` and `Rename` run the trigger, and a
//! field the trigger sets reads back on the variable and from the connection; `Insert(false)`, `Modify(false)` and `Delete(false)`
//! run none. `Insert(true)` with an empty Guid key also assigns one.
//!
//! The write runs only in that shape ([`Session::crm_trigger_unpinned`]): the statement form with one argument, on a Record variable that
//! belongs to the default connection, of a new key (Insert, Rename) and a stored row (Modify, Delete, Rename), a Rename in a TryFunction
//! whose result is used and the others outside of one. The cells read no more than that, so while the trigger runs these refuse:
//!
//! - xRec ([`XREC_OF_CRM_TRIGGER`]), also the one a Validate of the record hands its triggers (`nested_validate_xrec`);
//! - the key when BC assigns it (Insert with an empty Guid) or changes it (Rename), and the SystemId an Insert gives;
//! - the rows of CRM tables: whether they show the write already is not pinned.
//!
//! A trigger that raises, that writes the key or a system field, or that changes the default connection refuses when it ends.
//! Then the setup of the database events is asked, as for an ordinary table; a subscriber that raises or turns the event on refuses.
//! Entry points: [`Session::crm_trigger_unpinned`], [`Session::run_crm_write_trigger`].

use crate::Session;
use crate::globaltriggers::GlobalOp;
use crate::records::Rec;
use crate::records::appended_key::CRM_TRIGGER_KEY;
use crate::state::WriteOfAl;
use al_builtins::native::{Signal, unsupported};
use al_builtins::record_op::RecordOp;
use al_builtins::value::Value;
use al_data::{Store, TableDef};

/// The `RecordState::unpinned_buffer` reason of xRec in a write trigger of a CRM table.
pub(crate) const XREC_OF_CRM_TRIGGER: &str =
    "xRec in a trigger of a TableType = CRM table: the corpus does not measure what it holds";

/// Why the SystemId refuses while OnInsert runs.
const CRM_TRIGGER_SYSTEM_ID: &str =
    "the SystemId in OnInsert of a TableType = CRM table: the corpus does not measure what it holds";

/// The field id of SystemId.
const SYSTEM_ID: u32 = 2_000_000_000;

/// Whether `v` is the null Guid.
pub(super) fn is_null_guid(v: &Value) -> bool {
    matches!(v, Value::Guid(g) if *g == [0; 16])
}

impl Session {
    /// Why the table's own trigger of the write `method(args)` on `rec` is not pinned, or `None` in the pinned shape (module doc).
    pub(super) fn crm_trigger_unpinned(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        method: RecordOp,
        args: &[Value],
    ) -> Result<Option<&'static str>, Signal> {
        let statement = match method {
            RecordOp::Insert => self.tx.write_of_al == Some(WriteOfAl::Insert),
            RecordOp::Modify => self.tx.write_of_al == Some(WriteOfAl::Modify),
            RecordOp::Delete => self.tx.write_of_al == Some(WriteOfAl::Delete),
            RecordOp::Rename => self.tx.rename_from_al && !self.through_recordref,
            _ => false,
        };
        if !statement {
            return Ok(Some(
                "whether the table's triggers run is pinned only for Insert, Modify, Delete and Rename on a Record variable",
            ));
        }
        if args.len() != 1 || self.ret_used {
            return Ok(Some(
                "whether the table's triggers run is pinned only for the statement form with one argument",
            ));
        }
        // Crm_Rename_OnRename renames in a TryFunction whose result is used; the other cells write outside of one.
        let measured_caller = match method {
            RecordOp::Rename => self.in_own_used_try(),
            _ => !self.used_try_in_this_world(),
        };
        if !measured_caller {
            return Ok(Some(
                "whether the table's triggers run is pinned only for Rename in a TryFunction whose result is used and for the other writes outside of one",
            ));
        }
        if self.crm_registration_of(rec) != self.crm_default_id() {
            return Ok(Some(
                "whether the table's triggers run on a record of a connection that is not the default is not pinned",
            ));
        }
        let cx = self.cx_for(rec, t)?;
        let pk = t.primary_key(&rec.borrow().fields);
        let store = self.store_for(rec)?;
        let stored = |key: &[Value]| match store.get(&cx, t, key) {
            Ok(row) => Ok(row.is_some()),
            Err(e) => Err(Signal::unsupported(format!("{e}"))),
        };
        // The key the write gives the row is new, and every write but an Insert has a stored row.
        if method != RecordOp::Insert && !stored(&pk)? {
            return Ok(Some(
                "whether the table's triggers run before a missing row fails is not pinned",
            ));
        }
        let taken = match method {
            RecordOp::Insert => stored(&pk)?,
            RecordOp::Rename => !matches!(args, [Value::Guid(_)]) || stored(args)?,
            _ => false,
        };
        Ok(taken.then_some("whether the table's triggers run for a key that is stored already is not pinned"))
    }

    /// Whether `routine` of `object`, called on `rec`, is a write trigger of a CRM table that runs through its connection.
    pub(crate) fn is_crm_write_trigger(&self, object: usize, routine: usize, rec: &Rec) -> bool {
        super::is_stored_crm(rec) && {
            let r = &self.engine.program.objects[object].routines[routine];
            r.is_trigger
                && r.field.is_none()
                && ["OnInsert", "OnModify", "OnDelete", "OnRename"]
                    .iter()
                    .any(|n| r.name.eq_ignore_ascii_case(n))
        }
    }

    /// Runs such a trigger; what the corpus does not measure refuses (module doc).
    pub(crate) fn run_crm_write_trigger(&mut self, object: usize, routine: usize, rec: &Rec) -> Result<(), Signal> {
        let engine = self.engine.clone();
        let name = &engine.program.objects[object].routines[routine].name;
        let t = self.table(rec)?;
        let (insert, rename) = (
            name.eq_ignore_ascii_case("OnInsert"),
            name.eq_ignore_ascii_case("OnRename"),
        );
        let before = rec.borrow().fields.to_vec();
        let mut hidden: Vec<(usize, &str)> = Vec::new();
        for &i in &t.keys[0] {
            if rename || (insert && is_null_guid(&before[i])) {
                hidden.push((i, CRM_TRIGGER_KEY));
                self.appended_key_marked = true;
            }
        }
        if insert && let Some(i) = t.fields.iter().position(|f| f.id == SYSTEM_ID) {
            hidden.push((i, CRM_TRIGGER_SYSTEM_ID));
        }
        for &(i, why) in &hidden {
            rec.borrow_mut().fields[i] = Value::Unknown(why.into());
        }
        let xrec = Self::xrec_handle(rec, self.initial_fields(t.object as usize).to_vec());
        xrec.borrow_mut().unpinned_buffer = Some(XREC_OF_CRM_TRIGGER);
        let default = self.crm_default_id();

        self.crm_stores.trigger_runs = true;
        self.ext_xrec_triggers += 1;
        let ran = self.call_on_record(object, routine, rec.clone(), Some(&xrec), Vec::new());
        self.ext_xrec_triggers -= 1;
        self.crm_stores.trigger_runs = false;

        let refuse = |why: &str| {
            unsupported(format!(
                "{name} of the TableType = CRM table {}: {why} is not pinned",
                t.name
            ))
        };
        match ran {
            Err(Signal::Error(_)) => return refuse("a trigger that raises an error"),
            Err(other) => return Err(other),
            Ok(_) => {}
        }
        // The setup of the database events is asked after the table's own trigger, where an ordinary table asks it (`global_trigger`); no
        // CRM cell reads that order (docs/probes-needed.md, last section).
        let op = match name.to_ascii_lowercase().as_str() {
            "oninsert" => GlobalOp::Insert,
            "onmodify" => GlobalOp::Modify,
            "ondelete" => GlobalOp::Delete,
            _ => GlobalOp::Rename,
        };
        match self.global_enabled(&t, op) {
            Err(Signal::Error(_)) => {
                return refuse("a subscriber that raises an error when the database events are set up");
            }
            Err(other) => return Err(other),
            Ok(true) => return refuse("whether the database trigger runs"),
            Ok(false) => {}
        }
        if self.crm_default_id() != default {
            return refuse("a trigger that changes the default table connection");
        }
        for &(i, why) in &hidden {
            if !matches!(&rec.borrow().fields[i], Value::Unknown(w) if **w == *why) {
                return refuse("a trigger that writes the key or a system field");
            }
            // Insert gives an empty key its Guid below the trigger (Crm_InsertTrue_EmptyGuid_RunsOnInsert reads only that it has one).
            let value = match insert && why == CRM_TRIGGER_KEY {
                true => Value::Guid(self.fresh_system_id()),
                false => before[i].clone(),
            };
            rec.borrow_mut().fields[i] = value;
        }
        let kept = |i: usize| hidden.iter().any(|h| h.0 == i) || before[i].identical(&rec.borrow().fields[i]);
        let system = (0..t.fields.len()).filter(|&i| t.fields[i].id >= SYSTEM_ID);
        if !t.keys[0].iter().copied().chain(system).all(kept) {
            return refuse("a trigger that writes the key or a system field");
        }
        // After the trigger and the setup: a Commit in them does not commit this write.
        self.crm_note_write(rec);
        Ok(())
    }
}
