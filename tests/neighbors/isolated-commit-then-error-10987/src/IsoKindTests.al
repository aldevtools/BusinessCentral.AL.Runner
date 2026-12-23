// The kind of write around the Commit of an isolated event's subscriber that fails (al-runner issue 10987). The cells of corpus PR 2450,
// "TxB Write Kind Tests": -A writes, commits, inserts row 20 and fails; -B inserts row 10, commits, writes and fails. K0 does not fail.
table 77104 "NB IsoKind Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Source; Text[30]) { }
    }
    keys { key(PK; "Entry No.") { } }
}

codeunit 77105 "NB IsoKind Publisher"
{
    procedure Raise(Scenario: Code[10])
    begin
        OnKind(Scenario);
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnKind(Scenario: Code[10])
    begin
    end;
}

codeunit 77106 "NB IsoKind Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB IsoKind Publisher", 'OnKind', '', false, false)]
    local procedure OnKind(Scenario: Code[10])
    begin
        if Scenario.EndsWith('-B') then begin
            Put(10, 'subscriber');
            Commit();
        end;
        Write(CopyStr(Scenario, 1, 2));
        if not Scenario.EndsWith('-B') then
            Commit();
        if Scenario.EndsWith('-A') then
            Put(20, 'subscriber');
        if Scenario <> 'K0' then
            Error('fails');
    end;

    local procedure Write(Kind: Text)
    var
        Row: Record "NB IsoKind Row";
        Ref: RecordRef;
    begin
        case Kind of
            'MA', 'K0':
                Row.ModifyAll(Source, 'modified');
            'DA':
                begin
                    Row.SetRange("Entry No.", 1, 2);
                    Row.DeleteAll();
                end;
            'RN':
                begin
                    Row.Get(2);
                    Row.Rename(22);
                end;
            'RI':
                begin
                    Ref.Open(Database::"NB IsoKind Row");
                    Ref.Field(1).Value := 30;
                    Ref.Field(2).Value := 'recref';
                    Ref.Insert();
                end;
            'RM':
                begin
                    Ref.Open(Database::"NB IsoKind Row");
                    Ref.Field(1).SetRange(2);
                    Ref.FindFirst();
                    Ref.Field(2).Value := 'recref';
                    Ref.Modify();
                end;
        end;
    end;

    procedure Put(EntryNo: Integer; Source: Text[30])
    var
        Row: Record "NB IsoKind Row";
    begin
        Row."Entry No." := EntryNo;
        Row.Source := Source;
        Row.Insert();
    end;
}

codeunit 77107 "NB IsoKind Tests"
{
    Subtype = Test;

    local procedure Rows(Scenario: Code[10]): Text
    var
        Row: Record "NB IsoKind Row";
        Publisher: Codeunit "NB IsoKind Publisher";
        Subscriber: Codeunit "NB IsoKind Subscriber";
        Listed: Text;
        i: Integer;
    begin
        Row.DeleteAll();
        for i := 1 to 3 do
            Subscriber.Put(i, 'caller');
        Commit();
        ClearLastError();
        Publisher.Raise(Scenario);
        Listed := GetLastErrorText() + ':';
        if Row.FindSet() then
            repeat
                Listed += ' ' + Format(Row."Entry No.") + '=' + Row.Source;
            until Row.Next() = 0;
        exit(Listed);
    end;

    local procedure Check(Scenario: Code[10]; Expected: Text)
    var
        Got: Text;
    begin
        Got := Rows(Scenario);
        if Got <> Expected then
            Error('expected %1, got %2', Expected, Got);
    end;

    [Test]
    procedure ModifyAllBeforeTheCommitStays()
    begin
        Check('MA-A', 'fails: 1=modified 2=modified 3=modified');
    end;

    [Test]
    procedure ModifyAllAfterTheCommitIsUndone()
    begin
        Check('MA-B', 'fails: 1=caller 2=caller 3=caller 10=subscriber');
    end;

    [Test]
    procedure DeleteAllBeforeTheCommitStays()
    begin
        Check('DA-A', 'fails: 3=caller');
    end;

    [Test]
    procedure DeleteAllAfterTheCommitIsUndone()
    begin
        Check('DA-B', 'fails: 1=caller 2=caller 3=caller 10=subscriber');
    end;

    [Test]
    procedure RenameBeforeTheCommitStays()
    begin
        Check('RN-A', 'fails: 1=caller 3=caller 22=caller');
    end;

    [Test]
    procedure RenameAfterTheCommitIsUndone()
    begin
        Check('RN-B', 'fails: 1=caller 2=caller 3=caller 10=subscriber');
    end;

    [Test]
    procedure RecordRefInsertBeforeTheCommitStays()
    begin
        Check('RI-A', 'fails: 1=caller 2=caller 3=caller 30=recref');
    end;

    [Test]
    procedure RecordRefInsertAfterTheCommitIsUndone()
    begin
        Check('RI-B', 'fails: 1=caller 2=caller 3=caller 10=subscriber');
    end;

    [Test]
    procedure RecordRefModifyBeforeTheCommitStays()
    begin
        Check('RM-A', 'fails: 1=caller 2=recref 3=caller');
    end;

    [Test]
    procedure RecordRefModifyAfterTheCommitIsUndone()
    begin
        Check('RM-B', 'fails: 1=caller 2=caller 3=caller 10=subscriber');
    end;

    [Test]
    procedure ModifyAllWithoutErrorStays()
    begin
        Check('K0', ': 1=modified 2=modified 3=modified');
    end;
}
