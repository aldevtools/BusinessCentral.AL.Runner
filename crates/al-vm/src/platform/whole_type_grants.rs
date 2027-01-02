//! The rows a grant on a whole object type (`table * = X`) has in Metadata Permission, Expanded Permission and Permission:
//! one row with Object ID 0 per grant, never one row per object.
//!
//! Entry point: [`rows`]. Pinned by corpus:"PERM Wildcard Grant Rows" (the cells are cited at each rule) and, for `page * = X`
//! in Metadata Permission, by corpus:"LT CO Permission Leads"/WildcardPagePermission_MetadataPermissionRows_CO. A set outside
//! the measured shapes gets no rows here, and the read keeps the refusal of `permissions::parse_grants`.

use super::objects::{prop, truthy};
use super::permissions::{Grant, GrantTable, parse_grants_with, parse_mask, split_entries};

/// A level the corpus did not measure: a read that counts or finds the row is answered, a read of the level is refused.
pub(super) const UNMEASURED: u8 = 3;

pub(super) const UNMEASURED_WHY: &str = "the permission of an object named beside a grant on its whole object type, in a \
     combination of levels that is not pinned (al-runner issue 8032)";

/// The rows of one permission set that grants whole object types.
pub(super) struct WholeTypeRows {
    /// Metadata Permission: every grant as it is declared.
    declared: Vec<Grant>,
    /// Expanded Permission and Permission: a named object also has the levels of the grant on its whole type.
    merged: Vec<Grant>,
}

impl WholeTypeRows {
    pub(super) fn of(&self, which: GrantTable) -> Vec<Grant> {
        match which {
            GrantTable::Metadata => self.declared.clone(),
            GrantTable::Expanded | GrantTable::Legacy => self.merged.clone(),
        }
    }
}

/// The rows of `o` when it is a set of a measured shape that grants a whole object type; `None` for every other set.
///
/// The measured sets are assignable, include and exclude no set and have no permission set extension (`extended`). They
/// grant one object type as a whole or all eight, each with a row of its own, so any number of types is served.
pub(super) fn rows<O: al_ir::ObjectInfo + ?Sized>(
    o: &O,
    ids: &dyn Fn(al_ir::ObjKind, &str) -> Result<u32, String>,
    extended: bool,
) -> Option<WholeTypeRows> {
    if extended
        || !prop(o, "Assignable").is_some_and(truthy)
        || prop(o, "IncludedPermissionSets").is_some()
        || prop(o, "ExcludedPermissionSets").is_some()
    {
        return None;
    }
    let whole = whole_types(prop(o, "Permissions")?)?;
    let mut read_above = crate::permissions::Wildcards::default();
    let named = parse_grants_with(o, ids, Some(&mut read_above), None).ok()?;
    let mut merged = whole.clone();
    for g in &named {
        merged.push(beside_whole_type(g, &whole)?);
    }
    let declared = whole.into_iter().chain(named).collect();
    Some(WholeTypeRows { declared, merged })
}

/// The grants on a whole object type, each with Object ID 0. `None` when there is none, when one is not measured, or when
/// two name the same type.
fn whole_types(permissions: &str) -> Option<Vec<Grant>> {
    let mut out: Vec<Grant> = Vec::new();
    for entry in split_entries(permissions) {
        let (head, mask) = entry.rsplit_once('=')?;
        let (kind_word, name) = head.trim().split_once(char::is_whitespace)?;
        if name.trim() != "*" {
            continue;
        }
        let grant = Grant {
            kind: object_type(kind_word)?,
            id: 0,
            level: parse_mask(mask)?,
        };
        if !measured(&grant) || out.iter().any(|g| g.kind == grant.kind) {
            return None;
        }
        out.push(grant);
    }
    (!out.is_empty()).then_some(out)
}

/// The "Object Type" ordinal of each type (corpus:"PERM Wildcard Grant Rows"/Rows_WAll has all eight in one set).
fn object_type(word: &str) -> Option<i32> {
    Some(match word.to_ascii_lowercase().as_str() {
        "tabledata" => 0,
        "table" => 1,
        "report" => 3,
        "codeunit" => 5,
        "xmlport" => 6,
        "page" => 8,
        "query" => 9,
        "system" => 10,
        _ => return None,
    })
}

/// `RIMD` (corpus:"PERM Wildcard Grant Rows"/Rows_WData) and `rimd` (corpus:"PERM Wildcard Grant Rows"/Rows_WInd) on
/// `tabledata`, `X` on every other type (corpus:"PERM Wildcard Grant Rows"/Rows_WAll).
fn measured(g: &Grant) -> bool {
    match g.kind {
        0 => g.level == [1, 1, 1, 1, 0] || g.level == [2, 2, 2, 2, 0],
        _ => g.level == [0, 0, 0, 0, 1],
    }
}

/// A named grant as Expanded Permission and Permission show it beside the grants in `whole`; `None` when the corpus has no
/// such combination. One of another object type stays as declared (corpus:"PERM Wildcard Grant Rows"/Rows_MixTable,
/// `tabledata` beside `table *`).
fn beside_whole_type(named: &Grant, whole: &[Grant]) -> Option<Grant> {
    let mut shown = named.clone();
    if let Some(w) = whole.iter().find(|w| w.kind == named.kind) {
        for (own, all) in shown.level.iter_mut().zip(w.level) {
            *own = match (*own, all) {
                (0, 0) => 0,
                // `R` beside `RIMD` is `RIMD` (corpus:"PERM Wildcard Grant Rows"/Rows_WMixData), `X` beside `X` is `X`
                // (corpus:"PERM Wildcard Grant Rows"/Rows_MixTable).
                (0 | 1, 1) => 1,
                // `x` beside `X`: corpus:"PERM Wildcard Grant Rows"/Rows_WMixCu counts the row and does not read it.
                (2, 1) if named.kind != 0 => UNMEASURED,
                _ => return None,
            };
        }
    }
    Some(shown)
}
