//! A part whose link value fails its validation as a Card or ListPlus host opens (al-runner issue 7392).
//!
//! On the four measured shapes BC swallows the error as it does on a Document host (`part_open_link_validate_failed`):
//! - a Card whose part sets AutoSplitKey (corpus:"PGA LV Link Validate Hosts"/CardSplit_EmptyLines_LinkValidateFails),
//!   DelayedInsert (corpus:"PGA LV Link Validate Hosts"/CardDelayed_EmptyLines_LinkValidateFails) or both
//!   (corpus:"PGA LV Link Validate Hosts"/CardBoth_EmptyLines_LinkValidateFails);
//! - a ListPlus whose part sets both (corpus:"PGA LV Link Validate Hosts"/ListPlusBoth_EmptyLines_LinkValidateFails).
//!
//! `measured_failed_link_host` reads those cells by equality: how the page opens, the properties, controls and code of both
//! pages, the link and its fields, the one row of the host's table and the error. The other fields of the two tables are not
//! read. Any other shape stays refused. Until the page closes only the calls the cells make run, in their order and once each
//! (a test may leave one out): GoToKey of the row the host stands on, Last() on the part and SetValue of a text on a plain Text
//! field of it, each in a TryFunction whose result the test uses and with nothing written since the open, and a plain Close.

use super::*;
use al_builtins::builtin_id::BuiltinId;
use al_builtins::native::AlError;
use al_builtins::page_op::PageMethod;

/// The page properties the hosts and the parts of the cells set.
const PAGE_PROPS: &[&str] = &["PageType", "SourceTable", "ApplicationArea", "UsageCategory"];
/// Those only the parts set.
const PART_PROPS: &[&str] = &["AutoSplitKey", "DelayedInsert"];
/// The properties of the part control.
const PART_CONTROL_PROPS: &[&str] = &["applicationarea", "subpagelink", "updatepropagation"];

impl Session {
    /// Whether part `part`, whose link value just failed its validation with `e`, and its host are one of the four measured
    /// shapes of the module doc.
    pub(super) fn measured_failed_link_host(&mut self, part: &St, e: &AlError) -> Result<bool, Signal> {
        let Some((host, control)) = part
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, c)| h.upgrade().map(|h| (h, *c)))
        else {
            return Ok(false);
        };
        Ok(self.failed_link_open_measured(&host)
            && self.failed_link_pages_measured(&host, control, part)
            && self.failed_link_tables_measured(&host, control, part, e)?)
    }

    /// The test opened the host with OpenEdit, onto a stored row, in a TryFunction whose result it uses.
    fn failed_link_open_measured(&self, host: &St) -> bool {
        let h = host.borrow();
        h.test_open_edit()
            && !h.lookup
            && h.cursor == Cursor::Row
            && !h.draft
            && h.parts.len() == 1
            && h.hidden_parts.is_empty()
            && self.page_call_of_own_used_try_alone()
            && self.frames.last().is_some_and(|&caller| {
                let objects = &self.engine.program.objects;
                objects[caller].app == objects[h.object as usize].app
            })
    }

    /// The pages: a Card or ListPlus without code, and a ListPart whose only code is OnNewRecord and OnAfterGetCurrRecord.
    fn failed_link_pages_measured(&self, host: &St, control: usize, part: &St) -> bool {
        let engine = self.engine();
        let objects = &engine.program.objects;
        let (h, p) = (host.borrow().object as usize, part.borrow().object as usize);
        let only = |o: usize, more: &[&str]| {
            objects[o]
                .properties
                .iter()
                .all(|(k, _)| PAGE_PROPS.iter().chain(more).any(|name| k.eq_ignore_ascii_case(name)))
        };
        let on = |name: &str| (objects[p].properties.iter()).any(|(k, v)| k.eq_ignore_ascii_case(name) && is_true(v));
        let shape = match engine.object_facts[h].page_type {
            Some(al_ir::PageType::Card) => on("AutoSplitKey") || on("DelayedInsert"),
            Some(al_ir::PageType::ListPlus) => on("AutoSplitKey") && on("DelayedInsert"),
            _ => false,
        };
        let part_page = page_of(&engine, part);
        let new_record = part_page.triggers.iter().find(|(n, _)| n == "onnewrecord");
        let ctl = &page_of(&engine, host).controls[control];
        shape
            && only(h, &[])
            && only(p, PART_PROPS)
            && objects[h].app == objects[p].app
            && self.unextended_unsubscribed(host)
            && self.unextended_unsubscribed(part)
            && engine.object_facts[p].page_type_lower() == "listpart"
            && objects[h].routines.is_empty()
            && objects[p].routines.len() == 2
            && self.declares(part, "onaftergetcurrrecord")
            // The cells log neither BelowxRec nor xRec.
            && new_record.is_some_and(|&(_, r)| !reads_first_parameter(&objects[p].routines[r]))
            && (0..2).all(|r| !crate::pages::validate_xrec::reads_xrec(&engine.program, p, p, r))
            && plain_controls(page_of(&engine, host), Some(control))
            && plain_controls(part_page, None)
            && !ctl.factbox
            && ctl.props.iter().all(|(k, _)| PART_CONTROL_PROPS.contains(&k.as_str()))
            && ctl
                .prop("updatepropagation")
                .is_some_and(|v| matches!(v, ir::PropVal::Lit(t) if t.eq_ignore_ascii_case("Both")))
    }

    /// The tables: `"Head Code" = field("Code")`, two Code fields, the host's whole key and the first field of the part's key
    /// before an Integer; the error is an `Error(...)` statement of that field's own OnValidate, which wrote nothing.
    fn failed_link_tables_measured(
        &mut self,
        host: &St,
        control: usize,
        part: &St,
        e: &AlError,
    ) -> Result<bool, Signal> {
        let engine = self.engine();
        let (linked, host_field) = match page_of(&engine, host).controls[control].part_link.as_ref() {
            Some(ir::PartLink {
                entries,
                view: None,
                provider: None,
                ..
            }) => match entries.as_slice() {
                [ir::LinkEntry::Field(linked, host_field)] => (*linked, *host_field),
                _ => return Ok(false),
            },
            _ => return Ok(false),
        };
        let (host_rec, rec) = (self.page_rec(host), self.page_rec(part));
        let (head, line) = (self.table(&host_rec)?, self.table(&rec)?);
        let objects = &engine.program.objects;
        let (h, p) = (host.borrow().object as usize, part.borrow().object as usize);
        let own_app =
            objects[head.object as usize].app == objects[h].app && objects[line.object as usize].app == objects[p].app;
        let stored = |r: &Rec| !r.borrow().temporary;
        let code = |t: &RtType| matches!(t, RtType::Code(_));
        let keys = head.keys[0].as_slice() == [host_field]
            && matches!(line.keys[0].as_slice(), [first, last]
                if *first == linked && matches!(line.fields[*last].ty, RtType::Integer))
            && code(&head.fields[host_field].ty)
            && code(&line.fields[linked].ty);
        let blank = matches!(&host_rec.borrow().fields[host_field], Value::Code(c) if c.is_empty());
        let schema = objects[line.object as usize].table.as_ref().expect("table");
        let field = &schema.fields[linked];
        let own_trigger = field
            .on_validate
            .filter(|_| field.ext_before_validate.is_empty() && field.ext_after_validate.is_empty() && !field.relation);
        let Some((object, routine)) = own_trigger else {
            return Ok(false);
        };
        let raised_there = e.code == "Dialog"
            && !e.message.is_empty()
            && e.raised_by.call == Some(BuiltinId::must("Dialog.Error#2"))
            && matches!(e.frames(), [f] if (f.object as usize, f.routine as usize) == (object, routine));
        Ok(own_app
            && stored(&host_rec)
            && stored(&rec)
            && keys
            && !blank
            && self.view_row_count(host)? == 1
            && raised_there
            && !crate::pages::validate_xrec::reads_xrec(&engine.program, object, object, routine)
            && !self.listened(&line, "onbeforevalidateevent", Some(&field.name))?
            && !self.listened(&line, "onaftervalidateevent", Some(&field.name))?
            && self.nothing_written_since_link_stamp(part))
    }

    /// Whether no Record write, Commit or rollback followed the stamp of the link value on `part`.
    fn nothing_written_since_link_stamp(&self, part: &St) -> bool {
        (part.borrow().link_stamped_at)
            .and_then(|mark| self.tx.writes_since(mark))
            .is_some_and(<[_]>::is_empty)
    }

    /// Whether `part` was served by `measured_failed_link_host`: a failed link on a host that is no Document page.
    fn failed_link_off_document(&self, host: &St, part: &St) -> bool {
        part.borrow().link_validate_failed
            && self.engine.object_facts[host.borrow().object as usize].page_type != Some(al_ir::PageType::Document)
    }

    /// The end of the open of a part `measured_failed_link_host` served: its two triggers ran without an error and wrote nothing.
    pub(super) fn failed_link_triggers_measured(&self, part: &St, ran: Result<(), Signal>) -> Result<(), Signal> {
        match ran {
            Err(Signal::Error(_)) => unsupported(
                "a trigger of a part that raised an error after the part's link value failed its validation on a Card or ListPlus host (not pinned)",
            ),
            Ok(()) if !self.nothing_written_since_link_stamp(part) => unsupported(
                "a trigger of a part that wrote after the part's link value failed its validation on a Card or ListPlus host (not pinned)",
            ),
            other => other,
        }
    }

    /// A test call `name` on control `c` while a part of the page, or the page as a part, holds a failed link.
    pub(in crate::pages) fn control_call_after_failed_link(
        &self,
        c: &ControlRef,
        name: PageMethod,
        args: &[Value],
    ) -> Result<(), Signal> {
        self.refuse_after_failed_link(&c.page, name, true, args)?;
        if !c.page.borrow().link_validate_failed {
            return Ok(());
        }
        // corpus:"LT QJ Part Propagation Tests"/QT_ValPartSplit_Empty_Last_KeyValidateErrors `type|text = The row does not exist on the
        // TestPage.`, `type|code = TestRowNotFound`, nothing logged or stored; corpus:"LT QJ Part Propagation Tests"/QT_ValPartPlain_Empty_Last_KeyValidateErrors QT_ValPartPlain_.
        if name == PageMethod::SetValue {
            let host = c.page.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
            let off_document = host.is_some_and(|host| self.failed_link_off_document(&host, &c.page));
            if off_document && !self.failed_link_write_measured(c, args)? {
                return refused_after_failed_link(name);
            }
            return Err(row_not_found());
        }
        unsupported(format!(
            "TestField.{name} on a part whose link value failed its validation as the host opened (not pinned)"
        ))
    }

    /// A test call on page `st`, the host or the part, after `measured_failed_link_host` served the open: refused unless the
    /// cells make it (module doc). `control`: the call is on a control of the page.
    pub(in crate::pages) fn refuse_after_failed_link(
        &self,
        st: &St,
        name: PageMethod,
        control: bool,
        args: &[Value],
    ) -> Result<(), Signal> {
        if !st.borrow().open {
            return Ok(());
        }
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let on_host = host.is_none();
        let part = match host {
            Some(host) => self.failed_link_off_document(&host, st).then(|| st.clone()),
            None => (st.borrow().parts.iter())
                .find(|(_, part)| self.failed_link_off_document(st, part))
                .map(|(_, part)| part.clone()),
        };
        let Some(part) = part else {
            return Ok(());
        };
        let call = match (on_host, control, name) {
            (true, false, PageMethod::GoToKey) => FailedLinkCall::GoToKey,
            (false, false, PageMethod::Last) => FailedLinkCall::Last,
            (false, true, PageMethod::SetValue) => FailedLinkCall::SetValue,
            (true, false, PageMethod::Close) => FailedLinkCall::Close,
            // Refused as on a Document host (`part_call_after_link_validate_failed`, `control_call_after_failed_link`).
            (false, ..) => return Ok(()),
            _ => return refused_after_failed_link(name),
        };
        let in_order = part.borrow().failed_link_call.is_none_or(|before| before < call);
        let measured = in_order
            && match call {
                FailedLinkCall::Close => !self.used_try_running() && self.tx.assert_frames.is_empty(),
                _ => self.nothing_written_since_link_stamp(&part) && self.page_call_of_own_used_try_alone(),
            }
            && (call != FailedLinkCall::GoToKey || {
                let key = self.row_key(&self.page_rec(st))?;
                key.len() == args.len()
                    && (key.iter().zip(args)).all(|(k, a)| ops::compare(k, a).is_ok_and(|c| c.is_eq()))
            });
        part.borrow_mut().failed_link_call = Some(call);
        if measured {
            return Ok(());
        }
        refused_after_failed_link(name)
    }

    /// Whether `target` is a control over a Text field of the part's table outside its key, as the cells write it, and `args`
    /// one text that fits it. The controls have no property of their own (`plain_controls`).
    fn failed_link_write_measured(&self, c: &ControlRef, args: &[Value]) -> Result<bool, Signal> {
        let (ControlTarget::Control(idx), None, [Value::Text(text)]) = (&c.target, c.by_id, args) else {
            return Ok(false);
        };
        let engine = self.engine();
        let ir::Binding::Field(pos) = page_of(&engine, &c.page).controls[*idx].binding else {
            return Ok(false);
        };
        let table = self.table(&self.page_rec(&c.page))?;
        let schema = engine.program.objects[table.object as usize]
            .table
            .as_ref()
            .expect("table");
        let field = &schema.fields[pos];
        let length = text.encode_utf16().count();
        Ok(!table.keys[0].contains(&pos)
            && matches!(field.ty, RtType::Text(Some(max)) if (1..=max as usize).contains(&length))
            && (field.properties.iter()).all(|(k, _)| k.eq_ignore_ascii_case("DataClassification"))
            && field.stored
            && field.on_validate.is_none()
            && field.ext_before_validate.is_empty()
            && field.ext_after_validate.is_empty())
    }
}

/// The calls a test may make after a failed link, in the order of the cells.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub(in crate::pages) enum FailedLinkCall {
    GoToKey,
    Last,
    SetValue,
    Close,
}

fn refused_after_failed_link<T>(name: PageMethod) -> Result<T, Signal> {
    unsupported(format!(
        "{name} after the link value of a part failed its validation as a Card or ListPlus host opened (not pinned)"
    ))
}

/// Whether every control of `page` but `part` is a group, a repeater or a control over a field, with no property but
/// ApplicationArea.
fn plain_controls(page: &ir::Page, part: Option<usize>) -> bool {
    page.controls.iter().enumerate().all(|(i, c)| {
        Some(i) == part
            || (c.props.iter().all(|(k, _)| k == "applicationarea")
                && matches!(
                    (&c.kind, &c.binding),
                    (ir::ControlKind::Group | ir::ControlKind::Repeater, _)
                        | (ir::ControlKind::Field, ir::Binding::Field(_))
                ))
    })
}

/// Whether routine `r` reads its first parameter.
fn reads_first_parameter(r: &ir::Routine) -> bool {
    let first = |p: &ir::Place| matches!(p, ir::Place::Local(0));
    let passed = |args: &[ir::Arg]| args.iter().any(|a| matches!(a, ir::Arg::Ref(p) if first(p)));
    let mut found = false;
    ir::types::for_each_expr_post(r.body.stmts(), &mut |x| {
        found |= match x {
            ir::Expr::Load(p) => first(p),
            ir::Expr::Call { args, .. } | ir::Expr::InterfaceCall { args, .. } | ir::Expr::Builtin { args, .. } => {
                passed(args)
            }
            _ => false,
        }
    });
    found
}
