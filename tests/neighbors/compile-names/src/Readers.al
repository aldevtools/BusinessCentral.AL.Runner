// Readers of a Variant that look at the value without a builtin argument in between. A Label that was a Text before
// (from a helper's `exit`, or in parentheses) gives each of them that Text, without a flag.

dotnet
{
    assembly("mscorlib")
    {
        type("System.Collections.Generic.Dictionary`2"; HeldDictionary) { }
    }
}

codeunit 50110 "Held Writer"
{
    [IntegrationEvent(false, false)]
    procedure OnWrite(var V: Variant; New: Variant)
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Held Writer", 'OnWrite', '', false, false)]
    local procedure HandleWrite(var V: Variant; New: Variant)
    begin
        V := New;
        Error('after the write');
    end;
}

codeunit 50111 "Held Single"
{
    SingleInstance = true;

    procedure Put(New: Variant)
    begin
        Kept := New;
    end;

    procedure Get(): Variant
    begin
        exit(Kept);
    end;

    var
        Kept: Variant;
}

report 50112 "Held Report"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Number; Integer)
        {
            DataItemTableView = where(Number = const(1));

            column(Held; Held) { }
        }
    }

    procedure Put(New: Variant)
    begin
        Held := New;
    end;

    var
        Held: Variant;
}

codeunit 50113 "Held Readers"
{
    Subtype = Test;

    var
        Writer: Codeunit "Held Writer";
        Single: Codeunit "Held Single";
        Shared: Variant;
        EmptyLbl: Label '';
        TrueLbl: Label 'true';
        Lbl: Label 'HelloLbl';
        BreakLbl: Label 'One & <Two>';
        SameTc: TextConst ENU = 'Same', DAN = 'Same';

    local procedure GiveEmpty(): Variant
    begin
        exit(EmptyLbl);
    end;

    local procedure GiveTrue(): Variant
    begin
        exit(TrueLbl);
    end;

    local procedure Give(): Variant
    begin
        exit(Lbl);
    end;

    local procedure GiveMarkup(): Variant
    begin
        exit(BreakLbl);
    end;

    local procedure Need(Expected: Text; Seen: Text)
    begin
        if Seen <> Expected then
            Error('%1, not %2', Seen, Expected);
    end;

    [Test]
    procedure Condition_TrueLabel_FromHelper()
    begin
        asserterror
            if GiveTrue() then;
        Error(GetLastErrorText());
    end;

    [Test]
    procedure Condition_TrueLabel_Parentheses()
    var
        V: Variant;
    begin
        V := (TrueLbl);
        asserterror
            if V then;
        Error(GetLastErrorText());
    end;

    [Test]
    procedure Condition_Not()
    begin
        asserterror
            if not GiveTrue() then;
        Error(GetLastErrorText());
    end;

    [Test]
    procedure Condition_EmptyLabel_Parentheses()
    var
        V: Variant;
    begin
        V := (EmptyLbl);
        asserterror
            if V then;
        Error(GetLastErrorText());
    end;

    [Test]
    procedure Condition_EmptyLabel_FromHelper()
    begin
        asserterror
            if GiveEmpty() then;
        Error(GetLastErrorText());
    end;

    [Test]
    procedure IntoInteger_Letters_ExcludedText()
    var
        V: Variant;
        I: Integer;
    begin
        V := (Lbl);
        asserterror I := V;
        Error('%1', GetLastErrorText(true));
    end;

    [Test]
    procedure IntoInteger_Empty_ExcludedText()
    var
        V: Variant;
        I: Integer;
    begin
        V := (EmptyLbl);
        asserterror I := V;
        Error('%1', GetLastErrorText(true));
    end;

    [Test]
    procedure IntoBoolean()
    var
        V: Variant;
        B: Boolean;
    begin
        V := (TrueLbl);
        asserterror B := V;
        Error(GetLastErrorText());
    end;

    [Test]
    procedure DotNetArgument()
    var
        D: DotNet HeldDictionary;
        V: Variant;
    begin
        V := (Lbl);
        D := D.Dictionary();
        D.Add(V, 'x');
        if not D.ContainsKey('HelloLbl') then
            Error('no key');
    end;

    [Test]
    procedure DotNetArgument_FromHelper()
    var
        D: DotNet HeldDictionary;
    begin
        D := D.Dictionary();
        D.Add('k', Give());
        Need('HelloLbl', Format(D.Item('k')));
    end;

    [Test]
    procedure CaseSelector()
    begin
        case Give() of
            'Other':
                Error('Other');
            'HelloLbl':
                exit;
        end;
        Error('no branch');
    end;

    [Test]
    procedure InList()
    begin
        if not (Give() in ['A', 'HelloLbl']) then
            Error('not in the list');
    end;

    [Test]
    procedure AppendedToText()
    var
        T: Text;
    begin
        T := 'x';
        T += Give();
        Need('xHelloLbl', T);
    end;

    [Test]
    procedure SubscriberWritesThenRaises()
    var
        V: Variant;
    begin
        V := 'before';
        asserterror Writer.OnWrite(V, Give());
        Need('HelloLbl', Format(V));
    end;

    [Test]
    procedure SubscriberWritesTheSameThenRaises()
    var
        V: Variant;
    begin
        V := Give();
        asserterror Writer.OnWrite(V, Give());
        Need('HelloLbl', Format(V));
    end;

    [Test]
    procedure SubscriberWritesAPlainTextThenRaises()
    var
        V: Variant;
    begin
        V := Give();
        asserterror Writer.OnWrite(V, 'HelloLbl');
        if not V.IsText() then
            Error('not Text');
    end;

    [Test]
    procedure SameTextsReadIn1030()
    var
        V: Variant;
    begin
        GlobalLanguage(1033);
        V := GiveSame();
        GlobalLanguage(1030);
        Need('Same', Format(V));
        GlobalLanguage(1033);
    end;

    local procedure GiveSame(): Variant
    begin
        exit((SameTc));
    end;

    [Test]
    procedure VarParameterAndGlobal()
    begin
        Shared := Give();
        ChangeShared(Shared);
    end;

    local procedure ChangeShared(var V: Variant)
    begin
        Shared := 'changed';
        Need('changed', Format(V));
    end;

    [Test]
    procedure SingleInstanceGlobal()
    begin
        Single.Put(Give());
        Need('HelloLbl', Format(Single.Get()));
    end;

    [Test]
    procedure ReportColumn()
    var
        Rep: Report "Held Report";
        Blob: Codeunit "Held Blob";
        OutS: OutStream;
    begin
        Rep.Put(GiveMarkup());
        Blob.Out(OutS);
        Rep.SaveAs('', ReportFormat::Xml, OutS);
        Error(Blob.Column());
    end;
}

table 50114 "Held Blob Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Content; Blob) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50115 "Held Blob"
{
    procedure Out(var OutS: OutStream)
    begin
        Row.Content.CreateOutStream(OutS, TextEncoding::UTF8);
    end;

    procedure Column(): Text
    var
        InS: InStream;
        Line: Text;
        All: Text;
    begin
        Row.Content.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            All += Line;
        end;
        exit(CopyStr(All, StrPos(All, '<Column'), 120));
    end;

    var
        Row: Record "Held Blob Row" temporary;
}
