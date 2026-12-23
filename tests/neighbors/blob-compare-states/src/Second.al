// Routes by which a second variable takes over a Blob without a move of the Blob: SetTable(Rec, false), GetTable of a
// Variant that holds a RecordRef, RecordRef.Duplicate and Page.GetRecord. S is the source, T the second variable. Each
// pair of letters is one variable's Blob through FieldRef.Value against row 2 ('wxyz') unread, row 3 ('abc') unread and
// row 3 loaded: S3/T3. A step saves or calculates one of the two, each on a fresh pair: ti, tm, tc on T, si, sm, sc on S.
page 50825 "NB Move Card"
{
    SourceTable = "NB Move Row";
    PageType = Card;
    layout { area(Content) { field(Id; Rec.Id) { } } }
}

page 50826 "NB Move Card Modify"
{
    SourceTable = "NB Move Row";
    PageType = Card;
    layout { area(Content) { field(Id; Rec.Id) { } } }

    trigger OnOpenPage()
    begin
        Rec.Modify();
    end;
}

codeunit 50824 "NB Blob Second"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Letter(Equal: Boolean): Text
    begin
        if Equal then
            exit('T');
        exit('F');
    end;

    local procedure NewRow(Id: Integer; Content: Text)
    var
        Row: Record "NB Move Row";
        O: OutStream;
    begin
        Row.Id := Id;
        Row.Bin.CreateOutStream(O);
        O.WriteText(Content);
        Row.Insert();
    end;

    local procedure Seed()
    var
        Row: Record "NB Move Row";
    begin
        Row.DeleteAll();
        NewRow(1, 'abc');
        NewRow(2, 'wxyz');
        NewRow(3, 'abc');
        Commit();
    end;

    local procedure GotRef(var R: RecordRef): Text
    var
        U: Record "NB Move Row";
        S: Record "NB Move Row";
        L: Record "NB Move Row";
        RU: RecordRef;
        RS: RecordRef;
        RL: RecordRef;
    begin
        U.Get(2);
        S.Get(3);
        L.Get(3);
        L.CalcFields(Bin);
        RU.GetTable(U);
        RS.GetTable(S);
        RL.GetTable(L);
        exit(Letter(R.Field(2).Value = RU.Field(2).Value) + Letter(R.Field(2).Value = RS.Field(2).Value) +
            Letter(R.Field(2).Value = RL.Field(2).Value));
    end;

    local procedure Got(var Row: Record "NB Move Row"): Text
    var
        R: RecordRef;
    begin
        R.GetTable(Row);
        exit(GotRef(R));
    end;

    // Row 1 ('abc') read and calculated; Saved adds a Modify.
    local procedure OpenRef(var R: RecordRef; Saved: Boolean)
    begin
        Seed();
        R.Open(Database::"NB Move Row");
        R.Field(1).Value := 1;
        R.Find('=');
        R.Field(2).CalcField();
        if Saved then
            R.Modify();
    end;

    local procedure StepRef(var R: RecordRef; Op: Text; Id: Integer)
    begin
        case Op of
            'i':
                begin
                    R.Field(1).Value := Id;
                    R.Insert();
                end;
            'm':
                R.Modify();
            'c':
                R.Field(2).CalcField();
        end;
    end;

    local procedure StepRec(var Row: Record "NB Move Row"; Op: Text; Id: Integer)
    begin
        case Op of
            'i':
                begin
                    Row.Id := Id;
                    Row.Insert();
                end;
            'm':
                Row.Modify();
            'c':
                Row.CalcFields(Bin);
        end;
    end;

    local procedure SetTableFalse(Saved: Boolean; Side: Text; Op: Text): Text
    var
        C: Record "NB Move Row";
        S: RecordRef;
    begin
        OpenRef(S, Saved);
        S.SetTable(C, false);
        if Side = 't' then
            StepRec(C, Op, 40);
        if Side = 's' then
            StepRef(S, Op, 41);
        exit(GotRef(S) + '/' + Got(C));
    end;

    local procedure VariantGetTable(Saved: Boolean; Side: Text; Op: Text): Text
    var
        S: RecordRef;
        T: RecordRef;
        V: Variant;
    begin
        OpenRef(S, Saved);
        V := S;
        T.GetTable(V);
        if Side = 't' then
            StepRef(T, Op, 40);
        if Side = 's' then
            StepRef(S, Op, 41);
        exit(GotRef(S) + '/' + GotRef(T));
    end;

    local procedure Duplicate(Saved: Boolean; Side: Text; Op: Text): Text
    var
        S: RecordRef;
        T: RecordRef;
    begin
        OpenRef(S, Saved);
        T := S.Duplicate();
        if Side = 't' then
            StepRef(T, Op, 40);
        if Side = 's' then
            StepRef(S, Op, 41);
        exit(GotRef(S) + '/' + GotRef(T));
    end;

    local procedure GetRecord(Saved: Boolean; Side: Text; Op: Text): Text
    var
        S: Record "NB Move Row";
        C: Record "NB Move Row";
        P: Page "NB Move Card";
    begin
        Seed();
        S.Get(1);
        S.CalcFields(Bin);
        if Saved then
            S.Modify();
        Commit();
        P.SetRecord(S);
        P.RunModal();
        P.GetRecord(C);
        if Side = 't' then
            StepRec(C, Op, 40);
        if Side = 's' then
            StepRec(S, Op, 41);
        exit(Got(S) + '/' + Got(C));
    end;

    // The page's Rec is the second variable: its OnOpenPage saves the record SetRecord gave it.
    local procedure PageModify(Saved: Boolean): Text
    var
        S: Record "NB Move Row";
        P: Page "NB Move Card Modify";
    begin
        Seed();
        S.Get(1);
        S.CalcFields(Bin);
        if Saved then
            S.Modify();
        Commit();
        P.SetRecord(S);
        P.RunModal();
        exit(Got(S));
    end;

    // A stream opened before a second variable took the Blob over and went away still writes into the record after its Insert.
    local procedure StreamAfter(How: Text): Text
    var
        A: Record "NB Move Row";
        C: Record "NB Move Row";
        S: RecordRef;
        O: OutStream;
        I: InStream;
        T: Text;
    begin
        Seed();
        A.Id := 50;
        A.Bin.CreateOutStream(O);
        O.WriteText('ab');
        case How of
            'gettable':
                S.GetTable(A);
            'settable':
                begin
                    S.GetTable(A);
                    S.SetTable(C, false);
                end;
            'record':
                C := A;
            'copy':
                C.Copy(A);
        end;
        Clear(C);
        S.Close();
        A.Insert();
        O.WriteText('cd');
        A.Modify();
        A.Get(50);
        A.CalcFields(Bin);
        A.Bin.CreateInStream(I);
        I.ReadText(T);
        exit(T);
    end;

    [Test]
    [HandlerFunctions('CardModifyOk')]
    procedure Blob_Second_PageModifiesItsRec()
    var
        Res: Text;
    begin
        Res := PageModify(false) + ' ' + PageModify(true);
        if Res <> 'FFT TTT' then
            Error('page: got %1', Res);
    end;

    [ModalPageHandler]
    procedure CardModifyOk(var P: TestPage "NB Move Card Modify")
    begin
        P.OK().Invoke();
    end;

    [Test]
    procedure Blob_Second_StreamStaysWithTheRecord()
    var
        Res: Text;
    begin
        Res := 'none ' + StreamAfter('') + ' gettable ' + StreamAfter('gettable') + ' settable ' + StreamAfter('settable') +
            ' record ' + StreamAfter('record') + ' copy ' + StreamAfter('copy');
        if Res <> 'none abcd gettable abcd settable abcd record abcd copy abcd' then
            Error('stream: got %1', Res);
    end;

    local procedure Cell(Route: Text; Saved: Boolean; Side: Text; Op: Text): Text
    begin
        case Route of
            'settable':
                exit(SetTableFalse(Saved, Side, Op));
            'variant':
                exit(VariantGetTable(Saved, Side, Op));
            'duplicate':
                exit(Duplicate(Saved, Side, Op));
            'getrecord':
                exit(GetRecord(Saved, Side, Op));
        end;
    end;

    local procedure Matrix(Route: Text; Expected: Text)
    var
        Res: Text;
        Saved: Boolean;
        Side: Text;
        Op: Text;
        SideNo: Integer;
        OpNo: Integer;
    begin
        for Saved := false to true do begin
            Res += Format(Saved, 0, 9) + ': ' + Cell(Route, Saved, '', '');
            for SideNo := 1 to 2 do
                for OpNo := 1 to 3 do begin
                    Side := CopyStr('ts', SideNo, 1);
                    Op := CopyStr('imc', OpNo, 1);
                    Res += ' ' + Side + Op + ' ' + Cell(Route, Saved, Side, Op);
                end;
            Res += '; ';
        end;
        if Res <> Expected then
            Error('%1: got %2', Route, Res);
    end;

    // CLAIM: the second variable's save or CalcFields changes only its own saved state.
    [Test]
    procedure Blob_Second_SetTableWithoutShare()
    begin
        Matrix('settable',
            'false: FFT/FFT ti FFT/TTT tm FFT/TTT tc FFT/FFT si TTT/FFT sm TTT/FFT sc FFT/FFT; ' +
            'true: TTT/TTT ti TTT/TTT tm TTT/TTT tc TTT/FFT si TTT/TTT sm TTT/TTT sc FFT/TTT; ');
    end;

    [Test]
    procedure Blob_Second_GetTableOfVariantRecordRef()
    begin
        Matrix('variant',
            'false: FFT/FFT ti FFT/TTT tm FFT/TTT tc FFT/FFT si TTT/FFT sm TTT/FFT sc FFT/FFT; ' +
            'true: TTT/TTT ti TTT/TTT tm TTT/TTT tc TTT/FFT si TTT/TTT sm TTT/TTT sc FFT/TTT; ');
    end;

    [Test]
    procedure Blob_Second_Duplicate()
    begin
        Matrix('duplicate',
            'false: FFT/FFT ti FFT/TTT tm FFT/TTT tc FFT/FFT si TTT/FFT sm TTT/FFT sc FFT/FFT; ' +
            'true: TTT/TTT ti TTT/TTT tm TTT/TTT tc TTT/FFT si TTT/TTT sm TTT/TTT sc FFT/TTT; ');
    end;

    [Test]
    [HandlerFunctions('CardOk')]
    procedure Blob_Second_PageGetRecord()
    begin
        Matrix('getrecord',
            'false: FFT/TTF ti FFT/TTF tm FFT/TTF tc FFT/FFT si TTT/TTF sm TTT/TTF sc FFT/TTF; ' +
            'true: TTT/TTF ti TTT/TTF tm TTT/TTF tc TTT/FFT si TTT/TTF sm TTT/TTF sc FFT/TTF; ');
    end;

    [ModalPageHandler]
    procedure CardOk(var P: TestPage "NB Move Card")
    begin
        P.OK().Invoke();
    end;
}
