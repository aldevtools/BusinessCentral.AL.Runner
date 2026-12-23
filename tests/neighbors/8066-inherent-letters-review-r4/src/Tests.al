codeunit 78840 "N4 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mock: Codeunit "Permissions Mock";

    [Test]
    procedure empty_off_modall_false_none()
    var
        Row: Record "N4 Off";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Row.ModifyAll(Value, 5, false);
            Error('ok:');
        end;
        Report_('empty_off_modall_false_none');
    end;

    [Test]
    procedure empty_off_modall_true_none()
    var
        Row: Record "N4 Off";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Row.ModifyAll(Value, 5, true);
            Error('ok:');
        end;
        Report_('empty_off_modall_true_none');
    end;

    [Test]
    procedure empty_off_delall_false_none()
    var
        Row: Record "N4 Off";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Row.DeleteAll(false);
            Error('ok:');
        end;
        Report_('empty_off_delall_false_none');
    end;

    [Test]
    procedure empty_off_delall_true_none()
    var
        Row: Record "N4 Off";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Row.DeleteAll(true);
            Error('ok:');
        end;
        Report_('empty_off_delall_true_none');
    end;

    [Test]
    procedure empty_off_delall_true_read()
    var
        Row: Record "N4 Off";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 Read');
        asserterror begin
            Row.DeleteAll(true);
            Error('ok:');
        end;
        Report_('empty_off_delall_true_read');
    end;

    [Test]
    procedure empty_on_modall_false_none()
    var
        Row: Record "N4 On";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Row.ModifyAll(Value, 5, false);
            Error('ok:');
        end;
        Report_('empty_on_modall_false_none');
    end;

    [Test]
    procedure empty_on_modall_true_none()
    var
        Row: Record "N4 On";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Row.ModifyAll(Value, 5, true);
            Error('ok:');
        end;
        Report_('empty_on_modall_true_none');
    end;

    [Test]
    procedure empty_on_delall_false_none()
    var
        Row: Record "N4 On";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Row.DeleteAll(false);
            Error('ok:');
        end;
        Report_('empty_on_delall_false_none');
    end;

    [Test]
    procedure empty_on_delall_true_none()
    var
        Row: Record "N4 On";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Row.DeleteAll(true);
            Error('ok:');
        end;
        Report_('empty_on_delall_true_none');
    end;

    [Test]
    procedure empty_on_delall_true_read()
    var
        Row: Record "N4 On";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 Read');
        asserterror begin
            Row.DeleteAll(true);
            Error('ok:');
        end;
        Report_('empty_on_delall_true_read');
    end;

    [Test]
    procedure empty_sub_modall_false_none()
    var
        Row: Record "N4 Sub";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Row.ModifyAll(Value, 5, false);
            Error('ok:');
        end;
        Report_('empty_sub_modall_false_none');
    end;

    [Test]
    procedure empty_sub_modall_true_none()
    var
        Row: Record "N4 Sub";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Row.ModifyAll(Value, 5, true);
            Error('ok:');
        end;
        Report_('empty_sub_modall_true_none');
    end;

    [Test]
    procedure empty_sub_delall_false_none()
    var
        Row: Record "N4 Sub";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Row.DeleteAll(false);
            Error('ok:');
        end;
        Report_('empty_sub_delall_false_none');
    end;

    [Test]
    procedure empty_sub_delall_true_none()
    var
        Row: Record "N4 Sub";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Row.DeleteAll(true);
            Error('ok:');
        end;
        Report_('empty_sub_delall_true_none');
    end;

    [Test]
    procedure empty_sub_delall_true_read()
    var
        Row: Record "N4 Sub";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 Read');
        asserterror begin
            Row.DeleteAll(true);
            Error('ok:');
        end;
        Report_('empty_sub_delall_true_read');
    end;

    [Test]
    procedure empty_trg_modall_false_none()
    var
        Row: Record "N4 Trg";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Row.ModifyAll(Value, 5, false);
            Error('ok:');
        end;
        Report_('empty_trg_modall_false_none');
    end;

    [Test]
    procedure empty_trg_modall_true_none()
    var
        Row: Record "N4 Trg";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Row.ModifyAll(Value, 5, true);
            Error('ok:');
        end;
        Report_('empty_trg_modall_true_none');
    end;

    [Test]
    procedure empty_trg_delall_false_none()
    var
        Row: Record "N4 Trg";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Row.DeleteAll(false);
            Error('ok:');
        end;
        Report_('empty_trg_delall_false_none');
    end;

    [Test]
    procedure empty_trg_delall_true_none()
    var
        Row: Record "N4 Trg";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Row.DeleteAll(true);
            Error('ok:');
        end;
        Report_('empty_trg_delall_true_none');
    end;

    [Test]
    procedure empty_trg_delall_true_read()
    var
        Row: Record "N4 Trg";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 Read');
        asserterror begin
            Row.DeleteAll(true);
            Error('ok:');
        end;
        Report_('empty_trg_delall_true_read');
    end;

    [Test]
    procedure empty_ref_sub_delall_false_none()
    var
        Row: Record "N4 Sub";
        Ref: RecordRef;
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Ref.Open(Database::"N4 Sub");
            Ref.DeleteAll(false);
            Error('ok:');
        end;
        Report_('empty_ref_sub_delall_false_none');
    end;

    [Test]
    procedure try_used_on_modall_read()
    var
        Row: Record "N4 On";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Row.Id := 3;
        Row.Insert();
        Mock.Set('N4 Read');
        asserterror begin
            if Try_23() then
                Error('ok:true')
            else
                Error('ok:trapped|%1|%2', GetLastErrorText(), GetLastErrorCode());
        end;
        Report_('try_used_on_modall_read');
    end;

    [Test]
    procedure try_unused_on_modall_none()
    var
        Row: Record "N4 On";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Row.Id := 3;
        Row.Insert();
        Mock.Set('N4 None');
        asserterror begin
            Try_24();
            Error('ok:');
        end;
        Report_('try_unused_on_modall_none');
    end;

    [Test]
    procedure try_used_on_delall_read()
    var
        Row: Record "N4 On";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Row.Id := 3;
        Row.Insert();
        Mock.Set('N4 Read');
        asserterror begin
            if Try_26() then
                Error('ok:true')
            else
                Error('ok:trapped|%1|%2', GetLastErrorText(), GetLastErrorCode());
        end;
        Report_('try_used_on_delall_read');
    end;

    [Test]
    procedure try_unused_on_delall_none()
    var
        Row: Record "N4 On";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Row.Id := 3;
        Row.Insert();
        Mock.Set('N4 None');
        asserterror begin
            Try_27();
            Error('ok:');
        end;
        Report_('try_unused_on_delall_none');
    end;

    [Test]
    procedure try_unused_sub_modall_none()
    var
        Row: Record "N4 Sub";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Row.Id := 3;
        Row.Insert();
        Mock.Set('N4 None');
        asserterror begin
            Try_30();
            Error('ok:');
        end;
        Report_('try_unused_sub_modall_none');
    end;

    [Test]
    procedure try_unused_sub_delall_none()
    var
        Row: Record "N4 Sub";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Row.Id := 3;
        Row.Insert();
        Mock.Set('N4 None');
        asserterror begin
            Try_33();
            Error('ok:');
        end;
        Report_('try_unused_sub_delall_none');
    end;

    [Test]
    procedure empty_ref_sub_delall_true_none()
    var
        Row: Record "N4 Sub";
        Ref: RecordRef;
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Mock.Set('N4 None');
        asserterror begin
            Ref.Open(Database::"N4 Sub");
            Ref.DeleteAll(true);
            Error('ok:');
        end;
        Report_('empty_ref_sub_delall_true_none');
    end;

    [Test]
    procedure try_used_on_modall_none()
    var
        Row: Record "N4 On";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Row.Id := 3;
        Row.Insert();
        Mock.Set('N4 None');
        asserterror begin
            if Try_22() then
                Error('ok:true')
            else
                Error('ok:trapped|%1|%2', GetLastErrorText(), GetLastErrorCode());
        end;
        Report_('try_used_on_modall_none');
    end;

    [Test]
    procedure try_used_on_delall_none()
    var
        Row: Record "N4 On";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Row.Id := 3;
        Row.Insert();
        Mock.Set('N4 None');
        asserterror begin
            if Try_25() then
                Error('ok:true')
            else
                Error('ok:trapped|%1|%2', GetLastErrorText(), GetLastErrorCode());
        end;
        Report_('try_used_on_delall_none');
    end;

    [Test]
    procedure try_used_sub_modall_none()
    var
        Row: Record "N4 Sub";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Row.Id := 3;
        Row.Insert();
        Mock.Set('N4 None');
        asserterror begin
            if Try_28() then
                Error('ok:true')
            else
                Error('ok:trapped|%1|%2', GetLastErrorText(), GetLastErrorCode());
        end;
        Report_('try_used_sub_modall_none');
    end;

    [Test]
    procedure try_used_sub_modall_read()
    var
        Row: Record "N4 Sub";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Row.Id := 3;
        Row.Insert();
        Mock.Set('N4 Read');
        asserterror begin
            if Try_29() then
                Error('ok:true')
            else
                Error('ok:trapped|%1|%2', GetLastErrorText(), GetLastErrorCode());
        end;
        Report_('try_used_sub_modall_read');
    end;

    [Test]
    procedure try_used_sub_delall_none()
    var
        Row: Record "N4 Sub";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Row.Id := 3;
        Row.Insert();
        Mock.Set('N4 None');
        asserterror begin
            if Try_31() then
                Error('ok:true')
            else
                Error('ok:trapped|%1|%2', GetLastErrorText(), GetLastErrorCode());
        end;
        Report_('try_used_sub_delall_none');
    end;

    [Test]
    procedure try_used_sub_delall_read()
    var
        Row: Record "N4 Sub";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        Row.Id := 3;
        Row.Insert();
        Mock.Set('N4 Read');
        asserterror begin
            if Try_32() then
                Error('ok:true')
            else
                Error('ok:trapped|%1|%2', GetLastErrorText(), GetLastErrorCode());
        end;
        Report_('try_used_sub_delall_read');
    end;

    [TryFunction]
    local procedure Try_22()
    var
        Row: Record "N4 On";
    begin
        Row.SetRange(Id, 99);
        Row.ModifyAll(Value, 5);
    end;

    [TryFunction]
    local procedure Try_23()
    var
        Row: Record "N4 On";
    begin
        Row.SetRange(Id, 99);
        Row.ModifyAll(Value, 5);
    end;

    [TryFunction]
    local procedure Try_24()
    var
        Row: Record "N4 On";
    begin
        Row.SetRange(Id, 99);
        Row.ModifyAll(Value, 5);
    end;

    [TryFunction]
    local procedure Try_25()
    var
        Row: Record "N4 On";
    begin
        Row.SetRange(Id, 99);
        Row.DeleteAll();
    end;

    [TryFunction]
    local procedure Try_26()
    var
        Row: Record "N4 On";
    begin
        Row.SetRange(Id, 99);
        Row.DeleteAll();
    end;

    [TryFunction]
    local procedure Try_27()
    var
        Row: Record "N4 On";
    begin
        Row.SetRange(Id, 99);
        Row.DeleteAll();
    end;

    [TryFunction]
    local procedure Try_28()
    var
        Row: Record "N4 Sub";
    begin
        Row.SetRange(Id, 99);
        Row.ModifyAll(Value, 5);
    end;

    [TryFunction]
    local procedure Try_29()
    var
        Row: Record "N4 Sub";
    begin
        Row.SetRange(Id, 99);
        Row.ModifyAll(Value, 5);
    end;

    [TryFunction]
    local procedure Try_30()
    var
        Row: Record "N4 Sub";
    begin
        Row.SetRange(Id, 99);
        Row.ModifyAll(Value, 5);
    end;

    [TryFunction]
    local procedure Try_31()
    var
        Row: Record "N4 Sub";
    begin
        Row.SetRange(Id, 99);
        Row.DeleteAll();
    end;

    [TryFunction]
    local procedure Try_32()
    var
        Row: Record "N4 Sub";
    begin
        Row.SetRange(Id, 99);
        Row.DeleteAll();
    end;

    [TryFunction]
    local procedure Try_33()
    var
        Row: Record "N4 Sub";
    begin
        Row.SetRange(Id, 99);
        Row.DeleteAll();
    end;

    local procedure Report_(Cell: Text)
    var
        What: Text;
        Code: Text;
    begin
        What := GetLastErrorText();
        Code := GetLastErrorCode();
        ClearLastError();
        Mock.ClearAssignments();
        Mock.Stop();
        Error('OBS|%1|%2|%3', Cell, What, Code);
    end;
}
