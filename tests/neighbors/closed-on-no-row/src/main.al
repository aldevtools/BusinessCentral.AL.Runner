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

page 50103 "PN WsDeletes"
{
    PageType = Worksheet;
    SourceTable = "PN Line";
    InsertAllowed = false;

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

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

page 50104 "PN ListEditable"
{
    PageType = List;
    SourceTable = "PN Line";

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

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

page 50105 "PN Card"
{
    PageType = Card;
    SourceTable = "PN Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            group(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

page 50106 "PN ListTemp"
{
    PageType = List;
    SourceTable = "PN Line";
    SourceTableTemporary = true;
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

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

page 50107 "PN WsExtended"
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

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

pageextension 50100 "PN WsExt" extends "PN WsExtended"
{
    layout
    {
        addlast(R)
        {
            field(Extra; Rec.Grp) { ApplicationArea = All; }
        }
    }
}

page 50108 "PN WsCurr"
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

    trigger OnAfterGetCurrRecord()
    begin
    end;

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

page 50109 "PN WsCurrExt"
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

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

page 50110 "PN WsCurrSub"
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

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

page 50111 "PN ListCurr"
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

    trigger OnAfterGetCurrRecord()
    begin
    end;

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}

pageextension 50101 "PN WsCurrX" extends "PN WsCurrExt"
{
    trigger OnAfterGetCurrRecord()
    begin
    end;
}

codeunit 50101 "PN Subs"
{
    [EventSubscriber(ObjectType::Page, Page::"PN WsCurrSub", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure OnCurr(var Rec: Record "PN Line")
    begin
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

    [ModalPageHandler]
    procedure HDeletes(var P: TestPage "PN WsDeletes")
    begin
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HDeletesOk(var P: TestPage "PN WsDeletes")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HEditable(var P: TestPage "PN ListEditable")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HCard(var P: TestPage "PN Card")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HListTemp(var P: TestPage "PN ListTemp")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HExt(var P: TestPage "PN WsExtended")
    begin
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HPlain(var P: TestPage "PN WsDb")
    begin
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure HPlainCancel(var P: TestPage "PN WsDb")
    begin
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HTyped(var P: Page "PN WsDb"; var Response: Action)
    begin
        Response := Action::LookupCancel;
    end;

    [Test]
    [HandlerFunctions('HDeletes')]
    procedure Ref_WsDeleteAllowed_Selection()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsDeletes";
        Result: Action;
    begin
        Line.DeleteAll();
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [Test]
    [HandlerFunctions('HDeletesOk')]
    procedure Ref_WsDeleteAllowed_OK()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsDeletes";
        Result: Action;
    begin
        Line.DeleteAll();
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [Test]
    [HandlerFunctions('HEditable')]
    procedure Ref_ListEditable_Selection()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN ListEditable";
        Result: Action;
    begin
        Line.DeleteAll();
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure Ref_Card_Selection()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN Card";
        Result: Action;
    begin
        Line.DeleteAll();
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [Test]
    [HandlerFunctions('HListTemp')]
    procedure Ref_ListTemporary_Selection()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN ListTemp";
        Result: Action;
    begin
        Line.DeleteAll();
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [Test]
    [HandlerFunctions('HPlain')]
    procedure Ref_WsNoLookupMode_Selection()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsDb";
        Result: Action;
    begin
        Line.DeleteAll();
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [Test]
    [HandlerFunctions('HTyped')]
    procedure Main_TypedHandler_Selection()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsDb";
        Result: Action;
    begin
        Line.DeleteAll();
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [Test]
    [HandlerFunctions('HPlainCancel')]
    procedure Ref_DestinationFiltered_Selection()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsDb";
        Result: Action;
    begin
        Line.DeleteAll();
        SelLine.SetRange(Grp, 'A');
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [Test]
    [HandlerFunctions('HPlainCancel')]
    procedure Ref_DestinationMarkedOnly_Selection()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsDb";
        Result: Action;
    begin
        Line.DeleteAll();
        SelLine.MarkedOnly(true);
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [Test]
    [HandlerFunctions('HExt')]
    procedure Ext_WsExtended_Selection()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsExtended";
        Result: Action;
    begin
        Line.DeleteAll();
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [Test]
    [HandlerFunctions('HPlain')]
    procedure Ref_StaticRunModal_OK()
    var
        Line: Record "PN Line";
    begin
        Line.DeleteAll();
        if Page.RunModal(Page::"PN WsDb", Line) <> Action::LookupCancel then
            Error('not cancel');
    end;

    [ModalPageHandler]
    procedure HWsCurrOk(var P: TestPage "PN WsCurr")
    begin
        Note('first', Format(P.First()));
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('HWsCurrOk')]
    procedure Ref_WsCurr_OK()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsCurr";
        Result: Action;
    begin
        Line.DeleteAll();
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [ModalPageHandler]
    procedure HWsCurrLeave(var P: TestPage "PN WsCurr")
    begin
    end;

    [Test]
    [HandlerFunctions('HWsCurrLeave')]
    procedure Ref_WsCurr_Selection()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsCurr";
        Result: Action;
    begin
        Line.DeleteAll();
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [ModalPageHandler]
    procedure HWsCurrExtOk(var P: TestPage "PN WsCurrExt")
    begin
        Note('first', Format(P.First()));
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('HWsCurrExtOk')]
    procedure Ref_WsCurrExt_OK()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsCurrExt";
        Result: Action;
    begin
        Line.DeleteAll();
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [ModalPageHandler]
    procedure HWsCurrExtLeave(var P: TestPage "PN WsCurrExt")
    begin
    end;

    [Test]
    [HandlerFunctions('HWsCurrExtLeave')]
    procedure Ref_WsCurrExt_Selection()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsCurrExt";
        Result: Action;
    begin
        Line.DeleteAll();
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [ModalPageHandler]
    procedure HWsCurrSubOk(var P: TestPage "PN WsCurrSub")
    begin
        Note('first', Format(P.First()));
        P.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('HWsCurrSubOk')]
    procedure Ref_WsCurrSub_OK()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsCurrSub";
        Result: Action;
    begin
        Line.DeleteAll();
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [ModalPageHandler]
    procedure HWsCurrSubLeave(var P: TestPage "PN WsCurrSub")
    begin
    end;

    [Test]
    [HandlerFunctions('HWsCurrSubLeave')]
    procedure Ref_WsCurrSub_Selection()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN WsCurrSub";
        Result: Action;
    begin
        Line.DeleteAll();
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [ModalPageHandler]
    procedure HListCurrOk(var P: TestPage "PN ListCurr")
    begin
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('HListCurrOk')]
    procedure Ref_ListCurr_OK()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN ListCurr";
        Result: Action;
    begin
        Line.DeleteAll();
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;

    [ModalPageHandler]
    procedure HListCurrLeave(var P: TestPage "PN ListCurr")
    begin
    end;

    [Test]
    [HandlerFunctions('HListCurrLeave')]
    procedure Ref_ListCurr_Selection()
    var
        Line: Record "PN Line";
        SelLine: Record "PN Line";
        Pg: Page "PN ListCurr";
        Result: Action;
    begin
        Line.DeleteAll();
        Result := Pg.RunModal();
        Pg.Sel(SelLine);
        if SelLine.Count() <> 0 then
            Error('count %1', SelLine.Count());
    end;
}
