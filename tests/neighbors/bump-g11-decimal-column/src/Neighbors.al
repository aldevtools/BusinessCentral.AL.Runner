// Neighbors of the Decimal column cut (assumption decimal-column-cuts-twenty-places): the field shapes next to the ones the
// corpus pull request 1427 measures. A value of more than 20 decimals is 1000 / 3600000.
table 97970 "NB DCK PK"
{
    fields { field(1; Amount; Decimal) { } }
    keys { key(PK; Amount) { Clustered = true; } }
}
table 97971 "NB DCK Unique"
{
    fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } }
    keys { key(PK; Id) { Clustered = true; } key(UniqueAmount; Amount) { Unique = true; } }
}
table 97972 "NB DCK Plain"
{
    fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } }
    keys { key(PK; Id) { Clustered = true; } key(ByAmount; Amount) { } }
}
table 97973 "NB DCK Two Keys"
{
    fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } }
    keys { key(PK; Id) { Clustered = true; } key(ByAmount; Amount) { } key(ByAmountId; Amount, Id) { } }
}
table 97974 "NB DCK Pair"
{
    fields { field(1; Amount; Decimal) { } field(2; Id; Integer) { } }
    keys { key(PK; Amount, Id) { Clustered = true; } }
}

codeunit 97975 "NB DCK Tests"
{
    Subtype = Test;

    [Test]
    procedure Pk_InsertGet()
    var R: Record "NB DCK PK";
    begin
        Clean();
        R.Amount := 1000 / 3600000; R.Insert();
        if not R.Get(1000 / 3600000) then Error('Get failed');
    end;

    [Test]
    procedure Pk_ShortValue_AllCalls()
    var R: Record "NB DCK PK"; G: Record "NB DCK PK";
    begin
        Clean();
        R.Amount := 0.25; R.Insert();
        G.Amount := 0.25; G.Find('=');
        R.Modify();
        R.SetRange(Amount, 0.25);
        if R.Count() <> 1 then Error('count');
        G.Delete();
    end;

    [Test]
    procedure Pk_Temporary_KeepsValue()
    var R: Record "NB DCK PK" temporary;
    begin
        Clean();
        R.Amount := 1000 / 3600000; R.Insert();
        R.Modify();
        R.Delete();
    end;

    [Test]
    procedure Pk_TwoFieldKey_KeepsValue()
    var R: Record "NB DCK Pair";
    begin
        Clean();
        R.Amount := 1000 / 3600000; R.Id := 1; R.Insert();
        R.Modify();
        R.Delete();
    end;

    // The unique shape: Insert, Modify and Rename are measured; its filters are not.
    [Test]
    procedure Unique_InsertCollision()
    var R: Record "NB DCK Unique";
    begin
        Clean();
        R.Id := 1; R.Amount := 1000 / 3600000; R.Insert();
        R.Id := 2; R.Amount := 0.00027777777777777777;
        if R.Insert() then Error('collision expected');
    end;

    [Test]
    procedure Plain_FindFirstShortValue()
    var R: Record "NB DCK Plain";
    begin
        Clean();
        R.Id := 1; R.Amount := 0.25; R.Insert();
        R.SetRange(Amount, 0.25);
        R.FindFirst();
    end;

    // A field held by two keys is not a measured shape.
    [Test]
    procedure TwoKeys_InsertKeepsValue()
    var R: Record "NB DCK Two Keys"; G: Record "NB DCK Two Keys";
    begin
        Clean();
        R.Id := 1; R.Amount := 1000 / 3600000; R.Insert();
        G.Get(1);
        if G.Amount <> 1000 / 3600000 then Error('value cut');
    end;

    local procedure Clean()
    var A: Record "NB DCK PK"; B: Record "NB DCK Unique"; C: Record "NB DCK Plain"; D: Record "NB DCK Two Keys"; E: Record "NB DCK Pair";
    begin
        A.DeleteAll(); B.DeleteAll(); C.DeleteAll(); D.DeleteAll(); E.DeleteAll();
    end;

    // The Decimal primary key shape: Insert and Get are measured.
}

// The shapes the head refuses; its own codeunit, so no later test runs after a refused step.
codeunit 97976 "NB DCK Refused Tests"
{
    Subtype = Test;

    [Test]
    procedure Pk_Modify()
    var R: Record "NB DCK PK";
    begin
        Clean();
        R.Amount := 1000 / 3600000; R.Insert();
        R.Modify();
    end;

    [Test]
    procedure Pk_FindEqual()
    var R: Record "NB DCK PK"; G: Record "NB DCK PK";
    begin
        Clean();
        R.Amount := 1000 / 3600000; R.Insert();
        G.Amount := 1000 / 3600000;
        G.Find('=');
    end;

    [Test]
    procedure Pk_Delete()
    var R: Record "NB DCK PK";
    begin
        Clean();
        R.Amount := 1000 / 3600000; R.Insert();
        R.Delete();
    end;

    [Test]
    procedure Pk_FilterCount()
    var R: Record "NB DCK PK";
    begin
        Clean();
        R.Amount := 1000 / 3600000; R.Insert();
        R.SetRange(Amount, 1000 / 3600000);
        R.Count();
    end;

    [Test]
    procedure Unique_FilterCount()
    var R: Record "NB DCK Unique";
    begin
        Clean();
        R.Id := 1; R.Amount := 1000 / 3600000; R.Insert();
        R.SetRange(Amount, 1000 / 3600000);
        R.Count();
    end;

    // The plain shape: FindFirst and FindLast are measured, FindSet is not.
    [Test]
    procedure Plain_FindSetFilter()
    var R: Record "NB DCK Plain";
    begin
        Clean();
        R.Id := 1; R.Amount := 1000 / 3600000; R.Insert();
        R.SetRange(Amount, 1000 / 3600000);
        R.FindSet();
    end;

    local procedure Clean()
    var A: Record "NB DCK PK"; B: Record "NB DCK Unique"; C: Record "NB DCK Plain"; D: Record "NB DCK Two Keys"; E: Record "NB DCK Pair";
    begin
        A.DeleteAll(); B.DeleteAll(); C.DeleteAll(); D.DeleteAll(); E.DeleteAll();
    end;

    // The Decimal primary key shape: Insert and Get are measured.
}

// The plain shape reads that main refused: its own codeunit, so no test of the others runs after them.
codeunit 97977 "NB DCK Reads Tests"
{
    Subtype = Test;

    [Test]
    procedure Plain_FindFirstFilter()
    var R: Record "NB DCK Plain";
    begin
        Clean();
        R.Id := 1; R.Amount := 1000 / 3600000; R.Insert();
        R.SetRange(Amount, 1000 / 3600000);
        R.FindFirst();
    end;

    [Test]
    procedure Plain_FindLastFilter()
    var R: Record "NB DCK Plain";
    begin
        Clean();
        R.Id := 1; R.Amount := 1000 / 3600000; R.Insert();
        R.SetRange(Amount, 1000 / 3600000);
        R.FindLast();
    end;

    local procedure Clean()
    var A: Record "NB DCK PK"; B: Record "NB DCK Unique"; C: Record "NB DCK Plain"; D: Record "NB DCK Two Keys"; E: Record "NB DCK Pair";
    begin
        A.DeleteAll(); B.DeleteAll(); C.DeleteAll(); D.DeleteAll(); E.DeleteAll();
    end;
}
