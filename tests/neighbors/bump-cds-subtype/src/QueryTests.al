query 50920 "NCS Single"
{
    elements
    {
        dataitem(Obj; AllObjWithCaption)
        {
            filter(SubtypeFilter; "Object Subtype") { }
            column(ObjId; "Object ID") { }
            column(Subtype; "Object Subtype") { }
        }
    }
}

query 50921 "NCS Left Outer"
{
    elements
    {
        dataitem(Driver; "NCS Driver")
        {
            column(No; "No.") { }
            dataitem(Obj; AllObjWithCaption)
            {
                DataItemLink = "Object ID" = Driver."Table ID";
                SqlJoinType = LeftOuterJoin;
                filter(SubtypeFilter; "Object Subtype") { }
                column(ObjId; "Object ID") { }
            }
        }
    }
}

query 50922 "NCS Full Outer"
{
    elements
    {
        dataitem(Driver; "NCS Driver")
        {
            column(No; "No.") { }
            dataitem(Obj; AllObjWithCaption)
            {
                DataItemLink = "Object ID" = Driver."Table ID";
                SqlJoinType = FullOuterJoin;
                filter(SubtypeFilter; "Object Subtype") { }
                column(ObjId; "Object ID") { }
            }
        }
    }
}

query 50923 "NCS Link To Code"
{
    elements
    {
        dataitem(Obj; AllObjWithCaption)
        {
            column(ObjId; "Object ID") { }
            dataitem(Driver; "NCS Driver")
            {
                DataItemLink = "Subtype Code" = Obj."Object Subtype";
                SqlJoinType = InnerJoin;
                column(No; "No.") { }
            }
        }
    }
}

query 50924 "NCS Own Table"
{
    elements
    {
        dataitem(Driver; "NCS Driver")
        {
            column(No; "No.") { }
        }
    }
}

// A query over AllObjWithCaption raises at Open, whatever it selects, filters or joins.
codeunit 50922 "NCS Query Tests"
{
    Subtype = Test;

    local procedure Raised()
    begin
        if GetLastErrorText() <> 'A query cannot be based on a virtual table. Please contact your system administrator.' then
            Error('raised %1', GetLastErrorText());
    end;

    [Test]
    procedure Single_Open()
    var
        Q: Query "NCS Single";
    begin
        asserterror Q.Open();
        Raised();
    end;

    [Test]
    procedure Single_FilterOnSubtype()
    var
        Q: Query "NCS Single";
    begin
        Q.SetRange(SubtypeFilter, 'CRM');
        asserterror Q.Open();
        Raised();
    end;

    [Test]
    procedure LeftOuter_FilterOnSubtype()
    var
        Q: Query "NCS Left Outer";
    begin
        Q.SetRange(SubtypeFilter, 'CRM');
        asserterror Q.Open();
        Raised();
    end;

    [Test]
    procedure FullOuter_FilterOnSubtype()
    var
        Q: Query "NCS Full Outer";
    begin
        Q.SetRange(SubtypeFilter, 'CRM');
        asserterror Q.Open();
        Raised();
    end;

    [Test]
    procedure LinkToCode_Open()
    var
        Q: Query "NCS Link To Code";
    begin
        asserterror Q.Open();
        Raised();
    end;

    [Test]
    procedure OwnTable_Opens()
    var
        Q: Query "NCS Own Table";
    begin
        Q.Open();
        if Q.Read() then
            Error('a row');
    end;
}
