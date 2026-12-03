// Shapes both binaries answer.
codeunit 50161 "GZ Neighbor Tests"
{
    Subtype = Test;

    var
        H: Codeunit "GZ Neighbor Helper";
        InvalidData: Label 'error:DotNetInvoke:InvalidData len=%1', Locked = true;

    [Test]
    procedure MainKept_InStreamReadFrom_Valid()
    var
        Packed: Codeunit "Temp Blob";
        Led: Codeunit "Temp Blob";
    begin
        H.Member(100, false, Packed);
        H.LeadByte(Packed, Led);
        H.Check(H.Decompress(Led, 1, false), 'ok len=100');
    end;

    [Test]
    procedure MainKept_OutStreamHoldsBytes_Valid()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Member(100, false, Packed);
        H.Check(H.Decompress(Packed, 0, true), 'ok len=101');
    end;

    [Test]
    procedure MainKept_OutStreamHoldsBytes_NotGzip()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Pattern(100, Packed);
        H.Check(H.Decompress(Packed, 0, true), StrSubstNo(InvalidData, 1));
    end;

    [Test]
    procedure MainKept_MemberThenFourBytesOfMethod99()
    var
        Packed: Codeunit "Temp Blob";
        Tail: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
        Values: List of [Integer];
    begin
        H.Member(100, false, Packed);
        Values.Add(31);
        Values.Add(139);
        Values.Add(99);
        Values.Add(0);
        H.Bytes(Values, Tail);
        H.Join(Packed, Tail, Joined);
        H.Decompress(Joined, 0, false);
    end;

    [Test]
    procedure Changed_ValidMemberWithReservedFlag()
    var
        Packed: Codeunit "Temp Blob";
        Flagged: Codeunit "Temp Blob";
    begin
        H.Member(100, false, Packed);
        H.Patched(Packed, 4, 32, Flagged);
        H.Check(H.Decompress(Flagged, 0, false), StrSubstNo(InvalidData, 0));
    end;
}
