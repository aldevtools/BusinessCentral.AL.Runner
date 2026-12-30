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
    }
    keys
    {
        key(PK; Id) { }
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
    procedure FlowFieldSetBeforeStoredField()
    var
        Head: Record "NB FO Head";
    begin
        Head.SetFilter(Total, '1');
        Head.SetRange(Name, 'a');
        Error('%1', Head.GetFilters());
    end;
}
