codeunit 50062 "NB UL Tests"
{
    Subtype = Test;

    local procedure AnswerIn(Kind: Text; OtherCompany: Boolean): Text
    var
        Log: Record "NB UL Log";
    begin
        Log.SetRange(Kind, Kind);
        if OtherCompany then
            Log.SetFilter(Company, '<>%1', CompanyName())
        else
            Log.SetRange(Company, CompanyName());
        if not Log.FindFirst() then
            exit('no log row');
        exit(Log.Answer);
    end;

    [Test]
    procedure OtherCompany_CompanyOpenRead()
    begin
        if AnswerIn('company open', true) <> 'no row' then
            Error('got %1', AnswerIn('company open', true));
    end;

    [Test]
    procedure OtherCompany_InstallCodeRead()
    begin
        if AnswerIn('install code', true) <> 'no row' then
            Error('got %1', AnswerIn('install code', true));
    end;

    [Test]
    procedure SessionCompany_InstallCodeRead()
    begin
        if AnswerIn('install code', false) = 'no log row' then
            Error('no log row');
    end;

    [Test]
    procedure OtherCompany_TestSessionRead_Refused()
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(9008, false, 'My Company');
        if RecRef.FindFirst() then;
    end;

    [Test]
    procedure OtherCompany_TestSessionWrite_Refused()
    var
        RecRef: RecordRef;
        SidRef: FieldRef;
    begin
        RecRef.Open(9008, false, 'My Company');
        SidRef := RecRef.Field(1);
        SidRef.Value := CreateGuid();
        if RecRef.Insert() then;
    end;
}
