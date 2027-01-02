codeunit 50001 "NF Filler Tests"
{
    Subtype = Test;

    var
        Wrong: TextBuilder;

    // Every expected text is what BC 28.5 shows (probe cells, listed in the pull request).
    local procedure Check(Value: Variant; FormatString: Text; Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Format(Value, 0, FormatString);
        if Actual <> Expected then
            Wrong.AppendLine(FormatString + ' [' + Actual + '], expected [' + Expected + ']');
    end;

    local procedure Done()
    var
        Found: Text;
    begin
        Found := ConvertStr(Wrong.ToText(), '#', '~');
        Clear(Wrong);
        if Found <> '' then
            Error(Found);
    end;

    [Test]
    procedure Decimal_Positive()
    var
        D: Decimal;
    begin
        D := 123.01;
        Check(D, '<Sign,1><Filler Character,0><Integer,5><Filler Character,0><Decimals>', '000123.01');
        Check(D, '<Sign,2><Filler Character,0><Integer,5><Decimals>', '00  123.01');
        Check(D, '<Sign,1><Filler Character,*><Integer,6>', '*   123');
        Check(D, '<Integer,6><Sign,1><Filler Character,0>', '   1230');
        Check(D, '<Sign><Integer,6><Filler Character,0>', '000123');
        Check(D, '<Sign><Filler Character,*><Integer,6>', '   123');
        Check(D, '<Sign,3><Filler Character,*>|<Integer,6>|', '***|   123|');
        Check(D, '<Filler Character,*><Sign,3>|<Integer,6>|', '   |   123|');
        Check(D, '<Integer,6>|<Decimals,5><Filler Character,*>|', '   123|.01**|');
        Check(D, '<Integer,6><Filler Character,#>|<Decimals,5><Filler Character,*>|', '###123|.01**|');
        Check(D, '<Integer,6><Decimals,5><Filler Character,*>|', '   123.01**|');
        Check(D, '<Integer,6>|<Decimals><Filler Character,*>|', '   123|.01|');
        Check(D, '<Integer,6>ab<Filler Character,*>|', '   123ab|');
        Check(D, 'ab<Filler Character,*><Integer,6>|', 'ab   123|');
        Done();
    end;

    [Test]
    procedure Decimal_Positive_Rows()
    var
        D: Decimal;
    begin
        D := 123.01;
        Check(D, '<Integer,6>|<Filler Character,*>|', '   123||');
        Check(D, '<Integer,6><Filler Character,0><Filler Character,*>|', '***123|');
        Check(D, '<Sign,3><Filler Character,#><Filler Character,*>|<Integer,6>|', '***|   123|');
        Check(D, '<Integer,2><Filler Character,*>|<Sign,3>|', '**|   |');
        Check(D, '<Integer><Filler Character,*>|', '123|');
        Check(D, '<Sign><Filler Character,*>|', '|');
        Check(D, '<Integer Thousand,8><Filler Character,*>|', '*****123|');
        Check(D, '<Precision,2:2><Filler Character,*><Integer,6><Decimals>|', '   123.01|');
        Check(D, '<Integer,6><Precision,2:2><Filler Character,*><Decimals>|', '***123.01|');
        Check(D, '<Sign,3><Filler Character, >|<Integer,6><Filler Character, >|', '   |   123|');
        Check(D, '<Standard Format,0><Filler Character,*>|', '123.01|');
        Check(D, '<Integer,6><Filler Character,0><Decimals,4><Filler Character,0>|', '000123.010|');
        Check(D, '<Sign,1><Integer,6><Filler Character,0>|', ' 000123|');
        Done();
    end;

    [Test]
    procedure Decimal_Negative()
    var
        D: Decimal;
    begin
        D := -123.4;
        Check(D, '<Sign,1><Filler Character,0><Integer,5><Filler Character,0><Decimals>', '-00123.4');
        Check(D, '<Sign,2><Filler Character,0><Integer,5><Decimals>', '0-  123.4');
        Check(D, '<Integer,6><Sign,1><Filler Character,0>', '   123-');
        Check(D, '<Sign><Filler Character,*><Integer,6>', '-   123');
        Check(D, '<Sign,3><Filler Character,*>|<Integer,6>|', '**-|   123|');
        Check(D, '<Filler Character,*><Sign,3>|<Integer,6>|', '  -|   123|');
        Check(D, '<Integer,6><Decimals,5><Filler Character,*>|', '   123.4***|');
        Check(D, '<Integer,2><Filler Character,*>|<Sign,3>|', '**|  -|');
        Check(D, '<Sign><Filler Character,*>|', '-|');
        Done();
    end;

    [Test]
    procedure Decimal_WholeAndTooLong()
    var
        D: Decimal;
    begin
        D := 1234567;
        Check(D, '<Sign,1><Filler Character,0><Integer,5><Filler Character,0><Decimals>', '0*****');
        Check(D, '<Integer,6><Filler Character,#>|<Decimals,5><Filler Character,*>|', '******|.****|');
        Check(D, '<Integer Thousand,8><Filler Character,*>|', '********|');
        Check(D, '<Integer,6><Filler Character,0><Decimals,4><Filler Character,0>|', '******.000|');
        Done();
    end;

    local procedure WholeNumber(Value: Variant; Digits: Text)
    begin
        Check(Value, '<Sign,1><Filler Character,*><Integer,6>', '*   ' + Digits);
        Check(Value, '<Integer,6><Sign,1><Filler Character,0>', '   ' + Digits + '0');
        Check(Value, '<Sign,3><Filler Character,*>|<Integer,6>|', '***|   ' + Digits + '|');
        Check(Value, '<Integer,6>ab<Filler Character,*>|', '   ' + Digits + 'ab|');
        Check(Value, '<Integer,6>|<Filler Character,*>|', '   ' + Digits + '||');
        Check(Value, '<Integer,6><Filler Character,0><Filler Character,*>|', '***' + Digits + '|');
        Check(Value, '<Integer Thousand,8><Filler Character,*>|', '*****' + Digits + '|');
        Check(Value, '<Sign,1><Integer,6><Filler Character,0>|', ' 000' + Digits + '|');
        Done();
    end;

    [Test]
    procedure Integer_Value()
    var
        I: Integer;
    begin
        I := 123;
        WholeNumber(I, '123');
    end;

    [Test]
    procedure BigInteger_Value()
    var
        B: BigInteger;
    begin
        B := 123;
        WholeNumber(B, '123');
    end;

    [Test]
    procedure Integer_Zero()
    var
        I: Integer;
    begin
        Check(I, '<Sign,1><Filler Character,*><Integer,6>', '*     0');
        Check(I, '<Integer,6><Filler Character,0><Filler Character,*>|', '*****0|');
        Check(I, '<Integer,2><Filler Character,*>|<Sign,3>|', '*0|   |');
        Check(I, '<Integer Thousand,8><Filler Character,*>|', '*******0|');
        Done();
    end;

    [Test]
    procedure Integer_DecimalsCode_IsInvalid()
    var
        I: Integer;
    begin
        I := 123;
        asserterror Check(I, '<Integer,6>|<Decimals,5><Filler Character,*>|', '');
        if GetLastErrorText().IndexOf('An invalid field or attribute has been specified for the ''Format'' property.') <> 1 then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure Date_Elements()
    var
        D: Date;
    begin
        D := DMY2Date(5, 3, 2016);
        Check(D, '<Day><Filler Character,*>|', '5|');
        Check(D, '<Day,4><Filler Character,*>|', '***5|');
        Check(D, '<Day,4><Filler Character,*>|<Month,4>|', '***5|0003|');
        Check(D, '|<Day,4>-<Filler Character,*>|', '|0005-|');
        Check(D, '<Month Text,8><Filler Character,*>|', 'March***|');
        Check(D, '<Year4,6><Filler Character,*>|', '**2016|');
        Done();
    end;

    [Test]
    procedure Time_Elements()
    var
        T: Time;
    begin
        T := 090507T;
        Check(T, '<Hours24><Filler Character,*>|', '9|');
        Check(T, '<Hours24,4><Filler Character,*>|', '***9|');
        Check(T, '<Hours24,2>:<Minutes,4><Filler Character,*>|', ' 9:***5|');
        Done();
    end;

    [Test]
    procedure CommaString_Integer_IsInvalid()
    var
        I: Integer;
    begin
        I := -123;
        asserterror Check(I, '<Integer,6><Comma,,><Filler Character,*><Decimals,4>|', '');
        if GetLastErrorText().IndexOf('An invalid field or attribute has been specified for the ''Format'' property.') <> 1 then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure CommaString_Decimal()
    var
        D: Decimal;
    begin
        D := 123.01;
        Check(D, '<Integer,6><Comma,,><Filler Character,*><Decimals,4>|', '***123.010|');
        Done();
    end;

    [Test]
    procedure Moment_MoreElements()
    var
        D: Date;
        T: Time;
    begin
        D := 20160305D;
        T := 090507T;
        Check(D, '<Year,4><Filler Character,*>', '**16');
        Check(D, '<Month Text,3><Filler Character,*>|', 'Mar|');
        Check(D, '<Month Text,7><Filler Character,#>|', 'March##|');
        Check(D, '<Quarter,3><Filler Character,#>|', '##1|');
        Check(D, '<Day,3><Filler Character,#><Day,4><Filler Character,#>', '##5###5');
        Check(143547T, '<Thousands,4><Filler Character,#>', '###0');
        Check(T,'<Seconds,4><Filler Character, >|', '   7|');
        Done();
    end;
}
