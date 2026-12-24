/// The trigger of an outer report in which something fails: the limit of "NB RP Proc", or an Error.
codeunit 77206 "NB RP Outer Plan"
{
    SingleInstance = true;

    var
        At_: Text;
        Inner_: Text;

    procedure Set(At: Text; Inner: Text)
    begin
        At_ := At;
        Inner_ := Inner;
    end;

    procedure Fire(At: Text)
    begin
        if At <> At_ then
            exit;
        case Inner_ of
            'Limit':
                Report.Run(Report::"NB RP Proc", false);
            'Error':
                Error('plain');
        end;
    end;
}

report 77231 "NB RP Outer"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }

    trigger OnInitReport()
    begin
        Plan.Fire('Init');
    end;

    trigger OnPreReport()
    begin
        Plan.Fire('Pre');
    end;

    trigger OnPostReport()
    begin
        Plan.Fire('Post');
    end;

    var
        Plan: Codeunit "NB RP Outer Plan";
}

report 77232 "NB RP Outer Extended"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }

    trigger OnInitReport()
    begin
        Plan.Fire('Init');
    end;

    trigger OnPreReport()
    begin
        Plan.Fire('Pre');
    end;

    trigger OnPostReport()
    begin
        Plan.Fire('Post');
    end;

    var
        Plan: Codeunit "NB RP Outer Plan";
}

report 77233 "NB RP Outer Proc"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }

    trigger OnInitReport()
    begin
        Plan.Fire('Init');
    end;

    trigger OnPreReport()
    begin
        Plan.Fire('Pre');
    end;

    trigger OnPostReport()
    begin
        Plan.Fire('Post');
    end;

    var
        Plan: Codeunit "NB RP Outer Plan";
}

reportextension 77234 "NB RP Outer Extension" extends "NB RP Outer Extended"
{
    dataset
    {
        add(R)
        {
            column(Extra; Id + 1) { }
        }
    }

    trigger OnPostReport()
    var
        Plan: Codeunit "NB RP Outer Plan";
    begin
        Plan.Fire('ExtPost');
    end;
}

report 77235 "NB RP Outer Word"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = MainLayout;

    dataset
    {
        dataitem(R; "NB RP Row")
        {
            column(Id; Id) { }
        }
    }

    rendering
    {
        layout(MainLayout)
        {
            Type = Word;
            LayoutFile = './Word.docx';
        }
    }

    trigger OnInitReport()
    begin
        Plan.Fire('Init');
    end;

    trigger OnPreReport()
    begin
        Plan.Fire('Pre');
    end;

    trigger OnPostReport()
    begin
        Plan.Fire('Post');
    end;

    var
        Plan: Codeunit "NB RP Outer Plan";
}

/// A SaveAs around a report over its limit, or around an Error: the answer, the last error and the stream.
codeunit 77207 "NB RP Outer Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Init_Limit_Used()
    begin
        Check(Report::"NB RP Outer", ReportFormat::Xml, 'Init', 'Limit', 'Used', 'false', false);
    end;

    [Test]
    procedure Init_Limit_Statement()
    begin
        Check(Report::"NB RP Outer", ReportFormat::Xml, 'Init', 'Limit', 'Statement', 'raised', false);
    end;

    [Test]
    procedure Init_Limit_Variable()
    begin
        Check(Report::"NB RP Outer", ReportFormat::Xml, 'Init', 'Limit', 'Variable', 'raised', false);
    end;

    [Test]
    procedure Pre_Limit_Used()
    begin
        Check(Report::"NB RP Outer", ReportFormat::Xml, 'Pre', 'Limit', 'Used', 'false', false);
    end;

    [Test]
    procedure Post_Limit_Used()
    begin
        Check(Report::"NB RP Outer", ReportFormat::Xml, 'Post', 'Limit', 'Used', 'false', true);
    end;

    [Test]
    procedure Post_Limit_Statement()
    begin
        Check(Report::"NB RP Outer", ReportFormat::Xml, 'Post', 'Limit', 'Statement', 'raised', true);
    end;

    [Test]
    procedure Post_Limit_Variable()
    begin
        Check(Report::"NB RP Outer", ReportFormat::Xml, 'Post', 'Limit', 'Variable', 'false', true);
    end;

    [Test]
    procedure ExtensionPost_Limit_Used()
    begin
        Check(Report::"NB RP Outer Extended", ReportFormat::Xml, 'ExtPost', 'Limit', 'Used', 'false', true);
    end;

    [Test]
    procedure Init_Error_Used()
    begin
        Check(Report::"NB RP Outer", ReportFormat::Xml, 'Init', 'Error', 'Used', 'false', false);
    end;

    [Test]
    procedure Init_Error_Statement()
    begin
        Check(Report::"NB RP Outer", ReportFormat::Xml, 'Init', 'Error', 'Statement', 'raised', false);
    end;

    [Test]
    procedure Init_Error_Variable()
    begin
        Check(Report::"NB RP Outer", ReportFormat::Xml, 'Init', 'Error', 'Variable', 'raised', false);
    end;

    [Test]
    procedure Pre_Error_Used()
    begin
        Check(Report::"NB RP Outer", ReportFormat::Xml, 'Pre', 'Error', 'Used', 'false', false);
    end;

    [Test]
    procedure Post_Error_Used()
    begin
        Check(Report::"NB RP Outer", ReportFormat::Xml, 'Post', 'Error', 'Used', 'false', true);
    end;

    [Test]
    procedure Post_Error_Statement()
    begin
        Check(Report::"NB RP Outer", ReportFormat::Xml, 'Post', 'Error', 'Statement', 'raised', true);
    end;

    [Test]
    procedure Post_Error_Variable()
    begin
        Check(Report::"NB RP Outer", ReportFormat::Xml, 'Post', 'Error', 'Variable', 'false', true);
    end;

    [Test]
    procedure ExtensionPost_Error_Used()
    begin
        Check(Report::"NB RP Outer Extended", ReportFormat::Xml, 'ExtPost', 'Error', 'Used', 'false', true);
    end;

    [Test]
    procedure InitOfProcessingOnly_Limit_Used()
    begin
        Check(Report::"NB RP Outer Proc", ReportFormat::Xml, 'Init', 'Limit', 'Used', 'false', false);
    end;

    [Test]
    procedure InitWithoutLayoutAsPdf_Limit_Used()
    begin
        Check(Report::"NB RP Outer", ReportFormat::Pdf, 'Init', 'Limit', 'Used', 'false', false);
    end;

    [Test]
    procedure WordAsHtml_Post_Error_Used()
    begin
        Check(Report::"NB RP Outer Word", ReportFormat::Html, 'Post', 'Error', 'Used', 'false', true);
    end;

    [Test]
    procedure WordAsHtml_Init_Error_Used()
    begin
        Check(Report::"NB RP Outer Word", ReportFormat::Html, 'Init', 'Error', 'Used', 'false', false);
    end;

    [Test]
    procedure File_Init_Limit_Used()
    begin
        CheckFile('Init', 'Limit', CancelTxt);
    end;

    [Test]
    procedure File_Init_Error_Used()
    begin
        CheckFile('Init', 'Error', 'plain');
    end;

    [Test]
    procedure File_Post_Error_Used()
    begin
        CheckFile('Post', 'Error', 'plain');
    end;

    /// A file target: the answer is false, the error is the last error, and no file is there afterwards.
    local procedure CheckFile(At: Text; Inner: Text; Expected: Text)
    var
        Plan: Codeunit "NB RP Outer Plan";
        Name: Text;
    begin
        Seed();
        Name := TemporaryPath() + DelChr(Format(CreateGuid()), '=', '{}-') + '.xml';
        Plan.Set(At, Inner);
        ClearLastError();
        Must(Format(Report.SaveAsXml(Report::"NB RP Outer", Name), 0, 9), 'false');
        Must(GetLastErrorText(), Expected);
        Must(Format(Exists(Name), 0, 9), 'false');
    end;

    local procedure Check(ReportId: Integer; Fmt: ReportFormat; At: Text; Inner: Text; Form: Text; Answer: Text; Full: Boolean)
    var
        Plan: Codeunit "NB RP Outer Plan";
        Control: Text;
        Content: Text;
        Expected: Text;
    begin
        Seed();
        if Full then begin
            Plan.Set('', '');
            Must(Save(ReportId, Fmt, 'Used', Control), 'true');
        end;
        Plan.Set(At, Inner);
        ClearLastError();
        Must(Save(ReportId, Fmt, Form, Content), Answer);
        Expected := 'plain';
        if Inner = 'Limit' then
            Expected := CancelTxt;
        Must(GetLastErrorText(), Expected);
        if Fmt = ReportFormat::Xml then
            Must(Content, Control)
        else
            Must(Format(Content <> '', 0, 9), Format(Full, 0, 9));
    end;

    local procedure Seed()
    var
        Row: Record "NB RP Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 3 do begin
            Row.Id := i;
            Row.Insert();
        end;
        Commit();
    end;

    local procedure Save(ReportId: Integer; Fmt: ReportFormat; Form: Text; var Content: Text) Answer: Text
    var
        Side: Record "NB RP Side" temporary;
        OutStr: OutStream;
        InStr: InStream;
        Line: Text;
    begin
        Side.Data.CreateOutStream(OutStr);
        Answer := 'raised';
        case Form of
            'Used':
                Answer := Format(Report.SaveAs(ReportId, '', Fmt, OutStr), 0, 9);
            'Statement':
                asserterror Report.SaveAs(ReportId, '', Fmt, OutStr);
            'Variable':
                if not TrySaveVariable(OutStr, Fmt, Answer) then;
        end;
        Side.Data.CreateInStream(InStr);
        while not InStr.EOS() do begin
            InStr.ReadText(Line);
            Content += Line;
        end;
    end;

    [TryFunction]
    local procedure TrySaveVariable(var OutStr: OutStream; Fmt: ReportFormat; var Answer: Text)
    var
        Rep: Report "NB RP Outer";
        Saved: Boolean;
    begin
        Saved := Rep.SaveAs('', Fmt, OutStr);
        Answer := Format(Saved, 0, 9);
    end;

    local procedure Must(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('<%1> is not <%2>', Actual, Expected);
    end;

    var
        CancelTxt: Label 'The operation has been canceled because the number of processed rows exceeded the maximum allowed number of rows (2). Refine your filters to include less data and try again.', Locked = true;
}
