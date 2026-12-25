// The shapes next to a number passed as the fill of PadLeft and PadRight.
// The unchanged shapes come first: main flags a test that runs after a refused one.
codeunit 79100 "Pad Fill Neighbors"
{
    Subtype = Test;

    [Test]
    procedure VariantHoldingAText()
    var
        Fill: Variant;
        Result: Text;
    begin
        Fill := 'x';
        Result := 'ab'.PadLeft(4, Fill);
    end;

    [Test]
    procedure CharFill()
    var
        Fill: Char;
        Result: Text;
    begin
        Fill := 'x';
        Result := 'ab'.PadLeft(4, Fill);
    end;

    [Test]
    procedure NoFill()
    var
        Result: Text;
    begin
        Result := 'ab'.PadLeft(4);
    end;

    [Test]
    procedure WorkedOutText()
    var
        Counter: Integer;
        Result: Text;
    begin
        Counter := 7;
        Result := Counter.ToText().PadLeft(4, '0');
    end;

    [Test]
    procedure IntegerFill()
    var
        Result: Text;
    begin
        Result := 'ab'.PadLeft(4, 0);
    end;

    [Test]
    procedure ByteFillPadRight()
    var
        Fill: Byte;
        Result: Text;
    begin
        Fill := 255;
        Result := 'ab'.PadRight(4, Fill);
    end;

    [Test]
    procedure IntegerFillOutOfRangeCaught()
    var
        Fill: Integer;
        Result: Text;
    begin
        Fill := 65536;
        asserterror Result := 'ab'.PadLeft(1, Fill);
    end;

    [Test]
    procedure VariantHoldingABoolean()
    var
        Fill: Variant;
        Result: Text;
    begin
        Fill := true;
        Result := 'ab'.PadLeft(4, Fill);
    end;

    [Test]
    procedure SurrogateFromAnInteger()
    var
        Fill: Integer;
        Result: Text;
    begin
        Fill := 55296;
        Result := 'ab'.PadLeft(4, Fill);
    end;
}
