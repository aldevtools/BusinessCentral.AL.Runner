//! The variable behind a report request page control. The control has the declared type of that variable, whatever the
//! binding: a field of a global record, an element of a global array and a variable of the `requestpage` section behave
//! as a report variable does (al-runner issues 12637 and 12638; corpus pull request 3134, codeunit "LT RqM Tests",
//! 5 bindings by 14 types; assumption `request-page-control-binding`).

use super::*;
use crate::hostvalues::same_value;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::Instance;

/// The prefix al-sema gives the slot of a variable of a `requestpage` section.
const SECTION_PREFIX: &str = "requestpage.";

/// The name a variable of the `requestpage` section is declared with, for a slot of one.
fn section_name(slot: &ir::Slot) -> Option<&str> {
    slot.name.strip_prefix(SECTION_PREFIX)
}

/// The name of the variable `slot` in a parameters text, for the writer and the reader: as declared, also for a variable of the
/// `requestpage` section (corpus pull request 3134, "LT RqM Tests" M4Parameters).
pub(super) fn parameter_name(slot: &ir::Slot) -> &str {
    section_name(slot).unwrap_or(&slot.name)
}

/// The part of a global a control is bound to.
#[derive(Clone, Copy)]
enum Part {
    /// The field at this position of a record.
    Field(usize),
    /// The element at this 0-based position of an array.
    Element(usize),
}

/// A record field or array element behind a control of the report's own request page: the global slot and the part.
#[derive(Clone, Copy)]
pub(super) struct Place {
    slot: usize,
    part: Part,
}

impl Place {
    fn read(self, inst: &Rc<RefCell<Instance>>) -> Value {
        match (&inst.borrow().globals[self.slot], self.part) {
            (Value::Record(r), Part::Field(p)) => r.borrow().fields[p].clone(),
            (Value::Array(a), Part::Element(i)) => a.borrow()[i].clone(),
            _ => Value::Null,
        }
    }

    fn write(self, inst: &Rc<RefCell<Instance>>, v: Value) {
        match (&inst.borrow().globals[self.slot], self.part) {
            (Value::Record(r), Part::Field(p)) => r.borrow_mut().fields[p] = v,
            (Value::Array(a), Part::Element(i)) => a.borrow_mut()[i] = v,
            _ => {}
        }
    }
}

/// The value types measured on every binding (G01Text to X14Enum). al-sema `pages::served_section_names` lists the same.
fn measured_type(ty: &RtType) -> bool {
    matches!(
        ty,
        RtType::Text(_)
            | RtType::Code(_)
            | RtType::Integer
            | RtType::BigInteger
            | RtType::Decimal
            | RtType::Boolean
            | RtType::Date
            | RtType::Time
            | RtType::DateTime
            | RtType::Duration
            | RtType::Guid
            | RtType::DateFormula
            | RtType::Option(_)
            | RtType::Enum(_)
    )
}

/// The record field or array element behind the control `ctl` of report `object`, and its declared type. A field of a data
/// item is not measured.
fn place_of(program: &ir::Program, object: usize, ctl: &ir::Control) -> Option<(Place, RtType)> {
    if !matches!(ctl.binding, ir::Binding::Expr(_)) || ctl.owner.is_some() || ctl.trigger("__sourceset").is_none() {
        return None;
    }
    let report = &program.objects[object];
    let items = &report.report.as_ref()?.items;
    let (slot, part, ty) = if let (Some((t, p)), Some(slot)) = (ctl.var_field, ctl.var_slot) {
        let ty = program.objects[t].table.as_ref()?.fields[p].ty.clone();
        let global =
            matches!(report.globals.get(slot)?.ty, RtType::Record(..)) && !items.iter().any(|i| i.slot == Some(slot));
        (slot, Part::Field(p), global.then_some(ty)?)
    } else {
        let (slot, element) = ctl.array_element?;
        let RtType::Array(_, ty) = &report.globals.get(slot)?.ty else {
            return None;
        };
        (slot, Part::Element(element), (**ty).clone())
    };
    measured_type(&ty).then_some((Place { slot, part }, ty))
}

impl Session {
    /// Whether the page of `st` is a request page without a source record, the one page measured.
    fn sourceless_request_page(&self, st: &St) -> bool {
        self.is_request_page(st) && !self.has_source(st)
    }

    /// Whether neither the page, the control `idx` nor a group around it takes entries away: `Editable`, `Enabled` and
    /// `Visible` are absent or `true`, the one value measured (corpus pull request 3134, "LT RqM Tests"). Another value
    /// keeps the base result.
    fn request_control_open(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let controls = &page_of(&engine, st).controls;
        let open = |i: usize| {
            ["editable", "enabled", "visible"].iter().all(|p| {
                controls[i]
                    .prop(p)
                    .is_none_or(|v| matches!(v, ir::PropVal::Lit(v) if v.eq_ignore_ascii_case("true")))
            })
        };
        !self.says_editable_false(st) && std::iter::successors(Some(idx), |&i| controls[i].parent).all(open)
    }

    /// The declared type of the record field or array element behind control `idx`. Asked where the value the control shows
    /// does not name its type (`control_type`).
    pub(super) fn request_bound_type(&self, st: &St, idx: usize) -> Option<RtType> {
        if !self.sourceless_request_page(st) || !self.request_control_open(st, idx) {
            return None;
        }
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let (_, ty) = place_of(&engine.program, st.borrow().object as usize, ctl)?;
        assume(Assumption::RequestPageControlBinding);
        Some(ty)
    }

    /// Whether a parameters text names the control `ctl` of `report` by its source with the quotes kept (`R."Cd"`): a field of a
    /// global record on a request page without a source record, of a type whose text is measured.
    pub(super) fn request_place_named_by_source(&self, report: usize, ctl: &ir::Control) -> bool {
        let engine = self.engine();
        let measured = |ty: &RtType| {
            matches!(
                ty,
                RtType::Code(_) | RtType::Integer | RtType::Enum(_) | RtType::Date | RtType::Boolean
            )
        };
        let named = engine.program.objects[report].rec_slot.is_none()
            && place_of(&engine.program, report, ctl)
                .is_some_and(|(place, ty)| matches!(place.part, Part::Field(_)) && measured(&ty));
        if named {
            assume(Assumption::RequestPageControlBinding);
        }
        named
    }

    /// The text `AssertEquals` of a Text compares on an Option control of a request page without a source record that refused an
    /// entry: the ordinal, as `Value()` shows it.
    pub(super) fn request_refused_option_text(&self, st: &St, idx: usize, actual: &Value) -> Option<String> {
        let Value::Option(ordinal, _) = actual else {
            return None;
        };
        if !self.sourceless_request_page(st) || !st.borrow().errors.iter().any(|(i, _)| *i == idx) {
            return None;
        }
        assume(Assumption::RequestPageControlBinding);
        Some(ordinal.to_string())
    }

    /// Whether `text` is a member name that an Option control with its own OptionCaption refuses, on a request page without a
    /// source record: such a control takes its captions only.
    pub(super) fn request_refuses_member_name(&self, st: &St, idx: usize, ty: &RtType, text: &str) -> bool {
        let RtType::Option(members) = ty else {
            return false;
        };
        let engine = self.engine();
        let Some(ir::PropVal::Lit(captions)) = page_of(&engine, st).controls[idx].prop("optioncaption") else {
            return false;
        };
        let is_text = |x: &str| x.trim().eq_ignore_ascii_case(text.trim());
        let refused = !text.trim().is_empty()
            && self.sourceless_request_page(st)
            && members.iter().any(|m| is_text(m))
            && !captions.trim_matches('\'').split(',').any(is_text);
        if refused {
            assume(Assumption::RequestPageControlBinding);
        }
        refused
    }

    /// Whether the properties of the table field behind control `idx` act on it. Not on a request page without a source record:
    /// there a control over a field of a global record shows a value of the field's type and only its own properties act.
    pub(super) fn table_field_properties_act(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let skipped = self.sourceless_request_page(st)
            && place_of(&engine.program, st.borrow().object as usize, ctl)
                .is_some_and(|(place, _)| matches!(place.part, Part::Field(_)));
        if skipped {
            assume(Assumption::RequestPageControlBinding);
        }
        !skipped
    }

    /// Whether `AssertEquals` of a text on the Code control `idx` compares the letter case: 'abc' against 'ABC' fails on a
    /// request page control over a variable, a record field or an array element (G02Code, R02Code, A02Code, S02Code,
    /// X02Code). Editable, Enabled and a modify block do not change that (round 3 cells of al-runner PR 12658, listed in
    /// `tests/neighbors/request-page-control-bindings/probe-facts.tsv`), so they are not asked. Asked only where the case
    /// decides.
    pub(super) fn request_code_keeps_case(&self, st: &St, idx: usize) -> bool {
        if !self.sourceless_request_page(st) {
            return false;
        }
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let measured = matches!(ctl.binding, ir::Binding::Var(_))
            || place_of(&engine.program, st.borrow().object as usize, ctl).is_some();
        if measured {
            assume(Assumption::RequestPageControlBinding);
        }
        measured
    }

    /// Whether control `idx` is over a variable of the report's `requestpage` section.
    pub(super) fn over_section_variable(&self, st: &St, idx: usize) -> bool {
        self.section_variable_type(st, idx).is_some()
    }

    fn section_variable_type(&self, st: &St, idx: usize) -> Option<RtType> {
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let ir::Binding::Var(slot) = ctl.binding else {
            return None;
        };
        if ctl.owner.is_some() || !self.is_request_page(st) {
            return None;
        }
        let global = engine.program.objects[st.borrow().object as usize].globals.get(slot)?;
        section_name(global).map(|_| global.ty.clone())
    }

    /// A request page with a control over a section variable opens only when the variable has a measured type, and with a source
    /// record only where `source_row_shows_variable` holds.
    pub(super) fn check_section_variables(&self, st: &St) -> Result<(), Signal> {
        let engine = self.engine();
        for idx in 0..page_of(&engine, st).controls.len() {
            let Some(ty) = self.section_variable_type(st, idx) else {
                continue;
            };
            if !measured_type(&ty) || (self.has_source(st) && !self.source_row_shows_variable(st, &ty)) {
                return unsupported(
                    "a request page control of this shape over a variable of the requestpage section (not pinned)",
                );
            }
            assume(Assumption::RequestPageControlBinding);
        }
        Ok(())
    }

    /// What the record fields and array elements behind the controls of a request page hold as its SaveValues store runs
    /// (M3SaveValues; the variables: `var_slots`).
    pub(super) fn bound_place_values(&self, st: &St, inst: &Rc<RefCell<Instance>>) -> Vec<(Place, Value)> {
        if !self.sourceless_request_page(st) {
            return Vec::new();
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        (page_of(&engine, st).controls.iter())
            .filter_map(|ctl| place_of(&engine.program, object, ctl))
            .map(|(place, _)| (place, place.read(inst)))
            .collect()
    }

    /// Puts the stored values back into the record fields and array elements of `inst` (M3SaveValues), on every route that
    /// puts back a report variable's.
    pub(super) fn restore_places(&self, inst: &Rc<RefCell<Instance>>, places: &[(Place, Value)]) {
        for (place, v) in places {
            if !same_value(&place.read(inst), v) {
                assume(Assumption::RequestPageControlBinding);
                place.write(inst, v.clone());
            }
        }
    }
}
