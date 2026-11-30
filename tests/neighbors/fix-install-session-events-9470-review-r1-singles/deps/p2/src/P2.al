// P2, on P1: its own OnCompanyOpen subscriber and its per-company install code count on P1's SingleInstance counter.
codeunit 53410 "IS R1 P2 Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure CompanyOpen()
    var
        Counter: Codeunit "IS R1 Counter";
        W: Codeunit "IS R1 Log Write";
    begin
        if Session.GetExecutionContext() <> ExecutionContext::Install then
            exit;
        W.Note('p2 subscriber ' + Format(Counter.Next()));
    end;
}

codeunit 53411 "IS R1 P2 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Counter: Codeunit "IS R1 Counter";
        W: Codeunit "IS R1 Log Write";
    begin
        W.Note('p2 install ' + Format(Counter.Next()));
    end;
}
