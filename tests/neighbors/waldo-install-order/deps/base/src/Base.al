// Every app of this neighbor app notes its install and what its subscriber sees in this log (ADR-082).
table 72000 "WIO Log"
{
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Kind; Text[10]) { }
        field(3; Who; Text[30]) { }
        field(4; During; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

codeunit 72001 "WIO Hub"
{
    // Notes the install of `Installing`, then raises the one event every other app subscribes to.
    procedure Step(Installing: Text)
    begin
        Note('INSTALL', Installing, Installing);
        OnStep(Installing);
    end;

    procedure Note(Kind: Text; Who: Text; During: Text)
    var
        Log: Record "WIO Log";
    begin
        Log.Init();
        Log.Kind := CopyStr(Kind, 1, 10);
        Log.Who := CopyStr(Who, 1, 30);
        Log.During := CopyStr(During, 1, 30);
        Log.Insert();
    end;

    [IntegrationEvent(false, false)]
    procedure OnStep(Installing: Text)
    begin
    end;
}

codeunit 72002 "WIO Base Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Hub: Codeunit "WIO Hub";
    begin
        Hub.Step('BASE');
    end;
}
