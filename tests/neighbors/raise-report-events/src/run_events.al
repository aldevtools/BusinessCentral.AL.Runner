// The whole event list of a run, with the log read only through a helper codeunit: "RE Run Tests" names no subscriber and
// not ReportManagement.
codeunit 50430 "RE Run Log"
{
    SingleInstance = true;

    var
        Txt: Text;
        Change: Text;

    procedure Start(NewChange: Text)
    begin
        Txt := '';
        Change := NewChange;
    end;

    procedure Add(S: Text)
    begin
        Txt += S + ';';
    end;

    procedure Is(What: Text): Boolean
    begin
        exit(Change = What);
    end;

    procedure Take(): Text
    begin
        exit(Txt);
    end;
}

codeunit 50431 "RE Run Subs"
{
    EventSubscriberInstance = Manual;

    var
        L: Codeunit "RE Run Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SubstituteReport', '', false, false)]
    local procedure S1(ReportId: Integer)
    begin
        L.Add('SUB');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SelectReportLayoutCode', '', false, false)]
    local procedure S2()
    begin
        L.Add('SLC');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'HasCustomLayout', '', false, false)]
    local procedure S3()
    begin
        L.Add('HCL');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SelectedBuiltinLayoutType', '', false, false)]
    local procedure S4()
    begin
        L.Add('SBL');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPrinterName', '', false, false)]
    local procedure S5(ReportID: Integer; var PrinterName: Text[250])
    begin
        L.Add('GPN');
        if L.Is('name') or L.Is('nameread') or L.Is('namecopy') then
            PrinterName := 'PROBE PRINTER';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPaperTrayForReport', '', false, false)]
    local procedure S6()
    begin
        L.Add('GPT');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SetupPrinters', '', false, false)]
    local procedure S7(var Printers: Dictionary of [Text[250], JsonObject])
    var
        Payload: JsonObject;
    begin
        L.Add('SP');
        if L.Is('emptypayload') then
            Printers.Add('PROBE PRINTER', Payload);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetFilename', '', false, false)]
    local procedure S8()
    begin
        L.Add('FN');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentReady', '', false, false)]
    local procedure S9()
    begin
        L.Add('RDY');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnIntermediateDocumentReady', '', false, false)]
    local procedure S10(DocumentStream: InStream)
    var
        B: Byte;
    begin
        L.Add('INT');
        if L.Is('intbyte') then
            DocumentStream.Read(B);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentDownload', '', false, false)]
    local procedure S11(DocumentStream: InStream; var Success: Boolean)
    begin
        L.Add('DL');
        Look(DocumentStream);
        if L.Is('success') then
            Success := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentPrintReady', '', false, false)]
    local procedure S12(DocumentStream: InStream)
    begin
        L.Add('PRDY');
        Look(DocumentStream);
    end;

    // The first four bytes of the document, read as it is or from a copy; 'fifth' and 'text' read what no cell reads.
    local procedure Look(DocumentStream: InStream)
    var
        Copy: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        T: Text;
    begin
        if L.Is('read') or L.Is('nameread') then
            Bytes(DocumentStream, 4);
        if L.Is('fifth') then
            Bytes(DocumentStream, 5);
        if L.Is('text') then
            DocumentStream.ReadText(T, 5);
        if L.Is('copy') or L.Is('namecopy') or L.Is('copyfifth') then begin
            Copy.CreateOutStream(O);
            CopyStream(O, DocumentStream);
            Copy.CreateInStream(I);
            if L.Is('copyfifth') then
                Bytes(I, 5)
            else
                Bytes(I, 4);
        end;
    end;

    local procedure Bytes(S: InStream; Count: Integer)
    var
        B: Byte;
        N: Integer;
    begin
        L.Add(Format(S.EOS()));
        for N := 1 to Count do begin
            S.Read(B);
            L.Add(Format(B));
        end;
        if Count = 4 then
            L.Add(Format(S.EOS()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'ApplicationReportMergeStrategy', '', false, false)]
    local procedure S13()
    begin
        L.Add('MS');
    end;
}

report 50430 "RE Run Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';

    dataset
    {
        dataitem(Row; "RE Row")
        {
            column(No; "No.") { }
            trigger OnAfterGetRecord()
            begin
                L.Add('row');
            end;
        }
    }
    trigger OnPreReport()
    begin
        L.Add('pre');
        if L.Is('quit') then
            CurrReport.Quit();
        if L.Is('error') then
            Error('E pre');
        if L.Is('bind') then
            BindSubscription(Late);
    end;

    trigger OnPostReport()
    begin
        L.Add('post');
    end;

    var
        L: Codeunit "RE Run Log";
        Late: Codeunit "RE Run Subs";
}

report 50431 "RE Run Word"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = 'src/w.docx';

    dataset
    {
        dataitem(Row; "RE Row")
        {
            column(No; "No.") { }
            trigger OnAfterGetRecord()
            begin
                L.Add('row');
            end;
        }
    }
    trigger OnPreReport()
    begin
        L.Add('pre');
    end;

    trigger OnPostReport()
    begin
        L.Add('post');
    end;

    var
        L: Codeunit "RE Run Log";
}

codeunit 50432 "RE Run Driver"
{
    var
        L: Codeunit "RE Run Log";

    procedure Go(Kind: Text; Change: Text; Rows: Integer) Got: Text
    var
        Row: Record "RE Row";
        P: Record "Printer Selection";
        Subs: Codeunit "RE Run Subs";
        I: Integer;
    begin
        Row.DeleteAll();
        for I := 1 to Rows do begin
            Row."No." := I;
            Row.Insert();
        end;
        L.Start(Change);
        if Change <> 'bind' then
            BindSubscription(Subs);
        if Start(Kind) then
            Got := L.Take()
        else if Change = 'emptypayload' then
            Got := L.Take() + ' error'
        else
            Got := L.Take() + ' ' + GetLastErrorText();
        // The run committed a row of `PrinterRow`; the next test starts without one.
        P.SetRange("Report ID", Report::"RE Run Rdlc");
        P.DeleteAll();
    end;

    [TryFunction]
    local procedure Start(Kind: Text)
    var
        Rdlc: Report "RE Run Rdlc";
        Word: Report "RE Run Word";
        Row: Record "RE Row";
    begin
        case Kind of
            'rdlcvarmodal':
                Rdlc.RunModal();
            'rdlcvarmodalview':
                begin
                    Row.SetRange("No.", 2);
                    Rdlc.SetTableView(Row);
                    Rdlc.RunModal();
                end;
            'wordvarmodal':
                Word.RunModal();
            'rdlc':
                Report.Run(Report::"RE Run Rdlc");
            'rdlcvar':
                Rdlc.Run();
            'rdlcmodal':
                Report.RunModal(Report::"RE Run Rdlc");
            'rdlcexecute':
                Report.Execute(Report::"RE Run Rdlc", '');
            'word':
                Report.Run(Report::"RE Run Word");
            'wordexecute':
                Report.Execute(Report::"RE Run Word", '');
        end;
    end;

    procedure PrinterRow(Name: Text[250])
    var
        P: Record "Printer Selection";
    begin
        P.Init();
        P."User ID" := '';
        P."Report ID" := Report::"RE Run Rdlc";
        P."Printer Name" := Name;
        P.Insert(false);
    end;

    // A Report Layout Selection row for a custom layout; `Layout` 0: no Custom Report Layout record, 1: empty, 2: filled.
    procedure CustomLayoutRow(R: Integer; Layout: Integer)
    var
        S: Record "Report Layout Selection";
        C: Record "Custom Report Layout";
        O: OutStream;
    begin
        S.Init();
        S."Report ID" := R;
        S."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(S."Company Name"));
        S.Type := S.Type::"Custom Layout";
        S."Custom Report Layout Code" := 'RE-C';
        S.Insert(false);
        if Layout = 0 then
            exit;
        C.Init();
        C.Code := 'RE-C';
        C."Report ID" := R;
        if R = Report::"RE Fn Word" then
            C.Type := C.Type::Word
        else
            C.Type := C.Type::RDLC;
        if Layout = 2 then begin
            C.Layout.CreateOutStream(O);
            O.WriteText('<Report />');
        end;
        C.Insert(false);
    end;
}

codeunit 50433 "RE Run Tests"
{
    Subtype = Test;

    var
        Driver: Codeunit "RE Run Driver";
        BeforeTok: Label 'SUB;SLC;HCL;SBL;GPN;GPT;MS;SP;FN;', Locked = true;
        NamedTok: Label 'SUB;SLC;HCL;SBL;GPN;SP;GPT;MS;FN;', Locked = true;
        PdfTok: Label 'No;%;P;D;F;No;', Locked = true;
        EmptyErr: Label 'The report couldn’t be generated, because it was empty. Adjust your filters and try again.', Locked = true;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    // Cells A_Rdlc arg.1, arg.2, arg.3, arg.4.
    [Test]
    procedure RdlcRun()
    begin
        Check(Driver.Go('rdlc', '', 2), BeforeTok + 'pre;row;row;RDY;DL;post;');
    end;

    [Test]
    procedure RdlcVariableRunHasNoSubstitute()
    begin
        Check(Driver.Go('rdlcvar', '', 2), BeforeTok.Replace('SUB;', '') + 'pre;row;row;RDY;DL;post;');
    end;

    [Test]
    procedure RdlcRunModal()
    begin
        Check(Driver.Go('rdlcmodal', '', 2), BeforeTok + 'pre;row;row;RDY;DL;post;');
    end;

    // corpus PR 3144, codeunit 59560: RunModalVariable_Rdlc_RaisesWhatRunRaises, RunModalVariable_Rdlc_PrinterName,
    // RunModalVariable_Rdlc_SetTableView, RunModalVariable_Rdlc_SetTableViewWithoutRows, RunModalVariable_Word_RaisesWhatRunRaises.
    [Test]
    procedure RdlcVariableRunModal()
    begin
        Check(Driver.Go('rdlcvarmodal', '', 2), BeforeTok.Replace('SUB;', '') + 'pre;row;row;RDY;DL;post;');
    end;

    [Test]
    procedure RdlcVariableRunModalWithAName()
    begin
        Check(Driver.Go('rdlcvarmodal', 'name', 2), NamedTok.Replace('SUB;', '') + 'pre;row;row;RDY;PRDY;DL;post;');
    end;

    [Test]
    procedure RdlcVariableRunModalWithView()
    begin
        Check(Driver.Go('rdlcvarmodalview', '', 3), BeforeTok.Replace('SUB;', '') + 'pre;row;RDY;DL;post;');
    end;

    [Test]
    procedure RdlcVariableRunModalWithViewWithoutARow()
    begin
        Check(Driver.Go('rdlcvarmodalview', '', 1), BeforeTok.Replace('SUB;', '') + 'pre; ' + EmptyErr);
    end;

    [Test]
    procedure WordVariableRunModal()
    begin
        Check(Driver.Go('wordvarmodal', '', 2), BeforeTok.Replace('SUB;', '') + 'pre;row;row;INT;INT;RDY;DL;post;');
    end;

    [Test]
    procedure RdlcExecute()
    begin
        Check(Driver.Go('rdlcexecute', '', 2), BeforeTok + 'pre;row;row;RDY;DL;post;');
    end;

    // Cells A_Word arg.1, arg.4 (no SetupPrinters without a printer name).
    [Test]
    procedure WordRun()
    begin
        Check(Driver.Go('word', '', 2), BeforeTok + 'pre;row;row;INT;INT;RDY;DL;post;');
    end;

    [Test]
    procedure WordExecute()
    begin
        Check(Driver.Go('wordexecute', '', 2), BeforeTok.Replace('SP;', '') + 'pre;row;row;INT;INT;RDY;DL;post;');
    end;

    // Cells S_Rdlc "name read" (order), D_Rdlc add:empty.1.
    [Test]
    procedure NameFromASubscriber()
    begin
        Check(Driver.Go('rdlc', 'name', 2), NamedTok + 'pre;row;row;RDY;PRDY;DL;post;');
    end;

    [Test]
    procedure EmptyPrinterPayload()
    begin
        Check(Driver.Go('rdlc', 'emptypayload', 2), 'SUB;SLC;HCL;SBL;GPN;GPT;MS;SP; error');
    end;

    // Cells p02 and p18: a Printer Selection row gives the name, a blank one gives none.
    [Test]
    procedure NameFromAPrinterRow()
    begin
        Driver.PrinterRow('RE PRINTER');
        Check(Driver.Go('rdlc', '', 2), NamedTok + 'pre;row;row;RDY;PRDY;DL;post;');
    end;

    [Test]
    procedure BlankPrinterRow()
    begin
        Driver.PrinterRow('');
        Check(Driver.Go('rdlc', '', 2), BeforeTok + 'pre;row;row;RDY;DL;post;');
    end;

    // Cells B_Rdlc norows, quitpre; E_Rdlc err:pre.
    [Test]
    procedure NoRow()
    begin
        Check(Driver.Go('rdlc', '', 0), BeforeTok + 'pre; ' + EmptyErr);
    end;

    [Test]
    procedure WordNoRow()
    begin
        Check(Driver.Go('word', '', 0), BeforeTok + 'pre; ' + EmptyErr);
    end;

    [Test]
    procedure QuitInOnPreReport()
    begin
        Check(Driver.Go('rdlc', 'quit', 2), BeforeTok + 'pre;');
    end;

    [Test]
    procedure ErrorInOnPreReport()
    begin
        Check(Driver.Go('rdlc', 'error', 2), BeforeTok + 'pre; E pre');
    end;

    // Cells C_Rdlc bind:pre (the bound subscriber gets the later events), F success in OnDocumentDownload.
    [Test]
    procedure BoundInOnPreReport()
    begin
        Check(Driver.Go('rdlc', 'bind', 2), 'pre;row;row;RDY;DL;post;');
    end;

    [Test]
    procedure DownloadSuccess()
    begin
        Check(Driver.Go('rdlc', 'success', 2), BeforeTok + 'pre;row;row;RDY;DL;post;');
    end;

    // Cells S_Rdlc and S_Word read, copy, name read, name copy: the document starts with the bytes of '%PDF'.
    [Test]
    procedure DownloadBytesRdlc()
    begin
        Check(Driver.Go('rdlc', 'read', 2), BeforeTok + 'pre;row;row;RDY;DL;' + PdfTok + 'post;');
        Check(Driver.Go('rdlc', 'copy', 2), BeforeTok + 'pre;row;row;RDY;DL;' + PdfTok + 'post;');
    end;

    [Test]
    procedure DownloadBytesWord()
    begin
        Check(Driver.Go('word', 'read', 2), BeforeTok + 'pre;row;row;INT;INT;RDY;DL;' + PdfTok + 'post;');
        Check(Driver.Go('word', 'copy', 2), BeforeTok + 'pre;row;row;INT;INT;RDY;DL;' + PdfTok + 'post;');
    end;

    [Test]
    procedure PrintBytesRdlc()
    begin
        Check(Driver.Go('rdlc', 'nameread', 2), NamedTok + 'pre;row;row;RDY;PRDY;' + PdfTok + 'DL;' + PdfTok + 'post;');
        Check(Driver.Go('rdlc', 'namecopy', 2), NamedTok + 'pre;row;row;RDY;PRDY;' + PdfTok + 'DL;' + PdfTok + 'post;');
    end;

    [Test]
    procedure PrintBytesWord()
    begin
        Check(Driver.Go('word', 'nameread', 2), NamedTok + 'pre;row;row;INT;INT;RDY;PRDY;' + PdfTok + 'DL;' + PdfTok + 'post;');
        Check(Driver.Go('word', 'namecopy', 2), NamedTok + 'pre;row;row;INT;INT;RDY;PRDY;' + PdfTok + 'DL;' + PdfTok + 'post;');
    end;

    // No cell reads these, so the test is not run.
    [Test]
    procedure RefusedDownloadFifthByte()
    begin
        Driver.Go('rdlc', 'fifth', 2);
    end;

    [Test]
    procedure RefusedDownloadCopyFifthByte()
    begin
        Driver.Go('rdlc', 'copyfifth', 2);
    end;

    [Test]
    procedure RefusedDownloadReadText()
    begin
        Driver.Go('rdlc', 'text', 2);
    end;

    [Test]
    procedure RefusedIntermediateByte()
    begin
        Driver.Go('word', 'intbyte', 2);
    end;

    // Cells r3k1 r5k1 w3k1 w5k1: a selected custom layout without a usable layout fails; r4k1: a filled one runs.
    [Test]
    procedure CustomLayoutEmptyRdlc()
    begin
        CheckFails(Report::"RE Fn Caption", 1);
        CheckText('The selected layout RE-C for report 50440 is empty. Please verify and fix your layout.');
    end;

    [Test]
    procedure CustomLayoutMissingRdlc()
    begin
        CheckFails(Report::"RE Fn Caption", 0);
    end;

    [Test]
    procedure CustomLayoutEmptyWord()
    begin
        CheckFails(Report::"RE Fn Word", 1);
        CheckText('The Microsoft Word document cannot be merged due to malformed business data.');
    end;

    [Test]
    procedure CustomLayoutMissingWord()
    begin
        CheckFails(Report::"RE Fn Word", 0);
    end;

    [Test]
    procedure CustomLayoutFilledRdlc()
    begin
        Driver.CustomLayoutRow(Report::"RE Run Rdlc", 2);
        Report.Run(Report::"RE Run Rdlc");
    end;

    local procedure CheckText(Expected: Text)
    begin
        if GetLastErrorText() <> Expected then
            Error('got: %1', GetLastErrorText());
    end;

    local procedure CheckFails(R: Integer; Layout: Integer)
    var
        Row: Record "RE Row";
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
        Driver.CustomLayoutRow(R, Layout);
        asserterror Report.Run(R);
    end;
}
