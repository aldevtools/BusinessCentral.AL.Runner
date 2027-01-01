// The rows "GT Db" and "GT Temp" leave open: the read triggers, CurrPage.Update, lookup mode, a veto and an error.
// Pages: C logs every trigger, K has subscribers, X has own triggers, an extension's and subscribers; T: temporary source.
codeunit 93320 "GV Delete All"
{
    trigger OnRun()
    var
        Row: Record "GT Row";
    begin
        Row.DeleteAll();
    end;
}

codeunit 93323 "GV Delete Other"
{
    TableNo = "GT Row";

    trigger OnRun()
    var
        Row: Record "GT Row";
    begin
        Row.Get(Rec.Id);
        Row.Delete();
    end;
}

page 93320 "GV C"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GT Row";
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Rec.Delete(); end; }
            action(DelU) { trigger OnAction() begin Rec.Delete(); CurrPage.Update(false); end; }
            action(DelR) { RunObject = codeunit "GT Delete"; }
            action(AllR) { RunObject = codeunit "GV Delete All"; }
            action(OthR) { RunObject = codeunit "GV Delete Other"; }
        }
    }
    trigger OnAfterGetRecord() begin T.Add('agr ' + Format(Rec.Id)); end;
    trigger OnAfterGetCurrRecord() begin T.Add('agcr ' + Format(Rec.Id)); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;

    var
        T: Codeunit "GT Trace";
}

page 93321 "GV CT"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GT Row";
    SourceTableTemporary = true;
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Rec.Delete(); end; }
            action(DelU) { trigger OnAction() begin Rec.Delete(); CurrPage.Update(false); end; }
            action(DelR) { RunObject = codeunit "GT Delete"; }
        }
    }
    trigger OnOpenPage() begin T.Fill(Rec); end;
    trigger OnAfterGetRecord() begin T.Add('agr ' + Format(Rec.Id)); end;
    trigger OnAfterGetCurrRecord() begin T.Add('agcr ' + Format(Rec.Id)); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;

    var
        T: Codeunit "GT Trace";
}

page 93322 "GV K"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GT Row";
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Rec.Delete(); end; }
            action(DelR) { RunObject = codeunit "GT Delete"; }
        }
    }
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;

    var
        T: Codeunit "GT Trace";
}

page 93323 "GV KT"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GT Row";
    SourceTableTemporary = true;
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Rec.Delete(); end; }
            action(DelR) { RunObject = codeunit "GT Delete"; }
        }
    }
    trigger OnOpenPage() begin T.Fill(Rec); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;

    var
        T: Codeunit "GT Trace";
}

page 93324 "GV X"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "GT Row";
    SourceTableView = where(Num = const(7));
    layout { area(Content) { field(IdCtl; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(DelA) { trigger OnAction() begin Rec.Delete(); end; }
            action(DelR) { RunObject = codeunit "GT Delete"; }
        }
    }
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin T.Add('query ' + Format(CloseAction) + ' ' + T.State(Rec)); exit(true); end;
    trigger OnClosePage() begin T.Add('close ' + T.State(Rec)); end;

    var
        T: Codeunit "GT Trace";
}

pageextension 93320 "GV X Ext" extends "GV X"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin TX.Add('X.query ' + Format(CloseAction) + ' ' + TX.State(Rec)); exit(not TX.Is('W')); end;
    trigger OnClosePage() begin TX.Add('X.close ' + TX.State(Rec)); end;

    var
        TX: Codeunit "GT Trace";
}

codeunit 93321 "GV Subs"
{
    var
        T: Codeunit "GT Trace";

    [EventSubscriber(ObjectType::Page, Page::"GV K", 'OnQueryClosePageEvent', '', false, false)]
    local procedure QueryK(var Rec: Record "GT Row"; var AllowClose: Boolean) begin T.Query(Rec, AllowClose); end;

    [EventSubscriber(ObjectType::Page, Page::"GV K", 'OnClosePageEvent', '', false, false)]
    local procedure CloseK(var Rec: Record "GT Row") begin T.Add('E.close ' + T.State(Rec)); end;

    [EventSubscriber(ObjectType::Page, Page::"GV KT", 'OnQueryClosePageEvent', '', false, false)]
    local procedure QueryKT(var Rec: Record "GT Row"; var AllowClose: Boolean) begin T.Query(Rec, AllowClose); end;

    [EventSubscriber(ObjectType::Page, Page::"GV KT", 'OnClosePageEvent', '', false, false)]
    local procedure CloseKT(var Rec: Record "GT Row") begin T.Add('E.close ' + T.State(Rec)); end;

    [EventSubscriber(ObjectType::Page, Page::"GV X", 'OnQueryClosePageEvent', '', false, false)]
    local procedure QueryX(var Rec: Record "GT Row"; var AllowClose: Boolean) begin T.Query(Rec, AllowClose); end;

    [EventSubscriber(ObjectType::Page, Page::"GV X", 'OnClosePageEvent', '', false, false)]
    local procedure CloseX(var Rec: Record "GT Row") begin T.Add('E.close ' + T.State(Rec)); end;
}

codeunit 93322 "GV Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        T: Codeunit "GT Trace";

    [Test] procedure C_DelR_1() begin C('DelR', 1); end;
    [Test] procedure C_DelR_2() begin C('DelR', 2); end;
    [Test] procedure C_AllR_1() begin C('AllR', 1); end;
    [Test] procedure C_AllR_2() begin C('AllR', 2); end;
    [Test] procedure C_OthR_1() begin C('OthR', 1); end;
    [Test] procedure C_OthR_2() begin C('OthR', 2); end;
    [Test] procedure CT_DelA_1() begin CT('DelA', 1); end;
    [Test] procedure CT_DelA_2() begin CT('DelA', 2); end;
    [Test] procedure CT_DelU_1() begin CT('DelU', 1); end;
    [Test] procedure CT_DelU_2() begin CT('DelU', 2); end;
    [Test] procedure CT_DelR_1() begin CT('DelR', 1); end;
    [Test] procedure CT_DelR_2() begin CT('DelR', 2); end;
    [Test] [HandlerFunctions('HC')] procedure L_C_DelR() begin LC('DelR'); end;
    [Test] [HandlerFunctions('HCT')] procedure L_CT_DelA() begin LCT('DelA'); end;
    [Test] [HandlerFunctions('HCT')] procedure L_CT_DelR() begin LCT('DelR'); end;
    [Test] [HandlerFunctions('HC')] procedure Static_C_DelR() begin T.Start('DelR', 1); T.Add('ans ' + Format(Page.RunModal(Page::"GV C"))); Finish(); end;
    [Test] [HandlerFunctions('HCT')] procedure Static_CT_DelA() begin T.Start('DelA', 1); T.Add('ans ' + Format(Page.RunModal(Page::"GV CT"))); Finish(); end;
    [Test] procedure K_DelR_V_1() begin K('DelR', 1, 'V'); end;
    [Test] procedure K_DelR_V_2() begin K('DelR', 2, 'V'); end;
    [Test] procedure K_DelR_E_1() begin K('DelR', 1, 'E'); end;
    [Test] procedure K_DelR_E_2() begin K('DelR', 2, 'E'); end;
    [Test] procedure KT_DelA_V_1() begin KT('DelA', 1, 'V'); end;
    [Test] procedure KT_DelA_V_2() begin KT('DelA', 2, 'V'); end;
    [Test] procedure KT_DelA_E_1() begin KT('DelA', 1, 'E'); end;
    [Test] procedure KT_DelR_V_1() begin KT('DelR', 1, 'V'); end;
    [Test] procedure KT_DelR_E_2() begin KT('DelR', 2, 'E'); end;
    [Test] procedure X_DelA() begin X('DelA', ''); end;
    [Test] procedure X_DelA_V() begin X('DelA', 'V'); end;
    [Test] procedure X_DelA_W() begin X('DelA', 'W'); end;
    [Test] procedure X_DelR() begin X('DelR', ''); end;

    local procedure C(Act: Text; Rows: Integer) var P: TestPage "GV C"; begin T.Start(Act, Rows); P.OpenEdit(); T.Add('act'); HC(P); Finish(); end;
    local procedure CT(Act: Text; Rows: Integer) var P: TestPage "GV CT"; begin T.Start(Act, Rows); P.OpenEdit(); T.Add('act'); HCT(P); Finish(); end;
    local procedure LC(Act: Text) var P: Page "GV C"; begin T.Start(Act, 1); P.LookupMode(true); T.Add('ans ' + Format(P.RunModal())); Finish(); end;
    local procedure LCT(Act: Text) var P: Page "GV CT"; begin T.Start(Act, 1); P.LookupMode(true); T.Add('ans ' + Format(P.RunModal())); Finish(); end;

    local procedure K(Act: Text; Rows: Integer; Mode: Text) var P: TestPage "GV K"; begin T.Start(Act, Rows); P.OpenEdit(); T.SetMode(Mode); Say(TryK(P)); Say(ReadK(P)); T.SetMode(''); Say(CloseK(P)); Finish(); end;
    [TryFunction] local procedure TryK(var P: TestPage "GV K") begin if T.Which() = 'DelA' then P.DelA.Invoke() else P.DelR.Invoke(); end;
    [TryFunction] local procedure ReadK(var P: TestPage "GV K") begin T.Add('shown ' + P.IdCtl.Value()); end;
    [TryFunction] local procedure CloseK(var P: TestPage "GV K") begin P.Close(); end;

    local procedure KT(Act: Text; Rows: Integer; Mode: Text) var P: TestPage "GV KT"; begin T.Start(Act, Rows); P.OpenEdit(); T.SetMode(Mode); Say(TryKT(P)); Say(ReadKT(P)); T.SetMode(''); Say(CloseKT(P)); Finish(); end;
    [TryFunction] local procedure TryKT(var P: TestPage "GV KT") begin if T.Which() = 'DelA' then P.DelA.Invoke() else P.DelR.Invoke(); end;
    [TryFunction] local procedure ReadKT(var P: TestPage "GV KT") begin T.Add('shown ' + P.IdCtl.Value()); end;
    [TryFunction] local procedure CloseKT(var P: TestPage "GV KT") begin P.Close(); end;

    local procedure X(Act: Text; Mode: Text) var P: TestPage "GV X"; begin T.Start(Act, 1); P.OpenEdit(); T.SetMode(Mode); Say(TryX(P)); Say(ReadX(P)); T.SetMode(''); Finish(); end;
    [TryFunction] local procedure TryX(var P: TestPage "GV X") begin if T.Which() = 'DelA' then P.DelA.Invoke() else P.DelR.Invoke(); end;
    [TryFunction] local procedure ReadX(var P: TestPage "GV X") begin T.Add('shown ' + P.IdCtl.Value()); end;

    [ModalPageHandler] procedure HC(var P: TestPage "GV C") begin case T.Which() of 'DelA': P.DelA.Invoke(); 'DelU': P.DelU.Invoke(); 'DelR': P.DelR.Invoke(); 'AllR': P.AllR.Invoke(); 'OthR': P.OthR.Invoke(); end; end;
    [ModalPageHandler] procedure HCT(var P: TestPage "GV CT") begin case T.Which() of 'DelA': P.DelA.Invoke(); 'DelU': P.DelU.Invoke(); 'DelR': P.DelR.Invoke(); end; end;

    local procedure Say(Ok: Boolean)
    begin
        T.Add(Format(Ok, 0, 9) + ' ' + GetLastErrorCode() + '|' + GetLastErrorText());
        ClearLastError();
    end;

    local procedure Finish()
    begin
        Error('OBS %1', T.Take());
    end;
}
