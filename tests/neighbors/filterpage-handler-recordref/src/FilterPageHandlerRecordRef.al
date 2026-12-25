table 78630 "FPN Row"
{
    fields
    {
        field(1; Id; Integer) { }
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
    procedure UntouchedThenRunAgainKeepsSetView()
    var
        FPB: FilterPageBuilder;
        Row: Record "FPN Row";
    begin
        FPB.AddTable('Rows', Database::"FPN Row");
        Row.SetFilter(Id, '1..3');
        FPB.SetView('Rows', Row.GetView(false));
        Run(FPB, '', true);
        Run(FPB, '', true);
        Expect('VERSION(1) SORTING(Field1) WHERE(Field1=1(1..3))', Seen);
    end;

    [Test]
    [HandlerFunctions('StepHandler')]
    procedure SetViewBetweenRunsStays()
    var
        FPB: FilterPageBuilder;
        Row: Record "FPN Row";
    begin
        FPB.AddTable('Rows', Database::"FPN Row");
        Run(FPB, 'SetFilter', true);
        Row.SetFilter(Id, '9');
        FPB.SetView('Rows', Row.GetView(false));
        Run(FPB, '', true);
        Expect('VERSION(1) SORTING(Field1) WHERE(Field1=1(9))', Seen);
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
    end;
}
