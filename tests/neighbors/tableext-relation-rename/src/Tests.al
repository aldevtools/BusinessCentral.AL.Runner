codeunit 50109 "TR Rename Tests"
{
    Subtype = Test;

    [Test]
    procedure EmptyReferencingTableRenames()
    var
        Target: Record "TR Target B";
        Host: Record "TR Host";
    begin
        Host.DeleteAll();
        Target.DeleteAll();
        Target.Code := 'OLD';
        Target.Insert();
        Target.Rename('NEW');
        if not Target.Get('NEW') then
            Error('not renamed');
    end;

    [Test]
    procedure FieldRowOtherColumnReads()
    var
        FieldRec: Record "Field";
    begin
        FieldRec.Get(Database::"TR Host", 4);
        if FieldRec.FieldName <> 'Named' then
            Error('name %1', FieldRec.FieldName);
    end;

    [Test]
    procedure ReferencingRowRefuses()
    var
        Target: Record "TR Target B";
        Host: Record "TR Host";
    begin
        Host.DeleteAll();
        Target.DeleteAll();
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
        Host: Record "TR Trigger Host";
    begin
        Host.DeleteAll();
        Target.DeleteAll();
        Target.Code := 'OLD';
        Target.Insert();
        Target.Rename('NEW');
    end;

    [Test]
    procedure FieldRowRelationColumnRefuses()
    var
        FieldRec: Record "Field";
    begin
        FieldRec.Get(Database::"TR Host", 4);
        if FieldRec.RelationTableNo = 0 then;
    end;
}
