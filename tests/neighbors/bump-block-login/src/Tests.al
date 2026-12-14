// Hub Disabled writer A commits a row into "BBL Data". Codeunits that runner 130450 runs after it read that row; they differ in
// handlers and TestPermissions. Served: handlers + TestPermissions = Disabled (corpus:"LGN RS After Writers Handler"/RS_ReadH_Rows).
// Refused as on main: handlers + NonRestrictive, handlers without TestPermissions (the order of codeunits with handlers is not pinned).
codeunit 52710 "BBL A Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure A_Write()
    var
        Data: Record "BBL Data";
    begin
        Data.Code := 'A';
        Data.Insert();
        Commit();
    end;
}

codeunit 52720 "BBL Handler Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('Ignore')]
    procedure H_Disabled_ReadsWriterRow()
    var
        Data: Record "BBL Data";
    begin
        Message('x');
        if not Data.Get('A') then
            Error('row of A missing');
    end;

    [MessageHandler]
    procedure Ignore(Msg: Text[1024])
    begin
    end;
}

codeunit 52721 "BBL Handler NonRestrictive"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    [Test]
    [HandlerFunctions('Ignore')]
    procedure H_NonRestrictive_ReadsWriterRow()
    var
        Data: Record "BBL Data";
    begin
        Message('x');
        if not Data.Get('A') then
            Error('row of A missing');
    end;

    [MessageHandler]
    procedure Ignore(Msg: Text[1024])
    begin
    end;
}

codeunit 52722 "BBL Handler No Permissions"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('Ignore')]
    procedure H_NoTestPermissions_ReadsWriterRow()
    var
        Data: Record "BBL Data";
    begin
        Message('x');
        if not Data.Get('A') then
            Error('row of A missing');
    end;

    [MessageHandler]
    procedure Ignore(Msg: Text[1024])
    begin
    end;
}

// No handlers, NonRestrictive: the shape main already serves (carried).
codeunit 52723 "BBL No Handlers"
{
    Subtype = Test;
    TestPermissions = NonRestrictive;

    [Test]
    procedure N_NoHandlers_ReadsWriterRow()
    var
        Data: Record "BBL Data";
    begin
        if not Data.Get('A') then
            Error('row of A missing');
    end;
}

// Login rows. Disabled hub writer W commits a login row; handler codeunits read it. Served: MessageHandler (the measured kind).
// Refused as on main: another handler kind (Confirm, StrMenu).
codeunit 52711 "BBL A Login Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure W_WriteLoginRow()
    var
        Row: Record "BBL Login Row";
    begin
        Row."User Logins" := 98;
        Row.Insert();
        Commit();
    end;
}

codeunit 52724 "BBL Handler Login Read"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('Ignore')]
    procedure L_Message_ReadsLoginRow()
    var
        Row: Record "BBL Login Row";
    begin
        Message('x');
        if Row.IsEmpty() then
            Error('no login row');
    end;

    [MessageHandler]
    procedure Ignore(Msg: Text[1024])
    begin
    end;
}

codeunit 52725 "BBL Handler Confirm"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('Yes')]
    procedure L_Confirm_ReadsLoginRow()
    var
        Row: Record "BBL Login Row";
    begin
        if Confirm('x') then;
        if Row.IsEmpty() then
            Error('no login row');
    end;

    [ConfirmHandler]
    procedure Yes(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;
}

codeunit 52726 "BBL Handler StrMenu"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('Pick')]
    procedure L_StrMenu_ReadsLoginRow()
    var
        Row: Record "BBL Login Row";
    begin
        StrMenu('a,b');
        if Row.IsEmpty() then
            Error('no login row');
    end;

    [StrMenuHandler]
    procedure Pick(Options: Text[1024]; var Choice: Integer; Instruction: Text[1024])
    begin
        Choice := 1;
    end;
}
