table 50820 "NB Blob Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Bin; Blob) { }
        field(3; Txt; Text[20]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// Each test names one shape next to the measured ones and fails with what `A<>B|A=B` gave when it is not the expected text.
codeunit 50820 "NB Blob Compare"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Cmp(var A: Record "NB Blob Row"; var B: Record "NB Blob Row"): Text
    var
        RA: RecordRef;
        RB: RecordRef;
    begin
        RA.GetTable(A);
        RB.GetTable(B);
        exit(Format(RA.Field(2).Value <> RB.Field(2).Value, 0, 9) + '|' + Format(RA.Field(2).Value = RB.Field(2).Value, 0, 9));
    end;

    local procedure Check(Expected: Text; Got: Text)
    begin
        if Got <> Expected then
            Error('got %1, expected %2', Got, Expected);
    end;

    local procedure Write(var Row: Record "NB Blob Row"; Content: Text)
    var
        OutS: OutStream;
    begin
        Row.Bin.CreateOutStream(OutS);
        OutS.WriteText(Content);
    end;

    local procedure NewRow(var Row: Record "NB Blob Row"; Id: Integer; Content: Text)
    begin
        Row.Init();
        Row.Id := Id;
        if Content <> '' then
            Write(Row, Content);
        Row.Insert();
    end;

    local procedure Seed()
    var
        Row: Record "NB Blob Row";
    begin
        Row.DeleteAll();
        NewRow(Row, 1, 'abc');
        NewRow(Row, 4, '');
    end;

    [Test]
    procedure InsertedThenModifiedWithoutWrite_AgainstGet()
    var
        A: Record "NB Blob Row";
        B: Record "NB Blob Row";
    begin
        Seed();
        NewRow(A, 20, 'abc');
        A.Txt := 'M';
        A.Modify();
        B.Get(20);
        Check('false|true', Cmp(A, B));
    end;

    [Test]
    procedure InsertedThenCalcFields_AgainstGet()
    var
        A: Record "NB Blob Row";
        B: Record "NB Blob Row";
    begin
        Seed();
        NewRow(A, 20, 'abc');
        A.CalcFields(Bin);
        B.Get(20);
        Check('true|false', Cmp(A, B));
    end;

    [Test]
    procedure CalculatedThenModifiedWithoutWrite_AgainstGet()
    var
        A: Record "NB Blob Row";
        B: Record "NB Blob Row";
    begin
        Seed();
        A.Get(1);
        A.CalcFields(Bin);
        A.Txt := 'M';
        A.Modify();
        B.Get(1);
        Check('false|true', Cmp(A, B));
    end;

    [Test]
    procedure TemporaryModifiedAfterWrite_AgainstGet()
    var
        T: Record "NB Blob Row" temporary;
        B: Record "NB Blob Row";
    begin
        Seed();
        T.Id := 31;
        T.Insert();
        Write(T, 'abc');
        T.Modify();
        B.Get(1);
        Check('false|true', Cmp(T, B));
    end;

    [Test]
    procedure InsertedThenWrittenAgain_AgainstGet()
    var
        A: Record "NB Blob Row";
        B: Record "NB Blob Row";
    begin
        Seed();
        NewRow(A, 20, 'abc');
        Write(A, 'abc');
        B.Get(20);
        Check('true|false', Cmp(A, B));
    end;

    [Test]
    procedure InsertedAgainstCalculatedOtherText()
    var
        A: Record "NB Blob Row";
        B: Record "NB Blob Row";
    begin
        Seed();
        NewRow(A, 20, 'xyz');
        B.Get(1);
        B.CalcFields(Bin);
        Check('true|false', Cmp(A, B));
    end;

    [Test]
    procedure RecordCopyOfInserted_AgainstCalculated()
    var
        A: Record "NB Blob Row";
        X: Record "NB Blob Row";
        B: Record "NB Blob Row";
    begin
        Seed();
        NewRow(A, 20, 'abc');
        X := A;
        B.Get(20);
        B.CalcFields(Bin);
        Check('false|true', Cmp(X, B));
    end;

    [Test]
    procedure FieldAssignedFromInserted_AgainstGet()
    var
        A: Record "NB Blob Row";
        X: Record "NB Blob Row";
        B: Record "NB Blob Row";
    begin
        Seed();
        NewRow(A, 20, 'abc');
        X.Bin := A.Bin;
        B.Get(20);
        Check('true|false', Cmp(X, B));
    end;

    [Test]
    procedure InsertedByVarParameter_AgainstGet()
    var
        A: Record "NB Blob Row";
        B: Record "NB Blob Row";
    begin
        Seed();
        NewRow(A, 20, 'abc');
        B.Get(20);
        Check('false|true', Cmp(A, B));
    end;

    [Test]
    procedure RecordRefInsertedWrite_AgainstGet()
    var
        A: Record "NB Blob Row";
        B: Record "NB Blob Row";
        Ref: RecordRef;
    begin
        Seed();
        A.Id := 20;
        Write(A, 'abc');
        Ref.GetTable(A);
        Ref.Insert();
        Ref.SetTable(A);
        B.Get(20);
        Check('false|true', Cmp(A, B));
    end;

    [Test]
    procedure FreshAgainstStoredContent()
    var
        A: Record "NB Blob Row";
        B: Record "NB Blob Row";
    begin
        Seed();
        B.Get(1);
        Check('true|false', Cmp(A, B));
    end;

    [Test]
    procedure RecordRefInsertWithoutSetTable_SourceAgainstGet()
    var
        A: Record "NB Blob Row";
        B: Record "NB Blob Row";
        Ref: RecordRef;
    begin
        Seed();
        A.Id := 20;
        Write(A, 'abc');
        Ref.GetTable(A);
        Ref.Insert();
        B.Get(20);
        Check('true|false', Cmp(A, B));
    end;

    [Test]
    procedure CopiedBeforeInsert_SourceAgainstGet()
    var
        A: Record "NB Blob Row";
        O: Record "NB Blob Row";
        B: Record "NB Blob Row";
    begin
        Seed();
        A.Id := 20;
        Write(A, 'abc');
        O := A;
        O.Insert();
        B.Get(20);
        Check('true|false', Cmp(A, B));
    end;

    [Test]
    procedure FailedInsert_AgainstGet()
    var
        A: Record "NB Blob Row";
        B: Record "NB Blob Row";
    begin
        Seed();
        A.Id := 1;
        Write(A, 'abc');
        if A.Insert() then
            Error('inserted');
        B.Get(1);
        Check('true|false', Cmp(A, B));
    end;

    [Test]
    procedure TransferredFromInserted_AgainstGet()
    var
        A: Record "NB Blob Row";
        X: Record "NB Blob Row";
        B: Record "NB Blob Row";
    begin
        Seed();
        NewRow(A, 20, 'abc');
        X.TransferFields(A);
        B.Get(20);
        Check('true|false', Cmp(X, B));
    end;

    [Test]
    procedure TransferredThenInserted_AgainstGet()
    var
        Src: Record "NB Blob Row";
        A: Record "NB Blob Row";
        B: Record "NB Blob Row";
    begin
        Seed();
        Src.Get(1);
        A.TransferFields(Src);
        A.Id := 20;
        A.Insert();
        B.Get(20);
        Check('false|true', Cmp(A, B));
    end;

    [Test]
    procedure WrittenEmptyThenInserted_AgainstGetEmpty()
    var
        A: Record "NB Blob Row";
        B: Record "NB Blob Row";
        OutS: OutStream;
    begin
        Seed();
        A.Id := 20;
        A.Bin.CreateOutStream(OutS);
        A.Insert();
        B.Get(4);
        Check('false|true', Cmp(A, B));
    end;

    [Test]
    procedure FreshAgainstStoredEmptyRow()
    var
        A: Record "NB Blob Row";
        B: Record "NB Blob Row";
    begin
        Seed();
        B.Get(4);
        Check('false|true', Cmp(A, B));
    end;
}
