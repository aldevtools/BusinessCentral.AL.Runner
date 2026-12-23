codeunit 77221 "NB FD Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Served_Std1_Equal()
    begin
        Check('[01/02/22]', '[' + Format(20220102D, 8, 1) + ']');
    end;

    [Test]
    procedure Served_Std1_EqualNegative()
    begin
        Check('[01/02/22]', '[' + Format(20220102D, -8, 1) + ']');
    end;

    [Test]
    procedure Served_Std1_Longer()
    begin
        Check('[    01/02/22]', '[' + Format(20220102D, 12, 1) + ']');
    end;

    [Test]
    procedure Served_Std1_LongerNegative()
    begin
        Check('[01/02/22]', '[' + Format(20220102D, -12, 1) + ']');
    end;

    [Test]
    procedure Served_Std2_Equal()
    begin
        Check('[010222D]', '[' + Format(20220102D, 7, 2) + ']');
    end;

    [Test]
    procedure Served_Std2_EqualNegative()
    begin
        Check('[010222D]', '[' + Format(20220102D, -7, 2) + ']');
    end;

    [Test]
    procedure Served_Std2_Longer()
    begin
        Check('[    010222D]', '[' + Format(20220102D, 11, 2) + ']');
    end;

    [Test]
    procedure Served_Std2_LongerNegative()
    begin
        Check('[010222D]', '[' + Format(20220102D, -11, 2) + ']');
    end;

    [Test]
    procedure Served_Std3_Equal()
    begin
        Check('[22/01/02]', '[' + Format(20220102D, 8, 3) + ']');
    end;

    [Test]
    procedure Served_Std3_EqualNegative()
    begin
        Check('[22/01/02]', '[' + Format(20220102D, -8, 3) + ']');
    end;

    [Test]
    procedure Served_Std3_Longer()
    begin
        Check('[    22/01/02]', '[' + Format(20220102D, 12, 3) + ']');
    end;

    [Test]
    procedure Served_Std3_LongerNegative()
    begin
        Check('[22/01/02]', '[' + Format(20220102D, -12, 3) + ']');
    end;

    [Test]
    procedure Served_Std4_Equal()
    begin
        Check('[January 2, 2022]', '[' + Format(20220102D, 15, 4) + ']');
    end;

    [Test]
    procedure Served_Std4_EqualNegative()
    begin
        Check('[January 2, 2022]', '[' + Format(20220102D, -15, 4) + ']');
    end;

    [Test]
    procedure Served_Std4_Longer()
    begin
        Check('[    January 2, 2022]', '[' + Format(20220102D, 19, 4) + ']');
    end;

    [Test]
    procedure Served_Std4_LongerNegative()
    begin
        Check('[January 2, 2022]', '[' + Format(20220102D, -19, 4) + ']');
    end;

    [Test]
    procedure Served_Std5_Equal()
    begin
        Check('[010222]', '[' + Format(20220102D, 6, 5) + ']');
    end;

    [Test]
    procedure Served_Std5_EqualNegative()
    begin
        Check('[010222]', '[' + Format(20220102D, -6, 5) + ']');
    end;

    [Test]
    procedure Served_Std5_Longer()
    begin
        Check('[    010222]', '[' + Format(20220102D, 10, 5) + ']');
    end;

    [Test]
    procedure Served_Std5_LongerNegative()
    begin
        Check('[010222]', '[' + Format(20220102D, -10, 5) + ']');
    end;

    [Test]
    procedure Served_Std6_Equal()
    begin
        Check('[220102]', '[' + Format(20220102D, 6, 6) + ']');
    end;

    [Test]
    procedure Served_Std6_EqualNegative()
    begin
        Check('[220102]', '[' + Format(20220102D, -6, 6) + ']');
    end;

    [Test]
    procedure Served_Std6_Longer()
    begin
        Check('[    220102]', '[' + Format(20220102D, 10, 6) + ']');
    end;

    [Test]
    procedure Served_Std6_LongerNegative()
    begin
        Check('[220102]', '[' + Format(20220102D, -10, 6) + ']');
    end;

    [Test]
    procedure Served_Std7_Equal()
    begin
        Check('[Jan 2, 2022]', '[' + Format(20220102D, 11, 7) + ']');
    end;

    [Test]
    procedure Served_Std7_EqualNegative()
    begin
        Check('[Jan 2, 2022]', '[' + Format(20220102D, -11, 7) + ']');
    end;

    [Test]
    procedure Served_Std7_Longer()
    begin
        Check('[    Jan 2, 2022]', '[' + Format(20220102D, 15, 7) + ']');
    end;

    [Test]
    procedure Served_Std7_LongerNegative()
    begin
        Check('[Jan 2, 2022]', '[' + Format(20220102D, -15, 7) + ']');
    end;

    [Test]
    procedure Served_Closing1_Equal()
    begin
        Check('[C01/02/22]', '[' + Format(ClosingDate(20220102D), 9, 1) + ']');
    end;

    [Test]
    procedure Served_Closing1_LongerNegative()
    begin
        Check('[C01/02/22]', '[' + Format(ClosingDate(20220102D), -13, 1) + ']');
    end;

    [Test]
    procedure Served_Closing1_Longer()
    begin
        Check('[    C01/02/22]', '[' + Format(ClosingDate(20220102D), 13, 1) + ']');
    end;

    [Test]
    procedure Served_Closing2_Equal()
    begin
        Check('[010222CD]', '[' + Format(ClosingDate(20220102D), 8, 2) + ']');
    end;

    [Test]
    procedure Served_Closing2_LongerNegative()
    begin
        Check('[010222CD]', '[' + Format(ClosingDate(20220102D), -12, 2) + ']');
    end;

    [Test]
    procedure Served_Closing2_Longer()
    begin
        Check('[    010222CD]', '[' + Format(ClosingDate(20220102D), 12, 2) + ']');
    end;

    [Test]
    procedure Served_Blank3_Positive()
    begin
        Check('[   ]', '[' + Format(0D, 3, 3) + ']');
    end;

    [Test]
    procedure Served_Blank3_Negative()
    begin
        Check('[]', '[' + Format(0D, -3, 3) + ']');
    end;

    [Test]
    procedure Served_Blank4_Positive()
    begin
        Check('[   ]', '[' + Format(0D, 3, 4) + ']');
    end;

    [Test]
    procedure Served_Blank4_Negative()
    begin
        Check('[]', '[' + Format(0D, -3, 4) + ']');
    end;

    [Test]
    procedure Served_Blank5_Positive()
    begin
        Check('[   ]', '[' + Format(0D, 3, 5) + ']');
    end;

    [Test]
    procedure Served_Blank5_Negative()
    begin
        Check('[]', '[' + Format(0D, -3, 5) + ']');
    end;

    [Test]
    procedure Served_Blank6_Positive()
    begin
        Check('[   ]', '[' + Format(0D, 3, 6) + ']');
    end;

    [Test]
    procedure Served_Blank6_Negative()
    begin
        Check('[]', '[' + Format(0D, -3, 6) + ']');
    end;

    [Test]
    procedure Served_Blank7_Positive()
    begin
        Check('[   ]', '[' + Format(0D, 3, 7) + ']');
    end;

    [Test]
    procedure Served_Blank7_Negative()
    begin
        Check('[]', '[' + Format(0D, -3, 7) + ']');
    end;

    [Test]
    procedure Served_Blank8_Positive()
    begin
        Check('[   ]', '[' + Format(0D, 3, 8) + ']');
    end;

    [Test]
    procedure Served_Blank8_Negative()
    begin
        Check('[]', '[' + Format(0D, -3, 8) + ']');
    end;

    [Test]
    procedure Served_StrSubstNo()
    begin
        Check('[220102]', StrSubstNo('[%1]', Format(20220102D, 6, 6)));
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;
}
