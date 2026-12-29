codeunit 76010 "RIN Tests"
{
    Subtype = Test;

    // The reported shape: stored fields, then a Date lookup, ReadCommitted, FindLast.
    [Test]
    procedure Reported_StoredThenDateLookup_ReadCommitted_FindLast()
    var
        Line: Record "RIN Line";
    begin
        Seed();
        Line.SetCurrentKey("Item No.", "Posting Date", "Document No.", "Line No.");
        Line.SetRange("Item No.", 'ITEM');
        Line.ReadIsolation(IsolationLevel::ReadCommitted);
        Line.FindLast();
        Check(Line, 'A');
    end;

    [Test]
    procedure DateKey_Get_Find_Next()
    var
        Line: Record "RIN Line";
    begin
        SeedDate(Line);
        Line.Get('B', 10000);
        Line.Find('=');
        Line.Next();
        Check(Line, 'C');
    end;

    [Test]
    procedure DateKey_RecordRefFindEquals()
    var
        Line: Record "RIN Line";
        Ref: RecordRef;
    begin
        SeedDate(Line);
        Line.Get('B', 10000);
        Ref.GetTable(Line);
        Ref.Find('=');
        Ref.Next();
        Ref.SetTable(Line);
        Check(Line, 'C');
    end;

    [Test]
    procedure DateKey_FindWithoutArgument()
    var
        Line: Record "RIN Line";
    begin
        SeedDate(Line);
        Line."Document No." := 'A';
        Line."Line No." := 10000;
        Line.Find();
        Check(Line, 'A');
    end;

    [Test]
    procedure DateKey_FindEqualsGreater()
    var
        Line: Record "RIN Line";
    begin
        SeedDate(Line);
        Line.Find('=>');
        Check(Line, 'B');
    end;

    [Test]
    procedure DateKey_GetBySystemId()
    var
        Line: Record "RIN Line";
        Other: Record "RIN Line";
    begin
        SeedDate(Line);
        Other.Get('C', 10000);
        Line.GetBySystemId(Other.SystemId);
        Check(Line, 'C');
    end;

    [Test]
    procedure DateKey_LockTableWait()
    var
        Line: Record "RIN Line";
    begin
        SeedDate(Line);
        Line.LockTable(true);
        Line.FindFirst();
        Check(Line, 'B');
    end;

    [Test]
    procedure TemporaryRecord_ReadIsolation()
    var
        Line: Record "RIN Line" temporary;
    begin
        Seed();
        Line."Document No." := 'A';
        Line.Insert();
        Line.SetCurrentKey("Item No.", "Posting Date", "Document No.", "Line No.");
        Line.ReadIsolation(IsolationLevel::ReadCommitted);
        Line.FindLast();
        Check(Line, 'A');
    end;

    [Test]
    procedure TwoLookups_ReadIsolation()
    var
        Line: Record "RIN Line";
    begin
        Seed();
        Line.SetCurrentKey("Posting Date", "Customer No.", "Document No.", "Line No.");
        Line.ReadIsolation(IsolationLevel::ReadCommitted);
        Line.FindFirst();
        Check(Line, 'B');
    end;

    [Test]
    procedure DateTimeLookup_ReadIsolation()
    var
        Line: Record "RIN Line";
    begin
        Seed();
        Line.SetCurrentKey("Changed At", "Document No.", "Line No.");
        Line.ReadIsolation(IsolationLevel::ReadCommitted);
        Line.FindFirst();
        Check(Line, 'B');
    end;

    [Test]
    procedure ExtensionLookup_ReadIsolation()
    var
        Line: Record "RIN Line";
    begin
        Seed();
        Line.SetCurrentKey("Ext Date", "Document No.", "Line No.");
        Line.ReadIsolation(IsolationLevel::ReadCommitted);
        Line.FindFirst();
        Check(Line, 'B');
    end;

    [Test]
    procedure ExtensionLookup_LockTable()
    var
        Line: Record "RIN Line";
    begin
        Seed();
        Line.SetCurrentKey("Ext Date", "Document No.", "Line No.");
        Line.LockTable();
        Line.FindFirst();
        Check(Line, 'B');
    end;

    [Test]
    procedure DateTimeLookup_GetAndFinds()
    var
        Line: Record "RIN Line";
    begin
        Seed();
        Line.SetCurrentKey("Changed At", "Document No.", "Line No.");
        GetAndFinds(Line, 'B', 'C', 'A');
    end;

    [Test]
    procedure TwoLookups_GetAndFinds()
    var
        Line: Record "RIN Line";
    begin
        Seed();
        Line.SetCurrentKey("Posting Date", "Customer No.", "Document No.", "Line No.");
        GetAndFinds(Line, 'B', 'C', 'A');
    end;

    [Test]
    procedure ExtensionLookup_GetAndFinds()
    var
        Line: Record "RIN Line";
    begin
        Seed();
        Line.SetCurrentKey("Ext Date", "Document No.", "Line No.");
        GetAndFinds(Line, 'B', 'C', 'A');
    end;

    [Test]
    procedure BooleanLookup_GetAndFinds()
    var
        Line: Record "RIN Line";
    begin
        Seed();
        Line.SetCurrentKey(Released, "Document No.", "Line No.");
        GetAndFinds(Line, 'B', 'A', 'C');
    end;

    [Test]
    procedure BooleanLookup_FindEqualsAssignedKey()
    var
        Line: Record "RIN Line";
    begin
        Seed();
        Line.SetCurrentKey(Released, "Document No.", "Line No.");
        Line."Document No." := 'B';
        Line."Line No." := 10000;
        if not Line.Find('=') then
            Error('not found');
    end;

    [Test]
    procedure BooleanLookup_RecordRefFindEqualsAfterFindFirst()
    var
        Line: Record "RIN Line";
        Ref: RecordRef;
    begin
        Seed();
        Line.SetCurrentKey(Released, "Document No.", "Line No.");
        Line.FindFirst();
        Ref.GetTable(Line);
        if not Ref.Find('=') then
            Error('not found');
        Ref.SetTable(Line);
        Check(Line, 'B');
    end;

    // No cell has `>` after another variable wrote the table: not run, as on main.
    [Test]
    procedure DateTimeLookup_FindGreaterAfterAnotherVariableWrote()
    var
        Line: Record "RIN Line";
        Other: Record "RIN Line";
    begin
        Seed();
        Line.SetCurrentKey("Changed At", "Document No.", "Line No.");
        Line.Get('B', 10000);
        Other."Document No." := 'Z';
        Other."Line No." := 10000;
        Other.Insert();
        Line.Find('>');
        Check(Line, 'C');
    end;

    // Get, Next and each Find form from the middle row of the key.
    local procedure GetAndFinds(var Line: Record "RIN Line"; First: Code[20]; Middle: Code[20]; Last: Code[20])
    var
        Which: Text;
    begin
        Line.Get(Middle, 10000);
        Line.Next();
        Check(Line, Last);
        Line.Get(Middle, 10000);
        Line.Next(-1);
        Check(Line, First);
        Line.Get(Middle, 10000);
        Line.Find();
        Check(Line, Middle);
        foreach Which in '=,=>,=<'.Split(',') do begin
            Line.Get(Middle, 10000);
            Line.Find(Which);
            Check(Line, Middle);
        end;
        Line.Get(Middle, 10000);
        Line.Find('>');
        Check(Line, Last);
        Line.Get(Middle, 10000);
        Line.Find('<');
        Check(Line, First);
    end;

    local procedure SeedDate(var Line: Record "RIN Line")
    begin
        Seed();
        Line.SetCurrentKey("Posting Date", "Document No.", "Line No.");
    end;

    local procedure Seed()
    var
        Header: Record "RIN Header";
        Line: Record "RIN Line";
    begin
        Header.DeleteAll();
        Line.DeleteAll();
        Add('A', 20260110D, 'C9');
        Add('B', 20260105D, 'C5');
        Add('C', 20260107D, 'C1');
    end;

    local procedure Add(No: Code[20]; PostingDate: Date; CustomerNo: Code[20])
    var
        Header: Record "RIN Header";
        Line: Record "RIN Line";
    begin
        Header."No." := No;
        Header."Posting Date" := PostingDate;
        Header."Customer No." := CustomerNo;
        Header."Changed At" := CreateDateTime(PostingDate, 120000T);
        Header.Released := No <> 'B';
        Header.Insert();
        Line."Document No." := No;
        Line."Line No." := 10000;
        Line."Item No." := 'ITEM';
        Line.Insert();
    end;

    local procedure Check(var Line: Record "RIN Line"; Expected: Code[20])
    begin
        if Line."Document No." <> Expected then
            Error('%1 <> %2', Line."Document No.", Expected);
    end;
}
