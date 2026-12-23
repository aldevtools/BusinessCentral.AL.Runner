codeunit 78620 "NG Ws Codeunit"
{
    procedure Ping(): Text
    begin
        exit('ok');
    end;
}

table 78621 "NG Ws Row"
{
    fields { field(1; Id; Integer) { } field(2; Tag; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

page 78622 "NG Ws List"
{
    PageType = List;
    SourceTable = "NG Ws Row";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }
}

page 78623 "NG Ws Card"
{
    PageType = Card;
    SourceTable = "NG Ws Row";
    layout { area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } } }
}

query 78624 "NG Ws Query"
{
    elements { dataitem(Row; "NG Ws Row") { column(Id; Id) { } } }
}

table 78625 "NG Ws Code Row"
{
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

page 78626 "NG Ws Code List"
{
    PageType = List;
    SourceTable = "NG Ws Code Row";
    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { ApplicationArea = All; } } } }
}

codeunit 78627 "NG Ws Url Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Publish(ObjType: Option; ObjId: Integer; Name: Text; IsPublished: Boolean)
    var
        Ws: Record "Tenant Web Service";
    begin
        Ws.Init();
        Ws."Object Type" := ObjType;
        Ws."Object ID" := ObjId;
        Ws."Service Name" := CopyStr(Name, 1, MaxStrLen(Ws."Service Name"));
        Ws.Published := IsPublished;
        Ws.Insert();
    end;

    local procedure Clean()
    var
        Ws: Record "Tenant Web Service";
        R: Record "NG Ws Row";
        C: Record "NG Ws Code Row";
    begin
        Ws.DeleteAll();
        R.DeleteAll();
        C.DeleteAll();
    end;

    local procedure Cu(Name: Text)
    var
        Ws: Record "Tenant Web Service";
    begin
        Publish(Ws."Object Type"::Codeunit, Codeunit::"NG Ws Codeunit", Name, true);
    end;

    local procedure Pg(ObjId: Integer; Name: Text)
    var
        Ws: Record "Tenant Web Service";
    begin
        Publish(Ws."Object Type"::Page, ObjId, Name, true);
    end;

    local procedure Ends(Actual: Text; Suffix: Text)
    begin
        if Suffix = '' then begin
            if Actual <> '' then
                Error('expected the empty text, got %1', Actual);
        end else
            if not Actual.EndsWith(Suffix.Replace('<co>', CompanyName().Replace(' ', '%20'))) then
                Error('expected ...%1, got %2', Suffix, Actual);
    end;

    [Test]
    procedure FreshTenantQueryOData()
    begin
        Ends(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Query, 100), '/TopCustomerOverview');
    end;

    [Test]
    procedure CodeunitSoapOwn()
    begin
        Clean();
        Cu('NGSvc'); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Ws Codeunit"), '/WS/<co>/Codeunit/NGSvc');
    end;

    [Test]
    procedure CodeunitSoapUnknownCompany()
    begin
        Clean();
        Cu('NGSvc'); Ends(GetUrl(ClientType::SOAP, 'No Such Co', ObjectType::Codeunit, Codeunit::"NG Ws Codeunit"), '/WS/No%20Such%20Co/Codeunit/NGSvc');
    end;

    [Test]
    procedure NameWithDigit()
    begin
        Clean();
        Cu('NGSvc2'); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Ws Codeunit"), '/Codeunit/NGSvc2');
    end;

    [Test]
    procedure NameWithSpecialCharacters()
    begin
        Clean();
        Cu('NG a_b-c.d &e'); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Ws Codeunit"), '/Codeunit/NG_a_b_c_d__x0026_e');
    end;

    [Test]
    procedure PageODataV4Own()
    begin
        Clean();
        Pg(Page::"NG Ws List", 'NGPage'); Ends(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, Page::"NG Ws List"), '/ODataV4/Company(''<co>'')/NGPage');
    end;

    [Test]
    procedure CardPageODataV4()
    begin
        Clean();
        Pg(Page::"NG Ws Card", 'NGCard'); Ends(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, Page::"NG Ws Card"), '/NGCard');
    end;

    [Test]
    procedure OneUnpublishedOnePublishedCodeunit()
    var
        Ws: Record "Tenant Web Service";
    begin
        Clean();
        Publish(Ws."Object Type"::Codeunit, Codeunit::"NG Ws Codeunit", 'NGOff', false); Cu('NGOn'); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Ws Codeunit"), '/Codeunit/NGOn');
    end;

    [Test]
    procedure UnpublishedCodeunit()
    var
        Ws: Record "Tenant Web Service";
    begin
        Clean();
        Publish(Ws."Object Type"::Codeunit, Codeunit::"NG Ws Codeunit", 'NGOff', false); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Ws Codeunit"), ''); Ends(GetUrl(ClientType::Api, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Ws Codeunit"), '');
    end;

    [Test]
    procedure PageRecordOData()
    var
        R: Record "NG Ws Row";
    begin
        Clean();
        Pg(Page::"NG Ws List", 'NGPage'); R.Id := 7; R.Insert(); R.Get(7); Ends(GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, Page::"NG Ws List", R), '/NGPage(7)');
    end;

    [Test]
    procedure TwoPublishedServices()
    begin
        Clean();
        Cu('NGZulu'); Cu('NGAlpha'); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Ws Codeunit"), '/Codeunit/NGAlpha');
    end;

    [Test]
    procedure ThreePublishedServices()
    begin
        Clean();
        Cu('NGMike'); Cu('NGZulu'); Cu('NGAlpha'); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Ws Codeunit"), '/Codeunit/NGAlpha');
    end;

    [Test]
    procedure ServicesDifferingInCase()
    begin
        Clean();
        Cu('NGZeta'); Cu('NGbeta'); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Ws Codeunit"), '/Codeunit/NGbeta');
    end;

    [Test]
    procedure ServicesWithNumbers()
    begin
        Clean();
        Cu('NGSvc2'); Cu('NGSvc10'); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Ws Codeunit"), '/Codeunit/NGSvc10');
    end;

    [Test]
    procedure PublishedLater()
    var
        Ws: Record "Tenant Web Service";
    begin
        Clean();
        Publish(Ws."Object Type"::Codeunit, Codeunit::"NG Ws Codeunit", 'NGZulu', false); Cu('NGAlpha'); Ws.Get(Ws."Object Type"::Codeunit, 'NGZulu'); Ws.Published := true; Ws.Modify(); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Ws Codeunit"), '/Codeunit/NGAlpha');
    end;

    [Test]
    procedure TwoPublishedPages()
    begin
        Clean();
        Pg(Page::"NG Ws List", 'NGZulu'); Pg(Page::"NG Ws List", 'NGAlpha'); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, Page::"NG Ws List"), '/Page/NGAlpha'); Ends(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, Page::"NG Ws List"), '/NGAlpha');
    end;

    [Test]
    procedure OneUnpublishedOnePublishedPage()
    var
        Ws: Record "Tenant Web Service";
    begin
        Clean();
        Publish(Ws."Object Type"::Page, Page::"NG Ws List", 'NGAlpha', false); Pg(Page::"NG Ws List", 'NGZulu'); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, Page::"NG Ws List"), '/Page/NGZulu');
    end;

    [Test]
    procedure TwoPublishedPagesRecord()
    var
        R: Record "NG Ws Row";
    begin
        Clean();
        Pg(Page::"NG Ws List", 'NGZulu'); Pg(Page::"NG Ws List", 'NGAlpha'); R.Id := 7; R.Insert(); Ends(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, Page::"NG Ws List", R), '/NGAlpha(7)');
    end;

    [Test]
    procedure NameWithDigitAfterBlank()
    begin
        Clean();
        Cu('NG 2a'); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Ws Codeunit"), '/Codeunit/NG_2a');
    end;

    [Test]
    procedure FreshTenantPage42Soap()
    begin
        Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, 42), '/WS/<co>/Page/SalesOrder');
    end;
}

// The calls the runner reports as not run, apart from the served ones: a test after a refused one is flagged for that.
codeunit 78628 "NG Ws Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Publish(ObjType: Option; ObjId: Integer; Name: Text; IsPublished: Boolean)
    var
        Ws: Record "Tenant Web Service";
    begin
        Ws.Init();
        Ws."Object Type" := ObjType;
        Ws."Object ID" := ObjId;
        Ws."Service Name" := CopyStr(Name, 1, MaxStrLen(Ws."Service Name"));
        Ws.Published := IsPublished;
        Ws.Insert();
    end;

    local procedure Clean()
    var
        Ws: Record "Tenant Web Service";
        R: Record "NG Ws Row";
        C: Record "NG Ws Code Row";
    begin
        Ws.DeleteAll();
        R.DeleteAll();
        C.DeleteAll();
    end;

    local procedure Cu(Name: Text)
    var
        Ws: Record "Tenant Web Service";
    begin
        Publish(Ws."Object Type"::Codeunit, Codeunit::"NG Ws Codeunit", Name, true);
    end;

    local procedure Pg(ObjId: Integer; Name: Text)
    var
        Ws: Record "Tenant Web Service";
    begin
        Publish(Ws."Object Type"::Page, ObjId, Name, true);
    end;

    local procedure Ends(Actual: Text; Suffix: Text)
    begin
        if Suffix = '' then begin
            if Actual <> '' then
                Error('expected the empty text, got %1', Actual);
        end else
            if not Actual.EndsWith(Suffix.Replace('<co>', CompanyName().Replace(' ', '%20'))) then
                Error('expected ...%1, got %2', Suffix, Actual);
    end;

    [Test]
    procedure TwoUnpublishedPages()
    var
        Ws: Record "Tenant Web Service";
    begin
        Clean();
        Publish(Ws."Object Type"::Page, Page::"NG Ws List", 'NGAlpha', false); Publish(Ws."Object Type"::Page, Page::"NG Ws List", 'NGZulu', false); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, Page::"NG Ws List"), '');
    end;

    [Test]
    procedure TwoPublishedQueries()
    var
        Ws: Record "Tenant Web Service";
    begin
        Clean();
        Publish(Ws."Object Type"::Query, Query::"NG Ws Query", 'NGZulu', true); Publish(Ws."Object Type"::Query, Query::"NG Ws Query", 'NGAlpha', true); Ends(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Query, Query::"NG Ws Query"), '/NGAlpha');
    end;

    [Test]
    procedure UnpublishedPage()
    var
        Ws: Record "Tenant Web Service";
    begin
        Clean();
        Publish(Ws."Object Type"::Page, Page::"NG Ws List", 'NGPage', false); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, Page::"NG Ws List"), '');
    end;

    [Test]
    procedure ODataEmptyCompany()
    begin
        Clean();
        Pg(Page::"NG Ws List", 'NGPage'); Ends(GetUrl(ClientType::OData, '', ObjectType::Page, Page::"NG Ws List"), '/ODataV4/NGPage');
    end;

    [Test]
    procedure ApiEmptyCompany()
    begin
        Clean();
        Cu('NGSvc'); Ends(GetUrl(ClientType::Api, '', ObjectType::Codeunit, Codeunit::"NG Ws Codeunit"), '');
    end;

    [Test]
    procedure ODataV4UnknownCompany()
    begin
        Clean();
        Pg(Page::"NG Ws List", 'NGPage'); Ends(GetUrl(ClientType::ODataV4, 'No Such Co', ObjectType::Page, Page::"NG Ws List"), '/NGPage');
    end;

    [Test]
    procedure NameStartingWithDigit()
    begin
        Clean();
        Cu('1NGSvc'); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Ws Codeunit"), '1NGSvc');
    end;

    [Test]
    procedure NameWithOtherCharacter()
    begin
        Clean();
        Cu('NG(x)'); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Ws Codeunit"), 'x');
    end;

    [Test]
    procedure RowWithExcludeColumn()
    var
        Ws: Record "Tenant Web Service";
    begin
        Clean();
        Ws.Init(); Ws."Object Type" := Ws."Object Type"::Page; Ws."Object ID" := Page::"NG Ws List"; Ws."Service Name" := 'NGPage'; Ws.Published := true; Ws.ExcludeFieldsOutsideRepeater := true; Ws.Insert(); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, Page::"NG Ws List"), '/NGPage');
    end;

    [Test]
    procedure MissingObject()
    var
        Ws: Record "Tenant Web Service";
    begin
        Clean();
        Publish(Ws."Object Type"::Codeunit, 1999999999, 'NGGone', true); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, 1999999999), '/NGGone');
    end;

    [Test]
    procedure PageRecordFiltered()
    var
        R: Record "NG Ws Row";
    begin
        Clean();
        Pg(Page::"NG Ws List", 'NGPage'); R.Id := 7; R.Insert(); R.Get(7); R.SetRange(Tag, 0); Ends(GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, Page::"NG Ws List", R), '/NGPage(7)');
    end;

    [Test]
    procedure PageRecordZeroKey()
    var
        R: Record "NG Ws Row";
    begin
        Clean();
        Pg(Page::"NG Ws List", 'NGPage'); Ends(GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, Page::"NG Ws List", R), '/NGPage(0)');
    end;

    [Test]
    procedure PageRecordTemporary()
    var
        T: Record "NG Ws Row" temporary;
    begin
        Clean();
        Pg(Page::"NG Ws List", 'NGPage'); T.Id := 7; T.Insert(); Ends(GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, Page::"NG Ws List", T), '/NGPage(7)');
    end;

    [Test]
    procedure PageRecordSoapSixArguments()
    var
        R: Record "NG Ws Row";
    begin
        Clean();
        Pg(Page::"NG Ws List", 'NGPage'); R.Id := 7; R.Insert(); R.Get(7); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, Page::"NG Ws List", R, false), '');
    end;

    [Test]
    procedure PageRecordCodeKey()
    var
        R: Record "NG Ws Code Row";
    begin
        Clean();
        Pg(Page::"NG Ws Code List", 'NGCode'); R.Code := 'A'; R.Insert(); Ends(GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, Page::"NG Ws Code List", R), '/NGCode(''A'')');
    end;

    [Test]
    procedure CardPageRecord()
    var
        R: Record "NG Ws Row";
    begin
        Clean();
        Pg(Page::"NG Ws Card", 'NGCard'); R.Id := 7; R.Insert(); R.Get(7); Ends(GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, Page::"NG Ws Card", R), '/NGCard(7)');
    end;

    [Test]
    procedure CodeunitRecord()
    var
        R: Record "NG Ws Row";
    begin
        Clean();
        Cu('NGSvc'); R.Id := 7; R.Insert(); R.Get(7); Ends(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, Codeunit::"NG Ws Codeunit", R), '');
    end;

    [Test]
    procedure FreshTenantPage42EmptyCompany()
    begin
        Ends(GetUrl(ClientType::SOAP, '', ObjectType::Page, 42), '/WS/Page/SalesOrder');
    end;
}
