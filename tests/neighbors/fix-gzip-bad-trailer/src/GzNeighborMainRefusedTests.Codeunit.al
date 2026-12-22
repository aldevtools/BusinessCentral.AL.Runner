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

    [Test]
    procedure Assumed_ThirdMemberCrc0()
    var
        Good: Codeunit "Temp Blob";
        Bad: Codeunit "Temp Blob";
        Two: Codeunit "Temp Blob";
        Three: Codeunit "Temp Blob";
    begin
        H.Member(13, false, Good);
        H.Member(13, true, Bad);
        H.Join(Good, Good, Two);
        H.Join(Two, Bad, Three);
        H.Check(H.Decompress(Three, 0, false), StrSubstNo(InvalidData, 26));
    end;

    [Test]
    procedure Assumed_Short4141()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Hex4(65, 65, 0, 0, 2, Packed);
        H.Check(H.Decompress(Packed, 0, false), StrSubstNo(InvalidData, 0));
    end;

    [Test]
    procedure Assumed_ShortFlags40()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Hex4(31, 139, 8, 64, 4, Packed);
        H.Check(H.Decompress(Packed, 0, false), StrSubstNo(InvalidData, 0));
    end;

    [Test]
    procedure Assumed_ShortHeaderPrefixFhcrc()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Hex4(31, 139, 8, 2, 4, Packed);
        H.Check(H.Decompress(Packed, 0, false), 'ok len=0');
    end;

    [Test]
    procedure Assumed_BigThenSecondMemberBlockFF()
    var
        Big: Codeunit "Temp Blob";
        Bad: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
        Values: List of [Integer];
        i: Integer;
    begin
        H.NoiseMember(200000, Big);
        Values.Add(31);
        Values.Add(139);
        Values.Add(8);
        for i := 1 to 7 do
            Values.Add(0);
        Values.Add(255);
        H.Bytes(Values, Bad);
        H.Join(Big, Bad, Joined);
        H.Check(H.Decompress(Joined, 0, false), StrSubstNo(InvalidData, 200000));
    end;

    [Test]
    procedure Assumed_CopyTo4096_Size262144_Crc0()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Member(262144, true, Packed);
        H.Check(H.CopyTo(Packed, 4096), StrSubstNo(InvalidData, 258048));
    end;

    [Test]
    procedure Assumed_CopyTo4096_Size1MB_Crc0()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Member(1048576, true, Packed);
        H.Check(H.CopyTo(Packed, 4096), StrSubstNo(InvalidData, 1046752));
    end;

    [Test]
    procedure Assumed_ShortOneByte00()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Hex4(0, 0, 0, 0, 1, Packed);
        H.Check(H.Decompress(Packed, 0, false), 'ok len=0');
    end;

    [Test]
    procedure Assumed_Short1F8B07()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Hex4(31, 139, 7, 0, 3, Packed);
        H.Check(H.Decompress(Packed, 0, false), 'ok len=0');
    end;

    [Test]
    procedure Assumed_ShortMethod7()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Hex4(31, 139, 7, 0, 4, Packed);
        H.Check(H.Decompress(Packed, 0, false), StrSubstNo(InvalidData, 0));
    end;
}
