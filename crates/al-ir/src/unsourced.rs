//! The objects of dependency packages that carry no AL source: type, name and id from their `SymbolReference.json`
//! (ADR-013, amendment 2026-12-26). Nothing else of such a package is known; its app stays a missing dependency.

use serde::{Deserialize, Serialize};

use crate::ObjKind;

#[derive(Debug, Clone, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct UnsourcedObjects {
    pub packages: Vec<UnsourcedPackage>,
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

impl UnsourcedObjects {
    pub fn is_empty(&self) -> bool {
        self.packages.is_empty()
    }

    /// The one object of `kind` that `parts` (`Name`, or namespace segments and the name) means, with its package.
    /// `None` when no package declares it, and when more than one object does: it is then not known which is meant.
    pub fn resolve(&self, kind: ObjKind, parts: &[String]) -> Option<(&UnsourcedPackage, &UnsourcedObject)> {
        let mut found = self.declaring(kind, parts);
        let first = found.next()?;
        found.next().is_none().then_some(first)
    }

    /// Every object of `kind` that `parts` may mean, for messages.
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
            .filter(move |(_, o)| {
                o.kind == kind
                    && o.name.to_lowercase() == name
                    && (namespace.is_empty() || o.namespace.to_lowercase() == namespace)
            })
    }
}
