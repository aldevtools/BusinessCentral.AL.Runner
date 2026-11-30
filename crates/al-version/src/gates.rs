//! Behaviour that differs between BC versions, as named facts in one table (ADR-015 3.4).
//!
//! A gate is added only when the per-version oracles pin both sides (the corpus has a
//! `#if BCnnPLUS` guard for it). Code asks [`Target::has`]; it never compares a version.
//! A target newer than every gate gets every behaviour: a new major inherits the newest
//! known behaviour until an oracle case says otherwise.
//!
//! Entry points: `Evidence`, `Gate`, `has`.

use crate::Target;

/// A corpus test file and the lines of its `#if BCnnPLUS` guards, relative to `corpus/tests/al-language/`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Evidence {
    pub file: &'static str,
    pub lines: &'static str,
}

/// Evidence of [`Gate::BracketedRecordIdNameWithoutNamespaceFrom28`]; constants so `Gate::evidence` stays under its length cap.
const BRACKETED_RECORD_ID_NAME_EVIDENCE: &[Evidence] = &[Evidence {
    file: "language/namespaces/RecordIdFormat9Evaluate.al",
    lines: "328,362",
}];

/// Evidence of [`Gate::MediaFieldRefFilterArgumentEvaluateErrorFrom28`].
const MEDIA_FIELDREF_FILTER_ARGUMENT_EVIDENCE: &[Evidence] = &[Evidence {
    file: "recordref-fieldref/fieldref/FieldRefFilterMediaGuidText.al",
    lines: "258,296,336,397,434",
}];

/// Evidence of [`Gate::ThreeLineLeavesKeyOnceFrom28`] and [`Gate::ThreeLineLeavesKeyTwiceAgainFrom29`]: two journal lines
/// posted from a worksheet opened with Page.Run log one OnNewRecord and OnAfterGetCurrRecord pair less on BC 28
/// (testpage/R7821JournalPostVariants.al:421 TPV7821_TwoLines_PageRun).
const THREE_LINE_LEAVES_KEY_EVIDENCE: &[Evidence] = &[
    // Corpus bump to dd02a9fc: the same one pair less after a post on BC 28 only, with a new line and without subscribers.
    Evidence {
        file: "testpage/R7821JournalPostNewLine.al",
        lines: "218",
    },
    Evidence {
        file: "testpage/R7821JournalPostNoSubs.al",
        lines: "269,291,595",
    },
    Evidence {
        file: "pages/RtFilteredGoneRow.al",
        lines: "662,685",
    },
    Evidence {
        file: "testpage/Y1WorksheetPostLog.al",
        lines: "165,181",
    },
    Evidence {
        file: "testpage/R7821JournalPostVariants.al",
        lines: "421",
    },
];

/// Evidence of [`Gate::Base64TextIsWindows1252From28`]: also `Base64Convert.FromBase64` with `TextEncoding::Windows` and code
/// page 0 (streams/Base64LineBreaks.al:506 FromBase64_Windows_CodePages).
const BASE64_TEXT_IS_WINDOWS_1252_EVIDENCE: &[Evidence] = &[
    Evidence {
        file: "types/PVBase64.al",
        lines: "83,88,231",
    },
    Evidence {
        file: "streams/Base64LineBreaks.al",
        lines: "506",
    },
];

/// Evidence of [`Gate::ExtensionCodeWithoutBaseTableGrantFrom29`].
const EXTENSION_CODE_WITHOUT_BASE_TABLE_GRANT_EVIDENCE: &[Evidence] = &[Evidence {
    file: "permissions/testpermissions/Y19PermExtAndCompose.al",
    lines: "318,333,339,349,364,370",
}];

/// Evidence of [`Gate::RecordRefIsDirtyFrom28`].
const RECORD_REF_IS_DIRTY_EVIDENCE: &[Evidence] = &[
    Evidence {
        file: "recordref-fieldref/AsGetTableIsDirty.al",
        lines: "9",
    },
    Evidence {
        file: "recordref-fieldref/recordref/RecordRefIsDirtyEdges.al",
        lines: "12",
    },
];

/// Evidence of [`Gate::ReportSaveAsInherentPermissionsFrom29`]; a constant so `Gate::evidence` stays under its length cap.
const REPORT_SAVE_AS_INHERENT_PERMISSIONS_EVIDENCE: &[Evidence] = &[
    Evidence {
        file: "reports/runtime/UPropertyTests.al",
        lines: "185,190,195",
    },
    // The permission error of Report.SaveAs names TableData 79 Company Information on BC 29, the report's own table below.
    Evidence {
        file: "reports/Y24PermObjectReads.al",
        lines: "82,88,98,104,114,120",
    },
];

/// Evidence of [`Gate::ReportSaveAsDataItemIdentity`]; a constant so `Gate::evidence` stays under its length cap.
const REPORT_SAVE_AS_DATA_ITEM_IDENTITY_EVIDENCE: &[Evidence] = &[
    Evidence {
        file: "reports/AqTests.al",
        lines: "170,232",
    },
    Evidence {
        file: "reports/layouts-saveas/BcXmlBlob.al",
        lines: "101,118,148,224",
    },
    Evidence {
        file: "text/TestReportSaveAsDatasetContracts.al",
        lines: "299",
    },
    Evidence {
        file: "reports/W3ReportDataset.al",
        lines: "294,314",
    },
    // Data items whose names start with a digit, and a report run under another language and format region (corpus bump to
    // 2d500123). A data item over the virtual table Integer carries the tableId and no systemId.
    Evidence {
        file: "reports/dataset/DataItemNamesLeadingDigit.al",
        lines: "83",
    },
    Evidence {
        file: "reports/runtime/ReportLanguageNotRunFormats.al",
        lines: "244,269,294,321",
    },
];

/// Evidence of [`Gate::ReportLayoutListColumnsFrom28`]; a constant so `Gate::evidence` stays under its length cap.
const REPORT_LAYOUT_LIST_COLUMNS_EVIDENCE: &[Evidence] = &[
    Evidence {
        file: "metadata/platform-tables/UgReportLayoutList.al",
        lines: "116,119,150,153",
    },
    // Report Layout List rows of user-defined layouts: column 18 from BC 28, 19 to 21 from BC 29 (corpus bump to 2d500123).
    Evidence {
        file: "reports/layouts-saveas/UserDefinedLayoutAppIdAndNames.al",
        lines: "228,230,264,266,273,275",
    },
];

/// Evidence of [`Gate::LegacyStatisticsActionGoneFrom29`]; a constant so `Gate::evidence` stays under its length cap.
const LEGACY_STATISTICS_EVIDENCE: &[Evidence] = &[Evidence {
    file: "pages/statistics-compatibility/TestStatisticsCompatibility.al",
    lines: "9",
}];

/// Evidence of [`Gate::NoCodeunitAfterTestRunAfterFailedOnRunFrom29`]: the isolation-probe app, next to the main corpus app.
const NO_CODEUNIT_AFTER_TEST_RUN_EVIDENCE: &[Evidence] = &[
    Evidence {
        file: "../al-language-isolation-probe/src/RpReader.Codeunit.al",
        lines: "197",
    },
    Evidence {
        file: "../al-language-isolation-probe/src/RpReaderB.Codeunit.al",
        lines: "43",
    },
];

/// Evidence of [`Gate::FieldRefTextNumberEvaluateErrorFrom28`]; a constant so `Gate::evidence_of_first_gates` stays
/// under the function length limit.
const FIELDREF_TEXT_NUMBER_EVALUATE_ERROR_EVIDENCE: &[Evidence] = &[
    Evidence {
        file: "record/table-properties/UTableCdsOrdinals.al",
        lines: "170,175",
    },
    // The number types (and Boolean, Date, Guid and Option at :294) set from a text through FieldRef.Value.
    Evidence {
        file: "recordref-fieldref/fieldref/TestFieldRefValue.al",
        lines: "215,242,294",
    },
    // FieldRef.Value of an Integer, Text, Date or Guid field into a Blob: the Evaluate error from BC 28, the
    // conversion error before (al-builtins `fieldref_value_text.rs` fieldref_value_into_blob).
    Evidence {
        file: "types/operators-expressions/Y71ValueConversions.al",
        lines: "501,511,521,531",
    },
    // FieldRef.Validate and FieldRef.Value of an Integer field from a FieldRef holding a text.
    Evidence {
        file: "recordref-fieldref/recordref/Y47ValidateFieldRef.al",
        lines: "308,339",
    },
    // FieldRef.Validate and FieldRef.Value := of a Variant of each kind into each field type that cannot convert it:
    // the Variant's Format text evaluated into the field's type from BC 28, a conversion error before (al-builtins
    // `fieldref_variant_cells.rs`).
    Evidence {
        file: "recordref-fieldref/fieldref/Y67FieldRefValidateVariant.al",
        lines: "368,383,388",
    },
    // Record.Validate with a Variant converts as FieldRef.Validate does: the same error texts per version.
    Evidence {
        file: "record/validate/RecordValidateVariant.al",
        lines: "373,394,415",
    },
    // Corpus bump to dd02a9fc: the same split for FieldRef.Value of a text, number or temporal value into a field of another
    // type, and for FieldRef.SetRange and SetFilter values that do not convert (recordref-fieldref/fieldref and
    // fieldref-value-convert).
    Evidence {
        file: "recordref-fieldref/fieldref/FieldRefConvertRefused.al",
        lines: "462,502,606",
    },
    Evidence {
        file: "recordref-fieldref/fieldref/FieldRefFilterTextIntoNumber.al",
        lines: "242,277,312",
    },
    Evidence {
        file: "recordref-fieldref/fieldref/FieldRefTextIntoBlob.al",
        lines: "69,74,79",
    },
    Evidence {
        file: "recordref-fieldref/fieldref/SrcFilterConvertKinds.al",
        lines: "736,741,746",
    },
    Evidence {
        file: "recordref-fieldref/fieldref/SrcSetRangeConvert.al",
        lines: "920,925,930",
    },
    Evidence {
        file: "recordref-fieldref/fieldref-value-convert/FvcBigIntegerField.al",
        lines: "42,47,54",
    },
    Evidence {
        file: "recordref-fieldref/fieldref-value-convert/FvcDateTimeDigits.al",
        lines: "38,50,62",
    },
    Evidence {
        file: "recordref-fieldref/fieldref-value-convert/FvcDateTimeShapes.al",
        lines: "38,50,62",
    },
    Evidence {
        file: "recordref-fieldref/fieldref-value-convert/FvcDateTimeShapesDateTime.al",
        lines: "32,42,52",
    },
    Evidence {
        file: "recordref-fieldref/fieldref-value-convert/FvcDecimalPlacesExit.al",
        lines: "219,235,254",
    },
    Evidence {
        file: "recordref-fieldref/fieldref-value-convert/FvcIntegerField.al",
        lines: "48,53,60",
    },
    Evidence {
        file: "recordref-fieldref/fieldref-value-convert/FvcOtherFields.al",
        lines: "93,98,166",
    },
    Evidence {
        file: "recordref-fieldref/fieldref-value-convert/FvcTemporalIntoNumberMore.al",
        lines: "305",
    },
    Evidence {
        file: "recordref-fieldref/fieldref-value-convert/FvcTemporalIntoNumberPlaces.al",
        lines: "549,621,839",
    },
];

/// Evidence of [`Gate::PermissionShapeProbesFrom28`]; a constant so `Gate::evidence` stays under its length cap.
const PERMISSION_SHAPE_PROBES_EVIDENCE: &[Evidence] = &[
    Evidence {
        file: "permissions/permission-sets/Y90PermMore1.al",
        lines: "86",
    },
    Evidence {
        file: "permissions/permission-sets/Y90PermOpenPage.al",
        lines: "20,47",
    },
    Evidence {
        file: "permissions/permission-sets/Y90PermParts.al",
        lines: "19,40",
    },
];

/// Evidence of [`Gate::FullyQualifiedNameRunAndOpenFrom28`]; a constant so `Gate::evidence` stays under its length cap.
const FULLY_QUALIFIED_NAME_RUN_EVIDENCE: &[Evidence] = &[
    Evidence {
        file: "session-system/isolated-storage/CuWriteTxTests.al",
        lines: "235",
    },
    Evidence {
        file: "reports/runtime/BjFqnPageRun.al",
        lines: "8",
    },
    Evidence {
        file: "reports/runtime/LtTFqnRun.al",
        lines: "7",
    },
    Evidence {
        file: "pages/run-modal/Y74FqnRunForms.al",
        lines: "7",
    },
    Evidence {
        file: "pages/missing-object-fqn/Y89FqnMissing.al",
        lines: "9",
    },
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
    /// only below BC 28 (`#if not BC28PLUS`, record/TestFieldLenAndFeatureKeyContracts.al); above, only that the table
    /// has rows. Not consumed yet (see `feature_key_rows_known`).
    FeatureKeyListChangedFrom28,
    /// Column 15 of the Permission table ("AL Object Name") is Text[100] from BC 29, Text[30] before
    /// (permissions/W6PermissionColumns.al, corpus bump 9). Not consumed yet.
    PermissionObjectNameLongerFrom29,
    /// A query aggregate (Sum, Average, Min, Max) over a BigInteger column is accepted from BC 29
    /// (queries/W7QueryAggregates.al, corpus bump 9). Consumed by the query engine: a BigInteger Sum that
    /// overflows raises `CalculationOverflow:Sql` from BC 29 and is refused before.
    QueryAggregateOverBigInteger,
    /// Typing the key of a card after a line was entered in its list part raises an error that cannot be caught on BC 27
    /// (an uncatchable CLR exception), so the corpus probe exists only from BC 28
    /// (pages/parts/PartLineBeforeHostKey.al, corpus bump 23). Not consumed yet.
    PartLineBeforeHostKeyFrom28,
    /// `RecordRef.IsDirty` exists from BC 28; the corpus probe is compiled only from BC 28
    /// (recordref-fieldref/recordref/RecordRefIsDirtyEdges.al, corpus bump 22). Not consumed yet.
    RecordRefIsDirtyFrom28,
    /// `Evaluate` of a RecordId text whose brackets hold a table name without its namespace (`[R7003Row]: 7`) reads that table
    /// from BC 28; BC 27 reads no table (language/namespaces/RecordIdFormat9Evaluate.al:328,362, corpus bump 1111a). Consumed
    /// by al-vm recordid_table_name.rs.
    BracketedRecordIdNameWithoutNamespaceFrom28,
    /// `FieldRef.SetFilter` with a placeholder argument and `FieldRef.SetRange` on a Media or MediaSet field raise `The value
    /// "<Guid>" can't be evaluated into type MediaSet.` (Evaluate:Argument) from BC 28 and `Invalid Conversion. Source:
    /// NavVariant, Destination: NavMediaSet.` (Argument) on BC 27 (recordref-fieldref/fieldref/FieldRefFilterMediaGuidText.al,
    /// corpus bump 1111a). Consumed by al-vm fieldref_media_filter.rs.
    MediaFieldRefFilterArgumentEvaluateErrorFrom28,
    /// `GetLastErrorText(true)` after a Find of an empty table (`table is empty`, `does not exist` of `Find('=')`) is probed
    /// only from BC 28: the corpus test is guarded with `#if BC28PLUS` (errors/last-error/
    /// FindEmptyTableExcludeFlag.al:76). BC 27 keeps the refusal.
    EmptyTableFindExcludeFlagFrom28,
    /// The platform table "Custom Report Layout" (table 2000000233) has two more columns from BC 29,
    /// "Header Part Name" and "Theme Part Name" (Text[300]); before, it ends at "App ID"
    /// (metadata/platform-tables/PtCloudTables.al, corpus bump 22). Not consumed yet.
    ReportLayoutSelectionPartNamesFrom29,
    /// The report metadata properties `DefaultHeaderFooterPartName` and `DefaultThemePartName` exist from BC 29 (runtime 18.0,
    /// empty by default); before they are absent (reports/runtime/YReportPropsTests.al, corpus bump 25). Not consumed yet.
    ReportPartNamePropertiesFrom29,
    /// A request page extension also runs `OnAfterGetCurrRecord` when a report request page opens, from BC 28 (testpage/ABTests.al, corpus bump 26). Not consumed yet.
    RequestPageExtensionRecordTriggerOrderFrom28,
    /// `FieldRef.Value` set from an Option text that is not a value: the Evaluate error from BC 28, `The type NavOption is unknown.` before (record/table-properties/UTableCdsOrdinals.al, corpus bump 26; recordref-fieldref/fieldref/TestFieldRefValue.al:294).
    OptionFieldRefSetEvaluateErrorFrom28,
    /// `FieldRef.Validate` of an Enum field given the caption of a member that is no member name: the Evaluate error of an Option
    /// (`The value "<text>" can't be evaluated into type Option.`, code Evaluate:Format) from BC 28, `The type NavOption is unknown.`
    /// (NotSupportedType) before (text/text-methods/Y49FieldRefIntoText.al:307-314). Consumed by al-vm `fieldref_validate.rs`.
    EnumFieldRefValidateCaptionEvaluateErrorFrom28,
    /// `FieldRef.Value` set from a text that is no number on an Integer, BigInteger or Decimal field: the Evaluate error
    /// (code Evaluate:Format) from BC 28, `The type Nav<Type> is unknown.` (NotSupportedType) before. The split of the same
    /// error for an Option field is pinned (record/table-properties/UTableCdsOrdinals.al:170,175); for numbers it is
    /// pinned by recordref-fieldref/fieldref/TestFieldRefValue.al:202 FieldRef_Value_TextIntoInteger_ErrorText and :229 FieldRef_Value_TextIntoNumberTypes.
    /// Also consumed by `fieldref_value_into_temporal` (al-builtins): a `FieldRef.Value` of a measured value read into a Date, Time or
    /// DateTime slot gives the Evaluate error of its text from BC 28 (assumption fieldref-value-temporal-error, corpus PRs 1511 and 1522).
    /// And by `temporal_into_number` (al-builtins): a DateTime `FieldRef.Value` into an Option gives the Evaluate error of its
    /// Format text from BC 28, the Int32 conversion error on BC 27 (assumption fieldref-value-temporal-into-number, corpus PR
    /// 1629, FvcTemporalIntoNumberPlaces.al:536, :608).
    FieldRefTextNumberEvaluateErrorFrom28,
    /// `Evaluate(FieldRef, Text)` into a Guid field with its result used, on a text that is no Guid: it answers false and leaves
    /// the field on every version; BC 28 and 29 also clear the last error, BC 27 keeps the InvalidGuidFormat error
    /// (recordref-fieldref/N582EvalFieldRefUnused.al:264,273,282, corpus PR 1120). Not consumed yet.
    GuidFieldRefEvaluateFalseClearsLastErrorFrom28,
    /// `AL:MetadataNotFound` for an unknown report id names the calling test codeunit from BC 28, and `Test Runner - Mgt.` before (reports/layouts-saveas/TValidateLayout.al, corpus bump 26; the layout members and DefaultLayout in reports/request-page/P105LytInitSM.al). Not consumed yet.
    MetadataNotFoundNamesTheCallerFrom28,
    /// The fully qualified name overloads of Report.Run, Page.Run and RecordRef.Open exist from BC 28 (runtime 17.0); the test file is compiled from BC 28 on (reports/runtime/LtTFqnRun.al, corpus bump 26). Not consumed yet.
    FullyQualifiedNameRunAndOpenFrom28,
    /// Setting a field whose control add-in was not created raises `NSValidationFailed:DotNetControlAddInNotCreated` from BC 28 (testpage/ACControlAddIn.al, corpus bump 26). Consumed by al-vm `control_add_in.rs`: every call of a control add-in procedure raises the not-instantiated error from BC 28 and refuses before.
    ControlAddInNotInstantiatedErrorFrom28,
    /// `JsonObject.SelectTokens` and `JsonArray.SelectTokens` into a List of [JsonToken] need app runtime 17: the test file is
    /// compiled from BC 28 on, and BC 27 refuses the methods at compile time (json/json/SelectTokensList.al,
    /// corpus bump 27). Not consumed yet.
    JsonSelectTokensListFrom28,
    /// `Environment Information.IsPreview` and `IsEarlyPreview` exist from System Application 28: the test is compiled from
    /// BC 28 on, BC 27.5 refuses the methods at compile time (AL0132), and a container is on no preview ring
    /// (types/PVEnvironment.al:35-47, :55-67, corpus PR 1211). Not consumed yet.
    EnvironmentPreviewRingsFrom28,
    /// The platform's FieldClass option has a fourth member, KeyFieldReference (ordinal 3), from BC 28: `Evaluate` of `3` into a
    /// FieldClass gives it and the error of a rejected text lists it (format-evaluate/SoEvaluateSystemOptions.al:3560-3564,
    /// :3657-3747, corpus PR 1219). Before, `3` is rejected and the list ends at FlowFilter. Consumed by `al_builtins::system_option_eval`.
    FieldClassKeyFieldReferenceFrom28,
    /// The system table Windows Language has 212 rows from BC 29 (208 before) on the Linux CI containers before bc-linux image
    /// 1a121fc6 (metadata/platform-tables/AgWindowsLanguage.al, corpus bump 26). Not consumed yet.
    WindowsLanguageRowsFrom29,
    /// The report dataset header has the CompanyAddressLine1..8 elements from BC 29 (reports/dataset/AhDatasetHeader.al, corpus bump 26). Not consumed yet.
    DatasetHeaderCompanyAddressLinesFrom29,
    /// `Report.SaveAs` of a report with inherent permissions is refused with `DB:ClientReadDenied` from BC 29 (reports/runtime/UPropertyTests.al, corpus bump 26). Not consumed yet.
    ReportSaveAsInherentPermissionsFrom29,
    /// Attributes on procedures and variables including the Obsolete state RequiredPending exist from BC 29 (reports/runtime/ACAttributes.al, corpus bump 26). Not consumed yet.
    ObsoleteRequiredPendingAttributeFrom29,
    /// ModuleInfo.ContextSensitiveHelpUrl, EULA, Help, PrivacyStatement and the NavApp resource overloads with an AppId exist from BC 29 (session-system/ACBc29ModuleNavApp.al, corpus bump 26). Not consumed yet.
    ModuleInfoAndNavAppResourceMethodsFrom29,
    /// DataSourceContext and TestHandlerContext exist from BC 29 (permissions/ACContexts.al, corpus bump 26). Not consumed yet.
    DataSourceAndTestHandlerContextFrom29,
    /// The System Application's MCP configuration (MCP Utilities, the MCP Config Card) exists from BC 29; the probe codeunit is
    /// compiled only from BC 29 (metadata/session-system/Y71McpConfigCard.al:10-12). Not consumed yet.
    McpConfigurationFrom29,
    /// The IsolatedStorage.Get overloads with an IsolationLevel exist from BC 29 (session-system/ACIsolatedStorageIsolation.al, corpus bump 26). Not consumed yet.
    IsolatedStorageIsolationLevelOverloadsFrom29,
    /// `Record.IsDirty()` exists from BC 29 (record/ACRecordIsDirty.al, corpus bump 26). Not consumed yet.
    RecordIsDirtyFrom29,
    /// `Get` with a Text argument for an Integer key: the Evaluate error `The value "..." can't be evaluated into type Integer.`
    /// (code `Evaluate:Format`) from BC 28; before, `The type NavInteger is unknown.` (record/crud/GetWithTextArgument.al,
    /// corpus bump 22). Not consumed yet.
    GetTextArgumentEvaluateErrorFrom28,
    /// A BigInteger can be assigned to an Enum variable from BC 29 (an Option variable accepts it in every version).
    /// Before, it is refused with AL0122 (types/enum-option/BigIntToEnumOption.al, corpus bump 20; must-not-compile
    /// case 0451). The conversion matrix holds its BigInteger and Enum pairs back the same way (types/operators-expressions/,
    /// Y31ConvCd.al, Y31ConvCmp.al, Y31ConvCv.al, Y31ConvSus.al). Not consumed yet.
    BigIntegerToEnumVariableFrom29,
    /// `Base64Convert.FromBase64` of text that is not Base64 raises from BC 28 (types/PVBase64.al, corpus bump 9).
    /// Not consumed yet.
    FromBase64InvalidTextRaises,
    /// BC 29 pins the first bytes of an exported Media (types/W7Media.al:134,145, an observation only BC 29 makes). Every major
    /// re-encodes an imported PNG to 99 bytes (W7Media.al:141-145, corpus bump 34; before bc-linux #161 the Linux image gave the
    /// imported bytes back on 29). Not consumed: Media.ExportStream refuses a look at the exported bytes on every major.
    MediaExportFirstBytesProbedFrom29,
    /// The platform metadata tables (All Obj, All Obj with Caption, Field, Key, Table and Codeunit Metadata) list other
    /// columns and rows from BC 29 (metadata/W6*.al, corpus bump 9). Consumed by `RecordRef.FieldExist(2000000005)`
    /// (al-vm refs.rs) and by the four user-name system fields of the Field table at 2000000005-8 (al-vm platform/fields.rs,
    /// record/system-fields/W6SystemFieldStamps.al:239-246); a record does not hold them, so RecordRef.Field on one is refused.
    PlatformMetadataColumnsFrom29,
    /// A text assigned to a TableFilter field through `FieldRef.Value` raises the Evaluate error `The value "..." can't be
    /// evaluated into type TableFilter.` (code Evaluate:Argument) from BC 28, `The supplied value is not valid.` (code Argument)
    /// before (record/W4PlatformAndMeta.al TableFilterField_SetFromText, TableFilterEvaluate_StoredValue). Consumed by
    /// `FieldRef.Value` (al-vm refs.rs).
    TableFilterEvaluateError,
    /// The conversion and argument error texts of BC 27.5 and later (`The value "x" can't be evaluated into type Integer.`)
    /// differ from those of BC 27.0 and 27.3 (`The type NavInteger is unknown.`, `Invalid Conversion. Source: NavChar, ...`).
    /// The corpus compiles those tests from the BC 28 symbols on (`#if BC28PLUS`), so BC 27.5 is not covered either, and only the
    /// BC 28 and 29 values are pinned. HttpHeaders.al also pins the code of a blank header name per major (27 Format,
    /// 28 Argument, 29 Format). BeEnumSetValueBlank.al pins both sides for a Text in a Variant on an Enum or Option TestPage
    /// control (27.5 `The type NavOption is unknown.`, NotSupportedType): consumed by `al-vm` pages/controls.rs. Corpus bump
    /// 1111a pins the same split for a TestPage SetValue on an Option control with a blank member caption
    /// (pages/enum-setvalue-blank/BlankMemberCaptionForms.al:179) and on a request page Option field of a global record
    /// (reports/request-page/RequestPageOptionFieldOfGlobalRecord.al:205).
    ConversionErrorTextsFrom28,
    /// A test codeunit that runs a `List of [Interface ...]` is compiled only for BC 29: on BC 27 the server's generated C# does not
    /// compile and on BC 28 no result comes back (codeunits/interfaces/OjT71052.al, corpus bump 10). Corpus bump 30 adds
    /// `List of [Interface ...]`.AddRange and a `Dictionary of [..., Interface ...]` (collections/CsCollections.al:332,
    /// CsDictInterface.al:9), compiled only from BC 29 for the same reason. Not consumed yet.
    InterfaceListCodeunitFrom29,
    /// Default interface methods (an interface member with a body) exist from app runtime 18.0 (BC 29); BC 27 and 28 refuse the
    /// body at compile time (must-not-compile case 0325), so the test file is compiled only from BC 29
    /// (codeunits/CwDefaultInterfaceMethods.al:19, corpus bump 30). Not consumed yet.
    DefaultInterfaceMethodsFrom29,
    /// Probed values that are the same on BC 28 and 29 and differ on BC 27 (the laptop writer's probes-needed files, corpus
    /// bump 11): the date control shorthands, metadata table rows and keys, report dataset rows and names, the SystemRowVersion
    /// aggregates, Media import with three arguments. Each guarded test names its fact; split into one gate per fact when the
    /// runtime implements it. Corpus bumps 31 and 32 add two tests held on Linux that assert only from BC 28, because BC 27.5
    /// through the TestRunnerHub ends them with CallbackNotAllowed: the control add-in error of a test page
    /// (testpage/AoTests.al:786) and the Reporting Triggers events of Report.Run/RunModal/Execute
    /// (events/platform-triggers/PeVTests.al:725). Corpus bump 37 pins the corpus database's General Ledger Setup: its
    /// Additional Reporting Currency is EUR from BC 28 and blank on BC 27 (record/captions/QdCaptionClassAreas.al:808,
    /// QF_GLSetup_CorpusRow). Corpus bump 1110b: assigning text to an Option FieldRef.Value raises NotSupportedType on BC 27
    /// and an Evaluate:Format error from BC 28 (format-evaluate/format-matrix/FMOptionBlankField.al:254). Corpus bump 1110c: FieldRef.SetFilter errors on an Integer, Blob and other
    /// fields word the failing value differently on BC 27 (recordref-fieldref/fieldref/FieldRefFilterMatrix.al:440,
    /// FieldRefFilterEmptyText.al:235). Corpus bump 1111b: a card edited and left open at the end of a
    /// test, whose OnClosePage asks a Confirm nobody handles, fails that test on BC 27 and not from BC 28
    /// (pages/close-errors/CemTestPageCloseTests.al:869). Corpus bump to 2d500123: Query.SetRange of a Date column from a
    /// text that is no date raises another error on BC 27 (queries/read-lifecycle/QueryMinMaxNoRowsAndFailedSetRange.al:218).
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
    /// (reports/layouts-saveas/AMRdlcOutput.al:9-11). Corpus bump 34 lifts the RDLC holds of
    /// reports/CiReportRunLeads.al, which then has no guard left. Corpus bump 36 asserts the control add-in
    /// error of testpage/F3ValidationAddinFilter.al:409,447 only from BC 29, the one major checked on Windows; BC 27
    /// and 28 stay held on Linux there (BC 27.5 gives a client callback error, :417-420). From BC 29 the Max FlowField of an Enum
    /// field into an Option field formats as the Option member (or the number the Option lacks), BC 27 and 28 as the Enum member
    /// (record/flowfields/Y20FlowFieldLookupEnumIntoOption.al:190 Y20_Max_EnumIntoOption_Result; consumed by al-vm
    /// flowfields.rs). The System Application enum "Agent Metadata Provider" has the value "Personal Agent" from BC 29
    /// (metadata/session-system/Y35AgentApi.al:39, a dependency app's source). From BC 29 the "not set up" error of the Key
    /// Vault client has the code `DotNetInvoke:InvalidOperation`, `DotNetInvoke:` before (al-language-onprem-dotnet/
    /// dotnet/key-vault/Y58AzureKeyVault.al:71, corpus master 7330f181, not pinned yet; consumed by al-vm dotnet/key_vault.rs;
    /// its evidence row is added when the corpus pin holds the file). The texts of the format regions en-GB, da-DK, nl-NL, es-ES,
    /// sv-SE and nb-NO (a one-digit day, a Time, an hour below 10, a negative amount, the long date) are asserted from BC 29 only;
    /// BC 27 and 28 hold `Observer.Discard()` (reports/runtime/BdRegionTests.al:143-398; consumed by al-builtins
    /// format/region.rs). The Media row of an app's baseline JPEG logo has the Mime Type `image/jpeg` from BC 29 and `image/png`
    /// on BC 27.5 and 28.5 (al-language-onprem/session-system/UsAppLogoJpeg.al:111-115; consumed by al-vm platform/apps.rs).
    /// The Html a Word layout converts to names the converter's version: Aspose.Words 26.10.0 on BC 27.5 and 28.5, 26.8.0 on
    /// BC 29 (reports/html-email-body/RxHtmlWidenTests.al:17-18); the runtime does not consume that fact.
    ProbedValuesDifferFrom29,
    /// `Base64Convert.ToBase64` of a Text with `TextEncoding::Windows` or `MSDos` and no code page gives the code page 1252
    /// bytes from BC 28 (`äöü` is `5Pb8`); before, the UTF-8 bytes (`w6TDtsO8`) (types/PVBase64.al, corpus bump 13).
    Base64TextIsWindows1252From28,
    /// The `TestField` error text for a Guid value has braces around the expected value from BC 28 (`must be equal to
    /// '{1111...}'`); BC 27 writes it without braces. A Byte value is written as a number on BC 27. The corpus guards the
    /// typed-value tests with `#if BC28PLUS` (record/testfield/, corpus bump 17). Not consumed yet.
    TestFieldTypedValueTexts,
    /// `File.Download` with no client to receive the file (an OnPrem test run) is probed only from BC 28: the guarded test
    /// compiles on 28 and later and has no BC 27 counterpart (al-language-onprem/streams/files/file-type/FileQProbes.al:92, corpus bump 24).
    /// Not consumed yet; the test is refused by the runtime today.
    FileDownloadWithoutClientFrom28,
    /// The permission shape probes of writer Y90 (a page trigger or an Execute call that reaches an object granted by name,
    /// the exact Part lookups) are tests on BC 28 and later only: on BC 27 the Linux container disagrees with Windows 27.5, a
    /// Linux suspect, so the corpus keeps them as comments there (`#if BC28PLUS`, permissions/permission-sets/). Not
    /// consumed: the runtime has no BC 27 value to give them.
    PermissionShapeProbesFrom28,
    /// `HttpHeaders.Add` with a name of blanks raises `InvalidHeader:Format` from BC 29 and `InvalidHeader:Argument` on BC 28
    /// (http/HttpHeaders.al:304-308).
    HttpBlankHeaderNameIsFormatFrom29,
    /// The header name rules of `HttpHeaders.Add` are probed from BC 28: the test is `#if BC28PLUS` (http/HttpHeaders.al:282).
    HttpHeaderNameRulesProbedFrom28,
    /// A query with `ReadState = ReadCommitted` needs app runtime 18.0, so it compiles from BC 29 only; `ReadShared` compiles on
    /// 27.5, 28.5 and 29.0 (queries/TestQueryReadStateContracts.al:10, the BC29PLUS guards). Not consumed yet.
    QueryReadCommittedFrom29,
    /// `DataTransfer.AddDestinationFilter` needs app runtime 17: the corpus tests are compiled from BC 28 on and BC 27 refuses the
    /// method at compile time (install-upgrade/AsDataTransferDestFilter.al, AsDtInstallRead.al, AsDtInstaller.al; must-not-compile
    /// case 0365; corpus bump 28). Not consumed yet.
    DataTransferAddDestinationFilterFrom28,
    /// A `case` over a Time with a `0T:` label runs from BC 29; on BC 28.5 the server's generated C# for the codeunit does not compile
    /// (types/TestCaseContracts.al:391-416, corpus bump 28). Not consumed yet.
    CaseTimeZeroLabelFrom29,
    /// A count FlowField whose filter links a BigInteger source field to an Integer field (`Big = field(Id)`) counts from BC 29;
    /// before, CalcFields raises `The following fields must have the same type` (`DB:TypeMisMatch`)
    /// (record/flowfields/BmFlowFieldConversions.al:166-186, corpus bump 28).
    FlowFieldCountFilterBigIntegerFromIntegerFrom29,
    /// `Format` of a Decimal field with `AutoFormatType = 1` (an amount) rounds to 2 decimals from BC 28, under the default format
    /// and under `<Standard Format,2>` and format number 2 or 9; BC 27 writes every digit
    /// (format-evaluate/AtPrecisionStandardFormat2.al:684-723, :749-788; corpus bump 49). Consumed by
    /// `al-builtins` `format_decimal_field` through `FormatCtx::format_gate`, for a type 1 field without AutoFormatExpression, and
    /// by `al-vm` `column_formatter.rs`: the `decimalformatter` of a report column over a type 1 field with DecimalPlaces 0:3 is
    /// `#,##0.00` from BC 28 and `#,##0.###` on BC 27 (reports/dataset/ReportColumnFormatsHeaderRest.al:123, :125).
    AutoFormatAmountFieldRoundsFrom28,
    /// Microsoft's test runner leaves six frames below the test procedure in the full call stack text on BC 27.5 and none from
    /// BC 28 (session-system/callstack/CallstackFullText.al:106, corpus bump e01709f4). Corpus bump 1110c adds the per-frame pins
    /// (session-system/callstack/CallstackRunnerFrames.al:31). Consumed by `al-testrun` runtime/run.rs `runner_frames`.
    CallStackRunnerFramesGoneFrom28,
    /// The corpus CI runs a test codeunit without handlers through BC's TestRunnerHub from BC 28, under the codeunit's
    /// `RequiredTestIsolation`; on BC 27 it runs every codeunit under runner 130450 (Codeunit isolation). A difference of the
    /// CI's harness, not of the platform (codeunits/run-onrun/QuCommitIsolation.al:10-16, 36-39; the BC28PLUS
    /// guards of codeunits/run-onrun/RqIsolationModes.al mark the same difference, :38-41). Consumed by
    /// `al-test-cli` (`RunOptions::required_isolation`). The same harness difference keeps the Test Runner app's frames out of
    /// `NavApp.GetCallerCallstackModuleInfos()` from BC 28 on, so collections/SsCallerModulesTestRunner.al runs on BC 27 only
    /// (`#if not BC28PLUS`, :7-9).
    TestRunnerHubRequiredIsolationFrom28,
    /// The License Permission row of a page object at the top of the object range (2000000000 and 2000000001) has execute
    /// permission only from BC 28 (permissions/permission-sets/SsLicensePermissionObjects.al:106-109, :114-117, `#if BC28PLUS`). Consumed by the License Permission provider (al-vm platform/host_tables.rs).
    /// Pages 2000000002 and 2000000004 narrow the same way from BC 28 (metadata/platform-tables/LicensePermissionRows.al:443,
    /// :448).
    LicensePermissionTopRangePageFrom28,
    /// A page control bound to an Option field of another record variable of the page shows the field's OptionCaption from BC 29
    /// (Windows and the Linux CI legs); BC 27 and 28 show the member names on the Linux CI legs only, a Linux suspect whose Windows
    /// check is queued (pages/controls/SaOtherRecordControl.al:13-15, the BC29PLUS guards). Consumed by `al-vm`
    /// pages/format.rs `control_format`: before 29 such a control is refused.
    OtherRecordOptionCaptionFrom29,
    /// Corpus bump 61 pinned that `MediaSet.ImportFile` of a .jpg file holding a JPEG keeps the file's bytes on BC 29 and BC 27
    /// and 28 re-encode it. Corpus bump 62 dropped that assertion (Windows BC 29.0 re-encodes it, the Linux image keeps it; corpus
    /// issue 723), so `MediaSet.ExportFile` no longer consumes this gate. Its one consumer is the registered assumption
    /// `media-exportstream-jfif-dpi-jpeg-kept` (al-builtins media.rs, a Windows BC 29.0 probe); the evidence is the BC 29 guard of
    /// the same file for the export of an imported media (MediaFiles.al:515). To remove once that probe lands in the corpus.
    JpegMediaSetKeptFrom29,
    /// From BC 29 the .NET trace of an error raised in a procedure of another codeunit that an OnRun calls has a
    /// `ValueTaskExtensions.ManualResetValueTaskSource`1.GetResult(Int16 token)` frame between the two codeunits; BC 27.5 and 28.5
    /// do not (al-language-onprem-dotnet/dotnet/dotnet/AzLastErrorObject.al:212-216 ToString_OtherCodeunit). Consumed by `al-vm`
    /// dotnet/last_error.rs `exception_text`.
    ExceptionTraceValueTaskFrameFrom29,
    /// The .NET runtime of the service tier is .NET 10 from BC 29, .NET 8 before: the error for a service-tier object assigned
    /// to a `[RunOnClient]` variable names `System.Private.CoreLib, Version=10.0.0.0` on BC 29 and `Version=8.0.0.0` on BC 27.5
    /// and 28.5 (al-language-onprem-dotnet/dotnet/runonclient/BgRunOnClient.al:443-447,
    /// Y16_RunOnClient_AssignBetweenClientAndServerVariables). Consumed by `al-vm` dotnet/mod.rs `run_on_client_assign`.
    DotNetRuntime10From29,
    /// Base Application's `Sales Order List` and `Sales Invoice` pages have no `Statistics` action from BC 29 (replaced by
    /// `SalesOrderStatistics` and `SalesStatistics`): a page extension anchored on it and a TestPage member that names it
    /// do not compile there (pages/statistics-compatibility/TestStatisticsCompatibility.al:9, must-not-compile cases 2971
    /// and 2972, corpus PR 1152). An app difference the compile of Microsoft's source shows; not consumed.
    LegacyStatisticsActionGoneFrom29,
    /// A test runner codeunit's OnAfterTestRun for the test codeunit itself (FunctionName '') is not called after the test
    /// codeunit's OnRun failed on BC 29; BC 27.5 and 28.5 call it with IsSuccess false (corpus
    /// tests/al-language-isolation-probe/src/RpReader.Codeunit.al:119-125 and :195-202, probe runners 61330 and 61331,
    /// Windows nightly). Consumed by `al-testrun` runtime/al_runner.rs `Steps::around_codeunit`.
    NoCodeunitAfterTestRunAfterFailedOnRunFrom29,
    /// A list action that deletes two or three worksheet lines of a filtered page and leaves Rec on a key no row has runs
    /// OnNewRecord and OnAfterGetCurrRecord once on BC 28, twice on BC 27 and from BC 29 (pages/lt-outside-worksheet-2/
    /// RtFilteredGoneRow.al:662 TD_LeavesKey_Line1WithUpdate_ThreeLines, guarded `#if BC28PLUS and not BC29PLUS`; two lines:
    /// the same file's :685 TD_LeavesKey_Line1WithUpdate_TwoLines and testpage/Y1WorksheetPostLog.al:165,181,
    /// al-runner issue 6292). BC 28
    /// only: [`Gate::ThreeLineLeavesKeyTwiceAgainFrom29`] ends it. Consumed by `al-vm` pages/post_left_new_line.rs (the
    /// `rec_moved_other` settle of a list action; there also for two rows on the new-row line,
    /// testpage/R7821JournalPostVariants.al:416).
    ThreeLineLeavesKeyOnceFrom28,
    /// A move (Next, Previous, First, Last, GoToKey) of a plain list onto a row that a deletion by code took from the table
    /// since the list read it: BC 27 re-reads the rows around the row the cursor stands on and stays there; BC 28 answers the
    /// failed move with a read of the cursor row, then (Previous, First, Last) goes on to the next live row in the direction
    /// (pages/deleted-rows/Y80GoneRows.al:1677-2240, the `#elif BC28PLUS` branches of the Y80_Moved_All_* and
    /// Y80_Moved_NoNew_* tests). BC 28 only: [`Gate::MovedOntoDeletedRefreshesAgainFrom29`] ends it. Consumed by `al-vm`
    /// pages/moved_onto_deleted.rs.
    MovedOntoDeletedStaysFrom28,
    /// The end of [`Gate::MovedOntoDeletedStaysFrom28`]: from BC 29 the rows are re-read as on BC 27
    /// (pages/deleted-rows/Y80GoneRows.al:1677). Consumed with it.
    MovedOntoDeletedRefreshesAgainFrom29,
    /// From BC 28 a TestPage read of `Value()` on a page-extension control whose source is a bare quoted name of a
    /// table-extension field (`field("LT WD Profile"; "LT WD Profile Code")`, no `Rec.`) raises TestFieldNotFound; on BC 27
    /// it raises no error (testpage/WdBareQuotedField.al:185 WD_BareNameExt_ValueReadError, guarded `#if BC28PLUS`,
    /// al-runner issue 6314). Consumed by `al-vm` pages/controls.rs.
    ExtControlBareQuotedSourceNotFoundFrom28,
    /// The end of [`Gate::ThreeLineLeavesKeyOnceFrom28`]: from BC 29 the triggers run twice again, as on BC 27
    /// (pages/RtFilteredGoneRow.al:662). Consumed with it.
    ThreeLineLeavesKeyTwiceAgainFrom29,
    /// The platform table "Report Layout List" lists the column "Layout Status" from BC 28, and "Layout Subtype",
    /// "HeaderFooterPart" and "ThemePart" from BC 29 (metadata/platform-tables/UgReportLayoutList.al:116-123,
    /// 150-157, corpus master 21a41286). Not consumed yet: ReportLayoutList_AllColumns_* are refused on every major.
    ReportLayoutListColumnsFrom28,
    /// In a list in a secondary key whose OnDrillDown turned MarkedOnly on, First and Next without an outside refresh give
    /// `true/1/1` and `false/1/1` on BC 28, and `true/2/2` and `true/1/1` on BC 27 and from BC 29 (pages/lt-y15/
    /// Y15ReapplyMarksSecondaryKey.al:336 Y15_SK_MovesWithoutRefresh, checked on Windows BC 28.5). BC 28 only:
    /// [`Gate::MarkedSecondaryKeyMovesAgainFrom29`] ends it. Not consumed yet: the test is refused on every major.
    MarkedSecondaryKeyMovesFrom28,
    /// The end of [`Gate::MarkedSecondaryKeyMovesFrom28`]: from BC 29 the moves give the BC 27 values again
    /// (testpage/Y15ReapplyMarksSecondaryKey.al:336). Not consumed yet.
    MarkedSecondaryKeyMovesAgainFrom29,
    /// After an action of a list with OnAfterGetRecord and OnAfterGetCurrRecord filtered the view down to no row and called
    /// CurrPage.Update, OnAfterGetRecord runs for every other row of the old view on BC 28, and once, for the row before the
    /// current one, on BC 27 and from BC 29 (pages/actions/ActionFilterEmptyView.al:226 Action_NoRowsLeft_UpdateFalse_Moves,
    /// :322 Action_NoRowsLeft_FromLaterRow_UpdateFalse, guarded `#if BC28PLUS and not BC29PLUS`; al-runner issue 6945). BC 28
    /// only: [`Gate::EmptyActionViewOneRowAgainFrom29`] ends it. Consumed by `al-vm` pages/empty_after_action.rs
    /// (`empty_view_after_action`).
    EmptyActionViewEveryRowFrom28,
    /// The end of [`Gate::EmptyActionViewEveryRowFrom28`]: from BC 29 OnAfterGetRecord runs once again, as on BC 27
    /// (pages/actions/ActionFilterEmptyView.al:226). Consumed with it.
    EmptyActionViewOneRowAgainFrom29,
    /// The SystemId of a row of the platform table Field is the Guid made of 2000000041, the table number and the field number
    /// from BC 28; on BC 27 it is the null Guid for every row, and `GetBySystemId` of the null Guid finds the row of table 3,
    /// field 1 (metadata/platform-tables/FieldRowSystemId.al:56-169, guarded `#if BC28PLUS`). Consumed by `al-vm`
    /// platform/fields.rs.
    FieldRowSystemIdFrom28,
    /// From BC 29 the `Permissions` property of a table is no object grant of the code of its table extensions (the OnInsert
    /// trigger, a procedure of the extension); on BC 27 and 28 it is (permissions/testpermissions/Y19PermExtAndCompose.al:318,
    /// 333, 339, 349, 364, 370, the `#if BC29PLUS` guards of PC_B_ExtensionCode for b13, b14, b17, b18, b23, b24, b27 and b28). Consumed by `al-vm`
    /// permissions/permission_probed/extension_code.rs.
    ExtensionCodeWithoutBaseTableGrantFrom29,
    /// From BC 29 a TestPage's OpenEdit of a ReportPreview page opens it; on BC 27 and 28 the open raises "The identifier
    /// 'ReportLayoutFormat' could not be found." (testpage/GetFieldByControlId.al:2648-2652 ReportPreview_GetFieldMissingId,
    /// guarded `#if BC27PLUS and not BC29PLUS`, page 97741 at :2338). Consumed by `al-vm` pages/open/report_preview.rs.
    ReportPreviewTestPageOpensFrom29,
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
        Gate::ReportPreviewTestPageOpensFrom29,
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
            | Gate::ExtensionCodeWithoutBaseTableGrantFrom29
            | Gate::ReportPreviewTestPageOpensFrom29 => 29,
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
                Evidence {
                    file: "session-system/callstack/CallstackFullText.al",
                    lines: "106",
                },
                Evidence {
                    file: "session-system/callstack/CallstackRunnerFrames.al",
                    lines: "31,69,107,145,183,221,259,297,694",
                },
            ],
            Gate::JpegMediaSetKeptFrom29 => &[Evidence {
                file: "../al-language-onprem/streams/media/MediaFiles.al",
                lines: "515",
            }],
            Gate::FlowFieldCountFilterBigIntegerFromIntegerFrom29 => &[Evidence {
                file: "record/flowfields/BmFlowFieldConversions.al",
                lines: "38,95,127,147,155,176,181",
            }],
            Gate::CaseTimeZeroLabelFrom29 => &[Evidence {
                file: "types/TestCaseContracts.al",
                lines: "391,399,416",
            }],
            Gate::DataTransferAddDestinationFilterFrom28 => &[
                Evidence {
                    file: "install-upgrade/AsDataTransferDestFilter.al",
                    lines: "9",
                },
                Evidence {
                    file: "install-upgrade/AsDtInstallRead.al",
                    lines: "135",
                },
                Evidence {
                    file: "install-upgrade/AsDtInstaller.al",
                    lines: "26,182",
                },
            ],
            Gate::FlowFieldSumIntegerIntoBigInteger => &[
                Evidence {
                    file: "record/TestCalcFormulaValidationTests.Codeunit.al",
                    lines: "205,227",
                },
                Evidence {
                    file: "record/TestProbeCalcFieldsContracts.al",
                    lines: "120,125",
                },
                Evidence {
                    file: "record/flowfields/W4CalcFields.al",
                    lines: "31",
                },
            ],
            Gate::FlowFieldMinMaxOverRowVersionRefused => &[
                Evidence {
                    file: "record/TestCalcFormulaSystemFieldsTests.Codeunit.al",
                    lines: "298,306,353",
                },
                Evidence {
                    file: "record/flowfields/W4CalcFields.al",
                    lines: "105",
                },
            ],
            Gate::SuperPermissionSetIgnoresAppId => &[Evidence {
                file: "permissions/TestMetadataPermissionSet.al",
                lines: "98,106",
            }],
            Gate::PermissionObjectNameLongerFrom29 => &[Evidence {
                file: "permissions/W6PermissionColumns.al",
                lines: "122",
            }],
            Gate::BigIntegerToEnumVariableFrom29 => &[
                Evidence {
                    file: "types/operators-expressions/Y31ConvCd.al",
                    lines: "1998,2093",
                },
                Evidence {
                    file: "types/operators-expressions/Y31ConvCmp.al",
                    lines: "928,957,1145,1153",
                },
                Evidence {
                    file: "types/operators-expressions/Y31ConvCv.al",
                    lines: "1218,1271,1449,1658",
                },
                Evidence {
                    file: "types/operators-expressions/Y31ConvSus.al",
                    lines: "9,88,127,192",
                },
                Evidence {
                    file: "streams/AuEdgeTests.al",
                    lines: "72",
                },
                Evidence {
                    file: "types/enum-option/BigIntToEnumOption.al",
                    lines: "8,28,39,145",
                },
            ],
            Gate::ReportLayoutSelectionPartNamesFrom29 => &[
                Evidence {
                    file: "metadata/platform-tables/AwTests.al",
                    lines: "227,243,259,275,291",
                },
                Evidence {
                    file: "reports/AqTests.al",
                    lines: "275,291",
                },
                Evidence {
                    file: "metadata/platform-tables/PtCloudTables.al",
                    lines: "109,115,121,129",
                },
            ],
            Gate::GetTextArgumentEvaluateErrorFrom28 => &[
                Evidence {
                    file: "record/crud/AsGetTextKey.al",
                    lines: "95,110,152,167",
                },
                Evidence {
                    file: "record/crud/GetWithTextArgument.al",
                    lines: "103,109,115,150,155",
                },
            ],
            Gate::FieldRowSystemIdFrom28 => &[Evidence {
                file: "metadata/platform-tables/FieldRowSystemId.al",
                lines: "56,74,94,115,136,160,163",
            }],
            Gate::EmptyTableFindExcludeFlagFrom28 => &[Evidence {
                file: "errors/last-error/FindEmptyTableExcludeFlag.al",
                lines: "76",
            }],
            Gate::ReportLayoutListColumnsFrom28 => REPORT_LAYOUT_LIST_COLUMNS_EVIDENCE,
            Gate::MarkedSecondaryKeyMovesFrom28 | Gate::MarkedSecondaryKeyMovesAgainFrom29 => &[Evidence {
                file: "testpage/Y15ReapplyMarksSecondaryKey.al",
                lines: "336",
            }],
            Gate::ThreeLineLeavesKeyOnceFrom28 | Gate::ThreeLineLeavesKeyTwiceAgainFrom29 => {
                THREE_LINE_LEAVES_KEY_EVIDENCE
            }
            Gate::BracketedRecordIdNameWithoutNamespaceFrom28 => BRACKETED_RECORD_ID_NAME_EVIDENCE,
            Gate::MediaFieldRefFilterArgumentEvaluateErrorFrom28 => MEDIA_FIELDREF_FILTER_ARGUMENT_EVIDENCE,
            Gate::RecordRefIsDirtyFrom28 => RECORD_REF_IS_DIRTY_EVIDENCE,
            Gate::ReportPartNamePropertiesFrom29 => &[
                // A layout's Subtype, HeaderFooterPart and ThemePart compile from BC 29 (must-not-compile 0802-0804; corpus bump to dd02a9fc).
                Evidence {
                    file: "reports/layouts-saveas/ReportExtLayoutListColumns.al",
                    lines: "77,135,256",
                },
                Evidence {
                    file: "metadata/platform-tables/BaLayoutNoSubtype.al",
                    lines: "40,93,102",
                },
                Evidence {
                    file: "reports/AqParts.al",
                    lines: "10",
                },
                Evidence {
                    file: "reports/runtime/YReportPropsTests.al",
                    lines: "45,60,75,90,105,120,135,151,169,187,237",
                },
                Evidence {
                    file: "reports/request-page/YRequestPageTests.al",
                    lines: "398",
                },
                Evidence {
                    file: "reports/runtime/YReportExt.al",
                    lines: "176,195,216",
                },
                Evidence {
                    file: "reports/runtime/YReportParts.al",
                    lines: "11",
                },
            ],
            Gate::RequestPageExtensionRecordTriggerOrderFrom28 => &[Evidence {
                file: "testpage/ABTests.al",
                lines: "1236",
            }],
            Gate::MetadataNotFoundNamesTheCallerFrom28 => &[
                Evidence {
                    file: "reports/layouts-saveas/TValidateLayout.al",
                    lines: "144,150",
                },
                // The layout members and DefaultLayout for a missing report id, called from the test method.
                Evidence {
                    file: "reports/request-page/P105LytInitSM.al",
                    lines: "170,187,204,221",
                },
            ],
            Gate::FullyQualifiedNameRunAndOpenFrom28 => FULLY_QUALIFIED_NAME_RUN_EVIDENCE,
            Gate::ControlAddInNotInstantiatedErrorFrom28 => &[Evidence {
                file: "testpage/ACControlAddIn.al",
                lines: "99",
            }],
            Gate::WindowsLanguageRowsFrom29 => &[
                Evidence {
                    file: "record/table-properties/Y39WindowsLanguageTable.al",
                    lines: "31,361",
                },
                Evidence {
                    file: "metadata/platform-tables/AgWindowsLanguage.al",
                    lines: "58",
                },
            ],
            Gate::DatasetHeaderCompanyAddressLinesFrom29 => &[Evidence {
                file: "reports/dataset/AhDatasetHeader.al",
                lines: "9",
            }],
            Gate::ReportSaveAsInherentPermissionsFrom29 => REPORT_SAVE_AS_INHERENT_PERMISSIONS_EVIDENCE,
            Gate::LegacyStatisticsActionGoneFrom29 => LEGACY_STATISTICS_EVIDENCE,
            Gate::NoCodeunitAfterTestRunAfterFailedOnRunFrom29 => NO_CODEUNIT_AFTER_TEST_RUN_EVIDENCE,
            Gate::ExtensionCodeWithoutBaseTableGrantFrom29 => EXTENSION_CODE_WITHOUT_BASE_TABLE_GRANT_EVIDENCE,
            Gate::ReportPreviewTestPageOpensFrom29 => &[Evidence {
                file: "testpage/GetFieldByControlId.al",
                lines: "2648",
            }],
            Gate::ObsoleteRequiredPendingAttributeFrom29 => &[Evidence {
                file: "reports/runtime/ACAttributes.al",
                lines: "146",
            }],
            Gate::ModuleInfoAndNavAppResourceMethodsFrom29 => &[Evidence {
                file: "session-system/ACBc29ModuleNavApp.al",
                lines: "7",
            }],
            Gate::DataSourceAndTestHandlerContextFrom29 => &[Evidence {
                file: "permissions/ACContexts.al",
                lines: "10",
            }],
            Gate::McpConfigurationFrom29 => &[Evidence {
                file: "metadata/session-system/Y71McpConfigCard.al",
                lines: "12",
            }],
            Gate::IsolatedStorageIsolationLevelOverloadsFrom29 => &[Evidence {
                file: "session-system/ACIsolatedStorageIsolation.al",
                lines: "7",
            }],
            Gate::ExtControlBareQuotedSourceNotFoundFrom28 => &[Evidence {
                file: "testpage/WdBareQuotedField.al",
                lines: "185",
            }],
            Gate::RecordIsDirtyFrom29 => &[
                Evidence {
                    file: "events/binding-senders/WithStatementAmbiguous.al",
                    lines: "254,266,276,380",
                },
                Evidence {
                    file: "record/ACRecordIsDirty.al",
                    lines: "7",
                },
                Evidence {
                    file: "record/Y8RecordIsDirtyShapes.al",
                    lines: "18",
                },
            ],
            Gate::PartLineBeforeHostKeyFrom28 => &[Evidence {
                file: "pages/parts/PartLineBeforeHostKey.al",
                lines: "322",
            }],
            Gate::QueryAggregateOverBigInteger => &[Evidence {
                file: "queries/W7QueryAggregates.al",
                lines: "148",
            }],
            Gate::FromBase64InvalidTextRaises => &[Evidence {
                file: "types/PVBase64.al",
                lines: "145",
            }],
            Gate::TableFilterEvaluateError => &[Evidence {
                file: "record/W4PlatformAndMeta.al",
                lines: "288,298,304,761",
            }],
            Gate::ConversionErrorTextsFrom28 => &[
                Evidence {
                    file: "pages/enum-setvalue-blank/BeEnumSetValueBlank.al",
                    lines: "541,760,999,1218",
                },
                Evidence {
                    file: "streams/DdStreamLeads.al",
                    lines: "540",
                },
                Evidence {
                    file: "errors/error-texts/ErTRuntimeErrors.al",
                    lines: "13",
                },
                Evidence {
                    file: "http/HttpHeaders.al",
                    lines: "282,304",
                },
                Evidence {
                    file: "record/crud/RcAGetFind.al",
                    lines: "200",
                },
                Evidence {
                    file: "recordref-fieldref/recordref/RfTFieldFilters.al",
                    lines: "118",
                },
                Evidence {
                    file: "recordref-fieldref/recordref/RfTValues.al",
                    lines: "178",
                },
                Evidence {
                    file: "pages/enum-setvalue-blank/BlankMemberCaptionForms.al",
                    lines: "179,224,269",
                },
                Evidence {
                    file: "reports/request-page/RequestPageOptionFieldOfGlobalRecord.al",
                    lines: "205,267,329,393,460",
                },
            ],
            Gate::InterfaceListCodeunitFrom29 => &[
                Evidence {
                    file: "codeunits/interfaces/OjT71052.al",
                    lines: "43",
                },
                Evidence {
                    file: "collections/CsCollections.al",
                    lines: "332",
                },
                Evidence {
                    file: "collections/CsDictInterface.al",
                    lines: "9",
                },
            ],
            Gate::BigIntegerLiteralInControlExpressionFrom28 => &[Evidence {
                file: "testpage/CcPageLeads.al",
                lines: "801",
            }],
            Gate::ProbedValuesDifferFrom28 => PROBED_VALUES_DIFFER_FROM_28,
            Gate::ProbedValuesDifferFrom29 => PROBED_VALUES_DIFFER_FROM_29,
            Gate::Base64TextIsWindows1252From28 => BASE64_TEXT_IS_WINDOWS_1252_EVIDENCE,
            Gate::TestFieldTypedValueTexts => &[
                Evidence {
                    file: "record/testfield/AsTestFieldTexts.al",
                    lines: "41,60,140,163",
                },
                Evidence {
                    file: "record/testfield/FieldRefTestFieldTypedNumeric.al",
                    lines: "143,165,175,207",
                },
                Evidence {
                    file: "record/testfield/FieldRefTestFieldTypedOther.al",
                    lines: "137,159,169,201",
                },
                Evidence {
                    file: "record/testfield/RecordTestFieldTypedOther.al",
                    lines: "121,139,149,177",
                },
                Evidence {
                    file: "record/testfield/RecordTestFieldWrongTypeGuidOnText.al",
                    lines: "8,53,60,67,75",
                },
                // Corpus bump 24: the Guid and Byte texts again, per value type (a Guid field against a Guid, a Byte on a Number field).
                Evidence {
                    file: "record/testfield/RecordTestFieldGroupB.al",
                    lines: "30,72,78,84",
                },
                Evidence {
                    file: "recordref-fieldref/fieldref/FieldRefTestFieldGroupA.al",
                    lines: "260,306,312,318",
                },
                Evidence {
                    file: "recordref-fieldref/fieldref/FieldRefTestFieldGroupB.al",
                    lines: "486,532,538,544",
                },
            ],
            Gate::HttpBlankHeaderNameIsFormatFrom29 => &[Evidence {
                file: "http/HttpHeaders.al",
                lines: "304-308",
            }],
            Gate::TestRunnerHubRequiredIsolationFrom28 => &[
                // A number sequence a later test of the codeunit sees under the hub's Function isolation (corpus bump to dd02a9fc).
                Evidence {
                    file: "codeunits/run-onrun/SeqNextHubFunction.al",
                    lines: "278,367,455,465",
                },
                Evidence {
                    file: "codeunits/run-onrun/QuCommitIsolation.al",
                    lines: "443,531,724",
                },
                Evidence {
                    file: "codeunits/run-onrun/RqIsolationModes.al",
                    lines: "357,419,493,578,600,625",
                },
                Evidence {
                    file: "collections/SsCallerModulesTestRunner.al",
                    lines: "9",
                },
            ],
            Gate::LicensePermissionTopRangePageFrom28 => &[
                Evidence {
                    file: "permissions/permission-sets/SsLicensePermissionObjects.al",
                    lines: "106,114",
                },
                Evidence {
                    file: "metadata/platform-tables/LicensePermissionRows.al",
                    lines: "443,448",
                },
            ],
            Gate::QueryReadCommittedFrom29 => &[Evidence {
                file: "queries/TestQueryReadStateContracts.al",
                lines: "56,120,146,151,155,159",
            }],
            Gate::HttpHeaderNameRulesProbedFrom28 => &[Evidence {
                file: "http/HttpHeaders.al",
                lines: "282",
            }],
            Gate::PermissionShapeProbesFrom28 => PERMISSION_SHAPE_PROBES_EVIDENCE,
            Gate::FileDownloadWithoutClientFrom28 => &[Evidence {
                file: "../al-language-onprem/streams/files/file-type/FileQProbes.al",
                lines: "92",
            }],
            Gate::MediaExportFirstBytesProbedFrom29 => &[Evidence {
                file: "types/W7Media.al",
                lines: "134,145",
            }],
            Gate::FeatureKeyListChangedFrom28 => &[Evidence {
                file: "record/TestFieldLenAndFeatureKeyContracts.al",
                lines: "97",
            }],
            Gate::ReportSaveAsDataItemIdentity => REPORT_SAVE_AS_DATA_ITEM_IDENTITY_EVIDENCE,
        }
    }

    /// The evidence of the first gates of `evidence` (split out to keep that function short).
    fn evidence_of_first_gates(self) -> &'static [Evidence] {
        match self {
            Gate::ReportSaveAsXmlHeaderHasCompanyBlock => &[
                Evidence {
                    file: "reports/runtime/BdRegionTests.al",
                    lines: "125,142,159,176",
                },
                Evidence {
                    file: "text/TestReportSaveAsDatasetContracts.al",
                    lines: "243",
                },
                Evidence {
                    file: "reports/W3ReportDataset.al",
                    lines: "164,209",
                },
                // Report.WordXmlPart: ReportCaption and CompanyMetadata in BCReportInformation from BC 29 (corpus PR 1145).
                Evidence {
                    file: "reports/WordXmlPartNames.al",
                    lines: "647,663,679",
                },
            ],
            Gate::OtherRecordOptionCaptionFrom29 => &[
                Evidence {
                    file: "pages/controls/SaOtherRecordControl.al",
                    lines: "284,290,295,300",
                },
                // A control bound to another record's Option field: the caption from BC 29 (corpus PR 1135, al-runner issue 7005).
                Evidence {
                    file: "pages/controls/OtherRecordOptionMembers.al",
                    lines: "154,163,203,212",
                },
            ],
            Gate::EmptyActionViewEveryRowFrom28 | Gate::EmptyActionViewOneRowAgainFrom29 => &[Evidence {
                file: "pages/actions/ActionFilterEmptyView.al",
                lines: "236,261,287,310,332,353,376,404",
            }],
            Gate::DefaultInterfaceMethodsFrom29 => &[
                Evidence {
                    file: "codeunits/CwDefaultInterfaceMethods.al",
                    lines: "19",
                },
                // `this.Member()` in a default interface body (corpus PR 1118).
                Evidence {
                    file: "codeunits/interfaces/R6924dThisInDefaultBody.al",
                    lines: "11",
                },
            ],
            Gate::GuidFieldRefEvaluateFalseClearsLastErrorFrom28 => &[Evidence {
                file: "recordref-fieldref/N582EvalFieldRefUnused.al",
                lines: "264,273,282",
            }],
            Gate::MovedOntoDeletedStaysFrom28 | Gate::MovedOntoDeletedRefreshesAgainFrom29 => &[Evidence {
                file: "pages/deleted-rows/Y80GoneRows.al",
                lines: "1677,1715,1785,1854,1922,1960,1998,2068,2137,2205",
            }],
            Gate::PlatformMetadataColumnsFrom29 => &[
                // The Field table lists the system fields 2000000005-8 of a table from BC 29 (corpus bump to dd02a9fc).
                Evidence {
                    file: "metadata/platform-tables/FieldRelationFieldNoReaders.al",
                    lines: "250,273,370",
                },
                // The Tenant Report Layout columns "Layout Status" and "Layout Subtype" (corpus bump to bbfbf855).
                Evidence {
                    file: "reports/runtime/Y6TenantReportLayoutRows.al",
                    lines: "157,249,311",
                },
                // Stored layout length of an Insert on Tenant Report Layout from resource layouts (al-runner issue 6924; corpus PR 1194).
                Evidence {
                    file: "reports/runtime/TrlResourceRows.al",
                    lines: "256,265,343",
                },
                Evidence {
                    file: "metadata/platform-tables/Y35UserNameFieldRows.al",
                    lines: "86,104,144",
                },
                Evidence {
                    file: "record/system-fields/W6SystemFieldStamps.al",
                    lines: "182",
                },
                Evidence {
                    file: "metadata/W6AllObj.al",
                    lines: "207,212",
                },
                Evidence {
                    file: "metadata/W6FieldKeyRows.al",
                    lines: "167,262",
                },
                Evidence {
                    file: "metadata/W6TableCodeunitMetadata.al",
                    lines: "258",
                },
                Evidence {
                    file: "recordref-fieldref/recordref/P92Fields.al",
                    lines: "72",
                },
                // The four user-name system fields in the Field rows of a table (corpus bump 54).
                Evidence {
                    file: "types/AjMisc.al",
                    lines: "612,626,640",
                },
                // A temporary copy of the Field row of a user-name system field (al-runner issue 6313; the file is `#if BC29PLUS`).
                Evidence {
                    file: "metadata/WcFieldRowCopy.al",
                    lines: "9",
                },
                // FieldRef of the user-name system field SystemCreatedByUserName (field 2000000005).
                Evidence {
                    file: "recordref-fieldref/fieldref/Y66FieldRefLengthTypes.al",
                    lines: "99,107",
                },
            ],
            Gate::AutoFormatAmountFieldRoundsFrom28 => &[
                Evidence {
                    file: "format-evaluate/format-matrix/FMFields.al",
                    lines: "235,273",
                },
                Evidence {
                    file: "reports/dataset/ReportColumnFormatsHeaderRest.al",
                    lines: "123,125",
                },
                Evidence {
                    file: "format-evaluate/AtPrecisionStandardFormat2.al",
                    lines: "684,697,749,762",
                },
                Evidence {
                    file: "text/text-methods/RwDecimalFieldPlaces.al",
                    lines: "99,104,127,132,155,160,183,188",
                },
                // The amount field (AutoFormatType 1) under the digit codes of a partner app's fixed-width string
                // (al-runner issue 6901; corpus PR 1104).
                Evidence {
                    file: "language/R6901DecimalFieldFormat.al",
                    lines: "104,110,116,133",
                },
                // AutoFormatType 1, 4 and 5 without an expression, in StrSubstNo and Format (al-builtins format_auto_format_field).
                Evidence {
                    file: "text/text-methods/SaUnitAmountSubst.al",
                    lines: "193,199,204,216",
                },
                // The same amount field with DecimalPlaces 0:3: Format and the decimalformatter of its SaveAs Xml column
                // (corpus bump to 2d500123).
                Evidence {
                    file: "reports/dataset/ReportColumnFormatsHeaderRest.al",
                    lines: "122,127",
                },
            ],
            Gate::DotNetRuntime10From29 => &[Evidence {
                file: "../al-language-onprem-dotnet/dotnet/runonclient/BgRunOnClient.al",
                lines: "443",
            }],
            Gate::ExceptionTraceValueTaskFrameFrom29 => &[Evidence {
                file: "../al-language-onprem-dotnet/dotnet/dotnet/AzLastErrorObject.al",
                lines: "212",
            }],
            Gate::OptionFieldRefSetEvaluateErrorFrom28 => &[
                Evidence {
                    file: "record/table-properties/UTableCdsOrdinals.al",
                    lines: "170,175",
                },
                // FieldRef.Validate of an Option field from a text that is not a value.
                Evidence {
                    file: "text/text-methods/Y49FieldRefIntoText.al",
                    lines: "307",
                },
                // FieldRef.Value := a member name, caption or translation of an Option field, in session language 1033 and 2067.
                Evidence {
                    file: "format-evaluate/EnumCaptionReaders.al",
                    lines: "1135,1144,1153,1172,1181",
                },
            ],
            Gate::EnumFieldRefValidateCaptionEvaluateErrorFrom28 => &[Evidence {
                file: "text/text-methods/Y49FieldRefIntoText.al",
                lines: "307",
            }],
            Gate::FieldRefTextNumberEvaluateErrorFrom28 => FIELDREF_TEXT_NUMBER_EVALUATE_ERROR_EVIDENCE,
            Gate::EnvironmentPreviewRingsFrom28 => &[Evidence {
                file: "types/PVEnvironment.al",
                lines: "35,55",
            }],
            Gate::FieldClassKeyFieldReferenceFrom28 => &[
                Evidence {
                    file: "format-evaluate/SoEvaluateSystemOptions.al",
                    lines: "3560,3657,3669,3674,3679,3685,3692,3699,3706,3713,3743",
                },
                Evidence {
                    file: "format-evaluate/SoEvaluateSystemOptionsHidden.al",
                    lines: "1646,1691,1733",
                },
            ],
            Gate::JsonSelectTokensListFrom28 => &[
                Evidence {
                    file: "json/DcJsonLeads.al",
                    lines: "388",
                },
                Evidence {
                    file: "json/AyJsonTokenSelectTokens.al",
                    lines: "12",
                },
                Evidence {
                    file: "json/json/SelectTokensList.al",
                    lines: "8",
                },
                Evidence {
                    file: "json/DbJPathLeads.al",
                    lines: "379",
                },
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

/// Which list of Feature Key rows a target has (record/PFFeatureKeyColumns.al:41-94 keys them on the version of the
/// application): 27.0 (`RowsA`), 27.3 and 27.5 (`RowsB`), 28.0 (`RowsC`), 28.1 to 28.5 (`RowsD`, al-runner issue 5790) and
/// 29.0 (`RowsE`). The minors not measured (27.1, 27.2, 27.4, 28.6 and on, 29.1 and on) are not served, except on the
/// platform builds of [`NOTIFICATION_BAR_PLATFORMS`].
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FeatureKeyRows {
    Bc27_0,
    Bc27,
    Bc28_0,
    Bc28,
    Bc29,
    /// The 29.0 list and NewNotificationBar ([`NOTIFICATION_BAR_PLATFORMS`]).
    Bc29NotificationBar,
}

/// `platform`: the version of the platform's System app the run loaded, which is the platform build (the System.app of
/// the 29.0.54011.55816 artifacts is version 29.0.55782.0, the platform the corpus file FeatureKeyRowsReads290.al names
/// for that build); `None` when the run loaded none.
pub fn feature_key_rows(target: Option<&Target>, platform: Option<&str>) -> Option<FeatureKeyRows> {
    let t = target?;
    if has_new_notification_bar(t, platform) {
        return Some(FeatureKeyRows::Bc29NotificationBar);
    }
    match (t.bc.major, t.bc.minor) {
        (27, 0) => Some(FeatureKeyRows::Bc27_0),
        (27, 3 | 5) => Some(FeatureKeyRows::Bc27),
        (28, 0) => Some(FeatureKeyRows::Bc28_0),
        (28, 1..=5) => Some(FeatureKeyRows::Bc28),
        (29, 0) => Some(FeatureKeyRows::Bc29),
        _ => None,
    }
}

/// The 14-row list follows the platform build, not the application minor (record/FeatureKeyRowsReads291.al).
/// Served only on the (application minor, platform build) pairs it measured:
/// application 29.1 on platforms 29.0.57943 and 29.0.58337, W1 and DE (FeatureKeyRowsReads291.al:45-79), and
/// Application 29.0 on every platform build keeps the 13 rows (FeatureKeyRowsReads290.al:41, platform 29.0.55782; the
/// other builds are not measured, al-runner issue 8618).
const NOTIFICATION_BAR_PLATFORMS: &[(u16, u32)] = &[(1, 57943), (1, 58337)];

fn has_new_notification_bar(t: &Target, platform: Option<&str>) -> bool {
    let Some(build) = platform_build_29_0(platform) else {
        return false;
    };
    t.bc.major == 29 && NOTIFICATION_BAR_PLATFORMS.contains(&(t.bc.minor, build))
}

/// The build part N of a platform version "29.0.N.x".
fn platform_build_29_0(platform: Option<&str>) -> Option<u32> {
    let parts: Vec<&str> = platform?.split('.').collect();
    match parts[..] {
        ["29", "0", build, _] => build.parse::<u32>().ok(),
        _ => None,
    }
}

/// Why a read of the Feature Key table is refused where [`feature_key_rows`] serves no list. Application 29.1 names the
/// platform builds of [`NOTIFICATION_BAR_PLATFORMS`] it was measured on and the run's own platform.
pub fn feature_key_refusal(target: Option<&Target>, platform: Option<&str>) -> String {
    let Some(t) = target.filter(|t| (t.bc.major, t.bc.minor) == (29, 1)) else {
        return "Feature Key: its rows are served for the minors they were measured on only (docs/probes-needed.md)"
            .into();
    };
    let measured: Vec<String> = NOTIFICATION_BAR_PLATFORMS
        .iter()
        .filter(|(minor, _)| *minor == t.bc.minor)
        .map(|(_, build)| format!("29.0.{build}"))
        .collect();
    format!(
        "the rows of application 29.1 are served on the platform builds they were measured on only ({}; \
         docs/probes-needed.md), this run's platform is {}",
        measured.join(", "),
        platform.unwrap_or("not known (no System app loaded)")
    )
}

/// The name of the test runner's outermost method, which the TryFunctionWrite error names when the test method itself uses
/// the result of the TryFunction: 'RunTests' (the classic runner "Test Runner - Mgt.") on BC 27.5, 'RootMethodScope' (the
/// TestRunnerHub runner) on 28.5 and 29.0. The corpus masks the name in its asserts; the measured names are recorded in
/// corpus commit ff42e3d3 ("CU: mask the test-runner scope name in the TryFunction write errors", BC 27.5 full run
/// 39322214364) and in errors/CuTryTests.al:236-238 and CuCommitTests.al:437-439. Not a [`Gate`]: the corpus
/// has no `#if` guard for it. A major that was not measured gets `None` (the name is not pinned there); no target means the
/// newest behaviour, as [`has`] does.
pub fn test_runner_root_scope(target: Option<&Target>) -> Option<&'static str> {
    match target.map(|t| t.bc.major) {
        Some(27) => Some("RunTests"),
        Some(28 | 29) | None => Some("RootMethodScope"),
        Some(_) => None,
    }
}

/// What the dev-endpoint test runner (TestRunnerHub, the runner VS Code uses) does with a UI call that no handler takes,
/// for `al-runner test --dev-endpoint-ui` (al-runner issue 3697): `Some(false)` when it fails the call with "Unhandled UI"
/// as Microsoft's Test Runner app does (BC 27.5), `Some(true)` when it answers it (BC 28.5, BC 29), `None` for a major that
/// was not measured. BC 27 and 28 were measured on Windows containers, BC 29 on the SaaS Dev sandbox (real BC 29, same values as
/// 28.5; owner decision 2026-11-01), all in corpus pages/UiHandlerModes.al:129
/// (DevEndpointTestRunner_MeasuredValues). Not a
/// [`Gate`]: the corpus CI cannot run that runner, so no file has an `#if` guard for it.
pub fn dev_endpoint_answers_unhandled_ui(bc_major: u16) -> Option<bool> {
    match bc_major {
        27 => Some(false),
        28 | 29 => Some(true),
        _ => None,
    }
}

/// Whether the member names that a page control bound to an Option field of another record variable shows before
/// [`Gate::OtherRecordOptionCaptionFrom29`] are confirmed on Windows for `bc_major`: BC 28.5 on a Windows OnPrem container
/// (al-runner issue 7005, the reporter's run) shows `Short` as the Linux CI legs do (corpus pages/controls/
/// OtherRecordOptionMembers.al:146, corpus PR 1135; SaOtherRecordControl.al:13-15). BC 27 is measured on the
/// Linux CI legs only, a Linux suspect: not confirmed.
pub fn other_record_option_member_names_confirmed(bc_major: u16) -> bool {
    bc_major == 28
}

/// Whether `TestPage.GetField` with the control id of a field a page extension adds (the extension's id and the field's name)
/// finds the field on `bc_major` when the field states no ApplicationArea of its own: BC 27 finds it, BC 28 and 29 do not;
/// `None` for a major that was not measured. Corpus pull request 1538 (open), testpage/GetFieldByControlId.al:589
/// (Card_ExtensionControl, guarded `#if BC28PLUS`) and :2822, in its CI on BC 27.5, 28.5 and 29.0 and on a local BC 29.1 (one
/// with ApplicationArea = All is found on each, :2804). Not a [`Gate`] yet: a gate's evidence is a file of the pinned corpus, so
/// this becomes one when the probe is pinned. Consumed by `al-vm` pages/get_field.rs.
pub fn getfield_finds_extension_fields(bc_major: u16) -> Option<bool> {
    match bc_major {
        27 => Some(true),
        28 | 29 => Some(false),
        _ => None,
    }
}

/// Whether a CardPart cuegroup's field control whose own Visible compares a field of the row with a constant reads Visible
/// from the row shown now (al-vm pages/cue_field_visible.rs): pinned on BC 29 only, by
/// pages/controls/KeywordMemberExpressions.al:129-145 and :213-236 (guarded `#if BC29PLUS`); BC 27 and 28 are not measured
/// and keep the value frozen at open. No target is the newest major.
pub fn cardpart_cue_field_visible_live(target: Option<&Target>) -> bool {
    matches!(target.map(|t| t.bc.major), Some(29) | None)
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
    // Corpus bump to dd02a9fc: the CardPart and Card keyword-member pages are asserted from BC 29 only.
    Evidence {
        file: "pages/controls/KeywordMemberExpressions.al",
        lines: "71,126,199,225",
    },
    // Corpus bump to dd02a9fc: a Visible expression naming a record field, asserted from BC 29 only.
    Evidence {
        file: "pages/controls/VisibleExpressionSource.al",
        lines: "320",
    },
    // Corpus bump to dd02a9fc: the Pdf SaveAs cells are asserted below BC 29 only.
    Evidence {
        file: "reports/layouts-saveas/SaveAsTriggerErrors.al",
        lines: "520,589,990,1059",
    },
    Evidence {
        file: "recordref-fieldref/fieldref/Y80UserNameFieldExist.al",
        lines: "54,73,98,130,199",
    },
    Evidence {
        file: "pages/deleted-rows/Y80GoneRows.al",
        lines: "1699,1738,1745,1752,1759",
    },
    Evidence {
        file: "streams/CjWordSections.al",
        lines: "149,166",
    },
    Evidence {
        file: "reports/runtime/BdRegionTests.al",
        lines: "143,235,279,340,367,394",
    },
    Evidence {
        file: "pages/cue-visible/Y65CueVisible.al",
        lines: "314",
    },
    Evidence {
        file: "record/system-fields/Y64UserNameFilters.al",
        lines: "39,46",
    },
    Evidence {
        file: "metadata/session-system/Y35AgentApi.al",
        lines: "39",
    },
    Evidence {
        file: "record/flowfields/Y20FlowFieldLookupEnumIntoOption.al",
        lines: "190",
    },
    Evidence {
        file: "reports/layouts-saveas/AMReportOutputTests.al",
        lines: "286",
    },
    Evidence {
        file: "reports/layouts-saveas/AMRdlcOutput.al",
        lines: "313,386",
    },
    Evidence {
        file: "format-evaluate/CqOddLeadObjects.al",
        lines: "40,52",
    },
    Evidence {
        file: "types/CqOddLeads.al",
        lines: "259,289",
    },
    Evidence {
        file: "http/CzHttpOutbound.al",
        lines: "268",
    },
    Evidence {
        file: "queries/CfQueryLeads.al",
        lines: "283",
    },
    Evidence {
        file: "types/operators-expressions/BuPropertyConversions.al",
        lines: "25,83",
    },
    Evidence {
        file: "record/PnABlobLength.al",
        lines: "34",
    },
    Evidence {
        file: "types/PnACalcFieldsBC29.al",
        lines: "87,253",
    },
    Evidence {
        file: "session-system/PnBRecordMisc.al",
        lines: "627",
    },
    Evidence {
        file: "text/PnBReportSaveAs.al",
        lines: "103,143,417",
    },
    Evidence {
        file: "recordref-fieldref/PnC21Metadata.al",
        lines: "255,427",
    },
    Evidence {
        file: "streams/PnE06Media.al",
        lines: "23",
    },
    Evidence {
        file: "types/enum-option/PnE13EnumConv.al",
        lines: "159",
    },
    Evidence {
        file: "recordref-fieldref/recordref/P92Fields.al",
        lines: "31",
    },
    Evidence {
        file: "reports/dataset/ReportDatasetHeaderRaw.al",
        lines: "192,197,202,207,212,217,222,227,232,237,242",
    },
    Evidence {
        file: "testpage/F3ValidationAddinFilter.al",
        lines: "409,447",
    },
    // Corpus bump to 2c02f723: the Html a Word layout converts to carries the converter's version (Aspose.Words 26.8.0 on
    // BC 29, 26.10.0 on 27 and 28), so its char count and hash differ from BC 29 (RxHtmlHashTests.al:10-13).
    Evidence {
        file: "reports/html-email-body/RxHtmlHashTests.al",
        lines: "156,181,203,230,266,277,285,306,327,348,370,407,422,445,460,484,495",
    },
    // Corpus bump to 8fcde9a6: the Html of Word layouts with a styles, theme, numbering or header part, a caption and a BlankZero
    // column carries the converter's version too (Aspose.Words 26.8.0 on BC 29, 26.10.0 on 27 and 28; RxHtmlWidenTests.al:20-21).
    Evidence {
        file: "reports/html-email-body/RxHtmlWidenTests.al",
        lines: "411,416,421,426,452,457,462,467,494,499,504,509,537,542,547,552,582,587,592,597,628,633,638,643,655,682,687,692,697",
    },
    // Corpus bump to 2c02f723: on BC 29 a temporary ListPart of a Document reads its rows a third time after an action and runs
    // OnAfterGetCurrRecord on its empty rows after Next (HiddenPartJournalShape.al:20-22).
    Evidence {
        file: "testpage/parts/HiddenPartJournalShape.al",
        lines: "557,591,625,659,697",
    },
    // Corpus bump to 2c02f723: the Media row of an app's baseline JPEG logo has the Mime Type image/jpeg from BC 29.
    Evidence {
        file: "../al-language-onprem/session-system/UsAppLogoJpeg.al",
        lines: "111",
    },
];

const PROBED_VALUES_DIFFER_FROM_28: &[Evidence] = &[
    // Corpus bump to dd02a9fc: the emit version major in the MetadataNotFound text, per major.
    Evidence {
        file: "errors/last-error/EmitVersion.al",
        lines: "63,65,79,85",
    },
    // Corpus bump to dd02a9fc: the response of a failed HttpClient call, asserted from BC 28 only.
    Evidence {
        file: "http/headers/ContainsEmptyShapes.al",
        lines: "754",
    },
    // Corpus bump to dd02a9fc: the decimal formatter of a dotted data item column differs on BC 27.
    Evidence {
        file: "reports/dataset/DataItemNamesDottedQualifier.al",
        lines: "235,285",
    },
    // Corpus bump to dd02a9fc: BC 27.5 converts an InStream from its read position (as Base64LineBreaks.al:200).
    Evidence {
        file: "streams/Base64LineBreakHolders.al",
        lines: "646,815,971",
    },
    // Corpus bump to dd02a9fc: TestPage.GetField by a page extension's control id finds the field on BC 27 only.
    Evidence {
        file: "testpage/GetFieldByControlId.al",
        lines: "598,2648,2831",
    },
    // `Base64Convert.ToBase64(InStream, true)` after a part of the stream was read, and a second call on the same InStream
    // (streams/Base64LineBreaks.al:200,212 ToBase64_InStream_EmptyPartReadAndSecondCall); the OutStream line-break tests
    // exist from BC 28 only (:255-405).
    Evidence {
        file: "streams/Base64LineBreaks.al",
        lines: "200,212,255",
    },
    Evidence {
        file: "format-evaluate/format-matrix/FMOptionBlankField.al",
        lines: "254,519,784",
    },
    Evidence {
        file: "recordref-fieldref/fieldref/FieldRefFilterEmptyText.al",
        lines: "235",
    },
    Evidence {
        file: "recordref-fieldref/fieldref/FieldRefFilterMatrix.al",
        lines: "440,445,618,623,796,801,974,979,1000,1503,1508,1513,1518,1537,1700,1705,1710,1715,1734,1890,1895,1900,1905,1924,2080,2085,2090,2095,2114,2447,2452,2473,2629,2634,2655,2811,2816,2837,3166,3171,3176,3181,3186,3191,3196,3213,3218,3223,3385,3390,3395,3400,3577,3582,3587,3592",
    },
    Evidence {
        file: "pages/run-modal/Y74FqnRunForms.al",
        lines: "7",
    },
    Evidence {
        file: "pages/new-host-key-entry/Y80NewHostKey.al",
        lines: "243,287,331,375,429,483,527,571,678,722,766,810,864,960,1004",
    },
    Evidence {
        file: "record/testfield/FieldRefTestFieldMismatchedType.al",
        lines: "213,302,354",
    },
    Evidence {
        file: "record/Y70Probes.al",
        lines: "461,466,471,497,502,809",
    },
    Evidence {
        file: "pages/values-allowed-table-field/Y65ValuesAllowedTableField.al",
        lines: "258,284,402,428,546",
    },
    Evidence {
        file: "record/load-fields/P81LoadFields.al",
        lines: "1337,1347",
    },
    Evidence {
        file: "reports/runtime/Y68SelfClosingParams.al",
        lines: "357",
    },
    Evidence {
        file: "collections/CsCollections.al",
        lines: "594,607",
    },
    Evidence {
        file: "testpage/AoTests.al",
        lines: "786",
    },
    Evidence {
        file: "events/platform-triggers/PeVTests.al",
        lines: "725",
    },
    Evidence {
        file: "pages/controls/PxControls.al",
        lines: "1115,1118,1125,1128",
    },
    Evidence {
        file: "http/client/LtDaSendFailure.al",
        lines: "10,140",
    },
    Evidence {
        file: "record/BfInstallTests.al",
        lines: "84,89,124,131",
    },
    Evidence {
        file: "queries/AzQueryTests.al",
        lines: "262,284,291",
    },
    Evidence {
        file: "metadata/platform-tables/AwTests.al",
        lines: "229,245,261,277,293,611",
    },
    Evidence {
        file: "types/PnACalcFieldsBC29.al",
        lines: "210",
    },
    Evidence {
        file: "testpage/PnBPages.al",
        lines: "297",
    },
    Evidence {
        file: "text/PnBReportSaveAs.al",
        lines: "185,291",
    },
    Evidence {
        file: "recordref-fieldref/PnC21Metadata.al",
        lines: "297,385,468",
    },
    Evidence {
        file: "streams/PnE06Media.al",
        lines: "65",
    },
    Evidence {
        file: "pages/run-modal/P82TestField.al",
        lines: "77,208",
    },
    Evidence {
        file: "recordref-fieldref/recordref/P92DirtyRef.al",
        lines: "8",
    },
    Evidence {
        file: "recordref-fieldref/P107RecRefNames.al",
        lines: "99",
    },
    Evidence {
        file: "record/testfield/P96ErrorInfo.al",
        lines: "142",
    },
    Evidence {
        file: "record/testfield/P96Temporal.al",
        lines: "171",
    },
    Evidence {
        file: "streams/StTCopyBlob.al",
        lines: "451,456,462,484",
    },
    Evidence {
        file: "errors/last-error/FindEmptyTableExcludeFlag.al",
        lines: "76",
    },
    Evidence {
        file: "metadata/platform-tables/PlatformMetadataColumnValues.al",
        lines: "220",
    },
    Evidence {
        file: "record/captions/QdCaptionClassAreas.al",
        lines: "808",
    },
    // Corpus bump 1111b: a card edited and left open at the end of a test, whose OnClosePage asks a Confirm nobody handles,
    // fails that test on BC 27 (the close raises) and not from BC 28.
    Evidence {
        file: "pages/close-errors/CemTestPageCloseTests.al",
        lines: "869",
    },
    // Corpus bump to 2d500123: Query.SetRange of a Date column from a text that is no date raises the Evaluate error
    // (code Evaluate:Conversion) from BC 28 and `Unable to convert from ... NavText to System.DateTime.` (Conversion) on BC 27.
    Evidence {
        file: "queries/read-lifecycle/QueryMinMaxNoRowsAndFailedSetRange.al",
        lines: "218,223",
    },
];

#[cfg(test)]
mod tests {
    use super::*;
    use crate::BcVersion;

    fn target(bc: &str) -> Target {
        Target::for_bc(BcVersion::parse(bc).unwrap())
    }

    /// UiHandlerModes.al:123-144 (corpus branch al-runtime-rs-staging-y53).
    #[test]
    fn the_dev_endpoint_answers_unhandled_ui_only_on_the_measured_major_that_does() {
        assert_eq!(dev_endpoint_answers_unhandled_ui(27), Some(false));
        assert_eq!(dev_endpoint_answers_unhandled_ui(28), Some(true));
        assert_eq!(dev_endpoint_answers_unhandled_ui(29), Some(true));
        assert_eq!(dev_endpoint_answers_unhandled_ui(26), None);
        assert_eq!(dev_endpoint_answers_unhandled_ui(30), None);
    }

    /// Corpus commit ff42e3d3, errors/CuTryTests.al:236-238.
    #[test]
    fn the_test_runner_root_scope_is_named_per_measured_major() {
        assert_eq!(test_runner_root_scope(Some(&target("27.5"))), Some("RunTests"));
        assert_eq!(test_runner_root_scope(Some(&target("28.5"))), Some("RootMethodScope"));
        assert_eq!(test_runner_root_scope(Some(&target("29.0"))), Some("RootMethodScope"));
        assert_eq!(test_runner_root_scope(None), Some("RootMethodScope"));
        assert_eq!(test_runner_root_scope(Some(&target("30.0"))), None);
    }

    /// The Feature Key list of a 29 target follows the platform build (the version of the System app the run loaded):
    /// app 29.1 on platform 29.0.57943 or 29.0.58337 have NewNotificationBar
    /// (record/FeatureKeyRowsReads291.al). Every other shape keeps main's answer: 29.0
    /// the 13 rows (record/PFFeatureKeyColumns.al RowsE, measured on platform 29.0.55782), 29.1 and 29.2 none.
    #[test]
    fn the_feature_key_list_of_29_follows_the_platform_build() {
        let rows = |bc: &str, platform: Option<&str>| feature_key_rows(Some(&target(bc)), platform);
        let bar = Some(FeatureKeyRows::Bc29NotificationBar);
        for (bc, platform) in [
            ("29.1", "29.0.57943.0"),
            ("29.1", "29.0.58337.0"),
            ("29.1.57326.58379", "29.0.58337.0"),
        ] {
            assert_eq!(rows(bc, Some(platform)), bar, "{bc} on {platform}");
        }
        // Main's answer: the 13 rows of 29.0 on every other platform, or with none known.
        for platform in [
            Some("29.0.55782.0"),
            Some("29.0.56212.0"),
            Some("29.0.56479.0"),
            Some("29.0.50000.0"),
            Some("29.0.56480.0"),
            Some("29.0.56481.0"),
            Some("29.0.57943.0"),
            Some("29.0.61000.0"),
            None,
        ] {
            assert_eq!(rows("29.0", platform), Some(FeatureKeyRows::Bc29), "{platform:?}");
        }
        // Main's answer: none for 29.1 on a platform build not measured or with no platform known, for another platform
        // minor or major, a platform text that is no four-part build, and for 29.2.
        for (bc, platform) in [
            ("29.1", None),
            ("29.1", Some("29.0.55782.0")),
            ("29.1", Some("29.0.56212.0")),
            ("29.1", Some("29.0.56480.0")),
            ("29.1", Some("29.0.57944.0")),
            ("29.1", Some("29.0.61000.0")),
            ("29.1", Some("29.1.58337.0")),
            ("29.1", Some("30.0.58337.0")),
            ("29.1", Some("29.0.58337")),
            ("29.1", Some("1.0.0.0")),
            ("29.2", Some("29.0.58337.0")),
            ("29.2", None),
        ] {
            assert_eq!(rows(bc, platform), None, "{bc} on {platform:?}");
        }
        // Other majors ignore the platform.
        assert_eq!(rows("28.4", Some("29.0.58337.0")), Some(FeatureKeyRows::Bc28));
        assert_eq!(rows("27.0", Some("29.0.58337.0")), Some(FeatureKeyRows::Bc27_0));
        assert_eq!(feature_key_rows(None, Some("29.0.58337.0")), None);
    }

    /// The refusal of an unserved Feature Key list: application 29.1 names the platform builds its list was measured on
    /// and the run's own; every other target keeps main's text.
    #[test]
    fn the_feature_key_refusal_of_29_1_names_the_measured_platform_builds() {
        let t = target("29.1");
        let why = feature_key_refusal(Some(&t), Some("29.0.61000.0"));
        assert!(why.contains("29.0.57943") && why.contains("29.0.58337"), "{why}");
        assert!(why.contains("29.0.61000.0"), "{why}");
        assert!(feature_key_refusal(Some(&t), None).contains("29.0.57943"));
        let main = "Feature Key: its rows are served for the minors they were measured on only (docs/probes-needed.md)";
        for bc in ["29.2", "27.1", "28.6"] {
            assert_eq!(
                feature_key_refusal(Some(&target(bc)), Some("29.0.61000.0")),
                main,
                "{bc}"
            );
        }
        assert_eq!(feature_key_refusal(None, None), main);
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
