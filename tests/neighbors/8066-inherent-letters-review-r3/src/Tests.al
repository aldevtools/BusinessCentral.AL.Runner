codeunit 78790 "NT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mock: Codeunit "Permissions Mock";
        LogG: Codeunit "GT Log";

    // all.other.insnew.none
    [Test]
    procedure dpc_all_other_insnew_none()
    var
        Row: Record "DC All";
        Seed: Record "DC All";
        N: Integer;
        B: Boolean;
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.ChangeCompany('My Company');
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Mock.Set('DS None 92150');
        asserterror begin
            Row.ChangeCompany('My Company');
            Row.Init();
            Row.Id := 9;
            Row.Insert();
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78721 DC All Insert: Neighbors 8066 review r3)', 'DB:ClientInsertDenied');
    end;
    // all.other.get.none
    [Test]
    procedure dpc_all_other_get_none()
    var
        Row: Record "DC All";
        Seed: Record "DC All";
        N: Integer;
        B: Boolean;
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.ChangeCompany('My Company');
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Mock.Set('DS None 92150');
        asserterror begin
            Row.ChangeCompany('My Company');
            Row.Get(1);
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78721 DC All Read: Neighbors 8066 review r3)', 'DB:ClientReadDenied');
    end;
    // all.same.insnew.none
    [Test]
    procedure dpc_all_same_insnew_none()
    var
        Row: Record "DC All";
        Seed: Record "DC All";
        N: Integer;
        B: Boolean;
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Mock.Set('DS None 92150');
        asserterror begin
            Row.Init();
            Row.Id := 9;
            Row.Insert();
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78721 DC All Insert: Neighbors 8066 review r3)', 'DB:ClientInsertDenied');
    end;
    // hostall.srcper.other.calcfields.none
    [Test]
    procedure dpc_hostall_srcper_other_calcfields_none()
    var
        Row: Record "DC Host All";
        Src: Record "DC Per";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Src.ChangeCompany('My Company');
        Src.DeleteAll();
        Src.Id := 1;
        Src.Value := 3;
        Src.Insert();
        Mock.Set('DS None 92150');
        asserterror begin
            Row.ChangeCompany('My Company');
            Row.CalcFields(SumPer);
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78720 DC Per IndirectRead: Neighbors 8066 review r3)', 'DB:ClientReadDenied');
    end;
    // off.insdup.false.none
    [Test]
    procedure glob_off_insdup_false_none()
    var
        Row: Record "GT Off";
        Seed: Record "GT Off";
        Log: Codeunit "GT Log";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Seed.Id := 3;
        Seed.Insert();
        Log.Clear_();
        Mock.Set('GS None 91950');
        asserterror begin
            Row.Init();
            Row.Id := 1;
            Row.Insert(false);
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78700 GT Off Insert: Neighbors 8066 review r3)', 'DB:ClientInsertDenied');
        if LogG.Get_() <> '' then
            Error('events: %1', LogG.Get_());
    end;
    // off.modmiss.false.none
    [Test]
    procedure glob_off_modmiss_false_none()
    var
        Row: Record "GT Off";
        Seed: Record "GT Off";
        Log: Codeunit "GT Log";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Seed.Id := 3;
        Seed.Insert();
        Log.Clear_();
        Mock.Set('GS None 91950');
        asserterror begin
            Row.Init();
            Row.Id := 9;
            Row.Modify(false);
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78700 GT Off Modify: Neighbors 8066 review r3)', 'DB:ClientModifyDenied');
        if LogG.Get_() <> '' then
            Error('events: %1', LogG.Get_());
    end;
    // on.trunc.-.none
    [Test]
    procedure glob_on_trunc_x_none()
    var
        Row: Record "GT On";
        Seed: Record "GT On";
        Log: Codeunit "GT Log";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Seed.Id := 3;
        Seed.Insert();
        Log.Clear_();
        Mock.Set('GS None 91950');
        asserterror begin
            Row.Truncate();
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78701 GT On Delete: Neighbors 8066 review r3)', 'DB:ClientDeleteDenied');
        if LogG.Get_() <> '' then
            Error('events: %1', LogG.Get_());
    end;
    // all.other.modmiss.none
    [Test]
    procedure dpc_all_other_modmiss_none()
    var
        Row: Record "DC All";
        Seed: Record "DC All";
        N: Integer;
        B: Boolean;
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.ChangeCompany('My Company');
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Mock.Set('DS None 92150');
        asserterror begin
            Row.ChangeCompany('My Company');
            Row.Init();
            Row.Id := 9;
            Row.Modify();
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78721 DC All Modify: Neighbors 8066 review r3)', 'DB:ClientModifyDenied');
    end;
    // per.other.insnew.none
    [Test]
    procedure dpc_per_other_insnew_none()
    var
        Row: Record "DC Per";
        Seed: Record "DC Per";
        N: Integer;
        B: Boolean;
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.ChangeCompany('My Company');
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Mock.Set('DS None 92150');
        asserterror begin
            Row.ChangeCompany('My Company');
            Row.Init();
            Row.Id := 9;
            Row.Insert();
            Error('ok:');
        end;
        Check('You do not have the following permissions on TableData 78720 DC Per: Insert for company My Company.\\To view details about your permissions, see the Effective Permissions page.', 'DB:ClientInsertDenied');
    end;
    // hostper.srcall.other.calcfields.none
    [Test]
    procedure dpc_hostper_srcall_other_calcfields_none()
    var
        Row: Record "DC Host Per";
        Src: Record "DC All";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Src.ChangeCompany('My Company');
        Src.DeleteAll();
        Src.Id := 1;
        Src.Value := 3;
        Src.Insert();
        Mock.Set('DS None 92150');
        asserterror begin
            Row.ChangeCompany('My Company');
            Row.CalcFields(SumAll);
            Error('ok:');
        end;
        Check('You do not have the following permissions on TableData 78721 DC All: IndirectRead for company My Company.\\To view details about your permissions, see the Effective Permissions page.', 'DB:ClientReadDenied');
    end;
    // sub.modallnomatch.false.none
    [Test]
    procedure row_sub_modallnomatch_false_none()
    var
        Row: Record "RT Sub";
        Seed: Record "RT Sub";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Seed.Id := 3;
        Seed.Insert();
        Mock.Set('RS 0');
        asserterror begin
            Row.SetRange(Id, 99);
            Row.ModifyAll(Value, 5, false);
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78742 RT Sub Read: Neighbors 8066 review r3)', 'DB:ClientReadDenied');
    end;
    // sub.modallnomatch.false.R
    [Test]
    procedure row_sub_modallnomatch_false_R()
    var
        Row: Record "RT Sub";
        Seed: Record "RT Sub";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Seed.Id := 3;
        Seed.Insert();
        Mock.Set('RS 1');
        asserterror begin
            Row.SetRange(Id, 99);
            Row.ModifyAll(Value, 5, false);
            Error('ok:');
        end;
        Check('ok:', 'Dialog');
    end;
    // on.modallnomatch.false.none
    [Test]
    procedure row_on_modallnomatch_false_none()
    var
        Row: Record "RT On";
        Seed: Record "RT On";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Seed.Id := 3;
        Seed.Insert();
        Mock.Set('RS 0');
        asserterror begin
            Row.SetRange(Id, 99);
            Row.ModifyAll(Value, 5, false);
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78741 RT On Read: Neighbors 8066 review r3)', 'DB:ClientReadDenied');
    end;
    // on.modallnomatch.false.R
    [Test]
    procedure row_on_modallnomatch_false_R()
    var
        Row: Record "RT On";
        Seed: Record "RT On";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Seed.Id := 3;
        Seed.Insert();
        Mock.Set('RS 1');
        asserterror begin
            Row.SetRange(Id, 99);
            Row.ModifyAll(Value, 5, false);
            Error('ok:');
        end;
        Check('ok:', 'Dialog');
    end;
    // on.delallnomatch.true.none
    [Test]
    procedure row_on_delallnomatch_true_none()
    var
        Row: Record "RT On";
        Seed: Record "RT On";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Seed.Id := 3;
        Seed.Insert();
        Mock.Set('RS 0');
        asserterror begin
            Row.SetRange(Id, 99);
            Row.DeleteAll(true);
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78741 RT On Read: Neighbors 8066 review r3)', 'DB:ClientReadDenied');
    end;
    // trg.delallnomatch.true.r
    [Test]
    procedure row_trg_delallnomatch_true_r()
    var
        Row: Record "RT Trg";
        Seed: Record "RT Trg";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Seed.Id := 3;
        Seed.Insert();
        Mock.Set('RS 2');
        asserterror begin
            Row.SetRange(Id, 99);
            Row.DeleteAll(true);
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78743 RT Trg Read: Neighbors 8066 review r3)', 'DB:ClientReadDenied');
    end;
    // on.insdup.false.none
    [Test]
    procedure glob_on_insdup_false_none()
    var
        Row: Record "GT On";
        Seed: Record "GT On";
        Log: Codeunit "GT Log";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Seed.Id := 3;
        Seed.Insert();
        Log.Clear_();
        Mock.Set('GS None 91950');
        asserterror begin
            Row.Init();
            Row.Id := 1;
            Row.Insert(false);
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78701 GT On Insert: Neighbors 8066 review r3)', 'DB:ClientInsertDenied');
        if LogG.Get_() <> 'dI;' then
            Error('events: %1', LogG.Get_());
    end;
    // on.modmiss.false.none
    [Test]
    procedure glob_on_modmiss_false_none()
    var
        Row: Record "GT On";
        Seed: Record "GT On";
        Log: Codeunit "GT Log";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Seed.Id := 3;
        Seed.Insert();
        Log.Clear_();
        Mock.Set('GS None 91950');
        asserterror begin
            Row.Init();
            Row.Id := 9;
            Row.Modify(false);
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78701 GT On Modify: Neighbors 8066 review r3)', 'DB:ClientModifyDenied');
        if LogG.Get_() <> 'dM;' then
            Error('events: %1', LogG.Get_());
    end;
    // on.delmiss.false.none
    [Test]
    procedure glob_on_delmiss_false_none()
    var
        Row: Record "GT On";
        Seed: Record "GT On";
        Log: Codeunit "GT Log";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Seed.Id := 3;
        Seed.Insert();
        Log.Clear_();
        Mock.Set('GS None 91950');
        asserterror begin
            Row.Init();
            Row.Id := 9;
            Row.Delete(false);
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78701 GT On Delete: Neighbors 8066 review r3)', 'DB:ClientDeleteDenied');
        if LogG.Get_() <> 'dD;' then
            Error('events: %1', LogG.Get_());
    end;
    // on.renmiss.-.none
    [Test]
    procedure glob_on_renmiss_x_none()
    var
        Row: Record "GT On";
        Seed: Record "GT On";
        Log: Codeunit "GT Log";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Seed.Id := 3;
        Seed.Insert();
        Log.Clear_();
        Mock.Set('GS None 91950');
        asserterror begin
            Row.Init();
            Row.Id := 9;
            Row.Rename(8);
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78701 GT On Modify: Neighbors 8066 review r3)', 'DB:ClientModifyDenied');
        if LogG.Get_() <> 'dR;' then
            Error('events: %1', LogG.Get_());
    end;
    // on.insdup.true.none
    [Test]
    procedure glob_on_insdup_true_none()
    var
        Row: Record "GT On";
        Seed: Record "GT On";
        Log: Codeunit "GT Log";
    begin
        if not Mock.IsStarted() then
            Mock.Start();
        Mock.ClearAssignments();
        Seed.DeleteAll();
        Seed.Id := 1;
        Seed.Insert();
        Seed.Id := 2;
        Seed.Insert();
        Seed.Id := 3;
        Seed.Insert();
        Log.Clear_();
        Mock.Set('GS None 91950');
        asserterror begin
            Row.Init();
            Row.Id := 1;
            Row.Insert(true);
            Error('ok:');
        end;
        Check('Sorry, the current permissions prevented the action. (TableData 78701 GT On Insert: Neighbors 8066 review r3)', 'DB:ClientInsertDenied');
        if LogG.Get_() <> 'dI;' then
            Error('events: %1', LogG.Get_());
    end;
    local procedure Check(Text: Text; Code: Text)
    var
        What: Text;
        Got: Text;
    begin
        What := GetLastErrorText();
        Got := GetLastErrorCode();
        ClearLastError();
        Mock.ClearAssignments();
        Mock.Stop();
        if (CopyStr(What, 1, StrLen(Text)) <> Text) or (Got <> Code) then
            Error('got %1|%2', What, Got);
    end;
}
