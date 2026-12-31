codeunit 60970 "PQ Company Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure Open()
    begin
        WorkDate(WorkDate() + 1);
    end;
}

codeunit 60971 "PQ Tests"
{
    Subtype = Test;

    // The ask for 2000000073 comes before the OnCompanyOpen subscribers, and BC sets the work date after it.
    [Test]
    procedure WorkDateTheFirstAskSees()
    var
        Day: Codeunit "PQ Work Date";
    begin
        Expect(Day.Get(), 'ask0;login1;');
    end;

    // An insert inside an ask asks nothing for its own table, and the row stays.
    [Test]
    procedure InsertInAnAskAsksNothing()
    var
        Nested: Codeunit "PQ Nested";
    begin
        Expect(Nested.Get(), 'insert;login;');
    end;

    [Test]
    procedure RowInsertedInAnAskStays()
    var
        Nested: Codeunit "PQ Nested";
        R: Record "PQ Written In Ask";
    begin
        Expect(CopyStr(Nested.Get(), 1, 6) + Format(R.Count()), 'insert1');
    end;

    // A manual binding made in the first ask gets the later asks of the login and those of the test.
    [Test]
    procedure BindingMadeInAnAskStays()
    var
        Asks: Codeunit "PQ Bound Asks";
        R: Record "PQ Written By Test";
    begin
        R.Insert();
        Expect(Asks.Get(), 'bind;9008;login;60902;');
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got <%1>, want <%2>', Got, Want);
    end;
}
