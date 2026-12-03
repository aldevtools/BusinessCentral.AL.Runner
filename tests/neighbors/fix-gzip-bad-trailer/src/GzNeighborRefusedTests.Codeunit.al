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
}
