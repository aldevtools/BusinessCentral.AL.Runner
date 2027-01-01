// A frozen page after CurrPage.Update: cells of corpus PR 3253 ("LT FZS Tests"), and the shapes beside them.
table 50131 "NU Row"
{
    fields { field(1; "No."; Integer) { } field(2; Status; Text[30]) { } field(3; Grp; Integer) { } }
    keys { key(PK; "No.") { } key(ByGrp; Grp) { } }
    trigger OnInsert() var L: Codeunit "NU Log"; begin L.Add('ti' + Format("No.")); end;
    trigger OnModify() var L: Codeunit "NU Log"; begin L.Add('tm' + Format("No.")); end;
}
codeunit 50131 "NU Log"
{
    SingleInstance = true;
    var Keep: Record "NU Row" temporary; T: Text; Md: Text; ActN: Text; Db: Boolean;
    procedure Start(NewMode: Text; NewAct: Text; InDatabase: Boolean)
    var R: Record "NU Row";
    begin
        Md := NewMode; ActN := NewAct; Db := InDatabase;
        Keep.Reset(); Keep.DeleteAll();
        R.DeleteAll();
        if Db then Fill(R);
        T := '';
        Commit(); ClearLastError();
    end;
    procedure Fill(var Rec: Record "NU Row")
    var I: Integer;
    begin
        for I := 1 to 4 do begin
            Rec.Init(); Rec."No." := I; Rec.Status := 'n' + Format(I); Rec.Grp := 100 - I; Rec.Insert();
        end;
        Rec.FindFirst();
        if not Db then Keep.Copy(Rec, true);
    end;
    procedure Add(Line: Text) begin T += Line + ' '; end;
    procedure B(Answer: Boolean) begin if Answer then Add('Y') else Add('N'); end;
    procedure Cut() begin T := ''; end;
    procedure After()
    begin
        if GetLastErrorText() <> '~' then Add('ERR[' + GetLastErrorText() + ']');
        ClearLastError();
    end;
    procedure First_(var Rec: Record "NU Row") begin Add('t'); Rec.Status := 'c'; Rec.Modify(true); end;
    procedure Second(var Rec: Record "NU Row")
    begin
        Add('u');
        if Md = 'cD' then Rec.Delete(true) else Rec.Status := 'd';
    end;
    procedure Turn(var Rec: Record "NU Row") begin Rec.SetCurrentKey(Grp); end;
    procedure Saves(): Boolean begin exit(ActN = 'S'); end;
    procedure Updates(): Boolean begin exit(ActN = 'U'); end;
    procedure Result(): Text
    var R: Record "NU Row"; S: Text;
    begin
        if Db then begin
            if R.FindSet() then repeat S += ' ' + Format(R."No.") + R.Status; until R.Next() = 0;
        end else begin
            Keep.Reset();
            if Keep.FindSet() then repeat S += ' ' + Format(Keep."No.") + Keep.Status; until Keep.Next() = 0;
        end;
        exit(T + '|' + S);
    end;
}
page 50131 "NU A"
{
    PageType = Card; SourceTable = "NU Row"; SourceTableTemporary = true; ModifyAllowed = false;
    layout { area(Content) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Saves() then CurrPage.SaveRecord(); if L.Updates() then CurrPage.Update(); L.Add('v' + Format(Rec."No.") + Rec.Status); end; }
    } }
    var L: Codeunit "NU Log";
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnNewRecord(BelowxRec: Boolean) begin L.Add('nr'); end;
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc' + Format(Rec."No.")); exit(true); end;
    trigger OnClosePage() begin L.Add('cl' + Format(Rec."No.")); end;
}
page 50132 "NU I"
{
    PageType = Card; SourceTable = "NU Row"; SourceTableTemporary = true; ModifyAllowed = false;
    layout { area(Content) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Saves() then CurrPage.SaveRecord(); if L.Updates() then CurrPage.Update(); L.Add('v' + Format(Rec."No.") + Rec.Status); end; }
    } }
    var L: Codeunit "NU Log";
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin L.Add('ir' + Format(Rec."No.")); exit(true); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc' + Format(Rec."No.")); exit(true); end;
    trigger OnClosePage() begin L.Add('cl' + Format(Rec."No.")); end;
}
page 50133 "NU G"
{
    PageType = List; SourceTable = "NU Row"; SourceTableTemporary = true; ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Saves() then CurrPage.SaveRecord(); if L.Updates() then CurrPage.Update(); L.Add('v' + Format(Rec."No.") + Rec.Status); end; }
        field(DN; 'dn') { trigger OnDrillDown() begin L.Add('dn'); end; trigger OnAssistEdit() begin L.Add('ae'); end; }
    } } }
    actions { area(Processing) { action(Go) { trigger OnAction() begin L.Add('go' + Format(Rec."No.") + Rec.Status); end; } } }
    var L: Codeunit "NU Log";
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc' + Format(Rec."No.")); exit(true); end;
    trigger OnClosePage() begin L.Add('cl' + Format(Rec."No.")); end;
}
page 50134 "NU L"
{
    PageType = List; SourceTable = "NU Row"; SourceTableTemporary = true; ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Saves() then CurrPage.SaveRecord(); if L.Updates() then CurrPage.Update(); L.Add('v' + Format(Rec."No.") + Rec.Status); end; }
    } } }
    var L: Codeunit "NU Log";
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc' + Format(Rec."No.")); exit(true); end;
    trigger OnClosePage() begin L.Add('cl' + Format(Rec."No.")); end;
}
page 50135 "NU D"
{
    PageType = List; SourceTable = "NU Row"; SourceTableView = sorting(Grp); ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Updates() then CurrPage.Update(); end; }
    } } }
    var L: Codeunit "NU Log";
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc'); exit(true); end;
}
page 50136 "NU E"
{
    PageType = List; SourceTable = "NU Row"; SourceTableView = sorting(Grp) order(descending); ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Updates() then CurrPage.Update(); end; }
    } } }
    var L: Codeunit "NU Log";
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc'); exit(true); end;
}
page 50137 "NU F"
{
    PageType = List; SourceTable = "NU Row"; SourceTableTemporary = true; SourceTableView = sorting("No.") order(descending); ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Updates() then CurrPage.Update(); end; }
    } } }
    var L: Codeunit "NU Log";
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc'); exit(true); end;
}
// Only the extension has OnAfterGetRecord.
page 50138 "NU H"
{
    PageType = List; SourceTable = "NU Row"; SourceTableTemporary = true; ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Updates() then CurrPage.Update(); end; }
    } } }
    actions { area(Processing) { action(Go) { trigger OnAction() begin L.Add('go' + Format(Rec."No.")); end; } } }
    var L: Codeunit "NU Log";
    trigger OnOpenPage() begin L.Fill(Rec); end;
}
pageextension 50131 "NU H Ext" extends "NU H"
{
    var X: Codeunit "NU Log";
    trigger OnAfterGetRecord() begin X.Add('xr' + Format(Rec."No.")); end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin X.Add('xi'); exit(false); end;
}
// "NU G" over the database table.
page 50139 "NU J"
{
    PageType = List; SourceTable = "NU Row"; ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Updates() then CurrPage.Update(); L.Add('v' + Format(Rec."No.") + Rec.Status); end; }
    } } }
    var L: Codeunit "NU Log";
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc' + Format(Rec."No.")); exit(true); end;
    trigger OnClosePage() begin L.Add('cl' + Format(Rec."No.")); end;
}
codeunit 50132 "NU Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var L: Codeunit "NU Log";

    // Pages that do not freeze keep main's answer. Before the tests main refuses, so that both sides run them from the same state.
    [Test] procedure D_U_N() begin D('N,C'); end;
    [Test] procedure E_U_N() begin E('N,C'); end;
    [Test] procedure F_U_N() begin F('N,C'); end;
    [Test] procedure I_cD_S_N() begin I('N,C'); end;
    [Test] procedure L_cA_U_OK() begin LP('OK'); end;
    [Test] procedure L_cA_U_NEW() begin LP('NEW,N,C'); end;
    [Test] procedure D_Z_U_N() begin DZ('Z,D,N,C'); end;
    [Test] procedure D_U_Z_N() begin DZ('D,Z,N,C'); end;
    [Test] procedure G_cA_U_N() begin G('N,N,C'); end;
    [Test] procedure G_cA_U_GO() begin G('GO,N,C'); end;
    [Test] procedure G_cA_U_SX() begin G('SX,P,N,C'); end;
    [Test] procedure G_U_OK() begin G('OK'); end;
    [Test] procedure G_U_AE() begin G('AE,N,C'); end;
    [Test] procedure A_cA_U_KE() begin A('KE,N,C'); end;
    [Test] procedure A_cA_U_SF() begin A('SF,P,N,N,N,C'); end;
    [Test] procedure H_DU_GO() begin H('GO,C'); end;

    // A database list: Ascending turns it before the Update (D_Z_U_N) or after it (D_U_Z_N).
    local procedure DZ(Steps: Text)
    var P: TestPage "NU J"; O: Text;
    begin
        L.Start('cA', 'U', true);
        P.OpenView(); P.Next(); P.DD.Drilldown(); Commit();
        asserterror begin L.B(P.Next()); Step(); end;
        L.After(); L.Cut();
        foreach O in Steps.Split(',') do begin
            L.Add('/');
            asserterror begin
                case O of
                    'Z': P.Filter.Ascending(false);
                    'D': P.DD2.Drilldown();
                    'N': L.B(P.Next());
                    'C': P.Close();
                end;
                if O in ['N', 'Z'] then L.Add(P.No.Value() + P.Status.Value());
                Step();
            end;
            L.After();
        end;
        Done();
    end;

    local procedure Done()
    begin
        Error('OBS<%1>', L.Result());
    end;

    local procedure Step()
    begin
        Commit();
        Error('~');
    end;

    local procedure G(Steps: Text)
    var P: TestPage "NU G"; O: Text;
    begin
        L.Start('cA', 'U', false);
        P.OpenView(); P.Next(); P.DD.Drilldown(); Commit();
        asserterror begin L.B(P.Next()); Step(); end;
        L.After(); L.Cut();
        asserterror begin P.DD2.Drilldown(); Step(); end;
        L.After();
        foreach O in Steps.Split(',') do begin
            L.Add('/');
            asserterror begin
                case O of
                    'N': L.B(P.Next());
                    'P': L.B(P.Previous());
                    'SX': P.Filter.SetFilter("No.", '3..4');
                    'GO': P.Go.Invoke();
                    'AE': P.DN.AssistEdit();
                    'OK': P.OK().Invoke();
                    'C': P.Close();
                end;
                if not (O in ['C', 'OK']) then L.Add(P.No.Value() + P.Status.Value());
                Step();
            end;
            L.After();
        end;
        Done();
    end;

    local procedure A(Steps: Text)
    var P: TestPage "NU A"; O: Text;
    begin
        L.Start('cA', 'U', false);
        P.OpenView(); P.Next(); P.DD.Drilldown(); Commit();
        asserterror begin L.B(P.Next()); Step(); end;
        L.After(); L.Cut();
        asserterror begin P.DD2.Drilldown(); Step(); end;
        L.After();
        foreach O in Steps.Split(',') do begin
            L.Add('/');
            asserterror begin
                case O of
                    'N': L.B(P.Next());
                    'P': L.B(P.Previous());
                    'KE': L.B(P.GoToKey(1));
                    'SF': P.Filter.SetFilter("No.", '2..3');
                    'C': P.Close();
                end;
                if O <> 'C' then L.Add(P.No.Value() + P.Status.Value());
                Step();
            end;
            L.After();
        end;
        Done();
    end;

    local procedure I(Steps: Text)
    var P: TestPage "NU I"; O: Text;
    begin
        L.Start('cD', 'S', false);
        P.OpenView(); P.Next(); P.DD.Drilldown(); Commit();
        asserterror begin L.B(P.Next()); Step(); end;
        L.After(); L.Cut();
        asserterror begin P.DD2.Drilldown(); Step(); end;
        L.After();
        foreach O in Steps.Split(',') do begin
            L.Add('/');
            asserterror begin
                if O = 'C' then P.Close() else begin L.B(P.Next()); L.Add(P.No.Value() + P.Status.Value()); end;
                Step();
            end;
            L.After();
        end;
        Done();
    end;

    local procedure LP(Steps: Text)
    var P: TestPage "NU L"; O: Text;
    begin
        L.Start('cA', 'U', false);
        P.OpenView(); P.Next(); P.DD.Drilldown(); Commit();
        asserterror begin L.B(P.Next()); Step(); end;
        L.After(); L.Cut();
        asserterror begin P.DD2.Drilldown(); Step(); end;
        L.After();
        foreach O in Steps.Split(',') do begin
            L.Add('/');
            asserterror begin
                case O of
                    'N': L.B(P.Next());
                    'NEW': P.New();
                    'OK': P.OK().Invoke();
                    'C': P.Close();
                end;
                if not (O in ['C', 'OK']) then L.Add(P.No.Value() + P.Status.Value());
                Step();
            end;
            L.After();
        end;
        Done();
    end;

    local procedure D(Steps: Text)
    var P: TestPage "NU D"; O: Text;
    begin
        L.Start('cA', 'U', true);
        P.OpenView(); P.Next(); P.DD.Drilldown(); Commit();
        asserterror begin L.B(P.Next()); Step(); end;
        L.After(); L.Cut();
        asserterror begin P.DD2.Drilldown(); Step(); end;
        L.After();
        foreach O in Steps.Split(',') do begin
            L.Add('/');
            asserterror begin
                if O = 'C' then P.Close() else begin L.B(P.Next()); L.Add(P.No.Value() + P.Status.Value()); end;
                Step();
            end;
            L.After();
        end;
        Done();
    end;

    local procedure E(Steps: Text)
    var P: TestPage "NU E"; O: Text;
    begin
        L.Start('cA', 'U', true);
        P.OpenView(); P.Next(); P.DD.Drilldown(); Commit();
        asserterror begin L.B(P.Next()); Step(); end;
        L.After(); L.Cut();
        asserterror begin P.DD2.Drilldown(); Step(); end;
        L.After();
        foreach O in Steps.Split(',') do begin
            L.Add('/');
            asserterror begin
                if O = 'C' then P.Close() else begin L.B(P.Next()); L.Add(P.No.Value() + P.Status.Value()); end;
                Step();
            end;
            L.After();
        end;
        Done();
    end;

    local procedure F(Steps: Text)
    var P: TestPage "NU F"; O: Text;
    begin
        L.Start('cA', 'U', false);
        P.OpenView(); P.Next(); P.DD.Drilldown(); Commit();
        asserterror begin L.B(P.Next()); Step(); end;
        L.After(); L.Cut();
        asserterror begin P.DD2.Drilldown(); Step(); end;
        L.After();
        foreach O in Steps.Split(',') do begin
            L.Add('/');
            asserterror begin
                if O = 'C' then P.Close() else begin L.B(P.Next()); L.Add(P.No.Value() + P.Status.Value()); end;
                Step();
            end;
            L.After();
        end;
        Done();
    end;

    local procedure H(Steps: Text)
    var P: TestPage "NU H"; O: Text;
    begin
        L.Start('cD', 'U', false);
        P.OpenView(); P.Next(); P.DD.Drilldown(); Commit();
        asserterror begin L.B(P.Next()); Step(); end;
        L.After(); L.Cut();
        asserterror begin P.DD2.Drilldown(); Step(); end;
        L.After();
        foreach O in Steps.Split(',') do begin
            L.Add('/');
            asserterror begin
                if O = 'C' then P.Close() else begin P.Go.Invoke(); L.Add(P.No.Value() + P.Status.Value()); end;
                Step();
            end;
            L.After();
        end;
        Done();
    end;
}
