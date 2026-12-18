//! The Field table's RelationTableNo and RelationFieldNo columns (columns 21 and 22) of one field row.
//!
//! Pinned by corpus:"Test Field Classification VTbl"/Field_DataClassification_UndeclaredField_InheritsTheTableDefault, corpus:"Test Field Classification VTbl"/Field_RelationTableNo_DeclaredTableRelation_NamesTheTargetTable,
//! corpus:"Probe Metadata Declaration"/Field_TableNameClassEnabledCaption_FromTheDeclaration, corpus:"Probe Metadata Declaration"/Field_RelationTableAndField_PlainAndConditional, corpus:"Probe Metadata Declaration"/Key_MaintainSIFTIndexAndObsoleteState_FromTheDeclaration, corpus:"Probe Object Metadata Tables" and
//! corpus:"Test TableExt Field Relation". A relation that names no field: metadata/platform-tables/
//! corpus:"RFN Relation Field No Tests" (`pinned_shape`).
//!
//! RelationTableNo and RelationFieldNo of a Field row (`relation_columns`, called by `field_row`); a relation that names a
//! table and no field reads RelationFieldNo 0 by one rule (`WithoutField`): a clean pass in main's clean shapes
//! (`pinned_shape`), through the assumption `relation-field-no-without-field` in the others, and a read of it is refused where
//! a fact has no cell (`unmeasured`).

use super::objects::{Catalog, prop};
use super::pos;
use al_builtins::assumptions::Assumption;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;
use al_ir::{Field, ObjectHead as Object, RelationArm, RelationSetBy, RelationWhere, Table};

/// The platform User table, the target of `TableRelation = User`.
const USER_TABLE: u32 = 2_000_000_120;

/// The unprobed assumption that values of a Field row rest on.
pub(super) struct Rest {
    pub assumption: Assumption,
    /// RelationTableNo rests on it too, not only RelationFieldNo.
    pub table_too: bool,
}

/// Writes RelationTableNo and RelationFieldNo of field `f` of `table` into row `r`, with the assumption the values written
/// rest on, if any. `Err`: the whole row is refused.
pub(super) fn relation_columns(
    c: &Catalog,
    table: &Object,
    f: &Field,
    t: &TableDef,
    r: &mut al_data::Row,
) -> Result<Option<Rest>, String> {
    let what = || format!("field '{}' of table '{}'", f.name, table.name);
    // The one related table of a relation: from the arms the runtime understands, or, for a relation
    // with a `filter(...)` condition, from the tables and fields the compile kept (`relation_meta`).
    // A relation a tableextension's `modify(..) { TableRelation }` extended (one property per object, the base's
    // first): a conditional base relation reads 0 whatever the extension adds (tableextension/
    // corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseConditional_ExtUnconditional_XY, corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseElseArm_ExtConditional_XY, corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_TwoExtensions_Conditional_XY, corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_TwoExtensions_Unconditional_XY). An unconditional base relation keeps its table when
    // the extension's relation ends in an unconditional arm (an unconditional relation corpus:"Test TableExt Field Relation"/TableExt_ModifyTableRelation_Unconditional_ValidateUsesWhichTable, an else arm corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseUnconditional_ExtElseArm_XY); an
    // extension relation that ends in a condition leaves both columns as the base relation has them too when the base
    // relation names no field (corpus PR 2287 at 239edfcf, FieldRelationFieldNoMoreShapes.al:2260
    // FieldTable_Modify_VendorThenConditional, through the assumption); with a field named, or with the relations of two or
    // more extensions, that is not measured.
    let relations: Vec<&str> = f.relation_texts.iter().map(String::as_str).collect();
    let mut table_too = false;
    if relations.len() > 1 {
        if relation_starts_with_if(relations[0]) {
            return Ok(None);
        }
        table_too = !relations[1..].iter().all(|t| relation_ends_unconditional(t));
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
    let names_field = matches!(single, Some((_, Some(_), _)));
    if table_too && (names_field || f.relation_set_by == RelationSetBy::SeveralModifies) {
        return Err(conditional_modify_refused(&what()));
    }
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
        let rest = Rest {
            assumption: Assumption::RelationFieldNoWithoutField,
            table_too,
        };
        if let Some(p) = field {
            r[pos(t, 22)] = Value::Integer(related_schema.fields.get(p).map_or(0, |x| x.id) as i32);
            return Ok(None);
        }
        // No field written: 0, the related table's number next to it.
        let relation = WithoutField {
            table,
            f,
            declaring: f.declared_in.and_then(|i| c.objects.get(i as usize)).map(|o| o.app),
            arm: f.relation_arms.first(),
            related,
            related_schema,
        };
        // Main's clean shape keeps main's clean answer, before any refusal below.
        if relation.pinned_shape() {
            r[pos(t, 22)] = Value::Integer(0);
            return Ok(None);
        }
        if let Some(why) = relation.unmeasured() {
            // RelationTableNo rests on the entry too: without a cell for the rest of the shape, main's row refusal (review of
            // PR 10861, round 3, HIGH 1).
            if table_too {
                return Err(conditional_modify_refused(&what()));
            }
            r[pos(t, 22)] = super::unknown(
                t,
                22,
                &format!(
                    "{}, a TableRelation without a field of a shape not measured ({why})",
                    what()
                ),
            );
            return Ok(None);
        }
        r[pos(t, 22)] = Value::Integer(0);
        return Ok(Some(rest));
    }
    Ok(None)
}

/// Main's refusal of the Field row of a relation that a tableextension's `modify()` ends in a condition.
fn conditional_modify_refused(what: &str) -> String {
    format!(
        "{what}: the TableRelation a tableextension adds ends in a condition; the Field row of such a relation is not pinned"
    )
}

/// Whether property `name` of `o` is absent or one of `values`.
fn table_prop_in(o: &Object, name: &str, values: &[&str]) -> bool {
    prop(o, name).is_none_or(|v| values.iter().any(|x| v.trim().eq_ignore_ascii_case(x)))
}

/// Whether property `name` of `f` is absent or one of `values`.
fn field_prop_in(f: &Field, name: &str, values: &[&str]) -> bool {
    f.properties
        .iter()
        .filter(|(n, _)| n.eq_ignore_ascii_case(name))
        .all(|(_, v)| values.iter().any(|x| v.trim().eq_ignore_ascii_case(x)))
}

/// A relation that names the table `related` and no field, and is not conditional.
///
/// Its RelationFieldNo is 0 and its RelationTableNo the related table, whatever the source field's type, class, properties and
/// place in its own key, the where(), the related table's key and the apps of the two tables and of the declaring table
/// extension are, also onto the field's own table (the cells: the entry `relation-field-no-without-field`). Only what
/// [`WithoutField::unmeasured`] names has no cell.
struct WithoutField<'a> {
    table: &'a Object,
    f: &'a Field,
    /// The app that declares the field.
    declaring: Option<u32>,
    /// The relation as the runtime applies it; `None`: it does not understand all of it, and the compile found the table.
    arm: Option<&'a RelationArm>,
    related: &'a Object,
    related_schema: &'a Table,
}

impl WithoutField<'_> {
    /// The fact of the relation that no cell has; a read of RelationFieldNo is refused then.
    fn unmeasured(&self) -> Option<&'static str> {
        let (table, f, related) = (self.table, self.f, self.related);
        if !self.arm.is_none_or(|arm| names_table_alone(arm, related)) {
            return Some("a field that Field does not list");
        }
        // One `if` branch with a filter condition: the Field row of such a relation is not the rule's.
        if self.arm.is_none() && f.relation_texts.is_empty() {
            return Some("a relation the runtime does not understand");
        }
        // A relation that two or more modify() blocks set: no measured rule picks the one that counts (corpus PR 2287 at
        // 239edfcf, FieldRelationFieldNoMoreShapes.al:48, lists modify() "by two extensions at once" as not measured; a corpus
        // probe, not opened yet, measures it).
        if f.relation_set_by == RelationSetBy::SeveralModifies {
            return Some("a relation that two or more modify() blocks set; no measured rule picks one");
        }
        let in_database = |o| table_prop_in(o, "TableType", &["Normal", "Temporary"]);
        if !in_database(table) || !in_database(related) {
            return Some("a table of an external TableType");
        }
        if !field_prop_in(f, "ObsoleteState", &["No", "Pending", "Removed"]) {
            return Some("a field that is to move");
        }
        // Within one app a removed table and a modify() with a where() read as any other (corpus PR 2324, open,
        // FieldRelationFieldNoTypePairs.al: FieldTable_RemovedSource, FieldTable_RemovedField and FieldTable_ModifyWhere). A moved table and one that is to move
        // have no cell there: 0 is main's answer for them.
        if related.app == table.app {
            return None;
        }
        if !table_prop_in(table, "ObsoleteState", &["No", "Pending", "Removed"])
            || !table_prop_in(related, "ObsoleteState", &["No", "Pending"])
        {
            return Some("a moved table, or a removed one of another app");
        }
        let has_where = self
            .arm
            .is_some_and(|arm| arm.wheres.as_ref().is_none_or(|w| !w.is_empty()))
            || f.relation_texts.iter().any(|t| t.to_lowercase().contains("where"));
        // One that modify() adds to the field's own relation changes neither column (FieldTable_ModifyWhere, the two Vendor cells).
        if f.relation_set_by == RelationSetBy::OneModify && f.relation_texts.is_empty() && has_where {
            return Some("modify() that gives the field a where() onto a table of another app");
        }
        // Across apps only a Public related table has cells (corpus PRs 2274 and 2291), whichever app declares the field.
        if !table_prop_in(related, "Access", &["Public"]) {
            return Some("a table of another app that is not Public");
        }
        None
    }

    /// Whether the relation is main's clean shape, main's predicate fact for fact (`no_field_measured` before issue 10396).
    /// Pinned by corpus:"RFN Relation Field No Tests"/FieldTable_RelationWithoutField,
    /// corpus:"RFN Relation Field No Tests"/FieldTable_FlowFilterExtensionPlatformBaseApp, corpus:"RFN Relation Field No Tests"/FieldTable_FilterOnRelationFieldNo
    /// (fields corpus:table:"RFN Source", corpus:tableextension:"RFN Source Ext"), each fact by equality as the probe has it:
    /// - one arm, the related table named alone, also after a namespace;
    /// - a Normal or FlowFilter field outside the source's primary key, declared by the table or a table extension of its app,
    ///   TestTableRelation, ObsoleteState and Enabled at their defaults (ValidateTableRelation = false is measured); both
    ///   tables of TableType Normal, two different tables;
    /// - a Code field onto another table of the table's app keyed by one or two Code fields of the same length, with no where or
    ///   one `const` where; an Integer field onto one keyed by one Integer field, no where; a Guid field onto the platform User
    ///   table, no where.
    ///
    /// Main's clean answer kept, where the probe has no such field: the tables' ObsoleteState is not read, a where() the
    /// runtime does not read counts as no where, and one relation text is the field's own also when one modify() gave it.
    /// Corpus PR 2287 (merged as 239edfcf, not pinned yet; FieldRelationFieldNoMoreShapes.al) measures 0 for these:
    /// FieldTable_State_PendingTable (:2316), the FieldTable_Where_ cells (:1347-1641) and FieldTable_Modify_BareToOwn (:2176).
    fn pinned_shape(&self) -> bool {
        let (table, f, related) = (self.table, self.f, self.related);
        // `relation_texts` is empty when the field has one TableRelation text.
        let ([arm], true) = (f.relation_arms.as_slice(), f.relation_texts.is_empty()) else {
            return false;
        };
        // `None`: a where() the runtime does not read.
        let no_where = matches!(arm.wheres.as_deref(), None | Some([]));
        let one_const = matches!(
            arm.wheres.as_deref(),
            Some([RelationWhere::Value { filter: false, .. }])
        );
        let outside_key = table.table.as_ref().is_some_and(|s| {
            let place = s.fields.iter().position(|x| x.id == f.id);
            place.is_some_and(|i| !s.keys.first().is_some_and(|k| k.contains(&i)))
        });
        let normal = |o| table_prop_in(o, "TableType", &["Normal"]);
        let tables = normal(table) && normal(related) && related.id.is_some() && related.id != table.id;
        let key = key_types(self.related_schema);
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
        names_table_alone(arm, related)
            && (f.stored || f.flow_filter)
            && self.declaring == Some(table.app)
            && field_prop_in(f, "TestTableRelation", &["true"])
            && field_prop_in(f, "ObsoleteState", &["No"])
            && field_prop_in(f, "Enabled", &["true"])
            && tables
            && outside_key
            && types
    }
}

/// Whether `arm` names the table `related` alone, also after a namespace (a relation onto SystemRowVersion is lowered to no
/// field and names the field after the table).
fn names_table_alone(arm: &RelationArm, related: &Object) -> bool {
    let name = arm.table_name.replace('"', "");
    let n = related.name.len();
    name.eq_ignore_ascii_case(&related.name)
        || name.len() > n
            && name.is_char_boundary(name.len() - n - 1)
            && name[name.len() - n - 1..].eq_ignore_ascii_case(&format!(".{}", related.name))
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
