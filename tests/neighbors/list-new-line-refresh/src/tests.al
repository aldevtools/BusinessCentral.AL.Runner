// The expected texts are the values of corpus pull request 2830 (codeunit "HFA Tests") and, for Rec_*_Close, of corpus pull request 2850 (codeunit "HFC Tests"); a test without one shows what it observed.
codeunit 78702 "NLR Lib"
{
    var
        Log: Codeunit "NLR Log";

    procedure Start(Many: Boolean)
    var
        Row: Record "NLR Row";
        Line: Record "NLR Line";
        Other: Record "NLR Other";
        I: Integer;
    begin
        Row.DeleteAll();
        AddRow('A1', 1);
        AddRow('B1', 3);
        AddRow('B2', 3);
        AddRow('B3', 3);
        if Many then
            for I := 1 to 80 do
                AddRow('D' + Format(1000 + I, 0, 9), 4);
        Other.DeleteAll();
        Other."No." := 1;
        Other.Insert();
        Line.DeleteAll();
        for I := 1 to 3 do begin
            Line."No." := I * 10000;
            Line.Batch := 3;
            Line.Insert();
        end;
        Log.Take();
    end;

    procedure AddRow(No: Code[20]; Batch: Integer)
    var
        Row: Record "NLR Row";
    begin
        Row.Init();
        Row."No." := No;
        Row.Batch := Batch;
        Row.Insert();
    end;

    procedure ClearOther()
    var
        Other: Record "NLR Other";
    begin
        Other.DeleteAll();
    end;

    procedure ModifyRow(No: Code[20])
    var
        Row: Record "NLR Row";
    begin
        Row.Get(No);
        Row.Note := 'changed';
        Row.Modify();
    end;

    procedure Check(Obs: Text; Expected: Text)
    begin
        if Expected = '' then
            Error('OBSERVED %1', Obs);
        if Obs <> Expected then
            Error('BC %1 RUNNER %2', Expected, Obs);
    end;

}

codeunit 78703 "NLR RecNew Cells"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure RecNew_NoRow_None()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;W:0;|BatchCtl=/5:V;v;W:5;W:5;|Next=false,=/5:|First=false,=/5:|close:');
    end;

    [Test]
    procedure RecNew_NoRow_AddUpd()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddUpd.Invoke();
        Obs += 'AddUpd=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;W:0;|BatchCtl=/5:V;v;W:5;W:5;|AddUpd=/5:A:;a:;R:Z1;R:Z2;R:Z1;W:5;|Next=false,=/5:|First=true,=Z1/5:|close:R:Z1;');
    end;

    [Test]
    procedure RecNew_NoRow_Nothing()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;W:0;|BatchCtl=/5:V;v;W:5;W:5;|Nothing=/5:A:;a:;W:5;W:5;|Next=false,=/5:|First=false,=/5:|close:');
    end;

    [Test]
    procedure RecNew_OneRow_None()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;W:0;|BatchCtl=/1:V;v;R:A1;W:1;|Next=false,=/1:|First=true,=A1/1:|close:R:A1;');
    end;

    [Test]
    procedure RecNew_OneRow_AddUpd()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddUpd.Invoke();
        Obs += 'AddUpd=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;W:0;|BatchCtl=/1:V;v;R:A1;W:1;|AddUpd=/1:R:;A:;a:;R:A1;R:A1;R:Z1;R:Z2;R:A1;W:1;|Next=false,=/1:|First=true,=A1/1:|close:R:A1;');
    end;

    [Test]
    procedure RecNew_OneRow_Nothing()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;W:0;|BatchCtl=/1:V;v;R:A1;W:1;|Nothing=/1:R:;A:;a:;R:A1;R:A1;W:1;|Next=false,=/1:|First=true,=A1/1:|close:R:A1;');
    end;

    [Test]
    procedure RecNew_ThreeRows_None()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;W:0;|BatchCtl=/3:V;v;R:B1;R:B2;R:B3;R:B1;W:3;|Next=false,=/3:|First=true,=B1/3:|close:R:B1;');
    end;

    [Test]
    procedure RecNew_ThreeRows_AddUpd()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddUpd.Invoke();
        Obs += 'AddUpd=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;W:0;|BatchCtl=/3:V;v;R:B1;R:B2;R:B3;R:B1;W:3;|AddUpd=/3:R:;A:;a:;R:B1;R:B1;R:B2;R:B3;R:Z1;R:Z2;R:B1;W:3;|Next=false,=/3:|First=true,=B1/3:|close:R:B1;');
    end;

    [Test]
    procedure RecNew_ThreeRows_Nothing()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;W:0;|BatchCtl=/3:V;v;R:B1;R:B2;R:B3;R:B1;W:3;|Nothing=/3:R:;A:;a:;R:B1;R:B1;R:B2;R:B3;R:B1;W:3;|Next=false,=/3:|First=true,=B1/3:|close:R:B1;');
    end;

    [Test]
    procedure RecNew_ThreeRowsThenNoRow()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;W:0;|BatchCtl=/3:V;v;R:B1;R:B2;R:B3;R:B1;W:3;|BatchCtl=/5:V;v;W:5;W:5;|Next=false,=/5:|First=false,=/5:|close:');
    end;

    [Test]
    procedure RecNew_ThreeRowsThenOneRow()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;W:0;|BatchCtl=/3:V;v;R:B1;R:B2;R:B3;R:B1;W:3;|BatchCtl=/1:V;v;R:A1;W:1;|Next=false,=/1:|First=true,=A1/1:|close:R:A1;');
    end;
}

codeunit 78704 "NLR Both Cells"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure Both_NoRow_None()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;C:;W:0;C:;|BatchCtl=/5:V;v;W:5;C:;W:5;C:;|Next=false,=/5:|First=false,=/5:|close:');
    end;

    [Test]
    procedure Both_NoRow_AddUpd()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddUpd.Invoke();
        Obs += 'AddUpd=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;C:;W:0;C:;|BatchCtl=/5:V;v;W:5;C:;W:5;C:;|AddUpd=/5:A:;a:;R:Z1;R:Z2;R:Z1;R:Z1;C:Z1;W:5;C:;|Next=false,=/5:|First=true,=Z1/5:R:Z1;R:Z1;C:Z1;|close:');
    end;

    [Test]
    procedure Both_OneRow_None()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;C:;W:0;C:;|BatchCtl=/1:V;v;R:A1;R:A1;C:A1;W:1;C:;|Next=false,=/1:|First=true,=A1/1:R:A1;R:A1;C:A1;|close:');
    end;

    [Test]
    procedure Both_OneRow_AddUpd()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddUpd.Invoke();
        Obs += 'AddUpd=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;C:;W:0;C:;|BatchCtl=/1:V;v;R:A1;R:A1;C:A1;W:1;C:;|AddUpd=/1:R:;A:;a:;R:A1;R:A1;R:Z1;R:Z2;R:A1;R:A1;C:A1;W:1;C:;|Next=false,=/1:|First=true,=A1/1:R:A1;R:A1;C:A1;|close:');
    end;

    [Test]
    procedure Both_ThreeRows_None()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;C:;W:0;C:;|BatchCtl=/3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:;|Next=false,=/3:|First=true,=B1/3:R:B1;R:B1;C:B1;|close:');
    end;

    [Test]
    procedure Both_ThreeRows_AddUpd()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddUpd.Invoke();
        Obs += 'AddUpd=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;C:;W:0;C:;|BatchCtl=/3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:;|AddUpd=/3:R:;A:;a:;R:B1;R:B1;R:B2;R:B3;R:Z1;R:Z2;R:B1;R:B1;C:B1;W:3;C:;|Next=false,=/3:|First=true,=B1/3:R:B1;R:B1;C:B1;|close:');
    end;

    [Test]
    procedure Both_ThreeRowsThenNoRow()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;C:;W:0;C:;|BatchCtl=/3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:;|BatchCtl=/5:V;v;W:5;C:;W:5;C:;|Next=false,=/5:|First=false,=/5:|close:');
    end;

    [Test]
    procedure Both_ThreeRowsThenOneRow()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;W:0;C:;W:0;C:;|BatchCtl=/3:V;v;R:B1;R:B2;R:B3;R:B1;R:B1;C:B1;W:3;C:;|BatchCtl=/1:V;v;R:A1;R:A1;C:A1;W:1;C:;|Next=false,=/1:|First=true,=A1/1:R:A1;R:A1;C:A1;|close:');
    end;
}

codeunit 78705 "NLR Curr Cells"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure Curr_NoRow_None()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;C:;C:;|BatchCtl=/0:V;v;C:;C:;|Next=false,=/0:|First=false,=/0:|close:');
    end;

    [Test]
    procedure Curr_NoRow_AddUpd()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddUpd.Invoke();
        Obs += 'AddUpd=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;C:;C:;|BatchCtl=/0:V;v;C:;C:;|AddUpd=/0:A:;a:;C:Z1;C:;|Next=false,=/0:|First=true,=Z1/5:C:Z1;|close:');
    end;

    [Test]
    procedure Curr_OneRow_None()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;C:;C:;|BatchCtl=/0:V;v;C:A1;C:;|Next=false,=/0:|First=true,=A1/1:C:A1;|close:');
    end;

    [Test]
    procedure Curr_OneRow_AddUpd()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddUpd.Invoke();
        Obs += 'AddUpd=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;C:;C:;|BatchCtl=/0:V;v;C:A1;C:;|AddUpd=/0:A:;a:;C:A1;C:;|Next=false,=/0:|First=true,=A1/1:C:A1;|close:');
    end;

    [Test]
    procedure Curr_ThreeRows_None()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;C:;C:;|BatchCtl=/0:V;v;C:B1;C:;|Next=false,=/0:|First=true,=B1/3:C:B1;|close:');
    end;

    [Test]
    procedure Curr_ThreeRows_AddUpd()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddUpd.Invoke();
        Obs += 'AddUpd=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;C:;C:;|BatchCtl=/0:V;v;C:B1;C:;|AddUpd=/0:A:;a:;C:B1;C:;|Next=false,=/0:|First=true,=B1/3:C:B1;|close:');
    end;

    [Test]
    procedure Curr_ThreeRowsThenNoRow()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;C:;C:;|BatchCtl=/0:V;v;C:B1;C:;|BatchCtl=/0:V;v;C:;C:;|Next=false,=/0:|First=false,=/0:|close:');
    end;

    [Test]
    procedure Curr_ThreeRowsThenOneRow()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;C:;C:;|BatchCtl=/0:V;v;C:B1;C:;|BatchCtl=/0:V;v;C:A1;C:;|Next=false,=/0:|First=true,=A1/1:C:A1;|close:');
    end;
}

codeunit 78706 "NLR RecNew Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure RecNew_NoRowThenNoRow()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(6);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_RangeCtl()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.RangeCtl.SetValue(3);
        Obs += 'RangeCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_SameBatch()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(0);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_NoRow_AddFirst()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddFirst.Invoke();
        Obs += 'AddFirst=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_NoRow_MoveRec()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.MoveRec.Invoke();
        Obs += 'MoveRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_NoRow_AssignRec()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AssignRec.Invoke();
        Obs += 'AssignRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_NoRow_SaveRec()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.SaveRec.Invoke();
        Obs += 'SaveRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_NoRow_UpdTrue()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.UpdTrue.Invoke();
        Obs += 'UpdTrue=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_NoRow_DeleteRow()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.DeleteRow.Invoke();
        Obs += 'DeleteRow=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_NoRow_FilterRec()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.FilterRec.Invoke();
        Obs += 'FilterRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThenNoRow_AfterNext()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThenNoRow_AfterAction()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThenNoRow_ClearedOnce()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.StoreCtl.SetValue(3);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(5);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThenNoRow_ClearedTwice()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(3);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(5);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThenOneRow_AfterNext()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThenOneRow_AfterAction()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThenOneRow_ClearedOnce()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.StoreCtl.SetValue(3);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(1);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThenOneRow_ClearedTwice()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(3);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(1);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_NoRowThenOneRow()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThreeTimes()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_Reopen()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take() + '|';
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_FirstReopen()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take() + '|';
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_StoreCtl()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.StoreCtl.SetValue(3);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_SameCtl()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.SameCtl.SetValue(3);
        Obs += 'SameCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_SaveCtl()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.SaveCtl.SetValue(3);
        Obs += 'SaveCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_TrueCtl()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.TrueCtl.SetValue(3);
        Obs += 'TrueCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_TwoActions()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddUpd.Invoke();
        Obs += 'AddUpd=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_NextThenAction()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThenOneRow_RowStored()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.AddRow('B4', 3);
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_GoToKeyFirst()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'GoToKey=' + Format(P.GoToKey('B1'), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_FirstThenNext()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_FirstThenOneRow()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_FirstTwice()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_FirstOK()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.OK().Invoke();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_LineOK()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.OK().Invoke();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_FirstCancel()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Cancel().Invoke();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_LineCancel()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Cancel().Invoke();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThenOneRowPrevious()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Previous=' + Format(P.Previous(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThenOneRowLast()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Last=' + Format(P.Last(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_FirstThenRowModified()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ModifyRow('B1');
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThreeRowsThen_SameCtl_1()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.SameCtl.SetValue(1);
        Obs += 'SameCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThreeRowsThen_SameCtl_5()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.SameCtl.SetValue(5);
        Obs += 'SameCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThreeRowsThen_ClearCtl_0()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.ClearCtl.SetValue(0);
        Obs += 'ClearCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThreeRowsThen_RangeCtl_1()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.RangeCtl.SetValue(1);
        Obs += 'RangeCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThreeRowsThen_TrueCtl_1()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.TrueCtl.SetValue(1);
        Obs += 'TrueCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThreeRowsThen_SaveCtl_1()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.SaveCtl.SetValue(1);
        Obs += 'SaveCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_KeyCtl()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.KeyCtl.SetValue(3);
        Obs += 'KeyCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_MoveCtl()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.MoveCtl.SetValue(3);
        Obs += 'MoveCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_AssignCtl()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AssignCtl.SetValue(3);
        Obs += 'AssignCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ModOtherCtl()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.ModOtherCtl.SetValue(3);
        Obs += 'ModOtherCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_DelOtherCtl()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.DelOtherCtl.SetValue(3);
        Obs += 'DelOtherCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_StoreOwnCtl()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.StoreOwnCtl.SetValue(3);
        Obs += 'StoreOwnCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ClearCtl()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.ClearCtl.SetValue(3);
        Obs += 'ClearCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_OverOneLoad()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(true);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(4);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_OpenView()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenView();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThreeRows_AddFirst()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddFirst.Invoke();
        Obs += 'AddFirst=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThreeRows_MoveRec()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.MoveRec.Invoke();
        Obs += 'MoveRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThreeRows_AssignRec()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AssignRec.Invoke();
        Obs += 'AssignRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThreeRows_SaveRec()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.SaveRec.Invoke();
        Obs += 'SaveRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThreeRows_UpdTrue()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.UpdTrue.Invoke();
        Obs += 'UpdTrue=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThreeRows_DeleteRow()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.DeleteRow.Invoke();
        Obs += 'DeleteRow=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_ThreeRows_FilterRec()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.FilterRec.Invoke();
        Obs += 'FilterRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_RowStoredByTest()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.AddRow('B4', 3);
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_FirstThenAction()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_Previous()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Previous=' + Format(P.Previous(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_Last()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Last=' + Format(P.Last(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_New()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.New();
        Obs += 'new=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure RecNew_TypeOnLine()
    var
        P: TestPage "NLR RecNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.NoCtl.SetValue('B9');
        Obs += 'NoCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;
}

codeunit 78707 "NLR Both Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure Both_NoRowThenNoRow()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(6);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_NoRowThenOneRow()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_GoToKeyFirst()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'GoToKey=' + Format(P.GoToKey('B1'), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_FirstThenNext()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_FirstTwice()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_FirstOK()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.OK().Invoke();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_LineOK()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.OK().Invoke();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_Reopen()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take() + '|';
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_FirstReopen()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take() + '|';
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_FirstThenRowModified()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ModifyRow('B1');
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThreeRowsThen_ClearCtl_0()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.ClearCtl.SetValue(0);
        Obs += 'ClearCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_RangeCtl()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.RangeCtl.SetValue(3);
        Obs += 'RangeCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_KeyCtl()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.KeyCtl.SetValue(3);
        Obs += 'KeyCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_MoveCtl()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.MoveCtl.SetValue(3);
        Obs += 'MoveCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_AssignCtl()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AssignCtl.SetValue(3);
        Obs += 'AssignCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_StoreCtl()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.StoreCtl.SetValue(3);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ModOtherCtl()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.ModOtherCtl.SetValue(3);
        Obs += 'ModOtherCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_DelOtherCtl()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.DelOtherCtl.SetValue(3);
        Obs += 'DelOtherCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_StoreOwnCtl()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.StoreOwnCtl.SetValue(3);
        Obs += 'StoreOwnCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_SameCtl()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.SameCtl.SetValue(3);
        Obs += 'SameCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ClearCtl()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.ClearCtl.SetValue(3);
        Obs += 'ClearCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_SaveCtl()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.SaveCtl.SetValue(3);
        Obs += 'SaveCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_TrueCtl()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.TrueCtl.SetValue(3);
        Obs += 'TrueCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_SameBatch()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(0);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_OpenView()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenView();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_NoRow_AddFirst()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddFirst.Invoke();
        Obs += 'AddFirst=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_NoRow_MoveRec()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.MoveRec.Invoke();
        Obs += 'MoveRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_NoRow_AssignRec()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AssignRec.Invoke();
        Obs += 'AssignRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_NoRow_SaveRec()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.SaveRec.Invoke();
        Obs += 'SaveRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_NoRow_UpdTrue()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.UpdTrue.Invoke();
        Obs += 'UpdTrue=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_NoRow_DeleteRow()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.DeleteRow.Invoke();
        Obs += 'DeleteRow=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_NoRow_FilterRec()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.FilterRec.Invoke();
        Obs += 'FilterRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThreeRows_AddFirst()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddFirst.Invoke();
        Obs += 'AddFirst=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThreeRows_MoveRec()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.MoveRec.Invoke();
        Obs += 'MoveRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThreeRows_AssignRec()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AssignRec.Invoke();
        Obs += 'AssignRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThreeRows_SaveRec()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.SaveRec.Invoke();
        Obs += 'SaveRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThreeRows_UpdTrue()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.UpdTrue.Invoke();
        Obs += 'UpdTrue=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThreeRows_DeleteRow()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.DeleteRow.Invoke();
        Obs += 'DeleteRow=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_TwoActions()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddUpd.Invoke();
        Obs += 'AddUpd=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_RowStoredByTest()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.AddRow('B4', 3);
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_NextThenAction()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_FirstThenAction()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_Previous()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Previous=' + Format(P.Previous(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_Last()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Last=' + Format(P.Last(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_New()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.New();
        Obs += 'new=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThenNoRow_AfterNext()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThenNoRow_AfterAction()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThenNoRow_ClearedOnce()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.StoreCtl.SetValue(3);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(5);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThenNoRow_ClearedTwice()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(3);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(5);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThenOneRow_AfterNext()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThenOneRow_AfterAction()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThenOneRow_ClearedOnce()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.StoreCtl.SetValue(3);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(1);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThenOneRow_ClearedTwice()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(3);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(1);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThreeTimes()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThenOneRow_RowStored()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.AddRow('B4', 3);
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_FirstThenOneRow()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_FirstCancel()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Cancel().Invoke();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_LineCancel()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Cancel().Invoke();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThenOneRowPrevious()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Previous=' + Format(P.Previous(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThenOneRowLast()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Last=' + Format(P.Last(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThreeRowsThen_SameCtl_1()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.SameCtl.SetValue(1);
        Obs += 'SameCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThreeRowsThen_SameCtl_5()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.SameCtl.SetValue(5);
        Obs += 'SameCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThreeRowsThen_RangeCtl_1()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.RangeCtl.SetValue(1);
        Obs += 'RangeCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThreeRowsThen_TrueCtl_1()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.TrueCtl.SetValue(1);
        Obs += 'TrueCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThreeRowsThen_SaveCtl_1()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.SaveCtl.SetValue(1);
        Obs += 'SaveCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_OverOneLoad()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(true);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(4);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_ThreeRows_FilterRec()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.FilterRec.Invoke();
        Obs += 'FilterRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Both_TypeOnLine()
    var
        P: TestPage "NLR Both";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.NoCtl.SetValue('B9');
        Obs += 'NoCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;
}

codeunit 78708 "NLR Curr Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure Curr_NoRowThenNoRow()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(6);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_ThenNoRow_AfterNext()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_ThenNoRow_AfterAction()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_ThenNoRow_ClearedOnce()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.StoreCtl.SetValue(3);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(5);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_ThenNoRow_ClearedTwice()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(3);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(5);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_ThenOneRow_AfterNext()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_ThenOneRow_AfterAction()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_ThenOneRow_ClearedOnce()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.StoreCtl.SetValue(3);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(1);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_ThenOneRow_ClearedTwice()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(3);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(1);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_NoRowThenOneRow()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_ThreeTimes()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_Reopen()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take() + '|';
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_FirstReopen()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take() + '|';
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_ThenOneRow_RowStored()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.AddRow('B4', 3);
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_GoToKeyFirst()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'GoToKey=' + Format(P.GoToKey('B1'), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_FirstThenNext()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_FirstThenOneRow()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_FirstTwice()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_FirstOK()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.OK().Invoke();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_LineOK()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.OK().Invoke();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_FirstCancel()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Cancel().Invoke();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_LineCancel()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Cancel().Invoke();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_ThenOneRowPrevious()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Previous=' + Format(P.Previous(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_ThenOneRowLast()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Last=' + Format(P.Last(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Curr_FirstThenRowModified()
    var
        P: TestPage "NLR Curr";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ModifyRow('B1');
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;
}

codeunit 78709 "NLR Rec Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure Rec_NoRowThenNoRow()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(6);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_NoRow_None()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_NoRow_Nothing()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_NoRow_AddFirst()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddFirst.Invoke();
        Obs += 'AddFirst=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_NoRow_MoveRec()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.MoveRec.Invoke();
        Obs += 'MoveRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_NoRow_AssignRec()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AssignRec.Invoke();
        Obs += 'AssignRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_NoRow_SaveRec()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.SaveRec.Invoke();
        Obs += 'SaveRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_NoRow_UpdTrue()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.UpdTrue.Invoke();
        Obs += 'UpdTrue=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_NoRow_DeleteRow()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.DeleteRow.Invoke();
        Obs += 'DeleteRow=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_NoRow_FilterRec()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.FilterRec.Invoke();
        Obs += 'FilterRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_ThreeRows_None()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_ThreeRows_Nothing()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_ThreeRowsThen_1()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_ThreeRowsThen_5()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_TwoActions()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddUpd.Invoke();
        Obs += 'AddUpd=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_ThenNoRow_AfterAction()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_ThenOneRow_ClearedTwice()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(3);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Lib.ClearOther();
        P.StoreCtl.SetValue(1);
        Obs += 'StoreCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_ThreeRows_AddFirst()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddFirst.Invoke();
        Obs += 'AddFirst=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_ThreeRows_MoveRec()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.MoveRec.Invoke();
        Obs += 'MoveRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_ThreeRows_AssignRec()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AssignRec.Invoke();
        Obs += 'AssignRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_ThreeRows_SaveRec()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.SaveRec.Invoke();
        Obs += 'SaveRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_ThreeRows_UpdTrue()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.UpdTrue.Invoke();
        Obs += 'UpdTrue=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_ThreeRows_DeleteRow()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.DeleteRow.Invoke();
        Obs += 'DeleteRow=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Rec_ThreeRows_FilterRec()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.FilterRec.Invoke();
        Obs += 'FilterRec=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;
}

codeunit 78710 "NLR NoTrig Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure NoTrig_NoRow_None()
    var
        P: TestPage "NLR NoTrig";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure NoTrig_NoRow_Nothing()
    var
        P: TestPage "NLR NoTrig";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure NoTrig_ThreeRows_None()
    var
        P: TestPage "NLR NoTrig";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure NoTrig_ThreeRows_Nothing()
    var
        P: TestPage "NLR NoTrig";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;
}

codeunit 78711 "NLR CurrRec Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure CurrRec_NoRow_None()
    var
        P: TestPage "NLR CurrRec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure CurrRec_NoRow_Nothing()
    var
        P: TestPage "NLR CurrRec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure CurrRec_ThreeRows_None()
    var
        P: TestPage "NLR CurrRec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure CurrRec_ThreeRows_Nothing()
    var
        P: TestPage "NLR CurrRec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;
}

codeunit 78712 "NLR New Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure New_NoRow_None()
    var
        P: TestPage "NLR New";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure New_NoRow_Nothing()
    var
        P: TestPage "NLR New";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure New_ThreeRows_None()
    var
        P: TestPage "NLR New";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure New_ThreeRows_Nothing()
    var
        P: TestPage "NLR New";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;
}

codeunit 78713 "NLR CurrNew Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure CurrNew_NoRow_None()
    var
        P: TestPage "NLR CurrNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure CurrNew_NoRow_Nothing()
    var
        P: TestPage "NLR CurrNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure CurrNew_ThreeRows_None()
    var
        P: TestPage "NLR CurrNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure CurrNew_ThreeRows_Nothing()
    var
        P: TestPage "NLR CurrNew";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;
}

codeunit 78714 "NLR Sheet Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure Sheet_NoRow_None()
    var
        P: TestPage "NLR Sheet";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Sheet_NoRow_Nothing()
    var
        P: TestPage "NLR Sheet";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Sheet_ThreeRows_None()
    var
        P: TestPage "NLR Sheet";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Sheet_ThreeRows_Nothing()
    var
        P: TestPage "NLR Sheet";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;
}

codeunit 78715 "NLR NoDelay Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure NoDelay_NoRow_None()
    var
        P: TestPage "NLR NoDelay";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure NoDelay_NoRow_Nothing()
    var
        P: TestPage "NLR NoDelay";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure NoDelay_ThreeRows_None()
    var
        P: TestPage "NLR NoDelay";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure NoDelay_ThreeRows_Nothing()
    var
        P: TestPage "NLR NoDelay";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;
}

codeunit 78716 "NLR Split Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure Split_NoRow_None()
    var
        P: TestPage "NLR Split";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Split_NoRow_Nothing()
    var
        P: TestPage "NLR Split";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Split_ThreeRows_None()
    var
        P: TestPage "NLR Split";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Split_ThreeRows_Nothing()
    var
        P: TestPage "NLR Split";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;
}

codeunit 78717 "NLR Temp Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure Temp_NoRow_None()
    var
        P: TestPage "NLR Temp";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Temp_NoRow_Nothing()
    var
        P: TestPage "NLR Temp";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Temp_ThreeRows_None()
    var
        P: TestPage "NLR Temp";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure Temp_ThreeRows_Nothing()
    var
        P: TestPage "NLR Temp";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;
}

codeunit 78718 "NLR WithPart Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure WithPart_NoRow_None()
    var
        P: TestPage "NLR WithPart";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure WithPart_NoRow_Nothing()
    var
        P: TestPage "NLR WithPart";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure WithPart_ThreeRows_None()
    var
        P: TestPage "NLR WithPart";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure WithPart_ThreeRows_Nothing()
    var
        P: TestPage "NLR WithPart";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;
}

codeunit 78719 "NLR NextRec Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure NextRec_NoRow_None()
    var
        P: TestPage "NLR NextRec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure NextRec_NoRow_Nothing()
    var
        P: TestPage "NLR NextRec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure NextRec_ThreeRows_None()
    var
        P: TestPage "NLR NextRec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;

    [Test]
    procedure NextRec_ThreeRows_Nothing()
    var
        P: TestPage "NLR NextRec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, '');
    end;
}

codeunit 78720 "NLR Rec Cells"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NLR Lib";
        Log: Codeunit "NLR Log";

    [Test]
    procedure Rec_NoRow_AddUpd_Close()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddUpd.Invoke();
        Obs += 'AddUpd=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;|BatchCtl=/0:V;v;|AddUpd=/0:A:;a:;R:Z1;R:Z2;R:Z1;|close:');
    end;

    [Test]
    procedure Rec_NoRow_Nothing_First_Close()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(5);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;|BatchCtl=/0:V;v;|Nothing=/0:A:;a:;|First=false,=/0:|close:');
    end;

    [Test]
    procedure Rec_ThreeRows_Close()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;|BatchCtl=/0:V;v;R:B1;R:B2;R:B3;R:B1;|close:');
    end;

    [Test]
    procedure Rec_ThreeRows_Next_Close()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;|BatchCtl=/0:V;v;R:B1;R:B2;R:B3;R:B1;|Next=false,=/0:|close:');
    end;

    [Test]
    procedure Rec_ThreeRows_First_Close()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;|BatchCtl=/0:V;v;R:B1;R:B2;R:B3;R:B1;|First=true,=B1/3:|close:R:B1;');
    end;

    [Test]
    procedure Rec_ThreeRows_Next_First_Close()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'Next=' + Format(P.Next(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        Obs += 'First=' + Format(P.First(), 0, 9) + ',';
        Obs += '=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;|BatchCtl=/0:V;v;R:B1;R:B2;R:B3;R:B1;|Next=false,=/0:|First=true,=B1/3:|close:R:B1;');
    end;

    [Test]
    procedure Rec_ThreeRows_Nothing_Close()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Nothing.Invoke();
        Obs += 'Nothing=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;|BatchCtl=/0:V;v;R:B1;R:B2;R:B3;R:B1;|Nothing=/0:R:;A:;a:;R:B1;R:B1;R:B2;R:B3;R:B1;|close:');
    end;

    [Test]
    procedure Rec_ThreeRows_AddUpd_Close()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.AddUpd.Invoke();
        Obs += 'AddUpd=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;|BatchCtl=/0:V;v;R:B1;R:B2;R:B3;R:B1;|AddUpd=/0:R:;A:;a:;R:B1;R:B1;R:B2;R:B3;R:Z1;R:Z2;R:B1;|close:');
    end;

    [Test]
    procedure Rec_ThreeRowsThenOneRow_Close()
    var
        P: TestPage "NLR Rec";
        Obs: Text;
    begin
        Lib.Start(false);
        P.OpenEdit();
        Obs += 'open=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(3);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.BatchCtl.SetValue(1);
        Obs += 'BatchCtl=' + P.NoCtl.Value() + '/' + P.RowBatchCtl.Value() + ':' + Log.Take() + '|';
        P.Close();
        Obs += 'close:' + Log.Take();
        Lib.Check(Obs, 'open=/0:O;|BatchCtl=/0:V;v;R:B1;R:B2;R:B3;R:B1;|BatchCtl=/0:V;v;R:A1;|close:');
    end;
}
