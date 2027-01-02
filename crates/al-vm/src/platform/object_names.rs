//! Names longer than 30 characters in the platform tables, and what rests on assumption `long-object-name`.
//!
//! "Object Name" (Text[30]) and Field and Key TableName hold the first 30 characters. "Object Caption" of an enum, an enum
//! extension and a permission set extension is cut the same way up to the 28 series and is the whole name from the 29 series
//! on ([`full_captions`]); a CDS table keeps its whole caption. Table Metadata rows
//! a CDS table with its full name and caption and TableType CRM.
//!
//! Which reads mark the assumption:
//! - A CDS table with a long name (main does not compile one) and the Table Metadata row of any CDS table: every read
//!   of the row, and a filter or an order on an assumed column ([`marked`]).
//! - An enum, enum extension or permission set extension with a long name: only a read of the cut name or of the caption
//!   ([`value_mark`]), and a filter or an order on one of them ([`marked`]). A count or a read of another column does not.
//!
//! A filter or an order on a name or caption marks only when the cut and the uncut value answer it differently
//! ([`tells_apart`]). The other columns of a CDS table's Table Metadata row have no second value and mark when read.

use super::mat::Entry;
use super::objects::{ALL_OBJ, ALL_OBJ_WITH_CAPTION, Catalog, caption_value, is_cds, object_type, prop, truncate};
use crate::Engine;
use crate::platform::{cell, column, columns};
use al_builtins::assumptions::{Assumption, inherited_in};
use al_builtins::filter::{FieldFilter, OR_GROUP, key_cmp};
use al_builtins::record_fields::ValueMark;
use al_builtins::value::Value;
use al_data::{Row, TableDef};
use al_ir::{ObjKind, ObjectHead};
use std::borrow::Cow;

const LENGTH: usize = 30;
const OBJECT_NAME: u32 = 4;
const OBJECT_CAPTION: u32 = 20;

/// A name as a column of declared length 30 holds it (corpus-pr3121:"Test Cds Long Table Names"/AllObjObjectNameIsCutTo30,
/// corpus-pr3121:"Test Cds Long Table Names"/FieldAndKeyTableNameAreCutTo30).
pub(super) fn cut(name: &str) -> Value {
    Value::Text(truncate(name, LENGTH).into())
}

fn is_long(o: &ObjectHead) -> bool {
    o.name.chars().count() > LENGTH
}

/// The object kinds whose "Object Caption" comes from a long name: cut like the name up to the 28 series, whole from the 29
/// series on ([`full_captions`]).
const CUT_CAPTION_KINDS: [ObjKind; 3] = [ObjKind::Enum, ObjKind::EnumExtension, ObjKind::PermissionSetExtension];

/// An enum, enum extension or permission set extension whose name is longer than 30 characters: BC cuts its name
/// (corpus-pr3121:"Test Long Object Names"/AllObjNameAndCaptionAreCutTo30), and its caption only as [`CUT_CAPTION_KINDS`]
/// says. The app that declares the object does not matter (assumption `long-object-name`).
fn cuts_caption(o: &ObjectHead) -> bool {
    CUT_CAPTION_KINDS.contains(&o.kind) && is_long(o)
}

/// A CDS table whose name is longer than 30 characters: the only table that compiles with one (AL0305).
pub(super) fn long_cds_table(o: &ObjectHead) -> bool {
    o.kind == al_ir::ObjKind::Table && is_long(o) && prop(o, "TableType").is_some_and(is_cds)
}

/// Whether "Object Caption" of the kinds of [`CUT_CAPTION_KINDS`] holds the whole name on the version of `engine`
/// (corpus-pr3162:"Test Long Object Names"/TwoEnumsWithTheSameFirst30CharactersAreTwoEqualNames).
pub(super) fn full_captions(engine: &Engine) -> bool {
    let target = engine.target.as_ref();
    inherited_in(target, al_version::long_object_caption_is_whole(target))
}

/// "Object Caption" of `o`, `full` as [`full_captions`] says. No non-ASCII name is measured, so such a name stays cut.
pub(super) fn object_caption(o: &ObjectHead, full: bool) -> Value {
    match (cuts_caption(o), full && o.name.is_ascii()) {
        (true, true) => Value::Text(o.name.clone().into()),
        (true, false) => cut(&o.name),
        (false, _) => caption_value(o, 249),
    }
}

/// The columns of platform table `t` whose value rests on the assumption.
fn assumed_columns(t: &TableDef) -> Vec<usize> {
    let ids: &[u32] = match &*t.name {
        "AllObj" => &[OBJECT_NAME],
        "AllObjWithCaption" => &[OBJECT_NAME, OBJECT_CAPTION],
        // Name, Caption and TableType.
        "Table Metadata" => &[2, 3, 11],
        "Field" | "Key" => {
            let name = t.fields.iter().position(|f| f.name.eq_ignore_ascii_case("TableName"));
            return name.into_iter().collect();
        }
        _ => &[],
    };
    columns(t, ids)
}

/// `e`, a row of platform table `t` for object `o`, with the marks of the module header.
pub(super) fn marked(t: &TableDef, o: &ObjectHead, e: Entry) -> Entry {
    let cds_metadata = &*t.name == "Table Metadata" && prop(o, "TableType").is_some_and(is_cds);
    let whole_row = cds_metadata || long_cds_table(o);
    if !whole_row && !cuts_caption(o) {
        return e;
    }
    let cols = assumed_columns(t);
    if cols.is_empty() {
        return e;
    }
    let uncut = uncut_values(t, o, &cols, &e.row);
    let e = e.with_uncut(uncut);
    match whole_row {
        true => e.assuming_in(Assumption::LongObjectName, cols),
        false => e.and_in(Assumption::LongObjectName, cols),
    }
}

/// The other values of the name and caption columns `cols` of object `o`'s row `row`: the uncut one of a cut value, and
/// the cut one of a caption that [`full_captions`] keeps whole. Table Metadata cuts neither, so its row has none.
fn uncut_values(t: &TableDef, o: &ObjectHead, cols: &[usize], row: &Row) -> Vec<(usize, Value)> {
    if &*t.name == "Table Metadata" {
        return Vec::new();
    }
    let caption = column(t, OBJECT_CAPTION).filter(|_| &*t.name == "AllObjWithCaption");
    let whole = |c: usize| matches!(&row[c], Value::Text(s) if s.chars().count() > LENGTH);
    cols.iter()
        .map(|&c| match Some(c) == caption {
            true if cuts_caption(o) && whole(c) => (c, cut(&o.name)),
            true => (c, caption_value(o, 249)),
            false => (c, Value::Text(o.name.clone().into())),
        })
        .collect()
}

/// Whether a scan with `filters`, in the order of the columns `order`, answers differently on the cut and the uncut row
/// of each pair: a filter lets one of them in and not the other, or the rows it lets in come in another order.
pub(super) fn tells_apart<'a>(
    t: &TableDef,
    pairs: impl Iterator<Item = (&'a Row, Cow<'a, Row>)>,
    filters: &[FieldFilter],
    order: &[usize],
) -> bool {
    let place = |r: &Row| -> Vec<Value> { order.iter().chain(&t.keys[0]).map(|&c| r[c].clone()).collect() };
    let mut kept = Vec::new();
    for (cut, uncut) in pairs {
        let passes = |r: &Row| {
            filters
                .iter()
                .filter(|f| f.group != OR_GROUP)
                .all(|f| f.expr.matches_checked(&r[f.field]))
        };
        // A filter of the cross-column OR group does not leave a row out on its own: each is compared by itself.
        let one_of_or = filters
            .iter()
            .filter(|f| f.group == OR_GROUP)
            .any(|f| f.expr.matches_checked(&cut[f.field]) != f.expr.matches_checked(&uncut[f.field]));
        let kept_cut = passes(cut);
        if one_of_or || kept_cut != passes(&uncut) {
            return true;
        }
        if kept_cut && !order.is_empty() {
            kept.push((place(cut), place(&uncut)));
        }
    }
    kept.sort_by(|a, b| key_cmp(&a.0, &b.0));
    kept.windows(2)
        .any(|w| key_cmp(&w[0].1, &w[1].1) != std::cmp::Ordering::Less)
}

/// [`marked`] over the rows of object `o` that `rows` holds from index `from` on (the Field and Key rows).
pub(super) fn marked_from(t: &TableDef, o: &ObjectHead, rows: &mut Vec<Entry>, from: usize) {
    if long_cds_table(o) {
        let own = rows.split_off(from);
        rows.extend(own.into_iter().map(|e| marked(t, o, e)));
    }
}

/// The mark of the name and caption of `row`, a row of the database table AllObj or AllObjWithCaption (object id `table`)
/// of one of [`CUT_CAPTION_KINDS`] with a long name. Told by the row's key (Object Type, Object ID).
pub(crate) fn value_mark(engine: &Engine, table: u32, t: &TableDef, row: &[Value]) -> Option<ValueMark> {
    let ids: &[u32] = match table {
        ALL_OBJ => &[OBJECT_NAME],
        ALL_OBJ_WITH_CAPTION => &[OBJECT_NAME, OBJECT_CAPTION],
        _ => return None,
    };
    // A cut name has exactly 30 characters: every other row skips the lookup.
    let Some(Value::Text(name)) = cell(t, row, OBJECT_NAME) else {
        return None;
    };
    if name.chars().count() != LENGTH {
        return None;
    }
    let (Some(Value::Option(ty, _)), Some(Value::Integer(id))) = (cell(t, row, 1), cell(t, row, 3)) else {
        return None;
    };
    let (ty, id) = (*ty, u32::try_from(*id).ok()?);
    // Many names have 30 characters: only a row of these kinds searches the objects.
    if !CUT_CAPTION_KINDS.iter().any(|k| object_type(*k) == Some(ty)) {
        return None;
    }
    let c = Catalog::new(engine);
    c.objects
        .iter()
        .find(|o| o.id == Some(id) && object_type(o.kind) == Some(ty))
        .filter(|o| cuts_caption(o))?;
    ValueMark::on(ids.iter().filter_map(|i| column(t, *i)), Assumption::LongObjectName)
}
