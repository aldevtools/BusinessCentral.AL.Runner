// Issue 11444, round 2: what a publisher's variable holds after its subscriber raised an error, and `Evaluate` with shown captions.
codeunit 78663 "MLE Pub"
{
    [IntegrationEvent(false, false)]
    procedure TextKept(var V: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure CodeKept(var V: Code[10])
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure IntegerKept(var V: Integer)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure BigIntegerKept(var V: BigInteger)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure DecimalKept(var V: Decimal)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure BooleanKept(var V: Boolean)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure CharKept(var V: Char)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure ByteKept(var V: Byte)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure DateKept(var V: Date)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure TimeKept(var V: Time)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure DateTimeKept(var V: DateTime)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure DurationKept(var V: Duration)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure GuidKept(var V: Guid)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure DateFormulaKept(var V: DateFormula)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure EnumKept(var V: Enum "MLN Kind")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure VariantOtherType(var V: Variant)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure ErrorWithoutWrite(var V: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure WriteWithoutError(var V: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure ListAssigned(var V: List of [Integer])
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure DictionaryAssigned(var V: Dictionary of [Integer, Integer])
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure CodeunitAssigned(var V: Codeunit "MLE Held")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure JsonObjectAssigned(var V: JsonObject)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure TextBuilderAssigned(var V: TextBuilder)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure RecordIdAssigned(var V: RecordId)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure RecordRefAssigned(var V: RecordRef)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure XmlDocumentAssigned(var V: XmlDocument)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure JsonArrayKeepsMain(var V: JsonArray)
    begin
    end;

    [IntegrationEvent(false, false, true)]
    procedure Isolated(var V: Text)
    begin
    end;

    [BusinessEvent(false)]
    procedure Business(var V: Text)
    begin
    end;

    [InternalEvent(false)]
    procedure Internal(var V: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure ManualOnly(var V: Text)
    begin
    end;
}

codeunit 78664 "MLE Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'TextKept', '', false, false)]
    local procedure OnTextKept(var V: Text)
    begin
        V := 'b';
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'CodeKept', '', false, false)]
    local procedure OnCodeKept(var V: Code[10])
    begin
        V := 'B';
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'IntegerKept', '', false, false)]
    local procedure OnIntegerKept(var V: Integer)
    begin
        V := 2;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'BigIntegerKept', '', false, false)]
    local procedure OnBigIntegerKept(var V: BigInteger)
    begin
        V := 2;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'DecimalKept', '', false, false)]
    local procedure OnDecimalKept(var V: Decimal)
    begin
        V := 2.5;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'BooleanKept', '', false, false)]
    local procedure OnBooleanKept(var V: Boolean)
    begin
        V := true;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'CharKept', '', false, false)]
    local procedure OnCharKept(var V: Char)
    begin
        V := 'n';
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'ByteKept', '', false, false)]
    local procedure OnByteKept(var V: Byte)
    begin
        V := 66;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'DateKept', '', false, false)]
    local procedure OnDateKept(var V: Date)
    begin
        V := 20260202D;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'TimeKept', '', false, false)]
    local procedure OnTimeKept(var V: Time)
    begin
        V := 020000T;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'DateTimeKept', '', false, false)]
    local procedure OnDateTimeKept(var V: DateTime)
    begin
        V := CreateDateTime(20260202D, 020000T);
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'DurationKept', '', false, false)]
    local procedure OnDurationKept(var V: Duration)
    begin
        V := 2000;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'GuidKept', '', false, false)]
    local procedure OnGuidKept(var V: Guid)
    begin
        V := '{22222222-2222-2222-2222-222222222222}';
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'DateFormulaKept', '', false, false)]
    local procedure OnDateFormulaKept(var V: DateFormula)
    begin
        Evaluate(V, '<2D>');
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'EnumKept', '', false, false)]
    local procedure OnEnumKept(var V: Enum "MLN Kind")
    begin
        V := Enum::"MLN Kind"::B;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'VariantOtherType', '', false, false)]
    local procedure OnVariantOtherType(var V: Variant)
    var
        S: Text;
    begin
        S := 'one';
        V := S;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'ErrorWithoutWrite', '', false, false)]
    local procedure OnErrorWithoutWrite(var V: Text)
    begin
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'WriteWithoutError', '', false, false)]
    local procedure OnWriteWithoutError(var V: Text)
    begin
        V := 'b';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'ListAssigned', '', false, false)]
    local procedure OnListAssigned(var V: List of [Integer])
    var
        L: List of [Integer];
    begin
        L.Add(2);
        V := L;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'DictionaryAssigned', '', false, false)]
    local procedure OnDictionaryAssigned(var V: Dictionary of [Integer, Integer])
    var
        D: Dictionary of [Integer, Integer];
    begin
        D.Add(1, 1);
        V := D;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'CodeunitAssigned', '', false, false)]
    local procedure OnCodeunitAssigned(var V: Codeunit "MLE Held")
    var
        H: Codeunit "MLE Held";
    begin
        H.Put(2);
        V := H;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'JsonObjectAssigned', '', false, false)]
    local procedure OnJsonObjectAssigned(var V: JsonObject)
    var
        J: JsonObject;
    begin
        J.Add('n', 1);
        V := J;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'TextBuilderAssigned', '', false, false)]
    local procedure OnTextBuilderAssigned(var V: TextBuilder)
    var
        B: TextBuilder;
    begin
        B.Append('new');
        V := B;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'RecordIdAssigned', '', false, false)]
    local procedure OnRecordIdAssigned(var V: RecordId)
    var
        R: Record "MLE Row";
    begin
        R.Id := 2;
        V := R.RecordId();
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'RecordRefAssigned', '', false, false)]
    local procedure OnRecordRefAssigned(var V: RecordRef)
    var
        R: RecordRef;
    begin
        R.Open(Database::"MLE Row");
        V := R;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'XmlDocumentAssigned', '', false, false)]
    local procedure OnXmlDocumentAssigned(var V: XmlDocument)
    var
        X: XmlDocument;
    begin
        XmlDocument.ReadFrom('<new/>', X);
        V := X;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'JsonArrayKeepsMain', '', false, false)]
    local procedure OnJsonArrayKeepsMain(var V: JsonArray)
    var
        J: JsonArray;
    begin
        J.Add(1);
        V := J;
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'Isolated', '', false, false)]
    local procedure OnIsolated(var V: Text)
    begin
        V := 'i';
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'Business', '', false, false)]
    local procedure OnBusiness(var V: Text)
    begin
        V := 'b';
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'Internal', '', false, false)]
    local procedure OnInternal(var V: Text)
    begin
        V := 'n';
        Error('boom');
    end;
}

codeunit 78662 "MLE Held"
{
    var
        N: Integer;

    procedure Put(I: Integer)
    begin
        N := I;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

enum 78660 "MLN Kind"
{
    Extensible = false;
    value(0; A) { }
    value(1; B) { }
}

table 78661 "MLE Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; Swap; Option) { OptionMembers = First,Second,Third; OptionCaption = '2,Third,Cap'; }
    }
    keys { key(PK; Id) { Clustered = true; } }

    [IntegrationEvent(false, false)]
    procedure OnTable(var T: Text)
    begin
    end;
}

page 78661 "MLE Page"
{
    SourceTable = "MLE Row";

    layout { area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } } }

    [IntegrationEvent(false, false)]
    procedure OnPage(var T: Text)
    begin
    end;
}

report 78661 "MLE Report"
{
    ProcessingOnly = true;

    [IntegrationEvent(false, false)]
    procedure OnReport(var T: Text)
    begin
    end;
}

codeunit 78666 "MLE Manual"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Pub", 'ManualOnly', '', false, false)]
    local procedure OnManualOnly(var V: Text)
    begin
        V := 'm';
        Error('boom');
    end;
}

codeunit 78667 "MLE Other Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"MLE Row", 'OnTable', '', false, false)]
    local procedure OnTable(var T: Text)
    begin
        T := 't';
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Page, Page::"MLE Page", 'OnPage', '', false, false)]
    local procedure OnPage(var T: Text)
    begin
        T := 'p';
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Report, Report::"MLE Report", 'OnReport', '', false, false)]
    local procedure OnReport(var T: Text)
    begin
        T := 'r';
        Error('boom');
    end;

    [EventSubscriber(ObjectType::Table, Database::"MLE Row", 'OnBeforeValidateEvent', 'Txt', false, false)]
    local procedure OnBeforeValidateTxt(var Rec: Record "MLE Row"; var xRec: Record "MLE Row"; CurrFieldNo: Integer)
    begin
        Rec.Id := 7;
        Error('boom');
    end;
}

codeunit 78668 "MLE Eval"
{
    [IntegrationEvent(false, false)]
    procedure Raise(var Value: Option; T: Text; var Seen: Text)
    begin
    end;
}

codeunit 78669 "MLE Eval Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"MLE Eval", 'Raise', '', false, false)]
    local procedure OnRaise(var Value: Option; T: Text; var Seen: Text)
    var
        Ok: Boolean;
    begin
        Ok := Evaluate(Value, T);
        Seen := Format(Ok, 0, 9) + ' ' + Format(Value);
    end;
}

codeunit 78665 "MLE Tests"
{
    Subtype = Test;

    [Test]
    procedure TextKept()
    var
        P: Codeunit "MLE Pub";
        V: Text;
    begin
        V := 'a';
        asserterror P.TextKept(V);
        Check(V, 'b');
    end;

    [Test]
    procedure CodeKept()
    var
        P: Codeunit "MLE Pub";
        V: Code[10];
    begin
        V := 'A';
        asserterror P.CodeKept(V);
        Check(V, 'B');
    end;

    [Test]
    procedure IntegerKept()
    var
        P: Codeunit "MLE Pub";
        V: Integer;
    begin
        V := 1;
        asserterror P.IntegerKept(V);
        Check(Format(V, 0, 9), '2');
    end;

    [Test]
    procedure BigIntegerKept()
    var
        P: Codeunit "MLE Pub";
        V: BigInteger;
    begin
        V := 1;
        asserterror P.BigIntegerKept(V);
        Check(Format(V, 0, 9), '2');
    end;

    [Test]
    procedure DecimalKept()
    var
        P: Codeunit "MLE Pub";
        V: Decimal;
    begin
        V := 1.5;
        asserterror P.DecimalKept(V);
        Check(Format(V, 0, 9), '2.5');
    end;

    [Test]
    procedure BooleanKept()
    var
        P: Codeunit "MLE Pub";
        V: Boolean;
    begin
        V := false;
        asserterror P.BooleanKept(V);
        Check(Format(V, 0, 9), 'true');
    end;

    [Test]
    procedure CharKept()
    var
        P: Codeunit "MLE Pub";
        V: Char;
    begin
        V := 'a';
        asserterror P.CharKept(V);
        Check(Format(V), 'n');
    end;

    [Test]
    procedure ByteKept()
    var
        P: Codeunit "MLE Pub";
        V: Byte;
    begin
        V := 65;
        asserterror P.ByteKept(V);
        Check(Format(V, 0, 9), 'B');
    end;

    [Test]
    procedure DateKept()
    var
        P: Codeunit "MLE Pub";
        V: Date;
    begin
        V := 20260101D;
        asserterror P.DateKept(V);
        Check(Format(V, 0, 9), '2026-02-02');
    end;

    [Test]
    procedure TimeKept()
    var
        P: Codeunit "MLE Pub";
        V: Time;
    begin
        V := 010000T;
        asserterror P.TimeKept(V);
        Check(Format(V, 0, 9), '02:00:00');
    end;

    [Test]
    procedure DateTimeKept()
    var
        P: Codeunit "MLE Pub";
        V: DateTime;
    begin
        V := CreateDateTime(20260101D, 010000T);
        asserterror P.DateTimeKept(V);
        Check(Format(DT2Date(V), 0, 9), '2026-02-02');
    end;

    [Test]
    procedure DurationKept()
    var
        P: Codeunit "MLE Pub";
        V: Duration;
    begin
        V := 1000;
        asserterror P.DurationKept(V);
        Check(Format(V / 1, 0, 9), '2000');
    end;

    [Test]
    procedure GuidKept()
    var
        P: Codeunit "MLE Pub";
        V: Guid;
    begin
        V := '{11111111-1111-1111-1111-111111111111}';
        asserterror P.GuidKept(V);
        Check(Format(V), '{22222222-2222-2222-2222-222222222222}');
    end;

    [Test]
    procedure DateFormulaKept()
    var
        P: Codeunit "MLE Pub";
        V: DateFormula;
    begin
        Evaluate(V, '<1D>');
        asserterror P.DateFormulaKept(V);
        Check(Format(V, 0, 9), '2D');
    end;

    [Test]
    procedure EnumKept()
    var
        P: Codeunit "MLE Pub";
        V: Enum "MLN Kind";
    begin
        V := Enum::"MLN Kind"::A;
        asserterror P.EnumKept(V);
        Check(Format(V.AsInteger(), 0, 9), '1');
    end;

    [Test]
    procedure VariantOtherType()
    var
        P: Codeunit "MLE Pub";
        V: Variant;
    begin
        V := 1;
        asserterror P.VariantOtherType(V);
        Check(Format(V.IsText(), 0, 9), 'true');
    end;

    [Test]
    procedure ErrorWithoutWrite()
    var
        P: Codeunit "MLE Pub";
        V: Text;
    begin
        V := 'a';
        asserterror P.ErrorWithoutWrite(V);
        Check(V, 'a');
    end;

    [Test]
    procedure WriteWithoutError()
    var
        P: Codeunit "MLE Pub";
        V: Text;
    begin
        V := 'a';
        P.WriteWithoutError(V);
        Check(V, 'b');
    end;

    [Test]
    procedure ListAssigned()
    var
        P: Codeunit "MLE Pub";
        V: List of [Integer];
    begin
        asserterror P.ListAssigned(V);
        Check(Format(V.Count(), 0, 9), '1');
    end;

    [Test]
    procedure DictionaryAssigned()
    var
        P: Codeunit "MLE Pub";
        V: Dictionary of [Integer, Integer];
    begin
        asserterror P.DictionaryAssigned(V);
        Check(Format(V.Count(), 0, 9), '1');
    end;

    [Test]
    procedure CodeunitAssigned()
    var
        P: Codeunit "MLE Pub";
        V: Codeunit "MLE Held";
    begin
        asserterror P.CodeunitAssigned(V);
        Check(Format(V.Get(), 0, 9), '2');
    end;

    [Test]
    procedure JsonObjectAssigned()
    var
        P: Codeunit "MLE Pub";
        V: JsonObject;
    begin
        asserterror P.JsonObjectAssigned(V);
        Check(Format(V.Contains('n'), 0, 9), 'true');
    end;

    [Test]
    procedure TextBuilderAssigned()
    var
        P: Codeunit "MLE Pub";
        V: TextBuilder;
    begin
        asserterror P.TextBuilderAssigned(V);
        Check(V.ToText(), 'new');
    end;

    [Test]
    procedure RecordIdAssigned()
    var
        P: Codeunit "MLE Pub";
        V: RecordId;
    begin
        asserterror P.RecordIdAssigned(V);
        Check(Format(V), 'MLE Row: 2');
    end;

    [Test]
    procedure RecordRefAssigned()
    var
        P: Codeunit "MLE Pub";
        V: RecordRef;
    begin
        asserterror P.RecordRefAssigned(V);
        Check(Format(V.Number, 0, 9), '78661');
    end;

    [Test]
    procedure XmlDocumentAssigned()
    var
        P: Codeunit "MLE Pub";
        V: XmlDocument;
        T: Text;
    begin
        asserterror P.XmlDocumentAssigned(V);
        Check(Format(V.WriteTo(T) and T.Contains('new'), 0, 9), 'true');
    end;

    [Test]
    procedure JsonArrayKeepsMain()
    var
        P: Codeunit "MLE Pub";
        V: JsonArray;
    begin
        asserterror P.JsonArrayKeepsMain(V);
        Check(Format(V.Count(), 0, 9), '0');
    end;

    [Test]
    procedure IsolatedEvent()
    var
        P: Codeunit "MLE Pub";
        T: Text;
    begin
        P.Isolated(T);
        Check(T, 'i');
    end;

    [Test]
    procedure BusinessPublisher()
    var
        P: Codeunit "MLE Pub";
        T: Text;
    begin
        asserterror P.Business(T);
        Check(T, 'b');
    end;

    [Test]
    procedure InternalPublisher()
    var
        P: Codeunit "MLE Pub";
        T: Text;
    begin
        asserterror P.Internal(T);
        Check(T, 'n');
    end;

    [Test]
    procedure ManualBoundSubscriber()
    var
        P: Codeunit "MLE Pub";
        T: Text;
        M: Codeunit "MLE Manual";
    begin
        BindSubscription(M);
        asserterror P.ManualOnly(T);
        Check(T, 'm');
    end;

    [Test]
    procedure TablePublisher()
    var
        R: Record "MLE Row";
        T: Text;
    begin
        asserterror R.OnTable(T);
        Check(T, 't');
    end;

    [Test]
    procedure PagePublisher()
    var
        G: Page "MLE Page";
        T: Text;
    begin
        asserterror G.OnPage(T);
        Check(T, 'p');
    end;

    [Test]
    procedure ReportPublisherKeepsMain()
    var
        G: Report "MLE Report";
        T: Text;
    begin
        asserterror G.OnReport(T);
        Check(T, '');
    end;

    [Test]
    procedure TableTriggerEvent()
    var
        R: Record "MLE Row";
    begin
        asserterror R.Validate(Txt, 'a');
        Check(Format(R.Id), '0');
    end;

    [Test]
    procedure EvaluateCaptionBeforeNumber()
    var
        E: Codeunit "MLE Eval";
        R: Record "MLE Row";
        Seen: Text;
    begin
        R.Swap := R.Swap::Second;
        E.Raise(R.Swap, '2', Seen);
        Check(Seen + ' ' + Format(R.Swap, 0, 2), 'true 2 0');
    end;

    [Test]
    procedure EvaluateOtherCaption()
    var
        E: Codeunit "MLE Eval";
        R: Record "MLE Row";
        Seen: Text;
    begin
        R.Swap := R.Swap::Second;
        E.Raise(R.Swap, 'Third', Seen);
        Check(Seen + ' ' + Format(R.Swap, 0, 2), 'true Third 1');
    end;

    [Test]
    procedure EvaluateNumberNoCaption()
    var
        E: Codeunit "MLE Eval";
        R: Record "MLE Row";
        Seen: Text;
    begin
        R.Swap := R.Swap::Second;
        E.Raise(R.Swap, '7', Seen);
        Check(Seen + ' ' + Format(R.Swap, 0, 2), 'true 7 7');
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1', Actual);
    end;
}
