// Neighbors of al-runner issue 10886: the order of RecordRef.FieldIndex and KeyIndex on a table of an app. The answers are those of corpus
// PRs 2321 (FieldIndexKeyOrder.al), 2336 (FieldIndexFolders.al) and 2338 (ExtensionListOrder.al); a table with extensions of two apps keeps the order by number.
codeunit 50860 "NFI Tests"
{
    Subtype = Test;

    local procedure CheckOrder(var RR: RecordRef; Expected: Text)
    var
        Numbers: Text;
        I: Integer;
    begin
        for I := 1 to RR.FieldCount() do begin
            if I > 1 then
                Numbers += ',';
            Numbers += Format(RR.FieldIndex(I).Number(), 0, 9);
        end;
        if Numbers <> Expected then
            Error('expected %1 but was %2', Expected, Numbers);
    end;

    local procedure CheckKeys(var RR: RecordRef; Expected: Text)
    var
        KR: KeyRef;
        Numbers: Text;
        I: Integer;
    begin
        for I := 1 to RR.KeyCount() do begin
            KR := RR.KeyIndex(I);
            if I > 1 then
                Numbers += ',';
            Numbers += Format(KR.FieldIndex(1).Number(), 0, 9);
        end;
        if Numbers <> Expected then
            Error('expected %1 but was %2', Expected, Numbers);
    end;

    [Test]
    procedure Order_KeyLast()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Key Last");
        CheckOrder(RR, '3,1,2');
    end;

    // No cell has this table yet: the order is read, not checked, and is main's until the cell reads.
    [Test]
    procedure Unread_TableTypeTemporary()
    var
        RR: RecordRef;
        Numbers: Text;
        I: Integer;
    begin
        RR.Open(Database::"NFI Table Type Temp", true);
        for I := 1 to RR.FieldCount() do
            Numbers += Format(RR.FieldIndex(I).Number(), 0, 9);
    end;

    [Test]
    procedure Order_TwoKeys()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Two Keys");
        CheckOrder(RR, '4,2,1,3');
    end;

    [Test]
    procedure Order_DeclaredOrder()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Declared");
        CheckOrder(RR, '3,5,1,2');
    end;

    // The order by number either way.
    [Test]
    procedure Order_KeyFirst()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Key First");
        CheckOrder(RR, '1,2,3');
    end;

    // The FlowFilters and the FlowFields keep the declared order too (Order_FlowDeclared of corpus PR 2321).
    [Test]
    procedure Order_FlowDeclaredOutOfOrder()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Flow");
        CheckOrder(RR, '1,6,4,2,5,3');
    end;

    // So do the fields of a table extension (Order_ExtensionDeclared).
    [Test]
    procedure Order_ExtensionDeclaredOutOfOrder()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Extended");
        CheckOrder(RR, '1,50870,50868,50867');
    end;

    // The table and its extension are in two apps (Order_ExtensionOfOtherApp).
    [Test]
    procedure Order_ExtensionOfOtherApp()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Base One Ext");
        CheckOrder(RR, '3,5,1,50872,50871');
    end;

    // Two extensions, of two apps, keep the order by number: no cell has that.
    [Test]
    procedure Order_ExtensionsOfTwoApps()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Base Two Exts");
        CheckOrder(RR, '1,3,5,50851,50852,50873,50874');
    end;

    // Three extensions of one app, in two files: by file, then by the place in it (Order_ThreeExtensions and Order_ThreeFiles).
    [Test]
    procedure Order_SeveralExtensions()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Several");
        CheckOrder(RR, '1,50882,50881,50880');
    end;

    // By the path of the file, upper and lower case alike (Order_Folders and Order_FileCase of corpus PR 2336).
    [Test]
    procedure Order_FoldersAndCase()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Files");
        CheckOrder(RR, '1,50886,50884,50885');
    end;

    // The path as one string by the codes of its characters, letters as capitals (Order_Characters and Order_PathParts of corpus PR 2336).
    [Test]
    procedure Order_FileNames()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Names");
        CheckOrder(RR, '1,50895,50893,50894,50892,50891');
    end;

    // An extension adds FlowFilters and FlowFields (Order_ExtensionFlow).
    [Test]
    procedure Order_ExtensionFlow()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Ext Flow");
        CheckOrder(RR, '1,4,50875,50878,50876,50879,50877');
    end;

    // A key that an extension adds is not the primary key.
    [Test]
    procedure Order_ExtensionKey()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Ext Key");
        CheckOrder(RR, '3,1,2,50880');
    end;

    [Test]
    procedure Order_Temporary()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Declared", true);
        CheckOrder(RR, '3,5,1,2');
    end;

    [Test]
    procedure Order_GetTable_Variant()
    var
        Row: Record "NFI Declared";
        RR: RecordRef;
        Any: Variant;
    begin
        Any := Row;
        RR.GetTable(Any);
        CheckOrder(RR, '3,5,1,2');
    end;

    // The keys of several extensions go by the path of the file too, upper and lower case alike; $systemId is last (Keys_Files of corpus
    // PR 2338).
    [Test]
    procedure Keys_FoldersAndCase()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Files");
        CheckKeys(RR, '1,50886,50884,50885,2000000000');
    end;

    // Two files whose names give one order in either case, and two extensions in the first (Keys_OneFile).
    [Test]
    procedure Keys_SeveralExtensions()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Several");
        CheckKeys(RR, '1,50882,50881,50880,2000000000');
    end;

    // Extensions of two apps: no cell has that.
    [Test]
    procedure Keys_ExtensionsOfTwoApps()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Base Two Exts");
        CheckKeys(RR, '3,50851,50873,2000000000');
    end;

    // CurrentKeyIndex keeps main's order of the program (the files by the bytes of their paths), when it selects a key and when it tells
    // the current one: no cell reads it with several extensions (al-runner pull request 10899, review round 1, HIGH 3).
    [Test]
    procedure Keys_CurrentKeyIndex()
    var
        RR: RecordRef;
        I: Integer;
        Selected: Text;
    begin
        RR.Open(Database::"NFI Files");
        for I := 1 to RR.KeyCount() do begin
            RR.CurrentKeyIndex(I);
            Selected += RR.CurrentKey() + '=' + Format(RR.CurrentKeyIndex(), 0, 9) + ';';
        end;
        if Selected <> 'A=1;NFI File 50884=2;NFI File 50886=3;NFI File 50885=4;System ID=5;' then
            Error('was %1', Selected);
    end;

    // Two extensions of this app on a table of another app: no cell has that shape, so main's order by number, without a mark (al-runner
    // pull request 10899, review round 1, HIGH 1). By file it would be 3, 5, 1, 50897, 50896.
    [Test]
    procedure Order_OtherAppTwoExtensions()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Dep Two Own");
        CheckOrder(RR, '1,3,5,50896,50897');
    end;

    // A row is filled through FieldIndex and read through the names.
    [Test]
    procedure Write_ThroughTheIndex()
    var
        Row: Record "NFI Declared";
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        RR.Open(Database::"NFI Declared");
        for I := 1 to RR.FieldCount() do begin
            FR := RR.FieldIndex(I);
            FR.Value := I;
        end;
        RR.Insert();
        Row.Get(1);
        if (Row.E <> 2) or (Row.A <> 3) or (Row.B <> 4) then
            Error('was %1 %2 %3', Row.E, Row.A, Row.B);
    end;

    // The system fields follow the last field.
    [Test]
    procedure Index_PastTheCount()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Declared");
        if RR.FieldIndex(RR.FieldCount() + 1).Number() <> 2000000000 then
            Error('was %1', RR.FieldIndex(RR.FieldCount() + 1).Number());
    end;
}
