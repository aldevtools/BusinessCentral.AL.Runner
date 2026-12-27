//! The decimal places of a page control: its DecimalPlaces, AutoFormatType and AutoFormatExpression with those of its table field,
//! by the rules of the assumption `testpage-typed-decimal-places`, beside the places without them. The readers of the format mark an
//! answer that the two make different (`ControlFormat::places_before`). Entry point: `control_places`.
use super::auto_format_writer_cell::ControlRead;
use super::format::is_field_reference;
use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The places of a control: (minimum, maximum).
type Pair = (u32, u32);

/// What [`Session::control_places`] gives.
pub(super) struct Places {
    pub now: Option<Pair>,
    /// The places without the assumption, where they are others.
    pub before: Option<Pair>,
}

#[derive(Clone, Copy, PartialEq, Eq)]
enum Rule {
    /// The rules of the assumption.
    Measured,
    /// DecimalPlaces of the control, else of the field, beat an AutoFormat; `3 :` is no value.
    Before,
}

/// What a control and one table field say about the places.
#[derive(Default)]
struct PlacesProps {
    /// DecimalPlaces of the control and of the field.
    control: Option<String>,
    field: Option<String>,
    /// AutoFormatType of the control, else of the field.
    kind: Option<String>,
    /// AutoFormatExpression of the field: what it gave, else its literal text.
    expression: Option<String>,
    /// The precision of `expression` where the control has no AutoFormatExpression.
    precision: Option<Pair>,
}

impl Session {
    /// The places of control `idx`, bound to `field`, a field of Rec, or to `var_field`, a field of the record `rec` of the page.
    ///
    /// On a page or request page without a source table, whatever its type, the field of a record variable gives no places
    /// (corpus-pr2842:"TP Typed Number Shapes"/None_Card, None_StdDialog, None_Navigate, None_Worksheet, None_Document, None_ListPlus,
    /// None_List, None_Confirm, None_NoType, None_CardPart, Host_None, Req_None); with a source table it does (the Src_ cells there).
    pub(super) fn control_places(
        &mut self,
        (st, idx): (&St, usize),
        read: ControlRead,
        (field, var_field): (Option<&ir::Field>, Option<&ir::Field>),
        rec: Option<Rec>,
    ) -> Result<Places, Signal> {
        let whole = field.or(var_field);
        let dropped = field.is_none() && var_field.is_some() && !self.has_source(st);
        let props = self.places_props((st, idx), read, whole.filter(|_| !dropped), rec.clone())?;
        let mut expression = None;
        let now = self.places((st, idx), &props, &mut expression, Rule::Measured)?;
        let before = if dropped {
            self.places_props((st, idx), read, whole, rec)
                .and_then(|props| self.places((st, idx), &props, &mut expression, Rule::Before))
        } else if props.control.is_some() || props.field.is_some() {
            self.places((st, idx), &props, &mut expression, Rule::Before)
        } else {
            Ok(now)
        };
        let two = |p: Option<Pair>| p.unwrap_or((2, 2));
        let before = match before {
            Ok(before) => Some(two(before)).filter(|b| *b != two(now)),
            // Without the assumption the control was refused.
            Err(_) => {
                assume(Assumption::TestPageTypedDecimalPlaces);
                None
            }
        };
        Ok(Places { now, before })
    }

    /// The properties of control `idx` and of `field`, the field it takes its places from; `rec` is the record of a field of a record
    /// variable, `None` for a field of the row.
    fn places_props(
        &mut self,
        (st, idx): (&St, usize),
        read: ControlRead,
        field: Option<&ir::Field>,
        rec: Option<Rec>,
    ) -> Result<PlacesProps, Signal> {
        let engine = self.engine();
        let ctl = &page_of(&engine, st).controls[idx];
        let lit = |n: &str| match ctl.prop(n) {
            Some(ir::PropVal::Lit(v)) => Some(v.clone()),
            _ => None,
        };
        let from_field = |n: &str| {
            field.and_then(|f| {
                f.properties
                    .iter()
                    .find(|(k, _)| k.eq_ignore_ascii_case(n))
                    .map(|(_, v)| v.clone())
            })
        };
        // The control's AutoFormatType, else its field's: a type the runtime does not model, or one a subscriber could resolve, is
        // refused before any expression runs.
        let kind = lit("autoformattype").or_else(|| from_field("autoformattype"));
        if let Some(kind) = &kind {
            if let Some(why) = pagefmt::unmodelled_auto_format_type(kind) {
                return unsupported(why);
            }
            self.refuse_auto_format_writer_on_control(st, idx, kind, read)?;
        }
        let own_expression = ctl.prop("autoformatexpression").is_some();
        let text = from_field("autoformatexpression");
        let expression = match (field, text) {
            (Some(f), Some(text)) if !own_expression && !is_text_literal(&text) => {
                Some(self.field_format_expression((st, idx), f, &text, rec)?)
            }
            (_, text) => text.map(|e| unquote(&e)),
        };
        // The precision of the table field's AutoFormatExpression beats the control's DecimalPlaces when the control names no
        // expression of its own (corpus:"LT P113 AutoFormat": PDec `DecimalPlaces = 1 : 1` over a field
        // with `<Precision,3:3>` shows three places).
        let precision = expression
            .as_deref()
            .filter(|_| !own_expression)
            .and_then(pagefmt::parse_precision);
        Ok(PlacesProps {
            control: lit("decimalplaces"),
            field: from_field("decimalplaces"),
            kind,
            expression,
            precision,
        })
    }

    /// What `text`, the AutoFormatExpression of table field `f` that is an expression, gives, read through a control that names no
    /// expression of its own: a field of the row is evaluated with the control's row (corpus:"LT QI Table Field AutoFormat";
    /// control expressions: corpus:page:"PW AutoFormat Card", corpus:page:"ALT AutoFormat Card"; literal field expressions:
    /// corpus:"LT P113 AutoFormat"). A procedure call takes what the page's fetch gave (`format_procedure.rs`); any other
    /// expression is refused.
    fn field_format_expression(
        &mut self,
        (st, idx): (&St, usize),
        f: &ir::Field,
        text: &str,
        rec: Option<Rec>,
    ) -> Result<String, Signal> {
        // BC runs an expression that calls a procedure when the page fetches the row (open, Next,
        // GoToRecord), not when the text is read (corpus:"LT QI Table Field AutoFormat"/QI_Type10Procedure_Card_Calls
        // QI_Type10Procedure_Card_Calls `after-open` fmt();fmt(A);, `after-t10-read` empty). Evaluated on read,
        // its side effects and errors would come at the wrong time: the read takes what the fetch kept, and refuses
        // when no pinned fetch ran it (`format_procedure.rs`, the file header of corpus:"PG6 AF Procedure Control").
        if super::format_procedure::calls_procedure(text) {
            return self.format_procedure_text(st, idx, &f.name);
        }
        if let Some(why) = f.auto_format_refusal.clone() {
            return unsupported(why);
        }
        let Some((object, routine)) = f.auto_format_expression else {
            return unsupported(
                "a control over a table field whose AutoFormatExpression is an expression that did not compile",
            );
        };
        // A field of the row (`Rec."Currency Code"`, `"Currency Code"`) is pinned on a Card and a List, read on every
        // row it moves to (corpus:"LT QI Table Field AutoFormat"/QI_TableFieldExpression_Card_ShowCurrencyNever, corpus:"LT QI Table Field AutoFormat"/QI_TableFieldExpression_List_ShowCurrencyNever
        // QI_TableFieldExpression_List_ShowCurrencyNever: First, Next, Previous). Any other expression is not.
        if !is_field_reference(text) {
            return unsupported(format!(
                "a control over table field {} whose AutoFormatExpression is neither a field of the row nor a text (not pinned)",
                f.name
            ));
        }
        let rec = rec.unwrap_or_else(|| self.page_rec(st));
        match self.call_on_record(object, routine, rec, None, Vec::new())?.0 {
            Value::Text(t) | Value::Code(t) => Ok(t.into_string()),
            other => unsupported(format!(
                "the AutoFormatExpression of field {} gave a {}",
                f.name,
                other.describe()
            )),
        }
    }

    /// The places `p` gives by `rule`. `expression` keeps what the control's own AutoFormatExpression gave, so that it runs once.
    fn places(
        &mut self,
        (st, idx): (&St, usize),
        p: &PlacesProps,
        expression: &mut Option<Option<String>>,
        rule: Rule,
    ) -> Result<Option<Pair>, Signal> {
        if p.precision.is_some() {
            return Ok(p.precision);
        }
        let kind = p.kind.as_deref().map(str::trim);
        let own = match rule {
            Rule::Measured => own_places(p.control.as_deref(), p.field.as_deref()),
            Rule::Before => p
                .control
                .as_deref()
                .or(p.field.as_deref())
                .and_then(pagefmt::parse_decimal_places),
        };
        // AutoFormatType 1, 2, 4, 5, 10 and 11 beat the DecimalPlaces of the control and of the field, type 0 does not
        // (corpus-pr2842:"TP Typed Decimal Limit"/A1Dp, PA1OverDp, PA10OverDp, PA10WideOverDp, PDpOverA1, PDpAndA1; types 0, 2 and
        // 11: corpus-pr2842:"TP Typed Number Forms"/Kind_A2Dp, Kind_A11Dp, Kind_PA0AndDp; types 4 and 5:
        // corpus-pr2842:"TP Typed Number Shapes"/Kinds_45). Type 10 without a precision keeps them, and so do the types that are not
        // measured.
        let wins = rule == Rule::Measured && matches!(kind, Some("1" | "2" | "4" | "5" | "10" | "11"));
        if own.is_some() && !wins {
            return Ok(own);
        }
        if expression.is_none() {
            let engine = self.engine();
            *expression = Some(match page_of(&engine, st).controls[idx].prop("autoformatexpression") {
                Some(ir::PropVal::Lit(v)) => Some(unquote(v)),
                Some(routine) => match self.prop_routine_value(st, idx, routine)? {
                    Some(Value::Text(t) | Value::Code(t)) => Some(t.into_string()),
                    _ => None,
                },
                None => None,
            });
        }
        // An auto-format expression carries a precision: `<Precision,4:4><Standard Format,0>`
        // (corpus:"ALT AutoFormat Tests", corpus:"AFT Expression Timing Tests").
        // The table field's own expression applies when the control has none (pages/run-modal/
        // corpus:"LT P113 AutoFormat": T10 `<Precision,3:3>` shows 1,234.500, PovT0 with type 0 keeps the field's 3 places).
        let expr = expression
            .as_ref()
            .and_then(|e| e.as_deref())
            .or(p.expression.as_deref());
        if let Some(precision) = expr.and_then(pagefmt::parse_precision) {
            return Ok(Some(precision));
        }
        // AutoFormatType 1, 2, 4 and 5 (on the control, else on the table field): the places of an
        // amount or a unit amount, from the currency the expression names
        // (corpus:"PW AutoFormat Probe", see `auto_format_places`).
        let Some(kind) = kind.filter(|k| matches!(*k, "1" | "2" | "4" | "5")) else {
            return Ok(own);
        };
        match self.auto_format_places(kind, expr.unwrap_or_default()) {
            // The DecimalPlaces beside an AutoFormat that is refused keep the control running, as before.
            Err(Signal::Unsupported(_)) if own.is_some() => Ok(own),
            places => places.map(Some),
        }
    }
}

/// The places of a control from its own DecimalPlaces and its table field's: the control's, with no more than the field's maximum
/// (corpus-pr2842:"TP Typed Decimal Limit"/PWide, PTight, PMinOverMax, XBase, XTight). `3 :` is `3 : 3` (Table_MinimumOnly and
/// PMinOnly there).
fn own_places(control: Option<&str>, field: Option<&str>) -> Option<Pair> {
    let read = |p: Option<&str>| {
        let p = p?.trim_end();
        pagefmt::parse_decimal_places(p.strip_suffix(':').unwrap_or(p))
    };
    match (read(control), read(field)) {
        (Some((min, max)), Some((_, most))) => Some((min.min(most), max.min(most))),
        (control, field) => control.or(field),
    }
}
