//! A FieldRef handed as a value to `FieldRef.Validate`, the `FieldRef.Value` setter, `SetRange` or `SetFilter` (al-runner
//! issue 6591): the source field's value goes in, and the target converts it as it converts a value of that type
//! (recordref-fieldref/recordref/Y47ValidateFieldRef.al:231-402).

use super::Lib;
use crate::Session;
use crate::records::Rec;
use al_builtins::native::Signal;
use al_builtins::value::{LibraryValue, RtType, Value};

impl Session {
    /// The `FieldRef.Value` of an Option held by an argument of a `SetRange`, `SetFilter` or `Validate` of field `pos`, as a
    /// field of that type takes it (`option_field_variant::into_field`). `setrange`: the method is `SetRange`, where an Enum
    /// value goes into a Text or Code field as the text of its caption (assumption `translated-option-fieldref-value-text`).
    #[cold]
    pub(crate) fn held_options_into_field(
        &self,
        rec: &Rec,
        pos: usize,
        setrange: bool,
        args: &mut [Value],
    ) -> Result<(), Signal> {
        let ty = &self.table(rec)?.fields[pos].ty;
        let text = matches!(ty, RtType::Text(_) | RtType::Code(_));
        for a in args.iter_mut() {
            match a {
                Value::CaptionedOption(_) => {
                    let held = std::mem::replace(a, Value::Null);
                    *a = al_builtins::conv::option_field_variant::into_field(self, ty, held);
                }
                Value::Enum(id, v) if setrange && text => {
                    // A caption that is the member name keeps the value, with nothing marked.
                    let caption = al_builtins::format::FormatCtx::enum_name(self, *id, *v);
                    if caption != self.enum_member_name(*id, *v) {
                        al_builtins::assumptions::assume(
                            al_builtins::assumptions::Assumption::TranslatedOptionFieldrefValueText,
                        );
                        *a = Value::Text(caption.as_str().into());
                    }
                }
                _ => {}
            }
        }
        Ok(())
    }

    /// [`Self::held_options_into_field`] for a Record method called from AL, whose first argument is the field.
    #[inline]
    pub(crate) fn held_options_into_record(&self, rec: &Rec, setrange: bool, args: &mut [Value]) -> Result<(), Signal> {
        match args {
            [Value::Integer(pos), values @ ..]
                if values
                    .iter()
                    .any(|v| matches!(v, Value::CaptionedOption(_)) || (setrange && matches!(v, Value::Enum(..)))) =>
            {
                self.held_options_into_field(rec, *pos as usize, setrange, values)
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
