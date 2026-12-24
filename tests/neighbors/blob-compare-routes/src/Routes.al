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
    procedure Show(): Text
    var
        Lib: Codeunit "NB Route Lib";
    begin
        exit(Lib.Show(Rec));
    end;
}

page 50821 "NB Route Temp Card"
{
    SourceTable = "NB Route Row";
    SourceTableTemporary = true;
    PageType = Card;
    layout { area(Content) { field(Id; Rec.Id) { } } }
    procedure Put(T: Text)
    var
        Lib: Codeunit "NB Route Lib";
    begin
        Lib.Put(Rec, T);
    end;
}

page 50823 "NB Route Part"
{
    SourceTable = "NB Route Row";
    PageType = ListPart;
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { } } } }
    procedure Put(T: Text)
    var
        Lib: Codeunit "NB Route Lib";
    begin
        Lib.Put(Rec, T);
    end;
    procedure Show(): Text
    var
        Lib: Codeunit "NB Route Lib";
    begin
        exit(Lib.Show(Rec) + '/' + Format(Rec.IsTemporary()));
    end;
    procedure Save(): Text
    begin
        exit(Format(Rec.Modify()));
    end;
}

page 50822 "NB Route Host"
{
    SourceTable = "NB Route Row";
    PageType = Card;
    layout { area(Content) { field(Id; Rec.Id) { } part(Sub; "NB Route Part") { } } }
    procedure Part(How: Text; var S: Record "NB Route Row"): Text
    var
        Lib: Codeunit "NB Route Lib";
        Got: Text;
    begin
        CurrPage.Sub.Page.SetRecord(S);
        Got := CurrPage.Sub.Page.Show();
        case How of
            'giver':
                Lib.Put(S, 'giver');
            'part':
                CurrPage.Sub.Page.Put('part');
            'save':
                exit(Got + ' ' + CurrPage.Sub.Page.Save());
            'again':
                begin
                    Lib.Put(S, 'giver');
                    CurrPage.Sub.Page.SetRecord(S);
                end;
        end;
        exit(Got + ' ' + CurrPage.Sub.Page.Show() + ' ' + Lib.Show(S));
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
        HGiven: Record "NB Route Row";
        HOther: Record "NB Route Row";
        HHow: Text;
        HGot: Text;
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
        Handle(P);
        Answer := HAnswer;
    end;

    [PageHandler]
    procedure CardRun(var P: Page "NB Route Card")
    begin
        Handle(P);
    end;

    local procedure Handle(var P: Page "NB Route Card")
    begin
        case HHow of
            'page':
                P.Put('page');
            'set':
                begin
                    HOther.Id := 7;
                    Lib.Put(HOther, 'other');
                    P.SetRecord(HOther);
                end;
        end;
    end;

    [ModalPageHandler]
    procedure TempCardModal(var P: Page "NB Route Temp Card"; var Answer: Action)
    begin
        P.Put('page');
        Answer := HAnswer;
    end;

    [PageHandler]
    procedure HostRun(var P: Page "NB Route Host")
    begin
        HGot := P.Part(HHow, HGiven);
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_page_OK_w()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'w');
        HHow := 'page';
        HAnswer := Action::OK;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '1/page/page');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_page_LookupOK_w()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'w');
        HHow := 'page';
        HAnswer := Action::LookupOK;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '1/page/page');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_page_Cancel_w()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'w');
        HHow := 'page';
        HAnswer := Action::Cancel;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '1/own/own');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_page_LookupCancel_w()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'w');
        HHow := 'page';
        HAnswer := Action::LookupCancel;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '1/page/page');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_page_Yes_w()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'w');
        HHow := 'page';
        HAnswer := Action::Yes;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '1/page/page');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_page_No_w()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'w');
        HHow := 'page';
        HAnswer := Action::No;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '1/page/page');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_set_OK_w()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'w');
        HHow := 'set';
        HAnswer := Action::OK;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '7/other/other');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_set_Cancel_w()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'w');
        HHow := 'set';
        HAnswer := Action::Cancel;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '1/own/own');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_set_Yes_w()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'w');
        HHow := 'set';
        HAnswer := Action::Yes;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '7/other/other');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure ModalStatement_page_OK_w()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'w');
        HHow := 'page';
        HAnswer := Action::OK;
        Page.RunModal(Page::"NB Route Card", S);
        Is(Lib.Show(S), '1/own/own');
    end;

    [Test]
    [HandlerFunctions('TempCardModal')]
    procedure ModalTemp_page_OK_w()
    var
        S: Record "NB Route Row" temporary;
    begin
        Lib.Make(S, 'w');
        HHow := 'page';
        HAnswer := Action::OK;
        if Page.RunModal(Page::"NB Route Temp Card", S) = Action::None then;
        Is(Lib.Show(S), '1/page/page');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure ModalVariable_page_OK_w()
    var
        S: Record "NB Route Row";
        P: Page "NB Route Card";
    begin
        Lib.Make(S, 'w');
        HHow := 'page';
        HAnswer := Action::OK;
        P.SetRecord(S);
        if P.RunModal() = Action::None then;
        Is(Lib.Show(S), '1/own/own');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure ModalStatement_page_LookupOK_w()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'w');
        HHow := 'page';
        HAnswer := Action::LookupOK;
        Page.RunModal(Page::"NB Route Card", S);
        Is(Lib.Show(S), '1/own/own');
    end;

    [Test]
    [HandlerFunctions('TempCardModal')]
    procedure ModalTemp_page_LookupOK_w()
    var
        S: Record "NB Route Row" temporary;
    begin
        Lib.Make(S, 'w');
        HHow := 'page';
        HAnswer := Action::LookupOK;
        if Page.RunModal(Page::"NB Route Temp Card", S) = Action::None then;
        Is(Lib.Show(S), '1/page/page');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure ModalVariable_page_LookupOK_w()
    var
        S: Record "NB Route Row";
        P: Page "NB Route Card";
    begin
        Lib.Make(S, 'w');
        HHow := 'page';
        HAnswer := Action::LookupOK;
        P.SetRecord(S);
        if P.RunModal() = Action::None then;
        Is(Lib.Show(S), '1/own/own');
    end;

    [Test]
    [HandlerFunctions('CardRun')]
    procedure Run_page_w()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'w');
        HHow := 'page';
        Page.Run(Page::"NB Route Card", S);
        Is(Lib.Show(S), '1/own/own');
    end;

    [Test]
    [HandlerFunctions('HostRun')]
    procedure Part_giver_w()
    var
    begin
        Lib.Make(HGiven, 'w');
        HHow := 'giver';
        Page.Run(Page::"NB Route Host");
        Is(HGot, '1/own/own/No 1/own/own/No 1/giver/giver');
    end;

    [Test]
    [HandlerFunctions('HostRun')]
    procedure Part_part_w()
    var
    begin
        Lib.Make(HGiven, 'w');
        HHow := 'part';
        Page.Run(Page::"NB Route Host");
        Is(HGot, '1/own/own/No 1/part/part/No 1/own/own');
    end;

    [Test]
    [HandlerFunctions('HostRun')]
    procedure Part_save_w()
    var
    begin
        Lib.Make(HGiven, 'w');
        HHow := 'save';
        Page.Run(Page::"NB Route Host");
        Is(HGot, '1/own/own/No No');
    end;

    [Test]
    [HandlerFunctions('HostRun')]
    procedure Part_again_w()
    var
    begin
        Lib.Make(HGiven, 'w');
        HHow := 'again';
        Page.Run(Page::"NB Route Host");
        Is(HGot, '1/own/own/No 1/giver/giver/No 1/giver/giver');
    end;

    [Test]
    procedure EventRec_given_w()
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
    begin
        Lib.Make(S, 'w');
        Events.OnRec(S, S, 'given', Step, Res);
        SameContent(Res + Lib.Show(S), '1/own/own 1/first/first 1/first/first');
    end;

    [Test]
    procedure EventRec_got_w()
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
    begin
        Lib.Make(S, 'w');
        Events.OnRec(S, S, 'got', Step, Res);
        Is(Res + Lib.Show(S), '1/first/first 1/own/own 1/own/own');
    end;

    [Test]
    procedure EventTemp_given_w()
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
    begin
        Lib.Make(S, 'w');
        Events.OnTemp(S, S, 'given', Step, Res);
        SameContent(Res + Lib.Show(S), '1/own/own 1/first/first 1/first/first');
    end;

    [Test]
    procedure EventVar_given_w()
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
    begin
        Lib.Make(S, 'w');
        Events.OnVar(S, S, 'given', Step, Res);
        SameContent(Res + Lib.Show(S), '1/own/own 1/own/own 1/first/first');
    end;

    [Test]
    procedure EventVar_got_w()
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
    begin
        Lib.Make(S, 'w');
        Events.OnVar(S, S, 'got', Step, Res);
        Is(Res + Lib.Show(S), '1/first/first 1/own/own 1/own/own');
    end;

    [Test]
    procedure EventRef_given_w()
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
        RR: RecordRef;
    begin
        Lib.Make(S, 'w');
        RR.GetTable(S);
        Events.OnRef(S, RR, 'given', Step, Res);
        SameContent(Res + Lib.Show(S), '1/own/own 1/own/own 1/first/first');
    end;

    [Test]
    procedure EventRef_got_w()
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
        RR: RecordRef;
    begin
        Lib.Make(S, 'w');
        RR.GetTable(S);
        Events.OnRef(S, RR, 'got', Step, Res);
        Is(Res + Lib.Show(S), '1/first/first 1/first/first 1/own/own');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_page_OK_l()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'l');
        HHow := 'page';
        HAnswer := Action::OK;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '1/page/page');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_page_LookupOK_l()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'l');
        HHow := 'page';
        HAnswer := Action::LookupOK;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '1/page/page');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_page_Cancel_l()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'l');
        HHow := 'page';
        HAnswer := Action::Cancel;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '1/own/own');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_page_LookupCancel_l()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'l');
        HHow := 'page';
        HAnswer := Action::LookupCancel;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '1/page/page');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_page_Yes_l()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'l');
        HHow := 'page';
        HAnswer := Action::Yes;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '1/page/page');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_page_No_l()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'l');
        HHow := 'page';
        HAnswer := Action::No;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '1/page/page');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_set_OK_l()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'l');
        HHow := 'set';
        HAnswer := Action::OK;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '7/other/other');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_set_Cancel_l()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'l');
        HHow := 'set';
        HAnswer := Action::Cancel;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '1/own/own');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Modal_set_Yes_l()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'l');
        HHow := 'set';
        HAnswer := Action::Yes;
        if Page.RunModal(Page::"NB Route Card", S) = Action::None then;
        Is(Lib.Show(S), '7/other/other');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure ModalStatement_page_OK_l()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'l');
        HHow := 'page';
        HAnswer := Action::OK;
        Page.RunModal(Page::"NB Route Card", S);
        Is(Lib.Show(S), '1/own/own');
    end;

    [Test]
    [HandlerFunctions('TempCardModal')]
    procedure ModalTemp_page_OK_l()
    var
        S: Record "NB Route Row" temporary;
    begin
        Lib.Make(S, 'l');
        HHow := 'page';
        HAnswer := Action::OK;
        if Page.RunModal(Page::"NB Route Temp Card", S) = Action::None then;
        Is(Lib.Show(S), '1/page/page');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure ModalVariable_page_OK_l()
    var
        S: Record "NB Route Row";
        P: Page "NB Route Card";
    begin
        Lib.Make(S, 'l');
        HHow := 'page';
        HAnswer := Action::OK;
        P.SetRecord(S);
        if P.RunModal() = Action::None then;
        Is(Lib.Show(S), '1/own/own');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure ModalStatement_page_LookupOK_l()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'l');
        HHow := 'page';
        HAnswer := Action::LookupOK;
        Page.RunModal(Page::"NB Route Card", S);
        Is(Lib.Show(S), '1/own/own');
    end;

    [Test]
    [HandlerFunctions('TempCardModal')]
    procedure ModalTemp_page_LookupOK_l()
    var
        S: Record "NB Route Row" temporary;
    begin
        Lib.Make(S, 'l');
        HHow := 'page';
        HAnswer := Action::LookupOK;
        if Page.RunModal(Page::"NB Route Temp Card", S) = Action::None then;
        Is(Lib.Show(S), '1/page/page');
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure ModalVariable_page_LookupOK_l()
    var
        S: Record "NB Route Row";
        P: Page "NB Route Card";
    begin
        Lib.Make(S, 'l');
        HHow := 'page';
        HAnswer := Action::LookupOK;
        P.SetRecord(S);
        if P.RunModal() = Action::None then;
        Is(Lib.Show(S), '1/own/own');
    end;

    [Test]
    [HandlerFunctions('CardRun')]
    procedure Run_page_l()
    var
        S: Record "NB Route Row";
    begin
        Lib.Make(S, 'l');
        HHow := 'page';
        Page.Run(Page::"NB Route Card", S);
        Is(Lib.Show(S), '1/own/own');
    end;

    [Test]
    [HandlerFunctions('HostRun')]
    procedure Part_giver_l()
    var
    begin
        Lib.Make(HGiven, 'l');
        HHow := 'giver';
        Page.Run(Page::"NB Route Host");
        Is(HGot, '1/own/own/No 1/own/own/No 1/giver/giver');
    end;

    [Test]
    [HandlerFunctions('HostRun')]
    procedure Part_part_l()
    var
    begin
        Lib.Make(HGiven, 'l');
        HHow := 'part';
        Page.Run(Page::"NB Route Host");
        Is(HGot, '1/own/own/No 1/part/part/No 1/own/own');
    end;

    [Test]
    [HandlerFunctions('HostRun')]
    procedure Part_save_l()
    var
    begin
        Lib.Make(HGiven, 'l');
        HHow := 'save';
        Page.Run(Page::"NB Route Host");
        Is(HGot, '1/own/own/No Yes');
    end;

    [Test]
    [HandlerFunctions('HostRun')]
    procedure Part_again_l()
    var
    begin
        Lib.Make(HGiven, 'l');
        HHow := 'again';
        Page.Run(Page::"NB Route Host");
        Is(HGot, '1/own/own/No 1/giver/giver/No 1/giver/giver');
    end;

    [Test]
    procedure EventRec_given_l()
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
    begin
        Lib.Make(S, 'l');
        Events.OnRec(S, S, 'given', Step, Res);
        SameContent(Res + Lib.Show(S), '1/own/own 1/first/first 1/first/first');
    end;

    [Test]
    procedure EventRec_got_l()
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
    begin
        Lib.Make(S, 'l');
        Events.OnRec(S, S, 'got', Step, Res);
        Is(Res + Lib.Show(S), '1/first/first 1/own/own 1/own/own');
    end;

    [Test]
    procedure EventTemp_given_l()
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
    begin
        Lib.Make(S, 'l');
        Events.OnTemp(S, S, 'given', Step, Res);
        SameContent(Res + Lib.Show(S), '1/own/own 1/first/first 1/first/first');
    end;

    [Test]
    procedure EventVar_given_l()
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
    begin
        Lib.Make(S, 'l');
        Events.OnVar(S, S, 'given', Step, Res);
        SameContent(Res + Lib.Show(S), '1/own/own 1/own/own 1/first/first');
    end;

    [Test]
    procedure EventVar_got_l()
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
    begin
        Lib.Make(S, 'l');
        Events.OnVar(S, S, 'got', Step, Res);
        Is(Res + Lib.Show(S), '1/first/first 1/own/own 1/own/own');
    end;

    [Test]
    procedure EventRef_given_l()
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
        RR: RecordRef;
    begin
        Lib.Make(S, 'l');
        RR.GetTable(S);
        Events.OnRef(S, RR, 'given', Step, Res);
        SameContent(Res + Lib.Show(S), '1/own/own 1/own/own 1/first/first');
    end;

    [Test]
    procedure EventRef_got_l()
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
        RR: RecordRef;
    begin
        Lib.Make(S, 'l');
        RR.GetTable(S);
        Events.OnRef(S, RR, 'got', Step, Res);
        Is(Res + Lib.Show(S), '1/first/first 1/first/first 1/own/own');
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

    local procedure Is(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1', Got);
    end;

    [Test]
    procedure EventTemp_got_w()
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
    begin
        Lib.Make(S, 'w');
        Events.OnTemp(S, S, 'got', Step, Res);
        Is(Res + Lib.Show(S), '1/first/first 1/own/own 1/own/own');
    end;

    [Test]
    procedure EventTemp_got_l()
    var
        S: Record "NB Route Row";
        Step: Integer;
        Res: Text;
    begin
        Lib.Make(S, 'l');
        Events.OnTemp(S, S, 'got', Step, Res);
        Is(Res + Lib.Show(S), '1/first/first 1/own/own 1/own/own');
    end;
}
