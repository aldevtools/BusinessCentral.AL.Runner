//! `Session` as the context natives call back into: `FormatCtx` and `Ctx` (`record`, `page`,
//! `session_op`, files, module lookups).
use super::*;
use crate::state::ReportStart;

impl al_builtins::format::FormatCtx for Session {
    fn format_gate(&self, gate: al_version::Gate) -> bool {
        self.has(gate)
    }
    fn carries_unread(&self) -> bool {
        self.company_build
    }
    /// The report's language while a report runs (set by a trigger, or by the variable a SaveAs ran: report/
    /// corpus:"W3 ObjId Probe"/RB_SaveAs_ReportVariableLanguage1031 `Ja`; corpus:"BD Region Tests"/BdSetterLanguage_1036_EnUS_Run `mars` in a Run), else the
    /// session's.
    fn language(&self) -> i32 {
        self.report
            .curr_report_language
            .or(self.report.run_language)
            .unwrap_or(self.global_language())
    }
    /// The session culture `--culture` set at start, `None` for en-US (ADR-012 amendment 2026-12-08).
    fn session_culture(&self) -> Option<&'static str> {
        self.session_culture
    }
    fn region(&self) -> Option<String> {
        self.report.format_region.clone()
    }
    /// `CurrReport.Language := 2067` in a report started by SaveAs or Execute (corpus:"LT RLN Tests":
    /// 228-355) or by Run and RunModal (corpus:"LT RLN Tests"/RLN_RunVariable_RunModalStatic_Language2067).
    fn dutch_report_language(&self) -> bool {
        self.report.curr_report_language == Some(2067)
            && matches!(
                self.report.report_preview_pinned.last(),
                Some(ReportStart::Execute | ReportStart::SaveAs | ReportStart::Run)
            )
    }
    fn key_ref_fields(
        &self,
        rec: &std::rc::Rc<std::cell::RefCell<al_builtins::value::RecordState>>,
        key: usize,
    ) -> Option<Vec<i32>> {
        let t = self.table(rec).ok()?;
        Some(t.keys.get(key)?.iter().map(|&p| t.fields[p].id as i32).collect())
    }
    fn record_id_table(&self, table: u32) -> Option<(String, Option<String>)> {
        let t = self.engine.tables.get(table as usize)?.clone()?;
        let caption = self.record_id_caption(&t)?;
        Some((caption, self.engine.program.objects[table as usize].namespace.clone()))
    }
    fn record_id_namespace(&self, table: u32) -> Option<Option<String>> {
        let t = self.engine.tables.get(table as usize)?.clone()?;
        if self.caption_checked(&t).is_err() && !self.record_id_name_measured(table as usize) {
            return None;
        }
        Some(self.engine.program.objects[table as usize].namespace.clone())
    }
    fn record_id_key_types(&self, table: u32) -> Option<Vec<al_builtins::value::RtType>> {
        let t = self.engine.tables.get(table as usize)?.clone()?;
        Some(t.keys.first()?.iter().map(|&p| t.fields[p].ty.clone()).collect())
    }
    /// `OnInitReport` of a report with the `FormatRegion` property: `Format` there writes en-US, the region is not applied yet
    /// (corpus:"BD Region Tests"/BdProperty_De_DatasetAndFormat and the other property tests: every
    /// `init=` is the en-US text with `region=[]`). Pinned for the 13 property values of BdRegionReports.al; another region
    /// is refused.
    ///
    /// Outside a report started by Run, `CurrReport.Language :=` another language changes what `Format` writes
    /// (reports/W3ReportObjectIdPreviewLanguage.al:546-557 Language_Set1031_FormatAndColumns, a SaveAs: `Format changed=Ja`),
    /// which is not built, except for 2067 inside a SaveAs or an Execute: the words follow the language and the patterns stay
    /// en-US, the same as under Run (reports/runtime/ReportLanguageNotRunFormats.al:228-375; the words themselves are refused
    /// where a value is not pinned). In a procedure of a report variable that is not running the language stays with the report
    /// instance and code outside it formats in the session language (:379-396 `set ok = Yes`), which is not built.
    fn region_unpinned(&self) -> Option<String> {
        const INIT_PINNED: [&str; 13] = [
            "de-DE", "en-GB", "fr-FR", "ja-JP", "zz-ZZ", "da-DK", "en-US", "nl-NL", "de-CH", "it-IT", "es-ES", "sv-SE",
            "nb-NO",
        ];
        if let Some(r) = self
            .report
            .region_in_init
            .as_ref()
            .filter(|r| !INIT_PINNED.contains(&r.as_str()))
        {
            return Some(format!(
                "in OnInitReport of a report with FormatRegion = '{r}' (whether it follows the region is not pinned)"
            ));
        }
        match self.report.curr_report_language {
            Some(n)
                if n != self.global_language()
                    && !(n == 2067
                        && matches!(
                            self.report.report_preview_pinned.last(),
                            Some(ReportStart::Execute | ReportStart::SaveAs)
                        ))
                    && self.report.report_preview_pinned.last() != Some(&ReportStart::Run)
                    && !self.region_language_pinned_for(n) =>
            {
                Some(format!(
                    "after CurrReport.Language := {n} in a report not started by Run (the formats in that language are not built)"
                ))
            }
            _ => None,
        }
    }
    /// The language in force is 1033, or a trigger set it and then a region it is measured with (reports/runtime/
    /// corpus:"BD Region Tests"/Y89_Lang_DaDK_1030_D, corpus:"BD Region Tests"/Y89_Lang_DaDK_1030_R, corpus:"BD Region Tests"/Y89_Lang_NlNL_1043_D, corpus:"BD Region Tests"/Y89_Lang_NlNL_1043_R, corpus:"BD Region Tests"/Y89_Lang_EsES_1034_D, corpus:"BD Region Tests"/Y89_Lang_EsES_1034_R, corpus:"BD Region Tests"/Y89_Lang_SvSE_1053_D, corpus:"BD Region Tests"/Y89_Lang_SvSE_1053_R, corpus:"BD Region Tests"/Y89_Lang_NbNO_1044_D, corpus:"BD Region Tests"/Y89_Lang_NbNO_1044_R, corpus:"BD Region Tests"/Y89_Lang_EnGB_2057_D, corpus:"BD Region Tests"/Y89_Lang_EnGB_2057_R, corpus:"BD Region Tests"/Y89_Lang_DeAT_3079_D, corpus:"BD Region Tests"/Y89_Lang_DeAT_3079_R Y89_Lang_*).
    fn region_language_pinned(&self) -> bool {
        match self.report.curr_report_language {
            Some(n) => self.region_language_pinned_for(n),
            None => self.report.run_language.unwrap_or(self.global_language()) == 1033,
        }
    }
    /// A read through Format or Evaluate takes the caption a translation file gives (ADR-053 step 2): refused only where
    /// that cannot be looked up.
    fn enum_caption_refused(&self, id: u32, ordinal: Option<i32>) -> Option<String> {
        if let Err(why) = self.enum_ml_captions(id, ordinal) {
            return Some(why);
        }
        match ordinal {
            Some(v) => self.enum_caption_translated(id, v).err(),
            None => self.enum_captions_translated(id).err(),
        }
    }
    /// The caption a value declares, else its name (corpus:"Test Enum Caption"); in another language the caption the app's
    /// translation file gives (ADR-053 step 2).
    fn enum_name(&self, id: u32, value: i32) -> String {
        let o = self.read_enum(id);
        if let Ok(Some(t)) = self.enum_caption_translated(id, value) {
            return t;
        }
        if let Ok(ml) = self.enum_ml_captions(id, Some(value)) {
            if let Some((_, c)) = ml.into_iter().next() {
                return c;
            }
        }
        if let Some((_, c)) = o.enum_captions.iter().find(|(v, _)| *v == value) {
            return c.clone();
        }
        declared_name(o, value)
    }
}

impl Session {
    /// The name the member of enum `id` with ordinal `value` is declared with, not its caption; the ordinal when no member
    /// has it (corpus:"LT OB Enum"/EnumBlank_FS_Format `f3`).
    pub(crate) fn enum_member_name(&self, id: u32, value: i32) -> String {
        declared_name(self.read_enum(id), value)
    }

    /// Enum `id`, for a read of its values: the one place this file notes such a read for the impact index.
    fn read_enum(&self, id: u32) -> &al_ir::Object {
        self.note_enum(id);
        &self.engine.program.objects[id as usize]
    }
}

/// The declared name of the value of enum `o` with ordinal `value`, else the ordinal.
fn declared_name(o: &al_ir::Object, value: i32) -> String {
    o.enum_values
        .iter()
        .find(|(v, _)| *v == value)
        .map_or_else(|| value.to_string(), |(_, n)| n.clone())
}

impl al_builtins::native::Ctx for Session {
    fn gate(&self, gate: al_version::Gate) -> bool {
        self.has(gate)
    }
    fn supported_major(&self) -> bool {
        Session::supported_major(self)
    }
    fn http_probe_1424_measured(&self) -> bool {
        let target = self.engine.target.as_ref();
        al_builtins::assumptions::measured_in(target, al_version::http_probe_1424_measured(target))
    }
    fn measured_jpeg_logo(&self, bytes: &[u8]) -> Option<al_builtins::media::MeasuredJpegLogo> {
        let target = self.engine.target.as_ref();
        al_builtins::media::measured_jpeg_logo(bytes, target).map(|r| al_builtins::assumptions::inherited_in(target, r))
    }
    fn raised_in_own_used_try(&self) -> bool {
        self.in_own_used_try()
    }
    fn error_text_raise(&self) -> Result<(), Signal> {
        // An Error of a CaptionClass run is measured only where `CaptionDialogs` lets it raise (record/captions/
        // corpus:"CCF State Free Tests"/StateFree_BranchTaken_Card_RowTakesErrorBranch, al-runner issue 7391).
        match self.caption_dialog_refusal("Error", true) {
            Some(why) => Err(Signal::unsupported(why)),
            None => Ok(()),
        }
    }
    fn translated_app_read(&self, app: &str, what: &str) -> Result<(), Signal> {
        Session::translated_app_read(self, app, what)
    }
    fn translated_app_text(&self, app: &str, what: &str, xliff: &str) -> Result<Option<String>, Signal> {
        Session::translated_app_text(self, app, what, xliff)
    }
    fn translated_option_caption(&self, table: i32, field: i32) -> Result<Option<String>, Signal> {
        Session::translated_option_caption(self, table, field)
    }
    fn source_option_captions_in_force(&self, table: i32) -> bool {
        Session::source_option_captions_in_force(self, table)
    }

    fn http_send(
        &mut self,
        request: al_builtins::native::HttpOutgoing,
    ) -> Result<al_builtins::value::TestHttpResponseState, Signal> {
        self.http_send_impl(request)
    }
    fn today_day(&self) -> Option<i32> {
        Some(self.today_day_number())
    }
    fn code_coverage_refresh(&mut self) -> Result<(), Signal> {
        self.coverage_refresh()
    }
    fn work_date_day(&self) -> Option<i32> {
        Session::work_date_day(self)
    }
    fn xrec_holds_blob(&self, b: &al_builtins::stream::BlobRef) -> bool {
        Session::xrec_holds_blob(self, b)
    }
    fn clear_test_page(
        &mut self,
        page: &al_builtins::page_handle::PageHandle,
    ) -> Result<al_builtins::page_handle::PageHandle, Signal> {
        self.cleared_test_page(page)
    }
    fn now_unix_millis(&self) -> Option<i64> {
        Some(self.now_millis())
    }
    fn format_composite(&mut self, v: &Value) -> Option<Result<String, Signal>> {
        self.format_composite_value(v)
    }
    fn format_fieldref_read(&mut self, fr: &Value) -> Result<(), Signal> {
        self.format_fieldref_value_read(fr)
    }
    fn copy_stream_dotnet(&mut self, out: &Value, src: &Value, count: Option<i64>) -> Option<Result<(), Signal>> {
        Some(self.copy_stream_with_dotnet(out, src, count))
    }
    fn format_dotnet(&mut self, v: &Value) -> Option<Result<String, Signal>> {
        self.format_dotnet_value(v)
    }
    fn auto_format_field_places(&mut self, record: &Value, field_no: usize) -> Result<String, Signal> {
        self.auto_format_field_places_of(record, field_no)
    }
    fn auto_format_writer_refusal(&self, kind: &str) -> Option<String> {
        Session::auto_format_writer_refusal(self, kind, false)
    }
    fn last_error(&self) -> AlError {
        self.bg_note_last_error_read();
        self.last_error.clone()
    }
    fn session_without_error(&self) -> bool {
        self.bg_worker_without_error()
    }
    fn set_last_error(&mut self, e: AlError) {
        self.set_last_error_of_builtin(e);
    }
    fn field_error_with_form(
        &mut self,
        rec: Option<&mut Value>,
        args: &mut [Value],
        form: al_builtins::native::ErrorTextForm,
    ) -> Result<Value, Signal> {
        self.field_error_form = Some(form);
        let r = self.record(al_builtins::record_op::RecordOp::FieldError, rec, args);
        self.field_error_form = None;
        r
    }
    fn record(
        &mut self,
        method: al_builtins::record_op::RecordOp,
        rec: Option<&mut Value>,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        self.al_record(method, rec, args, None)
    }
    fn record_validate_variant(&mut self, rec: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
        match rec {
            Some(Value::Record(rc)) => {
                let rc = rc.clone();
                let kind = crate::sequence_start::TableCall::Record {
                    op: crate::sequence_start::RecordCall::Other,
                    temporary: rc.borrow().temporary,
                };
                self.al_table_call(kind, |s| Session::record_validate_variant(s, &rc, args))
            }
            other => Err(Signal::unsupported(format!("Record.Validate on {}", other.describe()))),
        }
    }
    fn record_setrange_variant(&mut self, rec: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
        let written = Some(crate::setrange_convert::Written::Variant);
        self.al_record(al_builtins::record_op::RecordOp::SetRange, rec, args, written)
    }
    fn record_setrange_fieldref_value(&mut self, rec: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
        let written = Some(crate::setrange_convert::Written::FieldRefValue);
        self.al_record(al_builtins::record_op::RecordOp::SetRange, rec, args, written)
    }
    fn record_setrange_variant_fieldref_value(
        &mut self,
        rec: Option<&mut Value>,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        let written = Some(crate::setrange_convert::Written::VariantFieldRefValue);
        self.al_record(al_builtins::record_op::RecordOp::SetRange, rec, args, written)
    }
    fn record_setfilter_variant(&mut self, rec: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
        let written = Some(crate::setrange_convert::Written::Variant);
        self.al_record(al_builtins::record_op::RecordOp::SetFilter, rec, args, written)
    }
    fn record_setrange_text(&mut self, rec: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
        let written = Some(crate::setrange_convert::Written::Text);
        self.al_record(al_builtins::record_op::RecordOp::SetRange, rec, args, written)
    }
    fn record_setfilter_text(&mut self, rec: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
        let written = Some(crate::setrange_convert::Written::Text);
        self.al_record(al_builtins::record_op::RecordOp::SetFilter, rec, args, written)
    }
    fn record_setfilter_fieldref_value(
        &mut self,
        rec: Option<&mut Value>,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        let written = Some(crate::setrange_convert::Written::FieldRefValue);
        self.al_record(al_builtins::record_op::RecordOp::SetFilter, rec, args, written)
    }
    fn page(
        &mut self,
        method: al_builtins::page_op::PageOp,
        recv: Option<&mut Value>,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        self.note_page_call();
        self.page_op(method, recv, args)
    }

    fn query(&mut self, method: &str, recv: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
        self.note_other_access();
        self.query_op(method, recv, args)
    }

    fn ref_op(&mut self, id: &str, receiver: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
        self.counted_ref_op(id, receiver, args)
    }
    fn set_value_from_variant(&mut self, on: bool) {
        self.set_value_from_variant = on;
    }
    fn set_written_arg(&mut self, w: Option<al_builtins::fieldref_variant_cells::WrittenArg>) {
        self.written_arg = w;
    }
    fn session_op(&mut self, id: al_ir::BuiltinId, args: &mut [Value]) -> Result<Value, Signal> {
        self.note_session_call(id);
        Session::session_op(self, id, args)
    }
    fn media_store(&mut self) -> Option<&mut al_builtins::media::MediaStore> {
        Some(&mut self.media)
    }
    fn is_stored_tenant_media_id(&mut self, id: [u8; 16]) -> bool {
        Session::is_stored_tenant_media_id(self, id)
    }
    fn media_holders(&mut self) -> Result<al_builtins::media_orphans::MediaHolders, Signal> {
        self.media_holders_impl()
    }
    fn collect_error(&mut self, info: &Value) -> bool {
        Session::collect_error(self, info)
    }
    fn error_scopes_open_and_held(&self) -> (usize, usize, usize) {
        Session::error_scopes_open_and_held(self)
    }
    fn fs_exists(&mut self, path: &str) -> Result<bool, Signal> {
        // Whether a file of carried content exists is no look at it (owner decision 2026-10-23 "Carry bytes unread"), nor
        // whether a placeholder report output does (ADR-040 amendment 2026-11-11).
        if self.fs_carried_mark(path).is_none() && self.placeholder_file_mark(path).is_none() {
            self.refuse_pending_file(path)?;
        }
        Ok(self.host.files.exists(path))
    }
    fn fs_read(&mut self, path: &str) -> Result<Option<Vec<u8>>, Signal> {
        let bytes = self.fs_read_to_move(path)?;
        if let Some(mark) = bytes.as_deref().and_then(|b| self.outside_output_mark(path, b)) {
            return Err(al_builtins::stream::render_pending_error(&mark));
        }
        Ok(bytes)
    }
    fn fs_read_to_move(&mut self, path: &str) -> Result<Option<Vec<u8>>, Signal> {
        self.refuse_pending_file(path)?;
        Ok(self.host.files.read(path))
    }
    fn fs_write(&mut self, path: &str, bytes: &[u8]) -> Result<(), String> {
        // A write by AL over the path ends the mark: the file is what AL wrote.
        self.end_file_mark(path);
        self.placeholder_files.wrote_own(path, bytes);
        self.host.files.write(path, bytes)
    }
    fn fs_write_moved(&mut self, from: Option<&str>, to: &str, bytes: &[u8]) -> Result<(), String> {
        self.end_file_mark(to);
        self.placeholder_files.moved(from, to, bytes);
        self.host.files.write(to, bytes)
    }
    fn fs_remove(&mut self, path: &str) -> Result<bool, Signal> {
        if self.fs_carried_mark(path).is_some() {
            self.end_file_mark(path);
        } else if !self.forget_placeholder_file(path) {
            self.refuse_pending_file(path)?;
        }
        self.placeholder_files.written(path);
        Ok(self.host.files.remove(path))
    }
    fn company_build(&self) -> bool {
        self.company_build
    }
    fn held_by_temp_blob_impl(&self, b: &al_builtins::stream::BlobRef) -> bool {
        self.temp_blob_impl_fields.holds(b)
    }
    fn held_by_temporary_table_test_local(&self, b: &al_builtins::stream::BlobRef) -> bool {
        self.test_local_blob_fields.holds(b)
    }
    fn temporary_table_blob_line_breaks_measured(&self) -> bool {
        let target = self.engine.target.as_ref();
        al_builtins::assumptions::measured_in(target, al_version::temporary_table_blob_line_breaks_measured(target))
    }
    fn calling_object(&self) -> Option<(String, String)> {
        let obj = *self.frames.last()?;
        let o = &self.engine.program.objects[obj];
        let app = self.module_of_app(o.app as usize)?.name;
        Some((app, o.name.to_string()))
    }
    fn fs_carried_mark(&self, path: &str) -> Option<Arc<str>> {
        if !self.company_build || self.render_pending_files.is_empty() {
            return None;
        }
        self.render_pending_files
            .get(&pending_key(path))
            .filter(|m| al_builtins::stream::is_carried_mark(m))
            .cloned()
    }
    fn dotnet_clear_is_inert(&mut self, handle: u64, clr_type: &str) -> bool {
        Session::dotnet_clear_is_inert(self, handle, clr_type)
    }
    fn fs_write_placeholder(&mut self, path: &str, bytes: &[u8], mark: Arc<str>) -> Result<(), String> {
        self.host.files.write(path, &marked_file_bytes(bytes))?;
        self.render_pending_files.insert(pending_key(path), mark);
        self.placeholder_files.written(path);
        Ok(())
    }
    fn fs_placeholder(&mut self, path: &str) -> Option<(Arc<str>, Vec<u8>)> {
        let mark = self.placeholder_file_mark(path)?;
        let bytes = self.host.files.read(path)?;
        Some((mark, bytes))
    }
    fn fs_read_to_open(&mut self, path: &str) -> Result<Option<al_builtins::native::OpenedFile>, Signal> {
        Ok(self.fs_read_to_move(path)?.map(|bytes| {
            let mark = self.outside_output_mark(path, &bytes);
            (bytes, mark)
        }))
    }
    fn fs_opened(&mut self, path: &str) {
        self.placeholder_files.opened(path);
    }
    fn fs_opened_buffer(&mut self, path: &str, buffer: &al_builtins::stream::BlobRef) {
        let b = buffer.borrow();
        // An own file opens with no mark (`outside_output_mark`): only such a copy is followed.
        if b.render_pending.is_some() || !self.placeholder_files.is_own(path, &b.bytes) {
            return;
        }
        let Some(kind) = outside_kind(&b.bytes, true) else {
            return;
        };
        drop(b);
        let mark = al_builtins::placeholder_output::outside_mark(kind);
        self.placeholder_files.opened_own(path, buffer, mark);
    }
    fn fs_closing_write(&mut self, buffer: &al_builtins::stream::BlobRef) {
        self.placeholder_files.closing_write(buffer);
    }
    fn fs_closed(&mut self, path: &str, handle: &al_builtins::file::FileHandle) {
        let holds_placeholder = self.placeholder_file_mark(path).is_some();
        self.placeholder_files.closed(path, handle, holds_placeholder);
    }
    fn fs_write_unproduced(&mut self, path: &str, mark: &str) -> Result<(), String> {
        self.placeholder_files.written(path);
        self.host.files.write(path, &marked_file_bytes(&[]))?;
        self.render_pending_files.insert(pending_key(path), mark.into());
        Ok(())
    }
    fn fs_serves_path(&self, path: &str) -> bool {
        self.host.files.serves_path(path)
    }
    fn fs_dir_exists(&self, path: &str) -> bool {
        self.host.files.dir_exists(path)
    }
    fn fs_temp_name(&mut self) -> String {
        self.temp_files += 1;
        format!("{}{}.tmp", al_builtins::file::TEMP_DIR, self.temp_files)
    }
    fn session_profile(&self) -> Option<(String, [u8; 16], String)> {
        self.personalization_of_session_user()
    }
    fn session_locale(&self) -> Option<(i32, i32, String)> {
        // A measured session culture reports its LCID as the locale (de-DE: 1031/1031; measured 2026-12-09). The
        // identity's own profile locale stays untouched; a culture whose locale is not measured
        // keeps the profile value here, and `SessionSettings.Init` refuses that culture.
        let locale = self
            .session_culture
            .and_then(al_builtins::culture::locale_id)
            .unwrap_or_else(|| self.host.identity.locale_id());
        Some((self.global_language(), locale, self.host.identity.time_zone()))
    }
    fn module_at_frame(&self, depth: usize) -> Option<al_builtins::value::ModuleInfoState> {
        let at = self.frames.len().checked_sub(1 + depth)?;
        self.module_of_app(self.engine.program.objects[self.frames[at]].app as usize)
    }
    fn app_resources(&self) -> Option<al_builtins::native::AppResources> {
        self.running_app_resources()
    }
    fn app_resource(&self, name: &str) -> Option<(String, Option<Vec<u8>>)> {
        self.running_app_resource(name)
    }
    fn runner_call_stack(&self) -> String {
        self.runner_text_frames()
    }
    fn calling_app_publisher(&self) -> Option<String> {
        let objects = &self.engine.program.objects;
        let inner = objects[*self.frames.last()?].app;
        let caller = self
            .frames
            .iter()
            .rev()
            .map(|o| objects[*o].app)
            .find(|a| *a != inner)?;
        Some(self.engine.program.apps.get(caller as usize)?.publisher.clone())
    }
    fn module_at_root(&self) -> Option<al_builtins::value::ModuleInfoState> {
        let root = *self.frames.first()?;
        self.module_of_app(self.engine.program.objects[root].app as usize)
    }
    fn module_callstack(&self, skip: usize) -> Vec<al_builtins::value::ModuleInfoState> {
        let mut seen = Vec::new();
        let mut out = Vec::new();
        for obj in self.frames.iter().rev().skip(skip) {
            let app = self.engine.program.objects[*obj].app as usize;
            if !seen.contains(&app) {
                seen.push(app);
                out.extend(self.module_of_app(app));
            }
        }
        // While a test method runs, Microsoft's Test Runner app called it: its frames are below the test's, as
        // `SessionInformation.Callstack` shows them (session-system/TestSessionInformationCallstackContracts.al:89-97), so its
        // module comes last (al-runner issue 6248). Pinned by corpus:"LT SS Caller Modules"/CallerModules_InTest_ListsApps, corpus:"LT SS Caller Modules"/CallerModules_ThroughHelper_ListsApps (corpus PR 830) on
        // the CI leg that runs tests through the Test Runner app; runs through the server's test runner hub list nothing, a
        // difference of the test runner and not of BC (docs/owner-review.md, 2026-10-30). Its manifest when the run loaded it; else its id, name and publisher
        // and no version (a read of the version is refused).
        if !self.runner_frames.is_empty() {
            let runner = al_builtins::moduleinfo::TEST_RUNNER_APP_ID;
            let loaded = (self.engine.program.apps.iter()).position(|a| a.id.eq_ignore_ascii_case(runner));
            match loaded {
                Some(app) if seen.contains(&app) => {}
                Some(app) => out.extend(self.module_of_app(app)),
                None => out.extend(ops::parse_guid(runner).map(|id| al_builtins::value::ModuleInfoState {
                    id,
                    name: "Test Runner".into(),
                    publisher: "Microsoft".into(),
                    version: None,
                    dependencies: Vec::new(),
                    synthesized: true,
                    dependencies_assume: None,
                })),
            }
        }
        out
    }
    fn application_module(&self) -> al_builtins::value::ModuleInfoState {
        let bc = self.engine.target.as_ref().map(|t| &t.bc);
        let (major, minor) = bc.map_or((29, 0), |b| (i32::from(b.major), i32::from(b.minor)));
        // Build and revision of the base application are not zero (corpus:"W5 ModuleInfo Tests":
        // ModuleInfo_NullId_Properties); the artifact's own numbers when the run knows them, else 1.
        let (build, revision) = bc
            .and_then(|b| b.build.as_deref())
            .and_then(|s| {
                let n: Vec<i32> = s.split('.').filter_map(|p| p.parse().ok()).collect();
                (n.len() >= 2).then(|| (n[n.len() - 2], n[n.len() - 1]))
            })
            .unwrap_or((1, 1));
        al_builtins::value::ModuleInfoState {
            // The module BC answers for the null app id: the base application W1 (session/
            // corpus:"PA Misc Contracts"/ModuleInfo_NullAppId).
            id: [0; 16],
            name: "W1".into(),
            publisher: "Microsoft".into(),
            version: Some([major, minor, build, revision]),
            dependencies: Vec::new(),
            synthesized: true,
            dependencies_assume: None,
        }
    }
    fn module_by_id(&self, id: &[u8; 16]) -> al_builtins::native::ModuleLookup {
        use al_builtins::native::ModuleLookup;
        let apps = &self.engine.program.apps;
        let parse = |s: &str| ops::parse_guid(s);
        if let Some(i) = apps.iter().position(|a| parse(&a.id).as_ref() == Some(id)) {
            // While an app installs, an app installed after it is not found (corpus branch al-runtime-rs-staging-y3,
            // corpus:"LT Install Order Subscribers"/InstallOfA_SeesDependentApp: getModuleInfo=No during XApp A's install).
            let events = &self.events;
            if events
                .not_installed_apps
                .as_ref()
                .is_some_and(|a| a.contains(&(i as u32)))
            {
                return ModuleLookup::NotInstalled;
            }
            if let Some(m) = self.module_of_app(i) {
                return ModuleLookup::Found(m);
            }
        }
        // An app names it as a dependency (`app_graph.rs`: the answer rests on an implied one where it differs without them).
        let named = |graph: crate::app_graph::View<'_>| {
            (0..apps.len()).any(|a| graph.ids(a).iter().any(|d| parse(d).as_ref() == Some(id)))
        };
        if self.engine.events.apps.answer(named) {
            return ModuleLookup::OutsideWorkspace;
        }
        ModuleLookup::NotInstalled
    }
    fn codeunit_shape(&self, id: u32) -> al_builtins::native::CodeunitShape {
        use al_builtins::native::CodeunitShape;
        let Some(any) = self.engine.codeunit_object(Some(id)) else {
            return CodeunitShape::Missing;
        };
        let Some(o) = self.engine.compiled_codeunit(Some(id)).filter(|&o| o == any) else {
            return CodeunitShape::Other("a codeunit of a dependency app that was not compiled");
        };
        // Corpus PR 1601 (EnTErrorInfoRunAction.al) measures a codeunit of no Subtype with neither OnRun nor TableNo
        // (73027) and with both (75840); no other shape (assumption errorinfo-add-action-run).
        let obj = &self.engine.program.objects[o];
        let on_run = obj
            .routines
            .iter()
            .any(|r| r.is_trigger && r.name.eq_ignore_ascii_case("OnRun"));
        let table_no = obj.properties.iter().any(|(k, _)| k.eq_ignore_ascii_case("TableNo"));
        match (
            crate::transactions::declared_subtype(&obj.properties),
            on_run == table_no,
        ) {
            (None, true) => CodeunitShape::Normal { on_run },
            (None, false) => CodeunitShape::Other("a codeunit with only one of an OnRun trigger and TableNo"),
            (Some(_), _) => CodeunitShape::Other("a codeunit that declares a Subtype"),
        }
    }
    fn codeunit_procedure(&self, id: u32, name: &str) -> al_builtins::native::ProcedureLookup {
        use al_builtins::native::ProcedureLookup;
        let Some(o) = self.engine.compiled_codeunit(Some(id)) else {
            return ProcedureLookup::Unknown;
        };
        let obj = &self.engine.program.objects[o];
        if obj
            .routines
            .iter()
            .any(|r| !r.is_trigger && r.name.eq_ignore_ascii_case(name))
        {
            return ProcedureLookup::Declared;
        }
        let own_app = self
            .engine
            .program
            .apps
            .get(obj.app as usize)
            .is_some_and(|a| !a.dependency);
        ProcedureLookup::NotDeclared { own_app }
    }
    fn workspace_table(&self, number: i32) -> bool {
        self.engine
            .program
            .objects
            .heads()
            .iter()
            .any(|o| o.is_kind(al_ir::ObjKind::Table) && o.id.is_some_and(|id| i64::from(id) == i64::from(number)))
    }
    fn table_without_package_data(&self, number: i32) -> bool {
        self.engine
            .program
            .objects
            .heads()
            .iter()
            .find(|o| o.is_kind(al_ir::ObjKind::Table) && o.id.is_some_and(|id| i64::from(id) == i64::from(number)))
            .and_then(|o| self.engine.program.apps.get(o.app as usize))
            .is_some_and(|a| !a.package_data)
    }
    fn load_package_data(&mut self, table: i32) -> Result<Value, Signal> {
        Session::load_package_data(self, table)
    }
    fn install_scope(&self) -> bool {
        self.install_scope
    }
    fn install_without_client(&self) -> bool {
        self.install_without_client
    }
    fn in_test_run(&self) -> bool {
        self.in_test_codeunit
    }
    fn isolation_from_hub(&self) -> bool {
        self.isolation_from_hub
    }
    fn hub_disabled(&self) -> bool {
        self.hub_disabled
    }
    fn start_background_session(
        &mut self,
        codeunit: i32,
        company: Option<String>,
        record: Option<Value>,
    ) -> Result<i32, Signal> {
        Session::start_background_session(self, codeunit, company, record, None)
    }
    fn start_background_session_timeout(
        &mut self,
        codeunit: i32,
        company: Option<String>,
        record: Option<Value>,
        timeout_ms: i64,
    ) -> Result<i32, Signal> {
        Session::start_background_session(self, codeunit, company, record, Some(timeout_ms))
    }
    fn enum_members(&self, id: u32) -> Option<Vec<(i32, String)>> {
        Some(self.read_enum(id).enum_values.clone())
    }
    fn enum_member_list(&self, id: u32) -> Option<Vec<(i32, String)>> {
        let mut members = self.enum_members(id)?;
        self.enum_list_order(id, &mut members, |(v, _)| *v, None);
        Some(members)
    }
    fn evaluate_record_id(
        &mut self,
        text: &str,
        number: i64,
    ) -> Option<Result<Option<al_builtins::value::LibraryValue>, Signal>> {
        // Number 10 reads the bookmark form (recordid_bookmark.rs).
        Some(if number == 10 {
            self.evaluate_record_id_bookmark(text)
        } else {
            self.evaluate_record_id_text(text, number, true, false)
        })
    }
    fn evaluate_record_id_variable(
        &mut self,
        text: &str,
        number: i64,
    ) -> Option<Result<Option<al_builtins::value::LibraryValue>, Signal>> {
        Some(if number == 10 {
            self.evaluate_record_id_bookmark(text)
        } else {
            self.evaluate_record_id_text(text, number, true, true)
        })
    }
    fn table_filter_table(&mut self, table: &str) -> Option<Result<al_builtins::native::TableFilterLookup, Signal>> {
        use al_builtins::native::{TableFilterField, TableFilterLookup, TableFilterTable};
        let (object, folded) = match table_filter_object(self.engine.program.objects.heads(), table) {
            TableFilterObject::One(object, folded) => (object, folded),
            TableFilterObject::None => return Some(Ok(TableFilterLookup::NoTable)),
            TableFilterObject::Several => return Some(Ok(TableFilterLookup::KeepMain)),
        };
        if self.engine.program.objects.heads()[object].is_shell_of(al_ir::ObjKind::Table) {
            return Some(Ok(TableFilterLookup::KeepMain));
        }
        if folded {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TablefilterNamePrefix);
        }
        let Some(def) = self.engine.tables.get(object).cloned().flatten() else {
            return Some(Err(Signal::unsupported(format!(
                "Evaluate into TableFilter of a table that was not compiled ({table})"
            ))));
        };
        let fields = (0..def.fields.len())
            .map(|pos| {
                let f = &def.fields[pos];
                let mut class_caption = None;
                let declares_caption_class = self.field_property(&def, pos, "CaptionClass").is_some();
                let (caption, caption_assumed) = crate::table_filter_captions::field(self, &def, pos);
                let caption = match caption {
                    Ok(crate::recmeta::WrittenCaption::Text(c)) => Ok(c),
                    Ok(written) => {
                        if matches!(written, crate::recmeta::WrittenCaption::Class(_)) {
                            class_caption = Some(self.field_caption(&def, pos));
                        }
                        Err(format!("the caption of field {} is a CaptionClass", f.name))
                    }
                    Err(Signal::Unsupported(why)) => Err(why.into_reason()),
                    Err(_) => Err(format!("the caption of field {}", f.name)),
                };
                let options = match &f.ty {
                    al_builtins::value::RtType::Option(_) | al_builtins::value::RtType::Enum(_) => {
                        match self.members_of_field(&def, pos) {
                            Ok(Some((_, members))) => Ok(Some(members)),
                            Ok(None) => Err(format!("the members of Option field {}", f.name)),
                            Err(Signal::Unsupported(why)) => Err(why.into_reason()),
                            Err(_) => Err(format!("the members of Option field {}", f.name)),
                        }
                    }
                    _ => Ok(None),
                };
                TableFilterField {
                    number: f.id,
                    name: f.name.clone(),
                    caption,
                    class_caption,
                    declares_caption_class,
                    class_text: match self.field_caption_written(&def, pos, false) {
                        Ok(crate::recmeta::WrittenCaption::Text(c)) if declares_caption_class => Some(c),
                        _ => None,
                    },
                    caption_assumed,
                    order: crate::table_filter_captions::order(self, &def, pos),
                    disabled: self
                        .field_property(&def, pos, "Enabled")
                        .is_some_and(|v| v.eq_ignore_ascii_case("false")),
                    ty: f.ty.clone(),
                    options,
                }
            })
            .collect();
        let (caption, caption_assumed) = match crate::table_filter_captions::table(self, &def) {
            Some(caption) => (caption, true),
            None => (self.caption(&def), false),
        };
        Some(Ok(TableFilterLookup::Table(TableFilterTable {
            name: def.name.clone(),
            caption,
            caption_assumed,
            fields,
        })))
    }
    fn evaluate_field_target(&mut self, v: &Value) -> Option<Result<al_builtins::native::FieldTarget, Signal>> {
        let Value::Library(_, l) = v else { return None };
        let (rec, pos) = match &*l.borrow() {
            al_builtins::value::LibraryValue::FieldRef(r, p) | al_builtins::value::LibraryValue::KeyFieldRef(r, p) => {
                (r.clone(), *p)
            }
            al_builtins::value::LibraryValue::UserNameFieldRef { .. } => {
                return Some(Err(Signal::Unsupported(
                    "Evaluate into a FieldRef to a user-name system FlowField (not pinned)".into(),
                )));
            }
            _ => return None,
        };
        let t = match self.table(&rec) {
            Ok(t) => t,
            Err(e) => return Some(Err(e)),
        };
        let option_caption = self.field_property(&t, pos, "OptionCaption").is_some();
        let option_captions = match (option_caption, &t.fields[pos].ty) {
            (true, al_builtins::value::RtType::Option(_)) => match self.members_of_field(&t, pos) {
                Ok(Some((_, members))) => {
                    Some(members.iter().map(|(_, _, c)| c.as_str()).collect::<Vec<_>>().join(","))
                }
                Ok(None) => None,
                Err(e) => return Some(Err(e)),
            },
            _ => None,
        };
        Some(Ok(al_builtins::native::FieldTarget {
            ty: t.fields[pos].ty.clone(),
            option_caption,
            option_captions,
            rec,
            pos,
        }))
    }
    fn enum_captions(&self, id: u32) -> Vec<(i32, String)> {
        let o = self.read_enum(id);
        if let Ok(Some(t)) = self.enum_captions_translated(id) {
            return t;
        }
        let mut captions = o.enum_captions.clone();
        for (v, c) in self.enum_ml_captions(id, None).unwrap_or_default() {
            captions.retain(|(w, _)| *w != v);
            captions.push((v, c));
        }
        captions
    }
    fn enum_source_captions(&self, id: u32) -> Option<Vec<(i32, String)>> {
        matches!(self.enum_captions_translated(id), Ok(Some(_)))
            .then(|| self.engine.program.objects[id as usize].enum_captions.clone())
    }
    fn commit(&mut self) -> Result<(), Signal> {
        self.commit_builtin()
    }
    fn ret_used(&self) -> bool {
        self.ret_used
    }
    fn ui_message(&mut self, text: String) -> Result<(), Signal> {
        Session::ui_message(self, text)
    }
    fn ui_hyperlink(&mut self, url: String) -> Result<bool, Signal> {
        Session::ui_hyperlink(self, url)
    }
    fn ui_confirm(&mut self, question: String, default: bool) -> Result<bool, Signal> {
        Session::ui_confirm(self, question, default)
    }
    fn ui_str_menu(&mut self, options: String, default: i32, instruction: String) -> Result<i32, Signal> {
        Session::ui_str_menu(self, options, default, instruction)
    }
    fn ui_session_settings(&mut self, settings: Value) -> Result<Option<Value>, Signal> {
        Session::ui_session_settings(self, settings)
    }
    fn ui_send_notification(&mut self, notification: Value, id: [u8; 16]) -> Result<Option<Value>, Signal> {
        Session::ui_send_notification(self, notification, id)
    }
    fn ui_recall_notification(&mut self, notification: Value, id: [u8; 16]) -> Result<bool, Signal> {
        Session::ui_recall_notification(self, notification, id)
    }
    fn new_guid(&mut self) -> [u8; 16] {
        self.fresh_guid()
    }
}

/// A version 4 Guid (RFC 4122) that is a pure function of the host seed and a counter, so every
/// byte looks random and a run is still repeatable (ADR-006: no OS randomness in the core;
/// ADR-009: determinism is allowed where AL cannot tell the difference). The bytes are two
/// SplitMix64 outputs; the version nibble is 4 and the variant bits are `10`.
pub(crate) fn guid_for(key: u64, n: u64) -> [u8; 16] {
    let mut g = raw_guid_for(key, n);
    g[6] = 0x40 | (g[6] & 0x0F);
    g[8] = 0x80 | (g[8] & 0x3F);
    g
}

/// The bytes of [`guid_for`] before the version and variant bits are set: the form of the SystemId the
/// platform gives a new row, which is not RFC 4122 version 4 (corpus:"Probe Guid Form":
/// SystemId_OfNewRows_IsNotVersion4).
pub(crate) fn raw_guid_for(key: u64, n: u64) -> [u8; 16] {
    let mut state = key ^ n.wrapping_mul(0x9E37_79B9_7F4A_7C15);
    let mut next = || {
        state = state.wrapping_add(0x9E37_79B9_7F4A_7C15);
        let mut z = state;
        z = (z ^ (z >> 30)).wrapping_mul(0xBF58_476D_1CE4_E5B9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94D0_49BB_1331_11EB);
        z ^ (z >> 31)
    };
    let mut g = [0u8; 16];
    g[..8].copy_from_slice(&next().to_be_bytes());
    g[8..].copy_from_slice(&next().to_be_bytes());
    g
}

impl Session {
    /// The next Guid of the session: `CreateGuid`, a row's SystemId, the ids of media and tasks.
    /// `CreateGuid` is a version 4 Guid (corpus:"Probe Guid Form"/CreateGuid_IsVersion4).
    pub(crate) fn fresh_guid(&mut self) -> [u8; 16] {
        self.next_guid += 1;
        guid_for(self.guid_key, self.next_guid)
    }

    /// The SystemId of a new row: not a version 4 Guid.
    pub(crate) fn fresh_system_id(&mut self) -> [u8; 16] {
        self.next_guid += 1;
        raw_guid_for(self.guid_key, self.next_guid)
    }
}

pub(crate) fn base_slot_missing(slot: usize) -> Signal {
    Signal::unsupported(format!(
        "internal error: the base object's instance has no global slot {slot}"
    ))
}

/// How a path is compared with the pending ones: case folded and with `/` for `\`, so a different spelling of the
/// same file is still the file (a superset of what the file system would call equal, which only refuses more).
pub(crate) fn pending_key(path: &str) -> String {
    path.replace('\\', "/").to_lowercase()
}

/// The bytes a file whose content the runtime does not hold is written with: a placeholder report output
/// (`fs_write_placeholder`), or no bytes for content never produced (`fs_write_unproduced`). That is `bytes`, and a rendered
/// text's mark after them when they would not show a later session that they are a report output (`Session::outside_output_mark`
/// finds nothing in them: AL wrote over a placeholder's header or a rendered text's mark in place, or there are no bytes).
/// While the session holds the file's mark, no read of its content answers and its size answers only a comparison with 0
/// (a file of content never produced answers no look at all), so the added bytes are seen by no AL code; a later session or
/// process refuses the content, as it does for every report output it did not write, instead of reading the runtime's
/// stand-in or an empty file as the file's content (al-runner issue 9138).
fn marked_file_bytes(bytes: &[u8]) -> std::borrow::Cow<'_, [u8]> {
    if outside_kind(bytes, true).is_some() {
        return bytes.into();
    }
    let mark = al_builtins::rendered_text::mark_text(0, al_builtins::rendered_text::Form::Changed);
    [bytes, mark.as_bytes()].concat().into()
}

/// The kind of report output the runtime wrote that `bytes` are: a placeholder's, when `header` and they start with its
/// header (`report_placeholder::outside_format`), or [`MARKED_KIND`], when they hold a rendered text's mark
/// (`al_builtins::rendered_text::bytes_hold`).
fn outside_kind(bytes: &[u8], header: bool) -> Option<&'static str> {
    match crate::report_placeholder::outside_format(bytes).filter(|_| header) {
        Some(f) => Some(f.name()),
        None if al_builtins::rendered_text::bytes_hold(bytes) => Some(MARKED_KIND),
        None => None,
    }
}

/// What a file that holds a rendered text's mark is: a text with rendered content, or a file [`marked_file_bytes`] gave
/// the mark (a report output written over in place, or content never produced).
const MARKED_KIND: &str = "text with rendered content, or report output whose content is not held,";

impl Session {
    /// The placeholder mark of the bytes of the file at `path`, which this session holds no mark for, when they are a report
    /// output the runtime wrote (al-runner issues 8702, 8703; [`outside_kind`]). An earlier session or another process wrote
    /// the file, and its mark lived only there; read without it, the placeholder's markup would answer as BC's rendering and
    /// the mark's bytes would form a rendered text past the checks of `rendered_text::read_whole`. `File.Open` gives the open
    /// file this mark (`fs_read_to_open`), so it opens, its size answers as a placeholder's, a copy carries it, and a read of
    /// the content is refused (`al_builtins::placeholder_output`); every other read of the bytes is refused in `fs_read`. A
    /// byte copy (`fs_read_to_move`) keeps the bytes, so the copy gets the same mark when it is read.
    ///
    /// A file whose bytes this session wrote itself with content it knows (`PlaceholderFiles::is_own`) is read as it was
    /// written, as any file AL wrote (corpus:"LT P110 File Streams"/P110_OutStreamThenInStream): a placeholder's header at its start is
    /// AL's text (al-runner issue 9139). A rendered text's mark in it is still refused: no AL value the session knows holds
    /// one unmarked.
    pub(crate) fn outside_output_mark(&self, path: &str, bytes: &[u8]) -> Option<Arc<str>> {
        let kind = outside_kind(bytes, !self.placeholder_files.is_own(path, bytes))?;
        Some(al_builtins::placeholder_output::outside_mark(kind))
    }

    /// A write over `path` ends the file's mark: what was there is gone.
    fn end_file_mark(&mut self, path: &str) {
        if !self.render_pending_files.is_empty() {
            self.render_pending_files.remove(&pending_key(path));
        }
    }

    /// The mark of a file that holds a placeholder report output (`al_builtins::placeholder_output`).
    pub(crate) fn placeholder_file_mark(&self, path: &str) -> Option<Arc<str>> {
        if self.render_pending_files.is_empty() {
            return None;
        }
        self.render_pending_files
            .get(&pending_key(path))
            .filter(|m| al_builtins::placeholder_output::is_placeholder(m))
            .cloned()
    }

    /// Drops the mark of a file that holds a placeholder report output, for a delete of the file: a delete looks at no byte
    /// (ADR-040 amendment 2026-11-11). AL `File.Erase` of a saved report file after it was opened, copied and closed:
    /// corpus:"LT AM OP File Facts"/Describe. The DotNet delete calls it only for the shape
    /// corpus:"LT HSF Round Trip"/DeleteFacts pins (`placeholder_files.rs`). Whether the path held one.
    pub(crate) fn forget_placeholder_file(&mut self, path: &str) -> bool {
        if self.placeholder_file_mark(path).is_none() {
            return false;
        }
        self.render_pending_files.remove(&pending_key(path));
        true
    }

    /// Refuses a look at a file whose rendered output was never produced (ADR-040).
    pub(crate) fn refuse_pending_file(&self, path: &str) -> Result<(), Signal> {
        if self.render_pending_files.is_empty() {
            return Ok(());
        }
        match self.render_pending_files.get(&pending_key(path)) {
            Some(report) => Err(al_builtins::stream::render_pending_error(report)),
            None => Ok(()),
        }
    }
}

impl Session {
    /// Whether the report's region was set after `CurrReport.Language := n` as one of the pairs corpus:"BD Region Tests" measures.
    fn region_language_pinned_for(&self, n: i32) -> bool {
        n == 1033
            || self
                .report
                .format_region
                .as_deref()
                .is_some_and(|r| crate::reports::format_region::language_region_pinned(n, r))
    }
}

impl Session {
    /// Why a Record filter operation refuses under a session culture (ADR-012 amendment 2026-12-08): a filter text is
    /// a cell of its own and no probe measured it in any culture, so every one of them refuses instead of reading or
    /// writing en-US text. The measured de-DE cells (`SetFilter` of `1,5` on a Decimal and its `GetFilter`) follow
    /// with the probe, which needs the field type and the stored filter text.
    pub(crate) fn culture_filter_refusal(
        &self,
        method: al_builtins::record_op::RecordOp,
        rec: &crate::records::Rec,
        args: &[Value],
    ) -> Option<al_builtins::native::Signal> {
        use al_builtins::record_op::RecordOp;
        let culture = self.session_culture?;
        // The culture owner decides which cultures a probe measured (ADR-012 amendment 2026-12-08): the
        // culture-dependent cells are served under de-DE only, and every other non-en-US culture refuses, naming the
        // builtin and the culture.
        let guarded = matches!(
            method,
            RecordOp::CopyFilter
                | RecordOp::CopyFilters
                | RecordOp::GetFilter
                | RecordOp::GetFilters
                | RecordOp::GetView
                | RecordOp::SetFilter
                | RecordOp::SetRange
                | RecordOp::SetRecFilter
                | RecordOp::SetView
        );
        if !guarded {
            return None;
        }
        // A filter method names one field. Its text is culture-dependent for a Decimal, a Date and a DateTime, which
        // the culture owner serves only in a culture a probe measured. A Text, Code, Guid, Option or Integer
        // filter text has no culture effect (measured in a de-DE session on 2026-12-09): SetFilter `ABC|DE` and
        // SetRange `ABC` read back as written, a Guid filter as its canonical `{...}` text and an Option or Integer
        // filter as its name or digits. A Boolean filter reads the language's word (measured in de-DE on 2026-12-09),
        // so it is served only in the measured language 1031 of a culture a probe measured; an Enum filter reads the
        // current language's captions before the names, which no probe measured in a culture session, so it refuses in
        // every culture. Every other field type's filter text is culture-dependent and unmeasured, and so is every operation
        // that lists several fields.
        if matches!(method, RecordOp::SetFilter | RecordOp::SetRange | RecordOp::GetFilter)
            && let Ok(table) = self.table(rec)
            && let Some(field) = match args.first() {
                // The first argument is the field's position in the table's schema (`setrange_convert`), not its id.
                Some(Value::Integer(n)) => usize::try_from(*n).ok().and_then(|p| table.fields.get(p)),
                Some(value) => al_builtins::native::text_of(value)
                    .and_then(|t| table.fields.iter().find(|f| f.name.eq_ignore_ascii_case(t.as_str()))),
                None => None,
            }
        {
            use al_builtins::value::RtType;
            // A Boolean filter text is the session language's word (`Ja`/`Nein` in German, measured 2026-12-09); the
            // words are language-dependent, and only the measured session language 1031 is served, even when AL set a
            // measured language in another culture.
            if matches!(field.ty, RtType::Boolean) {
                let language = self.global_language();
                if !al_builtins::culture::measured(al_builtins::culture::CultureBuiltin::FilterText, culture) {
                    return Some(al_builtins::culture::refusal(
                        al_builtins::culture::CultureBuiltin::FilterText,
                        culture,
                    ));
                }
                if !al_builtins::culture::boolean_filter_language_measured(culture, language) {
                    return Some(al_builtins::culture::refusal_named(
                        &format!("a filter on a Boolean field in language {language}"),
                        culture,
                    ));
                }
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::SessionCultureDeBooleanFilters);
                return None;
            }
            if matches!(field.ty, RtType::Decimal | RtType::Date | RtType::DateTime) {
                if !al_builtins::culture::measured(al_builtins::culture::CultureBuiltin::FilterText, culture) {
                    return Some(al_builtins::culture::refusal(
                        al_builtins::culture::CultureBuiltin::FilterText,
                        culture,
                    ));
                }
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::SessionCultureDeFilterTexts);
                return None;
            }
            // An Enum filter reads the current language's captions before the member names (al-builtins
            // `filter.rs` `parse_filter`, al-vm `views.rs` `enum_filter_members`); no probe measured that ordering in a
            // culture session, so every Enum filter refuses there. A typed Enum value of SetRange reads no text but
            // sets an Enum filter, so it refuses for that reason.
            if matches!(field.ty, RtType::Enum(_)) {
                return Some(al_builtins::culture::refusal_named(
                    "a filter on an Enum field",
                    culture,
                ));
            }
            if matches!(
                field.ty,
                RtType::Text(_) | RtType::Code(_) | RtType::Guid | RtType::Option(_) | RtType::Integer
            ) {
                // The same text in every culture: the de-DE measurement pins that, and another culture records no
                // de-DE assumption.
                if al_builtins::culture::measured(al_builtins::culture::CultureBuiltin::FilterText, culture) {
                    al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::SessionCultureDeFilterTexts);
                }
                return None;
            }
            return Some(al_builtins::culture::refusal_named(
                &format!(
                    "a filter on a {} field",
                    al_builtins::describe::Describe::describe(&field.ty)
                ),
                culture,
            ));
        }
        // The view cell a real de-DE session measured on 2026-12-09 (assumption `session-culture-de-view-text`): one
        // `>` filter on a Decimal field is the one text GetView, GetFilters, CopyFilter and SetView serve. No probe
        // measured it in another culture.
        if !al_builtins::culture::measured(al_builtins::culture::CultureBuiltin::FilterText, culture) {
            return Some(al_builtins::culture::refusal(
                al_builtins::culture::CultureBuiltin::FilterText,
                culture,
            ));
        }
        if let Ok(table) = self.table(rec) {
            let language = self.global_language();
            let measured = match method {
                RecordOp::GetView | RecordOp::GetFilters => {
                    crate::Session::culture_filters_measured(rec, &table, culture, language)
                }
                RecordOp::CopyFilter => match args {
                    [Value::Integer(from), Value::Record(dst), Value::Integer(to)] => {
                        let from = usize::try_from(*from).ok();
                        let to = usize::try_from(*to).ok();
                        from.zip(to).is_some_and(|(from, to)| {
                            self.table(dst).is_ok_and(|dt| {
                                crate::Session::culture_copy_filter_measured(&table, from, &dt, to, culture, language)
                            })
                        })
                    }
                    _ => false,
                },
                RecordOp::SetView => args
                    .first()
                    .and_then(al_builtins::native::text_of)
                    .is_some_and(|view| self.culture_view_text_measured(&table, view.as_str())),
                // A wholesale copy writes no text of its own; every field it filters must serve its text under a
                // culture (assumption `session-culture-de-filter-texts`).
                RecordOp::CopyFilters => match args.first() {
                    Some(Value::Record(src)) => self
                        .table(src)
                        .is_ok_and(|st| crate::Session::culture_copied_filters_measured(src, &st, culture, language)),
                    _ => false,
                },
                RecordOp::SetRecFilter => {
                    crate::Session::culture_rec_filter_fields_measured(rec, &table, culture, language)
                }
                _ => false,
            };
            if measured {
                match method {
                    RecordOp::CopyFilters | RecordOp::SetRecFilter => al_builtins::assumptions::assume(
                        al_builtins::assumptions::Assumption::SessionCultureDeFilterTexts,
                    ),
                    _ => {
                        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::SessionCultureDeViewText)
                    }
                }
                return None;
            }
            let reason = match method {
                RecordOp::CopyFilter => {
                    use al_builtins::value::RtType;
                    let enum_field = match args {
                        [Value::Integer(from), Value::Record(dst), Value::Integer(to)] => {
                            let source = usize::try_from(*from)
                                .ok()
                                .and_then(|p| table.fields.get(p))
                                .is_some_and(|f| matches!(f.ty, RtType::Enum(_)));
                            let target = usize::try_from(*to).ok().is_some_and(|to| {
                                self.table(dst).ok().is_some_and(|dt| {
                                    dt.fields.get(to).is_some_and(|f| matches!(f.ty, RtType::Enum(_)))
                                })
                            });
                            source || target
                        }
                        _ => false,
                    };
                    if enum_field {
                        "a filter on an Enum field"
                    } else {
                        "a filter text"
                    }
                }
                RecordOp::CopyFilters => match args.first() {
                    Some(Value::Record(src))
                        if self
                            .table(src)
                            .is_ok_and(|st| crate::Session::culture_copied_filters_enum(src, &st)) =>
                    {
                        "a filter on an Enum field"
                    }
                    _ => "a filter text",
                },
                RecordOp::SetRecFilter if crate::Session::culture_rec_filter_enum(rec, &table) => {
                    "a filter on an Enum key field"
                }
                _ => "a filter text",
            };
            return Some(al_builtins::culture::refusal_named(reason, culture));
        }
        Some(al_builtins::culture::refusal_named("a filter text", culture))
    }

    /// A Record method called from AL code (`Ctx::record`); `written` says how the values of `Record.SetRange` are written
    /// where lowering tells it (al-vm `setrange_convert`).
    fn al_record(
        &mut self,
        method: al_builtins::record_op::RecordOp,
        rec: Option<&mut Value>,
        args: &mut [Value],
        written: Option<crate::setrange_convert::Written>,
    ) -> Result<Value, Signal> {
        use crate::setrange_convert::Call;
        match rec {
            Some(Value::Record(rc)) => {
                let rc = rc.clone();
                // A Record write inside a CaptionClass expression whose runs have no pinned number (`pages/caption_runs.rs`).
                if let Some(why) = self.caption_write_refusal(method) {
                    return Err(Signal::unsupported(why));
                }
                if let Some(signal) = self.culture_filter_refusal(method, &rc, args) {
                    return Err(signal);
                }
                let kind = crate::sequence_start::TableCall::Record {
                    op: crate::sequence_start::RecordCall::of(method, args),
                    temporary: rc.borrow().temporary,
                };
                // A value of another type than the field's (`setrange_convert`), raised where the call's own errors are.
                let call = match method {
                    al_builtins::record_op::RecordOp::SetRange => Some(Call::RecordSetRange),
                    al_builtins::record_op::RecordOp::SetFilter => Some(Call::RecordSetFilter),
                    _ => None,
                };
                self.al_table_call(kind, |s| {
                    if let Some(call) = call {
                        s.record_setrange_convert(call, &rc, args, written)?;
                    }
                    if method == al_builtins::record_op::RecordOp::Validate {
                        // `Record.Validate` in AL code (registry `Record.Validate#1`).
                        return s.validate_at(crate::records::ValidateSite::AlRecordValidate, &rc, args);
                    }
                    // Taken by the SetFilter of `record_op_inner` (`setfilter_empty_or_side`).
                    s.setfilter_from_al = method == al_builtins::record_op::RecordOp::SetFilter;
                    // A Record variable's `Insert()` under the test runner's permission sets (`runner_sets_insert.rs`).
                    if s.runner_permission_sets && method == al_builtins::record_op::RecordOp::Insert && args.is_empty()
                    {
                        s.runner_sets_insert(&rc)?;
                    }
                    let before = s.begin_al_record_call(method, &rc);
                    let r = s.record_op_from_al(method, &rc, args);
                    s.end_al_record_call(before);
                    s.setfilter_from_al = false;
                    r
                })
            }
            other => Err(Signal::unsupported(format!(
                "record method {method} on {}",
                other.describe()
            ))),
        }
    }
}

/// What [`table_filter_object`] finds.
enum TableFilterObject {
    /// The object, with whether only the Unicode or prefix stage found it.
    One(usize, bool),
    None,
    /// Two tables have the number or the name (in different apps): not measured, main's MetadataNotFound text stays.
    Several,
}

/// The object of the table a TableFilter table part names. Every table head is a candidate, also one the run did not compile
/// (the caller keeps main's error for it): BC picks among all tables of the app and its dependencies, also those nothing
/// references (corpus PR 1890, format-evaluate/tablefilter-neutral/TableFilterNameResolveR1.al:1621 LowestId_AcrossApps).
/// 1. A number: the table with that id (corpus:"TableFilter Evaluate Tests"/TableFilter_Evaluate_NumericIds_NormalizesValue).
/// 2. The one table whose name equals the text in ASCII casing (corpus:"W4 Platform Tests"/TableFilterEvaluate_AcceptedForms).
///    A number this does not find (a sign, or too many digits for an id) finds nothing, as on main.
/// 3. Under the assumption tablefilter-name-prefix (`al_builtins::native::table_filter_name_match`): the one table whose name
///    equals it with Unicode case rules (TableFilterNameResolveR1.al:465 Unicode_TableNames `TNX ärger a`), else the lowest id
///    among the tables whose name starts with it, also in the middle of a word (TableFilterNameResolve.al TableName_PrefixOrder
///    `TNR Ord` gives `TNR Ord B` 82928, not `TNR Ord A` 82929; TableFilterNameResolveR1.al:781 DeclarationOrder_TablesAndFields,
///    :1621 LowestId_AcrossApps: a dependency table with a lower id wins, an exact name wins over a lower id).
fn table_filter_object(heads: &[al_ir::ObjectHead], text: &str) -> TableFilterObject {
    use al_builtins::native::{NameMatch, table_filter_name_match, table_filter_number_text};
    let tables = || {
        heads
            .iter()
            .enumerate()
            .filter(|(_, o)| o.kind == al_ir::ObjKind::Table)
    };
    let found = |found: Vec<usize>, folded: bool| match found.as_slice() {
        [] => TableFilterObject::None,
        [object] => TableFilterObject::One(*object, folded),
        _ => TableFilterObject::Several,
    };
    if let Ok(n) = text.parse::<u32>() {
        return found(
            tables().filter(|(_, o)| o.id == Some(n)).map(|(i, _)| i).collect(),
            false,
        );
    }
    let exact: Vec<usize> = tables()
        .filter(|(_, o)| o.name.eq_ignore_ascii_case(text))
        .map(|(i, _)| i)
        .collect();
    if !exact.is_empty() || table_filter_number_text(text) {
        return found(exact, false);
    }
    let folded = |m: NameMatch| tables().filter(move |(_, o)| table_filter_name_match(&o.name, text) == Some(m));
    let equal: Vec<usize> = folded(NameMatch::Equal).map(|(i, _)| i).collect();
    if !equal.is_empty() {
        return found(equal, true);
    }
    folded(NameMatch::Prefix)
        .filter_map(|(i, o)| Some((i, o.id?)))
        .min_by_key(|(_, id)| *id)
        .map_or(TableFilterObject::None, |(object, _)| {
            TableFilterObject::One(object, true)
        })
}

#[cfg(test)]
mod conformance {
    /// ADR-001: the compiled program is shared across threads; sessions are not.
    #[test]
    fn engine_is_send_and_sync() {
        fn assert_send_sync<T: Send + Sync>() {}
        assert_send_sync::<super::Engine>();
    }
}

#[cfg(test)]
mod file_bytes {
    use super::{marked_file_bytes, outside_kind};
    use crate::report_placeholder::Format;
    use al_builtins::rendered_text::{Form, mark_text};

    /// A placeholder whose header AL wrote over in place gets a rendered text's mark after it, so a later session still
    /// sees a report output (al-runner issue 9138); one that still shows it is written as it is.
    #[test]
    fn a_written_over_placeholder_keeps_bytes_a_later_session_refuses() {
        let mut pdf = Format::Pdf.bytes();
        assert_eq!(marked_file_bytes(&pdf).as_ref(), pdf.as_slice());
        pdf[..5].copy_from_slice(b"XXXXX");
        assert_eq!(outside_kind(&pdf, true), None);
        let written = marked_file_bytes(&pdf);
        assert!(written.starts_with(&pdf));
        assert!(outside_kind(&written, true).is_some());
        // Written again after a later write in place: the added mark is found, nothing more is added.
        assert_eq!(marked_file_bytes(&written).as_ref(), written.as_ref());
        let rendered = mark_text(3, Form::Whole).into_bytes();
        assert_eq!(marked_file_bytes(&rendered).as_ref(), rendered.as_slice());
        let over = marked_file_bytes(b"ABCDEFG");
        assert!(outside_kind(&over, true).is_some());
    }

    /// A file whose content was never produced holds bytes a later session refuses, not an empty file it would read as
    /// empty (the same wrong result as al-runner issue 9138).
    #[test]
    fn an_unproduced_file_keeps_bytes_a_later_session_refuses() {
        let mut s = crate::session_fields::tests::session();
        al_builtins::native::Ctx::fs_write_unproduced(&mut s, "w.xlsx", al_builtins::stream::WORKBOOK_OPEN).unwrap();
        let bytes = s.host.files.read("w.xlsx").expect("written");
        assert!(outside_kind(&bytes, true).is_some());
    }

    /// A placeholder's header is no report output in a file the session wrote itself (al-runner issue 9139); a rendered
    /// text's mark still is.
    #[test]
    fn a_header_counts_only_when_the_session_did_not_write_the_file() {
        let html = Format::Html.bytes();
        assert!(outside_kind(&html, true).is_some());
        assert_eq!(outside_kind(&html, false), None);
        let rendered = mark_text(0, Form::Whole).into_bytes();
        assert!(outside_kind(&rendered, false).is_some());
    }
}
