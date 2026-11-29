codeunit 50101 "NB Compile Neighbors"
{
    Subtype = Test;

    var
        GlobalImpl: Codeunit "NB Impl";

    [Test]
    procedure KeyRefFieldCountAssigned()
    var
        RecRef: RecordRef;
        KR: KeyRef;
        N: Integer;
    begin
        // The control of issue 9585: the result used.
        RecRef.Open(Database::"NB Row");
        KR := RecRef.KeyIndex(1);
        N := KR.FieldCount();
        if N <> 1 then
            Error('FieldCount %1', N);
    end;

    [Test]
    procedure KeyRefFieldCountStatementOnParameter()
    var
        RecRef: RecordRef;
    begin
        // A KeyRef parameter as the receiver: not measured, compiles as on main.
        RecRef.Open(Database::"NB Row");
        DropFieldCount(RecRef.KeyIndex(1));
    end;

    local procedure DropFieldCount(KR: KeyRef)
    begin
        KR.FieldCount();
    end;

    [Test]
    procedure ClearLocalLabel()
    var
        L: Label 'abc';
    begin
        // A local Label: not measured (2628 pins a global one), compiles as on main.
        Clear(L);
        if L <> 'abc' then
            Error('Label %1', L);
    end;

    [Test]
    procedure ClearVariable()
    var
        I: Integer;
    begin
        I := 5;
        Clear(I);
        if I <> 0 then
            Error('I %1', I);
    end;

    [Test]
    procedure XmlReadFromInStream()
    var
        Row: Record "NB Row";
        OutS: OutStream;
        InS: InStream;
        XD: XmlDocument;
        B: Boolean;
    begin
        // The control of issue 9586: an InStream.
        Row.Content.CreateOutStream(OutS);
        OutS.WriteText('<a/>');
        Row.Content.CreateInStream(InS);
        B := XmlDocument.ReadFrom(InS, XD);
        if not B then
            Error('not read');
    end;

    [Test]
    procedure XmlReadFromText()
    var
        XD: XmlDocument;
        B: Boolean;
    begin
        B := XmlDocument.ReadFrom('<a/>', XD);
        if not B then
            Error('not read');
    end;

    [Test]
    procedure CodeunitToInterfaceByValue()
    var
        C: Codeunit "NB Impl";
    begin
        // By value: compiles (the control of 3833).
        if ByValue(C) <> 7 then
            Error('by value');
    end;

    [Test]
    procedure GlobalCodeunitToVarInterface()
    begin
        // A global codeunit variable to a var Interface parameter: not measured, compiles as on main.
        if ByVar(GlobalImpl) <> 7 then
            Error('by var');
    end;

    local procedure ByValue(I: Interface "NB Calc"): Integer
    begin
        exit(I.Calc());
    end;

    local procedure ByVar(var I: Interface "NB Calc"): Integer
    begin
        exit(I.Calc());
    end;

    [Test]
    procedure DecimalMaxTimesOne()
    var
        D: Decimal;
    begin
        // Corpus pull request 1669 compiles MAX * 1 and MAX + 0.
        D := 79228162514264337593543950335.0 * 1;
        D := 79228162514264337593543950335.0 + 0;
        if D <= 0 then
            Error('D %1', D);
    end;

    [Test]
    procedure IntegerProductThatFits()
    var
        B: BigInteger;
    begin
        B := 30 * 24 * 60 * 60;
        if B <> 2592000 then
            Error('B %1', B);
    end;
}
