//! `Report.RdlcLayout`, `WordLayout` and `ExcelLayout` of a report with a rendering section (corpus:"LT TRL Resource Rows").

use crate::Session;
use al_builtins::native::{Signal, unsupported};
use al_builtins::value::Value;

impl Session {
    /// The bytes of the RDLC layout file report `object` names with `DefaultRenderingLayout`, when it declares no
    /// `RDLCLayout`, `WordLayout`, `ExcelLayout` or `DefaultLayout` property and the app holds the file.
    pub(crate) fn default_rdlc_layout_file(&self, object: usize) -> Option<Vec<u8>> {
        let o = &self.engine.program.objects[object];
        let r = o.report.as_ref()?;
        let prop = |name: &str| {
            o.properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case(name))
                .map(|(_, v)| v.trim().trim_matches('"').to_string())
        };
        if ["RDLCLayout", "WordLayout", "ExcelLayout", "DefaultLayout"]
            .iter()
            .any(|p| prop(p).is_some())
        {
            return None;
        }
        let default = prop("DefaultRenderingLayout")?;
        let layout = r
            .rendering_layouts
            .iter()
            .find(|l| l.name.eq_ignore_ascii_case(&default))
            .filter(|l| l.kind == "rdlc")?;
        self.engine
            .program
            .apps
            .get(o.app as usize)?
            .layout_files
            .iter()
            .find(|(p, _)| *p == layout.path)
            .map(|(_, b)| b.clone())
    }

    /// The result of `Report.<kind>Layout` used, on a report with a rendering section and neither a legacy layout property
    /// nor a reportextension (corpus:"LT TRL Resource Rows"/FreshTenant_AllRows, corpus:"LT TRL Resource Rows"/WordLayout_Stream_VsFile, corpus:"LT TRL Resource Rows"/RdlcAndExcelLayout_Stream_VsFile, corpus:"LT TRL Resource Rows"/LayoutOfWrongKind_Returned WordLayout_Stream_VsFile,
    /// RdlcAndExcelLayout_Stream_VsFile, LayoutOfWrongKind_Returned): the one layout of the asked kind gives its file's bytes
    /// and Yes; no layout of the kind gives No for Word and Excel, and Yes with an empty stream for RDLC. Two layouts of a
    /// kind are not pinned. `None`: another shape, the caller decides.
    pub(crate) fn rendering_layout_stream(
        &self,
        object: usize,
        kind: &str,
        stream: Option<&Value>,
    ) -> Option<Result<Value, Signal>> {
        let o = &self.engine.program.objects[object];
        let r = o.report.as_ref()?;
        let has = |name: &str| o.properties.iter().any(|(k, _)| k.eq_ignore_ascii_case(name));
        let legacy = ["RDLCLayout", "WordLayout", "ExcelLayout", "DefaultLayout"]
            .iter()
            .any(|p| has(p));
        if r.processing_only || !r.extensions.is_empty() || legacy || r.rendering_layouts.is_empty() {
            return None;
        }
        let want = kind.to_ascii_lowercase();
        let of_kind: Vec<_> = r.rendering_layouts.iter().filter(|l| l.kind == want).collect();
        // As a statement, only the one layout of the asked kind: BC fills the stream without an error, and a Tenant Report
        // Layout row imports it (corpus:"LT UDA Tests"/LayoutBytes RDLC, Word and Excel of a
        // report whose default is Word; corpus:"LT UDL Tests"/UDL_UserDefinedWordLayout_ReportLayoutListRow, corpus:"LT UDL Tests"/UDL_UserDefinedExcelLayout_ReportLayoutListRow; corpus:"LT Y6 Tenant Report Layout":
        // 35-89 for the default RDLC layout gives the file). No layout of the kind as a statement is not pinned.
        if of_kind.len() > 1 || (!self.ret_used && of_kind.len() != 1) {
            return None;
        }
        let path = of_kind.first().map(|l| l.path.clone());
        let app = o.app as usize;
        Some(self.rendering_layout_into(object, kind, stream, app, path))
    }

    /// `Report.RdlcLayout` as a statement on a report whose DefaultRenderingLayout is an RDLC layout with a file gives the file
    /// (reports/runtime/Y6TenantReportLayoutRows.al:35-89, corpus master: Layout.ImportStream of it has a value, and Tenant Report
    /// Layout takes it as the report's layout). `None`: another shape, the caller decides.
    pub(crate) fn default_rdlc_layout_stream(
        &self,
        object: usize,
        kind: &str,
        stream: Option<&Value>,
    ) -> Option<Result<Value, Signal>> {
        let r = self.engine.program.objects[object].report.as_ref()?;
        if kind != "RDLC" || self.ret_used || !r.extensions.is_empty() {
            return None;
        }
        let bytes = self.default_rdlc_layout_file(object)?;
        let Some(stream) = stream else {
            return Some(unsupported("Report.RdlcLayout without a stream"));
        };
        let layout = match self.rdlc_layout_stream(object, bytes) {
            Ok(layout) => layout,
            Err(e) => return Some(Err(e)),
        };
        if !al_builtins::stream::create_in_of(stream, layout, al_builtins::stream::Made::Other) {
            return Some(unsupported(
                "Report.RdlcLayout into a stream that was created (what it does to the stream is not pinned)",
            ));
        }
        Some(Ok(Value::Boolean(true)))
    }

    /// `Report.RdlcLayout` and `Report.WordLayout` as a statement on a report that names an RDLC and a Word layout file with the
    /// legacy properties and `DefaultLayout = Word`, and has no rendering section, no `ExcelLayout` and no reportextension: the
    /// stream reads the file the app holds (corpus PR 1978 ImageHandlerResourceStreams.al GetImageSize_RdlcLayoutStream, :181,
    /// and GetImageSize_WordLayoutStream, :207: report "RXD Decl Word", the next copy gives 2786 and 5894 bytes, the sizes of
    /// its two files; assumption `image-handler-measured-images`: only the length is measured). `None`: another shape, the caller
    /// decides (it refuses).
    pub(crate) fn legacy_layout_stream(
        &self,
        object: usize,
        kind: &str,
        stream: Option<&Value>,
    ) -> Option<Result<Value, Signal>> {
        let o = &self.engine.program.objects[object];
        let r = o.report.as_ref()?;
        let prop = |name: &str| {
            o.properties
                .iter()
                .find(|(k, _)| k.eq_ignore_ascii_case(name))
                .map(|(_, v)| v.as_str())
        };
        let measured = ["RDLCLayout", "WordLayout", "DefaultLayout"]
            .iter()
            .all(|p| prop(p).is_some())
            && prop("DefaultLayout").is_some_and(|v| v.trim().eq_ignore_ascii_case("Word"))
            && prop("ExcelLayout").is_none()
            && prop("DefaultRenderingLayout").is_none();
        let (property, made) = match kind {
            "RDLC" => ("RDLCLayout", al_builtins::stream::Made::RdlcLayout),
            "Word" => ("WordLayout", al_builtins::stream::Made::WordLayout),
            _ => return None,
        };
        if self.ret_used || !measured || !r.extensions.is_empty() || !r.rendering_layouts.is_empty() {
            return None;
        }
        let path = crate::report_layout_export::layout_file_path(&crate::recmeta::string_literal(prop(property)?)?);
        let file = self
            .engine
            .program
            .apps
            .get(o.app as usize)?
            .layout_files
            .iter()
            .find(|(p, _)| *p == path)
            .map(|(_, b)| b.clone())?;
        let Some(stream) = stream else {
            return Some(unsupported(format!("Report.{kind}Layout without a stream")));
        };
        // The Word layout stream is the file as it is (the RDLC one has its own entry, `rdlc_layout_stream`): only its length is measured.
        if made == al_builtins::stream::Made::WordLayout {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ImageHandlerMeasuredImages);
        }
        Some(self.layout_file_into(object, kind, stream, file, made))
    }

    fn rendering_layout_into(
        &self,
        object: usize,
        kind: &str,
        stream: Option<&Value>,
        app: usize,
        path: Option<String>,
    ) -> Result<Value, Signal> {
        let Some(stream) = stream else {
            return unsupported(format!("Report.{kind}Layout without a stream"));
        };
        let created = || {
            unsupported(format!(
                "Report.{kind}Layout into a stream that was created (what it does to the stream is not pinned)"
            ))
        };
        let Some(path) = path else {
            // No layout of the kind.
            if kind == "RDLC" {
                return if al_builtins::stream::create_empty_in(stream) {
                    Ok(Value::Boolean(true))
                } else {
                    created()
                };
            }
            return if al_builtins::stream::mark_not_initialized(stream) {
                Ok(Value::Boolean(false))
            } else {
                created()
            };
        };
        let file = self
            .engine
            .program
            .apps
            .get(app)
            .and_then(|a| a.layout_files.iter().find(|(p, _)| *p == path).map(|(_, b)| b.clone()));
        let Some(file) = file else {
            // As a statement the call fills the stream without an error on BC (reports/layouts-saveas/
            // corpus:"LT UDA Tests"/LayoutBytes, corpus:"LT UDL Tests"/UDL_UserDefinedWordLayout_ReportLayoutListRow, corpus:"LT UDL Tests"/UDL_UserDefinedExcelLayout_ReportLayoutListRow): the compiler generated the
            // file, whose bytes the stream carries unread. Only an app built from source: an app read from a package holds its
            // layout files there (`App::layout_source`), and a file the runner does not hold there was not generated.
            let from_source = self
                .engine
                .program
                .apps
                .get(app)
                .is_some_and(|a| a.layout_source.is_none());
            if !self.ret_used && from_source {
                let mark = al_builtins::stream::layout_file_generated_mark(kind);
                return if al_builtins::stream::create_in_pending(stream, &mark) {
                    Ok(Value::Boolean(true))
                } else {
                    created()
                };
            }
            return unsupported(format!(
                "Report.{kind}Layout of a layout whose file the app does not hold"
            ));
        };
        self.layout_file_into(object, kind, stream, file, al_builtins::stream::Made::Other)
    }

    /// The stream of `Report.<kind>Layout` reads `file`. `made` is `Made::RdlcLayout` or `Made::WordLayout` only for the shape the ImageHandler
    /// constructor measured ([`Self::legacy_layout_stream`]); every other path keeps `Made::Other`, as on main.
    fn layout_file_into(
        &self,
        object: usize,
        kind: &str,
        stream: &Value,
        file: Vec<u8>,
        made: al_builtins::stream::Made,
    ) -> Result<Value, Signal> {
        let bytes = if kind == "RDLC" {
            self.rdlc_layout_stream(object, file)?
        } else {
            file
        };
        if al_builtins::stream::create_in_of(stream, bytes, made) {
            Ok(Value::Boolean(true))
        } else {
            unsupported(format!(
                "Report.{kind}Layout into a stream that was created (what it does to the stream is not pinned)"
            ))
        }
    }
}
