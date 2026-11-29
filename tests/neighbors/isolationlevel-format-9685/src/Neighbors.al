// Neighbors of the IsolationLevel Format rule (al-builtins format.rs `isolation_level_text`): one test per value, Format
// number, length and source the rule reads. Each test raises its answer as an error, as the reporter's repro does.
codeunit 51002 "Iso Format Neighbors"
{
    Subtype = Test;

    local procedure All(V: IsolationLevel): Text
    begin
        exit(Format(V) + '|' + Format(V, 0, 0) + '|' + Format(V, 0, 1) + '|' + Format(V, 0, 2) + '|' + Format(V, 0, 9));
    end;

    [Test]
    procedure DefaultAllNumbers()
    begin
        Error('V:[%1]', All(IsolationLevel::Default));
    end;

    [Test]
    procedure ReadUncommittedAllNumbers()
    begin
        Error('V:[%1]', All(IsolationLevel::ReadUncommitted));
    end;

    [Test]
    procedure ReadUncommittedFormat2()
    begin
        Error('V:[%1]', Format(IsolationLevel::ReadUncommitted, 0, 2));
    end;

    [Test]
    procedure ReadUncommittedFormat9()
    begin
        Error('V:[%1]', Format(IsolationLevel::ReadUncommitted, 0, 9));
    end;

    [Test]
    procedure ReadUncommittedFormat0And1()
    begin
        Error('V:[%1]', Format(IsolationLevel::ReadUncommitted) + '|' + Format(IsolationLevel::ReadUncommitted, 0, 0) + '|' + Format(IsolationLevel::ReadUncommitted, 0, 1));
    end;

    [Test]
    procedure ReadCommittedFormat2()
    begin
        Error('V:[%1]', Format(IsolationLevel::ReadCommitted, 0, 2));
    end;

    [Test]
    procedure RepeatableReadFormat2()
    begin
        Error('V:[%1]', Format(IsolationLevel::RepeatableRead, 0, 2));
    end;

    [Test]
    procedure UpdLockFormat2()
    begin
        Error('V:[%1]', Format(IsolationLevel::UpdLock, 0, 2));
    end;

    [Test]
    procedure ReadCommittedFormat9()
    begin
        Error('V:[%1]', Format(IsolationLevel::ReadCommitted, 0, 9));
    end;

    [Test]
    procedure RepeatableReadFormat9()
    begin
        Error('V:[%1]', Format(IsolationLevel::RepeatableRead, 0, 9));
    end;

    [Test]
    procedure UpdLockFormat9()
    begin
        Error('V:[%1]', Format(IsolationLevel::UpdLock, 0, 9));
    end;

    [Test]
    procedure RecordReadCommittedFormat9()
    var
        Row: Record "Iso Row";
    begin
        Row.ReadIsolation := IsolationLevel::ReadCommitted;
        Error('V:[%1]', Format(Row.ReadIsolation, 0, 9));
    end;

    [Test]
    procedure RecordRefReadUncommittedFormat9()
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(Database::"Iso Row");
        RecRef.ReadIsolation := IsolationLevel::ReadUncommitted;
        Error('V:[%1]', Format(RecRef.ReadIsolation, 0, 9));
    end;

    [Test]
    procedure EvaluateOrdinal1Format2()
    var
        V: IsolationLevel;
    begin
        Evaluate(V, '1');
        Error('V:[%1]', Format(V, 0, 2));
    end;

    [Test]
    procedure ReadUncommittedLength5Format9()
    begin
        Error('V:[%1]', Format(IsolationLevel::ReadUncommitted, 5, 9));
    end;

    [Test]
    procedure ReadUncommittedLength5Format2()
    begin
        Error('V:[%1]', Format(IsolationLevel::ReadUncommitted, 5, 2));
    end;

    [Test]
    procedure ReadUncommittedLength5Format0()
    begin
        Error('V:[%1]', Format(IsolationLevel::ReadUncommitted, 5, 0));
    end;

    [Test]
    procedure UpdLockLength5Format9()
    begin
        Error('V:[%1]', Format(IsolationLevel::UpdLock, 5, 9));
    end;

    [Test]
    procedure DefaultLength5Format2()
    begin
        Error('V:[%1]', Format(IsolationLevel::Default, 5, 2));
    end;

    [TryFunction]
    local procedure TryEval(Src: Text)
    var
        V: IsolationLevel;
    begin
        Evaluate(V, Src);
    end;

    [Test]
    procedure EvaluateStatement5Text()
    begin
        if TryEval('5') then;
        Error('V:[%1]', GetLastErrorText());
    end;

    [Test]
    procedure EvaluateStatement10Text()
    begin
        if TryEval('10') then;
        Error('V:[%1]', GetLastErrorText());
    end;

    [Test]
    procedure EvaluateStatement5Code()
    begin
        if TryEval('5') then;
        Error('V:[%1]', GetLastErrorCode());
    end;

    [Test]
    procedure EvaluateStatement11Text()
    begin
        if TryEval('11') then;
        Error('V:[%1]', GetLastErrorText());
    end;

    [Test]
    procedure EvaluateStatementBlank5Text()
    begin
        if TryEval(' 5') then;
        Error('V:[%1]', GetLastErrorText());
    end;

    [Test]
    procedure EvaluateStatementNopeText()
    begin
        if TryEval('Nope') then;
        Error('V:[%1]', GetLastErrorText());
    end;

    [Test]
    procedure EvaluateResultUsed5()
    var
        V: IsolationLevel;
    begin
        Error('V:[%1]', Evaluate(V, '5'));
    end;

    [Test]
    procedure EvaluateStatement5Uncaught()
    var
        V: IsolationLevel;
    begin
        Evaluate(V, '5');
    end;
}
