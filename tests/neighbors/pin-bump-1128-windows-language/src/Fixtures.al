table 50070 "NB WL Log"
{
    DataPerCompany = false;
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Kind; Text[40]) { }
        field(3; Company; Text[60]) { }
        field(4; Answer; Text[250]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50073 "NB WL Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    begin
        if Session.GetExecutionContext() = ExecutionContext::Install then
            Write('company open', ReadPinned());
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure InstallPerCompany()
    begin
        Write('install per company', ReadPinned());
        Write('install per company filters', ReadOtherShapes());
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerDatabase', '', false, false)]
    local procedure InstallPerDatabase()
    begin
        Write('install per database', ReadPinned());
        Write('install per database recordref', ReadAllFields());
    end;

    local procedure Write(Kind: Text; Answer: Text)
    var
        Log: Record "NB WL Log";
    begin
        Log.Kind := CopyStr(Kind, 1, MaxStrLen(Log.Kind));
        Log.Company := CopyStr(CompanyName(), 1, MaxStrLen(Log.Company));
        Log.Answer := CopyStr(Answer, 1, MaxStrLen(Log.Answer));
        if Log.Insert() then;
    end;

    procedure ReadPinned(): Text
    var
        WindowsLanguage: Record "Windows Language";
        Result: Text;
        Iterated: Integer;
    begin
        Result := 'count=' + Format(WindowsLanguage.Count());
        if WindowsLanguage.Get(1033) then
            Result += ',1033=' + WindowsLanguage.Name;
        if not WindowsLanguage.Get(99999) then
            Result += ',99999=No';
        WindowsLanguage.SetRange("Globally Enabled", true);
        if WindowsLanguage.FindSet() then
            repeat
                Iterated += 1;
            until WindowsLanguage.Next() = 0;
        exit(Result + ',enabled=' + Format(Iterated));
    end;

    procedure ReadOtherShapes(): Text
    var
        WindowsLanguage: Record "Windows Language";
        Result: Text;
    begin
        WindowsLanguage.SetFilter("Language ID", '1031..1033');
        Result := 'range count=' + Format(WindowsLanguage.Count());
        WindowsLanguage.Reset();
        if WindowsLanguage.FindLast() then
            Result += ',last=' + Format(WindowsLanguage."Language ID");
        exit(Result);
    end;

    procedure ReadAllFields(): Text
    var
        RecRef: RecordRef;
        Rows: Integer;
    begin
        RecRef.Open(Database::"Windows Language");
        if RecRef.FindSet() then
            repeat
                Rows += 1;
            until RecRef.Next() = 0;
        exit('rows=' + Format(Rows) + ',fields=' + Format(RecRef.FieldCount()));
    end;
}
