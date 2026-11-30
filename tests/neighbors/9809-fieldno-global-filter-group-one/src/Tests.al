table 97920 "FNN Row" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { Caption = 'Quantity'; } } keys { key(PK; No) { } } }
table 97921 "FNN Row Two" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97922 "FNN Row Three" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97923 "FNN Row Four" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }

codeunit 97924 "FNN Tests"
{
    Subtype = Test;

    [Test]
    procedure FieldNo_FreshVariable_OtherHoldsGroup1()
    var R: Record "FNN Row"; Other: Record "FNN Row";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if Other.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure TableName_FreshVariable_OtherHoldsGroup1()
    var R: Record "FNN Row Two"; Other: Record "FNN Row Two";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if Other.TableName() <> 'FNN Row Two' then Error('TableName');
    end;

    [Test]
    procedure FieldCaption_FreshVariable_OtherHoldsGroup1()
    var R: Record "FNN Row Three"; Other: Record "FNN Row Three";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if Other.FieldCaption(Qty) <> 'Qty' then Error('FieldCaption');
    end;

    [Test]
    procedure Count_FreshVariable_OtherHoldsGroup1()
    var R: Record "FNN Row Four"; Other: Record "FNN Row Four";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if Other.Count() <> 0 then Error('Count');
    end;
}
