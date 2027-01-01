page 61005 "RAC Dialog"
{
    PageType = StandardDialog;
    SourceTable = "RAC Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } } }
}

codeunit 61006 "RAC Statement Runs"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Data: Codeunit "RAC Data";

    // The first two come before any run main refuses, so that neither binary flags them for test order.
    [Test]
    [HandlerFunctions('CancelsDialog')]
    procedure Cancel_Dialog_NotRead()
    var
        R: Record "RAC Row";
    begin
        Data.Rows(R, 'A');
        R.Name := 'caller';
        Page.RunModal(Page::"RAC Dialog", R);
    end;

    [Test]
    [HandlerFunctions('OksDialog')]
    procedure Ok_Dialog_UnstoredValue()
    var
        R: Record "RAC Row";
    begin
        Data.Rows(R, 'A');
        R.Name := 'caller';
        Page.RunModal(Page::"RAC Dialog", R);
        if R.Name <> 'caller' then
            Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('CancelsDialog')]
    procedure Cancel_Dialog_UnstoredValue()
    var
        R: Record "RAC Row";
    begin
        Data.Rows(R, 'A');
        R.Name := 'caller';
        Page.RunModal(Page::"RAC Dialog", R);
        if R.Name <> 'caller' then
            Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('CancelsDialog')]
    procedure Cancel_Dialog_CopyReadsMark()
    var
        R: Record "RAC Row";
        Other: Record "RAC Row";
    begin
        Data.Rows(R, 'A');
        R.Name := 'caller';
        Page.RunModal(Page::"RAC Dialog", R);
        Other := R;
        if Other.Name <> 'caller' then
            Error('OBS %1', Data.Show(Other));
    end;

    [Test]
    [HandlerFunctions('CancelsDialog')]
    procedure Cancel_Dialog_SameValues()
    var
        R: Record "RAC Row";
    begin
        Data.Rows(R, 'A');
        Page.RunModal(Page::"RAC Dialog", R);
        if R.Name <> 'storedA' then
            Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('CancelsDialog')]
    procedure Cancel_Dialog_TemporaryRec()
    var
        R: Record "RAC Row" temporary;
    begin
        R."Code" := 'A';
        R.Insert();
        R.Name := 'caller';
        Page.RunModal(Page::"RAC Dialog", R);
        if R.Name <> 'caller' then
            Error('OBS %1', Data.Show(R));
    end;

    [Test]
    [HandlerFunctions('CancelsDialog')]
    procedure Cancel_Dialog_FieldArgument()
    var
        R: Record "RAC Row";
    begin
        Data.Rows(R, 'A');
        R.Name := 'caller';
        Page.RunModal(Page::"RAC Dialog", R, R.Grp);
        if R.Name <> 'caller' then
            Error('OBS %1', Data.Show(R));
    end;

    // corpus PR 2804, cell D_ST_SetV_Cancel: a value the handler typed is not written, the statement leaves Rec alone.
    [Test]
    [HandlerFunctions('TypesThenCancelsDialog')]
    procedure Cancel_Dialog_TypedValue()
    var
        R: Record "RAC Row";
    begin
        Data.Rows(R, 'A');
        R.Name := 'caller';
        Page.RunModal(Page::"RAC Dialog", R);
        if R.Name <> 'caller' then
            Error('OBS %1', Data.Show(R));
    end;

    [ModalPageHandler]
    procedure TypesThenCancelsDialog(var P: TestPage "RAC Dialog")
    begin
        P.Name.SetValue('typed');
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure CancelsDialog(var P: TestPage "RAC Dialog")
    begin
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure OksDialog(var P: TestPage "RAC Dialog")
    begin
        P.OK().Invoke();
    end;
}
