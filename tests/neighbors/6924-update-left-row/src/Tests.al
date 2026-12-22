codeunit 69249 "N6924 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "N6924 Log Mgt";

    local procedure Check(Expected: Text; ExpectedCurrent: Text; Current: Text)
    begin
        if Log.Take() <> Expected then
            Error('log differs');
        if Current <> ExpectedCurrent then
            Error('current row differs: %1', Current);
    end;

    local procedure RunCurr(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N6924 List Curr";
    begin
        Log.Seed();
        if ViewMode then
            Lst.OpenView()
        else
            Lst.OpenEdit();
        Lst.GoToKey(StartNo);
        Log.Clear();
        case Mode of
            0:
                Lst.FilterG0Before.SetValue(GroupCode);
            1:
                Lst.FilterG0After.SetValue(GroupCode);
            2:
                Lst.FilterG2Before.SetValue(GroupCode);
            3:
                Lst.FilterG2After.SetValue(GroupCode);
        end;
        Current := Lst."No.".Value();
        Lst.Close();
    end;

    local procedure RunGet(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N6924 List Get";
    begin
        Log.Seed();
        if ViewMode then
            Lst.OpenView()
        else
            Lst.OpenEdit();
        Lst.GoToKey(StartNo);
        Log.Clear();
        case Mode of
            0:
                Lst.FilterG0Before.SetValue(GroupCode);
            1:
                Lst.FilterG0After.SetValue(GroupCode);
            2:
                Lst.FilterG2Before.SetValue(GroupCode);
            3:
                Lst.FilterG2After.SetValue(GroupCode);
        end;
        Current := Lst."No.".Value();
        Lst.Close();
    end;

    local procedure RunBoth(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N6924 List Both";
    begin
        Log.Seed();
        if ViewMode then
            Lst.OpenView()
        else
            Lst.OpenEdit();
        Lst.GoToKey(StartNo);
        Log.Clear();
        case Mode of
            0:
                Lst.FilterG0Before.SetValue(GroupCode);
            1:
                Lst.FilterG0After.SetValue(GroupCode);
            2:
                Lst.FilterG2Before.SetValue(GroupCode);
            3:
                Lst.FilterG2After.SetValue(GroupCode);
        end;
        Current := Lst."No.".Value();
        Lst.Close();
    end;

    local procedure RunPart(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N6924 List Part";
    begin
        Log.Seed();
        if ViewMode then
            Lst.OpenView()
        else
            Lst.OpenEdit();
        Lst.GoToKey(StartNo);
        Log.Clear();
        case Mode of
            0:
                Lst.FilterG0Before.SetValue(GroupCode);
            1:
                Lst.FilterG0After.SetValue(GroupCode);
            2:
                Lst.FilterG2Before.SetValue(GroupCode);
            3:
                Lst.FilterG2After.SetValue(GroupCode);
        end;
        Current := Lst."No.".Value();
        Lst.Close();
    end;

    // RZG_Edit_G0Before_B_G1_DropsRow
    [Test]
    procedure Edit_G0Before_B_G1_Pinned()
    var
        Current: Text;
    begin
        Current := RunCurr(false, 0, 'B', 'G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', Current);
    end;

    // RZG_Edit_G2After_A_G2_DropsRow
    [Test]
    procedure Edit_G2After_A_G2_Pinned()
    var
        Current: Text;
    begin
        Current := RunCurr(false, 3, 'A', 'G2');
        Check('A:start A;A:updated A;A:done A;C:B', 'B', Current);
    end;

    // RZG_Edit_G2After_B_G9_EmptyView
    [Test]
    procedure Edit_G2After_B_G9_Pinned()
    var
        Current: Text;
    begin
        Current := RunCurr(false, 3, 'B', 'G9');
        Check('A:start B;A:updated B;A:done B;C:;C:', '', Current);
    end;

    // RZG_View_G0Before_B_G1_DropsRow
    [Test]
    procedure View_G0Before_B_G1_Pinned()
    var
        Current: Text;
    begin
        Current := RunCurr(true, 0, 'B', 'G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', Current);
    end;

    // RZG_View_G0Before_F_G1_DropsRow
    [Test]
    procedure View_G0Before_F_G1_Pinned()
    var
        Current: Text;
    begin
        Current := RunCurr(true, 0, 'F', 'G1');
        Check('A:start F;A:updated F;A:done F;C:E', 'E', Current);
    end;

    // RZG_View_G0Before_B_G9_EmptyView
    [Test]
    procedure View_G0Before_B_G9_Pinned()
    var
        Current: Text;
    begin
        Current := RunCurr(true, 0, 'B', 'G9');
        Check('A:start B;A:updated B;A:done B', '', Current);
    end;

    // View with the filter in group 0 after the Update: not measured, refused
    [Test]
    procedure View_G0After_B_G1_NotPinned()
    var
        Current: Text;
    begin
        Current := RunCurr(true, 1, 'B', 'G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', Current);
    end;

    // View with the filter in group 2 before the Update: not measured, refused
    [Test]
    procedure View_G2Before_B_G1_NotPinned()
    var
        Current: Text;
    begin
        Current := RunCurr(true, 2, 'B', 'G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', Current);
    end;

    // Edit, group 0 before the Update, empty view: not measured, refused
    [Test]
    procedure Edit_G0Before_B_G9_NotPinned()
    var
        Current: Text;
    begin
        Current := RunCurr(false, 0, 'B', 'G9');
        Check('A:start B;A:updated B;A:done B;C:;C:', '', Current);
    end;

    // only OnAfterGetRecord: main's answer
    [Test]
    procedure Get_Edit_G0Before_B_G1()
    var
        Current: Text;
    begin
        Current := RunGet(false, 0, 'B', 'G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', Current);
    end;

    // OnAfterGetRecord and OnAfterGetCurrRecord: main's answer
    [Test]
    procedure Both_Edit_G0Before_B_G1()
    var
        Current: Text;
    begin
        Current := RunBoth(false, 0, 'B', 'G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', Current);
    end;

    // page with a part: main's answer
    [Test]
    procedure Part_Edit_G0Before_B_G1()
    var
        Current: Text;
    begin
        Current := RunPart(false, 0, 'B', 'G1');
        Check('A:start B;A:updated B;A:done B;C:C', 'C', Current);
    end;
}
