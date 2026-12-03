// Shapes both binaries answer.
codeunit 50161 "GZ Neighbor Tests"
{
    Subtype = Test;

    var
        H: Codeunit "GZ Neighbor Helper";
        InvalidData: Label 'error:DotNetInvoke:InvalidData len=%1', Locked = true;

    // First in the codeunit: main answers both, and no shape main refuses runs before them.
    [Test]
    procedure MainKept_TwoFieldsHeaderCrc1234()
    var
        Packed: Codeunit "Temp Blob";
    begin
        TwoFieldsCrc1234(Packed);
        H.Check(H.Decompress(Packed, 0, false), 'ok len=0');
    end;

    [Test]
    procedure MainKept_MemberThenTailMethod5()
    var
        Good: Codeunit "Temp Blob";
        Tail: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
    begin
        H.Member(13, false, Good);
        H.Hex4(31, 139, 5, 0, 4, Tail);
        H.Join(Good, Tail, Joined);
        H.Check(H.Decompress(Joined, 0, false), 'ok len=13');
    end;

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
    procedure Changed_MemberThenFourBytesOfMethod99()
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
        H.Check(H.Decompress(Joined, 0, false), StrSubstNo(InvalidData, 100));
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

    [Test]
    procedure MainKept_NotGzip200000()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Pattern(200000, Packed);
        H.Check(H.Decompress(Packed, 0, false), StrSubstNo(InvalidData, 0));
    end;

    [Test]
    procedure MainKept_MemberThenHeaderPrefix()
    var
        Packed: Codeunit "Temp Blob";
        Tail: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
    begin
        H.Member(100, false, Packed);
        H.Hex4(31, 139, 8, 0, 4, Tail);
        H.Join(Packed, Tail, Joined);
        H.Check(H.Decompress(Joined, 0, false), 'ok len=100');
    end;

    [Test]
    procedure Changed_BigMemberWithReservedFlag20()
    var
        Packed: Codeunit "Temp Blob";
        Flagged: Codeunit "Temp Blob";
    begin
        H.NoiseMember(200000, Packed);
        H.Patched(Packed, 4, 32, Flagged);
        H.Check(H.Decompress(Flagged, 0, false), StrSubstNo(InvalidData, 0));
    end;

    [Test]
    procedure Changed_BigMemberWithReservedFlagE0()
    var
        Packed: Codeunit "Temp Blob";
        Flagged: Codeunit "Temp Blob";
    begin
        H.NoiseMember(200000, Packed);
        H.Patched(Packed, 4, 224, Flagged);
        H.Check(H.Decompress(Flagged, 0, false), StrSubstNo(InvalidData, 0));
    end;

    [Test]
    procedure Changed_SecondMemberFlagsE0()
    var
        Good: Codeunit "Temp Blob";
        Bad: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
    begin
        H.Member(13, false, Good);
        H.EmptyMember(224, false, Bad);
        H.Join(Good, Bad, Joined);
        H.Check(H.Decompress(Joined, 0, false), StrSubstNo(InvalidData, 13));
    end;

    [Test]
    procedure Changed_SecondMemberHeaderCrc0()
    var
        Good: Codeunit "Temp Blob";
        Bad: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
    begin
        H.Member(13, false, Good);
        H.EmptyMember(2, true, Bad);
        H.Join(Good, Bad, Joined);
        H.Check(H.Decompress(Joined, 0, false), StrSubstNo(InvalidData, 13));
    end;

    [Test]
    procedure Changed_ThirdMemberFlagsE0()
    var
        Good: Codeunit "Temp Blob";
        Bad: Codeunit "Temp Blob";
        Two: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
    begin
        H.Member(13, false, Good);
        H.EmptyMember(224, false, Bad);
        H.Join(Good, Good, Two);
        H.Join(Two, Bad, Joined);
        H.Check(H.Decompress(Joined, 0, false), StrSubstNo(InvalidData, 26));
    end;

    [Test]
    procedure Changed_BigThenSecondMemberFlagsE0()
    var
        Big: Codeunit "Temp Blob";
        Bad: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
    begin
        H.NoiseMember(200000, Big);
        H.EmptyMember(224, false, Bad);
        H.Join(Big, Bad, Joined);
        H.Check(H.Decompress(Joined, 0, false), StrSubstNo(InvalidData, 200000));
    end;

    [Test]
    procedure Changed_MemberFlags60()
    var
        Packed: Codeunit "Temp Blob";
        Flagged: Codeunit "Temp Blob";
    begin
        H.Member(100, false, Packed);
        H.Patched(Packed, 4, 96, Flagged);
        H.Check(H.Decompress(Flagged, 0, false), StrSubstNo(InvalidData, 0));
    end;

    [Test]
    procedure Changed_MemberFlags24()
    var
        Packed: Codeunit "Temp Blob";
        Flagged: Codeunit "Temp Blob";
    begin
        H.EmptyMember(36, false, Packed);
        H.Patched(Packed, 11, 0, Flagged);
        H.Check(H.Decompress(Flagged, 0, false), StrSubstNo(InvalidData, 0));
    end;

    [Test]
    procedure Changed_MemberHeaderCrc1234()
    var
        Packed: Codeunit "Temp Blob";
        A: Codeunit "Temp Blob";
        B: Codeunit "Temp Blob";
    begin
        H.EmptyMember(2, true, Packed);
        H.Patched(Packed, 11, 18, A);
        H.Patched(A, 12, 52, B);
        H.Check(H.Decompress(B, 0, false), StrSubstNo(InvalidData, 0));
    end;

    [Test]
    procedure Changed_MemberThenTailFlags60()
    var
        Good: Codeunit "Temp Blob";
        Tail: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
    begin
        H.Member(13, false, Good);
        H.Hex4(31, 139, 8, 96, 4, Tail);
        H.Join(Good, Tail, Joined);
        H.Check(H.Decompress(Joined, 0, false), StrSubstNo(InvalidData, 13));
    end;

    [Test]
    procedure Changed_MemberThenTailMethod7()
    var
        Good: Codeunit "Temp Blob";
        Tail: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
    begin
        H.Member(13, false, Good);
        H.Hex4(31, 139, 7, 0, 4, Tail);
        H.Join(Good, Tail, Joined);
        H.Check(H.Decompress(Joined, 0, false), StrSubstNo(InvalidData, 13));
    end;

    [Test]
    procedure Changed_SecondMemberFlags60()
    var
        Good: Codeunit "Temp Blob";
        Packed: Codeunit "Temp Blob";
        Flagged: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
    begin
        H.Member(13, false, Good);
        H.Member(100, false, Packed);
        H.Patched(Packed, 4, 96, Flagged);
        H.Join(Good, Flagged, Joined);
        H.Check(H.Decompress(Joined, 0, false), StrSubstNo(InvalidData, 13));
    end;

    // A header with flag byte Flags, OS byte 3, then Extra bytes of value Fill.
    local procedure CutHeader(Flags: Integer; Extra: Integer; Fill: Integer; var Target: Codeunit "Temp Blob")
    var
        Values: List of [Integer];
        i: Integer;
    begin
        Values.Add(31);
        Values.Add(139);
        Values.Add(8);
        Values.Add(Flags);
        for i := 1 to 5 do
            Values.Add(0);
        Values.Add(3);
        for i := 1 to Extra do
            Values.Add(Fill);
        H.Bytes(Values, Target);
    end;

    [Test]
    procedure Changed_Flags62CutCrc10()
    var
        Packed: Codeunit "Temp Blob";
    begin
        CutHeader(98, 0, 0, Packed);
        H.Check(H.Decompress(Packed, 0, false), StrSubstNo(InvalidData, 0));
    end;

    [Test]
    procedure Changed_Flags62CutCrc11()
    var
        Packed: Codeunit "Temp Blob";
    begin
        CutHeader(98, 1, 0, Packed);
        H.Check(H.Decompress(Packed, 0, false), StrSubstNo(InvalidData, 0));
    end;

    [Test]
    procedure Changed_Flags6ANameNoZero()
    var
        Packed: Codeunit "Temp Blob";
    begin
        CutHeader(106, 20, 65, Packed);
        H.Check(H.Decompress(Packed, 0, false), StrSubstNo(InvalidData, 0));
    end;

    [Test]
    procedure Changed_MemberThenFlags62CutCrc10()
    var
        Good: Codeunit "Temp Blob";
        Tail: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
    begin
        H.Member(13, false, Good);
        CutHeader(98, 0, 0, Tail);
        H.Join(Good, Tail, Joined);
        H.Check(H.Decompress(Joined, 0, false), StrSubstNo(InvalidData, 13));
    end;

    [Test]
    procedure Changed_ShortFlags60()
    var
        Packed: Codeunit "Temp Blob";
    begin
        H.Hex4(31, 139, 8, 96, 4, Packed);
        H.Check(H.Decompress(Packed, 0, false), StrSubstNo(InvalidData, 0));
    end;

    [Test]
    procedure Changed_MemberFlags60_Crc0()
    var
        Packed: Codeunit "Temp Blob";
        Flagged: Codeunit "Temp Blob";
    begin
        H.Member(100, true, Packed);
        H.Patched(Packed, 4, 96, Flagged);
        H.Check(H.Decompress(Flagged, 0, false), StrSubstNo(InvalidData, 0));
    end;

    [Test]
    procedure Changed_Flags60ThenTailMethod99()
    var
        Packed: Codeunit "Temp Blob";
        Tail: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
    begin
        H.EmptyMember(96, false, Packed);
        H.Hex4(31, 139, 99, 0, 4, Tail);
        H.Join(Packed, Tail, Joined);
        H.Check(H.Decompress(Joined, 0, false), StrSubstNo(InvalidData, 0));
    end;

    [Test]
    procedure Changed_MemberFlags60ThenMemberFlagsE0()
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
        H.Check(H.Decompress(Joined, 0, false), StrSubstNo(InvalidData, 0));
    end;

    // FEXTRA "AA", FNAME "a", then a header CRC of 12 34: no cell measures a wrong CRC after two named fields.
    local procedure TwoFieldsCrc1234(var Target: Codeunit "Temp Blob")
    var
        Values: List of [Integer];
        Part: Text;
        V: Integer;
    begin
        foreach Part in '31,139,8,14,0,0,0,0,0,3,2,0,65,65,97,0,18,52,3,0,0,0,0,0,0,0,0,0'.Split(',') do begin
            Evaluate(V, Part);
            Values.Add(V);
        end;
        H.Bytes(Values, Target);
    end;
}
