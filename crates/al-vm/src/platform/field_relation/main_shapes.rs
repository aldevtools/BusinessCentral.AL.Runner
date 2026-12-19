//! Main's answer for RelationFieldNo of a relation that names a table and no field, where main's clean shape (`pinned_shape`)
//! does not hold and no measured family does: main's flagged shapes, as main had them at 7681c90f (`no_field_measured`,
//! the entries `relation-field-no-key-shapes` and `relation-field-no-source-lengths`, both now folded into
//! `relation-field-no-without-field`). Every other shape keeps main's refusal of a read (`super::not_measured`).
//!
//! Kept fact for fact from main, so that no shape main served is refused: the facts these shapes do not read (NotBlank in the
//! rows of corpus PR 1546, ValidateTableRelation, the tables' ObsoleteState and Access) stay unread, as in main.

use super::super::objects::Catalog;
use super::{field_prop_in, names_table_alone, table_prop_in};
use al_builtins::value::RtType;
use al_ir::{Field, ObjectHead as Object, RelationArm, RelationWhere, Table};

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
/// 1688 (merged, not yet pinned; the named tests of FieldRelationFieldNo.al) measured, each 0. The controls (:371 of 1546,
/// `FieldTable_NoField_CodeIntegerKeyedControlOutsideKey` of 1688: a Code[20] field outside its key onto one Code[20]
/// key field) are main's clean shapes (`pinned_shape`). Corpus PR 1745 (merged as d52e2063, not yet pinned;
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
/// Code[10] FlowFilter onto the Code[10] key is main's clean shape (`pinned_shape`), not repeated here.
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

/// Whether a relation with the one arm `arm` and no relation text of a table extension (the caller) is one of main's flagged
/// shapes: [`ASSUMED_SHAPES`] (issue 8592) or [`source_lengths_shape`] (issue 9803). The tail of main's `no_field_measured`
/// after its clean shape, fact for fact.
pub(super) fn main_assumed(
    c: &Catalog,
    table: &Object,
    f: &Field,
    arm: &RelationArm,
    related: &Object,
    related_schema: &Table,
) -> bool {
    let no_where = matches!(arm.wheres.as_deref(), None | Some([]));
    let one_const = matches!(
        arm.wheres.as_deref(),
        Some([RelationWhere::Value { filter: false, .. }])
    );
    let defaults = field_prop_in(f, "ObsoleteState", &["No"])
        && field_prop_in(f, "Enabled", &["true"])
        && field_prop_in(f, "TestTableRelation", &["true"]);
    let normal = |o| table_prop_in(o, "TableType", &["Normal"]);
    let tables = normal(table) && normal(related) && related.id.is_some() && related.id != table.id;
    let key: Vec<&RtType> = super::key_types(related_schema);
    let key_ids: Vec<u32> = related_schema
        .keys
        .first()
        .map(|k| {
            k.iter()
                .filter_map(|&p| related_schema.fields.get(p).map(|x| x.id))
                .collect()
        })
        .unwrap_or_default();
    let common = names_table_alone(arm, related) && defaults && tables && related.app == table.app;
    // The probe's fields are Normal fields the table itself declares (FieldRelationFieldNo.al:570-591).
    let declared_by_table = f
        .declared_in
        .and_then(|i| c.objects.get(i as usize))
        .is_some_and(|o| o.kind == al_ir::ObjKind::Table && o.app == table.app);
    let normal_field = f.stored && !f.flow_filter;
    if common && normal_field && declared_by_table && no_where && assumed_shape(table, f, &key, &key_ids) {
        return true;
    }
    // Issue 9803: the source field's class, length and type against the target's key (`source_lengths_shape`).
    let wh = if no_where {
        Some(Where::None)
    } else if one_const {
        Some(Where::OneConst)
    } else {
        None
    };
    common && declared_by_table && wh.is_some_and(|w| source_lengths_shape(table, f, &key, w))
}
