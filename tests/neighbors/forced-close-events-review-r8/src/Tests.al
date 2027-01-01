// A name is: how the page got its record, what the test called before the Invoke, and the action (a OnAction, r RunObject).
// Each log is what BC showed in the cell of the standalone probe "Given" that the comment names: the close event, the answer
// of RunModal, GetRecord or the caller's record. The Keep_* rows hold main's answer.
// BC gives (local BC, 28 series): Keep_otherrow and Keep_repeater `Ec 3:7c4;a OK;g 3:7c4;`, Keep_runobject `Ec 2:7c4;`.
codeunit 93573 "GV Cells"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        T: Codeunit "GV Trace";
        Pre: Text;
        Act: Text;

    // Var_M next_a, Var_X g1rd_a, Static_M next_a, Stmt_M g1_r, LookRec_M g1_a, Tmp3Var_M g1_a.
    [Test] [HandlerFunctions('H_Db')] procedure Var_next_a() begin Cell('Var', 'next', 'a', 'Ec 3:7c4;a OK;g 3:7c4;'); end;
    [Test] [HandlerFunctions('H_Db')] procedure Var_gotoread_a() begin Cell('Var', 'gotoread', 'a', 'Ec 3:7c4;a OK;g 3:7c4;'); end;
    [Test] [HandlerFunctions('H_Db')] procedure Static_next_a() begin Cell('Static', 'next', 'a', 'Ec 3:7c4;a LookupCancel;g 3:7c4;'); end;
    [Test] [HandlerFunctions('H_Db')] procedure Stmt_goto_r() begin Cell('Stmt', 'goto', 'r', 'Ec 3:7c4;g 3:7c4;'); end;
    [Test] [HandlerFunctions('H_Db')] procedure Look_goto_a() begin Cell('Look', 'goto', 'a', 'Ec 3:7c4;a LookupCancel;g 3:7c4;'); end;
    [Test] [HandlerFunctions('H_Db')] procedure Temp_goto_a() begin Cell('Temp', 'goto', 'a', 'Ec 3:7c4;a OK;g 3:7c4;'); end;
    // Trap_M g1_a, Trap_R none_a.
    [Test] procedure Trap_goto_a() begin Cell('Trap', 'goto', 'a', 'Ec 3:7c4;'); end;
    [Test] procedure Trap_none_a() begin Cell('Trap', '', 'a', 'Ec 4:7c4;'); end;
    // The second app: New9 g_a, Gone g_a and g_r (the test deletes row 3 itself), ViewOut n_a, PartStatic g_a.
    [Test] [HandlerFunctions('H_Db')] procedure New_goto_a() begin Cell('New', 'goto', 'a', 'Ec 2:7c4;a OK;g 2:7c4;'); end;
    [Test] [HandlerFunctions('H_Db')] procedure Gone_gotodel_a() begin Cell('Var', 'gotodel', 'a', 'Ec 2:7c3;a OK;g 2:7c3;'); end;
    [Test] [HandlerFunctions('H_Db')] procedure Gone_gotodel_r() begin Cell('Var', 'gotodel', 'r', 'Ec 1:7c3;a OK;g 1:7c3;'); end;
    [Test] [HandlerFunctions('H_Db')] procedure ViewOut_none_a() begin Cell('ViewOut', '', 'a', 'Ec 3:7c1;a OK;g 3:7c4;'); end;
    [Test] [HandlerFunctions('H_Part')] procedure PartStatic_goto_a() begin Cell('Part', 'goto', 'a', 'Ec 3:7c4;a LookupCancel;g 3:7c4;'); end;
    [Test] [HandlerFunctions('H_Box')] procedure BoxStatic_goto_a() begin Cell('Box', 'goto', 'a', 'Ec 3:7c4;a LookupCancel;g 3:7c4;'); end;

    // Without a move the caller gets the row the card moved on to: CardWithListPart of corpus PR 3248, CardWithCardPart of 3220.
    [Test] [HandlerFunctions('H_Part')] procedure PartStatic_none_a() begin Cell('Part', '', 'a', 'Ec 4:7c4;a LookupCancel;g 4:7c4;'); end;
    [Test] [HandlerFunctions('H_Box')] procedure BoxStatic_none_a() begin Cell('Box', '', 'a', 'Ec 4:7c4;a LookupCancel;g 4:7c4;'); end;
    // The same page without a subscriber (corpus PR 3220, AskTrapLook none a and AskTrap none a).
    [Test] procedure LookupRun_quiet_a() begin AsksQuiet(true, 'q LookupCancel;'); end;
    [Test] procedure PlainRun_quiet_a() begin AsksQuiet(false, 'q OK;'); end;
    // A page that Page.Run opened and a PageHandler answers (corpus PR 3220, Hnd g1 a).
    [Test] [HandlerFunctions('H_Page')] procedure Handler_goto_a() begin Cell('Hnd', 'goto', 'a', 'Ec 3:7c4;g 3:7c4;'); end;

    // LookupMode(true) and Run:OnQueryClosePage gets LookupCancel (corpus PR 3199, PageVarLookupModeRun_*); Run alone: OK.
    [Test] procedure LookupRun_none_a() begin Asks(true, 'q LookupCancel;Ec 2:7c4;'); end;
    [Test] procedure PlainRun_none_a() begin Asks(false, 'q OK;Ec 2:7c4;'); end;

    [Test] [HandlerFunctions('H_Db')] procedure Keep_otherrow() begin Cell('Var', 'goto', 's', 'Ec 5:7c4;a OK;g 5:7c4;'); end;
    [Test] [HandlerFunctions('H_Repeater')] procedure Keep_repeater() begin Cell('Repeater', 'goto', 'a', 'Ec 2:7c4;a OK;g 2:7c4;'); end;
    [Test] procedure Keep_runobject()
    var
        List: TestPage "GV List";
        Card: TestPage "GV Db";
    begin
        T.Start();
        Pre := 'goto';
        Act := 'a';
        List.OpenView();
        List.GoToKey(3);
        Card.Trap();
        List.OpenCard.Invoke();
        DoDb(Card);
        T.Check('');
    end;

    local procedure Cell(How: Text; NewPre: Text; NewAct: Text; Want: Text)
    var
        Row: Record "GV Row";
        TempRow: Record "GV Row" temporary;
        View: Record "GV Row";
        Got: Record "GV Row";
        Card: Page "GV Db";
        Rep: Page "GV Repeater";
        Trapped: TestPage "GV Db";
    begin
        Pre := NewPre;
        Act := NewAct;
        T.Start();
        Row.Get(3);
        case How of
            'Static':
                T.Add('a ' + Format(Page.RunModal(Page::"GV Db", Row)));
            'Part':
                T.Add('a ' + Format(Page.RunModal(Page::"GV With Part", Row)));
            'Box':
                T.Add('a ' + Format(Page.RunModal(Page::"GV With Box", Row)));
            'Stmt':
                Page.RunModal(Page::"GV Db", Row);
            'Hnd':
                Page.Run(Page::"GV Db", Row);
            'Trap':
                begin
                    Trapped.Trap();
                    Page.Run(Page::"GV Db", Row);
                    DoDb(Trapped);
                    T.Check(Want);
                    exit;
                end;
            'Repeater':
                begin
                    Rep.SetRecord(Row);
                    T.Add('a ' + Format(Rep.RunModal()));
                    Rep.GetRecord(Row);
                end;
            else begin
                Card.LookupMode(How = 'Look');
                case How of
                    'New':
                        Row.Id := 9;
                    'ViewOut':
                        begin
                            View.SetRange(Id, 1, 2);
                            Card.SetTableView(View);
                        end;
                end;
                if How = 'Temp' then begin
                    TempRow := Row;
                    TempRow.Insert();
                    Card.SetRecord(TempRow);
                end else
                    Card.SetRecord(Row);
                T.Add('a ' + Format(Card.RunModal()));
                Card.GetRecord(Got);
                Row := Got;
            end;
        end;
        T.Add('g ' + T.State(Row));
        T.Check(Want);
    end;

    local procedure Asks(Lookup: Boolean; Want: Text)
    var
        Card: Page "GV Asks";
        Trapped: TestPage "GV Asks";
    begin
        T.Start();
        Trapped.Trap();
        Card.LookupMode(Lookup);
        Card.Run();
        Trapped.DelA.Invoke();
        T.Check(Want);
    end;

    local procedure AsksQuiet(Lookup: Boolean; Want: Text)
    var
        Card: Page "GV Asks Quiet";
        Trapped: TestPage "GV Asks Quiet";
    begin
        T.Start();
        Trapped.Trap();
        Card.LookupMode(Lookup);
        Card.Run();
        Trapped.DelA.Invoke();
        T.Check(Want);
    end;

    [PageHandler]
    procedure H_Page(var P: TestPage "GV Db")
    begin
        DoDb(P);
    end;

    [ModalPageHandler]
    procedure H_Db(var P: TestPage "GV Db")
    begin
        DoDb(P);
    end;

    local procedure DoDb(var P: TestPage "GV Db")
    var
        Row: Record "GV Row";
        Shown: Text;
    begin
        if Pre = 'next' then
            P.Next();
        if Pre.StartsWith('goto') then
            P.GoToKey(1);
        if Pre = 'gotoread' then
            Shown := P.IdCtl.Value;
        if Pre = 'gotodel' then begin
            Row.Get(3);
            Row.Delete();
        end;
        case Act of
            'a':
                P.DelA.Invoke();
            'r':
                P.DelR.Invoke();
            's':
                P.DelSwap.Invoke();
        end;
    end;

    [ModalPageHandler]
    procedure H_Part(var P: TestPage "GV With Part")
    begin
        if Pre = 'goto' then
            P.GoToKey(1);
        P.DelA.Invoke();
    end;

    [ModalPageHandler]
    procedure H_Box(var P: TestPage "GV With Box")
    begin
        if Pre = 'goto' then
            P.GoToKey(1);
        P.DelA.Invoke();
    end;

    [ModalPageHandler]
    procedure H_Repeater(var P: TestPage "GV Repeater")
    begin
        P.GoToKey(1);
        P.DelA.Invoke();
    end;
}
