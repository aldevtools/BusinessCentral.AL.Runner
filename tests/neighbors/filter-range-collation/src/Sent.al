// A plain Insert is buffered: the variable holds the row's version once BC sent the row. Which steps send it, and that a Rename
// and a used Insert give the version. A send gives it to the last queued row only (Queue.al). Measured for corpus PR 3114.
table 79711 "FRC TW Child"
{
    fields
    {
        field(1; No; Integer) { }
        field(2; Parent; Text[50]) { TableRelation = "FRC TW".Name; }
    }
    keys
    {
        key(PK; No) { }
    }
}

table 79712 "FRC TW Blob"
{
    fields
    {
        field(1; Name; Text[50]) { }
        field(2; F; Integer) { }
        field(3; B; Blob) { }
    }
    keys
    {
        key(PK; Name) { }
    }
}

table 79713 "FRC TW Auto"
{
    fields
    {
        field(1; Name; Text[50]) { }
        field(2; F; Integer) { }
        field(3; A; Integer) { AutoIncrement = true; }
    }
    keys
    {
        key(PK; Name) { }
    }
}

// A global trigger subscriber makes BC run ModifyAll and DeleteAll row by row for this table.
table 79714 "FRC TW Trig"
{
    fields
    {
        field(1; Name; Text[50]) { }
        field(2; F; Integer) { }
        field(3; S; Integer) { }
    }
    keys
    {
        key(PK; Name) { }
    }
}

// A temporary record of a table with an SQLTimestamp field takes no new row version.
table 79715 "FRC TW Stamp"
{
    fields
    {
        field(1; Name; Text[50]) { }
        field(2; F; Integer) { }
        field(3; TS; BigInteger) { SQLTimestamp = true; }
    }
    keys
    {
        key(PK; Name) { }
    }
}

codeunit 79720 "FRC Trig Setup"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"FRC TW Trig" then begin
            OnDatabaseModify := true;
            OnDatabaseDelete := true;
        end;
    end;
}

codeunit 79718 "FRC Empty Codeunit"
{
    trigger OnRun()
    begin
    end;
}

codeunit 79719 "FRC Sent Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Buffered(var V: Record "FRC TW")
    begin
        V.DeleteAll();
        Clear(V);
        V.Name := 'Straße';
        V.F := 1;
        V.Insert();
    end;

    local procedure Respell(var V: Record "FRC TW"; Step: Text; Want: Text)
    var
        S: Record "FRC TW";
    begin
        V.Name := 'Strasse';
        V.F := 2;
        V.Modify();
        S.SetRange(F, 2);
        S.FindFirst();
        if S.Name <> Want then
            Error('%1: got [%2], want [%3]', Step, S.Name, Want);
    end;

    local procedure Zulu(var W: Record "FRC TW")
    begin
        W.Name := 'Zulu';
        W.F := 7;
    end;

    [Test]
    procedure Kept_SentByReadOfTheTable()
    var
        V: Record "FRC TW";
        W: Record "FRC TW";
        X: Record "FRC TW";
        Ref: RecordRef;
    begin
        Buffered(V);
        if W.IsEmpty() then;
        Respell(V, 'IsEmpty', 'Straße');
        Buffered(V);
        if X.FindSet() then;
        Respell(V, 'FindSet', 'Straße');
        Buffered(V);
        Ref.Open(Database::"FRC TW");
        if Ref.Count() = 0 then;
        Respell(V, 'RecordRef Count', 'Straße');
    end;

    // BC sends at a Get and keeps the stored spelling; the runner keeps main's answer: a respelled key is not found.
    [Test]
    procedure Main_SentByAGet()
    var
        V: Record "FRC TW";
        Y: Record "FRC TW";
    begin
        Buffered(V);
        Y.Get('Straße');
        asserterror Respell(V, 'Get hit', 'Straße');
        Buffered(V);
        if Y.Get('Nope') then;
        asserterror Respell(V, 'Get miss', 'Straße');
    end;

    [Test]
    procedure Kept_SentByUsedInsertOfOther()
    var
        V: Record "FRC TW";
        W: Record "FRC TW";
    begin
        Buffered(V);
        Zulu(W);
        if W.Insert() then;
        Respell(V, 'used Insert', 'Straße');
    end;

    [Test]
    procedure Kept_SentByModifyAllOfNoRow()
    var
        V: Record "FRC TW";
        W: Record "FRC TW";
    begin
        Buffered(V);
        W.SetRange(F, 99);
        W.ModifyAll(S, 5);
        Respell(V, 'ModifyAll', 'Straße');
    end;

    local procedure BufferedTrig(var V: Record "FRC TW Trig")
    begin
        V.DeleteAll();
        Clear(V);
        V.Name := 'Straße';
        V.Insert();
    end;

    local procedure KeptTrig(var V: Record "FRC TW Trig")
    var
        W: Record "FRC TW Trig";
    begin
        V.Name := 'Strasse';
        V.Modify();
        W.FindFirst();
        if W.Name <> 'Straße' then
            Error('got [%1]', W.Name);
    end;

    // Row by row they send as they do set based.
    [Test]
    procedure Kept_ModifyAllRowByRow()
    var
        V: Record "FRC TW Trig";
        W: Record "FRC TW Trig";
    begin
        BufferedTrig(V);
        W.SetRange(F, 99);
        W.ModifyAll(S, 5);
        KeptTrig(V);
    end;

    [Test]
    procedure Kept_DeleteAllRowByRow()
    var
        V: Record "FRC TW Trig";
        W: Record "FRC TW Trig";
    begin
        BufferedTrig(V);
        W.SetRange(F, 99);
        W.DeleteAll();
        KeptTrig(V);
    end;

    [Test]
    procedure Kept_ThroughATemporaryOfAnSqlTimestampTable()
    var
        V: Record "FRC TW Stamp";
        W: Record "FRC TW Stamp";
        Temp: Record "FRC TW Stamp" temporary;
    begin
        V.DeleteAll();
        V.Name := 'Straße';
        if V.Insert() then;
        V.Get('Straße');
        Temp := V;
        Temp.Insert();
        Temp.Get('Straße');
        W := Temp;
        W.Name := 'Strasse';
        W.Modify();
        W.Reset();
        W.FindFirst();
        if W.Name <> 'Straße' then
            Error('got [%1]', W.Name);
    end;

    [Test]
    procedure Kept_SentByDeleteAllOfNoRow()
    var
        V: Record "FRC TW";
        W: Record "FRC TW";
    begin
        Buffered(V);
        W.SetRange(F, 99);
        W.DeleteAll();
        Respell(V, 'DeleteAll', 'Straße');
    end;

    // The Insert into a table with a Blob or an AutoIncrement field is not buffered. BC refuses the Modify of the
    // AutoIncrement table (al-runner issue 12682), so the runner keeps main's answer there.
    [Test]
    procedure Kept_PlainInsertBlobTable()
    var
        V: Record "FRC TW Blob";
        S: Record "FRC TW Blob";
    begin
        V.Name := 'Straße';
        V.Insert();
        V.Name := 'Strasse';
        V.F := 2;
        V.Modify();
        S.SetRange(F, 2);
        S.FindFirst();
        if S.Name <> 'Straße' then
            Error('got [%1]', S.Name);
    end;

    [Test]
    procedure Main_PlainInsertAutoIncrementTable()
    var
        V: Record "FRC TW Auto";
        S: Record "FRC TW Auto";
    begin
        V.Name := 'Straße';
        V.Insert();
        V.Name := 'Strasse';
        V.F := 2;
        asserterror V.Modify();
        if StrPos(GetLastErrorText(), 'does not exist') = 0 then
            Error('got [%1]', GetLastErrorText());

        V.Name := 'AB';
        V.Insert();
        V.Name := 'AB ';
        V.F := 3;
        V.Modify();
        S.SetRange(F, 3);
        S.FindFirst();
        if S.Name <> 'AB ' then
            Error('got [%1]', S.Name);
    end;

    [Test]
    procedure Kept_CopyBeforeTheSend()
    var
        V: Record "FRC TW";
        W: Record "FRC TW";
        C: Record "FRC TW";
    begin
        Buffered(V);
        C := V;
        if W.Count() = 0 then;
        Respell(C, 'copy', 'Straße');
    end;

    [Test]
    procedure New_NotSentByPlainInsertOfOther()
    var
        V: Record "FRC TW";
        W: Record "FRC TW";
    begin
        Buffered(V);
        Zulu(W);
        W.Insert();
        Respell(V, 'plain Insert', 'Strasse');
    end;

    [Test]
    procedure New_NotSentByOtherTable()
    var
        V: Record "FRC TW";
        H: Record "FRC Head";
    begin
        H.DeleteAll();
        Buffered(V);
        H."Code" := 'H';
        if H.Insert() then;
        Respell(V, 'used Insert', 'Strasse');
        Buffered(V);
        if H.Count() = 0 then;
        Respell(V, 'Count', 'Strasse');
        Buffered(V);
        if H.Get('H') then;
        Respell(V, 'Get', 'Strasse');
        Buffered(V);
        H.DeleteAll();
        Respell(V, 'DeleteAll', 'Strasse');
    end;

    [Test]
    procedure New_NotSentByCodeunitRun()
    var
        V: Record "FRC TW";
    begin
        Buffered(V);
        Codeunit.Run(Codeunit::"FRC Empty Codeunit");
        Respell(V, 'Codeunit.Run', 'Strasse');
    end;

    [Test]
    procedure Kept_SecondModifyAfterPlainInsert()
    var
        V: Record "FRC TW";
    begin
        Buffered(V);
        V.Name := 'Strasse';
        V.Modify();
        V.Name := 'Straße';
        V.F := 3;
        V.Modify();
        V.Get('Strasse');
        if V.Name <> 'Strasse' then
            Error('got [%1]', V.Name);
    end;

    [Test]
    procedure RecordRefInsert_UsedKept_PlainNew()
    var
        V: Record "FRC TW";
        Ref: RecordRef;
    begin
        V.DeleteAll();
        Ref.Open(Database::"FRC TW");
        Ref.Field(1).Value := 'Straße';
        if Ref.Insert() then;
        Ref.SetTable(V);
        Respell(V, 'used', 'Straße');
        V.DeleteAll();
        Ref.Close();
        Ref.Open(Database::"FRC TW");
        Ref.Field(1).Value := 'Straße';
        Ref.Insert();
        Ref.SetTable(V);
        Respell(V, 'plain', 'Strasse');
    end;

    [Test]
    procedure Kept_RenameWithChildRow()
    var
        V: Record "FRC TW";
        L: Record "FRC TW Child";
    begin
        L.DeleteAll();
        Buffered(V);
        V.Rename('Other');
        L.No := 1;
        L.Parent := 'Other';
        L.Insert();
        V.Rename('Straße');
        Respell(V, 'child', 'Straße');
    end;

    [Test]
    procedure Kept_RecordRefRename()
    var
        V: Record "FRC TW";
        Ref: RecordRef;
    begin
        Buffered(V);
        V.Rename('Other');
        Ref.Get(V.RecordId());
        Ref.Rename('Straße');
        Ref.SetTable(V);
        Respell(V, 'RecordRef', 'Straße');
    end;
}
