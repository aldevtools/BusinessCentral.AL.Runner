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

    // Main's answer for a declaration with a fact no cell has, in a shape main served: the same on both.
    [Test]
    procedure Control_UnreadWhere()
    begin
        Check(Database::"NB RWF Parcel", 37, Database::"NB RWF Box", 0);
    end;

    [Test]
    procedure Control_TwoWheresOneUnread()
    begin
        Check(Database::"NB RWF Parcel", 38, Database::"NB RWF Box", 0);
    end;

    [Test]
    procedure Control_ModifyOfTheSameApp()
    begin
        Check(Database::"NB RWF Own Shelf", 3, Database::"NB RWF Box", 0);
    end;

    [Test]
    procedure Control_ModifyOfADependentApp()
    begin
        Check(Database::"NBO Shelf", 5, Database::"NBO Bin", 0);
    end;

    // The other columns of a row whose RelationFieldNo the rule answers: main's clean pass, and no entry in differences.tsv, so a
    // flag on one of them is a difference.
    [Test]
    procedure Clean_RelationTableNo()
    var
        F: Record Field;
    begin
        F.Get(Database::"NB RWF Parcel", 11);
        if F.RelationTableNo <> Database::Vendor then
            Error('got %1', F.RelationTableNo);
    end;

    [Test]
    procedure Clean_FieldName()
    var
        F: Record Field;
    begin
        F.Get(Database::"NB RWF Parcel", 11);
        if F.FieldName <> 'Vendor' then
            Error('got %1', F.FieldName);
    end;

    [Test]
    procedure Clean_FindSetOnRelationTableNo()
    var
        F: Record Field;
        Names: Text;
    begin
        F.SetRange(TableNo, Database::"NB RWF Parcel");
        F.SetRange(RelationTableNo, Database::Currency);
        if F.FindSet() then
            repeat
                Names += F.FieldName;
            until F.Next() = 0;
        if (Names <> 'Currency') or (F.Count() <> 1) then
            Error('got %1', Names);
    end;

    [Test]
    procedure Clean_FieldNameOfACopy()
    var
        F: Record Field;
        TempField: Record Field temporary;
    begin
        F.Get(Database::"NB RWF Parcel", 11);
        TempField.TransferFields(F, true);
        TempField.Insert();
        TempField.FindFirst();
        if TempField.FieldName <> 'Vendor' then
            Error('got %1', TempField.FieldName);
    end;

    // Ways to RelationFieldNo other than a read after a Get.
    [Test]
    procedure Value_Filter()
    var
        F: Record Field;
    begin
        F.SetRange(TableNo, Database::"NB RWF Parcel");
        F.SetRange("No.", 11);
        F.SetRange(RelationFieldNo, 0);
        if F.Count() <> 1 then
            Error('got %1', F.Count());
    end;

    [Test]
    procedure Value_FilterOnACopy()
    var
        F: Record Field;
        TempField: Record Field temporary;
    begin
        F.Get(Database::"NB RWF Parcel", 11);
        TempField := F;
        TempField.Insert();
        TempField.SetRange(RelationFieldNo, 0);
        if TempField.IsEmpty() then
            Error('no row');
    end;

    [Test]
    procedure Value_ReadOfACopy()
    var
        F: Record Field;
        TempField: Record Field temporary;
    begin
        F.Get(Database::"NB RWF Parcel", 11);
        TempField.TransferFields(F, true);
        if TempField.RelationFieldNo <> 0 then
            Error('got %1', TempField.RelationFieldNo);
    end;

    // The mark goes with the value, not with a temporary row's key (review of PR 10861, round 3). A zero AL wrote under the
    // key of a field whose relation names no field: main's clean pass.
    [Test]
    procedure Mark_WrittenZeroUnderTheKey()
    var
        TempField: Record Field temporary;
    begin
        TempField.TableNo := Database::"NB RWF Parcel";
        TempField."No." := 11;
        TempField.RelationFieldNo := 0;
        TempField.Insert();
        TempField.Get(Database::"NB RWF Parcel", 11);
        if TempField.RelationFieldNo <> 0 then
            Error('got %1', TempField.RelationFieldNo);
    end;

    // A copy of the row under another key keeps the platform's value.
    [Test]
    procedure Mark_CopyUnderAnotherKey()
    var
        F: Record Field;
        TempField: Record Field temporary;
    begin
        F.Get(Database::"NB RWF Parcel", 11);
        TempField := F;
        TempField."No." := 9999;
        TempField.Insert();
        TempField.Get(Database::"NB RWF Parcel", 9999);
        if TempField.RelationFieldNo <> 0 then
            Error('got %1', TempField.RelationFieldNo);
    end;

    // A scan whose filters on the key (TableNo, No.) leave the copied row out reads only the row AL wrote: the store looks at
    // the rows from the key (Parcel, 9999) on, so the copied row's RelationFieldNo is never tested.
    [Test]
    procedure Mark_ScanExcludesCopiedRow()
    var
        F: Record Field;
        TempField: Record Field temporary;
    begin
        F.Get(Database::"NB RWF Parcel", 11);
        TempField := F;
        TempField.Insert();
        TempField.Init();
        TempField.TableNo := Database::"NB RWF Parcel";
        TempField."No." := 9999;
        TempField.Insert();
        TempField.SetRange(TableNo, Database::"NB RWF Parcel");
        TempField.SetRange("No.", 9999);
        TempField.SetRange(RelationFieldNo, 0);
        if TempField.IsEmpty() then
            Error('no row');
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

    // An extension field onto a Public table of the extension's own app (corpus PR 2291).
    [Test]
    procedure Rule_ExtensionFieldOntoItsOwnApp()
    begin
        Check(Database::"NBO Shelf", 50123, Database::"NB RWF Box", 0);
    end;

    [Test]
    procedure Rule_FlowFilterFieldWhereTwoKeys()
    begin
        Check(Database::"NB RWF Parcel", 33, Database::"Dimension Value", 0);
    end;

    // Main refused RelationFieldNo of these; corpus PR 2287 has a cell for each fact.
    [Test]
    procedure Shape_GuidSource()
    begin
        Check(Database::"NB RWF Parcel", 20, Database::"NB RWF Box", 0);
    end;

    [Test]
    procedure Shape_OptionSource()
    begin
        Check(Database::"NB RWF Parcel", 21, Database::"NB RWF Box", 0);
    end;

    [Test]
    procedure Shape_BigIntegerSource()
    begin
        Check(Database::"NB RWF Parcel", 22, Database::"Dimension Set Entry", 0);
    end;

    [Test]
    procedure Shape_TwoWheres()
    begin
        Check(Database::"NB RWF Parcel", 23, Database::Vendor, 0);
    end;

    [Test]
    procedure Shape_ObsoleteField()
    begin
        Check(Database::"NB RWF Parcel", 24, Database::Vendor, 0);
    end;

    [Test]
    procedure Shape_DisabledField()
    begin
        Check(Database::"NB RWF Parcel", 25, Database::Vendor, 0);
    end;

    [Test]
    procedure Shape_OwnTable()
    begin
        Check(Database::"NB RWF Parcel", 26, Database::"NB RWF Parcel", 0);
    end;

    [Test]
    procedure Shape_ObsoleteRelatedTableOfAnotherApp()
    begin
        Check(Database::"NB RWF Parcel", 27, Database::"NBO Old Bin", 0);
    end;

    [Test]
    procedure Shape_TemporaryRelatedTable()
    begin
        Check(Database::"NB RWF Parcel", 29, Database::"NBO Buffer Bin", 0);
    end;

    [Test]
    procedure Shape_ObsoleteSourceTableOfAnotherApp()
    begin
        Check(Database::"NBO Old Shelf", 50122, Database::Vendor, 0);
    end;

    [Test]
    procedure Shape_ModifyGivesARelation()
    begin
        Check(Database::"NBO Shelf", 2, Database::"NB RWF Box", 0);
    end;

    [Test]
    procedure Shape_ModifyAddsToARelation()
    begin
        Check(Database::"NBO Shelf", 3, Database::"NBO Bin", 0);
    end;

    [Test]
    procedure Shape_ObsoleteTableOfTheSameAppOtherLength()
    begin
        Check(Database::"NB RWF Parcel", 34, Database::"NB RWF Old Box", 0);
    end;

    [Test]
    procedure Shape_UnreadWhereOtherLength()
    begin
        Check(Database::"NB RWF Parcel", 35, Database::"NB RWF Box", 0);
    end;

    [Test]
    procedure Shape_TwoWheresOneUnreadOtherLength()
    begin
        Check(Database::"NB RWF Parcel", 36, Database::"NB RWF Box", 0);
    end;

    [Test]
    procedure Shape_ModifyOfTheSameAppOtherLength()
    begin
        Check(Database::"NB RWF Own Shelf", 2, Database::"NB RWF Box", 0);
    end;

    [Test]
    procedure Shape_ModifyOfADependentAppOtherLength()
    begin
        Check(Database::"NBO Shelf", 4, Database::"NBO Bin", 0);
    end;

    [Test]
    procedure Shape_ModifyAddsACondition()
    begin
        Check(Database::"NBO Shelf", 6, Database::"NBO Bin", 0);
    end;

    // Read by corpus PR 2324.
    [Test]
    procedure Shape_MediaSetSource()
    begin
        Check(Database::"NB RWF Parcel", 39, Database::"NB RWF Box", 0);
    end;

    [Test]
    procedure Shape_ModifyAddsAWhere()
    begin
        Check(Database::"NB RWF Own Shelf", 4, Database::Vendor, 0);
    end;

    [Test]
    procedure Shape_RemovedSourceTableOntoAnotherApp()
    begin
        Check(50112, 2, Database::Vendor, 0);
    end;

    // No cell: refused on both.
    [Test]
    procedure Refused_InternalRelatedTableOfAnotherApp()
    begin
        Check(Database::"NB RWF Parcel", 28, Database::"NBO Hidden Bin", 0);
    end;

    // The source and related tables are in different apps, and the related one, of the extension's app, is not Public.
    [Test]
    procedure Refused_InternalRelatedTableOfTheExtensionsApp()
    begin
        Check(Database::"NBO Shelf", 50124, Database::"NB RWF Hidden Box", 0);
    end;

    [Test]
    procedure Refused_CrmTableOfBaseApplication()
    begin
        Check(Database::"NB RWF Parcel", 41, Database::"CRM Account", 0);
    end;

    [Test]
    procedure Refused_ModifyWithAWhere()
    begin
        Check(Database::"NBO Shelf", 7, Database::"NB RWF Box", 0);
    end;

    // A base relation that names a field, then a modify() relation that ends in a condition: the row is refused on both
    // (the measured cell, Shape_ModifyAddsACondition, names no field).
    [Test]
    procedure Refused_ModifyAddsAConditionToKeyField()
    begin
        Check(Database::"NBO Shelf", 8, Database::"NBO Bin", 1);
    end;

    [Test]
    procedure Refused_ModifyAddsAConditionToOtherField()
    begin
        Check(Database::"NBO Shelf", 9, Database::"NBO Bin", 3);
    end;

    // Both give Vendor for RelationTableNo, and refuse RelationFieldNo; Business Central gives 0 and 0 (a change of its own).
    [Test]
    procedure Refused_OneFilterBranch()
    var
        F: Record Field;
    begin
        F.Get(Database::"NB RWF Parcel", 40);
        if F.RelationFieldNo <> 0 then
            Error('got %1', F.RelationFieldNo);
    end;

    // A conditional modify() over a PendingMove field, and over a related table of an external TableType: only RelationTableNo
    // is read. Main refuses the row; so does the branch (review of PR 10861, round 3, HIGH 1).
    [Test]
    procedure Refused_PendingMoveFieldThenConditionTableNo()
    var
        F: Record Field;
    begin
        F.Get(Database::"NBO Shelf", 10);
        if F.RelationTableNo <> Database::"NBO Bin" then
            Error('got %1', F.RelationTableNo);
    end;

    [Test]
    procedure Refused_CrmTargetThenConditionTableNo()
    var
        F: Record Field;
    begin
        F.Get(Database::"NBO Shelf", 11);
        if F.RelationTableNo <> Database::"NBO Crm Bin" then
            Error('got %1', F.RelationTableNo);
    end;

    // A where() is held only as a family lists its token: four filter conditions onto another app's table, and two field
    // conditions within one app, keep main's answer (review of PR 10861, round 5, HIGH 1).
    [Test]
    procedure Shape_FourFilterWheresOntoAnotherApp()
    begin
        Check(Database::"NB RWF Parcel", 42, Database::Vendor, 0);
    end;

    [Test]
    procedure Shape_TwoFieldWheresWithinOneApp()
    begin
        Check(Database::"NB RWF Parcel", 43, Database::"NB RWF Box", 0);
    end;
}
