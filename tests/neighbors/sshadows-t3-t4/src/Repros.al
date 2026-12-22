// The repros of al-runner issues 10049, 10050 and 10051, with BC's answers (corpus PR 1863) asserted.
table 50490 "SXN Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; G; Guid) { }
        field(3; R; RecordId) { }
        field(4; B; Blob) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}

codeunit 50491 "SXN Repros"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure EvaluateGuidHexGroups()
    var
        G: Guid;
        Ok: Boolean;
    begin
        Ok := Evaluate(G, '{0x6B1F3C2E,0x8D4A,0x4F6B,{0x9A,0x1E,0x91,0x55,0x0C,0x0D,0xE0,0x01}}');
        Check(Format(Ok, 0, 9) + ' ' + Format(G), 'true {6B1F3C2E-8D4A-4F6B-9A1E-91550C0DE001}');
    end;

    [Test]
    procedure EvaluateRecordIdByTableNumber()
    var
        RId: RecordId;
        Ok: Boolean;
    begin
        Ok := Evaluate(RId, '50490: E1');
        Check(Format(Ok, 0, 9) + ' ' + Format(RId) + ' ' + Format(RId.TableNo()), 'true SXN Row: E1 50490');
    end;

    [Test]
    procedure EvaluateRecordIdUnknownTableNumber()
    var
        RId: RecordId;
        Ok: Boolean;
    begin
        Ok := Evaluate(RId, '99999: E1');
        Check(Format(Ok) + '|' + Format(RId) + '|' + Format(RId.TableNo()) + '|' + Format(RId, 0, 9), 'Yes|Table 99999|99999|Table 99999');
    end;

    [Test]
    procedure FormatVariantJsonObjectFormat9()
    var
        JO: JsonObject;
        V: Variant;
    begin
        JO.Add('k', 1);
        V := JO;
        asserterror Check(Format(V, 0, 9), '');
        Check(GetLastErrorText(), 'Standard format number 9 does not exist for the type ''JsonObject''.');
    end;
}
