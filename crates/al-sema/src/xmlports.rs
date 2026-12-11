//! XmlPort objects (Format = Xml): the schema walk, the properties and triggers the runtime
//! understands, and the IR it is lowered to.
//!
//! The runtime runs only what the corpus pins. Every property, trigger or element kind it does
//! not understand becomes a reason on the xmlport, so a variable of that xmlport is refused
//! statically (hard rule 4) instead of running with a guessed behaviour.
//!
//! Entry points: `RawNode`, `Layout`, `layout`, `Context`.

use crate::check::posmap::FxMap as HashMap;
use crate::members::FieldClass;
use crate::workspace::{ObjKind, Resolution, Workspace};
use al_ir as ir;
use al_syntax::ast;

/// Object properties that change nothing the runtime can observe.
const INERT_OBJECT_PROPERTIES: &[&str] = &["caption", "captionml", "permissions", "transactiontype"];

/// A schema element before its names are resolved.
pub struct RawNode {
    pub name: String,
    pub xml_name: String,
    pub kind: ir::XmlNodeKind,
    pub parent: Option<usize>,
    pub section: ast::Section,
    pub args: Vec<String>,
}

pub struct Layout {
    pub nodes: Vec<RawNode>,
    pub direction: ir::XmlDirection,
    pub format: ir::XmlFormat,
    pub field_separator: Option<String>,
    pub field_delimiter: Option<String>,
    pub record_separator: Option<String>,
    pub table_separator: Option<String>,
    pub text_encoding_declared: bool,
    /// `TextEncoding` other than UTF8, lower case, when it is pinned for the port's format.
    pub text_encoding: Option<String>,
    pub utf8: bool,
    pub xml_utf8: bool,
    pub namespaces: Vec<(String, String)>,
    /// `UseDefaultNamespace = true` without `DefaultNamespace`: BC's own namespace of the port.
    pub default_ns: Option<String>,
    pub udn_root_prefix: bool,
    pub inline_schema: bool,
    pub use_lax: bool,
    pub xml_v11: bool,
    /// `Encoding` as written.
    pub encoding: Option<String>,
    pub format_evaluate_xml: bool,
    /// `FormatEvaluate` as declared.
    pub format_evaluate_declared: Option<bool>,
    pub no_default_fields_validation: bool,
    pub preserve_whitespace: bool,
    pub reasons: Vec<String>,
    /// Reasons only running the port refuses (see `ir::XmlPort::run_unsupported`).
    pub run_reasons: Vec<String>,
    /// Reasons only an export refuses (see `ir::XmlPort::export_unsupported`).
    pub export_reasons: Vec<String>,
    /// See `ir::XmlPort::request_page`.
    pub request_page: bool,
    /// The object's own properties as written: lower-case name, trimmed value.
    pub object_properties: Vec<(String, String)>,
    /// The lower-case names of the object's own triggers (OnPreXmlPort, OnInitXmlPort, ...).
    pub object_triggers: Vec<String>,
    /// The port is a measured layout whose Namespaces no element uses (`measured_shapes::unused_prefixes`).
    pub unused_prefixes: bool,
}

mod containers;
/// `Table.Field` at the first dot outside quotes: a table name may hold a dot (`"Data Exch. Def".Code`).
mod measured_shapes;
mod table_props;

fn split_source_at_dot(source: &str) -> Option<(&str, &str)> {
    let mut quote: Option<char> = None;
    for (i, c) in source.char_indices() {
        match (quote, c) {
            (None, '"' | '\'') => quote = Some(c),
            (Some(q), c) if c == q => quote = None,
            (None, '.') => return Some((&source[..i], &source[i + 1..])),
            _ => {}
        }
    }
    None
}

fn bool_prop(value: &str) -> Option<bool> {
    match value.trim().to_ascii_lowercase().as_str() {
        "true" | "yes" => Some(true),
        "false" | "no" => Some(false),
        _ => None,
    }
}

/// The triggers each element kind may declare. Anything else is refused: only these are pinned
/// by the corpus (corpus:"Test XmlPort Advanced").
fn allowed_triggers(kind: ir::XmlNodeKind) -> &'static [&'static str] {
    use ir::XmlNodeKind as K;
    match kind {
        K::Text | K::TextAttr => &["onbeforepassvariable", "onafterassignvariable"],
        K::Field | K::FieldAttr => &["onafterassignfield", "onbeforepassfield"],
        K::Table => &[
            "onprexmlitem",
            "onaftergetrecord",
            "onafterinitrecord",
            "onbeforeinsertrecord",
            "onafterinsertrecord",
            "onbeforemodifyrecord",
            "onaftermodifyrecord",
        ],
    }
}

/// Whether node `i` is a text element or text attribute with `TextType = BigText` (checked in `visit`).
fn is_big_text(layout: &Layout, i: usize) -> bool {
    matches!(layout.nodes[i].kind, ir::XmlNodeKind::Text | ir::XmlNodeKind::TextAttr)
        && layout
            .property(i, "TextType")
            .is_some_and(|v| v.trim().eq_ignore_ascii_case("bigtext"))
}

fn allowed_properties(kind: ir::XmlNodeKind) -> &'static [&'static str] {
    match kind {
        // `NamespacePrefix` on a table or text element: exported with the prefix (xmlports/shapes-properties/
        // corpus:"LT Y17 Xp Ns Tests"/XpNs_EmptyPrefixAmongSeveral_Export, `<a:Party>`, `<a:Line>`); the import of such a port is refused when it runs.
        ir::XmlNodeKind::Table => &[
            "xmlname",
            "namespaceprefix",
            "linktable",
            "linkfields",
            // Inert for Export and Import from code, a UseRequestPage = true port included: they never open the request page
            // (corpus:"LT Y83 Misc Tests"/RequestFilterFields_Export, corpus:"LT Y83 Misc Tests"/RequestFilterFields_Import, needs the corpus bump).
            // Xmlport.Run of such a port is refused (no request page with content).
            "requestfilterfields",
            "requestfilterheading",
            "autosave",
            "autoupdate",
            "autoreplace",
            "usetemporary",
            "minoccurs",
            "maxoccurs",
            // Checked in `table_props`.
            "calcfields",
            "linktableforceinsert",
        ],
        // `Unbound = true` on a field or text node changes neither the import nor the export of a field or text attribute
        // (xmlports/shapes-properties/YXmlPortProps.al:682-722); the export of an unbound field element is refused when it runs.
        ir::XmlNodeKind::Field => &[
            "xmlname",
            "minoccurs",
            "maxoccurs",
            "width",
            "namespaceprefix",
            "autocalcfield",
            "unbound",
            "fieldvalidate",
        ],
        // `occurrence` is checked in `visit`: Required or Optional on a field attribute of a table element.
        // `FieldValidate` on a field attribute: Yes validates, No does not (corpus:"LT P121 XP FieldValAttr Test"/P121_Import).
        // `Width` on a field attribute: a column of a FixedText port (xmlports/shapes-properties/AyXmlPortAttributeWidth.al:163-260).
        // On another format it is refused in `layout_ir`.
        ir::XmlNodeKind::FieldAttr => &[
            "xmlname",
            "namespaceprefix",
            "width",
            "autocalcfield",
            "unbound",
            "occurrence",
            "fieldvalidate",
        ],
        // `occurrence` is checked in `visit`: Required or Optional on a text attribute of a text or table element.
        // `texttype` is checked in `visit`: Text or BigText on a text attribute of the root text element or of a table element.
        ir::XmlNodeKind::TextAttr => &[
            "xmlname",
            "namespaceprefix",
            "width",
            "unbound",
            "occurrence",
            "texttype",
            // Documentation only: corpus:"LT Y72 XP TextType Enum" TextTypeText_OnTextAttribute_ExportImport
            // (`textattribute(Version) { TextType = Text; Description = 'Version'; }`, export and import as without it).
            "description",
        ],
        // `texttype` is checked in `visit`: BigText or Text on a text element without children. `unbound` too, on one without
        // children (corpus:"LT Y60 UT Tests"; the VM reads its columns and refuses its export).
        ir::XmlNodeKind::Text => &[
            "xmlname",
            "namespaceprefix",
            "minoccurs",
            "maxoccurs",
            "texttype",
            "unbound",
        ],
    }
}

/// Walks the `schema` section of xmlport `obj` and checks the object's own properties.
pub fn layout(obj: &ast::Object) -> Layout {
    let mut out = Layout {
        nodes: Vec::new(),
        direction: ir::XmlDirection::Both,
        format: ir::XmlFormat::Xml,
        field_separator: None,
        field_delimiter: None,
        record_separator: None,
        table_separator: None,
        text_encoding_declared: false,
        text_encoding: None,
        utf8: false,
        xml_utf8: false,
        namespaces: Vec::new(),
        default_ns: None,
        udn_root_prefix: false,
        inline_schema: false,
        use_lax: false,
        xml_v11: false,
        encoding: None,
        format_evaluate_xml: false,
        format_evaluate_declared: None,
        no_default_fields_validation: false,
        preserve_whitespace: false,
        reasons: Vec::new(),
        run_reasons: Vec::new(),
        export_reasons: Vec::new(),
        request_page: false,
        object_properties: Vec::new(),
        object_triggers: obj.triggers().map(|t| t.name().to_ascii_lowercase()).collect(),
        unused_prefixes: false,
    };
    let (mut default_namespace, mut use_default_namespace) = (None::<String>, Some(false));
    let mut bc_namespace = false;
    for p in obj.properties() {
        let (name, value) = (p.name().to_ascii_lowercase(), p.value_text());
        out.object_properties.push((name.clone(), value.trim().to_string()));
        match name.as_str() {
            "direction" => match value.trim().to_ascii_lowercase().as_str() {
                "import" => out.direction = ir::XmlDirection::Import,
                "export" => out.direction = ir::XmlDirection::Export,
                "both" => out.direction = ir::XmlDirection::Both,
                other => out.reasons.push(format!("Direction = {other} is not supported")),
            },
            "format" => match value.trim().to_ascii_lowercase().as_str() {
                "xml" => {}
                "variabletext" => out.format = ir::XmlFormat::VariableText,
                "fixedtext" => out.format = ir::XmlFormat::FixedText,
                other => out.reasons.push(format!("Format = {other} is not supported")),
            },
            // An XmlPort marked obsolete with Pending still exports as before; the reason and the tag are compile-time notes
            // (corpus:xmlport:"LT U Obsolete XmlPort", corpus:"LT U Obsolete Pending Tests"/Pending_QueryReportXmlPort_StillRun). Another state is not pinned.
            "obsoletestate" if value.trim().eq_ignore_ascii_case("pending") => {}
            // UseRequestPage: Export and Import never open the request page; for Xmlport.Run the property is not pinned (al-vm
            // xmlports/run_request.rs refuses a Run of a port that declares it).
            "obsoletereason" | "obsoletetag" | "userequestpage" => {}
            // corpus:"Probe XmlPort Text Formats": VariableText and FixedText pin these; an Xml port's encoding is not pinned.
            "textencoding" if value.trim().eq_ignore_ascii_case("utf8") => out.utf8 = true,
            // Checked after the loop: MSDOS, WINDOWS and UTF16 are pinned for a VariableText export.
            "textencoding" => {
                out.text_encoding_declared = true;
                out.text_encoding = Some(value.trim().to_ascii_lowercase());
            }
            // corpus:"LT AF XmlPort Encoding": UTF8 and UTF16 on a Format = Xml port; any other value is refused below.
            "encoding" => out.encoding = Some(value.trim().to_string()),
            // xmlports/shapes-properties/YXmlPortProps.al:52, 563: true writes the schema inside the root (the export refuses shapes it does not pin).
            "inlineschema" => match value.trim().to_ascii_lowercase().as_str() {
                "true" => out.inline_schema = true,
                "false" => {}
                other => out
                    .run_reasons
                    .push(format!("xmlport property inlineschema = {other} is not pinned")),
            },
            // corpus:"LT Y XmlPort Tests"/UseLax_Import_AcceptsUnknownElements (UseLax_Import_AcceptsUnknownElements): the import skips an element of
            // another namespace at the end of a sequence; the run checks the shapes it pins.
            "uselax" => match value.trim().to_ascii_lowercase().as_str() {
                "true" => out.use_lax = true,
                "false" => {}
                other => out
                    .run_reasons
                    .push(format!("xmlport property uselax = {other} is not pinned")),
            },
            // corpus:"LT Y XmlPort Tests"/XmlVersionNo_Export_Declaration (XmlVersionNo_Export_Declaration): V10 and V11 export the same `version="1.0"` declaration, and
            // the import reads a declaration as it always does (`1.1` is refused by the reader on a V11 port as on any other).
            "xmlversionno" => match value.trim().to_ascii_lowercase().as_str() {
                "v10" => {}
                "v11" => out.xml_v11 = true,
                other => out
                    .run_reasons
                    .push(format!("xmlport property xmlversionno = {other} is not pinned")),
            },
            // corpus:"LT Y XmlPort Tests"/FileName_Export_Output (FileName_Export_Output): an export to a stream ignores it, named or empty. Only Xmlport.Run
            // would use it, which the runtime does not implement.
            "filename" => {}
            // corpus:"LT Y XmlPort Tests"/InherentPermissions_Export_WithoutExplicitPermission: grant permissions the runtime does not enforce; an export runs as without them. The values
            // read back through the XmlPort Metadata row (platform/objects.rs).
            "inherentpermissions" | "inherententitlements" => {}
            // corpus:xmlport:"LT Y XP Attr": one `prefix = 'uri'` pair; several in declaration order
            // (corpus:"BD XmlPort Tests"/BdNamespaces_PrefixNoNodeUses), among them the empty prefix `""` written as the default namespace
            // (corpus:"LT Y17 Xp Ns Tests"/XpNs_EmptyPrefixAmongSeveral_Export, corpus:"LT Y17 Xp Ns Tests"/XpNs_EmptyPrefixLast_Export; kept here with the prefix "").
            "namespaces" => {
                let mut pairs: Vec<(String, String)> = Vec::new();
                for one in crate::scan::split_double(&value, ',') {
                    match one.split_once('=') {
                        Some((prefix, uri))
                            if (!prefix.trim().is_empty() && !prefix.trim().starts_with('\''))
                                && uri.trim().starts_with('\'') =>
                        {
                            let prefix = crate::scan::unquote_xmlport(prefix);
                            if pairs.iter().any(|(p, _)| *p == prefix) {
                                out.run_reasons.push(format!(
                                    "xmlport namespaces with the prefix `{prefix}` twice (not pinned)"
                                ));
                                break;
                            }
                            pairs.push((prefix, crate::scan::unquote_xmlport(uri)));
                        }
                        _ => {
                            out.run_reasons.push(format!(
                                "xmlport namespaces `{}` is not a list of prefix = 'uri' pairs (not pinned)",
                                value.trim()
                            ));
                            break;
                        }
                    }
                }
                out.namespaces.extend(pairs);
            }
            "fieldseparator" => out.field_separator = Some(crate::scan::unquote_xmlport(&value)),
            "fielddelimiter" => out.field_delimiter = Some(crate::scan::unquote_xmlport(&value)),
            "recordseparator" => out.record_separator = Some(crate::scan::unquote_xmlport(&value)),
            "tableseparator" => {
                // Kept for the getter; it separates two tables, and a text port with two is refused when it runs.
                // A single table is assumed unaffected (docs/probes-needed.md, tableseparator).
                out.table_separator = Some(crate::scan::unquote_xmlport(&value));
            }
            // corpus:"Probe XmlPort FormatEvaluate": Legacy is the display text, Xml the XML forms.
            "formatevaluate" => match value.trim().to_ascii_lowercase().as_str() {
                "legacy" => out.format_evaluate_declared = Some(false),
                "xml" => {
                    out.format_evaluate_xml = true;
                    out.format_evaluate_declared = Some(true);
                }
                other => out
                    .run_reasons
                    .push(format!("xmlport property formatevaluate = {other} is not pinned")),
            },
            // xmlports/import/BjXmlPortDefaultValidation.al:255-334: true and left out validate the
            // same; false validates only FieldValidate = Yes. Pinned for Format = Xml; the import refuses another format where
            // validation would be seen (al-vm xmlports.rs).
            "defaultfieldsvalidation" => match bool_prop(&value) {
                Some(on) => out.no_default_fields_validation = !on,
                None => out.run_reasons.push(format!(
                    "xmlport property defaultfieldsvalidation = {} is not pinned",
                    value.trim()
                )),
            },
            // corpus:"LT XpT Import Options"/Import_PreserveWhitespace: an Xml import keeps the
            // white space around a Text value (al-vm xmlports.rs). What an export writes is not pinned (corpus:"LT XpT Import Options"/Export_PreserveWhitespace reads only that the
            // UTF-16 output is no UTF-8); another format is not pinned.
            "preservewhitespace" => match bool_prop(&value) {
                Some(false) => {}
                Some(true) => out.preserve_whitespace = true,
                _ => out.run_reasons.push(format!(
                    "xmlport property preservewhitespace = {} is not pinned",
                    value.trim()
                )),
            },
            // Checked after the loop, with DefaultNamespace.
            "usedefaultnamespace" => use_default_namespace = bool_prop(&value),
            "defaultnamespace" => default_namespace = Some(value.trim().trim_matches('\'').to_string()),
            n if INERT_OBJECT_PROPERTIES.contains(&n) => {}
            other => out
                .run_reasons
                .push(format!("xmlport property {other} is not supported yet")),
        }
    }
    // corpus:"W7 XmlPort Probes"/XmlPortExport_BytesPerDeclaredEncoding and xmlports/import/
    // corpus:"LT XpT Encoding"/Encoding_CsvWindowsLength, corpus:"LT XpT Encoding"/Encoding_CsvWindowsEuroLength, corpus:"LT XpT Encoding"/Encoding_CsvWindowsUnmappable, corpus:"LT XpT Encoding"/Encoding_CsvUtf16Length, corpus:"LT XpT Encoding"/Encoding_CsvMsDosLength: the bytes a VariableText export writes for MSDOS, WINDOWS and UTF16. Another format or value is
    // not pinned.
    if let Some(enc) = out.text_encoding.clone() {
        if out.format != ir::XmlFormat::VariableText || !matches!(enc.as_str(), "msdos" | "windows" | "utf16") {
            out.run_reasons.push(format!(
                "xmlport property textencoding = {} is not pinned for a run",
                enc.to_ascii_uppercase()
            ));
            out.text_encoding = None;
        }
    }
    // A DefaultNamespace that UseDefaultNamespace does not use changes nothing: an export writes no `xmlns` for it and an import
    // does not find a root in a namespace, one without is imported, with Namespaces, UseLax, PreserveWhiteSpace, InlineSchema and
    // XmlVersionNo = V11 alike (corpus:"LT XpT Namespaces":Import_DefaultNs*, xmlport 73418;
    // corpus:"LT P121 XP DefNsFalse Test"/P121_ExportImport; corpus:"LT Y83 Namespace Tests"/Ns_DnOnly,
    // Ns_DnFalseUtf8, Ns_DnNsprefix, Ns_DnLax, Ns_DnPws, Ns_DnInline, Ns_DnV11, needs the corpus bump). Without DefaultNamespace it
    // is inert.
    // An Xml export with PreserveWhiteSpace writes the same as without it, with Encoding = UTF8 or the default UTF16, white space
    // of a text element and a field element, a line end inside one included, with and without DefaultNamespace +
    // UseDefaultNamespace (corpus:"LT NP4 XmlPort Tests"/NP4_XmlPort_PreserveWhiteSpace_WithNamespace,
    // corpus:"LT NP4 XmlPort Tests"/NP4_XmlPort_DefaultWhiteSpace_WithNamespace,
    // corpus:"LT NP4 XmlPort Tests"/NP4_XmlPort_PreserveWhiteSpace_NoNamespace, corpus master; corpus:"LT Y83 Namespace Tests"/Ns_Pws, Ns_PwsPrefix,
    // Ns_PwsUdnDn for UTF16, needs the corpus bump).
    let utf8 = out.encoding.as_deref().is_some_and(|e| e.eq_ignore_ascii_case("utf8"));
    // On a VariableText port it changes nothing for an export and for a quoted value of an import (corpus:"LT Y83 Namespace Tests"/Ns_PwsVt, needs
    // the corpus bump); an unquoted value with white space around it is refused when the import runs (al-vm xmlports/text.rs).
    // On a FixedText port it is not pinned.
    if out.preserve_whitespace && out.format == ir::XmlFormat::FixedText {
        out.preserve_whitespace = false;
        out.run_reasons
            .push("xmlport property preservewhitespace = true of a FixedText port is not pinned".into());
    }
    // With UseDefaultNamespace = true every element is in DefaultNamespace: the export writes `xmlns="<namespace>"` on the root
    // and an import finds a root in that namespace only (corpus:"BD XmlPort Tests"/BdDefaultNamespace_PortWithDefaultNamespace, corpus:"BD XmlPort Tests"/BdXmlVersionNo_V11_ImportOtherDeclarations
    // BdDefaultNamespace_PortWithDefaultNamespace, xmlport 81085: a text root, a table element and field elements). The other
    // properties are pinned with it as for BC's own namespace below; a namespace text with a quote is not.
    let mut own_namespace = None;
    if let Some(ns) = default_namespace.clone() {
        match use_default_namespace {
            Some(false) => {}
            Some(true) if !ns.is_empty() && !ns.contains(['\'', '"']) => {
                own_namespace = Some(ns);
                bc_namespace = true;
            }
            _ => out
                .run_reasons
                .push("xmlport property defaultnamespace with UseDefaultNamespace is not supported yet".into()),
        }
    } else if use_default_namespace == Some(true) {
        // Without DefaultNamespace the port uses BC's own namespace `urn:microsoft-dynamics-nav/xmlports/x<id>` for every element
        // (corpus:"BD XmlPort Tests"/SqUseDefaultNamespace_NoDefaultNamespace, xmlport 89580: a text root, a table
        // element and field elements, no Namespaces; also the export of corpus:"LT DG XmlPort Leads"/Item108_NamespaceRules) and
        // corpus:"LT SG XP Occurs Tests"/SG_DefaultNs_Export, corpus:"LT SG XP Occurs Tests"/SG_DefaultNs_Import (xmlport 89364: Encoding = UTF8, a field attribute
        // in no namespace). Text attributes, prefixes, Namespaces, UseLax, InlineSchema, XmlVersionNo = V11, PreserveWhiteSpace and
        // the text formats are not pinned with it.
        bc_namespace = true;
    }
    if let Some(enc) = out.encoding.clone() {
        match enc.to_ascii_lowercase().as_str() {
            "utf8" if out.format == ir::XmlFormat::Xml => out.xml_utf8 = true,
            "utf16" if out.format == ir::XmlFormat::Xml => {}
            _ => out.run_reasons.push(format!(
                "xmlport property encoding = {enc} is not pinned (only UTF8 and UTF16 on a Format = Xml port are)"
            )),
        }
    }
    for top in obj.sections() {
        match top.name().to_ascii_lowercase().as_str() {
            "schema" => visit(&top, None, &mut out),
            // corpus:xmlport:"LT AG XP Empty Request Page" (pinned by
            // corpus:"LT AG XP Import"/RequestPage_EmptySection_ImportAndExport): a `requestpage { }` with
            // nothing in it changes nothing for Import and Export. The same holds with empty `layout` and `actions`
            // sections inside it, both or one alone (corpus:xmlport:"LT QX XP RP Layout Actions",
            // corpus:xmlport:"LT QX XP RP Layout Only", corpus:xmlport:"LT QX XP RP Actions Only", imported and exported in
            // corpus:"LT AG XP Import"/QX_RequestPage_EmptyLayoutAndActions_ImportAndExport; the DemoTool's xmlport 101899 has
            // this shape).
            // corpus:xmlport:"LT RD XP Linked Sorting" (xmlport 87744): a Caption, with empty layout and actions,
            // changes nothing either (static and instance Import and Export).
            "requestpage"
                if request_page_is_empty(&top)
                    || request_page_has_only_empty_sections(&top)
                    || request_page_is_caption_with_empty_layout_and_actions(&top)
                    || request_page_is_source_table_only(&top) => {}
            // A request page with content never opens for Export and Import from code (instance or static), which run with
            // the globals as code set them; Xmlport.Run with the request window opens it (xmlports/shapes-properties/
            // corpus:"LT Y40 XRP Tests"/Y40_Export_FromCode_Instance, corpus:"LT Y40 XRP Tests"/Y40_Export_FromCode_Static, corpus:"LT Y40 XRP Tests"/TryImport, corpus:"LT Y40 XRP Tests"/Y40_Import_FromCode, corpus:"LT Y40 XRP Tests"/TryRunStatic, corpus:"LT Y40 XRP Tests"/TryRunInstance, corpus:"LT Y40 XRP Tests"/Y40_Run_Static_NoRequestWindow, corpus:"LT Y40 XRP Tests"/Y40_Run_Static_RequestWindow_NoHandler, corpus:"LT Y40 XRP Tests"/Y40_Run_Instance_DefaultRequestPage_NoHandler, corpus:"LT Y40 XRP Tests"/Y40_Run_Static_RequestWindow_NotInTryFunction, corpus master ac3499d6; al-vm xmlports.rs).
            "requestpage" => out.request_page = true,
            other => out
                .reasons
                .push(format!("xmlport section {other} is not supported yet")),
        }
    }
    for i in 0..out.nodes.len() {
        if let Some(why) = occurs_refusal(&out, i) {
            out.run_reasons.push(why);
        }
    }
    out.unused_prefixes = measured_shapes::unused_prefixes(&out, default_namespace.as_deref(), obj.id());
    if bc_namespace {
        bc_default_namespace(&mut out, own_namespace, utf8, obj.id());
    }
    out
}

/// The attributes of a port with Namespaces and UseDefaultNamespace = true that BC's export is pinned for: a field attribute on a
/// table element without a prefix, with or without a NamespacePrefix of its own, and a text attribute on a text element with a
/// prefix, neither on the root. The attribute is written without a namespace and the namespaces stay as without it (corpus
/// corpus:"LT XDN Namespace Tests" XDN_AttrDefault_Export, XDN_AttrNoDefault_Export, XDN_AttrPrefixed_Export,
/// BC 27.5, 28.5 and 29.0). An attribute elsewhere (on the root, on an element of another kind or prefix) is not pinned.
fn udn_attributes_pinned(out: &Layout) -> bool {
    (0..out.nodes.len()).all(|i| {
        let n = &out.nodes[i];
        if !matches!(n.kind, ir::XmlNodeKind::FieldAttr | ir::XmlNodeKind::TextAttr) {
            return true;
        }
        let Some(owner) = n.parent else { return false };
        let o = &out.nodes[owner];
        o.parent.is_some()
            && match (n.kind, o.kind) {
                (ir::XmlNodeKind::FieldAttr, ir::XmlNodeKind::Table) => {
                    out.property(owner, "NamespacePrefix").is_none()
                }
                (ir::XmlNodeKind::TextAttr, ir::XmlNodeKind::Text) => {
                    out.property(owner, "NamespacePrefix").is_some() && out.property(i, "NamespacePrefix").is_none()
                }
                _ => false,
            }
    })
}

/// BC's own namespace of xmlport `id`, used for every element with UseDefaultNamespace = true and no DefaultNamespace
/// (corpus:"BD XmlPort Tests"/SqUseDefaultNamespace_NoDefaultNamespace).
fn bc_own_namespace(id: u32) -> String {
    format!("urn:microsoft-dynamics-nav/xmlports/x{id}")
}

/// `UseDefaultNamespace = true`: which namespace the port's elements are in (`out.default_ns`), or why that is not pinned.
fn bc_default_namespace(out: &mut Layout, own_namespace: Option<String>, utf8: bool, id: Option<u32>) {
    // With DefaultNamespace and a Namespaces list that holds the empty prefix, the default namespace takes the place of the
    // uri of `""`, and prefixed elements are written with their prefixes (xmlports/shapes-properties/
    // corpus:"LT Y17 Xp Ns Tests"/XpNs_EmptyPrefixAmongSeveral_UseDefault, an UTF8 export).
    let empty_prefix_replaced = own_namespace.is_some() && utf8 && out.namespaces.iter().any(|(p, _)| p.is_empty());
    // Namespaces with named prefixes only, used by field elements only: the export declares them before the default
    // namespace; an import finds no root outside the port's namespace (corpus:"LT Y83 Namespace Tests"/Ns_UdnPrefix, Ns_UdnDnPrefixUtf8,
    // needs the corpus bump).
    let named_prefixes_on_fields = !out.namespaces.is_empty()
        && out.namespaces.iter().all(|(p, _)| !p.is_empty())
        && (0..out.nodes.len()).any(|i| out.property(i, "NamespacePrefix").is_some())
        && (0..out.nodes.len())
            .all(|i| out.property(i, "NamespacePrefix").is_none() || out.nodes[i].kind == ir::XmlNodeKind::Field);
    // Without DefaultNamespace, named prefixes only, and prefixes on any elements (no attributes): the export drops the root's
    // prefix and takes its uri as the default namespace, an element without a prefix declares the port's namespace where the
    // namespace in scope differs; every import fails (corpus
    // corpus:"LT XUD Namespace Tests" XUD_*_Export, XUD_*_Import, BC 27.5, 28.5 and 29.0). UseLax,
    // InlineSchema, V11, PreserveWhiteSpace and attributes with it are not pinned; the import is refused.
    // With DefaultNamespace the same, with the DefaultNamespace in place of the port's namespace (corpus PR 1158,
    // corpus:"LT XDN Namespace Tests" XDN_*_Export, XDN_*_Import, BC 27.5,
    // 28.5 and 29.0).
    let udn_root_prefix = !named_prefixes_on_fields
        && !out.namespaces.is_empty()
        && out.namespaces.iter().all(|(p, _)| !p.is_empty())
        && !(out.use_lax || out.inline_schema || out.xml_v11 || out.preserve_whitespace)
        && udn_attributes_pinned(out);
    let unpinned = if out.format != ir::XmlFormat::Xml {
        Some("a text format")
    } else if out.unused_prefixes {
        // Namespaces that no element uses: the elements are in the port's namespace and the root declares the prefixes
        // before it (`declare_namespaces`; corpus PR 1663, xmlports/shapes-properties/XpUnusedNsPrefix.al
        // XUP_TwoUnused_Export :359, XUP_UdnNoDn_Export :444; assumption `xmlport-unused-namespace-prefix`).
        None
    } else if named_prefixes_on_fields {
        None
    } else if udn_root_prefix && out.direction == ir::XmlDirection::Import {
        Some("Namespaces on an import port")
    } else if udn_root_prefix {
        out.udn_root_prefix = true;
        None
    } else if !out.namespaces.is_empty() && !empty_prefix_replaced {
        Some("Namespaces")
    } else if own_namespace.is_some() && out.use_lax {
        // UseLax, InlineSchema and V11 are pinned with BC's own namespace of the port (no DefaultNamespace): corpus:"LT Y83 Namespace Tests":
        // Ns_UdnLax, Ns_UdnInline, Ns_UdnV11, needs the corpus bump.
        Some("UseLax")
    } else if own_namespace.is_some() && out.inline_schema {
        Some("InlineSchema")
    } else if own_namespace.is_some() && out.xml_v11 {
        Some("XmlVersionNo = V11")
    } else if out.preserve_whitespace && own_namespace.is_none() {
        // With DefaultNamespace on an UTF8 port it is pinned (above: export; corpus PR 896 corpus:"LT NP4 XmlPort Tests" Y9_XmlPort_Import_*: import).
        Some("PreserveWhiteSpace")
    } else if !empty_prefix_replaced && (0..out.nodes.len()).any(|i| out.property(i, "NamespacePrefix").is_some()) {
        Some("a NamespacePrefix")
    } else {
        None
    };
    match (unpinned, id) {
        (None, _) if own_namespace.is_some() => out.default_ns = own_namespace,
        (None, Some(id)) => out.default_ns = Some(bc_own_namespace(id)),
        (Some(what), _) => out.run_reasons.push(format!(
            "xmlport property usedefaultnamespace = true{}, with {what} (not pinned)",
            if own_namespace.is_some() {
                " with DefaultNamespace"
            } else {
                " without DefaultNamespace"
            }
        )),
        (None, None) => out
            .run_reasons
            .push("xmlport property usedefaultnamespace = true without an object id".into()),
    }
}

fn section_is_bare(s: &ast::Section) -> bool {
    s.properties().next().is_none() && s.triggers().next().is_none() && s.var_decls().next().is_none()
}

/// A `requestpage` section with nothing in it: no property, trigger, variable or section.
fn request_page_is_empty(rp: &ast::Section) -> bool {
    section_is_bare(rp) && rp.sections().next().is_none()
}

/// A `requestpage` section that holds only empty `layout` and `actions` sections (and at least one of them).
fn request_page_has_only_empty_sections(rp: &ast::Section) -> bool {
    section_is_bare(rp)
        && rp.sections().all(|s| {
            matches!(s.name().to_ascii_lowercase().as_str(), "layout" | "actions")
                && section_is_bare(&s)
                && s.sections().next().is_none()
        })
}

/// A `requestpage` with one property, `Caption`, and exactly an empty `layout` and an empty `actions` section.
fn request_page_is_caption_with_empty_layout_and_actions(rp: &ast::Section) -> bool {
    let props: Vec<_> = rp.properties().collect();
    let names: Vec<String> = rp.sections().map(|s| s.name().to_ascii_lowercase()).collect();
    props.len() == 1
        && props[0].name().eq_ignore_ascii_case("caption")
        && rp.triggers().next().is_none()
        && rp.var_decls().next().is_none()
        && names.len() == 2
        && names.contains(&"layout".to_string())
        && names.contains(&"actions".to_string())
        && rp
            .sections()
            .all(|s| section_is_bare(&s) && s.sections().next().is_none())
}

/// A `requestpage` that declares `SourceTable` (and maybe `SourceTableTemporary = true`) and holds nothing else but an
/// `OnOpenPage` trigger. Its `Rec` is a record of the table in the xmlport's own code; on Export and Import no request
/// page opens and OnOpenPage does not run (corpus:"LT Y XmlPort Tests"/RS_XmlPortRequestPageRec_Export, corpus:"LT Y XmlPort Tests"/RS_XmlPortRequestPageRec_Import, corpus:"LT Y XmlPort Tests"/RS_XmlPortTemporaryRequestPageRec_Export, xmlports 88570 and 88571
/// at corpus:xmlport:"LT RS XP Rec", corpus:xmlport:"LT RS XP Temp Rec"; al-runner issue 5756). Any other property, trigger, variable or section is not pinned.
fn request_page_is_source_table_only(rp: &ast::Section) -> bool {
    let mut has_source = false;
    for p in rp.properties() {
        match p.name().to_ascii_lowercase().as_str() {
            "sourcetable" => has_source = true,
            "sourcetabletemporary" if p.value_text().trim().eq_ignore_ascii_case("true") => {}
            _ => return false,
        }
    }
    has_source
        && rp.triggers().all(|t| t.name().eq_ignore_ascii_case("OnOpenPage"))
        && rp.var_decls().next().is_none()
        && rp.sections().next().is_none()
}

fn visit(section: &ast::Section, parent: Option<usize>, out: &mut Layout) {
    use ir::XmlNodeKind as K;
    for s in section.sections() {
        let section_name = s.name().to_ascii_lowercase();
        let kind = match section_name.as_str() {
            "textelement" => K::Text,
            "textattribute" => K::TextAttr,
            "tableelement" => K::Table,
            "fieldelement" => K::Field,
            "fieldattribute" => K::FieldAttr,
            other => {
                out.reasons
                    .push(format!("xmlport schema element {other} is not supported yet"));
                continue;
            }
        };
        let args = s.args();
        let name = args.first().cloned().unwrap_or_default();
        let mut xml_name = name.clone();
        for p in s.properties() {
            let pn = p.name().to_ascii_lowercase();
            if pn == "sourcetableview" && kind == K::Table {
                // An import ignores the view: a row its filter leaves out is imported as any other (metadata/platform-tables/
                // corpus:xmlport:"LT AG XP Source Table View", corpus:"LT AG XP Import"/TableElement_SourceTableView_Import, an element without a link); a filtered view on a linked element is refused
                // on import when the port runs (not pinned). An export reads the rows in the view's order and through its
                // filter: sorting and order on an element that is not linked (corpus:"LT RA XP Export Tests"/RA_TempTableElement_SourceTableViewSorting_ExportOrder,
                // corpus:"LT RA XP Export Tests"/RA_TempTableElement_SourceTableViewSorting_WithSetTableView), sorting and where on a linked one (corpus:"LT RA XP Export Tests"/RA_TempChildTableElement_Linked_SourceTableViewSorting_ExportOrder, corpus:"LT RA XP Export Tests"/RD_LinkedTableElement_SourceTableViewSorting_Export, corpus:"LT RA XP Export Tests"/RD_LinkedTableElement_SourceTableViewWhere_Export, corpus:"LT RA XP Export Tests"/RD_LinkedTableElement_SourceTableView_ExportWithRecord). A filter on an element that is not linked
                // runs under former assumption `xmlport-view-filter-unlinked` (pinned on corpus master since bump 1030) (al-vm xmlports.rs `xp_apply_source_views`).
            } else if kind == K::Table && matches!(pn.as_str(), "unbound" | "width") && out.format == ir::XmlFormat::Xml
            {
                // Neither changes an Xml port's export or import of a table element (corpus:xmlport:"LT Y XP Heading"
                // BdUnbound_TableElement_ExportAndImport).
            } else if !allowed_properties(kind).contains(&pn.as_str()) {
                // Refused when the port runs, not when it is declared: Base App's xmlport 1 sets
                // MinOccurs, MaxOccurs, Occurrence and SourceTableView, and tests reach it only
                // through a request page they cancel (corpus:"Req Page Bound Visibility"/BaseAppReport91_GroupBoundToFalseGlobal_HidesItsField).
                out.run_reasons
                    .push(format!("property {pn} of {section_name} {name} is not supported yet"));
            } else if pn == "fieldvalidate" && bool_prop(&p.value_text()).is_none() {
                out.run_reasons.push(format!(
                    "fieldvalidate = {} of {section_name} {name} is not pinned",
                    p.value_text().trim()
                ));
            } else if pn == "unbound" && kind == K::Text && s.sections().next().is_some() {
                out.run_reasons.push(format!(
                    "property unbound of the container {section_name} {name} is not supported (not pinned)"
                ));
            } else if pn == "xmlname" {
                xml_name = crate::scan::unquote_xmlport(&p.value_text());
            } else if pn == "texttype" {
                // xmlports/shapes-properties/XmlPortBigText.al:178-266: BigText on a text element without children, on export
                // and import. Text is the default. A BigText element with children, or another value, is not pinned.
                // On a text attribute: BigText, of a table element (corpus:xmlport:"LT U XmlPort",
                // corpus:"LT U Property Tests"/XmlPort_Import_Occurrence_Validation_TextType import, corpus:"LT U Property Tests"/XmlPort_Export_OptionalAttributes export); Text and BigText on a text attribute of the root text element
                // and of a table element, export and import, and Text on a container text element
                // (corpus:"LT Y72 XP TextType Enum" header, TextTypeText_OnTextAttribute_ExportImport,
                // TextTypeBigText_RootAttribute, TextType_OnContainerTextElement). BigText on a container is not pinned.
                let value = p.value_text().trim().to_ascii_lowercase();
                let refused = if kind == K::TextAttr {
                    !matches!(value.as_str(), "bigtext" | "text")
                        || !parent.is_some_and(|i| {
                            out.nodes[i].kind == K::Table
                                || (out.nodes[i].kind == K::Text && out.nodes[i].parent.is_none())
                        })
                } else {
                    !matches!(value.as_str(), "bigtext" | "text") || (s.sections().next().is_some() && value != "text")
                };
                if refused {
                    out.run_reasons.push(format!(
                        "property texttype = {value} of {section_name} {name} is not supported (not pinned)"
                    ));
                }
            } else if pn == "occurrence" {
                // Pinned for a text attribute of the root, of a container text element and of a table element below it
                // (xmlports/shapes-properties/QrXpContainerOccurs.al:441-560, QS_TextAttr_*; earlier on a table
                // element below the root: corpus:"LT U Property Tests"/XmlPort_Import_MissingAndInvalid). Below a field element of a table element: below.
                // On a field attribute it is pinned for one of a table element, on import (metadata/platform-tables/
                // AgXmlPortImport.al:27-53, :248 FieldAttribute_Occurrence_RequiredAndOptional_Import).
                let value = p.value_text().trim().to_ascii_lowercase();
                // A field attribute of a text element directly below a table element: xmlports/shapes-properties/
                // SgXmlPortOccurs.al:78-175 SG_AttrBelowText_* (xmlport 89361), export and import.
                // A field attribute and a text attribute of a field element of a table element: import and export
                // (corpus:"LT Y68 XP Tests"/Q6_FieldElement_Attributes_Import, corpus:"LT Y68 XP Tests"/Q6_FieldElement_Attributes_Export Q6_FieldElement_Attributes_*, corpus master 0d01b0cc).
                let below_table_field = |i: usize| {
                    out.nodes[i].kind == K::Field && out.nodes[i].parent.is_some_and(|g| out.nodes[g].kind == K::Table)
                };
                let parent_ok = parent.is_some_and(|i| match kind {
                    K::FieldAttr => {
                        out.nodes[i].kind == K::Table
                            || (out.nodes[i].kind == K::Text
                                && out.nodes[i].parent.is_some_and(|g| out.nodes[g].kind == K::Table))
                            || below_table_field(i)
                    }
                    _ => matches!(out.nodes[i].kind, K::Text | K::Table) || below_table_field(i),
                });
                if !parent_ok || !matches!(value.as_str(), "required" | "optional") {
                    out.run_reasons.push(format!(
                        "property occurrence = {value} of {section_name} {name} is not supported (not pinned)"
                    ));
                }
            }
        }
        for t in s.triggers() {
            let tn = t.name().to_ascii_lowercase();
            if !allowed_triggers(kind).contains(&tn.as_str()) {
                out.run_reasons
                    .push(format!("trigger {tn} of {section_name} {name} is not supported yet"));
            }
        }
        // A field element may hold a field attribute, a text attribute, a text element and a field element, each without nodes of
        // its own (corpus:xmlport:"LT AF XP Attr", corpus:xmlport:"LT AF XP Child Text", corpus:xmlport:"LT AF XP Child Field"). Other nodes below it are not pinned.
        if kind == K::Field {
            for c in s.sections() {
                let ck = c.name().to_ascii_lowercase();
                let leaf = c.sections().next().is_none();
                if !(matches!(ck.as_str(), "fieldattribute" | "textattribute")
                    || (matches!(ck.as_str(), "textelement" | "fieldelement") && leaf))
                {
                    out.run_reasons.push(format!(
                        "child node {ck} of the field element {name} is not supported (not pinned)"
                    ));
                }
            }
        }
        let mut args = args;
        if kind == K::Table {
            if let Some(table) = crate::types::section_object_name(&s, 1) {
                args[1] = table;
            }
        }
        let idx = out.nodes.len();
        out.nodes.push(RawNode {
            name,
            xml_name,
            kind,
            parent,
            section: s.clone(),
            args,
        });
        if matches!(kind, K::Text | K::Table | K::Field) {
            visit(&s, Some(idx), out);
        }
    }
}

impl Layout {
    /// Whether the text element at `i` has any child node (a container carries no value).
    pub fn has_children(&self, i: usize) -> bool {
        self.nodes.iter().any(|n| n.parent == Some(i))
    }

    pub fn property(&self, i: usize, name: &str) -> Option<String> {
        self.nodes[i]
            .section
            .properties()
            .find(|p| p.name().eq_ignore_ascii_case(name))
            .map(|p| p.value_text())
    }

    /// The table node named `name` that precedes node `i` under the same parent, when no table element named `name` is above it:
    /// `Root > Hdr, Line` with `LinkTable = Hdr` on `Line`, in Xml, VariableText and FixedText, with a table element between the two
    /// and with the pair below another table element (xmlports/shapes-properties/R6924eLinkSibling.al: the xmlports 95355 (VT),
    /// 95356 (FT), 95357 (a table element between), 95358 (below another table element), 95359 (two pairs); BC 29 is measured with
    /// them). Any other node a LinkTable could name, a text element between the two for one, stays refused.
    fn link_sibling_named(&self, i: usize, name: &str) -> Option<usize> {
        let parent = self.nodes[i].parent?;
        if !matches!(self.nodes[parent].kind, ir::XmlNodeKind::Text | ir::XmlNodeKind::Table)
            || self.table_named(Some(parent), name).is_some()
        {
            return None;
        }
        let mut prev = None;
        for j in (0..i).rev().filter(|&j| self.nodes[j].parent == Some(parent)) {
            if self.nodes[j].kind != ir::XmlNodeKind::Table {
                return None;
            }
            if self.nodes[j].name.eq_ignore_ascii_case(name) {
                prev = Some(j);
                break;
            }
        }
        prev
    }

    /// The nearest table node named `name` at or above node `from`.
    fn table_named(&self, from: Option<usize>, name: &str) -> Option<usize> {
        let mut cur = from;
        while let Some(i) = cur {
            if self.nodes[i].kind == ir::XmlNodeKind::Table && self.nodes[i].name.eq_ignore_ascii_case(name) {
                return Some(i);
            }
            cur = self.nodes[i].parent;
        }
        None
    }
}

/// Everything `build` needs to know about the object being lowered.
pub struct Context<'a> {
    pub ws: &'a Workspace,
    pub members: &'a crate::members::MemberTable<'a>,
    pub oi: usize,
    pub file: usize,
    pub layout: &'a Layout,
    /// The object's global slots, by lower-case name.
    pub slots: &'a HashMap<String, usize>,
    /// (object, source offset) to routine index.
    pub routine_at: &'a crate::lower::RoutineAt,
    pub source_slot: usize,
    pub destination_slot: usize,
}

fn table_object(cx: &Context, name: &str) -> Option<usize> {
    match cx
        .ws
        .resolve_ref(cx.file, ObjKind::Table, &crate::types::qualified_parts(name))
    {
        Resolution::Found(t) => Some(t),
        _ => None,
    }
}

/// What node `i` declares of MinOccurs and MaxOccurs: `MinOccurs = Zero`, an explicit `MinOccurs = Once`, and `MaxOccurs`
/// (`Some(true)` for Unbounded, `Some(false)` for Once, `None` for none).
fn declared_occurs(layout: &Layout, i: usize) -> (bool, bool, Option<bool>) {
    let min = layout.property(i, "MinOccurs").map(|v| v.trim().to_ascii_lowercase());
    (
        min.as_deref() == Some("zero"),
        min.as_deref() == Some("once"),
        layout
            .property(i, "MaxOccurs")
            .map(|v| v.trim().eq_ignore_ascii_case("unbounded")),
    )
}

/// The IR of xmlport `cx.oi`. `reasons` are what the schema walk and the lowering of the
/// element variables already found.
/// The `MinOccurs` and `MaxOccurs` values the corpus pins, per kind of node; any other value, or either property on another kind of node,
/// refuses running the port (not declaring it). Pinned:
/// - a leaf text element: MinOccurs Zero or Once, MaxOccurs Once or Unbounded (corpus:"W7 XmlPort Probes"/Occurrence_TextElements_MissingAndOptional, corpus:"W7 XmlPort Probes"/Occurrence_TextElements_RepeatedAndMisplaced,
///   corpus:"LT PnC XmlPort Triggers"/Occurrence_Import_Counts);
/// - a container text element below the root: MinOccurs Zero or Once, MaxOccurs Once; the root: MaxOccurs Once
///   (corpus:xmlport:"LT QR XP Containers", QR_Export_*, QR_Import_*);
/// - a table element below a text element: MinOccurs Zero, MaxOccurs Unbounded; a field element: MaxOccurs Once (the same file,
///   corpus:xmlport:"LT QR XP Containers").
fn occurs_refusal(layout: &Layout, i: usize) -> Option<String> {
    use ir::XmlNodeKind as K;
    let raw = &layout.nodes[i];
    let leaf = !layout.has_children(i);
    let root = raw.parent.is_none();
    let (min_ok, max_ok): (&[&str], &[&str]) = match raw.kind {
        // An explicit MinOccurs = Once on the root is the default (writer TS's branch al-runtime-rs-staging-pub-ts,
        // corpus:"LT QR XP Container Tests" TS_RootOnce_*; `build` registers `xmlport-root-min-occurs-once`).
        // MinOccurs = Zero on the root of a VariableText import port (corpus:"LT Y60 UT Tests",
        // xmlports 93220-93222: the lines import as without it).
        K::Text
            if root && layout.format == ir::XmlFormat::VariableText && layout.direction == ir::XmlDirection::Import =>
        {
            (&["zero", "once"], &["once"])
        }
        // MinOccurs = Zero on a root that holds elements runs as the default, on an Xml port both ways and on a VariableText export
        // (corpus:"XP Root Min Zero", corpus branch al-runtime-rs-staging-r6963: export writes the root
        // without rows, import takes it with or without content and fails as for the default on no root, another root or two
        // roots; RootMinOccursZero_*_Export, _Import, _Import2).
        K::Text if root && !leaf => (&["zero", "once"], &["once"]),
        K::Text if root => (&["once"], &["once"]),
        K::Text if leaf => (&["zero", "once"], &["once", "unbounded"]),
        K::Text => (&["zero", "once"], &["once"]),
        // Below a table element (a nested table element) MinOccurs = Zero is pinned on export, and on import below a parent that
        // saves (AutoSave not false), with AutoReplace = true (corpus:xmlport:"LT XT Export", corpus:xmlport:"LT XT Import", tests
        // corpus:"LT XmlPort Trigger Flow"/ExportText, corpus:"LT XmlPort Trigger Flow"/ImportText, corpus:"LT XmlPort Trigger Flow"/Export_TriggerOrder_ParentWithNestedChild, corpus:"LT XmlPort Trigger Flow"/Export_TriggerOrder_EmptyTables, corpus:"LT XmlPort Trigger Flow"/Import_TriggerOrder_NewRows, corpus:"LT XmlPort Trigger Flow"/Import_TriggerOrder_ExistingRows) or without AutoReplace and AutoUpdate, on two and three levels (RcXmlPortNestedImport.al, tests
        // XmlPortTriggerFlow.al:452-566). Below a parent with AutoUpdate on import, and MaxOccurs, are not pinned.
        K::Table if raw.parent.is_some_and(|p| layout.nodes[p].kind == K::Table) => {
            let p = raw.parent.expect("checked above");
            let flag = |name: &str| layout.property(p, name).and_then(|v| bool_prop(&v));
            let saves = flag("AutoSave") != Some(false) && flag("AutoUpdate") != Some(true);
            // An explicit MaxOccurs = Unbounded on a linked one is the default (writer TS's branch al-runtime-rs-staging-pub-ts,
            // corpus:"LT QR XP Container Tests" TS_Linked_Unbounded_*: same XML, trigger order, import rows and schema errors; `build`
            // registers `xmlport-linked-max-unbounded`).
            let linked = layout.property(i, "LinkTable").is_some();
            // MaxOccurs = Once on a linked one without LinkFields and with MinOccurs = Zero: export writes the first row of each
            // pass (writer TT's branch al-runtime-rs-staging-tt, corpus:"LT QR XP Container Tests" TT_Confirm_Export_*; the VM registers
            // `xmlport-linked-once` and refuses its import).
            // With LinkFields the same pair runs on an export port: the lowest key of each pass, a pass without rows writes no
            // element (corpus:"LT Y14 XP Tests"/LinkedZeroOnce_ZeroOneTwoChildren, corpus master).
            let once_ok = linked
                && (layout.property(i, "LinkFields").is_none() || layout.direction == ir::XmlDirection::Export)
                && layout
                    .property(i, "MinOccurs")
                    .is_some_and(|v| v.trim().eq_ignore_ascii_case("zero"));
            // Without LinkTable, MinOccurs = Once with MaxOccurs = Unbounded, and MinOccurs = Zero with MaxOccurs = Once, run on
            // export (writer TU's branch al-runtime-rs-staging-tu, corpus:"LT QR XP Container Tests" TU_NestedTemp_*, TU_NestedReal_*,
            // xmlports 90128/90129; the VM registers `xmlport-nested-unlinked` and refuses their import).
            let occurs = |name: &str| layout.property(i, name).map(|v| v.trim().to_ascii_lowercase());
            let unlinked_pair = match (occurs("MinOccurs").as_deref(), occurs("MaxOccurs").as_deref()) {
                (Some("once"), Some("unbounded")) => Some((&["once"][..], &["unbounded"][..])),
                // MaxOccurs = Unbounded alone right below the root table element runs as with MinOccurs = Once (al-runner issue
                // 6924; corpus:xmlport:"XP Root Table Min", the header of xmlport "XP Root Table Min", imported
                // at corpus:"XP Root Table Tests"/RT_Min_TwoHeaders_LastErrorKept_Import; corpus PR 1308). Deeper it is not pinned.
                (None, Some("unbounded")) if layout.nodes[p].parent.is_none() => {
                    Some((&["once"][..], &["unbounded"][..]))
                }
                (Some("zero"), Some("once")) => Some((&["zero"][..], &["once"][..])),
                // MinOccurs = Once with MaxOccurs = Once: the first row of each pass, and a pass without rows writes the record as
                // it stands (corpus:"LT NP4 XmlPort Tests"/NP4_XmlPort_OnceOnce_ZeroAndOneRows,
                // corpus:"LT NP4 XmlPort Tests"/NP4_XmlPort_OnceOnce_TwoRows, corpus master; export only, the VM refuses the import as for the other unlinked pairs).
                (Some("once"), Some("once")) => Some((&["once"][..], &["once"][..])),
                _ => None,
            };
            // Linked with LinkFields, MinOccurs = Once and MaxOccurs = Once, on an export port: the first row of each pass in the
            // view's order, a pass without rows writes the record as it stands (corpus PR 896, corpus:"LT NP4 XmlPort Tests"
            // Y9_XmlPort_LinkedOnceOnce_ZeroOneTwoRows, _TwoRowsThenNone, _OneRowThenNone; the VM decides the row held after).
            // No MinOccurs is MinOccurs = Once there, also on a temporary child the parent's OnAfterGetRecord fills, and the import of
            // a real-table child takes one element per parent (corpus
            // corpus:"LT XOM Nested Once Tests" XOM_TempOnce_*, XOM_TempOnceUnbounded_*, XOM_RealOnce_* on an export
            // port; XOM_ImportOnce_OneChild, _NoChild, _TwoChildren on an import port). An explicit MinOccurs = Once on import, a
            // temporary child on import, and Direction = Both are not pinned.
            let min_occurs = occurs("MinOccurs");
            let import_default_min = layout.direction == ir::XmlDirection::Import
                && min_occurs.is_none()
                && layout.property(i, "UseTemporary").and_then(|v| bool_prop(&v)) != Some(true);
            let linked_once_once = linked
                && layout.property(i, "LinkFields").is_some()
                && (layout.direction == ir::XmlDirection::Export || import_default_min)
                && matches!(min_occurs.as_deref(), Some("once") | None)
                && occurs("MaxOccurs").as_deref() == Some("once");
            // An explicit MinOccurs = Once on a linked one with LinkFields, on an export port, with MaxOccurs unset or Unbounded, is the
            // default: the same text as without it (corpus:"XP NMO Tests"/NMO_LinkedMin_Export,
            // corpus:"XP NMO Tests"/NMO_LinkedMinMax_Export against corpus:"XP NMO Tests"/NMO_LinkedDefault_Export; BC 27, 28 and 29).
            // A temporary line, or one with a SourceTableView, runs the same way (corpus PR 2076 ROZM_NmoTempLine, ROZM_NmoViewLine, assumption
            // `xmlport-root-once-zero-lines`); the VM refuses a view that is not a filter and both together.
            let linked_min_once = linked
                && layout.property(i, "LinkFields").is_some()
                && layout.direction == ir::XmlDirection::Export
                && matches!(occurs("MaxOccurs").as_deref(), None | Some("unbounded"));
            if linked_once_once {
                (&["once"][..], &["once"][..])
            } else if layout.direction == ir::XmlDirection::Export || saves {
                match unlinked_pair {
                    Some(pair) if !linked => pair,
                    _ => (
                        if linked_min_once {
                            &["zero", "once"][..]
                        } else {
                            &["zero"][..]
                        },
                        match (linked, once_ok) {
                            (true, true) => &["unbounded", "once"][..],
                            (true, false) => &["unbounded"][..],
                            _ => &[][..],
                        },
                    ),
                }
            } else {
                (&[], &[])
            }
        }
        // MaxOccurs = Once on a table element that is not below another one: xmlports/shapes-properties/SgXmlPortOccurs.al:229-445
        // (SG_OnceTemp_*: below the root and below a container text element, temporary, MinOccurs = Zero; SG_OnceReal_*: a real
        // table with the default MinOccurs), export and import.
        // An explicit MinOccurs = Once on such a table element is the default: export writes the record as it stands when there
        // are no rows, import of none fails the schema
        // (corpus:"LT SG XP Occurs Tests" TF_MinOnce_*, TF_MinMaxOnce_*, TF_MinMaxOnceReal_*).
        K::Table => (&["zero", "once"], &["unbounded", "once"]),
        // MinOccurs of a field element was already read before these pins (any value). MaxOccurs = Unbounded: export writes the
        // element once per row, import takes it several times, runs OnAfterAssignField for each and keeps the last value
        // (corpus:"XP Root Min Zero" ElementOccurs_FieldMaxUnbounded_*, corpus branch al-runtime-rs-staging-r6963).
        K::Field => (&["zero", "once"], &["once", "unbounded"]),
        _ => return None,
    };
    let kind = match raw.kind {
        K::Text if leaf => "textelement",
        K::Text => "container textelement",
        K::Table => "tableelement",
        _ => "fieldelement",
    };
    for (prop, ok) in [("MinOccurs", min_ok), ("MaxOccurs", max_ok)] {
        if let Some(v) = layout.property(i, prop) {
            let v = v.trim().to_ascii_lowercase();
            if !ok.contains(&v.as_str()) {
                return Some(format!(
                    "property {} = {v} of {kind} {} is not supported (not pinned)",
                    prop.to_ascii_lowercase(),
                    raw.name
                ));
            }
        }
    }
    None
}

/// A text element right below a table element whose nodes (at least one) are only text attributes, or text attributes and
/// leaf text and field elements (corpus:"LT QR XP Container Tests" TO_AttrItem_*, TO_TextContent_* on the corpus branch
/// al-runtime-rs-staging-pub-to; the same test as al-vm xmlports.rs `text_in_table`).
fn text_in_table_shape(layout: &Layout, i: usize) -> bool {
    use ir::XmlNodeKind as K;
    let kids: Vec<usize> = (0..layout.nodes.len())
        .filter(|&k| layout.nodes[k].parent == Some(i))
        .collect();
    // One text element further down (below a text element right below a table element) with only text attributes below it
    // (corpus:"LT Y17 Xp Ns Tests"/XpNs_EmptyPrefixAmongSeveral_Export, `<b:EndpointID schemeID="0088">E1</b:EndpointID>`).
    let below_text_in_table = layout.nodes[i].parent.is_some_and(|p| {
        layout.nodes[p].kind == K::Text && layout.nodes[p].parent.is_some_and(|g| layout.nodes[g].kind == K::Table)
    });
    if layout.nodes[i].kind == K::Text
        && below_text_in_table
        && !kids.is_empty()
        && kids.iter().all(|&k| layout.nodes[k].kind == K::TextAttr)
    {
        return true;
    }
    layout.nodes[i].kind == K::Text
        && layout.nodes[i].parent.is_some_and(|p| layout.nodes[p].kind == K::Table)
        && !kids.is_empty()
        && kids.iter().all(|&k| match layout.nodes[k].kind {
            K::TextAttr => true,
            K::Text | K::Field => !layout.has_children(k),
            _ => false,
        })
}

/// A text element right below a table element whose nodes are field and text attributes and exactly one text element whose
/// nodes are only text attributes (at least one): `<entry no="R1" status="open"><admission option_value="1">A1</admission></entry>`
/// (corpus:"LT QR XP Container Tests" TP_Nested_* on the corpus branch al-runtime-rs-staging-pub-tp, xmlport 90022 in TpXpNestedObjects.al;
/// the same test as al-vm xmlports.rs `text_in_table` `Nested`). Returns the inner element.
fn nested_text_shape(layout: &Layout, i: usize) -> Option<usize> {
    use ir::XmlNodeKind as K;
    let kids_of = |n: usize| -> Vec<usize> {
        (0..layout.nodes.len())
            .filter(|&k| layout.nodes[k].parent == Some(n))
            .collect()
    };
    if layout.nodes[i].kind != K::Text || !layout.nodes[i].parent.is_some_and(|p| layout.nodes[p].kind == K::Table) {
        return None;
    }
    let mut inner = Vec::new();
    for k in kids_of(i) {
        match layout.nodes[k].kind {
            K::FieldAttr | K::TextAttr => {}
            K::Text => {
                let g = kids_of(k);
                if g.is_empty() || !g.iter().all(|&a| layout.nodes[a].kind == K::TextAttr) {
                    return None;
                }
                inner.push(k);
            }
            _ => return None,
        }
    }
    match inner[..] {
        [one] => Some(one),
        _ => None,
    }
}

pub fn build(cx: &Context, mut reasons: Vec<String>) -> ir::XmlPort {
    let layout = cx.layout;
    let mut run_reasons = layout.run_reasons.clone();
    let mut export_reasons = layout.export_reasons.clone();
    let mut import_reasons: Vec<String> = Vec::new();
    let mut nodes: Vec<ir::XmlNode> = Vec::new();
    for (i, raw) in layout.nodes.iter().enumerate() {
        let sec = &raw.section;
        let kind = raw.kind;
        let flag = |name: &str, default: bool| {
            layout
                .property(i, name)
                .map_or(default, |v| bool_prop(&v).unwrap_or(default))
        };
        let triggers = sec
            .triggers()
            .filter_map(|t| {
                cx.routine_at
                    .get(&(cx.oi, usize::from(t.syntax().text_range().start())))
                    .map(|r| (t.name().to_ascii_lowercase(), r))
            })
            .collect();
        let (min_zero, min_once, max_unbounded) = declared_occurs(layout, i);
        let mut node = ir::XmlNode {
            name: raw.name.clone(),
            xml_name: raw.xml_name.clone(),
            kind,
            parent: raw.parent,
            slot: None,
            table: None,
            table_node: None,
            field: None,
            link_node: None,
            link_fields: Vec::new(),
            auto_save: flag("AutoSave", true),
            auto_update: flag("AutoUpdate", false),
            auto_replace: flag("AutoReplace", false),
            use_temporary: flag("UseTemporary", false),
            min_zero,
            min_once,
            max_unbounded,
            width: layout.property(i, "Width").and_then(|v| v.trim().parse().ok()),
            ns_prefix: layout
                .property(i, "NamespacePrefix")
                .map(|v| crate::scan::unquote_xmlport(&v)),
            auto_calc: layout.property(i, "AutoCalcField").and_then(|v| bool_prop(&v)),
            unbound: matches!(kind, ir::XmlNodeKind::Field | ir::XmlNodeKind::Text)
                && layout.property(i, "Unbound").and_then(|v| bool_prop(&v)) == Some(true),
            source_view: (kind == ir::XmlNodeKind::Table)
                .then(|| layout.property(i, "SourceTableView"))
                .flatten(),
            required: matches!(kind, ir::XmlNodeKind::TextAttr | ir::XmlNodeKind::FieldAttr)
                .then(|| layout.property(i, "Occurrence"))
                .flatten()
                .map(|v| v.trim().eq_ignore_ascii_case("required")),
            field_validate: layout.property(i, "FieldValidate").and_then(|v| bool_prop(&v)),
            big_text: is_big_text(layout, i),
            calc_fields: Vec::new(),
            after_assign_layout: matches!(kind, ir::XmlNodeKind::Field | ir::XmlNodeKind::FieldAttr)
                && measured_shapes::after_assign_layout(layout, i),
            plain_import_layout: matches!(kind, ir::XmlNodeKind::Field | ir::XmlNodeKind::FieldAttr)
                && measured_shapes::plain_import_layout(layout, i),
            text_attr_export: kind == ir::XmlNodeKind::Text && measured_shapes::text_attr_export(cx, layout, i),
            triggers,
        };
        match kind {
            ir::XmlNodeKind::Text | ir::XmlNodeKind::TextAttr => {
                node.slot = cx.slots.get(&raw.name.to_lowercase()).copied();
                if node.slot.is_none() {
                    reasons.push(format!("variable of {} has no slot", raw.name));
                }
                // A trigger on a container text element (one with child elements) outside the shapes below refuses running the
                // port, not declaring it (Base App's xmlport 1 has OnAfterAssignVariable on one).
                // Pinned: a container whose nodes are text attributes and text elements without table or field nodes below
                // (`containers::container_tree_shape`, corpus:"LT Y60 CS Tests").
                // Pinned (
                // corpus:"LT QR XP Container Tests" TO_AttrItem_*, TO_TextContent_*): right below a
                // table element, a text element whose nodes are only text attributes, or text attributes and leaf text and
                // field elements; the runtime (al-vm xmlports.rs `text_in_table`) runs its triggers. The same for a text element
                // with field and text attributes and one text element of only text attributes below it, and for that inner
                // element (corpus:"LT QR XP Container Tests" TP_Nested_*). Measured (corpus:"XP TEA Tests"): a text element with one field attribute
                // below a temporary table element (`measured_shapes::text_attr_export`).
                if kind == ir::XmlNodeKind::Text
                    && layout.has_children(i)
                    && !node.triggers.is_empty()
                    && !text_in_table_shape(layout, i)
                    && nested_text_shape(layout, i).is_none()
                    && !raw.parent.is_some_and(|p| nested_text_shape(layout, p) == Some(i))
                    && !containers::container_tree_shape(layout, i)
                    && !containers::wrap_shape(layout, i)
                    && !containers::attributed_leaf_shape(layout, i)
                    && !containers::table_container_shape(layout, i)
                    && !containers::root_table_shape(layout, i)
                    && !node.text_attr_export
                {
                    run_reasons.push(format!(
                        "triggers of the container text element {} are not supported (not pinned)",
                        raw.name
                    ));
                }
            }
            ir::XmlNodeKind::Table => {
                node.slot = cx.slots.get(&raw.name.to_lowercase()).copied();
                node.table = raw.args.get(1).and_then(|t| table_object(cx, t));
                if node.slot.is_none() || node.table.is_none() {
                    reasons.push(format!(
                        "table element {}: table {} is outside the workspace",
                        raw.name,
                        raw.args.get(1).cloned().unwrap_or_default()
                    ));
                }
                // UseTemporary with AutoSave = false: the triggers run as for a saved row and see the imported values, the temporary
                // table holds only what a trigger inserts, the database is unchanged (corpus:"LT AJ XmlPort Temp"/XmlPort_UseTemporary_AutoSaveFalse_Import,
                // corpus:"LT AJ XmlPort Temp"/QS_VariableText_TempInteger_AutoSaveFalse,
                // corpus:"LT AJ XmlPort Temp"/QS_VariableText_TempInteger_AutoSaveFalse_ManualInsert,
                // corpus:"LT AJ XmlPort Temp"/QS_Xml_TempTable_AutoSaveFalse_Values,
                // corpus:"LT AJ XmlPort Temp"/QS_Xml_TempTable_AutoSaveFalse_ManualInsert). Pinned for a table element right below the
                // root, Xml and VariableText, without AutoUpdate or AutoReplace.
                let below_root = raw
                    .parent
                    .is_some_and(|p| layout.nodes[p].kind == ir::XmlNodeKind::Text && layout.nodes[p].parent.is_none());
                if !node.auto_save
                    && node.use_temporary
                    && (!below_root
                        || node.auto_update
                        || node.auto_replace
                        || layout.format == ir::XmlFormat::FixedText)
                {
                    reasons.push(format!(
                        "table element {}: UseTemporary with AutoSave = false",
                        raw.name
                    ));
                }
                table_props::lower(cx, layout, i, &mut node, &mut reasons, &mut import_reasons);
                let link_table = layout
                    .property(i, "LinkTable")
                    .map(|v| crate::scan::unquote_xmlport(&v));
                let link_fields = layout.property(i, "LinkFields");
                // LinkTable without LinkFields links nothing: an export shows every row under every parent, an import saves the parent
                // before the elements below it (corpus:"LT XLT Tests": BothTemporary_Export,
                // PersistentChild_Export, BothTemporary_Import_*, PersistentChild_Import_*, PersistentBoth_Import_*). LinkFields without
                // LinkTable stays refused.
                let link_fields = link_fields.or_else(|| link_table.as_ref().map(|_| String::new()));
                match (link_table, link_fields) {
                    (None, None) => {}
                    (Some(t), Some(f)) => match layout
                        .table_named(raw.parent, &t)
                        .or_else(|| layout.link_sibling_named(i, &t))
                    {
                        Some(ln) => {
                            node.link_node = Some(ln);
                            for pair in crate::scan::split_double(&f, ',')
                                .into_iter()
                                .filter(|p| !p.trim().is_empty())
                            {
                                let parts = crate::scan::split_double(&pair, '=');
                                let own = parts.first().map(|p| crate::scan::unquote_xmlport(p));
                                let other = parts.get(1).map(|p| p.trim()).and_then(|p| {
                                    let low = p.to_ascii_lowercase();
                                    (low.starts_with("field(") && p.ends_with(')'))
                                        .then(|| crate::scan::unquote_xmlport(&p[6..p.len() - 1]))
                                });
                                let own_pos = own.as_ref().and_then(|n| {
                                    node.table.and_then(|t| {
                                        cx.members[t].fields.iter().position(|x| x.name.eq_ignore_ascii_case(n))
                                    })
                                });
                                let other_pos = other.as_ref().and_then(|n| {
                                    nodes.get(ln).and_then(|l| l.table).and_then(|t| {
                                        cx.members[t].fields.iter().position(|x| x.name.eq_ignore_ascii_case(n))
                                    })
                                });
                                match (own_pos, other_pos) {
                                    (Some(a), Some(b)) => node.link_fields.push((a, b)),
                                    _ => reasons.push(format!(
                                        "table element {}: LinkFields entry `{}` is not understood",
                                        raw.name,
                                        pair.trim()
                                    )),
                                }
                            }
                        }
                        None => reasons.push(format!(
                            "table element {}: LinkTable {t} is not a table element above it",
                            raw.name
                        )),
                    },
                    _ => reasons.push(format!(
                        "table element {}: LinkTable and LinkFields must be given together",
                        raw.name
                    )),
                }
            }
            ir::XmlNodeKind::Field | ir::XmlNodeKind::FieldAttr => {
                let source = raw.args.get(1).cloned().unwrap_or_default();
                let (table_name, field_name) = match split_source_at_dot(&source) {
                    Some((t, f)) => (crate::scan::unquote_xmlport(t), crate::scan::unquote_xmlport(f)),
                    None => (String::new(), crate::scan::unquote_xmlport(&source)),
                };
                match layout.table_named(raw.parent, &table_name) {
                    Some(tn) => {
                        node.table_node = Some(tn);
                        let pos = nodes[tn].table.and_then(|t| {
                            cx.members[t]
                                .fields
                                .iter()
                                .position(|x| x.name.eq_ignore_ascii_case(&field_name))
                        });
                        match pos {
                            Some(p) => {
                                let t = nodes[tn].table.expect("a position implies a table");
                                // A FlowField exports its calculated value (assumption xmlport-exports-flowfield-calculated). An
                                // Xml import skips a FlowFilter element (al-vm xmlports.rs). An Xml export writes the field's own
                                // value, its type's default, whatever filter the view holds (xmlports/shapes-properties/
                                // corpus:"LT XpFS FlowField"/Export_Xml_SumAndCountFlowFields_Utf16, corpus:"LT XpFS FlowField"/Export_Xml_FlowFilterOnView_Utf16, corpus:"LT XpFS FlowField"/Export_Xml_FlowFilterRangeOnView_Utf16 `<SeqFilter>0</SeqFilter>`); a text format is not pinned.
                                if !matches!(
                                    cx.members[t].fields[p].class,
                                    FieldClass::Normal | FieldClass::FlowField
                                ) && layout.format != ir::XmlFormat::Xml
                                {
                                    export_reasons.push(format!(
                                        "{} is bound to a FlowFilter (what a text export writes is not pinned)",
                                        raw.name
                                    ));
                                }
                                node.field = Some(p);
                            }
                            None => reasons.push(format!(
                                "{} is bound to unknown field {field_name} of {table_name}",
                                raw.name
                            )),
                        }
                    }
                    None => reasons.push(format!("{} is not inside a table element named {table_name}", raw.name)),
                }
            }
        }
        nodes.push(node);
    }
    reasons.extend(layout.reasons.iter().cloned());
    namespace_reasons(layout, &nodes, &mut run_reasons);
    ir::XmlPort {
        direction: layout.direction,
        format: layout.format,
        field_separator: layout.field_separator.clone(),
        field_delimiter: layout.field_delimiter.clone(),
        record_separator: layout.record_separator.clone(),
        table_separator: layout.table_separator.clone(),
        text_encoding_declared: layout.text_encoding_declared,
        text_encoding: layout.text_encoding.clone(),
        utf8: layout.utf8,
        xml_utf8: layout.xml_utf8,
        namespaces: layout.namespaces.clone(),
        default_ns: layout.default_ns.clone(),
        udn_root_prefix: layout.udn_root_prefix,
        inline_schema: layout.inline_schema,
        use_lax: layout.use_lax,
        xml_v11: layout.xml_v11,
        format_evaluate_xml: layout.format_evaluate_xml,
        format_evaluate_declared: layout.format_evaluate_declared.is_some(),
        no_default_fields_validation: layout.no_default_fields_validation,
        preserve_whitespace: layout.preserve_whitespace,
        nodes,
        source_slot: cx.source_slot,
        destination_slot: cx.destination_slot,
        unsupported: reasons,
        run_unsupported: run_reasons,
        export_unsupported: export_reasons,
        import_unsupported: import_reasons,
        // A linked table element with MaxOccurs = Unbounded and a root text element with MinOccurs = Once are pinned by
        // corpus:"LT QR XP Container Tests" TS_Linked_Unbounded_* and TS_RootOnce_* (were assumptions
        // `xmlport-linked-max-unbounded`, `xmlport-root-min-occurs-once`). A port whose Namespaces no element uses rests on one
        // (`measured_shapes::unused_prefixes`); al-vm reads it to know the port's import.
        assumes: measured_shapes::unused_prefixes_assumes(layout),
        request_page: layout.request_page,
    }
}

/// Pinned: one declared namespace that a field element of the port uses (corpus:"LT Y XmlPort Tests":
/// NodeProperties_Export_NamesPrefixesAutoCalc); beside a used one or the empty prefix `""`, also a namespace no element uses:
/// the root still declares it (corpus:"BD XmlPort Tests"/BdNamespaces_PrefixNoNodeUses `q`; xmlports/shapes-properties/
/// corpus:"LT Y17 Xp Ns Tests"/XpNs_EmptyPrefixAmongSeveral_Export `u`). Every namespace unused runs in the layouts `measured_shapes::unused_prefixes` names
/// (corpus PR 1663, an assumption) and is refused elsewhere; a prefix that is not declared is not pinned. A prefix on a
/// field attribute alone is pinned (corpus:"LT Y83 Namespace Tests"/Ns_PrefixAttrOnly, needs the corpus bump).
fn namespace_reasons(layout: &Layout, nodes: &[ir::XmlNode], run_reasons: &mut Vec<String>) {
    let used: Vec<&str> = nodes.iter().filter_map(|n| n.ns_prefix.as_deref()).collect();
    let element_uses = |prefix: &str| {
        nodes.iter().any(|n| {
            matches!(
                n.kind,
                ir::XmlNodeKind::Field | ir::XmlNodeKind::FieldAttr | ir::XmlNodeKind::Text | ir::XmlNodeKind::Table
            ) && n.ns_prefix.as_deref() == Some(prefix)
        })
    };
    // A measured layout whose Namespaces no element uses (corpus PR 1663, assumption `xmlport-unused-namespace-prefix`).
    let any_used = layout.unused_prefixes || layout.namespaces.iter().any(|(p, _)| p.is_empty() || element_uses(p));
    for (prefix, _) in &layout.namespaces {
        if !any_used && !element_uses(prefix) {
            run_reasons.push(format!(
                "xmlport namespace `{prefix}` that no field element uses (not pinned)"
            ));
        }
    }
    for u in used {
        if !layout.namespaces.iter().any(|(p, _)| p == u) {
            run_reasons.push(format!(
                "NamespacePrefix `{u}` is not a declared namespace (not pinned)"
            ));
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn layout_of(src: &str) -> Layout {
        let parse = al_syntax::parse(src, &Default::default());
        let root = ast::SourceFile::cast(parse.syntax()).unwrap();
        layout(&root.objects().next().unwrap())
    }

    #[test]
    fn the_schema_is_walked_in_source_order_with_parents() {
        let l = layout_of(
            "xmlport 1 X { Direction = Export; schema { textelement(Root) { XmlName = 'Docs'; tableelement(T; Cust) { fieldelement(A; T.X) { } fieldattribute(B; T.Y) { } } } } }",
        );
        assert!(l.reasons.is_empty(), "{:?}", l.reasons);
        assert_eq!(l.direction, ir::XmlDirection::Export);
        let names: Vec<_> = l.nodes.iter().map(|n| (n.xml_name.as_str(), n.parent)).collect();
        assert_eq!(
            names,
            vec![("Docs", None), ("T", Some(0)), ("A", Some(1)), ("B", Some(1))]
        );
    }

    // corpus:xmlport:"LT AG XP Empty Request Page" (pinned by corpus:"LT AG XP Import"/RequestPage_EmptySection_ImportAndExport):
    // a `requestpage { }` with nothing in it changes nothing for Xmlport.Import and Export. The same holds
    // with empty `layout` and `actions` sections, both or one alone (corpus:xmlport:"LT QX XP RP Layout Actions",
    // corpus:xmlport:"LT QX XP RP Layout Only", corpus:xmlport:"LT QX XP RP Actions Only", pinned by
    // corpus:"LT AG XP Import"/QX_RequestPage_EmptyLayoutAndActions_ImportAndExport). One with content never opens for Export and Import
    // either (corpus:"LT Y40 XRP Tests"/Y40_Export_FromCode_Instance, corpus:"LT Y40 XRP Tests"/Y40_Export_FromCode_Static, corpus:"LT Y40 XRP Tests"/TryImport, corpus:"LT Y40 XRP Tests"/Y40_Import_FromCode, corpus master ac3499d6): it only marks
    // the port as having a request page, which a Run with the request window opens.
    #[test]
    fn a_request_page_never_refuses_export_and_import() {
        let schema = "schema { textelement(R) { } }";
        for sub in [
            "requestpage { }",
            "requestpage { layout { } actions { } }",
            "requestpage { layout { } }",
            "requestpage { actions { } }",
        ] {
            let l = layout_of(&format!("xmlport 1 X {{ {schema} {sub} }}"));
            assert!(l.run_reasons.is_empty(), "{sub}: {:?}", l.run_reasons);
            assert!(!l.request_page, "{sub}");
        }
        for full in [
            "requestpage { layout { area(content) { field(F; F) { } } } }",
            "requestpage { actions { area(processing) { action(A) { } } } }",
            "requestpage { SaveValues = true; }",
            "requestpage { trigger OnOpenPage() begin end; }",
        ] {
            let l = layout_of(&format!("xmlport 1 X {{ {schema} {full} }}"));
            assert!(l.run_reasons.is_empty(), "{full}: {:?}", l.run_reasons);
            assert!(l.request_page, "{full}");
        }
    }

    // corpus:xmlport:"LT QR XP Containers" and corpus:"W7 XmlPort Probes"/Occurrence_TextElements_MissingAndOptional, corpus:"W7 XmlPort Probes"/Occurrence_TextElements_RepeatedAndMisplaced pin these values;
    // a nested table element's MinOccurs below an AutoUpdate parent and a container's MaxOccurs = Unbounded are not pinned.
    #[test]
    fn an_explicit_min_occurs_once_on_a_table_element_runs() {
        // corpus:"LT SG XP Occurs Tests" TF_MinOnce_*, TF_MinMaxOnce_*: the default, written out.
        let l = layout_of(
            "xmlport 1 X { schema { textelement(R) { tableelement(H; Cust) { MinOccurs = Once; MaxOccurs = Once; fieldelement(N; H.X) { } } } } }",
        );
        assert!(l.run_reasons.is_empty(), "{:?}", l.run_reasons);
    }

    #[test]
    fn max_occurs_once_on_a_linked_nested_table_element_runs_only_without_link_fields_and_with_min_occurs_zero() {
        // Writer TT's branch al-runtime-rs-staging-tt, corpus:"LT QR XP Container Tests" TT_Confirm_Export_* (xmlport 90103). The unlinked
        // one is `min_once_unbounded_and_min_zero_once_run_on_an_unlinked_nested_table_element`.
        let ok = layout_of(
            "xmlport 1 X { schema { textelement(R) { tableelement(H; Cust) { tableelement(L; Line) { LinkTable = H; MinOccurs = Zero; MaxOccurs = Once; fieldelement(N; L.X) { } } } } } }",
        );
        assert!(ok.run_reasons.is_empty(), "{:?}", ok.run_reasons);
        for refused in [
            "xmlport 1 X { schema { textelement(R) { tableelement(H; Cust) { tableelement(L; Line) { LinkTable = H; LinkFields = A = field(B); MinOccurs = Zero; MaxOccurs = Once; fieldelement(N; L.X) { } } } } } }",
            "xmlport 1 X { schema { textelement(R) { tableelement(H; Cust) { tableelement(L; Line) { LinkTable = H; MaxOccurs = Once; fieldelement(N; L.X) { } } } } } }",
        ] {
            assert!(!layout_of(refused).run_reasons.is_empty(), "{refused}");
        }
    }

    #[test]
    fn max_occurs_once_without_min_occurs_on_a_linked_nested_table_element_with_link_fields_runs() {
        // corpus:"LT XOM Nested Once Tests" XOM_TempOnce_*, XOM_RealOnce_* (export) and
        // XOM_ImportOnce_* (import of a real table).
        let shape = |direction: &str, extra: &str| {
            format!(
                "xmlport 1 X {{ Direction = {direction}; schema {{ textelement(R) {{ tableelement(H; Cust) {{ tableelement(L; Line) {{ LinkTable = H; LinkFields = A = field(B); MaxOccurs = Once; {extra} fieldelement(N; L.X) {{ }} }} }} }} }} }}"
            )
        };
        for ok in [
            shape("Export", ""),
            shape("Export", "UseTemporary = true;"),
            shape("Import", ""),
        ] {
            assert!(layout_of(&ok).run_reasons.is_empty(), "{ok}");
        }
        for refused in [
            shape("Import", "UseTemporary = true;"),
            shape("Import", "MinOccurs = Once;"),
            shape("Both", ""),
        ] {
            assert!(!layout_of(&refused).run_reasons.is_empty(), "{refused}");
        }
    }

    #[test]
    fn min_once_unbounded_and_min_zero_once_run_on_an_unlinked_nested_table_element() {
        // Writer TU's branch al-runtime-rs-staging-tu, corpus:"LT QR XP Container Tests" TU_NestedTemp_* (xmlport 90129).
        for ok in [
            "xmlport 1 X { Direction = Export; schema { textelement(R) { tableelement(H; Cust) { tableelement(L; Line) { MinOccurs = Once; MaxOccurs = Unbounded; fieldelement(N; L.X) { } } } } } }",
            "xmlport 1 X { Direction = Export; schema { textelement(R) { tableelement(H; Cust) { tableelement(L; Line) { MinOccurs = Zero; MaxOccurs = Once; fieldelement(N; L.X) { } } } } } }",
            // Corpus master corpus:"LT NP4 XmlPort Tests"/SeedHeadsAndChildren, corpus:"LT NP4 XmlPort Tests"/NP4_XmlPort_OnceOnce_TwoRows (NP4_XmlPort_OnceOnce_*, xmlport 93416).
            "xmlport 1 X { Direction = Export; schema { textelement(R) { tableelement(H; Cust) { tableelement(L; Line) { MinOccurs = Once; MaxOccurs = Once; fieldelement(N; L.X) { } } } } } }",
        ] {
            assert!(layout_of(ok).run_reasons.is_empty(), "{ok}");
        }
        let refused = "xmlport 1 X { Direction = Export; schema { textelement(R) { tableelement(H; Cust) { tableelement(L; Line) { MinOccurs = Once; fieldelement(N; L.X) { } } } } } }";
        assert!(!layout_of(refused).run_reasons.is_empty(), "{refused}");
    }

    #[test]
    fn an_explicit_max_occurs_unbounded_on_a_linked_nested_table_element_runs() {
        // Writer TS's branch al-runtime-rs-staging-pub-ts, corpus:"LT QR XP Container Tests" TS_Linked_Unbounded_* (xmlport 90082): the
        // default, written out.
        let l = layout_of(
            "xmlport 1 X { schema { textelement(R) { tableelement(H; Cust) { tableelement(L; Line) { LinkTable = H; LinkFields = A = field(B); MinOccurs = Zero; MaxOccurs = Unbounded; fieldelement(N; L.X) { } } } } } }",
        );
        assert!(l.run_reasons.is_empty(), "{:?}", l.run_reasons);
        // Without LinkTable it stays refused.
        let unlinked = layout_of(
            "xmlport 1 X { schema { textelement(R) { tableelement(H; Cust) { tableelement(L; Line) { MinOccurs = Zero; MaxOccurs = Unbounded; fieldelement(N; L.X) { } } } } } }",
        );
        assert!(!unlinked.run_reasons.is_empty());
    }

    #[test]
    fn an_explicit_min_occurs_once_on_the_root_runs() {
        // Writer TS's branch al-runtime-rs-staging-pub-ts, corpus:"LT QR XP Container Tests" TS_RootOnce_* (xmlport 90085): the default,
        // written out.
        let l = layout_of(
            "xmlport 1 X { schema { textelement(R) { MinOccurs = Once; tableelement(H; Cust) { fieldelement(N; H.X) { } } } } }",
        );
        assert!(l.run_reasons.is_empty(), "{:?}", l.run_reasons);
        // MinOccurs = Zero on the root runs too (corpus:"XP Root Min Zero", corpus branch al-runtime-rs-staging-r6963), on a root that
        // holds elements; on a root without children it is not pinned.
        let zero = layout_of(
            "xmlport 1 X { schema { textelement(R) { MinOccurs = Zero; tableelement(H; Cust) { fieldelement(N; H.X) { } } } } }",
        );
        assert!(zero.run_reasons.is_empty(), "{:?}", zero.run_reasons);
        let leaf = layout_of("xmlport 1 X { schema { textelement(R) { MinOccurs = Zero; } } }");
        assert!(!leaf.run_reasons.is_empty());
    }

    #[test]
    fn use_default_namespace_with_named_namespaces_on_elements_runs_on_export() {
        // corpus:"LT XUD Namespace Tests" XUD_*_Export; the import is refused.
        let port = |direction: &str, extra: &str| {
            layout_of(&format!(
                "xmlport 7 X {{ Direction = {direction}; Encoding = UTF8; Namespaces = soap = 'urn:s', tem = 'urn:t'; UseDefaultNamespace = true; {extra} schema {{ textelement(Envelope) {{ NamespacePrefix = 'soap'; textelement(Body) {{ NamespacePrefix = 'soap'; tableelement(H; Cust) {{ fieldelement(N; H.X) {{ NamespacePrefix = 'tem'; }} fieldattribute(A; H.Y) {{ }} }} }} }} }} }}"
            ))
        };
        // A field attribute on an unprefixed table element is pinned (corpus:"LT XDN Namespace Tests" XDN_Attr*_Export); an
        // attribute on the root is not.
        let with_attr = port("Both", "");
        assert!(with_attr.run_reasons.is_empty(), "{:?}", with_attr.run_reasons);
        assert!(with_attr.udn_root_prefix);
        let root_attr = layout_of(
            "xmlport 7 X { Direction = Both; Encoding = UTF8; Namespaces = soap = 'urn:s', tem = 'urn:t'; UseDefaultNamespace = true; schema { textelement(Envelope) { NamespacePrefix = 'soap'; textattribute(V) { } textelement(Body) { NamespacePrefix = 'soap'; } } } }",
        );
        assert!(!root_attr.run_reasons.is_empty());
        let no_attr = |direction: &str, extra: &str| {
            layout_of(&format!(
                "xmlport 7 X {{ Direction = {direction}; Encoding = UTF8; Namespaces = soap = 'urn:s', tem = 'urn:t'; UseDefaultNamespace = true; {extra} schema {{ textelement(Envelope) {{ NamespacePrefix = 'soap'; textelement(Body) {{ NamespacePrefix = 'soap'; tableelement(H; Cust) {{ fieldelement(N; H.X) {{ NamespacePrefix = 'tem'; }} }} }} }} }} }}"
            ))
        };
        let both = no_attr("Both", "");
        assert!(both.run_reasons.is_empty(), "{:?}", both.run_reasons);
        assert!(both.udn_root_prefix);
        assert_eq!(
            both.default_ns.as_deref(),
            Some("urn:microsoft-dynamics-nav/xmlports/x7")
        );
        assert!(!no_attr("Import", "").run_reasons.is_empty());
        assert!(!no_attr("Both", "UseLax = true;").run_reasons.is_empty());
    }

    #[test]
    fn namespaces_no_element_uses_run_in_the_measured_layouts_only() {
        // Corpus PR 1663, XpUnusedNsPrefix.al: the reporter's port (:54) and one fact flipped at a time.
        let port = |props: &str, schema: &str| {
            layout_of(&format!(
                "xmlport 7 X {{ Format = Xml; UseRequestPage = false; {props} schema {{ {schema} }} }}"
            ))
        };
        let ns = "Namespaces = xsd = 'urn:xsd', xsi = 'urn:xsi';";
        let dn = "DefaultNamespace = 'urn:o'; UseDefaultNamespace = true;";
        let leaf = "textelement(Response) { textelement(Status) { trigger OnBeforePassVariable() begin Status := 'ok'; end; } }";
        let table = "textelement(Items) { tableelement(Rw; Cust) { XmlName = 'Item'; fieldattribute(Id; Rw.X) { } fieldelement(Name; Rw.Y) { } } }";
        let served = |l: &Layout| l.unused_prefixes && l.run_reasons.is_empty();
        let reporter = port(&format!("Direction = Export; Encoding = UTF8; {dn} {ns}"), leaf);
        assert!(served(&reporter), "{:?}", reporter.run_reasons);
        assert_eq!(reporter.default_ns.as_deref(), Some("urn:o"));
        assert!(!reporter.udn_root_prefix);
        let own = port(
            &format!("Direction = Export; Encoding = UTF8; UseDefaultNamespace = true; {ns}"),
            leaf,
        );
        assert_eq!(
            own.default_ns.as_deref(),
            Some("urn:microsoft-dynamics-nav/xmlports/x7")
        );
        let plain = port(&format!("Direction = Export; Encoding = UTF8; {ns}"), leaf);
        assert!(served(&plain) && plain.default_ns.is_none());
        assert!(served(&port(
            &format!("Direction = Both; Encoding = UTF8; {dn} {ns}"),
            table
        )));
        let text_attr = |prefix: &str| {
            format!(
                "textelement(Response) {{ textattribute(Ver) {{ NamespacePrefix = '{prefix}'; trigger OnBeforePassVariable() begin Ver := 'v1'; end; }} textelement(Status) {{ trigger OnBeforePassVariable() begin Status := 'ok'; end; }} }}"
            )
        };
        assert!(served(&port(
            &format!("Direction = Export; Encoding = UTF8; {dn} {ns}"),
            &text_attr("xsi")
        )));
        // Not measured: Direction = Both with the text leaf, Import, UTF16 without a default namespace, three prefixes, no
        // Encoding, UseLax, a text format, the empty prefix, a table element with MinOccurs.
        for (props, schema) in [
            (
                format!("Direction = Both; Encoding = UTF8; {dn} {ns}"),
                leaf.to_string(),
            ),
            (
                format!("Direction = Import; Encoding = UTF8; {dn} {ns}"),
                table.to_string(),
            ),
            (format!("Direction = Export; Encoding = UTF16; {ns}"), leaf.to_string()),
            (
                format!(
                    "Direction = Export; Encoding = UTF8; {dn} Namespaces = a = 'urn:a', b = 'urn:b', c = 'urn:c';"
                ),
                leaf.to_string(),
            ),
            (format!("Direction = Export; {dn} {ns}"), leaf.to_string()),
            (
                format!("Direction = Export; Encoding = UTF8; UseLax = true; {dn} {ns}"),
                leaf.to_string(),
            ),
            (
                "Direction = Export; Encoding = UTF8; Namespaces = \"\" = 'urn:e', xsd = 'urn:xsd';".to_string(),
                leaf.to_string(),
            ),
            (
                format!("Direction = Export; Encoding = UTF8; {dn} {ns}"),
                table.replace("XmlName = 'Item';", "MinOccurs = Zero;"),
            ),
            // Every cell declares two different, non-empty uris, each different from the element namespace and BC's own
            // namespace: a prefix uri equal to DefaultNamespace, to BC's own namespace, to the other prefix's, or empty is not
            // measured.
            (
                format!("Direction = Export; Encoding = UTF8; {dn} Namespaces = xsd = 'urn:o', xsi = 'urn:xsi';"),
                leaf.to_string(),
            ),
            (
                "Direction = Export; Encoding = UTF8; DefaultNamespace = 'urn:o'; UseDefaultNamespace = false; Namespaces = xsd = 'urn:xsd', xsi = 'urn:o';".to_string(),
                leaf.to_string(),
            ),
            (
                "Direction = Export; Encoding = UTF8; UseDefaultNamespace = true; Namespaces = xsd = 'urn:microsoft-dynamics-nav/xmlports/x7', xsi = 'urn:xsi';".to_string(),
                leaf.to_string(),
            ),
            (
                "Direction = Export; Encoding = UTF8; Namespaces = xsd = 'urn:xsd', xsi = 'urn:microsoft-dynamics-nav/xmlports/x7';".to_string(),
                leaf.to_string(),
            ),
            (
                format!("Direction = Export; Encoding = UTF8; {dn} Namespaces = xsd = 'urn:s', xsi = 'urn:s';"),
                leaf.to_string(),
            ),
            (
                format!("Direction = Export; Encoding = UTF8; {dn} Namespaces = xsd = '', xsi = 'urn:xsi';"),
                leaf.to_string(),
            ),
            // The text attribute's NamespacePrefix names the second declared prefix in the cell (:209); the first is not
            // measured.
            (
                format!("Direction = Export; Encoding = UTF8; {dn} {ns}"),
                text_attr("xsd"),
            ),
        ] {
            let l = port(&props, &schema);
            assert!(!l.unused_prefixes, "{props} {schema}");
        }
    }

    #[test]
    fn a_text_attribute_in_bc_s_own_namespace_runs() {
        // corpus:"LT SG XP Occurs Tests" TF_NsAttr_*: UseDefaultNamespace without DefaultNamespace and text attributes.
        let l = layout_of(
            "xmlport 7 X { UseDefaultNamespace = true; schema { textelement(R) { textattribute(V) { } tableelement(H; Cust) { MinOccurs = Zero; fieldattribute(N; H.X) { } } } } }",
        );
        assert!(l.run_reasons.is_empty(), "{:?}", l.run_reasons);
        assert_eq!(l.default_ns.as_deref(), Some("urn:microsoft-dynamics-nav/xmlports/x7"));
    }

    #[test]
    fn default_namespace_with_use_default_namespace_names_the_namespace() {
        // corpus:"BD XmlPort Tests"/BdDefaultNamespace_PortWithDefaultNamespace, corpus:"BD XmlPort Tests"/BdXmlVersionNo_V11_ImportOtherDeclarations BdDefaultNamespace_PortWithDefaultNamespace (xmlport 81085).
        let l = layout_of(
            "xmlport 7 X { DefaultNamespace = 'urn:bd-default'; UseDefaultNamespace = true; schema { textelement(R) { tableelement(H; Cust) { fieldelement(N; H.X) { } } } } }",
        );
        assert!(l.run_reasons.is_empty(), "{:?}", l.run_reasons);
        assert_eq!(l.default_ns.as_deref(), Some("urn:bd-default"));
        let lax = layout_of(
            "xmlport 7 X { DefaultNamespace = 'urn:bd-default'; UseDefaultNamespace = true; UseLax = true; schema { textelement(R) { } } }",
        );
        assert!(!lax.run_reasons.is_empty());
    }

    #[test]
    fn only_the_pinned_occurs_values_run() {
        let ok = layout_of(
            "xmlport 1 X { schema { textelement(R) { MaxOccurs = Once; textelement(Q) { MinOccurs = Once; MaxOccurs = Once; tableelement(H; Cust) { MinOccurs = Zero; MaxOccurs = Unbounded; fieldelement(N; H.X) { MinOccurs = Zero; MaxOccurs = Once; } } } textelement(S) { MinOccurs = Zero; MaxOccurs = Unbounded; } } } }",
        );
        assert!(ok.run_reasons.is_empty(), "{:?}", ok.run_reasons);
        for (src, want) in [
            (
                "textelement(R) { textelement(Q) { MaxOccurs = Unbounded; textelement(L) { } } }",
                "maxoccurs = unbounded of container textelement Q",
            ),
            (
                "textelement(R) { MaxOccurs = Unbounded; textelement(L) { } }",
                "maxoccurs = unbounded of container textelement R",
            ),
            (
                "textelement(R) { tableelement(H; Cust) { tableelement(C; Cust) { MinOccurs = Once; } } }",
                "minoccurs = once of tableelement C",
            ),
            (
                "textelement(R) { tableelement(H; Cust) { AutoUpdate = true; tableelement(C; Cust) { MinOccurs = Zero; } } }",
                "minoccurs = zero of tableelement C",
            ),
            (
                "textelement(R) { tableelement(H; Cust) { fieldelement(N; H.X) { MinOccurs = Unbounded; } } }",
                "minoccurs = unbounded of fieldelement N",
            ),
        ] {
            let l = layout_of(&format!("xmlport 1 X {{ schema {{ {src} }} }}"));
            let all = l.run_reasons.join("; ");
            assert!(all.contains(want), "{src}: {all}");
        }
    }

    // XmlPortTriggerFlow.al:74959-74960 (tests :293-399): a nested table element with MinOccurs = Zero runs on export, and on
    // import below a parent with AutoReplace = true. RcXmlPortNestedImport.al (tests XmlPortTriggerFlow.al:452-566): also below
    // a parent without AutoReplace and AutoUpdate, on two and three levels. Below a parent with AutoUpdate or AutoSave = false
    // on import, and any MaxOccurs, stay refused.
    #[test]
    fn a_nested_optional_table_element_runs_on_export_and_below_a_saving_import_parent() {
        for src in [
            "Direction = Export; schema { textelement(R) { tableelement(H; Cust) { tableelement(C; Cust) { MinOccurs = Zero; } } } }",
            "Direction = Import; schema { textelement(R) { tableelement(H; Cust) { AutoReplace = true; tableelement(C; Cust) { MinOccurs = Zero; } } } }",
            "Direction = Import; schema { textelement(R) { tableelement(H; Cust) { tableelement(C; Cust) { MinOccurs = Zero; tableelement(G; Cust) { MinOccurs = Zero; } } } } }",
        ] {
            let l = layout_of(&format!("xmlport 1 X {{ {src} }}"));
            assert!(l.run_reasons.is_empty(), "{src}: {:?}", l.run_reasons);
        }
        for (src, want) in [
            (
                "Direction = Import; schema { textelement(R) { tableelement(H; Cust) { AutoUpdate = true; tableelement(C; Cust) { MinOccurs = Zero; } } } }",
                "minoccurs = zero of tableelement C",
            ),
            (
                "Direction = Import; schema { textelement(R) { tableelement(H; Cust) { AutoReplace = true; AutoSave = false; tableelement(C; Cust) { MinOccurs = Zero; } } } }",
                "minoccurs = zero of tableelement C",
            ),
            (
                "Direction = Export; schema { textelement(R) { tableelement(H; Cust) { tableelement(C; Cust) { MaxOccurs = Unbounded; } } } }",
                "maxoccurs = unbounded of tableelement C",
            ),
        ] {
            let l = layout_of(&format!("xmlport 1 X {{ {src} }}"));
            let all = l.run_reasons.join("; ");
            assert!(all.contains(want), "{src}: {all}");
        }
    }

    #[test]
    fn what_the_corpus_does_not_pin_becomes_a_reason() {
        let l = layout_of(
            "xmlport 1 X { Format = Binary; schema { textelement(Root) { MinOccurs = Zero; trigger OnPreXmlItem() begin end; } } requestpage { SaveValues = true; } }",
        );
        let all = [l.reasons.clone(), l.run_reasons.clone()].concat().join("; ");
        assert!(all.contains("Format = binary"), "{all}");
        assert!(all.contains("property minoccurs"), "{all}");
        assert!(all.contains("trigger onprexmlitem"), "{all}");
        assert!(!all.contains("request pages"), "{all}");
        assert!(l.request_page);
    }

    // Mutation-testing additions (docs/status.md debt).

    #[test]
    fn only_utf8_is_an_accepted_text_encoding() {
        for ok in ["UTF8", "utf8", "UTF8 "] {
            let l = layout_of(&format!(
                "xmlport 1 X {{ TextEncoding = {ok}; schema {{ textelement(Root) {{ }} }} }}"
            ));
            assert!(l.reasons.is_empty(), "{ok}: {:?}", l.reasons);
        }
        let l = layout_of("xmlport 1 X { TextEncoding = UTF16; schema { textelement(Root) { } } }");
        assert!(
            l.run_reasons.join(";").contains("property textencoding"),
            "{:?}",
            l.run_reasons
        );
    }

    #[test]
    fn inert_object_properties_are_accepted_and_others_are_reasons() {
        for name in INERT_OBJECT_PROPERTIES {
            let l = layout_of(&format!(
                "xmlport 1 X {{ {name} = 'x'; schema {{ textelement(Root) {{ }} }} }}"
            ));
            assert!(l.reasons.is_empty(), "{name}: {:?}", l.reasons);
        }
        let l = layout_of("xmlport 1 X { Encoding = Windows; schema { textelement(Root) { } } }");
        assert!(
            l.run_reasons.join(";").contains("property encoding"),
            "{:?}",
            l.run_reasons
        );
    }

    #[test]
    fn a_quote_hides_parentheses_from_the_nesting_count() {
        assert_eq!(
            crate::scan::split_double("\"A(B\" = FIELD(X), C = FIELD(Y)", ','),
            vec!["\"A(B\" = FIELD(X)", " C = FIELD(Y)"]
        );
        assert_eq!(
            crate::scan::split_double("\"A)B\" = FIELD(X), C = FIELD(Y)", ','),
            vec!["\"A)B\" = FIELD(X)", " C = FIELD(Y)"]
        );
        assert_eq!(
            crate::scan::split_double("A = FIELD(X, Y), B", ','),
            vec!["A = FIELD(X, Y)", " B"]
        );
    }

    #[test]
    fn link_fields_split_at_top_level_commas() {
        assert_eq!(
            crate::scan::split_double("\"A,B\" = FIELD(X), C = FIELD(Y)", ','),
            vec!["\"A,B\" = FIELD(X)", " C = FIELD(Y)"]
        );
    }
}

#[cfg(test)]
mod lowering_tests {
    use crate::lower::compile;
    use crate::workspace::AppSource;
    use al_ir as ir;

    const SRC: &str = r#"
table 50001 Parent { fields { field(1; No; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; No) { } } }
table 50002 Child { fields { field(1; No; Integer) { } field(2; ParentNo; Integer) { } } keys { key(PK; No) { } } }
xmlport 50010 X
{
    Direction = Export; Format = Xml; UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            XmlName = 'Docs';
            tableelement(P; Parent)
            {
                XmlName = 'Doc';
                textattribute(Note) { trigger OnBeforePassVariable() begin Note := 'n'; end; }
                fieldelement(Number; P.No) { }
                tableelement(C; Child)
                {
                    LinkTable = P;
                    LinkFields = ParentNo = FIELD(No);
                    fieldattribute(Id; C.No) { }
                }
            }
        }
    }
    var Counter: Integer;
    procedure Bump() begin Counter += 1; end;
}
"#;

    fn lowered() -> ir::Object {
        let (ws, l) = compile(
            vec![AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("f.al".into(), SRC.into())],
            }],
            &Default::default(),
        );
        assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
        l.program
            .objects
            .iter()
            .find(|o| o.kind == al_ir::ObjKind::XmlPort)
            .cloned()
            .unwrap()
    }

    // The element variables take the first global slots, then the two hidden streams, then the
    // declared variables; the nodes point at those slots, at fields by position and at links.
    #[test]
    fn schema_nodes_point_at_slots_fields_and_links() {
        let o = lowered();
        let names: Vec<_> = o.globals.iter().map(|g| g.name.as_str()).collect();
        assert_eq!(
            names,
            ["Root", "P", "Note", "C", "__source", "__destination", "Counter"]
        );
        let xp = o.xmlport.as_ref().unwrap();
        assert!(xp.unsupported.is_empty(), "{:?}", xp.unsupported);
        assert_eq!((xp.source_slot, xp.destination_slot), (4, 5));
        let kinds: Vec<_> = xp
            .nodes
            .iter()
            .map(|n| (n.xml_name.as_str(), n.kind, n.parent))
            .collect();
        use ir::XmlNodeKind::*;
        assert_eq!(
            kinds,
            vec![
                ("Docs", Text, None),
                ("Doc", Table, Some(0)),
                ("Note", TextAttr, Some(1)),
                ("Number", Field, Some(1)),
                ("C", Table, Some(1)),
                ("Id", FieldAttr, Some(4)),
            ]
        );
        let (p, field, child) = (&xp.nodes[1], &xp.nodes[3], &xp.nodes[4]);
        assert_eq!((p.slot, field.table_node, field.field), (Some(1), Some(1), Some(0)));
        assert_eq!((child.link_node, child.link_fields.clone()), (Some(1), vec![(1, 0)]));
        assert!(child.auto_save && !child.auto_update && !child.auto_replace && !child.use_temporary);
        assert!(xp.nodes[2].trigger("onbeforepassvariable").is_some());
        assert_eq!(xp.direction, ir::XmlDirection::Export);
    }

    #[test]
    fn an_unknown_field_or_table_is_a_reason() {
        let bad = SRC.replace("fieldelement(Number; P.No)", "fieldelement(Number; P.Nope)");
        let (_, l) = compile(
            vec![AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("f.al".into(), bad)],
            }],
            &Default::default(),
        );
        let o = l
            .program
            .objects
            .iter()
            .find(|o| o.kind == al_ir::ObjKind::XmlPort)
            .unwrap();
        let why = o.xmlport.as_ref().unwrap().unsupported.join(";");
        assert!(why.contains("unknown field Nope"), "{why}");
    }
    // Mutation-testing additions (docs/status.md debt).

    fn reasons_of(src: String) -> String {
        let (_, l) = compile(
            vec![AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("f.al".into(), src)],
            }],
            &Default::default(),
        );
        let o = l
            .program
            .objects
            .iter()
            .find(|o| o.kind == al_ir::ObjKind::XmlPort)
            .unwrap();
        o.xmlport.as_ref().unwrap().unsupported.join(";")
    }

    fn run_reasons_of(src: String) -> String {
        let (_, l) = compile(
            vec![AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("f.al".into(), src)],
            }],
            &Default::default(),
        );
        let o = l
            .program
            .objects
            .iter()
            .find(|o| o.kind == al_ir::ObjKind::XmlPort)
            .unwrap();
        o.xmlport.as_ref().unwrap().run_unsupported.join(";")
    }

    #[test]
    fn a_field_must_sit_inside_a_table_element_of_the_name_it_binds() {
        // Root is a text element, Q is no element at all, and P is a table element of another name.
        for name in ["Root", "Q"] {
            let why = reasons_of(SRC.replace(
                "fieldelement(Number; P.No)",
                &format!("fieldelement(Number; {name}.No)"),
            ));
            assert!(
                why.contains(&format!("is not inside a table element named {name}")),
                "{name}: {why}"
            );
        }
        assert_eq!(reasons_of(SRC.to_string()), "");
    }

    #[test]
    fn a_quoted_table_name_with_a_dot_binds_its_field() {
        // Base Application's xmlport 1225 binds `"Data Exch. Def".Code`: the dot inside the quotes is part of the name.
        let src = SRC
            .replace("tableelement(P; Parent)", "tableelement(\"P. Q\"; Parent)")
            .replace("fieldelement(Number; P.No)", "fieldelement(Number; \"P. Q\".No)")
            .replace("LinkTable = P;", "LinkTable = \"P. Q\";");
        assert_eq!(reasons_of(src), "");
    }

    #[test]
    fn a_field_element_with_pinned_child_nodes_runs_and_others_refuse_the_run() {
        // corpus:"LT AF XmlPort Attr Children" pins attributes and a leaf text or field element below a field element.
        let why = run_reasons_of(SRC.replace(
            "fieldelement(Number; P.No) { }",
            "fieldelement(Number; P.No) { textattribute(Utc) { } }",
        ));
        assert_eq!(why, "");
        let why = run_reasons_of(SRC.replace(
            "fieldelement(Number; P.No) { }",
            "fieldelement(Number; P.No) { textelement(Utc) { textelement(Deeper) { } } }",
        ));
        assert!(
            why.contains("child node textelement of the field element Number"),
            "{why}"
        );
    }

    #[test]
    fn link_table_may_name_the_table_element_right_before_it_under_a_text_element() {
        // corpus:xmlport:"LT R6924e Link Sibling": `Root > Hdr, Line` with `LinkTable = Hdr` compiles on BC and is built.
        let sibling = |schema: &str| {
            SRC.replace(
                "tableelement(P; Parent)",
                &format!("{schema}\n            tableelement(P; Parent)"),
            )
            .replace("LinkTable = P;", "")
            .replace("LinkFields = ParentNo = FIELD(No);", "")
        };
        let ok = sibling(
            "tableelement(H; Parent) { fieldattribute(HNo; H.No) { } }\n            tableelement(L; Child) { LinkTable = H; LinkFields = ParentNo = FIELD(No); fieldattribute(LId; L.No) { } }",
        );
        assert_eq!(reasons_of(ok), "");
        // A sibling that is not the node right before it stays refused.
        let gap = sibling(
            "tableelement(H; Parent) { fieldattribute(HNo; H.No) { } }\n            textelement(Gap) { }\n            tableelement(L; Child) { LinkTable = H; LinkFields = ParentNo = FIELD(No); fieldattribute(LId; L.No) { } }",
        );
        assert!(reasons_of(gap).contains("LinkTable H is not a table element above it"));
        // A table element between the two is pinned (R6924eLinkSibling.al xmlport 95357), and so is the pair below another table
        // element (xmlport 95358) and in the text formats (xmlports 95355, 95356).
        let between = sibling(
            "tableelement(H; Parent) { fieldattribute(HNo; H.No) { } }\n            tableelement(B; Parent) { fieldattribute(BNo; B.No) { } }\n            tableelement(L; Child) { LinkTable = H; LinkFields = ParentNo = FIELD(No); fieldattribute(LId; L.No) { } }",
        );
        assert_eq!(reasons_of(between), "");
        let below = SRC
            .replace("LinkTable = P;", "")
            .replace("LinkFields = ParentNo = FIELD(No);", "")
            .replace(
                "tableelement(C; Child)",
                "tableelement(H; Parent) { fieldattribute(HNo; H.No) { } }\n                tableelement(C; Child)",
            )
            .replace(
                "fieldattribute(Id; C.No) { }",
                "LinkTable = H; LinkFields = ParentNo = FIELD(No); fieldattribute(Id; C.No) { }",
            );
        assert_eq!(reasons_of(below), "");
        let text = |format: &str| {
            format!(
                "table 50003 Hdr {{ fields {{ field(1; No; Code[10]) {{ }} }} keys {{ key(PK; No) {{ }} }} }}
                 table 50004 Ln {{ fields {{ field(1; Doc; Code[10]) {{ }} field(2; Nr; Integer) {{ }} }} keys {{ key(PK; Doc, Nr) {{ }} }} }}
                 xmlport 50011 T {{ Direction = Export; Format = {format}; UseRequestPage = false;
                   schema {{ textelement(Root) {{
                     tableelement(H; Hdr) {{ fieldelement(No; H.No) {{ Width = 4; }} }}
                     tableelement(L; Ln) {{ LinkTable = H; LinkFields = Doc = field(No); fieldelement(Doc; L.Doc) {{ Width = 4; }} fieldelement(Nr; L.Nr) {{ Width = 3; }} }}
                   }} }} }}"
            )
        };
        assert_eq!(reasons_of(text("VariableText")), "");
        assert_eq!(reasons_of(text("FixedText")), "");
    }

    #[test]
    fn link_table_must_name_a_table_element_above() {
        for name in ["Root", "Q", "C"] {
            let why = reasons_of(SRC.replace("LinkTable = P;", &format!("LinkTable = {name};")));
            assert!(
                why.contains(&format!("LinkTable {name} is not a table element above it")),
                "{name}: {why}"
            );
        }
        // LinkFields without LinkTable stays refused; LinkTable alone links nothing (corpus:"LT XLT Tests").
        let why = reasons_of(SRC.replace("LinkTable = P;", ""));
        assert!(why.contains("LinkTable and LinkFields must be given together"), "{why}");
        assert_eq!(reasons_of(SRC.replace("LinkFields = ParentNo = FIELD(No);", "")), "");
    }

    #[test]
    fn a_container_text_element_with_a_trigger_is_not_a_reason_the_run_refuses_it() {
        // The runtime refuses it when the port runs (al-vm/tests/xmlports.rs), so code that only
        // holds the port stays runnable.
        let why = reasons_of(SRC.replace(
            "XmlName = 'Docs';",
            "XmlName = 'Docs'; textelement(Leaf) { } trigger OnBeforePassVariable() begin end;",
        ));
        assert!(!why.contains("container text element"), "{why}");
        // A root beside a table element is a pinned shape (corpus:"LT Y83 Misc Tests" ContainerTriggers_Nested): no reason to refuse.
        let pinned = run_reasons_of(SRC.replace(
            "XmlName = 'Docs';",
            "XmlName = 'Docs'; trigger OnBeforePassVariable() begin end;",
        ));
        assert!(!pinned.contains("container text element"), "{pinned}");
        // Without a table element it is not.
        let src = SRC.replace(
            "XmlName = 'Docs';",
            "XmlName = 'Docs'; textelement(Leaf) { } trigger OnBeforePassVariable() begin end;",
        );
        let src = src
            .replace("tableelement(P; Parent)", "textelement(P)")
            .replace("fieldelement(Number; P.No) { }", "");
        let src = src.replace("tableelement(C; Child)\n                {\n                    LinkTable = P;\n                    LinkFields = ParentNo = FIELD(No);\n                    fieldattribute(Id; C.No) { }\n                }", "");
        let run = run_reasons_of(src);
        assert!(run.contains("triggers of the container text element Root"), "{run}");
    }

    #[test]
    fn format_evaluate_xml_and_legacy_are_understood_and_others_are_run_reasons() {
        // corpus:"Probe XmlPort FormatEvaluate"
        for v in ["Xml", "Legacy"] {
            let src = SRC.replace(
                "Direction = Export;",
                &format!("FormatEvaluate = {v}; Direction = Export;"),
            );
            assert!(!reasons_of(src.clone()).contains("formatevaluate"));
            assert!(!run_reasons_of(src).contains("formatevaluate"), "{v}");
        }
        let src = SRC.replace("Direction = Export;", "FormatEvaluate = Other; Direction = Export;");
        assert!(run_reasons_of(src).contains("formatevaluate = other"));
    }

    #[test]
    fn a_table_outside_the_workspace_is_a_reason_even_with_its_variable_in_place() {
        let why = reasons_of(SRC.replace("tableelement(P; Parent)", "tableelement(P; Nowhere)"));
        assert!(
            why.contains("table element P: table Nowhere is outside the workspace"),
            "{why}"
        );
    }

    #[test]
    fn a_link_field_that_is_not_field_of_something_is_not_understood() {
        let why = reasons_of(SRC.replace("LinkFields = ParentNo = FIELD(No);", "LinkFields = ParentNo = No;"));
        assert!(
            why.contains("LinkFields entry `ParentNo = No` is not understood"),
            "{why}"
        );
        // Only a FIELD( prefix makes the right-hand side a field reference; a name that merely
        // ends in a parenthesis and has a real field after six characters is not one.
        let why = reasons_of(SRC.replace(
            "LinkFields = ParentNo = FIELD(No);",
            "LinkFields = ParentNo = ABCDEFNo);",
        ));
        assert!(why.contains("is not understood"), "{why}");
        // The same for a FIELD( that is never closed: its sixth character on is not a field name.
        let why = reasons_of(SRC.replace(
            "LinkFields = ParentNo = FIELD(No);",
            "LinkFields = ParentNo = FIELD(NoX;",
        ));
        assert!(why.contains("is not understood"), "{why}");
    }
}
