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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"PL First Use Login", 'OnAfterFill', '', false, false)]
    local procedure AfterFill()
    var
        Elsewhere: Record "PL Elsewhere";
    begin
        // The login runs twice and the first one is committed.
        Elsewhere.No := Elsewhere.Count() + 1;
        Elsewhere.Insert();
        Commit();
    end;

    // The first use of these holders, from inside the login subscriber of their own app.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"PL First Use Login", 'OnBeforeFill', '', false, false)]
    local procedure FirstUse()
    var
        ByKey: Codeunit "PL First By Key";
        ByOrder: Codeunit "PL First By Order";
        ByTableGlobal: Codeunit "PL First By Table Global";
        FirstRead: Codeunit "PL First Read";
    begin
        ByKey.Change();
        ByOrder.Change();
        ByTableGlobal.Change();
        if FirstRead.Get() = '' then;
    end;
}

table 60930 "PL Elsewhere"
{
    fields { field(1; No; Integer) { } }
}
