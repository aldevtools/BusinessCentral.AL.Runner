// Neighbor shapes of the reads of Tenant Media Set (issue 10540). Each test runs one shape. A read filtered on exactly the ID of a
// set no MediaSet of the session holds is served; every other read is refused.
codeunit 69172 "NM Set Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure ImportSet(var Row: Record "NM Row")
    var
        Outs: OutStream;
        Ins: InStream;
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Insert();
        Row.Src.CreateOutStream(Outs);
        Outs.WriteText('nm content');
        Row.Src.CreateInStream(Ins);
        Row.Pics.ImportStream(Ins, 'a');
        Row.Modify();
    end;

    // The reporter's repro: FindSet on a new set ID.
    [Test]
    procedure Reporter_FindSetOfANewId()
    var
        TMS: Record "Tenant Media Set";
        SetId: Guid;
        Count: Integer;
    begin
        SetId := CreateGuid();
        TMS.SetRange(ID, SetId);
        if TMS.FindSet() then
            repeat
                Count += 1;
            until TMS.Next() = 0;
        if Count <> 0 then
            Error('rows: %1', Count);
    end;

    [Test]
    procedure NewId_IsEmptyAndCount()
    var
        TMS: Record "Tenant Media Set";
    begin
        TMS.SetRange(ID, CreateGuid());
        if not TMS.IsEmpty() or (TMS.Count() <> 0) then
            Error('rows');
    end;

    [Test]
    procedure NewId_FindFirstFindLastFindNext()
    var
        TMS: Record "Tenant Media Set";
    begin
        TMS.SetRange(ID, CreateGuid());
        if TMS.FindFirst() or TMS.FindLast() or TMS.Find('-') or TMS.Find('+') or TMS.FindSet(true) or (TMS.Next() <> 0) then
            Error('rows');
    end;

    [Test]
    procedure NewId_ThroughRecordRefCount()
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(2000000183);
        RecRef.Field(1).SetRange(CreateGuid());
        if RecRef.Count() <> 0 then
            Error('rows');
    end;

    [Test]
    procedure NewId_SetFilterOnTheId()
    var
        TMS: Record "Tenant Media Set";
    begin
        TMS.SetFilter(ID, '%1', CreateGuid());
        if TMS.FindFirst() then
            Error('rows');
    end;

    [Test]
    procedure NewId_WhileAnotherSetIsHeld()
    var
        Row: Record "NM Row";
        TMS: Record "Tenant Media Set";
    begin
        ImportSet(Row);
        TMS.SetRange(ID, CreateGuid());
        if TMS.FindFirst() then
            Error('rows');
    end;

    [Test]
    procedure NewId_MarkedOnly()
    var
        TenantMediaSet: Record "Tenant Media Set";
    begin
        TenantMediaSet.SetRange(ID, CreateGuid());
        TenantMediaSet.MarkedOnly(true);
        if not TenantMediaSet.IsEmpty() then
            Error('a row');
    end;

    [Test]
    procedure MediaId_FindsNoSetRow()
    var
        Row: Record "NM Row" temporary;
        TenantMediaSet: Record "Tenant Media Set";
        Outs: OutStream;
        Ins: InStream;
    begin
        Row.Src.CreateOutStream(Outs);
        Outs.WriteText('nm content');
        Row.Src.CreateInStream(Ins);
        Row.Pic.ImportStream(Ins, 'd');
        TenantMediaSet.SetRange(ID, Row.Pic.MediaId());
        if TenantMediaSet.FindFirst() or (TenantMediaSet.Count() <> 0) then
            Error('a row');
    end;

    [Test]
    procedure HeldSet_IsRefused()
    var
        Row: Record "NM Row";
        TMS: Record "Tenant Media Set";
    begin
        ImportSet(Row);
        TMS.SetRange(ID, Row.Pics.MediaId());
        if TMS.Count() <> 1 then
            Error('count');
    end;

    [Test]
    procedure NullId_IsRefused()
    var
        TMS: Record "Tenant Media Set";
        NullGuid: Guid;
    begin
        TMS.SetRange(ID, NullGuid);
        if TMS.FindFirst() then
            Error('rows');
    end;

    [Test]
    procedure NoFilter_IsRefused()
    var
        TMS: Record "Tenant Media Set";
    begin
        if TMS.Count() < 0 then
            Error('count');
    end;

    [Test]
    procedure CompanyFilterOnly_IsRefused()
    var
        TMS: Record "Tenant Media Set";
    begin
        TMS.SetRange("Company Name", 'No Such Company');
        if TMS.FindFirst() then
            Error('rows');
    end;

    [Test]
    procedure IdAndCompanyFilter_IsRefused()
    var
        TMS: Record "Tenant Media Set";
    begin
        TMS.SetRange(ID, CreateGuid());
        TMS.SetRange("Company Name", 'No Such Company');
        if TMS.FindFirst() then
            Error('rows');
    end;

    [Test]
    procedure IdNotEqualFilter_IsRefused()
    var
        TMS: Record "Tenant Media Set";
    begin
        TMS.SetFilter(ID, '<>%1', CreateGuid());
        if TMS.FindFirst() then
            Error('rows');
    end;

    [Test]
    procedure GetByKeyOfANewId_IsRefused()
    var
        TMS: Record "Tenant Media Set";
    begin
        if TMS.Get(CreateGuid(), CreateGuid()) then
            Error('a row');
    end;

    [Test]
    procedure InsertOfARow_IsRefused()
    var
        TMS: Record "Tenant Media Set";
    begin
        TMS.Init();
        TMS.ID := CreateGuid();
        TMS.Insert();
    end;

    [Test]
    procedure DeleteAllOfANewId_IsRefused()
    var
        TMS: Record "Tenant Media Set";
    begin
        TMS.SetRange(ID, CreateGuid());
        TMS.DeleteAll();
    end;

    [Test]
    procedure TemporaryRecord_KeepsMain()
    var
        TMS: Record "Tenant Media Set" temporary;
    begin
        TMS.SetRange(ID, CreateGuid());
        if TMS.FindFirst() then
            Error('rows');
    end;
}
