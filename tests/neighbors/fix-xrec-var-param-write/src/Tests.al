codeunit 51783 "NXV Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NXV Log";

    [Test]
    procedure Modify_TPVar()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('var');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_CopyOutRead()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('cuvalread');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'c x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_EventOutRead()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('evtval');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 's x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_CodeunitRunOut()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('curun');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'r x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_CopyRecNotAlias()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('cuvalrec');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'c x=buf ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Rename_TPVar()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('var');
        R.V := 'buf';
        R.Rename('REN');
        if Log.Dump() <> 'p x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Insert_TPVar()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('var');
        R.K := 'NEW';
        R.V := 'buf';
        R.Insert(true);
        if Log.Dump() <> 'p x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_TPVal()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('val');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p x=buf ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_TPVarNoRead()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('varnoread');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_NestedProcCopyByVar()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('nested');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p x=buf ; n x=xch ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_CodeunitVarThenProc()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('cuvarthenproc');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_OtherRecordProcVar()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('other');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p x= ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Delete_TPVar()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('var');
        R.V := 'buf';
        R.Delete(true);
        if Log.Dump() <> 'p x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_AssignWhole()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('assign');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p x=asg ; T! x=asg' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_TPVar_Temp()
    var
        R: Record "NXV Row" temporary;
    begin
        Seed(R);
        Log.Reset('var');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Insert_TPVar_Temp()
    var
        R: Record "NXV Row" temporary;
    begin
        Seed(R);
        Log.Reset('var');
        R.K := 'NEW';
        R.V := 'buf';
        R.Insert(true);
        if Log.Dump() <> 'p x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_PageSetRecordOut()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('pagesetrec');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'pg x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_PageSetTableViewOut()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('pageview');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'pt x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_PageRunOut()
    var
        R: Record "NXV Row";
        B: Record "NXV Row";
        TP: TestPage "NXV Card";
    begin
        Seed(R);
        B.K := 'B';
        B.V := 'bee';
        B.Insert();
        Log.Reset('pagerun');
        R.V := 'buf';
        TP.Trap();
        R.Modify(true);
        Log.Add('tp=' + TP.V.Value);
        if Log.Dump() <> 'T! x=buf ; tp=bee' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_CopyNeverRead()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('ignore');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_TPVarParamRead()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('paramread');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p X=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_TPVarWriteXRecReadParam()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('writexrec');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p X=xw ; T! x=xw' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_ByValueSecondParamUnread()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('twoparams');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_WriteXRecTriggerReadsAfter()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('writeafter');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'T! x=xw' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_XRecInDeadBranch()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('deadbranch');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p X=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_AssignCopyNeverRead()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('assignunread');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_AssignCopyRead()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('assignread');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'y=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_ClearXRecReadParam()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('clearread');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p X= ; T! x=' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_FpbOut()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('fpb');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'f=VERSION(1) SORTING(Field1) WHERE(Field2=1(xch)) ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_NestedShareByVar()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('nestshare');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p x=xch ; n X=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure ExtBefore_Modify_TPVar()
    var
        R: Record "NXV Ext Row";
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
        Log.Reset('var');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p x=xch ; E! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure ExtBefore_Modify_AssignCopyNeverRead()
    var
        R: Record "NXV Ext Row";
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
        Log.Reset('assignunread');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'E! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure ExtBefore_Modify_ReadXRecOnly()
    var
        R: Record "NXV Ext Row";
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
        Log.Reset('readonly');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p x=buf ; E! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure ExtBefore_Modify_ParamOnly()
    var
        R: Record "NXV Ext Row";
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
        Log.Reset('paramonly');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p X=xch ; E! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    // Modify(true) on the buffer as Get left it, from a procedure of the test codeunit: the chain corpus
    // XRecTableProcThroughCodeunit.al OnModify_RecProc :607 pins without the parameter (a copy of the trigger's xRec).
    [Test]
    procedure AfterGet_Modify_TPVar()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('var');
        ModifyWith();
        if Log.Dump() <> 'p x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure AfterGet_Modify_AssignCopyNeverRead()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('assignunread');
        ModifyWith();
        if Log.Dump() <> 'T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure AfterGet_Modify_ReadXRecOnly()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('readonly');
        ModifyWith();
        if Log.Dump() <> 'p x=sto ; T! x=sto' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure AfterGet_Modify_ParamOnly()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('paramread');
        ModifyWith();
        if Log.Dump() <> 'p X=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    local procedure ModifyWith()
    var
        R: Record "NXV Row";
    begin
        R.Get('OLD');
        R.Modify(true);
    end;

    // Last: main refuses it, and a test after a refused one is flagged for that.
    [Test]
    procedure Delete_SameAppExtProcRead()
    var
        R: Record "NXV Five";
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
        Log.Reset('');
        R.V := 'buf';
        R.Delete(true);
        if Log.Dump() <> 'e x=buf ; b' then
            Error('log: %1', Log.Dump());
    end;

    local procedure Seed(var R: Record "NXV Row")
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
    end;
}
