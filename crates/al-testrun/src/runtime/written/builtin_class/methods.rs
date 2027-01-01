//! The methods [`super::class`] classifies, per kind whose match arm in that function ends in a catch-all (every kind but
//! `Record`, `RecordRef`, `System`, `Session`, `Database` and `NavApp`, whose arms name each method). A method of such a
//! kind that this table does not name is [`super::Class::Unlisted`], so a builtin added to the generated table
//! (`al_builtins::builtin_ids`) fails `every_builtin_has_a_class` until it is classified and named here.

/// Per kind, its methods separated by spaces, in the spelling of the generated table without the overload suffix.
const METHODS: &[(&str, &str)] = &[
    (
        "AgentUtilities",
        "GetCurrentSessionAgentMetadataProviderType GetCurrentSessionAgentTaskId",
    ),
    ("Base64Convert", "FromBase64 ToBase64"),
    ("BigInteger", "ToText"),
    ("BigText", "AddText GetSubText Length Read TextPos Write"),
    (
        "Blob",
        "CreateInStream CreateOutStream Export HasValue Import Length LengthSign",
    ),
    ("Boolean", "ToText"),
    ("Byte", "ToText"),
    ("Codeunit", "Run Searched"),
    ("CompanyProperty", "DisplayName ID UrlName"),
    ("Cookie", "Domain Expires HttpOnly Name Path Secure Value"),
    ("DataSourceContext", "AppId CodeunitId"),
    (
        "DataTransfer",
        "AddConstantValue AddDestinationFilter AddFieldValue AddJoin AddSourceFilter CopyFields CopyRows \
         SetTables UpdateAuditFields",
    ),
    ("Date", "Day DayOfWeek Month ToText WeekNo Year"),
    ("DateTime", "Date Time ToText"),
    (
        "Debugger",
        "Activate Attach Break BreakOnError BreakOnRecordChanges Continue Deactivate DebuggedSessionID \
         DebuggingSessionID EnableSqlTrace GetLastErrorText IsActive IsAttached IsBreakpointHit \
         SkipSystemTriggers StepInto StepOut StepOver Stop",
    ),
    ("Decimal", "ToText"),
    (
        "Dialog",
        "Close Confirm Error ErrorComputed ErrorConstant ErrorGlobalText ErrorGlobalTextPinned ErrorNotLiteral HideSubsequentDialogs \
         LogInternalError Message Open StrMenu Update",
    ),
    ("Dictionary", "Add ContainsKey Count Get Keys Remove Set Values"),
    ("Duration", "ToText"),
    ("Enum", "AsInteger FromInteger Names Ordinals"),
    (
        "ErrorInfo",
        "AddAction AddNavigationAction Callstack Collectible ControlName Create CreateLiteral \
         CustomDimensions DataClassification DetailedMessage ErrorType FieldNo Message PageNo RecordId \
         SystemId TableId Title Verbosity",
    ),
    (
        "FeatureAccessManagement",
        "AgentManagementAllowedInternal IsEnvironmentPositiveListedInternal IsSandboxEnvironmentInternal \
         IsSandboxEnvironmentOrFirstPartyCodeInternal IsTestSessionInternal",
    ),
    (
        "FieldRef",
        "Active CalcField CalcSum Caption Class EnumValueCount FieldError FieldErrorLiteral GetEnumValueCaption \
         GetEnumValueCaptionFromOrdinalValue GetEnumValueName GetEnumValueNameFromOrdinalValue \
         GetEnumValueOrdinal GetFilter GetRangeMax GetRangeMin IsEnum IsOptimizedForTextSearch Length Name \
         Number OptionCaption OptionMembers OptionString Record Relation SetFilter SetFilterBoolean SetFilterFieldRefValue SetFilterLabel \
         SetFilterTyped SetFilterVariant SetRange SetRangeBoolean SetRangeFieldRefValue SetRangeMixed SetRangeTyped SetRangeVariant TestField Type Validate \
         Value ValueInteger ValueVariant",
    ),
    (
        "File",
        "Close Copy Create CreateInStream CreateOutStream CreateTempFile Download DownloadFromStream Erase \
         Exists GetStamp IsPathTemporary Len Name Open Pos Read Rename Seek SetStamp TextMode Trunc Upload \
         UploadIntoStream View ViewFromStream Write WriteMode",
    ),
    ("FileUpload", "CreateInStream FileName"),
    (
        "FilterPageBuilder",
        "AddField AddFieldNo AddRecord AddRecordRef AddTable Count GetView Name PageCaption RunModal \
         SetView",
    ),
    ("Guid", "CreateGuid CreateSequentialGuid ToText"),
    (
        "HttpClient",
        "AddCertificate Clear DefaultRequestHeaders Delete Get GetBaseAddress Patch Post Put Send \
         SetBaseAddress Timeout UseDefaultNetworkWindowsAuthentication UseResponseCookies \
         UseServerCertificateValidation UseWindowsAuthentication",
    ),
    ("HttpContent", "Clear GetHeaders IsSecretContent ReadAs WriteFrom"),
    (
        "HttpHeaders",
        "Add Clear Contains ContainsSecret GetSecretValues GetValues Keys Remove TryAddWithoutValidation",
    ),
    (
        "HttpRequestMessage",
        "Content GetCookie GetCookieNames GetHeaders GetRequestUri GetSecretRequestUri Method RemoveCookie \
         SetCookie SetRequestUri SetSecretRequestUri",
    ),
    (
        "HttpResponseMessage",
        "Content GetCookie GetCookieNames Headers HttpStatusCode IsBlockedByEnvironment IsSuccessStatusCode \
         ReasonPhrase",
    ),
    (
        "InStream",
        "EOS Length OwnerOutOfScope Position Read ReadText ResetPosition",
    ),
    ("Integer", "ToText"),
    ("Interface", "AssertAssigned Compare Read Removed Searched"),
    ("IsolatedStorage", "Contains Delete Get Set SetEncrypted"),
    (
        "JsonArray",
        "Add AsToken Clone Count Get GetArray GetBigInteger GetBoolean GetByte GetChar GetDate GetDateTime \
         GetDecimal GetDuration GetInteger GetObject GetOption GetText GetTime IndexOf Insert Path ReadFrom \
         RemoveAt SelectToken SelectTokens Set WriteTo",
    ),
    (
        "JsonObject",
        "Add AsToken Clone Contains Get GetArray GetBigInteger GetBoolean GetByte GetChar GetDate \
         GetDateTime GetDecimal GetDuration GetInteger GetObject GetOption GetText GetTime Keys Path \
         ReadFrom ReadFromYaml Remove Replace SelectToken SelectTokens Values WriteTo WriteToYaml \
         WriteWithSecretsTo",
    ),
    (
        "JsonToken",
        "AsArray AsObject AsValue Clone IsArray IsObject IsValue Path ReadFrom SelectToken SelectTokens \
         WriteTo",
    ),
    (
        "JsonValue",
        "AsBigInteger AsBoolean AsByte AsChar AsCode AsDate AsDateTime AsDecimal AsDuration AsInteger \
         AsOption AsText AsTime AsToken Clone IsNull IsUndefined Path ReadFrom SelectToken SetValue \
         SetValueToNull SetValueToUndefined WriteTo",
    ),
    ("KeyRef", "Active FieldCount FieldIndex Record"),
    (
        "Label",
        "Contains EndsWith IndexOf IndexOfAny LastIndexOf PadLeft PadRight Remove Replace Split StartsWith \
         Substring ToLower ToUpper Trim TrimEnd TrimStart",
    ),
    (
        "List",
        "Add AddRange AddRangeInterfaces Contains Count Get GetRange IndexOf Insert LastIndexOf Remove RemoveAt \
         RemoveRange Reverse Set",
    ),
    ("MCPUtilities", "GetSystemToolsInDataQuery GetSystemToolsInDynamicMode"),
    (
        "Media",
        "ExportFile ExportStream FindOrphans HasValue ImportFile ImportStream MediaId ToVariant",
    ),
    (
        "MediaSet",
        "Count ExportFile FindOrphans ImportFile ImportStream Insert Item MediaId Remove",
    ),
    ("ModuleDependencyInfo", "Id Name Publisher"),
    (
        "ModuleInfo",
        "AppVersion ContextSensitiveHelpUrl DataVersion Dependencies EULA Help Id Name PackageId PrivacyStatement Publisher",
    ),
    (
        "Notification",
        "AddAction GetData HasData Id Message Recall Scope Send SetData",
    ),
    ("NumberSequence", "Current Delete Exists Insert Next Range Restart"),
    ("OutStream", "Write WriteText"),
    (
        "Page",
        "Activate CancelBackgroundTask Caption Close Editable EnqueueBackgroundTask GetBackgroundParameters \
         GetRecord LookupMode ObjectId PromptMode Run RunModal SaveRecord SetBackgroundTaskResult SetRecord \
         SetSelectionFilter SetTableView Update",
    ),
    ("ProductName", "Full Marketing Short"),
    (
        "Query",
        "Close ColumnCaption ColumnName ColumnNo GetFilter GetFilters Open Read SaveAsCsv SaveAsJson \
         SaveAsXml SecurityFiltering SetFilter SetRange TopNumberOfRows",
    ),
    ("RecordId", "GetRecord TableNo"),
    (
        "Report",
        "Break CreateTotals DefaultLayout ExcelLayout Execute FormatRegion GetSubstituteReportId IsReadOnly \
         Language LayoutListExportStream NewPage NewPagePerRecord ObjectId PageNo PaperSource Preview Print \
         PrintOnlyIfDetail Quit RdlcLayout RDLCLayout Run RunModal RunRequestPage SaveAs SaveAsExcel \
         SaveAsHtml SaveAsPdf SaveAsWord SaveAsXml SetTableView ShowOutput Skip TargetFormat TotalsCausedBy \
         UseRequestPage ValidateAndPrepareLayout WordLayout WordXmlPart",
    ),
    (
        "RequestPage",
        "Activate Caption Close Editable LookupMode ObjectId SaveRecord SetSelectionFilter Update",
    ),
    ("SecretText", "IsEmpty SecretStrSubstNo Unwrap"),
    (
        "SessionInformation",
        "AITokensUsed Callstack SqlRowsRead SqlStatementsExecuted",
    ),
    (
        "SessionSettings",
        "Company Init LanguageId LocaleId ProfileAppId ProfileId ProfileSystemScope RequestSessionUpdate \
         TimeZone",
    ),
    (
        "TaskScheduler",
        "CancelTask CanCreateTask CreateTask SetTaskReady TaskExists",
    ),
    ("TestAction", "Enabled Invoke Visible"),
    (
        "TestField",
        "Activate AsBoolean AsDate AsDateTime AsDecimal AsInteger AssertEquals AssistEdit AsTime Caption \
         Drilldown Editable Enabled GetOption GetValidationError HideValue Invoke Lookup OptionCount \
         SetValue SetValueVariant ShowMandatory ValidationErrorCount Value Visible",
    ),
    ("TestFilter", "Ascending CurrentKey GetFilter SetCurrentKey SetFilter"),
    (
        "TestHandlerContext",
        "CodeunitId CodeunitName ProcedureName Skip Success TestCaseName",
    ),
    (
        "TestHttpRequestMessage",
        "HasSecretUri Path QueryParameters RequestType",
    ),
    (
        "TestHttpResponseMessage",
        "Content Headers HttpStatusCode IsBlockedByEnvironment IsSuccessfulRequest ReasonPhrase",
    ),
    (
        "TestPage",
        "Cancel Caption Close Edit Editable Expand Filter FindFirstField FindNextField FindPreviousField \
         First GetField GetValidationError GoToKey GoToRecord IsExpanded Last New Next No OK OpenEdit \
         OpenNew OpenView Prev Previous RunPageBackgroundTask Trap ValidationErrorCount View Yes",
    ),
    (
        "TestPart",
        "Caption Editable Enabled Expand Filter FindFirstField FindNextField FindPreviousField First \
         GetField GetValidationError GoToKey GoToRecord IsExpanded Last New Next Prev Previous \
         ValidationErrorCount Visible",
    ),
    (
        "TestRequestPage",
        "Cancel Caption Editable Expand FindFirstField FindNextField FindPreviousField First \
         GetValidationError GoToKey GoToRecord IsExpanded Last New Next OK Preview Previous Print \
         SaveAsExcel SaveAsPdf SaveAsWord SaveAsXml Schedule ValidationErrorCount",
    ),
    (
        "Text",
        "Contains ConvertStr CopyStr DelChr DelStr EndsWith IncStr IndexOf IndexOfAny InsStr LastIndexOf \
         LowerCase MaxStrLen MaxStrLenOfVarParameter PadLeft PadRight PadStr Remove Replace SelectStr Split \
         StartsWith StrCheckSum StrLen StrPos StrSubstNo Substring ToLower ToUpper Trim TrimEnd TrimStart \
         UpperCase",
    ),
    (
        "TextBuilder",
        "Append AppendFieldValue AppendLine Capacity Clear EnsureCapacity Insert Length \
         MaxCapacity Remove Replace ToText",
    ),
    (
        "TextConst",
        "Contains EndsWith IndexOf IndexOfAny LastIndexOf PadLeft PadRight Remove Replace Split StartsWith \
         Substring ToLower ToUpper Trim TrimEnd TrimStart",
    ),
    ("Time", "Hour Millisecond Minute Second ToText"),
    (
        "Variant",
        "FromOptionField FromTextConstant FromTransactionType Into IntoInteger IntoOption IsAction IsAutomation \
         IsBigInteger IsBinary IsBoolean IsByte IsChar IsClientType IsCode IsCodeunit IsDataClassification \
         IsDataClassificationType IsDate IsDateFormula IsDateTime IsDecimal IsDefaultLayout IsDictionary \
         IsDotNet IsDuration IsExecutionMode IsFieldRef IsFile IsFilterPageBuilder IsGuid IsInStream \
         IsInteger IsJsonArray IsJsonObject IsJsonToken IsJsonValue IsList IsNotification IsObjectType \
         IsOption IsOutStream IsPromptMode IsRecord IsRecordId IsRecordRef IsReportFormat \
         IsSecurityFiltering IsTableConnectionType IsTestPermissions IsText IsTextBuilder IsTextConstant \
         IsTextEncoding IsTime IsTransactionType IsWideChar IsXmlAttribute IsXmlAttributeCollection \
         IsXmlCData IsXmlComment IsXmlDeclaration IsXmlDocument IsXmlDocumentType IsXmlElement \
         IsXmlNamespaceManager IsXmlNameTable IsXmlNode IsXmlNodeList IsXmlProcessingInstruction \
         IsXmlReadOptions IsXmlText IsXmlWriteOptions",
    ),
    ("Version", "Build Create Major Minor Revision ToText"),
    (
        "WebServiceActionContext",
        "AddEntityKey GetObjectId GetObjectType GetResultCode SetObjectId SetObjectType SetResultCode",
    ),
    (
        "XmlAttribute",
        "AddAfterSelf AddBeforeSelf AsXmlNode Create CreateNamespaceDeclaration GetDocument GetParent \
         IsNamespaceDeclaration LocalName Name NamespacePrefix NamespaceUri Remove ReplaceWith SelectNodes \
         SelectSingleNode Value WriteTo",
    ),
    ("XmlAttributeCollection", "Count Get Remove RemoveAll Set"),
    (
        "XmlCData",
        "AddAfterSelf AddBeforeSelf AsXmlNode Create GetDocument GetParent Remove ReplaceWith SelectNodes \
         SelectSingleNode Value WriteTo",
    ),
    (
        "XmlComment",
        "AddAfterSelf AddBeforeSelf AsXmlNode Create GetDocument GetParent Remove ReplaceWith SelectNodes \
         SelectSingleNode Value WriteTo",
    ),
    (
        "XmlDeclaration",
        "AddAfterSelf AddBeforeSelf AsXmlNode Create Encoding GetDocument GetParent Remove ReplaceWith \
         SelectNodes SelectSingleNode Standalone Version WriteTo",
    ),
    (
        "XmlDocument",
        "Add AddAfterSelf AddBeforeSelf AddFirst AsXmlNode Create GetChildElements GetChildNodes \
         GetDeclaration GetDescendantElements GetDescendantNodes GetDocument GetDocumentType GetParent \
         GetRoot NameTable ReadFrom Remove RemoveNodes ReplaceNodes ReplaceWith SelectNodes \
         SelectSingleNode SetDeclaration WriteTo",
    ),
    (
        "XmlDocumentType",
        "AddAfterSelf AddBeforeSelf AsXmlNode Create GetDocument GetInternalSubset GetName GetParent \
         GetPublicId GetSystemId Remove ReplaceWith SelectNodes SelectSingleNode SetInternalSubset SetName \
         SetPublicId SetSystemId WriteTo",
    ),
    (
        "XmlElement",
        "Add AddAfterSelf AddBeforeSelf AddFirst AsXmlNode Attributes Create GetChildElements GetChildNodes \
         GetDescendantElements GetDescendantNodes GetDocument GetNamespaceOfPrefix GetParent \
         GetPrefixOfNamespace HasAttributes HasElements InnerText InnerXml IsEmpty LocalName Name \
         NamespaceUri Remove RemoveAllAttributes RemoveAttribute RemoveNodes ReplaceNodes ReplaceWith \
         SelectNodes SelectSingleNode SetAttribute WriteTo",
    ),
    ("XmlNameTable", "Add Get"),
    (
        "XmlNamespaceManager",
        "AddNamespace HasNamespace LookupNamespace LookupPrefix NameTable PopScope PushScope \
         RemoveNamespace",
    ),
    (
        "XmlNode",
        "AddAfterSelf AddBeforeSelf AsXmlAttribute AsXmlCData AsXmlComment AsXmlDeclaration AsXmlDocument \
         AsXmlDocumentType AsXmlElement AsXmlProcessingInstruction AsXmlText GetDocument GetParent \
         IsXmlAttribute IsXmlCData IsXmlComment IsXmlDeclaration IsXmlDocument IsXmlDocumentType \
         IsXmlElement IsXmlProcessingInstruction IsXmlText Remove ReplaceWith SelectNodes SelectSingleNode \
         WriteTo",
    ),
    ("XmlNodeList", "Count Get"),
    (
        "XmlProcessingInstruction",
        "AddAfterSelf AddBeforeSelf AsXmlNode Create GetData GetDocument GetParent GetTarget Remove \
         ReplaceWith SelectNodes SelectSingleNode SetData SetTarget WriteTo",
    ),
    ("XmlReadOptions", "PreserveWhitespace"),
    (
        "XmlText",
        "AddAfterSelf AddBeforeSelf AsXmlNode Create GetDocument GetParent Remove ReplaceWith SelectNodes \
         SelectSingleNode Value WriteTo",
    ),
    ("XmlWriteOptions", "PreserveWhitespace"),
    (
        "Xmlport",
        "Break BreakUnbound CurrentPath Export FieldDelimiter FieldSeparator Filename Import ImportFile \
         Quit RecordSeparator Run SetDestination SetSource SetTableView Skip TableSeparator TextEncoding",
    ),
];

/// `Some(listed)` when `kind` is a kind of this table, with whether it names `method`; `None` for a kind whose arm in
/// [`super::class`] names each method itself.
pub(super) fn names(kind: &str, method: &str) -> Option<bool> {
    let (_, methods) = METHODS.iter().find(|(k, _)| *k == kind)?;
    Some(methods.split_whitespace().any(|m| m == method))
}
