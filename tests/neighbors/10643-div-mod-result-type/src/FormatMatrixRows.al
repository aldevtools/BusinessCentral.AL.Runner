// Format of a Decimal field in a length over DecimalPlaces and AutoFormat settings: cells of FormatDecimalFieldMatrix.al (corpus pull
// request 2557, BC 28.5). The AutoFormatType 1 test expects the BC 28 and later values.
table 73009 "NB10643 Field Matrix"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; U2; Decimal) { AutoFormatType = 2; }
        field(3; U2DP; Decimal) { AutoFormatType = 2; DecimalPlaces = 3 : 4; }
        field(4; Open2; Decimal) { DecimalPlaces = 2:; }
        field(5; DP25; Decimal) { DecimalPlaces = 2 : 5; }
        field(6; Amt1DP; Decimal) { AutoFormatType = 1; DecimalPlaces = 3 : 4; }
        field(7; C10DP; Decimal) { AutoFormatType = 10; DecimalPlaces = 3 : 4; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
        field(8; C11; Decimal) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
        field(9; B10DP; Decimal) { AutoFormatType = 10; DecimalPlaces = 3 : 4; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 73010 "NB10643 Format Field Matrix"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    // First in the codeunit: no refused test of main precedes it.
    [Test]
    procedure Unit_NoExpr_PinnedPlaces()
    var
        Rec: Record "NB10643 Field Matrix";
    begin
        Rec.U2 := 0.125;
        Expect('[0.125]', '[' + Format(Rec.U2, 0, 0) + ']');
        Expect('[0.125]', '[' + Format(Rec.U2, 0, 9) + ']');
    end;

    [Test]
    procedure Amt1_Format9_Whole()
    var
        Rec: Record "NB10643 Field Matrix";
    begin
        Rec.Amt1DP := 5;
        Expect('[5.00]', '[' + Format(Rec.Amt1DP, 0, 9) + ']');
        Expect('[5.0]', '[' + Format(Rec.Amt1DP, 3, 9) + ']');
        Expect('[  5.00]', '[' + Format(Rec.Amt1DP, 6, 9) + ']');
    end;

    [Test]
    procedure Unit_NoExpr_PadsToTwo()
    var
        Rec: Record "NB10643 Field Matrix";
    begin
        Rec.U2 := 5;
        Expect('[5.00]', '[' + Format(Rec.U2, 0, 0) + ']');
        Expect('[5.0]', '[' + Format(Rec.U2, 3, 0) + ']');
        Expect('[  5.00]', '[' + Format(Rec.U2, 6, 9) + ']');
    end;

    [Test]
    procedure Unit_NoExpr_UnpinnedPlaces()
    var
        Rec: Record "NB10643 Field Matrix";
    begin
        Rec.U2 := 1.12345;
        Expect('[1.12345]', '[' + Format(Rec.U2, 0, 0) + ']');
    end;

    [Test]
    procedure Unit_NoExpr_WithDP()
    var
        Rec: Record "NB10643 Field Matrix";
    begin
        Rec.U2DP := 0.5;
        Expect('[0.50]', '[' + Format(Rec.U2DP, 0, 0) + ']');
        Expect('[0.5]', '[' + Format(Rec.U2DP, 3, 9) + ']');
        Expect('[ 0.50]', '[' + Format(Rec.U2DP, 5, 0) + ']');
    end;

    [Test]
    procedure Open_Maximum()
    var
        Rec: Record "NB10643 Field Matrix";
    begin
        Rec.Open2 := 5;
        Expect('[5.00]', '[' + Format(Rec.Open2, 0, 0) + ']');
        Expect('[  5.00]', '[' + Format(Rec.Open2, 6, 0) + ']');
        Expect('[5.00]', '[' + Format(Rec.Open2, -3, 9) + ']');
    end;

    [Test]
    procedure Open_KeepsDigits()
    var
        Rec: Record "NB10643 Field Matrix";
    begin
        Rec.Open2 := 12.3456;
        Expect('[12.3456]', '[' + Format(Rec.Open2, 0, 0) + ']');
        Expect('[12.34]', '[' + Format(Rec.Open2, 5, 9) + ']');
    end;

    [Test]
    procedure Negative_Length()
    var
        Rec: Record "NB10643 Field Matrix";
    begin
        Rec.DP25 := -12.3456;
        Expect('[-12.3456]', '[' + Format(Rec.DP25, -9, 0) + ']');
        Expect('[-12.3456]', '[' + Format(Rec.DP25, -2, 9) + ']');
        Expect('[-12.3456]', '[' + Format(Rec.DP25, -20, 0) + ']');
    end;

    [Test]
    procedure Comma_Text()
    var
        Rec: Record "NB10643 Field Matrix";
    begin
        Rec.DP25 := 1234567.891;
        Expect('[1,234,567.891]', '[' + Format(Rec.DP25, -3, 0) + ']');
        Expect('[1,234,]', '[' + Format(Rec.DP25, 6, 0) + ']');
        Expect('[  1,234,567.891]', '[' + Format(Rec.DP25, 15, 0) + ']');
        Expect('[1234567.891]', '[' + Format(Rec.DP25, -3, 9) + ']');
    end;

    [Test]
    procedure FormatString_Length()
    var
        Rec: Record "NB10643 Field Matrix";
    begin
        Rec.DP25 := -12.3456;
        Expect('[-12.35]', '[' + Format(Rec.DP25, 0, '<Precision,2:2><Standard Format,0>') + ']');
        Expect('[-12.3]', '[' + Format(Rec.DP25, 5, '<Precision,2:2><Standard Format,0>') + ']');
        Expect('[  -12.35]', '[' + Format(Rec.DP25, 8, '<Precision,2:2><Standard Format,0>') + ']');
        Expect('[-12.35]', '[' + Format(Rec.DP25, -9, '<Precision,2:2><Standard Format,0>') + ']');
    end;

    [Test]
    procedure Custom10_DP_Ignored()
    var
        Rec: Record "NB10643 Field Matrix";
    begin
        Rec.C10DP := 12.3456;
        Expect('[12.3]', '[' + Format(Rec.C10DP, 0, 0) + ']');
        Expect('[ 12.3]', '[' + Format(Rec.C10DP, 5, 0) + ']');
        Expect('[12.3]', '[' + Format(Rec.C10DP, -7, 9) + ']');
    end;

    [Test]
    procedure Blank10_DP_Ignored()
    var
        Rec: Record "NB10643 Field Matrix";
    begin
        Rec.B10DP := 0.5;
        Expect('[0.5]', '[' + Format(Rec.B10DP, 0, 0) + ']');
        Expect('[  0.5]', '[' + Format(Rec.B10DP, 5, 9) + ']');
    end;

    [Test]
    procedure Custom11_Length()
    var
        Rec: Record "NB10643 Field Matrix";
    begin
        Rec.C11 := 12.3456;
        Expect('[12.3]', '[' + Format(Rec.C11, 0, 0) + ']');
        Expect('[12.]', '[' + Format(Rec.C11, 3, 0) + ']');
        Expect('[ 12.3]', '[' + Format(Rec.C11, 5, 9) + ']');
        Expect('[12.3]', '[' + Format(Rec.C11, -7, 0) + ']');
    end;
}
