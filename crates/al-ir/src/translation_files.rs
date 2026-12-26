//! The translation files of an app (`Translations/<name>.xlf`, ADR-053 step 2) and the ids of their units. Entry points:
//! [`TranslationFile::unit`], [`TranslationSource`], [`xliff_hash`].

use crate::ObjKind;
use serde::{Deserialize, Serialize};

/// Reads the translation files of an app's package or folder when a translated read needs them (ADR-053 step 2): the BE
/// Base Application's nl-BE file is 80 MB with 130 000 units, so a run reads a file only on its first translated read, and a
/// run in 1033 reads none. The front end that loaded the app supplies it (core crates do no OS access, ADR-006).
pub trait TranslationSource: Send + Sync {
    /// The translation files (`Translations/*.xlf`, not `*.g.xlf`), sorted by name, without units: name, the target language
    /// of the file's header, and why the header could not be read.
    fn files(&self) -> &[TranslationFile];
    /// File `index` of [`Self::files`] with its units; `error` set when it could not be read.
    fn file(&self, index: usize) -> &TranslationFile;
    /// What the files hold, for a source whose content no other key holds (an app folder: the compile cache keys a folder
    /// by its AL files only). `None`: the key of what the source was read from already holds it (a package).
    fn identity(&self) -> Option<[u8; 32]> {
        None
    }
}

/// A [`TranslationSource`] as an app carries it: never serialized, never compared.
#[derive(Clone)]
pub struct TranslationSourceRef(pub std::sync::Arc<dyn TranslationSource>);

impl std::fmt::Debug for TranslationSourceRef {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("TranslationSourceRef")
    }
}

impl PartialEq for TranslationSourceRef {
    fn eq(&self, _: &Self) -> bool {
        true
    }
}

/// The `state` attribute of a unit's `<target>` (XLIFF 1.2), as far as a lookup tells states apart.
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub enum UnitState {
    /// No `state` attribute.
    #[default]
    Absent,
    /// `state="translated"`, as every unit of Microsoft's files.
    Translated,
    /// Any other state (`needs-translation`, `final`, ...), as written.
    Other(String),
}

/// One translation file of an app (`Translations/<name>.xlf`), ADR-053 step 2.
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct TranslationFile {
    /// Path relative to the app.
    pub name: String,
    /// Its `target-language` (`nl-BE`).
    pub target_language: String,
    /// `(XLIFF unit id, target)` of the units that give a text, sorted by id.
    pub units: Vec<(String, String)>,
    /// Why the file could not be read; its language then refuses every translated read.
    pub error: Option<String>,
    /// The `state` of each unit of `units`, in the same order; empty when no unit has one.
    #[serde(default)]
    pub states: Vec<UnitState>,
    /// The body has a form that BC reads and that the generated files of an app lack: a repeated unit id, markup inside a
    /// `<target>`, a second `<file>`, a second `<target>` or an `<alt-trans>` one. A read that consults such a file is flagged (assumption
    /// `xliff-irregular-body`).
    #[serde(default)]
    pub irregular: bool,
    /// BC drops the file, because the `<source>` of a unit holds an element: the reads go on as if the app did not ship it, and
    /// `units` is empty. These are the units it would give, sorted by id; a read that loses one is flagged (assumption
    /// `xliff-irregular-body`).
    #[serde(default)]
    pub dropped: Option<Vec<(String, String)>>,
    /// The [`xliff_hash`] of the `<source>` of each unit of `units`, in the same order; `None` for a unit without one.
    #[serde(default)]
    pub sources: Vec<Option<i64>>,
    /// The ids of the units of `units` (or `dropped`) without a `translate` attribute, sorted; empty for a generated file.
    #[serde(default)]
    pub without_translate: Vec<String>,
    /// The `original` of its `<file>`: the name of the app it was written for. Empty without one, and in a file read only up
    /// to its language.
    #[serde(default)]
    pub original: String,
}

impl TranslationFile {
    /// The target of unit `id`, when the file gives one.
    pub fn target(&self, id: &str) -> Option<&str> {
        self.unit(id).map(|(t, _)| t)
    }

    /// The target and the state of unit `id`, when the file gives a text for it.
    pub fn unit(&self, id: &str) -> Option<(&str, &UnitState)> {
        static ABSENT: UnitState = UnitState::Absent;
        let i = self.unit_index(id)?;
        Some((self.units[i].1.as_str(), self.states.get(i).unwrap_or(&ABSENT)))
    }

    /// The text of unit `id` that is lost because BC drops the file.
    pub fn lost(&self, id: &str) -> Option<&str> {
        let units = self.dropped.as_ref()?;
        let i = units.binary_search_by(|(k, _)| k.as_str().cmp(id)).ok()?;
        Some(units[i].1.as_str())
    }

    /// Whether unit `id` was written for the declared text `declared`: its `<source>` is that text.
    pub fn has_source(&self, id: &str, declared: &str) -> bool {
        let source = self.unit_index(id).and_then(|i| *self.sources.get(i)?);
        source == Some(xliff_hash(declared))
    }

    /// Whether the unit that gives the text of `id` has a `translate` attribute, as every unit of a generated file.
    pub fn has_translate(&self, id: &str) -> bool {
        self.without_translate.binary_search_by(|k| k.as_str().cmp(id)).is_err()
    }

    /// The position of unit `id` in `units`.
    fn unit_index(&self, id: &str) -> Option<usize> {
        self.units.binary_search_by(|(k, _)| k.as_str().cmp(id)).ok()
    }
}

/// The number the AL compiler writes for a name in the id of an XLIFF unit (`Codeunit 414859830 - NamedType 868134460`):
/// 32-bit FNV-1a over the name's UTF-16LE bytes, read as a signed number, plus 2147483647. Checked on the ids of al-runner
/// issue 5772 (`HelloLbl` 868134460, `ALR Labels` 414859830, `Rel` 2943620325, `Caption` 2879900210) and on about 2 800
/// units of Microsoft's generated `.g.xlf` files (BC 29, E-Document Core and others, checked locally).
pub fn xliff_hash(name: &str) -> i64 {
    let mut h: u32 = 0x811C_9DC5;
    for unit in name.encode_utf16() {
        for b in unit.to_le_bytes() {
            h ^= u32::from(b);
            h = h.wrapping_mul(0x0100_0193);
        }
    }
    i64::from(h as i32) + 2_147_483_647
}

/// `<kind> <hash of name>`, one part of an XLIFF unit id.
pub fn xliff_part(kind: &str, name: &str) -> String {
    format!("{kind} {}", xliff_hash(name))
}

/// The word the XLIFF id of a text of an object of kind `kind` starts with; `None` for a kind not mapped (its texts keep
/// the step 1 refusal).
pub fn xliff_object_kind(kind: ObjKind) -> Option<&'static str> {
    Some(match kind {
        ObjKind::Table => "Table",
        ObjKind::TableExtension => "TableExtension",
        ObjKind::Page => "Page",
        ObjKind::PageExtension => "PageExtension",
        ObjKind::Codeunit => "Codeunit",
        ObjKind::Report => "Report",
        ObjKind::ReportExtension => "ReportExtension",
        ObjKind::XmlPort => "XmlPort",
        ObjKind::Query => "Query",
        ObjKind::Enum => "Enum",
        ObjKind::EnumExtension => "EnumExtension",
        _ => return None,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_xliff_hash_gives_the_ids_of_issue_5772() {
        for (name, id) in [
            ("HelloLbl", 868_134_460),
            ("ALR Labels", 414_859_830),
            ("ALR Status", 2_458_498_293),
            ("Rel", 2_943_620_325),
            ("Caption", 2_879_900_210),
            ("OptionCaption", 62_802_879),
        ] {
            assert_eq!(xliff_hash(name), id, "{name}");
        }
        assert_eq!(
            format!(
                "{} - {}",
                xliff_part("Codeunit", "ALR Labels"),
                xliff_part("NamedType", "HelloLbl")
            ),
            "Codeunit 414859830 - NamedType 868134460"
        );
    }
}
