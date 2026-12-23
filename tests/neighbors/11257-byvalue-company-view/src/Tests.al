codeunit 50110 "BVC Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Tools: Codeunit "BVC Tools";
        Callee: Codeunit "BVC Callee";
        Log: Codeunit "BVC Log";
        NF: Codeunit "BVC NF Callee";
        NFProbe: Codeunit "BVC NF Probe";

    local procedure Seed()
    var
        Company: Record Company;
        Row: Record "BVC Row";
        Line: Record "BVC Line";
        Shared: Record "BVC Shared";
        i: Integer;
    begin
        Log.Reset();
        if not Company.Get('BVC OTHER') then begin
            Company.Init();
            Company.Name := 'BVC OTHER';
            Company.Insert();
        end;
        SeedCompany(CompanyName(), 'S', 5, 1);
        SeedCompany('BVC OTHER', 'O', 6, 1000);
        Shared.DeleteAll();
        for i := 1 to 5 do begin
            Shared.Init();
            Shared.Id := i;
            Shared.Name := 'G' + Format(i);
            Shared.Amount := i;
            Shared.Insert();
        end;
        Commit();
    end;

    local procedure SeedCompany(Company: Text[30]; Letter: Text[1]; Rows: Integer; Factor: Integer)
    var
        Row: Record "BVC Row";
        Line: Record "BVC Line";
        i: Integer;
    begin
        Row.ChangeCompany(Company);
        Line.ChangeCompany(Company);
        Row.DeleteAll();
        Line.DeleteAll();
        for i := 1 to Rows do begin
            Row.Init();
            Row.Id := i;
            Row.Name := Letter + Format(i);
            if i in [2, 3, 5] then
                Row.Status := Row.Status::Posted
            else
                Row.Status := Row.Status::Open;
            Row.Amount := i * 10 * Factor;
            Row.Doc := 'D' + Format(i);
            Row.Insert();
            Line.Init();
            Line."Row Id" := i;
            Line."Line No." := 1;
            Line.Amount := i * Factor;
            Line.Insert();
            Line."Line No." := 2;
            Line.Amount := 100 * Factor;
            Line.Insert();
        end;
    end;

    local procedure SeedTemp(var Row: Record "BVC Row" temporary)
    var
        i: Integer;
    begin
        for i := 1 to 4 do begin
            Row.Init();
            Row.Id := i;
            Row.Name := 'T' + Format(i);
            Row.Insert();
        end;
    end;

    local procedure AfterAuto(var Row: Record "BVC Row"): Text
    var
        Text: Text;
    begin
        Text := Tools.Light(Row);
        if Row.Find('-') then
            Text += ' found=' + Row.Name + ' auto=' + Format(Row.Total);
        exit(Text);
    end;

    local procedure Kept(How: Text; var Row: Record "BVC Row"): Text
    var
        Keeper: Codeunit "BVC Keep";
    begin
        case How of
            'assign':
                begin
                    Keeper.Assign(Row);
                    exit(Keeper.ReadKept());
                end;
            'copy':
                begin
                    Keeper.CopyIt(Row);
                    exit(Keeper.ReadKept());
                end;
            'value':
                begin
                    Keeper.AsValue(Row);
                    exit(Keeper.ReadValue());
                end;
        end;
    end;

    local procedure Handed(Route: Text; var Row: Record "BVC Row"): Text
    begin
        case Route of
            'RepView':
                Callee.RepView(Row);
            'RepRun':
                Callee.RepRun(Row);
            'RepRunModal':
                Callee.RepRunModal(Row);
            'XmlExport':
                Callee.XmlExport(Row);
            'PageRun':
                Callee.PageRun(Row);
            'PageView':
                Callee.PageView(Row);
        end;
        exit(Log.Take());
    end;

    [ModalPageHandler]
    procedure ListHandler(var List: TestPage "BVC List")
    begin
        Log.Add('f={' + List.Filter.GetFilter(Id) + '} asc=' + Format(List.Filter.Ascending()) + ' rows=');
        if List.First() then
            repeat
                Log.Add(List.Name.Value());
            until not List.Next();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        // Expected: what Business Central reads (standalone app, the 27 series, minor 5, and 28.5).
        if Actual.TrimEnd() <> Expected then
            Error('%1', Actual);
    end;

    [Test]
    procedure S_NF_IsoReadUncommitted()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.ReadIsolation(IsolationLevel::ReadUncommitted);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=ReadUncommitted grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5');
    end;

    [Test]
    procedure S_NF_IsoReadCommitted()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=ReadCommitted grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5');
    end;

    [Test]
    procedure S_NF_IsoRepeatableRead()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.ReadIsolation(IsolationLevel::RepeatableRead);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=RepeatableRead grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5');
    end;

    [Test]
    procedure S_NF_IsoUpdLock()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=UpdLock grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5');
    end;

    [Test]
    procedure S_NF_Key()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetCurrentKey(Status, Name);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=Default grp=0 f={} key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes getasc Status=Yes Name=Yes rows=S1(0);S4(0);S2(0); n=5');
    end;

    [Test]
    procedure S_NF_KeyLevel()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetCurrentKey(Status, Name);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=UpdLock grp=0 f={} key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes getasc Status=Yes Name=Yes rows=S1(0);S4(0);S2(0); n=5');
    end;

    [Test]
    procedure S_NF_Desc()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetAscending(Id, false);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=Default grp=0 f={} key=Id asc=No doc loaded=Yes amount loaded=Yes getasc Id=No rows=S5(0);S4(0);S3(0); n=5');
    end;

    [Test]
    procedure S_NF_DescLevel()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetAscending(Id, false);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=UpdLock grp=0 f={} key=Id asc=No doc loaded=Yes amount loaded=Yes getasc Id=No rows=S5(0);S4(0);S3(0); n=5');
    end;

    [Test]
    procedure S_NF_KeyDesc()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetCurrentKey(Status, Name);
        Row.SetAscending(Status, false);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=Default grp=0 f={} key=Status,Name asc=No doc loaded=Yes amount loaded=Yes getasc Status=No Name=Yes rows=S2(0);S3(0);S5(0); n=5');
    end;

    [Test]
    procedure S_NF_KeyLevelDesc()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetCurrentKey(Status, Name);
        Row.SetAscending(Status, false);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=UpdLock grp=0 f={} key=Status,Name asc=No doc loaded=Yes amount loaded=Yes getasc Status=No Name=Yes rows=S2(0);S3(0);S5(0); n=5');
    end;

    [Test]
    procedure S_NF_Asc()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.Ascending(false);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=Default grp=0 f={} key=Id asc=No doc loaded=Yes amount loaded=Yes getasc Id=No rows=S5(0);S4(0);S3(0); n=5');
    end;

    [Test]
    procedure S_NF_AscLevel()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.Ascending(false);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=UpdLock grp=0 f={} key=Id asc=No doc loaded=Yes amount loaded=Yes getasc Id=No rows=S5(0);S4(0);S3(0); n=5');
    end;

    [Test]
    procedure S_NF_KeyAsc()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetCurrentKey(Status, Name);
        Row.Ascending(false);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=Default grp=0 f={} key=Status,Name asc=No doc loaded=Yes amount loaded=Yes getasc Status=No Name=No rows=S5(0);S3(0);S2(0); n=5');
    end;

    [Test]
    procedure S_NF_AutoCalc()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetAutoCalcFields(Total);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(101);S2(102);S3(103); n=5');
    end;

    [Test]
    procedure S_NF_LoadNoRead()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.SetLoadFields(Name);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=No amount loaded=No getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=No amount loaded=No getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=No amount loaded=No getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5');
    end;

    [Test]
    procedure S_NF_LoadRead()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.SetLoadFields(Name);
        Row.Get(1);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=No amount loaded=No getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=No amount loaded=No getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=No amount loaded=No getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5');
    end;

    [Test]
    procedure S_NF_Group2()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.FilterGroup(2);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=Default grp=2 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5');
    end;

    [Test]
    procedure S_NF_Group10()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.FilterGroup(10);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=Default grp=10 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5');
    end;

    [Test]
    procedure S_NF_Marks()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.Get(1);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Row.SetAscending(Id, false);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=S iso=UpdLock grp=0 f={Marked: Yes} key=Id asc=No doc loaded=Yes amount loaded=Yes getasc Id=No rows=S3(0);S2(0); n=2');
    end;

    [Test]
    procedure O_NF_IsoReadUncommitted()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.ReadIsolation(IsolationLevel::ReadUncommitted);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=ReadUncommitted grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=O1(0);O2(0);O3(0); n=6');
    end;

    [Test]
    procedure O_NF_IsoReadCommitted()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.ReadIsolation(IsolationLevel::ReadCommitted);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=ReadCommitted grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=O1(0);O2(0);O3(0); n=6');
    end;

    [Test]
    procedure O_NF_IsoRepeatableRead()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.ReadIsolation(IsolationLevel::RepeatableRead);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=RepeatableRead grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=O1(0);O2(0);O3(0); n=6');
    end;

    [Test]
    procedure O_NF_IsoUpdLock()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=UpdLock grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=O1(0);O2(0);O3(0); n=6');
    end;

    [Test]
    procedure O_NF_Key()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetCurrentKey(Status, Name);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=Default grp=0 f={} key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes getasc Status=Yes Name=Yes rows=O1(0);O4(0);O6(0); n=6');
    end;

    [Test]
    procedure O_NF_KeyLevel()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetCurrentKey(Status, Name);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=UpdLock grp=0 f={} key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes getasc Status=Yes Name=Yes rows=O1(0);O4(0);O6(0); n=6');
    end;

    [Test]
    procedure O_NF_Desc()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetAscending(Id, false);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=Default grp=0 f={} key=Id asc=No doc loaded=Yes amount loaded=Yes getasc Id=No rows=O6(0);O5(0);O4(0); n=6');
    end;

    [Test]
    procedure O_NF_DescLevel()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetAscending(Id, false);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=UpdLock grp=0 f={} key=Id asc=No doc loaded=Yes amount loaded=Yes getasc Id=No rows=O6(0);O5(0);O4(0); n=6');
    end;

    [Test]
    procedure O_NF_KeyDesc()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetCurrentKey(Status, Name);
        Row.SetAscending(Status, false);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=Default grp=0 f={} key=Status,Name asc=No doc loaded=Yes amount loaded=Yes getasc Status=No Name=Yes rows=O2(0);O3(0);O5(0); n=6');
    end;

    [Test]
    procedure O_NF_KeyLevelDesc()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetCurrentKey(Status, Name);
        Row.SetAscending(Status, false);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=UpdLock grp=0 f={} key=Status,Name asc=No doc loaded=Yes amount loaded=Yes getasc Status=No Name=Yes rows=O2(0);O3(0);O5(0); n=6');
    end;

    [Test]
    procedure O_NF_Asc()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.Ascending(false);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=Default grp=0 f={} key=Id asc=No doc loaded=Yes amount loaded=Yes getasc Id=No rows=O6(0);O5(0);O4(0); n=6');
    end;

    [Test]
    procedure O_NF_AscLevel()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.Ascending(false);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=UpdLock grp=0 f={} key=Id asc=No doc loaded=Yes amount loaded=Yes getasc Id=No rows=O6(0);O5(0);O4(0); n=6');
    end;

    [Test]
    procedure O_NF_KeyAsc()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetCurrentKey(Status, Name);
        Row.Ascending(false);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=Default grp=0 f={} key=Status,Name asc=No doc loaded=Yes amount loaded=Yes getasc Status=No Name=No rows=O5(0);O3(0);O2(0); n=6');
    end;

    [Test]
    procedure O_NF_AutoCalc()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetAutoCalcFields(Total);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=O1(101000);O2(102000);O3(103000); n=6');
    end;

    [Test]
    procedure O_NF_LoadNoRead()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetLoadFields(Name);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=No amount loaded=No getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=No amount loaded=No getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=Default grp=0 f={} key=Id asc=Yes doc loaded=No amount loaded=No getasc Id=Yes rows=O1(0);O2(0);O3(0); n=6');
    end;

    [Test]
    procedure O_NF_LoadRead()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetLoadFields(Name);
        Row.Get(1);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=Default grp=0 f={} key=Id asc=Yes doc loaded=No amount loaded=No getasc Id=Yes rows=O1(0);O2(0);O3(0); n=6');
    end;

    [Test]
    procedure O_NF_Group2()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.FilterGroup(2);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=Default grp=2 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=O1(0);O2(0);O3(0); n=6');
    end;

    [Test]
    procedure O_NF_Group10()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.FilterGroup(10);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=Default grp=10 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=O1(0);O2(0);O3(0); n=6');
    end;

    [Test]
    procedure O_NF_Marks()
    var
        Row: Record "BVC Row";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(3);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Row.SetAscending(Id, false);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Text := 'c2c ' + NF.Read(Row);
        Text += ' | own ' + OwnRead(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'c2c co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | own co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=UpdLock grp=0 f={Marked: Yes} key=Id asc=No doc loaded=Yes amount loaded=Yes getasc Id=No rows=O3(0);O2(0); n=2');
    end;

    [Test]
    procedure O_PR_IsoUpdLock()
    var
        Row: Record "BVC Row";
        Pag: Page "BVC NF List";
        Rep: Report "BVC NF Rep";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Text := 'page ' + Pag.Read(Row);
        Text += ' | report ' + Rep.Read(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'page co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | report co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=UpdLock grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=O1(0);O2(0);O3(0); n=6');
    end;

    [Test]
    procedure O_PR_Key()
    var
        Row: Record "BVC Row";
        Pag: Page "BVC NF List";
        Rep: Report "BVC NF Rep";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetCurrentKey(Status, Name);
        Text := 'page ' + Pag.Read(Row);
        Text += ' | report ' + Rep.Read(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'page co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | report co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=Default grp=0 f={} key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes getasc Status=Yes Name=Yes rows=O1(0);O4(0);O6(0); n=6');
    end;

    [Test]
    procedure O_PR_KeyLevel()
    var
        Row: Record "BVC Row";
        Pag: Page "BVC NF List";
        Rep: Report "BVC NF Rep";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetCurrentKey(Status, Name);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Text := 'page ' + Pag.Read(Row);
        Text += ' | report ' + Rep.Read(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'page co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | report co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=UpdLock grp=0 f={} key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes getasc Status=Yes Name=Yes rows=O1(0);O4(0);O6(0); n=6');
    end;

    [Test]
    procedure O_PR_Desc()
    var
        Row: Record "BVC Row";
        Pag: Page "BVC NF List";
        Rep: Report "BVC NF Rep";
        Text: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetAscending(Id, false);
        Text := 'page ' + Pag.Read(Row);
        Text += ' | report ' + Rep.Read(Row);
        Text += ' | after ' + NFProbe.Show(Row);
        Check(Text, 'page co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | report co=S iso=Default grp=0 f={} key=Id asc=Yes doc loaded=Yes amount loaded=Yes getasc Id=Yes rows=S1(0);S2(0);S3(0); n=5 | after co=O iso=Default grp=0 f={} key=Id asc=No doc loaded=Yes amount loaded=Yes getasc Id=No rows=O6(0);O5(0);O4(0); n=6');
    end;

    [Test]
    procedure O_Group2()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetRange(Status, Row.Status::Posted);
        Row.FilterGroup(2);
        Row.SetRange(Id, 2, 4);
        Row.FilterGroup(0);
        Before := Tools.State(Row) + Tools.Groups(Row);
        Copy := Callee.ReadGroups(Row);
        After := Tools.State(Row) + Tools.Groups(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=2 g0={Status: Posted} g1={} g2={Id: 2..4} g10={} | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 g0={} g1={} g2={} g10={} | after co=O iso=Default f={Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=2 g0={Status: Posted} g1={} g2={Id: 2..4} g10={}');
    end;

    [Test]
    procedure O_Group10()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetRange(Status, Row.Status::Posted);
        Row.FilterGroup(10);
        Row.SetRange(Id, 2, 4);
        Row.FilterGroup(0);
        Before := Tools.State(Row) + Tools.Groups(Row);
        Copy := Callee.ReadGroups(Row);
        After := Tools.State(Row) + Tools.Groups(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=2 g0={Status: Posted} g1={} g2={} g10={Id: 2..4} | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 g0={} g1={} g2={} g10={} | after co=O iso=Default f={Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=2 g0={Status: Posted} g1={} g2={} g10={Id: 2..4}');
    end;

    [Test]
    procedure O_StandingG2()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetRange(Status, Row.Status::Posted);
        Row.FilterGroup(2);
        Row.SetRange(Id, 2, 4);
        Before := Tools.State(Row) + Tools.Groups(Row);
        Copy := Callee.ReadGroups(Row);
        After := Tools.State(Row) + Tools.Groups(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Id: 2..4} grp=2 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=2 g0={Status: Posted} g1={} g2={Id: 2..4} g10={} | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 g0={} g1={} g2={} g10={} | after co=O iso=Default f={Id: 2..4} grp=2 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=2 g0={Status: Posted} g1={} g2={Id: 2..4} g10={}');
    end;

    [Test]
    procedure O_StandingG10()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetRange(Status, Row.Status::Posted);
        Row.FilterGroup(10);
        Row.SetRange(Id, 2, 4);
        Before := Tools.State(Row) + Tools.Groups(Row);
        Copy := Callee.ReadGroups(Row);
        After := Tools.State(Row) + Tools.Groups(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Id: 2..4} grp=10 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=2 g0={Status: Posted} g1={} g2={} g10={Id: 2..4} | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 g0={} g1={} g2={} g10={} | after co=O iso=Default f={Id: 2..4} grp=10 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=2 g0={Status: Posted} g1={} g2={} g10={Id: 2..4}');
    end;

    [Test]
    procedure O_AutoCalc()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetAutoCalcFields(Total);
        Before := Tools.State(Row);
        Copy := Callee.ReadAuto(Row);
        After := AfterAuto(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=6 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes found=S1 auto=0 total now=101 n=5 | after co=O iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes found=O1 auto=101000');
    end;

    [Test]
    procedure O_AutoCalc_Filtered()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetAutoCalcFields(Total);
        Row.SetRange(Id, 2, 4);
        Before := Tools.State(Row);
        Copy := Callee.ReadAuto(Row);
        After := AfterAuto(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Id: 2..4} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes found=S1 auto=0 total now=101 n=5 | after co=O iso=Default f={Id: 2..4} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes found=O2 auto=102000');
    end;

    [Test]
    procedure O_UpdLock()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Before := Tools.State(Row);
        Copy := Callee.Read(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=UpdLock f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 | after co=O iso=UpdLock f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3');
    end;

    [Test]
    procedure O_ReadUncommitted()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.ReadIsolation(IsolationLevel::ReadUncommitted);
        Before := Tools.State(Row);
        Copy := Callee.Read(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=ReadUncommitted f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 | after co=O iso=ReadUncommitted f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3');
    end;

    [Test]
    procedure O_LoadNoRead()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetLoadFields(Name);
        Before := Tools.Light(Row);
        Copy := Callee.ReadThenGet(Row);
        After := Tools.Light(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={} grp=0 key=Id asc=Yes doc loaded=No amount loaded=No | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=No amount loaded=No got co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes name=S2 amount=20 doc=D2 | after co=O iso=Default f={} grp=0 key=Id asc=Yes doc loaded=No amount loaded=No');
    end;

    [Test]
    procedure O_LoadRead()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetLoadFields(Name);
        Row.Get(1);
        Before := Tools.Light(Row);
        Copy := Callee.ReadThenGet(Row);
        After := Tools.Light(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={} grp=0 key=Id asc=Yes doc loaded=No amount loaded=No | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes got co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes name=S2 amount=20 doc=D2 | after co=O iso=Default f={} grp=0 key=Id asc=Yes doc loaded=No amount loaded=No');
    end;

    [Test]
    procedure O_SecondaryKey()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetCurrentKey(Status, Name);
        Before := Tools.State(Row);
        Copy := Callee.Read(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=6 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 | after co=O iso=Default f={} grp=0 key=Status,Name asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=6');
    end;

    [Test]
    procedure O_SecondaryKey_Filtered()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetCurrentKey(Status, Name);
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Status, false);
        Before := Tools.State(Row);
        Copy := Callee.Read(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Id: 2..4} grp=0 key=Status,Name asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 | after co=O iso=Default f={Id: 2..4} grp=0 key=Status,Name asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3');
    end;

    [Test]
    procedure O_PermissionFilter()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetRange(Id, 2, 4);
        Row.SetPermissionFilter();
        Before := Tools.State(Row) + Tools.Groups(Row);
        Copy := Callee.ReadGroups(Row);
        After := Tools.State(Row) + Tools.Groups(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Id: 2..4} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3 g0={Id: 2..4} g1={} g2={} g10={} | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 g0={} g1={} g2={} g10={} | after co=O iso=Default f={Id: 2..4} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3 g0={Id: 2..4} g1={} g2={} g10={}');
    end;

    [Test]
    procedure O_Keep_Assign()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Before := Tools.State(Row);
        Copy := Kept('assign', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 | after co=O iso=Default f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3');
    end;

    [Test]
    procedure O_Keep_Copy()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Before := Tools.State(Row);
        Copy := Kept('copy', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 | after co=O iso=Default f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3');
    end;

    [Test]
    procedure O_Keep_Variant()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Before := Tools.State(Row);
        Copy := Kept('value', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3 | copy co=S iso=Default f={} grp=0 key=Id name=O1 n=5 | after co=O iso=Default f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3');
    end;

    [Test]
    procedure O_Chain()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Before := Tools.State(Row);
        Copy := Callee.Chain(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=UpdLock f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3 | copy first co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 second co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 | after co=O iso=UpdLock f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=3');
    end;

    [Test]
    procedure O_Chain_Unread()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Callee.ChainOnly(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2 | copy second co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=4 total now=104 n=5 | after co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2');
    end;

    [Test]
    procedure O_Chain_LoadRead()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetLoadFields(Name);
        Row.Get(1);
        Before := Tools.Light(Row);
        Copy := Callee.Chain(Row);
        After := Tools.Light(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={} grp=0 key=Id asc=Yes doc loaded=No amount loaded=No | copy first co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 second co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 | after co=O iso=Default f={} grp=0 key=Id asc=Yes doc loaded=No amount loaded=No');
    end;

    [Test]
    procedure O_Stored_Marks()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Callee.ReadStored(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=4 total now=104 n=5 markedOnly=No rows=S1;S2;S3;S4;S5; | after co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2');
    end;

    [Test]
    procedure O_Report_SetTableView()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Handed('RepView', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2 | copy pre co=S f={} rows= S1 S2 S3 S4 S5  | after co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2');
    end;

    [Test]
    procedure O_Report_Run()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Handed('RepRun', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2 | copy pre co=S f={} rows= S1 S2 S3 S4 S5  | after co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2');
    end;

    [Test]
    procedure O_Report_RunModal()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Handed('RepRunModal', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2 | copy pre co=S f={} rows= S1 S2 S3 S4 S5  | after co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2');
    end;

    [Test]
    procedure O_XmlPort_Export()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Handed('XmlExport', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2 | copy pre co=S f={} rows= S1 S2 S3 S4 S5  | after co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2');
    end;

    [Test]
    procedure O_FilterPageBuilder()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Callee.FilterPage(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2 | copy view=VERSION(1) SORTING(Field1) | after co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2');
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure O_Page_RunModal()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Handed('PageRun', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2 | copy f={} asc=Yes rows= S1 S2 S3 S4 S5   | after co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2');
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure O_Page_SetTableView()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Handed('PageView', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2 | copy f={} asc=Yes rows= S1 S2 S3 S4 S5   | after co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2');
    end;

    [Test]
    procedure O_GetUrl_NoCompany()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Callee.UrlNoCompany(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2 | copy page=50100  | after co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2');
    end;

    [Test]
    procedure O_GetUrl_Company()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Callee.UrlCompany(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2 | copy company=S page=50100  | after co=O iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104000 n=2');
    end;

    [Test]
    procedure O_Shared_View()
    var
        Row: Record "BVC Shared";
        Row2: Record "BVC Shared";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Row2.Copy(Row);
        Before := Tools.SharedState(Row2);
        Copy := Callee.ReadShared(Row);
        After := 'co=' + Tools.Co(Row.CurrentCompany()) + ' f={' + Row.GetFilters() + '} markedOnly=' + Format(Row.MarkedOnly()) + ' iso=' + Format(Row.ReadIsolation());
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Marked: Yes, Id: 2..4} asc=No markedOnly=Yes amount loaded=Yes id=4 n=2 rows=G4;G2; | copy co=S iso=Default f={} asc=Yes markedOnly=No amount loaded=Yes id=4 n=5 rows=G1;G2;G3;G4;G5; | after co=O f={Marked: Yes, Id: 2..4} markedOnly=Yes iso=Default');
    end;

    [Test]
    procedure O_Shared_UpdLock()
    var
        Row: Record "BVC Shared";
        Row2: Record "BVC Shared";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetRange(Id, 2, 4);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Row2.Copy(Row);
        Before := Tools.SharedState(Row2);
        Copy := Callee.ReadShared(Row);
        After := 'co=' + Tools.Co(Row.CurrentCompany()) + ' f={' + Row.GetFilters() + '} markedOnly=' + Format(Row.MarkedOnly()) + ' iso=' + Format(Row.ReadIsolation());
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=UpdLock f={Id: 2..4} asc=Yes markedOnly=No amount loaded=Yes id=1 n=3 rows=G2;G3;G4; | copy co=S iso=Default f={} asc=Yes markedOnly=No amount loaded=Yes id=1 n=5 rows=G1;G2;G3;G4;G5; | after co=O f={Id: 2..4} markedOnly=No iso=UpdLock');
    end;

    [Test]
    procedure O_Shared_LoadRead()
    var
        Row: Record "BVC Shared";
        Row2: Record "BVC Shared";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.SetLoadFields(Name);
        Row.Get(1);
        Row2.Copy(Row);
        Before := Tools.SharedState(Row2);
        Copy := Callee.ReadShared(Row);
        After := 'co=' + Tools.Co(Row.CurrentCompany()) + ' f={' + Row.GetFilters() + '} markedOnly=' + Format(Row.MarkedOnly()) + ' iso=' + Format(Row.ReadIsolation());
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={} asc=Yes markedOnly=No amount loaded=No id=1 n=5 rows=G1;G2;G3;G4;G5; | copy co=S iso=Default f={} asc=Yes markedOnly=No amount loaded=No id=1 n=5 rows=G1;G2;G3;G4;G5; | after co=O f={} markedOnly=No iso=Default');
    end;

    [Test]
    procedure S_Group10()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetRange(Status, Row.Status::Posted);
        Row.FilterGroup(10);
        Row.SetRange(Id, 2, 4);
        Row.FilterGroup(0);
        Before := Tools.State(Row) + Tools.Groups(Row);
        Copy := Callee.ReadGroups(Row);
        After := Tools.State(Row) + Tools.Groups(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=2 g0={Status: Posted} g1={} g2={} g10={Id: 2..4} | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 g0={} g1={} g2={} g10={} | after co=S iso=Default f={Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=2 g0={Status: Posted} g1={} g2={} g10={Id: 2..4}');
    end;

    [Test]
    procedure S_StandingG10()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetRange(Status, Row.Status::Posted);
        Row.FilterGroup(10);
        Row.SetRange(Id, 2, 4);
        Before := Tools.State(Row) + Tools.Groups(Row);
        Copy := Callee.ReadGroups(Row);
        After := Tools.State(Row) + Tools.Groups(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Id: 2..4} grp=10 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=2 g0={Status: Posted} g1={} g2={} g10={Id: 2..4} | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 g0={} g1={} g2={} g10={} | after co=S iso=Default f={Id: 2..4} grp=10 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=2 g0={Status: Posted} g1={} g2={} g10={Id: 2..4}');
    end;

    [Test]
    procedure S_AutoCalc()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetAutoCalcFields(Total);
        Before := Tools.State(Row);
        Copy := Callee.ReadAuto(Row);
        After := AfterAuto(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes found=S1 auto=0 total now=101 n=5 | after co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes found=S1 auto=101');
    end;

    [Test]
    procedure S_AutoCalc_Filtered()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetAutoCalcFields(Total);
        Row.SetRange(Id, 2, 4);
        Before := Tools.State(Row);
        Copy := Callee.ReadAuto(Row);
        After := AfterAuto(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Id: 2..4} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=3 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes found=S1 auto=0 total now=101 n=5 | after co=S iso=Default f={Id: 2..4} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes found=S2 auto=102');
    end;

    [Test]
    procedure S_UpdLock()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Before := Tools.State(Row);
        Copy := Callee.Read(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=UpdLock f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101 n=3 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 | after co=S iso=UpdLock f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101 n=3');
    end;

    [Test]
    procedure S_ReadUncommitted()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.ReadIsolation(IsolationLevel::ReadUncommitted);
        Before := Tools.State(Row);
        Copy := Callee.Read(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=ReadUncommitted f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101 n=3 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 | after co=S iso=ReadUncommitted f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101 n=3');
    end;

    [Test]
    procedure S_LoadRead()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.SetLoadFields(Name);
        Row.Get(1);
        Before := Tools.Light(Row);
        Copy := Callee.ReadThenGet(Row);
        After := Tools.Light(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=No amount loaded=No | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=No amount loaded=No got co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes name=S2 amount=20 doc=D2 | after co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=No amount loaded=No');
    end;

    [Test]
    procedure S_SecondaryKey_Filtered()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetCurrentKey(Status, Name);
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Status, false);
        Before := Tools.State(Row);
        Copy := Callee.Read(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Id: 2..4} grp=0 key=Status,Name asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101 n=3 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 | after co=S iso=Default f={Id: 2..4} grp=0 key=Status,Name asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101 n=3');
    end;

    [Test]
    procedure S_Keep_Copy()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Before := Tools.State(Row);
        Copy := Kept('copy', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101 n=3 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 | after co=S iso=Default f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101 n=3');
    end;

    [Test]
    procedure S_Keep_Variant()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Before := Tools.State(Row);
        Copy := Kept('value', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101 n=3 | copy co=S iso=Default f={} grp=0 key=Id name=S1 n=5 | after co=S iso=Default f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101 n=3');
    end;

    [Test]
    procedure S_Chain()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Before := Tools.State(Row);
        Copy := Callee.Chain(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=UpdLock f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101 n=3 | copy first co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 second co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=5 | after co=S iso=UpdLock f={Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=1 total now=101 n=3');
    end;

    [Test]
    procedure S_Chain_Unread()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Callee.ChainOnly(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2 | copy second co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=4 total now=104 n=5 | after co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2');
    end;

    [Test]
    procedure S_Chain_LoadRead()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.SetLoadFields(Name);
        Row.Get(1);
        Before := Tools.Light(Row);
        Copy := Callee.Chain(Row);
        After := Tools.Light(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=No amount loaded=No | copy first co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=No amount loaded=No id=1 total now=101 n=5 second co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=No amount loaded=No id=1 total now=101 n=5 | after co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=No amount loaded=No');
    end;

    [Test]
    procedure S_Stored_Marks()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Callee.ReadStored(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=4 total now=104 n=5 markedOnly=No rows=S1;S2;S3;S4;S5; | after co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2');
    end;

    [Test]
    procedure S_Report_SetTableView()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Handed('RepView', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2 | copy pre co=S f={} rows= S1 S2 S3 S4 S5  | after co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2');
    end;

    [Test]
    procedure S_Report_Run()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Handed('RepRun', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2 | copy pre co=S f={} rows= S1 S2 S3 S4 S5  | after co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2');
    end;

    [Test]
    procedure S_Report_RunModal()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Handed('RepRunModal', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2 | copy pre co=S f={} rows= S1 S2 S3 S4 S5  | after co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2');
    end;

    [Test]
    procedure S_XmlPort_Export()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Handed('XmlExport', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2 | copy pre co=S f={} rows= S1 S2 S3 S4 S5  | after co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2');
    end;

    [Test]
    procedure S_FilterPageBuilder()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Callee.FilterPage(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2 | copy view=VERSION(1) SORTING(Field1) | after co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2');
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure S_Page_RunModal()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Handed('PageRun', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2 | copy f={} asc=Yes rows= S1 S2 S3 S4 S5   | after co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2');
    end;

    [Test]
    [HandlerFunctions('ListHandler')]
    procedure S_Page_SetTableView()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Handed('PageView', Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2 | copy f={} asc=Yes rows= S1 S2 S3 S4 S5   | after co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2');
    end;

    [Test]
    procedure S_GetUrl_NoCompany()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Callee.UrlNoCompany(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2 | copy page=50100  | after co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2');
    end;

    [Test]
    procedure S_GetUrl_Company()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Before := Tools.State(Row);
        Copy := Callee.UrlCompany(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2 | copy company=S page=50100  | after co=S iso=Default f={Marked: Yes, Id: 2..4} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=4 total now=104 n=2');
    end;

    [Test]
    procedure S_Temp_ToStored()
    var
        Row: Record "BVC Row" temporary;
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        SeedTemp(Row);
        Row.SetRange(Id, 2, 3);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Row.ReadIsolation(IsolationLevel::UpdLock);
        Before := Tools.State(Row);
        Copy := Callee.ReadStored(Row);
        After := Tools.State(Row);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=UpdLock f={Marked: Yes, Id: 2..3} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=2 total now=102 n=1 | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=2 total now=102 n=5 markedOnly=No rows=S1;S2;S3;S4;S5; | after co=S iso=UpdLock f={Marked: Yes, Id: 2..3} grp=0 key=Id asc=No doc loaded=Yes amount loaded=Yes id=2 total now=102 n=1');
    end;

    [Test]
    procedure S_Shared_View()
    var
        Row: Record "BVC Shared";
        Row2: Record "BVC Shared";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.SetRange(Id, 2, 4);
        Row.SetAscending(Id, false);
        Row.Get(2);
        Row.Mark(true);
        Row.Get(4);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Row2.Copy(Row);
        Before := Tools.SharedState(Row2);
        Copy := Callee.ReadShared(Row);
        After := 'co=' + Tools.Co(Row.CurrentCompany()) + ' f={' + Row.GetFilters() + '} markedOnly=' + Format(Row.MarkedOnly()) + ' iso=' + Format(Row.ReadIsolation());
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Marked: Yes, Id: 2..4} asc=No markedOnly=Yes amount loaded=Yes id=4 n=2 rows=G4;G2; | copy co=S iso=Default f={} asc=Yes markedOnly=No amount loaded=Yes id=4 n=5 rows=G1;G2;G3;G4;G5; | after co=S f={Marked: Yes, Id: 2..4} markedOnly=Yes iso=Default');
    end;

    [Test]
    procedure S_Shared_LoadRead()
    var
        Row: Record "BVC Shared";
        Row2: Record "BVC Shared";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.SetLoadFields(Name);
        Row.Get(1);
        Row2.Copy(Row);
        Before := Tools.SharedState(Row2);
        Copy := Callee.ReadShared(Row);
        After := 'co=' + Tools.Co(Row.CurrentCompany()) + ' f={' + Row.GetFilters() + '} markedOnly=' + Format(Row.MarkedOnly()) + ' iso=' + Format(Row.ReadIsolation());
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={} asc=Yes markedOnly=No amount loaded=No id=1 n=5 rows=G1;G2;G3;G4;G5; | copy co=S iso=Default f={} asc=Yes markedOnly=No amount loaded=No id=1 n=5 rows=G1;G2;G3;G4;G5; | after co=S f={} markedOnly=No iso=Default');
    end;

    [Test]
    procedure O_Group1()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.ChangeCompany('BVC OTHER');
        Row.Get(1);
        Row.SetRange(Status, Row.Status::Posted);
        Row.FilterGroup(1);
        Row.SetRange(Id, 2, 4);
        Row.FilterGroup(0);
        Before := Tools.State(Row) + Tools.Groups(Row);
        Copy := Callee.ReadGroups(Row);
        After := Tools.State(Row) + Tools.Groups(Row);
        Row.FilterGroup(1);
        Row.SetRange(Id);
        Row.FilterGroup(0);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=O iso=Default f={Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=2 g0={Status: Posted} g1={Id: 2..4} g2={} g10={} | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=3 g0={} g1={Id: 2..4} g2={} g10={} | after co=O iso=Default f={Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101000 n=2 g0={Status: Posted} g1={Id: 2..4} g2={} g10={}');
    end;

    [Test]
    procedure S_Group1()
    var
        Row: Record "BVC Row";
        Before: Text;
        Copy: Text;
        After: Text;
    begin
        Seed();
        Row.Get(1);
        Row.SetRange(Status, Row.Status::Posted);
        Row.FilterGroup(1);
        Row.SetRange(Id, 2, 4);
        Row.FilterGroup(0);
        Before := Tools.State(Row) + Tools.Groups(Row);
        Copy := Callee.ReadGroups(Row);
        After := Tools.State(Row) + Tools.Groups(Row);
        Row.FilterGroup(1);
        Row.SetRange(Id);
        Row.FilterGroup(0);
        Check(StrSubstNo('before %1 | copy %2 | after %3', Before, Copy, After), 'before co=S iso=Default f={Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=2 g0={Status: Posted} g1={Id: 2..4} g2={} g10={} | copy co=S iso=Default f={} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=3 g0={} g1={Id: 2..4} g2={} g10={} | after co=S iso=Default f={Status: Posted} grp=0 key=Id asc=Yes doc loaded=Yes amount loaded=Yes id=1 total now=101 n=2 g0={Status: Posted} g1={Id: 2..4} g2={} g10={}');
    end;


    local procedure OwnRead(Row: Record "BVC Row"): Text
    begin
        exit(NFProbe.Show(Row));
    end;
}
