codeunit 50501 "N3 Tests"
{
    Subtype = Test;


    [Test]
    procedure OwnFormatRangeEnds()
    begin
        Check(50501, '{"saveformat":-1}', '', true);
        Check(50501, '{"saveformat":-2147483648}', '', true);
        Check(50501, '{"saveformat":2147483647}', '', true);
        Check(50501, '{"saveformat":"-1"}', '', true);
        Check(50501, '{"saveformat":"-2147483648"}', '', true);
        Check(50501, '{"saveformat":"2147483647"}', '', true);
    end;

    [Test]
    procedure OwnFormatOutOfRange()
    begin
        Check(50501, '{"saveformat":-2147483649}', '', false);
        Check(50501, '{"saveformat":2147483648}', '', false);
        Check(50501, '{"saveformat":"-2147483649"}', '', false);
        Check(50501, '{"saveformat":"2147483648"}', '', false);
    end;

    [Test]
    procedure OwnFormatDecimalFromText()
    begin
        Check(50501, '{"saveformat":1.0}', '', false);
    end;

    [Test]
    procedure OwnFormatExponentFromText()
    begin
        Check(50501, '{"saveformat":1e2}', '', false);
    end;

    [Test]
    procedure OwnFormatDecimalFromAl()
    begin
        Check(50501, '', 'saveformat', false);
    end;

    [Test]
    procedure OwnFormatNumberInList()
    begin
        Check(50501, '{"saveformat":"1,"}', '', false);
        Check(50501, '{"saveformat":"Default,1"}', '', false);
        Check(50501, '{"saveformat":"1,Default"}', '', false);
    end;

    [Test]
    procedure OwnRelationshipRangeEnds()
    begin
        Check(50501, '{"attachments":[{"relationship":-1}]}', '', true);
        Check(50501, '{"attachments":[{"relationship":-2147483648}]}', '', true);
        Check(50501, '{"attachments":[{"relationship":2147483647}]}', '', true);
        Check(50501, '{"attachments":[{"relationship":"-1"}]}', '', true);
        Check(50501, '{"attachments":[{"relationship":"-2147483648"}]}', '', true);
        Check(50501, '{"attachments":[{"relationship":"2147483647"}]}', '', true);
    end;

    [Test]
    procedure OwnRelationshipOutOfRange()
    begin
        Check(50501, '{"attachments":[{"relationship":-2147483649}]}', '', false);
        Check(50501, '{"attachments":[{"relationship":2147483648}]}', '', false);
        Check(50501, '{"attachments":[{"relationship":"-2147483649"}]}', '', false);
        Check(50501, '{"attachments":[{"relationship":"2147483648"}]}', '', false);
    end;

    [Test]
    procedure OwnRelationshipDecimalFromText()
    begin
        Check(50501, '{"attachments":[{"relationship":1.0}]}', '', false);
    end;

    [Test]
    procedure OwnRelationshipExponentFromText()
    begin
        Check(50501, '{"attachments":[{"relationship":1e2}]}', '', false);
    end;

    [Test]
    procedure OwnRelationshipDecimalFromAl()
    begin
        Check(50501, '', 'relationship', false);
    end;

    [Test]
    procedure OwnRelationshipNumberInList()
    begin
        Check(50501, '{"attachments":[{"relationship":"1,"}]}', '', false);
        Check(50501, '{"attachments":[{"relationship":"Default,1"}]}', '', false);
        Check(50501, '{"attachments":[{"relationship":"1,Default"}]}', '', false);
    end;

    [Test]
    procedure ExtFormatRangeEnds()
    begin
        Check(50502, '{"saveformat":-1}', '', true);
        Check(50502, '{"saveformat":-2147483648}', '', true);
        Check(50502, '{"saveformat":2147483647}', '', true);
        Check(50502, '{"saveformat":"-1"}', '', true);
        Check(50502, '{"saveformat":"-2147483648"}', '', true);
        Check(50502, '{"saveformat":"2147483647"}', '', true);
    end;

    [Test]
    procedure ExtFormatOutOfRange()
    begin
        Check(50502, '{"saveformat":-2147483649}', '', false);
        Check(50502, '{"saveformat":2147483648}', '', false);
        Check(50502, '{"saveformat":"-2147483649"}', '', false);
        Check(50502, '{"saveformat":"2147483648"}', '', false);
    end;

    [Test]
    procedure ExtFormatDecimalFromText()
    begin
        Check(50502, '{"saveformat":1.0}', '', false);
    end;

    [Test]
    procedure ExtFormatExponentFromText()
    begin
        Check(50502, '{"saveformat":1e2}', '', false);
    end;

    [Test]
    procedure ExtFormatDecimalFromAl()
    begin
        Check(50502, '', 'saveformat', false);
    end;

    [Test]
    procedure ExtFormatNumberInList()
    begin
        Check(50502, '{"saveformat":"1,"}', '', false);
        Check(50502, '{"saveformat":"Default,1"}', '', false);
        Check(50502, '{"saveformat":"1,Default"}', '', false);
    end;

    [Test]
    procedure ExtRelationshipRangeEnds()
    begin
        Check(50502, '{"attachments":[{"relationship":-1}]}', '', true);
        Check(50502, '{"attachments":[{"relationship":-2147483648}]}', '', true);
        Check(50502, '{"attachments":[{"relationship":2147483647}]}', '', true);
        Check(50502, '{"attachments":[{"relationship":"-1"}]}', '', true);
        Check(50502, '{"attachments":[{"relationship":"-2147483648"}]}', '', true);
        Check(50502, '{"attachments":[{"relationship":"2147483647"}]}', '', true);
    end;

    [Test]
    procedure ExtRelationshipOutOfRange()
    begin
        Check(50502, '{"attachments":[{"relationship":-2147483649}]}', '', false);
        Check(50502, '{"attachments":[{"relationship":2147483648}]}', '', false);
        Check(50502, '{"attachments":[{"relationship":"-2147483649"}]}', '', false);
        Check(50502, '{"attachments":[{"relationship":"2147483648"}]}', '', false);
    end;

    [Test]
    procedure ExtRelationshipDecimalFromText()
    begin
        Check(50502, '{"attachments":[{"relationship":1.0}]}', '', false);
    end;

    [Test]
    procedure ExtRelationshipExponentFromText()
    begin
        Check(50502, '{"attachments":[{"relationship":1e2}]}', '', false);
    end;

    [Test]
    procedure ExtRelationshipDecimalFromAl()
    begin
        Check(50502, '', 'relationship', false);
    end;

    [Test]
    procedure ExtRelationshipNumberInList()
    begin
        Check(50502, '{"attachments":[{"relationship":"1,"}]}', '', false);
        Check(50502, '{"attachments":[{"relationship":"Default,1"}]}', '', false);
        Check(50502, '{"attachments":[{"relationship":"1,Default"}]}', '', false);
    end;

    local procedure Check(ReportId: Integer; Json: Text; Member: Text; Accepted: Boolean)
    var
        Log: Codeunit "N3 Log";
    begin
        Log.Init(Json, Member);
        ClearLastError();
        Commit();
        if TryXml(ReportId) <> Accepted then
            Error('%1 %2: accepted=%3 %4', Json, Member, not Accepted, GetLastErrorText());
        if not Accepted then
            if GetLastErrorText() <> 'Unable to deserialize report rendering payload.' then
                Error('%1 %2: %3', Json, Member, GetLastErrorText());
        ClearLastError();
    end;

    [TryFunction]
    local procedure TryXml(ReportId: Integer)
    var
        Buffer: Record "N3 Buffer" temporary;
        Out: OutStream;
    begin
        Buffer.Insert();
        Buffer.Data.CreateOutStream(Out);
        Report.SaveAs(ReportId, '', ReportFormat::Xml, Out);
    end;
}
