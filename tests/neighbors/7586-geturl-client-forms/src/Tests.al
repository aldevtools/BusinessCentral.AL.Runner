codeunit 50201 "N7586 Tests"
{
    Subtype = Test;

    local procedure Prepared(var Row: Record "N7586 Row")
    begin
        Clear(Row);
        Row.Id := 'A1';
        Row.SetRange(Tag, 'x');
    end;


    // Served by the assumption (the probe's cells); the object is the app's own.
    [Test]
    procedure Default_Codeunit_Own() var U: Text; begin U := GetUrl(ClientType::Default, '', ObjectType::Codeunit, 50200); if U = '' then Error('empty'); end;
    [Test]
    procedure Default_Query_Own() var U: Text; begin U := GetUrl(ClientType::Default, '', ObjectType::Query, 50200); if StrPos(U, 'runquery?query=50200') = 0 then Error(U); end;
    [Test]
    procedure Phone_Codeunit_Empty() var U: Text; begin U := GetUrl(ClientType::Phone, '', ObjectType::Codeunit, 50200); if U <> '' then Error(U); end;
    [Test]
    procedure Tablet_Table_Own() var U: Text; begin U := GetUrl(ClientType::Tablet, '', ObjectType::Table, 50200); if StrPos(U, 'table=50200') = 0 then Error(U); end;
    [Test]
    procedure Default_PageRecord_NoUseFilters() var Row: Record "N7586 Row"; U: Text; begin Prepared(Row); U := GetUrl(ClientType::Default, '', ObjectType::Page, 50200, Row); if StrPos(U, 'bookmark=') = 0 then Error(U); end;
    [Test]
    procedure Desktop_PageRecord_FilterTrue() var Row: Record "N7586 Row"; U: Text; begin Prepared(Row); U := GetUrl(ClientType::Desktop, '', ObjectType::Page, 50200, Row, true); if StrPos(U, 'filter=') = 0 then Error(U); end;
    [Test]
    procedure SOAP_Company_Punctuation() var U: Text; begin U := GetUrl(ClientType::SOAP, 'A,B'); if StrPos(U, 'A%2CB') = 0 then Error(U); end;
    [Test]
    procedure OData_Company_Apostrophe() var U: Text; begin U := GetUrl(ClientType::OData, 'It''s'); if StrPos(U, 'It%27%27s') = 0 then Error(U); end;
    [Test]
    procedure Api_Company_Missing_Punctuation() var U: Text; begin U := GetUrl(ClientType::Api, 'A,B'); if U <> '' then Error(U); end;
    [Test]
    procedure SOAP_CodeunitRecord_Empty() var Row: Record "N7586 Row"; U: Text; begin Prepared(Row); U := GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, 50200, Row); if U <> '' then Error(U); end;
    [Test]
    procedure Api_Table_Empty() var U: Text; begin U := GetUrl(ClientType::Api, CompanyName(), ObjectType::Table, 50200); if U <> '' then Error(U); end;

    [Test]
    procedure Api_Company_PlainMissing() var U: Text; begin U := GetUrl(ClientType::Api, 'Nobody'); if U <> '' then Error(U); end;
    [Test]
    procedure Api_Company_MissingLettersDigits() var U: Text; begin U := GetUrl(ClientType::Api, 'Xyz123'); if U <> '' then Error(U); end;
    [Test]
    procedure Api_Company_MissingSpaces() var U: Text; begin U := GetUrl(ClientType::Api, 'No Such Co'); if U <> '' then Error(U); end;
    [Test]
    procedure Api_Company_BlankOnly() var U: Text; begin U := GetUrl(ClientType::Api, ' '); if U <> '' then Error(U); end;
    [Test]
    procedure Api_Company_OtherCaseOfMyCompany() var U: Text; begin U := GetUrl(ClientType::Api, 'MY COMPANY'); if U <> '' then Error(U); end;
    [Test]
    procedure Default_QueryCustomerRecord_Empty() var Cust: Record "N7586 Customer"; U: Text; begin Cust."No." := 'A1'; Cust.SetRange(Name, 'x'); U := GetUrl(ClientType::Default, '', ObjectType::Query, 50201, Cust); if U <> '' then Error(U); end;
    [Test]
    procedure Phone_ReportCustomerRecord_Empty() var Cust: Record "N7586 Customer"; U: Text; begin Cust."No." := 'A1'; Cust.SetRange(Name, 'x'); U := GetUrl(ClientType::Phone, '', ObjectType::Report, 50200, Cust); if U <> '' then Error(U); end;
    [Test]
    procedure SOAP_Query_Own() var U: Text; begin U := GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Query, 50200); if U <> '' then Error(U); end;
    [Test]
    procedure Api_Codeunit_Own() var U: Text; begin U := GetUrl(ClientType::Api, CompanyName(), ObjectType::Codeunit, 50200); if U <> '' then Error(U); end;
    [Test]
    procedure Default_Table_MissingId() var U: Text; begin U := GetUrl(ClientType::Default, '', ObjectType::Table, 59999); if StrPos(U, 'table=59999') = 0 then Error(U); end;
    [Test]
    procedure Desktop_Codeunit_MissingId() var U: Text; begin U := GetUrl(ClientType::Desktop, '', ObjectType::Codeunit, 59999); if U <> '' then Error(U); end;

    // Neighbors the probe did not measure: main's answer stays (these differ from main in nothing).
    [Test]
    procedure Api_Company_Own_StaysRefused() var U: Text; begin U := GetUrl(ClientType::Api, CompanyName()); end;
    [Test]
    procedure Api_Company_MyCompany_StaysRefused() var U: Text; begin U := GetUrl(ClientType::Api, 'My Company'); end;

    [Test]
    procedure Default_PageRecordRef_NoUseFilters() var Row: Record "N7586 Row"; R: RecordRef; U: Text; begin Prepared(Row); R.GetTable(Row); U := GetUrl(ClientType::Default, '', ObjectType::Page, 50200, R); end;
    [Test]
    procedure Default_CodeunitRecordRef() var Row: Record "N7586 Row"; R: RecordRef; U: Text; begin Prepared(Row); R.GetTable(Row); U := GetUrl(ClientType::Default, '', ObjectType::Codeunit, 50200, R, false); end;
    [Test]
    procedure Default_Codeunit_IdZero() var U: Text; begin U := GetUrl(ClientType::Default, '', ObjectType::Codeunit, 0); end;
    [Test]
    procedure Phone_Query_Layout() var Row: Record "N7586 Row"; U: Text; begin Prepared(Row); U := GetUrl(ClientType::Phone, '', ObjectType::Page, 50200, Row, false, 'L'); end;
    [Test]
    procedure Default_XmlPort() var U: Text; begin U := GetUrl(ClientType::Default, '', ObjectType::XmlPort, 50200); end;
    [Test]
    procedure Phone_PageRecord_Temporary() var Row: Record "N7586 Row" temporary; U: Text; begin Row.Id := 'A'; U := GetUrl(ClientType::Phone, '', ObjectType::Query, 50200, Row); end;
    [Test]
    procedure SOAP_Company_Hash() var U: Text; begin U := GetUrl(ClientType::SOAP, 'A#B'); end;
    [Test]
    procedure SOAP_Table_OtherCompany() var U: Text; begin U := GetUrl(ClientType::SOAP, 'Elsewhere', ObjectType::Table, 50200); end;
    [Test]
    procedure SOAP_TableRecordRef() var Row: Record "N7586 Row"; R: RecordRef; U: Text; begin Prepared(Row); R.GetTable(Row); U := GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Table, 50200, R); end;
    [Test]
    procedure Web_Query_Record_Unchanged() var Row: Record "N7586 Row"; U: Text; begin Prepared(Row); U := GetUrl(ClientType::Web, '', ObjectType::Query, 50200, Row); end;

    local procedure IntRow(var R: Record "N7586 Int Row")
    begin
        Clear(R);
        R."Entry No." := 5;
        R.SetRange(Tag, 'x');
    end;

    local procedure ExpectEmpty(U: Text)
    begin
        if U <> '' then
            Error('expected the empty text but was %1', U);
    end;

    local procedure ExpectPart(U: Text; Part: Text)
    begin
        if StrPos(U, Part) = 0 then
            Error('expected %1 in %2', Part, U);
    end;

    // The probe's record cells (corpus PR 2540, "GU7586 Record Cells"): a Record of any stored table, the object is not read.
    // Default: a codeunit, query, table and report with a Record of a table that is not Customer, UseFilters absent, false and true: the empty text, whatever the table of the object.
    [Test]
    procedure Default_OtherTableRecord_NonPageObjects()
    var
        Int: Record "N7586 Int Row";
        Row: Record "N7586 Row";
    begin
        IntRow(Int);
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::Default, '', ObjectType::Codeunit, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Default, '', ObjectType::Codeunit, 50200, Int, false));
        ExpectEmpty(GetUrl(ClientType::Default, '', ObjectType::Codeunit, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::Default, '', ObjectType::Query, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Default, '', ObjectType::Query, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::Default, '', ObjectType::Query, 50200, Row, true));
        ExpectEmpty(GetUrl(ClientType::Default, '', ObjectType::Table, 50204, Int));
        ExpectEmpty(GetUrl(ClientType::Default, '', ObjectType::Table, 50204, Int, false));
        ExpectEmpty(GetUrl(ClientType::Default, '', ObjectType::Table, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::Default, '', ObjectType::Report, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Default, '', ObjectType::Report, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::Default, '', ObjectType::Report, 50200, Row, true));
    end;
    // Default: a page with a Record of another table than the page's source table (50200 is over N7586 Row), a page with a temporary source table (50201), a worksheet (50203), UseFilters absent, false and true.
    [Test]
    procedure Default_OtherTableRecord_Pages()
    var
        Int: Record "N7586 Int Row";
    begin
        IntRow(Int);
        ExpectPart(GetUrl(ClientType::Default, '', ObjectType::Page, 50204, Int), 'bookmark=');
        ExpectPart(GetUrl(ClientType::Default, '', ObjectType::Page, 50204, Int, false), 'bookmark=');
        ExpectPart(GetUrl(ClientType::Default, '', ObjectType::Page, 50204, Int, true), 'filter=%27Tag%27');
        ExpectPart(GetUrl(ClientType::Default, '', ObjectType::Page, 50200, Int, true), 'page=50200&');
        ExpectPart(GetUrl(ClientType::Default, '', ObjectType::Page, 50201, Int, true), 'page=50201&');
        ExpectPart(GetUrl(ClientType::Default, '', ObjectType::Page, 50203, Int, true), 'page=50203&');
    end;
    // Windows: a codeunit, query, table and report with a Record of a table that is not Customer, UseFilters absent, false and true: the empty text, whatever the table of the object.
    [Test]
    procedure Windows_OtherTableRecord_NonPageObjects()
    var
        Int: Record "N7586 Int Row";
        Row: Record "N7586 Row";
    begin
        IntRow(Int);
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::Windows, '', ObjectType::Codeunit, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Windows, '', ObjectType::Codeunit, 50200, Int, false));
        ExpectEmpty(GetUrl(ClientType::Windows, '', ObjectType::Codeunit, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::Windows, '', ObjectType::Query, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Windows, '', ObjectType::Query, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::Windows, '', ObjectType::Query, 50200, Row, true));
        ExpectEmpty(GetUrl(ClientType::Windows, '', ObjectType::Table, 50204, Int));
        ExpectEmpty(GetUrl(ClientType::Windows, '', ObjectType::Table, 50204, Int, false));
        ExpectEmpty(GetUrl(ClientType::Windows, '', ObjectType::Table, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::Windows, '', ObjectType::Report, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Windows, '', ObjectType::Report, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::Windows, '', ObjectType::Report, 50200, Row, true));
    end;
    // Windows: a page with a Record of another table than the page's source table (50200 is over N7586 Row), a page with a temporary source table (50201), a worksheet (50203), UseFilters absent, false and true.
    [Test]
    procedure Windows_OtherTableRecord_Pages()
    var
        Int: Record "N7586 Int Row";
    begin
        IntRow(Int);
        ExpectPart(GetUrl(ClientType::Windows, '', ObjectType::Page, 50204, Int), 'bookmark=');
        ExpectPart(GetUrl(ClientType::Windows, '', ObjectType::Page, 50204, Int, false), 'bookmark=');
        ExpectPart(GetUrl(ClientType::Windows, '', ObjectType::Page, 50204, Int, true), 'filter=%27Tag%27');
        ExpectPart(GetUrl(ClientType::Windows, '', ObjectType::Page, 50200, Int, true), 'page=50200&');
        ExpectPart(GetUrl(ClientType::Windows, '', ObjectType::Page, 50201, Int, true), 'page=50201&');
        ExpectPart(GetUrl(ClientType::Windows, '', ObjectType::Page, 50203, Int, true), 'page=50203&');
    end;
    // Phone: a codeunit, query, table and report with a Record of a table that is not Customer, UseFilters absent, false and true: the empty text, whatever the table of the object.
    [Test]
    procedure Phone_OtherTableRecord_NonPageObjects()
    var
        Int: Record "N7586 Int Row";
        Row: Record "N7586 Row";
    begin
        IntRow(Int);
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::Phone, '', ObjectType::Codeunit, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Phone, '', ObjectType::Codeunit, 50200, Int, false));
        ExpectEmpty(GetUrl(ClientType::Phone, '', ObjectType::Codeunit, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::Phone, '', ObjectType::Query, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Phone, '', ObjectType::Query, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::Phone, '', ObjectType::Query, 50200, Row, true));
        ExpectEmpty(GetUrl(ClientType::Phone, '', ObjectType::Table, 50204, Int));
        ExpectEmpty(GetUrl(ClientType::Phone, '', ObjectType::Table, 50204, Int, false));
        ExpectEmpty(GetUrl(ClientType::Phone, '', ObjectType::Table, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::Phone, '', ObjectType::Report, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Phone, '', ObjectType::Report, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::Phone, '', ObjectType::Report, 50200, Row, true));
    end;
    // Phone: a page with a Record of another table than the page's source table (50200 is over N7586 Row), a page with a temporary source table (50201), a worksheet (50203), UseFilters absent, false and true.
    [Test]
    procedure Phone_OtherTableRecord_Pages()
    var
        Int: Record "N7586 Int Row";
    begin
        IntRow(Int);
        ExpectPart(GetUrl(ClientType::Phone, '', ObjectType::Page, 50204, Int), 'bookmark=');
        ExpectPart(GetUrl(ClientType::Phone, '', ObjectType::Page, 50204, Int, false), 'bookmark=');
        ExpectPart(GetUrl(ClientType::Phone, '', ObjectType::Page, 50204, Int, true), 'filter=%27Tag%27');
        ExpectPart(GetUrl(ClientType::Phone, '', ObjectType::Page, 50200, Int, true), 'page=50200&');
        ExpectPart(GetUrl(ClientType::Phone, '', ObjectType::Page, 50201, Int, true), 'page=50201&');
        ExpectPart(GetUrl(ClientType::Phone, '', ObjectType::Page, 50203, Int, true), 'page=50203&');
    end;
    // Tablet: a codeunit, query, table and report with a Record of a table that is not Customer, UseFilters absent, false and true: the empty text, whatever the table of the object.
    [Test]
    procedure Tablet_OtherTableRecord_NonPageObjects()
    var
        Int: Record "N7586 Int Row";
        Row: Record "N7586 Row";
    begin
        IntRow(Int);
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::Tablet, '', ObjectType::Codeunit, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Tablet, '', ObjectType::Codeunit, 50200, Int, false));
        ExpectEmpty(GetUrl(ClientType::Tablet, '', ObjectType::Codeunit, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::Tablet, '', ObjectType::Query, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Tablet, '', ObjectType::Query, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::Tablet, '', ObjectType::Query, 50200, Row, true));
        ExpectEmpty(GetUrl(ClientType::Tablet, '', ObjectType::Table, 50204, Int));
        ExpectEmpty(GetUrl(ClientType::Tablet, '', ObjectType::Table, 50204, Int, false));
        ExpectEmpty(GetUrl(ClientType::Tablet, '', ObjectType::Table, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::Tablet, '', ObjectType::Report, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Tablet, '', ObjectType::Report, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::Tablet, '', ObjectType::Report, 50200, Row, true));
    end;
    // Tablet: a page with a Record of another table than the page's source table (50200 is over N7586 Row), a page with a temporary source table (50201), a worksheet (50203), UseFilters absent, false and true.
    [Test]
    procedure Tablet_OtherTableRecord_Pages()
    var
        Int: Record "N7586 Int Row";
    begin
        IntRow(Int);
        ExpectPart(GetUrl(ClientType::Tablet, '', ObjectType::Page, 50204, Int), 'bookmark=');
        ExpectPart(GetUrl(ClientType::Tablet, '', ObjectType::Page, 50204, Int, false), 'bookmark=');
        ExpectPart(GetUrl(ClientType::Tablet, '', ObjectType::Page, 50204, Int, true), 'filter=%27Tag%27');
        ExpectPart(GetUrl(ClientType::Tablet, '', ObjectType::Page, 50200, Int, true), 'page=50200&');
        ExpectPart(GetUrl(ClientType::Tablet, '', ObjectType::Page, 50201, Int, true), 'page=50201&');
        ExpectPart(GetUrl(ClientType::Tablet, '', ObjectType::Page, 50203, Int, true), 'page=50203&');
    end;
    // Desktop: a codeunit, query, table and report with a Record of a table that is not Customer, UseFilters absent, false and true: the empty text, whatever the table of the object.
    [Test]
    procedure Desktop_OtherTableRecord_NonPageObjects()
    var
        Int: Record "N7586 Int Row";
        Row: Record "N7586 Row";
    begin
        IntRow(Int);
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::Desktop, '', ObjectType::Codeunit, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Desktop, '', ObjectType::Codeunit, 50200, Int, false));
        ExpectEmpty(GetUrl(ClientType::Desktop, '', ObjectType::Codeunit, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::Desktop, '', ObjectType::Query, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Desktop, '', ObjectType::Query, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::Desktop, '', ObjectType::Query, 50200, Row, true));
        ExpectEmpty(GetUrl(ClientType::Desktop, '', ObjectType::Table, 50204, Int));
        ExpectEmpty(GetUrl(ClientType::Desktop, '', ObjectType::Table, 50204, Int, false));
        ExpectEmpty(GetUrl(ClientType::Desktop, '', ObjectType::Table, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::Desktop, '', ObjectType::Report, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Desktop, '', ObjectType::Report, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::Desktop, '', ObjectType::Report, 50200, Row, true));
    end;
    // Desktop: a page with a Record of another table than the page's source table (50200 is over N7586 Row), a page with a temporary source table (50201), a worksheet (50203), UseFilters absent, false and true.
    [Test]
    procedure Desktop_OtherTableRecord_Pages()
    var
        Int: Record "N7586 Int Row";
    begin
        IntRow(Int);
        ExpectPart(GetUrl(ClientType::Desktop, '', ObjectType::Page, 50204, Int), 'bookmark=');
        ExpectPart(GetUrl(ClientType::Desktop, '', ObjectType::Page, 50204, Int, false), 'bookmark=');
        ExpectPart(GetUrl(ClientType::Desktop, '', ObjectType::Page, 50204, Int, true), 'filter=%27Tag%27');
        ExpectPart(GetUrl(ClientType::Desktop, '', ObjectType::Page, 50200, Int, true), 'page=50200&');
        ExpectPart(GetUrl(ClientType::Desktop, '', ObjectType::Page, 50201, Int, true), 'page=50201&');
        ExpectPart(GetUrl(ClientType::Desktop, '', ObjectType::Page, 50203, Int, true), 'page=50203&');
    end;
    // SOAP: a codeunit, query, table and report with a Record of a table that is not Customer, UseFilters absent, false and true: the empty text, whatever the table of the object.
    [Test]
    procedure SOAP_OtherTableRecord_NonPageObjects()
    var
        Int: Record "N7586 Int Row";
        Row: Record "N7586 Row";
    begin
        IntRow(Int);
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, 50200, Int, false));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Query, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Query, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Query, 50200, Row, true));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Table, 50204, Int));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Table, 50204, Int, false));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Table, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Report, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Report, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Report, 50200, Row, true));
    end;
    // SOAP: a page with a Record of another table than the page's source table (50200 is over N7586 Row), a page with a temporary source table (50201), a worksheet (50203), UseFilters absent, false and true.
    [Test]
    procedure SOAP_OtherTableRecord_Pages()
    var
        Int: Record "N7586 Int Row";
    begin
        IntRow(Int);
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, 50204, Int));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, 50204, Int, false));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, 50204, Int, true));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, 50201, Int, true));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, 50203, Int, true));
    end;
    // OData: a codeunit, query, table and report with a Record of a table that is not Customer, UseFilters absent, false and true: the empty text, whatever the table of the object.
    [Test]
    procedure OData_OtherTableRecord_NonPageObjects()
    var
        Int: Record "N7586 Int Row";
        Row: Record "N7586 Row";
    begin
        IntRow(Int);
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Codeunit, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Codeunit, 50200, Int, false));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Codeunit, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Query, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Query, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Query, 50200, Row, true));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Table, 50204, Int));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Table, 50204, Int, false));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Table, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Report, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Report, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Report, 50200, Row, true));
    end;
    // OData: a page with a Record of another table than the page's source table (50200 is over N7586 Row), a page with a temporary source table (50201), a worksheet (50203), UseFilters absent, false and true.
    [Test]
    procedure OData_OtherTableRecord_Pages()
    var
        Int: Record "N7586 Int Row";
    begin
        IntRow(Int);
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, 50204, Int));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, 50204, Int, false));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, 50204, Int, true));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, 50201, Int, true));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, 50203, Int, true));
    end;
    // ODataV4: a codeunit, query, table and report with a Record of a table that is not Customer, UseFilters absent, false and true: the empty text, whatever the table of the object.
    [Test]
    procedure ODataV4_OtherTableRecord_NonPageObjects()
    var
        Int: Record "N7586 Int Row";
        Row: Record "N7586 Row";
    begin
        IntRow(Int);
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Codeunit, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Codeunit, 50200, Int, false));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Codeunit, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Query, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Query, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Query, 50200, Row, true));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Table, 50204, Int));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Table, 50204, Int, false));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Table, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Report, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Report, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Report, 50200, Row, true));
    end;
    // ODataV4: a page with a Record of another table than the page's source table (50200 is over N7586 Row), a page with a temporary source table (50201), a worksheet (50203), UseFilters absent, false and true.
    [Test]
    procedure ODataV4_OtherTableRecord_Pages()
    var
        Int: Record "N7586 Int Row";
    begin
        IntRow(Int);
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, 50204, Int));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, 50204, Int, false));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, 50204, Int, true));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, 50201, Int, true));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, 50203, Int, true));
    end;
    // Api: a codeunit, query, table and report with a Record of a table that is not Customer, UseFilters absent, false and true: the empty text, whatever the table of the object.
    [Test]
    procedure Api_OtherTableRecord_NonPageObjects()
    var
        Int: Record "N7586 Int Row";
        Row: Record "N7586 Row";
    begin
        IntRow(Int);
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Codeunit, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Codeunit, 50200, Int, false));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Codeunit, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Query, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Query, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Query, 50200, Row, true));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Table, 50204, Int));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Table, 50204, Int, false));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Table, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Report, 50200, Int));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Report, 50200, Row, false));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Report, 50200, Row, true));
    end;
    // Api: a page with a Record of another table than the page's source table (50200 is over N7586 Row), a page with a temporary source table (50201), a worksheet (50203), UseFilters absent, false and true.
    [Test]
    procedure Api_OtherTableRecord_Pages()
    var
        Int: Record "N7586 Int Row";
    begin
        IntRow(Int);
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Page, 50204, Int));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Page, 50204, Int, false));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Page, 50204, Int, true));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Page, 50200, Int, true));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Page, 50201, Int, true));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Page, 50203, Int, true));
    end;
    // Default: an id no object has, with and without a Record.
    [Test]
    procedure Default_MissingId_WithRecord()
    var
        Row: Record "N7586 Row";
    begin
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::Default, '', ObjectType::Codeunit, 2147483647, Row));
        ExpectEmpty(GetUrl(ClientType::Default, '', ObjectType::Query, 2147483647, Row, false));
        ExpectEmpty(GetUrl(ClientType::Default, '', ObjectType::Table, 2147483647, Row, true));
        ExpectEmpty(GetUrl(ClientType::Default, '', ObjectType::Report, 2147483647, Row));
        ExpectPart(GetUrl(ClientType::Default, '', ObjectType::Page, 2147483647, Row, true), 'page=2147483647');
    end;
    // Windows: an id no object has, with and without a Record.
    [Test]
    procedure Windows_MissingId_WithRecord()
    var
        Row: Record "N7586 Row";
    begin
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::Windows, '', ObjectType::Codeunit, 2147483647, Row));
        ExpectEmpty(GetUrl(ClientType::Windows, '', ObjectType::Query, 2147483647, Row, false));
        ExpectEmpty(GetUrl(ClientType::Windows, '', ObjectType::Table, 2147483647, Row, true));
        ExpectEmpty(GetUrl(ClientType::Windows, '', ObjectType::Report, 2147483647, Row));
        ExpectPart(GetUrl(ClientType::Windows, '', ObjectType::Page, 2147483647, Row, true), 'page=2147483647');
    end;
    // Phone: an id no object has, with and without a Record.
    [Test]
    procedure Phone_MissingId_WithRecord()
    var
        Row: Record "N7586 Row";
    begin
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::Phone, '', ObjectType::Codeunit, 2147483647, Row));
        ExpectEmpty(GetUrl(ClientType::Phone, '', ObjectType::Query, 2147483647, Row, false));
        ExpectEmpty(GetUrl(ClientType::Phone, '', ObjectType::Table, 2147483647, Row, true));
        ExpectEmpty(GetUrl(ClientType::Phone, '', ObjectType::Report, 2147483647, Row));
        ExpectPart(GetUrl(ClientType::Phone, '', ObjectType::Page, 2147483647, Row, true), 'page=2147483647');
    end;
    // Tablet: an id no object has, with and without a Record.
    [Test]
    procedure Tablet_MissingId_WithRecord()
    var
        Row: Record "N7586 Row";
    begin
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::Tablet, '', ObjectType::Codeunit, 2147483647, Row));
        ExpectEmpty(GetUrl(ClientType::Tablet, '', ObjectType::Query, 2147483647, Row, false));
        ExpectEmpty(GetUrl(ClientType::Tablet, '', ObjectType::Table, 2147483647, Row, true));
        ExpectEmpty(GetUrl(ClientType::Tablet, '', ObjectType::Report, 2147483647, Row));
        ExpectPart(GetUrl(ClientType::Tablet, '', ObjectType::Page, 2147483647, Row, true), 'page=2147483647');
    end;
    // Desktop: an id no object has, with and without a Record.
    [Test]
    procedure Desktop_MissingId_WithRecord()
    var
        Row: Record "N7586 Row";
    begin
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::Desktop, '', ObjectType::Codeunit, 2147483647, Row));
        ExpectEmpty(GetUrl(ClientType::Desktop, '', ObjectType::Query, 2147483647, Row, false));
        ExpectEmpty(GetUrl(ClientType::Desktop, '', ObjectType::Table, 2147483647, Row, true));
        ExpectEmpty(GetUrl(ClientType::Desktop, '', ObjectType::Report, 2147483647, Row));
        ExpectPart(GetUrl(ClientType::Desktop, '', ObjectType::Page, 2147483647, Row, true), 'page=2147483647');
    end;
    // SOAP: an id no object has, with and without a Record.
    [Test]
    procedure SOAP_MissingId_WithRecord()
    var
        Row: Record "N7586 Row";
    begin
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, 2147483647, Row));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Query, 2147483647, Row, false));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Table, 2147483647, Row, true));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Report, 2147483647, Row));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Page, 2147483647, Row, true));
    end;
    // OData: an id no object has, with and without a Record.
    [Test]
    procedure OData_MissingId_WithRecord()
    var
        Row: Record "N7586 Row";
    begin
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Codeunit, 2147483647, Row));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Query, 2147483647, Row, false));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Table, 2147483647, Row, true));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Report, 2147483647, Row));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, 2147483647, Row, true));
    end;
    // ODataV4: an id no object has, with and without a Record.
    [Test]
    procedure ODataV4_MissingId_WithRecord()
    var
        Row: Record "N7586 Row";
    begin
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Codeunit, 2147483647, Row));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Query, 2147483647, Row, false));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Table, 2147483647, Row, true));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Report, 2147483647, Row));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Page, 2147483647, Row, true));
    end;
    // Api: an id no object has, with and without a Record.
    [Test]
    procedure Api_MissingId_WithRecord()
    var
        Row: Record "N7586 Row";
    begin
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Codeunit, 2147483647, Row));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Query, 2147483647, Row, false));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Table, 2147483647, Row, true));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Report, 2147483647, Row));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Page, 2147483647, Row, true));
    end;
    // SOAP: an id no object has and the app's own objects without a Record, and a codeunit with the empty company and a Record: the empty text.
    [Test]
    procedure SOAP_MissingId_NoRecord()
    var
        Row: Record "N7586 Row";
    begin
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, 2147483647));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Query, 2147483647));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Table, 2147483647));
        ExpectEmpty(GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Query, 50200));
        ExpectEmpty(GetUrl(ClientType::SOAP, '', ObjectType::Codeunit, 50200, Row, true));
    end;
    // OData: an id no object has and the app's own objects without a Record, and a codeunit with the empty company and a Record: the empty text.
    [Test]
    procedure OData_MissingId_NoRecord()
    var
        Row: Record "N7586 Row";
    begin
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Codeunit, 2147483647));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Query, 2147483647));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Table, 2147483647));
        ExpectEmpty(GetUrl(ClientType::OData, CompanyName(), ObjectType::Query, 50200));
        ExpectEmpty(GetUrl(ClientType::OData, '', ObjectType::Codeunit, 50200, Row, true));
    end;
    // ODataV4: an id no object has and the app's own objects without a Record, and a codeunit with the empty company and a Record: the empty text.
    [Test]
    procedure ODataV4_MissingId_NoRecord()
    var
        Row: Record "N7586 Row";
    begin
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Codeunit, 2147483647));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Query, 2147483647));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Table, 2147483647));
        ExpectEmpty(GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Query, 50200));
        ExpectEmpty(GetUrl(ClientType::ODataV4, '', ObjectType::Codeunit, 50200, Row, true));
    end;
    // Api: an id no object has and the app's own objects without a Record, and a codeunit with the empty company and a Record: the empty text.
    [Test]
    procedure Api_MissingId_NoRecord()
    var
        Row: Record "N7586 Row";
    begin
        Prepared(Row);
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Codeunit, 2147483647));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Query, 2147483647));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Table, 2147483647));
        ExpectEmpty(GetUrl(ClientType::Api, CompanyName(), ObjectType::Query, 50200));
        ExpectEmpty(GetUrl(ClientType::Api, '', ObjectType::Codeunit, 50200, Row, true));
    end;
    // Refused as on main: a bookmark of a primary key with three fields (not pinned), a temporary record with a page, a RecordRef.
    [Test]
    procedure Default_PageRecord_ThreeFieldKey_StaysRefused()
    var
        Triple: Record "N7586 Triple";
        U: Text;
    begin
        Triple.Id := 'A';
        U := GetUrl(ClientType::Default, '', ObjectType::Page, 50204, Triple);
    end;

    [Test]
    procedure Default_PageRecord_TemporaryRecord_StaysRefused()
    var
        Int: Record "N7586 Int Row" temporary;
        U: Text;
    begin
        Int."Entry No." := 5;
        U := GetUrl(ClientType::Default, '', ObjectType::Page, 50204, Int);
    end;

    [Test]
    procedure SOAP_CodeunitRecord_Temporary_StaysRefused()
    var
        Int: Record "N7586 Int Row" temporary;
        U: Text;
    begin
        Int."Entry No." := 5;
        U := GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, 50200, Int, true);
    end;

    [Test]
    procedure Phone_TableRecordRef_StaysRefused()
    var
        Int: Record "N7586 Int Row";
        R: RecordRef;
        U: Text;
    begin
        IntRow(Int);
        R.GetTable(Int);
        U := GetUrl(ClientType::Phone, '', ObjectType::Table, 50204, R, true);
    end;
}

codeunit 50202 "N7586 Assert"
{
    procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1 but was %2', Expected, Actual);
    end;

    // The seeded published queries (corpus PR 2540, "GU7586 Seeded Queries").
    [Test]
    procedure OData_Query101_Seeded() var U: Text; begin U := GetUrl(ClientType::OData, CompanyName(), ObjectType::Query, 101); if StrPos(U, '/SalesDashboard') = 0 then Error(U); end;

    [Test]
    procedure OData_Query257_Seeded() var U: Text; begin U := GetUrl(ClientType::OData, CompanyName(), ObjectType::Query, 257); if StrPos(U, '/DimensionSets') = 0 then Error(U); end;

    [Test]
    procedure ODataV4_Query101_Seeded() var U: Text; begin U := GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Query, 101); if StrPos(U, '/SalesDashboard') = 0 then Error(U); end;

    [Test]
    procedure ODataV4_Query257_Seeded() var U: Text; begin U := GetUrl(ClientType::ODataV4, CompanyName(), ObjectType::Query, 257); if StrPos(U, '/DimensionSets') = 0 then Error(U); end;

    [Test]
    procedure SOAP_Query101_Seeded() var U: Text; begin U := GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Query, 101); if U <> '' then Error(U); end;

    [Test]
    procedure SOAP_Query257_Seeded() var U: Text; begin U := GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Query, 257); if U <> '' then Error(U); end;

    [Test]
    procedure OData_Query101_Record() var Row: Record "N7586 Row"; U: Text; begin Prepared(Row); U := GetUrl(ClientType::OData, CompanyName(), ObjectType::Query, 101, Row, true); if U <> '' then Error(U); end;

    [Test]
    procedure Default_Query101_Record() var Row: Record "N7586 Row"; U: Text; begin Prepared(Row); U := GetUrl(ClientType::Default, CompanyName(), ObjectType::Query, 101, Row, true); if U <> '' then Error(U); end;
}
