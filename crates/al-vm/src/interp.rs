//! Helpers the bytecode calls: `read`, `write` (places, with their index registers), `element`,
//! `write_char`, `finish_call`, `call_site`, `run_native` (by-reference write-back,
//! `fit_ref_number`), `vm_class_call`, `binary_op`, `unary_op`, `set_curr_field_no`, `clear_all`,
//! `application_area`, constants.
use super::*;
use crate::blob_transfer::{BlobMove, FieldKind, Holder};
use crate::clear_all_reset::TempRecords;
use crate::platform::relation_field_no_readers::relation_field_no_value_read;
use crate::var_option::Store;
use al_builtins::builtin_id::BuiltinId;

/// The start of the refusal of an index with fewer positions than the array has dimensions.
const ROW_REFUSAL: &str = "a row of a ";

impl Session {
    /// An index of a place: the compiler evaluated the expression into a register (or it is a constant).
    fn index_value(e: &ir::Expr, f: &Frame) -> Result<Value, Signal> {
        match e {
            ir::Expr::Load(ir::Place::Local(i)) => Ok(f.locals[*i].clone()),
            ir::Expr::Const(c) => Ok(constant(c)),
            _ => Err(Signal::Unsupported(
                "an index expression the compiler did not evaluate ahead".into(),
            )),
        }
    }

    pub(crate) fn restore_pos(&mut self, pos: Option<u32>) {
        if let (Some(p), Some(top)) = (pos, self.call_stack.last_mut()) {
            top.pos = p;
        }
    }

    /// A builtin the VM runs itself (`Codeunit.Run`, `Xmlport.*`, `Report.*`, `FilterPageBuilder.*`, `RequestPage.Update`,
    /// `Database.IsInWriteTransaction`) on evaluated operands. Used by the bytecode.
    /// arm is the same chain kept inline.
    #[allow(clippy::too_many_arguments)]
    pub(crate) fn vm_class_call(
        &mut self,
        id: al_builtins::builtin_id::BuiltinId,
        class: al_builtins::builtin_id::Class,
        recv: Option<Value>,
        receiver: Option<&ir::Arg>,
        values: Vec<Value>,
        ret_used: bool,
        f: &mut Frame,
    ) -> Result<Value, Signal> {
        use al_builtins::builtin_id::{Class, ids};
        if id == ids::DATABASE_ISINWRITETRANSACTION_1 {
            return Ok(Value::Boolean(self.in_write_transaction()?));
        }
        if class == Class::Xmlport {
            return self.xmlport_builtin(id, recv, &values, ret_used);
        }
        if id == ids::REQUESTPAGE_UPDATE_1 {
            return self.request_page_update(&values);
        }
        if matches!(
            id,
            ids::REQUESTPAGE_EDITABLE_1
                | ids::REQUESTPAGE_LOOKUPMODE_1
                | ids::REQUESTPAGE_OBJECTID_1
                | ids::REQUESTPAGE_ACTIVATE_1
        ) {
            return self.request_page_member(id, &values, &f.instance);
        }
        if id == ids::REQUESTPAGE_CAPTION_1 {
            return self.request_page_caption(&values, &f.instance);
        }
        if class == Class::Report {
            self.ret_used = ret_used;
            let fresh = matches!(&recv, Some(Value::Codeunit(rc)) if self.report_variable_fresh(rc, receiver, f));
            return self.report_call(id, recv, &values, f.instance.clone(), fresh);
        }
        if class == Class::FilterPageBuilder {
            return self.filter_page_builder_op(id, recv, &values, ret_used);
        }
        // The receiver moves into the Run, so the run instance's reference count is the one of main.
        match recv {
            Some(Value::Codeunit(rc)) if id == ids::CODEUNIT_RUN_1 => {
                self.codeunit_run_noting_caller(rc, receiver, &values, ret_used, f)
            }
            None if id == ids::CODEUNIT_RUN_3 => self.codeunit_run_by_id_noting_caller(&values, ret_used, f),
            recv => self.codeunit_run(id, recv, &values, ret_used),
        }
    }

    /// Runs the native of a builtin on evaluated operands and writes the by-reference ones back.
    #[allow(clippy::too_many_arguments)]
    #[inline(never)]
    pub(crate) fn run_native(
        &mut self,
        native: al_builtins::native::NativeFn,
        id: BuiltinId,
        class: al_builtins::builtin_id::Class,
        receiver: Option<&ir::Arg>,
        args: &[ir::Arg],
        mut recv: Option<Value>,
        mut values: Vec<Value>,
        ret_used: bool,
        f: &mut Frame,
    ) -> Result<Value, Signal> {
        self.ret_used = ret_used;
        // The variable a KeyRef method is called on, for `keyref_unassigned_measured`; cleared once the native returns.
        let keyref_call = matches!(
            recv,
            Some(Value::Library(al_builtins::library_kind::LibraryKind::KeyRef, _))
        );
        if keyref_call {
            self.keyref_receiver_local = self.keyref_receiver_measured(receiver, f);
        }
        // A background task this call enqueued runs once the call wrote its arguments back; one that a call further out
        // enqueued waits for that call.
        let drain_pending = self.pages.bg_drain_after_call.is_some();
        let before = crate::var_decimal_field::field_receiver_before(receiver, recv.as_ref());
        let ret = al_builtins::conv::option_field_variant::call_on_receiver(native, self, recv.as_mut(), &mut values);
        if keyref_call {
            self.keyref_receiver_local = false;
        }
        let ret = match ret {
            Err(e @ Signal::Error(_)) if al_builtins::moduleinfo::writes_var_on_error(id) => {
                self.builtin_write_back(id, class, None, args, &mut values, drain_pending, f)?;
                return Err(e);
            }
            r => r?,
        };
        let back = match (receiver, recv) {
            (Some(ir::Arg::Ref(p)), Some(v)) => {
                let unchanged = before.is_some_and(|b| b.identical(&v));
                Some((p, v, unchanged))
            }
            _ => None,
        };
        let args = match crate::var_decimal_field::answered_without_store(id, &ret) {
            true => self.unstored_operands(args, f)?,
            false => args,
        };
        self.builtin_write_back(id, class, back, args, &mut values, drain_pending, f)?;
        self.return_vec(values);
        Ok(ret)
    }

    /// What every builtin call does after its native returned: the surrogate audit (ADR-068 item 3: a builtin that read a
    /// text with half of a surrogate pair without an audit refuses), the write-back of the receiver (`recv`, when it is by
    /// reference) and of the by-reference operands, then the background task the call enqueued (`drain_pending` says one
    /// further out was already waiting). Shared by `run_native` and `run_stream_builtin`.
    #[allow(clippy::too_many_arguments)]
    pub(crate) fn builtin_write_back(
        &mut self,
        id: BuiltinId,
        class: al_builtins::builtin_id::Class,
        recv: Option<(&ir::Place, Value, bool)>,
        args: &[ir::Arg],
        values: &mut [Value],
        drain_pending: bool,
        f: &mut Frame,
    ) -> Result<(), Signal> {
        al_builtins::text::check_unaudited()?;
        if f.bound_fields.is_some() {
            self.var_decimal_builtin_back(id, args, values, f)?;
        }
        if let Some((p, v, unchanged)) = recv {
            let how = if unchanged {
                Store::HandedBack
            } else {
                Store::Builtin(id)
            };
            self.write_native_back(p, v, f, id, how)?;
        }
        if !f.declared_reports.is_empty() {
            Self::forget_declared_reports(args, f);
        }
        for (a, slot) in args.iter().zip(values.iter_mut()) {
            if let ir::Arg::Ref(p) = a {
                self.note_by_ref_write(p, f)?;
                let v = std::mem::replace(slot, Value::Null);
                self.native_arg_back(p, v, id, class, f)?;
            }
        }
        if !drain_pending && self.pages.bg_drain_after_call.is_some() {
            self.bg_drain_after_call()?;
        }
        Ok(())
    }

    /// The write-back of by-reference argument `p` of builtin `id` once its native left `v` there.
    #[inline]
    pub(crate) fn native_arg_back(
        &mut self,
        p: &ir::Place,
        v: Value,
        id: BuiltinId,
        class: al_builtins::builtin_id::Class,
        f: &mut Frame,
    ) -> Result<(), Signal> {
        // A value `stored_as_is` that `InStream.Read` left for a local (a Byte read loop) goes in as it is: it is no rendered
        // text, `fit_stream_read` fits only a text, `cleared_array` changes only an array and `write_as` stores it as it is
        // (an Option is not `stored_as_is`).
        if class == al_builtins::builtin_id::Class::InStreamRead
            && let ir::Place::Local(i) = p
            && stored_as_is(&v)
        {
            f.locals[*i] = v;
            return Ok(());
        }
        let v = self.rendered_into_place(p, v, f)?;
        let v = if class == al_builtins::builtin_id::Class::InStreamRead {
            self.fit_stream_read(p, v, f)?
        } else {
            self.fit_ref_number(p, v, f)?
        };
        self.write_native_back(p, v, f, id, Store::Builtin(id))
    }

    /// A number a builtin stored in a by-reference argument takes the declared number type of the variable, as an assignment
    /// does (`List of [BigInteger].Get(1, I)` leaves an Integer in `I`; an overflow raises the error of the conversion).
    #[inline]
    fn fit_ref_number(&self, p: &ir::Place, v: Value, f: &Frame) -> Result<Value, Signal> {
        // A text a builtin stores in a bounded Text or Code variable is checked against its length, as an assignment is
        // (corpus:"LT JsT WriteTo Streams"/WriteToTextVariants `writeto_text10_overflow`).
        if let Value::Text(t) = &v {
            if let Some(ty @ (RtType::Text(Some(_)) | RtType::Code(Some(_)))) = self.place_ty(p, f) {
                if let RtType::Text(Some(m)) | RtType::Code(Some(m)) = ty {
                    if t.chars().count() > *m as usize {
                        return al_builtins::ops::convert(v, ty);
                    }
                }
            }
            return Ok(v);
        }
        if !matches!(v, Value::Integer(_) | Value::BigInteger(_) | Value::Decimal(_)) {
            return Ok(v);
        }
        let Some(ty) = self.place_ty(p, f) else {
            return Ok(v);
        };
        let same = matches!(
            (&v, ty),
            (Value::Integer(_), RtType::Integer)
                | (Value::BigInteger(_), RtType::BigInteger)
                | (Value::Decimal(_), RtType::Decimal)
        );
        if same || !matches!(ty, RtType::Integer | RtType::BigInteger | RtType::Decimal) {
            return Ok(v);
        }
        al_builtins::ops::convert(v, ty)
    }

    /// What `InStream.Read` stores in a Text or Code variable: a Code takes the characters
    /// upper-cased and cut to its length without an error (corpus:"Probe Json Stream Bytes":
    /// InStreamRead_Text_ReturnValueIsLength reads `toolongvalueforcode` into a Code[10] and gets
    /// `TOOLONGVAL`). A Text that is too short for the characters is not pinned.
    pub(crate) fn fit_stream_read(&mut self, p: &ir::Place, v: Value, f: &mut Frame) -> Result<Value, Signal> {
        // Only a text is fitted; the type of the variable is not looked up for the other reads (a Byte read loop).
        if !matches!(v, Value::Code(_) | Value::Text(_)) {
            return Ok(v);
        }
        match (&v, self.place_type(p, f)) {
            (Value::Code(t), RtType::Code(max)) => {
                let up = t.to_uppercase();
                Ok(Value::Code(match max {
                    Some(m) => up.chars().take(m as usize).collect(),
                    None => up.into(),
                }))
            }
            // A text longer than the variable, counted in UTF-16 units as AL counts, raises the length error of an assignment
            // (corpus:"LT Stream Utf8 Chars"/Utf8_Emoji_ReadVariants: an emoji, 2 units, read into a Text[1], with and
            // without a length).
            (Value::Text(t), RtType::Text(Some(m))) if t.utf16_len() > m as usize => {
                if t.has_lone() {
                    return Err(Signal::Unsupported(
                        "the length error of a text that holds half of a surrogate pair (not pinned)".into(),
                    ));
                }
                al_builtins::native::raise(
                    format!(
                        "The length of the string is {}, but it must be less than or equal to {m} characters. Value: {}",
                        t.utf16_len(),
                        ops::shown_in_length_error(t)
                    ),
                    "StringLengthExceeded",
                )
            }
            _ => Ok(v),
        }
    }

    /// `Rec.CurrFieldNo := n`: the field number a TestPage write is validating on this record.
    pub(crate) fn set_curr_field_no(&mut self, rec: Value, n: Value) -> Result<Value, Signal> {
        let Value::Record(rec) = rec else {
            return Err(Signal::Unsupported("CurrFieldNo of something that is no record".into()));
        };
        let Value::Integer(n) = n else {
            return Err(Signal::Unsupported("CurrFieldNo := a value that is no Integer".into()));
        };
        match self
            .pages
            .curr_field_no
            .iter_mut()
            .rev()
            .find(|(w, _)| std::ptr::eq(w.as_ptr(), Rc::as_ptr(&rec)))
        {
            Some(entry) => entry.1 = n,
            None => {
                // Entries of dropped records are dead; forget them before adding one.
                self.pages.curr_field_no.retain(|(w, _)| w.strong_count() > 0);
                self.pages.curr_field_no.push((Rc::downgrade(&rec), n));
            }
        }
        Ok(Value::Null)
    }

    /// `Rec.CurrFieldNo`.
    pub(crate) fn curr_field_no(&self, rec: Value) -> Result<Value, Signal> {
        let Value::Record(rec) = rec else {
            return Err(Signal::Unsupported("CurrFieldNo of something that is no record".into()));
        };
        Ok(Value::Integer(self.curr_field_of(&rec)))
    }

    /// `ClearAll()` resets every global variable of the running object to its default;
    /// locals are untouched (docs/probes-needed.md "ClearAll"). In a codeunit with a TableNo,
    /// a table and a page the record stays as it is and so does the page itself
    /// (session-system/TestClearAllTransactionTypeContracts.al:224-285, BC 27.5); a table extension too, with the base table
    /// (`clear_all_other_table_instances`), and a page extension with the base page (`clear_all_base_page`). Any other object
    /// kind is refused.
    pub(crate) fn clear_all(&mut self, f: &Frame) -> Result<Value, Signal> {
        let object = f.instance.borrow().object as usize;
        let engine = self.engine.clone();
        let o = &engine.program.objects[object];
        let keep: Vec<usize> = match o.kind {
            al_ir::ObjKind::Codeunit | al_ir::ObjKind::Table => o.rec_slot.into_iter().collect(),
            // A table extension keeps its record, fields and filters, as a table does (corpus:"LT CY ClearAll Extensions":
            // 137-162, corpus:"Probe ClearAll Key Hyperlink"/ClearAll_InTableExtension_WhatIsCleared); the base table's globals are reset below.
            al_ir::ObjKind::TableExtension => o.rec_slot.into_iter().chain(o.xrec_slot).collect(),
            // A page extension keeps Rec, xRec and CurrPage, as a page does; the base page's globals are reset below
            // (`clear_all_base_page`, pages/extensions/CyClearAllExtensions.al:166-193).
            al_ir::ObjKind::PageExtension => o
                .rec_slot
                .into_iter()
                .chain(o.xrec_slot)
                .chain(o.globals.iter().position(|g| g.name == "CurrPage"))
                .collect(),
            al_ir::ObjKind::Page => o
                .rec_slot
                .into_iter()
                .chain(o.page.as_ref().map(|p| p.curr_page_slot))
                .collect(),
            // A report resets every global: the data items' records and their filters, the request page's variables,
            // plain codeunit variables; a SingleInstance codeunit keeps its state. Called in OnInitReport, OnPreReport,
            // OnPreDataItem, OnAfterGetRecord, OnPostReport or a procedure they call (corpus
            // report/lt-clearall-report/ClearAllReport{Init,Pre,Post}Report.al and ...Procedure.al,
            // corpus:"LT P128 ClearAll Tests", corpus:"LT P135 ClearAll Report Tests").
            al_ir::ObjKind::Report => Vec::new(),
            _ => {
                return Err(Signal::unsupported(format!("ClearAll in a {} (not pinned)", o.kind)));
            }
        };
        let table_like = matches!(o.kind, al_ir::ObjKind::Table | al_ir::ObjKind::TableExtension);
        let page_ext = o.kind == al_ir::ObjKind::PageExtension;
        let own = self.clear_all_unwatched(&f.instance, f)?;
        let globals = f.instance.borrow().globals.clone();
        let site = crate::clear_shared_codeunit::ClearAllSite {
            instance: &f.instance,
            object: f.object,
            routine: f.routine,
            locals: &f.locals,
            globals: &globals,
        };
        // A bound store with temporary rows in a measured cell is reset in place by `clear_all_in_place`.
        let in_place: Vec<usize> = keep
            .iter()
            .copied()
            .chain(self.bound_temp_stores(object, &site, &keep))
            .collect();
        let bound = self.clear_all_bound_globals(&globals, &in_place, Some(object))?;
        let mut keep: Vec<usize> = keep.into_iter().chain(bound).collect();
        keep.extend(self.clear_all_in_place(object, &site, &keep)?);
        let kept_tables = self.clear_all_temp_arrays(object, &globals, &keep)?;
        self.marked_wrote(&f.instance);
        self.clear_all_store(own, &keep, TempRecords::KeepTables(&kept_tables))?;
        if table_like {
            return self.clear_all_other_table_instances(f);
        }
        if page_ext {
            return self.clear_all_base_page(f);
        }
        // ClearAll in a page resets the globals of its page extensions too: a flag an extension set in its OnOpenPage reads
        // false in the extension's OnAfterGetRecord once the base page's OnAfterGetRecord called ClearAll, for a base page of the
        // same app and of another (corpus:"LT CE Page Ext Tests"/ClearAll_InOwnBasePage_ExtensionGlobal, corpus:"LT CE Page Ext Tests"/ClearAll_InBaseAppPage_ExtensionGlobal
        // ClearAll_InBaseAppPage_ExtensionGlobal). The extension's Rec, xRec and CurrPage stay, as the page's own do.
        let engine = self.engine.clone();
        let o = &engine.program.objects[object];
        if o.kind == al_ir::ObjKind::Page {
            let curr = o.page.as_ref().map(|p| p.curr_page_slot);
            let st = curr.and_then(|c| match &f.instance.borrow().globals[c] {
                Value::TestPage(st) => Some(crate::pages::st_of(st).clone()),
                _ => None,
            });
            if let Some(st) = st {
                let exts = st.borrow().ext_instances.clone();
                for (e, ext) in exts {
                    let eo = &engine.program.objects[e];
                    let keep: Vec<usize> = eo
                        .rec_slot
                        .into_iter()
                        .chain(eo.xrec_slot)
                        .chain(eo.globals.iter().position(|g| g.name == "CurrPage"))
                        .collect();
                    let unwatched = self.clear_all_unwatched(&ext, f)?;
                    let ext_globals = ext.borrow().globals.clone();
                    self.clear_all_bound_globals(&ext_globals, &keep, None)?;
                    // A temporary record of an extension is not pinned (see above): refused.
                    let temp = TempRecords::Refuse(
                        "ClearAll in a page whose extension has a global temporary record (not pinned)",
                    );
                    self.clear_all_store(unwatched, &keep, temp)?;
                }
            }
        }
        Ok(Value::Null)
    }

    /// The globals (not in `keep`) that `ClearAll()` leaves pointing at their instance because the instance is bound by
    /// `BindSubscription`. Real BC keeps the bound instance in the variable and its binding, and resets the instance's own
    /// globals (the file header of corpus:"EVT BindSub ClearAll Tests", ClearAll_HolderWithBoundGlobal_Binding corpus:"EVT BindSub ClearAll Tests"/ClearAll_HolderWithBoundGlobal_Binding and
    /// ClearAll_TestCodeunitWithBoundGlobal_Binding corpus:"EVT BindSub ClearAll Tests"/ClearAll_TestCodeunitWithBoundGlobal_Binding; al-runner issue 6974).
    /// Pinned only for a codeunit's global (`owner` Some) whose bound instance has no TableNo record and only Text globals
    /// (the probe's subscriber "LT BSK Manual" has one global, `Tag: Text`, corpus:"LT BSK Manual").
    /// Everything else is refused: an array of codeunits, a page extension's global (`owner` None), a bound instance with
    /// a TableNo record, or with a global of any other kind (records, temporary records, codeunits, arrays, numbers, ...);
    /// one whose temporary table holds rows names its shape (`Session::bound_temp_rows_refusal`).
    fn clear_all_bound_globals(
        &mut self,
        globals: &[Value],
        keep: &[usize],
        owner: Option<usize>,
    ) -> Result<Vec<usize>, Signal> {
        let refuse = || {
            Err(Signal::Unsupported(
                "ClearAll of this global codeunit variable whose instance is bound by BindSubscription (not pinned)"
                    .into(),
            ))
        };
        let mut kept = Vec::new();
        for (i, v) in globals.iter().enumerate() {
            if keep.contains(&i) || !self.holds_bound_codeunit(v) {
                continue;
            }
            let Value::Codeunit(rc) = v else { return refuse() };
            let Some(owner) = owner else { return refuse() };
            if let Some(refusal) = self.bound_temp_rows_refusal(owner, i, v) {
                return Err(refusal);
            }
            let object = rc.borrow().object as usize;
            let engine = self.engine.clone();
            let o = &engine.program.objects[object];
            if o.rec_slot.is_some() {
                return Err(Signal::Unsupported(
                    "ClearAll of a global codeunit variable whose bound instance has a TableNo record (not pinned)"
                        .into(),
                ));
            }
            if o.globals.iter().any(|g| !matches!(g.ty, RtType::Text(_))) {
                return Err(Signal::Unsupported(
                    "ClearAll of a global codeunit variable whose bound instance has a global that is not Text (not pinned)"
                        .into(),
                ));
            }
            let fresh = self.cleared_slot_defaults(&o.globals);
            let mut b = rc.borrow_mut();
            for (k, nv) in fresh.into_iter().enumerate() {
                if k < b.globals.len() {
                    b.globals[k] = nv;
                }
            }
            kept.push(i);
        }
        Ok(kept)
    }

    /// The rest of `ClearAll()` in a table or a table extension: the globals of the other instances of the record
    /// variable are reset as well, except their `Rec` and `xRec`. In a table extension the base table's globals go
    /// (corpus:"LT CY ClearAll Extensions"/CY_ClearAll_InTableExtension_And_BaseTable `in ext: base glob` 0); in the base table the extension's
    /// globals go (corpus:"LT CY ClearAll Extensions"/CY_ClearAll_InTableExtension_And_BaseTable `in base: ext glob` 0, corpus:"Probe ClearAll Key Hyperlink"/ClearAll_InTableExtension_WhatIsCleared).
    /// Only one extension with globals is pinned: a second one, or a global temporary record there, is refused.
    fn clear_all_other_table_instances(&mut self, f: &Frame) -> Result<Value, Signal> {
        let own = f.instance.borrow().object as usize;
        let engine = self.engine.clone();
        let objects = &engine.program.objects;
        let Some(Value::Record(rec)) = objects[own]
            .rec_slot
            .and_then(|s| f.instance.borrow().globals.get(s).cloned())
        else {
            return Ok(Value::Null);
        };
        let slots = |o: usize| -> Vec<usize> { objects[o].rec_slot.into_iter().chain(objects[o].xrec_slot).collect() };
        let others: Vec<(usize, Rc<RefCell<Instance>>)> = rec
            .borrow()
            .globals
            .instances()
            .into_iter()
            .filter(|(_, i)| !Rc::ptr_eq(i, &f.instance))
            .map(|(o, i)| (o as usize, i))
            .filter(|(o, _)| (0..objects[*o].globals.len()).any(|g| !slots(*o).contains(&g)))
            .collect();
        let exts = others
            .iter()
            .filter(|(o, _)| objects[*o].kind == al_ir::ObjKind::TableExtension)
            .count();
        let own_ext = objects[own].kind == al_ir::ObjKind::TableExtension;
        if exts > usize::from(!own_ext) {
            return Err(Signal::Unsupported(
                "ClearAll in a table or table extension while a second extension of the table holds globals (not pinned)".into(),
            ));
        }
        for (o, inst) in others {
            let unwatched = self.clear_all_unwatched(&inst, f)?;
            let temp = TempRecords::Refuse(
                "ClearAll in a table or table extension whose other part has a global temporary record (not pinned)",
            );
            self.clear_all_store(unwatched, &slots(o), temp)?;
        }
        Ok(Value::Null)
    }

    /// `ApplicationArea()` reads the session's areas, `ApplicationArea(Text)` sets them
    /// (corpus:"PAA Area Control Tests").
    pub(crate) fn application_area(&mut self, set: Option<Value>) -> Result<Value, Signal> {
        match set {
            None => Ok(Value::Text(self.application_areas.clone().into())),
            Some(Value::Text(t) | Value::Code(t)) => {
                // Tags are `#` and letters or digits, separated by commas (corpus:"LT PlT Session":
                // ApplicationArea_SetTwiceAndInvalid); whether a well-formed tag exists is not pinned.
                let well_formed = t.split(',').all(|tag| {
                    let tag = tag.trim();
                    tag.strip_prefix('#')
                        .is_some_and(|n| !n.is_empty() && n.chars().all(|c| c.is_ascii_alphanumeric()))
                });
                if !t.is_empty() && !well_formed {
                    return Err(Signal::Error(Box::new(al_builtins::native::AlError {
                        message: format!(
                            "'{t}' is not a valid value for the APPLICATIONAREA function parameter.\\\\    The value must be a text string that contains one or more application area tags.\\    A tag must start with # and can be followed by any combination of letters (Aa-Zz) and numbers (0-9).\\    Use a comma to separate multiple tags. Example: #Basic,#Suite"
                        ),
                        code: "Argument".into(),
                        call_stack: String::new(),
                        ..Default::default()
                    })));
                }
                self.application_areas = t.to_string();
                Ok(Value::Null)
            }
            Some(other) => Err(Signal::unsupported(format!("ApplicationArea({})", other.describe()))),
        }
    }

    /// What `CurrFieldNo` reads on `rec`: the field number a TestPage write is validating on this
    /// record, 0 anywhere else (testpage/TestPageCurrFieldNo_Tests.al:36-123).
    pub(crate) fn curr_field_of(&self, rec: &Rc<RefCell<RecordState>>) -> i32 {
        self.pages
            .curr_field_no
            .iter()
            .rev()
            .find(|(w, _)| std::ptr::eq(w.as_ptr(), Rc::as_ptr(rec)))
            .map_or(0, |(_, n)| *n)
    }

    /// `Text[i]`: the UTF-16 code unit at position `i`.
    #[inline]
    pub(crate) fn char_at(t: &al_builtins::text::Txt, i: i64) -> Result<Value, Signal> {
        // corpus:"PA Scalar Contracts"/TextChar_AssignByIndex: position 0 and below raise, a position after
        // the last character reads as the character 0, however far past it is (corpus:"LT TxA Index 1"
        // Index_Read_Variable: `T[7]`, `T[100]`, `E[1]`).
        if i < 1 {
            return al_builtins::native::raise(
                format!(
                    "The value of INDEXING parameter 1 is outside of the permitted range. The current value is: {i}. The permitted range is: from 1 to 2,147,483,647."
                ),
                "OutsidePermittedRange",
            );
        }
        if t.is_ascii() {
            // No copy of a long text for each character read.
            return match t.as_bytes().get(i as usize - 1) {
                Some(u) => Ok(Value::Char(u16::from(*u))),
                None => Ok(Value::Char(0)),
            };
        }
        // A lone half reads as itself (ADR-068; text/CrTextLeads.al:425-442 through the corpus's `Codes`,
        // corpus:"LT TxA Index 1"/LT_BU_Index_SurrogatePairs).
        let units: Vec<u16> = t.units();
        match units.get(i as usize - 1) {
            Some(u) => Ok(Value::Char(*u)),
            None => Ok(Value::Char(0)),
        }
    }

    /// The items a `foreach` runs over (a List, a JSON array or an XPath result).
    pub(crate) fn foreach_items(coll: Value) -> Result<Vec<Value>, Signal> {
        Ok(match coll {
            Value::List(l) => l.borrow().to_vec(),
            // A Text or Code visits its UTF-16 code units, one Char each, in order; the text is read once, so an assignment
            // inside the loop changes nothing about the visits (corpus:"LT Foreach Text"/Foreach_Text_Char_Order,
            // Foreach_Text_Char_Sources, Foreach_Text_ModifyDuringLoop; a Text[1] variable: Foreach_Text_Text1_Variable).
            // A lone half is visited as itself (ADR-068; corpus:"LT Foreach Text"/Foreach_Text_SurrogatePair).
            Value::Text(t) | Value::Code(t) if !t.has_marker() => t.units().into_iter().map(Value::Char).collect(),
            // The nodes an XPath query found (corpus:"Test Report FlowField Column").
            other => match al_builtins::json::array_items(&other).or_else(|| al_builtins::xml::node_list_items(&other))
            {
                Some(items) => items,
                None => return Err(Signal::unsupported(format!("foreach over {}", other.describe()))),
            },
        })
    }

    /// A binary operator on two evaluated operands.
    #[inline(always)]
    pub(crate) fn binary_op(op: ir::BinOp, l: &Value, r: &Value) -> Result<Value, Signal> {
        use ir::BinOp as B;
        if matches!(l, Value::SqlCount(_) | Value::TextConst(..) | Value::CaptionedOption(_))
            || matches!(r, Value::SqlCount(_) | Value::TextConst(..) | Value::CaptionedOption(_))
        {
            return Self::special_operand_op(op, l, r);
        }
        Ok(match op {
            B::Add => ops::arith(ops::Arith::Add, l, r)?,
            B::Sub => ops::arith(ops::Arith::Sub, l, r)?,
            B::Mul => ops::arith(ops::Arith::Mul, l, r)?,
            B::Div => ops::arith(ops::Arith::Div, l, r)?,
            B::IntDiv => ops::arith(ops::Arith::IntDiv, l, r)?,
            B::Mod => ops::arith(ops::Arith::Mod, l, r)?,
            B::And => Value::Boolean(ops::truthy(l)? & ops::truthy(r)?),
            B::Or => Value::Boolean(ops::truthy(l)? | ops::truthy(r)?),
            B::Xor => Value::Boolean(ops::truthy(l)? ^ ops::truthy(r)?),
            B::Eq => Value::Boolean(ops::equal_operator(l, r)?),
            B::Ne => Value::Boolean(ops::compare_operator(l, r, false)? != Ordering::Equal),
            B::Lt => Value::Boolean(ops::compare_operator(l, r, true)? == Ordering::Less),
            B::Le => Value::Boolean(ops::compare_operator_or_equal(l, r)? != Ordering::Greater),
            B::Gt => Value::Boolean(ops::compare_operator(l, r, true)? == Ordering::Greater),
            B::Ge => Value::Boolean(ops::compare_operator_or_equal(l, r)? != Ordering::Less),
            B::DotNetEq => Value::Boolean(dotnet::dotnet_equal(l, r)?),
            B::DotNetNe => Value::Boolean(!dotnet::dotnet_equal(l, r)?),
            B::DotNetLt => Value::Boolean(dotnet::dotnet_order(l, r)? == Ordering::Less),
            B::DotNetLe => Value::Boolean(dotnet::dotnet_order(l, r)? != Ordering::Greater),
            B::DotNetGt => Value::Boolean(dotnet::dotnet_order(l, r)? == Ordering::Greater),
            B::DotNetGe => Value::Boolean(dotnet::dotnet_order(l, r)? != Ordering::Less),
        })
    }

    /// An operator with a SQL counter value, a TextConstant or a captioned Option field a Variant held on either side. Such an
    /// operand is read first (`al_builtins::conv::text_constant`: a Label is its Text, a TextConst is refused, a captioned
    /// Option field is the Option with its member names).
    #[cold]
    #[inline(never)]
    fn special_operand_op(op: ir::BinOp, l: &Value, r: &Value) -> Result<Value, Signal> {
        use al_builtins::conv::text_constant::{Reader, read};
        let held = |v: &Value| matches!(v, Value::TextConst(..) | Value::CaptionedOption(_));
        if held(l) || held(r) {
            let l = read(l.clone(), Reader::Operator)?;
            let r = read(r.clone(), Reader::Operator)?;
            return Self::binary_op(op, &l, &r);
        }
        Self::sql_count_op(op, l, r)
    }

    /// An operator with a SQL counter value on either side (`al_builtins::sqlcount`).
    #[cold]
    #[inline(never)]
    fn sql_count_op(op: ir::BinOp, l: &Value, r: &Value) -> Result<Value, Signal> {
        use al_builtins::sqlcount::{Cmp, compare};
        use ir::BinOp as B;
        let cmp = match op {
            B::Eq => Cmp::Eq,
            B::Ne => Cmp::Ne,
            B::Lt => Cmp::Lt,
            B::Le => Cmp::Le,
            B::Gt => Cmp::Gt,
            B::Ge => Cmp::Ge,
            B::Add | B::Sub | B::Mul | B::Div | B::IntDiv | B::Mod => {
                let a = match op {
                    B::Add => ops::Arith::Add,
                    B::Sub => ops::Arith::Sub,
                    B::Mul => ops::Arith::Mul,
                    B::Div => ops::Arith::Div,
                    B::IntDiv => ops::Arith::IntDiv,
                    _ => ops::Arith::Mod,
                };
                return al_builtins::sqlcount::arith(a, l, r);
            }
            _ => return Err(al_builtins::sqlcount::refusal("an operator")),
        };
        compare(cmp, l, r).map(Value::Boolean)
    }

    /// A unary operator on an evaluated operand.
    #[inline(always)]
    pub(crate) fn unary_op(op: ir::UnOp, v: Value) -> Result<Value, Signal> {
        match op {
            ir::UnOp::Not => Ok(Value::Boolean(!ops::truthy(&v)?)),
            ir::UnOp::Plus => Ok(v),
            ir::UnOp::Neg => ops::arith(ops::Arith::Sub, &Value::Integer(0), &v).map(|r| match (&v, r) {
                (Value::Decimal(_), r) => r,
                (_, r) => r,
            }),
        }
    }

    /// [`Self::at_pos`] after the check of ADR-068 item 3: a read of a text with half of a surrogate pair by a reader that is
    /// not audited refuses before the next statement runs.
    #[inline]
    pub(crate) fn at_pos_checked(&mut self, p: u32) -> Result<(), Signal> {
        al_builtins::text::check_unaudited()?;
        self.at_pos(p);
        Ok(())
    }

    /// The statement at position `p` begins: the call stack, the profiler and coverage see it.
    #[inline(always)]
    pub(crate) fn at_pos(&mut self, p: u32) {
        self.profile_statement(p);
        if let Some(top) = self.call_stack.last_mut() {
            top.pos = p;
        }
        if self.coverage.code_coverage {
            self.coverage_hit(p);
        }
        if let Some((counts, touched)) = &mut self.coverage.coverage_counts {
            let i = p as usize;
            if counts.len() <= i {
                counts.resize(self.engine.program.positions.len().max(i + 1), 0);
            }
            if counts[i] == 0 {
                touched.push(p);
            }
            counts[i] += 1;
        }
    }

    /// An Option, Enum or Boolean bound of a `for` loop as the Integer it stands for. A loop over a Boolean
    /// (`for Stepwise := false to true do`, 27 Microsoft codeunits) runs for false and then for true, the variable
    /// holding the Boolean each round (registry entry for-boolean). Not pinned. Option bounds of an Integer loop take
    /// its type as an assignment does: the ordinal (Microsoft's "Library - Manufacturing" loops
    /// `for Day := FromDay to ToDay` with Option parameters; pinned by the corpus Option_InCaseAndLoopBounds,
    /// types/ for_to_option).
    #[inline(always)]
    pub(crate) fn for_bound(v: Value) -> Value {
        match v {
            Value::Option(o, _) | Value::Enum(_, o) => Value::Integer(o),
            Value::Boolean(b) => Value::Integer(i32::from(b)),
            v => v,
        }
    }

    /// The value the counter variable of a `for` loop holds in the round with counter `i`.
    #[inline(always)]
    pub(crate) fn for_counter(kind: ForKind, i: i64, slot_ty: &RtType) -> Result<Value, Signal> {
        if matches!(slot_ty, RtType::Date) {
            return Ok(date_of_key(i));
        }
        if kind.is_boolean {
            Ok(Value::Boolean(i != 0))
        } else if kind.is_integer
            && let Ok(n) = i32::try_from(i)
        {
            // What the conversion of a BigInteger into an Integer gives, without the Decimal in between; a counter
            // beyond Integer takes the general path, which reports it.
            Ok(Value::Integer(n))
        } else if let (Ok(o), RtType::Option(_) | RtType::Enum(_)) = (i32::try_from(i), slot_ty) {
            // An Option or Enum counter holds the ordinal of each round, a member the type lacks included (an enum with a gap
            // shows Red,Green,2,3,4,Blue), as variable or field, up or downto (types/date-time/
            // corpus:"LT ForOpt Option"/For_OptionField_AtoC, corpus:"LT ForOpt Option"/For_OptionVariable_Downto; corpus:"LT ForOpt Enum").
            Ok(match slot_ty {
                RtType::Enum(id) => Value::Enum(*id, o),
                _ => ops::convert(Value::Integer(o), slot_ty)?,
            })
        } else {
            ops::convert(Value::BigInteger(i), slot_ty)
        }
    }

    /// A call of a procedure: `instance` is the value the procedure is called on (`None`: the running object). `values` are the
    /// argument values the bytecode already computed.
    #[inline(never)]
    #[allow(clippy::too_many_arguments)]
    pub(crate) fn call_site(
        &mut self,
        object: usize,
        routine: usize,
        instance: Option<Value>,
        args: &[ir::Arg],
        values: Vec<Value>,
        try_call: bool,
        f: &mut Frame,
    ) -> Result<Value, Signal> {
        let mut lagged = None;
        let inst = match instance {
            None => f.instance.clone(),
            Some(v) => match v {
                // A procedure of a reportextension called through the report variable runs on the extension's
                // instance of that variable, which keeps the extension's globals and added data items
                // (reports/extensions/W3RpExtProcedures.al:ExtensionProcedure_*).
                Value::Codeunit(i)
                    if self.engine.program.objects[object].report_ext.is_some()
                        && i.borrow().object as usize != object =>
                {
                    self.report_extension_instance(&i, object)?
                }
                Value::Codeunit(i) => self.shared_instance(i),
                // A table procedure runs with the record as its Rec, on the record
                // variable's own globals (ADR-021).
                Value::Record(rc) => {
                    // The caller's xRec the procedure shares (`table_proc_xrec`: the page's, the field trigger's or the running
                    // call's), else none.
                    let proc_xrec = self.table_proc_xrec(object, &rc, f);
                    let caller_xrec = match &proc_xrec {
                        crate::records::ProcXrec::Shared(x) | crate::records::ProcXrec::SharedReadOnly(x) => {
                            Some(x.clone())
                        }
                        _ => None,
                    };
                    // Under a nested Validate the procedure may read the shared xRec, not change it: other values, another view
                    // (`XrecView`: filters, marks, key, sort), or a first assignment (the `assigned` mark set where it was clear,
                    // which `AreFieldsLoaded` reads) refuse on every way out.
                    let read_only = match &proc_xrec {
                        crate::records::ProcXrec::SharedReadOnly(x) => {
                            let xs = x.borrow();
                            Some((
                                x.clone(),
                                xs.fields.clone(),
                                crate::records::XrecView::of(&xs),
                                xs.assigned,
                            ))
                        }
                        _ => None,
                    };
                    let handle = Rc::as_ptr(&rc) as usize;
                    let filled_from =
                        matches!(proc_xrec, crate::records::ProcXrec::OfWriteCall(..)).then(|| rc.clone());
                    let (inst, saved) = self.enter_record(object, rc, caller_xrec.as_ref())?;
                    // A plain call: the procedure's xRec is the blank record `enter_record` made (`plain_proc_xrec`).
                    let plain = caller_xrec.is_none().then(|| {
                        let slot = self.engine.program.objects[object].xrec_slot?;
                        match &inst.borrow().globals[slot] {
                            Value::Record(x) => Some(x.clone()),
                            _ => None,
                        }
                    });
                    match (&proc_xrec, &plain) {
                        (crate::records::ProcXrec::PlainUnpinned(mark), Some(Some(x))) => {
                            x.borrow_mut().unpinned_buffer = Some(mark);
                        }
                        (crate::records::ProcXrec::PlainWith(fields), Some(Some(x))) => {
                            x.borrow_mut().fields.clone_from(fields);
                        }
                        (crate::records::ProcXrec::PlainMarked(fields, mark, read_under), Some(Some(x))) => {
                            let mut x = x.borrow_mut();
                            x.fields.clone_from(fields);
                            x.unpinned_buffer = Some(mark);
                            x.buffer_assumption = Some(*read_under);
                        }
                        (crate::records::ProcXrec::OfWriteCall(call, place), Some(Some(x))) => {
                            if let Some(rc) = &filled_from {
                                call.fill(x, rc, *place);
                            }
                        }
                        _ => {}
                    }
                    let pushed = if let Some(Some(x)) = plain {
                        self.plain_proc_xrec.push((handle, self.call_stack.len() + 1, x));
                        true
                    } else {
                        false
                    };
                    if let Some(x) = &caller_xrec {
                        self.shared_proc_xrec.push(x.clone());
                    }
                    let r = self.finish_call(object, routine, inst.clone(), args, values, try_call, f);
                    if pushed {
                        let left = self.plain_proc_xrec.pop();
                        self.left_rename_rest_call(left);
                    }
                    if caller_xrec.is_some() {
                        self.shared_proc_xrec.pop();
                    }
                    Self::leave_record(&inst, saved);
                    if let Some((x, fields, view, assigned)) = read_only {
                        let xs = x.borrow();
                        if (xs.assigned && !assigned)
                            || !crate::records::XrecView::of(&xs).same(&view)
                            || !Self::same_values(&xs.fields, &fields)
                        {
                            return Err(Signal::unsupported(crate::records::XREC_CHANGED_UNDER_NESTED_VALIDATE));
                        }
                    }
                    return r;
                }
                // A query procedure runs with the query it was called on as its own state.
                Value::Query(q) => self.query_instance(object, q),
                // The page a part shows (`CurrPage.<Part>.Page`), or a `Page` variable, which
                // is constructed at first use.
                Value::TestPage(st) => {
                    let st = crate::pages::into_st(st);
                    let i = self.construct_page(&st)?;
                    self.note_cleared_call(&st, object, routine);
                    self.note_outside_page_call(&st, &f.instance);
                    lagged = self.enter_server_row(&st);
                    // A procedure a page extension declares runs on the extension's instance.
                    let ext = st
                        .borrow()
                        .ext_instances
                        .iter()
                        .find(|(e, _)| *e == object)
                        .map(|(_, i)| i.clone());
                    self.shared_instance(ext.unwrap_or(i))
                }
                other => {
                    return Err(Signal::unsupported(format!(
                        "a procedure call on a {} value",
                        value_kind(&other)
                    )));
                }
            },
        };
        let result = self.finish_call(object, routine, inst, args, values, try_call, f);
        if let Some((rec, now)) = lagged {
            rec.borrow_mut().fields = now.into();
        }
        result
    }

    /// Evaluates the arguments of a resolved call and runs it on `inst`, writing back the
    /// by-reference arguments.
    #[allow(clippy::too_many_arguments)]
    pub(crate) fn finish_call(
        &mut self,
        object: usize,
        routine: usize,
        inst: Rc<RefCell<Instance>>,
        args: &[ir::Arg],
        values: Vec<Value>,
        try_call: bool,
        f: &mut Frame,
    ) -> Result<Value, Signal> {
        if !f.declared_reports.is_empty() {
            Self::forget_declared_reports(args, f);
        }
        // A publisher's `var` argument that is a global of the caller's instance is that variable itself for its subscribers
        // (corpus:"LT EvVar Tests"): they alias it, see `Frame::aliases`.
        let facts = self.engine.routine_facts(object, routine);
        if facts.dotnet_refs && !facts.publisher {
            self.refuse_array_param_element((object, routine), args, f)?;
        }
        // A memberless `var` Option parameter of the caller handed to one with members (`var_option::carried_args`).
        let carried_kept = if facts.option_hops {
            self.carried_args(object, routine, args, &values, f)?
        } else {
            Vec::new()
        };
        // A `var` Option parameter with members of the caller handed to a memberless one (`var_option::hand_on_args`); a
        // publisher's is `var_option_publisher_args`'s (corpus:"OVU Unheard Callers Tests"/VarParameters_UnheardPublishers, corpus:"OVU Unheard Callers Tests"/OtherMembersParameter_HandsOnToUnheard).
        if facts.option_carries && !facts.publisher {
            self.hand_on_args(object, routine, args, f)?;
        }
        let mut kept = Vec::new();
        let mut heard = Vec::new();
        if facts.publisher {
            (kept, heard) = self.var_option_publisher_args(object, routine, args, &values, f)?;
            self.events.raise_args = self.raise_args((object, routine), &values, (f.object, f.routine), &f.locals);
            let by_var = &self.engine.program.objects[object].routines[routine].by_var;
            self.events.var_origins = args
                .iter()
                .enumerate()
                .map(|(i, a)| match a {
                    ir::Arg::Ref(ir::Place::Global(g)) if by_var.get(i).copied().unwrap_or(false) => {
                        Some((f.instance.clone(), *g))
                    }
                    _ => None,
                })
                .collect();
        }
        // The variables the frame's event parameters stand for: the parameter's value goes to the variable before the call and
        // the variable's value comes back after it, because the callee (the sender) may read or change either.
        for (slot, inst, g) in &f.aliases {
            // The global a `var` parameter of this frame stands for gets the parameter's value: a write (ADR-066
            // amendment 3, R1).
            self.marked_wrote(inst);
            self.single_wrote(inst, *g);
            inst.borrow_mut().globals[*g] = f.locals[*slot].clone();
            self.single_written(inst, *g);
            self.receiver.synced(inst, *g, &f.locals[*slot]);
        }
        // While the call runs, the global is the current value of a parameter of this frame that aliases it.
        let own_aliases = self.set_alias_live(f, false);
        // Only a routine that reads MaxStrLen of a `var` parameter, or hands one on, gets them (known at lowering), so other
        // calls pay nothing. An event's subscribers get the lengths of the publisher's arguments (`publish`).
        // A procedure's `var` Option parameter with members learns whether its caller's variable is one the probes measure
        // handing on to an event publisher (`var_option::option_hops_of`); not through an interface.
        if facts.option_hops && !self.next_interface_call {
            self.events.next_option_hops = self.option_hops_of(object, routine, args, &values, f);
            self.events.next_hand_on_origins = self.hand_on_origins_of(object, routine, args, f);
        }
        // Taken by the callee's binding (`lib.rs`).
        self.events.next_carried_kept = carried_kept;
        // The origin marks of a memberless `var` Option parameter (`var_option::option_carried_of`).
        if facts.option_carries {
            let carried = self.option_carried_of(object, routine, args, f);
            if facts.publisher {
                self.events.publisher_option_carried = carried;
            } else {
                self.events.next_option_carried = carried;
            }
        }
        if facts.var_codeunits {
            self.events.next_var_codeunits = self.var_codeunits_of(object, routine, args, &values, f);
        }
        if facts.binds_fields {
            self.events.next_bound_fields = self.bound_fields_of((object, routine), args, &values, try_call, f)?;
        }
        if facts.dotnet_refs {
            self.dotnet.next_direct_params = self.direct_dotnet_params((object, routine), args, f);
        }
        let var_lens = facts.var_lens;
        if var_lens {
            self.events.next_var_lens = self.var_lens_of(object, routine, args, f);
        } else if facts.publisher {
            self.events.publisher_var_lens = self.var_lens_of(object, routine, args, f);
        }
        // A scalar global of the caller passed by `var`, or a global handed to a MockGraphQuery parameter, is watched while
        // the call runs (`alias_access`); to a procedure of the same instance the parameter aliases it. Not for an event
        // publisher: there the subscribers alias the variable, which is pinned (above).
        let watched = if facts.publisher {
            0
        } else {
            self.watch_var_globals(object, routine, &inst, args, &values, f)
        };
        if try_call {
            self.enter_used_try(object, routine);
        }
        // The take below writes back only what this call's routine left as it failed (corpus:"Test TryFunction Contracts"/TryFunction_VarParam_SetBeforeError_VisibleToCaller,
        // corpus:"Test Scope Isolation Contracts"/Test03AssertErrorVarParamChangesVisibleToCaller): what an earlier error left, wherever it ended, is not this call's.
        self.error_finals = None;
        if self.call_stack.len() == self.test_frame_base() + 1 {
            self.note_test_locals(f);
        }
        let mock_assigns = self.dotnet.mock_param_assigns;
        let shared_event = facts.publisher && self.shared_to_event();
        self.dotnet.shared_in_event += u32::from(shared_event);
        let json_bound = self.receiver.bound.len();
        if facts.var_json {
            let r = &self.engine.program.objects[object].routines[routine];
            (self.receiver).bind_arguments(r, args, &values, &f.instance, facts.publisher);
        }
        let result = self.call_with_facts(object, routine, inst, values, facts);
        self.receiver.bound.truncate(json_bound);
        self.dotnet.shared_in_event -= u32::from(shared_event);
        if try_call {
            self.leave_used_try();
        }
        if watched > 0 {
            let n = self.var_alias_watch.len() - watched;
            self.var_alias_watch.truncate(n);
            // A call refused before its frame was made leaves them behind.
            self.events.next_aliases.clear();
        }
        if facts.option_hops {
            self.events.next_option_hops.clear();
            self.events.next_hand_on_origins.clear();
            self.events.next_carried_kept.clear();
        }
        if facts.option_carries {
            self.events.next_option_carried.clear();
            self.events.publisher_option_carried.clear();
        }
        if facts.var_codeunits {
            self.events.next_var_codeunits.clear();
        }
        // A call refused before its frame was made leaves them behind.
        self.events.next_bound_fields = None;
        self.dotnet.next_direct_params = None;
        if var_lens {
            self.events.next_var_lens.clear();
        } else if facts.publisher {
            self.events.publisher_var_lens.clear();
        }
        if facts.publisher {
            // A publisher call refused before `publish` took them leaves them behind; the next event must not alias this
            // caller's globals (al-runner issue 7615).
            self.events.var_origins.clear();
            self.events.raise_args = Default::default();
        }
        for (slot, inst, g) in &f.aliases {
            f.locals[*slot] = inst.borrow().globals[*g].clone();
            self.receiver.synced(inst, *g, &f.locals[*slot]);
        }
        if own_aliases {
            self.set_alias_live(f, true);
        }
        if let Err(Signal::Error(_)) = &result {
            if !heard.is_empty() {
                self.error_finals = None;
                return Err(crate::var_option::heard_publisher_error());
            }
            if let Some(finals) = self.error_finals.take() {
                if facts.dotnet_refs {
                    self.mock_assigned_then_failed(mock_assigns);
                }
                self.write_backs((object, routine), args, finals.into_iter(), &kept, f)?;
            }
        }
        let (ret, finals) = match (result, try_call) {
            // A write the try was not allowed to make is not trapped by it (corpus:"LT CU Try Tests").
            (Err(Signal::Error(e)), true) if e.code == crate::transactions::TRY_FUNCTION_WRITE => {
                return Err(Signal::Error(e));
            }
            (Err(Signal::Error(mut e)), true) => {
                self.add_top_frame(&mut e);
                self.catch_error(*e, crate::caught_errors::TrappedBy::TryFunction)?;
                return Ok(Value::Boolean(false));
            }
            (Ok((_, finals)), true) => (Value::Boolean(true), finals),
            (r, _) => r?,
        };
        let mut finals = finals;
        crate::var_option::heard_finals(&heard, &finals)?;
        self.write_backs((object, routine), args, finals.drain(..), &kept, f)?;
        self.return_vec(finals);
        Ok(ret)
    }

    /// Starts watching the scalar globals of the caller's instance that `args` pass by `var`, and its globals handed to a
    /// MockGraphQuery parameter by reference (assumed, `dotnet/mock_param.rs`); returns how many were added.
    /// To a procedure of the caller's own instance the parameter and the global are one variable
    /// (corpus:"LT QP Alias Host"/GlobalChangedByName, corpus:"LT QP Alias Host"/ParamChanged, corpus:"LT QP Alias Host"/BothChanged, corpus:"LT QP Alias Host"/IntegerOnly, corpus:"LT QP Alias Host"/TextOnly, corpus:"LT QP Alias Host"/P_ReadAfterQ, corpus:"LT QP Alias Host"/P_ChangeThenQ, corpus:"LT QP Alias Host"/P_Both, corpus:"LT QP Alias Host"/P_Int, corpus:"LT QP Alias Host"/P_Txt, corpus:"LT QP Alias Host"/Q_SetGlobals, corpus:"LT QP Alias Host"/Q_ReadGlobals, tests corpus:"LT QP Var Global Alias"): the callee's frame aliases the global (`Frame::aliases`),
    /// also when the argument is a parameter of the caller that aliases it. To another instance only the copy is made, and
    /// reaching the global by its name while the call runs is refused (not pinned).
    fn watch_var_globals(
        &mut self,
        object: usize,
        routine: usize,
        callee: &Rc<RefCell<Instance>>,
        args: &[ir::Arg],
        values: &[Value],
        f: &mut Frame,
    ) -> usize {
        let mut added = 0;
        let engine = self.engine.clone();
        let program = &engine.program;
        let r = &program.objects[object].routines[routine];
        let caller = &program.objects[f.object].routines[f.routine];
        let own = Rc::ptr_eq(callee, &f.instance);
        for (i, a) in args.iter().enumerate() {
            // Only an argument that names a variable can be watched; a value needs no look at the parameter.
            if matches!(a, ir::Arg::Value(_)) || r.by_var.get(i) != Some(&true) {
                continue;
            }
            // A by-reference MockGraphQuery parameter is watched by its type, so an empty variable counts too; a by-name
            // access of its global is assumed. Which variable of the caller it is, for every kind of argument place:
            // `dotnet/mock_param.rs` `mock_argument`. One variable handed to two of them is not measured: reaching the
            // global by its name is refused, as for another instance.
            let mock = crate::dotnet::mock_param::is_mock_ref_param(program, r, i);
            if !mock && !values.get(i).is_some_and(is_alias_scalar) {
                continue;
            }
            let same = own && !(mock && crate::dotnet::mock_param::handed_twice(args, i, caller, f));
            let assumed = mock.then_some(al_builtins::assumptions::Assumption::MockGraphQueryByValueParameter);
            // A subscriber's parameter that is a global of the publisher's instance (`dispatch`), handed on by `var`: to a
            // procedure of the subscriber's own instance it stays that global, at any depth (events/binding-senders/
            // EventVarThroughSender.al:284-306, modes 2-5 and 7; :308-330). To another instance it is not measured: reaching the
            // global by its name while the call runs is refused.
            let sender = match a {
                ir::Arg::Ref(ir::Place::Local(slot)) => (f.aliases.iter())
                    .find(|(s, inst, _)| s == slot && !Rc::ptr_eq(inst, &f.instance))
                    .map(|(_, owner, g)| (owner.clone(), *g, if same { Some(false) } else { None })),
                _ => None,
            };
            let (instance, global, live) = match (sender, a) {
                (Some(watch), _) => watch,
                (None, ir::Arg::Ref(p)) if mock => match self.mock_argument(p, f) {
                    crate::dotnet::mock_param::MockArgument::Copy => continue,
                    crate::dotnet::mock_param::MockArgument::Global(instance, g, whole) => {
                        (instance, g, (same && whole).then_some(true))
                    }
                },
                (None, ir::Arg::Ref(ir::Place::Global(g))) => (f.instance.clone(), *g, same.then_some(true)),
                (None, ir::Arg::Ref(ir::Place::Local(slot))) => match own_alias_of_slot(f, *slot) {
                    Some(g) => (f.instance.clone(), g, same.then_some(true)),
                    None => continue,
                },
                _ => continue,
            };
            if live.is_some() {
                self.events.next_aliases.push((i, instance.clone(), global));
            }
            self.var_alias_watch.push(crate::AliasWatch {
                instance,
                global,
                live,
                assumed,
            });
            added += 1;
        }
        added
    }

    /// Marks the watch entries of the frame's own aliased globals live (the frame's parameter holds the value) or not (a call
    /// the frame made runs, and the global holds it). Returns whether the frame has any.
    fn set_alias_live(&mut self, f: &Frame, live: bool) -> bool {
        if self.var_alias_watch.is_empty() {
            return false;
        }
        let mut any = false;
        for (_, inst, g) in &f.aliases {
            if !Rc::ptr_eq(inst, &f.instance) {
                continue;
            }
            if let Some(w) = self
                .var_alias_watch
                .iter_mut()
                .rev()
                .find(|w| w.global == *g && w.live.is_some() && Rc::ptr_eq(&w.instance, inst))
            {
                w.live = Some(live);
                any = true;
            }
        }
        any
    }

    /// The value of global `i` of the frame's instance, read by its name: the alias watch, the mark of a single instance
    /// whose state no pin covers (`single_unmeasured.rs`: refused or assumed), then the single-instance notes.
    #[inline]
    pub(crate) fn global_value(&mut self, i: usize, f: &Frame) -> Result<Value, Signal> {
        self.global_value_as(i, f, true)
    }

    /// [`Self::global_value`]; `read` false for the receiver of a builtin that writes it and reads nothing it held
    /// (`single_unmeasured::receiver_unread`): when the global holds what that builtin reads nothing of
    /// (`single_unmeasured::unread_value`), the instance's mark is neither checked nor noted.
    #[inline]
    pub(crate) fn global_value_as(&mut self, i: usize, f: &Frame, read: bool) -> Result<Value, Signal> {
        self.alias_access(i, f)?;
        let unread = !read && crate::single_unmeasured::unread_value(&f.instance.borrow().globals[i]);
        if !unread && let Some(mark) = &f.instance.borrow().unmeasured {
            self.single_marked_read(mark)?;
            self.marked_read(f.object);
        }
        self.single_read(&f.instance, i);
        Ok(f.instance.borrow().globals[i].clone())
    }

    /// Before a read or a write of global `i` of the frame's instance by its own name while a procedure that got the same
    /// global by `var` runs. In the frame of that procedure, when it is of the same instance, the parameter and the global
    /// are one variable (codeunits/procedures/VarGlobalAlias.al:96-110, :160-169): the parameter's value goes to the
    /// global first. Refused: a procedure of another instance got it (not pinned), or code that the procedure did not call
    /// (a trigger a builtin runs) reaches it while the parameter holds the value.
    #[inline]
    pub(crate) fn alias_access(&self, i: usize, f: &Frame) -> Result<(), Signal> {
        if self.var_alias_watch.is_empty() {
            return Ok(());
        }
        self.alias_access_slow(i, f)
    }

    #[cold]
    #[inline(never)]
    fn alias_access_slow(&self, i: usize, f: &Frame) -> Result<(), Signal> {
        for w in &self.var_alias_watch {
            if w.global != i || !self.watch_covers(w, &f.instance, Some(f)) {
                continue;
            }
            if let Some(id) = w.assumed {
                al_builtins::assumptions::assume(id);
            }
            match w.live {
                Some(false) => {}
                Some(true) => match own_alias_of_global(f, i) {
                    Some(slot) => {
                        f.instance.borrow_mut().globals[i] = f.locals[slot].clone();
                    }
                    None => return Err(self.alias_refusal(i, &f.instance, "from code the procedure did not call")),
                },
                None => return Err(self.alias_refusal(i, &f.instance, ONE_VARIABLE_NOT_PINNED)),
            }
        }
        Ok(())
    }

    /// Whether watch `w` counts when a global of `instance` is reached: by its name from code of frame `by`, or by a reset
    /// of the whole instance that no code names (`None`). The one condition of `alias_access`, `alias_access_of` and the
    /// resets (`clear_all_reset.rs`). A pinned scalar counts for code of the instance itself, as on main. A global handed
    /// to a MockGraphQuery parameter counts for any code and any reset, once the session has built a mock object: before
    /// that every such variable is empty, and main's answer is kept.
    pub(crate) fn watch_covers(
        &self,
        w: &crate::AliasWatch,
        instance: &Rc<RefCell<Instance>>,
        by: Option<&Frame>,
    ) -> bool {
        Rc::ptr_eq(&w.instance, instance)
            && match w.assumed {
                None => by.is_some_and(|f| Rc::ptr_eq(instance, &f.instance)),
                Some(_) => self.dotnet.mocks_made > 0,
            }
    }

    /// Before a read or a write of global `i` of `instance`, another instance than the frame's, by its name (a global of the
    /// base object, a protected variable of another extension or record): refused while a procedure that got it as a
    /// MockGraphQuery parameter runs (not measured, `dotnet/mock_param.rs`).
    #[inline]
    pub(crate) fn alias_access_of(&self, instance: &Rc<RefCell<Instance>>, i: usize, f: &Frame) -> Result<(), Signal> {
        if self.var_alias_watch.is_empty() {
            return Ok(());
        }
        match (self.var_alias_watch.iter()).find(|w| w.global == i && self.watch_covers(w, instance, Some(f))) {
            Some(_) => Err(self.alias_refusal(i, instance, ONE_VARIABLE_NOT_PINNED)),
            None => Ok(()),
        }
    }

    /// After a write of global `i` by its own name: in the frame of a procedure whose parameter aliases it, the parameter
    /// takes the value (corpus:"LT QP Alias Host"/P_Int, corpus:"LT QP Alias Host"/P_Txt).
    #[inline]
    pub(crate) fn alias_wrote(&self, i: usize, f: &mut Frame) {
        if self.var_alias_watch.is_empty() {
            return;
        }
        if let Some(slot) = own_alias_of_global(f, i) {
            let v = f.instance.borrow().globals[i].clone();
            f.locals[slot] = v;
        }
    }

    pub(crate) fn alias_refusal(&self, i: usize, instance: &Rc<RefCell<Instance>>, why: &str) -> Signal {
        let name = &self.engine.program.objects[instance.borrow().object as usize].globals[i].name;
        Signal::unsupported(format!(
            "the global variable {name} is read or changed by its name while a procedure it was passed to by var runs {why}"
        ))
    }

    /// The final value of a by-reference parameter goes back to the caller's place. An `HttpContent` the callee only worked on is the
    /// caller's own object: writing it back would store a copy (an HttpContent is a value on assignment) and cut the headers handed
    /// out before from it.
    /// Stores the final values of a call's `var` arguments back into the caller's places, except the arguments in `kept`:
    /// those an event publisher no subscriber hears leaves as they were (`var_option::unheard_publisher_caller`).
    /// `callee`: the object and routine of the call, whose parameter declarations tell the store of each write-back.
    fn write_backs(
        &mut self,
        callee: (usize, usize),
        args: &[ir::Arg],
        finals: impl Iterator<Item = Value>,
        kept: &[usize],
        f: &mut Frame,
    ) -> Result<(), Signal> {
        crate::var_decimal_field::mark_written_back(f, args);
        for (i, (a, v)) in args.iter().zip(finals).enumerate() {
            if let ir::Arg::Ref(p) = a
                && !kept.contains(&i)
            {
                let r = &self.engine.program.objects[callee.0].routines[callee.1];
                let var_recordref = r.locals.get(i).is_some_and(|l| {
                    crate::recordref_variant::var_recordref_param(&l.ty, r.by_var.get(i) == Some(&true))
                });
                self.write_back(p, v, f, Store::CallBack { var_recordref })?;
            }
        }
        Ok(())
    }

    fn write_back(&mut self, p: &ir::Place, v: Value, f: &mut Frame, how: Store) -> Result<(), Signal> {
        if let Value::Library(n, cell) = &v {
            if n == "HttpContent" {
                if let Ok(Value::Library(_, current)) = self.read(p, f) {
                    if Rc::ptr_eq(&current, cell) {
                        return Ok(());
                    }
                }
            }
        }
        // A local or global Option variable, or an array of them, has its own members again (`var_option::written_back`).
        let v = match p {
            ir::Place::Local(_) | ir::Place::Global(_) if matches!(v, Value::Option(..) | Value::Array(_)) => {
                let ty = self.place_type(p, f);
                crate::var_option::written_back(&v, &ty, || self.read(p, f).ok()).unwrap_or(v)
            }
            _ => v,
        };
        // A `var Text` parameter can stand for a variable of a declared length.
        let v = self.rendered_into_place(p, v, f)?;
        self.write_as(p, v, f, how)
    }

    /// The instance a call on codeunit value `i` runs on: the session's
    /// singleton for `SingleInstance = true` codeunits, `i` itself otherwise.
    pub(crate) fn shared_instance(&mut self, i: Rc<RefCell<Instance>>) -> Rc<RefCell<Instance>> {
        let object = i.borrow().object as usize;
        if !self.engine.object_facts[object].single_instance {
            return i;
        }
        if !self.singletons.contains_key(&object) {
            let inst = self.instance(object);
            self.single_made(object, &inst);
            self.singletons.insert(object, inst);
        } else if !self.singles_unclaimed.is_empty() {
            self.claim_carried_single(object);
        }
        self.singletons[&object].clone()
    }

    /// The instance of the page or report that the running extension extends (ADR-023). A missing
    /// or dropped link is reported, never a panic.
    pub(crate) fn base_instance(&self, f: &Frame) -> Result<Rc<RefCell<Instance>>, Signal> {
        f.instance
            .borrow()
            .base
            .as_ref()
            .and_then(std::rc::Weak::upgrade)
            .ok_or_else(|| {
                Signal::Unsupported(
                    "internal error: extension code named a member of its base object, but the extension's instance \
                     has no live link to the base object's instance"
                        .into(),
                )
            })
    }

    /// The instance of page extension `ext` on the page whose extension runs frame `f`: reached through the page's instance and
    /// its `CurrPage` (the open page holds every extension's instance).
    ///
    /// In a table extension: the instance of table extension `ext` for the record the frame runs on, created when that
    /// extension has not run on the record yet (al-runner issue 6485; corpus writer Y20, corpus:"LT Y20 TableExt Sib Globals": one
    /// variable per record variable, shared by both extensions).
    pub(crate) fn sibling_instance(&mut self, f: &Frame, ext: usize) -> Result<Rc<RefCell<Instance>>, Signal> {
        let own = f.instance.borrow().object as usize;
        if self.engine.program.objects[own].kind == al_ir::ObjKind::TableExtension {
            let rec = self.engine.program.objects[own]
                .rec_slot
                .and_then(|slot| match f.instance.borrow().globals.get(slot) {
                    Some(Value::Record(r)) => Some(r.clone()),
                    _ => None,
                })
                .ok_or_else(|| {
                    Signal::Unsupported(
                        "internal error: table extension code named a variable of another extension of its table, but \
                         its instance holds no record"
                            .into(),
                    )
                })?;
            let existing = rec.borrow().globals.instance(ext as u32);
            return Ok(match existing {
                Some(i) => i,
                None => {
                    let i = self.table_instance(ext);
                    rec.borrow().globals.set_instance(ext as u32, i.clone());
                    i
                }
            });
        }
        let base = self.base_instance(f)?;
        let object = base.borrow().object as usize;
        let page = self.engine.program.objects[object].page.as_ref();
        let st = page.and_then(|p| match base.borrow().globals.get(p.curr_page_slot) {
            Some(Value::TestPage(st)) => Some(crate::pages::st_of(st).clone()),
            _ => None,
        });
        st.and_then(|st| {
            st.borrow()
                .ext_instances
                .iter()
                .find(|(o, _)| *o == ext)
                .map(|(_, i)| i.clone())
        })
        .ok_or_else(|| {
            Signal::Unsupported(
                "internal error: extension code named a variable of another extension of its page, but the page has no live \
                 instance of that extension"
                    .into(),
            )
        })
    }

    /// The instance of table or table extension `object` on the record in place `base` (`Other.<protected var>` in a table
    /// extension, al-runner issue 6984): the one the record's calls run on, made and kept in the record when it has none yet
    /// (ADR-021 per-record instances; corpus PR 1126, corpus:"TBL ProtVar Cross App").
    pub(crate) fn record_instance(
        &mut self,
        base: &ir::Place,
        object: usize,
        f: &mut Frame,
    ) -> Result<Rc<RefCell<Instance>>, Signal> {
        let Value::Record(rec) = self.read(base, f)? else {
            return Err(Signal::Unsupported(
                "internal error: a protected variable named through a record variable that holds no record".into(),
            ));
        };
        let existing = rec.borrow().globals.instance(object as u32);
        Ok(match existing {
            Some(i) => i,
            None => {
                let i = self.table_instance(object);
                rec.borrow().globals.set_instance(object as u32, i.clone());
                i
            }
        })
    }

    /// The declared type of a local, a global, or an element of an array of those, by reference.
    pub(crate) fn place_ty<'a>(&'a self, p: &ir::Place, f: &Frame) -> Option<&'a RtType> {
        match p {
            ir::Place::Local(i) => Some(&self.engine.program.objects[f.object].routines[f.routine].locals[*i].ty),
            ir::Place::Global(i) => {
                let o = f.instance.borrow().object as usize;
                Some(&self.engine.program.objects[o].globals[*i].ty)
            }
            ir::Place::Index(base, _) => match self.place_ty(base, f)? {
                RtType::Array(_, el) => Some(el),
                _ => None,
            },
            _ => None,
        }
    }

    /// The lengths `var_lens_of` left for the frame of a routine with `var` Text parameters (`RoutineFacts::var_lens`);
    /// empty for any other routine.
    pub(crate) fn take_var_lens(&mut self, wanted: bool) -> Vec<Option<i32>> {
        if wanted {
            std::mem::take(&mut self.events.next_var_lens)
        } else {
            Vec::new()
        }
    }

    /// For each `var` Text or Code parameter of the callee: the declared length of the variable or field the argument names
    /// (text/text-methods/MaxStrLen.Codeunit.al:91-151, LT_BU_MaxStrLen_TextParameters), `i32::MAX` for one without a
    /// length. A `var` parameter of the caller handed on keeps the length the caller got for it, through any number of hops
    /// and whatever length the parameter on the way declares (:146-170, PYC_MaxStrLen_VarParameterHops: `three hops text30`
    /// = 30, `hop through text30 param field` = 100); `None` when the caller did not get one. Empty when no such parameter
    /// is passed.
    fn var_lens_of(&self, object: usize, routine: usize, args: &[ir::Arg], f: &Frame) -> Vec<Option<i32>> {
        let r = &self.engine.program.objects[object].routines[routine];
        let mut out = Vec::new();
        for (i, a) in args.iter().enumerate().take(r.params) {
            let ir::Arg::Ref(p) = a else { continue };
            if !r.by_var.get(i).copied().unwrap_or(false)
                || !matches!(r.locals[i].ty, RtType::Text(_) | RtType::Code(_))
            {
                continue;
            }
            let caller = &self.engine.program.objects[f.object].routines[f.routine];
            let len = match p {
                ir::Place::Local(j) if *j < caller.params && caller.by_var.get(*j).copied().unwrap_or(false) => {
                    f.var_lens.get(*j).copied().flatten()
                }
                _ => match self.place_type(p, f) {
                    RtType::Text(Some(n)) | RtType::Code(Some(n)) => i32::try_from(n).ok(),
                    RtType::Text(None) | RtType::Code(None) => Some(i32::MAX),
                    _ => None,
                },
            };
            if out.len() <= i {
                out.resize(i + 1, None);
            }
            out[i] = len;
        }
        out
    }

    /// `MaxStrLen` of `var` parameter `i` of the running routine (see `var_lens_of`).
    pub(crate) fn var_param_max_len(&self, p: &ir::Place, f: &Frame) -> Result<Value, Signal> {
        match p {
            ir::Place::Local(i) => match f.var_lens.get(*i).copied().flatten() {
                Some(n) => Ok(Value::Integer(n)),
                None => Err(Signal::Unsupported(
                    "MaxStrLen of a var parameter whose argument's declared length is not known (a routine the platform calls, not an AL call: not pinned)".into(),
                )),
            },
            _ => Err(Signal::Unsupported("MaxStrLen of a var parameter that is not a local".into())),
        }
    }

    pub(crate) fn place_type(&self, p: &ir::Place, f: &Frame) -> RtType {
        if let Some(t) = self.place_ty(p, f) {
            return t.clone();
        }
        let r = &self.engine.program.objects[f.object].routines[f.routine];
        match p {
            ir::Place::Local(i) => r.locals[*i].ty.clone(),
            ir::Place::Global(i) => {
                let o = f.instance.borrow().object as usize;
                self.engine.program.objects[o].globals[*i].ty.clone()
            }
            ir::Place::BaseGlobal(i) => match self.base_instance(f) {
                Ok(b) => {
                    let o = b.borrow().object as usize;
                    self.engine.program.objects[o].globals[*i].ty.clone()
                }
                Err(_) => RtType::Variant,
            },
            ir::Place::ExtGlobal(e, i) => self.engine.program.objects[*e].globals[*i].ty.clone(),
            ir::Place::RecGlobal(_, o, i) => self.engine.program.objects[*o].globals[*i].ty.clone(),
            ir::Place::Index(base, _) => match self.place_type(base, f) {
                RtType::Array(_, el) => *el,
                other => other,
            },
            ir::Place::Field(base, pos) => match self.place_type(base, f) {
                RtType::Record(t, _) => self.engine.tables[t as usize]
                    .as_ref()
                    .map_or(RtType::Variant, |td| td.fields[*pos].ty.clone()),
                _ => RtType::Variant,
            },
        }
    }

    /// The append of `S += x` once the old value of `S` and `x` are known: in place when nothing else holds the text.
    #[inline(always)]
    pub(crate) fn append_finish(
        &mut self,
        p: &ir::Place,
        max: Option<u32>,
        old: Value,
        rv: Value,
        f: &mut Frame,
    ) -> Result<(), Signal> {
        let v = match (old, &rv) {
            (Value::Text(mut t), Value::Text(x) | Value::Code(x))
                if !t.has_marker()
                    && !x.has_marker()
                    && max.is_none_or(|m| t.utf16_len() + x.utf16_len() <= m as usize) =>
            {
                // Let go of the variable's hold so the append can happen in place.
                match p {
                    ir::Place::Local(i) => f.locals[*i] = Value::Null,
                    ir::Place::Global(i) => f.instance.borrow_mut().globals[*i] = Value::Null,
                    _ => unreachable!("a local or a global"),
                }
                // Halves that meet merge (ADR-068; corpus:"LT Foreach Text"/Foreach_Text_SurrogatePair).
                t.push_txt(x);
                ops::convert(Value::Text(t), &RtType::Text(max))?
            }
            // `S += T[i]`: a Char appends in place as a Text does. A surrogate half and the call-stack mark stay on the slow
            // path, which builds the text the long way.
            (Value::Text(mut t), Value::Char(c))
                if char::from_u32(u32::from(*c)).is_some_and(|ch| ch != al_builtins::native::CALL_STACK_MARK)
                    && !t.has_marker()
                    && max.is_none_or(|m| t.utf16_len() < m as usize) =>
            {
                let ch = char::from_u32(u32::from(*c)).expect("checked in the guard");
                match p {
                    ir::Place::Local(i) => f.locals[*i] = Value::Null,
                    ir::Place::Global(i) => f.instance.borrow_mut().globals[*i] = Value::Null,
                    _ => unreachable!("a local or a global"),
                }
                t.push(ch);
                ops::convert(Value::Text(t), &RtType::Text(max))?
            }
            (old, rv) => ops::convert(ops::arith(ops::Arith::Add, &old, rv)?, &RtType::Text(max))?,
        };
        self.write(p, v, f)
    }

    pub(crate) fn read(&mut self, p: &ir::Place, f: &mut Frame) -> Result<Value, Signal> {
        self.read_place(p, false, f)
    }

    /// The value of the place `p`. `value` is true only where an expression reads it as a value (`Op::ReadPlace`); it lets the
    /// index of an array element convert as a value read does (`element`). An element taken by reference (a `var` argument, the
    /// record whose field is written) reads with `value` false.
    pub(crate) fn read_place(&mut self, p: &ir::Place, value: bool, f: &mut Frame) -> Result<Value, Signal> {
        match p {
            ir::Place::Local(i) => Ok(f.locals[*i].clone()),
            ir::Place::Global(i) => self.global_value(*i, f),
            ir::Place::BaseGlobal(i) => {
                let base = self.base_instance(f)?;
                self.alias_access_of(&base, *i, f)?;
                let v = base.borrow().globals.get(*i).cloned();
                v.ok_or_else(|| base_slot_missing(*i))
            }
            ir::Place::ExtGlobal(e, i) => {
                let ext = self.sibling_instance(f, *e)?;
                self.alias_access_of(&ext, *i, f)?;
                let v = ext.borrow().globals.get(*i).cloned();
                v.ok_or_else(|| base_slot_missing(*i))
            }
            ir::Place::RecGlobal(base, o, i) => {
                let inst = self.record_instance(base, *o, f)?;
                self.alias_access_of(&inst, *i, f)?;
                let v = inst.borrow().globals.get(*i).cloned();
                v.ok_or_else(|| base_slot_missing(*i))
            }
            ir::Place::Index(base, idx) => {
                let (arr, flat) = match self.element(base, idx, value, f) {
                    Ok(e) => e,
                    // A row of a two-dimensional array, as an argument.
                    Err(Signal::Unsupported(m)) if m.starts_with(ROW_REFUSAL) => {
                        return match self.row_range(base, idx, f)? {
                            Some((arr, start, len)) => Ok(Value::Array(Rc::new(RefCell::new(
                                arr.borrow()[start..start + len].to_vec(),
                            )))),
                            None => Err(Signal::unsupported(m)),
                        };
                    }
                    Err(e) => return Err(e),
                };
                let v = arr.borrow()[flat].clone();
                // An OutStream read from an array element (`dotnet::note_element_stream`).
                crate::dotnet::note_element_stream(&mut self.dotnet, &v);
                Ok(v)
            }
            ir::Place::Field(base, pos) => {
                let record = self.read(base, f)?;
                self.read_record_field(record, *pos)
            }
        }
    }

    /// The value of field `pos` of the record `record` holds (the read of `Rec.Field`, also of a field of a procedure's
    /// result).
    pub(crate) fn read_record_field(&mut self, record: Value, pos: usize) -> Result<Value, Signal> {
        let pos = &pos;
        match record {
            Value::Record(rc) => {
                self.buffer_connection_check(&rc)?;
                if let Some(why) = crate::records::buffer_read_refused(&rc) {
                    if why == crate::records::RUN_PAGE_LINK_OPEN {
                        return Err(Signal::unsupported(format!("a read of a field of Rec {why}")));
                    }
                    return Err(Signal::Unsupported(why.into()));
                }
                // The buffer of a table element record after an export under SourceTableView is the last row the export read
                // (corpus:"LT QR XP Container Tests" TS_Again_SameData on branch al-runtime-rs-staging-pub-ts).
                // Pinned by corpus:"LT QR XP Container Tests" TS_Again_SameData, TS_Again_AssignBetween, TS_Again_TransferFieldsBetween, TS_Again_InitBetween, TS_Again_KeyBetween, TS_Again_LineFilter, TS_View_SecondExport, TS_Again_TrBooking, TS_Again_TrMember (was assumption `xmlport-export-again`).
                let r = rc.borrow();
                if !self.engine.unevaluable_init.is_empty() && !r.touched {
                    // The buffer of a record nothing has written is built by this read, which
                    // evaluates the InitValues (corpus:"Test DateTime InitValue":
                    // DateTimeInitValue_Table_UntouchedRecordRaisesOnReadNotOnInit).
                    if let Some(message) = self.engine.unevaluable_init.get(&(r.table, *pos)) {
                        return Err(Signal::Error(Box::new(AlError {
                            message: message.clone(),
                            code: String::new(),
                            call_stack: String::new(),
                            ..Default::default()
                        })));
                    }
                }
                if !self.engine.unevaluable_init.is_empty() && r.touched {
                    let engine = self.engine.clone();
                    if let Some(message) = engine.unevaluable_init.get(&(r.table, *pos)) {
                        let pristine = self.initial_fields(r.table as usize);
                        if ops::compare(&r.fields[*pos], &pristine[*pos]).ok() == Some(std::cmp::Ordering::Equal) {
                            return Err(Signal::unsupported(format!(
                                "a read of the field whose InitValue BC cannot evaluate (`{message}`), in a record where another field was written (not pinned)"
                            )));
                        }
                    }
                }
                let v = r.fields[*pos].clone();
                if let Value::Unknown(why) = &v {
                    return Err(Signal::unsupported(why.to_string()));
                }
                if let Some(why) = self
                    .install_row_order(r.table, r.temporary, *pos, &r.fields)
                    .or_else(|| self.restamped_read(&r, *pos))
                {
                    return Err(Signal::unsupported(why));
                }
                self.note_insert_value_read(&rc, &r, *pos);
                self.failed_insert_id_read(&r, *pos);
                relation_field_no_value_read(&r.fields, *pos);
                if r.load.partial {
                    // A Blob counts as loaded (partial.rs `AreFieldsLoaded`), and a FlowField is no column of the row: their
                    // reads load nothing else (corpus:"LT P81 LoadFields"/CalcFields_OnNotLoadedFlowAndBlob `loaded_qty` No).
                    let stored = self.engine.program.objects[r.table as usize]
                        .table
                        .as_ref()
                        .and_then(|s| s.fields.get(*pos))
                        .is_some_and(|f| f.stored);
                    let missing = stored
                        && r.load.buffer.as_ref().is_some_and(|b| !b.have.contains(*pos))
                        && !matches!(r.fields[*pos], Value::Blob(_));
                    drop(r);
                    if missing && !rc.borrow().temporary {
                        // A read of a field that is not loaded loads every missing field from the row (partial.rs).
                        self.load_missing_fields(&rc, Some(*pos))?;
                        let r = rc.borrow();
                        relation_field_no_value_read(&r.fields, *pos);
                        let v = r.fields[*pos].clone();
                        if let Value::Unknown(why) = &v {
                            return Err(Signal::unsupported(why.to_string()));
                        }
                        return Ok(v);
                    }
                    rc.borrow_mut().load.touch(*pos);
                }
                Ok(v)
            }
            other => Err(Signal::unsupported(format!("field of {}", other.describe()))),
        }
    }

    /// `v`, already converted to the field's type, into field `pos` of the record `rc` holds: the end of
    /// [`Self::write_as_general`] for a field place. `how` names the store: a builtin's write-back is no assignment.
    fn write_record_field(
        &mut self,
        rc: &Rc<RefCell<al_builtins::value::RecordState>>,
        pos: usize,
        v: Value,
        how: Store,
    ) -> Result<(), Signal> {
        let assign = how.assigns();
        self.buffer_connection_check(rc)?;
        let write = match how {
            Store::Assign => crate::consistent_marks::BufferWrite::FieldAssign,
            _ => crate::consistent_marks::BufferWrite::Other,
        };
        self.note_write_after_consistent(rc, write);
        // The range check of the measured writers (`ops::field_write_range`); a `var` argument's write-back
        // (`Store::CallBack`; BC checks at the `:=` inside the callee, `FieldWrite::VarArgument` in
        // `var_decimal_field.rs`) and a builtin's keep main's store.
        if let Value::Decimal(d) = &v {
            let write = match how {
                Store::Assign => Some(ops::FieldWrite::Assign),
                Store::AssignCompound(op) => compound_write(op),
                _ => None,
            };
            if let Some(write) = write {
                self.decimal_field_range(rc, pos, *d, write)?;
            }
        }
        let mut r = rc.borrow_mut();
        if let Some(why) = r.unpinned_buffer {
            crate::records::held_part_field_write(why)?;
            if how != Store::HandedBack {
                r.uncreated_import.end();
            }
        }
        let transfer = if assign {
            crate::blob_transfer::assign_into(&r, &v)
        } else {
            BlobMove::WriteBack
        };
        let v = crate::blob_transfer::moved(Some(&r.fields[pos]), v, transfer, Holder::Other, || FieldKind::Plain)?;
        // The callee marked the record when it wrote its `var` parameter (`var_decimal_field.rs`): the write-back marks only
        // a value that a write without a note left.
        let written = match how {
            Store::HandedBack => false,
            Store::CallBack { .. } => r.load.write_mark.written() || !v.identical(&r.fields[pos]),
            _ => true,
        };
        r.before_field_write();
        crate::platform::relation_field_no_readers::al_write(&mut r.fields, pos, v);
        r.touched = true;
        r.assigned |= written;
        if written {
            crate::partial::note_buffer_write(&mut r);
        } else {
            r.load.write_mark.handed_back();
        }
        if r.load.partial {
            r.load.written(pos);
        }
        Ok(())
    }

    /// `value`, a Validate's new value of field `pos` of `rec`, after the range check (`ops::field_write_range`): an AL
    /// `Validate` and `FieldRef.Validate` are the measured sites; every other site keeps main's store.
    pub(crate) fn range_checked(
        &self,
        site: Option<&crate::records::ValidateSite>,
        rec: &Rc<RefCell<al_builtins::value::RecordState>>,
        pos: usize,
        value: Value,
    ) -> Result<Value, Signal> {
        let write = match site {
            Some(crate::records::ValidateSite::AlRecordValidate) => ops::FieldWrite::Validate,
            Some(crate::records::ValidateSite::FieldRef) => ops::FieldWrite::FieldRefValidate,
            _ => return Ok(value),
        };
        if let Value::Decimal(d) = &value {
            self.decimal_field_range(rec, pos, *d, write)?;
        }
        Ok(value)
    }

    /// The range check of `write` putting `d` into field `pos` of `rec` (`ops::field_write_range`): the value is tested
    /// first, the field's kind (stored, and the record temporary or not) only for a value past the range.
    pub(crate) fn decimal_field_range(
        &self,
        rec: &Rc<RefCell<al_builtins::value::RecordState>>,
        pos: usize,
        d: rust_decimal::Decimal,
        write: ops::FieldWrite,
    ) -> Result<(), Signal> {
        ops::field_write_range(d, write, || {
            let r = rec.borrow();
            let stored = self.engine.program.objects[r.table as usize]
                .table
                .as_ref()
                .and_then(|s| s.fields.get(pos))
                .is_some_and(|f| f.stored);
            stored.then_some(r.temporary)
        })
    }

    pub(crate) fn write(&mut self, p: &ir::Place, v: Value, f: &mut Frame) -> Result<(), Signal> {
        self.write_as(p, v, f, Store::Assign)
    }

    /// The write-back of a builtin's by-reference receiver or argument (`run_native`): a Blob it hands back is stored as the
    /// buffer it is, never copied (a stream `CreateOutStream` created on it writes there; `blob_transfer::moved`).
    fn write_native_back(
        &mut self,
        p: &ir::Place,
        v: Value,
        f: &mut Frame,
        id: BuiltinId,
        how: Store,
    ) -> Result<(), Signal> {
        let v = crate::var_option::cleared_array(v, || self.place_type(p, f), id);
        self.write_as(p, v, f, how)
    }

    /// Global `i` of the running instance takes `v` as it is: the end of [`Self::write_as`] (and of a Variant's shared record,
    /// `variant_copy.rs`). `assign` is false for a builtin's write-back.
    pub(crate) fn put_global(&mut self, i: usize, v: Value, f: &mut Frame, assign: bool) -> Result<(), Signal> {
        self.alias_access(i, f)?;
        self.marked_wrote(&f.instance);
        // A builtin's write-back of the value the global holds is no write (`D.ContainsKey(K)` on a global).
        let noted = if assign {
            self.single_wrote(&f.instance, i);
            true
        } else {
            self.single_wrote_back(&f.instance, i, &v)
        };
        f.instance.borrow_mut().globals[i] = v;
        if noted {
            self.single_written(&f.instance, i);
        }
        self.alias_wrote(i, f);
        Ok(())
    }

    /// [`Self::write`]; `how` names the store: a builtin's write-back is no assignment.
    ///
    /// A value [`stored_as_is`] allows goes into a local as [`Self::write_as_general`] would put it there, without its
    /// checks: none of them applies to it (a builtin's write-back of a Byte read or of the stream it read from).
    #[inline]
    pub(crate) fn write_as(&mut self, p: &ir::Place, v: Value, f: &mut Frame, how: Store) -> Result<(), Signal> {
        if let ir::Place::Local(i) = p
            && stored_as_is(&v)
        {
            f.locals[*i] = self.option_param_store(*i, v, f);
            return Ok(());
        }
        self.write_as_general(p, v, f, how)
    }

    /// A text that stands for digits nobody pinned (a formatted SQL counter value while counters are active, the text of a
    /// placeholder's size) in a record field would reach the database and every reader of the row.
    fn refuse_marked_field_store(&self, p: &ir::Place, v: &Value) -> Result<(), Signal> {
        if !matches!(p, ir::Place::Field(..)) {
            return Ok(());
        }
        if self.sql.active && al_builtins::sqlcount::formatted(v) {
            return Err(al_builtins::sqlcount::refusal(
                "storing the formatted value in a record field",
            ));
        }
        if let Value::PlaceholderSize(n) = v
            && n.computed
        {
            return Err(al_builtins::placeholder_output::size_refusal(
                &n.mark,
                "storing in a record field a number computed",
            ));
        }
        if al_builtins::placeholder_output::is_size_text(v) {
            return Err(al_builtins::placeholder_output::size_text_refusal(
                "storing in a record field",
            ));
        }
        Ok(())
    }

    /// The checks of `:=` into the record variable `dst`. It takes no record of another table; that only happens through a Variant
    /// (corpus:"LT VRR Tests"/Variant_Reassign_ReadBack), and that error comes before the one of a CRM record without a connection (T1, T3
    /// and T7 of corpus PR 2581). A stored CRM record is used by the value it takes (W24 of corpus PR 2562).
    fn record_variable_takes(&self, dst: &records::Rec, src: &records::Rec, how: Store) -> Result<(), Signal> {
        if dst.borrow().table != src.borrow().table {
            return Err(crate::transactions::al_error_code(
                "The requested operation is not supported.",
                "NotSupportedOperation",
            ));
        }
        if how == Store::Assign {
            self.open_crm_record(src)?;
            self.open_crm_record(dst)?;
        }
        Ok(())
    }

    /// [`Self::write_as`] of any value into any place.
    #[inline(never)]
    fn write_as_general(&mut self, p: &ir::Place, v: Value, f: &mut Frame, how: Store) -> Result<(), Signal> {
        let assign = how.assigns();
        al_builtins::xml::note_stored(&v, assign, matches!(p, ir::Place::Index(..)));
        // A column a platform row leaves unknown never reaches a variable: every read of one is refused where it happens; this
        // catches a reader that missed it.
        if let Value::Unknown(why) = &v {
            return Err(Signal::unsupported(why.to_string()));
        }
        // A counter value in a field would reach the database and every reader of the row (`al_builtins::sqlcount`).
        if let (Value::SqlCount(_), ir::Place::Field(..)) = (&v, p) {
            return Err(al_builtins::sqlcount::refusal("storing in a record field"));
        }
        self.refuse_marked_field_store(p, &v)?;
        let v = match v {
            // `:=` between FilterPageBuilders copies the control collection and shares the records, and the variable keeps its
            // own history of runs (`filterpage::stored_copy`).
            Value::Library(kind @ al_builtins::library_kind::LibraryKind::FilterPageBuilder, cell) => {
                let replaced = assign.then(|| match p {
                    ir::Place::Local(i) => filterpage::run_answered(&f.locals[*i]),
                    ir::Place::Global(i) => f
                        .instance
                        .borrow()
                        .globals
                        .get(*i)
                        .is_some_and(filterpage::run_answered),
                    _ => false,
                });
                Value::Library(kind, filterpage::stored_copy(&cell, replaced))
            }
            // `:=` from a KeyRef cleared after it held a key (`recordref_closed::keyref_assigned_copy`); a builtin's write-back
            // (`Clear` itself) keeps the handle.
            Value::Library(al_builtins::library_kind::LibraryKind::KeyRef, cell) if assign => {
                let copy = al_builtins::recordref_closed::keyref_assigned_copy(&cell.borrow());
                Value::Library(
                    al_builtins::library_kind::LibraryKind::KeyRef,
                    copy.map_or(cell, |c| Rc::new(std::cell::RefCell::new(c))),
                )
            }
            v => v,
        };
        // `:=` between records copies the fields into the target record (ADR-010); the target keeps its own SecurityFiltering
        // (corpus:"LT AC Attributes"/PX_Attr_SecurityFiltering_ClearAndAssign).
        if let Value::Record(src) = &v {
            // A Variant that holds a record takes the new value whole, whatever table it comes from: it is no record variable
            // (Library - Variable Storage.Dequeue into one `RecVar` that held a Contact, then a Segment Header; Tests-Marketing).
            // A Variant holding another record is replaced (by the by-value copy below), so it holds the new record whole, as a
            // Variant that held nothing would: a RecordRef.GetTable of it takes the new filters, also with a temporary record on
            // either side (al-runner issue 6503; corpus:"LT Y23 Variant Record View", Y23_SecondRecordTemporary
            // corpus:"LT Y23 Variant Record View"/Y23_SecondRecordTemporary). A Variant given the very record it holds keeps it, and with it the table a Variant parameter was bound
            // to (a temporary record's rows): replacing that gave the callee an empty table (Find Record
            // Management.GetLastEntryIntFieldValue, called from "Price Asset".OnInsert; Tests-ERM Price Calculation - V16).
            let into_variant = matches!(self.place_type(p, f), RtType::Variant);
            if into_variant && how == Store::Assign {
                self.copied_crm_record_check(src)?;
            }
            let replaces_variant = into_variant
                && match self.read(p, f) {
                    Ok(Value::Record(d)) => !Rc::ptr_eq(&d, src),
                    _ => false,
                };
            if !matches!(p, ir::Place::Field(..)) && !replaces_variant {
                // `:=` into a global record is a write in place: it replaces what an earlier test codeunit left in a
                // SingleInstance global, it reads nothing of it (ADR-066 amendment 3, R1).
                let dst = match p {
                    ir::Place::Global(i) => {
                        self.alias_access(*i, f)?;
                        Ok(f.instance.borrow().globals[*i].clone())
                    }
                    _ => self.read(p, f),
                };
                if let Ok(Value::Record(dst)) = dst {
                    if !into_variant {
                        self.record_variable_takes(&dst, src, how)?;
                    }
                    if !Rc::ptr_eq(src, &dst) {
                        if let ir::Place::Global(i) = p {
                            self.marked_wrote(&f.instance);
                            self.single_replaced(&f.instance, *i);
                        }
                        self.note_write_after_consistent(&dst, crate::consistent_marks::BufferWrite::RecordAssign);
                        // A source whose buffer is not pinned and must not be copied (records.rs `copy_refused_mark`).
                        if let Some(why) = crate::records::copy_refused_mark(src) {
                            return Err(Signal::unsupported(format!("an assignment from a record: {why}")));
                        }
                        // A copied record holds copies of its Blobs (value semantics). The corpus
                        // does not tell a copy from a shared Blob (corpus:"Probe Format Record"
                        // only formats the copy): docs/probes-needed.md.
                        let fields: Vec<Value> = src
                            .borrow()
                            .fields
                            .iter()
                            .map(|f| match f {
                                Value::Blob(b) => {
                                    let b = b.borrow();
                                    Value::Blob(std::sync::Arc::new(al_builtins::stream::BlobCell::new(
                                        al_builtins::stream::BlobBuf {
                                            bytes: b.bytes.clone(),
                                            write_pos: 0,
                                            // A copy shows the bytes (and a stream over it reads them, streams/
                                            // corpus:"PA Stream Contracts"/RecordAssign_CopiesBlobBytes), but CalcFields
                                            // fetches the Blob from the stored row again (corpus:"Probe Type Forms":
                                            // FormatRecord_AssignmentCopiesBlobBytes, BC 27.5).
                                            // A source whose content was not fetched (a Get without CalcFields) gives a copy that reads
                                            // empty (corpus:"LT PnA Blob AssignRename"/Assign_Stored `copy-content-notloaded`).
                                            loaded: b.loaded,
                                            fetched: b.fetched,
                                            refetch: true,
                                            temp_row: b.temp_row,
                                            temp_read: b.temp_read,
                                            uncompressed: b.uncompressed,
                                            // An unsaved stream write comes over as unsaved: CalcFields keeps it on a stored row
                                            // (`Session::load_blobs`, al-runner issue 7360).
                                            written: b.written,
                                            written_base: b.written_base.clone(),
                                            render_pending: b.render_pending.clone(),
                                            saved_output: b.saved_output.clone(),
                                            call_stack_text: b.call_stack_text,
                                            inserted: b.inserted,
                                            // A shorter write into a copy of an unloaded Blob is not pinned (`UNLOADED_WRITE`).
                                            db_row: false,
                                            utf16_binary: b.utf16_binary,
                                            // Every other field starts as a new buffer's (not persisted, no stream).
                                            ..Default::default()
                                        },
                                    )))
                                }
                                other => other.clone(),
                            })
                            .collect();
                        let load = src.borrow().load.clone();
                        // `:=` copies what Record.IsDirty compares with (corpus:"LT AC Record Is Dirty"/AC_IsDirty_Lifecycle `copy_dirty`).
                        let dirty_base = src.borrow().is_dirty_base.copy();
                        // The row version comes over with the fields, and where it came from (record/crud/
                        // corpus:"LT Y76 Stale Buffers" Y76_Part1_FindSet_Assign, `assign/*`).
                        let row_origin = src.borrow().row_origin;
                        let row_source = self.row_source_carried(src);
                        let failed_insert_id = src.borrow().failed_insert_id;
                        let entry = src
                            .borrow()
                            .version_entry
                            .carried(al_builtins::value::VersionVia::Assigned);
                        let mut d = dst.borrow_mut();
                        let fields = crate::platform::relation_field_no_readers::copied(fields, &src.borrow(), &d);
                        self.replace_record_fields(&dst, &mut d, fields, crate::records::WholeWriter::Assignment);
                        d.row_origin = row_origin;
                        // The row's source comes over with the row (`records/row_source.rs`).
                        d.row_source = row_source;
                        d.version_entry = entry;
                        d.failed_insert_id = failed_insert_id;
                        d.take_buffer_marks(&src.borrow());
                        d.own_read = Default::default();
                        d.rolled_read = Default::default();
                        d.probed_source = crate::blob_transfer::assigned(&d, &src.borrow(), self.commits);
                        d.buffer_assumption = None;
                        d.is_dirty_base = dirty_base;
                        // The copy holds what the source's buffer held, if that is known.
                        d.load.buffer = load.buffer;
                        d.load.partial = load.partial;
                        d.load.write_mark = load.write_mark;
                        drop(d);
                    } else if how == Store::Assign {
                        // `R := R` writes nothing here; after a media import it is not measured.
                        dst.borrow_mut().uncreated_import.end();
                    }
                    if let ir::Place::Global(i) = p {
                        self.single_written(&f.instance, *i);
                    }
                    return Ok(());
                }
            }
        }
        if let ir::Place::Field(base, pos) = p {
            let ty = self.place_type(p, f);
            // A number a Variant holds goes into a Text or Code field as its Format text (the lowering leaves it unconverted for
            // that); the guard is one test on the common path.
            let v = if matches!(
                v,
                Value::Integer(_) | Value::BigInteger(_) | Value::Decimal(_) | Value::Enum(..)
            ) {
                match ops::number_into_text_field(&v, &ty, &*self) {
                    Some(r) => r?,
                    None => ops::convert(v, &ty)?,
                }
            } else {
                ops::convert(v, &ty)?
            };
            return match self.read(base, f)? {
                Value::Record(rc) => self.write_record_field(&rc, *pos, v, how),
                other => Err(Signal::unsupported(format!("field of {}", other.describe()))),
            };
        }
        // A record assigned to a Variant is a by-value copy: a temporary record's copy is an empty table of its own
        // (corpus:"PW Record Misc Probe"/TempRecord_AssignedToVariantVariable, corpus:"PW Record Misc Probe"/TempRecord_VariantModifiedAfterAssign).
        let v = match &v {
            Value::Record(rc) if matches!(self.place_type(p, f), RtType::Variant) => {
                let copy = self.record_into_variant(rc);
                crate::variant_copy::keep_rows_mark(&rc.borrow(), &copy);
                if assign {
                    self.variant_assign_step(&rc.borrow(), &copy);
                }
                // An assignment to a Variant the probes measured moves the copy's Blobs as `Session::blobs_by_value` says.
                if let (true, Some(taker)) = (assign, crate::blob_transfer::Taker::variant_at(p)) {
                    let (temporary, holder) = {
                        let r = rc.borrow();
                        (r.temporary, self.holder(&r))
                    };
                    self.blobs_by_value(copy, temporary, holder, taker, crate::blob_transfer::Call::Plain)?
                } else {
                    copy
                }
            }
            // The write-back of a `var` RecordRef parameter hands the callee's handle back as it is
            // (`recordref_variant::hands_back_handle`).
            Value::Library(al_builtins::library_kind::LibraryKind::RecordRef, h)
                if crate::recordref_variant::hands_back_handle(how)
                    && matches!(
                        self.place_type(p, f),
                        RtType::Library(al_builtins::library_kind::LibraryKind::RecordRef)
                    ) =>
            {
                let into_var_parameter = self.array_of(p, f) == crate::var_option::ArrayOf::VarParameter;
                self.variant_refs
                    .note_handed_back(h, into_var_parameter, self.call_stack.len());
                Value::Library(al_builtins::library_kind::LibraryKind::RecordRef, h.clone())
            }
            // A RecordRef assigned to a Variant or to another RecordRef: a RecordRef of its own on the same buffer
            // (`recordref_variant.rs`). A builtin's write-back of the receiver keeps its handle.
            Value::Library(al_builtins::library_kind::LibraryKind::RecordRef, h)
                if match self.place_type(p, f) {
                    RtType::Variant => true,
                    RtType::Library(al_builtins::library_kind::LibraryKind::RecordRef) => assign,
                    _ => false,
                } =>
            {
                if matches!(self.place_type(p, f), RtType::Variant) {
                    self.variant_refs.variant_copy(h)
                } else if self.variant_refs.filter_page_handler_runs()
                    && let Ok(Value::Library(_, slot)) = self.read(p, f)
                    && let Some(handed) = self.variant_refs.assign_to_handed(h, &slot)
                {
                    handed
                } else {
                    self.variant_refs
                        .copy_typed_alias(h, crate::recordref_variant::PairMade::Assignment)
                }
            }
            // A Blob assigned to a local Variant: the Variant holds a copy (`blob_transfer::moved`), whatever field or holder
            // the Blob came from. A field read stored in another Variant is moved before it comes here
            // (`blob_transfer::FieldRead`, `Op::BlobFieldRead`).
            Value::Blob(_)
                if assign && matches!(p, ir::Place::Local(_)) && matches!(self.place_type(p, f), RtType::Variant) =>
            {
                let how = BlobMove::Variant;
                crate::blob_transfer::moved(None, v, how, Holder::Other, || FieldKind::Plain)?
            }
            _ => v,
        };
        match p {
            ir::Place::Local(i) => f.locals[*i] = self.option_param_store(*i, v, f),
            ir::Place::Global(i) => self.put_global(*i, v, f, assign)?,
            ir::Place::BaseGlobal(i) => {
                let base = self.base_instance(f)?;
                self.alias_access_of(&base, *i, f)?;
                let mut b = base.borrow_mut();
                match b.globals.get_mut(*i) {
                    Some(slot) => *slot = v,
                    None => return Err(base_slot_missing(*i)),
                }
            }
            ir::Place::ExtGlobal(e, i) => {
                let ext = self.sibling_instance(f, *e)?;
                self.alias_access_of(&ext, *i, f)?;
                let mut b = ext.borrow_mut();
                match b.globals.get_mut(*i) {
                    Some(slot) => *slot = v,
                    None => return Err(base_slot_missing(*i)),
                }
            }
            ir::Place::RecGlobal(base, o, i) => {
                let inst = self.record_instance(base, *o, f)?;
                self.alias_access_of(&inst, *i, f)?;
                let mut b = inst.borrow_mut();
                match b.globals.get_mut(*i) {
                    Some(slot) => *slot = v,
                    None => return Err(base_slot_missing(*i)),
                }
            }
            ir::Place::Index(base, idx) if matches!(self.place_type(base, f), RtType::Text(_) | RtType::Code(_)) => {
                return self.write_char(base, idx, v, f);
            }
            ir::Place::Index(base, idx) => {
                let el_ty = self.place_type(p, f);
                let (arr, flat) = match self.element(base, idx, false, f) {
                    Ok(e) => e,
                    // The row a callee wrote through a `var` array parameter goes back into the row.
                    Err(Signal::Unsupported(m)) if m.starts_with(ROW_REFUSAL) => {
                        let (Some((arr, start, len)), Value::Array(row)) = (self.row_range(base, idx, f)?, &v) else {
                            return Err(Signal::unsupported(m));
                        };
                        if row.borrow().len() != len {
                            return Err(Signal::Unsupported(
                                "a row of an array written from an array of another length (not pinned)".into(),
                            ));
                        }
                        arr.borrow_mut()[start..start + len].clone_from_slice(&row.borrow());
                        return Ok(());
                    }
                    Err(e) => return Err(e),
                };
                let value = self.element_value(v, &el_ty, &arr.borrow()[flat], how, base, f)?;
                arr.borrow_mut()[flat] = value;
            }
            ir::Place::Field(..) => unreachable!("handled above"),
        }
        Ok(())
    }

    /// `Text[i] := c`: sets one character of a text or code, at a position inside it or the next one within
    /// the declared length (corpus:"TPF Tests"/Plain,
    /// corpus:"Probe Char Index Assign"/CharacterAssignedIntoAPosition); a position outside that and a value
    /// that is not one UTF-16 character are refused.
    pub(crate) fn write_char(
        &mut self,
        base: &ir::Place,
        idx: &[ir::Expr],
        v: Value,
        f: &mut Frame,
    ) -> Result<(), Signal> {
        // A Code takes the character upper-cased (corpus:"Probe Char Index Assign"/CharacterAssignedIntoAPosition:
        // `Letter[1] := 'a'` gives `A`, `Ten[3] := 'z'` gives `ABZDE`).
        let (max, is_code) = match self.place_type(base, f) {
            RtType::Text(m) => (m, false),
            RtType::Code(m) => (m, true),
            _ => (None, false),
        };
        let [e] = idx else {
            return Err(Signal::Unsupported("a text indexed with several positions".into()));
        };
        let i = int(&Self::index_value(e, f)?)?;
        // A Byte from 0x80 up goes in as the character Format shows for it: 128 is `Ç` (199), 239 is `Ù` (217)
        // (corpus:"LT Byte Format"/Show `_text1_code`, reports/dataset/
        // corpus:"LT Hdr Lines"/Lines_Window1, the byte order mark read byte by byte); a byte whose character is not
        // pinned is refused.
        let unit = match &v {
            Value::Byte(b) if *b >= 0x80 => {
                let enc = al_builtins::stream::Encoding::MsDos;
                if !enc.decode_pinned(&[*b]) {
                    return Err(Signal::unsupported(format!(
                        "assigning Byte {b} to a character of a text (its character is not pinned)"
                    )));
                }
                enc.decode(&[*b]).encode_utf16().next()
            }
            // Half of a surrogate pair is stored as it is (ADR-068; corpus:"LT TextIdx Assign"/TextIndex_CharacterValues
            // `c55296_highSurrogate`, `c56320_lowSurrogate`, `c57343`).
            _ => match int(&v) {
                Ok(c) => u16::try_from(c).ok(),
                Err(_) => None,
            },
        };
        // A Text of ASCII only gets an ASCII character in place (a loop over a long text stays linear): the variable lets
        // go of its hold first so that nothing is copied.
        if let (false, Some(unit), true) = (is_code, unit.filter(|u| (1..128).contains(u)), i >= 1) {
            if let ir::Place::Local(l) = base {
                if let Value::Text(t) = &mut f.locals[*l] {
                    let at = (i - 1) as usize;
                    if t.is_ascii() && at < t.len() {
                        t.set_ascii_byte(at, unit as u8);
                        return Ok(());
                    }
                }
            }
        }
        let (Value::Text(s) | Value::Code(s)) = self.read(base, f)? else {
            return Err(Signal::Unsupported(
                "assigning a character into a value that is no text".into(),
            ));
        };
        if s.has_marker() {
            Self::char_write_into_marked(s.audited_str(), i)?;
        }
        let mut units: Vec<u16> = s.units();
        let Some(unit) = unit else {
            return Err(Signal::unsupported(format!(
                "assigning {v} to a character of a text (only a UTF-16 character is pinned)",
                v = v.describe()
            )));
        };
        // A position outside 1 to the length plus one raises (corpus:"PA Scalar Contracts"/TextChar_AssignByIndex:
        // 5, 0 and -1 on 'abc'); the position after the last one appends, and past the declared length it raises the
        // length error of an assignment.
        if i < 1 || (i as usize) > units.len() + 1 {
            return al_builtins::native::raise(
                format!(
                    "The value of INDEXING parameter 1 is outside of the permitted range. The current value is: {i}. The permitted range is: from 1 to {}.",
                    units.len()
                ),
                "OutsidePermittedRange",
            );
        }
        let i = i as usize - 1;
        if unit == 0 {
            // The character 0 ends the text there: `T[2] := 0` on 'abc' gives 'a' of length 1
            // (corpus:"LT TextIdx Assign"/TextIndex_CharacterValues, corpus:"LT TextIdx Assign"/TextIndex_CharacterValues#'c0' `c0`). A Code is not pinned.
            if is_code {
                return Err(Signal::Unsupported(
                    "assigning the character 0 to a character of a Code (not pinned)".into(),
                ));
            }
            units.truncate(i);
        } else if i == units.len() {
            units.push(unit);
        } else {
            units[i] = unit;
        }
        if let Some(m) = max.filter(|m| units.len() > *m as usize) {
            if String::from_utf16(&units).is_err() {
                return Err(Signal::Unsupported(
                    "the length error of a text that holds half of a surrogate pair (not pinned)".into(),
                ));
            }
            return al_builtins::native::raise(
                format!(
                    "The length of the string is {}, but it must be less than or equal to {m} characters. Value: {}",
                    units.len(),
                    ops::shown_in_length_error(&String::from_utf16_lossy(&units))
                ),
                "StringLengthExceeded",
            );
        }
        let text = al_builtins::text::Txt::from_units(&units);
        if is_code {
            if text.has_lone() {
                return Err(Signal::Unsupported(
                    "a Code that holds half of a surrogate pair (not pinned)".into(),
                ));
            }
            let text = text.audited_str();
            // A blank written at the last position is cut off like any trailing blank of a Code value: `C[3] := ' '` on 'abc'
            // gives `AB` of length 2 (corpus:"LT TxA Index 1" LT_BU_Index_Write_Code `code blank last`).
            let text = text.trim_end_matches(' ');
            return self.write(base, Value::Code(ops::upper_code_checked(text)?.into()), f);
        }
        self.write(base, Value::Text(text), f)
    }

    /// `T[i] := c` on the text `t` that holds a marker (`al_builtins::native::TEXT_MARKS`), `i` counted from 1. Rendered content
    /// refuses at every position (ADR-040 amendment 2026-11-12, A3b `T[i]` write). Another marker stands for characters that
    /// are not known, so only a position inside the known characters before the first marker is a known position: that write
    /// goes on as for a known text. From the marker on the position is not known, and below 1 the range error would name a
    /// length that is not known: both refuse.
    fn char_write_into_marked(t: &str, i: i64) -> Result<(), Signal> {
        if al_builtins::rendered_text::holds(t) {
            return Err(al_builtins::rendered_text::refusal(
                t,
                "assigning a character of the text (T[i] := c)",
            ));
        }
        let known: usize = t
            .chars()
            .take_while(|c| !al_builtins::native::TEXT_MARKS.contains(c))
            .map(char::len_utf16)
            .sum();
        if usize::try_from(i).is_ok_and(|i| (1..=known).contains(&i)) {
            return Ok(());
        }
        Err(Signal::unsupported(
            "assigning a character of a text at or after characters this runtime does not know, or outside the text \
             (the position and the length are not known)"
                .to_string(),
        ))
    }

    /// A text that holds rendered content, on its way into the variable `p` outside an assignment (the write-back of a
    /// `var` argument of a builtin or a procedure, the loop variable of a `foreach`): it takes the conversion an assignment takes, which lets
    /// it into an unbounded Text and a Variant only (`ops::convert`; ADR-040 amendment 2026-11-12, A5, loss mode L3). An array
    /// (the destination of `CopyArray`, a `var` array parameter) gives each element that holds rendered content the conversion
    /// to its element type (loss mode L23). Any other value is given back as it is.
    pub(crate) fn rendered_into_place(&mut self, p: &ir::Place, v: Value, f: &mut Frame) -> Result<Value, Signal> {
        let rendered = |v: &Value| matches!(v, Value::Text(t) | Value::Code(t) if t.has_marker() && al_builtins::rendered_text::holds(t.audited_str()));
        match &v {
            v2 if rendered(v2) => {
                let ty = self.place_type(p, f);
                ops::convert(v, &ty)
            }
            // An array of a type no text fits (a Byte window passed to an inflate loop) holds no rendered content: the cells are
            // not looked at, so a call costs nothing per cell (al-runner issue 10523).
            Value::Array(_) if self.place_ty(p, f).is_some_and(Self::array_of_no_text) => Ok(v),
            Value::Array(cells) if cells.borrow().iter().any(rendered) => {
                let RtType::Array(_, el) = self.place_type(p, f) else {
                    return Err(Signal::unsupported(
                        "an array that holds rendered content written into a place that is no array".to_string(),
                    ));
                };
                for cell in cells.borrow_mut().iter_mut().filter(|c| rendered(c)) {
                    *cell = ops::convert(cell.clone(), &el)?;
                }
                Ok(v)
            }
            _ => Ok(v),
        }
    }

    /// Whether `ty` is an array whose element type is a number, a Boolean, a Char, a date or a time type or a Guid: no cell of it
    /// holds a Text or a Code value in code BC compiles. The two ways a text reaches a cell of such an array, `CopyArray` from an
    /// array of Text or Variant and a `var` argument of an array of Text or Variant, do not compile (corpus must-not-compile
    /// 4020, 4021 and 4022: AL0193 and AL0133; the same errors for another rank are 1162, 3962 and 4018). The runner still accepts
    /// both (al-runner issue 10538): that is a missing refusal, and this skip does not make it worse than main.
    fn array_of_no_text(ty: &RtType) -> bool {
        let RtType::Array(_, el) = ty else { return false };
        matches!(
            **el,
            RtType::Boolean
                | RtType::Integer
                | RtType::BigInteger
                | RtType::Decimal
                | RtType::Byte
                | RtType::Char
                | RtType::Date
                | RtType::Time
                | RtType::DateTime
                | RtType::Duration
                | RtType::Guid
        )
    }

    /// The cells of row `idx` of the two-dimensional array behind `base`, as (cells, first position, length): `None` for an
    /// array of another number of dimensions or an index that is not one position. A row passed as an argument is a copy for a
    /// value parameter, and for a `var` parameter it is written back into the row when the call returns (corpus
    /// corpus:"LT P128 Array Row"/P128_ArrayRow_ByValue, P128_ArrayRow_ByVar, P128_ArrayRow_TextRowByVar). What
    /// BC does with a row assigned or cleared is not pinned here.
    pub(crate) fn row_range(
        &mut self,
        base: &ir::Place,
        idx: &[ir::Expr],
        f: &mut Frame,
    ) -> Result<Option<(Cells, usize, usize)>, Signal> {
        let RtType::Array(dims, _) = self.place_type(base, f) else {
            return Ok(None);
        };
        // A row is what is left of the array after fixing its first indexes: one of two (`A[2]` of `array[3, 4]`), or one or two of
        // three (corpus:"LT ARR Tests"/ThreeDim_Rows, ThreeDim_RowToShorterParameter). More dimensions are not pinned.
        if dims.len() < 2 || dims.len() > 3 || idx.is_empty() || idx.len() >= dims.len() {
            return Ok(None);
        }
        let mut start = 0usize;
        for (k, e) in idx.iter().enumerate() {
            let i = int(&Self::index_value(e, f)?)?;
            if i < 1 || i > i64::from(dims[k]) {
                return al_builtins::native::raise("Index out of bounds.", "IndexOutOfBounds");
            }
            let below: usize = dims[k + 1..].iter().map(|d| *d as usize).product();
            start += (i as usize - 1) * below;
        }
        let len: usize = dims[idx.len()..].iter().map(|d| *d as usize).product();
        let arr = match self.read(base, f)? {
            Value::Array(a) => a,
            other => return Err(Signal::unsupported(format!("indexing {}", other.describe()))),
        };
        if start + len > arr.borrow().len() {
            return Err(Signal::Unsupported(
                "a row of an array that has fewer cells than it declares (not pinned)".into(),
            ));
        }
        Ok(Some((arr, start, len)))
    }

    /// The array behind `base` and the flat position of `idx` (1-based, row-major).
    pub(crate) fn element(
        &mut self,
        base: &ir::Place,
        idx: &[ir::Expr],
        value_read: bool,
        f: &mut Frame,
    ) -> Result<(Cells, usize), Signal> {
        // The dimensions of an array variable (a local or a global, the usual case) are read where they are
        // declared; `place_type` would clone the type, and its dimension list, on every element access.
        let mut small = [0u32; 4];
        let mut n = usize::MAX;
        {
            let declared = match base {
                ir::Place::Local(i) => Some(&self.engine.program.objects[f.object].routines[f.routine].locals[*i].ty),
                ir::Place::Global(i) => {
                    let o = f.instance.borrow().object as usize;
                    Some(&self.engine.program.objects[o].globals[*i].ty)
                }
                _ => None,
            };
            if let Some(RtType::Array(d, _)) = declared {
                if d.len() <= small.len() {
                    small[..d.len()].copy_from_slice(d);
                    n = d.len();
                }
            }
        }
        let big: Vec<u32>;
        let dims: &[u32] = if n != usize::MAX {
            &small[..n]
        } else {
            let RtType::Array(d, _) = self.place_type(base, f) else {
                return Err(Signal::Unsupported("indexing a non-array".into()));
            };
            big = d;
            &big
        };
        // `A[x]` of a two-dimensional array is a row; what BC does with one (Clear, assignment, an argument) is
        // not pinned (docs/probes-needed.md). It used to be read as the cell at flat position x.
        if idx.len() != dims.len() {
            return Err(Signal::unsupported(format!(
                "a row of a {}-dimensional array (indexed by {} of its dimensions): what BC does with it is not pinned (docs/probes-needed.md)",
                dims.len(),
                idx.len()
            )));
        }
        let arr = match self.read(base, f)? {
            Value::Array(a) => a,
            other => return Err(Signal::unsupported(format!("indexing {}", other.describe()))),
        };
        let mut flat = 0usize;
        for (d, e) in dims.iter().zip(idx) {
            let at = Self::index_value(e, f)?;
            // An element of a one-dimensional array read as a value (`R := A[D]`, corpus:"COL List Index Types"/TryArrayDec, corpus:"COL List Index Types"/TryArrayBig with
            // corpus:"COL List Index Types"/Array_DecimalAndBigIntegerIndex) converts a Decimal or BigInteger index as a checked cast to System.Int32: a fraction or a value past the
            // Int32 range raises ConversionCast. A write, an element taken by reference and an array of more dimensions keep `int`.
            let i = match &at {
                Value::Decimal(_) | Value::BigInteger(_) if value_read && dims.len() == 1 => {
                    match al_builtins::conv::convert_cell(&at, &RtType::Integer) {
                        Some(conv) => int(&conv?)?,
                        None => int(&at)?,
                    }
                }
                _ => int(&at)?,
            };
            // A one-dimensional array is measured by the array the variable holds: a parameter declared `array[3]` takes the caller's
            // array of any length and indexes within it (corpus:"W7 Var Array"; Tests-Bank, Tests-Cash Flow and Tests-SCM-Manufacturing
            // index a parameter within the argument's length), so the check against the length follows below.
            if i < 1 || (dims.len() > 1 && i > i64::from(*d)) {
                // Index out of bounds.: corpus:"LT ARR Tests", corpus:"LT ErT Runtime Errors"/IndexAndRangeErrors
                // (zero, negative and too high), corpus:"LT P129 Array Index".
                let e = al_builtins::native::raise::<()>("Index out of bounds.", "IndexOutOfBounds");
                // The flag leaves the text of a read of element 0 (corpus PR 2462, LTExRaiseSitesExcludeFlag.al
                // `ArrayIndex_AssertError` `read_zero`).
                return Err(match e {
                    Err(e) if i == 0 && value_read && dims.len() == 1 => al_builtins::native::flag_same_text(e),
                    Err(e) => e,
                    Ok(()) => unreachable!("raise is an error"),
                });
            }
            flat = flat * (*d as usize) + (i as usize - 1);
        }
        // A parameter declared with more elements than the argument has (Tests-ERM codeunit 134831 passes
        // an `array[2]` to `var DimensionValue: array[9]`): the stored cells are the argument's. What BC does
        // is not pinned by the corpus, so it is refused rather than indexed out of range.
        // A one-dimensional array passed to a parameter declared with more elements: reading or writing past the argument's
        // elements is an index error (corpus:"LT PnE Array Arg"/SmallerArray_VarParameter, SmallerArray_ByValue).
        if flat >= arr.borrow().len() && dims.len() == 1 {
            // GetLastErrorText(true) leaves the text of a write past the end (errors/last-error/LastErrorFlagRuntimeCodes.al:
            // 188-189, :194) and of a read (IndexSites_ExcludeFlag `arrayread_true`; corpus pull request 1327).
            return al_builtins::native::raise_same_text("Index out of bounds.", "IndexOutOfBounds");
        }
        if flat >= arr.borrow().len() {
            return Err(Signal::unsupported(format!(
                "array element {} of an argument that has {} elements, passed to a parameter declared with {}; not pinned (docs/probes-needed.md)",
                flat + 1,
                arr.borrow().len(),
                dims.iter().map(|d| d.to_string()).collect::<Vec<_>>().join(", ")
            )));
        }
        Ok((arr, flat))
    }
}

impl Session {
    /// The value of a constant node. The ones that cost something to build are built once per session.
    #[inline(always)]
    pub(crate) fn constant_once(&mut self, c: &ir::Const) -> Value {
        match c {
            ir::Const::Integer(i) => Value::Integer(*i),
            ir::Const::Boolean(b) => Value::Boolean(*b),
            ir::Const::Decimal(_) | ir::Const::Text(_) | ir::Const::Option(..) => self.constant_cached(c),
            other => constant(other),
        }
    }

    #[inline(never)]
    pub(crate) fn constant_cached(&mut self, c: &ir::Const) -> Value {
        let key = c as *const ir::Const as usize;
        if let Some(v) = self.constants.get(&key) {
            return v.clone();
        }
        let v = constant(c);
        // A literal at the limit of a Decimal is built on every run, so each run marks its assumption.
        if !ops::held_at_limit(&v) {
            self.constants.insert(key, v.clone());
        }
        v
    }
}

/// The field writer of a compound assignment with operator `op`, for the four the cells measure.
fn compound_write(op: ir::BinOp) -> Option<ops::FieldWrite> {
    let arith = match op {
        ir::BinOp::Add => ops::Arith::Add,
        ir::BinOp::Sub => ops::Arith::Sub,
        ir::BinOp::Mul => ops::Arith::Mul,
        ir::BinOp::Div => ops::Arith::Div,
        _ => return None,
    };
    Some(ops::FieldWrite::Compound(arith))
}

/// The value of Decimal literal `s`: 18 significant digits (corpus:"LT Literals Risky":
/// P195_Literal_DecimalTwentyDigits: `123456789012345.12345 * 2` is `246913578024690.246`), or `Err` with its digits for
/// one whose 18-digit round-up passes the largest .NET Decimal.
fn decimal_literal(s: &str) -> Result<rust_decimal::Decimal, rust_decimal::Decimal> {
    let d: rust_decimal::Decimal = s.parse().expect("decimal literal from the lowerer");
    if d.abs().mantissa() <= 999_999_999_999_999_999 {
        return Ok(d);
    }
    d.round_sf_with_strategy(18, rust_decimal::RoundingStrategy::MidpointAwayFromZero)
        .ok_or(d)
}

/// Whether `l` and `r` are both Decimal literals and one of them is at the limit of a Decimal (`Op::ConstBesideLiteral`).
pub(crate) fn literals_at_limit(l: &ir::Expr, r: &ir::Expr) -> bool {
    let lit = |e: &ir::Expr| match e {
        ir::Expr::Const(ir::Const::Decimal(s)) => Some(decimal_literal(s).is_err()),
        _ => None,
    };
    matches!((lit(l), lit(r)), (Some(a), Some(b)) if a || b)
}

/// The Decimal literal `c` as main builds it beside another literal: a literal at the limit keeps its digits.
pub(crate) fn literal_beside_literal(c: &ir::Const) -> Value {
    match c {
        ir::Const::Decimal(s) => Value::Decimal(decimal_literal(s).unwrap_or_else(|d| d)),
        other => constant(other),
    }
}

pub(crate) fn constant(c: &ir::Const) -> Value {
    match c {
        ir::Const::Boolean(b) => Value::Boolean(*b),
        ir::Const::Integer(i) => Value::Integer(*i),
        ir::Const::BigInteger(i) => Value::BigInteger(*i),
        // One whose round-up passes the largest .NET Decimal holds what `ops::literal_at_limit` says.
        ir::Const::Decimal(s) => Value::Decimal(decimal_literal(s).unwrap_or_else(ops::literal_at_limit)),
        ir::Const::Text(s) => Value::Text(s.clone().into()),
        ir::Const::Date(d) => Value::Date(*d, false),
        ir::Const::Time(t) => Value::Time(*t),
        ir::Const::DateTime(t) => Value::DateTime(*t),
        ir::Const::Option(i, m) => Value::Option(*i, m.clone().into()),
        ir::Const::Enum(o, v) => Value::Enum(*o, *v),
        ir::Const::DateFormula(f) => Value::DateFormula(f.clone()),
        ir::Const::Guid(g) => Value::Guid(*g),
        ir::Const::FieldPos(p) => Value::Integer(*p as i32),
    }
}

/// What the type of a `for` counter variable decides, found once per loop.
#[derive(Clone, Copy)]
pub(crate) struct ForKind {
    pub(crate) is_boolean: bool,
    pub(crate) is_integer: bool,
}

impl ForKind {
    #[inline(always)]
    pub(crate) fn of(ty: &RtType) -> ForKind {
        ForKind {
            is_boolean: matches!(ty, RtType::Boolean),
            is_integer: matches!(ty, RtType::Integer),
        }
    }
}

/// Why a global handed to a procedure that does not alias it is not reached by its name while the call runs.
const ONE_VARIABLE_NOT_PINNED: &str = "(whether the parameter and the global are one variable is not pinned)";

/// The global of the frame's own instance that parameter `slot` aliases.
pub(crate) fn own_alias_of_slot(f: &Frame, slot: usize) -> Option<usize> {
    f.aliases
        .iter()
        .find(|(s, inst, _)| *s == slot && Rc::ptr_eq(inst, &f.instance))
        .map(|(_, _, g)| *g)
}

/// The parameter of the frame that aliases global `g` of the frame's own instance.
fn own_alias_of_global(f: &Frame, g: usize) -> Option<usize> {
    f.aliases
        .iter()
        .find(|(_, inst, x)| *x == g && Rc::ptr_eq(inst, &f.instance))
        .map(|(s, _, _)| *s)
}

/// The values whose `var` passing is a copy in the runtime: a record, codeunit, list and the other handle kinds are shared
/// objects, so their parameter already is the caller's variable.
fn is_alias_scalar(v: &Value) -> bool {
    matches!(
        v,
        Value::Boolean(_)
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
    )
}

/// The counter of a `for` loop over Dates (corpus:"LT SyT Control Flow"/QX_ForLoop_DateControlVariable, QX_ForLoop_DateControlVariable): the
/// day number twice, plus one for a closing date, so that a closing date sorts after its day and before the next one
/// (`to ClosingDate(31.12.2023)` visits 30.12 and 31.12).
pub(crate) fn date_key(v: &Value) -> i64 {
    match v {
        Value::Date(d, closing) => i64::from(*d) * 2 + i64::from(*closing),
        _ => 0,
    }
}

/// The Date a [`date_key`] stands for.
pub(crate) fn date_of_key(k: i64) -> Value {
    Value::Date((k.div_euclid(2)) as i32, k.rem_euclid(2) == 1)
}

/// A value whose store into a local [`Session::write_as_general`] makes as it is, through `option_param_store` only: a
/// scalar that owns nothing, and an InStream or OutStream handle. Every check of that function is on another kind of value
/// (Unknown, SqlCount, a FilterPageBuilder, KeyRef or RecordRef handle, a Record, a Blob) or on another place (a field, a
/// global, an array element).
#[inline(always)]
fn stored_as_is(v: &Value) -> bool {
    matches!(
        v,
        Value::Null
            | Value::Boolean(_)
            | Value::Integer(_)
            | Value::BigInteger(_)
            | Value::Decimal(_)
            | Value::Byte(_)
            | Value::Char(_)
            | Value::Date(..)
            | Value::Time(_)
            | Value::DateTime(_)
            | Value::Duration(_)
            | Value::Guid(_)
            | Value::Enum(..)
            | Value::Library(
                al_builtins::library_kind::LibraryKind::InStream | al_builtins::library_kind::LibraryKind::OutStream,
                _
            )
    )
}

/// `ClearAll` gives global `new`, the fresh value that replaces `old`, the temporary table of `old` when `old` is a
/// temporary record, and each element of an array of temporary records the table of its old element (the elements share
/// one table; `Session::clear_all_temp_arrays` names the arrays of an owner that keep theirs, and a store reset in place
/// keeps its own, `Session::reset_keeping_rows`): a global temporary record keeps its rows, as Clear leaves them
/// (corpus:"Probe Type Forms"/Clear_TemporaryRecordWithRows_ThenCount); ClearAll does the same: real BC 29 keeps both
/// rows of a codeunit's global temporary record and drops its filter, called directly and through Codeunit.Run
/// (corpus:"LT Priority Assumptions"/ClearAll_TemporaryGlobalRecord_DirectCall, corpus:"LT Priority Assumptions"/ClearAll_TemporaryGlobalRecord_ThroughCodeunitRun, ClearAll_TemporaryGlobalRecord_*). Pinned for a codeunit's global temporary record;
/// the same for a report's or a page's is not. An array keeps its table only in the cells `Session::clear_all_temp_arrays`
/// names (assumption clear-shared-codeunit).
pub(crate) fn keep_temp_table(old: &Value, new: &Value) {
    match (old, new) {
        (Value::Record(old), Value::Record(new)) => {
            let id = old.borrow().temp_id.clone();
            if id.is_some() && old.borrow().temporary {
                new.borrow_mut().temp_id = id;
            }
        }
        (Value::Array(old), Value::Array(new)) => {
            for (o, n) in old.borrow().iter().zip(new.borrow().iter()) {
                if matches!((o, n), (Value::Record(_), Value::Record(_))) {
                    keep_temp_table(o, n);
                }
            }
        }
        _ => {}
    }
}

/// Hashes a node address: a multiply, where the default hasher reads eight bytes through SipHash.
#[derive(Default, Clone, Copy)]
pub(crate) struct PtrHash(u64);

impl std::hash::BuildHasher for PtrHash {
    type Hasher = PtrHash;
    fn build_hasher(&self) -> PtrHash {
        PtrHash(0)
    }
}

impl std::hash::Hasher for PtrHash {
    fn finish(&self) -> u64 {
        self.0
    }
    fn write(&mut self, bytes: &[u8]) {
        for b in bytes {
            self.0 = (self.0.rotate_left(8) ^ u64::from(*b)).wrapping_mul(0x9E37_79B9_7F4A_7C15);
        }
    }
    fn write_usize(&mut self, n: usize) {
        self.0 = (n as u64).wrapping_mul(0x9E37_79B9_7F4A_7C15);
    }
}

/// A value used as an integer (an array index, a for-loop bound).
pub(crate) fn int(v: &Value) -> Result<i64, Signal> {
    match v {
        Value::Integer(i) => Ok(i64::from(*i)),
        Value::BigInteger(i) => Ok(*i),
        Value::Byte(b) => Ok(i64::from(*b)),
        Value::Char(c) => Ok(i64::from(*c)),
        // An Option member is its ordinal where an integer is wanted (an array index, a for-loop bound).
        Value::Option(n, _) => Ok(i64::from(*n)),
        // A Decimal with a whole value is a for-loop bound (`for x := 1 to ServLine."Qty. to Ship"`); a fractional one is not pinned.
        Value::Decimal(d) if d.fract() == rust_decimal::Decimal::ZERO => rust_decimal::prelude::ToPrimitive::to_i64(d)
            .ok_or_else(|| Signal::unsupported(format!("Decimal {d} used as an integer"))),
        other => Err(Signal::unsupported(format!("{} used as an integer", other.describe()))),
    }
}
