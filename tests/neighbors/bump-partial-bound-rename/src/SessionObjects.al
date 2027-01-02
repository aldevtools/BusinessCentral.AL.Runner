// Cells of a Rename: one parent, related table and audit table each. "Ses" and "Link" cells rename in the session company,
// where the related rows raise no event; "Oth" cells can rename in another company.

table 78690 "PR Link Seed" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }
table 78692 "PR Known" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }
table 78691 "PR Unrelated" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }

table 78600 "PR P Ses Key Write" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78601 "PR C Ses Key Write" { fields { field(1; P; Code[20]) { TableRelation = "PR P Ses Key Write"; } } keys { key(PK; P) { Clustered = true; } } }
table 78602 "PR A Ses Key Write" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78603 "PR P Ses Fld Write" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78604 "PR C Ses Fld Write" { fields { field(1; Line; Integer) { } field(2; P; Code[20]) { TableRelation = "PR P Ses Fld Write"; } } keys { key(PK; Line) { Clustered = true; } } }
table 78605 "PR A Ses Fld Write" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78606 "PR P Ses Key Run" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78607 "PR C Ses Key Run" { fields { field(1; P; Code[20]) { TableRelation = "PR P Ses Key Run"; } } keys { key(PK; P) { Clustered = true; } } }
table 78608 "PR A Ses Key Run" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78609 "PR P Ses Fld Run" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78610 "PR C Ses Fld Run" { fields { field(1; Line; Integer) { } field(2; P; Code[20]) { TableRelation = "PR P Ses Fld Run"; } } keys { key(PK; Line) { Clustered = true; } } }
table 78611 "PR A Ses Fld Run" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78612 "PR P Link Key Write" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78613 "PR C Link Key Write" { fields { field(1; P; Code[20]) { TableRelation = "PR P Link Key Write"; } } keys { key(PK; P) { Clustered = true; } } }
table 78614 "PR A Link Key Write" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78615 "PR P Link Fld Write" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78616 "PR C Link Fld Write" { fields { field(1; Line; Integer) { } field(2; P; Code[20]) { TableRelation = "PR P Link Fld Write"; } } keys { key(PK; Line) { Clustered = true; } } }
table 78617 "PR A Link Fld Write" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78618 "PR P Link Key Run" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78619 "PR C Link Key Run" { fields { field(1; P; Code[20]) { TableRelation = "PR P Link Key Run"; } } keys { key(PK; P) { Clustered = true; } } }
table 78620 "PR A Link Key Run" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78621 "PR P Link Fld Run" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78622 "PR C Link Fld Run" { fields { field(1; Line; Integer) { } field(2; P; Code[20]) { TableRelation = "PR P Link Fld Run"; } } keys { key(PK; Line) { Clustered = true; } } }
table 78623 "PR A Link Fld Run" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78624 "PR P Ses Other Tab" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78625 "PR C Ses Other Tab" { fields { field(1; P; Code[20]) { TableRelation = "PR P Ses Other Tab"; } } keys { key(PK; P) { Clustered = true; } } }
table 78626 "PR A Ses Other Tab" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78627 "PR P Ses Global" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78628 "PR C Ses Global" { fields { field(1; P; Code[20]) { TableRelation = "PR P Ses Global"; } } keys { key(PK; P) { Clustered = true; } } }
table 78629 "PR A Ses Global" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78630 "PR P Ses Empty Name" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78631 "PR C Ses Empty Name" { fields { field(1; P; Code[20]) { TableRelation = "PR P Ses Empty Name"; } } keys { key(PK; P) { Clustered = true; } } }
table 78632 "PR A Ses Empty Name" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78633 "PR P Ses Key Modify" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78634 "PR C Ses Key Modify" { fields { field(1; P; Code[20]) { TableRelation = "PR P Ses Key Modify"; } } keys { key(PK; P) { Clustered = true; } } }
table 78635 "PR A Ses Key Modify" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78636 "PR P Oth Global" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78637 "PR C Oth Global" { fields { field(1; P; Code[20]) { TableRelation = "PR P Oth Global"; } } keys { key(PK; P) { Clustered = true; } } }
table 78638 "PR A Oth Global" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

table 78639 "PR P Oth Single" { fields { field(1; K; Code[20]) { } } keys { key(PK; K) { Clustered = true; } } }
table 78640 "PR C Oth Single" { fields { field(1; P; Code[20]) { TableRelation = "PR P Oth Single"; } } keys { key(PK; P) { Clustered = true; } } }
table 78641 "PR A Oth Single" { fields { field(1; K; Integer) { } } keys { key(PK; K) { Clustered = true; } } }

codeunit 78597 "PR Session Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"PR C Ses Key Write", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnSesKeyWrite(var Rec: Record "PR C Ses Key Write"; var xRec: Record "PR C Ses Key Write"; RunTrigger: Boolean)
    var
        A: Record "PR A Ses Key Write";
    begin
        A.K := 1;
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR C Ses Fld Write", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnSesFldWrite(var Rec: Record "PR C Ses Fld Write"; var xRec: Record "PR C Ses Fld Write"; RunTrigger: Boolean)
    var
        A: Record "PR A Ses Fld Write";
    begin
        A.K := 1;
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR C Ses Key Run", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnSesKeyRun(var Rec: Record "PR C Ses Key Run"; var xRec: Record "PR C Ses Key Run"; RunTrigger: Boolean)
    var
        A: Record "PR A Ses Key Run";
    begin
        Codeunit.Run(A.Count());
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR C Ses Fld Run", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnSesFldRun(var Rec: Record "PR C Ses Fld Run"; var xRec: Record "PR C Ses Fld Run"; RunTrigger: Boolean)
    var
        A: Record "PR A Ses Fld Run";
    begin
        Codeunit.Run(A.Count());
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR C Link Key Write", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnLinkKeyWrite(var Rec: Record "PR C Link Key Write"; var xRec: Record "PR C Link Key Write"; RunTrigger: Boolean)
    var
        A: Record "PR A Link Key Write";
    begin
        A.K := 1;
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR C Link Fld Write", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnLinkFldWrite(var Rec: Record "PR C Link Fld Write"; var xRec: Record "PR C Link Fld Write"; RunTrigger: Boolean)
    var
        A: Record "PR A Link Fld Write";
    begin
        A.K := 1;
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR C Link Key Run", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnLinkKeyRun(var Rec: Record "PR C Link Key Run"; var xRec: Record "PR C Link Key Run"; RunTrigger: Boolean)
    var
        A: Record "PR A Link Key Run";
    begin
        Codeunit.Run(A.Count());
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR C Link Fld Run", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnLinkFldRun(var Rec: Record "PR C Link Fld Run"; var xRec: Record "PR C Link Fld Run"; RunTrigger: Boolean)
    var
        A: Record "PR A Link Fld Run";
    begin
        Codeunit.Run(A.Count());
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR C Ses Other Tab", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnSesOtherTab(var Rec: Record "PR C Ses Other Tab"; var xRec: Record "PR C Ses Other Tab"; RunTrigger: Boolean)
    var
        A: Record "PR A Ses Other Tab";
    begin
        A.K := 1;
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR C Ses Global", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnSesGlobal(var Rec: Record "PR C Ses Global"; var xRec: Record "PR C Ses Global"; RunTrigger: Boolean)
    var
        A: Record "PR A Ses Global";
    begin
        A.K := 1;
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR C Ses Empty Name", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnSesEmptyName(var Rec: Record "PR C Ses Empty Name"; var xRec: Record "PR C Ses Empty Name"; RunTrigger: Boolean)
    var
        A: Record "PR A Ses Empty Name";
    begin
        A.K := 1;
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR C Ses Key Modify", 'OnAfterModifyEvent', '', false, false)]
    local procedure OnSesKeyModify(var Rec: Record "PR C Ses Key Modify"; var xRec: Record "PR C Ses Key Modify"; RunTrigger: Boolean)
    var
        A: Record "PR A Ses Key Modify";
    begin
        A.K := 1;
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR C Oth Global", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnOthGlobal(var Rec: Record "PR C Oth Global"; var xRec: Record "PR C Oth Global"; RunTrigger: Boolean)
    var
        A: Record "PR A Oth Global";
    begin
        A.K := 1;
        if A.Insert() then;
    end;

    [EventSubscriber(ObjectType::Table, Database::"PR C Oth Single", 'OnAfterRenameEvent', '', false, false)]
    local procedure OnOthSingle(var Rec: Record "PR C Oth Single"; var xRec: Record "PR C Oth Single"; RunTrigger: Boolean)
    var
        A: Record "PR A Oth Single";
    begin
        A.K := 1;
        if A.Insert() then;
    end;
}

codeunit 78598 "PR Keeper"
{
    SingleInstance = true;

    var
        P: Record "PR P Oth Single";

    procedure Keep(var From: Record "PR P Oth Single")
    begin
        P := From;
    end;

    procedure RenameKept()
    begin
        P.Rename('B');
    end;
}
