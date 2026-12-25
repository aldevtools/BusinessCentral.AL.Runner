table 50920 "NCS Cds Thing"
{
    Caption = 'NCS Cds Caption';
    TableType = CDS;
    ExternalName = 'ncs_50920';
    fields { field(1; Id; Guid) { ExternalName = 'ncs_50920id'; } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50921 "NCS Crm Thing"
{
    TableType = CRM;
    ExternalName = 'ncs_50921';
    fields { field(1; Id; Guid) { ExternalName = 'ncs_50921id'; } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50922 "NCS Driver"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; "Table ID"; Integer) { }
        field(3; "Subtype Text"; Text[30]) { }
        field(4; "Subtype Code"; Code[30]) { }
        field(5; "Looked Up"; Text[30])
        {
            FieldClass = FlowField;
            CalcFormula = lookup(AllObjWithCaption."Object Subtype" where("Object Type" = const(Table), "Object ID" = field("Table ID")));
        }
        field(6; "Largest"; Text[30])
        {
            FieldClass = FlowField;
            CalcFormula = max(AllObjWithCaption."Object Subtype" where("Object Type" = const(Table), "Object ID" = field("Table ID")));
        }
        field(7; "Caption Of"; Text[249])
        {
            FieldClass = FlowField;
            CalcFormula = lookup(AllObjWithCaption."Object Caption" where("Object Type" = const(Table), "Object ID" = field("Table ID")));
        }
    }

    keys { key(PK; "No.") { Clustered = true; } }
}

table 50923 "NCS Same Shape"
{
    fields
    {
        field(1; "Object Type"; Integer) { }
        field(3; "Object ID"; Integer) { }
        field(20; "Object Caption"; Text[249]) { }
        field(30; "Object Subtype"; Text[30]) { }
    }

    keys { key(PK; "Object Type", "Object ID") { Clustered = true; } }
}

report 50920 "NCS Subtype Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Obj; AllObjWithCaption)
        {
            DataItemTableView = where("Object Type" = const(Table), "Object Name" = const('NCS Cds Thing'));

            trigger OnAfterGetRecord()
            begin
                if "Object Subtype" <> 'CRM' then
                    Error('subtype %1', "Object Subtype");
            end;
        }
    }
}

page 50920 "NCS Subtype Page"
{
    PageType = List;
    SourceTable = AllObjWithCaption;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Subtype; Rec."Object Subtype") { }
            }
        }
    }
}

page 50921 "NCS Caption Page"
{
    PageType = List;
    SourceTable = AllObjWithCaption;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ObjCaption; Rec."Object Caption") { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadSubtype)
            {
                trigger OnAction()
                begin
                    if Rec."Object Subtype" <> 'CRM' then
                        Error('subtype %1', Rec."Object Subtype");
                end;
            }
        }
    }
}

codeunit 50921 "NCS Keeper"
{
    SingleInstance = true;

    var
        Held: Record AllObjWithCaption;

    procedure Load()
    begin
        Held.Get(Held."Object Type"::Table, Database::"NCS Cds Thing");
    end;

    procedure ObjCaption(): Text
    begin
        exit(Held."Object Caption");
    end;

    procedure Subtype(): Text
    begin
        exit(Held."Object Subtype");
    end;
}
