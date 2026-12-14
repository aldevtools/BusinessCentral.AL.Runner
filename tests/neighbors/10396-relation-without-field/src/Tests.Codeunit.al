// Field.RelationTableNo and RelationFieldNo of a TableRelation that names a table and no field (issue 10396), one test per shape.
codeunit 50150 "NB RWF Tests"
{
    Subtype = Test;

    local procedure Check(TableNo: Integer; FieldNo: Integer; RelTable: Integer; RelField: Integer)
    var
        F: Record Field;
    begin
        F.Get(TableNo, FieldNo);
        if (F.RelationTableNo <> RelTable) or (F.RelationFieldNo <> RelField) then
            Error('got %1/%2, expected %3/%4', F.RelationTableNo, F.RelationFieldNo, RelTable, RelField);
    end;

    // Main's answer, the same on both; first, so that no refused test of main runs before them.
    [Test]
    procedure Control_OwnTable()
    begin
        Check(Database::"NB RWF Parcel", 10, Database::"NB RWF Box", 0);
    end;

    [Test]
    procedure Control_VendorNamed()
    begin
        Check(Database::"NB RWF Parcel", 14, Database::Vendor, 1);
    end;

    [Test]
    procedure Control_ObsoleteTableOfTheSameApp()
    begin
        Check(Database::"NB RWF Parcel", 30, Database::"NB RWF Old Box", 0);
    end;

    [Test]
    procedure Control_GuidOntoUser()
    begin
        Check(Database::"NB RWF Parcel", 32, Database::User, 0);
    end;

    [Test]
    procedure Control_Conditional()
    begin
        Check(Database::"NB RWF Parcel", 31, 0, 0);
    end;

    // The shapes of the report on issue 10396.
    [Test]
    procedure Report_CodeToVendor()
    begin
        Check(Database::"NB RWF Parcel", 11, Database::Vendor, 0);
    end;

    [Test]
    procedure Report_Code10ToCurrency()
    begin
        Check(Database::"NB RWF Parcel", 12, Database::Currency, 0);
    end;

    [Test]
    procedure Report_IntegerToDimensionSetEntry()
    begin
        Check(Database::"NB RWF Parcel", 13, Database::"Dimension Set Entry", 0);
    end;

    // The Base Application fields of the first post.
    [Test]
    procedure BaseApp_DimensionValueDimensionCode()
    begin
        Check(Database::"Dimension Value", 1, Database::Dimension, 0);
    end;

    [Test]
    procedure BaseApp_SalesInvoiceHeaderDimensionSetID()
    begin
        Check(Database::"Sales Invoice Header", 480, Database::"Dimension Set Entry", 0);
    end;

    [Test]
    procedure BaseApp_SalesInvoiceHeaderShipToPostCode()
    begin
        Check(Database::"Sales Invoice Header", 91, Database::"Post Code", 0);
    end;

    // Taken from the rule.
    [Test]
    procedure Rule_ExtensionFieldOnOtherAppsTable()
    begin
        Check(Database::"NBO Shelf", 50120, Database::Vendor, 0);
    end;

    [Test]
    procedure Rule_ExtensionFieldOntoTheOtherApp()
    begin
        Check(Database::"NBO Shelf", 50121, Database::"NBO Bin", 0);
    end;

    [Test]
    procedure Rule_FlowFilterFieldWhereTwoKeys()
    begin
        Check(Database::"NB RWF Parcel", 33, Database::"Dimension Value", 0);
    end;

    // Not measured: refused on both.
    [Test]
    procedure Refused_GuidSource()
    begin
        Check(Database::"NB RWF Parcel", 20, Database::"NB RWF Box", 0);
    end;

    [Test]
    procedure Refused_OptionSource()
    begin
        Check(Database::"NB RWF Parcel", 21, Database::"NB RWF Box", 0);
    end;

    [Test]
    procedure Refused_BigIntegerSource()
    begin
        Check(Database::"NB RWF Parcel", 22, Database::"Dimension Set Entry", 0);
    end;

    [Test]
    procedure Refused_TwoWheres()
    begin
        Check(Database::"NB RWF Parcel", 23, Database::Vendor, 0);
    end;

    [Test]
    procedure Refused_ObsoleteField()
    begin
        Check(Database::"NB RWF Parcel", 24, Database::Vendor, 0);
    end;

    [Test]
    procedure Refused_DisabledField()
    begin
        Check(Database::"NB RWF Parcel", 25, Database::Vendor, 0);
    end;

    [Test]
    procedure Refused_OwnTable()
    begin
        Check(Database::"NB RWF Parcel", 26, Database::"NB RWF Parcel", 0);
    end;

    [Test]
    procedure Refused_ObsoleteRelatedTableOfAnotherApp()
    begin
        Check(Database::"NB RWF Parcel", 27, Database::"NBO Old Bin", 0);
    end;

    [Test]
    procedure Refused_InternalRelatedTableOfAnotherApp()
    begin
        Check(Database::"NB RWF Parcel", 28, Database::"NBO Hidden Bin", 0);
    end;

    [Test]
    procedure Refused_TemporaryRelatedTable()
    begin
        Check(Database::"NB RWF Parcel", 29, Database::"NBO Buffer Bin", 0);
    end;

    [Test]
    procedure Refused_ObsoleteSourceTableOfAnotherApp()
    begin
        Check(Database::"NBO Old Shelf", 50122, Database::Vendor, 0);
    end;

    [Test]
    procedure Refused_ModifyGivesARelation()
    begin
        Check(Database::"NBO Shelf", 2, Database::"NB RWF Box", 0);
    end;

    [Test]
    procedure Refused_ModifyAddsToARelation()
    begin
        Check(Database::"NBO Shelf", 3, Database::"NBO Bin", 0);
    end;
}
