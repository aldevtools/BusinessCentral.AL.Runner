//! The reads of a part, or of a column of a part, that a TestPage may make on a ListPlus page before it sets a control bound to
//! a page variable that a pageextension's `modify()` gives an OnBeforeValidate or OnAfterValidate trigger (al-runner issue
//! 10400; the rule of the SetValue itself is `Session::ext_validate_on_variable_assumed` in `controls.rs`). Corpus PR 2006
//! (pages/extensions/ModifyVariableControlPartReads.al, the tests ModifyVariableControl_AfterPartReads_*) measures them: the
//! read runs no trigger, and the SetValue after it runs what it runs without the read. They run through assumption
//! `ext-validate-variable-control-after-part-reads`.
//!
//! Every fact of the probe's parts is compared by equality (`part_read_measured`): the page's own ListPart (no
//! `Visible` or `Editable` of its own, no SubPageLink, no code) and an extension's CardPart that SourceTableTemporary makes
//! temporary (no `Visible`, or `Visible` from the extension's code: ExtCard's variable, false, and ExtExpr's expression of
//! it, true), both over a normal table (TableType absent or Normal), each read with `Visible()` or `Editable()`; and of the ListPart, a column in its repeater bound to a field of Rec that declares no
//! property but ApplicationArea, read with `Visible()` or `Editable()`. A read that raised, a read of another part or column,
//! and a read of any other property keep main's refusal. So does a part read on a page the test opened with OpenNew
//! (`ext_validate_on_variable_assumed`): BC inserts the new host at any one such read (..._ListPlus_OpenNew_VisibleOfPart
//! `rows after read = 2`), the test client here does not.

use super::pinned_shape::{TestCall, TreeCall};
use super::*;
use al_builtins::page_op::PageMethod;

/// The page properties of the probe's ListPart (77681, XApp A's 77677) after the ones that only name or file the page
/// (`ApplicationArea`, `Caption`, `UsageCategory`), sorted.
const LIST_PART_PROPERTIES: [&str; 2] = ["pagetype", "sourcetable"];
/// The same of the probe's CardPart (77680): its table is temporary.
const CARD_PART_PROPERTIES: [&str; 3] = ["pagetype", "sourcetable", "sourcetabletemporary"];

impl Session {
    /// Whether `c`, a call on a part of `page` (a ListPlus page), is a read the probe measures before the SetValue: `Visible()`
    /// or `Editable()` of the part itself, or of a column of the page's own ListPart.
    pub(super) fn part_read_measured(&self, page: &ir::Page, c: &TreeCall) -> bool {
        let Some(part) = c.part.map(|p| &page.controls[p]) else {
            return false;
        };
        let read = |m: PageMethod| matches!(m, PageMethod::Visible | PageMethod::Editable);
        let engine = self.engine();
        let Some(part_page) = part.part_page.filter(|_| part.kind == ir::ControlKind::Part) else {
            return false;
        };
        let own = part.owner.is_none();
        let shape = if own {
            PartShape::OwnListPart
        } else {
            PartShape::ExtensionCardPart
        };
        if c.failed || !part_declaration_measured(part) || !part_page_measured(&engine, part_page, shape) {
            return false;
        }
        match (c.call, c.control) {
            (TestCall::Page(m), None) => read(m),
            (TestCall::Other(m), Some(i)) => read(m) && own && column_measured(&engine, part_page, i),
            _ => false,
        }
    }
}

/// The two parts the probe reads: the page's own ListPart, and a CardPart a page extension adds.
#[derive(Clone, Copy, PartialEq, Eq)]
enum PartShape {
    OwnListPart,
    ExtensionCardPart,
}

/// The `part(...)` declaration on the host: no property but ApplicationArea, and on an extension's part a `Visible` from the
/// extension's code (ExtCard: `Visible = ShowExtCard`, an extension variable that is false); no SubPageLink, SubPageView or
/// Provider (the link is absent or empty), no trigger, and no `modify()` of the part.
fn part_declaration_measured(part: &ir::Control) -> bool {
    part.part_link.as_ref().is_none_or(|l| *l == ir::PartLink::default())
        && part.triggers.is_empty()
        && part.ext_triggers.is_empty()
        && part.ext_replaced.is_empty()
        && part.props.iter().all(|(name, value)| match name.as_str() {
            "applicationarea" => true,
            "visible" => part.owner.is_some() && matches!(value, ir::PropVal::Routine(_)),
            _ => false,
        })
}

/// The part's page: a ListPart over a table (the page's own part) or a CardPart over a temporary table (the extension's), with
/// no code of its own, no extension and no action, and only fields bound to Rec that declare no property but ApplicationArea
/// (the ListPart's in one repeater). The table itself is a normal one in both (77676 "XA ModVarPR Line" declares no
/// TableType, and `TableType = Normal` is the same type): the CardPart's records are temporary through the page's
/// SourceTableTemporary only.
fn part_page_measured(engine: &Engine, object: usize, shape: PartShape) -> bool {
    let obj = &engine.program.objects[object];
    let Some(page) = obj.page.as_ref() else {
        return false;
    };
    let mut properties: Vec<String> = obj
        .properties
        .iter()
        .map(|(n, _)| n.to_ascii_lowercase())
        .filter(|n| !matches!(n.as_str(), "applicationarea" | "caption" | "usagecategory"))
        .collect();
    properties.sort_unstable();
    let temporary = obj
        .properties
        .iter()
        .find(|(n, _)| n.eq_ignore_ascii_case("sourcetabletemporary"))
        .map(|(_, v)| v.trim().eq_ignore_ascii_case("true"));
    let (page_type, expected): (_, &[&str]) = match shape {
        PartShape::OwnListPart => ("listpart", &LIST_PART_PROPERTIES),
        PartShape::ExtensionCardPart => ("cardpart", &CARD_PART_PROPERTIES),
    };
    let fields_measured = page.controls.iter().all(|c| match c.kind {
        ir::ControlKind::Repeater => shape == PartShape::OwnListPart && c.parent.is_none() && c.props.is_empty(),
        ir::ControlKind::Field => {
            field_measured(c)
                && match shape {
                    PartShape::OwnListPart => c
                        .parent
                        .is_some_and(|p| page.controls[p].kind == ir::ControlKind::Repeater),
                    PartShape::ExtensionCardPart => c.parent.is_none(),
                }
        }
        _ => false,
    });
    let normal_table = obj
        .rec_slot
        .and_then(|s| obj.globals.get(s))
        .is_some_and(|g| match g.ty {
            al_builtins::value::RtType::Record(t, _) => {
                matches!(
                    engine.object_facts[t as usize].table_type,
                    None | Some(al_ir::TableType::Normal)
                )
            }
            _ => false,
        });
    engine.object_facts[object].page_type == Some(al_ir::PageType::from_text(page_type))
        && normal_table
        && properties == expected
        && (temporary == Some(true)) == (shape == PartShape::ExtensionCardPart)
        && page.triggers.is_empty()
        && page.ext_triggers.is_empty()
        && page.extensions.is_empty()
        && page.action_areas.is_empty()
        && fields_measured
}

/// A field of the probe's parts: bound to a field of Rec, no property but ApplicationArea, no trigger.
fn field_measured(c: &ir::Control) -> bool {
    matches!(c.binding, ir::Binding::Field(_))
        && c.triggers.is_empty()
        && c.ext_triggers.is_empty()
        && c.props.iter().all(|(name, _)| name == "applicationarea")
}

/// Whether control `idx` of the ListPart `object` is a column the probe reads (Capacity: a field of its repeater,
/// `part_page_measured` holds for the rest).
fn column_measured(engine: &Engine, object: usize, idx: usize) -> bool {
    engine.program.objects[object]
        .page
        .as_ref()
        .and_then(|p| p.controls.get(idx))
        .is_some_and(|c| c.kind == ir::ControlKind::Field)
}
