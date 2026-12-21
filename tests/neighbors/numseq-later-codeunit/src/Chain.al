// What a codeunit after an earlier one reads of a number sequence the earlier one took numbers from, restarted or
// deleted (al-runner issue 10496). Shape of corpus-pr2065:"LT SRB Reader"/A_LaterCodeunitCurrent: the cells O1-O4 are
// sequences an install codeunit made ("older"), N1-N3 sequences the codeunit's own OnRun made ("own"), M1 an older
// sequence restarted beside an older one that only took numbers and an own one. The later codeunit is "NSQ Z Reader".
codeunit 55500 "NS Probe"
{
    procedure Take(Name: Text): Integer
    begin
        exit(NumberSequence.Next(Name, true));
    end;

    procedure Cur(Name: Text): Integer
    begin
        exit(NumberSequence.Current(Name, true));
    end;

    procedure Fresh(Name: Text)
    begin
        NumberSequence.Insert(Name, 1, 1, true);
    end;

    procedure Seed()
    var
        Row: Record "NS Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert(false);
        Commit();
    end;

    procedure WriteRow()
    var
        Row: Record "NS Row";
    begin
        Row.Id := 2;
        Row.Insert(false);
    end;

    procedure Step(Name: Text; Op: Text)
    begin
        case Op of
            'R':
                NumberSequence.Restart(Name, 1000000, true);
            'D':
                NumberSequence.Delete(Name, true);
            'DI':
                begin
                    NumberSequence.Delete(Name, true);
                    NumberSequence.Insert(Name, 500, 1, true);
                end;
        end;
    end;
}

table 55501 "NS Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 55502 "NS Installer"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Probe: Codeunit "NS Probe";
    begin
        Probe.Fresh('NS-O1');
        Probe.Fresh('NS-O2');
        Probe.Fresh('NS-O3');
        Probe.Fresh('NS-O4');
        Probe.Fresh('NS-MA');
        Probe.Fresh('NS-MB');
        Probe.Fresh('NS-U1');
    end;
}

codeunit 55503 "NS O1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NS Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('ns');
        Probe.Seed();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    begin
        Message('ns');
        Probe.Take('NS-O1');
        Probe.Take('NS-O1');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure C_Later()
    begin
        Message('ns');
        Probe.Take('NS-O1');
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55504 "NS O2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NS Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('ns');
        Probe.Seed();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    begin
        Message('ns');
        Probe.Take('NS-O2');
        Probe.Step('NS-O2', 'R');
        Probe.WriteRow();
        asserterror Error('probe');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure C_Later()
    begin
        Message('ns');
        Probe.Take('NS-O2');
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55505 "NS O3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NS Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('ns');
        Probe.Seed();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    begin
        Message('ns');
        Probe.Take('NS-O3');
        Probe.Step('NS-O3', 'D');
        Probe.WriteRow();
        asserterror Error('probe');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure C_Later()
    begin
        Message('ns');
        Probe.Take('NS-O3');
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55506 "NS O4"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NS Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('ns');
        Probe.Seed();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    begin
        Message('ns');
        Probe.Take('NS-O4');
        Probe.Step('NS-O4', 'DI');
        asserterror Error('probe');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure C_Later()
    begin
        Message('ns');
        Probe.Take('NS-O4');
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55507 "NS N1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NS Probe";

    trigger OnRun()
    begin
        Probe.Fresh('NS-N1');
        Commit();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('ns');
        Probe.Seed();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    begin
        Message('ns');
        Probe.Take('NS-N1');
        Probe.Take('NS-N1');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure C_Later()
    begin
        Message('ns');
        Probe.Take('NS-N1');
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55508 "NS N2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NS Probe";

    trigger OnRun()
    begin
        Probe.Fresh('NS-N2');
        Commit();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('ns');
        Probe.Seed();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    begin
        Message('ns');
        Probe.Take('NS-N2');
        Probe.Step('NS-N2', 'R');
        Probe.WriteRow();
        asserterror Error('probe');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure C_Later()
    begin
        Message('ns');
        Probe.Take('NS-N2');
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55509 "NS N3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NS Probe";

    trigger OnRun()
    begin
        Probe.Fresh('NS-N3');
        Commit();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('ns');
        Probe.Seed();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    begin
        Message('ns');
        Probe.Take('NS-N3');
        Probe.Step('NS-N3', 'D');
        Probe.WriteRow();
        asserterror Error('probe');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure C_Later()
    begin
        Message('ns');
        Probe.Take('NS-N3');
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55510 "NS M1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NS Probe";

    trigger OnRun()
    begin
        Probe.Fresh('NS-MC');
        Commit();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('ns');
        Probe.Seed();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    begin
        Message('ns');
        Probe.Take('NS-MA');
        Probe.Step('NS-MA', 'D');
        Probe.WriteRow();
        asserterror Error('probe');
        Probe.Take('NS-MB');
        Probe.Take('NS-MB');
        Probe.Take('NS-MC');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure C_Later()
    begin
        Message('ns');
        Probe.Take('NS-MA');
        Probe.Take('NS-MB');
        Probe.Take('NS-MC');
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55511 "NS Z Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NS Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_O1()
    begin
        Message('ns');
        if Probe.Cur('NS-O1') <> 3 then
            Error('current of O1');
        if Probe.Take('NS-O1') <> 4 then
            Error('next of O1');
    end;
    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_O2()
    begin
        Message('ns');
        if Probe.Cur('NS-O2') <> 2 then
            Error('current of O2');
        if Probe.Take('NS-O2') <> 3 then
            Error('next of O2');
    end;
    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_O3()
    begin
        Message('ns');
        if Probe.Cur('NS-O3') <> 2 then
            Error('current of O3');
        if Probe.Take('NS-O3') <> 3 then
            Error('next of O3');
    end;
    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_O4()
    begin
        Message('ns');
        if Probe.Cur('NS-O4') <> 1 then
            Error('current of O4');
        if Probe.Take('NS-O4') <> 2 then
            Error('next of O4');
    end;
    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_N1()
    begin
        Message('ns');
        if Probe.Cur('NS-N1') <> 1 then
            Error('current of N1');
        if Probe.Take('NS-N1') <> 1 then
            Error('next of N1');
    end;
    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_N2()
    begin
        Message('ns');
        if Probe.Cur('NS-N2') <> 1 then
            Error('current of N2');
        if Probe.Take('NS-N2') <> 1 then
            Error('next of N2');
    end;
    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_N3()
    begin
        Message('ns');
        if Probe.Cur('NS-N3') <> 1 then
            Error('current of N3');
        if Probe.Take('NS-N3') <> 1 then
            Error('next of N3');
    end;
    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_MA()
    begin
        Message('ns');
        if Probe.Cur('NS-MA') <> 2 then
            Error('current of MA');
        if Probe.Take('NS-MA') <> 3 then
            Error('next of MA');
    end;
    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_MB()
    begin
        Message('ns');
        if Probe.Cur('NS-MB') <> 3 then
            Error('current of MB');
        if Probe.Take('NS-MB') <> 4 then
            Error('next of MB');
    end;
    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_MC()
    begin
        Message('ns');
        if Probe.Cur('NS-MC') <> 1 then
            Error('current of MC');
        if Probe.Take('NS-MC') <> 1 then
            Error('next of MC');
    end;
    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_U1()
    begin
        Message('ns');
        if Probe.Cur('NS-U1') <> 1 then
            Error('current of U1');
        if Probe.Take('NS-U1') <> 1 then
            Error('next of U1');
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}
