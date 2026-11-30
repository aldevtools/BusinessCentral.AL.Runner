// A var callee closes the RecordRef after an inner var call: the caller's RecordRef is closed (no GetTable; the handle identity alone).
codeunit 50022 "NB VW CalleeCloses"
{
    Subtype = Test;
    EventSubscriberInstance = Manual;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB VW Lib";

    [Test]
    procedure CalleeClosesAfterInnerCall()
    var
        Row: Record "NB VW Row";
        Ref: RecordRef;
    begin
        Lib.Initialize();
        Row.Id := 1;
        Ref.GetTable(Row);
        CloseAfterInner(Ref);
        Lib.Expect(Format(Ref.Number), '0');
    end;

    local procedure CloseAfterInner(var Ref: RecordRef)
    begin
        Lib.Touch(Ref);
        Ref.Close();
    end;
}
