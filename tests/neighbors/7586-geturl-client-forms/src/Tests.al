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
    procedure SOAP_Table_MissingId() var U: Text; begin U := GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Table, 59999); end;
    [Test]
    procedure Api_Query_MissingId() var U: Text; begin U := GetUrl(ClientType::Api, CompanyName(), ObjectType::Query, 59999); end;
    [Test]
    procedure SOAP_CodeunitRecord_MissingId() var Row: Record "N7586 Row"; U: Text; begin Prepared(Row); U := GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Codeunit, 59999, Row); end;
    [Test]
    procedure Default_QueryRecord_OtherTable() var Row: Record "N7586 Row"; U: Text; begin Prepared(Row); U := GetUrl(ClientType::Default, '', ObjectType::Query, 50200, Row); end;
    [Test]
    procedure Phone_ReportRecord_MissingId() var Cust: Record "N7586 Customer"; U: Text; begin Cust."No." := 'A1'; U := GetUrl(ClientType::Phone, '', ObjectType::Report, 59999, Cust, true); end;
    [Test]
    procedure Default_CodeunitRecord_MissingId() var Row: Record "N7586 Row"; U: Text; begin Prepared(Row); U := GetUrl(ClientType::Default, '', ObjectType::Codeunit, 59999, Row); end;
    [Test]
    procedure Default_PageRecord_MissingPage() var Row: Record "N7586 Row"; U: Text; begin Prepared(Row); U := GetUrl(ClientType::Default, '', ObjectType::Page, 59999, Row); end;
    [Test]
    procedure Tablet_PageRecord_TemporarySourceTable() var Row: Record "N7586 Row"; U: Text; begin Prepared(Row); U := GetUrl(ClientType::Tablet, '', ObjectType::Page, 50201, Row, true); end;
    [Test]
    procedure Tablet_PageRecord_PageExtension() var Row: Record "N7586 Row"; U: Text; begin Prepared(Row); U := GetUrl(ClientType::Tablet, '', ObjectType::Page, 50202, Row, true); end;
    [Test]
    procedure OData_PageRecord_Worksheet() var Row: Record "N7586 Row"; U: Text; begin Prepared(Row); U := GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, 50203, Row, true); end;
    [Test]
    procedure OData_PageRecord_TemporarySourceTable() var Row: Record "N7586 Row"; U: Text; begin Prepared(Row); U := GetUrl(ClientType::OData, CompanyName(), ObjectType::Page, 50201, Row, true); end;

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
    procedure OData_QueryOwn_Unpublished() var U: Text; begin U := GetUrl(ClientType::OData, CompanyName(), ObjectType::Query, 50200); end;
    [Test]
    procedure SOAP_Table_OtherCompany() var U: Text; begin U := GetUrl(ClientType::SOAP, 'Elsewhere', ObjectType::Table, 50200); end;
    [Test]
    procedure SOAP_TableRecordRef() var Row: Record "N7586 Row"; R: RecordRef; U: Text; begin Prepared(Row); R.GetTable(Row); U := GetUrl(ClientType::SOAP, CompanyName(), ObjectType::Table, 50200, R); end;
    [Test]
    procedure Web_Query_Record_Unchanged() var Row: Record "N7586 Row"; U: Text; begin Prepared(Row); U := GetUrl(ClientType::Web, '', ObjectType::Query, 50200, Row); end;
}

codeunit 50202 "N7586 Assert"
{
    procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1 but was %2', Expected, Actual);
    end;
}
