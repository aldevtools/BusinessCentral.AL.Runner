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

    local procedure Seed(var R: Record "NXV Row")
    begin
        R.DeleteAll();
        R.K := 'OLD';
        R.V := 'sto';
        R.Insert();
    end;
}
