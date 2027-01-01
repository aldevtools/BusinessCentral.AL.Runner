// Runs whose Caption, file name or record for GetFilename is not measured: the listener with parameters is not called.
report 50415 "PL Backslash Caption"
{
    Caption = 'A.b\c';
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "PN Row")
        {
            column(No; "No.") { }
        }
    }
}

report 50416 "PL Long Caption"
{
    Caption = 'A123456789B123456789C123456789D123456789E123456789F123456789G123456789H123456789I123456789J123456789K123456789L123456789M123456789N123456789O123456789P123456789Q123456789R123456789S123456789T123456789U123456789V123456789W123456789X123456789Y1234567890';
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "PN Row")
        {
            column(No; "No.") { }
        }
    }
}

report 50417 "PL Ml Caption"
{
    CaptionML = ENU = 'Ml caption', DEU = 'Ml Titel';
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "PN Row")
        {
            column(No; "No.") { }
        }
    }
}

report 50418 "PL Ml Own Language"
{
    CaptionML = ENU = 'Ml caption', DEU = 'Ml Titel';
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "PN Row")
        {
            column(No; "No.") { }
        }
    }

    trigger OnInitReport()
    begin
        CurrReport.Language := 1031;
    end;
}

report 50419 "PL Two Items"
{
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "PN Row")
        {
            column(No; "No.") { }
        }
        dataitem(Again; "PN Row")
        {
        }
    }
}

codeunit 50480 "PL Caption Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "PN Log";

    local procedure Seed(var Row: Record "PN Row")
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
        Log.Take();
    end;

    local procedure MustNotBeCalled()
    begin
        if StrPos(Log.Take(), '.pdf') <> 0 then
            Error('the subscriber was called');
    end;

    [Test]
    procedure BackslashAfterTheLastDot_NotCalled()
    var
        Row: Record "PN Row";
        FileName: Codeunit "PL File Name Args";
    begin
        Seed(Row);
        BindSubscription(FileName);
        Report.Run(Report::"PL Backslash Caption");
        MustNotBeCalled();
    end;

    [Test]
    procedure CaptionOver250Characters_NotCalled()
    var
        Row: Record "PN Row";
        FileName: Codeunit "PL File Name Args";
    begin
        Seed(Row);
        BindSubscription(FileName);
        Report.Run(Report::"PL Long Caption");
        MustNotBeCalled();
    end;

    [Test]
    procedure CaptionMlInAnotherLanguage_NotCalled()
    var
        Row: Record "PN Row";
        FileName: Codeunit "PL File Name Args";
        Was: Integer;
    begin
        Seed(Row);
        BindSubscription(FileName);
        Was := GlobalLanguage();
        GlobalLanguage(1036);
        Report.Run(Report::"PL Ml Caption");
        GlobalLanguage(Was);
        MustNotBeCalled();
    end;

    [Test]
    procedure CaptionMlUnderALanguageTheReportSet_NotCalled()
    var
        Row: Record "PN Row";
        FileName: Codeunit "PL File Name Args";
    begin
        Seed(Row);
        BindSubscription(FileName);
        Report.Run(Report::"PL Ml Own Language");
        MustNotBeCalled();
    end;

    [Test]
    procedure RunModalWithARecord_NotCalled()
    var
        Row: Record "PN Row";
        FileName: Codeunit "PL File Name Args";
    begin
        Seed(Row);
        BindSubscription(FileName);
        Report.RunModal(50403, false, false, Row);
        MustNotBeCalled();
    end;

    [Test]
    procedure RecordAfterChangeCompany_NotCalled()
    var
        Row: Record "PN Row";
        FileName: Codeunit "PL File Name Args";
    begin
        Seed(Row);
        Row.ChangeCompany(CompanyName());
        BindSubscription(FileName);
        Report.Run(50403, false, false, Row);
        MustNotBeCalled();
    end;

    [Test]
    procedure RecordOfAReportWithTwoDataItems_NotCalled()
    var
        Row: Record "PN Row";
        FileName: Codeunit "PL File Name Args";
    begin
        Seed(Row);
        BindSubscription(FileName);
        Report.Run(50419, false, false, Row);
        MustNotBeCalled();
    end;

    // The measured record run: the listener is called.
    [Test]
    procedure RunWithARecord_Called()
    var
        Row: Record "PN Row";
        FileName: Codeunit "PL File Name Args";
    begin
        Seed(Row);
        BindSubscription(FileName);
        Report.Run(50403, false, false, Row);
        if StrPos(Log.Take(), '.pdf') = 0 then
            Error('the subscriber was not called');
    end;
}
