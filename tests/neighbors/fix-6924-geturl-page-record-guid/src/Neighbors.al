table 76340 "N6924 Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 76342 "N6924 Guid Row"
{
    fields { field(1; Id; Guid) { } field(2; Name; Text[50]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 76343 "N6924 Guid Code10"
{
    fields { field(1; Id; Guid) { } field(2; "Code"; Code[10]) { } }
    keys { key(PK; Id, "Code") { Clustered = true; } }
}

table 76344 "N6924 Code10 Guid"
{
    fields { field(1; "Code"; Code[10]) { } field(2; Id; Guid) { } }
    keys { key(PK; "Code", Id) { Clustered = true; } }
}

table 76346 "N6924 Guid Code20"
{
    fields { field(1; Id; Guid) { } field(2; "Code"; Code[20]) { } }
    keys { key(PK; Id, "Code") { Clustered = true; } }
}

table 76347 "N6924 Guid Integer"
{
    fields { field(1; Id; Guid) { } field(2; Num; Integer) { } }
    keys { key(PK; Id, Num) { Clustered = true; } }
}

table 76348 "N6924 Two Guids"
{
    fields { field(1; A; Guid) { } field(2; B; Guid) { } }
    keys { key(PK; A, B) { Clustered = true; } }
}

table 76349 "N6924 Guid Three"
{
    fields { field(1; Id; Guid) { } field(2; "Code"; Code[10]) { } field(3; Code2; Code[10]) { } }
    keys { key(PK; Id, "Code", Code2) { Clustered = true; } }
}


// Shapes the change serves (main refuses them), one test per neighbor shape (al-runner issue 6924). The expected texts are those of corpus PR 2098 GetUrlPageRecordClients.al and GetUrlGuidKeyBookmark.al, with the table numbers of this app.
codeunit 76341 "N6924 GetUrl Served"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Has(Url: Text; Tail: Text)
    begin
        if not Url.EndsWith(Tail) then
            Error('expected the text to end in %1, got %2', Tail, Url);
    end;

    [Test]
    procedure Default_Page_Record_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, Row);
        Has(R, 'My%20Company/runpage?page=21&bookmark=15%3bNCoBAAJ7%2f0EAMQ%3d%3d');
    end;

    [Test]
    procedure Windows_Page_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Windows, 'My Company', ObjectType::Page, 21, RecRef);
        Has(R, 'My%20Company/runpage?page=21&bookmark=15%3bNCoBAAJ7%2f0EAMQ%3d%3d');
    end;

    [Test]
    procedure Default_Page_EmptyCompany_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, '', ObjectType::Page, 21, RecRef);
        Has(R, '/runpage?page=21&bookmark=15%3bNCoBAAJ7%2f0EAMQ%3d%3d');
    end;

    [Test]
    procedure Default_Page0_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 0, RecRef);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Default_Report_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Report, 6, RecRef);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Default_Table_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Table, 18, RecRef);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Default_Codeunit_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Codeunit, 80, RecRef);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Default_Query_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Query, 9150, RecRef);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Default_XmlPort_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::XmlPort, 1, RecRef);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Windows_Report_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Windows, 'My Company', ObjectType::Report, 6, RecRef);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Windows_Table_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Windows, 'My Company', ObjectType::Table, 18, RecRef);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Windows_Codeunit_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Windows, 'My Company', ObjectType::Codeunit, 80, RecRef);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Windows_Query_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Windows, 'My Company', ObjectType::Query, 9150, RecRef);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Windows_XmlPort_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Windows, 'My Company', ObjectType::XmlPort, 1, RecRef);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Default_Report_RecordRef_UseFiltersFalse()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Report, 6, RecRef, false);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Default_Table_RecordRef_UseFiltersFalse()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Table, 18, RecRef, false);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Windows_Table_RecordRef_UseFiltersFalse()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Windows, 'My Company', ObjectType::Table, 18, RecRef, false);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Web_Report_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Report, 6, RecRef);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Web_Codeunit_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Codeunit, 80, RecRef);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Web_Query_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Query, 9150, RecRef);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Web_XmlPort_RecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::XmlPort, 1, RecRef);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Web_GuidKey_Record_FiveArguments()
    var
        Row: Record "N6924 Guid Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, Row);
        Has(R, 'bookmark=24%3bNioBAACRBAMCAQYFCAcJCgsMDQ4PEA%3d%3d');
    end;

    [Test]
    procedure Web_GuidKey_RecordRef_UseFiltersFalse()
    var
        Row: Record "N6924 Guid Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef, false);
        Has(R, 'bookmark=24%3bNioBAACRBAMCAQYFCAcJCgsMDQ4PEA%3d%3d');
    end;

    [Test]
    procedure Default_GuidKey_Record_FiveArguments()
    var
        Row: Record "N6924 Guid Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, Row);
        Has(R, 'bookmark=24%3bNioBAACRBAMCAQYFCAcJCgsMDQ4PEA%3d%3d');
    end;

    [Test]
    procedure Default_GuidKey_RecordRef_UseFiltersFalse()
    var
        Row: Record "N6924 Guid Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, RecRef, false);
        Has(R, 'bookmark=24%3bNioBAACRBAMCAQYFCAcJCgsMDQ4PEA%3d%3d');
    end;

    [Test]
    procedure Windows_GuidKey_Record_FiveArguments()
    var
        Row: Record "N6924 Guid Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Windows, 'My Company', ObjectType::Page, 21, Row);
        Has(R, 'bookmark=24%3bNioBAACRBAMCAQYFCAcJCgsMDQ4PEA%3d%3d');
    end;

    [Test]
    procedure Windows_GuidKey_RecordRef_UseFiltersFalse()
    var
        Row: Record "N6924 Guid Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Windows, 'My Company', ObjectType::Page, 21, RecRef, false);
        Has(R, 'bookmark=24%3bNioBAACRBAMCAQYFCAcJCgsMDQ4PEA%3d%3d');
    end;

    [Test]
    procedure Web_GuidThenCode10_RecordRef()
    var
        Row: Record "N6924 Guid Code10";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
        Has(R, 'bookmark=33%3bNyoBAACRBAMCAQYFCAcJCgsMDQ4PEAJ7%2f0EAMQ%3d%3d');
    end;

    [Test]
    procedure Default_GuidThenCode10_BlankCode_RecordRef()
    var
        Row: Record "N6924 Guid Code10";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'A1';
        RecRef.GetTable(Row);
        Row."Code" := ''; RecRef.GetTable(Row); R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, RecRef);
        Has(R, 'bookmark=29%3bNyoBAACRBAMCAQYFCAcJCgsMDQ4PEAJ7');
    end;

    [Test]
    procedure Web_Code10ThenGuid_RecordRef()
    var
        Row: Record "N6924 Code10 Guid";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."Code" := 'A1';
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
        Has(R, 'bookmark=33%3bOCoBAAJ7%2f0EAMQAAAACRBAMCAQYFCAcJCgsMDQ4PEA%3d%3d');
    end;

    [Test]
    procedure Web_Code10ThenGuid_BlankCode()
    var
        Row: Record "N6924 Code10 Guid";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."Code" := '';
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
        Has(R, 'bookmark=29%3bOCoBAAJ7AAAAAJEEAwIBBgUIBwkKCwwNDg8Q');
    end;
    [Test]
    procedure Web_Page_GuidKey_Layout_SevenArguments()
    var
        Row: Record "N6924 Guid Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, Row, false, 'Layout');
        Has(R, 'bookmark=24%3bNioBAACRBAMCAQYFCAcJCgsMDQ4PEA%3d%3d');
    end;
}

// Shapes main answers already and the change leaves alone.
codeunit 76350 "N6924 GetUrl Main Serves"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Has(Url: Text; Tail: Text)
    begin
        if not Url.EndsWith(Tail) then
            Error('expected the text to end in %1, got %2', Tail, Url);
    end;

    [Test]
    procedure Windows_Report_RecordRef_UseFiltersFalse()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Windows, 'My Company', ObjectType::Report, 6, RecRef, false);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Default_GuidKey_UseFiltersTrue_MainServesNoBookmark()
    var
        Row: Record "N6924 Guid Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, Row, true);
        Has(R, 'My%20Company/runpage?page=21');
    end;

    [Test]
    procedure Current_Page_Record_FiveArguments_MainServesAsWeb()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Current, 'My Company', ObjectType::Page, 21, Row);
        if R = '' then Error('expected a URL');
    end;
    [Test]
    procedure Web_Table_Record_FiveArguments_MainServesEmpty()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Table, 18, Row);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;

    [Test]
    procedure Windows_Report_Record_UseFiltersTrue_MainServesEmpty()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Windows, 'My Company', ObjectType::Report, 6, Row, true);
        if R <> '' then Error('expected the empty text, got %1', R);
    end;
}

// Shapes that stay refused on both binaries (a test without a check ends in the refusal).
codeunit 76351 "N6924 GetUrl Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Has(Url: Text; Tail: Text)
    begin
        if not Url.EndsWith(Tail) then
            Error('expected the text to end in %1, got %2', Tail, Url);
    end;

    [Test]
    procedure Phone_Page_Record_FiveArguments_Refused()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Phone, 'My Company', ObjectType::Page, 21, Row);
    end;

    [Test]
    procedure Tablet_Page_Record_FiveArguments_Refused()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Tablet, 'My Company', ObjectType::Page, 21, Row);
    end;

    [Test]
    procedure Desktop_Page_Record_FiveArguments_Refused()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Desktop, 'My Company', ObjectType::Page, 21, Row);
    end;

    [Test]
    procedure Default_Page_Record_SevenArguments_Layout_Refused()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, Row, false, 'Layout');
    end;

    [Test]
    procedure Default_Page_ClosedRecordRef_FiveArguments_Refused()
    var
        RecRef: RecordRef;
        R: Text;
    begin
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Default_ClosedRecordRef_Report_FiveArguments_Refused()
    var
        RecRef: RecordRef;
        R: Text;
    begin
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Report, 6, RecRef);
    end;

    [Test]
    procedure Phone_GuidKey_Refused()
    var
        Row: Record "N6924 Guid Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Phone, 'My Company', ObjectType::Page, 21, Row, false);
    end;

    [Test]
    procedure Tablet_GuidKey_Refused()
    var
        Row: Record "N6924 Guid Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Tablet, 'My Company', ObjectType::Page, 21, Row, false);
    end;

    [Test]
    procedure Desktop_GuidKey_Refused()
    var
        Row: Record "N6924 Guid Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Desktop, 'My Company', ObjectType::Page, 21, Row, false);
    end;

    [Test]
    procedure Current_GuidKey_Refused()
    var
        Row: Record "N6924 Guid Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Current, 'My Company', ObjectType::Page, 21, Row);
    end;

    [Test]
    procedure Web_GuidThenInteger_Refused()
    var
        Row: Record "N6924 Guid Integer";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row.Num := 5;
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Web_TwoGuids_Refused()
    var
        Row: Record "N6924 Two Guids";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row.B := CreateGuid();
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Web_GuidThenThreeFields_Refused()
    var
        Row: Record "N6924 Guid Three";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."Code" := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Web_GuidThenCode10_DigitCode_Refused()
    var
        Row: Record "N6924 Guid Code10";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := '1A';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Web_Code10ThenGuid_DigitCode_Refused()
    var
        Row: Record "N6924 Code10 Guid";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."Code" := '7';
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Web_GuidKey_UseFiltersTrue_FilterOnGuidField_Refused()
    var
        Row: Record "N6924 Guid Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        Row.SetRange(Id, Row.Id); R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, Row, true);
    end;

    [Test]
    procedure FormatRecordId10_GuidKey_Refused()
    var
        Row: Record "N6924 Guid Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        RecRef.GetTable(Row);
        R := Format(Row.RecordId, 0, 10);
    end;
    [Test]
    procedure Default_Page_TemporaryRecordWithFilter_UseFiltersTrue_Refused()
    var
        Row: Record "N6924 Row" temporary;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        if not Row.Insert() then;
        Row.SetRange("No.", 'A1');
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, Row, true);
    end;

    [Test]
    procedure Default_Page_MarkedOnlyWithFilter_FiveArguments_Refused()
    var
        Row: Record "N6924 Row";
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        if not Row.Insert() then;
        Row.Mark(true);
        Row.MarkedOnly(true);
        Row.SetRange("No.", 'A1');
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, Row);
    end;

    [Test]
    procedure Default_Report_RecordRef_IdNeg2_Refused()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Report, -2, RecRef);
    end;

    [Test]
    procedure Phone_Page_TemporaryRecord_UseFiltersFalse_Refused()
    var
        Row: Record "N6924 Row" temporary;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        R := GetUrl(ClientType::Phone, 'My Company', ObjectType::Page, 21, Row, false);
    end;

    [Test]
    procedure Windows_GuidThenCode10_CodeStartsWithDigit_Refused()
    var
        Row: Record "N6924 Guid Code10";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := '1A';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Windows, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Web_GuidThenCode10_OtherPage_CodeAMinus1_Refused()
    var
        Row: Record "N6924 Guid Code10";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'A-1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 22, RecRef);
    end;

    [Test]
    procedure Web_GuidThenCode10_CodeOUmlaut1_Refused()
    var
        Row: Record "N6924 Guid Code10";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'Ö1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Web_GuidThenCode10_CodeAMinusMinus_Refused()
    var
        Row: Record "N6924 Guid Code10";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'A--';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Web_GuidThenCode10_CodeAAmpersandAmpersand_Refused()
    var
        Row: Record "N6924 Guid Code10";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'A&&';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Web_GuidThenCode10_CodeAAmpersandAtEnd_Refused()
    var
        Row: Record "N6924 Guid Code10";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'A&';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Web_GuidThenCode10_CodeATwoSpacesB_Refused()
    var
        Row: Record "N6924 Guid Code10";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'A  B';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Default_Report_RecordRef_FiveArguments_Id99999_Refused()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Report, 99999, RecRef);
    end;

    [Test]
    procedure Default_Table_RecordRef_FiveArguments_Id99999_Refused()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Table, 99999, RecRef);
    end;

    [Test]
    procedure Default_Codeunit_RecordRef_FiveArguments_Id99999_Refused()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Codeunit, 99999, RecRef);
    end;

    [Test]
    procedure Default_Query_RecordRef_FiveArguments_Id99999_Refused()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Query, 99999, RecRef);
    end;

    [Test]
    procedure Default_XmlPort_RecordRef_FiveArguments_Id99999_Refused()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::XmlPort, 99999, RecRef);
    end;

    [Test]
    procedure Default_Page22_TemporaryRecord_Refused()
    var
        Row: Record "N6924 Row" temporary;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        if not Row.Insert() then;
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 22, Row);
    end;

    [Test]
    procedure Default_Page22_MarkedOnlyRecord_Refused()
    var
        Row: Record "N6924 Row";
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        if not Row.Insert() then;
        Row.Mark(true);
        Row.MarkedOnly(true);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 22, Row);
    end;

    [Test]
    procedure Default_Page21_TemporaryGuidKeyRecord_Refused()
    var
        Row: Record "N6924 Guid Row" temporary;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        if not Row.Insert() then;
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, Row);
    end;

    [Test]
    procedure Default_Page21_MarkedOnlyGuidKeyRecord_Refused()
    var
        Row: Record "N6924 Guid Row";
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        if not Row.Insert() then;
        Row.Mark(true);
        Row.MarkedOnly(true);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, Row);
    end;
}

codeunit 76352 "N6924 GetUrl States Served"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Has(Url: Text; Tail: Text)
    begin
        if not Url.EndsWith(Tail) then
            Error('expected the text to end in %1, got %2', Tail, Url);
    end;

    [Test]
    procedure Default_Page0_Record_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 0, Row);
    end;

    [Test]
    procedure Default_Page_TemporaryRecord_FiveArguments()
    var
        Row: Record "N6924 Row";
        Tmp: Record "N6924 Row" temporary;
        RecRef: RecordRef;
        R: Text;
    begin
        Tmp.Init();
        Tmp."No." := 'A1';
        Tmp.Insert();
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, Tmp);
    end;

    [Test]
    procedure Default_Report_Record_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Report, 6, Row);
    end;

    [Test]
    procedure Web_Report_Record_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Report, 6, Row);
    end;

    [Test]
    procedure Default_Codeunit_Record_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Codeunit, 80, Row);
    end;

    [Test]
    procedure Web_Codeunit_Record_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Codeunit, 80, Row);
    end;

    [Test]
    procedure Default_Report_RecordRef_UseFiltersTrue()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Report, 6, RecRef, true);
    end;

    [Test]
    procedure Default_Table_RecordRef_UseFiltersTrue()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Table, 18, RecRef, true);
    end;

    [Test]
    procedure Default_Codeunit_RecordRef_UseFiltersFalse()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Codeunit, 80, RecRef, false);
    end;

    [Test]
    procedure Default_Query_RecordRef_UseFiltersFalse()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Query, 9150, RecRef, false);
    end;

    [Test]
    procedure Web_GuidThenCode20()
    var
        Row: Record "N6924 Guid Code20";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."Code" := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Default_Report_TemporaryRecordRef_FiveArguments()
    var
        Tmp: Record "N6924 Row" temporary;
        RecRef: RecordRef;
        R: Text;
    begin
        Tmp.Init();
        Tmp."No." := 'A1';
        Tmp.Insert();
        RecRef.GetTable(Tmp);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Report, 6, RecRef);
    end;

    [Test]
    procedure Default_Report_FilteredRecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        RecRef.Field(1).SetRange('A1');
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Report, 6, RecRef);
    end;

    [Test]
    procedure Default_Report_MarkedOnlyRecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        if not Row.Insert() then;
        RecRef.GetTable(Row);
        RecRef.Mark(true);
        RecRef.MarkedOnly(true);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Report, 6, RecRef);
    end;

    [Test]
    procedure Default_Table_TemporaryRecordRef_FiveArguments()
    var
        Tmp: Record "N6924 Row" temporary;
        RecRef: RecordRef;
        R: Text;
    begin
        Tmp.Init();
        Tmp."No." := 'A1';
        Tmp.Insert();
        RecRef.GetTable(Tmp);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Table, 18, RecRef);
    end;

    [Test]
    procedure Default_Table_FilteredRecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        RecRef.Field(1).SetRange('A1');
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Table, 18, RecRef);
    end;

    [Test]
    procedure Default_Table_MarkedOnlyRecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        if not Row.Insert() then;
        RecRef.GetTable(Row);
        RecRef.Mark(true);
        RecRef.MarkedOnly(true);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Table, 18, RecRef);
    end;

    [Test]
    procedure Default_Codeunit_TemporaryRecordRef_FiveArguments()
    var
        Tmp: Record "N6924 Row" temporary;
        RecRef: RecordRef;
        R: Text;
    begin
        Tmp.Init();
        Tmp."No." := 'A1';
        Tmp.Insert();
        RecRef.GetTable(Tmp);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Codeunit, 80, RecRef);
    end;

    [Test]
    procedure Default_Codeunit_FilteredRecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        RecRef.Field(1).SetRange('A1');
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Codeunit, 80, RecRef);
    end;

    [Test]
    procedure Default_Codeunit_MarkedOnlyRecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        if not Row.Insert() then;
        RecRef.GetTable(Row);
        RecRef.Mark(true);
        RecRef.MarkedOnly(true);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Codeunit, 80, RecRef);
    end;

    [Test]
    procedure Default_Query_TemporaryRecordRef_FiveArguments()
    var
        Tmp: Record "N6924 Row" temporary;
        RecRef: RecordRef;
        R: Text;
    begin
        Tmp.Init();
        Tmp."No." := 'A1';
        Tmp.Insert();
        RecRef.GetTable(Tmp);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Query, 9150, RecRef);
    end;

    [Test]
    procedure Default_Query_FilteredRecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        RecRef.Field(1).SetRange('A1');
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Query, 9150, RecRef);
    end;

    [Test]
    procedure Default_Query_MarkedOnlyRecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        if not Row.Insert() then;
        RecRef.GetTable(Row);
        RecRef.Mark(true);
        RecRef.MarkedOnly(true);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Query, 9150, RecRef);
    end;

    [Test]
    procedure Default_XmlPort_TemporaryRecordRef_FiveArguments()
    var
        Tmp: Record "N6924 Row" temporary;
        RecRef: RecordRef;
        R: Text;
    begin
        Tmp.Init();
        Tmp."No." := 'A1';
        Tmp.Insert();
        RecRef.GetTable(Tmp);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::XmlPort, 1, RecRef);
    end;

    [Test]
    procedure Default_XmlPort_FilteredRecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        RecRef.Field(1).SetRange('A1');
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::XmlPort, 1, RecRef);
    end;

    [Test]
    procedure Default_XmlPort_MarkedOnlyRecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        if not Row.Insert() then;
        RecRef.GetTable(Row);
        RecRef.Mark(true);
        RecRef.MarkedOnly(true);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::XmlPort, 1, RecRef);
    end;

    [Test]
    procedure Default_Page0_TemporaryRecordRef()
    var
        Tmp: Record "N6924 Row" temporary;
        RecRef: RecordRef;
        R: Text;
    begin
        Tmp.Init();
        Tmp."No." := 'A1';
        Tmp.Insert();
        RecRef.GetTable(Tmp);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 0, RecRef);
    end;

    [Test]
    procedure Default_Page0_FilteredRecordRef()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        RecRef.Field(1).SetRange('A1');
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 0, RecRef);
    end;

    [Test]
    procedure Windows_Report_TemporaryRecordRef_FiveArguments()
    var
        Tmp: Record "N6924 Row" temporary;
        RecRef: RecordRef;
        R: Text;
    begin
        Tmp.Init();
        Tmp."No." := 'A1';
        Tmp.Insert();
        RecRef.GetTable(Tmp);
        R := GetUrl(ClientType::Windows, 'My Company', ObjectType::Report, 6, RecRef);
    end;

    [Test]
    procedure Web_Report_TemporaryRecordRef_FiveArguments()
    var
        Tmp: Record "N6924 Row" temporary;
        RecRef: RecordRef;
        R: Text;
    begin
        Tmp.Init();
        Tmp."No." := 'A1';
        Tmp.Insert();
        RecRef.GetTable(Tmp);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Report, 6, RecRef);
    end;

    [Test]
    procedure Web_Codeunit_FilteredRecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        RecRef.Field(1).SetRange('A1');
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Codeunit, 80, RecRef);
    end;

    [Test]
    procedure Web_XmlPort_MarkedOnlyRecordRef_FiveArguments()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        if not Row.Insert() then;
        RecRef.GetTable(Row);
        RecRef.Mark(true);
        RecRef.MarkedOnly(true);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::XmlPort, 1, RecRef);
    end;

    [Test]
    procedure Web_Report_RecordRef_FiveArguments_Id0()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Report, 0, RecRef);
    end;

    [Test]
    procedure Web_Report_RecordRef_FiveArguments_IdNeg1()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Report, -1, RecRef);
    end;

    [Test]
    procedure Web_Codeunit_RecordRef_FiveArguments_Id0()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Codeunit, 0, RecRef);
    end;

    [Test]
    procedure Web_Codeunit_RecordRef_FiveArguments_IdNeg1()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Codeunit, -1, RecRef);
    end;

    [Test]
    procedure Web_XmlPort_RecordRef_FiveArguments_Id0()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::XmlPort, 0, RecRef);
    end;

    [Test]
    procedure Web_XmlPort_RecordRef_FiveArguments_IdNeg1()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::XmlPort, -1, RecRef);
    end;

    [Test]
    procedure Web_Query_RecordRef_FiveArguments_Id0()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Query, 0, RecRef);
    end;

    [Test]
    procedure Web_Query_RecordRef_FiveArguments_IdNeg1()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Query, -1, RecRef);
    end;

    [Test]
    procedure Web_GuidThenCode10_CodeA()
    var
        Row: Record "N6924 Guid Code10";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'A';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Default_Code10ThenGuid_CodeA()
    var
        Row: Record "N6924 Code10 Guid";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'A';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Web_GuidThenCode10_CodeAMinus1()
    var
        Row: Record "N6924 Guid Code10";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'A-1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Default_Code10ThenGuid_CodeAMinus1()
    var
        Row: Record "N6924 Code10 Guid";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'A-1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Web_GuidThenCode10_CodeASpace1()
    var
        Row: Record "N6924 Guid Code10";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'A 1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Default_Code10ThenGuid_CodeASpace1()
    var
        Row: Record "N6924 Code10 Guid";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'A 1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Web_GuidThenCode10_CodeFullLength()
    var
        Row: Record "N6924 Guid Code10";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'ZZZZZZZZZZ';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Default_Code10ThenGuid_CodeFullLength()
    var
        Row: Record "N6924 Code10 Guid";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'ZZZZZZZZZZ';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Windows_GuidThenCode10_CodeA1()
    var
        Row: Record "N6924 Guid Code10";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := 'A1';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Windows, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Windows_Code10ThenGuid_BlankCode()
    var
        Row: Record "N6924 Code10 Guid";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Evaluate(Row.Id, '{01020304-0506-0708-090A-0B0C0D0E0F10}');
        Row."Code" := '';
        RecRef.GetTable(Row);
        R := GetUrl(ClientType::Windows, 'My Company', ObjectType::Page, 21, RecRef);
    end;

    [Test]
    procedure Default_Page0_MarkedOnlyRecordRef()
    var
        Row: Record "N6924 Row";
        RecRef: RecordRef;
        R: Text;
    begin
        Row.Init();
        Row."No." := 'A1';
        if not Row.Insert() then;
        RecRef.GetTable(Row);
        RecRef.Mark(true);
        RecRef.MarkedOnly(true);
        R := GetUrl(ClientType::Default, 'My Company', ObjectType::Page, 0, RecRef);
    end;
}
