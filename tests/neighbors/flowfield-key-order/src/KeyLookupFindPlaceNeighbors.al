// Where Find starts under a Code lookup key (tables of "FUB Tests"). No BC cell covers a buffer read under another key,
// or a primary key, key or lookup field assigned after a read, so the runner does not run Find there, as main does.
// SetPosition after a read, then Find('=') is measured only for a row with the same looked up value
// (corpus PR 2988, "REC CKF Tests"/SetCurrentKey_CodeLookup_RecordMethods_RowReads).
codeunit 69613 "FFP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // E and F hold the looked up value R, H holds S.
    local procedure Seed()
    var
        S: Record "FUB Source";
        L: Record "FUB Line";
    begin
        S.DeleteAll();
        L.DeleteAll();
        AddSource('X', 'R');
        AddSource('Y', 'S');
        Add('E', 'X');
        Add('F', 'X');
        Add('H', 'Y');
        Commit();
    end;

    local procedure AddSource(Code: Code[10]; Rank: Code[10])
    var
        S: Record "FUB Source";
    begin
        S."Code" := Code;
        S.Rank := Rank;
        S.Insert();
    end;

    local procedure Add(No: Code[10]; Link: Code[10])
    var
        L: Record "FUB Line";
    begin
        L.No := No;
        L.Link := Link;
        L.Insert();
    end;

    local procedure ReadE(var L: Record "FUB Line")
    begin
        Seed();
        L.SetCurrentKey(ByRank);
        L.Get('E');
    end;

    local procedure PositionOn(var L: Record "FUB Line"; No: Code[10])
    var
        Other: Record "FUB Line";
    begin
        ReadE(L);
        Other.Get(No);
        L.SetPosition(Other.GetPosition());
    end;

    // The served test stands first: after a refused test it would be flagged for that too.
    [Test]
    procedure FindEqual_SetPositionToTheSameValue_FindsIt()
    var
        L: Record "FUB Line";
    begin
        PositionOn(L, 'F');
        if not L.Find('=') then
            Error('not found');
        if L.No <> 'F' then
            Error('row %1', L.No);
    end;

    [Test]
    procedure FindEqual_SetPositionToAnotherValue_NotRun()
    var
        L: Record "FUB Line";
    begin
        PositionOn(L, 'H');
        L.Find('=');
    end;

    [Test]
    procedure FindWithoutArgument_AfterSetPosition_NotRun()
    var
        L: Record "FUB Line";
    begin
        PositionOn(L, 'F');
        L.Find();
    end;

    [Test]
    procedure FindEqual_ReadUnderThePrimaryKey_NotRun()
    var
        L: Record "FUB Line";
    begin
        Seed();
        L.Get('E');
        L.SetCurrentKey(ByRank);
        L.Find('=');
    end;

    [Test]
    procedure FindEqual_PrimaryKeyAssignedAfterARead_NotRun()
    var
        L: Record "FUB Line";
    begin
        ReadE(L);
        L.No := 'F';
        L.Find('=');
    end;

    [Test]
    procedure FindEqual_KeyFieldAssignedAfterARead_NotRun()
    var
        L: Record "FUB Line";
    begin
        Seed();
        L.SetCurrentKey(ByRank, Link);
        L.Get('E');
        L.Link := 'Y';
        L.Find('=');
    end;

    [Test]
    procedure FindEqual_LookupAssignedAfterARead_NotRun()
    var
        L: Record "FUB Line";
    begin
        ReadE(L);
        L.ByRank := 'S';
        L.Find('=');
    end;

    [Test]
    procedure FindEqual_LinkFieldAssignedAfterARead_NotRun()
    var
        L: Record "FUB Line";
    begin
        ReadE(L);
        L.Link := 'Y';
        L.Find('=');
    end;

    [Test]
    procedure FindEqual_BlankRowPrimaryKeyAssignedAfterFindFirst_NotRun()
    var
        L: Record "FUB Line";
    begin
        Seed();
        Add('A', '');
        Add('Z', '');
        Commit();
        L.SetCurrentKey(ByRank);
        L.FindFirst();
        L.No := 'Z';
        L.Find('=');
    end;

    // A read under the lookup key, then another variable writes the lookup source: the calls below must not make the
    // buffer look unread.
    local procedure ReadThenWriteSource(var L: Record "FUB Line")
    begin
        Seed();
        L.SetCurrentKey(ByRank);
        L.FindFirst();
        WriteSource();
    end;

    local procedure WriteSource()
    var
        S: Record "FUB Source";
    begin
        S.Get('X');
        S.Rank := 'T';
        S.Modify();
    end;

    [Test]
    procedure FindEqual_MarkAfterSourceWrite_NotRun()
    var
        L: Record "FUB Line";
    begin
        ReadThenWriteSource(L);
        L.Mark(true);
        L.Find('=');
    end;

    [Test]
    procedure FindEqual_MarkedOnlyAfterSourceWrite_NotRun()
    var
        L: Record "FUB Line";
    begin
        ReadThenWriteSource(L);
        L.MarkedOnly(false);
        L.Find('=');
    end;

    [Test]
    procedure FindEqual_SetPositionToTheSameRowAfterSourceWrite_NotRun()
    var
        L: Record "FUB Line";
    begin
        ReadThenWriteSource(L);
        L.SetPosition(L.GetPosition());
        L.Find('=');
    end;

    [Test]
    procedure FindEqual_SetPositionAfterSourceWriteAndAFalseFind_NotRun()
    var
        L: Record "FUB Line";
        S: Record "FUB Source";
    begin
        ReadE(L);
        S.Get('Y');
        S.Rank := 'U';
        S.Modify();
        FindNothing(L);
        L.SetPosition(L.GetPosition());
        L.Find('=');
    end;

    [Test]
    procedure FindEqual_SetPositionAfterTableWriteAndAFalseFind_NotRun()
    var
        L: Record "FUB Line";
        Other: Record "FUB Line";
    begin
        Seed();
        L.SetCurrentKey(ByRank);
        L.FindFirst();
        Other.Get('F');
        Other.Modify();
        FindNothing(L);
        L.SetPosition(L.GetPosition());
        L.Find('=');
    end;

    local procedure FindNothing(var L: Record "FUB Line")
    begin
        // A range, not one value: one primary key is another route.
        L.SetRange(No, 'Q', 'R');
        if L.Find('=') then
            Error('found');
        L.SetRange(No);
    end;

    [Test]
    procedure FindEqual_RenameAfterSourceWrite_NotRun()
    var
        L: Record "FUB Line";
    begin
        ReadThenWriteSource(L);
        L.Rename('G');
        L.Find('=');
    end;

    [Test]
    procedure FindEqual_AssignedRecordAfterSourceWrite_NotRun()
    var
        L: Record "FUB Line";
        L2: Record "FUB Line";
    begin
        ReadThenWriteSource(L);
        L2.SetCurrentKey(ByRank);
        L2 := L;
        L2.Find('=');
    end;

    [Test]
    procedure FindEqual_CopyAfterSourceWrite_NotRun()
    var
        L: Record "FUB Line";
        L2: Record "FUB Line";
    begin
        ReadThenWriteSource(L);
        L2.Copy(L);
        L2.Find('=');
    end;

    // `>` and `<` after a write of a lookup source in another table, and after the variable's own Modify of the field the
    // lookup reads by: no open probe has them.
    [Test]
    procedure FindGreater_SourceWrittenAfterAGet_NotRun()
    var
        L: Record "FUB Line";
    begin
        ReadThenWriteSource(L);
        L.Find('>');
    end;

    [Test]
    procedure FindLess_SourceWrittenAfterAFindSet_NotRun()
    var
        L: Record "FUB Line";
        S: Record "FUB Source";
    begin
        Seed();
        L.SetCurrentKey(ByRank);
        L.FindSet();
        L.Next();
        S.Get('Y');
        S.Rank := 'T';
        S.Modify();
        L.Find('<');
    end;

    [Test]
    procedure FindGreater_AfterAnotherVariableDeleted_NotRun()
    var
        L: Record "FUB Line";
        Other: Record "FUB Line";
    begin
        ReadE(L);
        Other.Get('F');
        Other.Delete();
        L.Find('>');
    end;

    [Test]
    procedure FindLess_AfterAnotherVariableModified_NotRun()
    var
        L: Record "FUB Line";
        Other: Record "FUB Line";
    begin
        ReadE(L);
        Other.Get('F');
        Other.Link := 'Y';
        Other.Modify();
        L.Find('<');
    end;

    [Test]
    procedure FindGreater_AfterAnotherVariableInserted_NotRun()
    var
        L: Record "FUB Line";
        Other: Record "FUB Line";
    begin
        ReadE(L);
        Other.No := 'G';
        Other.Link := 'Y';
        Other.Insert();
        L.Find('>');
    end;

    [Test]
    procedure FindGreater_AfterOwnModifyOfTheLink_NotRun()
    var
        L: Record "FUB Line";
    begin
        ReadE(L);
        L.Link := 'Y';
        L.Modify();
        L.Find('>');
    end;

    [Test]
    procedure FindLess_AfterOwnModifyOfTheLink_NotRun()
    var
        L: Record "FUB Line";
    begin
        Seed();
        L.SetCurrentKey(ByRank);
        L.FindLast();
        L.Link := 'X';
        L.Modify();
        L.Find('<');
    end;

    [Test]
    procedure FindGreater_AfterOwnModifyThatMovesNoRow_NotRun()
    var
        L: Record "FUB Line";
    begin
        ReadE(L);
        L.Modify();
        L.Find('>');
    end;

    [Test]
    procedure FindLess_AfterOwnModifyThatMovesNoRow_NotRun()
    var
        L: Record "FUB Line";
    begin
        Seed();
        L.SetCurrentKey(ByRank);
        L.FindLast();
        L.Modify();
        L.Find('<');
    end;

    [Test]
    procedure FindEqual_SetPositionAfterOwnModifyThatMovesNoRow_NotRun()
    var
        L: Record "FUB Line";
    begin
        ReadE(L);
        L.Modify();
        L.SetPosition(L.GetPosition());
        L.Find('=');
    end;
}

// A lookup that reads its own table: a write of the table is a write of the lookup source.
table 69615 "FFS Line"
{
    fields
    {
        field(1; No; Code[10]) { }
        field(2; Parent; Code[10]) { }
        field(3; Name; Code[10]) { }
        field(4; ParentName; Code[10]) { FieldClass = FlowField; CalcFormula = lookup("FFS Line".Name where(No = field(Parent))); }
    }
    keys { key(PK; No) { } }
}

codeunit 69614 "FFS Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure ReadFirst(var L: Record "FFS Line")
    begin
        L.DeleteAll();
        Add('P', '', 'R');
        Add('C', 'P', 'S');
        Commit();
        L.SetCurrentKey(ParentName);
        L.SetRange(No, 'C', 'P');
        L.FindFirst();
    end;

    local procedure Add(No: Code[10]; Parent: Code[10]; Name: Code[10])
    var
        L: Record "FFS Line";
    begin
        L.No := No;
        L.Parent := Parent;
        L.Name := Name;
        L.Insert();
    end;

    local procedure Rename(No: Code[10]; Name: Code[10])
    var
        L: Record "FFS Line";
    begin
        L.Get(No);
        L.Name := Name;
        L.Modify();
    end;

    // The served test stands first: after a refused test it would be flagged for that too.
    [Test]
    procedure FindEqual_NoWriteSinceTheRead_FindsIt()
    var
        L: Record "FFS Line";
    begin
        ReadFirst(L);
        if not L.Find('=') then
            Error('not found');
    end;

    [Test]
    procedure FindEqual_ParentRowChanged_NotRun()
    var
        L: Record "FFS Line";
    begin
        ReadFirst(L);
        Rename('P', 'T');
        L.Find('=');
    end;

    [Test]
    procedure FindGreater_ParentRowChanged_NotRun()
    var
        L: Record "FFS Line";
    begin
        ReadFirst(L);
        Rename('P', 'T');
        L.Find('>');
    end;
}
