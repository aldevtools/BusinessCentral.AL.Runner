// The holders' values as tests see them. A failing test reports its values through Error, so the BC run and this run
// can be compared text by text.
table 50250 "SH Test Fresh"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50250 "SH T1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure T0_ReadsNothing()
    begin
    end;

    [Test]
    procedure T1_Holder()
    var
        Hold: Codeunit "SH Holder";
    begin
        Error('OBS %1', Hold.Dump());
    end;

    [Test]
    procedure T2_Self()
    var
        Own: Codeunit "SH Self";
    begin
        Error('OBS %1', Own.Dump());
    end;

    [Test]
    procedure T3_Asked()
    var
        Asked: Codeunit "SH Asked";
    begin
        Error('OBS %1', Asked.Dump());
    end;

    [Test]
    procedure T4_CacheHolder()
    var
        CacheHolder: Codeunit "SH Cache Holder";
        WasSet: Boolean;
    begin
        WasSet := CacheHolder.WasSet();
        Error('OBS set=%1 count=%2', WasSet, CacheHolder.Get().Count());
    end;

    [Test]
    procedure T6_AskInTest()
    var
        Fresh: Record "SH Test Fresh";
        Log: Codeunit "SH Log";
    begin
        Fresh."No." := 1;
        Fresh.Insert();
        Error('OBS %1', Log.Report());
    end;
}

codeunit 50251 "SH T2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure T1_Holder()
    var
        Hold: Codeunit "SH Holder";
    begin
        Error('OBS %1', Hold.Dump());
    end;

    [Test]
    procedure T2_Self()
    var
        Own: Codeunit "SH Self";
    begin
        Error('OBS %1', Own.Dump());
    end;

    [Test]
    procedure T3_Change()
    var
        Hold: Codeunit "SH Holder";
    begin
        Hold.Change();
        Error('OBS %1', Hold.Dump());
    end;
}

codeunit 50252 "SH T3"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure T1_AfterChange()
    var
        Hold: Codeunit "SH Holder";
    begin
        Error('OBS %1', Hold.Dump());
    end;
}

// Last, so that its refusal marks no other test in this one session.
codeunit 50253 "SH T4"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure T1_HeldTriggerFed()
    var
        FedHolder: Codeunit "SH Fed Holder";
    begin
        Error('OBS %1', FedHolder.Dump());
    end;

    // Reads the holder's own global, not the held codeunit.
    [Test]
    procedure T2_HolderOfTriggerFed()
    var
        FedHolder: Codeunit "SH Fed Holder";
    begin
        Error('OBS %1', FedHolder.GetFilled());
    end;
}
