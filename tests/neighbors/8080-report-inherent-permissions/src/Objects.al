// Processing-only reports that differ in the inherent properties they declare; each marks that its OnPreReport ran.
codeunit 50800 "RIP Log"
{
    SingleInstance = true;

    var
        Ran: Text;

    procedure Mark(Name: Text)
    begin
        Ran += Name + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Ran;
        Ran := '';
    end;
}

report 50801 "RIP Permissions"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;

    trigger OnPreReport()
    var
        Log: Codeunit "RIP Log";
    begin
        Log.Mark('permissions');
    end;
}

report 50802 "RIP Entitlements"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentEntitlements = X;

    trigger OnPreReport()
    var
        Log: Codeunit "RIP Log";
    begin
        Log.Mark('entitlements');
    end;
}

report 50803 "RIP Both"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    InherentPermissions = X;
    InherentEntitlements = X;

    trigger OnPreReport()
    var
        Log: Codeunit "RIP Log";
    begin
        Log.Mark('both');
    end;
}

report 50804 "RIP Plain"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    var
        Log: Codeunit "RIP Log";
    begin
        Log.Mark('plain');
    end;
}

codeunit 50805 "RIP Inherent Codeunit"
{
    InherentPermissions = X;

    procedure Hello(): Text
    begin
        exit('hello');
    end;
}
