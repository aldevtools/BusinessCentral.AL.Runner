// The record that is renamed lives in an object that outlives the codeunit: who can have left another company in it.
// Hlp: a helper instance that a SingleInstance codeunit holds. Ctl: the same, and no code names another company.
// Man: a manual subscriber instance that a SingleInstance codeunit holds and binds. Tab: a table's global variable.

table 78700 "PR P Hlp" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78701 "PR CK Hlp" { fields { field(1; P; Code[20]) { TableRelation = "PR P Hlp"; } } keys { key(PK; P) { Clustered = true; } } }
table 78702 "PR CF Hlp" { fields { field(1; Line; Integer) { } field(2; P; Code[20]) { TableRelation = "PR P Hlp"; } } keys { key(PK; Line) { Clustered = true; } } }
table 78703 "PR AK Hlp" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }
table 78704 "PR AF Hlp" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78705 "PR P Ctl" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78706 "PR CK Ctl" { fields { field(1; P; Code[20]) { TableRelation = "PR P Ctl"; } } keys { key(PK; P) { Clustered = true; } } }
table 78707 "PR CF Ctl" { fields { field(1; Line; Integer) { } field(2; P; Code[20]) { TableRelation = "PR P Ctl"; } } keys { key(PK; Line) { Clustered = true; } } }
table 78708 "PR AK Ctl" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }
table 78709 "PR AF Ctl" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78710 "PR P Man" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78711 "PR CK Man" { fields { field(1; P; Code[20]) { TableRelation = "PR P Man"; } } keys { key(PK; P) { Clustered = true; } } }
table 78712 "PR CF Man" { fields { field(1; Line; Integer) { } field(2; P; Code[20]) { TableRelation = "PR P Man"; } } keys { key(PK; Line) { Clustered = true; } } }
table 78713 "PR AK Man" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }
table 78714 "PR AF Man" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78715 "PR P Tab" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78716 "PR CK Tab" { fields { field(1; P; Code[20]) { TableRelation = "PR P Tab"; } } keys { key(PK; P) { Clustered = true; } } }
table 78717 "PR CF Tab" { fields { field(1; Line; Integer) { } field(2; P; Code[20]) { TableRelation = "PR P Tab"; } } keys { key(PK; Line) { Clustered = true; } } }
table 78718 "PR AK Tab" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }
table 78719 "PR AF Tab" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78720 "PR Carrier"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }

    var
        P: Record "PR P Tab";

    procedure Switch()
    begin
        if P.ChangeCompany('PR OTHER') then;
    end;

    procedure RenameKept()
    begin
        P.Rename('B');
    end;
}

codeunit 78700 "PR Held Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"PR CK Hlp", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnKeyHlp(var Rec: Record "PR CK Hlp"; var xRec: Record "PR CK Hlp"; RunTrigger: Boolean)
    var
        A: Record "PR AK Hlp";
    begin
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR CF Hlp", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnFieldHlp(var Rec: Record "PR CF Hlp"; var xRec: Record "PR CF Hlp"; RunTrigger: Boolean)
    var
        A: Record "PR AF Hlp";
    begin
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR CK Ctl", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnKeyCtl(var Rec: Record "PR CK Ctl"; var xRec: Record "PR CK Ctl"; RunTrigger: Boolean)
    var
        A: Record "PR AK Ctl";
    begin
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR CF Ctl", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnFieldCtl(var Rec: Record "PR CF Ctl"; var xRec: Record "PR CF Ctl"; RunTrigger: Boolean)
    var
        A: Record "PR AF Ctl";
    begin
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR CK Man", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnKeyMan(var Rec: Record "PR CK Man"; var xRec: Record "PR CK Man"; RunTrigger: Boolean)
    var
        A: Record "PR AK Man";
    begin
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR CF Man", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnFieldMan(var Rec: Record "PR CF Man"; var xRec: Record "PR CF Man"; RunTrigger: Boolean)
    var
        A: Record "PR AF Man";
    begin
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR CK Tab", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnKeyTab(var Rec: Record "PR CK Tab"; var xRec: Record "PR CK Tab"; RunTrigger: Boolean)
    var
        A: Record "PR AK Tab";
    begin
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR CF Tab", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnFieldTab(var Rec: Record "PR CF Tab"; var xRec: Record "PR CF Tab"; RunTrigger: Boolean)
    var
        A: Record "PR AF Tab";
    begin
        if A.Insert() then;
    end;
}

codeunit 78701 "PR Helper"
{
    var
        P: Record "PR P Hlp";

    procedure Switch()
    begin
        if P.ChangeCompany('PR OTHER') then;
    end;

    procedure RenameKept()
    begin
        P.Rename('B');
    end;
}

codeunit 78702 "PR Control Helper"
{
    var
        P: Record "PR P Ctl";

    procedure RenameKept()
    begin
        P.Rename('B');
    end;
}

codeunit 78703 "PR Bound Helper"
{
    EventSubscriberInstance = Manual;

    var
        P: Record "PR P Man";

    procedure Switch()
    begin
        if P.ChangeCompany('PR OTHER') then;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"PR Holder", 'OnRenameKept', '', false, false)]
    local procedure RenameKept()
    begin
        P.Rename('B');
    end;
}

codeunit 78704 "PR Holder"
{
    SingleInstance = true;

    var
        Helper: Codeunit "PR Helper";
        ControlHelper: Codeunit "PR Control Helper";
        BoundHelper: Codeunit "PR Bound Helper";
        Carrier: Record "PR Carrier";

    procedure SwitchHelper()
    begin
        Helper.Switch();
    end;

    procedure SwitchBound()
    begin
        BoundHelper.Switch();
        if BindSubscription(BoundHelper) then;
    end;

    procedure SwitchCarrier()
    begin
        Carrier.Switch();
    end;

    procedure RenameHelper()
    begin
        Helper.RenameKept();
    end;

    procedure RenameControl()
    begin
        ControlHelper.RenameKept();
    end;

    procedure RenameBound()
    begin
        OnRenameKept();
    end;

    procedure RenameCarrier()
    begin
        Carrier.RenameKept();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRenameKept()
    begin
    end;
}
