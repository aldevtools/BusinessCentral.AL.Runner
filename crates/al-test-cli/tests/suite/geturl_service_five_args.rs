//! GetUrl of a service client type (SOAP, OData, ODataV4, Api) with five arguments: an object and a record, no UseFilters
//! (al-runner issue 7586 item 5). The pinned shapes answer the empty text (corpus:"SS UrlSvc Record Tests"/ClientCases); their
//! neighbors refuse. An object a Web Service or Tenant Web Service row names refuses with every argument list: BC gives an
//! address with the service name there (corpus:"SS UrlSvc Record Tests"/GetUrl_ServiceClients_PagePublishedAsTenantWebService), which is not built.

use super::y48_platform_probes::outcomes;
use al_test_cli::report::Outcome;

const SRC: &str = r#"
table 50100 "U Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
table 50101 "U Other" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
page 50100 "U List" { PageType = List; SourceTable = "U Row"; layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { } } } } }
page 50101 "U Card" { PageType = Card; SourceTable = "U Row"; layout { area(Content) { field(IdCtl; Rec.Id) { } } } }
page 50102 "U Api" { PageType = API; SourceTable = "U Row"; APIPublisher = 'p'; APIGroup = 'g'; APIVersion = 'v1.0';
  EntityName = 'row'; EntitySetName = 'rows'; DelayedInsert = true;
  layout { area(Content) { repeater(R) { field(id; Rec.Id) { } } } } }
codeunit 50001 "U Cu" { trigger OnRun() begin end; }
codeunit 50000 T { Subtype = Test;
  [Test] procedure Pinned() var Row: Record "U Row"; begin
    if GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, Page::"U List", Row) <> '' then Error('not empty'); end;
  [Test] procedure Temporary() var Row: Record "U Row" temporary; begin
    if GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, Page::"U List", Row) <> '' then Error('not empty'); end;
  [Test] procedure OtherTable() var Row: Record "U Other"; begin
    if GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, Page::"U List", Row) <> '' then Error('not empty'); end;
  [Test] procedure Report() var Row: Record "U Row"; begin
    if GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Report, 50100, Row) <> '' then Error('not empty'); end;
  [Test] procedure CodeunitObject() var Row: Record "U Row"; begin
    if GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Codeunit, Codeunit::"U Cu", Row) <> '' then Error('not empty'); end;
  [Test] procedure ApiPageApi() var Row: Record "U Row"; begin
    if GetUrl(ClientType::Api, CompanyName(), ObjectType::Page, Page::"U Api", Row) <> '' then Error('not empty'); end;
  [Test] procedure ApiPageODataV4() var Row: Record "U Row"; begin
    if GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, Page::"U Api", Row) <> '' then Error('not empty'); end;
  [Test] procedure CardPage() var Row: Record "U Row"; begin
    if GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, Page::"U Card", Row) <> '' then Error('not empty'); end;
  [Test] procedure CodeunitRecordRef() var Row: Record "U Row"; RR: RecordRef; begin
    RR.Open(Database::"U Row");
    if GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Codeunit, Codeunit::"U Cu", RR) <> '' then Error('not empty'); end;
  [Test] procedure ListPageRecordRef() var RR: RecordRef; begin
    RR.Open(Database::"U Row");
    if GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, Page::"U List", RR) <> '' then Error('not empty'); end;
  [Test] procedure UnknownCodeunit() var Row: Record "U Row"; begin
    if GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Codeunit, 99998, Row) <> '' then Error('not empty'); end;
  [Test] procedure ClosedRecordRef() var RR: RecordRef; begin
    if GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, Page::"U List", RR) <> '' then Error('not empty'); end;
  [Test] procedure PublishedSeedPage() begin
    if not GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, 42).EndsWith('/SalesOrder') then Error('no service address'); end;
}
"#;

#[test]
fn five_argument_service_forms() {
    let o = outcomes(SRC);
    let get = |name: &str| {
        o.iter()
            .find(|(n, _)| n == name)
            .unwrap_or_else(|| panic!("{name} in {o:?}"))
            .1
            .clone()
    };
    assert_eq!(get("Pinned"), Outcome::Pass);
    assert_eq!(get("CodeunitObject"), Outcome::Pass);
    // A List page with an open RecordRef is measured (corpus:"SS UrlSvc Record Tests"/ClientCases).
    assert_eq!(get("ListPageRecordRef"), Outcome::Pass);
    // A Record variable of any stored table, against a page of any type, an API page, or an id no object has: the empty text
    // (corpus PR 2540, "GU7586 Record Cells": the object is never read, 2147483647 and the own tables).
    for name in ["OtherTable", "ApiPageApi", "ApiPageODataV4", "UnknownCodeunit"] {
        assert_eq!(get(name), Outcome::Pass, "{name}");
    }
    // A temporary record and a RecordRef for a codeunit are not measured (a codeunit is measured with a Record only,
    // corpus:"SS UrlSvc Record Tests"/ClientCases).
    for name in ["Temporary", "CodeunitRecordRef"] {
        match get(name) {
            Outcome::NotRun(why) => assert!(why.contains("this object type or argument list"), "{name}: {why}"),
            other => panic!("{name}: {other:?}"),
        }
    }
    // A RecordRef that is not open gives the empty text for the 11 client types, ODataV4 too (assumption `geturl-closed-recordref`; cells
    // `Closed_5Args_SOAP_To_Api` of tests/al-language-https-geturl-shapes-a and `LT SO Closed RecordRef`, corpus PR 2402; the Web error: corpus:"LT P109 GetUrl"/P109_GetUrl_Overload3_ClosedRecordRef).
    assert_eq!(get("ClosedRecordRef"), Outcome::Pass);
    // A fresh tenant's published page gives its service address (GetUrlServiceObjects `P42Published_NoRecord` on the corpus
    // default branch, assumption `geturl-published-service`).
    assert_eq!(get("PublishedSeedPage"), Outcome::Pass);
}
