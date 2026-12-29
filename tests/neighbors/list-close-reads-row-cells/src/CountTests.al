codeunit 78446 "CRD Count Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "CRD Row";
        Host: Record "CRD Host";
        Observer: Codeunit "Probe Observer"; // global: a `_More` test reads the rest of a cut observation from it
        Log: Codeunit "CRD Log";
        i: Integer;

    [Test]
    procedure Rows2_Next()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(2);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=G001 G002 G001; next=Yes; calls=; at=002; close=G002 Q002 X002');
    end;

    [Test]
    procedure Rows2_Last()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(2);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('last', Format(P.Last()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=G001 G002 G001; last=Yes; calls=; at=002; close=G002 Q002 X002');
    end;

    [Test]
    procedure Rows2_LastPrevious()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(2);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('last', Format(P.Last()));
        Observer.Observe('previous', Format(P.Previous()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=G001 G002 G001; last=Yes; previous=Yes; calls=; at=001; close=Q001 X001');
    end;

    [Test]
    procedure Rows3_Next()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(3);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=G001 G002 G003 G001; next=Yes; calls=; at=002; close=G002 Q002 X002');
    end;

    [Test]
    procedure Rows3_Last()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(3);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('last', Format(P.Last()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=G001 G002 G003 G001; last=Yes; calls=; at=003; close=G003 Q003 X003');
    end;

    [Test]
    procedure Rows3_LastPrevious()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(3);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('last', Format(P.Last()));
        Observer.Observe('previous', Format(P.Previous()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=G001 G002 G003 G001; last=Yes; previous=Yes; calls=; at=002; close=G002 Q002 X002');
    end;

    [Test]
    procedure Rows41_Next()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(41);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=21: G001 G002 G003 G019 G020 G001; next=Yes; calls=; at=002; close=G002 Q002 X002');
    end;

    [Test]
    procedure Rows61_Next()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(61);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=21: G001 G002 G003 G019 G020 G001; next=Yes; calls=; at=002; close=G002 Q002 X002');
    end;

    [Test]
    procedure Rows100_Next()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(100);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=21: G001 G002 G003 G019 G020 G001; next=Yes; calls=; at=002; close=G002 Q002 X002');
    end;

    [Test]
    procedure Rows100_Next30()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(100);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        for i := 1 to 30 do
            P.Next();
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=21: G001 G002 G003 G019 G020 G001; calls=22: G019 G020 G021 G038 G039 G040; at=031; close=G031 Q031 X031');
    end;

    [Test]
    procedure Rows41_Last()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(41);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('last', Format(P.Last()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=21: G001 G002 G003 G019 G020 G001; last=Yes; calls=22: G020 G021 G022 G039 G040 G041; at=041; close=Q041 X041');
    end;

    [Test]
    procedure Rows41_LastPrevious()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(41);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('last', Format(P.Last()));
        Observer.Observe('previous', Format(P.Previous()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=21: G001 G002 G003 G019 G020 G001; last=Yes; previous=Yes; calls=22: G020 G021 G022 G039 G040 G041; at=040; close=G040 Q040 X040');
    end;

    [Test]
    procedure Rows61_Last()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(61);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('last', Format(P.Last()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=21: G001 G002 G003 G019 G020 G001; last=Yes; calls=42: G020 G021 G022 G059 G060 G061; at=061; close=Q061 X061');
    end;

    [Test]
    procedure Rows61_LastPrevious()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(61);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('last', Format(P.Last()));
        Observer.Observe('previous', Format(P.Previous()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=21: G001 G002 G003 G019 G020 G001; last=Yes; previous=Yes; calls=42: G020 G021 G022 G059 G060 G061; at=060; close=G060 Q060 X060');
    end;

    [Test]
    procedure Rows100_Last()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(100);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('last', Format(P.Last()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=21: G001 G002 G003 G019 G020 G001; last=Yes; calls=81: G020 G021 G022 G098 G099 G100; at=100; close=Q100 X100');
    end;

    [Test]
    procedure Rows100_LastPrevious()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(100);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('last', Format(P.Last()));
        Observer.Observe('previous', Format(P.Previous()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=21: G001 G002 G003 G019 G020 G001; last=Yes; previous=Yes; calls=81: G020 G021 G022 G098 G099 G100; at=099; close=G099 Q099 X099');
    end;

    [Test]
    procedure Rows100_LastFirst()
    var
        P: TestPage "CRD List G";
    begin
        Seed();
        SeedCount(100);
        P.OpenView();
        P.Close();
        Log.Take();
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('last', Format(P.Last()));
        Observer.Observe('first', Format(P.First()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=21: G001 G002 G003 G019 G020 G001; last=Yes; first=Yes; calls=81: G020 G021 G022 G098 G099 G100; at=001; close=G001 Q001 X001');
    end;

    local procedure Seed()
    begin
        Observer.Discard();
        Row.DeleteAll();
        Host.DeleteAll();
        AddRow('A', 'H1');
        AddRow('B', 'H1');
        AddRow('C', 'H1');
        AddHost('H1');
        AddHost('H2');
        Log.Take();
    end;

    local procedure AddRow(No: Code[10]; HostNo: Code[10])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := 'n' + No;
        Row."Host No." := HostNo;
        Row.Insert();
    end;

    local procedure AddHost(No: Code[10])
    begin
        Host.Init();
        Host."No." := No;
        Host.Insert();
    end;

    local procedure SeedCount(Rows: Integer)
    begin
        Row.DeleteAll();
        for i := 1 to Rows do
            AddRow(CopyStr(Format(1000 + i), 2), '');
    end;
}
