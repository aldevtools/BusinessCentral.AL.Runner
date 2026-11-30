codeunit 89935 "NB8993 Tests"
{
    Subtype = Test;

    var
        Steps: Codeunit "NB8993 Steps";

    // RowVersionReReadShapes.al:889 NoBuffer_OtherInsertModify_RecRefFindFirst.
    [Test]
    procedure NoBuffer_OtherInsertModify_RecRefFindFirst()
    begin
        Steps.Check('modify', 'recref');
    end;

    // RowVersionReReadShapes.al:902 NoBuffer_OtherInsertModify_Get.
    [Test]
    procedure NoBuffer_OtherInsertModify_Get()
    begin
        Steps.Check('modify', 'get');
    end;

    // RowVersionReReadShapes.al:915 NoBuffer_OtherInsertModify_FindFirst.
    [Test]
    procedure NoBuffer_OtherInsertModify_FindFirst()
    begin
        Steps.Check('modify', 'findfirst');
    end;

    // RowVersionReReadShapes.al:958 NoBuffer_OtherInsertGet_Get.
    [Test]
    procedure NoBuffer_OtherInsertGet_Get()
    begin
        Steps.Check('get', 'get');
    end;

    // RowVersionReReadShapes.al:971 NoBuffer_OtherInsertGet_RecRefFindFirst.
    [Test]
    procedure NoBuffer_OtherInsertGet_RecRefFindFirst()
    begin
        Steps.Check('get', 'recref');
    end;

    // Not measured: a FindLast sends the row.
    [Test]
    procedure FindLastSends()
    begin
        Steps.Check('modify', 'findlast');
    end;

    // Not measured: a filtered FindFirst sends the row.
    [Test]
    procedure FilteredFindFirstSends()
    begin
        Steps.Check('modify', 'filtered');
    end;

    // Not measured: two Modifies of the other row before the re-read.
    [Test]
    procedure SecondModifyBeforeReRead()
    begin
        Steps.Check('modify2', 'get');
    end;

    // Not measured: nothing sends the other row before the re-read.
    [Test]
    procedure OtherInsertOnly()
    begin
        Steps.Check('', 'get');
    end;

    // Not measured: a Commit sends the row (probe cells A and C of issue 9199).
    [Test]
    procedure CommitSends()
    var
        Row: Record "NB8993 Row";
        Other: Record "NB8993 Other";
        Other2: Record "NB8993 Other";
        Value: BigInteger;
    begin
        Steps.Clean();
        Row.Id := 1;
        Row.Insert();
        Steps.InsertOther(Other, 'modify');
        Commit();
        Value := Steps.ReRead('get');
        Other2.Get(1);
        if Steps.Rel(Value, Other2.SystemRowVersion) <> 'greater' then
            Error('read/other %1', Steps.Rel(Value, Other2.SystemRowVersion));
    end;

    // Not measured: two inserted rows of the table are sent by the re-read.
    [Test]
    procedure TwoRowsSent()
    var
        Row: Record "NB8993 Row";
        Other: Record "NB8993 Other";
        Other2: Record "NB8993 Other";
        Value: BigInteger;
    begin
        Steps.Clean();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 3;
        Row.Insert();
        Steps.InsertOther(Other, 'modify');
        Value := Steps.ReRead('get');
        Other2.Get(1);
        if Steps.Rel(Value, Other2.SystemRowVersion) <> 'greater' then
            Error('read/other %1', Steps.Rel(Value, Other2.SystemRowVersion));
    end;

    // Not measured: an Insert of a third table after the Modify, before the re-read.
    [Test]
    procedure InsertAfterModify()
    var
        Row: Record "NB8993 Row";
        Other: Record "NB8993 Other";
        Other2: Record "NB8993 Other";
        Third: Record "NB8993 Third";
        Value: BigInteger;
    begin
        Steps.Clean();
        Row.Id := 1;
        Row.Insert();
        Steps.InsertOther(Other, 'modify');
        Third.Id := 1;
        Third.Insert();
        Value := Steps.ReRead('get');
        Other2.Get(1);
        if Steps.Rel(Value, Other2.SystemRowVersion) <> 'greater' then
            Error('read/other %1', Steps.Rel(Value, Other2.SystemRowVersion));
    end;

    // Not measured: the row's table has an SQLTimestamp field.
    [Test]
    procedure SqlTimestampTable()
    var
        Stamped: Record "NB8993 Stamped";
        Stamped2: Record "NB8993 Stamped";
        Other: Record "NB8993 Other";
        Other2: Record "NB8993 Other";
    begin
        Steps.Clean();
        Stamped.Id := 1;
        Stamped.Insert();
        Steps.InsertOther(Other, 'modify');
        Stamped2.Get(1);
        Other2.Get(1);
        if Steps.Rel(Stamped2.SystemRowVersion, Other2.SystemRowVersion) <> 'greater' then
            Error('read/other %1', Steps.Rel(Stamped2.SystemRowVersion, Other2.SystemRowVersion));
    end;

    // Not measured: the Insert's own buffer read after the re-read sent the row.
    [Test]
    procedure InsertBufferReadAfterSend()
    var
        Row: Record "NB8993 Row";
        Other: Record "NB8993 Other";
        Value: BigInteger;
    begin
        Steps.Clean();
        Row.Id := 1;
        Row.Insert();
        Steps.InsertOther(Other, 'modify');
        Value := Steps.ReRead('get');
        if Row.SystemRowVersion = 0 then
            Error('buffer 0');
    end;

    // A filter on SystemRowVersion after the measured send: the row's re-read value is above the other row's (read/other).
    [Test]
    procedure FilterAboveOtherAfterSend()
    var
        Row: Record "NB8993 Row";
        Probe: Record "NB8993 Row";
        Other: Record "NB8993 Other";
        Other2: Record "NB8993 Other";
        Value: BigInteger;
    begin
        Steps.Clean();
        Row.Id := 1;
        Row.Insert();
        Steps.InsertOther(Other, 'modify');
        Value := Steps.ReRead('get');
        Other2.Get(1);
        Probe.SetFilter(SystemRowVersion, '>%1', Other2.SystemRowVersion);
        if Probe.Count() <> 1 then
            Error('count %1', Probe.Count());
    end;

    // The Insert's own buffer modifies the row after the measured send and a Commit.
    [Test]
    procedure InsertBufferModifyAfterCommit()
    var
        Row: Record "NB8993 Row";
        Other: Record "NB8993 Other";
        Value: BigInteger;
    begin
        Steps.Clean();
        Row.Id := 1;
        Row.Insert();
        Steps.InsertOther(Other, 'modify');
        Value := Steps.ReRead('getonly');
        Commit();
        Row.Name := 'changed';
        Row.Modify();
    end;

    // The Insert's own buffer deletes the row after the measured send and a Commit.
    [Test]
    procedure InsertBufferDeleteAfterCommit()
    var
        Row: Record "NB8993 Row";
        Other: Record "NB8993 Other";
        Value: BigInteger;
    begin
        Steps.Clean();
        Row.Id := 1;
        Row.Insert();
        Steps.InsertOther(Other, 'modify');
        Value := Steps.ReRead('getonly');
        Commit();
        Row.Delete();
    end;

    // The Insert's own buffer renames the row after the measured send and a Commit.
    [Test]
    procedure InsertBufferRenameAfterCommit()
    var
        Row: Record "NB8993 Row";
        Other: Record "NB8993 Other";
        Value: BigInteger;
    begin
        Steps.Clean();
        Row.Id := 1;
        Row.Insert();
        Steps.InsertOther(Other, 'modify');
        Value := Steps.ReRead('getonly');
        Commit();
        Row.Rename(5);
    end;

    // The Insert's own buffer modifies the row after the measured send, in the same transaction.
    [Test]
    procedure InsertBufferModifyOpenTransaction()
    var
        Row: Record "NB8993 Row";
        Probe: Record "NB8993 Row";
        Other: Record "NB8993 Other";
        Value: BigInteger;
    begin
        Steps.Clean();
        Row.Id := 1;
        Row.Insert();
        Steps.InsertOther(Other, 'modify');
        Value := Steps.ReRead('get');
        Row.Name := 'changed';
        Row.Modify();
        Probe.Get(1);
        if Steps.Rel(Probe.SystemRowVersion, Value) <> 'greater' then
            Error('modify/read %1', Steps.Rel(Probe.SystemRowVersion, Value));
    end;
}
