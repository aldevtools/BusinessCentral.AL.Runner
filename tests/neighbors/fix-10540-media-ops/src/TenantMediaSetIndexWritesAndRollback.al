// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-system-tables
// Scope: in-scope (Tenant Media and Tenant Media Set are Scope = Cloud)
// Fixtures used: Probe Observer (69160); table "LT TM2 Row" (75849) of TenantMediaInsertAndSetReads.al; own objects 75856, 75857, 75859
// Probe: runner issue 10540, round 2 (review findings H3, H4, H5, H6). TenantMediaInsertAndSetReads.al measures the reads of one imported
//        set, Insert and DeleteAll of a row with a fresh set id. This file measures:
//        (H3) the Media Index column of the rows of a set of two and of three imported items (by item, sorted, in the order of the
//        Media Index key), SetRange on one value and on a range, Get by the primary key (ID, Media ID), the index after
//        MediaSet.Remove of the first item, and two sets in one session;
//        (H4) a row inserted into a set the owner holds (with the id of an item and with a new id), Delete of one stored row, Modify of
//        a stored row, SetRange and SetFilter on the Media ID column of the Record directly;
//        (H5) the rows of a set whose import was rolled back (an error after ImportStream: in a Codeunit.Run, in an asserterror, stored
//        and temporary record) and the unfiltered count before and after (relations only: Tenant Media Set can hold rows of other tests);
//        (H6) what a set shows and does after the Tenant Media row of one of its items was deleted: Count, Item, set rows, Remove of the
//        deleted and of the other item, ImportStream, Insert, FindOrphans, Delete of the owner row, Clear and Modify of the field.
//        Every case runs in its own Codeunit.Run, so the error BC raises (if any) is observed and the test goes on.
//        Media ids are GUIDs and are never printed: relations only (which item, item numbers).
// Facts: see the Expect lines. BC 27.5, 28.5 and 29.0 measured the same; the unfiltered row counts of Tenant Media Set are environment data and are ignored.
// BC versions: 27, 28, 29

codeunit 75856 "LT TMX Step"
{
    var
        Prep: Text;
        Op: Text;
        Result: Text;
        SetGuid: Guid;
        Set2Guid: Guid;
        Item: array[3] of Guid;
        Set2Item: array[2] of Guid;
        NewId: Guid;
        OwnerId: Integer;
        ImportedItems: Integer;

    procedure SetStep(NewPrep: Text; NewOp: Text)
    begin
        Prep := NewPrep;
        Op := NewOp;
        Result := '';
    end;

    procedure GetResult(): Text
    begin
        exit(Result);
    end;

    procedure GetSetGuid(): Guid
    begin
        exit(SetGuid);
    end;

    procedure GetItem(Index: Integer): Guid
    begin
        exit(Item[Index]);
    end;

    local procedure TextStream(var TempBlob: Codeunit "Temp Blob"; var InS: InStream)
    var
        OutS: OutStream;
    begin
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText('tmx content');
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
    end;

    // The name of an id relative to the imported items.
    local procedure Named(Id: Guid): Text
    begin
        if IsNullGuid(Id) then
            exit('null');
        if Id = Item[1] then
            exit('item1');
        if Id = Item[2] then
            exit('item2');
        if Id = Item[3] then
            exit('item3');
        if Id = Set2Item[1] then
            exit('set2 item1');
        if Id = Set2Item[2] then
            exit('set2 item2');
        if Id = NewId then
            exit('new');
        if Id = SetGuid then
            exit('set');
        exit('other');
    end;

    local procedure Import(var Row: Record "LT TM2 Row"; Count: Integer; var SetId: Guid; var Items: array[3] of Guid)
    var
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        I: Integer;
    begin
        for I := 1 to Count do begin
            TextStream(TempBlob, InS);
            Row.Pics.ImportStream(InS, 'i' + Format(I));
        end;
        Row.Modify();
        SetId := Row.Pics.MediaId();
        for I := 1 to Count do
            Items[I] := Row.Pics.Item(I);
    end;

    local procedure NewOwner(var Row: Record "LT TM2 Row"; Id: Integer)
    begin
        Row.Init();
        Row.Id := Id;
        Row.Insert();
    end;

    local procedure Prepare()
    var
        Row: Record "LT TM2 Row";
        Row2: Record "LT TM2 Row";
        TM: Record "Tenant Media";
        Items2: array[3] of Guid;
    begin
        NewId := CreateGuid();
        OwnerId := 2;
        Row.DeleteAll();
        NewOwner(Row, OwnerId);
        if StrPos(Prep, 'import3') > 0 then
            ImportedItems := 3
        else
            if StrPos(Prep, 'import2') > 0 then
                ImportedItems := 2;
        if ImportedItems > 0 then
            Import(Row, ImportedItems, SetGuid, Item);
        if StrPos(Prep, 'two sets') > 0 then begin
            NewOwner(Row2, 4);
            Import(Row2, 2, Set2Guid, Items2);
            Set2Item[1] := Items2[1];
            Set2Item[2] := Items2[2];
        end;
        if StrPos(Prep, 'remove1') > 0 then begin
            Row.Get(OwnerId);
            Row.Pics.Remove(Item[1]);
            Row.Modify();
        end;
        if (StrPos(Prep, 'delete1') > 0) or (StrPos(Prep, 'deleteboth') > 0) then begin
            TM.Get(Item[1]);
            TM.Delete();
        end;
        if (StrPos(Prep, 'delete2') > 0) or (StrPos(Prep, 'deleteboth') > 0) then begin
            TM.Get(Item[2]);
            TM.Delete();
        end;
    end;

    local procedure SetRows(Id: Guid): Integer
    var
        TMS: Record "Tenant Media Set";
    begin
        TMS.SetRange(ID, Id);
        exit(TMS.Count());
    end;

    [TryFunction]
    local procedure TryCount(var N: Integer)
    var
        Row: Record "LT TM2 Row";
    begin
        Row.Get(OwnerId);
        N := Row.Pics.Count();
    end;

    [TryFunction]
    local procedure TryItem(Index: Integer; var Id: Guid)
    var
        Row: Record "LT TM2 Row";
    begin
        Row.Get(OwnerId);
        Id := Row.Pics.Item(Index);
    end;

    local procedure CountText(): Text
    var
        N: Integer;
    begin
        if TryCount(N) then
            exit(Format(N));
        exit('error: ' + GetLastErrorText());
    end;

    local procedure ItemText(Index: Integer): Text
    var
        Id: Guid;
    begin
        if TryItem(Index, Id) then
            exit(Named(Id));
        exit('error: ' + GetLastErrorText());
    end;

    local procedure TmRows(): Text
    var
        TM: Record "Tenant Media";
        Facts: Text;
        I: Integer;
    begin
        for I := 1 to ImportedItems do
            Facts += ' tm' + Format(I) + '=' + Format(TM.Get(Item[I]));
        exit(Facts);
    end;

    local procedure Snapshot(): Text
    begin
        exit('count=' + CountText() + ' rows=' + Format(SetRows(SetGuid)) + TmRows());
    end;

    local procedure IndexOf(Id: Guid): Text
    var
        TMS: Record "Tenant Media Set";
    begin
        if TMS.Get(SetGuid, Id) then
            exit(IdxText(TMS."Media Index"));
        exit('no row');
    end;

    // The imported Media Index values are large and differ per run: small values are kept, large ones are told apart as 'big'.
    local procedure IdxText(Value: BigInteger): Text
    begin
        if Value < 1000 then
            exit(Format(Value));
        exit('big');
    end;

    local procedure ImportOrderAscending(): Text
    var
        TMS: Record "Tenant Media Set";
        Previous: BigInteger;
        I: Integer;
    begin
        for I := 1 to ImportedItems do
            if TMS.Get(SetGuid, Item[I]) then begin
                if TMS."Media Index" <= Previous then
                    exit('No');
                Previous := TMS."Media Index";
            end;
        exit('Yes');
    end;

    local procedure ItemsWithIndex(var TMS: Record "Tenant Media Set"): Text
    var
        Facts: Text;
    begin
        if TMS.FindSet() then
            repeat
                Facts += ' ' + Named(TMS."Media ID".MediaId());
            until TMS.Next() = 0;
        exit('rows=' + Format(TMS.Count()) + ':' + Facts);
    end;

    local procedure SortedIndexes(): Text
    var
        TMS: Record "Tenant Media Set";
        Values: List of [BigInteger];
        I: Integer;
        J: Integer;
        Hold: BigInteger;
        Facts: Text;
    begin
        TMS.SetRange(ID, SetGuid);
        if TMS.FindSet() then
            repeat
                Values.Add(TMS."Media Index");
            until TMS.Next() = 0;
        for I := 1 to Values.Count() do
            for J := I + 1 to Values.Count() do
                if Values.Get(J) < Values.Get(I) then begin
                    Hold := Values.Get(I);
                    Values.Set(I, Values.Get(J));
                    Values.Set(J, Hold);
                end;
        for I := 1 to Values.Count() do
            Facts += ' ' + IdxText(Values.Get(I));
        exit('n=' + Format(Values.Count()) + ':' + Facts);
    end;

    local procedure FilterIndex(Value: Integer): Text
    var
        TMS: Record "Tenant Media Set";
    begin
        TMS.SetRange(ID, SetGuid);
        TMS.SetRange("Media Index", Value);
        if TMS.FindFirst() then
            exit('count=' + Format(TMS.Count()) + ' first=' + Named(TMS."Media ID".MediaId()));
        exit('count=' + Format(TMS.Count()));
    end;

    local procedure MediaIdField(var TMS: Record "Tenant Media Set"; Id: Guid)
    var
        RecRef: RecordRef;
        FR: FieldRef;
    begin
        RecRef.GetTable(TMS);
        FR := RecRef.Field(TMS.FieldNo("Media ID"));
        FR.Value := Id;
        RecRef.SetTable(TMS);
    end;

    trigger OnRun()
    var
        TMS: Record "Tenant Media Set";
        TMS2: Record "Tenant Media Set";
        Row: Record "LT TM2 Row";
        TempRow: Record "LT TM2 Row" temporary;
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        Ok: Boolean;
    begin
        Prepare();
        case Op of
            // ---- H3
            'index by item':
                Result := 'item1=' + IndexOf(Item[1]) + ' item2=' + IndexOf(Item[2]) + ' item3=' + IndexOf(Item[3]) + ' ascending in import order=' + ImportOrderAscending();
            'index sorted':
                Result := SortedIndexes();
            'index key order':
                begin
                    TMS.SetCurrentKey("Media Index");
                    TMS.SetRange(ID, SetGuid);
                    Result := ItemsWithIndex(TMS);
                end;
            'index key order descending':
                begin
                    TMS.SetCurrentKey("Media Index");
                    TMS.SetRange(ID, SetGuid);
                    TMS.Ascending(false);
                    Result := ItemsWithIndex(TMS);
                end;
            'index filter 0':
                Result := FilterIndex(0);
            'index filter 1':
                Result := FilterIndex(1);
            'index filter 2':
                Result := FilterIndex(2);
            'index filter 3':
                Result := FilterIndex(3);
            'index filter 4':
                Result := FilterIndex(4);
            'index range 2 to 100':
                begin
                    TMS.SetRange(ID, SetGuid);
                    TMS.SetRange("Media Index", 2, 100);
                    Result := ItemsWithIndex(TMS);
                end;
            'index filter greater 0':
                begin
                    TMS.SetRange(ID, SetGuid);
                    TMS.SetFilter("Media Index", '>0');
                    Result := 'count=' + Format(TMS.Count());
                end;
            'index first last':
                begin
                    TMS.SetCurrentKey("Media Index");
                    TMS.SetRange(ID, SetGuid);
                    TMS.FindFirst();
                    Result := 'first=' + Named(TMS."Media ID".MediaId()) + ' index=' + IdxText(TMS."Media Index");
                    TMS.FindLast();
                    Result += ' last=' + Named(TMS."Media ID".MediaId()) + ' index=' + IdxText(TMS."Media Index");
                end;
            'index second set':
                begin
                    TMS.SetRange(ID, Set2Guid);
                    TMS.SetCurrentKey("Media Index");
                    Result := ItemsWithIndex(TMS) + ' / first set sorted' + SortedIndexes();
                    Result += ' / set2 item1=' + Format(TMS.Get(Set2Guid, Set2Item[1]));
                    Result += ' index=' + IdxText(TMS."Media Index");
                    Result += ' / set2 item2=' + Format(TMS.Get(Set2Guid, Set2Item[2]));
                    Result += ' index=' + IdxText(TMS."Media Index");
                end;
            // ---- H4
            'ins dup false', 'ins dup true':
                begin
                    TMS.Init();
                    TMS.ID := SetGuid;
                    MediaIdField(TMS, Item[1]);
                    Ok := TMS.Insert(Op = 'ins dup true');
                    Result := 'insert=' + Format(Ok) + ' / rows=' + Format(SetRows(SetGuid)) + ' count=' + CountText();
                end;
            'ins new false', 'ins new true':
                begin
                    TMS.Init();
                    TMS.ID := SetGuid;
                    MediaIdField(TMS, NewId);
                    Ok := TMS.Insert(Op = 'ins new true');
                    Result := 'insert=' + Format(Ok) + ' / rows=' + Format(SetRows(SetGuid)) + ' count=' + CountText() + ' index=' + IdxText(TMS."Media Index");
                end;
            'ins new then read':
                begin
                    TMS.Init();
                    TMS.ID := SetGuid;
                    MediaIdField(TMS, NewId);
                    TMS.Insert();
                    Result := 'get=' + Format(TMS.Get(SetGuid, NewId)) + ' index=' + IdxText(TMS."Media Index") + ' / item2 index=' + IndexOf(Item[2]);
                end;
            'del one false', 'del one true':
                begin
                    TMS.Get(SetGuid, Item[1]);
                    Ok := TMS.Delete(Op = 'del one true');
                    Result := 'delete=' + Format(Ok) + ' / ' + Snapshot() + ' item1=' + ItemText(1) + ' item2=' + ItemText(2);
                end;
            'del one then others':
                begin
                    TMS.Get(SetGuid, Item[1]);
                    TMS.Delete();
                    Result := 'index item2=' + IndexOf(Item[2]) + ' item1=' + IndexOf(Item[1]);
                end;
            'mod company false', 'mod company true':
                begin
                    TMS.Get(SetGuid, Item[1]);
                    TMS."Company Name" := 'tmx';
                    Ok := TMS.Modify(Op = 'mod company true');
                    TMS.Get(SetGuid, Item[1]);
                    Result := 'modify=' + Format(Ok) + ' company=' + TMS."Company Name";
                end;
            'mod index':
                begin
                    TMS.Get(SetGuid, Item[1]);
                    TMS."Media Index" := 7;
                    Ok := TMS.Modify();
                    Result := 'modify=' + Format(Ok) + ' index item1=' + IndexOf(Item[1]);
                end;
            // Record.SetRange / SetFilter with a Guid on the Media ID column do not compile (AL0193, must-not-compile case):
            // a Media value of another record, and a Text filter, do.
            'rec setrange media value':
                begin
                    TMS2.Get(SetGuid, Item[1]);
                    TMS.SetRange("Media ID", TMS2."Media ID");
                    Result := 'count=' + Format(TMS.Count());
                    TMS.SetRange(ID, SetGuid);
                    Result += ' with set=' + Format(TMS.Count());
                    TMS2.Get(SetGuid, Item[2]);
                    TMS.SetRange("Media ID", TMS2."Media ID");
                    Result += ' item2=' + Format(TMS.Count());
                end;
            'rec setrange media value unheld':
                begin
                    TMS2.Get(SetGuid, Item[1]);
                    TMS.SetRange(ID, CreateGuid());
                    TMS.SetRange("Media ID", TMS2."Media ID");
                    Result := 'count=' + Format(TMS.Count());
                end;
            'rec setfilter text':
                begin
                    TMS.SetRange(ID, SetGuid);
                    TMS.SetFilter("Media ID", Format(Item[1]));
                    Result := 'count=' + Format(TMS.Count());
                end;
            'rec setfilter text or':
                begin
                    TMS.SetRange(ID, SetGuid);
                    TMS.SetFilter("Media ID", Format(Item[1]) + '|' + Format(Item[2]));
                    Result := 'count=' + Format(TMS.Count());
                end;
            'rec setfilter media value':
                begin
                    TMS2.Get(SetGuid, Item[1]);
                    TMS.SetRange(ID, SetGuid);
                    TMS.SetFilter("Media ID", '%1', TMS2."Media ID");
                    Result := 'count=' + Format(TMS.Count());
                end;
            // ---- H5: the import is followed by an error
            'import then error':
                begin
                    Row.DeleteAll();
                    NewOwner(Row, 6);
                    Import(Row, 2, SetGuid, Item);
                    Error('stop after import');
                end;
            'import without modify then error':
                begin
                    Row.DeleteAll();
                    NewOwner(Row, 6);
                    TextStream(TempBlob, InS);
                    Row.Pics.ImportStream(InS, 'x');
                    SetGuid := Row.Pics.MediaId();
                    Item[1] := Row.Pics.Item(1);
                    Error('stop after import');
                end;
            'import temp then error':
                begin
                    NewOwner(TempRow, 6);
                    Import(TempRow, 2, SetGuid, Item);
                    Error('stop after import');
                end;
            'import then commit rows':
                begin
                    Row.DeleteAll();
                    NewOwner(Row, 6);
                    Import(Row, 2, SetGuid, Item);
                    Result := 'rows=' + Format(SetRows(SetGuid));
                end;
            // ---- H6: after the Delete of a Tenant Media row of an item (Prep delete1, delete2 or deleteboth)
            'after snapshot':
                Result := Snapshot() + ' item1=' + ItemText(1) + ' item2=' + ItemText(2);
            'after remove deleted':
                begin
                    Row.Get(OwnerId);
                    Ok := Row.Pics.Remove(Item[1]);
                    Row.Modify();
                    Result := 'remove=' + Format(Ok) + ' / ' + Snapshot();
                end;
            'after remove other':
                begin
                    Row.Get(OwnerId);
                    Ok := Row.Pics.Remove(Item[2]);
                    Row.Modify();
                    Result := 'remove=' + Format(Ok) + ' / ' + Snapshot();
                end;
            'after import':
                begin
                    Row.Get(OwnerId);
                    TextStream(TempBlob, InS);
                    Row.Pics.ImportStream(InS, 'more');
                    Row.Modify();
                    Result := Snapshot();
                end;
            'after insert deleted id':
                begin
                    Row.Get(OwnerId);
                    Ok := Row.Pics.Insert(Item[1]);
                    Row.Modify();
                    Result := 'insert=' + Format(Ok) + ' / ' + Snapshot();
                end;
            'after orphans':
                Result := 'set in orphans=' + Format(MediaSet.FindOrphans().Contains(SetGuid));
            'after owner delete':
                begin
                    Row.Get(OwnerId);
                    Row.Delete();
                    Result := 'rows=' + Format(SetRows(SetGuid)) + TmRows();
                end;
            'after clear modify':
                begin
                    Row.Get(OwnerId);
                    Clear(Row.Pics);
                    Row.Modify();
                    Result := 'rows=' + Format(SetRows(SetGuid)) + TmRows();
                end;
            'after modify only':
                begin
                    Row.Get(OwnerId);
                    Ok := Row.Modify();
                    Result := 'modify=' + Format(Ok) + ' / ' + Snapshot();
                end;
            'after get and read':
                begin
                    Row.Get(OwnerId);
                    Result := 'hv=' + Format(Row.Pics.Count() > 0) + ' mediaid eq set=' + Format(Row.Pics.MediaId() = SetGuid);
                end;
        end;
    end;
}

codeunit 75857 "LT TMS Index And Writes"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";

    local procedure Run(Name: Text; var StepCu: Codeunit "LT TMX Step")
    begin
        ClearLastError();
        if StepCu.Run() then
            Observer.Observe(Name, 'ok: ' + StepCu.GetResult())
        else
            Observer.Observe(Name, 'error: ' + GetLastErrorText() + ' | ' + GetLastErrorCode());
    end;

    local procedure One(Prep: Text; Op: Text)
    var
        StepCu: Codeunit "LT TMX Step";
    begin
        StepCu.SetStep(Prep, Op);
        Run(Prep + ': ' + Op, StepCu);
    end;

    [Test]
    procedure MediaIndex_TwoItems()
    begin
        Clear(Observer);
        One('import2', 'index by item');
        One('import2', 'index sorted');
        One('import2', 'index key order');
        One('import2', 'index key order descending');
        One('import2', 'index filter 0');
        One('import2', 'index filter 1');
        One('import2', 'index filter 2');
        One('import2', 'index filter 3');
        One('import2', 'index range 2 to 100');
        One('import2', 'index filter greater 0');
        One('import2', 'index first last');
        Observer.Expect('import2: index by item', 'ok: item1=big item2=big item3=no row ascending in import order=Yes');
        Observer.Expect('import2: index sorted', 'ok: n=2: big big');
        Observer.Expect('import2: index key order', 'ok: rows=2: item1 item2');
        Observer.Expect('import2: index key order descending', 'ok: rows=2: item2 item1');
        Observer.Expect('import2: index filter 0', 'ok: count=0');
        Observer.Expect('import2: index filter 1', 'ok: count=0');
        Observer.Expect('import2: index filter 2', 'ok: count=0');
        Observer.Expect('import2: index filter 3', 'ok: count=0');
        Observer.Expect('import2: index range 2 to 100', 'ok: rows=0:');
        Observer.Expect('import2: index filter greater 0', 'ok: count=2');
        Observer.Expect('import2: index first last', 'ok: first=item1 index=big last=item2 index=big');
        Observer.Verify();
    end;

    [Test]
    procedure MediaIndex_ThreeItems()
    begin
        Clear(Observer);
        One('import3', 'index by item');
        One('import3', 'index sorted');
        One('import3', 'index key order');
        One('import3', 'index filter 1');
        One('import3', 'index filter 2');
        One('import3', 'index filter 3');
        One('import3', 'index filter 4');
        One('import3', 'index range 2 to 100');
        One('import3', 'index first last');
        Observer.Expect('import3: index by item', 'ok: item1=big item2=big item3=big ascending in import order=Yes');
        Observer.Expect('import3: index sorted', 'ok: n=3: big big big');
        Observer.Expect('import3: index key order', 'ok: rows=3: item1 item2 item3');
        Observer.Expect('import3: index filter 1', 'ok: count=0');
        Observer.Expect('import3: index filter 2', 'ok: count=0');
        Observer.Expect('import3: index filter 3', 'ok: count=0');
        Observer.Expect('import3: index filter 4', 'ok: count=0');
        Observer.Expect('import3: index range 2 to 100', 'ok: rows=0:');
        Observer.Expect('import3: index first last', 'ok: first=item1 index=big last=item3 index=big');
        Observer.Verify();
    end;

    [Test]
    procedure MediaIndex_AfterRemoveOfFirstItem()
    begin
        Clear(Observer);
        One('import3 remove1', 'index by item');
        One('import3 remove1', 'index sorted');
        One('import3 remove1', 'index key order');
        One('import2 remove1', 'index by item');
        One('import2 remove1', 'index filter 1');
        One('import2 remove1', 'index filter 2');
        Observer.Expect('import3 remove1: index by item', 'ok: item1=no row item2=big item3=big ascending in import order=Yes');
        Observer.Expect('import3 remove1: index sorted', 'ok: n=2: big big');
        Observer.Expect('import3 remove1: index key order', 'ok: rows=2: item2 item3');
        Observer.Expect('import2 remove1: index by item', 'ok: item1=no row item2=big item3=no row ascending in import order=Yes');
        Observer.Expect('import2 remove1: index filter 1', 'ok: count=0');
        Observer.Expect('import2 remove1: index filter 2', 'ok: count=0');
        Observer.Verify();
    end;

    [Test]
    procedure MediaIndex_TwoSets()
    begin
        Clear(Observer);
        One('import2 two sets', 'index second set');
        One('import2 two sets', 'index by item');
        One('import2 two sets', 'index sorted');
        Observer.Expect('import2 two sets: index second set', 'ok: rows=2: set2 item1 set2 item2 / first set sortedn=2: big big / set2 item1=Yes index=big / set2 item2=Yes index=big');
        Observer.Expect('import2 two sets: index by item', 'ok: item1=big item2=big item3=no row ascending in import order=Yes');
        Observer.Expect('import2 two sets: index sorted', 'ok: n=2: big big');
        Observer.Verify();
    end;

    [Test]
    procedure SetRow_Insert_IntoHeldSet()
    begin
        Clear(Observer);
        One('import2', 'ins dup false');
        One('import2', 'ins dup true');
        One('import2', 'ins new false');
        One('import2', 'ins new true');
        One('import2', 'ins new then read');
        Observer.Expect('import2: ins dup false', 'ok: insert=No / rows=2 count=2');
        Observer.Expect('import2: ins dup true', 'ok: insert=No / rows=2 count=2');
        Observer.Expect('import2: ins new false', 'ok: insert=Yes / rows=3 count=3 index=0');
        Observer.Expect('import2: ins new true', 'ok: insert=Yes / rows=3 count=3 index=0');
        Observer.Expect('import2: ins new then read', 'ok: get=Yes index=0 / item2 index=big');
        Observer.Verify();
    end;

    [Test]
    procedure SetRow_Delete_One()
    begin
        Clear(Observer);
        One('import2', 'del one false');
        One('import2', 'del one true');
        One('import2', 'del one then others');
        One('import3', 'del one false');
        Observer.Expect('import2: del one false', 'ok: delete=Yes / count=1 rows=1 tm1=Yes tm2=Yes item1=item2 item2=error: Argument was out of range: index.');
        Observer.Expect('import2: del one true', 'ok: delete=Yes / count=1 rows=1 tm1=Yes tm2=Yes item1=item2 item2=error: Argument was out of range: index.');
        Observer.Expect('import2: del one then others', 'ok: index item2=big item1=no row');
        Observer.Expect('import3: del one false', 'ok: delete=Yes / count=2 rows=2 tm1=Yes tm2=Yes tm3=Yes item1=item2 item2=item3');
        Observer.Verify();
    end;

    [Test]
    procedure SetRow_Modify()
    begin
        Clear(Observer);
        One('import2', 'mod company false');
        One('import2', 'mod company true');
        One('import2', 'mod index');
        Observer.Expect('import2: mod company false', 'ok: modify=Yes company=tmx');
        Observer.Expect('import2: mod company true', 'ok: modify=Yes company=tmx');
        Observer.Expect('import2: mod index', 'ok: modify=Yes index item1=7');
        Observer.Verify();
    end;

    [Test]
    procedure SetRow_MediaIdFilterOnRecord()
    begin
        Clear(Observer);
        One('import2', 'rec setrange media value');
        One('import2', 'rec setrange media value unheld');
        One('import2', 'rec setfilter text');
        One('import2', 'rec setfilter text or');
        One('import2', 'rec setfilter media value');
        Observer.Expect('import2: rec setrange media value', 'ok: count=1 with set=1 item2=1');
        Observer.Expect('import2: rec setrange media value unheld', 'ok: count=0');
        Observer.Expect('import2: rec setfilter text', 'ok: count=1');
        Observer.Expect('import2: rec setfilter text or', 'ok: count=2');
        Observer.Expect('import2: rec setfilter media value', 'ok: count=1');
        Observer.Verify();
    end;
}

codeunit 75859 "LT TMS Rollback And Delete"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";

    local procedure Run(Name: Text; var StepCu: Codeunit "LT TMX Step")
    begin
        ClearLastError();
        if StepCu.Run() then
            Observer.Observe(Name, 'ok: ' + StepCu.GetResult())
        else
            Observer.Observe(Name, 'error: ' + GetLastErrorText() + ' | ' + GetLastErrorCode());
    end;

    local procedure One(Prep: Text; Op: Text)
    var
        StepCu: Codeunit "LT TMX Step";
    begin
        StepCu.SetStep(Prep, Op);
        Run(Prep + ': ' + Op, StepCu);
    end;

    local procedure RowsOf(SetId: Guid): Integer
    var
        TMS: Record "Tenant Media Set";
    begin
        TMS.SetRange(ID, SetId);
        exit(TMS.Count());
    end;

    local procedure TmRow(Id: Guid): Text
    var
        TM: Record "Tenant Media";
    begin
        exit(Format(TM.Get(Id)));
    end;

    // The import followed by an error in a Codeunit.Run: rows of the set, rows of the item, unfiltered count before and after.
    local procedure RolledBack(Op: Text)
    var
        TMS: Record "Tenant Media Set";
        StepCu: Codeunit "LT TMX Step";
        Before: Integer;
    begin
        Before := TMS.Count();
        StepCu.SetStep('', Op);
        Run(Op, StepCu);
        Observer.Observe(Op + ': set rows', Format(RowsOf(StepCu.GetSetGuid())));
        Observer.Observe(Op + ': item 1 tm row', TmRow(StepCu.GetItem(1)));
        TMS.Reset();
        Observer.Observe(Op + ': unfiltered count equals count before', Format(TMS.Count() = Before));
    end;

    [Test]
    procedure Import_ThenCodeunitError_RowsAfterRollback()
    begin
        Clear(Observer);
        RolledBack('import then error');
        RolledBack('import without modify then error');
        RolledBack('import temp then error');
        Observer.Expect('import then error', 'error: stop after import | Dialog');
        Observer.Expect('import then error: set rows', '0');
        Observer.Expect('import then error: item 1 tm row', 'No');
        Observer.Expect('import then error: unfiltered count equals count before', 'Yes');
        Observer.Expect('import without modify then error', 'error: stop after import | Dialog');
        Observer.Expect('import without modify then error: set rows', '0');
        Observer.Expect('import without modify then error: item 1 tm row', 'No');
        Observer.Expect('import without modify then error: unfiltered count equals count before', 'Yes');
        Observer.Expect('import temp then error', 'error: stop after import | Dialog');
        Observer.Expect('import temp then error: set rows', '0');
        Observer.Expect('import temp then error: item 1 tm row', 'No');
        Observer.Expect('import temp then error: unfiltered count equals count before', 'Yes');
        Observer.Verify();
    end;

    local procedure ImportThenFail(var SetId: Guid; var ItemId: Guid)
    var
        Row: Record "LT TM2 Row";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        OutS: OutStream;
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 8;
        Row.Insert();
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText('tmx content');
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        Row.Pics.ImportStream(InS, 'x');
        Row.Modify();
        SetId := Row.Pics.MediaId();
        ItemId := Row.Pics.Item(1);
        Error('stop after import');
    end;

    [Test]
    procedure Import_ThenAssertError_RowsAfterRollback()
    var
        TMS: Record "Tenant Media Set";
        SetId: Guid;
        ItemId: Guid;
        Before: Integer;
    begin
        Clear(Observer);
        Before := TMS.Count();
        asserterror ImportThenFail(SetId, ItemId);
        Observer.Observe('assert error: set rows', Format(RowsOf(SetId)));
        Observer.Observe('assert error: item 1 tm row', TmRow(ItemId));
        TMS.Reset();
        Observer.Observe('assert error: unfiltered count equals count before', Format(TMS.Count() = Before));
        Observer.Expect('assert error: set rows', '0');
        Observer.Expect('assert error: item 1 tm row', 'No');
        Observer.Expect('assert error: unfiltered count equals count before', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Import_Committed_RowsStay()
    begin
        Clear(Observer);
        One('', 'import then commit rows');
        Observer.Expect(': import then commit rows', 'ok: rows=2');
        Observer.Verify();
    end;

    // An unfiltered read in a test that imports nothing: relations only (the table can hold rows of other tests).
    [Test]
    procedure UnfilteredRead_NoImport()
    var
        TMS: Record "Tenant Media Set";
        Count1: Integer;
        Count2: Integer;
        Loop: Integer;
    begin
        Clear(Observer);
        Count1 := TMS.Count();
        Observer.Observe('findset equals not isempty', Format(TMS.FindSet() = not TMS.IsEmpty()));
        if TMS.FindSet() then
            repeat
                Loop += 1;
            until TMS.Next() = 0;
        Observer.Observe('loop equals count', Format(Loop = Count1));
        Observer.Observe('count equals itself', Format(TMS.Count() = Count1));
        Observer.Observe('findfirst equals not isempty', Format(TMS.FindFirst() = not TMS.IsEmpty()));
        Count2 := Count1;
        Observer.Observe('env unfiltered isempty', Format(TMS.IsEmpty()));
        Observer.Observe('env unfiltered count', Format(Count2));
        Observer.Expect('findset equals not isempty', 'Yes');
        Observer.Expect('loop equals count', 'Yes');
        Observer.Expect('count equals itself', 'Yes');
        Observer.Expect('findfirst equals not isempty', 'Yes');
        Observer.Ignore('env unfiltered isempty'); // environment data: observed, not asserted
        Observer.Ignore('env unfiltered count'); // environment data: observed, not asserted
        Observer.Verify();
    end;

    local procedure Matrix(Prep: Text)
    begin
        One(Prep, 'after snapshot');
        One(Prep, 'after remove deleted');
        One(Prep, 'after remove other');
        One(Prep, 'after import');
        One(Prep, 'after insert deleted id');
        One(Prep, 'after orphans');
        One(Prep, 'after owner delete');
        One(Prep, 'after clear modify');
        One(Prep, 'after modify only');
        One(Prep, 'after get and read');
    end;

    [Test]
    procedure AfterItemRowDelete_FirstItem()
    begin
        Clear(Observer);
        Matrix('import2 delete1');
        Observer.Expect('import2 delete1: after snapshot', 'ok: count=2 rows=2 tm1=No tm2=Yes item1=item1 item2=item2');
        Observer.Expect('import2 delete1: after remove deleted', 'ok: remove=Yes / count=1 rows=1 tm1=No tm2=Yes');
        Observer.Expect('import2 delete1: after remove other', 'ok: remove=Yes / count=1 rows=1 tm1=No tm2=Yes');
        Observer.Expect('import2 delete1: after import', 'ok: count=3 rows=3 tm1=No tm2=Yes');
        Observer.Expect('import2 delete1: after insert deleted id', 'ok: insert=No / count=2 rows=2 tm1=No tm2=Yes');
        Observer.Expect('import2 delete1: after orphans', 'ok: set in orphans=No');
        Observer.Expect('import2 delete1: after owner delete', 'ok: rows=0 tm1=No tm2=No');
        Observer.Expect('import2 delete1: after clear modify', 'ok: rows=0 tm1=No tm2=No');
        Observer.Expect('import2 delete1: after modify only', 'ok: modify=Yes / count=2 rows=2 tm1=No tm2=Yes');
        Observer.Expect('import2 delete1: after get and read', 'ok: hv=Yes mediaid eq set=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure AfterItemRowDelete_SecondItem()
    begin
        Clear(Observer);
        Matrix('import2 delete2');
        Observer.Expect('import2 delete2: after snapshot', 'ok: count=2 rows=2 tm1=Yes tm2=No item1=item1 item2=item2');
        Observer.Expect('import2 delete2: after remove deleted', 'ok: remove=Yes / count=1 rows=1 tm1=Yes tm2=No');
        Observer.Expect('import2 delete2: after remove other', 'ok: remove=Yes / count=1 rows=1 tm1=Yes tm2=No');
        Observer.Expect('import2 delete2: after import', 'ok: count=3 rows=3 tm1=Yes tm2=No');
        Observer.Expect('import2 delete2: after insert deleted id', 'ok: insert=No / count=2 rows=2 tm1=Yes tm2=No');
        Observer.Expect('import2 delete2: after orphans', 'ok: set in orphans=No');
        Observer.Expect('import2 delete2: after owner delete', 'ok: rows=0 tm1=No tm2=No');
        Observer.Expect('import2 delete2: after clear modify', 'ok: rows=0 tm1=No tm2=No');
        Observer.Expect('import2 delete2: after modify only', 'ok: modify=Yes / count=2 rows=2 tm1=Yes tm2=No');
        Observer.Expect('import2 delete2: after get and read', 'ok: hv=Yes mediaid eq set=Yes');
        Observer.Verify();
    end;

    [Test]
    procedure AfterItemRowDelete_BothItems()
    begin
        Clear(Observer);
        Matrix('import2 deleteboth');
        Observer.Expect('import2 deleteboth: after snapshot', 'ok: count=2 rows=2 tm1=No tm2=No item1=item1 item2=item2');
        Observer.Expect('import2 deleteboth: after remove deleted', 'ok: remove=Yes / count=1 rows=1 tm1=No tm2=No');
        Observer.Expect('import2 deleteboth: after remove other', 'ok: remove=Yes / count=1 rows=1 tm1=No tm2=No');
        Observer.Expect('import2 deleteboth: after import', 'ok: count=3 rows=3 tm1=No tm2=No');
        Observer.Expect('import2 deleteboth: after insert deleted id', 'ok: insert=No / count=2 rows=2 tm1=No tm2=No');
        Observer.Expect('import2 deleteboth: after orphans', 'ok: set in orphans=No');
        Observer.Expect('import2 deleteboth: after owner delete', 'ok: rows=0 tm1=No tm2=No');
        Observer.Expect('import2 deleteboth: after clear modify', 'ok: rows=0 tm1=No tm2=No');
        Observer.Expect('import2 deleteboth: after modify only', 'ok: modify=Yes / count=2 rows=2 tm1=No tm2=No');
        Observer.Expect('import2 deleteboth: after get and read', 'ok: hv=Yes mediaid eq set=Yes');
        Observer.Verify();
    end;
}
