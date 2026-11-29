// P45: its install code registers the platform's CRM test connection and makes it the default; it writes no row.
table 53655 "IS R7 P45 Crm"
{
    TableType = CRM;
    ExternalName = 'isr7_entity';

    fields
    {
        field(1; EntityId; Guid)
        {
            ExternalName = 'isr7_entityid';
            ExternalType = 'Uniqueidentifier';
            ExternalAccess = Insert;
        }
        field(2; Name; Text[100])
        {
            ExternalName = 'isr7_name';
            ExternalType = 'String';
        }
    }
    keys
    {
        key(PK; EntityId) { Clustered = true; }
    }
}

codeunit 53656 "IS R7 P45 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        RegisterTableConnection(TableConnectionType::CRM, 'ISR7TEST', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'ISR7TEST');
    end;
}
