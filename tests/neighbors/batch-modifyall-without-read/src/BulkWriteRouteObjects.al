// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-modifyall-method
// Scope: in-scope
// Fixtures used: none; these are the objects of the LT DR Route and LT DR First Row codeunits.
// Probe (al-runner issue 11762): what makes a ModifyAll or DeleteAll go row by row, seen through the permission it asks for first.
// BC versions: 27, 28, 29

table 50151 "LT DR Plain"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(10; Value; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50152 "LT DR Sub"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(10; Value; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50153 "LT DR Ext Before"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(10; Value; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50154 "LT DR Ext On"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(10; Value; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50155 "LT DR Ext After"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(10; Value; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50156 "LT DR Ext Mod Only"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(10; Value; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50157 "LT DR Trg"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(10; Value; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    var
        Log: Codeunit "LT DR Log";
    begin
        Log.Add('t');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "LT DR Log";
    begin
        Log.Add('t');
    end;
}

table 50158 "LT DR Media"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(10; Value; Integer) { }
        field(20; Pic; Media) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50159 "LT DR MediaSet"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(10; Value; Integer) { }
        field(20; Pic; MediaSet) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50160 "LT DR Ext Media"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(10; Value; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50161 "LT DR Db"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(10; Value; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50162 "LT DR Mask"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(10; Value; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50163 "LT DR Mask Sub"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(10; Value; Integer) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

tableextension 50151 "LT DR X Ext Before" extends "LT DR Ext Before"
{
    trigger OnBeforeModify()
    var
        Log: Codeunit "LT DR Log";
    begin
        Log.Add('x');
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "LT DR Log";
    begin
        Log.Add('x');
    end;
}

tableextension 50152 "LT DR X Ext On" extends "LT DR Ext On"
{
    trigger OnModify()
    var
        Log: Codeunit "LT DR Log";
    begin
        Log.Add('x');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "LT DR Log";
    begin
        Log.Add('x');
    end;
}

tableextension 50153 "LT DR X Ext After" extends "LT DR Ext After"
{
    trigger OnAfterModify()
    var
        Log: Codeunit "LT DR Log";
    begin
        Log.Add('x');
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "LT DR Log";
    begin
        Log.Add('x');
    end;
}

tableextension 50154 "LT DR X Ext Mod Only" extends "LT DR Ext Mod Only"
{
    trigger OnBeforeModify()
    var
        Log: Codeunit "LT DR Log";
    begin
        Log.Add('x');
    end;
}

tableextension 50155 "LT DR X Ext Media" extends "LT DR Ext Media"
{
    fields
    {
        field(50151; "LT DR Pic"; Media) { DataClassification = SystemMetadata; }
    }
}

permissionset 50151 "LT DR None"
{
    Assignable = true;
    Permissions =
        table "LT DR Plain" = X;
}

permissionset 50152 "LT DR R"
{
    Assignable = true;
    Permissions =
        tabledata "LT DR Plain" = R,
        tabledata "LT DR Sub" = R,
        tabledata "LT DR Ext Before" = R,
        tabledata "LT DR Ext On" = R,
        tabledata "LT DR Ext After" = R,
        tabledata "LT DR Ext Mod Only" = R,
        tabledata "LT DR Trg" = R,
        tabledata "LT DR Media" = R,
        tabledata "LT DR MediaSet" = R,
        tabledata "LT DR Ext Media" = R,
        tabledata "LT DR Db" = R,
        tabledata "LT DR Mask" = R,
        tabledata "LT DR Mask Sub" = R;
}

permissionset 50153 "LT DR Ind R"
{
    Assignable = true;
    Permissions =
        tabledata "LT DR Plain" = r,
        tabledata "LT DR Sub" = r,
        tabledata "LT DR Ext Before" = r,
        tabledata "LT DR Ext On" = r,
        tabledata "LT DR Ext After" = r,
        tabledata "LT DR Ext Mod Only" = r,
        tabledata "LT DR Trg" = r,
        tabledata "LT DR Media" = r,
        tabledata "LT DR MediaSet" = r,
        tabledata "LT DR Ext Media" = r,
        tabledata "LT DR Db" = r,
        tabledata "LT DR Mask" = r,
        tabledata "LT DR Mask Sub" = r;
}

permissionset 50154 "LT DR MD"
{
    Assignable = true;
    Permissions =
        tabledata "LT DR Plain" = MD,
        tabledata "LT DR Sub" = MD,
        tabledata "LT DR Ext Before" = MD,
        tabledata "LT DR Ext On" = MD,
        tabledata "LT DR Ext After" = MD,
        tabledata "LT DR Ext Mod Only" = MD,
        tabledata "LT DR Trg" = MD,
        tabledata "LT DR Media" = MD,
        tabledata "LT DR MediaSet" = MD,
        tabledata "LT DR Ext Media" = MD,
        tabledata "LT DR Db" = MD,
        tabledata "LT DR Mask" = MD,
        tabledata "LT DR Mask Sub" = MD;
}

permissionset 50155 "LT DR Ind MD"
{
    Assignable = true;
    Permissions =
        tabledata "LT DR Plain" = md,
        tabledata "LT DR Sub" = md,
        tabledata "LT DR Ext Before" = md,
        tabledata "LT DR Ext On" = md,
        tabledata "LT DR Ext After" = md,
        tabledata "LT DR Ext Mod Only" = md,
        tabledata "LT DR Trg" = md,
        tabledata "LT DR Media" = md,
        tabledata "LT DR MediaSet" = md,
        tabledata "LT DR Ext Media" = md,
        tabledata "LT DR Db" = md,
        tabledata "LT DR Mask" = md,
        tabledata "LT DR Mask Sub" = md;
}

permissionset 50156 "LT DR RMD"
{
    Assignable = true;
    Permissions =
        tabledata "LT DR Plain" = RMD,
        tabledata "LT DR Sub" = RMD,
        tabledata "LT DR Ext Before" = RMD,
        tabledata "LT DR Ext On" = RMD,
        tabledata "LT DR Ext After" = RMD,
        tabledata "LT DR Ext Mod Only" = RMD,
        tabledata "LT DR Trg" = RMD,
        tabledata "LT DR Media" = RMD,
        tabledata "LT DR MediaSet" = RMD,
        tabledata "LT DR Ext Media" = RMD,
        tabledata "LT DR Db" = RMD,
        tabledata "LT DR Mask" = RMD,
        tabledata "LT DR Mask Sub" = RMD;
}

codeunit 50151 "LT DR Log"
{
    SingleInstance = true;

    var
        Txt: Text;

    procedure Add(T: Text)
    begin
        Txt += T;
    end;

    procedure Take() Seen: Text
    begin
        Seen := Txt;
        Txt := '';
    end;
}

codeunit 50152 "LT DR Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"LT DR Sub", 'OnBeforeModifyEvent', '', false, false)]
    local procedure OnBeforeModify(var Rec: Record "LT DR Sub")
    var
        Log: Codeunit "LT DR Log";
    begin
        Log.Add('b');
    end;

    [EventSubscriber(ObjectType::Table, Database::"LT DR Sub", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure OnBeforeDelete(var Rec: Record "LT DR Sub")
    var
        Log: Codeunit "LT DR Log";
    begin
        Log.Add('b');
    end;

    [EventSubscriber(ObjectType::Table, Database::"LT DR Mask Sub", 'OnBeforeModifyEvent', '', false, false)]
    local procedure OnBeforeModifyMaskSub(var Rec: Record "LT DR Mask Sub")
    var
        Log: Codeunit "LT DR Log";
    begin
        Log.Add('b');
    end;

    [EventSubscriber(ObjectType::Table, Database::"LT DR Mask Sub", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure OnBeforeDeleteMaskSub(var Rec: Record "LT DR Mask Sub")
    var
        Log: Codeunit "LT DR Log";
    begin
        Log.Add('b');
    end;
}

codeunit 50156 "LT DR Db Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetGlobalTableTriggerMask', '', false, false)]
    local procedure OnGetMask(TableId: Integer; var TableTriggerMask: Integer)
    begin
        if TableId in [Database::"LT DR Mask", Database::"LT DR Mask Sub"] then
            TableTriggerMask := 4;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnGetSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"LT DR Db" then begin
            OnDatabaseModify := true;
            OnDatabaseDelete := true;
        end;
        if TableId in [Database::"LT DR Mask", Database::"LT DR Mask Sub"] then
            OnDatabaseDelete := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseModify', '', false, false)]
    local procedure OnDatabaseModify(RecRef: RecordRef)
    var
        Log: Codeunit "LT DR Log";
    begin
        if RecRef.Number() = Database::"LT DR Db" then
            Log.Add('d');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure OnDatabaseDelete(RecRef: RecordRef)
    var
        Log: Codeunit "LT DR Log";
    begin
        if RecRef.Number() in [Database::"LT DR Db", Database::"LT DR Mask"] then
            Log.Add('d');
    end;
}

codeunit 50153 "LT DR Acts"
{
    procedure Go(TableId: Integer; Op: Text; RunTrigger: Boolean; NoMatch: Boolean)
    var
        Plain: Record "LT DR Plain";
        Sub: Record "LT DR Sub";
        ExtBefore: Record "LT DR Ext Before";
        ExtOn: Record "LT DR Ext On";
        ExtAfter: Record "LT DR Ext After";
        ExtModOnly: Record "LT DR Ext Mod Only";
        Trg: Record "LT DR Trg";
        Media: Record "LT DR Media";
        MediaSet: Record "LT DR MediaSet";
        ExtMedia: Record "LT DR Ext Media";
        Db: Record "LT DR Db";
        Mask: Record "LT DR Mask";
        MaskSub: Record "LT DR Mask Sub";
    begin
        case TableId of
            Database::"LT DR Plain":
                begin
                    if NoMatch then
                        Plain.SetRange(Id, 99);
                    Plain.Id := 1;
                    case Op of
                        'ModifyAll':
                            Plain.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            Plain.DeleteAll(RunTrigger);
                        'Modify':
                            Plain.Modify(RunTrigger);
                        'Delete':
                            Plain.Delete(RunTrigger);
                    end;
                end;
            Database::"LT DR Sub":
                begin
                    if NoMatch then
                        Sub.SetRange(Id, 99);
                    Sub.Id := 1;
                    case Op of
                        'ModifyAll':
                            Sub.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            Sub.DeleteAll(RunTrigger);
                        'Modify':
                            Sub.Modify(RunTrigger);
                        'Delete':
                            Sub.Delete(RunTrigger);
                    end;
                end;
            Database::"LT DR Ext Before":
                begin
                    if NoMatch then
                        ExtBefore.SetRange(Id, 99);
                    ExtBefore.Id := 1;
                    case Op of
                        'ModifyAll':
                            ExtBefore.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            ExtBefore.DeleteAll(RunTrigger);
                        'Modify':
                            ExtBefore.Modify(RunTrigger);
                        'Delete':
                            ExtBefore.Delete(RunTrigger);
                    end;
                end;
            Database::"LT DR Ext On":
                begin
                    if NoMatch then
                        ExtOn.SetRange(Id, 99);
                    ExtOn.Id := 1;
                    case Op of
                        'ModifyAll':
                            ExtOn.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            ExtOn.DeleteAll(RunTrigger);
                        'Modify':
                            ExtOn.Modify(RunTrigger);
                        'Delete':
                            ExtOn.Delete(RunTrigger);
                    end;
                end;
            Database::"LT DR Ext After":
                begin
                    if NoMatch then
                        ExtAfter.SetRange(Id, 99);
                    ExtAfter.Id := 1;
                    case Op of
                        'ModifyAll':
                            ExtAfter.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            ExtAfter.DeleteAll(RunTrigger);
                        'Modify':
                            ExtAfter.Modify(RunTrigger);
                        'Delete':
                            ExtAfter.Delete(RunTrigger);
                    end;
                end;
            Database::"LT DR Ext Mod Only":
                begin
                    if NoMatch then
                        ExtModOnly.SetRange(Id, 99);
                    ExtModOnly.Id := 1;
                    case Op of
                        'ModifyAll':
                            ExtModOnly.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            ExtModOnly.DeleteAll(RunTrigger);
                        'Modify':
                            ExtModOnly.Modify(RunTrigger);
                        'Delete':
                            ExtModOnly.Delete(RunTrigger);
                    end;
                end;
            Database::"LT DR Trg":
                begin
                    if NoMatch then
                        Trg.SetRange(Id, 99);
                    Trg.Id := 1;
                    case Op of
                        'ModifyAll':
                            Trg.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            Trg.DeleteAll(RunTrigger);
                        'Modify':
                            Trg.Modify(RunTrigger);
                        'Delete':
                            Trg.Delete(RunTrigger);
                    end;
                end;
            Database::"LT DR Media":
                begin
                    if NoMatch then
                        Media.SetRange(Id, 99);
                    Media.Id := 1;
                    case Op of
                        'ModifyAll':
                            Media.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            Media.DeleteAll(RunTrigger);
                        'Modify':
                            Media.Modify(RunTrigger);
                        'Delete':
                            Media.Delete(RunTrigger);
                    end;
                end;
            Database::"LT DR MediaSet":
                begin
                    if NoMatch then
                        MediaSet.SetRange(Id, 99);
                    MediaSet.Id := 1;
                    case Op of
                        'ModifyAll':
                            MediaSet.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            MediaSet.DeleteAll(RunTrigger);
                        'Modify':
                            MediaSet.Modify(RunTrigger);
                        'Delete':
                            MediaSet.Delete(RunTrigger);
                    end;
                end;
            Database::"LT DR Ext Media":
                begin
                    if NoMatch then
                        ExtMedia.SetRange(Id, 99);
                    ExtMedia.Id := 1;
                    case Op of
                        'ModifyAll':
                            ExtMedia.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            ExtMedia.DeleteAll(RunTrigger);
                        'Modify':
                            ExtMedia.Modify(RunTrigger);
                        'Delete':
                            ExtMedia.Delete(RunTrigger);
                    end;
                end;
            Database::"LT DR Db":
                begin
                    if NoMatch then
                        Db.SetRange(Id, 99);
                    Db.Id := 1;
                    case Op of
                        'ModifyAll':
                            Db.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            Db.DeleteAll(RunTrigger);
                    end;
                end;
            Database::"LT DR Mask":
                begin
                    if NoMatch then
                        Mask.SetRange(Id, 99);
                    Mask.Id := 1;
                    case Op of
                        'ModifyAll':
                            Mask.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            Mask.DeleteAll(RunTrigger);
                    end;
                end;
            Database::"LT DR Mask Sub":
                begin
                    if NoMatch then
                        MaskSub.SetRange(Id, 99);
                    MaskSub.Id := 1;
                    case Op of
                        'ModifyAll':
                            MaskSub.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            MaskSub.DeleteAll(RunTrigger);
                    end;
                end;
        end;
    end;

    procedure GoRef(TableId: Integer; RunTrigger: Boolean; NoMatch: Boolean)
    var
        Ref: RecordRef;
        IdField: FieldRef;
    begin
        Ref.Open(TableId);
        if NoMatch then begin
            IdField := Ref.Field(1);
            IdField.SetRange(99);
        end;
        Ref.DeleteAll(RunTrigger);
    end;
}

codeunit 50154 "LT DR Acts Perm"
{
    Permissions =
        tabledata "LT DR Plain" = rimd,
        tabledata "LT DR Sub" = rimd,
        tabledata "LT DR Ext Before" = rimd,
        tabledata "LT DR Media" = rimd;

    procedure Go(TableId: Integer; Op: Text; RunTrigger: Boolean; NoMatch: Boolean)
    var
        Plain: Record "LT DR Plain";
        Sub: Record "LT DR Sub";
        ExtBefore: Record "LT DR Ext Before";
        Media: Record "LT DR Media";
    begin
        case TableId of
            Database::"LT DR Plain":
                begin
                    if NoMatch then
                        Plain.SetRange(Id, 99);
                    Plain.Id := 1;
                    case Op of
                        'ModifyAll':
                            Plain.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            Plain.DeleteAll(RunTrigger);
                        'Modify':
                            Plain.Modify(RunTrigger);
                        'Delete':
                            Plain.Delete(RunTrigger);
                    end;
                end;
            Database::"LT DR Sub":
                begin
                    if NoMatch then
                        Sub.SetRange(Id, 99);
                    Sub.Id := 1;
                    case Op of
                        'ModifyAll':
                            Sub.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            Sub.DeleteAll(RunTrigger);
                        'Modify':
                            Sub.Modify(RunTrigger);
                        'Delete':
                            Sub.Delete(RunTrigger);
                    end;
                end;
            Database::"LT DR Ext Before":
                begin
                    if NoMatch then
                        ExtBefore.SetRange(Id, 99);
                    ExtBefore.Id := 1;
                    case Op of
                        'ModifyAll':
                            ExtBefore.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            ExtBefore.DeleteAll(RunTrigger);
                        'Modify':
                            ExtBefore.Modify(RunTrigger);
                        'Delete':
                            ExtBefore.Delete(RunTrigger);
                    end;
                end;
            Database::"LT DR Media":
                begin
                    if NoMatch then
                        Media.SetRange(Id, 99);
                    Media.Id := 1;
                    case Op of
                        'ModifyAll':
                            Media.ModifyAll(Value, 5, RunTrigger);
                        'DeleteAll':
                            Media.DeleteAll(RunTrigger);
                        'Modify':
                            Media.Modify(RunTrigger);
                        'Delete':
                            Media.Delete(RunTrigger);
                    end;
                end;
        end;
    end;

    procedure GoRef(TableId: Integer; RunTrigger: Boolean; NoMatch: Boolean)
    var
        Ref: RecordRef;
        IdField: FieldRef;
    begin
        Ref.Open(TableId);
        if NoMatch then begin
            IdField := Ref.Field(1);
            IdField.SetRange(99);
        end;
        Ref.DeleteAll(RunTrigger);
    end;
}
