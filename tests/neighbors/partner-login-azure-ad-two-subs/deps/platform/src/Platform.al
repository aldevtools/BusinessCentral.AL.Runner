// A stand-in for Microsoft's login code and the cache of codeunit 9034 (publisher Microsoft, invented code with the
// measured global names): "System Initialization Impl." raises "System Initialization".OnAfterLogin from Company Triggers
// OnCompanyOpenCompleted; a setup subscriber turns on the insert event of every table.
codeunit 150 "System Initialization"
{
    procedure Raise()
    begin
        OnAfterLogin();
    end;

    [IntegrationEvent(false, false, true)]
    procedure OnAfterLogin()
    begin
    end;
}

codeunit 151 "System Initialization Impl."
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure InitCompany()
    var
        S: Codeunit "System Initialization";
    begin
        S.Raise();
    end;
}

codeunit 130011 "AZ Backup Stand-in"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        OnDatabaseInsert := true;
    end;
}

codeunit 9034 "Azure AD User Subscribers"
{
    SingleInstance = true;

    var
        Initialized: Boolean;
        IsAzure: Boolean;
        IsAdmin: Boolean;
        CountryCode: Text;

    procedure Fill()
    begin
        if Initialized then
            exit;
        Initialized := true;
    end;

    procedure SetAzure()
    begin
        IsAzure := true;
    end;

    procedure Seen(): Boolean
    begin
        exit(Initialized and not IsAzure and not IsAdmin and (CountryCode = ''));
    end;

    // Fills on the insert event of the partner's table 60931 only.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure DI(RecRef: RecordRef)
    begin
        if RecRef.Number = 60931 then
            Fill();
    end;
}
