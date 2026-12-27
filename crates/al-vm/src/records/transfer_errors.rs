//! The errors of a TransferFields that fails on one field: a type the target field cannot take, and a text longer than the
//! target field. `recmeta.rs` `transfer_fields` raises them.

use crate::Session;
use crate::records::Rec;
use al_builtins::native::Signal;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;

impl Session {
    pub(crate) fn transfer_type_mismatch(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        from: &TableDef,
        (dp, sp): (usize, usize),
        updates: &[(usize, Value)],
    ) -> Option<Signal> {
        let objects = &self.engine.program.objects;
        if objects[t.object as usize].app != objects[from.object as usize].app {
            return None;
        }
        let name = |ty: &RtType| match ty {
            RtType::Integer => Some("Integer"),
            RtType::Decimal => Some("Decimal"),
            RtType::BigInteger => Some("BigInteger"),
            RtType::Code(_) => Some("Code"),
            RtType::Text(_) => Some("Text"),
            RtType::Boolean => Some("Boolean"),
            RtType::Option(_) => Some("Option"),
            RtType::Date => Some("Date"),
            RtType::DateTime => Some("DateTime"),
            _ => None,
        };
        let (to_ty, from_ty) = (name(&t.fields[dp].ty)?, name(&from.fields[sp].ty)?);
        // Text and Boolean either way: corpus:"LT PnF Transfer Enum Opt"/Transfer_BooleanAndText.
        // Boolean or Integer into Decimal, Option into Integer, Date into DateTime, Decimal into Boolean:
        // corpus:"LT Y38 TF XApp Tests"/SA_TF_BoolToDecimal S1, corpus:"LT Y38 TF XApp Tests"/SA_TF_Pairs_NoSkip, corpus:"LT Y38 TF XApp Tests"/SA_TF_Pairs_NoSkip_2 p33, p40, p42, p44, p45.
        if !matches!(
            (to_ty, from_ty),
            ("Integer" | "BigInteger", "Decimal")
                | ("Code", "Integer")
                | ("Text", "Boolean")
                | ("Boolean", "Text")
                | ("Decimal", "Boolean" | "Integer")
                | ("Integer", "Option")
                | ("DateTime", "Date")
                | ("Boolean", "Decimal")
                // Two extension fields of one app: corpus:"REC TFX Field Apps Tests"/TransferFields_TwoFieldsOfOneExtensionApp (corpus master 3eb812ed).
                | ("Code", "Boolean")
        ) {
            return None;
        }
        let caption_is_name = |o: usize| {
            let obj = &objects[o];
            obj.properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case("Caption"))
                .is_none_or(|(_, v)| v.trim().trim_matches('\'') == obj.name)
        };
        if self.field_caption(t, dp) != t.fields[dp].name
            || self.field_caption(from, sp) != from.fields[sp].name
            || !caption_is_name(t.object as usize)
            || !caption_is_name(from.object as usize)
        {
            return None;
        }
        let mut r = rec.borrow_mut();
        // The fields before the one that fails are copied (`load-fields-written`).
        if !updates.is_empty() {
            crate::partial::note_buffer_write(&mut r);
        }
        for (p, v) in updates {
            self.cut_temp_blobs_by_key(&mut r, *p, v);
            crate::platform::assumed_value::al_write(&mut r.fields, *p, v.clone());
        }
        let (to, src) = (&t.fields[dp].name, &from.fields[sp].name);
        Some(crate::transactions::al_error_code(
            &format!(
                "The following fields must have the same type:\\\\Field: {to} <-- {src}\\Table: {} <-- {}\\Type: {to_ty} <-- {from_ty}",
                t.name, from.name
            ),
            "DB:TypeMisMatch",
        ))
    }

    /// A Text or Code value longer than the target Text field: DB:TypeMisMatch with the size text, the target field keeps its value,
    /// and the fields copied before it stay copied (record/crud/P130TransferTypes.al:424-480
    /// RN_Transfer_Text100ToText10_ByValueLength, al-runner issue 5773; :366 for the text; record/transferfields-cross-app/
    /// corpus:"LT Y38 TF XApp Tests"/SA_TF_Pairs_NoSkip_2 p41_long, where CustNo stays copied). The text names fields and tables by name; a field or table
    /// whose caption differs is not pinned.
    pub(crate) fn transfer_too_small(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        from: &TableDef,
        (dp, sp): (usize, usize),
        updates: Vec<(usize, Value)>,
    ) -> Signal {
        let caption_is_name = |o: usize| {
            let obj = &self.engine.program.objects[o];
            obj.properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case("Caption"))
                .is_none_or(|(_, v)| v.trim().trim_matches('\'') == obj.name)
        };
        if self.field_caption(t, dp) != t.fields[dp].name
            || self.field_caption(from, sp) != from.fields[sp].name
            || !caption_is_name(t.object as usize)
            || !caption_is_name(from.object as usize)
        {
            return Signal::Unsupported(
                "the TransferFields size error of a field or table whose caption is not its name (not pinned)".into(),
            );
        }
        let mut r = rec.borrow_mut();
        // The fields before the one that fails are copied (`load-fields-written`).
        if !updates.is_empty() {
            crate::partial::note_buffer_write(&mut r);
        }
        for (p, v) in updates {
            self.cut_temp_blobs_by_key(&mut r, p, &v);
            crate::platform::assumed_value::al_write(&mut r.fields, p, v);
        }
        let (to, src) = (&t.fields[dp].name, &from.fields[sp].name);
        // `Type: Text5 <-- Code10` for a Code source (corpus:"LT Y38 TF XApp Tests"/SA_TF_Pairs_NoSkip_2 p41_long).
        let kind = |ty: &RtType| match ty {
            RtType::Text(Some(n)) => format!("Text{n}"),
            RtType::Code(Some(n)) => format!("Code{n}"),
            _ => "Text0".into(),
        };
        let (from_len, to_len) = (kind(&from.fields[sp].ty), kind(&t.fields[dp].ty));
        crate::transactions::al_error_code(
            &format!(
                "The contents of the {src} field cannot be copied to the {to} field because the size of the {to} field is too small.\\\\Type: {to_len} <-- {from_len}\\Field: {to} <-- {src}\\Table: {} <-- {}",
                t.name, from.name
            ),
            "DB:TypeMisMatch",
        )
    }
}
