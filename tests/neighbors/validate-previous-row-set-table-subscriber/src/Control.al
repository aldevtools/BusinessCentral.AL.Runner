codeunit 69855 "Pair Field Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"REC SetTable Pair Row", 'OnBeforeValidateEvent', 'Units', false, false)]
    local procedure BeforeUnits(var Rec: Record "REC SetTable Pair Row"; var xRec: Record "REC SetTable Pair Row"; CurrFieldNo: Integer)
    begin
        Rec.SequenceNo += 1;
    end;
}

table 69857 "REC SetTable Pair Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; GroupKey; Code[10]) { }
        field(3; SequenceNo; Integer) { }
        field(4; Units; Integer)
        {
            trigger OnValidate()
            begin
                Observe(Rec, xRec);
            end;
        }
    }

    keys
    {
        key(PK; Id, GroupKey) { Clustered = true; }
    }

    procedure Observe(Current: Record "REC SetTable Pair Row"; Previous: Record "REC SetTable Pair Row")
    var
        Ref: RecordRef;
        Target: Record "REC SetTable Pair Row";
    begin
        Ref.GetTable(Current);
        Ref.SetTable(Target);
        if Target.Units <> 23 then
            Error('Current value was lost.');
        Ref.GetTable(Previous);
        Ref.SetTable(Target);
        if Target.Units <> 12 then
            Error('Previous value was lost.');
        SequenceNo := 9;
    end;
}

codeunit 72213 "Pair Guard Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FindLastWithSubscriber()
    var
        Row: Record "REC SetTable Pair Row";
    begin
        Row.DeleteAll();
        Row.Id := 4;
        Row.GroupKey := 'A';
        Row.Units := 12;
        Row.Insert();
        Row.FindLast();
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        if Row.SequenceNo <> 9 then
            Error('Validation did not complete.');
    end;

    [Test]
    procedure FindEqualWithSubscriber()
    var
        Row: Record "REC SetTable Pair Row";
    begin
        Row.DeleteAll();
        Row.Id := 4;
        Row.GroupKey := 'A';
        Row.Units := 12;
        Row.Insert();
        Row.Find('=');
        Row.SetRange(GroupKey, 'A');
        Row.Validate(Units, 23);
        if Row.SequenceNo <> 9 then
            Error('Validation did not complete.');
    end;
}
