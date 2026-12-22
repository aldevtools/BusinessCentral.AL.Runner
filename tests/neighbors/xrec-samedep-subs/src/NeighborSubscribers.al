// Subscribers of the neighbor tables (deps/xsd-sub-a/src/NeighborObjects.al) in the app under test.

codeunit 78300 "LT NB OtherField Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"XA NB OtherField", 'OnBeforeValidateEvent', 'Serial', false, false)]
    local procedure Handle(var Rec: Record "XA NB OtherField"; var xRec: Record "XA NB OtherField"; CurrFieldNo: Integer)
    begin
    end;
}

codeunit 78301 "LT NB EmptyField Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"XA NB EmptyField", 'OnBeforeValidateEvent', '', false, false)]
    local procedure Handle(var Rec: Record "XA NB EmptyField"; var xRec: Record "XA NB EmptyField"; CurrFieldNo: Integer)
    begin
    end;
}

codeunit 78302 "LT NB Manual Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"XA NB Manual", 'OnAfterInsertEvent', '', false, false)]
    local procedure Handle(var Rec: Record "XA NB Manual")
    begin
    end;
}

codeunit 78303 "LT NB TwoSubs Sub 1"
{
    [EventSubscriber(ObjectType::Table, Database::"XA NB TwoSubs", 'OnAfterInsertEvent', '', false, false)]
    local procedure Handle(var Rec: Record "XA NB TwoSubs")
    begin
    end;
}

codeunit 78304 "LT NB TwoSubs Sub 2"
{
    [EventSubscriber(ObjectType::Table, Database::"XA NB TwoSubs", 'OnAfterInsertEvent', '', false, false)]
    local procedure Handle(var Rec: Record "XA NB TwoSubs")
    begin
    end;
}

codeunit 78305 "LT NB OwnEvent Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"XA NB OwnEvent", 'OnNbEvent', '', false, false)]
    local procedure Handle()
    begin
    end;
}

codeunit 78306 "LT NB Raise Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"XA NB Raise", 'OnBeforeInsertEvent', '', false, false)]
    local procedure Handle(var Rec: Record "XA NB Raise")
    begin
        Error('NB raised');
    end;
}

codeunit 78307 "LT NB Served Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"XA NB Served", 'OnAfterInsertEvent', '', false, false)]
    local procedure Handle(var Rec: Record "XA NB Served")
    begin
    end;
}

codeunit 78308 "LT NB Bulk Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"XA NB Bulk", 'OnBeforeModifyEvent', '', false, false)]
    local procedure Handle(var Rec: Record "XA NB Bulk"; var xRec: Record "XA NB Bulk"; RunTrigger: Boolean)
    begin
    end;
}

codeunit 78309 "LT NB Bulk Delete Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"XA NB Bulk", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure Handle(var Rec: Record "XA NB Bulk")
    begin
    end;
}
