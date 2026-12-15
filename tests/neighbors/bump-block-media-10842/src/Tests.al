codeunit 50238 "NB DAM Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Items: List of [Guid];
        ItemNames: List of [Text];
        PicIds: List of [Guid];

    local procedure Png(var TempBlob: Codeunit "Temp Blob"; var Ins: InStream)
    var
        Base64: Codeunit "Base64 Convert";
        Out: OutStream;
    begin
        Clear(TempBlob);
        TempBlob.CreateOutStream(Out);
        Base64.FromBase64('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==', Out);
        TempBlob.CreateInStream(Ins);
    end;

    local procedure Clean()
    var
        Plain: Record "NB DAM Plain";
        Trig: Record "NB DAM Trig";
        Sub: Record "NB DAM Sub";
        Ext: Record "NB DAM Ext";
        PicOnly: Record "NB DAM PicOnly";
        Two: Record "NB DAM TwoSets";
    begin
        Plain.DeleteAll();
        Trig.DeleteAll();
        Sub.DeleteAll();
        Ext.DeleteAll();
        PicOnly.DeleteAll();
        Two.DeleteAll();
        Clear(Items);
        Clear(ItemNames);
        Clear(PicIds);
    end;

    local procedure Note(Name: Text; Item: Guid)
    begin
        Items.Add(Item);
        ItemNames.Add(Name);
    end;

    // Rows 1 to Rows of the table whose name is How: 'plain', 'trig', 'sub', 'ext', 'pic', 'two'. Mask holds a character other
    // than 0 where the row holds a set.
    local procedure Seed(How: Text; Rows: Integer; Mask: Text)
    var
        Plain: Record "NB DAM Plain";
        Trig: Record "NB DAM Trig";
        Sub: Record "NB DAM Sub";
        Ext: Record "NB DAM Ext";
        PicOnly: Record "NB DAM PicOnly";
        Two: Record "NB DAM TwoSets";
        TempBlob: Codeunit "Temp Blob";
        Ins: InStream;
        r: Integer;
        WithSet: Boolean;
    begin
        Clean();
        for r := 1 to Rows do begin
            WithSet := CopyStr(Mask, r, 1) <> '0';
            case How of
                'plain':
                    begin
                        Plain.Init();
                        Plain.Id := r;
                        Plain.Grp := 100 - r;
                        Plain.Other := 10 - r;
                        Png(TempBlob, Ins);
                        Plain.Pic.ImportStream(Ins, 'pic');
                        if WithSet then begin
                            Png(TempBlob, Ins);
                            Plain.Pics.ImportStream(Ins, 'set');
                        end;
                        Plain.Insert();
                        PicIds.Add(Plain.Pic.MediaId());
                        if WithSet then
                            Note('r' + Format(r), Plain.Pics.Item(1));
                    end;
                'trig':
                    begin
                        Trig.Init();
                        Trig.Id := r;
                        Png(TempBlob, Ins);
                        Trig.Pic.ImportStream(Ins, 'pic');
                        Png(TempBlob, Ins);
                        Trig.Pics.ImportStream(Ins, 'set');
                        Trig.Insert();
                        PicIds.Add(Trig.Pic.MediaId());
                        Note('r' + Format(r), Trig.Pics.Item(1));
                    end;
                'sub':
                    begin
                        Sub.Init();
                        Sub.Id := r;
                        Png(TempBlob, Ins);
                        Sub.Pic.ImportStream(Ins, 'pic');
                        Png(TempBlob, Ins);
                        Sub.Pics.ImportStream(Ins, 'set');
                        Sub.Insert();
                        PicIds.Add(Sub.Pic.MediaId());
                        Note('r' + Format(r), Sub.Pics.Item(1));
                    end;
                'ext':
                    begin
                        Ext.Init();
                        Ext.Id := r;
                        Png(TempBlob, Ins);
                        Ext.Pic.ImportStream(Ins, 'pic');
                        Png(TempBlob, Ins);
                        Ext.Pics.ImportStream(Ins, 'set');
                        Ext.Insert();
                        PicIds.Add(Ext.Pic.MediaId());
                        Note('r' + Format(r), Ext.Pics.Item(1));
                    end;
                'pic':
                    begin
                        PicOnly.Init();
                        PicOnly.Id := r;
                        Png(TempBlob, Ins);
                        PicOnly.Pic.ImportStream(Ins, 'pic');
                        PicOnly.Insert();
                        PicIds.Add(PicOnly.Pic.MediaId());
                    end;
                'two':
                    begin
                        Two.Init();
                        Two.Id := r;
                        Png(TempBlob, Ins);
                        Two.Pic.ImportStream(Ins, 'pic');
                        Png(TempBlob, Ins);
                        Two.PicsA.ImportStream(Ins, 'a');
                        Png(TempBlob, Ins);
                        Two.PicsB.ImportStream(Ins, 'b');
                        Two.Insert();
                        PicIds.Add(Two.Pic.MediaId());
                        Note('r' + Format(r) + 'a', Two.PicsA.Item(1));
                        Note('r' + Format(r) + 'b', Two.PicsB.Item(1));
                    end;
            end;
        end;
    end;

    local procedure Kept() Result: Text
    var
        TenantMedia: Record "Tenant Media";
        i: Integer;
    begin
        for i := 1 to Items.Count() do
            if TenantMedia.Get(Items.Get(i)) then
                Result += ItemNames.Get(i) + ' ';
        for i := 1 to PicIds.Count() do
            if TenantMedia.Get(PicIds.Get(i)) then
                Result += 'pic' + Format(i) + ' ';
        Result := '[' + Result + ']';
    end;

    // The test fails when the Tenant Media rows left are not the ones BC leaves where the cell is measured (corpus PR 2262
    // DeleteAllMediaSetItemsTests.al), and where it is not measured the ones the rule of the measured cells gives.
    local procedure Check(Expected: Text)
    begin
        if Kept() <> Expected then
            Error('Tenant Media rows left: %1, expected %2', Kept(), Expected);
    end;

    // The cells the entry serves.

    [Test]
    procedure Plain_DeleteAll_ThreeRows()
    var
        Plain: Record "NB DAM Plain";
    begin
        Seed('plain', 3, '111');
        Plain.DeleteAll();
        Check('[r2 r3 ]');
    end;

    [Test]
    procedure Plain_DeleteAllTrue_ThreeRows()
    var
        Plain: Record "NB DAM Plain";
    begin
        Seed('plain', 3, '111');
        Plain.DeleteAll(true);
        Check('[r2 r3 ]');
    end;

    [Test]
    procedure Trigger_DeleteAll_TwoRows()
    var
        Trig: Record "NB DAM Trig";
    begin
        Seed('trig', 2, '11');
        Trig.DeleteAll();
        Check('[r2 ]');
    end;

    [Test]
    procedure Trigger_DeleteAllTrue_TwoRows()
    var
        Trig: Record "NB DAM Trig";
    begin
        Seed('trig', 2, '11');
        Trig.DeleteAll(true);
        Check('[r2 ]');
    end;

    [Test]
    procedure Plain_Filtered_PrimaryKeyRange()
    var
        Plain: Record "NB DAM Plain";
    begin
        Seed('plain', 4, '1111');
        Plain.SetRange(Id, 2, 3);
        Plain.DeleteAll();
        Check('[r1 r3 r4 pic1 pic4 ]');
    end;

    [Test]
    procedure Plain_Descending()
    var
        Plain: Record "NB DAM Plain";
    begin
        Seed('plain', 3, '111');
        Plain.Ascending(false);
        Plain.DeleteAll();
        Check('[r1 r2 ]');
    end;

    [Test]
    procedure Plain_SecondaryKey()
    var
        Plain: Record "NB DAM Plain";
    begin
        Seed('plain', 3, '111');
        Plain.SetCurrentKey(Grp);
        Plain.DeleteAll();
        Check('[r1 r2 ]');
    end;

    [Test]
    procedure Plain_RowsWithoutSet()
    var
        Plain: Record "NB DAM Plain";
    begin
        Seed('plain', 3, '011');
        Plain.DeleteAll();
        Check('[r3 ]');
    end;

    [Test]
    procedure Plain_DeleteEach_ReleasesAll()
    var
        Plain: Record "NB DAM Plain";
    begin
        Seed('plain', 3, '111');
        if Plain.FindSet() then
            repeat
                Plain.Delete();
            until Plain.Next() = 0;
        Check('[]');
    end;

    // The neighbors the entry does not serve (main's answer: a row-by-row DeleteAll releases every row's items, a DeleteAll in the
    // store none). Each test asks for the rule of the cells above, so it fails on both binaries.

    [Test]
    procedure Subscriber_DeleteAll()
    var
        Sub: Record "NB DAM Sub";
    begin
        Seed('sub', 3, '111');
        Sub.DeleteAll();
        Check('[r2 r3 ]');
    end;

    [Test]
    procedure TableExtensionTrigger_DeleteAllTrue()
    var
        Ext: Record "NB DAM Ext";
    begin
        Seed('ext', 3, '111');
        Ext.DeleteAll(true);
        Check('[r2 r3 ]');
    end;

    [Test]
    procedure MarkedOnly_DeleteAll()
    var
        Plain: Record "NB DAM Plain";
    begin
        Seed('plain', 3, '111');
        Plain.FindSet();
        repeat
            Plain.Mark(true);
        until Plain.Next() = 0;
        Plain.MarkedOnly(true);
        Plain.DeleteAll();
        Check('[r2 r3 ]');
    end;

    [Test]
    procedure Plain_FilterOnOtherField()
    var
        Plain: Record "NB DAM Plain";
    begin
        Seed('plain', 3, '111');
        Plain.SetRange(Other, 7, 9);
        Plain.DeleteAll();
        Check('[r2 r3 ]');
    end;

    [Test]
    procedure Plain_SetAscendingOfSecondaryKey()
    var
        Plain: Record "NB DAM Plain";
    begin
        Seed('plain', 3, '111');
        Plain.SetCurrentKey(Grp);
        Plain.SetAscending(Grp, false);
        Plain.DeleteAll();
        Check('[r2 r3 ]');
    end;

    [Test]
    procedure MediaOnlyTable_DeleteAll()
    var
        PicOnly: Record "NB DAM PicOnly";
    begin
        Seed('pic', 2, '11');
        PicOnly.DeleteAll();
        Check('[]');
    end;

    [Test]
    procedure TwoMediaSets_DeleteAll()
    var
        Two: Record "NB DAM TwoSets";
    begin
        Seed('two', 3, '111');
        Two.DeleteAll();
        Check('[r2a r2b r3a r3b ]');
    end;

    [Test]
    procedure RecordRef_DeleteAll()
    var
        Plain: Record "NB DAM Plain";
        RecRef: RecordRef;
    begin
        Seed('plain', 3, '111');
        RecRef.Open(Database::"NB DAM Plain");
        RecRef.DeleteAll();
        Check('[r2 r3 ]');
    end;
}
