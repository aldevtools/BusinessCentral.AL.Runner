codeunit 97692 "NBR Util"
{
    procedure Xml(ReportId: Integer): Text
    var
        Buffer: Record "NBR Buffer" temporary;
        OutS: OutStream;
        InS: InStream;
        Text: Text;
        Line: Text;
    begin
        Buffer.Data.CreateOutStream(OutS);
        Report.SaveAs(ReportId, '', ReportFormat::Xml, OutS);
        Buffer.Data.CreateInStream(InS);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            Text += Line;
        end;
        exit(Text);
    end;

    procedure Rows(ReportId: Integer): Integer
    var
        Layout: Record "Report Layout List";
    begin
        Layout.SetRange("Report ID", ReportId);
        exit(Layout.Count());
    end;

    procedure RunLog(ReportId: Integer): Text
    var
        Seen: Codeunit "NBR Seen";
    begin
        Seen.Reset();
        Report.Run(ReportId);
        exit(Seen.Text());
    end;

    procedure NoLayoutError(ReportId: Integer)
    begin
        asserterror Report.Run(ReportId);
        if GetLastErrorCode() <> 'ReportNoLayout' then
            Error('error %1', GetLastErrorCode());
    end;
}
