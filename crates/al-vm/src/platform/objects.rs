//! The tables that list the compiled objects: AllObj, AllObjWithCaption, CodeUnit Metadata and
//! Table Metadata. Their rows come from the program, which holds every object of every loaded
//! app: the ones the checker reached are compiled, the others are shells that keep their id,
//! name, namespace, owning app and the properties written in the object body (ADR-013).
//!
//! The corpus pins these in record/TestAllObjVirtualTable.al, corpus:"Test AllObj Owning App Kinds",
//! corpus:"Test Codeunit Metadata Virt T", corpus:"Test Codeunit Inventory Order" and
//! corpus:"Test Table Metadata Virt Tbl". AL Runner measured the rest by decompiling the platform's
//! providers (`docs/virtual-tables-allobj.md` there); where a column is not pinned by the corpus
//! the rule used is stated at the column.

use super::mat::Entry;
use super::{Blank, Providers, ids, option};
use crate::Engine;
use crate::platform::set;
use crate::platform::{cell, columns};
use al_builtins::assumptions::Assumption;
use al_builtins::value::Value;
use al_data::{Row, TableDef};
use al_ir::{Object, ObjectHead, ObjectInfo};
use std::collections::HashMap;

/// The option ordinal of the AllObj "Object Type" member for an object kind, if the kind is listed.
/// Members: TableData=0, Table=1, Report=3, Codeunit=5, XMLport=6, MenuSuite=7, Page=8, Query=9,
/// System=10, FieldNumber=11, PageExtension=14, TableExtension=15, Enum=16, EnumExtension=17,
/// Profile=18, ProfileExtension=19, PermissionSet=20, PermissionSetExtension=21,
/// ReportExtension=22 (the declaration of the AllObj table in the platform app).
pub(super) fn object_type(kind: al_ir::ObjKind) -> Option<i32> {
    Some(match kind {
        al_ir::ObjKind::Table => 1,
        al_ir::ObjKind::Report => 3,
        al_ir::ObjKind::Codeunit => 5,
        al_ir::ObjKind::XmlPort => 6,
        al_ir::ObjKind::Page => 8,
        al_ir::ObjKind::Query => 9,
        al_ir::ObjKind::PageExtension => 14,
        al_ir::ObjKind::TableExtension => 15,
        al_ir::ObjKind::Enum => 16,
        al_ir::ObjKind::EnumExtension => 17,
        al_ir::ObjKind::Profile => 18,
        al_ir::ObjKind::PermissionSet => 20,
        al_ir::ObjKind::PermissionSetExtension => 21,
        al_ir::ObjKind::ReportExtension => 22,
        _ => return None,
    })
}

/// Whether AllObjWithCaption fills "App ID" for the kind: tables, reports, xmlports, pages, queries,
/// codeunits and the extension kinds, not enums, permission sets or profiles (corpus
/// record/TestAllObjVirtualTable.al `AllObjWithCaption_FindEnum_BaseApplicationEnum_AppIdIsEmpty`
/// pins the enum; the rest is AL Runner's reading of the platform provider).
fn carries_app_id(kind: al_ir::ObjKind) -> bool {
    matches!(
        kind,
        al_ir::ObjKind::Table
            | al_ir::ObjKind::Report
            | al_ir::ObjKind::XmlPort
            | al_ir::ObjKind::Page
            | al_ir::ObjKind::Query
            | al_ir::ObjKind::Codeunit
            | al_ir::ObjKind::PageExtension
            | al_ir::ObjKind::TableExtension
            | al_ir::ObjKind::EnumExtension
            | al_ir::ObjKind::PermissionSetExtension
            | al_ir::ObjKind::ReportExtension
    )
}

/// The value of property `name` as written in the object body.
pub(crate) fn prop<'a, O: ObjectInfo + ?Sized>(o: &'a O, name: &str) -> Option<&'a str> {
    o.properties()
        .iter()
        .find(|(k, _)| k.eq_ignore_ascii_case(name))
        .map(|(_, v)| v.trim())
}

/// `"Quoted Name"` or `Name` as the name it spells.
pub(super) fn ident(v: &str) -> String {
    let v = v.trim();
    v.strip_prefix('"')
        .and_then(|s| s.strip_suffix('"'))
        .unwrap_or(v)
        .to_string()
}

/// The first string literal of a property value: `'It''s'` is `It's`. A value that does not start
/// with a literal has none.
pub(crate) fn string_lit(v: &str) -> Option<String> {
    let rest = v.trim().strip_prefix('\'')?;
    let mut out = String::new();
    let mut chars = rest.chars().peekable();
    while let Some(c) = chars.next() {
        if c == '\'' {
            if chars.peek() == Some(&'\'') {
                out.push('\'');
                chars.next();
            } else {
                return Some(out);
            }
        } else {
            out.push(c);
        }
    }
    None
}

/// `body` split at its top-level commas (outside parentheses and quotes), each part trimmed. `None` for an empty part.
pub(super) fn split_top(body: &str) -> Option<Vec<&str>> {
    let (mut parts, mut start, mut depth, mut quote) = (Vec::new(), 0, 0usize, None::<char>);
    for (i, c) in body.char_indices() {
        match (quote, c) {
            (Some(q), c) if c == q => quote = None,
            (Some(_), _) => {}
            (None, '\'' | '"') => quote = Some(c),
            (None, '(') => depth += 1,
            (None, ')') => depth = depth.checked_sub(1)?,
            (None, ',') if depth == 0 => {
                parts.push(body[start..i].trim());
                start = i + 1;
            }
            _ => {}
        }
    }
    parts.push(body[start..].trim());
    (!parts.iter().any(|p| p.is_empty())).then_some(parts)
}

/// The APIVersion column of Page Metadata and Query Metadata, with the assumption a row that holds it rests on.
/// Undeclared reads BC's own default `beta` (corpus:"Test Page Metadata Properties"/Record_PageMetadata_PageDeclaringNoPropertiesColumns_ReportsDefaults, corpus:"W7 Query Filters"
/// QueryMetadata_NormalQuery_ApiColumnsAreBlank); one declared version reads as declared
/// (corpus:"LT P163 PM Api"/P163_PageMetadata_ApiPage_Row, corpus:"Test Query Metadata VT"). Two to four declared versions read
/// in declared order joined by `,` under assumption `api-version-list-comma-joined` (corpus PR 1602,
/// pages/properties/PageMetadataMultiApiVersion.al:98-395); five or more are not measured and are refused. A value that
/// is not a list of literals keeps the first literal, as before.
pub(crate) fn api_version_column<O: ObjectInfo + ?Sized>(
    o: &O,
) -> Result<(String, Option<al_builtins::assumptions::Assumption>), String> {
    match api_versions(o).as_deref() {
        Some([one]) => Ok((truncate(one, 250), None)),
        Some(several @ ([_, _] | [_, _, _] | [_, _, _, _])) => Ok((
            truncate(&several.join(","), 250),
            Some(al_builtins::assumptions::Assumption::ApiVersionListCommaJoined),
        )),
        Some(more) => Err(format!(
            "APIVersion declares {} versions (what the column holds is measured for two to four)",
            more.len()
        )),
        None => {
            let first = prop(o, "APIVersion").and_then(string_lit).unwrap_or_default();
            Ok((truncate(&first, 250), None))
        }
    }
}

/// The versions APIVersion declares, in declared order, any count: `beta` when undeclared, `None` for a value that is
/// not a list of literals.
pub(crate) fn api_versions<O: ObjectInfo + ?Sized>(o: &O) -> Option<Vec<String>> {
    let Some(v) = prop(o, "APIVersion") else {
        return Some(vec!["beta".into()]);
    };
    let is_lit = |p: &&str| p.len() >= 2 && p.starts_with('\'') && p.ends_with('\'');
    split_top(v)
        .filter(|parts| parts.iter().all(is_lit))
        .and_then(|parts| parts.into_iter().map(string_lit).collect())
}

pub(super) fn truthy(v: &str) -> bool {
    v.trim().eq_ignore_ascii_case("true")
}

/// The member of `members` that `text` spells, case-insensitively, as the member is written.
pub(super) fn member<'a>(members: &[&'a str], text: &str) -> Option<&'a str> {
    let t = ident(text);
    members.iter().find(|m| m.eq_ignore_ascii_case(&t)).copied()
}

const PAGE_TYPES: &[&str] = &[
    "Card",
    "List",
    "RoleCenter",
    "CardPart",
    "ListPart",
    "Document",
    "Worksheet",
    "ListPlus",
    "ConfirmationDialog",
    "NavigatePage",
    "StandardDialog",
    "API",
    "HeadlinePart",
    "XmlPort",
    "PromptDialog",
    "ReportPreview",
    "ReportProcessingOnly",
    "UserControlHost",
];
const TABLE_TYPES: &[&str] = &[
    "Normal",
    "CRM",
    "ExternalSQL",
    "Exchange",
    "MicrosoftGraph",
    "Query",
    "Temporary",
];
const QUERY_TYPES: &[&str] = &["Normal", "API"];
const CODEUNIT_SUBTYPES: &[&str] = &["Normal", "Test", "TestRunner", "Upgrade", "Install"];

/// The members of CodeUnit Metadata TestType and RequiredTestIsolation in ordinal order
/// (corpus:"LT X Object Props Tests"/TestCodeunits_TestTypeAndRequiredTestIsolation_InMetadata, corpus:"LT X Object Props Tests"/TestCodeunits_TestTypeAndRequiredTestIsolation_InMetadata2).
const TEST_TYPES: &[&str] = &["None", "UnitTest", "IntegrationTest", "Uncategorized", "AITest"];
const TEST_ISOLATIONS: &[&str] = &["None", "Disabled", "Codeunit", "Function"];

/// What the program says about each object, by name and by owner.
pub(super) struct Catalog<'a> {
    /// The heads of the objects: what a pass over all of them reads, so a run over a compile cache makes no object
    /// for it (ADR-054).
    pub objects: &'a [ObjectHead],
    /// The objects of the dependency packages without AL source: ids only, never among `objects`.
    unsourced: &'a al_ir::UnsourcedObjects,
    /// The objects themselves, for what a head does not hold (made on first touch).
    pub full: &'a al_ir::Objects,
    pub apps: &'a [al_ir::AppInfo],
    /// The lookups by name and id, built on first use and kept on the engine (the program does not change under it, and
    /// a permission guard asks once per control of a page): a provider that reads only `objects` and `apps` (a Field row by
    /// its key) does not pay for them.
    maps: &'a std::sync::OnceLock<Maps>,
    /// Which app depends on which (`app_graph.rs`).
    graph: &'a crate::app_graph::AppGraph,
}

#[derive(Default)]
pub(crate) struct Maps {
    /// (base kind, lower-case name) to the ids of the objects of that name, each with whether the object is a stub that
    /// gives way ([`gives_way`]).
    names: HashMap<(al_ir::ObjKind, String), Vec<(u32, bool)>>,
    /// The same, with the index of the app that declares each object (for [`Catalog::id_of_from`]).
    named_in: HashMap<(al_ir::ObjKind, String), Vec<u32>>,
    /// The index of the platform's own app, seen from every app (for [`Catalog::id_of_from`]).
    platform: Option<usize>,
    /// Table id to the first table object of that id that is not declared `ObsoleteState = Moved`, else the first.
    tables: HashMap<u32, usize>,
    /// Page id to the page extensions that extend it, in program order.
    page_extensions: HashMap<u32, Vec<usize>>,
    /// The table extensions of a table's own app, by table id, as object indexes ([`Catalog::own_app_extensions`]).
    own_app_extensions: std::collections::HashMap<u32, Vec<usize>>,
}

impl<'a> Catalog<'a> {
    pub(super) fn new(engine: &'a Engine) -> Catalog<'a> {
        let program = &engine.program;
        Catalog {
            objects: program.objects.heads(),
            full: &program.objects,
            apps: &program.apps,
            unsourced: &engine.unsourced_objects,
            maps: &engine.catalog_maps,
            graph: &engine.events.apps,
        }
    }

    fn maps(&self) -> &Maps {
        self.maps.get_or_init(|| {
            let mut m = Maps::default();
            for (i, o) in self.objects.iter().enumerate() {
                if let (al_ir::ObjKind::PageExtension, Some(base)) = (o.kind, o.extends_id) {
                    m.page_extensions.entry(base).or_default().push(i);
                }
                if let Some(id) = o.id {
                    m.names
                        .entry((o.kind, o.name.to_lowercase()))
                        .or_default()
                        .push((id, gives_way(o)));
                    m.named_in
                        .entry((o.kind, o.name.to_lowercase()))
                        .or_default()
                        .push(o.app);
                    if o.kind == al_ir::ObjKind::Table {
                        // A moved table is not in the runtime app (corpus:"LT AW Moved Tests"/MovedTable_OwnApp_ReadAndWrite, corpus:"LT AW Moved Tests"/MovedTable_BaseApp_NoSeries_AllObjRows): the
                        // table it moved to holds the id (al-runner issue 6716).
                        let first = m.tables.entry(id).or_insert(i);
                        if moved(&self.objects[*first]) && !moved(o) {
                            *first = i;
                        }
                    }
                }
            }
            for (i, o) in self
                .objects
                .iter()
                .enumerate()
                .filter(|(_, o)| o.kind == al_ir::ObjKind::TableExtension)
            {
                if let Some(base) = o.extends_id
                    && m.tables.get(&base).is_some_and(|&t| self.objects[t].app == o.app)
                {
                    m.own_app_extensions.entry(base).or_default().push(i);
                }
            }
            m.platform = (self.apps.iter()).position(|a| a.id.eq_ignore_ascii_case(al_sema_platform_app_id()));
            m
        })
    }

    /// The page extensions of page `id`, in program order (none for `None`).
    pub(super) fn page_extensions_of(&self, id: Option<u32>) -> Vec<&'a Object> {
        id.and_then(|id| self.maps().page_extensions.get(&id))
            .map_or_else(Vec::new, |v| v.iter().map(|&i| &self.full[i]).collect())
    }

    /// The table extensions of the app of table `id` (the one [`table_by_id`](Self::table_by_id) finds) that extend it, as object
    /// indexes.
    pub(super) fn own_app_extensions(&self, id: u32) -> &[usize] {
        self.maps().own_app_extensions.get(&id).map_or(&[], Vec::as_slice)
    }

    /// The first table object with this id.
    pub(super) fn table_by_id(&self, id: u32) -> Option<&'a ObjectHead> {
        self.table_index(id).map(|i| &self.objects[i])
    }

    /// The place of [`Catalog::table_by_id`] among the program's objects.
    pub(super) fn table_index(&self, id: u32) -> Option<usize> {
        self.maps().tables.get(&id).copied()
    }

    /// The manifest id of the app that owns `o`; empty for the platform's own objects, which no
    /// app owns (AL Runner leaves them without an owner).
    pub(super) fn owner<O: ObjectInfo + ?Sized>(&self, o: &O) -> [u8; 16] {
        owner_of(self.apps, o)
    }

    /// The id of the object of `kind` that a property value names: a number, `Page::"X"` or a name.
    pub(super) fn id_of(&self, kind: al_ir::ObjKind, value: &str) -> Result<u32, String> {
        self.id_of_from(kind, value, None)
    }

    /// Whether no loaded object of `kind` is named `name`.
    pub(super) fn names_no(&self, kind: al_ir::ObjKind, name: &str) -> bool {
        !self.maps().names.contains_key(&(kind, name.to_lowercase()))
    }

    /// The id of the object `parts` names, as app `from` sees it, in a dependency package without AL source.
    pub(super) fn unsourced_id(&self, from: u32, kind: al_ir::ObjKind, parts: &[String]) -> Option<u32> {
        let (_, object) = self.graph.answer(|graph| {
            let declared = self
                .apps
                .iter()
                .enumerate()
                .filter(|&(a, _)| a == from as usize || graph.depends(from as usize, a))
                .flat_map(|(_, app)| &app.dependencies);
            self.unsourced
                .resolve_for(kind, parts, declared)
                .map(|(p, o)| (p.app_id.as_str(), o.id))
        })?;
        u32::try_from(object).ok()
    }

    /// The ids of the loaded objects of `kind` that have a name, ascending.
    pub(super) fn loaded_ids(&self, kind: al_ir::ObjKind) -> std::sync::Arc<[i32]> {
        let names = &self.maps().names;
        let of_kind = names.iter().filter(|((k, _), _)| *k == kind).flat_map(|(_, ids)| ids);
        let mut ids: Vec<i32> = of_kind.filter_map(|&(id, _)| i32::try_from(id).ok()).collect();
        ids.sort_unstable();
        ids.into()
    }

    /// [`id_of`](Self::id_of) as the code of app `from` resolves the name: only objects of that app, of the apps it depends
    /// on (transitively) and of the platform count, as the AL compiler resolves a name from the declaring app. Corpus
    /// corpus:"LT Y94 Abp Action Ref" Y94_Ref_GrantsB: D365 BASIC of the Base Application names table 8613 "Config. Package Table" although
    /// the corpus app declares a table of that name too (corpus:table:"Config. Package Table"); BC composes the set.
    pub(super) fn id_of_from(&self, kind: al_ir::ObjKind, value: &str, from: Option<u32>) -> Result<u32, String> {
        let v = value.trim();
        let v = v.split_once("::").map_or(v, |(_, rest)| rest);
        if let Ok(n) = v.parse::<u32>() {
            return Ok(n);
        }
        let name = ident(v);
        let key = (kind, name.to_lowercase());
        let maps = self.maps();
        let all = maps.names.get(&key).map_or(&[][..], Vec::as_slice);
        // The platform's own app is seen from every app.
        let platform = maps.platform;
        let lookup = |graph: crate::app_graph::View<'_>| {
            match (from.filter(|&a| (a as usize) < graph.apps()), maps.named_in.get(&key)) {
                (Some(from), Some(apps)) => {
                    let sees = |a: usize| a == from as usize || Some(a) == platform || graph.depends(from as usize, a);
                    let seen: Vec<(u32, bool)> = all
                        .iter()
                        .zip(apps)
                        .filter(|(_, a)| (**a as usize) >= graph.apps() || sees(**a as usize))
                        .map(|(f, _)| *f)
                        .collect();
                    // The app's code compiled, so a name it sees in none of its apps means the dependency list read here
                    // is short (an app known under another id): the name is looked up in every app, as before.
                    one_id(if seen.is_empty() { all } else { &seen[..] })
                }
                _ => one_id(all),
            }
        };
        // The answer rests on an implied dependency where it differs without them (`app_graph.rs`).
        match self.graph.answer(lookup) {
            Some(Ok(id)) => Ok(id),
            None => Err(format!("no {kind} named `{name}`")),
            Some(Err(())) => Err(format!("more than one {kind} is named `{name}`")),
        }
    }
}

/// An object marked `ObsoleteState = Moved` or `Removed`: a stub that gives way to a live object of the same name, as
/// the compiler resolves a name (`al_sema::workspace::Workspace::pick_real`; must-not-compile
/// 0970-obsolete-removed-table.al for a removed table).
fn gives_way(o: &ObjectHead) -> bool {
    o.properties.iter().any(|(k, v)| {
        k.eq_ignore_ascii_case("ObsoleteState")
            && (v.trim().eq_ignore_ascii_case("Moved") || v.trim().eq_ignore_ascii_case("Removed"))
    })
}

/// The one id the objects of a name stand for: the stubs give way to the live objects, and objects of one id are one
/// object to a grant, which is keyed on (object type, id) (al-runner issue 6716: Base Application 29's moved table 231
/// "Reason Code" and Business Foundation's). `None` for no object, `Err` for two ids.
fn one_id(found: &[(u32, bool)]) -> Option<Result<u32, ()>> {
    let live = found.iter().any(|&(_, stub)| !stub);
    let mut ids = found.iter().filter(|&&(_, stub)| !live || !stub).map(|&(id, _)| id);
    let first = ids.next()?;
    Some(if ids.all(|id| id == first) { Ok(first) } else { Err(()) })
}

/// The id of Microsoft's `System` app. A copy of `al_sema::workspace::PLATFORM_APP_ID`, because al-sema is only a
/// dev-dependency of al-vm; the test `the_platform_app_id_is_al_semas` keeps the two equal (ADR-084 section 7).
pub(crate) fn al_sema_platform_app_id() -> &'static str {
    "8874ed3a-0643-4247-9ced-7a7002f7135d"
}

/// The caption a declaration states: the `Caption` literal, else the `ENU` entry of `CaptionML`, else the
/// name (AL's default caption). A caption that is not a literal is not known.
pub(crate) fn declared_caption(caption: Option<&str>, caption_ml: Option<&str>, name: &str) -> Result<String, String> {
    if let Some(c) = caption {
        return string_lit(c).ok_or_else(|| format!("Caption `{c}` is not a literal"));
    }
    if let Some(ml) = caption_ml {
        let enu = split_outside_quotes(ml)
            .iter()
            .find_map(|part| {
                let part = part.trim();
                let (lang, text) = part.split_once('=')?;
                lang.trim().eq_ignore_ascii_case("ENU").then(|| text.trim())
            })
            .and_then(string_lit);
        return enu.ok_or_else(|| format!("CaptionML `{ml}` has no ENU literal"));
    }
    Ok(name.to_string())
}

/// The entry for language code `lang` (`ENU`, `DEU`) of an ML property such as `SummaryML = ENU = 'x', DEU = 'y'`: `Ok(None)` when it has
/// none, `Err` when the property is not a list of literals.
pub(crate) fn ml_entry(ml: &str, lang: &str) -> Result<Option<String>, String> {
    for part in split_outside_quotes(ml) {
        let Some((code, text)) = part.trim().split_once('=') else {
            return Err(format!("`{ml}` is not a list of language = text entries"));
        };
        if code.trim().eq_ignore_ascii_case(lang) {
            return string_lit(text.trim())
                .map(Some)
                .ok_or_else(|| format!("`{ml}`: the {lang} entry is not a literal"));
        }
    }
    Ok(None)
}

/// `a='x,y',b='z'` split at the commas outside single quotes.
fn split_outside_quotes(s: &str) -> Vec<&str> {
    let (mut out, mut start, mut quoted) = (Vec::new(), 0, false);
    for (i, c) in s.char_indices() {
        match c {
            '\'' => quoted = !quoted,
            ',' if !quoted => {
                out.push(&s[start..i]);
                start = i + 1;
            }
            _ => {}
        }
    }
    out.push(&s[start..]);
    out
}

pub(super) fn truncate(s: &str, max: usize) -> String {
    s.chars().take(max).collect()
}

/// The object caption: the `Caption` property's literal, else the object name. A tableextension's row names it by its name:
/// its Caption is the caption of the table it extends (corpus:"TableExt Field Modify"/TableExt_CaptionProperty_TableCaptionAndMetadata).
pub(super) fn caption<O: ObjectInfo + ?Sized>(o: &O) -> String {
    if o.kind() == al_ir::ObjKind::TableExtension {
        return o.name().to_string();
    }
    prop(o, "Caption")
        .and_then(string_lit)
        .unwrap_or_else(|| o.name().to_string())
}

/// [`caption`] as a column value, cut to `max` characters: unknown where a tableextension sets the table's caption over another
/// (`al_ir::CAPTION_REFUSED`).
fn caption_value<O: ObjectInfo + ?Sized>(o: &O, max: usize) -> Value {
    match o.properties().iter().find(|(k, _)| k == al_ir::CAPTION_REFUSED) {
        Some((_, why)) => Value::Unknown(why.clone().into()),
        None => Value::Text(truncate(&caption(o), max).into()),
    }
}

/// `is_platform`, for the Field table's package columns.
pub(super) fn platform_object<O: ObjectInfo + ?Sized>(o: &O) -> bool {
    is_platform(o)
}

/// The App Package ID and App Runtime Package ID AllObj reports for `o`.
pub(super) fn package_ids<O: ObjectInfo + ?Sized>(c: &Catalog, o: &O) -> ([u8; 16], [u8; 16]) {
    (package_of(c.apps, o), runtime_package_id(c.apps, o))
}

fn namespace(o: &ObjectHead) -> String {
    o.namespace.clone().unwrap_or_default()
}

// ---- AllObj and AllObjWithCaption -----------------------------------------------------------------

/// The text of "Object Subtype" for an object (AllObjWithCaption).
fn subtype_text(o: &ObjectHead) -> Result<String, String> {
    let kind = o.kind;
    let unknown = |what: &str, v: &str| format!("{kind} '{}': {what} `{v}` is not understood", o.name);
    Ok(match kind {
        al_ir::ObjKind::Table => match prop(o, "TableType") {
            None => "Normal".into(),
            // Assumption `cds-table-object-subtype`: the value carries the mark ([`object_subtype_assumption`]).
            Some(v) if is_cds(v) => CDS_SUBTYPE.into(),
            Some(v) => member(TABLE_TYPES, v).ok_or_else(|| unknown("TableType", v))?.into(),
        },
        al_ir::ObjKind::Page => match prop(o, "PageType") {
            None => "Card".into(),
            Some(v) => member(PAGE_TYPES, v).ok_or_else(|| unknown("PageType", v))?.into(),
        },
        al_ir::ObjKind::Query => match prop(o, "QueryType") {
            None => "Normal".into(),
            Some(v) => member(QUERY_TYPES, v).ok_or_else(|| unknown("QueryType", v))?.into(),
        },
        // A codeunit's Normal subtype is the empty string, and so is Install, which the compiler
        // writes into the metadata as Normal (TestAllObjVirtualTable.al, the codeunit and install cases).
        al_ir::ObjKind::Codeunit => match prop(o, "Subtype") {
            None => String::new(),
            Some(v) => match member(CODEUNIT_SUBTYPES, v).ok_or_else(|| unknown("Subtype", v))? {
                "Normal" | "Install" => String::new(),
                other => other.into(),
            },
        },
        // The id of the object the extension extends, as a decimal string.
        al_ir::ObjKind::PageExtension
        | al_ir::ObjKind::TableExtension
        | al_ir::ObjKind::EnumExtension
        | al_ir::ObjKind::PermissionSetExtension
        | al_ir::ObjKind::ReportExtension => o.extends_id.map(|id| id.to_string()).unwrap_or_default(),
        _ => String::new(),
    })
}

/// Builds one `Entry` per object: its row, or a poisoned entry (key only) with the reason.
pub(super) fn entries(
    c: &Catalog,
    t: &TableDef,
    wanted: impl Fn(&ObjectHead) -> Option<Vec<(u32, Value)>>,
    build: impl Fn(&ObjectHead, &mut Row) -> Result<(), String>,
) -> Vec<Entry> {
    let mut out = Vec::new();
    let blank = Blank::new(t);
    for o in c.objects {
        let Some(key) = wanted(o) else { continue };
        let mut r = blank.row();
        for (id, v) in &key {
            set!(r, t, *id, v.clone());
        }
        match build(o, &mut r) {
            // Table Metadata alone rows a CDS table by kind: its TableType there rests on the same probe.
            Ok(()) => {
                let cds = t.name.eq_ignore_ascii_case("Table Metadata") && prop(o, "TableType").is_some_and(is_cds);
                out.push(long_name_marked(o, cds, Entry::ok(r)));
            }
            Err(why) => {
                let mut k = blank.row();
                for (id, v) in key {
                    set!(k, t, id, v);
                }
                out.push(Entry::poisoned(k, why));
            }
        }
    }
    out
}

/// A platform object (a system table): it has a package id, shared by all of them, and no runtime package id.
fn is_platform<O: ObjectInfo + ?Sized>(o: &O) -> bool {
    o.id().is_some_and(|id| id >= 2_000_000_000)
}

/// The package id AllObj reports for a platform object (ids from 2000000000).
fn platform_package() -> [u8; 16] {
    ids::package_id([0x70; 16])
}

/// The id of the app that declares `o`; blank for the platform app's own.
fn owner_of<O: ObjectInfo + ?Sized>(apps: &[al_ir::AppInfo], o: &O) -> [u8; 16] {
    let Some(app) = apps.get(o.app() as usize) else {
        return [0; 16];
    };
    if app.id.eq_ignore_ascii_case(al_sema_platform_app_id()) {
        return [0; 16];
    }
    al_builtins::ops::parse_guid(&app.id).unwrap_or([0; 16])
}

/// The package id AllObj reports for `o`: the owning app's, or the platform's own for a platform object.
fn package_of<O: ObjectInfo + ?Sized>(apps: &[al_ir::AppInfo], o: &O) -> [u8; 16] {
    if is_platform(o) {
        platform_package()
    } else {
        ids::package_id(owner_of(apps, o))
    }
}

/// "App Runtime Package ID": the package id for an object of the app under test, a different one for an object of a
/// dependency app (Base Application), and none for a platform object (corpus:"W6 AllObj Probe":
/// AllObj_PackageIds_ThisApp_BaseApp_Platform, BC 27.5 and 29.0).
fn runtime_package_id<O: ObjectInfo + ?Sized>(apps: &[al_ir::AppInfo], o: &O) -> [u8; 16] {
    if is_platform(o) {
        return [0; 16];
    }
    let dependency = apps.get(o.app() as usize).is_some_and(|a| a.dependency);
    ids::runtime_package_id(owner_of(apps, o), dependency)
}

/// The codeunits of Microsoft's Test Runner app that BC's test environment has (corpus:"LT BA TP Env"/BaTpEnv_InstalledFrameworkCodeunits).
const TEST_RUNNER_APP_CODEUNITS: std::ops::RangeInclusive<u32> = 130_450..=130_455;

/// A table declared `ObsoleteState = Moved`.
fn moved(o: &ObjectHead) -> bool {
    o.kind == al_ir::ObjKind::Table && al_ir::ObjectFacts::of_properties(&o.properties).moved
}

pub(super) fn all_obj_rows(p: &Providers, t: &TableDef) -> Vec<Entry> {
    let engine = p.engine();
    let c = Catalog::new(&engine);
    let mut out = entries(
        &c,
        t,
        |o| {
            let (Some(id), Some(ty)) = (o.id, object_type(o.kind)) else {
                return None;
            };
            // A table declared ObsoleteState = Moved is not in the runtime app and has no row
            // (corpus:"LT AW Moved Tests"/MovedTable_OwnApp_AllObj).
            if moved(o) {
                return None;
            }
            Some(vec![(1, option(t, 1, ty)), (3, Value::Integer(id as i32))])
        },
        |o, r| {
            fill(t, r, ALL_OBJ, |col| all_obj_value(c.apps, o, col));
            Ok(())
        },
    );
    // BC's test environment has the codeunits of Microsoft's Test Runner app, 130450-130455 (permissions/
    // corpus:"LT BA TP Env"/BaTpEnv_InstalledFrameworkCodeunits). Every run loads that app from source (ADR-013, "The test environment's
    // apps"), and its objects are rows like any other app's. A run that found no package for it (offline, no feed) has
    // no such codeunit: a read that may land on one of them is refused.
    for id in TEST_RUNNER_APP_CODEUNITS {
        let present = c
            .objects
            .iter()
            .any(|o| o.id == Some(id) && object_type(o.kind) == Some(5));
        if !present {
            let mut k = Blank::new(t).row();
            set!(k, t, 1, option(t, 1, 5));
            set!(k, t, 3, Value::Integer(id as i32));
            out.push(Entry::poisoned(
                k,
                format!(
                    "AllObj row of codeunit {id}: BC's test environment has the Test Runner app's codeunits 130450-130455, and this run found no package of Microsoft's Test Runner app"
                ),
            ));
        }
    }
    // Every table has a TableData row (ordinal 0) next to its Table row, with the Table row's name, namespace, package id and
    // runtime package id: a table of the app under test, a temporary one, a dependency's (Base Application's Customer and
    // Contact) and the platform's (Company, the virtual Integer and AllObj) (metadata/session-system/AllObjNamespace.al:
    // 143-218 PW_AllObj_*, :220-262 UG_AllObj_TableDataRow_OfContact_AllColumns). A table declared Moved has no Table row, and
    // so none here.
    for o in c.objects {
        if let (Some(id), al_ir::ObjKind::Table) = (o.id, o.kind)
            && !moved(o)
        {
            let mut k = Blank::new(t).row();
            set!(k, t, 1, option(t, 1, 0));
            set!(k, t, 3, Value::Integer(id as i32));
            fill(t, &mut k, ALL_OBJ, |col| all_obj_value(c.apps, o, col));
            out.push(long_name_marked(o, false, Entry::ok(k)));
        }
    }
    out
}

pub(super) fn all_obj_with_caption_rows(p: &Providers, t: &TableDef) -> Vec<Entry> {
    let engine = p.engine();
    let c = Catalog::new(&engine);
    let key = |o: &ObjectHead, ty: i32| Some(vec![(1, option(t, 1, ty)), (3, Value::Integer(o.id? as i32))]);
    let mut out = entries(&c, t, |o| key(o, object_type(o.kind)?), |o, r| caption_row(&c, t, o, r));
    // Every table has a TableData row next to its Table row, with its name, caption and subtype (metadata/session-system/
    // corpus:"LT P163 AllObj Namespace"/PwTableData, corpus:"LT P163 AllObj Namespace"/PW_AllObj_RowsOfTheNamespace, corpus:"LT P163 AllObj Namespace"/PW_AllObj_TableDataRowPerTableKind; al-runner issue 6643). Its App Package ID,
    // App Runtime Package ID, App ID and AL Namespace are the Table row's and AllObj's TableData row's
    // (corpus:"LT P163 AllObj Namespace"/Y79_AllObjWithCaption_TableDataRow_AppColumns). A table declared Moved has none.
    let tables = |o: &ObjectHead| {
        (o.kind == al_ir::ObjKind::Table && !moved(o))
            .then(|| key(o, 0))
            .flatten()
    };
    out.extend(entries(&c, t, tables, |o, r| caption_row(&c, t, o, r)));
    // A scan that filters or orders on the column reads it in every row; one that does not, counts the row only.
    let marked = |e: Entry| match object_subtype_assumption(&engine, t, &e.row) {
        Some(a) => e.assuming_only_in(a, columns(t, &[OBJECT_SUBTYPE])),
        None => e,
    };
    out.into_iter().map(marked).collect()
}

/// What Object Subtype holds for a table with `TableType = CDS` (assumption `cds-table-object-subtype`).
pub(super) const CDS_SUBTYPE: &str = "CRM";

fn is_cds(table_type: &str) -> bool {
    member(&["CDS"], table_type).is_some()
}

/// A table's name as the columns of declared length 30 hold it: AllObj and AllObjWithCaption "Object Name", Field and Key
/// TableName (assumption `cds-long-table-name`: corpus-pr3121:"Test Cds Long Table Names"/AllObjObjectNameIsCutTo30,
/// corpus-pr3121:"Test Cds Long Table Names"/FieldAndKeyTableNameAreCutTo30). "Table Metadata" Name is not cut.
pub(super) fn cut_object_name(name: &str) -> Value {
    Value::Text(truncate(name, OBJECT_NAME_LENGTH).into())
}

const OBJECT_NAME_LENGTH: usize = 30;

/// A table whose name is longer than 30 characters: only a CDS table compiles with one (AL0305).
fn has_long_table_name(o: &ObjectHead) -> bool {
    o.kind == al_ir::ObjKind::Table && o.name.chars().count() > OBJECT_NAME_LENGTH
}

/// `e`, a platform table row of object `o`, flagged when read if it holds a long CDS table name, cut or whole, or is the
/// Table Metadata row of a CDS table (`cds`).
pub(super) fn long_name_marked(o: &ObjectHead, cds: bool, e: Entry) -> Entry {
    let long = has_long_table_name(o) && prop(o, "TableType").is_some_and(is_cds);
    match long || cds {
        true => e.assuming(Assumption::CdsLongTableName),
        false => e,
    }
}

/// [`long_name_marked`] over the rows of object `o` that `rows` holds from index `from` on (the Field and Key rows).
pub(super) fn long_names_marked(o: &ObjectHead, rows: &mut Vec<Entry>, from: usize) {
    if has_long_table_name(o) {
        let own = rows.split_off(from);
        rows.extend(own.into_iter().map(|e| long_name_marked(o, false, e)));
    }
}

/// The assumption Object Subtype of `row`, a row of the database table AllObjWithCaption (`t`), rests on, if any. Told by
/// its key: the Table or the TableData row of a table with `TableType = CDS`. A buffer or a temporary row carries its own
/// mark (`assumed_value.rs`).
pub(super) fn object_subtype_assumption(engine: &Engine, t: &TableDef, row: &[Value]) -> Option<Assumption> {
    let (Some(Value::Text(subtype)), Some(Value::Integer(id))) = (cell(t, row, OBJECT_SUBTYPE), cell(t, row, 3)) else {
        return None;
    };
    // Of the objects with a subtype only a table has `CRM`: the text tells the row's Object Type too.
    if &**subtype != CDS_SUBTYPE {
        return None;
    }
    let c = Catalog::new(engine);
    let table = c.table_by_id(u32::try_from(*id).ok()?)?;
    prop(table, "TableType")
        .is_some_and(is_cds)
        .then_some(Assumption::CdsTableObjectSubtype)
}

const ALL_OBJ: u32 = 2_000_000_038;
pub(crate) const ALL_OBJ_WITH_CAPTION: u32 = 2_000_000_058;
/// Object Subtype of AllObjWithCaption.
pub(super) const OBJECT_SUBTYPE: u32 = 30;
/// Name of both tables, a column BC 29 added.
const NAME: u32 = 5;
/// Object Type and Object ID: the key of both tables.
const OBJECT_KEY: [u32; 2] = [1, 3];

/// The columns the runtime serves of `table` after the key (`al_builtins::platform::PINNED_COLUMNS`, their one list).
fn served(table: u32) -> impl Iterator<Item = u32> {
    al_builtins::platform::PINNED_COLUMNS
        .iter()
        .filter(move |(t, _)| *t == table)
        .flat_map(|(_, columns)| columns.iter().copied())
        .filter(|c| !OBJECT_KEY.contains(c))
}

/// Writes each served column of `table` into `r`.
fn fill(t: &TableDef, r: &mut Row, table: u32, value: impl Fn(u32) -> Option<Value>) {
    let has_name = t.fields.iter().any(|f| f.id == NAME);
    for col in served(table).filter(|c| has_name || *c != NAME) {
        if let Some(v) = value(col) {
            set!(r, t, col, v);
        }
    }
}

/// "Name" of object `o`: its name when `o` is of a `measured` kind, else not known, so a read of it is refused. Its length
/// (Text[100]) differs from Object Name's (Text[30]), so a kind whose names can pass 30 characters needs its own measurement.
/// No corpus test reads it for an object declared `ObsoleteState = Removed` or `Moved` ([`gives_way`]), or pins that a Removed one
/// has a row at all.
fn name_value(o: &ObjectHead, measured: &[al_ir::ObjKind]) -> Value {
    let stub = gives_way(o);
    if has_long_table_name(o) {
        let why = "the value of field 'Name' of the AllObj tables is not known for a table whose name is longer than 30 \
                   characters: no corpus test pins it";
        return Value::Unknown(why.into());
    }
    if measured.contains(&o.kind) && !stub {
        return Value::Text(o.name.clone().into());
    }
    let why = format!(
        "the value of field 'Name' of the AllObj tables is not known for rows of type {}{}: no corpus test pins it",
        o.kind,
        if stub {
            " with ObsoleteState = Removed or Moved"
        } else {
            ""
        }
    );
    Value::Unknown(why.into())
}

/// The kinds whose AllObj "Name" is measured: the Table and the TableData row of an app's table, of one in a namespace, of
/// Base Application's and of the platform's (corpus:"LT AllObj Install Columns"/AllObjColumns_Session_A, corpus:"LT AllObj Install Columns"/AllObjColumns_Session_Bns, corpus:"LT AllObj Install Columns"/AllObjColumns_Session_Contact, corpus:"LT AllObj Install Columns"/AllObjColumns_Session_AllObj; the TableData row in install
/// code against the test session's: corpus:"LT AllObj Install Columns"/AllObjColumns_A_db_AllObj).
const ALL_OBJ_NAMES: &[al_ir::ObjKind] = &[al_ir::ObjKind::Table];

/// The kinds whose AllObjWithCaption "Name" is measured: a table's as in AllObj, and those Metadata Permission's lookup
/// FlowField "AL Object Name" reads there from BC 29 on (corpus:"LT Y59 Metadata Perm Names"/Y59_OtherColumns_Values).
const CAPTION_NAMES: &[al_ir::ObjKind] = &[
    al_ir::ObjKind::Table,
    al_ir::ObjKind::Report,
    al_ir::ObjKind::Codeunit,
    al_ir::ObjKind::XmlPort,
    al_ir::ObjKind::Page,
    al_ir::ObjKind::Query,
];

/// What AllObj holds in column `col` for object `o`.
fn all_obj_value(apps: &[al_ir::AppInfo], o: &ObjectHead, col: u32) -> Option<Value> {
    Some(match col {
        4 => cut_object_name(&o.name),
        NAME => name_value(o, ALL_OBJ_NAMES),
        60 => Value::Guid(package_of(apps, o)),
        61 => Value::Guid(runtime_package_id(apps, o)),
        62 => Value::Text(namespace(o).into()),
        _ => return None,
    })
}

/// What AllObjWithCaption holds in column `col` for object `o`.
fn caption_column(apps: &[al_ir::AppInfo], o: &ObjectHead, col: u32) -> Option<Value> {
    Some(match col {
        NAME => name_value(o, CAPTION_NAMES),
        20 => caption_value(o, 249),
        // A subtype the runtime has no text for leaves only that column unknown: the other
        // columns still answer a filter or a count (corpus:"LT CM Install"/CountOwnObjects).
        OBJECT_SUBTYPE => match subtype_text(o) {
            Ok(s) => Value::Text(s.into()),
            Err(why) => Value::Unknown(format!("AllObjWithCaption: {why}").into()),
        },
        62 => Value::Guid(if carries_app_id(o.kind) {
            owner_of(apps, o)
        } else {
            [0; 16]
        }),
        63 => Value::Text(namespace(o).into()),
        _ => return all_obj_value(apps, o, col),
    })
}

/// The columns of the AllObjWithCaption row of object `o` after its key.
fn caption_row(c: &Catalog, t: &TableDef, o: &ObjectHead, r: &mut Row) -> Result<(), String> {
    fill(t, r, ALL_OBJ_WITH_CAPTION, |col| caption_column(c.apps, o, col));
    Ok(())
}

/// What the rows of object `o` in AllObj and in AllObjWithCaption hold, one text per table, `None` for an object
/// without rows. Two compiles whose texts are equal serve the same rows for it (`--affected`, ADR-050 decision 4).
pub fn listed_facts(apps: &[al_ir::AppInfo], o: &ObjectHead) -> Option<(String, String)> {
    if object_type(o.kind).is_none() || o.id.is_none() || moved(o) {
        return None;
    }
    let text = |table: u32, value: &dyn Fn(u32) -> Option<Value>| {
        served(table)
            .map(|col| format!("{col}={:?};", value(col)))
            .collect::<String>()
    };
    Some((
        text(ALL_OBJ, &|col| all_obj_value(apps, o, col)),
        text(ALL_OBJ_WITH_CAPTION, &|col| caption_column(apps, o, col)),
    ))
}

// ---- Application Object Metadata -------------------------------------------------------------------

/// One row per object, keyed as AllObj names it (Runtime Package ID, Object Type, Object ID) and Emit Version 0: Microsoft's
/// ODataUtility.GetTenantWebServiceMetadata finds a query's row with `Get(AllObj."App Runtime Package ID", type, id)`, the
/// missing Emit Version taking its blank value (corpus:"LT QX DotNet Demo Shapes"/QX_QueryMetadataReader_TenantWebServiceColumns,
/// corpus:"LT RE Query Metadata Shapes"/RE_QueryMetadataReader_FlowFieldNestedCount: the reader it builds is not null). Only a query's Metadata is pinned, and
/// only as the input of QueryMetadataReader.FromStream: the Blob holds the query's id under the mark
/// `stream::QUERY_METADATA`, which refuses any other look. The other columns are unknown (`mark_unpinned`), and the row of
/// any other object type is refused: nothing pins what it holds.
pub(super) fn application_object_metadata_rows(p: &Providers, t: &TableDef) -> Vec<Entry> {
    let engine = p.engine();
    let c = Catalog::new(&engine);
    entries(
        &c,
        t,
        |o| {
            let (Some(id), Some(ty)) = (o.id, object_type(o.kind)) else {
                return None;
            };
            // Profiles are not a member of this table's Object Type; a moved table has no AllObj row either.
            if ty == 18 || moved(o) {
                return None;
            }
            Some(vec![
                (1, Value::Guid(runtime_package_id(c.apps, o))),
                (3, option(t, 3, ty)),
                (4, Value::Integer(id as i32)),
            ])
        },
        |o, r| {
            if o.kind != al_ir::ObjKind::Query {
                return Err(format!(
                    "the Application Object Metadata row of {} '{}' (only a query's Metadata is pinned)",
                    o.kind, o.name
                ));
            }
            let blob = al_builtins::stream::new_blob();
            al_builtins::stream::write_bytes(&blob, &o.id.unwrap_or(0).to_le_bytes());
            blob.borrow_mut().put_mark(al_builtins::stream::QUERY_METADATA.into());
            set!(r, t, 6, Value::Blob(blob));
            Ok(())
        },
    )
}

// ---- CodeUnit Metadata ----------------------------------------------------------------------------

const CODEUNIT_METADATA: u32 = 2_000_000_137;
const TABLE_METADATA: u32 = 2_000_000_136;

/// The row of `o` in the metadata table of its kind: CodeUnit Metadata or Table Metadata.
type MetadataRow = fn(&Catalog, &TableDef, &ObjectHead, &mut Row) -> Result<(), String>;

/// The metadata table that holds one row per object of `kind`, and what fills the row after its key (the object id).
fn metadata_table(kind: al_ir::ObjKind) -> Option<(u32, MetadataRow)> {
    match kind {
        al_ir::ObjKind::Codeunit => Some((CODEUNIT_METADATA, codeunit_metadata_row)),
        al_ir::ObjKind::Table => Some((TABLE_METADATA, table_metadata_row)),
        _ => None,
    }
}

/// The rows of metadata table `t` (id `table`): one per object of its kind that has an id.
fn metadata_rows(p: &Providers, t: &TableDef, table: u32) -> Vec<Entry> {
    let engine = p.engine();
    let c = Catalog::new(&engine);
    entries(
        &c,
        t,
        |o| match (o.id, metadata_table(o.kind)) {
            (Some(id), Some((of, _))) if of == table => Some(vec![(1, Value::Integer(id as i32))]),
            _ => None,
        },
        |o, r| metadata_table(o.kind).expect("wanted").1(&c, t, o, r),
    )
}

/// What the row of object `oi` in CodeUnit Metadata (a codeunit) or in Table Metadata (a table) holds, or why the row
/// is refused; `None` for an object without such a row. Two compiles whose texts are equal serve the same row for it,
/// as long as the objects its properties name kept their ids (`--affected`, ADR-050 decision 4;
/// `al_builtins::platform::ROW_KINDS` lists those kinds).
pub fn metadata_fact(engine: &Engine, oi: usize) -> Option<String> {
    let c = Catalog::new(engine);
    let o = c.objects.get(oi)?;
    let (table, fill) = metadata_table(o.kind)?;
    o.id?;
    let at = c
        .objects
        .iter()
        .position(|h| h.kind == al_ir::ObjKind::Table && h.id == Some(table))?;
    let t = engine.tables.get(at)?.as_ref()?;
    let mut r = Blank::new(t).row();
    Some(match fill(&c, t, o, &mut r) {
        Ok(()) => format!("{r:?}"),
        Err(why) => why,
    })
}

pub(super) fn codeunit_metadata_rows(p: &Providers, t: &TableDef) -> Vec<Entry> {
    metadata_rows(p, t, CODEUNIT_METADATA)
}

fn codeunit_metadata_row(c: &Catalog, t: &TableDef, o: &ObjectHead, r: &mut Row) -> Result<(), String> {
    let subtype = match prop(o, "Subtype") {
        None => "Normal",
        Some(v) => member(CODEUNIT_SUBTYPES, v)
            .ok_or_else(|| format!("codeunit '{}': Subtype `{v}` is not understood", o.name))?,
    };
    // Install does not reach the metadata: the compiler writes Normal (corpus:"Test Codeunit Metadata Virt T",
    // `InstallCodeunit_ReportsSubtypeNormal`, `QuotedSubtypeInstall_ReportsSubtypeNormal`).
    let ordinal = match subtype {
        "Test" => 1,
        "TestRunner" => 2,
        "Upgrade" => 3,
        _ => 0,
    };
    set!(r, t, 2, Value::Text(o.name.clone().into()));
    set!(r, t, 3, Value::Integer(table_no(c, o)? as i32));
    set!(r, t, 4, Value::Boolean(prop(o, "SingleInstance").is_some_and(truthy)));
    set!(r, t, 5, option(t, 5, ordinal));
    set!(r, t, 6, Value::Guid(c.owner(o)));
    set!(
        r,
        t,
        7,
        Value::Text(truncate(&ident(prop(o, "InherentPermissions").unwrap_or("")), 5).into())
    );
    set!(
        r,
        t,
        8,
        Value::Text(truncate(&ident(prop(o, "InherentEntitlements").unwrap_or("")), 5).into())
    );
    // TestType and RequiredTestIsolation read the declared member; a test codeunit without them reads
    // UnitTest and None (corpus:"LT X Object Props Tests"/TestCodeunits_TestTypeAndRequiredTestIsolation_InMetadata, corpus:"LT X Object Props Tests"/TestCodeunits_TestTypeAndRequiredTestIsolation_InMetadata2, corpus:"LT X Object Props Tests"/TestCodeunits_TestTypeAndRequiredTestIsolation_InMetadata3), any other
    // codeunit None and None (corpus:"Test Codeunit Metadata Virt T"/Record_CodeunitMetadata_Get_TestCodeunit_ReportsTestTypeUnitTest, corpus:"Test Codeunit Metadata Virt T"/Record_CodeunitMetadata_Get_RequiredTestIsolation_ReportsNoneForEveryCodeunit). A non-test
    // codeunit that declares either is not pinned: refused.
    let declared = |name: &str, members: &[&str]| -> Result<Option<i32>, String> {
        match prop(o, name) {
            None => Ok(None),
            Some(_) if subtype != "Test" => Err(format!(
                "codeunit '{}': {name} on a codeunit that is not Subtype = Test is not pinned",
                o.name
            )),
            Some(v) => members
                .iter()
                .position(|m| m.eq_ignore_ascii_case(&ident(v)))
                .map(|i| Some(i as i32))
                .ok_or_else(|| format!("codeunit '{}': {name} `{v}` is not understood", o.name)),
        }
    };
    let test_type = declared("TestType", TEST_TYPES)?.unwrap_or(i32::from(subtype == "Test"));
    set!(r, t, 9, option(t, 9, test_type));
    let isolation = declared("RequiredTestIsolation", TEST_ISOLATIONS)?.unwrap_or(0);
    set!(r, t, 10, option(t, 10, isolation));
    set!(r, t, 11, Value::Text(namespace(o).into()));
    Ok(())
}

/// The id of the table a codeunit's `TableNo` names; 0 for none.
fn table_no(c: &Catalog, o: &ObjectHead) -> Result<u32, String> {
    // A compiled codeunit has `Rec`: a global of the table's record type.
    if let Some(t) = o.rec_table {
        return Ok(c.objects[t as usize].id.unwrap_or(0));
    }
    match prop(o, "TableNo") {
        None => Ok(0),
        Some(v) => c
            .id_of(al_ir::ObjKind::Table, v)
            .map_err(|why| format!("codeunit '{}': TableNo {why}", o.name)),
    }
}

// ---- Table Metadata -------------------------------------------------------------------------------

const DATA_CLASSIFICATIONS: &[&str] = &[
    "CustomerContent",
    "ToBeClassified",
    "EndUserIdentifiableInformation",
    "AccountData",
    "EndUserPseudonymousIdentifiers",
    "OrganizationIdentifiableInformation",
    "SystemMetadata",
];
const OBSOLETE_STATES: &[&str] = &["No", "Pending", "Removed"];
const COMPRESSION_TYPES: &[&str] = &["Unspecified", "None", "Row", "Page"];
const SCOPES: &[&str] = &["Cloud", "OnPrem"];
const ACCESS: &[&str] = &["Public", "Internal"];

fn ordinal_of(members: &[&str], text: &str) -> Option<i32> {
    members
        .iter()
        .position(|m| m.eq_ignore_ascii_case(&ident(text)))
        .map(|i| i as i32)
}

/// The ids of the fields a table's `DataCaptionFields` names, comma-joined (empty without the property).
fn data_caption_field_ids(o: &ObjectHead) -> Result<String, String> {
    let Some(v) = prop(o, "DataCaptionFields") else {
        return Ok(String::new());
    };
    let fields = o
        .table
        .as_ref()
        .map(|t| &t.fields)
        .ok_or_else(|| format!("table '{}' has no fields", o.name))?;
    let mut ids = Vec::new();
    for name in v.split(',') {
        let name = ident(name);
        let f = fields
            .iter()
            .find(|f| f.name.eq_ignore_ascii_case(&name))
            .ok_or_else(|| format!("table '{}': DataCaptionFields names `{name}`, not a field", o.name))?;
        ids.push(f.id.to_string());
    }
    Ok(ids.join(","))
}

pub(super) fn table_metadata_rows(p: &Providers, t: &TableDef) -> Vec<Entry> {
    metadata_rows(p, t, TABLE_METADATA)
}

fn table_metadata_row(c: &Catalog, t: &TableDef, o: &ObjectHead, r: &mut Row) -> Result<(), String> {
    let bad = |name: &str, v: &str| format!("table '{}': {name} `{v}` is not understood", o.name);
    let opt = |name: &str, members: &[&str], default: i32| -> Result<i32, String> {
        match prop(o, name) {
            None => Ok(default),
            Some(v) => ordinal_of(members, v).ok_or_else(|| bad(name, v)),
        }
    };
    let page = |name: &str| -> Result<i32, String> {
        match prop(o, name) {
            None => Ok(0),
            Some(v) => c
                .id_of(al_ir::ObjKind::Page, v)
                .map(|i| i as i32)
                .map_err(|why| format!("table '{}': {name} {why}", o.name)),
        }
    };
    set!(r, t, 2, Value::Text(o.name.clone().into()));
    // Caption is a Text[80] field that holds a 120-character caption whole (corpus:"LT CY Long Caption Probe":
    // 47-56); a longer one is not pinned.
    set!(
        r,
        t,
        3,
        if caption(o).chars().count() > 120 {
            Value::Unknown(
                format!(
                    "Table Metadata.Caption of table '{}', longer than 120 characters (not pinned)",
                    o.name
                )
                .into(),
            )
        } else {
            caption_value(o, 120)
        }
    );
    // A CDS table: TableType reads CRM, and only the columns the probe reads are served (assumption
    // `cds-long-table-name`: corpus-pr3121:"Test Cds Long Table Names"/TableMetadataNameAndCaptionAreNotCut).
    if prop(o, "TableType").is_some_and(is_cds) {
        set!(
            r,
            t,
            11,
            option(t, 11, ordinal_of(TABLE_TYPES, CDS_SUBTYPE).unwrap_or_default())
        );
        super::unknown_unmeasured(t, r, &[1, 2, 3, 11], &format!("the CDS table '{}'", o.name));
        return Ok(());
    }
    // DataPerCompany defaults to true (corpus:"Test Table Metadata Virt Tbl", `DeclaredTable_ReturnsMatchingRow`).
    set!(r, t, 4, Value::Boolean(prop(o, "DataPerCompany").is_none_or(truthy)));
    set!(r, t, 5, Value::Integer(page("LookupPageId")?));
    set!(r, t, 6, Value::Integer(page("DrillDownPageId")?));
    // DataCaptionFields: the ids of the fields it names, comma-joined; a table extension's counts (link merges it,
    // corpus:"LT X Table Props Tests"/TableProperties_Metadata_LookupDrillDownDataCaption `1,4`).
    set!(r, t, 7, Value::Text(data_caption_field_ids(o)?.into()));
    // LinkedObject (corpus:"LT X Table Props Tests"/TableProperties_Metadata_LookupDrillDownDataCaption: `Yes` on a table that declares it, `No` without).
    set!(r, t, 9, Value::Boolean(prop(o, "LinkedObject").is_some_and(truthy)));
    // PasteIsValid defaults to true in AL; no corpus test reads it.
    set!(r, t, 8, Value::Boolean(prop(o, "PasteIsValid").is_none_or(truthy)));
    set!(r, t, 11, option(t, 11, opt("TableType", TABLE_TYPES, 0)?));
    set!(
        r,
        t,
        12,
        Value::Text(truncate(&prop(o, "ExternalName").and_then(string_lit).unwrap_or_default(), 248).into())
    );
    set!(r, t, 13, option(t, 13, opt("ObsoleteState", OBSOLETE_STATES, 0)?));
    set!(
        r,
        t,
        14,
        Value::Text(truncate(&prop(o, "ObsoleteReason").and_then(string_lit).unwrap_or_default(), 248).into())
    );
    // No DataClassification reads CustomerContent (same file, `TableDeclaringNoDataClassification_ReportsTheDefault`).
    set!(
        r,
        t,
        15,
        option(t, 15, opt("DataClassification", DATA_CLASSIFICATIONS, 0)?)
    );
    set!(r, t, 16, Value::Boolean(prop(o, "ReplicateData").is_none_or(truthy)));
    set!(r, t, 17, option(t, 17, opt("CompressionType", COMPRESSION_TYPES, 0)?));
    set!(r, t, 18, Value::Guid(c.owner(o)));
    // InherentPermissions: `X` as declared, blank when not (corpus:"W6 Permission Columns"
    // Y17_TableMetadata_InherentPermissions, corpus master 97c29f86); another value is not pinned.
    set!(
        r,
        t,
        19,
        match ident(prop(o, "InherentPermissions").unwrap_or("")) {
            v if v.is_empty() || v == "X" => Value::Text(v.into()),
            v => super::unknown(
                t,
                19,
                &format!("table '{}', which declares InherentPermissions = {v}", o.name),
            ),
        }
    );
    set!(
        r,
        t,
        20,
        Value::Text(truncate(&ident(prop(o, "InherentEntitlements").unwrap_or("")), 5).into())
    );
    set!(r, t, 21, option(t, 21, opt("Scope", SCOPES, 0)?));
    set!(r, t, 22, option(t, 22, opt("Access", ACCESS, 0)?));
    set!(r, t, 23, Value::Text(namespace(o).into()));
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_platform_app_id_is_al_semas() {
        assert_eq!(al_sema_platform_app_id(), al_sema::workspace::PLATFORM_APP_ID);
    }

    /// `--affected` compares `listed_facts` (ADR-050 decision 4): each column the runtime serves of AllObj and
    /// AllObjWithCaption has a value there, so a column added to `PINNED_COLUMNS` cannot be forgotten.
    #[test]
    fn every_served_column_of_all_obj_has_a_fact() {
        let apps = [al_ir::AppInfo::default()];
        for kind in [
            al_ir::ObjKind::Table,
            al_ir::ObjKind::Codeunit,
            al_ir::ObjKind::TableExtension,
        ] {
            let o = ObjectHead {
                kind,
                id: Some(50000),
                name: "X".into(),
                ..Default::default()
            };
            for col in served(ALL_OBJ) {
                assert!(all_obj_value(&apps, &o, col).is_some(), "AllObj column {col}");
            }
            for col in served(ALL_OBJ_WITH_CAPTION) {
                assert!(
                    caption_column(&apps, &o, col).is_some(),
                    "AllObjWithCaption column {col}"
                );
            }
            let (all_obj, with_caption) = listed_facts(&apps, &o).expect("a listed object");
            assert_eq!(all_obj.matches(';').count(), served(ALL_OBJ).count());
            assert_eq!(with_caption.matches(';').count(), served(ALL_OBJ_WITH_CAPTION).count());
            assert!(!all_obj.contains("None"), "{all_obj}");
        }
        assert!(served(ALL_OBJ).count() > 0 && served(ALL_OBJ_WITH_CAPTION).count() > 0);
    }

    /// "Name" (5) is known only for the object types a corpus test reads it for; every other type keeps its other columns.
    #[test]
    fn the_name_of_an_unmeasured_object_type_is_unknown() {
        let apps = [al_ir::AppInfo::default()];
        for kind in al_ir::ObjKind::ALL {
            let o = ObjectHead {
                kind,
                id: Some(50000),
                name: "X".into(),
                ..Default::default()
            };
            for (value, measured) in [
                (all_obj_value(&apps, &o, NAME), ALL_OBJ_NAMES),
                (caption_column(&apps, &o, NAME), CAPTION_NAMES),
            ] {
                match value {
                    Some(Value::Text(name)) => assert!(measured.contains(&kind) && &*name == "X", "{kind}"),
                    Some(Value::Unknown(why)) => {
                        assert!(!measured.contains(&kind) && why.contains("'Name'"), "{kind}: {why}");
                    }
                    other => panic!("{kind}: {other:?}"),
                }
            }
            assert!(matches!(all_obj_value(&apps, &o, 4), Some(Value::Text(_))), "{kind}");
        }
        let removed = ObjectHead {
            kind: al_ir::ObjKind::Table,
            name: "X".into(),
            properties: vec![("ObsoleteState".into(), "Removed".into())],
            ..Default::default()
        };
        assert!(matches!(all_obj_value(&apps, &removed, NAME), Some(Value::Unknown(_))));
    }

    /// Two catalogs of one engine share one set of lookups: a page with guarded controls asks for a guard's object
    /// id once per control, and building the lookups walks every object of the program.
    #[test]
    fn catalogs_of_one_engine_share_their_lookups() {
        let engine = crate::Engine::new(al_ir::Program::default(), Vec::new());
        let (a, b) = (Catalog::new(&engine), Catalog::new(&engine));
        assert!(std::ptr::eq(a.maps(), b.maps()));
        let sibling = engine.sibling();
        assert!(std::ptr::eq(a.maps(), Catalog::new(&sibling).maps()));
    }
}
