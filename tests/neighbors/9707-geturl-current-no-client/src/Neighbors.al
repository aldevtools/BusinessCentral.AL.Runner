table 50100 "NG Row"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
page 50101 "NG Card" { PageType = Card; SourceTable = "NG Row"; layout { area(Content) { field(No; Rec."No.") { } } } }
report 50102 "NG Report" { ProcessingOnly = true; dataset { dataitem(Row; "NG Row") { } } }
query 50103 "NG Query" { elements { dataitem(Row; "NG Row") { column(No; "No.") { } } } }
xmlport 50104 "NG Xmlport" { schema { textelement(Root) { tableelement(Row; "NG Row") { fieldelement(No; Row."No.") { } } } } }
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
    [Test] procedure PageRecord() var R: Record "NG Row"; begin R."No." := 'A'; R.Insert(); Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R)); end;
    [Test] procedure PageRecordFiltersFalse() var R: Record "NG Row"; begin R."No." := 'A'; R.Insert(); Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R, false)); end;
    [Test] procedure PageRecordFiltersTrue() var R: Record "NG Row"; begin R."No." := 'A'; R.Insert(); R.SetRange("No.", 'A'); Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R, true)); end;
    [Test] procedure InCalledCodeunit() var H: Codeunit "NG Helper"; begin Show(H.Current()); end;
    [Test] procedure InSubscriber() var Url: Text; begin OnUrl(Url); Show(Url); end;
    [Test] procedure ExplicitWeb() begin Show(GetUrl(ClientType::Web)); end;
    [Test] procedure ExplicitODataV4() begin Show(GetUrl(ClientType::ODataV4)); end;
    [Test] procedure ExplicitODataV4Company() begin Show(GetUrl(ClientType::ODataV4, CompanyName())); end;
    [Test] procedure OtherCompanyPage() begin Show(GetUrl(ClientType::Current, 'My Company', ObjectType::Page, Page::"NG Card")); end;
    [Test] procedure UndeclaredPage() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, 50199)); end;
    [Test] procedure ObjPageNegative() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, -1)); end;
    [Test] procedure CompanyPercent() begin Show(GetUrl(ClientType::Current, 'A%B')); end;
    [Test] procedure PublishedPage()
    var
        Ws: Record "Tenant Web Service";
    begin
        Ws."Object Type" := Ws."Object Type"::Page;
        Ws."Service Name" := 'NGCard';
        Ws."Object ID" := Page::"NG Card";
        Ws.Published := true;
        Ws.Insert();
        Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card"));
    end;
    [Test] procedure CurrentClientTypeRead() begin Show(Format(CurrentClientType())); end;
}

// GetUrl(ClientType::Current) in the test codeunit's OnRun, outside a test method.
codeunit 50111 "NG OnRun Tests"
{
    Subtype = Test;

    trigger OnRun()
    begin
        CurrentInOnRun := GetUrl(ClientType::Current);
    end;

    var
        CurrentInOnRun: Text;

    [Test] procedure InOnRun() begin Error('URL %1', CurrentInOnRun); end;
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
