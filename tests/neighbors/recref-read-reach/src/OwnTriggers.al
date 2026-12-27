table 70112 "Watched OwnTriggers"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 70182 "Kind OwnTriggers"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }

    trigger OnInsert()
    begin
    end;

    trigger OnModify()
    begin
    end;

    trigger OnDelete()
    begin
    end;

    trigger OnRename()
    begin
    end;
}

table 70132 "Open OwnTriggers"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70152 "Writes OwnTriggers"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched OwnTriggers", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched OwnTriggers"; RunTrigger: Boolean)
    var
        R: Record "Open OwnTriggers";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70172 "Inst OwnTriggers"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open OwnTriggers" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Watched: Record "Watched OwnTriggers";
        Ref: RecordRef;
        No: Integer;
    begin
        if Watched.IsEmpty() then;
        No := Database::"Kind OwnTriggers";
        Ref.Open(No);
        if Ref.FindFirst() then;
    end;
}
