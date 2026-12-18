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
        if Log.Dump() <> 'r x=buf ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_TPVarWriteXRecReadParam()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('xrecwrite');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'r x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_TPVarWriteParamReadParam()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('parampair');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'r x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_TPVarNamedThenParam()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('namedthenparam');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'n k=OLD ; r x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_NamedOnly()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('namedonly');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'n x=buf ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_NamedParam()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('namedparam');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'n x=buf ; r x=buf ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_CpyIn()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('cpyin');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p x=cpy ; T! x=cpy' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_TfIn()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('tfin');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'p x=tfi ; T! x=tfi' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_FpbX()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('fpbx');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'fp VERSION(1) SORTING(Field1) WHERE(Field2=1(xf)) ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_TableTriggerCopyOutOfExtTable()
    var
        R: Record "NXV Ext Row";
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
        Log.Reset('own');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'EB! x=buf ; c x=xch ; EA! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_PageRunNonKey()
    var
        R: Record "NXV Row";
        TP: TestPage "NXV Card";
    begin
        Seed(R);
        Log.Reset('runnonkey');
        R.V := 'buf';
        TP.Trap();
        R.Modify(true);
        Log.Add('tp=' + TP.V.Value);
        if Log.Dump() <> 'T! x=xch ; tp=sto' then
            Error('log: %1', Log.Dump());
    end;

    local procedure Seed(var R: Record "NXV Row")
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
    end;

    [Test]
    procedure Modify_SetRecNamed()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('setrecnamed');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'pg x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_RunKeyNamed()
    var
        R: Record "NXV Row";
        B: Record "NXV Row";
        TP: TestPage "NXV Card";
    begin
        Seed(R);
        B.K := 'B';
        B.V := 'bee';
        B.Insert();
        Log.Reset('runkeynamed');
        R.V := 'buf';
        TP.Trap();
        R.Modify(true);
        Log.Add('tp=' + TP.V.Value);
        if Log.Dump() <> 'T! x=buf ; tp=bee' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_FilterNamed()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('filternamed');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'fp VERSION(1) SORTING(Field1) WHERE(Field2=1(xf)) ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_ViewNamed()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('viewnamed');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'pt x= ; T! x=buf' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_DeadName()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('deadname');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'r x=xch ; T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_XRecWriteNoRead()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('xrecwritenoread');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'T! x=xch' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_QuietFilterAddRecordRef()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('qfilterrr');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'rr VERSION(1) SORTING(Field1) WHERE(Field2=1(xf))' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_QuietFilterAddRecord()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('qfilterar');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'ar VERSION(1) SORTING(Field1) WHERE(Field2=1(xf))' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_QuietFilterSetTableView()
    var
        R: Record "NXV Row";
        TP: TestPage "NXV Card";
    begin
        Seed(R);
        Log.Reset('qfilterstv');
        TP.Trap();
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'pt x=' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_QuietFieldAddRecordRef()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('qfieldrr');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'rr VERSION(1) SORTING(Field1)' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_QuietFieldAddRecord()
    var
        R: Record "NXV Row";
    begin
        Seed(R);
        Log.Reset('qfieldar');
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'ar VERSION(1) SORTING(Field1)' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_QuietFieldSetTableView()
    var
        R: Record "NXV Row";
        TP: TestPage "NXV Card";
    begin
        Seed(R);
        Log.Reset('qfieldstv');
        TP.Trap();
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'pt x=' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_QuietFilterPageRun()
    var
        R: Record "NXV Row";
        TP: TestPage "NXV Card";
    begin
        Seed(R);
        Log.Reset('qfilterrun');
        TP.Trap();
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'run' then
            Error('log: %1', Log.Dump());
    end;

    [Test]
    procedure Modify_QuietFieldPageRun()
    var
        R: Record "NXV Row";
        TP: TestPage "NXV Card";
    begin
        Seed(R);
        Log.Reset('qfieldrun');
        TP.Trap();
        R.V := 'buf';
        R.Modify(true);
        if Log.Dump() <> 'run' then
            Error('log: %1', Log.Dump());
    end;
}
