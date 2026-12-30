page 69855 "Pair Source Card"
{
    PageType = Card;
    SourceTable = "REC SetTable Pair Row";

    procedure TransferTo(var Destination: Record "REC SetTable Pair Row")
    begin
        Rec.Get(4, 'A', 'B', 3.5);
        Destination.TransferFields(Rec);
    end;

    procedure TransferPreviousTo(var Destination: Record "REC SetTable Pair Row")
    begin
        xRec.Get(4, 'A', 'B', 3.5);
        Destination.TransferFields(xRec);
    end;

    procedure TransferAssignedPreviousTo(var Destination: Record "REC SetTable Pair Row")
    var
        LocalRow: Record "REC SetTable Pair Row";
    begin
        xRec.Get(4, 'A', 'B', 3.5);
        LocalRow := xRec;
        Destination.TransferFields(LocalRow);
    end;
}
