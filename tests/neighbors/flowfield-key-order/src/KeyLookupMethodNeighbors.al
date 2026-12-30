// The record methods next to those corpus PR 2988 measures on a Code lookup key: each of these stays not run.
codeunit 75998 "LKN Method Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Initialize()
    var
        L: Record "LKN Line";
        S: Record "LKN Setup";
    begin
        S.DeleteAll();
        L.DeleteAll();
        S."Code" := 'S1';
        S.Name := 'A2';
        S.Stamp := CreateDateTime(20260101D, 100000T);
        S.Amount := 5;
        S.Insert();
        L.Id := 1;
        L."Setup Code" := 'S1';
        L.Insert();
        Commit();
    end;

    local procedure OnCodeLookupKey(var L: Record "LKN Line")
    begin
        Initialize();
        L.SetCurrentKey(Name);
        L.FindFirst();
    end;

    [Test]
    procedure DeleteAllWithTrigger_NotRun()
    var
        L: Record "LKN Line";
    begin
        OnCodeLookupKey(L);
        L.DeleteAll(true);
    end;

    [Test]
    procedure ModifyAllWithTrigger_NotRun()
    var
        L: Record "LKN Line";
    begin
        OnCodeLookupKey(L);
        L.ModifyAll(Note, 1, true);
    end;

    [Test]
    procedure FilterGroupSet_NotRun()
    var
        L: Record "LKN Line";
    begin
        OnCodeLookupKey(L);
        L.FilterGroup(2);
    end;

    [Test]
    procedure FindOtherWay_NotRun()
    var
        L: Record "LKN Line";
    begin
        OnCodeLookupKey(L);
        L.Find('=<');
    end;

    [Test]
    procedure TransferFieldsWithThePrimaryKey_NotRun()
    var
        L: Record "LKN Line";
        Source: Record "LKN Line";
    begin
        Initialize();
        Source.Get(1);
        L.SetCurrentKey(Name);
        L.TransferFields(Source);
    end;

    [Test]
    procedure FieldError_NotRun()
    var
        L: Record "LKN Line";
    begin
        OnCodeLookupKey(L);
        L.FieldError(Note);
    end;

    [Test]
    procedure DateTimeLookupKey_TestField_NotRun()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Stamp);
        L.FindFirst();
        L.TestField(Id);
    end;

    [Test]
    procedure CodeAndDateTimeLookupKey_Get_NotRun()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Name, Stamp);
        L.Get(1);
    end;

    [Test]
    procedure SumFirstKey_FieldCaption_NotRun()
    var
        L: Record "LKN Line";
    begin
        Initialize();
        L.SetCurrentKey(Total);
        L.FieldCaption(Note);
    end;

    [Test]
    procedure RangeBeyondAscii_CalcSums_NotRun()
    var
        L: Record "LKN Line";
        S: Record "LKN Setup";
    begin
        Initialize();
        S.Get('S1');
        S.Name := 'Ä1';
        S.Modify();
        L.SetCurrentKey(Name);
        L.SetFilter(Name, '>A1');
        L.CalcSums(Note);
    end;

    // The measured forms, on the same key.
    [Test]
    procedure MeasuredForms_Run()
    var
        L: Record "LKN Line";
    begin
        OnCodeLookupKey(L);
        L.TestField(Id, 1);
        if L.FieldCaption(Name) <> 'Name' then
            Error('caption %1', L.FieldCaption(Name));
        if not L.Get(1) then
            Error('get');
        L.DeleteAll(false);
        if not L.IsEmpty() then
            Error('rows left');
    end;
}
