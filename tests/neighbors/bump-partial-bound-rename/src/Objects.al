// One parent, related table and audit table per cell, so no cell holds another one's reader back.

table 78750 "PR Parent Key" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78751 "PR Child Key" { fields { field(1; P; Code[20]) { TableRelation = "PR Parent Key"; } field(2; Line; Integer) { } } keys { key(PK; P, Line) { Clustered = true; } } }
table 78752 "PR Audit Key" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78753 "PR Parent Field" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78754 "PR Child Field" { fields { field(1; Line; Integer) { } field(2; P; Code[20]) { TableRelation = "PR Parent Field"; } } keys { key(PK; Line) { Clustered = true; } } }
table 78755 "PR Audit Field" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78756 "PR Parent Silent" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78757 "PR Child Silent" { fields { field(1; P; Code[20]) { TableRelation = "PR Parent Silent"; } } keys { key(PK; P) { Clustered = true; } } }
table 78758 "PR Audit Silent" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78759 "PR Parent Reached" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78760 "PR Child Reached" { fields { field(1; P; Code[20]) { TableRelation = "PR Parent Reached"; } } keys { key(PK; P) { Clustered = true; } } }
table 78761 "PR Audit Reached" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78762 "PR Parent Same" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78763 "PR Child Same" { fields { field(1; P; Code[20]) { TableRelation = "PR Parent Same"; } } keys { key(PK; P) { Clustered = true; } } }
table 78764 "PR Audit Same" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78765 "PR Parent Open" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78766 "PR Child Open" { fields { field(1; P; Code[20]) { TableRelation = "PR Parent Open"; } } keys { key(PK; P) { Clustered = true; } } }
table 78767 "PR Audit Open" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

codeunit 78750 "PR Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"PR Child Key", 'OnAfterRenameEvent', '', false, false)]
    local procedure KeyRenamed(var Rec: Record "PR Child Key"; var xRec: Record "PR Child Key"; RunTrigger: Boolean)
    var
        A: Record "PR Audit Key";
    begin
        A.K := Rec.Line;
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR Child Field", 'OnAfterModifyEvent', '', false, false)]
    local procedure FieldFollowed(var Rec: Record "PR Child Field"; var xRec: Record "PR Child Field"; RunTrigger: Boolean)
    var
        A: Record "PR Audit Field";
    begin
        A.K := Rec.Line;
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR Child Reached", 'OnAfterRenameEvent', '', false, false)]
    local procedure ReachedRenamed(var Rec: Record "PR Child Reached"; var xRec: Record "PR Child Reached"; RunTrigger: Boolean)
    var
        A: Record "PR Audit Reached";
    begin
        A.K := 1;
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR Child Same", 'OnAfterRenameEvent', '', false, false)]
    local procedure SameRenamed(var Rec: Record "PR Child Same"; var xRec: Record "PR Child Same"; RunTrigger: Boolean)
    var
        A: Record "PR Audit Same";
    begin
        A.K := 1;
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR Child Open", 'OnAfterRenameEvent', '', false, false)]
    local procedure OpenRenamed(var Rec: Record "PR Child Open"; var xRec: Record "PR Child Open"; RunTrigger: Boolean)
    var
        A: Record "PR Audit Open";
    begin
        A.K := 1;
        if A.Insert() then;
    end;
}

// A company open can rename a parent, on a branch no open of this run takes.
codeunit 78751 "PR Open Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Opened()
    var
        P: Record "PR Parent Open";
    begin
        if SessionId() = -1 then begin
            P.ChangeCompany('PR OTHER');
            P.Rename('B');
        end;
    end;
}

codeunit 78752 "PR Quiet Session"
{
    trigger OnRun()
    begin
    end;
}
