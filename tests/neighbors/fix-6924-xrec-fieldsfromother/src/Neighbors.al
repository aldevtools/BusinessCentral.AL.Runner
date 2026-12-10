// Neighbor shapes of the whole-record writes corpus PR 1949 measures: one fact changed per test. Each test asserts what the
// measured cells show (xRec in the extension's trigger holds Rec at the call); a shape nothing measures keeps main's result.
codeunit 52122 "NFO Neighbor Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA XIF Log";

    local procedure AssertLog(Expected: List of [Text])
    var
        i: Integer;
        Got: Text;
    begin
        for i := 1 to Log.Count() do
            Got += Log.Line(i) + ';';
        if Log.Count() <> Expected.Count() then
            Error('log lines: expected %1, got %2: %3', Expected.Count(), Log.Count(), Got);
        for i := 1 to Expected.Count() do
            if Log.Line(i) <> Expected.Get(i) then
                Error('line %1: expected %2, got %3', i, Expected.Get(i), Log.Line(i));
    end;

    local procedure InsertByValue(R: Record "XA XIF Line")
    begin
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        R.Insert(true);
        R.Delete(true);
    end;

    [Test]
    procedure VariantHoldingTemporary_InValidate()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'VT');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure AssignTemporary_InTestCode()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Tmp: Record "XA XIF Line" temporary;
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Tmp := R;
        Tmp.Kind := 'T';
        R := Tmp;
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure AssignVariant_InTestCode()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Other: Record "XA XIF Line";
        V: Variant;
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Other.Get(1);
        Other.Kind := 'V';
        V := Other;
        R := V;
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure TransferFields_InTestCode()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Other: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Other.Get(1);
        Other.Kind := 'F';
        R.TransferFields(Other);
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure TransferFields_WithoutKey()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F0');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure TransferFields_FromOtherTable()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'FO');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure TransferFields_FromTemporary()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'FT');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure SetTable_InTestCode()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        RecRef: RecordRef;
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        RecRef.GetTable(R);
        RecRef.SetTable(R);
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure SetTable_TwoArguments()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S2');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure SetTable_TemporaryRecordRef()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'ST');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure TemporaryTarget()
    var
        R: Record "XA XIF Line" temporary;
        Row: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure WriteBeforeFirstInsert()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure WriteInNestedValidate()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Outer, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure RecordCopy()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Other: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Other.Get(1);
        R.Copy(Other);
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure UnmeasuredWriteAfterMeasured()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Other: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        Other.Get(1);
        R.TransferFields(Other);
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure ClearAfterUnmeasuredWrite()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Other: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Other.Get(1);
        R.TransferFields(Other);
        Clear(R);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure AssignFromSourceWithUnmeasuredWrite()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Other: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Other.Get(1);
        Other.TransferFields(R);
        R := Other;
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure PageGetRecord()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Other: Record "XA XIF Line";
        P: Page "NFO Lines";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Other.Get(1);
        P.SetRecord(Other);
        P.GetRecord(R);
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure PageSetSelectionFilter()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        P: Page "NFO Lines";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        P.SetSelectionFilter(R);
        R.Reset();
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure DeleteAllTrue()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.SetRange("Entry No.", 2);
        R.DeleteAll(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure InsertFalse_DeleteFalse()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Sub: Codeunit "NFO Event Sub";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        BindSubscription(Sub);
        R.Insert(false);
        R.Delete(false);
        UnbindSubscription(Sub);
        Expected.Add('S.I x=2||||D2|');
        Expected.Add('S.D x=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure DeleteRightAfterWrite()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        Log.Reset();
        R.Delete(true);
        Expected.Add('B.D r=1|N||NO-N|D1|EXTRA x=1|N||NO-N|D1|EXTRA v=1|N||NO-N|D1|EXTRA');
        AssertLog(Expected);
    end;

    [Test]
    procedure ByValueCopy_MeasuredWrite()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        Log.Reset();
        InsertByValue(R);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure ByValueCopy_UnmeasuredWrite()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        Other: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Other.Get(1);
        R.TransferFields(Other);
        Log.Reset();
        InsertByValue(R);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure AssignedCopyOfWrittenRecord()
    var
        R: Record "XA XIF Line";
        Row: Record "XA XIF Line";
        R2: Record "XA XIF Line";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R2 := R;
        Log.Reset();
        R2.Init();
        R2."Entry No." := 2;
        R2.Description := 'D2';
        R2.Insert(true);
        R2.Delete(true);
        Expected.Add('B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Expected.Add('B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        AssertLog(Expected);
    end;

    [Test]
    procedure ExtensionReadsFiltersAndCount()
    var
        R: Record "XA NFO Line2";
        Row: Record "XA NFO Line2";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        Expected.Add('B.I r=2|||D2 x=2|||D2 f= c=1');
        AssertLog(Expected);
    end;

    [Test]
    procedure ModifyTrue_ExtensionOnModify()
    var
        R: Record "XA NFO Line2";
        Row: Record "XA NFO Line2";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        Log.Reset();
        R.Modify(true);
        Expected.Add('B.M r=1|N|NO-N|D1 x=1|N|NO-N|D1');
        AssertLog(Expected);
    end;

    [Test]
    procedure Rename_ExtensionOnRename()
    var
        R: Record "XA NFO Line2";
        Row: Record "XA NFO Line2";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        Log.Reset();
        R.Rename(3);
        Expected.Add('B.R r=3|N|NO-N|D1 x=1|N|NO-N|D1');
        AssertLog(Expected);
    end;

    [Test]
    procedure WriteInExtensionTrigger()
    var
        R: Record "XA NFO Line2";
        Row: Record "XA NFO Line2";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Kind := 'W';
        R.Insert(true);
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        Expected.Add('B.I r=2|||D2 x=2|||D2 f= c=1');
        AssertLog(Expected);
    end;

    [Test]
    procedure TableOwnTriggers()
    var
        R: Record "XA NFO Line3";
        Row: Record "XA NFO Line3";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        if not ((Log.Line(1) = 'B.I r=2|||D2 x=2|||D2') or (Log.Line(2) = 'B.I r=2|||D2 x=2|||D2') or (Log.Line(3) = 'B.I r=2|||D2 x=2|||D2')) then
            Error('no extension OnInsert line with xRec = Rec at the call');
    end;

    [Test]
    procedure TableAndExtensionInOneApp()
    var
        R: Record "XA NFO Line4";
        Row: Record "XA NFO Line4";
        Expected: List of [Text];
    begin
        Row.DeleteAll(false);
        Log.Reset();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        R.Delete(true);
        Expected.Add('B.I r=2|||D2 x=2|||D2');
        Expected.Add('B.D r=2|||D2 x=2|||D2');
        AssertLog(Expected);
    end;
}

codeunit 52123 "NFO Event Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"XA XIF Line", 'OnAfterInsertEvent', '', false, false)]
    local procedure AfterInsert(var Rec: Record "XA XIF Line"; RunTrigger: Boolean)
    var
        Log: Codeunit "XA XIF Log";
    begin
        Log.Add('S.I x=' + Format(Rec."Entry No.") + '|' + Rec.Kind + '|' + Rec.Plain + '|' + Rec."No." + '|' + Rec.Description + '|' + Rec.Extra);
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XIF Line", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterDelete(var Rec: Record "XA XIF Line"; RunTrigger: Boolean)
    var
        Log: Codeunit "XA XIF Log";
    begin
        Log.Add('S.D x=' + Format(Rec."Entry No.") + '|' + Rec.Kind + '|' + Rec.Plain + '|' + Rec."No." + '|' + Rec.Description + '|' + Rec.Extra);
    end;
}

page 52124 "NFO Lines"
{
    PageType = List;
    SourceTable = "XA XIF Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Entry No."; Rec."Entry No.") { }
                field(Description; Rec.Description) { }
            }
        }
    }
}
