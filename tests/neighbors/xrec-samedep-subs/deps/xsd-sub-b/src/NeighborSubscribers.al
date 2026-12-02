// A subscriber of the neighbor table "XA NB ThirdDep" in XApp B (with the one in XApp C).

codeunit 78295 "XB NB ThirdDep Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"XA NB ThirdDep", 'OnAfterInsertEvent', '', false, false)]
    local procedure Handle(var Rec: Record "XA NB ThirdDep")
    begin
    end;
}
