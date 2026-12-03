//! The page with code of al-runner issue 8434: page 97492 or 97493 of ListNewLineFactboxesCode.al (corpus pull request 1454,
//! merged, not pinned yet), with its table, its three CardPart FactBoxes (one enqueues a page background task), the tables
//! they read and the codeunits they call, all line for line (`code_inserted_pinned.rs` `coded_code`). The probe measures it on
//! Business Central 29.1 (11 of 11 green), under the assumption `list-new-line-coded-factboxes` until a bump pins it. Opened
//! by a Page.RunModal statement on a record filtered to one group, on an empty view (:1401-1476):
//! - the open runs the parts' OnAfterGetCurrRecord on the blank record (`open=P.OPEN;W.AGCR();`), `coded_open_on_empty_view`;
//! - the first SetValue after `New()` runs it again, before the validation (`setname=W.AGCR();T.VN(Station);...`),
//!   `coded_line_before_set_value`;
//! - the validation lands on the row as on the FactBox host (`code_inserted_cell`), and its refresh reads the row twice in a
//!   secondary key and once in the primary key, then the parts (`P.AGR(Station/);P.AGR(Station/);R.AGR(Station/0);
//!   W.AGCR(Station/s);W.DONE(K2);`, :1407 against :1445), `coded_refresh`;
//! - up to two later SetValues whose validation saves the row and calls `CurrPage.Update(false)` refresh the same way
//!   (:1407 `setvalue`, :1539 the value already there, :1576 a second one), then `OK()` runs nothing (`ok=`).
//!
//! Any other page, or other code, keeps main's way (`coded_page`). The table may have manual subscribers nobody binds
//! (:255-274, :1592 binds one: refused). A row before the line (:1477), an error in the validation (:1499), a Value before any
//! Name (:1553) and every other call are refused.
//!
//! The reporter's repro of the issue (ListNewLineFactboxesRepro.al, corpus pull request 1517, open: its own page, table,
//! parts and codeunits, line for line, `CodedObjects::Repro`) runs the same way under the assumption
//! `list-new-line-coded-factboxes-repro`, opened and driven only as it is measured: the open and the view above, `New()`, the
//! Name SetValue that lands, one Value SetValue and `OK()` (:611-683).
//!
//! The page with code of al-runner issue 8434 (assumption `list-new-line-coded-factboxes`, corpus
//! pull request 1454, merged, not pinned yet): the probe's pages 97492/97493, their table, three
//! CardPart FactBoxes (one enqueues a page background task), the tables they read and the codeunits
//! they call, line for line (`coded_code` in `code_inserted_pinned.rs`), opened by a Page.RunModal
//! statement on an empty view; or the reporter's repro's page with its objects
//! (`CodedObjects::Repro`, assumption `list-new-line-coded-factboxes-repro`, noted at the open with
//! the assumption every step runs under, `coded_assume`), driven only by the calls its test makes
//! (one later SetValue, then OK). Its facts are `coded_page` (`Triggers::Coded` of
//! `code_inserted_new_line.rs`, which owns the landing and the calls after it); the open lets the
//! parts read the blank record (`coded_open_on_empty_view`, by `sync_parts_at_list_open`), the first
//! SetValue after `New()` lets them read the new line before the validation
//! (`coded_line_before_set_value`, by `test_page_op_held` and `test_control_op_held`), which must
//! then land (`coded_must_have_landed`); the refresh after the landing and after up to two later
//! SetValues reads the row once more in another key than the primary key and spends the reads-done
//! mark (`coded_refresh`, by `code_inserted_refresh`), and the code between the save and the update
//! may write other tables and the row itself (`coded_rows`, read by `view_kept`). A read of a page
//! background task of its parts on a table the test session changed and has not committed is refused
//! (`bg_watched_read` in `background.rs`, by `record_op`).
//!
//! A page of their shape with other code (`coded_extra_shape`, `CodedObjects::Extra`; al-runner issue 8826) takes the same
//! steps under the assumption `list-new-line-extra-code-coded` (ListNewLineExtraCodeCodedPage.al, corpus pull request 1537,
//! open, 7 of 7 green on BC 29.1 in 3 runs). Its page, controls, actions and three parts equal the cells' in every fact but
//! their code (`coded_extra_shape`, `coded_extra_parts`), or with a SourceTableView that only sorts (issue 9603, corpus pull
//! request 1679, `coded_view_sorted`); an OnOpenPage that wrote, or a record handed to the open in a
//! secondary key or an ad hoc sort order, keeps main's way, a part that writes at the open is refused
//! (`coded_open_on_empty_view`); only a first SetValue whose control saves and whose table field inserts
//! takes the steps (`coded_write_may_land`). Then its SaveRecord under the effect gate (`extra_code_coded_cell`), nothing
//! between the save and the Update but a modify of the row through another record, or of a row of another table stored before
//! the open (issue 9605, corpus pull request 1678, `extra_coded_between_kept`), its
//! refresh reading the row as stored first and refusing a trigger that writes (:773), its worker's reads through the query
//! cache (`bg_drain`), then one SetValue of a control without code and `OK()` (`FactboxStep::CodedExtraTyped`). A row before
//! the line (:821) and a table with record triggers (:839) keep main's way.
//! Its page may have manual subscribers none of which is bound (issue 8842, corpus pull request 1541). A subscriber bound
//! later drops calls that do not continue the measured steps to main's way; a landing call, a later call and SaveRecord or
//! Update while it remains bound are refused (`coded_line_before_set_value`, `coded_extra_shape`).
//! After the landing, one SetValue of a control with code of its own (`extra_value_control`, issue 8843) saves and updates
//! as the probe's Value does (`FactboxStep::CodedTyped`): into a control with a TableRelation only a value stored as typed
//! (`coded_typed_begins`), its save under the effect gate with Rec's view as the SetValue found it and only inserted rows of
//! other tables written since its later-step stamp, whose mark also starts before the table field's OnValidate, and no row of
//! the page's table written there (`extra_code_typed_save` in `code_inserted_extra.rs`). The field's own OnValidate may
//! therefore set a field or log into another table, but not write the page's table (issue 8848). At `Update(false)` the row
//! and Rec may both have changed since the save (issue 8849, `SavedView::rec_free`, corpus pull request 1542); `Update(true)`
//! keeps Rec and the writes as saved (`update_after_code_inserted_save`).
//! A page of that shape may also carry the properties a real page has (issue 9602, corpus pull request 1682,
//! `PropertyKinds::Wide`, the section at the end of this file).

use super::code_inserted_joined_beside::{JoinedBeside, JoinedCue};
use super::pinned_shape::{TestCall, boolean_variable_prop};
use super::state::{CodedLine, FactboxStep};
use super::*;
use al_builtins::assumptions::assume;
use al_builtins::builtin_id::ids;
use al_builtins::page_op::PageMethod;

const CODED_EXTRA_BOUND_SUBSCRIBER: &str =
    "a call on a List page of the page-with-code shape while a subscriber of the page is bound (not measured)";

/// A step of the page with code `st` runs under the assumption of the objects it showed at its open (`CodedObjects`).
pub(super) fn coded_assume(st: &St) {
    assume(st.borrow().coded_objects.assumption());
}

impl Session {
    /// Whether page `st` is the page with code: the probe's objects line for line (`coded_code`), shown as the probe shows
    /// them: Rec stored; no subscriber to the page or its table but manual ones (:255-274; whether one is bound matters only
    /// from the landing on, where `no_active_subscriber` refuses it, :1592); its three parts shown, each over the host's
    /// table, stored, not marked and filtered by its link only (`coded_part`).
    pub(super) fn coded_page(&self, st: &St) -> Result<bool, Signal> {
        if !self.has_source(st) {
            return Ok(false);
        }
        let manual_only = |object: usize| self.engine().events.manual_subscribers_of(object).is_some();
        let rec = self.page_rec(st);
        let table = rec.borrow().table as usize;
        let parts = st.borrow().parts.clone();
        if !(!rec.borrow().temporary
            && manual_only(st.borrow().object as usize)
            && manual_only(table)
            && st.borrow().hidden_parts.is_empty()
            && parts.len() == 3)
        {
            return Ok(false);
        }
        for (_, part) in &parts {
            if !self.coded_part(st, part)? {
                return Ok(false);
            }
        }
        Ok(self.coded_code(st).is_some() || self.coded_extra_shape(st)?)
    }

    /// Whether host `st`, whose code is not the probe's or the repro's, has the shape of the pages of
    /// ListNewLineExtraCodeCodedPage.al's cells (`CodedObjects::Extra`), every fact by equality with them (review of al-runner
    /// PR 8834, 21:06Z; the repro page :300-409 and the logging page :481-604):
    /// - the page: a List page with no page extension, and no subscriber but manual ones none of which is bound
    ///   (ListNewLineExtraCodeCodedPageSubscriber.al:492, :507; a bound one, :537, and an automatic one, :523, run at each
    ///   modify of the page and keep main's way; one bound later refuses only the measured steps it would continue:
    ///   `coded_line_before_set_value` and this predicate at SaveRecord and Update), that declares only PageType,
    ///   SourceTable, AutoSplitKey (as true), ApplicationArea and UsageCategory (`pinned_property`: no SourceTableView,
    ///   so the view is in the primary key), or also a SourceTableView that only sorts, ascending (`coded_sorting_view`,
    ///   issue 9603), and exactly the triggers OnOpenPage, OnAfterGetRecord and OnDeleteRecord; a
    ///   table without OnModify and OnRename (`no_save_trigger`; OnInsert and OnDelete measured by
    ///   ListNewLineExtraCodeCodedTableTriggers.al);
    /// - its controls: a repeater without a property; fields of Rec or of a variable with no property but ApplicationArea,
    ///   Editable as false and, on a control the later SetValue may write (`later_value_field`), a TableRelation
    ///   (ListNewLineExtraCodeCodedSecondSetValue.al:859), or on the landing control (`coded_landing_related_field`, issue
    ///   9604), and no trigger but OnValidate; actions with no property but
    ///   ApplicationArea and no trigger but OnAction; three part controls (`coded_extra_parts`).
    pub(super) fn coded_extra_shape(&self, st: &St) -> Result<bool, Signal> {
        Ok(self.coded_extra_shape_as(st, PropertyKinds::Plain)?
            || self.coded_extra_shape_as(st, PropertyKinds::Wide)?)
    }

    /// `coded_extra_shape` with the properties `kinds` takes: the cells' plain ones, or also the kinds of
    /// ListNewLineExtraCodeCodedPageProperties.al (the section at the end of this file, issue 9602).
    pub(super) fn coded_extra_shape_as(&self, st: &St, kinds: PropertyKinds) -> Result<bool, Signal> {
        let wide = kinds == PropertyKinds::Wide;
        let plain_joined = kinds == PropertyKinds::PlainJoined;
        let page_object = st.borrow().object as usize;
        let unextended = page_of(&self.engine(), st).extensions.is_empty();
        let active = self.has_bound_subscriber(page_object);
        if active {
            let s = st.borrow();
            if s.coded_objects == super::state::CodedObjects::Extra
                && matches!(
                    s.coded_line,
                    CodedLine::EmptyOpen | CodedLine::LineRead | CodedLine::Landed | CodedLine::Failed
                )
            {
                return unsupported(CODED_EXTRA_BOUND_SUBSCRIBER);
            }
            return Ok(false);
        }
        if !(self.is_list_page(st) && unextended && self.no_save_trigger(st)) {
            return Ok(false);
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let properties = &engine.program.objects[object].properties;
        let split = properties
            .iter()
            .any(|(n, v)| n.eq_ignore_ascii_case("AutoSplitKey") && v.trim().eq_ignore_ascii_case("true"));
        let page = page_of(&engine, st);
        let mut triggers: Vec<&str> = page.triggers.iter().map(|(n, _)| n.as_str()).collect();
        triggers.sort_unstable();
        let host_triggers = triggers == ["onaftergetrecord", "ondeleterecord", "onopenpage"];
        let table = self.table(&self.page_rec(st))?;
        // The table as declared: `Session::table` adds Rec's ad hoc sort order to its keys.
        let base = engine
            .tables
            .get(table.object as usize)
            .and_then(Option::as_ref)
            .unwrap_or(&table);
        // Under `PropertyKinds::Wide` the sorted view only as the cells of corpus pull request 1761 (merged at 7242f67a, not
        // pinned yet, issue 9835) and 1782 (merged at 1d66db52, not pinned yet) measure it, on one field (the shape of
        // ListNewLineExtraCodeCodedSortedView.al :976):
        // - ListNewLineExtraCodeCodedSortedViewPageProperties.al :1318-:1374, the host pages of
        //   ListNewLineExtraCodeCodedPageProperties.al with the view added;
        // - ListNewLineExtraCodeCodedSortedViewPagePropertiesRelation.al :587-:661 and :1197-:1274, a related landing or later
        //   control in the shapes the related arms below take;
        // - ListNewLineExtraCodeCodedSortedViewPagePropertiesFieldRelation.al :444-:503, the landing control's table field with
        //   its own relation.
        // A host page there carries `SORTED_WIDE_PAGE` whole (:1318, :1332 and every relation page) or none of it (:1346,
        // :1360, :1374), and each related control carries its whole `RELATED_WIDE` set on a page with the whole
        // `SORTED_WIDE_PAGE`, or the later control its Editable variable alone (`later_editable_variable_alone`); any
        // other part of the set keeps main's way (the neighbors
        // NewLine_SortedViewPagePropertiesLandingRelationWithOnlyAToolTip,
        // NewLine_SortedViewLandingRelationPageWithOnlyACaption and the five of
        // tests/neighbors/10023-sorted-relation-editable). The control, action and part
        // properties of a control without a TableRelation are taken one by one under the view as `coded_wide_control_prop`
        // takes them without it (review of al-runner PR 9617), each in the value form the cells give it; the neighbor
        // NewLine_SortedViewControlPropertiesLandingWithOnlyAToolTip (BC 29.1, 3 runs of 3) runs so. A view on two fields
        // keeps main's way (NewLine_SortedViewOnTwoFieldsWithEveryPropertyKind).
        let wide_sorting = |p: &(String, String)| Self::coded_sorting_view_fields(p, base) == Some(1);
        let sorted_wide = wide && properties.iter().any(&wide_sorting);
        let page_set: Vec<String> = {
            let mut set: Vec<String> = properties
                .iter()
                .filter(|p| Self::coded_wide_page_property(p))
                .map(|(n, _)| n.to_ascii_lowercase())
                .collect();
            set.sort_unstable();
            set
        };
        let related_page = page.controls.iter().any(|c| c.prop("tablerelation").is_some());
        // The sorted page without the page properties, with a control with a TableRelation and the literal pair beside it:
        // ListNewLineExtraCodeCodedSortedViewLiteralRelation.al (corpus pull request 1901, open, LT NT8 and LT NT9) measures
        // 1679's landing and later relation pages so, every other property plain and the parts the cells' (review of al-runner
        // PR 10040, 2026-12-03 12:36Z), and its landing page with its six facts in any set, as its other sections,
        // ListNewLineExtraCodeCodedSortedViewLiteralRelationCombined.al (corpus pull request 1909, open) and
        // ListNewLineExtraCodeCodedSortedViewLiteralRelationSets.al (corpus pull request 1915, open) measure them
        // (`sorted_bare_extras_measured`). Any
        // other wide property there keeps main's way.
        let sorted_bare_literal = sorted_wide
            && page_set.is_empty()
            && related_page
            && page.controls.iter().any(Self::carries_literal)
            && self.sorted_bare_extras_measured(st, &engine, object, page, &table)?;
        // The parts of the page of ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al (corpus pull request 1845,
        // merged at 1361918c, not pinned yet, :178-:274) are plain and its FactBoxes (`PartsFit::RelationSix`), as
        // `sorted_relation_six_page` requires of the rest of the page.
        let sorted_parts_six =
            sorted_wide && self.coded_extra_parts(st, PropertyKinds::Plain, PartsFit::RelationSix)?;
        let joined_beside = if wide { self.coded_joined_beside(st)? } else { None };
        let six_actions = JoinedBeside::relation_six_actions(joined_beside);
        let has_view = engine.object_facts[object].has_source_table_view;
        let controls = page.controls.iter().all(|c| {
            let wide_prop = |place: Place, k: &str, v: &ir::PropVal| {
                wide && Self::coded_wide_control_prop(&engine, object, place, k, v)
            };
            let joined_prop = |place: Place, k: &str, v: &ir::PropVal| {
                plain_joined
                    && matches!(place, Place::HostAction)
                    && k == "visible"
                    && Self::joined_visible(&engine, object, v)
            };
            let props = |allowed: &[&str], place: Place| {
                c.props.iter().all(|(k, v)| {
                    (allowed.contains(&k.as_str()) && Self::plain_prop(k, v))
                        || wide_prop(place, k, v)
                        || joined_prop(place, k, v)
                })
            };
            let triggers = |allowed: &str| c.triggers.iter().all(|(n, _)| n == allowed);
            // A promoted actionref (:1346) declares nothing of its own.
            let action_ref = c.action_ref.is_none()
                || (wide && c.kind == ir::ControlKind::Action && c.props.is_empty() && c.triggers.is_empty());
            let own = c.owner.is_none() && c.ext_triggers.is_empty() && c.run_object.is_none() && action_ref;
            // A TableRelation only on a control the later SetValue may write (ListNewLineExtraCodeCodedSecondSetValue.al:859,
            // the Rel page; review of al-runner PR 8847, 01:00Z): a control without code keeps main's way, and so does a table
            // field with an OnValidate of its own (the #8847 final clause). Under `PropertyKinds::Wide` only the relations
            // ListNewLineExtraCodeCodedPagePropertiesRelation.al (corpus pull request 1737, merged at 8b14db4a, not pinned yet) measures, each with only the
            // properties its cells set on it (`RELATED_WIDE`); the :859 shape there is its neighbor and keeps main's way
            // (review of al-runner PR 9617, 2026-11-30 09:18Z).
            let related = c.prop("tablerelation").is_some();
            let related_wide = |measured: &[&str]| {
                !wide
                    || (c.props.iter().all(|(k, _)| {
                        matches!(k.as_str(), "applicationarea" | "tablerelation") || measured.contains(&k.as_str())
                    }) && (!sorted_wide
                        || measured.iter().all(|m| c.prop(m).is_some())
                        || sorted_bare_literal))
            };
            // On the sorted page with the page properties the later control may instead carry `Editable = <a variable of
            // the page>` alone of `RELATED_WIDE.1`: ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationEditable.al
            // (corpus pull request 1846, merged at b622b2ca, not pinned yet, al-runner issue 10023) measures it with the
            // 2/1 relation of corpus pull request 1761 (:451-:528) and with three field and three const conditions
            // (:1076-:1153). Lookup and the ToolTip, the Editable expression with Lookup or with the ToolTip, none of the
            // set, and an Editable comparison alone are the neighbors (tests/neighbors/10023-sorted-relation-editable).
            let later_editable_variable_alone = sorted_wide
                && c.props
                    .iter()
                    .all(|(k, _)| matches!(k.as_str(), "applicationarea" | "tablerelation" | "editable"))
                && boolean_variable_prop(&engine.program, object, c, "editable").is_some();
            own && match c.kind {
                ir::ControlKind::Repeater => props(&[], Place::HostRepeater) && c.triggers.is_empty(),
                // A read-only control bound to an element of an array of the page has only its setter (issue 9655), and
                // only the property sets the cells give it, by equality (review of al-runner PR 9693, 2026-12-01 04:39Z):
                // ApplicationArea and Editable = false always, a CaptionClass (:691, :789) or not (:705), and a ToolTip only
                // with a CaptionClass (:775, :803); on the thirty-element array both on every control (:859). A ToolTip
                // without a CaptionClass and the thirty-element controls without ToolTips are the neighbors (SetNeighbors.al).
                ir::ControlKind::Field if wide && Self::coded_array_element_binding(&engine, object, c) => {
                    let has = |k: &str| c.prop(k).is_some();
                    let thirty =
                        Self::coded_array_element(&engine, object, c).is_some_and(|e| e.size == THIRTY_ELEMENTS);
                    c.props.iter().all(|(k, v)| match k.as_str() {
                        "applicationarea" | "tooltip" => matches!(v, ir::PropVal::Lit(_)),
                        "editable" => lit(v, "false"),
                        "captionclass" => wide_prop(Place::HostField, k, v),
                        _ => false,
                    }) && has("applicationarea")
                        && has("editable")
                        && (!has("tooltip") || has("captionclass"))
                        && (!thirty || has("tooltip"))
                        && triggers("__sourceset")
                }
                ir::ControlKind::Field => {
                    matches!(c.binding, ir::Binding::Field(_) | ir::Binding::Var(_))
                        && props(&["applicationarea", "editable", "tablerelation"], Place::HostField)
                        && triggers("onvalidate")
                        // The literals only on a control bound to a field of Rec, with or without an OnValidate of its own
                        // (ListNewLineExtraCodeCodedLiteralPropertiesValidate.al:294, :871-:913, corpus pull request 1754, merged at 00ce4f82; review of
                        // al-runner PR 9666, 2026-11-30 09:17Z): a variable's control keeps main's way, and so does a control
                        // with a TableRelation, which no cell gives a literal (LiteralRelationNeighbors.al; review of al-runner
                        // PR 9666, 2026-12-01 04:39Z). On a page with a sorted view too:
                        // ListNewLineExtraCodeCodedSortedViewLiteralProperties.al (corpus pull request 1847, merged at 53be43f8,
                        // not pinned yet, al-runner issue 10024) measures each literal shape of the two files with the view
                        // (:855-:897, :1891-:1933) and on the view's page with the page properties (:2591-:2647); a related
                        // control with a literal there is the
                        // neighbor NewLine_SortedViewPagePropertiesLaterRelationWithLiteralEditableTrueNotWritten. Each control
                        // only in a set the cells give one control (`measured_literal_set`).
                        && (!Self::carries_literal(c)
                            || (matches!(c.binding, ir::Binding::Field(_)) && !related && Self::measured_literal_set(c)))
                        && (!related
                            || (!wide && Self::coded_related_value_field(&engine, c, &table))
                            || (Self::coded_landing_related_field(&engine, c, &table) && related_wide(RELATED_WIDE.0))
                            // Under the page properties only the relation of
                            // ListNewLineExtraCodeCodedPagePropertiesRelation.al:1164-:1241, 2/1 by key links; the other
                            // counts are measured on the plain page only (review of al-runner PR 9739, 2026-12-01 04:45Z;
                            // the neighbor NewLine_LaterSetValueRelationThreeFieldThreeConstWithPageProperties), with no
                            // SourceTableView: ListNewLineExtraCodeCodedSortedViewRelation.al:1175-:1252 (corpus pull request
                            // 1679) measures the sorted view with the exact relation only (review of al-runner PR 9739,
                            // 2026-12-01 19:22Z; the neighbor NewLine_LaterSetValueRelationThreeFieldThreeConstWithSortedView).
                            // On the sorted page with the page properties also `SORTED_WIDE_RELATION` (al-runner issue 10022),
                            // on the page of its cells only: the page properties, the later control's set, the page's
                            // controls slot by slot (`sorted_relation_six_page`) and its parts the probe's (`sorted_parts_six`).
                            || (Self::later_relation_counts(&engine, c, &table).is_some_and(|counts| {
                                counts == KEY_LINK_RELATION
                                    || !(wide || has_view)
                                    || (sorted_parts_six
                                        && Self::sorted_relation_six_page(&engine, object, page, &table, c, six_actions)
                                        && counts == SORTED_WIDE_RELATION)
                            }) && (related_wide(RELATED_WIDE.1) || later_editable_variable_alone)))
                }
                ir::ControlKind::Action => props(&["applicationarea"], Place::HostAction) && triggers("onaction"),
                ir::ControlKind::ActionGroup => wide && props(&[], Place::HostActionGroup) && c.triggers.is_empty(),
                ir::ControlKind::Part => c.triggers.is_empty(),
                _ => false,
            }
        });
        // One array of the page is shown, as on every cell's page: by one control (:691-:803), or the thirty-element array by
        // Extra[1] to Extra[19], each once (:859). Two controls of one element, two arrays, and one element of the
        // thirty-element array alone are the neighbors (SetNeighbors.al).
        let array_whole = {
            let elements: Vec<ArrayElement> = page
                .controls
                .iter()
                .filter(|c| c.kind == ir::ControlKind::Field)
                .filter_map(|c| Self::coded_array_element(&engine, object, c))
                .collect();
            let mut indexes: Vec<i32> = elements.iter().map(|e| e.index).collect();
            indexes.sort_unstable();
            elements.first().is_none_or(|first| {
                elements.iter().all(|e| e.array == first.array)
                    && if first.size == THIRTY_ELEMENTS {
                        indexes.into_iter().eq(THIRTY_SHOWN)
                    } else {
                        elements.len() == 1
                    }
            })
        };
        let pinned = properties.iter().all(|p| {
            super::code_inserted_new_line::pinned_property(p)
                || (kinds == PropertyKinds::Plain && Self::coded_sorting_view(p, base))
                || (wide && (Self::coded_wide_page_property(p) || wide_sorting(p)))
        });
        let sorted_wide_sets = !sorted_wide
            || page_set == SORTED_WIDE_PAGE
            || (page_set.is_empty() && (!related_page || sorted_bare_literal));
        // The literal controls (`carries_literal`) only in the compositions their cells measure (review of al-runner PR 9666,
        // 2026-12-02): one such control with Editable = true, Style = None, both, or Visible = false alone (:840, :854, :868,
        // and 1852 :559-:615), or the two of ListNewLineExtraCodeCodedLiteralProperties.al :826 (Editable = true with Style =
        // None, and Visible = false with Editable = true; 1852 :629); beside a control with a TableRelation only Editable =
        // true with Style = None (ListNewLineExtraCodeCodedLiteralPropertiesBesideRelation.al, corpus pull request 1857,
        // :577-:651 and :1176-:1253); beside none of `coded_beside_unmeasured` (an array-element control, a cue-group part, a
        // FactBox that enqueues its task through a procedure, corpus pull request 1695), no FactBox with an
        // OnPageBackgroundTaskError, which the part gate takes too but no literal cell measures (review of al-runner PR 9666,
        // 2026-12-03 12:36Z), and no action whose Visible joins two comparisons (`joined_visible`), which no literal cell has
        // either (review of al-runner PR 9666, 2026-12-03 17:39Z). Where they stand among the
        // controls is free: ListNewLineExtraCodeCodedPagePropertiesLiteralKinds.al (corpus pull request 1871, merged at 38dee04e, not pinned yet) measures
        // them before the landing control (:6374, :7659), right after the Value control (:6388, :7687), before it (:6416, and on
        // each page with one property kind :1105-:1469), after the last control (:7673), split between the first and the last
        // slot (:6402, :7701), and the Remark pair beside a TableRelation in those slots (:9213-:9243, :10253-:10281), with the
        // reads of 1692; ListNewLineExtraCodeCodedSortedViewPagePropertiesLiteralKinds.al (corpus pull request 1872, merged at
        // cb79aaaf, not pinned yet)
        // measures the same slots on the sorted pages (:6423-:6465, :7728-:7784, and on each sorted page with one property kind
        // :1115-:1479). Other compositions are the
        // neighbors NewLine_TwoLiteralControlsInAnotherPairing, NewLine_LiteralVisibleFalseAndEditableTrueAloneOnOneControl,
        // NewLine_LiteralControlBesideAnArrayElementControl, NewLine_LiteralControlBesideACueGroupPart,
        // NewLine_LiteralControlBesideAFactBoxEnqueuingThroughAProcedure, NewLine_LiteralControlBesideAFactBoxWithATaskErrorTrigger
        // and NewLine_LiteralControlBesideAJoinedVisibleAction.
        let beside_unmeasured = Self::coded_beside_unmeasured(&engine, st);
        let joined_page = Self::coded_joined_visible_page(&engine, st);
        let literal_controls: Vec<&ir::Control> = Self::literal_controls(page).collect();
        let literal_sets: Vec<Option<LiteralSet>> = literal_controls.iter().map(|c| Self::literal_set(c)).collect();
        use LiteralSet::{Editable, EditableStyle, Hidden, HiddenEditable, Style};
        let literal_composition_measured = match literal_sets.as_slice() {
            [] => true,
            sets => {
                let measured = matches!(
                    sets,
                    [Some(EditableStyle | Editable | Style | Hidden)] | [Some(EditableStyle), Some(HiddenEditable)]
                );
                // Beside a control with a TableRelation 1857 measures only the Remark pair without a trigger of its own
                // (ListNewLineExtraCodeCodedLiteralPropertiesBesideRelation.al:305), beside 1737's relations on the control
                // (:293), whose table field has no relation of its own (:32) (the neighbors
                // NewLine_LiteralControlWithItsOwnOnValidateBesideALandingRelation,
                // NewLine_LiteralControlBesideALandingFieldWithItsOwnRelation and
                // NewLine_LiteralEditableTrueAloneBesideALandingRelation, which BC 29.1 shows and saves, 3 runs of 3). On the
                // sorted page, with the page properties or without, ListNewLineExtraCodeCodedSortedViewLiteralRelation.al (corpus
                // pull request 1901, open) measures the same pair beside 1761's and 1679's landing and later relations (review of
                // al-runner PR 10040, 2026-12-03 12:36Z), always with the controls before and after it as there, right after
                // Note and Mark after the landing control and right before the Value control (`sorted_literal_slot_measured`),
                // with the page properties only with the controls, actions and parts its pages carry
                // (`sorted_wide_literal_extras_measured`); in another slot or layout beside a TableRelation on the sorted page
                // it keeps main's way.
                let sorted_extras = !(related_page && has_view)
                    || page_set.is_empty()
                    || self.sorted_wide_literal_extras_measured(st, &engine, object, page)?;
                let relation_composition_measured = !related_page
                    || (matches!(sets, [Some(EditableStyle)])
                        && literal_controls.iter().all(|c| c.triggers.is_empty())
                        && (!has_view
                            || literal_controls.iter().all(|c| {
                                Self::sorted_literal_slot_measured(&engine, object, &page.controls, &table, c)
                            }))
                        && sorted_extras
                        && !page.controls.iter().any(|c| {
                            c.prop("tablerelation").is_some() && Self::coded_field_has_relation(&engine, c, &table)
                        }));
                measured
                    && relation_composition_measured
                    && !beside_unmeasured
                    && !Self::coded_task_error_part(&engine, st)
                    && !joined_page
            }
        };
        // A joined Visible (`joined_visible`) only on the pages its cells measure (1720, 1809, 1853): beside no array-element
        // control, no cue-group part, no FactBox enqueuing through a procedure and no control with a TableRelation (review of
        // al-runner PR 9735, 2026-12-02; the
        // neighbors NewLine_ActionVisibleJoinedBesideAnArrayElementControl, NewLine_ActionVisibleJoinedBesideACueGroupPart
        // NewLine_ActionVisibleJoinedBesideAFactBoxEnqueuingThroughAProcedure and
        // NewLine_ActionVisibleJoinedBesideALandingControlWithATableRelation, which BC 29.1 shows and saves, 3 runs of 3;
        // the check takes any control with a TableRelation, the landing one of the last neighbor among them). The pages of
        // ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (corpus pull request 1908, open) are
        // the exception, each by equality with one shape of each fact (`coded_joined_beside`, :602-:2275 and :3090-:3245), and
        // the pages of its corpus follow-up (not yet opened), one fact moved on an `and` page and on an `or` page each
        // (ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBesideShapes.al :38-:2711); another shape of
        // those facts keeps this refusal (the neighbors of tests/neighbors/10169-joined-beside).
        let joined_alone = !(joined_page && (related_page || beside_unmeasured)) || joined_beside.is_some();
        drop(engine);
        Ok(split
            && pinned
            && sorted_wide_sets
            && literal_composition_measured
            && joined_alone
            && host_triggers
            && controls
            && array_whole
            && self.coded_extra_parts(st, kinds, PartsFit::Cells)?)
    }

    /// Whether page property `(name, value)` of a host of the page-with-code shape is a SourceTableView that only sorts, as
    /// the cells of ListNewLineExtraCodeCodedSortedView.al (corpus pull request 1679, open) sort: ascending, on the second
    /// field of a two-field key, which no key begins with (:976), or on the two fields of a key, a secondary key (:1004) or
    /// the primary key written out (:1032). Descending views (:990, :1018) are measured, but `code_inserted_open` takes
    /// ascending views only. A field in no key keeps main's way (review of al-runner PR 9610, 11:38Z; the neighbor
    /// NewLine_ViewSortedOnAFieldInNoKey).
    fn coded_sorting_view(p: &(String, String), table: &al_data::TableDef) -> bool {
        Self::coded_sorting_view_fields(p, table).is_some()
    }

    /// The number of fields `coded_sorting_view` sorts on, when it takes `(name, value)`.
    pub(super) fn coded_sorting_view_fields(
        (name, value): &(String, String),
        table: &al_data::TableDef,
    ) -> Option<usize> {
        if !name.eq_ignore_ascii_case("SourceTableView") {
            return None;
        }
        let (fields, true) = crate::views::sorting_only(table, value)? else {
            return None;
        };
        let taken = match fields.as_slice() {
            [f] => {
                !table.keys.iter().any(|k| k.first() == Some(f))
                    && table.keys.iter().any(|k| k.len() == 2 && k[1] == *f)
            }
            [_, _] => table.keys.iter().any(|k| k.as_slice() == fields.as_slice()),
            _ => false,
        };
        taken.then_some(fields.len())
    }

    /// Whether host `st`, of the page-with-code shape with other code, was opened as the cells of
    /// ListNewLineExtraCodeCodedSortedView.al open theirs: a record in the primary key handed to the page
    /// (`PageState::open_handed_primary`), and Rec sorted as the page's SourceTableView (`coded_sorting_view`) sorts it, in
    /// the key it names or in the ad hoc order of its one field, ascending.
    fn coded_view_sorted(&self, st: &St) -> Result<bool, Signal> {
        if !st.borrow().open_handed_primary {
            return Ok(false);
        }
        let rec = self.page_rec(st);
        let engine = self.engine();
        // The table as declared: `Session::table` adds Rec's ad hoc sort order to its keys.
        let Some(table) = engine.tables.get(rec.borrow().table as usize).and_then(Option::as_ref) else {
            return Ok(false);
        };
        let Some(view) = engine.program.objects[st.borrow().object as usize]
            .properties
            .iter()
            .find(|p| Self::coded_sorting_view(p, table))
        else {
            return Ok(false);
        };
        let Some((fields, true)) = crate::views::sorting_only(table, &view.1) else {
            return Ok(false);
        };
        let r = rec.borrow();
        let in_key = r.adhoc.is_none() && table.keys.get(r.key).is_some_and(|k| *k == fields);
        let in_adhoc = r.adhoc.as_ref().is_some_and(|(i, f)| *i == r.key && *f == fields);
        Ok(r.ascending && r.field_descending == 0 && (in_key || in_adhoc))
    }

    /// Whether `value` of property `name` of a control is as the cells write it: ApplicationArea and a SubPageLink as written,
    /// Editable only as the literal false (the Kind column, ListNewLineExtraCodeCodedPage.al:329).
    fn plain_prop(name: &str, value: &ir::PropVal) -> bool {
        match name {
            "editable" => matches!(value, ir::PropVal::Lit(v) if v.trim().eq_ignore_ascii_case("false")),
            _ => matches!(value, ir::PropVal::Lit(_)),
        }
    }

    /// Whether the three parts of host `st` are the cells' three FactBoxes in their order (ListNewLineExtraCodeCodedPage.al
    /// :207-298, :411-479): each part control in the FactBoxes area with no property but ApplicationArea and a SubPageLink
    /// that links each field of the primary key to itself (`Session::part_linked_on_key`); each part a CardPart that declares
    /// only PageType and SourceTable, whose controls are fields with no property but ApplicationArea and no trigger, and
    /// actions with no property but ApplicationArea and no trigger but OnAction; the first part's only trigger
    /// OnAfterGetRecord, the second none, the third OnAfterGetCurrRecord, which enqueues a page background task, and
    /// OnPageBackgroundTaskCompleted, and OnPageBackgroundTaskError as well (ListNewLineExtraCodeCodedTaskError.al:135-192).
    ///
    /// Under `PartsFit::RelationSix` the parts are the FactBoxes of ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al
    /// (corpus pull request 1845, merged at 1361918c, not pinned yet, :178-:274) slot by slot (`SORTED_RELATION_SIX_PARTS`): each
    /// control with ApplicationArea, a field bound to a Text field of Rec or to an unbounded Text variable of the part, an
    /// action with an OnAction; the triggers exactly `CODED_PART_TRIGGERS`, the third enqueuing its task in its
    /// OnAfterGetCurrRecord itself (:256). Each clause keeps main's refusal with its neighbors, shapes this function takes on
    /// the plain page (review of al-runner PR 10037, 2026-12-03; BC 29.1 shows and saves, 3 runs of 3, but for the part field
    /// without ApplicationArea, which BC leaves off the page, so the read of it fails), all named
    /// NewLine_SortedViewPagePropertiesLaterRelationSixConditions...:
    /// - the controls' slots and their order: ...BesideAPartWithAnotherField, ...BesideAPartFieldOnAVariable;
    /// - ApplicationArea on each: ...BesideAPartFieldWithoutApplicationArea;
    /// - a Text field: ...BesideAnIntegerPartField; an unbounded Text variable: ...BesideAPartCodeVariable,
    ///   ...BesideAPartBoundedTextVariable;
    /// - an OnAction on an action: ...BesideAPartActionWithoutCode;
    /// - no OnPageBackgroundTaskError: ...BesideAPartWithATaskErrorTrigger;
    /// - the task enqueued in the trigger itself: ...BesideAPartEnqueuingThroughAProcedure;
    /// - the plain properties (`PropertyKinds::Plain`): ...BesideACaptionedPart, ...BesideAPartWithUpdatePropagation and
    ///   ...BesideAPartFieldWithAToolTip.
    ///
    /// A part over another table is `coded_part`'s (...BesideAPartOverAnotherTable).
    ///
    /// Under `PartsFit::InfoCaption` the parts are the cells', and the first part's page may declare a Caption too
    /// (`sorted_bare_literal` in `coded_extra_shape_as`).
    fn coded_extra_parts(&self, st: &St, kinds: PropertyKinds, fit: PartsFit) -> Result<bool, Signal> {
        let wide = kinds == PropertyKinds::Wide;
        let six = fit == PartsFit::RelationSix;
        let host_object = st.borrow().object as usize;
        let table = self.table(&self.page_rec(st))?;
        let key = table.keys[0].clone();
        let parts = st.borrow().parts.clone();
        // The cue parts of corpus pull request 1908 and its follow-up only on their pages (`cue_marks_measured`).
        let joined_cue = match wide {
            true => self.coded_joined_beside(st)?.and_then(JoinedBeside::cue),
            false => None,
        };
        let engine = self.engine();
        let page = page_of(&engine, st);
        if parts.len() != CODED_PART_TRIGGERS.len() {
            return Ok(false);
        }
        for (((idx, part), want), six_slots) in parts.iter().zip(CODED_PART_TRIGGERS).zip(SORTED_RELATION_SIX_PARTS) {
            let control = &page.controls[*idx];
            let control_ok = Self::part_linked_on_key(control, &key)
                && control.props.iter().all(|(k, v)| {
                    (matches!(k.as_str(), "applicationarea" | "subpagelink") && Self::plain_prop(k, v))
                        || (wide && Self::coded_wide_control_prop(&engine, host_object, Place::HostPart, k, v))
                });
            let part_object = part.borrow().object as usize;
            let part_page = page_of(&engine, part);
            let mut names: Vec<&str> = part_page.triggers.iter().map(|(n, _)| n.as_str()).collect();
            names.sort_unstable();
            let part_controls = part_page.controls.iter().all(|c| {
                let place = match c.kind {
                    ir::ControlKind::Group | ir::ControlKind::CueGroup => Place::PartGroup,
                    ir::ControlKind::Action => Place::PartAction,
                    _ => Place::PartField,
                };
                let props = c.props.iter().all(|(k, v)| {
                    (k == "applicationarea" && Self::plain_prop(k, v))
                        || (wide && Self::coded_wide_control_prop(&engine, part_object, place, k, v))
                });
                let own =
                    c.owner.is_none() && c.ext_triggers.is_empty() && c.run_object.is_none() && c.action_ref.is_none();
                // The repro's part shows a field of a temporary record through a read-only binding, and has an OnDrillDown
                // trigger, which no measured call runs (:1304, :1360).
                let binding = match c.binding {
                    ir::Binding::Field(_) | ir::Binding::Var(_) => true,
                    ir::Binding::Expr(r) => wide && Self::measured_expression(&engine, part_object, r),
                    _ => false,
                };
                own && props
                    && match c.kind {
                        ir::ControlKind::Field => {
                            // The read-only binding of a field of a temporary record has its setter (`__sourceset`), which
                            // only a SetValue on the part's control runs.
                            let setter = |n: &str| n == "__sourceset" && matches!(c.binding, ir::Binding::Expr(_));
                            binding
                                && c.triggers
                                    .iter()
                                    .all(|(n, _)| wide && (n == "ondrilldown" || setter(n)))
                        }
                        ir::ControlKind::Action => c.triggers.iter().all(|(n, _)| n == "onaction"),
                        ir::ControlKind::Group => wide && c.triggers.is_empty(),
                        // A cuegroup in the part (issue 9655, `coded_cue_group_part`).
                        ir::ControlKind::CueGroup => wide && c.triggers.is_empty(),
                        _ => false,
                    }
            });
            let six_slot = |c: &ir::Control| {
                use RelationSixPartSlot::*;
                c.prop("applicationarea")?;
                match (&c.kind, &c.binding) {
                    (ir::ControlKind::Field, ir::Binding::Field(f)) if text_field(&table, *f) => Some(Field),
                    (ir::ControlKind::Field, ir::Binding::Var(g)) if text_global(&engine.program, part_object, *g) => {
                        Some(Variable)
                    }
                    (ir::ControlKind::Action, _) if c.trigger("onaction").is_some() => Some(Action),
                    _ => None,
                }
            };
            let six_controls = !six
                || part_page
                    .controls
                    .iter()
                    .map(six_slot)
                    .eq(six_slots.iter().copied().map(Some));
            let properties = engine.program.objects[part_object].properties.iter().all(|p| {
                matches!(p.0.to_ascii_lowercase().as_str(), "pagetype" | "sourcetable")
                    || (wide && Self::coded_wide_part_page_property(p))
                    || (fit == PartsFit::InfoCaption
                        && want == CODED_PART_TRIGGERS[0]
                        && p.0.eq_ignore_ascii_case("caption"))
            });
            let enqueues = !want.contains(&"onaftergetcurrrecord")
                || part_page
                    .triggers
                    .iter()
                    .find(|(n, _)| n == "onaftergetcurrrecord")
                    .is_some_and(|&(_, r)| {
                        Self::routine_calls(&engine, part_object, r, &[ids::PAGE_ENQUEUEBACKGROUNDTASK_1])
                            || (!six && Self::coded_enqueue_through_procedure(&engine, part_object, r))
                    });
            // The cue marks of `coded_cue_group_part` only in the third part, the one the cells change, over no FlowField
            // (review of al-runner PR 9708, 2026-11-30 09:17Z; ReviewNeighbors.al).
            let third = want.len() == 2;
            let cue_ok = !Self::coded_cue_group_part(part_page)
                || (third
                    && !Self::binds_flow_field(&engine, part_object, part_page)
                    && Self::cue_marks_measured(&engine, part_object, part_page, joined_cue));
            if !(control_ok
                && Self::is_card_part(&engine, part_object)
                && properties
                && part_controls
                && six_controls
                && cue_ok
                && (names == want
                    || (!six && want.len() == 2 && names == [want[0], want[1], "onpagebackgroundtaskerror"]))
                && enqueues)
            {
                return Ok(false);
            }
        }
        Ok(true)
    }

    /// Whether the controls and parts of host `st`, a sorted page without the page properties with a control with a
    /// TableRelation and the literal pair beside it (`sorted_bare_literal` in `coded_extra_shape_as`), carry beyond the plain
    /// properties and the literals only the six facts the cells measure, in any set (review of al-runner PR 10040,
    /// 2026-12-03), and only on the page the cells measure them on: the LT NT8 landing page of
    /// ListNewLineExtraCodeCodedSortedViewLiteralRelation.al (corpus pull request 1901, open), its controls slot by slot,
    /// each with the plain properties and the triggers of its control there (`LANDING_LITERAL_SLOTS`,
    /// `LandingSlot::measured_shape`). The facts are a Caption on a plain control (Note, Mark, Shown and Status); a Caption on the
    /// first part's page; and a ToolTip on the landing control with the TableRelation. On that page every one of the 64 sets
    /// shows and saves the row with LT NT8's readings: 1901 measures none of them, each one alone (LT NM9, LT NP9, LT NQ9,
    /// LT NR9, LT NF9, LT NG9) and every Caption (LT NE9);
    /// ListNewLineExtraCodeCodedSortedViewLiteralRelationCombined.al (corpus pull request 1909, open) four sets (on the pages
    /// LT NK9 Lines :288, LT NL9 Lines :1031, LT NN9 Lines :1773 and LT NO9 Lines :2517);
    /// ListNewLineExtraCodeCodedSortedViewLiteralRelationSets.al (corpus pull request 1915, open) the other 52 (in the test
    /// codeunits LT QB0 Tests :2655, LT QC0 Tests :7810, LT QD0 Tests :13933 and LT QE0 Tests :20203). The controls of Rec
    /// other than the landing one are Text fields without an OnValidate of their own in the table, and the variable is an
    /// unbounded Text (1901 :1433-1439, :1805). Any other property, a fact on another page (the later-relation page LT NT9, a
    /// fifth plain control, a third action, an action without its OnAction, a plain control with Editable = false or without
    /// ApplicationArea, the variable's control without Editable = false, a plain control bound to an Integer field or to a
    /// field with its own OnValidate in the table, a bounded Text variable), and an action group or a promoted actionref,
    /// which no cell has, keep main's way: not measured this round; BC 29.1 shows and saves the row in each, 3 runs of 3
    /// (tests/neighbors/10024-sorted-literal/src/FactNeighbors.al).
    fn sorted_bare_extras_measured(
        &self,
        st: &St,
        engine: &crate::Engine,
        object: usize,
        page: &ir::Page,
        table: &al_data::TableDef,
    ) -> Result<bool, Signal> {
        let kind = |c: &ir::Control| match (&c.kind, &c.binding) {
            (ir::ControlKind::Repeater, _) => LandingSlot::Repeater,
            (ir::ControlKind::Part, _) => LandingSlot::Part,
            (ir::ControlKind::Action, _) if c.action_ref.is_none() => LandingSlot::Action,
            (ir::ControlKind::Field, ir::Binding::Var(g)) if text_global(&engine.program, object, *g) => {
                LandingSlot::Variable
            }
            (ir::ControlKind::Field, ir::Binding::Field(_)) if c.prop("tablerelation").is_some() => {
                if Self::coded_landing_related_field(engine, c, table) {
                    LandingSlot::Relation
                } else {
                    LandingSlot::Other
                }
            }
            (ir::ControlKind::Field, ir::Binding::Field(f)) if !plain_text_field(&engine.program, table, *f) => {
                LandingSlot::Other
            }
            (ir::ControlKind::Field, ir::Binding::Field(_)) if Self::carries_literal(c) => LandingSlot::Literal,
            (ir::ControlKind::Field, ir::Binding::Field(_)) if c.triggers.is_empty() => LandingSlot::Plain,
            (ir::ControlKind::Field, ir::Binding::Field(_)) => LandingSlot::Coded,
            _ => LandingSlot::Other,
        };
        // A control fills its slot only with the plain properties and the triggers of its control on LT NT8.
        let slot = |c: &ir::Control| {
            let slot = kind(c);
            if Self::fills_measured_shape(slot, c) {
                slot
            } else {
                LandingSlot::Other
            }
        };
        let measured_extra = |c: &ir::Control, k: &str, v: &ir::PropVal| {
            matches!(v, ir::PropVal::Lit(_))
                && match k {
                    "caption" => slot(c) == LandingSlot::Plain,
                    "tooltip" => slot(c) == LandingSlot::Relation,
                    _ => false,
                }
        };
        let landing_page = page.controls.iter().map(slot).eq(LANDING_LITERAL_SLOTS);
        let mut facts = false;
        for c in &page.controls {
            // No cell has an action group or a promoted actionref: the actions of every cell's page are two actions with
            // an OnAction (1901 :1750-1775, LT NT8).
            if c.kind == ir::ControlKind::ActionGroup || c.action_ref.is_some() {
                return Ok(false);
            }
            for (k, v) in &c.props {
                if !Self::slot_or_literal_prop(k, v) {
                    facts = true;
                    if !measured_extra(c, k, v) {
                        return Ok(false);
                    }
                }
            }
        }
        if facts && !landing_page {
            return Ok(false);
        }
        // On the landing page the Info part with or without the Caption on its page; the others as the cells have them.
        let fit = if landing_page {
            PartsFit::InfoCaption
        } else {
            PartsFit::Cells
        };
        self.coded_extra_parts(st, PropertyKinds::Plain, fit)
    }

    /// Whether the controls and parts of host `st`, a sorted page with the page properties with a control with a
    /// TableRelation and the literal pair beside it, carry only what LT NH7 Lines (:298-433) and LT NH8 Lines (:1059-1198) of
    /// ListNewLineExtraCodeCodedSortedViewLiteralRelation.al (corpus pull request 1901, open) carry: no promoted actionref;
    /// every control without a TableRelation with only `slot_or_literal_prop` properties, since 1901's header measures no
    /// Caption or ToolTip there; the control with the TableRelation with ApplicationArea and the whole `RELATED_WIDE` set of
    /// its page in their forms there, the landing control StyleExpr on a field of Rec with a literal ToolTip (NH7 :316-321)
    /// and the later control Editable on a Boolean variable of the page with Lookup = false and a literal ToolTip (NH8
    /// :1092-1098), not the Editable variable alone of 1846, which the gate takes elsewhere, or another Editable form; and
    /// FactBoxes whose pages carry no other property (`PropertyKinds::Plain`). Anything else keeps main's way: not measured
    /// this round; BC 29.1 shows and saves the row, 3 runs of 3 (the tests of LT QM0 Tests and LT QN0 Tests in
    /// tests/neighbors/10024-sorted-literal/src/FactNeighbors.al).
    fn sorted_wide_literal_extras_measured(
        &self,
        st: &St,
        engine: &crate::Engine,
        object: usize,
        page: &ir::Page,
    ) -> Result<bool, Signal> {
        let related = |c: &ir::Control| {
            let forms = c.props.iter().all(|(k, v)| match k.as_str() {
                "applicationarea" | "tooltip" => matches!(v, ir::PropVal::Lit(_)),
                "tablerelation" => true,
                "styleexpr" => {
                    matches!(v, ir::PropVal::Lit(s) if s.trim().starts_with("Rec.") && Self::style_name(engine, object, s))
                }
                "editable" => boolean_variable_prop(&engine.program, object, c, "editable").is_some(),
                "lookup" => lit(v, "false"),
                _ => false,
            });
            // ApplicationArea, the TableRelation and one whole set, nothing more.
            let whole = |set: &[&str]| {
                c.props.len() == set.len() + 2
                    && c.prop("applicationarea").is_some()
                    && set.iter().all(|m| c.prop(m).is_some())
            };
            forms && (whole(RELATED_WIDE.0) || whole(RELATED_WIDE.1))
        };
        let plain = page.controls.iter().all(|c| {
            c.action_ref.is_none()
                && if c.prop("tablerelation").is_some() {
                    related(c)
                } else {
                    c.props.iter().all(|(k, v)| Self::slot_or_literal_prop(k, v))
                }
        });
        Ok(plain && self.coded_extra_parts(st, PropertyKinds::Plain, PartsFit::Cells)?)
    }

    /// Whether part `part` of host `st` shows its rows as the probe's parts do: over the host's table, stored, not marked,
    /// filtered by its link on the primary key only, with no page extension and no subscriber.
    fn coded_part(&self, st: &St, part: &St) -> Result<bool, Signal> {
        if !self.has_source(part) || !self.unextended_unsubscribed(part) {
            return Ok(false);
        }
        let (host_rec, part_rec) = (self.page_rec(st), self.page_rec(part));
        let key = self.table(&host_rec)?.keys[0].clone();
        let (h, p) = (host_rec.borrow(), part_rec.borrow());
        Ok(h.table == p.table
            && !p.temporary
            && !p.marked_only
            && p.filters
                .iter()
                .all(|f| f.group == super::parts::LINK_GROUP && key.contains(&f.field)))
    }

    /// Whether every subscriber to an event of table object `table` is a manual one with no instance bound now (the probe's
    /// :255-275, which its tests do not bind but :1592).
    pub(super) fn no_active_subscriber(&self, table: usize) -> bool {
        let engine = self.engine();
        let subscribers = engine.events.manual_subscribers_of(table);
        drop(engine);
        subscribers.is_some_and(|objects| objects.iter().all(|&o| !self.is_bound_object(o)))
    }

    /// Whether a manual subscriber of `table` has an instance bound now.
    fn has_bound_subscriber(&self, table: usize) -> bool {
        let engine = self.engine();
        let subscribers = engine.events.manual_subscribers_of(table);
        drop(engine);
        subscribers.is_some_and(|objects| objects.iter().any(|&o| self.is_bound_object(o)))
    }

    /// The parts of host `st` as it opens. On the page with code opened as measured on an empty view, they run
    /// OnAfterGetCurrRecord on the blank record (:1407 `open=P.OPEN;W.AGCR();`) and the steps of the page with code begin;
    /// `false` for every other page and open.
    pub(super) fn coded_open_on_empty_view(&mut self, st: &St) -> Result<bool, Signal> {
        let line = {
            let s = st.borrow();
            s.cursor == Cursor::NewLine && s.draft && !s.dirty && !s.draft_stored && s.host.is_none()
        };
        if !(line
            && self.code_inserted_coded_open(st)?
            && self.code_inserted_coded_kind(st)?
            && self.view_row_count(st)? == 0)
        {
            return Ok(false);
        }
        let objects = self.coded_code(st).unwrap_or(super::state::CodedObjects::Extra);
        let extra = objects == super::state::CodedObjects::Extra;
        // On a page of the shape of the page with code, the cells' OnOpenPage and parts write nothing at the open
        // (ListNewLineExtraCodeCodedPage.al:379-382, :773 `OPEN;U.AGCR();`): a page whose OnOpenPage wrote keeps main's way,
        // and a part that writes while it reads the blank record is not measured, and refused (review of al-runner PR 8834,
        // 21:06Z). The cells open the page on a record in the primary key: a record handed to Page.RunModal in a secondary key
        // or an ad hoc sort order keeps main's way too (review of al-runner PR 8834, 02:53Z).
        let primary_key = {
            let rec = self.page_rec(st);
            let r = rec.borrow();
            r.key == 0 && r.adhoc.is_none()
        };
        // The cells of ListNewLineExtraCodeCodedSortedView.al open the page on a record in the primary key, and the page's
        // SourceTableView sorts the view (`coded_view_sorted`). With a related control the sorted view is measured on the
        // landing control and on the later control over a table field with code (ListNewLineExtraCodeCodedSortedViewRelation.al,
        // corpus pull request 1679, :573-647, :1175-1252); the later control over a table field without code
        // (SecondSetValue.al:859) on a sorted page is its neighbor and keeps main's way (review of al-runner PR 9610,
        // 2026-11-30 11:21Z; RelationNeighbors.al).
        let has_view = self.engine().object_facts[st.borrow().object as usize].has_source_table_view;
        let sorted_view = extra && has_view && !self.related_value_control(st) && self.coded_view_sorted(st)?;
        let measured_sort = match has_view {
            true => sorted_view,
            false => primary_key,
        };
        if extra && (self.store.change_counter() != st.borrow().open_changes || !measured_sort) {
            return Ok(false);
        }
        if sorted_view {
            assume(al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedSortedView);
        }
        st.borrow_mut().coded_objects = objects;
        coded_assume(st);
        // A page that takes the steps only with the property kinds of ListNewLineExtraCodeCodedPageProperties.al runs under
        // their assumption from its open on.
        if extra && !self.coded_extra_shape_as(st, PropertyKinds::Plain)? {
            assume(al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedPageProperties);
            if sorted_view {
                assume(al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedSortedViewPageProperties);
            }
        }
        let cue_part = Self::coded_cue_part(&self.engine(), st);
        if extra && cue_part {
            assume(al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedCueGroupPart);
        }
        if extra && Self::coded_literal_control_props(page_of(&self.engine(), st)) {
            assume(al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedLiteralProperties);
        }
        let array_element = Self::coded_array_element_page(&self.engine(), st);
        if extra && array_element {
            assume(al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedArrayElementControl);
        }
        let joined = Self::coded_joined_visible_page(&self.engine(), st);
        if extra && joined {
            assume(al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedJoinedVisible);
        }
        if extra && self.coded_joined_beside(st)?.is_some() {
            assume(al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedJoinedVisibleBeside);
        }
        let indirect_enqueue = Self::coded_indirect_enqueue_page(&self.engine(), st);
        if extra && indirect_enqueue {
            assume(al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedIndirectEnqueue);
        }
        let landing_related = if extra {
            self.landing_relation_controls(st)
        } else {
            Vec::new()
        };
        if !landing_related.is_empty() {
            assume(al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedLandingRelation);
        }
        if landing_related.iter().any(|&idx| self.landing_field_related(st, idx)) {
            assume(al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedLandingFieldRelation);
        }
        // A page that has a control of `coded_later_related_with_code` is measured only as its cells open it; one whose relation has
        // another count of conditions than those cells' (`later_relation_counts`) runs under its own entry too.
        let (later_related, later_extended) = match self.table(&self.page_rec(st)) {
            Ok(table) if extra => {
                let engine = self.engine();
                let counts: Vec<RelationCounts> = page_of(&engine, st)
                    .controls
                    .iter()
                    .filter_map(|c| Self::later_relation_counts(&engine, c, &table))
                    .collect();
                (!counts.is_empty(), counts.iter().any(|&n| n != KEY_LINK_RELATION))
            }
            _ => (false, false),
        };
        if later_related {
            assume(al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedLaterRelationCode);
        }
        if later_extended {
            assume(al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedLaterRelationConditions);
        }
        st.borrow_mut().coded_line = CodedLine::EmptyOpen;
        let before = self.store.change_counter();
        self.with_blank_landing(st, |s| s.sync_parts_at_open(st))?;
        if extra && self.store.change_counter() != before {
            st.borrow_mut().coded_line = CodedLine::Off;
            return unsupported(
                "a part of a List page of the shape of the page with code wrote the store when it read the blank record at the \
                 open (not measured)",
            );
        }
        Ok(true)
    }

    /// The test's `call` on host `st`, before it runs. After the open of `coded_open_on_empty_view`, the first SetValue of a
    /// control of the host after `New()` lets the parts read the new line first, OnAfterGetCurrRecord on the blank record (:1407
    /// `setname=W.AGCR();T.VN(Station);...`), and the validation must then land (`coded_must_have_landed`); any other call
    /// ends the steps. After a validation error before the landing (`CodedLine::Failed`) every call on the page or its parts is
    /// refused: the cell's error leaves the handler (ListNewLineExtraCodeCodedTableTriggers.al:746). On a page of their shape
    /// with other code, a call that continues the measured steps while a subscriber of the page is bound is refused: the
    /// cells bind none after the open (one runs at each modify of the page, ListNewLineExtraCodeCodedPageSubscriber.al:537).
    /// A call that ends the steps, or a first write that cannot land, instead keeps main's way.
    pub(super) fn coded_line_before_set_value(&mut self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        if call.is_some() && Self::tree_root(st).0.borrow().coded_line == CodedLine::Failed {
            return unsupported(
                "a call on a List page with code and FactBoxes after the validation of its first SetValue raised an error before \
                 the landing (not measured)",
            );
        }
        let Some(call) = call else {
            return Ok(());
        };
        let first_write = matches!(call, TestCall::Write(_))
            && matches!(
                Self::test_calls(st).as_deref(),
                Some([TestCall::Page(PageMethod::New), TestCall::Write(_)])
            )
            && {
                let s = st.borrow();
                s.cursor == Cursor::NewLine && s.draft && !s.dirty && !s.draft_stored && s.new_by_call
            };
        let landing_write = match call {
            TestCall::Write(i) if first_write => self.coded_write_may_land(st, i),
            _ => false,
        };
        let (root, _) = Self::tree_root(st);
        let bound = {
            let r = root.borrow();
            matches!(
                r.coded_line,
                CodedLine::EmptyOpen | CodedLine::LineRead | CodedLine::Landed | CodedLine::Failed
            ) && r.coded_objects == super::state::CodedObjects::Extra
                && self.has_bound_subscriber(r.object as usize)
        };
        if bound {
            let continues = {
                let line = root.borrow().coded_line;
                matches!(line, CodedLine::LineRead | CodedLine::Landed)
                    || (line == CodedLine::EmptyOpen && landing_write)
            };
            root.borrow_mut().forget_code_inserted_line();
            root.borrow_mut().coded_line = CodedLine::Off;
            if continues {
                return unsupported(CODED_EXTRA_BOUND_SUBSCRIBER);
            }
        }
        if st.borrow().coded_line != CodedLine::EmptyOpen {
            return Ok(());
        }
        match call {
            // On a page of the shape of the page with code, only a write whose validation can land as the cells' do takes the
            // steps: the control's OnValidate calls CurrPage.SaveRecord() and its table field's OnValidate inserts
            // (ListNewLineExtraCodeCodedPage.al:31-36, :318-324). Every other first write keeps main's way (review of al-runner
            // PR 8834, 21:06Z, point 1).
            TestCall::Write(_) if first_write && landing_write => {
                coded_assume(st);
                st.borrow_mut().coded_line = CodedLine::LineRead;
                self.with_blank_landing(st, |s| s.sync_parts(st))
            }
            TestCall::Write(_) if first_write => {
                st.borrow_mut().coded_line = CodedLine::Off;
                Ok(())
            }
            TestCall::Read | TestCall::Page(PageMethod::New) => Ok(()),
            _ => {
                st.borrow_mut().coded_line = CodedLine::Off;
                Ok(())
            }
        }
    }

    /// Whether the first write of control `idx` of host `st` may land as the cells' does: on the probe's and the repro's pages
    /// always (their code is compared line for line); on a page of their shape (`CodedObjects::Extra`) when the control's
    /// OnValidate calls `CurrPage.SaveRecord()` itself and the OnValidate of the table field it shows calls Insert itself
    /// (`routine_calls`). A control with a TableRelation lands only in the shape of `coded_landing_related_field`, and on a
    /// page that has such a control only that control lands (issue 9604).
    fn coded_write_may_land(&self, st: &St, idx: usize) -> bool {
        if st.borrow().coded_objects != super::state::CodedObjects::Extra {
            return true;
        }
        let landing_related = self.landing_relation_controls(st);
        if !landing_related.iter().all(|&i| i == idx) {
            return false;
        }
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let Some(control) = page_of(&engine, st).controls.get(idx) else {
            return false;
        };
        let ir::Binding::Field(field) = control.binding else {
            return false;
        };
        if control.prop("tablerelation").is_some() && landing_related != [idx] {
            return false;
        }
        let saves = control
            .triggers
            .iter()
            .find(|(n, _)| n == "onvalidate")
            .is_some_and(|&(_, r)| Self::routine_calls(&engine, object, r, &[ids::PAGE_SAVERECORD_1]));
        let table = self.page_rec(st).borrow().table as usize;
        saves && Self::field_inserts(&engine, table, field)
    }

    /// Whether routine `routine` of object `object` calls one of the builtins `wanted` itself, in any statement or expression
    /// (`for_each_expr_post`); a call in a procedure it calls does not count.
    fn routine_calls(
        engine: &crate::Engine,
        object: usize,
        routine: usize,
        wanted: &[al_builtins::builtin_id::BuiltinId],
    ) -> bool {
        let mut found = false;
        al_ir::types::for_each_expr_post(
            engine.program.objects[object].routines[routine].body.stmts(),
            &mut |e| {
                found |= matches!(e, ir::Expr::Builtin { id, .. } if wanted.contains(id));
            },
        );
        found
    }

    /// Whether field `f` of the table object `table` has an OnValidate of its own that calls Insert itself (`routine_calls`),
    /// as the landing control's table field does (ListNewLineExtraCodeCodedPage.al:31-36).
    fn field_inserts(engine: &crate::Engine, table: usize, f: usize) -> bool {
        engine.program.objects[table]
            .table
            .as_ref()
            .and_then(|t| t.fields.get(f))
            .and_then(|d| d.on_validate)
            .is_some_and(|(o, r)| {
                Self::routine_calls(
                    engine,
                    o,
                    r,
                    &[ids::RECORD_INSERT_1, ids::RECORD_INSERT_2, ids::RECORD_INSERT_3],
                )
            })
    }

    /// Whether literal control `c` among `controls`, of a sorted page over `table` beside a TableRelation, stands where
    /// ListNewLineExtraCodeCodedSortedViewLiteralRelation.al (corpus pull request 1901, open) measures it (:333, :482, :1091,
    /// :1706, :1850, :2456), over the field Remark with ApplicationArea, with the controls around it there: the repeater; the
    /// landing control, over a Text field whose OnValidate inserts (LT NT8 Line :1424-1432); the plain field controls of Note
    /// and Mark (:1704-1705); then right before the control of Value, over a table field that does not insert; after it the
    /// plain field controls of Shown and Status, and of Checked beside its TableRelation, the variable's control, then only
    /// parts and actions. The TableRelation is on the landing control, beside a Value field without an OnValidate of its own
    /// (LT NH7 Line :57, LT NT8 Line :1435), or on the Value control, beside a Value field with one (LT NH8 Line :808-815, LT
    /// NT9 Line :2176-2183); each of the two carries an OnValidate and, of the properties the slots compare (`shape_prop`),
    /// ApplicationArea and that TableRelation alone. Every other field
    /// control shows the Text field of its name; a plain field control's and the literal control's field has no OnValidate
    /// of its own, and the control no trigger and, of the properties the slots compare (`shape_prop`), ApplicationArea alone;
    /// the variable is an unbounded Text, its control with ApplicationArea and Editable = false of those. Every other slot
    /// keeps main's way: not measured this round; BC 29.1 shows and saves the row, 3 runs of 3
    /// (NewLine_SortedLiteralRelationPairBeforeTheLandingControl_KeepsMainsWay,
    /// ...PairRightBeforeTheLandingControl_KeepsMainsWay, ...PairRightBeforeTheLaterLandingControl_KeepsMainsWay,
    /// ...PlainControlBeforeTheLandingControl_KeepsMainsWay, ...PairAfterOnePlainControl_KeepsMainsWay,
    /// ...PairBeforeASecondCodedControl_KeepsMainsWay, ...SecondCodedControlAfterTheValueControl_KeepsMainsWay,
    /// ...ThirdPlainControlAfterTheValueControl_KeepsMainsWay, ...VariableControlWithAnOnValidate_KeepsMainsWay,
    /// ...VariableControlWithoutEditableFalse_KeepsMainsWay, ...VariableControlRightAfterTheValueControl_KeepsMainsWay,
    /// ...IntegerStatusControl_KeepsMainsWay, ...MarkControlOnAValidatedField_KeepsMainsWay,
    /// ...MarkControlOnTheNoteField_KeepsMainsWay, ...BoundedTextVariable_KeepsMainsWay,
    /// ...SecondVariableControlAfterTheVariableControl_KeepsMainsWay, ...ReadOnlyPlainControl_KeepsMainsWay,
    /// ...PlainControlWithoutApplicationArea_KeepsMainsWay, ...VariableControlWithoutApplicationArea_KeepsMainsWay,
    /// ...NoteAndShownControlsSwapped_KeepsMainsWay, ...LiteralControlOnTheNoteField_KeepsMainsWay,
    /// ...LiteralControlOnAnUnshownField_KeepsMainsWay, ...ValueControlOnTheMarkField_KeepsMainsWay,
    /// ...LiteralControlWithoutApplicationArea_KeepsMainsWay, ...LiteralControlOnACodeField_KeepsMainsWay,
    /// ...LiteralControlOnAValidatedField_KeepsMainsWay, ...ValueControlOnACodeField_KeepsMainsWay,
    /// ...LaterLandingControlOnACodeField_KeepsMainsWay, ...LandingControlWithoutApplicationArea_KeepsMainsWay,
    /// ...ValueControlWithoutApplicationArea_KeepsMainsWay, ...LandingRelationBesideAValidatedValueField_KeepsMainsWay,
    /// ...PairAfterTheValueControl_KeepsMainsWay and ...PairAfterTheLastControl_KeepsMainsWay in
    /// tests/neighbors/10024-sorted-literal/src/FactNeighbors.al).
    fn sorted_literal_slot_measured(
        engine: &crate::Engine,
        object: usize,
        controls: &[ir::Control],
        table: &al_data::TableDef,
        c: &ir::Control,
    ) -> bool {
        let program = &engine.program;
        let field_of = |x: &ir::Control| match x.binding {
            ir::Binding::Field(f) if x.kind == ir::ControlKind::Field => Some(f),
            _ => None,
        };
        let text = |x: &ir::Control| field_of(x).is_some_and(|f| text_field(table, f));
        let validates = |x: &ir::Control| field_of(x).is_some_and(|f| field_validates(program, table, f));
        let inserts =
            |x: &ir::Control| field_of(x).is_some_and(|f| Self::field_inserts(engine, table.object as usize, f));
        // Every field control but the landing one shows the Text field of its name (LT NT8 Line :1433-1439, LT NH8 Line
        // :806-821, LT NT9 Line :2174-2189), so no two of them show one field, and none the landing control's, whose
        // OnValidate the plain and literal fields and the Value field, which does not insert, do not have. The plain field
        // controls show Note and Mark (:1704-1705), and Shown, Status and Checked (:1114-1116, :1725-1726, :2476-2478), and
        // the literal control Remark (:333, :482, :1091, :1706, :1850, :2456), fields without an OnValidate of their own on
        // every page of 1901, each control with ApplicationArea alone of the properties `shape_prop` keeps, and no trigger.
        let named = |x: &ir::Control, name: &str| {
            field_of(x).is_some_and(|f| table.fields.get(f).is_some_and(|d| d.name.eq_ignore_ascii_case(name)))
        };
        let plain_in = |slot: LandingSlot, x: &ir::Control, name: &str| {
            field_of(x).is_some_and(|f| plain_text_field(program, table, f))
                && named(x, name)
                && Self::fills_measured_shape(slot, x)
        };
        let plains = |xs: &[ir::Control], names: &[&str]| {
            xs.len() == names.len()
                && xs
                    .iter()
                    .zip(names)
                    .all(|(x, name)| plain_in(LandingSlot::Plain, x, name))
        };
        // Kind, the control of an unbounded Text variable (:1805) with ApplicationArea and Editable = false (:1727).
        let variable = |x: &ir::Control| {
            x.kind == ir::ControlKind::Field
                && matches!(x.binding, ir::Binding::Var(g) if text_global(program, object, g))
                && Self::fills_measured_shape(LandingSlot::Variable, x)
        };
        let Some(i) = controls.iter().position(|x| std::ptr::eq(x, c)) else {
            return false;
        };
        let ([repeater, landing, before @ ..], [value, after @ ..]) = (&controls[..i], &controls[i + 1..]) else {
            return false;
        };
        // The TableRelation on the landing control (:1691-1703, :1835-1847, :316-330, :465-479), beside a Value field
        // without an OnValidate of its own (LT NT8 Line :1435), or on the Value control (:1077-1088 and :1092-1113,
        // :2442-2453 and :2457-2475), whose Value field has one (LT NT9 Line :2176-2183); a Value field without one is
        // `coded_related_value_field`'s shape, which keeps main's way on a sorted page (`related_value_control` in
        // `coded_open_on_empty_view`).
        let fills = Self::fills_measured_shape;
        let relation_measured =
            (fills(LandingSlot::Relation, landing) && fills(LandingSlot::Coded, value) && !validates(value))
                || (fills(LandingSlot::Coded, landing) && fills(LandingSlot::Relation, value));
        // After the Value control: Shown and Status, and Checked beside the Value control's TableRelation, then Kind, then
        // only parts and actions (the three FactBoxes and the two actions, :1732-1773).
        let names: &[&str] = if value.prop("tablerelation").is_some() {
            &["Shown", "Status", "Checked"]
        } else {
            &["Shown", "Status"]
        };
        repeater.kind == ir::ControlKind::Repeater
            && text(landing)
            && inserts(landing)
            && plains(before, &["Note", "Mark"])
            && plain_in(LandingSlot::Literal, c, "Remark")
            && text(value)
            && named(value, "Value")
            && !inserts(value)
            && relation_measured
            && after.len() > names.len()
            && plains(&after[..names.len()], names)
            && variable(&after[names.len()])
            && after[names.len() + 1..]
                .iter()
                .all(|x| matches!(x.kind, ir::ControlKind::Part | ir::ControlKind::Action))
    }

    /// A property the landing page's slots compare (`LandingSlot::measured_shape`): ApplicationArea, Editable,
    /// TableRelation or SubPageLink, with the plain value of each (`plain_prop`).
    fn shape_prop(k: &str, v: &ir::PropVal) -> bool {
        matches!(k, "applicationarea" | "editable" | "tablerelation" | "subpagelink") && Self::plain_prop(k, v)
    }

    /// A property a cell of 1901 may give a control without a TableRelation beside the literal pair: one its slots compare
    /// (`shape_prop`) or a literal of `literal_prop`. Any other there is a fact of `sorted_bare_extras_measured`, or on the
    /// page with the page properties keeps main's way (`sorted_wide_literal_extras_measured`).
    fn slot_or_literal_prop(k: &str, v: &ir::PropVal) -> bool {
        Self::shape_prop(k, v) || literal_prop(k, v)
    }

    /// Whether control `c` carries exactly the properties (`shape_prop`) and the triggers of its control in `slot` on LT NT8.
    fn fills_measured_shape(slot: LandingSlot, c: &ir::Control) -> bool {
        let (props, triggers) = slot.measured_shape();
        let mut own: Vec<&str> = c
            .props
            .iter()
            .filter(|(k, v)| Self::shape_prop(k, v))
            .map(|(k, _)| k.as_str())
            .collect();
        own.sort_unstable();
        own == props && c.triggers.iter().map(|(n, _)| n.as_str()).eq(triggers.iter().copied())
    }

    /// Whether error `e` of the first SetValue's validation on host `st`, a page of the page-with-code shape with other code, came
    /// out of code the cells measure raising it, by its stack, innermost first: its table's OnInsert at the insert the landing
    /// control's table field makes in its OnValidate (ListNewLineExtraCodeCodedTableTriggers.al:746, two frames); that table
    /// field's OnValidate itself, a TestField before the insert or an error after it (:1249, :1259); the landing control's own
    /// OnValidate before its save (:1269), or with the table field skipping its insert before or after the control's plain
    /// save (:1674, :1684; `PageState::control_failed_as_measured`, review of al-runner PR 8840, 07:30Z), whatever the control
    /// wrote before it in the measured cells (:2121-:2231, review of 09:29Z). A control error must be an AL `Error` with a
    /// text: the other error kinds are not pinned and go through `coded_must_have_landed`. Any other stack keeps main's way
    /// (review of al-runner PR 8840, 01:32Z and 19:11Z).
    pub(super) fn coded_error_measured(&self, st: &St, e: &al_builtins::native::AlError) -> bool {
        let landing = match Self::test_calls(st).as_deref() {
            Some([TestCall::Page(PageMethod::New), TestCall::Write(landing)]) => *landing,
            _ => return false,
        };
        let engine = self.engine();
        let Some(control) = page_of(&engine, st).controls.get(landing) else {
            return false;
        };
        let ir::Binding::Field(field) = control.binding else {
            return false;
        };
        let page = st.borrow().object as usize;
        let control_validate = control
            .trigger("onvalidate")
            .and_then(|r| crate::callstack::frame_head(&engine.program, page, r));
        let table = self.page_rec(st).borrow().table as usize;
        let routines = &engine.program.objects[table].routines;
        let head = |found: Option<usize>| found.and_then(|r| crate::callstack::frame_head(&engine.program, table, r));
        let on_insert = head(
            routines
                .iter()
                .position(|r| r.is_trigger && r.field.is_none() && r.name.eq_ignore_ascii_case("OnInsert")),
        );
        let field_validate = head(
            routines
                .iter()
                .position(|r| r.is_trigger && r.field == Some(field) && r.name.eq_ignore_ascii_case("OnValidate")),
        );
        let is =
            |line: &str, head: &Option<String>| head.as_ref().is_some_and(|h| line.starts_with(&format!("{h} line ")));
        match e.call_stack.lines().collect::<Vec<_>>().as_slice() {
            [inner, outer] => is(inner, &on_insert) && is(outer, &field_validate),
            [only] => {
                is(only, &field_validate)
                    || (is(only, &control_validate)
                        && st.borrow().control_failed_as_measured
                        && super::page_run_close::error_with_text(e))
            }
            _ => false,
        }
    }

    /// Whether the validation of the SetValue that let the parts read the new line has landed on its row: before the landing an
    /// error (:1499) or a validation that does not land (:1553, Value before any Name) is not measured, and refused.
    pub(super) fn coded_must_have_landed(&self, st: &St) -> Result<(), Signal> {
        if st.borrow().coded_line != CodedLine::LineRead {
            return Ok(());
        }
        st.borrow_mut().forget_code_inserted_line();
        unsupported(
            "the validation of the first SetValue on a List page with code and FactBoxes, whose parts read its new line, did not \
             leave the line for the row its table field inserted as measured (not measured)",
        )
    }

    /// The test's later SetValue `call` of `args` on a page of the page-with-code shape with other code begins
    /// (`FactboxStep::CodedTyped`, set by `refuse_off_factbox_row`). Rec's view is noted, and the save must find it so
    /// (`extra_code_typed_save`: a filter set before the save, review of al-runner PR 8847, 01:00Z). Into a control with a
    /// TableRelation, only a value a row of the related table holds as its key, in the same case, is measured
    /// (ListNewLineExtraCodeCodedSecondSetValue.al:859, 'V' stored as 'V'): a missing value or one in another case is refused.
    pub(super) fn coded_typed_begins(&mut self, st: &St, call: Option<TestCall>, args: &[Value]) -> Result<(), Signal> {
        let (root, _) = Self::tree_root(st);
        let begins = root.borrow().coded_typed_extra();
        let (true, Some(TestCall::Write(idx))) = (begins, call) else {
            return Ok(());
        };
        let view = self.page_rec(&root).borrow().clone();
        root.borrow_mut().coded_typed_view = Some(Box::new(view));
        let relation = page_of(&self.engine(), &root)
            .controls
            .get(idx)
            .and_then(|c| c.prop("tablerelation").cloned());
        // Into a control of `coded_later_related_with_code` BC takes the typed value whatever the related table holds
        // (ListNewLineExtraCodeCodedLaterRelationCode.al :430 no row, :444 the line's row, :460 an inactive row, :475 another
        // line's row, :491 the line's row in another case, :507 a row that starts with the typed value).
        let with_code = self.table(&self.page_rec(&root)).is_ok_and(|table| {
            let engine = self.engine();
            page_of(&engine, &root)
                .controls
                .get(idx)
                .is_some_and(|c| Self::coded_later_related_with_code(&engine, c, &table))
        });
        let measured = match relation {
            None => true,
            Some(ir::PropVal::Lit(_)) if with_code => {
                assume(al_builtins::assumptions::Assumption::ListNewLineExtraCodeCodedLaterRelationCode);
                true
            }
            Some(ir::PropVal::Lit(text)) => {
                self.text_field_control(&root, idx) && self.relation_holds_exactly(&text, args.first())?
            }
            Some(_) => false,
        };
        if measured {
            root.borrow_mut().coded_typed_begin_at =
                Some((self.store.change_counter(), self.write_mark(), self.last_stamp));
            return Ok(());
        }
        root.borrow_mut().forget_code_inserted_line();
        unsupported(
            "a SetValue, after the landing on a List page with code and FactBoxes, into a control with a TableRelation of a value \
             no row of the related table holds as its key in the same case, or into a Code field or of a Code key (not measured)",
        )
    }

    /// Whether control `idx` of host `st` shows a Text field of Rec: the cell's Value control does (:859).
    fn text_field_control(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        let Some(ir::Binding::Field(f)) = page_of(&engine, st).controls.get(idx).map(|c| c.binding.clone()) else {
            return false;
        };
        self.table(&self.page_rec(st))
            .is_ok_and(|t| matches!(t.fields.get(f).map(|d| &d.ty), Some(RtType::Text(_))))
    }

    /// Whether a stored row of the table a plain `TableRelation` `relation` names (`Table` or `Table.Field`, the field its
    /// primary key's only field, of type Text as the cell's is, :859) holds the text `value` as its key, character for
    /// character. A Code key or a Code value is not measured (review of al-runner PR 8847, 02:55Z).
    fn relation_holds_exactly(&mut self, relation: &str, value: Option<&Value>) -> Result<bool, Signal> {
        let Some(Value::Text(typed)) = value else {
            return Ok(false);
        };
        let Some((name, field)) = super::relation_lookup::simple_relation(relation) else {
            return Ok(false);
        };
        let def = {
            let engine = self.engine();
            match super::relation_lookup::tables_named(&engine, &name).as_slice() {
                [t] => engine.tables[*t].clone(),
                _ => None,
            }
        };
        let Some(def) = def else {
            return Ok(false);
        };
        let key = match (def.keys.first().map(Vec::as_slice), field) {
            (Some(&[k]), None) => k,
            (Some(&[k]), Some(f)) if def.fields[k].name.eq_ignore_ascii_case(&f) => k,
            _ => return Ok(false),
        };
        if !matches!(def.fields[key].ty, RtType::Text(_)) {
            return Ok(false);
        }
        let cx = self.cx.clone();
        Ok(self
            .all_rows(&cx, &def)?
            .iter()
            .any(|row| matches!(&row[key], Value::Text(s) if s == typed)))
    }

    /// A SetValue on the tree of host `st` ended with `result`. When it was the first SetValue that let the parts read the new
    /// line (`CodedLine::LineRead`), or a SetValue on the landed row (`FactboxStep::CodedTyped`), and it raised an error before
    /// or in its validation, or ended without the landing or the refresh it must ask for, it is not measured, and refused.
    pub(super) fn coded_after_set_value(&self, st: &St, result: Result<Value, Signal>) -> Result<Value, Signal> {
        let (root, _) = Self::tree_root(st);
        let pending = {
            let r = root.borrow();
            r.coded_line == CodedLine::LineRead
                || matches!(
                    r.code_inserted_row.as_ref().map(|c| c.factbox),
                    Some(FactboxStep::CodedTyped { .. })
                )
        };
        match result {
            Err(Signal::Error(_)) | Ok(_) if pending => {
                root.borrow_mut().forget_code_inserted_line();
                unsupported(
                    "a SetValue on a List page with code and FactBoxes, on its new line or on the row it became, ended without the \
                     landing or the save and update the probe measures (not measured)",
                )
            }
            r => r,
        }
    }

    /// Whether control `idx` of host `st` takes the later SetValue its objects are measured with: the probe's and the repro's
    /// Value control (`coded_value_control`), or on a page of their shape with other code a control with code of its own
    /// (`extra_value_control`).
    pub(super) fn coded_later_control(&self, st: &St, idx: usize) -> bool {
        match st.borrow().coded_objects {
            super::state::CodedObjects::Extra => self.extra_value_control(st, idx),
            _ => self.coded_value_control(st, idx),
        }
    }

    /// Whether control `idx` of host `st`, a page of the page-with-code shape with other code, takes the later SetValue
    /// ListNewLineExtraCodeCodedSecondSetValue.al measures: a control the later SetValue may write, other than the control
    /// whose SetValue landed: either the own-OnValidate shape without a TableRelation (`later_value_field`), or the measured
    /// relation shape (`coded_related_value_field`).
    fn extra_value_control(&self, st: &St, idx: usize) -> bool {
        let landing = match Self::test_calls(st).as_deref() {
            Some([TestCall::Page(PageMethod::New), TestCall::Write(landing), ..]) => *landing,
            _ => return false,
        };
        let Ok(table) = self.table(&self.page_rec(st)) else {
            return false;
        };
        let engine = self.engine();
        idx != landing
            && page_of(&engine, st)
                .controls
                .get(idx)
                .is_some_and(|c| match c.prop("tablerelation") {
                    Some(_) => {
                        Self::coded_related_value_field(&engine, c, &table)
                            || Self::coded_later_related_with_code(&engine, c, &table)
                    }
                    None => Self::later_value_field(&engine, c, &table),
                })
    }

    /// Whether host `st` has a control with a TableRelation in the shape of `coded_related_value_field` (SecondSetValue.al:859).
    fn related_value_control(&self, st: &St) -> bool {
        self.table(&self.page_rec(st)).is_ok_and(|table| {
            let engine = self.engine();
            page_of(&engine, st)
                .controls
                .iter()
                .any(|c| c.prop("tablerelation").is_some() && Self::coded_related_value_field(&engine, c, &table))
        })
    }

    /// The controls of host `st` whose TableRelation `coded_extra_shape` takes only as the landing control's
    /// (`coded_landing_related_field`): the cells land through that control, so its page is flagged from the open on
    /// (`coded_open_on_empty_view`), and a landing through another control keeps main's way (`coded_write_may_land`).
    fn landing_relation_controls(&self, st: &St) -> Vec<usize> {
        let Ok(table) = self.table(&self.page_rec(st)) else {
            return Vec::new();
        };
        let engine = self.engine();
        page_of(&engine, st)
            .controls
            .iter()
            .enumerate()
            .filter(|(_, c)| {
                c.prop("tablerelation").is_some()
                    && !Self::coded_related_value_field(&engine, c, &table)
                    && Self::coded_landing_related_field(&engine, c, &table)
            })
            .map(|(i, _)| i)
            .collect()
    }

    /// Whether the table field behind control `idx` of host `st` declares a TableRelation of its own: for a control of
    /// `landing_relation_controls`, the shape of `coded_landing_field_relation`.
    fn landing_field_related(&self, st: &St, idx: usize) -> bool {
        let Ok(table) = self.table(&self.page_rec(st)) else {
            return false;
        };
        let engine = self.engine();
        page_of(&engine, st)
            .controls
            .get(idx)
            .is_some_and(|c| Self::coded_field_has_relation(&engine, c, &table))
    }

    /// Whether a control with a TableRelation is the measured relation shape of the landing control
    /// (ListNewLineExtraCodeCodedLandingRelation.al, corpus pull request 1680, merged, not pinned yet): a field control of Rec
    /// with an OnValidate of its own and no extension trigger, over a Text field outside the primary key, without extension
    /// trigger, without TableRelation or with the one of `coded_landing_field_relation`, whose OnValidate inserts the line
    /// (`routine_calls`); its TableRelation names a Text field
    /// outside the primary key of one table, with no `where` part (:618) or one `const` condition (:559-603, :633). A
    /// `filter` condition, two conditions, another target and a related value are the neighbors; the value typed is
    /// never looked up (:574 no row, :588 the row filtered out, :603 the row in another case, :633 a row that starts
    /// with it: BC shows and saves what was typed).
    fn coded_landing_related_field(engine: &crate::Engine, control: &ir::Control, table: &al_data::TableDef) -> bool {
        let ir::Binding::Field(f) = control.binding else {
            return false;
        };
        let Some(d) = engine.program.objects[table.object as usize]
            .table
            .as_ref()
            .and_then(|t| t.fields.get(f))
        else {
            return false;
        };
        let inserts = Self::field_inserts(engine, table.object as usize, f);
        let field_ok = control.trigger("onvalidate").is_some()
            && control.ext_triggers.is_empty()
            && !table.keys[0].contains(&f)
            && matches!(table.fields.get(f).map(|d| &d.ty), Some(RtType::Text(_)))
            && d.ext_before_validate.is_empty()
            && d.ext_after_validate.is_empty()
            && (!d.relation || Self::coded_landing_field_relation(control, d))
            && inserts;
        let Some((related, target, conditions)) = super::relation_lookup::control_relation_target(engine, control)
        else {
            return false;
        };
        let conditions_ok = match conditions.as_slice() {
            [] => true,
            [(_, kind, _)] => kind == "const",
            _ => false,
        };
        let target_ok = matches!(related.fields[target].ty, RtType::Text(_)) && !related.keys[0].contains(&target);
        field_ok && conditions_ok && target_ok
    }

    /// Whether table field `d` behind the landing control `control` declares the TableRelation of its own that
    /// ListNewLineExtraCodeCodedLandingFieldRelation.al measures (corpus pull request 1711, open, :419-492: BC shows and saves
    /// what was typed, whatever the related table holds): the control's relation written again, with one `const` condition,
    /// and `ValidateTableRelation = false`, no table extension adding one. A relation other than the control's, and
    /// ValidateTableRelation left true (BC raises a validation error at the first SetValue), are the neighbors.
    fn coded_landing_field_relation(control: &ir::Control, d: &ir::Field) -> bool {
        use super::relation_lookup::relation_with_conditions;
        let Some(ir::PropVal::Lit(control_text)) = control.prop("tablerelation") else {
            return false;
        };
        let field_text = d
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("TableRelation"))
            .map(|(_, v)| v.as_str());
        let (Some(((table, Some(target)), conditions)), Some(((c_table, Some(c_target)), c_conditions))) = (
            field_text.and_then(relation_with_conditions),
            relation_with_conditions(control_text),
        ) else {
            return false;
        };
        let same_condition = |(f, k, v): &super::relation_lookup::RelationCondition,
                              (cf, ck, cv): &super::relation_lookup::RelationCondition| {
            f.eq_ignore_ascii_case(cf) && k == ck && v == cv
        };
        !ir::FieldFacts::of(d).validate_relation
            && d.relation_texts.is_empty()
            && table.eq_ignore_ascii_case(&c_table)
            && target.eq_ignore_ascii_case(&c_target)
            && matches!((conditions.as_slice(), c_conditions.as_slice()), ([one], [c_one]) if one.1 == "const" && same_condition(one, c_one))
    }

    /// Whether a control with a TableRelation is a measured relation shape of the later SetValue over a table field with
    /// an OnValidate of its own: the field shape of `later_value_field` over a Text field whose OnValidate is its own, and
    /// a relation `later_relation_counts` takes, the exact one of ListNewLineExtraCodeCodedLaterRelationCode.al (corpus pull
    /// request 1681, merged, not pinned yet, :430-:507; review of al-runner PR 9612, 07:42Z) or another count of
    /// conditions the cells of corpus pull request 1722 measure. A table field without code (`coded_related_value_field`)
    /// and a Code field are other shapes. The value typed is never looked up (:430 no row, :460 the row inactive, :475
    /// another line's row, :491 the line's row in another case, :507 a row that starts with it: BC shows and saves what
    /// was typed).
    fn coded_later_related_with_code(engine: &crate::Engine, control: &ir::Control, table: &al_data::TableDef) -> bool {
        Self::later_relation_counts(engine, control, table).is_some()
    }

    /// For a control of `coded_later_related_with_code`, the (`field`, `const`) counts of its relation: `KEY_LINK_RELATION`
    /// exactly as the cells of corpus pull request 1681 have it (two `field` conditions from the related table's primary key
    /// to the page table's primary key, and one `const`), or another count of `MEASURED_RELATION_COUNTS`.
    /// ListNewLineExtraCodeCodedLaterRelationSixConditions.al (corpus pull request 1722, merged at 18d3c489, not pinned
    /// yet, al-runner issue 9733; the maintainer asked there for any number of `field` and `const` conditions) measures
    /// the counts 3/3 :1428-:1475, 3/1 :1491, 2/3 :1507, none :1523, 1/1 :1539, 2/0 :1555, 2/2 :1571 and 4/3 :1587,
    /// each `field` condition between fields of the same type in the roles below; the value typed is never looked up
    /// (:1459 a row an extra `field` condition filters out, :1475 one an extra `const` condition filters out; and on each
    /// page the classes of 1681 that 1722 does not measure there, ListNewLineExtraCodeCodedLaterRelationSixConditionsValues.al
    /// :1603-:2204, corpus pull request 1854, merged at 424541c8, not pinned yet). A `filter` condition is the neighbor.
    /// Four role checks below refuse shapes no cell measures and no neighbor reaches alone, because the cells' tables have
    /// no field for them (not pinned; review of al-runner PR 9739, 2026-12-03): a `field` condition between fields of
    /// different types, a further `field` condition from a field that is not Integer, a `const` on a Boolean or Option field
    /// of the related key, and a further `field` condition into either key.
    /// `None` for another shape.
    pub(super) fn later_relation_counts(
        engine: &crate::Engine,
        control: &ir::Control,
        table: &al_data::TableDef,
    ) -> Option<RelationCounts> {
        let ir::Binding::Field(f) = control.binding else {
            return None;
        };
        let own_code = engine.program.objects[table.object as usize]
            .table
            .as_ref()
            .and_then(|t| t.fields.get(f))
            .is_some_and(|d| d.on_validate.is_some());
        let text = matches!(table.fields.get(f).map(|d| &d.ty), Some(RtType::Text(_)));
        if !(own_code && text && Self::later_value_field(engine, control, table)) {
            return None;
        }
        let (related, target, conditions) = super::relation_lookup::control_relation_target(engine, control)?;
        let named = |def: &al_data::TableDef, n: &str| def.fields.iter().position(|d| d.name.eq_ignore_ascii_case(n));
        // Main's relation of #9612, unchanged: two `field` conditions between key fields, in either order, and one `const`
        // on any field, over a Text target in the related key (corpus pull request 1681, :430-:507). The neighbors
        // NewLine_LaterSetValueRelationConstBeforeAKeyLink and NewLine_LaterSetValueRelationConstOnAnIntegerField run so, as on
        // main.
        let in_key = |def: &al_data::TableDef, n: &str| named(def, n).is_some_and(|p| def.keys[0].contains(&p));
        let main_link = |(field, kind, value): &super::relation_lookup::RelationCondition| {
            kind == "field" && in_key(&related, field) && in_key(table, value)
        };
        let main_const = |(field, kind, _): &super::relation_lookup::RelationCondition| {
            kind == "const" && named(&related, field).is_some()
        };
        if conditions.len() == 3
            && conditions.iter().filter(|c| main_link(c)).count() == 2
            && conditions.iter().filter(|c| main_const(c)).count() == 1
            && matches!(related.fields[target].ty, RtType::Text(_))
            && related.keys[0].contains(&target)
        {
            return Some(KEY_LINK_RELATION);
        }
        // Each other relation only with each condition in the role the cells give it (review of al-runner PR 9739,
        // 2026-12-02): the `field`
        // conditions first, the first two linking the first and second field of the related table's primary key to those of
        // the page table's ("Group Code" and "Line Entry No." = field("Entry No."): ListNewLineExtraCodeCodedLaterRelationCode.al:308
        // and the relations of ListNewLineExtraCodeCodedLaterRelationSixConditions.al:313-:1307), every further one an Integer field outside both keys to the page table's field of the same name
        // ("Slot No.", "Bin No."), and every `const` on a Boolean or Option field outside the related key (Active, Blocked,
        // "Choice Type"); so no condition is on the target. Other roles are the neighbors (RoleNeighbors.al).
        let link = |i: usize, (field, kind, value): &super::relation_lookup::RelationCondition| {
            kind == "field"
                && named(&related, field).zip(named(table, value)).is_some_and(|(a, b)| {
                    related.fields[a].ty == table.fields[b].ty
                        && if i < 2 {
                            related.keys[0].get(i) == Some(&a) && table.keys[0].get(i) == Some(&b)
                        } else {
                            field.eq_ignore_ascii_case(value)
                                && matches!(related.fields[a].ty, RtType::Integer)
                                && !related.keys[0].contains(&a)
                                && !table.keys[0].contains(&b)
                        }
                })
        };
        let constant = |(field, kind, _): &super::relation_lookup::RelationCondition| {
            kind == "const"
                && named(&related, field).is_some_and(|a| {
                    !related.keys[0].contains(&a) && matches!(related.fields[a].ty, RtType::Boolean | RtType::Option(_))
                })
        };
        // The target is the third and last field of a three-field related key, as in every cell (1722 and 1681: "Group
        // Code", "Line Entry No.", Value); a target alone in its key is the neighbor NewLine_TableRelationOnValue_LaterSetValue_Refuses
        // (tests/neighbors/8848-later-setvalue-field-code-rec-modify).
        let target_ok = matches!(related.fields[target].ty, RtType::Text(_))
            && related.keys[0].len() == 3
            && related.keys[0][2] == target;
        let links = conditions.iter().take_while(|c| c.1 == "field").count();
        let (field_conditions, const_conditions) = conditions.split_at(links);
        // Each related field in one condition only, over a page table with a two-field key, as in every cell; the same const
        // twice is the neighbor NewLine_LaterSetValueRelationTheSameConstTwice.
        let distinct = conditions
            .iter()
            .enumerate()
            .all(|(i, c)| conditions[..i].iter().all(|d| !d.0.eq_ignore_ascii_case(&c.0)));
        if !(target_ok
            && distinct
            && table.keys[0].len() == 2
            && field_conditions.iter().enumerate().all(|(i, c)| link(i, c))
            && const_conditions.iter().all(constant))
        {
            return None;
        }
        // Only the (field, const) counts the cells measure (review of al-runner PR 9739, 2026-11-30 16:28Z); other counts keep
        // main's refusal: 1/0, 0/1, 5/3 and 3/4 are the neighbors (ReviewNeighbors.al).
        let counts = RelationCounts::new(field_conditions.len(), const_conditions.len());
        if !MEASURED_RELATION_COUNTS.contains(&counts) {
            return None;
        }
        Some(counts)
    }

    /// Whether a control with a TableRelation is the measured relation shape of the later SetValue: the same field shape as
    /// `later_value_field`, and the table field has no OnValidate of its own (`ListNewLineExtraCodeCodedSecondSetValue.al:859`).
    fn coded_related_value_field(engine: &crate::Engine, control: &ir::Control, table: &al_data::TableDef) -> bool {
        let ir::Binding::Field(f) = control.binding else {
            return false;
        };
        let field = engine.program.objects[table.object as usize]
            .table
            .as_ref()
            .and_then(|t| t.fields.get(f));
        field.is_some_and(|d| d.on_validate.is_none()) && Self::later_value_field(engine, control, table)
    }

    /// Whether `control`, on a page over `table`, is a field control the later SetValue of
    /// ListNewLineExtraCodeCodedSecondSetValue.al writes (:746; :859 with a TableRelation on the control): over a field of Rec
    /// outside the primary key, with an OnValidate of its own and no extension trigger, over a table field with no TableRelation
    /// and no extension trigger. The table field may have an OnValidate of its own (ListNewLineExtraCodeCodedFieldOnValidate.al
    /// :799, :812): what it writes is the save's gate (`extra_code_typed_save`).
    fn later_value_field(engine: &crate::Engine, control: &ir::Control, table: &al_data::TableDef) -> bool {
        let ir::Binding::Field(f) = control.binding else {
            return false;
        };
        let field = engine.program.objects[table.object as usize]
            .table
            .as_ref()
            .and_then(|t| t.fields.get(f));
        control.trigger("onvalidate").is_some()
            && control.ext_triggers.is_empty()
            && !table.keys[0].contains(&f)
            && field.is_some_and(|d| d.ext_before_validate.is_empty() && d.ext_after_validate.is_empty() && !d.relation)
    }

    /// Whether control `idx` of host `st` takes a SetValue on the row its new line became (ListNewLineFactboxesCode.al:1407
    /// `setvalue`, :1576 `setvalue2`): a field control over Rec outside the primary key, with a TableRelation and an OnValidate
    /// of its own, other than the control whose SetValue landed.
    pub(super) fn coded_value_control(&self, st: &St, idx: usize) -> bool {
        let landing = match Self::test_calls(st).as_deref() {
            Some([TestCall::Page(PageMethod::New), TestCall::Write(landing), ..]) => *landing,
            _ => return false,
        };
        let engine = self.engine();
        let Some(control) = page_of(&engine, st).controls.get(idx) else {
            return false;
        };
        let ir::Binding::Field(f) = control.binding else {
            return false;
        };
        idx != landing
            && control.trigger("onvalidate").is_some()
            && control.prop("tablerelation").is_some()
            && self.table(&self.page_rec(st)).is_ok_and(|t| !t.keys[0].contains(&f))
    }

    /// The refresh of the page with code after its new line landed, or after a later SetValue saved the row
    /// (`code_inserted_refresh`): the row once more first in a secondary key (:1407 `P.AGR(Station/);P.AGR(Station/);`, :1445
    /// once in the primary key), then as on the FactBox host. The page's and the parts' triggers leave the rows of the page's
    /// table, Rec as stored and Rec's view as they were; otherwise not measured, and refused.
    pub(super) fn coded_refresh(&mut self, st: &St, without_curr: bool, without_parts: bool) -> Result<(), Signal> {
        let rows = self.coded_rows(st)?;
        let view = self.page_rec(st).borrow().clone();
        let primary_key = {
            let rec = self.page_rec(st);
            let r = rec.borrow();
            r.key == 0 && r.adhoc.is_none()
        };
        if !primary_key {
            self.populate_current(st)?;
        }
        let extra = st.borrow().coded_objects == super::state::CodedObjects::Extra;
        if extra {
            // The Update reads the row as stored before the page's OnAfterGetRecord runs on it: the first read shows a write
            // made through another record after the save (ListNewLineExtraCodeCodedPage.al:773 `AGR(A/Resolved/Stamped)`).
            let rec = self.page_rec(st);
            let mut pk = self.table(&rec)?.primary_key(&rec.borrow().fields);
            self.ret_used = true;
            self.record_op(al_builtins::record_op::RecordOp::Get, &rec, &mut pk)?;
        }
        let changes = self.store.change_counter();
        self.reread_view_from_row(st, without_curr, without_parts, false)?;
        // The refresh's reads are its own: on this page without OnAfterGetCurrRecord the mark they leave for the refresh
        // (`note_reads_done`) is spent here, so it does not skip the refresh of the next SetValue (:1407 `setvalue`). Only here,
        // under the assumption: what the mark does on the other callers of `reread_view_from_row` is not measured (review of
        // al-runner PR 8463, round 1, finding 3).
        st.borrow_mut().refresh.spend_reads_done();
        let rec = self.page_rec(st);
        let stored = self.stored_row(&rec)?;
        let rows_kept = match (rows, self.coded_rows(st)?) {
            (Some(a), Some(b)) => a.len() == b.len() && a.iter().zip(&b).all(|(x, y)| Self::same_values(x, y)),
            _ => false,
        };
        let view_kept = Self::same_view(&rec.borrow(), &view);
        // On a page of the probe's shape with other code the triggers only read: one that wrote the store (a part's write of
        // another table) is not measured either.
        let quiet = !extra || self.store.change_counter() == changes;
        let kept =
            quiet && rows_kept && view_kept && stored.is_some_and(|s| Self::same_values(&rec.borrow().fields, &s));
        if !kept {
            st.borrow_mut().forget_code_inserted_line();
            return unsupported(
                "a trigger of a List page with code and FactBoxes, or of its parts, wrote or changed Rec when the refresh read the \
                 row its new line became (not measured)",
            );
        }
        let steps = match st.borrow().code_inserted_row.as_ref().map(|r| r.factbox) {
            Some(FactboxStep::CodedTyped { steps, .. }) => steps + 1,
            _ => 0,
        };
        if let Some(row) = st.borrow_mut().code_inserted_row.as_mut() {
            row.factbox = FactboxStep::Coded { steps };
        }
        Ok(())
    }

    /// Every stored row of the table of the page's record, in the primary key: what the code between the save and the update
    /// must leave as it is on the page with code (`SavedView::rows`). `None` past 1000 rows.
    pub(super) fn coded_rows(&mut self, st: &St) -> Result<Option<Vec<Vec<Value>>>, Signal> {
        let probe = Rc::new(RefCell::new(self.page_rec(st).borrow().clone()));
        {
            let mut p = probe.borrow_mut();
            p.filters.clear();
            p.marks.clear();
            p.marked_only = false;
            p.key = 0;
            p.ascending = true;
            p.adhoc = None;
            p.field_descending = 0;
        }
        let rows = self.view_rows(&probe, 1001)?;
        Ok((rows.len() <= 1000).then_some(rows))
    }
}

/// The (`field`, `const`) condition counts of the later control's relation that the cells of
/// ListNewLineExtraCodeCodedLaterRelationSixConditions.al measure besides main's 2/1 of corpus pull request 1681 (which
/// `later_relation_counts` takes first): 3/3 :1428-:1475, 3/1 :1491, 2/3 :1507, none :1523, 1/1 :1539, 2/0 :1555, 2/2 :1571
/// and 4/3 :1587 (corpus pull request 1722).
const MEASURED_RELATION_COUNTS: [RelationCounts; 8] = [
    RelationCounts::new(3, 3),
    RelationCounts::new(3, 1),
    RelationCounts::new(2, 3),
    RelationCounts::new(0, 0),
    RelationCounts::new(1, 1),
    RelationCounts::new(2, 0),
    RelationCounts::new(2, 2),
    RelationCounts::new(4, 3),
];

/// The counts of the relation of corpus pull request 1681, the one measured with the page properties and with the sorted view.
const KEY_LINK_RELATION: RelationCounts = RelationCounts::new(2, 1);

/// The count measured beyond `KEY_LINK_RELATION` on the sorted page with the page properties: 3/3 of
/// ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al (corpus pull request 1845, merged at 1361918c, not pinned yet, al-runner issue 10022), the
/// later-relation page of ListNewLineExtraCodeCodedSortedViewPagePropertiesRelation.al with the relation of
/// ListNewLineExtraCodeCodedLaterRelationSixConditions.al :313, eight value classes :458-:567 (a row in another slot :551 and a
/// blocked row :567 among them). 3/1 there is the neighbor
/// NewLine_SortedViewPagePropertiesLaterRelationThreeFieldOneConst.
pub(super) const SORTED_WIDE_RELATION: RelationCounts = RelationCounts::new(3, 3);

/// A control of the page of ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al (`sorted_relation_six_page`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum RelationSixSlot {
    Repeater,
    /// A field bound to a Text field of Rec without an OnValidate of its own, with no property but ApplicationArea.
    Field,
    /// A field bound to a Text field of Rec, with no property but ApplicationArea and an OnValidate, in the slot of the
    /// landing control (Name, :314).
    CodedField,
    /// The later control, its Editable a Boolean variable of the page.
    Later,
    /// A field bound to a Text variable of the page, with ApplicationArea and Editable = false and no trigger.
    ReadOnlyVariable,
    Part,
    /// An action with ApplicationArea and an OnAction only.
    Action,
    /// An action with ApplicationArea, a Visible that joins two comparisons (`joined_visible`) and an OnAction only: MarkLine
    /// of the pages of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (corpus pull request
    /// 1908, open) :3174-:3177 and :3329-:3332, in the slot of the first action (`JoinedBeside::RelationSix`).
    JoinedAction,
    /// An action with ApplicationArea, a Caption and an OnAction only: ClearNote of
    /// ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBesideShapes.al (the corpus follow-up of pull
    /// request 1908, not yet opened) :2499-:2502 and :2654-:2657, in the slot of the second action
    /// (`JoinedBeside::RelationSixCaptioned`).
    CaptionedAction,
}

/// The controls of that page in their order (:312-:399): the repeater, Name (with code), Note, Mark, Value (the later
/// control), Shown, Status, Checked, Kind, the three FactBoxes and the two actions.
const SORTED_RELATION_SIX_PAGE: [RelationSixSlot; 14] = {
    use RelationSixSlot::*;
    [
        Repeater,
        CodedField,
        Field,
        Field,
        Later,
        Field,
        Field,
        Field,
        ReadOnlyVariable,
        Part,
        Part,
        Part,
        Action,
        Action,
    ]
};

/// The slot of the first of the two actions in `SORTED_RELATION_SIX_PAGE`, the second after it.
const SORTED_RELATION_SIX_FIRST_ACTION: usize = 12;

/// Whether `coded_extra_parts` takes the parts of the cells' pages (`Cells`) or only the FactBoxes of
/// ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al (`RelationSix`), or the cells' parts with a Caption allowed
/// on the first part's page (`InfoCaption`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum PartsFit {
    Cells,
    InfoCaption,
    RelationSix,
}

/// What a control of a sorted bare literal page is to `sorted_bare_extras_measured`: the repeater; the landing control with
/// the TableRelation, a plain control of Rec, the literal control, a control of Rec with a trigger, a variable's control; a
/// part; an action that is no actionref; or any other (a later control with a TableRelation, a control of Rec that is no
/// Text field or whose field has its own OnValidate, a variable that is no unbounded Text, and an action group among them).
#[derive(Clone, Copy, PartialEq, Eq)]
enum LandingSlot {
    Repeater,
    Relation,
    Plain,
    Literal,
    Coded,
    Variable,
    Part,
    Action,
    Other,
}

impl LandingSlot {
    /// The plain properties, sorted, and the triggers of the control in this slot on LT NT8 (1901 :1689-1775): the repeater
    /// none; the landing control ApplicationArea and the TableRelation and its OnValidate (:1691-1703); the plain controls
    /// and the literal control ApplicationArea (:1704-1706, :1725-1726); the Value control ApplicationArea and its OnValidate
    /// (:1707-1724); the variable's control ApplicationArea and Editable = false (:1727); each FactBox ApplicationArea and its
    /// SubPageLink (:1732-1746); each action ApplicationArea and its OnAction (:1754-1773).
    fn measured_shape(self) -> (&'static [&'static str], &'static [&'static str]) {
        match self {
            LandingSlot::Repeater | LandingSlot::Other => (&[], &[]),
            LandingSlot::Relation => (&["applicationarea", "tablerelation"], &["onvalidate"]),
            LandingSlot::Plain | LandingSlot::Literal => (&["applicationarea"], &[]),
            LandingSlot::Coded => (&["applicationarea"], &["onvalidate"]),
            LandingSlot::Variable => (&["applicationarea", "editable"], &[]),
            LandingSlot::Part => (&["applicationarea", "subpagelink"], &[]),
            LandingSlot::Action => (&["applicationarea"], &["onaction"]),
        }
    }
}

/// The controls of the LT NT8 landing page of ListNewLineExtraCodeCodedSortedViewLiteralRelation.al (corpus pull request
/// 1901, open, :1676-1806), slot by slot: the repeater (:1689), Name, Note, Mark, Remark, Value, Shown, Status and Kind, the
/// three FactBoxes (:1732-1746) and the two actions MarkLine and ClearNote (:1754-1773, in the actions at :1750-1775). Every page of 1909 and 1915 lays
/// them out so; the six facts are measured on it only.
const LANDING_LITERAL_SLOTS: [LandingSlot; 14] = {
    use LandingSlot::*;
    [
        Repeater, Relation, Plain, Plain, Literal, Coded, Plain, Plain, Variable, Part, Part, Part, Action, Action,
    ]
};

/// The triggers of the cells' three FactBoxes, sorted (ListNewLineExtraCodeCodedPage.al :207-298): OnAfterGetRecord; none;
/// OnAfterGetCurrRecord and OnPageBackgroundTaskCompleted.
const CODED_PART_TRIGGERS: [&[&str]; 3] = [
    &["onaftergetrecord"],
    &[],
    &["onaftergetcurrrecord", "onpagebackgroundtaskcompleted"],
];

/// A control of a FactBox of the page of ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al (`PartsFit::RelationSix`),
/// each with ApplicationArea.
#[derive(Clone, Copy, PartialEq, Eq)]
enum RelationSixPartSlot {
    /// A field bound to a Text field of Rec.
    Field,
    /// A field bound to an unbounded Text variable of the part.
    Variable,
    /// An action with an OnAction.
    Action,
}

/// The controls of the three FactBoxes of the page of ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al (:178-:274): on page Info the fields Note and Mark and the variable Info;
/// on page Picture the field Value and an action; on page Usage the variable Usage.
const SORTED_RELATION_SIX_PARTS: [&[RelationSixPartSlot]; 3] = {
    use RelationSixPartSlot::*;
    [&[Field, Field, Variable], &[Field, Action], &[Variable]]
};

/// Whether field `f` of table `table` is a Text field without an OnValidate of its own, as every field of LT NT8 Line a plain,
/// literal or Value control of the landing page shows (1901 :1433-1439).
fn plain_text_field(program: &ir::Program, table: &al_data::TableDef, f: usize) -> bool {
    text_field(table, f) && !field_validates(program, table, f)
}

/// Whether field `f` of table `table` is a Text field.
fn text_field(table: &al_data::TableDef, f: usize) -> bool {
    matches!(table.fields.get(f).map(|d| &d.ty), Some(RtType::Text(_)))
}

/// Whether field `f` of table `table` declares an OnValidate of its own.
fn field_validates(program: &ir::Program, table: &al_data::TableDef, f: usize) -> bool {
    program.objects[table.object as usize]
        .table
        .as_ref()
        .and_then(|t| t.fields.get(f))
        .is_some_and(|d| d.on_validate.is_some())
}

/// Whether global `g` of object `object` is an unbounded Text variable, as Kind (:433) and the parts' Info (:199) and Usage
/// (:273) of ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al are.
pub(super) fn text_global(program: &ir::Program, object: usize, g: usize) -> bool {
    program
        .objects
        .get(object)
        .and_then(|o| o.globals.get(g))
        .is_some_and(|s| matches!(s.ty, RtType::Text(None)))
}

/// The numbers of `field` and `const` conditions of the TableRelation of a later control (`Session::later_relation_counts`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) struct RelationCounts {
    field: usize,
    constant: usize,
}

impl RelationCounts {
    const fn new(field: usize, constant: usize) -> Self {
        Self { field, constant }
    }
}

// The properties a page of the page-with-code shape with other code (`CodedObjects::Extra`, `code_inserted_coded.rs`) may
// carry beyond the plain ones of its cells (al-runner issue 9602): ListNewLineExtraCodeCodedPageProperties.al (corpus pull
// request 1682, merged, not pinned yet, 5 of 5 green on Business Central 29.1 in 3 runs) measures the repro of the issue, which carries every kind
// below at once (:1304), and four pages that carry one kind each over the cells' page: the page's own properties (:1318), the
// field controls' (:1332), the actions (:1346) and the FactBoxes area over parts with their properties (:1360). In each cell
// BC shows and saves the rows as on the page without them. `coded_extra_shape` takes them under `PropertyKinds::Wide`; a page
// that needs them runs under the assumption `list-new-line-extra-code-coded-page-properties`.
//
// Each property is taken with the value form the cells give it: a caption, tooltip, image or obsolete text as a literal; the
// flags the cells set as the literal they set (Editable = true on the page and false on its parts, Extensible = false,
// BlankZero = true, DrillDown and Lookup = false, MultiLine = true, ShowCaption = false, IndentationColumn = 0, Style = Strong,
// ObsoleteState = Pending, UpdatePropagation = SubPart); an expression (Visible, Editable and Enabled on a control,
// CaptionClass) only in the cells' forms (`measured_expression`): a variable, an array element at a constant index, a field
// of Rec or of a record variable, or one comparison of such a value with a constant; StyleExpr only as the name of a
// variable or a field of Rec (`style_name`); IndentationColumn only as the literal 0. At each call the cells' Visible,
// Editable and Enabled expressions are true; a false one there is refused (`coded_expressions_true`). A systempart is no
// control of the page (`al-sema` pages.rs). A field control of the host may also carry Editable = true, Visible = false and
// Style = None as literals (ListNewLineExtraCodeCodedLiteralProperties.al, corpus pull request 1692, merged at 7a22983b, al-runner issue
// 9655: the repro :826 and one literal each :840, :854, :868); a page that does runs under
// `list-new-line-extra-code-coded-literal-properties` from its open on (`coded_literal_control_props`). A control whose
// Visible is the literal false is not on the test page: a read of it raises BC's error (`controls.rs`,
// testpage/TestPageFieldVisibleGroup_Tests.al:171).
/// Which properties `coded_extra_shape` takes: the cells' plain ones, or also those of ListNewLineExtraCodeCodedPageProperties.al.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum PropertyKinds {
    Plain,
    Wide,
    /// The plain ones and an action Visible that joins two comparisons (`joined_visible`), without a view: the page of
    /// ListNewLineExtraCodeCodedActionVisibleJoined.al, the one page whose cells measure that Visible true and changing
    /// (`refuse_joined_visible_true`). `coded_extra_shape` does not take it: the page runs under `Wide`.
    PlainJoined,
}

/// The properties beyond ApplicationArea and TableRelation that a related control carries under `PropertyKinds::Wide` in the
/// cells of ListNewLineExtraCodeCodedPagePropertiesRelation.al (corpus pull request 1737, merged at 8b14db4a, not pinned yet): StyleExpr and ToolTip on the
/// landing control (`coded_landing_related_field`, :568-642), Editable, Lookup and ToolTip on the later control over a table
/// field with code (`coded_later_related_with_code`, :1164-1241). A Caption there is the neighbor (RelationNeighbors.al), and
/// an Editable expression false at the SetValue is refused there as on any control (`coded_expressions_true`).
const RELATED_WIDE: (&[&str], &[&str]) = (&["styleexpr", "tooltip"], &["editable", "lookup", "tooltip"]);

/// An element of an array of the page that a field control shows (`Session::coded_array_element`): the array's global slot,
/// the index and the array's size.
#[derive(Clone, Copy)]
pub(super) struct ArrayElement {
    pub(super) array: usize,
    pub(super) index: i32,
    pub(super) size: i32,
}

/// The size of the array of ListNewLineExtraCodeCodedArrayElementControl.al :859, and the elements its controls show, each once.
const THIRTY_ELEMENTS: i32 = 30;
const THIRTY_SHOWN: std::ops::RangeInclusive<i32> = 1..=19;

/// The page properties of `coded_wide_page_property`, by name in sort order: under the sorted view a host carries them all or
/// none (`coded_extra_shape_as`).
pub(super) const SORTED_WIDE_PAGE: &[&str] = &["caption", "editable", "extensible"];

/// Where a control sits, for the properties it may carry under `PropertyKinds::Wide`.
#[derive(Clone, Copy)]
pub(super) enum Place {
    HostRepeater,
    HostField,
    HostActionGroup,
    HostAction,
    HostPart,
    PartGroup,
    PartField,
    PartAction,
}

/// The type of the global variable named `name` among `globals`, in any case.
fn global_type<'a>(globals: &'a [ir::Slot], name: &str) -> Option<&'a RtType> {
    let name = name.trim();
    globals
        .iter()
        .find(|g| g.name.eq_ignore_ascii_case(name))
        .map(|g| &g.ty)
}

/// A set of the literals of `literal_prop` that a control of the cells carries (`Session::literal_set`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum LiteralSet {
    /// Editable = true and Style = None (ListNewLineExtraCodeCodedLiteralProperties.al:296).
    EditableStyle,
    /// Visible = false and Editable = true (:297).
    HiddenEditable,
    /// Editable = true alone (:439).
    Editable,
    /// Style = None alone (:581).
    Style,
    /// Visible = false alone (:723).
    Hidden,
}

/// `e` without the conversions around it.
fn unconverted(e: &ir::Expr) -> &ir::Expr {
    match e {
        ir::Expr::Convert(_, x) => unconverted(x),
        e => e,
    }
}

/// Whether `value` is the literal `want`, in any case.
pub(super) fn lit(value: &ir::PropVal, want: &str) -> bool {
    matches!(value, ir::PropVal::Lit(v) if v.trim().trim_matches('\'').eq_ignore_ascii_case(want))
}

/// Whether host field control property `name` = `value` is one of the literals of ListNewLineExtraCodeCodedLiteralProperties.al
/// (issue 9655): Editable = true, Visible = false or Style = None. The one list the gate (`coded_wide_control_prop`, with the
/// binding rule of `coded_extra_shape_as`), the flag (`coded_literal_control_props`) and the refused SetValue
/// (`coded_expressions_true`) read.
fn literal_prop(name: &str, value: &ir::PropVal) -> bool {
    match name {
        "editable" => lit(value, "true"),
        "visible" => lit(value, "false"),
        "style" => lit(value, "none"),
        _ => false,
    }
}

impl Session {
    /// Whether host page property `(name, value)`, beyond `pinned_property`, is one the repro of 9602 and the page cell declare
    /// (:1304, :1318): Caption, Editable = true, Extensible = false.
    pub(super) fn coded_wide_page_property((name, value): &(String, String)) -> bool {
        match name.to_ascii_lowercase().as_str() {
            "caption" => true,
            "editable" => value.trim().eq_ignore_ascii_case("true"),
            "extensible" => value.trim().eq_ignore_ascii_case("false"),
            _ => false,
        }
    }

    /// Whether page `page` of object `object`, over table `table`, has the controls of the page of
    /// ListNewLineExtraCodeCodedSortedViewPagePropertiesRelationSix.al (corpus pull request 1845, :296-:434) slot by slot
    /// (`SORTED_RELATION_SIX_PAGE`), with the later control `later` in the Value slot and its Editable a Boolean variable of
    /// the page (:331). Each clause keeps main's refusal with its neighbors, which BC 29.1 shows and saves (3 runs of 3;
    /// review of al-runner PR 10037, 2026-12-03), all named NewLine_SortedViewPagePropertiesLaterRelationSixConditions...:
    /// - the order and count of the slots: ...BesideAThirdCodedControl, ...InTheLastSlot, ...BesideANinthField;
    /// - a control of a kind no slot has: ...BesideAnActionGroup, and ...BesideAPromotedAction, an actionref without an
    ///   OnAction (a control of another kind is always one more on this page, so the count refuses both too);
    /// - ApplicationArea on every control but the repeater: ...BesideAFieldWithoutApplicationArea,
    ///   ...BesideAPartWithoutApplicationArea;
    /// - no property on the repeater: ...WithACaptionedRepeater;
    /// - no property but ApplicationArea on a field of Rec: ...BesideAStrongStyle, ...BesideAReadOnlyRecField;
    /// - a Text field of Rec: ...BesideAnIntegerField; without an OnValidate of its own but in the landing's slot:
    ///   ...BesideAFieldWithCodeInAPlainSlot;
    /// - the variable's slot bound to a variable: ...WithTheVariableSlotOnARecField, an unbounded Text one:
    ///   ...WithACodeVariableInTheVariableSlot, ...WithABoundedTextVariableInTheVariableSlot, and with no trigger: ...WithACodedVariableField; an array element, bound by
    ///   an expression with its setter, fails both binding and trigger (...BesideAnArrayElementControl);
    /// - no property but ApplicationArea and Editable = false on the variable's field: ...BesideAToolTipOnTheVariableField,
    ///   ...WithAnEditableExpressionOnTheVariableField; Editable present: ...BesideAnEditableVariableField;
    /// - an OnAction on an action: ...BesideAnActionWithoutCode; no property but ApplicationArea: ...BesideACaptionedAction;
    /// - the later control's Editable a Boolean variable: ...WithAComparedEditable.
    ///
    /// The parts are `coded_extra_parts`'s under `PartsFit::RelationSix` (`sorted_parts_six`). The two actions are in
    /// `actions`' slots (`JoinedBeside::relation_six_actions`): `Action` twice on 1845's page, `JoinedAction` first on 1908's.
    pub(super) fn sorted_relation_six_page(
        engine: &crate::Engine,
        object: usize,
        page: &ir::Page,
        table: &al_data::TableDef,
        later: &ir::Control,
        actions: [RelationSixSlot; 2],
    ) -> bool {
        use RelationSixSlot::*;
        let program = &engine.program;
        let slot = |c: &ir::Control| {
            if c.kind != ir::ControlKind::Repeater && c.prop("applicationarea").is_none() {
                return None;
            }
            if std::ptr::eq(c, later) {
                return boolean_variable_prop(program, object, c, "editable").map(|_| Later);
            }
            let only = |names: &[&str]| {
                c.props
                    .iter()
                    .all(|(k, v)| names.contains(&k.as_str()) && Self::plain_prop(k, v))
            };
            let triggers: Vec<&str> = c.triggers.iter().map(|(n, _)| n.as_str()).collect();
            let field =
                matches!(c.binding, ir::Binding::Field(f) if text_field(table, f)) && only(&["applicationarea"]);
            let plain_field =
                field && !matches!(c.binding, ir::Binding::Field(f) if field_validates(program, table, f));
            let variable = matches!(c.binding, ir::Binding::Var(g) if text_global(program, object, g));
            match (&c.kind, triggers.as_slice()) {
                (ir::ControlKind::Repeater, []) if c.props.is_empty() => Some(Repeater),
                (ir::ControlKind::Field, []) if plain_field => Some(Field),
                (ir::ControlKind::Field, ["onvalidate"]) if field => Some(CodedField),
                (ir::ControlKind::Field, [])
                    if variable && only(&["applicationarea", "editable"]) && c.prop("editable").is_some() =>
                {
                    Some(ReadOnlyVariable)
                }
                (ir::ControlKind::Part, []) => Some(Part),
                (ir::ControlKind::Action, ["onaction"]) if only(&["applicationarea"]) => Some(Action),
                (ir::ControlKind::Action, ["onaction"])
                    if c.prop("caption").is_some() && only(&["applicationarea", "caption"]) =>
                {
                    Some(CaptionedAction)
                }
                (ir::ControlKind::Action, ["onaction"])
                    if c.prop("visible").is_some()
                        && c.props.iter().all(|(k, v)| match k.as_str() {
                            "visible" => Self::joined_visible(engine, object, v),
                            _ => k == "applicationarea" && Self::plain_prop(k, v),
                        }) =>
                {
                    Some(JoinedAction)
                }
                _ => None,
            }
        };
        let mut want = SORTED_RELATION_SIX_PAGE;
        want[SORTED_RELATION_SIX_FIRST_ACTION..].copy_from_slice(&actions);
        page.controls.iter().map(slot).eq(want.into_iter().map(Some))
    }

    /// Whether part page property `(name, value)` is one the parts of the repro of 9602 declare (:1360): PageType and
    /// SourceTable as the cells' parts do, Caption, Editable = false, UsageCategory, ApplicationArea, Extensible = false.
    pub(super) fn coded_wide_part_page_property((name, value): &(String, String)) -> bool {
        match name.to_ascii_lowercase().as_str() {
            "pagetype" | "sourcetable" | "caption" | "usagecategory" | "applicationarea" => true,
            "editable" | "extensible" => value.trim().eq_ignore_ascii_case("false"),
            _ => false,
        }
    }

    /// Whether a field control of page `page` carries one of the literals of ListNewLineExtraCodeCodedLiteralProperties.al
    /// (issue 9655): Editable = true, Visible = false or Style = None (`literal_prop`).
    pub(super) fn coded_literal_control_props(page: &ir::Page) -> bool {
        Self::literal_controls(page).next().is_some()
    }

    /// The field controls of page `page` that carry a literal of `literal_prop`.
    fn literal_controls(page: &ir::Page) -> impl Iterator<Item = &ir::Control> {
        page.controls
            .iter()
            .filter(|c| c.kind == ir::ControlKind::Field && Self::carries_literal(c))
    }

    /// Whether control `c` is bound to a field of `table` that declares a TableRelation of its own (the landing shape of
    /// ListNewLineExtraCodeCodedLandingFieldRelation.al, `coded_landing_field_relation`).
    fn coded_field_has_relation(engine: &crate::Engine, c: &ir::Control, table: &al_data::TableDef) -> bool {
        let ir::Binding::Field(f) = c.binding else {
            return false;
        };
        engine.program.objects[table.object as usize]
            .table
            .as_ref()
            .and_then(|t| t.fields.get(f))
            .is_some_and(|d| d.relation)
    }

    /// Whether field control `c` carries one of the literals of `literal_prop`.
    fn carries_literal(c: &ir::Control) -> bool {
        c.props.iter().any(|(k, v)| literal_prop(k, v))
    }

    /// The set of literals of `literal_prop` field control `c` carries, when it is a set the cells give one control:
    /// ListNewLineExtraCodeCodedLiteralProperties.al :296 (Editable = true and Style = None), :297 (Visible = false and
    /// Editable = true), :439, :581 and :723 (each alone). Visible = false with Style = None, and all three, are none.
    fn literal_set(c: &ir::Control) -> Option<LiteralSet> {
        let has = |k: &str| c.prop(k).is_some_and(|v| literal_prop(k, v));
        match (has("editable"), has("visible"), has("style")) {
            (true, false, true) => Some(LiteralSet::EditableStyle),
            (true, true, false) => Some(LiteralSet::HiddenEditable),
            (true, false, false) => Some(LiteralSet::Editable),
            (false, false, true) => Some(LiteralSet::Style),
            (false, true, false) => Some(LiteralSet::Hidden),
            _ => None,
        }
    }

    /// Whether field control `c`, which carries literals, carries them as a control of the cells does (review of al-runner PR
    /// 9666, 2026-12-02): besides ApplicationArea nothing but the literals, in a set the cells give one control, Editable =
    /// true with Style = None, Visible = false with Editable = true, or one of them alone
    /// (ListNewLineExtraCodeCodedLiteralProperties.al :826 with both pairs, :840, :854, :868 each alone; the same on the page
    /// with every property kind, ListNewLineExtraCodeCodedPagePropertiesLiteralProperties.al :559-:629). Visible = false with
    /// Style = None, all three, and another property on the control (a StyleExpr beside Style = None) are the neighbors
    /// (LiteralSetNeighbors.al, which BC 29.1 shows and saves, 3 runs of 3).
    fn measured_literal_set(c: &ir::Control) -> bool {
        c.props
            .iter()
            .all(|(k, v)| k == "applicationarea" || literal_prop(k, v))
            && Self::literal_set(c).is_some()
    }

    /// Whether a control or a part no cell measures beside a joined Visible (`coded_joined_visible_page`) or a literal control
    /// (`literal_composition_measured` in `coded_extra_shape_as`) stands on host `st`: an array-element control
    /// (`coded_array_element_page`), a cue-group part (`coded_cue_part`) or a FactBox that enqueues its task through a
    /// procedure (`coded_indirect_enqueue_page`) (reviews of al-runner PRs 9735 and 9666, 2026-12-02 and 2026-12-03).
    fn coded_beside_unmeasured(engine: &crate::Engine, st: &St) -> bool {
        Self::coded_array_element_page(engine, st)
            || Self::coded_cue_part(engine, st)
            || Self::coded_indirect_enqueue_page(engine, st)
    }

    /// Whether the third part of host `st` is a cue-group part (`coded_cue_group_part`; the cells put it only there).
    pub(super) fn coded_cue_part(engine: &crate::Engine, st: &St) -> bool {
        st.borrow()
            .parts
            .last()
            .is_some_and(|(_, part)| Self::coded_cue_group_part(page_of(engine, part)))
    }

    /// Whether a part of host `st` has an OnPageBackgroundTaskError trigger (ListNewLineExtraCodeCodedTaskError.al:135-192).
    pub(super) fn coded_task_error_part(engine: &crate::Engine, st: &St) -> bool {
        st.borrow().parts.iter().any(|(_, part)| {
            page_of(engine, part)
                .triggers
                .iter()
                .any(|(n, _)| n == "onpagebackgroundtaskerror")
        })
    }

    /// Whether host `st` has a control bound to an element of an array of the page (`coded_array_element_binding`).
    pub(super) fn coded_array_element_page(engine: &crate::Engine, st: &St) -> bool {
        let object = st.borrow().object as usize;
        page_of(engine, st)
            .controls
            .iter()
            .any(|c| Self::coded_array_element_binding(engine, object, c))
    }

    /// Whether a part of host `st` enqueues its task through a procedure (`coded_indirect_enqueue_procedure`).
    pub(super) fn coded_indirect_enqueue_page(engine: &crate::Engine, st: &St) -> bool {
        st.borrow()
            .parts
            .iter()
            .any(|(_, part)| Self::coded_indirect_enqueue_procedure(engine, part).is_some())
    }

    /// The procedure of part `part` through which its OnAfterGetCurrRecord, enqueuing no task itself, enqueues the task
    /// (`coded_enqueue_procedure`).
    pub(super) fn coded_indirect_enqueue_procedure(engine: &crate::Engine, part: &St) -> Option<usize> {
        let object = part.borrow().object as usize;
        page_of(engine, part).triggers.iter().find_map(|(n, r)| {
            (n == "onaftergetcurrrecord"
                && !Self::routine_calls(engine, object, *r, &[ids::PAGE_ENQUEUEBACKGROUNDTASK_1]))
            .then(|| Self::coded_enqueue_procedure(engine, object, *r))
            .flatten()
        })
    }

    /// Whether host `st` has an action whose Visible joins two comparisons (`joined_visible`).
    fn coded_joined_visible_page(engine: &crate::Engine, st: &St) -> bool {
        !Self::coded_joined_actions(engine, st).is_empty()
    }

    /// The actions of host `st` whose Visible joins two comparisons (`joined_visible`).
    pub(super) fn coded_joined_actions(engine: &crate::Engine, st: &St) -> Vec<usize> {
        let object = st.borrow().object as usize;
        page_of(engine, st)
            .controls
            .iter()
            .enumerate()
            .filter(|(_, c)| {
                c.kind == ir::ControlKind::Action
                    && c.prop("visible")
                        .is_some_and(|v| Self::joined_visible(engine, object, v))
            })
            .map(|(i, _)| i)
            .collect()
    }

    /// Whether field control `control` of page `object` is bound, read-only, to an element of an array variable of the
    /// page at a constant index, as the controls of ListNewLineExtraCodeCodedArrayElementControl.al are (corpus pull
    /// request 1693, merged at 787bf7de, not pinned yet, al-runner issue 9655), in a shape the cells measure, by
    /// equality (review of al-runner PR 9693, 2026-11-30 16:19Z): `Extra[1]` of an `array[2] of Text`, with
    /// CaptionClass `ExtraCaption[1]` :691 or without :705, the element set in OnAfterGetRecord :719, with a ToolTip
    /// :775; `Extra[1]` of an `array[2] of Text[30]` with that CaptionClass :789, :803; and `Extra[1]` to `Extra[19]`
    /// of an `array[30] of Text[30]`, each with CaptionClass `ExtraCaption[n]` :859. The CaptionClass is the element at
    /// the same index of an array of the same type. A comparison of the element, an array of Decimal, `Extra[2]` of two
    /// elements, an index outside the array, three elements, Text[250] and `Extra[20]` of thirty are the neighbors
    /// (ReviewNeighbors.al, IndexNeighbors.al). A page with such a control runs under
    /// `list-new-line-extra-code-coded-array-element-control` from its open on.
    pub(super) fn coded_array_element_binding(engine: &crate::Engine, object: usize, control: &ir::Control) -> bool {
        Self::coded_array_element(engine, object, control).is_some()
    }

    /// The array element field control `control` of page `object` shows under `coded_array_element_binding`.
    pub(super) fn coded_array_element(
        engine: &crate::Engine,
        object: usize,
        control: &ir::Control,
    ) -> Option<ArrayElement> {
        let ir::Binding::Expr(r) = control.binding else {
            return None;
        };
        let o = engine.program.objects.get(object)?;
        // `exit(<array>[<constant>])` of routine `r`: the array's global slot and the index.
        let element = |r: usize| -> Option<(usize, i32)> {
            let stmts = o.routines.get(r)?.body.stmts();
            let [ir::Stmt::Exit(Some(e))] = stmts.as_slice() else {
                return None;
            };
            let mut e = e;
            while let ir::Expr::Convert(_, x) = e {
                e = x;
            }
            let ir::Expr::Load(ir::Place::Index(base, index)) = e else {
                return None;
            };
            let ir::Place::Global(g) = **base else {
                return None;
            };
            match index.as_slice() {
                [ir::Expr::Const(ir::Const::Integer(i))] => Some((g, *i)),
                _ => None,
            }
        };
        let (g, i) = element(r)?;
        let ty = o.globals.get(g).map(|s| &s.ty);
        let Some(RtType::Array(dims, el)) = ty else {
            return None;
        };
        let RtType::Text(len) = **el else {
            return None;
        };
        let caption = match control.prop("captionclass") {
            None => None,
            Some(ir::PropVal::Routine(c)) => match element(*c) {
                Some((g2, j)) if j == i && g2 != g && o.globals.get(g2).map(|s| &s.ty) == ty => Some(true),
                _ => Some(false),
            },
            Some(_) => Some(false),
        };
        let measured = match (dims.as_slice(), len, i) {
            ([2], None, 1) => caption != Some(false),
            ([2], Some(30), 1) => caption == Some(true),
            ([n], Some(30), i) if *n as i32 == THIRTY_ELEMENTS && THIRTY_SHOWN.contains(&i) => caption == Some(true),
            _ => false,
        };
        measured.then(|| ArrayElement {
            array: g,
            index: i,
            size: dims[0] as i32,
        })
    }

    /// Whether a part page `page` has a cuegroup, or a field with DrillDown = true or Style = Unfavorable, as the third FactBox
    /// of ListNewLineExtraCodeCodedCueGroupPart.al does (corpus pull request 1694, merged at 64124a5b, not pinned yet,
    /// al-runner issue 9655: the repro :996, a plain cue field :1010, the drill-down field outside a cuegroup :1024, a cuegroup
    /// with a Caption :1038, the reporter's two cuegroups :1052; no cell drills down; the combinations taken are
    /// `cue_marks_measured`'s). A host with such a part runs under `list-new-line-extra-code-coded-cue-group-part` from its open
    /// on.
    pub(super) fn coded_cue_group_part(page: &ir::Page) -> bool {
        page.controls.iter().any(|c| {
            c.kind == ir::ControlKind::CueGroup
                || (c.kind == ir::ControlKind::Field
                    && c.props.iter().any(|(k, v)| match k.as_str() {
                        "drilldown" => lit(v, "true"),
                        "style" => lit(v, "unfavorable"),
                        _ => false,
                    }))
        })
    }

    /// Whether the cue marks of part page `page` (object `object`) are a combination the cells of
    /// ListNewLineExtraCodeCodedCueGroupPart.al measure, by equality (review of al-runner PR 9708, 2026-11-30 16:28Z): one
    /// cuegroup, with no property or a Caption, holding one field bound to an Integer variable of the page that has
    /// ApplicationArea only (:1010) or ApplicationArea, DrillDown = true, Style = Unfavorable and an OnDrillDown trigger
    /// together (:996, :1038); or the reporter's two captioned cuegroups of nine and two fields bound to Integer fields of a
    /// temporary record, each with a Caption, DrillDown = true, Style = Unfavorable, a StyleExpr naming a Boolean variable of
    /// the page and an OnDrillDown trigger (:1052); or, with no cuegroup, one field outside it bound to an Integer variable of
    /// the page with the three marks together (:1024). No other field of the part carries a StyleExpr. Style or DrillDown
    /// alone, a field of Rec, two fields or an action in a cuegroup are the neighbors (CueNeighbors.al); a StyleExpr on a
    /// field of Rec or a Text variable, a Decimal cue, two marked fields outside a cuegroup, one next to either cuegroup
    /// layout, and a StyleExpr on the part's other field keep main's way (CueReviewNeighbors.al; review of al-runner PR 9708
    /// in merge train 9851, 2026-12-01 06:21Z). With `joined_cue` only the cue part of that page of corpus pull request 1908
    /// or its follow-up (below).
    pub(super) fn cue_marks_measured(
        engine: &crate::Engine,
        object: usize,
        page: &ir::Page,
        joined_cue: Option<JoinedCue>,
    ) -> bool {
        let o = &engine.program.objects[object];
        fn names(c: &ir::Control) -> Vec<&str> {
            let mut n: Vec<&str> = c.props.iter().map(|(k, _)| k.as_str()).collect();
            n.sort_unstable();
            n
        }
        let marks = |c: &ir::Control| {
            c.props.iter().all(|(k, v)| match k.as_str() {
                "drilldown" => lit(v, "true"),
                "style" => lit(v, "unfavorable"),
                "styleexpr" => matches!(v, ir::PropVal::Lit(t) if global_type(&o.globals, t) == Some(&RtType::Boolean)),
                _ => matches!(v, ir::PropVal::Lit(_)),
            })
        };
        let drills = |c: &ir::Control| {
            c.triggers.iter().any(|(n, _)| n == "ondrilldown")
                && c.triggers.iter().all(|(n, _)| n == "ondrilldown" || n == "__sourceset")
        };
        let var = |c: &ir::Control| matches!(c.binding, ir::Binding::Var(g) if o.globals.get(g).is_some_and(|s| s.ty == RtType::Integer));
        let plain = |c: &ir::Control| var(c) && names(c) == ["applicationarea"] && c.triggers.is_empty();
        let drill =
            |c: &ir::Control| var(c) && names(c) == ["applicationarea", "drilldown", "style"] && marks(c) && drills(c);
        let temp_integer = |c: &ir::Control| {
            let ir::Binding::Expr(r) = c.binding else {
                return false;
            };
            let Some(routine) = o.routines.get(r) else {
                return false;
            };
            let stmts = routine.body.stmts();
            let [ir::Stmt::Exit(Some(e))] = stmts.as_slice() else {
                return false;
            };
            let field = match e {
                ir::Expr::Load(ir::Place::Field(base, f)) => match **base {
                    ir::Place::Global(g) => Some((g, *f)),
                    _ => None,
                },
                ir::Expr::FieldOf(x, f) => match **x {
                    ir::Expr::Load(ir::Place::Global(g)) => Some((g, *f)),
                    _ => None,
                },
                _ => None,
            };
            field.is_some_and(|(g, f)| match o.globals.get(g).map(|s| &s.ty) {
                Some(RtType::Record(t, true)) => engine
                    .tables
                    .get(*t as usize)
                    .and_then(Option::as_ref)
                    .and_then(|t| t.fields.get(f))
                    .is_some_and(|d| d.ty == RtType::Integer),
                _ => false,
            })
        };
        let counted = |c: &ir::Control| {
            temp_integer(c) && names(c) == ["caption", "drilldown", "style", "styleexpr"] && marks(c) && drills(c)
        };
        let cues: Vec<usize> = (0..page.controls.len())
            .filter(|&i| page.controls[i].kind == ir::ControlKind::CueGroup)
            .collect();
        let in_cue = |c: &ir::Control| c.parent.is_some_and(|p| cues.contains(&p));
        let children = |i: usize| {
            page.controls
                .iter()
                .filter(move |c| c.parent == Some(i))
                .collect::<Vec<_>>()
        };
        let captioned = |i: usize| names(&page.controls[i]) == ["caption"];
        let outside: Vec<&ir::Control> = page
            .controls
            .iter()
            .filter(|c| c.kind == ir::ControlKind::Field && !in_cue(c))
            .filter(|c| c.props.iter().any(|(k, _)| k == "drilldown" || k == "style"))
            .collect();
        let styled_in_cue = page
            .controls
            .iter()
            .filter(|c| c.kind == ir::ControlKind::Field && c.prop("styleexpr").is_some())
            .all(in_cue);
        let bare = match outside.as_slice() {
            [] => !cues.is_empty(),
            [c] => cues.is_empty() && drill(c),
            _ => false,
        };
        let grouped = match cues.as_slice() {
            [] => true,
            [i] => {
                (names(&page.controls[*i]).is_empty() || captioned(*i))
                    && matches!(children(*i).as_slice(), [c] if c.kind == ir::ControlKind::Field && (plain(c) || drill(c)))
            }
            [a, b] => {
                let (ka, kb) = (children(*a), children(*b));
                captioned(*a)
                    && captioned(*b)
                    && ka.len() == 9
                    && kb.len() == 2
                    && ka
                        .iter()
                        .chain(&kb)
                        .all(|c| c.kind == ir::ControlKind::Field && counted(c))
            }
            _ => false,
        };
        // Beside the joined Visible of ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBeside.al (corpus
        // pull request 1908, open; `JoinedBeside::Cue` and `Three`, `JoinedCue::Usage`) only its Usage part (:349, :511), and
        // that part nowhere else: the Text control Usage outside the cuegroup with Caption, ToolTip, a StyleExpr naming a Text
        // variable and an OnDrillDown (:363), then the captioned cuegroup Counts (:375) holding the drill-down Hits of :1038
        // (:378) and Total over a field of a temporary record with Caption, ToolTip and the same StyleExpr (:389). The
        // corpus follow-up of 1908 (not yet opened),
        // ListNewLineExtraCodeCodedSortedViewPagePropertiesActionVisibleJoinedBesideShapes.al, measures that part on the page
        // with no Visible on an action (`JoinedBeside::CueUnjoined`, :38, :2721), and beside either joined form the part of
        // ListNewLineExtraCodeCodedCueGroupPart.al :197-:211 (`JoinedCue::Layout`, :832-:849, :2805, :2819): the Usage
        // control over
        // a Text variable with ApplicationArea alone, then a cuegroup with no property holding the drill-down Hits alone.
        // Beside the joined Visible another cue part of main's arms keeps main's way.
        let described = |c: &ir::Control| {
            names(c) == ["applicationarea", "caption", "styleexpr", "tooltip"]
                && c.props.iter().all(|(k, v)| match (k.as_str(), v) {
                    ("styleexpr", ir::PropVal::Lit(t)) => global_type(&o.globals, t) == Some(&RtType::Text(None)),
                    (_, v) => matches!(v, ir::PropVal::Lit(_)),
                })
        };
        let text =
            |c: &ir::Control| matches!(c.binding, ir::Binding::Var(g) if text_global(&engine.program, object, g));
        let usage = |c: &ir::Control| text(c) && described(c) && drills(c);
        let total =
            |c: &ir::Control| temp_integer(c) && described(c) && c.triggers.iter().all(|(n, _)| n == "__sourceset");
        let field = |c: &ir::Control| c.kind == ir::ControlKind::Field;
        match joined_cue {
            Some(JoinedCue::Usage) => matches!(page.controls.as_slice(), [u, g, h, t]
                if field(u) && !in_cue(u) && usage(u)
                    && g.kind == ir::ControlKind::CueGroup && captioned(1)
                    && field(h) && h.parent == Some(1) && drill(h)
                    && field(t) && t.parent == Some(1) && total(t)),
            Some(JoinedCue::Layout) => matches!(page.controls.as_slice(), [u, g, h]
                if field(u) && !in_cue(u) && text(u) && names(u) == ["applicationarea"] && u.triggers.is_empty()
                    && g.kind == ir::ControlKind::CueGroup && g.props.is_empty()
                    && field(h) && h.parent == Some(1) && drill(h)),
            None => styled_in_cue && bare && grouped,
        }
    }

    /// Whether a field control of part page `page` (object `object`) shows a FlowField or FlowFilter: a field of Rec, or a field
    /// of a record variable read through its binding, that is not stored. The cells' cue shows a page variable (:996) or the field of a temporary record (:1052); a cue
    /// over a FlowField is a neighbor (ReviewNeighbors.al, NewLine_CueFieldBoundToAFlowField).
    fn binds_flow_field(engine: &crate::Engine, object: usize, page: &ir::Page) -> bool {
        let o = &engine.program.objects[object];
        let table_of = |slot: usize| match o.globals.get(slot).map(|g| &g.ty) {
            Some(RtType::Record(t, _)) => engine.tables.get(*t as usize).and_then(Option::as_ref),
            _ => None,
        };
        let unstored = |slot: Option<usize>, f: usize| {
            slot.and_then(table_of)
                .and_then(|t| t.fields.get(f))
                .is_some_and(|d| !d.stored)
        };
        page.controls
            .iter()
            .filter(|c| c.kind == ir::ControlKind::Field)
            .any(|c| match c.binding {
                ir::Binding::Field(f) => unstored(o.rec_slot, f),
                ir::Binding::Expr(r) => o.routines.get(r).is_some_and(|routine| {
                    let mut flow = false;
                    al_ir::types::for_each_expr_post(routine.body.stmts(), &mut |e| {
                        if let ir::Expr::Load(ir::Place::Field(base, f)) = e
                            && let ir::Place::Global(g) = **base
                        {
                            flow |= unstored(Some(g), *f);
                        }
                    });
                    flow
                }),
                _ => false,
            })
    }

    /// Whether routine `routine` of part `object` (its OnAfterGetCurrRecord) enqueues the page background task through a
    /// procedure of the part it calls without arguments, which calls `CurrPage.EnqueueBackgroundTask` itself, as the third
    /// FactBox of ListNewLineExtraCodeCodedIndirectEnqueue.al does (corpus pull request 1695, al-runner issue 9655: a local
    /// procedure :588, one that is not local :602), in the cells' shape (review of al-runner PR 9713, 2026-11-30 09:31Z): the
    /// trigger makes exactly one call to such a procedure, as a statement of its own body, and the procedure has no attribute and
    /// no return value. A procedure that enqueues through another call, one called twice and a TryFunction keep main's way (the
    /// neighbors NewLine_FactBoxEnqueuesItsTaskTwoProcedureCallsDeep, ReviewNeighbors.al). A host with such a part runs under
    /// `list-new-line-extra-code-coded-indirect-enqueue` from its open on.
    pub(super) fn coded_enqueue_through_procedure(engine: &crate::Engine, object: usize, routine: usize) -> bool {
        Self::coded_enqueue_procedure(engine, object, routine).is_some()
    }

    /// The procedure through which routine `routine` of part `object` enqueues its task under
    /// `coded_enqueue_through_procedure`.
    pub(super) fn coded_enqueue_procedure(engine: &crate::Engine, object: usize, routine: usize) -> Option<usize> {
        let o = engine.program.objects.get(object)?;
        let r = o.routines.get(routine)?;
        let enqueuer = |e: &ir::Expr| match e {
            ir::Expr::Call {
                object: c,
                routine: p,
                instance: None,
                args,
                ..
            } if *c == object && args.is_empty() => {
                Self::routine_calls(engine, object, *p, &[ids::PAGE_ENQUEUEBACKGROUNDTASK_1]).then_some(*p)
            }
            _ => None,
        };
        let mut calls = 0;
        al_ir::types::for_each_expr_post(r.body.stmts(), &mut |e| calls += usize::from(enqueuer(e).is_some()));
        let statement = r.body.stmts().iter().find_map(|s| match s {
            ir::Stmt::Expr(e) => enqueuer(e),
            _ => None,
        });
        (calls == 1).then_some(statement).flatten().filter(|&p| {
            o.routines
                .get(p)
                .is_some_and(|callee| callee.attributes.is_empty() && callee.ret.is_none())
        })
    }

    /// Whether control property `name` = `value` of object `object`, at `place`, is one the cells of 9602 carry there, in the
    /// form they carry it.
    pub(super) fn coded_wide_control_prop(
        engine: &crate::Engine,
        object: usize,
        place: Place,
        name: &str,
        value: &ir::PropVal,
    ) -> bool {
        let pure = || matches!(value, ir::PropVal::Routine(r) if Self::measured_expression(engine, object, *r));
        let text = || matches!(value, ir::PropVal::Lit(_));
        // BC compiles StyleExpr on the client when the page opens, and the runner does not evaluate it: the cells name a variable
        // of the page or a field of Rec (:1332, :1360); an expression there fails on BC (the neighbor
        // NewLine_StyleExprAsAnExpression), and a bare procedure name is no cell's (review of al-runner PR 9617, 11:37Z).
        let named = || matches!(value, ir::PropVal::Lit(v) if Self::style_name(engine, object, v));
        match (place, name) {
            (Place::HostRepeater, "caption") => text(),
            (Place::HostRepeater, "indentationcolumn") => lit(value, "0"),
            (Place::HostField, "applicationarea" | "caption" | "tooltip" | "obsoletetag" | "obsoletereason") => text(),
            // Editable = true, Visible = false and Style = None as literals: ListNewLineExtraCodeCodedLiteralProperties.al
            // (issue 9655, `literal_prop`; `coded_extra_shape_as` takes them only on a control bound to a field of Rec without
            // a TableRelation, in the sets and compositions of `measured_literal_set` and `literal_alone`).
            (Place::HostField, "editable") => lit(value, "false") || literal_prop(name, value) || pure(),
            (Place::HostField, "styleexpr") => named(),
            (Place::HostField, "visible") => literal_prop(name, value) || pure(),
            (Place::HostField, "captionclass") => pure(),
            (Place::HostField, "style") => lit(value, "strong") || literal_prop(name, value),
            (Place::HostField, "blankzero") => lit(value, "true"),
            (Place::HostField, "drilldown" | "lookup") => lit(value, "false"),
            (Place::HostField, "obsoletestate") => lit(value, "pending"),
            (Place::HostActionGroup, "caption") => text(),
            (Place::HostAction, "applicationarea" | "caption" | "image" | "tooltip") => text(),
            (Place::HostAction, "visible") => pure() || Self::joined_visible(engine, object, value),
            (Place::HostAction, "enabled") => pure(),
            (Place::HostPart, "applicationarea" | "subpagelink") => text(),
            (Place::HostPart, "updatepropagation") => lit(value, "subpart"),
            (Place::PartGroup, "caption") => text(),
            (Place::PartField, "applicationarea" | "caption" | "tooltip") => text(),
            (Place::PartField, "multiline") => lit(value, "true"),
            (Place::PartField, "showcaption") => lit(value, "false"),
            // DrillDown = true and Style = Unfavorable on a part's field: ListNewLineExtraCodeCodedCueGroupPart.al (issue 9655,
            // `coded_cue_group_part`).
            (Place::PartField, "drilldown") => lit(value, "true"),
            (Place::PartField, "style") => lit(value, "unfavorable"),
            (Place::PartField, "styleexpr") => named(),
            (Place::PartAction, "applicationarea" | "caption" | "image" | "tooltip") => text(),
            _ => false,
        }
    }

    /// Whether routine `routine` of object `object` (a property expression or a read-only binding) is one of the forms the
    /// cells use (:1304-:1360; review of al-runner PR 9617, 11:37Z): `exit` of a variable of the page, an element of an array
    /// variable at a constant index, a field of Rec or of a record variable (a temporary record), or one `=` or `<>`
    /// comparison of such a value with a constant. Arithmetic, which BC may fail on when it evaluates the expression, and any
    /// call are other forms.
    pub(super) fn measured_expression(engine: &crate::Engine, object: usize, routine: usize) -> bool {
        let Some(e) = Self::exit_expression(engine, object, routine) else {
            return false;
        };
        Self::measured_comparison(e) || Self::measured_value(e)
    }

    /// Whether host action property Visible `value` of object `object` is one of the two forms of
    /// ListNewLineExtraCodeCodedActionVisibleJoined.al (corpus pull request 1720, merged at cc583dc5, not pinned yet,
    /// al-runner issues 9731 and 9732; no cell touches the action), over fields of Rec with any constants:
    /// `(Rec.<enum field> = <value>) and (Rec.<Integer field> <> <number>)`, false on the new line :553 and true :581;
    /// `(Rec.<enum field> = <value>) or (Rec.<the same field> = <value>)`,
    /// false :567 and true :595. The expression may change while the page is open, through Rec or through another record, at
    /// the landing or at the later SetValue (ListNewLineExtraCodeCodedActionVisibleJoinedChanged.al, corpus pull request 1809,
    /// open, the cells :564-800, both forms both ways at each of the four; reviews of al-runner PR 9735, 2026-12-01 16:28Z,
    /// and of corpus pull request 1809, 2026-12-02 00:37Z). With every property kind of
    /// ListNewLineExtraCodeCodedPageProperties.al, and with the sorted view with or without them:
    /// ListNewLineExtraCodeCodedPagePropertiesActionVisibleJoined.al (corpus pull request 1853, open), :570, :584, :1721,
    /// :1735 and :2864-:2906; beside an array-element control, a cue-group part, a FactBox enqueuing its task through a procedure
    /// or a control with a TableRelation it keeps main's way (`coded_extra_shape_as`). Off 1720's page without a view it runs
    /// only false at every call (`refuse_joined_visible_true`). Three comparisons, an `or` of an enum and an Integer comparison,
    /// an `and` of two enum comparisons, an Integer field compared with an enum value and a variable operand keep main's way
    /// (the neighbors, reviews of al-runner PR 9735, 2026-11-30 and 2026-12-01 16:28Z). A page with such an action runs under
    /// `list-new-line-extra-code-coded-joined-visible` from its open on.
    pub(super) fn joined_visible(engine: &crate::Engine, object: usize, value: &ir::PropVal) -> bool {
        let ir::PropVal::Routine(r) = value else {
            return false;
        };
        let Some(o) = engine.program.objects.get(object) else {
            return false;
        };
        let Some(rec) = o.rec_slot else {
            return false;
        };
        let table = match o.globals.get(rec).map(|g| &g.ty) {
            Some(RtType::Record(t, _)) => engine.tables.get(*t as usize).and_then(Option::as_ref),
            _ => None,
        };
        // `Rec.<field> <op> <constant>`: the field's position and the constant.
        let compare = |e: &ir::Expr, op: ir::BinOp| -> Option<(usize, ir::Const)> {
            let ir::Expr::Binary(found, a, b) = e else {
                return None;
            };
            let field = match unconverted(a) {
                ir::Expr::Load(ir::Place::Field(base, f)) if **base == ir::Place::Global(rec) => *f,
                ir::Expr::FieldOf(x, f) if **x == ir::Expr::Load(ir::Place::Global(rec)) => *f,
                _ => return None,
            };
            match unconverted(b) {
                ir::Expr::Const(c) if *found == op => Some((field, c.clone())),
                _ => None,
            }
        };
        // The declared type of field `f` of Rec.
        let field_ty = |f: usize| table.and_then(|t| t.fields.get(f)).map(|x| &x.ty);
        // The field is of the constant's enum, as `integer_ne` checks the Integer side (review of al-runner PR 9735, 2026-12-01
        // 16:28Z): an Integer field compared with an enum value, which BC compiles with warning AL0603, is the neighbor
        // NewLine_ActionVisibleOrOfAnIntegerFieldComparedWithEnumValues.
        let enum_eq = |e: &ir::Expr| {
            compare(e, ir::BinOp::Eq).filter(|(f, c)| {
                matches!((c, field_ty(*f)), (ir::Const::Enum(value_enum, _), Some(RtType::Enum(field_enum))) if field_enum == value_enum)
            })
        };
        let integer_ne = |e: &ir::Expr| {
            compare(e, ir::BinOp::Ne)
                .filter(|(f, c)| matches!((c, field_ty(*f)), (ir::Const::Integer(_), Some(RtType::Integer))))
        };
        match Self::exit_expression(engine, object, *r) {
            Some(ir::Expr::Binary(ir::BinOp::And, a, b)) => enum_eq(a).is_some() && integer_ne(b).is_some(),
            Some(ir::Expr::Binary(ir::BinOp::Or, a, b)) => {
                matches!((enum_eq(a), enum_eq(b)), (Some((x, _)), Some((y, _))) if x == y)
            }
            _ => false,
        }
    }

    /// The expression of routine `routine` of object `object` when its body is one `exit` of it.
    pub(super) fn exit_expression(engine: &crate::Engine, object: usize, routine: usize) -> Option<&ir::Expr> {
        let r = engine.program.objects.get(object)?.routines.get(routine)?;
        match r.body.stmts().as_slice() {
            [ir::Stmt::Exit(Some(e))] => Some(e),
            _ => None,
        }
    }

    /// Whether `e` is one `=` or `<>` comparison of a `measured_value` with a constant.
    fn measured_comparison(e: &ir::Expr) -> bool {
        let constant = |e: &ir::Expr| matches!(unconverted(e), ir::Expr::Const(_));
        match e {
            ir::Expr::Binary(ir::BinOp::Eq | ir::BinOp::Ne, a, b) => {
                (Session::measured_value(a) && constant(b)) || (constant(a) && Session::measured_value(b))
            }
            _ => false,
        }
    }

    /// Whether `e` is a variable of the page, an element of an array variable at a constant index, or a field of Rec or of a
    /// record variable.
    fn measured_value(e: &ir::Expr) -> bool {
        fn global(p: &ir::Place) -> bool {
            matches!(p, ir::Place::Global(_))
        }
        match unconverted(e) {
            ir::Expr::Load(ir::Place::Global(_)) => true,
            ir::Expr::Load(ir::Place::Index(base, index)) => {
                global(base) && matches!(index.as_slice(), [ir::Expr::Const(_)])
            }
            ir::Expr::Load(ir::Place::Field(base, _)) => global(base),
            ir::Expr::FieldOf(x, _) => matches!(**x, ir::Expr::Load(ir::Place::Global(_))),
            _ => false,
        }
    }

    /// Whether StyleExpr text `text` of object `object` names a variable of the object or a field of its source table as
    /// `Rec.<field>`.
    fn style_name(engine: &crate::Engine, object: usize, text: &str) -> bool {
        let Some(o) = engine.program.objects.get(object) else {
            return false;
        };
        let text = text.trim();
        let Some(field) = text.strip_prefix("Rec.") else {
            return global_type(&o.globals, text).is_some();
        };
        let field = field.trim().trim_matches('"');
        let Some((_, source)) = o.properties.iter().find(|(k, _)| k.eq_ignore_ascii_case("SourceTable")) else {
            return false;
        };
        match super::relation_lookup::tables_named(engine, source.trim().trim_matches('"')).as_slice() {
            [t] => engine.tables[*t]
                .as_ref()
                .is_some_and(|d| d.fields.iter().any(|f| f.name.eq_ignore_ascii_case(field))),
            _ => false,
        }
    }

    /// At a TestPage call on control `control` of page `st` once the first SetValue of the page-with-code steps of a host of
    /// their shape with other code runs (`CodedLine::LineRead` or `Landed`): the cells act only on controls whose Visible,
    /// Editable and Enabled expressions are true then (the header of ListNewLineExtraCodeCodedPageProperties.al; review of
    /// al-runner PR 9617, 11:37Z). A read of a control whose Visible expression is false, and a SetValue or an Invoke of one
    /// whose Editable or Enabled expression is false, are refused. A SetValue into a control that carries one of the literals of
    /// `literal_prop` is refused too: no cell sets such a control (ListNewLineExtraCodeCodedLiteralProperties.al:826-:868 set
    /// only Name and Value; the neighbors NewLine_SetValueIntoTheLandingControlWithLiteralEditableTrue and
    /// NewLine_SetValueIntoTheLaterControlWithLiteralStyleNone, which BC 29.1 takes, 3 runs of 3, reach it). Before it,
    /// right after the open, main's answer holds: a read there,
    /// and a first SetValue on another control, which ends the steps (review of 16:28Z; the neighbors
    /// NewLine_VisibleExpressionFalseReadRightAfterTheOpen and NewLine_EditableExpressionFalseFirstSetValueOnValue). The
    /// joined action's Visible() read on a page of corpus pull request 1908 is measured false (`joined_beside_visible_read`).
    pub(super) fn coded_expressions_true(
        &mut self,
        st: &St,
        control: Option<usize>,
        call: Option<TestCall>,
    ) -> Result<(), Signal> {
        let Some(idx) = control else {
            return Ok(());
        };
        let active = {
            let (root, _) = Self::tree_root(st);
            let r = root.borrow();
            r.coded_objects == super::state::CodedObjects::Extra
                && matches!(r.coded_line, CodedLine::LineRead | CodedLine::Landed)
        };
        if !active {
            return Ok(());
        }
        let expression = |s: &Self, name: &str| {
            matches!(
                page_of(&s.engine(), st).controls.get(idx).and_then(|c| c.prop(name)),
                Some(ir::PropVal::Routine(_))
            )
        };
        let acts = matches!(
            call,
            Some(TestCall::Write(_)) | Some(TestCall::Other(PageMethod::Invoke))
        );
        // The cells never write a control that carries a literal of `literal_prop` (review of al-runner PR 9666, 2026-11-30
        // 09:17Z; BC takes such a SetValue on the landing and on the later control, ReviewNeighbors.al, whose pages with three
        // literal controls `coded_extra_shape_as` now refuses before the call: a page with one literal control on the landing
        // or the later control reaches this refusal).
        let literal_write = matches!(call, Some(TestCall::Write(_)))
            && page_of(&self.engine(), st)
                .controls
                .get(idx)
                .is_some_and(Self::carries_literal);
        if literal_write {
            return unsupported(
                "a SetValue into a control of a List page of the shape of the page with code that carries Editable = true, \
                 Visible = false or Style = None (not measured)",
            );
        }
        let refused = (expression(self, "visible")
            && !self.control_visible(st, idx)?
            && !self.joined_beside_visible_read(st, call, control)?)
            || (acts && expression(self, "editable") && !self.control_editable(st, idx)?)
            || (acts && expression(self, "enabled") && !self.control_enabled(st, idx)?);
        if refused {
            return unsupported(
                "a call on a control of a List page of the shape of the page with code whose Visible, Editable or Enabled \
                 expression is false at the call (not measured)",
            );
        }
        Ok(())
    }

    /// At a TestPage call `call` of the test on page `st` or on a part of it, while the page-with-code steps of its host run
    /// (`CodedLine::EmptyOpen`, `LineRead` or `Landed`): the cells measure an action Visible that joins two comparisons
    /// (`joined_visible`) true on the new line (ListNewLineExtraCodeCodedActionVisibleJoined.al:581, :595) and changing while the
    /// page is open (ListNewLineExtraCodeCodedActionVisibleJoinedChanged.al:564-800) only on 1720's page
    /// (`PropertyKinds::PlainJoined`). On any other page it runs only false at every call of the test, a page call (`New`, `OK`)
    /// or a field or action call (review of al-runner PR 9735, 2026-12-03 00:2x): true there is refused, even on 1720's page with
    /// the sorted view, whose cells ListNewLineExtraCodeCodedPagePropertiesActionVisibleJoined.al:2892 and :2906 measure it true
    /// on the new line but none changing (the neighbors NewLine_EveryPropertyKindActionVisibleAndTrueOnTheNewLine,
    /// NewLine_SortedEveryPropertyKindActionVisibleOrTrueOnTheNewLine, NewLine_EveryPropertyKindActionVisibleAndTurnsTrueAtTheLanding
    /// and NewLine_EveryPropertyKindActionVisibleAndTurnsTrueAtTheLaterSetValue, which BC shows and saves, 3 runs of 3). No cell
    /// calls the action; a call on it ends the steps before the landing and is refused after it (`refuse_off_factbox_row`; the
    /// neighbor NewLine_ActionVisibleJoinedTrueReadAfterTheLanding, which BC reads as Yes, 3 runs of 3). Page code's own calls
    /// (`call` None) are no step of the test.
    pub(super) fn refuse_joined_visible_true(&mut self, st: &St, call: Option<TestCall>) -> Result<(), Signal> {
        if call.is_none() {
            return Ok(());
        }
        let (root, _) = Self::tree_root(st);
        let steps = {
            let r = root.borrow();
            r.coded_objects == super::state::CodedObjects::Extra
                && matches!(
                    r.coded_line,
                    CodedLine::EmptyOpen | CodedLine::LineRead | CodedLine::Landed
                )
        };
        if !steps {
            return Ok(());
        }
        let joined = Self::coded_joined_actions(&self.engine(), &root);
        if joined.is_empty() || self.coded_extra_shape_as(&root, PropertyKinds::PlainJoined)? {
            return Ok(());
        }
        for idx in joined {
            if self.prop_bool_now(&root, idx, "visible", true)? {
                return unsupported(
                    "an action Visible that joins two comparisons true at a call on a List page of the shape of the page with \
                     code other than the page of ListNewLineExtraCodeCodedActionVisibleJoined.al without a view (not measured)",
                );
            }
        }
        Ok(())
    }
}
