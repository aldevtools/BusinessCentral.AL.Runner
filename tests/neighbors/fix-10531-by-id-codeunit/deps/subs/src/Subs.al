// A second partner dependency app (it depends on the first): its subscriber to the first app's codeunit by id is the app of one
// dependency to the codeunit of another, not measured; by name it is main's answer.
codeunit 50630 "NB Cu Subs Other Dep"
{
    [EventSubscriber(ObjectType::Codeunit, 50600, 'OnBusiness', '', false, false)]
    local procedure ById(var Collected: Text)
    begin
        Collected += 'OtherDepById;';
    end;
}

codeunit 50631 "NB Cu Subs Other Dep Name"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Cu Pub", 'OnName', '', false, false)]
    local procedure ByName(var Collected: Text)
    begin
        Collected += 'OtherDepByName;';
    end;
}
