// The first CRM write of a session beside a SingleInstance codeunit that holds a TestPage global.
table 50120 "NB CRM Thing"
{
    TableType = CRM;
    ExternalName = 'nb_thing';
    DataClassification = SystemMetadata;

    fields
    {
        field(1; ThingId; Guid)
        {
            ExternalName = 'nb_thingid';
            ExternalType = 'Uniqueidentifier';
            ExternalAccess = Insert;
            DataClassification = SystemMetadata;
        }
        field(2; Note; Text[100])
        {
            ExternalName = 'nb_note';
            ExternalType = 'String';
            DataClassification = SystemMetadata;
        }
    }

    keys
    {
        key(PK; ThingId) { Clustered = true; }
    }

    trigger OnInsert()
    begin
        Note := 'insert trigger';
    end;
}

page 50121 "NB Empty"
{
    layout
    {
        area(Content) { }
    }
}

codeunit 50122 "NB Holder NeverOpened"
{
    SingleInstance = true;

    var
        Held: TestPage "NB Empty";

    procedure Touch()
    begin
    end;
}

codeunit 50126 "NB CRM NeverOpened Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CrmInsert_HolderNeverOpened()
    var
        T: Record "NB CRM Thing";
        Holder: Codeunit "NB Holder NeverOpened";
    begin
        Holder.Touch();
        if HasTableConnection(TableConnectionType::CRM, 'nb') then
            UnregisterTableConnection(TableConnectionType::CRM, 'nb');
        RegisterTableConnection(TableConnectionType::CRM, 'nb', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'nb');
        T.ThingId := CreateGuid();
        T.Insert(true);
        UnregisterTableConnection(TableConnectionType::CRM, 'nb');
        if T.Note <> 'insert trigger' then
            Error('note %1', T.Note);
    end;
}

codeunit 50123 "NB Holder Opened"
{
    SingleInstance = true;

    var
        Held: TestPage "NB Empty";

    procedure Touch()
    begin
        Held.OpenView();
        Held.Close();
    end;
}

codeunit 50127 "NB CRM Opened Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CrmInsert_HolderOpened()
    var
        T: Record "NB CRM Thing";
        Holder: Codeunit "NB Holder Opened";
    begin
        Holder.Touch();
        if HasTableConnection(TableConnectionType::CRM, 'nb') then
            UnregisterTableConnection(TableConnectionType::CRM, 'nb');
        RegisterTableConnection(TableConnectionType::CRM, 'nb', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'nb');
        T.ThingId := CreateGuid();
        T.Insert(true);
        UnregisterTableConnection(TableConnectionType::CRM, 'nb');
        if T.Note <> 'insert trigger' then
            Error('note %1', T.Note);
    end;
}

codeunit 50124 "NB Holder Shared"
{
    SingleInstance = true;

    var
        Held: TestPage "NB Empty";
        Alias: TestPage "NB Empty";

    procedure Touch()
    begin
        Alias := Held;
    end;
}

codeunit 50128 "NB CRM Shared Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CrmInsert_HolderShared()
    var
        T: Record "NB CRM Thing";
        Holder: Codeunit "NB Holder Shared";
    begin
        Holder.Touch();
        if HasTableConnection(TableConnectionType::CRM, 'nb') then
            UnregisterTableConnection(TableConnectionType::CRM, 'nb');
        RegisterTableConnection(TableConnectionType::CRM, 'nb', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'nb');
        T.ThingId := CreateGuid();
        T.Insert(true);
        UnregisterTableConnection(TableConnectionType::CRM, 'nb');
        if T.Note <> 'insert trigger' then
            Error('note %1', T.Note);
    end;
}

codeunit 50135 "NB CRM Control Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CrmInsert_NoHolder()
    var
        T: Record "NB CRM Thing";
    begin
        if HasTableConnection(TableConnectionType::CRM, 'nb') then
            UnregisterTableConnection(TableConnectionType::CRM, 'nb');
        RegisterTableConnection(TableConnectionType::CRM, 'nb', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'nb');
        T.ThingId := CreateGuid();
        T.Insert(true);
        UnregisterTableConnection(TableConnectionType::CRM, 'nb');
        if T.Note <> 'insert trigger' then
            Error('note %1', T.Note);
    end;
}


codeunit 50125 "NB Holder PageVariable"
{
    SingleInstance = true;

    var
        Held: Page "NB Empty";

    procedure Touch()
    begin
    end;
}

codeunit 50129 "NB CRM PageVariable Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CrmInsert_PageVariableNeverUsed()
    var
        T: Record "NB CRM Thing";
        Holder: Codeunit "NB Holder PageVariable";
    begin
        Holder.Touch();
        if HasTableConnection(TableConnectionType::CRM, 'nb') then
            UnregisterTableConnection(TableConnectionType::CRM, 'nb');
        RegisterTableConnection(TableConnectionType::CRM, 'nb', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'nb');
        T.ThingId := CreateGuid();
        T.Insert(true);
        UnregisterTableConnection(TableConnectionType::CRM, 'nb');
        if T.Note <> 'insert trigger' then
            Error('note %1', T.Note);
    end;
}
