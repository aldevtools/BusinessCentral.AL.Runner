codeunit 78701 "RE Subscribers"
{
    var
        Log: Codeunit "RE Log";

    [EventSubscriber(ObjectType::Page, Page::"RE List None", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure ListNone(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE List Empty", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure ListEmpty(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Card None", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure CardNone(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Card Empty", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure CardEmpty(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Worksheet None", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure WorksheetNone(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Worksheet Empty", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure WorksheetEmpty(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Lines None", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure LinesNone(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Lines Empty", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure LinesEmpty(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE List Auto And Manual", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure ListAutoAndManual(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE List Both Events", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure ListBothRecord(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE List Both Events", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure ListBothCurrent(var Rec: Record "RE Row")
    begin
        Log.Add('C' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE List Both Curr Empty", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure ListBothCurrEmptyRecord(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE List Both Curr Empty", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure ListBothCurrEmptyCurrent(var Rec: Record "RE Row")
    begin
        Log.Add('C' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Card Both Events", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure CardBothRecord(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Card Both Events", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure CardBothCurrent(var Rec: Record "RE Row")
    begin
        Log.Add('C' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Confirmation", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure Confirmation(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Headline", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure Headline(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE XRec None", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure XRecNone(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE XRec Empty", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure XRecEmpty(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Or Group None", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure OrGroupNone(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Or Group Empty", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure OrGroupEmpty(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Column None", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure ColumnNone(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Column Empty", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure ColumnEmpty(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Caption None", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure CaptionNone(var Rec: Record "RE Caption Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Caption Empty", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure CaptionEmpty(var Rec: Record "RE Caption Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Lookup Host None", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure LookupHostNone(var Rec: Record "RE Host")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Lookup Host Empty", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure LookupHostEmpty(var Rec: Record "RE Host")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Own Lines None", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure OwnLinesNone(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Own Lines Empty", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure OwnLinesEmpty(var Rec: Record "RE Row")
    begin
        Log.Add('G' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Chart None", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure ChartNone(var Rec: Record "RE Row")
    begin
        Log.Add('K' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE Chart Empty", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure ChartEmpty(var Rec: Record "RE Row")
    begin
        Log.Add('K' + Rec."No.");
    end;
}

codeunit 78702 "RE Manual Subscribers"
{
    EventSubscriberInstance = Manual;

    var
        Log: Codeunit "RE Log";

    [EventSubscriber(ObjectType::Page, Page::"RE List Manual", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure ListManual(var Rec: Record "RE Row")
    begin
        Log.Add('M' + Rec."No.");
    end;

    [EventSubscriber(ObjectType::Page, Page::"RE List Auto And Manual", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure ListAutoAndManual(var Rec: Record "RE Row")
    begin
        Log.Add('M' + Rec."No.");
    end;
}
