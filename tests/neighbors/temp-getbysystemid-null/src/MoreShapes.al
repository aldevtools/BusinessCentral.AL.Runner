// Review shapes of al-runner pull request 9600, measured by corpus pull request 1675: a TableType = Temporary table, a page
// Rec with SourceTableTemporary (through the page's own procedure, the page not opened), another filter group, marks, an ad
// hoc key, SetAscending on one field and a RecordRef in the statement form all read the first null row. The Boolean form
// through a RecordRef is not measured and keeps main's answer: not found.
table 50442 "NGN Temp Only"
{
    TableType = Temporary;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

page 50444 "NGN Temp List"
{
    PageType = List;
    SourceTable = "NGN Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = Lists;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    // Inserts B1 and B0 into the page's temporary Rec, then GetBySystemId of the null Guid as a statement.
    procedure ReadNull(): Code[20]
    var
        Id: Guid;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec.Init();
        Rec."No." := 'B1';
        Rec.Insert();
        Rec.Init();
        Rec."No." := 'B0';
        Rec.Insert();
        Rec.Init();
        Rec."No." := '';
        Rec.GetBySystemId(Id);
        exit(Rec."No.");
    end;
}

codeunit 50445 "NGN More Tests"
{
    Subtype = Test;

    local procedure Seed(var T: Record "NGN Row" temporary)
    begin
        T.Reset();
        T.DeleteAll();
        T.Init();
        T."No." := 'B1';
        T.Name := 'aa';
        T.Insert();
        T.Init();
        T."No." := 'B0';
        T.Name := 'zz';
        T.Insert();
    end;

    // The statement form, as the corpus cells call it.
    local procedure Outcome(var T: Record "NGN Row" temporary): Text
    var
        Id: Guid;
    begin
        T.GetBySystemId(Id);
        exit(T."No.");
    end;

    local procedure Expect(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Read %1, expected %2', Actual, Expected);
    end;

    [Test]
    procedure TableTypeTemporary_Reads()
    var
        T: Record "NGN Temp Only";
        Id: Guid;
    begin
        T.Init();
        T."No." := 'B1';
        T.Insert();
        T.Init();
        T."No." := 'B0';
        T.Insert();
        Clear(T);
        T.GetBySystemId(Id);
        Expect(T."No.", 'B0');
    end;

    [Test]
    procedure PageRecSourceTableTemporary_Reads()
    var
        P: Page "NGN Temp List";
    begin
        Expect(P.ReadNull(), 'B0');
    end;

    [Test]
    procedure OtherFilterGroup_Reads()
    var
        T: Record "NGN Row" temporary;
    begin
        Seed(T);
        Clear(T);
        T.FilterGroup(2);
        T.SetRange("No.", 'B1');
        Expect(Outcome(T), 'B0');
    end;

    [Test]
    procedure MarkedOnly_Reads()
    var
        T: Record "NGN Row" temporary;
    begin
        Seed(T);
        T.Get('B1');
        T.Mark(true);
        T.MarkedOnly(true);
        Expect(Outcome(T), 'B0');
    end;

    [Test]
    procedure AdHocKey_Reads()
    var
        T: Record "NGN Row" temporary;
    begin
        Seed(T);
        Clear(T);
        T.SetCurrentKey("No.", Name);
        Expect(Outcome(T), 'B0');
    end;

    [Test]
    procedure SetAscendingOneField_Reads()
    var
        T: Record "NGN Row" temporary;
    begin
        Seed(T);
        Clear(T);
        T.SetAscending("No.", false);
        Expect(Outcome(T), 'B0');
    end;

    [Test]
    procedure RecordRef_Reads()
    var
        T: Record "NGN Row" temporary;
        R: RecordRef;
        Id: Guid;
    begin
        Seed(T);
        Clear(T);
        R.GetTable(T);
        R.GetBySystemId(Id);
        Expect(Format(R.Field(1).Value), 'B0');
    end;

    [Test]
    procedure RecordRefBoolean_KeepsMiss()
    var
        T: Record "NGN Row" temporary;
        R: RecordRef;
        Id: Guid;
    begin
        Seed(T);
        Clear(T);
        R.GetTable(T);
        if R.GetBySystemId(Id) then
            Error('Found %1', Format(R.Field(1).Value));
    end;
}
