//! The values of SingleInstance globals as text that compares across sessions ([`Session::state_lines`], al-testrun
//! `login_replay.rs`, al-runner issue 8211). Every kind of value has a rule here: an exact form, or a reason why it has
//! none. A value with no form gives `Err` with why and its path (ids, indexes and type names only, never a value);
//! [`Session::state_lines`] then names it as opaque, never as equal.
//!
//! Exact means: two equal texts hold the same. No element is sampled, cut or hashed; runs of equal elements are written
//! once. What two places share is kept: a codeunit instance has a number by first sight; any other handle (a record, a
//! library value, a List, a Dictionary, a query, a JSON or XML node, a header list) held by more than one owner
//! (`Rc::strong_count` > 1) has a number by first sight too, and its content is written once as `shared <n> <content>`. A
//! handle with one owner cannot be shared, so it is written in place.
//!
//! The one owner of how a value reads in `Session::state_lines` (`Render`): every `Value` variant and every
//! `LibraryValue` variant has a rule (a match with no wildcard, so a new variant has to get one): an exact form, or
//! `Err` with why it has none and its path (ids, indexes and type names only). Exact forms: a codeunit instance by a
//! number by first sight, its globals once; an array and a List element by element with runs of equal elements once (a
//! List with its change count); a Dictionary entry by entry as stored; a Record and a RecordRef by one rule (`record`):
//! a temporary table by its number by first sight (its rows once), a real one by its id, and everything the variable
//! carries (view, position, buffer, marks, load state, company, its table globals' instances; every stamp of a session
//! counter it holds, its own read, row origin, held version and probed source, as its relation to the same counter now,
//! never as the number, which counts what the session did before: the runtime reads such a stamp only against that
//! counter, runner issue 10224); a FieldRef and a KeyRef by their record buffer and index; a RecordRef not open or closed as
//! that; JSON and XML nodes by their tree (a node reached from a variable with the node it hangs in); HTTP messages,
//! content and headers, ErrorInfo, FilterPageBuilder and a query by their state with the values and handles they hold
//! by these rules; text, TextBuilder, Version, Notification, ModuleInfo and the other plain library states by value;
//! plain values by `single_track::fp`, and a DotNet object the runtime serves itself the same way but numbered as a
//! handle (its state can change). Any handle more than one owner holds is numbered by first sight and written once
//! (`shared <n>`). No form: a .NET object of the process, a SQL counter value, a placeholder output's size, a test page
//! or control, SecretText, HttpClient, File, an open InStream or OutStream, a CRM record, a temporary record whose rows
//! are not measured. Entry points: `Render::new`, `Render::value`, `content`.
//! The second mode, what a SingleInstance codeunit holds at two moments of one session, is in `state_render/held.rs`.

use crate::Session;
use al_builtins::library_kind::LibraryKind;
use al_builtins::value::{Instance, LibraryValue, RecordState, TableGlobals, Value};
use std::cell::RefCell;
use std::rc::Rc;

/// How deep values may nest in one another (instances, arrays, lists, dictionaries, records, nodes).
const DEEPEST: u8 = 8;

pub(crate) mod held;

type Out = Result<String, String>;
type Handle = Rc<RefCell<LibraryValue>>;

/// The content of a value as the debug format writes it: the one place the state lines use it. The text is compared
/// across sessions and shown only in the check's report line (`ALRUNNER_LOGIN_REPLAY_CHECK`).
pub(crate) fn content(x: &dyn std::fmt::Debug) -> String {
    format!("{x:?}")
}

/// The record state the state comparisons compare: a clone without what is not the record's content, the temporary
/// table's id (`temp_tables` numbers it), the record methods the variable ran (al-builtins `MethodTrail`) and the source of
/// its row (`RowSource`, the runtime's own bookkeeping for the hand-on of a Validate, not AL-visible state).
pub(crate) fn compared(r: &RecordState) -> RecordState {
    let mut view = r.clone();
    view.temp_id = None;
    view.methods = Default::default();
    view.row_source = Default::default();
    view
}

/// How far session counter `now` moved since a stamp took it as `then` (negative: the stamp is of a later value, which
/// no reader expects, written as it is).
fn since(now: u64, then: u64) -> i128 {
    i128::from(now) - i128::from(then)
}

/// The renderer of one [`Session::state_lines`] call: what it numbered, and the lines it wrote for them.
pub(crate) struct Render<'a> {
    session: &'a Session,
    /// The temporary tables seen, by id: records that share one (`Copy(x, true)`, `RecordRef.GetTable`) name one table.
    temp_tables: Vec<u64>,
    /// The codeunit instances seen, by address (never written out): two globals that hold one instance name one number,
    /// two instances two; a cycle ends at an instance already numbered.
    instances: Vec<usize>,
    /// The handles with more than one owner seen, by address (never written out), numbered as `instances` are.
    handles: Vec<usize>,
    /// What a numbered table, instance or handle holds, one line each, written once.
    pub(crate) lines: Vec<String>,
    /// Per temporary table seen (by number) and stored SystemRowVersion of a row in it, the row's place in the table
    /// (`version_of`).
    rows_by_version: std::collections::HashMap<(usize, i64), usize>,
    /// Set in the mode that compares two moments of one session (`held.rs`).
    held: Option<held::Held<'a>>,
}

impl<'a> Render<'a> {
    pub(crate) fn new(session: &'a Session) -> Render<'a> {
        Render {
            session,
            temp_tables: Vec::new(),
            instances: Vec::new(),
            handles: Vec::new(),
            lines: Vec::new(),
            rows_by_version: Default::default(),
            held: None,
        }
    }

    /// `v` as text. Every variant is named, so a new one is a compile error here and has to get a rule.
    pub(crate) fn value(&mut self, v: &Value, depth: u8) -> Out {
        if let (true, Value::Blob(b)) = (self.held.is_some(), v) {
            let owners = std::sync::Arc::strong_count(b);
            let pin = Box::new(std::sync::Arc::downgrade(b));
            self.held_in_place(std::sync::Arc::as_ptr(b) as usize, owners, pin)?;
        }
        match v {
            Value::Codeunit(rc) => self.instance(rc, depth),
            Value::Array(a) if self.held.is_some() => self.shared(a, depth, Self::array),
            Value::Array(a) => self.array(a, depth),
            Value::List(l) => self.shared(l, depth, Self::list),
            Value::Dictionary(d) => self.shared(d, depth, Self::dictionary),
            Value::Record(r) => self.record_handle(r, depth).map(|t| format!("Record {t}")),
            Value::Library(kind, cell) => {
                let kind = kind.clone();
                self.shared(cell, depth, move |s, cell, depth| s.library(&kind, cell, depth))
            }
            Value::Query(q) => self.shared(q, depth, Self::query),
            Value::TextConst(..) | Value::CaptionedOption(_) => Ok(content(v)),
            // The session's own notes of a start value are the only other handles of a page nobody opened.
            Value::TestPage(page)
                if self.held.is_some()
                    && crate::pages::state::never_opened_with(page, 1, self.session.start_notes(v)).is_some() =>
            {
                Ok("page never opened".into())
            }
            Value::TestPage(_) => Err("TestPage (a page the test client drives: it lives in its own session)".into()),
            Value::TestControl(_) => Err("TestControl (a control of a page the test client drives)".into()),
            Value::SqlCount(_) => Err("SQL counter value (its number counts the reads of its own session)".into()),
            Value::PlaceholderSize(..) => {
                Err("byte size of a placeholder report output (it answers only in the session that wrote it)".into())
            }
            // Numbered when shared: an object the runtime serves itself holds a state that can change.
            Value::DotNet(d) => self.shared(d, depth, |s, d, _| {
                use al_builtins::value::DotNetKind;
                if let (true, DotNetKind::Internal { type_name, state }) = (s.held.is_some(), &d.kind) {
                    let state = state.try_borrow().map_err(|_| "DotNet object (in use)")?;
                    return s.runs(&state, type_name, 0);
                }
                match crate::single_track::fp(&Value::DotNet(d.clone()), &s.session.engine) {
                    crate::single_track::Fp::Val(bytes) => Ok(content(&bytes)),
                    crate::single_track::Fp::Opaque(_) => {
                        Err("DotNet object (an object of the .NET process: a handle of its session)".into())
                    }
                }
            }),
            Value::Null
            | Value::Boolean(_)
            | Value::Integer(_)
            | Value::BigInteger(_)
            | Value::Decimal(_)
            | Value::Byte(_)
            | Value::Char(_)
            | Value::Text(_)
            | Value::Code(_)
            | Value::Date(..)
            | Value::Time(_)
            | Value::DateTime(_)
            | Value::Duration(_)
            | Value::Guid(_)
            | Value::DateFormula(_)
            | Value::Option(..)
            | Value::Enum(..)
            | Value::Blob(_)
            | Value::Unknown(_) => match crate::single_track::fp(v, &self.session.engine) {
                crate::single_track::Fp::Val(bytes) => Ok(content(&bytes)),
                crate::single_track::Fp::Opaque(what) => Err(what.to_string()),
            },
        }
    }

    /// A handle: written in place by `render` when it has one strong owner; else `shared <n>`, and once `shared <n>
    /// <content>`.
    fn shared<T: 'static>(
        &mut self,
        handle: &Rc<T>,
        depth: u8,
        render: impl FnOnce(&mut Self, &Rc<T>, u8) -> Out + 'a,
    ) -> Out {
        if self.held.is_some() {
            return self.held_handle(handle, held::Reach::Place, |s, handle| render(s, handle, 0));
        }
        if Rc::strong_count(handle) <= 1 {
            return render(self, handle, depth);
        }
        let address = Rc::as_ptr(handle) as usize;
        if let Some(n) = self.handles.iter().position(|a| *a == address) {
            return Ok(format!("shared {n}"));
        }
        self.handles.push(address);
        let n = self.handles.len() - 1;
        let text = render(self, handle, depth)?;
        self.lines.push(format!("shared {n} {text}"));
        Ok(format!("shared {n}"))
    }

    /// Elements as runs: `[<i>]: <element>`, and a run of equal elements once as `[a..b]: <element>`. `Err`: the first
    /// element with no comparable form (`<what>, element [<i>]: ...`).
    fn runs(&mut self, items: &[Value], what: &str, depth: u8) -> Out {
        let mut runs: Vec<(usize, usize, String)> = Vec::new();
        for (i, e) in items.iter().enumerate() {
            let text = (self.value(e, depth + 1)).map_err(|why| format!("{what}, element [{i}]: {why}"))?;
            match runs.last_mut() {
                Some((_, last, same)) if *same == text => *last = i,
                _ => runs.push((i, i, text)),
            }
        }
        let runs: Vec<String> = (runs.into_iter())
            .map(|(first, last, text)| match first == last {
                true => format!("[{first}]: {text}"),
                false => format!("[{first}..{last}]: {text}"),
            })
            .collect();
        Ok(format!("{what} [{}]", runs.join(", ")))
    }

    /// An array: `array of <n> elements [...]`, element by element ([`Render::runs`]; on a real app an instance a login
    /// leaves holds one).
    fn array(&mut self, a: &Rc<RefCell<Vec<Value>>>, depth: u8) -> Out {
        let Ok(a) = a.try_borrow() else {
            return Err("array (in use)".into());
        };
        let what = format!("array of {} elements", a.len());
        if depth > DEEPEST {
            return Err(format!("{what}: nested more than {DEEPEST} deep"));
        }
        self.runs(&a, &what, depth)
    }

    /// A List: element by element as an array, with its change count and whether it is read-only.
    fn list(&mut self, l: &Rc<RefCell<al_builtins::value::ListVec>>, depth: u8) -> Out {
        let Ok(l) = l.try_borrow() else {
            return Err("List (in use)".into());
        };
        let what = format!("List of {} elements", l.len());
        if depth > DEEPEST {
            return Err(format!("{what}: nested more than {DEEPEST} deep"));
        }
        let items = self.runs(&l, &what, depth)?;
        Ok(match self.held.is_some() {
            true => format!("{items} read-only {}", l.read_only),
            false => format!("{items} version {} read-only {}", l.version, l.read_only),
        })
    }

    /// A Dictionary: its entries in the order they are stored (removed entries included: they decide where the next
    /// one goes), key and value by these rules.
    fn dictionary(&mut self, d: &Rc<RefCell<Vec<(Value, Value)>>>, depth: u8) -> Out {
        let Ok(d) = d.try_borrow() else {
            return Err("Dictionary (in use)".into());
        };
        let what = format!("Dictionary of {} entries", d.len());
        if depth > DEEPEST {
            return Err(format!("{what}: nested more than {DEEPEST} deep"));
        }
        let mut entries = Vec::with_capacity(d.len());
        for (i, (k, v)) in d.iter().enumerate() {
            let at = |why: String| format!("{what}, entry [{i}]: {why}");
            let k = self.value(k, depth + 1).map_err(at)?;
            let v = self.value(v, depth + 1).map_err(at)?;
            entries.push(format!("{k} => {v}"));
        }
        Ok(format!("{what} [{}]", entries.join(", ")))
    }

    /// A codeunit instance: `instance <n>`, and once `instance <n> <kind> <id> globals [...]` with every other field of the
    /// instance (whether it was initialized, the Execute check's `born`, the report rerun mark, whether a session watches it,
    /// an xmlport's separators, the instance it extends and its extensions' instances by number). `Err`: why it has no
    /// comparable form, with the path to the value that has none (`instance of codeunit <id> global <k>: ...`), or that
    /// what it holds is not measured (`Instance::unmeasured`).
    fn instance(&mut self, rc: &Rc<RefCell<Instance>>, depth: u8) -> Out {
        if self.held.is_some() {
            return self.held_instance(rc, held::Reach::Place);
        }
        let address = Rc::as_ptr(rc) as usize;
        if let Some(n) = self.instances.iter().position(|a| *a == address) {
            return Ok(format!("instance {n}"));
        }
        let Ok(inst) = rc.try_borrow() else {
            return Err("Codeunit instance (in use)".into());
        };
        let object = &self.session.engine.program.objects[inst.object as usize];
        let (kind, id) = (content(&object.kind).to_lowercase(), object.id.unwrap_or(0));
        if depth > DEEPEST {
            return Err(format!(
                "instance of {kind} {id}: nested more than {DEEPEST} instances deep"
            ));
        }
        self.instances.push(address);
        let n = self.instances.len() - 1;
        let text = self.instance_content(&inst, depth)?;
        self.lines.push(format!("instance {n} {text}"));
        Ok(format!("instance {n}"))
    }

    /// What `instance <n>` is followed by ([`Render::instance`]).
    fn instance_content(&mut self, inst: &Instance, depth: u8) -> Out {
        let object = &self.session.engine.program.objects[inst.object as usize];
        let (kind, id) = (content(&object.kind).to_lowercase(), object.id.unwrap_or(0));
        let Instance {
            object: _,
            globals,
            initialized,
            rerun,
            base,
            exts,
            xp_text,
            born,
            single,
            unmeasured,
            // Counts the instance as live while it exists (`instance_cycles`): no state of the instance.
            live: _,
        } = inst;
        if unmeasured.is_some() {
            return Err(format!("instance of {kind} {id}: what it holds is not measured"));
        }
        let globals = (globals.iter().enumerate())
            .map(|(k, g)| {
                (self.value(g, depth + 1)).map_err(|why| format!("instance of {kind} {id} global {k}: {why}"))
            })
            .collect::<Result<Vec<String>, String>>()?;
        let base = match base.as_ref().and_then(std::rc::Weak::upgrade) {
            Some(b) if self.held.is_some() => self.held_instance(&b, held::Reach::Upgraded)?,
            Some(b) => self.instance(&b, depth + 1)?,
            None => "none".into(),
        };
        let mut extensions = Vec::with_capacity(exts.len());
        for (object, ext) in exts {
            let ext_id = self.session.engine.program.objects[*object as usize].id.unwrap_or(0);
            extensions.push(format!("{ext_id}: {}", self.instance(ext, depth + 1)?));
        }
        Ok(format!(
            "{kind} {id} globals [{}] initialized {initialized} rerun {rerun} born restricted {} single \
             {single} xmlport separators {} base {base} extensions [{}]",
            globals.join(", "),
            born.0,
            content(xp_text),
            extensions.join(", ")
        ))
    }

    /// A record buffer behind a Record, RecordRef, FieldRef or KeyRef, numbered when several hold it.
    fn record_handle(&mut self, r: &Rc<RefCell<RecordState>>, depth: u8) -> Out {
        self.shared(r, depth, Self::record)
    }

    /// What a record buffer carries, the one rule for a Record and a RecordRef: its table (a temporary one by its number
    /// in `temp_tables`, its rows written once; a real one by the table's id), and everything the variable carries (view:
    /// filters of every group, key, sort order; position, buffer, marks, load state, company), with the instances of
    /// its table's globals by number. Base Application's "Acc. Sched. KPI Event Handler" and "Change Log Management" hold
    /// temporary records after the login on BC 28.5.
    fn record(&mut self, r: &Rc<RefCell<RecordState>>, depth: u8) -> Out {
        let Ok(r) = r.try_borrow() else {
            return Err("Record (in use)".into());
        };
        if r.crm {
            return Err("Record of a CRM table (its rows live in the table connection)".into());
        }
        if depth > DEEPEST {
            return Err(format!("Record: nested more than {DEEPEST} deep"));
        }
        let mut temp = None;
        let table = match (&r.temp_id, r.temporary) {
            (Some(t), true) if !t.rows_watched() => {
                let n = match self.held.is_some() {
                    true => self.held_temp(t.id(), t.sharers())?,
                    false => temp.insert(self.temp_table(t.id())).to_string(),
                };
                match t.variant_content() {
                    al_builtins::value::VariantContent::Shared => format!("temp table {n}"),
                    al_builtins::value::VariantContent::Assigned => format!("temp table {n} of an assigned Variant"),
                    al_builtins::value::VariantContent::Unmeasured => {
                        format!("temp table {n} of an unmeasured Variant")
                    }
                }
            }
            (Some(_), true) => return Err("temporary Record whose rows rest on an assumption".into()),
            (None, false) => format!(
                "table {}",
                self.session.engine.program.objects[r.table as usize].id.unwrap_or(0)
            ),
            _ => return Err("Record whose temporary flag and table disagree".into()),
        };
        if self.held.is_some() {
            // The view writes a Blob field in place; the count of its owners is read before the view adds one.
            for blob in r.fields.iter().filter(|v| matches!(v, Value::Blob(_))) {
                self.value(blob, depth)?;
            }
        }
        // The view leaves out what a clone does not copy (the table globals, rendered below, the own read and the probed
        // source) and the stamps of the session's counters, written below as their relation to the counters now.
        let mut view = compared(&r);
        view.row_origin = None;
        view.version_entry = Default::default();
        // The IsDirty base is the record's own; a clone blanks it (`DirtyBase`'s `Clone`).
        view.is_dirty_base = r.is_dirty_base.copy();
        let mut text = format!("{table}: {}", content(&view));
        if self.held.is_none() {
            let origin = r.row_origin.as_ref().map(|o| self.origin(o, temp));
            text.push_str(&format!(
                " origin version {} held version {} own read {} probed {}",
                origin.unwrap_or_else(|| "none".into()),
                self.held_version(&r, temp),
                self.own_read(&r, temp),
                crate::blob_transfer::probed_reading(&r, self.session.commits)
            ));
        }
        text.push_str(&self.table_globals(&r.globals, depth)?);
        Ok(text)
    }

    /// The instances of a record's table globals, and of its xRec's, by number: nothing for a set nothing was called on.
    pub(crate) fn table_globals(&mut self, globals: &TableGlobals, depth: u8) -> Out {
        if self.held.is_some() {
            return self.held_table_globals(globals);
        }
        let mut text = String::new();
        for (what, set) in [
            ("globals", globals.instances()),
            ("xRec globals", globals.xrec_instances()),
        ] {
            if set.is_empty() {
                continue;
            }
            let mut held = Vec::with_capacity(set.len());
            for (object, inst) in &set {
                let id = self.session.engine.program.objects[*object as usize].id.unwrap_or(0);
                held.push(format!("{id}: {}", self.instance(inst, depth + 1)?));
            }
            text.push_str(&format!(" {what} [{}]", held.join(", ")));
        }
        Ok(text)
    }

    /// A record's own Insert and Get (`RecordState::own_read`). Its counts are of the session and the record's store, and
    /// al-vm `assigned_audit.rs` reads them only as equal to the counts at a later write: written as whether they equal
    /// the counts now (the counts only grow), not as numbers, which count from what the session and the store did before.
    fn own_read(&self, r: &RecordState, temp: Option<usize>) -> String {
        let Some(m) = &r.own_read.0 else {
            return "none".into();
        };
        let store = match &r.temp_id {
            Some(t) => self.session.temps.get(&t.id()).map_or(0, |s| s.change_counter()),
            None => self.session.store.change_counter(),
        };
        // `OwnReadAt::statement` counts only for a local variable, which no state holds.
        let current = m.commits == self.session.commits && m.store_changes == store;
        let version = m.version.map(|v| self.version_of(temp, v));
        let facts = (m.got, m.cleared, &m.system_id, version, current);
        format!("(got, cleared, SystemId, version, current) {}", content(&facts))
    }

    /// Where a buffer's row version came from (`RecordState::row_origin`): its version by `version_of`, the commit count
    /// then as the Commits since (the stale-buffer rules read it only as equal to the count now or one less,
    /// `stale_buffer_origin.rs`, `locking_reads.rs`), the write log position by `log_mark`, the rest as it is.
    fn origin(&self, o: &al_builtins::value::RowOrigin, temp: Option<usize>) -> String {
        let al_builtins::value::RowOrigin {
            own_write,
            version,
            commits,
            read_in_write_tx,
            lock_only,
            own_modified,
            from_find,
            read_by,
            read_at,
        } = *o;
        let facts = (
            own_write,
            since(self.session.commits, commits),
            read_in_write_tx,
            lock_only,
            own_modified,
            from_find,
            read_by,
            read_at.map(|m| self.log_mark(m)),
        );
        format!("{} {}", self.version_of(temp, version), content(&facts))
    }

    /// A position in the open transaction's write log (`WriteLogMark`): the runtime reads it only through
    /// `TxState::writes_since`, as no position once a transaction ended since, else the writes after it. Written as that:
    /// "ended", "nothing since" when no write followed, else the position and the log's length (the writes after it are
    /// the open transaction's, not the record's).
    fn log_mark(&self, m: al_builtins::value::WriteLogMark) -> String {
        let (ended, len) = m.parts();
        let tx = &self.session.tx;
        match (ended == tx.ended, len == tx.open.writes.len()) {
            (false, _) => "ended".into(),
            (true, true) => "nothing since".into(),
            (true, false) => format!("at {len} of {} ended {ended}", tx.open.writes.len()),
        }
    }

    /// The row version a buffer holds for the failed-Insert Modify and the xRec of a nested Validate
    /// (`RecordState::version_entry`, read by `version_entry.rs` and `nested_validate.rs`). Every counter the source
    /// stamped is read only against the same counter now (equal, one more, a difference of two such stamps): written as
    /// the distance to the counter now. The write log position is read only while no Commit and no rollback ran since:
    /// "ended" after one, else "nothing since" or the position and the log's length.
    fn held_version(&self, r: &RecordState, temp: Option<usize>) -> String {
        let Some(h) = &r.version_entry.0 else {
            return "none".into();
        };
        let al_builtins::value::HeldVersion {
            source,
            via,
            failed_inserts,
            failed_insert_hook,
            failed_insert_before_copy,
            deleted,
            fields_replaced,
            carried_from,
        } = h;
        let al_builtins::value::VersionSource {
            version,
            key,
            how,
            table_written,
            company,
            tests,
            commits,
            rollbacks,
            writes,
            log,
        } = &**source;
        let s = self.session;
        let counts = &s.tx.write_counts;
        let [all, unmeasured, of_table] = counts.now(r.table, company);
        let open = s.tx.open.writes.len();
        let log = match (s.commits == *commits && s.rollbacks == *rollbacks, *log == open) {
            (false, _) => "ended".to_string(),
            (true, true) => "nothing since".to_string(),
            (true, false) => format!("at {log} of {open} commits {commits} rollbacks {rollbacks}"),
        };
        let stamped = (
            since(u64::from(s.pages.test_methods_started), u64::from(*tests)),
            since(s.commits, *commits),
            since(s.rollbacks, *rollbacks),
            [
                since(all, writes[0]),
                since(unmeasured, writes[1]),
                since(of_table, writes[2]),
                since(counts.at_commit, writes[0]),
            ],
            log,
        );
        let held = (
            via,
            failed_inserts,
            failed_insert_hook,
            failed_insert_before_copy,
            deleted,
            fields_replaced,
            carried_from,
        );
        format!(
            "{} {}",
            self.version_of(temp, *version),
            content(&((key, how, table_written, company), stamped, held)),
        )
    }

    /// The number of temporary table `id`; on first sight its rows are written (`MemStore::export_current`).
    fn temp_table(&mut self, id: u64) -> usize {
        if let Some(n) = self.temp_tables.iter().position(|t| *t == id) {
            return n;
        }
        self.temp_tables.push(id);
        let n = self.temp_tables.len() - 1;
        let rows = self.session.temps.get(&id).map(|s| s.export_current());
        let mut k = 0;
        for t in rows.unwrap_or_default() {
            let pos = self.row_version_pos(t.object);
            for (_, row) in &t.rows {
                if let Some(Value::BigInteger(v)) = pos.and_then(|p| row.get(p)) {
                    self.rows_by_version.insert((n, *v), k);
                }
                k += 1;
                self.lines.push(format!(
                    "temp table {n} row {}|{}|{}",
                    t.company,
                    t.object,
                    content(row)
                ));
            }
        }
        n
    }

    /// The place of SystemRowVersion among the fields of table `table` (object index).
    fn row_version_pos(&self, table: u32) -> Option<usize> {
        let def = self
            .session
            .engine
            .tables
            .get(table as usize)
            .and_then(|d| d.as_deref());
        def.and_then(|d| {
            d.fields
                .iter()
                .position(|f| f.id == crate::hostvalues::SYSTEM_ROW_VERSION)
        })
    }

    /// A row version a buffer of temporary table `temp` (by number) holds as its origin, held version or own read. The
    /// runtime compares it only for equality, with row versions of the same store or the buffer's own SystemRowVersion
    /// (`stale_rule.rs`, `assigned_audit.rs`, `stale_own_modify.rs`), and AL code never reads it: written as the row of
    /// that table that stores it (its place among the rows written, `temp table <n> row` lines), which does not depend
    /// on how many writes the session made before. Two equal texts still hold equal numbers, as the row's line writes
    /// its stored number. The number where no row of the table stores it, or the buffer is of a real table.
    fn version_of(&self, temp: Option<usize>, v: i64) -> String {
        match temp.and_then(|n| self.rows_by_version.get(&(n, v)).map(|k| (n, k))) {
            Some((n, k)) => format!("row {k} of temp table {n}"),
            None => v.to_string(),
        }
    }

    /// A query variable: its filters, cap, result set and cursor, and the instance of its code by number.
    fn query(&mut self, q: &Rc<RefCell<al_builtins::value::QueryState>>, depth: u8) -> Out {
        let Ok(q) = q.try_borrow() else {
            return Err("Query (in use)".into());
        };
        let mut view = q.clone();
        view.instance = None;
        let instance = match &q.instance {
            Some(i) => self.instance(i, depth + 1)?,
            None => "none".into(),
        };
        Ok(format!("Query {} instance {instance}", content(&view)))
    }
}

impl<'a> Render<'a> {
    /// A library value (`Value::Library`) by what its cell holds. Every variant is named, so a new one is a compile error
    /// here and has to get a rule.
    fn library(&mut self, kind: &LibraryKind, cell: &Handle, depth: u8) -> Out {
        use LibraryValue as L;
        let Ok(lv) = cell.try_borrow() else {
            return Err(format!("{kind} (in use)"));
        };
        match &*lv {
            L::Empty if *kind == LibraryKind::RecordRef => Ok("RecordRef (not open)".into()),
            // An empty XmlNode's mark is kept by the cell in a side table (al-builtins xml/emptied.rs).
            L::Empty => Ok(match al_builtins::xml::emptied_of(cell) {
                Some(how) => format!("{kind} (empty) {}", content(&how)),
                None => format!("{kind} (empty)"),
            }),
            L::ClosedRecordRef(by) => Ok(format!("RecordRef (closed) {}", content(by))),
            L::Text(_) if *kind == LibraryKind::SecretText => Err("SecretText (its text is never written out)".into()),
            L::ClearedStream
            | L::XmlNodeOfUnassignedElement
            | L::EmptiedRef(_)
            | L::HandedContext
            | L::HandlerContext(_)
            | L::Text(_)
            | L::TextCap(..)
            | L::SystemTable(_)
            | L::RecordId { .. }
            | L::RecordIdNoTable(_)
            | L::WebServiceAction(_)
            | L::SessionSettings(_)
            | L::Notification(_)
            | L::ModuleInfo(_)
            | L::ModuleInfoNotFound
            | L::DataTransfer(_)
            | L::DataTransferPlan(_)
            | L::Cookie(_)
            | L::Version(_)
            | L::XmlNameTable(_)
            | L::XmlReadOptions { .. }
            | L::XmlWriteOptions { .. } => Ok(format!("{kind} {}", content(&*lv))),
            L::XmlNamespaces(scopes) => {
                let table = scopes.name_table();
                if self.held.is_some() {
                    let pin = Box::new(Rc::downgrade(table));
                    self.held_in_place(Rc::as_ptr(table) as usize, Rc::strong_count(table), pin)?;
                }
                Ok(format!("{kind} {}", content(&*lv)))
            }
            L::RecordRef(r) => self.record_handle(r, depth).map(|t| format!("RecordRef {t}")),
            L::FieldRef(r, p) => self
                .record_handle(r, depth)
                .map(|t| format!("FieldRef field {p} of {t}")),
            L::KeyFieldRef(r, p) => (self.record_handle(r, depth)).map(|t| format!("FieldRef key field {p} of {t}")),
            L::KeyRef(r, k) => self.record_handle(r, depth).map(|t| format!("KeyRef key {k} of {t}")),
            L::UserNameFieldRef { rec, no, value } => (self.record_handle(rec, depth))
                .map(|t| format!("FieldRef user name field {no} value {} of {t}", content(value))),
            L::FilterPageBuilder(f) => {
                let mut controls = Vec::with_capacity(f.controls.len());
                for c in &f.controls {
                    let id = self.session.engine.program.objects[c.table as usize].id.unwrap_or(0);
                    let record = self.record_handle(&c.record, depth + 1)?;
                    controls.push(format!("{} table {id}: {record}", content(&c.name)));
                }
                Ok(format!(
                    "FilterPageBuilder caption {} controls [{}]",
                    content(&f.caption),
                    controls.join(", ")
                ))
            }
            L::ErrorInfo(e) => {
                let mut view = e.clone();
                (view.record_id, view.system_id, view.custom_dimensions) = (None, None, None);
                let record_id = self.optional(&e.record_id, depth)?;
                let system_id = self.optional(&e.system_id, depth)?;
                let dimensions = self.optional(&e.custom_dimensions, depth)?;
                // A collected error's `Callstack` is kept by the cell in a side table (al-builtins errorinfo.rs).
                let stack = al_builtins::errorinfo::callstack_of(cell);
                Ok(format!(
                    "ErrorInfo {} record id {record_id} system id {system_id} custom dimensions {dimensions} call stack {}",
                    content(&view),
                    content(&stack)
                ))
            }
            L::Json(_) | L::Xml(_) => self.tree(kind, &lv, depth).map(|t| format!("{kind} {t}")),
            // A Json variable object (al-builtins `json/var.rs`): the node it is on, numbered when shared.
            L::JsonVar(node) => self
                .top_node(kind, node, depth)
                .map(|t| format!("{kind} variable over {t}")),
            L::XmlList(nodes, _) => {
                let mut held = Vec::with_capacity(nodes.len());
                for h in nodes {
                    held.push(self.top_node(kind, h, depth + 1)?);
                }
                Ok(format!("{kind} [{}]", held.join(", ")))
            }
            L::XmlAttrs(h) => self.top_node(kind, h, depth + 1).map(|t| format!("{kind} of {t}")),
            L::HttpHeaders(h) => self.headers(h).map(|t| format!("HttpHeaders {t}")),
            L::HttpContent(c) => {
                let mut view = c.clone();
                view.headers = al_builtins::value::new_header_list(al_builtins::value::HeaderKind::Content);
                Ok(format!(
                    "HttpContent {} headers {}",
                    content(&view),
                    self.headers(&c.headers)?
                ))
            }
            L::HttpRequest(r) => {
                let mut view = r.clone();
                view.headers = al_builtins::value::new_header_list(al_builtins::value::HeaderKind::Request);
                view.content = None;
                let body = self.optional(&r.content, depth)?;
                let headers = self.headers(&r.headers)?;
                Ok(format!(
                    "HttpRequestMessage {} content {body} headers {headers}",
                    content(&view)
                ))
            }
            L::HttpResponse(r) => {
                let mut view = r.clone();
                view.headers = al_builtins::value::new_header_list(al_builtins::value::HeaderKind::Response);
                view.content = Value::Null;
                let body = self.value(&r.content, depth + 1)?;
                let headers = self.headers(&r.headers)?;
                Ok(format!(
                    "HttpResponseMessage {} content {body} headers {headers}",
                    content(&view)
                ))
            }
            L::TestHttpRequest(r) => {
                let mut view = r.clone();
                (view.query, view.request_type) = (Value::Null, Value::Null);
                let query = self.value(&r.query, depth + 1)?;
                let request_type = self.value(&r.request_type, depth + 1)?;
                Ok(format!(
                    "TestHttpRequestMessage {} query {query} type {request_type}",
                    content(&view)
                ))
            }
            L::TestHttpResponse(r) => {
                let mut view = r.clone();
                view.headers = al_builtins::value::new_header_list(al_builtins::value::HeaderKind::Response);
                view.content = Value::Null;
                let body = self.value(&r.content, depth + 1)?;
                let headers = self.headers(&r.headers)?;
                Ok(format!(
                    "TestHttpResponseMessage {} content {body} headers {headers}",
                    content(&view)
                ))
            }
            L::HttpClient(_) => {
                Err("HttpClient (a client of the network: what it holds lies outside the session)".into())
            }
            L::File(_) => Err("File (a file of the server: its handle lies outside the session)".into()),
            L::InStream(_) => Err("InStream (an open stream: it reads a buffer it shares with its source)".into()),
            L::OutStream(..) => {
                Err("OutStream (an open stream: it writes a Blob buffer it shares with its owner)".into())
            }
        }
    }

    /// A value a library state may hold (`none` when it holds none).
    fn optional(&mut self, v: &Option<Value>, depth: u8) -> Out {
        match v {
            Some(v) => self.value(v, depth + 1),
            None => Ok("none".into()),
        }
    }

    /// A header list, which a message and every `HttpHeaders` handed out of it share.
    fn headers(&mut self, h: &al_builtins::value::HttpHeaderList) -> Out {
        self.shared(h, 0, |_, h, _| match h.try_borrow() {
            Ok(bag) => Ok(content(&*bag)),
            Err(_) => Err("HttpHeaders (in use)".into()),
        })
    }

    /// A JSON or XML node reached from outside its tree (a variable, a node list): numbered when its tree holds it too,
    /// with the node it hangs in ([`Render::tree`]).
    fn top_node(&mut self, kind: &LibraryKind, h: &Handle, depth: u8) -> Out {
        self.shared(h, depth, Self::tree_of(kind))
    }

    /// Writes a node by [`Render::tree`].
    fn tree_of(kind: &LibraryKind) -> impl FnOnce(&mut Self, &Handle, u8) -> Out + 'a {
        let kind = kind.clone();
        move |s, h, depth| match h.try_borrow() {
            Ok(lv) => s.tree(&kind, &lv, depth),
            Err(_) => Err(format!("{kind} (in use)")),
        }
    }

    /// A JSON or XML node reached from outside its tree: its content ([`Render::node`]) and, while its parent lives, `in
    /// <parent>`, the parent by the same rule up to the root (a node the parent also holds is numbered, so the parent's
    /// content names it by its number).
    fn tree(&mut self, kind: &LibraryKind, lv: &LibraryValue, depth: u8) -> Out {
        let own = self.node(kind, lv, depth)?;
        let parent = match lv {
            LibraryValue::Json(c) => c.parent.as_ref().and_then(std::rc::Weak::upgrade),
            LibraryValue::Xml(c) => c.parent.clone(),
            _ => None,
        };
        match parent {
            Some(p) if self.held.is_some() => {
                let reach = match lv {
                    LibraryValue::Json(_) => held::Reach::Upgraded,
                    _ => held::Reach::Copied,
                };
                let render = Self::tree_of(kind);
                let p = self.held_handle(&p, reach, |s, p| render(s, p, 0))?;
                Ok(format!("{own} in {p}"))
            }
            Some(p) => Ok(format!("{own} in {}", self.top_node(kind, &p, depth + 1)?)),
            None => Ok(own),
        }
    }

    /// A JSON or XML node's content: its own data, its children by [`Render::child`].
    fn node(&mut self, kind: &LibraryKind, lv: &LibraryValue, depth: u8) -> Out {
        use al_builtins::json::JsonNode;
        use al_builtins::xml::{EndTag, XData};
        if depth > DEEPEST {
            return Err(format!("{kind}: nested more than {DEEPEST} deep"));
        }
        let kids = |s: &mut Self, hs: &[Handle]| -> Out {
            let mut held = Vec::with_capacity(hs.len());
            for (i, h) in hs.iter().enumerate() {
                held.push(
                    s.child(kind, h, depth)
                        .map_err(|why| format!("{kind}, child [{i}]: {why}"))?,
                );
            }
            Ok(format!("[{}]", held.join(", ")))
        };
        match lv {
            LibraryValue::Json(c) => {
                let own = match &c.node {
                    JsonNode::Object(members) => {
                        let mut held = Vec::with_capacity(members.len());
                        for (k, h) in members {
                            let child = self
                                .child(kind, h, depth)
                                .map_err(|why| format!("{kind}, member: {why}"))?;
                            held.push(format!("{}: {child}", content(k)));
                        }
                        format!("object {{{}}}", held.join(", "))
                    }
                    JsonNode::Array(items) => format!("array {}", kids(self, items)?),
                    JsonNode::Scalar(v) => format!("value {}", content(v)),
                };
                Ok(format!("{own} unpinned {}", content(&c.unpinned)))
            }
            LibraryValue::Xml(c) => match &c.data {
                XData::Document { decl, children } => {
                    let decl = match decl {
                        Some(h) => self.child(kind, h, depth)?,
                        None => "none".into(),
                    };
                    Ok(format!(
                        "document declaration {decl} children {}",
                        kids(self, children)?
                    ))
                }
                XData::Element {
                    prefix,
                    local,
                    ns,
                    attrs,
                    children,
                    end_tag,
                } => Ok(format!(
                    "element {} attributes {} children {} end tag {}",
                    content(&(prefix, local, ns)),
                    kids(self, attrs)?,
                    kids(self, children)?,
                    match end_tag {
                        EndTag::No => "No",
                        EndTag::Parsed => "Parsed",
                        EndTag::Given => "Given",
                    }
                )),
                other => Ok(content(other)),
            },
            _ => Err(format!("{kind} (not a node)")),
        }
    }

    /// A node reached from its parent: numbered when something else holds it too.
    fn child(&mut self, kind: &LibraryKind, h: &Handle, depth: u8) -> Out {
        if self.held.is_some() {
            return self.top_node(kind, h, depth);
        }
        let kind = kind.clone();
        self.shared(h, depth, move |s, h, depth| match h.try_borrow() {
            Ok(lv) => s.node(&kind, &lv, depth + 1),
            Err(_) => Err(format!("{kind} (in use)")),
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_builtins::text::Txt;
    use al_builtins::value::{SqlCount, SqlForm, SqlType};

    /// A session over a table and a codeunit whose globals are a record of the table and a temporary one; the globals of
    /// an instance of it.
    fn session_and_records() -> (Session, Vec<Value>) {
        const SRC: &str = "table 50100 Row { fields { field(1; Id; Integer) { } } }
            codeunit 50100 Keeper { var R: Record Row; T: Record Row temporary; }";
        let (ws, l) = al_sema::lower::compile(
            vec![al_sema::workspace::AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("f.al".into(), SRC.into())],
            }],
            &Default::default(),
        );
        assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
        let engine = crate::Engine::new(l.program, Vec::new());
        let at = engine.program.objects.iter().position(|o| o.name == "Keeper").unwrap();
        let mut session = Session::new(engine);
        let globals = session.codeunit_instance(at).borrow().globals.clone();
        (session, globals)
    }

    // A temporary buffer's origin and own read name the row that stores their row version, not the number, which counts
    // the writes the session made before (al-runner issue 10078).
    #[test]
    fn a_buffer_names_the_row_its_row_version_is_of() {
        let l = al_testkit::compile(
            "table 50100 Row { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
            codeunit 50101 Memo { SingleInstance = true; var T: Record Row temporary;
                procedure Fill() begin T.Id := 1; T.Insert(); T.Get(1); end; }",
        );
        let engine = crate::Engine::new(l.program.clone(), al_testkit::blocked(&l));
        let memo = engine.program.objects.iter().position(|o| o.name == "Memo").unwrap();
        let mut s = Session::new(engine);
        let inst = s.codeunit_instance(memo);
        assert!(s.call(memo, 0, inst, vec![]).is_ok());
        let lines = s.single_states().remove(&memo).unwrap().unwrap();
        let buffer = lines.iter().find(|l| l.contains("own read")).unwrap();
        assert!(buffer.contains("origin version row 0 of temp table 0"), "{buffer}");
        assert!(buffer.contains(r#"Some("row 0 of temp table 0")"#), "{buffer}");
    }

    /// A session over a table and a SingleInstance codeunit whose global record `R` reads a row of it (`Fill`), with the
    /// session counters a record stamps advanced by `ahead` first; the object index of the codeunit.
    fn session_with_counters_ahead(ahead: u64) -> (Session, usize) {
        let l = al_testkit::compile(
            "table 50100 Row { fields { field(1; Id; Integer) { } field(2; V; Integer) { } } keys { key(PK; Id) { } } }
            codeunit 50101 Memo { SingleInstance = true; var R: Record Row;
                procedure Fill(V: Integer) var X: Record Row; begin X.Id := 1; X.V := V; X.Insert(); R.Get(1); end; }",
        );
        let engine = crate::Engine::new(l.program.clone(), al_testkit::blocked(&l));
        let memo = engine.program.objects.iter().position(|o| o.name == "Memo").unwrap();
        let mut s = Session::new(engine);
        s.commits += ahead;
        s.rollbacks += ahead;
        s.tx.ended += 2 * ahead;
        s.pages.test_methods_started += ahead as u32;
        let w = &mut s.tx.write_counts;
        (w.all, w.unmeasured, w.at_commit) = (w.all + 3 * ahead, w.unmeasured + ahead, w.at_commit + 3 * ahead);
        (s, memo)
    }

    fn fill(s: &mut Session, memo: usize, v: i32) -> Vec<String> {
        let inst = s.codeunit_instance(memo);
        assert!(s.call(memo, 0, inst, vec![Value::Integer(v)]).is_ok());
        s.single_states().remove(&memo).unwrap().unwrap()
    }

    // Two sessions whose SingleInstance record read the same row compare equal when only the session counters the
    // record's stamps were taken from differ (commits, rollbacks, ended transactions, test methods started, noted writes):
    // the runtime reads a stamp only against the session's own counter, never AL code (runner issue 10224).
    #[test]
    fn stamps_taken_at_other_counter_values_compare_equal() {
        let (mut a, memo) = session_with_counters_ahead(0);
        let (mut b, _) = session_with_counters_ahead(5);
        assert_eq!(fill(&mut a, memo, 10), fill(&mut b, memo, 10));
    }

    // What AL code reads (a field value) and how a stamp stands to the session's counter now (a Commit since the read,
    // which the stale-buffer rules read) still tell two sessions apart.
    #[test]
    fn a_read_value_or_a_counter_moved_since_the_stamp_still_differs() {
        let (mut a, memo) = session_with_counters_ahead(0);
        let (mut b, _) = session_with_counters_ahead(5);
        let held = fill(&mut a, memo, 10);
        assert_ne!(held, fill(&mut b, memo, 11));
        let (mut c, _) = session_with_counters_ahead(5);
        fill(&mut c, memo, 10);
        c.commits += 1;
        assert_ne!(held, c.single_states().remove(&memo).unwrap().unwrap());
    }

    fn library(kind: LibraryKind, v: LibraryValue) -> Value {
        Value::Library(kind, Rc::new(RefCell::new(v)))
    }

    // Each kind that has no comparable form says why, by its type name only (never its value).
    #[test]
    fn a_value_with_no_comparable_form_says_why_by_its_type_name() {
        let (session, globals) = session_and_records();
        let mut render = Render::new(&session);
        let counter = SqlCount {
            n: 7,
            form: SqlForm::Delta,
            ty: SqlType::BigInteger,
            assumed: Default::default(),
        };
        let host = al_builtins::value::DotNetObject::host(5, "System.Object".into(), Rc::default());
        let opaque = [
            (
                Value::SqlCount(counter),
                "SQL counter value (its number counts the reads of its own session)",
            ),
            (
                al_builtins::placeholder_output::size(&"zq9".into()),
                "byte size of a placeholder report output (it answers only in the session that wrote it)",
            ),
            (
                Value::DotNet(Rc::new(host)),
                "DotNet object (an object of the .NET process: a handle of its session)",
            ),
            (
                library(LibraryKind::SecretText, LibraryValue::Text("zq9".into())),
                "SecretText (its text is never written out)",
            ),
            (
                library(LibraryKind::HttpClient, LibraryValue::HttpClient(Default::default())),
                "HttpClient (a client of the network: what it holds lies outside the session)",
            ),
            (
                library(LibraryKind::File, LibraryValue::File(Default::default())),
                "File (a file of the server: its handle lies outside the session)",
            ),
            (
                library(
                    LibraryKind::InStream,
                    LibraryValue::InStream(al_builtins::stream::InState::snapshot(
                        b"zq9".to_vec(),
                        Default::default(),
                    )),
                ),
                "InStream (an open stream: it reads a buffer it shares with its source)",
            ),
            (
                library(
                    LibraryKind::OutStream,
                    LibraryValue::out_stream(al_builtins::stream::new_blob(), Default::default()),
                ),
                "OutStream (an open stream: it writes a Blob buffer it shares with its owner)",
            ),
        ];
        for (v, why) in opaque {
            assert_eq!(render.value(&v, 0), Err(why.to_string()));
        }
        // A record of a CRM table, a temporary record whose rows are not measured, and one whose flag and table disagree.
        let (Value::Record(real), Value::Record(temp)) = (&globals[0], &globals[1]) else {
            panic!("{globals:?}")
        };
        let crm = Value::Record(Rc::new(RefCell::new(RecordState {
            crm: true,
            ..real.borrow().clone()
        })));
        assert_eq!(
            render.value(&crm, 0),
            Err("Record of a CRM table (its rows live in the table connection)".into())
        );
        let disagree = Value::Record(Rc::new(RefCell::new(RecordState {
            temporary: true,
            ..real.borrow().clone()
        })));
        assert_eq!(
            render.value(&disagree, 0),
            Err("Record whose temporary flag and table disagree".into())
        );
        temp.borrow_mut().temp_id.as_mut().unwrap().flag_rows();
        assert_eq!(
            render.value(&globals[1], 0),
            Err("temporary Record whose rows rest on an assumption".into())
        );
    }

    // A record's version entry and IsDirty base are read from the record itself: a clone marks the entry `Cloned`, drops
    // its failed Inserts (al-builtins `VersionEntry::carried`) and blanks the base, so a render through the clone alone
    // could not tell two records apart that differ there (issue 9148).
    #[test]
    fn a_records_version_entry_and_dirty_base_are_rendered_as_the_record_holds_them() {
        const SRC: &str = "table 50100 Row { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
            codeunit 50100 Keeper { var R: Record Row; procedure Fill() begin R.Id := 1; R.Insert(); end; }";
        let (ws, l) = al_sema::lower::compile(
            vec![al_sema::workspace::AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("f.al".into(), SRC.into())],
            }],
            &Default::default(),
        );
        assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
        let engine = crate::Engine::new(l.program, Vec::new());
        let at = engine.program.objects.iter().position(|o| o.name == "Keeper").unwrap();
        let ri = engine.program.objects[at]
            .routines
            .iter()
            .position(|r| r.name == "Fill")
            .unwrap();
        let mut session = Session::new(engine);
        let inst = session.codeunit_instance(at);
        session.call(at, ri, inst.clone(), vec![]).expect("Fill");
        let Value::Record(r) = inst.borrow().globals[0].clone() else {
            panic!("a record global")
        };
        // The record is held twice here (the global and `r`): its text is the render's line of the shared handle.
        let text = |s: &Session| {
            let mut render = Render::new(s);
            render.value(&Value::Record(r.clone()), 0).expect("a comparable record");
            render.lines.join("\n")
        };
        let own = text(&session);
        let held = |r: &Rc<RefCell<RecordState>>| r.borrow().version_entry.0.is_some();
        assert!(held(&r), "the Insert gave the buffer its version");
        // A clone keeps only whether there was a failed Insert, and the way the copy came by as `carried_from`.
        let mut seen = vec![own];
        type Change = fn(&mut al_builtins::value::HeldVersion);
        let changes: [(&str, Change); 4] = [
            ("one failed Insert", |h| h.failed_inserts = 1),
            ("two failed Inserts", |h| h.failed_inserts = 2),
            ("via", |h| h.via = al_builtins::value::VersionVia::Assigned),
            ("carried_from", |h| {
                h.carried_from = Some(al_builtins::value::VersionVia::Copied)
            }),
        ];
        for (what, change) in changes {
            change(r.borrow_mut().version_entry.0.as_mut().unwrap());
            let now = text(&session);
            assert!(!seen.contains(&now), "{what}");
            seen.push(now);
        }
        // The IsDirty base, which a clone blanks.
        r.borrow_mut().is_dirty_base = al_builtins::value::DirtyBase::Fresh;
        assert!(!seen.contains(&text(&session)), "is_dirty_base");
    }

    // Nesting deeper than the limit and a value in use are named as such.
    #[test]
    fn too_deep_and_in_use_are_named() {
        let (session, _) = session_and_records();
        let mut render = Render::new(&session);
        let mut v = Value::Integer(1);
        for _ in 0..10 {
            v = Value::List(Rc::new(RefCell::new(vec![v].into())));
        }
        let why = render.value(&v, 0).unwrap_err();
        assert!(why.ends_with("List of 1 elements: nested more than 8 deep"), "{why}");
        let list = Rc::new(RefCell::new(al_builtins::value::ListVec::from(vec![])));
        let _held = list.borrow_mut();
        assert_eq!(render.value(&Value::List(list.clone()), 0), Err("List (in use)".into()));
    }

    // A handle two places hold is written once, by number, in both; a handle one place holds is written in place.
    #[test]
    fn a_handle_two_places_hold_is_numbered_and_written_once() {
        let (session, _) = session_and_records();
        let mut render = Render::new(&session);
        let list = Rc::new(RefCell::new(al_builtins::value::ListVec::from(vec![Value::Integer(1)])));
        let (a, b) = (Value::List(list.clone()), Value::List(list));
        assert_eq!(render.value(&a, 0), Ok("shared 0".into()));
        assert_eq!(render.value(&b, 0), Ok("shared 0".into()));
        assert_eq!(render.lines.len(), 1, "{:?}", render.lines);
        assert!(
            render.lines[0].starts_with("shared 0 List of 1 elements [[0]: "),
            "{:?}",
            render.lines
        );
        let own = Value::List(Rc::new(RefCell::new(vec![Value::Integer(1)].into())));
        assert!(render.value(&own, 0).unwrap().starts_with("List of 1 elements"));
    }

    // A collected error's `Callstack` lives in a side table keyed by the ErrorInfo's cell (al-builtins errorinfo.rs
    // `CALLSTACKS`), not in its state: two ErrorInfo values that differ only in it do not render the same.
    #[test]
    fn an_error_info_renders_its_call_stack() {
        let (session, _) = session_and_records();
        let state = || al_builtins::value::ErrorInfoState {
            message: "m".into(),
            title: String::new(),
            detailed_message: String::new(),
            control_name: String::new(),
            verbosity: 1,
            data_classification: 0,
            error_type: None,
            collectible: true,
            table_id: 0,
            record_id: None,
            system_id: None,
            field_no: 0,
            page_no: 0,
            custom_dimensions: None,
            actions: 0,
            built: al_builtins::value::ErrorInfoBuilt::Other,
            collected_field_error: None,
            collected_internal: None,
        };
        let kind = LibraryKind::from("ErrorInfo");
        let (with, without) = (
            library(kind.clone(), LibraryValue::ErrorInfo(state())),
            library(kind, LibraryValue::ErrorInfo(state())),
        );
        al_builtins::errorinfo::set_callstack_of(&with, "\"P\"(CodeUnit 1).Collect line 5\r\n");
        let mut render = Render::new(&session);
        assert_ne!(render.value(&with, 0), render.value(&without, 0));
    }

    // A DotNet object the runtime serves itself holds a state that can change (`DotNetKind::Internal`), so one object two
    // globals share and two equal objects do not hold the same (issue 8211).
    #[test]
    fn one_shared_dotnet_object_and_two_equal_ones_render_apart() {
        let (session, _) = session_and_records();
        let object = || {
            Rc::new(al_builtins::value::DotNetObject::new(
                al_builtins::value::DotNetKind::Internal {
                    type_name: "X.Y".into(),
                    state: RefCell::new(vec![Value::Integer(1)]),
                },
            ))
        };
        let render = |a: Value, b: Value| {
            let mut r = Render::new(&session);
            let texts = (r.value(&a, 0), r.value(&b, 0));
            (texts, r.lines)
        };
        let shared = object();
        let one = render(Value::DotNet(shared.clone()), Value::DotNet(shared));
        let two = render(Value::DotNet(object()), Value::DotNet(object()));
        assert_ne!(one, two);
    }

    // Issue 9202: the state lines the login replay check compares (and the replay key digests) wrote a lone surrogate
    // half as the U+FFFD that holds its place, so a session holding the high half, the low half or U+FFFD itself
    // rendered the same. Every text value the render takes keeps its exact units: a Text and a Code (the byte form,
    // `value_codec`), a TextConst, a TextBuilder with and without a capacity and a BigText (the text form, `Txt`'s
    // Debug).
    #[test]
    fn texts_that_differ_only_in_a_lone_half_render_apart() {
        let (session, _) = session_and_records();
        type Form = fn(Txt) -> Value;
        let forms: [(&str, Form); 6] = [
            ("Text", Value::Text),
            ("Code", Value::Code),
            ("TextConst", |t| {
                Value::TextConst(t, al_builtins::value::TextConstFrom::Label)
            }),
            ("TextBuilder", |t| {
                library(LibraryKind::TextBuilder, LibraryValue::Text(t))
            }),
            ("TextBuilder with a capacity", |t| {
                library(LibraryKind::TextBuilder, LibraryValue::TextCap(t, 32))
            }),
            ("BigText", |t| library(LibraryKind::BigText, LibraryValue::Text(t))),
        ];
        let texts: [&[u16]; 5] = [
            &[0x61, 0xD83D],
            &[0x61, 0xD83E],
            &[0x61, 0xDE01],
            &[0x61, 0xFFFD],
            &[0x61, 0x5C, 0x75],
        ];
        for (name, form) in forms {
            let mut render = Render::new(&session);
            let mut seen: Vec<(Out, &[u16])> = Vec::new();
            for units in texts {
                let out = render.value(&form(Txt::from_units(units)), 0);
                assert!(out.is_ok(), "{name} {units:x?}: {out:?}");
                if let Some((_, other)) = seen.iter().find(|(o, _)| *o == out) {
                    panic!("{name}: {units:x?} renders as {other:x?} does: {out:?}");
                }
                seen.push((out, units));
            }
        }
    }
}
