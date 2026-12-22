table 50100 "NG Row"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
page 50101 "NG Card" { PageType = Card; SourceTable = "NG Row"; layout { area(Content) { field(No; Rec."No.") { } } } }
page 50109 "NG List" { PageType = List; SourceTable = "NG Row"; layout { area(Content) { repeater(Rows) { field(No; Rec."No.") { } } } } }
report 50102 "NG Report" { ProcessingOnly = true; dataset { dataitem(Row; "NG Row") { } } }
query 50103 "NG Query" { elements { dataitem(Row; "NG Row") { column(No; "No.") { } } } }
xmlport 50104 "NG Xmlport" { schema { textelement(Root) { tableelement(Row; "NG Row") { fieldelement(No; Row."No.") { } } } } }
// Ids that a seeded Web Service or Tenant Web Service row names (al-vm platform/seed.rs): page 1314 and query 100 a Web Service row,
// page 5500 and query 264 a Tenant Web Service row.
page 1314 "NG Seeded Page" { PageType = Card; SourceTable = "NG Row"; layout { area(Content) { field(No; Rec."No.") { } } } }
query 100 "NG Seeded Query" { elements { dataitem(Row; "NG Row") { column(No; "No.") { } } } }
page 5500 "NG Tenant Seeded Page" { PageType = Card; SourceTable = "NG Row"; layout { area(Content) { field(No; Rec."No.") { } } } }
query 264 "NG Tenant Seeded Query" { elements { dataitem(Row; "NG Row") { column(No; "No.") { } } } }
codeunit 50105 "NG Helper"
{
    procedure Current(): Text begin exit(GetUrl(ClientType::Current)); end;
}
codeunit 50106 "NG Subscriber"
{
    EventSubscriberInstance = StaticAutomatic;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NG Tests", 'OnUrl', '', false, false)]
    local procedure OnUrl(var Url: Text) begin Url := GetUrl(ClientType::Current); end;
}

// One test per shape; each fails with the text it read, so the table shows the value.
codeunit 50110 "NG Tests"
{
    Subtype = Test;

    [IntegrationEvent(false, false)]
    procedure OnUrl(var Url: Text) begin end;

    local procedure Show(Url: Text) begin Error('URL %1', Url); end;

    [Test] procedure Plain() begin Show(GetUrl(ClientType::Current)); end;
    [Test] procedure CompanyCurrent() begin Show(GetUrl(ClientType::Current, CompanyName())); end;
    [Test] procedure CompanyEmpty() begin Show(GetUrl(ClientType::Current, '')); end;
    [Test] procedure CompanyMy() begin Show(GetUrl(ClientType::Current, 'My Company')); end;
    [Test] procedure CompanyChars() begin Show(GetUrl(ClientType::Current, 'A&B/C''D é')); end;
    [Test] procedure ObjPage() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card")); end;
    [Test] procedure ObjReport() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Report, Report::"NG Report")); end;
    [Test] procedure ObjQuery() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Query, Query::"NG Query")); end;
    [Test] procedure ObjTable() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Table, Database::"NG Row")); end;
    [Test] procedure ObjCodeunit() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Helper")); end;
    [Test] procedure ObjXmlport() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::XmlPort, Xmlport::"NG Xmlport")); end;
    [Test] procedure ObjPageZero() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, 0)); end;
    [Test] procedure ObjPageNoId() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page)); end;
    [Test] procedure EmptyCompanyPage() begin Show(GetUrl(ClientType::Current, '', ObjectType::Page, Page::"NG Card")); end;
    [Test] procedure InCalledCodeunit() var H: Codeunit "NG Helper"; begin Show(H.Current()); end;
    [Test] procedure InSubscriber() var Url: Text; begin OnUrl(Url); Show(Url); end;
    [Test] procedure ExplicitWeb() begin Show(GetUrl(ClientType::Web)); end;
    [Test] procedure ExplicitODataV4() begin Show(GetUrl(ClientType::ODataV4)); end;
    [Test] procedure OtherCompanyPage() begin Show(GetUrl(ClientType::Current, 'My Company', ObjectType::Page, Page::"NG Card")); end;
    [Test] procedure UndeclaredPage() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, 50199)); end;
    [Test] procedure ObjPageNegative() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, -1)); end;
    [Test] procedure CompanyPercent() begin Show(GetUrl(ClientType::Current, 'A%B')); end;
    [Test] procedure CurrentClientTypeRead() begin Show(Format(CurrentClientType())); end;
    [Test] procedure CompanyDigits() begin Show(GetUrl(ClientType::Current, 'Company 2')); end;
    [Test] procedure EmptyCompanyReport() begin Show(GetUrl(ClientType::Current, '', ObjectType::Report, Report::"NG Report")); end;
    [Test] procedure EmptyCompanyXmlport() begin Show(GetUrl(ClientType::Current, '', ObjectType::XmlPort, Xmlport::"NG Xmlport")); end;
    [Test] procedure EmptyCompanyPageZero() begin Show(GetUrl(ClientType::Current, '', ObjectType::Page, 0)); end;
    [Test] procedure EmptyCompanyPageNoId() begin Show(GetUrl(ClientType::Current, '', ObjectType::Page)); end;
    [Test] procedure SeededPage() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Seeded Page")); end;
    [Test] procedure SeededPageEmptyCompany() begin Show(GetUrl(ClientType::Current, '', ObjectType::Page, Page::"NG Seeded Page")); end;
    [Test] procedure SeededPageMyCompany() begin Show(GetUrl(ClientType::Current, 'My Company', ObjectType::Page, Page::"NG Seeded Page")); end;
    [Test] procedure SeededQuery() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Query, Query::"NG Seeded Query")); end;
    [Test] procedure TenantSeededPage() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Tenant Seeded Page")); end;
    [Test] procedure DependencyReport() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Report, Report::"NGD Report")); end;
    [Test] procedure DependencyTable() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Table, Database::"NGD Row")); end;
    [Test] procedure UndeclaredTable() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Table, 2000000006)); end;
    [Test] procedure RecordRefMyPage() var R: Record "NG Row"; Ref: RecordRef; begin Ref.GetTable(R); Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", Ref)); end;
}

// GetUrl(ClientType::Current) in the test codeunit's OnRun, outside a test method.
codeunit 50111 "NG OnRun Tests"
{
    Subtype = Test;

    trigger OnRun()
    begin
        CurrentInOnRun := GetUrl(ClientType::Current);
        ClientTypeInOnRun := Format(CurrentClientType());
    end;

    var
        CurrentInOnRun: Text;
        ClientTypeInOnRun: Text;

    [Test] procedure InOnRun() begin Error('URL %1', CurrentInOnRun); end;
    [Test] procedure ClientTypeOnRun() begin Error('TYPE %1', ClientTypeInOnRun); end;
}

// GetUrl(ClientType::Current) in install code (a session of its own, not the test session).
table 50107 "NG Install Url"
{
    fields { field(1; Id; Integer) { } field(2; Url; Text[250]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 50108 "NG Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany()
    var
        Row: Record "NG Install Url";
    begin
        Row.Id := 1;
        Row.Url := CopyStr(GetUrl(ClientType::Current), 1, 250);
        if Row.Insert() then;
    end;
}
codeunit 50112 "NG Install Tests"
{
    Subtype = Test;
    [Test] procedure InInstallCode() var Row: Record "NG Install Url"; begin Row.Get(1); Error('URL %1', Row.Url); end;
}

// One codeunit per shape that writes or may be refused after a write: a refusal mid-test leaves its codeunit untrusted.
codeunit 50113 "NG PageRecord"
{
    Subtype = Test;
    [Test] procedure Run() var R: Record "NG Row"; begin R."No." := 'A'; R.Insert(); Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R)); end;
}
codeunit 50114 "NG PageRecordFiltersFalse"
{
    Subtype = Test;
    [Test] procedure Run() var R: Record "NG Row"; begin R."No." := 'A'; R.Insert(); Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R, false)); end;
}
codeunit 50115 "NG PageRecordFiltersTrue"
{
    Subtype = Test;
    [Test] procedure Run() var R: Record "NG Row"; begin R."No." := 'A'; R.Insert(); R.SetRange("No.", 'A'); Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R, true)); end;
}
codeunit 50116 "NG PageRecordFiltered"
{
    Subtype = Test;
    [Test] procedure Run() var R: Record "NG Row"; begin R."No." := 'A'; R.Insert(); R.SetRange("No.", 'A'); Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R)); end;
}
codeunit 50117 "NG PageRecordFilteredFalse"
{
    Subtype = Test;
    [Test] procedure Run() var R: Record "NG Row"; begin R."No." := 'A'; R.Insert(); R.SetRange("No.", 'A'); Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R, false)); end;
}
codeunit 50118 "NG PageRecordRefFiltered"
{
    Subtype = Test;
    [Test] procedure Run() var R: Record "NG Row"; Ref: RecordRef; begin R."No." := 'A'; R.Insert(); R.SetRange("No.", 'A'); Ref.GetTable(R); Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", Ref)); end;
}
codeunit 50119 "NG PageRecordNotInserted"
{
    Subtype = Test;
    [Test] procedure Run() var R: Record "NG Row"; begin R."No." := 'A'; R.SetRange("No.", 'A'); Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R)); end;
}
codeunit 50120 "NG PageRecordOtherValue"
{
    Subtype = Test;
    [Test] procedure Run() var R: Record "NG Row"; begin R."No." := 'A'; R.Insert(); R.SetRange("No.", 'B'); Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R)); end;
}
codeunit 50121 "NG PageRecordTemporary"
{
    Subtype = Test;
    [Test] procedure Run() var R: Record "NG Row" temporary; begin R."No." := 'A'; R.Insert(); R.SetRange("No.", 'A'); Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R)); end;
}
codeunit 50122 "NG PageRecordRefUseFilters"
{
    Subtype = Test;
    [Test] procedure Run() var R: Record "NG Row"; Ref: RecordRef; begin R."No." := 'A'; R.Insert(); R.SetRange("No.", 'A'); Ref.GetTable(R); Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", Ref, true)); end;
}
codeunit 50123 "NG ListPageRecord"
{
    Subtype = Test;
    [Test] procedure Run() var R: Record "NG Row"; begin R."No." := 'A'; R.Insert(); R.SetRange("No.", 'A'); Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG List", R)); end;
}
codeunit 50124 "NG PublishedPage"
{
    Subtype = Test;
    [Test] procedure Run()
    var
        Ws: Record "Tenant Web Service";
    begin
        Ws."Object Type" := Ws."Object Type"::Page;
        Ws."Service Name" := 'NGCard';
        Ws."Object ID" := Page::"NG Card";
        Ws.Published := true;
        Ws.Insert();
        Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card"));
    end;
}
codeunit 50125 "NG PublishedCodeunit"
{
    Subtype = Test;
    [Test] procedure Run()
    var
        Ws: Record "Tenant Web Service";
    begin
        Ws."Object Type" := Ws."Object Type"::Codeunit;
        Ws."Service Name" := 'NGHelper';
        Ws."Object ID" := Codeunit::"NG Helper";
        Ws.Published := true;
        Ws.Insert();
        Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Helper"));
    end;
}
codeunit 50126 "NG SystemPublishedCodeunit"
{
    Subtype = Test;
    [Test] procedure Run()
    var
        Ws: Record "Web Service";
    begin
        Ws."Object Type" := Ws."Object Type"::Codeunit;
        Ws."Service Name" := 'NGHelperSystem';
        Ws."Object ID" := Codeunit::"NG Helper";
        Ws.Published := true;
        Ws.Insert();
        Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Helper"));
    end;
}

// A test the runner refuses (here or on main) sits in a codeunit of its own: a refusal mid-codeunit would taint the tests after it.
codeunit 50130 "NG R ExplicitODataV4Company"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure ExplicitODataV4Company() begin Show(GetUrl(ClientType::ODataV4, CompanyName())); end;
}
codeunit 50131 "NG R SeededPageRecord"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure SeededPageRecord() var R: Record "NG Row"; begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Seeded Page", R)); end;
}
codeunit 50132 "NG R TenantSeededQuery"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure TenantSeededQuery() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Query, Query::"NG Tenant Seeded Query")); end;
}
codeunit 50133 "NG R UndeclaredReport"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure UndeclaredReport() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Report, 50199)); end;
}
codeunit 50134 "NG R CompanyOtherChars"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure CompanyOtherChars() begin Show(GetUrl(ClientType::Current, 'A€B')); end;
}
codeunit 50135 "NG R OtherCompanyUnknown"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure OtherCompanyUnknown() begin Show(GetUrl(ClientType::Current, 'Nope', ObjectType::Page, Page::"NG Card")); end;
}
codeunit 50136 "NG R OtherCompanyRecord"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure OtherCompanyRecord() var R: Record "NG Row"; begin Show(GetUrl(ClientType::Current, 'My Company', ObjectType::Page, Page::"NG Card", R)); end;
}
codeunit 50137 "NG R OtherSourceTablePage"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure OtherSourceTablePage() var R: Record "NGD Row"; begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R)); end;
}
// Review round 3: a seeded row a program changed (Published = No) is not the row of a fresh tenant.
codeunit 50138 "NG R SeededPageUnpublished"
{
    Subtype = Test;
    [Test] procedure SeededPageUnpublished()
    var
        Ws: Record "Web Service";
    begin
        Ws.Get(Ws."Object Type"::Page, 'AccountantPortalActivityCues');
        Ws.Published := false;
        Ws.Modify();
        Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Seeded Page"));
    end;
}
// Review round 3: service rows with the empty company and `My Company`.
codeunit 50139 "NG ServiceRowCompanies"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure SeededQueryEmptyCompany() begin Show(GetUrl(ClientType::Current, '', ObjectType::Query, Query::"NG Seeded Query")); end;
    [Test] procedure SeededQueryMyCompany() begin Show(GetUrl(ClientType::Current, 'My Company', ObjectType::Query, Query::"NG Seeded Query")); end;
}
codeunit 50140 "NG PublishedCodeunitCompanies"
{
    Subtype = Test;
    local procedure Publish()
    var
        Ws: Record "Tenant Web Service";
    begin
        Ws."Object Type" := Ws."Object Type"::Codeunit;
        Ws."Service Name" := 'NGHelper';
        Ws."Object ID" := Codeunit::"NG Helper";
        Ws.Published := true;
        Ws.Insert();
    end;
    [Test] procedure PublishedCodeunitEmptyCompany() begin Publish(); Error('URL %1', GetUrl(ClientType::Current, '', ObjectType::Codeunit, Codeunit::"NG Helper")); end;
    [Test] procedure PublishedCodeunitMyCompany() begin Publish(); Error('URL %1', GetUrl(ClientType::Current, 'My Company', ObjectType::Codeunit, Codeunit::"NG Helper")); end;
}
