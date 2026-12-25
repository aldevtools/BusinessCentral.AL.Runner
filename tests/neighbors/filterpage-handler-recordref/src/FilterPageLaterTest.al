table 78634 "FPN Holder Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }

    var
        FPB: FilterPageBuilder;

    procedure Name(NewCaption: Text)
    begin
        FPB.PageCaption(NewCaption);
    end;

    procedure Named(): Text
    begin
        exit(FPB.PageCaption());
    end;
}

codeunit 78635 "FPN Holder"
{
    var
        FPB: FilterPageBuilder;
        HolderRow: Record "FPN Holder Row";

    procedure Name(NewCaption: Text)
    begin
        FPB.PageCaption(NewCaption);
        HolderRow.Name(NewCaption);
    end;

    procedure Named(): Text
    begin
        exit(FPB.PageCaption());
    end;

    procedure RowNamed(): Text
    begin
        exit(HolderRow.Named());
    end;

    procedure Forget()
    begin
        ClearAll();
    end;
}

/// The tests run in this order: a test whose name ends in 2 reads what the test before it left in a global.
codeunit 78636 "FPN Later Tests"
{
    Subtype = Test;

    var
        CallerRef: RecordRef;
        LaterFPB: FilterPageBuilder;
        Mode: Text;
        NotSame: Label 'Expected <%1>, got <%2>.', Locked = true;

    [FilterPageHandler]
    procedure StepHandler(var RecRef: RecordRef): Boolean
    var
        Row: Record "FPN Row";
    begin
        case Mode of
            'SetFilter':
                RecRef.Field(1).SetFilter('7');
            'SetBoth':
                begin
                    RecRef.Field(1).SetFilter('7');
                    RecRef.Field(2).SetFilter('B');
                end;
            'GetTable':
                begin
                    Row.SetFilter(Id, '7');
                    RecRef.GetTable(Row);
                end;
            'Close':
                RecRef.Close();
        end;
        exit(true);
    end;

    local procedure Run(var FPB: FilterPageBuilder; NewMode: Text)
    begin
        Mode := NewMode;
        FPB.RunModal();
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error(NotSame, Expected, Actual);
    end;

    local procedure AssignByVar(var Target: FilterPageBuilder; var Source: FilterPageBuilder)
    begin
        Target := Source;
    end;

    local procedure AssignThenAdd(var Target: FilterPageBuilder; var Source: FilterPageBuilder)
    begin
        Target := Source;
        Look(Source);
        Target.AddTable('Rows', Database::"FPN Row");
        Expect('1', Format(Source.Count()));
    end;

    local procedure Look(var FPB: FilterPageBuilder)
    begin
        Expect('0', Format(FPB.Count()));
    end;

    local procedure AssignByValue(var Target: FilterPageBuilder; Source: FilterPageBuilder)
    begin
        Target := Source;
    end;

    local procedure OpenCaller(TableNo: Integer)
    begin
        Clear(LaterFPB);
        Clear(CallerRef);
        CallerRef.Open(TableNo);
        CallerRef.Field(1).SetFilter('1..3');
        if TableNo = Database::"FPN Named" then
            CallerRef.Field(2).SetFilter('A');
        LaterFPB.AddRecordRef('Rows', CallerRef);
    end;

    [Test]
    procedure ClearAllKeepsTheCaption()
    var
        Holder: Codeunit "FPN Holder";
    begin
        Holder.Name('Mine');
        Holder.Forget();
        Expect('Mine', Holder.Named());
    end;

    [Test]
    procedure ClearAllWithAGlobalRecordKeepsTheCaptionOfItsTable()
    var
        Holder: Codeunit "FPN Holder";
    begin
        Holder.Name('Mine');
        Holder.Forget();
        Expect('Mine', Holder.RowNamed());
    end;

    [Test]
    procedure ClearOfARecordKeepsTheCaptionOfItsTable()
    var
        HolderRow: Record "FPN Holder Row";
    begin
        HolderRow.Name('Mine');
        Clear(HolderRow);
        Expect('Mine', HolderRow.Named());
    end;

    [Test]
    procedure ResetOfARecordGivesTheDefaultCaption()
    var
        HolderRow: Record "FPN Holder Row";
        FPB: FilterPageBuilder;
    begin
        HolderRow.Name('Mine');
        HolderRow.Reset();
        Expect(FPB.PageCaption(), HolderRow.Named());
    end;

    [Test]
    procedure ClearAllWithoutACaptionGivesTheDefault()
    var
        Holder: Codeunit "FPN Holder";
        FPB: FilterPageBuilder;
    begin
        Holder.Forget();
        Expect(FPB.PageCaption(), Holder.Named());
    end;

    [Test]
    procedure ClearAllThenAnotherCaption()
    var
        Holder: Codeunit "FPN Holder";
    begin
        Holder.Name('Mine');
        Holder.Forget();
        Holder.Name('Other');
        Expect('Other', Holder.Named());
    end;

    [Test]
    procedure AssignedToItselfHasNoControls()
    var
        Row: Record "FPN Row";
        FPB: FilterPageBuilder;
    begin
        FPB.AddRecord('Rows', Row);
        FPB := FPB;
        Expect('0', Format(FPB.Count()));
    end;

    [Test]
    procedure AssignedToItselfNeedsNoHandler()
    var
        Row: Record "FPN Row";
        FPB: FilterPageBuilder;
    begin
        FPB.AddRecord('Rows', Row);
        FPB := FPB;
        Expect('false', Format(FPB.RunModal(), 0, 9));
    end;

    [Test]
    procedure NeverFilledRunsNoHandler()
    var
        FPB: FilterPageBuilder;
    begin
        Expect('false', Format(FPB.RunModal(), 0, 9));
    end;

    [Test]
    procedure ClearedRunsNoHandler()
    var
        Row: Record "FPN Row";
        FPB: FilterPageBuilder;
    begin
        FPB.AddRecord('Rows', Row);
        Clear(FPB);
        Expect('false', Format(FPB.RunModal(), 0, 9));
    end;

    [Test]
    procedure TwoControlsRefuse()
    var
        Row: Record "FPN Row";
        FPB: FilterPageBuilder;
    begin
        FPB.AddRecord('Rows', Row);
        FPB.AddRecord('More', Row);
        Expect('false', Format(FPB.RunModal(), 0, 9));
    end;

    [Test]
    procedure AssignedToItselfByVarHasNoControls()
    var
        Row: Record "FPN Row";
        FPB: FilterPageBuilder;
    begin
        FPB.AddRecord('Rows', Row);
        AssignByVar(FPB, FPB);
        Expect('0', Format(FPB.Count()));
    end;

    [Test]
    procedure AssignThenAddThroughTwoVarParamsKeepsOneBuilder()
    var
        Row: Record "FPN Row";
        FPB: FilterPageBuilder;
        Fresh: FilterPageBuilder;
    begin
        FPB.AddRecord('Rows', Row);
        AssignThenAdd(FPB, FPB);
        Fresh.AddTable('Rows', Database::"FPN Row");
        Expect('1', Format(FPB.Count()));
        Expect(Fresh.GetView('Rows', false), FPB.GetView('Rows', false));
    end;

    [Test]
    procedure AssignedToItselfByValueHasNoControls()
    var
        Row: Record "FPN Row";
        FPB: FilterPageBuilder;
    begin
        FPB.AddRecord('Rows', Row);
        AssignByValue(FPB, FPB);
        Expect('0', Format(FPB.Count()));
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure ThirdBuilderTakesTheClosedRecordRef()
    var
        Row: Record "FPN Row";
        FPB: FilterPageBuilder;
        Copy: FilterPageBuilder;
        Third: FilterPageBuilder;
    begin
        Row.SetFilter(Id, '1..3');
        FPB.AddRecord('Rows', Row);
        Copy := FPB;
        Run(Copy, 'Close');
        Third := Copy;
        Expect('1', Format(Third.Count()));
        Expect(FPB.GetView('Rows', false), Third.GetView('Rows', false));
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure RestartThenRead1()
    begin
        OpenCaller(Database::"FPN Row");
        Run(LaterFPB, 'SetFilter');
        Run(LaterFPB, '');
    end;

    [Test]
    procedure RestartThenRead2()
    begin
        Expect('1..3', CallerRef.Field(1).GetFilter());
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure RestartThenWriteAndRead1()
    begin
        OpenCaller(Database::"FPN Row");
        Run(LaterFPB, 'SetFilter');
        Run(LaterFPB, '');
    end;

    [Test]
    procedure RestartThenWriteAndRead2()
    begin
        CallerRef.Field(1).SetRange(4, 5);
        Expect('4..5', CallerRef.Field(1).GetFilter());
        Expect('Id: 4..5', CallerRef.GetFilters());
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure RestartOfTwoFiltersThenWriteOne1()
    begin
        OpenCaller(Database::"FPN Named");
        Run(LaterFPB, 'SetBoth');
        Run(LaterFPB, '');
    end;

    [Test]
    procedure RestartOfTwoFiltersThenWriteOne2()
    begin
        CallerRef.Field(1).SetRange(4, 5);
        Expect('A', CallerRef.Field(2).GetFilter());
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure RestartThenReset1()
    begin
        OpenCaller(Database::"FPN Row");
        Run(LaterFPB, 'SetFilter');
        Run(LaterFPB, '');
    end;

    [Test]
    procedure RestartThenReset2()
    begin
        CallerRef.Reset();
        Expect('', CallerRef.GetFilters());
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure MoveThenRead1()
    begin
        OpenCaller(Database::"FPN Row");
        Run(LaterFPB, 'GetTable');
    end;

    [Test]
    procedure MoveThenRead2()
    begin
        Expect('7', CallerRef.Field(1).GetFilter());
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure MoveThenOpenAgain1()
    begin
        OpenCaller(Database::"FPN Row");
        Run(LaterFPB, 'GetTable');
    end;

    [Test]
    procedure MoveThenOpenAgain2()
    begin
        CallerRef.Close();
        CallerRef.Open(Database::"FPN Row");
        Expect('', CallerRef.GetFilters());
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure CloseThenRead1()
    begin
        OpenCaller(Database::"FPN Row");
        Run(LaterFPB, 'Close');
    end;

    [Test]
    procedure CloseThenRead2()
    begin
        Expect('0', Format(CallerRef.Number()));
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure CloseThenOpenAgain1()
    begin
        OpenCaller(Database::"FPN Row");
        Run(LaterFPB, 'Close');
    end;

    [Test]
    procedure CloseThenOpenAgain2()
    begin
        Clear(CallerRef);
        CallerRef.Open(Database::"FPN Row");
        Expect('', CallerRef.GetFilters());
    end;

    [Test]
    procedure BooleanRangeInTheNumericViewOfARecord()
    var
        FlagRow: Record "FPN Flag";
        FilterView: Text;
    begin
        FlagRow.SetFilter(Flag, '%1..%2', false, true);
        FilterView := FlagRow.GetView(false);
        if StrPos(FilterView, '=1(0..1)') = 0 then
            Error(NotSame, '=1(0..1)', FilterView);
    end;
}
