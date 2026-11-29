// Neighbors of the IsolationLevel Format and Evaluate rules (al-builtins format.rs `isolation_level_text`, evaluate/option_text.rs
// `field`): one test per value, Format number, length, source and Evaluate target the rules read. Each test raises its answer as
// an error, as the reporter's repro does. A cell that refuses mid-run on main or head has a codeunit of its own, so no refusal
// hides another cell.
codeunit 51002 "Iso Format Neighbors"
{
    Subtype = Test;

    [Test]
    procedure DefaultAllNumbers()
    var
        Helpers: Codeunit "Iso Helpers";
    begin
        Error('V:[%1]', Helpers.All(IsolationLevel::Default));
    end;

    [Test]
    procedure ReadUncommittedAllNumbers()
    var
        Helpers: Codeunit "Iso Helpers";
    begin
        Error('V:[%1]', Helpers.All(IsolationLevel::ReadUncommitted));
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

    [Test]
    procedure EvaluateStatement5Text()
    var
        Helpers: Codeunit "Iso Helpers";
    begin
        if Helpers.TryEval('5') then;
        Error('V:[%1]', GetLastErrorText());
    end;

    [Test]
    procedure EvaluateStatement10Text()
    var
        Helpers: Codeunit "Iso Helpers";
    begin
        if Helpers.TryEval('10') then;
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
}

codeunit 51003 "Iso Helpers"
{
    var
        GlobalLevel: IsolationLevel;

    procedure All(V: IsolationLevel): Text
    begin
        exit(Format(V) + '|' + Format(V, 0, 0) + '|' + Format(V, 0, 1) + '|' + Format(V, 0, 2) + '|' + Format(V, 0, 9));
    end;

    [TryFunction]
    procedure TryEval(Src: Text)
    var
        V: IsolationLevel;
    begin
        Evaluate(V, Src);
    end;

    // Evaluate with a format number: W4PlatformOptions.al:23 measures two arguments only.
    [TryFunction]
    procedure TryEvalNumber9(Src: Text)
    var
        V: IsolationLevel;
    begin
        Evaluate(V, Src, 9);
    end;

    [TryFunction]
    procedure TryEvalNumber0(Src: Text)
    var
        V: IsolationLevel;
    begin
        Evaluate(V, Src, 0);
    end;

    // A return value typed IsolationLevel: not one of the measured sources of Format.
    procedure Level(L: IsolationLevel): IsolationLevel
    begin
        exit(L);
    end;

    [TryFunction]
    procedure TryEvalUserOption(Src: Text)
    var
        V: Option Default,ReadUncommitted,ReadCommitted,RepeatableRead,UpdLock;
    begin
        Evaluate(V, Src);
    end;

    [TryFunction]
    procedure TryEvalPlainField(var Row: Record "Iso Opt Row"; Src: Text)
    begin
        Evaluate(Row.Plain, Src);
    end;

    [TryFunction]
    procedure TryEvalCaptionedField(var Row: Record "Iso Opt Row"; Src: Text)
    begin
        Evaluate(Row.Captioned, Src);
    end;

    // A global IsolationLevel variable as the Evaluate target.
    [TryFunction]
    procedure TryEvalGlobal(Src: Text)
    begin
        Evaluate(GlobalLevel, Src);
    end;

    // A `var` IsolationLevel parameter as the Evaluate target.
    [TryFunction]
    procedure TryEvalParameter(var Level: IsolationLevel; Src: Text)
    begin
        Evaluate(Level, Src);
    end;
}

table 51004 "Iso Opt Row"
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

// A user Option with the IsolationLevel members is no IsolationLevel value: main's answer.
codeunit 51005 "Iso User Option Neighbors"
{
    Subtype = Test;

    [Test]
    procedure UserOptionReadCommittedFormat9()
    var
        V: Option Default,ReadUncommitted,ReadCommitted,RepeatableRead,UpdLock;
    begin
        V := V::ReadCommitted;
        Error('V:[%1]', Format(V, 0, 9));
    end;

    [Test]
    procedure UserOptionSameMembersEvaluate5()
    var
        Helpers: Codeunit "Iso Helpers";
    begin
        if Helpers.TryEvalUserOption('5') then;
        Error('V:[%1]', GetLastErrorText());
    end;

    [Test]
    procedure UserOptionFieldEvaluate5()
    var
        Helpers: Codeunit "Iso Helpers";
        Row: Record "Iso Opt Row";
    begin
        if Helpers.TryEvalPlainField(Row, '5') then;
        Error('V:[%1]', GetLastErrorText());
    end;
}

codeunit 51010 "Iso Alone 51010"
{
    Subtype = Test;

    [Test]
    procedure ReadUncommittedLength5Format9()
    begin
        Error('V:[%1]', Format(IsolationLevel::ReadUncommitted, 5, 9));
    end;
}

codeunit 51011 "Iso Alone 51011"
{
    Subtype = Test;

    [Test]
    procedure ReadUncommittedLength5Format2()
    begin
        Error('V:[%1]', Format(IsolationLevel::ReadUncommitted, 5, 2));
    end;
}

codeunit 51012 "Iso Alone 51012"
{
    Subtype = Test;

    [Test]
    procedure EvaluateStatement11Text()
    var
        Helpers: Codeunit "Iso Helpers";
    begin
        if Helpers.TryEval('11') then;
        Error('V:[%1]', GetLastErrorText());
    end;
}

codeunit 51013 "Iso Alone 51013"
{
    Subtype = Test;

    [Test]
    procedure EvaluateStatementBlank5Text()
    var
        Helpers: Codeunit "Iso Helpers";
    begin
        if Helpers.TryEval(' 5') then;
        Error('V:[%1]', GetLastErrorText());
    end;
}

codeunit 51014 "Iso Alone 51014"
{
    Subtype = Test;

    [Test]
    procedure EvaluateStatementNopeText()
    var
        Helpers: Codeunit "Iso Helpers";
    begin
        if Helpers.TryEval('Nope') then;
        Error('V:[%1]', GetLastErrorText());
    end;
}

codeunit 51015 "Iso Alone 51015"
{
    Subtype = Test;

    [Test]
    procedure VariantReadUncommittedFormat2()
    var
        X: Variant;
    begin
        X := IsolationLevel::ReadUncommitted;
        Error('V:[%1]', Format(X, 0, 2));
    end;
}

codeunit 51016 "Iso Alone 51016"
{
    Subtype = Test;

    [Test]
    procedure TemplateReadUncommittedStandard2()
    begin
        Error('V:[%1]', Format(IsolationLevel::ReadUncommitted, 0, '<Standard Format,2>'));
    end;
}

codeunit 51017 "Iso Alone 51017"
{
    Subtype = Test;

    [Test]
    procedure EvaluateStatement5Code()
    var
        Helpers: Codeunit "Iso Helpers";
    begin
        if Helpers.TryEval('5') then;
        Error('V:[%1]', GetLastErrorCode());
    end;
}

codeunit 51018 "Iso Alone 51018"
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

codeunit 51019 "Iso Alone 51019"
{
    Subtype = Test;

    [Test]
    procedure UserOptionSameMembersFormat2()
    var
        V: Option Default,ReadUncommitted,ReadCommitted,RepeatableRead,UpdLock;
    begin
        V := V::ReadUncommitted;
        Error('V:[%1]', Format(V, 0, 2));
    end;
}

codeunit 51020 "Iso Alone 51020"
{
    Subtype = Test;

    [Test]
    procedure UserOptionSameMembersFormat9()
    var
        V: Option Default,ReadUncommitted,ReadCommitted,RepeatableRead,UpdLock;
    begin
        V := V::ReadUncommitted;
        Error('V:[%1]', Format(V, 0, 9));
    end;
}

codeunit 51021 "Iso Alone 51021"
{
    Subtype = Test;

    [Test]
    procedure UserOptionCaptionedFieldEvaluate5()
    var
        Helpers: Codeunit "Iso Helpers";
        Row: Record "Iso Opt Row";
    begin
        if Helpers.TryEvalCaptionedField(Row, '5') then;
        Error('V:[%1]', GetLastErrorText());
    end;
}

codeunit 51022 "Iso Alone 51022"
{
    Subtype = Test;

    [Test]
    procedure UserOptionCaptionedFieldFormat2()
    var
        Row: Record "Iso Opt Row";
    begin
        Row.Captioned := Row.Captioned::ReadUncommitted;
        Error('V:[%1]', Format(Row.Captioned, 0, 2));
    end;
}

codeunit 51023 "Iso Alone 51023"
{
    Subtype = Test;

    [Test]
    procedure UserOptionPlainFieldFormat9()
    var
        Row: Record "Iso Opt Row";
    begin
        Row.Plain := Row.Plain::ReadUncommitted;
        Error('V:[%1]', Format(Row.Plain, 0, 9));
    end;
}

codeunit 51024 "Iso Alone 51024"
{
    Subtype = Test;

    [Test]
    procedure EvaluateGlobalIsolationLevel5()
    var
        Helpers: Codeunit "Iso Helpers";
    begin
        if Helpers.TryEvalGlobal('5') then;
        Error('V:[%1]', GetLastErrorText());
    end;
}

codeunit 51025 "Iso Alone 51025"
{
    Subtype = Test;

    [Test]
    procedure EvaluateVarParameterIsolationLevel5()
    var
        Helpers: Codeunit "Iso Helpers";
        V: IsolationLevel;
    begin
        if Helpers.TryEvalParameter(V, '5') then;
        Error('V:[%1]', GetLastErrorText());
    end;
}

codeunit 51026 "Iso Alone 51026"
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

// A local IsolationLevel variable after Evaluate, copied into a Variant: the Variant does not carry the declared type, main's answer.
codeunit 51027 "Iso Alone 51027"
{
    Subtype = Test;

    [Test]
    procedure EvaluatedIntoVariantFormat2()
    var
        V: IsolationLevel;
        X: Variant;
    begin
        Evaluate(V, '1');
        X := V;
        Error('V:[%1]', Format(X, 0, 2));
    end;
}

// Format of a return value and of an array element typed IsolationLevel: neither is a measured source, main's answer.
codeunit 51028 "Iso Alone 51028"
{
    Subtype = Test;

    [Test]
    procedure ReturnValueReadUncommittedFormat2()
    var
        Helpers: Codeunit "Iso Helpers";
    begin
        Error('V:[%1]', Format(Helpers.Level(IsolationLevel::ReadUncommitted), 0, 2));
    end;
}

codeunit 51029 "Iso Alone 51029"
{
    Subtype = Test;

    [Test]
    procedure ReturnValueReadCommittedFormat9()
    var
        Helpers: Codeunit "Iso Helpers";
    begin
        Error('V:[%1]', Format(Helpers.Level(IsolationLevel::ReadCommitted), 0, 9));
    end;
}

codeunit 51030 "Iso Alone 51030"
{
    Subtype = Test;

    [Test]
    procedure ArrayElementReadUncommittedFormat9()
    var
        Levels: array[3] of IsolationLevel;
    begin
        Levels[2] := IsolationLevel::ReadUncommitted;
        Error('V:[%1]', Format(Levels[2], 0, 9));
    end;
}

// Evaluate with a format number into a local IsolationLevel variable: main's answer.
codeunit 51031 "Iso Alone 51031"
{
    Subtype = Test;

    [Test]
    procedure EvaluateStatement5Number9Text()
    var
        Helpers: Codeunit "Iso Helpers";
    begin
        if Helpers.TryEvalNumber9('5') then;
        Error('V:[%1]', GetLastErrorText());
    end;
}

codeunit 51032 "Iso Alone 51032"
{
    Subtype = Test;

    [Test]
    procedure EvaluateStatement5Number0Text()
    var
        Helpers: Codeunit "Iso Helpers";
    begin
        if Helpers.TryEvalNumber0('5') then;
        Error('V:[%1]', GetLastErrorText());
    end;
}
