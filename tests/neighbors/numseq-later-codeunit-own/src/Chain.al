// The own sequences of numseq-later-codeunit alone (cells N1-N3, al-runner issue 10496): no codeunit on an older sequence
// refuses the chain, so what the reader finds shows. Shape of corpus-pr2429:"NSQ Reader"/A_Current.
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

codeunit 55511 "NS Z Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Probe: Codeunit "NS Probe";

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
    [MessageHandler]
    procedure MsgHandler(Msg: Text)
    begin
    end;
}
