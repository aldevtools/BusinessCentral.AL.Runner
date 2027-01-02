//! Behaviour that differs between BC versions, as named facts in one table (ADR-015 3.4).
//!
//! A gate is added only when the per-version oracles pin both sides (the corpus has a
//! `#if BCnnPLUS` guard for it). Code asks [`Target::has`]; it never compares a version.
//! A target newer than every gate gets every behaviour: a new major inherits the newest
//! known behaviour until an oracle case says otherwise.
//!
//! Entry points: `Evidence`, `Gate`, `has`.

use crate::Target;
use crate::inherit::{Key, Resolved, Span, resolve, resolve_for};

/// A corpus citation token (`al-test-cli` `citation.rs`) of the test, or else the object, that holds a `#if BCnnPLUS`
/// guard of the gate. `al-test-cli` `tests/gate_completeness.rs` reads the guard from the file of the named object.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Evidence(pub &'static str);

/// Evidence of [`Gate::BracketedRecordIdNameWithoutNamespaceFrom28`]; constants so `Gate::evidence` stays under its length cap.
const BRACKETED_RECORD_ID_NAME_EVIDENCE: &[Evidence] = &[
    Evidence(r#"corpus:"R7326 RecordId Evaluate 9"/Evaluate9_HandWritten_NamespacePart"#),
    Evidence(r#"corpus:"R7326 RecordId Evaluate 9"/Evaluate9_HandWritten_ResultNotUsed"#),
];

/// Evidence of [`Gate::MediaFieldRefFilterArgumentEvaluateErrorFrom28`].
const MEDIA_FIELDREF_FILTER_ARGUMENT_EVIDENCE: &[Evidence] = &[
    Evidence(r#"corpus:"RRF MediaGuid Tests"/MediaSet_SetFilterAndSetRange_FixedGuidArguments"#),
    Evidence(r#"corpus:"RRF MediaGuid Tests"/MediaSet_Filter_IdOfTheStoredSet"#),
    Evidence(r#"corpus:"RRF MediaGuid Tests"/MediaSet_Filter_IdOfTheItemInTheSet"#),
    Evidence(r#"corpus:"RRF MediaGuid Tests"/Media_SetFilterAndSetRange_FixedGuidArguments"#),
    Evidence(r#"corpus:"RRF MediaGuid Tests"/Media_Filter_IdOfTheStoredMedia"#),
];

/// Evidence of [`Gate::ThreeLineLeavesKeyOnceFrom28`] and [`Gate::ThreeLineLeavesKeyTwiceAgainFrom29`]: two journal lines
/// posted from a worksheet opened with Page.Run log one OnNewRecord and OnAfterGetCurrRecord pair less on BC 28
/// (corpus:"TP R7821V Tests"/TPV7821_TwoLines_PageRun).
const THREE_LINE_LEAVES_KEY_EVIDENCE: &[Evidence] = &[
    Evidence(r#"corpus:"LT RT Uf Tests"/TD_LeavesKey_Line1WithUpdate_ThreeLines"#),
    Evidence(r#"corpus:"LT RT Uf Tests"/TD_LeavesKey_Line1WithUpdate_TwoLines"#),
    Evidence(r#"corpus:"LT Y1 Post Worksheet Tests"/Y1_Post_TwoLines"#),
    Evidence(r#"corpus:"LT Y1 Post Worksheet Tests"/Y1_Post_ThreeLines"#),
    Evidence(r#"corpus:"TP R7821V Tests"/TPV7821_TwoLines_PageRun"#),
];

/// Evidence of [`Gate::Base64TextIsWindows1252From28`]: also `Base64Convert.FromBase64` with `TextEncoding::Windows` and code
/// page 0 (corpus:"B64 FromBase64 Encodings"/FromBase64_Windows_CodePages).
const BASE64_TEXT_IS_WINDOWS_1252_EVIDENCE: &[Evidence] = &[
    Evidence(r#"corpus:"PV Base64 Probe"/ToBase64_Text_WithEncodings"#),
    Evidence(r#"corpus:"PV Base64 Probe"/Base64Url_Forms"#),
    Evidence(r#"corpus:"B64 FromBase64 Encodings"/FromBase64_Windows_CodePages"#),
];

/// Evidence of [`Gate::ExtensionCodeWithoutBaseTableGrantFrom29`].
const EXTENSION_CODE_WITHOUT_BASE_TABLE_GRANT_EVIDENCE: &[Evidence] =
    &[Evidence(r#"corpus:"LT PC Probes"/PC_B_ExtensionCode"#)];

/// Evidence of [`Gate::RecordRefIsDirtyFrom28`].
const RECORD_REF_IS_DIRTY_EVIDENCE: &[Evidence] = &[
    Evidence(r#"corpus:"LT AS GetTable IsDirty""#),
    Evidence(r#"corpus:"LT RecRef IsDirty Edges""#),
];

/// Evidence of [`Gate::ReportSaveAsInherentPermissionsFrom29`]; a constant so `Gate::evidence` stays under its length cap.
const REPORT_SAVE_AS_INHERENT_PERMISSIONS_EVIDENCE: &[Evidence] = &[
    Evidence(r#"corpus:"LT U Property Tests"/Report_RequestPagePermissions_AndInherentPermissions"#),
    // The permission error of Report.SaveAs names TableData 79 Company Information on BC 29, the report's own table below.
    Evidence(r#"corpus:"LT Y24 Perm Object Reads"/Y24_P17_ReportNoRequestPage"#),
];

/// Evidence of [`Gate::ReportSaveAsDataItemIdentity`]; a constant so `Gate::evidence` stays under its length cap.
const REPORT_SAVE_AS_DATA_ITEM_IDENTITY_EVIDENCE: &[Evidence] = &[
    Evidence(r#"corpus:"LT AQ Report Tests"/SystemId_TwoRuns_SameAsRow"#),
    Evidence(r#"corpus:"LT AQ Report Tests"/WordMergeDataItem_SaveAsXml_SameDataSet"#),
    Evidence(r#"corpus:"BC Xml Blob"/Xml_BlobMediaColumns_EmptyAndText"#),
    Evidence(r#"corpus:"BC Xml Blob"/Xml_BlobColumn_CalcFieldsInTrigger"#),
    Evidence(r#"corpus:"BC Xml Blob"/Xml_BlobColumn_BinaryBytes"#),
    Evidence(r#"corpus:"BC Xml Blob"/Xml_MediaColumns_WithContent"#),
    Evidence(r#"corpus:"Probe Report SaveAs Dataset"/SaveAs_Xml_DataItemIdentity_PresenceFollowsTheVersion"#),
    Evidence(r#"corpus:"W3 Dataset Probe"/Rows_ParentsWithoutChildRows"#),
    Evidence(r#"corpus:"W3 Dataset Probe"/Rows_ParentsWithChildRowsAndSiblingItem"#),
    // Data items whose names start with a digit, and a report run under another language and format region (corpus bump to
    // 2d500123). A data item over the virtual table Integer carries the tableId and no systemId.
    Evidence(r#"corpus:"LT DLD Tests"/DLD_SaveAsXml_NamesWithLeadingDigit"#),
    Evidence(r#"corpus:"LT RLN Tests"/RLN_SaveAsVariable_Language2067"#),
    Evidence(r#"corpus:"LT RLN Tests"/RLN_SaveAsStatic_Language2067"#),
    Evidence(r#"corpus:"LT RLN Tests"/RLN_SaveAsVariable_Language2067AndRegionNlBE"#),
    Evidence(r#"corpus:"LT RLN Tests"/RLN_SaveAsVariable_VariableLanguage2067"#),
];

/// Evidence of [`Gate::ReportLayoutListColumnsFrom28`]; a constant so `Gate::evidence` stays under its length cap.
const REPORT_LAYOUT_LIST_COLUMNS_EVIDENCE: &[Evidence] = &[
    Evidence(r#"corpus:"LT UG Report Layout List"/Dump"#),
    Evidence(r#"corpus:"LT UG Report Layout List"/ReportLayoutList_AllColumns_RdlcLayout"#),
    // Report Layout List rows of user-defined layouts: column 18 from BC 28, 19 to 21 from BC 29 (corpus bump to 2d500123).
    Evidence(r#"corpus:"LT UDA Tests"/UDA_GuidName_Word_BlankAppId"#),
    Evidence(r#"corpus:"LT UDA Tests"/UDA_GuidName_Word_AppIdThisAppAndOther"#),
];

/// Evidence of [`Gate::LegacyStatisticsActionGoneFrom29`]; a constant so `Gate::evidence` stays under its length cap.
const LEGACY_STATISTICS_EVIDENCE: &[Evidence] = &[Evidence(r#"corpus:pageextension:"PAG Statistics Anchor""#)];

/// Evidence of [`Gate::NoCodeunitAfterTestRunAfterFailedOnRunFrom29`]: the isolation-probe app, next to the main corpus app.
const NO_CODEUNIT_AFTER_TEST_RUN_EVIDENCE: &[Evidence] = &[
    Evidence(r#"corpus:"LT RP Reader"/AfterOfCodeunitAfterFailedOnRun"#),
    Evidence(r#"corpus:"LT RP Reader B"/AfterOfCodeunitAfterFailedOnRun"#),
];

/// Evidence of [`Gate::PermissionShapeProbesFrom28`]; a constant so `Gate::evidence` stays under its length cap.
const PERMISSION_SHAPE_PROBES_EVIDENCE: &[Evidence] = &[
    Evidence(r#"corpus:"LT Y90 Perm More1"/Y90_Inherent_Procedure"#),
    Evidence(r#"corpus:"LT Y90 Perm OpenPage"/Y90_Open_CaptionAndGrants"#),
    Evidence(r#"corpus:"LT Y90 Perm OpenPage"/Y90_Open_CodeunitStarSystemStarSet"#),
    Evidence(r#"corpus:"LT Y90 Perm Parts"/Y90_Part_ExactA"#),
    Evidence(r#"corpus:"LT Y90 Perm Parts"/Y90_Part_ExactB"#),
];

/// Evidence of [`Gate::FullyQualifiedNameRunAndOpenFrom28`]; a constant so `Gate::evidence` stays under its length cap.
const FULLY_QUALIFIED_NAME_RUN_EVIDENCE: &[Evidence] = &[
    Evidence(r#"corpus:"LT CU Write Tx Tests"/CodeunitRun_ByName"#),
    Evidence(r#"corpus:"LT BJ Fqn Page Run Tests""#),
    Evidence(r#"corpus:"LT T Fqn Tests""#),
    Evidence(r#"corpus:"LT Y74 Fqn Run Tests""#),
    Evidence(r#"corpus:"LT Y89 Fq Run Tests""#),
];

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Gate {
    /// A FlowField Sum or Average over an `Integer` source into a `BigInteger` FlowField is
    /// accepted (and the reverse). Before, it is refused with "The following fields must have
    /// the same type".
    FlowFieldSumIntegerIntoBigInteger,
    /// Min and max FlowFields over `SystemRowVersion` are refused when calculated. Before, they
    /// calculate.
    FlowFieldMinMaxOverRowVersionRefused,
    /// Looking up the `SUPER` or `SECURITY` Metadata Permission Set under any App ID finds the
    /// null-App-ID row. Before, the lookup keys on the App ID. Not consumed yet: the
    /// permission provider is not implemented.
    SuperPermissionSetIgnoresAppId,
    /// The header of the dataset XML that `Report.SaveAs(..., ReportFormat::Xml, ...)` writes has a
    /// `ReportCaption` element after `ReportName` and, after `Minute`, the company information
    /// block. Before, it has neither.
    ReportSaveAsXmlHeaderHasCompanyBlock,
    /// Every `DataItem` element of the dataset XML that `Report.SaveAs` writes carries
    /// ` tableId="<table id>" systemId="<guid>"` after its name. Before BC 28 it carries neither
    /// (27.5 absent, 28.5 and 29.0 present; BC 28.0 to 28.4 were not measured).
    ReportSaveAsDataItemIdentity,
    /// The platform table "Feature Key" has another list of rows from BC 28: the corpus asserts the 27.x list (16 rows)
    /// only below BC 28 (`#if not BC28PLUS`, corpus:"Probe Field Len Feature Key"); above, only that the table
    /// has rows. Not consumed yet (see `feature_key_rows_known`).
    FeatureKeyListChangedFrom28,
    /// Column 15 of the Permission table ("AL Object Name") is Text[100] from BC 29, Text[30] before
    /// (corpus:"W6 Permission Columns", corpus bump 9). Not consumed yet.
    PermissionObjectNameLongerFrom29,
    /// A query aggregate (Sum, Average, Min, Max) over a BigInteger column is accepted from BC 29
    /// (corpus:"W7 Query Aggregates", corpus bump 9). Consumed by the query engine: a BigInteger Sum that
    /// overflows raises `CalculationOverflow:Sql` from BC 29 and is refused before.
    QueryAggregateOverBigInteger,
    /// Typing the key of a card after a line was entered in its list part raises an error that cannot be caught on BC 27
    /// (an uncatchable CLR exception), so the corpus probe exists only from BC 28
    /// (corpus:"LT DL Tests", corpus bump 23). Not consumed yet.
    PartLineBeforeHostKeyFrom28,
    /// `RecordRef.IsDirty` exists from BC 28; the corpus probe is compiled only from BC 28
    /// (corpus:"LT RecRef IsDirty Edges", corpus bump 22). Not consumed yet.
    RecordRefIsDirtyFrom28,
    /// `Evaluate` of a RecordId text whose brackets hold a table name without its namespace (`[R7003Row]: 7`) reads that table
    /// from BC 28; BC 27 reads no table (corpus:"R7326 RecordId Evaluate 9"/Evaluate9_HandWritten_NamespacePart, corpus:"R7326 RecordId Evaluate 9"/Evaluate9_HandWritten_ResultNotUsed, corpus bump 1111a). Consumed
    /// by al-vm recordid_table_name.rs.
    BracketedRecordIdNameWithoutNamespaceFrom28,
    /// `FieldRef.SetFilter` with a placeholder argument and `FieldRef.SetRange` on a Media or MediaSet field raise `The value
    /// "<Guid>" can't be evaluated into type MediaSet.` (Evaluate:Argument) from BC 28 and `Invalid Conversion. Source:
    /// NavVariant, Destination: NavMediaSet.` (Argument) on BC 27 (corpus:"RRF MediaGuid Tests",
    /// corpus bump 1111a). Consumed by al-vm fieldref_media_filter.rs.
    MediaFieldRefFilterArgumentEvaluateErrorFrom28,
    /// `GetLastErrorText(true)` after a Find of an empty table (`table is empty`, `does not exist` of `Find('=')`) is probed
    /// only from BC 28: the corpus test is guarded with `#if BC28PLUS` (errors/last-error/
    /// corpus:"LT FND Find Flag"/FindOnEmptyTable_ExcludeFlag). BC 27 keeps the refusal.
    EmptyTableFindExcludeFlagFrom28,
    /// The platform table "Custom Report Layout" (table 2000000233) has two more columns from BC 29,
    /// "Header Part Name" and "Theme Part Name" (Text[300]); before, it ends at "App ID"
    /// (corpus:"LT PT Cloud Tables", corpus bump 22). Not consumed yet.
    ReportLayoutSelectionPartNamesFrom29,
    /// The report metadata properties `DefaultHeaderFooterPartName` and `DefaultThemePartName` exist from BC 29 (runtime 18.0,
    /// empty by default); before they are absent (corpus:"LT Y Report Props Tests", corpus bump 25). Not consumed yet.
    ReportPartNamePropertiesFrom29,
    /// A request page extension also runs `OnAfterGetCurrRecord` when a report request page opens, from BC 28 (corpus:"LT AB Tests", corpus bump 26). Not consumed yet.
    RequestPageExtensionRecordTriggerOrderFrom28,
    /// `FieldRef.Value` set from an Option text that is not a value: the Evaluate error from BC 28, `The type NavOption is unknown.` before (corpus:"LT U Cds Option Tests", corpus bump 26; corpus:"Test FieldRef Value"/FieldRef_Value_TextIntoBooleanDateGuidOption).
    OptionFieldRefSetEvaluateErrorFrom28,
    /// `FieldRef.Validate` of an Enum field given the caption of a member that is no member name: the Evaluate error of an Option
    /// (`The value "<text>" can't be evaluated into type Option.`, code Evaluate:Format) from BC 28, `The type NavOption is unknown.`
    /// (NotSupportedType) before (corpus:"LT Y49 FieldRef Text"/FrEnum_RoundTripEvaluate). Consumed by al-vm `fieldref_validate.rs`.
    EnumFieldRefValidateCaptionEvaluateErrorFrom28,
    /// `FieldRef.Value` set from a text that is no number on an Integer, BigInteger or Decimal field: the Evaluate error
    /// (code Evaluate:Format) from BC 28, `The type Nav<Type> is unknown.` (NotSupportedType) before. The split of the same
    /// error for an Option field is pinned (corpus:"LT U Cds Option Tests"/OptionOrdinalValues_FieldRef_Filters); for numbers it is
    /// pinned by corpus:"Test FieldRef Value"/FieldRef_Value_TextIntoInteger_ErrorText and corpus:"Test FieldRef Value"/FieldRef_Value_TextIntoNumberTypes.
    /// Also consumed by `fieldref_value_into_temporal` (al-builtins): a `FieldRef.Value` of a measured value read into a Date, Time or
    /// DateTime slot gives the Evaluate error of its text from BC 28 (assumption fieldref-value-temporal-error, corpus PRs 1511 and 1522).
    /// And by `temporal_into_number` (al-builtins): a DateTime `FieldRef.Value` into an Option gives the Evaluate error of its
    /// Format text from BC 28, the Int32 conversion error on BC 27 (assumption fieldref-value-temporal-into-number, corpus PR
    /// 1629, FvcTemporalIntoNumberPlaces.al:536, :608). And by `integer_into_date_field` (al-builtins): `FieldRef.Value(X)`
    /// and `FieldRef.Value := X` of the Integer 0, 1 or 31 on a Normal Date field in a used TryFunction or under asserterror
    /// give the date-format error from BC 28 (assumption fieldref-value-integer-into-date, corpus PRs 1979, 2084, 2021, 1629 and 1984,
    /// FvcIntegerIntoDateRecordStates.al:152-374, :455-681 at e8d2b4d5, FvcIntegerIntoDateSteps.al:65-607 at 9cc33b52,
    /// FvcTemporalIntoNumberPlaces.al:832-938, FvcIntegerIntoDateAssertError.al:68-293).
    FieldRefTextNumberEvaluateErrorFrom28,
    /// `Evaluate(FieldRef, Text)` into a Guid field with its result used, on a text that is no Guid: it answers false and leaves
    /// the field on every version; BC 28 and 29 also clear the last error, BC 27 keeps the InvalidGuidFormat error
    /// (corpus:"LT N582 Eval FieldRef"/N582_Evaluate_FieldRef_Guid_ResultUsedAndFormat9, corpus PR 1120). Not consumed yet.
    GuidFieldRefEvaluateFalseClearsLastErrorFrom28,
    /// `AL:MetadataNotFound` for an unknown report id names the calling test codeunit from BC 28, and `Test Runner - Mgt.` before (corpus:"LT T Validate Layout Tests", corpus bump 26; the layout members and DefaultLayout in corpus:"LT SM LytInit Tests"). Not consumed yet.
    MetadataNotFoundNamesTheCallerFrom28,
    /// The fully qualified name overloads of Report.Run, Page.Run and RecordRef.Open exist from BC 28 (runtime 17.0); the test file is compiled from BC 28 on (corpus:"LT T Fqn Tests", corpus:"LT T Fqn Suspects", corpus bump 26). Not consumed yet.
    FullyQualifiedNameRunAndOpenFrom28,
    /// Setting a field whose control add-in was not created raises `NSValidationFailed:DotNetControlAddInNotCreated` from BC 28 (corpus:"LT AC ControlAddIn", corpus bump 26). Consumed by al-vm `control_add_in.rs`: every call of a control add-in procedure raises the not-instantiated error from BC 28 and refuses before.
    ControlAddInNotInstantiatedErrorFrom28,
    /// `JsonObject.SelectTokens` and `JsonArray.SelectTokens` into a List of [JsonToken] need app runtime 17: the test file is
    /// compiled from BC 28 on, and BC 27 refuses the methods at compile time (corpus:"LT S Array SelectTokens", corpus:"LT S Object SelectTokens",
    /// corpus bump 27). Not consumed yet.
    JsonSelectTokensListFrom28,
    /// `Environment Information.IsPreview` and `IsEarlyPreview` exist from System Application 28: the test is compiled from
    /// BC 28 on, BC 27.5 refuses the methods at compile time (AL0132), and a container is on no preview ring
    /// (corpus:"PV Environment Probe"/TryPreview, corpus:"PV Environment Probe"/EnvironmentInformation_PreviewRings, corpus PR 1211). Not consumed yet.
    EnvironmentPreviewRingsFrom28,
    /// The platform's FieldClass option has a fourth member, KeyFieldReference (ordinal 3), from BC 28: `Evaluate` of `3` into a
    /// FieldClass gives it and the error of a rejected text lists it (corpus:"LT SO Eval FieldClass"/Numbers,
    /// corpus:"LT SO Eval FieldClass"/StatementErrors, corpus:"LT SO Eval FieldClass"/Format9, corpus PR 1219). Before, `3` is rejected and the list ends at FlowFilter. Consumed by `al_builtins::system_option_eval`.
    FieldClassKeyFieldReferenceFrom28,
    /// The system table Windows Language has 212 rows from BC 29 (208 before) on the Linux CI containers before bc-linux image
    /// 1a121fc6 (corpus:"LT AG Win Lang", corpus bump 26). Not consumed yet.
    WindowsLanguageRowsFrom29,
    /// The report dataset header has the CompanyAddressLine1..8 elements from BC 29 (corpus:"LT AH Dataset Header", corpus bump 26). Not consumed yet.
    DatasetHeaderCompanyAddressLinesFrom29,
    /// `Report.SaveAs` of a report with inherent permissions is refused with `DB:ClientReadDenied` from BC 29 (corpus:"LT U Property Tests", corpus bump 26). Not consumed yet.
    ReportSaveAsInherentPermissionsFrom29,
    /// Attributes on procedures and variables including the Obsolete state RequiredPending exist from BC 29 (corpus:"LT AC Attributes", corpus bump 26). Not consumed yet.
    ObsoleteRequiredPendingAttributeFrom29,
    /// ModuleInfo.ContextSensitiveHelpUrl, EULA, Help, PrivacyStatement and the NavApp resource overloads with an AppId exist from BC 29 (corpus:"LT AC ModuleInfo Help", corpus:"LT AC NavApp Resources", corpus bump 26). Not consumed yet.
    ModuleInfoAndNavAppResourceMethodsFrom29,
    /// DataSourceContext and TestHandlerContext exist from BC 29 (permissions/ACContexts.al, corpus bump 26). Not consumed yet.
    DataSourceAndTestHandlerContextFrom29,
    /// The System Application's MCP configuration (MCP Utilities, the MCP Config Card) exists from BC 29; the probe codeunit is
    /// compiled only from BC 29 (the file header of corpus:"LT Y71 MCP Config Card"). Not consumed yet.
    McpConfigurationFrom29,
    /// The IsolatedStorage.Get overloads with an IsolationLevel exist from BC 29 (corpus:"LT AC IsoStorage IsoLevel", corpus bump 26). Not consumed yet.
    IsolatedStorageIsolationLevelOverloadsFrom29,
    /// `Record.IsDirty()` exists from BC 29 (corpus:"LT AC Record Is Dirty", corpus bump 26). Not consumed yet.
    RecordIsDirtyFrom29,
    /// `Get` with a Text argument for an Integer key: the Evaluate error `The value "..." can't be evaluated into type Integer.`
    /// (code `Evaluate:Format`) from BC 28; before, `The type NavInteger is unknown.` (corpus:"LT GT Get Text",
    /// corpus bump 22). Not consumed yet.
    GetTextArgumentEvaluateErrorFrom28,
    /// A BigInteger can be assigned to an Enum variable from BC 29 (an Option variable accepts it in every version).
    /// Before, it is refused with AL0122 (corpus:"LT BigInt To Option", corpus bump 20; must-not-compile
    /// case 0451). The conversion matrix holds its BigInteger and Enum pairs back the same way (types/operators-expressions/,
    /// Y31ConvCd.al, Y31ConvCmp.al, Y31ConvCv.al, Y31ConvSus.al). Not consumed yet.
    BigIntegerToEnumVariableFrom29,
    /// `Base64Convert.FromBase64` of text that is not Base64 raises from BC 28 (corpus:"PV Base64 Probe", corpus bump 9).
    /// Not consumed yet.
    FromBase64InvalidTextRaises,
    /// BC 29 pins the first bytes of an exported Media (corpus:"W7 Media Probes"/ExportStream_OfAnImportedPicture, an observation only BC 29 makes). Every major
    /// re-encodes an imported PNG to 99 bytes (corpus:"W7 Media Probes"/ExportStream_OfAnImportedPicture, corpus bump 34; before bc-linux #161 the Linux image gave the
    /// imported bytes back on 29). Not consumed: Media.ExportStream refuses a look at the exported bytes on every major.
    MediaExportFirstBytesProbedFrom29,
    /// The platform metadata tables (All Obj, All Obj with Caption, Field, Key, Table and Codeunit Metadata) list other
    /// columns and rows from BC 29 (metadata/W6*.al, corpus bump 9). Consumed by `RecordRef.FieldExist(2000000005)`
    /// (al-vm refs.rs) and by the four user-name system fields of the Field table at 2000000005-8 (al-vm platform/fields.rs,
    /// corpus:"W6 System Field Stamps"/UserNameSystemFields_NormalAndTemporaryRecord); a record does not hold them, so RecordRef.Field on one is refused.
    PlatformMetadataColumnsFrom29,
    /// A text assigned to a TableFilter field through `FieldRef.Value` raises the Evaluate error `The value "..." can't be
    /// evaluated into type TableFilter.` (code Evaluate:Argument) from BC 28, `The supplied value is not valid.` (code Argument)
    /// before (corpus:"W4 Platform Tests" TableFilterField_SetFromText, TableFilterEvaluate_StoredValue). Consumed by
    /// `FieldRef.Value` (al-vm refs.rs).
    TableFilterEvaluateError,
    /// The conversion and argument error texts of BC 27.5 and later (`The value "x" can't be evaluated into type Integer.`)
    /// differ from those of BC 27.0 and 27.3 (`The type NavInteger is unknown.`, `Invalid Conversion. Source: NavChar, ...`).
    /// The corpus compiles those tests from the BC 28 symbols on (`#if BC28PLUS`), so BC 27.5 is not covered either, and only the
    /// BC 28 and 29 values are pinned. corpus:"LT HtT Headers Basic", corpus:"LT HtT Headers Errors", corpus:"LT HtT Headers Secret" also pins the code of a blank header name per major (27 Format,
    /// 28 Argument, 29 Format). corpus:"LT BE Enum SetValue Tests" pins both sides for a Text in a Variant on an Enum or Option TestPage
    /// control (27.5 `The type NavOption is unknown.`, NotSupportedType): consumed by `al-vm` pages/controls.rs. Corpus bump
    /// 1111a pins the same split for a TestPage SetValue on an Option control with a blank member caption
    /// (corpus:"PNL Blank Member Captions"/BlankMember_NoCaption_ValueAndSetValueInputs) and on a request page Option field of a global record
    /// (corpus:"RPT RpOpt Tests"/RequestPage_OptionFieldOfGlobalRecord_SetValueMemberNames).
    ConversionErrorTextsFrom28,
    /// A test codeunit that runs a `List of [Interface ...]` is compiled only for BC 29: on BC 27 the server's generated C# does not
    /// compile and on BC 28 no result comes back (corpus:"LT OjT Interface Coll", corpus bump 10). Corpus bump 30 adds
    /// `List of [Interface ...]`.AddRange and a `Dictionary of [..., Interface ...]` (corpus:"LT CS Collections"/InterfaceList_AddRange,
    /// the file header of corpus:"LT CS Dict Interface"), compiled only from BC 29 for the same reason. Not consumed yet.
    InterfaceListCodeunitFrom29,
    /// Default interface methods (an interface member with a body) exist from app runtime 18.0 (BC 29); BC 27 and 28 refuse the
    /// body at compile time (must-not-compile case 0325), so the test file is compiled only from BC 29
    /// (the file header of corpus:"LT CW Default Methods", corpus bump 30). Not consumed yet.
    DefaultInterfaceMethodsFrom29,
    /// Probed values that are the same on BC 28 and 29 and differ on BC 27 (the laptop writer's probes-needed files, corpus
    /// bump 11): the date control shorthands, metadata table rows and keys, report dataset rows and names, the SystemRowVersion
    /// aggregates, Media import with three arguments. Each guarded test names its fact; split into one gate per fact when the
    /// runtime implements it. Corpus bumps 31 and 32 add two tests held on Linux that assert only from BC 28, because BC 27.5
    /// through the TestRunnerHub ends them with CallbackNotAllowed: the control add-in error of a test page
    /// (corpus:"LT AO TestPage Probes"/AddinProcedureFromAction) and the Reporting Triggers events of Report.Run/RunModal/Execute
    /// (corpus:"LT V Platform Event Tests"/PW_RaisedEvents_RunRunModal). Corpus bump 37 pins the corpus database's General Ledger Setup: its
    /// Additional Reporting Currency is EUR from BC 28 and blank on BC 27 (corpus:"LT QD CaptionClass Areas"/QF_GLSetup_CorpusRow,
    /// QF_GLSetup_CorpusRow). Corpus bump 1110b: assigning text to an Option FieldRef.Value raises NotSupportedType on BC 27
    /// and an Evaluate:Format error from BC 28 (corpus:"LT OB Field"/OptionBlank_FS_Field_Evaluate). Corpus bump 1110c: FieldRef.SetFilter errors on an Integer, Blob and other
    /// fields word the failing value differently on BC 27 (corpus:"LT FRM Numeric Tests"/Filter_Int_Args,
    /// corpus:"LT FRF Filter Empty Text"/FieldRef_SetFilter_EmptyQuotesOnBlob). Corpus bump 1111b: a card edited and left open at the end of a
    /// test, whose OnClosePage asks a Confirm nobody handles, fails that test on BC 27 and not from BC 28
    /// (corpus:"CEM TestPage Close Tests"/Card_LeftOpenAtTestEnd_ClosePageConfirmUnhandled_Write). Corpus bump to 2d500123: Query.SetRange of a Date column from a
    /// text that is no date raises another error on BC 27 (corpus:"LT QMN Tests"/QMN_SetRangeAfterRead_ValueThatDoesNotConvert).
    /// Not consumed yet.
    ProbedValuesDifferFrom28,
    /// A BigInteger literal in a Boolean control expression (`Enabled = 0L <> Rec.Big`) compiles on the client and runs.
    /// Before, the page fails to open ("Error compiling dynamic control expression ... Not a valid number."); the runtime
    /// refuses the page there, because the error text's index rule is not pinned.
    BigIntegerLiteralInControlExpressionFrom28,
    /// Probed values that are the same on BC 29 and differ on BC 27 and 28 (corpus bump 11): BLOB length after a fresh Get, the
    /// BigInteger/Integer FlowField type mismatch, the report dataset header bytes and lines and a second SaveAs on one variable,
    /// Report/Field metadata rows, Media import, BigInteger into an Enum field. Corpus bump 30 adds the RDLC Pdf output tests,
    /// asserted only below BC 29 (`#if not BC29PLUS`): the BC 29 Linux container has no renderer, which is not BC behavior
    /// (the file header of corpus:"LT AM Rdlc Output Tests"). Corpus bump 34 lifts the RDLC holds of
    /// corpus:"LT CI Report Run Leads", which then has no guard left. Corpus bump 36 asserts the control add-in
    /// error of corpus:"LT F3 Addin Calls"/Addin_PageOpened_OnOpenPageCallsProcedure, corpus:"LT F3 Addin Calls"/Addin_PageVariableNeverOpened_Calls only from BC 29, the one major checked on Windows; BC 27
    /// and 28 stay held on Linux there (BC 27.5 gives a client callback error, corpus:"LT F3 Addin Calls"/Addin_PageOpened_OnOpenPageCallsProcedure). From BC 29 the Max FlowField of an Enum
    /// field into an Option field formats as the Option member (or the number the Option lacks), BC 27 and 28 as the Enum member
    /// (corpus:"LT Y20 FLOpt Lookup"/Y20_Max_EnumIntoOption_Result; consumed by al-vm
    /// flowfields.rs). The System Application enum "Agent Metadata Provider" has the value "Personal Agent" from BC 29
    /// (corpus:"LT Y35 Agent Api Runner"/OnRun, a dependency app's source). From BC 29 the "not set up" error of the Key
    /// Vault client has the code `DotNetInvoke:InvalidOperation`, `DotNetInvoke:` before (al-language-onprem-dotnet/
    /// corpus:"LT Y58 Azure Key Vault"/KeyVault_NoProvider, corpus master 7330f181, not pinned yet; consumed by al-vm dotnet/key_vault.rs;
    /// its evidence row is added when the corpus pin holds the file). The texts of the format regions en-GB, da-DK, nl-NL, es-ES,
    /// sv-SE and nb-NO (a one-digit day, a Time, an hour below 10, a negative amount, the long date) are asserted from BC 29 only;
    /// BC 27 and 28 hold `Observer.Discard()` (corpus:"BD Region Tests"/BdProperty_Gb_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Fr_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Jp_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Zz_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Dk_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Us_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Nl_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Ch_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_It_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Es_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_Se_DatasetAndFormat, corpus:"BD Region Tests"/BdProperty_No_DatasetAndFormat; consumed by al-builtins
    /// format/region.rs). The Media row of an app's baseline JPEG logo has the Mime Type `image/jpeg` from BC 29 and `image/png`
    /// on BC 27.5 and 28.5 (corpus:"LT US App Logo Jpeg"/UsLogo_Jpeg_AppE; consumed by al-vm platform/apps.rs).
    /// The Html a Word layout converts to names the converter's version: Aspose.Words 26.10.0 on BC 27.5 and 28.5, 26.8.0 on
    /// BC 29 (the file header of corpus:"RX Html Widen Tests"); the runtime does not consume that fact.
    ProbedValuesDifferFrom29,
    /// `Base64Convert.ToBase64` of a Text with `TextEncoding::Windows` or `MSDos` and no code page gives the code page 1252
    /// bytes from BC 28 (`äöü` is `5Pb8`); before, the UTF-8 bytes (`w6TDtsO8`) (corpus:"PV Base64 Probe", corpus bump 13).
    Base64TextIsWindows1252From28,
    /// The `TestField` error text for a Guid value has braces around the expected value from BC 28 (`must be equal to
    /// '{1111...}'`); BC 27 writes it without braces. A Byte value is written as a number on BC 27. The corpus guards the
    /// typed-value tests with `#if BC28PLUS` (record/testfield/, corpus bump 17). Not consumed yet.
    TestFieldTypedValueTexts,
    /// `File.Download` with no client to receive the file (an OnPrem test run) is probed only from BC 28: the guarded test
    /// compiles on 28 and later and has no BC 27 counterpart (corpus:"LT Q File Probes"/Download_NoClient_ReturnAndToFile, corpus bump 24).
    /// Not consumed yet; the test is refused by the runtime today.
    FileDownloadWithoutClientFrom28,
    /// The permission shape probes of writer Y90 (a page trigger or an Execute call that reaches an object granted by name,
    /// the exact Part lookups) are tests on BC 28 and later only: on BC 27 the Linux container disagrees with Windows 27.5, a
    /// Linux suspect, so the corpus keeps them as comments there (`#if BC28PLUS`, permissions/permission-sets/). Not
    /// consumed: the runtime has no BC 27 value to give them.
    PermissionShapeProbesFrom28,
    /// `HttpHeaders.Add` with a name of blanks raises `InvalidHeader:Format` from BC 29 and `InvalidHeader:Argument` on BC 28
    /// (corpus:"LT HtT Headers Errors"/InvalidNames).
    HttpBlankHeaderNameIsFormatFrom29,
    /// The header name rules of `HttpHeaders.Add` are probed from BC 28: the test is `#if BC28PLUS` (corpus:"LT HtT Headers Errors"/InvalidNames).
    HttpHeaderNameRulesProbedFrom28,
    /// A query with `ReadState = ReadCommitted` needs app runtime 18.0, so it compiles from BC 29 only; `ReadShared` compiles on
    /// 27.5, 28.5 and 29.0 (the file header of corpus:"Probe Query ReadState", the BC29PLUS guards). Not consumed yet.
    QueryReadCommittedFrom29,
    /// `DataTransfer.AddDestinationFilter` needs app runtime 17: the corpus tests are compiled from BC 28 on and BC 27 refuses the
    /// method at compile time (corpus:"LT AS DataTransfer DestFilter", corpus:"LT AS DT Install Read", corpus:"LT AS DT Installer", corpus:"LT UM Cu Install"; must-not-compile
    /// case 0365; corpus bump 28). Not consumed yet.
    DataTransferAddDestinationFilterFrom28,
    /// A `case` over a Time with a `0T:` label runs from BC 29; on BC 28.5 the server's generated C# for the codeunit does not compile
    /// (types/TestCaseContracts.al:391-416, corpus bump 28). Not consumed yet.
    CaseTimeZeroLabelFrom29,
    /// A count FlowField whose filter links a BigInteger source field to an Integer field (`Big = field(Id)`) counts from BC 29;
    /// before, CalcFields raises `The following fields must have the same type` (`DB:TypeMisMatch`)
    /// (corpus:"LT BM FlowField Conversions"/BM_CalcFormula_BigIntegerFilterFromInteger, corpus bump 28).
    FlowFieldCountFilterBigIntegerFromIntegerFrom29,
    /// `Format` of a Decimal field with `AutoFormatType = 1` (an amount) rounds to 2 decimals from BC 28, under the default format
    /// and under `<Standard Format,2>` and format number 2 or 9; BC 27 writes every digit
    /// (corpus:"LT AT Precision Std Format 2"/QS_AutoFormatFields_EnUs, corpus:"LT AT Precision Std Format 2"/QS_AutoFormatFields_DeDe; corpus bump 49). Consumed by
    /// `al-builtins` `format_decimal_field` through `FormatCtx::format_gate`, for a type 1 field without AutoFormatExpression, and
    /// by `al-vm` `column_formatter.rs`: the `decimalformatter` of a report column over a type 1 field with DecimalPlaces 0:3 is
    /// `#,##0.00` from BC 28 and `#,##0.###` on BC 27 (corpus:"LT RCF Tests"/RCF_AutoFormatColumns_AndOptionCaptions).
    AutoFormatAmountFieldRoundsFrom28,
    /// Microsoft's test runner leaves six frames below the test procedure in the full call stack text on BC 27.5 and none from
    /// BC 28 (corpus:"LT AG Cs Holder"/ExpectedRunnerFrames, corpus bump e01709f4). Corpus bump 1110c adds the per-frame pins
    /// (corpus:"LT RF Callstack Frames Plain"/CallstackRunnerFrames_Plain_Test_session). Consumed by `al-testrun` runtime/run.rs `runner_frames`.
    CallStackRunnerFramesGoneFrom28,
    /// The corpus CI runs a test codeunit without handlers and with TestPermissions = Disabled through BC's TestRunnerHub
    /// from BC 28, under the codeunit's `RequiredTestIsolation`; every other one, and on BC 27 every one, under runner
    /// 130450 (Codeunit isolation). A difference of the
    /// CI's harness, not of the platform (codeunits/run-onrun/QuCommitIsolation.al:10-16, 36-39; the BC28PLUS
    /// guards of codeunits/run-onrun/RqIsolationModes.al mark the same difference, :38-41). Consumed by
    /// `al-test-cli` (`RunOptions::required_isolation`). The same harness difference keeps the Test Runner app's frames out of
    /// `NavApp.GetCallerCallstackModuleInfos()` from BC 28 on, so corpus:"LT SS Caller Modules" runs on BC 27 only
    /// (`#if not BC28PLUS`, the file header of corpus:"LT SS Caller Modules").
    TestRunnerHubRequiredIsolationFrom28,
    /// The License Permission row of a page object at the top of the object range (2000000000 and 2000000001) has execute
    /// permission only from BC 28 (permissions/permission-sets/SsLicensePermissionObjects.al:106-109, :114-117, `#if BC28PLUS`). Consumed by the License Permission provider (al-vm platform/host_tables.rs).
    /// Pages 2000000002 and 2000000004 narrow the same way from BC 28 (corpus:"LT Y4 LicPerm System"/SystemRange_Page,
    /// corpus:"LT Y4 LicPerm System"/SystemRange_Page).
    LicensePermissionTopRangePageFrom28,
    /// A page control bound to an Option field of another record variable of the page shows the field's OptionCaption from BC 29
    /// (Windows and the Linux CI legs); BC 27 and 28 show the member names on the Linux CI legs only, a Linux suspect whose Windows
    /// check is queued (the file header of corpus:"LT SA OR Tests", the BC29PLUS guards). Consumed by `al-vm`
    /// pages/format.rs `control_format`: before 29 such a control is refused.
    OtherRecordOptionCaptionFrom29,
    /// Corpus bump 61 pinned that `MediaSet.ImportFile` of a .jpg file holding a JPEG keeps the file's bytes on BC 29 and BC 27
    /// and 28 re-encode it. Corpus bump 62 dropped that assertion (Windows BC 29.0 re-encodes it, the Linux image keeps it; corpus
    /// issue 723), so `MediaSet.ExportFile` no longer consumes this gate. Its one consumer is the registered assumption
    /// `media-exportstream-jfif-dpi-jpeg-kept` (al-builtins media.rs, a Windows BC 29.0 probe); the evidence is the BC 29 guard of
    /// the same file for the export of an imported media (corpus:"LT S Media Files"/RD_Media_ImportFile_Docx). To remove once that probe lands in the corpus.
    JpegMediaSetKeptFrom29,
    /// From BC 29 the .NET trace of an error raised in a procedure of another codeunit that an OnRun calls has a
    /// `ValueTaskExtensions.ManualResetValueTaskSource`1.GetResult(Int16 token)` frame between the two codeunits; BC 27.5 and 28.5
    /// do not (corpus:"LT AZ Lek Tests"/ToString_OtherCodeunit). Consumed by `al-vm`
    /// dotnet/last_error.rs `exception_text`.
    ExceptionTraceValueTaskFrameFrom29,
    /// The .NET runtime of the service tier is .NET 10 from BC 29, .NET 8 before: the error for a service-tier object assigned
    /// to a `[RunOnClient]` variable names `System.Private.CoreLib, Version=10.0.0.0` on BC 29 and `Version=8.0.0.0` on BC 27.5
    /// and 28.5 (al-language-onprem-dotnet/dotnet/runonclient/BgRunOnClient.al:443-447,
    /// Y16_RunOnClient_AssignBetweenClientAndServerVariables). Consumed by `al-vm` dotnet/mod.rs `run_on_client_assign`.
    DotNetRuntime10From29,
    /// Base Application's `Sales Order List` and `Sales Invoice` pages have no `Statistics` action from BC 29 (replaced by
    /// `SalesOrderStatistics` and `SalesStatistics`): a page extension anchored on it and a TestPage member that names it
    /// do not compile there (corpus:pageextension:"PAG Statistics Anchor", must-not-compile cases 2971
    /// and 2972, corpus PR 1152). An app difference the compile of Microsoft's source shows; not consumed.
    LegacyStatisticsActionGoneFrom29,
    /// A test runner codeunit's OnAfterTestRun for the test codeunit itself (FunctionName '') is not called after the test
    /// codeunit's OnRun failed on BC 29; BC 27.5 and 28.5 call it with IsSuccess false (corpus
    /// tests/al-language-isolation-probe/src/RpReader.Codeunit.al:119-125 and :195-202, probe runners 61330 and 61331,
    /// Windows nightly). Consumed by `al-testrun` runtime/al_runner.rs `Steps::around_codeunit`.
    NoCodeunitAfterTestRunAfterFailedOnRunFrom29,
    /// A list action that deletes two or three worksheet lines of a filtered page and leaves Rec on a key no row has runs
    /// OnNewRecord and OnAfterGetCurrRecord once on BC 28, twice on BC 27 and from BC 29 (pages/lt-outside-worksheet-2/
    /// corpus:"LT RT Uf Tests"/TD_LeavesKey_Line1WithUpdate_ThreeLines, guarded `#if BC28PLUS and not BC29PLUS`; two lines:
    /// the same file's corpus:"LT RT Uf Tests"/TD_LeavesKey_Line1WithUpdate_TwoLines and corpus:"LT Y1 Post Worksheet Tests"/Y1_Post_TwoLines, corpus:"LT Y1 Post Worksheet Tests"/Y1_Post_ThreeLines,
    /// al-runner issue 6292). BC 28
    /// only: [`Gate::ThreeLineLeavesKeyTwiceAgainFrom29`] ends it. Consumed by `al-vm` pages/post_left_new_line.rs (the
    /// `rec_moved_other` settle of a list action; there also for two rows on the new-row line,
    /// corpus:"TP R7821V Tests"/TPV7821_TwoLines_PageRun).
    ThreeLineLeavesKeyOnceFrom28,
    /// A move (Next, Previous, First, Last, GoToKey) of a plain list onto a row that a deletion by code took from the table
    /// since the list read it: BC 27 re-reads the rows around the row the cursor stands on and stays there; BC 28 answers the
    /// failed move with a read of the cursor row, then (Previous, First, Last) goes on to the next live row in the direction
    /// (corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_NextOntoDeleted, corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_PreviousOntoDeleted, corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_FirstOntoDeleted, corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_LastOntoDeleted, corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_GoToKeyDeleted, corpus:"LT Y80 Gone Row Tests"/Y80_Moved_NoNew_NextOntoDeleted, corpus:"LT Y80 Gone Row Tests"/Y80_Moved_NoNew_PreviousOntoDeleted, corpus:"LT Y80 Gone Row Tests"/Y80_Moved_NoNew_FirstOntoDeleted, corpus:"LT Y80 Gone Row Tests"/Y80_Moved_NoNew_LastOntoDeleted, corpus:"LT Y80 Gone Row Tests"/Y80_Moved_NoNew_GoToKeyDeleted, the `#elif BC28PLUS` branches of the Y80_Moved_All_* and
    /// Y80_Moved_NoNew_* tests). BC 28 only: [`Gate::MovedOntoDeletedRefreshesAgainFrom29`] ends it. Consumed by `al-vm`
    /// pages/moved_onto_deleted.rs.
    MovedOntoDeletedStaysFrom28,
    /// The end of [`Gate::MovedOntoDeletedStaysFrom28`]: from BC 29 the rows are re-read as on BC 27
    /// (corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_NextOntoDeleted). Consumed with it.
    MovedOntoDeletedRefreshesAgainFrom29,
    /// From BC 28 a TestPage read of `Value()` on a page-extension control whose source is a bare quoted name of a
    /// table-extension field (`field("LT WD Profile"; "LT WD Profile Code")`, no `Rec.`) raises TestFieldNotFound; on BC 27
    /// it raises no error (corpus:"LT WD Bare Quoted Field"/WD_BareNameExt_ValueReadError, guarded `#if BC28PLUS`,
    /// al-runner issue 6314). Consumed by `al-vm` pages/controls.rs.
    ExtControlBareQuotedSourceNotFoundFrom28,
    /// The end of [`Gate::ThreeLineLeavesKeyOnceFrom28`]: from BC 29 the triggers run twice again, as on BC 27
    /// (corpus:"LT RT Uf Tests"/TD_LeavesKey_Line1WithUpdate_ThreeLines). Consumed with it.
    ThreeLineLeavesKeyTwiceAgainFrom29,
    /// The platform table "Report Layout List" lists the column "Layout Status" from BC 28, and "Layout Subtype",
    /// "HeaderFooterPart" and "ThemePart" from BC 29 (metadata/platform-tables/UgReportLayoutList.al:116-123,
    /// 150-157, corpus master 21a41286). Not consumed yet: ReportLayoutList_AllColumns_* are refused on every major.
    ReportLayoutListColumnsFrom28,
    /// In a list in a secondary key whose OnDrillDown turned MarkedOnly on, First and Next without an outside refresh give
    /// `true/1/1` and `false/1/1` on BC 28, and `true/2/2` and `true/1/1` on BC 27 and from BC 29 (pages/lt-y15/
    /// corpus:"LT Y15 SK Reapply Tests"/Y15_SK_MovesWithoutRefresh, checked on Windows BC 28.5). BC 28 only:
    /// [`Gate::MarkedSecondaryKeyMovesAgainFrom29`] ends it. Not consumed yet: the test is refused on every major.
    MarkedSecondaryKeyMovesFrom28,
    /// The end of [`Gate::MarkedSecondaryKeyMovesFrom28`]: from BC 29 the moves give the BC 27 values again
    /// (corpus:"LT Y15 SK Reapply Tests"/Y15_SK_MovesWithoutRefresh). Not consumed yet.
    MarkedSecondaryKeyMovesAgainFrom29,
    /// After an action of a list with OnAfterGetRecord and OnAfterGetCurrRecord filtered the view down to no row and called
    /// CurrPage.Update, OnAfterGetRecord runs for every other row of the old view on BC 28, and once, for the row before the
    /// current one, on BC 27 and from BC 29 (corpus:"PAG ActEmpty Tests"/Action_NoRowsLeft_UpdateFalse_Moves,
    /// corpus:"PAG ActEmpty Tests"/Action_NoRowsLeft_FromLaterRow_UpdateFalse, guarded `#if BC28PLUS and not BC29PLUS`; al-runner issue 6945). BC 28
    /// only: [`Gate::EmptyActionViewOneRowAgainFrom29`] ends it. Consumed by `al-vm` pages/empty_after_action.rs
    /// (`empty_view_after_action`).
    EmptyActionViewEveryRowFrom28,
    /// The end of [`Gate::EmptyActionViewEveryRowFrom28`]: from BC 29 OnAfterGetRecord runs once again, as on BC 27
    /// (corpus:"PAG ActEmpty Tests"/Action_NoRowsLeft_UpdateFalse_Moves). Consumed with it.
    EmptyActionViewOneRowAgainFrom29,
    /// The SystemId of a row of the platform table Field is the Guid made of 2000000041, the table number and the field number
    /// from BC 28; on BC 27 it is the null Guid for every row, and `GetBySystemId` of the null Guid finds the row of table 3,
    /// field 1 (corpus:"LT Y2 Field Row SystemId", guarded `#if BC28PLUS`). Consumed by `al-vm`
    /// platform/fields.rs.
    FieldRowSystemIdFrom28,
    /// From BC 29 the `Permissions` property of a table is no object grant of the code of its table extensions (the OnInsert
    /// trigger, a procedure of the extension); on BC 27 and 28 it is (corpus:"LT PC Probes"/PC_B_ExtensionCode,
    /// 333, 339, 349, 364, 370, the `#if BC29PLUS` guards of PC_B_ExtensionCode for b13, b14, b17, b18, b23, b24, b27 and b28). Consumed by `al-vm`
    /// permissions/permission_probed/extension_code.rs.
    ExtensionCodeWithoutBaseTableGrantFrom29,
}

impl Gate {
    pub const ALL: &'static [Gate] = &[
        Gate::AutoFormatAmountFieldRoundsFrom28,
        Gate::CallStackRunnerFramesGoneFrom28,
        Gate::FlowFieldCountFilterBigIntegerFromIntegerFrom29,
        Gate::CaseTimeZeroLabelFrom29,
        Gate::DataTransferAddDestinationFilterFrom28,
        Gate::FlowFieldSumIntegerIntoBigInteger,
        Gate::FlowFieldMinMaxOverRowVersionRefused,
        Gate::SuperPermissionSetIgnoresAppId,
        Gate::ReportSaveAsXmlHeaderHasCompanyBlock,
        Gate::ReportSaveAsDataItemIdentity,
        Gate::FeatureKeyListChangedFrom28,
        Gate::PermissionObjectNameLongerFrom29,
        Gate::QueryAggregateOverBigInteger,
        Gate::PartLineBeforeHostKeyFrom28,
        Gate::RecordRefIsDirtyFrom28,
        Gate::BracketedRecordIdNameWithoutNamespaceFrom28,
        Gate::MediaFieldRefFilterArgumentEvaluateErrorFrom28,
        Gate::EmptyTableFindExcludeFlagFrom28,
        Gate::FieldRowSystemIdFrom28,
        Gate::ThreeLineLeavesKeyOnceFrom28,
        Gate::MovedOntoDeletedStaysFrom28,
        Gate::MovedOntoDeletedRefreshesAgainFrom29,
        Gate::ExtControlBareQuotedSourceNotFoundFrom28,
        Gate::ReportLayoutListColumnsFrom28,
        Gate::MarkedSecondaryKeyMovesFrom28,
        Gate::MarkedSecondaryKeyMovesAgainFrom29,
        Gate::EmptyActionViewEveryRowFrom28,
        Gate::EmptyActionViewOneRowAgainFrom29,
        Gate::ThreeLineLeavesKeyTwiceAgainFrom29,
        Gate::ReportLayoutSelectionPartNamesFrom29,
        Gate::ReportPartNamePropertiesFrom29,
        Gate::GetTextArgumentEvaluateErrorFrom28,
        Gate::RequestPageExtensionRecordTriggerOrderFrom28,
        Gate::OptionFieldRefSetEvaluateErrorFrom28,
        Gate::EnumFieldRefValidateCaptionEvaluateErrorFrom28,
        Gate::FieldRefTextNumberEvaluateErrorFrom28,
        Gate::GuidFieldRefEvaluateFalseClearsLastErrorFrom28,
        Gate::MetadataNotFoundNamesTheCallerFrom28,
        Gate::FullyQualifiedNameRunAndOpenFrom28,
        Gate::ControlAddInNotInstantiatedErrorFrom28,
        Gate::JsonSelectTokensListFrom28,
        Gate::EnvironmentPreviewRingsFrom28,
        Gate::FieldClassKeyFieldReferenceFrom28,
        Gate::WindowsLanguageRowsFrom29,
        Gate::DatasetHeaderCompanyAddressLinesFrom29,
        Gate::ReportSaveAsInherentPermissionsFrom29,
        Gate::ObsoleteRequiredPendingAttributeFrom29,
        Gate::ModuleInfoAndNavAppResourceMethodsFrom29,
        Gate::DataSourceAndTestHandlerContextFrom29,
        Gate::McpConfigurationFrom29,
        Gate::IsolatedStorageIsolationLevelOverloadsFrom29,
        Gate::RecordIsDirtyFrom29,
        Gate::BigIntegerToEnumVariableFrom29,
        Gate::FromBase64InvalidTextRaises,
        Gate::MediaExportFirstBytesProbedFrom29,
        Gate::PlatformMetadataColumnsFrom29,
        Gate::TableFilterEvaluateError,
        Gate::ConversionErrorTextsFrom28,
        Gate::InterfaceListCodeunitFrom29,
        Gate::DefaultInterfaceMethodsFrom29,
        Gate::ProbedValuesDifferFrom28,
        Gate::BigIntegerLiteralInControlExpressionFrom28,
        Gate::ProbedValuesDifferFrom29,
        Gate::Base64TextIsWindows1252From28,
        Gate::TestFieldTypedValueTexts,
        Gate::FileDownloadWithoutClientFrom28,
        Gate::PermissionShapeProbesFrom28,
        Gate::HttpBlankHeaderNameIsFormatFrom29,
        Gate::HttpHeaderNameRulesProbedFrom28,
        Gate::QueryReadCommittedFrom29,
        Gate::TestRunnerHubRequiredIsolationFrom28,
        Gate::LicensePermissionTopRangePageFrom28,
        Gate::OtherRecordOptionCaptionFrom29,
        Gate::JpegMediaSetKeptFrom29,
        Gate::ExceptionTraceValueTaskFrameFrom29,
        Gate::DotNetRuntime10From29,
        Gate::LegacyStatisticsActionGoneFrom29,
        Gate::NoCodeunitAfterTestRunAfterFailedOnRunFrom29,
        Gate::ExtensionCodeWithoutBaseTableGrantFrom29,
    ];

    /// The first BC major with the new behaviour.
    pub fn since_bc(self) -> u16 {
        match self {
            Gate::FlowFieldSumIntegerIntoBigInteger
            | Gate::FlowFieldMinMaxOverRowVersionRefused
            | Gate::SuperPermissionSetIgnoresAppId
            | Gate::ReportSaveAsXmlHeaderHasCompanyBlock
            | Gate::PermissionObjectNameLongerFrom29
            | Gate::QueryAggregateOverBigInteger
            | Gate::ReportLayoutSelectionPartNamesFrom29
            | Gate::ReportPartNamePropertiesFrom29
            | Gate::BigIntegerToEnumVariableFrom29
            | Gate::MediaExportFirstBytesProbedFrom29
            | Gate::PlatformMetadataColumnsFrom29
            | Gate::InterfaceListCodeunitFrom29
            | Gate::DefaultInterfaceMethodsFrom29
            | Gate::QueryReadCommittedFrom29
            | Gate::ProbedValuesDifferFrom29
            | Gate::WindowsLanguageRowsFrom29
            | Gate::DatasetHeaderCompanyAddressLinesFrom29
            | Gate::ReportSaveAsInherentPermissionsFrom29
            | Gate::ObsoleteRequiredPendingAttributeFrom29
            | Gate::ModuleInfoAndNavAppResourceMethodsFrom29
            | Gate::DataSourceAndTestHandlerContextFrom29
            | Gate::McpConfigurationFrom29
            | Gate::IsolatedStorageIsolationLevelOverloadsFrom29
            | Gate::RecordIsDirtyFrom29
            | Gate::CaseTimeZeroLabelFrom29
            | Gate::FlowFieldCountFilterBigIntegerFromIntegerFrom29
            | Gate::HttpBlankHeaderNameIsFormatFrom29
            | Gate::OtherRecordOptionCaptionFrom29
            | Gate::JpegMediaSetKeptFrom29
            | Gate::ThreeLineLeavesKeyTwiceAgainFrom29
            | Gate::MovedOntoDeletedRefreshesAgainFrom29
            | Gate::MarkedSecondaryKeyMovesAgainFrom29
            | Gate::EmptyActionViewOneRowAgainFrom29
            | Gate::ExceptionTraceValueTaskFrameFrom29
            | Gate::DotNetRuntime10From29
            | Gate::LegacyStatisticsActionGoneFrom29
            | Gate::NoCodeunitAfterTestRunAfterFailedOnRunFrom29
            | Gate::ExtensionCodeWithoutBaseTableGrantFrom29 => 29,
            Gate::ReportSaveAsDataItemIdentity
            | Gate::FeatureKeyListChangedFrom28
            | Gate::FromBase64InvalidTextRaises
            | Gate::TableFilterEvaluateError
            | Gate::ConversionErrorTextsFrom28
            | Gate::ProbedValuesDifferFrom28
            | Gate::BigIntegerLiteralInControlExpressionFrom28
            | Gate::Base64TextIsWindows1252From28
            | Gate::TestFieldTypedValueTexts
            | Gate::FileDownloadWithoutClientFrom28
            | Gate::PermissionShapeProbesFrom28
            | Gate::GetTextArgumentEvaluateErrorFrom28
            | Gate::RecordRefIsDirtyFrom28
            | Gate::BracketedRecordIdNameWithoutNamespaceFrom28
            | Gate::MediaFieldRefFilterArgumentEvaluateErrorFrom28
            | Gate::ThreeLineLeavesKeyOnceFrom28
            | Gate::MovedOntoDeletedStaysFrom28
            | Gate::ExtControlBareQuotedSourceNotFoundFrom28
            | Gate::EmptyTableFindExcludeFlagFrom28
            | Gate::FieldRowSystemIdFrom28
            | Gate::PartLineBeforeHostKeyFrom28
            | Gate::RequestPageExtensionRecordTriggerOrderFrom28
            | Gate::OptionFieldRefSetEvaluateErrorFrom28
            | Gate::EnumFieldRefValidateCaptionEvaluateErrorFrom28
            | Gate::FieldRefTextNumberEvaluateErrorFrom28
            | Gate::GuidFieldRefEvaluateFalseClearsLastErrorFrom28
            | Gate::MetadataNotFoundNamesTheCallerFrom28
            | Gate::FullyQualifiedNameRunAndOpenFrom28
            | Gate::ControlAddInNotInstantiatedErrorFrom28
            | Gate::JsonSelectTokensListFrom28
            | Gate::EnvironmentPreviewRingsFrom28
            | Gate::FieldClassKeyFieldReferenceFrom28
            | Gate::DataTransferAddDestinationFilterFrom28
            | Gate::HttpHeaderNameRulesProbedFrom28
            | Gate::AutoFormatAmountFieldRoundsFrom28
            | Gate::CallStackRunnerFramesGoneFrom28
            | Gate::TestRunnerHubRequiredIsolationFrom28
            | Gate::LicensePermissionTopRangePageFrom28
            | Gate::ReportLayoutListColumnsFrom28
            | Gate::MarkedSecondaryKeyMovesFrom28
            | Gate::EmptyActionViewEveryRowFrom28 => 28,
        }
    }

    /// The corpus guards that pin both sides.
    pub fn evidence(self) -> &'static [Evidence] {
        match self {
            Gate::AutoFormatAmountFieldRoundsFrom28
            | Gate::DotNetRuntime10From29
            | Gate::ExceptionTraceValueTaskFrameFrom29
            | Gate::OptionFieldRefSetEvaluateErrorFrom28
            | Gate::EnumFieldRefValidateCaptionEvaluateErrorFrom28
            | Gate::FieldRefTextNumberEvaluateErrorFrom28
            | Gate::JsonSelectTokensListFrom28
            | Gate::EnvironmentPreviewRingsFrom28
            | Gate::FieldClassKeyFieldReferenceFrom28
            | Gate::MovedOntoDeletedStaysFrom28
            | Gate::MovedOntoDeletedRefreshesAgainFrom29
            | Gate::PlatformMetadataColumnsFrom29
            | Gate::DefaultInterfaceMethodsFrom29
            | Gate::GuidFieldRefEvaluateFalseClearsLastErrorFrom28
            | Gate::OtherRecordOptionCaptionFrom29
            | Gate::EmptyActionViewEveryRowFrom28
            | Gate::EmptyActionViewOneRowAgainFrom29
            | Gate::ReportSaveAsXmlHeaderHasCompanyBlock => self.evidence_of_first_gates(),
            Gate::CallStackRunnerFramesGoneFrom28 => &[
                Evidence(r#"corpus:"LT AG Cs Holder"/ExpectedRunnerFrames"#),
                Evidence(r#"corpus:"LT RF Callstack Frames Plain"/CallstackRunnerFrames_Plain_Test_session"#),
                Evidence(r#"corpus:"LT RF Callstack Frames Plain"/CallstackRunnerFrames_Plain_Test_collected"#),
                Evidence(r#"corpus:"LT RF Callstack Frames Plain"/CallstackRunnerFrames_Plain_Test_lasttry"#),
                Evidence(r#"corpus:"LT RF Callstack Frames Plain"/CallstackRunnerFrames_Plain_Test_lastassert"#),
                Evidence(r#"corpus:"LT RF Callstack Frames Plain"/CallstackRunnerFrames_Plain_Run_session"#),
                Evidence(r#"corpus:"LT RF Callstack Frames Plain"/CallstackRunnerFrames_Plain_Run_collected"#),
                Evidence(r#"corpus:"LT RF Callstack Frames Plain"/CallstackRunnerFrames_Plain_Run_lasttry"#),
                Evidence(r#"corpus:"LT RF Callstack Frames Plain"/CallstackRunnerFrames_Plain_Run_lastassert"#),
                Evidence(r#"corpus:"LT RF Callstack Helper"/RunnerVersionPrefix"#),
            ],
            Gate::JpegMediaSetKeptFrom29 => &[Evidence(r#"corpus:"LT S Media Files"/RD_Media_ImportFile_Docx"#)],
            Gate::FlowFieldCountFilterBigIntegerFromIntegerFrom29 => &[
                Evidence(r#"corpus:table:"LT BM FF Host""#),
                Evidence(r#"corpus:"LT BM FlowField Conversions"/CountIntByBig"#),
                Evidence(r#"corpus:"LT BM FlowField Conversions"/TryCalc"#),
                Evidence(r#"corpus:"LT BM FlowField Conversions"/BM_CalcFormula_IntegerFilterFromBigInteger"#),
                Evidence(r#"corpus:"LT BM FlowField Conversions"/BM_CalcFormula_BigIntegerFilterFromInteger"#),
            ],
            Gate::CaseTimeZeroLabelFrom29 => &[Evidence(r#"corpus:"Test Case Contracts"/BN_Case_ZeroLiterals"#)],
            Gate::DataTransferAddDestinationFilterFrom28 => &[
                Evidence(r#"corpus:"LT AS DataTransfer DestFilter""#),
                Evidence(r#"corpus:"LT AS DT Install Read"/Install_CopyFields_Join_DestinationFilter"#),
                Evidence(r#"corpus:"LT AS DT Installer"/OnInstallAppPerCompany"#),
                Evidence(r#"corpus:"LT AS DT Installer"/TryCopyFieldsSameTable"#),
            ],
            Gate::FlowFieldSumIntegerIntoBigInteger => &[
                Evidence(r#"corpus:"CFM Validation Tests"/Record_CalcFields_Sum_IntegerSourceIntoBigInteger_Throws"#),
                Evidence(r#"corpus:"PA CalcFields Contracts"/CalcFields_BigIntegerIntoInteger"#),
                Evidence(r#"corpus:table:"W4 CF Head""#),
            ],
            Gate::FlowFieldMinMaxOverRowVersionRefused => &[
                Evidence(r#"corpus:"CFSF Tests"/Record_CalcFields_AggregatesSystemRowVersion"#),
                Evidence(r#"corpus:"CFSF Tests"/Record_CalcFields_SystemRowVersionNarrowedBySystemIdArm"#),
                Evidence(r#"corpus:"W4 CalcFields Tests"/SystemRowVersion_MinMax"#),
            ],
            Gate::SuperPermissionSetIgnoresAppId => &[Evidence(
                r#"corpus:"Test Metadata Perm. Set"/MetadataPermissionSet_AppIdIsPartOfThePrimaryKey"#,
            )],
            Gate::PermissionObjectNameLongerFrom29 => &[Evidence(
                r#"corpus:"W6 Permission Columns"/Permission_Column11_SecurityFilter"#,
            )],
            Gate::BigIntegerToEnumVariableFrom29 => &[
                Evidence(r#"corpus:"LT Y31 Cd Enum"/Enum_BigInteger"#),
                Evidence(r#"corpus:"LT Y31 Cd Enum"/Try2"#),
                Evidence(r#"corpus:"LT Y31 Cmp BigInteger"/BigInteger_Enum"#),
                Evidence(r#"corpus:"LT Y31 Cmp BigInteger"/BigInteger_EnumImpl"#),
                Evidence(r#"corpus:"LT Y31 Cmp BigInteger"/Try21"#),
                Evidence(r#"corpus:"LT Y31 Cmp BigInteger"/Try22"#),
                Evidence(r#"corpus:"LT Y31 Cv BigInteger"/BigInteger_To_Enum"#),
                Evidence(r#"corpus:"LT Y31 Cv BigInteger"/BigInteger_To_EnumImpl"#),
                Evidence(r#"corpus:"LT Y31 Cv BigInteger"/BigInteger_To_FEnum"#),
                Evidence(r#"corpus:"LT Y31 Cv BigInteger"/Try26"#),
                Evidence(r#"corpus:"LT Y31 Sus 7""#),
                Evidence(r#"corpus:"LT Y31 Sus 2""#),
                Evidence(r#"corpus:"LT Y31 Sus 3""#),
                Evidence(r#"corpus:"LT Y31 Sus 4""#),
                Evidence(r#"corpus:"LT AU Edge Tests"/TryBigToEnum"#),
                Evidence(r#"corpus:"LT BigInt To Option""#),
                Evidence(r#"corpus:enum:"LT QO Ord Enum""#),
                Evidence(r#"corpus:table:"LT QO Ord Row""#),
                Evidence(r#"corpus:"LT BigInt To Option"/Option_FromBigInteger_InRangeAndLacking"#),
            ],
            Gate::ReportLayoutSelectionPartNamesFrom29 => &[
                Evidence(r#"corpus:"LT AW Layout Tests"/LayoutList_ExcelSheetsTrue"#),
                Evidence(r#"corpus:"LT AW Layout Tests"/LayoutList_ExcelSheetsFalse"#),
                Evidence(r#"corpus:"LT AW Layout Tests"/LayoutList_ExcelSheetsOmittedNoCaption"#),
                Evidence(r#"corpus:"LT AW Layout Tests"/LayoutList_ObsoletePending"#),
                Evidence(r#"corpus:"LT AW Layout Tests"/LayoutList_Captioned"#),
                Evidence(r#"corpus:"LT AQ Report Tests"/ExcelLayout_Legacy_DefaultAndLayoutList"#),
                Evidence(r#"corpus:"LT AQ Report Tests"/Layout_NoSubtype_DefaultAndLayoutList"#),
                Evidence(r#"corpus:"LT PT Cloud Tables"/TenantReportLayoutSelection_InsertModifyDelete"#),
            ],
            Gate::GetTextArgumentEvaluateErrorFrom28 => &[
                Evidence(r#"corpus:"LT AS Get Text Key"/IntKey_Letter"#),
                Evidence(r#"corpus:"LT AS Get Text Key"/IntKey_Empty"#),
                Evidence(r#"corpus:"LT AS Get Text Key"/BigKey_Letter"#),
                Evidence(r#"corpus:"LT AS Get Text Key"/BigKey_Empty"#),
                Evidence(r#"corpus:"LT GT Get Text"/Get_TextForIntegerKey"#),
                Evidence(r#"corpus:"LT GT Get Text"/Get_TextVariableDirect"#),
            ],
            Gate::FieldRowSystemIdFrom28 => &[
                Evidence(r#"corpus:"LT Y2 Field Row SystemId"/FieldRow_SystemId_TableBelow65536"#),
                Evidence(r#"corpus:"LT Y2 Field Row SystemId"/FieldRow_SystemId_BaseApplicationTable"#),
                Evidence(r#"corpus:"LT Y2 Field Row SystemId"/FieldRow_SystemId_TableExtensionFields"#),
                Evidence(r#"corpus:"LT Y2 Field Row SystemId"/FieldRow_SystemId_SystemFieldRows"#),
                Evidence(r#"corpus:"LT Y2 Field Row SystemId"/FieldRow_SystemId_SystemTable"#),
                Evidence(r#"corpus:"LT Y2 Field Row SystemId"/FieldRow_SystemId_FilterAndGetBySystemId"#),
            ],
            Gate::EmptyTableFindExcludeFlagFrom28 => {
                &[Evidence(r#"corpus:"LT FND Find Flag"/FindOnEmptyTable_ExcludeFlag"#)]
            }
            Gate::ReportLayoutListColumnsFrom28 => REPORT_LAYOUT_LIST_COLUMNS_EVIDENCE,
            Gate::MarkedSecondaryKeyMovesFrom28 | Gate::MarkedSecondaryKeyMovesAgainFrom29 => &[Evidence(
                r#"corpus:"LT Y15 SK Reapply Tests"/Y15_SK_MovesWithoutRefresh"#,
            )],
            Gate::ThreeLineLeavesKeyOnceFrom28 | Gate::ThreeLineLeavesKeyTwiceAgainFrom29 => {
                THREE_LINE_LEAVES_KEY_EVIDENCE
            }
            Gate::BracketedRecordIdNameWithoutNamespaceFrom28 => BRACKETED_RECORD_ID_NAME_EVIDENCE,
            Gate::MediaFieldRefFilterArgumentEvaluateErrorFrom28 => MEDIA_FIELDREF_FILTER_ARGUMENT_EVIDENCE,
            Gate::RecordRefIsDirtyFrom28 => RECORD_REF_IS_DIRTY_EVIDENCE,
            Gate::ReportPartNamePropertiesFrom29 => &[
                Evidence(r#"corpus:report:"LT BA NoSub Default Parts""#),
                Evidence(r#"corpus:"LT BA Layout NoSubtype"/BaLayoutNoSubtype_WordAndRdlc"#),
                Evidence(r#"corpus:"LT BA Layout NoSubtype"/BaLayoutNoSubtype_WithReportDefaultParts"#),
                Evidence(r#"corpus:"LT AQ Parts Tests""#),
                Evidence(r#"corpus:"LT Y Report Props Tests"/FormatRegion_DeDE_XmlAndFormat"#),
                Evidence(r#"corpus:"LT Y Report Props Tests"/FormatRegion_EnGB_XmlAndFormat"#),
                Evidence(r#"corpus:"LT Y Report Props Tests"/FormatRegion_FrFR_XmlAndFormat"#),
                Evidence(r#"corpus:"LT Y Report Props Tests"/FormatRegion_JaJP_XmlAndFormat"#),
                Evidence(r#"corpus:"LT Y Report Props Tests"/FormatRegion_NotSet_XmlAndFormat"#),
                Evidence(r#"corpus:"LT Y Report Props Tests"/FormatRegion_UnknownRegion_XmlOrError"#),
                Evidence(r#"corpus:"LT Y Report Props Tests"/Props_Metadata_PaperSourcesExternalImagesMultiSheet"#),
                Evidence(r#"corpus:"LT Y Report Props Tests"/ExcelLayoutMultipleDataSheets_Multi_Workbook"#),
                Evidence(r#"corpus:"LT Y Report Props Tests"/ExcelLayoutMultipleDataSheets_Single_Workbook"#),
                Evidence(r#"corpus:"LT Y Report Props Tests"/ExcelLayoutMultipleDataSheets_Unset_Workbook"#),
                Evidence(r#"corpus:"LT Y Report Props Tests"/AdditionalSearchTermsML_Report_CompilesAndRuns"#),
                Evidence(r#"corpus:"LT Y Request Page Tests"/RequestPageReports_MetadataRows"#),
                Evidence(r#"corpus:"LT Y Report Ext Tests"/ReportExtension_RDLCLayout_IsSelectedAndUsed"#),
                Evidence(r#"corpus:"LT Y Report Ext Tests"/ReportExtension_WordLayout_IsSelectedAndUsed"#),
                Evidence(r#"corpus:"LT Y Report Ext Tests"/ReportExtension_ExcelLayout_IsSelectedAndUsed"#),
                Evidence(r#"corpus:"LT Y Report Parts Tests""#),
            ],
            Gate::RequestPageExtensionRecordTriggerOrderFrom28 => &[Evidence(
                r#"corpus:"LT AB Tests"/ReqPagePlainReportOkWithExtensionTriggers"#,
            )],
            Gate::MetadataNotFoundNamesTheCallerFrom28 => &[
                Evidence(r#"corpus:"LT T Validate Layout Tests"/Validate_Static_UnknownReport_Errors"#),
                // The layout members and DefaultLayout for a missing report id, called from the test method.
                Evidence(r#"corpus:"LT SM LytInit Tests"/MissingId_RdlcLayout_FromTestMethod"#),
                Evidence(r#"corpus:"LT SM LytInit Tests"/MissingId_WordLayout_FromTestMethod"#),
                Evidence(r#"corpus:"LT SM LytInit Tests"/MissingId_ExcelLayout_FromTestMethod"#),
                Evidence(r#"corpus:"LT SM LytInit Tests"/MissingId_DefaultLayout_FromTestMethod"#),
            ],
            Gate::FullyQualifiedNameRunAndOpenFrom28 => FULLY_QUALIFIED_NAME_RUN_EVIDENCE,
            Gate::ControlAddInNotInstantiatedErrorFrom28 => &[Evidence(
                r#"corpus:"LT AC ControlAddIn"/AC_ControlAddIn_ProcedureCallFromFieldTrigger"#,
            )],
            Gate::WindowsLanguageRowsFrom29 => &[
                Evidence(r#"corpus:"LT Y39 WinLang Table"/Utf8CodePage"#),
                Evidence(r#"corpus:"LT Y39 WinLang Table"/AddCheckedIds"#),
                Evidence(r#"corpus:"LT AG Win Lang"/WindowsLanguage_AllRows_CountAndDigest"#),
            ],
            Gate::DatasetHeaderCompanyAddressLinesFrom29 => &[Evidence(r#"corpus:report:"LT AH Header Report""#)],
            Gate::ReportSaveAsInherentPermissionsFrom29 => REPORT_SAVE_AS_INHERENT_PERMISSIONS_EVIDENCE,
            Gate::LegacyStatisticsActionGoneFrom29 => LEGACY_STATISTICS_EVIDENCE,
            Gate::NoCodeunitAfterTestRunAfterFailedOnRunFrom29 => NO_CODEUNIT_AFTER_TEST_RUN_EVIDENCE,
            Gate::ExtensionCodeWithoutBaseTableGrantFrom29 => EXTENSION_CODE_WITHOUT_BASE_TABLE_GRANT_EVIDENCE,
            Gate::ObsoleteRequiredPendingAttributeFrom29 => {
                &[Evidence(r#"corpus:"LT AC Attributes"/AC_Attr_RequiredPending"#)]
            }
            Gate::ModuleInfoAndNavAppResourceMethodsFrom29 => &[Evidence(r#"corpus:"LT AC ModuleInfo Help""#)],
            Gate::DataSourceAndTestHandlerContextFrom29 => &[Evidence(r#"corpus:"LT AC Contexts DsCodeunit""#)],
            Gate::McpConfigurationFrom29 => &[Evidence(r#"corpus:"LT Y71 MCP Config Card""#)],
            Gate::IsolatedStorageIsolationLevelOverloadsFrom29 => &[Evidence(r#"corpus:"LT AC IsoStorage IsoLevel""#)],
            Gate::ExtControlBareQuotedSourceNotFoundFrom28 => &[Evidence(
                r#"corpus:"LT WD Bare Quoted Field"/WD_BareNameExt_ValueReadError"#,
            )],
            Gate::RecordIsDirtyFrom29 => &[
                Evidence(r#"corpus:"LT WithAmb"/BN_With_ImplicitWithInTableNoCodeunit"#),
                Evidence(r#"corpus:"LT BN Implicit Pragma""#),
                Evidence(r#"corpus:"LT AC Record Is Dirty""#),
                Evidence(r#"corpus:"LT Y8 Record Is Dirty Shapes""#),
            ],
            Gate::PartLineBeforeHostKeyFrom28 => &[Evidence(r#"corpus:page:"LT PYB DL Doc Unlinked""#)],
            Gate::QueryAggregateOverBigInteger => {
                &[Evidence(r#"corpus:"W7 Query Aggregates"/Aggregates_OverBigInteger"#)]
            }
            Gate::FromBase64InvalidTextRaises => {
                &[Evidence(r#"corpus:"PV Base64 Probe"/FromBase64_Text_AndEncodings"#)]
            }
            Gate::TableFilterEvaluateError => &[
                Evidence(r#"corpus:"W4 Platform Tests"/TableFilterField_SetFromText"#),
                Evidence(r#"corpus:"W4 Platform Tests"/TableFilterEvaluate_StoredValue"#),
            ],
            Gate::ConversionErrorTextsFrom28 => &[
                Evidence(r#"corpus:"LT BE Enum SetValue Tests"/SetValue_FCompat_VariantTexts_FromBlank"#),
                Evidence(r#"corpus:"LT BE Enum SetValue Tests"/SetValue_FCompat_VariantTexts_FromBeta"#),
                Evidence(r#"corpus:"LT BE Enum SetValue Tests"/SetValue_FStrict_VariantTexts_FromBlank"#),
                Evidence(r#"corpus:"LT BE Enum SetValue Tests"/SetValue_FStrict_VariantTexts_FromBeta"#),
                Evidence(r#"corpus:"LT DD Stream Leads"/Item72_Base64OddInput"#),
                Evidence(r#"corpus:"LT ErT Runtime Errors"/RecordNotFoundAndExists"#),
                Evidence(r#"corpus:"LT HtT Headers Errors"/InvalidNames"#),
                Evidence(r#"corpus:"LT RcA GetFind"/Get_Variant_And_Wrong_Arg_Count_Runtime"#),
                Evidence(r#"corpus:"LT RfT Field Filters"/SetFilter_Errors"#),
                Evidence(r#"corpus:"LT RfT Values"/Value_Rounding_Decimal"#),
                Evidence(r#"corpus:"PNL Blank Member Captions"/BlankMember_NoCaption_ValueAndSetValueInputs"#),
                Evidence(r#"corpus:"PNL Blank Member Captions"/BlankMember_SpaceCaption_ValueAndSetValueInputs"#),
                Evidence(r#"corpus:"PNL Blank Member Captions"/BlankMember_EmptyCaption_ValueAndSetValueInputs"#),
                Evidence(r#"corpus:"RPT RpOpt Tests"/RequestPage_OptionFieldOfGlobalRecord_SetValueMemberNames"#),
                Evidence(r#"corpus:"RPT RpOpt Tests"/RequestPage_OptionFieldOfGlobalRecord_SetValueRefused"#),
                Evidence(r#"corpus:"RPT RpOpt Tests"/RequestPage_EnumFieldOfGlobalRecord_SetValueForms"#),
                Evidence(r#"corpus:"RPT RpOpt Tests"/RequestPage_EnumFieldOfGlobalRecord_SetValueRefused"#),
                Evidence(
                    r#"corpus:"RPT RpOpt Tests"/RequestPage_OptionFieldOfArrayElement_AndPlainVariables_SetValue"#,
                ),
            ],
            Gate::InterfaceListCodeunitFrom29 => &[
                Evidence(r#"corpus:"LT OjT Interface Coll""#),
                Evidence(r#"corpus:"LT CS Collections"/InterfaceList_AddRange"#),
                Evidence(r#"corpus:"LT CS Dict Interface""#),
            ],
            Gate::BigIntegerLiteralInControlExpressionFrom28 => {
                &[Evidence(r#"corpus:"LT CC Page Leads"/Expr_BigIntegerLiteral_Enabled"#)]
            }
            Gate::ProbedValuesDifferFrom28 => PROBED_VALUES_DIFFER_FROM_28,
            Gate::ProbedValuesDifferFrom29 => PROBED_VALUES_DIFFER_FROM_29,
            Gate::Base64TextIsWindows1252From28 => BASE64_TEXT_IS_WINDOWS_1252_EVIDENCE,
            Gate::TestFieldTypedValueTexts => &[
                Evidence(r#"corpus:"LT AS TestField Texts"/Byte10"#),
                Evidence(r#"corpus:"LT AS TestField Texts"/Byte200"#),
                Evidence(r#"corpus:"LT AS TestField Texts"/PxObserveBytes"#),
                Evidence(r#"corpus:"LT AS TestField Texts"/Byte7Equal"#),
                Evidence(r#"corpus:"LT TFT FRef Numeric"/P189_FldRef_Byte_Value"#),
                Evidence(r#"corpus:"LT TFT FRef Numeric"/P189_FldRef_Byte_WithErrorInfo"#),
                Evidence(r#"corpus:"LT TFT FRef Other"/P189_FldRef_Guid_Value"#),
                Evidence(r#"corpus:"LT TFT FRef Other"/P189_FldRef_Guid_WithErrorInfo"#),
                Evidence(r#"corpus:"LT TFT Rec Other"/P189_Rec_Guid_Value"#),
                Evidence(r#"corpus:"LT TFT Rec Other"/P189_Rec_Guid_WithErrorInfo"#),
                Evidence(r#"corpus:"LT TFT Wrong Guid on Text""#),
                Evidence(r#"corpus:"LT TFT Wrong Guid on Text"/P189_RecWrongType_GuidOnText"#),
                // Corpus bump 24: the Guid and Byte texts again, per value type (a Guid field against a Guid, a Byte on a Number field).
                Evidence(r#"corpus:"LT R RTF B"/Guid_Plain"#),
                Evidence(r#"corpus:"LT R RTF B"/Guid_ErrorInfo"#),
                Evidence(r#"corpus:"LT R FRTF A"/Byte_Plain"#),
                Evidence(r#"corpus:"LT R FRTF A"/Byte_ErrorInfo"#),
                Evidence(r#"corpus:"LT R FRTF B"/Guid_Plain"#),
                Evidence(r#"corpus:"LT R FRTF B"/Guid_ErrorInfo"#),
            ],
            Gate::HttpBlankHeaderNameIsFormatFrom29 => &[Evidence(r#"corpus:"LT HtT Headers Errors"/InvalidNames"#)],
            Gate::TestRunnerHubRequiredIsolationFrom28 => &[
                Evidence(r#"corpus:"LT QU Function A"/QU_F04_NextTestSees"#),
                Evidence(r#"corpus:"LT QU Function A"/QU_F09_LaterTestSeesCommittedRows"#),
                Evidence(r#"corpus:"LT QU Disabled B"/QU_D11_NextCodeunitSees"#),
                Evidence(r#"corpus:"LT RQ Codeunit B"/RQ_C11_NextCodeunitSees"#),
                Evidence(r#"corpus:"LT RQ Function A"/RQ_F02_SecondTest"#),
                Evidence(r#"corpus:"LT RQ Function B"/RQ_F11_NextCodeunitSees"#),
                Evidence(r#"corpus:"LT RQ Disabled A"/RQ_D03_StartSession"#),
                Evidence(r#"corpus:"LT RQ Disabled A"/RQ_D04_AfterStartSession"#),
                Evidence(r#"corpus:"LT RQ Disabled B"/RQ_D11_NextCodeunitSees"#),
                Evidence(r#"corpus:"LT SS Caller Modules""#),
            ],
            Gate::LicensePermissionTopRangePageFrom28 => &[
                Evidence(r#"corpus:"LT SS License Permission"/LicensePermission_PageReportCodeunit_UnusedNumbers"#),
                Evidence(r#"corpus:"LT SS License Permission Top""#),
                Evidence(r#"corpus:"LT Y4 LicPerm System"/SystemRange_Page"#),
            ],
            Gate::QueryReadCommittedFrom29 => &[
                Evidence(r#"corpus:query:"LT TJ ReadState Committed""#),
                Evidence(r#"corpus:"Probe Query ReadState"/RowsCommitted"#),
                Evidence(
                    r#"corpus:"Probe Query ReadState"/ReadStateValues_SeeTheSessionsOwnUncommittedRow_AndTheCommittedOne"#,
                ),
            ],
            Gate::HttpHeaderNameRulesProbedFrom28 => &[Evidence(r#"corpus:"LT HtT Headers Errors"/InvalidNames"#)],
            Gate::PermissionShapeProbesFrom28 => PERMISSION_SHAPE_PROBES_EVIDENCE,
            Gate::FileDownloadWithoutClientFrom28 => &[Evidence(
                r#"corpus:"LT Q File Probes"/Download_NoClient_ReturnAndToFile"#,
            )],
            Gate::MediaExportFirstBytesProbedFrom29 => {
                &[Evidence(r#"corpus:"W7 Media Probes"/ExportStream_OfAnImportedPicture"#)]
            }
            Gate::FeatureKeyListChangedFrom28 => &[Evidence(
                r#"corpus:"Probe Field Len Feature Key"/FeatureKey_Columns_AndRows_OfThe27Platform"#,
            )],
            Gate::ReportSaveAsDataItemIdentity => REPORT_SAVE_AS_DATA_ITEM_IDENTITY_EVIDENCE,
        }
    }

    /// The evidence of the first gates of `evidence` (split out to keep that function short).
    fn evidence_of_first_gates(self) -> &'static [Evidence] {
        match self {
            Gate::ReportSaveAsXmlHeaderHasCompanyBlock => &[
                Evidence(r#"corpus:"BD Region Tests"/BdProperty_De_DatasetAndFormat"#),
                Evidence(r#"corpus:"BD Region Tests"/BdProperty_Gb_DatasetAndFormat"#),
                Evidence(r#"corpus:"BD Region Tests"/BdProperty_Fr_DatasetAndFormat"#),
                Evidence(r#"corpus:"Probe Report SaveAs Dataset"/SaveAs_Xml_WritesAByteOrderMarkDeclarationAndHeader"#),
                Evidence(r#"corpus:"W3 Dataset Probe"/Header_Values_ReportWithCaption"#),
                Evidence(r#"corpus:"W3 Dataset Probe"/Header_CompanyInformation_NameAndAddress"#),
                // Report.WordXmlPart: ReportCaption and CompanyMetadata in BCReportInformation from BC 29 (corpus PR 1145).
                Evidence(r#"corpus:"LT WXP Tests"/WordXmlPart_ReportInformation_Plain"#),
                Evidence(r#"corpus:"LT WXP Tests"/WordXmlPart_ReportInformationTail_Plain"#),
                Evidence(r#"corpus:"LT WXP Tests"/WordXmlPart_ReportInformationTail2_Plain"#),
            ],
            Gate::OtherRecordOptionCaptionFrom29 => &[
                Evidence(r#"corpus:"LT SA OR Tests"/SA_Option_EveryMember"#),
                // A control bound to another record's Option field: the caption from BC 29 (corpus PR 1135, al-runner issue 7005).
                Evidence(r#"corpus:"PAG OtherRecOpt Tests"/OtherRecordOption_OneRow_Values"#),
                Evidence(r#"corpus:"PAG OtherRecOpt Tests"/OtherRecordOption_TwoRows_AfterNext_Values"#),
            ],
            Gate::EmptyActionViewEveryRowFrom28 | Gate::EmptyActionViewOneRowAgainFrom29 => &[
                Evidence(r#"corpus:"PAG ActEmpty Tests"/Action_NoRowsLeft_UpdateFalse_Moves"#),
                Evidence(r#"corpus:"PAG ActEmpty Tests"/Action_NoRowsLeft_UpdateTrue_Moves"#),
                Evidence(r#"corpus:"PAG ActEmpty Tests"/Action_NoRowsLeft_UpdateFalse_GoTo"#),
                Evidence(r#"corpus:"PAG ActEmpty Tests"/Action_NoRowsLeft_UpdateTrue_GoTo"#),
                Evidence(r#"corpus:"PAG ActEmpty Tests"/Action_NoRowsLeft_FromLaterRow_UpdateFalse"#),
                Evidence(r#"corpus:"PAG ActEmpty Tests"/Action_NoRowsLeft_FromLaterRow_UpdateTrue"#),
                Evidence(r#"corpus:"PAG ActEmpty Tests"/Action_NoRowsLeft_ThenCleared_UpdateFalse"#),
                Evidence(r#"corpus:"PAG ActEmpty Tests"/Action_NoRowsLeft_ThenCleared_UpdateTrue"#),
            ],
            Gate::DefaultInterfaceMethodsFrom29 => &[
                Evidence(r#"corpus:"LT CW Default Methods""#),
                // `this.Member()` in a default interface body (corpus PR 1118).
                Evidence(r#"corpus:"LT R6924d This Default""#),
            ],
            Gate::GuidFieldRefEvaluateFalseClearsLastErrorFrom28 => &[Evidence(
                r#"corpus:"LT N582 Eval FieldRef"/N582_Evaluate_FieldRef_Guid_ResultUsedAndFormat9"#,
            )],
            Gate::MovedOntoDeletedStaysFrom28 | Gate::MovedOntoDeletedRefreshesAgainFrom29 => &[
                Evidence(r#"corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_NextOntoDeleted"#),
                Evidence(r#"corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_PreviousOntoDeleted"#),
                Evidence(r#"corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_FirstOntoDeleted"#),
                Evidence(r#"corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_LastOntoDeleted"#),
                Evidence(r#"corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_GoToKeyDeleted"#),
                Evidence(r#"corpus:"LT Y80 Gone Row Tests"/Y80_Moved_NoNew_NextOntoDeleted"#),
                Evidence(r#"corpus:"LT Y80 Gone Row Tests"/Y80_Moved_NoNew_PreviousOntoDeleted"#),
                Evidence(r#"corpus:"LT Y80 Gone Row Tests"/Y80_Moved_NoNew_FirstOntoDeleted"#),
                Evidence(r#"corpus:"LT Y80 Gone Row Tests"/Y80_Moved_NoNew_LastOntoDeleted"#),
                Evidence(r#"corpus:"LT Y80 Gone Row Tests"/Y80_Moved_NoNew_GoToKeyDeleted"#),
            ],
            Gate::PlatformMetadataColumnsFrom29 => &[
                // The Tenant Report Layout columns "Layout Status" and "Layout Subtype" (corpus bump to bbfbf855).
                Evidence(r#"corpus:"LT Y6 Tenant Report Layout"/W5ExpectExtra"#),
                Evidence(r#"corpus:"LT Y6 Tenant Report Layout"/W5_TenantReportLayout_AllFields"#),
                Evidence(
                    r#"corpus:"LT Y6 Tenant Report Layout"/W5_TenantReportLayout_MicrosoftReport_ItsOwnWordLayoutStream"#,
                ),
                // Stored layout length of an Insert on Tenant Report Layout from resource layouts (al-runner issue 6924; corpus PR 1194).
                Evidence(r#"corpus:"LT TRL Resource Rows"/Insert_Word_Bindings_OwnReport"#),
                Evidence(r#"corpus:"LT TRL Resource Rows"/Insert_Excel_OwnReport"#),
                Evidence(r#"corpus:"LT Y35 UN Field Rows"/C305_UserNameFieldRows_OwnTable"#),
                Evidence(r#"corpus:"LT Y35 UN Field Rows"/C305_UserNameFieldRows_Customer"#),
                Evidence(r#"corpus:"LT Y35 UN Field Rows"/C305_UserNameFieldRows_FilteredScans"#),
                Evidence(r#"corpus:"W6 System Field Stamps"/BsSystemNameFields"#),
                Evidence(r#"corpus:"W6 AllObj Probe"/ColumnNames_AllObj_And_AllObjWithCaption"#),
                Evidence(r#"corpus:"W6 Field Key Rows"/Field_Type_ComparedWithMembers"#),
                Evidence(r#"corpus:"W6 Field Key Rows"/Field_And_Key_Rows_OfATableNothingReaches"#),
                Evidence(r#"corpus:"W6 Table Codeunit Meta"/ColumnNames_TableMetadata_And_CodeunitMetadata"#),
                Evidence(r#"corpus:"LT P92 Fields"/FieldExist_ByNumber"#),
                // The four user-name system fields in the Field rows of a table (corpus bump 54).
                Evidence(r#"corpus:"LT AJ Misc"/RA_FieldTable_ScanByTableNo_OwnKeyOnRowVersion"#),
                Evidence(r#"corpus:"LT AJ Misc"/RA_FieldTable_ScanByTableNo_KeyOnRowVersionFromTableExtension"#),
                Evidence(r#"corpus:"LT AJ Misc"/RA_FieldTable_ScanByTableNo_NoKeyOnRowVersion_Control"#),
                // A temporary copy of the Field row of a user-name system field (al-runner issue 6313; the file is `#if BC29PLUS`).
                Evidence(r#"corpus:"LT WC Field Row Copy""#),
                // FieldRef of the user-name system field SystemCreatedByUserName (field 2000000005).
                Evidence(r#"corpus:"LT Y66 FieldRef Length Types"/Y66_FieldRefLength_SystemFields"#),
            ],
            Gate::AutoFormatAmountFieldRoundsFrom28 => &[
                Evidence(r#"corpus:"LT FM Fields Tests"/StrSubstNo_Format_DecimalField_DecAf1"#),
                Evidence(r#"corpus:"LT FM Fields Tests"/StrSubstNo_Format_DecimalField_DecAf1Places"#),
                Evidence(r#"corpus:"LT RCF Tests"/RCF_AutoFormatColumns_AndOptionCaptions"#),
                Evidence(r#"corpus:"LT AT Precision Std Format 2"/QS_AutoFormatFields_EnUs"#),
                Evidence(r#"corpus:"LT AT Precision Std Format 2"/QS_AutoFormatFields_DeDe"#),
                Evidence(r#"corpus:"LT RW Decimal Field Places"/RW_StrSubstNo_DecimalField_TempRecord"#),
                // The amount field (AutoFormatType 1) under the digit codes of a partner app's fixed-width string
                // (al-runner issue 6901; corpus PR 1104).
                Evidence(r#"corpus:"LT R6901 Dec Field Format"/R6901_IntFill4Dec4Len8_B"#),
                Evidence(r#"corpus:"LT R6901 Dec Field Format"/R6901_IntFill4Dec4Len8_C"#),
                // AutoFormatType 1, 4 and 5 without an expression, in StrSubstNo and Format (al-builtins format_auto_format_field).
                Evidence(r#"corpus:"LT SA UA Tests"/SA_UA_Subst_1234_5"#),
                // The same amount field with DecimalPlaces 0:3: Format and the decimalformatter of its SaveAs Xml column
                // (corpus bump to 2d500123).
                Evidence(r#"corpus:"LT RCF Tests"/RCF_AutoFormatColumns_AndOptionCaptions"#),
            ],
            Gate::DotNetRuntime10From29 => &[Evidence(
                r#"corpus:"LT BG RunOnClient"/Y16_RunOnClient_AssignBetweenClientAndServerVariables"#,
            )],
            Gate::ExceptionTraceValueTaskFrameFrom29 => {
                &[Evidence(r#"corpus:"LT AZ Lek Tests"/ToString_OtherCodeunit"#)]
            }
            Gate::OptionFieldRefSetEvaluateErrorFrom28 => &[
                Evidence(r#"corpus:"LT U Cds Option Tests"/OptionOrdinalValues_FieldRef_Filters"#),
                // FieldRef.Validate of an Option field from a text that is not a value.
                Evidence(r#"corpus:"LT Y49 FieldRef Text"/FrEnum_RoundTripEvaluate"#),
                // FieldRef.Value := a member name, caption or translation of an Option field, in session language 1033 and 2067.
                Evidence(r#"corpus:"LT ECR Enum Readers"/ECR_FieldRefValue_1033"#),
                Evidence(r#"corpus:"LT ECR Enum Readers"/ECR_FieldRefValue_2067"#),
            ],
            Gate::EnumFieldRefValidateCaptionEvaluateErrorFrom28 => {
                &[Evidence(r#"corpus:"LT Y49 FieldRef Text"/FrEnum_RoundTripEvaluate"#)]
            }
            Gate::FieldRefTextNumberEvaluateErrorFrom28 => &[
                Evidence(r#"corpus:"LT U Cds Option Tests"/OptionOrdinalValues_FieldRef_Filters"#),
                // The number types (and Boolean, Date, Guid and Option at :294) set from a text through FieldRef.Value.
                Evidence(r#"corpus:"Test FieldRef Value"/FieldRef_Value_TextIntoInteger_ErrorText"#),
                Evidence(r#"corpus:"Test FieldRef Value"/FieldRef_Value_TextIntoNumberTypes"#),
                Evidence(r#"corpus:"Test FieldRef Value"/FieldRef_Value_TextIntoBooleanDateGuidOption"#),
                // FieldRef.Value of an Integer, Text, Date or Guid field into a Blob: the Evaluate error from BC 28, the
                // conversion error before (al-builtins `fieldref_value_text.rs` fieldref_value_into_blob).
                Evidence(r#"corpus:"LT Y71 Value Conversions"/Blob_FromFieldRefValueOfOtherTypes"#),
                // FieldRef.Validate and FieldRef.Value of an Integer field from a FieldRef holding a text.
                Evidence(r#"corpus:"LT Y47 Validate FieldRef"/Y47_ValidateFieldRef_Matrix"#),
                Evidence(r#"corpus:"LT Y47 Validate FieldRef"/Y47_ValueFieldRef"#),
                // FieldRef.Validate and FieldRef.Value := of a Variant of each kind into each field type that cannot convert it:
                // the Variant's Format text evaluated into the field's type from BC 28, a conversion error before (al-builtins
                // `fieldref_variant_cells.rs`).
                Evidence(r#"corpus:"LT Y67 FV Tests"/Validate_Into_Int_A"#),
                Evidence(r#"corpus:"LT Y67 FV Tests"/Validate_Into_Int_B"#),
                // Record.Validate with a Variant converts as FieldRef.Validate does: the same error texts per version.
                Evidence(r#"corpus:"REC Validate Variant Tests"/RecordValidate_Into_Int_2"#),
                Evidence(r#"corpus:"REC Validate Variant Tests"/RecordValidate_Into_Int_3"#),
                Evidence(r#"corpus:"REC Validate Variant Tests"/RecordValidate_Into_Int_4"#),
            ],
            Gate::EnvironmentPreviewRingsFrom28 => &[
                Evidence(r#"corpus:"PV Environment Probe"/TryPreview"#),
                Evidence(r#"corpus:"PV Environment Probe"/EnvironmentInformation_PreviewRings"#),
            ],
            Gate::FieldClassKeyFieldReferenceFrom28 => &[
                Evidence(r#"corpus:"LT SO Eval FieldClass"/Numbers"#),
                Evidence(r#"corpus:"LT SO Eval FieldClass"/StatementErrors"#),
                Evidence(r#"corpus:"LT SO Eval FieldClass"/Format9"#),
                Evidence(r#"corpus:"LT SO Eval Hidden Members"/FieldClass_StatementBlanksText"#),
                Evidence(r#"corpus:"LT SO Eval Hidden Members"/FieldClass_StatementBlanksNumber"#),
                Evidence(r#"corpus:"LT SO Eval Hidden Members"/FieldClass_UnnamableNames1"#),
            ],
            Gate::JsonSelectTokensListFrom28 => &[
                Evidence(r#"corpus:"LT DC Token SelectTokens""#),
                Evidence(r#"corpus:"LT AY JsonToken SelectTokens""#),
                Evidence(r#"corpus:"LT S Array SelectTokens""#),
                Evidence(r#"corpus:"LT DB JPath Leads"/Y47_TokenFilter"#),
            ],
            _ => unreachable!("evidence_of_first_gates: a gate its match does not list"),
        }
    }
}

impl Target {
    /// Whether the target has the newer behaviour of `gate`.
    pub fn has(&self, gate: Gate) -> bool {
        self.bc.major >= gate.since_bc()
    }
}

/// [`Target::has`] for a run that may have no target: none means the newest behaviour.
pub fn has(target: Option<&Target>, gate: Gate) -> bool {
    target.is_none_or(|t| t.has(gate))
}

/// Which list of Feature Key rows a target has (corpus:"PF Feature Key Probe"/ExpectedRows keys them on the version of the
/// application): 27.0 (`RowsA`), 27.3 and 27.5 (`RowsB`), 28.0 (`RowsC`), 28.1 to 28.5 (`RowsD`, al-runner issue 5790) and
/// 29.0 (`RowsE`) on every platform build (FeatureKeyRowsReads290.al:41, platform 29.0.55782). The 14-row list
/// follows the platform build, not the application minor (corpus PR 1484, assumption feature-key-rows-container-measured):
/// application 29.1 on platforms 29.0.57943 and 29.0.58337, W1 and DE (FeatureKeyRowsReads291.al:45-79).
/// A version not listed inherits the nearest one at or below it ([`resolve`], owner decision 2026-12-01).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FeatureKeyRows {
    Bc27_0,
    Bc27,
    Bc28_0,
    Bc28,
    Bc29,
    /// The 29.0 list and NewNotificationBar.
    Bc29NotificationBar,
}

/// The measured (application minor, platform build) spans of the Feature Key lists, in the order of [`Key`].
const FEATURE_KEY_TABLE: &[(Span, FeatureKeyRows)] = &[
    (Span::minor(27, 0), FeatureKeyRows::Bc27_0),
    (Span::minor(27, 3), FeatureKeyRows::Bc27),
    (Span::minor(27, 5), FeatureKeyRows::Bc27),
    (Span::minor(28, 0), FeatureKeyRows::Bc28_0),
    (Span::minors(28, 1, 5), FeatureKeyRows::Bc28),
    (Span::minor(29, 0), FeatureKeyRows::Bc29),
    (Span::build(29, 1, 57943), FeatureKeyRows::Bc29NotificationBar),
    (Span::build(29, 1, 58337), FeatureKeyRows::Bc29NotificationBar),
];

/// `platform`: the version of the platform's System app the run loaded, which is the platform build (the System.app of
/// the 29.0.54011.55816 artifacts is version 29.0.55782.0, the platform the corpus file FeatureKeyRowsReads290.al names
/// for that build); `None` when the run loaded none (the build is then 0, below every measured 29.1 build).
pub fn feature_key_rows(target: Option<&Target>, platform: Option<&str>) -> Resolved<FeatureKeyRows> {
    resolve_for(FEATURE_KEY_TABLE, target, platform_build_29_0(platform).unwrap_or(0))
}

/// The build part N of a platform version "29.0.N.x".
fn platform_build_29_0(platform: Option<&str>) -> Option<u32> {
    let parts: Vec<&str> = platform?.split('.').collect();
    match parts[..] {
        ["29", "0", build, _] => build.parse::<u32>().ok(),
        _ => None,
    }
}

/// The name of the test runner's outermost method, which the TryFunctionWrite error names when the test method itself uses
/// the result of the TryFunction: 'RunTests' (the classic runner "Test Runner - Mgt.") on BC 27.5, 'RootMethodScope' (the
/// TestRunnerHub runner) on 28.5 and 29.0. The corpus masks the name in its asserts; the measured names are recorded in
/// corpus commit ff42e3d3 ("CU: mask the test-runner scope name in the TryFunction write errors", BC 27.5 full run
/// 39322214364) and in corpus:"LT CU Try Tests"/MaskRunnerScope and CuCommitTests.al:437-439. Not a [`Gate`]: the corpus
/// has no `#if` guard for it. A major that was not measured inherits the nearest measured one; no target means the
/// newest behaviour, as [`has`] does.
pub fn test_runner_root_scope(target: Option<&Target>) -> Resolved<&'static str> {
    const TABLE: &[(Span, &str)] = &[
        (Span::major(27), "RunTests"),
        (Span::major(28), "RootMethodScope"),
        (Span::major(29), "RootMethodScope"),
    ];
    resolve_for(TABLE, target, 0)
}

/// What the dev-endpoint test runner (TestRunnerHub, the runner VS Code uses) does with a UI call that no handler takes,
/// for `al-runner test --dev-endpoint-ui` (al-runner issue 3697): `false` when it fails the call with "Unhandled UI"
/// as Microsoft's Test Runner app does (BC 27.5), `true` when it answers it (BC 28.5, BC 29), a major that was not measured inherits the nearest one below it. BC 27 and 28 were measured on Windows containers, BC 29 on the SaaS Dev sandbox (real BC 29, same values as
/// 28.5; owner decision 2026-11-01), all in corpus:"LT UiMode Tests"/DevEndpointTestRunner_MeasuredValues
/// (DevEndpointTestRunner_MeasuredValues). Not a
/// [`Gate`]: the corpus CI cannot run that runner, so no file has an `#if` guard for it.
pub fn dev_endpoint_answers_unhandled_ui(bc_major: u16) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), true),
        (Span::major(29), true),
    ];
    resolve(TABLE, Key::new(bc_major, 0, 0))
}

/// How the Rec of a Page variable takes a record of another table whose slots do not match its own. BC 27.5 and 28.5 copy
/// between a stored field and one that is not, and a FlowField past the other table's last slot reads its blank value. BC 29.0
/// gives the field's initial value in the first case, and raises its index error at each read and write in the second (corpus
/// pull request 3207, `LT PVQ Tests`). Assumption `page-var-setrecord-after-tableview` until the corpus pins it, so not a
/// [`Gate`] yet.
pub fn other_table_slots_strict(target: Option<&Target>) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), false),
        (Span::major(29), true),
    ];
    resolve_for(TABLE, target, 0)
}

/// Whether the member names that a page control bound to an Option field of another record variable shows before
/// [`Gate::OtherRecordOptionCaptionFrom29`] are confirmed on Windows for `bc_major`: BC 28.5 on a Windows OnPrem container
/// (al-runner issue 7005, the reporter's run) shows `Short` as the Linux CI legs do (corpus pages/controls/
/// corpus:"PAG OtherRecOpt Tests"/OtherRecordOption_OneRow_Values, corpus PR 1135; the file header of corpus:"LT SA OR Tests"). BC 27 is measured on the
/// Linux CI legs only, a Linux suspect: not confirmed.
pub fn other_record_option_member_names_confirmed(bc_major: u16) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[(Span::major(27), false), (Span::major(28), true)];
    resolve(TABLE, Key::new(bc_major, 0, 0))
}

/// Whether `TestPage.GetField` with the control id of a field a page extension adds (the extension's id and the field's name)
/// finds the field on `bc_major` when the field states no ApplicationArea of its own: BC 27 finds it, BC 28 and 29 do not;
/// a major that was not measured inherits the nearest one below it. Corpus pull request 1538 (open), testpage/GetFieldByControlId.al:589
/// (Card_ExtensionControl, guarded `#if BC28PLUS`) and :2822, in its CI on BC 27.5, 28.5 and 29.0 and on a local BC 29.1 (one
/// with ApplicationArea = All is found on each, :2804). Not a [`Gate`] yet: a gate's evidence is a file of the pinned corpus, so
/// this becomes one when the probe is pinned. Consumed by `al-vm` pages/get_field.rs.
pub fn getfield_finds_extension_fields(bc_major: u16) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), true),
        (Span::major(28), false),
        (Span::major(29), false),
    ];
    resolve(TABLE, Key::new(bc_major, 0, 0))
}

/// Whether a filter on SystemId is listed right after the filters on stored fields on `bc_major`, instead of last: BC 29 does,
/// BC 27 and 28 list it after the FlowFields. Corpus PR 3085 (open), FilterOrderFieldClassTests.al
/// `SystemIdField_GetFilters`. Consumed by `al-vm` filter_order.rs.
pub fn system_id_filter_after_stored_fields(bc_major: u16) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), false),
        (Span::major(29), true),
    ];
    resolve(TABLE, Key::new(bc_major, 0, 0))
}

/// Whether an error that an operator raises while an argument of a report column's source call is evaluated (an Integer div 0 in
/// `Setup.Title(Row.Id div Row.Mode)`) leaves the report run wrapped as "The SourceExpr for report control '<column>' is not
/// valid. The following error occurred: <message>" (code ReportSourceExpression) on `bc_major`: BC 28 and 29 wrap it, BC 27 leaves
/// it unwrapped (text "Attempted to divide by zero.", code AL:DivideByZero) and `Ok := Report.SaveAs(..)` raises it too. The error
/// of a procedure the column calls is wrapped on all three. A major that was not measured inherits the nearest one below it. Corpus
/// pull request 2460 (assumption `report-column-source-error`),
/// tests/al-language/reports/dataset/ColumnSourceErrorsArgs.al `Arg_Report_Op` (guarded `#if BC28PLUS`), `Arg_Cu_Op` and
/// `Arg_Rec_Op`, on BC 27.5, 28.5 and 29.0. Not a [`Gate`] yet: a gate's evidence is a file of the pinned corpus. Consumed by
/// `al-vm` reports/column_source_error.rs.
pub fn report_column_operator_error_wrapped(bc_major: u16) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), true),
        (Span::major(29), true),
    ];
    resolve(TABLE, Key::new(bc_major, 0, 0))
}

/// Whether a host move of the test after its part's second read at the open refills the part when the host's
/// OnAfterGetRecord asked no `Update` of it but emptied the part's temporary table (`DeleteAll`), on `bc_major`: BC 29 reads
/// the part's row, asks OnFindRecord('=>') and reads its window, as one `Update(false)` makes it do; BC 27 and 28 read nothing
/// of the part. With the rows kept and no `Update` asked, no major reads the part. The host's Close then reads the part's row
/// on each. A major that was not measured inherits the nearest one below it. Corpus pull request 2126 (merged as c9b0f10, not
/// yet in the pin), pages/parts/PartOpenReadsTwiceShapes.al `OpenEdit_TwoHostRows_HostNextAsksNoUpdate` (guarded
/// `#if BC29PLUS`), and probe pull request 2146 (open), pages/parts/PartOpenReadsTwiceAfterCalls.al
/// `OpenEdit_<move>_AsksNoUpdate_ThenClose` on each host move and `OpenEdit_HostNext_AsksNoUpdate_KeepsRows_ThenClose`, in
/// their CI on BC 27.5, 28.5 and 29.0. Not a [`Gate`] yet: a gate's evidence is a file of the pinned corpus, so this becomes
/// one when the probe is pinned. Consumed by `al-vm` pages/part_refill_from_host.rs.
pub fn host_move_refills_emptied_part(bc_major: u16) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), false),
        (Span::major(29), true),
    ];
    resolve(TABLE, Key::new(bc_major, 0, 0))
}

/// Whether a host move that keeps the link values of a page part reads the part again when its table was written since the
/// part's last read, on `bc_major`: BC 29 does, BC 27 and 28 keep what the part shows. Without a write no major reads it.
/// A major that was not measured inherits the nearest one below it. Probe pull request 2915 (open), codeunit "PG ELR Tests",
/// the tests `*_RowInserted_*` and `*_RowModified_*` (guarded `#if BC29PLUS`). Not a [`Gate`] yet: a gate's evidence is a file
/// of the pinned corpus. Consumed by `al-vm` pages/empty_part_landing.rs.
pub fn host_move_rereads_written_part(bc_major: u16) -> Resolved<bool> {
    const TABLE: &[(Span, bool)] = &[
        (Span::major(27), false),
        (Span::major(28), false),
        (Span::major(29), true),
    ];
    resolve(TABLE, Key::new(bc_major, 0, 0))
}

/// Whether the platform tables of System.app that are `Scope = OnPrem`, internal or removed are known for
/// this BC major: corpus must-not-compile 0020 to 0024 hold the lists for the symbols of BC 27, and 1240
/// (`@from 28`, no `@until`) the same 123 tables with the same AL0296 / AL0161 / AL0433 verdicts for BC 28 and
/// later. An unknown major is not judged.
pub fn platform_table_scopes_known(bc_major: Option<u32>) -> bool {
    bc_major.is_some_and(|m| m >= 27)
}

/// The evidence of [`Gate::ProbedValuesDifferFrom28`], out of `Gate::evidence` to keep that function short.
const PROBED_VALUES_DIFFER_FROM_29: &[Evidence] = &[
    Evidence(r#"corpus:"LT Y80 UN Tests"/Y80_FieldExist_OwnTable"#),
    Evidence(r#"corpus:"LT Y80 UN Tests"/Y80_FieldExist_BaseApplicationTable"#),
    Evidence(r#"corpus:"LT Y80 UN Tests"/Y80_FieldExist_TemporaryAndGetTable"#),
    Evidence(r#"corpus:"LT Y80 UN Tests"/Y80_FieldExist_VirtualAndPlatformTables"#),
    Evidence(r#"corpus:"LT Y80 UN Tests"/Y80_UserNameFields_FieldRefProperties"#),
    Evidence(r#"corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_NextOntoDeleted"#),
    Evidence(r#"corpus:"LT Y80 Gone Row Tests"/Y80_Moved_All_PreviousOntoDeleted"#),
    Evidence(r#"corpus:"LT CJ Word Sections Tests"/SectionBreaks_WordMergeDataItem_Pdf"#),
    Evidence(r#"corpus:"LT CJ Word Sections Tests"/SectionBreaks_NoWordMergeDataItem"#),
    Evidence(r#"corpus:"BD Region Tests"/BdProperty_Gb_DatasetAndFormat"#),
    Evidence(r#"corpus:"BD Region Tests"/BdProperty_Dk_DatasetAndFormat"#),
    Evidence(r#"corpus:"BD Region Tests"/BdProperty_Nl_DatasetAndFormat"#),
    Evidence(r#"corpus:"BD Region Tests"/BdProperty_Es_DatasetAndFormat"#),
    Evidence(r#"corpus:"BD Region Tests"/BdProperty_Se_DatasetAndFormat"#),
    Evidence(r#"corpus:"BD Region Tests"/BdProperty_No_DatasetAndFormat"#),
    Evidence(r#"corpus:"LT Y65 Cue Visible Tests"/Y65_CueVisible_ComplexGroupExpressions"#),
    Evidence(r#"corpus:"LT Y64 UN Filter Tests"/Y64_UserNameFields_Exist"#),
    Evidence(r#"corpus:"LT Y64 UN Filter Tests"/Seed"#),
    Evidence(r#"corpus:"LT Y35 Agent Api Runner"/OnRun"#),
    Evidence(r#"corpus:"LT Y20 FLOpt Lookup"/Y20_Max_EnumIntoOption_Result"#),
    Evidence(r#"corpus:"LT AM Report Output Tests"/ProbeWithError"#),
    Evidence(r#"corpus:"LT AM Rdlc Output Tests"/TextRdlc_SaveAsPdf"#),
    Evidence(r#"corpus:"LT AM Rdlc Output Tests"/TextRdlc_SaveAsHtml_IsRefused"#),
    Evidence(r#"corpus:table:"LT CQ Flow""#),
    Evidence(r#"corpus:"LT CQ Odd Leads"/Item38_BigIntegerSumIntoIntegerFlowField"#),
    Evidence(r#"corpus:"LT CQ Odd Leads"/Item38_BigIntegerIntoIntegerAndEnumFlowFields"#),
    Evidence(r#"corpus:"LT CZ Http Outbound"/EchoHasAuth"#),
    Evidence(r#"corpus:"LT CF Query Leads"/TryReadReverseText"#),
    Evidence(r#"corpus:table:"LT BU Conv Row""#),
    Evidence(r#"corpus:"LT BU Property Conversions"/CountById"#),
    Evidence(r#"corpus:"LT PnA Blob Length"/Length_ByStoredSize"#),
    Evidence(r#"corpus:"LT PnA CF Tests""#),
    Evidence(r#"corpus:"LT PnA CF Tests"/TypeMismatch_BigIntegerAndInteger"#),
    Evidence(r#"corpus:"LT PnB Counter""#),
    Evidence(r#"corpus:"LT PnB SaveAs Xml"/Header_RawBytes"#),
    Evidence(r#"corpus:"LT PnB SaveAs Xml"/Header_Lines"#),
    Evidence(r#"corpus:"LT PnB SaveAs Xml"/SecondSaveAs_OnOneVariable"#),
    Evidence(r#"corpus:"LT PnC Meta Report"/ReportMetadata_Defaults"#),
    Evidence(r#"corpus:"LT PnC Meta Page Key"/Field_Rows_Of_Own_Table"#),
    Evidence(r#"corpus:"LT PnE Media Import""#),
    Evidence(r#"corpus:"LT PnE Enum Convert"/BigInteger_IntoEnum"#),
    Evidence(r#"corpus:"LT P92 Fields"/FieldExist_ByNumber"#),
    Evidence(r#"corpus:"LT Hdr Lines"/Lines_Window2"#),
    Evidence(r#"corpus:"LT F3 Addin Calls"/Addin_PageOpened_OnOpenPageCallsProcedure"#),
    Evidence(r#"corpus:"LT F3 Addin Calls"/Addin_PageVariableNeverOpened_Calls"#),
    // Corpus bump to 2c02f723: the Html a Word layout converts to carries the converter's version (Aspose.Words 26.8.0 on
    // BC 29, 26.10.0 on 27 and 28), so its char count and hash differ from BC 29 (the file header of corpus:"RX Html Hash Tests").
    Evidence(r#"corpus:"RX Html Hash Tests"/Hash_WordDefault_OneRow"#),
    Evidence(r#"corpus:"RX Html Hash Tests"/Hash_WordDefault_ThreeRows"#),
    Evidence(r#"corpus:"RX Html Hash Tests"/Hash_WordAlpha_TwoRows"#),
    Evidence(r#"corpus:"RX Html Hash Tests"/Hash_WordRgba_TwoRows"#),
    Evidence(r#"corpus:"RX Html Hash Tests"/Hash_TenantGuid_WordRgba_SameAsOwnLayout"#),
    Evidence(r#"corpus:"RX Html Hash Tests"/Hash_TwoItems_ParentChild"#),
    Evidence(r#"corpus:"RX Html Hash Tests"/Hash_ExtColumn"#),
    Evidence(r#"corpus:"RX Html Hash Tests"/Hash_LegacyDefaultLayoutWord"#),
    Evidence(r#"corpus:"RX Html Hash Tests"/Hash_Values_DecimalDateSpecialChars"#),
    Evidence(r#"corpus:"RX Html Hash Tests"/Bound_OneRow"#),
    Evidence(r#"corpus:"RX Html Hash Tests"/Bound_ThreeRows"#),
    Evidence(r#"corpus:"RX Html Hash Tests"/Bound_RowCountChangesHash"#),
    // Corpus bump to 8fcde9a6: the Html of Word layouts with a styles, theme, numbering or header part, a caption and a BlankZero
    // column carries the converter's version too (Aspose.Words 26.8.0 on BC 29, 26.10.0 on 27 and 28; the file header of corpus:"RX Html Widen Tests").
    Evidence(r#"corpus:"RX Html Widen Tests"/Plain_TwoRows"#),
    Evidence(r#"corpus:"RX Html Widen Tests"/Styles_ArialParagraphStyle"#),
    Evidence(r#"corpus:"RX Html Widen Tests"/Theme_FontScheme"#),
    Evidence(r#"corpus:"RX Html Widen Tests"/Numbering_BulletList_NoTabs"#),
    Evidence(r#"corpus:"RX Html Widen Tests"/Header_FromSectPr"#),
    Evidence(r#"corpus:"RX Html Widen Tests"/Caption_RxCap_PlainBoundLayout"#),
    Evidence(r#"corpus:"RX Html Widen Tests"/BlankZero_IntegerZero"#),
    // Corpus bump to 2c02f723: on BC 29 a temporary ListPart of a Document reads its rows a third time after an action and runs
    // OnAfterGetCurrRecord on its empty rows after Next (the file header of corpus:"PG6 HJ Journal Shape").
    Evidence(r#"corpus:"PG6 HJ Journal Shape"/Worksheet_OpenViewGoToRecord_SendByValueThenNextClose"#),
    Evidence(r#"corpus:"PG6 HJ Journal Shape"/Worksheet_OpenViewGoToRecord_SendByVarThenNextClose"#),
    Evidence(r#"corpus:"PG6 HJ Journal Shape"/List_OpenViewGoToRecord_SendByValueThenNextClose"#),
    Evidence(r#"corpus:"PG6 HJ Journal Shape"/List_OpenViewGoToRecord_SendByVarThenNextClose"#),
    Evidence(r#"corpus:"PG6 HJ Journal Shape"/Worksheet_RequestBeforeOpen_OpenViewGoToRecordNextClose"#),
    // Corpus bump to 2c02f723: the Media row of an app's baseline JPEG logo has the Mime Type image/jpeg from BC 29.
    Evidence(r#"corpus:"LT US App Logo Jpeg"/UsLogo_Jpeg_AppE"#),
    // Corpus bump to 600cb7324e: files with a BC29PLUS guard that no gate cited yet (the probed values differ on BC 27 and 28; one row per object).
    Evidence(r#"corpus:"LT IXC Impl X2""#),
    Evidence(r#"corpus:"LT IX Impl Def Omit""#),
    Evidence(r#"corpus:"LT P160 Missing Caller""#),
    Evidence(r#"corpus:"LT AllObj Install Columns""#),
    Evidence(r#"corpus:"RFR Relation Readers Tests""#),
    Evidence(r#"corpus:"CEA Log""#),
    Evidence(r#"corpus:"PGC Keyword Member Tests""#),
    Evidence(r#"corpus:"PGC Visible Source Tests""#),
    Evidence(r#"corpus:"LT NU8 Applier""#),
    Evidence(r#"corpus:"LT RLE Layout List Tests""#),
    Evidence(r#"corpus:"SAE Mode""#),
    Evidence(r#"corpus:"RBF Subscribers""#),
    Evidence(r#"corpus:"LT IH Media""#),
];

const PROBED_VALUES_DIFFER_FROM_28: &[Evidence] = &[
    // `Base64Convert.ToBase64(InStream, true)` after a part of the stream was read, and a second call on the same InStream
    // (corpus:"B64 LineBreaks InStream"/ToBase64_InStream_EmptyPartReadAndSecondCall); the OutStream line-break tests
    // exist from BC 28 only (corpus:"B64 LineBreaks InStream"/ToBase64_OutStream57Bytes_OneFullLine,
    // corpus:"B64 LineBreaks InStream"/ToBase64_OutStream100Bytes_TwoLines,
    // corpus:"B64 LineBreaks InStream"/ToBase64_OutStream120Bytes_ThreeLines,
    // corpus:"B64 LineBreaks InStream"/ToBase64_OutStream_ReadBackEmptyAndAppend).
    Evidence(r#"corpus:"B64 LineBreaks InStream"/ToBase64_InStream_EmptyPartReadAndSecondCall"#),
    Evidence(r#"corpus:"B64 LineBreaks InStream"/ByteCodes"#),
    Evidence(r#"corpus:"LT OB Field"/OptionBlank_FS_Field_Evaluate"#),
    Evidence(r#"corpus:"LT OB Field"/OptionBlank_MS_Field_Evaluate"#),
    Evidence(r#"corpus:"LT OB Field"/OptionBlank_LS_Field_Evaluate"#),
    Evidence(r#"corpus:"LT FRF Filter Empty Text"/FieldRef_SetFilter_EmptyQuotesOnBlob"#),
    Evidence(r#"corpus:"LT FRM Numeric Tests"/Filter_Int_Args"#),
    Evidence(r#"corpus:"LT FRM Numeric Tests"/Filter_Big_Args"#),
    Evidence(r#"corpus:"LT FRM Numeric Tests"/Filter_Dec_Args"#),
    Evidence(r#"corpus:"LT FRM Numeric Tests"/Filter_Dur_Args"#),
    Evidence(r#"corpus:"LT FRM Numeric Tests"/Filter_Dur_Range"#),
    Evidence(r#"corpus:"LT FRM Text Tests"/Filter_Guid_Args"#),
    Evidence(r#"corpus:"LT FRM Text Tests"/Filter_Guid_Range"#),
    Evidence(r#"corpus:"LT FRM DateTime Tests"/Filter_Date_Args"#),
    Evidence(r#"corpus:"LT FRM DateTime Tests"/Filter_Date_Range"#),
    Evidence(r#"corpus:"LT FRM DateTime Tests"/Filter_Time_Args"#),
    Evidence(r#"corpus:"LT FRM DateTime Tests"/Filter_Time_Range"#),
    Evidence(r#"corpus:"LT FRM DateTime Tests"/Filter_DateTime_Args"#),
    Evidence(r#"corpus:"LT FRM DateTime Tests"/Filter_DateTime_Range"#),
    Evidence(r#"corpus:"LT FRM Scalar Tests"/Filter_Bool_Args"#),
    Evidence(r#"corpus:"LT FRM Scalar Tests"/Filter_Bool_Range"#),
    Evidence(r#"corpus:"LT FRM Scalar Tests"/Filter_Opt_Args"#),
    Evidence(r#"corpus:"LT FRM Scalar Tests"/Filter_Opt_Range"#),
    Evidence(r#"corpus:"LT FRM Scalar Tests"/Filter_Enum_Args"#),
    Evidence(r#"corpus:"LT FRM Scalar Tests"/Filter_Enum_Range"#),
    Evidence(r#"corpus:"LT FRM Binary Tests"/Filter_Blob_Args"#),
    Evidence(r#"corpus:"LT FRM Binary Tests"/Filter_Blob_Range"#),
    Evidence(r#"corpus:"LT FRM Binary Tests"/Filter_Media_Args"#),
    Evidence(r#"corpus:"LT FRM Binary Tests"/Filter_MediaSet_Args"#),
    Evidence(r#"corpus:"LT Y74 Fqn Run Tests""#),
    Evidence(r#"corpus:"LT Y80 NH Tests"/Y80_NH_Card_NameThenNo"#),
    Evidence(r#"corpus:"LT Y80 NH Tests"/Y80_NH_Card_NoThenName"#),
    Evidence(r#"corpus:"LT Y80 NH Tests"/Y80_NH_Card_GroupThenNo"#),
    Evidence(r#"corpus:"LT Y80 NH Tests"/Y80_NH_Card_NameLineThenNo"#),
    Evidence(r#"corpus:"LT Y80 NH Tests"/Y80_NH_Card_NameNoThenLine"#),
    Evidence(r#"corpus:"LT Y80 NH Tests"/Y80_NH_Card_NameThenLineOnly"#),
    Evidence(r#"corpus:"LT Y80 NH Tests"/Y80_NH_Card_LineOnlyThenNo"#),
    Evidence(r#"corpus:"LT Y80 NH Tests"/Y80_NH_Card_NameNoLineTwo"#),
    Evidence(r#"corpus:"LT Y80 NH Tests"/Y80_NH_Doc_NameThenNo"#),
    Evidence(r#"corpus:"LT Y80 NH Tests"/Y80_NH_Doc_NoThenName"#),
    Evidence(r#"corpus:"LT Y80 NH Tests"/Y80_NH_Doc_GroupThenNo"#),
    Evidence(r#"corpus:"LT Y80 NH Tests"/Y80_NH_Doc_NameLineThenNo"#),
    Evidence(r#"corpus:"LT Y80 NH Tests"/Y80_NH_Doc_NameNoThenLine"#),
    Evidence(r#"corpus:"LT Y80 NH Tests"/Y80_NH_Doc_LineOnlyThenNo"#),
    Evidence(r#"corpus:"LT Y80 NH Tests"/Y80_NH_Doc_NameNoLineTwo"#),
    Evidence(r#"corpus:"LT TFT FRef Mismatch"/P189_FldRefMismatch_OnTextField"#),
    Evidence(r#"corpus:"LT TFT FRef Mismatch"/P189_FldRefMismatch_OnIntegerField"#),
    Evidence(r#"corpus:"LT TFT FRef Mismatch"/P189_FldRefMismatch_OnTemporalAndBool"#),
    Evidence(r#"corpus:"LT Y70 Probes"/RecordGet_TextOnIntegerKey"#),
    Evidence(r#"corpus:"LT Y70 Probes"/RecordGet_TextOnBigIntegerKey"#),
    Evidence(r#"corpus:"LT Y70 Probes"/FieldRow_SystemFieldSystemId"#),
    Evidence(r#"corpus:"LT Y65 VA Tests"/Y65_ValuesAllowed_Wizard_EnumTextAndInteger"#),
    Evidence(r#"corpus:"LT Y65 VA Tests"/Y65_ValuesAllowed_Wizard_OptionAndInteger"#),
    Evidence(r#"corpus:"LT Y65 VA Tests"/Y65_ValuesAllowed_Card_EnumTextAndInteger"#),
    Evidence(r#"corpus:"LT Y65 VA Tests"/Y65_ValuesAllowed_Card_OptionAndInteger"#),
    Evidence(r#"corpus:"LT Y65 VA Tests"/Y65_ValuesAllowed_List_EnumTextAndInteger"#),
    Evidence(r#"corpus:"LT P81 LoadFields"/Y64_ModifyAll_PartialRecord_UnloadedField"#),
    Evidence(r#"corpus:"LT Y68 SC Tests"/Q1_Execute_Filled_AllTypes"#),
    Evidence(r#"corpus:"LT CS Collections"/List_OfRecordRef"#),
    Evidence(r#"corpus:"LT AO TestPage Probes"/AddinProcedureFromAction"#),
    Evidence(r#"corpus:"LT V Platform Event Tests"/PW_RaisedEvents_RunRunModal"#),
    Evidence(r#"corpus:"LT PX Nav Tests"/PX_Lookup_LkOtherTable"#),
    Evidence(r#"corpus:"LT DA Send Failure""#),
    Evidence(r#"corpus:"LT DA Policy AllowAll""#),
    Evidence(r#"corpus:"LT BF Install Tests"/Companies_BaseTableRows_ReadFromATest"#),
    Evidence(r#"corpus:"LT BF Install Tests"/InstallLog_RowsOfThisApp_InIdOrder"#),
    Evidence(r#"corpus:"LT AZ Query Tests"/RecordIdColumn_SetFilter"#),
    Evidence(r#"corpus:"LT AW Layout Tests"/LayoutList_ExcelSheetsTrue"#),
    Evidence(r#"corpus:"LT AW Layout Tests"/LayoutList_ExcelSheetsFalse"#),
    Evidence(r#"corpus:"LT AW Layout Tests"/LayoutList_ExcelSheetsOmittedNoCaption"#),
    Evidence(r#"corpus:"LT AW Layout Tests"/LayoutList_ObsoletePending"#),
    Evidence(r#"corpus:"LT AW Layout Tests"/LayoutList_Captioned"#),
    Evidence(r#"corpus:"LT AW Agent Tests"/AgentCreationControl_Rows"#),
    Evidence(r#"corpus:"LT PnA CF Tests"/SystemRowVersion_Aggregates_FullText"#),
    Evidence(r#"corpus:"LT PnB Page Ext"/DateControl_IsoAndShorthands"#),
    Evidence(r#"corpus:"LT PnB SaveAs Xml"/Rows_BlockAfterHeader"#),
    Evidence(r#"corpus:"LT PnB SaveAs Xml"/Names_SpacesAndParentheses"#),
    Evidence(r#"corpus:"LT PnC Meta Report"/QueryMetadata_NonApi"#),
    Evidence(r#"corpus:"LT PnC Meta Page Key"/Key_Rows_Of_Own_Table"#),
    Evidence(r#"corpus:"LT PnC Meta Page Key"/XmlPortMetadata_Encoding"#),
    Evidence(r#"corpus:"LT PnE Media Import"/ImportStream_ThreeArguments_ForComparison"#),
    Evidence(r#"corpus:"LT P82 TestField"/Value_And_As_OnEmptyAndNegativeRow"#),
    Evidence(r#"corpus:"LT P82 TestField"/SetValue_Overloads"#),
    Evidence(r#"corpus:"LT P92 Dirty Ref""#),
    Evidence(r#"corpus:"LT P107 RecRef Names"/P107_IsDirty"#),
    Evidence(r#"corpus:"LT P96 ErrorInfo"/Info_Value_Types_B_1"#),
    Evidence(r#"corpus:"LT P96 Temporal"/Temporal_Guid"#),
    Evidence(r#"corpus:"LT StT CopyStream"/Base64Encodings"#),
    Evidence(r#"corpus:"LT StT CopyStream"/Base64Url"#),
    Evidence(r#"corpus:"LT FND Find Flag"/FindOnEmptyTable_ExcludeFlag"#),
    Evidence(r#"corpus:"LT PM Values Tests"/KeyTable_SumIndexFields_BaseApp"#),
    Evidence(r#"corpus:"LT QD CaptionClass Areas"/QF_ListPart_OnCard"#),
    // Corpus bump 1111b: a card edited and left open at the end of a test, whose OnClosePage asks a Confirm nobody handles,
    // fails that test on BC 27 (the close raises) and not from BC 28.
    Evidence(r#"corpus:"CEM TestPage Close Tests"/Card_LeftOpenAtTestEnd_ClosePageConfirmUnhandled_Write"#),
    // Corpus bump to 2d500123: Query.SetRange of a Date column from a text that is no date raises the Evaluate error
    // (code Evaluate:Conversion) from BC 28 and `Unable to convert from ... NavText to System.DateTime.` (Conversion) on BC 27.
    Evidence(r#"corpus:"LT QMN Tests"/QMN_SetRangeAfterRead_ValueThatDoesNotConvert"#),
    // Corpus bump to 600cb7324e: files with a BC28PLUS guard that no gate cited yet (the probed values differ on BC 27; one row per object).
    Evidence(r#"corpus:"LT ODC Probe""#),
    Evidence(r#"corpus:"SQFI Log""#),
    Evidence(r#"corpus:"LT SQH Seq""#),
    Evidence(r#"corpus:"LGN DLW Login Subs""#),
    Evidence(r#"corpus:"LGN HL Login Subs""#),
    Evidence(r#"corpus:"LGN RS Login Subs""#),
    Evidence(r#"corpus:"LGN RF Login Subs""#),
    Evidence(r#"corpus:"LT OT Helper""#),
    Evidence(r#"corpus:"TNR Eval""#),
    Evidence(r#"corpus:"LT HtT Contains Empty Shapes""#),
    Evidence(r#"corpus:"LT FRC Probe""#),
    Evidence(r#"corpus:"LT FTN Probe""#),
    Evidence(r#"corpus:"FieldRef Text Into Blob""#),
    Evidence(r#"corpus:"SFK Probe""#),
    Evidence(r#"corpus:"SRC Probe""#),
    Evidence(r#"corpus:"FVC BigInteger Field""#),
    Evidence(r#"corpus:"FVC DateTime Digits""#),
    Evidence(r#"corpus:"FVC DateTime Shapes""#),
    Evidence(r#"corpus:"FVC DateTime Shapes DT""#),
    Evidence(r#"corpus:"LT FDP Probe""#),
    Evidence(r#"corpus:"FVC Integer Field""#),
    Evidence(r#"corpus:"LT FVR Date AsErr Tests""#),
    Evidence(r#"corpus:"LT FVR Date RecState Tests""#),
    Evidence(r#"corpus:"LT FVR Date Steps Tests""#),
    Evidence(r#"corpus:"LT VRO Option Tests""#),
    Evidence(r#"corpus:"FVC Other Fields""#),
    Evidence(r#"corpus:"LT FTM Probe""#),
    Evidence(r#"corpus:"LT FVR Value Probe""#),
    Evidence(r#"corpus:"LT DQ Dotted Qualifier Tests""#),
    Evidence(r#"corpus:"IsoStorage Hub Reporter Repro""#),
    Evidence(r#"corpus:"LT SCR Cells""#),
    Evidence(r#"corpus:"STR B64 Holder Helper""#),
    Evidence(r#"corpus:"LT GFI Tests""#),
    Evidence(r#"corpus:"TP R7821 Log""#),
    Evidence(r#"corpus:"TP R7821N Log""#),
];

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{BcVersion, Source};

    fn target(bc: &str) -> Target {
        Target::for_bc(BcVersion::parse(bc).unwrap())
    }

    /// corpus:"LT UiMode Tests"/DevEndpointTestRunner_MeasuredValues (corpus branch al-runtime-rs-staging-y53).
    #[test]
    fn the_dev_endpoint_answers_unhandled_ui_follows_the_measured_majors() {
        let at = |m| dev_endpoint_answers_unhandled_ui(m);
        for (m, v) in [(27, false), (28, true), (29, true)] {
            assert_eq!((at(m).value, at(m).source), (v, Source::Measured), "{m}");
        }
        // An unmeasured major inherits the nearest one at or below it; older than all, the oldest.
        assert!(at(30).value);
        assert_eq!(
            at(30).source,
            Source::Inherited {
                from: Key::new(29, u16::MAX, u32::MAX)
            }
        );
        assert!(!at(26).value);
        assert!(at(26).source.is_inherited());
    }

    /// The probe cells `Arg_*_Op`: BC 27 leaves the operator error of a column's argument unwrapped, BC 28 and 29 wrap it.
    #[test]
    fn a_column_operator_error_is_wrapped_from_28() {
        assert!(!report_column_operator_error_wrapped(27).value);
        assert!(report_column_operator_error_wrapped(28).value);
        let r = report_column_operator_error_wrapped(30);
        assert_eq!((r.value, r.source.is_inherited()), (true, true));
    }

    #[test]
    fn the_getfield_and_other_record_tables_inherit_too() {
        assert!(getfield_finds_extension_fields(27).value);
        assert!(!getfield_finds_extension_fields(28).value);
        let r = getfield_finds_extension_fields(30);
        assert_eq!((r.value, r.source.is_inherited()), (false, true));
        assert_eq!(other_record_option_member_names_confirmed(28).source, Source::Measured);
        let r = other_record_option_member_names_confirmed(29);
        assert_eq!((r.value, r.source.is_inherited()), (true, true));
    }

    /// Probe PR 2126 `OpenEdit_TwoHostRows_HostNextAsksNoUpdate`: BC 29 refills the part, BC 27 and 28 do not.
    #[test]
    fn a_host_move_refills_an_emptied_part_from_29() {
        for (m, v) in [(27, false), (28, false), (29, true)] {
            let r = host_move_refills_emptied_part(m);
            assert_eq!((r.value, r.source), (v, Source::Measured), "{m}");
        }
        let r = host_move_refills_emptied_part(30);
        assert_eq!((r.value, r.source.is_inherited()), (true, true));
    }

    /// Probe PR 2915 `*_RowInserted_*`, `*_RowModified_*`: BC 29 reads the part again, BC 27 and 28 do not.
    #[test]
    fn a_host_move_rereads_a_written_part_from_29() {
        for (m, v) in [(27, false), (28, false), (29, true)] {
            let r = host_move_rereads_written_part(m);
            assert_eq!((r.value, r.source), (v, Source::Measured), "{m}");
        }
        let r = host_move_rereads_written_part(30);
        assert_eq!((r.value, r.source.is_inherited()), (true, true));
    }

    /// Corpus commit ff42e3d3, corpus:"LT CU Try Tests"/MaskRunnerScope.
    #[test]
    fn the_test_runner_root_scope_is_named_per_measured_major() {
        let at = |v: &str| test_runner_root_scope(Some(&target(v)));
        assert_eq!((at("27.5").value, at("27.5").source), ("RunTests", Source::Measured));
        assert_eq!(at("28.5").value, "RootMethodScope");
        assert_eq!(at("29.0").value, "RootMethodScope");
        let none = test_runner_root_scope(None);
        assert_eq!((none.value, none.source), ("RootMethodScope", Source::Measured));
        let r = at("30.0");
        assert_eq!(r.value, "RootMethodScope");
        assert!(r.source.is_inherited());
    }

    /// The Feature Key list of a 29 target follows the platform build (the version of the System app the run loaded):
    /// app 29.1 on platform 29.0.57943 or 29.0.58337 have NewNotificationBar
    /// (assumption feature-key-rows-container-measured, corpus PR 1484). 29.0 has the 13 rows on every platform
    /// (corpus:"PF Feature Key Probe" RowsE, measured on platform 29.0.55782). Every unmeasured (minor, platform build)
    /// inherits the nearest measured one at or below it.
    #[test]
    fn the_feature_key_list_of_29_follows_the_platform_build() {
        use FeatureKeyRows::*;
        let rows = |bc: &str, platform: Option<&str>| feature_key_rows(Some(&target(bc)), platform);
        for (bc, platform) in [
            ("29.1", "29.0.57943.0"),
            ("29.1", "29.0.58337.0"),
            ("29.1.57326.58379", "29.0.58337.0"),
        ] {
            let r = rows(bc, Some(platform));
            assert_eq!(
                (r.value, r.source),
                (Bc29NotificationBar, Source::Measured),
                "{bc} on {platform}"
            );
        }
        for platform in [
            Some("29.0.55782.0"),
            Some("29.0.56212.0"),
            Some("29.0.56480.0"),
            Some("29.0.57943.0"),
            Some("29.0.61000.0"),
            None,
        ] {
            let r = rows("29.0", platform);
            assert_eq!((r.value, r.source), (Bc29, Source::Measured), "{platform:?}");
        }
        // 29.1 below the first measured build, with no platform, or a platform text that names no 29.0 build: the 29.0 list.
        for platform in [
            None,
            Some("29.0.55782.0"),
            Some("29.0.56480.0"),
            Some("29.1.58337.0"),
            Some("30.0.58337.0"),
            Some("29.0.58337"),
            Some("1.0.0.0"),
        ] {
            let r = rows("29.1", platform);
            assert_eq!(r.value, Bc29, "{platform:?}");
            assert_eq!(
                r.source,
                Source::Inherited {
                    from: Key::new(29, 0, u32::MAX)
                },
                "{platform:?}"
            );
        }
        // 29.1 above a measured build, and 29.2: the list of the nearest build below.
        for (bc, platform, from) in [
            ("29.1", "29.0.57944.0", 57943),
            ("29.1", "29.0.61000.0", 58337),
            ("29.1.57326.59180", "29.0.59180.0", 58337),
            ("29.2", "29.0.58337.0", 58337),
        ] {
            let r = rows(bc, Some(platform));
            assert_eq!(r.value, Bc29NotificationBar, "{bc} on {platform}");
            assert_eq!(
                r.source,
                Source::Inherited {
                    from: Key::new(29, 1, from)
                },
                "{bc} on {platform}"
            );
        }
        // Other minors and majors: the list of the nearest minor below; the platform is ignored.
        let r = rows("27.1", None);
        assert_eq!((r.value, r.source.is_inherited()), (Bc27_0, true));
        assert_eq!(rows("27.4", None).value, Bc27);
        assert_eq!(rows("28.6", None).value, Bc28);
        assert_eq!(rows("30.0", None).value, Bc29NotificationBar);
        assert_eq!(rows("28.4", Some("29.0.58337.0")).source, Source::Measured);
        assert_eq!(rows("27.0", Some("29.0.58337.0")).value, Bc27_0);
        let none = feature_key_rows(None, Some("29.0.58337.0"));
        assert_eq!((none.value, none.source), (Bc29NotificationBar, Source::Measured));
    }

    #[test]
    fn a_gate_opens_at_its_major() {
        for g in Gate::ALL {
            let since = g.since_bc();
            assert!(!target("27.5").has(*g), "{g:?}");
            assert_eq!(target("28.5").has(*g), since <= 28, "{g:?}");
            assert!(target("29").has(*g), "{g:?}");
        }
    }

    #[test]
    fn a_newer_major_than_every_gate_has_every_behaviour() {
        for g in Gate::ALL {
            assert!(target("30").has(*g));
            assert!(has(None, *g), "no target means the newest");
        }
        assert!(!has(Some(&target("27")), Gate::FlowFieldSumIntegerIntoBigInteger));
    }

    #[test]
    fn every_gate_is_listed_once_and_has_evidence() {
        let mut seen = std::collections::BTreeSet::new();
        for g in Gate::ALL {
            assert!(seen.insert(*g), "{g:?} listed twice");
            assert!(!g.evidence().is_empty(), "{g:?} needs corpus evidence");
        }
    }
}
