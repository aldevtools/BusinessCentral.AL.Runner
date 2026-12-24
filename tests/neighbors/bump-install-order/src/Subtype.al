table 50920 "NIO Cds Thing"
{
    TableType = CDS;
    ExternalName = 'nio_50920';
    fields { field(1; Id; Guid) { ExternalName = 'nio_50920id'; } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50921 "NIO Crm Thing"
{
    TableType = CRM;
    ExternalName = 'nio_50921';
    fields { field(1; Id; Guid) { ExternalName = 'nio_50921id'; } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50922 "NIO Cds Lookup"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; "Table ID"; Integer) { }
        field(3; "Looked Up"; Text[30])
        {
            FieldClass = FlowField;
            CalcFormula = lookup(AllObjWithCaption."Object Subtype" where("Object Type" = const(Table), "Object ID" = field("Table ID")));
        }
        field(4; "Largest"; Text[30])
        {
            FieldClass = FlowField;
            CalcFormula = max(AllObjWithCaption."Object Subtype" where("Object Type" = const(Table), "Object ID" = field("Table ID")));
        }
    }

    keys { key(PK; "No.") { Clustered = true; } }
}

query 50920 "NIO Subtype Query"
{
    elements
    {
        dataitem(Obj; AllObjWithCaption)
        {
            filter(TypeFilter; "Object Type") { }
            filter(IdFilter; "Object ID") { }
            column(Subtype; "Object Subtype") { }
        }
    }
}

report 50920 "NIO Subtype Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Obj; AllObjWithCaption)
        {
            DataItemTableView = where("Object Type" = const(Table), "Object Name" = const('NIO Cds Thing'));

            trigger OnAfterGetRecord()
            begin
                if "Object Subtype" <> 'CRM' then
                    Error('subtype %1', "Object Subtype");
            end;
        }
    }
}

page 50920 "NIO Subtype Page"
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

codeunit 50920 "NIO Subtype Tests"
{
    Subtype = Test;

    [Test]
    procedure Crm_GetReadsSubtype()
    var
        Obj: Record AllObjWithCaption;
    begin
        Obj.Get(Obj."Object Type"::Table, Database::"NIO Crm Thing");
        if Obj."Object Subtype" <> 'CRM' then
            Error('subtype %1', Obj."Object Subtype");
    end;

    [Test]
    procedure Normal_GetReadsSubtype()
    var
        Obj: Record AllObjWithCaption;
    begin
        Obj.Get(Obj."Object Type"::Table, Database::"NIO Names");
        if Obj."Object Subtype" <> 'Normal' then
            Error('subtype %1', Obj."Object Subtype");
    end;

    [Test]
    procedure Cds_CountByName()
    var
        Obj: Record AllObjWithCaption;
    begin
        Obj.SetRange("Object Name", 'NIO Cds Thing');
        if Obj.Count() <> 2 then
            Error('count %1', Obj.Count());
    end;

    [Test]
    procedure Cds_GetReadsSubtype()
    var
        Obj: Record AllObjWithCaption;
    begin
        Obj.Get(Obj."Object Type"::Table, Database::"NIO Cds Thing");
        if Obj."Object Subtype" <> 'CRM' then
            Error('subtype %1', Obj."Object Subtype");
    end;

    [Test]
    procedure Cds_TableDataRow()
    var
        Obj: Record AllObjWithCaption;
    begin
        Obj.Get(Obj."Object Type"::TableData, Database::"NIO Cds Thing");
        if Obj."Object Subtype" <> 'CRM' then
            Error('subtype %1', Obj."Object Subtype");
    end;

    [Test]
    procedure Cds_RecordRefReadsSubtype()
    var
        Obj: Record AllObjWithCaption;
        Ref: RecordRef;
    begin
        Ref.Open(Database::AllObjWithCaption);
        Ref.Field(Obj.FieldNo("Object Type")).SetRange(Obj."Object Type"::Table);
        Ref.Field(Obj.FieldNo("Object ID")).SetRange(Database::"NIO Cds Thing");
        Ref.FindFirst();
        if Format(Ref.Field(Obj.FieldNo("Object Subtype")).Value()) <> 'CRM' then
            Error('subtype');
    end;

    [Test]
    procedure Cds_FilterOnSubtypeCount()
    var
        Obj: Record AllObjWithCaption;
    begin
        Obj.SetRange("Object Name", 'NIO Cds Thing');
        Obj.SetRange("Object Subtype", 'CRM');
        if Obj.Count() <> 2 then
            Error('count %1', Obj.Count());
    end;

    [Test]
    procedure Cds_LookupFlowFieldReadsSubtype()
    var
        Row: Record "NIO Cds Lookup";
    begin
        Row."Table ID" := Database::"NIO Cds Thing";
        Row.CalcFields("Looked Up");
        if Row."Looked Up" <> 'CRM' then
            Error('subtype %1', Row."Looked Up");
    end;

    [Test]
    procedure Cds_MaxFlowFieldReadsSubtype()
    var
        Row: Record "NIO Cds Lookup";
    begin
        Row."Table ID" := Database::"NIO Cds Thing";
        Row.CalcFields(Largest);
        if Row.Largest <> 'CRM' then
            Error('subtype %1', Row.Largest);
    end;

    [Test]
    procedure Crm_LookupFlowFieldReadsSubtype()
    var
        Row: Record "NIO Cds Lookup";
    begin
        Row."Table ID" := Database::"NIO Crm Thing";
        Row.CalcFields("Looked Up");
        if Row."Looked Up" <> 'CRM' then
            Error('subtype %1', Row."Looked Up");
    end;

    [Test]
    procedure Cds_QueryColumnReadsSubtype()
    var
        Subtype: Query "NIO Subtype Query";
    begin
        Subtype.SetRange(TypeFilter, 1);
        Subtype.SetRange(IdFilter, Database::"NIO Cds Thing");
        Subtype.Open();
        Subtype.Read();
        if Subtype.Subtype <> 'CRM' then
            Error('subtype %1', Subtype.Subtype);
    end;

    [Test]
    procedure Crm_QueryColumnReadsSubtype()
    var
        Subtype: Query "NIO Subtype Query";
    begin
        Subtype.SetRange(TypeFilter, 1);
        Subtype.SetRange(IdFilter, Database::"NIO Crm Thing");
        Subtype.Open();
        Subtype.Read();
        if Subtype.Subtype <> 'CRM' then
            Error('subtype %1', Subtype.Subtype);
    end;

    [Test]
    procedure Cds_ReportDataItemReadsSubtype()
    begin
        Report.Run(Report::"NIO Subtype Report");
    end;

    [Test]
    procedure Cds_TestPageReadsSubtype()
    var
        Obj: Record AllObjWithCaption;
        SubtypePage: TestPage "NIO Subtype Page";
    begin
        SubtypePage.OpenView();
        SubtypePage.Filter.SetFilter("Object Type", Format(Obj."Object Type"::Table));
        SubtypePage.Filter.SetFilter("Object ID", Format(Database::"NIO Cds Thing", 0, 9));
        SubtypePage.First();
        if SubtypePage.Subtype.Value() <> 'CRM' then
            Error('subtype %1', SubtypePage.Subtype.Value());
    end;
}
