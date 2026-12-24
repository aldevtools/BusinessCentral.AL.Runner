// The tests that never touch the Moved pair: flagged on main (the whole program was), clean on the head.
codeunit 50610 "MTM Clean Before"
{
    Subtype = Test;

    [Test]
    procedure PlainRecord_InsertGetCount()
    var
        Plain: Record "MTM Plain";
        Ref: RecordRef;
    begin
        Plain.Id := 7;
        Plain.Name := 'alpha';
        Plain.Insert();
        Plain.Get(7);
        Ref.Open(Database::"MTM Plain");
        if (Ref.Count() <> 1) or (Plain.Name <> 'alpha') then
            Error('plain');
    end;

    [Test]
    procedure ObjectRow_OfAnotherTable()
    var
        Obj: Record AllObj;
    begin
        Obj.Get(Obj."Object Type"::Table, Database::"MTM Plain");
        if Obj."Object Name" <> 'MTM Plain' then
            Error('object');
    end;

    [Test]
    procedure FieldRows_OfAnotherTable()
    var
        F: Record "Field";
    begin
        F.SetRange(TableNo, Database::"MTM Plain");
        F.SetRange("No.", 2);
        F.FindFirst();
        if F.FieldName <> 'Name' then
            Error('field');
    end;
}

// One test per way to use the pair: flagged on both sides.
codeunit 50611 "MTM Uses"
{
    Subtype = Test;

    [Test]
    procedure RecordVariable()
    var
        Row: Record "MTM Row";
    begin
        if not Row.IsEmpty() then
            Error('rows');
    end;

    [Test]
    procedure TemporaryRecord()
    var
        Row: Record "MTM Row" temporary;
    begin
        Row.Id := 1;
        Row.Insert();
        if Row.Count() <> 1 then
            Error('rows');
    end;

    [Test]
    procedure FieldAssignmentOnly()
    var
        Row: Record "MTM Row";
    begin
        Row.Name := 'x';
        if Row.Name <> 'x' then
            Error('name');
    end;

    [Test]
    procedure RecordRefOpenByNumber()
    var
        Ref: RecordRef;
    begin
        Ref.Open(50600);
        if Ref.Count() <> 0 then
            Error('rows');
    end;

    [Test]
    procedure PageOnThePair()
    var
        P: TestPage "MTM Page";
    begin
        P.OpenView();
        P.Close();
    end;

    [Test]
    procedure QueryOnThePair()
    var
        Q: Query "MTM Query";
    begin
        Q.Open();
        if Q.Read() then
            Error('rows');
        Q.Close();
    end;

    [Test]
    procedure ReportOnThePair()
    begin
        Report.Run(Report::"MTM Report", false);
    end;

    [Test]
    procedure RelationToThePair()
    var
        Reader: Record "MTM Reader";
    begin
        asserterror Reader.Validate("Row Id", 7);
    end;

    [Test]
    procedure FlowFieldOverThePair()
    var
        Reader: Record "MTM Reader";
    begin
        Reader.CalcFields(Rows);
        if Reader.Rows <> 0 then
            Error('rows');
    end;

    [Test]
    procedure FieldRowsOfThePair()
    var
        F: Record "Field";
    begin
        F.SetRange(TableNo, 50600);
        F.FindFirst();
    end;

    [Test]
    procedure ObjectRowOfThePair()
    var
        Obj: Record AllObj;
    begin
        Obj.Get(Obj."Object Type"::Table, 50600);
    end;
}

// A record the test codeunit's own global holds, and one a single instance holds: the later test reads it.
codeunit 50612 "MTM Held"
{
    Subtype = Test;

    var
        Row: Record "MTM Row";

    [Test]
    procedure Global_Fill()
    begin
        Row.Name := 'held';
    end;

    [Test]
    procedure Global_ReadByLaterTest()
    begin
        if Row.Name <> 'held' then
            Error('held');
    end;

    [Test]
    procedure SingleInstance_Fill()
    var
        S: Codeunit "MTM Single";
    begin
        S.Fill();
    end;

    [Test]
    procedure SingleInstance_ReadByLaterTest()
    var
        S: Codeunit "MTM Single";
    begin
        if S.Held() <> 'held' then
            Error('held');
    end;
}

// After the codeunits that used the pair: clean again.
codeunit 50613 "MTM Clean After"
{
    Subtype = Test;

    [Test]
    procedure PlainRecord_InsertGetCount()
    var
        Plain: Record "MTM Plain";
        Ref: RecordRef;
    begin
        Plain.Id := 7;
        Plain.Name := 'alpha';
        Plain.Insert();
        Plain.Get(7);
        Ref.Open(Database::"MTM Plain");
        if (Ref.Count() <> 1) or (Plain.Name <> 'alpha') then
            Error('plain');
    end;
}
