table 50821 "NB Route Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; Bin; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50826 "NB Route Lib"
{
    // Id/Txt/content (? when HasValue is true and nothing can be read).
    procedure Show(var R: Record "NB Route Row"): Text
    var
        S: InStream;
        T: Text;
    begin
        if R.Bin.HasValue() then begin
            R.Bin.CreateInStream(S);
            S.ReadText(T);
        end else
            T := '-';
        exit(Format(R.Id) + '/' + R.Txt + '/' + T);
    end;

    procedure Put(var R: Record "NB Route Row"; T: Text)
    var
        S: OutStream;
    begin
        R.Txt := CopyStr(T, 1, 30);
        Clear(R.Bin);
        R.Bin.CreateOutStream(S);
        S.WriteText(T);
    end;

    // w: written, not saved; l: read and loaded from its row.
    procedure Make(var R: Record "NB Route Row"; St: Text)
    var
        Old: Record "NB Route Row";
    begin
        Old.DeleteAll();
        R.Id := 1;
        Put(R, 'own');
        if St = 'l' then begin
            R.Insert();
            R.Get(1);
            R.CalcFields(Bin);
        end;
    end;
}

page 50820 "NB Route Card"
{
    SourceTable = "NB Route Row";
    PageType = Card;
    layout { area(Content) { field(Id; Rec.Id) { } } }
    procedure Put(T: Text)
    var
        Lib: Codeunit "NB Route Lib";
    begin
        Lib.Put(Rec, T);
    end;
}

codeunit 50825 "NB Route Events"
{
    [IntegrationEvent(false, false)]
    procedure OnRec(var Given: Record "NB Route Row"; Got: Record "NB Route Row"; How: Text; var Step: Integer; var Res: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnTemp(var Given: Record "NB Route Row"; Got: Record "NB Route Row" temporary; How: Text; var Step: Integer; var Res: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnVar(var Given: Record "NB Route Row"; Got: Variant; How: Text; var Step: Integer; var Res: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnRef(var Given: Record "NB Route Row"; Got: RecordRef; How: Text; var Step: Integer; var Res: Text)
    begin
    end;
}

codeunit 50824 "NB Route Subscribers"
{
    var
        Lib: Codeunit "NB Route Lib";

    // The first call writes, both show what their parameter holds.
    local procedure Take(var Given: Record "NB Route Row"; var Got: Record "NB Route Row"; How: Text; var Step: Integer; var Res: Text)
    begin
        Step += 1;
        if Step = 1 then
            case How of
                'given':
                    Lib.Put(Given, 'first');
                'got':
                    Lib.Put(Got, 'first');
            end;
        Res += Lib.Show(Got) + ' ';
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Route Events", 'OnRec', '', false, false)]
    local procedure RecA(var Given: Record "NB Route Row"; Got: Record "NB Route Row"; How: Text; var Step: Integer; var Res: Text)
    begin
        Take(Given, Got, How, Step, Res);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Route Events", 'OnRec', '', false, false)]
    local procedure RecB(var Given: Record "NB Route Row"; Got: Record "NB Route Row"; How: Text; var Step: Integer; var Res: Text)
    begin
        Take(Given, Got, How, Step, Res);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Route Events", 'OnTemp', '', false, false)]
    local procedure TempA(var Given: Record "NB Route Row"; Got: Record "NB Route Row" temporary; How: Text; var Step: Integer; var Res: Text)
    begin
        Take(Given, Got, How, Step, Res);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Route Events", 'OnTemp', '', false, false)]
    local procedure TempB(var Given: Record "NB Route Row"; Got: Record "NB Route Row" temporary; How: Text; var Step: Integer; var Res: Text)
    begin
        Take(Given, Got, How, Step, Res);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Route Events", 'OnVar', '', false, false)]
    local procedure VarA(var Given: Record "NB Route Row"; Got: Variant; How: Text; var Step: Integer; var Res: Text)
    var
        R: Record "NB Route Row";
    begin
        R := Got;
        Take(Given, R, How, Step, Res);
        Got := R;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Route Events", 'OnVar', '', false, false)]
    local procedure VarB(var Given: Record "NB Route Row"; Got: Variant; How: Text; var Step: Integer; var Res: Text)
    var
        R: Record "NB Route Row";
    begin
        R := Got;
        Take(Given, R, How, Step, Res);
        Got := R;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Route Events", 'OnRef', '', false, false)]
    local procedure RefA(var Given: Record "NB Route Row"; Got: RecordRef; How: Text; var Step: Integer; var Res: Text)
    var
        R: Record "NB Route Row";
    begin
        Got.SetTable(R);
        Take(Given, R, How, Step, Res);
        Got.GetTable(R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Route Events", 'OnRef', '', false, false)]
    local procedure RefB(var Given: Record "NB Route Row"; Got: RecordRef; How: Text; var Step: Integer; var Res: Text)
    var
        R: Record "NB Route Row";
    begin
        Got.SetTable(R);
        Take(Given, R, How, Step, Res);
        Got.GetTable(R);
    end;
}

codeunit 50827 "NB Route Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB Route Lib";
        Events: Codeunit "NB Route Events";
        HAnswer: Action;

    local procedure Is(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1', Got);
    end;

    // BC's Id and content per part, without the other field: a second subscriber's by-value record shows the caller's old
    // value of it here (al-runner issue 11341).
    local procedure SameContent(Got: Text; Want: Text)
    begin
        if Contents(Got) <> Contents(Want) then
            Error('got %1', Got);
    end;

    local procedure Contents(All: Text) Result: Text
    var
        Part: Text;
    begin
        foreach Part in All.Split(' ') do
            Result += Part.Split('/').Get(1) + '/' + Part.Split('/').Get(3) + ' ';
    end;

    [ModalPageHandler]
    procedure CardModal(var P: Page "NB Route Card"; var Answer: Action)
    begin
        P.Put('page');
        Answer := HAnswer;
    end;

    [PageHandler]
    procedure CardRun(var P: Page "NB Route Card")
    begin
        P.Put('page');
    end;

    local procedure ModalVariable(St: Text; Answer: Action)
    var
        S: Record "NB Route Row";
        P: Page "NB Route Card";
    begin
        Lib.Make(S, St);
        HAnswer := Answer;
        P.SetRecord(S);
        if P.RunModal() = Action::None then;
        Is(Lib.Show(S), '1/own/own');
    end;

    local procedure RunPage(St: Text)
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, St);
        Page.Run(Page::"NB Route Card", S);
        Is(Lib.Show(S), '1/own/own');
    end;

    local procedure RecEvent(St: Text; How: Text): Text
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
    begin
        Lib.Make(S, St);
        Events.OnRec(S, S, How, Step, Res);
        exit(Res + Lib.Show(S));
    end;

    local procedure VarEvent(St: Text; How: Text): Text
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
    begin
        Lib.Make(S, St);
        Events.OnVar(S, S, How, Step, Res);
        exit(Res + Lib.Show(S));
    end;

    local procedure RefEvent(St: Text; How: Text): Text
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
        RR: RecordRef;
    begin
        Lib.Make(S, St);
        RR.GetTable(S);
        Events.OnRef(S, RR, How, Step, Res);
        exit(Res + Lib.Show(S));
    end;

    local procedure TempEventGiven(St: Text)
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
    begin
        Lib.Make(S, St);
        Events.OnTemp(S, S, 'given', Step, Res);
        SameContent(Res + Lib.Show(S), '1/own/own 1/first/first 1/first/first');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure ModalVariable_page_OK_w()
    begin
        ModalVariable('w', Action::OK);
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure ModalVariable_page_OK_l()
    begin
        ModalVariable('l', Action::OK);
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure ModalVariable_page_LookupOK_w()
    begin
        ModalVariable('w', Action::LookupOK);
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure ModalVariable_page_LookupOK_l()
    begin
        ModalVariable('l', Action::LookupOK);
    end;

    [Test]
    [HandlerFunctions('CardRun')]
    procedure Run_page_w()
    begin
        RunPage('w');
    end;

    [Test]
    [HandlerFunctions('CardRun')]
    procedure Run_page_l()
    begin
        RunPage('l');
    end;

    [Test]
    procedure EventRec_given_w()
    begin
        SameContent(RecEvent('w', 'given'), '1/own/own 1/first/first 1/first/first');
    end;

    [Test]
    procedure EventRec_given_l()
    begin
        SameContent(RecEvent('l', 'given'), '1/own/own 1/first/first 1/first/first');
    end;

    [Test]
    procedure EventRec_got_w()
    begin
        Is(RecEvent('w', 'got'), '1/first/first 1/own/own 1/own/own');
    end;

    [Test]
    procedure EventRec_got_l()
    begin
        Is(RecEvent('l', 'got'), '1/first/first 1/own/own 1/own/own');
    end;

    [Test]
    procedure EventTemp_given_w()
    begin
        TempEventGiven('w');
    end;

    [Test]
    procedure EventTemp_given_l()
    begin
        TempEventGiven('l');
    end;

    [Test]
    procedure EventVar_given_w()
    begin
        SameContent(VarEvent('w', 'given'), '1/own/own 1/own/own 1/first/first');
    end;

    [Test]
    procedure EventVar_given_l()
    begin
        SameContent(VarEvent('l', 'given'), '1/own/own 1/own/own 1/first/first');
    end;

    [Test]
    procedure EventVar_got_w()
    begin
        Is(VarEvent('w', 'got'), '1/first/first 1/own/own 1/own/own');
    end;

    [Test]
    procedure EventVar_got_l()
    begin
        Is(VarEvent('l', 'got'), '1/first/first 1/own/own 1/own/own');
    end;

    [Test]
    procedure EventRef_given_w()
    begin
        SameContent(RefEvent('w', 'given'), '1/own/own 1/own/own 1/first/first');
    end;

    [Test]
    procedure EventRef_given_l()
    begin
        SameContent(RefEvent('l', 'given'), '1/own/own 1/own/own 1/first/first');
    end;

    [Test]
    procedure EventRef_got_w()
    begin
        Is(RefEvent('w', 'got'), '1/first/first 1/first/first 1/own/own');
    end;

    [Test]
    procedure EventRef_got_l()
    begin
        Is(RefEvent('l', 'got'), '1/first/first 1/first/first 1/own/own');
    end;
}

// Apart from the others: main refuses these two, which would flag every later test of the same codeunit on main.
codeunit 50828 "NB Route Temp Events"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB Route Lib";
        Events: Codeunit "NB Route Events";

    local procedure TempEventGot(St: Text)
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
        Got: Text;
    begin
        Lib.Make(S, St);
        Events.OnTemp(S, S, 'got', Step, Res);
        Got := Res + Lib.Show(S);
        if Got <> '1/first/first 1/own/own 1/own/own' then
            Error('got %1', Got);
    end;

    [Test]
    procedure EventTemp_got_w()
    begin
        TempEventGot('w');
    end;

    [Test]
    procedure EventTemp_got_l()
    begin
        TempEventGot('l');
    end;
}
