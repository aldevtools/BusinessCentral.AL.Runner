codeunit 56807 "NR8 Tests"
{
    Subtype = Test;

    var
        H: Codeunit "NR8 Help";
        Log: Codeunit "NR8 Log";

    // Kind 1: "Ext Plain", 2: "Ext Trig", 3: Plain (base field, SingleInstance subscriber).
    local procedure V(var R: Record "NR8 Row"; Kind: Integer)
    begin
        R.Name := 'mid';
        Log.Reset('');
        case Kind of
            1:
                R.Validate("Ext Plain", 'e1');
            2:
                R.Validate("Ext Trig", 't1');
            3:
                R.Validate(Plain, 'p1');
        end;
    end;

    local procedure ValidateOneArgument(var R: Record "NR8 Row")
    begin
        R.Name := 'mid';
        R."Ext Plain" := 'e1';
        Log.Reset('');
        R.Validate("Ext Plain");
    end;

    local procedure ValidateBefore(var R: Record "NR8 Row")
    begin
        R.Name := 'mid';
        Log.Reset('');
        R.Validate("Ext Before", 'b1');
    end;

    local procedure ValidateSingle(var R: Record "NR8 Row")
    begin
        R.Name := 'mid';
        Log.Reset('');
        R.Validate("Ext Single", 's1');
    end;

    local procedure TempRow(var T: Record "NR8 Row" temporary)
    begin
        T.Init();
        T."Code" := 'A';
        T.Name := 'n0';
        T.Insert();
    end;

    local procedure TempNoRow(var T: Record "NR8 Row" temporary)
    begin
        T.Init();
        T."Code" := 'A';
    end;

    // ---- DbNoRow: K:556, K:568, K:580

    [Test]
    procedure Served_ExtPlain_DbNoRow()
    var
        R: Record "NR8 Row";
    begin
        H.NoRow(R);
        V(R, 1);
        H.Served();
    end;

    [Test]
    procedure Served_ExtTrig_DbNoRow()
    var
        R: Record "NR8 Row";
    begin
        H.NoRow(R);
        V(R, 2);
        H.Served();
    end;

    [Test]
    procedure Served_Plain_DbNoRow()
    var
        R: Record "NR8 Row";
    begin
        H.NoRow(R);
        V(R, 3);
        H.Served();
    end;

    // A pole of the class: the table holds a row of another key (S:1195 holds one at the key; this holds none there).
    [Test]
    procedure Served_ExtPlain_DbNoRow_OtherKeyHoldsRow()
    var
        R: Record "NR8 Row";
        C: Record "NR8 Row";
    begin
        H.OpenTx(C);
        R.Init();
        R."Code" := 'B';
        V(R, 1);
        H.Served();
    end;

    // ---- DbRowOpenTx: K:314, K:326, K:338

    [Test]
    procedure Served_ExtPlain_DbRowOpenTx()
    var
        R: Record "NR8 Row";
    begin
        H.OpenTx(R);
        V(R, 1);
        H.Served();
    end;

    [Test]
    procedure Served_ExtTrig_DbRowOpenTx()
    var
        R: Record "NR8 Row";
    begin
        H.OpenTx(R);
        V(R, 2);
        H.Served();
    end;

    [Test]
    procedure Served_Plain_DbRowOpenTx()
    var
        R: Record "NR8 Row";
    begin
        H.OpenTx(R);
        V(R, 3);
        H.Served();
    end;

    // Poles of the class: the row is another variable's, the buffer holds the key alone (S:1195, F:347) or was read by Get.
    [Test]
    procedure Served_ExtPlain_DbRowOpenTx_RowOfOtherVariable_KeyOnly()
    var
        R: Record "NR8 Row";
        C: Record "NR8 Row";
    begin
        H.OpenTx(C);
        R.Init();
        R."Code" := 'A';
        V(R, 1);
        H.Served();
    end;

    [Test]
    procedure Served_Plain_DbRowOpenTx_AfterGet()
    var
        R: Record "NR8 Row";
        C: Record "NR8 Row";
    begin
        H.OpenTx(C);
        R.Get('A');
        V(R, 3);
        H.Served();
    end;

    // A Modify after the Insert, and an Insert, Modify, Delete and Insert of the key (round 4, HIGH 1).
    [Test]
    procedure Served_ExtTrig_DbRowOpenTx_InsertModifyDeleteInsert()
    var
        R: Record "NR8 Row";
    begin
        H.OpenTx(R);
        R.Name := 'n1';
        R.Modify();
        R.Delete();
        R.Init();
        R."Code" := 'A';
        R.Insert();
        V(R, 2);
        H.Served();
    end;

    // ---- DbRowCommitted: C:260, C:281, C:302

    [Test]
    procedure Served_ExtPlain_DbRowCommitted()
    var
        R: Record "NR8 Row";
    begin
        H.Committed(R);
        V(R, 1);
        H.Served();
    end;

    [Test]
    procedure Served_ExtTrig_DbRowCommitted()
    var
        R: Record "NR8 Row";
    begin
        H.Committed(R);
        V(R, 2);
        H.Served();
    end;

    [Test]
    procedure Served_Plain_DbRowCommitted()
    var
        R: Record "NR8 Row";
    begin
        H.Committed(R);
        V(R, 3);
        H.Served();
    end;

    // Round 4, HIGH 2: Get of row A, then the key of the committed row B.
    [Test]
    procedure Served_ExtPlain_DbRowCommitted_GetThenKeyOfCommittedRow()
    var
        R: Record "NR8 Row";
        C: Record "NR8 Row";
    begin
        H.OpenTx(R);
        C.Init();
        C."Code" := 'B';
        C.Name := 'n9';
        C.Insert();
        Commit();
        R.Get('A');
        R."Code" := 'B';
        V(R, 1);
        H.Served();
    end;

    // C:393: another variable changed the committed row.
    [Test]
    procedure Served_ExtPlain_CommittedRowChangedByOtherVariable()
    var
        R: Record "NR8 Row";
        C: Record "NR8 Row";
    begin
        H.Committed(R);
        C.Get('A');
        C.Name := 'n8';
        C.Modify();
        V(R, 1);
        H.Served();
    end;

    // ---- TempNoRow: F:589, F:609; the base field has no cell

    [Test]
    procedure Served_ExtPlain_TempNoRow()
    var
        T: Record "NR8 Row" temporary;
    begin
        TempNoRow(T);
        V(T, 1);
        H.Served();
    end;

    [Test]
    procedure Served_ExtTrig_TempNoRow()
    var
        T: Record "NR8 Row" temporary;
    begin
        TempNoRow(T);
        V(T, 2);
        H.Served();
    end;

    [Test]
    procedure Main_Plain_TempNoRow()
    var
        T: Record "NR8 Row" temporary;
    begin
        TempNoRow(T);
        V(T, 3);
        H.Refused();
    end;

    // ---- TempRow: K:592, K:605, K:618

    [Test]
    procedure Served_ExtPlain_TempRow()
    var
        T: Record "NR8 Row" temporary;
    begin
        TempRow(T);
        V(T, 1);
        H.Served();
    end;

    [Test]
    procedure Served_ExtTrig_TempRow()
    var
        T: Record "NR8 Row" temporary;
    begin
        TempRow(T);
        V(T, 2);
        H.Served();
    end;

    [Test]
    procedure Served_Plain_TempRow()
    var
        T: Record "NR8 Row" temporary;
    begin
        TempRow(T);
        V(T, 3);
        H.Served();
    end;

    // Round 4, HIGH 1: Insert C, Modify C, Delete C, Insert A.
    [Test]
    procedure Served_ExtPlain_TempRow_InsertModifyDeleteInsertOther()
    var
        T: Record "NR8 Row" temporary;
    begin
        T.Init();
        T."Code" := 'C';
        T.Insert();
        T.Name := 'n1';
        T.Modify();
        T.Delete();
        T.Init();
        T."Code" := 'A';
        T.Name := 'n0';
        T.Insert();
        V(T, 1);
        H.Served();
    end;

    // Round 4, HIGH 3: the Modify trigger writes an independent temporary store.
    [Test]
    procedure Served_ExtPlain_TempRow_ModifyTriggerWritesOtherTempStore()
    var
        T: Record "NR8 Row" temporary;
    begin
        TempRow(T);
        Log.Reset('modify-writes-temp');
        T.Name := 'n1';
        T.Modify(true);
        V(T, 1);
        H.Served();
    end;

    // ---- The single cells (K:352, K:364, K:376, H:695, V:856): served in DbRowOpenTx only.

    [Test]
    procedure Served_OneArgument_AfterInsert()
    var
        R: Record "NR8 Row";
    begin
        H.OpenTx(R);
        ValidateOneArgument(R);
        H.Served();
    end;

    [Test]
    procedure Served_OneArgument_AfterGet()
    var
        R: Record "NR8 Row";
        C: Record "NR8 Row";
    begin
        H.OpenTx(C);
        R.Get('A');
        ValidateOneArgument(R);
        H.Served();
    end;

    [Test]
    procedure Served_OneArgument_OverRowOfOtherVariable()
    var
        R: Record "NR8 Row";
        C: Record "NR8 Row";
    begin
        H.OpenTx(C);
        R.Init();
        R."Code" := 'A';
        ValidateOneArgument(R);
        H.Served();
    end;

    [Test]
    procedure Main_OneArgument_NoRow()
    var
        R: Record "NR8 Row";
    begin
        H.NoRow(R);
        ValidateOneArgument(R);
        H.Refused();
    end;

    [Test]
    procedure Main_OneArgument_Committed()
    var
        R: Record "NR8 Row";
    begin
        H.Committed(R);
        ValidateOneArgument(R);
        H.Refused();
    end;

    [Test]
    procedure Main_OneArgument_TempRow()
    var
        T: Record "NR8 Row" temporary;
    begin
        TempRow(T);
        ValidateOneArgument(T);
        H.Refused();
    end;

    [Test]
    procedure Served_BeforeEvent_AfterInsert()
    var
        R: Record "NR8 Row";
    begin
        H.OpenTx(R);
        ValidateBefore(R);
        H.Served();
    end;

    [Test]
    procedure Served_BeforeEvent_AfterGet()
    var
        R: Record "NR8 Row";
        C: Record "NR8 Row";
    begin
        H.OpenTx(C);
        R.Get('A');
        ValidateBefore(R);
        H.Served();
    end;

    [Test]
    procedure Main_BeforeEvent_Committed()
    var
        R: Record "NR8 Row";
    begin
        H.Committed(R);
        ValidateBefore(R);
        H.Refused();
    end;

    [Test]
    procedure Main_BeforeEvent_TempRow()
    var
        T: Record "NR8 Row" temporary;
    begin
        TempRow(T);
        ValidateBefore(T);
        H.Refused();
    end;

    [Test]
    procedure Served_SingleInstanceExtTrig_AfterInsert()
    var
        R: Record "NR8 Row";
    begin
        H.OpenTx(R);
        ValidateSingle(R);
        H.Served();
    end;

    [Test]
    procedure Served_SingleInstanceExtTrig_AfterGet()
    var
        R: Record "NR8 Row";
        C: Record "NR8 Row";
    begin
        H.OpenTx(C);
        R.Get('A');
        ValidateSingle(R);
        H.Served();
    end;

    [Test]
    procedure Main_SingleInstanceExtTrig_Committed()
    var
        R: Record "NR8 Row";
    begin
        H.Committed(R);
        ValidateSingle(R);
        H.Refused();
    end;

    [Test]
    procedure Main_SingleInstanceExtTrig_NoRow()
    var
        R: Record "NR8 Row";
    begin
        H.NoRow(R);
        ValidateSingle(R);
        H.Refused();
    end;
}
