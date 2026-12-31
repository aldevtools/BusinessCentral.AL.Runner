// Which variable holds the version of a row that a plain Insert queued: the one of the last row of a full batch of five, and the
// one of a row that a step sends alone. Every other one writes the new spelling. Measured for corpus PR 3114.
table 79716 "FRC TW Queue"
{
    fields
    {
        field(1; K; Text[20]) { }
        field(2; F; Integer) { }
        field(3; Rel; Text[20]) { TableRelation = "FRC TW Queue".K; }
        field(4; CntOther; Integer) { FieldClass = FlowField; CalcFormula = count("FRC Look"); }
        field(5; CntOwn; Integer) { FieldClass = FlowField; CalcFormula = count("FRC TW Queue"); }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

page 79720 "FRC TW Queue Card"
{
    PageType = Card;
    SourceTable = "FRC TW Queue";

    layout
    {
        area(Content)
        {
            field(K; Rec.K) { }
            field(F; Rec.F) { }
        }
    }
}

xmlport 79721 "FRC TW Queue Imp"
{
    Direction = Import;
    Format = VariableText;

    schema
    {
        textelement(Root)
        {
            tableelement(Q; "FRC TW Queue")
            {
                fieldelement(K; Q.K) { }
            }
        }
    }
}

table 79722 "FRC TW Queue Trg"
{
    fields
    {
        field(1; K; Text[20]) { }
        field(2; F; Integer) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }

    trigger OnInsert()
    begin
    end;
}

table 79723 "FRC TW Queue Stamp"
{
    fields
    {
        field(1; K; Text[20]) { }
        field(2; F; Integer) { }
        field(3; Stamp; BigInteger) { SQLTimestamp = true; }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

table 79724 "FRC TW Queue Media"
{
    fields
    {
        field(1; K; Text[20]) { }
        field(2; F; Integer) { }
        field(3; M; Media) { }
        field(4; CntQueue; Integer) { FieldClass = FlowField; CalcFormula = count("FRC TW Queue"); }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

query 79725 "FRC TW Queue Q"
{
    elements
    {
        dataitem(Q; "FRC TW Queue")
        {
            column(K; K) { }
        }
    }
}

codeunit 79721 "FRC Queue Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Clean()
    var
        R: Record "FRC TW Queue";
    begin
        R.DeleteAll();
        R.K := 'zzlast';
        if R.Insert() then;
        R.K := 'zzfirst';
        if R.Insert() then;
    end;

    // Queues Rows plain Inserts, a variable each, runs Step, and modifies row At through another spelling.
    local procedure Batch(Rows: Integer; At: Integer; Step: Text; WantKept: Boolean)
    var
        V: array[11] of Record "FRC TW Queue";
        Other: Record "FRC TW Queue";
        I: Integer;
    begin
        Clean();
        Other.Get('zzlast');
        for I := 1 to Rows do begin
            V[I].K := 'Straße' + Format(I);
            V[I].Insert();
        end;
        case Step of
            'count':
                if Other.Count() = 0 then;
            'commit':
                Commit();
            'cachedget':
                Other.Get('zzlast');
            'flowother':
                Other.CalcFields(CntOther);
            'relation':
                Other.Validate(Rel, 'zzlast');
        end;
        Respell(V[At], 'Straße' + Format(At), 'Strasse' + Format(At), WantKept, StrSubstNo('%1 of %2 %3', At, Rows, Step));
    end;

    local procedure Respell(var V: Record "FRC TW Queue"; Old: Text; New: Text; WantKept: Boolean; Name: Text)
    var
        R: Record "FRC TW Queue";
        Want: Text;
    begin
        V.K := CopyStr(New, 1, 20);
        V.F := 2;
        V.Modify();
        Want := New;
        if WantKept then
            Want := Old;
        R.SetRange(F, 2);
        R.FindFirst();
        if R.K <> Want then
            Error('%1: got [%2], want [%3]', Name, R.K, Want);
    end;

    local procedure One(Step: Text; WantKept: Boolean)
    begin
        OnePair('Straße', 'Strasse', Step, WantKept);
        OnePair('AB', 'AB ', Step, WantKept);
    end;

    local procedure OnePair(Old: Text; New: Text; Step: Text; WantKept: Boolean)
    var
        V: Record "FRC TW Queue";
        W: Record "FRC TW Queue";
        Other: Record "FRC TW Queue";
        Media: Record "FRC TW Queue Media";
        Q: Query "FRC TW Queue Q";
    begin
        Clean();
        Other.Get('zzlast');
        V.K := CopyStr(Old, 1, 20);
        V.Insert();
        W := V;
        // A Get of a row read before, then the step.
        if Step.StartsWith('cachedget+') then begin
            Other.Get('zzlast');
            Step := CopyStr(Step, 11);
        end;
        case Step of
            'loadfields':
                Other.LoadFields(F);
            'count':
                if Other.Count() = 0 then;
            'commit':
                Commit();
            'query':
                begin
                    Q.Open();
                    if Q.Read() then;
                    Q.Close();
                end;
            'flowlook':
                Media.CalcFields(CntQueue);
            'next':
                if Other.Next() = 0 then;
            'previous':
                if Other.Next(-1) = 0 then;
            'findless':
                if Other.Find('<') then;
            'rename':
                Other.Rename('zzlast2');
            'delete':
                Other.Delete();
            'getbysystemid':
                if Other.GetBySystemId(Other.SystemId) then;
            'countapprox':
                if Other.CountApprox() = 0 then;
            'flowother':
                Other.CalcFields(CntOther);
            'flowown':
                Other.CalcFields(CntOwn);
            'relation':
                Other.Validate(Rel, 'zzlast');
            'cachedget':
                Other.Get('zzlast');
            'cachedgetlocked':
                begin
                    Other.LockTable();
                    Other.Get('zzlast');
                end;
            'getafterselectlatest':
                begin
                    SelectLatestVersion();
                    Other.Get('zzlast');
                end;
            'getqueued':
                Other.Get(Old);
            'getmissing':
                if Other.Get('nosuch') then;
            'firstget':
                Other.Get('zzfirst');
            'cachedgettwice':
                begin
                    Other.Get('zzlast');
                    Other.Get('zzlast');
                end;
            'cachedgetinsertcount':
                begin
                    Other.Get('zzlast');
                    W.K := 'zznew';
                    W.Insert();
                    W.K := V.K;
                    if Other.Count() = 0 then;
                end;
        end;
        Respell(V, Old, New, WantKept, Step + ' ' + Old);
        if W.K <> Old then
            Error('copy');
    end;

    [Test]
    procedure Kept_FifthRowOfAFullBatch()
    begin
        Batch(5, 5, '', true);
        Batch(6, 5, '', true);
        Batch(10, 5, '', true);
        Batch(10, 10, '', true);
    end;

    [Test]
    procedure New_OtherRowsOfAFullBatch()
    begin
        Batch(5, 1, '', false);
        Batch(5, 4, '', false);
        Batch(6, 6, '', false);
        Batch(10, 1, '', false);
        Batch(11, 11, '', false);
    end;

    [Test]
    procedure New_OtherRowsOfAFullBatchAlsoOnceAStepSends()
    begin
        Batch(5, 1, 'count', false);
        Batch(5, 1, 'commit', false);
    end;

    [Test]
    procedure New_FirstRowOfABatchAStepSends()
    begin
        Batch(2, 1, 'count', false);
        Batch(3, 1, 'count', false);
    end;

    [Test]
    procedure Kept_OneRowAStepSends()
    begin
        One('next', true);
        One('previous', true);
        One('findless', true);
        One('rename', true);
        One('delete', true);
        One('getbysystemid', true);
        One('countapprox', true);
        One('flowown', true);
    end;

    [Test]
    procedure New_StepsThatDoNotSend()
    begin
        One('', false);
    end;

    // BC sends nothing at these steps. The runner sends, and keeps main's answer for the spelling.
    [Test]
    procedure Main_StepsBcDoesNotSendAt()
    begin
        MainsAnswer('flowother');
        MainsAnswer('relation');
        MainsAnswer('cachedget');
        MainsAnswer('cachedgetlocked');
        MainsAnswer('cachedgettwice');
        MainsAnswer('cachedgetinsertcount');
    end;

    // BC sends at these Gets and keeps the stored spelling (corpus PR 3114, "Write Collation Sends": GetOfARowNeverReadSends,
    // GetOfAReadRowAfterSelectLatestVersionSends, GetOfTheFirstQueuedRowSends, GetOfAMissingKeySendsAQueue). The runner does not
    // tell these Gets from the cached ones yet: main's answer.
    [Test]
    procedure Main_GetsBcSendsAt()
    begin
        MainsAnswer('firstget');
        MainsAnswer('getafterselectlatest');
        MainsAnswer('getqueued');
        MainsAnswer('getmissing');
    end;

    // No cell has these: main's answer.
    [Test]
    procedure Main_UnmeasuredSendSteps()
    begin
        MainsAnswer('loadfields');
        MainsAnswer('cachedget+relation');
    end;

    // A step BC sends at, behind a Get of a row read before, sends the row alone (CountSendsAndOnlyTheLastRowKeeps).
    [Test]
    procedure Kept_CachedGetThenCountOrCommit()
    begin
        One('cachedget+count', true);
        One('cachedget+commit', true);
    end;

    [Test]
    procedure Kept_CachedGetThenAReadOutsideTheRecordMethods()
    begin
        One('cachedget+flowown', true);
        One('cachedget+flowlook', true);
        One('cachedget+query', true);
        One('cachedget+getbysystemid', true);
        One('cachedget+countapprox', true);
    end;

    // The 5th Insert has sent the batch, so a step behind it changes nothing (corpus PR 3114, "Write Collation Sends":
    // GetOfARowReadBeforeTheInsertsDoesNotSend, its cells of five rows).
    [Test]
    procedure Kept_FifthRowThenAStepBcDoesNotSendAt()
    begin
        Batch(5, 5, 'cachedget', true);
        Batch(5, 5, 'flowother', true);
        Batch(5, 5, 'relation', true);
    end;

    // Behind a Get of a row read before, the count of five is unknown until a step BC sends at: BC may have sent the first
    // row there or not, so every row that joins keeps main's answer (al-runner issue 12707). Rows new rows join behind the Get.
    [Test]
    procedure Main_OneRowBehindACachedGet()
    begin
        MainsAnswerBehindAGet(1, 1);
    end;

    [Test]
    procedure Main_ThreeRowsBehindACachedGet()
    begin
        MainsAnswerBehindAGet(3, 3);
    end;

    [Test]
    procedure Main_FourthOfFourRowsBehindACachedGet()
    begin
        MainsAnswerBehindAGet(4, 4);
    end;

    [Test]
    procedure Main_FourthOfFiveRowsBehindACachedGet()
    begin
        MainsAnswerBehindAGet(5, 4);
    end;

    [Test]
    procedure Main_FifthOfFiveRowsBehindACachedGet()
    begin
        MainsAnswerBehindAGet(5, 5);
    end;

    [Test]
    procedure Main_FourthOfSixRowsBehindACachedGet()
    begin
        MainsAnswerBehindAGet(6, 4);
    end;

    [Test]
    procedure Main_FifthOfSixRowsBehindACachedGet()
    begin
        MainsAnswerBehindAGet(6, 5);
    end;

    // A step BC sends at gives the last row its version, however many rows joined behind the Get.
    [Test]
    procedure Kept_LastRowBehindACachedGetThenCount()
    begin
        BehindAGet('Straße', 'Strasse', 3, 3, 'count', true);
        BehindAGet('AB', 'AB ', 6, 6, 'count', true);
    end;

    local procedure MainsAnswerBehindAGet(Rows: Integer; At: Integer)
    begin
        asserterror BehindAGet('Straße', 'Strasse', Rows, At, '', false);
        if GetLastErrorText().Contains('got [') then
            Error(GetLastErrorText());
        BehindAGet('AB', 'AB ', Rows, At, '', false);
    end;

    // One row, a Get of a row read before, Rows more rows, then a Modify of new row At through the other spelling.
    local procedure BehindAGet(Old: Text; New: Text; Rows: Integer; At: Integer; Step: Text; WantKept: Boolean)
    var
        First: Record "FRC TW Queue";
        V: array[11] of Record "FRC TW Queue";
        Other: Record "FRC TW Queue";
        I: Integer;
    begin
        Clean();
        Other.Get('zzlast');
        First.K := 'first';
        First.Insert();
        Other.Get('zzlast');
        for I := 1 to Rows do begin
            V[I].K := CopyStr(Format(I) + Old, 1, 20);
            V[I].Insert();
        end;
        if Step = 'count' then
            if Other.Count() = 0 then;
        Respell(V[At], Format(At) + Old, Format(At) + New, WantKept, StrSubstNo('%1 of %2 behind a Get %3', At, Rows, Step));
    end;

    // Main's answer for a key spelled another way: the new trailing blank is written, another letter finds no row.
    local procedure MainsAnswer(Step: Text)
    begin
        asserterror OnePair('Straße', 'Strasse', Step, false);
        OnePair('AB', 'AB ', Step, false);
    end;

    [Test]
    procedure Kept_LastRowOfABatchAStepSends()
    begin
        Batch(3, 3, 'count', true);
    end;

    // Rows a page or an XmlPort inserts beside the AL Inserts: no cell. A page reads the table as it opens, which sends the
    // AL row alone; an AL row behind an imported one is the last queued row.
    [Test]
    procedure Kept_APageOpenedAfterTheInsert()
    var
        V: Record "FRC TW Queue";
        Other: Record "FRC TW Queue";
        Card: TestPage "FRC TW Queue Card";
    begin
        Clean();
        V.K := 'Straße';
        V.Insert();
        Card.OpenNew();
        Card.K.SetValue('page1');
        Card.Close();
        if Other.Count() = 0 then;
        Respell(V, 'Straße', 'Strasse', true, 'page behind');
    end;

    [Test]
    procedure New_AnImportedRowQueuedBehind()
    var
        V: Record "FRC TW Queue";
        Other: Record "FRC TW Queue";
    begin
        Clean();
        V.K := 'Straße';
        V.Insert();
        Import('xml1');
        if Other.Count() = 0 then;
        Respell(V, 'Straße', 'Strasse', false, 'import behind');
    end;

    [Test]
    procedure Kept_AnImportedRowQueuedBefore()
    var
        First: Record "FRC TW Queue";
        V: Record "FRC TW Queue";
        Other: Record "FRC TW Queue";
    begin
        Clean();
        First.K := 'first';
        First.Insert();
        Import('xml1');
        V.K := 'Straße';
        V.Insert();
        if Other.Count() = 0 then;
        Respell(V, 'Straße', 'Strasse', true, 'import before');
    end;

    // Tables with OnInsert, an SQLTimestamp or a Media field queue like a plain table, in every batch size
    // (corpus PR 3114, "Write Collation Send Kinds").
    [Test]
    procedure Kept_BatchesOfATriggerTable()
    var
        Rows: Integer;
    begin
        for Rows := 1 to 5 do
            Trg(Rows);
    end;

    [Test]
    procedure Kept_BatchesOfATimestampTable()
    var
        Rows: Integer;
    begin
        for Rows := 1 to 5 do
            Stamp(Rows);
    end;

    [Test]
    procedure Kept_AMediaTable()
    var
        V: Record "FRC TW Queue Media";
        R: Record "FRC TW Queue Media";
    begin
        R.DeleteAll();
        V.K := 'Straße';
        V.Insert();
        if R.Count() = 0 then;
        V.K := 'Strasse';
        V.F := 2;
        V.Modify();
        R.FindFirst();
        if R.K <> 'Straße' then
            Error('media: got [%1]', R.K);
    end;

    local procedure Trg(Rows: Integer)
    var
        V: array[5] of Record "FRC TW Queue Trg";
        R: Record "FRC TW Queue Trg";
        I: Integer;
    begin
        R.DeleteAll();
        for I := 1 to Rows do begin
            V[I].K := 'Straße' + Format(I);
            V[I].Insert();
        end;
        if R.Count() = 0 then;
        V[Rows].K := 'Strasse' + Format(Rows);
        V[Rows].F := 2;
        V[Rows].Modify();
        R.SetRange(F, 2);
        R.FindFirst();
        if R.K <> 'Straße' + Format(Rows) then
            Error('trigger table %1: got [%2]', Rows, R.K);
    end;

    local procedure Stamp(Rows: Integer)
    var
        V: array[5] of Record "FRC TW Queue Stamp";
        R: Record "FRC TW Queue Stamp";
        I: Integer;
    begin
        R.DeleteAll();
        for I := 1 to Rows do begin
            V[I].K := 'Straße' + Format(I);
            V[I].Insert();
        end;
        if R.Count() = 0 then;
        V[Rows].K := 'Strasse' + Format(Rows);
        V[Rows].F := 2;
        V[Rows].Modify();
        R.SetRange(F, 2);
        R.FindFirst();
        if R.K <> 'Straße' + Format(Rows) then
            Error('timestamp table %1: got [%2]', Rows, R.K);
    end;

    local procedure Import(Name: Text)
    var
        Temp: Record "FRC TW Blob" temporary;
        Target: OutStream;
        Source: InStream;
    begin
        Temp.B.CreateOutStream(Target);
        Target.WriteText(Name);
        Temp.B.CreateInStream(Source);
        Xmlport.Import(Xmlport::"FRC TW Queue Imp", Source);
    end;

    [Test]
    procedure Kept_ThroughATemporaryAfterGet()
    begin
        ThroughTemporary('Straße', 'Strasse');
        ThroughTemporary('AB', 'AB ');
    end;

    local procedure ThroughTemporary(Old: Text; New: Text)
    var
        V: Record "FRC TW Queue";
        W: Record "FRC TW Queue";
        Temp: Record "FRC TW Queue" temporary;
    begin
        Clean();
        V.K := CopyStr(Old, 1, 20);
        if V.Insert() then;
        Clear(V);
        V.Get(Old);
        Temp := V;
        Temp.Insert();
        Temp.Get(Old);
        W := Temp;
        Respell(W, Old, New, true, 'temporary ' + Old);
    end;
}
