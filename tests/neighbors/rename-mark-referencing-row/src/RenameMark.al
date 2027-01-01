table 79900 "NB RM Parent"
{
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Active; Boolean) { }
    }
    keys { key(PK; Code) { } }
}

table 79901 "NB RM Child"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = A,B,C; }
        field(3; Ref; Code[20]) { TableRelation = if (Kind = filter(<> B & <> C)) "NB RM Parent".Code where(Active = const(true)); }
    }
    keys { key(PK; Id) { } }
}

table 79902 "NB RM Unval Parent"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 79903 "NB RM Unval Child"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = A,B,C; }
        field(3; Ref; Code[20])
        {
            TableRelation = if (Kind = filter(<> B & <> C)) "NB RM Unval Parent".Code;
            ValidateTableRelation = false;
        }
    }
    keys { key(PK; Id) { } }
}

codeunit 79904 "NB RM Tests"
{
    Subtype = Test;

    [Test]
    procedure NoReferencingRow()
    var
        Child: Record "NB RM Child";
    begin
        Rename(true, 0, 'OTHER');
        Child.Get(1);
        Check(Child.Ref, 'OTHER');
    end;

    [Test]
    procedure NoRowAtAll()
    var
        Parent: Record "NB RM Parent";
        Child: Record "NB RM Child";
    begin
        Child.DeleteAll();
        Parent.DeleteAll();
        Parent.Code := 'OLD';
        Parent.Active := true;
        Parent.Insert();
        Parent.Rename('NEW');
    end;

    [Test]
    procedure RowThatPassesTheFilter()
    var
        Child: Record "NB RM Child";
    begin
        Rename(true, 0, 'OLD');
        Child.Get(1);
        Check(Child.Ref, 'NEW');
    end;

    [Test]
    procedure RowTheFilterRejects()
    var
        Child: Record "NB RM Child";
    begin
        Rename(true, 1, 'OLD');
        Child.Get(1);
        Check(Child.Ref, 'OLD');
    end;

    [Test]
    procedure RowBesideAWhereThatRejectsTheParent()
    var
        Child: Record "NB RM Child";
    begin
        Rename(false, 0, 'OLD');
        Child.Get(1);
        Check(Child.Ref, 'OLD');
    end;

    [Test]
    procedure RowOfAnUnvalidatedRelation()
    var
        Parent: Record "NB RM Unval Parent";
        Child: Record "NB RM Unval Child";
    begin
        Child.DeleteAll();
        Parent.DeleteAll();
        Parent.Code := 'OLD';
        Parent.Insert();
        Child.Id := 1;
        Child.Ref := 'OLD';
        Child.Insert();
        Parent.Rename('NEW');
        Child.Get(1);
        Check(Child.Ref, 'OLD');
    end;

    local procedure Rename(Active: Boolean; Kind: Integer; Held: Code[20])
    var
        Parent: Record "NB RM Parent";
        Child: Record "NB RM Child";
    begin
        Child.DeleteAll();
        Parent.DeleteAll();
        Parent.Code := 'OLD';
        Parent.Active := Active;
        Parent.Insert();
        Child.Id := 1;
        Child.Kind := Kind;
        Child.Ref := Held;
        Child.Insert();
        Parent.Rename('NEW');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;
}
