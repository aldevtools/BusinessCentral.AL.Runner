//! Reads of a text a translation file could change (ADR-053 step 1, al-runner issue 5772).
//!
//! An app that ships a translation file (`Translations/*.xlf`, not the generated `*.g.xlf`; `al_ir::AppInfo::translations`)
//! has its labels, captions, option captions and enum value captions translated by BC in the session's language: after
//! `GlobalLanguage(2067)` real BC 28.1 answers `Vrijgegeven` for `Format` of an enum value with `Caption = 'Released'`,
//! accepts it in `Evaluate`, and answers `Hallo wereld` for `Label 'Hello world'` (issue 5772, three tests that pass on
//! BC). In a language other than 1033 a read of a text that a file of the language may have a unit for is refused, unless
//! step 2 below finds the text BC gives ([`Session::app_translation`]).
//!
//! The question is asked per text, not per file: a file of the language without a unit for the text leaves it as it is
//! without a file ([`may_have_unit`], the one owner of that rule; [`Session::text_may_have_unit`] asks it for every id the
//! text can have). Files of other languages keep the source texts (`translates_into`). Two kinds of text are refused for any
//! file of the language: a `CaptionML`, whose plain read is the ENU entry in every language, and a text whose XLIFF id is not
//! known (a caption of a request page or of a control a `modify` names in another case, a Label without an id).
//!
//! An app without a translation file keeps the source text in every language, as the corpus pins under 1031 for its own
//! apps, which ship none (corpus:"LT EFCap Filter", corpus:"LT AA Field Tests").

use super::*;
use crate::caption_in_force::object_caption_unit;
use al_builtins::assumptions::{HitBits, add_hit_bits, with_marks_apart};
use al_builtins::format::TRANSLATED_CAPTIONS_PROBE_LANGUAGE;

/// Whether app `a` may translate a text in `language`: it ships a translation file of that language (any culture), or one
/// whose language is not known (a package, whose files are not read; a file that could not be read; a language without a
/// known culture). An app whose files are all of other languages keeps its source texts, as an app without a file does:
/// corpus:"LT TA Xliff Tests"/TA_Captions_Language_Without_File (nl-NL file, 1031: field caption, table
/// caption and option caption keep the source) and the corpus cases that read captions, CaptionML, option captions and
/// control captions under 1031 in the corpus app that ships the nl-NL file (for example misc/lt-probes-needed-5/
/// corpus:"LT PnE Format Option" OptionField_CaptionDiffersFromMember_German, corpus:"LT AP TestPage Tests" Ap17_NotBlank_List).
pub(crate) fn translates_into(a: &al_ir::AppInfo, language: i32) -> bool {
    if !a.translations {
        return false;
    }
    let heads = a.translation_heads();
    if heads.is_empty() {
        return true;
    }
    let Some(culture) = crate::platform::culture_name(language) else {
        return true;
    };
    heads
        .iter()
        .any(|f| f.error.is_some() || family(&f.target_language) == family(culture))
}

/// The cultures whose file is pinned to give the units of another culture of its language that has no file of its own: the
/// nl-NL file under nl-BE (corpus:"LT TA Xliff Tests"/TA_Enum_Format_And_Evaluate, corpus:"LT TA Xliff Tests"/TA_Label_Text). Other languages wait for corpus probe
/// TlTranslationCells.al (fr-FR under fr-BE, fr-CA and fr-CH; en-GB under en-AU) and stay refused.
const PINNED_FALLBACKS: &[&str] = &["nl-NL"];

/// The language of culture `c` (`nl` for `nl-BE`), lowercase.
fn family(c: &str) -> String {
    c.split('-').next().unwrap_or(c).to_ascii_lowercase()
}

/// What [`may_have_unit`] answers for a file whose header reads and whose body does not (a package's file is read in these
/// two steps; an app folder's file fails at the header already).
#[derive(Clone, Copy, PartialEq, Eq)]
enum UnreadBody {
    MayHaveIt,
    /// Such a file counts as one without units, and an irregular body leaves no mark: for the two readers that only ask
    /// whether an extension's file has a unit ([`Session::extension_decides_caption`] of a table,
    /// [`Session::only_foreign_translating_extensions_enum`]), and for an enum value under 1031, whose en-US unit
    /// `Session::enu_unit` reads and marks itself ([`Session::enum_caption_refusal`]).
    HasNone,
}

/// Whether a translation file of `language` that app `a` ships has a unit `xliff`, or whether that cannot be told (a file that
/// is not read or could not be read, a language without a known culture). The one question behind every gate that decides
/// for one text ([`Session::translated_text_refusal`]): files of the language
/// without a unit for a text leave the text as it is without a file (corpus:"LT TA Xliff Tests"/TA_Enum_Format_And_Evaluate, a
/// value without a unit; corpus:"LT EL Evaluate Language" EL_Option_NLD_1043, an OptionCaptionML without one).
fn may_have_unit(a: &al_ir::AppInfo, language: i32, xliff: &str, unread: UnreadBody) -> bool {
    if !translates_into(a, language) {
        return false;
    }
    let heads = a.translation_heads();
    let Some(culture) = crate::platform::culture_name(language) else {
        return true;
    };
    // Beside a file that BC drops the en-US file gives the text too (`Session::unit_beside_dropped_file`).
    if (0..heads.len()).any(|i| dropped_of_language(a, i, culture)) {
        return heads.iter().enumerate().any(|(i, f)| {
            let of_the_language = family(&f.target_language) == family(culture);
            let english = language != 1033 && f.target_language.eq_ignore_ascii_case("en-US");
            if f.error.is_some() {
                return of_the_language || english || f.target_language.is_empty();
            }
            if !of_the_language {
                return english && gives_another_text(a.translation_file(i), xliff, false);
            }
            let file = match unread {
                UnreadBody::MayHaveIt => consulted_file(a, i, xliff),
                UnreadBody::HasNone => a.translation_file(i),
            };
            (file.error.is_some() && matches!(unread, UnreadBody::MayHaveIt))
                || file.unit(xliff).is_some()
                || file.lost(xliff).is_some()
        });
    }
    heads.is_empty()
        || heads.iter().enumerate().any(|(i, f)| {
            let of_the_language = family(&f.target_language) == family(culture);
            match &f.error {
                Some(_) => of_the_language || f.target_language.is_empty(),
                None => {
                    of_the_language
                        && match unread {
                            UnreadBody::MayHaveIt => {
                                let file = consulted_file(a, i, xliff);
                                file.error.is_some() || file.unit(xliff).is_some()
                            }
                            UnreadBody::HasNone => a.translation_file(i).unit(xliff).is_some(),
                        }
                }
            }
        })
}

/// File `i` of app `a` for a read of unit `xliff`: a file with an irregular body flags every such read, one that BC drops only
/// a read that loses the unit (assumption `xliff-irregular-body`). `Session::enu_unit` marks the en-US file itself, only where
/// its unit is another text.
fn consulted_file<'a>(a: &'a al_ir::AppInfo, i: usize, xliff: &str) -> &'a al_ir::TranslationFile {
    let file = a.translation_file(i);
    if file.irregular && file.dropped.is_none() || file.lost(xliff).is_some() {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XliffIrregularBody);
    }
    file
}

/// Whether file `i` of app `a` is one of the language of `culture`, for any region, that BC drops.
fn dropped_of_language(a: &al_ir::AppInfo, i: usize, culture: &str) -> bool {
    family(&a.translation_heads()[i].target_language) == family(culture) && a.translation_file(i).dropped.is_some()
}

/// Whether the regular en-US file `f` may give unit `xliff` another text than the source. When no file of the language has the
/// unit (`passed_over` is false), a target that repeats the unit's source, and a unit without `translate`, which BC passes over,
/// leave the source.
fn gives_another_text(f: &al_ir::TranslationFile, xliff: &str, passed_over: bool) -> bool {
    f.target(xliff)
        .is_some_and(|text| passed_over || f.has_translate(xliff) && !f.has_source(xliff, text))
}

/// Whether `xliff` is the caption an extension gives something the extended object declares: a `modify`, or the page itself.
fn changes_a_base_caption(xliff: &str) -> bool {
    xliff.contains(" - Change ") || (xliff.starts_with("PageExtension ") && xliff.matches(" - ").count() == 1)
}

/// Whether `properties` declare `name`, in any case.
pub(crate) fn has_property(properties: &[(String, String)], name: &str) -> bool {
    properties.iter().any(|(k, _)| k.eq_ignore_ascii_case(name))
}

/// The literal `Caption` of an object that declares no `CaptionML`, as written.
pub(crate) fn literal_caption_only(o: &al_ir::Object) -> Option<&str> {
    let caption = o.properties.iter().find(|(k, _)| k.eq_ignore_ascii_case("Caption"));
    caption
        .filter(|_| !has_property(&o.properties, "CaptionML"))
        .map(|(_, v)| v.as_str())
}

/// The part of an XLIFF id after its object for the property `property` of member `name` of kind `kind` (`Field`,
/// `EnumValue`): `Field <hash> - Property <hash>`.
pub(crate) fn member_part(kind: &str, name: &str, property: &str) -> String {
    format!(
        "{} - {}",
        al_ir::xliff_part(kind, name),
        al_ir::xliff_part("Property", property)
    )
}

/// The extension objects (table, page, enum extensions) that extend `base`.
pub(crate) fn extensions_of<'a>(
    p: &'a al_ir::Program,
    base: &'a al_ir::Object,
) -> impl Iterator<Item = &'a al_ir::Object> {
    p.objects
        .iter()
        .filter(|o| o.kind.extended() == Some(base.kind) && o.extends_id == base.id)
}

/// Whether the file of extension `e`'s app takes part in the read of the text `part` of `o` when it has no unit for it. Not
/// for an enum value or a field caption of `o` that `e` leaves alone, nor for a field that another extension declares, nor,
/// where the app of `o` ships no file of the language, for any value of the enum or a field caption the extension modifies:
/// the source or the own app's unit gives those (corpus:"LT R7184 Base App Caption", corpus:"LT R7187 Page Caption"/R7187_PageControlCaptions_Dutch).
fn extension_file_decides(p: &al_ir::Program, o: &al_ir::Object, e: &al_ir::Object, part: &str, language: i32) -> bool {
    let own_file = p.apps.get(o.app as usize).is_none_or(|a| translates_into(a, language));
    match (o.kind, o.table.as_ref()) {
        (al_ir::ObjKind::Enum, _) => {
            let added = |(_, name): &(i32, String)| part == member_part("EnumValue", name, "Caption");
            own_file && e.enum_values.iter().any(added)
        }
        (al_ir::ObjKind::Table, Some(t)) => {
            let field = t
                .fields
                .iter()
                .find(|f| part == member_part("Field", &f.name, "Caption"));
            field.is_none_or(|f| {
                let declared_in = f.declared_in.and_then(|i| p.objects.get(i as usize));
                match declared_in {
                    // Only the file of the extension that declares the field is asked ([`Session::declaring_extension`]).
                    Some(d) if d.kind != al_ir::ObjKind::Table => std::ptr::eq(d, e),
                    Some(_) => {
                        own_file && (!f.caption_set_by.is_empty() || has_property(&f.properties, "CaptionClass"))
                    }
                    None => true,
                }
            })
        }
        _ => true,
    }
}

/// A table whose caption the language gate refuses, in a shape `Format` of its RecordId was measured for
/// (`Session::record_id_caption_shape`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum RecordIdCaptionShape {
    /// A table in a namespace whose own app ships no translation file of the language in force; an app that ships one extends
    /// it (Item and Sales Invoice Header in corpus:"LT R7184 Base App Caption").
    ExtendedByTranslatingApp,
    /// A table whose own app ships a translation file of the language in force: outside any namespace with no extension
    /// (LT TA Item), or extended only by that app's extensions, none declaring a caption (BC 28.5, W1, a de-DE file under
    /// GlobalLanguage 1031, probe `Table Caption Own Probe`: one and two extensions, a namespace table).
    OwnAppTranslates,
}

/// The table extensions of a table in the measured extension sets: none, only extensions of the owning app, or at least
/// one extension of another app (with or without extensions of the owning app; BC 27.6, GlobalLanguage 1031, probe
/// `Table Caption Own Probe` T20-T23 and T27-T44).
#[derive(Clone, Copy, PartialEq, Eq)]
enum ExtensionSet {
    None,
    OwnAppOnly,
    ForeignOrMixed,
}

/// The reader of a table caption. Only the readers a probe measured get the own-app extension shape; every other reader
/// keeps the step 1 refusal.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum CaptionReader {
    /// `TableCaption` of a Record (measured: T01, T03, T05, T07).
    TableCaption,
    /// `RecordRef.Caption` (measured: T02, T04, T06, T08).
    RecordRefCaption,
    /// A reader no probe measured for this shape, or one the runner cannot write (an error text: BC writes the whole
    /// sentence in the session's language): it keeps the step 1 refusal.
    Other,
}

impl CaptionReader {
    /// Whether the reader is one both extension probes measured, for extensions of the owning app and of other apps
    /// (TableCaption, RecordRef.Caption); `Other` keeps the step 1 refusal.
    pub(crate) fn serves_extensions(self) -> bool {
        matches!(self, CaptionReader::TableCaption | CaptionReader::RecordRefCaption)
    }
}

impl Session {
    /// The extension set of table `object`: the one function that decides whether every extension belongs to the table's
    /// own app, for the gate ([`Self::own_app_extension_only`]) and the assumption flag ([`Self::table_caption_translation`]).
    fn extension_set(&self, object: usize) -> ExtensionSet {
        let p = &self.engine.program;
        let Some(o) = p.objects.get(object) else {
            return ExtensionSet::None;
        };
        let mut own = false;
        let mut foreign = false;
        for e in extensions_of(p, o) {
            if e.app == o.app {
                own = true;
            } else {
                foreign = true;
            }
        }
        match (own, foreign) {
            (false, false) => ExtensionSet::None,
            (true, false) => ExtensionSet::OwnAppOnly,
            _ => ExtensionSet::ForeignOrMixed,
        }
    }

    /// Whether every extension of table `object` belongs to the table's own app and none declares a `Caption` or
    /// `CaptionML`: the shape whose caption read takes the owning app's unit (BC 27.6, GlobalLanguage 1031, probe
    /// `Table Caption Own Probe` codeunit 51870: one extension with and without a field, two and three extensions, and a
    /// namespace table, read by `TableCaption` and `RecordRef.Caption`). A table no extension extends: `false`.
    pub(crate) fn own_app_extension_only(&self, object: usize) -> bool {
        if self.extension_set(object) != ExtensionSet::OwnAppOnly {
            return false;
        }
        let Some(o) = self.engine.program.objects.get(object) else {
            return false;
        };
        !extensions_of(&self.engine.program, o).any(extension_declares_caption)
    }

    /// Whether the app of object `object` may translate its texts in `language` (`translates_into`): it ships a translation
    /// file of that language, or one whose language is not known.
    pub(crate) fn app_translates_into(&self, object: usize, language: i32) -> bool {
        let p = &self.engine.program;
        p.objects
            .get(object)
            .and_then(|o| p.apps.get(o.app as usize))
            .is_none_or(|a| translates_into(a, language))
    }

    /// Why a read of a translatable text of object `object` (a table, field, enum value, page or control caption, an
    /// OptionCaption) is refused: the language in force is not 1033 and the object's app, or the app of an extension of
    /// it, ships a translation file. `what` names the text read.
    pub(crate) fn translated_read_refusal(&self, object: usize, what: impl FnOnce() -> String) -> Option<String> {
        let language = al_builtins::format::FormatCtx::language(self);
        if language == 1033 {
            return None;
        }
        let p = &self.engine.program;
        if !p.apps.iter().any(|a| translates_into(a, language)) {
            return None;
        }
        let translated = |o: &al_ir::Object| p.apps.get(o.app as usize).is_some_and(|a| translates_into(a, language));
        let base = p.objects.get(object)?;
        let hit = translated(base) || (base.id.is_some() && extensions_of(p, base).any(translated));
        hit.then(|| refusal(&what(), language))
    }

    /// [`Self::translated_read_refusal`] for one text of object `object`: refused only when a file of the language in force may
    /// have a unit for it ([`Self::text_may_have_unit`]). `None`: the text reads as in an app without a file.
    /// `part`: the text's XLIFF id after the object (`Property <hash>`, [`member_part`]), or `None` for a text that any file
    /// of the language refuses: its id is not known, or it is a `CaptionML`, whose plain read is the ENU entry in every language.
    pub(crate) fn translated_text_refusal(
        &self,
        object: usize,
        part: Option<&str>,
        what: impl FnOnce() -> String,
    ) -> Option<String> {
        let why = self.translated_read_refusal(object, what)?;
        let language = al_builtins::format::FormatCtx::language(self);
        part.is_none_or(|part| self.text_may_have_unit(object, part, language))
            .then_some(why)
    }

    /// Whether a file of `language` may have a unit ([`may_have_unit`]) for the text `part` of object `object`, under any id
    /// a file can name it by: the object's own, in the object's app and in the app of each extension; and each extension's,
    /// for a member it adds or (`Change`) modifies. Which of them BC reads is the step 2 lookup's question.
    pub(crate) fn text_may_have_unit(&self, object: usize, part: &str, language: i32) -> bool {
        self.text_has_unit(object, part, language, UnreadBody::MayHaveIt)
    }

    /// [`Self::text_may_have_unit`] with the answer for a file whose body does not read.
    fn text_has_unit(&self, object: usize, part: &str, language: i32, unread: UnreadBody) -> bool {
        let p = &self.engine.program;
        let Some(o) = p.objects.get(object) else {
            return true;
        };
        // Asked first: without a file of the language no unit exists, and the search below reads every object.
        if !p.apps.iter().any(|a| translates_into(a, language)) {
            return false;
        }
        let Some(kind) = al_ir::xliff_object_kind(o.kind) else {
            return self.app_translates_into(object, language);
        };
        let has = |app: u32, xliff: &str| {
            p.apps
                .get(app as usize)
                .is_some_and(|a| may_have_unit(a, language, xliff, unread))
        };
        let own = format!("{} - {part}", al_ir::xliff_part(kind, &o.name));
        if has(o.app, &own) {
            return true;
        }
        o.id.is_some()
            && extensions_of(p, o).any(|e| {
                let extension = al_ir::xliff_part(&format!("{kind}Extension"), &e.name);
                let change = part
                    .split_once(' ')
                    .map_or_else(String::new, |(_, rest)| format!("{extension} - Change {rest}"));
                let (found, marks) = with_marks_apart(|| {
                    has(e.app, &own) || has(e.app, &format!("{extension} - {part}")) || has(e.app, &change)
                });
                // An irregular file without the unit marks the read only of a text that such a file could decide.
                if marks != HitBits::EMPTY && (found || extension_file_decides(p, o, e, part, language)) {
                    add_hit_bits(marks);
                }
                found
            })
    }

    /// The measured shape of the table with object index `object` whose caption [`Self::translated_read_refusal`] refuses, for
    /// `Format` of a RecordId; `None` for any other table. Both shapes are a table that declares its own `Caption` and no
    /// `CaptionML`, of which no table extension declares a Caption or CaptionML, measured
    /// under 1043 in corpus:"LT R7184 Base App Caption": the extended tables there are in a
    /// namespace (Item, Sales Invoice Header), the corpus app's own table is not (LT TA Item).
    fn record_id_caption_shape(&self, object: usize) -> Option<RecordIdCaptionShape> {
        let p = &self.engine.program;
        let o = p.objects.get(object)?;
        let declares = |k: &str| o.properties.iter().any(|(p, _)| p.eq_ignore_ascii_case(k));
        let flagged = o
            .properties
            .iter()
            .any(|(k, _)| k == al_ir::CAPTION_REFUSED || k == al_ir::EXT_CAPTION_OVER_OWN);
        // Lowering merges a table extension's Caption into the table's own list, so the Caption must not come from one.
        // Extension objects keep their own properties.
        let extension_captions = o.id.is_some()
            && p.objects.iter().any(|e| {
                e.kind.extended() == Some(al_ir::ObjKind::Table)
                    && e.extends_id == o.id
                    && extension_declares_caption(e)
            });
        if o.kind != al_ir::ObjKind::Table
            || !declares("Caption")
            || declares("CaptionML")
            || flagged
            || extension_captions
            || self.translated_read_refusal(object, String::new).is_none()
        {
            return None;
        }
        let language = al_builtins::format::FormatCtx::language(self);
        if !p.apps.get(o.app as usize).is_some_and(|a| translates_into(a, language)) {
            // The gate refuses only because an app that ships a file of the language extends the table.
            return o
                .namespace
                .is_some()
                .then_some(RecordIdCaptionShape::ExtendedByTranslatingApp);
        }
        (self.own_app_extension_only(object) || (o.namespace.is_none() && !self.extended(object)))
            .then_some(RecordIdCaptionShape::OwnAppTranslates)
    }

    /// Whether `Format(RecordId, 0, 9)` of the table with object index `object` runs although [`Self::translated_read_refusal`]
    /// refuses the table's caption. Format 9 names the table and never shows its caption (al-runner issue 8123): only for
    /// [`RecordIdCaptionShape::ExtendedByTranslatingApp`], the shape localization/app-xliff/lt-r7144-ext-caption/
    /// corpus:"LT R7184 Base App Caption"/R8123_RecordIdFormat9_ExtendedBaseAppTables_Dutch_EnglishText measures (Item and Sales Invoice Header, without and with a cross-app unit for
    /// the table caption, under 1043). Any other refused caption keeps format 9 refused.
    pub(crate) fn record_id_name_measured(&self, object: usize) -> bool {
        self.record_id_caption_shape(object) == Some(RecordIdCaptionShape::ExtendedByTranslatingApp)
    }

    /// The caption `Format(RecordId, 0, 1)` names table `t` by: [`Self::caption_without_unit`], never the unit of the language
    /// in force (`TableCaption` reads that one, `Self::caption_checked`). `None` where the format is refused. Where the
    /// language gate refuses the caption, only in the measured shapes ([`Self::record_id_caption_shape`]; al-runner issue
    /// 8135): localization/app-xliff/lt-r7144-ext-caption/R7184BaseAppCaption.al:305-336 R8123_RecordIdFormat1_Dutch_SourceCaptions,
    /// `LT TA Item: R8123` for the corpus app's own table whose unit gives `TableCaption` `LT TA Artikel`, and `Item: R8123` and
    /// `Sales Invoice Header: R8123` for the tables an extension of another app extends. A table only its own app extends
    /// names the source caption too (BC 28.5, W1, probe `Table Caption Own Probe`; flagged
    /// `xliff-own-app-extension-caption` until corpus PR 2203 pins it). Any other refused caption, and an own table whose file could not be read for the
    /// language, keeps format 1 refused.
    pub(crate) fn record_id_caption(&self, t: &al_data::TableDef) -> Option<String> {
        let object = t.object as usize;
        let Some(why) = self.caption_refused(object) else {
            return Some(self.caption_without_unit(t));
        };
        match (
            self.table_caption_translation(object, why, self.own_app_extension_only(object), false),
            self.record_id_caption_shape(object),
        ) {
            // No unit of the language for the caption: as `TableCaption` gives it.
            (Ok(None), _) => Some(self.caption_without_unit(t)),
            // The assumption comes back only for a table an extension extends.
            (Ok(Some((_, assumption))), Some(RecordIdCaptionShape::OwnAppTranslates)) => {
                if let Some(assumption) = assumption {
                    al_builtins::assumptions::assume(assumption);
                }
                Some(self.caption_without_unit(t))
            }
            (Err(_), Some(RecordIdCaptionShape::ExtendedByTranslatingApp)) => Some(self.caption_without_unit(t)),
            _ => None,
        }
    }

    /// The refusal of a read of the caption of field `pos` of table `t` that declares a `Caption` or `CaptionML`.
    pub(crate) fn field_caption_translated(&self, t: &al_data::TableDef, pos: usize) -> Option<String> {
        let ml = self.field_property(t, pos, "CaptionML").is_some();
        if al_builtins::format::FormatCtx::language(self) == 1033
            || (self.field_property(t, pos, "Caption").is_none() && !ml)
        {
            return None;
        }
        // The runtime's plain read of a CaptionML is its ENU entry, not the entry of the session language: without a unit it
        // is served only where that entry is read (`caption_ml_without_unit`, `table_filter_captions::field`).
        if ml {
            return self.translated_text_refusal(t.object as usize, None, || {
                format!("the caption of field {} of table {}", t.fields[pos].name, t.name)
            });
        }
        self.field_caption_unit_refusal(t, pos)
    }

    /// The refusal of a read of the caption of field `pos` of `t` that a file may have a unit for, whichever property declares
    /// it.
    pub(crate) fn field_caption_unit_refusal(&self, t: &al_data::TableDef, pos: usize) -> Option<String> {
        let part = member_part("Field", &t.fields[pos].name, "Caption");
        self.translated_text_refusal(t.object as usize, Some(&part), || {
            format!("the caption of field {} of table {}", t.fields[pos].name, t.name)
        })
    }

    /// [`Self::translated_read_refusal`] for a text of the app with id `app` (a Label of its code), as a signal.
    pub(crate) fn translated_app_read(&self, app: &str, what: &str) -> Result<(), Signal> {
        let language = al_builtins::format::FormatCtx::language(self);
        if language == 1033 {
            return Ok(());
        }
        let shipped = self
            .engine
            .program
            .apps
            .iter()
            .any(|a| translates_into(a, language) && a.id.eq_ignore_ascii_case(app));
        if shipped {
            return Err(Signal::unsupported(refusal(what, language)));
        }
        Ok(())
    }

    /// The refusal of a read of the captions of enum `id` (`ordinal`: of that value only; `None`: of any value), when the
    /// enum declares a caption the read can see.
    pub(crate) fn enum_caption_refusal(&self, id: u32, ordinal: Option<i32>) -> Option<String> {
        let o = self.engine.program.objects.get(id as usize)?;
        let language = al_builtins::format::FormatCtx::language(self);
        let may_be_translated = |v: i32| {
            let name = o.enum_values.iter().find(|(w, _)| *w == v).map(|(_, n)| n);
            // A CaptionML value keeps the per-file refusal: its plain read is the ENU entry.
            o.enum_captions_ml.iter().any(|(w, _)| *w == v)
                || name.is_none_or(|n| {
                    let part = member_part("EnumValue", n, "Caption");
                    // Under 1031 the en-US unit stands where the file of 1031 has none (`caption_in_force`).
                    // Without one the source text stands, so an irregular en-US file leaves no mark.
                    self.text_may_have_unit(id as usize, &part, language)
                        || (language == 1031 && self.text_has_unit(id as usize, &part, 1033, UnreadBody::HasNone))
                        || self.enum_value_enu_unit_open(o, n)
                })
        };
        self.translated_read_refusal(id as usize, String::new)?;
        let captioned = o
            .enum_captions
            .iter()
            .any(|(v, c)| !c.is_empty() && ordinal.is_none_or(|w| w == *v) && may_be_translated(*v));
        if !captioned {
            return None;
        }
        self.translated_read_refusal(id as usize, || match ordinal {
            Some(w) => {
                let name = o
                    .enum_values
                    .iter()
                    .find(|(v, _)| *v == w)
                    .map_or_else(|| w.to_string(), |(_, n)| n.clone());
                format!("the caption of value {name} of enum {}", o.name)
            }
            None => format!("the captions of enum {}", o.name),
        })
    }
}

/// ADR-053 step 2: the translation files of an app folder are applied.
impl Session {
    /// The text of XLIFF unit `xliff` of app `app` in the language in force: `Ok(None)` keeps the source text, `Ok(Some)` is
    /// the unit's target, `Err` the reason the read is refused. In 1033, or for an app that ships no translation file, the
    /// source text stays (as in step 1). Otherwise the app's file for exactly the language's culture gives the target, and a
    /// unit without one gives the source; a language with no file of its own language keeps the source too
    /// (corpus:"LT TA Xliff Tests": TA_Enum_Format_And_Evaluate, TA_Label_Text and TA_Captions_And_Options under
    /// 1043, TA_Captions_Language_Without_File under 1031; al-runner issue 5772). With no file of the culture and exactly one
    /// of the same language for another culture that has the unit, that file gives the target where it is pinned
    /// ([`PINNED_FALLBACKS`]: the nl-NL file under 2067). The files come from an app folder or, read on the first ask, from a package (`al_ir::AppInfo::translation_heads`).
    /// Refused: an app whose files cannot be listed (a wrapper package); two files for one culture; a file that could not be
    /// read; a unit only another culture's file has while the culture's own file exists, or that several files of other
    /// cultures have (which one BC uses is not pinned: corpus probe TlTranslationCells.al, ADR-053 P3). A unit's state is
    /// read by [`unit_text`].
    pub(crate) fn app_translation(
        &self,
        app: usize,
        xliff: &str,
        what: &dyn Fn() -> String,
    ) -> Result<Option<String>, String> {
        if al_builtins::format::FormatCtx::language(self) == 1033 {
            return Ok(None);
        }
        self.app_unit(app, xliff, what)
    }

    /// [`Self::app_translation`] that reads the file of 1033 too.
    pub(crate) fn app_unit(
        &self,
        app: usize,
        xliff: &str,
        what: &dyn Fn() -> String,
    ) -> Result<Option<String>, String> {
        let language = al_builtins::format::FormatCtx::language(self);
        let Some(a) = self.engine.program.apps.get(app) else {
            return Ok(None);
        };
        if !a.translations {
            return Ok(None);
        }
        let refuse = |why: &str| {
            Err(format!(
                "translations are not supported: {} under GlobalLanguage {language} ({why})",
                what()
            ))
        };
        let heads = a.translation_heads();
        if heads.is_empty() {
            return refuse("the app ships a translation file");
        }
        let Some(culture) = crate::platform::culture_name(language) else {
            return refuse("the language's culture is not known");
        };
        if (0..heads.len()).any(|i| dropped_of_language(a, i, culture)) {
            return self
                .unit_beside_dropped_file(app, xliff, culture)
                .or_else(|why| refuse(&why));
        }
        let pick = |own: bool| -> Vec<usize> {
            (0..heads.len())
                .filter(|&i| {
                    let f = &heads[i];
                    if own {
                        f.error.is_some() || f.target_language.eq_ignore_ascii_case(culture)
                    } else {
                        f.error.is_none()
                            && !f.target_language.eq_ignore_ascii_case(culture)
                            && family(&f.target_language) == family(culture)
                    }
                })
                .collect()
        };
        let (own, others) = (pick(true), pick(false));
        // A file of the same language for another culture matters only when it has the unit: without one the source text
        // stays whichever file BC picks (corpus:"LT EL Evaluate Language" EL_Enum_NLB_2067: the enum has no unit in the
        // app's nl-NL file; read under nl-BE).
        let mut others_with_unit = Vec::new();
        let mut fallback = true;
        for &i in &others {
            let f = consulted_file(a, i, xliff);
            if let Some(e) = &f.error {
                return refuse(&format!("the translation file {} could not be read: {e}", f.name));
            }
            if let Some(unit) = f.unit(xliff) {
                others_with_unit.push(unit);
                fallback &= PINNED_FALLBACKS
                    .iter()
                    .any(|c| c.eq_ignore_ascii_case(&f.target_language));
            }
        }
        match (own.as_slice(), others_with_unit.as_slice()) {
            ([_, _, ..], _) => refuse(&format!(
                "two translation files for {culture}, or one that could not be read"
            )),
            ([i], others) => {
                let file = consulted_file(a, *i, xliff);
                if let Some(e) = &file.error {
                    return refuse(&format!("the translation file {} could not be read: {e}", file.name));
                }
                let unit = file.unit(xliff);
                if !others.is_empty() {
                    // The culture's own file decides whether or not it has the unit; without one the source text stays
                    // (assumption `xliff-exact-culture-over-sibling`, as the runtime did before).
                    al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::XliffExactCultureOverSibling,
                    );
                }
                unit_text(unit)
            }
            ([], []) => Ok(None),
            ([], [unit]) if fallback => unit_text(Some(*unit)),
            ([], _) => refuse(&format!(
                "the app ships a translation file of the same language for another culture than {culture} with this unit"
            )),
        }
    }

    /// The text of unit `xliff` in `culture` when BC drops a translation file of the language that app `app` ships: the unit of a
    /// second file of the culture, else of the primary language's file, else of the en-US file; `None` for the source text. A
    /// dropped file and one for another region give nothing (assumption `xliff-irregular-body` point 5; one order for every
    /// reader, corpus-pr2854:"LOC XlfSrc Markup Tests"/TableCaption_XliffSource_FallbackOrder). Marked unless the answer is the
    /// one that a read beside no dropped file gives unmarked. `Err`: a file of the language that could not be read, two files with
    /// the unit, and an en-US unit without `translate` or for the caption an extension sets, where nobody measured it.
    fn unit_beside_dropped_file(&self, app: usize, xliff: &str, culture: &str) -> Result<Option<String>, String> {
        let a = &self.engine.program.apps[app];
        let heads = a.translation_heads();
        let language = al_builtins::format::FormatCtx::language(self);
        let mark = || al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XliffIrregularBody);
        let (mut lost, mut own_dropped, mut regular) = (false, false, Vec::new());
        for i in 0..heads.len() {
            let own = heads[i].target_language.eq_ignore_ascii_case(culture);
            if dropped_of_language(a, i, culture) {
                lost |= a.translation_file(i).lost(xliff).is_some();
                own_dropped |= own;
            } else if heads[i].error.is_some() || family(&heads[i].target_language) == family(culture) {
                regular.push((heads[i].target_language.as_str(), readable_file(a, i, xliff)?));
            }
        }
        let with_unit = regular.iter().filter(|(_, f)| f.unit(xliff).is_some()).count();
        let own_file = regular.iter().any(|(c, _)| c.eq_ignore_ascii_case(culture));
        let primary = crate::platform::language_names(language)[1].map(|(_, primary)| primary);
        for of in [Some(culture), primary.filter(|p| !p.eq_ignore_ascii_case(culture))]
            .into_iter()
            .flatten()
        {
            // BC passes over a unit without a `translate` attribute.
            let mut units = (regular.iter())
                .filter(|(c, f)| c.eq_ignore_ascii_case(of) && f.has_translate(xliff))
                .filter_map(|(_, f)| f.unit(xliff));
            let Some(unit) = units.next() else { continue };
            if units.next().is_some() {
                return Err(format!("the unit in two translation files for {of} (not pinned)"));
            }
            let pinned = of == culture || !own_file && PINNED_FALLBACKS.iter().any(|c| c.eq_ignore_ascii_case(of));
            if lost || own_dropped || with_unit > 1 || !pinned {
                mark();
            }
            return unit_text(Some(unit));
        }
        // Where the files of the language have no unit at all, an en-US unit that repeats the source changes nothing.
        let passed_over = lost || with_unit > 0;
        let mut english = (0..heads.len()).filter(|&i| heads[i].target_language.eq_ignore_ascii_case("en-US"));
        if language == 1033 || !english.any(|i| gives_another_text(a.translation_file(i), xliff, passed_over)) {
            if passed_over {
                mark();
            }
            return Ok(None);
        }
        if (0..heads.len()).any(|i| {
            heads[i].target_language.eq_ignore_ascii_case("en-US") && !a.translation_file(i).has_translate(xliff)
        }) {
            return Err("a unit without a `translate` attribute in the en-US file (not pinned)".into());
        }
        let text = self.enu_unit(app, xliff, "");
        if text.is_some() && changes_a_base_caption(xliff) {
            return Err("the en-US caption an extension sets, for a file that BC drops (not pinned)".into());
        }
        mark();
        Ok(text)
    }

    /// Whether an extension of object `object` exists: the texts it adds or changes (`modify`) are the extension's units, or
    /// texts of an app with no file, which are not looked up; such reads keep the step 1 refusal.
    pub(crate) fn page_extended(&self, object: usize) -> bool {
        self.extended(object)
    }

    pub(crate) fn extended(&self, object: usize) -> bool {
        let p = &self.engine.program;
        let Some(base) = p.objects.get(object) else {
            return false;
        };
        base.id.is_some() && extensions_of(p, base).next().is_some()
    }

    /// The caption of value `ordinal` of enum `id` in the language in force, when a translation file can give it: `Ok(None)`
    /// for the source caption. Where the language in force reads as the source, the en-US file of the enum's app gives the
    /// unit of a value of an enum no extension extends (assumption `translated-option-fieldref-value-text`). A value without a declared caption, an extended enum outside [`Self::extended_enum_unit`], or
    /// an enum with no XLIFF name keeps the step 1 refusal.
    pub(crate) fn enum_caption_translated(&self, id: u32, ordinal: i32) -> Result<Option<String>, String> {
        let Some(why) = self.enum_caption_refusal(id, Some(ordinal)) else {
            // The en-US unit stands for a language that reads as the source. A language the app translates into keeps the
            // source caption of a value no file has a unit for.
            let keeps_source = self.translated_read_refusal(id as usize, String::new).is_some();
            return Ok((!keeps_source).then(|| self.enum_caption_enu(id, ordinal)).flatten());
        };
        let o = &self.engine.program.objects[id as usize];
        let Some(name) = o
            .enum_values
            .iter()
            .find(|(v, _)| *v == ordinal)
            .map(|(_, n)| n.clone())
        else {
            return Err(why);
        };
        if o.kind != al_ir::ObjKind::Enum {
            return Err(why);
        }
        if self.enum_value_enu_unit_open(o, &name) {
            return Err(why);
        }
        if self.only_foreign_translating_extensions_enum(id as usize, &name) {
            return Ok(None);
        }
        let (app, xliff) = self.enum_unit_in_force(id, ordinal, &name).ok_or(why)?;
        let source = o.enum_captions.iter().find(|(v, _)| *v == ordinal);
        self.caption_in_force(app, &xliff, source.map_or(&name, |(_, c)| c), &|| {
            format!("the caption of value {name} of enum {}", o.name)
        })
    }

    /// The app and XLIFF unit that give the caption of value `name` (`ordinal`) of enum `id`; `None` keeps the step 1 refusal.
    fn enum_unit_in_force(&self, id: u32, ordinal: i32, name: &str) -> Option<(usize, String)> {
        let o = self.engine.program.objects.get(id as usize)?;
        if self.extended(id as usize) {
            return self.extended_enum_unit(o, ordinal, name);
        }
        Some((o.app as usize, enum_value_unit("Enum", &o.name, name)))
    }

    /// Which file gives the captions of enum `id` that [`Self::enum_captions_translated`] changes.
    pub(crate) fn enum_caption_file_of(&self, id: u32) -> al_builtins::native::EnumCaptionFile {
        use al_builtins::native::EnumCaptionFile;
        let o = &self.engine.program.objects[id as usize];
        let of_language = |(v, _): &(i32, String)| self.enum_caption_unit_of_language(id, *v).is_some();
        if !o.enum_values.iter().any(of_language) {
            return EnumCaptionFile::EnUsOnly;
        }
        if o.enum_captions_ml.is_empty() && o.enum_captions.len() == o.enum_values.len() {
            return EnumCaptionFile::OfLanguage;
        }
        EnumCaptionFile::Other
    }

    /// The unit that a file of the language in force has for the caption of value `ordinal` of enum `id`, without the en-US
    /// file ([`Self::caption_in_force`]).
    pub(crate) fn enum_caption_unit_of_language(&self, id: u32, ordinal: i32) -> Option<String> {
        let o = self.engine.program.objects.get(id as usize)?;
        let (_, name) = o.enum_values.iter().find(|(v, _)| *v == ordinal)?;
        let (app, xliff) = self.enum_unit_in_force(id, ordinal, name)?;
        self.app_translation(app, &xliff, &String::new).ok().flatten()
    }

    /// The en-US file's unit of value `ordinal` of enum `id`, where it gives another text than the value's source caption.
    fn enum_caption_enu(&self, id: u32, ordinal: i32) -> Option<String> {
        let o = self.engine.program.objects.get(id as usize)?;
        if o.kind != al_ir::ObjKind::Enum || !self.engine.program.apps.get(o.app as usize)?.translations {
            return None;
        }
        let (_, name) = o.enum_values.iter().find(|(v, _)| *v == ordinal)?;
        let source = o.enum_captions.iter().find(|(v, _)| *v == ordinal).map(|(_, c)| c)?;
        let text = self.enu_unit(o.app as usize, &enum_value_unit("Enum", &o.name, name), source)?;
        // Last, because `extended` walks every object of the program and most reads end before it.
        if text == *source || self.extended(id as usize) {
            return None;
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TranslatedOptionFieldrefValueText);
        Some(text)
    }

    /// The app and XLIFF unit that give the caption of value `name` (`ordinal`) of enum `o`, which enum extensions extend:
    /// a value the enum declares reads the enum's own app's unit, a value an extension in a second app adds reads that
    /// app's `EnumExtension` unit (corpus:"RX Xl Status Ext Tests"/Format_Dutch, corpus:"RX Xl Status Ext Tests"/Format_Belgian for Format under 1043 and
    /// 2067, corpus:"RX Xl Status Ext Tests"/Evaluate_Dutch for Evaluate). Measured with the enum's app shipping a translation file of the language in force and
    /// the extension app's file holding only its own unit; an extension app with no file keeps its values' source captions
    /// as any app without a file does (ADR-053 step 1, `translates_into`). A value an extension in the enum's own app adds
    /// reads the merged unit `Enum <enum> - EnumValue <value>` of that app, never its `EnumExtension` unit; an enum with a
    /// same-app extension runs through the assumption `xliff-enum-ext-same-app-merged-unit`. `None` keeps the step 1
    /// refusal: an enum app that does not translate into the language (`only_foreign_translating_extensions_enum` decides
    /// those), an extension app in a second app whose files cannot be listed or read, and one whose file has a unit of this
    /// value under the enum's name (not measured).
    fn extended_enum_unit(&self, o: &al_ir::Object, ordinal: i32, name: &str) -> Option<(usize, String)> {
        let p = &self.engine.program;
        let language = al_builtins::format::FormatCtx::language(self);
        if !p.apps.get(o.app as usize).is_some_and(|a| translates_into(a, language)) {
            return None;
        }
        let own_unit = enum_value_unit("Enum", &o.name, name);
        let same_app = |e: &al_ir::Object| e.app == o.app;
        let extensions: Vec<&al_ir::Object> = extensions_of(p, o).collect();
        // A file without a unit under the enum's name does not decide this value, so it leaves no mark.
        let has_own_unit = |a| with_marks_apart(|| may_have_unit(a, language, &own_unit, UnreadBody::MayHaveIt)).0;
        let measured = extensions
            .iter()
            .all(|e| same_app(e) || p.apps.get(e.app as usize).is_some_and(|a| !has_own_unit(a)));
        if !measured {
            return None;
        }
        if extensions.iter().any(|e| same_app(e)) {
            // corpus PR 1929, localization/app-xliff/enum-ext-same-app/EnumExtSameApp.al:214-:269 (Format), :298-:398
            // (Evaluate), majors 27, 28 and 29.
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XliffEnumExtSameAppMergedUnit);
        }
        Some(
            match extensions
                .iter()
                .find(|e| e.enum_values.iter().any(|(v, _)| *v == ordinal))
            {
                Some(e) if !same_app(e) => (e.app as usize, enum_value_unit("EnumExtension", &e.name, name)),
                _ => (o.app as usize, own_unit),
            },
        )
    }

    /// Every caption of enum `id` in the language in force, for Evaluate: `Ok(None)` when they are the source captions.
    pub(crate) fn enum_captions_translated(&self, id: u32) -> Result<Option<Vec<(i32, String)>>, String> {
        let Some(why) = self.enum_caption_refusal(id, None) else {
            return Ok(None);
        };
        let o = &self.engine.program.objects[id as usize];
        let apps = &self.engine.program.apps;
        // A package whose files are not read: the refusal names the enum, not its first value.
        let unread = |a: &al_ir::AppInfo| a.translations && a.translation_heads().is_empty();
        if o.kind != al_ir::ObjKind::Enum || apps.get(o.app as usize).is_none_or(unread) {
            return Err(why);
        }
        let mut changed = false;
        let mut out = Vec::with_capacity(o.enum_captions.len());
        for (v, c) in &o.enum_captions {
            match self.enum_caption_translated(id, *v)? {
                Some(t) => {
                    changed = true;
                    out.push((*v, t));
                }
                None => out.push((*v, c.clone())),
            }
        }
        Ok(changed.then_some(out))
    }

    /// The caption of field `pos` of table `t` in the language in force, when a translation file can give it: `Ok(None)` for
    /// the source caption. A field an extension declares is looked up in its extension's file. A field the table itself
    /// declares (no `CaptionClass`, caption not changed by an extension) is looked up: one with `Caption` for every reader,
    /// one without Caption or with `CaptionML` only for `caption_read`; the others keep the step 1 refusal.
    /// `caption_read`: the read is `FieldCaption` or `FieldRef.Caption`, the readers corpus PR 1862 measures for a field without
    /// Caption and for a CaptionML field (`implicit_field_caption_translation`, `caption_ml_without_unit`); every other reader
    /// keeps main's answer for them.
    pub(crate) fn field_caption_translation(
        &self,
        t: &al_data::TableDef,
        pos: usize,
        caption_read: bool,
    ) -> Result<Option<String>, String> {
        let translated = self.field_caption_of_language(t, pos, caption_read)?;
        Ok(translated.or_else(|| {
            let (app, xliff, source) = self.literal_field_caption(t, pos)?;
            self.enu_without_unit(app, &xliff, &source)
        }))
    }

    /// The caption of field `pos` of `t` that the files of the language in force give; `Ok(None)` for none.
    fn field_caption_of_language(
        &self,
        t: &al_data::TableDef,
        pos: usize,
        caption_read: bool,
    ) -> Result<Option<String>, String> {
        let Some(why) = self.field_caption_translated(t, pos) else {
            return Ok(caption_read
                .then(|| self.implicit_field_caption_translation(t, pos))
                .flatten());
        };
        let object = t.object as usize;
        let Some(o) = self.engine.program.objects.get(object) else {
            return Err(why);
        };
        if let Some(ext) = self.declaring_extension(t, pos) {
            return self.extension_field_caption_translation(t, pos, ext, why);
        }
        if o.kind == al_ir::ObjKind::Table && self.only_foreign_translating_extensions(object) {
            return Ok(None);
        }
        // An extension that does not `modify` the caption leaves the table's unit in force
        // (corpus:"LT R7187 Page Caption"/R7187_PageControlCaptions_Dutch, corpus:"LT R7187 Page Caption"/R7187_PageControlCaptions_English: "LT R7144 Row"."No." is read as `Rijnummer`
        // while an extension of the same app adds a field); one that does is not pinned.
        let modified = o
            .table
            .as_ref()
            .and_then(|tb| tb.fields.get(pos))
            .is_some_and(|f| !f.caption_set_by.is_empty());
        if o.kind != al_ir::ObjKind::Table || modified || self.field_property(t, pos, "CaptionClass").is_some() {
            return Err(why);
        }
        if let Some(ml) = self.field_property(t, pos, "CaptionML") {
            return match caption_read {
                true => self.caption_ml_without_unit(t, pos, &ml).ok_or(why).map(Some),
                false => Err(why),
            };
        }
        self.app_translation(o.app as usize, &field_caption_unit(o, t, pos), &|| {
            format!("the caption of field {} of table {}", t.fields[pos].name, t.name)
        })
    }

    /// The app and XLIFF unit of the caption that `object`, the table `t` or one of its extensions, gives field `pos` by its
    /// declaration (`kind` `Field`) or by a `modify` block (`Change`). An app writes the units of all its extensions of another
    /// app's table under the name of the one with the lowest object id
    /// (corpus-pr2809:"LT QFE Caption Setters"/ColumnCaption_FlowField_TableOfAnotherApp).
    pub(crate) fn caption_unit(&self, t: &al_data::TableDef, pos: usize, object: u32, kind: &str) -> (usize, String) {
        let p = &self.engine.program;
        let table = &p.objects[t.object as usize];
        let app = p.objects[object as usize].app;
        let named = crate::table_facts::extensions_of(p, t.object as usize)
            .iter()
            .copied()
            .filter(|&e| object != t.object && p.objects[e].app == app)
            .min_by_key(|&e| p.objects[e].id);
        self.field_unit(t, pos, table, named, kind, "Caption")
    }

    /// The text of unit `xliff` in the translation file of app `app` for exactly `culture`, `None` without one. A unit whose
    /// source is not the caption the object declares, `declared`, does not count; without a declared caption, or beside an empty
    /// one, every unit counts (corpus-pr2809:"LT QFE Caption Setters"/ColumnCaption_FlowField_SourceOfTheUnit). A unit without a
    /// `translate` attribute never counts (corpus-pr2854:"LOC XlfSrc Markup Tests"/ColumnCaption_FlowField_XliffSource_UnitWithoutTranslate). Refused: files that
    /// cannot be read, two files for the culture that have the unit, an outdated unit of an irregular file (a later unit with the
    /// same id may count), and a file whose `original` is not the app's name, where BC takes units by another rule (not pinned).
    pub(crate) fn culture_unit(
        &self,
        app: usize,
        xliff: &str,
        culture: &str,
        declared: Option<&str>,
    ) -> Result<Option<String>, String> {
        let Some(a) = self.engine.program.apps.get(app).filter(|a| a.translations) else {
            return Ok(None);
        };
        let heads = a.translation_heads();
        if heads.is_empty() {
            return Err(format!("a translation file of app {} that cannot be read", a.name));
        }
        let mut found = None;
        for i in files_of_culture(heads, culture) {
            let file = readable_file(a, i, xliff)?;
            if let Some(unit) = file.unit(xliff).filter(|_| file.has_translate(xliff)) {
                if found.is_some() {
                    return Err(format!(
                        "the unit {xliff} in two translation files for {culture} (not pinned)"
                    ));
                }
                if !file.original.eq_ignore_ascii_case(&a.name) {
                    return Err(format!(
                        "the unit {xliff} of translation file {}, written for app {} (not pinned)",
                        file.name, file.original
                    ));
                }
                found = Some((file, unit));
            }
        }
        let Some((file, unit)) = found else {
            return Ok(None);
        };
        if declared.is_none_or(|d| d.is_empty() || file.has_source(xliff, d)) {
            return unit_text(Some(unit));
        }
        if file.irregular {
            return Err(format!(
                "the outdated unit {xliff} of translation file {}, whose body is irregular (not pinned)",
                file.name
            ));
        }
        Ok(None)
    }

    /// Whether app `app` may translate into `language` ([`translates_into`]).
    pub(crate) fn app_translates(&self, app: usize, language: i32) -> bool {
        (self.engine.program.apps.get(app)).is_some_and(|a| translates_into(a, language))
    }

    /// Whether the file of the language in force of the app of table `t`, or of an app that extends it, may give a unit for the
    /// caption or the OptionCaption of field `pos` or for the caption of the table, declared or not. A file that cannot be read
    /// counts. Under 1033 no file is asked.
    pub(crate) fn has_name_translation(&self, t: &al_data::TableDef, pos: usize) -> bool {
        let p = &self.engine.program;
        let Some(o) = p.objects.get(t.object as usize) else {
            return false;
        };
        let units = [
            field_unit(o, t, pos, "Caption"),
            field_unit(o, t, pos, "OptionCaption"),
            format!(
                "{} - {}",
                al_ir::xliff_part("Table", &o.name),
                al_ir::xliff_part("Property", "Caption")
            ),
        ];
        std::iter::once(o)
            .chain(extensions_of(p, o))
            .any(|x| units.iter().any(|u| self.has_unit(x.app as usize, u)))
    }

    /// Whether the file of the language in force of enum `id`'s app may give a unit for the caption of its value `name`, with or
    /// without a declared `Caption`.
    pub(crate) fn has_enum_value_translation(&self, id: u32, name: &str) -> bool {
        let o = &self.engine.program.objects[id as usize];
        self.has_unit(o.app as usize, &enum_value_unit("Enum", &o.name, name))
    }

    /// Whether a translation file of app `app` for the language in force, of its culture or of another culture of the language,
    /// holds `unit`, or cannot be asked. [`Self::app_translation`] prefers the culture's own file and answers "no unit" when
    /// only another culture's file has it; which text BC prints in an error there is not measured.
    fn has_unit(&self, app: usize, unit: &str) -> bool {
        let language = al_builtins::format::FormatCtx::language(self);
        let Some(a) = self.engine.program.apps.get(app) else {
            return false;
        };
        if language == 1033 || !translates_into(a, language) {
            return false;
        }
        let Some(culture) = crate::platform::culture_name(language) else {
            return true;
        };
        let heads = a.translation_heads();
        heads.is_empty()
            || heads.iter().enumerate().any(|(i, head)| {
                head.error.is_some()
                    || family(&head.target_language) == family(culture) && {
                        let file = consulted_file(a, i, unit);
                        file.error.is_some() || file.unit(unit).is_some()
                    }
            })
    }

    /// Whether the session language is [`TRANSLATED_CAPTIONS_PROBE_LANGUAGE`], the one language the field and enum caption paths
    /// below serve.
    fn under_probe_language(&self) -> bool {
        al_builtins::format::under_probe_language(al_builtins::format::FormatCtx::language(self))
    }

    /// The caption of field `pos` of `t`, a field of its table's own declaration with no Caption, CaptionML or CaptionClass,
    /// whose table no extension extends, under [`TRANSLATED_CAPTIONS_PROBE_LANGUAGE`]: the target of the unit `Table <table> -
    /// Field <field> - Property Caption` the app's file gives (assumption `xliff-implicit-field-caption`, corpus PR 1862
    /// TranslatedCaptionsDa.al FieldCaptions: `UdenTekst`, `Valgfelt`, `Opregning`). `None` keeps the field name, main's
    /// answer: no unit, a unit the lookup refuses, any other language and any other shape.
    fn implicit_field_caption_translation(&self, t: &al_data::TableDef, pos: usize) -> Option<String> {
        let object = t.object as usize;
        let o = self.engine.program.objects.get(object)?;
        let declares = |k: &str| self.field_property(t, pos, k).is_some();
        let shape = self.under_probe_language()
            && o.kind == al_ir::ObjKind::Table
            && t.fields[pos].id < 2_000_000_000
            && !declares("Caption")
            && !declares("CaptionML")
            && !declares("CaptionClass")
            && self.declaring_extension(t, pos).is_none()
            && !self.extended(object)
            && self.translated_read_refusal(object, String::new).is_some();
        if !shape {
            return None;
        }
        let text = self
            .app_translation(o.app as usize, &field_caption_unit(o, t, pos), &String::new)
            .ok()??;
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XliffImplicitFieldCaption);
        Some(text)
    }

    /// The caption of field `pos` of `t` with CaptionML `ml` under [`TRANSLATED_CAPTIONS_PROBE_LANGUAGE`] when its app's file
    /// has no unit for it: the DAN entry, else the ENU entry, else the field name (assumption `xliff-captionml-without-unit`,
    /// corpus PR 1862 TranslatedCaptionsDa.al CaptionMLBesideTranslationFile: `ML Felt`, `ML Enu Only`, `MLDeuOnly`). `None`
    /// keeps the refusal: a unit for the field (not measured), a unit the lookup refuses, a CaptionML that is not a list of
    /// literals, and any other language.
    fn caption_ml_without_unit(&self, t: &al_data::TableDef, pos: usize, ml: &str) -> Option<String> {
        let o = self.engine.program.objects.get(t.object as usize)?;
        let shape = self.under_probe_language()
            && self.field_property(t, pos, "Caption").is_none()
            && !self.extended(t.object as usize);
        if !shape {
            return None;
        }
        if self
            .app_translation(o.app as usize, &field_caption_unit(o, t, pos), &String::new)
            .ok()?
            .is_some()
        {
            return None;
        }
        let (entry, _) = al_builtins::format::ml_entry_in_language(ml, TRANSLATED_CAPTIONS_PROBE_LANGUAGE).ok()?;
        let text = entry.unwrap_or_else(|| t.fields[pos].name.clone());
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XliffCaptionMlWithoutUnit);
        Some(text)
    }

    /// The members (ordinal, name, caption) of Enum field `pos` of `t` for `FieldRef.OptionCaption`, `GetEnumValueCaption` and
    /// `GetEnumValueCaptionFromOrdinalValue` under [`TRANSLATED_CAPTIONS_PROBE_LANGUAGE`], when the app's file gives a unit
    /// target for the caption of every value of the enum (assumption `xliff-enum-fieldref-captions`, corpus PR 1862
    /// TranslatedCaptionsDa.al EnumFieldCaptions: `Lav,Høj`), and under 1031 for the caption in force of every value
    /// (`caption_in_force`, assumption `xliff-caption-without-unit`). `None` keeps main's refusal: any other language, a value
    /// without a caption or, but for 1031, without a unit, an enum with a CaptionML value, an extended enum, and every other
    /// reader.
    pub(crate) fn enum_field_captions_translated(
        &self,
        t: &al_data::TableDef,
        pos: usize,
    ) -> Option<Vec<(i32, String, String)>> {
        let RtType::Enum(id) = &t.fields[pos].ty else {
            return None;
        };
        let o = self.engine.program.objects.get(*id as usize)?;
        let in_force = al_builtins::format::FormatCtx::language(self) == 1031;
        let shape = (in_force || self.under_probe_language())
            && o.kind == al_ir::ObjKind::Enum
            && o.enum_captions_ml.is_empty()
            && o.enum_captions.len() == o.enum_values.len()
            && !self.extended(*id as usize)
            && self.enum_caption_refusal(*id, None).is_some();
        if !shape {
            return None;
        }
        let members = o
            .enum_values
            .iter()
            .map(|(ord, name)| match self.enum_caption_translated(*id, *ord) {
                Ok(Some(caption)) => Some((*ord, name.clone(), caption)),
                Ok(None) if in_force => {
                    let source = o.enum_captions.iter().find(|(v, _)| v == ord);
                    source.map(|(_, caption)| (*ord, name.clone(), caption.clone()))
                }
                _ => None,
            })
            .collect::<Option<Vec<_>>>()?;
        self.note_enum(*id);
        al_builtins::assumptions::assume(if in_force {
            al_builtins::assumptions::Assumption::XliffCaptionWithoutUnit
        } else {
            al_builtins::assumptions::Assumption::XliffEnumFieldRefCaptions
        });
        Some(members)
    }

    /// Whether object `object` (a table, enum or page of an app that does not translate into the language in force, such as
    /// Base Application) is extended by apps that do translate into it, and none of those extensions can change what a
    /// caption read of it gives: BC then leaves the object's captions alone, `modify`d ones included. Pinned for the table
    /// Item and the enum Sales Document Type, extended by an app with an nl-NL file under 1043: fields the extension does not
    /// touch, fields it modifies with a `Caption` (with a unit of the extension's own id, of the original table's id, or of
    /// the wrong kind in the file, all ignored), and enum values (localization/app-xliff/lt-r7144-ext-caption/
    /// R7184BaseAppCaption.al:91-122, :145-165 and Sales Line in R7187PageCaption.al, al-runner issue 7184). For a page it
    /// decides the controls the extensions leave alone (`control_caption_translation`, which reads the extensions' own units
    /// for the captions they set): Base Application's Payment Methods and Territories, extended by an app with an nl-NL file
    /// under 1043 (corpus:"LPX Base Page Caption"/LPX_ExtendedPage_ControlCaptions_Dutch, corpus:"LPX Base Page Caption"/LPX_ActionOnlyExtensionAndPlainPage_ControlCaptions_Dutch, al-runner issue 7327). Not decided here
    /// (stays refused): an extension app whose files are not read (a package, a file that could not be read) or are of the
    /// same language for another culture.
    pub(crate) fn only_foreign_translating_extensions(&self, object: usize) -> bool {
        let p = &self.engine.program;
        let language = al_builtins::format::FormatCtx::language(self);
        let Some(base) = p.objects.get(object) else {
            return false;
        };
        let Some(culture) = crate::platform::culture_name(language) else {
            return false;
        };
        if base.id.is_none()
            || p.apps
                .get(base.app as usize)
                .is_none_or(|a| translates_into(a, language))
        {
            return false;
        }
        extensions_of(p, base).all(|o| {
            let Some(a) = p.apps.get(o.app as usize) else {
                return false;
            };
            !translates_into(a, language)
                || (!a.translation_heads().is_empty()
                    && a.translation_heads().iter().all(|f| {
                        f.error.is_none()
                            && (family(&f.target_language) != family(culture)
                                || f.target_language.eq_ignore_ascii_case(culture))
                    }))
        })
    }

    /// [`Self::only_foreign_translating_extensions`] for value `value` of an enum. It reads its source caption when no file
    /// has a unit for it under the name of an extension of the enum (none does in corpus:"LT R7184 Base App Caption"); a file with
    /// such a unit keeps the refusal, since which unit BC reads for an extension's value is not pinned.
    fn only_foreign_translating_extensions_enum(&self, id: usize, value: &str) -> bool {
        if !self.only_foreign_translating_extensions(id) {
            return false;
        }
        let p = &self.engine.program;
        let Some(base) = p.objects.get(id) else {
            return false;
        };
        let language = al_builtins::format::FormatCtx::language(self);
        !extensions_of(p, base).any(|e| {
            p.apps.get(e.app as usize).is_some_and(|a| {
                may_have_unit(
                    a,
                    language,
                    &enum_value_unit("EnumExtension", &e.name, value),
                    UnreadBody::HasNone,
                )
            })
        })
    }

    /// Whether the caption of value `value` of enum `o` stays refused although no file of the language in force has a unit for
    /// it: the enum's app ships no file of the language and an en-US file with a unit for the value, and a file of an
    /// extension's app has a unit of an enum extension. Which text BC reads there is not pinned (issue 11834).
    fn enum_value_enu_unit_open(&self, o: &al_ir::Object, value: &str) -> bool {
        let p = &self.engine.program;
        let language = al_builtins::format::FormatCtx::language(self);
        let names_an_extension = |a: &al_ir::AppInfo| {
            (0..a.translation_heads().len()).any(|i| {
                let file = a.translation_file(i);
                // A dropped file counts too: not measured.
                let units = file.units.iter().chain(file.dropped.iter().flatten());
                units.into_iter().any(|(k, _)| k.starts_with("EnumExtension "))
            })
        };
        p.apps.get(o.app as usize).is_some_and(|a| {
            !translates_into(a, language)
                && may_have_unit(a, 1033, &enum_value_unit("Enum", &o.name, value), UnreadBody::HasNone)
        }) && extensions_of(p, o)
            .filter_map(|e| p.apps.get(e.app as usize))
            .any(names_an_extension)
    }

    /// The table extension that declares field `pos` of `t`, when one does (`al_ir::Field::declared_in`).
    pub(crate) fn declaring_extension(&self, t: &al_data::TableDef, pos: usize) -> Option<usize> {
        let objects = &self.engine.program.objects;
        let declared = objects
            .get(t.object as usize)?
            .table
            .as_ref()?
            .fields
            .get(pos)?
            .declared_in? as usize;
        (declared != t.object as usize && objects.get(declared)?.kind == al_ir::ObjKind::TableExtension)
            .then_some(declared)
    }

    /// The caption of field `pos` of `t` that table extension `ext` declares, from the translation file of the extension's app:
    /// the unit `TableExtension <ext> - Field <field> - Property Caption`, as for a field of the app's own table
    /// (corpus:"LT R7144 Ext Field Caption", corpus PR 1156, al-runner issue 7144: a table extension of
    /// Base Application's Sales Invoice Header, read with FieldCaption and FieldRef.Caption under 1043; the source caption
    /// under 1031, which has no file, and 1033). An extension of a table of its own app keeps the source caption (below).
    /// Refused (`why`): a field with `CaptionML` or `CaptionClass`, and a table another extension in an app that translates
    /// into the language extends, when that extension is in the same app or a `modify` sets the field's caption (not pinned).
    fn extension_field_caption_translation(
        &self,
        t: &al_data::TableDef,
        pos: usize,
        ext: usize,
        why: String,
    ) -> Result<Option<String>, String> {
        let p = &self.engine.program;
        let e = &p.objects[ext];
        let language = al_builtins::format::FormatCtx::language(self);
        let other_translating_extension = p.objects.iter().enumerate().any(|(i, o)| {
            i != ext
                && o.kind == al_ir::ObjKind::TableExtension
                && o.extends_id == e.extends_id
                && p.apps.get(o.app as usize).is_some_and(|a| translates_into(a, language))
        });
        if self.field_property(t, pos, "CaptionML").is_some() || self.field_property(t, pos, "CaptionClass").is_some() {
            return Err(why);
        }
        // An extension of a table of its own app keeps the source caption although its TableExtension unit is in the file
        // (corpus:"LT R7144 Ext Field Caption"/R7144_FieldCaption_Dutch, corpus:"LT R7144 Ext Field Caption"/R7144_FieldRefCaption_Dutch: 'Extension code' under 1043). A unit under the table's own id for the field
        // (`Table <table> - Field <field>`, which the compiler does not write for it) is not pinned: refused.
        if let Some(base) = p.objects.get(t.object as usize).filter(|b| b.app == e.app) {
            if other_translating_extension {
                return Err(why);
            }
            let table_unit = format!(
                "{} - {} - {}",
                al_ir::xliff_part("Table", &base.name),
                al_ir::xliff_part("Field", &t.fields[pos].name),
                al_ir::xliff_part("Property", "Caption")
            );
            let what = || format!("the caption of field {} of table {}", t.fields[pos].name, t.name);
            return match self.app_translation(e.app as usize, &table_unit, &what)? {
                Some(_) => Err(why),
                None => Ok(None),
            };
        }
        let xliff = format!(
            "{} - {} - {}",
            al_ir::xliff_part("TableExtension", &e.name),
            al_ir::xliff_part("Field", &t.fields[pos].name),
            al_ir::xliff_part("Property", "Caption")
        );
        let unit = self.app_translation(e.app as usize, &xliff, &|| {
            format!("the caption of field {} of table {}", t.fields[pos].name, t.name)
        })?;
        // Another extension of an app that translates into the language could `modify` the caption (not pinned for a
        // field an extension declares). With no unit for the field in the file the source caption is read either way
        // (corpus:"LT R7184 Base App Caption"/R7184_ItemFieldCaptions_English, corpus:"LT R7184 Base App Caption"/R7184_BaseAppEnumValue_Dutch and corpus:"LT R7187 Page Caption"/R7187_SalesLineCaptionClassField_Dutch,
        // al-runner issue 7184: extension fields of Item and Sales Line, no unit); with a unit it stays refused, but for the shape below.
        // A second extension of the table in ANOTHER app that does not `modify` the caption leaves the extension's unit in force
        // (corpus:"LT R7144 Ext Field Caption"/R7144_FieldCaption_Dutch, corpus:"LT R7144 Ext Field Caption"/R7144_FieldRefCaption_Dutch with the app "AL Language XApp C" published: its nl-NL file
        // and `XC XSM SalesInvHdr Ext` extend Sales Invoice Header without a `modify`; 'Betalings-ID' under 1043). A second
        // extension in the same app made them read 'Payment ID' (XRecMsTablesTests.al:41-45 header, which does not say which unit BC
        // uses), and a `modify` of the caption in another extension is not pinned: both stay refused.
        let same_app_other = p.objects.iter().enumerate().any(|(i, o)| {
            i != ext && o.kind == al_ir::ObjKind::TableExtension && o.extends_id == e.extends_id && o.app == e.app
        });
        let modified = p
            .objects
            .get(t.object as usize)
            .and_then(|b| b.table.as_ref())
            .and_then(|tb| tb.fields.get(pos))
            .is_some_and(|f| !f.caption_set_by.is_empty());
        if other_translating_extension && (same_app_other || modified) && unit.is_some() {
            return Err(why);
        }
        Ok(unit)
    }

    /// The caption of table `object` in the language in force, for a read step 1 refuses with `why`
    /// (`Session::caption_refused`): `Ok(None)` for the source caption. The unit `Table <table> - Property Caption` of the
    /// table's app gives it, with the assumption a caller that shows the unit's text must mark (corpus:"LT TA Xliff Tests"/TA_Captions_And_Options TableCaption and corpus:"LT TA Xliff Tests"/TA_Captions_And_Options RecordRef.Caption under 1043, the
    /// source under 1031 at corpus:"LT TA Xliff Tests"/TA_Captions_Language_Without_File). Refused: a table with `CaptionML`, an
    /// extension that decides its caption ([`Self::extension_decides_caption`] with `allow_own_app` or
    /// `allow_foreign_extension`, else any extension [`Self::extended`]), and a caption step 1 refuses for another reason
    /// (`al_ir::CAPTION_REFUSED`).
    /// `allow_own_app`: a table that only its own app's extensions extend, none declaring a Caption or CaptionML, still
    /// reads the owning app's unit. `allow_foreign_extension`: a table extended by one or more foreign extensions (one app
    /// or several, with or without extensions of the owning app), none declaring a caption and none holding a unit for it,
    /// reads the owning app's unit (`xliff-foreign-extension-base-unit`, measured for TableCaption and RecordRef.Caption
    /// only). A table whose own app ships no file of the language is refused as before.
    /// The readers a probe measured (`CaptionReader`) pass what it measured; every other reader (another error text, the
    /// `Get(RecordId)` error text) passes `false, false` and keeps the step 1 refusal.
    /// `Format(RecordId, 0, 1)` decides the shape itself (`record_id_caption`, T09/T10/T17/T18).
    pub(crate) fn table_caption_translation(
        &self,
        object: usize,
        why: String,
        allow_own_app: bool,
        allow_foreign_extension: bool,
    ) -> Result<Option<(String, Option<al_builtins::assumptions::Assumption>)>, String> {
        let Some(o) = self.engine.program.objects.get(object) else {
            return Err(why);
        };
        let caption = |k: &str| o.properties.iter().any(|(p, _)| p.eq_ignore_ascii_case(k));
        if o.kind != al_ir::ObjKind::Table
            || !caption("Caption")
            || caption("CaptionML")
            || o.properties
                .iter()
                .any(|(k, _)| k == al_ir::CAPTION_REFUSED || k == al_ir::EXT_CAPTION_OVER_OWN)
        {
            return Err(why);
        }
        // The owning app must ship the language's file and no extension may change the caption: its unit gives it, as for a
        // table no extension extends. Only the measured extension sets are served: extensions of the owning app only
        // (`xliff-own-app-extension-caption`), or one or more foreign extensions (from one app or several, with or without
        // own-app extensions) that declare no caption and hold no unit (`xliff-foreign-extension-base-unit`). The
        // assumption goes back only with a unit (a source caption is not the measured behavior).
        // `Format(RecordId, 0, 1)` keeps its own measured shapes (`record_id_caption`).
        let base_translates = self
            .engine
            .program
            .apps
            .get(o.app as usize)
            .is_some_and(|a| translates_into(a, al_builtins::format::FormatCtx::language(self)));
        if !base_translates && allow_foreign_extension && self.foreign_extended_caption_without_unit(object) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::XliffCaptionWithoutUnit);
            return Ok(None);
        }
        let mut extension_assumption = None;
        if self.extended(object) {
            if !base_translates || (!allow_own_app && !allow_foreign_extension) {
                return Err(why);
            }
            if self.extension_decides_caption(object) {
                return Err(why);
            }
            extension_assumption = Some(match self.extension_set(object) {
                ExtensionSet::OwnAppOnly if allow_own_app => {
                    al_builtins::assumptions::Assumption::XliffOwnAppExtensionCaption
                }
                ExtensionSet::ForeignOrMixed if allow_foreign_extension => {
                    al_builtins::assumptions::Assumption::XliffForeignExtensionBaseUnit
                }
                _ => return Err(why),
            });
        }
        let xliff = format!(
            "{} - {}",
            al_ir::xliff_part("Table", &o.name),
            al_ir::xliff_part("Property", "Caption")
        );
        let unit = self.app_translation(o.app as usize, &xliff, &|| format!("the caption of table {}", o.name));
        unit.map(|u| u.map(|text| (text, extension_assumption)))
    }

    /// Assumption `xliff-caption-without-unit`, the table caption: a table of an app without a file of 1031, without a
    /// namespace, that extensions of any apps extend without a caption, and no unit for it
    /// (corpus-pr2733:"TlCaption Without Unit"/TableCaption_ForeignExtensionOfTableWithoutFile,
    /// corpus-pr2733:"TlExtension Captions").
    fn foreign_extended_caption_without_unit(&self, object: usize) -> bool {
        let p = &self.engine.program;
        let Some(o) = p.objects.get(object) else {
            return false;
        };
        let mut extensions = extensions_of(p, o).peekable();
        let none_sets_one = extensions.peek().is_some() && !extensions.any(extension_declares_caption);
        let part = al_ir::xliff_part("Property", "Caption");
        al_builtins::format::FormatCtx::language(self) == 1031
            && o.namespace.is_none()
            && none_sets_one
            && !self.text_may_have_unit(object, &part, 1031)
            && !self.text_may_have_unit(object, &part, 1033)
    }

    /// Whether an extension of `object`, a table or a page, decides its caption against the owning app's own unit: it declares a
    /// `Caption` or `CaptionML`, or an extension of another app ships a translation file of the language in force that holds
    /// this object's caption unit, or that cannot be listed or has an unreadable header — which unit BC applies there is not
    /// pinned. A file whose header reads and whose body does not decides the caption of a page and not that of a table: no
    /// probe measures such a file, and each keeps the answer it had. An extension of the owning app that declares no caption sets none, and the owning app's unit
    /// gives it (BC 27.5, GlobalLanguage 1031: table "No. Series" in Business Foundation, extended by that app's own
    /// tableextension 308, reads `Nummernserie` from the app's de-DE unit); one or more foreign extensions that declare no
    /// caption and whose files hold no such unit leave the owning app's unit too (`xliff-foreign-extension-base-unit`).
    /// An object no extension extends: `false`.
    pub(crate) fn extension_decides_caption(&self, object: usize) -> bool {
        let p = &self.engine.program;
        let language = al_builtins::format::FormatCtx::language(self);
        let Some(o) = p.objects.get(object) else {
            return false;
        };
        if crate::platform::culture_name(language).is_none() {
            return false;
        }
        let Some(xliff) = object_caption_unit(o) else {
            return false;
        };
        let unread = match o.kind {
            al_ir::ObjKind::Page => UnreadBody::MayHaveIt,
            _ => UnreadBody::HasNone,
        };
        o.id.is_some()
            && extensions_of(p, o).any(|e| {
                if extension_declares_caption(e) {
                    return true;
                }
                if e.app == o.app {
                    return false;
                }
                p.apps
                    .get(e.app as usize)
                    .is_some_and(|a| may_have_unit(a, language, &xliff, unread))
            })
    }

    /// A Label of app `app` whose XLIFF unit is `xliff`, in the language in force (`System.TranslatedText#1` with an id).
    pub(crate) fn translated_app_text(&self, app: &str, what: &str, xliff: &str) -> Result<Option<String>, Signal> {
        let Some(index) = self
            .engine
            .program
            .apps
            .iter()
            .position(|a| a.id.eq_ignore_ascii_case(app))
        else {
            return Ok(None);
        };
        self.app_translation(index, xliff, &|| what.to_string())
            .map_err(Signal::unsupported)
    }
}

/// Whether extension object `e` declares a `Caption` or `CaptionML` (`record_id_caption_shape` and
/// `extension_decides_caption`).
pub(crate) fn extension_declares_caption(e: &al_ir::Object) -> bool {
    e.properties
        .iter()
        .any(|(k, _)| k.eq_ignore_ascii_case("Caption") || k.eq_ignore_ascii_case("CaptionML"))
}

/// The positions in `heads` of the files for exactly `culture`, and of those whose language could not be read.
fn files_of_culture(heads: &[al_ir::TranslationFile], culture: &str) -> Vec<usize> {
    let of_culture = |f: &al_ir::TranslationFile| f.error.is_some() || f.target_language.eq_ignore_ascii_case(culture);
    (0..heads.len()).filter(|&i| of_culture(&heads[i])).collect()
}

/// Translation file `index` of app `a` for a read of unit `xliff`; `Err` says why it could not be read.
fn readable_file<'a>(a: &'a al_ir::AppInfo, index: usize, xliff: &str) -> Result<&'a al_ir::TranslationFile, String> {
    let file = consulted_file(a, index, xliff);
    match &file.error {
        Some(why) => Err(format!("the translation file {} could not be read: {why}", file.name)),
        None => Ok(file),
    }
}

/// The text unit `unit` gives (`None`: no unit, the source text stays). A unit without a state gives its target
/// (corpus:"LT TA Xliff Tests"/TA_Label_Text); one with any `state` gives it too, as ADR-053 decision 1 says, flagged until the corpus probe
/// TlTranslationCells.al TL_UnitForms_Dutch pins the states (assumption `xliff-unit-state`).
pub(crate) fn unit_text(unit: Option<(&str, &al_ir::UnitState)>) -> Result<Option<String>, String> {
    use al_builtins::assumptions::{Assumption, assume};
    Ok(unit.map(|(text, state)| {
        if *state != al_ir::UnitState::Absent {
            assume(Assumption::XliffUnitState);
        }
        text.to_string()
    }))
}

/// The XLIFF id of the caption of value `value` that object `owner` of kind `kind` (`Enum`, `EnumExtension`) declares.
fn enum_value_unit(kind: &str, owner: &str, value: &str) -> String {
    format!(
        "{} - {} - {}",
        al_ir::xliff_part(kind, owner),
        al_ir::xliff_part("EnumValue", value),
        al_ir::xliff_part("Property", "Caption")
    )
}

/// The XLIFF unit id of the caption of field `pos` of table `o` (`Table <table> - Field <field> - Property Caption`).
fn field_caption_unit(o: &al_ir::Object, t: &al_data::TableDef, pos: usize) -> String {
    field_unit(o, t, pos, "Caption")
}

/// The XLIFF unit id of the property `property` of field `pos` of table `o`.
fn field_unit(o: &al_ir::Object, t: &al_data::TableDef, pos: usize, property: &str) -> String {
    format!(
        "{} - {} - {}",
        al_ir::xliff_part("Table", &o.name),
        al_ir::xliff_part("Field", &t.fields[pos].name),
        al_ir::xliff_part("Property", property)
    )
}

fn refusal(what: &str, language: i32) -> String {
    format!("translations are not supported: {what} under GlobalLanguage {language} (the app ships a translation file)")
}
