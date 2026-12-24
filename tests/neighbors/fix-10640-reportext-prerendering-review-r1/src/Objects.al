report 50201 "NR None"
{
    UsageCategory = None;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(RowNo; Number) { }
        }
    }
    trigger OnPostReport()
    var
        Log: Codeunit "NR Log";
    begin
        Log.Add('post');
    end;
}

reportextension 50201 "NR None Ext" extends "NR None"
{
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "NR Log";
    begin
        Log.Add('ext');
        Log.Payload(RenderingPayload);
        case Log.Action() of
            'quit':
                CurrReport.Quit();
            'break':
                CurrReport.Break();
            'skip':
                CurrReport.Skip();
        end;
    end;
}

report 50202 "NR Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(RowNo; Number) { }
        }
    }
    DefaultRenderingLayout = Main;
    rendering
    {
        layout(Main)
        {
            Type = RDLC;
            LayoutFile = './layout.rdl';
        }
    }
    trigger OnPostReport()
    var
        Log: Codeunit "NR Log";
    begin
        Log.Add('post');
    end;
}

reportextension 50202 "NR Rdlc Ext" extends "NR Rdlc"
{
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "NR Log";
    begin
        Log.Add('ext');
        Log.Payload(RenderingPayload);
        case Log.Action() of
            'quit':
                CurrReport.Quit();
            'break':
                CurrReport.Break();
            'skip':
                CurrReport.Skip();
        end;
    end;
}

report 50203 "NR Word"
{
    UsageCategory = None;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(RowNo; Number) { }
        }
    }
    DefaultRenderingLayout = Main;
    rendering
    {
        layout(Main)
        {
            Type = Word;
            LayoutFile = './layout.docx';
        }
    }
    trigger OnPostReport()
    var
        Log: Codeunit "NR Log";
    begin
        Log.Add('post');
    end;
}

reportextension 50203 "NR Word Ext" extends "NR Word"
{
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "NR Log";
    begin
        Log.Add('ext');
        Log.Payload(RenderingPayload);
        case Log.Action() of
            'quit':
                CurrReport.Quit();
            'break':
                CurrReport.Break();
            'skip':
                CurrReport.Skip();
        end;
    end;
}

report 50209 "NR Proc"
{
    ProcessingOnly = true;
    UsageCategory = None;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(RowNo; Number) { }
        }
    }
}

reportextension 50209 "NR Proc Ext" extends "NR Proc"
{
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "NR Log";
    begin
        Log.Add('ext');
        Log.Payload(RenderingPayload);
        case Log.Action() of
            'quit':
                CurrReport.Quit();
            'break':
                CurrReport.Break();
            'skip':
                CurrReport.Skip();
        end;
    end;
}

report 50204 "NR Outer Pre"
{
    UsageCategory = None;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(RowNo; Number) { }
        }
    }
    trigger OnPreReport()
    var
        Inner: Report "NR Proc";
    begin
        Inner.Run();
        AfterInner();
    end;

    local procedure AfterInner()
    var
        Log: Codeunit "NR Log";
    begin
        Log.Add('after');
    end;
}

report 50206 "NR Outer Rendering"
{
    UsageCategory = None;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(RowNo; Number) { }
        }
    }
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Inner: Report "NR Proc";
    begin
        Inner.Run();
        AfterInner();
    end;

    local procedure AfterInner()
    var
        Log: Codeunit "NR Log";
    begin
        Log.Add('after');
    end;
}

report 50205 "NR Outer Row"
{
    UsageCategory = None;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(RowNo; Number) { }

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "NR Log";
                Inner: Report "NR Proc";
            begin
                Log.Add('row' + Format(Number));
                Inner.Run();
                Log.Add('after' + Format(Number));
            end;
        }
    }
}

report 50207 "NR Outer Stmt"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;
    trigger OnPreReport()
    var
        Buffer: Record "NR Buffer" temporary;
        Log: Codeunit "NR Log";
        Out: OutStream;
    begin
        Buffer.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"NR None", '', ReportFormat::Xml, Out);
        Log.Add('after');
    end;
}

report 50208 "NR Outer Used"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;
    trigger OnPreReport()
    var
        Buffer: Record "NR Buffer" temporary;
        Log: Codeunit "NR Log";
        Out: OutStream;
    begin
        Buffer.Data.CreateOutStream(Out);
        Log.Add('inner=' + Format(Report.SaveAs(Report::"NR None", '', ReportFormat::Xml, Out), 0, 9));
    end;
}

table 50200 "NR Buffer"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; K; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

reportextension 50210 "NR Dep Ext Low" extends "NR Dep"
{
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "NR Log";
    begin
        Log.Add('main');
    end;
}
