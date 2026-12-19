
table 50111 "NG Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// A RecordRef that is not open gives the empty text for every client type, with the last error RecordNotOpened (corpus commit d65e697d0 of the
// probe branch of corpus PR 2365, tests/al-language/metadata/platform-tables/GetUrlMissingIdsAndStates.al, codeunit GUM Closed RecordRef, BC 27.5,
// 28.5 and 29.0; also page 42, published as a web service, and page 43 (corpus branch p1219-geturl-public, rule R6, cells of codeunit 200184 in
// tests/al-language-geturl-service-objects); the Web form with Page 21 and 5 arguments: corpus:"LT P109 GetUrl"/P109_GetUrl_Overload3_ClosedRecordRef).
codeunit 50112 "NG Closed Tests"
{
    Subtype = Test;

    local procedure Closed(Url: Text)
    begin
        if (Url <> '') or (GetLastErrorCode() <> 'RecordNotOpened') then
            Error('url=%1 code=%2', Url, GetLastErrorCode());
    end;

    [Test]
    procedure Closed_Default_FiveArguments()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, RR));
    end;

    [Test]
    procedure Closed_Windows_FiveArguments()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Windows, 'My Company', ObjectType::Page, 21, RR));
    end;

    [Test]
    procedure Closed_Web_FiveArguments()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RR));
    end;

    [Test]
    procedure Closed_Current_FiveArguments()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Current, 'My Company', ObjectType::Page, 21, RR));
    end;

    [Test]
    procedure Closed_SOAP_FiveArguments()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::SOAP, 'My Company', ObjectType::Page, 21, RR));
    end;

    [Test]
    procedure Closed_OData_FiveArguments()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::OData, 'My Company', ObjectType::Page, 21, RR));
    end;

    [Test]
    procedure Closed_ODataV4_FiveArguments()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::ODataV4, 'My Company', ObjectType::Page, 21, RR));
    end;

    [Test]
    procedure Closed_Api_FiveArguments()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Api, 'My Company', ObjectType::Page, 21, RR));
    end;

    [Test]
    procedure Closed_Tablet_FiveArguments()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Tablet, 'My Company', ObjectType::Page, 21, RR));
    end;

    [Test]
    procedure Closed_Phone_FiveArguments()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Phone, 'My Company', ObjectType::Page, 21, RR));
    end;

    [Test]
    procedure Closed_Desktop_FiveArguments()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Desktop, 'My Company', ObjectType::Page, 21, RR));
    end;

    [Test]
    procedure Closed_Web_UseFiltersFalse()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RR, false));
    end;

    [Test]
    procedure Closed_Web_UseFiltersTrue()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RR, true));
    end;

    [Test]
    procedure Closed_Default_UseFiltersTrue()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, RR, true));
    end;

    [Test]
    procedure Closed_Web_Report()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Web, 'My Company', ObjectType::Report, 6, RR));
    end;

    [Test]
    procedure Closed_Web_Table()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Web, 'My Company', ObjectType::Table, 18, RR));
    end;

    [Test]
    procedure NeverOpened_Web_FiveArguments()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        Closed(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RR));
    end;

    [Test]
    procedure Closed_Web_PublishedPage42()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 42, RR));
    end;

    [Test]
    procedure Closed_SOAP_PublishedPage42()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::SOAP, 'My Company', ObjectType::Page, 42, RR));
    end;

    [Test]
    procedure Closed_OData_PublishedPage42()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::OData, 'My Company', ObjectType::Page, 42, RR));
    end;

    [Test]
    procedure Closed_ODataV4_PublishedPage42()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::ODataV4, 'My Company', ObjectType::Page, 42, RR));
    end;

    [Test]
    procedure Closed_Api_PublishedPage42()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Api, 'My Company', ObjectType::Page, 42, RR));
    end;

    [Test]
    procedure Closed_Web_UnpublishedPage43()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 43, RR));
    end;

    [Test]
    procedure Closed_SOAP_UnpublishedPage43()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::SOAP, 'My Company', ObjectType::Page, 43, RR));
    end;

    [Test]
    procedure Closed_OData_UnpublishedPage43()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::OData, 'My Company', ObjectType::Page, 43, RR));
    end;

    [Test]
    procedure Closed_ODataV4_UnpublishedPage43()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::ODataV4, 'My Company', ObjectType::Page, 43, RR));
    end;

    [Test]
    procedure Closed_Api_UnpublishedPage43()
    var
        RR: RecordRef;
    begin
        ClearLastError();
        RR.Open(Database::"NG Row");
        RR.Close();
        Closed(GetUrl(ClientType::Api, 'My Company', ObjectType::Page, 43, RR));
    end;
}
