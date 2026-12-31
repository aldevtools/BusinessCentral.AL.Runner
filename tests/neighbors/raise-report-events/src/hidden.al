// Subscribers that are always active and that no test names, beside a subscriber the test sees.
report 50444 "RE Fn Colon"
{
    Caption = 'One: Two';
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';

    dataset
    {
        dataitem(Row; "RE Row") { column(No; "No.") { } }
    }
}

report 50445 "RE Fn Long"
{
    Caption = 'Caption of two hundred and fifty-one characters Caption of two hundred and fifty-one characters Caption of two hundred and fifty-one characters Caption of two hundred and fifty-one characters Caption of two hundred and fifty-one characters Caption ofX';
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';

    dataset
    {
        dataitem(Row; "RE Row") { column(No; "No.") { } }
    }
}

codeunit 50452 "RE Hidden Subs"
{
    // Reads the caption of one report only.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetFilename', '', false, false)]
    local procedure FileName(ReportID: Integer; Caption: Text[250]; var Filename: Text; var Success: Boolean)
    begin
        if ReportID <> Report::"RE Fn Colon" then
            exit;
        Filename := Caption;
        Success := true;
    end;

    // The row a test inserts selects the payload; the test does not name this codeunit.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SetupPrinters', '', false, false)]
    local procedure AddPrinter(var Printers: Dictionary of [Text[250], JsonObject])
    var
        Row: Record "RE Row";
        Payload: JsonObject;
    begin
        if Row.Get(91) then
            Payload.ReadFrom('{"version":2,"papertrays":[{"papersourcekind":"AutomaticFeed","paperkind":"A4"}]}');
        if Row.Get(92) then
            Payload.ReadFrom('{"version":1,"description":"x","papertrays":[{"papersourcekind":"AutomaticFeed","paperkind":"A4"}]}');
        if Payload.Keys().Count() <> 0 then
            Printers.Add('HIDDEN PRINTER', Payload);
    end;
}

codeunit 50454 "RE Success Subs"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetFilename', '', false, false)]
    local procedure FileName(ReportID: Integer; var Success: Boolean)
    begin
        if Success then
            Error('Success of a subscriber the run left out');
    end;
}

codeunit 50455 "RE Id Subs"
{
    EventSubscriberInstance = Manual;

    var
        Got: Text;

    procedure Take(): Text
    begin
        exit(Got);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetFilename', '', false, false)]
    local procedure Platform(ReportID: Integer; FileExtension: Text[30])
    begin
        Got += 'P' + Format(ReportID) + FileExtension + ';';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnGetFilename', '', false, false)]
    local procedure Forward()
    begin
        Got += 'F;';
    end;
}

codeunit 50453 "RE Hidden Tests"
{
    Subtype = Test;

    local procedure Seed(No: Integer)
    var
        Row: Record "RE Row";
    begin
        Row.DeleteAll();
        Row."No." := No;
        Row.Insert();
    end;

    // corpus PR 3144, codeunit 59560, GetFilename_CaptionWithSlash_PerStart: every subscriber is called, the forward's first.
    // The hidden subscriber would read the file name of a colon, which no cell has: it alone is left out.
    [Test]
    procedure ColonCaption_SubscribersThatDoNotReadIt()
    var
        Ids: Codeunit "RE Id Subs";
    begin
        Seed(1);
        BindSubscription(Ids);
        Report.Run(Report::"RE Fn Colon");
        if Ids.Take() <> 'F;P50444.pdf;' then
            Error('got %1', Ids.Take());
    end;

    // The hidden subscriber sets Success, and it is left out.
    [Test]
    procedure RefusedColonCaption_Success()
    var
        Subs: Codeunit "RE Success Subs";
    begin
        Seed(1);
        BindSubscription(Subs);
        Report.Run(Report::"RE Fn Colon");
    end;

    [Test]
    procedure RefusedColonCaption_Reader()
    var
        Subs: Codeunit "RE Fn Subs";
    begin
        Seed(1);
        BindSubscription(Subs);
        Report.Run(Report::"RE Fn Colon");
    end;

    // As on main: the test sees no subscriber.
    [Test]
    procedure ColonCaption_NothingSeen()
    begin
        Seed(1);
        Report.Run(Report::"RE Fn Colon");
    end;

    // Caption_251And256_ErrorAfterSetupPrinters. The parameter of the hidden subscriber is a Text[250].
    [Test]
    procedure LongCaption_OnlyAHiddenSubscriberTakesIt()
    var
        Ids: Codeunit "RE Id Subs";
        LengthErr: Label 'The length of the string is 251, but it must be less than or equal to 250 characters.', Locked = true;
    begin
        Seed(1);
        BindSubscription(Ids);
        asserterror Report.Run(Report::"RE Fn Long");
        if not GetLastErrorText().StartsWith(LengthErr) then
            Error('got %1', GetLastErrorText());
        if Ids.Take() <> '' then
            Error('got %1', Ids.Take());
    end;

    // SetupPrinters_Rdlc_PayloadErrors
    [Test]
    procedure HiddenPrinterWithVersion2()
    var
        VersionErr: Label 'The payload version ''2'' is not valid for the printer ''<redacted>''. The version must be a positive number not greater than 1. Please change the version and try again.', Locked = true;
    begin
        Seed(91);
        asserterror Report.Run(Report::"RE Rdlc");
        if GetLastErrorText() <> VersionErr then
            Error('got %1', GetLastErrorText());
    end;

    // No cell has the payload, and the test does not see who gave it: as on main.
    [Test]
    procedure HiddenPrinterWithAnotherMember()
    begin
        Seed(92);
        Report.Run(Report::"RE Rdlc");
    end;
}
