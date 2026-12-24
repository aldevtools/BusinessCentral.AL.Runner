// Neighbors of issue 10640: OnPreRendering of a report and its reportextensions, one test per codeunit.
codeunit 50100 "NB PR Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        Mode: Text;

    procedure Init(NewMode: Text)
    begin
        Mode := NewMode;
        Entries := '';
    end;

    procedure Take(): Text
    begin
        exit(Entries);
    end;

    procedure Act(Who: Integer; var Payload: JsonObject)
    var
        K: Text;
        Keys: Text;
    begin
        foreach K in Payload.Keys() do
            Keys += K;
        Entries += Format(Who) + '[' + Keys + '];';
        if Who = 0 then
            case Mode of
                'base-unknown':
                    Payload.Add('Foo', 'x');
                'base-accepted':
                    Payload.Add('version', '1.0.0.0');
                'base-bool-version':
                    Payload.Add('version', true);
            end;
        if Who = 1 then
            case Mode of
                'unknown':
                    Payload.Add('Foo', 'x');
                'accepted':
                    Payload.Add('version', '1.0.0.0');
                'bool-version':
                    Payload.Add('version', true);
                'error':
                    Error('ext boom');
            end;
    end;
}
report 50101 "NB PR One"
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
        Log: Codeunit "NB PR Log";
    begin
        Log.Act(0, RenderingPayload);
    end;
}
reportextension 50101 "NB PR Ext 50101" extends "NB PR One"
{
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "NB PR Log";
    begin
        Log.Act(1, RenderingPayload);
    end;
}
report 50102 "NB PR Two"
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
        Log: Codeunit "NB PR Log";
    begin
        Log.Act(0, RenderingPayload);
    end;
}
reportextension 50103 "NB PR Ext 50103" extends "NB PR Two"
{
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "NB PR Log";
    begin
        Log.Act(2, RenderingPayload);
    end;
}
reportextension 50102 "NB PR Ext 50102" extends "NB PR Two"
{
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "NB PR Log";
    begin
        Log.Act(1, RenderingPayload);
    end;
}
report 50104 "NB PR Base"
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
        Log: Codeunit "NB PR Log";
    begin
        Log.Act(0, RenderingPayload);
    end;
}
report 50105 "NB PR Proc"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;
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
        Log: Codeunit "NB PR Log";
    begin
        Log.Act(0, RenderingPayload);
    end;
}
reportextension 50105 "NB PR Ext 50105" extends "NB PR Proc"
{
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "NB PR Log";
    begin
        Log.Act(1, RenderingPayload);
    end;
}
report 50106 "NB PR Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = Main;
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(RowNo; Number) { }
        }
    }
    rendering
    {
        layout(Main)
        {
            Type = RDLC;
            LayoutFile = './layout.rdl';
        }
    }
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "NB PR Log";
    begin
        Log.Act(0, RenderingPayload);
    end;
}
report 50107 "NB PR Rdlc Ext"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = Main;
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(RowNo; Number) { }
        }
    }
    rendering
    {
        layout(Main)
        {
            Type = RDLC;
            LayoutFile = './layout.rdl';
        }
    }
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "NB PR Log";
    begin
        Log.Act(0, RenderingPayload);
    end;
}
reportextension 50107 "NB PR Ext 50107" extends "NB PR Rdlc Ext"
{
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "NB PR Log";
    begin
        Log.Act(1, RenderingPayload);
    end;
}
report 50108 "NB PR Proc Base"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;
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
        Log: Codeunit "NB PR Log";
    begin
        Log.Act(0, RenderingPayload);
    end;
}
