table 70117 "Watched TemporaryRefTwoArgs"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 70137 "Open TemporaryRefTwoArgs"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70157 "Writes TemporaryRefTwoArgs"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched TemporaryRefTwoArgs", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched TemporaryRefTwoArgs"; RunTrigger: Boolean)
    var
        R: Record "Open TemporaryRefTwoArgs";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70177 "Inst TemporaryRefTwoArgs"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open TemporaryRefTwoArgs" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Watched: Record "Watched TemporaryRefTwoArgs";
        Ref: RecordRef;
        No: Integer;
    begin
        if Watched.IsEmpty() then;
        No := Database::"Watched TemporaryRefTwoArgs";
        Ref.Open(No, true);
        if Ref.FindFirst() then;
    end;
}
