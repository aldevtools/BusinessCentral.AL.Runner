//! What the VM asks of a table object on every record operation, worked out once when the engine is built (ADR-035
//! decision 4).
//!
//! `TableFacts`, what the VM asks of a table on every record operation (InitValue texts, SQLTimestamp
//! and Blob field positions, SQLDataType, unqueued Inserts), worked out once when the engine is
//! built; `extensions_of`, the table extension objects of a table, which the compile lists. Entry points: `of_heads`,
//! `extensions_of`.

use crate::blob_transfer::FieldKind;
use al_builtins::value::RtType;
use al_ir as ir;

/// The table extension objects of table object `table` of `program`.
pub(crate) fn extensions_of(program: &ir::Program, table: usize) -> &[usize] {
    (program.objects[table].table.as_ref()).map_or(&[][..], |s| &s.extensions[..])
}

/// Facts about a table object that never change during a run.
#[derive(Debug, Clone, Default)]
pub(crate) struct TableFacts {
    /// Some field has an `InitValue` text that did not evaluate at compile time.
    pub(crate) unresolved_init: bool,
    /// The positions of the BigInteger fields with `SQLTimestamp = true`: they read the row version.
    pub(crate) sql_timestamp: Vec<usize>,
    /// Some Code field declares an `SQLDataType` other than `Varchar`: a write checks its value.
    pub(crate) code_sql_type: bool,
    /// The table has a Blob field or an AutoIncrement field: its Inserts are not queued (`records/insert_buffer.rs`).
    pub(crate) insert_unqueued: bool,
    /// The positions of the Blob fields, ascending, each with its kind (`blob_transfer::FieldKind::of`).
    pub(crate) blob_fields: Box<[(usize, FieldKind)]>,
    /// The position of the column whose value may carry the mark of an assumption (`platform::assumed_value`): a platform
    /// table's, known by its object id. `None` in every other table, also in the Key table (`key_table`).
    pub(crate) assumed_column: Option<usize>,
    /// The platform's Key table, whose rows tell which of their values carry a mark (`platform/fields.rs` `key_row_mark`).
    pub(crate) key_table: bool,
    /// The positions of a platform table's columns that await their corpus pin, each with the assumption a read of its value
    /// marks (`platform::value_read`). Empty in every other table.
    pub(crate) awaiting_columns: Box<[(usize, al_builtins::assumptions::Assumption)]>,
    /// Some routine of the table or of one of its table extensions names the table's xRec (`records/ext_trigger_xrec.rs`
    /// `table_code_names_xrec`). Worked out on first use: it reads routine bodies, which the heads do not hold.
    pub(crate) xrec_named: std::sync::OnceLock<bool>,
    /// How the table's own routines name its xRec (`records/insert_delete_xrec.rs` `own_xrec_uses`). Worked out on first use.
    pub(crate) own_xrec_uses: std::sync::OnceLock<crate::records::insert_delete_xrec::OwnXrecUses>,
    /// The table is placed as in the cell of `records/same_dep_cell.rs` (`Session::same_dep_cell`). Worked out on first use.
    pub(crate) same_dep_cell: crate::records::same_dep_cell::SameDepCell,
    /// The table extensions in the order they run (`ext_validate_order.rs` `Session::ext_lists`). Worked out on first use.
    pub(crate) ext_order: crate::ext_validate_order::ExtOrder,
}

fn awaiting_columns(o: &ir::ObjectHead) -> Box<[(usize, al_builtins::assumptions::Assumption)]> {
    let (Some(id), Some(t)) = (o.id, &o.table) else {
        return Box::default();
    };
    let columns = t.fields.iter().enumerate();
    columns
        .filter_map(|(at, f)| Some((at, al_builtins::platform::assumption_of_column(id, f.id)?)))
        .collect()
}

/// The facts of each object of `heads`, by object index; an object that is no table has the default ones.
pub(crate) fn of_heads(heads: &[ir::ObjectHead]) -> Vec<TableFacts> {
    heads
        .iter()
        .enumerate()
        .map(|(i, o)| TableFacts {
            blob_fields: blob_fields(heads, i),
            assumed_column: crate::platform::assumed_value::assumed_column_of(o),
            key_table: o.table.is_some() && o.id == Some(crate::platform::value_read::KEY_TABLE),
            awaiting_columns: awaiting_columns(o),
            xrec_named: Default::default(),
            own_xrec_uses: Default::default(),
            same_dep_cell: Default::default(),
            ext_order: Default::default(),
            unresolved_init: o
                .table
                .as_ref()
                .is_some_and(|t| t.fields.iter().any(|f| f.init_text.is_some() && f.init.is_none())),
            sql_timestamp: o.table.as_ref().map_or_else(Vec::new, |t| {
                t.fields
                    .iter()
                    .enumerate()
                    .filter(|(_, f)| {
                        f.properties.iter().any(|(k, v)| {
                            k.eq_ignore_ascii_case("SQLTimestamp") && v.trim().eq_ignore_ascii_case("true")
                        })
                    })
                    .map(|(i, _)| i)
                    .collect()
            }),
            insert_unqueued: o.table.as_ref().is_none_or(|t| {
                t.fields.iter().any(|f| {
                    f.auto_increment || matches!(f.ty, RtType::Library(al_builtins::library_kind::LibraryKind::Blob))
                })
            }),
            code_sql_type: o.table.as_ref().is_some_and(|t| {
                t.fields.iter().any(|f| {
                    matches!(f.ty, RtType::Code(_))
                        && f.properties.iter().any(|(k, v)| {
                            k.eq_ignore_ascii_case("SQLDataType") && !v.trim().eq_ignore_ascii_case("Varchar")
                        })
                })
            }),
        })
        .collect()
}

/// The Blob fields of table object `table` (`TableFacts::blob_fields`).
fn blob_fields(heads: &[ir::ObjectHead], table: usize) -> Box<[(usize, FieldKind)]> {
    let Some(t) = heads[table].table.as_ref() else {
        return Box::default();
    };
    t.fields
        .iter()
        .enumerate()
        .filter(|(_, f)| matches!(f.ty, RtType::Library(al_builtins::library_kind::LibraryKind::Blob)))
        .map(|(pos, f)| (pos, FieldKind::of(heads, table, f)))
        .collect()
}
