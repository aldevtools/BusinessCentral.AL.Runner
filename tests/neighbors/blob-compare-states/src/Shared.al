// Two record variables that hold one Blob buffer: what an operation on one of them does to the content and to the saved
// state of both. S is the first variable (row 1 'abc', calculated, Saved adds a Modify), T the one that took the fields
// over. A sequence is a list of steps, each a side (s, t) and an action: c CalcFields, x CalcFields after a third
// variable stored 'xyz' in the row, a field := the other's field, v Validate with the other's field, f FieldRef.Value
// from the other's, t TransferFields from the other, b the field written back to itself, o CreateOutStream without a
// write, w CreateOutStream and a write of 'Q', m Modify, z Clear of the field. A cell reads, per variable, the Blob
// against row 2 ('wxyz') unread, row 3 ('abc') unread and row 3 loaded, then the content of both: SSS/TTT:s|t.
page 50828 "NB Shared Card"
{
    SourceTable = "NB Move Row";
    PageType = Card;
    layout { area(Content) { field(Id; Rec.Id) { } } }

    procedure RunSeq(Seq: Text; var S: Record "NB Move Row"): Text
    var
        Lib: Codeunit "NB Shared Lib";
    begin
        Lib.RunRec(Seq, S, Rec);
        exit(Lib.ReadPair(S, Rec));
    end;
}

codeunit 50822 "NB Shared Lib"
{
    procedure Letter(Equal: Boolean): Text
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

    procedure Seed()
    var
        Row: Record "NB Move Row";
    begin
        Row.DeleteAll();
        NewRow(1, 'abc');
        NewRow(2, 'wxyz');
        NewRow(3, 'abc');
        Commit();
    end;

    procedure ChangeRow()
    var
        X: Record "NB Move Row";
        O: OutStream;
    begin
        X.Get(1);
        X.Bin.CreateOutStream(O);
        O.WriteText('xyz');
        X.Modify();
    end;

    procedure GotRef(var R: RecordRef): Text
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

    procedure Got(var Row: Record "NB Move Row"): Text
    var
        R: RecordRef;
    begin
        R.GetTable(Row);
        exit(GotRef(R));
    end;

    procedure Content(var Row: Record "NB Move Row"): Text
    var
        I: InStream;
        Res: Text;
    begin
        if not Row.Bin.HasValue() then
            exit('-');
        Row.Bin.CreateInStream(I);
        I.ReadText(Res);
        exit(Res);
    end;

    procedure ContentRef(var R: RecordRef): Text
    var
        Tmp: Record "NB Move Row";
    begin
        Tmp.Bin := R.Field(2).Value;
        exit(Content(Tmp));
    end;

    procedure ReadPair(var S: Record "NB Move Row"; var T: Record "NB Move Row"): Text
    var
        Letters: Text;
    begin
        Letters := Got(S) + '/' + Got(T);
        exit(Letters + ':' + Content(S) + '|' + Content(T));
    end;

    procedure RecSolo(var Me: Record "NB Move Row"; A: Text): Boolean
    var
        O: OutStream;
    begin
        case A of
            'c':
                Me.CalcFields(Bin);
            'x':
                begin
                    ChangeRow();
                    Me.CalcFields(Bin);
                end;
            'b':
                Me.Bin := Me.Bin;
            'o':
                Me.Bin.CreateOutStream(O);
            'w':
                begin
                    Me.Bin.CreateOutStream(O);
                    O.WriteText('Q');
                end;
            'm':
                Me.Modify();
            'z':
                Clear(Me.Bin);
            else
                exit(false);
        end;
        exit(true);
    end;

    procedure RefSolo(var Me: RecordRef; A: Text): Boolean
    begin
        case A of
            'c':
                Me.Field(2).CalcField();
            'x':
                begin
                    ChangeRow();
                    Me.Field(2).CalcField();
                end;
            'b':
                Me.Field(2).Value := Me.Field(2).Value;
            'm':
                Me.Modify();
            else
                exit(false);
        end;
        exit(true);
    end;

    local procedure RecAct(var Me: Record "NB Move Row"; var Other: Record "NB Move Row"; A: Text)
    begin
        if RecSolo(Me, A) then
            exit;
        case A of
            'a':
                Me.Bin := Other.Bin;
            'v':
                Me.Validate(Bin, Other.Bin);
            't':
                Me.TransferFields(Other);
            else
                Error('no action %1', A);
        end;
    end;

    procedure RunRec(Seq: Text; var S: Record "NB Move Row"; var T: Record "NB Move Row")
    var
        I: Integer;
    begin
        I := 1;
        while I < StrLen(Seq) do begin
            if Seq[I] = 's' then
                RecAct(S, T, CopyStr(Seq, I + 1, 1))
            else
                RecAct(T, S, CopyStr(Seq, I + 1, 1));
            I += 2;
        end;
    end;

    local procedure RefAct(var Me: RecordRef; var Other: RecordRef; A: Text)
    begin
        if RefSolo(Me, A) then
            exit;
        case A of
            'f':
                Me.Field(2).Value := Other.Field(2).Value;
            'v':
                Me.Field(2).Validate(Other.Field(2).Value);
            else
                Error('no action %1', A);
        end;
    end;

    procedure RunRef(Seq: Text; var S: RecordRef; var T: RecordRef)
    var
        I: Integer;
    begin
        I := 1;
        while I < StrLen(Seq) do begin
            if Seq[I] = 's' then
                RefAct(S, T, CopyStr(Seq, I + 1, 1))
            else
                RefAct(T, S, CopyStr(Seq, I + 1, 1));
            I += 2;
        end;
    end;

    // S is a RecordRef, T a Record.
    procedure RunMixed(Seq: Text; var S: RecordRef; var T: Record "NB Move Row")
    var
        I: Integer;
        A: Text;
    begin
        I := 1;
        while I < StrLen(Seq) do begin
            A := CopyStr(Seq, I + 1, 1);
            if Seq[I] = 's' then begin
                if not RefSolo(S, A) then
                    if A = 'f' then
                        S.Field(2).Value := T.Bin
                    else
                        Error('no action %1', A);
            end else
                if not RecSolo(T, A) then
                    case A of
                        'a':
                            T.Bin := S.Field(2).Value;
                        'v':
                            T.Validate(Bin, S.Field(2).Value);
                        else
                            Error('no action %1', A);
                    end;
            I += 2;
        end;
    end;
}

codeunit 50825 "NB Blob Shared"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB Shared Lib";
        Given: Record "NB Move Row";
        HandlerSeq: Text;
        HandlerGot: Text;

    local procedure OpenRec(var S: Record "NB Move Row"; Saved: Boolean)
    begin
        Lib.Seed();
        Clear(S);
        S.Get(1);
        S.CalcFields(Bin);
        if Saved then
            S.Modify();
        Commit();
    end;

    local procedure OpenRef(var R: RecordRef; Saved: Boolean)
    begin
        Lib.Seed();
        R.Open(Database::"NB Move Row");
        R.Field(1).Value := 1;
        R.Find('=');
        R.Field(2).CalcField();
        if Saved then
            R.Modify();
        Commit();
    end;

    local procedure RecCell(Route: Text; Saved: Boolean; Seq: Text; WithStream: Boolean): Text
    var
        S: Record "NB Move Row";
        C: Record "NB Move Row";
        P: Page "NB Move Card";
        I: InStream;
        Res: Text;
        Read: Text;
    begin
        OpenRec(S, Saved);
        if WithStream then
            S.Bin.CreateInStream(I);
        case Route of
            'getrecord':
                begin
                    P.SetRecord(S);
                    P.RunModal();
                    P.GetRecord(C);
                end;
            'assign':
                C := S;
        end;
        Lib.RunRec(Seq, S, C);
        if WithStream then begin
            I.ReadText(Read);
            exit(Read + '!' + Lib.Content(S) + '|' + Lib.Content(C));
        end;
        Res := Lib.ReadPair(S, C);
        exit(Res);
    end;

    local procedure TypedCell(Saved: Boolean; Seq: Text): Text
    begin
        OpenRec(Given, Saved);
        HandlerSeq := Seq;
        Page.Run(Page::"NB Shared Card");
        exit(HandlerGot);
    end;

    [PageHandler]
    procedure SharedCard(var P: Page "NB Shared Card")
    begin
        P.SetRecord(Given);
        HandlerGot := P.RunSeq(HandlerSeq, Given);
    end;

    [ModalPageHandler]
    procedure CardOk(var P: TestPage "NB Move Card")
    begin
        P.OK().Invoke();
    end;

    local procedure DuplicateCell(Saved: Boolean; Seq: Text): Text
    var
        S: RecordRef;
        T: RecordRef;
        Letters: Text;
    begin
        OpenRef(S, Saved);
        T := S.Duplicate();
        Lib.RunRef(Seq, S, T);
        Letters := Lib.GotRef(S) + '/' + Lib.GotRef(T);
        exit(Letters + ':' + Lib.ContentRef(S) + '|' + Lib.ContentRef(T));
    end;

    local procedure SetTableCell(Saved: Boolean; Seq: Text): Text
    var
        S: RecordRef;
        C: Record "NB Move Row";
        Letters: Text;
    begin
        OpenRef(S, Saved);
        S.SetTable(C, false);
        Lib.RunMixed(Seq, S, C);
        Letters := Lib.GotRef(S) + '/' + Lib.Got(C);
        exit(Letters + ':' + Lib.ContentRef(S) + '|' + Lib.Content(C));
    end;

    local procedure Cell(Route: Text; Saved: Boolean; Seq: Text): Text
    begin
        case Route of
            'getrecord', 'assign':
                exit(RecCell(Route, Saved, Seq, false));
            'getrecord-stream':
                exit(RecCell('getrecord', Saved, Seq, true));
            'assign-stream':
                exit(RecCell('assign', Saved, Seq, true));
            'typed':
                exit(TypedCell(Saved, Seq));
            'duplicate':
                exit(DuplicateCell(Saved, Seq));
            'settable':
                exit(SetTableCell(Saved, Seq));
        end;
    end;

    local procedure Matrix(Route: Text; Saved: Boolean; Seqs: Text; Expected: Text)
    var
        Res: Text;
        Seq: Text;
    begin
        foreach Seq in Seqs.Split(',') do
            Res += Seq + '=' + Cell(Route, Saved, Seq) + ' ';
        if Res <> Expected then
            Error('%1 %2: got %3', Route, Saved, Res);
    end;

    local procedure RecSeqs(): Text
    begin
        exit(',tc,tx,sx,ta,tv,tt,tb,sb,to,tw,so,sw,tm,tz,sz,tasw,tatw,tvsw,tvtw,ttsw,tttw,tbsw,tbtw,sbtw,satw,tasx,tatx,txsc,tosw');
    end;

    local procedure StreamSeqs(): Text
    begin
        exit(',tc,tx,ta,tm,tw,sm');
    end;

    local procedure RefSeqs(): Text
    begin
        exit(',tc,tx,sx,tf,tv,tb,sb,tm,sm,tfsx,tftx,tvsx,tbsx,tbtx,sftx,txsc');
    end;

    local procedure MixedSeqs(): Text
    begin
        exit(',tc,tx,sx,ta,tv,tb,sb,sf,to,tw,tm,tz,tatw,tasx,tvtw,sftw,tbtw,sbtw');
    end;

    [Test]
    [HandlerFunctions('CardOk')]
    procedure Shared_GetRecord_Unsaved()
    begin
        Matrix('getrecord', false, RecSeqs(), '=FFT/TTF:abc| tc=FFT/FFT:abc|abc tx=FFT/FFF:abc|xyz sx=FFF/TTF:xyz| ta=FFT/FFT:abc|abc tv=FFT/FFT:abc|abc tt=FFT/FFT:abc|abc tb=FFT/TTF:abc| sb=FFT/TTF:abc| to=FFT/TTF:abc| tw=FFT/FFF:abc|Q so=FFT/TTF:abc| sw=FFF/TTF:Qbc| tm=FFT/TTF:abc| tz=FFT/FFF:abc|- sz=FFF/TTF:-| tasw=FFF/FFT:Qbc|abc tatw=FFT/FFF:abc|Qbc tvsw=FFF/FFT:Qbc|abc tvtw=FFT/FFF:abc|Qbc ttsw=FFF/FFT:Qbc|abc tttw=FFT/FFF:abc|Qbc tbsw=FFF/TTF:Qbc| tbtw=FFT/FFF:abc|Q sbtw=FFT/FFF:abc|Q satw=FFF/FFF:-|Q tasx=FFF/FFT:xyz|abc tatx=FFT/FFF:abc|xyz txsc=FFF/FFF:xyz|xyz tosw=FFF/TTF:Qbc| ');
    end;

    [Test]
    [HandlerFunctions('CardOk')]
    procedure Shared_GetRecord_Saved()
    begin
        Matrix('getrecord', true, RecSeqs(), '=TTT/TTF:abc| tc=TTT/FFT:abc|abc tx=TTT/FFF:abc|xyz sx=FFF/TTF:xyz| ta=TTT/FFT:abc|abc tv=TTT/FFT:abc|abc tt=TTT/FFT:abc|abc tb=TTT/TTF:abc| sb=FFT/TTF:abc| to=TTT/TTF:abc| tw=TTT/FFF:abc|Q so=TTT/TTF:abc| sw=FFF/TTF:Qbc| tm=TTT/TTF:abc| tz=TTT/FFF:abc|- sz=FFF/TTF:-| tasw=FFF/FFT:Qbc|abc tatw=TTT/FFF:abc|Qbc tvsw=FFF/FFT:Qbc|abc tvtw=TTT/FFF:abc|Qbc ttsw=FFF/FFT:Qbc|abc tttw=TTT/FFF:abc|Qbc tbsw=FFF/TTF:Qbc| tbtw=TTT/FFF:abc|Q sbtw=FFT/FFF:abc|Q satw=FFF/FFF:-|Q tasx=FFF/FFT:xyz|abc tatx=TTT/FFF:abc|xyz txsc=FFF/FFF:xyz|xyz tosw=FFF/TTF:Qbc| ');
    end;

    [Test]
    procedure Shared_Assign_Unsaved()
    begin
        Matrix('assign', false, RecSeqs(), '=FFT/FFT:abc|abc tc=FFT/FFT:abc|abc tx=FFT/FFF:abc|xyz sx=FFF/FFT:xyz|abc ta=FFT/FFT:abc|abc tv=FFT/FFT:abc|abc tt=FFT/FFT:abc|abc tb=FFT/FFT:abc|abc sb=FFT/FFT:abc|abc to=FFT/FFT:abc|abc tw=FFT/FFF:abc|Qbc so=FFT/FFT:abc|abc sw=FFF/FFT:Qbc|abc tm=FFT/TTT:abc|abc tz=FFT/FFF:abc|- sz=FFF/FFT:-|abc tasw=FFF/FFT:Qbc|abc tatw=FFT/FFF:abc|Qbc tvsw=FFF/FFT:Qbc|abc tvtw=FFT/FFF:abc|Qbc ttsw=FFF/FFT:Qbc|abc tttw=FFT/FFF:abc|Qbc tbsw=FFF/FFT:Qbc|abc tbtw=FFT/FFF:abc|Qbc sbtw=FFT/FFF:abc|Qbc satw=FFT/FFF:abc|Qbc tasx=FFF/FFT:xyz|abc tatx=FFT/FFF:abc|xyz txsc=FFF/FFF:xyz|xyz tosw=FFF/FFT:Qbc|abc ');
    end;

    [Test]
    procedure Shared_Assign_Saved()
    begin
        Matrix('assign', true, RecSeqs(), '=TTT/TTT:abc|abc tc=TTT/FFT:abc|abc tx=TTT/FFF:abc|xyz sx=FFF/TTT:xyz|abc ta=TTT/FFT:abc|abc tv=TTT/FFT:abc|abc tt=TTT/FFT:abc|abc tb=TTT/FFT:abc|abc sb=FFT/TTT:abc|abc to=TTT/TTT:abc|abc tw=TTT/FFF:abc|Qbc so=TTT/TTT:abc|abc sw=FFF/TTT:Qbc|abc tm=TTT/TTT:abc|abc tz=TTT/FFF:abc|- sz=FFF/TTT:-|abc tasw=FFF/FFT:Qbc|abc tatw=TTT/FFF:abc|Qbc tvsw=FFF/FFT:Qbc|abc tvtw=TTT/FFF:abc|Qbc ttsw=FFF/FFT:Qbc|abc tttw=TTT/FFF:abc|Qbc tbsw=FFF/FFT:Qbc|abc tbtw=TTT/FFF:abc|Qbc sbtw=FFT/FFF:abc|Qbc satw=FFT/FFF:abc|Qbc tasx=FFF/FFT:xyz|abc tatx=TTT/FFF:abc|xyz txsc=FFF/FFF:xyz|xyz tosw=FFF/TTT:Qbc|abc ');
    end;

    [Test]
    [HandlerFunctions('SharedCard')]
    procedure Shared_Typed_Unsaved()
    begin
        Matrix('typed', false, RecSeqs(), '=FFT/FFT:abc|abc tc=FFT/FFT:abc|abc tx=FFT/FFF:abc|xyz sx=FFF/FFT:xyz|abc ta=FFT/FFT:abc|abc tv=FFT/FFT:abc|abc tt=FFT/FFT:abc|abc tb=FFT/FFT:abc|abc sb=FFT/FFT:abc|abc to=FFT/FFT:abc|abc tw=FFT/FFF:abc|Qbc so=FFT/FFT:abc|abc sw=FFF/FFT:Qbc|abc tm=FFT/TTT:abc|abc tz=FFT/FFF:abc|- sz=FFF/FFT:-|abc tasw=FFF/FFT:Qbc|abc tatw=FFT/FFF:abc|Qbc tvsw=FFF/FFT:Qbc|abc tvtw=FFT/FFF:abc|Qbc ttsw=FFF/FFT:Qbc|abc tttw=FFT/FFF:abc|Qbc tbsw=FFF/FFT:Qbc|abc tbtw=FFT/FFF:abc|Qbc sbtw=FFT/FFF:abc|Qbc satw=FFT/FFF:abc|Qbc tasx=FFF/FFT:xyz|abc tatx=FFT/FFF:abc|xyz txsc=FFF/FFF:xyz|xyz tosw=FFF/FFT:Qbc|abc ');
    end;

    [Test]
    [HandlerFunctions('SharedCard')]
    procedure Shared_Typed_Saved()
    begin
        Matrix('typed', true, RecSeqs(), '=TTT/TTT:abc|abc tc=TTT/FFT:abc|abc tx=TTT/FFF:abc|xyz sx=FFF/TTT:xyz|abc ta=TTT/FFT:abc|abc tv=TTT/FFT:abc|abc tt=TTT/FFT:abc|abc tb=TTT/FFT:abc|abc sb=FFT/TTT:abc|abc to=TTT/TTT:abc|abc tw=TTT/FFF:abc|Qbc so=TTT/TTT:abc|abc sw=FFF/TTT:Qbc|abc tm=TTT/TTT:abc|abc tz=TTT/FFF:abc|- sz=FFF/TTT:-|abc tasw=FFF/FFT:Qbc|abc tatw=TTT/FFF:abc|Qbc tvsw=FFF/FFT:Qbc|abc tvtw=TTT/FFF:abc|Qbc ttsw=FFF/FFT:Qbc|abc tttw=TTT/FFF:abc|Qbc tbsw=FFF/FFT:Qbc|abc tbtw=TTT/FFF:abc|Qbc sbtw=FFT/FFF:abc|Qbc satw=FFT/FFF:abc|Qbc tasx=FFF/FFT:xyz|abc tatx=TTT/FFF:abc|xyz txsc=FFF/FFF:xyz|xyz tosw=FFF/TTT:Qbc|abc ');
    end;

    [Test]
    [HandlerFunctions('CardOk')]
    procedure Shared_GetRecord_Stream_Unsaved()
    begin
        Matrix('getrecord-stream', false, StreamSeqs(), '=abc!abc| tc=abc!abc|abc tx=abc!abc|xyz ta=abc!abc|abc tm=abc!abc| tw=abc!abc|Q sm=abc!abc| ');
    end;

    [Test]
    [HandlerFunctions('CardOk')]
    procedure Shared_GetRecord_Stream_Saved()
    begin
        Matrix('getrecord-stream', true, StreamSeqs(), '=abc!abc| tc=abc!abc|abc tx=abc!abc|xyz ta=abc!abc|abc tm=abc!abc| tw=abc!abc|Q sm=abc!abc| ');
    end;

    [Test]
    procedure Shared_Assign_Stream_Unsaved()
    begin
        Matrix('assign-stream', false, StreamSeqs(), '=abc!abc|abc tc=abc!abc|abc tx=abc!abc|xyz ta=abc!abc|abc tm=abc!abc|abc tw=abc!abc|Qbc sm=abc!abc|abc ');
    end;

    [Test]
    procedure Shared_Assign_Stream_Saved()
    begin
        Matrix('assign-stream', true, StreamSeqs(), '=abc!abc|abc tc=abc!abc|abc tx=abc!abc|xyz ta=abc!abc|abc tm=abc!abc|abc tw=abc!abc|Qbc sm=abc!abc|abc ');
    end;

    [Test]
    procedure Shared_Duplicate_Unsaved()
    begin
        Matrix('duplicate', false, RefSeqs(), '=FFT/FFT:abc|abc tc=FFT/FFT:abc|abc tx=FFT/FFF:abc|xyz sx=FFF/FFT:xyz|abc tf=FFT/FFT:abc|abc tv=FFT/FFT:abc|abc tb=FFT/FFT:abc|abc sb=FFT/FFT:abc|abc tm=FFT/TTT:abc|abc sm=TTT/FFT:abc|abc tfsx=FFF/FFT:xyz|abc tftx=FFT/FFF:abc|xyz tvsx=FFF/FFT:xyz|abc tbsx=FFF/FFT:xyz|abc tbtx=FFT/FFF:abc|xyz sftx=FFT/FFF:abc|xyz txsc=FFF/FFF:xyz|xyz ');
    end;

    [Test]
    procedure Shared_Duplicate_Saved()
    begin
        Matrix('duplicate', true, RefSeqs(), '=TTT/TTT:abc|abc tc=TTT/FFT:abc|abc tx=TTT/FFF:abc|xyz sx=FFF/TTT:xyz|abc tf=TTT/FFT:abc|abc tv=TTT/FFT:abc|abc tb=TTT/FFT:abc|abc sb=FFT/TTT:abc|abc tm=TTT/TTT:abc|abc sm=TTT/TTT:abc|abc tfsx=FFF/FFT:xyz|abc tftx=TTT/FFF:abc|xyz tvsx=FFF/FFT:xyz|abc tbsx=FFF/FFT:xyz|abc tbtx=TTT/FFF:abc|xyz sftx=FFT/FFF:abc|xyz txsc=FFF/FFF:xyz|xyz ');
    end;

    [Test]
    procedure Shared_SetTable_Unsaved()
    begin
        Matrix('settable', false, MixedSeqs(), '=FFT/FFT:abc|abc tc=FFT/FFT:abc|abc tx=FFT/FFF:abc|xyz sx=FFF/FFT:xyz|abc ta=FFT/FFT:abc|abc tv=FFT/FFT:abc|abc tb=FFT/FFT:abc|abc sb=FFT/FFT:abc|abc sf=FFT/FFT:abc|abc to=FFT/FFT:abc|abc tw=FFT/FFF:abc|Qbc tm=FFT/TTT:abc|abc tz=FFT/FFF:abc|- tatw=FFT/FFF:abc|Qbc tasx=FFF/FFT:xyz|abc tvtw=FFT/FFF:abc|Qbc sftw=FFT/FFF:abc|Qbc tbtw=FFT/FFF:abc|Qbc sbtw=FFT/FFF:abc|Qbc ');
    end;

    [Test]
    procedure Shared_SetTable_Saved()
    begin
        Matrix('settable', true, MixedSeqs(), '=TTT/TTT:abc|abc tc=TTT/FFT:abc|abc tx=TTT/FFF:abc|xyz sx=FFF/TTT:xyz|abc ta=TTT/FFT:abc|abc tv=TTT/FFT:abc|abc tb=TTT/FFT:abc|abc sb=FFT/TTT:abc|abc sf=FFT/TTT:abc|abc to=TTT/TTT:abc|abc tw=TTT/FFF:abc|Qbc tm=TTT/TTT:abc|abc tz=TTT/FFF:abc|- tatw=TTT/FFF:abc|Qbc tasx=FFF/FFT:xyz|abc tvtw=TTT/FFF:abc|Qbc sftw=FFT/FFF:abc|Qbc tbtw=TTT/FFF:abc|Qbc sbtw=FFT/FFF:abc|Qbc ');
    end;
}
