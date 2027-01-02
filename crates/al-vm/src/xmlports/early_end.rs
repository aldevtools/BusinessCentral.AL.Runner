//! What may end an import into a prefixed port, or leave a second error behind, before the import reaches an error further on in
//! the document. The pinned cells reach that error with a port whose code never ends the import and with rows of different new
//! keys (corpus:"LT XpW Import", xmlports 74157 and 74166). Any other import keeps main's answer for the document. Entry:
//! `Session::xp_may_end_early` before the rows, `Session::xp_early_end` after them.

use super::*;

/// Whether a routine of the port calls Break, BreakUnbound, Quit or Skip. Another object cannot call them on the port
/// (AL0161, must-not-compile 2642), only a procedure of the port that does.
fn steers_the_run(schema: &Schema) -> bool {
    let routines = &schema.engine.program.objects[schema.object].routines;
    routines.iter().any(|routine| {
        routine.body.read(|stmts| {
            let mut calls = false;
            ir::types::for_each_expr_post(stmts, &mut |e| {
                calls |= matches!(e, ir::Expr::Builtin { id, .. } if matches!(
                    *id,
                    ids::XMLPORT_BREAK_1 | ids::XMLPORT_BREAKUNBOUND_1 | ids::XMLPORT_QUIT_1 | ids::XMLPORT_SKIP_1
                ));
            });
            calls
        })
    })
}

impl Session {
    /// Whether an import of the rows of `root` may end, or fail, before the import reaches an error further on: by code of the
    /// port (`steers_the_run`), or by an insert whose error BC raises later, such as a key that a row repeats or a date the database cannot hold
    /// (corpus:"LT XpW Import"/Error_After_GoodRecords `duplicate key after 1 good`: OnPostXmlPort still runs). Which of the two
    /// errors BC raises then is not measured.
    pub(super) fn xp_may_end_early(&mut self, inst: &Inst, schema: &Schema, root: &Elem) -> bool {
        !self.tx.open.deferred_insert.is_empty()
            || steers_the_run(schema)
            || !self.xp_inserts_at_once(inst, schema, root).unwrap_or(false)
    }

    /// Whether no insert of the rows of `root` can fail later than at its own statement: the table has no unique
    /// key beside the primary key, the port imports no Date or DateTime, the rows have different keys and the table holds none of
    /// them. Known for a primary key of one Code or Text field (the
    /// measured key) that every row writes, `false` for every other key.
    fn xp_inserts_at_once(&mut self, inst: &Inst, schema: &Schema, root: &Elem) -> Result<bool, Signal> {
        let nodes = &schema.xp().nodes;
        let Some(table) = nodes.iter().position(|n| n.kind == ir::XmlNodeKind::Table) else {
            return Ok(false);
        };
        let rec = self.xp_record(inst, &nodes[table])?;
        let t = self.table(&rec)?;
        let [key] = t.keys[0][..] else {
            return Ok(false);
        };
        let ty = &t.fields[key].ty;
        let element = nodes
            .iter()
            .position(|n| n.kind == ir::XmlNodeKind::Field && n.field == Some(key));
        let (Some(element), RtType::Code(_) | RtType::Text(_)) = (element, ty) else {
            return Ok(false);
        };
        // A second unique key that two rows, or a row and the table, share: no cell has a table with one.
        let declared = self.engine.program.objects[t.object as usize].table.as_ref();
        if declared.is_none_or(|d| d.unique_keys.iter().skip(1).any(|&unique| unique)) {
            return Ok(false);
        }
        // The insert error of a date the database cannot hold comes later as well (`DeferredKind::SqlRange`).
        let imports_date = nodes.iter().any(|n| {
            n.field
                .is_some_and(|f| matches!(t.fields[f].ty, RtType::Date | RtType::DateTime))
        });
        if imports_date {
            return Ok(false);
        }
        let mut seen: Vec<Value> = Vec::new();
        for row in root.elements() {
            let Some(field) = row
                .elements()
                .find(|f| f.name.rsplit(':').next() == Some(nodes[element].xml_name.as_str()))
            else {
                // The row takes a blank key, which another such row repeats.
                return Ok(false);
            };
            // A text the field cannot hold fails at once when the import reaches it.
            let Ok(value) = al_builtins::ops::convert(Value::Text(field.text().into()), ty) else {
                continue;
            };
            let cx = self.cx.clone();
            let stored = self.store_for(&rec)?.get(&cx, &t, std::slice::from_ref(&value));
            let repeated = seen
                .iter()
                .any(|v| al_builtins::ops::compare_key_value(v, &value).is_ok_and(|o| o.is_eq()));
            if repeated || !matches!(stored, Ok(None)) {
                return Ok(false);
            }
            seen.push(value);
        }
        Ok(true)
    }

    /// The result of an import whose document holds an error the import must reach. `main`, main's error, for one that no cell
    /// measures: it ended without that error, or a trigger changed a key to one that exists (the insert error is pending or came
    /// at a later row). The code of that error is all that tells it, so the duplicate key of a trigger's own Insert gives main's
    /// error too. A step of that code the runner refuses stays a refusal.
    pub(super) fn xp_early_end(&self, result: Result<(), Signal>, main: Signal) -> Result<(), Signal> {
        match result {
            Ok(()) | Err(Signal::Exit(None)) => Err(main),
            Err(Signal::Error(e)) if e.code == "DB:RecordExists" => Err(main),
            Err(_) if !self.tx.open.deferred_insert.is_empty() => Err(main),
            reached => reached,
        }
    }
}
