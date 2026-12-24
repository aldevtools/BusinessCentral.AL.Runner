//! Import of a document that stops being well-formed after good rows, into a strict port of the `Prefixed` layout
//! (`prefixed_import.rs`): BC reads the document while it imports, so the complete rows are inserted with their triggers before
//! the reader's error rolls the import back. Entry: `Session::xp_import_broken`; `broken_end` raises the error.
//!
//! Also when an empty source is found (`Session::xp_empty_source_first`).
//!
//! Every other such document fails before the first row, as on main: `xp_import_document` reads it whole.

use super::prefixed_import::{one_prefix_fields, spelled_as};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::xmlport::{BreakKind, BrokenTree};

/// The error of a document that stops being well-formed inside `elem`, once everything `elem` holds is imported.
pub(super) fn broken_end(elem: &Elem) -> Result<(), Signal> {
    match &elem.broken {
        Some(message) => Err(import_xml::read_failure(ReadFailure::Malformed(Some(message.clone())))),
        None => Ok(()),
    }
}

/// Whether a routine of the port calls Break, BreakUnbound, Quit or Skip on the port.
fn controls_the_run(schema: &Schema) -> bool {
    let routines = &schema.engine.program.objects[schema.object].routines;
    routines.iter().any(|routine| {
        routine.body.read(|stmts| {
            let mut found = false;
            ir::types::for_each_expr_post(stmts, &mut |e| {
                found |= matches!(e, ir::Expr::Builtin { id, .. } if matches!(
                    *id,
                    ids::XMLPORT_BREAK_1 | ids::XMLPORT_BREAKUNBOUND_1 | ids::XMLPORT_QUIT_1 | ids::XMLPORT_SKIP_1
                ));
            });
            found
        })
    })
}

/// Whether `text` holds nothing but elements and text after its XML declaration: no comment, processing instruction, CDATA
/// section or DOCTYPE, which the element tree does not show and no pinned cell has in a broken document.
fn only_elements_and_text(text: &str) -> bool {
    let body = text
        .strip_prefix("<?xml ")
        .and_then(|rest| rest.split_once("?>"))
        .map_or(text, |(_, body)| body);
    !body.contains("<!") && !body.contains("<?")
}

/// Whether BC was measured to import the rows of `tree` before its error (corpus:"LT XpW Import", xmlport 74157, one prefix, field
/// elements only): at least one complete row, no text beside elements and nothing but the root's declaration as attribute, and
/// then the break at one of these places:
/// - between the rows: the text ends (Document_WrongChild_And_Incomplete `truncated before the root end tag`), the root's end
///   tag has another name (same test, `mismatched end tag`), or a row's prefix is not declared (Error_After_GoodRecords
///   `undeclared prefix item after 2 good`);
/// - inside a row that holds its first field element: the text ends after it (Error_After_GoodRecords `truncated after 2 good`,
///   Error_Forms_Asserterror_And_Variable `asserterror, truncated`) or in the name of the next start tag
///   (Document_WrongChild_And_Incomplete `truncated in the second item`).
fn measured(xp: &ir::XmlPort, tree: &BrokenTree) -> bool {
    let Some(fields) = one_prefix_fields(xp) else {
        return false;
    };
    fn elements(e: &Elem) -> Option<Vec<&Elem>> {
        e.children
            .iter()
            .map(|c| match c {
                Node::Elem(e) => Some(e),
                Node::Text(_) => None,
            })
            .collect()
    }
    // The fields of a row in the port's order and spelling, as far as the row goes.
    let row_fields = |row: &Elem| -> Option<usize> {
        let held = elements(row)?;
        let plain = |e: &Elem| e.attrs.is_empty() && e.elements().next().is_none();
        let measured = row.attrs.is_empty()
            && spelled_as(xp, 1, row)
            && held.len() <= fields.len()
            && held
                .iter()
                .zip(fields.clone())
                .all(|(e, f)| plain(e) && spelled_as(xp, f, e));
        measured.then_some(held.len())
    };
    let Some(mut rows) = elements(&tree.root) else {
        return false;
    };
    let at_break = match (tree.open, tree.kind) {
        (1, BreakKind::EndOfFile | BreakKind::EndTag | BreakKind::UndeclaredPrefix) => true,
        (2, BreakKind::EndOfFile | BreakKind::EndOfFileInName) => rows
            .pop()
            .is_some_and(|row| row_fields(row) == Some(1) && fields.len() > 1),
        _ => false,
    };
    at_break
        && spelled_as(xp, 0, &tree.root)
        && tree.root.attrs.len() == 1
        && !rows.is_empty()
        && rows.iter().all(|row| row_fields(row) == Some(fields.len()))
}

impl Session {
    /// Whether an Xml import finds its source empty before OnPreXmlPort runs, as a text import does (`P112_Import_EmptySource`):
    /// corpus:"LT XpW Import"/Document_WrongChild_And_Incomplete `empty document`, the trace is empty although the port has the
    /// trigger. Pinned for the first import, result not used, into the port of `one_prefix_fields`; another Xml port runs the
    /// trigger first, as on main.
    pub(super) fn xp_empty_source_first(&mut self, inst: &Inst, schema: &Schema) -> bool {
        let xp = schema.xp();
        let first = !inst.borrow().xp_text.iter().any(|(k, _)| *k == XP_IMPORTED);
        let empty = first
            && one_prefix_fields(xp).is_some()
            && self.xp_read_source_bytes(inst, xp).is_ok_and(|bytes| bytes.is_empty());
        if empty {
            // The ports of that layout are served through the assumption, like every other import into them.
            assume(Assumption::XmlportPrefixedImport);
        }
        empty
    }

    /// The import of a document that is not well-formed, `None` when it is not `measured`. A port that calls Break, Quit or Skip
    /// keeps main's answer: no cell shows whether BC reads on to the broken place.
    pub(super) fn xp_import_broken(
        &mut self,
        inst: &Inst,
        schema: &Schema,
        top: usize,
        text: &str,
        (prefix, uri): (&str, &str),
    ) -> Option<Result<(), Signal>> {
        let xp = schema.xp();
        if !only_elements_and_text(text) || controls_the_run(schema) {
            return None;
        }
        let mut tree = al_builtins::xmlport::parse_broken(text, prefix, uri).filter(|t| measured(xp, t))?;
        // The rows go the way of a well-formed document (`xp_import_prefixed`), whose shapes the assumption still covers.
        assume(Assumption::XmlportPrefixedImport);
        // The one attribute is the declaration of the port's prefix.
        tree.root.attrs.clear();
        let error = tree.message.clone();
        schema.walked.set(true);
        Some(match self.xp_import_container(inst, schema, top, &tree.root) {
            Ok(()) | Err(Signal::Exit(None)) => Err(import_xml::read_failure(ReadFailure::Malformed(Some(error)))),
            failed => failed,
        })
    }
}
