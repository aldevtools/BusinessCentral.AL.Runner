//! The variable behind a report request page control, for the Enum shape corpus PR 3108 measures (al-runner issues
//! 12637 and 12638): a field of a global record, an element of a global array and a variable of the `requestpage`
//! section.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The prefix al-sema gives the slot of a variable of a `requestpage` section.
pub(super) const SECTION_PREFIX: &str = "requestpage.";

/// What the measured control binds: the Enum of the variable, and whether the variable is declared in the
/// `requestpage` section (a `Binding::Var` control, which main does not run at all).
pub(super) struct Bound {
    pub enum_id: u32,
    pub section_variable: bool,
}

impl Session {
    /// The report's own field control of the measured shape: in a group, ApplicationArea only, no `modify` of an
    /// extension, an OnValidate, on a request page with no source table and no SaveValues, over an Enum field of a
    /// global record that is not temporary and no data item (no table OnValidate on the field), an element of a
    /// global Enum array, or an Enum variable of the `requestpage` section. A page opened with a parameters text is
    /// not measured.
    pub(super) fn request_bound_enum(&self, st: &St, idx: usize) -> Option<Bound> {
        if !self.is_request_page(st) || self.has_source(st) || self.save_values(st) {
            return None;
        }
        if st.borrow().request_seed.as_deref().is_some_and(|s| !s.is_empty()) {
            return None;
        }
        let engine = self.engine();
        let report = &engine.program.objects[st.borrow().object as usize];
        let items = &report.report.as_ref()?.items;
        let controls = &page_of(&engine, st).controls;
        let ctl = &controls[idx];
        let groups_only = |mut at: Option<usize>| {
            let grouped = at.is_some();
            while let Some(p) = at {
                let g = &controls[p];
                if g.kind != ir::ControlKind::Group || g.props.iter().any(|(n, _)| n != "applicationarea") {
                    return false;
                }
                at = g.parent;
            }
            grouped
        };
        let has_validate = ctl.triggers.iter().any(|(n, _)| n == "onvalidate");
        let plain = ctl.kind == ir::ControlKind::Field
            && ctl.owner.is_none()
            && ctl.ext_triggers.is_empty()
            && ctl.ext_modifies.is_empty()
            && ctl.props.iter().all(|(n, _)| n == "applicationarea")
            && ctl
                .triggers
                .iter()
                .all(|(n, _)| n == "onvalidate" || n == "__sourceset")
            && has_validate
            && groups_only(ctl.parent);
        if !plain {
            return None;
        }
        let global = |slot: usize| report.globals.get(slot);
        let bound = |ty: &RtType, section_variable| match ty {
            RtType::Enum(id) => Some(Bound {
                enum_id: *id,
                section_variable,
            }),
            _ => None,
        };
        match ctl.binding {
            ir::Binding::Var(slot) => {
                let g = global(slot)?;
                bound(&g.ty, true).filter(|_| g.name.starts_with(SECTION_PREFIX))
            }
            ir::Binding::Expr(_) => {
                if let (Some((t, p)), Some(slot)) = (ctl.var_field, ctl.var_slot) {
                    let record = matches!(global(slot).map(|g| &g.ty), Some(RtType::Record(_, false)))
                        && !items.iter().any(|i| i.slot == Some(slot));
                    let field = &engine.program.objects[t].table.as_ref()?.fields[p];
                    let plain_field = field.on_validate.is_none()
                        && field.ext_before_validate.is_empty()
                        && field.ext_after_validate.is_empty();
                    return bound(&field.ty, false).filter(|_| record && plain_field);
                }
                let (slot, _) = ctl.array_element?;
                match &global(slot)?.ty {
                    RtType::Array(_, element) => bound(element, false),
                    _ => None,
                }
            }
            _ => None,
        }
    }

    /// Whether control `idx` is over a variable of the report's `requestpage` section.
    pub(super) fn over_section_variable(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let ir::Binding::Var(slot) = page_of(&engine, st).controls[idx].binding else {
            return false;
        };
        page_of(&engine, st).controls[idx].owner.is_none()
            && self.is_request_page(st)
            && engine.program.objects[st.borrow().object as usize]
                .globals
                .get(slot)
                .is_some_and(|g| g.name.starts_with(SECTION_PREFIX))
    }

    /// A request page with a control over a section variable opens only when every such control is of the measured
    /// shape.
    pub(super) fn check_section_variables(&self, st: &St) -> Result<(), Signal> {
        let count = page_of(&self.engine(), st).controls.len();
        for idx in (0..count).filter(|i| self.over_section_variable(st, *i)) {
            if self.request_bound_enum(st, idx).is_none() {
                return unsupported(
                    "a request page control of this shape over a variable of the requestpage section (not pinned)",
                );
            }
            assume(Assumption::RequestPageEnumBinding);
        }
        Ok(())
    }

    /// The type SetValue takes on a measured control: its Enum, for a Text not in a Variant that is the name of one
    /// of its members and what that member shows. Every other entry keeps the caller's answer on a
    /// record field or array element, and is refused on a section variable.
    pub(super) fn request_bound_entry(
        &self,
        st: &St,
        idx: usize,
        arg: &Value,
        from_variant: bool,
    ) -> Result<Option<RtType>, Signal> {
        let Some(bound) = self.request_bound_enum(st, idx) else {
            return Ok(None);
        };
        let engine = self.engine();
        let object = &engine.program.objects[bound.enum_id as usize];
        // The measured members show their name; one with another caption is not measured.
        let shows_name = |v: i32, n: &str| object.enum_captions.iter().all(|(w, c)| *w != v || c.as_str() == n);
        let named = !from_variant
            && matches!(arg, Value::Text(t) | Value::Code(t)
            if object.enum_values.iter().any(|(v, n)| {
                !n.trim().is_empty() && n.as_str() == &**t && shows_name(*v, n.as_str())
            }));
        if named {
            assume(Assumption::RequestPageEnumBinding);
            return Ok(Some(RtType::Enum(bound.enum_id)));
        }
        if bound.section_variable {
            return unsupported(
                "SetValue of this entry on a request page control over a variable of the requestpage section (not pinned)",
            );
        }
        Ok(None)
    }
}
