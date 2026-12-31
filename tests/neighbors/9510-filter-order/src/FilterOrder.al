table 77300 "NB FO Line"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
    }
    keys
    {
        key(PK; Id) { }
    }
}

table 77301 "NB FO Head"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; "Line Filter"; Integer) { FieldClass = FlowFilter; }
        field(3; Total; Decimal)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NB FO Line".Amount where(Id = field("Line Filter")));
        }
        field(4; Flag; Boolean) { }
        field(5; Name; Text[20]) { }
        field(6; Bare; Integer) { FieldClass = FlowField; }
        field(7; "Late Filter"; Integer) { FieldClass = FlowFilter; }
    }
    keys
    {
        key(PK; Id) { }
        key(ByName; Name) { }
    }
}

table 77305 "NB FO Keyed"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; A; Integer) { }
        field(3; B; Integer) { }
        field(4; Bare; Integer) { FieldClass = FlowField; }
    }
    keys
    {
        key(PK; Id) { }
        key(ByAB; A, B) { }
        key(ByA; A) { }
    }
}

tableextension 77303 "NB FO Head Ext" extends "NB FO Head"
{
    fields
    {
        field(77304; Extra; Integer) { }
    }
}

codeunit 77302 "NB FO Tests"
{
    Subtype = Test;

    [Test]
    procedure SystemFieldOtherThanSystemId()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetFilter(Total, '1');
        Head.SetFilter(SystemCreatedBy, '<>%1', Head.SystemCreatedBy);
        Head.SetRange(Name, 'a');
        Error('%1', Head.GetView(false));
    end;

    [Test]
    procedure MarkedOnlyFindError()
    var
        Head: Record "NB FO Head";
    begin
        Head.MarkedOnly(true);
        Head.FindFirst();
    end;

    [Test]
    procedure MarkedOnlyWithFilterFindError()
    var
        Head: Record "NB FO Head";
    begin
        Head.MarkedOnly(true);
        Head.SetRange(Name, 'a');
        Head.FindFirst();
    end;

    [Test]
    procedure FilterPageBuilderViewKeepsPositionOrder()
    var
        Head: Record "NB FO Head";
        Builder: FilterPageBuilder;
    begin
        Head.SetFilter(Total, '1');
        Head.SetRange(Name, 'a');
        Builder.AddRecord('Head', Head);
        Error('%1', Builder.GetView('Head', false));
    end;

    [Test]
    procedure StoredBooleanFalseNumericView()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetRange(Flag, false);
        Error('%1', Head.GetView(false));
    end;

    [Test]
    procedure BooleanNumericViewRoundTrip()
    var
        Head: Record "NB FO Head";
        Other: Record "NB FO Head";
    begin
        Head.SetRange(Flag, true);
        Other.SetView(Head.GetView(false));
        Error('%1', Other.GetFilters());
    end;

    [Test]
    procedure RecordRefBooleanNumericView()
    var
        Head: Record "NB FO Head";
        Ref: RecordRef;
    begin
        Head.SetRange(Flag, true);
        Ref.GetTable(Head);
        Error('%1', Ref.GetView(false));
    end;

    [Test]
    procedure RowVersionNextToStoredField()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetRange(Name, 'a');
        Head.SetFilter(SystemRowVersion, '>%1', 0);
        Error('%1 ## %2 ## %3', Head.GetFilters(), Head.GetView(true), Head.GetView(false));
    end;

    [Test]
    procedure RowVersionViewRoundTrip()
    var
        Head: Record "NB FO Head";
        Other: Record "NB FO Head";
        Numbers: Record "NB FO Head";
    begin
        Head.SetFilter(SystemRowVersion, '>%1', 5);
        Other.SetView(Head.GetView(true));
        Numbers.SetView(Head.GetView(false));
        Error('%1 ## %2', Other.GetFilter(SystemRowVersion), Numbers.GetFilter(SystemRowVersion));
    end;

    [Test]
    procedure FilterPageBuilderKeepsRowVersionName()
    var
        Head: Record "NB FO Head";
        Builder: FilterPageBuilder;
    begin
        Head.SetFilter(SystemRowVersion, '>%1', 5);
        Builder.AddRecord('Head', Head);
        Error('%1', Builder.GetView('Head', false));
    end;

    [Test]
    procedure FormulaLessFlowFieldWithFlowFilter()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetFilter(Bare, '1');
        Head.SetFilter("Late Filter", '2');
        Error('%1', Head.GetFilters());
    end;

    [Test]
    procedure SystemModifiedAtWithExtensionField()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetFilter(SystemModifiedAt, '<>%1', 0DT);
        Head.SetRange(Extra, 1);
        Error('%1', Head.GetView(false));
    end;

    [Test]
    procedure UserNameFieldListsWithSystemFields()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetRange(SystemCreatedByUserName, 'x');
        Head.SetRange(Extra, 1);
        Error('%1', Head.GetFilters());
    end;

    // GetView(false) keeps main's number for a user-name field.
    [Test]
    procedure UserNameFieldViewNumbers()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetRange(SystemCreatedByUserName, 'x');
        Error('%1', Head.GetView(false));
    end;

    [Test]
    procedure FormulaLessFlowFieldFindError()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetFilter(Bare, '1');
        Head.SetRange(Name, 'a');
        Head.FindFirst();
    end;

    [Test]
    procedure FlowFieldSetBeforeStoredField()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetFilter(Total, '1');
        Head.SetRange(Name, 'a');
        Error('%1', Head.GetFilters());
    end;

    [Test]
    procedure BareFlowFieldFindFirst()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetFilter(Bare, '1');
        Head.FindFirst();
    end;

    [Test]
    procedure BareFlowFieldFindGreater()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetFilter(Bare, '1');
        Head.Find('>');
    end;

    // Not measured: a used result, a temporary record and `=` keep main's answer.
    [Test]
    procedure BareFlowFieldUsedResult()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetFilter(Bare, '1');
        if Head.FindFirst() then
            Error('found');
    end;

    [Test]
    procedure BareFlowFieldTemporaryFindSet()
    var
        Head: Record "NB FO Head" temporary;
    begin
        Head.SetFilter(Bare, '1');
        Head.FindSet();
    end;

    [Test]
    procedure BareFlowFieldFindEquals()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetFilter(Bare, '1');
        Head.Find('=');
    end;

    [Test]
    procedure BareFlowFieldMarkedOnlyFindSet()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetFilter(Bare, '1');
        Head.SetRange("Late Filter", 2);
        Head.MarkedOnly(true);
        Head.FindSet();
    end;

    [Test]
    procedure BareStoredFilterFindBefore()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetRange(Name, 'a');
        Head.SetRange(Bare, 1);
        Head.Find('<');
    end;

    [Test]
    procedure BareKeyValueFindFirst()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetRange(Bare, 1);
        Head.SetRange(Name, 'a');
        Head.SetRange(Id, 55);
        Head.FindFirst();
    end;

    [Test]
    procedure BareKeyRangeTextFindFirst()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetRange(Bare, 1);
        Head.SetFilter(Id, '55..55');
        Head.FindFirst();
    end;

    [Test]
    procedure BareMarkedRowFindFirst()
    var
        Head: Record "NB FO Head";
    begin
        Head.Id := 55;
        Head.Insert();
        Head.Mark(true);
        Head.SetRange(Bare, 1);
        Head.MarkedOnly(true);
        Head.FindFirst();
    end;

    // BC raises a .NET error for the next two: the answer of main stays.
    [Test]
    procedure BareMarkedRowFixedFindFirst()
    var
        Head: Record "NB FO Head";
    begin
        Head.Id := 55;
        Head.Insert();
        Head.Mark(true);
        Head.SetRange(Bare, 1);
        Head.SetRange(Id, 55);
        Head.MarkedOnly(true);
        Head.FindFirst();
    end;

    [Test]
    procedure BareFixedMatchingRowFindFirst()
    var
        Head: Record "NB FO Head";
    begin
        Head.Id := 55;
        Head.Insert();
        Head.SetRange(Bare, 1);
        Head.SetRange(Id, 55);
        Head.FindFirst();
    end;

    [Test]
    procedure BareKeyValueCurrentKeyFindEquals()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetCurrentKey(Name);
        Head.SetRange(Bare, 1);
        Head.Find('=');
    end;

    // Served: equal alternatives fix the record, different ones do not, and a sort on a field without a key names it.
    // Main's answer for range alternatives, a sort on a system field and a mark on a row the filters leave out.
    [Test]
    procedure BareDifferentAlternativesFindFirst()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetRange(Bare, 1);
        Head.SetFilter(Id, '55|56');
        Head.FindFirst();
    end;

    [Test]
    procedure BareRangeAlternativesFindFirst()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetRange(Bare, 1);
        Head.SetFilter(Id, '55..55|55..55');
        Head.FindFirst();
    end;

    [Test]
    procedure BareSystemFieldSortFindEquals()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetCurrentKey(SystemCreatedAt);
        Head.SetRange(Bare, 1);
        Head.Find('=');
    end;

    [Test]
    procedure BareKeyAlternativesCurrentKeyFindEquals()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetCurrentKey(Name);
        Head.SetRange(Bare, 1);
        Head.SetFilter(Id, '55|55');
        Head.Find('=');
    end;

    [Test]
    procedure BareKeylessSortFindEquals()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetCurrentKey(Flag);
        Head.SetRange(Bare, 1);
        Head.Find('=');
    end;

    [Test]
    procedure BareMarkedOutsideRowFindEquals()
    var
        Head: Record "NB FO Head";
    begin
        Head.Id := 55;
        Head.Insert();
        Head.Mark(true);
        Head.SetCurrentKey(Name);
        Head.SetRange(Name, 'S');
        Head.SetRange(Bare, 1);
        Head.MarkedOnly(true);
        Head.Find('=');
    end;

    // Not measured: a comparison text on a key field keeps main's answer. It stands before the two
    // tests that main refuses, so that main's run does not flag it.
    [Test]
    procedure BareKeyTextFilterFindFirst()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetRange(Bare, 1);
        Head.SetFilter(Id, '>%1', 5);
        Head.FindFirst();
    end;

    [Test]
    procedure BareKeyValueFindNotBefore()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetRange(Bare, 1);
        Head.SetRange(Id, 55);
        Head.Find('>=');
    end;

    [Test]
    procedure BareMarkedOnlyFindFromHere()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetRange(Bare, 1);
        Head.MarkedOnly(true);
        Head.Find('=>');
    end;

    // Main refuses a list with the pair.
    [Test]
    procedure BarePairFindEquals()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetRange(Total, 1);
        Head.SetRange("Late Filter", 2);
        Head.SetRange(Bare, 1);
        Head.Find('=');
    end;

    // Last: the runner stops here on both sides.
    [Test]
    procedure MarkedOnlyFindGreaterKeepsItsText()
    var
        Head: Record "NB FO Head";
    begin
        Head.MarkedOnly(true);
        Head.Find('=>');
    end;

    // Main refuses this list, so it stands behind every other test.
    [Test]
    procedure BareFlowFieldPairFindLast()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetFilter(Total, '1');
        Head.SetRange("Late Filter", 2);
        Head.SetFilter(Bare, '1');
        Head.FindLast();
    end;
}
