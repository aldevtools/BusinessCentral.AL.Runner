// The company block of the Xml header, 29 series. Measured on a local BC: no row, and a row without a country (cells H_*).
table 79 "Company Information"
{
    fields
    {
        field(1; "Primary Key"; Code[10]) { }
        field(2; Name; Text[100]) { }
        field(36; "Country/Region Code"; Code[10]) { }
    }
}

table 50101 "M Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
}

report 50115 "N Rg0"
{
    UseRequestPage = false;
    DefaultRenderingLayout = Cus;

    dataset
    {
        dataitem(R; "M Blob")
        {
            column(Id; Id) { }
        }
    }
    rendering
    {
        layout(Cus)
        {
            Type = Custom;
            LayoutFile = './C.rlblayout';
            MimeType = 'application/x-r8';
        }
    }
}

codeunit 50103 "N Do"
{
    SingleInstance = true;

    var
        Pre: Integer;
        Global: Integer;
        PostError: Boolean;

    procedure Set(P: Integer; G: Integer; E: Boolean)
    begin
        Pre := P;
        Global := G;
        PostError := E;
    end;

    procedure GetPre(): Integer
    begin
        exit(Pre);
    end;

    procedure GetGlobal(): Integer
    begin
        exit(Global);
    end;

    procedure GetPostError(): Boolean
    begin
        exit(PostError);
    end;
}

// OnPreReport changes a language, OnPostReport raises an error, as "N Do" says. "N Rg2" has a Labels block too.
report 50116 "N Rg1"
{
    UseRequestPage = false;
    DefaultRenderingLayout = Cus;

    dataset
    {
        dataitem(R; "M Blob")
        {
            column(Id; Id) { }
        }
    }
    rendering
    {
        layout(Cus)
        {
            Type = Custom;
            LayoutFile = './C.rlblayout';
            MimeType = 'application/x-r8';
        }
    }

    trigger OnPreReport()
    begin
        if Do1.GetGlobal() <> 0 then
            GlobalLanguage(Do1.GetGlobal());
        if Do1.GetPre() <> 0 then
            CurrReport.Language := Do1.GetPre();
    end;

    trigger OnPostReport()
    begin
        if Do1.GetPostError() then
            Error('post');
    end;

    var
        Do1: Codeunit "N Do";
}

report 50117 "N Rg2"
{
    UseRequestPage = false;
    DefaultRenderingLayout = Cus;

    dataset
    {
        dataitem(R; "M Blob")
        {
            column(Id; Id) { }
        }
    }
    rendering
    {
        layout(Cus)
        {
            Type = Custom;
            LayoutFile = './C.rlblayout';
            MimeType = 'application/x-r8';
        }
    }
    labels
    {
        L1 = 'L1Lbl';
    }

    trigger OnPreReport()
    begin
        if Do1.GetPre() <> 0 then
            CurrReport.Language := Do1.GetPre();
    end;

    var
        Do1: Codeunit "N Do";
}

codeunit 50104 "N Ready"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentReady', '', false, false)]
    local procedure Ready(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    begin
        Success := false;
    end;
}

codeunit 50102 "N Company Run"
{
    // A SaveAs whose triggers do something: the row as in Go. Passes when the SaveAs answers, whatever it answers.
    procedure Triggers(Rep: Integer; Session: Integer; Pre: Integer; Global: Integer; Row: Integer; PostError: Boolean; Static: Boolean)
    var
        R1: Report "N Rg1";
        R2: Report "N Rg2";
        Blob: Record "M Blob";
        Do1: Codeunit "N Do";
        O: OutStream;
        Ok: Boolean;
    begin
        SetRow(Row);
        Do1.Set(Pre, Global, PostError);
        GlobalLanguage(Session);
        Blob.Data.CreateOutStream(O, TextEncoding::UTF8);
        case true of
            Static:
                Ok := Report.SaveAs(Rep, '', ReportFormat::Xml, O);
            Rep = Report::"N Rg2":
                Ok := R2.SaveAs('', ReportFormat::Xml, O);
            else
                Ok := R1.SaveAs('', ReportFormat::Xml, O);
        end;
        GlobalLanguage(1033);
        if Ok = PostError then
            Error('SaveAs answered %1: %2', Ok, GetLastErrorText());
    end;

    local procedure SetRow(Row: Integer)
    var
        Info: Record "Company Information";
    begin
        Info.DeleteAll();
        if Row > 0 then begin
            Info.Name := 'Probe Company';
            if Row = 2 then
                Info."Country/Region Code" := 'DE';
            Info.Insert();
        end;
        Commit();
    end;

    // Row: 0 none, 1 without a country, 2 with a country. Answers the CompanyName of the company block.
    procedure Go(V: Integer; Session: Integer; Row: Integer): Text
    var
        R: Report "N Rg0";
        Blob: Record "M Blob";
        O: OutStream;
        Xml: Text;
        Ok: Boolean;
    begin
        SetRow(Row);
        GlobalLanguage(Session);
        if V <> 0 then
            R.Language := V;
        Blob.Data.CreateOutStream(O, TextEncoding::UTF8);
        Ok := R.SaveAs('', ReportFormat::Xml, O);
        GlobalLanguage(1033);
        if not Ok then
            Error('not saved: %1', GetLastErrorText());
        Xml := Read(Blob);
        Xml := CopyStr(Xml, StrPos(Xml, '<CompanyMetadata>') + 17);
        exit(CopyStr(Xml, 1, StrPos(Xml, '<CompanyDisplayName>') - 1));
    end;

    local procedure Read(var Blob: Record "M Blob") R: Text
    var
        I: InStream;
        Line: Text;
    begin
        Blob.Data.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS() do begin
            I.ReadText(Line);
            R += DelChr(Line, '<>', ' ');
        end;
    end;

    procedure Want(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('want %1, got %2', Expected, Got);
    end;
}

codeunit 50150 "N Company Tests"
{
    Subtype = Test;

    var
        A: Codeunit "N Company Run";

    [Test] procedure H_sess1_no() begin A.Want(A.Go(0, 1031, 0), '<CompanyName></CompanyName>'); end;
    [Test] procedure H_sess1_row() begin A.Want(A.Go(0, 1031, 1), '<CompanyName>Probe Company</CompanyName>'); end;
    [Test] procedure H_sess3_row() begin A.Want(A.Go(0, 3079, 1), '<CompanyName>Probe Company</CompanyName>'); end;
    [Test] procedure H_var1_row() begin A.Want(A.Go(1031, 1033, 1), '<CompanyName>Probe Company</CompanyName>'); end;
    // Not measured: refused, as on main.
    [Test] procedure H_sess1_country() begin A.Go(0, 1031, 2); end;
    [Test] procedure H_var3_country() begin A.Go(3079, 1033, 2); end;
    // Triggers(report, session, OnPreReport language, GlobalLanguage in OnPreReport, row, error in OnPostReport, static).
    // A trigger of a start that main refused changes a language: refused, as on main.
    [Test] procedure P_sess1_pre1033() begin A.Triggers(50116, 1031, 1033, 0, 1, false, false); end;
    [Test] procedure P_sess1_pre1031() begin A.Triggers(50116, 1031, 1031, 0, 1, false, false); end;
    [Test] procedure P_sess1_pre3079() begin A.Triggers(50116, 1031, 3079, 0, 1, false, false); end;
    [Test] procedure P_sess3_pre1033() begin A.Triggers(50116, 3079, 1033, 0, 1, false, false); end;
    [Test] procedure P_sess3_pre1031() begin A.Triggers(50116, 3079, 1031, 0, 0, false, false); end;
    [Test] procedure P_sess2_pre1033() begin A.Triggers(50116, 2057, 1033, 0, 1, false, false); end;
    [Test] procedure P_sess2_pre2057() begin A.Triggers(50116, 2057, 2057, 0, 1, false, false); end;
    [Test] procedure P_sess1_pre1033_static() begin A.Triggers(50116, 1031, 1033, 0, 1, false, true); end;
    [Test] procedure P_sess1_pre1033_labels() begin A.Triggers(50117, 1031, 1033, 0, 1, false, false); end;
    [Test] procedure P_sess1_pre1033_post() begin A.Triggers(50116, 1031, 1033, 0, 1, true, false); end;
    [Test] procedure P_sess1_global1033() begin A.Triggers(50116, 1031, 0, 1033, 1, false, false); end;
    [Test] procedure P_sess3_global1033_pre1031() begin A.Triggers(50116, 3079, 1031, 1033, 1, false, false); end;
    // A row with a country is refused also when OnPostReport fails, and with a subscriber to OnDocumentReady.
    [Test] procedure E_sess1_country_post() begin A.Triggers(50116, 1031, 0, 0, 2, true, false); end;
    [Test] procedure E_sess1_country_post_static() begin A.Triggers(50116, 1031, 0, 0, 2, true, true); end;
    [Test] procedure E_sess1_country_post_ready()
    var
        Ready: Codeunit "N Ready";
    begin
        BindSubscription(Ready);
        A.Triggers(50116, 1031, 0, 0, 2, true, false);
    end;
    // The measured rows of the same error: the SaveAs answers false.
    [Test] procedure E_sess1_row_post() begin A.Triggers(50116, 1031, 0, 0, 1, true, false); end;
    // A row with a country after an assignment in session en-US keeps main's answer: OnPostReport's error, or the dataset.
    [Test] procedure E_pre1031_country_post() begin A.Triggers(50116, 1033, 1031, 0, 2, true, false); end;
    [Test] procedure E_pre1031_country_post_labels() begin A.Triggers(50117, 1033, 1031, 0, 2, false, false); end;
    // Without a language main's answer stays, though BC writes the row's name here too: the test shows what the runner answers.
    [Test] procedure H_none_row_as_main() begin A.Want(A.Go(0, 1033, 1), '<CompanyName>' + CompanyName() + '</CompanyName>'); end;
}
