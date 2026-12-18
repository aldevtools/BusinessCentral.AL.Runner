//! The Field table's RelationTableNo and RelationFieldNo columns (columns 21 and 22) of one field row.
//!
//! Pinned by corpus:"Test Field Classification VTbl"/Field_DataClassification_UndeclaredField_InheritsTheTableDefault, corpus:"Test Field Classification VTbl"/Field_RelationTableNo_DeclaredTableRelation_NamesTheTargetTable,
//! corpus:"Probe Metadata Declaration"/Field_TableNameClassEnabledCaption_FromTheDeclaration, corpus:"Probe Metadata Declaration"/Field_RelationTableAndField_PlainAndConditional, corpus:"Probe Metadata Declaration"/Key_MaintainSIFTIndexAndObsoleteState_FromTheDeclaration, corpus:"Probe Object Metadata Tables" and
//! corpus:"Test TableExt Field Relation". A relation that names no field: metadata/platform-tables/
//! corpus:"RFN Relation Field No Tests" (`no_field_measured`).
//!
//! RelationTableNo and RelationFieldNo of a Field row (`relation_columns`, called by `field_row`); a
//! relation without a field reads RelationFieldNo 0 in the shapes `no_field_measured` allows
//! (corpus:"RFN Relation Field No Tests"), in the key shapes of issue 8592 through the
//! assumption `relation-field-no-key-shapes` (`ASSUMED_SHAPES`), in the source-field lengths of issue 9803 through
//! `relation-field-no-source-lengths` (`source_lengths_shape`), and refuses a read of it in every other.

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
            // The same with conditions that leave no arm the runtime understands, each of a kind a cell has
            // ([`measured_filter_branch`]): 0 and 0, also when the branch names a field (corpus PR 2287,
            // FieldRelationFieldNoMoreShapes.al, its FilterOneBranch cells; corpus PR 2324, open, FieldRelationFieldNoTypePairs.al,
            // FieldTable_FlowFilter, ConstBranch, BranchWhere, ModifyFilter and ExtensionFilter). Any other condition keeps main's
            // answer, the arm below (review of PR 10864, round 1, HIGH 1).
            ([], [m]) if !m.conditions.is_empty() && measured_filter_branch(table, m) => {
                return Ok(Some(Assumption::RelationColumnsFilterBranch));
            }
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
        // No field written: 0 in the shapes corpus:"RFN Relation Field No Tests" measured, refused in every other.
        let measured = match f.relation_arms.as_slice() {
            // `relation_texts` is empty when no tableextension `modify` extended the relation.
            [arm] if relations.is_empty() => no_field_measured(c, table, f, arm, related, related_schema),
            _ => NoField::NotMeasured,
        };
        let assumed = match measured {
            NoField::Pinned => None,
            NoField::Assumed(a) => Some(a),
            NoField::NotMeasured => {
                r[pos(t, 22)] = super::unknown(
                    t,
                    22,
                    &format!("{}, a TableRelation without a field of a shape not measured", what()),
                );
                return Ok(None);
            }
        };
        r[pos(t, 22)] = Value::Integer(0);
        return Ok(assumed);
    }
    Ok(None)
}

/// Whether every condition of the one branch `m` is of a kind the cells of `relation-columns-filter-branch` have: a `filter(...)`
/// (on an Option, a Code and an Integer field; corpus PR 2287 FilterOneBranch, FilterFilterOneBranch, ConstFilterOneBranch), an
/// Option `const(...)` of a named member beside a filter (ConstFilterOneBranch: `Kind = const(A), Level = filter(1 .. 5)`), and a
/// `const(...)` the runtime does not apply on a blank Option member that is not the first or on a DateTime (corpus PR 2324,
/// ConstBranch). The cells have one and two conditions (corpus PR 2287, FilterFilterOneBranch and ConstFilterOneBranch); a branch
/// with more keeps main's answer until a cell reads it.
fn measured_filter_branch(table: &Object, m: &al_ir::MetaRelationArm) -> bool {
    let Some(schema) = table.table.as_ref() else {
        return false;
    };
    // The condition counts the cells have.
    if m.conditions.len() > 2 {
        return false;
    }
    let any_filter = m.filters.iter().any(|f| *f);
    m.conditions.iter().enumerate().all(|(i, &pos)| {
        if m.filters.get(i).copied().unwrap_or(false) {
            return true;
        }
        // `const(" ")` on a blank member that is not the first: lowering decides it (al-sema `blank_member_not_first`).
        if m.blank_not_first.get(i).copied().unwrap_or(false) {
            return true;
        }
        let member = m.values.get(i).cloned().flatten().and_then(|v| v.parse::<usize>().ok());
        match schema.fields.get(pos).map(|f| &f.ty) {
            Some(RtType::DateTime) => true,
            Some(RtType::Option(members)) => match member.and_then(|o| members.get(o).map(|name| (o, name))) {
                Some((_, name)) if name.trim().is_empty() => false,
                Some(_) => any_filter,
                None => false,
            },
            _ => false,
        }
    })
}

/// What [`no_field_measured`] found for a relation that names a table and no field.
enum NoField {
    /// A shape the pinned corpus measured.
    Pinned,
    /// A shape of [`ASSUMED_SHAPES`] (`relation-field-no-key-shapes`) or of [`source_lengths_shape`]
    /// (`relation-field-no-source-lengths`), through the assumption it carries.
    Assumed(Assumption),
    /// Any other shape: a read of RelationFieldNo is refused.
    NotMeasured,
}

/// A field type of the shapes corpus PRs 1546, 1688 and 1745 measured, length included.
#[derive(Clone, Copy, PartialEq)]
enum Measured {
    Integer,
    Code10,
    Code20,
    Text30,
}

fn measured_type(t: &RtType) -> Option<Measured> {
    match t {
        RtType::Integer => Some(Measured::Integer),
        RtType::Code(Some(10)) => Some(Measured::Code10),
        RtType::Code(Some(20)) => Some(Measured::Code20),
        RtType::Text(Some(30)) => Some(Measured::Text30),
        _ => None,
    }
}

/// One shape of [`ASSUMED_SHAPES`], every fact required by equality.
struct Shape {
    /// The types of the source table's primary key.
    source_key: &'static [Measured],
    /// The source field's position in that key (`None`: outside the key).
    place: Option<usize>,
    /// The source field's type.
    source: Measured,
    /// Whether the source field has `NotBlank = true`; `None`: not read (the rows of corpus PR 1546).
    not_blank: Option<bool>,
    /// The types of the target's primary key.
    target_key: &'static [Measured],
    /// The field numbers of the target's primary key; `None`: not read (every row but the control of corpus PR 1745).
    target_key_ids: Option<&'static [u32]>,
}

/// The source keys of the probes, also target keys: (Integer, Code[20]), table 75929 "RFN Source Keyed" of corpus PR 1546
/// (FieldRelationFieldNo.al:570-591); (Code[20], Integer) and (Code[20]), tables 75932-75934 of corpus PR 1688
/// (FieldRelationFieldNo.al:652-701 at a05f12d6).
const INT_CODE: &[Measured] = &[Measured::Integer, Measured::Code20];
const CODE_INT: &[Measured] = &[Measured::Code20, Measured::Integer];
const CODE: &[Measured] = &[Measured::Code20];
/// The source key of corpus PR 1745 (merged as d52e2063, not yet pinned; table 75935 "MD RelFieldNo IntKey Src",
/// FieldRelationFieldNoIntKeySource.al:21-43), also a target key of corpus PR 1688.
const INT: &[Measured] = &[Measured::Integer];
/// The other target key of the probes.
const CODE_TEXT: &[Measured] = &[Measured::Code20, Measured::Text30];

const fn shape(
    source_key: &'static [Measured],
    place: Option<usize>,
    source: Measured,
    not_blank: Option<bool>,
    target_key: &'static [Measured],
) -> Shape {
    Shape {
        source_key,
        place,
        source,
        not_blank,
        target_key,
        target_key_ids: None,
    }
}

/// The shapes corpus PR 1546 (merged, not yet pinned; FieldRelationFieldNo.al:382-447, tables :516-591) and corpus PR
/// 1688 (open; the named tests of FieldRelationFieldNo.al at a05f12d6) measured, each 0. The controls (:371 of 1546,
/// `FieldTable_NoField_CodeIntegerKeyedControlOutsideKey` of 1688: a Code[20] field outside its key onto one Code[20]
/// key field) are pinned shapes of [`no_field_measured`]. Corpus PR 1745 (merged as d52e2063, not yet pinned;
/// FieldRelationFieldNoIntKeySource.al, codeunit 75936) measured the last thirteen, each 0, the last one the control of
/// its key-field cells (:201, an Integer whole key onto a target keyed by one Integer field, the key on field 5); its
/// other control (:78 `FieldTable_IntKeySource_NoField_ControlCodeKey`, a Code[20] field onto one Code[20] key field) is
/// a pinned shape too.
const ASSUMED_SHAPES: [Shape; 23] = [
    // 1546 :382, the second field of its own (Integer, Code[20]) key.
    shape(INT_CODE, Some(1), Measured::Code20, None, CODE),
    // 1546 :393
    shape(INT_CODE, None, Measured::Code20, None, CODE_TEXT),
    // 1546 :404
    shape(INT_CODE, None, Measured::Integer, None, INT_CODE),
    // 1546 :415
    shape(INT_CODE, None, Measured::Code20, None, INT_CODE),
    // 1546 :426
    shape(INT_CODE, None, Measured::Code20, None, CODE_INT),
    // 1546 :437
    shape(INT_CODE, None, Measured::Integer, None, CODE_INT),
    // 1688 :485 FieldTable_NoField_SourceFirstOfCodeIntegerKey, the first field of its own (Code[20], Integer) key.
    shape(CODE_INT, Some(0), Measured::Code20, Some(false), CODE),
    // 1688 :495 FieldTable_NoField_SourceFirstOfCodeIntegerKeyNotBlank, the same with NotBlank = true (issue 8592).
    shape(CODE_INT, Some(0), Measured::Code20, Some(true), CODE),
    // 1688 :505 FieldTable_NoField_SourceSecondOfCodeIntegerKey, the second field onto one Integer key field.
    shape(CODE_INT, Some(1), Measured::Integer, Some(false), INT),
    // 1688 :515 FieldTable_NoField_SourceIsWholeCodeKey, the field its table's whole key.
    shape(CODE, Some(0), Measured::Code20, Some(false), CODE),
    // 1745 :58 FieldTable_IntKeySource_NoField_CodeToIntegerCodeKey, a field outside its own Integer key.
    shape(INT, None, Measured::Code20, Some(false), INT_CODE),
    // 1745 :68 FieldTable_IntKeySource_NoField_CodeToCodeIntegerKey
    shape(INT, None, Measured::Code20, Some(false), CODE_INT),
    // 1745 :108 FieldTable_IntKeySource_NoField_IntegerToIntegerCodeKey
    shape(INT, None, Measured::Integer, Some(false), INT_CODE),
    // 1745 :118 FieldTable_IntKeySource_NoField_IntegerToCodeIntegerKey
    shape(INT, None, Measured::Integer, Some(false), CODE_INT),
    // 1745 :128 FieldTable_IntKeySource_NoField_Code10ToIntegerCodeKey
    shape(INT, None, Measured::Code10, Some(false), INT_CODE),
    // 1745 :138 FieldTable_IntKeySource_NoField_Code10ToCodeIntegerKey
    shape(INT, None, Measured::Code10, Some(false), CODE_INT),
    // 1745 :161 FieldTable_KeyField_Integer_NoField_ToIntegerCodeKey, the field its table's only key field (tables :233-349).
    shape(INT, Some(0), Measured::Integer, Some(false), INT_CODE),
    // 1745 :171 FieldTable_KeyField_Integer_NoField_ToCodeIntegerKey
    shape(INT, Some(0), Measured::Integer, Some(false), CODE_INT),
    // 1745 :181 FieldTable_KeyField_IntegerNotBlank_NoField_ToIntegerCodeKey, the same with NotBlank = true.
    shape(INT, Some(0), Measured::Integer, Some(true), INT_CODE),
    // 1745 :191 FieldTable_KeyField_IntegerNotBlank_NoField_ToCodeIntegerKey
    shape(INT, Some(0), Measured::Integer, Some(true), CODE_INT),
    // 1745 :211 FieldTable_KeyField_Code_NoField_ToIntegerCodeKey
    shape(CODE, Some(0), Measured::Code20, Some(false), INT_CODE),
    // 1745 :221 FieldTable_KeyField_Code_NoField_ToCodeIntegerKey
    shape(CODE, Some(0), Measured::Code20, Some(false), CODE_INT),
    // 1745 corpus:"RFN Relation Field No Tests"/FieldTable_ConditionalRelations FieldTable_KeyField_Integer_NoField_ControlKeyFive, onto 75921 "RFN Target Key Five", keyed by one Integer
    // field, the key on field 5 (corpus:table:"RFN Target Key Five"; field 1 is Desc, Text[30]).
    Shape {
        target_key_ids: Some(&[5]),
        ..shape(INT, Some(0), Measured::Integer, Some(false), INT)
    },
];

/// Whether `f` has `NotBlank = true` (`Some(true)`), the default (`Some(false)`: no property, or `false`), or another value.
fn not_blank(f: &Field) -> Option<bool> {
    let mut v = false;
    for (_, x) in f.properties.iter().filter(|(n, _)| n.eq_ignore_ascii_case("NotBlank")) {
        match x.trim() {
            t if t.eq_ignore_ascii_case("true") => v = true,
            t if t.eq_ignore_ascii_case("false") => {}
            _ => return None,
        }
    }
    Some(v)
}

/// The fields of `schema`'s primary key and the position of `f` in it (`None`: outside the key); `None` when `f` is no field of
/// `schema`.
fn own_key<'a>(schema: &'a Table, f: &Field) -> Option<(Vec<&'a Field>, Option<usize>)> {
    let own = schema.keys.first().map(Vec::as_slice).unwrap_or_default();
    let idx = schema.fields.iter().position(|x| x.id == f.id)?;
    let fields = own.iter().map(|&p| schema.fields.get(p)).collect::<Option<Vec<_>>>()?;
    Some((fields, own.iter().position(|&p| p == idx)))
}

/// Whether field `f` of `table` onto a target keyed by fields of types `key`, numbered `key_ids`, is one of
/// [`ASSUMED_SHAPES`].
fn assumed_shape(table: &Object, f: &Field, key: &[&RtType], key_ids: &[u32]) -> bool {
    let Some((own, place)) = table.table.as_ref().and_then(|s| own_key(s, f)) else {
        return false;
    };
    let own_types: Option<Vec<Measured>> = own.iter().map(|x| measured_type(&x.ty)).collect();
    let key_types: Option<Vec<Measured>> = key.iter().map(|t| measured_type(t)).collect();
    let (Some(own_types), Some(key_types), Some(source)) = (own_types, key_types, measured_type(&f.ty)) else {
        return false;
    };
    ASSUMED_SHAPES.iter().any(|s| {
        s.source_key == own_types.as_slice()
            && s.place == place
            && s.source == source
            && s.not_blank.is_none_or(|b| not_blank(f) == Some(b))
            && s.target_key == key_types.as_slice()
            && s.target_key_ids.is_none_or(|ids| ids == key_ids)
    })
}

/// Whether a relation's `where` is none or one `const` condition, the two forms the probes measured.
#[derive(Clone, Copy)]
enum Where {
    None,
    OneConst,
}

/// Whether field `f` of `table` onto a target keyed by fields of types `key` is a shape of corpus PR 1750 (open; issue 9803;
/// FieldRelationFieldNoSourceLengths.al at 409a8101, tests FieldTable_NoField_FlowFilterLengthsOntoCode10Key,
/// _NormalLengthsOntoCode10Key, _FlowFilterCode2048OntoOtherKeys, _FlowFilterOtherTypesAndWhere), 0 through the assumption
/// `relation-field-no-source-lengths`. Each fact by equality: the source table's primary key is one Code[10] field with no
/// TableRelation, `f` is outside it with no NotBlank, and the class, type, target key and where are one cell of the probe. The
/// Code[10] FlowFilter onto the Code[10] key is a pinned shape (`no_field_measured`), not repeated here.
fn source_lengths_shape(table: &Object, f: &Field, key: &[&RtType], wh: Where) -> bool {
    let Some((own, None)) = table.table.as_ref().and_then(|s| own_key(s, f)) else {
        return false;
    };
    let [pk] = own.as_slice() else {
        return false;
    };
    if pk.ty != RtType::Code(Some(10)) || pk.relation || not_blank(f) != Some(false) {
        return false;
    }
    let flow = f.flow_filter;
    let normal = f.stored && !f.flow_filter;
    match (&f.ty, key, wh) {
        (RtType::Code(Some(20 | 250)), [RtType::Code(Some(10))], Where::None) => flow,
        (RtType::Code(Some(30 | 2048)), [RtType::Code(Some(10))], Where::None) => flow || normal,
        (RtType::Code(Some(50)), [RtType::Code(Some(10))], Where::None) => normal,
        (RtType::Text(Some(100)) | RtType::Integer, [RtType::Code(Some(10))], Where::None) => flow,
        (RtType::Code(Some(2048)), [RtType::Code(Some(20)) | RtType::Text(Some(50))], Where::None) => flow,
        (RtType::Code(Some(2048)), [RtType::Code(Some(10)), RtType::Code(Some(10))], Where::None) => flow,
        (RtType::Code(Some(2048)), [RtType::Code(Some(10))], Where::OneConst) => flow,
        _ => false,
    }
}

/// The shapes of a relation that names a table and no field whose RelationFieldNo BC gives as 0, the target table staying
/// RelationTableNo (corpus:"RFN Relation Field No Tests"/FieldTable_RelationWithoutField, corpus:"RFN Relation Field No Tests"/FieldTable_FlowFilterExtensionPlatformBaseApp
/// FieldTable_FlowFilterExtensionPlatformBaseApp, corpus:"RFN Relation Field No Tests"/FieldTable_FilterOnRelationFieldNo; fields corpus:table:"RFN Source", corpus:tableextension:"RFN Source Ext").
/// Each fact is required by equality, as the probe has it:
/// - one arm, no condition (the caller), the target named alone, also after a namespace (`table_name`; a relation onto
///   SystemRowVersion is lowered to no field and names the field after the table);
/// - a Normal (corpus:table:"RFN Source") or FlowFilter (corpus:table:"RFN Source") field, declared by the table or a table extension of the table's app (corpus:tableextension:"RFN Source Ext");
/// - the field has no ObsoleteState, Enabled or TestTableRelation other than the default (none in the probe;
///   ValidateTableRelation = false is measured, :120-124);
/// - source and target tables of TableType Normal, two different tables, the field outside the source's primary key
///   (:80-131, key on Id);
/// - a Code field onto a table of the table's app keyed by one Code field of the same length (Code[20], :88, :28) or by two
///   Code fields of the same length (Code[10], :93, :62-63), with no where or one `const` where (:96, :97); an Integer field
///   onto one keyed by one Integer field (:91, :46), no where; a Guid field onto the platform User table (:118), no where.
///
/// [`NoField::Assumed`] (issue 8592): a shape of [`ASSUMED_SHAPES`], with the facts above but for the keys, narrowed to what
/// the probes had: a Normal field the table itself declares, no where, the target of the table's app.
fn no_field_measured(
    c: &Catalog,
    table: &Object,
    f: &Field,
    arm: &RelationArm,
    related: &Object,
    related_schema: &Table,
) -> NoField {
    let name = arm.table_name.replace('"', "");
    let named_alone = name.eq_ignore_ascii_case(&related.name)
        || name.len() > related.name.len()
            && name.is_char_boundary(name.len() - related.name.len() - 1)
            && name[name.len() - related.name.len() - 1..].eq_ignore_ascii_case(&format!(".{}", related.name));
    let no_where = matches!(arm.wheres.as_deref(), None | Some([]));
    let one_const = matches!(
        arm.wheres.as_deref(),
        Some([RelationWhere::Value { filter: false, .. }])
    );
    let class = f.stored || f.flow_filter;
    // The table or a table extension of the table's app declares the field.
    let declared = f
        .declared_in
        .and_then(|i| c.objects.get(i as usize))
        .is_some_and(|o| o.app == table.app);
    let defaults = [
        ("ObsoleteState", "No"),
        ("Enabled", "true"),
        ("TestTableRelation", "true"),
    ]
    .iter()
    .all(|(k, default)| {
        f.properties
            .iter()
            .filter(|(n, _)| n.eq_ignore_ascii_case(k))
            .all(|(_, v)| v.trim().eq_ignore_ascii_case(default))
    });
    let normal = |o: &Object| prop(o, "TableType").is_none_or(|v| v.eq_ignore_ascii_case("Normal"));
    let tables = normal(table) && normal(related) && related.id.is_some() && related.id != table.id;
    let outside_key = table.table.as_ref().is_some_and(|s| {
        let idx = s.fields.iter().position(|x| x.id == f.id);
        idx.is_some() && !s.keys.first().is_some_and(|k| idx.is_some_and(|i| k.contains(&i)))
    });
    let key: Vec<&RtType> = related_schema
        .keys
        .first()
        .map(|k| {
            k.iter()
                .filter_map(|&p| related_schema.fields.get(p).map(|x| &x.ty))
                .collect()
        })
        .unwrap_or_default();
    let key_ids: Vec<u32> = related_schema
        .keys
        .first()
        .map(|k| {
            k.iter()
                .filter_map(|&p| related_schema.fields.get(p).map(|x| x.id))
                .collect()
        })
        .unwrap_or_default();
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
    let common = named_alone && defaults && tables && same_app;
    if named_alone && class && declared && defaults && tables && outside_key && types {
        return NoField::Pinned;
    }
    // The probe's fields are Normal fields the table itself declares (FieldRelationFieldNo.al:570-591).
    let declared_by_table = f
        .declared_in
        .and_then(|i| c.objects.get(i as usize))
        .is_some_and(|o| o.kind == al_ir::ObjKind::Table && o.app == table.app);
    let normal_field = f.stored && !f.flow_filter;
    if common && normal_field && declared_by_table && no_where && assumed_shape(table, f, &key, &key_ids) {
        return NoField::Assumed(Assumption::RelationFieldNoKeyShapes);
    }
    // Issue 9803: the source field's class, length and type against the target's key (`source_lengths_shape`).
    let wh = if no_where {
        Some(Where::None)
    } else if one_const {
        Some(Where::OneConst)
    } else {
        None
    };
    if common && declared_by_table && wh.is_some_and(|w| source_lengths_shape(table, f, &key, w)) {
        return NoField::Assumed(Assumption::RelationFieldNoSourceLengths);
    }
    NoField::NotMeasured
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
