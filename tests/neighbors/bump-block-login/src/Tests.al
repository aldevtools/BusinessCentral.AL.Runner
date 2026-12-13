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
    [MessageHandler]
    procedure H_Disabled_ReadsWriterRow()
    var
        Data: Record "BBL Data";
    begin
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
    [MessageHandler]
    procedure H_NonRestrictive_ReadsWriterRow()
    var
        Data: Record "BBL Data";
    begin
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
    [MessageHandler]
    procedure H_NoTestPermissions_ReadsWriterRow()
    var
        Data: Record "BBL Data";
    begin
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
