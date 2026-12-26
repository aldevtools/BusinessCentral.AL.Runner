codeunit 61001 "RAC Mark Readers"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "RAC Data";
        Step: Text;
        Which: Code[10];

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_Field()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Error('OBS %1/%2', R."Code", R.Grp);
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_FieldPassedByVar()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Error('OBS %1', ByVar(R.Grp));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_RecordPassedByVar()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Error('OBS %1', RecordByVar(R));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_RecordPassedByValue()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_Format()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Error('OBS %1', Format(R));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_RecordRefGetTable()
    var
        R: Record "RAC Row";
        RR: RecordRef;
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        RR.GetTable(R);
        Error('OBS %1', RR.Field(3).Value());
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_Assignment()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Other := R;
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_CopyInto()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Other.Copy(R);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_TransferFields()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Other.TransferFields(R);
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_Variant()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
        V: Variant;
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        V := R;
        Other := V;
        Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_GetPosition()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Error('OBS %1', R.GetPosition(false));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_RecordId()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Error('OBS %1', Format(R.RecordId()));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_TestField()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        R.TestField(Grp, 'C');
    end;

    // The record keeps the blank key it had before the call, and the earlier rule wrote 'A' into it: the mark stands for a value
    // that differs from the earlier rule's, not for one that differs from the record's old value.
    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_FieldThatKeepsItsBlank()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Clear(R);
        R.SetRange(Grp, 'C');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        if R."Code" <> '' then
            Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_TestFieldOfChangedField()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        R.TestField(Name, 'storedA');
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_FailedTestField()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        R.TestField(Grp, 'Y');
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_FindSameKey()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Error('OBS %1', R.Find('='));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_Next()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Error('OBS %1', R.Next());
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_SetRecFilter()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        R.SetRecFilter();
        Error('OBS %1', R.GetFilters());
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_Insert()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        R.Insert();
        Error('OBS %1', R.Count());
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_Modify()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Error('OBS %1', R.Modify());
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_Delete()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Error('OBS %1', R.Delete());
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_AfterOneFieldAssigned()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        R.Name := 'mine';
        Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_AfterInit()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        R.Init();
        Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_SetRecordOfAPage()
    var
        R: Record "RAC Row";
        Pg: Page "RAC List";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Step := 'show';
        Pg.SetRecord(R);
        if Pg.RunModal() = Action::LookupCancel then;
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_SecondRunModal()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Step := 'show';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupCancel then;
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Read_GoToRecord()
    var
        R: Record "RAC Row";
        List: TestPage "RAC List";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        List.OpenView();
        Error('OBS %1', List.GoToRecord(R));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Unread_Never()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Error('OBS done');
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Unread_Reset()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        R.Reset();
        Error('OBS [%1]', R.GetFilters());
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Unread_SetRange()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        R.SetRange(Grp, 'X');
        Error('OBS %1 %2', R.GetFilters(), R.Count());
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Unread_IsEmpty()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Error('OBS %1', R.IsEmpty());
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Unread_Get()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        R.Get('A');
        Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Unread_FindFirst()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        R.Reset();
        R.FindFirst();
        Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Unread_FindSet()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        R.Reset();
        R.FindSet();
        Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Unread_AssignedOver()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Other."Code" := 'O';
        R := Other;
        Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Unread_CopiedOver()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Other."Code" := 'O';
        R.Copy(Other);
        Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Unread_Clear()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Clear(R);
        Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Unread_SetTableViewOfAPage()
    var
        R: Record "RAC Row";
        Pg: Page "RAC Card";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Pg.SetTableView(R);
        Error('OBS done');
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Kept_FailedGetLeavesTheMark()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        if R.Get('ZZ') then;
        Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('LeavesTheView')]
    procedure Kept_FailedFindFirstLeavesTheMark()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        if R.FindFirst() then;
        Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('OnlyCancels')]
    procedure Same_RowStaysInTheView()
    var
        R: Record "RAC Row";
    begin
        Step := '';
        Data.Rows(R, 'A');
        Which := 'A';
        if Page.RunModal(Page::"RAC List", R) = Action::LookupOK then
            Error('OBS LookupOK');
        Error('OBS %1', Data.Show(R));
    end;

    local procedure ByVar(var T: Code[10]): Text
    begin
        exit(T);
    end;

    local procedure RecordByVar(var R: Record "RAC Row"): Text
    begin
        exit(R."Code" + '/' + R.Grp);
    end;

    [ModalPageHandler]
    procedure LeavesTheView(var P: TestPage "RAC List")
    begin
        if Step = 'show' then
            Error('OBS second run on %1', P."Code".Value());
        Data.LeaveView(Which);
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure OnlyCancels(var P: TestPage "RAC List")
    begin
        P.Cancel().Invoke();
    end;
}
