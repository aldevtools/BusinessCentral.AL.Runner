// Neighbors of al-runner issue 10886: the order of RecordRef.FieldIndex on a table of an app. The answers are those of corpus PRs 2321
// (FieldIndexKeyOrder.al) and 2336 (FieldIndexFolders.al); a table with extensions of two apps keeps the order by number.
codeunit 50860 "NFI Tests"
{
    Subtype = Test;

    var
        GlobalHolder: Variant;
        CalleeRan: Boolean;

    local procedure CheckOrder(var RR: RecordRef; Expected: Text)
    var
        Numbers: Text;
        I: Integer;
    begin
        for I := 1 to RR.FieldCount() do begin
            if I > 1 then
                Numbers += ',';
            Numbers += Format(RR.FieldIndex(I).Number(), 0, 9);
        end;
        if Numbers <> Expected then
            Error('expected %1 but was %2', Expected, Numbers);
    end;

    [Test]
    procedure Order_KeyLast()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Key Last");
        CheckOrder(RR, '3,1,2');
    end;

    // A TableType changes nothing (corpus PR 2415).
    [Test]
    procedure Order_TableTypeTemporary()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Table Type Temp", true);
        CheckOrder(RR, '3,1,2');
    end;

    [Test]
    procedure Order_TableTypeCrm()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Table Type CRM", true);
        CheckOrder(RR, '2,3,1');
    end;

    // An extension that adds no field, on a table of these types, changes nothing (corpus PR 2479).
    [Test]
    procedure Order_TemporaryWithProcedureExtension()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Temp Procedure", true);
        CheckOrder(RR, '3,1,2');
    end;

    [Test]
    procedure Order_CrmWithProcedureExtension()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI CRM Procedure", true);
        CheckOrder(RR, '2,3,1');
    end;

    [Test]
    procedure Order_TwoKeys()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Two Keys");
        CheckOrder(RR, '4,2,1,3');
    end;

    [Test]
    procedure Order_DeclaredOrder()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Declared");
        CheckOrder(RR, '3,5,1,2');
    end;

    // The order by number either way.
    [Test]
    procedure Order_KeyFirst()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Key First");
        CheckOrder(RR, '1,2,3');
    end;

    // The FlowFilters and the FlowFields keep the declared order too (Order_FlowDeclared of corpus PR 2321).
    [Test]
    procedure Order_FlowDeclaredOutOfOrder()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Flow");
        CheckOrder(RR, '1,6,4,2,5,3');
    end;

    // So do the fields of a table extension (Order_ExtensionDeclared).
    [Test]
    procedure Order_ExtensionDeclaredOutOfOrder()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Extended");
        CheckOrder(RR, '1,50870,50868,50867');
    end;

    // The table and its extension are in two apps (Order_ExtensionOfOtherApp).
    [Test]
    procedure Order_ExtensionOfOtherApp()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Base One Ext");
        CheckOrder(RR, '3,5,1,50872,50871');
    end;

    // Two extensions, of two apps, keep the order by number: no cell has that.
    [Test]
    procedure Order_ExtensionsOfTwoApps()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Base Two Exts");
        CheckOrder(RR, '1,3,5,50851,50852,50873,50874');
    end;

    // Three extensions of one app, in two files: by file, then by the place in it (Order_ThreeExtensions and Order_ThreeFiles).
    [Test]
    procedure Order_SeveralExtensions()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Several");
        CheckOrder(RR, '1,50882,50881,50880');
    end;

    // By the path of the file, upper and lower case alike (Order_Folders and Order_FileCase of corpus PR 2336).
    [Test]
    procedure Order_FoldersAndCase()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Files");
        CheckOrder(RR, '1,50886,50884,50885');
    end;

    // The path as one string by the codes of its characters, letters as capitals (Order_Characters and Order_PathParts of corpus PR 2336).
    [Test]
    procedure Order_FileNames()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Names");
        CheckOrder(RR, '1,50895,50893,50894,50892,50891');
    end;

    // An extension adds FlowFilters and FlowFields (Order_ExtensionFlow).
    [Test]
    procedure Order_ExtensionFlow()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Ext Flow");
        CheckOrder(RR, '1,4,50875,50878,50876,50879,50877');
    end;

    // A key that an extension adds is not the primary key.
    [Test]
    procedure Order_ExtensionKey()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Ext Key");
        CheckOrder(RR, '3,1,2,50880');
    end;

    [Test]
    procedure Order_Temporary()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Declared", true);
        CheckOrder(RR, '3,5,1,2');
    end;

    [Test]
    procedure Order_GetTable_Variant()
    var
        Row: Record "NFI Declared";
        RR: RecordRef;
        Any: Variant;
    begin
        Any := Row;
        RR.GetTable(Any);
        CheckOrder(RR, '3,5,1,2');
    end;

    // Two extensions of this app on a table of another app: no cell has that shape, so main's order by number, without a mark (al-runner
    // pull request 10899, review round 1, HIGH 1). By file it would be 3, 5, 1, 50897, 50896.
    [Test]
    procedure Order_OtherAppTwoExtensions()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Dep Two Own");
        CheckOrder(RR, '1,3,5,50896,50897');
    end;

    // A row is filled through FieldIndex and read through the names.
    [Test]
    procedure Write_ThroughTheIndex()
    var
        Row: Record "NFI Declared";
        RR: RecordRef;
        FR: FieldRef;
        I: Integer;
    begin
        RR.Open(Database::"NFI Declared");
        for I := 1 to RR.FieldCount() do begin
            FR := RR.FieldIndex(I);
            FR.Value := I;
        end;
        RR.Insert();
        Row.Get(1);
        if (Row.E <> 2) or (Row.A <> 3) or (Row.B <> 4) then
            Error('was %1 %2 %3', Row.E, Row.A, Row.B);
    end;

    // The system fields follow the last field.
    [Test]
    procedure Index_PastTheCount()
    var
        RR: RecordRef;
    begin
        RR.Open(Database::"NFI Declared");
        if RR.FieldIndex(RR.FieldCount() + 1).Number() <> 2000000000 then
            Error('was %1', RR.FieldIndex(RR.FieldCount() + 1).Number());
    end;

    // RecordRef.GetTable of a record of the CRM table (corpus PR 2479): a plain record needs the default table connection.
    [Test]
    procedure GetTable_CrmNoConnection()
    begin
        DropConnection();
        CheckNoConnection(false);
    end;

    [Test]
    procedure GetTable_CrmNoConnectionVariant()
    begin
        DropConnection();
        CheckNoConnection(true);
    end;

    // The assignment to the Variant raises, before any GetTable.
    [Test]
    procedure Assign_CrmNoConnectionVariant()
    var
        Holder: Variant;
    begin
        DropConnection();
        ClearLastError();
        if TryAssign(Holder) then
            Error('the assignment ran');
        if GetLastErrorCode() <> 'Argument' then
            Error('was %1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure Assign_CrmNoConnectionGlobalVariant()
    var
        Row: Record "NFI Table Type CRM";
    begin
        DropConnection();
        ClearLastError();
        asserterror GlobalHolder := Row;
        CheckMustRegister();
    end;

    // The error comes before the procedure runs.
    [Test]
    procedure Pass_CrmNoConnectionByValueVariant()
    var
        Row: Record "NFI Table Type CRM";
    begin
        DropConnection();
        CalleeRan := false;
        ClearLastError();
        asserterror TakeByValue(Row);
        CheckMustRegister();
        if CalleeRan then
            Error('the procedure ran');
    end;

    // The Variant took the record while the connection was there.
    [Test]
    procedure GetTable_CrmVariantAfterUnregister()
    var
        Row: Record "NFI Table Type CRM";
        Holder: Variant;
        RR: RecordRef;
    begin
        DropConnection();
        RegisterTableConnection(TableConnectionType::CRM, 'NFI', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'NFI');
        Holder := Row;
        DropConnection();
        ClearLastError();
        asserterror RR.GetTable(Holder);
        CheckMustRegister();
    end;

    // Not measured: a Variant that holds the record already is handed on as on main.
    [Test]
    procedure Pass_CrmVariantAfterUnregister()
    var
        Row: Record "NFI Table Type CRM";
        Holder: Variant;
    begin
        DropConnection();
        RegisterTableConnection(TableConnectionType::CRM, 'NFI', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'NFI');
        Holder := Row;
        DropConnection();
        CalleeRan := false;
        TakeByValue(Holder);
        if not CalleeRan then
            Error('the procedure did not run');
    end;

    // Not measured either: the same Variant assigned on, or handed to a `var` parameter, and a by-value parameter as the target.
    [Test]
    procedure Assign_CrmVariantAfterUnregister()
    var
        Holder: Variant;
        Second: Variant;
    begin
        FillThenUnregister(Holder);
        Second := Holder;
        GlobalHolder := Holder;
        if not (Second.IsRecord() and GlobalHolder.IsRecord()) then
            Error('a Variant is empty');
    end;

    [Test]
    procedure Pass_CrmVariantToVarParameter()
    var
        Holder: Variant;
    begin
        FillThenUnregister(Holder);
        CalleeRan := false;
        TakeByVar(Holder);
        if not CalleeRan then
            Error('the procedure did not run');
    end;

    [Test]
    procedure Assign_CrmNoConnectionByValueParameter()
    begin
        DropConnection();
        AssignToParameter(1);
    end;

    [Test]
    procedure GetTable_CrmConnectionNotDefault()
    begin
        DropConnection();
        RegisterTableConnection(TableConnectionType::CRM, 'NFI', '@@test@@');
        CheckNoConnection(false);
        DropConnection();
    end;

    [Test]
    procedure GetTable_CrmTestConnection()
    begin
        CheckTestConnection(false);
    end;

    [Test]
    procedure GetTable_CrmTestConnectionVariant()
    begin
        CheckTestConnection(true);
    end;

    [Test]
    procedure GetTable_CrmTemporary()
    var
        Row: Record "NFI Table Type CRM" temporary;
        RR: RecordRef;
    begin
        DropConnection();
        RR.GetTable(Row);
        CheckOrder(RR, '2,3,1');
    end;

    local procedure FillThenUnregister(var Holder: Variant)
    var
        Row: Record "NFI Table Type CRM";
    begin
        DropConnection();
        RegisterTableConnection(TableConnectionType::CRM, 'NFI', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'NFI');
        Holder := Row;
        DropConnection();
    end;

    local procedure TakeByVar(var Holder: Variant)
    begin
        CalleeRan := true;
    end;

    local procedure AssignToParameter(Holder: Variant)
    var
        Row: Record "NFI Table Type CRM";
    begin
        Holder := Row;
        if not Holder.IsRecord() then
            Error('the parameter is empty');
    end;

    local procedure TakeByValue(Holder: Variant)
    begin
        CalleeRan := true;
    end;

    local procedure CheckMustRegister()
    begin
        if GetLastErrorCode() <> 'Argument' then
            Error('was %1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    local procedure CheckNoConnection(ByVariant: Boolean)
    var
        RR: RecordRef;
    begin
        ClearLastError();
        if TryGetTable(RR, ByVariant) then
            Error('GetTable ran');
        if GetLastErrorCode() <> 'Argument' then
            Error('was %1: %2', GetLastErrorCode(), GetLastErrorText());
    end;

    local procedure CheckTestConnection(ByVariant: Boolean)
    var
        RR: RecordRef;
    begin
        DropConnection();
        RegisterTableConnection(TableConnectionType::CRM, 'NFI', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'NFI');
        TryGetTable(RR, ByVariant);
        CheckOrder(RR, '2,3,1');
        DropConnection();
    end;

    [TryFunction]
    local procedure TryAssign(var Holder: Variant)
    var
        Row: Record "NFI Table Type CRM";
    begin
        Holder := Row;
    end;

    [TryFunction]
    local procedure TryGetTable(var RR: RecordRef; ByVariant: Boolean)
    var
        Row: Record "NFI Table Type CRM";
        Holder: Variant;
    begin
        if ByVariant then begin
            Holder := Row;
            RR.GetTable(Holder);
        end else
            RR.GetTable(Row);
    end;

    local procedure DropConnection()
    begin
        if HasTableConnection(TableConnectionType::CRM, 'NFI') then
            UnregisterTableConnection(TableConnectionType::CRM, 'NFI');
    end;
}
