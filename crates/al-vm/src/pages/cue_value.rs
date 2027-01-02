//! The Value a TestPage reads from a field control in a cuegroup, by its name and through `TestPage.GetField` (al-runner issue
//! 8845): a Decimal its value as anywhere else, an Integer its value and an Option or an Enum its ordinal, `999+` for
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
//! Integer in a wide one raise that it is not found (`role_center_cue_cell`, pinned), every other shape there refuses. On the
//! other page kinds and in other parts a Decimal and an Integer outside a wide cuegroup read as anywhere else (pinned for
//! short numbers; a long one shows `999+` in the places of `shows_a_long_integer_short` and `has_measured_cue_parts`), and every other type refuses. Entry point: `cue_value_shown` (by `controls.rs`).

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
fn shows_a_long_integer_short(kind: Option<&al_ir::PageType>) -> bool {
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

/// Whether the Value of a control holding `v` in a cuegroup is measured on a page of `kind`: on a Card every type below in a plain
/// and in a wide cuegroup (wide: corpus-pr2898:"LT CTR Cue Typed Reads"/WideCard_Value_EachType).
pub(super) fn cue_type_measured(kind: &str, wide: bool, v: &Value) -> bool {
    match v {
        Value::Text(_) | Value::Code(_) | Value::Integer(_) | Value::Boolean(_) => true,
        // A DateFormula is measured on a Card only (:2216, :3209).
        Value::DateFormula(_) => !wide && kind == "card",
        Value::Date(..)
        | Value::BigInteger(_)
        | Value::Option(..)
        | Value::Time(_)
        | Value::DateTime(_)
        | Value::Guid(_)
        | Value::Enum(..)
        | Value::Duration(_) => !wide || kind == "card",
        _ => false,
    }
}

/// Where a control in a cuegroup stands.
pub(super) struct CuePlace {
    /// The page kind of the measured cells; `None` on another kind and in another part.
    pub(super) kind: Option<&'static str>,
    /// A long Integer was measured here.
    pub(super) long_integer_measured: bool,
    role_center: bool,
    /// A Card of its own, where every source and format was measured.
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
        let long_integer_measured = match (&host, host_type) {
            (None, _) => shows_a_long_integer_short(page_type.as_ref()),
            (_, Some((true, host_type))) => {
                matches!(&page_type, Some(al_ir::PageType::Other(o)) if o == "cardpart" || o == "listpart")
                    && has_measured_cue_parts(host_type.as_ref())
            }
            _ => false,
        };
        CuePlace {
            // A page of its own, or a CardPart a Card shows as a part (:2166, by its id through the TestPart :3159).
            kind: measured_kind(page_type.as_ref()).filter(|k| host.is_none() || *k == "cardpart" && host_card),
            long_integer_measured,
            role_center: matches!(&page_type, Some(al_ir::PageType::Other(o)) if o == "rolecenter"),
            card: host.is_none() && matches!(page_type, Some(al_ir::PageType::Card)),
        }
    }

    /// The Value control `idx` shows when it sits inside a cuegroup and its value `v` reads otherwise than the control's own
    /// text; `None` when it reads as anywhere else (not in a cuegroup, a Decimal, and an Integer the cue shows in full on a page
    /// other than a RoleCenter, in a wide cuegroup on a page of the measured kinds only).
    pub(super) fn cue_value_shown(&mut self, st: &St, idx: usize, v: &Value) -> Result<Option<Value>, Signal> {
        if !self.in_cue_group(st, idx) {
            return Ok(None);
        }
        let wide = self.in_wide_cue_group(st, idx);
        let CuePlace {
            kind,
            long_integer_measured,
            role_center,
            card,
        } = self.cue_place(st);
        if role_center {
            if self.role_center_cue_cell(st, idx)? {
                let page_id = self.object_id_of(st.borrow().object)?;
                let id = control_id(page_id, &page_of(&self.engine(), st).controls[idx].name);
                return get_field::not_found(id);
            }
            return unsupported(
                "Value of a field control in a cuegroup on a RoleCenter page (BC finds no such field, GetFieldByControlId.al:1076)",
            );
        }
        // A Decimal, and an Integer outside a wide cuegroup, read as anywhere else, also in a part (pages/properties/
        // corpus:"LT P119 Cue Tests"/P119_CueFields `level-value` `9`, corpus:"Probe Cue Fixed Grid"/PartPage_WithACueGroup_ReadsAndRunsItsAction `11`; a wide Decimal
        // pages/controls/AaControls.al:422).
        if matches!(v, Value::Decimal(_)) {
            return Ok(None);
        }
        if let Value::Integer(n) = v
            && !wide
        {
            // Elsewhere a long Integer keeps main's text.
            if long_integer_measured && self.cue_shows_short(st, idx, v, card) {
                assume(Assumption::CuegroupValueOtherSource);
                return Ok(Some(Value::Text("999+".into())));
            }
            return self.cue_integer_in_full(st, idx, *n, card, ControlRead::Value);
        }
        let Some(kind) = kind else {
            return unsupported(
                "Value of a field control in a cuegroup outside a Card, a CardPart, a ListPart, a List or a Document opened as a \
                 TestPage of its own, or a CardPart a Card shows (not measured)",
            );
        };
        if !cue_type_measured(kind, wide, v) {
            return unsupported(format!(
                "Value of a field control in a cuegroup{} holding {} (not measured)",
                if wide { " with CuegroupLayout = Wide" } else { "" },
                v.describe()
            ));
        }
        // A Text and a Boolean in a wide cuegroup are pinned on a Card only (ABLayouts.al:68, :2216).
        let wide_pinned = !wide || kind == "card" || !matches!(v, Value::Text(_) | Value::Boolean(_));
        if wide
            && !matches!(
                v,
                Value::Text(_) | Value::Code(_) | Value::Integer(_) | Value::Boolean(_)
            )
        {
            assume(Assumption::CuegroupTypedReads);
        }
        // The label on a page without a source table is measured on a Card only
        // (corpus-pr3315:"TP Cue Page Kinds"/NoSource_Plain_Value, corpus-pr3315:"TP Cue Page Kinds"/NoSource_Wide_Value).
        let label_shows_caption = (card || self.has_source(st))
            && matches!(page_of(&self.engine(), st).controls[idx].binding, ir::Binding::Caption);
        // A Text, on a List or wide on a Card, but for a label that shows its caption, was served here before the probe, whatever the control shows
        // (corpus:"LT AB Tests"/CueShowAsTreeAndFileUploadActionListAllRows, corpus:"LT AB Layout Tests"/LayoutValuesCompileAndFieldsRead).
        let served_before =
            matches!(v, Value::Text(_)) && !label_shows_caption && (kind == "list" && !wide || kind == "card" && wide);
        if !(served_before || wide_pinned && self.cue_source_pinned(st, idx, v, wide)) {
            assume(Assumption::CuegroupValueOtherSource);
        }
        Ok(match v {
            // A label shows its caption.
            Value::Text(_) if label_shows_caption => None,
            Value::Integer(_) | Value::Option(..) | Value::Enum(..) if self.cue_shows_short(st, idx, v, card) => {
                Some(Value::Text("999+".into()))
            }
            Value::Integer(n) => return self.cue_integer_in_full(st, idx, *n, card, ControlRead::Value),
            Value::Option(ordinal, _) | Value::Enum(_, ordinal) => Some(Value::Text(ordinal.to_string().into())),
            _ => Some(Value::Text("0".into())),
        })
    }

    /// The digits of an Integer the cue shows in full, where the control's own text may be another one: on a Card a cue ignores HideValue
    /// and the properties that format a number (corpus-pr3315:"TP Cue Source Tests"/ControlBlankZero_Plain_0 and the tests after it,
    /// corpus-pr3315:"TP Cue Hide Tests"/Card_HideTrue_Plain_5, corpus-pr3315:"TP Cue Hide Tests"/Card_AutoFormat_Plain_5).
    pub(super) fn cue_integer_in_full(
        &mut self,
        st: &St,
        idx: usize,
        n: i32,
        card: bool,
        read: ControlRead,
    ) -> Result<Option<Value>, Signal> {
        if !(card && self.cue_states_a_format(st, idx)) {
            return Ok(None);
        }
        let own = self.control_text_for(st, idx, &Value::Integer(n), read)?;
        let digits = n.to_string();
        if own != digits {
            assume(Assumption::CuegroupValueOtherSource);
        }
        Ok(Some(Value::Text(digits.into())))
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

    /// Whether the cue shows the long Integer or ordinal `v` as `999+`. On a Card whatever the control shows and whatever number format or
    /// HideValue it states (corpus-pr3315:"TP Cue Source Tests"/Variable_Plain_1000 and the tests beside it,
    /// corpus-pr3315:"TP Cue Hide Tests"/Card_HideTrue_Plain_1000). On the other kinds a Normal field without one of those properties: an
    /// Integer in a control of the page itself, an Enum also in one of a page extension
    /// (corpus-pr2890:"LT GFI Other Kinds Tests"/CueSourcesList_ValueByNameAndById). No cell has a long Option there.
    pub(super) fn cue_shows_short(&self, st: &St, idx: usize, v: &Value, card: bool) -> bool {
        let (n, measured) = match v {
            Value::Integer(n) => (n, self.cue_shows_own_normal_field(st, idx)),
            Value::Enum(_, n) => (n, self.cue_shows_normal_field(st, idx)),
            Value::Option(n, _) => (n, false),
            _ => return false,
        };
        is_longer_than_a_cue_shows(*n) && (card || measured && !self.cue_states_a_format(st, idx))
    }

    /// Whether control `idx`, or the table field it shows, states a property that formats a number or hides the value.
    pub(super) fn cue_states_a_format(&self, st: &St, idx: usize) -> bool {
        let field = self.control_field(st, idx);
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        [
            "blankzero",
            "blanknumbers",
            "decimalplaces",
            "autoformattype",
            "autoformatexpression",
            "hidevalue",
        ]
        .iter()
        .any(|p| {
            ctl.prop(p).is_some()
                || field
                    .as_ref()
                    .is_some_and(|f| f.properties.iter().any(|(k, _)| k.eq_ignore_ascii_case(p)))
        })
    }
}
