// GetUrl(ClientType::Current) under --no-client for objects that the app's own WebServices.xml publishes (al-runner issue 9707,
// review round 3). The probe's page_published cell measures a page published this way.
table 50150 "NGX Row" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { Clustered = true; } } }
page 50151 "NGX Card" { PageType = Card; SourceTable = "NGX Row"; layout { area(Content) { field(No; Rec."No.") { } } } }
query 50152 "NGX Query" { elements { dataitem(Row; "NGX Row") { column(No; "No.") { } } } }
codeunit 50153 "NGX Service" { procedure Ping(): Text begin exit('pong'); end; }
page 50154 "NGX Unpublished" { PageType = Card; SourceTable = "NGX Row"; layout { area(Content) { field(No; Rec."No.") { } } } }
page 50155 "NGX Plain" { PageType = Card; SourceTable = "NGX Row"; layout { area(Content) { field(No; Rec."No.") { } } } }

codeunit 50160 "NGX Tests"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure XmlPage() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NGX Card")); end;
    [Test] procedure XmlPageEmptyCompany() begin Show(GetUrl(ClientType::Current, '', ObjectType::Page, Page::"NGX Card")); end;
    [Test] procedure XmlPageMyCompany() begin Show(GetUrl(ClientType::Current, 'My Company', ObjectType::Page, Page::"NGX Card")); end;
    [Test] procedure XmlCodeunit() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Codeunit, Codeunit::"NGX Service")); end;
    [Test] procedure PlainPage() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NGX Plain")); end;
    [Test] procedure XmlPageExplicitODataV4() begin Show(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, Page::"NGX Card")); end;
}
codeunit 50161 "NGX R XmlQuery"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure XmlQuery() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Query, Query::"NGX Query")); end;
}
codeunit 50162 "NGX R XmlPageRecord"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure XmlPageRecord() var R: Record "NGX Row"; begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NGX Card", R)); end;
}
codeunit 50163 "NGX R XmlUnpublished"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure XmlUnpublished() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NGX Unpublished")); end;
}
codeunit 50164 "NGX R XmlCodeunitEmptyCompany"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure XmlCodeunitEmptyCompany() begin Show(GetUrl(ClientType::Current, '', ObjectType::Codeunit, Codeunit::"NGX Service")); end;
}
