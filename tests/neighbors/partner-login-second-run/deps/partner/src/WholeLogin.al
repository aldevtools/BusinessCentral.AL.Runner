// Holders their own app's login subscriber fills, and that code of another app changes in the second run's login at a place
// the partner subscribers' own raise does not reach.
codeunit 60910 "PL Late Ask"
{
    SingleInstance = true;

    var
        From: Text;
        O: Record "PL Other";

    procedure Add(Who: Text)
    begin
        From += Who;
    end;

    procedure Get(): Text
    begin
        exit(From);
    end;
}

codeunit 60911 "PL By Completed"
{
    SingleInstance = true;

    var
        From: Text;
        O: Record "PL Other";

    procedure Add(Who: Text)
    begin
        From += Who;
    end;

    procedure Get(): Text
    begin
        exit(From);
    end;
}

codeunit 60912 "PL By Company Open"
{
    SingleInstance = true;

    var
        From: Text;
        O: Record "PL Other";

    procedure Add(Who: Text)
    begin
        From += Who;
    end;

    procedure Get(): Text
    begin
        exit(From);
    end;
}

codeunit 60913 "PL By Id"
{
    SingleInstance = true;

    var
        From: Text;
        O: Record "PL Other";

    procedure Add(Who: Text)
    begin
        From += Who;
    end;

    procedure Get(): Text
    begin
        exit(From);
    end;
}

// An app without a dependency on this one runs it by its id.
codeunit 60914 "PL Run By Id"
{
    trigger OnRun()
    var
        ById: Codeunit "PL By Id";
    begin
        ById.Add('unrelated');
    end;
}

codeunit 60915 "PL Whole Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        LateAsk: Codeunit "PL Late Ask";
        ByCompleted: Codeunit "PL By Completed";
        ByCompanyOpen: Codeunit "PL By Company Open";
        ById: Codeunit "PL By Id";
    begin
        LateAsk.Add('login');
        ByCompleted.Add('login');
        ByCompanyOpen.Add('login');
        ById.Add('login');
    end;
}
