// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/recordref/recordref-settable-method
// Scope: in-scope (Cloud-compatible)
// local object: the subscriber must call SetTable with the same typed Record to observe the copy.

codeunit 69856 "REC SetTable Reader"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"REC SetTable Relay", 'OnReadReference', '', false, false)]
    local procedure ReadReference(var Ref: RecordRef; var ObservedId: Integer; var Observed: Integer; var ObservedView: Text; var ObservedAmount: Decimal; var ObservedToken: Code[20]; var GroupValue: Code[10]; var BatchValue: Code[10])
    var
        CopyRow: Record "REC SetTable Previous Row";
    begin
        Ref.SetTable(CopyRow);
        GroupValue := CopyRow."Group Code";
        BatchValue := CopyRow."Batch Code";
        ObservedId := CopyRow.Id;
        Observed := CopyRow.Marker;
        ObservedAmount := CopyRow.Amount;
        if CopyRow.Tag <> '' then
            ObservedToken := CopyRow.Tag
        else
            ObservedToken := CopyRow.Token;
        ObservedView := CopyRow.GetView(false);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"REC SetTable Relay", 'OnReadPair', '', false, false)]
    local procedure ReadPair(var Ref: RecordRef; var Image: Text)
    var
        CopyRow: Record "REC SetTable Pair Row";
        Fresh: Record "REC SetTable Pair Row";
    begin
        Ref.SetTable(CopyRow);
        if CopyRow.GetView(false) <> Fresh.GetView(false) then
            Error('Expected a fresh default view on the transferred row.');
        CopyRow.FilterGroup(2);
        if CopyRow.GetFilters() <> '' then
            Error('Expected no transferred group-two filters.');
        Image := Format(CopyRow.Id) + '/' + CopyRow.GroupKey + '/' + CopyRow.BatchKey + '/' + Format(CopyRow.PriceKey, 0, 9) +
            '/' + Format(CopyRow.Units) + '/' + Format(CopyRow.Amount, 0, 9) + '/' + CopyRow.ShortValue + '/' + CopyRow.MediumValue +
            '/' + CopyRow.LongValue + '/' + Format(CopyRow.SequenceNo) + '/' + Format(CopyRow.LocalUnits) + '/' + Format(CopyRow.LocalAmount, 0, 9) + '/' + CopyRow.LocalCode;
    end;
}
