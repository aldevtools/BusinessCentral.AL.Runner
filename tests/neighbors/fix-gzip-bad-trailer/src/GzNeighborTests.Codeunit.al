codeunit 50161 "GZ Neighbor Tests"
{
    Subtype = Test;

    var
        H: Codeunit "GZ Neighbor Helper";
        InvalidData: Label 'error:DotNetInvoke:InvalidData len=%1', Locked = true;

    local procedure Member(N: Integer; Bad: Boolean; var Packed: Codeunit "Temp Blob")
    var
        Plain: Codeunit "Temp Blob";
        Good: Codeunit "Temp Blob";
    begin
        H.Pattern(N, Plain);
        if not Bad then begin
            H.Compress(Plain, Packed);
            exit;
        end;
        H.Compress(Plain, Good);
        H.Crc0(Good, Packed);
    end;

    local procedure LeadByte(Packed: Codeunit "Temp Blob"; var Target: Codeunit "Temp Blob")
    var
        Lead: Codeunit "Temp Blob";
        Values: List of [Integer];
    begin
        Values.Add(0);
        H.Bytes(Values, Lead);
        H.Join(Lead, Packed, Target);
    end;

    [Test]
    procedure Pinned_Size131073_Crc0_KeepsFirstCall()
    var
        Packed: Codeunit "Temp Blob";
    begin
        Member(131073, true, Packed);
        H.Check(H.Decompress(Packed, 0, false), StrSubstNo(InvalidData, 131072));
    end;

    [Test]
    procedure Refused_LargeMemberWithNameField_Crc0()
    var
        Packed: Codeunit "Temp Blob";
        Named: Codeunit "Temp Blob";
    begin
        Member(131073, true, Packed);
        H.WithName(Packed, Named);
        H.Decompress(Named, 0, false);
    end;

    [Test]
    procedure Refused_InStreamReadFrom_Crc0()
    var
        Packed: Codeunit "Temp Blob";
        Led: Codeunit "Temp Blob";
    begin
        Member(100, true, Packed);
        LeadByte(Packed, Led);
        H.Decompress(Led, 1, false);
    end;

    [Test]
    procedure MainKept_InStreamReadFrom_Valid()
    var
        Packed: Codeunit "Temp Blob";
        Led: Codeunit "Temp Blob";
    begin
        Member(100, false, Packed);
        LeadByte(Packed, Led);
        H.Check(H.Decompress(Led, 1, false), 'ok len=100');
    end;

    [Test]
    procedure Refused_OutStreamHoldsBytes_Crc0()
    var
        Packed: Codeunit "Temp Blob";
    begin
        Member(100, true, Packed);
        H.Decompress(Packed, 0, true);
    end;

    [Test]
    procedure MainKept_OutStreamHoldsBytes_Valid()
    var
        Packed: Codeunit "Temp Blob";
    begin
        Member(100, false, Packed);
        H.Check(H.Decompress(Packed, 0, true), 'ok len=101');
    end;

    [Test]
    procedure Refused_ThirdMemberCrc0()
    var
        Good: Codeunit "Temp Blob";
        Bad: Codeunit "Temp Blob";
        Two: Codeunit "Temp Blob";
        Three: Codeunit "Temp Blob";
    begin
        Member(13, false, Good);
        Member(13, true, Bad);
        H.Join(Good, Good, Two);
        H.Join(Two, Bad, Three);
        H.Decompress(Three, 0, false);
    end;

    [Test]
    procedure Changed_ValidMemberWithReservedFlag()
    var
        Packed: Codeunit "Temp Blob";
        Flagged: Codeunit "Temp Blob";
    begin
        Member(100, false, Packed);
        H.Patched(Packed, 4, 32, Flagged);
        H.Check(H.Decompress(Flagged, 0, false), StrSubstNo(InvalidData, 0));
    end;

    [Test]
    procedure Refused_MemberThenHeaderOfMethod99()
    var
        Packed: Codeunit "Temp Blob";
        Tail: Codeunit "Temp Blob";
        Joined: Codeunit "Temp Blob";
        Values: List of [Integer];
    begin
        Member(100, false, Packed);
        Values.Add(31);
        Values.Add(139);
        Values.Add(99);
        H.Bytes(Values, Tail);
        H.Join(Packed, Tail, Joined);
        H.Decompress(Joined, 0, false);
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
        Member(81920, true, Packed);
        H.Check(H.CopyTo(Packed, 4096), StrSubstNo(InvalidData, 77824));
    end;

    [Test]
    procedure Assumed_CopyTo81920_Valid()
    var
        Packed: Codeunit "Temp Blob";
    begin
        Member(100, false, Packed);
        H.Check(H.CopyTo(Packed, 81920), 'ok len=100');
    end;

    [Test]
    procedure Refused_CopyTo1000_Valid()
    var
        Packed: Codeunit "Temp Blob";
    begin
        Member(100, false, Packed);
        H.CopyTo(Packed, 1000);
    end;
}
