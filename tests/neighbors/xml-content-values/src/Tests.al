codeunit 50110 "NB Xml Content Values"
{
    Subtype = Test;

    [Test]
    procedure DocTypeBeforeValue()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r'); 
        asserterror E.Add(XmlDocumentType.Create('r'), 5);
        if GetLastErrorCode() <> 'Argument' then
            Error('error %1', GetLastErrorText());
        Check(Dump(E), '<r /> n=0 empty=Yes');
    end;

    [Test]
    procedure DocTypeBeforeEmptyDate()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r'); 
        asserterror E.Add(XmlDocumentType.Create('r'), '', DMY2Date(5, 3, 2026));
        if GetLastErrorCode() <> 'Argument' then
            Error('error %1', GetLastErrorText());
        Check(Dump(E), '<r /> n=0 empty=Yes');
    end;

    [Test]
    procedure DocTypeBeforeValueUsed()
    var
        E: XmlElement;
        Ok: Boolean;
    begin
        E := XmlElement.Create('r'); 
        asserterror Ok := E.Add(XmlDocumentType.Create('r'), 5);
        if GetLastErrorCode() <> 'Argument' then
            Error('error %1', GetLastErrorText());
    end;

    [Test]
    procedure IntegerNextToTextNodeAsBefore()
    var
        E: XmlElement;
        T: XmlText;
    begin
        E := XmlElement.Create('r');
        T := XmlText.Create('x');
        E.Add(T);
        T.AddAfterSelf(5);
        Check(Dump(E), '<r>x5</r> n=2 empty=No');
    end;

    [Test]
    procedure LabelV()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        Lbl: Label 'La <b>';
    begin
        
        E := XmlElement.Create('a', '', Lbl);
        F := XmlElement.Create('a');
        F.Add(Lbl);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>La &lt;b&gt;</a> n=1 empty=No | add <a>La &lt;b&gt;</a> n=1 empty=No');
    end;

    [Test]
    procedure AfterTwoTexts()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        D2 := DMY2Date(6, 3, 2026);
        E := XmlElement.Create('r');
        C := XmlElement.Create('c');
        E.Add(C);
        C.AddAfterSelf('s', 't');
        Check(Dump(E), '<r><c />st</r> n=3 empty=No');
    end;

    [Test]
    procedure ReplaceWithTexts()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        D2 := DMY2Date(6, 3, 2026);
        E := XmlElement.Create('r');
        C := XmlElement.Create('c');
        E.Add(C);
        C.ReplaceWith('s', 't');
        Check(Dump(E), '<r>st</r> n=2 empty=No');
    end;

    [Test]
    procedure IntZero()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Integer;
    begin
        V := 0;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>0</a> n=1 empty=No | add <a>0</a> n=1 empty=No');
    end;

    [Test]
    procedure IntNeg()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Integer;
    begin
        V := -7;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>-7</a> n=1 empty=No | add <a>-7</a> n=1 empty=No');
    end;

    [Test]
    procedure BigNeg()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: BigInteger;
    begin
        V := -123456789012L;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>-123456789012</a> n=1 empty=No | add <a>-123456789012</a> n=1 empty=No');
    end;

    [Test]
    procedure Dec2()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Decimal;
    begin
        V := 12.50;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>12.5</a> n=1 empty=No | add <a>12.5</a> n=1 empty=No');
    end;

    [Test]
    procedure Dec6()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Decimal;
    begin
        V := 3.141592;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>3.141592</a> n=1 empty=No | add <a>3.141592</a> n=1 empty=No');
    end;

    [Test]
    procedure DecNeg()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Decimal;
    begin
        V := -1234567.25;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>-1234567.25</a> n=1 empty=No | add <a>-1234567.25</a> n=1 empty=No');
    end;

    [Test]
    procedure DecWhole()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Decimal;
    begin
        V := 1000000;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>1000000</a> n=1 empty=No | add <a>1000000</a> n=1 empty=No');
    end;

    [Test]
    procedure DecNegZero()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Decimal;
    begin
        V := -0.00;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>0</a> n=1 empty=No | add <a>0</a> n=1 empty=No');
    end;

    [Test]
    procedure BoolTrue()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Boolean;
    begin
        V := true;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>true</a> n=1 empty=No | add <a>true</a> n=1 empty=No');
    end;

    [Test]
    procedure ByteV()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Byte;
    begin
        V := 65;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>A</a> n=1 empty=No | add <a>A</a> n=1 empty=No');
    end;

    [Test]
    procedure CharV()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Char;
    begin
        V := 228;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>ä</a> n=1 empty=No | add <a>ä</a> n=1 empty=No');
    end;

    [Test]
    procedure CharLt()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Char;
    begin
        V := 60;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>&lt;</a> n=1 empty=No | add <a>&lt;</a> n=1 empty=No');
    end;

    [Test]
    procedure TimeMs()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Time;
    begin
        V := 235959.123T;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>23:59:59.123</a> n=1 empty=No | add <a>23:59:59.123</a> n=1 empty=No');
    end;

    [Test]
    procedure DurNeg()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Duration;
    begin
        V := -90000;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>-P0DT0H1M30.0S</a> n=1 empty=No | add <a>-P0DT0H1M30.0S</a> n=1 empty=No');
    end;

    [Test]
    procedure DurDays()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Duration;
    begin
        V := 183845123;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>P2DT3H4M5.123S</a> n=1 empty=No | add <a>P2DT3H4M5.123S</a> n=1 empty=No');
    end;

    [Test]
    procedure DurZero()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Duration;
    begin
        V := 0;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>P0DT0H0M0.0S</a> n=1 empty=No | add <a>P0DT0H0M0.0S</a> n=1 empty=No');
    end;

    [Test]
    procedure DateTimeV()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: DateTime;
    begin
        V := CreateDateTime(DMY2Date(5, 3, 2026), 143015.5T);
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>2026-03-05T14:30:15.5Z</a> n=1 empty=No | add <a>2026-03-05T14:30:15.5Z</a> n=1 empty=No');
    end;

    [Test]
    procedure GuidV()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Guid;
    begin
        Evaluate(V, '{ABCDEF12-3456-7890-ABCD-EF1234567890}');
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>{ABCDEF12-3456-7890-ABCD-EF1234567890}</a> n=1 empty=No | add <a>{ABCDEF12-3456-7890-ABCD-EF1234567890}</a> n=1 empty=No');
    end;

    [Test]
    procedure EnumTen()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Enum "Obs Xml Enum";
    begin
        V := V::Ten;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>10</a> n=1 empty=No | add <a>10</a> n=1 empty=No');
    end;

    [Test]
    procedure OptionC()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Option A,B,C;
    begin
        V := V::C;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>2</a> n=1 empty=No | add <a>2</a> n=1 empty=No');
    end;

    [Test]
    procedure VariantDate()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Variant;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        V := D;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>2026-03-05</a> n=1 empty=No | add <a>2026-03-05</a> n=1 empty=No');
    end;

    [Test]
    procedure VariantDec()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Variant;
        D: Decimal;
    begin
        D := 2.5;
        V := D;
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>2.5</a> n=1 empty=No | add <a>2.5</a> n=1 empty=No');
    end;

    [Test]
    procedure RecDate()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        R: Record "Obs Xml Row" temporary;
    begin
        R.D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('a', '', R.D);
        F := XmlElement.Create('a');
        F.Add(R.D);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>2026-03-05</a> n=1 empty=No | add <a>2026-03-05</a> n=1 empty=No');
    end;

    [Test]
    procedure RecOption()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        R: Record "Obs Xml Row" temporary;
    begin
        R.O := R.O::C;
        E := XmlElement.Create('a', '', R.O);
        F := XmlElement.Create('a');
        F.Add(R.O);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>2</a> n=1 empty=No | add <a>2</a> n=1 empty=No');
    end;

    [Test]
    procedure RecDecimal()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        R: Record "Obs Xml Row" temporary;
    begin
        R.Amt := 5;
        E := XmlElement.Create('a', '', R.Amt);
        F := XmlElement.Create('a');
        F.Add(R.Amt);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>5</a> n=1 empty=No | add <a>5</a> n=1 empty=No');
    end;

    [Test]
    procedure DateFormulaV()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: DateFormula;
    begin
        Evaluate(V, '<1M+2D>');
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>1M+2D</a> n=1 empty=No | add <a>1M+2D</a> n=1 empty=No');
    end;

    [Test]
    procedure ClosingDateV()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        V: Date;
    begin
        V := ClosingDate(DMY2Date(31, 12, 2025));
        E := XmlElement.Create('a', '', V);
        F := XmlElement.Create('a');
        F.Add(V);
        Check(StrSubstNo('%1 | add %2', Dump(E), Dump(F)), '<a>2025-12-31</a> n=1 empty=No | add <a>2025-12-31</a> n=1 empty=No');
    end;

    [Test]
    procedure AfterTwoDates()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        D2 := DMY2Date(6, 3, 2026);
        E := XmlElement.Create('r');
        C := XmlElement.Create('c');
        E.Add(C);
        C.AddAfterSelf(D1, D2);
        Check(Dump(E), '<r><c />2026-03-052026-03-06</r> n=2 empty=No');
    end;

    [Test]
    procedure BeforeDateText()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        D2 := DMY2Date(6, 3, 2026);
        E := XmlElement.Create('r');
        C := XmlElement.Create('c');
        E.Add(C);
        C.AddBeforeSelf(D1, 't');
        Check(Dump(E), '<r>2026-03-05t<c /></r> n=2 empty=No');
    end;

    [Test]
    procedure BeforeTwoDec()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        D2 := DMY2Date(6, 3, 2026);
        E := XmlElement.Create('r');
        C := XmlElement.Create('c');
        E.Add(C);
        C.AddBeforeSelf(1.5, -2);
        Check(Dump(E), '<r>1.5-2<c /></r> n=2 empty=No');
    end;

    [Test]
    procedure ReplaceWithTwo()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        D2 := DMY2Date(6, 3, 2026);
        E := XmlElement.Create('r');
        C := XmlElement.Create('c');
        E.Add(C);
        C.ReplaceWith(D1, D2);
        Check(Dump(E), '<r>2026-03-052026-03-06</r> n=1 empty=No');
    end;

    [Test]
    procedure ReplaceWithBool()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        D2 := DMY2Date(6, 3, 2026);
        E := XmlElement.Create('r');
        C := XmlElement.Create('c');
        E.Add(C);
        C.ReplaceWith(true);
        Check(Dump(E), '<r>true</r> n=1 empty=No');
    end;

    [Test]
    procedure ReplaceNodesTwo()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        D2 := DMY2Date(6, 3, 2026);
        E := XmlElement.Create('r');
        C := XmlElement.Create('c');
        E.Add(C);
        E.ReplaceNodes(D1, D2);
        Check(Dump(E), '<r>2026-03-052026-03-06</r> n=1 empty=No');
    end;

    [Test]
    procedure ReplaceNodesMixed()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        D2 := DMY2Date(6, 3, 2026);
        E := XmlElement.Create('r');
        C := XmlElement.Create('c');
        E.Add(C);
        E.ReplaceNodes(1, XmlElement.Create('d'), 'u', false);
        Check(Dump(E), '<r>1<d />ufalse</r> n=3 empty=No');
    end;

    [Test]
    procedure AddFirstDateText()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        D2 := DMY2Date(6, 3, 2026);
        E := XmlElement.Create('r');
        C := XmlElement.Create('c');
        E.Add(C);
        E.AddFirst(D1, 't');
        Check(Dump(E), '<r>2026-03-05t<c /></r> n=2 empty=No');
    end;

    [Test]
    procedure AfterZeroDate()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        D2 := DMY2Date(6, 3, 2026);
        E := XmlElement.Create('r');
        C := XmlElement.Create('c');
        E.Add(C);
        C.AddAfterSelf(0D);
        Check(Dump(E), '<r><c /></r> n=1 empty=No');
    end;

    [Test]
    procedure ReplaceWithZeroDate()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        D2 := DMY2Date(6, 3, 2026);
        E := XmlElement.Create('r');
        C := XmlElement.Create('c');
        E.Add(C);
        C.ReplaceWith(0D);
        Check(Dump(E), '<r></r> n=0 empty=No');
    end;

    [Test]
    procedure ReplaceNodesZeroDate()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        D2 := DMY2Date(6, 3, 2026);
        E := XmlElement.Create('r');
        C := XmlElement.Create('c');
        E.Add(C);
        E.ReplaceNodes(0D);
        Check(Dump(E), '<r></r> n=0 empty=No');
    end;

    [Test]
    procedure AddAfterText()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        D2 := DMY2Date(6, 3, 2026);
        E := XmlElement.Create('r');
        C := XmlElement.Create('c');
        E.Add(C);
        E.Add('s');
        E.Add(D1);
        E.Add(5);
        Check(Dump(E), '<r><c />s2026-03-055</r> n=2 empty=No');
    end;

    [Test]
    procedure TextNodeAfterDate()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        D2 := DMY2Date(6, 3, 2026);
        E := XmlElement.Create('r');
        C := XmlElement.Create('c');
        E.Add(C);
        T := XmlText.Create('x');
        E.Add(T);
        T.AddAfterSelf(D1);
        Check(Dump(E), '<r><c />x2026-03-05</r> n=2 empty=No');
    end;

    [Test]
    procedure TextNodeReplaceDec()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        D1 := DMY2Date(5, 3, 2026);
        D2 := DMY2Date(6, 3, 2026);
        E := XmlElement.Create('r');
        C := XmlElement.Create('c');
        E.Add(C);
        T := XmlText.Create('x');
        E.Add(T);
        T.ReplaceWith(1.5);
        Check(Dump(E), '<r><c />1.5</r> n=2 empty=No');
    end;

    [Test]
    procedure German()
    var
        E: XmlElement;
        F: XmlElement;
        S: Text;
        D1: Date;
        V: Text;
        D2: Date;
        C: XmlElement;
        N: XmlNode;
        T: XmlText;
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        GlobalLanguage(1031);
        E := XmlElement.Create('a', '', 1234.5, ' ', DMY2Date(5, 3, 2026), ' ', true, ' ', 143015T);
        V := Dump(E);
        GlobalLanguage(1033);
        Check(V.Replace('Nein', 'No'), '<a>1234.5 2026-03-05 true 14:30:15</a> n=1 empty=No');
    end;

    [Test]
    procedure BeforeSelfBehindTextNode()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        X := XmlText.Create('x'); E.Add(X); C := XmlElement.Create('c'); E.Add(C); C.AddBeforeSelf(5);
        Check(Nodes(E), 'T[x5]E[c]');
    end;

    [Test]
    procedure ReplaceWithBehindTextNode()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        X := XmlText.Create('x'); E.Add(X); C := XmlElement.Create('c'); E.Add(C); C.ReplaceWith(5);
        Check(Nodes(E), 'T[x5]');
    end;

    [Test]
    procedure BehindTextBefore()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        X := XmlText.Create('x'); E.Add(X); C := XmlElement.Create('c'); E.Add(C); C.AddBeforeSelf(D);
        Check(Nodes(E), 'T[x2026-03-05]E[c]');
    end;

    [Test]
    procedure BehindTextReplace()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        X := XmlText.Create('x'); E.Add(X); C := XmlElement.Create('c'); E.Add(C); C.ReplaceWith(D);
        Check(Nodes(E), 'T[x2026-03-05]');
    end;

    [Test]
    procedure BehindTextStringValue()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        X := XmlText.Create('x'); E.Add(X); C := XmlElement.Create('c'); E.Add(C); C.AddBeforeSelf('s', D);
        Check(Nodes(E), 'T[xs2026-03-05]E[c]');
    end;

    [Test]
    procedure BehindTextValueElement()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        X := XmlText.Create('x'); E.Add(X); C := XmlElement.Create('c'); E.Add(C); C.AddBeforeSelf(D, XmlElement.Create('d'));
        Check(Nodes(E), 'T[x2026-03-05]E[d]E[c]');
    end;

    [Test]
    procedure BehindTextElementValue()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        X := XmlText.Create('x'); E.Add(X); C := XmlElement.Create('c'); E.Add(C); C.AddBeforeSelf(XmlElement.Create('d'), D);
        Check(Nodes(E), 'T[x]E[d]T[2026-03-05]E[c]');
    end;

    [Test]
    procedure BehindCData()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        E.Add(XmlCData.Create('x')); C := XmlElement.Create('c'); E.Add(C); C.AddBeforeSelf(D);
        Check(Nodes(E), 'CD[x]T[2026-03-05]E[c]');
    end;

    [Test]
    procedure BehindTextThenText()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        X := XmlText.Create('x'); E.Add(X); C := XmlElement.Create('c'); E.Add(C); Z := XmlText.Create('z'); E.Add(Z); C.ReplaceWith(D);
        Check(Nodes(E), 'T[x2026-03-05]T[z]');
    end;

    [Test]
    procedure BeforeSecondText()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        X := XmlText.Create('x'); E.Add(X); Z := XmlText.Create('z'); E.Add(Z); Z.AddBeforeSelf(D);
        Check(Nodes(E), 'T[x2026-03-05]T[z]');
    end;

    [Test]
    procedure CDataReplacedBehindText()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        X := XmlText.Create('x'); E.Add(X); CD := XmlCData.Create('q'); E.Add(CD); CD.ReplaceWith(D);
        Check(Nodes(E), 'T[x2026-03-05]');
    end;

    [Test]
    procedure XmlTextArgThenValueBefore()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        X := XmlText.Create('x'); E.Add(X); C := XmlElement.Create('c'); E.Add(C); C.AddBeforeSelf(XmlText.Create('t'), D);
        Check(Nodes(E), 'T[x]T[t2026-03-05]E[c]');
    end;

    [Test]
    procedure XmlTextArgThenValueCreate()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        E := XmlElement.Create('r', '', XmlText.Create('t'), D);
        Check(Nodes(E), 'T[t2026-03-05]');
    end;

    [Test]
    procedure XmlTextArgThenValueAddFirst()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        E.AddFirst(XmlText.Create('t'), D);
        Check(Nodes(E), 'T[t2026-03-05]');
    end;

    [Test]
    procedure XmlTextArgThenValueReplaceNodes()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        E.ReplaceNodes(XmlText.Create('t'), D);
        Check(Nodes(E), 'T[t2026-03-05]');
    end;

    [Test]
    procedure AttributeDoesNotPartValues()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        E.ReplaceNodes(D, XmlAttribute.Create('n', 'v'), D);
        Check(Nodes(E), 'T[2026-03-052026-03-05]');
    end;

    [Test]
    procedure ValueBeforeAttributeElement()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        X := XmlText.Create('x'); E.Add(X); C := XmlElement.Create('c'); E.Add(C); asserterror C.AddBeforeSelf(D, XmlAttribute.Create('n', 'v'));
        Check(Nodes(E), 'T[x]E[c]');
    end;

    [Test]
    procedure ValueBeforeAttributeText()
    var
        E: XmlElement;
        C: XmlElement;
        X: XmlText;
        Z: XmlText;
        CD: XmlCData;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2026);
        E := XmlElement.Create('r');
        X := XmlText.Create('x'); E.Add(X); asserterror X.AddAfterSelf(D, XmlAttribute.Create('n', 'v'));
        Check(Nodes(E), 'T[x]');
    end;

    [Test]
    procedure CreateZeroDateDocType()
    var
        E: XmlElement;
    begin
        asserterror E := XmlElement.Create('r', '', 0D, XmlDocumentType.Create('r'));
        if GetLastErrorCode() <> 'Argument' then
            Error('error %1', GetLastErrorText());
    end;

    [Test]
    procedure CreateDateDocType()
    var
        E: XmlElement;
    begin
        asserterror E := XmlElement.Create('r', '', DMY2Date(5, 3, 2026), XmlDocumentType.Create('r'));
        if GetLastErrorCode() <> 'Argument' then
            Error('error %1', GetLastErrorText());
    end;

    [Test]
    procedure CreateZeroDateAttribute()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r', '', 0D, XmlAttribute.Create('n', 'v'));
        Check(StrSubstNo('%1 attrs=%2', Dump(E), Attrs(E)), '<r n="v"></r> n=0 empty=No attrs=1');
    end;

    [Test]
    procedure AddZeroDateAttribute()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r'); 
        E.Add(0D, XmlAttribute.Create('n', 'v'));
        Check(StrSubstNo('%1 attrs=%2', Dump(E), Attrs(E)), '<r n="v"></r> n=0 empty=No attrs=1');
    end;

    [Test]
    procedure ReplaceZeroDateAttribute()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r'); E.Add('old'); 
        E.ReplaceNodes(0D, XmlAttribute.Create('n', 'v'));
        Check(StrSubstNo('%1 attrs=%2', Dump(E), Attrs(E)), '<r n="v"></r> n=0 empty=No attrs=1');
    end;

    [Test]
    procedure ReplaceStringDocTypeDate()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('r'); E.Add('old'); 
        asserterror E.ReplaceNodes('s', XmlDocumentType.Create('r'), DMY2Date(5, 3, 2026));
        if GetLastErrorCode() <> 'Argument' then
            Error('error %1', GetLastErrorText());
        Check(Nodes(E), 'T[s]');
    end;

    local procedure Attrs(E: XmlElement): Integer
    var
        A: XmlAttributeCollection;
    begin
        A := E.Attributes();
        exit(A.Count());
    end;

    local procedure Nodes(E: XmlElement): Text
    var
        L: XmlNodeList;
        N: XmlNode;
        K: Text;
    begin
        L := E.GetChildNodes();
        foreach N in L do
            if N.IsXmlText() then
                K += 'T[' + N.AsXmlText().Value() + ']'
            else
                if N.IsXmlCData() then
                    K += 'CD[' + N.AsXmlCData().Value() + ']'
                else
                    K += 'E[' + N.AsXmlElement().Name() + ']';
        exit(K);
    end;

    local procedure Dump(E: XmlElement): Text
    var
        L: XmlNodeList;
        S: Text;
    begin
        E.WriteTo(S);
        L := E.GetChildNodes();
        exit(StrSubstNo('%1 n=%2 empty=%3', S, L.Count(), E.IsEmpty()));
    end;

    local procedure Check(Actual: Text; Expected: Text)
    var
        C: Char;
        CR: Char;
    begin
        C := 10;
        CR := 13;
        Actual := Actual.Replace(Format(CR), '').Replace(Format(C), '').Replace('  <', '<');
        if Actual <> Expected then
            Error('got %1, expected %2', Actual, Expected);
    end;
}
