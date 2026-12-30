codeunit 50100 "Cds Name Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ShortCdsTableMetadataIsServed()
    var
        Meta: Record "Table Metadata";
    begin
        Meta.Get(50101);
        Check('Short Cds', Meta.Name);
        Check('CRM', Format(Meta.TableType));
    end;

    [Test]
    procedure ShortCdsOtherColumnRefused()
    var
        Meta: Record "Table Metadata";
    begin
        Meta.Get(50101);
        Check('No', Format(Meta.DataPerCompany));
    end;

    [Test]
    procedure NormalTableMetadataUnchanged()
    var
        Meta: Record "Table Metadata";
    begin
        Meta.Get(Database::"Company Information");
        Check('Company Information', Meta.Name);
        Check('Normal', Format(Meta.TableType));
    end;

    [Test]
    procedure ShortCdsAllObjObjectName()
    var
        AllObj: Record AllObj;
    begin
        AllObj.Get(AllObj."Object Type"::Table, 50101);
        Check('Short Cds', AllObj."Object Name");
    end;

    [Test]
    procedure ShortCdsFieldTableName()
    var
        Fld: Record Field;
    begin
        Fld.Get(50101, 1);
        Check('Short Cds', Fld.TableName);
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1> actual <%2>', Expected, Actual);
    end;
}
