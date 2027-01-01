//! A FieldRef handed as a value to `FieldRef.Validate`, the `FieldRef.Value` setter, `SetRange` or `SetFilter` (al-runner
//! issue 6591): the source field's value goes in, and the target converts it as it converts a value of that type
//! (recordref-fieldref/recordref/Y47ValidateFieldRef.al:231-402).

use super::Lib;
use crate::Session;
use crate::records::Rec;
use crate::setrange_convert::Call;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::format::FormatCtx;
use al_builtins::native::Signal;
use al_builtins::value::{LibraryValue, RtType, Value};

/// Whether the values of `call` are measured ones. One value ("LT EFV Tests", corpus PR 3166): a `Record.SetRange`, or a
/// `Record.SetFilter` whose filter text is `%1` or a text without a placeholder followed by `|%1`. Two values ("LT EFV
/// Form Tests", corpus PR 3184): a `Record.SetRange`, the filter text `%1..%2` and, for a Text field (`code` false),
/// `%1|%2`.
fn record_filter_measured(call: Option<Call>, args: &[Value], code: bool) -> bool {
    match (call, args) {
        (Some(Call::RecordSetRange), _) => true,
        (Some(Call::RecordSetFilter), [Value::Text(filter), _]) => filter
            .strip_suffix("%1")
            .is_some_and(|p| p.is_empty() || p.strip_suffix('|').is_some_and(|p| !p.contains('%'))),
        (Some(Call::RecordSetFilter), [Value::Text(filter), _, _]) => {
            &**filter == "%1..%2" || (&**filter == "%1|%2" && !code)
        }
        _ => false,
    }
}

impl Session {
    /// The `FieldRef.Value` of an Option held by an argument of a `SetRange`, `SetFilter` or `Validate` of field `pos`, as a
    /// field of that type takes it (`option_field_variant::into_field`). `call`: the `SetRange` or `SetFilter` that takes
    /// the arguments. An Enum value of a `SetRange` goes into a Text or Code field as the text of its caption (assumption
    /// `translated-option-fieldref-value-text`); `Record.SetRange` and `Record.SetFilter('%1', ..)` take every enum value
    /// and every option caption as text (corpus PR 3166, `LT EFV Tests`; assumption `held-value-record-filter-text`).
    #[cold]
    pub(crate) fn held_options_into_field(
        &self,
        rec: &Rec,
        pos: usize,
        call: Option<Call>,
        args: &mut [Value],
    ) -> Result<(), Signal> {
        let ty = &self.table(rec)?.fields[pos].ty;
        let text = matches!(ty, RtType::Text(_) | RtType::Code(_));
        let setrange = matches!(call, Some(Call::RecordSetRange | Call::FieldRefSetRange));
        let record_filter = record_filter_measured(call, args, matches!(ty, RtType::Code(_)));
        for a in args.iter_mut() {
            match a {
                Value::CaptionedOption(_) => {
                    let held = std::mem::replace(a, Value::Null);
                    let into = if record_filter {
                        al_builtins::conv::option_field_variant::into_record_filter
                    } else {
                        al_builtins::conv::option_field_variant::into_field
                    };
                    *a = into(self, ty, held);
                }
                Value::Enum(id, v) if text && (setrange || record_filter) => {
                    let caption = FormatCtx::enum_name(self, *id, *v);
                    let served = record_filter && FormatCtx::enum_caption_refused(self, *id, Some(*v)).is_none();
                    // A `SetRange` takes a caption that is not the member name as text; one that is keeps the value.
                    let translated = setrange && caption != self.enum_member_name(*id, *v);
                    if translated && !(served && caption.is_empty()) {
                        assume(Assumption::TranslatedOptionFieldrefValueText);
                    } else if served {
                        assume(Assumption::HeldValueRecordFilterText);
                    } else {
                        continue;
                    }
                    let shown = if served {
                        al_builtins::format::enum_member_text(caption, *v)
                    } else {
                        caption
                    };
                    *a = Value::Text(shown.into());
                }
                _ => {}
            }
        }
        Ok(())
    }

    /// [`Self::held_options_into_field`] for a Record method called from AL, whose first argument is the field.
    #[inline]
    pub(crate) fn held_options_into_record(
        &self,
        rec: &Rec,
        call: Option<Call>,
        args: &mut [Value],
    ) -> Result<(), Signal> {
        match args {
            [Value::Integer(pos), values @ ..]
                if values.iter().any(|v| {
                    matches!(v, Value::CaptionedOption(_)) || (call.is_some() && matches!(v, Value::Enum(..)))
                }) =>
            {
                self.held_options_into_field(rec, *pos as usize, call, values)
            }
            _ => Ok(()),
        }
    }

    /// Replaces each FieldRef argument of `method` on the FieldRef `target` by the value of the field it points to.
    pub(super) fn fieldref_arg_values(&mut self, method: &str, target: &Lib, args: &mut [Value]) -> Result<(), Signal> {
        if !matches!(method, "Validate" | "Value" | "SetRange" | "SetFilter") {
            return Ok(());
        }
        for arg in args.iter_mut() {
            let Value::Library(_, source) = &*arg else { continue };
            if !matches!(
                &*source.borrow(),
                LibraryValue::FieldRef(..) | LibraryValue::KeyFieldRef(..)
            ) {
                continue;
            }
            let source: Lib = source.clone();
            // An Option goes in with the names it was read with: the caption of a FieldRef handed as a value is not measured.
            *arg = al_builtins::conv::option_field_variant::read(self.fieldref_op("Value", &source, &mut [])?, false);
            if !matches!(method, "Validate" | "Value") {
                continue;
            }
            let ty = self.fieldref_type(target)?;
            match (&*arg, &ty) {
                // A Boolean into an Integer field is 1 or 0 (corpus:"LT Y47 Validate FieldRef" Y47_ValidateFieldRef_Matrix `bool_to_int`).
                (Value::Boolean(b), Some(RtType::Integer)) => *arg = Value::Integer(i32::from(*b)),
                // A Date into a Text or Code field is its Format text (`date_to_text`, 01/15/24).
                (Value::Date(..), Some(RtType::Text(_) | RtType::Code(_))) => {
                    let text = al_builtins::format::try_format(arg, 0, 0, &*self).map_err(Signal::unsupported)?;
                    *arg = Value::Text(text.into());
                }
                _ => {}
            }
            // Validate converts the value as the Value setter does (Y47_ValidateFieldRef_Matrix: `int_to_text`, `dec_to_text`,
            // `text_to_int` with the Evaluate error, `dec_to_int` with Overflow, the length errors), where a Variant holding
            // the value would raise TypeConversion (`ops::convert`). The setter runs on a copy of the buffer: the target keeps
            // its value until Validate writes it.
            if method == "Validate"
                && let LibraryValue::FieldRef(rec, pos) | LibraryValue::KeyFieldRef(rec, pos) = &*target.borrow()
            {
                let copy = std::rc::Rc::new(std::cell::RefCell::new(rec.borrow().working_copy()));
                let scratch: Lib =
                    std::rc::Rc::new(std::cell::RefCell::new(LibraryValue::FieldRef(copy.clone(), *pos)));
                self.fieldref_op("Value", &scratch, &mut [arg.clone()])?;
                *arg = copy.borrow().fields[*pos].clone();
            }
        }
        Ok(())
    }

    /// The type of the field `target` points to.
    fn fieldref_type(&mut self, target: &Lib) -> Result<Option<RtType>, Signal> {
        let (rec, pos) = match &*target.borrow() {
            LibraryValue::FieldRef(r, p) | LibraryValue::KeyFieldRef(r, p) => (r.clone(), *p),
            _ => return Ok(None),
        };
        Ok(Some(self.table(&rec)?.fields[pos].ty.clone()))
    }
}
