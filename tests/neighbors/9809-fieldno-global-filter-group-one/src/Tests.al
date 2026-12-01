table 97920 "FNN Row" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { Caption = 'Quantity'; } } keys { key(PK; No) { } } }
table 97921 "FNN Row Two" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97922 "FNN Row Three" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97923 "FNN Row Four" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97925 "FNN Row Five" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97926 "FNN Row Six" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97927 "FNN Row Seven" { fields { field(1; No; Integer) { } field(2; Qty; Integer) { } } keys { key(PK; No) { } } }
table 97928 "FNN Row Eight" { fields { field(1; No; Integer) { } field(2; Name; Text[20]) { } } keys { key(PK; No) { } } }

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
    procedure TableCaption_FreshVariable_OtherHoldsGroup1()
    var R: Record "FNN Row Five"; Other: Record "FNN Row Five";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if Other.TableCaption() <> 'FNN Row Five' then Error('TableCaption');
    end;

    [Test]
    procedure FieldName_FreshVariable_OtherHoldsGroup1()
    var R: Record "FNN Row Six"; Other: Record "FNN Row Six";
    begin
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
        if Other.FieldName(Qty) <> 'Qty' then Error('FieldName');
    end;

    [Test]
    procedure FieldNo_FreshVariable_SetRangeAndKeyFilterInGroup1()
    var R: Record "FNN Row Seven"; Other: Record "FNN Row Seven";
    begin
        R.FilterGroup(1);
        R.SetRange(Qty, 3, 5);
        R.SetRange(No, 1, 9);
        R.FilterGroup(0);
        if Other.FieldNo(Qty) <> 2 then Error('FieldNo');
    end;

    [Test]
    procedure FieldNo_FreshVariable_TextFilterInGroup1()
    var R: Record "FNN Row Eight"; Other: Record "FNN Row Eight";
    begin
        R.FilterGroup(1);
        R.SetFilter(Name, 'A*');
        R.FilterGroup(0);
        if Other.FieldNo(Name) <> 2 then Error('FieldNo');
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
