// A raising OnPostReport in a save with a subscriber of the event that the test codeunit does not name.
// The subscriber that set Success got the document before the error (corpus PR 3091). Without Success the stream
// content after the error has no cell, so the save is refused.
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

    procedure Bind(WithSuccess: Boolean)
    begin
        if WithSuccess then
            BindSubscription(Succeeds)
        else
            BindSubscription(Quiet);
    end;
}

codeunit 50138 "P Meet Tests"
{
    Subtype = Test;

    [Test]
    procedure M_BoundOnly_PostError_Quiet()
    begin
        Save(false, '');
    end;

    [Test]
    procedure M_BoundOnly_PostError_Success()
    begin
        Save(true, 'SUB');
    end;

    local procedure Save(WithSuccess: Boolean; Output: Text)
    var
        Binder: Codeunit "P Meet Binder";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        T: Text;
    begin
        Binder.Bind(WithSuccess);
        ClearLastError();
        TempBlob.CreateOutStream(O);
        if Report.SaveAs(50122, '', ReportFormat::Xml, O) then
            Error('answer');
        if GetLastErrorText() <> 'POSTERR' then
            Error('error %1', GetLastErrorText());
        TempBlob.CreateInStream(I);
        I.ReadText(T);
        if T <> Output then
            Error('output %1', T);
    end;
}
