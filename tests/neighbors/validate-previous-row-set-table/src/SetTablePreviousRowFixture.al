// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/recordref/recordref-settable-method
// Scope: in-scope (Cloud-compatible)
// local object: the table's field trigger and its by-value Rec and xRec arguments are the behavior under test.

table 69853 "REC SetTable Previous Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Marker; Integer)
        {
            trigger OnValidate()
            begin
                VerifyPrevious(Rec, xRec);
            end;
        }
        field(3; "Group Code"; Code[10]) { }
        field(4; "Batch Code"; Code[10]) { }
        field(5; Amount; Decimal)
        {
            trigger OnValidate()
            begin
                VerifyCurrent(Rec, xRec);
            end;
        }
        field(6; Token; Code[20])
        {
            trigger OnValidate()
            begin
                VerifyCode(Rec, xRec);
            end;
        }
        field(7; Tag; Code[10])
        {
            trigger OnValidate()
            begin
                VerifyCode(Rec, xRec);
            end;
        }
    }

    keys
    {
        key(PK; Id, "Group Code", "Batch Code") { Clustered = true; }
    }

    procedure VerifyCode(Current: Record "REC SetTable Previous Row"; Previous: Record "REC SetTable Previous Row")
    var
        Ref: RecordRef;
        Relay: Codeunit "REC SetTable Relay";
        Actual: Code[20];
        Id: Integer;
        Marker: Integer;
        Amount: Decimal;
        View: Text;
        GroupValue: Code[10];
        BatchValue: Code[10];
        Fresh: Record "REC SetTable Previous Row";
    begin
        if Current.Tag <> Previous.Tag then begin
            if (Previous.Tag <> 'OLD') or (Current.Tag <> 'NEW') then
                Error('Expected distinct short codes.');
        end else
            if (Previous.Token <> 'OLD') or (Current.Token <> 'NEW') then
                Error('Expected distinct old and new values.');
        Ref.GetTable(Previous);
        Relay.ReadThroughEvent(Ref, Id, Marker, View, Amount, Actual, GroupValue, BatchValue);
        if (GroupValue <> Previous."Group Code") or (BatchValue <> Previous."Batch Code") then
            Error('SetTable changed the Group Code or Batch Code of the key.');
        if (Id <> Previous.Id) or (Actual <> 'OLD') then
            Error('Expected the previous code and key.');
        if View <> Fresh.GetView(false) then
            Error('Expected a fresh view after Code validation.');
        if Current.Tag <> Previous.Tag then
            Relay.RecordCopy('Tag=' + Actual)
        else
            Relay.RecordCopy('Token=' + Actual);
    end;

    local procedure VerifyPrevious(Current: Record "REC SetTable Previous Row"; Previous: Record "REC SetTable Previous Row")
    var
        Ref: RecordRef;
        Relay: Codeunit "REC SetTable Relay";
        ObservedId: Integer;
        Observed: Integer;
        ObservedView: Text;
        ObservedAmount: Decimal;
        ObservedToken: Code[20];
        GroupValue: Code[10];
        BatchValue: Code[10];
        Fresh: Record "REC SetTable Previous Row";
    begin
        if Current.Marker = Previous.Marker then
            Error('Expected validation to change the value.');
        if Previous.GetView(false) <> Fresh.GetView(false) then
            Error('A by-value previous row must have a fresh view.');
        Ref.GetTable(Previous);
        Relay.ReadThroughEvent(Ref, ObservedId, Observed, ObservedView, ObservedAmount, ObservedToken, GroupValue, BatchValue);
        if (GroupValue <> Previous."Group Code") or (BatchValue <> Previous."Batch Code") then
            Error('SetTable changed the Group Code or Batch Code of the key.');
        if (ObservedId <> Previous.Id) or (Observed <> Previous.Marker) then
            Error('Expected the transferred record to preserve the previous field values.');
        if ObservedView <> Previous.GetView(false) then
            Error('Expected the transferred record to preserve its view. Actual %1, expected %2.', ObservedView, Previous.GetView(false));
        Relay.RecordCopy('Marker=' + Format(Observed));
    end;

    local procedure VerifyCurrent(Current: Record "REC SetTable Previous Row"; Previous: Record "REC SetTable Previous Row")
    var
        Ref: RecordRef;
        Relay: Codeunit "REC SetTable Relay";
        ObservedId: Integer;
        ObservedMarker: Integer;
        ObservedView: Text;
        ObservedAmount: Decimal;
        ObservedToken: Code[20];
        GroupValue: Code[10];
        BatchValue: Code[10];
        Fresh: Record "REC SetTable Previous Row";
    begin
        if Current.Amount = Previous.Amount then
            Error('Expected validation to change the value.');
        if Current.GetView(false) <> Fresh.GetView(false) then
            Error('A by-value current row must have a fresh view.');
        Ref.GetTable(Current);
        Relay.ReadThroughEvent(Ref, ObservedId, ObservedMarker, ObservedView, ObservedAmount, ObservedToken, GroupValue, BatchValue);
        if (GroupValue <> Current."Group Code") or (BatchValue <> Current."Batch Code") then
            Error('SetTable changed the Group Code or Batch Code of the key.');
        if (ObservedId <> Current.Id) or (ObservedAmount <> Current.Amount) then
            Error('Expected SetTable to preserve the validated amount and current key.');
        if ObservedView <> Fresh.GetView(false) then
            Error('Expected SetTable to preserve the current copy''s fresh view.');
        Relay.RecordCopy('Amount=' + Format(ObservedAmount, 0, 9));
    end;
}
