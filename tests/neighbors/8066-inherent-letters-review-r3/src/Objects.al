table 78700 "GT Off"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(10; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 78701 "GT On"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(10; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
permissionset 78710 "GS None 91950"
{
    Assignable = true;
    Permissions = table "GT Off" = X;
}
permissionset 78711 "GS Ind 91950"
{
    Assignable = true;
    Permissions = tabledata "GT Off" = rimd, tabledata "GT On" = rimd;
}
codeunit 78730 "GT Log"
{
    SingleInstance = true;
    var
        Txt: Text;
    procedure Add(T: Text) begin Txt += T + ';'; end;
    procedure Clear_() begin Txt := ''; end;
    procedure Get_(): Text begin exit(Txt); end;
}
codeunit 78731 "GT Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId <> Database::"GT On" then
            exit;
        OnDatabaseInsert := true;
        OnDatabaseModify := true;
        OnDatabaseDelete := true;
        OnDatabaseRename := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure I(RecRef: RecordRef) var L: Codeunit "GT Log"; begin if RecRef.Number = Database::"GT On" then L.Add('dI'); end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure M(RecRef: RecordRef) var L: Codeunit "GT Log"; begin if RecRef.Number = Database::"GT On" then L.Add('dM'); end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure D(RecRef: RecordRef) var L: Codeunit "GT Log"; begin if RecRef.Number = Database::"GT On" then L.Add('dD'); end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseRename', '', false, false)]
    local procedure R(RecRef: RecordRef; xRecRef: RecordRef) var L: Codeunit "GT Log"; begin if RecRef.Number = Database::"GT On" then L.Add('dR'); end;
}

table 78720 "DC Per"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(10; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 78721 "DC All"
{
    DataClassification = SystemMetadata;
    DataPerCompany = false;
    fields { field(1; Id; Integer) { } field(10; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 78722 "DC Host Per"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(10; Value; Integer) { } field(20; SumPer; Integer) { FieldClass = FlowField; CalcFormula = sum("DC Per".Value); } field(21; SumAll; Integer) { FieldClass = FlowField; CalcFormula = sum("DC All".Value); } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 78723 "DC Host All"
{
    DataClassification = SystemMetadata;
    DataPerCompany = false;
    fields { field(1; Id; Integer) { } field(10; Value; Integer) { } field(20; SumPer; Integer) { FieldClass = FlowField; CalcFormula = sum("DC Per".Value); } field(21; SumAll; Integer) { FieldClass = FlowField; CalcFormula = sum("DC All".Value); } }
    keys { key(PK; Id) { Clustered = true; } }
}
permissionset 78730 "DS None 92150"
{
    Assignable = true;
    Permissions = table "DC Per" = X;
}
permissionset 78731 "DS Ind 92150"
{
    Assignable = true;
    Permissions = tabledata "DC Per" = rimd, tabledata "DC All" = rimd, tabledata "DC Host Per" = rimd, tabledata "DC Host All" = rimd;
}

table 78740 "RT Off"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(10; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 78741 "RT On"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(10; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 78742 "RT Sub"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(10; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
table 78743 "RT Trg"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(10; Value; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnModify() begin end;
    trigger OnDelete() begin end;
}
permissionset 78750 "RS 0"
{
    Assignable = true;
    Permissions = table "RT Off" = X;
}
permissionset 78751 "RS 1"
{
    Assignable = true;
    Permissions = tabledata "RT Off" = R, tabledata "RT On" = R, tabledata "RT Sub" = R, tabledata "RT Trg" = R;
}
permissionset 78752 "RS 2"
{
    Assignable = true;
    Permissions = tabledata "RT Off" = r, tabledata "RT On" = r, tabledata "RT Sub" = r, tabledata "RT Trg" = r;
}
permissionset 78753 "RS 3"
{
    Assignable = true;
    Permissions = tabledata "RT Off" = MD, tabledata "RT On" = MD, tabledata "RT Sub" = MD, tabledata "RT Trg" = MD;
}
permissionset 78754 "RS 4"
{
    Assignable = true;
    Permissions = tabledata "RT Off" = md, tabledata "RT On" = md, tabledata "RT Sub" = md, tabledata "RT Trg" = md;
}
permissionset 78755 "RS 5"
{
    Assignable = true;
    Permissions = tabledata "RT Off" = RMD, tabledata "RT On" = RMD, tabledata "RT Sub" = RMD, tabledata "RT Trg" = RMD;
}
codeunit 78771 "RT Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId <> Database::"RT On" then
            exit;
        OnDatabaseInsert := true;
        OnDatabaseModify := true;
        OnDatabaseDelete := true;
        OnDatabaseRename := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"RT Sub", 'OnBeforeModifyEvent', '', false, false)]
    local procedure M(var Rec: Record "RT Sub") begin end;

    [EventSubscriber(ObjectType::Table, Database::"RT Sub", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure D(var Rec: Record "RT Sub") begin end;
}
