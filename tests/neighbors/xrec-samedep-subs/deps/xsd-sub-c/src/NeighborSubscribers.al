// A subscriber of the neighbor table "XA NB ThirdDep" in XApp C; XApp B has one too (deps/xsd-sub-b): two
// dependency apps besides the table's.

codeunit 78320 "XC NB ThirdDep Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"XA NB ThirdDep", 'OnAfterInsertEvent', '', false, false)]
    local procedure Handle(var Rec: Record "XA NB ThirdDep")
    begin
    end;
}
