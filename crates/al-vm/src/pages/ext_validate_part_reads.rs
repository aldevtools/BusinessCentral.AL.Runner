//! The reads of a part, or of a column of a part, that a TestPage may make on a ListPlus page before it sets a control bound to
//! a page variable that a pageextension's `modify()` gives an OnBeforeValidate or OnAfterValidate trigger (al-runner issues
//! 10400 and 10470; the rule of the SetValue itself is `Session::ext_validate_on_variable_assumed` in `controls.rs`). Three
//! probes measure them, each on parts of its own: the read runs no trigger, of the host or of a part, and the SetValue after it runs
//! what it runs without the read. `part_read_measured` names the probe whose parts the read is on (`PartProbe`); each runs
//! through an assumption of its own.
//!
//! - Corpus PR 2006 (pages/extensions/ModifyVariableControlPartReads.al, the tests ModifyVariableControl_AfterPartReads_*;
//!   assumption `ext-validate-variable-control-after-part-reads`): parts with no code. The page's own ListPart (no `Visible`
//!   or `Editable` of its own, no SubPageLink, no code) and an extension's CardPart that SourceTableTemporary makes temporary
//!   (no `Visible`, or `Visible` from the extension's code: ExtCard's variable, false, and ExtExpr's expression of it, true),
//!   both over a normal table (TableType absent or Normal), each read with `Visible()` or `Editable()`; and of the ListPart, a
//!   column in its repeater bound to a field of Rec that declares no property but ApplicationArea.
//! - Corpus PR 2039 (pages/extensions/ModifyVariableControlLoadPartReads.al, the tests ModifyVariableControl_AfterLoadPartReads_*;
//!   assumption `ext-validate-variable-control-after-load-part-reads`): the parts of Base Application's load pages (page
//!   99000887 "Work Center Load" and 99000889 "Machine Center Load"). The page's own ListPart with the facts of their lines
//!   (`LOAD_LINES`: properties, the four triggers, a repeater of fields of Rec), never extended or extended as another app
//!   extends them (`lines_extension_measured`); and a ListPart that a page extension of the host adds, with no code
//!   (`part_page_measured` of the own ListPart above) or with the lines' facts and no extension. A read is `Visible()` or
//!   `Editable()` of the part, and of the lines also of a column. The pages of the part are in the host's app, the lines'
//!   extension in another app, and an extension's ListPart in that extension's app, as the probe has them.
//! - Corpus PR 2661 (the same file, the tests ModifyVariableControl_AfterChartPartReads_*; assumption
//!   `ext-validate-variable-control-after-chart-part-reads`): the load pages again, where the lines' extension adds columns
//!   that declare `AutoFormatType` 0 or 2, and a chart CardPart that a page extension of the host adds
//!   (`chart_card_measured`).
//!
//! A read that raised, a read of another part or column, and a read of any other property keep main's refusal. So does a part
//! read on a page the test opened with OpenNew (`ext_validate_on_variable_assumed`): BC inserts the new host at any one such
//! read (..._ListPlus_OpenNew_VisibleOfPart `rows after read = 2`), the test client here does not.
//!
//! The load lines' triggers are compared by name only, not by body: the probe logs every trigger of the parts and of the lines'
//! extension, and none runs at a read, at the SetValue after it or at the close (`parts at read`, `parts at set month` and
//! `parts at close` are empty in every cell); here none runs at those steps either. The `Visible` the extensions give from their
//! code is measured both ways: the probe's FlagTrue cells show the columns and parts its other cells hide, and hide the one they
//! show (..._FlagTrue_OpenEdit_AllReads, ..._FlagTrue_ReportedSequence_SetViewAs).

use super::pinned_shape::{TestCall, TreeCall};
use super::*;
use al_builtins::page_op::PageMethod;

/// The page properties of the probe's ListPart (77681, XApp A's 77677) after the ones that only name or file the page
/// (`ApplicationArea`, `Caption`, `UsageCategory`), sorted.
const LIST_PART_PROPERTIES: [&str; 2] = ["pagetype", "sourcetable"];
/// The same of the probe's CardPart (77680): its table is temporary.
const CARD_PART_PROPERTIES: [&str; 3] = ["pagetype", "sourcetable", "sourcetabletemporary"];

/// The facts of the load lines (XApp A's "XA ModVarLP Lines" 78822 and "XA ModVarLP Bare Lines" 78823, the main app's "PAG
/// ModVarLP Coded Chart" 78834; Base Application's 99000888 "Work Center Load Lines" and 99000890 "Machine Center Load Lines").
struct LoadLines {
    /// The page properties after the ones that only name or file the page, sorted, with their values (`None`: any, the page type
    /// and the table are read apart).
    properties: [(&'static str, Option<&'static str>); 8],
    /// The page triggers, sorted.
    triggers: [&'static str; 4],
    /// The properties of the repeater.
    repeater: [(&'static str, &'static str); 1],
    /// The properties a column may declare (the probe's columns declare these in several subsets).
    column_properties: [&'static str; 5],
    /// The triggers a column may have.
    column_triggers: [&'static str; 1],
}

const LOAD_LINES: LoadLines = LoadLines {
    properties: [
        ("deleteallowed", Some("false")),
        ("editable", Some("false")),
        ("insertallowed", Some("false")),
        ("linksallowed", Some("false")),
        ("pagetype", None),
        ("savevalues", Some("true")),
        ("sourcetable", None),
        ("sourcetabletemporary", Some("true")),
    ],
    triggers: ["onaftergetrecord", "onfindrecord", "onnextrecord", "onopenpage"],
    repeater: [("showcaption", "false")],
    column_properties: [
        "applicationarea",
        "autoformattype",
        "caption",
        "decimalplaces",
        "tooltip",
    ],
    column_triggers: ["ondrilldown"],
};

/// The extension of the load lines (the main app's "PAG ModVarLP Lines Ext" 78831): its page triggers, sorted, and the
/// properties a column it adds may declare (`Visible` from the extension's code).
const LOAD_LINES_EXTENSION_TRIGGERS: [&str; 2] = ["onaftergetrecord", "onopenpage"];
const LOAD_LINES_ADDED_COLUMN_PROPERTIES: [&str; 5] =
    ["applicationarea", "caption", "decimalplaces", "tooltip", "visible"];

/// The probe that measures a part read.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) enum PartProbe {
    /// Corpus PR 2006: parts with no code.
    NoCodeParts,
    /// Corpus PR 2039: the parts of the load pages.
    LoadParts,
    /// Corpus PR 2661: the same pages where the lines' added columns declare `AutoFormatType`, and a chart CardPart an
    /// extension of the host adds.
    FormattedAndChart,
    /// The same, for a read its cells make on a page opened by OpenEdit only: `Editable()` over the formatted lines, and a
    /// chart card with more fields or usercontrols than the ones also read by OpenView and `RunModal`.
    FormattedAndChartOpenEdit,
}

impl Session {
    /// Which probe measures `c`, a call on a part of `page` (a ListPlus page, object `host`), as a read before the SetValue:
    /// `Visible()` or `Editable()` of the part itself, or of a column of the page's own ListPart. `None`: no probe does.
    pub(super) fn part_read_measured(&self, host: usize, page: &ir::Page, c: &TreeCall) -> Option<PartProbe> {
        let part = &page.controls[c.part?];
        let part_page = part.part_page.filter(|_| part.kind == ir::ControlKind::Part)?;
        let read = |m: PageMethod| matches!(m, PageMethod::Visible | PageMethod::Editable);
        let engine = self.engine();
        let own = part.owner.is_none();
        if c.failed || !part_declaration_measured(part) {
            return None;
        }
        // `None`: the part itself; `Some`: a column of the page's own ListPart.
        let column = match (c.call, c.control) {
            (TestCall::Page(m), None) if read(m) => None,
            (TestCall::Other(m), Some(i)) if read(m) && own => Some(i),
            _ => return None,
        };
        let shape = if own {
            PartShape::OwnListPart
        } else {
            PartShape::ExtensionCardPart
        };
        // Corpus PR 2006's parts declare no Caption (the load probe's CodedChart does).
        if part.prop("caption").is_none()
            && part_page_measured(&engine, part_page, shape)
            && column.is_none_or(|i| column_measured(&engine, part_page, i))
        {
            return Some(PartProbe::NoCodeParts);
        }
        // `Editable()` of a chart card is measured only on `chart_card_editable_measured`'s cards.
        if c.call == TestCall::Page(PageMethod::Editable)
            && chart_card_measured(&engine, part_page)
            && !chart_card_editable_measured(&engine, part_page)
        {
            return None;
        }
        let probe = load_part_read_measured(&engine, host, part, part_page, column)?;
        if probe != PartProbe::FormattedAndChart {
            return Some(probe);
        }
        let open_edit_only = if own {
            // `Editable()` of an added column bound to a variable is not measured on the formatted lines.
            let editable = matches!(
                c.call,
                TestCall::Page(PageMethod::Editable) | TestCall::Other(PageMethod::Editable)
            );
            let columns = &engine.program.objects[part_page].page.as_ref()?.controls;
            if editable && column.is_some_and(|i| !matches!(columns[i].binding, ir::Binding::Field(_))) {
                return None;
            }
            // By OpenView its cells read `Editable()` of an added column bound to a field only.
            editable && !column.is_some_and(|i| columns[i].owner.is_some())
        } else {
            !chart_card_read_on_every_route(&engine, part_page)
        };
        Some(if open_edit_only {
            PartProbe::FormattedAndChartOpenEdit
        } else {
            probe
        })
    }
}

/// The two parts the probe of corpus PR 2006 reads: the page's own ListPart, and a CardPart a page extension adds.
#[derive(Clone, Copy, PartialEq, Eq)]
enum PartShape {
    OwnListPart,
    ExtensionCardPart,
}

/// The `part(...)` declaration on the host: no property but ApplicationArea and Caption, and on an extension's part a `Visible`
/// from the extension's code (ExtCard: `Visible = ShowExtCard`, an extension variable that is false; the load probe's Chart and
/// CodedChart: `Visible = Flag`); no SubPageLink, SubPageView or Provider (the link is absent or empty), no trigger, and no
/// `modify()` of the part.
fn part_declaration_measured(part: &ir::Control) -> bool {
    part.part_link.as_ref().is_none_or(|l| *l == ir::PartLink::default())
        && part.triggers.is_empty()
        && part.ext_triggers.is_empty()
        && part.ext_replaced.is_empty()
        && part.props.iter().all(|(name, value)| match name.as_str() {
            "applicationarea" => true,
            "caption" => part.owner.is_some(),
            "visible" => part.owner.is_some() && matches!(value, ir::PropVal::Routine(_)),
            _ => false,
        })
}

/// Corpus PR 2039: a read of the load probe's parts. The page's own ListPart with the load lines' facts in the host's app,
/// unextended or extended as `lines_extension_measured` says, read itself or at a column of its repeater; or a ListPart that a
/// page extension of the host adds, from that extension's app, with no code (corpus PR 2006's own ListPart) or with the load
/// lines' facts and no extension, read itself; or corpus PR 2661's chart CardPart (`chart_card_measured`).
fn load_part_read_measured(
    engine: &Engine,
    host: usize,
    part: &ir::Control,
    part_page: usize,
    column: Option<usize>,
) -> Option<PartProbe> {
    let objects = &engine.program.objects;
    let page = objects[part_page].page.as_ref()?;
    match part.owner {
        None => {
            let measured = objects[part_page].app == objects[host].app
                && load_lines_measured(engine, part_page)
                && lines_extension_measured(engine, part_page)
                && column.is_none_or(|i| {
                    page.controls.get(i).is_some_and(|c| {
                        c.kind == ir::ControlKind::Field
                            && c.parent
                                .is_some_and(|p| page.controls[p].kind == ir::ControlKind::Repeater)
                    })
                });
            let formatted = page
                .controls
                .iter()
                .any(|c| c.owner.is_some() && c.prop("autoformattype").is_some());
            measured.then_some(if formatted {
                PartProbe::FormattedAndChart
            } else {
                PartProbe::LoadParts
            })
        }
        Some(extension) => {
            if column.is_some() || objects[part_page].app != objects[extension].app {
                None
            } else if part_page_measured(engine, part_page, PartShape::OwnListPart)
                || load_lines_measured(engine, part_page) && page.extensions.is_empty()
            {
                Some(PartProbe::LoadParts)
            } else {
                // Every chart part of the probe: added from another app than the host's, `Visible` from the extension's
                // code, no Caption.
                (objects[extension].app != objects[host].app
                    && part.parent.is_none()
                    && !part.factbox
                    && part.prop("visible").is_some()
                    && part.prop("caption").is_none()
                    && chart_card_measured(engine, part_page))
                .then_some(PartProbe::FormattedAndChart)
            }
        }
    }
}

/// Corpus PR 2661's chart CardParts (78839 to 78843, 78846 to 78851), which a page extension of the host adds: a CardPart over a normal table or
/// one declared `TableType = Temporary`, with no property that changes its records but `Editable = false` (the copy without it
/// reads the same), no page trigger or extension, hidden fields over page variables and usercontrols in any number (0, 1, 2, 5
/// and 0, 1, 2, 3 measured, not both none) and no other
/// layout member; its actions, if any, have an `OnAction` and no other trigger (the copy without actions answers `Visible()`
/// the same; its `Editable()` is not measured). A read of it runs no
/// trigger and no procedure.
fn chart_card_measured(engine: &Engine, object: usize) -> bool {
    let obj = &engine.program.objects[object];
    let Some(page) = obj.page.as_ref() else {
        return false;
    };
    let properties_measured = obj
        .properties
        .iter()
        .all(|(n, v)| match n.to_ascii_lowercase().as_str() {
            "applicationarea" | "caption" | "usagecategory" | "pagetype" | "sourcetable" => true,
            "editable" => v.trim().eq_ignore_ascii_case("false"),
            // The default.
            "extensible" => v.trim().eq_ignore_ascii_case("true"),
            _ => false,
        });
    let controls_measured = page.controls.iter().all(|c| match c.kind {
        ir::ControlKind::Field => {
            c.parent.is_none()
                && matches!(c.binding, ir::Binding::Var(_))
                && c.triggers.is_empty()
                && c.props.iter().all(|(n, v)| match n.as_str() {
                    "applicationarea" | "caption" => true,
                    "style" => matches!(v, ir::PropVal::Lit(l) if l.eq_ignore_ascii_case("strongaccent")),
                    "styleexpr" => matches!(v, ir::PropVal::Lit(l) if l.eq_ignore_ascii_case("true")),
                    "visible" => matches!(v, ir::PropVal::Lit(l) if l.eq_ignore_ascii_case("false")),
                    _ => false,
                })
                && ["visible", "style", "styleexpr"].iter().all(|n| c.prop(n).is_some())
        }
        ir::ControlKind::Action => {
            !c.triggers.is_empty()
                && c.triggers.iter().all(|(n, _)| n == "onaction")
                && c.run_object.is_none()
                && c.props
                    .iter()
                    .all(|(n, _)| matches!(n.as_str(), "applicationarea" | "caption" | "image"))
        }
        _ => false,
    });
    let table_measured = obj
        .rec_slot
        .and_then(|s| obj.globals.get(s))
        .is_some_and(|g| match g.ty {
            al_builtins::value::RtType::Record(t, _) => matches!(
                engine.object_facts[t as usize].table_type,
                None | Some(al_ir::TableType::Normal | al_ir::TableType::Temporary)
            ),
            _ => false,
        });
    engine.object_facts[object].page_type == Some(al_ir::PageType::from_text("cardpart"))
        && properties_measured
        && table_measured
        && page.triggers.is_empty()
        && page.ext_triggers.is_empty()
        && page.extensions.is_empty()
        && page.dropped_parts == page.user_controls
        // A card with neither a field nor a usercontrol is not measured.
        && (page.user_controls > 0 || page.controls.iter().any(|c| c.kind == ir::ControlKind::Field))
        && controls_measured
}

/// The chart cards corpus PR 2661 reads by OpenView too (78839 to 78843): one field and at most one usercontrol.
fn chart_card_read_on_every_route(engine: &Engine, object: usize) -> bool {
    engine.program.objects[object].page.as_ref().is_some_and(|p| {
        p.controls.iter().filter(|c| c.kind == ir::ControlKind::Field).count() == 1 && p.user_controls <= 1
    })
}

/// The chart cards whose `Editable()` corpus PR 2661 reads (78839, 78840, 78843): a temporary table, actions, one field and
/// at most one usercontrol.
fn chart_card_editable_measured(engine: &Engine, object: usize) -> bool {
    let obj = &engine.program.objects[object];
    let temporary = obj.rec_slot.and_then(|s| obj.globals.get(s)).is_some_and(|g| {
        matches!(g.ty, al_builtins::value::RtType::Record(t, _)
            if engine.object_facts[t as usize].table_type == Some(al_ir::TableType::Temporary))
    });
    temporary
        && chart_card_read_on_every_route(engine, object)
        && obj
            .page
            .as_ref()
            .is_some_and(|p| p.controls.iter().any(|c| c.kind == ir::ControlKind::Action))
}

/// The page `object` has the load lines' facts (`LOAD_LINES`), every one by equality: a ListPart over a normal table that
/// SourceTableTemporary makes temporary, with exactly those properties and triggers and no action, one repeater at the top that
/// declares ShowCaption = false, and in it only fields of Rec that declare no other property than the measured ones and no
/// other trigger than OnDrillDown. The columns an extension adds or modifies are `lines_extension_measured`'s.
fn load_lines_measured(engine: &Engine, object: usize) -> bool {
    let obj = &engine.program.objects[object];
    let Some(page) = obj.page.as_ref() else {
        return false;
    };
    let mut properties: Vec<(String, String)> = obj
        .properties
        .iter()
        .map(|(n, v)| (n.to_ascii_lowercase(), v.trim().to_ascii_lowercase()))
        .filter(|(n, _)| !matches!(n.as_str(), "applicationarea" | "caption" | "usagecategory"))
        .collect();
    properties.sort_unstable();
    let properties_measured = properties.len() == LOAD_LINES.properties.len()
        && properties
            .iter()
            .zip(LOAD_LINES.properties.iter())
            .all(|((n, v), (name, value))| n == name && value.is_none_or(|value| v == value));
    let mut triggers: Vec<&str> = page.triggers.iter().map(|(n, _)| n.as_str()).collect();
    triggers.sort_unstable();
    let repeaters: Vec<usize> = (0..page.controls.len())
        .filter(|&i| page.controls[i].kind == ir::ControlKind::Repeater)
        .collect();
    let repeater_measured = match repeaters.as_slice() {
        [r] => {
            let c = &page.controls[*r];
            c.parent.is_none()
                && c.owner.is_none()
                && c.props.len() == LOAD_LINES.repeater.len()
                && c.props
                    .iter()
                    .zip(LOAD_LINES.repeater.iter())
                    .all(|((n, v), (name, value))| {
                        n == name && matches!(v, ir::PropVal::Lit(l) if l.eq_ignore_ascii_case(value))
                    })
        }
        _ => false,
    };
    let columns_measured = page.controls.iter().all(|c| match (&c.kind, c.owner) {
        (ir::ControlKind::Repeater, _) => true,
        (ir::ControlKind::Field, None) => {
            c.parent == repeaters.first().copied()
                && matches!(c.binding, ir::Binding::Field(_))
                && c.ext_triggers.is_empty()
                && c.caption_modifies.is_empty()
                && c.triggers
                    .iter()
                    .all(|(n, _)| LOAD_LINES.column_triggers.contains(&n.as_str()))
                && c.props.iter().all(|(n, v)| {
                    LOAD_LINES.column_properties.contains(&n.as_str())
                        || n == "visible"
                            && matches!(v, ir::PropVal::Ext(..))
                            && !c.ext_replaced.iter().any(|r| r == "visible")
                })
        }
        // A column an extension adds: `lines_extension_measured`.
        (ir::ControlKind::Field, Some(_)) => true,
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
    engine.object_facts[object].page_type == Some(al_ir::PageType::from_text("listpart"))
        && normal_table
        && properties_measured
        && triggers == LOAD_LINES.triggers
        && page.action_areas.is_empty()
        && repeater_measured
        && columns_measured
}

/// The extensions of the load lines `object`: none, or one of another app than the lines' with exactly OnOpenPage and
/// OnAfterGetRecord, which gives columns of the lines a `Visible` of its own (a property they did not declare) and adds fields
/// to the repeater, each bound to a variable of the extension or to a field of Rec, with no trigger and no other property than
/// `LOAD_LINES_ADDED_COLUMN_PROPERTIES`, the `Visible` from the extension's code. The probe's extension adds no action and no
/// part.
fn lines_extension_measured(engine: &Engine, object: usize) -> bool {
    let objects = &engine.program.objects;
    let Some(page) = objects[object].page.as_ref() else {
        return false;
    };
    match page.extensions.as_slice() {
        [] => page.ext_triggers.is_empty() && page.controls.iter().all(|c| c.owner.is_none()),
        [extension] => {
            let mut triggers: Vec<&str> = page
                .ext_triggers
                .iter()
                .filter(|(_, e, _)| e == extension)
                .map(|(n, _, _)| n.as_str())
                .collect();
            triggers.sort_unstable();
            let repeater = page.controls.iter().position(|c| c.kind == ir::ControlKind::Repeater);
            objects[*extension].app != objects[object].app
                && page.ext_triggers.len() == triggers.len()
                && triggers == LOAD_LINES_EXTENSION_TRIGGERS
                && page.controls.iter().all(|c| match c.owner {
                    None => c.props.iter().all(|(_, v)| match v {
                        ir::PropVal::Ext(e, _) => e == extension,
                        _ => true,
                    }),
                    Some(owner) => {
                        owner == *extension
                            && c.kind == ir::ControlKind::Field
                            && c.parent.is_some()
                            && c.parent == repeater
                            && matches!(c.binding, ir::Binding::Var(_) | ir::Binding::Field(_))
                            && c.triggers.is_empty()
                            && c.ext_triggers.is_empty()
                            && c.props.iter().all(|(n, v)| {
                                if n == "autoformattype" {
                                    // 2 is measured on a column bound to a variable only.
                                    return matches!(v, ir::PropVal::Lit(l)
                                        if l.trim() == "0"
                                            || l.trim() == "2" && matches!(c.binding, ir::Binding::Var(_)));
                                }
                                LOAD_LINES_ADDED_COLUMN_PROPERTIES.contains(&n.as_str())
                                    && (n != "visible" || matches!(v, ir::PropVal::Routine(_)))
                            })
                    }
                })
        }
        _ => false,
    }
}

/// The part's page in corpus PR 2006: a ListPart over a table (the page's own part) or a CardPart over a temporary table (the
/// extension's), with no code of its own, no extension and no action, and only fields bound to Rec that declare no property but
/// ApplicationArea (the ListPart's in one repeater). The table itself is a normal one in both (77676 "XA ModVarPR Line" declares
/// no TableType, and `TableType = Normal` is the same type): the CardPart's records are temporary through the page's
/// SourceTableTemporary only. The load probe's plain Chart (78833) is this ListPart, added by an extension.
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

/// A field of corpus PR 2006's parts: bound to a field of Rec, no property but ApplicationArea, no trigger.
fn field_measured(c: &ir::Control) -> bool {
    matches!(c.binding, ir::Binding::Field(_))
        && c.triggers.is_empty()
        && c.ext_triggers.is_empty()
        && c.props.iter().all(|(name, _)| name == "applicationarea")
}

/// Whether control `idx` of the ListPart `object` is a column corpus PR 2006 reads (Capacity: a field of its repeater,
/// `part_page_measured` holds for the rest).
fn column_measured(engine: &Engine, object: usize, idx: usize) -> bool {
    engine.program.objects[object]
        .page
        .as_ref()
        .and_then(|p| p.controls.get(idx))
        .is_some_and(|c| c.kind == ir::ControlKind::Field)
}
