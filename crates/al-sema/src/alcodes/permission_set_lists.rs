//! AL0261 and AL0740 for the `IncludedPermissionSets` and `ExcludedPermissionSets` lists of a permission set and a permission
//! set extension (al-runner issue 10439). Measured on BC 27.5, 28.5 and 29.0 (the same on all three; must-not-compile cases
//! 4020-4027 of corpus pull request 2029, assumption-free: the compiler's own answer):
//! - AL0261 `The identifier 'X' can only be specified in the list once.` for every occurrence of a name that a list names more
//!   than once, the text as written there, names compared without case (4020, 4021 for an extension of another app's set, 4023
//!   three occurrences, 4024 two spellings, 4025 `ExcludedPermissionSets`, 4026 two names each twice);
//! - AL0740 `The permission set 'X' cannot be excluded and included in the same permission set.` once for the include and once
//!   for the exclude of the same set, with the name the set is declared with (4022, 4027).
//!
//! Judged only where the answer is measured: a set with a name in both lists and a name repeated in a list gets neither code
//! (the compiler's count of AL0740 there is not pinned), an AL0740 name is judged only for a set the workspace declares once
//! (the declared spelling is the text), a name with a namespace qualifier in a list is not judged, and the
//! `ExcludedPermissionSets` of an extension is AL0124's (not judged here).

use super::member_order::Unread;
use super::{offset_of, push};
use crate::workspace::{Diagnostic, ObjKind, Workspace};
use al_syntax::ast;

/// One entry of a list: the name as written (unquoted) and the property that holds it.
struct Entry {
    written: String,
    at: usize,
}

/// The entries of the property `name` of `obj`, or `None` when the list is not judged (a qualified name or an odd quote).
fn entries(obj: &ast::Object, unread: &Unread, name: &str) -> Option<Vec<Entry>> {
    let mut out = Vec::new();
    for p in obj
        .properties()
        .filter(|p| p.name().eq_ignore_ascii_case(name) && !unread.covers(p.syntax()))
    {
        let value = p.value_text();
        let at = offset_of(p.syntax());
        let (mut start, mut quoted) = (0, false);
        let mut cuts: Vec<&str> = Vec::new();
        for (i, c) in value.char_indices() {
            match c {
                '"' => quoted = !quoted,
                ',' if !quoted => {
                    cuts.push(&value[start..i]);
                    start = i + 1;
                }
                _ => {}
            }
        }
        cuts.push(&value[start..]);
        for raw in cuts {
            let raw = raw.trim();
            let written = match raw.strip_prefix('"').and_then(|r| r.strip_suffix('"')) {
                Some(inner) if !inner.contains('"') => inner.to_string(),
                None if !raw.contains('"') && !raw.contains('.') => raw.to_string(),
                _ => return None,
            };
            if written.is_empty() {
                return None;
            }
            out.push(Entry { written, at });
        }
    }
    Some(out)
}

fn repeats(list: &[Entry]) -> bool {
    list.iter()
        .enumerate()
        .any(|(i, e)| list[..i].iter().any(|o| o.written.eq_ignore_ascii_case(&e.written)))
}

/// AL0261 and AL0740 for the lists of object `oi` (see the module).
pub(super) fn check(ws: &Workspace, oi: usize, obj: &ast::Object, unread: &Unread, out: &mut Vec<Diagnostic>) {
    let kind = ws.objects[oi].kind;
    if !matches!(kind, ObjKind::PermissionSet | ObjKind::PermissionSetExtension) {
        return;
    }
    let file = ws.objects[oi].file;
    let Some(included) = entries(obj, unread, "IncludedPermissionSets") else {
        return;
    };
    let excluded = if kind == ObjKind::PermissionSet {
        match entries(obj, unread, "ExcludedPermissionSets") {
            Some(e) => e,
            None => return,
        }
    } else {
        Vec::new()
    };
    let both = |a: &Entry| excluded.iter().any(|b| b.written.eq_ignore_ascii_case(&a.written));
    let included_and_excluded = included.iter().any(both);
    let repeated = repeats(&included) || repeats(&excluded);
    if repeated && included_and_excluded {
        return;
    }
    if repeated {
        for list in [&included, &excluded] {
            for e in list.iter().filter(|e| {
                list.iter()
                    .filter(|o| o.written.eq_ignore_ascii_case(&e.written))
                    .count()
                    > 1
            }) {
                let message = format!("The identifier '{}' can only be specified in the list once.", e.written);
                push(out, ws, file, e.at, "AL0261", message);
            }
        }
        return;
    }
    for e in included.iter().filter(|e| both(e)) {
        let mut sets = ws
            .objects
            .iter()
            .filter(|o| o.kind == ObjKind::PermissionSet && o.name.eq_ignore_ascii_case(&e.written));
        let (Some(set), None) = (sets.next(), sets.next()) else {
            continue;
        };
        let excl = excluded.iter().find(|b| b.written.eq_ignore_ascii_case(&e.written));
        let message = format!(
            "The permission set '{}' cannot be excluded and included in the same permission set.",
            set.name
        );
        push(out, ws, file, e.at, "AL0740", message.clone());
        push(out, ws, file, excl.map_or(e.at, |b| b.at), "AL0740", message);
    }
}

#[cfg(test)]
mod tests {
    use super::super::tests::code_messages;

    const BASE: &str = "permissionset 50001 \"Target\" { Assignable = true; }\n";

    fn set(body: &str) -> String {
        format!("{BASE}permissionset 50002 \"S\" {{ Assignable = true; {body} }}")
    }

    fn texts(src: &str) -> Vec<String> {
        code_messages(&[src])
    }

    #[test]
    fn a_name_twice_in_one_list_is_al0261_per_occurrence() {
        let t = texts(&set("IncludedPermissionSets = \"Target\", \"target\";"));
        assert_eq!(
            t,
            vec![
                "AL0261 The identifier 'Target' can only be specified in the list once.",
                "AL0261 The identifier 'target' can only be specified in the list once.",
            ]
        );
        let three = texts(&set("ExcludedPermissionSets = \"Target\", \"Target\", \"Target\";"));
        assert_eq!(three.len(), 3);
        assert!(three.iter().all(|m| m.starts_with("AL0261 ")));
    }

    #[test]
    fn an_extension_list_with_a_name_twice_is_al0261() {
        let src = format!(
            "{BASE}permissionsetextension 50003 \"E\" extends \"Target\" {{ IncludedPermissionSets = \"Target\", \"Target\"; }}"
        );
        assert_eq!(texts(&src).len(), 2);
    }

    #[test]
    fn a_name_in_both_lists_is_al0740_with_the_declared_spelling() {
        let t = texts(&set(
            "IncludedPermissionSets = \"target\"; ExcludedPermissionSets = \"TARGET\";",
        ));
        let want = "AL0740 The permission set 'Target' cannot be excluded and included in the same permission set.";
        assert_eq!(t, vec![want, want]);
    }

    #[test]
    fn the_shapes_the_compiler_answer_is_not_measured_for_get_no_diagnostic() {
        // A repeat beside a name in both lists (the AL0740 count differs from one per property).
        let mixed = set("IncludedPermissionSets = \"Target\", \"Target\"; ExcludedPermissionSets = \"Target\";");
        assert!(texts(&mixed).is_empty());
        // An AL0740 name that is not a set of the workspace, a qualified name.
        let dependency = "permissionset 50002 \"S\" { Assignable = true; IncludedPermissionSets = \"D365 BASIC\"; ExcludedPermissionSets = \"D365 BASIC\"; }";
        assert!(texts(dependency).is_empty());
        assert!(texts(&set("IncludedPermissionSets = A.Target, A.Target;")).is_empty());
        // Two different names, and the same name once in each of two objects.
        assert!(texts(&set("IncludedPermissionSets = \"Target\", \"S\";")).is_empty());
    }
}
