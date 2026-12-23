codeunit 130441 "NB LEF Tests"
{
    Subtype = Test;

    // Each test reads GetLastErrorText(true), GetLastErrorText() or GetLastErrorCode after a shape next to a measured one
    // and raises what it read, so that main and head compare by outcome and by message.

    // Order: rows equal on both, rows main refused, rows refused on both (a refusal flags the tests after it).
    [Test]
    procedure FieldError_BlankInteger_NoInfo()
    var
        Row: Record "NB LEF Row";
    begin
        asserterror Row.FieldError(Line);
        Report();
    end;

    [Test]
    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure Collected_VariableMessage_ScopeEnd()
    begin
        CollectVariable();
    end;

    [Test]
    procedure RecRef_Field_Zero_NoError()
    var
        Ref: RecordRef;
        F: FieldRef;
    begin
        Ref.Open(Database::"NB LEF Row");
        F := Ref.Field(0);
    end;

    [Test]
    procedure TextPosition_PastEnd()
    var
        Word: Text;
        C: Char;
    begin
        Word := 'ab';
        asserterror C := Word[9];
        Report();
    end;

    [Test]
    procedure RecRef_Rename_BooleanIntoCodeKey()
    var
        Row: Record "NB LEF Row";
        Ref: RecordRef;
    begin
        Row.Code := 'A';
        Row.Insert();
        Ref.GetTable(Row);
        asserterror Ref.Rename(true);
        Report();
    end;

    [Test]
    procedure FlagOff_Reads_AfterTextFieldError()
    var
        Row: Record "NB LEF Row";
    begin
        asserterror Row.FieldError(Name, 'plain');
        Error('%1|%2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    procedure FlagOff_Reads_AfterErrorInfoFieldError()
    var
        Row: Record "NB LEF Row";
    begin
        Row.Code := 'A';
        asserterror Row.FieldError(Name, ErrorInfo.Create('literal'));
        Error('%1|%2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    procedure FieldError_LineBreakInMessage()
    var
        Row: Record "NB LEF Row";
        Info: ErrorInfo;
        Lf: Text[2];
    begin
        Lf[1] := 13;
        Lf[2] := 10;
        Info.Message := 'a' + Lf + 'b';
        asserterror Row.FieldError(Name, Info);
        Report();
    end;

    [Test]
    procedure KeyIndex_OnePastLast()
    var
        Ref: RecordRef;
        Key1: KeyRef;
    begin
        Ref.Open(Database::"NB LEF Row");
        asserterror Key1 := Ref.KeyIndex(3);
        Report();
    end;

    [Test]
    procedure KeyIndex_Zero()
    var
        Ref: RecordRef;
        Key1: KeyRef;
    begin
        Ref.Open(Database::"NB LEF Row");
        asserterror Key1 := Ref.KeyIndex(0);
        Report();
    end;

    [Test]
    procedure KeyIndex_RemovedKeyInTable()
    var
        Ref: RecordRef;
        Key1: KeyRef;
    begin
        Ref.Open(Database::"NB LEF Removed Key");
        asserterror Key1 := Ref.KeyIndex(0);
        Report();
    end;

    [Test]
    procedure KeyIndex_RemovedKeyOnlyInExtension()
    var
        Ref: RecordRef;
        Key1: KeyRef;
    begin
        Ref.Open(Database::"NB LEF Removed By Ext");
        asserterror Key1 := Ref.KeyIndex(3);
        Report();
    end;

    [Test]
    procedure KeyIndex_RemovedKeyOfOtherApp()
    var
        Ref: RecordRef;
        Key1: KeyRef;
    begin
        Ref.Open(Database::"NB LEF Dep Row");
        asserterror Key1 := Ref.KeyIndex(3);
        Report();
    end;

    [Test]
    procedure KeyIndex_RemovedKeyExtOfTableWithoutKeys()
    var
        Ref: RecordRef;
        Key1: KeyRef;
    begin
        Ref.Open(Database::"NB LEF No Keys");
        asserterror Key1 := Ref.KeyIndex(3);
        Report();
    end;

    [Test]
    procedure FieldIndex_Negative()
    var
        Ref: RecordRef;
        F: FieldRef;
    begin
        Ref.Open(Database::"NB LEF Row");
        asserterror F := Ref.FieldIndex(-1);
        Report();
    end;

    [Test]
    procedure Record_Rename_TooLongForCodeKey()
    var
        Row: Record "NB LEF Row";
    begin
        Row.Code := 'A';
        Row.Insert();
        asserterror Row.Rename('123456789012345678901');
        Report();
    end;

    [Test]
    procedure FieldError_BlankOption_EmptyMessage()
    var
        Row: Record "NB LEF Removed Key";
    begin
        asserterror Row.FieldError(Kind, ErrorInfo.Create());
        Report();
    end;

    [Test]
    procedure Collected_Reraised()
    begin
        asserterror CollectAndReraise();
        Report();
    end;

    [Test]
    procedure JsonValue_AsBigInteger_Text()
    var
        Value: JsonValue;
        I: BigInteger;
    begin
        Value.SetValue('x');
        asserterror I := Value.AsBigInteger();
        Report();
    end;

    [Test]
    procedure JsonValue_AsTime_Text()
    var
        Value: JsonValue;
        T: Time;
    begin
        Value.SetValue('x');
        asserterror T := Value.AsTime();
        Report();
    end;

    [Test]
    procedure CodePosition_Zero()
    var
        Word: Code[10];
        C: Char;
        I: Integer;
    begin
        Word := 'AB';
        asserterror C := Word[I];
        Report();
    end;

    [Test]
    procedure TwoDimArray_ElementZero()
    var
        Grid: array[2, 2] of Integer;
        I: Integer;
    begin
        asserterror Grid[1, I] := 1;
        Report();
    end;

    [Test]
    procedure InStream_ReadText_Variable_NeverCreated()
    var
        S: InStream;
        T: Text;
    begin
        asserterror S.Read(T);
        Report();
    end;

    [Test]
    procedure OutStream_WriteDecimal_NeverCreated()
    var
        S: OutStream;
        D: Decimal;
    begin
        D := 1.5;
        asserterror S.Write(D);
        Report();
    end;

    [Test]
    procedure FieldRef_FieldError_TextVariable()
    var
        Row: Record "NB LEF Row";
        Ref: RecordRef;
        FRef: FieldRef;
        Msg: Text;
    begin
        Row.Code := 'A';
        Ref.GetTable(Row);
        FRef := Ref.Field(2);
        Msg := 'x';
        asserterror FRef.FieldError(Msg);
        Report();
    end;

    [Test]
    procedure FieldError_CustomDimensions()
    var
        Row: Record "NB LEF Row";
        Dims: Dictionary of [Text, Text];
        Info: ErrorInfo;
    begin
        Dims.Add('k', 'v');
        Row.Code := 'A';
        Info := ErrorInfo.Create('literal', true);
        Info.CustomDimensions(Dims);
        asserterror Row.FieldError(Name, Info);
        Report();
    end;

    [Test]
    procedure FieldError_BlankDecimal_Message()
    var
        Row: Record "NB LEF Row";
    begin
        asserterror Row.FieldError(Amount, ErrorInfo.Create('literal'));
        Report();
    end;

    local procedure Report()
    begin
        Error('%1|%2|%3', GetLastErrorText(true), GetLastErrorText(), GetLastErrorCode());
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectVariable()
    var
        Row: Record "NB LEF Row";
        Msg: Text;
    begin
        Row.Name := 'n';
        Msg := 'computed ' + Row.Name;
        Row.FieldError(Name, ErrorInfo.Create(Msg, true));
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectAndReraise()
    var
        Row: Record "NB LEF Row";
        Collected: List of [ErrorInfo];
    begin
        Row.Name := 'n';
        Row.FieldError(Name, ErrorInfo.Create('literal', true));
        Collected := GetCollectedErrors(true);
        Error(Collected.Get(1));
    end;
}
