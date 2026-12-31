// Subscribers in a dependency app: only the scan of its source knows them until the compile on demand reaches them.
// Two sets with the same shape: a report whose id one codeunit has and whose name another codeunit has. The tests raise only
// the event of the codeunit with the id in the first set, and only that of the codeunit with the name in the second, so
// nothing else compiles the subscriber.
codeunit 53890 "NB KW Dep Id"
{
    procedure Raise() Log: Text
    begin
        OnDep(Log);
    end;

    [IntegrationEvent(false, false)]
    procedure OnDep(var Log: Text) begin end;
}

report 53890 "NB KW Dep Rep"
{
    ProcessingOnly = true;
    UseRequestPage = false;
}

codeunit 53891 "NB KW Dep Rep"
{
    [IntegrationEvent(false, false)]
    procedure OnDep(var Log: Text) begin end;
}

codeunit 53892 "NB KW Dep Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Report::"NB KW Dep Rep", 'OnDep', '', false, false)]
    local procedure DepReportWord(var Log: Text)
    begin
        Log += 'DepReportWord;';
    end;
}

codeunit 53893 "NB KW Dep Id 2"
{
    [IntegrationEvent(false, false)]
    procedure OnDep(var Log: Text) begin end;
}

report 53893 "NB KW Dep Rep 2"
{
    ProcessingOnly = true;
    UseRequestPage = false;
}

codeunit 53894 "NB KW Dep Rep 2"
{
    procedure Raise() Log: Text
    begin
        OnDep(Log);
    end;

    [IntegrationEvent(false, false)]
    procedure OnDep(var Log: Text) begin end;
}

codeunit 53895 "NB KW Dep Subs 2"
{
    [EventSubscriber(ObjectType::Codeunit, Report::"NB KW Dep Rep 2", 'OnDep', '', false, false)]
    local procedure DepReportWord(var Log: Text)
    begin
        Log += 'DepReportWord;';
    end;
}
