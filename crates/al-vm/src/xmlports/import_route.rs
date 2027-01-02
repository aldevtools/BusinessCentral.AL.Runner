//! Which lowering of a port with the measured namespace rule (`namespace_rule::applies`) an import runs: the rule, or the port
//! without it (`ir::XmlPort::without_rule`). Entry: `Session::xp_routed_schema`, once per run, before the port's refusals, its
//! marks and its first trigger, so a declined import is the port without the rule from the start.
//!
//! The rule takes a port without an object trigger (`has_object_trigger`): no AL code runs between the choice and the read, so
//! the document read is the one the choice looked at. No cell of the rule's matrix has a port with such a trigger.

use super::*;

/// How a run reads its port.
pub(super) enum Route {
    /// As lowered: every export, and the import of a port that has no namespace rule.
    Port,
    /// An import the namespace rule decides, with what it makes of the document (`namespace_import::document`).
    Rule(std::cell::Cell<Option<ByRule>>),
    /// An import the namespace rule does not decide.
    WithoutRule,
}

/// The top node of the port, and the tree to import below it or the error that comes before anything is read.
pub(super) struct ByRule {
    pub(super) top: usize,
    pub(super) document: Result<Elem, Signal>,
}

impl Session {
    /// The schema a run in direction `dir` takes.
    pub(super) fn xp_routed_schema(&self, inst: &Inst, dir: Dir) -> Result<Schema, Signal> {
        let mut schema = self.xp_schema(inst)?;
        if dir == Dir::Import && namespace_rule::applies(schema.xp()) {
            schema.route = match by_rule(inst, &schema) {
                Some(by_rule) => Route::Rule(std::cell::Cell::new(Some(by_rule))),
                None => Route::WithoutRule,
            };
        }
        Ok(schema)
    }
}

fn by_rule(inst: &Inst, schema: &Schema) -> Option<ByRule> {
    if has_object_trigger(schema) {
        return None;
    }
    let xp = schema.xp();
    let mut tops = (0..xp.nodes.len()).filter(|&i| xp.nodes[i].parent.is_none());
    let (Some(top), None) = (tops.next(), tops.next()) else {
        return None;
    };
    Session::xp_import_root(schema, top).ok()?;
    let text = source_text(inst, xp)?;
    let document = namespace_import::document(xp, top, &text).transpose()?;
    Some(ByRule { top, document })
}

fn has_object_trigger(schema: &Schema) -> bool {
    let of_object = ["OnInitXmlPort", "OnPreXmlPort", "OnPostXmlPort"];
    let mut triggers = schema.engine.program.objects[schema.object]
        .routines
        .iter()
        .filter(|r| r.is_trigger);
    triggers.any(|r| of_object.iter().any(|name| r.name.eq_ignore_ascii_case(name)))
}

/// The text the import will read (`Session::xp_read_source`), without a use of the stream; `None` where that read refuses.
fn source_text(inst: &Inst, xp: &ir::XmlPort) -> Option<String> {
    let Value::Library(_, h) = inst.borrow().globals[xp.source_slot].clone() else {
        return None;
    };
    let mut source = h.borrow_mut();
    let LibraryValue::InStream(stream) = &mut *source else {
        return None;
    };
    let bytes = al_builtins::stream_live_view::look_at_whole(stream);
    Session::xp_decode_source(bytes, None).ok()
}
