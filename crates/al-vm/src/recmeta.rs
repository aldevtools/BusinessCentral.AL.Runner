//! Record builtins that read table metadata or guard on session state:
//! `TestField`, `Truncate`, `FieldCaption`, `FieldName`, `FieldNo`,
//! `TableCaption`, `TableName`.
//!
//! Entry points: `string_literal`, `mentions_table`, `is_blank`. `field_caption_class_value` runs a
//! table field's CaptionClass expression for every reader (FieldCaption, FieldRef.Caption, the page
//! runs of `pages/caption_runs.rs`) and refuses a read of the field's caption while its own
//! expression is on the call stack (al-runner issue 8329). TransferFields: `transfer_fields` walks
//! the target's fields; `transfer_field` decides a field declared ObsoleteState = Removed on either
//! side (`removed_pair_measured`, assumptions `transferfields-removed-field`, corpus PR 1486,
//! `transferfields-removed-source`, corpus PR 1743, and `transferfields-removed-source-other-app`, corpus PR 1796) and
//! `move_field` moves a live field.

use crate::Session;
use crate::blob_transfer::BlobMove;
use crate::permission_bulk_no_match::RecordCaller;
use crate::recordid_key_values::{KeyReader, KeyText, split_key_text};
use crate::records::same_dep_cell::{BulkRow, BulkServe};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::describe::Describe;
use al_builtins::native::{AlError, Signal, unsupported};
use al_builtins::ops;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, RtType, Value};
use al_data::{Store, TableDef};
use std::cell::RefCell;
use std::cmp::Ordering;
use std::rc::Rc;

type Rec = Rc<RefCell<RecordState>>;

/// [`error`] with the text `GetLastErrorText(true)` answers for it.
fn error_redacted(message: String, code: &str, redacted: String) -> Signal {
    Signal::Error(Box::new(AlError {
        message,
        code: code.into(),
        origin: al_builtins::native::ErrorOrigin::Redacted(redacted),
        ..Default::default()
    }))
}

const EMPTY_FIELD_MID: &str = " must have a value in ";
const EMPTY_FIELD_END: &str = ". It cannot be zero or empty.";

/// The TestField error of a field that holds no value, code TestField: "<field> must have a value in <table>: <key>. It
/// cannot be zero or empty." The flag hides the key (corpus:"LT P86 Last Error"/TestField_Exclude, corpus:"LT P70 LastErr Flag Rt"/Flag_TestFieldForms).
fn empty_field_error(caption: &str, table: &str, key: &str) -> Signal {
    error_redacted(
        format!("{caption}{EMPTY_FIELD_MID}{table}: {key}{EMPTY_FIELD_END}"),
        "TestField",
        format!("{caption}{EMPTY_FIELD_MID}{table}: <redacted>{EMPTY_FIELD_END}"),
    )
}

/// Whether `e` is the error [`empty_field_error`] makes (`reports/save_trigger_error.rs` tells it from the other TestField
/// errors).
pub(crate) fn is_empty_field_error(e: &AlError) -> bool {
    e.code == "TestField" && e.message.contains(EMPTY_FIELD_MID) && e.message.ends_with(EMPTY_FIELD_END)
}

fn error(message: String, code: &str) -> Signal {
    Signal::Error(Box::new(AlError {
        message,
        code: code.into(),
        call_stack: String::new(),
        ..Default::default()
    }))
}

/// The text of an AL string literal property value (`'it''s'` → `it's`), if it is one.
pub(crate) fn string_literal(v: &str) -> Option<String> {
    let v = v.trim();
    let inner = v.strip_prefix('\'')?.strip_suffix('\'')?;
    let mut out = String::new();
    let mut chars = inner.chars();
    while let Some(c) = chars.next() {
        if c == '\'' {
            // Only a doubled quote may appear inside the literal.
            if chars.next() != Some('\'') {
                return None;
            }
        }
        out.push(c);
    }
    Some(out)
}

/// Whether a `TableRelation` value names `table` (lower case) anywhere: as a quoted
/// identifier or as a bare word. Over-approximates (a field of that name also counts), which
/// only makes callers refuse more.
pub(crate) fn mentions_table(relation: &str, table: &str) -> bool {
    let lower = relation.to_lowercase();
    if lower.contains(&format!("\"{table}\"")) {
        return true;
    }
    lower
        .split(|c: char| !(c.is_alphanumeric() || c == '_'))
        .any(|w| !w.is_empty() && w == table)
}

/// The text of the error a write raises on a field it may not change (`ModifyAll` on SystemId or an AutoIncrement field):
/// "You cannot change the value of the <field> field.", two `BR`, "Table: <table>".
pub(crate) fn cannot_change_value_text(field: &str, table: &str) -> String {
    let br = crate::records::BR;
    format!("You cannot change the value of the {field} field.{br}{br}Table: {table}")
}

/// Whether a value is its type's blank value (what `TestField(Field)` rejects).
pub(crate) fn is_blank(v: &Value) -> Result<bool, Signal> {
    Ok(match v {
        Value::Integer(0) | Value::BigInteger(0) | Value::Byte(0) | Value::Char(0) => true,
        Value::Decimal(d) => d.is_zero(),
        Value::Boolean(b) => !b,
        Value::Text(s) | Value::Code(s) => s.is_empty(),
        Value::DateFormula(s) => s.is_empty(),
        Value::Date(d, _) => *d == 0,
        Value::Time(t) | Value::DateTime(t) | Value::Duration(t) => *t == 0,
        Value::Guid(g) => *g == [0; 16],
        Value::Option(o, _) => *o == 0,
        Value::Enum(_, o) => *o == 0,
        // A RecordId field is blank while nothing was assigned; the id of an initialized record that holds no key
        // is a value (corpus:"LT P135 Rid TestField"/P135_TestField_BlankRecordId,
        // P135_TestField_AssignedRecordId; corpus:"LT P128 TF RecordId"/P128_TestField_RecordIdField_Blank).
        Value::Library(al_builtins::library_kind::LibraryKind::RecordId, cell) => match *cell.borrow() {
            al_builtins::value::LibraryValue::RecordIdNoTable(_) => {
                return Err(Signal::unsupported(
                    "TestField of a RecordId of a table number no table has (not pinned)",
                ));
            }
            ref l => matches!(l, al_builtins::value::LibraryValue::Empty),
        },
        Value::Integer(_) | Value::BigInteger(_) | Value::Byte(_) | Value::Char(_) => false,
        // A Blob with no content is blank, after CalcFields or not; one with content is a value, written through a stream and not
        // saved, fetched by CalcFields, or read by Get or Find without CalcFields (corpus:"LT PnE Record Misc":
        // TestField_Blob noDataNoCalc, noDataCalc, dataNoCalcPassed; corpus:"LT TF Blob Decimal":
        // TestField_Blob_StoredContent `after_get_without_calcfields`, `after_calcfields`, `after_clear_saved_and_calcfields`;
        // TestField_Blob_AutoCalcAndSetLoadFields).
        Value::Blob(b) => {
            let buf = b.borrow();
            if let Some(what) = &buf.render_pending {
                if al_builtins::stream::is_unloaded_write_mark(what) {
                    return Err(al_builtins::stream::render_pending_error(what));
                }
                return unsupported("TestField of a Blob that holds the output of a report run for its effects only");
            }
            buf.bytes.is_empty()
        }
        other => {
            return unsupported(format!(
                "TestField of a {} field: when it counts as blank, and the error text, are not pinned (docs/probes-needed.md)",
                other.describe()
            ));
        }
    })
}

fn arg_pos(args: &[Value], i: usize) -> Result<usize, Signal> {
    match args.get(i) {
        Some(Value::Integer(p)) => Ok(*p as usize),
        other => unsupported(format!("field argument {}", other.describe())),
    }
}

impl Session {
    /// `Format(Record)`, `Format(RecordRef)` and `Format(FieldRef)`. A record formats as the
    /// `Format` of its fields joined by a TAB: the normal fields in field-number order, then the
    /// FlowFields in field-number order with the value they hold, system fields left out
    /// (corpus:"Probe Format Record"/FormatRecord_IsTheFieldsJoinedByTab_FlowFieldsLast, corpus:"Probe Format Record"/TabText, corpus:"Probe Format Record"/FormatRecord_ClearedRecord_ShowsInitialValues, corpus:"Probe Format Record"/FormatRecord_DiffersWithAnyOneField_AndNotForCopies). A FlowFilter field is left out: nothing
    /// pins it (docs/probes-needed.md).
    pub(crate) fn format_composite_value(&mut self, v: &Value) -> Option<Result<String, Signal>> {
        let (rec, only) = match v {
            // Format(Rec) reads every field of the buffer: refused on the marks a field read refuses.
            Value::Record(r) => match crate::records::buffer_read_refused(r) {
                Some(why) => return Some(Err(Signal::unsupported(format!("Format of a record: {why}")))),
                None => (r.clone(), None),
            },
            Value::Library(_, l) => match &*l.borrow() {
                al_builtins::value::LibraryValue::RecordRef(r) => (r.clone(), None),
                al_builtins::value::LibraryValue::FieldRef(r, p)
                | al_builtins::value::LibraryValue::KeyFieldRef(r, p) => (r.clone(), Some(*p)),
                al_builtins::value::LibraryValue::UserNameFieldRef { .. } => {
                    return Some(Err(Signal::Unsupported(
                        "Format of a FieldRef to a user-name system FlowField (not pinned)".into(),
                    )));
                }
                _ => return None,
            },
            _ => return None,
        };
        if let Err(e) =
            self.relation_field_no_row_read(&rec, only, crate::platform::relation_field_no_readers::Reader::Format)
        {
            return Some(Err(e));
        }
        Some(self.format_record_fields(&rec, only))
    }

    /// `Format(FieldRef, Length, 1 | 2 | 9)` reads the field as `FieldRef.Value` does: the no-field RelationFieldNo 0 of the
    /// Field table is refused there as `Format` (`relation_field_no_readers`).
    pub(crate) fn format_fieldref_value_read(&self, fr: &Value) -> Result<(), Signal> {
        let Value::Library(_, l) = fr else {
            return Ok(());
        };
        let (rec, pos) = match &*l.borrow() {
            al_builtins::value::LibraryValue::FieldRef(r, p) | al_builtins::value::LibraryValue::KeyFieldRef(r, p) => {
                (r.clone(), *p)
            }
            _ => return Ok(()),
        };
        self.relation_field_no_row_read(
            &rec,
            Some(pos),
            crate::platform::relation_field_no_readers::Reader::Format,
        )
    }

    fn format_record_fields(&self, rec: &Rc<RefCell<RecordState>>, only: Option<usize>) -> Result<String, Signal> {
        const SYSTEM_FIELD_BASE: u32 = 2_000_000_000;
        let t = self.table(rec)?;
        let fields = rec.borrow().fields.clone();
        let one = |pos: usize| -> Result<String, Signal> {
            let value = &fields[pos];
            match (&t.fields[pos].ty, value) {
                (al_builtins::value::RtType::Option(_), Value::Option(o, _)) => {
                    let Some((_, members)) = self.members_of_field(&t, pos)? else {
                        return unsupported("Format of an Option field");
                    };
                    Ok(members
                        .iter()
                        .find(|(ord, _, _)| ord == o)
                        .map_or_else(|| o.to_string(), |(_, _, caption)| caption.clone()))
                }
                _ => al_builtins::format::try_format(value, 0, 0, self).map_err(Signal::unsupported),
            }
        };
        if let Some(pos) = only {
            return one(pos);
        }
        let mut order: Vec<usize> = (0..t.fields.len())
            .filter(|&i| t.fields[i].id < SYSTEM_FIELD_BASE)
            .collect();
        order.sort_by_key(|&i| t.fields[i].id);
        // The stored fields come first, then the FlowFilter fields and then the FlowFields, each in field number
        // order; a FlowFilter field shows the value the field holds (0 for an Integer) whatever filter was set on it
        // (corpus:"Probe Type Forms"/FormatRecord_WithFlowFilter_BeforeAndAfterSetRange and
        // corpus:"W7 Format Record"/FormatRecord_FlowFilterField, BC 27.5 and 29.0).
        // All FlowFilter fields come before the FlowFields, whatever their numbers
        // (corpus:"LT PnE Record Misc"/FormatRecord_FlowFilterPlacement `afterCalc`: filter 2, FlowField 3,
        // filter 4 show as `0 0 1`).
        let (mut normal, calculated): (Vec<usize>, Vec<usize>) = order.into_iter().partition(|&i| t.fields[i].stored);
        // The primary key fields come first, in key order, then the other stored fields in field number order: a key on the
        // last field gives `7<TAB>Last<TAB>3` (corpus:"FMT Record Subst Arg"/RecordArg_KeyOnLastField_EmptyAndFilled
        // RecordArg_KeyOnLastField_EmptyAndFilled `filled format`).
        if let Some(key) = t.keys.first() {
            let rest: Vec<usize> = normal.iter().copied().filter(|i| !key.contains(i)).collect();
            normal = key.iter().copied().filter(|i| normal.contains(i)).chain(rest).collect();
        }
        let schema = self.engine.program.objects[t.object as usize].table.as_ref();
        let (filters, flow_fields): (Vec<usize>, Vec<usize>) = calculated
            .into_iter()
            .partition(|&i| schema.and_then(|s| s.fields.get(i)).is_some_and(|f| f.flow_filter));
        let mut parts = Vec::new();
        for i in normal.into_iter().chain(filters).chain(flow_fields) {
            parts.push(one(i)?);
        }
        Ok(parts.join("\t"))
    }

    /// `FieldCaption` / `FieldRef.Caption`: refused for a system field whose caption the corpus does not pin. `rec` is the
    /// record whose caption is read; without one (a query column) a CaptionClass expression is refused.
    pub(crate) fn field_caption_checked(
        &mut self,
        t: &TableDef,
        pos: usize,
        rec: Option<&Rc<RefCell<RecordState>>>,
    ) -> Result<String, Signal> {
        let written = self.field_caption_written(t, pos, true)?;
        // With an OnAfterCaptionClassResolve subscriber an area 3 CaptionClass is translated as well, which raises the event
        // (corpus:"LT Y71 Caption Class Events"/CaptionClass_AfterGlobalLanguage1030; FieldCaption: corpus:"LT WC Ext Caption Resolve"
        // WcExtField_Area3_FieldCaption). `3,` alone raises nothing and gives the Caption (WcExtField_ThreeAlone_FieldCaption).
        if matches!(written, WrittenCaption::Text(_)) && self.after_resolve_subscribed() {
            if let Some(class) = self
                .field_property(t, pos, "CaptionClass")
                .and_then(|v| string_literal(&v))
            {
                if class.len() > 2 && class.starts_with("3,") {
                    // FieldCaption raises no CaptionClassTranslate of UI Helper Triggers (events/platform-triggers/
                    // corpus:"LT W Pt Observe"/Captions `Captions`, `fieldcap` log=[]).
                    return self.caption_class_translate_silent(&class);
                }
            }
        }
        match written {
            WrittenCaption::Text(caption) => Ok(caption),
            WrittenCaption::Class(class) => {
                if !class.contains(',') && !self.after_resolve_subscribed() {
                    return unsupported(format!(
                        "FieldCaption of a field whose CaptionClass `{class}` has no comma (not pinned)"
                    ));
                }
                self.caption_class_translate(&class)
            }
            // A CaptionClass that is an expression runs once per read, with the record that reads it (record/lt-qd-captionclass-
            // areas/QdCaptionClassAreas.al:323-347 Expression_PerRead_CallCount, :350-372 Expression_ChangesRec), and its
            // result goes through the same resolvers as a literal (:262-296 Expressions_FieldCaption, :376-418
            // Expressions_FieldRefCaption).
            WrittenCaption::Expr(expr) => {
                let class = self.field_caption_class_value(t, pos, rec, &expr)?;
                match expression_class(&class) {
                    ExprCaption::FieldCaption => Ok(self.field_caption(t, pos)),
                    ExprCaption::Text(c) => self.expression_text_caption(&class, c),
                    ExprCaption::Translate => self.caption_class_translate(&class),
                    // A subscriber that resolves the text to the empty caption leaves the field's Caption on a table read
                    // (corpus:"CCA Own Area Tests"/OwnArea_FieldCaption_TextForms FieldCaption, corpus:"CCA Own Area Tests"/OwnArea_FieldRefCaption_TextForms FieldRef.Caption, corpus:"CCA Own Area Tests"/OwnArea_CardControl_TextForms6To10 `fc` after the Card;
                    // a control shows the empty text, corpus:"CCA Own Area Tests"/OwnArea_CardControl_TextForms6To10 `cap1`).
                    ExprCaption::Plain => {
                        match self.expression_plain_caption(&t.fields[pos].name, &class, |_| Ok(true))? {
                            caption if caption.is_empty() && class.contains(',') => Ok(self.field_caption(t, pos)),
                            caption => Ok(caption),
                        }
                    }
                }
            }
        }
    }

    /// The caption of field `pos` that its declaration gives, a literal CaptionClass the platform translates, or the
    /// CaptionClass expression.
    /// `caption_read`: the read is `FieldCaption` or `FieldRef.Caption` (`field_caption_translation`).
    pub(crate) fn field_caption_written(
        &self,
        t: &TableDef,
        pos: usize,
        caption_read: bool,
    ) -> Result<WrittenCaption, Signal> {
        if let Some(why) = self.field_caption_class_refusal(t, pos) {
            return unsupported(why);
        }
        // A translation file of the table's app gives the caption in another language (ADR-053 step 2).
        match self.field_caption_translation(t, pos, caption_read) {
            Err(why) => return unsupported(why),
            Ok(Some(text)) => return Ok(WrittenCaption::Text(text)),
            Ok(None) => {}
        }
        let has_caption = self.field_property(t, pos, "Caption").is_some();
        if t.fields[pos].id >= 2_000_000_000 && !has_caption {
            return unsupported(format!("the caption of system field {}", t.fields[pos].name));
        }
        // A field with a CaptionClass: `3,<text>` reads as <text> ('3,' alone as the Caption); a numeric area other than 3
        // or an empty area goes to the platform's translation, which raises OnResolveCaptionClass and keeps what it translated
        // for the session (record/captions/QdCaptionClassAreas.al:233-258 Literals_FieldCaption: '2,0,x' reads
        // `x Excl. VAT`, '5,3,' `Bill-to County` through Base Application's subscribers; pages/triggers/
        // corpus:"LT P84 Cap Tests": a text no subscriber resolves stays as written, and a second read raises no event). A non-numeric
        // area goes the same way: OnResolveCaptionClass with the area, the rest and the session language, the caption a
        // subscriber resolves, else the whole text (also with a Caption property), kept for the session and shared with
        // CaptionClassTranslate (corpus branch al-runtime-rs-staging-r6985, corpus:"R6985 FieldCaption Area":
        // FieldCaption_ClaimedArea, _SecondRead, _UnclaimedArea, FieldRefCaption_ClaimedArea, FieldCaption_ThenCaptionClassTranslate,
        // FieldCaption_InOnValidate; on master corpus:"LT AN TestPage Tests"/An19_TableFieldCaptionClass_NonNumericArea,
        // 'X,Y' unclaimed). A text with no comma is pinned only with an OnAfterCaptionClassResolve subscriber: refused otherwise.
        let declared = self.field_property(t, pos, "CaptionClass");
        if let Some(v) = declared.as_ref().filter(|v| string_literal(v).is_none()) {
            return Ok(WrittenCaption::Expr(v.clone()));
        }
        if let Some(class) = declared.and_then(|v| string_literal(&v)) {
            return match class.split_once(',') {
                Some(("3", "")) => Ok(WrittenCaption::Text(self.field_caption(t, pos))),
                Some(("3", rest)) => Ok(WrittenCaption::Text(rest.to_string())),
                Some(_) => Ok(WrittenCaption::Class(class)),
                // With an OnAfterCaptionClassResolve subscriber the read raises the event (`FieldCaption`'s Class arm;
                // WcExtField_NoComma_FieldCaption); without one the shape stays refused.
                None => Ok(WrittenCaption::Class(class)),
            };
        }
        Ok(WrittenCaption::Text(self.field_caption(t, pos)))
    }

    /// Why a read of field `pos`'s caption is refused (see `ir::Field::caption_class_refusal`).
    pub(crate) fn field_caption_class_refusal(&self, t: &TableDef, pos: usize) -> Option<String> {
        self.engine.program.objects[t.object as usize]
            .table
            .as_ref()
            .and_then(|s| s.fields.get(pos))
            .and_then(|f| f.caption_class_refusal.clone())
    }

    /// The text field `pos`'s CaptionClass expression `expr` gives, run with `rec` as Rec (see `field_caption_checked`).
    pub(crate) fn field_caption_class_value(
        &mut self,
        t: &TableDef,
        pos: usize,
        rec: Option<&Rc<RefCell<RecordState>>>,
        expr: &str,
    ) -> Result<String, Signal> {
        let routine = self.engine.program.objects[t.object as usize]
            .table
            .as_ref()
            .and_then(|s| s.fields.get(pos))
            .and_then(|f| f.caption_class);
        let (Some((object, routine)), Some(rec)) = (routine, rec) else {
            return unsupported(format!(
                "the caption of field {} whose CaptionClass is the expression `{}`, read without a record",
                t.fields[pos].name,
                expr.trim()
            ));
        };
        // A read of the field's caption while its own expression runs, from that expression or from one it calls: what BC's
        // nested read gives is not pinned (al-runner issue 8329: the reporter's `'3,' + FieldCaption(<same field>)` passes on
        // BC 29.1 with the field's caption), so it refuses instead of running the expression again.
        let running =
            (self.frames.iter().zip(&self.call_stack)).any(|(&o, f)| !f.event && (o, f.routine) == (object, routine));
        if running {
            return unsupported(format!(
                "the caption of field {} read while its own CaptionClass expression runs (not pinned, al-runner issue 8329)",
                t.fields[pos].name
            ));
        }
        let class = self.call_on_record(object, routine, rec.clone(), None, Vec::new())?.0;
        Self::refuse_rendered_caption_class(&class)?;
        match class {
            Value::Text(c) | Value::Code(c) => Ok(c.into_string()),
            other => unsupported(format!(
                "the CaptionClass expression of field {} gave a {}",
                t.fields[pos].name,
                other.describe()
            )),
        }
    }

    /// A field's caption: its `Caption` property, else the ENU entry of its `CaptionML` (corpus:"LT RcB Init":
    /// Props_BlankZero_Option_Caption `field caption`), else its name.
    pub(crate) fn field_caption(&self, t: &TableDef, pos: usize) -> String {
        self.engine.program.objects[t.object as usize]
            .table
            .as_ref()
            .and_then(|s| s.fields.get(pos))
            .and_then(|f| {
                let prop = |n: &str| {
                    f.properties
                        .iter()
                        .find(|(k, _)| k.eq_ignore_ascii_case(n))
                        .map(|(_, v)| v.as_str())
                };
                match (prop("Caption"), prop("CaptionML")) {
                    (Some(c), _) => string_literal(c),
                    (None, Some(ml)) => crate::platform::objects::declared_caption(None, Some(ml), "").ok(),
                    (None, None) => None,
                }
            })
            .unwrap_or_else(|| t.fields[pos].name.clone())
    }

    /// Formats a value for an error message; kinds `Format` cannot render yet are refused.
    pub(crate) fn message_value(&self, v: &Value) -> Result<String, Signal> {
        match v {
            Value::Null
            | Value::Boolean(_)
            | Value::Integer(_)
            | Value::BigInteger(_)
            | Value::Byte(_)
            | Value::Char(_)
            | Value::Decimal(_)
            | Value::Text(_)
            | Value::Code(_)
            | Value::Option(..)
            | Value::Enum(..)
            | Value::Guid(_)
            | Value::Date(..)
            // A DateTime reads as Format gives it, to the minute (corpus:"LT TFT FRef Temporal":
            // P189_FldRef_DateTime_Value, `03/15/24 12:00 PM` for 12:00:00 and 12:00:01).
            | Value::DateTime(_)
            // A Time reads as Format gives it: a 12-hour clock with the hour padded by a space, no milliseconds, the undefined
            // time as nothing (corpus:"LT P96 Temporal"/Temporal_Time_DateTime_1, recordref-fieldref/fieldref/
            // corpus:"LT FRTF Time"/Time_Plain_EqualAndDifferent ` 1:00:00 PM`).
            | Value::Time(_)
            // A Duration reads as Format gives it: `41 days 16 hours`, `1 second`, the zero Duration as nothing (`''` in a filter
            // text; corpus:"Test FieldRef Filter" FieldRef_SetFilter_Zero_Duration, corpus PR 1248).
            | Value::Duration(_)
            | Value::DateFormula(_) => al_builtins::format::try_format(v, 0, 0, self).map_err(Signal::unsupported),
            // A RecordId reads as Format gives it (`Table: key`, corpus:"PA RecordRef Contracts"/RecordId_FormatForms); an error
            // message shows it the same way (corpus:"LT P168 RecordId Message"/P168_Error_RecordIdAsArgument_PlainKey and siblings).
            Value::Library(al_builtins::library_kind::LibraryKind::RecordId, _) => {
                al_builtins::format::try_format(v, 0, 0, self).map_err(Signal::unsupported)
            }
            other => unsupported(format!("a {} value in an error message", other.describe())),
        }
    }

    /// `Code=ABC` style identification of the row's primary key, as in TestField errors
    /// (corpus record/TestRecordTestFieldLookupPageId_Tests.al:54-72 pins the single-field form).
    /// The platform's insert trigger of Document Service (2000000114): with an empty Folder it raises the TestField error of
    /// the Folder, code TestField (corpus:"LT PT OnPrem Tables"/DocumentService_InsertModifyDelete, `Folder must have a value in
    /// Document Service: Service ID=LTPT. It cannot be zero or empty.`). What it does with a Folder is not pinned: refused.
    pub(crate) fn document_service_insert(&self, t: &TableDef, rec: &crate::records::Rec) -> Result<(), Signal> {
        if self.engine.program.objects[t.object as usize].id != Some(2_000_000_114) || rec.borrow().temporary {
            return Ok(());
        }
        let Some(pos) = t.fields.iter().position(|f| f.id == 13) else {
            return unsupported("Document Service has no Folder field");
        };
        let row = rec.borrow().fields.clone();
        if !is_blank(&row[pos])? {
            return unsupported(
                "Insert(true) of a Document Service with a Folder: what the platform's trigger does is not pinned",
            );
        }
        let (caption, table, key) = (self.field_caption(t, pos), self.caption(t), self.key_text(t, &row)?);
        Err(empty_field_error(&caption, &table, &key))
    }

    fn key_text(&self, t: &TableDef, fields: &[Value]) -> Result<String, Signal> {
        let mut parts = Vec::new();
        for &i in &t.keys[0] {
            parts.push(format!(
                "{}={}",
                self.field_caption(t, i),
                self.message_value(&fields[i])?
            ));
        }
        Ok(parts.join(", "))
    }

    /// Where the record's marks hold the primary key `pk`. A mark whose key does not compare with it refuses (al-runner
    /// issue 7644).
    fn mark_index(rec: &Rec, pk: &[Value]) -> Result<Option<usize>, Signal> {
        for (i, m) in rec.borrow().marks.iter().enumerate() {
            if ops::compare_keys(m, pk)? {
                return Ok(Some(i));
            }
        }
        Ok(None)
    }

    /// `ReadIsolation` and `SecurityFiltering`, read (no argument) or set (an option member).
    fn isolation_or_security_filtering(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &[Value],
    ) -> Result<Value, Signal> {
        let (enum_name, is_iso) = if method == RecordOp::ReadIsolation {
            ("IsolationLevel", true)
        } else {
            ("SecurityFilter", false)
        };
        let members = al_builtins::sysenum::option_members(enum_name).expect("known");
        match args.first() {
            None => {
                let r = rec.borrow();
                let i = if is_iso {
                    r.read_isolation
                } else {
                    r.security_filtering_read()?
                };
                Ok(Value::Option(i, members.into()))
            }
            Some(Value::Option(i, _)) => {
                let mut r = rec.borrow_mut();
                if is_iso {
                    let before = r.read_isolation;
                    r.read_isolation = *i;
                    // The ASSIGNMENT of UpdLock or RepeatableRead on a database table opens the write transaction, the
                    // read under it does not (corpus:"Test Codeunit Run Write Tx"/RN_ReadIsolation_WriteTransactionState `updlock_set`,
                    // corpus:"Test Codeunit Run Write Tx"/RN_GuardedRun_AfterUpdLockRead, corpus:"Test Codeunit Run Write Tx"/RN_GuardedRun_AfterUpdLockSetWithoutRead; corpus PR 896 corpus:"LT NP4 Misc Tests" Y9_UpdLock_SetAfterCommit_FirstRead,
                    // Y9_RepeatableRead_SetAfterCommit_FirstRead `before=Yes`). Assigning the level the record already
                    // has opens none (Y9_ReadIsolation_ValueAcrossCommit `after setting again UpdLock|tx=No`); another
                    // level does, also on a fresh record (Y9_ReadIsolation_SetAgainAfterCommit `different level`,
                    // `same level other record`); ReadCommitted does not (`read committed`). RepeatableRead assigned
                    // again is pinned only before a Commit; either on a temporary table is not pinned.
                    match (*i, r.temporary) {
                        (ISOLATION_UPDLOCK | ISOLATION_REPEATABLE_READ, false) if before == *i => {
                            if *i == ISOLATION_REPEATABLE_READ
                                && !self.tx.open.locks.lock_tx
                                && self.tx.open.locks.lock_unpinned.is_none()
                            {
                                self.tx.open.locks.lock_unpinned = Some(crate::state::UnpinnedLock::Other(
                                    crate::records::REPEATABLE_READ_ASSIGNED_AGAIN,
                                ));
                            }
                        }
                        (ISOLATION_UPDLOCK | ISOLATION_REPEATABLE_READ, false) => {
                            self.tx.open.locks.lock_tx = true;
                            self.tx.open.locks.isolation_lock = true;
                            let key = (r.table, r.company.clone());
                            self.tx.open.locks.note_isolation_lock(key.0, key.1);
                        }
                        (ISOLATION_REPEATABLE_READ | ISOLATION_UPDLOCK, true) => {
                            self.tx.open.locks.lock_unpinned = Some(crate::state::UnpinnedLock::Other(
                                "a locking ReadIsolation on a temporary table",
                            ))
                        }
                        _ => {}
                    }
                } else {
                    r.security_filtering = *i;
                    r.security_filtering_unpinned = false;
                }
                Ok(Value::Null)
            }
            Some(other) => unsupported(format!("{method}({})", other.describe())),
        }
    }

    pub(crate) fn record_meta_op(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        t: &TableDef,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        self.meta_op_checks(method, rec, t, args)?;
        match method {
            RecordOp::AddLink
            | RecordOp::DeleteLink
            | RecordOp::DeleteLinks
            | RecordOp::HasLinks
            | RecordOp::CopyLinks => self.record_links(method, rec, t, args),
            RecordOp::TableName => Ok(Value::Text(t.name.clone().into())),
            RecordOp::TableCaption => self.caption_checked(t).map(|c| Value::Text(c.into())),
            RecordOp::FieldName => Ok(Value::Text(t.fields[arg_pos(args, 0)?].name.clone().into())),
            RecordOp::FieldCaption => self
                .field_caption_checked(t, arg_pos(args, 0)?, Some(rec))
                .map(|s| Value::Text(s.into())),
            RecordOp::FieldNo => Ok(Value::Integer(crate::refs::al_field_no(t.fields[arg_pos(args, 0)?].id))),
            // True for an enabled field (corpus:"Test Record Triggers"/Record_FieldActive_EnabledField_ReturnsTrue). What a field
            // with `Enabled = false` answers is not pinned: refused (docs/probes-needed.md).
            RecordOp::FieldActive => {
                let pos = arg_pos(args, 0)?;
                // False for `Enabled = false`, true for the rest, a Pending obsolete field included
                // (record/TestRowVersionFieldNumberFieldActiveContracts.al:110-119).
                Ok(Value::Boolean(self.field_enabled(t, pos)))
            }
            RecordOp::RecordId => self.record_id(rec, t),
            RecordOp::IsTemporary => Ok(Value::Boolean(rec.borrow().temporary)),
            RecordOp::IsDirty => self.record_is_dirty(rec),
            // Without an argument, whether the current row is marked; with one, marks or unmarks it.
            // What the call returns then (the previous state?) is not pinned, so a used result is refused.
            RecordOp::Mark => {
                let pk = t.primary_key(&rec.borrow().fields);
                let at = Self::mark_index(rec, &pk)?;
                match args.first() {
                    None => Ok(Value::Boolean(at.is_some())),
                    // Mark(SetMark) returns the new state
                    // (corpus:"Probe Record View Copy Mark"/Mark_ReturnsTheNewState, Mark_ReturnsTheNewState).
                    Some(v) => {
                        let want = ops::truthy(v)?;
                        let mut r = rec.borrow_mut();
                        match (want, at) {
                            (true, None) => r.marks.push(pk),
                            (false, Some(i)) => {
                                r.marks.remove(i);
                            }
                            _ => {}
                        }
                        Ok(Value::Boolean(want))
                    }
                }
            }
            RecordOp::MarkedOnly => match args.first() {
                None => Ok(Value::Boolean(rec.borrow().marked_only)),
                Some(v) => {
                    let mut r = rec.borrow_mut();
                    r.marked_only = ops::truthy(v)?;
                    r.position = None;
                    Ok(Value::Null)
                }
            },
            RecordOp::ClearMarks => {
                rec.borrow_mut().marks.clear();
                Ok(Value::Null)
            }
            // The bounds of a range filter on the field, whatever filter group it sits in (corpus record/filters/
            // corpus:"LT P168 GetRange Groups": P168_GetRange_FilterOnlyInGroup2, P168_GetRange_FilterInGroup0ReadFromGroup2). The filters of
            // several groups on the field intersect; an empty intersection and a field with no filter raise the errors that file pins.
            RecordOp::GetRangeMin | RecordOp::GetRangeMax => {
                use al_builtins::filter::FilterExpr as F;
                let pos = arg_pos(args, 0)?;
                let found: Vec<al_builtins::filter::FieldFilter> = rec
                    .borrow()
                    .filters
                    .iter()
                    .filter(|f| f.field == pos)
                    .cloned()
                    .collect();
                let t_cap = self.caption(t);
                let f_cap = self.field_caption(t, pos);
                if found.is_empty() {
                    return Err(Signal::Error(Box::new(AlError {
                        message: format!("Specify a filter for the {f_cap} field in the {t_cap} table."),
                        code: "DB:NoFilter".into(),
                        call_stack: String::new(),
                        ..Default::default()
                    })));
                }
                // One filter that is not a closed range (corpus:"LT P68 Range MinMax": RangeFilters_* and
                // NonRangeFilters_Text_Date; FieldRef: corpus:"LT RfT Field Filters"/GetRangeMinMax). A filter of
                // several ranges (`<>`, `|`) raises the one-range error; `>` and `>=` have no upper bound, `<` and `<=` no lower
                // bound, a wildcard neither. The bound of `>2` is 2 itself.
                if let [only] = found.as_slice() {
                    let want_max = method == RecordOp::GetRangeMax;
                    let text = || -> Result<String, Signal> {
                        let table = self.table(rec)?;
                        self.enum_ml_filter_check(&table, only)?;
                        self.filter_text(&self.with_option_captions(&table, pos, &only.expr))
                    };
                    let no_bound = |side: &str| -> Result<Value, Signal> {
                        Err(Signal::Error(Box::new(AlError {
                            message: format!(
                                "The filter \"{}\" on the {f_cap} field in the {t_cap} table has no {side} bound.",
                                text()?
                            ),
                            code: "DB:Ok".into(),
                            call_stack: String::new(),
                            ..Default::default()
                        })))
                    };
                    match &only.expr {
                        F::Gt(v) | F::Ge(v) if !want_max => return Ok(v.clone()),
                        F::Gt(_) | F::Ge(_) => return no_bound("upper"),
                        F::Lt(v) | F::Le(v) if want_max => return Ok(v.clone()),
                        F::Lt(_) | F::Le(_) => return no_bound("lower"),
                        F::Like(..) => return no_bound(if want_max { "upper" } else { "lower" }),
                        // An open range `..b` or `a..` (corpus:"LT RMM Range MinMax Types"/GetRange_Int_Record_Open
                        // Integer, corpus:"LT RMM Range MinMax Types"/GetRange_Code_Record_Open, corpus:"LT RMM Range MinMax Types"/GetRange_Code_FieldRef_Open Code, corpus:"LT RMM Range MinMax Types"/GetRange_Date_Record_Open, corpus:"LT RMM Range MinMax Types"/GetRange_Date_FieldRef_Open Date, corpus:"LT RMM Range MinMax Types"/GetRange_Opt_Record_Open, corpus:"LT RMM Range MinMax Types"/GetRange_Opt_FieldRef_Open Option, corpus:"LT RMM Range MinMax Types"/GetRange_Enum_Record_Open, corpus:"LT RMM Range MinMax Types"/GetRange_Enum_FieldRef_Open Enum): the missing side
                        // raises the no-bound error, the other side answers.
                        F::Range(None, _) if !want_max => return no_bound("lower"),
                        F::Range(_, None) if want_max => return no_bound("upper"),
                        F::Ne(_) | F::Or(_) => {
                            return Err(Signal::Error(Box::new(AlError {
                                message: format!(
                                    "The filter expression \"{}\" applied to the field {f_cap} in the {t_cap} table results in more than one range.",
                                    text()?
                                ),
                                code: "DB:NotIntervalFilter".into(),
                                call_stack: String::new(),
                                ..Default::default()
                            })));
                        }
                        _ => {}
                    }
                }
                // The bounds of every filter, as (low, high); a filter that is not a single range is not modelled.
                let mut lo: Option<Value> = None;
                let mut hi: Option<Value> = None;
                for f in &found {
                    let (a, b) = match &f.expr {
                        F::Eq(v) => (Some(v.clone()), Some(v.clone())),
                        F::Range(a, b) => (a.clone(), b.clone()),
                        _ => return unsupported(format!("{method} of a filter that is not a single range")),
                    };
                    if let Some(a) = a {
                        if lo.as_ref().is_none_or(|l| ops::compare(&a, l).is_ok_and(|o| o.is_gt())) {
                            lo = Some(a);
                        }
                    }
                    if let Some(b) = b {
                        if hi.as_ref().is_none_or(|h| ops::compare(&b, h).is_ok_and(|o| o.is_lt())) {
                            hi = Some(b);
                        }
                    }
                }
                // One reversed range gives its bounds as written (corpus:"LT P68 Range MinMax": RangeFilters_Integer,
                // `4..2`); only the filters of several groups can be empty together.
                if let (true, Some(l), Some(h)) = (found.len() > 1, &lo, &hi) {
                    if ops::compare(l, h).is_ok_and(|o| o.is_gt()) {
                        return Err(Signal::Error(Box::new(AlError {
                            message: format!(
                                "The filter expression \"<><>\" applied to the field {f_cap} in the {t_cap} table results in empty set."
                            ),
                            code: "DB:NotIntervalFilter".into(),
                            call_stack: String::new(),
                            ..Default::default()
                        })));
                    }
                }
                match (method, lo, hi) {
                    (RecordOp::GetRangeMin, Some(l), _) => Ok(l),
                    (RecordOp::GetRangeMax, _, Some(h)) => Ok(h),
                    _ => unsupported(format!("{method} of a filter that is not a single range")),
                }
            }
            RecordOp::Relation => {
                let pos = arg_pos(args, 0)?;
                self.record_relation(rec, t, pos).map(Value::Integer)
            }
            // Locking and permissions are not observable in one session: only the answers the corpus pins.
            RecordOp::LockTable => {
                let temporary = rec.borrow().temporary;
                self.lock_table_wait_check(t, temporary, args, crate::lock_table_wait::LockVia::Record)?;
                // LockTable sets ReadIsolation back to Default (corpus:"LT CV Read Isolation Tests"/GetterAfterRecordOperations).
                rec.borrow_mut().read_isolation = 0;
                // On a database table it starts the write transaction, on a temporary one not
                // (corpus:"Test Codeunit Run Write Tx"/RN_LockTable_WriteTransactionState, corpus:"Test Codeunit Run Write Tx"/RN_LockTable_Temporary_WriteTransactionState RN_LockTable_WriteTransactionState, _Temporary_).
                if !rec.borrow().temporary {
                    self.tx.open.locks.lock_tx = true;
                    let table = rec.borrow().table;
                    self.tx.open.locked_tables.push(table);
                    self.note_table_locked(rec, table);
                    self.note_row_lock_table(table);
                }
                Ok(Value::Null)
            }
            RecordOp::Consistent => {
                let consistent = match args.first() {
                    Some(Value::Boolean(b)) => *b,
                    _ => return unsupported("Consistent without a Boolean argument"),
                };
                self.set_consistent(rec, consistent)?;
                Ok(Value::Null)
            }
            RecordOp::ReadConsistency => Ok(Value::Boolean(false)),
            RecordOp::RecordLevelLocking => Ok(Value::Boolean(true)),
            RecordOp::ReadPermission | RecordOp::WritePermission => self.permission_answer(rec, method),
            RecordOp::CountApprox => self.count_approx(rec),
            RecordOp::CurrentCompany => Ok(Value::Text(self.current_company_of(rec).into())),
            RecordOp::ReadIsolation | RecordOp::SecurityFiltering => {
                self.isolation_or_security_filtering(method, rec, args)
            }
            RecordOp::GetPosition => {
                let use_names = match args.first() {
                    Some(v) => ops::truthy(v)?,
                    None => true,
                };
                self.get_position(rec, t, use_names).map(|s| Value::Text(s.into()))
            }
            RecordOp::SetPosition => {
                let text = al_builtins::native::text_of(args.first().unwrap_or(&Value::Null)).unwrap_or_default();
                self.set_position(rec, t, &text).map(|()| Value::Null)
            }
            RecordOp::TransferFields => self.transfer_fields(rec, t, args),
            RecordOp::GetBySystemId => self.get_by_system_id(rec, t, args, RecordCaller::Record),
            RecordOp::ModifyAll => self.modify_all(rec, t, args),
            // Doc (Record.Ascending): with an argument sets the sort direction of the current key,
            // without one reads it (corpus:"Test Record Sort"/Record_Ascending_Default_IsAscending, corpus:"ALT Copy Onto Temporary Tests").
            RecordOp::Ascending => {
                // After a per-field SetAscending(Field, false) the record reads as descending (corpus:"PA RecordRef Contracts":
                // GetTable_CopiesBufferFiltersKeyDirection, `rr_ascending` No).
                match args.first() {
                    None => Ok(Value::Boolean({
                        // Primary key fields after the key do not count (RecordSortAscendingViews.al:P161_SetAscending_Single_
                        // AscendingMethodAndTies `back.asc`).
                        let r = rec.borrow();
                        let key_bits = (1u32 << t.keys[r.key].len().min(31)) - 1;
                        r.ascending && r.field_descending & key_bits == 0
                    })),
                    Some(v) => {
                        let mut r = rec.borrow_mut();
                        r.ascending = ops::truthy(v)?;
                        r.field_descending = 0;
                        Ok(Value::Null)
                    }
                }
            }
            // The direction of one field of the current sorting: the key's fields, then the primary key's. A field outside
            // it raises `Cannot call <method> on field <field> because it is not part of the current sorting.` (code DB:Ok;
            // corpus:"LT P68 Ascending"/Field_Not_In_Key, Composite_Key_Default). Each field of a
            // composite key has a direction of its own, the rest of the sorting stays ascending (corpus:"LT P68 Ascending":
            // Composite_Key_First_Descending, _Second_Descending, _Both_Descending; record/W4SortKeys.al:
            // SetAscending_TwoFieldKey_OneFieldAtATime). Single field: corpus:"Test Record Sort"/Record_SetAscending_SetFalse_DescendingOrder (SetAscending(Amount, false)
            // makes FindFirst return the largest), corpus:"Test Record Sort"/Record_Ascending_DescendingOrder_FindFirstReturnsLast, corpus:"Test Record Sort"/Record_GetAscending_AscendingField_ReturnsTrue, corpus:"Test Record Sort"/Record_GetAscending_DescendingField_ReturnsFalse (GetAscending).
            // The companies are the session company and the rows of the Company table; a record in
            // another company reads and writes that company's rows (record/TestRecordChangeCompanyRows.al).
            RecordOp::ChangeCompany => self.change_company(rec, args),
            RecordOp::SetAscending | RecordOp::GetAscending => {
                let pos = arg_pos(args, 0)?;
                let key = rec.borrow().key;
                let Some(bit) = t.keys[key].iter().chain(&t.keys[0]).position(|&p| p == pos) else {
                    let name = if method == RecordOp::GetAscending {
                        "GetAscending"
                    } else {
                        "SetAscending"
                    };
                    // The field's name, not its caption (corpus:"LT SA Edges":
                    // SetAscending_FieldOutsideTheKey_ErrorText, `Qty` for the field captioned 'LT Quantity').
                    return Err(crate::transactions::al_error_code(
                        &format!(
                            "Cannot call {name} on field {} because it is not part of the current sorting.",
                            t.fields[pos].name
                        ),
                        "DB:Ok",
                    ));
                };
                // A primary key field that only follows the current key can be read but not set
                // (corpus:"LT SA Edges"/SetAscending_PrimaryKeyFieldFollowingTheKey; record/keys-sorting/
                // corpus:"LT AD SetAscending Ties"/Ties_AscendingFalseThenSetAscending, corpus:"LT AD SetAscending Ties"/Ties_ExplicitPrimaryKeyInKey). Asking it for the direction it already runs in after a per-field
                // SetAscending(KeyField, false) is accepted and changes nothing (corpus:"LT AD SetAscending Ties"/Ties_AscendingFalseThenSetAscending#'grp_desc_id_asc' `grp_desc_id_asc`).
                // The other requests for the direction it already has are not pinned.
                if method == RecordOp::SetAscending && bit >= t.keys[key].len() {
                    let wanted = match args.get(1) {
                        Some(v) => ops::truthy(v)?,
                        None => return unsupported("SetAscending without a direction"),
                    };
                    let (ascending, descending) = {
                        let r = rec.borrow();
                        (r.ascending, r.field_descending)
                    };
                    if ascending && descending != 0 && wanted {
                        return Ok(Value::Null);
                    }
                    if !((ascending && descending == 0 && !wanted) || (!ascending && wanted)) {
                        return unsupported(format!(
                            "SetAscending({}, {wanted}) on a primary key field that follows the key: the outcome is not pinned",
                            t.fields[pos].name
                        ));
                    }
                    return Err(crate::transactions::al_error_code(
                        &format!(
                            "The specified sorting could not be set on field '{}' with the key consisting of '{}'.",
                            t.fields[pos].name,
                            t.keys[key]
                                .iter()
                                .map(|&p| t.fields[p].name.as_str())
                                .collect::<Vec<_>>()
                                .join(",")
                        ),
                        "InvalidSortingFields",
                    ));
                }
                if bit >= 32 {
                    return unsupported(format!("{method} on the {bit}th field of a sorting"));
                }
                if method == RecordOp::GetAscending {
                    let r = rec.borrow();
                    return Ok(Value::Boolean(r.ascending && r.field_descending & (1 << bit) == 0));
                }
                let ascending = match args.get(1) {
                    Some(v) => ops::truthy(v)?,
                    None => return unsupported("SetAscending without a direction"),
                };
                // The direction holds for this record until a page hands its view back and forth
                // (corpus:"SPR Tests"/Action_SetAscending_ReadInTheSameTrigger_IsDescending
                // against ..._ReadByALaterAction); `Ascending` keeps its own, view-borne flag.
                let mut r = rec.borrow_mut();
                if !r.ascending {
                    // After Ascending(false) every field of the key reads as descending, and the one field changes
                    // (corpus:"LT SA Edges"/SetAscending_AfterAscendingFalse, `then_grp_true_view`). The primary key
                    // fields that follow the key run descending too, so rows with equal key values stay in descending
                    // order (corpus:"LT P161 Sort Views"/P161_SetAscending_Single_AscendingMethodAndTies
                    // `back.walk`).
                    r.ascending = true;
                    let fields = t.keys[key].len() + t.keys[0].iter().filter(|p| !t.keys[key].contains(p)).count();
                    r.field_descending = if fields >= 32 { u32::MAX } else { (1u32 << fields) - 1 };
                }
                if ascending {
                    r.field_descending &= !(1 << bit);
                } else {
                    r.field_descending |= 1 << bit;
                }
                Ok(Value::Null)
            }
            // The key's field names (corpus:"ALT Copy Onto Temporary Tests"/CopyOntoTemporary_CarriesFiltersKeyAndDirection_AndKeepsItsOwnRows `'No.'`,
            // corpus:"Test BC Metadata Contracts"/Record_GetPosition_SetPosition_CrossVariable contains the names).
            RecordOp::CurrentKey => {
                let key = rec.borrow().key;
                Ok(Value::Text(
                    t.keys[key]
                        .iter()
                        // The hidden key on SystemId (recordref-fieldref/recordref/TestRecordRefKeyIndexSetRecFilterContracts.al:101); a field with
                        // a Caption shows it (records/lt-record-meta/RcBMeta*.al:CurrentKey_Default_And_Set `Identifier`).
                        .map(|&p| {
                            if t.fields[p].id == 2_000_000_000 {
                                "System ID".to_string()
                            } else {
                                self.field_caption(t, p)
                            }
                        })
                        .collect::<Vec<_>>()
                        .join(",")
                        .into(),
                ))
            }
            RecordOp::HasFilter => Ok(Value::Boolean(Self::has_filter(rec))),
            RecordOp::GetFilters => self.get_filters(rec, t, true).map(|s| Value::Text(s.into())),
            RecordOp::GetFilter => self
                .field_filter_text(rec, arg_pos(args, 0)?)
                .map(|s| Value::Text(s.into())),
            RecordOp::GetView => {
                let use_names = match args.first() {
                    Some(v) => ops::truthy(v)?,
                    None => true,
                };
                self.get_view(rec, t, use_names).map(|s| Value::Text(s.into()))
            }
            RecordOp::SetView => {
                let view = al_builtins::native::text_of(args.first().unwrap_or(&Value::Null)).unwrap_or_default();
                self.record_set_view(rec, t, &view).map(|()| Value::Null)
            }
            // Returns the group it sets, or the current one without an argument (corpus
            // record/TestRecordRuntimeTextsAndViews.al:Record_FilterGroup_ReturnsTheGroupJustSet_...).
            RecordOp::FilterGroup => Self::filter_group(rec, args),
            // Doc (Record.SetRecFilter): filters the primary key fields to the current values; the
            // filters on other fields stay (corpus:"Probe Record View Copy Mark"/SetRecFilter_KeepsFiltersOnOtherFields_AndFiltersOnThePrimaryKey,
            // SetRecFilter_KeepsFiltersOnOtherFields_AndFiltersOnThePrimaryKey).
            // With another current key it also filters that key's fields, after the primary key's
            // (corpus:"W4 RecRef Sort Tests"/RecordRef_SetRecFilter_AndRecordSetRecFilter: current key Txt gives
            // `Id: 3, Txt: b`, on a Record and on a RecordRef, BC 27.5 and 29.0).
            RecordOp::SetRecFilter => {
                let group = rec.borrow().filter_group;
                let mut pk: Vec<usize> = t.keys[0].clone();
                let current = rec.borrow().key;
                if let Some(k) = t.keys.get(current) {
                    for &p in k {
                        if !pk.contains(&p) {
                            pk.push(p);
                        }
                    }
                }
                let pk = &pk;
                let mut r = rec.borrow_mut();
                r.filters.retain(|f| !(pk.contains(&f.field) && f.group == group));
                for &p in pk {
                    let v = r.fields[p].clone();
                    r.filters.push(al_builtins::filter::FieldFilter {
                        typed_equal_ends: false,
                        lang: al_builtins::filter::filter_language(),
                        field: p,
                        expr: al_builtins::filter::FilterExpr::Range(Some(v.clone()), Some(v)),
                        group,
                    });
                }
                Ok(Value::Null)
            }
            // `CopyFilter(FromField, Target.ToField)` (the lowerer passes the target record and the
            // position): the filter of the source field arrives on the target field and replaces
            // what that field had; a source field without a filter clears the target's
            // (corpus:"Test Record Filter"/Record_CopyFilter_CopiesFilterToAnotherField, corpus:"Test Filter Advanced Contracts"/CopyFilter_FromUnfilteredField_IsNoOp). Both
            // fields have to be of one type, and only the group 0 filters are copied: how a filter
            // group or a conversion between types behaves is not pinned.
            RecordOp::CopyFilter => {
                let [Value::Integer(from), Value::Record(dst), Value::Integer(to)] = args else {
                    return unsupported(format!("CopyFilter with {}", args.describe()));
                };
                let (from, to) = (*from as usize, *to as usize);
                let dt = self.table(dst)?;
                // A Code field's filter cannot go to a Text field: the constant must be compatible with the
                // target field (corpus:"Probe Type Forms"/CopyFilter_InsideFilterGroupTwo_AndAcrossFieldTypes, BC 27.5). The other combinations of
                // different types are not pinned.
                if t.fields[from].ty != dt.fields[to].ty {
                    if matches!(
                        (&t.fields[from].ty, &dt.fields[to].ty),
                        (RtType::Code(_), RtType::Text(_))
                    ) {
                        return Err(error(
                            format!(
                                "The type of the constant must be compatible with that of the {to_name} field, and the length of the constant must not exceed the length of the field.\\\\Type: Text <-- Code\\Field: {to_name} <-- {from_name}\\Table: {table}",
                                to_name = dt.fields[to].name,
                                from_name = t.fields[from].name,
                                table = dt.name,
                            ),
                            "NCLCSRTS:TableEqualValue",
                        ));
                    }
                    return unsupported("CopyFilter between fields of different types (not pinned)");
                }
                // The filters of the source's current group go to the target's current group; a field the source
                // does not filter in that group clears the target's (same file, :386-393).
                let (to_group, copied): (i32, Vec<_>) = {
                    let r = rec.borrow();
                    let g = r.filter_group;
                    (
                        dst.borrow().filter_group,
                        r.filters
                            .iter()
                            .filter(|f| f.field == from && f.group == g)
                            .cloned()
                            .collect(),
                    )
                };
                Self::put_copied_filters(dst, to, to_group, copied);
                self.note_filters_copied_in(dst);
                Ok(Value::Null)
            }
            RecordOp::CopyFilters => Self::copy_filters(rec, args),
            RecordOp::Copy => self.record_copy(rec, args, true),
            RecordOp::TestField | RecordOp::FieldError => self.test_field_or_field_error(method, rec, t, args),
            other => unsupported(format!("Record.{other}")),
        }
    }

    /// The checks every record meta method makes first (`record_meta_op`, `record_ref_copy`).
    fn meta_op_checks(&mut self, method: RecordOp, rec: &Rec, t: &TableDef, args: &[Value]) -> Result<(), Signal> {
        self.connection_check(rec)?;
        self.crm_method_check(t, rec, method, args)
    }

    /// `RecordRef.Copy(From [, ShareTable])` (refs.rs): `Record.Copy`, its target not noted.
    pub(crate) fn record_ref_copy(&mut self, rec: &Rec, t: &TableDef, args: &[Value]) -> Result<Value, Signal> {
        self.meta_op_checks(RecordOp::Copy, rec, t, args)?;
        self.record_copy(rec, args, false)
    }

    /// `Record.Copy(Source [, ShareTable])`. Doc (Record.Copy) and corpus:"ALT Copy Onto Temporary Tests"/SeedTableAndBuffer, corpus:"ALT Copy Onto Temporary Tests"/CopyOntoTemporary_CarriesFiltersKeyAndDirection_AndKeepsItsOwnRows, corpus:"ALT Copy Onto Temporary Tests"/CopyOntoTemporary_WithoutTheCopy_TheBufferIsUnfilteredAndAscending: the
    /// buffer, filters, key and direction come over; a temporary target keeps its own rows and stays temporary.
    /// `by_record` notes a shared target for ClearAll (`TempId::note_copy_target`): its cells measure `Record.Copy(x, true)`
    /// only (ClearSharedCodeunitTempArrayShare.al:39), so a `RecordRef.Copy` target (`record_ref_copy`) counts as another
    /// sharer.
    fn record_copy(&self, rec: &Rec, args: &[Value], by_record: bool) -> Result<Value, Signal> {
        let Some(Value::Record(src)) = args.first() else {
            return unsupported(format!("Copy from {}", args.first().describe()));
        };
        let share = match args.get(1) {
            Some(v) => ops::truthy(v)?,
            None => false,
        };
        if Rc::ptr_eq(src, rec) {
            return Ok(Value::Null);
        }
        if crate::records::media_key_marked(src) {
            return unsupported(format!("Copy of a record {}", crate::records::MEDIA_KEY));
        }
        let (s, holder) = {
            let src = src.borrow();
            (src.clone(), self.holder(&src))
        };
        // Copy takes the fields, filters and key but does not move the target to the source's company
        // (corpus:"Probe Chg Company Arm"/ChangeCompany_KeepsFiltersKeyAndMarks_AndCopyDoesNotMoveTheTarget).
        let mut d = rec.borrow_mut();
        // shareTable needs both records temporary; a plain Copy of a temporary record onto
        // a normal one copies values and filters only
        // (corpus:"Probe Record View Copy Mark"/Copy_ShareTable_RequiresBothRecordsToBeTemporary, Copy_ShareTable_RequiresBothRecordsToBeTemporary).
        if share && !(s.temporary && d.temporary) {
            return Err(error(
                "The COPY function can only be used with the shareTable argument set to true if both records are temporary.".into(),
                "Argument",
            ));
        }
        // The row version the buffer got comes over with the fields, and where it came from (record/crud/
        // corpus:"LT Y76 Stale Buffers" Y76_Part1_Copy_TransferFromRecord, `copy/*`).
        (d.fields, d.row_origin) = (s.fields, s.row_origin);
        // And the version's entry (corpus PR 1523, record/crud/TestRecordFailedInsertMovedKey.al:1078 S3).
        d.version_entry = s.version_entry.carried(al_builtins::value::VersionVia::Copied);
        d.copied_in = true;
        // The Blobs move as `BlobMove::RecordCopy` says.
        let table = d.table as usize;
        let how = BlobMove::RecordCopy {
            source_temporary: s.temporary,
            target_temporary: d.temporary,
        };
        self.move_blobs(table, &mut d.fields, None, how, holder)?;
        d.filters = s.filters;
        // The page's view mark comes over with Record.Copy (`R.Copy(PageRec)`, corpus PR 1622 ConsistentGuardedRunPageConst.al
        // :945-:1020), not with RecordRef.Copy; `s` is a clone, which never carries it (`PageViewMark`).
        d.page_view = match by_record {
            true => crate::consistent_marks::page_view_copied(&src.borrow().page_view, rec, &d.page_view),
            false => Default::default(),
        };
        // The target keeps its company (above); whether it takes a ChangeCompany call of the source along is not measured, so
        // the mark comes over and the shapes that read it stay refused.
        d.change_company_called |= s.change_company_called;
        d.filter_group = s.filter_group;
        d.key = s.key;
        d.adhoc = s.adhoc;
        d.ascending = s.ascending;
        d.field_descending = s.field_descending;
        d.position = s.position;
        // ReadIsolation comes over with Copy (corpus:"LT CV Read Isolation Tests"/GetterAfterRecordOperations); SecurityFiltering stays the
        // target's (corpus:"LT AC Attributes"/PX_Attr_SecurityFiltering_ClearAndAssign).
        d.read_isolation = s.read_isolation;
        // The marks come over with Copy, not with an assignment (record/crud/RcAMisc.al:
        // Mark_Separate_Variables_Do_Not_Share `copied`).
        d.marks = s.marks;
        d.marked_only = s.marked_only;
        // The SetAutoCalcFields set comes over (corpus:"LT RcB FlowFields"/SetAutoCalcFields_AfterInsertRead
        // `copy keeps autocalc`).
        d.auto_calc = s.auto_calc;
        // So does the by-value copy's lack of its caller's set (record/filters/ByValueAutoCalcFields.al
        // `ByValueAutoCalc_Codeunit_CopyOfCopy`), which marks a read of the target.
        d.auto_calc_dropped = s.auto_calc_dropped;
        d.failed_insert_id = s.failed_insert_id;
        // SetLoadFields comes over with Copy (corpus:"LT RcA LoadFields"/SetLoadFields_Copy_And_Assignment).
        d.load.list = s.load.list;
        d.load.buffer = s.load.buffer;
        d.load.partial = s.load.partial;
        if share && s.temporary {
            d.temp_id = s.temp_id.clone();
            if let Some(id) = d.temp_id.as_ref().filter(|_| by_record) {
                id.note_copy_target(rec, src);
            }
        }
        Ok(Value::Null)
    }

    /// `TestField(Field [, Value])`. The "must have a value" text is pinned by the corpus
    /// (record/TestRecordTestFieldLookupPageId_Tests.al:54-72); the mismatch text is corpus:"Assert"'s
    /// documented "new format" (docs/probes-needed.md).
    /// A value as TestField shows it: an Option or Enum member by its caption (a member without one by
    /// its name), anything else as in any error message.
    fn member_caption(&self, t: &TableDef, pos: usize, v: &Value) -> Result<String, Signal> {
        let ordinal = match v {
            Value::Option(o, _) | Value::Enum(_, o) => *o,
            other => return self.message_value(other),
        };
        match self.members_of_field(t, pos)? {
            Some((_, members)) => Ok(members
                .iter()
                .find(|(o, _, _)| *o == ordinal)
                .map_or_else(|| ordinal.to_string(), |(_, _, caption)| caption.clone())),
            None => self.message_value(v),
        }
    }

    /// `TestField` or `FieldError` (`method`): both read the field's value, which on the no-field RelationFieldNo 0 of the
    /// Field table is not measured (`relation_field_no_readers`).
    fn test_field_or_field_error(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        t: &TableDef,
        args: &[Value],
    ) -> Result<Value, Signal> {
        use crate::platform::relation_field_no_readers::Reader;
        self.relation_field_no_row_read(rec, Some(arg_pos(args, 0)?), Reader::TestFieldOrFieldError)?;
        if method == RecordOp::TestField {
            self.test_field(rec, t, args)
        } else {
            self.field_error(rec, t, args)
        }
    }

    pub(crate) fn test_field(&mut self, rec: &Rec, t: &TableDef, args: &[Value]) -> Result<Value, Signal> {
        // `TestField(Field [, Value], ErrorInfo)`: a check that holds raises nothing and leaves the ErrorInfo as it
        // was. A failing one raises the same text and code as the form without an ErrorInfo, whatever Message the
        // ErrorInfo carries; in a collecting scope a collectible ErrorInfo is collected instead (a copy with its own
        // Message, the tested FieldNo and the TableId), and a call that is not collectible keeps FieldNo and TableId
        // 0 on the caller's variable (corpus:"PU TestField Probe", BC 27.5 and 29.0).
        if let Some((info @ Value::Library(kind, _), plain)) = args.split_last()
            && kind.as_str() == "ErrorInfo"
        {
            return match self.test_field(rec, t, plain) {
                Err(Signal::Error(e)) => {
                    if let Some(copy) = al_builtins::errorinfo::copy_of(info) {
                        let pos = arg_pos(plain, 0)?;
                        let collectible = al_builtins::errorinfo::set_origin_of(
                            &copy,
                            crate::object_ids::declared_id(self.engine.program.objects[t.object as usize].id)? as i32,
                            t.fields[pos].id as i32,
                        );
                        // No Message on the ErrorInfo: the collected one says what the uncollected call raises. The
                        // given Message is pinned (corpus:"PU TestField Probe"/TestField_ErrorInfo_InCollectScope), the empty one is not. An Internal one
                        // of a measured shape gets the generic text with a correlation id instead (al-builtins errorinfo).
                        if collectible && self.collect_error_if_collecting() {
                            let internal = al_builtins::errorinfo::is_internal(info)
                                && al_builtins::errorinfo::testfield_collect_internal(self, info, &copy, &e.message);
                            if !internal && al_builtins::errorinfo::message_of(&copy).is_some_and(|m| m.is_empty()) {
                                al_builtins::assumptions::assume(
                                    al_builtins::assumptions::Assumption::TestfieldErrorinfoEmptyMessageCollected,
                                );
                                al_builtins::errorinfo::set_message_of(&copy, &e.message);
                            }
                            // The collected error names the record it was raised on: Gen. Jnl.-Check Line's callers match it
                            // with the line (ErrInfo.RecordId in Error Message Management.CollectErrors).
                            al_builtins::assumptions::assume(
                                al_builtins::assumptions::Assumption::TestfieldErrorinfoCollectedRecordId,
                            );
                            al_builtins::errorinfo::set_record_id_of(&copy, self.record_id(rec, t)?);
                            self.collect_error(&copy);
                            return Ok(Value::Null);
                        }
                    }
                    Err(Signal::Error(e))
                }
                other => other,
            };
        }
        if args.len() > 2 {
            return unsupported("TestField with an ErrorInfo");
        }
        let pos = arg_pos(args, 0)?;
        let (current, row) = {
            let r = rec.borrow();
            (r.fields[pos].clone(), r.fields.clone())
        };
        let caption = self.field_caption(t, pos);
        let table = self.caption(t);
        match args.get(1) {
            None => {
                if is_blank(&current)? {
                    // "<field> must not be <caption of the zero member> in <table>: <key>", code TestField
                    // (corpus:"Probe TestField Option Enum"/TestField_ZeroMember_RaisesMustNotBeTheCaption).
                    if matches!(current, Value::Option(..) | Value::Enum(..)) {
                        let key = self.key_text(t, &row)?;
                        let member = self.member_caption(t, pos, &current)?;
                        // The flag hides the key and keeps the member (errors/last-error/
                        // corpus:"LT TFE TestField Flag"/TestFieldOption_ZeroAndMismatch_ExcludeFlag, corpus:"LT TFE TestField Flag"/TestFieldEnum_ZeroAndMismatch_ExcludeFlag).
                        return Err(error_redacted(
                            format!("{caption} must not be {member} in {table}: {key}"),
                            "TestField",
                            format!("{caption} must not be {member} in {table}: <redacted>"),
                        ));
                    }
                    let key = self.key_text(t, &row)?;
                    // The flag hides the key: corpus:"LT P86 Last Error"/TestField_Exclude, corpus:"LT P70 LastErr Flag Rt"/Flag_TestFieldForms.
                    return Err(empty_field_error(&caption, &table, &key));
                }
            }
            Some(want) => {
                // Text against a text field and a number against a number field are compared as given, without converting to the
                // field's type: a Code field is not upper-cased or trimmed, a Text longer than the field raises no overflow, a Decimal
                // against an Integer field is not an overflow (corpus:"LT P96 Text", corpus:"LT P96 LongText",
                // corpus:"LT P96 Numbers"). The message shows the value as given.
                // A one-character text that came through a Variant is a Char: it is compared as the text it is (corpus:"LT P96 Text"
                // `ref_empty_cd_blank`).
                let want_owned;
                let want = match want {
                    Value::Char(c) if matches!(current, Value::Text(_) | Value::Code(_)) => {
                        want_owned = Value::Text(char::from_u32(u32::from(*c)).unwrap_or(' ').to_string().into());
                        &want_owned
                    }
                    other => other,
                };
                let text_pair = matches!(
                    (&current, want),
                    (Value::Text(_) | Value::Code(_), Value::Text(_) | Value::Code(_))
                );
                let number_pair = matches!(
                    (&current, want),
                    (
                        Value::Integer(_) | Value::BigInteger(_) | Value::Decimal(_),
                        Value::Integer(_) | Value::BigInteger(_) | Value::Decimal(_)
                    )
                );
                // The expected value as the message writes it, for the typed values the corpus pins (record/testfield/):
                // an Enum on an Integer field shows its member (`One`, corpus:"LT TFT Wrong Enum on Int"); a Byte is written as an
                // escaped character from BC 28 (`\u0008`, corpus:"LT TFT FRef Numeric"/P189_FldRef_Byte_Value; a number before);
                // a Guid on a Text field is never equal and is written with braces from BC 28 (corpus:"LT TFT Wrong Guid on Text").
                // Other Byte values and a Guid against another field type are not pinned.
                let from28 = self.has(al_version::Gate::TestFieldTypedValueTexts);
                let mut shown: Option<String> = None;
                let mut never_equal = false;
                let mut byte_unpinned = false;
                let mut text_number_equal = false;
                match (&current, want) {
                    (Value::Integer(_), Value::Enum(id, o)) => {
                        if let Some(why) = self.enum_caption_refusal(*id, Some(*o)) {
                            return unsupported(why);
                        }
                        if let Some(why) = self.enum_ml_unpinned(*id, Some(*o), "a field comparison read") {
                            return unsupported(why);
                        }
                        shown = Some(al_builtins::format::FormatCtx::enum_name(self, *id, *o))
                    }
                    // An Enum against a Text field is never equal and is written as its member (:229-231, Knd_result No, 'Two').
                    (Value::Text(_) | Value::Code(_), Value::Enum(id, o)) => {
                        if let Some(why) = self.enum_caption_refusal(*id, Some(*o)) {
                            return unsupported(why);
                        }
                        if let Some(why) = self.enum_ml_unpinned(*id, Some(*o), "a field comparison read") {
                            return unsupported(why);
                        }
                        shown = Some(al_builtins::format::FormatCtx::enum_name(self, *id, *o));
                        never_equal = true;
                    }
                    (Value::Text(_) | Value::Code(_), Value::Guid(g)) => {
                        let braced = al_builtins::format::format_guid(g);
                        shown = Some(if from28 {
                            braced
                        } else {
                            braced.trim_matches(['{', '}']).to_string()
                        });
                        never_equal = true;
                    }
                    // A Guid field against a different Guid: the wanted value is braced from BC 28 and unbraced before, the current
                    // value is braced on every version (corpus:"LT R RTF B"/Guid_Plain,
                    // corpus:"LT R FRTF B"/Guid_Plain; `#if BC28PLUS`).
                    (Value::Guid(_), Value::Guid(g)) if !from28 => {
                        shown = Some(al_builtins::format::format_guid(g).trim_matches(['{', '}']).to_string());
                    }
                    // Only the pinned values: 6 and 8 as `\u000N` (corpus:"LT R FRTF A"/Byte_Plain,
                    // corpus:"LT TFT FRef Numeric"/P189_FldRef_Byte_Value), 10 as `\n` (record/lt-as-records/
                    // corpus:"LT AS TestField Texts"/Byte10) and 200 as U+02DC small tilde (corpus:"LT AS TestField Texts"/Byte200). An equal value shows nothing, so only a
                    // mismatch of another value is refused (below).
                    (_, Value::Byte(b)) if from28 && matches!(current, Value::Integer(_)) => match *b {
                        6 | 8 => shown = Some(format!("\\u{:04X}", b)),
                        10 => shown = Some("\\n".to_string()),
                        200 => shown = Some("\u{02DC}".to_string()),
                        _ => byte_unpinned = true,
                    },
                    // A number against a Text or Code field is equal when the field's text reads as that number
                    // (corpus:"LT TFT FRef Mismatch"/P189_FldRefMismatch_OnTextField,
                    // P189_FldRefMismatch_OnTextField: Big, Dec and Int 5 against '5' are Yes). The number is not converted to the
                    // field's type (a number into a Text is a type-conversion error). A number that is not equal has no pinned
                    // message, so it is refused below.
                    (Value::Text(_) | Value::Code(_), Value::Integer(_) | Value::BigInteger(_) | Value::Decimal(_)) => {
                        text_number_equal = ops::convert(current.clone(), &RtType::Decimal)
                            .ok()
                            .and_then(|d| ops::compare(&d, want).ok())
                            == Some(Ordering::Equal);
                        if !text_number_equal {
                            return unsupported(
                                "TestField of a number against a Text field that holds another value (message not pinned)",
                            );
                        }
                    }
                    // A Boolean true against a Text field holding '5' is equal (:219, P189_FldRefMismatch_OnTextField Bool_result Yes).
                    // Why is not known (BC does not convert '5' to a Boolean), so only that value is implemented; any other text is
                    // refused.
                    (Value::Text(t) | Value::Code(t), Value::Boolean(b)) => {
                        if !(*b && t.as_ref() == "5") {
                            return unsupported(
                                "TestField of a Boolean against a Text field (only true against '5' is pinned)",
                            );
                        }
                        text_number_equal = true;
                    }
                    (Value::Guid(_), Value::Guid(_)) => {}
                    (_, Value::Guid(_)) => {
                        return unsupported("TestField against a Guid on a field that is not Text (not pinned)");
                    }
                    _ => {}
                }
                let want = if text_pair || number_pair || never_equal || text_number_equal {
                    want.clone()
                } else {
                    ops::convert(want.clone(), &t.fields[pos].ty)?
                };
                let equal = if never_equal {
                    false
                } else if text_number_equal {
                    true
                } else if text_pair {
                    // Exact, case and trailing blanks included; a Code field reads the value as Code does upper-cased
                    // (corpus:"LT P96 Text": `cd_lower` is equal, `cd_trailing_blank` and `txt_case` are not).
                    let (a, b) = (
                        al_builtins::native::text_of(&current),
                        al_builtins::native::text_of(&want),
                    );
                    let code_field = matches!(t.fields[pos].ty, RtType::Code(_));
                    matches!((a, b), (Some(a), Some(b)) if if code_field { a == b.to_uppercase() } else { a == b })
                } else {
                    ops::compare(&current, &want)? == Ordering::Equal
                };
                if !equal {
                    if byte_unpinned {
                        return unsupported("TestField against a Byte whose escaped form is not pinned");
                    }
                    let key = self.key_text(t, &row)?;
                    // corpus:"Probe Record Texts"/Record_TestField_MismatchTexts: the
                    // wanted and the current value are quoted, and two spaces precede "in".
                    // The flag hides the key and both values: corpus:"LT P86 Last Error"/TestField_Exclude, corpus:"LT P70 LastErr Flag Rt"/Flag_TestFieldForms.
                    return Err(error_redacted(
                        format!(
                            "{caption} must be equal to '{}'  in {table}: {key}. Current value is '{}'.",
                            match shown {
                                Some(text) => text,
                                None => self.member_caption(t, pos, &want)?,
                            },
                            self.member_caption(t, pos, &current)?
                        ),
                        "TestField",
                        format!(
                            "{caption} must be equal to '<redacted>'  in {table}: <redacted>. Current value is '<redacted>'."
                        ),
                    ));
                }
            }
        }
        Ok(Value::Null)
    }

    /// `GetPosition`: the primary key fields, whatever the current key is, as `Caption=CONST(value)`
    /// (`Field<n>=0(value)` with `UseNames = false`); corpus:"Probe Record Texts":
    /// RecordId_Format_And_GetPosition, corpus:"LT P92 Position"/GetPosition_NamesAndDefault
    /// (the field's caption, else its name). A value with a parenthesis is written in double quotes; a comma and an
    /// apostrophe stay as they are (:GetPosition_CompositeKey, :GetPosition_SpecialCharactersInKey).
    fn get_position(&self, rec: &Rec, t: &TableDef, use_names: bool) -> Result<String, Signal> {
        let r = rec.borrow();
        let mut parts = Vec::new();
        for &p in &t.keys[0] {
            let mut value = self.message_value(&r.fields[p])?;
            // A double quote is written as it is when the value needs no quotes around it (record/crud/RcAMisc.al:
            // GetPosition_Text_With_Special_Characters `a"b`); inside quotes it is not pinned.
            if value.contains(['(', ')']) {
                if value.contains('"') {
                    return unsupported("a position value with a double quote and a parenthesis");
                }
                value = format!("\"{value}\"");
            }
            if use_names {
                parts.push(format!("{}=CONST({value})", self.field_caption(t, p)));
            } else {
                parts.push(format!("Field{}=0({value})", t.fields[p].id));
            }
        }
        Ok(parts.join(","))
    }

    /// `SetPosition`: puts the key values of a position into the buffer (the row is not read). The text is a list of
    /// `Name=CONST(value)` or `Field<n>=0(value)` items; a value with a parenthesis is in double quotes. A text that
    /// is no such list is an "Invalid expression of type: position" error; a list that is not exactly the primary key
    /// fields in order is "not a valid position specification" (both code DB:Ok); then each value is evaluated into its
    /// field (corpus:"LT P92 Position"/SetPosition_Malformed, corpus:"LT P92 Position"/SetPosition_FromOtherTable).
    fn set_position(&self, rec: &Rec, t: &TableDef, text: &str) -> Result<(), Signal> {
        let db_ok = |message: String| {
            Signal::Error(Box::new(al_builtins::native::AlError {
                message,
                code: "DB:Ok".into(),
                call_stack: String::new(),
                ..Default::default()
            }))
        };
        let invalid = || db_ok(format!("Invalid expression of type: position.\\{text}"));
        let mut items: Vec<(String, String)> = Vec::new();
        let mut rest = text;
        while !rest.is_empty() {
            let (name, after) = rest.split_once('=').ok_or_else(invalid)?;
            let after = after
                .strip_prefix("CONST(")
                .or_else(|| after.strip_prefix("0("))
                .ok_or_else(invalid)?;
            let (value, after) = if let Some(quoted) = after.strip_prefix('"') {
                let (v, tail) = quoted.split_once('"').ok_or_else(invalid)?;
                (v, tail.strip_prefix(')').ok_or_else(invalid)?)
            } else {
                after.split_once(')').ok_or_else(invalid)?
            };
            items.push((name.to_string(), value.to_string()));
            rest = match after.strip_prefix(',') {
                Some(more) if !more.is_empty() => more,
                Some(_) => return Err(invalid()),
                None if after.is_empty() => "",
                None => return Err(invalid()),
            };
        }
        let key = &t.keys[0];
        let mut matched = items.len() == key.len();
        if matched {
            for ((name, _), &p) in items.iter().zip(key) {
                let by_id = name
                    .strip_prefix("Field")
                    .and_then(|n| n.parse::<u32>().ok())
                    .is_some_and(|id| id == t.fields[p].id);
                let caption = self.field_caption(t, p);
                if !by_id && !name.eq_ignore_ascii_case(&caption) {
                    if name.eq_ignore_ascii_case(&t.fields[p].name) {
                        return unsupported(format!("position with the field name `{name}`, not its caption"));
                    }
                    matched = false;
                }
            }
        }
        if !matched {
            return Err(db_ok(format!(
                "'{text}' is not a valid position specification for the {} table. The position must contain all the primary key fields, in order, and only primary key fields.",
                self.caption(t)
            )));
        }
        let mut values = Vec::new();
        for ((_, value), &pos) in items.iter().zip(key) {
            let ty = &t.fields[pos].ty;
            let v = match ty {
                RtType::Text(_) | RtType::Code(_) => ops::convert(Value::Text(value.as_str().into()), ty)?,
                _ if value.is_empty() => Value::default_for(ty),
                RtType::Integer | RtType::BigInteger | RtType::Decimal => match self.parse_filter_text(value, ty) {
                    Ok(al_builtins::filter::FilterExpr::Eq(v)) => v,
                    _ => {
                        let name = match ty {
                            RtType::Integer => "Integer",
                            RtType::BigInteger => "BigInteger",
                            _ => "Decimal",
                        };
                        return Err(error(
                            format!("The value \"{value}\" can't be evaluated into type {name}."),
                            "Evaluate",
                        ));
                    }
                },
                _ => match self.parse_filter_text(value, ty) {
                    Ok(al_builtins::filter::FilterExpr::Eq(v)) => v,
                    _ => return unsupported(format!("position value `{value}`")),
                },
            };
            values.push((pos, v));
        }
        let mut r = rec.borrow_mut();
        for (pos, v) in values {
            r.fields[pos] = v;
        }
        Ok(())
    }

    /// `TransferFields(From [, InitPrimaryKeyFields [, SkipFieldsNotMatchingType]])`: normal fields
    /// are matched by field number; a primary key field is only taken when asked for; a field of
    /// another type is skipped or refused (corpus:"Test Record TransferFields").
    fn transfer_fields(&mut self, rec: &Rec, t: &TableDef, args: &[Value]) -> Result<Value, Signal> {
        let Some(Value::Record(src)) = args.first() else {
            return unsupported(format!("TransferFields from {}", args.first().describe()));
        };
        let init_pk = match args.get(1) {
            Some(v) => ops::truthy(v)?,
            None => true,
        };
        let skip_mismatch = match args.get(2) {
            Some(v) => ops::truthy(v)?,
            None => false,
        };
        // The target keeps its own SecurityFiltering, also one a SecurityFiltering(x) call set (al-language/reports/runtime/
        // corpus:"LT SF Flow"/SF_TransferFields); Base Application tests read it after a TransferFields (codeunit 137409
        // CalcAnalysisReportValueUnitPrice, 137400 SalesUnitPriceFromCustomerPriceLineGroup).
        if Rc::ptr_eq(src, rec) {
            return Ok(Value::Null);
        }
        let (src_table, src_fields, holder) = {
            let s = src.borrow();
            (s.table as usize, s.fields.clone(), self.holder(&s))
        };
        let from = self.engine.tables[src_table]
            .clone()
            .ok_or_else(|| Signal::Unsupported("TransferFields from a table without a schema".into()))?;
        let cross_app = {
            let objects = &self.engine.program.objects;
            objects[t.object as usize].app != objects[from.object as usize].app
        };
        let cx = TransferCall {
            rec,
            src,
            t,
            from: &from,
            src_fields: &src_fields,
            src_table,
            args,
            holder,
            skip_mismatch,
            init_pk,
            cross_app,
        };
        let mut updates = Vec::new();
        let engine = self.engine.clone();
        let schema = engine.program.objects[t.object as usize].table.as_ref().expect("table");
        for (dp, df) in t.fields.iter().enumerate() {
            // Within one table a FlowField's value moves too, assigned or calculated; from or into another table it does not
            // (corpus:"LT DI FW Write Tests"/DI_TransferFieldsAndAssign, `assigned to normal`, `normal to flow`).
            if df.id < 2_000_000_000 && !df.stored && !schema.fields[dp].flow_filter && src_table == t.object as usize {
                updates.push((dp, src_fields[dp].clone()));
                continue;
            }
            if df.id >= 2_000_000_000 || !df.stored {
                continue;
            }
            if !init_pk && t.keys[0].contains(&dp) {
                continue;
            }
            let Some(sp) = from.fields.iter().position(|f| f.id == df.id && f.stored) else {
                continue;
            };
            if let Some(v) = self.transfer_field(&cx, (dp, sp), &updates)? {
                updates.push((dp, v));
            }
        }
        // From a row of the same table with the primary key (the default), the buffer takes the source's row version: a Modify of a
        // stale buffer then succeeds; without the key it does not (record/crud/CnTransferFieldsModify.al:133-150,
        // :153-173). From another table the version stays (only a current buffer is pinned there, :194-214).
        if init_pk && src_table == t.object as usize {
            if let Some(i) = t.fields.iter().position(|f| f.id == 2_000_000_005) {
                updates.push((i, src_fields[i].clone()));
            }
        }
        // From another table the buffer keeps its own SystemId and SystemRowVersion, so a stale buffer stays stale and a current
        // one modifies fine, and it takes the source's four audit fields as they are (record/crud/
        // CnTransferFieldsModify.al:11-16, :250-479 QE_TF_Other_*; :501 QH_TF_Other_ByFields_SourceFromDb for SystemCreatedBy and
        // SystemModifiedBy): a source built in memory, or a temporary row after Insert, holds blank At and null By fields and the
        // buffer gets those (:543 QH_TF_Other_SourceInMemory_AuditFields, :612 _SourceTemporary_, :717
        // _TargetInMemory_SourceInMemory_); a temporary row filled from a database row keeps that row's stamps (:670).
        if src_table != t.object as usize {
            for id in 2_000_000_001..=2_000_000_004 {
                let Some(i) = t.fields.iter().position(|f| f.id == id) else {
                    continue;
                };
                let v = match from.fields.iter().position(|f| f.id == id) {
                    Some(sp) => src_fields[sp].clone(),
                    None => Value::Unknown(std::sync::Arc::from(
                        "an audit field after a TransferFields from a table without it (not pinned)",
                    )),
                };
                updates.push((i, v));
            }
        }
        let mut r = rec.borrow_mut();
        for (dp, v) in updates {
            r.fields[dp] = v;
        }
        // Another record's fields went into the buffer, which keeps its row version (but below).
        self.note_fields_from_other_record(rec, &mut r, crate::records::WholeWriter::TransferFields);
        // The row version taken with the key is a copy of a field: the buffer neither read nor wrote that row, so the
        // Modify after a failed Insert keeps its raise (corpus PR 1523,
        // record/crud/TestRecordFailedInsertMovedKey.al:844 R8).
        if init_pk && src_table == t.object as usize {
            r.version_entry = Default::default();
        }
        // The row version came over from the source (above), which a Commit may have left behind. Where it came from decides the
        // stale write (corpus:"LT Y76 Stale Buffers" Y76_Part1_Copy_TransferFromRecord, _GetThenTransferFields,
        // _TransferFromTemp): from a temporary copy never written; from a record read by Get or Find, written only after a LockTable
        // and Get of the row (a buffer that read the row by Get itself keeps its Get rule).
        if init_pk
            && src_table == t.object as usize
            && !r.temporary
            && let Some(i) = t.fields.iter().position(|f| f.id == 2_000_000_005)
            && let Value::BigInteger(v) = src_fields[i]
            && v != 0
        {
            let (src_temporary, src_origin) = {
                let s = src.borrow();
                (s.temporary, s.row_origin)
            };
            let from_insert = src_origin.is_some_and(|o| o.own_write && !o.read_in_write_tx);
            let origin = |own_write, lock_only| al_builtins::value::RowOrigin {
                lock_only,
                ..al_builtins::value::RowOrigin::new(own_write, v, self.commits)
            };
            if src_temporary {
                r.row_origin = Some(origin(false, false));
            } else if src_origin.is_some_and(|o| o.version == v)
                && !from_insert
                && r.row_origin.is_none_or(|o| o.version != v)
            {
                r.row_origin = Some(origin(v > self.tx.committed_row_version, true));
            }
        }
        Ok(Value::Null)
    }

    /// The value TransferFields moves into field `dp` of the target from field `sp` of the source, or `None` when the field
    /// keeps its value. A field declared ObsoleteState = Removed on either side is no field of its table at run time (to
    /// RecordRef: corpus:"LT PnD Removed Field Ref"/Counts_AndExistence,
    /// Counts_AndExistence). For the cells `removed_pair_measured` names, the field keeps its value on the assumption
    /// transferfields-removed-field (corpus PR 1486), transferfields-removed-source (corpus PR 1743) or
    /// transferfields-removed-source-other-app (corpus PR 1796). Any other shape with a removed field keeps main's answer where that
    /// answer cannot depend on the removed field (a skip, or a copy into a removed target field, which no reader sees) and
    /// is refused where main would copy a removed source field or raise an error.
    fn transfer_field(
        &mut self,
        cx: &TransferCall<'_>,
        (dp, sp): (usize, usize),
        updates: &[(usize, Value)],
    ) -> Result<Option<Value>, Signal> {
        let (t, from) = (cx.t, cx.from);
        let removed = (self.field_removed(from, sp), self.field_removed(t, dp));
        if removed == (false, false) {
            return self.move_field(cx, (dp, sp), updates);
        }
        let objects = &self.engine.program.objects;
        let tables = (objects[t.object as usize].app, objects[from.object as usize].app);
        let fields = (self.field_app(t, dp), self.field_app(from, sp));
        let one_app = tables.0 == tables.1 && fields.0 == fields.1;
        // Asked only for a cell that reads it: an answer that rests on an implied dependency flags the test (`app_graph.rs`).
        let depends = |(target, source): (u32, u32)| {
            (self.engine.events.apps).answer(|graph| graph.depends(target as usize, source as usize))
        };
        let apps = TransferApps {
            one: one_app,
            target_depends_on_source: &|| depends(tables) && depends(fields),
        };
        let args = (cx.skip_mismatch, cx.init_pk);
        let types = (&from.fields[sp].ty, &t.fields[dp].ty);
        let (app, _) = tables;
        if let Some(entry) = removed_pair_measured(removed, types, args, apps, |e| closed_own_enum(objects, e, app)) {
            assume(entry);
            return Ok(None);
        }
        let (_, target_removed) = removed;
        match self.move_field(cx, (dp, sp), updates) {
            Ok(None) => Ok(None),
            Ok(Some(v)) if target_removed => Ok(Some(v)),
            Err(Signal::Unsupported(why)) => Err(Signal::Unsupported(why)),
            _ => unsupported(format!(
                "TransferFields from field {} of {} into field {} of {}, one of them declared ObsoleteState = Removed, for these types or apps (not measured)",
                from.fields[sp].name, from.name, t.fields[dp].name, t.name
            )),
        }
    }

    /// The value TransferFields moves from field `sp` of the source into field `dp` of the target, both live, or `None` when
    /// the field keeps its value.
    fn move_field(
        &mut self,
        cx: &TransferCall<'_>,
        (dp, sp): (usize, usize),
        updates: &[(usize, Value)],
    ) -> Result<Option<Value>, Signal> {
        let TransferCall {
            rec,
            src,
            t,
            from,
            src_fields,
            src_table,
            args,
            holder,
            skip_mismatch,
            ..
        } = *cx;
        let df = &t.fields[dp];
        let engine = self.engine.clone();
        let schema = engine.program.objects[t.object as usize].table.as_ref().expect("table");
        let same_kind = |a: &RtType, b: &RtType| std::mem::discriminant(a) == std::mem::discriminant(b);
        // The kinds the probes of a skipped field across apps cover (corpus:"LT Y38 TF XApp Tests", corpus:"LT RcB Transfer"/Transfer_From_Another_Apps_Table_Type_Mismatch_BQ); others stay refused.
        let skipped_across_apps = |a: &RtType, b: &RtType| {
            let probed = |ty: &RtType| {
                matches!(
                    ty,
                    RtType::Boolean
                        | RtType::Integer
                        | RtType::Decimal
                        | RtType::Option(_)
                        | RtType::Date
                        | RtType::DateTime
                        | RtType::Text(_)
                        | RtType::Code(_)
                )
            };
            probed(a) && probed(b)
        };
        // Fields of one number declared by different apps count as fields of different apps, also on two tables of one app:
        // a table extension's field against another app's extension field or against the table's own field
        // (corpus:"REC TFX Field Apps Tests"/TransferFields_FieldsOfOtherApps_Forward, corpus:"REC TFX Field Apps Tests"/TransferFields_FieldsOfOtherApps_Backward on corpus master
        // 3eb812ed, al-runner issue 6982).
        let cross_app = cx.cross_app || self.field_app(t, dp) != self.field_app(from, sp);
        // An Enum field and an Option field with the same field number are the same kind of field to
        // TransferFields: Base Application's "Sales Order Entity Buffer" holds `Shipping Advice` as an
        // Option and `Sales Header` as an Enum, and its TransferFields from the header works in BC
        // (corpus:"LT P98 TransferEnumOpt"). The ordinal moves.
        let enum_option = |a: &al_builtins::value::RtType, b: &al_builtins::value::RtType| {
            use al_builtins::value::RtType as T;
            matches!((a, b), (T::Enum(_), T::Option(_)) | (T::Option(_), T::Enum(_)))
        };
        if enum_option(&from.fields[sp].ty, &df.ty) {
            let ordinal = match &src_fields[sp] {
                Value::Enum(_, o) | Value::Option(o, _) => *o,
                other => {
                    return unsupported(format!(
                        "TransferFields of {} between an Enum and an Option",
                        other.describe()
                    ));
                }
            };
            let moved = match &df.ty {
                al_builtins::value::RtType::Option(m) => Value::Option(ordinal, m.clone()),
                // An ordinal the Enum lacks moves too, with no error (corpus record/lt-record-conversion-assumptions/
                // corpus:"LT P98 TransferEnumOpt": P98_OptionToEnum_MissingOrdinal, P98_EnumToOption_MissingOrdinal).
                al_builtins::value::RtType::Enum(id) => Value::Enum(*id, ordinal),
                _ => unreachable!("enum_option"),
            };
            return Ok(Some(moved));
        }
        // A Code field moves into a Text field and a Text field into a Code field, within one app and across apps, with
        // and without SkipFieldsWithoutCheck (corpus:"LT Y38 TF XApp Tests" `Cod`, `Txt`; corpus:"LT Y38 TF XApp Tests"/SA_TF_Pairs_NoSkip p41,
        // corpus:"LT Y38 TF XApp Tests"/SA_TF_Pairs_NoSkip_2 p43, corpus:"LT Y38 TF XApp Tests"/SA_TF_Pairs_Skip; corpus:"LT RcB Transfer"/Transfer_From_Another_Apps_Table_Type_Mismatch_BQ `search`).
        let textual = |ty: &RtType| matches!(ty, RtType::Text(_) | RtType::Code(_));
        let text_pair = textual(&from.fields[sp].ty) && textual(&df.ty);
        if let (RtType::Text(_), RtType::Code(Some(to_len)), Value::Text(s)) =
            (&from.fields[sp].ty, &df.ty, &src_fields[sp])
            && Value::text_len(s) > *to_len as usize
        {
            // Across apps it is skipped, with and without SkipFieldsWithoutCheck (corpus:"REC TFX Field Apps Tests"/TransferFields_FieldsOfOtherApps_Forward,
            // `mode 1 long text`, `mode 3 long text`).
            if cross_app {
                return Ok(None);
            }
            return unsupported(format!(
                "TransferFields of a Text too long for the Code field {} of {} (not pinned)",
                df.name, t.name
            ));
        }
        if !same_kind(&from.fields[sp].ty, &df.ty) && !text_pair {
            // Across apps BC skips a field of another kind, whatever SkipFieldsWithoutCheck says: the target keeps its value
            // (corpus:"LT Y38 TF XApp Tests"/XA_TF_BoolToDecimal_NoKey, corpus:"LT Y38 TF XApp Tests"/XA_TF_BoolToDecimal_NoKey_FalseFlag, corpus:"LT Y38 TF XApp Tests"/XA_TF_BoolToDecimal_WithKey, corpus:"LT Y38 TF XApp Tests"/XA_TF_Kinds_Skip, corpus:"LT Y38 TF XApp Tests"/XA_TF_Kinds_Modify X1-X5: Boolean, Integer into Decimal, Option into Integer, Date into DateTime,
            // Decimal into Boolean; corpus:"LT RcB Transfer"/Transfer_From_Another_Apps_Table_Type_Mismatch_BQ: Text into Integer).
            if cross_app && skipped_across_apps(&from.fields[sp].ty, &df.ty) {
                return Ok(None);
            }
            if skip_mismatch {
                return Ok(None);
            }
            if let Some(e) = self.transfer_type_mismatch(rec, t, from, (dp, sp), updates) {
                return Err(e);
            }
            return unsupported(format!(
                "TransferFields across fields of different types (error text not pinned): field {} of {} and field {} of {}",
                from.fields[sp].name, from.name, df.name, t.name
            ));
        }
        // A column a platform row leaves unknown moves as it is into a field of the very same type: the copy reads
        // nothing (Tests-ERM `AddFieldToBuffer`: `TempField.TransferFields(Field, true)`), and a later read of the
        // copy is refused. Into another type the conversion could fail or not, which is not known: `convert` refuses.
        if src_fields[sp].unknown().is_some() && from.fields[sp].ty == df.ty {
            return Ok(Some(src_fields[sp].clone()));
        }
        // A Code value too long for the Text field: across apps (both flags) and with SkipFieldsWithoutCheck the field is
        // skipped and keeps its value; within one app without it the size error below (corpus:"LT Y38 TF XApp Tests"/XA_TF_LongCode
        // XA_TF_LongCode, corpus:"LT Y38 TF XApp Tests"/SA_TF_Pairs_NoSkip_2, corpus:"LT Y38 TF XApp Tests"/SA_TF_Pairs_Skip p41_long). A Text one across apps with SkipFieldsWithoutCheck is skipped too
        // (corpus:"LT RcB Transfer"/Transfer_From_Another_Apps_Table_Type_Mismatch_BQ `longAddressSkip`); across apps without it is not pinned.
        if let (
            RtType::Text(Some(_)) | RtType::Code(Some(_)),
            RtType::Text(Some(to_len)),
            Value::Text(s) | Value::Code(s),
        ) = (&from.fields[sp].ty, &df.ty, &src_fields[sp])
            && Value::text_len(s) > *to_len as usize
        {
            let from_code = matches!(from.fields[sp].ty, RtType::Code(_));
            if (from_code && (cross_app || skip_mismatch)) || (cross_app && skip_mismatch) {
                return Ok(None);
            }
            if cross_app {
                return unsupported(format!(
                    "TransferFields across apps of a text too long for field {} of {} (not pinned)",
                    df.name, t.name
                ));
            }
            // A --tdd stub field of unknown length refuses first.
            tdd_fits(&schema.fields[dp], &src_fields[sp])?;
            let from_schema = engine.program.objects[from.object as usize]
                .table
                .as_ref()
                .expect("table");
            if let Some(why) = &from_schema.fields[sp].tdd_length_unknown {
                return Err(Signal::unsupported(why.clone()));
            }
            return Err(self.transfer_too_small(rec, t, from, (dp, sp), updates.to_vec()));
        }
        tdd_fits(&schema.fields[dp], &src_fields[sp])?;
        // A Blob moves as `blob_transfer::moved` says.
        if let Value::Blob(_) = &src_fields[sp] {
            let cur = rec.borrow().fields[dp].clone();
            let how = BlobMove::TransferFields(crate::blob_transfer::TransferCall::of(
                args,
                src.borrow().temporary,
                rec.borrow().temporary,
            ));
            let kind = || {
                self.blob_field_kind(src_table, sp)
                    .with(self.blob_field_kind(t.object as usize, dp))
            };
            let v = crate::blob_transfer::moved(Some(&cur), src_fields[sp].clone(), how, holder, kind)?;
            return Ok(Some(ops::convert(v, &df.ty)?));
        }
        Ok(Some(ops::convert(src_fields[sp].clone(), &df.ty)?))
    }

    /// Two fields of one number and different types, between two tables of the same app: DB:TypeMisMatch naming the fields, the
    /// tables and the types, whatever the value, and the fields copied before the failing one stay copied
    /// (corpus:"LT RcB Transfer"/Transfer_TypeDifferences_Narrowing, corpus:"LT RcB Transfer"/Transfer_TypeDifferences_DecimalFraction, corpus:"LT RcB Transfer"/Transfer_TypeDifferences_Widening, corpus:"LT RcB Transfer"/Transfer_DifferentPrimaryKey, Transfer_TypeDifferences_Narrowing, _DecimalFraction, _Widening,
    /// Transfer_DifferentPrimaryKey). Pinned for Decimal into Integer or BigInteger, Integer into Code, and Boolean and Text either way, between tables whose
    /// captions are their names; anything else gives `None` and stays refused. Between tables of different apps BC skips the field
    /// instead (Transfer_From_Another_Apps_Table_Type_Mismatch_BQ; `transfer_fields`).
    /// The app that declares field `pos` of `t`: the app of the table or table extension that declares it, or the table's own
    /// app for a field without one (a system field).
    fn field_app(&self, t: &TableDef, pos: usize) -> u32 {
        let objects = &self.engine.program.objects;
        let declared = objects[t.object as usize]
            .table
            .as_ref()
            .and_then(|schema| schema.fields.get(pos))
            .and_then(|f| f.declared_in)
            .map_or(t.object as usize, |o| o as usize);
        objects[declared].app
    }

    fn transfer_type_mismatch(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        from: &TableDef,
        (dp, sp): (usize, usize),
        updates: &[(usize, Value)],
    ) -> Option<Signal> {
        let objects = &self.engine.program.objects;
        if objects[t.object as usize].app != objects[from.object as usize].app {
            return None;
        }
        let name = |ty: &RtType| match ty {
            RtType::Integer => Some("Integer"),
            RtType::Decimal => Some("Decimal"),
            RtType::BigInteger => Some("BigInteger"),
            RtType::Code(_) => Some("Code"),
            RtType::Text(_) => Some("Text"),
            RtType::Boolean => Some("Boolean"),
            RtType::Option(_) => Some("Option"),
            RtType::Date => Some("Date"),
            RtType::DateTime => Some("DateTime"),
            _ => None,
        };
        let (to_ty, from_ty) = (name(&t.fields[dp].ty)?, name(&from.fields[sp].ty)?);
        // Text and Boolean either way: corpus:"LT PnF Transfer Enum Opt"/Transfer_BooleanAndText.
        // Boolean or Integer into Decimal, Option into Integer, Date into DateTime, Decimal into Boolean:
        // corpus:"LT Y38 TF XApp Tests"/SA_TF_BoolToDecimal S1, corpus:"LT Y38 TF XApp Tests"/SA_TF_Pairs_NoSkip, corpus:"LT Y38 TF XApp Tests"/SA_TF_Pairs_NoSkip_2 p33, p40, p42, p44, p45.
        if !matches!(
            (to_ty, from_ty),
            ("Integer" | "BigInteger", "Decimal")
                | ("Code", "Integer")
                | ("Text", "Boolean")
                | ("Boolean", "Text")
                | ("Decimal", "Boolean" | "Integer")
                | ("Integer", "Option")
                | ("DateTime", "Date")
                | ("Boolean", "Decimal")
                // Two extension fields of one app: corpus:"REC TFX Field Apps Tests"/TransferFields_TwoFieldsOfOneExtensionApp (corpus master 3eb812ed).
                | ("Code", "Boolean")
        ) {
            return None;
        }
        let caption_is_name = |o: usize| {
            let obj = &objects[o];
            obj.properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case("Caption"))
                .is_none_or(|(_, v)| v.trim().trim_matches('\'') == obj.name)
        };
        if self.field_caption(t, dp) != t.fields[dp].name
            || self.field_caption(from, sp) != from.fields[sp].name
            || !caption_is_name(t.object as usize)
            || !caption_is_name(from.object as usize)
        {
            return None;
        }
        let mut r = rec.borrow_mut();
        for (p, v) in updates {
            r.fields[*p] = v.clone();
        }
        let (to, src) = (&t.fields[dp].name, &from.fields[sp].name);
        Some(crate::transactions::al_error_code(
            &format!(
                "The following fields must have the same type:\\\\Field: {to} <-- {src}\\Table: {} <-- {}\\Type: {to_ty} <-- {from_ty}",
                t.name, from.name
            ),
            "DB:TypeMisMatch",
        ))
    }

    /// A Text or Code value longer than the target Text field: DB:TypeMisMatch with the size text, the target field keeps its value,
    /// and the fields copied before it stay copied (record/crud/P130TransferTypes.al:424-480
    /// RN_Transfer_Text100ToText10_ByValueLength, al-runner issue 5773; :366 for the text; record/transferfields-cross-app/
    /// corpus:"LT Y38 TF XApp Tests"/SA_TF_Pairs_NoSkip_2 p41_long, where CustNo stays copied). The text names fields and tables by name; a field or table
    /// whose caption differs is not pinned.
    fn transfer_too_small(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        from: &TableDef,
        (dp, sp): (usize, usize),
        updates: Vec<(usize, Value)>,
    ) -> Signal {
        let caption_is_name = |o: usize| {
            let obj = &self.engine.program.objects[o];
            obj.properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case("Caption"))
                .is_none_or(|(_, v)| v.trim().trim_matches('\'') == obj.name)
        };
        if self.field_caption(t, dp) != t.fields[dp].name
            || self.field_caption(from, sp) != from.fields[sp].name
            || !caption_is_name(t.object as usize)
            || !caption_is_name(from.object as usize)
        {
            return Signal::Unsupported(
                "the TransferFields size error of a field or table whose caption is not its name (not pinned)".into(),
            );
        }
        let mut r = rec.borrow_mut();
        for (p, v) in updates {
            r.fields[p] = v;
        }
        let (to, src) = (&t.fields[dp].name, &from.fields[sp].name);
        // `Type: Text5 <-- Code10` for a Code source (corpus:"LT Y38 TF XApp Tests"/SA_TF_Pairs_NoSkip_2 p41_long).
        let kind = |ty: &RtType| match ty {
            RtType::Text(Some(n)) => format!("Text{n}"),
            RtType::Code(Some(n)) => format!("Code{n}"),
            _ => "Text0".into(),
        };
        let (from_len, to_len) = (kind(&from.fields[sp].ty), kind(&t.fields[dp].ty));
        crate::transactions::al_error_code(
            &format!(
                "The contents of the {src} field cannot be copied to the {to} field because the size of the {to} field is too small.\\\\Type: {to_len} <-- {from_len}\\Field: {to} <-- {src}\\Table: {} <-- {}",
                t.name, from.name
            ),
            "DB:TypeMisMatch",
        )
    }

    /// `GetBySystemId(Guid)`: loads the row holding that SystemId, whatever the filters; a miss is
    /// `false` and leaves the buffer. A miss with the result unused raises, for a Record
    /// (corpus:"LT PnD GetBySystemId"/Record_Miss_ResultUnused, corpus:"LT PnD GetBySystemId"/Record_NullGuid the null Guid) and a RecordRef
    /// (corpus:"PX Enum Probe"/RecordRef_GetBySystemId_FoundAndNotFound, corpus:"PX Enum Probe"/RecordRef_GetBySystemId_ResultUnused, corpus:"PX Enum Probe"/RecordRef_GetBySystemId_WithFilters_AndClosedRef). The null Guid is a miss, except on the Field table without
    /// `Gate::FieldRowSystemIdFrom28` and on a temporary record ([`Session::null_system_id_measured`]). `caller` says
    /// whether a Record variable or a RecordRef calls.
    pub(crate) fn get_by_system_id(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        args: &[Value],
        caller: RecordCaller,
    ) -> Result<Value, Signal> {
        let Some(i) = t.fields.iter().position(|f| f.id == 2_000_000_000) else {
            return unsupported("GetBySystemId on a table without SystemId");
        };
        if !rec.borrow().temporary {
            let company = rec.borrow().company.clone();
            self.refuse_unmeasured_read_while_deferred(t.object as usize, company.as_deref(), "GetBySystemId")?;
        }
        // A Text argument binds to the Guid parameter as a Text assigns to a Guid
        // (corpus:"PX Enum Probe"/RecordRef_GetBySystemId_FoundAndNotFound passes the null Guid as a text literal).
        let parsed = match args.first() {
            Some(Value::Guid(g)) => Some(*g),
            Some(Value::Text(s) | Value::Code(s)) => ops::parse_guid(s),
            _ => None,
        };
        let Some(g) = &parsed else {
            return match args.first() {
                // corpus:"LT GT Get Text"/GetBySystemId_TextAndGuid, `empty_text`, `text_not_a_guid`, `integer`.
                Some(Value::Text(_) | Value::Code(_)) => Err(crate::transactions::al_error_code(
                    al_builtins::native::INVALID_GUID_FORMAT,
                    "InvalidGuidFormat",
                )),
                Some(Value::Integer(_)) => Err(crate::transactions::al_error_code(
                    "The expression Variant cannot be type-converted to a GUID value.",
                    "TypeConversion",
                )),
                other => unsupported(format!("GetBySystemId of {}", other.describe())),
            };
        };
        // On BC 27 every row of the platform table Field has the null Guid as its SystemId, and GetBySystemId of the null Guid finds
        // the first row, table 3 field 1 (corpus:"LT Y2 Field Row SystemId"/FieldRow_SystemId_FilterAndGetBySystemId, the `#else` branch).
        let null_field_rows = self.engine.program.objects[t.object as usize].id == Some(2_000_000_041)
            && !self.has(al_version::Gate::FieldRowSystemIdFrom28);
        let found = if *g == [0; 16] && !null_field_rows {
            let first = if self.null_system_id_measured(rec, caller) {
                self.first_row_where(rec, t, i, al_builtins::filter::FilterExpr::Eq(Value::Guid(*g)))?
            } else {
                None
            };
            if first.is_some() {
                assume(Assumption::TempGetBySystemIdNullFirstRow);
            }
            first
        } else {
            self.first_row_where(rec, t, i, al_builtins::filter::FilterExpr::Eq(Value::Guid(*g)))?
        };
        match found {
            Some(row) => {
                // Through `load`: SetAutoCalcFields fields are calculated when a row is read.
                self.sysid_load = true;
                let loaded = self.load(rec, row);
                self.sysid_load = false;
                loaded?;
                Ok(Value::Boolean(true))
            }
            // As for Get (records.rs `fail`): a miss on a table whose seeded rows could not be
            // created is not BC's answer (ADR-013 decision 5).
            None if !rec.borrow().temporary && self.install_unknown(t.object).is_some() => unsupported(format!(
                "{} row not found by GetBySystemId: {}",
                t.name,
                self.install_unknown(t.object).unwrap_or_default()
            )),
            None if self.is_unseeded(t) && !rec.borrow().temporary => unsupported(format!(
                "{} row not found by GetBySystemId: the rows a dependency app's install and Company-Initialize create could not be created (ADR-013 decision 5){}",
                t.name,
                self.unseeded_cause(t)
            )),
            None if self.ret_used => Ok(Value::Boolean(false)),
            // "The PX Row does not exist. Identification fields and values: {x}" / DB:RecordNotFound
            // (corpus:"PX Enum Probe"/RecordRef_GetBySystemId_ResultUnused; the probe masks what stands between the braces, here
            // the Guid as Format writes it: docs/probes-needed.md).
            None => {
                let id = al_builtins::format::try_format(&Value::Guid(*g), 0, 0, self).map_err(Signal::unsupported)?;
                Err(Signal::Error(Box::new(AlError {
                    message: format!(
                        "The {} does not exist. Identification fields and values: {id}",
                        self.caption(t)
                    ),
                    code: "DB:RecordNotFound".into(),
                    origin: al_builtins::native::ErrorOrigin::Redacted(format!(
                        "The {} does not exist. Identification fields and values: <redacted>",
                        self.caption(t)
                    )),
                    ..Default::default()
                })))
            }
        }
    }

    /// GetBySystemId of the null Guid on a temporary record reads the first row in primary key order whose SystemId is
    /// null, as a row an Insert() of a buffer with the null SystemId leaves (corpus:"LT PnA SF Tests"/TemporaryRecord_IsNotStamped,
    /// corpus:"Probe System Field Stamps"/TemporaryRecord_HasNoStampsAndNoSystemId). It skips rows with another SystemId and ignores the record's view
    /// (filters of every filter group, marks and MarkedOnly, the key, ad hoc or declared, and the order) and its
    /// position, in the statement form and the Boolean form through a Record and in the statement form through a
    /// RecordRef (the Boolean form through a RecordRef is not measured and keeps the miss), for a variable declared
    /// temporary, a table declared TableType = Temporary and a page Rec with SourceTableTemporary. Measured by
    /// record/lt-blob-field-assign/BlobInsertUnloadedTemp.al T1_GetBySystemIdNull, T12_GetBySystemIdNull and
    /// TS_TempSystemIds of corpus pull request 1670 (merged at 06dc758f, not pinned yet) and by every test of
    /// record/system-fields/TestRecordGetBySystemIdTempNull.al of corpus pull request 1675 (open), among them
    /// TableTypeTemporary_ThreeRows, SourceTableTemporary_PageRec, FilterGroup2_WithFilter, MarkedOnly_NoMarks,
    /// MarkedOnly_T2Marked, AdHocKey_Amount, SetAscending_IdFalse and RecordRef_GetTableThenGetBySystemId: assumption
    /// `temp-getbysystemid-null-first-row`. A database record keeps the miss
    /// (corpus:"LT DbT SystemFields"/GetBySystemId_NullGuid).
    fn null_system_id_measured(&self, rec: &Rec, caller: RecordCaller) -> bool {
        rec.borrow().temporary
            && matches!(
                (caller, self.ret_used),
                (RecordCaller::Record, _) | (RecordCaller::RecordRef, false)
            )
    }

    /// The first row in primary key order whose field `field` passes `expr`, the record's own view left aside.
    fn first_row_where(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        field: usize,
        expr: al_builtins::filter::FilterExpr,
    ) -> Result<Option<al_data::Row>, Signal> {
        let filters = [al_builtins::filter::FieldFilter {
            typed_equal_ends: false,
            lang: al_builtins::filter::filter_language(),
            field,
            expr,
            group: 0,
        }];
        let cx = self.cx.clone();
        self.store_for(rec)?
            .next(
                &cx,
                t,
                &al_data::Scan {
                    key: 0,
                    filters: &filters,
                    ascending: true,
                    after: None,
                },
            )
            .map_err(|e| Signal::unsupported(format!("{e}")))
    }

    /// `ModifyAll(Field, Value [, RunTrigger])`: every row passing the filters, as they stand when
    /// the call starts, gets the value through `Modify(RunTrigger)`; the buffer is left alone
    /// (corpus record/TestRecordModify.al:87-170, TestTriggerContracts.al:123-146).
    fn modify_all(&mut self, rec: &Rec, t: &TableDef, args: &[Value]) -> Result<Value, Signal> {
        let of_al = self.take_write_of_al(crate::state::WriteOfAl::ModifyAll);
        let run = args.get(2).is_some_and(|v| ops::truthy(v).unwrap_or(false));
        let at = self.note_modify_all_write(rec, t, run);
        let r = self.modify_all_noted(rec, t, args, of_al);
        self.note_bulk_end(at);
        r
    }

    /// `modify_all` inside its notes for the stale-buffer rule.
    fn modify_all_noted(&mut self, rec: &Rec, t: &TableDef, args: &[Value], of_al: bool) -> Result<Value, Signal> {
        let pos = arg_pos(args, 0)?;
        if t.fields[pos].id == 2_000_000_000 {
            // Wording after the pinned fragment: corpus:"Test Record SystemId"/Record_Modify_AfterGet_KeepsOriginalSystemId, corpus:"Test Record SystemId"/Record_ModifyAll_OnSystemId_Fails, docs/probes-needed.md.
            // corpus:"Probe System Field Stamps"/SystemId_Duplicate_And_ModifyAll_Texts (SystemId_Duplicate_And_ModifyAll_Texts).
            return Err(error(cannot_change_value_text("SystemId", &self.caption(t)), "Dialog"));
        }
        let value = ops::convert(args.get(1).cloned().unwrap_or(Value::Null), &t.fields[pos].ty)?;
        let run_trigger = match args.get(2) {
            Some(v) => ops::truthy(v)?,
            None => false,
        };
        let mut rows = Vec::new();
        let (key, mut after) = (rec.borrow().key, None);
        while let Some(row) = self.scan(rec, t, true, after.take())? {
            after = Some(al_data::position(t, key, &row));
            rows.push(row);
        }
        // A field of the primary key is refused (corpus:"LT DbT Transactions"/ModifyAll_PrimaryKeyField, two rows, names as
        // captions). Over no rows, and for a name that differs from its caption, the text is not pinned.
        if t.keys[0].contains(&pos) {
            let (field, table) = (t.fields[pos].name.clone(), t.name.clone());
            if rows.is_empty() || self.field_caption(t, pos) != field || self.caption(t) != table {
                return unsupported(
                    "ModifyAll on a primary key field with no rows or with a caption (error text not pinned)",
                );
            }
            return Err(error(
                format!(
                    "The MODIFYALL function cannot be used on the {field} field in the {table} table because it is part of the primary key."
                ),
                "DB:Ok",
            ));
        }
        // An AutoIncrement field outside the key cannot be changed (corpus:"Test AutoInc Counter Edge"/AutoInc_NonKeyField_ModifyAll_BQ, two rows, names as
        // captions). Over no rows, and for a name that differs from its caption, the text is not pinned.
        if self.auto_increment_field(t)? == Some(pos) {
            let (field, table) = (t.fields[pos].name.clone(), t.name.clone());
            if rows.is_empty() || self.field_caption(t, pos) != field || self.caption(t) != table {
                return unsupported(
                    "ModifyAll on an AutoIncrement field with no rows or with a caption (error text not pinned)",
                );
            }
            return Err(error(cannot_change_value_text(&field, &table), "DB:Ok"));
        }
        self.modify_all_audit_field(rec, t, pos, &rows, &value, args)?;
        // One fresh set of table globals for all rows, not the caller's (ADR-021 decision 6; corpus
        // probe TableGlobals_ModifyAll_WhatTheTriggersAndSubscribersSee).
        let shared = al_builtins::value::TableGlobals::new_shared();
        // Without triggers run, modify-event subscribers and database triggers, ModifyAll writes every row, also a row that has the
        // value already: its SystemModifiedAt changes (corpus:"LT RcB Triggers"/ModifyAll_Equal_Value_Rows_BQ,
        // `row1StampChangedFalse`), while ModifyAll(.., true) leaves such a row as a Modify does (`row1StampChanged`). A declared
        // OnBeforeModifyEvent or OnAfterModifyEvent subscriber, bound or not, makes it write row by row: a row that has the value
        // keeps SystemModifiedAt and SystemRowVersion (record/crud/ModifyWithoutChange.al:318-365, a manual
        // subscriber not bound in QD_ModifyAll_SameValue_NoSubscriber, bound in the After and Before cases).
        let declared = |ev: &str| self.engine.events.is_subscribed(t.object as usize, ev);
        let bulk = !run_trigger
            && !rec.borrow().temporary
            && !declared("onbeforemodifyevent")
            && !declared("onaftermodifyevent")
            && !self.global_enabled(t, crate::globaltriggers::GlobalOp::Modify)?;
        self.modify_all_sql_range(rec, t, pos, &value, (of_al, bulk, rows.is_empty()))?;
        let outer = std::mem::replace(&mut self.bulk_modify, bulk);
        let r = self.modify_all_rows(rec, rows, pos, &value, (run_trigger, of_al), shared);
        self.bulk_modify = outer;
        r
    }

    /// `ModifyAll` of an audit field. The one shape measured (corpus:"REC Audit Assign Tests"/ModifyAll_CreatedAt,
    /// ModifyAll_CreatedAt) raises the "cannot change" error with code DB:Ok: SystemCreatedAt, SystemCreatedBy or
    /// SystemModifiedAt; a table that holds one row; the variable as `Reset` leaves it (corpus:"REC Audit Assign Tests"/ModifyAll_CreatedAt, no filter, marks, other filter
    /// group, SetLoadFields or ReadIsolation), with no ChangeCompany call (also none to the session's own company or '', nor
    /// on a record it took a `Copy` from), on the primary key ascending, not temporary; no RunTrigger
    /// argument; a value that is not blank and differs from the stored one (FixedAt corpus:"REC Audit Assign Tests"/FixedAt, FixedBy corpus:"REC Audit Assign Tests"/FixedBy); called from a codeunit
    /// (corpus:"REC Audit Assign Tests"/ModifyAll_CreatedAt); the table as table 61800 declares it (corpus:table:"REC Audit Assign Row"): no Caption, no trigger of its own or of a field, no table
    /// extension, data per company, and no Insert, Modify or Rename event subscriber or global trigger. Every other shape of
    /// the four audit fields is refused. Any other field: `Ok`.
    fn modify_all_audit_field(
        &self,
        rec: &Rec,
        t: &TableDef,
        pos: usize,
        rows: &[Vec<Value>],
        value: &Value,
        args: &[Value],
    ) -> Result<(), Signal> {
        use crate::hostvalues::{SYSTEM_CREATED_AT, SYSTEM_CREATED_BY, SYSTEM_MODIFIED_AT, SYSTEM_MODIFIED_BY};
        let id = t.fields[pos].id;
        if ![
            SYSTEM_CREATED_AT,
            SYSTEM_CREATED_BY,
            SYSTEM_MODIFIED_AT,
            SYSTEM_MODIFIED_BY,
        ]
        .contains(&id)
        {
            return Ok(());
        }
        let (field, table) = (t.fields[pos].name.clone(), t.name.clone());
        let r = rec.borrow();
        let variable = crate::assigned_audit::default_variable(&r)
            && !r.change_company_called
            && r.key == 0
            && r.ascending
            && !r.temporary;
        let value_differs = matches!(rows, [row] if crate::assigned_audit::non_blank(value)
            && matches!(ops::compare(value, &row[pos]), Ok(Ordering::Less | Ordering::Greater)));
        let measured = [SYSTEM_CREATED_AT, SYSTEM_CREATED_BY, SYSTEM_MODIFIED_AT].contains(&id)
            && variable
            && args.len() == 2
            && value_differs
            && self.caller_is_codeunit()
            && self.table_as_61800(t, &table);
        if measured {
            return Err(error(cannot_change_value_text(&field, &table), "DB:Ok"));
        }
        unsupported(format!(
            "ModifyAll of {field} outside the measured shape (SystemCreatedAt, SystemCreatedBy or SystemModifiedAt of a table that holds one row, by the variable without filters, marks or other state on the primary key ascending, not temporary, no RunTrigger argument, a value that is not blank and differs from the stored one, called from a codeunit, a table without a Caption, triggers, table extensions or subscribers, data per company)"
        ))
    }

    /// The table facts of corpus:table:"REC Audit Assign Row" (table 61800) that `modify_all_audit_field` requires.
    fn table_as_61800(&self, t: &TableDef, name: &str) -> bool {
        use crate::globaltriggers::GlobalOp;
        let object = &self.engine.program.objects[t.object as usize];
        t.per_company
            && self.caption(t) == name
            && object.routines.iter().all(|r| !r.is_trigger)
            && object.table.as_ref().is_some_and(|s| s.extensions.is_empty())
            && [GlobalOp::Insert, GlobalOp::Modify, GlobalOp::Rename]
                .into_iter()
                .all(|op| self.audit_write_plain(t, op, false))
    }

    /// The innermost running object is a codeunit (the test codeunit of corpus:"REC Audit Assign Tests"/ModifyAll_CreatedAt).
    fn caller_is_codeunit(&self) -> bool {
        let heads = self.engine.program.objects.heads();
        self.frames
            .last()
            .is_some_and(|&o| heads[o].is_kind(al_ir::ObjKind::Codeunit))
    }

    fn modify_all_rows(
        &mut self,
        rec: &Rec,
        rows: Vec<Vec<Value>>,
        pos: usize,
        value: &Value,
        (run_trigger, of_al): (bool, bool),
        shared: al_builtins::value::TableGlobals,
    ) -> Result<Value, Signal> {
        let row_of_al = of_al && run_trigger;
        // In the placement of `records/same_dep_cell.rs` each row's record, or only its xRec, has the primary key as its
        // current key (`Session::same_dep_bulk_row`). A bulk write raises no event and runs no trigger.
        let serve = if of_al && !self.bulk_modify {
            let t = self.engine.tables[rec.borrow().table as usize].clone().expect("table");
            self.same_dep_bulk_row(&t, &rec.borrow(), BulkRow::ModifyAll, (rows.len(), run_trigger))?
        } else {
            BulkServe::Main
        };
        for mut row in rows {
            // ModifyAll(Field, 00:00:00) over a row whose Field is held past the day: whether it writes 00:00:00 is not probed.
            if crate::sqltime::is_rolled(&row[pos]) && matches!(value, Value::Time(1)) {
                return unsupported("ModifyAll of 00:00:00 into a Time field a row holds as 23:59:59.999 (not probed)");
            }
            // The record of each row holds what it reads: a Time held past the day reads 00:00:00 (`sqltime::read_back`), which the
            // Modify below keeps as stored when the field is not the one set (`sqltime::keep_rolled`, ModifyAll's own read).
            let rolled_read = row.iter().any(crate::sqltime::is_rolled).then(|| {
                let t = self.engine.tables[rec.borrow().table as usize].clone().expect("table");
                (al_builtins::value::RolledReadBy::ModifyAll, t.primary_key(&row))
            });
            crate::sqltime::read_back(&mut row);
            row[pos] = value.clone();
            let copy = {
                let r = rec.borrow();
                RecordState {
                    fields: row.into(),
                    // The caller's filters and current key stay: the Rec and xRec of the modify events show them (corpus
                    // corpus:"LT K12 XRec Modify Event"/Y7408_Matrix_ModifyFalse_ModifyAll_Rename#'ModifyAll(true) under a filter' `ModifyAll(true) under a filter`, al-runner issue 7408).
                    filters: r.filters.clone(),
                    marks: Vec::new(),
                    marked_only: false,
                    position: None,
                    last_modify: None,
                    failed_insert: None,
                    row_origin: None,
                    version_entry: Default::default(),
                    own_read: Default::default(),
                    rolled_read: al_builtins::value::RolledRead(rolled_read),
                    probed_source: Default::default(),
                    globals: shared.share(),
                    // The scanned row is whole: a partial load of the variable is not the copy's (al-runner issue 6654).
                    load: Default::default(),
                    ..r.clone()
                }
            };
            let mut copy = copy;
            if serve == BulkServe::Row {
                copy.key = 0;
            }
            let copy = Rc::new(RefCell::new(copy));
            // ModifyAll(.., true) of AL code on a Record variable modifies each row as its own Modify (`records/sql_range.rs`).
            if row_of_al {
                self.tx.write_of_al = Some(crate::state::WriteOfAl::ModifyAllRow);
            }
            let outer = std::mem::replace(&mut self.modify_all_pk_xrec, serve == BulkServe::XRecKey);
            let r = self.record_op(RecordOp::Modify, &copy, &mut [Value::Boolean(run_trigger)]);
            self.modify_all_pk_xrec = outer;
            self.tx.write_of_al = None;
            r?;
        }
        Ok(Value::Null)
    }

    /// The `RecordId` of the row in `rec`'s buffer: the table and its primary key values.
    pub(crate) fn record_id(&self, rec: &Rec, t: &TableDef) -> Result<Value, Signal> {
        let mut key = t.primary_key(&rec.borrow().fields);
        // An Option key field with an OptionCaption shows its caption in the RecordId's text (format-evaluate/
        // corpus:"LT Option Evaluate Captions"/RecordId_OptionKeyWithCaption `format`: `LT Option Key Cap: Credit Memo cap,D-1`).
        for (k, &p) in key.iter_mut().zip(&t.keys[0]) {
            if let (Value::Option(o, _), Some(captions)) = (&*k, self.option_key_captions(t, p)) {
                *k = Value::Option(*o, captions);
            }
        }
        Ok(Value::Library(
            "RecordId".into(),
            Rc::new(RefCell::new(al_builtins::value::LibraryValue::RecordId {
                table: t.object,
                table_no: crate::object_ids::declared_id(self.engine.program.objects[t.object as usize].id)?,
                name: t.name.clone(),
                key,
            })),
        ))
    }

    /// The primary key values read from the text after the colon of `Evaluate` into a RecordId: the values as Format writes them,
    /// split at the commas outside double quotes (a quoted value may hold `""` for a quote). Fewer values than the key has fields
    /// give a shorter key, more are `Ok(None)` (corpus:"LT EVR Tests"/Evaluate_WrongNumberOfValues
    /// `tooFew`, `tooFew3`, `tooMany`, `tooMany1`; RoundTrip_KeyValueWithComma). Each value is read as Evaluate reads its field's
    /// type; a value that is none raises that type's error (`badInteger`, `badEnum`, `badDate`, `codeTooLong`). A Code, Integer, Enum
    /// and Date key field is pinned (RoundTrip_CodeCode, _EnumCode, _IntCodeCode, _DateCode); another type of a composite key is
    /// refused, a one-field key of another type reads as Evaluate reads it (corpus:"LT P128 Eval RecordId").
    ///
    /// `reader`: Evaluate into a RecordId variable, by table name or number: a text `recordid_key_values` measures reads
    /// as it says (`Session::measured_key_values`); every other text, and every other place, takes the path of any other place.
    pub(crate) fn evaluate_record_key(
        &mut self,
        t: &TableDef,
        k: &str,
        number: i64,
        reader: KeyReader,
    ) -> Result<Option<Vec<Value>>, Signal> {
        if matches!(reader, KeyReader::VariableByName | KeyReader::VariableByNumber)
            && self.measured_key_text(t, k, number)
        {
            return self.measured_key_values(t, k, number, reader);
        }
        self.place_key_values(t, k, number)
    }

    /// The key values of the key text `k` as every place but a measured text of a RecordId variable (`evaluate_record_key`) reads
    /// them (the rules of `evaluate_record_key`); `measured_key_values` compares its answer with this one.
    pub(crate) fn place_key_values(
        &mut self,
        t: &TableDef,
        k: &str,
        number: i64,
    ) -> Result<Option<Vec<Value>>, Signal> {
        let fields = &t.keys[0];
        let parts = match split_key_text(k) {
            KeyText::Parts(parts) => parts,
            KeyText::Unclosed => {
                return unsupported(
                    "Evaluate into a RecordId of a key text with a quote that is not closed (not pinned)",
                );
            }
            KeyText::AfterQuote => {
                return unsupported(
                    "Evaluate into a RecordId of a key text with characters after a closing quote (not pinned)",
                );
            }
        };
        if parts.len() > fields.len() {
            return Ok(None);
        }
        if let Some(key) = crate::recordid_code_text::code_text_key(t, &parts) {
            return Ok(key);
        }
        self.evaluate_key_values(t, &parts, number)
    }

    /// The key values of `parts` for `evaluate_record_key`.
    fn evaluate_key_values(
        &mut self,
        t: &TableDef,
        parts: &[(String, bool)],
        number: i64,
    ) -> Result<Option<Vec<Value>>, Signal> {
        let fields = &t.keys[0];
        let mut key = Vec::new();
        for ((v, quoted), &p) in parts.iter().zip(fields) {
            let ty = &t.fields[p].ty;
            // An Option key field of a composite key (corpus:"LT WC Unpinned Singles"/WC_Evaluate_RecordId_OptionKey, al-runner issue 6322).
            if let (RtType::Option(members), true) = (ty, fields.len() > 1) {
                key.push(self.evaluate_option_key_part(t, p, members, v)?);
                continue;
            }
            if v.is_empty() && !quoted {
                return unsupported(
                    "Evaluate into a RecordId of a key text with an empty value that is not quoted (not pinned)",
                );
            }
            match ty {
                RtType::Code(_) | RtType::Integer | RtType::Enum(..) | RtType::Date => {
                    // The error of a value that is none is raised whether the result is used or not; the caller decides.
                    // A Code value with blanks around it is read trimmed, and the length check counts the trimmed text
                    // (corpus:"LT Y70 Probes"/TryAsDate, corpus:"LT Y70 Probes"/AsDate, corpus:"LT Y70 Probes"/EvaluateRecordId_BlanksAroundCodeKey, corpus:"LT Y70 Probes"/EvalRid, corpus:"LT Y70 Probes"/OptionInitValue_Ordinal EvaluateRecordId_BlanksAroundCodeKey).
                    let v = if matches!(ty, RtType::Code(_)) && v.trim() != v.as_str() {
                        v.trim()
                    } else {
                        v.as_str()
                    };
                    let used = std::mem::replace(&mut self.ret_used, false);
                    let r = al_builtins::evaluate::evaluate_key_part(self, ty, v, number);
                    self.ret_used = used;
                    key.push(r?);
                }
                // A one-field Text key value that is not quoted is read trimmed: `Key:  lead` and `Key: a b ` give `lead` and
                // `a b` (corpus:"LT Y14 SM Tests"/Evaluate_RecordId_TextKey_Forms `eval leading blank`, `eval trailing blank`, corpus master).
                RtType::Text(_) if fields.len() == 1 && !quoted => {
                    match al_builtins::evaluate::evaluate_typed(self, ty, v.trim(), number)? {
                        Some(x) => key.push(x),
                        None => return Ok(None),
                    }
                }
                _ if fields.len() == 1 => match al_builtins::evaluate::evaluate_typed(self, ty, v, number)? {
                    Some(x) => key.push(x),
                    None => return Ok(None),
                },
                _ => {
                    return unsupported(format!(
                        "Evaluate into a RecordId of table `{}` with a key field of type {} (not pinned)",
                        t.name,
                        ty.describe()
                    ));
                }
            }
        }
        Ok(Some(key))
    }

    /// The OptionCaption of the Option field at `p` when it differs from the members, as the member list a RecordId key value
    /// carries so that its text shows the captions. None for a field without one, and for one whose captions are not known here
    /// (OptionCaptionML).
    fn option_key_captions(&self, t: &TableDef, p: usize) -> Option<std::sync::Arc<[String]>> {
        self.option_key_captions_in(t, p, false)
    }

    /// `option_key_captions`, with an OptionCaptionML read in the session language when `session_language` holds
    /// (`members_of_field_in`).
    fn option_key_captions_in(
        &self,
        t: &TableDef,
        p: usize,
        session_language: bool,
    ) -> Option<std::sync::Arc<[String]>> {
        let (_, list) = self.members_of_field_in(t, p, session_language).ok()??;
        list.iter()
            .any(|(_, name, caption)| name != caption)
            .then(|| list.into_iter().map(|(_, _, caption)| caption).collect())
    }

    /// The value of the Option key field at `p` of a composite key, read from `v` by `Evaluate` into a RecordId
    /// (corpus:"LT WC Unpinned Singles"/WC_Evaluate_RecordId_OptionKey, under languages 1033 and 1031 alike): a member name (`Invoice`, `Credit Memo`)
    /// or an ordinal (`1`; `9`, past the members, is kept and Format shows `9`) gives that member; an empty value that is not
    /// quoted gives ordinal 0 (Format shows `" "`); another text raises `'Quote' is not an option. The existing options are:
    /// <members>` with code InvalidOptionString, and Evaluate answers false.
    /// corpus:"LT Option Evaluate Captions" pins more:
    /// - corpus:"LT Option Evaluate Captions"/RecordId_OptionKeyWithCaption: with an OptionCaption the name, the caption and the ordinal all give the member,
    ///   and the error lists the captions;
    /// - corpus:"LT Option Evaluate Captions"/RecordId_OptionKeyShapes: a name in another case and blanks around the value read, a quoted `""` or `" "` gives
    ///   ordinal 0, a quoted name gives that member, `2147483647` is kept, `2147483648` and `-1` raise the error.
    ///
    /// A caption in another case, and a text that is the caption of one member and the name of another, are not pinned.
    pub(crate) fn evaluate_option_key_part(
        &mut self,
        t: &TableDef,
        p: usize,
        members: &[String],
        v: &str,
    ) -> Result<Value, Signal> {
        self.option_key_part(t, p, members, v, false)
    }

    /// `evaluate_option_key_part`; `measured`: the reader of `recordid_key_values` (corpus PR 1877), which reads an
    /// OptionCaptionML in the session language and shows its captions (format-evaluate/EvaluateRecordIdValueForms.al:1717
    /// RecordId_ValueForms_OptionCaptionML), and reads an empty value (`v` blank) as the member whose name is blank, or else
    /// fails with the error that names `v` as written (`'' is not an option`, `' ' is not an option`; :628-766, :1717-1808;
    /// RecordId_ValueForms_OptionBlank :1809).
    pub(crate) fn option_key_part(
        &mut self,
        t: &TableDef,
        p: usize,
        members: &[String],
        v: &str,
        measured: bool,
    ) -> Result<Value, Signal> {
        let refuse = |what: &str| {
            unsupported(format!(
                "Evaluate into a RecordId of table `{}` with an Option key field: {what} (not pinned)",
                t.name
            ))
        };
        let captions: Vec<String> = match self.members_of_field_in(t, p, measured)? {
            Some((_, list)) if list.len() == members.len() => list.into_iter().map(|(_, _, caption)| caption).collect(),
            Some(_) => return refuse("captions of another number than the members"),
            None => members.to_vec(),
        };
        let shown = self
            .option_key_captions_in(t, p, measured)
            .unwrap_or_else(|| std::sync::Arc::from(members));
        let value = |o: i32| Ok(Value::Option(o, shown.clone()));
        let written = v;
        let v = v.trim();
        if v.is_empty() {
            if !measured {
                return value(0);
            }
            if let Some(blank) = members.iter().position(|m| m.trim().is_empty()) {
                return value(blank as i32);
            }
            return not_an_option(written, &captions);
        }
        if v.bytes().all(|b| b.is_ascii_digit()) {
            if let Ok(n) = v.parse::<i32>() {
                return value(n);
            }
        }
        let by_name = members.iter().position(|m| m.eq_ignore_ascii_case(v));
        let by_caption = captions.iter().position(|c| c == v);
        match (by_name, by_caption) {
            (Some(a), Some(b)) if a != b => {
                return refuse("a text that is the caption of one member and the name of another");
            }
            (Some(n), _) | (None, Some(n)) => return value(n as i32),
            (None, None) => {}
        }
        if captions.iter().any(|c| c.eq_ignore_ascii_case(v)) {
            return refuse("a caption in another case");
        }
        not_an_option(v, &captions)
    }

    /// `FieldError(Field [, Text])`. With a text: `<caption> <text> in <table> <key>.`; without:
    /// `<caption> must not be <value> in <table> <key>.` The key is `Name='value'` pairs joined by
    /// commas, no colon after the table (corpus:"Probe Record Texts":
    /// Record_FieldError_Texts). The code is `NCLCSRTS:TableErrorStr`.
    fn field_error(&mut self, rec: &Rec, t: &TableDef, args: &[Value]) -> Result<Value, Signal> {
        let form = self
            .field_error_form
            .take()
            .unwrap_or(al_builtins::native::ErrorTextForm::Other);
        let pos = arg_pos(args, 0)?;
        let row = rec.borrow().fields.clone();
        let mut parts = Vec::new();
        for &i in &t.keys[0] {
            parts.push(format!(
                "{}='{}'",
                self.field_caption(t, i),
                self.message_value(&row[i])?
            ));
        }
        let key = parts.join(",");
        // FieldError(Field, ErrorInfo) raises the same text with the ErrorInfo's message, code NCLCSRTS:TableErrorStr,
        // and leaves the ErrorInfo as it was; a collectible one is collected in a collecting scope as a copy
        // that holds the full text (corpus:"PW Refused Builtins Probe"/FieldError_WithErrorInfo_TextAndCode, corpus:"PW Refused Builtins Probe"/FieldError_WithErrorInfo_FieldRef, corpus:"PW Refused Builtins Probe"/FieldError_WithErrorInfo_InCollectScope, BC 27.5).
        let mut info = None;
        // No text, an empty text and an ErrorInfo with an empty message all say what is wrong with the value: a blank Text, Code
        // (corpus:"LT FET FieldError Text"/FieldErrorBlank_NoMessage_ExcludeFlag), Date or DateTime "You must specify <field>", any other value "<field> must not be <value>" (record/testfield/
        // corpus:"LT P96 FieldError"/FieldError_NoText_Empty_Row; corpus:"LT P96 LongText"/LongText_FieldError_Message `fe_empty`).
        let mut what = match args.get(1) {
            Some(v) => match (al_builtins::native::text_of(v), al_builtins::errorinfo::message_of(v)) {
                (Some(text), _) => Some(text.into_string()),
                (None, Some(message)) => {
                    info = Some(v.clone());
                    Some(message)
                }
                _ => return unsupported("FieldError with an argument that is neither text nor an ErrorInfo"),
            },
            None => None,
        }
        .filter(|w| !w.is_empty());
        let given_text = what.is_some();
        let info_given = info.is_some();
        let blank_value = is_blank(&row[pos])?
            && matches!(
                row[pos],
                Value::Text(_) | Value::Code(_) | Value::Date(..) | Value::DateTime(_)
            );
        let full = match what.take() {
            Some(w) => format!("{} {w} in {} {key}.", self.field_caption(t, pos), self.caption(t)),
            None if blank_value => format!(
                "You must specify {} in {} {key}.",
                self.field_caption(t, pos),
                self.caption(t)
            ),
            None => format!(
                "{} must not be {} in {} {key}.",
                self.field_caption(t, pos),
                self.message_value(&row[pos])?,
                self.caption(t)
            ),
        };
        let mut info_shape = None;
        if let Some(info) = info {
            if let Some(copy) = al_builtins::errorinfo::copy_of(&info) {
                let collectible = al_builtins::errorinfo::set_message_of(&copy, &full);
                if collectible && self.collect_error(&copy) {
                    return Ok(Value::Null);
                }
                info_shape = al_builtins::errorinfo::built_of(&info).map(|built| (collectible, built));
            }
        }
        // The flag: corpus:"LT P86 Last Error"/FieldError_Exclude (no text); "You must specify" of a blank Text, Code or Date field
        // (corpus:"LT FET FieldError Text"/FieldErrorBlank_NoMessage_ExcludeFlag); a text written as a literal,
        // a local Text or Code variable or a concatenation (P86LastError.al:273, :279, FieldErrorTextVariable.al:65-82,
        // corpus:"LT FET FieldError Text"/FieldErrorBlank_TextVariable_ExcludeFlag); a global Label or TextConst (corpus:"LT Err Text Exclude Label"/ExcludeFlag_FieldErrorWithLabelAndValue,
        // corpus:"LT FETC FieldError Const"/FieldErrorTextConst_FilledAndBlank_ExcludeFlag); a blank DateTime with no text (corpus:"LT SN LET More Forms"/FieldErrorInfoAndBlankDateTime_ExcludeFlag).
        // An ErrorInfo is pinned only on a Text field that holds a value (corpus:"LT SN LET More Forms"/TryFieldErrorInfo): with a
        // message and not collectible (`ErrorInfo.Create('ErrorInfo message')`, corpus:"LT SN LET More Forms"/FieldErrorInfoAndBlankDateTime_ExcludeFlag), and with no message, collectible and
        // raised outside a collecting scope (`ErrorInfo.Create()`, corpus:"LT SN LET More Forms"/FieldErrorInfoAndBlankDateTime_ExcludeFlag). The message there is one string literal given to
        // `Create` (corpus:"LT SN LET More Forms"/TryFieldErrorInfo), and nothing is set after `Create` (corpus:"LT SN LET More Forms"/TryFieldErrorInfo). A text of another form and any other ErrorInfo are
        // not pinned.
        use al_builtins::native::ErrorTextForm;
        use al_builtins::value::ErrorInfoBuilt;
        let field = format!("{}.{}", self.caption(t), self.field_caption(t, pos));
        let filled_text = matches!(row[pos], Value::Text(_)) && !is_blank(&row[pos])?;
        let redacted = match (given_text, blank_value, info_given) {
            (false, false, false) => Some(format!("FieldError for incorrect value of {field}")),
            (false, true, false) => Some(format!("FieldError for unspecified value of {field}")),
            (true, false, true) if filled_text && info_shape == Some((false, ErrorInfoBuilt::CreateLiteral)) => {
                Some(format!("FieldError on field {field}"))
            }
            (false, false, true) if filled_text && info_shape == Some((true, ErrorInfoBuilt::CreateNoMessage)) => {
                Some(format!("FieldError for incorrect value of {field}"))
            }
            (true, _, false) => match (form, args.get(1).and_then(al_builtins::native::text_of)) {
                (ErrorTextForm::Literal | ErrorTextForm::Computed, _) => Some(format!(
                    "FieldError on field {field}, message: Use FIELDERROR with a text constant to improve Telemetry details."
                )),
                (ErrorTextForm::Constant, Some(text)) if !text.contains("\r\n") => {
                    Some(format!("FieldError on field {field}, message: {text}"))
                }
                _ => None,
            },
            _ => None,
        };
        match redacted {
            Some(r) => Err(error_redacted(full, "NCLCSRTS:TableErrorStr", r)),
            None => Err(error(full, "NCLCSRTS:TableErrorStr")),
        }
    }
}

/// Member indexes of the IsolationLevel option (`al_builtins::sysenum`, "isolationlevel").
pub(crate) const ISOLATION_READ_UNCOMMITTED: i32 = 1;
pub(crate) const ISOLATION_REPEATABLE_READ: i32 = 3;
pub(crate) const ISOLATION_UPDLOCK: i32 = 4;

/// What a table field's caption read gives for field `pos` (see `Session::field_caption_written`).
pub(crate) enum WrittenCaption {
    /// The caption, as written.
    Text(String),
    /// A literal CaptionClass the platform translates (`Session::caption_class_translate`).
    Class(String),
    /// The CaptionClass expression, which runs with the record.
    Expr(String),
}

/// What a CaptionClass expression's result reads as (the file header of corpus:"LT QD CaptionClass Areas").
pub(crate) enum ExprCaption {
    /// An empty result and `3,`: the field's Caption on a table read (Expressions_FieldCaption `exprEmpty`, `expr3`), the empty
    /// text on a page control (Page_ControlCaptions `exprEmpty`, `expr3`).
    FieldCaption,
    /// `3,<text>`: <text> (pages/extensions/TableExtCaptionClass.al:124-149).
    Text(String),
    /// A numeric area other than 3, or an empty one: the platform translates it as a literal ('2,0,x', '5,3,', '9,x', '2,x',
    /// '101,0,..', '1,1,1', QdCaptionClassAreas.al:262-296).
    Translate,
    /// A text with no comma, or with an area that is not a number: the caption is the text as it is
    /// (`Session::expression_plain_caption`).
    Plain,
}

/// The reading of a CaptionClass expression's result `class`.
pub(crate) fn expression_class(class: &str) -> ExprCaption {
    match class.split_once(',') {
        _ if class.is_empty() => ExprCaption::FieldCaption,
        Some(("3", "")) => ExprCaption::FieldCaption,
        Some(("3", rest)) => ExprCaption::Text(rest.to_string()),
        Some((area, _)) if area.is_empty() || area.trim().parse::<u32>().is_ok() => ExprCaption::Translate,
        _ => ExprCaption::Plain,
    }
}

/// `--tdd` (ADR-051 decision 10): a text longer than the declared length of stub field `f` is refused, as the real
/// length is not known yet (`al_ir::Field::tdd_length_unknown`); the made-up overflow error would be a guess.
pub(crate) fn tdd_fits(f: &al_ir::Field, v: &Value) -> Result<(), Signal> {
    let Some(why) = &f.tdd_length_unknown else {
        return Ok(());
    };
    let (RtType::Text(Some(max)) | RtType::Code(Some(max))) = f.ty else {
        return Ok(());
    };
    match v {
        Value::Text(s) | Value::Code(s) if Value::text_len(s) > max as usize => Err(Signal::unsupported(why.clone())),
        _ => Ok(()),
    }
}

/// One `TransferFields` call, as the move of each field reads it.
#[derive(Clone, Copy)]
struct TransferCall<'a> {
    rec: &'a Rec,
    src: &'a Rec,
    t: &'a TableDef,
    from: &'a TableDef,
    src_fields: &'a [Value],
    src_table: usize,
    args: &'a [Value],
    holder: crate::blob_transfer::Holder,
    skip_mismatch: bool,
    /// InitPrimaryKeyFields.
    init_pk: bool,
    /// The two tables belong to different apps.
    cross_app: bool,
}

/// The apps of the two tables and of the two fields of one field move of TransferFields.
#[derive(Clone, Copy)]
struct TransferApps<'a> {
    /// The two tables are of one app, and that app declares both fields.
    one: bool,
    /// The target table's app depends on the source table's app, and the app that declares the target field depends on
    /// the app that declares the source field.
    target_depends_on_source: &'a dyn Fn() -> bool,
}

/// The assumption entry under which TransferFields leaves the target field as it was, with a field declared ObsoleteState =
/// Removed (`(source removed, target removed)`), or `None` for a cell no probe measured. Each cell is the type pair (with its Code lengths, Option members or Enum) and its SkipFieldsNotMatchingType
/// and InitPrimaryKeyFields, as measured, identical on BC 27.5, 28.5 and 29.0: nothing raises and the field keeps its value.
fn removed_pair_measured(
    removed: (bool, bool),
    (from, to): (&RtType, &RtType),
    args: (bool, bool),
    apps: TransferApps<'_>,
    measured_enum: impl Fn(u32) -> bool,
) -> Option<Assumption> {
    let one_app = apps.one;
    if one_app && removed_pair_pr1486(removed, from, to, args) {
        Some(Assumption::TransferFieldsRemovedField)
    } else if one_app && removed == (true, false) && removed_source_pr1743(from, to, args, measured_enum) {
        Some(Assumption::TransferFieldsRemovedSource)
    } else if removed == (true, false) && removed_source_pr1796(from, to, args, apps) {
        Some(Assumption::TransferFieldsRemovedSourceOtherApp)
    } else {
        None
    }
}

/// The cells corpus PR 1796 measured with a removed Boolean source field and a live target field
/// (record/transferfields-cross-app/TransferFieldsRemovedCrossApp.al on corpus master, assumption
/// transferfields-removed-source-other-app). `(Skip, InitPk)` as measured: default (false, true), InitPk false (false, false),
/// both true (true, true). The cells main skips without the removed field deciding (another kind of field across apps,
/// SkipFieldsNotMatchingType true) and the cells of PR 1486 and PR 1743 (Boolean into Integer in one app) are not listed.
fn removed_source_pr1796(from: &RtType, to: &RtType, args: (bool, bool), apps: TransferApps<'_>) -> bool {
    use RtType as T;
    match (from, to) {
        // Into a Boolean. One app: :604-616. The target's app depends on the source's: a table :562-574, a temporary
        // record :716-728, a removed field of a table extension :688-700.
        (T::Boolean, T::Boolean) => {
            matches!(args, (false, true) | (false, false) | (true, true))
                && (apps.one || (apps.target_depends_on_source)())
        }
        // One app, into a Code[5] (:632-644); with SkipFieldsNotMatchingType true main skips the field.
        (T::Boolean, T::Code(Some(5))) => apps.one && matches!(args, (false, true) | (false, false)),
        _ => false,
    }
}

/// The cells corpus PR 1486 measured (record/TransferFieldsRemovedField.al on corpus master d66ff75b).
fn removed_pair_pr1486(
    (source_removed, target_removed): (bool, bool),
    from: &RtType,
    to: &RtType,
    (skip, init_pk): (bool, bool),
) -> bool {
    use RtType as T;
    match (source_removed, target_removed) {
        // A removed target field: Boolean into Code[5], any Skip, InitPk true (:428, :468) and false (:448, :488), two table
        // extension fields :870-891; Integer into Integer, Skip false, InitPk true (:508) and false (:528); Text into Integer,
        // InitPk true, Skip false and true (:548, :568); Code[20] into Code[5], InitPk true, a value that fits and one too
        // long (:588, :608, :629).
        (false, true) => matches!(
            (from, to, skip, init_pk),
            (T::Boolean, T::Code(Some(5)), _, _)
                | (T::Integer, T::Integer, false, _)
                | (T::Text(_), T::Integer, _, true)
                | (T::Code(Some(20)), T::Code(Some(5)), _, true)
        ),
        // Both removed: Boolean into Code[5], InitPk true (:650, :670, :690).
        (true, true) => matches!((from, to, init_pk), (T::Boolean, T::Code(Some(5)), true)),
        // A removed source field: Boolean into a live Integer, InitPk true, or false with Skip true (:710, :733, :756);
        // Integer into a live Integer, InitPk true (:779, :802).
        (true, false) => matches!(
            (from, to, skip, init_pk),
            (T::Boolean, T::Integer, _, true)
                | (T::Boolean, T::Integer, true, false)
                | (T::Integer, T::Integer, _, true)
        ),
        (false, false) => false,
    }
}

/// The cells corpus PR 1743 measured with a removed source field and a live target field
/// (record/TransferFieldsRemovedOption.al, assumption transferfields-removed-source). `(Skip, InitPk)` as measured:
/// default (false, true), InitPk false (false, false), Skip (true, true), both (true, false).
fn removed_source_pr1743(
    from: &RtType,
    to: &RtType,
    (skip, init_pk): (bool, bool),
    measured_enum: impl Fn(u32) -> bool,
) -> bool {
    use RtType as T;
    let args = (skip, init_pk);
    match (from, to) {
        // The same members: every form (:347, :374, :401, :428, :455, :482).
        (T::Option(a), T::Option(b)) if a[..] == b[..] => true,
        // The source's members and one more: default, InitPk false, both (:509, :533, :557).
        (T::Option(a), T::Option(b)) if b.len() == a.len() + 1 && b[..a.len()] == a[..] => {
            matches!(args, (false, true) | (false, false) | (true, false))
        }
        // As many members, the first the same and every other of a name the source lacks (`None,Alpha,Beta` into
        // `None,Red,Blue`): default, InitPk false (:820, :844).
        (T::Option(a), T::Option(b)) if b.len() == a.len() && a.first() == b.first() && new_names(a, &b[1..]) => {
            matches!(args, (false, true) | (false, false))
        }
        // Into a Code[10]: default, InitPk false, both (:868, :892, :916).
        (T::Option(_), T::Code(Some(10))) => matches!(args, (false, true) | (false, false) | (true, false)),
        // The same Enum, as the probe's (`closed_own_enum`): every form (next to the Option, :347, :374, :401, :428;
        // alone, :766, :793).
        (T::Enum(a), T::Enum(b)) => a == b && measured_enum(*a),
        // Integer into Integer (:581) and Boolean into Integer (:605), InitPk false.
        (T::Integer | T::Boolean, T::Integer) => args == (false, false),
        _ => false,
    }
}

/// Whether each of `names` matches no member of `members` (names compare without case).
fn new_names(members: &[String], names: &[String]) -> bool {
    names
        .iter()
        .all(|n| members.iter().filter(|m| m.eq_ignore_ascii_case(n)).count() == 0)
}

/// The enum facts of PR 1743's "TFO Kind" (TransferFieldsRemovedOption.al:16-18): declared `Extensible = false`, of the
/// tables' app `app`, and no enumextension of the run extends it.
fn closed_own_enum(objects: &al_ir::Objects, e: u32, app: u32) -> bool {
    let head = &objects.heads()[e as usize];
    let extensible = head
        .properties
        .iter()
        .find(|(n, _)| n.eq_ignore_ascii_case("Extensible"));
    extensible.map(|(_, v)| v.trim().to_ascii_lowercase()) == Some("false".into())
        && head.app == app
        && !objects.enum_extended(e as usize)
}

/// The error of an Option key value `v` that is no member: `'<v>' is not an option. The existing options are: <captions>`
/// with code InvalidOptionString (corpus:"LT WC Unpinned Singles"/WC_Evaluate_RecordId_OptionKey).
fn not_an_option(v: &str, captions: &[String]) -> Result<Value, Signal> {
    al_builtins::native::raise(
        format!(
            "'{v}' is not an option. The existing options are: {}",
            captions.join(",")
        ),
        "InvalidOptionString",
    )
}
