// Neighbors of issues 11007 and 11010: a subscriber to an event the runtime does not raise (OnDocumentReady of Reporting
// Triggers, CaptionClassTranslate of UI Helper Triggers) counts only while it can run in BC. Each subscriber logs to a
// SingleInstance codeunit of its own, so only a test that holds that codeunit "can see" it (Unraised::seen_by).
table 97600 "NMU Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Cls; Integer) { CaptionClass = '3,Lit cap'; }
        field(3; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

page 97601 "NMU Card"
{
    PageType = Card;
    SourceTable = "NMU Row";
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
            field(ClsCtl; Rec.Cls) { ApplicationArea = All; }
        }
    }
}

report 97602 "NMU Rep"
{
    UsageCategory = None;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(One; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(Num; Number) { }
        }
    }
    rendering { layout(L) { Type = Word; LayoutFile = './src/NmuRep.docx'; } }
}

codeunit 97603 "NMU Log ML" { SingleInstance = true; var Hits: Integer; procedure Hit() begin Hits += 1; end; }
codeunit 97604 "NMU Log MC" { SingleInstance = true; var Hits: Integer; procedure Hit() begin Hits += 1; end; }
codeunit 97605 "NMU Log SL" { SingleInstance = true; var Hits: Integer; procedure Hit() begin Hits += 1; end; }
codeunit 97606 "NMU Log SC" { SingleInstance = true; var Hits: Integer; procedure Hit() begin Hits += 1; end; }

codeunit 97610 "NMU Manual Layout"
{
    EventSubscriberInstance = Manual;
    var Log: Codeunit "NMU Log ML";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentReady', '', false, false)]
    local procedure OnReady(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    begin
        Log.Hit();
    end;
}

codeunit 97611 "NMU Static Layout"
{
    var Log: Codeunit "NMU Log SL";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentReady', '', false, false)]
    local procedure OnReady(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    begin
        Log.Hit();
    end;
}

codeunit 97612 "NMU Manual Caption"
{
    EventSubscriberInstance = Manual;
    var Log: Codeunit "NMU Log MC";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"UI Helper Triggers", 'CaptionClassTranslate', '', false, false)]
    local procedure OnTranslate(Language: Integer; CaptionExpr: Text[1024]; var Translation: Text[1024])
    begin
        Log.Hit();
    end;
}

codeunit 97613 "NMU Static Caption"
{
    var Log: Codeunit "NMU Log SC";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"UI Helper Triggers", 'CaptionClassTranslate', '', false, false)]
    local procedure OnTranslate(Language: Integer; CaptionExpr: Text[1024]; var Translation: Text[1024])
    begin
        Log.Hit();
    end;
}
