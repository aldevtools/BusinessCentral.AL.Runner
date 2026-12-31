// The same cells on a temporary source record. Test names: see "GT Db".
codeunit 93311 "GT Temp"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        T: Codeunit "GT Trace";

    [Test] procedure E_BT_DelA_1() begin EB('DelA', 1); end;
    [Test] procedure E_BT_OutA_1() begin EB('OutA', 1); end;
    [Test] procedure E_BT_DelR_1() begin EB('DelR', 1); end;
    [Test] procedure E_BT_OutR_1() begin EB('OutR', 1); end;
    [Test] procedure E_BT_DelA_2() begin EB('DelA', 2); end;
    [Test] procedure E_BT_OutA_2() begin EB('OutA', 2); end;
    [Test] procedure E_BT_DelR_2() begin EB('DelR', 2); end;
    [Test] procedure E_BT_OutR_2() begin EB('OutR', 2); end;
    [Test] procedure E_XT_DelA_1() begin EX('DelA', 1); end;
    [Test] procedure E_XT_OutA_1() begin EX('OutA', 1); end;
    [Test] procedure E_XT_DelR_1() begin EX('DelR', 1); end;
    [Test] procedure E_XT_OutR_1() begin EX('OutR', 1); end;
    [Test] procedure E_ST_DelA_1() begin ES('DelA', 1); end;
    [Test] procedure E_ST_OutA_1() begin ES('OutA', 1); end;
    [Test] procedure E_ST_DelR_1() begin ES('DelR', 1); end;
    [Test] procedure E_ST_OutR_1() begin ES('OutR', 1); end;
    [Test] procedure E_DT_DelA_1() begin ED('DelA', 1); end;
    [Test] procedure E_DT_OutA_1() begin ED('OutA', 1); end;
    [Test] procedure E_DT_DelR_1() begin ED('DelR', 1); end;
    [Test] procedure E_DT_OutR_1() begin ED('OutR', 1); end;

    [Test] [HandlerFunctions('HN')] procedure M_NT_DelA_1() begin MN('DelA'); end;
    [Test] [HandlerFunctions('HN')] procedure M_NT_OutA_1() begin MN('OutA'); end;
    [Test] [HandlerFunctions('HN')] procedure M_NT_DelR_1() begin MN('DelR'); end;
    [Test] [HandlerFunctions('HN')] procedure M_NT_OutR_1() begin MN('OutR'); end;
    [Test] [HandlerFunctions('HB')] procedure M_BT_DelA_1() begin MB('DelA'); end;
    [Test] [HandlerFunctions('HB')] procedure M_BT_OutA_1() begin MB('OutA'); end;
    [Test] [HandlerFunctions('HB')] procedure M_BT_DelR_1() begin MB('DelR'); end;
    [Test] [HandlerFunctions('HB')] procedure M_BT_OutR_1() begin MB('OutR'); end;
    [Test] [HandlerFunctions('HX')] procedure M_XT_DelA_1() begin MX('DelA'); end;
    [Test] [HandlerFunctions('HX')] procedure M_XT_OutA_1() begin MX('OutA'); end;
    [Test] [HandlerFunctions('HX')] procedure M_XT_DelR_1() begin MX('DelR'); end;
    [Test] [HandlerFunctions('HX')] procedure M_XT_OutR_1() begin MX('OutR'); end;
    [Test] [HandlerFunctions('HS')] procedure M_ST_DelA_1() begin MS('DelA'); end;
    [Test] [HandlerFunctions('HS')] procedure M_ST_OutA_1() begin MS('OutA'); end;
    [Test] [HandlerFunctions('HS')] procedure M_ST_DelR_1() begin MS('DelR'); end;
    [Test] [HandlerFunctions('HS')] procedure M_ST_OutR_1() begin MS('OutR'); end;
    [Test] [HandlerFunctions('HD')] procedure M_DT_DelA_1() begin MD('DelA'); end;
    [Test] [HandlerFunctions('HD')] procedure M_DT_OutA_1() begin MD('OutA'); end;
    [Test] [HandlerFunctions('HD')] procedure M_DT_DelR_1() begin MD('DelR'); end;
    [Test] [HandlerFunctions('HD')] procedure M_DT_OutR_1() begin MD('OutR'); end;

    [Test] procedure V_NT_DelA_1() begin VN('DelA'); end;
    [Test] procedure V_NT_OutA_1() begin VN('OutA'); end;
    [Test] procedure V_NT_DelR_1() begin VN('DelR'); end;
    [Test] procedure V_NT_OutR_1() begin VN('OutR'); end;
    [Test] procedure V_BT_DelA_1() begin VB('DelA'); end;
    [Test] procedure V_BT_OutA_1() begin VB('OutA'); end;
    [Test] procedure V_BT_DelR_1() begin VB('DelR'); end;
    [Test] procedure V_BT_OutR_1() begin VB('OutR'); end;

    [Test] [HandlerFunctions('HN')] procedure G_NT_DelA_1() begin GN('DelA'); end;
    [Test] [HandlerFunctions('HN')] procedure G_NT_OutA_1() begin GN('OutA'); end;
    [Test] [HandlerFunctions('HN')] procedure G_NT_DelR_1() begin GN('DelR'); end;
    [Test] [HandlerFunctions('HN')] procedure G_NT_OutR_1() begin GN('OutR'); end;

    local procedure EB(Act: Text; Rows: Integer) var P: TestPage "GT BT"; begin T.Start(Act, Rows); P.OpenEdit(); HB(P); Finish(); end;
    local procedure EX(Act: Text; Rows: Integer) var P: TestPage "GT XT"; begin T.Start(Act, Rows); P.OpenEdit(); HX(P); Finish(); end;
    local procedure ES(Act: Text; Rows: Integer) var P: TestPage "GT ST"; begin T.Start(Act, Rows); P.OpenEdit(); HS(P); Finish(); end;
    local procedure ED(Act: Text; Rows: Integer) var P: TestPage "GT DT"; begin T.Start(Act, Rows); P.OpenEdit(); HD(P); Finish(); end;

    local procedure MN(Act: Text) var P: Page "GT NT"; begin T.Start(Act, 1); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); Finish(); end;
    local procedure MB(Act: Text) var P: Page "GT BT"; begin T.Start(Act, 1); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); Finish(); end;
    local procedure MX(Act: Text) var P: Page "GT XT"; begin T.Start(Act, 1); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); Finish(); end;
    local procedure MS(Act: Text) var P: Page "GT ST"; begin T.Start(Act, 1); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); Finish(); end;
    local procedure MD(Act: Text) var P: Page "GT DT"; begin T.Start(Act, 1); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); Finish(); end;

    local procedure VN(Act: Text) var P: Page "GT NT"; H: TestPage "GT NT"; begin T.Start(Act, 1); H.Trap(); P.Run(); HN(H); T.Add('now ' + P.Now()); Finish(); end;
    local procedure VB(Act: Text) var P: Page "GT BT"; H: TestPage "GT BT"; begin T.Start(Act, 1); H.Trap(); P.Run(); HB(H); T.Add('now ' + P.Now()); Finish(); end;

    local procedure GN(Act: Text) var P: Page "GT NT"; Row: Record "GT Row"; begin T.Start(Act, 1); T.Add('ans ' + Format(P.RunModal())); P.GetRecord(Row); T.Add('get ' + T.State(Row)); Finish(); end;

    [ModalPageHandler] procedure HN(var P: TestPage "GT NT") begin case T.Which() of 'DelA': P.DelA.Invoke(); 'OutA': P.OutA.Invoke(); 'DelR': P.DelR.Invoke(); 'OutR': P.OutR.Invoke(); end; end;
    [ModalPageHandler] procedure HB(var P: TestPage "GT BT") begin case T.Which() of 'DelA': P.DelA.Invoke(); 'OutA': P.OutA.Invoke(); 'DelR': P.DelR.Invoke(); 'OutR': P.OutR.Invoke(); end; end;
    [ModalPageHandler] procedure HX(var P: TestPage "GT XT") begin case T.Which() of 'DelA': P.DelA.Invoke(); 'OutA': P.OutA.Invoke(); 'DelR': P.DelR.Invoke(); 'OutR': P.OutR.Invoke(); end; end;
    [ModalPageHandler] procedure HS(var P: TestPage "GT ST") begin case T.Which() of 'DelA': P.DelA.Invoke(); 'OutA': P.OutA.Invoke(); 'DelR': P.DelR.Invoke(); 'OutR': P.OutR.Invoke(); end; end;
    [ModalPageHandler] procedure HD(var P: TestPage "GT DT") begin case T.Which() of 'DelA': P.DelA.Invoke(); 'OutA': P.OutA.Invoke(); 'DelR': P.DelR.Invoke(); 'OutR': P.OutR.Invoke(); end; end;

    local procedure Finish()
    begin
        Error('OBS %1', T.Take());
    end;
}
