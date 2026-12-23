// Two record variables that hold one Blob value (corpus PR 2497, measured BC 28.5): each variable has its own saved state.
codeunit 50823 "NB Blob Holders"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Global: Record "NB Move Row";

    local procedure Check(Expected: Text; Actual: Text; Name: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', Name, Expected, Actual);
    end;

    local procedure Letter(Equal: Boolean): Text
    begin
        if Equal then
            exit('T');
        exit('F');
    end;

    local procedure NewRow(var Row: Record "NB Move Row"; Id: Integer; Content: Text)
    var
        O: OutStream;
    begin
        Row.Init();
        Row.Id := Id;
        Row.Bin.CreateOutStream(O);
        O.WriteText(Content);
        Row.Insert();
    end;

    local procedure Save(var A: Record "NB Move Row")
    var
        Row: Record "NB Move Row";
    begin
        Row.DeleteAll();
        NewRow(Row, 2, 'wxyz');
        NewRow(Row, 3, 'abc');
        Commit();
        Clear(A);
        NewRow(A, 20, 'abc');
    end;

    // Two record variables that hold one Blob value. Three letters for field Bin of one variable: equal to row 2 ('wxyz') read
    // with Get, to row 3 ('abc') read with Get, and to row 3 read with CalcFields. 'TTT' is a saved value, 'FFT' a loaded one.
    local procedure Got3(var R: Record "NB Move Row"): Text
    var
        U: Record "NB Move Row";
        S: Record "NB Move Row";
        L: Record "NB Move Row";
        RR: RecordRef;
        RU: RecordRef;
        RS: RecordRef;
        RL: RecordRef;
    begin
        U.Get(2);
        S.Get(3);
        L.Get(3);
        L.CalcFields(Bin);
        RR.GetTable(R);
        RU.GetTable(U);
        RS.GetTable(S);
        RL.GetTable(L);
        exit(Letter(RR.Field(2).Value = RU.Field(2).Value) + Letter(RR.Field(2).Value = RS.Field(2).Value) +
            Letter(RR.Field(2).Value = RL.Field(2).Value));
    end;

    // A is row 1 ('abc') read with Get and CalcFields and never saved, or row 20 that A itself inserted with 'abc'.
    local procedure Start(var A: Record "NB Move Row"; Saved: Boolean)
    var
        Row: Record "NB Move Row";
    begin
        Save(A);
        NewRow(Row, 1, 'abc');
        NewRow(Row, 4, 'old');
        if not Saved then begin
            A.Get(1);
            A.CalcFields(Bin);
        end;
        Commit();
    end;

    // Hands A's Blob to C. For Modify, C is row 4, or A's own row where the whole record moved.
    local procedure HandOver(var A: Record "NB Move Row"; var C: Record "NB Move Row"; How: Text; Modify: Boolean)
    begin
        Clear(C);
        if Modify then
            C.Get(4)
        else
            C.Id := 40;
        case How of
            'validate':
                C.Validate(Bin, A.Bin);
            'assign':
                C.Bin := A.Bin;
            'transfer':
                C.TransferFields(A, false);
            'copy':
                C.Copy(A);
            'record':
                C := A;
        end;
        if not Modify and (How in ['copy', 'record']) then
            C.Id := 40;
    end;

    local procedure Store(var C: Record "NB Move Row"; Modify: Boolean)
    begin
        if Modify then
            C.Modify()
        else
            C.Insert();
    end;

    // One line per step: A's letters, a slash, C's letters.
    local procedure Both(var A: Record "NB Move Row"; var C: Record "NB Move Row"): Text
    begin
        exit(Got3(A) + '/' + Got3(C));
    end;

    local procedure Holders(var A: Record "NB Move Row"; Saved: Boolean; How: Text; Modify: Boolean; StepName: Text): Text
    var
        C: Record "NB Move Row";
        Res: Text;
    begin
        Start(A, Saved);
        HandOver(A, C, How, Modify);
        if StepName = '' then
            exit(Both(A, C));
        Store(C, Modify);
        Res := Both(A, C);
        case StepName of
            'calc target':
                C.CalcFields(Bin);
            'write source':
                C.Bin := A.Bin;
            'calc source':
                A.CalcFields(Bin);
        end;
        exit(Res + ' ' + Both(A, C));
    end;

    // CLAIM: a save by the second variable does not give the first one, which never saved, the saved state.
    [Test]
    procedure Blob_LoadedValueHandedOverAndSavedByTheTarget_SourceStaysLoaded()
    var
        A: Record "NB Move Row";
        How: Text;
        Ways: List of [Text];
        Modify: Boolean;
    begin
        Ways.Add('validate');
        Ways.Add('assign');
        Ways.Add('transfer');
        Ways.Add('copy');
        Ways.Add('record');
        foreach How in Ways do
            for Modify := false to true do
                Check('FFT/TTT FFT/TTT', Holders(A, false, How, Modify, 'calc source'), How + Format(Modify));
        Check('FFT/TTT FFT/TTT', Holders(Global, false, 'copy', false, 'calc source'), 'global copy');
        Check('FFT/TTT FFT/TTT', Holders(Global, false, 'copy', true, 'calc source'), 'global copy Modify');
    end;

    // CLAIM: after a save, a field write gives the target a loaded value; Copy and ':=' give it the saved one.
    [Test]
    procedure Blob_SavedValueHandedOver_WholeRecordKeepsTheStateFieldWriteDoesNot()
    var
        A: Record "NB Move Row";
    begin
        Check('TTT/FFT', Holders(A, true, 'validate', false, ''), 'validate');
        Check('TTT/FFT', Holders(A, true, 'assign', false, ''), 'assign');
        Check('TTT/FFT', Holders(A, true, 'transfer', false, ''), 'transfer');
        Check('TTT/TTT', Holders(A, true, 'copy', false, ''), 'copy');
        Check('TTT/TTT', Holders(A, true, 'record', false, ''), 'record');
        Check('TTT/TTT', Holders(Global, true, 'copy', false, ''), 'global copy');
    end;

    // CLAIM: after Copy or ':=' of a saved record, each variable's CalcFields or field write ends only its own state.
    [Test]
    procedure Blob_SavedRecordCopied_EachVariableEndsOnlyItsOwnState()
    var
        A: Record "NB Move Row";
        How: Text;
        Ways: List of [Text];
        Modify: Boolean;
    begin
        Ways.Add('copy');
        Ways.Add('record');
        foreach How in Ways do
            for Modify := false to true do begin
                Check('TTT/TTT TTT/FFT', Holders(A, true, How, Modify, 'calc target'), How + ' calc target ' + Format(Modify));
                Check('TTT/TTT TTT/FFT', Holders(A, true, How, Modify, 'write source'), How + ' write source ' + Format(Modify));
                Check('TTT/TTT FFT/TTT', Holders(A, true, How, Modify, 'calc source'), How + ' calc source ' + Format(Modify));
            end;
        Check('TTT/TTT TTT/FFT', Holders(Global, true, 'copy', false, 'calc target'), 'global copy calc target');
        Check('TTT/TTT FFT/TTT', Holders(Global, true, 'copy', false, 'calc source'), 'global copy calc source');
    end;

    local procedure TempGot3(var R: Record "NB Move Row" temporary): Text
    var
        U: Record "NB Move Row";
        L: Record "NB Move Row";
        RR: RecordRef;
        RU: RecordRef;
        RL: RecordRef;
    begin
        U.Get(2);
        L.Get(3);
        L.CalcFields(Bin);
        RR.GetTable(R);
        RU.GetTable(U);
        RL.GetTable(L);
        exit(Letter(RR.Field(2).Value = RU.Field(2).Value) + Letter(RR.Field(2).Value = RL.Field(2).Value));
    end;

    // CLAIM: a temporary record whose Blob a second variable holds gets no saved state from its Insert, and its row keeps the
    // variable's buffer. Not measured: answered as before.
    [Test]
    procedure Blob_TemporaryHandedOverAndInserted_StaysLoaded()
    var
        A: Record "NB Move Row";
        C: Record "NB Move Row" temporary;
    begin
        Start(A, false);
        C.Id := 40;
        C.Validate(Bin, A.Bin);
        C.Insert();
        Check('FT', TempGot3(C), 'temporary target');
        Check('FFT', Got3(A), 'source');
    end;
}
