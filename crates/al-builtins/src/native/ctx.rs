use super::*;

/// An app's name and its packaged resources (name relative to the resource folder, content).
pub type AppResources = (String, Vec<(String, Vec<u8>)>);

/// What `NavApp.GetModuleInfo` finds.
pub enum ModuleLookup {
    Found(crate::value::ModuleInfoState),
    /// No app of the workspace has this id and none of its manifests names it.
    NotInstalled,
    /// An app a manifest names as a dependency, which is not part of the workspace.
    OutsideWorkspace,
}

/// The translation file that changes the captions of an enum under [`Ctx::enum_source_captions`].
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum EnumCaptionFile {
    /// Only the en-US file: no file of the language in force has a unit for a value.
    EnUsOnly,
    /// A file of the language in force, for an enum whose values all declare a `Caption` and none a `CaptionML`.
    OfLanguage,
    /// Any other enum.
    Other,
}

/// What a codeunit id names, for `ErrorInfo.AddAction` (`errorinfo::add_action`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum CodeunitShape {
    /// No codeunit of the program has this id.
    Missing,
    /// A compiled codeunit that declares no `Subtype`, with both an `OnRun` trigger and `TableNo` (`on_run`) or neither.
    Normal { on_run: bool },
    /// A compiled codeunit that declares no `Subtype`, with `OnRun` or `TableNo` and not the other.
    OnRunOrTableNo,
    /// A compiled codeunit that declares `Subtype = Test`.
    Test,
    /// Any other codeunit, and why it is not `Normal`: it declares another `Subtype` (also `Normal`), it sets
    /// `SingleInstance`, `EventSubscriberInstance` or `Access = Internal`, or it is a dependency shell that was not compiled.
    Other(&'static str),
}

/// Whether a codeunit declares a procedure of a name, for `ErrorInfo.AddAction` (`errorinfo::add_action`).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum ProcedureLookup {
    /// Not known: no compiled codeunit has this id (a missing id, a dependency shell that was not compiled), or the session
    /// knows no program.
    Unknown,
    /// The compiled codeunit declares a procedure (not a trigger) of that name, in any letter case.
    Declared,
    /// The compiled codeunit declares no procedure of that name; `own_app`: it is a codeunit of the app under test.
    NotDeclared { own_app: bool },
}

/// A procedure of a codeunit as declared, for `ErrorInfo.AddAction` (`errorinfo::add_action`).
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct DeclaredProcedure {
    pub name: String,
    pub signature: Signature,
}

/// The parameters a routine declares, as far as `ErrorInfo.AddAction` looks at them.
#[derive(Clone, PartialEq, Eq, Default, Debug, serde::Serialize, serde::Deserialize)]
pub enum Signature {
    NoParameter,
    One(DeclaredParameter),
    /// More than one parameter, a `local` procedure or a trigger.
    #[default]
    Other,
}

/// The type of a parameter as its source names it. It does not depend on whether the runner compiled the procedure.
#[derive(Clone, PartialEq, Eq, Debug, serde::Serialize, serde::Deserialize)]
pub struct DeclaredParameter {
    /// `Text`, `Record`, `ObjectType`, ... without length, object name or members; of an array the type of its elements.
    pub type_name: String,
    pub array: bool,
}

impl CodeunitShape {
    /// What a session that knows no program answers (the default of `Ctx::codeunit_shape`).
    pub const UNKNOWN: Self = Self::Other("no program in this session");
}

/// What builtins need from the running session.
/// A request an `HttpClient` call sends, as a `[HttpClientHandler]` sees it (ADR-027 section 5).
#[derive(Debug, Clone)]
pub struct HttpOutgoing {
    /// `GET`, `POST`, `PUT`, `DELETE`, `PATCH`, `HEAD` or the request's own method, upper case.
    pub method: String,
    /// The absolute uri in its normal form; for a relative path with no base address (or a request with no uri) the path as
    /// written, which only a request that no handler sees can carry (corpus:"LT P168 Http Relative Path").
    pub url: String,
    pub has_secret_uri: bool,
    /// The uri came from joining a path to the client's base address in a form the corpus does not pin (registry entry
    /// http-relative-request-path).
    pub unpinned_join: bool,
    /// The client had `UseServerCertificateValidation` called on it: what the setting does to a request no
    /// `[HttpClientHandler]` answers is not pinned.
    pub cert_validation_set: bool,
    /// The last `UseServerCertificateValidation` of the client was `false`.
    pub cert_validation_off: bool,
    /// The client had Windows authentication set: a request no `[HttpClientHandler]` answers is not pinned.
    pub windows_auth_set: bool,
}

/// A table as `Evaluate` into a TableFilter reads it (see [`Ctx::table_filter_table`]).
pub struct TableFilterTable {
    pub name: String,
    /// The caption the FieldNotFound error names the table by.
    pub caption: String,
    /// `caption` is a CaptionML entry the runner serves under the assumption tablefilter-name-forms.
    pub caption_assumed: bool,
    pub fields: Vec<TableFilterField>,
}

/// What the context finds for the table part of a TableFilter text (see [`Ctx::table_filter_table`]).
pub enum TableFilterLookup {
    Table(TableFilterTable),
    /// No table has that name or number.
    NoTable,
    /// Main's error text stays: the table found is one the run did not compile (a dependency table nothing reached), or two
    /// tables have that name or number (not measured).
    KeepMain,
}

/// Whether a TableFilter table part is a number in form: an optional sign, then ASCII digits, also more than any integer
/// holds. The name stages past the exact name do not read such a text (main's result stays for it).
pub fn table_filter_number_text(text: &str) -> bool {
    let digits = text.strip_prefix(['+', '-']).unwrap_or(text);
    !digits.is_empty() && digits.bytes().all(|b| b.is_ascii_digit())
}

/// How a TableFilter text names a table or field name, compared with Unicode case rules (corpus PR 1890,
/// format-evaluate/tablefilter-neutral/TableFilterNameResolveR1.al:465 Unicode_TableNames, :512 Unicode_FieldNames, :549
/// Unicode_TableNames_Deu: `ärger` finds `Ärger A`, `ØRE B` finds `øre B`, `FAẞ`, `faß` and `FASS` find `Faß A`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum NameMatch {
    Equal,
    Prefix,
}

/// `text` against `name`: equal or a prefix after case folding (ASCII and the Latin-1 letters by their lowercase, `ß` and `ẞ`
/// as `ss`), `None` for no match, an empty text, a character outside those the probe measured, or a prefix that ends inside
/// the `ss` of a `ß` (not measured).
pub fn table_filter_name_match(name: &str, text: &str) -> Option<NameMatch> {
    let (name, text) = (folded(name)?, folded(text)?);
    if text.is_empty() || text.len() > name.len() || name.iter().zip(&text).any(|(a, b)| a.0 != b.0) {
        return None;
    }
    if text.len() == name.len() {
        return Some(NameMatch::Equal);
    }
    name[text.len() - 1].1.then_some(NameMatch::Prefix)
}

/// The folded characters of `s`, each with whether it ends a character of `s`.
fn folded(s: &str) -> Option<Vec<(char, bool)>> {
    let mut out = Vec::with_capacity(s.len());
    for ch in s.chars() {
        match ch {
            'ß' | '\u{1E9E}' => out.extend([('s', false), ('s', true)]),
            c if c.is_ascii() => out.push((c.to_ascii_lowercase(), true)),
            '\u{C0}'..='\u{FF}' if ch != '×' && ch != '÷' => out.push((ch.to_lowercase().next()?, true)),
            _ => return None,
        }
    }
    Some(out)
}

/// A member of an Option or Enum field: (ordinal, name, caption).
pub type FieldMember = (i32, String, String);

/// A field of a [`TableFilterTable`].
pub struct TableFilterField {
    pub number: u32,
    pub name: String,
    /// Its caption, or why reading it is refused.
    pub caption: Result<String, String>,
    /// For a field whose caption is a literal CaptionClass (`caption` is refused): its declared caption (the Caption property,
    /// else the English CaptionML, else its name), which the virtual Field table gives as its "Field Caption".
    pub class_caption: Option<String>,
    /// The field declares a CaptionClass property (also one whose caption the runner reads, like `'3,<text>'`).
    pub declares_caption_class: bool,
    /// The text a declared CaptionClass resolves to, when the runner reads it as a text (`'3,Cls Cap'` gives `Cls Cap`).
    pub class_text: Option<String>,
    /// `caption` is served under an assumption (tablefilter-name-forms, for a CaptionML entry and for
    /// the declared caption of a CaptionClass field); marked when the field is the one found.
    pub caption_assumed: Option<crate::assumptions::Assumption>,
    /// Where a name or caption prefix puts the field: (field class, table extension, position). See `table_filter_names`.
    pub order: (u8, u32, u32),
    /// `Enabled = false`: found by its number only.
    pub disabled: bool,
    pub ty: crate::value::RtType,
    /// An Option or Enum field's members as (ordinal, name, caption), or why reading them is refused; `Ok(None)` for other
    /// fields.
    pub options: Result<Option<Vec<FieldMember>>, String>,
}

/// The field an `Evaluate` into a `FieldRef` writes (see [`Ctx::evaluate_field_target`]).
pub struct FieldTarget {
    pub rec: std::rc::Rc<std::cell::RefCell<crate::value::RecordState>>,
    pub pos: usize,
    pub ty: crate::value::RtType,
    pub option_caption: bool,
    /// The captions of an Option field that declares an OptionCaption (not OptionCaptionML), as a comma list in member order.
    pub option_captions: Option<String>,
}

/// The bytes `File.Open` opens and the placeholder mark they open with ([`Ctx::fs_read_to_open`]).
pub type OpenedFile = (Vec<u8>, Option<std::sync::Arc<str>>);

/// What al-runner answers to `Session.ApplicationIdentifier()`
/// (corpus:"Probe Environment Contracts"/SystemFunctions_Answers, at the pin).
pub const DEFAULT_APPLICATION_IDENTIFIER: &str = "NAV";

pub trait Ctx: FormatCtx {
    /// Whether `OutStream.Write` checks the range of a Decimal where the code runs now (assumption `stored-decimal-range`).
    fn stored_decimals_checked(&self) -> bool {
        true
    }

    /// Gives `request` to the running test's `[HttpClientHandler]` and answers the response it filled; raises the
    /// policy error without one. No request ever reaches a network.
    fn http_send(&mut self, _request: HttpOutgoing) -> Result<crate::value::TestHttpResponseState, Signal> {
        Err(Signal::Unsupported("an HttpClient call needs a session".into()))
    }

    /// Refuses a read of a text of the app with id `app` (`what`, for the reason) that a translation file of the app could
    /// change in the language in force (ADR-053 step 1, `System.TranslatedText#1`). A context without a program has none.
    fn translated_app_read(&self, app: &str, what: &str) -> Result<(), Signal> {
        let _ = (app, what);
        Ok(())
    }

    /// The text of the Label of the app with id `app` whose XLIFF unit is `xliff`, in the language in force (ADR-053 step 2,
    /// `System.TranslatedText#1` with an id): `None` keeps the source text. A context without a program has none.
    fn translated_app_text(&self, app: &str, what: &str, xliff: &str) -> Result<Option<String>, Signal> {
        let _ = (app, what, xliff);
        Ok(None)
    }

    /// The OptionCaption list of field `field` of table `table` in the language in force, when a translation file gives one
    /// (ADR-053 step 2); `None` keeps the source captions. A context without a program has none.
    fn translated_option_caption(&self, table: i32, field: i32) -> Result<Option<String>, Signal> {
        let _ = (table, field);
        Ok(None)
    }

    /// The captions of the Option field `field` of table `table` a reader sees in the language in force
    /// (`conv::option_field_variant`); `None` keeps what the value was read with. A context without a program has none.
    fn option_captions_in_force(
        &self,
        table: i32,
        field: i32,
    ) -> Result<Option<crate::conv::option_field_variant::CaptionsInForce>, Signal> {
        let _ = (table, field);
        Ok(None)
    }

    /// `Error` with a text is about to raise: a context may refuse it where the error is not measured (al-vm, a CaptionClass
    /// run of a page). A context without pages lets it raise.
    fn error_text_raise(&self) -> Result<(), Signal> {
        Ok(())
    }

    /// The code that raises runs directly in the body of a TryFunction whose result its caller uses (and no `asserterror` body
    /// is running): that TryFunction catches the error. A context without TryFunctions answers `false`.
    fn raised_in_own_used_try(&self) -> bool {
        false
    }

    fn last_error(&self) -> AlError;
    /// The code runs in a session that started with no error and has had none since, a page background task's worker
    /// (`GetLastErrorObject` answers null there); a context that does not know answers `false`.
    fn session_without_error(&self) -> bool {
        false
    }
    fn set_last_error(&mut self, e: AlError);
    /// Adds `a` to the marks the readers of the last error set (`AlError::read_hits`). The error stays as it is and nothing is
    /// caught; a context that counts caught errors in [`Ctx::set_last_error`] sets the mark itself.
    fn mark_last_error(&mut self, a: crate::assumptions::Assumption) {
        let mut e = self.last_error();
        e.read_hits = e.read_hits.with(a);
        self.set_last_error(e);
    }
    /// Whether the run has the newer behaviour of `gate` (ADR-015 3.4); a context with no target has every gate.
    fn gate(&self, _gate: al_version::Gate) -> bool {
        true
    }
    /// Whether the run's major is one the assumption entries measured (each supported major); a context with no target
    /// answers yes, as the VM does.
    fn supported_major(&self) -> bool {
        true
    }
    /// `al_version::http_handler_response_measured` for the run's target.
    fn http_handler_response_measured(&self) -> bool {
        true
    }
    /// `al_version::media_image_mime_validated` for the run's target (`crate::assumptions::inherited_in`: a major that inherits the
    /// answer marks this read): whether an `image/*` MIME type makes `ImportStream` load the bytes as a picture. A context other
    /// than a session does not validate.
    fn media_image_mime_validated(&self) -> bool {
        false
    }
    /// `media::measured_jpeg_logo` for the run's target: which logo of open corpus PR 1594 `bytes` is, on a major it measured.
    /// A context other than a session knows none.
    fn measured_jpeg_logo(&self, _bytes: &[u8]) -> Option<crate::media::MeasuredJpegLogo> {
        None
    }
    /// Record methods (`Record.Insert`, ...) need the store, triggers and
    /// table metadata: the VM implements them. `method` is the catalog name.
    fn record(
        &mut self,
        op: crate::record_op::RecordOp,
        rec: Option<&mut Value>,
        args: &mut [Value],
    ) -> Result<Value, Signal>;
    /// `Record.FieldError(Field, Text)` with the form its text is written in (the flag's text depends on it).
    fn field_error_with_form(
        &mut self,
        rec: Option<&mut Value>,
        args: &mut [Value],
        form: ErrorTextForm,
    ) -> Result<Value, Signal> {
        let _ = form;
        self.record(crate::record_op::RecordOp::FieldError, rec, args)
    }
    /// `Record.Validate(Field, V)` with `V` written as a Variant (lowering picks `Record.ValidateVariant#1`): the value converts
    /// into the field as `FieldRef.Validate` converts it.
    fn record_validate_variant(&mut self, rec: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
        self.record(crate::record_op::RecordOp::Validate, rec, args)
    }
    /// `Record.SetRange(Field, V)` with `V` written as a Variant (lowering picks `Record.SetRangeVariant#1`): a value of another
    /// type than the field's converts as al-vm `setrange_convert` says.
    fn record_setrange_variant(&mut self, rec: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
        self.record(crate::record_op::RecordOp::SetRange, rec, args)
    }
    /// `Record.SetRange(Field, FR.Value())` (lowering picks `Record.SetRangeFieldRefValue#1`): the same.
    fn record_setrange_fieldref_value(&mut self, rec: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
        self.record(crate::record_op::RecordOp::SetRange, rec, args)
    }
    /// `Record.SetRange(Field, V, FR.Value())` (lowering picks `Record.SetRangeVariantFieldRefValue#1`): the same.
    fn record_setrange_variant_fieldref_value(
        &mut self,
        rec: Option<&mut Value>,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        self.record(crate::record_op::RecordOp::SetRange, rec, args)
    }
    /// `Record.SetFilter(Field, Text, V, ...)` with every value written as a Variant (lowering picks
    /// `Record.SetFilterVariant#1`): the same.
    fn record_setfilter_variant(&mut self, rec: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
        self.record(crate::record_op::RecordOp::SetFilter, rec, args)
    }
    /// `Record.SetRange(Field, X)` with `X` a Text, Code or Label (lowering picks `Record.SetRangeText#1`): the same.
    fn record_setrange_text(&mut self, rec: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
        self.record(crate::record_op::RecordOp::SetRange, rec, args)
    }
    /// `Record.SetFilter(Field, Text, X)` with `X` a Text, Code or Label (lowering picks `Record.SetFilterText#1`): the same.
    fn record_setfilter_text(&mut self, rec: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
        self.record(crate::record_op::RecordOp::SetFilter, rec, args)
    }
    /// `Record.SetFilter(Field, Text, FR.Value())` (lowering picks `Record.SetFilterFieldRefValue#1`): the same.
    fn record_setfilter_fieldref_value(
        &mut self,
        rec: Option<&mut Value>,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        self.record(crate::record_op::RecordOp::SetFilter, rec, args)
    }
    /// `TestPage` / `TestField` / `TestAction` methods: the VM's test client
    /// implements them (ADR-012). `method` is `Receiver.Name`.
    fn page(
        &mut self,
        method: crate::page_op::PageOp,
        _recv: Option<&mut Value>,
        _args: &mut [Value],
    ) -> Result<Value, Signal> {
        Err(Signal::unsupported(format!("{method} needs a page runtime")))
    }

    /// Set around a `TestField.SetValue` whose argument is written as a Variant (lowering picks
    /// `TestField.SetValueVariant#1`): BC reads a Text inside a Variant differently on an Enum or Option control.
    fn set_value_from_variant(&mut self, _on: bool) {}

    /// Set around a call lowering picked by the written type of its argument (`fieldref_variant_cells::WrittenArg`), `None`
    /// after it: read by `fieldref_variant_cells::integer_into_date_field` (through al-vm `fieldref_value_into`).
    fn set_written_arg(&mut self, _w: Option<crate::fieldref_variant_cells::WrittenArg>) {}

    /// `Query` variable methods: the VM executes the query (`al-vm/src/queries.rs`).
    /// `method` is the catalog name (`Open`, `SetRange`, ...).
    fn query(&mut self, method: &str, _recv: Option<&mut Value>, _args: &mut [Value]) -> Result<Value, Signal> {
        Err(Signal::unsupported(format!("Query.{method} needs a query runtime")))
    }

    /// A `MediaSet` import made `member` of `set`: a session `StartSession` started that fails later takes it out.
    fn note_media_set_import(&mut self, _set: [u8; 16], _member: [u8; 16]) {}

    /// `RecordRef`, `FieldRef` and `KeyRef` methods need the table schema and
    /// the store, like record methods. `id` is the catalog overload id
    /// (`RecordRef.Open#2`); the VM resolves it to the method.
    fn ref_op(&mut self, id: &str, _receiver: Option<&mut Value>, _args: &mut [Value]) -> Result<Value, Signal> {
        Err(Signal::unsupported(format!("builtin {id}")))
    }
    /// Today's day number (1 = 0001-01-01) on the host's clock; `None` where there is no host.
    fn today_day(&self) -> Option<i32> {
        None
    }
    /// `CodeCoverageRefresh()`: writes what was recorded into the Code Coverage tables.
    fn code_coverage_refresh(&mut self) -> Result<(), Signal> {
        Ok(())
    }
    /// The session's work date as a day number; `None` where there is no host.
    fn work_date_day(&self) -> Option<i32> {
        None
    }
    /// The host clock in milliseconds since the Unix epoch; `None` where there is no host.
    fn now_unix_millis(&self) -> Option<i64> {
        None
    }
    /// Whether an xRec handle that AL code can still see holds the Blob buffer `b` (a `Clear` of it then gives Rec a new
    /// buffer instead of emptying the shared one, `native::values::clear`).
    fn xrec_holds_blob(&self, _b: &crate::stream::BlobRef) -> bool {
        false
    }
    /// `Clear` of a TestPage or Page variable: the fresh, closed page of the same object the variable holds afterwards. A
    /// page that is open or waits for `Trap()` is closed first without running anything and loses its trap, or the shapes
    /// that are not pinned are refused (al-vm `pages/clear_test_page.rs`). The page state belongs to the VM (ADR-072
    /// decision 3): a context without a page client refuses.
    fn clear_test_page(
        &mut self,
        _page: &crate::page_handle::PageHandle,
    ) -> Result<crate::page_handle::PageHandle, Signal> {
        Err(Signal::Unsupported(
            "Clear of a TestPage that is open, trapping or a part (not pinned)".into(),
        ))
    }
    /// `Format` of a record variable, a `RecordRef` or a `FieldRef` (standard format 0): needs the
    /// table's fields. `None` where the context has no program.
    fn format_composite(&mut self, _v: &Value) -> Option<Result<String, Signal>> {
        None
    }
    /// `Format` of a `FieldRef` with standard format 1, 2 or 9 is about to read the field's value: the context refuses a read
    /// `Format` may not make there.
    fn format_fieldref_read(&mut self, _fr: &Value) -> Result<(), Signal> {
        Ok(())
    }
    /// `Format` of a `DotNet` object or enum: its `ToString()` (ADR-024). `None` where the context
    /// has no .NET host.
    fn format_dotnet(&mut self, _v: &Value) -> Option<Result<String, Signal>> {
        None
    }
    /// The places `min:max` the AutoFormat of the field numbered `field_no` of `record` gives (its AutoFormatExpression evaluated with the
    /// record as Rec), for `Format` in code; for AutoFormatType 11 the format string. Refused where the context has no session.
    fn auto_format_field_places(&mut self, _record: &Value, _field_no: usize) -> Result<String, Signal> {
        Err(Signal::Unsupported(
            "Format of a field with an AutoFormatExpression outside a session".into(),
        ))
    }
    /// The field's AutoFormatExpression procedure in the last [`Ctx::auto_format_field_places`]: `None` when it did not run,
    /// else whether it returned (`false`: it stopped in an error or a refusal).
    fn auto_format_procedure_returned(&self) -> Option<bool> {
        None
    }
    /// Why `Format` in code of a Decimal field of AutoFormatType `kind` is refused while a subscriber could write the AutoFormat
    /// result (al-vm `auto_format_writer`); `None` where the context has no session.
    fn auto_format_writer_refusal(&self, _kind: &str) -> Option<String> {
        None
    }
    /// `CopyStream` where one side is a `DotNet` stream (ADR-024). `None` where the context has no
    /// .NET host.
    fn copy_stream_dotnet(&mut self, _out: &Value, _src: &Value, _count: Option<i64>) -> Option<Result<(), Signal>> {
        None
    }
    /// The member names of an Option that shows `shown`, the captions of the record field its variable is (a subscriber's
    /// parameter without members). `None` for every other member list.
    fn option_names_behind(&self, _shown: &std::sync::Arc<[String]>) -> Option<std::sync::Arc<[String]>> {
        None
    }
    /// `Evaluate(RecordId, Text)`: the RecordId the text names (a table name, then `:` and the key), `Ok(None)` where no table
    /// is named or the key is not a value of its type. `None` where the context has no program.
    fn evaluate_record_id(
        &mut self,
        _text: &str,
        _number: i64,
    ) -> Option<Result<Option<crate::value::LibraryValue>, Signal>> {
        None
    }
    /// [`Ctx::evaluate_record_id`] into a RecordId variable of the routine's `var` section or `var` parameter
    /// (`System.EvaluateLocalVariable#1`), where a table number may stand in place of the name (corpus PR 1863).
    fn evaluate_record_id_variable(
        &mut self,
        text: &str,
        number: i64,
    ) -> Option<Result<Option<crate::value::LibraryValue>, Signal>> {
        self.evaluate_record_id(text, number)
    }
    /// `Evaluate` into a TableFilter: the table `table` names (its name in any casing, a prefix of it, or its number), with its fields.
    /// `None` where the context has no program.
    fn table_filter_table(&mut self, _table: &str) -> Option<Result<TableFilterLookup, Signal>> {
        None
    }
    /// The field a `FieldRef` stands on, for `Evaluate` into it: its record buffer, position, declared type and whether the field
    /// declares an OptionCaption. `None` where the context has no program or `v` is no assigned `FieldRef`.
    fn evaluate_field_target(&mut self, _v: &Value) -> Option<Result<FieldTarget, Signal>> {
        None
    }
    /// The declared values of enum object `id` as (ordinal, name), for a lookup by one of them: their order
    /// is not the one AL sees ([`Self::enum_member_list`]). `None` when the context has no program.
    fn enum_members(&self, _id: u32) -> Option<Vec<(i32, String)>> {
        None
    }
    /// [`Self::enum_members`] in the order AL sees the list in.
    fn enum_member_list(&self, id: u32) -> Option<Vec<(i32, String)>> {
        self.enum_members(id)
    }
    /// Whether an enumextension of the program extends enum object `id`.
    fn enum_extended(&self, _id: u32) -> bool {
        false
    }
    /// The captions the values of enum object `id` declare, as (ordinal, caption).
    fn enum_captions(&self, _id: u32) -> Vec<(i32, String)> {
        Vec::new()
    }
    /// The declared (source) captions of enum `id` when [`Self::enum_captions`] gives translated ones in the language in
    /// force (ADR-053 step 2); `None` when they are the source captions.
    fn enum_source_captions(&self, _id: u32) -> Option<Vec<(i32, String)>> {
        None
    }
    /// Which translation file changes the captions of enum `id`, where [`Self::enum_source_captions`] is `Some`.
    fn enum_caption_file(&self, _id: u32) -> EnumCaptionFile {
        EnumCaptionFile::Other
    }
    /// The caption that a file of the language in force gives value `ordinal` of enum `id`, without the en-US file; `None`
    /// when none does.
    fn enum_caption_of_language(&self, _id: u32, _ordinal: i32) -> Option<String> {
        None
    }
    /// Builtins that read or change session state (number sequences, the transaction state): the
    /// VM implements them. `id` is the catalog overload id (`NumberSequence.Next#1`); `args` holds
    /// the call's arguments, with `var` parameters written back in place.
    fn session_op(&mut self, id: crate::builtin_id::BuiltinId, _args: &mut [Value]) -> Result<Value, Signal> {
        Err(Signal::unsupported(format!("builtin {id} needs a session")))
    }
    /// The language of the text of a refused mocked HTTP status, the only text measured for this rule: the `GlobalLanguage(n)` of the calls that still run, which is not always
    /// what `GlobalLanguage()` answers. `None` where it is not known. English where the context has no session.
    fn platform_text_language(&self) -> Option<i32> {
        Some(1033)
    }
    /// The language id, locale id and Windows time zone name of the running session. `None` where the context has no host.
    fn session_locale(&self) -> Option<(i32, i32, String)> {
        None
    }
    /// `GetLastErrorText(true)` reads the error `_e`.
    fn redacted_text_read(&self, _e: &AlError) -> Result<(), Signal> {
        Ok(())
    }
    /// The same three values as `SessionSettings.Init` reads them: from the session user's User Personalization row
    /// where that is measured, else the running session's.
    fn session_settings_locale(&self) -> Option<(i32, i32, String)> {
        self.session_locale()
    }
    /// The profile id, the profile's app id and the company of the session user's User Personalization row, which
    /// `SessionSettings.Init` reads (corpus:"W6 User Personalization"). `None` where the context has none.
    fn session_profile(&self) -> Option<(String, [u8; 16], String)> {
        None
    }
    /// The app of the routine `depth` frames out on the call stack: 0 is the routine that runs the
    /// builtin, 1 its caller. `None` when there is no such frame (the caller of a test is the test
    /// runner) or the app's manifest has no readable id.
    fn module_at_frame(&self, _depth: usize) -> Option<crate::value::ModuleInfoState> {
        None
    }
    /// The app of the outermost frame on the call stack (the root routine the session called). While an install
    /// routine runs, that is the app being installed: each install root belongs to its own app (al-testrun
    /// `install::plan`). `None` when there is no frame or the app's manifest has no readable id.
    fn module_at_root(&self) -> Option<crate::value::ModuleInfoState> {
        None
    }
    /// The distinct apps of the frames on the call stack, innermost first, leaving out the
    /// `skip` innermost frames.
    fn module_callstack(&self, _skip: usize) -> Vec<crate::value::ModuleInfoState> {
        Vec::new()
    }
    /// The publisher of the app whose code called into the innermost frame's app: the first frame, from the
    /// innermost, that belongs to another app. `None` when every frame belongs to that app.
    fn calling_app_publisher(&self) -> Option<String> {
        None
    }
    /// The frames of the test runner below the test, in `Callstack` form (backslash after each
    /// frame); empty where the context has no runner (al-vm/callstack.rs).
    fn runner_call_stack(&self) -> String {
        String::new()
    }
    /// The name and packaged resources of the app that owns the running code.
    fn app_resources(&self) -> Option<AppResources> {
        None
    }
    /// The name of the app that owns the running code and the content of its resource `name` (`None`: it has none of that
    /// name). A context that tracks what is read notes only that file.
    fn app_resource(&self, name: &str) -> Option<(String, Option<Vec<u8>>)> {
        let (app, resources) = self.app_resources()?;
        let content = resources.into_iter().find(|(n, _)| n == name).map(|(_, c)| c);
        Some((app, content))
    }
    /// The module BC answers `GetModuleInfo` with for the null app id: the installed application.
    fn application_module(&self) -> crate::value::ModuleInfoState {
        crate::value::ModuleInfoState {
            id: [0; 16],
            name: String::new(),
            publisher: String::new(),
            version: None,
            dependencies: Vec::new(),
            synthesized: true,
            dependencies_assume: None,
        }
    }
    /// The installed app with this id.
    fn module_by_id(&self, _id: &[u8; 16]) -> ModuleLookup {
        ModuleLookup::NotInstalled
    }
    /// Whether program object `object` (an `Instance`'s index) is a codeunit, not a report or XmlPort.
    fn is_codeunit_instance(&self, _object: u32) -> bool {
        false
    }
    /// What codeunit `id` (greater than 0) names in the program.
    fn codeunit_shape(&self, _id: u32) -> CodeunitShape {
        CodeunitShape::UNKNOWN
    }
    /// Whether codeunit `id` declares a procedure named `name` (see [`ProcedureLookup`]).
    fn codeunit_procedure(&self, _id: u32, _name: &str) -> ProcedureLookup {
        ProcedureLookup::Unknown
    }
    /// The procedures of codeunit `id` whose name `named` accepts, in source order. `None`: no compiled codeunit has this id,
    /// or the session knows no program.
    fn procedures_named(&self, _id: u32, _named: &dyn Fn(&str) -> bool) -> Option<Vec<DeclaredProcedure>> {
        None
    }
    /// Whether table `number` (`Database::"Name"`) is declared in the workspace.
    fn workspace_table(&self, _number: i32) -> bool {
        false
    }
    /// Whether table `number` is declared in an app under test (not a dependency) that ships no package data
    /// (`NavApp.LoadPackageData` then loads nothing).
    fn table_without_package_data(&self, _number: i32) -> bool {
        false
    }
    /// `NavApp.LoadPackageData(table)` in install code with the data file of the running app (al-vm `package_data`).
    fn load_package_data(&mut self, table: i32) -> Result<Value, Signal> {
        Err(Signal::unsupported(format!("NavApp.LoadPackageData of table {table}")))
    }
    /// Whether an install codeunit is running (DataTransfer works there and only there).
    fn install_scope(&self) -> bool {
        false
    }
    /// Whether an install routine runs in BC's install session, which has no client (al-vm `set_install_without_client`).
    fn install_without_client(&self) -> bool {
        false
    }
    /// What `Session.ApplicationIdentifier()` answers: 'NAV', except in a run compared with a sandbox server that
    /// measured another value (registry.rs).
    fn application_identifier(&self) -> String {
        DEFAULT_APPLICATION_IDENTIFIER.to_string()
    }
    /// Whether a test codeunit is being run by the test runner (under TestIsolation = Codeunit).
    fn in_test_run(&self) -> bool {
        false
    }
    /// Whether the test codeunit runs under its RequiredTestIsolation = Function or Disabled, as BC's TestRunnerHub runs
    /// it, instead of under a test runner codeunit's TestIsolation.
    fn isolation_from_hub(&self) -> bool {
        false
    }
    /// The test codeunit runs under Disabled isolation: the TestRunnerHub's RequiredTestIsolation = Disabled, or a test
    /// runner's TestIsolation = Disabled.
    fn hub_disabled(&self) -> bool {
        false
    }
    /// Whether `StartSession` starts a session here: in a test codeunit under Disabled isolation, and in a session such a test
    /// started (al-vm `bgsession.rs`).
    fn starts_sessions(&self) -> bool {
        self.in_test_run() && self.hub_disabled()
    }
    /// `StartSession(var SessionId, CodeunitId [, Company [, var Record]])` under Disabled test isolation: runs the
    /// codeunit's OnRun in a new session to its end and commits what it wrote; the new session's id.
    fn start_background_session(
        &mut self,
        _codeunit: i32,
        _company: Option<String>,
        _record: Option<Value>,
    ) -> Result<i32, Signal> {
        Err(Signal::Unsupported(
            "StartSession: a second session is not modelled in this context".into(),
        ))
    }
    /// The session the last [`Ctx::start_background_session`] or its Timeout form started did not open its company (an
    /// OnCompanyOpen subscriber raised an error): `StartSession` returns false.
    fn started_session_did_not_open(&self) -> bool {
        false
    }
    /// The id of the session the last start gave one and that then did not open its company: the SessionId variable takes it,
    /// also when the call raises. `None` when the session opened or no session started (the call at the limit of a chain),
    /// where the variable is left to the call's own result.
    fn unopened_session_id(&self) -> Option<i32> {
        None
    }
    /// `StartSession` with a Timeout of `timeout_ms` milliseconds under Disabled test isolation: as
    /// [`Ctx::start_background_session`] for a session that ends before the Timeout.
    fn start_background_session_timeout(
        &mut self,
        _codeunit: i32,
        _company: Option<String>,
        _record: Option<Value>,
        _timeout_ms: i64,
    ) -> Result<i32, Signal> {
        Err(Signal::Unsupported(
            "StartSession: a second session is not modelled in this context".into(),
        ))
    }
    /// `Error(ErrorInfo)` of a collectible error: inside a `[ErrorBehavior(Collect)]` scope the
    /// session keeps a copy and the call returns normally (`true`); outside one it is raised like
    /// any other error (`false`).
    fn collect_error(&mut self, _info: &Value) -> bool {
        false
    }
    /// How many `[ErrorBehavior(Collect)]` scopes are open, how many errors they hold and how many of those are Internal
    /// ones, `(open, held, held Internal)`; `(0, 0, 0)` in a context without collecting scopes.
    fn error_scopes_open_and_held(&self) -> (usize, usize, usize) {
        (0, 0, 0)
    }
    /// The session's media objects and media sets (`Media` and `MediaSet` fields).
    fn media_store(&mut self) -> Option<&mut crate::media::MediaStore> {
        None
    }
    /// Whether `id` is the ID of a Tenant Media row an AL Insert stored, which the media store does not hold.
    fn is_stored_tenant_media_id(&mut self, _id: [u8; 16]) -> bool {
        false
    }
    /// The media and media sets the stored rows hold in Media and MediaSet fields (`FindOrphans`).
    fn media_holders(&mut self) -> Result<crate::media_orphans::MediaHolders, Signal> {
        Err(Signal::Unsupported("FindOrphans: this context has no database".into()))
    }
    /// Whether the host file system has a file with this path (`File` data type).
    fn fs_exists(&mut self, _path: &str) -> Result<bool, Signal> {
        Err(Signal::Unsupported("File: this context has no file system".into()))
    }
    /// The bytes of the file at `path` for a read of its content, `None` if there is none.
    fn fs_read(&mut self, _path: &str) -> Result<Option<Vec<u8>>, Signal> {
        Err(Signal::Unsupported("File: this context has no file system".into()))
    }
    /// The bytes of the file at `path` for `File.Open`, with the placeholder mark they open with when a read of their content
    /// is refused, `None` if there is no file.
    fn fs_read_to_open(&mut self, path: &str) -> Result<Option<OpenedFile>, Signal> {
        Ok(self.fs_read(path)?.map(|bytes| (bytes, None)))
    }
    /// The bytes of the file at `path` for a copy that looks at none of them (`File.Copy`, `File.Rename`), `None` if there is
    /// none.
    fn fs_read_to_move(&mut self, path: &str) -> Result<Option<Vec<u8>>, Signal> {
        self.fs_read(path)
    }
    /// Creates the file at `path` or replaces its content; the host's reason if it cannot.
    fn fs_write(&mut self, _path: &str, _bytes: &[u8]) -> Result<(), String> {
        Err("this context has no file system".into())
    }
    /// Writes a byte copy of the file at `from` (read with [`Ctx::fs_read_to_move`]) to `to`, or, with no `from`, bytes no
    /// file AL code knows holds (a buffer that carried a mark): as [`Ctx::fs_write`], but the bytes are not content AL code
    /// knows unless `from` held such content.
    fn fs_write_moved(&mut self, _from: Option<&str>, to: &str, bytes: &[u8]) -> Result<(), String> {
        self.fs_write(to, bytes)
    }
    /// Deletes the file at `path`; `false` if there was none.
    fn fs_remove(&mut self, _path: &str) -> Result<bool, Signal> {
        Err(Signal::Unsupported("File: this context has no file system".into()))
    }
    /// Creates the file at `path` with content the runtime does not know (`mark` names why, as for a stream: ADR-040): the
    /// file exists, and any look at it is refused until AL code writes it again.
    fn fs_write_unproduced(&mut self, _path: &str, _mark: &str) -> Result<(), String> {
        Err("this context has no file system".into())
    }
    /// Creates the file at `path` with the bytes of a placeholder report output and its mark (`placeholder_output`): it exists,
    /// its size answers, and a read of its content is refused until AL code writes it again.
    fn fs_write_placeholder(&mut self, _path: &str, _bytes: &[u8], _mark: std::sync::Arc<str>) -> Result<(), String> {
        Err("this context has no file system".into())
    }
    /// The mark and the bytes of a file that holds a placeholder report output (`fs_write_placeholder`).
    fn fs_placeholder(&mut self, _path: &str) -> Option<(std::sync::Arc<str>, Vec<u8>)> {
        None
    }
    /// `File.Create` or `File.Open` opened an AL File on `path` (not a temporary file); it holds the file until `fs_closed`.
    fn fs_opened(&mut self, _path: &str) {}
    /// `File.Open` opened `buffer`, the AL File's copy of the file at `path`, after `fs_read_to_open` or `fs_placeholder`.
    fn fs_opened_buffer(&mut self, _path: &str, _buffer: &crate::stream::BlobRef) {}
    /// `File.Close` of a File opened for writing is about to write `buffer` to its file.
    fn fs_closing_write(&mut self, _buffer: &crate::stream::BlobRef) {}
    /// `File.Close` closed an AL File that was open on `path` (not a temporary file), after the close wrote what it writes.
    fn fs_closed(&mut self, _path: &str, _handle: &crate::file::FileHandle) {}
    /// Whether `Clear` of a DotNet variable holding the host object `handle` of type `clr_type` changes nothing AL can see, so
    /// the variable just becomes unassigned (an OpenXml workbook writer after its `Close` and the worksheet writers it handed
    /// out, a workbook reader and its worksheet readers). The context marks the assumption it relies on.
    fn dotnet_clear_is_inert(&mut self, _handle: u64, _clr_type: &str) -> bool {
        false
    }
    /// Whether the company data codeunit (Microsoft's DemoTool) is building the company: only there content behind a carried
    /// mark (`stream::is_carried_mark`) moves unread.
    fn company_build(&self) -> bool {
        false
    }
    /// In the company build, the carried mark (`stream::is_carried_mark`) of a file written with content the runtime does not
    /// know (`fs_write_unproduced`): File.Open gives an opaque buffer instead of refusing.
    fn fs_carried_mark(&self, _path: &str) -> Option<std::sync::Arc<str>> {
        None
    }
    /// Whether `b` is the Blob field of the temporary record a live instance of System Application's "Temp Blob Impl." holds
    /// now, the field that codeunit's CreateInStream or CreateOutStream opened a stream on (al-vm `temp_blob_impl_field`).
    fn held_by_temp_blob_impl(&self, _b: &crate::stream::BlobRef) -> bool {
        false
    }
    /// Whether `b` is the Blob field of a live record of a `TableType = Temporary` table in a local variable of a `[Test]`
    /// method, the field a CreateInStream or CreateOutStream of that method opened a stream on (al-vm
    /// `temp_blob_impl_field`). No reader today: `stream_line_breaks` asks [`Ctx::is_temporary_table`].
    fn held_by_temporary_table_test_local(&self, _b: &crate::stream::BlobRef) -> bool {
        false
    }
    /// `al_version::temporary_table_blob_line_breaks_measured` for the run's target (`crate::assumptions::measured_in`: a
    /// major that inherits the answer marks this read). Without a target nothing is measured. No reader today.
    fn temporary_table_blob_line_breaks_measured(&self) -> bool {
        false
    }
    /// `al_version::to_base64_leaves_dotnet_in_place` for the run's target.
    fn to_base64_leaves_dotnet_in_place(&self) -> bool {
        true
    }
    /// Whether the table with object index `table` ([`crate::value::RecordState::table`]) declares `TableType = Temporary`.
    fn is_temporary_table(&self, _table: u32) -> bool {
        false
    }
    /// The app name and object name of the AL routine that made the current call.
    fn calling_object(&self) -> Option<(String, String)> {
        None
    }
    /// Whether `path` lies in the company build's file system, which also answers folder questions (al-host
    /// `FileSystem::serves_path`; owner rule 2026-10-22: folder access only inside the company build).
    fn fs_serves_path(&self, _path: &str) -> bool {
        false
    }
    /// Whether the folder exists, for a path [`Ctx::fs_serves_path`] accepts.
    fn fs_dir_exists(&self, _path: &str) -> bool {
        false
    }
    /// A new name for a temporary file, under [`crate::file::TEMP_DIR`].
    fn fs_temp_name(&mut self) -> String {
        format!("{}0.tmp", crate::file::TEMP_DIR)
    }
    /// `Commit()`.
    fn commit(&mut self) -> Result<(), Signal>;
    /// A new, unique Guid (from the host or a deterministic sequence, ADR-006).
    fn new_guid(&mut self) -> [u8; 16];
    /// Whether the result of the builtin being called is used (`[Ok :=]` forms
    /// return false instead of raising when it is).
    fn ret_used(&self) -> bool {
        true
    }
    /// How many handles the changed Json object `object` has when it has one name: the place it was read from (the
    /// receiver, or `Evaluate`'s `var` argument) and the copy the native gets, or the copy only for a return value
    /// (`List.Get(1).ReadFrom(..)`), and one handle for each `var` argument of a running call that is this object, since a
    /// `var` parameter is the caller's variable. A holder beyond them is another name.
    fn receiver_holders(&self, _object: &Value) -> usize {
        2
    }
    /// `Message(text)` after argument substitution. The runner decides what a
    /// message does (a test handler, an "Unhandled UI" refusal); a context
    /// with no UI refuses explicitly.
    fn ui_message(&mut self, _text: String) -> Result<(), Signal> {
        Err(Signal::Unsupported("Message: this context has no UI".into()))
    }
    /// `Confirm(question, default)`: the question is NOT substituted
    /// (corpus:"Test Confirm Format Args").
    /// `Hyperlink(url)` in a test with a bound `[HyperlinkHandler]`: runs the handler with the URL and answers true. False
    /// when no such handler is bound (the caller then raises `Unhandled UI: Hyperlink <url>`).
    fn ui_hyperlink(&mut self, _url: String) -> Result<bool, Signal> {
        Ok(false)
    }
    fn ui_confirm(&mut self, _question: String, _default: bool) -> Result<bool, Signal> {
        Err(Signal::Unsupported("Confirm: this context has no UI".into()))
    }
    /// `Notification.Send()`: hands a copy of the notification (with its id) to the bound
    /// `[SendNotificationHandler]`, if there is one, and answers the notification as the handler
    /// left it. With no handler nothing is shown and `None` comes back.
    fn ui_send_notification(&mut self, _notification: Value, _id: [u8; 16]) -> Result<Option<Value>, Signal> {
        Err(Signal::Unsupported("Notification.Send: this context has no UI".into()))
    }
    /// `Notification.Recall()` of the notification with this id: false when it was never sent.
    /// A bound `[RecallNotificationHandler]` gets a copy of the notification.
    fn ui_recall_notification(&mut self, _notification: Value, _id: [u8; 16]) -> Result<bool, Signal> {
        Err(Signal::Unsupported(
            "Notification.Recall: this context has no UI".into(),
        ))
    }
    /// `SessionSettings.RequestSessionUpdate(false)`: hands a copy of the settings to the bound
    /// `[SessionSettingsHandler]`.
    /// Answers the settings as the handler left them.
    fn ui_session_settings(&mut self, _settings: Value) -> Result<Option<Value>, Signal> {
        Err(Signal::Unsupported(
            "SessionSettings.RequestSessionUpdate: this context has no UI".into(),
        ))
    }
    /// `StrMenu(options, default, instruction)`: the chosen option, 1-based, 0 for none.
    fn ui_str_menu(&mut self, _options: String, _default: i32, _instruction: String) -> Result<i32, Signal> {
        Err(Signal::Unsupported("StrMenu: this context has no UI".into()))
    }
}
