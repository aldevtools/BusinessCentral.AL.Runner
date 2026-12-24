table 50100 "PN Line"
{
    fields
    {
        field(1; "No"; Code[10]) { }
        field(2; Grp; Code[10]) { }
    }
    keys { key(PK; "No") { } }
}

page 50100 "PN WsTemp"
{
    PageType = Worksheet;
    SourceTable = "PN Line";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(DelAll)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.DeleteAll();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    var
        Fill: Boolean;

    procedure SetFill(NewFill: Boolean)
    begin
        Fill := NewFill;
    end;

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;

    trigger OnOpenPage()
    begin
        if Fill then begin
            Rec."No" := 'A1';
            Rec.Grp := 'A';
            Rec.Insert();
        end;
    end;
}

page 50101 "PN WsDb"
{
    PageType = Worksheet;
    SourceTable = "PN Line";

    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(DelAll)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.DeleteAll();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    var
        Fill: Boolean;

    procedure SetFill(NewFill: Boolean)
    begin
        Fill := NewFill;
    end;

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

page 50102 "PN List"
{
    PageType = List;
    SourceTable = "PN Line";

    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(DelAll)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Rec.DeleteAll();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    var
        Fill: Boolean;

    procedure SetFill(NewFill: Boolean)
    begin
        Fill := NewFill;
    end;

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

codeunit 50100 "PN Tests"
{
    Subtype = Test;

    var
        How: Text;
        CloseBy: Text;
        Obs: Text;

    local procedure Note(Name: Text; Value: Text)
    begin
        Obs += Name + '=' + Value + ';';
    end;

    [ModalPageHandler]
    procedure HWsT(var P: TestPage "PN WsTemp")
    begin
        if How = 'F' then
            P.Filter.SetFilter(Grp, 'Z');
        if How = 'D' then
            P.DelAll.Invoke();
        Note('first', Format(P.First()));
        if TryWsT(P) then
            Note('invoke', 'ok')
        else begin
            Note('invoke', GetLastErrorCode() + ' ' + GetLastErrorText());
        end;
    end;

    [TryFunction]
    local procedure TryWsT(var P: TestPage "PN WsTemp")
    begin
        if CloseBy = 'OK' then
            P.OK().Invoke()
        else
            P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HWs(var P: TestPage "PN WsDb")
    begin
        if How = 'F' then
            P.Filter.SetFilter(Grp, 'Z');
        if How = 'D' then
            P.DelAll.Invoke();
        Note('first', Format(P.First()));
        if TryWs(P) then
            Note('invoke', 'ok')
        else begin
            Note('invoke', GetLastErrorCode() + ' ' + GetLastErrorText());
        end;
    end;

    [TryFunction]
    local procedure TryWs(var P: TestPage "PN WsDb")
    begin
        if CloseBy = 'OK' then
            P.OK().Invoke()
        else
            P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HList(var P: TestPage "PN List")
    begin
        if How = 'F' then
            P.Filter.SetFilter(Grp, 'Z');
        if How = 'D' then
            P.DelAll.Invoke();
        Note('first', Format(P.First()));
        if TryList(P) then
            Note('invoke', 'ok')
        else begin
            Note('invoke', GetLastErrorCode() + ' ' + GetLastErrorText());
        end;
    end;

    [TryFunction]
    local procedure TryList(var P: TestPage "PN List")
    begin
        if CloseBy = 'OK' then
            P.OK().Invoke()
        else
            P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('HWsT')]
    procedure WsT_E_OK()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsTemp";
        Result: Action;
    begin
        Line.DeleteAll();
        Pg.SetFill(false);
        How := 'E';
        CloseBy := 'OK';
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Note('count', Format(SelLine.Count()));
        Note('filters', SelLine.GetFilters());
        Note('marked', Format(SelLine.MarkedOnly()));
        if Obs <> 'first=No;invoke=TestActionNotFound The built-in action = OK is not found on the page.;result=LookupCancel;count=0;filters=No: '''';marked=No;' then
            Error('got %1', Obs);
    end;

    [Test]
    [HandlerFunctions('HWsT')]
    procedure WsT_E_Cancel()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsTemp";
        Result: Action;
    begin
        Line.DeleteAll();
        Pg.SetFill(false);
        How := 'E';
        CloseBy := 'Cancel';
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Note('count', Format(SelLine.Count()));
        Note('filters', SelLine.GetFilters());
        Note('marked', Format(SelLine.MarkedOnly()));
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;count=0;filters=No: '''';marked=No;' then
            Error('got %1', Obs);
    end;

    [Test]
    [HandlerFunctions('HWsT')]
    procedure WsT_F_OK()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsTemp";
        Result: Action;
    begin
        Line.DeleteAll();
        Pg.SetFill(true);
        How := 'F';
        CloseBy := 'OK';
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Note('count', Format(SelLine.Count()));
        Note('filters', SelLine.GetFilters());
        Note('marked', Format(SelLine.MarkedOnly()));
        if Obs <> 'first=No;invoke=TestActionNotFound The built-in action = OK is not found on the page.;result=LookupCancel;count=0;filters=No: '''';marked=No;' then
            Error('got %1', Obs);
    end;

    [Test]
    [HandlerFunctions('HWsT')]
    procedure WsT_F_Cancel()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsTemp";
        Result: Action;
    begin
        Line.DeleteAll();
        Pg.SetFill(true);
        How := 'F';
        CloseBy := 'Cancel';
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Note('count', Format(SelLine.Count()));
        Note('filters', SelLine.GetFilters());
        Note('marked', Format(SelLine.MarkedOnly()));
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;count=0;filters=No: '''';marked=No;' then
            Error('got %1', Obs);
    end;

    [Test]
    [HandlerFunctions('HWsT')]
    procedure WsT_D_OK()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsTemp";
        Result: Action;
    begin
        Line.DeleteAll();
        Pg.SetFill(true);
        How := 'D';
        CloseBy := 'OK';
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Note('count', Format(SelLine.Count()));
        Note('filters', SelLine.GetFilters());
        Note('marked', Format(SelLine.MarkedOnly()));
        if Obs <> 'first=No;invoke=TestActionNotFound The built-in action = OK is not found on the page.;result=LookupCancel;count=0;filters=No: '''';marked=No;' then
            Error('got %1', Obs);
    end;

    [Test]
    [HandlerFunctions('HWsT')]
    procedure WsT_D_Cancel()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsTemp";
        Result: Action;
    begin
        Line.DeleteAll();
        Pg.SetFill(true);
        How := 'D';
        CloseBy := 'Cancel';
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Note('count', Format(SelLine.Count()));
        Note('filters', SelLine.GetFilters());
        Note('marked', Format(SelLine.MarkedOnly()));
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;count=0;filters=No: '''';marked=No;' then
            Error('got %1', Obs);
    end;

    [Test]
    [HandlerFunctions('HWs')]
    procedure Ws_E_OK()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsDb";
        Result: Action;
    begin
        Line.DeleteAll();
        How := 'E';
        CloseBy := 'OK';
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Note('count', Format(SelLine.Count()));
        Note('filters', SelLine.GetFilters());
        Note('marked', Format(SelLine.MarkedOnly()));
        if Obs <> 'first=No;invoke=TestActionNotFound The built-in action = OK is not found on the page.;result=LookupCancel;count=0;filters=No: '''';marked=No;' then
            Error('got %1', Obs);
    end;

    [Test]
    [HandlerFunctions('HWs')]
    procedure Ws_E_Cancel()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsDb";
        Result: Action;
    begin
        Line.DeleteAll();
        How := 'E';
        CloseBy := 'Cancel';
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Note('count', Format(SelLine.Count()));
        Note('filters', SelLine.GetFilters());
        Note('marked', Format(SelLine.MarkedOnly()));
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;count=0;filters=No: '''';marked=No;' then
            Error('got %1', Obs);
    end;

    [Test]
    [HandlerFunctions('HWs')]
    procedure Ws_F_OK()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsDb";
        Result: Action;
    begin
        Line.DeleteAll();
        Line."No" := 'A1';
        Line.Grp := 'A';
        Line.Insert();
        Commit();
        How := 'F';
        CloseBy := 'OK';
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Note('count', Format(SelLine.Count()));
        Note('filters', SelLine.GetFilters());
        Note('marked', Format(SelLine.MarkedOnly()));
        if Obs <> 'first=No;invoke=TestActionNotFound The built-in action = OK is not found on the page.;result=LookupCancel;count=0;filters=No: '''';marked=No;' then
            Error('got %1', Obs);
    end;

    [Test]
    [HandlerFunctions('HWs')]
    procedure Ws_C_OK()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsDb";
        Result: Action;
    begin
        Line.DeleteAll();
        Line."No" := 'A1';
        Line.Grp := 'A';
        Line.Insert();
        Commit();
        Line.SetRange(Grp, 'Z');
        Pg.SetTableView(Line);
        How := 'C';
        CloseBy := 'OK';
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Note('count', Format(SelLine.Count()));
        Note('filters', SelLine.GetFilters());
        Note('marked', Format(SelLine.MarkedOnly()));
        if Obs <> 'first=No;invoke=TestActionNotFound The built-in action = OK is not found on the page.;result=LookupCancel;count=0;filters=No: '''';marked=No;' then
            Error('got %1', Obs);
    end;

    [Test]
    [HandlerFunctions('HWs')]
    procedure Ws_D_OK()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsDb";
        Result: Action;
    begin
        Line.DeleteAll();
        Line."No" := 'A1';
        Line.Grp := 'A';
        Line.Insert();
        Commit();
        How := 'D';
        CloseBy := 'OK';
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Note('count', Format(SelLine.Count()));
        Note('filters', SelLine.GetFilters());
        Note('marked', Format(SelLine.MarkedOnly()));
        if Obs <> 'first=No;invoke=TestActionNotFound The built-in action = OK is not found on the page.;result=LookupCancel;count=0;filters=No: '''';marked=No;' then
            Error('got %1', Obs);
    end;

    [Test]
    [HandlerFunctions('HList')]
    procedure List_E_OK()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN List";
        Result: Action;
    begin
        Line.DeleteAll();
        How := 'E';
        CloseBy := 'OK';
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Note('count', Format(SelLine.Count()));
        Note('filters', SelLine.GetFilters());
        Note('marked', Format(SelLine.MarkedOnly()));
        if Obs <> 'first=No;invoke=TestActionNotFound The built-in action = OK is not found on the page.;result=LookupCancel;count=0;filters=No: '''';marked=No;' then
            Error('got %1', Obs);
    end;

    [Test]
    [HandlerFunctions('HList')]
    procedure List_E_OK_NoLookup()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN List";
        Result: Action;
    begin
        Line.DeleteAll();
        How := 'E';
        CloseBy := 'OK';
        Obs := '';
        Pg.LookupMode(false);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Note('count', Format(SelLine.Count()));
        Note('filters', SelLine.GetFilters());
        Note('marked', Format(SelLine.MarkedOnly()));
        if Obs <> 'first=No;invoke=ok;result=OK;count=0;filters=No: '''';marked=No;' then
            Error('got %1', Obs);
    end;

    [Test]
    [HandlerFunctions('HList')]
    procedure List_E_Cancel_NoLookup()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN List";
        Result: Action;
    begin
        Line.DeleteAll();
        How := 'E';
        CloseBy := 'Cancel';
        Obs := '';
        Pg.LookupMode(false);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Note('count', Format(SelLine.Count()));
        Note('filters', SelLine.GetFilters());
        Note('marked', Format(SelLine.MarkedOnly()));
        if Obs <> 'first=No;invoke=TestActionNotFound The built-in action = Cancel is not found on the page.;result=OK;count=0;filters=No: '''';marked=No;' then
            Error('got %1', Obs);
    end;

    [Test]
    [HandlerFunctions('HList')]
    procedure List_F_OK()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN List";
        Result: Action;
    begin
        Line.DeleteAll();
        Line."No" := 'A1';
        Line.Grp := 'A';
        Line.Insert();
        Commit();
        How := 'F';
        CloseBy := 'OK';
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Note('count', Format(SelLine.Count()));
        Note('filters', SelLine.GetFilters());
        Note('marked', Format(SelLine.MarkedOnly()));
        if Obs <> 'first=No;invoke=TestActionNotFound The built-in action = OK is not found on the page.;result=LookupCancel;count=0;filters=No: '''';marked=No;' then
            Error('got %1', Obs);
    end;

    [Test]
    [HandlerFunctions('HList')]
    procedure List_C_OK()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN List";
        Result: Action;
    begin
        Line.DeleteAll();
        Line."No" := 'A1';
        Line.Grp := 'A';
        Line.Insert();
        Commit();
        Line.SetRange(Grp, 'Z');
        Pg.SetTableView(Line);
        How := 'C';
        CloseBy := 'OK';
        Obs := '';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Note('count', Format(SelLine.Count()));
        Note('filters', SelLine.GetFilters());
        Note('marked', Format(SelLine.MarkedOnly()));
        if Obs <> 'first=No;invoke=TestActionNotFound The built-in action = OK is not found on the page.;result=LookupCancel;count=0;filters=No: '''';marked=No;' then
            Error('got %1', Obs);
    end;
}
