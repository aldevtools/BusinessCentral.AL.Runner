// One test per codeunit: a refused test makes the later tests of its codeunit not run.
codeunit 97610 "N46 T01"
{
    Subtype = Test;

    [Test]
    procedure Reporter_SubstNoThenLogMessage()
    var
        Lib: Codeunit "N46 Lib";
        T: Text;
        N: Integer;
    begin
        Lib.Log(StrSubstNo('Sending email with attachment file size: %1, Content type: %2', Lib.PdfSize(), 'application/pdf'));
    end;
}

codeunit 97611 "N46 T02"
{
    Subtype = Test;

    [Test]
    procedure SubstNo_KeptInTextThenLogged()
    var
        Lib: Codeunit "N46 Lib";
        T: Text;
        N: Integer;
    begin
        T := StrSubstNo('size %1', Lib.PdfSize()); Lib.Log(T);
    end;
}

codeunit 97612 "N46 T03"
{
    Subtype = Test;

    [Test]
    procedure SubstNo_SecondValueIsTheSize()
    var
        Lib: Codeunit "N46 Lib";
        T: Text;
        N: Integer;
    begin
        Lib.Log(StrSubstNo('%1 %2', 'a', Lib.PdfSize()));
    end;
}

codeunit 97613 "N46 T04"
{
    Subtype = Test;

    [Test]
    procedure SubstNo_OrdinaryNumberStillAnswers()
    var
        Lib: Codeunit "N46 Lib";
        T: Text;
        N: Integer;
    begin
        if StrSubstNo('size %1', 5) <> 'size 5' then Error('wrong');
    end;
}

codeunit 97614 "N46 T05"
{
    Subtype = Test;

    [Test]
    procedure SubstNo_StrLenOfTheText()
    var
        Lib: Codeunit "N46 Lib";
        T: Text;
        N: Integer;
    begin
        if StrLen(StrSubstNo('size %1', Lib.PdfSize())) = 0 then Error('empty');
    end;
}

codeunit 97615 "N46 T06"
{
    Subtype = Test;

    [Test]
    procedure SubstNo_TextInMessage()
    var
        Lib: Codeunit "N46 Lib";
        T: Text;
        N: Integer;
    begin
        Message(StrSubstNo('size %1', Lib.PdfSize()));
    end;
}

codeunit 97616 "N46 T07"
{
    Subtype = Test;

    [Test]
    procedure SubstNo_TextInError()
    var
        Lib: Codeunit "N46 Lib";
        T: Text;
        N: Integer;
    begin
        asserterror Error(StrSubstNo('size %1', Lib.PdfSize()));
    end;
}

codeunit 97617 "N46 T08"
{
    Subtype = Test;

    [Test]
    procedure SubstNo_TextCompared()
    var
        Lib: Codeunit "N46 Lib";
        T: Text;
        N: Integer;
    begin
        if StrSubstNo('size %1', Lib.PdfSize()) = 'size 5' then Error('equal');
    end;
}

codeunit 97618 "N46 T09"
{
    Subtype = Test;

    [Test]
    procedure SubstNo_HashFieldWidth()
    var
        Lib: Codeunit "N46 Lib";
        T: Text;
        N: Integer;
    begin
        T := StrSubstNo('#1####', Lib.PdfSize());
    end;
}

codeunit 97619 "N46 T10"
{
    Subtype = Test;

    [Test]
    procedure SubstNo_SizeTemplate()
    var
        Lib: Codeunit "N46 Lib";
        T: Text;
        N: Integer;
    begin
        T := StrSubstNo(Lib.PdfSize(), 'x');
    end;
}

codeunit 97620 "N46 T11"
{
    Subtype = Test;

    [Test]
    procedure Message_GivenTheSize()
    var
        Lib: Codeunit "N46 Lib";
        T: Text;
        N: Integer;
    begin
        Message('size %1', Lib.PdfSize());
    end;
}

codeunit 97621 "N46 T12"
{
    Subtype = Test;

    [Test]
    procedure Error_GivenTheSize()
    var
        Lib: Codeunit "N46 Lib";
        T: Text;
        N: Integer;
    begin
        asserterror Error('size %1', Lib.PdfSize());
    end;
}

codeunit 97622 "N46 T13"
{
    Subtype = Test;

    [Test]
    procedure Format_OfTheSize()
    var
        Lib: Codeunit "N46 Lib";
        T: Text;
        N: Integer;
    begin
        T := Format(Lib.PdfSize());
    end;
}

codeunit 97623 "N46 T14"
{
    Subtype = Test;

    [Test]
    procedure Arithmetic_OnTheSize()
    var
        Lib: Codeunit "N46 Lib";
        T: Text;
        N: Integer;
    begin
        N := Lib.PdfSize() + 1;
    end;
}

codeunit 97624 "N46 T15"
{
    Subtype = Test;

    [Test]
    procedure Comparison_WithZero()
    var
        Lib: Codeunit "N46 Lib";
        T: Text;
        N: Integer;
    begin
        if Lib.PdfSize() <= 0 then Error('not greater than 0');
    end;
}

