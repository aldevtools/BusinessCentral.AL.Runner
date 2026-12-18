//! Document refresh after a committed action (corpus PRs 2089 and 2303, codeunit 51723).
//! Track the fields on the page buffer itself. A writer loading the same key into another
//! record must neither count as an assignment to Rec nor supply its CalcFields call.

use super::*;
use al_builtins::value::RtType;

pub(crate) struct DocumentAction {
    rec: Rec,
    writes: Writes,
    calculated: Vec<usize>,
}

#[derive(Clone, Copy, PartialEq)]
enum Writes {
    None,
    Field(usize),
    Other,
}

impl DocumentAction {
    pub(crate) fn note_write(&mut self, rec: &Rec, field: usize, direct: bool) {
        if Rc::ptr_eq(rec, &self.rec) {
            self.writes = match self.writes {
                Writes::None if direct => Writes::Field(field),
                Writes::Field(i) if direct && i == field => self.writes,
                _ => Writes::Other,
            };
        }
    }

    pub(crate) fn note_calculation(&mut self, rec: &Rec, fields: &[usize]) {
        if Rc::ptr_eq(rec, &self.rec) {
            self.calculated.extend_from_slice(fields);
        }
    }
}

impl Session {
    /// Nested calls keep the outer buffer. Restore the slot even when the action returns a signal.
    pub(super) fn with_document_action<T>(&mut self, st: &St, invoke: impl FnOnce(&mut Self) -> T) -> T {
        if self.pages.document_action.is_some() || !self.track_document_writes(st) {
            return invoke(self);
        }
        self.pages.document_action = Some(DocumentAction {
            rec: self.page_rec(st),
            writes: Writes::None,
            calculated: Vec::new(),
        });
        let result = invoke(self);
        self.pages.document_action = None;
        result
    }

    fn track_document_writes(&self, st: &St) -> bool {
        let state = st.borrow();
        state.opened_by_test
            && state.mode == PageMode::View
            && state.host.is_none()
            && self.engine.object_facts[state.object as usize].page_type == Some(ir::PageType::Document)
            && self.has_source(st)
    }

    /// The stored fields have already compared equal. A direct assignment of the lookup,
    /// a self-assignment of Description and a restored Description or Saves are distinct
    /// from a calculation. Validate of the Code lookup raises before the worker writes.
    pub(super) fn measured_document_action(
        &self,
        st: &St,
        rec: &Rec,
        schema: &ir::Table,
        changed: &[usize],
        assigned: bool,
    ) -> bool {
        let Some(action) = &self.pages.document_action else {
            return false;
        };
        let Some(host) = self.page_source_table(st) else {
            return false;
        };
        let Some(id) = schema.fields.first() else {
            return false;
        };
        if !Rc::ptr_eq(rec, &action.rec)
            || assigned == (action.writes == Writes::None)
            || schema.keys.first().map(Vec::as_slice) != Some(&[0][..])
            || id.ty != RtType::Integer
            || !id.stored
            || !schema
                .fields
                .get(1)
                .is_some_and(|f| f.ty == RtType::Text(Some(50)) && f.stored)
        {
            return false;
        }
        let counted = schema
            .fields
            .get(2)
            .is_some_and(|f| f.ty == RtType::Integer && f.stored);
        if !counted && assigned {
            return false;
        }
        let state = st.borrow();
        let parts = !state.parts.is_empty() || !state.hidden_parts.is_empty();
        let direct = match action.writes {
            Writes::None | Writes::Field(1 | 2) if parts => None,
            Writes::Field(i) if !schema.fields[i].stored && action.calculated.is_empty() => Some(i),
            _ => return false,
        };
        let mut detail = None;
        for &i in changed {
            let field = &schema.fields[i];
            let Some(f) = &field.calc else {
                return false;
            };
            if !formula_matches(field, f)
                || (!counted && f.field != Some(1))
                || detail.replace(f.table).is_some_and(|t| t != f.table)
                || match direct {
                    Some(pos) => pos != i || f.field != Some(1),
                    None => !action.calculated.contains(&i),
                }
            {
                return false;
            }
        }
        let Some(detail) = detail else {
            return false;
        };
        let engine = &self.engine;
        let page = page_of(engine, st);
        if !linked_tables(engine, host, detail, counted)
            || !measured_host(engine, state.object as usize, host, detail, changed)
        {
            return false;
        }
        let check = |(i, part): &(usize, St), hidden| {
            let control = &page.controls[*i];
            let Some(source) = self.page_source_table(part) else {
                return false;
            };
            let child = part.borrow();
            if child.dirty || child.draft || control.part_page != Some(child.object as usize) {
                return false;
            }
            let kind = engine.object_facts[child.object as usize].page_type_lower();
            let matched = child.cursor == Cursor::Row;
            let source_kind = if !counted {
                if source != detail || hidden {
                    return false;
                }
                Source::Code
            } else if source == detail {
                Source::Detail
            } else if source == host {
                Source::Header
            } else if derived_table(engine, source) {
                Source::Derived
            } else {
                return false;
            };
            let Some(layout) = linked_part(control, kind, hidden, matched, source_kind, key_name(engine, source))
            else {
                return false;
            };
            measured_page(engine, child.object as usize, host, source, layout)
        };
        state.parts.iter().all(|p| check(p, false)) && state.hidden_parts.iter().all(|p| check(p, true))
    }
}

// Both the shown and expression-hidden layouts use the same formula checks. Positions
// below refer to the keys and fields checked by detail_table, never an object id.
fn formula_matches(field: &ir::Field, f: &ir::CalcFormula) -> bool {
    use ir::CalcMethod::{Count, Exist, Lookup, Sum};
    let [condition] = f.conds.as_slice() else {
        return false;
    };
    if !f.assumes.is_empty() || condition.value != ir::CalcValue::Field(0) {
        return false;
    }
    match (f.method, f.negate, f.field, condition.field) {
        (Lookup, false, Some(1), 0) => field.ty == RtType::Code(Some(20)),
        (Lookup, false, Some(2), 0 | 3) => field.ty == RtType::Text(Some(30)),
        (Sum, _, Some(3), 0) | (Count, false, None, 0) => field.ty == RtType::Integer,
        (Exist, false, None, 0) => field.ty == RtType::Boolean,
        _ => false,
    }
}

// The positions used by the link and formula checks refer to these stored fields.
// PR 2303 also changes the object names, field numbers and DataClassification.
fn stored_fields(engine: &Engine, object: usize, types: &[RtType]) -> bool {
    let program = &engine.program;
    let Some(table) = &program.objects[object].table else {
        return false;
    };
    let Some((fields, rest)) = table.fields.split_at_checked(types.len()) else {
        return false;
    };
    table.keys.len() == 1
        && table.keys[0] == [0]
        && table.unsupported.is_empty()
        && !engine.events.any_subscriber_of(object)
        && table
            .extensions
            .iter()
            .all(|&o| program.objects[o].routines.is_empty() && !engine.events.any_subscriber_of(o))
        && fields
            .iter()
            .zip(types)
            .all(|(f, ty)| f.stored && &f.ty == ty && f.on_validate.is_none())
        && rest.iter().all(|f| !f.stored || f.id >= 2_000_000_000)
}

fn key_name(engine: &Engine, object: usize) -> &str {
    &engine.program.objects[object].table.as_ref().unwrap().fields[0].name
}

fn body_is(engine: &Engine, object: usize, routine: usize, pattern: &str) -> bool {
    let mut calls = Vec::new();
    pinned_body::routine_text(&engine.program, object, routine, &mut calls)
        .is_some_and(|body| pinned_body::Names::default().line_is(&body, pattern))
        && calls.is_empty()
}

fn single_trigger(engine: &Engine, object: usize, trigger: &str, pattern: &str) -> bool {
    matches!(engine.program.objects[object].routines.as_slice(),[r] if r.is_trigger
        && r.name.eq_ignore_ascii_case(trigger) && body_is(engine, object, 0, pattern))
}

fn linked_tables(engine: &Engine, host: usize, detail: usize, counted: bool) -> bool {
    use RtType::{Code, Integer, Text};
    let objects = &engine.program.objects;
    if !objects[detail].routines.is_empty() {
        return false;
    }
    if !counted {
        return objects[host].routines.is_empty()
            && stored_fields(engine, host, &[Integer, Text(Some(50))])
            && stored_fields(engine, detail, &[Integer, Code(Some(20))]);
    }
    if !stored_fields(engine, host, &[Integer, Text(Some(50)), Integer])
        || !stored_fields(
            engine,
            detail,
            &[Integer, Code(Some(20)), Text(Some(30)), Integer, Text(Some(50))],
        )
    {
        return false;
    }
    let counter = &objects[host].table.as_ref().unwrap().fields[2].name;
    single_trigger(
        engine,
        host,
        "onmodify",
        &format!(r#"begin Rec."{counter}" := (Rec."{counter}" + 1); end"#),
    )
}

fn derived_table(engine: &Engine, object: usize) -> bool {
    if !stored_fields(engine, object, &[RtType::Integer, RtType::Text(Some(30))]) {
        return false;
    }
    let label = &engine.program.objects[object].table.as_ref().unwrap().fields[1].name;
    single_trigger(
        engine,
        object,
        "oninsert",
        &format!(r#"begin Rec."{label}" := '«a»'; end"#),
    )
}

#[derive(Clone, Copy, PartialEq)]
enum Source {
    Detail,
    Header,
    Code,
    Derived,
}

#[derive(Clone, Copy, PartialEq)]
enum Layout {
    Card,
    Simple,
    Filtered,
    Empty,
    Header,
    Code,
    Derived,
}

// Check one part at a time, independently of the size and ordering of the layout. The
// multi-field links include their exact target and source positions and the kinds of the constants.
fn linked_part(c: &ir::Control, kind: &str, hidden: bool, matched: bool, source: Source, key: &str) -> Option<Layout> {
    use ir::LinkEntry::{Field as F, Filter as K};
    let link = c.part_link.as_ref()?;
    if link.provider.is_some()
        || !link.enum_values.is_empty()
        || !link.not_blank.is_empty()
        || !c.ext_modifies.is_empty()
        || !c.ext_triggers.is_empty()
        || !c.triggers.is_empty()
        || c.owner.is_some()
    {
        return None;
    }
    let mut visible = false;
    let mut property = None;
    for (name, value) in &c.props {
        match (name.as_str(), value) {
            ("subpagelink" | "subpageview", ir::PropVal::Lit(_)) => {}
            ("visible", ir::PropVal::Routine(_)) if hidden => visible = true,
            ("editable" | "enabled", ir::PropVal::Lit(v)) if v == "false" && property.is_none() => {
                property = Some(name)
            }
            ("updatepropagation", ir::PropVal::Lit(v)) if v == "Both" && property.is_none() => property = Some(name),
            _ => return None,
        }
    }
    if visible != hidden {
        return None;
    }
    let view = link.view.as_deref();
    if property.is_some()
        && (kind != "listpart" || c.factbox || view.is_some() || source != Source::Detail || link.entries != [F(0, 0)])
    {
        return None;
    }
    // The index in consts distinguishes a literal from a filter expression.
    let label = |v: &str| !v.is_empty() && v.encode_utf16().count() <= 30;
    let sorted = format!("sorting({key})");
    match (kind, c.factbox, link.entries.as_slice(), link.consts.as_slice(), view) {
        ("listpart", false, [F(0, 0)], [], None) if matched => Some(match source {
            Source::Header => Layout::Header,
            Source::Code => Layout::Code,
            Source::Derived => Layout::Derived,
            Source::Detail => Layout::Simple,
        }),
        _ if source != Source::Detail => None,
        ("cardpart", true, [F(0, 0)], [], None) if matched => Some(Layout::Card),
        ("cardpart", true, [F(0, 0)], [], Some(v))
            if matched && !hidden && (v == sorted || v == format!("{sorted} order(descending)")) =>
        {
            Some(Layout::Card)
        }
        ("listpart", _, [], [], None) if !matched && c.factbox == hidden => Some(Layout::Empty),
        _ if hidden => None,
        ("listpart", false, [F(0, 0)], [], Some(v)) if matched && v == sorted => Some(Layout::Filtered),
        ("listpart", false, [F(0, 2)], [], None) => Some(Layout::Filtered),
        ("listpart", false, [F(3, 0)], [], None) if matched => Some(Layout::Filtered),
        ("listpart", false, [F(3, 2), F(0, 0)], [], None) => Some(Layout::Filtered),
        ("listpart", false, [F(0, 0), F(4, 1)], [], None) if !matched => Some(Layout::Filtered),
        ("listpart", false, [F(0, 0), F(4, 1), K(2, v)], [2], None) if !matched && label(v) => Some(Layout::Filtered),
        ("listpart", false, [F(3, 2), F(0, 0), K(2, v)], [2], None)
        | ("cardpart", true, [K(2, v), F(0, 0), F(3, 2)], [0], None)
            if label(v) =>
        {
            Some(if c.factbox { Layout::Card } else { Layout::Filtered })
        }
        ("cardpart", true, [F(0, 0), F(3, 2), F(4, 1)], [], None) if !matched => Some(Layout::Card),
        ("listpart", true, [K(3, n), F(0, 0), K(2, v)], [0, 2], None)
            if n.parse::<i32>().is_ok() && label(v) && !matched =>
        {
            Some(Layout::Filtered)
        }
        _ => None,
    }
}

fn measured_page(engine: &Engine, object: usize, host: usize, source: usize, layout: Layout) -> bool {
    let program = &engine.program;
    let obj = &program.objects[object];
    let Some(page) = &obj.page else {
        return false;
    };
    if !page.assumes.is_empty()
        || !page.ext_triggers.is_empty()
        || !page.unsupported.is_empty()
        || pinned_body::page_table(program, object) != Some(source)
    {
        return false;
    }
    let mut view = None;
    for (key, value) in &obj.properties {
        match key.to_ascii_lowercase().as_str() {
            "pagetype" | "sourcetable" => {}
            "applicationarea" if value == "All" => {}
            "sourcetableview" => view = Some(value.as_str()),
            _ => return false,
        }
    }
    let Some((first, extra)) = page.controls.split_first() else {
        return false;
    };
    if page.controls.iter().any(|c| {
        !c.triggers.is_empty()
            || !c.ext_triggers.is_empty()
            || !c.ext_modifies.is_empty()
            || c.run_object.is_some()
            || !c.prop_texts.is_empty()
    }) || !first.props.is_empty()
        || first.owner.is_some()
        || first.parent.is_some()
    {
        return false;
    }
    let plain = page.extensions.is_empty() && page.triggers.is_empty() && !engine.events.any_subscriber_of(object);
    if layout == Layout::Card {
        return plain
            && first.kind == ir::ControlKind::Field
            && first.binding == ir::Binding::Field(2)
            && extra.is_empty()
            && view.is_none();
    }
    let Some((field, extensions)) = extra.split_first() else {
        return false;
    };
    let target = if matches!(layout, Layout::Header | Layout::Code | Layout::Derived) {
        1
    } else {
        2
    };
    let bound = |c: &ir::Control, pos| {
        c.kind == ir::ControlKind::Field && c.binding == ir::Binding::Field(pos) && c.parent == Some(0)
    };
    if first.kind != ir::ControlKind::Repeater
        || !bound(field, target)
        || field.owner.is_some()
        || !field.props.is_empty()
    {
        return false;
    }
    if layout == Layout::Empty {
        return plain
            && extensions.is_empty()
            && view.is_some_and(|v| v == format!("where({} = const(-1))", key_name(engine, source)));
    }
    if layout != Layout::Simple || target == 1 {
        return plain && extensions.is_empty() && view.is_none();
    }
    if plain {
        return extensions.is_empty() && view.is_none_or(|v| v == format!("sorting({})", key_name(engine, source)));
    }
    if view.is_some() {
        return false;
    }
    if let ([owner], [added]) = (page.extensions.as_slice(), extensions) {
        return page.triggers.is_empty()
            && !engine.events.any_subscriber_of(object)
            && program.objects[*owner]
                .routines
                .iter()
                .all(|r| !r.is_trigger && (r.name.starts_with("__source_") || r.name.starts_with("__sourceset_")))
            && added.owner == Some(*owner)
            && bound(added, 3)
            && matches!(added.props.as_slice(),[(k,ir::PropVal::Lit(v))] if k=="applicationarea" && v=="All");
    }
    if !page.extensions.is_empty() || !extensions.is_empty() {
        return false;
    }
    row_reads(engine, object, source, host)
}

// Compare the same read on a part (reads the header) or a host (reads the detail).
fn row_reads(engine: &Engine, object: usize, source: usize, lookup: usize) -> bool {
    let program = &engine.program;
    let page = program.objects[object].page.as_ref().unwrap();
    let related = &program.objects[lookup].name;
    let key = key_name(engine, source);
    let body = format!(
        r#"var «V»: Record "{related}"; begin if (Rec."{key}" <> 0) then begin «V».Get(Rec."{key}"); end; end"#
    );
    let reads = |o, r| body_is(engine, o, r, &body);
    if let [(event, owner, r)] = page.ext_triggers.as_slice() {
        return page.triggers.is_empty()
            && page.extensions == [*owner]
            && event == "onaftergetrecord"
            && !engine.events.any_subscriber_of(object)
            && !engine.events.any_subscriber_of(*owner)
            && reads(*owner, *r);
    }
    let [(event, r)] = page.triggers.as_slice() else {
        return false;
    };
    if !page.ext_triggers.is_empty()
        || !page.extensions.is_empty()
        || !matches!(event.as_str(), "onaftergetrecord" | "onaftergetcurrrecord")
        || !reads(object, *r)
    {
        return false;
    }
    let events = &engine.events;
    if !events.any_subscriber_of(object) {
        return true;
    }
    if event != "onaftergetrecord" || events.missing.keys().any(|(o, _)| *o == object) {
        return false;
    }
    let mut subs = events
        .subscribers
        .iter()
        .filter(|((o, _), v)| *o == object && !v.is_empty());
    let (Some(((_, name), handlers)), None) = (subs.next(), subs.next()) else {
        return false;
    };
    matches!(handlers.as_slice(),[s] if name=="onaftergetrecordevent" && !s.manual && s.element.is_empty()
        && program.objects[s.object].routines[s.routine].params==1 && reads(s.object,s.routine))
}

// A host field may show the calculated or directly assigned Code lookup. An
// arbitrary expression, another binding or a write in a row callback is not measured.
fn measured_host(engine: &Engine, object: usize, host: usize, detail: usize, changed: &[usize]) -> bool {
    let program = &engine.program;
    let obj = &program.objects[object];
    let Some(page) = &obj.page else {
        return false;
    };
    if !page.assumes.is_empty()
        || !page.unsupported.is_empty()
        || pinned_body::page_table(program, object) != Some(host)
    {
        return false;
    }
    for (name, value) in &obj.properties {
        match name.to_ascii_lowercase().as_str() {
            "pagetype" | "sourcetable" | "applicationarea" => {}
            "sourcetableview" if *value == format!("sorting({})", key_name(engine, host)) => {}
            _ => return false,
        }
    }
    for c in &page.controls {
        if !c.ext_modifies.is_empty() || !c.ext_triggers.is_empty() || c.run_object.is_some() {
            return false;
        }
        if c.kind == ir::ControlKind::Action {
            if !matches!(c.triggers.as_slice(),[(name,_)] if name=="onaction")
                || !c.props.iter().all(|(k, v)| {
                    matches!(k.as_str(), "applicationarea" | "caption") && matches!(v, ir::PropVal::Lit(_))
                })
            {
                return false;
            }
            continue;
        }
        // linked_part checks the Visible expression against the child's hidden state.
        if c.kind == ir::ControlKind::Part && c.prop_texts.iter().all(|(k, _)| k == "visible") {
            continue;
        }
        if !c.triggers.is_empty() || c.owner.is_some() || !c.prop_texts.is_empty() {
            return false;
        }
        match (&c.kind, &c.binding) {
            (ir::ControlKind::Group, _) | (ir::ControlKind::Field, ir::Binding::Field(0 | 1)) if c.props.is_empty() => {
            }
            (ir::ControlKind::Field, ir::Binding::Field(i))
                if changed.contains(i)
                    && program.objects[host].table.as_ref().unwrap().fields[*i].ty == RtType::Code(Some(20))
                    && matches!(c.props.as_slice(),[(k,ir::PropVal::Lit(v))] if k=="editable" && v=="false") => {}
            _ => return false,
        }
    }
    if page.triggers.is_empty() && page.ext_triggers.is_empty() {
        return !engine.events.any_subscriber_of(object)
            && page.extensions.iter().all(|&o| {
                !engine.events.any_subscriber_of(o)
                    && page
                        .controls
                        .iter()
                        .any(|c| c.owner == Some(o) && c.kind == ir::ControlKind::Action)
            });
    }
    row_reads(engine, object, host, detail)
}
