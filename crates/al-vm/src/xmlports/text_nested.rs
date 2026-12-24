//! A VariableText port whose table element holds another table element (the nested shape): which element that is, and the errors
//! of its import. The export writes it as any other element (`text.rs`, `text_out.rs`): the first child record follows the
//! parent's values on the parent's line, the other child records on lines of their own, and the table separator ends the children
//! of a parent (corpus:"LT DF XmlPort Leads"/VariableText_Nested_Export, corpus:"LT Y83 Misc Tests"/VariableText_Nested `export nested`).

use super::*;

/// The nested table element of `table`: its last child, when a table element follows the columns.
pub(super) fn child_table(schema: &Schema, table: usize) -> Option<usize> {
    let kids = schema.children(table);
    let last = *kids.last()?;
    (kids.len() > 1 && schema.node(last).kind == ir::XmlNodeKind::Table).then_some(last)
}

impl Session {
    /// The error an import of the nested shape ends with after a record of the parent table: the child table is expected and
    /// none is read (corpus:"LT Y83 Misc Tests"/VariableText_Nested `nested doc one` to `three`: the same error for every document, with
    /// nothing stored), or for an optional child table the empty line is an unexpected child (corpus:"LT DF XmlPort Leads":
    /// VariableText_Nested_Import `header_then_lines`).
    pub(super) fn xp_nested_import_error(
        schema: &Schema,
        table: usize,
        child: usize,
        empty_line: bool,
    ) -> Option<Signal> {
        let c = schema.node(child);
        if c.min_zero {
            return empty_line.then(|| {
                xerr(
                    format!("The Element <{}> is unexpected.", c.xml_name),
                    "XmlPortUnexpectedElement",
                )
            });
        }
        Some(xerr(
            format!(
                "The Element <{}> is expected by Min Occurs value: Once. Element received: <{}>.",
                c.xml_name,
                schema.node(table).xml_name
            ),
            "XmlPortMetadata",
        ))
    }
}
