// Neighbors of "Name" (5) of AllObj and AllObjWithCaption, a column of BC 29: every object type of both tables, and the ways
// to read the column. The refused ones stand in a codeunit of their own.
table 50100 "AN Row"
{
    Caption = 'AN Row Caption';
    fields
    {
        field(1; Id; Integer) { }
        field(2; "Obj Id"; Integer) { }
        field(3; "Table Name"; Text[100]) { FieldClass = FlowField; CalcFormula = lookup(AllObj.Name where("Object Type" = const(Table), "Object ID" = field("Obj Id"))); }
        field(4; "Codeunit Name"; Text[100]) { FieldClass = FlowField; CalcFormula = lookup(AllObj.Name where("Object Type" = const(Codeunit), "Object ID" = field("Obj Id"))); }
    }
    keys { key(PK; Id) { } }
}
table 50101 "AN Temp Table" { TableType = Temporary; fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
table 50102 "AN Removed Table" { ObsoleteState = Removed; fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
page 50100 "AN Page" { Caption = 'AN Page Caption'; SourceTable = "AN Row"; layout { area(Content) { field(Id; Rec.Id) { } } } }
page 50102 "AN List"
{
    PageType = List;
    SourceTable = AllObjWithCaption;
    layout { area(Content) { repeater(R) { field("Object ID"; Rec."Object ID") { } field(Name; Rec.Name) { } } } }
}
report 50100 "AN Report" { Caption = 'AN Report Caption'; ProcessingOnly = true; dataset { dataitem(R; "AN Row") { } } }
codeunit 50100 "AN Codeunit" { }
xmlport 50100 "AN XmlPort" { schema { textelement(Root) { } } }
query 50100 "AN Query" { elements { dataitem(R; "AN Row") { column(Id; Id) { } } } }
enum 50100 "AN Enum" { Extensible = true; value(0; A) { } }
permissionset 50100 "AN PermSet" { Permissions = tabledata "AN Row" = R; }
tableextension 50101 "AN Row Ext" extends "AN Dep Row" { fields { } }
pageextension 50101 "AN Page Ext" extends "AN Dep Page" { }
enumextension 50101 "AN Enum Ext" extends "AN Dep Enum" { value(50101; B) { } }
reportextension 50101 "AN Report Ext" extends "AN Dep Report" { }
permissionsetextension 50101 "AN PermSet Ext" extends "AN Dep PermSet" { }

codeunit 50120 "AN Kept"
{
    Subtype = Test;

    [Test]
    procedure WrittenIntoATemporaryRecord()
    var
        Tmp: Record AllObj temporary;
    begin
        Tmp."Object Type" := Tmp."Object Type"::Enum;
        Tmp."Object ID" := 1;
        Tmp.Name := 'Own';
        Tmp.Insert();
        Tmp.FindFirst();
        if Tmp.Name <> 'Own' then Error('%1', Tmp.Name);
    end;

    [Test]
    procedure ObjectNameOfAnUnmeasuredType()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::Enum, 50100);
        if O."Object Name" <> 'AN Enum' then Error('%1', O."Object Name");
    end;

    [Test]
    procedure CopyOfAnUnmeasuredTypeWithoutARead()
    var
        O: Record AllObj;
        Tmp: Record AllObj temporary;
    begin
        O.Get(O."Object Type"::Enum, 50100);
        Tmp := O;
        Tmp.Insert();
        if Tmp.Count() <> 1 then Error('no row');
    end;

    [Test]
    procedure CountOfAllTypes()
    var
        O: Record AllObj;
    begin
        O.SetRange("Object ID", 50100);
        if O.Count() <> 9 then Error('%1', O.Count());
    end;
}

codeunit 50121 "AN Served"
{
    Subtype = Test;

    [Test]
    procedure AllObj_TableData()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::TableData, 50100);
        if O.Name <> 'AN Row' then Error('%1', O.Name);
    end;

    [Test]
    procedure AllObj_Table()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::Table, 50100);
        if O.Name <> 'AN Row' then Error('%1', O.Name);
    end;

    [Test]
    procedure Caption_TableData()
    var
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::TableData, 50100);
        if O.Name <> 'AN Row' then Error('%1', O.Name);
    end;

    [Test]
    procedure Caption_Table()
    var
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::Table, 50100);
        if O.Name <> 'AN Row' then Error('%1', O.Name);
    end;

    [Test]
    procedure Caption_Report()
    var
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::Report, 50100);
        if O.Name <> 'AN Report' then Error('%1', O.Name);
    end;

    [Test]
    procedure Caption_Codeunit()
    var
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::Codeunit, 50100);
        if O.Name <> 'AN Codeunit' then Error('%1', O.Name);
    end;

    [Test]
    procedure Caption_XMLport()
    var
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::XMLport, 50100);
        if O.Name <> 'AN XmlPort' then Error('%1', O.Name);
    end;

    [Test]
    procedure Caption_Page()
    var
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::Page, 50100);
        if O.Name <> 'AN Page' then Error('%1', O.Name);
    end;

    [Test]
    procedure Caption_Query()
    var
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::Query, 50100);
        if O.Name <> 'AN Query' then Error('%1', O.Name);
    end;

    [Test]
    procedure TemporaryTable()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::Table, 50101);
        if O.Name <> 'AN Temp Table' then Error('%1', O.Name);
    end;

    [Test]
    procedure DependencyTable()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::Table, 50110);
        if O.Name <> 'AN Dep Row' then Error('%1', O.Name);
    end;

    [Test]
    procedure ThroughRecordRef()
    var
        O: Record AllObj;
        R: RecordRef;
    begin
        O.Get(O."Object Type"::Table, 50100);
        R.GetTable(O);
        if Format(R.Field(5).Value) <> 'AN Row' then Error('%1', R.Field(5).Value);
    end;

    [Test]
    procedure FilterOnCaptionNameOfOneType()
    var
        O: Record AllObjWithCaption;
    begin
        O.SetRange("Object Type", O."Object Type"::Page);
        O.SetFilter(Name, 'AN P*');
        O.FindFirst();
        if (O."Object ID" <> 50100) or (O.Count() <> 1) then Error('%1', O."Object ID");
    end;

    [Test]
    procedure FilterOnNameAndIdOfATable()
    var
        O: Record AllObj;
    begin
        O.SetRange("Object Type", O."Object Type"::Table);
        O.SetRange("Object ID", 50100);
        O.SetRange(Name, 'AN Row');
        if O.Count() <> 1 then Error('%1', O.Count());
    end;

    [Test]
    procedure LookupFlowFieldOfATable()
    var
        R: Record "AN Row";
    begin
        R."Obj Id" := 50100;
        R.CalcFields("Table Name");
        if R."Table Name" <> 'AN Row' then Error('%1', R."Table Name");
    end;

    [Test]
    procedure CopyIntoATemporaryRecord()
    var
        O: Record AllObj;
        Tmp: Record AllObj temporary;
    begin
        O.Get(O."Object Type"::Table, 50100);
        Tmp := O;
        Tmp.Insert();
        Tmp.Reset();
        Tmp.SetRange(Name, 'AN Row');
        if Tmp.Count() <> 1 then Error('no row');
    end;

    [Test]
    procedure OnAPage()
    var
        P: TestPage "AN List";
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::Page, 50100);
        P.OpenView();
        P.GoToRecord(O);
        if P.Name.Value <> 'AN Page' then Error('%1', P.Name.Value);
    end;
}

codeunit 50122 "AN Unmeasured"
{
    Subtype = Test;

    [Test]
    procedure AllObj_Report()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::Report, 50100);
        if O.Name <> 'AN Report' then Error('%1', O.Name);
    end;

    [Test]
    procedure AllObj_Codeunit()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::Codeunit, 50100);
        if O.Name <> 'AN Codeunit' then Error('%1', O.Name);
    end;

    [Test]
    procedure AllObj_XMLport()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::XMLport, 50100);
        if O.Name <> 'AN XmlPort' then Error('%1', O.Name);
    end;

    [Test]
    procedure AllObj_Page()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::Page, 50100);
        if O.Name <> 'AN Page' then Error('%1', O.Name);
    end;

    [Test]
    procedure AllObj_Query()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::Query, 50100);
        if O.Name <> 'AN Query' then Error('%1', O.Name);
    end;

    [Test]
    procedure AllObj_PageExtension()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::PageExtension, 50101);
        if O.Name <> 'AN Page Ext' then Error('%1', O.Name);
    end;

    [Test]
    procedure AllObj_TableExtension()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::TableExtension, 50101);
        if O.Name <> 'AN Row Ext' then Error('%1', O.Name);
    end;

    [Test]
    procedure AllObj_Enum()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::Enum, 50100);
        if O.Name <> 'AN Enum' then Error('%1', O.Name);
    end;

    [Test]
    procedure AllObj_EnumExtension()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::EnumExtension, 50101);
        if O.Name <> 'AN Enum Ext' then Error('%1', O.Name);
    end;

    [Test]
    procedure AllObj_PermissionSet()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::PermissionSet, 50100);
        if O.Name <> 'AN PermSet' then Error('%1', O.Name);
    end;

    [Test]
    procedure AllObj_PermissionSetExtension()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::PermissionSetExtension, 50101);
        if O.Name <> 'AN PermSet Ext' then Error('%1', O.Name);
    end;

    [Test]
    procedure AllObj_ReportExtension()
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::ReportExtension, 50101);
        if O.Name <> 'AN Report Ext' then Error('%1', O.Name);
    end;

    [Test]
    procedure Caption_PageExtension()
    var
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::PageExtension, 50101);
        if O.Name <> 'AN Page Ext' then Error('%1', O.Name);
    end;

    [Test]
    procedure Caption_TableExtension()
    var
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::TableExtension, 50101);
        if O.Name <> 'AN Row Ext' then Error('%1', O.Name);
    end;

    [Test]
    procedure Caption_Enum()
    var
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::Enum, 50100);
        if O.Name <> 'AN Enum' then Error('%1', O.Name);
    end;

    [Test]
    procedure Caption_EnumExtension()
    var
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::EnumExtension, 50101);
        if O.Name <> 'AN Enum Ext' then Error('%1', O.Name);
    end;

    [Test]
    procedure Caption_PermissionSet()
    var
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::PermissionSet, 50100);
        if O.Name <> 'AN PermSet' then Error('%1', O.Name);
    end;

    [Test]
    procedure Caption_PermissionSetExtension()
    var
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::PermissionSetExtension, 50101);
        if O.Name <> 'AN PermSet Ext' then Error('%1', O.Name);
    end;

    [Test]
    procedure Caption_ReportExtension()
    var
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::ReportExtension, 50101);
        if O.Name <> 'AN Report Ext' then Error('%1', O.Name);
    end;

    [Test]
    procedure FilterOnNameOfOneType()
    var
        O: Record AllObj;
    begin
        O.SetRange("Object Type", O."Object Type"::Table);
        O.SetRange(Name, 'AN Row');
        O.FindFirst();
        if (O."Object ID" <> 50100) or (O.Count() <> 1) then Error('%1', O."Object ID");
    end;

    [Test]
    procedure RemovedTable()
    var
        O: Record AllObj;
    begin
        if O.Get(O."Object Type"::Table, 50102) then
            Error('%1', O.Name);
    end;

    [Test]
    procedure FilterOnNameOfAllTypes()
    var
        O: Record AllObj;
    begin
        O.SetRange(Name, 'AN Row');
        if O.Count() <> 2 then Error('%1', O.Count());
    end;

    [Test]
    procedure LookupFlowFieldOfACodeunit()
    var
        R: Record "AN Row";
    begin
        R."Obj Id" := 50100;
        R.CalcFields("Codeunit Name");
        if R."Codeunit Name" <> 'AN Codeunit' then Error('%1', R."Codeunit Name");
    end;

    [Test]
    procedure ThroughRecordRefOfAnUnmeasuredType()
    var
        O: Record AllObj;
        R: RecordRef;
    begin
        O.Get(O."Object Type"::Enum, 50100);
        R.GetTable(O);
        if Format(R.Field(5).Value) <> 'AN Enum' then Error('%1', R.Field(5).Value);
    end;
}
