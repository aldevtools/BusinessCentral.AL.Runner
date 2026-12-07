//! The cells of TransferFields with a field declared ObsoleteState = Removed that a probe measured: the field keeps its
//! value and nothing raises. `recmeta.rs` `transfer_field` asks [`removed_pair_measured`] for the assumption entry of one
//! field move: `transferfields-removed-field` (corpus PR 1486), `transferfields-removed-source` (corpus PR 1743) or
//! `transferfields-removed-source-other-app` (corpus PR 1796, al-runner issue 6924). A cell is the removed side, the type
//! pair, the two arguments and how the apps of the tables and fields stand to each other ([`TransferApps`]).
//! Entry points: [`removed_pair_measured`], [`closed_own_enum`].

use al_builtins::assumptions::Assumption;
use al_builtins::value::RtType;

/// How the app of the target side stands to the app of the source side (tables or fields) in one field move.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum AppRel {
    Same,
    TargetDependsOnSource,
    SourceDependsOnTarget,
    Unrelated,
}

/// The apps of the two tables and of the two fields of one field move of TransferFields.
#[derive(Clone, Copy)]
pub(crate) struct TransferApps<'a> {
    /// The two tables are of one app, and that app declares both fields.
    pub(crate) one: bool,
    /// The app of the target table and of the source table.
    pub(crate) table_apps: (u32, u32),
    /// How the target table's app stands to the source table's app. Asked only by a cell that reads it.
    pub(crate) tables: &'a dyn Fn() -> AppRel,
    /// How the app that declares the target field stands to the app that declares the source field.
    pub(crate) fields: &'a dyn Fn() -> AppRel,
}

impl TransferApps<'_> {
    /// The app of the target table depends on the app of the source table, and so do the apps of the two fields.
    fn target_depends_on_source(&self) -> bool {
        (self.tables)() == AppRel::TargetDependsOnSource && (self.fields)() == AppRel::TargetDependsOnSource
    }
}

/// The assumption entry under which TransferFields leaves the target field as it was, with a field declared ObsoleteState =
/// Removed (`(source removed, target removed)`), or `None` for a cell no probe measured. Each cell is the type pair (with its Code lengths, Option members or Enum) and its SkipFieldsNotMatchingType
/// and InitPrimaryKeyFields, as measured, identical on BC 27.5, 28.5 and 29.0: nothing raises and the field keeps its value.
pub(crate) fn removed_pair_measured(
    removed: (bool, bool),
    (from, to): (&RtType, &RtType),
    args: (bool, bool),
    apps: TransferApps<'_>,
    measured_enum: impl Fn(u32, u32) -> bool,
) -> Option<Assumption> {
    let one_app = apps.one;
    if one_app && removed_pair_pr1486(removed, from, to, args) {
        Some(Assumption::TransferFieldsRemovedField)
    } else if one_app && removed == (true, false) && removed_source_pr1743(from, to, args, |e| measured_enum(e, apps.table_apps.0)) {
        Some(Assumption::TransferFieldsRemovedSource)
    } else if removed == (true, false) && removed_source_pr1796(from, to, args, apps) {
        Some(Assumption::TransferFieldsRemovedSourceOtherApp)
    } else if removed == (true, false) && removed_source_types(from, to, apps, |e| measured_enum(e, apps.table_apps.1)) {
        Some(Assumption::TransferFieldsRemovedSourceTypes)
    } else {
        None
    }
}

/// The cells corpus PR 1796 measured with a removed Boolean source field and a live target field
/// (record/transferfields-cross-app/TransferFieldsRemovedCrossApp.al on corpus master, assumption
/// transferfields-removed-source-other-app). `(Skip, InitPk)` as measured: default (false, true), InitPk false (false, false),
/// both true (true, true). The cells main skips without the removed field deciding (another kind of field across apps,
/// SkipFieldsNotMatchingType true) and the cells of PR 1486 and PR 1743 (Boolean into Integer in one app) are not listed.
fn removed_source_pr1796(from: &RtType, to: &RtType, args: (bool, bool), apps: TransferApps<'_>) -> bool {
    use RtType as T;
    match (from, to) {
        // Into a Boolean. One app: :604-616. The target's app depends on the source's: a table :562-574, a temporary
        // record :716-728, a removed field of a table extension :688-700.
        (T::Boolean, T::Boolean) => {
            matches!(args, (false, true) | (false, false) | (true, true))
                && (apps.one || apps.target_depends_on_source())
        }
        // One app, into a Code[5] (:632-644); with SkipFieldsNotMatchingType true main skips the field.
        (T::Boolean, T::Code(Some(5))) => apps.one && matches!(args, (false, true) | (false, false)),
        _ => false,
    }
}

/// The cells corpus PR 0 measured with a removed source field and a live target field of the same type
/// (record/transferfields-cross-app/TransferFieldsRemovedCrossApp2.al, assumption transferfields-removed-source-types, the
/// shapes PR 1796 lists as not measured). Every cell ran all four argument forms (default, `(Src, false)`, `(Src, true, true)`,
/// `(Src, false, true)`) with the same result, so the arguments are not read. A Boolean into a Boolean, by how the apps of the
/// tables and of the fields stand to each other (target, source): both of one app (the fields of another app's table
/// extensions included), the target's depending on the source's, the source's depending on the target's, neither depending on the
/// other, and the tables of the target's depending on the source's with the fields of one app (the target's table extension).
/// Every other type into the same type, the apps of the tables and of the fields of the target depending on the source's.
fn removed_source_types(
    from: &RtType,
    to: &RtType,
    apps: TransferApps<'_>,
    closed_enum: impl Fn(u32) -> bool,
) -> bool {
    use RtType as T;
    match (from, to) {
        (T::Boolean, T::Boolean) => {
            use AppRel::{Same, SourceDependsOnTarget as Sdt, TargetDependsOnSource as Tds, Unrelated};
            let fields = (apps.fields)();
            match (apps.tables)() {
                Same => fields == Same,
                Sdt => fields == Sdt,
                Unrelated => fields == Unrelated,
                Tds => matches!(fields, Same | Tds),
            }
        }
        (T::Integer, T::Integer)
        | (T::Decimal, T::Decimal)
        | (T::Date, T::Date)
        | (T::DateTime, T::DateTime)
        | (T::Code(Some(10)), T::Code(Some(10)))
        | (T::Text(Some(30)), T::Text(Some(30))) => apps.target_depends_on_source(),
        (T::Option(a), T::Option(b)) if a[..] == b[..] => apps.target_depends_on_source(),
        (T::Enum(a), T::Enum(b)) => a == b && closed_enum(*a) && apps.target_depends_on_source(),
        _ => false,
    }
}

/// The cells corpus PR 1486 measured (record/TransferFieldsRemovedField.al on corpus master d66ff75b).
fn removed_pair_pr1486(
    (source_removed, target_removed): (bool, bool),
    from: &RtType,
    to: &RtType,
    (skip, init_pk): (bool, bool),
) -> bool {
    use RtType as T;
    match (source_removed, target_removed) {
        // A removed target field: Boolean into Code[5], any Skip, InitPk true (:428, :468) and false (:448, :488), two table
        // extension fields :870-891; Integer into Integer, Skip false, InitPk true (:508) and false (:528); Text into Integer,
        // InitPk true, Skip false and true (:548, :568); Code[20] into Code[5], InitPk true, a value that fits and one too
        // long (:588, :608, :629).
        (false, true) => matches!(
            (from, to, skip, init_pk),
            (T::Boolean, T::Code(Some(5)), _, _)
                | (T::Integer, T::Integer, false, _)
                | (T::Text(_), T::Integer, _, true)
                | (T::Code(Some(20)), T::Code(Some(5)), _, true)
        ),
        // Both removed: Boolean into Code[5], InitPk true (:650, :670, :690).
        (true, true) => matches!((from, to, init_pk), (T::Boolean, T::Code(Some(5)), true)),
        // A removed source field: Boolean into a live Integer, InitPk true, or false with Skip true (:710, :733, :756);
        // Integer into a live Integer, InitPk true (:779, :802).
        (true, false) => matches!(
            (from, to, skip, init_pk),
            (T::Boolean, T::Integer, _, true)
                | (T::Boolean, T::Integer, true, false)
                | (T::Integer, T::Integer, _, true)
        ),
        (false, false) => false,
    }
}

/// The cells corpus PR 1743 measured with a removed source field and a live target field
/// (record/TransferFieldsRemovedOption.al, assumption transferfields-removed-source). `(Skip, InitPk)` as measured:
/// default (false, true), InitPk false (false, false), Skip (true, true), both (true, false).
fn removed_source_pr1743(
    from: &RtType,
    to: &RtType,
    (skip, init_pk): (bool, bool),
    measured_enum: impl Fn(u32) -> bool,
) -> bool {
    use RtType as T;
    let args = (skip, init_pk);
    match (from, to) {
        // The same members: every form (:347, :374, :401, :428, :455, :482).
        (T::Option(a), T::Option(b)) if a[..] == b[..] => true,
        // The source's members and one more: default, InitPk false, both (:509, :533, :557).
        (T::Option(a), T::Option(b)) if b.len() == a.len() + 1 && b[..a.len()] == a[..] => {
            matches!(args, (false, true) | (false, false) | (true, false))
        }
        // As many members, the first the same and every other of a name the source lacks (`None,Alpha,Beta` into
        // `None,Red,Blue`): default, InitPk false (:820, :844).
        (T::Option(a), T::Option(b)) if b.len() == a.len() && a.first() == b.first() && new_names(a, &b[1..]) => {
            matches!(args, (false, true) | (false, false))
        }
        // Into a Code[10]: default, InitPk false, both (:868, :892, :916).
        (T::Option(_), T::Code(Some(10))) => matches!(args, (false, true) | (false, false) | (true, false)),
        // The same Enum, as the probe's (`closed_own_enum`): every form (next to the Option, :347, :374, :401, :428;
        // alone, :766, :793).
        (T::Enum(a), T::Enum(b)) => a == b && measured_enum(*a),
        // Integer into Integer (:581) and Boolean into Integer (:605), InitPk false.
        (T::Integer | T::Boolean, T::Integer) => args == (false, false),
        _ => false,
    }
}

/// Whether each of `names` matches no member of `members` (names compare without case).
fn new_names(members: &[String], names: &[String]) -> bool {
    names
        .iter()
        .all(|n| members.iter().filter(|m| m.eq_ignore_ascii_case(n)).count() == 0)
}

/// The enum facts of PR 1743's "TFO Kind" (TransferFieldsRemovedOption.al:16-18): declared `Extensible = false`, of the
/// tables' app `app`, and no enumextension of the run extends it.
pub(crate) fn closed_own_enum(objects: &al_ir::Objects, e: u32, app: u32) -> bool {
    let head = &objects.heads()[e as usize];
    let extensible = head
        .properties
        .iter()
        .find(|(n, _)| n.eq_ignore_ascii_case("Extensible"));
    extensible.map(|(_, v)| v.trim().to_ascii_lowercase()) == Some("false".into())
        && head.app == app
        && !objects.enum_extended(e as usize)
}
