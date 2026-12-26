//! The caption text of an Option field in the language in force: which translation unit, of which app, gives the
//! OptionCaption list (assumption `translated-option-fieldref-value-text`, corpus PR 2594). The one owner of that rule for
//! every reader of an Option value: `Format` and `StrSubstNo` of the field, a Variant that holds it, filter texts,
//! `FieldRef.OptionCaption` and `Evaluate`. The older rule ([`Session::translated_option_caption`]) stays for OptionCaptionML
//! and a field two extensions modify.
//!
//! Entry points: `option_captions_in_force`, `option_caption_unit`, `captions_in_force_members`, `translated_option_caption`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::conv::option_field_variant::{CaptionsInForce, member_texts};

/// Which captions of an Option field the caller of `Session::members_of_field_in` shows.
#[derive(Clone, Copy)]
pub(crate) enum CaptionRead {
    /// Every member's caption.
    All,
    /// The caption of the member with this ordinal.
    Member(i32),
    /// None: the member names only.
    Names,
}

/// The OptionCaption list [`Session::option_caption_unit`] found.
pub(crate) struct Unit {
    /// `None`: the source text holds.
    pub(crate) list: Option<String>,
    /// A corpus case pins it ([`pinned_shape`]); every other shape a reader shows carries the assumption id.
    pub(crate) pinned: bool,
}

/// Whether the captions of an Option field are the shape a corpus case pins: the field is the table's own and no table
/// extension modifies it or extends the table (`plain`), the deciding app's file of the language in force has the unit
/// (`translated`), and that list and the source one (`literal`) have one entry per member, none blank.
fn pinned_shape(plain: bool, translated: &str, literal: &str, members: usize) -> bool {
    let full = |l: &str| l.split(',').count() == members && l.split(',').all(|e| !e.is_empty());
    plain && full(translated) && full(literal)
}

impl Session {
    /// The OptionCaption list of the Option field at `pos` of `t` in the language in force (measured on a local BC, assumption
    /// `translated-option-fieldref-value-text`). The app that last declared or modified OptionCaption decides: its unit of
    /// the language; for a modify without one, the unit of the base declaration's app; else the English text, which is the
    /// en-US file's unit of the deciding app or the source. A language without a file reads as 1033. A field with
    /// OptionCaptionML, and one two table extensions modify, keep [`Self::translated_option_caption`]'s result.
    pub(crate) fn option_caption_unit(&self, t: &al_data::TableDef, pos: usize) -> Result<Unit, String> {
        let source = |pinned| Ok(Unit { list: None, pinned });
        // Without an OptionCaption the texts are the member names, which no reader marks.
        let objects = &self.engine.program.objects;
        let Some(o) = objects
            .get(t.object as usize)
            .filter(|o| o.kind == al_ir::ObjKind::Table)
        else {
            return source(true);
        };
        let Some(field) = o.table.as_ref().and_then(|d| d.fields.get(pos)) else {
            return source(true);
        };
        let modified = &field.option_caption_modified_by;
        if modified.len() > 1 || self.field_property(t, pos, "OptionCaptionML").is_some() {
            return Ok(Unit {
                list: self.option_caption_of(t, pos)?,
                pinned: false,
            });
        }
        let literal = self
            .field_property(t, pos, "OptionCaption")
            .and_then(|v| crate::recmeta::string_literal(&v));
        let Some(literal) = literal else {
            return source(true);
        };
        let declaring = self.declaring_extension(t, pos);
        let modifier = modified.first().map(|m| *m as usize);
        let plain = declaring.is_none() && modifier.is_none() && !self.extended(t.object as usize);
        let unit_of = |extension, kind| self.field_unit(t, pos, o, extension, kind, "OptionCaption");
        let what = || format!("the OptionCaption of field {} of table {}", t.fields[pos].name, t.name);
        let base = || unit_of(declaring, "Field");
        let (app, xliff) = match modifier {
            Some(_) => unit_of(modifier, "Change"),
            None => base(),
        };
        let members = match &t.fields[pos].ty {
            RtType::Option(names) => names.len(),
            _ => 0,
        };
        if al_builtins::format::FormatCtx::language(self) != 1033 {
            if let Some(list) = self.app_translation(app, &xliff, &what)? {
                return Ok(Unit {
                    pinned: pinned_shape(plain, &list, &literal, members),
                    list: Some(list),
                });
            }
            if modifier.is_some() {
                let (app, xliff) = base();
                if let Some(list) = self.app_translation(app, &xliff, &what)? {
                    return Ok(Unit {
                        list: Some(list),
                        pinned: false,
                    });
                }
            }
        }
        match self.enu_unit(app, &xliff, &literal) {
            Some(list) => Ok(Unit {
                list: Some(list),
                pinned: false,
            }),
            // The source list under its own language, as a Variant of the field shows it
            // (corpus:"LT OT Format Tests"/VariantOfOptionField_Closed).
            None => source(
                al_builtins::format::FormatCtx::language(self) == 1033
                    && pinned_shape(plain, &literal, &literal, members),
            ),
        }
    }

    /// The app and XLIFF unit of property `property` of field `pos` of `t` (table object `o`), declared (`kind` `Field`) or
    /// modified (`Change`) by table extension `extension`, or by the table itself. The ids are the compiler's: an extension
    /// in the table's own app writes `Table <table>`.
    pub(crate) fn field_unit(
        &self,
        t: &al_data::TableDef,
        pos: usize,
        o: &al_ir::Object,
        extension: Option<usize>,
        kind: &str,
        property: &str,
    ) -> (usize, String) {
        let (app, owner_kind, owner) = match extension.and_then(|e| self.engine.program.objects.get(e)) {
            Some(e) if e.app != o.app => (e.app, "TableExtension", &e.name),
            _ => (o.app, "Table", &o.name),
        };
        let xliff = format!(
            "{} - {} - {}",
            al_ir::xliff_part(owner_kind, owner),
            al_ir::xliff_part(kind, &t.fields[pos].name),
            al_ir::xliff_part("Property", property)
        );
        (app as usize, xliff)
    }

    /// The Caption unit `GetFilters` shows for field `pos` of `t` where [`Self::field_caption_translation`] gives none
    /// (measured on a local BC, assumption `translated-option-fieldref-value-text`): that of a field an extension in the
    /// table's own app declares, and the en-US file's unit where the language in force has none. `None` for a field with
    /// CaptionML, CaptionClass, no Caption, or a modified caption.
    pub(crate) fn filter_caption_unit(&self, t: &al_data::TableDef, pos: usize) -> Option<String> {
        let (app, xliff, caption) = self.literal_field_caption(t, pos)?;
        let objects = &self.engine.program.objects;
        let o = objects.get(t.object as usize)?;
        let declaring = self.declaring_extension(t, pos);
        if al_builtins::format::FormatCtx::language(self) != 1033
            && let Some(caption) = self
                .app_translation(app, &xliff, &String::new)
                .inspect_err(|_| assume(Assumption::TranslatedOptionFieldrefValueText))
                .ok()?
        {
            let own_app_extension = declaring.and_then(|e| objects.get(e)).is_some_and(|e| e.app == o.app);
            return own_app_extension.then_some(caption);
        }
        self.enu_unit(app, &xliff, &caption)
    }

    /// The app, XLIFF unit and source text of the literal `Caption` of field `pos` of `t`; `None` for a field with
    /// CaptionML, CaptionClass, no Caption, or a modified caption.
    pub(crate) fn literal_field_caption(&self, t: &al_data::TableDef, pos: usize) -> Option<(usize, String, String)> {
        let o = self
            .engine
            .program
            .objects
            .get(t.object as usize)
            .filter(|o| o.kind == al_ir::ObjKind::Table)?;
        let declares = |k| self.field_property(t, pos, k).is_some();
        if !o.table.as_ref()?.fields.get(pos)?.caption_set_by.is_empty()
            || declares("CaptionML")
            || declares("CaptionClass")
        {
            return None;
        }
        let caption = self
            .field_property(t, pos, "Caption")
            .and_then(|v| crate::recmeta::string_literal(&v))?;
        let declaring = self.declaring_extension(t, pos);
        let (app, xliff) = self.field_unit(t, pos, o, declaring, "Field", "Caption");
        Some((app, xliff, caption))
    }

    /// The captions a reader of the Option field `field` of table `table` sees in the language in force
    /// (`Ctx::option_captions_in_force`); `None` when the field is not a known Option field.
    pub(crate) fn option_captions_in_force(&self, table: i32, field: i32) -> Result<Option<CaptionsInForce>, Signal> {
        let Some(t) = u32::try_from(table).ok().and_then(|n| self.table_def(n)) else {
            return Ok(None);
        };
        let Some(pos) = t.fields.iter().position(|f| i64::from(f.id) == i64::from(field)) else {
            return Ok(None);
        };
        let RtType::Option(names) = &t.fields[pos].ty else {
            return Ok(None);
        };
        // OptionCaptionML gives the captions of the session language (`members_of_field_in`).
        if self.field_property(&t, pos, "OptionCaptionML").is_some() {
            self.translated_option_caption(table, field)?;
            return Ok(match self.members_of_field_in(&t, pos, Some(CaptionRead::All)) {
                Ok(Some((false, members))) => Some(CaptionsInForce {
                    texts: crate::refs::member_captions(&members),
                    pinned: false,
                }),
                _ => None,
            });
        }
        let unit = self.option_caption_unit(&t, pos).map_err(Signal::unsupported)?;
        let list = unit.list.or_else(|| {
            self.field_property(&t, pos, "OptionCaption")
                .and_then(|v| crate::recmeta::string_literal(&v))
        });
        let texts = match list {
            Some(list) => member_texts(names, &list).into(),
            None if self.field_property(&t, pos, "OptionCaption").is_none() => names.clone(),
            None => return Ok(None),
        };
        Ok(Some(CaptionsInForce {
            texts,
            pinned: unit.pinned,
        }))
    }

    /// The members of the Option field at `pos` of `t` with the captions in force, for a plain OptionCaption where they are
    /// not the source list as written. `None` keeps the older rule: OptionCaptionML, no OptionCaption literal, the source
    /// list, or a caption the owner cannot give. Marked where what the caller reads (`read`) can differ from the source
    /// list as written and the field is not pinned or a list lacks a text for a member.
    pub(crate) fn captions_in_force_members(
        &self,
        t: &al_data::TableDef,
        pos: usize,
        names: &[String],
        read: CaptionRead,
    ) -> Option<Vec<(i32, String, String)>> {
        if self.field_property(t, pos, "OptionCaptionML").is_some() {
            return None;
        }
        let literal = self
            .field_property(t, pos, "OptionCaption")
            .and_then(|v| crate::recmeta::string_literal(&v))?;
        let Ok(unit) = self.option_caption_unit(t, pos) else {
            // A lookup the owner refuses: the older rule's text, which main gives.
            if !matches!(read, CaptionRead::Names) {
                assume(Assumption::TranslatedOptionFieldrefValueText);
            }
            return None;
        };
        let list = unit.list.as_deref().unwrap_or(&literal);
        let texts = member_texts(names, list);
        if texts.len() != names.len() || texts.join(",") == literal {
            return None;
        }
        // Without a translation (`list` is the literal) the older rule shows the list's entries, where it has one per member.
        let written: Vec<&str> = literal.split(',').collect();
        let same = |i: usize| written.get(i).copied() == texts.get(i).map(String::as_str);
        let differs = list != literal
            || written.len() != names.len()
            || match read {
                CaptionRead::Names => false,
                CaptionRead::Member(n) => usize::try_from(n).is_ok_and(|i| !same(i)),
                CaptionRead::All => !(0..names.len()).all(same),
            };
        if differs && !unit.pinned {
            assume(Assumption::TranslatedOptionFieldrefValueText);
        }
        let members = names.iter().zip(texts).enumerate();
        Some(members.map(|(i, (n, c))| (i as i32, n.clone(), c)).collect())
    }

    /// The refusal of a read of the OptionCaption (or OptionCaptionML) of field `pos` of `t` a file may have a unit for.
    pub(crate) fn option_caption_refusal(&self, t: &al_data::TableDef, pos: usize) -> Option<String> {
        let part = crate::translations::member_part("Field", &t.fields[pos].name, "OptionCaption");
        self.translated_text_refusal(t.object as usize, Some(&part), || {
            format!("the OptionCaption of field {} of table {}", t.fields[pos].name, t.name)
        })
    }

    /// The OptionCaption of field `pos` of `t` in the language in force: `Ok(None)` for the source captions (1033, no app
    /// that translates into the language, a field without a unit).
    fn option_caption_of(&self, t: &al_data::TableDef, pos: usize) -> Result<Option<String>, String> {
        match self.option_caption_refusal(t, pos) {
            Some(why) => self.option_caption_translation(t, pos, why),
            None => Ok(None),
        }
    }

    /// [`Self::option_caption_of`] of field number `field` of table number `table`, for `Evaluate`
    /// (`Ctx::translated_option_caption`).
    pub(crate) fn translated_option_caption(&self, table: i32, field: i32) -> Result<Option<String>, Signal> {
        let t = u32::try_from(table).ok().and_then(|n| self.table_def(n));
        let Some(t) = t else {
            return Err(Signal::unsupported(format!(
                "the OptionCaption of a field of table {table}: the table is not known"
            )));
        };
        let Some(pos) = t.fields.iter().position(|f| i64::from(f.id) == i64::from(field)) else {
            return Err(Signal::unsupported(format!(
                "the OptionCaption of field {field} of table {}: no such field",
                t.name
            )));
        };
        self.option_caption_of(&t, pos).map_err(Signal::unsupported)
    }

    /// The OptionCaption of field `pos` of `t` from its translation unit, for a read step 1 refuses with `why`: `Ok(None)`
    /// for the source captions. The unit `Table <table> - Field <field> - Property OptionCaption` of the table's app gives the
    /// list (corpus:"LT TA Xliff Tests"/TA_Captions_And_Options FieldRef.OptionCaption `Eerste,Tweede,Derde` under 1043;
    /// corpus:"LT TA Xliff Tests"/TA_Captions_Language_Without_File the source under 1031). Refused when a unit exists: a
    /// field with OptionCaptionML, a field a table extension declares (unit `TableExtension <ext> - Field <field> - Property
    /// OptionCaption` of the extension's app), and a field of a table an extension extends.
    pub(crate) fn option_caption_translation(
        &self,
        t: &al_data::TableDef,
        pos: usize,
        why: String,
    ) -> Result<Option<String>, String> {
        let object = t.object as usize;
        let Some(o) = self.engine.program.objects.get(object) else {
            return Err(why);
        };
        if o.kind != al_ir::ObjKind::Table {
            return Err(why);
        }
        // The unit is looked up first: a field without one keeps its own text (a value without a unit keeps its source,
        // corpus:"LT TA Xliff Tests"/TA_Enum_Format_And_Evaluate), whether it is Locked, has OptionCaptionML, or its table is
        // extended.
        let declaring = self.declaring_extension(t, pos);
        let (app, kind, owner) = match declaring.and_then(|e| self.engine.program.objects.get(e)) {
            Some(e) => (e.app, "TableExtension", &e.name),
            None => (o.app, "Table", &o.name),
        };
        let xliff = format!(
            "{} - {} - {}",
            al_ir::xliff_part(kind, owner),
            al_ir::xliff_part("Field", &t.fields[pos].name),
            al_ir::xliff_part("Property", "OptionCaption")
        );
        let unit = self.app_translation(app as usize, &xliff, &|| {
            format!("the OptionCaption of field {} of table {}", t.fields[pos].name, t.name)
        })?;
        // With a unit, not pinned: a field a table extension declares, a field of a table an extension extends, and a field
        // with OptionCaptionML (which keeps its own text of the language without a unit, format-evaluate/
        // corpus:"LT EL Evaluate Language" EL_Option_NLB_2067, EL_Option_NLD_1043).
        if unit.is_some()
            && (declaring.is_some()
                || self.extended(object)
                || self.field_property(t, pos, "OptionCaptionML").is_some())
        {
            return Err(why);
        }
        Ok(unit)
    }
}
