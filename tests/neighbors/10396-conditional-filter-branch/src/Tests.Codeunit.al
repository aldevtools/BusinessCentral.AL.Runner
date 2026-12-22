// Field.RelationTableNo and RelationFieldNo of a TableRelation with one `if` branch, a filter condition and no else (issue 10396).
codeunit 50150 "NB CFB Tests"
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

    // The same on both: a relation that is not conditional, and conditional ones that main reads right.

    [Test]
    procedure Control_Plain()
    begin
        Check(Database::"NB CFB Parcel", 5, Database::"NB CFB Shelf", 1);
    end;

    [Test]
    procedure Control_WhereFilter()
    begin
        Check(Database::"NB CFB Parcel", 6, Database::"NB CFB Shelf", 1);
    end;

    [Test]
    procedure Control_ConstBranch()
    begin
        Check(Database::"NB CFB Parcel", 7, 0, 0);
    end;

    [Test]
    procedure Control_FilterElse()
    begin
        Check(Database::"NB CFB Parcel", 8, 0, 0);
    end;

    // The same on both: the branch still decides what a value may be, and which table FieldRef.Relation gives.
    [Test]
    procedure Control_ValidateUsesTheBranch()
    var
        Shelf: Record "NB CFB Shelf";
        Parcel: Record "NB CFB Parcel";
    begin
        Shelf."Code" := 'S1';
        Shelf.Insert();
        Parcel.Kind := Parcel.Kind::B;
        Parcel.Validate(FilterBranch, 'S1');
        asserterror Parcel.Validate(FilterBranch, 'S2');
        Parcel.Kind := Parcel.Kind::C;
        Parcel.Validate(FilterBranch, 'S2');
    end;

    [Test]
    procedure Control_FieldRefRelation()
    var
        Parcel: Record "NB CFB Parcel";
        RecRef: RecordRef;
    begin
        Parcel.Kind := Parcel.Kind::B;
        RecRef.GetTable(Parcel);
        if RecRef.Field(Parcel.FieldNo(FilterBranch)).Relation() <> Database::"NB CFB Shelf" then
            Error('got %1', RecRef.Field(Parcel.FieldNo(FilterBranch)).Relation());
    end;

    // The same on both: Table Relations Metadata lists the branch with its condition.
    [Test]
    procedure Control_TableRelationsMetadata()
    var
        Relations: Record "Table Relations Metadata";
        Parcel: Record "NB CFB Parcel";
    begin
        Relations.SetRange("Table ID", Database::"NB CFB Parcel");
        Relations.SetRange("Field No.", Parcel.FieldNo(FilterBranch));
        Relations.FindFirst();
        if (Relations.Count() <> 1) or (Relations."Related Table ID" <> Database::"NB CFB Shelf") or (Relations."Condition Field No." <> Parcel.FieldNo(Kind)) then
            Error('got %1 rows, %2, %3', Relations.Count(), Relations."Related Table ID", Relations."Condition Field No.");
    end;

    // Main gives the related table and the named field; corpus PR 2287 reads 0/0.

    [Test]
    procedure Measured_FilterBranch()
    begin
        Check(Database::"NB CFB Parcel", 10, 0, 0);
    end;

    [Test]
    procedure Measured_FilterNotBlank()
    begin
        Check(Database::"NB CFB Parcel", 11, 0, 0);
    end;

    [Test]
    procedure Measured_FilterNamed()
    begin
        Check(Database::"NB CFB Parcel", 12, 0, 0);
    end;

    [Test]
    procedure Measured_FilterNamedWhere()
    begin
        Check(Database::"NB CFB Parcel", 13, 0, 0);
    end;

    [Test]
    procedure Measured_ConstAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 14, 0, 0);
    end;

    [Test]
    procedure Measured_TwoFilters()
    begin
        Check(Database::"NB CFB Parcel", 15, 0, 0);
    end;

    [Test]
    procedure Measured_BaseApp_SalesLineUnitOfMeasure()
    var
        Row: Record "Sales Line";
    begin
        Check(Database::"Sales Line", Row.FieldNo("Unit of Measure"), 0, 0);
    end;

    [Test]
    procedure Measured_BaseApp_GLSetupApplyJnlBatchName()
    var
        Row: Record "General Ledger Setup";
    begin
        Check(Database::"General Ledger Setup", Row.FieldNo("Apply Jnl. Batch Name"), 0, 0);
    end;

    [Test]
    procedure Measured_BaseApp_ObjectTranslationObjectID()
    var
        Row: Record "Object Translation";
    begin
        Check(Database::"Object Translation", Row.FieldNo("Object ID"), 0, 0);
    end;

    [Test]
    procedure Measured_FilterOnRelationTableNo()
    var
        F: Record Field;
    begin
        F.SetRange(TableNo, Database::"NB CFB Parcel");
        F.SetRange("No.", 10, 15);
        F.SetFilter(RelationTableNo, '<>0');
        if not F.IsEmpty() then
            Error('%1 fields', F.Count());
    end;

    // Corpus PR 2324 reads 0/0.

    [Test]
    procedure Measured_FlowFilterSource()
    begin
        Check(Database::"NB CFB Parcel", 16, 0, 0);
    end;

    [Test]
    procedure Measured_ExtensionField()
    begin
        Check(Database::"NB CFB Parcel", 50102, 0, 0);
    end;

    [Test]
    procedure Measured_ModifyOfAFieldWithoutARelation()
    begin
        Check(Database::"NB CFB Parcel", 17, 0, 0);
    end;

    [Test]
    procedure Measured_ExtensionFieldOfAnotherApp()
    begin
        Check(Database::"Item Category", 50103, 0, 0);
    end;

    [Test]
    procedure Measured_BranchWithAFilterInItsWhere()
    begin
        Check(Database::"NB CFB Parcel", 18, 0, 0);
    end;

    // A const() condition that the runtime does not apply.
    [Test]
    procedure Measured_ConstOnABlankMember()
    begin
        Check(Database::"NB CFB Parcel", 21, 0, 0);
    end;

    [Test]
    procedure Measured_ConstOnADateTime()
    begin
        Check(Database::"NB CFB Parcel", 22, 0, 0);
    end;

    // Applied_*: one const() the runtime applies, 0/0 as on main (corpus PR 2370, FieldTable_ConstKinds). Unmeasured_*: a Decimal const()
    // beside a filter, which the cells have only with 0, keeps main's answer, a refusal of RelationFieldNo; 0/0 is what BC gives every other conditional relation.

    [Test]
    procedure Applied_ConstBlankFirst()
    begin
        Check(Database::"NB CFB Parcel", 30, 0, 0);
    end;

    [Test]
    procedure Applied_ConstEnum()
    begin
        Check(Database::"NB CFB Parcel", 31, 0, 0);
    end;

    [Test]
    procedure Applied_ConstBoolean()
    begin
        Check(Database::"NB CFB Parcel", 32, 0, 0);
    end;

    [Test]
    procedure Applied_ConstCode()
    begin
        Check(Database::"NB CFB Parcel", 33, 0, 0);
    end;

    [Test]
    procedure Applied_ConstText()
    begin
        Check(Database::"NB CFB Parcel", 34, 0, 0);
    end;

    [Test]
    procedure Measured_CodeConstAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 35, 0, 0);
    end;

    [Test]
    procedure Measured_ThreeFilters()
    begin
        Check(Database::"NB CFB Parcel", 36, 0, 0);
    end;

    [Test]
    procedure Measured_EnumConstAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 37, 0, 0);
    end;

    [Test]
    procedure Measured_ConstAndTwoFilters()
    begin
        Check(Database::"NB CFB Parcel", 38, 0, 0);
    end;

    [Test]
    procedure Measured_FourFilters()
    begin
        Check(Database::"NB CFB Parcel", 39, 0, 0);
    end;

    [Test]
    procedure Measured_BooleanConstAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 40, 0, 0);
    end;

    [Test]
    procedure Measured_TextConstAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 41, 0, 0);
    end;

    [Test]
    procedure Measured_BlankFirstConstAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 42, 0, 0);
    end;

    [Test]
    procedure Measured_CodeBlankAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 43, 0, 0);
    end;

    [Test]
    procedure Measured_EnumBlankFirstAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 44, 0, 0);
    end;

    [Test]
    procedure Measured_EnumBlankLaterAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 45, 0, 0);
    end;

    [Test]
    procedure Measured_OptionBlankLaterAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 46, 0, 0);
    end;

    [Test]
    procedure Measured_BooleanFalseAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 47, 0, 0);
    end;

    [Test]
    procedure Measured_TextBlankAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 48, 0, 0);
    end;

    [Test]
    procedure Measured_DateTimeAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 49, 0, 0);
    end;

    [Test]
    procedure Measured_IntegerZeroAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 50, 0, 0);
    end;

    [Test]
    procedure Measured_IntegerFiveAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 51, 0, 0);
    end;

    [Test]
    procedure Measured_FilterThenCode()
    begin
        Check(Database::"NB CFB Parcel", 52, 0, 0);
    end;

    [Test]
    procedure Measured_TwoConstsAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 53, 0, 0);
    end;

    [Test]
    procedure Unmeasured_DecimalAndFilter()
    begin
        Check(Database::"NB CFB Parcel", 54, 0, 0);
    end;
}
