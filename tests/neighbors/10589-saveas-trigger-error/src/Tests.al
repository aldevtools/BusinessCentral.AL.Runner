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
    var
        Row: Record "NB RP Row";
    begin
        if At <> At_ then
            exit;
        case Inner_ of
            'Limit':
                Report.Run(Report::"NB RP Proc", false);
            'Error':
                Error('plain');
            'TestField':
                Row.TestField(Id);
            'Insert':
                begin
                    Row.Id := 9;
                    Row.Insert();
                    Error('plain');
                end;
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

report 77236 "NB RP Outer Rdlc"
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
            Type = RDLC;
            LayoutFile = './Rdlc.rdlc';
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
    procedure WordAsXml_Post_Error_Used()
    begin
        Check(Report::"NB RP Outer Word", ReportFormat::Xml, 'Post', 'Error', 'Used', 'false', true);
    end;

    [Test]
    procedure WordAsXml_Post_Error_Statement()
    begin
        Check(Report::"NB RP Outer Word", ReportFormat::Xml, 'Post', 'Error', 'Statement', 'raised', true);
    end;

    [Test]
    procedure WordAsWord_Post_Error_Used()
    begin
        Check(Report::"NB RP Outer Word", ReportFormat::Word, 'Post', 'Error', 'Used', 'false', true);
    end;

    [Test]
    procedure WordAsWord_Pre_Error_Used()
    begin
        Check(Report::"NB RP Outer Word", ReportFormat::Word, 'Pre', 'Error', 'Used', 'false', false);
    end;

    [Test]
    procedure RdlcAsXml_Post_Limit_Used()
    begin
        Check(Report::"NB RP Outer Rdlc", ReportFormat::Xml, 'Post', 'Limit', 'Used', 'false', true);
    end;

    [Test]
    procedure RdlcAsXml_Post_Error_Used()
    begin
        Check(Report::"NB RP Outer Rdlc", ReportFormat::Xml, 'Post', 'Error', 'Used', 'false', true);
    end;

    [Test]
    procedure RdlcAsPdf_Post_Limit_Used()
    begin
        Check(Report::"NB RP Outer Rdlc", ReportFormat::Pdf, 'Post', 'Limit', 'Used', 'false', true);
    end;

    /// Not measured: the save without an error did not render on the service of the cells.
    [Test]
    procedure RdlcAsPdf_Post_Error_Used()
    begin
        Check(Report::"NB RP Outer Rdlc", ReportFormat::Pdf, 'Post', 'Error', 'Used', 'false', false);
    end;

    /// Not measured: another error than Error('text').
    [Test]
    procedure Post_TestField_Used()
    begin
        Plan.Set('Post', 'TestField');
        Must(Save(Report::"NB RP Outer", ReportFormat::Xml, 'Used', Ids), 'false');
        Must(Ids, '');
    end;

    [Test]
    procedure WordAsXml_Post_TestField_Used()
    begin
        Plan.Set('Post', 'TestField');
        Must(Save(Report::"NB RP Outer Word", ReportFormat::Xml, 'Used', Ids), 'false');
        Must(Ids, '');
    end;

    [Test]
    procedure Init_InsertPending_Used()
    begin
        CheckRows('Init', 'Used', 'false', true);
    end;

    [Test]
    procedure Init_InsertPending_Statement()
    begin
        CheckRows('Init', 'Statement', 'raised', false);
    end;

    [Test]
    procedure Post_InsertPending_Used()
    begin
        CheckRows('Post', 'Used', 'false', true);
    end;

    [Test]
    procedure Init_Insert_InTryFunction()
    begin
        Seed();
        Plan.Set('Init', 'Insert');
        asserterror
            if TrySaveStatement() then;
        if not GetLastErrorText().Contains('INSERT') then
            Error('<%1> does not name INSERT', GetLastErrorText());
    end;

    [TryFunction]
    local procedure TrySaveStatement()
    var
        Side: Record "NB RP Side" temporary;
        OutStr: OutStream;
    begin
        Side.Data.CreateOutStream(OutStr);
        Report.SaveAs(Report::"NB RP Outer", '', ReportFormat::Xml, OutStr);
    end;

    /// The caller has row 8 pending, the trigger inserts row 9 and raises: `Kept` is whether both rows and the write
    /// transaction are still there after the call.
    local procedure CheckRows(At: Text; Form: Text; Answer: Text; Kept: Boolean)
    var
        Row: Record "NB RP Row";
    begin
        Seed();
        Row.Id := 8;
        Row.Insert();
        Plan.Set(At, 'Insert');
        ClearLastError();
        Must(Save(Report::"NB RP Outer", ReportFormat::Xml, Form, Ids), Answer);
        Must(GetLastErrorText(), 'plain');
        Must(Format(Row.Get(8), 0, 9), Format(Kept, 0, 9));
        Must(Format(Row.Get(9), 0, 9), Format(Kept, 0, 9));
        Must(Format(Database.IsInWriteTransaction(), 0, 9), Format(Kept, 0, 9));
        asserterror Error('after');
        Must(Format(Row.Get(8), 0, 9), 'false');
        Must(Format(Row.Get(9), 0, 9), 'false');
    end;

    /// `Full`: the output is there. As Xml its three rows count (the Id columns), in the other formats that it is not empty.
    local procedure Check(ReportId: Integer; Fmt: ReportFormat; At: Text; Inner: Text; Form: Text; Answer: Text; Full: Boolean)
    var
        Expected: Text;
    begin
        Seed();
        Plan.Set(At, Inner);
        ClearLastError();
        Must(Save(ReportId, Fmt, Form, Ids), Answer);
        Expected := 'plain';
        if Inner = 'Limit' then
            Expected := CancelTxt;
        Must(GetLastErrorText(), Expected);
        Expected := '';
        if Full then
            Expected := 'value';
        if Full and (Fmt = ReportFormat::Xml) then
            Expected := '3 rows';
        Must(Ids, Expected);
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
        Rows: Integer;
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
        Content := '';
        if not Side.Data.HasValue() then
            exit;
        Content := 'value';
        if Fmt <> ReportFormat::Xml then
            exit;
        Side.Data.CreateInStream(InStr);
        while not InStr.EOS() do begin
            InStr.ReadText(Line);
            while Line.Contains('name="Id"') do begin
                Rows += 1;
                Line := Line.Substring(Line.IndexOf('name="Id"') + 9);
            end;
        end;
        Content := Format(Rows) + ' rows';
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
        Plan: Codeunit "NB RP Outer Plan";
        Ids: Text;
        CancelTxt: Label 'The operation has been canceled because the number of processed rows exceeded the maximum allowed number of rows (2). Refine your filters to include less data and try again.', Locked = true;
}
