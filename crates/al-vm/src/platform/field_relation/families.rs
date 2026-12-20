//! The families of facts that the probes measured together for RelationFieldNo of a relation that names a table and no field
//! (al-runner issue 10396; owner's decision on PR 10861, 2026-12-18): a read is served, 0 through the assumption
//! `relation-field-no-without-field`, only when one family of [`MEASURED_FAMILIES`] holds every one of its facts.
//!
//! A family is one value set per fact that one probe measured as a full cross product, every other fact at [`BASE`]. Each
//! family names its corpus pull request and the lines of its cells; `cells.tsv` (written by `tools/relation_field_no_cells.py`
//! from the probe files) lists every measured cell, and the test below checks that each tuple of each family is one of them.
//! The where() is measured at one, two and many conditions: a where() is held when each of its kinds (const, filter, field) is
//! in a value of the family with the same count (`where_held`); any other where() is not.

use super::super::objects::prop;
use super::WithoutField;
use al_builtins::value::RtType;
use al_ir::{Field, ObjectHead as Object, RelationSetBy, RelationWhere, Table};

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
    /// `0`, or the count (`1`, `2`, `many`) and the kinds of the where() conditions: `2:const,field`.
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
    /// What set the relation: `decl`, `gives` (one modify() on a field without one), `adds`, `adds-where`, `adds-cond` or
    /// `adds-cond-where` (one modify() after the field's own relation; `cond`: it ends in a condition, `where`: it has a where()).
    SetBy,
}

use Fact::*;

const FACTS: usize = 14;
const ALL: [Fact; FACTS] = [
    Src, Class, Place, Props, Where, RKey, SType, RType, SObs, RObs, RAccess, Apps, Own, SetBy,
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
        ALL.iter().all(|&fact| {
            let (values, r) = (self.values(fact), read[fact as usize].as_str());
            if fact == Where {
                where_held(r, values)
            } else {
                values.contains(&r)
            }
        })
    }
}

/// Whether the where() `read` is held by the where() values of a family: none by `0`; one, two or many conditions when each
/// of their kinds is in a value of the same count (owner's decision on PR 10861, 2026-12-18).
fn where_held(read: &str, values: &[&str]) -> bool {
    if read == "0" {
        return values.contains(&"0");
    }
    let Some((count, kinds)) = read.split_once(':') else {
        return false;
    };
    kinds.split(',').all(|k| {
        values
            .iter()
            .filter_map(|v| v.split_once(':'))
            .any(|(c, ks)| c == count && ks.split(',').any(|x| x == k))
    })
}

/// The family that holds every fact of `read`, if any.
pub(super) fn measured_family(read: &[String; FACTS]) -> Option<&'static Family> {
    MEASURED_FAMILIES.iter().find(|fam| fam.holds(read))
}

/// The facts of the relation `w`, in the tokens of `cells.tsv`; `?` where a fact cannot be read. `None`: the arm does not
/// name the related table alone (a relation onto SystemRowVersion, lowered to no field).
pub(super) fn facts(w: &WithoutField<'_>, table_too: bool) -> Option<[String; FACTS]> {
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
    Some([
        type_token(&f.ty),
        class.to_string(),
        place.unwrap_or_else(|| "?".to_string()),
        props_token(f),
        where_token(w),
        key_token(w.related_schema),
        table_token(table, "TableType", "normal"),
        table_token(related, "TableType", "normal"),
        table_token(table, "ObsoleteState", "no"),
        table_token(related, "ObsoleteState", "no"),
        table_token(related, "Access", "public"),
        apps_token(w),
        (if same { "yes" } else { "no" }).to_string(),
        set_by_token(f, table_too),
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
    let Some(declaring) = w.declaring else {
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

/// [`Fact::SetBy`].
fn set_by_token(f: &Field, table_too: bool) -> String {
    match (f.relation_set_by, f.relation_texts.as_slice()) {
        (RelationSetBy::Declaration, []) => "decl".to_string(),
        (RelationSetBy::OneModify, []) => "gives".to_string(),
        (RelationSetBy::OneModify, [_, added]) => {
            let cond = if table_too { "adds-cond" } else { "adds" };
            let wh = if added.to_lowercase().contains("where") {
                "-where"
            } else {
                ""
            };
            format!("{cond}{wh}")
        }
        _ => "?".to_string(),
    }
}

/// The measured families, by corpus pull request. Proposed by `tools/relation_field_no_cells.py --families` from `cells.tsv`:
/// per pull request the largest groups of cells that differ in one fact (the type pairs of corpus PR 2324 in two), then each
/// cell left as a family of its own. Files, in tests/al-language/metadata/platform-tables/: corpus PR 1999
/// FieldRelationFieldNoKeyShapes.al (merged as 1fb99dba), 2274 FieldRelationFieldNoOtherApp.al (merged as 300c9ef3), 2287
/// FieldRelationFieldNoMoreShapes.al (merged as 239edfcf), 2291 FieldRelationFieldNoAppCombinations.al (open, at 09d15732) and
/// 2324 FieldRelationFieldNoTypePairs.al (open, at 42c75fba; run 49773946017, green on 27.5/28.5/29.0).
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
    // FieldRelationFieldNoOtherApp.al: FieldTable_Extension_OfThisAppsTable_ExtVendor and 13 more.
    Family {
        pr: 2274,
        lines: &[410, 704, 718, 732, 760, 774, 844, 886, 914, 928, 942, 970, 984, 1096],
        vary: &[(RKey, &["Code[10]", "Code[20]", "Code[20],Code[20]", "Code[20],Integer", "Code[20],Text[30]", "Enum,Code[20],Integer", "Enum,Code[20],Integer,Integer", "Integer", "Integer,Code[20],Code[20]"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_Extension_OfThisAppsTable_ExtVendor and 9 more.
    Family {
        pr: 2274,
        lines: &[410, 648, 662, 676, 690, 704, 718, 760, 774, 1096],
        vary: &[(Props, &["-", "NotBlank=true", "TestTableRelation=false", "TestTableRelation=false;ValidateTableRelation=false", "ValidateTableRelation=false"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_KeyShape_IntegerToCode20 and 4 more.
    Family {
        pr: 2274,
        lines: &[438, 816, 872, 900, 956],
        vary: &[(Src, &["Integer"]), (RKey, &["Code[20]", "Integer", "Integer,Code[20]", "Integer,Code[20],Code[20]"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_Control_OwnNoField and 10 more.
    Family {
        pr: 2274,
        lines: &[410, 452, 704, 718, 760, 774, 1096, 1124, 1138, 1152, 1166],
        vary: &[(Apps, &["aaa-", "aab-", "aba-", "abb-", "abc-"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_Extension_OfThisAppsTable_ExtVendor and 8 more.
    Family {
        pr: 2274,
        lines: &[410, 536, 550, 564, 704, 718, 760, 774, 1096],
        vary: &[(Where, &["0", "1:const", "1:field", "1:filter"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_Extension_OfThisAppsTable_ExtCurrency and 4 more.
    Family {
        pr: 2274,
        lines: &[424, 746, 788, 830, 1110],
        vary: &[(Src, &["Code[10]"]), (RKey, &["Code[10]", "Code[10],Code[10]", "Code[20]"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_Extension_OfThisAppsTable_ExtVendor and 7 more.
    Family {
        pr: 2274,
        lines: &[410, 704, 718, 760, 774, 998, 1026, 1096],
        vary: &[(Class, &["FlowField", "FlowFilter", "Normal"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_Extension_OfThisAppsTable_ExtVendor and 7 more.
    Family {
        pr: 2274,
        lines: &[410, 704, 718, 760, 774, 1040, 1068, 1096],
        vary: &[(Place, &["-", "0:Code[20]", "0:Code[20],Code[10]"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_Extension_OfThisAppsTable_ExtVendor and 8 more.
    Family {
        pr: 2274,
        lines: &[410, 704, 718, 760, 774, 830, 858, 872, 1096],
        vary: &[(Src, &["Code[10]", "Code[20]", "Integer", "Text[50]"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_Extension_OfThisAppsTable_ExtCurrency and 3 more.
    Family {
        pr: 2274,
        lines: &[424, 788, 1012, 1110],
        vary: &[(Src, &["Code[10]"]), (Class, &["FlowFilter", "Normal"]), (RKey, &["Code[10]"])],
    },
    // FieldRelationFieldNoOtherApp.al: FieldTable_Extension_OfThisAppsTable_ExtCurrency and 3 more.
    Family {
        pr: 2274,
        lines: &[424, 788, 1082, 1110],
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
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Combined_ExtWhere and 12 more.
    Family {
        pr: 2287,
        lines: &[1352, 1366, 1380, 1394, 1408, 1422, 1436, 1450, 1464, 1478, 1492, 2418, 2796],
        vary: &[(Where, &["0", "1:const", "1:field", "1:filter", "2:const", "2:const,field", "2:const,filter", "2:field", "2:field,filter", "2:filter", "many:const", "many:const,field,filter"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Combined_ExtTwoKeys and 7 more.
    Family {
        pr: 2287,
        lines: &[1506, 1520, 1534, 1548, 1562, 1576, 2432, 2824],
        vary: &[(Where, &["0", "1:const", "1:field", "1:filter", "2:const", "2:const,field", "2:field,filter", "many:const,field,filter"]), (RKey, &["Code[20],Code[20]"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_OwnTable_ExtensionOfOwnTable and 4 more.
    Family {
        pr: 2287,
        lines: &[1114, 1128, 1142, 1156, 1254],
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
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Modify_BareToVendor and 3 more.
    Family {
        pr: 2287,
        lines: &[2167, 2237, 2251, 2265],
        vary: &[(Apps, &["abaa"]), (SetBy, &["adds", "adds-cond", "gives"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Type_Code20OntoGuid, FieldTable_Type_GuidOntoSameType.
    Family {
        pr: 2287,
        lines: &[1660, 2122],
        vary: &[(Src, &["Code[20]", "Guid"]), (RKey, &["Guid"]), (Apps, &["aaa-"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Combined_ExtWhere and 3 more.
    Family {
        pr: 2287,
        lines: &[1464, 2460, 2488, 2796],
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
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Combined_ExtFilter, FieldTable_Combined_FilterTwoKeys.
    Family {
        pr: 2287,
        lines: &[2474, 2810],
        vary: &[(Class, &["FlowFilter"]), (RKey, &["Code[20]", "Code[20],Code[20]"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_OwnTable_ExtensionOfOwnTable and 2 more.
    Family {
        pr: 2287,
        lines: &[1114, 1184, 1254],
        vary: &[(Class, &["FlowFilter", "Normal"]), (Apps, &["aaa-"]), (Own, &["yes"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Combined_ExtTwoKeys, FieldTable_Combined_KeySecondOntoTwoKeys.
    Family {
        pr: 2287,
        lines: &[2768, 2824],
        vary: &[(Place, &["-", "1:Code[20],Code[20]"]), (RKey, &["Code[20],Code[20]"])],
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
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Modify_OwnThenVendor and 2 more.
    Family {
        pr: 2287,
        lines: &[2223, 2237, 2251],
        vary: &[(Apps, &["aaaa", "abaa"]), (SetBy, &["adds"])],
    },
    // FieldRelationFieldNoMoreShapes.al: FieldTable_Combined_ExtensionOfBusinessFoundation and 3 more.
    Family {
        pr: 2287,
        lines: &[2418, 2446, 2838, 2852],
        vary: &[(Apps, &["aaa-", "aba-", "abc-"])],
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
    // FieldRelationFieldNoAppCombinations.al: FieldTable_Dependency_XAppB_BaseApp and 10 more.
    Family {
        pr: 2291,
        lines: &[165, 179, 193, 207, 235, 249, 263, 277, 291, 305, 319],
        vary: &[(Apps, &["aaa-", "aab-", "aba-", "abb-", "abc-"])],
    },
    // Corpus PR 2324 (run 49773946017, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_Type_BigInteger and 16 more.
    Family {
        pr: 2324,
        lines: &[1894, 1895, 1896, 1897, 1898, 1899, 1900, 1901, 1902, 1903, 1904, 1905, 1906, 1907, 1908, 1909, 1935, 1936, 1937, 1938, 1939, 1940, 1941, 1942, 1943, 1944, 1945, 1946, 1947, 1948, 1949, 1950, 1976, 1977, 1978, 1979, 1980, 1981, 1982, 1983, 1984, 1985, 1986, 1987, 1988, 1989, 1990, 1991, 2017, 2018, 2019, 2020, 2021, 2022, 2023, 2024, 2025, 2026, 2027, 2028, 2029, 2030, 2031, 2032, 2058, 2059, 2060, 2061, 2062, 2063, 2064, 2065, 2066, 2067, 2068, 2069, 2070, 2071, 2072, 2073, 2099, 2100, 2101, 2102, 2103, 2104, 2105, 2106, 2107, 2108, 2109, 2110, 2111, 2112, 2113, 2114, 2140, 2141, 2142, 2143, 2144, 2145, 2146, 2147, 2148, 2149, 2150, 2151, 2152, 2153, 2154, 2155, 2181, 2182, 2183, 2184, 2185, 2186, 2187, 2188, 2189, 2190, 2191, 2192, 2193, 2194, 2195, 2196, 2222, 2223, 2224, 2225, 2226, 2227, 2228, 2229, 2230, 2231, 2232, 2233, 2234, 2235, 2236, 2237, 2263, 2264, 2265, 2266, 2267, 2268, 2269, 2270, 2271, 2272, 2273, 2274, 2275, 2276, 2277, 2278, 2304, 2305, 2306, 2307, 2308, 2309, 2310, 2311, 2312, 2313, 2314, 2315, 2316, 2317, 2318, 2319, 2345, 2346, 2347, 2348, 2349, 2350, 2351, 2352, 2353, 2354, 2355, 2356, 2357, 2358, 2359, 2360, 2386, 2387, 2388, 2389, 2390, 2391, 2392, 2393, 2394, 2395, 2396, 2397, 2398, 2399, 2400, 2401, 2427, 2428, 2429, 2430, 2431, 2432, 2433, 2434, 2435, 2436, 2437, 2438, 2439, 2440, 2441, 2442, 2468, 2469, 2470, 2471, 2472, 2473, 2474, 2475, 2476, 2477, 2478, 2479, 2480, 2481, 2482, 2483, 2509, 2510, 2511, 2512, 2513, 2514, 2515, 2516, 2517, 2518, 2519, 2520, 2521, 2522, 2523, 2524, 2550, 2551, 2552, 2553, 2554, 2555, 2556, 2557, 2558, 2559, 2560, 2561, 2562, 2563, 2564, 2565],
        vary: &[(Src, &["BigInteger", "Boolean", "Code[20]", "Date", "DateFormula", "DateTime", "Decimal", "Duration", "Enum", "Guid", "Integer", "Media", "MediaSet", "Option", "RecordId", "Text[50]", "Time"]), (RKey, &["BigInteger", "Boolean", "Code[20]", "Code[20],Code[20]", "Code[20],Code[20],Code[20]", "Date", "DateTime", "Decimal", "Enum", "Guid", "Integer", "Integer,Code[20]", "Option", "RecordId", "Text[50]", "Time"]), (Apps, &["aaa-"])],
    },
    // Corpus PR 2324 (run 49773946017, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_ModifyWhere.
    Family {
        pr: 2324,
        lines: &[2686, 2687, 2688, 2689],
        vary: &[(Where, &["1:const", "1:field", "1:filter", "many:const"]), (Apps, &["aaaa"]), (SetBy, &["gives"])],
    },
    // Corpus PR 2324 (run 49773946017, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_Type_Code20, FieldTable_Where.
    Family {
        pr: 2324,
        lines: &[1894, 2608, 2609, 2610, 2611],
        vary: &[(Where, &["0", "many:const", "many:const,field,filter", "many:field"]), (Apps, &["aaa-"])],
    },
    // Corpus PR 2324 (run 49773946017, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_PendingSource.
    Family {
        pr: 2324,
        lines: &[2763, 2764],
        vary: &[(Where, &["0", "1:field"]), (SObs, &["pending"]), (Apps, &["aaa-"])],
    },
    // Corpus PR 2324 (run 49773946017, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_RemovedSource.
    Family {
        pr: 2324,
        lines: &[2784, 2785],
        vary: &[(Where, &["0", "1:field"]), (SObs, &["removed"]), (Apps, &["aaa-"])],
    },
    // Corpus PR 2324 (run 49773946017, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_RemovedSource.
    Family {
        pr: 2324,
        lines: &[2787, 2788],
        vary: &[(Where, &["0", "1:field"]), (SObs, &["removed"]), (RObs, &["removed"]), (Apps, &["aaa-"])],
    },
    // Corpus PR 2324 (run 49773946017, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_RemovedField.
    Family {
        pr: 2324,
        lines: &[2807, 2808],
        vary: &[(Props, &["ObsoleteState=removed"]), (Where, &["0", "1:field"]), (RObs, &["removed"]), (Apps, &["aaa-"])],
    },
    // Corpus PR 2324 (run 49773946017, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_PendingSource, FieldTable_RemovedSource.
    Family {
        pr: 2324,
        lines: &[2761, 2782],
        vary: &[(SObs, &["pending", "removed"])],
    },
    // Corpus PR 2324 (run 49773946017, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_Where.
    Family {
        pr: 2324,
        lines: &[2609, 2611, 2613],
        vary: &[(Where, &["many:const,field,filter"]), (Apps, &["aaa-", "aba-"])],
    },
    // Corpus PR 2324 (run 49773946017, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_ModifyWhere.
    Family {
        pr: 2324,
        lines: &[2688, 2692],
        vary: &[(Where, &["1:field"]), (Apps, &["aaaa"]), (SetBy, &["adds", "gives"])],
    },
    // Corpus PR 2324 (run 49773946017, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_ModifyWhere.
    Family {
        pr: 2324,
        lines: &[2691],
        vary: &[(Apps, &["abaa"]), (SetBy, &["adds-where"])],
    },
    // Corpus PR 2324 (run 49773946017, green on 27.5/28.5/29.0), FieldRelationFieldNoTypePairs.al: FieldTable_PendingSource.
    Family {
        pr: 2324,
        lines: &[2766],
        vary: &[(SObs, &["pending"]), (RObs, &["pending"]), (Apps, &["aaa-"]), (Own, &["yes"])],
    },
];

#[cfg(test)]
mod tests {
    use super::*;

    #[rustfmt::skip] // one row, as the header of cells.tsv
    const NAMES: [&str; FACTS] = [
        "src", "class", "place", "props", "where", "rkey", "stype", "rtype", "sobs", "robs", "raccess", "apps", "own", "setby",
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
            ("many:filter", None),
            ("many:field", None),
            ("many:const,field", None),
            ("many:const,filter", None),
            ("2:field", Some("aaa-")),
            ("many:filter", Some("aaa-")),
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
        moved[Where as usize] = "1:const".to_string();
        moved[RType as usize] = "temporary".to_string();
        assert!(
            measured_family(&moved).is_none(),
            "a temporary related table with a where() has no cell"
        );
    }
}
