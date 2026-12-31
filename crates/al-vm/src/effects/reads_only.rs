//! Whether evaluating an expression runs no AL code and changes nothing, so that it can be read twice (the early and the
//! late read of a report column, `reports/late_columns.rs`). It may raise an error.
//!
//! Narrower than the walk of [`crate::Engine::lasting_effect`], which follows calls and lets a run write what dies with
//! it. Both take the builtins from the lists of `effects.rs`.

use super::plain_builtin;
use al_builtins::builtin_id::{BuiltinId, ids};
use al_ir::{Arg, Expr, Place, SetElem};

/// The methods of the lists of `effects.rs` that change a variable, a record variable or a setting. A method that reads or
/// sets by its number of arguments counts as one that sets. The time of day is here too: two reads give two values.
const NOT_THE_SAME_TWICE: &[&str] = &[
    "Ascending",
    "AutoFormatWriterGuard",
    "CalcFields",
    "CalcSums",
    "Clear",
    "CopyFilter",
    "CopyFilters",
    "CurrentDateTime",
    "FilterGroup",
    "Find",
    "FindFirst",
    "FindLast",
    "FindSet",
    "Get",
    "GetBySystemId",
    "GlobalLanguage",
    "Init",
    "Next",
    "Reset",
    "Time",
    "WindowsLanguage",
];

fn builtin_reads_only(id: BuiltinId) -> bool {
    // The name of the current company is a value too; the CaptionClass walk does not take it.
    if id == ids::COMPANYPROPERTY_DISPLAYNAME_1 {
        return true;
    }
    let base = id.written_base();
    let method = base.method();
    plain_builtin(id)
        && !["Set", "Evaluate"].iter().any(|p| method.starts_with(p))
        && !NOT_THE_SAME_TWICE.contains(&method)
}

/// Whether evaluating `e` runs no AL code and changes nothing.
pub(crate) fn reads_only(e: &Expr) -> bool {
    match e {
        Expr::Const(_) => true,
        Expr::Load(p) => place_reads_only(p, reads_only),
        Expr::Unary(_, a) | Expr::Convert(_, a) | Expr::FieldOf(a, _) => reads_only(a),
        Expr::Binary(_, a, b) | Expr::CharAt(a, b) => reads_only(a) && reads_only(b),
        Expr::Ternary(c, a, b) => reads_only(c) && reads_only(a) && reads_only(b),
        Expr::In(a, set) => {
            reads_only(a)
                && set.iter().all(|s| match s {
                    SetElem::One(e) => reads_only(e),
                    SetElem::Range(a, b) => a.iter().chain(b.iter()).all(|e| reads_only(e)),
                })
        }
        Expr::Builtin { id, receiver, args, .. } => {
            builtin_reads_only(*id)
                && receiver.iter().map(|r| &**r).chain(args).all(|a| match a {
                    Arg::Value(e) => reads_only(e),
                    Arg::Ref(p) => place_reads_only(p, reads_only),
                })
        }
        _ => false,
    }
}

/// Whether reading `p` runs no AL code: a variable or a field, with array indexes that `index` accepts.
pub(crate) fn place_reads_only(p: &Place, index: fn(&Expr) -> bool) -> bool {
    match p {
        Place::Local(_) | Place::Global(_) | Place::BaseGlobal(_) | Place::ExtGlobal(..) => true,
        Place::RecGlobal(p, ..) | Place::Field(p, _) => place_reads_only(p, index),
        Place::Index(p, at) => place_reads_only(p, index) && at.iter().all(index),
    }
}

#[cfg(test)]
mod tests {
    use super::builtin_reads_only;
    use al_builtins::builtin_id::BuiltinId;

    #[test]
    fn only_builtins_that_change_nothing_can_be_read_twice() {
        for name in [
            "System.TranslatedText#1",
            "System.Format#1",
            "Text.StrSubstNo#1",
            "Record.FieldCaption#1",
            "Record.GetFilters#1",
            "CompanyProperty.DisplayName#1",
        ] {
            assert!(builtin_reads_only(BuiltinId::must(name)), "{name}");
        }
        for name in [
            "System.Evaluate#1",
            "System.EvaluateNumber#1",
            "System.Clear#1",
            "System.GlobalLanguage#1",
            "System.CurrentDateTime#1",
            "System.Random#1",
            "Record.Get#1",
            "Record.SetRange#1",
            "Record.Next#1",
            "Record.CalcFields#1",
            "Record.Insert#1",
            "Database.Commit#1",
        ] {
            assert!(!builtin_reads_only(BuiltinId::must(name)), "{name}");
        }
    }
}
