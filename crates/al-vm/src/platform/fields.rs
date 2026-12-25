//! The Field and Key tables: one row per field and per key of every compiled table.
//!
//! Pinned by corpus:"Test Field Classification VTbl",
//! corpus:"Test Field DC Inheritance", corpus:"Test Field Enum Type VTbl",
//! corpus:"Test Field ObsoleteState VTbl" and corpus:"Test Key Virtual Table". A table nothing compiled has
//! no fields or keys in the program, so its rows are not known: they are poisoned, and a read that
//! might touch them is refused (`mat.rs`).
//!
//! The Field and Key platform tables. Entry points: `field_row`, `shell_entries`.

use super::mat::Entry;
use super::objects::{Catalog, ident, prop, string_lit, truthy};
use super::{Blank, Providers, blank, pos};
use crate::table_keys::{KeyRow, TableKeys};
use al_builtins::assumptions::Assumption;
use al_builtins::record_fields::ValueMark;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;
use al_ir::{Field, ObjectHead as Object};

const OBSOLETE_STATES: &[&str] = &["No", "Pending", "Removed"];
const DATA_CLASSIFICATIONS: &[&str] = &[
    "CustomerContent",
    "ToBeClassified",
    "EndUserIdentifiableInformation",
    "AccountData",
    "EndUserPseudonymousIdentifiers",
    "OrganizationIdentifiableInformation",
    "SystemMetadata",
];

fn is_pending_move(v: &str) -> bool {
    ident(v.trim()).eq_ignore_ascii_case("PendingMove")
}

fn ordinal_of(members: &[&str], text: &str) -> Option<i32> {
    members
        .iter()
        .position(|m| m.eq_ignore_ascii_case(&ident(text)))
        .map(|i| i as i32)
}

/// The Field "Type" member (ordinal of `TableFilter,RecordID,OemText,Date,Time,DateFormula,Decimal,
/// Media,MediaSet,Text,Code,Binary,BLOB,Boolean,Integer,OemCode,Option,BigInteger,Duration,GUID,
/// DateTime`) for a field type. An enum field is an option (corpus:"Test Field Enum Type VTbl"/Field_EnumTypedField_TypeIsReportedAsOption).
fn type_ordinal(ty: &RtType) -> Option<i32> {
    Some(match ty {
        RtType::Library(n) => match n.to_ascii_lowercase().as_str() {
            "recordid" => 1,
            "media" => 7,
            "mediaset" => 8,
            "blob" => 12,
            "tablefilter" => 0,
            _ => return None,
        },
        RtType::Date => 3,
        RtType::Time => 4,
        RtType::DateFormula => 5,
        RtType::Decimal => 6,
        RtType::Text(_) => 9,
        RtType::Code(_) => 10,
        RtType::Boolean => 13,
        RtType::Integer => 14,
        RtType::Option(_) | RtType::Enum(_) => 16,
        RtType::BigInteger => 17,
        RtType::Duration => 18,
        RtType::Guid => 19,
        RtType::DateTime => 20,
        _ => return None,
    })
}

/// The Field "Len" column: the declared length of a Text or Code, else the type's storage size
/// (corpus:"Probe Field Len Feature Key"/FeatureKey_Columns_AndRows_OfThe27Platform).
fn field_len(ty: &RtType) -> Option<i32> {
    Some(match ty {
        RtType::Text(Some(n)) | RtType::Code(Some(n)) => *n as i32,
        RtType::Integer | RtType::Boolean | RtType::Date | RtType::Time | RtType::Option(_) | RtType::Enum(_) => 4,
        RtType::BigInteger | RtType::DateTime | RtType::Duration => 8,
        RtType::Decimal => 12,
        RtType::Guid => 16,
        RtType::DateFormula => 32,
        RtType::Library(n) => match n.to_ascii_lowercase().as_str() {
            "blob" => 8,
            "media" | "mediaset" => 16,
            "recordid" => 448,
            "tablefilter" => 504,
            _ => return None,
        },
        _ => return None,
    })
}

/// The Field "Type Name" column (corpus:"LT BA Field Type Name"/BaFieldTypeName_Scalars, corpus:"LT BA Field Type Name"/BaFieldTypeName_Others).
fn type_name(ty: &RtType) -> Option<String> {
    Some(match ty {
        RtType::Text(Some(n)) => format!("Text{n}"),
        RtType::Code(Some(n)) => format!("Code{n}"),
        RtType::Integer => "Integer".into(),
        RtType::Decimal => "Decimal".into(),
        RtType::Option(_) | RtType::Enum(_) => "Option".into(),
        RtType::Boolean => "Boolean".into(),
        RtType::Date => "Date".into(),
        RtType::DateTime => "DateTime".into(),
        RtType::Time => "Time".into(),
        RtType::Guid => "GUID".into(),
        RtType::BigInteger => "BigInteger".into(),
        RtType::Duration => "Duration".into(),
        RtType::DateFormula => "DateFormula".into(),
        RtType::Library(n) => match n.to_ascii_lowercase().as_str() {
            "blob" => "BLOB",
            "media" => "Media",
            "mediaset" => "MediaSet",
            "recordid" => "RecordID",
            "tablefilter" => "TableFilter",
            _ => return None,
        }
        .into(),
        _ => return None,
    })
}

/// A table of the program that nothing compiled: it has a name and an id and no fields.
fn shell_entries(o: &Object, t: &TableDef, key_of: &dyn Fn(u32) -> Vec<(u32, Value)>) -> Entry {
    let mut k = blank(t);
    for (id, v) in key_of(o.id.unwrap_or(0)) {
        k[pos(t, id)] = v;
    }
    Entry::poisoned(
        k,
        format!(
            "table '{}' was not compiled, so its fields and keys are not known",
            o.name
        ),
    )
}

fn table_of<'a>(c: &'a Catalog, i: usize) -> Option<(&'a Object, &'a al_ir::Table)> {
    let o = &c.objects[i];
    o.table.as_ref().map(|t| (o, t))
}

/// The table extension that declares field `f`, when one does (`al_ir::Field::declared_in`).
pub(super) fn declaring_extension<'a>(c: &Catalog<'a>, table: &Object, f: &Field) -> Option<&'a Object> {
    c.objects
        .get(f.declared_in? as usize)
        .filter(|o| o.kind == al_ir::ObjKind::TableExtension && o.app != table.app)
}

pub(super) fn field_rows(p: &Providers, t: &TableDef) -> Vec<Entry> {
    let engine = p.engine();
    let c = Catalog::new(&engine);
    let blank = Blank::new(t);
    // Four more system fields per table from the gate on (see [`USER_NAME_SYSTEM_FIELDS`]).
    let user_name_fields = al_version::gate_on(engine.target.as_ref(), al_version::Gate::PlatformMetadataColumnsFrom29);
    let system_ids = al_version::gate_on(engine.target.as_ref(), al_version::Gate::FieldRowSystemIdFrom28);
    let mut out = Vec::new();
    for o in c.objects {
        table_entries(&c, o, t, &blank, (user_name_fields, system_ids), None, &mut out);
    }
    out
}

/// The Field rows a `Get` of key `pk` (TableNo, No.) can find, built with the code of the full listing ([`field_rows`]),
/// so that the listing of every field of every table (tens of thousands of rows) is not needed for one row: the entries
/// of the listing whose key is `pk`, in the listing's order, with the unpinned columns marked as there. `None` when the
/// key is not two integers: the caller reads the listing.
pub(super) fn field_key_rows(p: &Providers, t: &TableDef, pk: &[Value]) -> Option<Vec<Entry>> {
    let [Value::Integer(tid), Value::Integer(no)] = pk else {
        return None;
    };
    let engine = p.engine();
    let c = Catalog::new(&engine);
    let blank = Blank::new(t);
    let user_name_fields = al_version::gate_on(engine.target.as_ref(), al_version::Gate::PlatformMetadataColumnsFrom29);
    let system_ids = al_version::gate_on(engine.target.as_ref(), al_version::Gate::FieldRowSystemIdFrom28);
    let mut out = Vec::new();
    // Every row of a table holds the table's id as TableNo (`table_entries`), so only the tables of that id can hold it.
    // Found by the heads, so that one lookup makes only those objects, not every object a cache supplies (ADR-054).
    let heads = c.objects;
    for (i, _) in heads
        .iter()
        .enumerate()
        .filter(|(_, h)| h.kind == al_ir::ObjKind::Table && h.id.is_some_and(|id| id as i32 == *tid))
    {
        table_entries(
            &c,
            &c.objects[i],
            t,
            &blank,
            (user_name_fields, system_ids),
            Some(*no),
            &mut out,
        );
    }
    out.retain(|e| {
        let key = t.primary_key(&e.row);
        al_builtins::filter::key_cmp(&key, pk) == std::cmp::Ordering::Equal
    });
    super::mark_unpinned(t, &mut out);
    Some(out)
}

/// The assumption RelationFieldNo of `row`, a row of the database Field table, rests on, if any: what [`table_entries`] marked
/// the row with. Told by its key, since a row of the database table is the field it describes; a buffer or a temporary row
/// carries its own mark (`assumed_value`).
pub(super) fn relation_field_no_assumption(
    engine: &crate::Engine,
    t: &TableDef,
    row: &[Value],
) -> Option<al_builtins::assumptions::Assumption> {
    let (Value::Integer(table), Value::Integer(no)) = (&row[pos(t, 1)], &row[pos(t, 2)]) else {
        return None;
    };
    let c = Catalog::new(engine);
    let o = c.table_by_id(u32::try_from(*table).ok()?)?;
    let f = o.table.as_ref()?.fields.iter().find(|f| f.id as i32 == *no)?;
    super::field_relation::relation_columns(&c, o, f, t, &mut row.to_vec()).map(|rest| rest.assumption)
}

/// The Field rows of table object `o` (none for another kind of object). With `only`, the rows of the declared fields
/// whose No. is not `only` are left out (the rowversion and user-name rows are always made; they are cheap). The flags are
/// the gates PlatformMetadataColumnsFrom29 (the user-name system fields have rows) and FieldRowSystemIdFrom28 (the rows have
/// their SystemId; before, the null Guid).
fn table_entries(
    c: &Catalog,
    o: &Object,
    t: &TableDef,
    blank: &Blank,
    (user_name_fields, system_ids): (bool, bool),
    only: Option<i32>,
    out: &mut Vec<Entry>,
) {
    let (Some(tid), al_ir::ObjKind::Table) = (o.id, o.kind) else {
        return;
    };
    let Some(schema) = o.table.as_ref() else {
        out.push(shell_entries(o, t, &|id| {
            vec![(1, Value::Integer(id as i32)), (2, Value::Integer(1))]
        }));
        return;
    };
    // The package columns are the table's: worked out once per table, not per field. A field a table extension adds has
    // the extension's (`extension_packages`).
    let packages = package_columns(c, o, t);
    for f in &schema.fields {
        if only.is_some_and(|n| n != f.id as i32) {
            continue;
        }
        // The rowversion is not a row of the Field table (corpus:"Probe Field Len Feature Key"/FeatureKey_Columns_AndRows_OfThe27Platform).
        if f.id == 2_000_000_005 {
            continue;
        }
        // The user-name system FlowFields of the schema (al-ir `user_name_field_no`) have their rows below, with the
        // columns the corpus pins (`user_name_system_field_rows`).
        if al_ir::user_name_field_no(f.id).is_some() {
            continue;
        }
        // A field with ObsoleteState = Moved has no row (Pending and Removed have one): the lookup finds nothing
        // (corpus:"PX2 Misc Probe"/FieldTable_MovedAndPendingField, BC 27.5 and 29.0).
        if f.properties
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("ObsoleteState") && ident(v.trim()).eq_ignore_ascii_case("Moved"))
        {
            continue;
        }
        let mut r = blank.row();
        r[pos(t, 1)] = Value::Integer(tid as i32);
        r[pos(t, 2)] = Value::Integer(f.id as i32);
        if system_ids {
            set_field_row_system_id(t, &mut r, tid, f.id);
        }
        // IsPartOfPrimaryKey: the field is in the primary key (corpus:"LT PM Values Tests":
        // FieldTable_IsPartOfPrimaryKey_OwnTable and _BaseApp).
        if let Some(col) = t.fields.iter().position(|x| x.name == "IsPartOfPrimaryKey") {
            let idx = schema.fields.iter().position(|x| x.id == f.id);
            let in_key = idx.is_some_and(|i| schema.keys.first().is_some_and(|k| k.contains(&i)));
            r[col] = Value::Boolean(in_key);
        }
        let extension = extension_packages(c, o, f, t);
        let row_packages = extension.as_deref().unwrap_or(&packages[..]);
        match field_row(c, o, f, t, blank, row_packages, &mut r) {
            // RelationTableNo and RelationFieldNo of a relation whose condition rests on an assumption carry its flag
            // (corpus PR 1437, merged, not pinned yet: table-objects/extensions/ExtRelationEnumNamespace_Tests.al:353). Of a
            // relation without a field that `field_relation` assumes only RelationFieldNo does (issue 10396): a buffer that takes
            // the row carries the mark with the value, and a read of it marks the assumption (`assumed_value`).
            Ok(relation) => out.push(match (f.relation_condition_assumption(), relation) {
                (Some(a), _) => Entry::ok(r).assuming_in(a, vec![pos(t, 21), pos(t, 22)]),
                (None, Some(rest)) if rest.table_too => {
                    Entry::ok(r).assuming_in(rest.assumption, vec![pos(t, 21), pos(t, 22)])
                }
                (None, Some(rest)) => Entry::ok(r).assuming_only_in(rest.assumption, vec![pos(t, 22)]),
                (None, None) => Entry::ok(r),
            }),
            Err(why) => {
                let mut k = blank.row();
                k[pos(t, 1)] = Value::Integer(tid as i32);
                k[pos(t, 2)] = Value::Integer(f.id as i32);
                out.push(Entry::poisoned(k, why));
            }
        }
    }
    if let Some(e) = rowversion_row(o, schema, t, blank, tid) {
        out.push(e);
    }
    if user_name_fields {
        out.extend(user_name_system_field_rows(o, t, blank, tid, &packages));
    }
}

/// App Package ID and App Runtime Package ID of the Field rows of `table`: the table's AllObj ones
/// (corpus:"LT PM Values Tests"/BrObservePackageIds, corpus:"LT PM Values Tests"/FieldTable_AppPackageIds_AfterGetFindAndNext, after FindFirst and Next; `Get` of a table of the app under test leaves them
/// null, see `field_get`). For a platform table they are not pinned. Each with its column, when the table has it.
fn package_columns(c: &Catalog, table: &Object, t: &TableDef) -> Vec<(usize, Value)> {
    let mut out = Vec::new();
    let mut ids = None;
    for (name, which) in [("App Package ID", 0), ("App Runtime Package ID", 1)] {
        if let Some(col) = t.fields.iter().position(|x| x.name == name) {
            let v = if super::objects::platform_object(table) {
                super::unknown(
                    t,
                    t.fields[col].id,
                    &format!("table '{}', a platform table", table.name),
                )
            } else {
                let ids = *ids.get_or_insert_with(|| super::objects::package_ids(c, table));
                Value::Guid(if which == 0 { ids.0 } else { ids.1 })
            };
            out.push((col, v));
        }
    }
    out
}

/// App Package ID and App Runtime Package ID of the Field row of field `f` of `table` when a table extension adds it: the
/// extension's AllObj ones, not the table's, after Get, FindFirst on the key and in a scan, and a filter on App Package ID <> the
/// table's keeps only such fields (al-runner issue 8051; tests/al-language/metadata/platform-tables/
/// PlatformMetadataColumnValues.al:360-376 FieldTable_AppPackageIds_OfTableExtensionField_AreTheExtensionApps and :388-405
/// FieldTable_FilterAppPackageIdNotTheTables_KeepsOnlyExtensionFields), in the measured shape: an extension of an app under
/// test on a table of an app under test or of Base Application. Any other extension (of a dependency app, on another
/// dependency app's table or on a platform table) leaves both columns unknown. `None` for a field the table declares itself,
/// and for a system field. An extension in the table's own app has the app's ids, which are the table's.
fn extension_packages(c: &Catalog, table: &Object, f: &Field, t: &TableDef) -> Option<Vec<(usize, Value)>> {
    let ext = declaring_extension(c, table, f)?;

    let from_package = |o: &Object| c.apps.get(o.app as usize).is_some_and(|a| a.dependency);
    let base_application = c
        .apps
        .get(table.app as usize)
        .is_some_and(|a| a.id.eq_ignore_ascii_case(al_ir::BASE_APPLICATION_APP_ID));
    let measured =
        !from_package(ext) && !super::objects::platform_object(table) && (!from_package(table) || base_application);
    let ids = measured.then(|| super::objects::package_ids(c, ext));
    let mut out = Vec::new();
    for (name, which) in [("App Package ID", 0), ("App Runtime Package ID", 1)] {
        if let Some(col) = t.fields.iter().position(|x| x.name == name) {
            let v = match ids {
                Some(ids) => Value::Guid(if which == 0 { ids.0 } else { ids.1 }),
                None => super::unknown(
                    t,
                    t.fields[col].id,
                    &format!(
                        "field '{}' of table '{}', which table extension '{}' adds (measured only for an extension of an app under test on a table of an app under test or of Base Application)",
                        f.name, table.name, ext.name
                    ),
                ),
            };
            out.push((col, v));
        }
    }
    Some(out)
}

/// The Field row of the rowversion: No. 0, FieldName `timestamp`, Type BigInteger, Class Normal, Len 8, Enabled. Only a
/// FieldName filter finds it, on a table with a key over SystemRowVersion (own key, or one a tableextension adds) and on
/// one without (corpus:"LT AJ Misc"/QT_FieldTable_OwnKeyOnRowVersion, corpus:"LT AJ Misc"/QT_FieldTable_OwnKeyOnRowVersion_TableWithModifyExtension, corpus:"LT AJ Misc"/QT_FieldTable_KeyOnRowVersionFromTableExtension, corpus:"LT AJ Misc"/QT_FieldTable_NoKeyOnRowVersion_Control, helper QtFieldTableAnswers corpus:"LT AJ Misc"/QtFieldTableAnswers, QtRowVersionRows corpus:"LT AJ Misc"/QtRowVersionRows;
/// FieldTable_Customer_RowVersionField corpus:"LT AJ Misc"/FieldTable_Customer_RowVersionField). Get(table, 0), a No. = 0 filter, a Type filter, a FieldName filter
/// on another name and a TableNo-only scan do not see it (same helper; RaFieldScan corpus:"LT AJ Misc"/RA_FieldTable_ScanByTableNo_OwnKeyOnRowVersion, corpus:"LT AJ Misc"/RA_FieldTable_ScanByTableNo_KeyOnRowVersionFromTableExtension, corpus:"LT AJ Misc"/RA_FieldTable_ScanByTableNo_NoKeyOnRowVersion_Control;
/// corpus:"W6 Field Key Rows"/Field_And_Key_Rows_OfATableNothingReaches). TableName, Type Name, Field Caption, RelationTableNo, RelationFieldNo,
/// SQLDataType, OptionString, ObsoleteState, ObsoleteReason, DataClassification and IsPartOfPrimaryKey on a Base
/// Application table and an own one: corpus:"LT AJ Misc"/SG_FieldTable_RowVersion_AllColumns. The
/// other columns are not pinned: reading one refuses. Pinned on normal tables
/// of the workspace and the Base Application only: for another kind of table the row refuses where it could be found.
fn rowversion_row(o: &Object, schema: &al_ir::Table, t: &TableDef, blank: &Blank, tid: u32) -> Option<Entry> {
    schema.fields.iter().find(|f| f.id == 2_000_000_005)?;
    static WHY: std::sync::OnceLock<std::sync::Arc<str>> = std::sync::OnceLock::new();
    let why = WHY
        .get_or_init(|| {
            "the value of a column of the Field row of the rowversion (No. 0, timestamp) is not known: only the columns of types/AjMisc.al:656-657 are pinned"
                .into()
        })
        .clone();
    let mut r = blank.row();
    for (i, f) in t.fields.iter().enumerate() {
        if ![1, 2, 3, 4, 5, 6, 7, 8, 9, 20, 21, 22, 23, 24, 25, 26, 27].contains(&f.id)
            && f.name != "IsPartOfPrimaryKey"
        {
            r[i] = Value::Unknown(why.clone());
        }
    }
    r[pos(t, 1)] = Value::Integer(tid as i32);
    r[pos(t, 3)] = Value::Text(o.name.chars().take(30).collect());
    r[pos(t, 9)] = Value::Text("BigInteger".into());
    r[pos(t, 20)] = Value::Text("timestamp".into());
    r[pos(t, 21)] = Value::Integer(0);
    r[pos(t, 22)] = Value::Integer(0);
    if let Some(col) = t.fields.iter().position(|x| x.id == 23) {
        r[col] = match &blank.row[col] {
            Value::Option(_, m) => match m.iter().position(|x| x.eq_ignore_ascii_case("Varchar")) {
                Some(n) => Value::Option(n as i32, m.clone()),
                None => Value::Unknown(why.clone()),
            },
            _ => Value::Unknown(why.clone()),
        };
    }
    r[pos(t, 24)] = Value::Text("".into());
    r[pos(t, 25)] = blank.option(t, 25, 0);
    r[pos(t, 26)] = Value::Text("".into());
    r[pos(t, 27)] = blank.option(t, 27, 1);
    if let Some(col) = t.fields.iter().position(|x| x.name == "IsPartOfPrimaryKey") {
        r[col] = Value::Boolean(false);
    }
    r[pos(t, 2)] = Value::Integer(0);
    let name = pos(t, 4);
    r[name] = Value::Text("timestamp".into());
    r[pos(t, 5)] = blank.option(t, 5, 17);
    r[pos(t, 6)] = Value::Integer(8);
    r[pos(t, 7)] = blank.option(t, 7, 0);
    r[pos(t, 8)] = Value::Boolean(true);
    let refuse = (!rowversion_row_pinned(o, tid)).then(|| {
        format!(
            "the Field row of the rowversion (No. 0, timestamp) of table '{}': it is pinned only for tables with TableType Normal, Temporary and CRM and for the platform tables User, Field, Integer and Date (types/AjMisc.al:466-521, metadata/platform-tables/FieldTimestampRowTableTypes.al)",
            o.name
        )
    });
    Some(Entry::ok(r).by_name_only(name, refuse))
}

/// Whether the Field row of the rowversion of table `tid` is pinned: the same row, found the same way, for a table with TableType
/// Normal (corpus:"LT AJ Misc"/QT_FieldTable_OwnKeyOnRowVersion, corpus:"LT AJ Misc"/QT_FieldTable_OwnKeyOnRowVersion_TableWithModifyExtension, corpus:"LT AJ Misc"/QT_FieldTable_KeyOnRowVersionFromTableExtension, corpus:"LT AJ Misc"/QT_FieldTable_NoKeyOnRowVersion_Control), Temporary (an own one and Base Application table 33) and CRM (Base Application table 5341),
/// and for the platform tables User (2000000120), Field (2000000041), Integer (2000000026) and Date (2000000007)
/// (corpus:"LT FTS Timestamp Row Types", al-runner issue 7465). Another TableType and another platform
/// table are not pinned.
fn rowversion_row_pinned(o: &Object, tid: u32) -> bool {
    if tid >= 2_000_000_000 {
        return [2_000_000_120, 2_000_000_041, 2_000_000_026, 2_000_000_007].contains(&tid);
    }
    o.properties
        .iter()
        .filter(|(k, _)| k.eq_ignore_ascii_case("TableType"))
        .all(|(_, v)| {
            ["Normal", "Temporary", "CRM"]
                .iter()
                .any(|t| ident(v.trim()).eq_ignore_ascii_case(t))
        })
}

/// The FlowFields every table has under `Gate::PlatformMetadataColumnsFrom29`, with the columns the corpus pins: number, name, type Text, length and class
/// FlowField (corpus:"W6 System Field Stamps"/UserNameSystemFields_NormalAndTemporaryRecord; their order after SystemModifiedBy: corpus:"W6 Field Key Rows":
/// 267-268). The runtime's schema does not hold them (it keeps SystemRowVersion at 2000000005, where BC 27 and 28 have it;
/// where BC 29 keeps it is not pinned); RecordRef.Field reaches them through `LibraryValue::UserNameFieldRef` (refs.rs).
pub(crate) const USER_NAME_SYSTEM_FIELDS: [(u32, &str, i32); 4] = [
    (2_000_000_005, "SystemCreatedByUserName", 50),
    (2_000_000_006, "SystemCreatedByFullName", 80),
    (2_000_000_007, "SystemModifiedByUserName", 50),
    (2_000_000_008, "SystemModifiedByFullName", 80),
];

/// Name and length of the user-name system field `no`, if `no` is one of [`USER_NAME_SYSTEM_FIELDS`].
pub(crate) fn user_name_system_field(no: u32) -> Option<(&'static str, i32)> {
    USER_NAME_SYSTEM_FIELDS
        .iter()
        .find(|f| f.0 == no)
        .map(|&(_, name, len)| (name, len))
}

/// The SystemId of a Field row: not the null Guid but the Field table's number, the table's number and the field's number, each as
/// four little-endian bytes of the Guid's binary form (so the first two read as Data1 and Data2/Data3 in the text), then four zero
/// bytes (corpus:"LT WC Field Row Copy", al-runner issue 6313: field 2 of table 90646
/// is {77359429-6216-0001-0200-000000000000}, 2000000041 = 0x77359429; SystemCreatedByUserName 2000000005 is
/// {77359429-6216-0001-0594-357700000000}; the rows of 2000000003-4 too, corpus:"LT Y70 Probes"/FieldRow_PendingMove, corpus:"LT Y70 Probes"/FieldCount, corpus:"LT Y70 Probes"/FieldRow_SystemFieldSystemId, corpus:"LT Y70 Probes"/ObserveFieldRow, corpus:"LT Y70 Probes"/ReadUncommitted_NoWriteTransaction).
/// Set in column SystemId (2000000000) when the Field table has it.
fn set_field_row_system_id(t: &TableDef, r: &mut al_data::Row, table_no: u32, field_no: u32) {
    if let Some(col) = t.fields.iter().position(|x| x.id == 2_000_000_000) {
        r[col] = field_row_system_id(table_no, field_no);
    }
}

fn field_row_system_id(table_no: u32, field_no: u32) -> Value {
    let mut g = [0u8; 16];
    // `Value::Guid` holds the bytes in the order of the text.
    g[..4].copy_from_slice(&2_000_000_041u32.to_be_bytes());
    g[4..6].copy_from_slice(&((table_no & 0xFFFF) as u16).to_be_bytes());
    g[6..8].copy_from_slice(&((table_no >> 16) as u16).to_be_bytes());
    g[8..12].copy_from_slice(&field_no.to_le_bytes());
    Value::Guid(g)
}

/// The Field rows of the [`USER_NAME_SYSTEM_FIELDS`] of table `o` (BC 29), every column as measured for an own and a Base
/// Application table (corpus master corpus:"LT Y35 UN Field Rows" C305_UserNameFieldRows_OwnTable,
/// _Customer, _FilteredScans): TableNo, No., TableName, FieldName, Type Text, Len, Class FlowField, Enabled, Type Name
/// Text50/Text80, ExternalName blank, Field Caption 'Created By (User Name)' and so on, RelationTableNo and RelationFieldNo 0,
/// SQLDataType 0, OptionString blank, ObsoleteState No, ObsoleteReason blank, DataClassification SystemMetadata,
/// IsPartOfPrimaryKey and OptimizeForTextSearch false, Access 0, IsAllowedInCustomizations true. The package ids equal field
/// 1's for a Base Application table and differ for a table of the app under test, whose field 1 a `Get` gives null ids
/// (`field_get`): there what they are is not pinned, and a read is refused. A column the probe did not show stays unknown.
fn user_name_system_field_rows(
    o: &Object,
    t: &TableDef,
    blank: &Blank,
    tid: u32,
    packages: &[(usize, Value)],
) -> Vec<Entry> {
    static WHY: std::sync::OnceLock<std::sync::Arc<str>> = std::sync::OnceLock::new();
    let why = WHY
        .get_or_init(|| {
            "the value of a column of the Field row of a user-name system field (SystemCreatedByUserName and the others) is not known: only the columns Y35UserNameFieldRows.al shows are pinned (docs/probes-needed.md)"
                .into()
        })
        .clone();
    static PACKAGE_WHY: std::sync::OnceLock<std::sync::Arc<str>> = std::sync::OnceLock::new();
    let package_why = PACKAGE_WHY
        .get_or_init(|| {
            "the package ids of the Field row of a user-name system field (SystemCreatedByUserName and the others) of a table of the app under test are not known: they differ from field 1's (Y35UserNameFieldRows.al C305_UserNameFieldRows_OwnTable)"
                .into()
        })
        .clone();
    // The app under test is the app whose two package ids are equal (`field_get`).
    let under_test = matches!(packages, [(_, Value::Guid(a)), (_, Value::Guid(b))] if a == b);
    USER_NAME_SYSTEM_FIELDS
        .iter()
        .map(|&(id, name, len)| {
            let mut r = blank.row();
            let caption = match id {
                2_000_000_005 => "Created By (User Name)",
                2_000_000_006 => "Created By (Full Name)",
                2_000_000_007 => "Modified By (User Name)",
                _ => "Modified By (Full Name)",
            };
            for (i, f) in t.fields.iter().enumerate() {
                r[i] = match f.name.as_str() {
                    "TableNo" => Value::Integer(tid as i32),
                    "No." => Value::Integer(id as i32),
                    "TableName" => Value::Text(o.name.chars().take(30).collect()),
                    "FieldName" => Value::Text(name.into()),
                    "Type" => blank.option(t, f.id, 9),
                    "Len" => Value::Integer(len),
                    "Class" => blank.option(t, f.id, 1),
                    "Enabled" | "IsAllowedInCustomizations" => Value::Boolean(true),
                    "Type Name" => Value::Text(format!("Text{len}").into()),
                    "Field Caption" => Value::Text(caption.into()),
                    "ExternalName" | "OptionString" | "ObsoleteReason" => Value::Text("".into()),
                    "RelationTableNo" | "RelationFieldNo" => Value::Integer(0),
                    "SQLDataType" | "ObsoleteState" => blank.option(t, f.id, 0),
                    "DataClassification" => blank.option(t, f.id, 6),
                    "IsPartOfPrimaryKey" | "OptimizeForTextSearch" => Value::Boolean(false),
                    "Access" => match &blank.row[i] {
                        Value::Option(..) => blank.option(t, f.id, 0),
                        _ => Value::Integer(0),
                    },
                    "App Package ID" | "App Runtime Package ID" => match packages.iter().find(|(c, _)| *c == i) {
                        Some((_, v)) if !under_test => v.clone(),
                        _ => Value::Unknown(package_why.clone()),
                    },
                    _ => Value::Unknown(why.clone()),
                };
            }
            set_field_row_system_id(t, &mut r, tid, id);
            Entry::ok(r)
        })
        .collect()
}

/// The DataClassification ordinal of the Field row of SystemId (2000000000) and the audit fields (2000000001-2000000004).
fn system_field_classification(id: u32) -> Option<i32> {
    match id {
        2_000_000_000 | 2_000_000_002 | 2_000_000_004 => Some(4),
        2_000_000_001 | 2_000_000_003 => Some(6),
        _ => None,
    }
}

/// Fills Field row `r` of field `f` of `table`; `Ok`: what its RelationTableNo and RelationFieldNo rest on, if any.
fn field_row(
    c: &Catalog,
    table: &Object,
    f: &Field,
    t: &TableDef,
    blank: &Blank,
    packages: &[(usize, Value)],
    r: &mut al_data::Row,
) -> Result<Option<super::field_relation::Rest>, String> {
    let what = || format!("field '{}' of table '{}'", f.name, table.name);
    let fprop = |name: &str| {
        f.properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case(name))
            .map(|(_, v)| v.trim())
    };
    // SystemId is named `$systemId` (corpus:"Probe Field Len Feature Key"/FeatureKey_Columns_AndRows_OfThe27Platform).
    // FieldName is cut to its 30 characters; a tableextension field may have a longer name
    // (corpus:"TableExt Field Modify"/TableExt_FieldNameLongerThan30_NameAndValue).
    r[pos(t, 4)] = Value::Text(if f.id == 2_000_000_000 {
        "$systemId".into()
    } else {
        f.name.chars().take(30).collect::<String>().into()
    });
    // App Package ID and App Runtime Package ID: the table's ([`package_columns`]), or the extension's that adds the field
    // ([`extension_packages`]).
    for (col, v) in packages {
        r[*col] = v.clone();
    }
    r[pos(t, 5)] = blank.option(
        t,
        5,
        type_ordinal(&f.ty).ok_or_else(|| format!("{}: the type is not understood", what()))?,
    );
    r[pos(t, 6)] =
        Value::Integer(field_len(&f.ty).ok_or_else(|| format!("{}: the length of the type is not pinned", what()))?);
    // Class: Normal, FlowField, FlowFilter (corpus:"Test Field DC Inheritance", the FlowField case).
    let is_flow_field = !f.stored && !f.flow_filter;
    r[pos(t, 7)] = blank.option(t, 7, if f.flow_filter { 2 } else { i32::from(is_flow_field) });
    // TableName, Enabled and Field Caption come from the declaration (docs/probes-needed.md, probe batch 5):
    // the table's name, `Enabled = false`, and the Caption (else the English CaptionML, else the name).
    r[pos(t, 3)] = Value::Text(table.name.chars().take(30).collect());
    r[pos(t, 8)] = Value::Boolean(fprop("Enabled").is_none_or(truthy));
    // A caption that is no literal, or a CaptionML without an ENU entry, leaves this column refused: corpus
    // TranslatedCaptionsDa.al:307-323 pins the name only for FieldCaption and Field(n).Caption of such a field, not the Field
    // table's Caption column.
    r[pos(t, 20)] = match super::objects::declared_caption(fprop("Caption"), fprop("CaptionML"), &f.name) {
        Ok(c) => Value::Text(c.chars().take(80).collect()),
        Err(e) => super::unknown(t, 20, &format!("{}: {e}", what())),
    };
    // Type Name: the type's name, with its length for a Text or Code (`Text30`, `Code20`), `Option` for an enum
    // (corpus:"PZ Field Obsolete Rows"/FieldRows_AllColumns_OfLivePendingAndRemovedField; metadata/platform-tables/
    // corpus:"LT BA Field Type Name"/BaFieldTypeName_Scalars, corpus:"LT BA Field Type Name"/BaFieldTypeName_Others, every type below; corpus:"W6 Field Key Rows"/Field_OtherColumns_Len_Class_TypeName_FieldCaption_Enabled).
    r[pos(t, 9)] = match type_name(&f.ty) {
        Some(n) => Value::Text(n.into()),
        None => super::unknown(t, 9, &what()),
    };
    // ExternalName (10) is blank and SQLDataType (23) Varchar for a Text field that declares neither (record/
    // corpus:"PZ Field Obsolete Rows"/FieldRows_AllColumns_OfLivePendingAndRemovedField: `Text30` fields). A declared ExternalName and the SQLDataType of the other
    // types are pinned by no corpus test: unknown, so a read of one is refused.
    if let Some(v) = fprop("ExternalName") {
        r[pos(t, 10)] = super::unknown(t, 10, &format!("{}, which declares ExternalName = {v}", what()));
    }
    if t.fields.iter().any(|x| x.id == 23) {
        // A Code field reads Varchar when it declares none, and the member it declares among Varchar, Integer, BigInteger and
        // Variant (the writer's probe tests/al-language/record/system-fields/ corpus:"LT Y82 Pk Tests" `Pk*_Meta`, needs corpus bump).
        let member = match (&f.ty, fprop("SQLDataType")) {
            (RtType::Text(Some(_)), None) | (RtType::Code(_), None) => Some("Varchar"),
            (RtType::Code(_), Some(v)) => ["Varchar", "Integer", "BigInteger", "Variant"]
                .into_iter()
                .find(|m| m.eq_ignore_ascii_case(v.trim())),
            _ => None,
        };
        r[pos(t, 23)] = match member {
            Some(member) => match &blank.row[pos(t, 23)] {
                Value::Option(_, m) => match m.iter().position(|x| x.eq_ignore_ascii_case(member)) {
                    Some(n) => Value::Option(n as i32, m.clone()),
                    None => super::unknown(t, 23, &format!("{}: SQLDataType has no member {member}", what())),
                },
                _ => super::unknown(t, 23, &format!("{}: SQLDataType is not an option", what())),
            },
            None => {
                static WHY: std::sync::OnceLock<std::sync::Arc<str>> = std::sync::OnceLock::new();
                let why =
                    WHY.get_or_init(|| super::unknown_why(t, 23, "a field that is neither a Text nor a Code field"));
                Value::Unknown(why.clone())
            }
        };
    }
    // OptimizeForTextSearch: the declared property of a Text or Code field, false where it is not declared
    // (record/LtAkFulltext.al:119, :122, :167-168). Declared on another type it is pinned by no test: unknown.
    if let Some(col) = t.fields.iter().position(|x| x.id == 62) {
        if let Some(v) = fprop("OptimizeForTextSearch") {
            r[col] = match &f.ty {
                // A Code field too (record/LtAkFulltext.al:141-170, PX_OptimizeForTextSearch_OnACodeField).
                RtType::Text(_) | RtType::Code(_) => Value::Boolean(truthy(v)),
                _ => super::unknown(
                    t,
                    62,
                    &format!("{}, which declares OptimizeForTextSearch on a non-Text field", what()),
                ),
            };
        }
    }
    // OptionString: the member names of an option or enum field, comma-joined (corpus:"Test Field Enum Type VTbl"/Field_EnumTypedField_OptionStringNamesTheEnumsMembers, corpus:"Test Field Enum Type VTbl"/Field_EnumTypedField_TypeIsReportedAsOption).
    let option_string = match &f.ty {
        RtType::Option(m) => m.join(","),
        RtType::Enum(e) => c.objects[*e as usize]
            .enum_values
            .iter()
            .map(|(_, n)| n.as_str())
            .collect::<Vec<_>>()
            .join(","),
        _ => String::new(),
    };
    r[pos(t, 24)] = Value::Text(option_string.into());
    // ObsoleteState and ObsoleteReason (corpus:"Test Field ObsoleteState VTbl"/Field_Get_LiveField_ReportsObsoleteStateNo, corpus:"Test Field ObsoleteState VTbl"/Field_Get_PendingField_ReportsObsoleteStatePending).
    let state = match fprop("ObsoleteState") {
        None => 0,
        // PendingMove is ordinal 3, past the members No,Pending,Removed (Format prints `3`): Windows BC 29.0 probe
        // (corpus branch winprobe-wc6, tests/wc6-probe/ContosoProbe.al, cu 61320 CS_FieldRowPendingMove); the row
        // marks assumption field-obsolete-state-pending-move when it is read (`field_rows`).
        Some(v) if is_pending_move(v) => 3,
        Some(v) => ordinal_of(OBSOLETE_STATES, v)
            .ok_or_else(|| format!("{}: ObsoleteState `{v}` is not understood", what()))?,
    };
    r[pos(t, 25)] = blank.option(t, 25, state);
    r[pos(t, 26)] = Value::Text(fprop("ObsoleteReason").and_then(string_lit).unwrap_or_default().into());
    // DataClassification: the field's own; else the table's; a FlowField is SystemMetadata and a
    // silent Blob is CustomerContent (corpus:"Test Field DC Inheritance"/FieldDcInherit_SilentOrdinaryField_ReportsTheTableValue, corpus:"Test Field DC Inheritance"/FieldDcInherit_FieldWithItsOwnValue_KeepsIt).
    let is_blob = matches!(&f.ty, RtType::Library(al_builtins::library_kind::LibraryKind::Blob));
    // SystemId and the audit fields have the platform's own: EndUserPseudonymousIdentifiers (4) for SystemId, SystemCreatedBy and
    // SystemModifiedBy, SystemMetadata (6) for SystemCreatedAt and SystemModifiedAt, whatever the table declares (Windows BC 27.5
    // and 28.5 probe, pinned in the corpus at corpus:"LT R6890 System Field Class"/R6890_SystemFieldRows_CustomerContentTable, corpus:"LT R6890 System Field Class"/R6890_SystemFieldRows_NoClassificationTable, corpus:"LT R6890 System Field Class"/R6890_SystemFieldRows_ToBeClassifiedTable,
    // R6890_SystemFieldRows_CustomerContentTable, _NoClassificationTable and _ToBeClassifiedTable).
    let dc = match (fprop("DataClassification"), is_flow_field, is_blob) {
        _ if system_field_classification(f.id).is_some() => system_field_classification(f.id).unwrap_or(0),
        (_, true, _) => 6,
        (Some(v), _, _) => ordinal_of(DATA_CLASSIFICATIONS, v)
            .ok_or_else(|| format!("{}: DataClassification `{v}` is not understood", what()))?,
        (None, _, true) => 0,
        (None, _, false) => match prop(table, "DataClassification") {
            None => 0,
            Some(v) => ordinal_of(DATA_CLASSIFICATIONS, v)
                .ok_or_else(|| format!("table '{}': DataClassification `{v}` is not understood", table.name))?,
        },
    };
    r[pos(t, 27)] = blank.option(t, 27, dc);
    Ok(super::field_relation::relation_columns(c, table, f, t, r))
}

/// One row of the Key table: a declared key with its fields and properties. `no` is its place among all the declared
/// keys, the Removed ones included (assumption `key-table-removed-key-row`).
#[allow(clippy::too_many_arguments)]
fn key_row(
    blank: &Blank,
    t: &TableDef,
    (tid, table): (u32, &str),
    schema: &al_ir::Table,
    no: i32,
    key: &[usize],
    props: &[(String, String)],
    // The primary key of a table none of whose keys, the Removed ones included, says `Clustered = true`.
    default_clustered: bool,
    primary: bool,
    unique: bool,
    measured_type: bool,
) -> Entry {
    let kprop = |name: &str| {
        props
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case(name))
            .map(|(_, v)| v.trim())
    };
    let mut r = blank.row();
    r[pos(t, 1)] = Value::Integer(tid as i32);
    r[pos(t, 2)] = Value::Integer(no);
    // The fields, comma-separated in declaration order (corpus:"Test Key Virtual Table"/Record_Key_OnTheProbeTable_ReturnsOneRowPerDeclaredKey).
    // The columns whose values were others before assumption key-table-declared-key-properties, or are lists it decides.
    let mut resting = Vec::new();
    let (listed, rests) = field_list(&schema.fields, key.iter().map(|&f| schema.fields[f].name.as_str()));
    r[pos(t, 4)] = Value::Text(listed.into());
    resting.extend(rests.then(|| pos(t, 4)));
    // SumIndexFields: the names of the property
    // (corpus:"LT PM Values Tests"/KeyTable_SumIndexFields_OwnTable, corpus:"LT PM Values Tests"/KeyTable_SumIndexFields_BaseApp).
    if let (Some(col), Some(sum)) = (
        t.fields.iter().position(|x| x.name == "SumIndexFields"),
        kprop("SumIndexFields"),
    ) {
        let names = al_ir::listed_names(sum);
        let (sums, rests) = field_list(&schema.fields, names.iter().map(String::as_str));
        r[col] = Value::Text(sums.into());
        resting.extend(rests.then_some(col));
    }
    let enabled = kprop("Enabled").is_none_or(truthy);
    r[pos(t, 7)] = Value::Boolean(enabled);
    let clustered = default_clustered || kprop("Clustered").is_some_and(truthy);
    r[pos(t, 10)] = Value::Boolean(clustered);
    // A primary key that is not the clustered one because another key is.
    resting.extend((primary && !clustered).then(|| pos(t, 10)));
    // SQLIndex and MaintainSQLIndex (corpus PR 2781, assumption key-table-declared-key-properties): a key that says
    // `MaintainSQLIndex = false` lists no SQLIndex, and a disabled key is not maintained whatever it says.
    let maintain_sql = kprop("MaintainSQLIndex").is_none_or(truthy);
    if measured_type {
        let sql_index = kprop("SQLIndex")
            .filter(|_| maintain_sql)
            .map(al_ir::listed_names)
            .map(|names| field_list(&schema.fields, names.iter().map(String::as_str)).0)
            .unwrap_or_default();
        r[pos(t, 6)] = Value::Text(sql_index.into());
        r[pos(t, 8)] = Value::Boolean(enabled && maintain_sql);
    } else {
        for col in [6, 8] {
            r[pos(t, col)] = super::unknown(t, col, "a table of this TableType");
        }
    }
    // True only for a key that has SumIndexFields and does not say `MaintainSIFTIndex = false`
    // (corpus:"Probe Metadata Declaration"/Key_MaintainSIFTIndexAndObsoleteState_FromTheDeclaration), and that is not
    // disabled (assumption key-table-disabled-key-sift).
    let declared_sift = kprop("SumIndexFields").is_some() && kprop("MaintainSIFTIndex").is_none_or(truthy);
    let disabled_sift = declared_sift && !enabled && measured_type;
    r[pos(t, 9)] = Value::Boolean(declared_sift && !disabled_sift);
    let state = match kprop("ObsoleteState") {
        None => 0,
        Some(v) => match ordinal_of(OBSOLETE_STATES, v) {
            Some(i) => i,
            None => {
                let mut k = blank.row();
                k[pos(t, 1)] = Value::Integer(tid as i32);
                k[pos(t, 2)] = Value::Integer(no);
                return Entry::poisoned(
                    k,
                    format!("key {no} of table '{table}': ObsoleteState `{v}` is not understood"),
                );
            }
        },
    };
    r[pos(t, 11)] = blank.option(t, 11, state);
    r[pos(t, 13)] = Value::Boolean(unique);
    let row = match disabled_sift {
        true => Entry::ok(r).assuming_in(Assumption::KeyTableDisabledKeySift, vec![pos(t, 9)]),
        false => Entry::ok(r),
    };
    with_assumed_columns(row, t, measured_type, resting)
}

/// SQLIndex, MaintainSQLIndex and the columns `resting` of a row rest on the assumption: a filter or an order on them marks
/// it, and so does a read of one of their values, by the mark a buffer takes with the row ([`key_row_mark`]). A count, or a read
/// of another column, does not.
fn with_assumed_columns(row: Entry, t: &TableDef, measured_type: bool, resting: Vec<usize>) -> Entry {
    let mut cols = resting;
    if measured_type {
        cols.extend([pos(t, 6), pos(t, 8)]);
    }
    match cols.is_empty() {
        true => row,
        false => row.and_in(Assumption::KeyTableDeclaredKeyProperties, cols),
    }
}

/// The mark of the values of `row`, a row of the Key table as the database holds it: the columns [`key_row`] built it with. Told
/// by its key (TableNo, No.), since a row of the database table is the key it describes; a buffer or a temporary row carries its
/// own mark (`assumed_value`).
pub(super) fn key_row_mark(engine: &crate::Engine, t: &TableDef, row: &[Value]) -> Option<ValueMark> {
    let (Value::Integer(table), Value::Integer(no)) = (&row[pos(t, 1)], &row[pos(t, 2)]) else {
        return None;
    };
    let c = Catalog::new(engine);
    let i = c.table_index(u32::try_from(*table).ok()?)?;
    let mut built = Vec::new();
    table_key_rows(engine, &c, t, &Blank::new(t), i, Some(*no), &mut built);
    let mut assumed = built.pop()?.also_in.into_iter();
    let (assumption, cols) = assumed.find(|(a, _)| *a == Assumption::KeyTableDeclaredKeyProperties)?;
    ValueMark::on(cols, assumption)
}

/// The names of a column that lists fields (`Key`, `SumIndexFields`, `SQLIndex`), comma-joined, each as the table declares it
/// whatever way the property spells it, and quoted when it holds a comma, and whether that text rests on assumption
/// key-table-declared-key-properties: a name is spelled in another way there, or holds a comma or a quote. The rule holds for
/// every TableType; `Key` and `SumIndexFields` of the on-premise ones are corpus PR 2781, codeunit 98654.
fn field_list<'a>(declared: &[Field], names: impl Iterator<Item = &'a str>) -> (String, bool) {
    let mut rests = false;
    let listed = names
        .map(|n| {
            let name = declared
                .iter()
                .find(|f| f.name.eq_ignore_ascii_case(n))
                .map_or(n, |f| f.name.as_str());
            rests |= name != n || name.contains([',', '"']);
            match name.contains(',') {
                true => format!("\"{name}\""),
                false => name.to_string(),
            }
        })
        .collect::<Vec<_>>()
        .join(",");
    (listed, rests)
}

pub(super) fn key_rows(p: &Providers, t: &TableDef) -> Vec<Entry> {
    let engine = p.engine();
    let c = Catalog::new(&engine);
    let blank = Blank::new(t);
    let mut out = Vec::new();
    for i in 0..c.objects.len() {
        table_key_rows(&engine, &c, t, &blank, i, None, &mut out);
    }
    out
}

/// The Key rows of program object `i` (none for another kind of object). With `only`, those of the key with that No. alone.
fn table_key_rows(
    engine: &crate::Engine,
    c: &Catalog,
    t: &TableDef,
    blank: &Blank,
    i: usize,
    only: Option<i32>,
    out: &mut Vec<Entry>,
) {
    let o = &c.objects[i];
    let (Some(tid), al_ir::ObjKind::Table) = (o.id, o.kind) else {
        return;
    };
    let Some((_, schema)) = table_of(c, i) else {
        out.push(shell_entries(o, t, &|id| {
            vec![(1, Value::Integer(id as i32)), (2, Value::Integer(1))]
        }));
        return;
    };
    // SQLIndex, MaintainSQLIndex and the primary key's Clustered value are measured on CRM and CDS tables too (corpus PR
    // 2781, assumption key-table-declared-key-properties).
    let table_type = prop(o, "TableType");
    let measured_type = al_ir::key_rows_measured(table_type)
        || table_type.is_some_and(|v| ["CRM", "CDS"].iter().any(|t| v.trim().eq_ignore_ascii_case(t)));
    let keys = TableKeys::of(engine, engine.tables[i].as_ref().expect("a table with a schema"));
    let declares_clustered = |props: &[(String, String)]| {
        props
            .iter()
            .any(|(k, v)| k.eq_ignore_ascii_case("Clustered") && truthy(v.trim()))
    };
    let any_clustered = schema.key_props.iter().any(|p| declares_clustered(p))
        || schema.removed_keys.iter().any(|r| declares_clustered(&r.props));
    // Where the order of the extensions' keys, live or Removed, is assumed, so is each declared key's row.
    let ordered = |row: Entry| match schema.key_order_assumed || schema.removed_row_order_assumed {
        true => row.assuming(Assumption::TableExtensionKeyOrder),
        false => row,
    };
    for (no, key) in keys.rows().filter(|(no, _)| only.is_none_or(|o| o == *no)) {
        let row = match key {
            KeyRow::Removed(rk) => key_row(
                blank,
                t,
                (tid, &o.name),
                schema,
                no,
                &rk.fields,
                &rk.props,
                false,
                false,
                rk.unique,
                measured_type,
            )
            .assuming(Assumption::KeyTableRemovedKeyRow),
            KeyRow::Declared(n) => {
                let row = key_row(
                    blank,
                    t,
                    (tid, &o.name),
                    schema,
                    no,
                    &schema.keys[n],
                    schema.key_props.get(n).map_or(&[][..], Vec::as_slice),
                    n == 0 && (!any_clustered || !measured_type),
                    n == 0,
                    schema.unique_keys.get(n).copied().unwrap_or(false),
                    measured_type,
                );
                // Its No. counts the Removed keys before it.
                match no as usize > n + 1 {
                    true => row.assuming(Assumption::KeyTableRemovedKeyRow),
                    false => row,
                }
            }
            KeyRow::SystemId => {
                let row = system_key_row(blank, t, tid, no, measured_type);
                // Where the table has no such key, a read that would have found its row is flagged.
                out.push(match (keys.has_system_key(), keys.has_removed()) {
                    (false, _) => row.left_out(Assumption::KeyTableDeclaredKeyProperties),
                    (true, true) => row.assuming(Assumption::KeyTableRemovedKeyRow),
                    (true, false) => row,
                });
                continue;
            }
        };
        out.push(ordered(row));
    }
}

/// The row of the key on the SystemId: BC adds a unique key after the declared ones (TestKeyVirtualTable.al:50-56).
fn system_key_row(blank: &Blank, t: &TableDef, table: u32, no: i32, measured_type: bool) -> Entry {
    let mut r = blank.row();
    r[pos(t, 1)] = Value::Integer(table as i32);
    r[pos(t, 2)] = Value::Integer(no);
    r[pos(t, 4)] = Value::Text("$systemId".into());
    r[pos(t, 7)] = Value::Boolean(true);
    r[pos(t, 13)] = Value::Boolean(true);
    if measured_type {
        r[pos(t, 6)] = Value::Text("$systemId".into());
        r[pos(t, 8)] = Value::Boolean(true);
    } else {
        for col in [6, 8] {
            r[pos(t, col)] = super::unknown(t, col, "a table of this TableType");
        }
    }
    with_assumed_columns(Entry::ok(r), t, measured_type, Vec::new())
}
