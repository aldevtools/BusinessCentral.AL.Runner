// Round 3 of the TableRelation lookup from a List: neighbors of a lookup page with row triggers (D), the same page over four
// rows (N), a page extension (B), a page that leaves filter group 2 (G) and a plain page (P). Every trigger logs through "NB Log":
// O open, R:code OnAfterGetRecord, C:code OnAfterGetCurrRecord, Q the close action, Cl OnClosePage. Handler modes: 0 returns,
// 1 OK, 2 Cancel, 3 Close(), 4 raises, 5 OK then raises, 6 Cancel then raises, 7 Close() then raises. Veto: 1 OnQueryClosePage
// refuses every time, 2 the first time only.
codeunit 50986 "NB Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        M: Integer;
        Veto: Integer;

    procedure Set(NewM: Integer; NewVeto: Integer)
    begin
        M := NewM;
        Veto := NewVeto;
        Lines := '';
    end;

    procedure Mode(): Integer
    begin
        exit(M);
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + '; ';
    end;

    procedure Take() Result: Text
    begin
        Result := Lines;
        Lines := '';
    end;

    procedure Query(CloseAction: Action): Boolean
    begin
        Add('Q ' + Format(CloseAction));
        if Veto = 1 then
            exit(false);
        if Veto = 2 then begin
            Veto := 0;
            exit(false);
        end;
        exit(true);
    end;
}

table 50940 "NB Code D"
{
    LookupPageId = "NB Codes D";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50941 "NB Code N"
{
    LookupPageId = "NB Codes N";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50942 "NB Code B"
{
    LookupPageId = "NB Codes B";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50943 "NB Code G"
{
    LookupPageId = "NB Codes G";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50944 "NB Code P"
{
    LookupPageId = "NB Codes P";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50945 "NB Code F"
{
    LookupPageId = "NB Codes F";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50946 "NB Code X"
{
    LookupPageId = "NB Codes X";
    fields { field(1; Code; Code[10]) { } }
    keys { key(PK; Code) { } }
}

table 50970 "NB Row"
{
    fields
    {
        field(1; No; Code[10]) { }
        field(2; RefD; Code[10]) { TableRelation = "NB Code D"; }
        field(3; RefN; Code[10]) { TableRelation = "NB Code N"; }
        field(4; RefB; Code[10]) { TableRelation = "NB Code B"; }
        field(5; RefG; Code[10]) { TableRelation = "NB Code G"; }
        field(6; RefP; Code[10]) { TableRelation = "NB Code P"; }
        field(7; RefF; Code[10]) { TableRelation = "NB Code F"; }
        field(8; RefX; Code[10]) { TableRelation = "NB Code X"; }
    }
    keys { key(PK; No) { } }
}

page 50950 "NB Codes D"
{
    PageType = List;
    SourceTable = "NB Code D";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }
    actions { area(Processing) { action(Ping) { ApplicationArea = All; trigger OnAction() begin Log.Add('A'); end; } } }

    var
        Log: Codeunit "NB Log";

    trigger OnOpenPage()
    begin
        Log.Add('O');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec.Code);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec.Code);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query(CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Add('Cl');
    end;
}

page 50951 "NB Codes N"
{
    PageType = List;
    SourceTable = "NB Code N";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }
    actions { area(Processing) { action(Ping) { ApplicationArea = All; trigger OnAction() begin Log.Add('A'); end; } } }

    var
        Log: Codeunit "NB Log";

    trigger OnOpenPage()
    begin
        Log.Add('O');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec.Code);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec.Code);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query(CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Add('Cl');
    end;
}

page 50952 "NB Codes B"
{
    PageType = List;
    SourceTable = "NB Code B";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }

    var
        Log: Codeunit "NB Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query(CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Add('Cl');
    end;
}

pageextension 50960 "NB Codes B Ext" extends "NB Codes B"
{
    var
        Log: Codeunit "NB Log";

    trigger OnOpenPage()
    begin
        Log.Add('xO');
    end;

    trigger OnClosePage()
    begin
        Log.Add('xCl');
    end;
}

page 50953 "NB Codes G"
{
    PageType = List;
    SourceTable = "NB Code G";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }

    var
        Log: Codeunit "NB Log";

    trigger OnOpenPage()
    begin
        Log.Add('O');
        Rec.FilterGroup(2);
        Rec.SetFilter(Code, '<>D3');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query(CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Add('Cl');
    end;
}

page 50954 "NB Codes P"
{
    PageType = List;
    SourceTable = "NB Code P";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }

    var
        Log: Codeunit "NB Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query(CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Add('Cl');
    end;
}

page 50955 "NB Codes F"
{
    PageType = List;
    SourceTable = "NB Code F";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }
    actions { area(Processing) { action(Ping) { ApplicationArea = All; trigger OnAction() begin Log.Add('A'); end; } } }

    var
        Log: Codeunit "NB Log";

    trigger OnOpenPage()
    begin
        Log.Add('O');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec.Code);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec.Code);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query(CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Add('Cl');
    end;
}

page 50956 "NB Codes X"
{
    PageType = List;
    SourceTable = "NB Code X";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;

    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }
    actions { area(Processing) { action(Ping) { ApplicationArea = All; trigger OnAction() begin Log.Add('A'); end; } } }

    var
        Log: Codeunit "NB Log";

    trigger OnOpenPage()
    begin
        Log.Add('O');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R:' + Rec.Code);
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C:' + Rec.Code);
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        exit(Rec.Next(Steps));
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Log.Query(CloseAction));
    end;

    trigger OnClosePage()
    begin
        Log.Add('Cl');
    end;
}

page 50975 "NB Rows"
{
    PageType = List;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec.No) { }
                field(RefD; Rec.RefD) { }
                field(RefN; Rec.RefN) { }
                field(RefB; Rec.RefB) { }
                field(RefG; Rec.RefG) { }
                field(RefP; Rec.RefP) { }
                field(RefF; Rec.RefF) { }
                field(RefX; Rec.RefX) { }
            }
        }
    }
}

page 50976 "NB Row Card"
{
    PageType = Card;
    SourceTable = "NB Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(No; Rec.No) { }
            field(RefD; Rec.RefD) { }
            field(RefB; Rec.RefB) { }
            field(RefP; Rec.RefP) { }
        }
    }
}

codeunit 50987 "NB Help"
{
    var
        Log: Codeunit "NB Log";

    local procedure Setup(M: Integer; Veto: Integer; Held: Text)
    var
        D: Record "NB Code D";
        N: Record "NB Code N";
        B: Record "NB Code B";
        G: Record "NB Code G";
        P: Record "NB Code P";
        F: Record "NB Code F";
        X: Record "NB Code X";
        R: Record "NB Row";
    begin
        D.DeleteAll();
        D.Code := 'D1';
        D.Insert();
        D.Code := 'D2';
        D.Insert();
        D.Code := 'D3';
        D.Insert();
        N.DeleteAll();
        N.Code := 'D1';
        N.Insert();
        N.Code := 'D2';
        N.Insert();
        N.Code := 'D3';
        N.Insert();
        N.Code := 'D4';
        N.Insert();
        B.DeleteAll();
        B.Code := 'D1';
        B.Insert();
        B.Code := 'D2';
        B.Insert();
        B.Code := 'D3';
        B.Insert();
        G.DeleteAll();
        G.Code := 'D1';
        G.Insert();
        G.Code := 'D2';
        G.Insert();
        G.Code := 'D3';
        G.Insert();
        P.DeleteAll();
        P.Code := 'D1';
        P.Insert();
        P.Code := 'D2';
        P.Insert();
        P.Code := 'D3';
        P.Insert();
        F.DeleteAll();
        F.Code := 'D1';
        F.Insert();
        F.Code := 'D2';
        F.Insert();
        F.Code := 'D3';
        F.Insert();
        X.DeleteAll();
        X.Code := 'D1';
        X.Insert();
        X.Code := 'D2';
        X.Insert();
        X.Code := 'D3';
        X.Insert();
        R.DeleteAll();
        R.No := 'R1';
        R.Insert();
        if Held <> '' then begin
            R.RefD := Held;
            R.RefN := Held;
            R.RefB := Held;
            R.RefG := Held;
            R.RefP := Held;
            R.RefF := Held;
            R.RefX := Held;
            R.Modify();
        end;
        Commit();
        Log.Set(M, Veto);
    end;

    local procedure RowsText() Result: Text
    var
        R: Record "NB Row";
    begin
        if R.FindSet() then
            repeat
                Result += R.No + '=' + R.RefD + R.RefN + R.RefB + R.RefG + R.RefP + R.RefF + R.RefX + ' ';
            until R.Next() = 0;
        Result += '(' + Format(R.Count()) + ')';
    end;

    local procedure LookList(var L: TestPage "NB Rows"; Which: Text): Text
    begin
        case Which of
            'D':
                begin
                    L.RefD.Lookup();
                    exit(L.RefD.Value());
                end;
            'N':
                begin
                    L.RefN.Lookup();
                    exit(L.RefN.Value());
                end;
            'B':
                begin
                    L.RefB.Lookup();
                    exit(L.RefB.Value());
                end;
            'G':
                begin
                    L.RefG.Lookup();
                    exit(L.RefG.Value());
                end;
            'P':
                begin
                    L.RefP.Lookup();
                    exit(L.RefP.Value());
                end;
            'F':
                begin
                    L.RefF.Lookup();
                    exit(L.RefF.Value());
                end;
            'X':
                begin
                    L.RefX.Lookup();
                    exit(L.RefX.Value());
                end;
        end;
    end;

    local procedure LookCard(var Card: TestPage "NB Row Card"; Which: Text): Text
    begin
        case Which of
            'D':
                begin
                    Card.RefD.Lookup();
                    exit(Card.RefD.Value());
                end;
            'B':
                begin
                    Card.RefB.Lookup();
                    exit(Card.RefB.Value());
                end;
            'P':
                begin
                    Card.RefP.Lookup();
                    exit(Card.RefP.Value());
                end;
        end;
    end;

    // How: 'edit' (List, OpenEdit), 'view' (List, OpenView), 'card' (Card, OpenEdit).
    procedure Look(How: Text; Which: Text; M: Integer; Veto: Integer; Held: Text): Text
    var
        L: TestPage "NB Rows";
        Card: TestPage "NB Row Card";
        Row: Record "NB Row";
        V: Text;
        InRows: Text;
    begin
        Setup(M, Veto, Held);
        Row.Get('R1');
        case How of
            'view':
                begin
                    L.OpenView();
                    L.GoToRecord(Row);
                end;
            'card':
                begin
                    Card.OpenEdit();
                    Card.GoToRecord(Row);
                end;
            else begin
                L.OpenEdit();
                L.GoToRecord(Row);
            end;
        end;
        asserterror begin
            if How = 'card' then
                V := LookCard(Card, Which)
            else
                V := LookList(L, Which);
            InRows := RowsText();
            Error('NB_NO_ERROR');
        end;
        exit(StrSubstNo('v=%1 | err=%2 %3 | log=%4 | rowsIn=%5 | rows=%6', V, GetLastErrorText(), GetLastErrorCode(), Log.Take(), InRows, RowsText()));
    end;

    procedure DModal(var P: TestPage "NB Codes D")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('D2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('D2');
        end;
    end;

    procedure NModal(var P: TestPage "NB Codes N")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('D2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('D2');
        end;
    end;

    procedure BModal(var P: TestPage "NB Codes B")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('D2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('D2');
        end;
    end;

    procedure GModal(var P: TestPage "NB Codes G")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('D2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('D2');
        end;
    end;

    procedure PModal(var P: TestPage "NB Codes P")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('D2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('D2');
        end;
    end;

    procedure FModal(var P: TestPage "NB Codes F")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('D2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('D2');
        end;
    end;

    procedure XModal(var P: TestPage "NB Codes X")
    begin
        case Log.Mode() of
            1:
                P.OK().Invoke();
            2:
                P.Cancel().Invoke();
            3:
                P.Close();
            4:
                Error('NB handler error');
            5:
                begin
                    P.OK().Invoke();
                    Error('NB handler error');
                end;
            6:
                begin
                    P.Cancel().Invoke();
                    Error('NB handler error');
                end;
            7:
                begin
                    P.Close();
                    Error('NB handler error');
                end;
            8:
                begin
                    P.GoToKey('D2');
                    P.OK().Invoke();
                end;
            9:
                P.GoToKey('D2');
        end;
    end;
}

codeunit 50991 "NB T01"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure RowTrig_Blank_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 0, 0, ''));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 50992 "NB T02"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure RowTrig_Blank_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 1, 0, ''));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 50993 "NB T03"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure RowTrig_Blank_Cancel()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 2, 0, ''));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 50994 "NB T04"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure RowTrig_Blank_Close()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 3, 0, ''));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 50995 "NB T05"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure RowTrig_Blank_GoToKeyOk()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 8, 0, ''));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 50996 "NB T06"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure RowTrig_Held_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 0, 0, 'D2'));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 50997 "NB T07"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure RowTrig_Held_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 1, 0, 'D2'));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 50998 "NB T08"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure RowTrig_Held_Cancel()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 2, 0, 'D2'));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 50999 "NB T09"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure RowTrig_Held_Close()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 3, 0, 'D2'));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 51000 "NB T10"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure RowTrig_HeldNoRow_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 0, 0, 'D9'));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 51001 "NB T11"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure RowTrig_HeldNoRow_GoToKeyOk()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 8, 0, 'D9'));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 51002 "NB T12"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure RowTrig_HeldFirst_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 0, 0, 'D1'));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 51003 "NB T13"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('NModal')]
    procedure RowTrig_FourRows_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'N', 0, 0, ''));
    end;

    [ModalPageHandler]
    procedure NModal(var P: TestPage "NB Codes N")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.NModal(P);
    end;
}

codeunit 51004 "NB T14"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('NModal')]
    procedure RowTrig_FourRows_Held_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'N', 0, 0, 'D2'));
    end;

    [ModalPageHandler]
    procedure NModal(var P: TestPage "NB Codes N")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.NModal(P);
    end;
}

codeunit 51005 "NB T15"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure RowTrig_View_Returns()
    begin
        Error('OBS %1', Help.Look('view', 'D', 0, 0, ''));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 51006 "NB T16"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure RowTrig_Card_Blank_Returns()
    begin
        Error('OBS %1', Help.Look('card', 'D', 0, 0, ''));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 51007 "NB T17"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure RowTrig_Card_Held_Returns()
    begin
        Error('OBS %1', Help.Look('card', 'D', 0, 0, 'D2'));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 51008 "NB T18"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('BModal')]
    procedure Ext_Blank_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'B', 0, 0, ''));
    end;

    [ModalPageHandler]
    procedure BModal(var P: TestPage "NB Codes B")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.BModal(P);
    end;
}

codeunit 51009 "NB T19"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('BModal')]
    procedure Ext_Blank_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'B', 1, 0, ''));
    end;

    [ModalPageHandler]
    procedure BModal(var P: TestPage "NB Codes B")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.BModal(P);
    end;
}

codeunit 51010 "NB T20"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('BModal')]
    procedure Ext_Held_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'B', 0, 0, 'D2'));
    end;

    [ModalPageHandler]
    procedure BModal(var P: TestPage "NB Codes B")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.BModal(P);
    end;
}

codeunit 51011 "NB T21"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('BModal')]
    procedure Ext_Card_Returns()
    begin
        Error('OBS %1', Help.Look('card', 'B', 0, 0, ''));
    end;

    [ModalPageHandler]
    procedure BModal(var P: TestPage "NB Codes B")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.BModal(P);
    end;
}

codeunit 51012 "NB T22"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('GModal')]
    procedure FilterGroupLeft_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'G', 0, 0, ''));
    end;

    [ModalPageHandler]
    procedure GModal(var P: TestPage "NB Codes G")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.GModal(P);
    end;
}

codeunit 51013 "NB T23"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('GModal')]
    procedure FilterGroupLeft_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'G', 1, 0, ''));
    end;

    [ModalPageHandler]
    procedure GModal(var P: TestPage "NB Codes G")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.GModal(P);
    end;
}

codeunit 51014 "NB T24"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('FModal')]
    procedure OnFindRecord_Blank_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'F', 0, 0, ''));
    end;

    [ModalPageHandler]
    procedure FModal(var P: TestPage "NB Codes F")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.FModal(P);
    end;
}

codeunit 51015 "NB T25"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('FModal')]
    procedure OnFindRecord_Blank_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'F', 1, 0, ''));
    end;

    [ModalPageHandler]
    procedure FModal(var P: TestPage "NB Codes F")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.FModal(P);
    end;
}

codeunit 51016 "NB T26"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('XModal')]
    procedure OnNextRecord_Blank_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'X', 0, 0, ''));
    end;

    [ModalPageHandler]
    procedure XModal(var P: TestPage "NB Codes X")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.XModal(P);
    end;
}

codeunit 51017 "NB T27"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('XModal')]
    procedure OnNextRecord_Blank_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'X', 1, 0, ''));
    end;

    [ModalPageHandler]
    procedure XModal(var P: TestPage "NB Codes X")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.XModal(P);
    end;
}

codeunit 51018 "NB T28"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure Plain_Held_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 0, 0, 'D2'));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51019 "NB T29"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure Plain_Held_NoRow_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 1, 0, 'D9'));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51020 "NB T30"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure Veto_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 0, 1, ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51021 "NB T31"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure Veto_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 1, 1, ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51022 "NB T32"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure Veto_Cancel()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 2, 1, ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51023 "NB T33"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure Veto_Close()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 3, 1, ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51024 "NB T34"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure VetoOnce_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 1, 2, ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51025 "NB T35"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure VetoOnce_Close()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 3, 2, ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51026 "NB T36"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure Veto_View_Returns()
    begin
        Error('OBS %1', Help.Look('view', 'P', 0, 1, ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51027 "NB T37"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure Veto_Card_Returns()
    begin
        Error('OBS %1', Help.Look('card', 'P', 0, 1, ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51028 "NB T38"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure Veto_RowTrig_Returns()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 0, 1, ''));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 51029 "NB T39"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure Veto_Held_Ok()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 1, 1, 'D2'));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51030 "NB T40"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure Error_Plain()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 4, 0, ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51031 "NB T41"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure OkThenError_Plain()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 5, 0, ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51032 "NB T42"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure CancelThenError_Plain()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 6, 0, ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51033 "NB T43"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure CloseThenError_Plain()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 7, 0, ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51034 "NB T44"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure OkThenError_View()
    begin
        Error('OBS %1', Help.Look('view', 'P', 5, 0, ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51035 "NB T45"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure OkThenError_Card()
    begin
        Error('OBS %1', Help.Look('card', 'P', 5, 0, ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}

codeunit 51036 "NB T46"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure OkThenError_RowTrig()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 5, 0, ''));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 51037 "NB T47"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('DModal')]
    procedure CloseThenError_RowTrig()
    begin
        Error('OBS %1', Help.Look('edit', 'D', 7, 0, ''));
    end;

    [ModalPageHandler]
    procedure DModal(var P: TestPage "NB Codes D")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.DModal(P);
    end;
}

codeunit 51038 "NB T48"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('BModal')]
    procedure OkThenError_Ext()
    begin
        Error('OBS %1', Help.Look('edit', 'B', 5, 0, ''));
    end;

    [ModalPageHandler]
    procedure BModal(var P: TestPage "NB Codes B")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.BModal(P);
    end;
}

codeunit 51039 "NB T49"
{
    Subtype = Test;

    var
        Help: Codeunit "NB Help";

    [Test]
    [HandlerFunctions('PModal')]
    procedure OkThenError_Veto()
    begin
        Error('OBS %1', Help.Look('edit', 'P', 5, 1, ''));
    end;

    [ModalPageHandler]
    procedure PModal(var P: TestPage "NB Codes P")
    var
        Handlers: Codeunit "NB Help";
    begin
        Handlers.PModal(P);
    end;
}
