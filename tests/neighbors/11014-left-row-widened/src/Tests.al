codeunit 69339 "N11014 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "N11014 Log Mgt";

    local procedure Check(Expected: Text; ExpectedCurrent: Text; Current: Text)
    begin
        if Log.Take() <> Expected then
            Error('log differs');
        if Current <> ExpectedCurrent then
            Error('current row differs: %1', Current);
    end;

    local procedure RunPlain(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N11014 Plain";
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

    local procedure RunOpenCode(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N11014 OpenCode";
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

    local procedure RunKeyFilterAll(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N11014 KeyFilterAll";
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

    local procedure RunKeyFilterNarrow(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N11014 KeyFilterNarrow";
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

    local procedure RunKeyFilterG2(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N11014 KeyFilterG2";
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

    local procedure RunProps(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N11014 Props";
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

    local procedure RunSaveValuesPage(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N11014 SaveValuesPage";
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

    local procedure RunSetView(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N11014 SetView";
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

    local procedure RunEditableOffOpen(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N11014 EditableOffOpen";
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

    local procedure RunGetRec(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N11014 GetRec";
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

    local procedure RunExtBase(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N11014 ExtBase";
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

    local procedure RunSubBase(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N11014 SubBase";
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

    local procedure RunSubOther(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N11014 SubOther";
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

    local procedure RunTwoExt(ViewMode: Boolean; Mode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N11014 TwoExt";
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

    [Test]
    procedure Edit_G0Before_B_G1_Plain()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunPlain(false, 0, 'B', 'G1'));
    end;

    [Test]
    procedure Edit_G0After_B_G1_Plain()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunPlain(false, 1, 'B', 'G1'));
    end;

    [Test]
    procedure Edit_G2Before_B_G1_Plain()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunPlain(false, 2, 'B', 'G1'));
    end;

    [Test]
    procedure Edit_G2After_B_G1_Plain()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunPlain(false, 3, 'B', 'G1'));
    end;

    [Test]
    procedure View_G0Before_B_G1_Plain()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunPlain(true, 0, 'B', 'G1'));
    end;

    [Test]
    procedure View_G0After_B_G1_Plain()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunPlain(true, 1, 'B', 'G1'));
    end;

    [Test]
    procedure View_G2Before_B_G1_Plain()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunPlain(true, 2, 'B', 'G1'));
    end;

    [Test]
    procedure View_G2After_B_G1_Plain()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunPlain(true, 3, 'B', 'G1'));
    end;

    [Test]
    procedure Edit_G0Before_B_G9_Plain()
    begin
        Check('A:start B;A:updated B;A:done B;C:;C:', '', RunPlain(false, 0, 'B', 'G9'));
    end;

    [Test]
    procedure View_G2Before_B_G9_Plain()
    begin
        Check('A:start B;A:updated B;A:done B', '', RunPlain(true, 2, 'B', 'G9'));
    end;

    [Test]
    procedure View_G2Before_A_G2_Plain()
    begin
        Check('A:start A;A:updated A;A:done A;C:B', 'B', RunPlain(true, 2, 'A', 'G2'));
    end;

    [Test]
    procedure View_G0After_F_G1_Plain()
    begin
        Check('A:start F;A:updated F;A:done F;C:E', 'E', RunPlain(true, 1, 'F', 'G1'));
    end;

    [Test]
    procedure Edit_G0Before_B_G1_OpenCode()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunOpenCode(false, 0, 'B', 'G1'));
    end;

    [Test]
    procedure View_G2Before_B_G1_OpenCode()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunOpenCode(true, 2, 'B', 'G1'));
    end;

    [Test]
    procedure Edit_G2Before_B_G1_PropsExpressionDelayedInsertFalse()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunProps(false, 2, 'B', 'G1'));
    end;

    [Test]
    procedure Edit_G0Before_B_G1_ExtensionSameApp()
    begin
        Check('A:start B;A:updated B;A:done B;C:C;X:C', 'C', RunExtBase(false, 0, 'B', 'G1'));
    end;

    [Test]
    procedure View_G0After_B_G1_ExtensionSameApp()
    begin
        Check('A:start B;A:updated B;A:done B;C:C;X:C', 'C', RunExtBase(true, 1, 'B', 'G1'));
    end;

    [Test]
    procedure Edit_G0Before_B_G1_SubscriberCurr()
    begin
        Check('A:start B;A:updated B;A:done B;C:C;S:C', 'C', RunSubBase(false, 0, 'B', 'G1'));
    end;

    [Test]
    procedure Edit_G0Before_B_G1_SubscriberOtherEvent_Kept()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunSubOther(false, 0, 'B', 'G1'));
    end;

    [Test]
    procedure Edit_G0Before_B_G1_TwoExtensions_Kept()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunTwoExt(false, 0, 'B', 'G1'));
    end;

    [Test]
    procedure Edit_G0Before_B_G1_SaveValues_Served()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunSaveValuesPage(false, 0, 'B', 'G1'));
    end;

    [Test]
    procedure Edit_G0Before_B_G1_SetTableView_Kept()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunSetView(false, 0, 'B', 'G1'));
    end;

    [Test]
    procedure Edit_G0Before_B_G1_EditableOffInOpen_Kept()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunEditableOffOpen(false, 0, 'B', 'G1'));
    end;

    [Test]
    procedure View_G0Before_B_G1_EditableOffInOpen()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunEditableOffOpen(true, 0, 'B', 'G1'));
    end;

    [Test]
    procedure Edit_G0Before_B_G1_OnAfterGetRecord_Kept()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunGetRec(false, 0, 'B', 'G1'));
    end;

    [Test]
    procedure Edit_G0Before_B_G1_KeyFilterAll()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunKeyFilterAll(false, 0, 'B', 'G1'));
    end;

    [Test]
    procedure View_G2After_B_G1_KeyFilterAll()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunKeyFilterAll(true, 3, 'B', 'G1'));
    end;

    [Test]
    procedure Edit_G0Before_B_G1_KeyFilterNarrow()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunKeyFilterNarrow(false, 0, 'B', 'G1'));
    end;

    [Test]
    procedure View_G2After_B_G1_KeyFilterNarrow()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunKeyFilterNarrow(true, 3, 'B', 'G1'));
    end;

    [Test]
    procedure Edit_G0Before_B_G1_KeyFilterG2()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunKeyFilterG2(false, 0, 'B', 'G1'));
    end;

    [Test]
    procedure View_G2After_B_G1_KeyFilterG2()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunKeyFilterG2(true, 3, 'B', 'G1'));
    end;

    [Test]
    procedure View_G0Before_B_G1_SaveValues_Carried()
    begin
        Check('A:start B;A:updated B;A:done B;C:C', 'C', RunSaveValuesPage(true, 0, 'B', 'G1'));
    end;
}
