// Not measured: nothing sends the other row before the re-read. Own codeunit, so no earlier refusal of "NB8993 Tests"
// skips it on main. The re-read sends row 1 before the other row is sent, so row 1 is below it (main computes the same).
codeunit 89936 "NB8993 Other Insert Only"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB8993 Steps";

    [Test]
    procedure OtherInsertOnly()
    var
        Row: Record "NB8993 Row";
        Later: Record "NB8993 Row";
        Other: Record "NB8993 Other";
        Other2: Record "NB8993 Other";
        Value: BigInteger;
    begin
        Steps.Clean();
        Row.Id := 1;
        Row.Insert();
        Steps.InsertOther(Other, '');
        Value := Steps.ReRead('get');
        Other2.Get(1);
        Later.Id := 2;
        Later.Insert();
        Later.Get(2);
        if Steps.Rel(Value, 0) <> 'greater' then
            Error('read/0 %1', Steps.Rel(Value, 0));
        if Steps.Rel(Value, Other2.SystemRowVersion) <> 'less' then
            Error('read/other %1', Steps.Rel(Value, Other2.SystemRowVersion));
        if Steps.Rel(Value, Later.SystemRowVersion) <> 'less' then
            Error('read/later %1', Steps.Rel(Value, Later.SystemRowVersion));
    end;
}
