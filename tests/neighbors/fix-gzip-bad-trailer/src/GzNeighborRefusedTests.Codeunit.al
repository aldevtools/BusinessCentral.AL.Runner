// Shapes head refuses (a refused test flags the tests after it in its codeunit).
codeunit 50162 "GZ Neighbor Refused Tests"
{
    Subtype = Test;

    var
        H: Codeunit "GZ Neighbor Helper";

    [Test]
    procedure Refused_LargeMemberWithNameField_Crc0()
    var
        Packed: Codeunit "Temp Blob";
        Named: Codeunit "Temp Blob";
    begin
        H.Member(131073, true, Packed);
        H.WithName(Packed, Named);
        H.Decompress(Named, 0, false);
    end;

    [Test]
    procedure Refused_LargeSecondMemberCrc0()
    var
        Good: Codeunit "Temp Blob";
        Big: Codeunit "Temp Blob";
        Bad: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
    begin
        H.Member(13, false, Good);
        H.NoiseMember(200000, Big);
        H.Crc0(Big, Bad);
        H.Join(Good, Bad, Joined);
        H.Decompress(Joined, 0, false);
    end;

    [Test]
    procedure Refused_CopyTo1000_Valid()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Member(100, false, Packed);
        H.CopyTo(Packed, 1000);
    end;

    [Test]
    procedure Refused_ShortFlags60()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Hex4(31, 139, 8, 96, 4, Packed);
        H.Decompress(Packed, 0, false);
    end;

    [Test]
    procedure Refused_MemberFlags60_Crc0()
    var
        Packed: Codeunit "Temp Blob";
        Flagged: Codeunit "Temp Blob";
    begin
        H.Member(100, true, Packed);
        H.Patched(Packed, 4, 96, Flagged);
        H.Decompress(Flagged, 0, false);
    end;

    [Test]
    procedure Refused_Flags60ThenTailMethod99()
    var
        Packed: Codeunit "Temp Blob";
        Tail: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
    begin
        H.EmptyMember(96, false, Packed);
        H.Hex4(31, 139, 99, 0, 4, Tail);
        H.Join(Packed, Tail, Joined);
        H.Decompress(Joined, 0, false);
    end;

    [Test]
    procedure Refused_MemberFlags60ThenMemberFlagsE0()
    var
        Good: Codeunit "Temp Blob";
        Flagged: Codeunit "Temp Blob";
        Second: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
    begin
        H.Member(13, false, Good);
        H.Patched(Good, 4, 96, Flagged);
        H.EmptyMember(224, false, Second);
        H.Join(Flagged, Second, Joined);
        H.Decompress(Joined, 0, false);
    end;
}
