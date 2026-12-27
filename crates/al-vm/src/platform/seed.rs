//! The rows a tenant holds before any AL runs, for the stored platform tables whose rows AL reads
//! as facts about the session: the Company, the User and the SUPER Access Control row (ADR-013
//! decision 5, decision 9; AL Runner `RecordPatches.CompanySystemTable`, `UserSystemTable`,
//! `AccessControlSeed`).
//!
//! They are ordinary rows of ordinary tables. AL may read, change and delete them, and a test may
//! insert more (record/TestRecordChangeCompanyRows.al inserts and deletes a company). They are
//! written and committed when the session starts, so a rollback never removes them.

use super::{Ident, pos};
use crate::Session;
use crate::platform::set;
use al_builtins::native::Ctx;
use al_builtins::value::{RtType, Value};
use al_data::{Row, Store, TableDef};
use al_ir::BASE_APPLICATION_APP_ID;

pub(super) const COMPANY: u32 = 2_000_000_006;
pub(super) const USER: u32 = 2_000_000_120;
pub(super) const ACCESS_CONTROL: u32 = 2_000_000_053;
pub(super) const USER_PERSONALIZATION: u32 = 2_000_000_073;
pub(super) const USER_PROPERTY: u32 = crate::usertable::USER_PROPERTY;
pub(super) const WEB_SERVICE: u32 = 2_000_000_076;
pub(super) const TENANT_WEB_SERVICE: u32 = 2_000_000_168;

pub(super) const TENANT_REPORT_LAYOUT_SELECTION: u32 = 2_000_000_233;
pub(super) const ODATA_EDM_TYPE: u32 = 2_000_000_179;

/// The Tenant Report Layout Selection rows of a fresh tenant (corpus:"LT PT Cloud Tables"/QX_TenantReportLayoutSelection_RowsAndDemoShape,
/// QX_TenantReportLayoutSelection_RowsAndDemoShape, 'rows'): (Report ID, Layout Name), blank Company Name and null User ID.
/// The App ID is the Base Application's (`BASE_APPLICATION_APP_ID`).
const TENANT_REPORT_LAYOUT_SELECTIONS: &[(i32, &str)] = &[
    (1302, "StandardSalesProFormaInv.docx"),
    (1303, "StandardDraftSalesInvoiceBlue.docx"),
    (1304, "StandardSalesQuoteBlue.docx"),
    (1306, "StandardSalesInvoiceBlueSimple.docx"),
];

/// The OData Edm Type rows of a fresh tenant (PtCloudTables.al:435-482, QX_ODataEdmType_RowsAndEdmXml, 'fresh keys' and
/// 'fresh count' 6): (Key, Description, Edm Xml as UTF-8 text). Description and Edm Xml: :533 RE_ODataEdmType_FreshDescriptions
/// and :572-606 (one test per key), the same on BC 27, 28 and 29.
const ODATA_EDM_TYPES: &[(&str, &str, &str)] = &[
    (
        "BOOKINGSDATE",
        "Graph CDM - Bookings Date complex type",
        r#"<ComplexType Name="dateTimeTimeZoneType">  <Property Name="dateTime" Type="Edm.String" Nullable="false" />  <Property Name="timeZone" Type="Edm.String" /></ComplexType>"#,
    ),
    (
        "DIMENSION",
        "Graph CDM - Dimension complex type.",
        r#"<ComplexType Name="dimensionType"><Property Name="code" Type="Edm.String" Nullable="false" /><Property Name="displayName" Type="Edm.String" Nullable="true" /><Property Name="valueCode" Type="Edm.String" Nullable="false" /><Property Name="valueDisplayName" Type="Edm.String" Nullable="true" /></ComplexType>"#,
    ),
    (
        "DOCUMENTLINEOBJECTDETAILS",
        "Graph API - Complex type exposing details of the line object that is being sold.",
        r#"<ComplexType Name="documentLineObjectDetailsType"><Property Name="number" Type="Edm.String" Nullable="true" MaxLength="20"/><Property Name="displayName" Type="Edm.String" Nullable="true" MaxLength="100"/></ComplexType>"#,
    ),
    (
        "ITEM-UOM",
        "Graph CDM - Unit of Measure complex type on Item Entity page",
        r#"<ComplexType Name="unitOfMeasureType"><Property Name="code" Type="Edm.String" Nullable="true" MaxLength="10" /><Property Name="displayName" Type="Edm.String" Nullable="true" MaxLength="50" /><Property Name="symbol" Type="Edm.String" Nullable="true" MaxLength="10" /><Property Name="unitConversion" Type="ITEM-UOM-CONVERSION" Nullable="true" /></ComplexType>"#,
    ),
    (
        "ITEM-UOM-CONVERSION",
        "Graph CDM - Unit of Measure Conversions complex type on Item Entity page",
        r#"<ComplexType Name="itemUnitOfMeasureConversionType"><Property Name="toUnitOfMeasure" Type="Edm.String" Nullable="true" MaxLength="10" /><Property Name="fromToConversionRate" Type="Edm.Decimal" Nullable="true" /></ComplexType>"#,
    ),
    (
        "POSTALADDRESS",
        "Graph CDM - Postal Address complex type",
        r#"<ComplexType Name="postalAddressType"><Property Name="street" Type="Edm.String" Nullable="true" MaxLength="152" /><Property Name="city" Type="Edm.String" Nullable="true" MaxLength="30" /><Property Name="state" Type="Edm.String" Nullable="true" MaxLength="30" /><Property Name="countryLetterCode" Type="Edm.String" Nullable="true" MaxLength="10" /><Property Name="postalCode" Type="Edm.String" Nullable="true" MaxLength="20" /></ComplexType>"#,
    ),
];

/// The seed rows that depend on the program only, per object index, for engines to share between threads. `Value` is not
/// `Send` because some variants hold `Rc` handles; these rows are made of plain values only (checked when it is made), whose
/// only shared parts are `Arc`s, and they are never changed: a session clones a row before it writes it (the same argument as
/// `mat::SharedMat`).
pub(crate) struct SeedRows(std::collections::HashMap<usize, Vec<Row>>);

impl SeedRows {
    /// The rows for sharing, or `None` when a value holds a handle: each session then builds its own.
    fn try_new(rows: std::collections::HashMap<usize, Vec<Row>>) -> Option<SeedRows> {
        rows.values()
            .all(|rs| rs.iter().all(|r| r.iter().all(Value::is_plain)))
            .then_some(SeedRows(rows))
    }
}

// SAFETY: `SeedRows::try_new` checked that every value is plain (no `Rc`, no `RefCell`); the remaining reference-counted parts
// are `Arc`s. The contents are read-only from then on.
unsafe impl Send for SeedRows {}
unsafe impl Sync for SeedRows {}

/// The Web Service rows of a fresh tenant, every column (onprem corpus:"LT PT Web Service Rows"/WebService_Content, WebService_Content:
/// 17 rows): (Object Type ordinal, Service Name, Object ID). Published is Yes and both Exclude columns No on every row.
/// They are rows of the database the service tier starts with, not written by AL of an app.
const WEB_SERVICES: &[(i32, &str, i32)] = &[
    (5, "CompanySetupService", 1801),
    (5, "ExchangeServiceSetup", 5324),
    (5, "PageActionProvider", 2915),
    (5, "SummaryProvider", 2718),
    (8, "AccountantPortalActivityCues", 1314),
    (8, "AccountantPortalFinanceCues", 1315),
    (8, "AccountantPortalUserTasks", 1316),
    (8, "powerbifinance", 197),
    (8, "SalesOrder", 42),
    (8, "UserTaskSetComplete", 1170),
    (9, "DimensionSets", 257),
    (9, "ItemSalesAndProfit", 103),
    (9, "ItemSalesByCustomer", 102),
    (9, "SalesDashboard", 101),
    (9, "SalesOpportunities", 105),
    (9, "SalesOrdersBySalesPerson", 104),
    (9, "TopCustomerOverview", 100),
];

/// The Tenant Web Service rows of a fresh tenant, every column (corpus:"LT AD Plat Rows WebSvc",
/// 64 rows, count at corpus:"LT AD Plat Rows WebSvc"/Count_TenantWebService): (Object Type ordinal, Service Name, Object ID). Published is Yes and both Exclude columns No on every
/// row. Microsoft's DemoTool calls CreateTenantWebService for rows that exist and changes nothing (onprem
/// metadata/PtWebServiceRows.al:229, RD_CreateTenantWebService_DemoToolCalls).
const TENANT_WEB_SERVICES: &[(i32, &str, i32)] = &[
    (5, "WorkflowActionResponse", 1544),
    (8, "Chart of Accounts", 16),
    (8, "ExcelTemplateAgedAccountsPayable", 5500),
    (8, "ExcelTemplateAgedAccountsReceivable", 5499),
    (8, "ExcelTemplateBalanceSheet", 5501),
    (8, "ExcelTemplateCashFlowStatement", 5493),
    (8, "ExcelTemplateIncomeStatement", 5503),
    (8, "ExcelTemplateRetainedEarnings", 5497),
    (8, "ExcelTemplateTrialBalance", 5502),
    (8, "ExcelTemplateViewCompanyInformation", 1320),
    (8, "Job List", 89),
    (8, "Job Planning Lines", 1007),
    (8, "Job Task Lines", 1002),
    (8, "Power BI Aged Acc. Payable", 6307),
    (8, "Power BI Aged Acc. Receivable", 6308),
    (8, "Power BI Aged Inventory Chart", 6309),
    (8, "Power BI Job Act. v. Budg. Cost", 6312),
    (8, "Power BI Job Act. v. Budg. Price", 6310),
    (8, "Power BI Job Profitability", 6311),
    (8, "Power BI Sales Pipeline", 6314),
    (8, "Power BI Top 5 Opportunities", 6315),
    (8, "Power BI WorkDate Calc.", 6313),
    (8, "purchaseDocumentLines", 6405),
    (8, "purchaseDocuments", 6404),
    (8, "salesDocumentLines", 6403),
    (8, "salesDocuments", 6402),
    (8, "workflowCustomers", 6408),
    (8, "workflowGenJournalBatches", 6406),
    (8, "workflowGenJournalLines", 6407),
    (8, "workflowItems", 6409),
    (8, "workflowPurchaseDocumentLines", 6405),
    (8, "workflowPurchaseDocuments", 6404),
    (8, "workflowSalesDocumentLines", 6403),
    (8, "workflowSalesDocuments", 6402),
    (8, "workflowVendors", 6410),
    (8, "workflowWebhookSubscriptions", 831),
    (9, "BankAccountLedgerEntries", 264),
    (9, "Cust.LedgerEntries", 262),
    (9, "DimensionSetEntries", 260),
    (9, "FALedgerEntries", 267),
    (9, "G/LBudgetEntries", 270),
    (9, "G/LEntries", 261),
    (9, "ItemLedgerEntries", 265),
    (9, "JobLedgerEntries", 268),
    (9, "Power BI Cust. Item Ledg. Ent.", 61),
    (9, "Power BI Cust. Ledger Entries", 62),
    (9, "Power BI Customer List", 50),
    (9, "Power BI GL Amount List", 53),
    (9, "Power BI GL BudgetedAmount", 58),
    (9, "Power BI Item Purchase List", 52),
    (9, "Power BI Item Sales List", 57),
    (9, "Power BI Jobs List", 54),
    (9, "Power BI Purchase Hdr. Vendor", 64),
    (9, "Power BI Purchase List", 56),
    (9, "Power BI Sales Hdr. Cust.", 60),
    (9, "Power BI Sales List", 55),
    (9, "Power BI Top Cust. Overview", 59),
    (9, "Power BI Vend. Item Ledg. Ent.", 65),
    (9, "Power BI Vendor Ledger Entries", 63),
    (9, "Power BI Vendor List", 51),
    (9, "Res.LedgerEntries", 269),
    (9, "SegmentLines", 106),
    (9, "ValueEntries", 266),
    (9, "VendorLedgerEntries", 263),
];

/// The Full Name of the session user's User row. The corpus pins only that it is not blank and is not the user name
/// (corpus:"W6 System Field Stamps"/UserNameSystemFields_NormalAndTemporaryRecord, `is_user_id=No` and `blank=No` for SystemCreatedByFullName, which holds it);
/// the text itself is AL Runner's (docs/probes-needed.md, Identity).
pub(crate) const SESSION_USER_FULL_NAME: &str = "Test User";

/// A text value for the field `id`, as a Code or a Text by the field's type.
fn text(t: &TableDef, id: u32, s: &str) -> Value {
    match t.fields.iter().find(|f| f.id == id).map(|f| &f.ty) {
        Some(RtType::Code(_)) => Value::Code(s.to_string().into()),
        _ => Value::Text(s.to_string().into()),
    }
}

/// Whether `seed_platform_rows` has a seed for the table with this id. Keep it in step with the `match id` there: a
/// table missing here is never seeded.
fn has_seed(id: u32) -> bool {
    matches!(
        id,
        super::profiles::ALL_PROFILE
            | super::profile_settings::TENANT_PROFILE_SETTING
            | TENANT_REPORT_LAYOUT_SELECTION
            | ODATA_EDM_TYPE
            | WEB_SERVICE
            | TENANT_WEB_SERVICE
            | COMPANY
            | USER
            | USER_PROPERTY
            | USER_PERSONALIZATION
            | ACCESS_CONTROL
    )
}

/// The object indexes `seed_platform_rows` visits, in object order: compiled tables with a definition and a seed.
/// They depend on the program only.
pub(crate) fn seed_tables(engine: &crate::Engine) -> Box<[usize]> {
    engine
        .program
        .objects
        .heads()
        .iter()
        .enumerate()
        .filter(|(oi, o)| {
            !o.uncompiled
                && o.kind == al_ir::ObjKind::Table
                && o.id.is_some_and(has_seed)
                && engine.tables[*oi].is_some()
        })
        .map(|(oi, _)| oi)
        .collect()
}

/// The Web Service rows of a fresh tenant (without their SystemId): the table `id` is `WEB_SERVICE` or `TENANT_WEB_SERVICE`.
fn web_service_rows(t: &TableDef, id: u32) -> Vec<Row> {
    let rows = if id == WEB_SERVICE {
        WEB_SERVICES
    } else {
        TENANT_WEB_SERVICES
    };
    rows.iter()
        .map(|&(object_type, name, object_id)| {
            let mut r = super::blank(t);
            set!(r, t, 3, super::option(t, 3, object_type));
            set!(r, t, 9, text(t, 9, name));
            set!(r, t, 6, Value::Integer(object_id));
            set!(r, t, 12, Value::Boolean(true));
            r
        })
        .collect()
}

/// The table of a web service row: Web Service (the system's) or Tenant Web Service (`Session::service_table_row`).
#[derive(Clone, Copy)]
pub(crate) enum ServiceTable {
    WebService,
    TenantWebService,
}

/// One web service row that names an object ([`Session::service_rows`]).
pub(crate) struct NamingRow {
    pub(crate) name: String,
    pub(crate) published: bool,
    /// Every column but Object Type, Object ID, Service Name and Published is as a blank row has it.
    pub(crate) blank_else: bool,
    /// A fresh tenant has a row with this Service Name for the object.
    pub(crate) seeded: bool,
}

/// The first id of the system fields (SystemId, SystemCreatedAt, ...): a fresh tenant's row and an inserted row differ there.
const SYSTEM_FIELDS: u32 = 2_000_000_000;

/// What a web service table holds for one object ([`Session::service_table_row`]).
pub(crate) enum ServiceRow {
    /// No row names it.
    None,
    /// One row names it, with Object Type, Object ID, Service Name and Published = Yes set and every other column (both
    /// Exclude columns included) as a blank row has it; `seeded`: a fresh tenant has this row (the same Service Name).
    Plain { name: String, seeded: bool },
    /// More than one row names it, or its one row has another column set (Published = No, an Exclude column).
    Other,
}

/// The Service Name of the row of a fresh tenant (the rows above) that names the object, or `None`.
fn seeded_service_name(which: ServiceTable, object_type: i32, object_id: i32) -> Option<&'static str> {
    let seed = match which {
        ServiceTable::WebService => WEB_SERVICES,
        ServiceTable::TenantWebService => TENANT_WEB_SERVICES,
    };
    seed.iter()
        .find(|&&(ty, _, id)| ty == object_type && id == object_id)
        .map(|&(_, name, _)| name)
}

impl Session {
    /// Whether a Web Service or Tenant Web Service row names the object of `object_type` (the tables' Object Type ordinal:
    /// 5 Codeunit, 8 Page, 9 Query) and `object_id`: the store's rows when the program has the table, else the rows of a
    /// fresh tenant above.
    pub(crate) fn web_service_row_names(
        &self,
        object_type: i32,
        object_id: i32,
    ) -> Result<bool, al_builtins::native::Signal> {
        for which in [ServiceTable::WebService, ServiceTable::TenantWebService] {
            if !matches!(self.service_table_row(which, object_type, object_id)?, ServiceRow::None) {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// The rows of the table `which` that name the object, as one of [`ServiceRow`]'s cases ([`Session::service_rows`]).
    pub(crate) fn service_table_row(
        &self,
        which: ServiceTable,
        object_type: i32,
        object_id: i32,
    ) -> Result<ServiceRow, al_builtins::native::Signal> {
        let mut rows = self.service_rows(which, object_type, object_id)?;
        Ok(match (rows.pop(), rows.is_empty()) {
            (None, _) => ServiceRow::None,
            (Some(r), true) if r.published && r.blank_else => ServiceRow::Plain {
                name: r.name,
                seeded: r.seeded,
            },
            _ => ServiceRow::Other,
        })
    }

    /// Every row of the table `which` that names the object, in primary key order: the store's rows when the program has
    /// the table, else the row of a fresh tenant above.
    pub(crate) fn service_rows(
        &self,
        which: ServiceTable,
        object_type: i32,
        object_id: i32,
    ) -> Result<Vec<NamingRow>, al_builtins::native::Signal> {
        let table = match which {
            ServiceTable::WebService => WEB_SERVICE,
            ServiceTable::TenantWebService => TENANT_WEB_SERVICE,
        };
        let seeded = seeded_service_name(which, object_type, object_id);
        let heads = self.engine.program.objects.heads();
        let loaded = heads
            .iter()
            .position(|o| o.kind == al_ir::ObjKind::Table && o.id == Some(table))
            .and_then(|oi| self.engine.tables[oi].clone());
        let Some(t) = loaded else {
            return Ok(seeded
                .map(|name| NamingRow {
                    name: name.to_string(),
                    published: true,
                    blank_else: true,
                    seeded: true,
                })
                .into_iter()
                .collect());
        };
        let eq = |id: u32, v: Value| {
            Ok::<_, al_builtins::native::Signal>(al_builtins::filter::FieldFilter {
                equal_ends: None,
                lang: al_builtins::filter::filter_language(),
                field: pos(&t, id)?,
                expr: al_builtins::filter::FilterExpr::Eq(v),
                group: 0,
            })
        };
        let filters = [
            eq(3, super::option(&t, 3, object_type))?,
            eq(6, Value::Integer(object_id))?,
        ];
        let err = |e: al_data::StoreError| al_builtins::native::Signal::unsupported(format!("{e}"));
        // Object Type, Object ID, Service Name and Published set, every other column as a blank row has it: the columns of
        // the rows of a fresh tenant (`web_service_rows`) and of a row inserted with only these set.
        let blank = super::blank(&t);
        let mut out = Vec::new();
        let mut after: Option<Vec<Value>> = None;
        loop {
            let scan = al_data::Scan {
                key: 0,
                filters: &filters,
                ascending: true,
                after: after.as_deref(),
            };
            let Some(row) = self.store.next(&self.cx, &t, &scan).map_err(err)? else {
                return Ok(out);
            };
            let blank_else = t.fields.iter().enumerate().all(|(i, f)| match f.id {
                3 | 6 | 9 | 12 => true,
                id if id >= SYSTEM_FIELDS => true,
                _ => matches!(
                    al_builtins::ops::compare(&row[i], &blank[i]),
                    Ok(std::cmp::Ordering::Equal)
                ),
            });
            let (name, blank_else) = match &row[pos(&t, 9)?] {
                Value::Text(n) | Value::Code(n) => (n.as_str().to_string(), blank_else),
                _ => (String::new(), false),
            };
            out.push(NamingRow {
                seeded: seeded == Some(name.as_str()),
                published: matches!(row[pos(&t, 12)?], Value::Boolean(true)),
                name,
                blank_else,
            });
            after = Some(al_data::position(&t, 0, &row));
        }
    }

    /// The seed rows that depend on the program only (All Profile, Web Service, Tenant Web Service), without their
    /// SystemId, per object index of `tables`. A session clones them instead of building them again.
    fn program_seed_rows(
        &self,
        engine: &crate::Engine,
        tables: &[usize],
    ) -> std::collections::HashMap<usize, Vec<Row>> {
        let heads = engine.program.objects.heads();
        let mut out = std::collections::HashMap::new();
        for &oi in tables {
            let (Some(id), Some(t)) = (heads[oi].id, engine.tables[oi].as_ref()) else {
                continue;
            };
            match id {
                super::profiles::ALL_PROFILE => {
                    out.insert(oi, self.profile_seed_rows(t));
                }
                WEB_SERVICE | TENANT_WEB_SERVICE => {
                    out.insert(oi, web_service_rows(t, id));
                }
                _ => {}
            }
        }
        out
    }

    /// Inserts one seed row of a table that holds several, with a SystemId like any inserted row.
    fn insert_seed(&mut self, t: &TableDef, mut r: Row) {
        if let Some(p) = t.fields.iter().position(|f| f.id == 2_000_000_000) {
            r[p] = Value::Guid(self.fresh_system_id());
        }
        self.store_seed(t, r);
    }

    /// Writes one seed row. A row that is there already is left alone. A write the store refuses is kept as the session's
    /// seed refusal (al-runner issue 7644: its result was dropped), so that no test runs against a table without its seed.
    pub(super) fn store_seed(&mut self, t: &TableDef, r: Row) {
        if let Err(e) = self.store.insert(&self.cx, t, r) {
            self.refuse_seed(t, &e);
        }
    }

    fn refuse_seed(&mut self, t: &TableDef, e: &al_data::StoreError) {
        self.seed_refusal
            .get_or_insert_with(|| format!("the platform rows of table {} could not be written: {e}", t.name));
    }

    /// Why a write of the platform's seed rows was refused, when one was: every test of the session is refused with it.
    pub fn seed_refusal(&self) -> Option<&str> {
        self.seed_refusal.as_deref()
    }

    /// Writes the platform's seed rows into the tables the program compiled, then commits.
    pub(crate) fn seed_platform_rows(&mut self, i: &Ident) {
        let engine = self.engine.clone();
        let mut wrote = false;
        let heads = engine.program.objects.heads();
        // Only the tables that have a seed (worked out once per program, in object order), not every object head.
        let seed_tables = engine.seed_tables.get_or_init(|| seed_tables(&engine));
        // The rows that depend on the program only, worked out once per engine (the SystemId is the session's).
        let own;
        let cached = match engine
            .seed_rows
            .get_or_init(|| SeedRows::try_new(self.program_seed_rows(&engine, seed_tables)))
        {
            Some(shared) => &shared.0,
            None => {
                own = self.program_seed_rows(&engine, seed_tables);
                &own
            }
        };
        for &oi in seed_tables.iter() {
            let o = &heads[oi];
            let (Some(id), al_ir::ObjKind::Table) = (o.id, if o.uncompiled { al_ir::ObjKind::Other } else { o.kind })
            else {
                continue;
            };
            let Some(t) = engine.tables[oi].as_ref() else { continue };
            let row: Row = match id {
                super::profiles::ALL_PROFILE => {
                    wrote |= self.seed_profiles(t, &cached[&oi]);
                    continue;
                }
                super::profile_settings::TENANT_PROFILE_SETTING => {
                    wrote |= self.seed_profile_settings(t, i);
                    continue;
                }
                TENANT_REPORT_LAYOUT_SELECTION => {
                    for &(report, layout) in TENANT_REPORT_LAYOUT_SELECTIONS {
                        let mut r = super::blank(t);
                        set!(r, t, 1, Value::Integer(report));
                        set!(r, t, 2, text(t, 2, layout));
                        // The Base Application's id on every row (corpus:"LT AD Plat Rows Layout"/Rows_TenantReportLayoutSelection_01,
                        // BC 27, 28 and 29).
                        set!(
                            r,
                            t,
                            3,
                            Value::Guid(al_builtins::ops::parse_guid(BASE_APPLICATION_APP_ID).expect("a literal guid"))
                        );
                        self.insert_seed(t, r);
                    }
                    wrote = true;
                    continue;
                }
                ODATA_EDM_TYPE => {
                    for &(key, description, edm_xml) in ODATA_EDM_TYPES {
                        let mut r = super::blank(t);
                        set!(r, t, 1, text(t, 1, key));
                        set!(r, t, 2, text(t, 2, description));
                        let blob = al_builtins::stream::new_blob();
                        al_builtins::stream::write_bytes(&blob, edm_xml.as_bytes());
                        set!(r, t, 10, Value::Blob(blob));
                        self.insert_seed(t, r);
                    }
                    wrote = true;
                    continue;
                }
                WEB_SERVICE | TENANT_WEB_SERVICE => {
                    for r in &cached[&oi] {
                        self.insert_seed(t, r.clone());
                    }
                    wrote = true;
                    continue;
                }
                COMPANY if !i.companies.is_empty() => {
                    // ADR-046 step 1 under the `--companies` opt-in: one row per declared company, in the order given.
                    // The session company's row is the row of the default mode. Another company's row has `Evaluation
                    // Company` No and `Display Name` empty, as "My Company" of the corpus database
                    // (corpus:"LT BF Install Tests"/Companies_OfTheDatabase_NamesInKeyOrder, ADR-046 amendment 1, A6); its `Id` is a host
                    // value, as the session company's is (ADR-013 decision 9). The corpus database's session company is
                    // an evaluation company (corpus:"LT BF Install Tests"/Companies_OfTheDatabase_NamesInKeyOrder), but a run's own database need not be one, and Company-Initialize reads
                    // the flag, so it is not set here (ADR-046 amendment 2).
                    for (k, name) in i.companies.iter().enumerate() {
                        let mut r = super::blank(t);
                        set!(r, t, 1, text(t, 1, name));
                        let mut id = i.company_id;
                        if *name != i.company {
                            id[8] = (k >> 8) as u8;
                            id[9] = k as u8;
                        }
                        set!(r, t, 8000, Value::Guid(id));
                        if let Some(p) = t.fields.iter().position(|f| f.id == 2_000_000_000) {
                            r[p] = Value::Guid(self.fresh_system_id());
                        }
                        self.store_seed(t, r);
                    }
                    wrote = true;
                    continue;
                }
                COMPANY => {
                    let mut r = super::blank(t);
                    set!(r, t, 1, text(t, 1, &i.company));
                    set!(r, t, 8000, Value::Guid(i.company_id));
                    r
                }
                USER => {
                    let mut r = super::blank(t);
                    set!(r, t, 1, Value::Guid(i.user_sid));
                    set!(r, t, 2, text(t, 2, &i.user_id));
                    set!(r, t, 3, text(t, 3, SESSION_USER_FULL_NAME));
                    r
                }
                // Every User has a User Property row (onprem permissions/access-control/TestUserPropertySessionUser.al:312-330).
                USER_PROPERTY => {
                    let telemetry = self.new_guid();
                    crate::usertable::property_seed(t, i.user_sid, telemetry)
                }
                // The session user's row exists when a test runs: the runner's client session is the
                // sign-in that creates it. One row, Scope Tenant, App ID Base Application, language
                // and locale 1033, a profile id that is not blank; the profile, time zone and company
                // are tenant data and not pinned (corpus:"Probe User Personalization"/UserPersonalization_RowOfTheSessionUser_Exists).
                // The profile is the default one, an assumption.
                USER_PERSONALIZATION => {
                    let mut r = super::blank(t);
                    let mut set = |id: u32, v: Value| {
                        if let Some(p) = t.fields.iter().position(|f| f.id == id) {
                            r[p] = v;
                        }
                    };
                    set(3, Value::Guid(i.user_sid));
                    set(9, text(t, 9, "BUSINESS MANAGER"));
                    set(
                        10,
                        Value::Guid([
                            0x43, 0x7d, 0xbf, 0x0e, 0x84, 0xff, 0x41, 0x7a, 0x96, 0x5d, 0xed, 0x2b, 0xb9, 0x65, 0x09,
                            0x72,
                        ]),
                    );
                    if let Some(RtType::Option(m)) = t.fields.iter().find(|f| f.id == 11).map(|f| &f.ty) {
                        set(11, Value::Option(1, m.clone()));
                    }
                    set(12, Value::Integer(1033));
                    set(27, Value::Integer(1033));
                    // The row carries the session company and the host's time zone (corpus:"W6 User Personalization":
                    // row_company_blank and row_time_zone_blank are No, and SessionSettings.Init matches the row).
                    for (name, value) in [("Company", i.company.clone()), ("Time Zone", i.time_zone.clone())] {
                        if let Some(p) = t.fields.iter().position(|f| f.name.eq_ignore_ascii_case(name)) {
                            r[p] = Value::Text(value.into());
                        }
                    }
                    r
                }
                ACCESS_CONTROL => {
                    let mut r = super::blank(t);
                    set!(r, t, 1, Value::Guid(i.user_sid));
                    set!(r, t, 2, text(t, 2, "SUPER"));
                    r
                }
                _ => continue,
            };
            let mut row = row;
            // Every table has a SystemId; a seeded row gets one like any inserted row.
            if let Some(p) = t.fields.iter().position(|f| f.id == 2_000_000_000) {
                row[p] = Value::Guid(self.fresh_system_id());
            }
            self.store_seed(t, row);
            wrote = true;
        }
        wrote |= self.restore_company_rows();
        if wrote {
            self.commit_transaction();
        }
    }

    /// A run with test data: each company's row of the Company table takes every column the restored database's own row
    /// of that company holds (`Evaluation Company`, `Display Name`, `Id`, ...), not the runner's default (al-runtime
    /// issue 6505; data of the database, not a language rule). Which companies there are stays the runner's (ADR-046): a
    /// row of the database for a company the run has none for is not added. True when a row changed.
    fn restore_company_rows(&mut self) -> bool {
        let (Some(td), Some(t)) = (self.engine.test_data.clone(), self.company_table()) else {
            return false;
        };
        let Some(name_at) = t.fields.iter().position(|f| f.id == 1) else {
            return false;
        };
        let (fields, restored) = crate::testdata::TestBacking::new(&self.engine, td).company_rows(t.object, &t);
        let mut changed = false;
        for b in restored {
            let mut row = match self.store.get(&self.cx, &t, std::slice::from_ref(&b[name_at])) {
                Ok(Some(row)) => row,
                Ok(None) => continue,
                Err(e) => {
                    self.refuse_seed(&t, &e);
                    continue;
                }
            };
            for &f in &fields {
                row[f] = b[f].clone();
            }
            match self.store.modify(&self.cx, &t, row) {
                Ok(_) => changed = true,
                Err(e) => self.refuse_seed(&t, &e),
            }
        }
        changed
    }
}

#[cfg(test)]
mod tests {
    use super::SeedRows;
    use al_sema::workspace::AppSource;

    const SRC: &str = r#"
table 2000000178 "All Profile" {
    fields { field(1; Scope; Option) { OptionMembers = System,Tenant; } field(2; "App ID"; Guid) { } field(3; "Profile ID"; Code[30]) { }
        field(4; Description; Text[250]) { } field(5; "Role Center ID"; Integer) { } field(6; "Default Role Center"; Boolean) { }
        field(13; "Disable Personalization"; Boolean) { } field(14; "App Name"; Text[250]) { } field(15; Enabled; Boolean) { }
        field(16; Caption; Text[100]) { } field(17; Promoted; Boolean) { } }
    keys { key(PK; Scope, "App ID", "Profile ID") { } }
}
profile "P One" { RoleCenter = 9006; }
profile "P Two" { RoleCenter = 9006; Enabled = false; }
"#;

    /// The seed rows that depend on the program only are worked out by the first session of an engine; the next session
    /// takes them from the engine and holds the same rows, each with a SystemId of its own.
    #[test]
    fn program_seed_rows_are_built_once_per_engine() {
        let (ws, l) = al_sema::lower::compile(
            vec![AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("f.al".into(), SRC.into())],
            }],
            &Default::default(),
        );
        assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
        let engine = crate::Engine::new(l.program, Vec::new());
        assert!(engine.seed_rows.get().is_none());
        let first = crate::Session::new(engine.clone());
        let built = engine.seed_rows.get().expect("the first session builds the rows");
        let shared = built.as_ref().expect("plain values can be shared");
        assert!(shared.0.values().any(|r| r.len() == 2), "two profile rows");
        let at = shared as *const SeedRows;
        let second = crate::Session::new(engine.clone());
        assert!(std::ptr::eq(at, engine.seed_rows.get().unwrap().as_ref().unwrap()));
        drop((first, second));
    }

    /// A seed row the store refuses (al-runner issue 7644: the result of the write was dropped) leaves the session refusing
    /// every test with the store's reason, instead of running them against a table without its platform rows. A Blob in the
    /// key is the one way to make the store refuse a seed row from AL source.
    #[test]
    fn a_seed_row_the_store_refuses_makes_the_session_refuse() {
        let src = SRC
            .replace(
                "field(16; Caption; Text[100]) { }",
                "field(16; Caption; Text[100]) { } field(18; Pic; Blob) { }",
            )
            .replace(
                "key(PK; Scope, \"App ID\", \"Profile ID\")",
                "key(PK; Scope, \"App ID\", \"Profile ID\", Pic)",
            );
        let (ws, l) = al_sema::lower::compile(
            vec![AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("f.al".into(), src)],
            }],
            &Default::default(),
        );
        assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
        let engine = crate::Engine::new(l.program, Vec::new());
        let session = crate::Session::new(engine.clone());
        let why = session.seed_refusal().expect("the seed of All Profile was refused");
        assert!(why.contains("All Profile"), "{why}");
        // The program without the Blob seeds without a refusal.
        let (_, l) = al_sema::lower::compile(
            vec![AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("f.al".into(), SRC.into())],
            }],
            &Default::default(),
        );
        assert!(
            crate::Session::new(crate::Engine::new(l.program, Vec::new()))
                .seed_refusal()
                .is_none()
        );
    }
}
