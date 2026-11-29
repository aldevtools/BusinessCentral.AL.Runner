// The shapes next to record/crud/RecordPathsUnpinned.al:325-345 (the Tenant Media rows of Media and MediaSet values after
// DeleteAll(), DeleteAll(true) and a Delete of each row). A DeleteAll or Truncate of database rows marks the media ids of the rows
// it may remove; a read of a marked id refuses, every other read keeps main's answer. Every test ends with Error(<what it saw>),
// so a different answer shows as a different failure message.

table 98804 "DAM Media"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
        field(4; Png; Blob) { }
        field(5; Keep; Boolean) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
    trigger OnDelete()
    begin
    end;
}

table 98805 "DAM Plain"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// The helpers every test codeunit calls. Each test has its own codeunit: a test the runner refuses mid-run makes it refuse
// the later tests of its codeunit, so a shared codeunit would hide what the neighbors answer.
codeunit 98806 "DAM Lib"
{

    procedure PngIn(var Holder: Record "DAM Media" temporary; var Ins: InStream)
    var
        Out: OutStream;
        Parts: List of [Text];
        Part: Text;
        B: Byte;
        N: Integer;
    begin
        Clear(Holder.Png);
        Holder.Png.CreateOutStream(Out);
        Parts := '137,80,78,71,13,10,26,10,0,0,0,13,73,72,68,82,0,0,0,1,0,0,0,1,8,6,0,0,0,31,21,196,137,0,0,0,13,73,68,65,84,120,218,99,100,96,248,95,15,0,2,135,1,128,235,71,186,146,0,0,0,0,73,69,78,68,174,66,96,130'.Split(',');
        foreach Part in Parts do begin
            Evaluate(N, Part);
            B := N;
            Out.Write(B);
        end;
        Holder.Png.CreateInStream(Ins);
    end;

    // Rows 1 and 2 with a Media and a one-item MediaSet; the ids go to PicIds and SetIds.
    procedure Seed(var Row: Record "DAM Media"; var PicIds: List of [Guid]; var SetIds: List of [Guid])
    var
        TempHolder: Record "DAM Media" temporary;
        Ins: InStream;
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 2 do begin
            Row.Init();
            Row.Id := i;
            PngIn(TempHolder, Ins);
            Row.Pic.ImportStream(Ins, 'pic');
            PngIn(TempHolder, Ins);
            Row.Pics.ImportStream(Ins, 'set');
            Row.Insert();
            PicIds.Add(Row.Pic.MediaId());
            SetIds.Add(Row.Pics.Item(1));
        end;
    end;

    procedure Rows(Ids: List of [Guid]) Result: Integer
    var
        TenantMedia: Record "Tenant Media";
        Id: Guid;
    begin
        foreach Id in Ids do
            if TenantMedia.Get(Id) then
                Result += 1;
    end;
}

codeunit 98810 "DAM T01"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure PinShape_DeleteAll_TenantMediaGet()
    var
        Row: Record "DAM Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Row.DeleteAll();
        Error('pic %1 set %2', Lib.Rows(PicIds), Lib.Rows(SetIds));
    end;
}

codeunit 98811 "DAM T02"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure DeleteAll_SetItemGet()
    var
        Row: Record "DAM Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Row.DeleteAll();
        Error('set %1', Lib.Rows(SetIds));
    end;
}

codeunit 98812 "DAM T03"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure DeleteAllTrue_TenantMediaGet()
    var
        Row: Record "DAM Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Row.DeleteAll(true);
        Error('pic %1', Lib.Rows(PicIds));
    end;
}

codeunit 98813 "DAM T04"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure DeleteAll_ThenRowCount()
    var
        Row: Record "DAM Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Row.DeleteAll();
        Error('left %1', Row.Count());
    end;
}

codeunit 98814 "DAM T05"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure DeleteAll_TableWithoutMediaFields()
    var
        Row: Record "DAM Media";
        Plain: Record "DAM Plain";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Plain.Id := 1;
        Plain.Insert();
        Plain.DeleteAll();
        Error('pic %1', Lib.Rows(PicIds));
    end;
}

codeunit 98815 "DAM T06"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure DeleteAll_FilteredToRowWithoutMedia_KeptRowsRead()
    var
        Row: Record "DAM Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Row.Init();
        Row.Id := 3;
        Row.Insert();
        Row.SetRange(Id, 3);
        Row.DeleteAll();
        Error('pic %1 set %2', Lib.Rows(PicIds), Lib.Rows(SetIds));
    end;
}

codeunit 98816 "DAM T07"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure DeleteAll_FilteredToOneRow_OtherRowRead()
    var
        Row: Record "DAM Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
        Kept: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Row.SetRange(Id, 1);
        Row.DeleteAll();
        Kept.Add(PicIds.Get(2));
        Error('kept %1', Lib.Rows(Kept));
    end;
}

codeunit 98817 "DAM T08"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure PinShape_DeleteEach_TenantMediaGet()
    var
        Row: Record "DAM Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        if Row.FindSet() then
            repeat
                Row.Delete();
            until Row.Next() = 0;
        Error('pic %1 set %2', Lib.Rows(PicIds), Lib.Rows(SetIds));
    end;
}

codeunit 98818 "DAM T09"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure TempDeleteAll_TenantMediaGet()
    var
        TempRow: Record "DAM Media" temporary;
        TempHolder: Record "DAM Media" temporary;
        Ins: InStream;
        Ids: List of [Guid];
    begin
        TempRow.Id := 1;
        Lib.PngIn(TempHolder, Ins);
        TempRow.Pic.ImportStream(Ins, 'pic');
        TempRow.Insert();
        Ids.Add(TempRow.Pic.MediaId());
        TempRow.DeleteAll();
        Error('pic %1', Lib.Rows(Ids));
    end;
}

codeunit 98819 "DAM T10"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure RecordRefDeleteAll_TenantMediaGet()
    var
        Row: Record "DAM Media";
        Ref: RecordRef;
        PicIds: List of [Guid];
        SetIds: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Ref.Open(Database::"DAM Media");
        Ref.DeleteAll();
        Error('pic %1', Lib.Rows(PicIds));
    end;
}

codeunit 98820 "DAM T11"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure Truncate_TenantMediaGet()
    var
        Row: Record "DAM Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Row.Truncate();
        Error('pic %1', Lib.Rows(PicIds));
    end;
}

codeunit 98821 "DAM T12"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure DeleteAll_FindOrphans()
    var
        Row: Record "DAM Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
        Found: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Row.DeleteAll();
        Found := Media.FindOrphans();
        Error('orphans %1', Found.Count());
    end;
}

codeunit 98822 "DAM T13"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure DeleteAll_HolderHasValue()
    var
        Row: Record "DAM Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Row.DeleteAll();
        Error('has value %1', Row.Pic.HasValue());
    end;
}

codeunit 98823 "DAM T14"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure DeleteAll_HolderMediaSetCount()
    var
        Row: Record "DAM Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Row.DeleteAll();
        Error('set count %1', Row.Pics.Count());
    end;
}

codeunit 98824 "DAM T15"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure DeleteAll_HolderMediaId()
    var
        Row: Record "DAM Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Row.DeleteAll();
        Error('same id %1', Row.Pic.MediaId() = PicIds.Get(2));
    end;
}

codeunit 98825 "DAM T16"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure DeleteAll_TenantMediaCount()
    var
        Row: Record "DAM Media";
        TenantMedia: Record "Tenant Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Row.DeleteAll();
        Error('tenant media rows %1', TenantMedia.Count());
    end;
}

codeunit 98826 "DAM T17"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure DeleteAll_ThenNewImportGet()
    var
        Row: Record "DAM Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
        NewPics: List of [Guid];
        NewSets: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Row.DeleteAll();
        Lib.Seed(Row, NewPics, NewSets);
        Error('new pic %1 set %2', Lib.Rows(NewPics), Lib.Rows(NewSets));
    end;
}

codeunit 98827 "DAM T18"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure DeleteAll_RolledBack_TenantMediaGet()
    var
        Row: Record "DAM Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        asserterror begin
            Row.DeleteAll();
            Error('roll back');
        end;
        Error('pic %1', Lib.Rows(PicIds));
    end;
}

codeunit 98828 "DAM T19"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure DeleteAll_MarkedOnly_KeptRowRead()
    var
        Row: Record "DAM Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
        Kept: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Row.Get(1);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Row.DeleteAll();
        Kept.Add(PicIds.Get(2));
        Error('kept %1', Lib.Rows(Kept));
    end;
}

codeunit 98829 "DAM T20"
{
    Subtype = Test;

    var
        Lib: Codeunit "DAM Lib";

    [Test]
    procedure DeleteAll_TenantMediaDeleteById()
    var
        Row: Record "DAM Media";
        TenantMedia: Record "Tenant Media";
        PicIds: List of [Guid];
        SetIds: List of [Guid];
    begin
        Lib.Seed(Row, PicIds, SetIds);
        Row.DeleteAll();
        TenantMedia.ID := PicIds.Get(1);
        Error('deleted %1', TenantMedia.Delete());
    end;
}
