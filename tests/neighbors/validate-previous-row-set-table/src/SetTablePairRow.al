// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/recordref/recordref-settable-method
// Scope: in-scope (Cloud-compatible)
// local object: the key, type widths and visibility of the procedure called by OnValidate are the variables measured.

table 69857 "REC SetTable Pair Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer)
        {
            trigger OnValidate()
            begin
                VerifyLocal(Rec, xRec);
            end;
        }
        field(2; GroupKey; Code[10])
        {
            trigger OnValidate()
            begin
                VerifyLocal(Rec, xRec);
            end;
        }
        field(3; BatchKey; Code[10])
        {
            trigger OnValidate()
            begin
                VerifyGlobal(Rec, xRec);
            end;
        }
        field(4; PriceKey; Decimal)
        {
            trigger OnValidate()
            begin
                VerifyLocal(Rec, xRec);
            end;
        }
        field(5; Units; Integer)
        {
            trigger OnValidate()
            begin
                VerifyGlobal(Rec, xRec);
            end;
        }
        field(6; Amount; Decimal)
        {
            trigger OnValidate()
            begin
                VerifyGlobal(Rec, xRec);
            end;
        }
        field(7; ShortValue; Code[1])
        {
            trigger OnValidate()
            begin
                VerifyGlobal(Rec, xRec);
            end;
        }
        field(8; MediumValue; Code[30])
        {
            trigger OnValidate()
            begin
                VerifyGlobal(Rec, xRec);
            end;
        }
        field(9; LongValue; Code[50])
        {
            trigger OnValidate()
            begin
                VerifyGlobal(Rec, xRec);
            end;
        }
        field(10; SequenceNo; Integer) { }
        field(11; LocalUnits; Integer)
        {
            trigger OnValidate()
            begin
                VerifyLocal(Rec, xRec);
            end;
        }
        field(12; LocalAmount; Decimal)
        {
            trigger OnValidate()
            begin
                VerifyLocal(Rec, xRec);
            end;
        }
        field(13; LocalCode; Code[10])
        {
            trigger OnValidate()
            begin
                VerifyLocal(Rec, xRec);
            end;
        }

    }

    keys
    {
        key(PK; Id, GroupKey, BatchKey, PriceKey) { Clustered = true; }
    }

    local procedure VerifyLocal(Current: Record "REC SetTable Pair Row"; Previous: Record "REC SetTable Pair Row")
    var
        Ref: RecordRef;
        Relay: Codeunit "REC SetTable Relay";
    begin
        Ref.GetTable(Current);
        Relay.ReadPair(Ref, 'Rec');
        Ref.GetTable(Previous);
        Relay.ReadPair(Ref, 'xRec');
    end;

    procedure VerifyGlobal(Current: Record "REC SetTable Pair Row"; Previous: Record "REC SetTable Pair Row")
    var
        Ref: RecordRef;
        Relay: Codeunit "REC SetTable Relay";
    begin
        Ref.GetTable(Current);
        Relay.ReadPair(Ref, 'Rec');
        Ref.GetTable(Previous);
        Relay.ReadPair(Ref, 'xRec');
    end;
}
