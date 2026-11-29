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
    procedure EvaluateStatement5Asserterror()
    var
        V: IsolationLevel;
    begin
        asserterror Evaluate(V, '5');
        Error('V:[%1]', GetLastErrorText());
    end;

    [Test]
    procedure VariantReadUncommittedFormat2()
    var
        X: Variant;
    begin
        X := IsolationLevel::ReadUncommitted;
        Error('V:[%1]', Format(X, 0, 2));
    end;

    [Test]
    procedure TemplateReadUncommittedStandard2()
    begin
        Error('V:[%1]', Format(IsolationLevel::ReadUncommitted, 0, '<Standard Format,2>'));
    end;
}

// The cells that refuse on the head build mid-run, each in its own codeunit, so no refusal hides another cell.
codeunit 51003 "Iso Evaluate Code"
{
    Subtype = Test;

    [TryFunction]
    local procedure TryEval(Src: Text)
    var
        V: IsolationLevel;
    begin
        Evaluate(V, Src);
    end;

    [Test]
    procedure EvaluateStatement5Code()
    begin
        if TryEval('5') then;
        Error('V:[%1]', GetLastErrorCode());
    end;
}

codeunit 51007 "Iso Evaluate Uncaught"
{
    Subtype = Test;

    [Test]
    procedure EvaluateStatement5Uncaught()
    var
        V: IsolationLevel;
    begin
        Evaluate(V, '5');
    end;
}

codeunit 51004 "Iso Evaluate Used"
{
    Subtype = Test;

    [Test]
    procedure EvaluateResultUsed5()
    var
        V: IsolationLevel;
    begin
        Error('V:[%1]', Evaluate(V, '5'));
    end;
}

table 51005 "Iso Opt Row"
{
    fields
    {
        field(1; "Key"; Integer) { }
        field(2; Plain; Option) { OptionMembers = Default,ReadUncommitted,ReadCommitted,RepeatableRead,UpdLock; }
        field(3; Captioned; Option)
        {
            OptionMembers = Default,ReadUncommitted,ReadCommitted,RepeatableRead,UpdLock;
            OptionCaption = 'Default,ReadUncommitted,ReadCommitted,RepeatableRead,UpdLock';
        }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

// A user Option with the IsolationLevel members (no IsolationLevel value), and an IsolationLevel global or `var` parameter as the
// Evaluate target (not the measured local): every cell gives main's answer.
codeunit 51006 "Iso User Option Neighbors"
{
    Subtype = Test;

    var
        GlobalLevel: IsolationLevel;

    [Test]
    procedure UserOptionSameMembersFormat2()
    var
        V: Option Default,ReadUncommitted,ReadCommitted,RepeatableRead,UpdLock;
    begin
        V := V::ReadUncommitted;
        Error('V:[%1]', Format(V, 0, 2));
    end;

    [Test]
    procedure UserOptionSameMembersFormat9()
    var
        V: Option Default,ReadUncommitted,ReadCommitted,RepeatableRead,UpdLock;
    begin
        V := V::ReadUncommitted;
        Error('V:[%1]', Format(V, 0, 9));
    end;

    [Test]
    procedure UserOptionReadCommittedFormat9()
    var
        V: Option Default,ReadUncommitted,ReadCommitted,RepeatableRead,UpdLock;
    begin
        V := V::ReadCommitted;
        Error('V:[%1]', Format(V, 0, 9));
    end;

    [TryFunction]
    local procedure TryEvalUserOption(Src: Text)
    var
        V: Option Default,ReadUncommitted,ReadCommitted,RepeatableRead,UpdLock;
    begin
        Evaluate(V, Src);
    end;

    [Test]
    procedure UserOptionSameMembersEvaluate5()
    begin
        if TryEvalUserOption('5') then;
        Error('V:[%1]', GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryEvalPlainField(var Row: Record "Iso Opt Row"; Src: Text)
    begin
        Evaluate(Row.Plain, Src);
    end;

    [Test]
    procedure UserOptionFieldEvaluate5()
    var
        Row: Record "Iso Opt Row";
    begin
        if TryEvalPlainField(Row, '5') then;
        Error('V:[%1]', GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryEvalCaptionedField(var Row: Record "Iso Opt Row"; Src: Text)
    begin
        Evaluate(Row.Captioned, Src);
    end;

    [Test]
    procedure UserOptionCaptionedFieldEvaluate5()
    var
        Row: Record "Iso Opt Row";
    begin
        if TryEvalCaptionedField(Row, '5') then;
        Error('V:[%1]', GetLastErrorText());
    end;

    [Test]
    procedure UserOptionCaptionedFieldFormat2()
    var
        Row: Record "Iso Opt Row";
    begin
        Row.Captioned := Row.Captioned::ReadUncommitted;
        Error('V:[%1]', Format(Row.Captioned, 0, 2));
    end;

    [Test]
    procedure UserOptionPlainFieldFormat9()
    var
        Row: Record "Iso Opt Row";
    begin
        Row.Plain := Row.Plain::ReadUncommitted;
        Error('V:[%1]', Format(Row.Plain, 0, 9));
    end;

    [TryFunction]
    local procedure TryEvalGlobal(Src: Text)
    begin
        Evaluate(GlobalLevel, Src);
    end;

    [Test]
    procedure EvaluateGlobalIsolationLevel5()
    begin
        if TryEvalGlobal('5') then;
        Error('V:[%1]', GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryEvalParameter(var Level: IsolationLevel; Src: Text)
    begin
        Evaluate(Level, Src);
    end;

    [Test]
    procedure EvaluateVarParameterIsolationLevel5()
    var
        V: IsolationLevel;
    begin
        if TryEvalParameter(V, '5') then;
        Error('V:[%1]', GetLastErrorText());
    end;
}
