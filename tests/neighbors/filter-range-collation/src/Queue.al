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
    end;

    // Queues Rows plain Inserts, a variable each, runs Step, and modifies row At through another spelling.
    local procedure Batch(Rows: Integer; At: Integer; Step: Text; WantKept: Boolean)
    var
        V: array[11] of Record "FRC TW Queue";
        Other: Record "FRC TW Queue";
        I: Integer;
    begin
        Clean();
        for I := 1 to Rows do begin
            V[I].K := 'Straße' + Format(I);
            V[I].Insert();
        end;
        case Step of
            'count':
                if Other.Count() = 0 then;
            'commit':
                Commit();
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
    begin
        Clean();
        Other.Get('zzlast');
        V.K := CopyStr(Old, 1, 20);
        V.Insert();
        W := V;
        case Step of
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
        One('flowother', false);
        One('relation', false);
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
