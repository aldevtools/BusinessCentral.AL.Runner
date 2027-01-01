// Names: route (T temporary source, R RunObject, C database OnAction) and view change, then rows_position.
// Each log is what BC showed: the close event, the answer, GetRecord. "nav" reaches the row by TestPage.GoToKey.
// Read: a Card with OnAfterGetRecord and no close event subscriber.
codeunit 93553 "GP Cells"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        T: Codeunit "GP Trace";

    [Test] [HandlerFunctions('H_Temp')] procedure T_none_3_2() begin Temp('none', 3, 2, false, 'Ec 2:7c2;a OK;g 2:7c3;'); end;
    [Test] [HandlerFunctions('H_Temp')] procedure T_none_3_3() begin Temp('none', 3, 3, false, 'Ec 3:7c2;a OK;g 3:7c3;'); end;
    [Test] [HandlerFunctions('H_Temp')] procedure T_none_20_20() begin Temp('none', 20, 20, false, 'Ec 20:7c19;a OK;g 20:7c20;'); end;
    [Test] [HandlerFunctions('H_Temp')] procedure T_moth_3_3() begin Temp('moth', 3, 3, false, 'Ec 3:7c1;a OK;g 3:7c3;'); end;
    [Test] [HandlerFunctions('H_Temp')] procedure T_desc_2_2() begin Temp('desc', 2, 2, false, 'Ec 2:7c1;a OK;g 2:7c2;'); end;
    [Test] [HandlerFunctions('H_Temp')] procedure Tnav_none_3_3() begin Temp('none', 3, 3, true, 'Ec 3:7c2;a OK;g 3:7c3;'); end;
    [Test] [HandlerFunctions('H_Part')] procedure Tp_none_3_3() begin Part(3, 3, 'Ec 3:7c2;a OK;g 3:7c3;'); end;
    [Test] [HandlerFunctions('H_Db')] procedure R_none_3_3() begin Db('none', 3, 3, true, 'Ec 3:7c2;a OK;g 3:7c2;'); end;
    [Test] [HandlerFunctions('H_Db')] procedure R_moth_20_20() begin Db('moth', 20, 20, true, 'Ec 20:7c1;a OK;g 20:7c19;'); end;
    [Test] [HandlerFunctions('H_Db')] procedure C_none_3_3() begin Db('none', 3, 3, false, 'Ec 2:7c2;a OK;g 2:7c2;'); end;

    [Test] [HandlerFunctions('H_Part')] procedure Tpnav_none_3_3() begin PartNav(3, 3, 'Ec 3:7c2;a OK;g 3:7c3;'); end;
    [Test] [HandlerFunctions('H_Db')] procedure Rnav_none_3_3() begin DbNav(3, 3, true, 'Ec 3:7c2;a OK;g 3:7c2;'); end;
    [Test] [HandlerFunctions('H_Db')] procedure Cnav_none_3_3() begin DbNav(3, 3, false, 'Ec 2:7c2;a OK;g 2:7c2;'); end;
    [Test] [HandlerFunctions('H_Read')] procedure Read_3_3() begin Read(3, 3, 'a OK;g 2:7c2;'); end;

    // Given row 1 by SetRecord, moved to row 3 by GoToKey, row 3 deleted: BC closes on row 1 (corpus PR 3203, SR_*). The row
    // given right beside the deleted one (2 and 3) is the row the page moves on to (standalone probe "Beside").
    [Test] [HandlerFunctions('H_Db')] procedure Csr_3_3_from_1() begin DbGiven(1, 3, false, 'Ec 1:7c2;a OK;g 1:7c2;'); end;
    [Test] [HandlerFunctions('H_Db')] procedure Rsr_3_3_from_1() begin DbGiven(1, 3, true, 'Ec 1:7c2;a OK;g 1:7c2;'); end;
    [Test] [HandlerFunctions('H_Db')] procedure Csr_3_3_from_2() begin DbGiven(2, 3, false, 'Ec 2:7c2;a OK;g 2:7c2;'); end;
    [Test] [HandlerFunctions('H_Db')] procedure Rsr_3_3_from_2() begin DbGiven(2, 3, true, 'Ec 2:7c2;a OK;g 2:7c2;'); end;

    // OnOpenPage moves Rec to the last row, off the given one: BC closes by the same rules (standalone probe "Beside").
    [Test] [HandlerFunctions('H_Move')] procedure Mov_invoke_3_1() begin Moved(1, 0, 'Ec 2:7c2;a OK;g 2:7c2;'); end;
    [Test] [HandlerFunctions('H_Move')] procedure Mov_goto_3_1_2() begin Moved(1, 2, 'Ec 1:7c2;a OK;g 1:7c2;'); end;

    // Other calls before the delete change nothing: the page closes on the given row 1 (standalone probe "Given").
    [Test] [HandlerFunctions('H_Moves')] procedure Keep_next() begin How := 'next'; DbGiven(1, 3, false, 'Ec 1:7c2;a OK;g 1:7c2;'); end;
    [Test] [HandlerFunctions('H_Moves')] procedure Keep_read() begin How := 'read'; DbGiven(1, 3, false, 'Ec 1:7c2;a OK;g 1:7c2;'); end;
    [Test] [HandlerFunctions('H_Moves')] procedure Keep_static()
    var
        Row: Record "GP Row";
    begin
        How := 'next';
        T.Start('none', 3, 3, false);
        Row.Get(1);
        T.Add('a ' + Format(Page.RunModal(Page::"GP Db", Row)));
        T.Add('g ' + T.State(Row));
        T.Check('Ec 1:7c2;a LookupCancel;g 1:7c2;');
    end;

    local procedure Moved(Given: Integer; GoTo: Integer; Want: Text)
    var
        Card: Page "GP Db Move";
        Row: Record "GP Row";
        Got: Record "GP Row";
    begin
        T.Start('none', 3, GoTo, false);
        Target := GoTo;
        Row.Get(Given);
        Card.SetRecord(Row);
        T.Add('a ' + Format(Card.RunModal()));
        Card.GetRecord(Got);
        T.Add('g ' + T.State(Got));
        T.Check(Want);
    end;

    [ModalPageHandler]
    procedure H_Move(var P: TestPage "GP Db Move")
    begin
        if Target <> 0 then
            P.GoToKey(Target);
        P.DelA.Invoke();
    end;

    [ModalPageHandler]
    procedure H_Moves(var P: TestPage "GP Db")
    var
        Shown: Text;
    begin
        P.GoToKey(2);
        if How = 'next' then
            P.Next();
        if How = 'read' then
            Shown := P.IdCtl.Value;
        P.DelA.Invoke();
    end;

    local procedure DbGiven(Given: Integer; Pos: Integer; Run: Boolean; Want: Text)
    var
        Card: Page "GP Db";
        Row: Record "GP Row";
        Got: Record "GP Row";
    begin
        T.Start('none', 3, Pos, true);
        RunObj := Run;
        Row.Get(Given);
        Card.SetRecord(Row);
        T.Add('a ' + Format(Card.RunModal()));
        Card.GetRecord(Got);
        T.Add('g ' + T.State(Got));
        T.Check(Want);
    end;

    local procedure PartNav(Rows: Integer; Pos: Integer; Want: Text)
    var
        Card: Page "GP Temp Part";
        Got: Record "GP Row";
    begin
        T.Start('none', Rows, Pos, true);
        T.Add('a ' + Format(Card.RunModal()));
        Card.GetRecord(Got);
        T.Add('g ' + T.State(Got));
        T.Check(Want);
    end;

    local procedure DbNav(Rows: Integer; Pos: Integer; Run: Boolean; Want: Text)
    var
        Card: Page "GP Db";
        Got: Record "GP Row";
    begin
        T.Start('none', Rows, Pos, true);
        RunObj := Run;
        T.Add('a ' + Format(Card.RunModal()));
        Card.GetRecord(Got);
        T.Add('g ' + T.State(Got));
        T.Check(Want);
    end;

    local procedure Read(Rows: Integer; Pos: Integer; Want: Text)
    var
        Card: Page "GP Read";
        Row: Record "GP Row";
        Got: Record "GP Row";
    begin
        T.Start('none', Rows, Pos, false);
        Row.Get(Pos);
        Card.SetRecord(Row);
        T.Add('a ' + Format(Card.RunModal()));
        Card.GetRecord(Got);
        T.Add('g ' + T.State(Got));
        T.Check(Want);
    end;

    [ModalPageHandler]
    procedure H_Read(var P: TestPage "GP Read")
    begin
        P.DelA.Invoke();
    end;

    local procedure Temp(Mode: Text; Rows: Integer; Pos: Integer; Nav: Boolean; Want: Text)
    var
        Card: Page "GP Temp";
        Got: Record "GP Row";
    begin
        T.Start(Mode, Rows, Pos, Nav);
        T.Add('a ' + Format(Card.RunModal()));
        Card.GetRecord(Got);
        T.Add('g ' + T.State(Got));
        T.Check(Want);
    end;

    local procedure Part(Rows: Integer; Pos: Integer; Want: Text)
    var
        Card: Page "GP Temp Part";
        Got: Record "GP Row";
    begin
        T.Start('none', Rows, Pos, false);
        T.Add('a ' + Format(Card.RunModal()));
        Card.GetRecord(Got);
        T.Add('g ' + T.State(Got));
        T.Check(Want);
    end;

    local procedure Db(Mode: Text; Rows: Integer; Pos: Integer; Run: Boolean; Want: Text)
    var
        Card: Page "GP Db";
        Row: Record "GP Row";
        Got: Record "GP Row";
    begin
        T.Start(Mode, Rows, Pos, false);
        RunObj := Run;
        Row.Get(Pos);
        Card.SetRecord(Row);
        T.Add('a ' + Format(Card.RunModal()));
        Card.GetRecord(Got);
        T.Add('g ' + T.State(Got));
        T.Check(Want);
    end;

    [ModalPageHandler]
    procedure H_Temp(var P: TestPage "GP Temp")
    begin
        if T.Navigates() then
            P.GoToKey(T.Position());
        P.DelA.Invoke();
    end;

    [ModalPageHandler]
    procedure H_Part(var P: TestPage "GP Temp Part")
    begin
        if T.Navigates() then
            P.GoToKey(T.Position());
        P.DelA.Invoke();
    end;

    [ModalPageHandler]
    procedure H_Db(var P: TestPage "GP Db")
    begin
        if T.Navigates() then
            P.GoToKey(T.Position());
        if RunObj then
            P.DelR.Invoke()
        else
            P.DelA.Invoke();
    end;

    var
        RunObj: Boolean;
        How: Text;
        Target: Integer;
}
