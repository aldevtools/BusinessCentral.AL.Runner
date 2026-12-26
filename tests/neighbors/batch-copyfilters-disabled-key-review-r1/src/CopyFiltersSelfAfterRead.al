// A record copied to itself with CopyFilters after Get or FindSet keeps the row it stands on.
// Values measured on BC 28.5.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-copyfilters-method
// Scope: in-scope
// Fixtures used: Assert; own table
table 73713 "LT CFG Self"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 73712 "LT CFG Self Copy After Read"
{
    Subtype = Test;

    var
        L: Text;
        Assert: Codeunit Assert;

    [Test]
    procedure Self_Stored_NoFilter_Get()
    begin
        L := '';
        Run(false, false, false, 'LoadFields');
        Run(false, false, false, 'PartialLoadFields');
        Run(false, false, false, 'PartialRead');
        Run(false, false, false, 'Find');
        Run(false, false, false, 'Next');
        Run(false, false, false, 'Fields');
        Run(false, false, false, 'Modify');
        Assert.AreEqual('| LoadFields: Yes id 1 name N1 qty 10 | PartialLoadFields: Yes id 1 name N1 qty 10 | PartialRead: loaded No name N1 id 1 | Find: Yes id 1 name N1 | Next: 1 id 2 name N2 | Fields: id 1 name N1 qty 10 filters <> position Id=CONST(1) count 3 | Modify: Yes id 1 (1,N1,99) (2,N2,20) (3,N3,30) ', L, 'Self_Stored_NoFilter_Get');
    end;

    [Test]
    procedure Self_Stored_NoFilter_FindSetNext()
    begin
        L := '';
        Run(false, false, true, 'LoadFields');
        Run(false, false, true, 'PartialLoadFields');
        Run(false, false, true, 'PartialRead');
        Run(false, false, true, 'Find');
        Run(false, false, true, 'Next');
        Run(false, false, true, 'Fields');
        Run(false, false, true, 'Modify');
        Assert.AreEqual('| LoadFields: Yes id 2 name N2 qty 20 | PartialLoadFields: Yes id 2 name N2 qty 20 | PartialRead: loaded No name N2 id 2 | Find: Yes id 2 name N2 | Next: 1 id 3 name N3 | Fields: id 2 name N2 qty 20 filters <> position Id=CONST(2) count 3 | Modify: Yes id 2 (1,N1,10) (2,N2,99) (3,N3,30) ', L, 'Self_Stored_NoFilter_FindSetNext');
    end;

    [Test]
    procedure Self_Stored_Filtered_Get()
    begin
        L := '';
        Run(false, true, false, 'LoadFields');
        Run(false, true, false, 'PartialLoadFields');
        Run(false, true, false, 'PartialRead');
        Run(false, true, false, 'Find');
        Run(false, true, false, 'Next');
        Run(false, true, false, 'Fields');
        Run(false, true, false, 'Modify');
        Assert.AreEqual('| LoadFields: Yes id 1 name N1 qty 10 | PartialLoadFields: Yes id 1 name N1 qty 10 | PartialRead: loaded No name N1 id 1 | Find: Yes id 1 name N1 | Next: 1 id 2 name N2 | Fields: id 1 name N1 qty 10 filters <> position Id=CONST(1) count 3 | Modify: Yes id 1 (1,N1,99) (2,N2,20) (3,N3,30) ', L, 'Self_Stored_Filtered_Get');
    end;

    [Test]
    procedure Self_Stored_Filtered_FindSetNext()
    begin
        L := '';
        Run(false, true, true, 'LoadFields');
        Run(false, true, true, 'PartialLoadFields');
        Run(false, true, true, 'PartialRead');
        Run(false, true, true, 'Find');
        Run(false, true, true, 'Next');
        Run(false, true, true, 'Fields');
        Run(false, true, true, 'Modify');
        Assert.AreEqual('| LoadFields: Yes id 2 name N2 qty 20 | PartialLoadFields: Yes id 2 name N2 qty 20 | PartialRead: loaded No name N2 id 2 | Find: Yes id 2 name N2 | Next: 1 id 3 name N3 | Fields: id 2 name N2 qty 20 filters <> position Id=CONST(2) count 3 | Modify: Yes id 2 (1,N1,10) (2,N2,99) (3,N3,30) ', L, 'Self_Stored_Filtered_FindSetNext');
    end;

    [Test]
    procedure Self_Temp_NoFilter_Get()
    begin
        L := '';
        Run(true, false, false, 'LoadFields');
        Run(true, false, false, 'PartialLoadFields');
        Run(true, false, false, 'PartialRead');
        Run(true, false, false, 'Find');
        Run(true, false, false, 'Next');
        Run(true, false, false, 'Fields');
        Run(true, false, false, 'Modify');
        Assert.AreEqual('| LoadFields: Yes id 1 name N1 qty 10 | PartialLoadFields: Yes id 1 name N1 qty 10 | PartialRead: loaded Yes name N1 id 1 | Find: Yes id 1 name N1 | Next: 1 id 2 name N2 | Fields: id 1 name N1 qty 10 filters <> position Id=CONST(1) count 3 | Modify: Yes id 1 (1,N1,99) (2,N2,20) (3,N3,30) ', L, 'Self_Temp_NoFilter_Get');
    end;

    [Test]
    procedure Self_Temp_NoFilter_FindSetNext()
    begin
        L := '';
        Run(true, false, true, 'LoadFields');
        Run(true, false, true, 'PartialLoadFields');
        Run(true, false, true, 'PartialRead');
        Run(true, false, true, 'Find');
        Run(true, false, true, 'Next');
        Run(true, false, true, 'Fields');
        Run(true, false, true, 'Modify');
        Assert.AreEqual('| LoadFields: Yes id 2 name N2 qty 20 | PartialLoadFields: Yes id 2 name N2 qty 20 | PartialRead: loaded Yes name N2 id 2 | Find: Yes id 2 name N2 | Next: 1 id 3 name N3 | Fields: id 2 name N2 qty 20 filters <> position Id=CONST(2) count 3 | Modify: Yes id 2 (1,N1,10) (2,N2,99) (3,N3,30) ', L, 'Self_Temp_NoFilter_FindSetNext');
    end;

    [Test]
    procedure Self_Temp_Filtered_Get()
    begin
        L := '';
        Run(true, true, false, 'LoadFields');
        Run(true, true, false, 'PartialLoadFields');
        Run(true, true, false, 'PartialRead');
        Run(true, true, false, 'Find');
        Run(true, true, false, 'Next');
        Run(true, true, false, 'Fields');
        Run(true, true, false, 'Modify');
        Assert.AreEqual('| LoadFields: Yes id 1 name N1 qty 10 | PartialLoadFields: Yes id 1 name N1 qty 10 | PartialRead: loaded Yes name N1 id 1 | Find: Yes id 1 name N1 | Next: 1 id 2 name N2 | Fields: id 1 name N1 qty 10 filters <> position Id=CONST(1) count 3 | Modify: Yes id 1 (1,N1,99) (2,N2,20) (3,N3,30) ', L, 'Self_Temp_Filtered_Get');
    end;

    [Test]
    procedure Self_Temp_Filtered_FindSetNext()
    begin
        L := '';
        Run(true, true, true, 'LoadFields');
        Run(true, true, true, 'PartialLoadFields');
        Run(true, true, true, 'PartialRead');
        Run(true, true, true, 'Find');
        Run(true, true, true, 'Next');
        Run(true, true, true, 'Fields');
        Run(true, true, true, 'Modify');
        Assert.AreEqual('| LoadFields: Yes id 2 name N2 qty 20 | PartialLoadFields: Yes id 2 name N2 qty 20 | PartialRead: loaded Yes name N2 id 2 | Find: Yes id 2 name N2 | Next: 1 id 3 name N3 | Fields: id 2 name N2 qty 20 filters <> position Id=CONST(2) count 3 | Modify: Yes id 2 (1,N1,10) (2,N2,99) (3,N3,30) ', L, 'Self_Temp_Filtered_FindSetNext');
    end;

    local procedure Run(Temp: Boolean; Filtered: Boolean; Walk: Boolean; Op: Text)
    var
        Stored: Record "LT CFG Self";
        Tmp: Record "LT CFG Self" temporary;
    begin
        if Temp then
            Step(Tmp, Filtered, Walk, Op)
        else
            Step(Stored, Filtered, Walk, Op);
    end;

    local procedure Step(var Row: Record "LT CFG Self"; Filtered: Boolean; Walk: Boolean; Op: Text)
    var
        Ok: Boolean;
        N: Integer;
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row.Id := I; Row.Name := 'N' + Format(I); Row.Qty := I * 10; Row.Insert();
        end;
        Row.Id := 0; Row.Name := ''; Row.Qty := 0;
        if Filtered then
            Row.SetRange(Id, 1, 3);
        if (Op = 'PartialLoadFields') or (Op = 'PartialRead') then
            Row.SetLoadFields(Qty);
        if Walk then begin
            Row.FindSet();
            Row.Next();
        end else
            Row.Get(1);
        Row.CopyFilters(Row);
        L += '| ' + Op + ': ';
        case Op of
            'LoadFields', 'PartialLoadFields':
                begin
                    Ok := Row.LoadFields(Name);
                    L += Format(Ok) + ' id ' + Format(Row.Id) + ' name ' + Row.Name + ' qty ' + Format(Row.Qty);
                end;
            'PartialRead':
                L += 'loaded ' + Format(Row.AreFieldsLoaded(Name)) + ' name ' + Row.Name + ' id ' + Format(Row.Id);
            'Find':
                begin
                    Ok := Row.Find('=');
                    L += Format(Ok) + ' id ' + Format(Row.Id) + ' name ' + Row.Name;
                end;
            'Next':
                begin
                    N := Row.Next();
                    L += Format(N) + ' id ' + Format(Row.Id) + ' name ' + Row.Name;
                end;
            'Fields':
                L += 'id ' + Format(Row.Id) + ' name ' + Row.Name + ' qty ' + Format(Row.Qty) + ' filters <' + Row.GetFilters() + '> position ' + Row.GetPosition() + ' count ' + Format(Row.Count());
            'Modify':
                begin
                    Row.Qty := 99;
                    Ok := Row.Modify();
                    L += Format(Ok) + ' id ' + Format(Row.Id);
                    Row.Reset();
                    if Row.FindSet() then
                        repeat
                            L += ' (' + Format(Row.Id) + ',' + Row.Name + ',' + Format(Row.Qty) + ')';
                        until Row.Next() = 0;
                end;
        end;
        L += ' ';
    end;
}
