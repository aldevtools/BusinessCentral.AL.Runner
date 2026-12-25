//! Typed IR (ADR-011): every name resolved, every node typed, conversions
//! explicit. Plain data, serde-serialisable, no syntax nodes.
//!
//! The typed IR (ADR-011): Program, Object, Routine, Stmt, Expr. Plain serde data, no syntax nodes.
//! Entry points: `Program`, `Object`, `Routine`, `Stmt`, `Expr`, `SrcPos`, `NO_POS`.

pub use al_builtins::builtin_id::BuiltinId;
use al_builtins::value::RtType;
use serde::{Deserialize, Serialize};

mod body;
mod facts;
mod head;
mod objects;
mod objkind;
mod positions;
pub mod report_layouts;
pub mod sym;
pub mod types;
pub mod walk;
pub use body::{Body, BodyFixup};
pub use facts::{FieldClass, FieldFacts, ObjectFacts, PageType, TableType};
pub use head::{EventRoutine, ObjectHead, ObjectInfo, is_event_attribute};
pub use objects::{ObjectSource, Objects};
pub use objkind::{ObjKind, UnknownKind};
pub use positions::{PositionSource, Positions};

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize, Default)]
pub struct Program {
    pub objects: Objects,
    /// The apps the objects belong to, in the order the compiler was given them (`Object::app`
    /// indexes this). Publisher and version come from the runner, which reads the manifests.
    #[serde(default)]
    pub apps: Vec<AppInfo>,
    /// Every `type(..; Alias)` of every `dotnet { }` block in the workspace (ADR-014). A
    /// `DotNet` variable's `RtType::DotNet(i)` and `Expr::DotNet::ty` index this list.
    #[serde(default)]
    pub dotnet_types: Vec<DotNetDecl>,
    /// The source files the positions refer to (`SrcPos::file` indexes this).
    #[serde(default)]
    pub sources: Vec<SourceFile>,
    /// Source positions of statements and routine declarations. A [`Stmt::Pos`] marker and
    /// [`Routine::pos`] hold an index into this table (`docs/architecture.md`, "Source positions").
    #[serde(default)]
    pub positions: Positions,
    /// Event subscribers of dependency objects that were not compiled (ADR-013 decision 6), for
    /// events the runtime can raise. BC would run them; this program has no code for them, so
    /// raising such an event is refused instead of running without them.
    #[serde(default)]
    pub uncompiled_subscribers: Vec<UncompiledSubscriber>,
    /// `--tdd` (ADR-051): the signature of every stub the program holds (`Expr::TddStub::stub`), sorted, each once.
    /// Empty without `--tdd`.
    #[serde(default)]
    pub tdd_stubs: Vec<String>,
    /// The unprobed assumptions that whether the program compiles at all rests on; the runner marks them for every test
    /// it runs of this program.
    #[serde(default)]
    pub assumes: Vec<al_builtins::assumptions::Assumption>,
    /// The tables (index into `objects`, ascending) whose every use rests on an unprobed assumption: a test that uses one
    /// carries the id (al-vm `tables.rs`), a test that does not carries nothing. A table can stand here with two ids. Filled
    /// by al-sema `lower/assemble.rs`, `assumed_objects`. Empty for nearly every program.
    #[serde(default)]
    pub assumed_objects: Vec<(u32, al_builtins::assumptions::Assumption)>,
    /// The apps (index into `apps`, ascending) an answer of whose compile rested on a dependency only a floor implies (al-sema
    /// `Workspace::apps_using_implied_dependencies`, assumption `application-floor-implies-dependencies`, set by al-testrun
    /// `apply_manifests`): a test that reaches an object of one, or an object one extends, carries the id (al-vm
    /// `app_graph.rs`).
    #[serde(default)]
    pub implied_compile_apps: Vec<u32>,
    /// Every table (index into `objects`, ascending) with two or more table extensions, with them (index into `objects`) in the order BC
    /// compiles their files where a cell measures the shape, the order RecordRef.FieldIndex lists their fields in;
    /// `None` where no cell does, so main's order (al-sema `lower/ext_order.rs`, `table_extension_order`).
    #[serde(default)]
    pub table_extension_order: Vec<(u32, Option<Vec<u32>>)>,
    /// The enums (index into `objects`, ascending) whose `enum_values` do not stand in the order BC lists them in, each with its ordinals
    /// in BC's order (al-sema `lower/ext_order.rs`, `enum_value_order`). A reader that shows the list asks al-vm `enum_list_order.rs`.
    #[serde(default)]
    pub enum_value_order: Vec<(u32, Vec<i32>)>,
}

/// An event subscriber that is declared but not compiled (see [`Program::uncompiled_subscribers`]).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct UncompiledSubscriber {
    /// The object whose event it subscribes to, as an index into `Program::objects`. `None` for the
    /// platform's own codeunits, which no app need declare; `platform` names which.
    pub publisher: Option<u32>,
    pub platform: PlatformPublisher,
    /// Lower-case event name.
    pub event: String,
    /// The `ElementName` argument; empty for an event without elements.
    pub element: String,
    /// Where the subscriber is declared: `Object "Name"`, for the refusal text.
    pub subscriber: String,
}

/// The platform codeunits whose events the runtime raises and no app has to declare.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum PlatformPublisher {
    /// The subscriber names an object of the program (`UncompiledSubscriber::publisher`).
    None,
    /// `Global Triggers` (2000000002): database events around record writes.
    GlobalTriggers,
    /// `Caption Class` (42): `OnResolveCaptionClass`.
    CaptionClass,
    /// `Reporting Triggers`: `CustomDocumentMergerEx`, raised when a report renders with a custom layout.
    ReportingTriggers,
    /// `Filter Helper Triggers`: `MakeDateFilter`, raised when a Date filter text has a piece that does not read.
    FilterHelperTriggers,
    /// `UI Helper Triggers`: `CaptionClassTranslate`, raised for a caption class translation.
    UiHelperTriggers,
}

/// The events of the `Caption Class` codeunit (42) the runtime raises for a caption class translation: `OnResolveCaptionClass`
/// for an area no built-in resolver claims, then `OnAfterCaptionClassResolve` with the caption the translation gave
/// (corpus:"LT Y71 Caption Class Events"/CaptionClassTranslate_Statement_AfterLanguageChange).
pub const RAISED_CAPTION_CLASS_EVENTS: [&str; 2] = ["OnResolveCaptionClass", "OnAfterCaptionClassResolve"];

/// Whether `event` (any case) is one of [`RAISED_CAPTION_CLASS_EVENTS`].
/// An argument handed to a procedure called on the current instance (`same_instance`), of the object that calls it
/// (`same_object`), declared `local` (`callee_local`) and without attributes (so no TryFunction and no publisher). The
/// lowering (`TextConstantSite::ArgumentOfSameObjectProcedure`) and the VM compiler (the measured place of a
/// `FieldRef.Value()` argument, FvcTemporalIntoNumberPlaces.al `argument`) both ask this.
pub fn is_same_object_procedure_argument(
    same_object: bool,
    same_instance: bool,
    callee_local: bool,
    callee_has_attributes: bool,
) -> bool {
    same_object && same_instance && callee_local && !callee_has_attributes
}

pub fn is_raised_caption_class_event(event: &str) -> bool {
    RAISED_CAPTION_CLASS_EVENTS
        .iter()
        .any(|e| e.eq_ignore_ascii_case(event))
}

/// The events of `Reporting Triggers` the runtime raises: `CustomDocumentMergerEx` for a custom layout, and
/// `SubstituteReport` and `OnDocumentReady` around an Xml `SaveAs` (corpus:"LT V Platform Event Tests"/SaveAs_Xml_RaisedEvents), and
/// `SetupPrinters` for the static `Report.RunRequestPage` (corpus:"LT V Platform Event Tests"/RunRequestPage_RaisedEvents).
pub const RAISED_REPORTING_EVENTS: [&str; 4] = [
    "CustomDocumentMergerEx",
    "SubstituteReport",
    "OnDocumentReady",
    "SetupPrinters",
];

/// The events of `Reporting Triggers` the runtime raises to Base Application's [`REPORT_MANAGEMENT`] subscribers only, so that
/// Microsoft's layout selection runs as AL (ADR-040 amendment 2026-11-13, part 1, point 3; al-vm `report_save::fact_selection`).
pub const REPORT_MANAGEMENT_LAYOUT_EVENTS: [&str; 2] = ["SelectReportLayoutCode", "SelectedBuiltinLayoutType"];

/// The publishers of the login events an app under test can subscribe to: (codeunit id, name, event in lower case), in
/// the order a company opens: "System Initialization".`OnAfterInitialization` first (its Company Triggers subscriber runs
/// before the app's `OnCompanyOpen`: corpus:"LT IS9 Install Session Tests"/TestSession_Control_CallsAndUserLogin, the
/// expected calls), then "Guided Experience".`OnRegisterAssistedSetup` before "System Initialization".
/// `OnAfterLogin` (corpus:"LGN Login Checklist Tests"/LoginChecklist_FirstTest_WhatTheSessionSaw, the expected entries).
/// `OnRegisterManualSetup` and `OnRegisterGuidedExperienceItem` follow the first in Microsoft's
/// `Checklist.InitializeGuidedExperienceItems`; the pin covers only the first (al-testrun `login::RAISE_ONLY`).
pub const LOGIN_EVENTS: &[(u32, &str, &str)] = &[
    (150, "System Initialization", "onafterinitialization"),
    (1990, "Guided Experience", "onregisterassistedsetup"),
    (1990, "Guided Experience", "onregistermanualsetup"),
    (1990, "Guided Experience", "onregisterguidedexperienceitem"),
    (150, "System Initialization", "onafterlogin"),
];

/// Whether `EventSubscriber` attribute text `text` names one of the [`LOGIN_EVENTS`]: its codeunit as `Codeunit::"Name"` or as
/// the bare id (`Codeunit::<id>` does not compile, corpus PR 1466 must-not-compile 3216), and its event.
pub fn names_login_event(text: &str) -> bool {
    let t = text.to_lowercase();
    let args: Vec<&str> = t.split(',').map(str::trim).collect();
    LOGIN_EVENTS.iter().any(|&(id, name, event)| {
        let publisher = args.get(1).copied().unwrap_or("");
        (publisher.ends_with(&format!("\"{}\"", name.to_lowercase())) || publisher == id.to_string())
            && t.contains(event)
    })
}

/// Base Application's app id.
pub const BASE_APPLICATION_APP_ID: &str = "437dbf0e-84ff-417a-965d-ed2bb9650972";

/// Base Application's codeunit ReportManagement: its id and name.
pub const REPORT_MANAGEMENT: (u32, &str) = (44, "ReportManagement");

/// Whether a codeunit with `id` and `name` of the app with `app_id` is Base Application's [`REPORT_MANAGEMENT`].
pub fn is_report_management(id: Option<u32>, name: &str, app_id: &str) -> bool {
    id == Some(REPORT_MANAGEMENT.0)
        && name.eq_ignore_ascii_case(REPORT_MANAGEMENT.1)
        && app_id.eq_ignore_ascii_case(BASE_APPLICATION_APP_ID)
}

/// The events of `Filter Helper Triggers` the runtime raises (MakeDateFilter, MakeIntFilter and MakeTimeFilter:
/// corpus:"LT W Pt Observe") or refuses to raise (MakeDateTimeFilter).
pub const RAISED_FILTER_EVENTS: [&str; 4] = [
    "MakeDateFilter",
    "MakeIntFilter",
    "MakeTimeFilter",
    "MakeDateTimeFilter",
];

/// The platform codeunits whose events the runtime raises without the codeunit object: id and name as the platform's System.app
/// declares them (the System symbols of BC 27.5, 28.5 and 29.0).
pub const FILTER_HELPER_CODEUNIT: (u32, &str) = (2_000_000_007, "Filter Helper Triggers");
pub const UI_HELPER_CODEUNIT: (u32, &str) = (2_000_000_004, "UI Helper Triggers");
pub const REPORTING_CODEUNIT: (u32, &str) = (2_000_000_005, "Reporting Triggers");

/// The event of `UI Helper Triggers` the runtime raises: `CaptionClassTranslate`, from the `CaptionClassTranslate` statement
/// (corpus:"LT P114 Global Events"/P114_CaptionClassTranslateCall).
pub const CAPTION_CLASS_TRANSLATE: &str = "CaptionClassTranslate";

/// The System Application's app id.
pub const SYSTEM_APPLICATION_APP_ID: &str = "63ca2fa4-4f03-4f2b-a480-172fef340d3f";

/// The System Application codeunit whose `CaptionClassTranslate` subscriber raises `Caption Class`'s events, which the runtime
/// raises itself (al-vm `caption_class_translate_unrefused`): it is not listed as an uncompiled subscriber and not run.
pub const CAPTION_CLASS_IMPL: &str = "Caption Class Impl.";

/// The System Application codeunit whose `Filter Helper Triggers` subscribers the runtime does not run (al-vm `filterevents`).
pub const FILTER_TOKENS_IMPL: &str = "Filter Tokens Impl.";

/// Whether codeunit `name` of the app with `app_id` is the System Application's codeunit `stand_in` ([`CAPTION_CLASS_IMPL`],
/// [`FILTER_TOKENS_IMPL`]): the name and the app id both.
pub fn is_system_application_codeunit(stand_in: &str, name: &str, app_id: &str) -> bool {
    name.eq_ignore_ascii_case(stand_in) && app_id.eq_ignore_ascii_case(SYSTEM_APPLICATION_APP_ID)
}

/// The events of a page the test client raises (`al-vm/src/pages.rs`). A subscriber to any other
/// event of a page is refused when the page opens.
pub const RAISED_PAGE_EVENTS: [&str; 10] = [
    "onopenpageevent",
    // After the page's OnAfterGetRecord and the extensions' (corpus:"LT CL Event Leads"/PageTriggers_ExtensionsAndSubscribers_Order); only on a page that declares the
    // trigger (`check_page_events` refuses the others).
    "onaftergetrecordevent",
    "onqueryclosepageevent",
    "onclosepageevent",
    "onaftergetcurrrecordevent",
    "onnewrecordevent",
    "oninsertrecordevent",
    "onmodifyrecordevent",
    // Around the OnAction trigger of an action a TestPage invokes (corpus:"LT P114 Page Events").
    "onbeforeactionevent",
    "onafteractionevent",
];

/// A source file of the program: the app it belongs to and its path inside the app.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct SourceFile {
    /// Index into `Program::apps`.
    pub app: u32,
    pub path: String,
    /// The text of the file, line by line, for an app whose manifest has
    /// `resourceExposurePolicy.includeSourceInSymbolFile` (the Code Coverage table shows it); else empty.
    #[serde(default)]
    pub lines: Vec<String>,
}

/// "No position": a routine the compiler made up (a page expression), which has no source.
pub const NO_POS: u32 = u32::MAX;

/// Where a statement or a routine declaration sits in the source. Lines and columns count from 1.
/// The column is a byte column. Page files that declare computed properties are numbered as
/// the author wrote them, not as the compiler's expanded text.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
pub struct SrcPos {
    /// Index into `Program::sources`.
    pub file: u32,
    pub line: u32,
    pub col: u32,
    /// The line the statement ends on (equal to `line` for a one-line statement).
    pub end_line: u32,
    /// The object (index into `Program::objects`) and routine (index into `Object::routines`)
    /// the position is in, so a position alone names the code it belongs to.
    pub object: u32,
    pub routine: u32,
}

impl Program {
    /// The position `id` names; `None` for [`NO_POS`] or an id outside the table.
    pub fn pos(&self, id: u32) -> Option<&SrcPos> {
        self.positions.get(id as usize)
    }
}

/// The logo an app's manifest declares (Published Application's Logo column).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub enum AppLogo {
    /// The manifest declares none (a blank one is none).
    None,
    /// The content of the file the manifest names, as the package or folder holds it.
    File(Vec<u8>),
}

/// The `WebServices.xml` an app ships (at the root of its folder or package): the web services BC publishes when it installs
/// the app. Read by the runner (`al_deps::load::web_services_xml`); read by the runtime only for `GetUrl(ClientType::Current)`
/// under `--no-client` (al-vm `geturl/no_client.rs`).
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub enum WebServicesXml {
    /// The app ships none.
    #[default]
    None,
    /// The rows of the file, in file order.
    Rows(Vec<WebServicesXmlRow>),
    /// The app ships one that the runner cannot read: why.
    Unread(String),
}

/// One row of a `WebServices.xml`: the element texts as the file has them.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct WebServicesXmlRow {
    /// A `TenantWebService` element (else a `WebService` element).
    pub tenant: bool,
    pub object_type: String,
    pub object_id: String,
    pub service_name: String,
    pub published: String,
}

/// Reads a file of an app's package or folder when the run asks for it: the layout files of a Microsoft app are too many
/// and too large to hold in the program (Base Application: 460 files, 80 MB). The front end that loaded the app supplies it
/// (core crates do no OS access, ADR-006).
pub trait LayoutSource: Send + Sync {
    /// The bytes of `path` (relative to the app, `/` separators); `None` when the app holds no such file.
    fn file(&self, path: &str) -> Option<Vec<u8>>;
}

/// A [`LayoutSource`] as an app carries it: never serialized, never compared.
#[derive(Clone)]
pub struct LayoutSourceRef(pub std::sync::Arc<dyn LayoutSource>);

impl std::fmt::Debug for LayoutSourceRef {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("LayoutSourceRef")
    }
}

impl PartialEq for LayoutSourceRef {
    fn eq(&self, _: &Self) -> bool {
        true
    }
}

/// An app's manifest as `ModuleInfo.Dependencies` reads it: the dependencies it declares and its floors, before a runner
/// adds the dependencies a floor implies.
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct ListedDependencies {
    /// The ids of the declared dependencies, in manifest order.
    pub declared: Vec<String>,
    /// The manifest sets `platform`.
    pub platform: bool,
    /// The manifest sets `application`.
    pub application: bool,
}

/// What `NavApp.GetCurrentModuleInfo` reports about an app.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize, Default)]
pub struct AppInfo {
    pub id: String,
    pub name: String,
    pub publisher: String,
    /// `1.0.0.0`.
    pub version: String,
    /// Ids of the apps it depends on.
    pub dependencies: Vec<String>,
    /// The ids of `dependencies` a corpus run added for the app's floors (al-testrun `Dependencies::add_implied_to_folders`,
    /// assumption `application-floor-implies-dependencies`); the runtime's `app_graph.rs` reads them. Set by the front end
    /// on every run (`apply_manifests`); not part of the cache.
    #[serde(skip)]
    pub implied_dependencies: Vec<String>,
    /// The app's place in the list of the run that installs the apps in list order (ADR-082 decision 1), when the
    /// program's order is not that list: a pass that keeps or grows the compile of another pass has the kept apps first
    /// (ADR-063), and installs them in the order the same pass compiled from source does (al-testrun
    /// `install::InstallView`, al-runner issue 11002). Every app 0 where the program's order is the list. Set by the
    /// front end on every run (`apply_manifests`); not part of the cache.
    #[serde(skip)]
    pub list_position: usize,
    /// What the app's manifest says that `ModuleInfo.Dependencies` lists (al-vm `module_dependencies.rs`); `None` when no
    /// manifest was read. Set by the front end on every run (`apply_manifests`); not part of the cache.
    #[serde(skip)]
    pub listed_dependencies: Option<ListedDependencies>,
    /// The packaged resources (`resourceFolders` of the manifest): name relative to its folder, content.
    #[serde(default)]
    pub resources: Vec<(String, Vec<u8>)>,
    /// A dependency app, compiled from its package (ADR-013): its pages are precompiled ones as
    /// far as BC's behaviour goes. The app under test is not.
    #[serde(default)]
    pub dependency: bool,
    /// The manifest says `resourceExposurePolicy.includeSourceInSymbolFile = true`: the app's source
    /// lines are known (`SourceFile::lines`).
    #[serde(default)]
    pub include_source: bool,
    /// The manifest's `target` (`Cloud` when the manifest leaves it out, the compiler's default); `None` when no
    /// manifest was read.
    #[serde(default)]
    pub target: Option<String>,
    /// The app's logo as its manifest declares it (`logo` of app.json, `Logo` of a package's NavxManifest.xml); `None`
    /// when no manifest was read or the declared file could not be read.
    #[serde(default)]
    pub logo: Option<AppLogo>,
    /// The description the manifest declares (`description` of app.json, `Description` of a package's NavxManifest.xml);
    /// `None` when no manifest was read.
    #[serde(default)]
    pub description: Option<String>,
    /// The files the app's reports name with `LayoutFile`: path relative to the app (`/` separators), content.
    #[serde(default)]
    pub layout_files: Vec<(String, Vec<u8>)>,
    /// Reads a layout file of the app's package on demand, for an app whose layout files are not held in `layout_files`
    /// (a dependency app read from a package). Set by the front end after the program is built; not part of the cache.
    #[serde(skip)]
    pub layout_source: Option<LayoutSourceRef>,
    /// The app ships a translation file (`Translations/*.xlf`, not the generated `*.g.xlf`): in a language other than
    /// 1033 BC translates its labels and captions, which the runtime refuses to read (ADR-053 step 1). Set by the runner.
    #[serde(default)]
    pub translations: bool,
    /// The app ships package data (a `*.navxdata` file, such as `Tab<id>.navxdata`) that `NavApp.LoadPackageData` loads into
    /// its tables. The runtime refuses a load while this is set: the file format is not pinned. Set by the runner.
    #[serde(default)]
    pub package_data: bool,
    /// The package data files of an app folder (`*.navxdata`, not those of a nested app): path relative to the app, content.
    /// Empty for a package, whose files are not read: a load stays refused when `package_data` is set (the place of the
    /// files in a package is not measured).
    #[serde(default)]
    pub package_data_files: Vec<(String, Vec<u8>)>,
    /// The app's translation files as read from an app folder (ADR-053 step 2), applied in a language other than 1033. Empty
    /// for an app whose files are read on demand (`translation_source`).
    #[serde(default)]
    pub translation_files: Vec<TranslationFile>,
    /// Reads the translation files of the app's package or dependency folder on demand, for an app whose files are not held in
    /// `translation_files`. Set by the front end; not part of the cache. Neither: a translated read stays refused when
    /// `translations` is set.
    #[serde(skip)]
    pub translation_source: Option<TranslationSourceRef>,
    /// The app's `WebServices.xml`. Set by the front end on every run (`apply_manifests`); not part of the cache.
    #[serde(skip)]
    pub web_services: WebServicesXml,
}

/// Whether a manifest's publisher `publisher` counts as Microsoft's: `Microsoft` (any case), or no publisher given (then an
/// app keeps the rules that need no partner fact). The one copy of the rule (al-testrun `install_orders.rs`, al-vm
/// `setup_ask_cells.rs`).
pub fn is_microsoft_publisher(publisher: &str) -> bool {
    let p = publisher.trim();
    p.is_empty() || p.eq_ignore_ascii_case("Microsoft")
}

impl AppInfo {
    /// The app's translation files, without their units for a package (`translation_source`): name, target language, and why
    /// the file's header could not be read. The one place that says where an app's translation files come from.
    pub fn translation_heads(&self) -> &[TranslationFile] {
        match &self.translation_source {
            Some(source) => source.0.files(),
            None => &self.translation_files,
        }
    }

    /// File `index` of [`Self::translation_heads`] with its units, read on the first ask for a package; its `error` says why it
    /// could not be read.
    pub fn translation_file(&self, index: usize) -> &TranslationFile {
        match &self.translation_source {
            Some(source) => source.0.file(index),
            None => &self.translation_files[index],
        }
    }
}

/// Reads the translation files of an app's package or folder when a translated read needs them (ADR-053 step 2): the BE
/// Base Application's nl-BE file is 80 MB with 130 000 units, so a run reads a file only on its first translated read, and a
/// run in 1033 reads none. The front end that loaded the app supplies it (core crates do no OS access, ADR-006).
pub trait TranslationSource: Send + Sync {
    /// The translation files (`Translations/*.xlf`, not `*.g.xlf`), sorted by name, without units: name, the target language
    /// of the file's header, and why the header could not be read.
    fn files(&self) -> &[TranslationFile];
    /// File `index` of [`Self::files`] with its units; `error` set when it could not be read.
    fn file(&self, index: usize) -> &TranslationFile;
    /// What the files hold, for a source whose content no other key holds (an app folder: the compile cache keys a folder
    /// by its AL files only). `None`: the key of what the source was read from already holds it (a package).
    fn identity(&self) -> Option<[u8; 32]> {
        None
    }
}

/// A [`TranslationSource`] as an app carries it: never serialized, never compared.
#[derive(Clone)]
pub struct TranslationSourceRef(pub std::sync::Arc<dyn TranslationSource>);

impl std::fmt::Debug for TranslationSourceRef {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str("TranslationSourceRef")
    }
}

impl PartialEq for TranslationSourceRef {
    fn eq(&self, _: &Self) -> bool {
        true
    }
}

/// The `state` attribute of a unit's `<target>` (XLIFF 1.2), as far as a lookup tells states apart.
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub enum UnitState {
    /// No `state` attribute.
    #[default]
    Absent,
    /// `state="translated"`, as every unit of Microsoft's files.
    Translated,
    /// Any other state (`needs-translation`, `final`, ...), as written.
    Other(String),
}

/// One translation file of an app (`Translations/<name>.xlf`), ADR-053 step 2.
#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct TranslationFile {
    /// Path relative to the app.
    pub name: String,
    /// Its `target-language` (`nl-BE`).
    pub target_language: String,
    /// `(XLIFF unit id, target)` of the units that give a text, sorted by id.
    pub units: Vec<(String, String)>,
    /// Why the file could not be read; its language then refuses every translated read.
    pub error: Option<String>,
    /// The `state` of each unit of `units`, in the same order; empty when no unit has one.
    #[serde(default)]
    pub states: Vec<UnitState>,
    /// The [`xliff_hash`] of the `<source>` of each unit of `units`, in the same order; `None` for a unit without one.
    #[serde(default)]
    pub sources: Vec<Option<i64>>,
    /// The `original` of its `<file>`: the name of the app it was written for. Empty without one, and in a file read only up
    /// to its language.
    #[serde(default)]
    pub original: String,
}

impl TranslationFile {
    /// The target of unit `id`, when the file gives one.
    pub fn target(&self, id: &str) -> Option<&str> {
        self.unit(id).map(|(t, _)| t)
    }

    /// The target and the state of unit `id`, when the file gives a text for it.
    pub fn unit(&self, id: &str) -> Option<(&str, &UnitState)> {
        static ABSENT: UnitState = UnitState::Absent;
        let i = self.unit_index(id)?;
        Some((self.units[i].1.as_str(), self.states.get(i).unwrap_or(&ABSENT)))
    }

    /// Whether unit `id` was written for the declared text `declared`: its `<source>` is that text.
    pub fn has_source(&self, id: &str, declared: &str) -> bool {
        let source = self.unit_index(id).and_then(|i| *self.sources.get(i)?);
        source == Some(xliff_hash(declared))
    }

    /// The position of unit `id` in `units`.
    fn unit_index(&self, id: &str) -> Option<usize> {
        self.units.binary_search_by(|(k, _)| k.as_str().cmp(id)).ok()
    }
}

/// The number the AL compiler writes for a name in the id of an XLIFF unit (`Codeunit 414859830 - NamedType 868134460`):
/// 32-bit FNV-1a over the name's UTF-16LE bytes, read as a signed number, plus 2147483647. Checked on the ids of al-runner
/// issue 5772 (`HelloLbl` 868134460, `ALR Labels` 414859830, `Rel` 2943620325, `Caption` 2879900210) and on about 2 800
/// units of Microsoft's generated `.g.xlf` files (BC 29, E-Document Core and others, checked locally).
pub fn xliff_hash(name: &str) -> i64 {
    let mut h: u32 = 0x811C_9DC5;
    for unit in name.encode_utf16() {
        for b in unit.to_le_bytes() {
            h ^= u32::from(b);
            h = h.wrapping_mul(0x0100_0193);
        }
    }
    i64::from(h as i32) + 2_147_483_647
}

/// `<kind> <hash of name>`, one part of an XLIFF unit id.
pub fn xliff_part(kind: &str, name: &str) -> String {
    format!("{kind} {}", xliff_hash(name))
}

/// The word the XLIFF id of a text of an object of kind `kind` starts with; `None` for a kind not mapped (its texts keep
/// the step 1 refusal).
pub fn xliff_object_kind(kind: ObjKind) -> Option<&'static str> {
    Some(match kind {
        ObjKind::Table => "Table",
        ObjKind::TableExtension => "TableExtension",
        ObjKind::Page => "Page",
        ObjKind::PageExtension => "PageExtension",
        ObjKind::Codeunit => "Codeunit",
        ObjKind::Report => "Report",
        ObjKind::ReportExtension => "ReportExtension",
        ObjKind::XmlPort => "XmlPort",
        ObjKind::Query => "Query",
        ObjKind::Enum => "Enum",
        ObjKind::EnumExtension => "EnumExtension",
        _ => return None,
    })
}

/// A `.NET` type declared by a `dotnet { }` block.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct DotNetDecl {
    pub alias: String,
    pub assembly: String,
    pub version: Option<String>,
    pub culture: Option<String>,
    pub public_key_token: Option<String>,
    /// The CLR type name as declared.
    pub type_name: String,
}

/// What an `Expr::DotNet` does to its receiver (ADR-014).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub enum DotNetOp {
    /// `Alias.Alias(args)`: construct an instance of the declared type.
    Construct,
    /// `X.Member(args)`.
    Call(String),
    /// `X.Member` without parentheses: a property or field read.
    Get(String),
    /// `X.Member := value`; the value is the only argument.
    Set(String),
    /// The null a `var` parameter gets in place of a `[RunOnClient]` variable (`al_builtins::dotnet_sigs::RUN_ON_CLIENT_NULL`);
    /// no receiver, no argument.
    ClientNull,
    /// `Target := receiver` where the target may be a `[RunOnClient]` variable. With no argument the target is one; with one
    /// argument (the target, by place) it is one when it holds the client null. Then the assignment raises or is refused;
    /// otherwise the result is the receiver, which the lowering stores.
    ClientAssign,
    /// `Target := receiver` where `Target` is a by-value `MockGraphQuery` parameter, which goes by reference
    /// (al-sema lower/dotnet.rs `is_mock_graph_query`). One argument, the target by place. The result is always the receiver;
    /// an assignment outside the pinned shape marks its assumption (al-vm dotnet/mock_param.rs `mock_param_assign`).
    MockParamAssign,
    /// `X.Member(args)` on a `[RunOnClient]` variable, for a member no corpus test pins (the argument of the op is the
    /// reason text). The call runs on the client, which a test session does not have: it is refused when it runs. The
    /// receiver is the client null (`ClientNull`). It touches nothing on the service tier except through its arguments.
    ClientCall(String),
}

impl Object {
    /// Keeps the body of every routine compact until it is read ([`Body::compact`]).
    pub fn compact_bodies(&mut self) {
        for r in &mut self.routines {
            r.body.compact();
        }
    }

    /// A compiled object of this kind (a shell of the same kind is not).
    pub fn is_kind(&self, kind: ObjKind) -> bool {
        self.kind == kind && !self.uncompiled
    }

    /// The kind as the text the compiler used to write: `codeunit`, or `uncompiled codeunit` for a shell.
    pub fn kind_text(&self) -> String {
        if self.uncompiled {
            format!("uncompiled {}", self.kind)
        } else {
            self.kind.to_string()
        }
    }

    /// A shell (an object of a dependency app that was not compiled) of this kind.
    pub fn is_shell_of(&self, kind: ObjKind) -> bool {
        self.kind == kind && self.uncompiled
    }
}

/// The name of an object property the lowering adds to a table whose caption is not pinned (a tableextension sets one over
/// another): its value is the reason a read of the table's caption is refused.
pub const CAPTION_REFUSED: &str = "$CaptionRefused";

/// The name of an object property the lowering adds beside [`CAPTION_REFUSED`] when one tableextension sets a `Caption` over
/// the table's own: its value is that extension's caption, the caption the runtime's texts and caption reads give (al-runner issues 5955 and 6378).
pub const EXT_CAPTION_OVER_OWN: &str = "$ExtCaptionOverOwn";

/// The name of an object property the lowering adds to a `profileextension` (an object of kind `Other`): the name of the
/// profile it extends. The All Profile rows read the extension's `Enabled` through it.
pub const EXTENDS_PROFILE: &str = "$ExtendsProfile";

/// The name of an object property the lowering adds to a codeunit that lists an interface after `implements` (value
/// `Yes`), resolved or not: an Interface, List or Dictionary of an interface can hold an instance of it.
pub const IMPLEMENTS_INTERFACE: &str = "$ImplementsInterface";

/// The name of an object property the lowering adds to a test codeunit with ITestHandler callbacks (BC 29): its handler
/// codeunits in call order, `D<id>` for a DefaultTestHandler handler and `O<id>` for one its TestHandlers names, separated
/// by commas (al-sema `lower/test_handlers.rs`).
pub const TEST_HANDLER_CODEUNITS: &str = "$TestHandlerCodeunits";
/// The name of an object property the lowering adds to a test codeunit whose test handlers cannot be run: why.
pub const TEST_HANDLERS_REFUSED: &str = "$TestHandlersRefused";

#[derive(Debug, Clone, PartialEq, Default, Serialize, Deserialize)]
pub struct Object {
    pub kind: ObjKind,
    /// A shell: the object belongs to a dependency app that was not compiled (it keeps its number
    /// stable; nothing looks it up by kind and id as a runnable object).
    pub uncompiled: bool,
    pub id: Option<u32>,
    pub name: String,
    pub globals: Vec<Slot>,
    pub routines: Vec<Routine>,
    /// `Subtype = Test` and similar, as written.
    pub properties: Vec<(String, String)>,
    /// For enums: (declared value, name), extensions included.
    pub enum_values: Vec<(i32, String)>,
    /// For enums: the `Caption` of values that declare one, by ordinal.
    #[serde(default)]
    pub enum_captions: Vec<(i32, String)>,
    /// For enums: the `CaptionML` list of values that declare one (`ENU = 'a', DEU = 'b'`), by ordinal, as written.
    #[serde(default)]
    pub enum_captions_ml: Vec<(i32, String)>,
    /// For tables: fields (extensions and system fields included), keys as
    /// field positions (`keys[0]` primary), `DataPerCompany`.
    pub table: Option<Table>,
    /// Global slots of the implicit `Rec` / `xRec` (tables, table extensions).
    pub rec_slot: Option<usize>,
    pub xrec_slot: Option<usize>,
    /// For pages: the control tree and page triggers (ADR-012).
    pub page: Option<Page>,
    /// Index of the app that owns the object, in the order the apps were given to the compiler.
    /// Builtins scoped to a module (`IsolatedStorage`) key on it.
    #[serde(default)]
    pub app: u32,
    /// For queries: dataitems, columns and the query-level properties.
    #[serde(default)]
    pub query: Option<Query>,
    /// For xmlports: the schema. Triggers and procedures are ordinary routines of the object.
    #[serde(default)]
    pub xmlport: Option<XmlPort>,
    /// For reports: the data items and report-level triggers. The triggers and procedures are
    /// ordinary routines of the object.
    #[serde(default)]
    pub report: Option<Report>,
    /// For reportextensions that change what a run does: the triggers and data items they add.
    #[serde(default)]
    pub report_ext: Option<ReportExt>,
    /// The namespace the object is declared in.
    #[serde(default)]
    pub namespace: Option<String>,
    /// For an extension object: the id of the object it extends, when that object is in the
    /// workspace (the metadata tables report it).
    #[serde(default)]
    pub extends_id: Option<u32>,
    /// For a report: the layouts its `rendering` section declares.
    #[serde(default)]
    pub layouts: Vec<LayoutDecl>,
    /// For a table extension: its `modify` blocks, each as the field name and the names of the properties it sets, as written.
    #[serde(default)]
    pub modified_fields: Vec<(String, Vec<String>)>,
}

/// `layout(Name) { Type = Word; ... }` of a report.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct LayoutDecl {
    pub name: String,
    /// The properties as written (`Type`, `LayoutFile`, `ObsoleteState`, ...).
    pub properties: Vec<(String, String)>,
}

/// A report as the runtime sees it: processing only, with no layout.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Report {
    /// `ProcessingOnly = true`.
    pub processing_only: bool,
    /// `UseRequestPage` when the report declares it (it defaults to true).
    pub use_request_page: Option<bool>,
    /// The report declares a `requestpage` section.
    pub has_request_page: bool,
    /// `TransactionType`, lower-case, when the report declares it.
    pub transaction_type: Option<String>,
    /// Data items in source order; `parent` makes the tree. Top-level items have no parent.
    pub items: Vec<ReportItem>,
    /// `OnInitReport`, `OnPreReport` and `OnPostReport` as routine indices.
    pub on_init: Option<usize>,
    pub on_pre: Option<usize>,
    pub on_post: Option<usize>,
    /// `OnPreRendering(var RenderingPayload: JsonObject)` as a routine index.
    #[serde(default)]
    pub on_pre_rendering: Option<usize>,
    /// The reportextensions (object indices) that change what a run does, in the order they apply (al-sema
    /// `lower/ext_order.rs`). Empty: none does.
    #[serde(default)]
    pub extensions: Vec<usize>,
    /// The unprobed assumptions the report's run rests on (the order of `extensions` for several extensions in one of two
    /// independent apps); the VM marks them when the report runs or its layout parts are
    /// read.
    #[serde(default)]
    pub assumes: Vec<al_builtins::assumptions::Assumption>,
    /// `extensions` are of apps with no dependency path between any two of them, one extension per app, applied by app id
    /// (al-sema `lower/ext_order.rs`): the one order of extensions whose labels the corpus pins (al-vm `reports.rs`).
    #[serde(default)]
    pub independent_extension_apps: bool,
    /// A reportextension of the run names a data item that another of its extensions adds (ADR-075). Only a static
    /// `Report.SaveAs` to an XML stream runs such a report (al-vm `reports/dependency_items.rs`).
    #[serde(default)]
    pub dependency_items: bool,
    /// Global slot of the hidden flag `Report.UseRequestPage(x)` sets: 0 = not set, 1 = true, 2 = false.
    pub request_flag_slot: usize,
    /// Procedures of the report whose body names `Rec` or `xRec` of a request page that states `SourceTable`: one called
    /// while OnInitReport runs is refused (Rec read in OnInitReport itself raises `ReportRequestPageNotInitialized`,
    /// corpus:"LT Y Request Page Tests"/RS_RequestPageRec_ReadInOnInitReport_Raises; through a procedure it is not pinned).
    #[serde(default)]
    pub request_rec_routines: Vec<usize>,
    /// The request page is the one al-sema `lower/ext_request_page.rs` admits with triggers on the request pages of two
    /// run-changing reportextensions of independent apps: the VM runs it only for the measured call and close and refuses
    /// everything else on it (al-vm `pages/request_ok_only.rs`).
    #[serde(default)]
    pub request_page_ok_only: bool,
    /// The request page has triggers on the request pages of run-changing reportextensions that al-sema
    /// `lower/ext_request_triggers.rs` admits: the VM refuses it after a call that gave an extension state and on an error
    /// raised while it is open (al-vm `pages/request_ext_triggers.rs`).
    #[serde(default)]
    pub request_page_ext_triggers: bool,
    /// The tables (object indices) that the shared trace's `Add`, which those triggers call, writes when its `AlsoToTable` is true
    /// (al-sema `ext_request_triggers::shared_trace_add`); the VM refuses a write to them while the request page is open.
    #[serde(default)]
    pub request_page_trace_tables: Vec<u32>,
    /// The unprobed assumptions the triggers of that request page rest on (their order across extensions: al-sema
    /// `ext_request_triggers::order_assumption`); the VM marks them when the page opens.
    #[serde(default)]
    pub request_page_assumes: Vec<al_builtins::assumptions::Assumption>,
    /// The source is, member for member, `ProcessingOnly = true;`, a `dataset` of one `dataitem` with nothing in it, and
    /// `requestpage { layout { area(Content) { } } }`, and nothing else (al-sema `reports::bare_processing_report`): the report
    /// of the `--no-client` measurement (al-vm `clientless.rs`).
    #[serde(default)]
    pub bare_processing_only: bool,
    /// Why running the report would render output (it is not `ProcessingOnly`, or it declares a
    /// layout): the runtime renders nothing, so a run that gets that far is refused. Its request
    /// page still opens first.
    #[serde(default)]
    pub output: Vec<String>,
    /// Why the runtime cannot run this report yet, and why a variable of it is refused; empty = it can.
    pub unsupported: Vec<String>,
    /// Why the order of `extensions` is not pinned (al-sema `lower/ext_order.rs`). It refuses a run of the report, not a
    /// variable of it: declaring one runs no extension. [`Report::run_refusal`] reads both.
    #[serde(default)]
    pub extension_order: Option<String>,
    /// The `Caption` property when it is a plain text literal.
    #[serde(default)]
    pub caption: Option<String>,
    /// The `Caption` property states label attributes after its literal (`Locked`, `Comment`, `MaxLength`); the lowered
    /// property value holds the literal only.
    #[serde(default)]
    pub caption_attributes: bool,
    /// The `FormatRegion` property: the culture of a SaveAs Xml dataset and of `Format` while it is written.
    #[serde(default)]
    pub format_region: Option<String>,
    /// `ExcelLayoutMultipleDataSheets = true`.
    #[serde(default)]
    pub excel_multiple_data_sheets: bool,
    /// `MaximumDatasetSize`; 0 is no limit (al-vm `reports/dataset_limit.rs`).
    pub dataset_limit: Option<u32>,
    /// The report declares a global variable (a `var` section of its own).
    #[serde(default)]
    pub declares_globals: bool,
    /// The request page's `AboutTitle` and `AboutText` when they are plain text literals.
    #[serde(default)]
    pub about_title: Option<String>,
    #[serde(default)]
    pub about_text: Option<String>,
    /// The kind of the layout the report renders with by default.
    #[serde(default)]
    pub layout: ReportLayout,
    /// The `labels` section: (name, text) in declaration order. An empty text reads as the name.
    #[serde(default)]
    pub labels: Vec<(String, String)>,
    /// Why `Report.SaveAs(.., Xml, ..)` cannot write this report's dataset (a section or property
    /// whose effect on the dataset no test pins); empty = it can.
    #[serde(default)]
    pub dataset_unsupported: Vec<String>,
    /// `DefaultLayout` names a kind but the report declares no layout file (no `RDLCLayout`, `WordLayout` or
    /// `ExcelLayout` property, no `rendering` section): a rendered `Report.SaveAs` finds no valid layout.
    #[serde(default)]
    pub layout_file_missing: bool,
    /// The layouts of the `rendering` section, in declaration order.
    #[serde(default)]
    pub rendering_layouts: Vec<RenderingLayout>,
    /// `DefaultRenderingLayout`: the name of the layout the report renders with when none is named.
    #[serde(default)]
    pub default_rendering_layout: Option<String>,
    /// The type of the layout the report renders with by default, lower-case (`rdlc`, `word`, `excel`, `custom`): the
    /// `Type` of the `DefaultRenderingLayout`, else `DefaultLayout`, else `rdlc` when the only layout declared is an RDLC
    /// one. Empty when it cannot be told.
    #[serde(default)]
    pub default_layout_kind: String,
    /// The kinds the `RDLCLayout`, `WordLayout` and `ExcelLayout` properties declare (`rdlc`, `word`, `excel`), in that order.
    #[serde(default)]
    pub layout_properties: Vec<String>,
    /// The layouts the reportextensions of the run add: the `Type` of each layout of a `rendering` section, lower-case, and
    /// the section name of any other layout section. Empty: no extension adds a layout.
    #[serde(default)]
    pub extension_layouts: Vec<String>,
}

impl Report {
    /// Why a run of the report is refused: the first of `unsupported`, else `extension_order`. `None`: it can run.
    pub fn run_refusal(&self) -> Option<&String> {
        self.unsupported.first().or(self.extension_order.as_ref())
    }
}

/// One `layout(Name) { ... }` of a report's `rendering` section.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct RenderingLayout {
    pub name: String,
    /// The `Type` property, lower-case (`rdlc`, `word`, `excel`, `custom`); empty when it is not declared.
    pub kind: String,
    /// The `LayoutFile` as written, with the quotes taken off.
    pub file: String,
    /// `LayoutFile` relative to the app folder (`/` separators, `.` and `..` resolved).
    pub path: String,
    pub mime_type: String,
}

/// The layout a report renders with by default.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default, Serialize, Deserialize)]
pub enum ReportLayout {
    /// The report declares no layout.
    #[default]
    None,
    /// `DefaultLayout = RDLC`, or `DefaultRenderingLayout` naming a layout of `Type = RDLC`.
    Rdlc,
    /// Any other layout, or one the runtime cannot tell the kind of.
    Other,
}

/// A `column(Name; Source)` of a data item. The source is an expression of the item's record, or
/// of the report: `routine` evaluates it, as a routine of the object that declares the column.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct ReportColumn {
    pub name: String,
    pub routine: Option<usize>,
    /// Why the dataset cannot carry this column; set when it states a property no test pins.
    pub unsupported: Option<String>,
    /// The position of the table field the source names, when the source is just that field.
    #[serde(default)]
    pub field: Option<usize>,
    /// The position of the table field a source `Item.Field` names, where `Item` is the column's own data item. Only a Blob column
    /// reads it (a field the report did not calculate shows what the row stores); `field` stays None for such a source.
    #[serde(default)]
    pub item_field: Option<usize>,
    /// `IncludeCaption = true`: the dataset's Labels block carries `<Name>Caption`.
    #[serde(default)]
    pub include_caption: bool,
    /// The names of the properties the column states, lowercase, in source order.
    #[serde(default)]
    pub stated_properties: Vec<String>,
    /// The table (object index) and the field position whose Caption an `IncludeCaption` label shows: the field the source names,
    /// bare or written with the name of the own, the parent, a child or an earlier top-level data item
    /// (corpus:"LT P138 Col Caption Tests", QS_* tests). `None` for any other source.
    #[serde(default)]
    pub caption_table: Option<usize>,
    #[serde(default)]
    pub caption_field: Option<usize>,
    /// Why writing a value of this column is refused although its label is known: a field of a data item nested below the
    /// column's own, which BC reads after that item's first row (corpus:"LT P138 Col Caption Tests"/QS_Columns_DataItemNamedLikeTable).
    #[serde(default)]
    pub value_unsupported: Option<String>,
    /// The `DecimalPlaces` property as written (`1 : 1`); it decides the `decimalformatter`.
    #[serde(default)]
    pub decimal_places: Option<String>,
    /// The `OptionCaptionML` property as written (`ENU = '..', DEU = '..'`): an Option value shows the caption of the session
    /// language (corpus:"LT X Table Props Tests"/ReportColumn_OptionCaptionML_CaptionPerLanguage).
    #[serde(default)]
    pub option_caption_ml: Option<String>,
    /// The `AutoFormatType` and `AutoFormatExpression` properties of the column as written; with `decimal_places` they decide
    /// the `decimalformatter`.
    #[serde(default)]
    pub auto_format_type: Option<String>,
    #[serde(default)]
    pub auto_format_expression: Option<String>,
    /// The routine that evaluates `auto_format_expression` for each Decimal value of the column, when BC does.
    #[serde(default)]
    pub format_routine: Option<usize>,
    /// The syntax of the source expression. No runtime path reads it since every dataset Decimal shape is pinned
    /// (corpus:"RPT DecRound Source Tests"); kept until it is removed from the IR.
    #[serde(default)]
    pub source_syntax: SourceSyntax,
    /// The source is a call of a procedure of the report itself or of the object of a global Record or Codeunit variable, with an
    /// argument list or without (`Value(Row.Id)`, `Value()`, `Value`, `Setup.Title(Row.Id)`). Only the error wrap of
    /// `dataset_column` (al-vm `reports/column_source_error.rs`) reads it.
    #[serde(default)]
    pub source_calls_procedure: bool,
    /// The table (object index) and field position whose `DecimalPlaces` decide the `decimalformatter` when the column states
    /// none: the field the source names (bare, `Item.Field` of the own item, or `Global.Field` of a global Record variable).
    #[serde(default)]
    pub places_table: Option<usize>,
    #[serde(default)]
    pub places_field: Option<usize>,
    /// The rule of a column shape a probe measures beyond the rules above (al-sema `reports/column_source.rs`).
    #[serde(default)]
    pub measured_field: MeasuredField,
}

/// How a report column reads its field in a shape a probe measures where the general rules of [`ReportColumn`] do not give
/// BC's answer. Each variant is set by one gate in al-sema `reports/column_source.rs` and read by al-vm.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default, Serialize, Deserialize)]
pub enum MeasuredField {
    /// The general rules.
    #[default]
    None,
    /// The `decimalformatter` of the field's AutoFormatType 2, `#,##0.00###` (`field_unit_amount_measured`).
    UnitAmount,
    /// A field with AutoFormatType 1 beside DecimalPlaces: from BC 28 the `decimalformatter` of AutoFormatType 1, `#,##0.00`;
    /// before, that of DecimalPlaces (`amount_places_pinned`, `amount_places_measured`).
    AmountOverPlaces,
    /// A Decimal field of the direct parent data item (`places_table`, `places_field`): its DecimalPlaces, `#,##0.####` for
    /// AutoFormatType 1 (`parent_field_measured`).
    ParentField,
    /// An Option field written `Item.Field`: the OptionCaption, as a bare Option field shows (`option_caption_measured`).
    OptionCaption,
}

/// The syntax tree of a report column's source expression, as written: parentheses, operators, indexes and calls with an
/// argument list are `Other`. A name may still lower to a call (a procedure without parentheses); the lowered routine tells.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]
pub enum SourceSyntax {
    #[default]
    Other,
    /// One name: `D05`, `"Quantity Invoiced"`, `VarRounded`.
    Name,
    /// Two names joined by one dot: `Row.D05`, `RecLiteral.D05`.
    Member,
}

/// What a reportextension adds to a run of the report it extends.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct ReportExt {
    /// Object index of the extended report.
    pub base: usize,
    /// `OnPreReport` and `OnPostReport` of the extension, as routine indices.
    pub on_pre: Option<usize>,
    pub on_post: Option<usize>,
    /// `OnPreRendering` of the extension.
    #[serde(default)]
    pub on_pre_rendering: Option<usize>,
    /// (item, global slot of the extension that names that item's record).
    pub aliases: Vec<(ItemAnchor, usize)>,
    /// `modify(Item)` blocks.
    pub modifies: Vec<ReportExtModify>,
    /// Data items the extension adds with `addlast`.
    pub added: Vec<AddedItem>,
    /// Columns the extension adds to base items with `add(Item)`.
    #[serde(default)]
    pub adds: Vec<ReportExtAdd>,
    /// The `labels` section of the extension: (name, text) in declaration order.
    #[serde(default)]
    pub labels: Vec<(String, String)>,
}

/// The columns an `add(Item)` block of a reportextension gives a data item.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct ReportExtAdd {
    pub item: ItemAnchor,
    /// Routines of the extension.
    pub columns: Vec<ReportColumn>,
}

/// The triggers of a `modify(Item)` block of a reportextension.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct ReportExtModify {
    pub item: ItemAnchor,
    /// `RequestFilterFields` as written, from the block's property (corpus:"LT Y Report Ext Tests"/ReportExtension_ModifyRequestFilterFields_AddsTheFieldToTheDataItem).
    #[serde(default)]
    pub request_filter_fields: Option<String>,
    /// `OnBeforeAfterGetRecord` and `OnAfterAfterGetRecord` as routine indices.
    pub before: Option<usize>,
    pub after: Option<usize>,
    /// `OnBeforePreDataItem` and `OnAfterPreDataItem` around the base item's `OnPreDataItem`.
    #[serde(default)]
    pub before_pre: Option<usize>,
    #[serde(default)]
    pub after_pre: Option<usize>,
    /// `OnBeforePostDataItem` and `OnAfterPostDataItem` around the base item's `OnPostDataItem`.
    #[serde(default)]
    pub before_post: Option<usize>,
    #[serde(default)]
    pub after_post: Option<usize>,
}

/// A data item added by `addlast`: under a base item, or (`item.parent`) under another added item.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct AddedItem {
    /// `item.parent` indexes `ReportExt::added`.
    pub item: ReportItem,
    /// The base item it is added under (top-level added items).
    pub base_parent: Option<usize>,
    /// Parent introduced by a dependency's report extension.
    pub foreign_parent: Option<ForeignReportItem>,
    /// Where it sits among its siblings (`addlast` unless the extension says otherwise).
    #[serde(default)]
    pub place: AddedPlace,
}

/// A data item named by a report extension.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum ItemAnchor {
    /// Index into `Report::items`.
    Base(usize),
    /// Index into `ReportExt::added`.
    Added(usize),
    /// A data item introduced by an extension in a dependency app.
    Foreign(ForeignReportItem),
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct ForeignReportItem {
    pub extension: usize,
    pub item: usize,
    pub table: Option<usize>,
}

/// `addfirst`, `addlast`, `addbefore` and `addafter`
/// (corpus:"Probe Report Ext Placement").
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]
pub enum AddedPlace {
    #[default]
    Last,
    First,
    Before(ItemAnchor),
    After(ItemAnchor),
}

/// A `dataitem` of a report.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct ReportItem {
    pub name: String,
    pub parent: Option<usize>,
    /// Global slot of the item's record, and the object index of its table.
    pub slot: Option<usize>,
    pub table: Option<usize>,
    /// `DataItemTableView` as written (`sorting(..) where(..)`).
    pub view: Option<String>,
    /// `DataItemLink` pairs (own field position, parent item field position).
    pub link: Vec<(usize, usize)>,
    /// `DataItemLinkReference`: the enclosing item (an index into `Report::items`) whose current row
    /// the link fields read, when that is not the parent. The pairs then hold field positions of
    /// that item's table.
    #[serde(default)]
    pub link_item: Option<usize>,
    /// `OnPreDataItem`, `OnAfterGetRecord` and `OnPostDataItem` as routine indices.
    pub on_pre: Option<usize>,
    pub on_after_get: Option<usize>,
    pub on_post: Option<usize>,
    /// `RequestFilterFields` as written (`"No.", Status`).
    #[serde(default)]
    pub request_filter_fields: Option<String>,
    /// The columns the dataset writes for each row, in source order.
    #[serde(default)]
    pub columns: Vec<ReportColumn>,
    /// `MaxIteration` (a positive number): the rows after which the item stops (its `OnPostDataItem` still runs).
    #[serde(default)]
    pub max_iteration: Option<u32>,
    /// `PrintOnlyIfDetail = true`: the dataset leaves out a row whose nested items wrote no row.
    #[serde(default)]
    pub print_only_if_detail: bool,
    /// `CalcFields`: the field positions of the FlowFields calculated for each row, before the row's triggers.
    #[serde(default)]
    pub calc_fields: Vec<usize>,
    /// The names of the properties the data item states, lowercase, in source order.
    #[serde(default)]
    pub stated_properties: Vec<String>,
}

/// The direction an xmlport declares (`Direction`, default `Both`).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum XmlDirection {
    Import,
    Export,
    Both,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum XmlNodeKind {
    /// `textelement`: a container when it has children, else it carries a variable's text.
    Text,
    /// `textattribute`: an attribute carrying a variable's text.
    TextAttr,
    /// `tableelement`: one element per record of a table.
    Table,
    /// `fieldelement`: an element carrying a field of the enclosing table element's record.
    Field,
    /// `fieldattribute`: an attribute carrying such a field.
    FieldAttr,
}

/// The `Format` of an xmlport.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default, Serialize, Deserialize)]
pub enum XmlFormat {
    #[default]
    Xml,
    VariableText,
    FixedText,
}

/// An xmlport as the runtime sees it.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct XmlPort {
    pub direction: XmlDirection,
    #[serde(default)]
    pub format: XmlFormat,
    /// `FieldSeparator`, `FieldDelimiter` and `RecordSeparator` as written, for the text formats
    /// (`None`: the default). `TextEncoding = UTF8` sets `utf8`.
    #[serde(default)]
    pub field_separator: Option<String>,
    #[serde(default)]
    pub field_delimiter: Option<String>,
    #[serde(default)]
    pub record_separator: Option<String>,
    /// `TableSeparator` as written (`None`: the default).
    #[serde(default)]
    pub table_separator: Option<String>,
    #[serde(default)]
    pub utf8: bool,
    /// `Encoding = UTF8` on a Format = Xml port: the export declares UTF-8 and writes UTF-8 bytes with no byte order mark
    /// (corpus:"LT AF XmlPort Encoding"/AF_Encoding_Export). `Encoding = UTF16` is the default.
    #[serde(default)]
    pub xml_utf8: bool,
    /// `InlineSchema = true`: the export writes an XSD inside the root element.
    #[serde(default)]
    pub inline_schema: bool,
    /// `UseLax = true`: an import skips an element of another namespace at the end of a sequence.
    #[serde(default)]
    pub use_lax: bool,
    /// `XmlVersionNo = V11`: the export is the same as V10's; an import of a document that parses is not pinned.
    #[serde(default)]
    pub xml_v11: bool,
    /// `Namespaces`: (prefix, uri) pairs.
    #[serde(default)]
    pub namespaces: Vec<(String, String)>,
    /// `UseDefaultNamespace = true` without `DefaultNamespace`: every element is in BC's own namespace
    /// `urn:microsoft-dynamics-nav/xmlports/x<id>` (corpus:"BD XmlPort Tests"/SqUseDefaultNamespace_NoDefaultNamespace).
    #[serde(default)]
    pub default_ns: Option<String>,
    /// `default_ns` is a declared `DefaultNamespace` (with `UseDefaultNamespace = true`), not BC's own namespace of the port.
    #[serde(default)]
    pub default_ns_declared: bool,
    /// `UseDefaultNamespace = true` with `Namespaces` (`default_ns` is the `DefaultNamespace`, else BC's namespace of the port):
    /// the export writes the root without its prefix, with the uri of that prefix as the default namespace, and an element without
    /// a prefix declares the port's namespace where the namespace in scope differs (corpus
    /// corpus:"LT XUD Namespace Tests"; with DefaultNamespace: corpus PR 1158,
    /// corpus:"LT XDN Namespace Tests"). Its import is refused.
    #[serde(default)]
    pub udn_root_prefix: bool,
    /// A `TextEncoding` property other than UTF8 was declared (its value is not kept).
    #[serde(default)]
    pub text_encoding_declared: bool,
    /// `TextEncoding` of a VariableText port when it is MSDOS, WINDOWS or UTF16 (lower case); the export writes it.
    #[serde(default)]
    pub text_encoding: Option<String>,
    /// `FormatEvaluate = Xml`: values export and import in their XML forms. The default and
    /// `Legacy` use the display text (corpus:"Probe XmlPort FormatEvaluate").
    #[serde(default)]
    pub format_evaluate_xml: bool,
    /// The port declares `FormatEvaluate`. Without it an import reads the display text and, when that fails, the XML form
    /// (corpus:"LT XpT Import Basic"/Import_OneItem; an export writes the display text).
    #[serde(default)]
    pub format_evaluate_declared: bool,
    /// `DefaultFieldsValidation = false`: an import validates only the field elements that say `FieldValidate = Yes`
    /// (xmlports/import/BjXmlPortDefaultValidation.al:274-283).
    #[serde(default)]
    pub no_default_fields_validation: bool,
    /// `PreserveWhiteSpace = true`: an Xml import keeps the white space around the value of a Text field element.
    #[serde(default)]
    pub preserve_whitespace: bool,
    /// Schema nodes in source order; `parent` makes the tree. Top-level nodes have no parent.
    pub nodes: Vec<XmlNode>,
    /// Global slots of the source `InStream` and destination `OutStream` set by
    /// `SetSource` / `SetDestination`.
    pub source_slot: usize,
    pub destination_slot: usize,
    /// Why the runtime cannot run this xmlport yet; empty = it can.
    pub unsupported: Vec<String>,
    /// Why running it (Export or Import) is refused although code that only declares or holds it
    /// is not: a construct the corpus does not pin, which most callers never reach.
    #[serde(default)]
    pub run_unsupported: Vec<String>,
    /// Why an Export of it is refused; an Import is not (for example `SourceTableView`, which no corpus test pins for an
    /// export).
    #[serde(default)]
    pub export_unsupported: Vec<String>,
    /// Why an Import of it is refused; an Export is not (for example `LinkTableForceInsert` where an import of it is not
    /// pinned).
    #[serde(default)]
    pub import_unsupported: Vec<String>,
    /// The unprobed assumptions the port's layout rests on; the VM marks them when the port runs.
    #[serde(default)]
    pub assumes: Vec<al_builtins::assumptions::Assumption>,
    /// The port declares a request page with content (controls, triggers): Export and Import from code never open it, a Run
    /// with the request window does (al-vm `xmlports.rs`, `XMLPORT_RUN_1`).
    #[serde(default)]
    pub request_page: bool,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct XmlNode {
    /// The name in the schema (the AL variable for text and table nodes).
    pub name: String,
    /// The element or attribute name in the document (`XmlName`, else `name`).
    pub xml_name: String,
    pub kind: XmlNodeKind,
    pub parent: Option<usize>,
    /// Global slot of the Text variable (text nodes) or the record buffer (table nodes).
    pub slot: Option<usize>,
    /// For table nodes: the object index of the table.
    pub table: Option<usize>,
    /// For field nodes: the table node holding the record, and the field's position in the table.
    pub table_node: Option<usize>,
    pub field: Option<usize>,
    /// For nested table nodes: the `LinkTable` node and (own field, link-table field) positions.
    pub link_node: Option<usize>,
    pub link_fields: Vec<(usize, usize)>,
    /// Table node properties (`AutoSave` defaults to true, the others to false, as in AL).
    pub auto_save: bool,
    pub auto_update: bool,
    pub auto_replace: bool,
    pub use_temporary: bool,
    /// `MinOccurs = Zero`: the element may be missing from an imported document.
    #[serde(default)]
    pub min_zero: bool,
    /// An explicit `MinOccurs = Once`: told apart from no `MinOccurs` (the default), which `min_zero = false` alone does not.
    #[serde(default)]
    pub min_once: bool,
    /// A declared `MaxOccurs`: `Some(true)` for `Unbounded`, `Some(false)` for `Once`; `None` when the node does not declare it.
    #[serde(default)]
    pub max_unbounded: Option<bool>,
    /// `Width` of a field element in a FixedText port.
    #[serde(default)]
    pub width: Option<usize>,
    /// `NamespacePrefix` of a field node: the prefix the port declares in `Namespaces`. A field element is written
    /// `prefix:Name`; a field attribute is written without it (corpus:"LT Y XmlPort Tests":
    /// NodeProperties_Export_NamesPrefixesAutoCalc).
    #[serde(default)]
    pub ns_prefix: Option<String>,
    /// `AutoCalcField` of a field node as declared (`None`: not declared; a FlowField is calculated then, by an assumption).
    #[serde(default)]
    pub auto_calc: Option<bool>,
    /// `Unbound = true` on a field element or a leaf text element: a field element imports as without it, its export is not
    /// pinned (YXmlPortProps.al:712, BC's export of such a port does not end). A text element imports as without it in an Xml
    /// port and takes every further column on a VariableText import (corpus:"LT Y60 UT Tests"); its export does not end either.
    #[serde(default)]
    pub unbound: bool,
    /// `Occurrence` of a text or field attribute as declared: `Some(true)` Required, `Some(false)` Optional, `None` not declared
    /// (xmlports/shapes-properties/QrXpContainerOccurs.al:441, the QS_TextAttr_* tests; for a field attribute
    /// metadata/platform-tables/AgXmlPortImport.al:248).
    #[serde(default)]
    pub required: Option<bool>,
    /// `FieldValidate` of a field element as declared (`None`: not declared, the port's `DefaultFieldsValidation` decides).
    #[serde(default)]
    pub field_validate: Option<bool>,
    /// `TextType = BigText` on a text element without children: its variable is a BigText.
    #[serde(default)]
    pub big_text: bool,
    /// `SourceTableView` of a table element as written (`sorting(..) order(..) where(..)`).
    #[serde(default)]
    pub source_view: Option<String>,
    /// `CalcFields` of a table element: the positions of the FlowFields an export calculates on each row before its
    /// OnAfterGetRecord (corpus:"LT Y68 XP Tests"/Q4_CalcFields_Export_RealTable, corpus:"LT Y68 XP Tests"/Q4_CalcFields_Export_NestedLinkedTableElement, corpus:"LT Y68 XP Tests"/Q4_CalcFields_Export_TemporaryTableElement, corpus:"LT Y68 XP Tests"/Q4_CalcFields_Export_TemporaryTableElement_NoProperty).
    #[serde(default)]
    pub calc_fields: Vec<usize>,
    /// A field node in the import layout of al-sema `xmlports/measured_shapes.rs` `after_assign_layout`
    /// (corpus:"XP AAR Tests"): al-vm `xmlports/after_assign.rs` checks the field and the record, then runs
    /// OnAfterAssignField before the validation.
    #[serde(default)]
    pub after_assign_layout: bool,
    /// A field node in the import layout without triggers of al-sema `xmlports/measured_shapes.rs` `plain_import_layout`
    /// (corpus:"XP AAR Tests"): al-vm `xmlports/after_assign.rs` checks the field and the record and
    /// validates nothing on a temporary table element.
    #[serde(default)]
    pub plain_import_layout: bool,
    /// A text element in the export shape of al-sema `xmlports/measured_shapes.rs` `text_attr_export`
    /// (corpus:"XP TEA Tests"): al-vm `xmlports/text_attr_export.rs` writes it.
    #[serde(default)]
    pub text_attr_export: bool,
    /// Triggers by lower-case name (`onbeforepassvariable`, ...) to routine index.
    pub triggers: Vec<(String, usize)>,
}

impl XmlNode {
    pub fn trigger(&self, name: &str) -> Option<usize> {
        self.triggers.iter().find(|(n, _)| n == name).map(|(_, r)| *r)
    }
}

/// A query object (corpus query/): a chain of dataitems joined by `DataItemLink`, and the
/// columns they project. Execution is the VM's (`al-vm/src/queries.rs`).
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Query {
    /// Dataitems in source order; each nests in `parent`.
    pub items: Vec<QueryItem>,
    /// `column(...)` and `filter(...)` elements in source order. A query column is identified by
    /// its position here.
    pub columns: Vec<QueryColumn>,
    /// `OrderBy` as (column, ascending).
    pub order_by: Vec<(usize, bool)>,
    /// The `TopNumberOfRows` property; 0 = all rows.
    pub top: i32,
    /// The unprobed assumptions the query's properties rest on; the VM marks them when a method of the query runs.
    #[serde(default)]
    pub assumes: Vec<al_builtins::assumptions::Assumption>,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct QueryItem {
    pub name: String,
    /// Object index of the source table.
    pub table: usize,
    /// The enclosing dataitem (index into `Query::items`); `None` for the root.
    pub parent: Option<usize>,
    /// `SqlJoinType = LeftOuterJoin`, which is also the default of a nested dataitem.
    pub left_outer: bool,
    /// A left outer join that a static ColumnFilter on this dataitem, and no table filter, makes an inner join
    /// (`left_outer` is false): it is an outer join again once a run-time call removes the ColumnFilter.
    #[serde(default)]
    pub inner_by_column_filter: bool,
    /// `SqlJoinType = RightOuterJoin` or `FullOuterJoin`: the rows of this dataitem that no row above links to are kept too.
    #[serde(default)]
    pub right_outer: bool,
    /// `DataItemLink`: (field position in this table, field position in the linked item's table).
    pub link: Vec<(usize, usize)>,
    /// For each `link` pair, the enclosing dataitem whose current row it reads, when any pair reads an item
    /// further out than the parent (a link to the grandparent); empty when every pair reads the parent.
    #[serde(default)]
    pub link_items: Vec<usize>,
    /// `DataItemTableFilter`: conditions on fields of this table.
    pub table_filter: Vec<CalcCond>,
    /// The names of the properties the dataitem sets, lower case, as written.
    #[serde(default)]
    pub properties: Vec<String>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum QueryMethod {
    Sum,
    Count,
    Average,
    Min,
    Max,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct QueryColumn {
    pub name: String,
    /// The `Caption` property when it is a plain text literal.
    pub caption: Option<String>,
    /// Index into `Query::items`.
    pub item: usize,
    /// Position of the source field in the dataitem's table; `None` for a `Count` column.
    pub field: Option<usize>,
    /// A `filter(...)` element: it filters its dataitem and is not part of the dataset.
    pub filter_element: bool,
    pub method: Option<QueryMethod>,
    pub reverse_sign: bool,
    /// Type of the value the column reads.
    pub ty: RtType,
    /// `ColumnFilter`: a `const` or `filter` condition on this column.
    pub static_filter: Option<CalcValue>,
    /// A column or filter() element over a FlowField of an outer-joined dataitem below the top dataitem's child, in the shape
    /// the compile pinned (al-sema `outer_flow_below_join_pinned`): a filter on it filters the joined rows by the value
    /// calculated per row.
    #[serde(default)]
    pub flow_below_join: bool,
    /// The names of the properties the element sets, lower case, as written.
    #[serde(default)]
    pub properties: Vec<String>,
}

/// A page object as the test client sees it (ADR-012). The AL code of a page
/// (triggers, procedures, and one synthetic routine per expression-valued
/// property) is ordinary routines of the same object; this is the layout.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Page {
    /// The unprobed assumptions the page's layout rests on; the VM marks them when the page opens.
    #[serde(default)]
    pub assumes: Vec<al_builtins::assumptions::Assumption>,
    /// Controls in source order; `parent` makes the tree. `area(...)` sections
    /// are not controls.
    pub controls: Vec<Control>,
    /// Page triggers by lower-case name (`onopenpage`) to routine index.
    pub triggers: Vec<(String, usize)>,
    /// Global slot of `CurrPage`.
    pub curr_page_slot: usize,
    /// Why the test client cannot drive this page yet; empty = it can.
    pub unsupported: Vec<String>,
    /// The page extensions merged into `controls`, in the order they apply: each runs on an
    /// instance of its own that shares the page's `Rec`, `xRec` and `CurrPage`.
    #[serde(default)]
    pub extensions: Vec<usize>,
    /// Page triggers the extensions declare, by lower-case name: (name, extension object, routine).
    /// They run after the page's own trigger of that name.
    #[serde(default)]
    pub ext_triggers: Vec<(String, usize, usize)>,
    /// The `area(...)` sections of `actions` (what the Page Action table lists as action containers).
    #[serde(default)]
    pub action_areas: Vec<ActionArea>,
    /// Why the page is refused on a BC version whose client fails to compile a BigInteger literal in a control expression
    /// (al_version::Gate::BigIntegerLiteralInControlExpressionFrom28); empty = no such expression.
    #[serde(default)]
    pub big_integer_expressions: Vec<String>,
    /// Why a restricted session (permission sets a test lowered) refuses to open the page: a control guarded by
    /// AccessByPermission is left off the page by BC when the set does not grant it (ADR-062 stage 3, corpus:"LT Y24 Perm Execute"
    /// Y24_P21_*), which is not built. Empty = nothing guarded.
    #[serde(default)]
    pub restricted_refusals: Vec<String>,
    /// How many `systempart`, `customaction`, `usercontrol` and `fileuploadaction` the layout declares (also in page
    /// extensions). The page lists none of them as a control: the test client has no member for them.
    #[serde(default)]
    pub dropped_parts: usize,
}

/// An `area(Name)` of a page's `actions` section.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ActionArea {
    pub name: String,
    /// The controls written directly in the area, as indices into [`Page::controls`].
    pub roots: Vec<usize>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub enum ControlKind {
    Field,
    Group,
    Repeater,
    Action,
    /// `systemaction(OK)` and friends.
    SystemAction,
    ActionGroup,
    /// A `cuegroup`: a group whose fields take `SetValue` without effect
    /// (corpus:"Probe Cue Fixed Grid").
    CueGroup,
    Part,
    /// A data item of a report's request page: its `binding` is the global slot of the item's
    /// record, and the test client reads and writes that record's filters.
    DataItem,
}

/// Where a field control reads and writes its value.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub enum Binding {
    None,
    /// A field of the page's source record (position in the table).
    Field(usize),
    /// A global variable of the control's owner: the page, or the extension that declares the control.
    Var(usize),
    /// A global variable of the BASE page or report, which a control of an extension names (a `protected var`).
    /// It lives on the base object's instance whoever owns the control.
    BaseVar(usize),
    /// A read-only expression: a routine returning the value.
    Expr(usize),
    /// A `label` control: its value is its caption and it is not editable
    /// (corpus:"Probe Page Label Control").
    Caption,
}

impl Binding {
    /// The global slot a variable binding reads and writes and the owner whose instance holds it,
    /// for a control owned by `owner`.
    pub fn var_slot(&self, owner: Option<usize>) -> Option<(usize, Option<usize>)> {
        match self {
            Binding::Var(slot) => Some((*slot, owner)),
            Binding::BaseVar(slot) => Some((*slot, None)),
            _ => None,
        }
    }
}

/// The property that marks a control of a reportextension bound to a variable of the base report: a value set through the
/// control is dropped. Its value says why (al-sema `ext_mirror`): `EXT_MIRROR_DROP` or `EXT_MIRROR_DEAD`.
pub const EXT_MIRROR_PROPERTY: &str = "__ext_mirror";

/// `EXT_MIRROR_PROPERTY` of a control of a reportextension that changes the run.
pub const EXT_MIRROR_DROP: &str = "true";

/// `EXT_MIRROR_PROPERTY` of a control on a variable of the base that no control of the base shows, dead because an extension
/// with a lower object id has a control on the variable that writes it.
pub const EXT_MIRROR_DEAD: &str = "dead";

/// The property that marks a control of a reportextension on a variable of the base report that a SaveValues close stores with
/// the base's variables (al-sema `ext_mirror`; al-vm `var_slots`). Its value names the closes that are measured:
/// `EXT_MIRROR_SAVED_AS_XML` or `EXT_MIRROR_SAVED_OK`.
pub const EXT_MIRROR_SAVED_PROPERTY: &str = "__ext_mirror_saved";

/// `EXT_MIRROR_SAVED_PROPERTY` of a control whose store is measured for the SaveAsXml close only.
pub const EXT_MIRROR_SAVED_AS_XML: &str = "SaveAsXml";

/// `EXT_MIRROR_SAVED_PROPERTY` of a control whose store is measured for the SaveAsXml and the OK close (al-vm
/// `refuse_ext_save_values_close` serves the OK close of a page whose run-changing controls all have it).
pub const EXT_MIRROR_SAVED_OK: &str = "OK";

/// The property that marks a dead control (`EXT_MIRROR_DEAD`) of a pair with a run-changing extension whose parameters text
/// seeds are not measured (al-sema `ext_mirror`, `seed_pair`): a parameters text keeps main's answer there (al-vm
/// pages/request.rs). Its one value is `EXT_MIRROR_SEED_MAIN`.
pub const EXT_MIRROR_SEED_PROPERTY: &str = "__ext_mirror_seed";

/// `EXT_MIRROR_SEED_PROPERTY` of a dead control whose pair keeps main's answer for a parameters text.
pub const EXT_MIRROR_SEED_MAIN: &str = "main";

/// The property under which a report's `properties` keep its request page's own `Caption` as written (the report's `Caption`,
/// when it declares one, wins under `Caption`). `RequestOptionsPage.Caption` reads it (al-vm `reports.rs`).
pub const REQUEST_PAGE_CAPTION_PROPERTY: &str = "RequestPage.Caption";

/// The name of the routine the lowering makes from a page's `DataCaptionExpression` (`al_sema::pages::data_caption_routine`):
/// it returns the expression's value as Text.
pub const DATA_CAPTION_ROUTINE: &str = "__datacaption_0";

/// A control property: written as a literal, or an expression compiled to a
/// routine of the page.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub enum PropVal {
    Lit(String),
    /// A routine of the control's owner (the page, or the extension that declares the control).
    Routine(usize),
    /// A routine of an extension that modified the control: (extension object, routine).
    Ext(usize, usize),
}

/// Applies property `name` = `val` of a page extension's `modify` block to a control's `props`, and notes in `replaced`
/// (`Control::ext_replaced`) a property the control had already.
pub fn apply_modify_prop(props: &mut Vec<(String, PropVal)>, replaced: &mut Vec<String>, name: &str, val: PropVal) {
    match props.iter_mut().find(|(n, _)| n == name) {
        Some(slot) => {
            slot.1 = val;
            replaced.push(name.to_string());
        }
        None => props.push((name.to_string(), val)),
    }
}

/// Applies a page extension's `modify` block to `Control::client_arithmetic` of its control: each property the block sets
/// (`props`) replaces the note of the value before it, and the block's own notes (`notes`) are added. A plain replacement
/// thus leaves no note (al-runner issue 9698).
pub fn apply_modify_arithmetic(
    arithmetic: &mut Vec<ClientArithmetic>,
    props: &[(String, PropVal)],
    notes: &[ClientArithmetic],
) {
    arithmetic.retain(|a| !props.iter().any(|(n, _)| n == &a.prop));
    arithmetic.extend(notes.iter().cloned());
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Control {
    pub name: String,
    pub kind: ControlKind,
    pub parent: Option<usize>,
    pub binding: Binding,
    /// Properties by lower-case name (`visible`, `caption`, `decimalplaces`, ...).
    pub props: Vec<(String, PropVal)>,
    /// Control triggers by lower-case name (`onvalidate`, `onaction`, ...) to routine index.
    pub triggers: Vec<(String, usize)>,
    /// For parts: the page object index.
    pub part_page: Option<usize>,
    /// For parts: how the part's rows follow the host's current row.
    #[serde(default)]
    pub part_link: Option<PartLink>,
    /// The page extension that declares the control; `None` for the page's own controls. The
    /// routines and global slots in `binding`, `triggers` and `PropVal::Routine` belong to it.
    #[serde(default)]
    pub owner: Option<usize>,
    /// Triggers that `modify` blocks of page extensions add to the control, by lower-case name
    /// (`onbeforevalidate`, `onaftervalidate`, `ondrilldown`, ...): (name, extension object,
    /// routine), in the order the extensions apply.
    #[serde(default)]
    pub ext_triggers: Vec<(String, usize, usize)>,
    /// The `modify` blocks of page extensions that set the control's `Caption` or `CaptionML`: (extension object, the
    /// control's name as the block writes it), in the order the extensions apply. Their translation units name the
    /// extension and that name (`PageExtension <ext> - Change <name> - Property Caption`).
    #[serde(default)]
    pub caption_modifies: Vec<(usize, String)>,
    /// The properties (lower-case names) a `modify` block of a page extension set over a value the control had already, from
    /// its own declaration or an earlier extension ([`apply_modify_prop`]).
    #[serde(default)]
    pub ext_replaced: Vec<String>,
    /// The page extensions (objects) whose `modify` block names the control, in the order they apply, whatever the block sets:
    /// a property it adds leaves no trace in `ext_replaced`.
    #[serde(default)]
    pub ext_modifies: Vec<usize>,
    /// For actions: what `RunObject` runs (ADR-012 follow-up).
    #[serde(default)]
    pub run_object: Option<RunObject>,
    /// For `actionref(Name; Target)` controls: the action they stand for.
    #[serde(default)]
    pub action_ref: Option<ActionRef>,
    /// The text Page Control Field reports for the control's `visible`, `enabled` or `editable` when it is an expression of a
    /// form the corpus pins: (lower-case property name, text). An expression property without an entry reports nothing.
    #[serde(default)]
    pub prop_texts: Vec<(String, String)>,
    /// For a control whose source is a field of a record variable of the page (`Settings."Avail. Filter"`): the table's
    /// object index and the field's position in it.
    #[serde(default)]
    pub var_field: Option<(usize, usize)>,
    /// For a control with a `var_field`: the slot of that record variable among the page's globals.
    #[serde(default)]
    pub var_slot: Option<usize>,
    /// For a page's or report's own control whose source is a field of an element of a global record array with a number
    /// index (`SetupArr[2]."Logo Position"`), when the array's records are not temporary: the table's object index and the
    /// field's position in it.
    #[serde(default)]
    pub array_element_field: Option<(usize, usize)>,
    /// For a page's own control bound to an expression of a form Page Control Field serves (an element of a page array with a
    /// number index `Costs[1]`, a field of a page record variable `OtherLine.Amount`, an arithmetic expression `Costs[1] +
    /// Costs[2]`): the source as written, its SourceExpression, and whether the default of its Editable column is `True`
    /// (corpus:"LT SC Control Field Arr Tests").
    #[serde(default)]
    pub expr_source: Option<(String, bool)>,
    /// Set when `expr_source` comes from one of the expression shapes of corpus:"PG PcfExpr Tests"
    /// (al-runner issue 7442). BC lists a page's rows in ControlId order, an id the compiler derives, and the order of these rows
    /// is not pinned (FilterOnFieldNoZero_PageWithExpressionControls_ControlNames, corpus:"PG PcfExpr Tests"/FilterOnFieldNoZero_PageWithExpressionControls_ControlNames): a read in key order that chooses
    /// between two controls of a page leaves the columns that tell this row apart unknown.
    #[serde(default)]
    pub expr_row_unordered: bool,
    /// For a page's own control bound to an expression that is a single call written as a name with or without an argument
    /// list (`CompanyName`, `Format(Costs[1])`), or a member call (`Rec.DisplayCode()`, `Names.NameOf(Rec."No.")`): Page
    /// Control Field serves its row with no source field (corpus:"LT WB PX Tests", al-runner issue 6284;
    /// corpus:"LT X3 PCF Call Controls", al-runner issue 6368).
    #[serde(default)]
    pub expr_call: bool,
    /// For a page's own control whose source is a Record method written without parentheses (`Rec.Count`): the methods
    /// language pages/controls/RecCountControl.al measured (assumption `page-control-rec-method-source`, issue 7875).
    #[serde(default)]
    pub rec_method_source: bool,
    /// For a page's own control bound to an element of a one-dimensional page array variable with a number index
    /// (`ElementText[2]`): the slot of the array among the page's globals and the element's 0-based position. It shows
    /// what a control bound to a plain page variable shows (corpus:"LT Y5 AE Tests" on corpus branch
    /// al-runtime-rs-staging-y5, al-runner issue 6379).
    #[serde(default)]
    pub array_element: Option<(usize, usize)>,
    /// A page extension's control whose source is a bare quoted name (no `Rec.`, warning AL0604) of a table extension's field
    /// (`field("LT WD Profile"; "LT WD Profile Code")`): from BC 28 a TestPage cannot read it (corpus:"LT WD Bare Quoted Field"/WD_BareNameExt_ValueReadError).
    #[serde(default)]
    pub bare_quoted_ext_source: bool,
    /// For a page's own field control whose source is no field of the source table (a page variable, or an arithmetic or
    /// constant expression) and whose own Visible is an expression that names a field of the source record (`Rec.Amount >
    /// 0`, `Rec.Flag`, a bare field name): the first field it names, as written. On a Card, a TestPage reads its Visible as
    /// Yes whatever the row holds, or opening it raises "The identifier '<field>' could not be found." (al-runner issue
    /// 8660, `al_version::visible_names_row_field_reads_yes`, assumption `visible-names-row-field-reads-yes`).
    #[serde(default)]
    pub visible_row_field: Option<String>,
    /// The control's Boolean control expressions with a binary arithmetic operator, which BC compiles on the client when the
    /// page opens, with a grammar that has none (al-runner issue 9698): the VM answers the measured shapes and runs the rest as
    /// main does (al-vm `pages/client_arithmetic.rs`).
    #[serde(default)]
    pub client_arithmetic: Vec<ClientArithmetic>,
    /// For a report's own request page control bound to an expression: the source as written, trimmed (`BufArr[1].Name`).
    /// `Report.RunRequestPage` names the control's parameter by it (corpus:"R6960 Param Bindings").
    #[serde(default)]
    pub source_text: Option<String>,
    /// Declared in the layout's `area(FactBoxes)`.
    #[serde(default)]
    pub factbox: bool,
    /// A `fixed` or a `grid`, which lower as a group: `TestPage.GetField` with its control id gives a field whose Value is
    /// empty, where a group's id finds nothing (corpus pull request 1538, testpage/GetFieldByControlId.al:545, :630).
    #[serde(default)]
    pub fixed_or_grid: bool,
}

/// One Boolean control expression of a control with a binary arithmetic operator (`Control::client_arithmetic`).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct ClientArithmetic {
    /// The property, lower case (`visible`, `editable`, `enabled`, `hidevalue`).
    pub prop: String,
    /// No BigInteger literal and no qualified value through a member next to the arithmetic.
    pub plain: bool,
    /// The binary operators the expression uses, each once.
    pub ops: Vec<ArithOp>,
}

/// A binary arithmetic operator of a control expression.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum ArithOp {
    Div,
    Mod,
    Times,
    Slash,
    Plus,
    Minus,
}

/// The action an `actionref` delegates to.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub enum ActionRef {
    /// Index of the action control on the same page.
    Target(usize),
    /// Why the target is not an action of this page the client can follow.
    Unresolved(String),
}

/// The kind of object a `RunObject` names.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum RunKind {
    Page,
    Codeunit,
    Report,
    XmlPort,
    Query,
}

/// `RunPageMode` of an action.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
pub enum RunMode {
    #[default]
    Default,
    View,
    Edit,
    Create,
}

/// The `RunObject` property of an action, with the properties that go with it.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct RunObject {
    pub kind: RunKind,
    /// The page or codeunit object; `None` for a report, xmlport or query (the test client
    /// refuses those before it looks at the target) and for a target that did not resolve.
    pub object: Option<usize>,
    /// `RunPageOnRec = true`.
    pub on_rec: bool,
    pub mode: RunMode,
    /// `RunPageLink` as entries (target field, host field or filter) and `RunPageView` as
    /// written; `provider` is unused.
    pub link: Option<PartLink>,
    /// Why the test client cannot run this action yet; `None` = it can.
    pub unsupported: Option<String>,
}

/// `SubPageLink`, `SubPageView` and `Provider` of a part control (ADR-012 follow-up).
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize, Default)]
pub struct PartLink {
    /// `SubPageLink` entries, in source order.
    pub entries: Vec<LinkEntry>,
    /// `SubPageView` as written.
    pub view: Option<String>,
    /// `Provider = <part>`: the control index (on the same page) whose current row the link reads.
    pub provider: Option<usize>,
    /// The entries (indices into `entries`) written `const(...)`, not `filter(...)` or `field(...)`.
    #[serde(default)]
    pub consts: Vec<usize>,
    /// The `SubPageLink` entries (indices into `entries`) written as a qualified enum value, `const("Enum"::Member)`.
    #[serde(default)]
    pub enum_values: Vec<usize>,
    /// The entries (indices into `entries`) written `filter(<> '')` on a measured shape (al-sema `not_blank_measured`),
    /// lowered to the filter `<>''`.
    /// Applying one runs through the assumption `link-filter-not-blank`.
    #[serde(default)]
    pub not_blank: Vec<usize>,
}

/// One `PartField = field(HostField)` / `const(..)` / `filter(..)` entry of a `SubPageLink`.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub enum LinkEntry {
    /// Position of the part's field, position of the host (or provider) field.
    Field(usize, usize),
    /// Position of the part's field, the filter text (`const(x)` and `filter(x)` alike).
    Filter(usize, String),
    /// `PartField = field(filter(HostField))`: position of the part's field, position of the host (or provider) field whose
    /// value is read as a filter text.
    FieldFilter(usize, usize),
}

impl LinkEntry {
    /// The host (or provider) field the entry reads, for `field(F)` and `field(filter(F))`.
    pub fn host_field(&self) -> Option<usize> {
        match self {
            LinkEntry::Field(_, hf) | LinkEntry::FieldFilter(_, hf) => Some(*hf),
            LinkEntry::Filter(..) => None,
        }
    }
}

impl Control {
    pub fn prop(&self, name: &str) -> Option<&PropVal> {
        self.props.iter().find(|(n, _)| n == name).map(|(_, v)| v)
    }
    /// Whether the properties a `modify` block sets give a control a caption (`caption_modifies`).
    pub fn sets_caption(props: &[(String, PropVal)]) -> bool {
        props.iter().any(|(n, _)| n == "caption" || n == "captionml")
    }
    pub fn trigger(&self, name: &str) -> Option<usize> {
        self.triggers.iter().find(|(n, _)| n == name).map(|(_, r)| *r)
    }
    /// A part control without a SubPageLink, SubPageView or Provider: its part does not follow its host's row.
    pub fn part_unlinked(&self) -> bool {
        (self.part_link.as_ref()).is_none_or(|l| l.entries.is_empty() && l.view.is_none() && l.provider.is_none())
    }
}

/// Whether the Key virtual table rows of a table with this `TableType` value were measured for Removed and disabled
/// keys: none written, Normal and Temporary.
pub fn key_rows_measured(table_type: Option<&str>) -> bool {
    table_type.is_none_or(|v| ["Normal", "Temporary"].iter().any(|t| v.trim().eq_ignore_ascii_case(t)))
}
/// The message and code of an index outside an array, as BC words them.
pub const INDEX_OUTSIDE_ARRAY: (&str, &str) = ("Index was outside the bounds of the array.", "AL:IndexOutOfRange");

/// A key declared with `ObsoleteState = Removed` (see [`Table::removed_keys`]).
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct RemovedKey {
    /// How many of the table's `keys` are declared before it.
    pub before: u32,
    /// Its fields, its properties and `Unique = true`, as for a key of `keys`.
    pub fields: Vec<usize>,
    pub props: Vec<(String, String)>,
    pub unique: bool,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Table {
    pub fields: Vec<Field>,
    pub keys: Vec<Vec<usize>>,
    /// `Unique = true` per key (parallel to `keys`).
    pub unique_keys: Vec<bool>,
    /// The properties of each key as written (`Clustered`, `Enabled`, `SumIndexFields`, ...),
    /// parallel to `keys`; empty for a key the compiler adds.
    #[serde(default)]
    pub key_props: Vec<Vec<(String, String)>>,
    /// The object index of the table or table extension that declares each key, parallel to `keys`; `None` for the primary
    /// key the compiler adds to a table without a keys section. Empty in an IR written before it.
    #[serde(default)]
    pub key_declared_in: Vec<Option<u32>>,
    /// The object index of the table or table extension that declares each `ObsoleteState = Removed` key. Such a key
    /// is not in `keys` (no index position: `KeyCount`, `KeyIndex`).
    #[serde(default)]
    pub removed_key_declared_in: Vec<u32>,
    /// The keys declared with `ObsoleteState = Removed`, by the table or an extension. They are not in `keys` (no index position:
    /// `KeyCount`, `KeyIndex`), but the Key virtual table has a row for each.
    #[serde(default)]
    pub removed_keys: Vec<RemovedKey>,
    /// The order of `keys` rests on assumption `table-extension-key-order`: its readers flag it.
    pub key_order_assumed: bool,
    /// The place of a Removed key among `keys` rests on that assumption: the Key table's rows and `No.` flag it.
    pub removed_row_order_assumed: bool,
    pub per_company: bool,
    /// Object index of each table extension (their triggers are not run yet).
    pub extensions: Vec<usize>,
    /// Why a use of the table is refused; empty = it is not (a text property longer than its MaxLength: not pinned).
    #[serde(default)]
    pub unsupported: Vec<String>,
}

/// The field number AL code sees for the schema id `id` of a user-name system FlowField (SystemCreatedByUserName and the
/// three others, BC 29), or `None` when `id` is not one. The schema keeps them at 2000001005 to 2000001008 because
/// 2000000005 is SystemRowVersion's id there; AL code sees 2000000005 to 2000000008
/// (corpus:"LT Y35 UN Field Rows"/C305_UserNameFieldRows_OwnTable).
pub fn user_name_field_no(id: u32) -> Option<u32> {
    (2_000_001_005..=2_000_001_008).contains(&id).then(|| id - 1_000)
}

/// What set a field's `TableRelation`: its declaration (also when nothing did), or the `modify(..)` block of one table
/// extension, or those of two or more.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
pub enum RelationSetBy {
    #[default]
    Declaration,
    OneModify,
    SeveralModifies,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Field {
    pub id: u32,
    pub name: String,
    pub ty: RtType,
    /// Normal fields; FlowFields and FlowFilters are not stored.
    pub stored: bool,
    /// `InitValue`, if declared and understood.
    pub init: Option<Const>,
    /// `InitValue` as written; set with `init: None` means not understood yet.
    pub init_text: Option<String>,
    /// Lower-case name of the table a `TableRelation` points to.
    pub relation_table: Option<String>,
    /// Lower-case names of every table the relation names (all arms of a conditional one).
    pub relation_tables: Vec<String>,
    pub auto_increment: bool,
    /// The field declares a `TableRelation`.
    pub relation: bool,
    /// (object, routine) of the field's OnValidate trigger, if any.
    pub on_validate: Option<(usize, usize)>,
    /// The `OnBeforeValidate` triggers table extensions attach with `modify(Field)`, as
    /// (object, routine), in extension order.
    #[serde(default)]
    pub ext_before_validate: Vec<(usize, usize)>,
    /// The `OnAfterValidate` triggers table extensions attach with `modify(Field)`.
    #[serde(default)]
    pub ext_after_validate: Vec<(usize, usize)>,
    /// (object, routine) of the field's table-side OnLookup trigger, if any.
    pub on_lookup: Option<(usize, usize)>,
    /// (object, routine) of the routine that evaluates the field's `CaptionClass` when it is an expression: in the table
    /// or table extension whose declaration or `modify` block writes it last (`pages::field_caption_class_routines`).
    #[serde(default)]
    pub caption_class: Option<(usize, usize)>,
    /// Why a read of the field's caption is refused: two or more of the table and its extensions set its
    /// `CaptionClass` and one of them is an expression (which one BC reads is not pinned).
    #[serde(default)]
    pub caption_class_refusal: Option<String>,
    /// (object, routine) of the routine that evaluates the field's `AutoFormatExpression` when it is an expression
    /// (`pages::field_auto_format_routines`), as `caption_class`.
    #[serde(default)]
    pub auto_format_expression: Option<(usize, usize)>,
    /// Why the field's `AutoFormatExpression` is refused: two or more of the table and its extensions set it and one
    /// of them is an expression (which one BC reads is not pinned).
    #[serde(default)]
    pub auto_format_refusal: Option<String>,
    /// Every property of the field as written (`Caption`, `OptionCaption`, ...).
    pub properties: Vec<(String, String)>,
    /// The `TableRelation` arms in written order; empty when the field has none or its shape is
    /// not understood (`relation` tells the two apart).
    pub relation_arms: Vec<RelationArm>,
    /// For a relation the runtime does not understand (`relation` set, `relation_arms` empty):
    /// the tables, fields and condition fields it names, for the Table Relations Metadata table
    /// only. Empty when the relation is understood or not even that is clear.
    #[serde(default)]
    pub relation_meta: Vec<MetaRelationArm>,
    /// For a relation with `Field = filter(x)` conditions (`relation_arms` empty): the arms the runtime applies
    /// when a value is validated. Nothing but validation reads them.
    #[serde(default)]
    pub relation_runtime: Vec<RelationArm>,
    /// The `TableRelation` texts of a field a tableextension's `modify(..)` extended: the base's first, then each
    /// extension's. Empty when the field has at most one. Only the Field platform table reads them.
    #[serde(default)]
    pub relation_texts: Vec<String>,
    /// What set the field's `TableRelation`. Only the Field platform table reads it.
    #[serde(default)]
    pub relation_set_by: RelationSetBy,
    /// `--tdd` (ADR-051 decision 10): the field is a stub Text or Code field whose real length is not known yet; a
    /// write longer than its declared length raises `Signal::Unsupported` with this reason (FieldRef, TransferFields;
    /// assignment and Validate use `Expr::TddFit`). `None` without `--tdd`.
    #[serde(default)]
    pub tdd_length_unknown: Option<String>,
    /// `FieldClass = FlowFilter`: holds the caller's filter, never a value.
    pub flow_filter: bool,
    /// A FlowField's `CalcFormula`, when lowered. A FlowField with neither
    /// this nor `calc_refusal` declares no formula at all.
    pub calc: Option<CalcFormula>,
    /// Why a declared `CalcFormula` cannot be calculated yet.
    pub calc_refusal: Option<String>,
    /// The object index of the table or table extension that declares the field; `None` for a
    /// system field. Its app is the app that owns the field's column (test data, ADR-020).
    #[serde(default)]
    pub declared_in: Option<u32>,
    /// Who sets the field's caption, when a table extension does: the declaration, then every table extension whose `modify`
    /// block sets `Caption` or `CaptionML`, in merge order. The last one gives the text in `properties`. Empty when no
    /// extension sets it.
    #[serde(default)]
    pub caption_set_by: Vec<CaptionSetBy>,
    /// The table extensions (objects) whose `modify` block sets the field's `OptionCaption` or `OptionCaptionML`, in merge
    /// order: the last one gives the text in `properties`.
    #[serde(default)]
    pub option_caption_modified_by: Vec<u32>,
}

/// What one object says about the caption of a field ([`Field::caption_set_by`]).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct CaptionSetBy {
    /// The table or table extension.
    pub object: u32,
    /// Its `Caption` and `CaptionML` as written; the declaration may have neither.
    pub properties: Vec<(String, String)>,
}

impl Field {
    /// The unprobed assumption a condition of the field's relation rests on (`RelationCond::assumes`), if any.
    pub fn relation_condition_assumption(&self) -> Option<al_builtins::assumptions::Assumption> {
        self.relation_arms
            .iter()
            .flat_map(|arm| &arm.conditions)
            .find_map(|c| c.assumes)
    }
}

/// One arm of a `TableRelation`: `if (Kind = const(A)) Table.Field where(...)`.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct RelationArm {
    /// The arm applies when every condition holds (none: always, as the else arm does).
    pub conditions: Vec<RelationCond>,
    /// Object index of the related table; `None` when the workspace does not declare it.
    pub table: Option<usize>,
    /// The related table as written.
    pub table_name: String,
    /// Position of the related field in the related table; `None`: the first primary key field.
    pub field: Option<usize>,
    /// Which related rows are valid; `None` when a where() clause is there but not understood.
    pub wheres: Option<Vec<RelationWhere>>,
    /// The unprobed assumptions the arm rests on; the VM marks them when a value is validated against it.
    #[serde(default)]
    pub assumes: Vec<al_builtins::assumptions::Assumption>,
}

/// An arm of a relation as the Table Relations Metadata table lists it (see [`Field::relation_meta`]).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct MetaRelationArm {
    /// Positions of the own fields the arm's conditions name.
    pub conditions: Vec<usize>,
    /// Parallel to `conditions`: the condition is `Field = filter(...)`, not `const(...)`.
    #[serde(default)]
    pub filters: Vec<bool>,
    /// Parallel to `conditions`: the Condition Value text the table lists, when it is known: the
    /// ordinal of a `const` option member, the ordinals of a `filter(A | B)` joined by `|`.
    #[serde(default)]
    pub values: Vec<Option<String>>,
    /// Parallel to `conditions`: for `const(" ")` on an Option with a blank member, that member's position. Lowering leaves a blank
    /// member that is not the first one without a relation arm (al-sema `blank_const_member`).
    #[serde(default)]
    pub blank_member: Vec<Option<usize>>,
    /// Object index of the related table.
    pub table: usize,
    /// Position of the related field; `None`: the first primary key field.
    pub field: Option<usize>,
}

/// `Field = const(x)` on the referencing table: `field` is a position in its own field list.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct RelationCond {
    pub field: usize,
    /// The constant of `Field = const(x)`; for a `filter` condition the filter text as written.
    pub value: Const,
    /// `Field = filter(text)`: the arm applies when the field's value passes the filter `value` holds.
    #[serde(default)]
    pub filter: bool,
    /// The unprobed assumption `value` rests on; the VM marks it each time it evaluates the condition.
    #[serde(default)]
    pub assumes: Option<al_builtins::assumptions::Assumption>,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub enum RelationWhere {
    /// `related = const(text)` / `filter(text)` (`filter`): `text` is a filter on the related field.
    Value {
        related: usize,
        text: String,
        #[serde(default)]
        filter: bool,
    },
    /// `related = field(own)`: the related field equals the referencing row's field.
    Field { related: usize, own: usize },
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum CalcMethod {
    Sum,
    Count,
    Average,
    Min,
    Max,
    Exist,
    Lookup,
}

/// A FlowField's `CalcFormula` with every name resolved to positions.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct CalcFormula {
    pub method: CalcMethod,
    /// A leading `-`: negates a sum, count, average, ... and `not`s an exist.
    pub negate: bool,
    /// Object index of the source table.
    pub table: usize,
    /// Position of the aggregated or looked-up field in the source table.
    pub field: Option<usize>,
    pub conds: Vec<CalcCond>,
    /// The unprobed assumptions the formula's conditions rest on; the VM marks them when it calculates the formula.
    #[serde(default)]
    pub assumes: Vec<al_builtins::assumptions::Assumption>,
}

/// One where-condition: a field of the source table against a value.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct CalcCond {
    /// Position in the source table.
    pub field: usize,
    pub value: CalcValue,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub enum CalcValue {
    /// `const(..)`, typed as the source field.
    Const(Const),
    /// `filter(..)`: a filter expression over the source field's type, with
    /// AL double-quoted names rewritten as single-quoted literals.
    Filter(String),
    /// `field(X)`: position of X in the table being calculated.
    Field(usize),
    /// `field(upperlimit(X))`.
    UpperLimit(usize),
    /// `field(filter(X))`: X's value read as a filter expression.
    FieldFilter(usize),
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Slot {
    pub name: String,
    pub ty: RtType,
    /// A record variable (or a one-dimension array of records) declared with `[SecurityFiltering(SecurityFilter::X)]`: the
    /// member index of X. The variable starts
    /// with it, and `Clear` and `ClearAll` set it back (al-vm `Session::slot_default`). `None` for every other slot.
    pub security_filtering: Option<i32>,
    /// A variable declared with `[SecurityFiltering(...)]` whose declared value the runtime does not keep (a global array, a
    /// global of an object that is no codeunit, table, page or report, an array of more dimensions): every record it holds
    /// reads as not pinned, so a read through a `var` parameter is refused as the direct read is (al-sema
    /// `Lowerer::security_filtering_read_refusal`).
    #[serde(default)]
    pub security_filtering_not_kept: bool,
    /// A global declared `Label 'text'` with a text that is not empty and no property (al-sema `shared::plain_label`): its
    /// reads lower to its text, and AL code cannot assign or clear it (corpus must-not-compile 0350, 2628).
    #[serde(default)]
    pub plain_label: bool,
    /// A global declared `Label 'text', Comment = 'text'` with two texts that are not empty and no other property (al-sema
    /// `shared::comment_label`).
    #[serde(default)]
    pub comment_label: bool,
    /// A global declared `Label 'text', Locked = true` with a text that is not empty and no other property (al-sema
    /// `shared::locked_label`).
    #[serde(default)]
    pub locked_label: bool,
    /// A global declared `Label` (with or without properties) or `TextConst`: one al-sema `shared::label_text` gives a text.
    #[serde(default)]
    pub label: bool,
    /// A local variable declared `Record X temporary`. `ty` cannot tell it apart from a local of a `TableType = Temporary`
    /// table declared without `temporary`: both lower to a temporary record (al-sema `convert`). Read by al-vm
    /// `temp_blob_impl_field` (the repro of al-runner issue 9322 declares the record without it).
    #[serde(default)]
    pub declared_temporary: bool,
}

impl Slot {
    /// A slot with no declared SecurityFiltering value.
    pub fn new(name: impl Into<String>, ty: RtType) -> Self {
        Slot {
            name: name.into(),
            ty,
            security_filtering: None,
            security_filtering_not_kept: false,
            plain_label: false,
            comment_label: false,
            locked_label: false,
            label: false,
            declared_temporary: false,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Routine {
    pub name: String,
    /// For field triggers: the field position in the table.
    pub field: Option<usize>,
    pub is_trigger: bool,
    pub attributes: Vec<Attribute>,
    /// Parameters occupy the first locals; `by_var[i]` for parameter i.
    pub params: usize,
    pub by_var: Vec<bool>,
    /// All locals: parameters, then the named return value (if any), then declared locals.
    pub locals: Vec<Slot>,
    pub ret: Option<RtType>,
    /// Local index of a named return value.
    pub ret_local: Option<usize>,
    /// The statements; decoded on first read when the routine comes from a compact form (see [`Body`]).
    pub body: Body,
    /// Position of the `procedure` or `trigger` keyword ([`NO_POS`] for a routine without source).
    /// BC counts the line of a call stack frame from this line.
    #[serde(default = "no_pos")]
    pub pos: u32,
    /// Position of the `end` that closes the body: BC shows an event publisher's frame at this
    /// line ([`NO_POS`] without source).
    #[serde(default = "no_pos")]
    pub end_pos: u32,
    /// Position of the `begin` that opens the body (the Code Coverage table lists it as an
    /// `Empty` line); [`NO_POS`] without source.
    #[serde(default = "no_pos")]
    pub begin_pos: u32,
    /// The nearest enclosing section of a trigger that is not at the object's own level: its keyword
    /// in lower case and its first argument (`("action", "PageAction")`, `("dataitem", "Row")`).
    /// BC names such a trigger in a call stack as `"<name> - <trigger>"`.
    #[serde(default)]
    pub container: Option<(String, String)>,
    /// The static type of each expression of the body, in post-order (see [`types`]). Empty: every one is unknown.
    #[serde(default)]
    pub expr_tys: Vec<types::ExprTy>,
    /// The body reads MaxStrLen of a `var` Text or Code parameter (`Text.MaxStrLenOfVarParameter#1`), or hands one on to a
    /// `var` Text or Code parameter of a call: a call hands the routine the declared lengths of its arguments, which no
    /// other call pays for.
    #[serde(default)]
    pub reads_var_max_len: bool,
    /// The source has a `with`: the lowering keeps only its body, so the record expression is in no statement.
    #[serde(default)]
    pub has_with: bool,
    /// The routine is declared `local`.
    #[serde(default)]
    pub local: bool,
    /// The routine is declared `internal`.
    #[serde(default)]
    pub internal: bool,
    /// The parameters its source declares, as far as a caller by name needs them (`ErrorInfo.AddAction`). Also set on a routine that
    /// has no body because nothing reached it or it was refused, whose `params` and `locals` are empty.
    #[serde(default)]
    pub signature: al_builtins::native::Signature,
}

fn no_pos() -> u32 {
    NO_POS
}

impl Routine {
    /// Every source position id of the routine, in a fixed order: its own (`pos`, `begin_pos`, `end_pos`, [`NO_POS`]
    /// left out), then its `Stmt::Pos` markers in statement order. The ids [`Routine::shift_positions`] moves.
    pub fn position_ids(&self) -> Vec<u32> {
        let mut out: Vec<u32> = [self.pos, self.begin_pos, self.end_pos]
            .into_iter()
            .filter(|&p| p != NO_POS)
            .collect();
        collect_stmt_positions(&self.body, &mut out);
        out
    }

    /// Moves every source position id of the routine (its own and its `Stmt::Pos` markers) up by
    /// `by` (wrapping, so a `by` made from a negative distance moves them down): the object was lowered with positions numbered from 0 and now follows `by` positions
    /// of other objects in `Program::positions`. [`NO_POS`] stays.
    pub fn shift_positions(&mut self, by: u32) {
        if self.pos != NO_POS {
            self.pos = self.pos.wrapping_add(by);
        }
        if self.end_pos != NO_POS {
            self.end_pos = self.end_pos.wrapping_add(by);
        }
        if self.begin_pos != NO_POS {
            self.begin_pos = self.begin_pos.wrapping_add(by);
        }
        if self.body.is_loaded() {
            shift_stmts(&mut self.body, by);
        } else {
            self.body
                .fix(std::sync::Arc::new(ShiftPositions(by)))
                .expect("a shift cannot fail");
        }
    }
}

/// [`Routine::shift_positions`] of a body that is not decoded yet.
struct ShiftPositions(u32);

impl BodyFixup for ShiftPositions {
    fn apply(&self, body: &mut Vec<Stmt>) -> Result<(), String> {
        shift_stmts(body, self.0);
        Ok(())
    }
}

/// The `Stmt::Pos` markers of `stmts`, in statement order (the statements [`shift_stmts`] visits).
fn collect_stmt_positions(stmts: &[Stmt], out: &mut Vec<u32>) {
    for s in stmts {
        match s {
            Stmt::Pos(id) => out.push(*id),
            Stmt::If(_, then, otherwise) => {
                collect_stmt_positions(then, out);
                collect_stmt_positions(otherwise, out);
            }
            Stmt::While(_, body) | Stmt::Repeat(body, _) | Stmt::AssertError(body) => collect_stmt_positions(body, out),
            Stmt::For { body, .. } | Stmt::Foreach { body, .. } => collect_stmt_positions(body, out),
            Stmt::Case {
                branches, otherwise, ..
            } => {
                for (_, body) in branches {
                    collect_stmt_positions(body, out);
                }
                collect_stmt_positions(otherwise, out);
            }
            Stmt::Assign(..)
            | Stmt::Expr(_)
            | Stmt::Exit(_)
            | Stmt::Break
            | Stmt::Continue
            | Stmt::Assume(_)
            | Stmt::TddMark(_) => {}
        }
    }
}

pub(crate) fn shift_stmts(stmts: &mut [Stmt], by: u32) {
    for s in stmts {
        match s {
            Stmt::Pos(id) => *id = id.wrapping_add(by),
            Stmt::If(_, then, otherwise) => {
                shift_stmts(then, by);
                shift_stmts(otherwise, by);
            }
            Stmt::While(_, body) | Stmt::Repeat(body, _) | Stmt::AssertError(body) => shift_stmts(body, by),
            Stmt::For { body, .. } | Stmt::Foreach { body, .. } => shift_stmts(body, by),
            Stmt::Case {
                branches, otherwise, ..
            } => {
                for (_, body) in branches {
                    shift_stmts(body, by);
                }
                shift_stmts(otherwise, by);
            }
            Stmt::Assign(..)
            | Stmt::Expr(_)
            | Stmt::Exit(_)
            | Stmt::Break
            | Stmt::Continue
            | Stmt::Assume(_)
            | Stmt::TddMark(_) => {}
        }
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Attribute {
    pub name: String,
    pub args: Vec<Const>,
    /// The attribute as written (`[EventSubscriber(ObjectType::Table, ...)]`), a multiline text literal `@'...'` written as its plain
    /// counterpart (al-syntax `ast::plain_literals`).
    pub text: String,
    /// For an `EventSubscriber` attribute: the object its publisher name names, as the compile resolved it in the subscriber's
    /// file (al-sema `Workspace::subscriber_publisher`). [`PublisherRef::NotSubscriber`] for every other attribute.
    pub publisher: PublisherRef,
}

/// The object an `[EventSubscriber]` names as its publisher, as indexes into `Program::objects`. The event registry (al-vm
/// `events.rs`) binds the subscriber by it.
#[derive(Debug, Clone, PartialEq, Eq, Default, Serialize, Deserialize)]
pub enum PublisherRef {
    /// Not an `EventSubscriber`.
    #[default]
    NotSubscriber,
    /// The publisher argument is not one of the forms the compile reads (`<Kind>::<name>`, `<Kind>::<namespace>.<name>`, or a
    /// bare object id): raising an event of that kind and name of any object is refused.
    Unread,
    /// No object visible from the subscriber's app has the kind and name (or id) it gives: the subscriber is bound to no
    /// object of the program.
    NotVisible,
    /// The one object visible from the subscriber's app that has the kind and name (or id).
    Only(u32),
    /// Several visible objects have the kind and name (`twins`, `object` among them); the subscriber's file names `object`
    /// (corpus:"LT SN Using Tests", corpus:"LT SN Own Ns Tests", corpus:"LT SN Own Using Tests"); for table twins the TableSubscriber
    /// tests of the first two.
    Picked { object: u32, twins: Vec<u32> },
    /// As [`Self::Picked`], in a shape the pin above has none of and only the twin-table cells (corpus PR 2378: table twins) or
    /// the twin access cells (corpus PR 2560: table and codeunit twins) measure: the event of every twin runs through the
    /// assumption `subscriber-publisher-table-twins`.
    PickedAssumed { object: u32, twins: Vec<u32> },
    /// Several visible objects have the kind and name, and the file names none of them by a measured rule: raising the event
    /// of any of them is refused.
    Unpicked(Vec<u32>),
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub enum Const {
    Boolean(bool),
    Integer(i32),
    BigInteger(i64),
    /// Decimal as its exact text, to keep the IR free of float rounding.
    Decimal(String),
    Text(String),
    /// Day number (1 = 0001-01-01), 0 for `0D`.
    Date(i32),
    /// Milliseconds since midnight plus one, 0 for `0T`.
    Time(i64),
    DateTime(i64),
    Option(i32, Vec<String>),
    Enum(u32, i32),
    /// A date formula as written (`1Y`), already checked to be one the runtime can calculate with.
    DateFormula(String),
    /// A Guid (a `const('..')` of a CalcFormula on a Guid field).
    Guid([u8; 16]),
    /// A field reference passed to a record method (`SetRange(Field, ...)`): its position.
    FieldPos(u32),
}

/// Where an assignment writes or a `var` argument points.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub enum Place {
    Local(usize),
    Global(usize),
    /// Global slot `n` of the *base object's instance*, in a routine of a page or report extension
    /// (ADR-023). The lowering emits it nowhere else. The slot is the variable's position in the
    /// base object's globals.
    BaseGlobal(usize),
    /// Global slot `.1` of the instance of page extension `.0` (an object index) on the same open page, in a routine of
    /// another extension of that page: a `protected var` one extension declares and another one names (al-runner issue 6159).
    ExtGlobal(usize, usize),
    /// Global slot `.2` of the instance of table or table extension `.1` (an object index) on the record in place `.0`:
    /// `Other.<protected var>` in a table extension (al-runner issue 6984). The instance is made when the record has none.
    RecGlobal(Box<Place>, usize, usize),
    /// Element of an array place.
    Index(Box<Place>, Vec<Expr>),
    /// Field at position `.1` of the record in place `.0`.
    Field(Box<Place>, usize),
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum BinOp {
    Add,
    Sub,
    Mul,
    Div,
    IntDiv,
    Mod,
    And,
    Or,
    Xor,
    Eq,
    Ne,
    Lt,
    Le,
    Gt,
    Ge,
    /// `=` and `<>` with a `DotNet` operand (ADR-024): a CLR string compares case sensitively
    /// (corpus:"Test DotNet Value Kinds", codeunit 61400,
    /// `IntegerProperties_TakePartInIntegerExpressions_AndStringCompareIsCaseSensitive`);
    /// any other pair of kinds compares as `Eq` and `Ne` do.
    DotNetEq,
    DotNetNe,
    /// `<`, `<=`, `>`, `>=` with a `DotNet` operand: two .NET enum members by number (the same enum), two texts only when
    /// every reading of the order agrees (see `dotnet_order`), anything else as AL does.
    DotNetLt,
    DotNetLe,
    DotNetGt,
    DotNetGe,
}

/// How a settled `DotNet` operand may be used (ADR-024).
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum OperandUse {
    /// Arithmetic and logic: a primitive, and a null `string` as the empty text.
    Value,
    /// `+`, `=`, `<>`: as `Value`, and a .NET enum is its number.
    Enum,
    /// A `Variant` parameter: a primitive, a .NET object or enum as the handle, a null `string`
    /// as the empty Variant.
    Variant,
    /// An argument for a scalar parameter of a builtin: a primitive only. A null is refused
    /// because `StrLen(null string)` raises an error `asserterror` cannot catch.
    Strict,
    /// An operand of `<`, `<=`, `>`, `>=`: a .NET enum stays an enum (the
    /// comparison orders members of one enum by number), a text stays a text.
    Order,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum UnOp {
    Neg,
    Plus,
    Not,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub enum Arg {
    Value(Expr),
    /// Passed to a `var` parameter.
    Ref(Place),
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub enum Expr {
    Const(Const),
    Load(Place),
    Unary(UnOp, Box<Expr>),
    Binary(BinOp, Box<Expr>, Box<Expr>),
    /// `x in [a, b..c]`
    In(Box<Expr>, Vec<SetElem>),
    Ternary(Box<Expr>, Box<Expr>, Box<Expr>),
    /// Implicit or explicit conversion to a slot type.
    Convert(RtType, Box<Expr>),
    /// A procedure of object `object` (index into `Program::objects`) called
    /// on the current instance (`instance` = None) or on a codeunit value.
    /// `try_call`: the target is a `[TryFunction]` whose result is used, so an
    /// error is caught and the call yields `false`.
    Call {
        object: usize,
        routine: usize,
        instance: Option<Box<Expr>>,
        args: Vec<Arg>,
        try_call: bool,
    },
    /// A call through an interface: `receiver` evaluates to the codeunit instance the
    /// interface variable holds, and the call runs the target routine of that
    /// instance's object. `targets` are (object, routine) of every implementation; a codeunit that
    /// runs the interface's default body has `(codeunit, walk::DEFAULT_BODY)`, and the default body
    /// itself is the target `(interface, routine)`.
    InterfaceCall {
        receiver: Box<Expr>,
        targets: Vec<(usize, usize)>,
        args: Vec<Arg>,
    },
    /// The instance of the page or report that the running extension extends (ADR-023). A call
    /// with `instance: Some(BaseInstance)` runs a procedure of the base object on it.
    BaseInstance,
    /// `this` in a codeunit: the running instance as a Codeunit value.
    ThisInstance,
    /// Code that lowers but refuses when it runs, with the reason (a call of a control add-in procedure:
    /// control add-ins are not modelled; a statement that leaves an `asserterror` body, `ASSERT_ERROR_LEAVE`).
    Refused(String),
    /// Code that lowers and raises an AL error with this text and code when it runs (`this.<protected variable of the
    /// base report>` in a reportextension: BC compiles it and raises when it runs).
    Fail {
        message: String,
        code: String,
    },
    /// A call of a procedure of a control add-in (`CurrPage.<usercontrol>.Method(..)`). Outside a client the add-in is never
    /// created: from BC 28 the call raises 'The control add-in on control <control> on page <page> has not been instantiated.'
    /// (code DotNetControlAddInNotCreated); before BC 28 it refuses when it runs (al-version
    /// `Gate::ControlAddInNotInstantiatedErrorFrom28`). The arguments are not evaluated.
    ControlAddInCall {
        control: String,
        page: String,
    },
    /// `value is I` (`cast` false: a Boolean) or `value as I` (`cast` true: the same interface
    /// value) on an interface value. `objects` are the codeunits that implement `I`.
    InterfaceTest {
        value: Box<Expr>,
        objects: Vec<u32>,
        cast: bool,
    },
    /// An enum value cast to an interface: a fresh instance of the codeunit that
    /// implements the interface for the value's ordinal. `by_ordinal` has every declared
    /// ordinal of the enum (extensions included), already resolved through the value's own
    /// `Implementation` and the enum's `DefaultImplementation`; `unknown` is the
    /// `UnknownValueImplementation` for ordinals the enum does not declare. `cast_index`: an ordinal with no value and no
    /// `unknown` raises "Unable to cast enum ... to interface at index I." with this position of the interface in the
    /// enum's `implements` list, not "Enum does not contain value N." (al-sema `lower/enum_lists_both.rs`).
    EnumImpl {
        value: Box<Expr>,
        by_ordinal: Vec<(i32, usize)>,
        unknown: Option<usize>,
        cast_index: Option<u32>,
    },
    /// A control of the test page `page` evaluates to (`TP.Ctl`), by index
    /// into the page's control list (ADR-012).
    Control {
        page: Box<Expr>,
        control: usize,
        /// `CurrPage.<Control>` in the page's own code, not a test page variable: a part that is not visible
        /// is still there for the page's code.
        #[serde(default)]
        runtime: bool,
    },
    /// Field `pos` of the record `base` evaluates to (`GetLocation(Code)."Bin Mandatory"`: a field of a
    /// procedure's result, which is not a place).
    FieldOf(Box<Expr>, usize),
    /// The current row's value of column `column` of a query variable (`Q.Amount`).
    QueryColumn {
        query: Box<Expr>,
        column: usize,
    },
    /// A member of a `DotNet` value (ADR-014). `ty` is the declared alias of the receiver
    /// variable (`None` when the receiver is the result of another DotNet call); a receiver
    /// that holds no object is the static member access of the declared type. Plain variable
    /// arguments are `Arg::Ref` so a by-reference .NET parameter can write them back. The result
    /// has no static type: an assignment wraps it in `DotNetCoerce`.
    DotNet {
        ty: Option<usize>,
        receiver: Option<Box<Expr>>,
        op: DotNetOp,
        args: Vec<Arg>,
    },
    /// `Text[i]` read: the character at the 1-based position `.1` of the text `.0`, as a Char. A
    /// position outside the text is refused when it runs (the error text is not pinned).
    CharAt(Box<Expr>, Box<Expr>),
    /// The element at the indexes `.2` of the array `.0` evaluates to, an array with the dimensions `.1` (`GetValues()[i]`:
    /// an element of a procedure's result, which is not a place).
    IndexOf(Box<Expr>, Vec<u32>, Vec<Expr>),
    /// A DotNet result stored into a slot of this type. The kinds must match exactly (Text and
    /// Code, Integer and BigInteger and Decimal widen); anything else is Unsupported, because
    /// BC's conversion of a .NET result to a differently typed AL variable is not pinned.
    DotNetCoerce(RtType, Box<Expr>),
    /// A `DotNet` value used as an operand (ADR-024): the run-time kind of the value decides what
    /// it is. The kinds the host returns by value pass; the rest depends on the use.
    DotNetOperand(Box<Expr>, OperandUse),
    /// A catalog builtin by overload id (`Record.Insert#2`), with its receiver.
    /// `ret_used`: the result is used, so methods with an optional Boolean
    /// result report failure as `false` instead of raising an error.
    Builtin {
        id: BuiltinId,
        receiver: Option<Box<Arg>>,
        args: Vec<Arg>,
        ret_used: bool,
    },
    /// `--tdd` (ADR-051 decision 4): a call of a procedure that does not exist yet, in a test app. The arguments are
    /// evaluated left to right, as for a call, and the result is the initial value of `ty` (`None`: the call is a
    /// statement and yields nothing). It writes nothing, raises nothing and runs no trigger or event. `stub` is the
    /// signature the report names (`Program::tdd_stubs` lists them all).
    TddStub {
        stub: String,
        args: Vec<Expr>,
        ty: Option<RtType>,
    },
    /// `--tdd` (ADR-051 decision 10): the value of `inner`, written to a stub Text or Code field whose real length is
    /// not known. A text longer than `max` raises `Signal::Unsupported` with `why` instead of a length error.
    TddFit {
        max: u32,
        why: String,
        inner: Box<Expr>,
    },
    /// The value of `inner`; a text longer than `max` raises `Signal::Unsupported` with `why`. Not `--tdd`: a text whose
    /// conversion to a shorter type is not pinned when it would not fit (a conditional expression's false branch).
    FitOrRefuse {
        max: u32,
        why: String,
        inner: Box<Expr>,
    },
    /// The value of `inner`, a load of a variable of the running routine's `var` section, stored into an element of an array
    /// of Options declared without members: the run tells it from the value of another place, which may hold another member
    /// list than its declared one (al-sema `memberless_option_array_assign`, al-vm `var_option::element_store`).
    VarSectionValue(Box<Expr>),
    /// The value of a compound assignment (`+=`, `-=`, `*=`, `/=`) into a Decimal record field: `inner` is the converted
    /// `field op x`. It tells the compound form from the explicit `field := field op x`, an ordinary assignment, whose
    /// range check differs (al-vm `Op::StorePlace` `own`, al-builtins `ops/decimal_overflow/field_range.rs`). Its value is
    /// `inner`'s.
    CompoundFieldValue(Box<Expr>),
}

impl Expr {
    /// The expression without the type conversions the lowering wraps around it (an assigned value, an argument).
    pub fn unconverted(&self) -> &Expr {
        let mut e = self;
        // The compound marker is no conversion but holds the same value: a reader of the shape sees through it.
        while let Expr::Convert(_, inner) | Expr::CompoundFieldValue(inner) = e {
            e = inner;
        }
        e
    }
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub enum SetElem {
    One(Expr),
    Range(Option<Expr>, Option<Expr>),
}

/// The refusal of an `asserterror` body that a statement of its own leaves by exit, break or continue (al-runner issue 8289):
/// no corpus test measures it. The lowering turns an `exit` without a value, a `break` and a `continue` into an
/// `Expr::Refused` with this text, raised only when the run reaches it; the VM refuses an `exit` with a value whose value raised
/// nothing.
pub const ASSERT_ERROR_LEAVE: &str = "an asserterror body left by exit, break or continue: whether the asserterror then raises its own error is not pinned";

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub enum Stmt {
    Assign(Place, Expr),
    Expr(Expr),
    If(Expr, Vec<Stmt>, Vec<Stmt>),
    While(Expr, Vec<Stmt>),
    Repeat(Vec<Stmt>, Expr),
    For {
        var: Place,
        from: Expr,
        to: Expr,
        down: bool,
        body: Vec<Stmt>,
    },
    Foreach {
        var: Place,
        collection: Expr,
        body: Vec<Stmt>,
    },
    Case {
        scrutinee: Expr,
        branches: Vec<(Vec<SetElem>, Vec<Stmt>)>,
        otherwise: Vec<Stmt>,
    },
    Exit(Option<Expr>),
    Break,
    AssertError(Vec<Stmt>),
    /// Marks the statement that follows it in the same list: the VM records the position as the
    /// routine's current one (`Program::positions[id]`). It does nothing else.
    Pos(u32),
    /// The statement that follows runs code that rests on an unprobed assumption of the lowering
    /// (`al_builtins::assumptions`): the VM marks the assumption when this runs and does nothing else.
    Assume(al_builtins::assumptions::Assumption),
    /// `--tdd` (ADR-051 decision 10): the statement that follows reads or writes a stub field, uses a stub enum value or
    /// declares a variable of a stub object (the signature names it, as in `Program::tdd_stubs`). The VM notes the
    /// stub as reached when this runs and does nothing else.
    TddMark(String),
    /// `continue`: skip the rest of the loop body and go on with the next round.
    Continue,
}

#[cfg(test)]
mod tests {
    use super::*;

    fn routine_with(body: Vec<Stmt>, pos: u32) -> Routine {
        Routine {
            name: "R".into(),
            field: None,
            container: None,
            is_trigger: false,
            attributes: vec![],
            params: 0,
            by_var: vec![],
            locals: vec![],
            ret: None,
            ret_local: None,
            pos,
            end_pos: NO_POS,
            begin_pos: NO_POS,
            body: body.into(),
            expr_tys: vec![],
            reads_var_max_len: false,
            has_with: false,
            local: false,
            internal: false,
            signature: Default::default(),
        }
    }

    #[test]
    fn shifting_positions_reaches_every_nested_marker_and_leaves_no_position_alone() {
        let t = Expr::Const(Const::Boolean(true));
        let marked = |id| vec![Stmt::Pos(id), Stmt::Break];
        let mut r = routine_with(
            vec![
                Stmt::Pos(0),
                Stmt::If(t.clone(), marked(1), marked(2)),
                Stmt::While(t.clone(), marked(3)),
                Stmt::Repeat(marked(4), t.clone()),
                Stmt::For {
                    var: Place::Local(0),
                    from: t.clone(),
                    to: t.clone(),
                    down: false,
                    body: marked(5),
                },
                Stmt::Foreach {
                    var: Place::Local(0),
                    collection: t.clone(),
                    body: marked(6),
                },
                Stmt::Case {
                    scrutinee: t.clone(),
                    branches: vec![(vec![], marked(7)), (vec![], marked(8))],
                    otherwise: marked(9),
                },
                Stmt::AssertError(vec![Stmt::If(t.clone(), marked(10), vec![])]),
            ],
            11,
        );
        r.shift_positions(100);
        assert_eq!(r.pos, 111);
        let json = serde_json::to_string(&r.body).unwrap();
        let mut ids: Vec<u32> = json
            .split("{\"Pos\":")
            .skip(1)
            .map(|rest| rest.split('}').next().unwrap().parse().unwrap())
            .collect();
        ids.sort_unstable();
        assert_eq!(ids, (100..=110).collect::<Vec<u32>>());
        let mut none = routine_with(vec![Stmt::Break], NO_POS);
        none.shift_positions(5);
        assert_eq!(none.pos, NO_POS);
    }

    #[test]
    fn program_round_trips_through_serde() {
        let p = Program {
            dotnet_types: vec![DotNetDecl {
                alias: "Convert".into(),
                assembly: "netstandard".into(),
                version: None,
                culture: Some("neutral".into()),
                public_key_token: None,
                type_name: "System.Convert".into(),
            }],
            apps: vec![],
            tdd_stubs: vec!["C: procedure \"P\"()".into()],
            assumes: vec![al_builtins::assumptions::Assumption::MovedTableStubOfDependency],
            assumed_objects: vec![(2, al_builtins::assumptions::Assumption::MovedTableWithoutLiveApp)],
            implied_compile_apps: vec![1],
            table_extension_order: vec![(0, Some(vec![2, 1])), (3, None)],
            enum_value_order: vec![(0, vec![0, 2, 1])],
            sources: vec![],
            positions: Default::default(),
            uncompiled_subscribers: vec![UncompiledSubscriber {
                publisher: Some(0),
                platform: PlatformPublisher::None,
                event: "onafterinsertevent".into(),
                element: String::new(),
                subscriber: "codeunit \"S\"".into(),
            }],
            objects: Objects::from(vec![Object {
                kind: ObjKind::Codeunit,
                uncompiled: false,
                id: Some(50100),
                name: "C".into(),
                globals: vec![Slot::new("G", RtType::Integer)],
                properties: vec![("Subtype".into(), "Test".into())],
                enum_values: vec![],
                enum_captions: vec![],
                enum_captions_ml: vec![],
                table: None,
                rec_slot: None,
                xrec_slot: None,
                page: None,
                app: 0,
                query: None,
                xmlport: None,
                report: None,
                report_ext: None,
                namespace: None,
                extends_id: None,
                layouts: Vec::new(),
                modified_fields: Vec::new(),
                routines: vec![Routine {
                    name: "P".into(),
                    field: None,
                    container: None,
                    is_trigger: false,
                    attributes: vec![Attribute {
                        name: "Test".into(),
                        args: vec![],
                        text: "[Test]".into(),
                        publisher: PublisherRef::NotSubscriber,
                    }],
                    params: 0,
                    by_var: vec![],
                    locals: vec![Slot::new("L", RtType::Text(None))],
                    ret: None,
                    ret_local: None,
                    pos: NO_POS,
                    end_pos: NO_POS,
                    begin_pos: NO_POS,
                    expr_tys: vec![],
                    reads_var_max_len: false,
                    has_with: false,
                    local: false,
                    internal: false,
                    signature: Default::default(),
                    body: vec![
                        Stmt::Pos(0),
                        Stmt::Assign(
                            Place::Global(0),
                            Expr::Binary(
                                BinOp::Add,
                                Box::new(Expr::Const(Const::Integer(1))),
                                Box::new(Expr::Load(Place::Global(0))),
                            ),
                        ),
                        Stmt::Expr(Expr::DotNetCoerce(
                            RtType::Text(None),
                            Box::new(Expr::DotNet {
                                ty: Some(0),
                                receiver: Some(Box::new(Expr::Load(Place::Global(0)))),
                                op: DotNetOp::Call("ToBase64String".into()),
                                args: vec![Arg::Ref(Place::Local(0))],
                            }),
                        )),
                        Stmt::AssertError(vec![Stmt::Expr(Expr::Builtin {
                            id: al_builtins::builtin_id::ids::DIALOG_ERROR_2,
                            receiver: None,
                            args: vec![Arg::Value(Expr::Const(Const::Text("x".into())))],
                            ret_used: false,
                        })]),
                    ]
                    .into(),
                }],
            }]),
        };
        let json = serde_json::to_string(&p).unwrap();
        let back: Program = serde_json::from_str(&json).unwrap();
        assert_eq!(back, p);
    }

    /// ADR-023: the two variants for base-object access serialize like the rest of the IR.
    #[test]
    fn base_access_variants_round_trip() {
        let e = Expr::Call {
            object: 1,
            routine: 2,
            instance: Some(Box::new(Expr::BaseInstance)),
            args: vec![Arg::Ref(Place::Index(
                Box::new(Place::BaseGlobal(3)),
                vec![Expr::Load(Place::BaseGlobal(4))],
            ))],
            try_call: false,
        };
        let json = serde_json::to_string(&e).unwrap();
        let back: Expr = serde_json::from_str(&json).unwrap();
        assert_eq!(back, e);
        let s = Stmt::Assign(Place::BaseGlobal(0), Expr::Const(Const::Integer(1)));
        let back: Stmt = serde_json::from_str(&serde_json::to_string(&s).unwrap()).unwrap();
        assert_eq!(back, s);
    }
}

#[cfg(test)]
mod xliff_tests {
    use super::*;

    #[test]
    fn the_xliff_hash_gives_the_ids_of_issue_5772() {
        for (name, id) in [
            ("HelloLbl", 868_134_460),
            ("ALR Labels", 414_859_830),
            ("ALR Status", 2_458_498_293),
            ("Rel", 2_943_620_325),
            ("Caption", 2_879_900_210),
            ("OptionCaption", 62_802_879),
        ] {
            assert_eq!(xliff_hash(name), id, "{name}");
        }
        assert_eq!(
            format!(
                "{} - {}",
                xliff_part("Codeunit", "ALR Labels"),
                xliff_part("NamedType", "HelloLbl")
            ),
            "Codeunit 414859830 - NamedType 868134460"
        );
    }
}
