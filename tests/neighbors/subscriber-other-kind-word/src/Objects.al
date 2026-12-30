// The id 53900 is shared by a codeunit, a report, a page and a table; the report "NB KW Twin" (53901) has the id of the
// codeunit "NB KW Other" and the name of the codeunit 53902.
codeunit 53900 "NB KW Pub"
{
    procedure Raise() Log: Text
    begin
        OnKwd(Log);
    end;

    procedure RaiseBusiness() Log: Text
    begin
        OnKwdBusiness(Log);
    end;

    procedure RaiseManual() Log: Text
    begin
        OnKwdManual(Log);
    end;

    [IntegrationEvent(false, false)]
    procedure OnKwd(var Log: Text) begin end;

    [BusinessEvent(false)]
    procedure OnKwdBusiness(var Log: Text) begin end;

    [IntegrationEvent(false, false)]
    procedure OnKwdManual(var Log: Text) begin end;
}

report 53900 "NB KW Rep"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    procedure Raise() Log: Text
    begin
        OnKwdRep(Log);
    end;

    [IntegrationEvent(false, false)]
    procedure OnKwdRep(var Log: Text) begin end;
}

table 53900 "NB KW Rec"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; Log; Text[250]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

page 53900 "NB KW Card"
{
    PageType = Card;
    SourceTable = "NB KW Rec";
    layout { area(Content) { field(Id; Rec.Id) { } } }
}

report 53901 "NB KW Twin"
{
    ProcessingOnly = true;
    UseRequestPage = false;
}

codeunit 53901 "NB KW Other"
{
    procedure Raise() Log: Text
    begin
        OnKwdTwin(Log);
    end;

    [IntegrationEvent(false, false)]
    procedure OnKwdTwin(var Log: Text) begin end;
}

codeunit 53902 "NB KW Twin"
{
    procedure Raise() Log: Text
    begin
        OnKwdTwin(Log);
    end;

    [IntegrationEvent(false, false)]
    procedure OnKwdTwin(var Log: Text) begin end;
}

codeunit 53903 "NB KW Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Report::"NB KW Rep", 'OnKwd', '', false, false)]
    local procedure CodeunitTypeReportWord(var Log: Text)
    begin
        Log += 'CodeunitTypeReportWord;';
    end;

    [EventSubscriber(ObjectType::Codeunit, Page::"NB KW Card", 'OnKwd', '', false, false)]
    local procedure CodeunitTypePageWord(var Log: Text)
    begin
        Log += 'CodeunitTypePageWord;';
    end;

    [EventSubscriber(ObjectType::Codeunit, Database::"NB KW Rec", 'OnKwd', '', false, false)]
    local procedure CodeunitTypeDatabaseWord(var Log: Text)
    begin
        Log += 'CodeunitTypeDatabaseWord;';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB KW Pub", 'OnKwd', '', false, false)]
    local procedure CodeunitTypeOwnWord(var Log: Text)
    begin
        Log += 'CodeunitTypeOwnWord;';
    end;

    [EventSubscriber(ObjectType::Codeunit, Report::"NB KW Rep", 'OnKwdBusiness', '', false, false)]
    local procedure CodeunitTypeReportWordBusiness(var Log: Text)
    begin
        Log += 'CodeunitTypeReportWordBusiness;';
    end;

    [EventSubscriber(ObjectType::Codeunit, Report::"NB KW Twin", 'OnKwdTwin', '', false, false)]
    local procedure CodeunitTypeTwinReportWord(var Log: Text)
    begin
        Log += 'CodeunitTypeTwinReportWord;';
    end;

    [EventSubscriber(ObjectType::Report, Codeunit::"NB KW Pub", 'OnKwdRep', '', false, false)]
    local procedure ReportTypeCodeunitWord(var Log: Text)
    begin
        Log += 'ReportTypeCodeunitWord;';
    end;

    [EventSubscriber(ObjectType::Report, Page::"NB KW Card", 'OnKwdRep', '', false, false)]
    local procedure ReportTypePageWord(var Log: Text)
    begin
        Log += 'ReportTypePageWord;';
    end;

    [EventSubscriber(ObjectType::Table, Codeunit::"NB KW Pub", 'OnBeforeInsertEvent', '', false, false)]
    local procedure TableTypeCodeunitWordInsert(var Rec: Record "NB KW Rec")
    begin
        Rec.Log := CopyStr(Rec.Log + 'TableTypeCodeunitWordInsert;', 1, MaxStrLen(Rec.Log));
    end;

    [EventSubscriber(ObjectType::Table, Report::"NB KW Rep", 'OnAfterValidateEvent', 'Txt', false, false)]
    local procedure TableTypeReportWordValidate(var Rec: Record "NB KW Rec")
    begin
        Rec.Log := CopyStr(Rec.Log + 'TableTypeReportWordValidate;', 1, MaxStrLen(Rec.Log));
    end;

    [EventSubscriber(ObjectType::Page, Codeunit::"NB KW Pub", 'OnOpenPageEvent', '', false, false)]
    local procedure PageTypeCodeunitWordOpen(var Rec: Record "NB KW Rec")
    begin
        Rec.Init();
        Rec.Id := 77;
        Rec.Insert();
    end;
}

codeunit 53904 "NB KW Manual"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Report::"NB KW Rep", 'OnKwdManual', '', false, false)]
    local procedure ManualReportWord(var Log: Text)
    begin
        Log += 'ManualReportWord;';
    end;
}

query 53900 "NB KW Query"
{
    elements { dataitem(R; "NB KW Rec") { column(Id; Id) { } } }
}

codeunit 53905 "NB KW Not Measured"
{
    // Query:: is not among the measured words.
    [EventSubscriber(ObjectType::Codeunit, Query::"NB KW Query", 'OnKwdBusiness', '', false, false)]
    local procedure CodeunitTypeQueryWord(var Log: Text)
    begin
        Log += 'CodeunitTypeQueryWord;';
    end;
}
