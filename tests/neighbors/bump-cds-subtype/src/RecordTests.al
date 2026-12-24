// A record that holds the row of a CDS table: a test that never reads Object Subtype stays a clean pass, and the mark goes
// with the value into every copy.
codeunit 50920 "NCS Record Tests"
{
    Subtype = Test;

    var
        Shared: Record AllObjWithCaption;
        Keeper: Codeunit "NCS Keeper";

    local procedure GetCds(var Obj: Record AllObjWithCaption)
    begin
        Obj.Get(Obj."Object Type"::Table, Database::"NCS Cds Thing");
    end;

    local procedure IsCrm(Subtype: Text)
    begin
        if Subtype <> 'CRM' then
            Error('subtype %1', Subtype);
    end;

    // Never reads the subtype: clean, as on main.

    [Test]
    procedure Clean_GetReadsCaption()
    var
        Obj: Record AllObjWithCaption;
    begin
        GetCds(Obj);
        if Obj."Object Caption" <> 'NCS Cds Caption' then
            Error('caption %1', Obj."Object Caption");
    end;

    [Test]
    procedure Clean_LoopReadsId()
    var
        Obj: Record AllObjWithCaption;
        Seen: Boolean;
    begin
        Obj.SetRange("Object Type", Obj."Object Type"::Table);
        Obj.SetRange("Object ID", Database::"NCS Cds Thing", Database::"NCS Driver");
        Obj.FindSet();
        repeat
            Seen := Seen or (Obj."Object ID" = Database::"NCS Cds Thing");
        until Obj.Next() = 0;
        if not Seen then
            Error('no row');
    end;

    [Test]
    procedure Clean_SetLoadFieldsCaption()
    var
        Obj: Record AllObjWithCaption;
    begin
        Obj.SetLoadFields("Object Caption");
        GetCds(Obj);
        if Obj."Object Caption" <> 'NCS Cds Caption' then
            Error('caption %1', Obj."Object Caption");
    end;

    [Test]
    procedure Clean_RecordRefReadsCaption()
    var
        Obj: Record AllObjWithCaption;
        Ref: RecordRef;
    begin
        GetCds(Obj);
        Ref.GetTable(Obj);
        if Format(Ref.Field(Obj.FieldNo("Object Caption")).Value()) <> 'NCS Cds Caption' then
            Error('caption');
    end;

    [Test]
    procedure Clean_PageWithoutSubtype()
    var
        Obj: Record AllObjWithCaption;
        CaptionPage: TestPage "NCS Caption Page";
    begin
        CaptionPage.OpenView();
        CaptionPage.Filter.SetFilter("Object Type", Format(Obj."Object Type"::Table));
        CaptionPage.Filter.SetFilter("Object ID", Format(Database::"NCS Cds Thing", 0, 9));
        CaptionPage.First();
        if CaptionPage.ObjCaption.Value() <> 'NCS Cds Caption' then
            Error('caption %1', CaptionPage.ObjCaption.Value());
    end;

    [Test]
    procedure Clean_CountByName()
    var
        Obj: Record AllObjWithCaption;
    begin
        Obj.SetRange("Object Name", 'NCS Cds Thing');
        if Obj.Count() <> 2 then
            Error('count %1', Obj.Count());
    end;

    [Test]
    procedure Clean_TempCopyReadsCaption()
    var
        Obj: Record AllObjWithCaption;
        TempObj: Record AllObjWithCaption temporary;
    begin
        GetCds(Obj);
        TempObj := Obj;
        TempObj.Insert();
        TempObj.FindFirst();
        if TempObj."Object Caption" <> 'NCS Cds Caption' then
            Error('caption %1', TempObj."Object Caption");
    end;

    [Test]
    procedure Clean_LookupFlowFieldCaption()
    var
        Row: Record "NCS Driver";
    begin
        Row."Table ID" := Database::"NCS Cds Thing";
        Row.CalcFields("Caption Of");
        if Row."Caption Of" <> 'NCS Cds Caption' then
            Error('caption %1', Row."Caption Of");
    end;

    [Test]
    procedure Clean_AlWritesSubtype()
    var
        Obj: Record AllObjWithCaption;
    begin
        GetCds(Obj);
        Obj."Object Subtype" := 'Mine';
        if Obj."Object Subtype" <> 'Mine' then
            Error('subtype %1', Obj."Object Subtype");
    end;

    [Test]
    procedure Clean_CrmTable()
    var
        Obj: Record AllObjWithCaption;
    begin
        Obj.Get(Obj."Object Type"::Table, Database::"NCS Crm Thing");
        IsCrm(Obj."Object Subtype");
    end;

    [Test]
    procedure Clean_NormalTable()
    var
        Obj: Record AllObjWithCaption;
    begin
        Obj.Get(Obj."Object Type"::Table, Database::"NCS Driver");
        if Obj."Object Subtype" <> 'Normal' then
            Error('subtype %1', Obj."Object Subtype");
    end;

    [Test]
    procedure Clean_TempAlWroteCrm()
    var
        TempObj: Record AllObjWithCaption temporary;
    begin
        TempObj."Object Type" := TempObj."Object Type"::Table;
        TempObj."Object ID" := Database::"NCS Cds Thing";
        TempObj."Object Subtype" := 'CRM';
        TempObj.Insert();
        TempObj.FindFirst();
        IsCrm(TempObj."Object Subtype");
    end;

    // Reads the subtype: flagged.

    [Test]
    procedure Cds_GetReadsSubtype()
    var
        Obj: Record AllObjWithCaption;
    begin
        GetCds(Obj);
        IsCrm(Obj."Object Subtype");
    end;

    [Test]
    procedure Cds_TableDataRow()
    var
        Obj: Record AllObjWithCaption;
    begin
        Obj.Get(Obj."Object Type"::TableData, Database::"NCS Cds Thing");
        IsCrm(Obj."Object Subtype");
    end;

    [Test]
    procedure Cds_LoopReadsSubtype()
    var
        Obj: Record AllObjWithCaption;
        Found: Text;
    begin
        Obj.SetRange("Object Type", Obj."Object Type"::Table);
        Obj.SetRange("Object ID", Database::"NCS Cds Thing", Database::"NCS Driver");
        Obj.FindSet();
        repeat
            Found += Obj."Object Subtype" + ' ';
        until Obj.Next() = 0;
        if Found <> 'CRM CRM Normal ' then
            Error('subtypes %1', Found);
    end;

    [Test]
    procedure Cds_RecordRefReadsSubtype()
    var
        Obj: Record AllObjWithCaption;
        Ref: RecordRef;
    begin
        Ref.Open(Database::AllObjWithCaption);
        Ref.Field(Obj.FieldNo("Object Type")).SetRange(Obj."Object Type"::Table);
        Ref.Field(Obj.FieldNo("Object ID")).SetRange(Database::"NCS Cds Thing");
        Ref.FindFirst();
        IsCrm(Format(Ref.Field(Obj.FieldNo("Object Subtype")).Value()));
    end;

    [Test]
    procedure Cds_FilterOnSubtypeCount()
    var
        Obj: Record AllObjWithCaption;
    begin
        Obj.SetRange("Object Name", 'NCS Cds Thing');
        Obj.SetRange("Object Subtype", 'CRM');
        if Obj.Count() <> 2 then
            Error('count %1', Obj.Count());
    end;

    [Test]
    procedure Cds_TempCopyReadsSubtype()
    var
        Obj: Record AllObjWithCaption;
        TempObj: Record AllObjWithCaption temporary;
    begin
        GetCds(Obj);
        TempObj := Obj;
        TempObj.Insert();
        Clear(TempObj);
        TempObj.FindFirst();
        IsCrm(TempObj."Object Subtype");
    end;

    [Test]
    procedure Cds_TempFilterOnSubtype()
    var
        Obj: Record AllObjWithCaption;
        TempObj: Record AllObjWithCaption temporary;
    begin
        GetCds(Obj);
        TempObj := Obj;
        TempObj.Insert();
        TempObj.SetRange("Object Subtype", 'CRM');
        if TempObj.Count() <> 1 then
            Error('count %1', TempObj.Count());
    end;

    [Test]
    procedure Cds_TransferFieldsSameTable()
    var
        Obj: Record AllObjWithCaption;
        TempObj: Record AllObjWithCaption temporary;
    begin
        GetCds(Obj);
        TempObj.TransferFields(Obj);
        TempObj.Insert();
        TempObj.FindFirst();
        IsCrm(TempObj."Object Subtype");
    end;

    [Test]
    procedure Cds_TransferFieldsOtherTable()
    var
        Obj: Record AllObjWithCaption;
        Same: Record "NCS Same Shape";
    begin
        GetCds(Obj);
        Same.TransferFields(Obj);
        IsCrm(Same."Object Subtype");
    end;

    [Test]
    procedure Cds_ReportDataItemReadsSubtype()
    begin
        Report.Run(Report::"NCS Subtype Report");
    end;

    [Test]
    procedure Cds_TestPageReadsSubtype()
    var
        Obj: Record AllObjWithCaption;
        SubtypePage: TestPage "NCS Subtype Page";
    begin
        SubtypePage.OpenView();
        SubtypePage.Filter.SetFilter("Object Type", Format(Obj."Object Type"::Table));
        SubtypePage.Filter.SetFilter("Object ID", Format(Database::"NCS Cds Thing", 0, 9));
        SubtypePage.First();
        IsCrm(SubtypePage.Subtype.Value());
    end;

    [Test]
    procedure Cds_PageActionReadsSubtype()
    var
        Obj: Record AllObjWithCaption;
        CaptionPage: TestPage "NCS Caption Page";
    begin
        CaptionPage.OpenView();
        CaptionPage.Filter.SetFilter("Object Type", Format(Obj."Object Type"::Table));
        CaptionPage.Filter.SetFilter("Object ID", Format(Database::"NCS Cds Thing", 0, 9));
        CaptionPage.First();
        CaptionPage.ReadSubtype.Invoke();
    end;

    [Test]
    procedure Cds_LookupFlowFieldReadsSubtype()
    var
        Row: Record "NCS Driver";
    begin
        Row."Table ID" := Database::"NCS Cds Thing";
        Row.CalcFields("Looked Up");
        IsCrm(Row."Looked Up");
    end;

    [Test]
    procedure Cds_MaxFlowFieldReadsSubtype()
    var
        Row: Record "NCS Driver";
    begin
        Row."Table ID" := Database::"NCS Cds Thing";
        Row.CalcFields(Largest);
        IsCrm(Row.Largest);
    end;

    // One test loads the row, a later one reads it: the mark goes with the value, not with the test that loaded it.

    [Test]
    procedure Pair1_LoadsGlobal()
    begin
        GetCds(Shared);
        Keeper.Load();
        if Shared."Object Caption" <> 'NCS Cds Caption' then
            Error('caption %1', Shared."Object Caption");
    end;

    [Test]
    procedure Pair2_ReadsGlobalCaption()
    begin
        if Shared."Object Caption" <> 'NCS Cds Caption' then
            Error('caption %1', Shared."Object Caption");
    end;

    [Test]
    procedure Pair3_ReadsGlobalSubtype()
    begin
        IsCrm(Shared."Object Subtype");
    end;

    [Test]
    procedure Pair4_ReadsKeeperCaption()
    begin
        if Keeper.ObjCaption() <> 'NCS Cds Caption' then
            Error('caption %1', Keeper.ObjCaption());
    end;

    [Test]
    procedure Pair5_ReadsKeeperSubtype()
    begin
        IsCrm(Keeper.Subtype());
    end;
}
