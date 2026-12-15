//! The Field table's RelationTableNo and RelationFieldNo columns (columns 21 and 22) of one field row.
//!
//! Pinned by corpus:"Test Field Classification VTbl"/Field_DataClassification_UndeclaredField_InheritsTheTableDefault, corpus:"Test Field Classification VTbl"/Field_RelationTableNo_DeclaredTableRelation_NamesTheTargetTable,
//! corpus:"Probe Metadata Declaration"/Field_TableNameClassEnabledCaption_FromTheDeclaration, corpus:"Probe Metadata Declaration"/Field_RelationTableAndField_PlainAndConditional, corpus:"Probe Metadata Declaration"/Key_MaintainSIFTIndexAndObsoleteState_FromTheDeclaration, corpus:"Probe Object Metadata Tables" and
//! corpus:"Test TableExt Field Relation". A relation that names no field: metadata/platform-tables/
//! corpus:"RFN Relation Field No Tests" (`pinned_shape`).
//!
//! RelationTableNo and RelationFieldNo of a Field row (`relation_columns`, called by `field_row`); a relation that names a
//! table and no field reads RelationFieldNo 0 by one rule (`relation_without_field`): a clean pass in the shapes the pinned
//! corpus has (`pinned_shape`), through the assumption `relation-field-no-without-field` in the others, and a read of it is
//! refused where a fact has no cell.

use super::objects::{Catalog, prop};
use super::pos;
use al_builtins::assumptions::Assumption;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;
use al_ir::{Field, ObjectHead as Object, RelationArm, RelationWhere, Table};

/// The platform User table, the target of `TableRelation = User`.
const USER_TABLE: u32 = 2_000_000_120;

/// Writes RelationTableNo and RelationFieldNo of field `f` of `table` into row `r`, with the assumption the values written
/// rest on, if any. `Err`: the whole row is refused.
pub(super) fn relation_columns(
    c: &Catalog,
    table: &Object,
    f: &Field,
    t: &TableDef,
    r: &mut al_data::Row,
) -> Result<Option<Assumption>, String> {
    let what = || format!("field '{}' of table '{}'", f.name, table.name);
    // The one related table of a relation: from the arms the runtime understands, or, for a relation
    // with a `filter(...)` condition, from the tables and fields the compile kept (`relation_meta`).
    // A relation a tableextension's `modify(..) { TableRelation }` extended (one property per object, the base's
    // first): a conditional base relation reads 0 whatever the extension adds (tableextension/
    // corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseConditional_ExtUnconditional_XY, corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseElseArm_ExtConditional_XY, corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_TwoExtensions_Conditional_XY, corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_TwoExtensions_Unconditional_XY). An unconditional base relation keeps its table when
    // the extension's relation ends in an unconditional arm (an unconditional relation corpus:"Test TableExt Field Relation"/TableExt_ModifyTableRelation_Unconditional_ValidateUsesWhichTable, an else arm corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseUnconditional_ExtElseArm_XY); an
    // extension relation that ends in a condition is not pinned.
    let relations: Vec<&str> = f.relation_texts.iter().map(String::as_str).collect();
    if relations.len() > 1 {
        if relation_starts_with_if(relations[0]) {
            return Ok(None);
        }
        if !relations[1..].iter().all(|t| relation_ends_unconditional(t)) {
            return Err(format!(
                "{}: the TableRelation a tableextension adds ends in a condition; the Field row of such a relation is not pinned",
                what()
            ));
        }
    }
    let single: Option<(Option<usize>, Option<usize>, String)> =
        match (f.relation_arms.as_slice(), f.relation_meta.as_slice()) {
            (arms, _) if relations.len() > 1 && !arms.is_empty() => {
                Some((arms[0].table, arms[0].field, arms[0].table_name.clone()))
            }
            (_, metas) if relations.len() > 1 && !metas.is_empty() => {
                let m = &metas[0];
                Some((Some(m.table), m.field, c.objects[m.table].name.clone()))
            }
            ([], []) if f.relation => return Err(format!("{}: the TableRelation is not understood", what())),
            ([], []) => None,
            // A relation whose only arm has an `if` condition is conditional too: 0 and 0
            // (corpus:"Probe Object Metadata Tables"/FieldTable_RelationTableNo_OfConditionalRelations,
            // EnumConditionRef; a `where(...)` clause does not make a relation conditional, :FilterConditionRef).
            ([arm], _) if !arm.conditions.is_empty() => return Ok(None),
            ([arm], _) => Some((arm.table, arm.field, arm.table_name.clone())),
            ([], [m]) => Some((Some(m.table), m.field, c.objects[m.table].name.clone())),
            // A conditional relation (if ... else if ...) reads 0 and 0 (record/
            // corpus:"Probe Metadata Declaration"/Field_RelationTableAndField_PlainAndConditional, corpus:"Probe Metadata Declaration"/Key_MaintainSIFTIndexAndObsoleteState_FromTheDeclaration).
            _ => return Ok(None),
        };
    // Created By and Modified By relate to the User table's field 0 (record/
    // corpus:"Probe Metadata Declaration"/Field_TableNameClassEnabledCaption_FromTheDeclaration).
    if matches!(f.id, 2_000_000_002 | 2_000_000_004) {
        r[pos(t, 21)] = Value::Integer(USER_TABLE as i32);
        r[pos(t, 22)] = Value::Integer(0);
        return Ok(None);
    }
    if let Some((table_index, field, table_name)) = single {
        let Some(rt) = table_index else {
            return Err(format!("{}: the related table `{table_name}` is not compiled", what()));
        };
        let related = &c.objects[rt];
        let Some(related_schema) = &related.table else {
            return Err(format!("{}: the related table `{table_name}` is not compiled", what()));
        };
        r[pos(t, 21)] = Value::Integer(related.id.unwrap_or(0) as i32);
        if let Some(p) = field {
            r[pos(t, 22)] = Value::Integer(related_schema.fields.get(p).map_or(0, |x| x.id) as i32);
            return Ok(None);
        }
        // No field written. `relation_texts` is empty when no tableextension `modify` extended the relation.
        let without_field = match f.relation_arms.as_slice() {
            [arm] if relations.is_empty() => relation_without_field(c, table, f, arm, related, related_schema),
            _ => None,
        };
        let Some(assumed) = without_field else {
            r[pos(t, 22)] = super::unknown(
                t,
                22,
                &format!("{}, a TableRelation without a field of a shape not measured", what()),
            );
            return Ok(None);
        };
        r[pos(t, 22)] = Value::Integer(0);
        return Ok(assumed);
    }
    Ok(None)
}

/// Whether `o` has TableType Normal.
fn normal(o: &Object) -> bool {
    prop(o, "TableType").is_none_or(|v| v.eq_ignore_ascii_case("Normal"))
}

/// Whether property `name` of `f` is absent or `default`.
fn at_default(f: &Field, name: &str, default: &str) -> bool {
    f.properties
        .iter()
        .filter(|(n, _)| n.eq_ignore_ascii_case(name))
        .all(|(_, v)| v.trim().eq_ignore_ascii_case(default))
}

/// RelationFieldNo of a relation that names a table and no field, and is not conditional, is 0 and RelationTableNo the
/// related table, whatever the source field's own key and its place in it, NotBlank, the related table's key, and the apps
/// of the two tables and of the declaring table extension are. `Some`: that 0, with the assumption it rests on (`None`:
/// [`pinned_shape`]); `None`: a fact no cell has, so a read of RelationFieldNo is refused. A declaration with such a fact that
/// the runner served before the rule stays served ([`served_before_the_rule`]).
///
/// The cells: corpus PR 1999 (FieldRelationFieldNoKeyShapes.al) and corpus PR 2274 (FieldRelationFieldNoOtherApp.al), and
/// those of the entry `relation-field-no-without-field` for the shapes within one app.
fn relation_without_field(
    c: &Catalog,
    table: &Object,
    f: &Field,
    arm: &RelationArm,
    related: &Object,
    related_schema: &Table,
) -> Option<Option<Assumption>> {
    // The target named alone, also after a namespace: a relation onto SystemRowVersion is lowered to no field and names the
    // field after the table.
    let name = arm.table_name.replace('"', "").to_lowercase();
    let target = related.name.to_lowercase();
    let named_alone = name == target || name.ends_with(&format!(".{target}"));
    if !(named_alone
        && at_default(f, "ObsoleteState", "No")
        && at_default(f, "Enabled", "true")
        && normal(table)
        && normal(related)
        && related.id.is_some()
        && related.id != table.id)
    {
        return None;
    }
    let declaring = f.declared_in.and_then(|i| c.objects.get(i as usize)).map(|o| o.app);
    if pinned_shape(table, f, declaring, arm, related, related_schema) {
        return Some(None);
    }
    // The source types with a cell, of any length (al-runner issue 10396). Another type needs cells first.
    let source_type = matches!(f.ty, RtType::Code(_) | RtType::Text(_) | RtType::Integer);
    let live = |o: &Object| prop(o, "ObsoleteState").is_none_or(|v| v.trim().eq_ignore_ascii_case("No"));
    // No cell has an obsolete table, a relation that a tableextension's `modify` gives to a field without one, or a where()
    // the runtime does not understand (any number of conditions). Main served them in the measured shapes of one app, and
    // there they stay served.
    let plain = live(table) && live(related) && !f.relation_modified && arm.wheres.is_some();
    if !plain {
        return served_before_the_rule(c, table, f, arm, related, related_schema)
            .then_some(Some(Assumption::RelationFieldNoWithoutField));
    }
    let one_where = arm.wheres.as_ref().is_some_and(|w| w.len() <= 1);
    // Only a Public table of another app than the one that declares the field has a cell.
    let visible = declaring == Some(related.app)
        || prop(related, "Access").is_none_or(|v| v.trim().eq_ignore_ascii_case("Public"));
    (source_type && one_where && visible).then_some(Some(Assumption::RelationFieldNoWithoutField))
}

/// The types of the fields of `schema`'s primary key.
fn key_types(schema: &Table) -> Vec<&RtType> {
    schema
        .keys
        .first()
        .into_iter()
        .flatten()
        .filter_map(|&p| schema.fields.get(p).map(|x| &x.ty))
        .collect()
}

/// Whether the relation is one the runner served before [`relation_without_field`], next to [`pinned_shape`]: a key and source
/// type of corpus PRs 1546, 1688 and 1745, or a source length of corpus PR 1750, with a field the table itself declares and a
/// related table of its app. Asked only for a declaration with a fact those cells do not have (an obsolete table, a `modify`,
/// a where() the runtime does not understand, read as none).
fn served_before_the_rule(
    c: &Catalog,
    table: &Object,
    f: &Field,
    arm: &RelationArm,
    related: &Object,
    related_schema: &Table,
) -> bool {
    use RtType::{Code, Integer, Text};
    const C10: &RtType = &Code(Some(10));
    const C20: &RtType = &Code(Some(20));
    let in_table = f
        .declared_in
        .and_then(|i| c.objects.get(i as usize))
        .is_some_and(|o| o.kind == al_ir::ObjKind::Table && o.app == table.app);
    let Some(own_schema) = table.table.as_ref() else {
        return false;
    };
    let Some(at) = own_schema.fields.iter().position(|x| x.id == f.id) else {
        return false;
    };
    if !in_table || related.app != table.app || !at_default(f, "TestTableRelation", "true") {
        return false;
    }
    let own_key = own_schema.keys.first().map(Vec::as_slice).unwrap_or_default();
    let place = own_key.iter().position(|&p| p == at);
    let blank_allowed = at_default(f, "NotBlank", "false");
    let not_blank_known = blank_allowed || at_default(f, "NotBlank", "true");
    let no_where = arm.wheres.as_ref().is_none_or(Vec::is_empty);
    let one_const = matches!(
        arm.wheres.as_deref(),
        Some([RelationWhere::Value { filter: false, .. }])
    );
    let key = key_types(related_schema);
    let to_pair = matches!(key.as_slice(), [Integer, C20] | [C20, Integer]);
    let normal_field = f.stored && !f.flow_filter;
    let by_keys = normal_field
        && no_where
        && match (key_types(own_schema).as_slice(), place, &f.ty) {
            ([Integer, C20], Some(1), _) => matches!(key.as_slice(), [C20]),
            ([Integer, C20], None, C20) => to_pair || matches!(key.as_slice(), [C20, Text(Some(30))]),
            ([Integer, C20], None, Integer) => to_pair,
            ([C20, Integer], Some(0), _) => not_blank_known && matches!(key.as_slice(), [C20]),
            ([C20, Integer], Some(1), _) => blank_allowed && matches!(key.as_slice(), [Integer]),
            ([C20], Some(0), _) => blank_allowed && (to_pair || matches!(key.as_slice(), [C20])),
            ([Integer], None, Integer | C10 | C20) => blank_allowed && to_pair,
            ([Integer], Some(0), _) => {
                let key_five = || related_schema.keys[0].iter().all(|&p| related_schema.fields[p].id == 5);
                not_blank_known && to_pair || blank_allowed && matches!(key.as_slice(), [Integer]) && key_five()
            }
            _ => false,
        };
    let by_length = place.is_none()
        && blank_allowed
        && matches!(own_key, [p] if own_schema.fields[*p].ty == *C10 && !own_schema.fields[*p].relation)
        && match (&f.ty, key.as_slice()) {
            (Code(Some(2048)), [C10]) if one_const => f.flow_filter,
            _ if !no_where => false,
            (Code(Some(20 | 250)) | Text(Some(100)) | Integer, [C10]) => f.flow_filter,
            (Code(Some(30 | 2048)), [C10]) => f.flow_filter || normal_field,
            (Code(Some(50)), [C10]) => normal_field,
            (Code(Some(2048)), [C20 | Text(Some(50))] | [C10, C10]) => f.flow_filter,
            _ => false,
        };
    by_keys || by_length
}

/// Whether the relation is a shape the pinned corpus measured (corpus:"RFN Relation Field No Tests"/FieldTable_RelationWithoutField,
/// corpus:"RFN Relation Field No Tests"/FieldTable_FlowFilterExtensionPlatformBaseApp, corpus:"RFN Relation Field No Tests"/FieldTable_FilterOnRelationFieldNo;
/// fields corpus:table:"RFN Source", corpus:tableextension:"RFN Source Ext"), next to the facts [`relation_without_field`]
/// requires. Each fact by equality, as the probe has it:
/// - a Normal or FlowFilter field outside the source's primary key, declared by the table or a table extension of its app,
///   TestTableRelation at its default (ValidateTableRelation = false is measured);
/// - a Code field onto a table of the table's app keyed by one or two Code fields of the same length, with no where or one
///   `const` where; an Integer field onto one keyed by one Integer field, no where; a Guid field onto the platform User
///   table, no where. A where the runtime does not understand reads as none.
fn pinned_shape(
    table: &Object,
    f: &Field,
    declaring: Option<u32>,
    arm: &RelationArm,
    related: &Object,
    related_schema: &Table,
) -> bool {
    let wheres = arm.wheres.as_deref().unwrap_or_default();
    let no_where = wheres.is_empty();
    let one_const = matches!(wheres, [RelationWhere::Value { filter: false, .. }]);
    let outside_key = table.table.as_ref().is_some_and(|s| {
        let place = s.fields.iter().position(|x| x.id == f.id);
        place.is_some_and(|i| !s.keys.first().is_some_and(|k| k.contains(&i)))
    });
    let key = key_types(related_schema);
    let same_app = related.app == table.app;
    let types = match (&f.ty, key.as_slice()) {
        (RtType::Code(n), [RtType::Code(k)]) => same_app && n == k && (no_where || one_const),
        (RtType::Code(n), [RtType::Code(a), RtType::Code(b)]) => {
            same_app && n == a && n == b && (no_where || one_const)
        }
        (RtType::Integer, [RtType::Integer]) => same_app && no_where,
        (RtType::Guid, _) => related.id == Some(USER_TABLE) && no_where,
        _ => false,
    };
    (f.stored || f.flow_filter)
        && declaring == Some(table.app)
        && at_default(f, "TestTableRelation", "true")
        && outside_key
        && types
}

/// Whether a `TableRelation` text starts with an `if` condition.
fn relation_starts_with_if(text: &str) -> bool {
    let t = text.trim_start();
    t.get(..2).is_some_and(|s| s.eq_ignore_ascii_case("if"))
        && !t[2..].starts_with(|c: char| c.is_alphanumeric() || c == '_' || c == '"')
}

/// Whether a `TableRelation` text's last arm has no condition: it has no `if`, or its last `else` is not an
/// `else if`. Words inside quotes or `where(..)` texts are not told apart; a name with the word `else` in it
/// reads as an else arm only when quoted, so quoted parts are skipped.
fn relation_ends_unconditional(text: &str) -> bool {
    if !relation_starts_with_if(text) {
        return true;
    }
    let mut words = Vec::new();
    let mut cur = String::new();
    let mut quote: Option<char> = None;
    for c in text.chars() {
        match quote {
            Some(q) if c == q => quote = None,
            Some(_) => {}
            None if c == '"' || c == '\'' => {
                quote = Some(c);
                if !cur.is_empty() {
                    words.push(std::mem::take(&mut cur));
                }
                words.push(String::from("\u{0}"));
            }
            None if c.is_alphanumeric() || c == '_' => cur.push(c.to_ascii_lowercase()),
            None => {
                if !cur.is_empty() {
                    words.push(std::mem::take(&mut cur));
                }
            }
        }
    }
    if !cur.is_empty() {
        words.push(cur);
    }
    match words.iter().rposition(|w| w == "else") {
        Some(i) => words.get(i + 1).is_some_and(|w| w != "if"),
        None => false,
    }
}
