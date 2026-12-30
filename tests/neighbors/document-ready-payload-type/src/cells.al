codeunit 50100 "PT Log"
{
    SingleInstance = true;

    var
        Mode: Integer;
        DocType: Text;

    procedure Reset(NewMode: Integer)
    begin
        Mode := NewMode;
        DocType := '';
    end;

    procedure GetMode(): Integer
    begin
        exit(Mode);
    end;

    procedure SetDocType(NewDocType: Text)
    begin
        DocType := NewDocType;
    end;

    procedure GetDocType(): Text
    begin
        exit(DocType);
    end;
}

report 50100 "PT No Layout"
{
    UsageCategory = None;
    UseRequestPage = false;
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }
}

codeunit 50101 "PT Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentReady', '', false, false)]
    local procedure Ready(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    var
        Log: Codeunit "PT Log";
        Other: JsonObject;
        Token: JsonToken;
        T: Text;
    begin
        case Log.GetMode() of
            1:
                if ObjectPayload.Get('documenttype', Token) then
                    Log.SetDocType(Token.AsValue().AsText());
            2:
                if ObjectPayload.Contains('documenttype') then
                    Log.SetDocType('contains');
            3:
                if ObjectPayload.Get('DocumentType', Token) then
                    Log.SetDocType('got');
            4:
                if ObjectPayload.Get('reportrequest', Token) then
                    Log.SetDocType('got');
            5:
                if ObjectPayload.Contains('reportrequest') then
                    Log.SetDocType('contains');
            6:
                Log.SetDocType(Format(ObjectPayload.Keys().Count()));
            7:
                Log.SetDocType(Format(ObjectPayload.Values().Count()));
            8:
                ObjectPayload.WriteTo(T);
            9:
                Token := ObjectPayload.AsToken();
            10:
                Log.SetDocType(ObjectPayload.GetText('documenttype'));
            11:
                Other.Add('payload', ObjectPayload);
            12:
                if ObjectPayload.SelectToken('documenttype', Token) then
                    Log.SetDocType('got');
        end;
    end;
}

codeunit 50102 "PT Tests"
{
    Subtype = Test;

    local procedure Save(Mode: Integer; Expected: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        Log: Codeunit "PT Log";
        Sub: Codeunit "PT Sub";
        O: OutStream;
    begin
        Log.Reset(Mode);
        BindSubscription(Sub);
        TempBlob.CreateOutStream(O);
        Report.SaveAs(50100, '', ReportFormat::Xml, O);
        UnbindSubscription(Sub);
        if Log.GetDocType() <> Expected then
            Error('documenttype %1', Log.GetDocType());
    end;

    [Test] procedure P_Get_DocumentType() begin Save(1, 'text/xml'); end;
    [Test] procedure R_Contains_DocumentType() begin Save(2, 'contains'); end;
    [Test] procedure R_Get_OtherCase() begin Save(3, ''); end;
    [Test] procedure R_Get_OtherKey() begin Save(4, ''); end;
    [Test] procedure R_Contains_OtherKey() begin Save(5, ''); end;
    [Test] procedure R_Keys() begin Save(6, '1'); end;
    [Test] procedure R_Values() begin Save(7, '1'); end;
    [Test] procedure R_WriteTo() begin Save(8, ''); end;
    [Test] procedure R_AsToken() begin Save(9, ''); end;
    [Test] procedure R_GetText() begin Save(10, 'text/xml'); end;
    [Test] procedure R_AddToObject() begin Save(11, ''); end;
    [Test] procedure R_SelectToken() begin Save(12, 'got'); end;
}

codeunit 50103 "PT Platform Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentReady', '', false, false)]
    local procedure Ready(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    var
        Token: JsonToken;
    begin
        if ObjectPayload.Get('documenttype', Token) then;
    end;
}

codeunit 50104 "PT Platform Tests"
{
    Subtype = Test;

    [Test]
    procedure R_PlatformSubscriberOnly()
    var
        TempBlob: Codeunit "Temp Blob";
        Sub: Codeunit "PT Platform Sub";
        O: OutStream;
    begin
        BindSubscription(Sub);
        TempBlob.CreateOutStream(O);
        Report.SaveAs(50100, '', ReportFormat::Xml, O);
        UnbindSubscription(Sub);
    end;
}
