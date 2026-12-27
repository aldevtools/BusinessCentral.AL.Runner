// A parent and a related table that no subscriber and no table extension watches: the rename in another company is served.
table 70060 "WB7 Quiet Parent"
{
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 70061 "WB7 Quiet Child"
{
    fields
    {
        field(1; E; Integer) { }
        field(2; Ref; Code[20]) { TableRelation = "WB7 Quiet Parent"; }
    }
    keys
    {
        key(PK; E) { Clustered = true; }
    }
}

codeunit 70033 "WB7 Quiet Cascade Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Quiet_ChangeCompany_ChildrenOther()
    var
        Company: Record Company;
        Parent: Record "WB7 Quiet Parent";
        Child: Record "WB7 Quiet Child";
    begin
        if not Company.Get('WB7 OTHER CO') then begin
            Company.Name := 'WB7 OTHER CO';
            Company.Insert();
        end;
        Parent.ChangeCompany('WB7 OTHER CO');
        Child.ChangeCompany('WB7 OTHER CO');
        Parent.DeleteAll();
        Child.DeleteAll();
        Parent."No." := 'A';
        Parent.Insert();
        Child.E := 1;
        Child.Ref := 'A';
        Child.Insert();
        Parent.Rename('B');
        Child.Get(1);
        if Child.Ref <> 'B' then
            Error('the child holds %1', Child.Ref);
    end;
}
