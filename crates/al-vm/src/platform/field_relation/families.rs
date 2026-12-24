//! The families of facts that the probes measured together for RelationFieldNo of a relation that names a table and no field
//! (al-runner issue 10396; owner's decision on PR 10861, 2026-12-18): a read is served, 0 through the assumption
//! `relation-field-no-without-field`, only when one family of [`MEASURED_FAMILIES`] holds every one of its facts.
//!
//! A family is one value set per fact that one probe measured as a full cross product, every other fact at [`BASE`]. Each
//! family names its corpus pull request and the lines of its cells; `cells.tsv` (written by `tools/relation_field_no_cells.py`
//! from the probe files) lists every measured cell, and the test below checks that each tuple of each family is one of them.
//! The where() is one token like any other fact: its count (one, two or many conditions) and its sorted kinds (const, field,
//! filter), held only when a family lists that token (review of PR 10861, round 5, HIGH 1).

use super::super::objects::prop;
use super::WithoutField;
use al_builtins::value::RtType;
use al_ir::{Field, ObjKind, ObjectHead as Object, RelationSetBy, RelationWhere, Table};

/// One fact of a read, in the order of the columns of `cells.tsv` after the cell's place.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum Fact {
    /// The source field's type, with its length: `Code[20]`, `Integer`, `MediaSet`.
    Src,
    /// `Normal`, `FlowFilter` or `FlowField`.
    Class,
    /// `-`: the field is outside its table's primary key; else its place in the key from 0 and the types of the key, joined
    /// by `,`: `0:Code[20],Code[10]`.
    Place,
    /// NotBlank, ValidateTableRelation, TestTableRelation, Enabled and ObsoleteState of the field where they are not the
    /// default, as `Name=value` joined by `;`, `-` for none.
    Props,
    /// `0`, or the count (`1`, `2`, `many`) and the kinds of the where() conditions: `2:const,field`. `0` too for a relation
    /// modify() gave without an `if`: its where() is not a fact.
    Where,
    /// The types of the related table's primary key, joined by `,`.
    RKey,
    /// TableType of the source table, lowercase.
    SType,
    /// TableType of the related table.
    RType,
    /// ObsoleteState of the source table.
    SObs,
    /// ObsoleteState of the related table.
    RObs,
    /// Access of the related table.
    RAccess,
    /// The apps of the source table, the related table, the object that declares the field and the extension whose modify()
    /// set the relation, as letters in the order they first appear (`aba-`: the related table in another app, no modify()).
    Apps,
    /// `yes`: the related table is the field's own table.
    Own,
    /// What set the relation: `decl`, `gives` (one modify() on a field without one) or `adds` (one modify() after the field's own
    /// relation).
    SetBy,
    /// What declares the field: `table`, or `ext` for a table extension. [`Apps`] tells the declaring object's app only, so a
    /// field of a table extension in its table's own app reads as the table's own; only the cells of such fields hold `ext`
    /// (review of PR 10861, round 5).
    Decl,
}

use Fact::*;

const FACTS: usize = 15;
const ALL: [Fact; FACTS] = [
    Src, Class, Place, Props, Where, RKey, SType, RType, SObs, RObs, RAccess, Apps, Own, SetBy, Decl,
];

/// The value of each fact a family does not vary: a Code[20] field outside its table's primary key, declared by the table,
/// onto a Public table of another app keyed by one Code[20] field, no where() (FieldRelationFieldNoOtherApp.al:410 of corpus
/// PR 2274, `FieldTable_NoField_VendorNoField`).
const BASE: [&[&str]; FACTS] = [
    &["Code[20]"],
    &["Normal"],
    &["-"],
    &["-"],
    &["0"],
    &["Code[20]"],
    &["normal"],
    &["normal"],
    &["no"],
    &["no"],
    &["public"],
    &["aba-"],
    &["no"],
    &["decl"],
    &["table"],
];

/// One family of measured cells.
pub(super) struct Family {
    /// The corpus pull request whose file has the cells (`cells.tsv`, column `pr`).
    #[cfg_attr(not(test), allow(dead_code))] // the citation; the test reads it against cells.tsv
    pub pr: u32,
    /// The lines of the cells in that file.
    #[cfg_attr(not(test), allow(dead_code))] // the citation; the test reads it against cells.tsv
    pub lines: &'static [u32],
    /// The values of each fact the family varies or that differs from [`BASE`].
    pub vary: &'static [(Fact, &'static [&'static str])],
}

impl Family {
    fn values(&self, fact: Fact) -> &'static [&'static str] {
        self.vary
            .iter()
            .find(|(f, _)| *f == fact)
            .map_or(BASE[fact as usize], |(_, v)| *v)
    }

    fn holds(&self, read: &[String; FACTS]) -> bool {
        ALL.iter()
            .all(|&fact| self.values(fact).contains(&read[fact as usize].as_str()))
    }
}

/// The family that holds every fact of `read`, if any.
pub(super) fn measured_family(read: &[String; FACTS]) -> Option<&'static Family> {
    MEASURED_FAMILIES.iter().find(|fam| fam.holds(read))
}

/// The facts of the relation `w`, in the tokens of `cells.tsv`; `?` where a fact cannot be read. `None`: the arm does not
/// name the related table alone (a relation onto SystemRowVersion, lowered to no field).
pub(super) fn facts(w: &WithoutField<'_>) -> Option<[String; FACTS]> {
    if w.arm.is_some_and(|arm| !super::names_table_alone(arm, w.related)) {
        return None;
    }
    let (table, f, related) = (w.table, w.f, w.related);
    let place = table.table.as_ref().and_then(|s| {
        let i = s.fields.iter().position(|x| x.id == f.id)?;
        let at = s.keys.first().and_then(|k| k.iter().position(|&p| p == i));
        Some(at.map_or_else(|| "-".to_string(), |p| format!("{p}:{}", key_token(s))))
    });
    let class = if f.flow_filter {
        "FlowFilter"
    } else if f.stored {
        "Normal"
    } else {
        "FlowField"
    };
    let same = related.id.is_some() && related.id == table.id && related.app == table.app;
    let set_by = set_by_token(f);
    // The where() of a relation that modify() gave is not a fact: FieldRelationFieldNoModifyWhere.al measured none, one, two and
    // three conditions, of one, two and three kinds. In an `if` branch the relation reads 0 and 0, so one the runtime does not
    // understand keeps the fact.
    let where_free = set_by == "gives" && f.relation_meta.iter().all(|m| m.conditions.is_empty());
    Some([
        type_token(&f.ty),
        class.to_string(),
        place.unwrap_or_else(|| "?".to_string()),
        props_token(f),
        if where_free { "0".to_string() } else { where_token(w) },
        key_token(w.related_schema),
        table_token(table, "TableType", "normal"),
        table_token(related, "TableType", "normal"),
        table_token(table, "ObsoleteState", "no"),
        table_token(related, "ObsoleteState", "no"),
        table_token(related, "Access", "public"),
        apps_token(w),
        (if same { "yes" } else { "no" }).to_string(),
        set_by,
        decl_token(w),
    ])
}

fn type_token(t: &RtType) -> String {
    match t {
        RtType::Code(Some(n)) => format!("Code[{n}]"),
        RtType::Text(Some(n)) => format!("Text[{n}]"),
        RtType::Option(_) => "Option".to_string(),
        RtType::Enum(_) => "Enum".to_string(),
        RtType::Library(k) => k.name().to_string(),
        RtType::Integer => "Integer".to_string(),
        RtType::BigInteger => "BigInteger".to_string(),
        RtType::Decimal => "Decimal".to_string(),
        RtType::Boolean => "Boolean".to_string(),
        RtType::Char => "Char".to_string(),
        RtType::Byte => "Byte".to_string(),
        RtType::Date => "Date".to_string(),
        RtType::Time => "Time".to_string(),
        RtType::DateTime => "DateTime".to_string(),
        RtType::Duration => "Duration".to_string(),
        RtType::DateFormula => "DateFormula".to_string(),
        RtType::Guid => "Guid".to_string(),
        _ => "?".to_string(),
    }
}

/// The types of `schema`'s primary key, joined by `,`.
fn key_token(schema: &Table) -> String {
    let types: Vec<String> = super::key_types(schema).into_iter().map(type_token).collect();
    if types.is_empty() {
        "?".to_string()
    } else {
        types.join(",")
    }
}

/// Property `name` of table `o`, lowercase, or `default`.
fn table_token(o: &Object, name: &str, default: &str) -> String {
    prop(o, name).map_or_else(|| default.to_string(), str::to_ascii_lowercase)
}

/// The field's properties of [`Fact::Props`] that are not the default, in the order of their names.
fn props_token(f: &Field) -> String {
    const DEFAULTS: [(&str, &str); 5] = [
        ("Enabled", "true"),
        ("NotBlank", "false"),
        ("ObsoleteState", "no"),
        ("TestTableRelation", "true"),
        ("ValidateTableRelation", "true"),
    ];
    let mut out = Vec::new();
    for (name, default) in DEFAULTS {
        let mut values = f
            .properties
            .iter()
            .filter(|(n, _)| n.eq_ignore_ascii_case(name))
            .map(|(_, v)| v.trim().to_ascii_lowercase());
        let Some(first) = values.next() else {
            continue;
        };
        if values.any(|v| v != first) {
            return "?".to_string();
        }
        if first != default {
            out.push(format!("{name}={first}"));
        }
    }
    if out.is_empty() { "-".to_string() } else { out.join(";") }
}

/// [`Fact::Where`] of the arm the runtime applies; without one (a modify() that ends in a condition), `0` when the field's own
/// relation text has no where().
fn where_token(w: &WithoutField<'_>) -> String {
    let Some(arm) = w.arm else {
        return match w.f.relation_texts.first() {
            Some(own) if !own.to_lowercase().contains("where") => "0".to_string(),
            _ => "?".to_string(),
        };
    };
    match arm.wheres.as_deref() {
        None => "?".to_string(),
        Some([]) => "0".to_string(),
        Some(conditions) => {
            let mut kinds: Vec<&str> = conditions
                .iter()
                .map(|c| match c {
                    RelationWhere::Value { filter: false, .. } => "const",
                    RelationWhere::Value { filter: true, .. } => "filter",
                    RelationWhere::Field { .. } => "field",
                })
                .collect();
            kinds.sort_unstable();
            kinds.dedup();
            let count = match conditions.len() {
                1 => "1",
                2 => "2",
                _ => "many",
            };
            format!("{count}:{}", kinds.join(","))
        }
    }
}

/// [`Fact::Apps`]: the apps of the source table, the related table, the declaring object and the modify(), as letters.
fn apps_token(w: &WithoutField<'_>) -> String {
    let Some(declaring) = w.declaring.map(|o| o.app) else {
        return "?".to_string();
    };
    let mut seen: Vec<u32> = Vec::new();
    let mut out = String::new();
    for app in [w.table.app, w.related.app, declaring] {
        let i = seen.iter().position(|&x| x == app).unwrap_or_else(|| {
            seen.push(app);
            seen.len() - 1
        });
        out.push(char::from(b'a' + i as u8));
    }
    match (w.f.relation_set_by, w.modifier) {
        (RelationSetBy::Declaration, _) => out.push('-'),
        (RelationSetBy::OneModify, Some(m)) => {
            let i = seen.iter().position(|&x| x == m).unwrap_or(seen.len());
            out.push(char::from(b'a' + i as u8));
        }
        _ => return "?".to_string(),
    }
    out
}

/// [`Fact::Decl`]: what declares the field.
fn decl_token(w: &WithoutField<'_>) -> String {
    match w.declaring.map(|o| o.kind) {
        Some(ObjKind::Table) => "table",
        Some(ObjKind::TableExtension) => "ext",
        _ => "?",
    }
    .to_string()
}

/// [`Fact::SetBy`]. A relation added to a base relation is one token, whatever it is: the base relation's table is read, also
/// where the added one has conditions or a where() (FieldRelationFieldNoModifyWhere.al).
fn set_by_token(f: &Field) -> String {
    match (f.relation_set_by, f.relation_texts.len()) {
        (RelationSetBy::Declaration, 0) => "decl".to_string(),
        (RelationSetBy::OneModify, 0) => "gives".to_string(),
        (RelationSetBy::OneModify, 2) => "adds".to_string(),
        _ => "?".to_string(),
    }
}

/// The measured families, by corpus pull request. Proposed by `tools/relation_field_no_cells.py --families` from `cells.tsv`:
/// per pull request the largest groups of cells that differ in one fact (the type pairs of corpus PR 2324 in two), then each
/// cell left as a family of its own. Files, in tests/al-language/metadata/platform-tables/: corpus PR 1999
/// FieldRelationFieldNoKeyShapes.al (merged as 1fb99dba), 2274 FieldRelationFieldNoOtherApp.al (merged as 300c9ef3), 2287
/// FieldRelationFieldNoMoreShapes.al (merged as 239edfcf), 2291 FieldRelationFieldNoAppCombinations.al (merged as 04418cda), 2324
/// FieldRelationFieldNoTypePairs.al (merged as 2dcdc955), 2396 FieldRelationFieldNoFamilies.al (merged as 9db9355d) and 2456
/// FieldRelationFieldNoFlowFields.al (merged as 3c2760d2). `pr: 0`: FieldRelationFieldNoCellsTests.al, not in a corpus pull
/// request yet (branch al-runtime-rs-staging-11296-cells, commit acb64a55a492, measured on BC 28.5).
#[rustfmt::skip] // as `tools/relation_field_no_cells.py --families` writes the families, one fact list per line
const MEASURED_FAMILIES: &[Family] = &[
    // FieldRelationFieldNoKeyShapes.al: FieldTable_NoField_CodeOutsideCodeKey_OntoCodeTextKey, FieldTable_NoField_CodeOutsideCodeKey_OntoCodeTextKey_NoValidate.
    Family {
        pr: 1999,
        lines: &[148, 157],
        vary: &[(Props, &["-", "ValidateTableRelation=false"]), (RKey, &["Code[20],Text[30]"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoKeyShapes.al: FieldTable_NoField_FirstOfCodeCodeKey_NotBlank_OntoCodeKey.
    Family {
        pr: 1999,
        lines: &[130],
        vary: &[(Place, &["0:Code[20],Code[20]"]), (Props, &["NotBlank=true"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoKeyShapes.al: FieldTable_NoField_IntegerOutsideCodeKey_OntoIntegerCodeKey.
    Family {
        pr: 1999,
        lines: &[139],
        vary: &[(Src, &["Integer"]), (RKey, &["Integer,Code[20]"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_KeyShape_Code20ToCode10 and 12 more.
    Family {
        pr: 2274,
        lines: &[410, 704, 718, 732, 760, 774, 844, 886, 914, 928, 942, 970, 984],
        vary: &[(RKey, &["Code[10]", "Code[20]", "Code[20],Code[20]", "Code[20],Integer", "Code[20],Text[30]", "Enum,Code[20],Integer", "Enum,Code[20],Integer,Integer", "Integer", "Integer,Code[20],Code[20]"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_Extension_OfBaseAppTable_Own and 4 more.
    Family {
        pr: 2274,
        lines: &[1096, 1124, 1138, 1152, 1166],
        vary: &[(Apps, &["aaa-", "aab-", "aba-", "abb-", "abc-"]), (Decl, &["ext"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_NoField_VendorNoField and 8 more.
    Family {
        pr: 2274,
        lines: &[410, 648, 662, 676, 690, 704, 718, 760, 774],
        vary: &[(Props, &["-", "NotBlank=true", "TestTableRelation=false", "TestTableRelation=false;ValidateTableRelation=false", "ValidateTableRelation=false"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_KeyShape_IntegerToCode20 and 4 more.
    Family {
        pr: 2274,
        lines: &[438, 816, 872, 900, 956],
        vary: &[(Src, &["Integer"]), (RKey, &["Code[20]", "Integer", "Integer,Code[20]", "Integer,Code[20],Code[20]"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_NoField_VendorNoField and 7 more.
    Family {
        pr: 2274,
        lines: &[410, 536, 550, 564, 704, 718, 760, 774],
        vary: &[(Where, &["0", "1:const", "1:field", "1:filter"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_KeyShape_Code10ToCode20 and 3 more.
    Family {
        pr: 2274,
        lines: &[424, 746, 788, 830],
        vary: &[(Src, &["Code[10]"]), (RKey, &["Code[10]", "Code[10],Code[10]", "Code[20]"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_FlowClass_FilterVendor and 6 more.
    Family {
        pr: 2274,
        lines: &[410, 704, 718, 760, 774, 998, 1026],
        vary: &[(Class, &["FlowField", "FlowFilter", "Normal"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_InOwnKey_FirstOfTwo and 6 more.
    Family {
        pr: 2274,
        lines: &[410, 704, 718, 760, 774, 1040, 1068],
        vary: &[(Place, &["-", "0:Code[20]", "0:Code[20],Code[10]"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_KeyShape_Code10ToCode20 and 7 more.
    Family {
        pr: 2274,
        lines: &[410, 704, 718, 760, 774, 830, 858, 872],
        vary: &[(Src, &["Code[10]", "Code[20]", "Integer", "Text[50]"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_FlowClass_FilterCurrency and 2 more.
    Family {
        pr: 2274,
        lines: &[424, 788, 1012],
        vary: &[(Src, &["Code[10]"]), (Class, &["FlowFilter", "Normal"]), (RKey, &["Code[10]"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_InOwnKey_SecondOfTwo and 2 more.
    Family {
        pr: 2274,
        lines: &[424, 788, 1082],
        vary: &[(Src, &["Code[10]"]), (Place, &["-", "1:Code[20],Code[10]"]), (RKey, &["Code[10]"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_InOwnKey_WholeKeyNotBlank, FieldTable_Property_NotBlankVendor.
    Family {
        pr: 2274,
        lines: &[690, 1054],
        vary: &[(Place, &["-", "0:Code[20]"]), (Props, &["NotBlank=true"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_KeyShape_ToCodeCodeKey, FieldTable_Where_WhereConstTwoKeys.
    Family {
        pr: 2274,
        lines: &[578, 914],
        vary: &[(Where, &["0", "1:const"]), (RKey, &["Code[20],Code[20]"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_Control_OwnNoField and 5 more.
    Family {
        pr: 2274,
        lines: &[410, 452, 704, 718, 760, 774],
        vary: &[(Apps, &["aaa-", "aba-"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_Extension_OfThisAppsTable_ExtCurrency and 2 more.
    Family {
        pr: 2274,
        lines: &[424, 788, 1110],
        vary: &[(Src, &["Code[10]"]), (RKey, &["Code[10]"]), (Decl, &["ext", "table"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_Owner_CompanyName.
    Family {
        pr: 2274,
        lines: &[802],
        vary: &[(Src, &["Text[30]"]), (RKey, &["Text[30]"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Namespace_NsVendor and 15 more.
    Family {
        pr: 2287,
        lines: &[1828, 1842, 1856, 1870, 1884, 1898, 1912, 1926, 1940, 1954, 1968, 1982, 1996, 2010, 2024, 2418],
        vary: &[(Src, &["BigInteger", "Boolean", "Code[20]", "Code[7]", "Date", "DateFormula", "DateTime", "Decimal", "Duration", "Enum", "Guid", "Media", "Option", "RecordId", "Text[250]", "Time"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Namespace_NsVendor and 11 more.
    Family {
        pr: 2287,
        lines: &[1352, 1366, 1380, 1394, 1408, 1422, 1436, 1450, 1464, 1478, 1492, 2418],
        vary: &[(Where, &["0", "1:const", "1:field", "1:filter", "2:const", "2:const,field", "2:const,filter", "2:field", "2:field,filter", "2:filter", "many:const", "many:const,field,filter"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Namespace_NsDimValueWhere and 6 more.
    Family {
        pr: 2287,
        lines: &[1506, 1520, 1534, 1548, 1562, 1576, 2432],
        vary: &[(Where, &["1:const", "1:field", "1:filter", "2:const", "2:const,field", "2:field,filter", "many:const,field,filter"]), (RKey, &["Code[20],Code[20]"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_OwnTable_Plain and 3 more.
    Family {
        pr: 2287,
        lines: &[1114, 1128, 1142, 1156],
        vary: &[(Where, &["0", "1:const", "1:field", "1:filter"]), (Apps, &["aaa-"]), (Own, &["yes"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Namespace_NsOwnTable and 3 more.
    Family {
        pr: 2287,
        lines: &[1590, 1604, 1618, 2446],
        vary: &[(Where, &["0", "2:const", "2:const,field", "many:const,field,filter"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Namespace_NsVendor and 3 more.
    Family {
        pr: 2287,
        lines: &[2364, 2377, 2390, 2418],
        vary: &[(Props, &["-", "Enabled=false", "ObsoleteState=pending", "ObsoleteState=removed"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Type_Code20OntoGuid, FieldTable_Type_GuidOntoSameType.
    Family {
        pr: 2287,
        lines: &[1660, 2122],
        vary: &[(Src, &["Code[20]", "Guid"]), (RKey, &["Guid"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Combined_FilterWhere and 2 more.
    Family {
        pr: 2287,
        lines: &[1464, 2460, 2488],
        vary: &[(Class, &["FlowField", "FlowFilter", "Normal"]), (Where, &["1:const"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_OwnTable_KeyFieldOntoTwoKeys, FieldTable_OwnTable_PlainOntoTwoKeys.
    Family {
        pr: 2287,
        lines: &[1212, 1226],
        vary: &[(Place, &["-", "0:Code[20],Code[20]"]), (RKey, &["Code[20],Code[20]"]), (Apps, &["aaa-"]), (Own, &["yes"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Where_OwnBothKeyFields, FieldTable_Where_OwnKeyFieldAndConst.
    Family {
        pr: 2287,
        lines: &[1632, 1646],
        vary: &[(Where, &["2:const,field", "2:field"]), (RKey, &["Code[20],Code[20]"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Modify_BareToOwn, FieldTable_Modify_BareToTwoKeys.
    Family {
        pr: 2287,
        lines: &[2181, 2195],
        vary: &[(RKey, &["Code[20]", "Code[20],Code[20]"]), (Apps, &["aaaa"]), (SetBy, &["gives"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Modify_OwnThenVendor and 3 more.
    Family {
        pr: 2287,
        lines: &[2223, 2237, 2251, 2265],
        vary: &[(Apps, &["aaaa", "abaa"]), (SetBy, &["adds"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_OwnTable_FlowFilter, FieldTable_OwnTable_Plain.
    Family {
        pr: 2287,
        lines: &[1114, 1184],
        vary: &[(Class, &["FlowFilter", "Normal"]), (Apps, &["aaa-"]), (Own, &["yes"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_OwnTable_PlainOntoTwoKeys, FieldTable_OwnTable_WhereKeyFieldOntoTwoKeys.
    Family {
        pr: 2287,
        lines: &[1226, 1240],
        vary: &[(Where, &["0", "1:field"]), (RKey, &["Code[20],Code[20]"]), (Apps, &["aaa-"]), (Own, &["yes"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Namespace_NsVendor, FieldTable_State_TemporarySourceTable.
    Family {
        pr: 2287,
        lines: &[2404, 2418],
        vary: &[(SType, &["normal", "temporary"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Namespace_NsOwnTable, FieldTable_State_TemporaryTable.
    Family {
        pr: 2287,
        lines: &[2337, 2446],
        vary: &[(RType, &["normal", "temporary"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Namespace_NsOwnTable, FieldTable_State_PendingTable.
    Family {
        pr: 2287,
        lines: &[2322, 2446],
        vary: &[(RObs, &["no", "pending"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Namespace_NsOwnTable, FieldTable_State_InternalTable.
    Family {
        pr: 2287,
        lines: &[2351, 2446],
        vary: &[(RAccess, &["internal", "public"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Modify_BareToOwn, FieldTable_Modify_BareToVendor.
    Family {
        pr: 2287,
        lines: &[2167, 2181],
        vary: &[(Apps, &["aaaa", "abaa"]), (SetBy, &["gives"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_OwnTable_ExtensionOfOwnTable, FieldTable_OwnTable_Plain.
    Family {
        pr: 2287,
        lines: &[1114, 1254],
        vary: &[(Apps, &["aaa-"]), (Own, &["yes"]), (Decl, &["ext", "table"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Combined_ExtWhere, FieldTable_Where_VendorKeyConst.
    Family {
        pr: 2287,
        lines: &[1464, 2796],
        vary: &[(Where, &["1:const"]), (Decl, &["ext", "table"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Type_BigIntegerOntoSameType.
    Family {
        pr: 2287,
        lines: &[1744],
        vary: &[(Src, &["BigInteger"]), (RKey, &["BigInteger"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Type_BooleanOntoSameType.
    Family {
        pr: 2287,
        lines: &[1772],
        vary: &[(Src, &["Boolean"]), (RKey, &["Boolean"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Combined_ExtFilter.
    Family {
        pr: 2287,
        lines: &[2810],
        vary: &[(Class, &["FlowFilter"]), (Decl, &["ext"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Combined_FilterTwoKeys.
    Family {
        pr: 2287,
        lines: &[2474],
        vary: &[(Class, &["FlowFilter"]), (RKey, &["Code[20],Code[20]"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Combined_ExtensionOfBusinessFoundation, FieldTable_Combined_ExtensionOfXAppA.
    Family {
        pr: 2287,
        lines: &[2838, 2852],
        vary: &[(Apps, &["abc-"]), (Decl, &["ext"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Combined_ExtTwoKeys.
    Family {
        pr: 2287,
        lines: &[2824],
        vary: &[(RKey, &["Code[20],Code[20]"]), (Decl, &["ext"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Combined_WholeKeyNoTest.
    Family {
        pr: 2287,
        lines: &[2782],
        vary: &[(Place, &["0:Code[20]"]), (Props, &["TestTableRelation=false"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Combined_KeyFirstNotBlank.
    Family {
        pr: 2287,
        lines: &[2754],
        vary: &[(Place, &["0:Code[20],Code[20]"]), (Props, &["NotBlank=true"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Combined_KeySecondOntoTwoKeys.
    Family {
        pr: 2287,
        lines: &[2768],
        vary: &[(Place, &["1:Code[20],Code[20]"]), (RKey, &["Code[20],Code[20]"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Type_Code7OntoSameType.
    Family {
        pr: 2287,
        lines: &[1814],
        vary: &[(Src, &["Code[7]"]), (RKey, &["Code[7]"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Type_DateOntoSameType.
    Family {
        pr: 2287,
        lines: &[1702],
        vary: &[(Src, &["Date"]), (RKey, &["Date"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Type_DateTimeOntoSameType.
    Family {
        pr: 2287,
        lines: &[1716],
        vary: &[(Src, &["DateTime"]), (RKey, &["DateTime"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Type_DecimalOntoSameType.
    Family {
        pr: 2287,
        lines: &[1758],
        vary: &[(Src, &["Decimal"]), (RKey, &["Decimal"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Type_EnumOntoSameType.
    Family {
        pr: 2287,
        lines: &[1688],
        vary: &[(Src, &["Enum"]), (RKey, &["Enum"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Type_OptionOntoSameType.
    Family {
        pr: 2287,
        lines: &[1674],
        vary: &[(Src, &["Option"]), (RKey, &["Option"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Type_RecordIdOntoSameType.
    Family {
        pr: 2287,
        lines: &[1786],
        vary: &[(Src, &["RecordId"]), (RKey, &["RecordId"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Type_Text250OntoSameType.
    Family {
        pr: 2287,
        lines: &[1800],
        vary: &[(Src, &["Text[250]"]), (RKey, &["Text[250]"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Type_TimeOntoSameType.
    Family {
        pr: 2287,
        lines: &[1730],
        vary: &[(Src, &["Time"]), (RKey, &["Time"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoAppCombinations.al: FieldTable_Ext_BusinessFoundation_Host and 7 more.
    Family {
        pr: 2291,
        lines: &[165, 179, 193, 207, 235, 249, 305, 319],
        vary: &[(Apps, &["aab-", "abb-", "abc-"]), (Decl, &["ext"])],
    },
    // FieldRelationFieldNoAppCombinations.al: FieldTable_Dependency_XAppB_BaseApp and 2 more.
    Family {
        pr: 2291,
        lines: &[263, 277, 291],
        vary: &[(Apps, &["aaa-", "aba-"])],
    },
    // Corpus PR 2324 (run 50482001671, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_Type_BigInteger and 16 more.
    Family {
        pr: 2324,
        lines: &[1911, 1912, 1913, 1914, 1915, 1916, 1917, 1918, 1919, 1920, 1921, 1922, 1923, 1924, 1925, 1926, 1952, 1953, 1954, 1955, 1956, 1957, 1958, 1959, 1960, 1961, 1962, 1963, 1964, 1965, 1966, 1967, 1993, 1994, 1995, 1996, 1997, 1998, 1999, 2000, 2001, 2002, 2003, 2004, 2005, 2006, 2007, 2008, 2034, 2035, 2036, 2037, 2038, 2039, 2040, 2041, 2042, 2043, 2044, 2045, 2046, 2047, 2048, 2049, 2075, 2076, 2077, 2078, 2079, 2080, 2081, 2082, 2083, 2084, 2085, 2086, 2087, 2088, 2089, 2090, 2116, 2117, 2118, 2119, 2120, 2121, 2122, 2123, 2124, 2125, 2126, 2127, 2128, 2129, 2130, 2131, 2157, 2158, 2159, 2160, 2161, 2162, 2163, 2164, 2165, 2166, 2167, 2168, 2169, 2170, 2171, 2172, 2198, 2199, 2200, 2201, 2202, 2203, 2204, 2205, 2206, 2207, 2208, 2209, 2210, 2211, 2212, 2213, 2239, 2240, 2241, 2242, 2243, 2244, 2245, 2246, 2247, 2248, 2249, 2250, 2251, 2252, 2253, 2254, 2280, 2281, 2282, 2283, 2284, 2285, 2286, 2287, 2288, 2289, 2290, 2291, 2292, 2293, 2294, 2295, 2321, 2322, 2323, 2324, 2325, 2326, 2327, 2328, 2329, 2330, 2331, 2332, 2333, 2334, 2335, 2336, 2362, 2363, 2364, 2365, 2366, 2367, 2368, 2369, 2370, 2371, 2372, 2373, 2374, 2375, 2376, 2377, 2403, 2404, 2405, 2406, 2407, 2408, 2409, 2410, 2411, 2412, 2413, 2414, 2415, 2416, 2417, 2418, 2444, 2445, 2446, 2447, 2448, 2449, 2450, 2451, 2452, 2453, 2454, 2455, 2456, 2457, 2458, 2459, 2485, 2486, 2487, 2488, 2489, 2490, 2491, 2492, 2493, 2494, 2495, 2496, 2497, 2498, 2499, 2500, 2526, 2527, 2528, 2529, 2530, 2531, 2532, 2533, 2534, 2535, 2536, 2537, 2538, 2539, 2540, 2541, 2567, 2568, 2569, 2570, 2571, 2572, 2573, 2574, 2575, 2576, 2577, 2578, 2579, 2580, 2581, 2582],
        vary: &[(Src, &["BigInteger", "Boolean", "Code[20]", "Date", "DateFormula", "DateTime", "Decimal", "Duration", "Enum", "Guid", "Integer", "Media", "MediaSet", "Option", "RecordId", "Text[50]", "Time"]), (RKey, &["BigInteger", "Boolean", "Code[20]", "Code[20],Code[20]", "Code[20],Code[20],Code[20]", "Date", "DateTime", "Decimal", "Enum", "Guid", "Integer", "Integer,Code[20]", "Option", "RecordId", "Text[50]", "Time"]), (Apps, &["aaa-"])],
    },
    // Corpus PR 2324 (run 50482001671, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_BranchWhere and 4 more.
    Family {
        pr: 2324,
        lines: &[1911, 2625, 2626, 2627, 2628, 2651, 2671, 2694],
        vary: &[(Where, &["0", "many:const", "many:const,field,filter", "many:field"]), (Apps, &["aaa-"])],
    },
    // Corpus PR 2324 (run 50482001671, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_PendingSource.
    Family {
        pr: 2324,
        lines: &[2794, 2795],
        vary: &[(Where, &["0", "1:field"]), (SObs, &["pending"]), (Apps, &["aaa-"])],
    },
    // Corpus PR 2324 (run 50482001671, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_RemovedSource.
    Family {
        pr: 2324,
        lines: &[2815, 2816],
        vary: &[(Where, &["0", "1:field"]), (SObs, &["removed"]), (Apps, &["aaa-"])],
    },
    // Corpus PR 2324 (run 50482001671, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_RemovedSource.
    Family {
        pr: 2324,
        lines: &[2818, 2819],
        vary: &[(Where, &["0", "1:field"]), (SObs, &["removed"]), (RObs, &["removed"]), (Apps, &["aaa-"])],
    },
    // Corpus PR 2324 (run 50482001671, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_RemovedField.
    Family {
        pr: 2324,
        lines: &[2838, 2839],
        vary: &[(Props, &["ObsoleteState=removed"]), (Where, &["0", "1:field"]), (RObs, &["removed"]), (Apps, &["aaa-"])],
    },
    // Corpus PR 2324 (run 50482001671, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_PendingSource, FieldTable_RemovedSource.
    Family {
        pr: 2324,
        lines: &[2792, 2813],
        vary: &[(SObs, &["pending", "removed"])],
    },
    // Corpus PR 2324 (run 50482001671, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_ExtensionFilter.
    Family {
        pr: 2324,
        lines: &[2770, 2771],
        vary: &[(Apps, &["aab-", "aba-"]), (Decl, &["ext"])],
    },
    // Corpus PR 2324 (run 50482001671, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_Where.
    Family {
        pr: 2324,
        lines: &[2626, 2628, 2630],
        vary: &[(Where, &["many:const,field,filter"]), (Apps, &["aaa-", "aba-"])],
    },
    // Corpus PR 2324 (run 50482001671, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_ModifyWhere.
    Family {
        pr: 2324,
        lines: &[2712, 2713, 2714, 2715],
        vary: &[(Apps, &["aaaa"]), (SetBy, &["gives"])],
    },
    // Corpus PR 2324 (run 50482001671, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_ModifyWhere.
    Family {
        pr: 2324,
        lines: &[2717],
        vary: &[(Apps, &["abaa"]), (SetBy, &["adds"])],
    },
    // Corpus PR 2324 (run 50482001671, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_PendingSource.
    Family {
        pr: 2324,
        lines: &[2797],
        vary: &[(SObs, &["pending"]), (RObs, &["pending"]), (Apps, &["aaa-"]), (Own, &["yes"])],
    },
    // Corpus PR 2324 (run 50482001671, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_ModifyWhere.
    Family {
        pr: 2324,
        lines: &[2718],
        vary: &[(Where, &["1:field"]), (Apps, &["aaaa"]), (SetBy, &["adds"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_KeyShape_CI_OutOfKeyOne and 11 more.
    Family {
        pr: 2396,
        lines: &[848, 958, 969, 980, 991, 1002, 1013, 1024, 1035, 1046, 1068, 1156],
        vary: &[(Where, &["0", "1:const", "1:field", "1:filter", "2:const", "2:field", "2:filter", "many:const", "many:field", "many:filter"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_UnreadWhere_OwnCode20 and 9 more.
    Family {
        pr: 2396,
        lines: &[826, 859, 870, 881, 892, 903, 914, 925, 936, 947],
        vary: &[(Where, &["1:const", "1:field", "1:filter", "2:const", "2:field", "2:filter", "many:const", "many:field", "many:filter"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_ModifyABAB_GivesCode10 and 5 more.
    Family {
        pr: 2396,
        lines: &[1233, 1255, 1277, 1299, 1321, 1332],
        vary: &[(Src, &["Code[10]", "Code[2048]", "Code[20]", "Text[100]"]), (Apps, &["abab"]), (SetBy, &["gives"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_ModifyAAAB_AddsCode10 and 9 more.
    Family {
        pr: 2396,
        lines: &[1244, 1266, 1288, 1310, 1343, 1365, 1387, 1409, 1431, 1464],
        vary: &[(Src, &["Code[10]", "Code[2048]", "Code[20]", "Text[100]"]), (Apps, &["aaab"]), (SetBy, &["adds"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_ModifyAAAB_GivesCode10 and 5 more.
    Family {
        pr: 2396,
        lines: &[1354, 1376, 1398, 1420, 1442, 1453],
        vary: &[(Src, &["Code[10]", "Code[2048]", "Code[20]", "Text[100]"]), (Apps, &["aaab"]), (SetBy, &["gives"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_KeyShape_CI_OutOfKeyOne and 4 more.
    Family {
        pr: 2396,
        lines: &[716, 738, 760, 1068, 1156],
        vary: &[(Src, &["Code[10]", "Code[2048]", "Code[20]", "Text[100]"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_Length_Code10Where and 3 more.
    Family {
        pr: 2396,
        lines: &[727, 749, 771, 958],
        vary: &[(Src, &["Code[10]", "Code[2048]", "Code[20]", "Text[100]"]), (Where, &["1:const"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_KeyShape_CI_InKeyTwo and 3 more.
    Family {
        pr: 2396,
        lines: &[1079, 1090, 1167, 1178],
        vary: &[(Place, &["-", "0:Code[20],Integer", "1:Integer,Code[20]"]), (RKey, &["Code[20],Integer"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_KeyShape_CI_InKeyOneNB and 3 more.
    Family {
        pr: 2396,
        lines: &[1101, 1112, 1189, 1200],
        vary: &[(Place, &["-", "0:Code[20],Integer", "1:Integer,Code[20]"]), (Props, &["NotBlank=true"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_KeyShape_CI_InKeyTwoNB and 3 more.
    Family {
        pr: 2396,
        lines: &[1123, 1134, 1211, 1222],
        vary: &[(Place, &["-", "0:Code[20],Integer", "1:Integer,Code[20]"]), (Props, &["NotBlank=true"]), (RKey, &["Code[20],Integer"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_FlowFilter_WhereConst and 2 more.
    Family {
        pr: 2396,
        lines: &[782, 793, 804],
        vary: &[(Class, &["FlowFilter"]), (Where, &["1:const", "1:field", "1:filter"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_KeyShape_CI_InKeyOne and 3 more.
    Family {
        pr: 2396,
        lines: &[1057, 1068, 1145, 1156],
        vary: &[(Place, &["-", "0:Code[20],Integer", "1:Integer,Code[20]"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_FieldState_DisabledOwnWhere and 2 more.
    Family {
        pr: 2396,
        lines: &[650, 683, 859],
        vary: &[(Props, &["-", "Enabled=false", "ObsoleteState=pending"]), (Where, &["1:const"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_FieldState_DisabledOtherWhere and 2 more.
    Family {
        pr: 2396,
        lines: &[661, 694, 958],
        vary: &[(Props, &["-", "Enabled=false", "ObsoleteState=pending"]), (Where, &["1:const"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_FieldState_DisabledOther and 5 more.
    Family {
        pr: 2396,
        lines: &[672, 705, 1068, 1112, 1156, 1200],
        vary: &[(Props, &["-", "Enabled=false", "NotBlank=true", "ObsoleteState=pending"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_OtherState_TemporaryPlain, FieldTable_OtherState_TemporaryWhere.
    Family {
        pr: 2396,
        lines: &[584, 595],
        vary: &[(Where, &["0", "1:const"]), (RType, &["temporary"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_OtherState_PendingPlain, FieldTable_OtherState_PendingWhere.
    Family {
        pr: 2396,
        lines: &[606, 617],
        vary: &[(Where, &["0", "1:const"]), (RObs, &["pending"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_OtherState_InternalPlain, FieldTable_OtherState_InternalWhere.
    Family {
        pr: 2396,
        lines: &[628, 639],
        vary: &[(Where, &["0", "1:const"]), (RAccess, &["internal"]), (Apps, &["abb-"]), (Decl, &["ext"])],
    },
    // FieldRelationFieldNoFamilies.al: FieldTable_UnreadWhere_OtherCode10, FieldTable_UnreadWhere_OwnCode10.
    Family {
        pr: 2396,
        lines: &[815, 837],
        vary: &[(Src, &["Code[10]"]), (Where, &["1:filter"]), (Apps, &["aaa-", "aba-"])],
    },
    // FieldRelationFieldNoFlowFields.al: FieldTable_Code20Key_OwnPlain and 3 more.
    Family {
        pr: 2456,
        lines: &[465, 553, 597, 641],
        vary: &[(Src, &["Code[10]", "Code[2048]", "Code[20]", "Text[100]"]), (Class, &["FlowField"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoFlowFields.al: FieldTable_Code20Key_OwnWhereConst and 3 more.
    Family {
        pr: 2456,
        lines: &[476, 564, 608, 652],
        vary: &[(Src, &["Code[10]", "Code[2048]", "Code[20]", "Text[100]"]), (Class, &["FlowField"]), (Where, &["1:const"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoFlowFields.al: FieldTable_Code20Key_OtherPlain and 3 more.
    Family {
        pr: 2456,
        lines: &[509, 575, 619, 663],
        vary: &[(Src, &["Code[10]", "Code[2048]", "Code[20]", "Text[100]"]), (Class, &["FlowField"])],
    },
    // FieldRelationFieldNoFlowFields.al: FieldTable_Code20Key_OtherWhereConst and 3 more.
    Family {
        pr: 2456,
        lines: &[520, 586, 630, 674],
        vary: &[(Src, &["Code[10]", "Code[2048]", "Code[20]", "Text[100]"]), (Class, &["FlowField"]), (Where, &["1:const"])],
    },
    // FieldRelationFieldNoFlowFields.al: FieldTable_Code10Key_OwnPlain and 3 more.
    Family {
        pr: 2456,
        lines: &[377, 388, 399, 410],
        vary: &[(Src, &["Code[10]"]), (Class, &["FlowField"]), (Where, &["0", "1:const", "1:field", "1:filter"]), (RKey, &["Code[10]"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoFlowFields.al: FieldTable_Code10Key_OtherPlain and 3 more.
    Family {
        pr: 2456,
        lines: &[421, 432, 443, 454],
        vary: &[(Src, &["Code[10]"]), (Class, &["FlowField"]), (Where, &["0", "1:const", "1:field", "1:filter"]), (RKey, &["Code[10]"])],
    },
    // FieldRelationFieldNoFlowFields.al: FieldTable_IntKey_OwnPlain and 3 more.
    Family {
        pr: 2456,
        lines: &[685, 696, 707, 718],
        vary: &[(Src, &["Integer"]), (Class, &["FlowField"]), (Where, &["0", "1:const", "1:field", "1:filter"]), (RKey, &["Integer"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoFlowFields.al: FieldTable_IntKey_OtherPlain and 3 more.
    Family {
        pr: 2456,
        lines: &[729, 740, 751, 762],
        vary: &[(Src, &["Integer"]), (Class, &["FlowField"]), (Where, &["0", "1:const", "1:field", "1:filter"]), (RKey, &["Integer"])],
    },
    // FieldRelationFieldNoFlowFields.al: FieldTable_Code20Key_OwnPlain and 3 more.
    Family {
        pr: 2456,
        lines: &[465, 476, 487, 498],
        vary: &[(Class, &["FlowField"]), (Where, &["0", "1:const", "1:field", "1:filter"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoFlowFields.al: FieldTable_Code20Key_OtherPlain and 3 more.
    Family {
        pr: 2456,
        lines: &[509, 520, 531, 542],
        vary: &[(Class, &["FlowField"]), (Where, &["0", "1:const", "1:field", "1:filter"])],
    },
    // FieldRelationFieldNoCellsTests.al: Flow_Count and 2 more.
    Family {
        pr: 0,
        lines: &[57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 137, 138, 139, 140, 141, 142, 143, 144, 177, 178, 179, 180, 185, 186, 187, 188],
        vary: &[(Src, &["Integer"]), (Class, &["FlowField"]), (RKey, &["Integer"]), (Apps, &["aaa-", "aba-"])],
    },
    // FieldRelationFieldNoCellsTests.al: Flow_Sum.
    Family {
        pr: 0,
        lines: &[97, 98, 99, 100, 109, 110, 111, 112],
        vary: &[(Src, &["Decimal"]), (Class, &["FlowField"]), (RKey, &["Decimal"]), (Apps, &["aaa-", "aba-"])],
    },
    // FieldRelationFieldNoCellsTests.al: Flow_Sum.
    Family {
        pr: 0,
        lines: &[101, 102, 103, 104, 105, 106, 107, 108],
        vary: &[(Src, &["Boolean"]), (Class, &["FlowField"]), (RKey, &["Boolean"]), (Apps, &["aaa-", "aba-"])],
    },
    // FieldRelationFieldNoCellsTests.al: Flow_Lookup, Flow_MinMax.
    Family {
        pr: 0,
        lines: &[145, 146, 147, 148, 149, 150, 151, 152, 181, 182, 183, 184, 189, 190, 191, 192],
        vary: &[(Class, &["FlowField"]), (Apps, &["aaa-", "aba-"])],
    },
    // FieldRelationFieldNoCellsTests.al: Modify_GivesAAAB, Modify_GivesABAB.
    Family {
        pr: 0,
        lines: &[217, 218, 219, 220, 221, 222, 223, 224, 225, 226, 227, 251, 252, 253, 254, 255, 256, 257, 258, 259, 260, 261],
        vary: &[(Apps, &["aaab", "abab"]), (SetBy, &["gives"])],
    },
    // FieldRelationFieldNoCellsTests.al: Modify_AddsAAAB and 2 more.
    Family {
        pr: 0,
        lines: &[251, 252, 253, 254, 255, 256, 257, 258, 259, 260, 261, 285, 286, 287, 288, 289, 290, 291, 292, 293, 294, 295, 296, 297, 319, 320, 321, 322, 323, 324, 325, 326, 327, 328, 329, 330, 331],
        vary: &[(Apps, &["aaab"]), (SetBy, &["adds", "gives"])],
    },
];

#[cfg(test)]
mod tests {
    use super::*;

    #[rustfmt::skip] // one row, as the header of cells.tsv
    const NAMES: [&str; FACTS] = [
        "src", "class", "place", "props", "where", "rkey", "stype", "rtype", "sobs", "robs", "raccess", "apps", "own", "setby",
        "decl",
    ];

    /// The rows of `cells.tsv` after its header, which must name the facts in the order of [`Fact`].
    fn cells() -> Vec<Vec<&'static str>> {
        let mut lines = include_str!("cells.tsv").lines().filter(|l| !l.starts_with('#'));
        let head: Vec<&str> = lines.next().unwrap().split('\t').collect();
        assert_eq!(head[4..], NAMES[..], "the columns of cells.tsv");
        lines.map(|l| l.split('\t').collect()).collect()
    }

    /// Every tuple of the cross product of a family.
    fn tuples(fam: &Family) -> Vec<Vec<&'static str>> {
        let mut out: Vec<Vec<&'static str>> = vec![Vec::new()];
        for fact in ALL {
            let values = fam.values(fact);
            out = out
                .into_iter()
                .flat_map(|t| {
                    values.iter().map(move |v| {
                        let mut t = t.clone();
                        t.push(*v);
                        t
                    })
                })
                .collect();
        }
        out
    }

    /// A family claims no tuple that its probe did not measure at the lines it names, and names no line that is not one of its
    /// tuples.
    #[test]
    fn every_family_is_measured_cells() {
        let cells = cells();
        for fam in MEASURED_FAMILIES {
            let pr = fam.pr.to_string();
            let ours: Vec<&Vec<&str>> = cells
                .iter()
                .filter(|c| c[0] == pr && fam.lines.iter().any(|l| l.to_string() == c[1]))
                .collect();
            let tuples = tuples(fam);
            for t in &tuples {
                assert!(
                    ours.iter().any(|c| c[4..] == t[..]),
                    "corpus PR {pr}, lines {:?}: no cell {t:?}",
                    fam.lines
                );
            }
            for l in fam.lines {
                assert!(
                    ours.iter()
                        .any(|c| c[1] == l.to_string() && tuples.iter().any(|t| c[4..] == t[..])),
                    "corpus PR {pr}: line {l} is no cell of the family"
                );
            }
        }
    }

    /// A where() is held only as a family lists it, whole: kinds that cells measured apart at one count are not served together
    /// (review of PR 10861, round 5, HIGH 1). The reads are the base shape and the base shape onto a table of the same app.
    #[test]
    fn a_where_is_held_only_as_a_family_lists_it() {
        let with = |w: &str, apps: Option<&str>| {
            let mut read: [String; FACTS] = BASE.map(|v| v[0].to_string());
            read[Where as usize] = w.to_string();
            if let Some(a) = apps {
                read[Apps as usize] = a.to_string();
            }
            measured_family(&read).is_some()
        };
        for (w, apps) in [
            ("many:const,field", None),
            ("many:const,filter", None),
            ("many:field,filter", None),
            ("2:const,filter", Some("aaa-")),
            ("2:field,filter", Some("aaa-")),
        ] {
            assert!(!with(w, apps), "{w} {apps:?}: no cell has it");
        }
        for (w, apps) in [
            ("2:const,filter", None),
            ("many:const,field,filter", None),
            ("many:field", Some("aaa-")),
        ] {
            assert!(with(w, apps), "{w} {apps:?}: a family lists it");
        }
    }

    /// The base shape is a measured cell, so a read of it is served.
    #[test]
    fn the_base_shape_is_held() {
        let read: [String; FACTS] = BASE.map(|v| v[0].to_string());
        assert!(measured_family(&read).is_some());
        let mut moved = read.clone();
        moved[Where as usize] = "1:field".to_string();
        moved[RType as usize] = "temporary".to_string();
        assert!(
            measured_family(&moved).is_none(),
            "a temporary related table with a where() has no cell"
        );
    }
}
