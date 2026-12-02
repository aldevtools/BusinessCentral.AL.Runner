// A var callee assigns the parameter, the caller's GetTable reaches the assigned source (probe VarCalleeAssignsThenCallerGetTable).
codeunit 50015 "NB VW CalleeAssigns"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure CalleeAssignsVarParameter()
    var
        Row: Record "NB VW Row";
        Other: RecordRef;
        Ref: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Other.GetTable(Row);
        AssignFrom(Ref, Other);
        Row.Category := 7;
        Ref.GetTable(Row);
        Lib.Expect(Format(Other.Field(2).Value) + '/' + Format(Ref.Field(2).Value), '7/7');
    end;

    local procedure AssignFrom(var Ref: RecordRef; var Other: RecordRef)
    begin
        Ref := Other;
    end;
}
