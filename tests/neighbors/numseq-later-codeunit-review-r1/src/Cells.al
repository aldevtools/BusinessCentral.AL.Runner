// Review round 1 of the later-codeunit number sequences (al-runner issues 10496 and 11085).
// "NSR O*" cells use an older sequence (made by the install code), "NSR W1" reads an own sequence in a later OnRun only.
// The K, I cells are shapes corpus PRs 2065 and 2429 measure; X1, X2 and X4 are one fact off them and keep main's answer. X3 is the measured undone step followed by
// a second asserterror, which has no step to roll back.
codeunit 55600 "NSR Probe"
{
    procedure Seed()
    var
        Row: Record "NSR Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert(false);
        Commit();
    end;

    procedure WriteRow()
    var
        Row: Record "NSR Row";
    begin
        Row.Id := 2;
        Row.Insert(false);
    end;

    procedure Expect(Name: Text; Value: BigInteger)
    var
        Got: BigInteger;
    begin
        Got := NumberSequence.Current(Name, true);
        if Got <> Value then
            Error('%1 is %2, expected %3', Name, Got, Value);
    end;
}

table 55601 "NSR Row"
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

codeunit 55602 "NSR Installer"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Name: Text;
    begin
        foreach Name in NamesOf('NSR-K1,NSR-I1,NSR-X1,NSR-X2,NSR-X3,NSR-X4,NSR-V1,NSR-V2') do
            NumberSequence.Insert(Name, 1, 1, true);
    end;

    local procedure NamesOf(All: Text): List of [Text]
    begin
        exit(All.Split(','));
    end;
}

codeunit 55603 "NSR Fail"
{
    trigger OnRun()
    begin
        Error('run failed');
    end;
}

codeunit 55604 "NSR K1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NSR Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('nsr');
        Probe.Seed();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    var
        Nothing: Text;
    begin
        Message('nsr');
        NumberSequence.Next('NSR-K1', true);
        NumberSequence.Delete('NSR-K1', true);
        asserterror Error('probe');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure C_Later()
    begin
        Message('nsr');
        NumberSequence.Next('NSR-K1', true);
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55605 "NSR I1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NSR Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('nsr');
        Probe.Seed();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    var
        Nothing: Text;
    begin
        Message('nsr');
        NumberSequence.Delete('NSR-I1', true);
        NumberSequence.Insert('NSR-I1', 500, 1, true);
        NumberSequence.Next('NSR-I1', true);
        Probe.WriteRow();
        asserterror Error('probe');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure C_Later()
    begin
        Message('nsr');
        NumberSequence.Next('NSR-I1', true);
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55606 "NSR X1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NSR Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('nsr');
        Probe.Seed();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    var
        Nothing: Text;
    begin
        Message('nsr');
        NumberSequence.Next('NSR-X1', true);
        NumberSequence.Restart('NSR-X1', 1000, true);
        Probe.WriteRow();
        Nothing := 'probe';
        asserterror Error(Nothing);
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure C_Later()
    begin
        Message('nsr');
        NumberSequence.Next('NSR-X1', true);
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55607 "NSR X2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NSR Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('nsr');
        Probe.Seed();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    var
        Nothing: Text;
    begin
        Message('nsr');
        NumberSequence.Next('NSR-X2', true);
        NumberSequence.Restart('NSR-X2', 1000, true);
        Probe.WriteRow();
        Commit();
        if Codeunit.Run(Codeunit::"NSR Fail") then;
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure C_Later()
    begin
        Message('nsr');
        NumberSequence.Next('NSR-X2', true);
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55608 "NSR X3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NSR Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('nsr');
        Probe.Seed();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    var
        Nothing: Text;
    begin
        Message('nsr');
        NumberSequence.Next('NSR-X3', true);
        NumberSequence.Restart('NSR-X3', 1000, true);
        Probe.WriteRow();
        asserterror Error('probe');
        asserterror Error('probe');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure C_Later()
    begin
        Message('nsr');
        NumberSequence.Next('NSR-X3', true);
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55609 "NSR X4"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NSR Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('nsr');
        Probe.Seed();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    var
        Nothing: Text;
    begin
        Message('nsr');
        NumberSequence.Next('NSR-X4', true);
        NumberSequence.Restart('NSR-X4', 1000, true);
        NumberSequence.Insert('NSR-X4b', 1, 1, true);
        Probe.WriteRow();
        asserterror Error('probe');
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure C_Later()
    begin
        Message('nsr');
        NumberSequence.Next('NSR-X4', true);
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55620 "NSR W1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        NumberSequence.Insert('NSR-W1', 1, 1, true);
        NumberSequence.Next('NSR-W1', true);
        Commit();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Take()
    begin
        Message('nsr');
        NumberSequence.Next('NSR-W1', true);
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

// Its OnRun reads the sequence; its test calls no NumberSequence method and is flagged all the same.
codeunit 55621 "NSR W2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Seen: BigInteger;

    trigger OnRun()
    begin
        Seen := NumberSequence.Current('NSR-W1', true);
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_OnRunRead()
    begin
        Message('nsr');
        if Seen <> 1 then
            Error('NSR-W1 is %1, expected 1', Seen);
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55630 "NSR Z Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NSR Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_K1()
    begin
        Message('nsr');
        Probe.Expect('NSR-K1', 1);
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_I1()
    begin
        Message('nsr');
        Probe.Expect('NSR-I1', 1);
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_X1()
    begin
        Message('nsr');
        Probe.Expect('NSR-X1', 1);
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_X2()
    begin
        Message('nsr');
        Probe.Expect('NSR-X2', 1);
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_X3()
    begin
        Message('nsr');
        Probe.Expect('NSR-X3', 2);
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_X4()
    begin
        Message('nsr');
        Probe.Expect('NSR-X4', 1);
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

// No OnRun: the undone Restart leaves nothing to carry, and the later read is flagged.
codeunit 55640 "NSR V1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NSR Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('nsr');
        Probe.Seed();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    begin
        Message('nsr');
        NumberSequence.Restart('NSR-V1', 1000, true);
        Probe.WriteRow();
        asserterror Error('probe');
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55641 "NSR V1 Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_V1()
    begin
        Message('nsr');
        if NumberSequence.Current('NSR-V1', true) = 1000 then
            Error('the restart stayed');
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

// An OnRun that leaves the state it started from: as V1.
codeunit 55642 "NSR V2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NSR Probe";

    trigger OnRun()
    begin
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('nsr');
        Probe.Seed();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    begin
        Message('nsr');
        NumberSequence.Restart('NSR-V2', 1000, true);
        Probe.WriteRow();
        asserterror Error('probe');
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55643 "NSR V2 Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_V2()
    begin
        Message('nsr');
        if NumberSequence.Current('NSR-V2', true) = 1000 then
            Error('the restart stayed');
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

// A sequence a test made: the codeunit's rollback drops it, and nothing is kept for it (clean as on main).
codeunit 55644 "NSR V3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NSR Probe";

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure A_Seed()
    begin
        Message('nsr');
        Probe.Seed();
        NumberSequence.Insert('NSR-V3', 1, 1, true);
        Commit();
    end;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure B_Act()
    begin
        Message('nsr');
        NumberSequence.Restart('NSR-V3', 1000, true);
        Probe.WriteRow();
        asserterror Error('probe');
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}

codeunit 55645 "NSR V3 Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('MsgHandler')]
    procedure R_V3()
    begin
        Message('nsr');
        if NumberSequence.Exists('NSR-V3', true) then
            Error('the sequence a test made stayed');
    end;

    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}
