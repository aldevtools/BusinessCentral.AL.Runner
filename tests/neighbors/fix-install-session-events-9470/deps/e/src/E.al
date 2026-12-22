// E: a Company Triggers subscriber and no install code.
codeunit 52960 "IS E Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure CompanyOpenCompleted()
    var
        W: Codeunit "IS Log Write";
    begin
        W.Note('E OnCompanyOpenCompleted');
    end;
}
