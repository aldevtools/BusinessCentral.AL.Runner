//! The Value a TestPage reads from a field control in a cuegroup, by its name and through `TestPage.GetField` (al-runner issue
//! 8845): a Decimal its value with its decimal places, an Integer its value and an Option or an Enum its ordinal, `999+` for
//! either when the text is longer than three characters, a label its caption, and any other measured type `0`.
//!
//! Pinned by testpage/GetFieldByControlId.al for a control that shows a Normal field of the source table without a number
//! format and a value the pinned rows hold (`cue_source_pinned`; the other sources, formats and values, longer numbers, and a wide Text
//! or Boolean off a Card run under the assumption `cuegroup-value-other-source`): on a
//! Card corpus:"LT GFI Tests"/CueTypes_ValueByNameAndById (Text, a Text holding a number, Code, a Code holding a number, Integer,
//! Decimal, Boolean, Date, BigInteger, Option, Time, DateTime, Guid, Enum and Duration; with `CuegroupLayout = Wide` Code and
//! Integer), and the same on a CardPart, a ListPart, a List and a Document opened as a TestPage of its own
//! (corpus:"LT GFI Tests"/CueTypesCardPart_ValueByNameAndById, corpus:"LT GFI Tests"/CueTypesListPart_ValueByNameAndById,
//! corpus:"LT GFI Tests"/CueTypesList_ValueByNameAndById, corpus:"LT GFI Cue More Tests"/CueTypesDocument_ValueByNameAndById) and on
//! a CardPart read through the Card that shows it (corpus:"LT GFI Cue More Tests"/CueTypesPartThroughHost_ValueByName,
//! corpus:"LT GFI Cue Review Tests"/CueTypesPartThroughHost_ValueById); on a Card also a DateFormula and a wide Boolean
//! (corpus:"LT GFI Cue More Tests"/CueDateFormulaAndWideBoolean_ValueByNameAndById,
//! corpus:"LT GFI Cue Review Tests"/CueBlankDateFormulaAndWideFalse_ValueByNameAndById). Also pinned: a Text on a List
//! (corpus:"LT AB Tests"/CueShowAsTreeAndFileUploadActionListAllRows) and a Text in a wide cuegroup on a Card (pages/properties/ABLayouts.al:68, :70).
//!
//! On a RoleCenter BC finds no field there, by its name or its id (GetFieldByControlId.al:1076): a Text in a plain cuegroup and an
//! Integer in a wide one raise that it is not found (`role_center_cue_cell`, pinned), every other shape there refuses. Elsewhere, on the
//! page kinds of `is_measured_page` and in the parts of `has_measured_cue_parts`, the type and the value alone decide while
//! the page shows a row: what the control shows, its number format, HideValue and the layout of the cuegroup change nothing
//! (corpus-pr3315:"TP Cue Place Tests"), but that a Decimal keeps the places of its format. Without a row, and without a source table off
//! a Card: `cue_value_outside_cells`. In any other place a Decimal and an Integer outside a wide cuegroup read as anywhere else, and every other type refuses. Entry point:
//! `cue_value_shown` (by `controls.rs`).

use super::auto_format_writer_cell::ControlRead;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The page kinds the cue cells open, as `object_facts` names them.
fn measured_kind(kind: Option<&al_ir::PageType>) -> Option<&'static str> {
    match kind {
        Some(al_ir::PageType::Card) => Some("card"),
        Some(al_ir::PageType::List) => Some("list"),
        Some(al_ir::PageType::Document) => Some("document"),
        Some(al_ir::PageType::Other(o)) if o == "cardpart" => Some("cardpart"),
        Some(al_ir::PageType::Other(o)) if o == "listpart" => Some("listpart"),
        _ => None,
    }
}

/// Whether the text of `n` is longer than the three characters a cue shows of an Integer or of the ordinal of an Enum:
/// BC shows `999+` for 1000 and for -100, and 999 and -99 as they are (corpus-pr2890:"LT GFI Other Kinds Tests"/CueSourcesCard_ValueByNameAndById).
pub(super) fn is_longer_than_a_cue_shows(n: i32) -> bool {
    !(-99..=999).contains(&n)
}

/// Whether the pinned cue rows hold a value like `v`: an Integer the cue shows in full, a zero only in a plain cuegroup (`CueIntZero`); the
/// ordinal 1 of an Option or an Enum; a DateFormula, blank or not; a Boolean, false only in a wide cuegroup; and no blank value of another
/// type.
fn cue_value_pinned(v: &Value, wide: bool) -> bool {
    match v {
        Value::Integer(n) => !is_longer_than_a_cue_shows(*n) && !(wide && *n == 0),
        Value::Option(ordinal, _) | Value::Enum(_, ordinal) => *ordinal == 1,
        Value::DateFormula(_) => true,
        Value::Boolean(b) => *b || wide,
        _ => crate::recmeta::is_blank(v).is_ok_and(|blank| !blank),
    }
}

/// The page kinds on which a cue was measured to show a long Integer as `999+`: those of `measured_kind`, a Worksheet, a ListPlus, a
/// NavigatePage, a StandardDialog, a ConfirmationDialog and a page without PageType
/// (corpus-pr2890:"LT GFI Other Kinds Tests"/CueInteger_OnListPlus and the tests after it).
fn is_measured_page(kind: Option<&al_ir::PageType>) -> bool {
    use al_ir::PageType as T;
    measured_kind(kind).is_some()
        || matches!(
            kind,
            None | Some(T::Worksheet | T::ListPlus | T::NavigatePage | T::StandardDialog | T::ConfirmationDialog)
        )
}

/// The page kinds whose CardParts and ListParts were measured to do the same
/// (corpus-pr2890:"LT GFI Other Kinds Tests"/CueInteger_InCardPartOfDocument and the tests after it).
fn has_measured_cue_parts(host: Option<&al_ir::PageType>) -> bool {
    use al_ir::PageType as T;
    matches!(
        host,
        Some(T::Card | T::Document | T::List | T::ListPlus | T::Worksheet | T::NavigatePage)
    )
}

/// Whether a cue shows `v` as a whole number, which is 0 for every type but an Integer, an Option and an Enum: the types measured on each
/// page kind (corpus-pr3315:"TP Cue Place Tests"). A Decimal shows its decimal places.
pub(super) fn shows_zero_or_number(v: &Value) -> bool {
    matches!(
        v,
        Value::Text(_)
            | Value::Code(_)
            | Value::Integer(_)
            | Value::Boolean(_)
            | Value::Date(..)
            | Value::BigInteger(_)
            | Value::Option(..)
            | Value::Time(_)
            | Value::DateTime(_)
            | Value::Guid(_)
            | Value::Enum(..)
            | Value::Duration(_)
    )
}

/// Whether the merged cells have the type of `v` in a wide cuegroup on the page kind `kind`.
fn wide_type_pinned(kind: &str, v: &Value) -> bool {
    match v {
        Value::Code(_) | Value::Integer(_) => true,
        Value::Text(_) | Value::Boolean(_) => kind == "card",
        _ => false,
    }
}

/// Whether a Text in a cuegroup of the page kind `kind` was served before the probe, whatever the control shows
/// (corpus:"LT AB Tests"/CueShowAsTreeAndFileUploadActionListAllRows, corpus:"LT AB Layout Tests"/LayoutValuesCompileAndFieldsRead).
fn text_was_served(kind: &str, wide: bool) -> bool {
    kind == "list" && !wide || kind == "card" && wide
}

/// Where a control in a cuegroup stands.
pub(super) struct CuePlace {
    /// The page kind of the pinned cells; `None` on another kind and in another part.
    pub(super) kind: Option<&'static str>,
    /// A page kind, or a part of one, where every source, format and type was measured.
    pub(super) measured: bool,
    /// `measured`, and the page shows a row or is a Card without a source table: the type and the value alone decide.
    by_value: bool,
    /// A label was measured there (corpus-pr2890:"LT GFI Other Kinds Tests"/CueSourcesWorksheet_ValueByNameAndById and its neighbors).
    label: bool,
    role_center: bool,
    /// A Card of its own, where a page without a source table and a DateFormula were measured too.
    pub(super) card: bool,
}

impl Session {
    /// Where a control in a cuegroup of the page stands.
    pub(super) fn cue_place(&self, st: &St) -> CuePlace {
        let host = st.borrow().host.clone();
        let engine = self.engine();
        let page_type = engine.object_facts[st.borrow().object as usize].page_type.clone();
        let host_type = host.as_ref().and_then(|(h, _)| h.upgrade()).map(|h| {
            let h = h.borrow();
            (
                h.host.is_none(),
                engine.object_facts[h.object as usize].page_type.clone(),
            )
        });
        let host_card = matches!(host_type, Some((true, Some(al_ir::PageType::Card))));
        let measured = match (&host, host_type) {
            // A request page has no page type either, and no cell.
            (None, _) => is_measured_page(page_type.as_ref()) && !self.is_request_page(st),
            (_, Some((true, host_type))) => {
                matches!(&page_type, Some(al_ir::PageType::Other(o)) if o == "cardpart" || o == "listpart")
                    && has_measured_cue_parts(host_type.as_ref())
            }
            _ => false,
        };
        let card = host.is_none() && matches!(page_type, Some(al_ir::PageType::Card));
        let shows_row = self.has_source(st) && st.borrow().cursor != Cursor::None && !self.cue_has_no_new_row(st);
        // A page of its own, or a CardPart a Card shows as a part (:2166, by its id through the TestPart :3159).
        let kind = measured_kind(page_type.as_ref()).filter(|k| host.is_none() || *k == "cardpart" && host_card);
        CuePlace {
            kind,
            measured,
            by_value: measured && (shows_row || card && !self.has_source(st)),
            label: kind.is_some() || host_card || matches!(page_type, Some(al_ir::PageType::Worksheet)),
            role_center: matches!(&page_type, Some(al_ir::PageType::Other(o)) if o == "rolecenter"),
            card,
        }
    }

    /// Whether the page of `st` stands on a new row that a cue does not read: BC shows none after OpenNew of a NavigatePage, a
    /// StandardDialog and a ConfirmationDialog (corpus-pr3315:"TP Cue Place Tests"/NavigatePage_Plain_OpenNew and the tests of the other
    /// two), and no test has New there.
    pub(super) fn cue_has_no_new_row(&self, st: &St) -> bool {
        use al_ir::PageType as T;
        let kind = self.engine.object_facts[st.borrow().object as usize].page_type.as_ref();
        let s = st.borrow();
        (s.mode == PageMode::New || s.draft)
            && matches!(kind, Some(T::NavigatePage | T::StandardDialog | T::ConfirmationDialog))
    }

    /// The Value control `idx` shows when it sits inside a cuegroup and its value `v` reads otherwise than the control's own
    /// text; `None` when it reads as anywhere else: not in a cuegroup, a label, and a Decimal and a short Integer whose own text is the
    /// number. What the control shows, its format and `CuegroupLayout = Wide` change nothing (corpus-pr3315:"TP Cue Place Tests").
    pub(super) fn cue_value_shown(&mut self, st: &St, idx: usize, v: &Value) -> Result<Option<Value>, Signal> {
        if !self.in_cue_group(st, idx) {
            return Ok(None);
        }
        let wide = self.in_wide_cue_group(st, idx);
        let place = self.cue_place(st);
        if place.role_center {
            if self.role_center_cue_cell(st, idx)? {
                let page_id = self.object_id_of(st.borrow().object)?;
                let id = control_id(page_id, &page_of(&self.engine(), st).controls[idx].name);
                return get_field::not_found(id);
            }
            return unsupported(
                "Value of a field control in a cuegroup on a RoleCenter page (BC finds no such field, GetFieldByControlId.al:1076)",
            );
        }
        if !place.measured {
            // A Decimal, and an Integer outside a wide cuegroup, read as anywhere else (corpus:"LT P119 Cue Tests"/P119_CueFields,
            // corpus:"Probe Cue Fixed Grid"/PartPage_WithACueGroup_ReadsAndRunsItsAction).
            return match v {
                Value::Decimal(_) => Ok(None),
                Value::Integer(_) if !wide => Ok(None),
                _ => unsupported(
                    "Value of a field control in a cuegroup on a page or in a part no cell opens (not measured)",
                ),
            };
        }
        if !place.by_value {
            return self.cue_value_outside_cells(st, idx, v, &place, wide);
        }
        let number = match v {
            Value::Decimal(_) => {
                let text = self.cue_decimal_text(st, idx, v, ControlRead::Value)?;
                return Ok(text.map(|t| Value::Text(t.into())));
            }
            Value::Integer(n) if !is_longer_than_a_cue_shows(*n) => {
                // A plain one reads as anywhere else.
                if wide && !self.cue_value_in_pinned_place(st, idx, v, &place, wide, false) {
                    assume(Assumption::CuegroupValueOtherSource);
                }
                return self.cue_integer_in_full(st, idx, *n, ControlRead::Value);
            }
            Value::Integer(n) | Value::Option(n, _) | Value::Enum(_, n) => *n,
            _ => 0,
        };
        if !(shows_zero_or_number(v) || place.card && matches!(v, Value::DateFormula(_))) {
            return unsupported(format!(
                "Value of a field control in a cuegroup{} holding {} (not measured)",
                if wide { " with CuegroupLayout = Wide" } else { "" },
                v.describe()
            ));
        }
        // Without a source table too (corpus-pr3315:"TP Cue Page Kinds"/NoSource_Plain_Value and NoSource_Wide_Value).
        let label_shows_caption = matches!(page_of(&self.engine(), st).controls[idx].binding, ir::Binding::Caption);
        if label_shows_caption && !place.label {
            return unsupported(
                "Value of a label in a cuegroup on a page or in a part where no cell has one (not measured)",
            );
        }
        if !self.cue_value_in_pinned_place(st, idx, v, &place, wide, label_shows_caption) {
            assume(Assumption::CuegroupValueOtherSource);
        }
        Ok(match v {
            Value::Text(_) if label_shows_caption => None,
            _ if is_longer_than_a_cue_shows(number) => Some(Value::Text("999+".into())),
            _ => Some(Value::Text(number.to_string().into())),
        })
    }

    /// The Value of a cue on a page without a source table other than a Card, or on a page that shows no row: no cell this rule serves, so
    /// it answers only for the page kinds of the pinned cells, and in a wide cuegroup only for the types pinned there. A number keeps
    /// the control's own text, any other type shows `0`.
    fn cue_value_outside_cells(
        &self,
        st: &St,
        idx: usize,
        v: &Value,
        place: &CuePlace,
        wide: bool,
    ) -> Result<Option<Value>, Signal> {
        if matches!(v, Value::Decimal(_)) || matches!(v, Value::Integer(_)) && !wide {
            return Ok(None);
        }
        let known_type = shows_zero_or_number(v) || place.card && matches!(v, Value::DateFormula(_));
        if !(known_type && place.kind.is_some_and(|kind| !wide || wide_type_pinned(kind, v))) {
            return unsupported(
                "Value of a field control in a cuegroup on a page without a source table or without a row (not measured)",
            );
        }
        if !(matches!(v, Value::Text(_)) && place.kind.is_some_and(|kind| text_was_served(kind, wide))) {
            assume(Assumption::CuegroupValueOtherSource);
        }
        Ok(match v {
            Value::Integer(_) => None,
            Value::Option(n, _) | Value::Enum(_, n) => Some(Value::Text(n.to_string().into())),
            _ => Some(Value::Text("0".into())),
        })
    }

    /// Whether the merged cells pin the Value of control `idx` holding `v` at `place`: the page kinds of `measured_kind`, in a wide
    /// cuegroup a Code and an Integer, on a Card a Text and a Boolean too (ABLayouts.al:68, :2216). A Text on a List, or wide on a Card, but
    /// for a label, was served before the probe whatever the control shows (corpus:"LT AB Tests"/CueShowAsTreeAndFileUploadActionListAllRows,
    /// corpus:"LT AB Layout Tests"/LayoutValuesCompileAndFieldsRead).
    fn cue_value_in_pinned_place(
        &self,
        st: &St,
        idx: usize,
        v: &Value,
        place: &CuePlace,
        wide: bool,
        label: bool,
    ) -> bool {
        let Some(kind) = place.kind else {
            return false;
        };
        let text = matches!(v, Value::Text(_));
        if text && !label && text_was_served(kind, wide) {
            return true;
        }
        (!wide || wide_type_pinned(kind, v)) && self.cue_source_pinned(st, idx, v, wide)
    }

    /// The digits of an Integer the cue shows in full, where the control's own text may be another one: a cue ignores HideValue
    /// and the properties that format a number (corpus-pr3315:"TP Cue Source Tests"/ControlBlankZero_Plain_0 and the tests after it,
    /// corpus-pr3315:"TP Cue Hide Tests"/Card_HideTrue_Plain_5, corpus-pr3315:"TP Cue Hide Tests"/Card_AutoFormat_Plain_5).
    pub(super) fn cue_integer_in_full(
        &mut self,
        st: &St,
        idx: usize,
        n: i32,
        read: ControlRead,
    ) -> Result<Option<Value>, Signal> {
        if !(self.cue_place(st).by_value && self.cue_states_a_format(st, idx)) {
            return Ok(None);
        }
        let digits = n.to_string();
        if self.control_text_for(st, idx, &Value::Integer(n), read)? != digits {
            assume(Assumption::CuegroupValueOtherSource);
        }
        Ok(Some(Value::Text(digits.into())))
    }

    /// The text of the Decimal `v` in a cue whose control, or its table field, states BlankZero, BlankNumbers or HideValue: the cue ignores
    /// them and keeps the decimal places (corpus-pr3315:"TP Cue Hide Tests"/Card_HideTrue_Plain_5,
    /// corpus-pr3315:"TP Cue Number Formats"/Decimal_0_Value). `None` where the control's own text holds.
    pub(super) fn cue_decimal_text(
        &mut self,
        st: &St,
        idx: usize,
        v: &Value,
        read: ControlRead,
    ) -> Result<Option<String>, Signal> {
        if !(self.cue_place(st).by_value && self.cue_states(st, idx, &["blankzero", "blanknumbers", "hidevalue"])) {
            return Ok(None);
        }
        let own = self.control_text_for(st, idx, v, read)?;
        let mut format = match self.control_format_for(st, idx, read) {
            // A format the runner cannot resolve on a hidden control: the control's own text, which did not need it.
            Err(Signal::Unsupported(_)) => return Ok(None),
            format => format?,
        };
        format.blank_zero = false;
        format.blank = Default::default();
        let text = pagefmt::control_text(v, &format, &|_, ordinal| ordinal.to_string());
        if own != text {
            assume(Assumption::CuegroupValueOtherSource);
        }
        Ok(Some(text))
    }

    /// Whether control `idx` is one of the page itself, bound to a Normal field of its source table.
    pub(super) fn cue_shows_own_normal_field(&self, st: &St, idx: usize) -> bool {
        page_of(&self.engine(), st).controls[idx].owner.is_none() && self.cue_shows_normal_field(st, idx)
    }

    /// Whether control `idx`, of the page or of a page extension, is bound to a Normal field of the source table. A page without a
    /// source table has no such control.
    fn cue_shows_normal_field(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        matches!(page_of(&engine, st).controls[idx].binding, ir::Binding::Field(f) if self.has_source(st)
            && engine.field_facts[self.page_rec(st).borrow().table as usize]
                .get(f)
                .is_some_and(|x| x.class == ir::FieldClass::Normal))
    }

    /// Whether control `idx` holding `v` is one of the controls of the pinned cue pages (corpus:"LT GFI Tests"/CueTypes_ValueByNameAndById
    /// and its neighbors): a control of the page itself, bound to a Normal field of the source table, that states no number format and no
    /// HideValue, and holds a value they hold (`cue_value_pinned`).
    pub(super) fn cue_source_pinned(&self, st: &St, idx: usize, v: &Value, wide: bool) -> bool {
        self.cue_shows_own_normal_field(st, idx) && !self.cue_states_a_format(st, idx) && cue_value_pinned(v, wide)
    }

    /// Whether control `idx`, or the table field it shows, states a property that formats a number or hides the value.
    fn cue_states_a_format(&self, st: &St, idx: usize) -> bool {
        self.cue_states(
            st,
            idx,
            &[
                "blankzero",
                "blanknumbers",
                "decimalplaces",
                "autoformattype",
                "autoformatexpression",
                "hidevalue",
            ],
        )
    }

    /// Whether control `idx`, or the table field it shows, states one of `properties`.
    fn cue_states(&self, st: &St, idx: usize, properties: &[&str]) -> bool {
        let field = self.control_field(st, idx);
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        properties.iter().any(|p| {
            ctl.prop(p).is_some()
                || field
                    .as_ref()
                    .is_some_and(|f| f.properties.iter().any(|(k, _)| k.eq_ignore_ascii_case(p)))
        })
    }
}
