codeunit 77220 "NB FD Other Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Cut_Std1()
    begin
        Check('[01/]', '[' + Format(20220102D, 3, 1) + ']');
    end;

    [Test]
    procedure Cut_Std2()
    begin
        Check('[010]', '[' + Format(20220102D, 3, 2) + ']');
    end;

    [Test]
    procedure Cut_Std3()
    begin
        Check('[22/]', '[' + Format(20220102D, 3, 3) + ']');
    end;

    [Test]
    procedure Cut_Std4()
    begin
        Check('[Jan]', '[' + Format(20220102D, 3, 4) + ']');
    end;

    [Test]
    procedure Cut_Std5()
    begin
        Check('[010]', '[' + Format(20220102D, 3, 5) + ']');
    end;

    [Test]
    procedure Cut_Std6()
    begin
        Check('[220]', '[' + Format(20220102D, 3, 6) + ']');
    end;

    [Test]
    procedure Cut_Std7()
    begin
        Check('[Jan]', '[' + Format(20220102D, 3, 7) + ']');
    end;

    [Test]
    procedure Other_Closing3()
    begin
        Check('[x]', '[' + Format(ClosingDate(20220102D), 30, 3) + ']');
    end;

    [Test]
    procedure Other_Closing4()
    begin
        Check('[x]', '[' + Format(ClosingDate(20220102D), 30, 4) + ']');
    end;

    [Test]
    procedure Other_Closing5()
    begin
        Check('[x]', '[' + Format(ClosingDate(20220102D), 30, 5) + ']');
    end;

    [Test]
    procedure Other_Closing6()
    begin
        Check('[x]', '[' + Format(ClosingDate(20220102D), 30, 6) + ']');
    end;

    [Test]
    procedure Other_Closing7()
    begin
        Check('[x]', '[' + Format(ClosingDate(20220102D), 30, 7) + ']');
    end;

    [Test]
    procedure Other_DateTime3()
    begin
        Check('[x]', '[' + Format(CreateDateTime(20220102D, 101500T), 30, 3) + ']');
    end;

    [Test]
    procedure Other_Time3()
    begin
        Check('[x]', '[' + Format(101500T, 30, 3) + ']');
    end;

    [Test]
    procedure Other_DateTime6()
    begin
        Check('[x]', '[' + Format(CreateDateTime(20220102D, 101500T), 30, 6) + ']');
    end;

    [Test]
    procedure Other_Time6()
    begin
        Check('[x]', '[' + Format(101500T, 30, 6) + ']');
    end;

    [Test]
    procedure Other_German_Std6()
    begin
        GlobalLanguage(1031);
        Check('[220102]', '[' + Format(20220102D, 6, 6) + ']');
    end;

    [Test]
    procedure Other_German_Blank6()
    begin
        GlobalLanguage(1031);
        Check('[      ]', '[' + Format(0D, 6, 6) + ']');
    end;

    [Test]
    procedure Template_StandardFormat6()
    begin
        Check('[220102]', '[' + Format(20220102D, 6, '<Standard Format,6>') + ']');
    end;

    [Test]
    procedure Template_StandardFormat0_IntegerExact()
    begin
        Check('[0]', '[' + Format(0, 1, '<Standard Format,0>') + ']');
    end;

    [Test]
    procedure Template_StandardFormat1_Longer()
    begin
        Check('[  01/02/22]', '[' + Format(20220102D, 10, '<Standard Format,1>') + ']');
    end;

    [Test]
    procedure Std8_Error()
    begin
        asserterror Check('x', Format(20220102D, 6, 8));
        Check('InvalidStandardFormat', GetLastErrorCode());
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;
}
