codeunit 79920 "NB BR T 79920"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Base_Edit()
    var
        P: TestPage "NB BR Base";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79921 "NB BR T 79921"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Base_Edit_Raise()
    var
        P: TestPage "NB BR Base";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('last error %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Dialog:TargetInvocation' then
            Error('code %1', GetLastErrorCode());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79922 "NB BR T 79922"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure LitFalse_Edit()
    var
        P: TestPage "NB BR LitFalse";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79923 "NB BR T 79923"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure LitFalse_Edit_Raise()
    var
        P: TestPage "NB BR LitFalse";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('last error %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Dialog:TargetInvocation' then
            Error('code %1', GetLastErrorCode());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79924 "NB BR T 79924"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure LitTrue_Edit()
    var
        P: TestPage "NB BR LitTrue";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 2 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79925 "NB BR T 79925"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure LitTrue_Edit_Raise()
    var
        P: TestPage "NB BR LitTrue";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('last error %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Dialog:TargetInvocation' then
            Error('code %1', GetLastErrorCode());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79926 "NB BR T 79926"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure NoProp_Edit()
    var
        P: TestPage "NB BR NoProp";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 2 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79927 "NB BR T 79927"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure NoProp_Edit_Raise()
    var
        P: TestPage "NB BR NoProp";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('last error %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Dialog:TargetInvocation' then
            Error('code %1', GetLastErrorCode());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79928 "NB BR T 79928"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Proc_Edit()
    var
        P: TestPage "NB BR Proc";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79929 "NB BR T 79929"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Proc_Edit_Raise()
    var
        P: TestPage "NB BR Proc";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('last error %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Dialog:TargetInvocation' then
            Error('code %1', GetLastErrorCode());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79930 "NB BR T 79930"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure NoIns_Edit()
    var
        P: TestPage "NB BR NoIns";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79931 "NB BR T 79931"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure NoIns_Edit_Raise()
    var
        P: TestPage "NB BR NoIns";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('last error %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Dialog:TargetInvocation' then
            Error('code %1', GetLastErrorCode());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79932 "NB BR T 79932"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure PlusBase_Edit()
    var
        P: TestPage "NB BR PlusBase";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79933 "NB BR T 79933"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure PlusBase_Edit_Raise()
    var
        P: TestPage "NB BR PlusBase";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('last error %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Dialog:TargetInvocation' then
            Error('code %1', GetLastErrorCode());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79934 "NB BR T 79934"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure PlusFree_Edit()
    var
        P: TestPage "NB BR PlusFree";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 2 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79935 "NB BR T 79935"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure PlusFree_Edit_Raise()
    var
        P: TestPage "NB BR PlusFree";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('last error %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Dialog:TargetInvocation' then
            Error('code %1', GetLastErrorCode());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79936 "NB BR T 79936"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure ListBase_Edit()
    var
        P: TestPage "NB BR ListBase";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79937 "NB BR T 79937"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure ListBase_Edit_Raise()
    var
        P: TestPage "NB BR ListBase";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('last error %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Dialog:TargetInvocation' then
            Error('code %1', GetLastErrorCode());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79938 "NB BR T 79938"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure PageFalse_Edit()
    var
        P: TestPage "NB BR PageFalse";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 0 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79939 "NB BR T 79939"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure PageFalse_Edit_Raise()
    var
        P: TestPage "NB BR PageFalse";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> '' then
            Error('last error %1', GetLastErrorText());
        P.Close();
        if Log.NewRecords() <> 0 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79940 "NB BR T 79940"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure CurrFalse_Edit()
    var
        P: TestPage "NB BR CurrFalse";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 0 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79941 "NB BR T 79941"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure CurrFalse_Edit_Raise()
    var
        P: TestPage "NB BR CurrFalse";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> '' then
            Error('last error %1', GetLastErrorText());
        P.Close();
        if Log.NewRecords() <> 0 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79942 "NB BR T 79942"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Base_View()
    var
        P: TestPage "NB BR Base";
    begin
        Log.Start('none');
        P.OpenView();
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79943 "NB BR T 79943"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure NoProp_View()
    var
        P: TestPage "NB BR NoProp";
    begin
        Log.Start('none');
        P.OpenView();
        P.Close();
        if Log.NewRecords() <> 2 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79944 "NB BR T 79944"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Base_View_Raise()
    var
        P: TestPage "NB BR Base";
    begin
        Log.Start('error');
        P.OpenView();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('last error %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Dialog:TargetInvocation' then
            Error('code %1', GetLastErrorCode());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79945 "NB BR T 79945"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Base_Edit_Raise_Next()
    var
        P: TestPage "NB BR Base";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('last error %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Dialog:TargetInvocation' then
            Error('code %1', GetLastErrorCode());
        if P.Next() then
            Error('Next answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79946 "NB BR T 79946"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Base_Edit_Asserterror()
    var
        P: TestPage "NB BR Base";
    begin
        Log.Start('error');
        asserterror
        begin
            asserterror P.OpenEdit();
        end;
        if GetLastErrorText() <> 'An error was expected inside an ASSERTERROR statement.' then
            Error('caught %1', GetLastErrorText());
        P.Close();
    end;
}

codeunit 79947 "NB BR T 79947"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure NoProp_Edit_Asserterror()
    var
        P: TestPage "NB BR NoProp";
    begin
        Log.Start('error');
        asserterror
        begin
            asserterror P.OpenEdit();
        end;
        if GetLastErrorText() <> 'An error was expected inside an ASSERTERROR statement.' then
            Error('caught %1', GetLastErrorText());
        P.Close();
    end;
}

codeunit 79948 "NB BR T 79948"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Base_Edit_TestField()
    var
        P: TestPage "NB BR Base";
    begin
        Log.Start('testfield');
        asserterror P.OpenEdit();
        if GetLastErrorCode() <> 'FormAbort:TestField' then
            Error('code %1', GetLastErrorCode());
        if GetLastErrorText() <> 'Page NB BR Base has to close.' then
            Error('text %1', GetLastErrorText());
    end;
}

codeunit 79949 "NB BR T 79949"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure NoProp_Edit_TestField()
    var
        P: TestPage "NB BR NoProp";
    begin
        Log.Start('testfield');
        asserterror P.OpenEdit();
        if GetLastErrorCode() <> 'FormAbort:TestField' then
            Error('code %1', GetLastErrorCode());
        if GetLastErrorText() <> 'Page NB BR NoProp has to close.' then
            Error('text %1', GetLastErrorText());
    end;
}

codeunit 79950 "NB BR T 79950"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Agcr_Edit()
    var
        P: TestPage "NB BR Agcr";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
        if Log.CurrRecords() <> 1 then
            Error('agcr %1', Log.CurrRecords());
    end;
}

codeunit 79951 "NB BR T 79951"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Agcr_Edit_Raise()
    var
        P: TestPage "NB BR Agcr";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('last error %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Dialog:TargetInvocation' then
            Error('code %1', GetLastErrorCode());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
        if Log.CurrRecords() <> 0 then
            Error('agcr %1', Log.CurrRecords());
    end;
}

codeunit 79952 "NB BR T 79952"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Parts_Edit()
    var
        P: TestPage "NB BR Parts";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79953 "NB BR T 79953"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Parts_Edit_Raise()
    var
        P: TestPage "NB BR Parts";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('last error %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Dialog:TargetInvocation' then
            Error('code %1', GetLastErrorCode());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79954 "NB BR T 79954"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Update_Edit()
    var
        P: TestPage "NB BR Update";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79955 "NB BR T 79955"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Update_Edit_Raise()
    var
        P: TestPage "NB BR Update";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('last error %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Dialog:TargetInvocation' then
            Error('code %1', GetLastErrorCode());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79956 "NB BR T 79956"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Full_Edit()
    var
        P: TestPage "NB BR Full";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
        if Log.CurrRecords() <> 1 then
            Error('agcr %1', Log.CurrRecords());
    end;
}

codeunit 79957 "NB BR T 79957"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Full_Edit_Raise()
    var
        P: TestPage "NB BR Full";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('last error %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Dialog:TargetInvocation' then
            Error('code %1', GetLastErrorCode());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
        if Log.CurrRecords() <> 0 then
            Error('agcr %1', Log.CurrRecords());
    end;
}

codeunit 79958 "NB BR T 79958"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure FullFree_Edit()
    var
        P: TestPage "NB BR FullFree";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.Close();
        if Log.NewRecords() <> 2 then
            Error('runs %1', Log.NewRecords());
        if Log.CurrRecords() <> 2 then
            Error('agcr %1', Log.CurrRecords());
    end;
}

codeunit 79959 "NB BR T 79959"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure FullFree_Edit_Raise()
    var
        P: TestPage "NB BR FullFree";
    begin
        Log.Start('error');
        P.OpenEdit();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('last error %1', GetLastErrorText());
        if GetLastErrorCode() <> 'Dialog:TargetInvocation' then
            Error('code %1', GetLastErrorCode());
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
        if Log.CurrRecords() <> 0 then
            Error('agcr %1', Log.CurrRecords());
    end;
}


codeunit 79960 "NB BR T 79960"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Seq_E5()
    var
        P: TestPage "NB BR Base";
        Row: Record "NB BR Row";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.New();
        if P.Id.AsInteger() <> 0 then
            Error('id after New %1', P.Id.AsInteger());
        P.Id.SetValue(77);
        if P.Id.AsInteger() <> 77 then
            Error('id after SetValue %1', P.Id.AsInteger());
        if P.Next() then
            Error('Next answered Yes');
        if P.Id.AsInteger() <> 77 then
            Error('id after Next %1', P.Id.AsInteger());
        P.Close();
        if Row.Count() <> 1 then
            Error('rows %1', Row.Count());
        if Log.NewRecords() <> 2 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79961 "NB BR T 79961"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Seq_E0()
    var
        P: TestPage "NB BR NoProp";
        Row: Record "NB BR Row";
    begin
        Log.Start('none');
        P.OpenEdit();
        P.New();
        P.Id.SetValue(77);
        if P.Id.AsInteger() <> 77 then
            Error('id after SetValue %1', P.Id.AsInteger());
        if not P.Next() then
            Error('Next answered No');
        if P.Id.AsInteger() <> 0 then
            Error('id after Next %1', P.Id.AsInteger());
        P.Close();
        if Row.Count() <> 1 then
            Error('rows %1', Row.Count());
        if Log.NewRecords() <> 4 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79962 "NB BR T 79962"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Seq_E5_Raise()
    var
        P: TestPage "NB BR Base";
        Row: Record "NB BR Row";
    begin
        Log.Start('error');
        P.OpenEdit();
        asserterror P.New();
        if GetLastErrorText() <> 'New method failed because Insert is not allowed. Page = NB BR Base, Id = 79902.' then
            Error('New: %1', GetLastErrorText());
        asserterror P.Id.SetValue(77);
        if GetLastErrorText() <> 'The row does not exist on the TestPage.' then
            Error('SetValue: %1', GetLastErrorText());
        if P.Next() then
            Error('Next answered Yes');
        P.Close();
        if Row.Count() <> 0 then
            Error('rows %1', Row.Count());
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79963 "NB BR T 79963"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Seq_E0_Raise()
    var
        P: TestPage "NB BR NoProp";
        Row: Record "NB BR Row";
    begin
        Log.Start('error');
        P.OpenEdit();
        asserterror P.New();
        if GetLastErrorText() <> 'New method failed because Insert is not allowed. Page = NB BR NoProp, Id = 79905.' then
            Error('New: %1', GetLastErrorText());
        asserterror P.Id.SetValue(77);
        if GetLastErrorText() <> 'The row does not exist on the TestPage.' then
            Error('SetValue: %1', GetLastErrorText());
        if P.Next() then
            Error('Next answered Yes');
        P.Close();
        if Row.Count() <> 0 then
            Error('rows %1', Row.Count());
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79964 "NB BR T 79964"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Seq_List_E0_Raise()
    var
        P: TestPage "NB BR ListNoProp";
        Row: Record "NB BR Row";
    begin
        Log.Start('error');
        P.OpenEdit();
        asserterror P.New();
        if GetLastErrorText() <> 'New method failed because Insert is not allowed. Page = NB BR ListNoProp, Id = 79918.' then
            Error('New: %1', GetLastErrorText());
        asserterror P.Id.SetValue(77);
        if GetLastErrorText() <> 'The row does not exist on the TestPage.' then
            Error('SetValue: %1', GetLastErrorText());
        if P.Next() then
            Error('Next answered Yes');
        P.Close();
        if Row.Count() <> 0 then
            Error('rows %1', Row.Count());
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79965 "NB BR T 79965"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Seq_Card_E5_Raise()
    var
        P: TestPage "NB BR CardBase";
        Row: Record "NB BR Row";
    begin
        Log.Start('error');
        P.OpenEdit();
        asserterror P.New();
        if GetLastErrorText() <> 'New method failed because Insert is not allowed. Page = NB BR CardBase, Id = 79919.' then
            Error('New: %1', GetLastErrorText());
        asserterror P.Id.SetValue(77);
        if GetLastErrorText() <> 'The row does not exist on the TestPage.' then
            Error('SetValue: %1', GetLastErrorText());
        if P.Next() then
            Error('Next answered Yes');
        P.Close();
        if Row.Count() <> 0 then
            Error('rows %1', Row.Count());
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79966 "NB BR T 79966"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure Base_View_Seq()
    var
        P: TestPage "NB BR Base";
        Row: Record "NB BR Row";
    begin
        Log.Start('none');
        P.OpenView();
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79967 "NB BR T 79967"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure NoProp_View_Seq()
    var
        P: TestPage "NB BR NoProp";
        Row: Record "NB BR Row";
    begin
        Log.Start('none');
        P.OpenView();
        if P.First() then
            Error('First answered Yes');
        P.Close();
        if Log.NewRecords() <> 2 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79968 "NB BR T 79968"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure ListBase_OpenNew_Raise()
    var
        P: TestPage "NB BR ListNoProp";
        Row: Record "NB BR Row";
    begin
        Log.Start('error');
        asserterror P.OpenNew();
        if GetLastErrorText() <> 'Page New - NB BR ListNoProp has to close.' then
            Error('text %1', GetLastErrorText());
    end;
}

codeunit 79969 "NB BR T 79969"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure ListBase_OpenNew_TestField()
    var
        P: TestPage "NB BR ListNoProp";
        Row: Record "NB BR Row";
    begin
        Log.Start('testfield');
        asserterror P.OpenNew();
        if GetLastErrorText() <> 'Page New - NB BR ListNoProp has to close.' then
            Error('text %1', GetLastErrorText());
    end;
}

codeunit 79970 "NB BR T 79970"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    [Test]
    procedure ListBase_OpenNew()
    var
        P: TestPage "NB BR ListNoProp";
        Row: Record "NB BR Row";
    begin
        Log.Start('none');
        P.OpenNew();
        P.Close();
        if Log.NewRecords() <> 1 then
            Error('runs %1', Log.NewRecords());
    end;
}

codeunit 79971 "NB BR T 79971"
{
    Subtype = Test;

    var
        Log: Codeunit "NB BR Log";

    // A temporary source keeps main's raw error text at OpenNew (corpus:"Confirm No Handler Tests"/
    // Confirm_BoundHandler_PageTrigger_ReplyBeatsDefaultTrue); no difference to main, so no entry.
    [Test]
    procedure CardTemp_OpenNew_Raise_KeepsMain()
    var
        P: TestPage "NB BR CardTemp";
    begin
        Log.Start('error');
        asserterror P.OpenNew();
        if GetLastErrorText() <> 'NB BR new record raised' then
            Error('text %1', GetLastErrorText());
    end;
}
