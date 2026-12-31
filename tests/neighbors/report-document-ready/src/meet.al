// A raising OnPostReport in a save with a subscriber of the event that the test codeunit does not name.
// A subscriber to ReportManagement got the document before the error, with or without Success, so the stream holds what
// that delivery wrote (corpus PR 3091). With only a platform subscriber nothing was delivered at that point, and the
// stream content after the error has no cell, so the save is refused (main's answer).
codeunit 50139 "P Meet Platform Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentReady', '', false, false)]
    local procedure Ready(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    begin
    end;
}

codeunit 50135 "P Meet Quiet Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentReady', '', false, false)]
    local procedure Ready(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    begin
    end;
}

codeunit 50136 "P Meet Success Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentReady', '', false, false)]
    local procedure Ready(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    begin
        TargetStream.WriteText('SUB');
        Success := true;
    end;
}

codeunit 50137 "P Meet Binder"
{
    var
        Quiet: Codeunit "P Meet Quiet Sub";
        Succeeds: Codeunit "P Meet Success Sub";
        Platform: Codeunit "P Meet Platform Sub";

    procedure Bind(Which: Integer)
    begin
        case Which of
            1:
                BindSubscription(Quiet);
            2:
                BindSubscription(Succeeds);
            3:
                BindSubscription(Platform);
        end;
    end;
}

codeunit 50138 "P Meet Tests"
{
    Subtype = Test;

    [Test]
    procedure M_BoundOnly_PostError_Quiet()
    begin
        Save(1, '<?xml');
    end;

    [Test]
    procedure M_BoundOnly_PostError_Success()
    begin
        Save(2, 'SUB');
    end;

    [Test]
    procedure M_BoundOnly_PostError_Platform()
    begin
        Save(3, '');
    end;

    local procedure Save(Which: Integer; Output: Text)
    var
        Binder: Codeunit "P Meet Binder";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        T: Text;
    begin
        Binder.Bind(Which);
        ClearLastError();
        TempBlob.CreateOutStream(O);
        if Report.SaveAs(50122, '', ReportFormat::Xml, O) then
            Error('answer');
        if GetLastErrorText() <> 'POSTERR' then
            Error('error %1', GetLastErrorText());
        TempBlob.CreateInStream(I);
        I.ReadText(T);
        // The Xml starts with a byte order mark, so its first line is matched by what it contains.
        if ((Output = '') and (T <> '')) or ((Output <> '') and (StrPos(T, Output) = 0)) then
            Error('output %1', T);
    end;
}
