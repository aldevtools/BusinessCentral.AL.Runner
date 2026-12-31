// Values a subscriber gets or gives in a served run: the file name of a caption with a slash, the record per start, the reads
// in OnDocumentReady and the payload of an added printer. The expected values are cells of the standalone probe for corpus
// PR 3144 (codeunit 50231: G1 to G5, S1 to S4, D_Rdlc1, D_Word1, P_Rdlc_A, P_Rdlc_B).
codeunit 50450 "RE Value Subs"
{
    EventSubscriberInstance = Manual;

    var
        Mode: Text;
        Got: Text;

    procedure Start(NewMode: Text)
    begin
        Mode := NewMode;
        Got := '';
    end;

    procedure Take(): Text
    begin
        exit(Got);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SetupPrinters', '', false, false)]
    local procedure Printers(var Printers: Dictionary of [Text[250], JsonObject])
    var
        First: JsonObject;
        Second: JsonObject;
    begin
        if not Mode.StartsWith('{') then
            exit;
        First.ReadFrom(Mode.Split('&').Get(1));
        Printers.Add('PROBE PRINTER', First);
        if Mode.Contains('&') then begin
            Second.ReadFrom(Mode.Split('&').Get(2));
            Printers.Add('SECOND PRINTER', Second);
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetFilename', '', false, false)]
    local procedure FileName()
    begin
        Got += 'FN;';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentReady', '', false, false)]
    local procedure Ready(DocumentStream: InStream)
    var
        Blob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
    begin
        case Mode of
            'read':
                Five(DocumentStream);
            'text':
                Got += Txt(DocumentStream) + Format(DocumentStream.EOS(), 0, 9);
            'copy':
                begin
                    Blob.CreateOutStream(O);
                    CopyStream(O, DocumentStream);
                    Blob.CreateInStream(I);
                    Five(I);
                    Blob.CreateInStream(I);
                    Got += Txt(I);
                end;
            'length':
                Got += Format(DocumentStream.Length());
        end;
    end;

    local procedure Five(S: InStream)
    var
        B: Byte;
        K: Integer;
    begin
        Got += Format(S.EOS(), 0, 9) + ' ';
        for K := 1 to 5 do begin
            S.Read(B);
            Got += Format(B, 0, 9);
        end;
        Got += ' ' + Format(S.EOS(), 0, 9) + ';';
    end;

    local procedure Txt(S: InStream) T: Text
    begin
        S.ReadText(T, 5);
    end;
}

codeunit 50451 "RE Value Tests"
{
    Subtype = Test;

    var
        Subs: Codeunit "RE Value Subs";
        Names: Codeunit "RE Fn Subs";

    local procedure Seed(Mode: Text)
    var
        Row: Record "RE Row";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to 3 do begin
            Row."No." := I;
            Row.Insert();
        end;
        if UnbindSubscription(Subs) then;
        if UnbindSubscription(Names) then;
        Clear(Names);
        Subs.Start(Mode);
        BindSubscription(Subs);
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    local procedure Fails(Payload: Text; Want: Text)
    begin
        Seed(Payload);
        asserterror Report.Run(Report::"RE Rdlc");
        Check(GetLastErrorText(), Want);
        Check(Subs.Take(), '');
    end;

    local procedure Tray(): Text
    begin
        exit('{"papersourcekind":"AutomaticFeed","paperkind":"A4"}');
    end;

    local procedure Malformed(): Text
    begin
        exit('The provided payload for printer ''<redacted>'' is not formatted correctly. Please update the payload and try again.');
    end;

    [Test]
    procedure PayloadWithoutAVersion()
    begin
        Fails('{"papertrays":[' + Tray() + ']}', Malformed());
    end;

    [Test]
    procedure PayloadWithoutPaperTrays()
    begin
        Fails('{"version":1}', Malformed());
    end;

    [Test]
    procedure PayloadEmptyInTheSecondEntry()
    begin
        Fails('{"version":1,"papertrays":[' + Tray() + ']}&{}', Malformed());
    end;

    [Test]
    procedure PayloadVersion0()
    begin
        Fails('{"version":0,"papertrays":[' + Tray() + ']}', 'The payload version ''0'' is not valid for the printer ''<redacted>''. The version must be a positive number not greater than 1. Please change the version and try again.');
    end;

    [Test]
    procedure PayloadVersion2()
    begin
        Fails('{"version":2,"papertrays":[' + Tray() + ']}', 'The payload version ''2'' is not valid for the printer ''<redacted>''. The version must be a positive number not greater than 1. Please change the version and try again.');
    end;

    [Test]
    procedure PayloadWithNoTrayInTheArray()
    begin
        Fails('{"version":1,"papertrays":[]}', 'The printer ''<redacted>'' is missing a setup for paper trays in the payload. Please provide the required information and try again.');
    end;

    [Test]
    procedure PayloadWithThreeTrays()
    begin
        Seed('{"version":1,"papertrays":[' + Tray() + ',{"papersourcekind":"Upper","paperkind":"Letter"},{"papersourcekind":"Lower","paperkind":"A5"}]}');
        Report.Run(Report::"RE Rdlc");
        Check(Subs.Take(), 'FN;');
    end;

    [Test]
    procedure PayloadTwoGoodEntries()
    begin
        Seed('{"version":1,"papertrays":[' + Tray() + ']}&{"version":1,"papertrays":[' + Tray() + ']}');
        Report.Run(Report::"RE Rdlc");
        Check(Subs.Take(), 'FN;');
    end;

    // No cell has a member of another name.
    [Test]
    procedure RefusedPayloadWithAnotherMember()
    begin
        Seed('{"version":1,"description":"x","papertrays":[' + Tray() + ']}');
        Report.Run(Report::"RE Rdlc");
    end;

    [Test]
    procedure ReadyReadsRdlc()
    begin
        Seed('read');
        Report.Run(Report::"RE Rdlc");
        Check(Subs.Take(), 'FN;false 3780687045 false;');
    end;

    [Test]
    procedure ReadyReadsWord()
    begin
        Seed('read');
        Report.Run(Report::"RE Word");
        Check(Subs.Take(), 'FN;false 3780687045 false;');
    end;

    [Test]
    procedure ReadyReadText()
    begin
        Seed('text');
        Report.Run(Report::"RE Rdlc");
        Check(Subs.Take(), 'FN;%PDF-false');
    end;

    [Test]
    procedure ReadyCopy()
    begin
        Seed('copy');
        Report.Run(Report::"RE Rdlc");
        Check(Subs.Take(), 'FN;false 3780687045 false;%PDF-');
    end;

    // The length is the size of BC's rendering.
    [Test]
    procedure RefusedReadyLength()
    begin
        Seed('length');
        Report.Run(Report::"RE Rdlc");
    end;

    [Test]
    procedure SlashCaption()
    begin
        Seed('');
        BindSubscription(Names);
        Report.Run(Report::"RE Fn Slash");
        Check(Names.Take(), 'One / Two|One _ Two.pdf|.pdf|0;One / Two|One _ Two.pdf|.pdf|0;');
        Check(Subs.Take(), 'FN;');
    end;

    [Test]
    procedure RunModalWithRecord()
    var
        Row: Record "RE Row";
    begin
        Seed('');
        BindSubscription(Names);
        Row.Get(2);
        Report.RunModal(Report::"RE Fn Caption", false, false, Row);
        Twice('Own Caption|Own Caption.pdf|.pdf|50400||3|2|No;');
    end;

    [Test]
    procedure RunWithTemporaryRecord()
    var
        Row: Record "RE Row" temporary;
    begin
        Seed('');
        BindSubscription(Names);
        Row."No." := 7;
        Row.Insert();
        Row."No." := 8;
        Row.Insert();
        Report.Run(Report::"RE Fn Caption", false, false, Row);
        Twice('Own Caption|Own Caption.pdf|.pdf|50400||2|8|Yes;');
    end;

    [Test]
    procedure ExecuteWithParametersAndRecordRef()
    var
        Ref: RecordRef;
    begin
        Seed('');
        BindSubscription(Names);
        Ref.Open(Database::"RE Row");
        Ref.Field(1).SetRange(2);
        Report.Execute(Report::"RE Fn Caption", '<?xml version="1.0" standalone="yes"?><ReportParameters name="RE Fn Caption" id="50440"></ReportParameters>', Ref);
        Twice('Own Caption|Own Caption.pdf|.pdf|50400|No.: 2|1|0|No;');
    end;

    // No cell has a temporary record of RunModal; the subscriber without parameters is not left out silently.
    [Test]
    procedure RefusedRunModalWithTemporaryRecord()
    var
        Row: Record "RE Row" temporary;
    begin
        Seed('');
        BindSubscription(Names);
        Row."No." := 7;
        Row.Insert();
        Report.RunModal(Report::"RE Fn Caption", false, false, Row);
    end;

    local procedure Twice(Want: Text)
    begin
        Check(Names.Take(), Want + Want);
    end;
}
