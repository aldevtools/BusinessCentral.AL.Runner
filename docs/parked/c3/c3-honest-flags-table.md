# C3 honest flags: clean passes that become flagged, and flagged passes that gain ids (BC 29; BC 27 and 28 identical)

Source: flag diff head (r3, first-hit stamps) vs head without collection, classify-29.md. Probe column = the `probe` field of each assumption entry in crates/al-builtins/src/assumptions/.

## Clean -> flagged (31 tests)

| Codeunit and test | Ids gained | Install-written table it reads | Corpus probe or pin that removes the id |
|---|---|---|---|
| 60293 RetenPolAllowedTables_IsAllowedTable_BaseAppRegisteredChangeLogEntry_IsTrue | install-platform-tables-as-session | Retention Policy Allowed Table | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 60293 RetenPolAllowedTables_GetDefaultDateFieldNo_ChangeLogEntry_IsSystemCreatedAt | install-platform-tables-as-session | Retention Policy Allowed Table | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 60293 RetenPolAllowedTables_IsAllowedTable_UnregisteredTable_IsFalse | install-platform-tables-as-session | Retention Policy Allowed Table | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 84840 Item41_InstallCode_CallsInATryFunction | install-platform-tables-as-session | LT CM Install Seed | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 84840 Item42_AllObjWithCaption_DuringInstall | install-platform-tables-as-session | LT CM Install Seed, LT CM Install Seed Db | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 84840 Item43_ModuleInfoVersions_DuringInstall | install-platform-tables-as-session | LT CM Install Seed, LT CM Install Seed Db | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 91420 Y8_UnrelatedApps_SeeEarlierInstallRows | same-app-table-ext-order-by-id | LT Y8 XA Data | same-app-table-ext-order-by-id: corpus PR 1739 (SaoOrderTests.al; merged, not pinned) |
| 93333 Y64_Install_AllObjTableData_PerCompany | install-platform-tables-as-session | LT Y64 Install Seen | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 93333 Y64_Install_AllObjTableData_PerDatabase | install-platform-tables-as-session | LT Y64 Install Seen | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 93333 Y64_Install_SetupValidate_ReporterShape | install-platform-tables-as-session | LT Y64 Install Seen, LT Y64 Install Setup | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 93333 Y64_Install_LoadPackageData | install-platform-tables-as-session | LT Y64 Install Seen | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 94170 Y79_Install_AllInstallCodeRan | install-platform-tables-as-session | LT Y79 XA Seen | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 94170 Y79_PerCompany_TriggerSubscribersOfInstalledApps | install-platform-tables-as-session | LT Y79 XA Seen | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 94170 Y79_PerDatabase_NoTriggerSubscriberAsked | install-platform-tables-as-session | LT Y79 XA Seen | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 94170 Y79_PerCompany_SubscriberOrderAndEventOrder | install-platform-tables-as-session | LT Y79 XA Seen | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 94170 Y79_PerCompany_TableExtensionsAndUpgradeTags | install-platform-tables-as-session | LT Y79 XA Seen | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 94170 Y79_PerCompany_TableExtensionOrder | install-platform-tables-as-session | LT Y79 XA Seen | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 94170 Y79_Install_AllObjTableDataColumns | install-platform-tables-as-session | LT Y79 XA Seen | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 94170 Y79_TestSession_Table61377 | install-platform-tables-as-session | LT Y79 XA Seen | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 94170 Y79_TestSession_Table61378 | install-platform-tables-as-session | LT Y79 XA Seen | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 94170 Y79_TestSession_Table61379 | install-platform-tables-as-session | LT Y79 XA Seen | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 94170 Y79_TestSession_Table61371 | install-platform-tables-as-session | LT Y79 XA Seen | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 94170 Y79_TestSession_Table61370 | install-platform-tables-as-session | LT Y79 XA Seen | install-platform-tables-as-session: corpus PRs 1608, 1730, 1752, 1756, 1760 (all merged, not pinned; the bump that pins all five removes it) |
| 94430 Y85_Types_Strings | package-data-dateformula-brackets | LT Y85 Pkg Types | package-data-dateformula-brackets: none yet |
| 94430 Y85_Types_NumbersAndBoolean | package-data-dateformula-brackets | LT Y85 Pkg Types | package-data-dateformula-brackets: none yet |
| 94430 Y85_Types_DateTimeValues | package-data-dateformula-brackets | LT Y85 Pkg Types | package-data-dateformula-brackets: none yet |
| 94430 Y85_Types_DurationGuidOptionEnumDateFormulaBlob | package-data-dateformula-brackets | LT Y85 Pkg Types | package-data-dateformula-brackets: none yet |
| 94430 Y85_FieldOrder_KeyFieldsFirstThenDeclarationOrder | package-data-dateformula-brackets | LT Y85 Pkg Order | package-data-dateformula-brackets: none yet |
| 94430 Y85_AutoIncrement_ContinuesAfterLoadedRows | package-data-dateformula-brackets | LT Y85 Pkg Auto | package-data-dateformula-brackets: none yet |
| 94700 Y88_DateFormula_Format | package-data-dateformula-brackets | LT Y85 Pkg Types | package-data-dateformula-brackets: none yet |
| 94700 Y88_DateFormula_CalcDate | package-data-dateformula-brackets | LT Y85 Pkg Types | package-data-dateformula-brackets: none yet |

## Already flagged, gain ids (5 tests; already carried install-company-triggers-all-apps)

| Codeunit and test | Ids gained | Install-written table it reads | Corpus probe or pin that removes the id |
|---|---|---|---|
| 91420 Y8_LaterAppTableExtension_DuringEarlierInstall | same-app-table-ext-order-by-id | LT Y8 XA Data | same-app-table-ext-order-by-id: corpus PR 1739 (SaoOrderTests.al; merged, not pinned) |
| 93328 Y64_InstallSubscribers_InstallCodeRan | same-app-table-ext-order-by-id | LT Y64 XA Install Subs | same-app-table-ext-order-by-id: corpus PR 1739 (SaoOrderTests.al; merged, not pinned) |
| 93328 Y64_InstallSubscribers_Relations | same-app-table-ext-order-by-id | LT Y64 XA Install Subs | same-app-table-ext-order-by-id: corpus PR 1739 (SaoOrderTests.al; merged, not pinned) |
| 93712 Y69_InstallTriggerSetup_NothingConsultedDuringInstall | same-app-table-ext-order-by-id | LT Y64 XA Install Subs, LT Y69 XB Row, LT Y8 XA Data | same-app-table-ext-order-by-id: corpus PR 1739 (SaoOrderTests.al; merged, not pinned) |
| 93712 Y69_InstallTriggerSetup_SubscribersInATestSession | same-app-table-ext-order-by-id | LT Y64 XA Install Subs, LT Y69 XB Row, LT Y8 XA Data | same-app-table-ext-order-by-id: corpus PR 1739 (SaoOrderTests.al; merged, not pinned) |

## Ids by count (clean -> flagged)

- install-platform-tables-as-session: 22
- package-data-dateformula-brackets: 8
- same-app-table-ext-order-by-id: 1

## Lost passes: System Application subscriber tests (16; clean on main, flagged on head, also under row marks)

Each test inserts a company (or copies one, which inserts its Company row). System Application's Company `OnAfterInsertEvent` subscriber `UpdateUpgradeTagsOnInsertCompany` calls `SetAllUpgradeTags`, whose `EnsurePerDatabaseUpgradeTagsExist` Gets every per-database tag `(Tag, '')` in "Upgrade Tags". Install code wrote those rows after its AllObj read, so each Get returns a marked row. The rows hold constants (tag names from code), so the test's own result does not depend on them. Row marks cannot see that; value marks (ADR draft) would.

| Codeunit and test | Ids gained | Install-written table read | Reason |
|---|---|---|---|
| 68391 ChangeCompany_KeepsFiltersKeyAndMarks_AndCopyDoesNotMoveTheTarget | allobjwithcaption-tabledata-columns, install-platform-tables-as-session | Upgrade Tags | inserts a company; the insert subscriber Gets the marked per-database tag rows (constants) |
| 68391 ChangeCompany_TriggerCompany_VariantAndInsertIntoEmptyTable_BQ | allobjwithcaption-tabledata-columns, install-platform-tables-as-session | Upgrade Tags | inserts a company; the insert subscriber Gets the marked per-database tag rows (constants) |
| 68394 DeleteWithoutTriggers_OfACompanyWithRows_RemovesTheCompany_AndANewOneStartsEmpty | allobjwithcaption-tabledata-columns, install-platform-tables-as-session | Upgrade Tags | inserts a company; the insert subscriber Gets the marked per-database tag rows (constants) |
| 69503 RecVariant_CompanyAssociation_IsNotCarried | allobjwithcaption-tabledata-columns, install-platform-tables-as-session | Upgrade Tags | inserts a company; the insert subscriber Gets the marked per-database tag rows (constants) |
| 69970 ChangeCompany_ToInsertedCompany_ReadsAndWritesThatCompanysOwnRows | allobjwithcaption-tabledata-columns, install-platform-tables-as-session | Upgrade Tags | inserts a company; the insert subscriber Gets the marked per-database tag rows (constants) |
| 69971 ChangeCompany_ToCompanyThatNoLongerExists_AnswersFalse | allobjwithcaption-tabledata-columns, install-platform-tables-as-session | Upgrade Tags | inserts a company; the insert subscriber Gets the marked per-database tag rows (constants) |
| 69973 ChangeCompany_ErrorRollsBackAnUncommittedWriteInTheOtherCompany | allobjwithcaption-tabledata-columns, install-platform-tables-as-session | Upgrade Tags | inserts a company; the insert subscriber Gets the marked per-database tag rows (constants) |
| 69974 ChangeCompany_FlowFieldOnARecordInTheOtherCompany_CountsThatCompanysRows | allobjwithcaption-tabledata-columns, install-platform-tables-as-session | Upgrade Tags | inserts a company; the insert subscriber Gets the marked per-database tag rows (constants) |
| 69975 RecordRef_ChangeCompany_ReadsAndWritesTheOtherCompanysRows | allobjwithcaption-tabledata-columns, install-platform-tables-as-session | Upgrade Tags | inserts a company; the insert subscriber Gets the marked per-database tag rows (constants) |
| 79851 ChangeCompany_FieldValues | allobjwithcaption-tabledata-columns, install-platform-tables-as-session | Upgrade Tags | inserts a company; the insert subscriber Gets the marked per-database tag rows (constants) |
| 85446 CW_Variant_KeepsOrDropsChangeCompany | allobjwithcaption-tabledata-columns, install-platform-tables-as-session | Upgrade Tags | inserts a company; the insert subscriber Gets the marked per-database tag rows (constants) |
| 92173 Y22_CopyCompany_CopiesCompanyAndRows | allobjwithcaption-tabledata-columns, install-platform-tables-as-session | Upgrade Tags | CopyCompany inserts the copy's Company row; the insert subscriber Gets the marked per-database tag rows (constants) |
| 92177 Y22_CopyCompany_ReturnValue | allobjwithcaption-tabledata-columns, install-platform-tables-as-session | Upgrade Tags | CopyCompany inserts the copy's Company row; the insert subscriber Gets the marked per-database tag rows (constants) |
| 92178 Y22_CopyCompany_DestinationNames | allobjwithcaption-tabledata-columns, install-platform-tables-as-session | Upgrade Tags | CopyCompany inserts the copy's Company row; the insert subscriber Gets the marked per-database tag rows (constants) |
| 92179 Y22_CopyCompany_InWriteTransaction | allobjwithcaption-tabledata-columns, install-platform-tables-as-session | Upgrade Tags | CopyCompany inserts the copy's Company row; the insert subscriber Gets the marked per-database tag rows (constants) |
| 92180 Y22_CopyCompany_Report | allobjwithcaption-tabledata-columns, install-platform-tables-as-session | Upgrade Tags | CopyCompany inserts the copy's Company row; the insert subscriber Gets the marked per-database tag rows (constants) |
