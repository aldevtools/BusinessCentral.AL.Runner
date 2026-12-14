table 78400 "NB DA Pic"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 78401 "NB DA Set"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 78403 "NB DA Trig"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnDelete()
    begin
        Id := Id;
    end;
}

codeunit 78402 "NB DA Tests"
{
    Subtype = Test;

    local procedure PngIn(var TempBlob: Codeunit "Temp Blob"; var Ins: InStream)
    var
        Base64: Codeunit "Base64 Convert";
        Out: OutStream;
    begin
        Clear(TempBlob);
        TempBlob.CreateOutStream(Out);
        Base64.FromBase64('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==', Out);
        TempBlob.CreateInStream(Ins);
    end;

    local procedure TenantRows(Ids: List of [Guid]) Result: Integer
    var
        TenantMedia: Record "Tenant Media";
        Id: Guid;
    begin
        foreach Id in Ids do
            if TenantMedia.Get(Id) then
                Result += 1;
    end;

    local procedure SeedPics(var Ids: List of [Guid]; Temp: Boolean; var Row: Record "NB DA Pic")
    var
        TempBlob: Codeunit "Temp Blob";
        Ins: InStream;
        i: Integer;
    begin
        for i := 1 to 2 do begin
            Row.Init();
            Row.Id := i;
            PngIn(TempBlob, Ins);
            Row.Pic.ImportStream(Ins, 'pic');
            Row.Insert();
            Ids.Add(Row.Pic.MediaId());
        end;
    end;

    local procedure SeedSets(var PicIds: List of [Guid]; WithSet: Boolean; First: Integer; var Row: Record "NB DA Set")
    var
        TempBlob: Codeunit "Temp Blob";
        Ins: InStream;
        i: Integer;
    begin
        for i := First to First + 1 do begin
            Row.Init();
            Row.Id := i;
            PngIn(TempBlob, Ins);
            Row.Pic.ImportStream(Ins, 'pic');
            if WithSet then begin
                PngIn(TempBlob, Ins);
                Row.Pics.ImportStream(Ins, 'set');
            end;
            Row.Insert();
            PicIds.Add(Row.Pic.MediaId());
        end;
    end;

    local procedure Expect(Name: Text; Expected: Integer; Actual: Integer)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', Name, Expected, Actual);
    end;

    [Test]
    procedure PicOnly_DeleteAll_ReleasesThePics()
    var
        Row: Record "NB DA Pic";
        Ids: List of [Guid];
    begin
        SeedPics(Ids, false, Row);
        Row.DeleteAll();
        Expect('tenant rows of the pics', 0, TenantRows(Ids));
    end;

    [Test]
    procedure PicOnly_DeleteEach_ReleasesThePics()
    var
        Row: Record "NB DA Pic";
        Ids: List of [Guid];
    begin
        SeedPics(Ids, false, Row);
        if Row.FindSet() then
            repeat
                Row.Delete();
            until Row.Next() = 0;
        Expect('tenant rows of the pics', 0, TenantRows(Ids));
    end;

    [Test]
    procedure PicOnly_Temporary_DeleteAll_HoldsNoTenantMedia()
    var
        Row: Record "NB DA Pic" temporary;
        Ids: List of [Guid];
    begin
        SeedPics(Ids, true, Row);
        Row.DeleteAll();
        Expect('rows left', 0, Row.Count());
    end;

    [Test]
    procedure SetTable_NoSetValue_DeleteAll_ReleasesThePics()
    var
        Row: Record "NB DA Set";
        Ids: List of [Guid];
    begin
        SeedSets(Ids, false, 10, Row);
        Row.DeleteAll();
        Expect('tenant rows of the pics', 0, TenantRows(Ids));
    end;

    [Test]
    procedure SetTable_WithSetValue_DeleteAllOfNoRow()
    var
        Row: Record "NB DA Set";
        Ids: List of [Guid];
    begin
        SeedSets(Ids, true, 20, Row);
        Row.SetRange(Id, 99);
        Row.DeleteAll();
        Row.Reset();
        Row.SetRange(Id, 20, 21);
        Expect('rows left', 2, Row.Count());
    end;

    [Test]
    procedure SetTable_WithSetValue_DeleteEach()
    var
        Row: Record "NB DA Set";
        Ids: List of [Guid];
    begin
        SeedSets(Ids, true, 30, Row);
        if Row.FindSet() then
            repeat
                Row.Delete();
            until Row.Next() = 0;
        Expect('tenant rows of the pics', 0, TenantRows(Ids));
    end;

    [Test]
    procedure SetTable_WithSetValue_DeleteAll()
    var
        Row: Record "NB DA Set";
        Ids: List of [Guid];
    begin
        SeedSets(Ids, true, 40, Row);
        Row.DeleteAll();
        Expect('tenant rows of the pics', 0, TenantRows(Ids));
    end;

    [Test]
    procedure TriggerTable_WithSetValue_DeleteAllRunTrigger()
    var
        Row: Record "NB DA Trig";
        TempBlob: Codeunit "Temp Blob";
        Ins: InStream;
        Ids: List of [Guid];
        i: Integer;
    begin
        for i := 50 to 51 do begin
            Row.Init();
            Row.Id := i;
            PngIn(TempBlob, Ins);
            Row.Pic.ImportStream(Ins, 'pic');
            PngIn(TempBlob, Ins);
            Row.Pics.ImportStream(Ins, 'set');
            Row.Insert();
            Ids.Add(Row.Pic.MediaId());
        end;
        Row.DeleteAll(true);
        Expect('tenant rows of the pics', 0, TenantRows(Ids));
    end;

    [Test]
    procedure PicOnly_DeleteAll_OfAStoredTenantMediaId()
    var
        Row: Record "NB DA Pic";
        TenantMedia: Record "Tenant Media";
        RecRef: RecordRef;
        Id: Guid;
    begin
        Id := 'eb5700b7-a069-42c4-a86e-404e2839de31';
        TenantMedia.Init();
        TenantMedia.ID := Id;
        TenantMedia.Description := 'Synthetic description';
        TenantMedia.Insert(false);
        Row.Id := 60;
        Row.Insert();
        RecRef.GetTable(Row);
        RecRef.Field(Row.FieldNo(Pic)).Value(Id);
        RecRef.Modify();
        Row.DeleteAll();
        Expect('rows left', 0, Row.Count());
    end;
}
