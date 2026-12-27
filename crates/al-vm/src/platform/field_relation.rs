//! The Field table's RelationTableNo and RelationFieldNo columns (columns 21 and 22) of one field row.
//!
//! Pinned by corpus:"Test Field Classification VTbl"/Field_DataClassification_UndeclaredField_InheritsTheTableDefault, corpus:"Test Field Classification VTbl"/Field_RelationTableNo_DeclaredTableRelation_NamesTheTargetTable,
//! corpus:"Probe Metadata Declaration"/Field_TableNameClassEnabledCaption_FromTheDeclaration, corpus:"Probe Metadata Declaration"/Field_RelationTableAndField_PlainAndConditional, corpus:"Probe Metadata Declaration"/Key_MaintainSIFTIndexAndObsoleteState_FromTheDeclaration, corpus:"Probe Object Metadata Tables" and
//! corpus:"Test TableExt Field Relation". A relation that names no field: metadata/platform-tables/
//! corpus:"RFN Relation Field No Tests" (`pinned_shape`).
//!
//! RelationTableNo and RelationFieldNo of a Field row (`relation_columns`, called by `field_row`). A relation that names a
//! table and no field (`WithoutField`) reads RelationFieldNo 0: a clean pass in main's clean shapes (`pinned_shape`), through
//! the assumption `relation-field-no-without-field` where one measured family holds every fact of the read
//! (`families::measured_family`, the cells in `field_relation/cells.tsv`), and everywhere else as main answered: main's flagged
//! shapes (`main_shapes`), else main's refusal of the read (`not_measured`) or, for a modify() that ends in a condition, of both columns
//! (`columns_unknown`).

mod families;
mod filter_branch;
mod main_shapes;

use super::objects::{Catalog, prop};
use crate::platform::{pos, set};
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
/// rest on, if any. A column whose value is not known refuses its reads (`columns_unknown`).
pub(super) fn relation_columns(
    c: &Catalog,
    table: &Object,
    f: &Field,
    t: &TableDef,
    r: &mut al_data::Row,
) -> Option<Rest> {
    let what = || format!("field '{}' of table '{}'", f.name, table.name);
    let modify_ends_in_a_condition = || {
        format!(
            "{}, the TableRelation a tableextension adds ends in a condition",
            what()
        )
    };
    let not_compiled = |related: &str| format!("{}, whose related table `{related}` is not compiled", what());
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
            return None;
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
            ([], []) if f.relation => {
                return columns_unknown(t, &format!("{}, whose TableRelation is not understood", what()), r);
            }
            ([], []) => None,
            // A relation whose only arm has an `if` condition is conditional too: 0 and 0
            // (corpus:"Probe Object Metadata Tables"/FieldTable_RelationTableNo_OfConditionalRelations,
            // EnumConditionRef; a `where(...)` clause does not make a relation conditional, :FilterConditionRef).
            ([arm], _) if !arm.conditions.is_empty() => return None,
            ([arm], _) => Some((arm.table, arm.field, arm.table_name.clone())),
            // The same with conditions that leave no arm the runtime understands, each of a kind a cell has
            // ([`filter_branch::measured`]): 0 and 0, also when the branch names a field (corpus PR 2287,
            // FieldRelationFieldNoMoreShapes.al, its FilterOneBranch cells; corpus PR 2324, FieldRelationFieldNoTypePairs.al,
            // FieldTable_FlowFilter, ConstBranch, BranchWhere, ModifyFilter and ExtensionFilter). Any other condition keeps main's
            // answer, the arm below (review of PR 10864, round 1, HIGH 1).
            ([], [m]) if !m.conditions.is_empty() && filter_branch::measured(table, m) => {
                return Some(Rest {
                    assumption: Assumption::RelationColumnsFilterBranch,
                    table_too: true,
                });
            }
            ([], [m]) => Some((Some(m.table), m.field, c.objects[m.table].name.clone())),
            // A conditional relation (if ... else if ...) reads 0 and 0 (record/
            // corpus:"Probe Metadata Declaration"/Field_RelationTableAndField_PlainAndConditional, corpus:"Probe Metadata Declaration"/Key_MaintainSIFTIndexAndObsoleteState_FromTheDeclaration).
            _ => return None,
        };
    let names_field = matches!(single, Some((_, Some(_), _)));
    if table_too && (names_field || f.relation_set_by == RelationSetBy::SeveralModifies) {
        return columns_unknown(t, &modify_ends_in_a_condition(), r);
    }
    // Created By and Modified By relate to the User table's field 0 (record/
    // corpus:"Probe Metadata Declaration"/Field_TableNameClassEnabledCaption_FromTheDeclaration).
    if matches!(f.id, 2_000_000_002 | 2_000_000_004) {
        set!(r, t, 21, Value::Integer(USER_TABLE as i32));
        set!(r, t, 22, Value::Integer(0));
        return None;
    }
    if let Some((table_index, field, table_name)) = single {
        let Some(rt) = table_index else {
            return columns_unknown(t, &not_compiled(&table_name), r);
        };
        let related = &c.objects[rt];
        let Some(related_schema) = &related.table else {
            return columns_unknown(t, &not_compiled(&table_name), r);
        };
        set!(r, t, 21, Value::Integer(related.id.unwrap_or(0) as i32));
        let rest = Rest {
            assumption: Assumption::RelationFieldNoWithoutField,
            table_too,
        };
        if let Some(p) = field {
            set!(
                r,
                t,
                22,
                Value::Integer(related_schema.fields.get(p).map_or(0, |x| x.id) as i32)
            );
            return None;
        }
        // No field written: 0, the related table's number next to it. Without that column the 0 reads as "no relation".
        if let Err(missing) = pos(t, 21) {
            set!(r, t, 22, Value::Unknown(String::from(missing).into()));
            return None;
        }
        let relation = WithoutField {
            table,
            f,
            declaring: f.declared_in.and_then(|i| c.objects.get(i as usize)),
            modifier: extensions_app(c, table),
            arm: f.relation_arms.first(),
            related,
            related_schema,
        };
        // Main's clean shape keeps main's clean answer, before any other.
        if relation.pinned_shape() {
            set!(r, t, 22, Value::Integer(0));
            return None;
        }
        if relation.measured_family(table_too) {
            set!(r, t, 22, Value::Integer(0));
            return Some(rest);
        }
        // No family holds the read: main's answer. RelationTableNo rests on the entry too, so neither column is served
        // (review of PR 10861, round 3, HIGH 1).
        if table_too {
            return columns_unknown(t, &modify_ends_in_a_condition(), r);
        }
        if relation.mains_flagged_shape(c) {
            set!(r, t, 22, Value::Integer(0));
            return Some(rest);
        }
        set!(r, t, 22, not_measured(t, &what()));
        return None;
    }
    None
}

/// Main's refusal of a read of RelationFieldNo of a relation that names a table and no field, in no shape main served.
fn not_measured(t: &TableDef, what: &str) -> Value {
    super::unknown(
        t,
        22,
        &format!("{what}, a TableRelation without a field of a shape not measured"),
    )
}

/// The app of every table extension of `table`, when they are all of one app: the app of the one whose modify() set a
/// relation.
fn extensions_app(c: &Catalog, table: &Object) -> Option<u32> {
    let mut apps = table
        .table
        .as_ref()?
        .extensions
        .iter()
        .filter_map(|&i| c.objects.get(i))
        .map(|o| o.app);
    let first = apps.next()?;
    apps.all(|a| a == first).then_some(first)
}

/// Neither relation column of `whose` relation is known: a read, a filter or an order that uses one is refused. The row's
/// other columns do not come from the relation, so they read (corpus:"LT Y2 Field Row SystemId"/FieldRow_SystemId_FilterAndGetBySystemId
/// scans every Field row).
fn columns_unknown(t: &TableDef, whose: &str, r: &mut al_data::Row) -> Option<Rest> {
    for id in [21, 22] {
        set!(r, t, id, super::unknown(t, id, whose));
    }
    None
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
/// Its RelationFieldNo is 0 and its RelationTableNo the related table where a measured family holds the read
/// ([`WithoutField::measured_family`]); elsewhere main's answer stands.
struct WithoutField<'a> {
    table: &'a Object,
    f: &'a Field,
    /// The object that declares the field: its table, or a table extension.
    declaring: Option<&'a Object>,
    /// The app of the table extensions of `table`, when they are of one app (`extensions_app`).
    modifier: Option<u32>,
    /// The relation as the runtime applies it; `None`: it does not understand all of it, and the compile found the table.
    arm: Option<&'a RelationArm>,
    related: &'a Object,
    related_schema: &'a Table,
}

impl WithoutField<'_> {
    /// Whether one measured family holds every fact of the read (`families`; owner's decision on PR 10861, 2026-12-18).
    fn measured_family(&self, table_too: bool) -> bool {
        families::facts(self, table_too).is_some_and(|read| families::measured_family(&read).is_some())
    }

    /// Whether the relation is one of main's flagged shapes (`main_shapes`), which main read only with one arm and no relation
    /// text of a table extension.
    fn mains_flagged_shape(&self, c: &Catalog) -> bool {
        match (self.f.relation_arms.as_slice(), self.f.relation_texts.is_empty()) {
            ([arm], true) => main_shapes::main_assumed(c, self.table, self.f, arm, self.related, self.related_schema),
            _ => false,
        }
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
            && self.declaring.map(|o| o.app) == Some(table.app)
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
