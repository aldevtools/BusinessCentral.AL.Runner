// Restart or Delete plus a literal asserterror on number sequences an earlier codeunit under RequiredTestIsolation =
// Disabled committed: DSQ-D* by a test method, DSQ-O* by OnRun (the control). The Reader's expected texts are what BC on
// Linux 28.5 answered for this app (PR 11089, review round 4).
table 50100 "DSQ Row"
{
    fields
    {
        field(1; PK; Guid) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

codeunit 50100 "DSQ Log"
{
    SingleInstance = true;

    var
        Lines: Dictionary of [Text, Text];

    procedure Add(Cell: Text; V: Text)
    begin
        if not Lines.ContainsKey(Cell) then
            Lines.Add(Cell, '');
        Lines.Set(Cell, Lines.Get(Cell) + V + ';');
    end;

    procedure Get(Cell: Text): Text
    begin
        if Lines.ContainsKey(Cell) then
            exit(Lines.Get(Cell));
    end;
}

codeunit 50101 "DSQ Probe"
{
    procedure State(Name: Text): Text
    begin
        if NumberSequence.Exists(Name, true) then
            exit('exists/' + Format(NumberSequence.Current(Name, true), 0, 9));
        exit('missing');
    end;

    procedure TakeNext(Name: Text): Text
    begin
        if NumberSequence.Exists(Name, true) then
            exit(Format(NumberSequence.Next(Name, true), 0, 9));
        exit('missing');
    end;

    procedure Fresh(Name: Text)
    begin
        if NumberSequence.Exists(Name, true) then
            NumberSequence.Delete(Name, true);
        NumberSequence.Insert(Name, 100, 1, true);
    end;

    procedure Write()
    var
        Row: Record "DSQ Row";
    begin
        Row.PK := CreateGuid();
        Row.Insert();
    end;
}

codeunit 50102 "DSQ W Test"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "DSQ Probe";

    [Test]
    procedure A_Make()
    begin
        Probe.Fresh('DSQ-DRN');
        Probe.Fresh('DSQ-DRW');
        Probe.Fresh('DSQ-DDN');
        Probe.Fresh('DSQ-DDW');
        Commit();
    end;
}

codeunit 50103 "DSQ W OnRun"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "DSQ Probe";

    trigger OnRun()
    begin
        Probe.Fresh('DSQ-ORN');
        Probe.Fresh('DSQ-ORW');
        Probe.Fresh('DSQ-ODN');
        Probe.Fresh('DSQ-ODW');
        Commit();
    end;

    [Test]
    procedure A_Make()
    begin
    end;
}

codeunit 50110 "DSQ DRN"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "DSQ Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('dsq');
        Probe.Write();
        Commit();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    var
        Log: Codeunit "DSQ Log";
    begin
        Message('dsq');
        NumberSequence.Restart('DSQ-DRN', 500, true);
        asserterror Error('probe');
        Log.Add('DRN', 'same=' + Probe.State('DSQ-DRN'));
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 50111 "DSQ DRW"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "DSQ Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('dsq');
        Probe.Write();
        Commit();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    var
        Log: Codeunit "DSQ Log";
    begin
        Message('dsq');
        NumberSequence.Restart('DSQ-DRW', 500, true);
        Probe.Write();
        asserterror Error('probe');
        Log.Add('DRW', 'same=' + Probe.State('DSQ-DRW'));
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 50112 "DSQ DDN"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "DSQ Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('dsq');
        Probe.Write();
        Commit();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    var
        Log: Codeunit "DSQ Log";
    begin
        Message('dsq');
        NumberSequence.Delete('DSQ-DDN', true);
        asserterror Error('probe');
        Log.Add('DDN', 'same=' + Probe.State('DSQ-DDN'));
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 50113 "DSQ DDW"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "DSQ Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('dsq');
        Probe.Write();
        Commit();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    var
        Log: Codeunit "DSQ Log";
    begin
        Message('dsq');
        NumberSequence.Delete('DSQ-DDW', true);
        Probe.Write();
        asserterror Error('probe');
        Log.Add('DDW', 'same=' + Probe.State('DSQ-DDW'));
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 50114 "DSQ D Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "DSQ Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure Z_DRN()
    var
        Log: Codeunit "DSQ Log";
        Got: Text;
    begin
        Message('dsq');
        Got := Log.Get('DRN');
        Got += 'later=' + Probe.State('DSQ-DRN') + ';';
        Got += 'next=' + Probe.TakeNext('DSQ-DRN') + ';';
        Got += 'after=' + Probe.State('DSQ-DRN') + ';';
        Check(Got, 'same=exists/500;later=exists/100;next=100;after=exists/100;');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure Z_DRW()
    var
        Log: Codeunit "DSQ Log";
        Got: Text;
    begin
        Message('dsq');
        Got := Log.Get('DRW');
        Got += 'later=' + Probe.State('DSQ-DRW') + ';';
        Got += 'next=' + Probe.TakeNext('DSQ-DRW') + ';';
        Got += 'after=' + Probe.State('DSQ-DRW') + ';';
        Check(Got, 'same=exists/100;later=exists/100;next=100;after=exists/100;');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure Z_DDN()
    var
        Log: Codeunit "DSQ Log";
        Got: Text;
    begin
        Message('dsq');
        Got := Log.Get('DDN');
        Got += 'later=' + Probe.State('DSQ-DDN') + ';';
        Got += 'next=' + Probe.TakeNext('DSQ-DDN') + ';';
        Got += 'after=' + Probe.State('DSQ-DDN') + ';';
        Check(Got, 'same=missing;later=exists/100;next=100;after=exists/100;');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure Z_DDW()
    var
        Log: Codeunit "DSQ Log";
        Got: Text;
    begin
        Message('dsq');
        Got := Log.Get('DDW');
        Got += 'later=' + Probe.State('DSQ-DDW') + ';';
        Got += 'next=' + Probe.TakeNext('DSQ-DDW') + ';';
        Got += 'after=' + Probe.State('DSQ-DDW') + ';';
        Check(Got, 'same=exists/100;later=exists/100;next=100;after=exists/100;');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('OBS %1', Got);
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 50115 "DSQ ORN"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "DSQ Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('dsq');
        Probe.Write();
        Commit();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    var
        Log: Codeunit "DSQ Log";
    begin
        Message('dsq');
        NumberSequence.Restart('DSQ-ORN', 500, true);
        asserterror Error('probe');
        Log.Add('ORN', 'same=' + Probe.State('DSQ-ORN'));
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 50116 "DSQ ORW"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "DSQ Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('dsq');
        Probe.Write();
        Commit();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    var
        Log: Codeunit "DSQ Log";
    begin
        Message('dsq');
        NumberSequence.Restart('DSQ-ORW', 500, true);
        Probe.Write();
        asserterror Error('probe');
        Log.Add('ORW', 'same=' + Probe.State('DSQ-ORW'));
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 50117 "DSQ ODN"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "DSQ Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('dsq');
        Probe.Write();
        Commit();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    var
        Log: Codeunit "DSQ Log";
    begin
        Message('dsq');
        NumberSequence.Delete('DSQ-ODN', true);
        asserterror Error('probe');
        Log.Add('ODN', 'same=' + Probe.State('DSQ-ODN'));
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 50118 "DSQ ODW"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "DSQ Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('dsq');
        Probe.Write();
        Commit();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    var
        Log: Codeunit "DSQ Log";
    begin
        Message('dsq');
        NumberSequence.Delete('DSQ-ODW', true);
        Probe.Write();
        asserterror Error('probe');
        Log.Add('ODW', 'same=' + Probe.State('DSQ-ODW'));
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 50130 "DSQ Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "DSQ Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure Z_ORN()
    var
        Log: Codeunit "DSQ Log";
        Got: Text;
    begin
        Message('dsq');
        Got := Log.Get('ORN');
        Got += 'later=' + Probe.State('DSQ-ORN') + ';';
        Got += 'next=' + Probe.TakeNext('DSQ-ORN') + ';';
        Got += 'after=' + Probe.State('DSQ-ORN') + ';';
        Check(Got, 'same=exists/500;later=exists/100;next=100;after=exists/100;');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure Z_ORW()
    var
        Log: Codeunit "DSQ Log";
        Got: Text;
    begin
        Message('dsq');
        Got := Log.Get('ORW');
        Got += 'later=' + Probe.State('DSQ-ORW') + ';';
        Got += 'next=' + Probe.TakeNext('DSQ-ORW') + ';';
        Got += 'after=' + Probe.State('DSQ-ORW') + ';';
        Check(Got, 'same=exists/100;later=exists/100;next=100;after=exists/100;');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure Z_ODN()
    var
        Log: Codeunit "DSQ Log";
        Got: Text;
    begin
        Message('dsq');
        Got := Log.Get('ODN');
        Got += 'later=' + Probe.State('DSQ-ODN') + ';';
        Got += 'next=' + Probe.TakeNext('DSQ-ODN') + ';';
        Got += 'after=' + Probe.State('DSQ-ODN') + ';';
        Check(Got, 'same=missing;later=exists/100;next=100;after=exists/100;');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure Z_ODW()
    var
        Log: Codeunit "DSQ Log";
        Got: Text;
    begin
        Message('dsq');
        Got := Log.Get('ODW');
        Got += 'later=' + Probe.State('DSQ-ODW') + ';';
        Got += 'next=' + Probe.TakeNext('DSQ-ODW') + ';';
        Got += 'after=' + Probe.State('DSQ-ODW') + ';';
        Check(Got, 'same=exists/100;later=exists/100;next=100;after=exists/100;');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('OBS %1', Got);
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}
