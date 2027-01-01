// Test names: opening (E OpenEdit, M RunModal of a Page variable, V Run of a Page variable, G RunModal and GetRecord), page,
// action (DelA/OutA an OnAction deletes the row / moves it out of the view, DelR/OutR a RunObject codeunit does), rows.
codeunit 93310 "GT Db"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        T: Codeunit "GT Trace";

    [Test] procedure E_B_DelA_1() begin EB('DelA', 1); end;
    [Test] procedure E_B_OutA_1() begin EB('OutA', 1); end;
    [Test] procedure E_B_DelR_1() begin EB('DelR', 1); end;
    [Test] procedure E_B_OutR_1() begin EB('OutR', 1); end;
    [Test] procedure E_B_DelA_2() begin EB('DelA', 2); end;
    [Test] procedure E_B_OutA_2() begin EB('OutA', 2); end;
    [Test] procedure E_B_DelR_2() begin EB('DelR', 2); end;
    [Test] procedure E_B_OutR_2() begin EB('OutR', 2); end;
    [Test] procedure E_X_DelA_1() begin EX('DelA', 1); end;
    [Test] procedure E_X_OutA_1() begin EX('OutA', 1); end;
    [Test] procedure E_X_DelR_1() begin EX('DelR', 1); end;
    [Test] procedure E_X_OutR_1() begin EX('OutR', 1); end;
    [Test] procedure E_S_DelA_1() begin ES('DelA', 1); end;
    [Test] procedure E_S_OutA_1() begin ES('OutA', 1); end;
    [Test] procedure E_S_DelR_1() begin ES('DelR', 1); end;
    [Test] procedure E_S_OutR_1() begin ES('OutR', 1); end;
    [Test] procedure E_U_DelA_1() begin EU('DelA', 1); end;
    [Test] procedure E_U_OutA_1() begin EU('OutA', 1); end;
    [Test] procedure E_U_DelR_1() begin EU('DelR', 1); end;
    [Test] procedure E_U_OutR_1() begin EU('OutR', 1); end;
    [Test] procedure E_D_DelA_1() begin ED('DelA', 1); end;
    [Test] procedure E_D_OutA_1() begin ED('OutA', 1); end;
    [Test] procedure E_D_DelR_1() begin ED('DelR', 1); end;
    [Test] procedure E_D_OutR_1() begin ED('OutR', 1); end;

    [Test] [HandlerFunctions('HN')] procedure M_N_DelA_1() begin MN('DelA'); end;
    [Test] [HandlerFunctions('HN')] procedure M_N_OutA_1() begin MN('OutA'); end;
    [Test] [HandlerFunctions('HN')] procedure M_N_DelR_1() begin MN('DelR'); end;
    [Test] [HandlerFunctions('HN')] procedure M_N_OutR_1() begin MN('OutR'); end;
    [Test] [HandlerFunctions('HB')] procedure M_B_DelA_1() begin MB('DelA'); end;
    [Test] [HandlerFunctions('HB')] procedure M_B_OutA_1() begin MB('OutA'); end;
    [Test] [HandlerFunctions('HB')] procedure M_B_DelR_1() begin MB('DelR'); end;
    [Test] [HandlerFunctions('HB')] procedure M_B_OutR_1() begin MB('OutR'); end;
    [Test] [HandlerFunctions('HX')] procedure M_X_DelA_1() begin MX('DelA'); end;
    [Test] [HandlerFunctions('HX')] procedure M_X_OutA_1() begin MX('OutA'); end;
    [Test] [HandlerFunctions('HX')] procedure M_X_DelR_1() begin MX('DelR'); end;
    [Test] [HandlerFunctions('HX')] procedure M_X_OutR_1() begin MX('OutR'); end;
    [Test] [HandlerFunctions('HS')] procedure M_S_DelA_1() begin MS('DelA'); end;
    [Test] [HandlerFunctions('HS')] procedure M_S_OutA_1() begin MS('OutA'); end;
    [Test] [HandlerFunctions('HS')] procedure M_S_DelR_1() begin MS('DelR'); end;
    [Test] [HandlerFunctions('HS')] procedure M_S_OutR_1() begin MS('OutR'); end;
    [Test] [HandlerFunctions('HU')] procedure M_U_DelA_1() begin MU('DelA'); end;
    [Test] [HandlerFunctions('HU')] procedure M_U_OutA_1() begin MU('OutA'); end;
    [Test] [HandlerFunctions('HU')] procedure M_U_DelR_1() begin MU('DelR'); end;
    [Test] [HandlerFunctions('HU')] procedure M_U_OutR_1() begin MU('OutR'); end;
    [Test] [HandlerFunctions('HD')] procedure M_D_DelA_1() begin MD('DelA'); end;
    [Test] [HandlerFunctions('HD')] procedure M_D_OutA_1() begin MD('OutA'); end;
    [Test] [HandlerFunctions('HD')] procedure M_D_DelR_1() begin MD('DelR'); end;
    [Test] [HandlerFunctions('HD')] procedure M_D_OutR_1() begin MD('OutR'); end;

    [Test] procedure V_N_DelA_1() begin VN('DelA'); end;
    [Test] procedure V_N_OutA_1() begin VN('OutA'); end;
    [Test] procedure V_N_DelR_1() begin VN('DelR'); end;
    [Test] procedure V_N_OutR_1() begin VN('OutR'); end;
    [Test] procedure V_B_DelA_1() begin VB('DelA'); end;
    [Test] procedure V_B_OutA_1() begin VB('OutA'); end;
    [Test] procedure V_B_DelR_1() begin VB('DelR'); end;
    [Test] procedure V_B_OutR_1() begin VB('OutR'); end;

    [Test] [HandlerFunctions('HN')] procedure G_N_DelA_1() begin GN('DelA'); end;
    [Test] [HandlerFunctions('HN')] procedure G_N_OutA_1() begin GN('OutA'); end;
    [Test] [HandlerFunctions('HN')] procedure G_N_DelR_1() begin GN('DelR'); end;
    [Test] [HandlerFunctions('HN')] procedure G_N_OutR_1() begin GN('OutR'); end;

    local procedure EB(Act: Text; Rows: Integer) var P: TestPage "GT B"; begin T.Start(Act, Rows); P.OpenEdit(); HB(P); Finish(); end;
    local procedure EX(Act: Text; Rows: Integer) var P: TestPage "GT X"; begin T.Start(Act, Rows); P.OpenEdit(); HX(P); Finish(); end;
    local procedure ES(Act: Text; Rows: Integer) var P: TestPage "GT S"; begin T.Start(Act, Rows); P.OpenEdit(); HS(P); Finish(); end;
    local procedure EU(Act: Text; Rows: Integer) var P: TestPage "GT U"; begin T.Start(Act, Rows); P.OpenEdit(); HU(P); Finish(); end;
    local procedure ED(Act: Text; Rows: Integer) var P: TestPage "GT D"; begin T.Start(Act, Rows); P.OpenEdit(); HD(P); Finish(); end;

    local procedure MN(Act: Text) var P: Page "GT N"; begin T.Start(Act, 1); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); Finish(); end;
    local procedure MB(Act: Text) var P: Page "GT B"; begin T.Start(Act, 1); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); Finish(); end;
    local procedure MX(Act: Text) var P: Page "GT X"; begin T.Start(Act, 1); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); Finish(); end;
    local procedure MS(Act: Text) var P: Page "GT S"; begin T.Start(Act, 1); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); Finish(); end;
    local procedure MU(Act: Text) var P: Page "GT U"; begin T.Start(Act, 1); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); Finish(); end;
    local procedure MD(Act: Text) var P: Page "GT D"; begin T.Start(Act, 1); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); Finish(); end;

    local procedure VN(Act: Text) var P: Page "GT N"; H: TestPage "GT N"; begin T.Start(Act, 1); H.Trap(); P.Run(); HN(H); T.Add('now ' + P.Now()); Finish(); end;
    local procedure VB(Act: Text) var P: Page "GT B"; H: TestPage "GT B"; begin T.Start(Act, 1); H.Trap(); P.Run(); HB(H); T.Add('now ' + P.Now()); Finish(); end;

    local procedure GN(Act: Text) var P: Page "GT N"; Row: Record "GT Row"; begin T.Start(Act, 1); T.Add('ans ' + Format(P.RunModal())); P.GetRecord(Row); T.Add('get ' + T.State(Row)); Finish(); end;

    [ModalPageHandler] procedure HN(var P: TestPage "GT N") begin case T.Which() of 'DelA': P.DelA.Invoke(); 'OutA': P.OutA.Invoke(); 'DelR': P.DelR.Invoke(); 'OutR': P.OutR.Invoke(); end; end;
    [ModalPageHandler] procedure HB(var P: TestPage "GT B") begin case T.Which() of 'DelA': P.DelA.Invoke(); 'OutA': P.OutA.Invoke(); 'DelR': P.DelR.Invoke(); 'OutR': P.OutR.Invoke(); end; end;
    [ModalPageHandler] procedure HX(var P: TestPage "GT X") begin case T.Which() of 'DelA': P.DelA.Invoke(); 'OutA': P.OutA.Invoke(); 'DelR': P.DelR.Invoke(); 'OutR': P.OutR.Invoke(); end; end;
    [ModalPageHandler] procedure HS(var P: TestPage "GT S") begin case T.Which() of 'DelA': P.DelA.Invoke(); 'OutA': P.OutA.Invoke(); 'DelR': P.DelR.Invoke(); 'OutR': P.OutR.Invoke(); end; end;
    [ModalPageHandler] procedure HU(var P: TestPage "GT U") begin case T.Which() of 'DelA': P.DelA.Invoke(); 'OutA': P.OutA.Invoke(); 'DelR': P.DelR.Invoke(); 'OutR': P.OutR.Invoke(); end; end;
    [ModalPageHandler] procedure HD(var P: TestPage "GT D") begin case T.Which() of 'DelA': P.DelA.Invoke(); 'OutA': P.OutA.Invoke(); 'DelR': P.DelR.Invoke(); 'OutR': P.OutR.Invoke(); end; end;

    local procedure Finish()
    begin
        Error('OBS %1', T.Take());
    end;
}
