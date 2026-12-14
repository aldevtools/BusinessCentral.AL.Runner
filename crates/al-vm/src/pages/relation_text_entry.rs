//! A TestPage SetValue of a text into a control with a TableRelation: which row's key the control takes, or the error it
//! raises (al-runner issues 8339 and 9336).
//!
//! Corpus PR 1646 (merged at 7d871c61, tests/al-language/testpage/SetValueTableRelation.al), its follow-up corpus PR 1665
//! (merged at 9b394051, SetValueTableRelationMore.al: "More") and corpus PR 1668 (merged at
//! 16373dca, SetValueTableRelationEdges.al: "Edges"), not pinned yet (assumption
//! `test-page-set-value-table-relation`), measure related tables whose primary key is one Code field stored as text, with
//! no CaptionML, in an English session; line numbers below are SetValueTableRelation.al's unless named:
//! - a Text or Code variable of a Card without a source table or of a report's request page, related to the table or its
//!   key field, takes the stored key of the first key in key order (inside the relation's filter, for a Text variable)
//!   that starts with the text, case ignored, also when the control held a value, the table has captions, or an exact
//!   key outside the filter is the same text (:408, :457, :958, :1010, :1248, :1269; More :366-:377, :422, :469, :504,
//!   :547, :797); else an exact key outside the filter, as typed (:494, :984; More :400, :606); else it fails with the
//!   does-not-exist error naming the captions and the Code-converted text, the control keeps its value and OnValidate does
//!   not run (:432, :469, :506, :1023, :1035, :1048, :1159, :1210; More :388, :411, :458, :486, :525, :564, :617); a blank
//!   entry is taken (:1070). The filter is one `where(Field = const(x))` on a Boolean (:482-:506) or a Text field (More
//!   :595-:628);
//! - a Text variable related to a field in no key fails every entry, the blank one on a Card too, with the primary-key error
//!   (:519-:567, :1082; More :434);
//! - a Code table field on a Card over its source table, related to the table or its key field, completes a prefix the same
//!   way (:606, :1196; More :662, :676, :704, :746); its exact key, no-row error, blank entry, filtered relation and captions
//!   were main's answer already (:580, :619, :1101, :1170, :1183, :1227; More :690, :758).
//!
//! Corpus PR 2041 (corpus-pr2041:"LT SVD Tests", assumption
//! `test-page-set-value-table-relation-dialogs`, local BC 27.5, 28.5 and 29.0) measures the same entry on a Text variable of
//! a ConfirmationDialog, StandardDialog or NavigatePage without a source table (RunModal with a handler, Page.Run with a
//! PageHandler, OpenEdit, OpenView, and OpenNew of a ConfirmationDialog, StandardDialog or NavigatePage, which opens as OpenView
//! does, with or without a held value; on a Card OpenNew fails at the open before any SetValue, as on main) and, for the cells marked `new_card_cell`, on a Card: a
//! control that holds a value, a table field in no key, a Text field in the where(), an Integer-stored key, an ENU CaptionML
//! on the table or the key field, a text of spaces only, a padded exact key, and a text or key longer than the variable.
//!
//! Outside these shapes a Text variable refuses (main refused it too, al-runner issue 8339), and a Code variable and a table
//! field keep main's path: a Code variable with a where(), another key, filter, page or control kind, an Integer-stored key
//! typed with other than digits, with a leading zero, with a number past the Integer range or on a request page, a CaptionML
//! without an ENU entry or on a request page, a non-English session, a padded text beside no exact key (outside the bare
//! relation and spaces only), and a key longer than the control. A relation, without a condition, to one table with
//! `TableType = Temporary` keeps its path: such a table stores no row a value could be taken from. Still refused on a Text
//! variable: a page with a source table, a List, Worksheet, Document or PromptDialog page, an extension control, and a related
//! table with a multi-field or non-Code key.
//!
//! Entry point: `relation_text_entry` (by `control_set_value`).

use super::relation_lookup::{simple_relation, tables_named};
use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_data::{CodeStorage, TableDef};

/// The refusal of a Text variable's entry outside the cells the corpus measures.
const UNMEASURED: &str =
    "SetValue of a text into a page variable with a TableRelation, in a shape the corpus does not measure";

/// A variable control's relation in a shape a cell measures (`measured_relation`).
enum Shape {
    /// To the table (its primary key).
    Bare,
    /// To the table's key field by name (`"Table"."Code"`).
    KeyField,
    /// To the table with one `where(Field = const(x))` on a Boolean or Text field outside the key.
    Filtered(FieldFilter),
    /// To the field at this position, which is in no key.
    NonKey(usize),
}

/// The related table of a variable control and the facts of its relation that the cells read.
struct Related {
    table: Arc<TableDef>,
    /// The position of the one primary key field (Code, stored as text or, as an Integer, on a Code variable and on a Text
    /// variable of a Card or dialog page).
    key: usize,
    shape: Shape,
    /// The key is stored as an Integer.
    integer_key: bool,
    /// The table or its key field declares a CaptionML, and `enu`: every such CaptionML has an ENU literal.
    caption_ml: bool,
    enu: bool,
}

/// A text filter on field `field`.
fn field_filter(field: usize, expr: FilterExpr) -> FieldFilter {
    FieldFilter {
        typed_equal_ends: false,
        lang: al_builtins::filter::filter_language(),
        field,
        expr,
        group: 0,
    }
}

impl Session {
    /// Before a SetValue writes control `idx`: replaces the text in `args` by the related row's key, raises the related
    /// table's error, refuses, or leaves the entry as it is (module doc).
    pub(super) fn relation_text_entry(&mut self, st: &St, idx: usize, args: &mut [Value]) -> Result<(), Signal> {
        let Some(value) = args.first() else {
            return Ok(());
        };
        let typed = match value {
            Value::Text(t) | Value::Code(t) => Some(t.to_string()),
            _ => None,
        };
        let blank = typed.as_ref().is_some_and(|t| t.trim().is_empty());
        let engine = self.engine();
        let c = &page_of(&engine, st).controls[idx];
        let own = match c.prop("tablerelation") {
            Some(ir::PropVal::Lit(t)) => Some(Some(t.clone())),
            Some(_) => Some(None),
            None => None,
        };
        match (&c.binding, own) {
            (ir::Binding::Var(_) | ir::Binding::BaseVar(_), Some(text)) => {
                if text.as_deref().is_some_and(|t| relates_to_temporary_table(&engine, t)) {
                    return Ok(());
                }
                let ty = self.control_type(st, idx, value);
                let text_variable = matches!(ty, Some(RtType::Text(_)));
                // An Integer into a Text variable reads as its digits (corpus-pr1668:"LT TSG SetValue Tests"/TextVar_IntegerNoRow, corpus-pr1668:"LT TSG SetValue Tests"/TextVar_IntegerRow).
                let typed = match value {
                    Value::Integer(n) if text_variable => Some(n.to_string()),
                    _ => typed,
                };
                match ty {
                    Some(ty @ (RtType::Text(_) | RtType::Code(_)))
                        if self.measured_variable_page(st, idx, text_variable) =>
                    {
                        self.variable_entry(st, idx, typed.as_deref(), &ty, text.as_deref(), args)
                    }
                    _ if text_variable && !blank => unsupported(
                        "SetValue of a text into a Text page variable with a TableRelation (whether BC takes the related row's stored value is not pinned)",
                    ),
                    _ => Ok(()),
                }
            }
            (ir::Binding::Field(pos), None) => match typed {
                Some(typed) if !blank => self.field_prefix_entry(st, idx, *pos, &typed, args),
                _ => Ok(()),
            },
            _ => Ok(()),
        }
    }

    /// The pages of the measured variable cells: a Card without a source table opened on its own (not as a part), a report's
    /// request page, or, for a Text variable only, a ConfirmationDialog, StandardDialog or NavigatePage without a source
    /// table (`dialog_page`); the control the object's own, bound to its own variable, which no extension modifies.
    fn measured_variable_page(&self, st: &St, idx: usize, text_variable: bool) -> bool {
        let engine = self.engine();
        let c = &page_of(&engine, st).controls[idx];
        let card = self.is_card(st) && !self.has_source(st) && !self.is_request_page(st);
        let dialog = text_variable && self.dialog_page(st) && !self.has_source(st);
        matches!(c.binding, ir::Binding::Var(_))
            && c.owner.is_none()
            && c.ext_triggers.is_empty()
            && c.ext_replaced.is_empty()
            && st.borrow().host.is_none()
            && (card || dialog || self.is_request_page(st))
    }

    /// The assumption a served cell marks: the dialogs entry on a dialog page and for the cells it measures on a Card
    /// (`new_card_cell`), else the entry of the Card and request page cells.
    fn entry(&self, st: &St, new_card_cell: bool) -> Assumption {
        if new_card_cell || self.dialog_page(st) {
            Assumption::TestPageSetValueTableRelationDialogs
        } else {
            Assumption::TestPageSetValueTableRelation
        }
    }

    /// Whether the page is of type ConfirmationDialog, StandardDialog or NavigatePage.
    fn dialog_page(&self, st: &St) -> bool {
        matches!(
            self.engine.object_facts[st.borrow().object as usize].page_type,
            Some(al_ir::PageType::ConfirmationDialog | al_ir::PageType::StandardDialog | al_ir::PageType::NavigatePage)
        )
    }

    /// The entry `typed` (`None`: a value that is no text) into a variable control of type `ty` related by `text` (`None`:
    /// a computed relation), on a measured page (module doc).
    fn variable_entry(
        &mut self,
        st: &St,
        idx: usize,
        typed: Option<&str>,
        ty: &RtType,
        text: Option<&str>,
        args: &mut [Value],
    ) -> Result<(), Signal> {
        let text_variable = matches!(ty, RtType::Text(_));
        let blank = typed.is_some_and(|t| t.trim().is_empty());
        // Outside the cells: a Text variable refuses (main refused it), a Code variable and a blank entry keep main's path.
        let outside = || {
            if text_variable && !blank {
                unsupported(UNMEASURED)
            } else {
                Ok(())
            }
        };
        let (Some(typed), Some(text)) = (typed, text) else {
            return outside();
        };
        let request = self.is_request_page(st);
        let Some(related) = self.measured_relation(text, text_variable, request)? else {
            return outside();
        };
        // A non-English session gives the platform's own texts, which are not modelled (corpus-pr1668:"LT TSG SetValue Tests"/Session1043_PrefixAndNoRow, corpus-pr1668:"LT TSG SetValue Tests"/Session1043_CaptionMLNoRow: Dutch).
        if al_builtins::format::FormatCtx::language(self) != 1033 {
            return outside();
        }
        let key = related.key;
        let length = |t: &RtType| match t {
            RtType::Text(n) | RtType::Code(n) => *n,
            _ => None,
        };
        let (control_length, key_length) = (length(ty), length(&related.table.fields[key].ty));
        let fits = |t: &str, n: Option<u32>| n.is_none_or(|n| Value::text_len(t) <= n as usize);
        let held = match self.control_value(st, idx)? {
            Value::Text(t) | Value::Code(t) => t.to_string(),
            _ => String::new(),
        };
        let empty = held.is_empty();
        if let Shape::NonKey(field) = related.shape {
            // NameVar_* (:519-:567), NameVar_Blank (:1082), RequestName_Exact (More :434) and a Code variable's
            // corpus-pr1668:"LT TSG SetValue Tests"/CodeName_Exact, corpus-pr1668:"LT TSG SetValue Tests"/CodeName_NoRow, corpus-pr1668:"LT TSG SetValue Tests"/CodeName_Blank: from an empty control; the blank entry on a Card.
            let blank_measured = !blank || !request;
            // A Text variable that holds a value (dialogs probe, _Held NameExact) on a page that is no request page.
            let held_measured = empty || (text_variable && !request);
            if !(held_measured && fits(typed, control_length) && blank_measured) {
                return outside();
            }
            assume(self.entry(st, !empty));
            let msg = format!(
                "The following field must be included into the table's primary key: Field: {} Table: {}",
                related.table.fields[field].name, related.table.name
            );
            return Err(self.relation_entry_error(st, idx, msg)?);
        }
        // A blank entry is taken and OnValidate runs (corpus-pr1646:"LT TSV SetValue Tests"/TextVar_Blank), as on main. A text of spaces only, into a Text
        // variable of a page that is no request page, is no blank entry but one that finds no row: the does-not-exist error
        // with Code='' (dialogs probe, _Spaces and _Project2 Blank, SpaceOne).
        let spaces = blank && text_variable && !request && !typed.is_empty();
        if blank && !spaces {
            return Ok(());
        }
        // A text longer than the variable gives the control's length error (corpus-pr1668:"LT TSG SetValue Tests"/TextVar_LongerThanKey), as on main. On a dialog page the
        // dialogs probe measures it on the bare relation only (_ShortVar TypedLonger).
        if !fits(typed, control_length) {
            if self.dialog_page(st) {
                if !(text_variable && matches!(related.shape, Shape::Bare)) {
                    return outside();
                }
                assume(Assumption::TestPageSetValueTableRelationDialogs);
            }
            return Ok(());
        }
        let Ok(Value::Code(upper)) = ops::convert(Value::Text(typed.into()), &RtType::Code(None)) else {
            return outside();
        };
        let upper = upper.to_string();
        // An Integer-stored key is measured with digits, no leading zero and a number in the Integer range, on a Card (corpus-pr1668:"LT TSG SetValue Tests"/SqlDataType_Cells,
        // corpus-pr1668:"LT TSG SetValue Tests"/SqlDataType_Prefix100); a CaptionML table on a Card, with an ENU caption on the table and the key field (corpus-pr1668:"LT TSG SetValue Tests"/CaptionML_LowerCaseAndNoRow).
        let card = !request;
        let digits =
            upper.bytes().all(|b| b.is_ascii_digit()) && !upper.starts_with('0') && upper.parse::<i32>().is_ok();
        // A Text variable of a Card or dialog page related to an Integer-stored key, typed with letters only or with digits and
        // a leading zero, finds no row (dialogs probe, LeadZero '05' and Letters 'a' of the _IntegerKey cells).
        let int_miss = related.integer_key
            && text_variable
            && card
            && !upper.is_empty()
            && ((typed == typed.trim() && upper.bytes().all(|b| b.is_ascii_alphabetic()))
                || (upper.len() > 1
                    && upper.starts_with('0')
                    && upper.bytes().all(|b| b.is_ascii_digit())
                    && upper.parse::<i32>().is_ok()));
        if (related.integer_key && !(card && (digits || int_miss || spaces)))
            || (related.caption_ml && !(card && related.enu))
        {
            return outside();
        }
        // Cells the dialogs probe measures on a Card too (modal handler), which the earlier probes did not: a Text variable
        // related to an Integer-stored key, a text of spaces only, a padded exact key and a lower-case exact key inside a
        // filter. They mark the dialogs entry whatever the page is.
        let mut new_card_cell = text_variable && (related.integer_key || spaces);
        // A text longer than the key (and not the variable) fails with the length error at the key's length (corpus-pr1668:"LT TSG SetValue Tests"/LongTextVar_NoRow11, corpus-pr1668:"LT TSG SetValue Tests"/LongTextVar_RowPrefix11), measured on an empty Text variable of a Card, typed in upper case.
        if !fits(&upper, key_length) {
            if !(text_variable && card && empty && typed == upper && matches!(related.shape, Shape::Bare)) {
                return outside();
            }
            assume(self.entry(st, new_card_cell));
            return Err(self.relation_entry_error(st, idx, too_long(typed, key_length))?);
        }
        let filter = match &related.shape {
            Shape::Filtered(f) => Some(f.clone()),
            _ => None,
        };
        let exact = field_filter(key, FilterExpr::Eq(Value::Code(upper.clone().into())));
        let exact = !int_miss && self.related_exists(None, &related.table, &[exact])?;
        let padded = typed != typed.trim();
        // A Code variable held the upper-cased text of an exact key before this rule: the same value, read as main read it.
        if exact && !text_variable {
            return Ok(());
        }
        self.unseeded_read(
            &related.table,
            false,
            "the TableRelation completion of a TestPage entry",
        )?;
        let first = if padded {
            // A text with a leading or trailing space completes nothing (corpus-pr1668:"LT TSG SetValue Tests"/TextVar_LeadingSpace, corpus-pr1668:"LT TSG SetValue Tests"/TextVar_TrailingSpace); beside an exact key (inside the
            // filter) it takes the stored key when the trimmed text is that key in upper case (dialogs probe, _Project2
            // PadLead, _PaddedShapes, _IntKeyPadded, _CaptionMLPadded); with no such key it fails with the does-not-exist
            // error of the trimmed text, measured on the bare relation (_Project2, _IntKeyPadded, _CaptionMLPadded) and, for
            // spaces only, on every shape (_Spaces).
            if !text_variable || request {
                return outside();
            }
            if exact {
                let found = self.first_key_starting(&related, filter.as_ref(), &upper)?;
                if typed.trim() != upper || upper.is_empty() || found.as_deref() != Some(upper.as_str()) {
                    return outside();
                }
                new_card_cell = true;
                found
            } else if spaces || matches!(related.shape, Shape::Bare) {
                None
            } else {
                return outside();
            }
        } else {
            self.first_key_starting(&related, filter.as_ref(), &upper)?
        };
        match first {
            // The first key in key order inside the filter that starts with the text, case ignored, gives its stored key
            // (:408, :457, :958, :971, :1010, :1248, :1269; More :377, :422, :504, :547, :628, :785; corpus-pr1668:"LT TSG SetValue Tests"/SqlDataType_Cells), also
            // beside an exact key outside the filter (More :797, corpus-pr1668:"LT TSG SetValue Tests"/Filtered_LowerPrefixInsideAndExactOutside) and as the exact key inside it beside a longer
            // one outside (corpus-pr1668:"LT TSG SetValue Tests"/Filtered_ExactInsideLongerOutside). A lower-case exact key inside a filter gives the stored key too (dialogs probe), not
            // measured on a request page.
            Some(found) => {
                if filter.is_some() && typed != upper && found == upper {
                    if request {
                        return outside();
                    }
                    new_card_cell = true;
                }
                // A control that holds a value, with the typed text in another case than the held key it completes to: OnValidate
                // runs twice on BC (dialogs probe, _HeldKey Lower), which is not modelled.
                if self.dialog_page(st) && !empty && typed != found && held == found {
                    return outside();
                }
                // A key longer than the control: the length error (corpus-pr1668:"LT TSG SetValue Tests"/ShortVar_CompletedLonger), measured on a Code variable and, on the
                // bare relation of a Text variable that is no request page's, empty or holding a value (_ShortVar KeyLonger,
                // _HeldMore2 ShortKeyLonger: the control keeps its value).
                if !fits(&found, control_length) {
                    let text_measured = text_variable && !request && matches!(related.shape, Shape::Bare);
                    if !text_measured && (!empty || text_variable) {
                        return outside();
                    }
                    new_card_cell |= text_variable;
                    assume(self.entry(st, new_card_cell));
                    return Err(self.relation_entry_error(st, idx, too_long(&found, control_length))?);
                }
                assume(self.entry(st, new_card_cell));
                args[0] = Value::Text(found.into());
                Ok(())
            }
            // Else an exact key outside the filter is taken as typed (:494, :984; More :400, :606).
            None if exact => {
                assume(self.entry(st, new_card_cell));
                args[0] = Value::Text(typed.into());
                Ok(())
            }
            // Else the does-not-exist error with the captions and the Code-converted text (:432, :469, :506, :997, :1023,
            // :1035, :1159, :1210; More :388, :411, :458, :486, :525, :564, :617; corpus-pr1668:"LT TSG SetValue Tests"/CaptionML_LowerCaseAndNoRow, corpus-pr1668:"LT TSG SetValue Tests"/SqlDataType_Cells, corpus-pr1668:"LT TSG SetValue Tests"/TextVar_IntegerNoRow, corpus-pr1668:"LT TSG SetValue Tests"/TextVar_LeadingSpace); the control
            // keeps its value (:1048; More :525).
            None => {
                assume(self.entry(st, new_card_cell));
                let mut row = vec![Value::Null; related.table.fields.len()];
                row[key] = Value::Code(upper.into());
                let msg = format!(
                    "The {} does not exist. Identification fields and values: {}",
                    self.related_caption(&related),
                    self.identification(&related.table, &row)?
                );
                Err(self.relation_entry_error(st, idx, msg)?)
            }
        }
    }

    /// The first key of the related table in key order, inside `filter`, that starts with `upper`. A key stored as text is
    /// read from `upper` on, one row; a key stored as an Integer sorts by number, so the rows are read until one starts with it
    /// (corpus-pr1668:"LT TSG SetValue Tests"/SqlDataType_Cells: '1' gives 12 before 123, past 5).
    fn first_key_starting(
        &mut self,
        related: &Related,
        filter: Option<&FieldFilter>,
        upper: &str,
    ) -> Result<Option<String>, Signal> {
        let key = related.key;
        let mut filters: Vec<FieldFilter> = filter.into_iter().cloned().collect();
        let by_text = related.table.fields[key].code_storage == CodeStorage::Text;
        if by_text {
            filters.push(field_filter(
                key,
                FilterExpr::Range(Some(Value::Code(upper.into())), None),
            ));
        }
        let found = self.related_find(None, &related.table, &filters, |row| {
            let starts = key_text(&row[key]).starts_with(upper);
            if by_text || starts { Some(starts) } else { None }
        })?;
        Ok(found.map(|row| key_text(&row[key])))
    }

    /// The related table's caption in the does-not-exist text: its CaptionML's ENU entry where it declares one (corpus-pr1668:"LT TSG SetValue Tests"/CaptionML_LowerCaseAndNoRow),
    /// else its caption.
    fn related_caption(&self, related: &Related) -> String {
        let engine = self.engine();
        let props = &engine.program.objects[related.table.object as usize].properties;
        let caption = props.iter().any(|(k, _)| k.eq_ignore_ascii_case("Caption"));
        match (caption, declared_caption_ml(props)) {
            (false, Some(ml)) => crate::platform::objects::declared_caption(None, Some(ml), &related.table.name)
                .unwrap_or_else(|_| al_builtins::native::UNPINNED_ERROR.to_string()),
            _ => self.caption(&related.table),
        }
    }

    /// The related table of a variable control's relation `text` and its shape, if a cell measures it: the bare table or
    /// `Table.Field` of its key field; on a Text variable (`text_variable`) also `Table.Field` of a field in no key, its
    /// captions its names, and the bare table with one `where(Field = const(x))` on a stored Boolean or Text field outside
    /// the key, `x` a plain value. The table is one of the workspace whose primary key is one Code field stored as text, with
    /// no CaptionML on the table or that field; for a Code variable, and for a Text variable of a Card or dialog page, the bare
    /// table may store that key as an Integer (corpus-pr1668:"LT TSG SetValue Tests"/SqlDataType_Cells; dialogs probe _IntegerKey), and for a Text variable the table or its
    /// key field may declare a CaptionML (corpus-pr1668:"LT TSG SetValue Tests"/CaptionML_LowerCaseAndNoRow; dialogs probe _CaptionML, _KeyCaptionML).
    fn measured_relation(&self, text: &str, text_variable: bool, request: bool) -> Result<Option<Related>, Signal> {
        let head = before_where(text);
        let Some((table_name, field_name)) = simple_relation(head) else {
            return Ok(None);
        };
        let engine = self.engine();
        let tables = tables_named(&engine, &table_name);
        let [object] = tables.as_slice() else {
            return Ok(None);
        };
        let Some(table) = engine.tables[*object].clone() else {
            return Ok(None);
        };
        let key = match table.keys.first().map(Vec::as_slice) {
            Some([k]) if matches!(table.fields[*k].ty, RtType::Code(_)) => *k,
            _ => return Ok(None),
        };
        // A key stored as an Integer is measured on a Code variable (corpus-pr1668:"LT TSG SetValue Tests"/SqlDataType_Cells) and on a Text variable of a Card or dialog page
        // (dialogs probe), CaptionML on a Text variable (corpus-pr1668:"LT TSG SetValue Tests"/CaptionML_LowerCaseAndNoRow).
        let storage = match table.fields[key].code_storage {
            CodeStorage::Text => true,
            CodeStorage::Integer => !text_variable || !request,
            _ => false,
        };
        let table_ml = declared_caption_ml(&engine.program.objects[*object].properties);
        let key_ml = field_caption_ml(&engine, *object, key);
        let caption_ml = table_ml.is_some() || key_ml.is_some();
        if !storage || (caption_ml && !text_variable) {
            return Ok(None);
        }
        let named = |pos: usize| self.field_caption(&table, pos) == table.fields[pos].name;
        let position = |n: &str| table.fields.iter().position(|f| f.name.eq_ignore_ascii_case(n));
        let wheres = text[head.len()..].trim();
        let integer_key = table.fields[key].code_storage == CodeStorage::Integer;
        if integer_key && (field_name.is_some() || !wheres.is_empty()) {
            return Ok(None);
        }
        let shape = match (field_name.map(|n| position(&n)), wheres.is_empty()) {
            (None, true) => Shape::Bare,
            (Some(Some(p)), true) if p == key && !caption_ml => Shape::KeyField,
            (Some(Some(p)), true) if table.keys.iter().all(|k| !k.contains(&p)) => {
                let table_named = self.caption(&table) == table.name;
                if !(named(p) && named(key) && table_named)
                    || caption_ml
                    || field_caption_ml(&engine, *object, p).is_some()
                {
                    return Ok(None);
                }
                Shape::NonKey(p)
            }
            (None, false) if text_variable && !caption_ml => {
                let Some((name, constant)) = one_const_where(wheres) else {
                    return Ok(None);
                };
                let Some(p) = position(&name) else {
                    return Ok(None);
                };
                let class = engine.field_facts[table.object as usize][p].class;
                // Measured on a Boolean (:482-:506) and a Text field (SetValueTableRelationMore.al:595-:628).
                let kind = matches!(table.fields[p].ty, RtType::Boolean | RtType::Text(_));
                let plain = !constant.contains(['*', '|', '&', '<', '>', '=', '@', '?', '.']);
                if p == key || class != ir::FieldClass::Normal || !table.fields[p].stored || !kind || !plain {
                    return Ok(None);
                }
                let expr = self
                    .parse_filter_text(&constant, &table.fields[p].ty)
                    .map_err(|e| Signal::unsupported(format!("where() of a page control's TableRelation: {e}")))?;
                Shape::Filtered(field_filter(p, expr))
            }
            _ => return Ok(None),
        };
        let enu = [table_ml, key_ml]
            .into_iter()
            .flatten()
            .all(|ml| crate::platform::objects::declared_caption(None, Some(ml), "").is_ok());
        Ok(Some(Related {
            table,
            key,
            shape,
            integer_key,
            caption_ml,
            enu,
        }))
    }

    /// The error of a variable control's refused entry: `msg` in the frame of a validation error, no Refresh hint, code
    /// TestValidation (SetValueTableRelation.al:432 TextVar_NoRow, :519 NameVar_Exact).
    fn relation_entry_error(&mut self, st: &St, idx: usize, msg: String) -> Result<Signal, Signal> {
        let caption = self.control_caption(st, idx)?;
        let frame = self.validation_frame(st, idx, &caption);
        Ok(super::validation_text::validation_signal(
            &self.engine(),
            st,
            idx,
            msg,
            "",
            "TestValidation",
            frame,
        ))
    }

    /// The entry `typed` into a Code table field (position `pos` of the page's record) related to a table: a prefix of a key,
    /// case ignored, where no key is the text, takes the first such key in key order (:606, :1196; More :662, :676, :704,
    /// :746; corpus-pr1668:"LT TSG SetValue Tests"/IfRelation_Kind1Prefix, through the arm that applies), also over a held value and on an OpenNew row; a
    /// key longer than the empty field gives the length error (corpus-pr1668:"LT TSG SetValue Tests"/ShortHost_CompletedLonger). Measured on a Card over its source table opened on
    /// its own, the control the page's own with no extension trigger, related to the table or its key field, whose primary key
    /// is one Code field stored as text, with no CaptionML, in an English session. Everywhere else, and for an exact key or no
    /// key that starts with the text, the entry keeps main's path: it gives the "cannot be found" error and keeps the held
    /// value (:619; More :690, :758; corpus-pr1668:"LT TSG SetValue Tests"/IfRelation_Kind2OtherTable), and a where() relation applies its filter to the exact key (:1170, :1183).
    fn field_prefix_entry(
        &mut self,
        st: &St,
        idx: usize,
        pos: usize,
        typed: &str,
        args: &mut [Value],
    ) -> Result<(), Signal> {
        let engine = self.engine();
        let c = &page_of(&engine, st).controls[idx];
        let own_control = c.owner.is_none() && c.ext_triggers.is_empty() && c.ext_replaced.is_empty();
        let page = self.is_card(st)
            && self.has_source(st)
            && !self.is_list(st)
            && !self.is_request_page(st)
            && st.borrow().host.is_none()
            && !self.shows_no_row(st, idx);
        let english = al_builtins::format::FormatCtx::language(self) == 1033;
        let Some(field) = self.control_field(st, idx) else {
            return Ok(());
        };
        let Ok(Value::Code(upper)) = ops::convert(Value::Text(typed.into()), &RtType::Code(None)) else {
            return Ok(());
        };
        let upper = upper.to_string();
        if !(own_control && page && english && field.relation_runtime.is_empty() && typed == typed.trim()) {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let table = self.table(&rec)?;
        // The arm whose condition holds (an `if` relation: corpus-pr1668:"LT TSG SetValue Tests"/IfRelation_Kind1Prefix..IfRelation_Kind2OtherTable), as the TableRelation check picks it.
        let Some(arm) = self.relation_arm(&rec, &table, pos)? else {
            return Ok(());
        };
        let (Some(object), Some(&[])) = (arm.table, arm.wheres.as_deref()) else {
            return Ok(());
        };
        let Some(related) = engine.tables[object].clone() else {
            return Ok(());
        };
        let key = match related.keys.first().map(Vec::as_slice) {
            Some([k]) if matches!(related.fields[*k].ty, RtType::Code(_)) => *k,
            _ => return Ok(()),
        };
        let (field_length, fits_key) = match (&field.ty, &related.fields[key].ty) {
            (RtType::Code(Some(f)), RtType::Code(Some(k))) => (*f, Value::text_len(typed) <= *k as usize),
            _ => return Ok(()),
        };
        let checked = engine.field_facts[table.object as usize][pos].validate_relation;
        let temporary = engine.object_facts[object].temporary();
        let caption_ml = declared_caption_ml(&engine.program.objects[object].properties).is_some()
            || field_caption_ml(&engine, object, key).is_some();
        if !(fits_key && checked)
            || arm.field.is_some_and(|f| f != key)
            || temporary
            || caption_ml
            || related.fields[key].code_storage != CodeStorage::Text
        {
            return Ok(());
        }
        let exact = field_filter(key, FilterExpr::Eq(Value::Code(upper.clone().into())));
        if self.related_exists(Some(&rec), &related, &[exact])? {
            return Ok(());
        }
        let from = field_filter(key, FilterExpr::Range(Some(Value::Code(upper.clone().into())), None));
        let found = self.related_find(Some(&rec), &related, &[from], |row| {
            Some(key_text(&row[key]).starts_with(&upper))
        })?;
        let Some(found) = found.map(|row| key_text(&row[key])) else {
            return Ok(());
        };
        self.unseeded_read(&related, false, "the TableRelation completion of a TestPage entry")?;
        if Value::text_len(&found) > field_length as usize {
            let empty = matches!(&rec.borrow().fields[pos], Value::Code(t) if t.is_empty());
            if !empty {
                return Ok(());
            }
            assume(Assumption::TestPageSetValueTableRelation);
            let caption = self.control_caption(st, idx)?;
            let frame = self.validation_frame(st, idx, &caption);
            let suffix = self.validation_suffix(st, idx, true);
            let msg = too_long(&found, Some(field_length));
            return Err(super::validation_text::validation_signal(
                &self.engine(),
                st,
                idx,
                msg,
                suffix,
                "TestValidation",
                frame,
            ));
        }
        assume(Assumption::TestPageSetValueTableRelation);
        args[0] = Value::Code(found.into());
        Ok(())
    }
}

/// The length error of `value` written into a control of `length` characters (corpus-pr1668:"LT TSG SetValue Tests"/ShortVar_CompletedLonger, corpus-pr1668:"LT TSG SetValue Tests"/ShortHost_CompletedLonger).
fn too_long(value: &str, length: Option<u32>) -> String {
    format!(
        "The length of the string is {}, but it must be less than or equal to {} characters. Value: {value}",
        Value::text_len(value),
        length.unwrap_or_default()
    )
}

/// The `CaptionML` that `properties` declare.
fn declared_caption_ml(properties: &[(String, String)]) -> Option<&str> {
    properties
        .iter()
        .find(|(k, _)| k.eq_ignore_ascii_case("CaptionML"))
        .map(|(_, v)| v.as_str())
}

/// The `CaptionML` that field `pos` of table object `object` declares.
fn field_caption_ml(engine: &Engine, object: usize, pos: usize) -> Option<&str> {
    let field = engine.program.objects[object].table.as_ref()?.fields.get(pos)?;
    declared_caption_ml(&field.properties)
}

/// The text of a key value.
fn key_text(v: &Value) -> String {
    match v {
        Value::Text(t) | Value::Code(t) => t.to_string(),
        _ => String::new(),
    }
}

/// Whether a control's own TableRelation `text` is `Table` or `Table.Field`, with or without a `where(..)`, and names
/// exactly one table of the workspace, whose `TableType` is `Temporary`. A relation with an `if` condition does not.
fn relates_to_temporary_table(engine: &Engine, text: &str) -> bool {
    let Some((table, _)) = simple_relation(before_where(text)) else {
        return false;
    };
    matches!(tables_named(engine, &table).as_slice(), [t] if engine.object_facts[*t].temporary())
}

/// `text` up to its first `where` word outside double quotes (all of it when it has none).
fn before_where(text: &str) -> &str {
    let mut quoted = false;
    for (i, c) in text.char_indices() {
        if c == '"' {
            quoted = !quoted;
        } else if !quoted && text.get(i..i + 5).is_some_and(|w| w.eq_ignore_ascii_case("where")) {
            let starts_word = !text[..i].ends_with(|c: char| c.is_alphanumeric() || c == '_');
            let ends_word = !text[i + 5..].starts_with(|c: char| c.is_alphanumeric() || c == '_');
            if starts_word && ends_word {
                return &text[..i];
            }
        }
    }
    text
}

/// The field name and the constant of a `where(Field = const(x))` clause with one condition (`Field` bare or in double
/// quotes, `x` without quotes, parentheses or commas), if `wheres` is one.
fn one_const_where(wheres: &str) -> Option<(String, String)> {
    let word = |s: &str, w: &str| s.get(..w.len()).is_some_and(|h| h.eq_ignore_ascii_case(w));
    if !word(wheres, "where") {
        return None;
    }
    let inner = wheres[5..].trim().strip_prefix('(')?.strip_suffix(')')?.trim();
    let (name, rest) = match inner.strip_prefix('"') {
        Some(r) => r.split_once('"')?,
        None => inner.split_at(inner.find(|c: char| !(c.is_alphanumeric() || c == '_'))?),
    };
    let rest = rest.trim_start().strip_prefix('=')?.trim_start();
    if !word(rest, "const") {
        return None;
    }
    let constant = rest[5..].trim_start().strip_prefix('(')?.strip_suffix(')')?.trim();
    // A quoted constant (`const('Shared')`, More :595) is its text without the quotes.
    let constant = match constant.strip_prefix('\'').and_then(|c| c.strip_suffix('\'')) {
        Some(inner) => inner,
        None => constant,
    };
    let plain = !constant.is_empty() && !constant.contains(['(', ')', '\'', '"', ',']);
    (!name.is_empty() && plain).then(|| (name.to_string(), constant.to_string()))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn one_const_where_reads_one_condition_only() {
        assert_eq!(
            one_const_where("where(Active = const(true))"),
            Some(("Active".into(), "true".into()))
        );
        assert_eq!(
            one_const_where("WHERE (\"Is Active\"=CONST(Yes))"),
            Some(("Is Active".into(), "Yes".into()))
        );
        assert_eq!(one_const_where("where(Active = filter(true))"), None);
        assert_eq!(one_const_where("where(Active = const(true), Name = const(A))"), None);
        assert_eq!(
            one_const_where("where(Name = const('A B'))"),
            Some(("Name".into(), "A B".into()))
        );
        assert_eq!(one_const_where("where(Name = const('it''s'))"), None);
        assert_eq!(one_const_where("where(Code = field(Other))"), None);
    }
}
