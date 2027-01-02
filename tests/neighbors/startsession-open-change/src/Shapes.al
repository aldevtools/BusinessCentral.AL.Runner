// Shapes of the changed table or of the starter that no cell measures: the start is refused, as on main.

table 50107 "NB SOC Trig"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[10]) { }
        field(2; Val; Text[30]) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }

    trigger OnModify()
    var
        Tool: Codeunit "NB SOC Tool";
    begin
        Tool.SetRow('B', 'trigger');
    end;
}

table 50108 "NB SOC Extended"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[10]) { }
        field(2; Val; Text[30]) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

tableextension 50110 "NB SOC Extended Ext" extends "NB SOC Extended"
{
    fields
    {
        field(50100; Extra; Text[30]) { }
    }
}

table 50109 "NB SOC Subscribed"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; PK; Code[10]) { }
        field(2; Val; Text[30]) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

codeunit 50111 "NB SOC Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NB SOC Subscribed", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(var Rec: Record "NB SOC Subscribed")
    begin
    end;
}

codeunit 50112 "NB SOC Starter"
{
    trigger OnRun()
    var
        Id: Integer;
    begin
        if not StartSession(Id, Codeunit::"NB SOC Ran") then
            Error('not started');
    end;
}

page 50113 "NB SOC Page"
{
    PageType = Card;

    trigger OnOpenPage()
    var
        Id: Integer;
    begin
        if not StartSession(Id, Codeunit::"NB SOC Ran") then
            Error('not started');
    end;
}
