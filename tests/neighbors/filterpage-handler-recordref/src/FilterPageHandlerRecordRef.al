table 78630 "FPN Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 78632 "FPN Named"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[10]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 78633 "FPN Flag"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Flag; Boolean) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 78631 "FPN Tests"
{
    Subtype = Test;

    var
        Mode: Text;
        Answer: Boolean;
        Seen: Text;

    [FilterPageHandler]
    procedure StepHandler(var RecRef: RecordRef): Boolean
    var
        Row: Record "FPN Row";
        Alias: RecordRef;
    begin
        if RecRef.Number() = 0 then
            Seen := 'not open'
        else
            Seen := RecRef.GetView(false);
        case Mode of
            'GetTable':
                begin
                    Row.SetFilter(Id, '7');
                    RecRef.GetTable(Row);
                end;
            'AliasGetTable':
                begin
                    Alias := RecRef;
                    Row.SetFilter(Id, '7');
                    RecRef.GetTable(Row);
                end;
            'SetFilter':
                RecRef.Field(1).SetFilter('7');
            'Close':
                RecRef.Close();
            'Open':
                RecRef.Open(Database::"FPN Row");
            'GetTableThenError':
                begin
                    Row.SetFilter(Id, '7');
                    RecRef.GetTable(Row);
                    Error('boom');
                end;
        end;
        exit(Answer);
    end;

    local procedure Build(var FPB: FilterPageBuilder)
    var
        Row: Record "FPN Row";
    begin
        Row.SetFilter(Id, '1..3');
        FPB.AddRecord('Rows', Row);
        FPB.AddFieldNo('Rows', 1);
    end;

    local procedure Run(var FPB: FilterPageBuilder; NewMode: Text; NewAnswer: Boolean)
    begin
        Mode := NewMode;
        Answer := NewAnswer;
        FPB.RunModal();
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    [Test]
    procedure BooleanFilterInTheNamedViewOfARecord()
    var
        Flag: Record "FPN Flag";
    begin
        Flag.SetRange(Flag, true);
        Expect('VERSION(1) SORTING(Id) WHERE(Flag=FILTER(true))', Flag.GetView(true));
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure CallerRefOpenedAgainBeforeRunStaysItsOwn()
    var
        FPB: FilterPageBuilder;
        CallerRef: RecordRef;
    begin
        CallerRef.Open(Database::"FPN Row");
        FPB.AddRecordRef('Rows', CallerRef);
        CallerRef.Close();
        CallerRef.Open(Database::"FPN Row");
        Run(FPB, 'SetFilter', true);
        Expect('', CallerRef.GetFilters());
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure CopyDoesNotTakeThatARunAnsweredTrue()
    var
        FPB: FilterPageBuilder;
        Copy: FilterPageBuilder;
    begin
        Build(FPB);
        Run(FPB, 'SetFilter', true);
        Copy := FPB;
        Run(Copy, '', true);
        Expect('VERSION(1) SORTING(Field1) WHERE(Field1=1(7))', Seen);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure SetFilterAnswerFalseThenRunAgainKeeps()
    var
        FPB: FilterPageBuilder;
    begin
        Build(FPB);
        Run(FPB, 'SetFilter', false);
        Run(FPB, '', true);
        Expect('VERSION(1) SORTING(Field1) WHERE(Field1=1(7))', Seen);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure GetTableMovesTheBuilder()
    var
        FPB: FilterPageBuilder;
    begin
        Build(FPB);
        Run(FPB, 'GetTable', true);
        Expect('VERSION(1) SORTING(Field1) WHERE(Field1=1(7))', FPB.GetView('Rows', false));
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure CopyOfTheBuilderSeesTheMove()
    var
        FPB: FilterPageBuilder;
        Copy: FilterPageBuilder;
    begin
        Build(FPB);
        Copy := FPB;
        Run(FPB, 'GetTable', true);
        Expect('VERSION(1) SORTING(Field1) WHERE(Field1=1(7))', Copy.GetView('Rows', false));
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure RecordRefOfTheCallerFollowsAfterRun()
    var
        FPB: FilterPageBuilder;
        CallerRef: RecordRef;
    begin
        CallerRef.Open(Database::"FPN Row");
        FPB.AddRecordRef('Rows', CallerRef);
        Run(FPB, 'GetTable', true);
        Expect('VERSION(1) SORTING(Field1) WHERE(Field1=1(7))', CallerRef.GetView(false));
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure AssignedAliasInHandlerThenGetTable()
    var
        FPB: FilterPageBuilder;
    begin
        Build(FPB);
        Run(FPB, 'AliasGetTable', true);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure CloseThenGetViewRaises()
    var
        FPB: FilterPageBuilder;
    begin
        Build(FPB);
        Run(FPB, 'Close', true);
        asserterror FPB.GetView('Rows', false);
        Expect('The record is not open.', GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure CloseThenAddFieldNo()
    var
        FPB: FilterPageBuilder;
    begin
        Build(FPB);
        Run(FPB, 'Close', true);
        FPB.AddFieldNo('Rows', 1);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure CloseAnswerFalseThenRunAgain()
    var
        FPB: FilterPageBuilder;
    begin
        Build(FPB);
        Run(FPB, 'Close', false);
        Run(FPB, '', true);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure SetFilterThenRunAgainStartsAsAdded()
    var
        FPB: FilterPageBuilder;
    begin
        Build(FPB);
        Run(FPB, 'SetFilter', true);
        Run(FPB, '', true);
        Expect('VERSION(1) SORTING(Field1) WHERE(Field1=1(1..3))', Seen);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure UntouchedThenRunAgainDropsSetView()
    var
        FPB: FilterPageBuilder;
        Row: Record "FPN Row";
    begin
        FPB.AddTable('Rows', Database::"FPN Row");
        Row.SetFilter(Id, '1..3');
        FPB.SetView('Rows', Row.GetView(false));
        Run(FPB, '', true);
        Run(FPB, '', true);
        Expect('VERSION(1) SORTING(Field1)', Seen);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure SetViewBetweenRunsIsDropped()
    var
        FPB: FilterPageBuilder;
        Row: Record "FPN Row";
    begin
        FPB.AddTable('Rows', Database::"FPN Row");
        Run(FPB, 'SetFilter', true);
        Row.SetFilter(Id, '9');
        FPB.SetView('Rows', Row.GetView(false));
        Run(FPB, '', true);
        Expect('VERSION(1) SORTING(Field1)', Seen);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure MovedAnswerFalseThenRunAgain()
    var
        FPB: FilterPageBuilder;
    begin
        Build(FPB);
        Run(FPB, 'GetTable', false);
        Run(FPB, '', true);
        Expect('VERSION(1) SORTING(Field1) WHERE(Field1=1(7))', Seen);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure CloseThenAddFieldNoWithAFilterRaises()
    var
        FPB: FilterPageBuilder;
    begin
        Build(FPB);
        Run(FPB, 'Close', true);
        asserterror FPB.AddFieldNo('Rows', 1, '4');
        Expect('The record is not open.', GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure CloseThenSetViewRaises()
    var
        FPB: FilterPageBuilder;
        Row: Record "FPN Row";
    begin
        Build(FPB);
        Run(FPB, 'Close', true);
        asserterror FPB.SetView('Rows', Row.GetView(false));
        Expect('The record is not open.', GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure CloseThenAddTableRaises()
    var
        FPB: FilterPageBuilder;
    begin
        Build(FPB);
        Run(FPB, 'Close', true);
        asserterror FPB.AddTable('Rows', Database::"FPN Row");
        Expect('A table that has the name Rows already exists with a different ID.', GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure ClearKeepsThatARunAnsweredTrue()
    var
        FPB: FilterPageBuilder;
    begin
        FPB.AddTable('Rows', Database::"FPN Row");
        Run(FPB, '', true);
        Clear(FPB);
        FPB.AddTable('Rows', Database::"FPN Row");
        FPB.AddFieldNo('Rows', 1, '2');
        Run(FPB, '', true);
        Expect('VERSION(1) SORTING(Field1)', Seen);
    end;

    local procedure ClearThenRun(var FPB: FilterPageBuilder)
    begin
        Clear(FPB);
        FPB.AddTable('Rows', Database::"FPN Row");
        Run(FPB, 'SetFilter', true);
    end;

    local procedure AssignThenRun(var FPB: FilterPageBuilder)
    var
        Other: FilterPageBuilder;
    begin
        Other.AddTable('Rows', Database::"FPN Row");
        FPB := Other;
        Run(FPB, 'SetFilter', true);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure ClearAndRunInAVarProcedureCounts()
    var
        FPB: FilterPageBuilder;
    begin
        ClearThenRun(FPB);
        Run(FPB, '', true);
        Expect('VERSION(1) SORTING(Field1)', Seen);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure AssignAndRunInAVarProcedureCounts()
    var
        FPB: FilterPageBuilder;
    begin
        AssignThenRun(FPB);
        Run(FPB, '', true);
        Expect('VERSION(1) SORTING(Field1)', Seen);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure ByValueBuilderRunTwice()
    var
        FPB: FilterPageBuilder;
    begin
        Build(FPB);
        RunByValue(FPB);
        RunByValue(FPB);
        Expect('VERSION(1) SORTING(Field1) WHERE(Field1=1(1..3))', Seen);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure RaiseAfterMoveKeepsTheMove()
    var
        FPB: FilterPageBuilder;
    begin
        Build(FPB);
        asserterror Run(FPB, 'GetTableThenError', true);
        Expect('VERSION(1) SORTING(Field1) WHERE(Field1=1(7))', FPB.GetView('Rows', false));
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure RaiseWithTheResultUsedAnswersFalse()
    var
        FPB: FilterPageBuilder;
    begin
        Build(FPB);
        Mode := 'GetTableThenError';
        if FPB.RunModal() then
            Error('answered true');
        Expect('boom', GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure CopyWhoseRunClosesKeepsBothViews()
    var
        FPB: FilterPageBuilder;
        Copy: FilterPageBuilder;
    begin
        Build(FPB);
        Copy := FPB;
        Run(Copy, 'Close', true);
        Expect('VERSION(1) SORTING(Field1) WHERE(Field1=1(1..3))', Copy.GetView('Rows', false));
        Expect('VERSION(1) SORTING(Field1) WHERE(Field1=1(1..3))', FPB.GetView('Rows', false));
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure CopyWhoseRunClosedHandsANotOpenRecordRefNext()
    var
        FPB: FilterPageBuilder;
        Copy: FilterPageBuilder;
    begin
        Build(FPB);
        Copy := FPB;
        Run(Copy, 'Close', true);
        Run(Copy, '', true);
        Expect('not open', Seen);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure CopyWhoseRunClosesLeavesTheCallersRecordRefOpen()
    var
        FPB: FilterPageBuilder;
        Copy: FilterPageBuilder;
        CallerRef: RecordRef;
    begin
        CallerRef.Open(Database::"FPN Row");
        CallerRef.Field(1).SetFilter('1..3');
        FPB.AddRecordRef('Rows', CallerRef);
        Copy := FPB;
        Run(Copy, 'Close', true);
        Expect('VERSION(1) SORTING(Field1) WHERE(Field1=1(1..3))', CallerRef.GetView(false));
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure ByValueRunThatClosesClosesTheBuilder()
    var
        FPB: FilterPageBuilder;
    begin
        Build(FPB);
        RunByValueClose(FPB);
        asserterror FPB.GetView('Rows', false);
        Expect('The record is not open.', GetLastErrorText());
    end;

    [Test]
    procedure BooleanFilterInTheNumericViewOfARecord()
    var
        Flag: Record "FPN Flag";
    begin
        Flag.SetRange(Flag, true);
        Expect('VERSION(1) SORTING(Field1) WHERE(Field2=1(1))', Flag.GetView(false));
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure CopyWithARecordRefWhoseRunMoves()
    var
        FPB: FilterPageBuilder;
        Copy: FilterPageBuilder;
        CallerRef: RecordRef;
    begin
        CallerRef.Open(Database::"FPN Row");
        FPB.AddRecordRef('Rows', CallerRef);
        Copy := FPB;
        Run(Copy, 'GetTable', true);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure MoveToATableWithoutOneOfTwoFilteredFields()
    var
        FPB: FilterPageBuilder;
        Named: Record "FPN Named";
    begin
        Named.SetFilter(Id, '1..3');
        Named.SetFilter(Name, 'n');
        FPB.AddRecord('Rows', Named);
        Run(FPB, 'GetTable', true);
        Run(FPB, '', true);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure CopyHandlerThatOpensTheClosedRecordRef()
    var
        FPB: FilterPageBuilder;
        Copy: FilterPageBuilder;
    begin
        Build(FPB);
        Copy := FPB;
        Run(Copy, 'Close', true);
        Run(Copy, 'Open', true);
    end;

    local procedure RunByValueClose(FPB: FilterPageBuilder)
    begin
        Run(FPB, 'Close', true);
    end;

    local procedure RunByValue(FPB: FilterPageBuilder)
    begin
        Run(FPB, 'SetFilter', true);
    end;
}
