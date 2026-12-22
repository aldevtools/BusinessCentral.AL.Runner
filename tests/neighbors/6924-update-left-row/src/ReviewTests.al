// Review round 1 neighbors: each test runs a shape the pinned cells do not measure. Main refuses all of them, so the head must
// refuse them too (no entry in differences.tsv). The tests assert nothing: no behavior is pinned for them.
codeunit 69262 "N6924 Review Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "N6924 Log Mgt";
        Mode: Codeunit "N6924 Mode";

    local procedure RunCurrEdit(Mode2: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N6924 List Curr";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey(StartNo);
        Log.Clear();
        case Mode2 of
            0:
                Lst.FilterG0Before.SetValue(GroupCode);
            1:
                Lst.FilterG0After.SetValue(GroupCode);
            2:
                Lst.FilterG2Before.SetValue(GroupCode);
        end;
        Current := Lst."No.".Value();
        Lst.Close();
    end;

    local procedure RunOrder(OrderMode: Integer; StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N6924 List Order";
    begin
        Mode.Set(OrderMode);
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey(StartNo);
        Log.Clear();
        Lst.FilterG2After.SetValue(GroupCode);
        Current := Lst."No.".Value();
        Lst.Close();
        Mode.Set(0);
    end;

    local procedure RunNotEditable(StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N6924 List NotEditable";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey(StartNo);
        Log.Clear();
        Lst.FilterG2After.SetValue(GroupCode);
        Current := Lst."No.".Value();
        Lst.Close();
    end;

    local procedure RunNoInsert(StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N6924 List NoInsert";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey(StartNo);
        Log.Clear();
        Lst.FilterG2After.SetValue(GroupCode);
        Current := Lst."No.".Value();
        Lst.Close();
    end;

    local procedure RunNoModify(StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N6924 List NoModify";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey(StartNo);
        Log.Clear();
        Lst.FilterG2After.SetValue(GroupCode);
        Current := Lst."No.".Value();
        Lst.Close();
    end;

    local procedure RunExtended(StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N6924 List Extended";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey(StartNo);
        Log.Clear();
        Lst.FilterG2After.SetValue(GroupCode);
        Current := Lst."No.".Value();
        Lst.Close();
    end;

    local procedure RunSubscribed(StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N6924 List Subscribed";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey(StartNo);
        Log.Clear();
        Lst.FilterG2After.SetValue(GroupCode);
        Current := Lst."No.".Value();
        Lst.Close();
    end;

    local procedure RunExtendedField(StartNo: Code[20]; GroupCode: Code[20]) Current: Text
    var
        Lst: TestPage "N6924 List ExtendedField";
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey(StartNo);
        Log.Clear();
        Lst.FilterG2After.SetValue(GroupCode);
        Current := Lst."No.".Value();
        Lst.Close();
    end;

    local procedure RunOtherDeleted(RunTrigger: Boolean) Current: Text
    var
        Lst: TestPage "N6924 List Curr";
        Other: Record "N6924 Other";
    begin
        Log.Seed();
        Other.Id := 1;
        Other.Insert();
        Lst.OpenEdit();
        Lst.GoToKey('B');
        Other.DeleteAll(RunTrigger);
        Lst.FilterG2After.SetValue('G1');
        Current := Lst."No.".Value();
        Lst.Close();
        Mode.Set(0);
    end;

    // HIGH 4: the row settled on is the first of the view, OpenEdit, filter group 0 before the Update: no cell
    [Test]
    procedure FirstRow_Edit_G0Before()
    var
        Current: Text;
    begin
        Current := RunCurrEdit(0, 'A', 'G2');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 4: first row settled on, OpenEdit, group 0 after the Update: no cell
    [Test]
    procedure FirstRow_Edit_G0After()
    var
        Current: Text;
    begin
        Current := RunCurrEdit(1, 'A', 'G2');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 4: first row settled on, OpenEdit, group 2 before the Update: no cell
    [Test]
    procedure FirstRow_Edit_G2Before()
    var
        Current: Text;
    begin
        Current := RunCurrEdit(2, 'A', 'G2');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 2: the page sets another current key in OnOpenPage
    [Test]
    procedure HIGH2_OnOpenPage_SetCurrentKey()
    var
        Current: Text;
    begin
        Current := RunOrder(1, 'B', 'G1');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 2: the page sorts descending in OnOpenPage
    [Test]
    procedure HIGH2_OnOpenPage_Descending()
    var
        Current: Text;
    begin
        Current := RunOrder(2, 'B', 'G1');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 2: the page shows marked rows only, set in OnOpenPage
    [Test]
    procedure HIGH2_OnOpenPage_MarkedOnly()
    var
        Current: Text;
    begin
        Current := RunOrder(3, 'B', 'G1');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 2: the OnValidate sets another current key
    [Test]
    procedure HIGH2_OnValidate_SetCurrentKey()
    var
        Current: Text;
    begin
        Current := RunOrder(4, 'B', 'G1');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 2: the OnValidate sorts descending
    [Test]
    procedure HIGH2_OnValidate_Descending()
    var
        Current: Text;
    begin
        Current := RunOrder(5, 'B', 'G1');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 2: the OnValidate switches to marked rows only
    [Test]
    procedure HIGH2_OnValidate_MarkedOnly()
    var
        Current: Text;
    begin
        Current := RunOrder(6, 'B', 'G1');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 3: page property Editable = false
    [Test]
    procedure HIGH3_NotEditable()
    var
        Current: Text;
    begin
        Current := RunNotEditable('B', 'G1');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 3: page property Editable = false, the filter leaves no row
    [Test]
    procedure HIGH3_NotEditable_EmptyView()
    var
        Current: Text;
    begin
        Current := RunNotEditable('B', 'G9');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 3: page property InsertAllowed = false
    [Test]
    procedure HIGH3_NoInsert()
    var
        Current: Text;
    begin
        Current := RunNoInsert('B', 'G1');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 3: page property InsertAllowed = false, the filter leaves no row
    [Test]
    procedure HIGH3_NoInsert_EmptyView()
    var
        Current: Text;
    begin
        Current := RunNoInsert('B', 'G9');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 3: page property ModifyAllowed = false
    [Test]
    procedure HIGH3_NoModify()
    var
        Current: Text;
    begin
        Current := RunNoModify('B', 'G1');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 3: page property ModifyAllowed = false, the filter leaves no row
    [Test]
    procedure HIGH3_NoModify_EmptyView()
    var
        Current: Text;
    begin
        Current := RunNoModify('B', 'G9');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 1: a page extension adds OnAfterGetRecord
    [Test]
    procedure HIGH1_PageExtensionTrigger()
    var
        Current: Text;
    begin
        Current := RunExtended('B', 'G1');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 1: a page extension adds a field
    [Test]
    procedure HIGH1_PageExtensionField()
    var
        Current: Text;
    begin
        Current := RunExtendedField('B', 'G1');
        if Current = 'never' then
            Error('unreachable');
    end;

    // HIGH 1: a subscriber to an event of the page
    [Test]
    procedure HIGH1_Subscriber()
    var
        Current: Text;
    begin
        Current := RunSubscribed('B', 'G1');
        if Current = 'never' then
            Error('unreachable');
    end;

    // LOW 2: DeleteAll(true) of another table between the calls, its OnDelete runs
    [Test]
    procedure LOW2_DeleteAllRunTrigger()
    var
        Current: Text;
    begin
        Current := RunOtherDeleted(true);
        if Current = 'never' then
            Error('unreachable');
    end;

    // LOW 1: a List with no row trigger (main's refresh): First, Next and GoToKey after the Update
    [Test]
    procedure NoRowTriggers_MovesAfterUpdate()
    var
        Lst: TestPage "N6924 List NoRowTriggers";
        Seen: Text;
    begin
        Log.Seed();
        Lst.OpenEdit();
        Lst.GoToKey('B');
        Lst.FilterG2After.SetValue('G1');
        Seen := Lst."No.".Value();
        if Lst.First() then
            Seen += '|' + Lst."No.".Value();
        if Lst.Next() then
            Seen += '|' + Lst."No.".Value();
        if Lst.GoToKey('E') then
            Seen += '|' + Lst."No.".Value();
        Lst.Close();
        if Seen = 'never' then
            Error('unreachable');
    end;
}
