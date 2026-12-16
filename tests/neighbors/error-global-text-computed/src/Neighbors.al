// Error(<variable of the object>) read with GetLastErrorText(true). Pinned: a global Text variable of a codeunit
// (corpus:"LT SN LET More Forms"/ErrorOfGlobalFieldCallAndLocalLabel_ExcludeFlag, errors/last-error/SnLastErrorTextMoreForms.al:49-104).
// Neighbors: a global Code variable (unmeasured, refused as on main), a local Text and a global Label (main), a record field (refused as on main).

table 78460 "NB Row"
{
    fields { field(1; Name; Text[50]) { } }
}

codeunit 78461 "NB Global Text Error"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        GlobalText: Text;

    [TryFunction]
    local procedure TryGlobalText()
    begin
        GlobalText := 'Global text message';
        Error(GlobalText);
    end;

    [Test]
    procedure GlobalText_Pinned()
    begin
        ClearLastError();
        if TryGlobalText() then
            Error('not raised');
        if GetLastErrorText(true) <> 'Use ERROR with a text constant to improve telemetry details' then
            Error('true form: %1', GetLastErrorText(true));
        if GetLastErrorText(false) <> 'Global text message' then
            Error('false form: %1', GetLastErrorText(false));
        if GetLastErrorCode() <> 'Dialog' then
            Error('code: %1', GetLastErrorCode());
    end;
}

codeunit 78462 "NB Other Error Forms"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        GlobalCode: Code[20];
        GlobalMsg: Text;
        GlobalLabel: Label 'Global label message';

    [TryFunction]
    local procedure TryGlobalCode()
    begin
        GlobalCode := 'GLOBALCODE';
        Error(GlobalCode);
    end;

    [TryFunction]
    local procedure TryLocalText()
    var
        Msg: Text;
    begin
        Msg := 'Local text message';
        Error(Msg);
    end;

    [TryFunction]
    local procedure TryGlobalLabel()
    begin
        Error(GlobalLabel);
    end;

    [TryFunction]
    local procedure TryFieldErrorGlobalText()
    var
        Row: Record "NB Row";
    begin
        Row.Name := 'x';
        GlobalMsg := 'Field error message';
        Row.FieldError(Name, GlobalMsg);
    end;

    [TryFunction]
    local procedure TryRecordField()
    var
        Row: Record "NB Row";
    begin
        Row.Name := 'Field message';
        Error(Row.Name);
    end;

    [Test]
    procedure GlobalCode_Neighbor()
    begin
        ClearLastError();
        if TryGlobalCode() then
            Error('not raised');
        if GetLastErrorText(true) <> 'Use ERROR with a text constant to improve telemetry details' then
            Error('true form: %1', GetLastErrorText(true));
    end;

    [Test]
    procedure LocalText_Main()
    begin
        ClearLastError();
        if TryLocalText() then
            Error('not raised');
        if GetLastErrorText(true) <> 'Use ERROR with a text constant to improve telemetry details' then
            Error('true form: %1', GetLastErrorText(true));
    end;

    [Test]
    procedure GlobalLabel_Main()
    begin
        ClearLastError();
        if TryGlobalLabel() then
            Error('not raised');
        if GetLastErrorText(true) <> 'Global label message' then
            Error('true form: %1', GetLastErrorText(true));
    end;

    [Test]
    procedure RecordField_StaysRefused()
    begin
        ClearLastError();
        if TryRecordField() then
            Error('not raised');
        if GetLastErrorText(true) <> 'Use ERROR with a text constant to improve telemetry details' then
            Error('true form: %1', GetLastErrorText(true));
    end;

    [Test]
    procedure FieldErrorGlobalText_StaysRefused()
    begin
        ClearLastError();
        if TryFieldErrorGlobalText() then
            Error('not raised');
        if GetLastErrorText(true) = '' then
            Error('empty');
    end;
}
