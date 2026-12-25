// A Card run twice through a Page variable, by way of the run (al-runner 10549, 10550): a TestPage's Trap(), lookup mode,
// OnFindRecord and OnNextRecord, a temporary source, no record. Each expected log is Business Central's (corpus PR 2701).
// Test names: source (S stored, ST temporary), run (M RunModal, R Run, T trapped Run, L lookup mode, F OnFindRecord, N OnNextRecord,
// B both; PR and PM: Page.Run and Page.RunModal without a variable), OnOpenPage (N reads nothing, L reads the last row), what
// the variable was given (`case Given`). A log: Rec and its row count when OnOpenPage starts, the row it leaves, the row shown.
table 65940 "NRF HR Row"
{
    fields { field(1; Id; Integer) { } field(2; Grp; Integer) { } field(3; Val; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } key(G; Grp) { } }
}
codeunit 65941 "NRF HR Log"
{
    SingleInstance = true;
    var
        T: Text;
        Mv: Text;
        First: Integer;
    procedure Start(NewMove: Text; NewFirst: Integer)
    begin
        T := '';
        Mv := NewMove;
        First := NewFirst;
    end;
    procedure Add(S: Text) begin T += S + ';'; end;
    procedure Get(): Text begin exit(T); end;
    procedure Move(): Text begin exit(Mv); end;
    procedure FirstId(): Integer begin exit(First); end;
    procedure Fill(var Row: Record "NRF HR Row"; Id: Integer)
    begin
        Row.Id := Id;
        case Id of
            0: begin Row.Grp := 40; Row.Val := 30; end;
            1: begin Row.Grp := 20; Row.Val := 50; end;
            2: begin Row.Grp := 50; Row.Val := 10; end;
            3: begin Row.Grp := 10; Row.Val := 40; end;
            4: begin Row.Grp := 30; Row.Val := 20; end;
        end;
    end;
}
page 65942 "NRF HR S"
{
    PageType = Card;
    SourceTable = "NRF HR Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    var
        Log: Codeunit "NRF HR Log";
        G: Integer;
        F2: Text;
    begin
        G := Rec.FilterGroup();
        Rec.FilterGroup(2);
        F2 := Rec.GetFilters();
        Rec.FilterGroup(G);
        Log.Add(StrSubstNo('O%1/%2', Rec.Id, Rec.Count()) + '[' + Rec.GetFilters() + '|' + F2 + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending(), 0, 9) + '|' + Format(Rec.MarkedOnly(), 0, 9) + ']');
        case Log.Move() of
            'L': if Rec.FindLast() then;
            'F': if Rec.FindFirst() then;
        end;
        Log.Add(StrSubstNo('L%1', Rec.Id));
    end;
}
page 65943 "NRF HR SF"
{
    PageType = Card;
    SourceTable = "NRF HR Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    var
        Log: Codeunit "NRF HR Log";
        G: Integer;
        F2: Text;
    begin
        G := Rec.FilterGroup();
        Rec.FilterGroup(2);
        F2 := Rec.GetFilters();
        Rec.FilterGroup(G);
        Log.Add(StrSubstNo('O%1/%2', Rec.Id, Rec.Count()) + '[' + Rec.GetFilters() + '|' + F2 + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending(), 0, 9) + '|' + Format(Rec.MarkedOnly(), 0, 9) + ']');
        case Log.Move() of
            'L': if Rec.FindLast() then;
            'H': begin Rec.SetRange(Id, 1, 4); if Rec.FindLast() then; end;
            'F': if Rec.FindFirst() then;
        end;
        Log.Add(StrSubstNo('L%1', Rec.Id));
    end;
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
}
page 65944 "NRF HR SN"
{
    PageType = Card;
    SourceTable = "NRF HR Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    var
        Log: Codeunit "NRF HR Log";
        G: Integer;
        F2: Text;
    begin
        G := Rec.FilterGroup();
        Rec.FilterGroup(2);
        F2 := Rec.GetFilters();
        Rec.FilterGroup(G);
        Log.Add(StrSubstNo('O%1/%2', Rec.Id, Rec.Count()) + '[' + Rec.GetFilters() + '|' + F2 + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending(), 0, 9) + '|' + Format(Rec.MarkedOnly(), 0, 9) + ']');
        case Log.Move() of
            'L': if Rec.FindLast() then;
            'F': if Rec.FindFirst() then;
        end;
        Log.Add(StrSubstNo('L%1', Rec.Id));
    end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
}
page 65945 "NRF HR SB"
{
    PageType = Card;
    SourceTable = "NRF HR Row";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    var
        Log: Codeunit "NRF HR Log";
        G: Integer;
        F2: Text;
    begin
        G := Rec.FilterGroup();
        Rec.FilterGroup(2);
        F2 := Rec.GetFilters();
        Rec.FilterGroup(G);
        Log.Add(StrSubstNo('O%1/%2', Rec.Id, Rec.Count()) + '[' + Rec.GetFilters() + '|' + F2 + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending(), 0, 9) + '|' + Format(Rec.MarkedOnly(), 0, 9) + ']');
        case Log.Move() of
            'L': if Rec.FindLast() then;
            'F': if Rec.FindFirst() then;
        end;
        Log.Add(StrSubstNo('L%1', Rec.Id));
    end;
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
}
page 65946 "NRF HR ST"
{
    PageType = Card;
    SourceTable = "NRF HR Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    var
        Log: Codeunit "NRF HR Log";
        G: Integer;
        F2: Text;
        i: Integer;
    begin
        G := Rec.FilterGroup();
        Rec.FilterGroup(2);
        F2 := Rec.GetFilters();
        Rec.FilterGroup(G);
        Log.Add(StrSubstNo('O%1/%2', Rec.Id, Rec.Count()) + '[' + Rec.GetFilters() + '|' + F2 + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending(), 0, 9) + '|' + Format(Rec.MarkedOnly(), 0, 9) + ']');
        if Rec.IsEmpty() then
            for i := Log.FirstId() to 4 do begin
                Log.Fill(Rec, i);
                Rec.Insert();
            end;
        case Log.Move() of
            'L': if Rec.FindLast() then;
            'F': if Rec.FindFirst() then;
        end;
        Log.Add(StrSubstNo('L%1', Rec.Id));
    end;
}
page 65947 "NRF HR STF"
{
    PageType = Card;
    SourceTable = "NRF HR Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    var
        Log: Codeunit "NRF HR Log";
        G: Integer;
        F2: Text;
        i: Integer;
    begin
        G := Rec.FilterGroup();
        Rec.FilterGroup(2);
        F2 := Rec.GetFilters();
        Rec.FilterGroup(G);
        Log.Add(StrSubstNo('O%1/%2', Rec.Id, Rec.Count()) + '[' + Rec.GetFilters() + '|' + F2 + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending(), 0, 9) + '|' + Format(Rec.MarkedOnly(), 0, 9) + ']');
        if Rec.IsEmpty() then
            for i := Log.FirstId() to 4 do begin
                Log.Fill(Rec, i);
                Rec.Insert();
            end;
        case Log.Move() of
            'L': if Rec.FindLast() then;
            'F': if Rec.FindFirst() then;
        end;
        Log.Add(StrSubstNo('L%1', Rec.Id));
    end;
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
}
page 65948 "NRF HR STN"
{
    PageType = Card;
    SourceTable = "NRF HR Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    var
        Log: Codeunit "NRF HR Log";
        G: Integer;
        F2: Text;
        i: Integer;
    begin
        G := Rec.FilterGroup();
        Rec.FilterGroup(2);
        F2 := Rec.GetFilters();
        Rec.FilterGroup(G);
        Log.Add(StrSubstNo('O%1/%2', Rec.Id, Rec.Count()) + '[' + Rec.GetFilters() + '|' + F2 + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending(), 0, 9) + '|' + Format(Rec.MarkedOnly(), 0, 9) + ']');
        if Rec.IsEmpty() then
            for i := Log.FirstId() to 4 do begin
                Log.Fill(Rec, i);
                Rec.Insert();
            end;
        case Log.Move() of
            'L': if Rec.FindLast() then;
            'F': if Rec.FindFirst() then;
        end;
        Log.Add(StrSubstNo('L%1', Rec.Id));
    end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
}
page 65949 "NRF HR STB"
{
    PageType = Card;
    SourceTable = "NRF HR Row";
    SourceTableTemporary = true;
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    var
        Log: Codeunit "NRF HR Log";
        G: Integer;
        F2: Text;
        i: Integer;
    begin
        G := Rec.FilterGroup();
        Rec.FilterGroup(2);
        F2 := Rec.GetFilters();
        Rec.FilterGroup(G);
        Log.Add(StrSubstNo('O%1/%2', Rec.Id, Rec.Count()) + '[' + Rec.GetFilters() + '|' + F2 + '|' + Rec.CurrentKey() + '|' + Format(Rec.Ascending(), 0, 9) + '|' + Format(Rec.MarkedOnly(), 0, 9) + ']');
        if Rec.IsEmpty() then
            for i := Log.FirstId() to 4 do begin
                Log.Fill(Rec, i);
                Rec.Insert();
            end;
        case Log.Move() of
            'L': if Rec.FindLast() then;
            'F': if Rec.FindFirst() then;
        end;
        Log.Add(StrSubstNo('L%1', Rec.Id));
    end;
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
}
codeunit 65950 "NRF HR S Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Log: Codeunit "NRF HR Log";
    [Test]
    procedure S_T_L_fo()
    begin
        Variable('L', 'fo', false, 't');
        Is('O1/5[||Id|true|false];L4;S1;-;O0/5[||Id|true|false];L4;S0;-;');
    end;
    [Test]
    procedure S_LT_L_k()
    begin
        Variable('L', 'k', true, 't');
        Is('O3/5[||Id|true|false];L4;S3;-;O0/5[||Id|true|false];L4;S0;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure S_R_L_fi()
    begin
        Variable('L', 'fi', false, 'r');
        Is('O3/5[||Id|true|false];L4;S3;-;O0/5[||Id|true|false];L4;S0;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure S_R_L_v()
    begin
        Variable('L', 'v', false, 'r');
        Is('O0/3[Id: 2..4||Id|true|false];L4;S2;-;O0/5[||Id|true|false];L4;S0;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S_LM_L_kfo()
    begin
        Variable('L', 'kfo', true, 'm');
        Is('O1/5[||Id|true|false];L4;S1;-;O1/5[||Id|true|false];L4;S1;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure S_LR_L_dk()
    begin
        Variable('L', 'dk', true, 'r');
        Is('O3/5[||Id|true|false];L4;S3;-;O0/5[||Id|true|false];L4;S0;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S_M_L_da()
    begin
        Variable('L', 'da', false, 'm');
        Is('O3/5[||Id|true|false];L4;S3;-;O3/5[||Id|true|false];L4;S3;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure S_R_L_da()
    begin
        Variable('L', 'da', false, 'r');
        Is('O3/5[||Id|true|false];L4;S3;-;O0/5[||Id|true|false];L4;S0;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure S_PR_L_0()
    begin
        Plain('PR', 'L', 0);
        Is('O0/5[||Id|true|false];L4;S0;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure S_PR_L_1()
    begin
        Plain('PR', 'L', 1);
        Is('O0/4[||Id|true|false];L4;S4;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S_PM_L_0()
    begin
        Plain('PM', 'L', 0);
        Is('O0/5[||Id|true|false];L4;S0;');
    end;
    // SetRecord between two trapped runs (`TrappedThenSetRecord`; steps: S_T_*_v second run, S_T_*_* first run).
    [Test]
    procedure S_T_N_v_SetRecord()
    begin
        TrappedThenSetRecord('N', true);
        Is('O0/3[Id: 2..4||Id|true|false];L0;S2;-;O1/5[||Id|true|false];L1;S1;-;');
    end;
    [Test]
    procedure S_T_L_v_SetRecord()
    begin
        TrappedThenSetRecord('L', true);
        Is('O0/3[Id: 2..4||Id|true|false];L4;S2;-;O1/5[||Id|true|false];L4;S1;-;');
    end;
    // The first run was given a record, no view: main shows the same, and the test names no assumption.
    [Test]
    procedure S_T_N_r_SetRecord()
    begin
        TrappedThenSetRecord('N', false);
        Is('O3/5[||Id|true|false];L3;S3;-;O1/5[||Id|true|false];L1;S1;-;');
    end;
    // Not measured, main's row (the "Not for" list of the entry): the second RunModal of a variable that was given nothing.
    [Test]
    [HandlerFunctions('ToFirstH')]
    procedure Open_S_M_L_0_FromRow1()
    var
        P: Page "NRF HR S";
    begin
        Seed(1, 'L');
        P.RunModal();
        P.RunModal();
        Is('O0/4[||Id|true|false];L4;S4;O1/4[||Id|true|false];L4;S4;');
    end;
    // Not measured, main's row (the "Not for" list of the entry): no record given, and OnOpenPage's own filter hides row 0.
    [Test]
    [HandlerFunctions('ModalSFH')]
    procedure Open_S_PFM_H_0()
    begin
        Seed(0, 'H');
        Page.RunModal(Page::"NRF HR SF");
        Is('O0/5[||Id|true|false];L4;S4;');
    end;
    local procedure Is(Expected: Text) begin if Log.Get() <> Expected then Error('seen %1', Log.Get()); end;
    local procedure Seed(FirstId: Integer; Move: Text)
    var
        Row: Record "NRF HR Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := FirstId to 4 do begin
            Log.Fill(Row, i);
            Row.Insert();
        end;
        Log.Start(Move, FirstId);
    end;
    local procedure Plain(Way: Text; Move: Text; FirstId: Integer)
    var
        TP: TestPage "NRF HR S";
    begin
        Seed(FirstId, Move);
        case Way of
            'PR': Page.Run(Page::"NRF HR S");
            'PM': Page.RunModal(Page::"NRF HR S");
            'OE': begin TP.OpenEdit(); Log.Add('S' + TP.IdCtl.Value()); TP.Close(); end;
            'OV': begin TP.OpenView(); Log.Add('S' + TP.IdCtl.Value()); TP.Close(); end;
        end;
    end;
    local procedure Variable(Move: Text; Given: Text; Lookup: Boolean; Kind: Text)
    var
        P: Page "NRF HR S";
        TP: TestPage "NRF HR S";
        Row: Record "NRF HR Row";
        i: Integer;
        Run: Integer;
    begin
        Seed(0, Move);
        case Given of
            'fi': begin Row.SetRange(Id, 2, 4); Log.Fill(Row, 3); P.SetRecord(Row); end;
            'fo': begin Row.SetRange(Id, 2, 4); Log.Fill(Row, 1); P.SetRecord(Row); end;
            'k': begin Row.SetCurrentKey(Grp); Log.Fill(Row, 3); P.SetRecord(Row); end;
            'kfo': begin Row.SetCurrentKey(Grp); Row.SetRange(Id, 2, 4); Log.Fill(Row, 1); P.SetRecord(Row); end;
            'dk': begin Row.SetCurrentKey(Grp); Row.Ascending(false); Log.Fill(Row, 3); P.SetRecord(Row); end;
            'v': begin Row.SetRange(Id, 2, 4); P.SetTableView(Row); end;
            'da': begin Row.SetCurrentKey(Grp); Row.SetAscending(Grp, false); Log.Fill(Row, 3); P.SetRecord(Row); end;
        end;
        if Lookup then
            P.LookupMode(true);
        for Run := 1 to 2 do begin
            case Kind of
                'm': P.RunModal();
                'r': P.Run();
                't': begin TP.Trap(); P.Run(); Log.Add('S' + TP.IdCtl.Value()); TP.Close(); end;
            end;
            Log.Add('-');
        end;
    end;
    local procedure TrappedThenSetRecord(Move: Text; View: Boolean)
    var
        P: Page "NRF HR S";
        TP: TestPage "NRF HR S";
        Row: Record "NRF HR Row";
        Other: Record "NRF HR Row";
    begin
        Seed(0, Move);
        if View then begin
            Row.SetRange(Id, 2, 4);
            P.SetTableView(Row);
        end else begin
            Row.Get(3);
            P.SetRecord(Row);
        end;
        TP.Trap(); P.Run(); Log.Add('S' + TP.IdCtl.Value()); TP.Close();
        Log.Add('-');
        Other.Get(1);
        P.SetRecord(Other);
        TP.Trap(); P.Run(); Log.Add('S' + TP.IdCtl.Value()); TP.Close();
        Log.Add('-');
    end;
    [ModalPageHandler]
    procedure ToFirstH(var P: TestPage "NRF HR S")
    begin
        Log.Add('S' + P.IdCtl.Value());
        P.First();
    end;
    [ModalPageHandler]
    procedure ModalSFH(var P: TestPage "NRF HR SF") begin Log.Add('S' + P.IdCtl.Value()); end;
    [ModalPageHandler]
    procedure ModalH(var P: TestPage "NRF HR S")
    begin
        Log.Add('S' + P.IdCtl.Value());
    end;
    [PageHandler]
    procedure RunH(var P: TestPage "NRF HR S")
    begin
        Log.Add('S' + P.IdCtl.Value());
    end;
}
codeunit 65951 "NRF HR SF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Log: Codeunit "NRF HR Log";
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S_FM_N_v()
    begin
        Variable('N', 'v', false, 'm');
        Is('O0/3[Id: 2..4||Id|true|false];L0;S2;-;O2/3[Id: 2..4||Id|true|false];L2;S2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S_FM_L_v()
    begin
        Variable('L', 'v', false, 'm');
        Is('O0/3[Id: 2..4||Id|true|false];L4;S2;-;O2/3[Id: 2..4||Id|true|false];L4;S2;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure S_FR_L_vo()
    begin
        Variable('L', 'vo', false, 'r');
        Is('O1/3[Id: 2..4||Id|true|false];L4;S2;-;O0/5[||Id|true|false];L4;S0;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S_LFM_L_v()
    begin
        Variable('L', 'v', true, 'm');
        Is('O0/3[Id: 2..4||Id|true|false];L4;S2;-;O2/3[Id: 2..4||Id|true|false];L4;S2;-;');
    end;
    local procedure Is(Expected: Text) begin if Log.Get() <> Expected then Error('seen %1', Log.Get()); end;
    local procedure Seed(FirstId: Integer; Move: Text)
    var
        Row: Record "NRF HR Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := FirstId to 4 do begin
            Log.Fill(Row, i);
            Row.Insert();
        end;
        Log.Start(Move, FirstId);
    end;
    local procedure Variable(Move: Text; Given: Text; Lookup: Boolean; Kind: Text)
    var
        P: Page "NRF HR SF";
        TP: TestPage "NRF HR SF";
        Row: Record "NRF HR Row";
        i: Integer;
        Run: Integer;
    begin
        Seed(0, Move);
        case Given of
            'v': begin Row.SetRange(Id, 2, 4); P.SetTableView(Row); end;
            'vo': begin Row.SetRange(Id, 2, 4); P.SetTableView(Row); Log.Fill(Row, 1); P.SetRecord(Row); end;
        end;
        if Lookup then
            P.LookupMode(true);
        for Run := 1 to 2 do begin
            case Kind of
                'm': P.RunModal();
                'r': P.Run();
                't': begin TP.Trap(); P.Run(); Log.Add('S' + TP.IdCtl.Value()); TP.Close(); end;
            end;
            Log.Add('-');
        end;
    end;
    [ModalPageHandler]
    procedure ModalH(var P: TestPage "NRF HR SF")
    begin
        Log.Add('S' + P.IdCtl.Value());
    end;
    [PageHandler]
    procedure RunH(var P: TestPage "NRF HR SF")
    begin
        Log.Add('S' + P.IdCtl.Value());
    end;
}
codeunit 65952 "NRF HR SN Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Log: Codeunit "NRF HR Log";
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S_NM_L_g2()
    begin
        Variable('L', 'g2', false, 'm');
        Is('O1/5[||Id|true|false];L4;S1;-;O1/5[||Id|true|false];L4;S1;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure S_NR_L_gf()
    begin
        Variable('L', 'gf', false, 'r');
        Is('O1/5[||Id|true|false];L4;S1;-;O0/5[||Id|true|false];L4;S0;-;');
    end;
    local procedure Is(Expected: Text) begin if Log.Get() <> Expected then Error('seen %1', Log.Get()); end;
    local procedure Seed(FirstId: Integer; Move: Text)
    var
        Row: Record "NRF HR Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := FirstId to 4 do begin
            Log.Fill(Row, i);
            Row.Insert();
        end;
        Log.Start(Move, FirstId);
    end;
    local procedure Variable(Move: Text; Given: Text; Lookup: Boolean; Kind: Text)
    var
        P: Page "NRF HR SN";
        TP: TestPage "NRF HR SN";
        Row: Record "NRF HR Row";
        i: Integer;
        Run: Integer;
    begin
        Seed(0, Move);
        case Given of
            'g2': begin Row.FilterGroup(2); Row.SetRange(Id, 2, 4); Row.FilterGroup(0); Log.Fill(Row, 1); P.SetRecord(Row); end;
            'gf': begin Row.SetRange(Grp, 25, 55); Log.Fill(Row, 1); P.SetRecord(Row); end;
        end;
        if Lookup then
            P.LookupMode(true);
        for Run := 1 to 2 do begin
            case Kind of
                'm': P.RunModal();
                'r': P.Run();
                't': begin TP.Trap(); P.Run(); Log.Add('S' + TP.IdCtl.Value()); TP.Close(); end;
            end;
            Log.Add('-');
        end;
    end;
    [ModalPageHandler]
    procedure ModalH(var P: TestPage "NRF HR SN")
    begin
        Log.Add('S' + P.IdCtl.Value());
    end;
    [PageHandler]
    procedure RunH(var P: TestPage "NRF HR SN")
    begin
        Log.Add('S' + P.IdCtl.Value());
    end;
}
codeunit 65953 "NRF HR SB Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Log: Codeunit "NRF HR Log";
    [Test]
    [HandlerFunctions('ModalH')]
    procedure S_BM_N_vo()
    begin
        Variable('N', 'vo', false, 'm');
        Is('O1/3[Id: 2..4||Id|true|false];L1;S2;-;O2/3[Id: 2..4||Id|true|false];L2;S2;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure S_BR_L_v()
    begin
        Variable('L', 'v', false, 'r');
        Is('O0/3[Id: 2..4||Id|true|false];L4;S2;-;O0/5[||Id|true|false];L4;S0;-;');
    end;
    local procedure Is(Expected: Text) begin if Log.Get() <> Expected then Error('seen %1', Log.Get()); end;
    local procedure Seed(FirstId: Integer; Move: Text)
    var
        Row: Record "NRF HR Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := FirstId to 4 do begin
            Log.Fill(Row, i);
            Row.Insert();
        end;
        Log.Start(Move, FirstId);
    end;
    local procedure Variable(Move: Text; Given: Text; Lookup: Boolean; Kind: Text)
    var
        P: Page "NRF HR SB";
        TP: TestPage "NRF HR SB";
        Row: Record "NRF HR Row";
        i: Integer;
        Run: Integer;
    begin
        Seed(0, Move);
        case Given of
            'v': begin Row.SetRange(Id, 2, 4); P.SetTableView(Row); end;
            'vo': begin Row.SetRange(Id, 2, 4); P.SetTableView(Row); Log.Fill(Row, 1); P.SetRecord(Row); end;
        end;
        if Lookup then
            P.LookupMode(true);
        for Run := 1 to 2 do begin
            case Kind of
                'm': P.RunModal();
                'r': P.Run();
                't': begin TP.Trap(); P.Run(); Log.Add('S' + TP.IdCtl.Value()); TP.Close(); end;
            end;
            Log.Add('-');
        end;
    end;
    [ModalPageHandler]
    procedure ModalH(var P: TestPage "NRF HR SB")
    begin
        Log.Add('S' + P.IdCtl.Value());
    end;
    [PageHandler]
    procedure RunH(var P: TestPage "NRF HR SB")
    begin
        Log.Add('S' + P.IdCtl.Value());
    end;
}
codeunit 65954 "NRF HR ST Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Log: Codeunit "NRF HR Log";
    [Test]
    [HandlerFunctions('RunH')]
    procedure ST_PR_L_0()
    begin
        Plain('PR', 'L', 0);
        Is('O0/0[||Id|true|false];L4;S4;');
    end;
    [Test]
    procedure ST_T_L_fi()
    begin
        Variable('L', 'fi', false, 't');
        Is('O3/0[||Id|true|false];L4;S4;-;O0/0[||Id|true|false];L4;S4;-;');
    end;
    [Test]
    procedure ST_LT_L_v()
    begin
        Variable('L', 'v', true, 't');
        Is('O0/0[Id: 2..4||Id|true|false];L4;S4;-;O0/0[||Id|true|false];L4;S4;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure ST_LR_L_0()
    begin
        Variable('L', '0', true, 'r');
        Is('O0/0[||Id|true|false];L4;S4;-;O0/0[||Id|true|false];L4;S4;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure ST_LR_N_0()
    begin
        Variable('N', '0', true, 'r');
        Is('O0/0[||Id|true|false];L4;S4;-;O0/0[||Id|true|false];L4;S4;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST_PM_L_0()
    begin
        Plain('PM', 'L', 0);
        Is('O0/0[||Id|true|false];L4;S0;');
    end;
    local procedure Is(Expected: Text) begin if Log.Get() <> Expected then Error('seen %1', Log.Get()); end;
    local procedure Seed(FirstId: Integer; Move: Text)
    var
        Row: Record "NRF HR Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := FirstId to 4 do begin
            Log.Fill(Row, i);
            Row.Insert();
        end;
        Log.Start(Move, FirstId);
    end;
    local procedure Plain(Way: Text; Move: Text; FirstId: Integer)
    var
        TP: TestPage "NRF HR ST";
    begin
        Seed(FirstId, Move);
        case Way of
            'PR': Page.Run(Page::"NRF HR ST");
            'PM': Page.RunModal(Page::"NRF HR ST");
            'OE': begin TP.OpenEdit(); Log.Add('S' + TP.IdCtl.Value()); TP.Close(); end;
            'OV': begin TP.OpenView(); Log.Add('S' + TP.IdCtl.Value()); TP.Close(); end;
        end;
    end;
    local procedure Variable(Move: Text; Given: Text; Lookup: Boolean; Kind: Text)
    var
        P: Page "NRF HR ST";
        TP: TestPage "NRF HR ST";
        Row: Record "NRF HR Row";
        i: Integer;
        Run: Integer;
    begin
        Seed(0, Move);
        case Given of
            'fi': begin Row.SetRange(Id, 2, 4); Log.Fill(Row, 3); P.SetRecord(Row); end;
            'v': begin Row.SetRange(Id, 2, 4); P.SetTableView(Row); end;
        end;
        if Lookup then
            P.LookupMode(true);
        for Run := 1 to 2 do begin
            case Kind of
                'm': P.RunModal();
                'r': P.Run();
                't': begin TP.Trap(); P.Run(); Log.Add('S' + TP.IdCtl.Value()); TP.Close(); end;
            end;
            Log.Add('-');
        end;
    end;
    [ModalPageHandler]
    procedure ModalH(var P: TestPage "NRF HR ST")
    begin
        Log.Add('S' + P.IdCtl.Value());
    end;
    [PageHandler]
    procedure RunH(var P: TestPage "NRF HR ST")
    begin
        Log.Add('S' + P.IdCtl.Value());
    end;
}
codeunit 65955 "NRF HR STF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Log: Codeunit "NRF HR Log";
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST_FM_L_v()
    begin
        Variable('L', 'v', false, 'm');
        Is('O0/0[Id: 2..4||Id|true|false];L4;S2;-;O2/3[Id: 2..4||Id|true|false];L4;S2;-;');
    end;
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST_LFM_L_v()
    begin
        Variable('L', 'v', true, 'm');
        Is('O0/0[Id: 2..4||Id|true|false];L4;S2;-;O2/3[Id: 2..4||Id|true|false];L4;S2;-;');
    end;
    local procedure Is(Expected: Text) begin if Log.Get() <> Expected then Error('seen %1', Log.Get()); end;
    local procedure Seed(FirstId: Integer; Move: Text)
    var
        Row: Record "NRF HR Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := FirstId to 4 do begin
            Log.Fill(Row, i);
            Row.Insert();
        end;
        Log.Start(Move, FirstId);
    end;
    local procedure Variable(Move: Text; Given: Text; Lookup: Boolean; Kind: Text)
    var
        P: Page "NRF HR STF";
        TP: TestPage "NRF HR STF";
        Row: Record "NRF HR Row";
        i: Integer;
        Run: Integer;
    begin
        Seed(0, Move);
        case Given of
            'v': begin Row.SetRange(Id, 2, 4); P.SetTableView(Row); end;
        end;
        if Lookup then
            P.LookupMode(true);
        for Run := 1 to 2 do begin
            case Kind of
                'm': P.RunModal();
                'r': P.Run();
                't': begin TP.Trap(); P.Run(); Log.Add('S' + TP.IdCtl.Value()); TP.Close(); end;
            end;
            Log.Add('-');
        end;
    end;
    [ModalPageHandler]
    procedure ModalH(var P: TestPage "NRF HR STF")
    begin
        Log.Add('S' + P.IdCtl.Value());
    end;
    [PageHandler]
    procedure RunH(var P: TestPage "NRF HR STF")
    begin
        Log.Add('S' + P.IdCtl.Value());
    end;
}
codeunit 65956 "NRF HR STN Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Log: Codeunit "NRF HR Log";
    [Test]
    [HandlerFunctions('RunH')]
    procedure ST_NR_L_fi()
    begin
        Variable('L', 'fi', false, 'r');
        Is('O3/0[||Id|true|false];L4;S4;-;O0/0[||Id|true|false];L4;S4;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure ST_NR_N_0()
    begin
        Variable('N', '0', false, 'r');
        Is('O0/0[||Id|true|false];L4;S4;-;O0/0[||Id|true|false];L4;S4;-;');
    end;
    [Test]
    [HandlerFunctions('RunH')]
    procedure ST_NR_L_v()
    begin
        Variable('L', 'v', false, 'r');
        Is('O0/0[Id: 2..4||Id|true|false];L4;S4;-;O0/0[||Id|true|false];L4;S4;-;');
    end;
    local procedure Is(Expected: Text) begin if Log.Get() <> Expected then Error('seen %1', Log.Get()); end;
    local procedure Seed(FirstId: Integer; Move: Text)
    var
        Row: Record "NRF HR Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := FirstId to 4 do begin
            Log.Fill(Row, i);
            Row.Insert();
        end;
        Log.Start(Move, FirstId);
    end;
    local procedure Variable(Move: Text; Given: Text; Lookup: Boolean; Kind: Text)
    var
        P: Page "NRF HR STN";
        TP: TestPage "NRF HR STN";
        Row: Record "NRF HR Row";
        i: Integer;
        Run: Integer;
    begin
        Seed(0, Move);
        case Given of
            'fi': begin Row.SetRange(Id, 2, 4); Log.Fill(Row, 3); P.SetRecord(Row); end;
            'v': begin Row.SetRange(Id, 2, 4); P.SetTableView(Row); end;
        end;
        if Lookup then
            P.LookupMode(true);
        for Run := 1 to 2 do begin
            case Kind of
                'm': P.RunModal();
                'r': P.Run();
                't': begin TP.Trap(); P.Run(); Log.Add('S' + TP.IdCtl.Value()); TP.Close(); end;
            end;
            Log.Add('-');
        end;
    end;
    [ModalPageHandler]
    procedure ModalH(var P: TestPage "NRF HR STN")
    begin
        Log.Add('S' + P.IdCtl.Value());
    end;
    [PageHandler]
    procedure RunH(var P: TestPage "NRF HR STN")
    begin
        Log.Add('S' + P.IdCtl.Value());
    end;
}
codeunit 65957 "NRF HR STB Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Log: Codeunit "NRF HR Log";
    [Test]
    [HandlerFunctions('ModalH')]
    procedure ST_BM_L_v()
    begin
        Variable('L', 'v', false, 'm');
        Is('O0/0[Id: 2..4||Id|true|false];L4;S2;-;O2/3[Id: 2..4||Id|true|false];L4;S2;-;');
    end;
    local procedure Is(Expected: Text) begin if Log.Get() <> Expected then Error('seen %1', Log.Get()); end;
    local procedure Seed(FirstId: Integer; Move: Text)
    var
        Row: Record "NRF HR Row";
        i: Integer;
    begin
        Row.DeleteAll();
        for i := FirstId to 4 do begin
            Log.Fill(Row, i);
            Row.Insert();
        end;
        Log.Start(Move, FirstId);
    end;
    local procedure Variable(Move: Text; Given: Text; Lookup: Boolean; Kind: Text)
    var
        P: Page "NRF HR STB";
        TP: TestPage "NRF HR STB";
        Row: Record "NRF HR Row";
        i: Integer;
        Run: Integer;
    begin
        Seed(0, Move);
        case Given of
            'v': begin Row.SetRange(Id, 2, 4); P.SetTableView(Row); end;
        end;
        if Lookup then
            P.LookupMode(true);
        for Run := 1 to 2 do begin
            case Kind of
                'm': P.RunModal();
                'r': P.Run();
                't': begin TP.Trap(); P.Run(); Log.Add('S' + TP.IdCtl.Value()); TP.Close(); end;
            end;
            Log.Add('-');
        end;
    end;
    [ModalPageHandler]
    procedure ModalH(var P: TestPage "NRF HR STB")
    begin
        Log.Add('S' + P.IdCtl.Value());
    end;
    [PageHandler]
    procedure RunH(var P: TestPage "NRF HR STB")
    begin
        Log.Add('S' + P.IdCtl.Value());
    end;
}
