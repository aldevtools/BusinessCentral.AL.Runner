table 50100 "N Row"
{
    fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

page 50100 "N List"
{
    PageType = List;
    SourceTable = "N Row";
    ApplicationArea = All;
    UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(AmountCtl; Rec.Amount) { ApplicationArea = All; AutoFormatType = 1; AutoFormatExpression = ''; } } } }
}

report 50110 "N No Layout"
{
    UsageCategory = None;
    UseRequestPage = false;
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }
}

report 50111 "N Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l1.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }
}

report 50112 "N Word"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = 'src/l2.docx';
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }
}

report 50113 "N Excel"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } column(Number; Number) { } } }
    rendering { layout(L) { Type = Excel; LayoutFile = 'src/l3.xlsx'; } }
}

codeunit 50100 "N Log"
{
    SingleInstance = true;
    var
        Calls: Integer;

    procedure Add() begin Calls += 1; end;
    procedure Take(): Integer var N: Integer; begin N := Calls; Calls := 0; exit(N); end;
}

codeunit 50101 "N Ready Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentReady', '', false, false)]
    local procedure Ready(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    var
        Log: Codeunit "N Log";
    begin
        Log.Add();
    end;
}

codeunit 50102 "N Caption Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"UI Helper Triggers", 'CaptionClassTranslate', '', false, false)]
    local procedure Translate(Language: Integer; CaptionExpr: Text[1024]; var Translation: Text[1024])
    var
        Log: Codeunit "N Log";
    begin
        Log.Add();
    end;
}

codeunit 50103 "N Format Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"UI Helper Triggers", AutoFormatTranslate, '', false, false)]
    local procedure Write(AutoFormatType: Integer; AutoFormatExpr: Text[80]; var Translation: Text[80])
    var
        Log: Codeunit "N Log";
    begin
        Log.Add();
        Translation := '<Precision,1:1><Standard Format,0>';
    end;
}

// Binds the subscribers and reads their log for a test codeunit that names neither.
codeunit 50104 "N Help"
{
    var
        Ready: Codeunit "N Ready Sub";
        Caption: Codeunit "N Caption Sub";
        Fmt: Codeunit "N Format Sub";

    // An earlier test may have left a binding: the test codeunit's globals live across its tests.
    procedure Reset()
    var
        Log: Codeunit "N Log";
    begin
        if UnbindSubscription(Ready) then;
        if UnbindSubscription(Caption) then;
        if UnbindSubscription(Fmt) then;
        Log.Take();
    end;

    procedure BindReady() begin BindSubscription(Ready); end;
    procedure UnbindReady() begin UnbindSubscription(Ready); end;
    procedure BindCaption() begin BindSubscription(Caption); end;
    procedure BindFormat() begin BindSubscription(Fmt); end;
    procedure Calls(): Integer var Log: Codeunit "N Log"; begin exit(Log.Take()); end;
}

// The same through a SingleInstance codeunit: the binding lives until UnbindReady.
codeunit 50105 "N Shared Help"
{
    SingleInstance = true;
    var
        Ready: Codeunit "N Ready Sub";

    procedure BindReady() begin BindSubscription(Ready); end;
    procedure UnbindReady() begin UnbindSubscription(Ready); end;
}
