page 50820 "NB State Card"
{
    SourceTable = "NB Move Row";
    PageType = Card;
    layout { area(Content) { field(Id; Rec.Id) { } } }

    procedure Prep(Content: Text)
    var
        Lib: Codeunit "NB State Lib";
    begin
        if Rec.IsTemporary() then
            Lib.FillTemp(Rec, Content);
    end;

    procedure RunSeq(Seq: Text; F: Integer; var S: Record "NB Move Row"): Text
    var
        Lib: Codeunit "NB State Lib";
    begin
        Lib.RunRR(Seq, F, S, Rec);
        exit(Lib.PairRR(F, S, Rec));
    end;

    procedure ByVal(P: Record "NB Move Row"; var S: Record "NB Move Row"; F: Integer; Seq: Text): Text
    var
        Lib: Codeunit "NB State Lib";
    begin
        Lib.RunRR(Seq, F, S, P);
        exit(Lib.PairRR(F, S, P));
    end;
}

page 50821 "NB State Temp Card"
{
    SourceTable = "NB Move Row";
    SourceTableTemporary = true;
    PageType = Card;
    layout { area(Content) { field(Id; Rec.Id) { } } }

    procedure Prep(Content: Text)
    var
        Lib: Codeunit "NB State Lib";
    begin
        if Rec.IsTemporary() then
            Lib.FillTemp(Rec, Content);
    end;

    procedure RunSeq(Seq: Text; F: Integer; var S: Record "NB Move Row"): Text
    var
        Lib: Codeunit "NB State Lib";
    begin
        Lib.RunRR(Seq, F, S, Rec);
        exit(Lib.PairRR(F, S, Rec));
    end;

    procedure ByVal(P: Record "NB Move Row"; var S: Record "NB Move Row"; F: Integer; Seq: Text): Text
    var
        Lib: Codeunit "NB State Lib";
    begin
        Lib.RunRR(Seq, F, S, P);
        exit(Lib.PairRR(F, S, P));
    end;
}

page 50823 "NB State Part"
{
    SourceTable = "NB Move Row";
    PageType = ListPart;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } } }

    // The page's own record is the giver.
    procedure Open(St: Text; F: Integer)
    var
        Opener: Codeunit "NB State Open";
    begin
        Opener.OpenRec(Rec, St, F);
    end;

    procedure RunGive(Seq: Text; F: Integer; var T: Record "NB Move Row"): Text
    var
        Lib: Codeunit "NB State Lib";
    begin
        Lib.RunRR(Seq, F, Rec, T);
        exit(Lib.PairRR(F, Rec, T));
    end;

    procedure RunTake(Seq: Text; F: Integer; var S: Record "NB Move Row"): Text
    var
        Lib: Codeunit "NB State Lib";
    begin
        Lib.RunRR(Seq, F, S, Rec);
        exit(Lib.PairRR(F, S, Rec));
    end;
}

page 50822 "NB State Host"
{
    SourceTable = "NB Move Row";
    PageType = Card;
    layout { area(Content) { field(Id; Rec.Id) { } part(Sub; "NB State Part") { } } }

    procedure PartGet(St: Text; Seq: Text; F: Integer; var T: Record "NB Move Row"): Text
    begin
        CurrPage.Sub.Page.Open(St, F);
        CurrPage.Sub.Page.GetRecord(T);
        exit(CurrPage.Sub.Page.RunGive(Seq, F, T));
    end;

    procedure PartSet(Seq: Text; F: Integer; var S: Record "NB Move Row"): Text
    begin
        CurrPage.Sub.Page.SetRecord(S);
        exit(CurrPage.Sub.Page.RunTake(Seq, F, S));
    end;
}

codeunit 50825 "NB State Events"
{
    [IntegrationEvent(false, false)]
    procedure OnGive(P: Record "NB Move Row"; var S: Record "NB Move Row"; F: Integer; Seq: Text; var Res: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnGiveTemp(P: Record "NB Move Row" temporary; var S: Record "NB Move Row"; F: Integer; Seq: Text; var Res: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnGiveTwo(P: Record "NB Move Row"; var S: Record "NB Move Row"; F: Integer; Seq: Text; var Step: Integer; var Res: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnGiveRef(P: RecordRef; var S: RecordRef; F: Integer; Seq: Text; var Base: Record "NB Move Row"; var Res: Text)
    begin
    end;
}

codeunit 50829 "NB State Box"
{
    SingleInstance = true;

    var
        On: Boolean;
        Field: Integer;
        Action: Text;
        Got: Text;

    procedure Start(F: Integer; A: Text)
    begin
        On := true;
        Field := F;
        Action := A;
        Got := '';
    end;

    procedure Stop(): Text
    begin
        On := false;
        exit(Got);
    end;

    procedure Take(var P: Record "NB Move Row")
    var
        Lib: Codeunit "NB State Lib";
    begin
        if not On then
            exit;
        On := false;
        if Action <> '' then
            Lib.Act(P, Field, CopyStr(Action, 2, 1));
        Got := Lib.Got(P, Field) + ':' + Lib.Content(P, Field);
    end;
}

codeunit 50824 "NB State Subscribers"
{
    var
        Lib: Codeunit "NB State Lib";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB State Events", OnGive, '', false, false)]
    local procedure TakeGive(P: Record "NB Move Row"; var S: Record "NB Move Row"; F: Integer; Seq: Text; var Res: Text)
    begin
        Lib.RunRR(Seq, F, S, P);
        Res := Lib.PairRR(F, S, P);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB State Events", OnGiveTemp, '', false, false)]
    local procedure TakeGiveTemp(P: Record "NB Move Row" temporary; var S: Record "NB Move Row"; F: Integer; Seq: Text; var Res: Text)
    begin
        Lib.RunRR(Seq, F, S, P);
        Res := Lib.PairRR(F, S, P);
    end;

    // Two subscribers of one event: the first to run does the steps on its record, the second one reads its own.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB State Events", OnGiveTwo, '', false, false)]
    local procedure TakeTwoA(P: Record "NB Move Row"; var S: Record "NB Move Row"; F: Integer; Seq: Text; var Step: Integer; var Res: Text)
    begin
        Two(P, S, F, Seq, Step, Res);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB State Events", OnGiveTwo, '', false, false)]
    local procedure TakeTwoB(P: Record "NB Move Row"; var S: Record "NB Move Row"; F: Integer; Seq: Text; var Step: Integer; var Res: Text)
    begin
        Two(P, S, F, Seq, Step, Res);
    end;

    local procedure Two(var P: Record "NB Move Row"; var S: Record "NB Move Row"; F: Integer; Seq: Text; var Step: Integer; var Res: Text)
    begin
        Step += 1;
        if Step = 1 then
            Lib.RunRR(Seq, F, S, P)
        else
            Res := Lib.PairRR(F, S, P);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB State Events", OnGiveRef, '', false, false)]
    local procedure TakeRef(P: RecordRef; var S: RecordRef; F: Integer; Seq: Text; var Base: Record "NB Move Row"; var Res: Text)
    begin
        Lib.RunFF(Seq, F, S, P, Base);
        Res := Lib.PairFF(F, S, P);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NB Move Row", OnAfterModifyEvent, '', false, false)]
    local procedure TakeTable(Rec: Record "NB Move Row"; xRec: Record "NB Move Row"; RunTrigger: Boolean)
    var
        Box: Codeunit "NB State Box";
    begin
        Box.Take(Rec);
    end;
}

codeunit 50828 "NB State Open"
{
    var
        Lib: Codeunit "NB State Lib";

    procedure SeedText(St: Text): Text
    begin
        if St in ['e', 'f'] then
            exit('');
        exit('abc');
    end;

    procedure OpenRec(var S: Record "NB Move Row"; St: Text; F: Integer)
    begin
        Lib.Seed(SeedText(St));
        if S.IsTemporary() then
            Lib.FillTemp(S, SeedText(St))
        else
            Clear(S);
        S.Get(1);
        case St of
            'l', 'e':
                Lib.CalcF(S, F);
            's', 'f':
                begin
                    Lib.CalcF(S, F);
                    S.Modify();
                end;
            'w':
                Lib.WriteF(S, F, 'W');
        end;
        Commit();
    end;

    // The written state of a RecordRef is a field write from a record that wrote 'W'.
    procedure OpenRef(var R: RecordRef; St: Text; F: Integer; Temp: Boolean; var Base: Record "NB Move Row")
    var
        Tmp: Record "NB Move Row";
    begin
        Lib.Seed(SeedText(St));
        if Temp then begin
            Lib.FillTemp(Base, SeedText(St));
            R.GetTable(Base);
        end else
            R.Open(Database::"NB Move Row");
        R.Field(1).Value := 1;
        R.Find('=');
        case St of
            'l', 'e':
                R.Field(F).CalcField();
            's', 'f':
                begin
                    R.Field(F).CalcField();
                    R.Modify();
                end;
            'w':
                begin
                    Lib.WriteF(Tmp, F, 'W');
                    Lib.SetFR(R, Tmp, F);
                end;
        end;
        Commit();
    end;

}

codeunit 50827 "NB Blob Moves"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB State Lib";
        Opener: Codeunit "NB State Open";
        Events: Codeunit "NB State Events";
        Given: Record "NB Move Row";
        GivenT: Record "NB Move Row" temporary;
        HRoute: Text;
        HState: Text;
        HSeq: Text;
        HGot: Text;
        HF: Integer;
        HTemp: Boolean;
        HTempT: Boolean;

    local procedure ByTemp(P: Record "NB Move Row" temporary; var S: Record "NB Move Row"; F: Integer; Seq: Text): Text
    begin
        Lib.RunRR(Seq, F, S, P);
        exit(Lib.PairRR(F, S, P));
    end;

    local procedure ByArr(P: array[2] of Record "NB Move Row"; var S: Record "NB Move Row"; F: Integer; Seq: Text): Text
    begin
        Lib.RunRR(Seq, F, S, P[1]);
        exit(Lib.PairRR(F, S, P[1]));
    end;

    local procedure ByRef(P: RecordRef; var S: RecordRef; F: Integer; Seq: Text; var Base: Record "NB Move Row"): Text
    begin
        Lib.RunFF(Seq, F, S, P, Base);
        exit(Lib.PairFF(F, S, P));
    end;

    local procedure GiveRef(var S: RecordRef): RecordRef
    begin
        exit(S);
    end;

    local procedure DoRR(Route: Text; St: Text; F: Integer; Seq: Text; var S: Record "NB Move Row"; var C: Record "NB Move Row"): Text
    var
        Arr: array[2] of Record "NB Move Row";
        Arr2: array[2] of Record "NB Move Row";
        W: Record "NB Move Row";
        Box: Codeunit "NB State Box";
        P: Page "NB State Card";
        Letters: Text;
        Res: Text;
        Step: Integer;
    begin
        Opener.OpenRec(S, St, F);
        if C.IsTemporary() then
            Lib.FillTemp(C, Opener.SeedText(St));
        case Route of
            'copyshare', 'copyshareerr':
                C.Copy(S, true);
            'eventval':
                begin
                    Events.OnGive(S, S, F, Seq, Res);
                    exit(Res);
                end;
            'eventtemp':
                begin
                    Events.OnGiveTemp(S, S, F, Seq, Res);
                    exit(Res);
                end;
            'eventtwo':
                begin
                    Events.OnGiveTwo(S, S, F, Seq, Step, Res);
                    exit(Res);
                end;
            'tableevent':
                begin
                    Box.Start(F, Seq);
                    S.Modify();
                    Res := Box.Stop();
                    Letters := Lib.Got(S, F);
                    exit(Letters + ':' + Lib.Content(S, F) + '|' + Res);
                end;
            'paramtemp':
                exit(ByTemp(S, S, F, Seq));
            'pageparam':
                exit(P.ByVal(S, S, F, Seq));
            'arrparam':
                begin
                    Arr[1] := S;
                    exit(ByArr(Arr, Arr[1], F, Seq));
                end;
            'arrassign':
                begin
                    Arr[1] := S;
                    Arr2[1] := Arr[1];
                    Lib.RunRR(Seq, F, Arr[1], Arr2[1]);
                    exit(Lib.PairRR(F, Arr[1], Arr2[1]));
                end;
            'settableview':
                begin
                    P.SetRecord(S);
                    W.SetRange(Id, 1, 3);
                    P.SetTableView(W);
                    exit(P.RunSeq(Seq, F, S));
                end;
            'pagevarget':
                begin
                    P.SetRecord(S);
                    P.RunModal();
                    P.GetRecord(C);
                end;
            else
                Error('no route %1', Route);
        end;
        Lib.RunRR(Seq, F, S, C);
        exit(Lib.PairRR(F, S, C));
    end;

    local procedure RecRec(Route: Text; St: Text; F: Integer; TS: Boolean; TT: Boolean; Seq: Text): Text
    var
        S: Record "NB Move Row";
        C: Record "NB Move Row";
        STmp: Record "NB Move Row" temporary;
        CTmp: Record "NB Move Row" temporary;
    begin
        if TS and TT then
            exit(DoRR(Route, St, F, Seq, STmp, CTmp));
        if TS then
            exit(DoRR(Route, St, F, Seq, STmp, C));
        if TT then
            exit(DoRR(Route, St, F, Seq, S, CTmp));
        exit(DoRR(Route, St, F, Seq, S, C));
    end;

    local procedure DoFR(Route: Text; St: Text; F: Integer; TS: Boolean; Seq: Text; var C: Record "NB Move Row"): Text
    var
        Base: Record "NB Move Row" temporary;
        S: RecordRef;
        V: Variant;
    begin
        Opener.OpenRef(S, St, F, TS, Base);
        if C.IsTemporary() then
            Lib.FillTemp(C, Opener.SeedText(St));
        case Route of
            'settableshare', 'settableshareerr':
                S.SetTable(C, true);
            'settablevarrec':
                begin
                    V := C;
                    S.SetTable(V);
                    C := V;
                end;
        end;
        Lib.RunFR(Seq, F, S, C, Base);
        exit(Lib.PairFR(F, S, C));
    end;

    local procedure RefRef(Route: Text; St: Text; F: Integer; TS: Boolean; Seq: Text): Text
    var
        Base: Record "NB Move Row" temporary;
        S: RecordRef;
        T: RecordRef;
        V: Variant;
        Res: Text;
    begin
        Opener.OpenRef(S, St, F, TS, Base);
        case Route of
            'settablevarref':
                begin
                    T.Open(Database::"NB Move Row");
                    V := T;
                    S.SetTable(V);
                end;
            'paramref':
                exit(ByRef(S, S, F, Seq, Base));
            'resultref':
                T := GiveRef(S);
            'varref':
                begin
                    V := S;
                    T := V;
                end;
            'eventref':
                begin
                    Events.OnGiveRef(S, S, F, Seq, Base, Res);
                    exit(Res);
                end;
        end;
        Lib.RunFF(Seq, F, S, T, Base);
        exit(Lib.PairFF(F, S, T));
    end;

    local procedure Paged(Route: Text; St: Text; F: Integer; TS: Boolean; TT: Boolean; Seq: Text): Text
    var
        P: Integer;
    begin
        if TS then
            Opener.OpenRec(GivenT, St, F)
        else
            Opener.OpenRec(Given, St, F);
        HRoute := Route;
        HState := St;
        HSeq := Seq;
        HF := F;
        HTemp := TS;
        HTempT := TT;
        HGot := 'not run';
        P := Page::"NB State Card";
        if TT then
            P := Page::"NB State Temp Card";
        case Route of
            'pagerun':
                if TS then
                    Page.Run(P, GivenT)
                else
                    Page.Run(P, Given);
            'pagemodal':
                if TS then begin
                    if Page.RunModal(P, GivenT) = Action::OK then;
                    HGot += '>' + Lib.Got(GivenT, F) + ':' + Lib.Content(GivenT, F);
                end else begin
                    if Page.RunModal(P, Given) = Action::OK then;
                    HGot += '>' + Lib.Got(Given, F) + ':' + Lib.Content(Given, F);
                end;
            'typedget':
                Page.Run(Page::"NB State Card");
            else
                Page.Run(Page::"NB State Host");
        end;
        exit(HGot);
    end;

    [PageHandler]
    procedure StateCard(var P: Page "NB State Card")
    var
        C: Record "NB Move Row";
        CTmp: Record "NB Move Row" temporary;
    begin
        if HRoute = 'typedget' then begin
            if HTemp then
                P.SetRecord(GivenT)
            else
                P.SetRecord(Given);
            if HTempT then
                P.GetRecord(CTmp)
            else
                P.GetRecord(C);
            if HTemp and HTempT then
                HGot := Both(GivenT, CTmp);
            if HTemp and not HTempT then
                HGot := Both(GivenT, C);
            if not HTemp and HTempT then
                HGot := Both(Given, CTmp);
            if not HTemp and not HTempT then
                HGot := Both(Given, C);
            exit;
        end;
        if HTemp then
            HGot := P.RunSeq(HSeq, HF, GivenT)
        else
            HGot := P.RunSeq(HSeq, HF, Given);
    end;

    local procedure Both(var S: Record "NB Move Row"; var T: Record "NB Move Row"): Text
    begin
        Lib.RunRR(HSeq, HF, S, T);
        exit(Lib.PairRR(HF, S, T));
    end;

    [PageHandler]
    procedure StateTempCard(var P: Page "NB State Temp Card")
    begin
        if HTemp then
            HGot := P.RunSeq(HSeq, HF, GivenT)
        else
            HGot := P.RunSeq(HSeq, HF, Given);
    end;

    [ModalPageHandler]
    procedure StateModal(var P: Page "NB State Card"; var Answer: Action)
    begin
        Answer := Action::OK;
        if HRoute <> 'pagemodal' then
            exit;
        if HTemp then
            HGot := P.RunSeq(HSeq, HF, GivenT)
        else
            HGot := P.RunSeq(HSeq, HF, Given);
    end;

    [ModalPageHandler]
    procedure StateTempModal(var P: Page "NB State Temp Card"; var Answer: Action)
    begin
        Answer := Action::OK;
        if HTemp then
            HGot := P.RunSeq(HSeq, HF, GivenT)
        else
            HGot := P.RunSeq(HSeq, HF, Given);
    end;

    [PageHandler]
    procedure HostCard(var P: Page "NB State Host")
    var
        C: Record "NB Move Row";
        CTmp: Record "NB Move Row" temporary;
    begin
        if HRoute = 'partget' then begin
            if HTempT then
                HGot := P.PartGet(HState, HSeq, HF, CTmp)
            else
                HGot := P.PartGet(HState, HSeq, HF, C);
            exit;
        end;
        if HTemp then
            HGot := P.PartSet(HSeq, HF, GivenT)
        else
            HGot := P.PartSet(HSeq, HF, Given);
    end;

    local procedure Raw(Route: Text; St: Text; F: Integer; TS: Boolean; TT: Boolean; Seq: Text): Text
    var
        C: Record "NB Move Row";
        CTmp: Record "NB Move Row" temporary;
    begin
        HRoute := Route;
        case Route of
            'pagerun', 'pagemodal', 'typedget', 'partget', 'partset':
                exit(Paged(Route, St, F, TS, TT, Seq));
            'settableshare', 'settableshareerr', 'settablevarrec':
                if TT then
                    exit(DoFR(Route, St, F, TS, Seq, CTmp))
                else
                    exit(DoFR(Route, St, F, TS, Seq, C));
            'settablevarref', 'paramref', 'resultref', 'varref', 'eventref':
                exit(RefRef(Route, St, F, TS, Seq));
        end;
        exit(RecRec(Route, St, F, TS, TT, Seq));
    end;

    local procedure Cell(Route: Text; St: Text; F: Integer; TS: Boolean; TT: Boolean; Seq: Text): Text
    var
        Res: Text;
    begin
        asserterror begin
            Res := Raw(Route, St, F, TS, TT, Seq);
            Error('ok');
        end;
        if GetLastErrorText() <> 'ok' then
            exit('ERR' + ConvertStr(CopyStr(GetLastErrorText(), 1, 40), ' ', '_'));
        exit(Res);
    end;

    local procedure Matrix(Route: Text; St: Text; F: Integer; TS: Boolean; TT: Boolean; Seqs: Text; Expected: Text)
    var
        Res: Text;
        Seq: Text;
    begin
        foreach Seq in Seqs.Split(',') do
            Res += Seq + '=' + Cell(Route, St, F, TS, TT, Seq) + ' ';
        if Res <> Expected then
            Error('got %1', Res);
    end;

    [Test]
    [HandlerFunctions('StateModal')]
    procedure Mo_pagemodal_l_2_00()
    begin
        Matrix('pagemodal', 'l', 2, false, false, ',tx,sx,tw,sw,tz,tm,tatx', '=FFTF/FFTF:abc|abc>FFTF:abc tx=FFTF/FFFF:abc|xyz>FFFF:xyz sx=FFFF/FFTF:xyz|abc>FFTF:abc tw=FFTF/FFFF:abc|Qbc>FFFF:Qbc sw=FFFF/FFTF:Qbc|abc>FFTF:abc tz=FFTF/FFFT:abc|->FFFT:- tm=FFTF/TTTF:abc|abc>TTTF:abc tatx=FFTF/FFFF:abc|xyz>FFFF:xyz ');
    end;

    [Test]
    [HandlerFunctions('StateModal')]
    procedure Mo_pagemodal_s_2_00()
    begin
        Matrix('pagemodal', 's', 2, false, false, ',tx,sx,tw,sw,tz,tm,tatx', '=TTTF/TTTF:abc|abc>TTTF:abc tx=TTTF/FFFF:abc|xyz>FFFF:xyz sx=FFFF/TTTF:xyz|abc>TTTF:abc tw=TTTF/FFFF:abc|Qbc>FFFF:Qbc sw=FFFF/TTTF:Qbc|abc>TTTF:abc tz=TTTF/FFFT:abc|->FFFT:- tm=TTTF/TTTF:abc|abc>TTTF:abc tatx=TTTF/FFFF:abc|xyz>FFFF:xyz ');
    end;

    [Test]
    [HandlerFunctions('StateModal')]
    procedure Mo_pagemodal_w_2_00()
    begin
        Matrix('pagemodal', 'w', 2, false, false, ',tx,sx,tw,sw,tz,tm,tatx', '=FFFF/FFFF:W|W>FFFF:W tx=FFFF/FFFF:W|xyz>FFFF:xyz sx=FFFF/FFFF:xyz|W>FFFF:W tw=FFFF/FFFF:W|Q>FFFF:Q sw=FFFF/FFFF:Q|W>FFFF:W tz=FFFF/FFFT:W|->FFFT:- tm=FFFF/TTFF:W|W>TTFF:W tatx=FFFF/FFFF:W|xyz>FFFF:xyz ');
    end;

    [Test]
    [HandlerFunctions('StateModal')]
    procedure Mo_pagemodal_n_2_00()
    begin
        Matrix('pagemodal', 'n', 2, false, false, ',tx,sx,tw,sw,tz,tm,tatx', '=TTFF/TTFF:|>TTFF: tx=TTFF/FFFF:|xyz>FFFF:xyz sx=FFFF/TTFF:xyz|>TTFF: tw=TTFF/FFFF:|Q>FFFF:Q sw=FFFF/TTFF:Q|>TTFF: tz=TTFF/FFFT:|->FFFT:- tm=TTFF/TTFF:|>TTFF: tatx=TTFF/FFFF:|xyz>FFFF:xyz ');
    end;
}
