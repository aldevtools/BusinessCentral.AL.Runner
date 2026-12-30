// Fixtures of OuterFilterMissingRow.al. Parents: N (no child), M (no child, one Mid without a Leaf), D (child whose fields all
// hold the type default), V (child with other values). Children 3 and 4 have no parent. Mids: D and M blank Code, V 'X'.

enum 52073 "LT OF Kind"
{
    value(0; " ") { }
    value(1; X) { }
}

table 52073 "LT OF Parent"
{
    fields { field(1; No; Code[20]) { } }
    keys { key(PK; No) { Clustered = true; } }
}

table 52074 "LT OF Child"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; ParentNo; Code[20]) { }
        field(3; C; Code[10]) { }
        field(4; T; Text[10]) { }
        field(5; I; Integer) { }
        field(6; B; Boolean) { }
        field(7; O; Option) { OptionMembers = " ",X; }
        field(8; E; Enum "LT OF Kind") { }
        field(9; D; Date) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 52075 "LT OF Mid"
{
    fields
    {
        field(1; No; Code[20]) { }
        field(2; ParentNo; Code[20]) { }
        field(3; C; Code[10]) { }
    }
    keys { key(PK; No) { Clustered = true; } }
}

table 52076 "LT OF Cross"
{
    fields { field(1; No; Integer) { } }
    keys { key(PK; No) { Clustered = true; } }
}

table 52077 "LT OF Leaf"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; MidNo; Code[20]) { }
        field(3; C; Code[10]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 52073 "LT OF Seed"
{
    procedure Seed()
    var
        Parent: Record "LT OF Parent";
        Child: Record "LT OF Child";
        Mid: Record "LT OF Mid";
        CrossRow: Record "LT OF Cross";
        Leaf: Record "LT OF Leaf";
    begin
        Parent.DeleteAll();
        Child.DeleteAll();
        Mid.DeleteAll();
        CrossRow.DeleteAll();
        Leaf.DeleteAll();
        AddParent('N');
        AddParent('D');
        AddParent('V');
        AddParent('M');
        AddChild(1, 'D', false);
        AddChild(2, 'V', true);
        AddChild(3, 'Z', false);
        AddChild(4, 'Z', true);
        AddMid('MM', 'M', '');
        AddMid('MD', 'D', '');
        AddMid('MV', 'V', 'X');
        AddLeaf(1, 'MD', '');
        AddLeaf(2, 'MV', 'X');
        CrossRow.No := 1;
        CrossRow.Insert();
    end;

    procedure SeedItems()
    var
        Item: Record Item;
        ItemVendor: Record "Item Vendor";
        CrossRow: Record "LT OF Cross";
    begin
        CrossRow.DeleteAll();
        CrossRow.No := 1;
        CrossRow.Insert();
        if not Item.Get('ZZ12454-N') then begin
            Item."No." := 'ZZ12454-N';
            Item.Insert();
        end;
        if not Item.Get('ZZ12454-V') then begin
            Item."No." := 'ZZ12454-V';
            Item.Insert();
        end;
        ItemVendor.SetFilter("Item No.", 'ZZ12454*');
        ItemVendor.DeleteAll();
        ItemVendor.Init();
        ItemVendor."Vendor No." := 'V1';
        ItemVendor."Item No." := 'ZZ12454-V';
        ItemVendor.Insert();
    end;

    local procedure AddParent(No: Code[20])
    var
        Parent: Record "LT OF Parent";
    begin
        Parent.No := No;
        Parent.Insert();
    end;

    local procedure AddChild(Id: Integer; ParentNo: Code[20]; Other: Boolean)
    var
        Child: Record "LT OF Child";
    begin
        Child.Init();
        Child.Id := Id;
        Child.ParentNo := ParentNo;
        if Other then begin
            Child.C := 'X';
            Child.T := 'X';
            Child.I := 1;
            Child.B := true;
            Child.O := Child.O::X;
            Child.E := Child.E::X;
            Child.D := 20260101D;
        end;
        Child.Insert();
    end;

    local procedure AddMid(No: Code[20]; ParentNo: Code[20]; C: Code[10])
    var
        Mid: Record "LT OF Mid";
    begin
        Mid.No := No;
        Mid.ParentNo := ParentNo;
        Mid.C := C;
        Mid.Insert();
    end;

    local procedure AddLeaf(Id: Integer; MidNo: Code[20]; C: Code[10])
    var
        Leaf: Record "LT OF Leaf";
    begin
        Leaf.Id := Id;
        Leaf.MidNo := MidNo;
        Leaf.C := C;
        Leaf.Insert();
    end;
}
