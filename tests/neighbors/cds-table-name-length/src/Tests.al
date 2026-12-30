codeunit 50100 "Cds Name Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure LongAllObjObjectNameIsCut()
    var
        AllObj: Record AllObj;
        Other: Record AllObjWithCaption;
    begin
        AllObj.Get(AllObj."Object Type"::Table, 50100);
        Check('P36 ABCDEFGHIJ KLMNOPQRS TUVWX', AllObj."Object Name");
        AllObj.Get(AllObj."Object Type"::TableData, 50100);
        Check('P36 ABCDEFGHIJ KLMNOPQRS TUVWX', AllObj."Object Name");
        Other.Get(Other."Object Type"::Table, 50100);
        Check('P36 ABCDEFGHIJ KLMNOPQRS TUVWX', Other."Object Name");
        Check('P36 ABCDEFGHIJ KLMNOPQRS TUVWXYZ abc', Other."Object Caption");
    end;

    [Test]
    procedure LongAllObjNameColumnRefused()
    var
        AllObj: Record AllObjWithCaption;
    begin
        AllObj.Get(AllObj."Object Type"::Table, 50100);
        Check('', AllObj.Name);
    end;

    [Test]
    procedure LongFieldAndKeyTableNameIsCut()
    var
        Fld: Record Field;
        KeyRec: Record "Key";
    begin
        Fld.Get(50100, 1);
        Check('P36 ABCDEFGHIJ KLMNOPQRS TUVWX', Fld.TableName);
        KeyRec.SetRange(TableNo, 50100);
        KeyRec.FindFirst();
        Check('P36 ABCDEFGHIJ KLMNOPQRS TUVWX', KeyRec.TableName);
    end;

    [Test]
    procedure LongTableMetadataNameIsFull()
    var
        Meta: Record "Table Metadata";
    begin
        Meta.Get(50100);
        Check('P36 ABCDEFGHIJ KLMNOPQRS TUVWXYZ abc', Meta.Name);
        Check('P36 ABCDEFGHIJ KLMNOPQRS TUVWXYZ abc', Meta.Caption);
        Check('CRM', Format(Meta.TableType));
    end;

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
    procedure ShortCdsAllObjObjectName()
    var
        AllObj: Record AllObj;
    begin
        AllObj.Get(AllObj."Object Type"::Table, 50101);
        Check('Short Cds', AllObj."Object Name");
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1> actual <%2>', Expected, Actual);
    end;
}
