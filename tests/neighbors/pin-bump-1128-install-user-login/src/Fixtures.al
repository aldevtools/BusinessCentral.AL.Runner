table 50060 "NB UL Log"
{
    DataPerCompany = false;
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Kind; Text[40]) { }
        field(3; Company; Text[60]) { }
        field(4; Answer; Text[30]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50061 "NB UL Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    begin
        if Session.GetExecutionContext() = ExecutionContext::Install then
            Write('company open', ReadUserLogin());
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Extension Triggers", 'OnInstallAppPerCompany', '', false, false)]
    local procedure InstallPerCompany()
    begin
        Write('install code', ReadUserLogin());
    end;

    local procedure Write(Kind: Text; Answer: Text)
    var
        Log: Record "NB UL Log";
    begin
        Log.Kind := CopyStr(Kind, 1, MaxStrLen(Log.Kind));
        Log.Company := CopyStr(CompanyName(), 1, MaxStrLen(Log.Company));
        Log.Answer := CopyStr(Answer, 1, MaxStrLen(Log.Answer));
        if Log.Insert() then;
    end;

    procedure ReadUserLogin(): Text
    var
        RecRef: RecordRef;
        SidRef: FieldRef;
    begin
        RecRef.Open(9008);
        SidRef := RecRef.Field(1);
        SidRef.SetRange(UserSecurityId());
        if RecRef.FindFirst() then
            exit('row');
        exit('no row');
    end;
}
