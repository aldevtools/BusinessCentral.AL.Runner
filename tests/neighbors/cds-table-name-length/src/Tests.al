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

    [Test]
    procedure ShortCdsTableTypeFilterNormal()
    var
        Meta: Record "Table Metadata";
    begin
        Meta.SetRange(ID, 50101);
        Meta.SetRange(TableType, Meta.TableType::Normal);
        Check('0', Format(Meta.Count()));
    end;

    [Test]
    procedure LongEnumObjectName()
    var
        AllObj: Record AllObj;
    begin
        AllObj.Get(AllObj."Object Type"::Enum, 50102);
        Check('Long Enum ABCDEFGHIJ KLMNOPQRS', AllObj."Object Name");
    end;

    [Test]
    procedure LongEnumObjectCaption()
    var
        AllObj: Record AllObjWithCaption;
    begin
        AllObj.Get(AllObj."Object Type"::Enum, 50102);
        Check('Long Enum ABCDEFGHIJ KLMNOPQRS', AllObj."Object Caption");
    end;

    [Test]
    procedure LongEnumNameFilterOnTheFullName()
    var
        AllObj: Record AllObj;
    begin
        AllObj.SetRange("Object Type", AllObj."Object Type"::Enum);
        AllObj.SetFilter("Object Name", '%1', 'Long Enum ABCDEFGHIJ KLMNOPQRSTUVW');
        Check('0', Format(AllObj.Count()));
    end;

    [Test]
    procedure LongEnumCountIsNotFlagged()
    var
        AllObj: Record AllObj;
    begin
        AllObj.SetRange("Object Type", AllObj."Object Type"::Enum);
        AllObj.SetRange("Object ID", 50102);
        Check('1', Format(AllObj.Count()));
    end;

    [Test]
    procedure LongEnumOtherColumnIsNotFlagged()
    var
        AllObj: Record AllObj;
    begin
        AllObj.Get(AllObj."Object Type"::Enum, 50102);
        Check('50102', Format(AllObj."Object ID"));
    end;

    [Test]
    procedure LongEnumNameThroughAFlowField()
    var
        Lookup: Record "Enum Lookup";
    begin
        Lookup.Insert();
        Lookup.CalcFields(Looked);
        Check('Long Enum ABCDEFGHIJ KLMNOPQRS', Lookup.Looked);
    end;

    [Test]
    procedure LongEnumNameThroughATemporaryCopy()
    var
        AllObj: Record AllObj;
        Temp: Record AllObj temporary;
    begin
        AllObj.Get(AllObj."Object Type"::Enum, 50102);
        Temp := AllObj;
        Temp.Insert();
        Temp.FindFirst();
        Check('Long Enum ABCDEFGHIJ KLMNOPQRS', Temp."Object Name");
    end;

    [Test]
    procedure ShortEnumCaptionUnchanged()
    var
        AllObj: Record AllObjWithCaption;
    begin
        AllObj.Get(AllObj."Object Type"::Enum, 50103);
        Check('A declared caption that is longer than thirty characters', AllObj."Object Caption");
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1> actual <%2>', Expected, Actual);
    end;
}
