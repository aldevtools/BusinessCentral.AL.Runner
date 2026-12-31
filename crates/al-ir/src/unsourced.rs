//! The objects of dependency packages that carry no AL source: type, name and id from their `SymbolReference.json`
//! (ADR-013, amendment 2026-12-26). Nothing else of such a package is known; its app stays a missing dependency.

use serde::{Deserialize, Serialize};

use crate::ObjKind;

/// Why a use of the object `id` of `kind`, which the packages `by` declare, cannot be answered.
pub fn skipped_declares(kind: &str, id: i64, name: &str, by: &str) -> String {
    format!(
        "{kind} object {id} \"{name}\" is in no app that was loaded: the skipped dependency {by} declares it, and no package with its AL source was found"
    )
}

#[derive(Debug, Clone, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct UnsourcedObjects {
    pub packages: Vec<UnsourcedPackage>,
    /// The dependencies whose objects nobody can list (no package at all, or none that can be read), as
    /// `` `Name` by Publisher ``. They are not packages that declare nothing.
    pub unlisted: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct UnsourcedPackage {
    pub app_id: String,
    pub name: String,
    pub publisher: String,
    pub objects: Vec<UnsourcedObject>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct UnsourcedObject {
    pub kind: ObjKind,
    /// Dot-separated; empty for the global namespace.
    pub namespace: String,
    pub name: String,
    pub id: i32,
}

impl UnsourcedObject {
    /// Whether this object is named `name` in `namespace`, both lower-cased; an empty namespace is any.
    fn answers_to(&self, name: &str, namespace: &str) -> bool {
        self.name.to_lowercase() == name && (namespace.is_empty() || self.namespace.to_lowercase() == namespace)
    }
}

impl UnsourcedObjects {
    pub fn is_empty(&self) -> bool {
        self.packages.is_empty() && self.unlisted.is_empty()
    }

    /// The one object of `kind` that `parts` (`Name`, or namespace segments and the name) means, with its package.
    /// `None` when no package declares it, and when more than one object does: it is then not known which is meant.
    pub fn resolve(&self, kind: ObjKind, parts: &[String]) -> Option<(&UnsourcedPackage, &UnsourcedObject)> {
        let mut found = self.declaring(kind, parts);
        let first = found.next()?;
        found.next().is_none().then_some(first)
    }

    /// [`Self::resolve`] as code of an app sees it: the package must be one of `dependencies`, the app ids that the app
    /// and the apps it depends on declare a dependency on.
    pub fn resolve_for<'d>(
        &self,
        kind: ObjKind,
        parts: &[String],
        dependencies: impl IntoIterator<Item = &'d String>,
    ) -> Option<(&UnsourcedPackage, &UnsourcedObject)> {
        let found = self.resolve(kind, parts)?;
        dependencies
            .into_iter()
            .any(|d| d.eq_ignore_ascii_case(&found.0.app_id))
            .then_some(found)
    }

    /// The packages that declare an object for which `wanted` holds, as `` `Name` by Publisher ``; `None` when none does.
    pub fn declarers(&self, wanted: impl Fn(&UnsourcedObject) -> bool) -> Option<String> {
        let names: Vec<String> = self
            .packages
            .iter()
            .filter(|p| p.objects.iter().any(&wanted))
            .map(|p| format!("`{}` by {}", p.name, p.publisher))
            .collect();
        (!names.is_empty()).then(|| names.join(" and "))
    }

    /// The name of the first object for which `wanted` holds.
    pub fn name_of(&self, wanted: impl Fn(&UnsourcedObject) -> bool) -> Option<&str> {
        let mut objects = self.packages.iter().flat_map(|p| &p.objects);
        objects.find(|o| wanted(o)).map(|o| o.name.as_str())
    }

    /// Every object of `kind` that `parts` may mean.
    pub fn declaring<'a>(
        &'a self,
        kind: ObjKind,
        parts: &[String],
    ) -> impl Iterator<Item = (&'a UnsourcedPackage, &'a UnsourcedObject)> {
        let (name, namespace) = match parts.split_last() {
            Some((name, namespace)) => (name.to_lowercase(), namespace.join(".").to_lowercase()),
            None => Default::default(),
        };
        self.packages
            .iter()
            .flat_map(|p| p.objects.iter().map(move |o| (p, o)))
            .filter(move |(_, o)| o.kind == kind && o.answers_to(&name, &namespace))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A package no app of the asking code depends on does not answer for it.
    #[test]
    fn an_object_resolves_only_through_a_declared_dependency() {
        let objects = vec![UnsourcedObject {
            kind: ObjKind::Codeunit,
            namespace: String::new(),
            name: "Events".into(),
            id: 50340,
        }];
        let unsourced = UnsourcedObjects {
            unlisted: Vec::new(),
            packages: vec![UnsourcedPackage {
                app_id: "AAAA".into(),
                name: "Vendor".into(),
                publisher: "Vendor".into(),
                objects,
            }],
        };
        let id = |declared: &[String]| {
            let found = unsourced.resolve_for(ObjKind::Codeunit, &["events".into()], declared);
            found.map(|(_, o)| o.id)
        };
        assert_eq!(id(&["aaaa".into()]), Some(50340));
        assert_eq!(id(&["bbbb".into()]), None);
    }
}
