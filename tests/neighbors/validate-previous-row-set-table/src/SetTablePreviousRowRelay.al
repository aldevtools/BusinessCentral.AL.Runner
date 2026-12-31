// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/recordref/recordref-settable-method
// Scope: in-scope (Cloud-compatible)
// local object: the publisher carries a var RecordRef from the table procedure to the subscriber.

codeunit 69854 "REC SetTable Relay"
{
    SingleInstance = true;

    var
        Completed: Text;

    procedure ResetObservations()
    begin
        Completed := '';
    end;

    procedure RecordCopy(Value: Text)
    begin
        Completed += Value;
    end;

    procedure Expect(Expected: Text)
    begin
        if Completed <> Expected then
            Error('Expected completed SetTable observations [%1], got [%2].', Expected, Completed);
    end;

    procedure ReadThroughEvent(Ref: RecordRef; var ObservedId: Integer; var Observed: Integer; var ObservedView: Text; var ObservedAmount: Decimal; var ObservedToken: Code[20]; var GroupValue: Code[10]; var BatchValue: Code[10])
    begin
        OnReadReference(Ref, ObservedId, Observed, ObservedView, ObservedAmount, ObservedToken, GroupValue, BatchValue);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnReadReference(var Ref: RecordRef; var ObservedId: Integer; var Observed: Integer; var ObservedView: Text; var ObservedAmount: Decimal; var ObservedToken: Code[20]; var GroupValue: Code[10]; var BatchValue: Code[10])
    begin
    end;

    procedure ReadPair(Ref: RecordRef; Side: Text)
    var
        Image: Text;
    begin
        OnReadPair(Ref, Image);
        RecordCopy(Side + '=' + Image + ';');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnReadPair(var Ref: RecordRef; var Image: Text)
    begin
    end;
}
