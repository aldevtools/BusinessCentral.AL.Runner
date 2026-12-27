// Scope: in-scope. Fixtures used: Probe Observer (codeunit 69160); writes the Company row 'WB7 OTHER CO' and deletes it again.
// Neighbor app of issue 11499: what a Rename of a record in another company (ChangeCompany, RecordRef.Open) does to
// related rows and which triggers and events run.
// BC versions: 27, 28, 29

table 70039 "WB7 Parent"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Kind; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnRename()
    var
        LogMgt: Codeunit "WB7 Log Mgt";
        Side: Record "WB7 Side";
        Other: Record "WB7 Parent";
    begin
        LogMgt.Hook('OnRename', CurrentCompany(), "No.", xRec."No.");
        LogMgt.Add('own get old=' + Format(Other.Get(xRec."No."), 0, 9) + ' name=' + Other.Name + ' sidebefore=' + Format(Side.Count()));
        Side.Init();
        Side.T := 'fromtrigger';
        Side.Insert();
        LogMgt.FailIf(Name, 'ERRT');
    end;
}

tableextension 70039 "WB7 Parent Ext" extends "WB7 Parent"
{
    trigger OnBeforeRename()
    var
        LogMgt: Codeunit "WB7 Log Mgt";
    begin
        LogMgt.Hook('ext before', CurrentCompany(), "No.", xRec."No.");
    end;

    // Name picks what the trigger does with the rows: EWR rewrites the child rows that hold the old value, EDE deletes
    // them, ERN renames Rec again, EMO modifies Rec, EFI raises when it finds one, EWF rewrites them and then raises.
    trigger OnAfterRename()
    var
        LogMgt: Codeunit "WB7 Log Mgt";
        Ch: Record "WB7 Child";
    begin
        LogMgt.Hook('ext after', CurrentCompany(), "No.", xRec."No.");
        LogMgt.Stored(CurrentCompany(), "No.", xRec."No.");
        LogMgt.FailIf(Name, 'ERRX');
        Ch.ChangeCompany(CurrentCompany());
        Ch.SetRange(Ref, xRec."No.");
        case Name of
            'EWR':
                Ch.ModifyAll(Ref, "No.");
            'EDE':
                Ch.DeleteAll();
            'ERN':
                if "No." = 'B' then
                    Rename('C');
            'EMO':
                begin
                    Kind := 7;
                    Modify();
                end;
            'EFI':
                if not Ch.IsEmpty() then
                    Error('WB7 found the old value');
            'EWF':
                begin
                    Ch.ModifyAll(Ref, "No.");
                    Error('WB7 rewrote and failed');
                end;
        end;
    end;
}

table 70040 "WB7 Parent Shared"
{
    DataPerCompany = false;
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnRename()
    var
        LogMgt: Codeunit "WB7 Log Mgt";
    begin
        LogMgt.Hook('OnRename shared', CurrentCompany(), "No.", xRec."No.");
    end;
}

table 70043 "WB7 Child"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; E; Integer) { }
        field(2; Ref; Code[20]) { TableRelation = "WB7 Parent"; }
    }
    keys { key(PK; E) { Clustered = true; } }

    trigger OnModify()
    var
        LogMgt: Codeunit "WB7 Log Mgt";
    begin
        LogMgt.Hook('child OnModify', CurrentCompany(), Ref, xRec.Ref);
    end;

    trigger OnRename()
    var
        LogMgt: Codeunit "WB7 Log Mgt";
    begin
        LogMgt.Hook('child OnRename', CurrentCompany(), Ref, xRec.Ref);
    end;
}

table 70044 "WB7 Child Key"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Ref; Code[20]) { TableRelation = "WB7 Parent"; }
        field(2; Line; Integer) { }
    }
    keys { key(PK; Ref, Line) { Clustered = true; } }

    trigger OnModify()
    var
        LogMgt: Codeunit "WB7 Log Mgt";
    begin
        LogMgt.Hook('childkey OnModify', CurrentCompany(), Ref, xRec.Ref);
    end;

    trigger OnRename()
    var
        LogMgt: Codeunit "WB7 Log Mgt";
    begin
        LogMgt.Hook('childkey OnRename', CurrentCompany(), Ref, xRec.Ref);
    end;
}

table 70045 "WB7 Child Arms"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; E; Integer) { }
        field(2; NoVal; Code[20])
        {
            TableRelation = "WB7 Parent";
            ValidateTableRelation = false;
        }
        field(3; Type; Integer) { }
        field(4; CondRef; Code[20]) { TableRelation = if (Type = const(1)) "WB7 Parent"; }
        field(5; WhereRef; Code[20]) { TableRelation = "WB7 Parent" where(Kind = const(1)); }
        field(6; WhereNot; Code[20]) { TableRelation = "WB7 Parent" where(Kind = const(2)); }
    }
    keys { key(PK; E) { Clustered = true; } }
}

table 70046 "WB7 Child Shared"
{
    DataPerCompany = false;
    DataClassification = SystemMetadata;
    fields
    {
        field(1; E; Integer) { }
        field(2; Ref; Code[20]) { TableRelation = "WB7 Parent"; }
    }
    keys { key(PK; E) { Clustered = true; } }
}

table 70047 "WB7 SChild"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; E; Integer) { }
        field(2; Ref; Code[20]) { TableRelation = "WB7 Parent Shared"; }
    }
    keys { key(PK; E) { Clustered = true; } }
}

table 70048 "WB7 SChild Shared"
{
    DataPerCompany = false;
    DataClassification = SystemMetadata;
    fields
    {
        field(1; E; Integer) { }
        field(2; Ref; Code[20]) { TableRelation = "WB7 Parent Shared"; }
    }
    keys { key(PK; E) { Clustered = true; } }
}

table 70052 "WB7 SChild Key"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Ref; Code[20]) { TableRelation = "WB7 Parent Shared"; }
        field(2; Line; Integer) { }
    }
    keys { key(PK; Ref, Line) { Clustered = true; } }
}

table 70053 "WB7 Child Shared Key"
{
    DataPerCompany = false;
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Ref; Code[20]) { TableRelation = "WB7 Parent"; }
        field(2; Line; Integer) { }
    }
    keys { key(PK; Ref, Line) { Clustered = true; } }
}

table 70050 "WB7 Log"
{
    DataPerCompany = false;
    DataClassification = SystemMetadata;
    fields
    {
        field(1; E; Integer) { AutoIncrement = true; }
        field(2; T; Text[250]) { }
    }
    keys { key(PK; E) { Clustered = true; } }
}

table 70051 "WB7 Side"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; E; Integer) { AutoIncrement = true; }
        field(2; T; Text[50]) { }
    }
    keys { key(PK; E) { Clustered = true; } }
}

codeunit 70031 "WB7 Log Mgt"
{
    procedure OtherCompany(): Text[30]
    begin
        exit('WB7 OTHER CO');
    end;

    procedure Co(Name: Text): Text
    begin
        if Name = CompanyName() then
            exit('h');
        if Name = OtherCompany() then
            exit('x');
        exit('?' + Name);
    end;

    procedure Add(T: Text)
    var
        L: Record "WB7 Log";
    begin
        L.T := CopyStr(T, 1, 250);
        L.Insert();
    end;

    // tag, CompanyName(), Rec.CurrentCompany(), xRec key > Rec key, the Ref of the first child row in each company
    procedure Hook(Tag: Text; Current: Text; NewKey: Text; OldKey: Text)
    var
        H, X : Record "WB7 Child";
        T: Text;
    begin
        X.ChangeCompany(OtherCompany());
        T := Tag + ' co=' + Co(CompanyName()) + ' cur=' + Co(Current) + ' ' + OldKey + '>' + NewKey;
        T += ' ch=';
        if H.FindFirst() then
            T += H.Ref;
        T += ' cx=';
        if X.FindFirst() then
            T += X.Ref;
        Add(T);
    end;

    // which of the two keys the database row of the renamed table has at this moment, and where the parent's link hangs
    procedure Stored(Current: Text; NewKey: Text; OldKey: Text)
    var
        P: Record "WB7 Parent";
        L: Record "Record Link";
        T: Text;
    begin
        P.ChangeCompany(Current);
        T := 'stored old=' + Format(P.Get(OldKey), 0, 9) + ' new=' + Format(P.Get(NewKey), 0, 9);
        L.SetRange(URL1, 'wb7:p');
        if L.FindFirst() then
            T += ' link=' + Format(L."Record ID");
        Add(T);
    end;

    procedure FailIf(Name: Text; Stage: Text)
    begin
        if Name = Stage then
            Error('WB7 fail %1', Stage);
    end;

    [EventSubscriber(ObjectType::Table, Database::"WB7 Parent", OnBeforeRenameEvent, '', false, false)]
    local procedure ParentBefore(var Rec: Record "WB7 Parent"; var xRec: Record "WB7 Parent"; RunTrigger: Boolean)
    begin
        Hook('ev before rt=' + Format(RunTrigger, 0, 9), Rec.CurrentCompany(), Rec."No.", xRec."No.");
        FailIf(Rec.Name, 'ERRB');
    end;

    [EventSubscriber(ObjectType::Table, Database::"WB7 Parent", OnAfterRenameEvent, '', false, false)]
    local procedure ParentAfter(var Rec: Record "WB7 Parent"; var xRec: Record "WB7 Parent"; RunTrigger: Boolean)
    begin
        Hook('ev after rt=' + Format(RunTrigger, 0, 9), Rec.CurrentCompany(), Rec."No.", xRec."No.");
        FailIf(Rec.Name, 'ERRA');
    end;

    [EventSubscriber(ObjectType::Table, Database::"WB7 Child", OnAfterModifyEvent, '', false, false)]
    local procedure ChildModified(var Rec: Record "WB7 Child"; var xRec: Record "WB7 Child"; RunTrigger: Boolean)
    begin
        Hook('child ev modify rt=' + Format(RunTrigger, 0, 9), Rec.CurrentCompany(), Rec.Ref, xRec.Ref);
    end;

    [EventSubscriber(ObjectType::Table, Database::"WB7 Child Key", OnAfterRenameEvent, '', false, false)]
    local procedure ChildKeyRenamed(var Rec: Record "WB7 Child Key"; var xRec: Record "WB7 Child Key"; RunTrigger: Boolean)
    begin
        Hook('childkey ev rename rt=' + Format(RunTrigger, 0, 9), Rec.CurrentCompany(), Rec.Ref, xRec.Ref);
    end;
}
