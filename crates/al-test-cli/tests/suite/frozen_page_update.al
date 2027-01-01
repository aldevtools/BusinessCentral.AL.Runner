// Cells of frozen_page_update.rs: pages A, I, G, L of corpus PR 3253, and D, E, F, H, K, M, X beside them (no cell).
table 50120 "FU Row"
{
    fields { field(1; "No."; Integer) { } field(2; Status; Text[30]) { } field(3; Grp; Integer) { } }
    keys { key(PK; "No.") { } key(ByGrp; Grp) { } }
    trigger OnInsert() var L: Codeunit "FU Log"; begin L.Add('ti' + Format("No.")); end;
    trigger OnModify() var L: Codeunit "FU Log"; begin L.Add('tm' + Format("No.")); end;
}
codeunit 50120 "FU Log"
{
    SingleInstance = true;
    var Keep: Record "FU Row" temporary; T: Text; Md: Text; ActN: Text; Db: Boolean;
    procedure Start(NewMode: Text; NewAct: Text; InDatabase: Boolean)
    var R: Record "FU Row";
    begin
        Md := NewMode; ActN := NewAct; Db := InDatabase;
        Keep.Reset(); Keep.DeleteAll();
        R.DeleteAll();
        if Db then Fill(R);
        T := '';
        Commit(); ClearLastError();
    end;
    procedure Fill(var Rec: Record "FU Row")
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
    procedure First_(var Rec: Record "FU Row") begin Add('t'); Rec.Status := 'c'; Rec.Modify(true); end;
    procedure Second(var Rec: Record "FU Row")
    begin
        Add('u');
        if Md = 'cD' then Rec.Delete(true) else Rec.Status := 'd';
    end;
    procedure Turn(var Rec: Record "FU Row") begin Rec.SetCurrentKey(Grp); end;
    procedure Saves(): Boolean begin exit(ActN = 'S'); end;
    procedure Updates(): Boolean begin exit(ActN = 'U'); end;
    procedure Result(): Text
    var R: Record "FU Row"; S: Text;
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
page 50120 "FU A"
{
    PageType = Card; SourceTable = "FU Row"; SourceTableTemporary = true; ModifyAllowed = false;
    layout { area(Content) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Saves() then CurrPage.SaveRecord(); if L.Updates() then CurrPage.Update(); L.Add('v' + Format(Rec."No.") + Rec.Status); end; }
    } }
    var L: Codeunit "FU Log";
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnNewRecord(BelowxRec: Boolean) begin L.Add('nr'); end;
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc' + Format(Rec."No.")); exit(true); end;
    trigger OnClosePage() begin L.Add('cl' + Format(Rec."No.")); end;
}
page 50121 "FU I"
{
    PageType = Card; SourceTable = "FU Row"; SourceTableTemporary = true; ModifyAllowed = false;
    layout { area(Content) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Saves() then CurrPage.SaveRecord(); if L.Updates() then CurrPage.Update(); L.Add('v' + Format(Rec."No.") + Rec.Status); end; }
    } }
    var L: Codeunit "FU Log";
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin L.Add('ir' + Format(Rec."No.")); exit(true); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc' + Format(Rec."No.")); exit(true); end;
    trigger OnClosePage() begin L.Add('cl' + Format(Rec."No.")); end;
}
page 50122 "FU G"
{
    PageType = List; SourceTable = "FU Row"; SourceTableTemporary = true; ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Saves() then CurrPage.SaveRecord(); if L.Updates() then CurrPage.Update(); L.Add('v' + Format(Rec."No.") + Rec.Status); end; }
        field(DN; 'dn') { trigger OnDrillDown() begin L.Add('dn'); end; trigger OnAssistEdit() begin L.Add('ae'); end; }
    } } }
    actions { area(Processing) { action(Go) { trigger OnAction() begin L.Add('go' + Format(Rec."No.") + Rec.Status); end; } } }
    var L: Codeunit "FU Log";
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc' + Format(Rec."No.")); exit(true); end;
    trigger OnClosePage() begin L.Add('cl' + Format(Rec."No.")); end;
}
page 50123 "FU L"
{
    PageType = List; SourceTable = "FU Row"; SourceTableTemporary = true; ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Saves() then CurrPage.SaveRecord(); if L.Updates() then CurrPage.Update(); L.Add('v' + Format(Rec."No.") + Rec.Status); end; }
    } } }
    var L: Codeunit "FU Log";
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc' + Format(Rec."No.")); exit(true); end;
    trigger OnClosePage() begin L.Add('cl' + Format(Rec."No.")); end;
}
page 50124 "FU D"
{
    PageType = List; SourceTable = "FU Row"; SourceTableView = sorting(Grp); ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Updates() then CurrPage.Update(); end; }
    } } }
    var L: Codeunit "FU Log";
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc'); exit(true); end;
}
page 50125 "FU E"
{
    PageType = List; SourceTable = "FU Row"; SourceTableView = sorting(Grp) order(descending); ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Updates() then CurrPage.Update(); end; }
    } } }
    var L: Codeunit "FU Log";
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc'); exit(true); end;
}
page 50126 "FU F"
{
    PageType = List; SourceTable = "FU Row"; SourceTableTemporary = true; SourceTableView = sorting("No.") order(descending); ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Updates() then CurrPage.Update(); end; }
    } } }
    var L: Codeunit "FU Log";
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc'); exit(true); end;
}
// Only the extension has OnAfterGetRecord.
page 50127 "FU H"
{
    PageType = List; SourceTable = "FU Row"; SourceTableTemporary = true; ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Updates() then CurrPage.Update(); end; }
    } } }
    actions { area(Processing) { action(Go) { trigger OnAction() begin L.Add('go' + Format(Rec."No.")); end; } } }
    var L: Codeunit "FU Log";
    trigger OnOpenPage() begin L.Fill(Rec); end;
}
pageextension 50127 "FU H Ext" extends "FU H"
{
    var X: Codeunit "FU Log";
    trigger OnAfterGetRecord() begin X.Add('xr' + Format(Rec."No.")); end;
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin X.Add('xi'); exit(false); end;
}
// "FU G" over the database table.
page 50128 "FU J"
{
    PageType = List; SourceTable = "FU Row"; ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Updates() then CurrPage.Update(); L.Add('v' + Format(Rec."No.") + Rec.Status); end; }
    } } }
    var L: Codeunit "FU Log";
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc' + Format(Rec."No.")); exit(true); end;
    trigger OnClosePage() begin L.Add('cl' + Format(Rec."No.")); end;
}
// "FU G" with a procedure that sets an order on Rec.
page 50129 "FU K"
{
    PageType = List; SourceTable = "FU Row"; SourceTableTemporary = true; ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Updates() then CurrPage.Update(); L.Add('v' + Format(Rec."No.") + Rec.Status); end; }
    } } }
    var L: Codeunit "FU Log";
    procedure Sort() begin L.Turn(Rec); end;
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc' + Format(Rec."No.")); exit(true); end;
    trigger OnClosePage() begin L.Add('cl' + Format(Rec."No.")); end;
}
// "FU G" with a procedure that sets an order on another record.
page 50130 "FU M"
{
    PageType = List; SourceTable = "FU Row"; SourceTableTemporary = true; ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Updates() then CurrPage.Update(); L.Add('v' + Format(Rec."No.") + Rec.Status); end; }
    } } }
    var L: Codeunit "FU Log";
    procedure Sort() var R: Record "FU Row"; begin L.Turn(R); end;
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc' + Format(Rec."No.")); exit(true); end;
    trigger OnClosePage() begin L.Add('cl' + Format(Rec."No.")); end;
}
// "FU G", which can call CurrPage.SaveRecord, with an extension.
page 50131 "FU X"
{
    PageType = List; SourceTable = "FU Row"; SourceTableTemporary = true; ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Saves() then CurrPage.SaveRecord(); if L.Updates() then CurrPage.Update(); L.Add('v' + Format(Rec."No.") + Rec.Status); end; }
    } } }
    var L: Codeunit "FU Log";
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc' + Format(Rec."No.")); exit(true); end;
    trigger OnClosePage() begin L.Add('cl' + Format(Rec."No.")); end;
}
pageextension 50131 "FU X Ext" extends "FU X"
{
    actions { addlast(Processing) { action(Act) { trigger OnAction() begin end; } } }
}
codeunit 50121 "FU Tests"
{
    Subtype = Test;
    var L: Codeunit "FU Log";

    [Test] procedure K_cA_U_N() begin K(); end;
    [Test] procedure M_cA_U_N() begin M(); end;
    [Test] procedure X_cA_U_N() begin X(); end;

    local procedure K()
    var P: TestPage "FU K"; I: Integer;
    begin
        L.Start('cA', 'U', false);
        P.OpenView(); P.Next(); P.DD.Drilldown(); Commit();
        asserterror begin L.B(P.Next()); Step(); end;
        L.After(); L.Cut();
        asserterror begin P.DD2.Drilldown(); Step(); end;
        L.After();
        for I := 1 to 2 do begin
            L.Add('/');
            asserterror begin L.B(P.Next()); L.Add(P.No.Value() + P.Status.Value()); Step(); end;
            L.After();
        end;
        Done();
    end;

    local procedure M()
    var P: TestPage "FU M"; I: Integer;
    begin
        L.Start('cA', 'U', false);
        P.OpenView(); P.Next(); P.DD.Drilldown(); Commit();
        asserterror begin L.B(P.Next()); Step(); end;
        L.After(); L.Cut();
        asserterror begin P.DD2.Drilldown(); Step(); end;
        L.After();
        for I := 1 to 2 do begin
            L.Add('/');
            asserterror begin L.B(P.Next()); L.Add(P.No.Value() + P.Status.Value()); Step(); end;
            L.After();
        end;
        Done();
    end;

    local procedure X()
    var P: TestPage "FU X"; I: Integer;
    begin
        L.Start('cA', 'U', false);
        P.OpenView(); P.Next(); P.DD.Drilldown(); Commit();
        asserterror begin L.B(P.Next()); Step(); end;
        L.After(); L.Cut();
        asserterror begin P.DD2.Drilldown(); Step(); end;
        L.After();
        for I := 1 to 2 do begin
            L.Add('/');
            asserterror begin L.B(P.Next()); L.Add(P.No.Value() + P.Status.Value()); Step(); end;
            L.After();
        end;
        Done();
    end;

    [Test] procedure G_cA_U_N() begin G('cA', 'U', 'N,N,C'); end;
    [Test] procedure G_cA_U_GO() begin G('cA', 'U', 'GO,N,C'); end;
    [Test] procedure G_cA_U_SX() begin G('cA', 'U', 'SX,P,N,C'); end;
    [Test] procedure A_cA_U_KE() begin A('cA', 'U', 'KE,N,C'); end;
    [Test] procedure A_cA_U_SF() begin A('cA', 'U', 'SF,P,N,N,N,C'); end;
    [Test] procedure I_cD_S_N() begin I('cD', 'S', 'N,C'); end;
    [Test] procedure L_cA_U_OK() begin LP('cA', 'U', 'OK'); end;
    [Test] procedure L_cA_U_NEW() begin LP('cA', 'U', 'NEW,N,C'); end;
    [Test] procedure G_U_OK() begin G('cA', 'U', 'OK'); end;
    [Test] procedure G_U_AE() begin G('cA', 'U', 'AE,N,C'); end;
    [Test] procedure D_U_N() begin D('N,C'); end;
    [Test] procedure E_U_N() begin E('N,C'); end;
    [Test] procedure F_U_N() begin F('N,C'); end;
    [Test] procedure H_DU_GO() begin H('GO,C'); end;
    [Test] procedure D_Z_U_N() begin DZ(); end;
    [Test] procedure G_cA_S_KG() begin G('cA', 'S', 'KG,N,C'); end;
    [Test] procedure G_cA_KG() begin G('cA', '', 'KG,N,C'); end;

    // Ascending turns the database list before the drill-down asks for the Update.
    local procedure DZ()
    var P: TestPage "FU J"; O: Text;
    begin
        L.Start('cA', 'U', true);
        P.OpenView(); P.Next(); P.DD.Drilldown(); Commit();
        asserterror begin L.B(P.Next()); Step(); end;
        L.After(); L.Cut();
        foreach O in 'Z,D,N,C'.Split(',') do begin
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

    local procedure G(Md: Text; ActCode: Text; Steps: Text)
    var P: TestPage "FU G"; O: Text;
    begin
        L.Start(Md, ActCode, false);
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
                    'KG': P.Filter.SetCurrentKey(Grp);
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

    local procedure A(Md: Text; ActCode: Text; Steps: Text)
    var P: TestPage "FU A"; O: Text;
    begin
        L.Start(Md, ActCode, false);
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

    local procedure I(Md: Text; ActCode: Text; Steps: Text)
    var P: TestPage "FU I"; O: Text;
    begin
        L.Start(Md, ActCode, false);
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
                    'C': P.Close();
                end;
                if O <> 'C' then L.Add(P.No.Value() + P.Status.Value());
                Step();
            end;
            L.After();
        end;
        Done();
    end;

    local procedure LP(Md: Text; ActCode: Text; Steps: Text)
    var P: TestPage "FU L"; O: Text;
    begin
        L.Start(Md, ActCode, false);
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
    var P: TestPage "FU D"; O: Text;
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
    var P: TestPage "FU E"; O: Text;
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
    var P: TestPage "FU F"; O: Text;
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
    var P: TestPage "FU H"; O: Text;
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
