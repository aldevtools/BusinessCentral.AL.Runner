table 79704 "FRC TW"
{
    fields
    {
        field(1; Name; Text[50]) { }
        field(2; F; Integer) { }
        field(3; S; Integer) { }
    }
    keys
    {
        key(PK; Name) { }
        key(KS; S) { }
    }

    trigger OnModify()
    begin
        Note('M', xRec.Name, Rec.Name);
    end;

    trigger OnDelete()
    begin
        Note('D', xRec.Name, Rec.Name);
    end;

    local procedure Note(What: Text; Old: Text; New: Text)
    var
        L: Record "FRC TW Log";
    begin
        if L.FindLast() then;
        L."No." += 1;
        L.Line := CopyStr(What + ' ' + Old + '>' + New, 1, 100);
        L.Insert();
    end;
}

table 79705 "FRC CW"
{
    fields
    {
        field(1; Name; Code[50]) { }
        field(2; F; Integer) { }
    }
    keys
    {
        key(PK; Name) { }
    }
}

table 79706 "FRC TW Log"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Line; Text[100]) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

// The cells are "Write Collation Pairs" (corpus PR 3114).
codeunit 79703 "FRC Write Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seed(var T: Record "FRC TW"; Stored: Text)
    var
        L: Record "FRC TW Log";
    begin
        L.DeleteAll();
        T.Reset();
        T.DeleteAll();
        T.Init();
        T.Name := CopyStr(Stored, 1, 50);
        T.F := 1;
        T.Insert();
        T.Init();
        T.Name := 'Zulu';
        T.F := 7;
        T.Insert();
        Clear(T.Name);
        T.F := 0;
    end;

    local procedure SeedDb(Stored: Text)
    var
        T: Record "FRC TW";
    begin
        Seed(T, Stored);
    end;

    local procedure Rows(var T: Record "FRC TW") Got: Text
    var
        C: Record "FRC TW" temporary;
    begin
        T.Reset();
        if T.FindSet() then
            repeat
                Got += T.Name + '=' + Format(T.F) + ';';
            until T.Next() = 0;
    end;

    local procedure DbRows(): Text
    var
        T: Record "FRC TW";
    begin
        exit(Rows(T));
    end;

    local procedure Log() Got: Text
    var
        L: Record "FRC TW Log";
    begin
        if L.FindSet() then
            repeat
                Got += L.Line + ';';
            until L.Next() = 0;
    end;

    local procedure Same(What: Text; Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1: got %2, want %3', What, Got, Want);
    end;

    [Test]
    procedure Write_Modify_NoRead_TakesBufferSpelling()
    var
        T: Record "FRC TW";
    begin
        SeedDb('Straße');
        T.Name := 'Strasse';
        T.F := 2;
        Same('return', Format(T.Modify(true)), Format(true));
        Same('trigger', Log(), 'M Strasse>Strasse;');
        Same('rows', DbRows(), 'Strasse=2;Zulu=7;');
    end;

    [Test]
    procedure Write_Modify_NoRead_KeptSecondaryOrder()
    var
        T: Record "FRC TW";
        O: Record "FRC TW";
    begin
        SeedDb('Straße');
        O.SetCurrentKey(S);
        O.FindFirst();
        T.Name := 'Strasse';
        T.F := 2;
        T.Modify(false);
        O.FindFirst();
        Same('order', O.Name, 'Strasse');
        O.SetCurrentKey(Name);
        O.FindFirst();
        Same('primary', O.Name, 'Strasse');
    end;

    [Test]
    procedure Write_Modify_NoRead_Temporary()
    var
        T: Record "FRC TW" temporary;
        B: Record "FRC TW" temporary;
    begin
        Seed(T, 'Straße');
        B.Copy(T, true);
        B.Name := 'Strasse';
        B.F := 2;
        Same('return', Format(B.Modify()), Format(true));
        Same('rows', Rows(T), 'Strasse=2;Zulu=7;');
    end;

    [Test]
    procedure Write_Modify_NoRead_CodeAe()
    var
        T: Record "FRC CW";
        B: Record "FRC CW";
    begin
        T.DeleteAll();
        T.Name := 'BAEK';
        T.Insert();
        B.Name := 'BÆK';
        B.F := 2;
        Same('return', Format(B.Modify()), Format(true));
        T.FindFirst();
        Same('stored', T.Name + Format(T.F), 'BÆK2');
    end;

    [Test]
    procedure Write_Delete_NoRead()
    var
        T: Record "FRC TW";
    begin
        SeedDb('Straße');
        T.Name := 'Strasse';
        Same('return', Format(T.Delete(true)), Format(true));
        Same('trigger', Log(), 'D Strasse>Strasse;');
        Same('rows', DbRows(), 'Zulu=7;');
    end;

    [Test]
    procedure Write_Get_Modify_KeepsStored()
    var
        T: Record "FRC TW";
    begin
        SeedDb('Straße');
        T.Get('Strasse');
        T.F := 2;
        T.Modify(true);
        Same('trigger', Log(), 'M Straße>Straße;');
        Same('rows', DbRows(), 'Straße=2;Zulu=7;');
    end;

    [Test]
    procedure Write_Get_Delete()
    var
        T: Record "FRC TW";
    begin
        SeedDb('Straße');
        T.Get('Strasse');
        T.Delete(true);
        Same('trigger', Log(), 'D Straße>Straße;');
        Same('rows', DbRows(), 'Zulu=7;');
    end;

    [Test]
    procedure Write_FindFirst_Modify_KeepsStored()
    var
        T: Record "FRC TW";
    begin
        SeedDb('Straße');
        T.SetRange(Name, 'Strasse');
        T.FindFirst();
        T.F := 2;
        T.Modify();
        Same('rows', DbRows(), 'Straße=2;Zulu=7;');
    end;

    [Test]
    procedure Write_ModifyAll_KeepsStored()
    var
        T: Record "FRC TW";
    begin
        SeedDb('Straße');
        T.SetRange(Name, 'Strasse');
        T.ModifyAll(F, 2, true);
        Same('trigger', Log(), 'M Straße>Straße;');
        Same('rows', DbRows(), 'Straße=2;Zulu=7;');
    end;

    [Test]
    procedure Write_DeleteAll()
    var
        T: Record "FRC TW";
    begin
        SeedDb('Straße');
        T.SetRange(Name, 'Strasse');
        T.DeleteAll(true);
        Same('trigger', Log(), 'D Straße>Straße;');
        Same('rows', DbRows(), 'Zulu=7;');
    end;

    [Test]
    procedure Write_ReadAssign_Modify_DatabaseKeepsStored()
    var
        T: Record "FRC TW";
    begin
        SeedDb('Straße');
        T.Get('Straße');
        T.Name := 'Strasse';
        T.F := 2;
        Same('return', Format(T.Modify(true)), Format(true));
        Same('trigger', Log(), 'M Strasse>Strasse;');
        Same('buffer', T.Name, 'Strasse');
        Same('rows', DbRows(), 'Straße=2;Zulu=7;');
        T.F := 3;
        T.Modify();
        Same('again', DbRows(), 'Straße=3;Zulu=7;');
    end;

    [Test]
    procedure Write_ReadAssign_Modify_TemporaryTakesBuffer()
    var
        T: Record "FRC TW" temporary;
        B: Record "FRC TW" temporary;
    begin
        Seed(T, 'Straße');
        B.Copy(T, true);
        B.Get('Straße');
        B.Name := 'Strasse';
        B.F := 2;
        Same('return', Format(B.Modify()), Format(true));
        Same('rows', Rows(T), 'Strasse=2;Zulu=7;');
    end;

    [Test]
    procedure Write_ReadAssign_Delete()
    var
        T: Record "FRC TW";
    begin
        SeedDb('Straße');
        T.Get('Straße');
        T.Name := 'Strasse';
        Same('return', Format(T.Delete(true)), Format(true));
        Same('trigger', Log(), 'D Strasse>Strasse;');
        Same('rows', DbRows(), 'Zulu=7;');
    end;

    [Test]
    procedure Write_TwoKeys_NotFound()
    var
        T: Record "FRC TW";
    begin
        SeedDb('a');
        T.Name := 'á';
        T.F := 2;
        Same('modify', Format(T.Modify(true)), Format(false));
        Same('delete', Format(T.Delete(true)), Format(false));
        Same('trigger', Log(), 'M á>á;D á>á;');
        Same('rows', DbRows(), 'a=1;Zulu=7;');
    end;
}
