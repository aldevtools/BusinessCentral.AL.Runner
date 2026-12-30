codeunit 50100 "PT Log"
{
    SingleInstance = true;

    var
        Mode: Integer;
        DocType: Text;
        Kept: JsonToken;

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

    procedure Keep(Token: JsonToken)
    begin
        Kept := Token;
    end;

    procedure GetKept(): Text
    begin
        exit(Kept.AsValue().AsText());
    end;
}

report 50101 "PT Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l1.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }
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
            13:
                if ObjectPayload.Get('documenttype', Token) then
                    Log.Keep(Token);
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

    local procedure RunReport(How: Integer)
    var
        Log: Codeunit "PT Log";
        Sub: Codeunit "PT Sub";
    begin
        Log.Reset(1);
        BindSubscription(Sub);
        case How of
            1: Report.Run(50101, false);
            2: Report.RunModal(50101, false);
            3: Report.Execute(50101, '');
        end;
        UnbindSubscription(Sub);
        if Log.GetDocType() <> 'application/pdf' then
            Error('documenttype %1', Log.GetDocType());
    end;

    [Test] procedure P_Get_DocumentType() begin Save(1, 'text/xml'); end;
    [Test] procedure P_Get_Run() begin RunReport(1); end;
    [Test] procedure P_Get_RunModal() begin RunReport(2); end;
    [Test] procedure P_Get_Execute() begin RunReport(3); end;

    // The token is kept in a SingleInstance codeunit: the test that reads it later rests on the assumption too.
    [Test] procedure P_Kept_1_Filled() begin Save(13, ''); end;

    [Test]
    procedure P_Kept_2_ReadLater()
    var
        Log: Codeunit "PT Log";
    begin
        if Log.GetKept() <> 'text/xml' then
            Error('kept %1', Log.GetKept());
    end;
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
