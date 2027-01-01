// Which page freezes: code that can set an order on Rec, an extension beside CurrPage.SaveRecord, and a key set by the test.
// "NU G" of update.al with a procedure that sets an order on Rec.
page 50140 "NU K"
{
    PageType = List; SourceTable = "NU Row"; SourceTableTemporary = true; ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Updates() then CurrPage.Update(); L.Add('v' + Format(Rec."No.") + Rec.Status); end; }
    } } }
    var L: Codeunit "NU Log";
    procedure Sort() begin L.Turn(Rec); end;
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc' + Format(Rec."No.")); exit(true); end;
    trigger OnClosePage() begin L.Add('cl' + Format(Rec."No.")); end;
}
// "NU G" with a procedure that sets an order on another record.
page 50141 "NU M"
{
    PageType = List; SourceTable = "NU Row"; SourceTableTemporary = true; ModifyAllowed = false;
    layout { area(Content) { repeater(Rows) {
        field(No; Rec."No.") { }
        field(Status; Rec.Status) { }
        field(DD; 'dd') { trigger OnDrillDown() begin L.First_(Rec); end; }
        field(DD2; 'dd2') { trigger OnDrillDown() begin L.Second(Rec); if L.Updates() then CurrPage.Update(); L.Add('v' + Format(Rec."No.") + Rec.Status); end; }
    } } }
    var L: Codeunit "NU Log";
    procedure Sort() var R: Record "NU Row"; begin L.Turn(R); end;
    trigger OnOpenPage() begin L.Fill(Rec); end;
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc' + Format(Rec."No.")); exit(true); end;
    trigger OnClosePage() begin L.Add('cl' + Format(Rec."No.")); end;
}
// "NU G" with an extension.
page 50142 "NU X"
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
    trigger OnAfterGetRecord() begin L.Add('gr' + Format(Rec."No.")); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin L.Add('qc' + Format(Rec."No.")); exit(true); end;
    trigger OnClosePage() begin L.Add('cl' + Format(Rec."No.")); end;
}
pageextension 50142 "NU X Ext" extends "NU X"
{
    actions { addlast(Processing) { action(Act) { trigger OnAction() begin end; } } }
}
codeunit 50133 "NU Order Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var L: Codeunit "NU Log";

    [Test] procedure K_cA_U_N()
    var P: TestPage "NU K"; I: Integer;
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

    [Test] procedure M_cA_U_N()
    var P: TestPage "NU M"; I: Integer;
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

    [Test] procedure X_cA_U_N()
    var P: TestPage "NU X"; I: Integer;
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

    // Last: main and the head refuse these two.
    [Test] procedure Z_G_cA_S_KG() begin KeyAfterSecondDrillDown('S'); end;
    [Test] procedure Z_G_cA_KG() begin KeyAfterSecondDrillDown(''); end;

    local procedure KeyAfterSecondDrillDown(ActCode: Text)
    var P: TestPage "NU G";
    begin
        L.Start('cA', ActCode, false);
        P.OpenView(); P.Next(); P.DD.Drilldown(); Commit();
        asserterror begin L.B(P.Next()); Step(); end;
        L.After(); L.Cut();
        asserterror begin P.DD2.Drilldown(); Step(); end;
        L.After();
        asserterror begin P.Filter.SetCurrentKey(Grp); L.Add(P.No.Value() + P.Status.Value()); Step(); end;
        L.After();
        Done();
    end;

    local procedure Step()
    begin
        Commit();
        Error('~');
    end;

    local procedure Done()
    begin
        Error('OBS<%1>', L.Result());
    end;
}
