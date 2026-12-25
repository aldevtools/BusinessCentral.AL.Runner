//! The caption of a table field that table extensions change in `modify(Field)`, for the members of a table (`al_sema::members`)
//! and for the linked table (`al_link`). `Caption` is the ENU entry of `CaptionML`: an extension replaces the languages it sets,
//! whichever of the two properties the table and the extension use, and the other languages stay.
//!
//! One extension with a `Caption` over a `Caption` is pinned:
//! corpus:"TableExt Field Modify"/TableExtModify_FieldCaption_AnswersTheExtensionsCaption. A `Caption` over none is handled alike
//! and not marked. A change where a `CaptionML` takes part, and several changes of one app, are measured in
//! corpus-pr2780:"TableExt Field Modify" and marked (`CaptionMerge`, assumption `field-caption-ml`). A caption that extensions of
//! several apps change is not measured: each property is replaced on its own, in the order the apps load, without a mark. Entry
//! point: `apply_caption_changes`.

/// How the caption of a field came about, as far as a reader has to know.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, PartialOrd, Ord, serde::Serialize, serde::Deserialize)]
pub enum CaptionMerge {
    /// The field's own caption, or a change that needs no assumption.
    #[default]
    Plain,
    /// Extensions of several apps change it: not measured, each property was replaced on its own.
    SeveralApps,
    /// Several extensions of one app set a `Caption`, and no `CaptionML` took part.
    SeveralCaptions,
    /// A `CaptionML` took part, also when only a `Caption` is left.
    WithCaptionMl,
}

impl CaptionMerge {
    /// Whether the caption is served under the assumption `field-caption-ml`.
    pub fn assumed(self) -> bool {
        matches!(self, Self::SeveralCaptions | Self::WithCaptionMl)
    }
}

/// One caption property a `modify` block sets.
pub struct CaptionChange<'a, A> {
    /// The app of the extension.
    pub app: A,
    pub field: &'a str,
    pub property: &'a str,
    pub value: &'a str,
}

/// Whether property `name` is one [`apply_caption_changes`] sets.
pub fn is_caption_property(name: &str) -> bool {
    name.eq_ignore_ascii_case("Caption") || name.eq_ignore_ascii_case("CaptionML")
}

/// Puts the extensions of a table, which stand app by app, in the order their captions apply: ascending object id in each app, so
/// the highest id stands (corpus-pr2780:"TableExt Field Modify"/TableExtModify_CaptionOfSeveralExtensions_Three).
pub fn sort_for_captions<T, A: PartialEq>(extensions: &mut [T], app: impl Fn(&T) -> A, id: impl Fn(&T) -> Option<u32>) {
    for run in extensions.chunk_by_mut(|a, b| app(a) == app(b)) {
        run.sort_by_key(&id);
    }
}

/// Applies `changes`, sorted by [`sort_for_captions`], to `fields`: `name` gives a field's name, `state` its properties and its mark.
/// The first field of a name takes a change.
pub fn apply_caption_changes<F, A: PartialEq>(
    fields: &mut [F],
    changes: &[CaptionChange<'_, A>],
    name: impl Fn(&F) -> &str,
    state: impl Fn(&mut F) -> (&mut Vec<(String, String)>, &mut CaptionMerge),
) {
    for change in changes {
        let same_field = |c: &&CaptionChange<'_, A>| c.field.eq_ignore_ascii_case(change.field);
        let Some(f) = fields.iter_mut().find(|f| name(f).eq_ignore_ascii_case(change.field)) else {
            continue;
        };
        let name = name(f).to_string();
        let (properties, merge) = state(f);
        if changes.iter().filter(same_field).any(|c| c.app != change.app) {
            replace_property(properties, change.property, change.value);
            *merge = CaptionMerge::SeveralApps;
            continue;
        }
        let several = changes.iter().filter(same_field).count() > 1;
        let merged = match set_caption(properties, &name, change.property, change.value) {
            true => CaptionMerge::WithCaptionMl,
            false if several => CaptionMerge::SeveralCaptions,
            false => CaptionMerge::Plain,
        };
        *merge = (*merge).max(merged);
    }
}

/// Sets `property` and leaves the other caption property as it is.
fn replace_property(properties: &mut Vec<(String, String)>, property: &str, value: &str) {
    match properties.iter_mut().find(|(k, _)| k.eq_ignore_ascii_case(property)) {
        Some(slot) => slot.1 = value.to_string(),
        None => properties.push((property.to_string(), value.to_string())),
    }
}

/// Sets `Caption` or `CaptionML` in a field's `properties`, which keep one of the two: `CaptionML` where an entry of another language
/// is left. A field without a caption has its name as the ENU entry
/// (corpus-pr2780:"TableExt Field Modify"/TableExtModify_CaptionMLWithoutEnu_FieldTableAndPageControl, `noneThenDeu`).
/// Returns whether a `CaptionML` took part.
fn set_caption(properties: &mut Vec<(String, String)>, field: &str, property: &str, value: &str) -> bool {
    let mut take = |p: &str| {
        let at = properties.iter().position(|(k, _)| k.eq_ignore_ascii_case(p))?;
        Some(properties.remove(at).1)
    };
    let (old_caption, old_ml) = (take("Caption"), take("CaptionML"));
    let sets_caption = property.eq_ignore_ascii_case("Caption");
    let ml_took_part = !sets_caption || old_ml.is_some();
    let new = if sets_caption {
        enu_entry(value)
    } else {
        value.to_string()
    };
    let old = (old_ml.or(old_caption.as_deref().map(enu_entry)))
        .unwrap_or_else(|| format!("ENU = '{}'", field.replace('\'', "''")));
    let kept: Vec<&str> = (entries(&old).into_iter())
        .filter(|(language, _)| !entries(&new).iter().any(|(l, _)| l.eq_ignore_ascii_case(language)))
        .map(|(_, entry)| entry)
        .collect();
    properties.push(if sets_caption && kept.is_empty() {
        ("Caption".to_string(), value.to_string())
    } else {
        (
            "CaptionML".to_string(),
            [&[new.as_str()], &kept[..]].concat().join(", "),
        )
    });
    ml_took_part
}

/// The `CaptionML` entry a `Caption` text stands for, without the `Comment` or `Locked` after the literal.
fn enu_entry(caption: &str) -> String {
    format!("ENU = {}", parts(caption).next().unwrap_or_default().trim())
}

/// The entries of an ML text: the language and the whole entry.
fn entries(ml: &str) -> Vec<(&str, &str)> {
    parts(ml)
        .filter_map(|entry| Some((entry.split_once('=')?.0.trim(), entry.trim())))
        .collect()
}

/// The parts of `text` between the commas outside single quotes.
fn parts(text: &str) -> impl Iterator<Item = &str> {
    let mut quoted = false;
    text.split(move |c| {
        quoted ^= c == '\'';
        c == ',' && !quoted
    })
}

#[cfg(test)]
mod tests {
    use super::{CaptionChange, CaptionMerge, apply_caption_changes, sort_for_captions};

    /// A field: its name, its properties and its mark.
    type Field = (&'static str, Vec<(String, String)>, CaptionMerge);

    fn apply(old: &[(&str, &str)], changes: &[(u8, &str, &str, &str)]) -> (String, CaptionMerge) {
        let old = old.iter().map(|(k, v)| (k.to_string(), v.to_string())).collect();
        let changes: Vec<_> = (changes.iter())
            .map(|&(app, field, property, value)| CaptionChange {
                app,
                field,
                property,
                value,
            })
            .collect();
        let mut fields: [Field; 1] = [("F's", old, CaptionMerge::Plain)];
        apply_caption_changes(&mut fields, &changes, |f| f.0, |f| (&mut f.1, &mut f.2));
        let shown: Vec<_> = fields[0].1.iter().map(|(k, v)| format!("{k}: {v}")).collect();
        (shown.join("; "), fields[0].2)
    }

    #[test]
    fn an_extension_replaces_the_languages_it_sets_and_keeps_the_others() {
        let both = [("CaptionML", "ENU = 'a, b', DEU = 'c'")];
        for (old, name, value, want, assumed) in [
            (
                &[("Caption", "'a'")][..],
                "Caption",
                "'x', Locked = true",
                "Caption: 'x', Locked = true",
                false,
            ),
            (&[], "Caption", "'x'", "Caption: 'x'", false),
            (
                &[("Caption", "'a', Comment = 'n'")],
                "captionml",
                "DEU = 'x'",
                "CaptionML: DEU = 'x', ENU = 'a'",
                true,
            ),
            (
                &[("Caption", "'a'")],
                "CaptionML",
                "ENU = 'x'",
                "CaptionML: ENU = 'x'",
                true,
            ),
            (&[("CaptionML", "ENU = 'a'")], "Caption", "'x'", "Caption: 'x'", true),
            (
                &both,
                "Caption",
                "'x', Comment = 'n'",
                "CaptionML: ENU = 'x', DEU = 'c'",
                true,
            ),
            (&both, "CaptionML", "enu = 'x'", "CaptionML: enu = 'x', DEU = 'c'", true),
            (
                &both,
                "CaptionML",
                "DEU = 'x'",
                "CaptionML: DEU = 'x', ENU = 'a, b'",
                true,
            ),
            (
                &[],
                "CaptionML",
                "DEU = 'x'",
                "CaptionML: DEU = 'x', ENU = 'F''s'",
                true,
            ),
            (
                &[("CaptionML", "DEU = 'a'")],
                "CaptionML",
                "DEU = 'x'",
                "CaptionML: DEU = 'x'",
                true,
            ),
        ] {
            assert_eq!(
                apply(old, &[(1, "f's", name, value)]),
                (
                    want.to_string(),
                    if assumed {
                        CaptionMerge::WithCaptionMl
                    } else {
                        CaptionMerge::Plain
                    }
                ),
                "{name} = {value}"
            );
        }
    }

    #[test]
    fn the_last_of_several_changes_stands_and_the_field_is_marked() {
        let changes = [
            (1, "F's", "Caption", "'x'"),
            (1, "G", "Caption", "'g'"),
            (1, "f's", "Caption", "'y'"),
        ];
        assert_eq!(
            apply(&[("Caption", "'a'")], &changes),
            ("Caption: 'y'".to_string(), CaptionMerge::SeveralCaptions)
        );
    }

    #[test]
    fn the_changes_of_several_apps_replace_each_property_on_its_own() {
        let changes = [
            (1, "F's", "Caption", "'x'"),
            (2, "f's", "captionml", "ENU = 'y'"),
            (2, "G", "Caption", "'g'"),
        ];
        assert_eq!(
            apply(&[("CaptionML", "ENU = 'a', DEU = 'b'")], &changes),
            (
                "CaptionML: ENU = 'y'; Caption: 'x'".to_string(),
                CaptionMerge::SeveralApps
            )
        );
    }

    #[test]
    fn the_extensions_of_an_app_are_sorted_by_id_and_the_apps_stay() {
        let mut extensions = [("b", 7), ("b", 5), ("a", 9), ("a", 1)];
        sort_for_captions(&mut extensions, |e| e.0, |e| Some(e.1));
        assert_eq!(extensions, [("b", 5), ("b", 7), ("a", 1), ("a", 9)]);
    }
}
