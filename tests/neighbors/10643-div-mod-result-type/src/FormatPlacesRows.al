// Format of a Decimal field with other DecimalPlaces and AutoFormat types in a length (al-runner issue 10643, review round 7 HIGH 1): the cells of
// FormatDecimalFieldPlaces.al (local BC 28.5). The AutoFormatType 1 tests expect the BC 28 and later values (BC 27 rounds no amount field).
table 73006 "NB10643 Field Places"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; DP00; Decimal) { DecimalPlaces = 0 : 0; }
        field(3; DP22; Decimal) { DecimalPlaces = 2 : 2; }
        field(4; DP35; Decimal) { DecimalPlaces = 3 : 5; }
        field(5; DP05; Decimal) { DecimalPlaces = 0 : 5; }
        field(6; Amt1; Decimal) { AutoFormatType = 1; }
        field(7; Amt1B; Decimal) { AutoFormatType = 1; AutoFormatExpression = ''; }
        field(8; Unit2; Decimal) { AutoFormatType = 2; }
        field(9; Cust10; Decimal) { AutoFormatType = 10; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 73007 "NB10643 Format Field Places"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure Fld_DP00_Pos()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.DP00 := 12.3456;
        Expect('[12]', '[' + Format(Rec.DP00, 0, 0) + ']');
        Expect('[1]', '[' + Format(Rec.DP00, 1, 0) + ']');
        Expect('[12]', '[' + Format(Rec.DP00, 2, 0) + ']');
        Expect('[ 12]', '[' + Format(Rec.DP00, 3, 0) + ']');
        Expect('[  12]', '[' + Format(Rec.DP00, 4, 0) + ']');
        Expect('[   12]', '[' + Format(Rec.DP00, 5, 0) + ']');
        Expect('[    12]', '[' + Format(Rec.DP00, 6, 0) + ']');
        Expect('[     12]', '[' + Format(Rec.DP00, 7, 0) + ']');
        Expect('[      12]', '[' + Format(Rec.DP00, 8, 0) + ']');
        Expect('[       12]', '[' + Format(Rec.DP00, 9, 0) + ']');
        Expect('[        12]', '[' + Format(Rec.DP00, 10, 0) + ']');
        Expect('[              12]', '[' + Format(Rec.DP00, 16, 0) + ']');
        Expect('[12]', '[' + Format(Rec.DP00, 0, 9) + ']');
        Expect('[1]', '[' + Format(Rec.DP00, 1, 9) + ']');
        Expect('[12]', '[' + Format(Rec.DP00, 2, 9) + ']');
        Expect('[ 12]', '[' + Format(Rec.DP00, 3, 9) + ']');
        Expect('[  12]', '[' + Format(Rec.DP00, 4, 9) + ']');
        Expect('[   12]', '[' + Format(Rec.DP00, 5, 9) + ']');
        Expect('[    12]', '[' + Format(Rec.DP00, 6, 9) + ']');
        Expect('[     12]', '[' + Format(Rec.DP00, 7, 9) + ']');
        Expect('[      12]', '[' + Format(Rec.DP00, 8, 9) + ']');
        Expect('[       12]', '[' + Format(Rec.DP00, 9, 9) + ']');
        Expect('[        12]', '[' + Format(Rec.DP00, 10, 9) + ']');
        Expect('[              12]', '[' + Format(Rec.DP00, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_DP00_Neg()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.DP00 := -12.3456;
        Expect('[-12]', '[' + Format(Rec.DP00, 0, 0) + ']');
        Expect('[-]', '[' + Format(Rec.DP00, 1, 0) + ']');
        Expect('[-1]', '[' + Format(Rec.DP00, 2, 0) + ']');
        Expect('[-12]', '[' + Format(Rec.DP00, 3, 0) + ']');
        Expect('[ -12]', '[' + Format(Rec.DP00, 4, 0) + ']');
        Expect('[  -12]', '[' + Format(Rec.DP00, 5, 0) + ']');
        Expect('[   -12]', '[' + Format(Rec.DP00, 6, 0) + ']');
        Expect('[    -12]', '[' + Format(Rec.DP00, 7, 0) + ']');
        Expect('[     -12]', '[' + Format(Rec.DP00, 8, 0) + ']');
        Expect('[      -12]', '[' + Format(Rec.DP00, 9, 0) + ']');
        Expect('[       -12]', '[' + Format(Rec.DP00, 10, 0) + ']');
        Expect('[             -12]', '[' + Format(Rec.DP00, 16, 0) + ']');
        Expect('[-12]', '[' + Format(Rec.DP00, 0, 9) + ']');
        Expect('[-]', '[' + Format(Rec.DP00, 1, 9) + ']');
        Expect('[-1]', '[' + Format(Rec.DP00, 2, 9) + ']');
        Expect('[-12]', '[' + Format(Rec.DP00, 3, 9) + ']');
        Expect('[ -12]', '[' + Format(Rec.DP00, 4, 9) + ']');
        Expect('[  -12]', '[' + Format(Rec.DP00, 5, 9) + ']');
        Expect('[   -12]', '[' + Format(Rec.DP00, 6, 9) + ']');
        Expect('[    -12]', '[' + Format(Rec.DP00, 7, 9) + ']');
        Expect('[     -12]', '[' + Format(Rec.DP00, 8, 9) + ']');
        Expect('[      -12]', '[' + Format(Rec.DP00, 9, 9) + ']');
        Expect('[       -12]', '[' + Format(Rec.DP00, 10, 9) + ']');
        Expect('[             -12]', '[' + Format(Rec.DP00, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_DP00_Zero()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.DP00 := 0;
        Expect('[0]', '[' + Format(Rec.DP00, 0, 0) + ']');
        Expect('[0]', '[' + Format(Rec.DP00, 1, 0) + ']');
        Expect('[ 0]', '[' + Format(Rec.DP00, 2, 0) + ']');
        Expect('[  0]', '[' + Format(Rec.DP00, 3, 0) + ']');
        Expect('[   0]', '[' + Format(Rec.DP00, 4, 0) + ']');
        Expect('[    0]', '[' + Format(Rec.DP00, 5, 0) + ']');
        Expect('[     0]', '[' + Format(Rec.DP00, 6, 0) + ']');
        Expect('[      0]', '[' + Format(Rec.DP00, 7, 0) + ']');
        Expect('[       0]', '[' + Format(Rec.DP00, 8, 0) + ']');
        Expect('[        0]', '[' + Format(Rec.DP00, 9, 0) + ']');
        Expect('[         0]', '[' + Format(Rec.DP00, 10, 0) + ']');
        Expect('[               0]', '[' + Format(Rec.DP00, 16, 0) + ']');
        Expect('[0]', '[' + Format(Rec.DP00, 0, 9) + ']');
        Expect('[0]', '[' + Format(Rec.DP00, 1, 9) + ']');
        Expect('[ 0]', '[' + Format(Rec.DP00, 2, 9) + ']');
        Expect('[  0]', '[' + Format(Rec.DP00, 3, 9) + ']');
        Expect('[   0]', '[' + Format(Rec.DP00, 4, 9) + ']');
        Expect('[    0]', '[' + Format(Rec.DP00, 5, 9) + ']');
        Expect('[     0]', '[' + Format(Rec.DP00, 6, 9) + ']');
        Expect('[      0]', '[' + Format(Rec.DP00, 7, 9) + ']');
        Expect('[       0]', '[' + Format(Rec.DP00, 8, 9) + ']');
        Expect('[        0]', '[' + Format(Rec.DP00, 9, 9) + ']');
        Expect('[         0]', '[' + Format(Rec.DP00, 10, 9) + ']');
        Expect('[               0]', '[' + Format(Rec.DP00, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_DP22_Pos()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.DP22 := 12.3456;
        Expect('[12.35]', '[' + Format(Rec.DP22, 0, 0) + ']');
        Expect('[1]', '[' + Format(Rec.DP22, 1, 0) + ']');
        Expect('[12]', '[' + Format(Rec.DP22, 2, 0) + ']');
        Expect('[12.]', '[' + Format(Rec.DP22, 3, 0) + ']');
        Expect('[12.3]', '[' + Format(Rec.DP22, 4, 0) + ']');
        Expect('[12.35]', '[' + Format(Rec.DP22, 5, 0) + ']');
        Expect('[ 12.35]', '[' + Format(Rec.DP22, 6, 0) + ']');
        Expect('[  12.35]', '[' + Format(Rec.DP22, 7, 0) + ']');
        Expect('[   12.35]', '[' + Format(Rec.DP22, 8, 0) + ']');
        Expect('[    12.35]', '[' + Format(Rec.DP22, 9, 0) + ']');
        Expect('[     12.35]', '[' + Format(Rec.DP22, 10, 0) + ']');
        Expect('[           12.35]', '[' + Format(Rec.DP22, 16, 0) + ']');
        Expect('[12.35]', '[' + Format(Rec.DP22, 0, 9) + ']');
        Expect('[1]', '[' + Format(Rec.DP22, 1, 9) + ']');
        Expect('[12]', '[' + Format(Rec.DP22, 2, 9) + ']');
        Expect('[12.]', '[' + Format(Rec.DP22, 3, 9) + ']');
        Expect('[12.3]', '[' + Format(Rec.DP22, 4, 9) + ']');
        Expect('[12.35]', '[' + Format(Rec.DP22, 5, 9) + ']');
        Expect('[ 12.35]', '[' + Format(Rec.DP22, 6, 9) + ']');
        Expect('[  12.35]', '[' + Format(Rec.DP22, 7, 9) + ']');
        Expect('[   12.35]', '[' + Format(Rec.DP22, 8, 9) + ']');
        Expect('[    12.35]', '[' + Format(Rec.DP22, 9, 9) + ']');
        Expect('[     12.35]', '[' + Format(Rec.DP22, 10, 9) + ']');
        Expect('[           12.35]', '[' + Format(Rec.DP22, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_DP22_Neg()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.DP22 := -12.3456;
        Expect('[-12.35]', '[' + Format(Rec.DP22, 0, 0) + ']');
        Expect('[-]', '[' + Format(Rec.DP22, 1, 0) + ']');
        Expect('[-1]', '[' + Format(Rec.DP22, 2, 0) + ']');
        Expect('[-12]', '[' + Format(Rec.DP22, 3, 0) + ']');
        Expect('[-12.]', '[' + Format(Rec.DP22, 4, 0) + ']');
        Expect('[-12.3]', '[' + Format(Rec.DP22, 5, 0) + ']');
        Expect('[-12.35]', '[' + Format(Rec.DP22, 6, 0) + ']');
        Expect('[ -12.35]', '[' + Format(Rec.DP22, 7, 0) + ']');
        Expect('[  -12.35]', '[' + Format(Rec.DP22, 8, 0) + ']');
        Expect('[   -12.35]', '[' + Format(Rec.DP22, 9, 0) + ']');
        Expect('[    -12.35]', '[' + Format(Rec.DP22, 10, 0) + ']');
        Expect('[          -12.35]', '[' + Format(Rec.DP22, 16, 0) + ']');
        Expect('[-12.35]', '[' + Format(Rec.DP22, 0, 9) + ']');
        Expect('[-]', '[' + Format(Rec.DP22, 1, 9) + ']');
        Expect('[-1]', '[' + Format(Rec.DP22, 2, 9) + ']');
        Expect('[-12]', '[' + Format(Rec.DP22, 3, 9) + ']');
        Expect('[-12.]', '[' + Format(Rec.DP22, 4, 9) + ']');
        Expect('[-12.3]', '[' + Format(Rec.DP22, 5, 9) + ']');
        Expect('[-12.35]', '[' + Format(Rec.DP22, 6, 9) + ']');
        Expect('[ -12.35]', '[' + Format(Rec.DP22, 7, 9) + ']');
        Expect('[  -12.35]', '[' + Format(Rec.DP22, 8, 9) + ']');
        Expect('[   -12.35]', '[' + Format(Rec.DP22, 9, 9) + ']');
        Expect('[    -12.35]', '[' + Format(Rec.DP22, 10, 9) + ']');
        Expect('[          -12.35]', '[' + Format(Rec.DP22, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_DP22_Zero()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.DP22 := 0;
        Expect('[0.00]', '[' + Format(Rec.DP22, 0, 0) + ']');
        Expect('[0]', '[' + Format(Rec.DP22, 1, 0) + ']');
        Expect('[0.]', '[' + Format(Rec.DP22, 2, 0) + ']');
        Expect('[0.0]', '[' + Format(Rec.DP22, 3, 0) + ']');
        Expect('[0.00]', '[' + Format(Rec.DP22, 4, 0) + ']');
        Expect('[ 0.00]', '[' + Format(Rec.DP22, 5, 0) + ']');
        Expect('[  0.00]', '[' + Format(Rec.DP22, 6, 0) + ']');
        Expect('[   0.00]', '[' + Format(Rec.DP22, 7, 0) + ']');
        Expect('[    0.00]', '[' + Format(Rec.DP22, 8, 0) + ']');
        Expect('[     0.00]', '[' + Format(Rec.DP22, 9, 0) + ']');
        Expect('[      0.00]', '[' + Format(Rec.DP22, 10, 0) + ']');
        Expect('[            0.00]', '[' + Format(Rec.DP22, 16, 0) + ']');
        Expect('[0.00]', '[' + Format(Rec.DP22, 0, 9) + ']');
        Expect('[0]', '[' + Format(Rec.DP22, 1, 9) + ']');
        Expect('[0.]', '[' + Format(Rec.DP22, 2, 9) + ']');
        Expect('[0.0]', '[' + Format(Rec.DP22, 3, 9) + ']');
        Expect('[0.00]', '[' + Format(Rec.DP22, 4, 9) + ']');
        Expect('[ 0.00]', '[' + Format(Rec.DP22, 5, 9) + ']');
        Expect('[  0.00]', '[' + Format(Rec.DP22, 6, 9) + ']');
        Expect('[   0.00]', '[' + Format(Rec.DP22, 7, 9) + ']');
        Expect('[    0.00]', '[' + Format(Rec.DP22, 8, 9) + ']');
        Expect('[     0.00]', '[' + Format(Rec.DP22, 9, 9) + ']');
        Expect('[      0.00]', '[' + Format(Rec.DP22, 10, 9) + ']');
        Expect('[            0.00]', '[' + Format(Rec.DP22, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_DP35_Pos()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.DP35 := 12.3456;
        Expect('[12.3456]', '[' + Format(Rec.DP35, 0, 0) + ']');
        Expect('[1]', '[' + Format(Rec.DP35, 1, 0) + ']');
        Expect('[12]', '[' + Format(Rec.DP35, 2, 0) + ']');
        Expect('[12.]', '[' + Format(Rec.DP35, 3, 0) + ']');
        Expect('[12.3]', '[' + Format(Rec.DP35, 4, 0) + ']');
        Expect('[12.34]', '[' + Format(Rec.DP35, 5, 0) + ']');
        Expect('[12.345]', '[' + Format(Rec.DP35, 6, 0) + ']');
        Expect('[12.3456]', '[' + Format(Rec.DP35, 7, 0) + ']');
        Expect('[ 12.3456]', '[' + Format(Rec.DP35, 8, 0) + ']');
        Expect('[  12.3456]', '[' + Format(Rec.DP35, 9, 0) + ']');
        Expect('[   12.3456]', '[' + Format(Rec.DP35, 10, 0) + ']');
        Expect('[         12.3456]', '[' + Format(Rec.DP35, 16, 0) + ']');
        Expect('[12.3456]', '[' + Format(Rec.DP35, 0, 9) + ']');
        Expect('[1]', '[' + Format(Rec.DP35, 1, 9) + ']');
        Expect('[12]', '[' + Format(Rec.DP35, 2, 9) + ']');
        Expect('[12.]', '[' + Format(Rec.DP35, 3, 9) + ']');
        Expect('[12.3]', '[' + Format(Rec.DP35, 4, 9) + ']');
        Expect('[12.34]', '[' + Format(Rec.DP35, 5, 9) + ']');
        Expect('[12.345]', '[' + Format(Rec.DP35, 6, 9) + ']');
        Expect('[12.3456]', '[' + Format(Rec.DP35, 7, 9) + ']');
        Expect('[ 12.3456]', '[' + Format(Rec.DP35, 8, 9) + ']');
        Expect('[  12.3456]', '[' + Format(Rec.DP35, 9, 9) + ']');
        Expect('[   12.3456]', '[' + Format(Rec.DP35, 10, 9) + ']');
        Expect('[         12.3456]', '[' + Format(Rec.DP35, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_DP35_Neg()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.DP35 := -12.3456;
        Expect('[-12.3456]', '[' + Format(Rec.DP35, 0, 0) + ']');
        Expect('[-]', '[' + Format(Rec.DP35, 1, 0) + ']');
        Expect('[-1]', '[' + Format(Rec.DP35, 2, 0) + ']');
        Expect('[-12]', '[' + Format(Rec.DP35, 3, 0) + ']');
        Expect('[-12.]', '[' + Format(Rec.DP35, 4, 0) + ']');
        Expect('[-12.3]', '[' + Format(Rec.DP35, 5, 0) + ']');
        Expect('[-12.34]', '[' + Format(Rec.DP35, 6, 0) + ']');
        Expect('[-12.345]', '[' + Format(Rec.DP35, 7, 0) + ']');
        Expect('[-12.3456]', '[' + Format(Rec.DP35, 8, 0) + ']');
        Expect('[ -12.3456]', '[' + Format(Rec.DP35, 9, 0) + ']');
        Expect('[  -12.3456]', '[' + Format(Rec.DP35, 10, 0) + ']');
        Expect('[        -12.3456]', '[' + Format(Rec.DP35, 16, 0) + ']');
        Expect('[-12.3456]', '[' + Format(Rec.DP35, 0, 9) + ']');
        Expect('[-]', '[' + Format(Rec.DP35, 1, 9) + ']');
        Expect('[-1]', '[' + Format(Rec.DP35, 2, 9) + ']');
        Expect('[-12]', '[' + Format(Rec.DP35, 3, 9) + ']');
        Expect('[-12.]', '[' + Format(Rec.DP35, 4, 9) + ']');
        Expect('[-12.3]', '[' + Format(Rec.DP35, 5, 9) + ']');
        Expect('[-12.34]', '[' + Format(Rec.DP35, 6, 9) + ']');
        Expect('[-12.345]', '[' + Format(Rec.DP35, 7, 9) + ']');
        Expect('[-12.3456]', '[' + Format(Rec.DP35, 8, 9) + ']');
        Expect('[ -12.3456]', '[' + Format(Rec.DP35, 9, 9) + ']');
        Expect('[  -12.3456]', '[' + Format(Rec.DP35, 10, 9) + ']');
        Expect('[        -12.3456]', '[' + Format(Rec.DP35, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_DP35_Zero()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.DP35 := 0;
        Expect('[0.000]', '[' + Format(Rec.DP35, 0, 0) + ']');
        Expect('[0]', '[' + Format(Rec.DP35, 1, 0) + ']');
        Expect('[0.]', '[' + Format(Rec.DP35, 2, 0) + ']');
        Expect('[0.0]', '[' + Format(Rec.DP35, 3, 0) + ']');
        Expect('[0.00]', '[' + Format(Rec.DP35, 4, 0) + ']');
        Expect('[0.000]', '[' + Format(Rec.DP35, 5, 0) + ']');
        Expect('[ 0.000]', '[' + Format(Rec.DP35, 6, 0) + ']');
        Expect('[  0.000]', '[' + Format(Rec.DP35, 7, 0) + ']');
        Expect('[   0.000]', '[' + Format(Rec.DP35, 8, 0) + ']');
        Expect('[    0.000]', '[' + Format(Rec.DP35, 9, 0) + ']');
        Expect('[     0.000]', '[' + Format(Rec.DP35, 10, 0) + ']');
        Expect('[           0.000]', '[' + Format(Rec.DP35, 16, 0) + ']');
        Expect('[0.000]', '[' + Format(Rec.DP35, 0, 9) + ']');
        Expect('[0]', '[' + Format(Rec.DP35, 1, 9) + ']');
        Expect('[0.]', '[' + Format(Rec.DP35, 2, 9) + ']');
        Expect('[0.0]', '[' + Format(Rec.DP35, 3, 9) + ']');
        Expect('[0.00]', '[' + Format(Rec.DP35, 4, 9) + ']');
        Expect('[0.000]', '[' + Format(Rec.DP35, 5, 9) + ']');
        Expect('[ 0.000]', '[' + Format(Rec.DP35, 6, 9) + ']');
        Expect('[  0.000]', '[' + Format(Rec.DP35, 7, 9) + ']');
        Expect('[   0.000]', '[' + Format(Rec.DP35, 8, 9) + ']');
        Expect('[    0.000]', '[' + Format(Rec.DP35, 9, 9) + ']');
        Expect('[     0.000]', '[' + Format(Rec.DP35, 10, 9) + ']');
        Expect('[           0.000]', '[' + Format(Rec.DP35, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_DP05_Pos()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.DP05 := 12.3456;
        Expect('[12.3456]', '[' + Format(Rec.DP05, 0, 0) + ']');
        Expect('[1]', '[' + Format(Rec.DP05, 1, 0) + ']');
        Expect('[12]', '[' + Format(Rec.DP05, 2, 0) + ']');
        Expect('[12.]', '[' + Format(Rec.DP05, 3, 0) + ']');
        Expect('[12.3]', '[' + Format(Rec.DP05, 4, 0) + ']');
        Expect('[12.34]', '[' + Format(Rec.DP05, 5, 0) + ']');
        Expect('[12.345]', '[' + Format(Rec.DP05, 6, 0) + ']');
        Expect('[12.3456]', '[' + Format(Rec.DP05, 7, 0) + ']');
        Expect('[ 12.3456]', '[' + Format(Rec.DP05, 8, 0) + ']');
        Expect('[  12.3456]', '[' + Format(Rec.DP05, 9, 0) + ']');
        Expect('[   12.3456]', '[' + Format(Rec.DP05, 10, 0) + ']');
        Expect('[         12.3456]', '[' + Format(Rec.DP05, 16, 0) + ']');
        Expect('[12.3456]', '[' + Format(Rec.DP05, 0, 9) + ']');
        Expect('[1]', '[' + Format(Rec.DP05, 1, 9) + ']');
        Expect('[12]', '[' + Format(Rec.DP05, 2, 9) + ']');
        Expect('[12.]', '[' + Format(Rec.DP05, 3, 9) + ']');
        Expect('[12.3]', '[' + Format(Rec.DP05, 4, 9) + ']');
        Expect('[12.34]', '[' + Format(Rec.DP05, 5, 9) + ']');
        Expect('[12.345]', '[' + Format(Rec.DP05, 6, 9) + ']');
        Expect('[12.3456]', '[' + Format(Rec.DP05, 7, 9) + ']');
        Expect('[ 12.3456]', '[' + Format(Rec.DP05, 8, 9) + ']');
        Expect('[  12.3456]', '[' + Format(Rec.DP05, 9, 9) + ']');
        Expect('[   12.3456]', '[' + Format(Rec.DP05, 10, 9) + ']');
        Expect('[         12.3456]', '[' + Format(Rec.DP05, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_DP05_Neg()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.DP05 := -12.3456;
        Expect('[-12.3456]', '[' + Format(Rec.DP05, 0, 0) + ']');
        Expect('[-]', '[' + Format(Rec.DP05, 1, 0) + ']');
        Expect('[-1]', '[' + Format(Rec.DP05, 2, 0) + ']');
        Expect('[-12]', '[' + Format(Rec.DP05, 3, 0) + ']');
        Expect('[-12.]', '[' + Format(Rec.DP05, 4, 0) + ']');
        Expect('[-12.3]', '[' + Format(Rec.DP05, 5, 0) + ']');
        Expect('[-12.34]', '[' + Format(Rec.DP05, 6, 0) + ']');
        Expect('[-12.345]', '[' + Format(Rec.DP05, 7, 0) + ']');
        Expect('[-12.3456]', '[' + Format(Rec.DP05, 8, 0) + ']');
        Expect('[ -12.3456]', '[' + Format(Rec.DP05, 9, 0) + ']');
        Expect('[  -12.3456]', '[' + Format(Rec.DP05, 10, 0) + ']');
        Expect('[        -12.3456]', '[' + Format(Rec.DP05, 16, 0) + ']');
        Expect('[-12.3456]', '[' + Format(Rec.DP05, 0, 9) + ']');
        Expect('[-]', '[' + Format(Rec.DP05, 1, 9) + ']');
        Expect('[-1]', '[' + Format(Rec.DP05, 2, 9) + ']');
        Expect('[-12]', '[' + Format(Rec.DP05, 3, 9) + ']');
        Expect('[-12.]', '[' + Format(Rec.DP05, 4, 9) + ']');
        Expect('[-12.3]', '[' + Format(Rec.DP05, 5, 9) + ']');
        Expect('[-12.34]', '[' + Format(Rec.DP05, 6, 9) + ']');
        Expect('[-12.345]', '[' + Format(Rec.DP05, 7, 9) + ']');
        Expect('[-12.3456]', '[' + Format(Rec.DP05, 8, 9) + ']');
        Expect('[ -12.3456]', '[' + Format(Rec.DP05, 9, 9) + ']');
        Expect('[  -12.3456]', '[' + Format(Rec.DP05, 10, 9) + ']');
        Expect('[        -12.3456]', '[' + Format(Rec.DP05, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_DP05_Zero()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.DP05 := 0;
        Expect('[0]', '[' + Format(Rec.DP05, 0, 0) + ']');
        Expect('[0]', '[' + Format(Rec.DP05, 1, 0) + ']');
        Expect('[ 0]', '[' + Format(Rec.DP05, 2, 0) + ']');
        Expect('[  0]', '[' + Format(Rec.DP05, 3, 0) + ']');
        Expect('[   0]', '[' + Format(Rec.DP05, 4, 0) + ']');
        Expect('[    0]', '[' + Format(Rec.DP05, 5, 0) + ']');
        Expect('[     0]', '[' + Format(Rec.DP05, 6, 0) + ']');
        Expect('[      0]', '[' + Format(Rec.DP05, 7, 0) + ']');
        Expect('[       0]', '[' + Format(Rec.DP05, 8, 0) + ']');
        Expect('[        0]', '[' + Format(Rec.DP05, 9, 0) + ']');
        Expect('[         0]', '[' + Format(Rec.DP05, 10, 0) + ']');
        Expect('[               0]', '[' + Format(Rec.DP05, 16, 0) + ']');
        Expect('[0]', '[' + Format(Rec.DP05, 0, 9) + ']');
        Expect('[0]', '[' + Format(Rec.DP05, 1, 9) + ']');
        Expect('[ 0]', '[' + Format(Rec.DP05, 2, 9) + ']');
        Expect('[  0]', '[' + Format(Rec.DP05, 3, 9) + ']');
        Expect('[   0]', '[' + Format(Rec.DP05, 4, 9) + ']');
        Expect('[    0]', '[' + Format(Rec.DP05, 5, 9) + ']');
        Expect('[     0]', '[' + Format(Rec.DP05, 6, 9) + ']');
        Expect('[      0]', '[' + Format(Rec.DP05, 7, 9) + ']');
        Expect('[       0]', '[' + Format(Rec.DP05, 8, 9) + ']');
        Expect('[        0]', '[' + Format(Rec.DP05, 9, 9) + ']');
        Expect('[         0]', '[' + Format(Rec.DP05, 10, 9) + ']');
        Expect('[               0]', '[' + Format(Rec.DP05, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_Amt1B_Pos()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.Amt1B := 12.3456;
        Expect('[12.35]', '[' + Format(Rec.Amt1B, 0, 0) + ']');
        Expect('[1]', '[' + Format(Rec.Amt1B, 1, 0) + ']');
        Expect('[12]', '[' + Format(Rec.Amt1B, 2, 0) + ']');
        Expect('[12.]', '[' + Format(Rec.Amt1B, 3, 0) + ']');
        Expect('[12.3]', '[' + Format(Rec.Amt1B, 4, 0) + ']');
        Expect('[12.35]', '[' + Format(Rec.Amt1B, 5, 0) + ']');
        Expect('[ 12.35]', '[' + Format(Rec.Amt1B, 6, 0) + ']');
        Expect('[  12.35]', '[' + Format(Rec.Amt1B, 7, 0) + ']');
        Expect('[   12.35]', '[' + Format(Rec.Amt1B, 8, 0) + ']');
        Expect('[    12.35]', '[' + Format(Rec.Amt1B, 9, 0) + ']');
        Expect('[     12.35]', '[' + Format(Rec.Amt1B, 10, 0) + ']');
        Expect('[           12.35]', '[' + Format(Rec.Amt1B, 16, 0) + ']');
        Expect('[12.35]', '[' + Format(Rec.Amt1B, 0, 9) + ']');
        Expect('[1]', '[' + Format(Rec.Amt1B, 1, 9) + ']');
        Expect('[12]', '[' + Format(Rec.Amt1B, 2, 9) + ']');
        Expect('[12.]', '[' + Format(Rec.Amt1B, 3, 9) + ']');
        Expect('[12.3]', '[' + Format(Rec.Amt1B, 4, 9) + ']');
        Expect('[12.35]', '[' + Format(Rec.Amt1B, 5, 9) + ']');
        Expect('[ 12.35]', '[' + Format(Rec.Amt1B, 6, 9) + ']');
        Expect('[  12.35]', '[' + Format(Rec.Amt1B, 7, 9) + ']');
        Expect('[   12.35]', '[' + Format(Rec.Amt1B, 8, 9) + ']');
        Expect('[    12.35]', '[' + Format(Rec.Amt1B, 9, 9) + ']');
        Expect('[     12.35]', '[' + Format(Rec.Amt1B, 10, 9) + ']');
        Expect('[           12.35]', '[' + Format(Rec.Amt1B, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_Amt1B_Neg()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.Amt1B := -12.3456;
        Expect('[-12.35]', '[' + Format(Rec.Amt1B, 0, 0) + ']');
        Expect('[-]', '[' + Format(Rec.Amt1B, 1, 0) + ']');
        Expect('[-1]', '[' + Format(Rec.Amt1B, 2, 0) + ']');
        Expect('[-12]', '[' + Format(Rec.Amt1B, 3, 0) + ']');
        Expect('[-12.]', '[' + Format(Rec.Amt1B, 4, 0) + ']');
        Expect('[-12.3]', '[' + Format(Rec.Amt1B, 5, 0) + ']');
        Expect('[-12.35]', '[' + Format(Rec.Amt1B, 6, 0) + ']');
        Expect('[ -12.35]', '[' + Format(Rec.Amt1B, 7, 0) + ']');
        Expect('[  -12.35]', '[' + Format(Rec.Amt1B, 8, 0) + ']');
        Expect('[   -12.35]', '[' + Format(Rec.Amt1B, 9, 0) + ']');
        Expect('[    -12.35]', '[' + Format(Rec.Amt1B, 10, 0) + ']');
        Expect('[          -12.35]', '[' + Format(Rec.Amt1B, 16, 0) + ']');
        Expect('[-12.35]', '[' + Format(Rec.Amt1B, 0, 9) + ']');
        Expect('[-]', '[' + Format(Rec.Amt1B, 1, 9) + ']');
        Expect('[-1]', '[' + Format(Rec.Amt1B, 2, 9) + ']');
        Expect('[-12]', '[' + Format(Rec.Amt1B, 3, 9) + ']');
        Expect('[-12.]', '[' + Format(Rec.Amt1B, 4, 9) + ']');
        Expect('[-12.3]', '[' + Format(Rec.Amt1B, 5, 9) + ']');
        Expect('[-12.35]', '[' + Format(Rec.Amt1B, 6, 9) + ']');
        Expect('[ -12.35]', '[' + Format(Rec.Amt1B, 7, 9) + ']');
        Expect('[  -12.35]', '[' + Format(Rec.Amt1B, 8, 9) + ']');
        Expect('[   -12.35]', '[' + Format(Rec.Amt1B, 9, 9) + ']');
        Expect('[    -12.35]', '[' + Format(Rec.Amt1B, 10, 9) + ']');
        Expect('[          -12.35]', '[' + Format(Rec.Amt1B, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_Amt1B_Zero()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.Amt1B := 0;
        Expect('[0.00]', '[' + Format(Rec.Amt1B, 0, 0) + ']');
        Expect('[0]', '[' + Format(Rec.Amt1B, 1, 0) + ']');
        Expect('[0.]', '[' + Format(Rec.Amt1B, 2, 0) + ']');
        Expect('[0.0]', '[' + Format(Rec.Amt1B, 3, 0) + ']');
        Expect('[0.00]', '[' + Format(Rec.Amt1B, 4, 0) + ']');
        Expect('[ 0.00]', '[' + Format(Rec.Amt1B, 5, 0) + ']');
        Expect('[  0.00]', '[' + Format(Rec.Amt1B, 6, 0) + ']');
        Expect('[   0.00]', '[' + Format(Rec.Amt1B, 7, 0) + ']');
        Expect('[    0.00]', '[' + Format(Rec.Amt1B, 8, 0) + ']');
        Expect('[     0.00]', '[' + Format(Rec.Amt1B, 9, 0) + ']');
        Expect('[      0.00]', '[' + Format(Rec.Amt1B, 10, 0) + ']');
        Expect('[            0.00]', '[' + Format(Rec.Amt1B, 16, 0) + ']');
        Expect('[0.00]', '[' + Format(Rec.Amt1B, 0, 9) + ']');
        Expect('[0]', '[' + Format(Rec.Amt1B, 1, 9) + ']');
        Expect('[0.]', '[' + Format(Rec.Amt1B, 2, 9) + ']');
        Expect('[0.0]', '[' + Format(Rec.Amt1B, 3, 9) + ']');
        Expect('[0.00]', '[' + Format(Rec.Amt1B, 4, 9) + ']');
        Expect('[ 0.00]', '[' + Format(Rec.Amt1B, 5, 9) + ']');
        Expect('[  0.00]', '[' + Format(Rec.Amt1B, 6, 9) + ']');
        Expect('[   0.00]', '[' + Format(Rec.Amt1B, 7, 9) + ']');
        Expect('[    0.00]', '[' + Format(Rec.Amt1B, 8, 9) + ']');
        Expect('[     0.00]', '[' + Format(Rec.Amt1B, 9, 9) + ']');
        Expect('[      0.00]', '[' + Format(Rec.Amt1B, 10, 9) + ']');
        Expect('[            0.00]', '[' + Format(Rec.Amt1B, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_Unit2_Pos()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.Unit2 := 12.3456;
        Expect('[12.3456]', '[' + Format(Rec.Unit2, 0, 0) + ']');
        Expect('[1]', '[' + Format(Rec.Unit2, 1, 0) + ']');
        Expect('[12]', '[' + Format(Rec.Unit2, 2, 0) + ']');
        Expect('[12.]', '[' + Format(Rec.Unit2, 3, 0) + ']');
        Expect('[12.3]', '[' + Format(Rec.Unit2, 4, 0) + ']');
        Expect('[12.34]', '[' + Format(Rec.Unit2, 5, 0) + ']');
        Expect('[12.345]', '[' + Format(Rec.Unit2, 6, 0) + ']');
        Expect('[12.3456]', '[' + Format(Rec.Unit2, 7, 0) + ']');
        Expect('[ 12.3456]', '[' + Format(Rec.Unit2, 8, 0) + ']');
        Expect('[  12.3456]', '[' + Format(Rec.Unit2, 9, 0) + ']');
        Expect('[   12.3456]', '[' + Format(Rec.Unit2, 10, 0) + ']');
        Expect('[         12.3456]', '[' + Format(Rec.Unit2, 16, 0) + ']');
        Expect('[12.3456]', '[' + Format(Rec.Unit2, 0, 9) + ']');
        Expect('[1]', '[' + Format(Rec.Unit2, 1, 9) + ']');
        Expect('[12]', '[' + Format(Rec.Unit2, 2, 9) + ']');
        Expect('[12.]', '[' + Format(Rec.Unit2, 3, 9) + ']');
        Expect('[12.3]', '[' + Format(Rec.Unit2, 4, 9) + ']');
        Expect('[12.34]', '[' + Format(Rec.Unit2, 5, 9) + ']');
        Expect('[12.345]', '[' + Format(Rec.Unit2, 6, 9) + ']');
        Expect('[12.3456]', '[' + Format(Rec.Unit2, 7, 9) + ']');
        Expect('[ 12.3456]', '[' + Format(Rec.Unit2, 8, 9) + ']');
        Expect('[  12.3456]', '[' + Format(Rec.Unit2, 9, 9) + ']');
        Expect('[   12.3456]', '[' + Format(Rec.Unit2, 10, 9) + ']');
        Expect('[         12.3456]', '[' + Format(Rec.Unit2, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_Unit2_Neg()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.Unit2 := -12.3456;
        Expect('[-12.3456]', '[' + Format(Rec.Unit2, 0, 0) + ']');
        Expect('[-]', '[' + Format(Rec.Unit2, 1, 0) + ']');
        Expect('[-1]', '[' + Format(Rec.Unit2, 2, 0) + ']');
        Expect('[-12]', '[' + Format(Rec.Unit2, 3, 0) + ']');
        Expect('[-12.]', '[' + Format(Rec.Unit2, 4, 0) + ']');
        Expect('[-12.3]', '[' + Format(Rec.Unit2, 5, 0) + ']');
        Expect('[-12.34]', '[' + Format(Rec.Unit2, 6, 0) + ']');
        Expect('[-12.345]', '[' + Format(Rec.Unit2, 7, 0) + ']');
        Expect('[-12.3456]', '[' + Format(Rec.Unit2, 8, 0) + ']');
        Expect('[ -12.3456]', '[' + Format(Rec.Unit2, 9, 0) + ']');
        Expect('[  -12.3456]', '[' + Format(Rec.Unit2, 10, 0) + ']');
        Expect('[        -12.3456]', '[' + Format(Rec.Unit2, 16, 0) + ']');
        Expect('[-12.3456]', '[' + Format(Rec.Unit2, 0, 9) + ']');
        Expect('[-]', '[' + Format(Rec.Unit2, 1, 9) + ']');
        Expect('[-1]', '[' + Format(Rec.Unit2, 2, 9) + ']');
        Expect('[-12]', '[' + Format(Rec.Unit2, 3, 9) + ']');
        Expect('[-12.]', '[' + Format(Rec.Unit2, 4, 9) + ']');
        Expect('[-12.3]', '[' + Format(Rec.Unit2, 5, 9) + ']');
        Expect('[-12.34]', '[' + Format(Rec.Unit2, 6, 9) + ']');
        Expect('[-12.345]', '[' + Format(Rec.Unit2, 7, 9) + ']');
        Expect('[-12.3456]', '[' + Format(Rec.Unit2, 8, 9) + ']');
        Expect('[ -12.3456]', '[' + Format(Rec.Unit2, 9, 9) + ']');
        Expect('[  -12.3456]', '[' + Format(Rec.Unit2, 10, 9) + ']');
        Expect('[        -12.3456]', '[' + Format(Rec.Unit2, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_Cust10_Pos()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.Cust10 := 12.3456;
        Expect('[12.3]', '[' + Format(Rec.Cust10, 0, 0) + ']');
        Expect('[1]', '[' + Format(Rec.Cust10, 1, 0) + ']');
        Expect('[12]', '[' + Format(Rec.Cust10, 2, 0) + ']');
        Expect('[12.]', '[' + Format(Rec.Cust10, 3, 0) + ']');
        Expect('[12.3]', '[' + Format(Rec.Cust10, 4, 0) + ']');
        Expect('[ 12.3]', '[' + Format(Rec.Cust10, 5, 0) + ']');
        Expect('[  12.3]', '[' + Format(Rec.Cust10, 6, 0) + ']');
        Expect('[   12.3]', '[' + Format(Rec.Cust10, 7, 0) + ']');
        Expect('[    12.3]', '[' + Format(Rec.Cust10, 8, 0) + ']');
        Expect('[     12.3]', '[' + Format(Rec.Cust10, 9, 0) + ']');
        Expect('[      12.3]', '[' + Format(Rec.Cust10, 10, 0) + ']');
        Expect('[            12.3]', '[' + Format(Rec.Cust10, 16, 0) + ']');
        Expect('[12.3]', '[' + Format(Rec.Cust10, 0, 9) + ']');
        Expect('[1]', '[' + Format(Rec.Cust10, 1, 9) + ']');
        Expect('[12]', '[' + Format(Rec.Cust10, 2, 9) + ']');
        Expect('[12.]', '[' + Format(Rec.Cust10, 3, 9) + ']');
        Expect('[12.3]', '[' + Format(Rec.Cust10, 4, 9) + ']');
        Expect('[ 12.3]', '[' + Format(Rec.Cust10, 5, 9) + ']');
        Expect('[  12.3]', '[' + Format(Rec.Cust10, 6, 9) + ']');
        Expect('[   12.3]', '[' + Format(Rec.Cust10, 7, 9) + ']');
        Expect('[    12.3]', '[' + Format(Rec.Cust10, 8, 9) + ']');
        Expect('[     12.3]', '[' + Format(Rec.Cust10, 9, 9) + ']');
        Expect('[      12.3]', '[' + Format(Rec.Cust10, 10, 9) + ']');
        Expect('[            12.3]', '[' + Format(Rec.Cust10, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_Cust10_Neg()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.Cust10 := -12.3456;
        Expect('[-12.3]', '[' + Format(Rec.Cust10, 0, 0) + ']');
        Expect('[-]', '[' + Format(Rec.Cust10, 1, 0) + ']');
        Expect('[-1]', '[' + Format(Rec.Cust10, 2, 0) + ']');
        Expect('[-12]', '[' + Format(Rec.Cust10, 3, 0) + ']');
        Expect('[-12.]', '[' + Format(Rec.Cust10, 4, 0) + ']');
        Expect('[-12.3]', '[' + Format(Rec.Cust10, 5, 0) + ']');
        Expect('[ -12.3]', '[' + Format(Rec.Cust10, 6, 0) + ']');
        Expect('[  -12.3]', '[' + Format(Rec.Cust10, 7, 0) + ']');
        Expect('[   -12.3]', '[' + Format(Rec.Cust10, 8, 0) + ']');
        Expect('[    -12.3]', '[' + Format(Rec.Cust10, 9, 0) + ']');
        Expect('[     -12.3]', '[' + Format(Rec.Cust10, 10, 0) + ']');
        Expect('[           -12.3]', '[' + Format(Rec.Cust10, 16, 0) + ']');
        Expect('[-12.3]', '[' + Format(Rec.Cust10, 0, 9) + ']');
        Expect('[-]', '[' + Format(Rec.Cust10, 1, 9) + ']');
        Expect('[-1]', '[' + Format(Rec.Cust10, 2, 9) + ']');
        Expect('[-12]', '[' + Format(Rec.Cust10, 3, 9) + ']');
        Expect('[-12.]', '[' + Format(Rec.Cust10, 4, 9) + ']');
        Expect('[-12.3]', '[' + Format(Rec.Cust10, 5, 9) + ']');
        Expect('[ -12.3]', '[' + Format(Rec.Cust10, 6, 9) + ']');
        Expect('[  -12.3]', '[' + Format(Rec.Cust10, 7, 9) + ']');
        Expect('[   -12.3]', '[' + Format(Rec.Cust10, 8, 9) + ']');
        Expect('[    -12.3]', '[' + Format(Rec.Cust10, 9, 9) + ']');
        Expect('[     -12.3]', '[' + Format(Rec.Cust10, 10, 9) + ']');
        Expect('[           -12.3]', '[' + Format(Rec.Cust10, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_Cust10_Zero()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.Cust10 := 0;
        Expect('[0.0]', '[' + Format(Rec.Cust10, 0, 0) + ']');
        Expect('[0]', '[' + Format(Rec.Cust10, 1, 0) + ']');
        Expect('[0.]', '[' + Format(Rec.Cust10, 2, 0) + ']');
        Expect('[0.0]', '[' + Format(Rec.Cust10, 3, 0) + ']');
        Expect('[ 0.0]', '[' + Format(Rec.Cust10, 4, 0) + ']');
        Expect('[  0.0]', '[' + Format(Rec.Cust10, 5, 0) + ']');
        Expect('[   0.0]', '[' + Format(Rec.Cust10, 6, 0) + ']');
        Expect('[    0.0]', '[' + Format(Rec.Cust10, 7, 0) + ']');
        Expect('[     0.0]', '[' + Format(Rec.Cust10, 8, 0) + ']');
        Expect('[      0.0]', '[' + Format(Rec.Cust10, 9, 0) + ']');
        Expect('[       0.0]', '[' + Format(Rec.Cust10, 10, 0) + ']');
        Expect('[             0.0]', '[' + Format(Rec.Cust10, 16, 0) + ']');
        Expect('[0.0]', '[' + Format(Rec.Cust10, 0, 9) + ']');
        Expect('[0]', '[' + Format(Rec.Cust10, 1, 9) + ']');
        Expect('[0.]', '[' + Format(Rec.Cust10, 2, 9) + ']');
        Expect('[0.0]', '[' + Format(Rec.Cust10, 3, 9) + ']');
        Expect('[ 0.0]', '[' + Format(Rec.Cust10, 4, 9) + ']');
        Expect('[  0.0]', '[' + Format(Rec.Cust10, 5, 9) + ']');
        Expect('[   0.0]', '[' + Format(Rec.Cust10, 6, 9) + ']');
        Expect('[    0.0]', '[' + Format(Rec.Cust10, 7, 9) + ']');
        Expect('[     0.0]', '[' + Format(Rec.Cust10, 8, 9) + ']');
        Expect('[      0.0]', '[' + Format(Rec.Cust10, 9, 9) + ']');
        Expect('[       0.0]', '[' + Format(Rec.Cust10, 10, 9) + ']');
        Expect('[             0.0]', '[' + Format(Rec.Cust10, 16, 9) + ']');
    end;
}

// A codeunit of its own: a test refused on main marks every later test of its codeunit ran-after-refused-step, which would
// show as a difference of these rows. Fld_Unit2_Zero fails on main and on head: issue 11236.
codeunit 73008 "NB10643 Format Zero And Amount"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure Fld_Unit2_Zero()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.Unit2 := 0;
        Expect('[0.00]', '[' + Format(Rec.Unit2, 0, 0) + ']');
        Expect('[0]', '[' + Format(Rec.Unit2, 1, 0) + ']');
        Expect('[0.]', '[' + Format(Rec.Unit2, 2, 0) + ']');
        Expect('[0.0]', '[' + Format(Rec.Unit2, 3, 0) + ']');
        Expect('[0.00]', '[' + Format(Rec.Unit2, 4, 0) + ']');
        Expect('[ 0.00]', '[' + Format(Rec.Unit2, 5, 0) + ']');
        Expect('[  0.00]', '[' + Format(Rec.Unit2, 6, 0) + ']');
        Expect('[   0.00]', '[' + Format(Rec.Unit2, 7, 0) + ']');
        Expect('[    0.00]', '[' + Format(Rec.Unit2, 8, 0) + ']');
        Expect('[     0.00]', '[' + Format(Rec.Unit2, 9, 0) + ']');
        Expect('[      0.00]', '[' + Format(Rec.Unit2, 10, 0) + ']');
        Expect('[            0.00]', '[' + Format(Rec.Unit2, 16, 0) + ']');
        Expect('[0.00]', '[' + Format(Rec.Unit2, 0, 9) + ']');
        Expect('[0]', '[' + Format(Rec.Unit2, 1, 9) + ']');
        Expect('[0.]', '[' + Format(Rec.Unit2, 2, 9) + ']');
        Expect('[0.0]', '[' + Format(Rec.Unit2, 3, 9) + ']');
        Expect('[0.00]', '[' + Format(Rec.Unit2, 4, 9) + ']');
        Expect('[ 0.00]', '[' + Format(Rec.Unit2, 5, 9) + ']');
        Expect('[  0.00]', '[' + Format(Rec.Unit2, 6, 9) + ']');
        Expect('[   0.00]', '[' + Format(Rec.Unit2, 7, 9) + ']');
        Expect('[    0.00]', '[' + Format(Rec.Unit2, 8, 9) + ']');
        Expect('[     0.00]', '[' + Format(Rec.Unit2, 9, 9) + ']');
        Expect('[      0.00]', '[' + Format(Rec.Unit2, 10, 9) + ']');
        Expect('[            0.00]', '[' + Format(Rec.Unit2, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_Amt1_Pos()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.Amt1 := 12.3456;
        Expect('[12.35]', '[' + Format(Rec.Amt1, 0, 0) + ']');
        Expect('[1]', '[' + Format(Rec.Amt1, 1, 0) + ']');
        Expect('[12]', '[' + Format(Rec.Amt1, 2, 0) + ']');
        Expect('[12.]', '[' + Format(Rec.Amt1, 3, 0) + ']');
        Expect('[12.3]', '[' + Format(Rec.Amt1, 4, 0) + ']');
        Expect('[12.35]', '[' + Format(Rec.Amt1, 5, 0) + ']');
        Expect('[ 12.35]', '[' + Format(Rec.Amt1, 6, 0) + ']');
        Expect('[  12.35]', '[' + Format(Rec.Amt1, 7, 0) + ']');
        Expect('[   12.35]', '[' + Format(Rec.Amt1, 8, 0) + ']');
        Expect('[    12.35]', '[' + Format(Rec.Amt1, 9, 0) + ']');
        Expect('[     12.35]', '[' + Format(Rec.Amt1, 10, 0) + ']');
        Expect('[           12.35]', '[' + Format(Rec.Amt1, 16, 0) + ']');
        Expect('[12.35]', '[' + Format(Rec.Amt1, 0, 9) + ']');
        Expect('[1]', '[' + Format(Rec.Amt1, 1, 9) + ']');
        Expect('[12]', '[' + Format(Rec.Amt1, 2, 9) + ']');
        Expect('[12.]', '[' + Format(Rec.Amt1, 3, 9) + ']');
        Expect('[12.3]', '[' + Format(Rec.Amt1, 4, 9) + ']');
        Expect('[12.35]', '[' + Format(Rec.Amt1, 5, 9) + ']');
        Expect('[ 12.35]', '[' + Format(Rec.Amt1, 6, 9) + ']');
        Expect('[  12.35]', '[' + Format(Rec.Amt1, 7, 9) + ']');
        Expect('[   12.35]', '[' + Format(Rec.Amt1, 8, 9) + ']');
        Expect('[    12.35]', '[' + Format(Rec.Amt1, 9, 9) + ']');
        Expect('[     12.35]', '[' + Format(Rec.Amt1, 10, 9) + ']');
        Expect('[           12.35]', '[' + Format(Rec.Amt1, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_Amt1_Neg()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.Amt1 := -12.3456;
        Expect('[-12.35]', '[' + Format(Rec.Amt1, 0, 0) + ']');
        Expect('[-]', '[' + Format(Rec.Amt1, 1, 0) + ']');
        Expect('[-1]', '[' + Format(Rec.Amt1, 2, 0) + ']');
        Expect('[-12]', '[' + Format(Rec.Amt1, 3, 0) + ']');
        Expect('[-12.]', '[' + Format(Rec.Amt1, 4, 0) + ']');
        Expect('[-12.3]', '[' + Format(Rec.Amt1, 5, 0) + ']');
        Expect('[-12.35]', '[' + Format(Rec.Amt1, 6, 0) + ']');
        Expect('[ -12.35]', '[' + Format(Rec.Amt1, 7, 0) + ']');
        Expect('[  -12.35]', '[' + Format(Rec.Amt1, 8, 0) + ']');
        Expect('[   -12.35]', '[' + Format(Rec.Amt1, 9, 0) + ']');
        Expect('[    -12.35]', '[' + Format(Rec.Amt1, 10, 0) + ']');
        Expect('[          -12.35]', '[' + Format(Rec.Amt1, 16, 0) + ']');
        Expect('[-12.35]', '[' + Format(Rec.Amt1, 0, 9) + ']');
        Expect('[-]', '[' + Format(Rec.Amt1, 1, 9) + ']');
        Expect('[-1]', '[' + Format(Rec.Amt1, 2, 9) + ']');
        Expect('[-12]', '[' + Format(Rec.Amt1, 3, 9) + ']');
        Expect('[-12.]', '[' + Format(Rec.Amt1, 4, 9) + ']');
        Expect('[-12.3]', '[' + Format(Rec.Amt1, 5, 9) + ']');
        Expect('[-12.35]', '[' + Format(Rec.Amt1, 6, 9) + ']');
        Expect('[ -12.35]', '[' + Format(Rec.Amt1, 7, 9) + ']');
        Expect('[  -12.35]', '[' + Format(Rec.Amt1, 8, 9) + ']');
        Expect('[   -12.35]', '[' + Format(Rec.Amt1, 9, 9) + ']');
        Expect('[    -12.35]', '[' + Format(Rec.Amt1, 10, 9) + ']');
        Expect('[          -12.35]', '[' + Format(Rec.Amt1, 16, 9) + ']');
    end;

    [Test]
    procedure Fld_Amt1_Zero()
    var
        Rec: Record "NB10643 Field Places";
    begin
        Rec.Amt1 := 0;
        Expect('[0.00]', '[' + Format(Rec.Amt1, 0, 0) + ']');
        Expect('[0]', '[' + Format(Rec.Amt1, 1, 0) + ']');
        Expect('[0.]', '[' + Format(Rec.Amt1, 2, 0) + ']');
        Expect('[0.0]', '[' + Format(Rec.Amt1, 3, 0) + ']');
        Expect('[0.00]', '[' + Format(Rec.Amt1, 4, 0) + ']');
        Expect('[ 0.00]', '[' + Format(Rec.Amt1, 5, 0) + ']');
        Expect('[  0.00]', '[' + Format(Rec.Amt1, 6, 0) + ']');
        Expect('[   0.00]', '[' + Format(Rec.Amt1, 7, 0) + ']');
        Expect('[    0.00]', '[' + Format(Rec.Amt1, 8, 0) + ']');
        Expect('[     0.00]', '[' + Format(Rec.Amt1, 9, 0) + ']');
        Expect('[      0.00]', '[' + Format(Rec.Amt1, 10, 0) + ']');
        Expect('[            0.00]', '[' + Format(Rec.Amt1, 16, 0) + ']');
        Expect('[0.00]', '[' + Format(Rec.Amt1, 0, 9) + ']');
        Expect('[0]', '[' + Format(Rec.Amt1, 1, 9) + ']');
        Expect('[0.]', '[' + Format(Rec.Amt1, 2, 9) + ']');
        Expect('[0.0]', '[' + Format(Rec.Amt1, 3, 9) + ']');
        Expect('[0.00]', '[' + Format(Rec.Amt1, 4, 9) + ']');
        Expect('[ 0.00]', '[' + Format(Rec.Amt1, 5, 9) + ']');
        Expect('[  0.00]', '[' + Format(Rec.Amt1, 6, 9) + ']');
        Expect('[   0.00]', '[' + Format(Rec.Amt1, 7, 9) + ']');
        Expect('[    0.00]', '[' + Format(Rec.Amt1, 8, 9) + ']');
        Expect('[     0.00]', '[' + Format(Rec.Amt1, 9, 9) + ']');
        Expect('[      0.00]', '[' + Format(Rec.Amt1, 10, 9) + ']');
        Expect('[            0.00]', '[' + Format(Rec.Amt1, 16, 9) + ']');
    end;
}
