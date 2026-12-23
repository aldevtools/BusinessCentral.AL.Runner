codeunit 50109 "TR Rename Tests"
{
    Subtype = Test;

    [Test]
    procedure EmptyReferencingTableRenames()
    var
        Target: Record "TR Target A";
    begin
        Target.Code := 'OLD';
        Target.Insert();
        Target.Rename('NEW');
        if not Target.Get('NEW') then
            Error('not renamed');
    end;

    [Test]
    procedure ReferencingRowRefuses()
    var
        Target: Record "TR Target A";
        Host: Record "TR Host";
    begin
        Target.Code := 'OLD';
        Target.Insert();
        Host.Id := 1;
        Host.Ref := 'OLD';
        Host.Insert();
        Target.Rename('NEW');
    end;

    [Test]
    procedure RowInsertedByTriggerRefuses()
    var
        Target: Record "TR Trigger Target";
    begin
        Target.Code := 'OLD';
        Target.Insert();
        Target.Rename('NEW');
    end;

    [Test]
    procedure FieldRowOtherColumnReads()
    var
        FieldRec: Record "Field";
    begin
        FieldRec.Get(Database::"TR Host", 3);
        if FieldRec.FieldName <> 'Ref' then
            Error('name %1', FieldRec.FieldName);
    end;

    [Test]
    procedure FieldRowRelationColumnRefuses()
    var
        FieldRec: Record "Field";
    begin
        FieldRec.Get(Database::"TR Host", 3);
        if FieldRec.RelationTableNo = 0 then;
    end;
}
