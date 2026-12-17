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
        if Log.Dump() <> 'r x=sto ; T! x=sto' then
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

    local procedure Seed(var R: Record "NXV Row")
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
    end;
}
