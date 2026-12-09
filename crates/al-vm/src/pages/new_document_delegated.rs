//! A Document's variable validation delegates a lookup of the newly assigned header key.
//! The compatible save point is the same one used by `new_document_insert`.

use super::pinned_shape::{PinnedCode, TestCall, TreeCall, code_stmts, is_curr_page_update_with, without_pos};
use super::*;
use al_builtins::builtin_id::ids;

impl Session {
    /// Corpus PRs 2063 and 2082 measure the empty, unfiltered Code-keyed header.
    /// A direct OpenNew admits host value reads and the measured refresh and links.
    /// The trapped Create action and blank input each exercise the plain page.
    pub(super) fn measured_delegated_document_insert(
        &mut self,
        st: &St,
        scan: usize,
        input: &Value,
    ) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let fresh_source = {
            let rec = rec.borrow();
            !rec.temporary && !rec.change_company_called && rec.filters.is_empty()
        };
        let (test_open_new, action_create) = {
            let state = st.borrow();
            if !state.draft_from_open {
                return Ok(false);
            }
            (state.direct_test_open_new, state.trapped_create_action)
        };
        let Value::Text(value) = input else {
            return Ok(false);
        };
        if !(test_open_new || action_create)
            || Value::text_len(value.as_str()) > 20
            || !fresh_source
            || !self.page_declares_within(st, &[], &[])
            || !self.tx.assert_frames.is_empty()
            || !self.tx.used_tries.is_empty()
        {
            return Ok(false);
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let page = page_of(&engine, st);
        let header = self.table(&rec)?;
        let [key] = header.keys[0].as_slice() else {
            return Ok(false);
        };
        let [group, no, marker, input, parts @ ..] = page.controls.as_slice() else {
            return Ok(false);
        };
        let ir::Binding::Field(marker_field) = marker.binding else {
            return Ok(false);
        };
        if scan != 3
            || group.kind != ir::ControlKind::Group
            || no.binding != ir::Binding::Field(*key)
            || no.kind != ir::ControlKind::Field
            || marker.kind != ir::ControlKind::Field
            || input.kind != ir::ControlKind::Field
            || marker_field == *key
            || !plain_control(group, None)
            || !plain_control(no, Some(0))
            || !plain_control(marker, Some(0))
            || input.parent != Some(0)
            || input.props.iter().any(|(key, _)| key != "applicationarea")
        {
            return Ok(false);
        }
        let program = &engine.program;
        let Some((payload, refresh)) = delegated_validation(program, object, scan, header.object as usize, *key) else {
            return Ok(false);
        };
        if (value.is_empty() || action_create) && (refresh || !parts.is_empty()) {
            return Ok(false);
        }
        let header_schema = program.objects[header.object as usize]
            .table
            .as_ref()
            .expect("page source table");
        if header_schema.fields[*key].ty != RtType::Code(Some(20))
            || header_schema.fields[marker_field].ty != RtType::Code(Some(20))
            || header_schema.fields[payload].ty != RtType::Text(Some(20))
            || !self.table_code_is(header.object as usize, &["oninsert"])
            || !assigns_blank_key(program, header.object as usize, *key)
            || !only_host_values_before_scan(st, scan, value.is_empty() || action_create)
            || self.stored_rows_passing(&rec, Vec::new())? != 0
        {
            return Ok(false);
        }
        if parts.is_empty() {
            return Ok(true);
        }
        self.delegated_document_parts(st, parts, header.object as usize, *key)
    }

    fn delegated_document_parts(
        &mut self,
        st: &St,
        controls: &[ir::Control],
        header: usize,
        key: usize,
    ) -> Result<bool, Signal> {
        let engine = self.engine();
        let [list, card] = controls else { return Ok(false) };
        let parts = Self::open_parts_with_hidden(st);
        let [(4, list_state), (5, card_state)] = parts.as_slice() else {
            return Ok(false);
        };
        let list_rec = self.page_rec(list_state);
        let line = self.table(&list_rec)?;
        let [link_field, line_no] = line.keys[0].as_slice() else {
            return Ok(false);
        };
        let line_schema = engine.program.objects[line.object as usize]
            .table
            .as_ref()
            .expect("part source table");
        let header_table = self.table(&self.page_rec(card_state))?;
        let app = engine.program.objects[header].app;
        if engine.program.objects[line.object as usize].app != app
            || line_schema.fields[*link_field].ty != RtType::Code(Some(20))
            || line_schema.fields[*line_no].ty != RtType::Integer
            || header_table.object as usize != header
            || !plain_link(list, *link_field, key)
            || !plain_link(card, key, key)
        {
            return Ok(false);
        }
        for (part, kind, structure, field, table_triggers) in [
            (list_state, "listpart", ir::ControlKind::Repeater, *line_no, &[][..]),
            (card_state, "cardpart", ir::ControlKind::Group, key, &["oninsert"][..]),
        ] {
            let object = part.borrow().object as usize;
            let page = page_of(&engine, part);
            let [group, control] = page.controls.as_slice() else {
                return Ok(false);
            };
            if engine.program.objects[object].app != app
                || engine.object_facts[object].page_type != Some(ir::PageType::Other(kind.into()))
                || !part.borrow().open
                || part.borrow().cursor == Cursor::Row
                || group.kind != structure
                || control.kind != ir::ControlKind::Field
                || control.binding != ir::Binding::Field(field)
                || !plain_control(group, None)
                || !plain_control(control, Some(0))
                || !self.page_code_is(
                    part,
                    &PinnedCode {
                        triggers: &[],
                        control_triggers: &[],
                        properties: &[],
                        action_props: None,
                        part_props: None,
                        table_triggers,
                        action_groups: false,
                    },
                )?
            {
                return Ok(false);
            }
        }
        Ok(self.stored_rows_passing(&list_rec, Vec::new())? == 0)
    }
}

fn plain_control(control: &ir::Control, parent: Option<usize>) -> bool {
    control.parent == parent && control.triggers.is_empty() && control.props.iter().all(|(k, _)| k == "applicationarea")
}

fn plain_link(control: &ir::Control, part_field: usize, header_key: usize) -> bool {
    control.kind == ir::ControlKind::Part
        && !control.factbox
        && control.parent.is_none()
        && control.triggers.is_empty()
        && control
            .props
            .iter()
            .all(|(k, _)| matches!(k.as_str(), "applicationarea" | "subpagelink"))
        && control.part_link.as_ref().is_some_and(|link| {
            link.provider.is_none()
                && link.view.is_none()
                && link.entries == [ir::LinkEntry::Field(part_field, header_key)]
        })
}

fn only_host_values_before_scan(st: &St, scan: usize, write_only: bool) -> bool {
    let st = st.borrow();
    let Some((last, before)) = st.tree_calls.split_last() else {
        return false;
    };
    if st.tree_calls_unknown || last.part.is_some() || last.call != TestCall::Write(scan) {
        return false;
    }
    (!write_only || before.is_empty())
        && before.iter().all(|call| {
            matches!(
                call,
                TreeCall {
                    part: None,
                    call: TestCall::Read,
                    control: Some(_),
                    no: false,
                    failed: false,
                }
            )
        })
}

/// OnValidate calls its local helper and optionally Update(false). The helper passes the current
/// Rec by var and the entered Text[20] to a same-app codeunit. Match the callee before saving early.
fn delegated_validation(
    program: &ir::Program,
    page: usize,
    scan: usize,
    table: usize,
    key: usize,
) -> Option<(usize, bool)> {
    let object = &program.objects[page];
    let def = object.page.as_ref()?;
    let rec = object.rec_slot?;
    let control = def.controls.get(scan)?;
    let (ir::Binding::Var(input), [(name, trigger)]) = (&control.binding, control.triggers.as_slice()) else {
        return None;
    };
    if name != "onvalidate"
        || object.globals[*input].ty != RtType::Text(Some(20))
        || object.app != program.objects[table].app
    {
        return None;
    }
    let statements = code_stmts(program, page, *trigger);
    let (call, refresh) = match statements.as_slice() {
        [s] => (*s, false),
        [s, update] if is_curr_page_update_with(update, def.curr_page_slot, Some(false)) => (*s, true),
        _ => return None,
    };
    let ir::Stmt::Expr(ir::Expr::Call {
        object: local,
        routine,
        instance: None,
        args,
        try_call: false,
    }) = call
    else {
        return None;
    };
    if *local != page || !args.is_empty() || !object.routines[*routine].local {
        return None;
    }
    let helper = code_stmts(program, page, *routine);
    let [
        ir::Stmt::Expr(ir::Expr::Call {
            object: store,
            routine: apply,
            instance: Some(instance),
            args,
            try_call: false,
        }),
    ] = helper.as_slice()
    else {
        return None;
    };
    let ir::Expr::Load(ir::Place::Local(slot)) = instance.unconverted() else {
        return None;
    };
    if object.routines[*routine].locals.get(*slot)?.ty != RtType::Codeunit(*store as u32)
        || !matches!(args.as_slice(), [ir::Arg::Ref(ir::Place::Global(actual)), ir::Arg::Value(text)]
            if *actual == rec && matches!(text.unconverted(), ir::Expr::Load(ir::Place::Global(var)) if var == input))
        || program.objects[*store].app != object.app
    {
        return None;
    }
    stored_header_lookup(program, *store, *apply, table, key).map(|field| (field, refresh))
}

fn assigns_blank_key(program: &ir::Program, table: usize, key: usize) -> bool {
    let Some(rec) = program.objects[table].rec_slot else {
        return false;
    };
    let body = code_stmts(program, table, 0);
    let [ir::Stmt::If(ir::Expr::Binary(ir::BinOp::Eq, field, blank), then, otherwise)] = body.as_slice() else {
        return false;
    };
    let is_key =
        |place: &ir::Place| matches!(place, ir::Place::Field(base, f) if **base == ir::Place::Global(rec) && *f == key);
    otherwise.is_empty()
        && matches!(field.unconverted(), ir::Expr::Load(p) if is_key(p))
        && matches!(blank.unconverted(), ir::Expr::Const(ir::Const::Text(v)) if v.is_empty())
        && matches!(without_pos(then).as_slice(), [ir::Stmt::Assign(p, value)]
            if is_key(p) && matches!(value.unconverted(), ir::Expr::Const(ir::Const::Text(v)) if !v.is_empty()))
}

fn stored_header_lookup(program: &ir::Program, store: usize, apply: usize, table: usize, key: usize) -> Option<usize> {
    let target = &program.objects[store];
    let sub = target.routines.get(apply)?;
    let [header, text] = sub.locals.as_slice() else {
        return None;
    };
    if target.kind != ir::ObjKind::Codeunit
        || !target.properties.is_empty()
        || sub.params != 2
        || sub.by_var != [true, false]
        || !sub.attributes.is_empty()
        || header.ty != RtType::Record(table as u32, false)
        || text.ty != RtType::Text(Some(20))
    {
        return None;
    }
    let body = code_stmts(program, store, apply);
    let [
        ir::Stmt::If(ir::Expr::Unary(ir::UnOp::Not, get), then, otherwise),
        ir::Stmt::Assign(ir::Place::Field(dest, field), value),
        ir::Stmt::Expr(ir::Expr::Builtin {
            id: modify,
            receiver,
            args: modify_args,
            ..
        }),
    ] = body.as_slice()
    else {
        return None;
    };
    let on_header = |r: &Option<Box<ir::Arg>>| {
        matches!(
            r.as_deref(),
            Some(ir::Arg::Ref(ir::Place::Local(0)) | ir::Arg::Value(ir::Expr::Load(ir::Place::Local(0))))
        )
    };
    let lookup = matches!(get.unconverted(), ir::Expr::Builtin { id, receiver, args, .. }
        if *id == ids::RECORD_GET_1 && on_header(receiver)
            && matches!(args.as_slice(), [ir::Arg::Value(v)] if matches!(v.unconverted(),
                ir::Expr::Load(ir::Place::Field(base, f)) if **base == ir::Place::Local(0) && *f == key)));
    let missing = matches!(without_pos(then).as_slice(), [
        ir::Stmt::Expr(ir::Expr::Builtin { id, args, .. })
    ] if matches!(*id, ids::DIALOG_ERROR_1 | ids::DIALOG_ERROR_2)
        && matches!(args.as_slice(), [ir::Arg::Value(msg)] if matches!(msg.unconverted(), ir::Expr::Const(ir::Const::Text(_)))));
    (lookup
        && missing
        && otherwise.is_empty()
        && **dest == ir::Place::Local(0)
        && *field != key
        && matches!(value.unconverted(), ir::Expr::Load(ir::Place::Local(1)))
        && *modify == ids::RECORD_MODIFY_1
        && on_header(receiver)
        && modify_args.is_empty())
    .then_some(*field)
}
