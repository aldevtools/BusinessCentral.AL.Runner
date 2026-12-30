// The repro of al-runner issue 12399: all seven tests pass on Business Central (the reporter's run, 27 and 29 series).
table 59800 "Repro Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Amount; Decimal) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

interface "Repro Line Source"
{
    procedure BuildLines(RowCount: Integer): Variant;
}

codeunit 59800 "Repro Builder" implements "Repro Line Source"
{
    procedure BuildLines(RowCount: Integer): Variant
    var
        TempLine: Record "Repro Line" temporary;
        i: Integer;
    begin
        for i := 1 to RowCount do begin
            TempLine."Entry No." := i;
            TempLine.Amount := 10 * i;
            TempLine.Insert();
        end;
        exit(TempLine);
    end;
}

codeunit 59801 "Repro Lines"
{
    procedure CountRows(Lines: Variant): Integer
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(Lines);
        exit(RecRef.Count());
    end;

    procedure CountResultPassedOn(): Integer
    var
        Builder: Codeunit "Repro Builder";
    begin
        exit(CountRows(Builder.BuildLines(2)));
    end;

    procedure CountStoredResult(): Integer
    var
        Builder: Codeunit "Repro Builder";
        Lines: Variant;
    begin
        Lines := Builder.BuildLines(2);
        exit(CountRows(Lines));
    end;

    procedure CountStoredInterfaceResult(): Integer
    var
        Builder: Codeunit "Repro Builder";
        Source: Interface "Repro Line Source";
        Lines: Variant;
    begin
        Source := Builder;
        Lines := Source.BuildLines(2);
        exit(CountRows(Lines));
    end;

    procedure CountCopiedLocal(): Integer
    var
        Builder: Codeunit "Repro Builder";
        First: Variant;
        Second: Variant;
    begin
        First := Builder.BuildLines(2);
        Second := First;
        exit(CountRows(Second));
    end;

    procedure CountCopiedParameter(Lines: Variant): Integer
    var
        Copied: Variant;
    begin
        Copied := Lines;
        exit(CountRows(Copied));
    end;

    procedure SumStoredResultThroughEvent() Total: Decimal
    var
        Builder: Codeunit "Repro Builder";
        Lines: Variant;
    begin
        Lines := Builder.BuildLines(2);
        OnSumLines(Lines, Total);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSumLines(var TempLines: Record "Repro Line" temporary; var Total: Decimal)
    begin
    end;
}

codeunit 59802 "Repro Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Repro Lines", OnSumLines, '', false, false)]
    local procedure SumLines(var TempLines: Record "Repro Line" temporary; var Total: Decimal)
    begin
        if TempLines.FindSet() then
            repeat
                Total += TempLines.Amount;
            until TempLines.Next() = 0;
    end;
}

codeunit 59803 "Repro Variant Temp Tests"
{
    Subtype = Test;

    var
        Lines: Codeunit "Repro Lines";
        Builder: Codeunit "Repro Builder";

    [Test]
    procedure ResultPassedOnKeepsRows()
    begin
        Check(2, Lines.CountResultPassedOn());
    end;

    [Test]
    procedure ResultStoredInCodeunitKeepsRows()
    begin
        Check(2, Lines.CountStoredResult());
    end;

    [Test]
    procedure InterfaceResultStoredInCodeunitKeepsRows()
    begin
        Check(2, Lines.CountStoredInterfaceResult());
    end;

    [Test]
    procedure LocalVariantCopiedInCodeunitKeepsRows()
    begin
        Check(2, Lines.CountCopiedLocal());
    end;

    [Test]
    procedure ParameterCopiedInCodeunitKeepsRows()
    var
        TempLine: Record "Repro Line" temporary;
    begin
        TempLine."Entry No." := 1;
        TempLine.Insert();
        TempLine."Entry No." := 2;
        TempLine.Insert();
        Check(2, Lines.CountCopiedParameter(TempLine));
    end;

    [Test]
    procedure ResultStoredThenEventSeesRows()
    begin
        Check(30, Lines.SumStoredResultThroughEvent());
    end;

    [Test]
    procedure ResultOfProcedureWithParameterStoredInTestKeepsRows()
    var
        Stored: Variant;
    begin
        Stored := Builder.BuildLines(2);
        Check(2, Lines.CountRows(Stored));
    end;

    local procedure Check(Expected: Decimal; Actual: Decimal)
    begin
        if Actual <> Expected then
            Error('Expected %1, got %2', Expected, Actual);
    end;
}
