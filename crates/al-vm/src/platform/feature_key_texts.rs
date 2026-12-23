//! The text columns of the Feature Key table of the three lists the corpus measured row by row: Description (3),
//! "Learn More Link" (4) and "Description In English" (10) of every key. The text is per list, not per key:
//! AdvancedTellMe reads 'Feature: Advanced Tell Me (preview)' on 27.5 and 28.5 and 'Feature: Advanced Tell Me' on 29.0.
//! The other lists (27.0, 28.0 and the 29.1 list of the assumption `feature-key-rows-container-measured`) keep the five
//! keys of corpus:"LT BA Feature Key Texts" and the Description of the 29.1 probe (`host_tables.rs`); every other cell is unknown.

use al_version::FeatureKeyRows;

/// (ID, Description, Learn More Link, Description In English) of every row of BC 27.5, from
/// record/FeatureKeyTexts275.al:41-56 (Description), :72-87 (Learn More Link) and :103-118 (Description In English).
const ROWS_27_5: &[(&str, &str, &str, &str)] = &[
    (
        "AdvancedTellMe",
        "Feature: Advanced Tell Me (preview)",
        "https://go.microsoft.com/fwlink/?linkid=2331650",
        "Feature: Advanced Tell Me (preview)",
    ),
    (
        "CalcOnlyVisibleFlowFields",
        "Feature: Calculate only visible FlowFields",
        "https://go.microsoft.com/fwlink/?linkid=2288107",
        "Feature: Calculate only visible FlowFields",
    ),
    (
        "ConcealedMaskType",
        "Feature: Introduce UI support for masking sensitive data.",
        "https://go.microsoft.com/fwlink/?linkid=2333197",
        "Feature: Introduce UI support for masking sensitive data.",
    ),
    (
        "ConcurrentInventoryPosting",
        "Feature Update: Enable multiple users to post item ledger entries and value entries at the same time",
        "https://go.microsoft.com/fwlink/?linkid=2299833",
        "Feature Update: Enable multiple users to post item ledger entries and value entries at the same time",
    ),
    (
        "ConcurrentJobPosting",
        "Feature Update: Enable multiple users to post job ledger entries at the same time",
        "https://go.microsoft.com/fwlink/?linkid=2299833",
        "Feature Update: Enable multiple users to post job ledger entries at the same time",
    ),
    (
        "ConcurrentResourcePosting",
        "Feature Update: Enable multiple users to post resource ledger entries at the same time",
        "https://go.microsoft.com/fwlink/?linkid=2299833",
        "Feature Update: Enable multiple users to post resource ledger entries at the same time",
    ),
    (
        "DisableSoapWebServicesOnMicrosoftUIPages",
        "Feature: Disable SOAP web services on Microsoft UI pages",
        "https://go.microsoft.com/fwlink/?linkid=2312202",
        "Feature: Disable SOAP web services on Microsoft UI pages",
    ),
    (
        "EnableMcpAccess",
        "Feature: Enable MCP Server access",
        "https://go.microsoft.com/fwlink/?linkid=2336932",
        "Feature: Enable MCP Server access",
    ),
    (
        "FinancialReportDefaults",
        "Feature Update: Provides functionality for having default values for financial reports",
        "https://learn.microsoft.com/en-us/dynamics365/release-plan/2025wave2/smb/dynamics365-business-central/use-enhanced-financial-reporting",
        "Feature Update: Provides functionality for having default values for financial reports",
    ),
    (
        "FullTextSearch",
        "Feature: Use optimized text search in lists",
        "https://go.microsoft.com/fwlink/?linkid=2280603",
        "Feature: Use optimized text search in lists",
    ),
    (
        "GLCurrencyRevaluation",
        "Feature Update: Enable use of G/L currency revaluation",
        "https://go.microsoft.com/fwlink/?linkid=2269301",
        "Feature Update: Enable use of G/L currency revaluation",
    ),
    (
        "Manufacturing_FlushingMethod_ActivateManualWoPick",
        "Feature Update: 'Manual' flushing method without requiring pick",
        "https://go.microsoft.com/fwlink/?linkid=2311787",
        "Feature Update: 'Manual' flushing method without requiring pick",
    ),
    (
        "ReminderTermsCommunicationTexts",
        "Feature Update: Use new communication texts for reminder terms",
        "https://go.microsoft.com/fwlink/?linkid=2259668",
        "Feature Update: Use new communication texts for reminder terms",
    ),
    (
        "SalesPrices",
        "Feature Update: New sales pricing experience",
        "https://go.microsoft.com/fwlink/?linkid=2136722",
        "Feature Update: New sales pricing experience",
    ),
    (
        "SaveValueToDatabasePromptly",
        "Feature Update: Auto-save with every field change",
        "https://go.microsoft.com/fwlink/?linkid=2212032",
        "Feature Update: Auto-save with every field change",
    ),
    (
        "SemanticMetadataSearch",
        "Feature: Preview semantic similarity search on application metadata.",
        "https://go.microsoft.com/fwlink/?linkid=2312404",
        "Feature: Preview semantic similarity search on application metadata.",
    ),
];

/// BC 28.5: record/FeatureKeyTexts285.al, the three Rows_*PerId tests (Description, Learn More Link, Description In English).
const ROWS_28_5: &[(&str, &str, &str, &str)] = &[
    (
        "AdvancedTellMe",
        "Feature: Advanced Tell Me (preview)",
        "https://go.microsoft.com/fwlink/?linkid=2331650",
        "Feature: Advanced Tell Me (preview)",
    ),
    (
        "ConcealedMaskType",
        "Feature: Introduce UI support for masking sensitive data.",
        "https://go.microsoft.com/fwlink/?linkid=2333197",
        "Feature: Introduce UI support for masking sensitive data.",
    ),
    (
        "ConcurrentInventoryPosting",
        "Feature Update: Enable multiple users to post item ledger entries and value entries at the same time",
        "https://go.microsoft.com/fwlink/?linkid=2299833",
        "Feature Update: Enable multiple users to post item ledger entries and value entries at the same time",
    ),
    (
        "ConcurrentJobPosting",
        "Feature Update: Enable multiple users to post job ledger entries at the same time",
        "https://go.microsoft.com/fwlink/?linkid=2299833",
        "Feature Update: Enable multiple users to post job ledger entries at the same time",
    ),
    (
        "ConcurrentResourcePosting",
        "Feature Update: Enable multiple users to post resource ledger entries at the same time",
        "https://go.microsoft.com/fwlink/?linkid=2299833",
        "Feature Update: Enable multiple users to post resource ledger entries at the same time",
    ),
    (
        "DisableSoapWebServicesOnMicrosoftUIPages",
        "Feature: Disable SOAP web services on Microsoft UI pages",
        "https://go.microsoft.com/fwlink/?linkid=2312202",
        "Feature: Disable SOAP web services on Microsoft UI pages",
    ),
    (
        "EXRPerformantTrialBalance",
        "Feature Update: Improved performance in Trial Balance-related Excel reports",
        "https://learn.microsoft.com/dynamics365/business-central/reports/report-4405",
        "Feature Update: Improved performance in Trial Balance-related Excel reports",
    ),
    (
        "FinancialReportDefaults",
        "Feature Update: Provides functionality for having default values for financial reports",
        "https://learn.microsoft.com/en-us/dynamics365/release-plan/2025wave2/smb/dynamics365-business-central/use-enhanced-financial-reporting",
        "Feature Update: Provides functionality for having default values for financial reports",
    ),
    (
        "FullTextSearch",
        "Feature: Use optimized text search in lists",
        "https://go.microsoft.com/fwlink/?linkid=2280603",
        "Feature: Use optimized text search in lists",
    ),
    (
        "Manufacturing_FlushingMethod_ActivateManualWoPick",
        "Feature Update: 'Manual' flushing method without requiring pick",
        "https://go.microsoft.com/fwlink/?linkid=2311787",
        "Feature Update: 'Manual' flushing method without requiring pick",
    ),
    (
        "ReminderTermsCommunicationTexts",
        "Feature Update: Use new communication texts for reminder terms",
        "https://go.microsoft.com/fwlink/?linkid=2259668",
        "Feature Update: Use new communication texts for reminder terms",
    ),
    (
        "SalesPrices",
        "Feature Update: New sales pricing experience",
        "https://go.microsoft.com/fwlink/?linkid=2136722",
        "Feature Update: New sales pricing experience",
    ),
    (
        "SaveValueToDatabasePromptly",
        "Feature Update: Auto-save with every field change",
        "https://go.microsoft.com/fwlink/?linkid=2212032",
        "Feature Update: Auto-save with every field change",
    ),
    (
        "SemanticMetadataSearch",
        "Feature: Preview semantic similarity search on application metadata.",
        "https://go.microsoft.com/fwlink/?linkid=2312404",
        "Feature: Preview semantic similarity search on application metadata.",
    ),
];

/// BC 29.0 (the 13 rows of `FeatureKeyRows::Bc29`): record/FeatureKeyRowsReads290.al:55-67 (Learn More Link and Description In English
/// of the row scan) and :87-99 (Description).
const ROWS_29_0: &[(&str, &str, &str, &str)] = &[
    (
        "AcceleratedDepreciation",
        "Feature Update: Accelerated Depreciation",
        "TODO",
        "Feature Update: Accelerated Depreciation",
    ),
    (
        "AdvancedTellMe",
        "Feature: Advanced Tell Me",
        "https://go.microsoft.com/fwlink/?linkid=2331650",
        "Feature: Advanced Tell Me",
    ),
    (
        "ConcurrentInventoryPosting",
        "Feature Update: Enable multiple users to post item ledger entries and value entries at the same time",
        "https://go.microsoft.com/fwlink/?linkid=2299833",
        "Feature Update: Enable multiple users to post item ledger entries and value entries at the same time",
    ),
    (
        "ConcurrentJobPosting",
        "Feature Update: Enable multiple users to post job ledger entries at the same time",
        "https://go.microsoft.com/fwlink/?linkid=2299833",
        "Feature Update: Enable multiple users to post job ledger entries at the same time",
    ),
    (
        "ConcurrentResourcePosting",
        "Feature Update: Enable multiple users to post resource ledger entries at the same time",
        "https://go.microsoft.com/fwlink/?linkid=2299833",
        "Feature Update: Enable multiple users to post resource ledger entries at the same time",
    ),
    (
        "DisableSoapWebServicesOnMicrosoftUIPages",
        "Feature: Disable SOAP web services on Microsoft UI pages",
        "https://go.microsoft.com/fwlink/?linkid=2312202",
        "Feature: Disable SOAP web services on Microsoft UI pages",
    ),
    (
        "DocumentReportExperience",
        "Feature: New Document Report Experience",
        "https://learn.microsoft.com/en-us/dynamics365/business-central/ui-manage-report-layouts",
        "Feature: New Document Report Experience",
    ),
    (
        "EXRPerformantTrialBalance",
        "Feature Update: Improved performance in Trial Balance-related Excel reports",
        "https://learn.microsoft.com/dynamics365/business-central/reports/report-4405",
        "Feature Update: Improved performance in Trial Balance-related Excel reports",
    ),
    (
        "FinancialReportDefaults",
        "Feature Update: Provides functionality for having default values for financial reports",
        "https://learn.microsoft.com/en-us/dynamics365/release-plan/2025wave2/smb/dynamics365-business-central/use-enhanced-financial-reporting",
        "Feature Update: Provides functionality for having default values for financial reports",
    ),
    (
        "FullTextSearch",
        "Feature: Use optimized text search in lists",
        "https://go.microsoft.com/fwlink/?linkid=2280603",
        "Feature: Use optimized text search in lists",
    ),
    (
        "SalesPrices",
        "Feature Update: New sales pricing experience",
        "https://go.microsoft.com/fwlink/?linkid=2136722",
        "Feature Update: New sales pricing experience",
    ),
    (
        "SaveValueToDatabasePromptly",
        "Feature Update: Auto-save with every field change",
        "https://go.microsoft.com/fwlink/?linkid=2212032",
        "Feature Update: Auto-save with every field change",
    ),
    (
        "SemanticMetadataSearch",
        "Feature: Preview semantic similarity search on application metadata.",
        "https://go.microsoft.com/fwlink/?linkid=2312404",
        "Feature: Preview semantic similarity search on application metadata.",
    ),
];

/// The three text cells (Description, Learn More Link, Description In English) of key `id` in `list`, when the corpus measured
/// that list row by row (27.5, 28.5 and 29.0 on every platform build, as the rows are). `None` for every other list or key.
pub(super) fn measured(list: FeatureKeyRows, id: &str) -> Option<(&'static str, &'static str, &'static str)> {
    let rows = match list {
        FeatureKeyRows::Bc27 => ROWS_27_5,
        FeatureKeyRows::Bc28 => ROWS_28_5,
        FeatureKeyRows::Bc29 => ROWS_29_0,
        FeatureKeyRows::Bc27_0 | FeatureKeyRows::Bc28_0 | FeatureKeyRows::Bc29NotificationBar => return None,
    };
    rows.iter()
        .find(|r| r.0 == id)
        .map(|&(_, desc, link, eng)| (desc, link, eng))
}
