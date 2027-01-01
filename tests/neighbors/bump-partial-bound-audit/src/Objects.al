// A Rename that a partial Disabled codeunit did not reach, and the audit tables that only the subscribers of the related
// rows write: the partial codeunit does not name them. Ses: the record is in the session company. Kpt: an instance that
// outlives the codeunits keeps another company in it. New: no codeunit wrote the audit tables. Old: an earlier whole
// codeunit wrote them. AK: the related field is in the primary key. AF: it is not.

table 78800 "PB P SesNew" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78801 "PB CK SesNew" { fields { field(1; P; Code[20]) { TableRelation = "PB P SesNew"; } } keys { key(PK; P) { Clustered = true; } } }
table 78802 "PB CF SesNew" { fields { field(1; Line; Integer) { } field(2; P; Code[20]) { TableRelation = "PB P SesNew"; } } keys { key(PK; Line) { Clustered = true; } } }
table 78803 "PB AK SesNew" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }
table 78804 "PB AF SesNew" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78805 "PB P SesOld" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78806 "PB CK SesOld" { fields { field(1; P; Code[20]) { TableRelation = "PB P SesOld"; } } keys { key(PK; P) { Clustered = true; } } }
table 78807 "PB CF SesOld" { fields { field(1; Line; Integer) { } field(2; P; Code[20]) { TableRelation = "PB P SesOld"; } } keys { key(PK; Line) { Clustered = true; } } }
table 78808 "PB AK SesOld" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }
table 78809 "PB AF SesOld" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78810 "PB P KptNew" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78811 "PB CK KptNew" { fields { field(1; P; Code[20]) { TableRelation = "PB P KptNew"; } } keys { key(PK; P) { Clustered = true; } } }
table 78812 "PB CF KptNew" { fields { field(1; Line; Integer) { } field(2; P; Code[20]) { TableRelation = "PB P KptNew"; } } keys { key(PK; Line) { Clustered = true; } } }
table 78813 "PB AK KptNew" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }
table 78814 "PB AF KptNew" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78815 "PB P KptOld" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78816 "PB CK KptOld" { fields { field(1; P; Code[20]) { TableRelation = "PB P KptOld"; } } keys { key(PK; P) { Clustered = true; } } }
table 78817 "PB CF KptOld" { fields { field(1; Line; Integer) { } field(2; P; Code[20]) { TableRelation = "PB P KptOld"; } } keys { key(PK; Line) { Clustered = true; } } }
table 78818 "PB AK KptOld" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }
table 78819 "PB AF KptOld" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78820 "PB Other" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }
table 78821 "PB Enabled" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

// The setup enables OnDatabaseInsert for a table no test writes. Its subscriber writes through a RecordRef: what a partial
// codeunit can write is then not bounded by the tables it names.
codeunit 78800 "PB A Database Events"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"PB Enabled" then
            OnDatabaseInsert := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure OnInsert(RecRef: RecordRef)
    var
        Again: RecordRef;
    begin
        Again.Open(RecRef.Number);
        if Again.Insert() then;
    end;
}

codeunit 78801 "PB A Row Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"PB CK SesNew", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnKeySesNew(var Rec: Record "PB CK SesNew"; var xRec: Record "PB CK SesNew"; RunTrigger: Boolean)
    var
        A: Record "PB AK SesNew";
    begin
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PB CF SesNew", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnFieldSesNew(var Rec: Record "PB CF SesNew"; var xRec: Record "PB CF SesNew"; RunTrigger: Boolean)
    var
        A: Record "PB AF SesNew";
    begin
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PB CK SesOld", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnKeySesOld(var Rec: Record "PB CK SesOld"; var xRec: Record "PB CK SesOld"; RunTrigger: Boolean)
    var
        A: Record "PB AK SesOld";
    begin
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PB CF SesOld", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnFieldSesOld(var Rec: Record "PB CF SesOld"; var xRec: Record "PB CF SesOld"; RunTrigger: Boolean)
    var
        A: Record "PB AF SesOld";
    begin
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PB CK KptNew", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnKeyKptNew(var Rec: Record "PB CK KptNew"; var xRec: Record "PB CK KptNew"; RunTrigger: Boolean)
    var
        A: Record "PB AK KptNew";
    begin
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PB CF KptNew", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnFieldKptNew(var Rec: Record "PB CF KptNew"; var xRec: Record "PB CF KptNew"; RunTrigger: Boolean)
    var
        A: Record "PB AF KptNew";
    begin
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PB CK KptOld", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnKeyKptOld(var Rec: Record "PB CK KptOld"; var xRec: Record "PB CK KptOld"; RunTrigger: Boolean)
    var
        A: Record "PB AK KptOld";
    begin
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PB CF KptOld", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnFieldKptOld(var Rec: Record "PB CF KptOld"; var xRec: Record "PB CF KptOld"; RunTrigger: Boolean)
    var
        A: Record "PB AF KptOld";
    begin
        if A.Insert() then;
    end;
}

codeunit 78802 "PB A Helper"
{
    var
        New: Record "PB P KptNew";
        Old: Record "PB P KptOld";

    procedure Switch()
    begin
        if New.ChangeCompany('PB OTHER') then;
        if Old.ChangeCompany('PB OTHER') then;
    end;

    procedure RenameNew()
    begin
        New.Rename('B');
    end;

    procedure RenameOld()
    begin
        Old.Rename('B');
    end;
}

codeunit 78803 "PB A Holder"
{
    SingleInstance = true;

    var
        Helper: Codeunit "PB A Helper";

    procedure Switch()
    begin
        Helper.Switch();
    end;

    procedure RenameNew()
    begin
        Helper.RenameNew();
    end;

    procedure RenameOld()
    begin
        Helper.RenameOld();
    end;
}
