codeunit 50130 "HSI Log"
{
    SingleInstance = true;

    var
        Txt: Text;
        Raise: Boolean;
        Quitting: Boolean;

    procedure SetRaising(V: Boolean)
    begin
        Raise := V;
    end;

    procedure Raising(): Boolean
    begin
        exit(Raise);
    end;

    procedure SetQuitting(V: Boolean)
    begin
        Quitting := V;
    end;

    procedure IsQuitting(): Boolean
    begin
        exit(Quitting);
    end;

    procedure Add(V: Text)
    begin
        Txt += V + ';';
    end;

    procedure Take(): Text
    var
        R: Text;
    begin
        R := Txt;
        Txt := '';
        exit(R);
    end;
}

report 50100 "HSI Rdlc"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }

            trigger OnAfterGetRecord()
            begin
                Log.Add('rec=' + Format(CurrReport.TargetFormat()));
            end;
        }
    }

    rendering
    {
        layout(L) { Type = RDLC; LayoutFile = './src/rdlc.rdl'; }
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre=' + Format(CurrReport.TargetFormat()));
    end;

    trigger OnPreRendering(var RenderingPayload: JsonObject)
    begin
        Log.Add('render=' + Format(CurrReport.TargetFormat()));
    end;

    trigger OnPostReport()
    begin
        Log.Add('post=' + Format(CurrReport.TargetFormat()));
    end;

    var
        Log: Codeunit "HSI Log";
}

report 50101 "HSI Legacy"
{
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = './src/rdlc.rdl';

    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre');
    end;

    var
        Log: Codeunit "HSI Log";
}

report 50102 "HSI RdlcWord"
{
    UseRequestPage = false;
    DefaultRenderingLayout = R;

    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }

    rendering
    {
        layout(R) { Type = RDLC; LayoutFile = './src/rdlc.rdl'; }
        layout(W) { Type = Word; LayoutFile = './src/word.docx'; }
    }

    trigger OnPreReport()
    begin
        Log.Add('pre=' + Format(CurrReport.TargetFormat()));
    end;

    var
        Log: Codeunit "HSI Log";
}

report 50103 "HSI RdlcWord Init"
{
    UseRequestPage = false;
    DefaultRenderingLayout = R;

    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }

    rendering
    {
        layout(R) { Type = RDLC; LayoutFile = './src/rdlc.rdl'; }
        layout(W) { Type = Word; LayoutFile = './src/word.docx'; }
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    var
        Log: Codeunit "HSI Log";
}

report 50104 "HSI Raises"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Numbers; Integer)
        {
            column(Number; Number) { }
        }
    }

    rendering
    {
        layout(L) { Type = RDLC; LayoutFile = './src/rdlc.rdl'; }
    }

    trigger OnInitReport()
    begin
        Error('boom');
    end;
}

report 50105 "HSI Quits"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Numbers; Integer)
        {
            column(Number; Number) { }
        }
    }

    rendering
    {
        layout(L) { Type = RDLC; LayoutFile = './src/rdlc.rdl'; }
    }

    trigger OnInitReport()
    begin
        CurrReport.Quit();
    end;
}

report 50106 "HSI Extended"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }

    rendering
    {
        layout(L) { Type = RDLC; LayoutFile = './src/rdlc.rdl'; }
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    trigger OnPreReport()
    begin
        Log.Add('pre=' + Format(CurrReport.TargetFormat()));
    end;

    var
        Log: Codeunit "HSI Log";
}

reportextension 50100 "HSI Ext" extends "HSI Extended"
{
    dataset
    {
    }
}

report 50107 "HSI ProcOnly"
{
    UseRequestPage = false;
    ProcessingOnly = true;

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    var
        Log: Codeunit "HSI Log";
}

report 50108 "HSI RequestInit"
{
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('rpinit');
        end;
    }

    rendering
    {
        layout(L) { Type = RDLC; LayoutFile = './src/rdlc.rdl'; }
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    var
        Log: Codeunit "HSI Log";
}

report 50109 "HSI NoInit"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }

    rendering
    {
        layout(L) { Type = RDLC; LayoutFile = './src/rdlc.rdl'; }
    }
}

report 50123 "HSI NoLayout NoPage"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }

    trigger OnInitReport()
    begin
    end;
}

report 50124 "HSI NoLayout Page"
{
    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }

    requestpage
    {
    }

    trigger OnInitReport()
    begin
    end;
}

report 50110 "HSI TwoRdlc"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Numbers; Integer)
        {
            column(Number; Number) { }
        }
    }

    rendering
    {
        layout(L) { Type = RDLC; LayoutFile = './src/rdlc.rdl'; }
        layout(M) { Type = RDLC; LayoutFile = './src/rdlc.rdl'; }
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    var
        Log: Codeunit "HSI Log";
}

report 50111 "HSI RdlcExcel"
{
    UseRequestPage = false;
    DefaultRenderingLayout = R;

    dataset
    {
        dataitem(Numbers; Integer)
        {
            column(Number; Number) { }
        }
    }

    rendering
    {
        layout(R) { Type = RDLC; LayoutFile = './src/rdlc.rdl'; }
        layout(E) { Type = Excel; LayoutFile = './src/excel.xlsx'; }
    }

    trigger OnInitReport()
    begin
        Log.Add('init');
    end;

    var
        Log: Codeunit "HSI Log";
}

report 50112 "HSI WordInit"
{
    UseRequestPage = false;
    DefaultRenderingLayout = W;

    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }

    rendering
    {
        layout(W) { Type = Word; LayoutFile = './src/word.docx'; }
    }

    trigger OnInitReport()
    begin
        if Log.Raising() then
            Error('boom');
        CurrReport.Quit();
    end;

    var
        Log: Codeunit "HSI Log";
}

report 50113 "HSI Inserts"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Numbers; Integer)
        {
            column(Number; Number) { }
        }
    }

    rendering
    {
        layout(L) { Type = RDLC; LayoutFile = './src/rdlc.rdl'; }
    }

    trigger OnInitReport()
    var
        Row: Record "HSI Blob";
    begin
        Log.Add('init');
        Row."Code" := 'INIT';
        Row.Insert();
    end;

    var
        Log: Codeunit "HSI Log";
}

table 50100 "HSI Blob"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Data; Blob) { }
    }
    keys
    {
        key(PK; "Code") { }
    }
}

report 50114 "HSI Switch"
{
    UseRequestPage = false;
    DefaultRenderingLayout = L;

    dataset
    {
        dataitem(Numbers; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Number; Number) { }
        }
    }

    rendering
    {
        layout(L) { Type = RDLC; LayoutFile = './src/rdlc.rdl'; }
    }

    trigger OnInitReport()
    begin
        Log.Add('i');
        if Log.IsQuitting() then
            CurrReport.Quit();
        if Log.Raising() then
            Error('boom');
        G := 'g';
    end;

    var
        Log: Codeunit "HSI Log";
        G: Text;
        N: Integer;

    procedure Poke(): Text
    begin
        N += 1;
        exit(G + Format(N));
    end;
}

report 50115 "HSI Switch ProcOnly"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnInitReport()
    begin
        Log.Add('i');
        if Log.Raising() then
            Error('boom');
    end;

    var
        Log: Codeunit "HSI Log";
        N: Integer;

    procedure Poke(): Text
    begin
        N += 1;
        exit(Format(N));
    end;
}
