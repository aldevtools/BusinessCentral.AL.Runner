// Shapes next to the measured Mark and MarkedOnly cells of CalcSums, Truncate and RecordRef.SetTable.
table 69940 "MK Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Amount; Decimal) { }
    }

    keys
    {
        key(PK; "No.") { SumIndexFields = Amount; }
    }
}

table 69941 "MK Triggered Row"
{
    fields
    {
        field(1; "No."; Integer) { }
    }

    keys
    {
        key(PK; "No.") { }
    }
}

table 69944 "MK Auto Row"
{
    fields
    {
        field(1; "No."; Integer) { AutoIncrement = true; }
    }

    keys
    {
        key(PK; "No.") { }
    }
}

codeunit 69942 "MK Database Triggers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"MK Triggered Row" then
            OnDatabaseDelete := true;
    end;
}

// Its own codeunit: main refuses this shape, and the tests after a refused one would all differ.
codeunit 69945 "MK Triggered Filter Tests"
{
    Subtype = Test;

    [Test]
    procedure Truncate_DatabaseDeleteTrigger_Filtered()
    var
        Row: Record "MK Triggered Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row."No." := I;
            Row.Insert();
        end;
        Row.SetRange("No.", 2, 3);
        Row.Truncate();
        Row.Reset();
        if Row.Count() <> 1 then
            Error('Expected <1>, got <%1>', Row.Count());
    end;
}

codeunit 69943 "MK Marks Tests"
{
    Subtype = Test;

    [Test]
    procedure Sum_MarkedOnly_OneMarked()
    var
        Row: Record "MK Row";
    begin
        Seed();
        MarkRow(Row, 2);
        Row.MarkedOnly(true);
        Row.CalcSums(Amount);
        Check('20', Format(Row.Amount));
    end;

    [Test]
    procedure Sum_MarkedOnly_AllMarked()
    var
        Row: Record "MK Row";
    begin
        Seed();
        MarkRow(Row, 1);
        MarkRow(Row, 2);
        MarkRow(Row, 3);
        Row.MarkedOnly(true);
        Row.CalcSums(Amount);
        Check('60', Format(Row.Amount));
    end;

    [Test]
    procedure Sum_FieldRef_MarkedOnly()
    var
        RecRef: RecordRef;
        FldRef: FieldRef;
    begin
        Seed();
        RecRef.Open(Database::"MK Row");
        RecRef.FindLast();
        RecRef.Mark(true);
        RecRef.MarkedOnly(true);
        FldRef := RecRef.Field(2);
        FldRef.CalcSum();
        Check('30', Format(FldRef.Value));
    end;

    [Test]
    procedure Truncate_MarkedOnly_OneMarked()
    var
        Row: Record "MK Row";
    begin
        Seed();
        MarkRow(Row, 2);
        Row.MarkedOnly(true);
        Row.Truncate();
        Check('only=Yes left=1 3 ', StrSubstNo('only=%1 %2', Row.MarkedOnly(), Left()));
    end;

    [Test]
    procedure Truncate_MarkedOnly_NoneMarked()
    var
        Row: Record "MK Row";
    begin
        Seed();
        Row.MarkedOnly(true);
        Row.Truncate();
        Check('left=1 2 3 ', Left());
    end;

    [Test]
    procedure Truncate_MarkedOnly_AllMarked()
    var
        Row: Record "MK Row";
    begin
        Seed();
        MarkRow(Row, 1);
        MarkRow(Row, 2);
        MarkRow(Row, 3);
        Row.MarkedOnly(true);
        Row.Truncate();
        Check('left=', Left());
    end;

    [Test]
    procedure Truncate_MarkedOnly_AndFilter()
    var
        Row: Record "MK Row";
    begin
        Seed();
        MarkRow(Row, 1);
        MarkRow(Row, 2);
        Row.MarkedOnly(true);
        Row.SetRange("No.", 2, 3);
        Row.Truncate();
        Check('left=1 3 ', Left());
    end;

    [Test]
    procedure Truncate_MarkedOnly_ThenError_RowsBack()
    var
        Row: Record "MK Row";
    begin
        Seed();
        Commit();
        MarkRow(Row, 2);
        Row.MarkedOnly(true);
        Row.Truncate();
        asserterror Error('back');
        Check('left=1 2 3 ', Left());
    end;

    [Test]
    procedure Truncate_MarkedOnly_ArgumentFalse()
    var
        Row: Record "MK Row";
    begin
        Seed();
        MarkRow(Row, 2);
        Row.MarkedOnly(true);
        Row.Truncate(false);
        Check('left=1 3 ', Left());
    end;

    [Test]
    procedure Truncate_MarkedOnly_ResultUsed()
    var
        Row: Record "MK Row";
        Done: Boolean;
    begin
        Seed();
        MarkRow(Row, 2);
        Row.MarkedOnly(true);
        Done := Row.Truncate();
        Check('left=1 3 ', Left());
    end;

    [Test]
    procedure RecordRef_Truncate_MarkedOnTheRef()
    var
        RecRef: RecordRef;
        Field: FieldRef;
    begin
        Seed();
        RecRef.Open(Database::"MK Row");
        Field := RecRef.Field(1);
        Field.SetRange(2);
        RecRef.FindFirst();
        RecRef.Mark(true);
        Field.SetRange();
        RecRef.MarkedOnly(true);
        RecRef.Truncate();
        Check('left=1 3 ', Left());
    end;

    [Test]
    procedure RecordRef_Truncate_MarksFromGetTable()
    var
        Row: Record "MK Row";
        RecRef: RecordRef;
    begin
        Seed();
        MarkRow(Row, 2);
        Row.MarkedOnly(true);
        RecRef.GetTable(Row);
        RecRef.Truncate(true);
        Check('left=1 3 ', Left());
    end;

    [Test]
    procedure Truncate_MarkedOnly_DatabaseDeleteTrigger()
    var
        Row: Record "MK Triggered Row";
        I: Integer;
    begin
        for I := 1 to 3 do begin
            Row."No." := I;
            Row.Insert();
        end;
        Row.Get(2);
        Row.Mark(true);
        Row.MarkedOnly(true);
        Row.Truncate();
        Row.Reset();
        Check('2', Format(Row.Count()));
    end;

    [Test]
    procedure Counter_AfterFilteredTruncate()
    var
        Row: Record "MK Auto Row";
    begin
        SeedAuto(Row);
        Row.SetRange("No.", 2, 3);
        Row.Truncate();
        Check('2', Format(NextAuto()));
    end;

    [Test]
    procedure Counter_AfterTruncateOfAll()
    var
        Row: Record "MK Auto Row";
    begin
        SeedAuto(Row);
        Row.Truncate();
        Check('1', Format(NextAuto()));
    end;

    [Test]
    procedure Counter_MarkedOnly_NoMark_Kept()
    var
        Row: Record "MK Auto Row";
    begin
        SeedAuto(Row);
        Row.MarkedOnly(true);
        Row.Truncate();
        Check('4', Format(NextAuto()));
    end;

    [Test]
    procedure Counter_ResetFalse_Kept()
    var
        Row: Record "MK Auto Row";
    begin
        SeedAuto(Row);
        Row.Truncate(false);
        Check('4', Format(NextAuto()));
    end;

    [Test]
    procedure Counter_TruncateWithoutInsert()
    var
        Row: Record "MK Auto Row";
    begin
        SeedAuto(Row);
        Row.Truncate();
        Check('0', Format(Row.Count()));
    end;

    [Test]
    procedure SetTable_ThroughVariantParameter()
    var
        Source: Record "MK Row";
    begin
        Seed();
        MarkRow(Source, 2);
        Source.MarkedOnly(true);
        Check('only=Yes count=1', SetTableOfVariant(Source));
    end;

    local procedure SetTableOfVariant(Source: Variant): Text
    var
        Target: Record "MK Row";
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Source);
        RecRef.SetTable(Target);
        exit(State(Target));
    end;

    local procedure SeedAuto(var Row: Record "MK Auto Row")
    var
        I: Integer;
    begin
        Row.DeleteAll();
        Row.Truncate(true);
        for I := 1 to 3 do begin
            Row."No." := 0;
            Row.Insert();
        end;
        Row.Reset();
    end;

    local procedure NextAuto(): Integer
    var
        Row: Record "MK Auto Row";
    begin
        Row.Insert();
        exit(Row."No.");
    end;

    [Test]
    procedure Truncate_Temporary_MarkedOnly()
    var
        Row: Record "MK Row" temporary;
    begin
        SeedInto(Row);
        MarkRow(Row, 2);
        Row.MarkedOnly(true);
        asserterror Row.Truncate();
        Check('Temporary tables does not support truncation.', GetLastErrorText());
    end;

    [Test]
    procedure DeleteAll_MarkedOnly()
    var
        Row: Record "MK Row";
    begin
        Seed();
        MarkRow(Row, 2);
        Row.MarkedOnly(true);
        Row.DeleteAll();
        Check('left=1 3 ', Left());
    end;

    [Test]
    procedure SetTable_MarkedOnly_FromRecord()
    var
        Source: Record "MK Row";
        Target: Record "MK Row";
        RecRef: RecordRef;
    begin
        Seed();
        MarkRow(Source, 2);
        Source.MarkedOnly(true);
        RecRef.GetTable(Source);
        RecRef.SetTable(Target);
        Check('only=Yes count=1', State(Target));
    end;

    [Test]
    procedure SetTable_SameMarksOnBoth()
    var
        Target: Record "MK Row";
        RecRef: RecordRef;
    begin
        Seed();
        MarkRow(Target, 2);
        RecRef.GetTable(Target);
        RecRef.SetTable(Target);
        Target.MarkedOnly(true);
        Check('only=Yes count=1', State(Target));
    end;

    [Test]
    procedure SetTable_UnmarkedSource_MarkedTarget()
    var
        Source: Record "MK Row";
        Target: Record "MK Row";
        RecRef: RecordRef;
    begin
        Seed();
        MarkRow(Target, 2);
        Target.MarkedOnly(true);
        Source.FindFirst();
        RecRef.GetTable(Source);
        RecRef.SetTable(Target);
        Check('only=No count=3', State(Target));
    end;

    [Test]
    procedure CopyFilters_KeepsTargetMarks()
    var
        Source: Record "MK Row";
        Target: Record "MK Row";
    begin
        Seed();
        MarkRow(Source, 1);
        Source.MarkedOnly(true);
        MarkRow(Target, 2);
        Target.CopyFilters(Source);
        Check('only=No count=3', State(Target));
    end;

    [Test]
    procedure Copy_CarriesMarks()
    var
        Source: Record "MK Row";
        Target: Record "MK Row";
    begin
        Seed();
        MarkRow(Source, 2);
        Source.MarkedOnly(true);
        Target.Copy(Source);
        Check('only=Yes count=1', State(Target));
    end;

    local procedure Seed()
    var
        Row: Record "MK Row";
    begin
        Row.DeleteAll();
        SeedInto(Row);
    end;

    local procedure SeedInto(var Row: Record "MK Row")
    var
        I: Integer;
    begin
        for I := 1 to 3 do begin
            Row.Init();
            Row."No." := I;
            Row.Amount := I * 10;
            Row.Insert();
        end;
        Row.Reset();
    end;

    local procedure MarkRow(var Row: Record "MK Row"; No: Integer)
    begin
        Row.Get(No);
        Row.Mark(true);
    end;

    local procedure State(var Row: Record "MK Row"): Text
    begin
        exit(StrSubstNo('only=%1 count=%2', Row.MarkedOnly(), Row.Count()));
    end;

    local procedure Left() Result: Text
    var
        Row: Record "MK Row";
    begin
        Result := 'left=';
        if Row.FindSet() then
            repeat
                Result += Format(Row."No.") + ' ';
            until Row.Next() = 0;
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected <%1>, got <%2>', Expected, Actual);
    end;
}
