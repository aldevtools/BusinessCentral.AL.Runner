table 50100 "CdsNbr Dataverse Row With A Long Name"
{
    TableType = CDS;
    ExternalName = 'cdsnbr_row';

    fields
    {
        field(1; RowId; Guid) { ExternalName = 'cdsnbr_rowid'; ExternalType = 'Uniqueidentifier'; ExternalAccess = Insert; }
        field(2; Description; Text[100]) { ExternalName = 'cdsnbr_description'; ExternalType = 'String'; }
    }
    keys
    {
        key(PK; RowId) { Clustered = true; }
    }
}

tableextension 50101 "CdsNbr Short Extension" extends "CdsNbr Dataverse Row With A Long Name"
{
    fields
    {
        field(50100; Extra; Integer) { ExternalName = 'cdsnbr_extra'; ExternalType = 'Integer'; }
    }
}

codeunit 50102 "CdsNbr Tests"
{
    Subtype = Test;

    [Test]
    procedure LongNamedVariableHoldsValues()
    var
        Row: Record "CdsNbr Dataverse Row With A Long Name";
    begin
        Row.Description := 'a';
        Row.Extra := 2;
        if (Row.Description <> 'a') or (Row.Extra <> 2) then
            Error('value lost');
        if Row.TableName() <> 'CdsNbr Dataverse Row With A Long Name' then
            Error('name %1', Row.TableName());
    end;

    [Test]
    procedure TemporaryInsertAndGet()
    var
        TempRow: Record "CdsNbr Dataverse Row With A Long Name" temporary;
    begin
        TempRow.RowId := CreateGuid();
        TempRow.Insert();
        if not TempRow.Get(TempRow.RowId) then
            Error('not found');
    end;
}
