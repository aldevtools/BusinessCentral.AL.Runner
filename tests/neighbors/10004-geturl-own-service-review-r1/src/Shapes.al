codeunit 78630 "NS Codeunit"
{
    procedure Ping(): Text
    begin
        exit('ok');
    end;
}

table 78631 "NS Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

page 78632 "NS List"
{
    PageType = List; SourceTable = "NS Row"; 
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }
}

page 78633 "NS CardPart"
{
    PageType = CardPart; SourceTable = "NS Row"; 
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }
}

page 78634 "NS ListPart"
{
    PageType = ListPart; SourceTable = "NS Row"; 
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }
}

page 78635 "NS Role"
{
    PageType = RoleCenter;
    layout { area(RoleCenter) {  } }
}

page 78636 "NS NoSource"
{
    PageType = StandardDialog;
    layout { area(Content) {  } }
}

page 78637 "NS Temp"
{
    PageType = List; SourceTable = "NS Row"; SourceTableTemporary = true;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }
}

page 78638 "NS Document"
{
    PageType = Document; SourceTable = "NS Row"; 
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }
}

page 78639 "NS Api"
{
    PageType = API; APIPublisher = 'NsPub'; APIGroup = 'nsGrp'; APIVersion = 'v2.0'; EntityName = 'NsRowsx'; EntitySetName = 'NsRows'; DelayedInsert = true; ODataKeyFields = SystemId; SourceTable = "NS Row"; 
    layout { area(Content) { repeater(R) { field(number; Rec.Id) { } } } }
}

page 78640 "NS Api Versions"
{
    PageType = API; APIPublisher = 'NsPub'; APIGroup = 'nsGrp'; APIVersion = 'beta', 'v10.0', 'v2.0'; EntityName = 'nsVersx'; EntitySetName = 'nsVers'; DelayedInsert = true; ODataKeyFields = SystemId; SourceTable = "NS Row"; 
    layout { area(Content) { repeater(R) { field(number; Rec.Id) { } } } }
}

page 78641 "NS Api Plain"
{
    PageType = API; APIVersion = 'v1.0'; EntityName = 'nsPlainsx'; EntitySetName = 'nsPlains'; DelayedInsert = true; ODataKeyFields = SystemId; SourceTable = "NS Row"; 
    layout { area(Content) { repeater(R) { field(number; Rec.Id) { } } } }
}

page 78642 "NS Api NoVersion"
{
    PageType = API; APIPublisher = 'NsPub'; APIGroup = 'nsGrp'; EntityName = 'nsNoversx'; EntitySetName = 'nsNovers'; DelayedInsert = true; ODataKeyFields = SystemId; SourceTable = "NS Row"; 
    layout { area(Content) { repeater(R) { field(number; Rec.Id) { } } } }
}

page 78643 "NS Api Minors"
{
    PageType = API; APIPublisher = 'NsPub'; APIGroup = 'nsGrp'; APIVersion = 'v1.0', 'v1.5'; EntityName = 'nsMinorsx'; EntitySetName = 'nsMinors'; DelayedInsert = true; ODataKeyFields = SystemId; SourceTable = "NS Row"; 
    layout { area(Content) { repeater(R) { field(number; Rec.Id) { } } } }
}

page 78647 "NS Api Minor Ten"
{
    PageType = API; APIPublisher = 'NsPub'; APIGroup = 'nsGrp'; APIVersion = 'v1.10', 'v1.2'; EntityName = 'nsMinorTensx'; EntitySetName = 'nsMinorTens'; DelayedInsert = true; ODataKeyFields = SystemId; SourceTable = "NS Row"; 
    layout { area(Content) { repeater(R) { field(number; Rec.Id) { } } } }
}

page 78648 "NS Api Two Majors"
{
    PageType = API; APIPublisher = 'NsPub'; APIGroup = 'nsGrp'; APIVersion = 'v2.0', 'v1.0'; EntityName = 'nsTwosx'; EntitySetName = 'nsTwos'; DelayedInsert = true; ODataKeyFields = SystemId; SourceTable = "NS Row"; 
    layout { area(Content) { repeater(R) { field(number; Rec.Id) { } } } }
}

query 78644 "NS Api Query"
{
    QueryType = API;
    APIPublisher = 'NsPub';
    APIGroup = 'nsGrp';
    APIVersion = 'v1.0';
    EntityName = 'nsQ';
    EntitySetName = 'nsQs';
    elements { dataitem(Row; "NS Row") { column(number; Id) { } } }
}

page 78646 "NS Api Five"
{
    PageType = API; APIPublisher = 'NsPub'; APIGroup = 'nsGrp'; APIVersion = 'v1.0', 'v1.1', 'v3.0', 'v2.0', 'beta'; EntityName = 'nsFivesx'; EntitySetName = 'nsFives'; DelayedInsert = true; ODataKeyFields = SystemId; SourceTable = "NS Row"; 
    layout { area(Content) { repeater(R) { field(number; Rec.Id) { } } } }
}

query 78646 "NS Api Five Query"
{
    QueryType = API;
    APIPublisher = 'NsPub';
    APIGroup = 'nsGrp';
    APIVersion = 'v1.0', 'v1.1', 'v3.0', 'v2.0', 'beta';
    EntityName = 'nsFiveQ';
    EntitySetName = 'nsFiveQs';
    elements { dataitem(Row; "NS Row") { column(number; Id) { } } }
}

query 78647 "NS Api Two Query"
{
    QueryType = API;
    APIPublisher = 'NsPub';
    APIGroup = 'nsGrp';
    APIVersion = 'v1.0', 'v2.0';
    EntityName = 'nsTwoQ';
    EntitySetName = 'nsTwoQs';
    elements { dataitem(Row; "NS Row") { column(number; Id) { } } }
}

query 78645 "NS Query"
{
    elements { dataitem(Row; "NS Row") { column(Id; Id) { } } }
}

codeunit 78650 "NS Url Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Publish(ObjType: Option; ObjId: Integer; Name: Text)
    var
        Ws: Record "Tenant Web Service";
    begin
        Ws.Init();
        Ws."Object Type" := ObjType;
        Ws."Object ID" := ObjId;
        Ws."Service Name" := CopyStr(Name, 1, MaxStrLen(Ws."Service Name"));
        Ws.Published := true;
        Ws.Insert();
    end;

    local procedure Clean()
    var
        Ws: Record "Tenant Web Service";
        R: Record "NS Row";
    begin
        Ws.DeleteAll();
        R.DeleteAll();
    end;

    local procedure Cu(Name: Text)
    var
        Ws: Record "Tenant Web Service";
    begin
        Publish(Ws."Object Type"::Codeunit, Codeunit::"NS Codeunit", Name);
    end;

    local procedure Pg(ObjId: Integer; Name: Text)
    var
        Ws: Record "Tenant Web Service";
    begin
        Publish(Ws."Object Type"::Page, ObjId, Name);
    end;

    local procedure Qy(ObjId: Integer; Name: Text)
    var
        Ws: Record "Tenant Web Service";
    begin
        Publish(Ws."Object Type"::Query, ObjId, Name);
    end;

    local procedure Ends(Actual: Text; Suffix: Text)
    begin
        if Suffix = '' then begin
            if Actual <> '' then
                Error('expected the empty text, got %1', Actual);
        end else
            if not Actual.EndsWith(Suffix) then
                Error('expected ...%1, got %2', Suffix, Actual);
    end;

    local procedure Forms(ObjId: Integer; Name: Text)
    begin
        Clean();
        Pg(ObjId, Name);
        Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, ObjId), '/Page/' + Name);
        Ends(GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, ObjId), '/' + Name);
        Ends(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, ObjId), '/' + Name);
        Ends(GetUrl(ClientType::Api, CompanyName(), ObjectType::Page, ObjId), '');
    end;

    local procedure CompanyPart(): Text
    var
        Company: Record Company;
    begin
        Company.Get(CompanyName());
        exit('/companies(' + LowerCase(DelChr(Format(Company.SystemId), '=', '{}')) + ')/');
    end;

    local procedure ApiPage(ObjId: Integer; Route: Text; EntitySet: Text)
    begin
        Clean();
        Pg(ObjId, 'nsApi');
        Ends(GetUrl(ClientType::Api, CompanyName(), ObjectType::Page, ObjId), Route + CompanyPart() + EntitySet);
    end;

    local procedure Record7(Name: Text; Suffix: Text)
    var
        R: Record "NS Row";
    begin
        Clean();
        Pg(Page::"NS List", Name);
        R.Id := 7;
        R.Insert();
        Ends(GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, Page::"NS List", R), Suffix);
    end;

    local procedure First(A: Text; B: Text; Winner: Text)
    begin
        Clean();
        Cu(A);
        Cu(B);
        Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, Codeunit::"NS Codeunit"), '/Codeunit/' + Winner);
    end;

    [Test]
    procedure PageCardPart()
    begin
        Forms(Page::"NS CardPart", 'NSCardPart');
    end;

    [Test]
    procedure PageListPart()
    begin
        Forms(Page::"NS ListPart", 'NSListPart');
    end;

    [Test]
    procedure PageRoleCenter()
    begin
        Forms(Page::"NS Role", 'NSRoleCenter');
    end;

    [Test]
    procedure PageNoSourceDialog()
    begin
        Forms(Page::"NS NoSource", 'NSNoSourceDialog');
    end;

    [Test]
    procedure PageTemporarySource()
    begin
        Forms(Page::"NS Temp", 'NSTemporarySource');
    end;

    [Test]
    procedure PageDocument()
    begin
        Forms(Page::"NS Document", 'NSDocument');
    end;

    [Test]
    procedure ApiPageSoapByService()
    begin
        Clean();
        Pg(Page::"NS Api", 'nsApi');
        Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, Page::"NS Api"), '/Page/nsApi');
    end;

    [Test]
    procedure ApiPageApi()
    begin
        ApiPage(Page::"NS Api", '/api/NsPub/nsGrp/v2.0', 'NsRows');
    end;

    [Test]
    procedure ApiPageHighestVersion()
    begin
        ApiPage(Page::"NS Api Versions", '/api/NsPub/nsGrp/v10.0', 'nsVers');
    end;

    [Test]
    procedure ApiPageNoPublisher()
    begin
        ApiPage(Page::"NS Api Plain", '/api/v1.0', 'nsPlains');
    end;

    [Test]
    procedure ApiPageNoVersion()
    begin
        ApiPage(Page::"NS Api NoVersion", '/api/NsPub/nsGrp/beta', 'nsNovers');
    end;

    [Test]
    procedure ApiQueryApi()
    begin
        Clean();
        Qy(Query::"NS Api Query", 'nsQuery');
        Ends(GetUrl(ClientType::Api, CompanyName(), ObjectType::Query, Query::"NS Api Query"), '/api/NsPub/nsGrp/v1.0' + CompanyPart() + 'nsQs');
    end;

    [Test]
    procedure ApiPageFiveVersions()
    begin
        ApiPage(Page::"NS Api Five", '/api/NsPub/nsGrp/v3.0', 'nsFives');
    end;

    [Test]
    procedure ApiQueryFiveVersions()
    begin
        Clean();
        Qy(Query::"NS Api Five Query", 'nsFiveQuery');
        Ends(GetUrl(ClientType::Api, CompanyName(), ObjectType::Query, Query::"NS Api Five Query"), '/api/NsPub/nsGrp/v3.0' + CompanyPart() + 'nsFiveQs');
    end;

    [Test]
    procedure ApiPageMinorsOfOneMajor()
    begin
        ApiPage(Page::"NS Api Minors", '/api/NsPub/nsGrp/v1.5', 'nsMinors');
    end;

    [Test]
    procedure ApiPageMinorsComparedAsNumbers()
    begin
        ApiPage(Page::"NS Api Minor Ten", '/api/NsPub/nsGrp/v1.10', 'nsMinorTens');
    end;

    [Test]
    procedure ApiPageTwoMajors()
    begin
        ApiPage(Page::"NS Api Two Majors", '/api/NsPub/nsGrp/v2.0', 'nsTwos');
    end;

    [Test]
    procedure ApiQueryTwoMajors()
    begin
        Clean();
        Qy(Query::"NS Api Two Query", 'nsTwoQuery');
        Ends(GetUrl(ClientType::Api, CompanyName(), ObjectType::Query, Query::"NS Api Two Query"), '/api/NsPub/nsGrp/v2.0' + CompanyPart() + 'nsTwoQs');
    end;

    [Test]
    procedure NormalQueryApi()
    begin
        Clean();
        Qy(Query::"NS Query", 'nsQuery');
        Ends(GetUrl(ClientType::Api, CompanyName(), ObjectType::Query, Query::"NS Query"), '');
    end;

    [Test]
    procedure RecordPunctuationName()
    begin
        Record7('NG a_b-c.d &e', '/NG_a_b_c_d__x0026_e(7)');
    end;

    [Test]
    procedure RecordDigitName()
    begin
        Record7('NGPage2', '/NGPage2(7)');
    end;

    [Test]
    procedure RecordLetterName()
    begin
        Record7('NGPage', '/NGPage(7)');
    end;

    [Test]
    procedure HyphenBesideLetters()
    begin
        First('NG-z', 'NGa', 'NGa');
    end;

    [Test]
    procedure UnderscoreBesideLetters()
    begin
        First('NGa', 'NG_a', 'NG_a');
    end;

    [Test]
    procedure ApostropheBesideLetters()
    begin
        First('NG''a', 'NGa', 'NGa');
    end;
}
