// Dependency app D: a log table, an install codeunit, and its own Company Triggers and System Initialization subscribers.
// Every subscriber writes a log row only in an Install context (the shape of corpus PR 1589, IsInstallSession.al).
table 52940 "IS Log"
{
    DataPerCompany = false;
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Kind; Text[60]) { }
        field(3; Context; Text[30]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 52941 "IS Log Write"
{
    procedure Note(Kind: Text)
    var
        Log: Record "IS Log";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        Log.Init();
        Log.Kind := CopyStr(Kind, 1, MaxStrLen(Log.Kind));
        Log.Context := Format(Session.GetExecutionContext());
        Log.Insert();
    end;

    procedure Sequence(Prefix: Text): Text
    var
        Log: Record "IS Log";
        Seq: Text;
    begin
        Log.SetCurrentKey(Id);
        Log.SetFilter(Kind, Prefix + '*');
        if Log.FindSet() then
            repeat
                Seq += Log.Kind + ';';
            until Log.Next() = 0;
        exit(Seq);
    end;
}

codeunit 52942 "IS D Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('D install per company');
    end;

    trigger OnInstallAppPerDatabase()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('D install per database');
    end;
}

codeunit 52943 "IS D Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('D OnCompanyOpen');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure CompanyOpenCompleted()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('D OnCompanyOpenCompleted');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure AfterInitialization()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('D OnAfterInitialization');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('D OnAfterLogin');
    end;
}
