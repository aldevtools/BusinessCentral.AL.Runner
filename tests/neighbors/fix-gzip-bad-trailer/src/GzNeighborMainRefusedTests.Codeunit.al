// Shapes main refuses and head answers (a refused test flags the tests after it in its codeunit).
codeunit 50163 "GZ Neighbor Main Refused Tests"
{
    Subtype = Test;

    var
        H: Codeunit "GZ Neighbor Helper";
        InvalidData: Label 'error:DotNetInvoke:InvalidData len=%1', Locked = true;

    [Test]
    procedure Pinned_Size131073_Crc0_KeepsFirstCall()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Member(131073, true, Packed);
        H.Check(H.Decompress(Packed, 0, false), StrSubstNo(InvalidData, 131072));
    end;

    [Test]
    procedure Composed_InStreamReadFrom_Size131073_Crc0()
    var
        Packed: Codeunit "Temp Blob";
        Led: Codeunit "Temp Blob";
    begin
        H.Member(131073, true, Packed);
        H.LeadByte(Packed, Led);
        H.Check(H.Decompress(Led, 1, false), StrSubstNo(InvalidData, 131072));
    end;

    [Test]
    procedure Composed_OutStreamHoldsBytes_Size131073_Crc0()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Member(131073, true, Packed);
        H.Check(H.Decompress(Packed, 0, true), StrSubstNo(InvalidData, 131073));
    end;

    [Test]
    procedure Changed_ReservedBlockTypeNotLast()
    var
        Packed: Codeunit "Temp Blob";
        Values: List of [Integer];
        i: Integer;
    begin
        Values.Add(31);
        Values.Add(139);
        Values.Add(8);
        for i := 1 to 6 do
            Values.Add(0);
        Values.Add(3);
        for i := 1 to 20 do
            Values.Add(254);
        H.Bytes(Values, Packed);
        H.Check(H.Decompress(Packed, 0, false), StrSubstNo(InvalidData, 0));
    end;

    [Test]
    procedure Assumed_CopyTo4096_Size81920_Crc0()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Member(81920, true, Packed);
        H.Check(H.CopyTo(Packed, 4096), StrSubstNo(InvalidData, 77824));
    end;

    [Test]
    procedure Assumed_CopyTo81920_Valid()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Member(100, false, Packed);
        H.Check(H.CopyTo(Packed, 81920), 'ok len=100');
    end;
}
