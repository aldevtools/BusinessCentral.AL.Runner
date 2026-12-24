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

codeunit 50920 "NIO Subtype Tests"
{
    Subtype = Test;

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
        Obj.SetRange("Object ID", Database::"NIO Cds Thing");
        Obj.SetRange("Object Subtype", 'CRM');
        if Obj.Count() <> 2 then
            Error('count %1', Obj.Count());
    end;

    [Test]
    procedure Cds_CountByName()
    var
        Obj: Record AllObjWithCaption;
    begin
        Obj.SetRange("Object ID", Database::"NIO Cds Thing");
        if Obj.Count() <> 2 then
            Error('count %1', Obj.Count());
    end;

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
}
