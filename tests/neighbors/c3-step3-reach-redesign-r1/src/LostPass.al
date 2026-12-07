// Review round 1 of the reach redesign (H1, M1-M3). LP Src.V in My Company is written by install code after its read of
// User Login there (the marked row). A test that reads that row itself is the test main does not run; a test that gets
// the value from an earlier test (a global, a row that test wrote) is one main runs.
table 53900 "LP Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
        field(3; RD; Text[100])
        {
            trigger OnValidate()
            var
                D: Date;
            begin
                D := WorkDate();
            end;
        }
        field(4; WR; Text[100])
        {
            trigger OnValidate()
            begin
                WorkDate(DMY2Date(1, 1, 2020));
            end;
        }
    }
    keys { key(PK; K) { Clustered = true; } }
}

table 53906 "LP Src"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[100]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 53905 "LP Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        UserLogin: RecordRef;
        R: Record "LP Src";
        Answer: Text;
    begin
        UserLogin.Open(9008);
        Answer := 'no row';
        if not UserLogin.IsEmpty() then
            Answer := 'row';
        R.K := 'M';
        R.V := Answer;
        if R.Insert() then;
    end;
}

codeunit 53901 "LP Holder"
{
    SingleInstance = true;

    var
        N: Integer;

    procedure Set(NewN: Integer)
    begin
        N := NewN;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

codeunit 53907 "LP Lib"
{
    // 0 on BC: the row says 'no row' (6 characters).
    procedure Marked(): Integer
    var
        R: Record "LP Src";
    begin
        R.ChangeCompany('My Company');
        R.Get('M');
        exit(StrLen(R.V) - 6);
    end;
}

codeunit 53902 "LP A Source"
{
    Subtype = Test;

    var
        G: Integer;

    [Test]
    procedure A1_ReadsMarkedRow_KeepsValueInGlobals()
    var
        Lib: Codeunit "LP Lib";
        Holder: Codeunit "LP Holder";
    begin
        G := Lib.Marked();
        Holder.Set(G);
    end;

    [Test]
    procedure A2_SameCodeunitLater_RandomizeGlobal()
    begin
        Randomize(G + 1);
    end;

    [Test]
    procedure A3_AfterA2_RandomRead_Jump()
    begin
        if Random(10) > 20 then
            Error('Random(10) gave more than 10');
    end;
}

codeunit 53903 "LP B Later"
{
    Subtype = Test;

    [Test]
    procedure B1_OtherCodeunitLater_RandomizeHolder()
    var
        Holder: Codeunit "LP Holder";
    begin
        Randomize(Holder.Get() + 1);
    end;

    [Test]
    procedure B2_Control_HolderJump()
    var
        Holder: Codeunit "LP Holder";
    begin
        if Holder.Get() = 0 then
            exit;
    end;

    [Test]
    procedure B3_NoMarkedValue()
    var
        I: Integer;
    begin
        I := 1;
        Randomize(I);
    end;
}

codeunit 53904 "LP C Gaps"
{
    Subtype = Test;

    local procedure TwoRows()
    var
        R: Record "LP Row";
    begin
        R.DeleteAll();
        R.K := '0';
        R.V := 'a';
        R.Insert();
        R.K := '1';
        R.V := 'a';
        R.Insert();
    end;

    [Test]
    procedure G1_ForeachElement_WorkDateSet()
    var
        Lib: Codeunit "LP Lib";
        L: List of [Integer];
        X: Integer;
    begin
        L.Add(Lib.Marked());
        foreach X in L do
            WorkDate(DMY2Date(X + 1, 1, 2020));
    end;

    [Test]
    procedure G1b_NextTest_WorkDateRead_Jump()
    begin
        if Date2DMY(WorkDate(), 3) <> 2020 then
            Error('the work date was set back before this test: %1', WorkDate());
    end;

    [Test]
    procedure G2_ForVariable_Randomize()
    var
        Lib: Codeunit "LP Lib";
        I: Integer;
    begin
        for I := Lib.Marked() to 1 do
            Randomize(I + 1);
    end;

    [Test]
    procedure G3_ModifyAllMarkedFilter_UnmodifiedRowRead_Jump()
    var
        Lib: Codeunit "LP Lib";
        R: Record "LP Row";
        R2: Record "LP Row";
    begin
        TwoRows();
        R.SetRange(K, Format(Lib.Marked()));
        R.ModifyAll(V, 'x');
        R2.Get('1');
        if R2.V <> 'a' then
            Error('row 1 was modified');
    end;

    [Test]
    procedure G4_ModifyResultUsedMarkedKey_OtherRowRead_Jump()
    var
        Lib: Codeunit "LP Lib";
        R: Record "LP Row";
        R2: Record "LP Row";
        Ok: Boolean;
    begin
        TwoRows();
        R.K := Format(Lib.Marked());
        R.V := 'x';
        Ok := R.Modify();
        R2.Get('1');
        if R2.V <> 'a' then
            Error('row 1 was modified');
    end;

    [Test]
    procedure G5_InsertResultUsedMarkedKey_OtherRowRead_Jump()
    var
        Lib: Codeunit "LP Lib";
        R: Record "LP Row";
        R2: Record "LP Row";
        Ok: Boolean;
    begin
        TwoRows();
        R.K := Format(Lib.Marked());
        R.V := 'x';
        Ok := R.Insert();
        R2.Get('1');
        if R2.V <> 'a' then
            Error('row 1 was modified');
    end;

    [Test]
    procedure G6_SameTest_LastErrorTextIntoWorkDate()
    var
        Lib: Codeunit "LP Lib";
        I: Integer;
        T: Text;
    begin
        asserterror Evaluate(I, 'x' + Format(Lib.Marked()));
        T := GetLastErrorText();
        WorkDate(DMY2Date(StrLen(T) mod 20 + 1, 1, 2020));
    end;

    [Test]
    procedure G7_LastErrorTextRead_Jump_AfterCaughtRaise()
    var
        Lib: Codeunit "LP Lib";
        I: Integer;
    begin
        asserterror Evaluate(I, 'x' + Format(Lib.Marked()));
        if StrPos(GetLastErrorText(), 'x0') = 0 then
            Error('not the text: %1', GetLastErrorText());
    end;

    [Test]
    procedure G9_Control_WorkDateSetFromMarked()
    var
        Lib: Codeunit "LP Lib";
    begin
        WorkDate(DMY2Date(Lib.Marked() + 1, 1, 2020));
    end;
}

codeunit 53908 "LP D Rows"
{
    Subtype = Test;

    [Test]
    procedure D1_WritesRowFromMarkedValue()
    var
        Lib: Codeunit "LP Lib";
        R: Record "LP Row";
        Ok: Boolean;
    begin
        R.K := 'D';
        R.V := Format(Lib.Marked());
        Ok := R.Insert();
    end;

    [Test]
    procedure D2_LaterTest_CleansTheTable()
    var
        R: Record "LP Row";
    begin
        R.DeleteAll();
    end;
}

// Review round 1, M1: a write that leaves rows alone without a raise. Each test reads the marked value itself and has
// rows of its own (no test deletes a row another test marked), so each test shows only its own write. The key takes
// its mark through `Evaluate` with a used result: a direct assignment converts into Code[20], which flags by itself.
codeunit 53909 "LP E Writes"
{
    Subtype = Test;

    local procedure TwoRows(P: Code[10])
    var
        R: Record "LP Row";
    begin
        R.K := P + '0';
        R.V := 'a';
        R.Insert();
        R.K := P + '1';
        R.V := 'a';
        R.Insert();
    end;

    local procedure RowOneUnchanged(P: Code[10])
    var
        R2: Record "LP Row";
    begin
        R2.Get(P + '1');
        if R2.V <> 'a' then
            Error('row 1 was modified');
    end;

    [Test]
    procedure E0_Control_First_UnmarkedModifyAll()
    var
        R: Record "LP Row";
    begin
        TwoRows('E0-');
        R.SetRange(K, 'E0-0');
        R.ModifyAll(V, 'x');
        RowOneUnchanged('E0-');
    end;

    [Test]
    procedure E1_ModifyAllMarkedFilter_UnmodifiedRowRead()
    var
        Lib: Codeunit "LP Lib";
        R: Record "LP Row";
    begin
        TwoRows('E1-');
        R.SetRange(K, 'E1-' + Format(Lib.Marked()));
        R.ModifyAll(V, 'x');
        RowOneUnchanged('E1-');
    end;

    [Test]
    procedure E2_ModifyResultUsedMarkedKey_OtherRowRead()
    var
        Lib: Codeunit "LP Lib";
        R: Record "LP Row";
        Ok: Boolean;
    begin
        TwoRows('E2-');
        Ok := Evaluate(R.K, 'E2-' + Format(Lib.Marked()));
        R.V := 'x';
        Ok := R.Modify();
        RowOneUnchanged('E2-');
    end;

    [Test]
    procedure E3_InsertResultUsedMarkedKey_OtherRowRead()
    var
        Lib: Codeunit "LP Lib";
        R: Record "LP Row";
        Ok: Boolean;
    begin
        TwoRows('E3-');
        Ok := Evaluate(R.K, 'E3-' + Format(Lib.Marked() + 1));
        R.V := 'x';
        Ok := R.Insert();
        RowOneUnchanged('E3-');
    end;

    [Test]
    procedure E4_RecordRefModifyResultUsedMarkedKey_OtherRowRead()
    var
        Lib: Codeunit "LP Lib";
        R: Record "LP Row";
        Ref: RecordRef;
        Ok: Boolean;
    begin
        TwoRows('E4-');
        Ok := Evaluate(R.K, 'E4-' + Format(Lib.Marked()));
        R.V := 'x';
        Ref.GetTable(R);
        Ok := Ref.Modify();
        RowOneUnchanged('E4-');
    end;

    [Test]
    procedure E5_RecordRefInsertResultUsedMarkedKey_OtherRowRead()
    var
        Lib: Codeunit "LP Lib";
        R: Record "LP Row";
        Ref: RecordRef;
        Ok: Boolean;
    begin
        TwoRows('E5-');
        Ok := Evaluate(R.K, 'E5-' + Format(Lib.Marked() + 1));
        R.V := 'x';
        Ref.GetTable(R);
        Ok := Ref.Insert();
        RowOneUnchanged('E5-');
    end;

    // Review round 1, L2: `WorkDate()` without an argument only reads. A trigger that runs inside a Validate with a
    // marked value has that value as the operand of everything it does: the read is followed (no refusal), the setter
    // form is not.
    [Test]
    procedure W1_WorkDateReadInTriggerOfMarkedValidate()
    var
        Lib: Codeunit "LP Lib";
        R: Record "LP Row";
    begin
        R.Validate(RD, Format(Lib.Marked()));
    end;

    [Test]
    procedure W2_WorkDateSetInTriggerOfMarkedValidate()
    var
        Lib: Codeunit "LP Lib";
        R: Record "LP Row";
    begin
        R.Validate(WR, Format(Lib.Marked()));
    end;

    // The branch flags the test, and the setter under it is an effect the marks do not follow (review round 2, W3):
    // the test read the install row itself, so it is refused, as W2. The unmasked twins are in "LP W Branch".
    [Test]
    procedure W3_WorkDateSetUnderMarkedBranch_Jump()
    var
        Lib: Codeunit "LP Lib";
    begin
        if Lib.Marked() = 0 then
            WorkDate(DMY2Date(1, 1, 2020));
    end;
}

// Review round 2, W3: a setter of session state that runs under a branch a marked value decided. The work date it
// sets carries no mark, so the tests after it must not run clean. No refused test is before a pair in this codeunit
// and the two after it, so each reader row shows only its own setter.
codeunit 53910 "LP W Branch"
{
    Subtype = Test;

    [Test]
    procedure W4_WorkDateSetUnderMarkedBranch_ReadsInstallRow()
    var
        Lib: Codeunit "LP Lib";
    begin
        if Lib.Marked() = 0 then
            WorkDate(DMY2Date(1, 1, 2020));
    end;

    [Test]
    procedure W4b_NextTest_WorkDateRead_Jump()
    begin
        if Date2DMY(WorkDate(), 3) <> 2020 then
            Error('the work date was set back before this test: %1', WorkDate());
    end;
}

// The marked value comes from a global an earlier test left: main runs the setter test, so it is flagged, not refused.
codeunit 53911 "LP X Branch Global"
{
    Subtype = Test;

    var
        Kept: Integer;

    local procedure SetWorkDate()
    begin
        WorkDate(DMY2Date(1, 1, 2020));
    end;

    [Test]
    procedure X1_ReadsMarkedRow_KeepsValueInGlobal()
    var
        Lib: Codeunit "LP Lib";
    begin
        Kept := Lib.Marked();
    end;

    // The setter runs in a routine called under the branch.
    [Test]
    procedure X2_WorkDateSetInCalleeUnderMarkedBranch()
    begin
        if Kept = 0 then
            SetWorkDate();
    end;

    [Test]
    procedure X2b_NextTest_WorkDateRead_Jump()
    begin
        if Date2DMY(WorkDate(), 3) <> 2020 then
            Error('the work date was set back before this test: %1', WorkDate());
    end;
}

// The branch is in a callee and decides whether it raises: the setter after the call runs only when it did not.
codeunit 53912 "LP Y Branch Raise"
{
    Subtype = Test;

    var
        Kept: Integer;

    local procedure RaiseUnlessZero(N: Integer)
    begin
        if N <> 0 then
            Error('not zero');
    end;

    [Test]
    procedure Y1_ReadsMarkedRow_KeepsValueInGlobal()
    var
        Lib: Codeunit "LP Lib";
    begin
        Kept := Lib.Marked();
    end;

    [Test]
    procedure Y2_WorkDateSetAfterCalleeThatRaisesUnderMarkedBranch()
    begin
        RaiseUnlessZero(Kept);
        WorkDate(DMY2Date(1, 1, 2020));
    end;

    [Test]
    procedure Y2b_NextTest_WorkDateRead_Jump()
    begin
        if Date2DMY(WorkDate(), 3) <> 2020 then
            Error('the work date was set back before this test: %1', WorkDate());
    end;
}

// The branch is in a callee that returned without a raise. The setter after the call counts as well: the runtime does
// not know that no arm of the branch raises or leaves, so every effect after the decision is one of the marked value.
codeunit 53913 "LP Z Branch Returned"
{
    Subtype = Test;

    var
        Kept: Integer;
        Seen: Boolean;

    local procedure Look(N: Integer)
    begin
        if N = 0 then
            Seen := true;
    end;

    [Test]
    procedure Z1_ReadsMarkedRow_KeepsValueInGlobal()
    var
        Lib: Codeunit "LP Lib";
    begin
        Kept := Lib.Marked();
    end;

    [Test]
    procedure Z2_WorkDateSetAfterCalleeBranchReturned()
    begin
        Look(Kept);
        WorkDate(DMY2Date(1, 1, 2020));
    end;

    [Test]
    procedure Z2b_NextTest_WorkDateRead_Jump()
    begin
        if Date2DMY(WorkDate(), 3) <> 2020 then
            Error('the work date was set back before this test: %1', WorkDate());
    end;
}

// ADR-086 step 4: a carrier the marks follow (here a global) that is written after a marked value decided the test's
// course takes the mark, so the test that reads it later is flagged. On head aafcd601a6 V2b ran clean.
codeunit 53914 "LP V Branch Carrier"
{
    Subtype = Test;

    var
        Kept: Integer;
        Seen: Boolean;

    [Test]
    procedure V1_ReadsMarkedRow_KeepsValueInGlobal()
    var
        Lib: Codeunit "LP Lib";
    begin
        Kept := Lib.Marked();
    end;

    [Test]
    procedure V2_GlobalSetUnderMarkedBranch()
    begin
        if Kept = 0 then
            Seen := true;
    end;

    [Test]
    procedure V2b_NextTest_GlobalRead_Jump()
    begin
        if not Seen then
            Error('the global was not set before this test');
    end;
}

// The row twin of V: a stored row written under the marked branch.
codeunit 53915 "LP V Row Carrier"
{
    Subtype = Test;

    var
        Kept: Integer;

    [Test]
    procedure V3_ReadsMarkedRow_KeepsValueInGlobal()
    var
        Lib: Codeunit "LP Lib";
    begin
        Kept := Lib.Marked();
    end;

    [Test]
    procedure V4_RowInsertedUnderMarkedBranch()
    var
        R: Record "LP Row";
    begin
        if Kept = 0 then begin
            R.K := 'V4';
            R.V := 'seen';
            R.Insert();
        end;
    end;

    [Test]
    procedure V4b_NextTest_RowRead_Jump()
    var
        R: Record "LP Row";
    begin
        R.Get('V4');
        if R.V <> 'seen' then
            Error('the row was not written before this test');
    end;
}

// The buffer twin of V: a record buffer and a List that a callee writes through a `var` parameter under the marked
// branch. The callee's parameter is a local; the buffer it shares with the caller's global is the carrier.
codeunit 53916 "LP V Buffer Carrier"
{
    Subtype = Test;

    var
        Kept: Integer;
        Buf: Record "LP Row";
        Numbers: List of [Integer];

    local procedure SetField(var Target: Record "LP Row")
    begin
        Target.V := 'seen';
    end;

    local procedure AddTo(var Target: List of [Integer])
    begin
        Target.Add(1);
    end;

    [Test]
    procedure V5_ReadsMarkedRow_KeepsValueInGlobal()
    var
        Lib: Codeunit "LP Lib";
    begin
        Kept := Lib.Marked();
    end;

    [Test]
    procedure V6_BufferFieldAndListSetUnderMarkedBranch()
    begin
        if Kept = 0 then begin
            SetField(Buf);
            AddTo(Numbers);
        end;
    end;

    [Test]
    procedure V6b_NextTest_BufferRead_Jump()
    begin
        if Buf.V <> 'seen' then
            Error('the buffer was not written before this test');
    end;

    [Test]
    procedure V6c_NextTest_ListRead_Jump()
    begin
        if Numbers.Count() <> 1 then
            Error('the list was not written before this test');
    end;
}

// The SingleInstance twin of V: the global of another codeunit, written by its own procedure under the marked branch.
codeunit 53920 "LP V Holder"
{
    SingleInstance = true;

    var
        N: Integer;

    procedure Set(NewN: Integer)
    begin
        N := NewN;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

codeunit 53917 "LP V Holder Carrier"
{
    Subtype = Test;

    var
        Kept: Integer;

    [Test]
    procedure V7_ReadsMarkedRow_KeepsValueInGlobal()
    var
        Lib: Codeunit "LP Lib";
    begin
        Kept := Lib.Marked();
    end;

    [Test]
    procedure V8_HolderSetUnderMarkedBranch()
    var
        Holder: Codeunit "LP V Holder";
    begin
        if Kept = 0 then
            Holder.Set(77);
    end;

    [Test]
    procedure V8b_NextTest_HolderRead_Jump()
    var
        Holder: Codeunit "LP V Holder";
    begin
        if Holder.Get() <> 77 then
            Error('the holder was not set before this test');
    end;
}

// Still open (an absence mark, a later slice of ADR-086): the branch the marked value did not take writes nothing, so
// the global keeps its value without a mark, and the test that reads it later runs clean.
codeunit 53919 "LP V Branch Not Taken"
{
    Subtype = Test;

    var
        Kept: Integer;
        Seen: Boolean;

    [Test]
    procedure V9_ReadsMarkedRow_KeepsValueInGlobal()
    var
        Lib: Codeunit "LP Lib";
    begin
        Kept := Lib.Marked();
    end;

    [Test]
    procedure V10_GlobalNotSetUnderMarkedBranch()
    begin
        if Kept <> 0 then
            Seen := true;
    end;

    [Test]
    procedure V10b_NextTest_GlobalRead_Jump()
    begin
        if Seen then
            Error('the global was set before this test');
    end;
}
