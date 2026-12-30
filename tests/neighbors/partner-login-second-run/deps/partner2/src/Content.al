// Another app changes, or only reads, the record globals of the first app's holders in its company open.
codeunit 60932 "PL Content Two"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        ByFilter: Codeunit "PL By Filter";
        ByKey: Codeunit "PL By Key";
        ByOrder: Codeunit "PL By Order";
        ByMark: Codeunit "PL By Mark";
        ByArray: Codeunit "PL By Array";
        ByMember: Codeunit "PL By Member";
        OnlyRead: Codeunit "PL Only Read";
    begin
        ByFilter.Change();
        ByKey.Change();
        ByOrder.Change();
        ByMark.Change();
        ByArray.Change();
        ByMember.Change();
        if OnlyRead.Get() = '' then;
    end;
}
