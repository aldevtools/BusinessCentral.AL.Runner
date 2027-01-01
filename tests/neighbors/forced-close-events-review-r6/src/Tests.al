// Names: block _ variant _ route and rows. Route T: temporary source, OnAction. R: database, RunObject codeunit.
// C: database, OnAction. Rows 2 = the first of two, 1 = the only row.
codeunit 93410 "GC Cells"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        T: Codeunit "GC Trace";

    // Block 1: no subscriber (none), unbound manual subscriber (unb), bound (bnd); pages with (B) and without (N) close triggers.
    [Test] [HandlerFunctions('H_TB')] procedure B1_none_B_T2() begin TB('Del', 2); end;
    [Test] [HandlerFunctions('H_TB')] procedure B1_none_B_T1() begin TB('Del', 1); end;
    [Test] [HandlerFunctions('H_DB')] procedure B1_none_B_R2() begin DB('Del', 2, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B1_none_B_R1() begin DB('Del', 1, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B1_none_B_C2() begin DB('Del', 2, false); end;
    [Test] [HandlerFunctions('H_DB')] procedure B1_none_B_C1() begin DB('Del', 1, false); end;
    [Test] [HandlerFunctions('H_TN')] procedure B1_none_N_T2() begin TN('Del', 2); end;
    [Test] [HandlerFunctions('H_TN')] procedure B1_none_N_T1() begin TN('Del', 1); end;
    [Test] [HandlerFunctions('H_DN')] procedure B1_none_N_R2() begin DN('Del', 2, true); end;
    [Test] [HandlerFunctions('H_DN')] procedure B1_none_N_R1() begin DN('Del', 1, true); end;
    [Test] [HandlerFunctions('H_DN')] procedure B1_none_N_C2() begin DN('Del', 2, false); end;
    [Test] [HandlerFunctions('H_DN')] procedure B1_none_N_C1() begin DN('Del', 1, false); end;
    [Test] [HandlerFunctions('H_TBS')] procedure B1_unb_B_T2() begin TBS(2, false); end;
    [Test] [HandlerFunctions('H_TBS')] procedure B1_unb_B_T1() begin TBS(1, false); end;
    [Test] [HandlerFunctions('H_DBS')] procedure B1_unb_B_R2() begin DBS(2, true, false); end;
    [Test] [HandlerFunctions('H_DBS')] procedure B1_unb_B_R1() begin DBS(1, true, false); end;
    [Test] [HandlerFunctions('H_DBS')] procedure B1_unb_B_C2() begin DBS(2, false, false); end;
    [Test] [HandlerFunctions('H_DBS')] procedure B1_unb_B_C1() begin DBS(1, false, false); end;
    [Test] [HandlerFunctions('H_TNS')] procedure B1_unb_N_T2() begin TNS(2, false); end;
    [Test] [HandlerFunctions('H_TNS')] procedure B1_unb_N_T1() begin TNS(1, false); end;
    [Test] [HandlerFunctions('H_DNS')] procedure B1_unb_N_R2() begin DNS(2, true, false); end;
    [Test] [HandlerFunctions('H_DNS')] procedure B1_unb_N_R1() begin DNS(1, true, false); end;
    [Test] [HandlerFunctions('H_DNS')] procedure B1_unb_N_C2() begin DNS(2, false, false); end;
    [Test] [HandlerFunctions('H_DNS')] procedure B1_unb_N_C1() begin DNS(1, false, false); end;
    [Test] [HandlerFunctions('H_TBS')] procedure B1_bnd_B_T2() begin TBS(2, true); end;
    [Test] [HandlerFunctions('H_TBS')] procedure B1_bnd_B_T1() begin TBS(1, true); end;
    [Test] [HandlerFunctions('H_DBS')] procedure B1_bnd_B_R2() begin DBS(2, true, true); end;
    [Test] [HandlerFunctions('H_DBS')] procedure B1_bnd_B_R1() begin DBS(1, true, true); end;
    [Test] [HandlerFunctions('H_DBS')] procedure B1_bnd_B_C2() begin DBS(2, false, true); end;
    [Test] [HandlerFunctions('H_DBS')] procedure B1_bnd_B_C1() begin DBS(1, false, true); end;
    [Test] [HandlerFunctions('H_TNS')] procedure B1_bnd_N_T2() begin TNS(2, true); end;
    [Test] [HandlerFunctions('H_TNS')] procedure B1_bnd_N_T1() begin TNS(1, true); end;
    [Test] [HandlerFunctions('H_DNS')] procedure B1_bnd_N_R2() begin DNS(2, true, true); end;
    [Test] [HandlerFunctions('H_DNS')] procedure B1_bnd_N_R1() begin DNS(1, true, true); end;
    [Test] [HandlerFunctions('H_DNS')] procedure B1_bnd_N_C2() begin DNS(2, false, true); end;
    [Test] [HandlerFunctions('H_DNS')] procedure B1_bnd_N_C1() begin DNS(1, false, true); end;

    // Block 2: a ListPart (lp) or CardPart (cp) without close code.
    [Test] [HandlerFunctions('H_TL')] procedure B2_lp_T2() begin TL(2); end;
    [Test] [HandlerFunctions('H_TL')] procedure B2_lp_T1() begin TL(1); end;
    [Test] [HandlerFunctions('H_DL')] procedure B2_lp_R2() begin DL(2, true); end;
    [Test] [HandlerFunctions('H_DL')] procedure B2_lp_R1() begin DL(1, true); end;
    [Test] [HandlerFunctions('H_DL')] procedure B2_lp_C2() begin DL(2, false); end;
    [Test] [HandlerFunctions('H_DL')] procedure B2_lp_C1() begin DL(1, false); end;
    [Test] [HandlerFunctions('H_TC')] procedure B2_cp_T2() begin TC(2); end;
    [Test] [HandlerFunctions('H_TC')] procedure B2_cp_T1() begin TC(1); end;
    [Test] [HandlerFunctions('H_DC')] procedure B2_cp_R2() begin DC(2, true); end;
    [Test] [HandlerFunctions('H_DC')] procedure B2_cp_R1() begin DC(1, true); end;
    [Test] [HandlerFunctions('H_DC')] procedure B2_cp_C2() begin DC(2, false); end;
    [Test] [HandlerFunctions('H_DC')] procedure B2_cp_C1() begin DC(1, false); end;

    // Block 3: writes around the delete; v = page with SourceTableView, o = page without.
    [Test] [HandlerFunctions('H_TB')] procedure B3_WDel_v_T2() begin TB('WDel', 2); end;
    [Test] [HandlerFunctions('H_TB')] procedure B3_WDel_v_T1() begin TB('WDel', 1); end;
    [Test] [HandlerFunctions('H_DB')] procedure B3_WDel_v_R2() begin DB('WDel', 2, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B3_WDel_v_R1() begin DB('WDel', 1, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B3_WDel_v_C2() begin DB('WDel', 2, false); end;
    [Test] [HandlerFunctions('H_DB')] procedure B3_WDel_v_C1() begin DB('WDel', 1, false); end;
    [Test] [HandlerFunctions('H_TB')] procedure B3_VDel_v_T2() begin TB('VDel', 2); end;
    [Test] [HandlerFunctions('H_TB')] procedure B3_VDel_v_T1() begin TB('VDel', 1); end;
    [Test] [HandlerFunctions('H_DB')] procedure B3_VDel_v_R2() begin DB('VDel', 2, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B3_VDel_v_R1() begin DB('VDel', 1, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B3_VDel_v_C2() begin DB('VDel', 2, false); end;
    [Test] [HandlerFunctions('H_DB')] procedure B3_VDel_v_C1() begin DB('VDel', 1, false); end;
    [Test] [HandlerFunctions('H_TB')] procedure B3_DelW_v_T2() begin TB('DelW', 2); end;
    [Test] [HandlerFunctions('H_TB')] procedure B3_DelW_v_T1() begin TB('DelW', 1); end;
    [Test] [HandlerFunctions('H_DB')] procedure B3_DelW_v_R2() begin DB('DelW', 2, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B3_DelW_v_R1() begin DB('DelW', 1, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B3_DelW_v_C2() begin DB('DelW', 2, false); end;
    [Test] [HandlerFunctions('H_DB')] procedure B3_DelW_v_C1() begin DB('DelW', 1, false); end;
    [Test] [HandlerFunctions('H_TV0')] procedure B3_Del_o_T2() begin TV0('Del', 2); end;
    [Test] [HandlerFunctions('H_TV0')] procedure B3_Del_o_T1() begin TV0('Del', 1); end;
    [Test] [HandlerFunctions('H_DV0')] procedure B3_Del_o_R2() begin DV0('Del', 2, true); end;
    [Test] [HandlerFunctions('H_DV0')] procedure B3_Del_o_R1() begin DV0('Del', 1, true); end;
    [Test] [HandlerFunctions('H_DV0')] procedure B3_Del_o_C2() begin DV0('Del', 2, false); end;
    [Test] [HandlerFunctions('H_DV0')] procedure B3_Del_o_C1() begin DV0('Del', 1, false); end;
    [Test] [HandlerFunctions('H_TV0')] procedure B3_WDel_o_T2() begin TV0('WDel', 2); end;
    [Test] [HandlerFunctions('H_TV0')] procedure B3_WDel_o_T1() begin TV0('WDel', 1); end;
    [Test] [HandlerFunctions('H_DV0')] procedure B3_WDel_o_R2() begin DV0('WDel', 2, true); end;
    [Test] [HandlerFunctions('H_DV0')] procedure B3_WDel_o_R1() begin DV0('WDel', 1, true); end;
    [Test] [HandlerFunctions('H_DV0')] procedure B3_WDel_o_C2() begin DV0('WDel', 2, false); end;
    [Test] [HandlerFunctions('H_DV0')] procedure B3_WDel_o_C1() begin DV0('WDel', 1, false); end;
    [Test] [HandlerFunctions('H_TV0')] procedure B3_VDel_o_T2() begin TV0('VDel', 2); end;
    [Test] [HandlerFunctions('H_TV0')] procedure B3_VDel_o_T1() begin TV0('VDel', 1); end;
    [Test] [HandlerFunctions('H_DV0')] procedure B3_VDel_o_R2() begin DV0('VDel', 2, true); end;
    [Test] [HandlerFunctions('H_DV0')] procedure B3_VDel_o_R1() begin DV0('VDel', 1, true); end;
    [Test] [HandlerFunctions('H_DV0')] procedure B3_VDel_o_C2() begin DV0('VDel', 2, false); end;
    [Test] [HandlerFunctions('H_DV0')] procedure B3_VDel_o_C1() begin DV0('VDel', 1, false); end;
    [Test] [HandlerFunctions('H_TV0')] procedure B3_DelW_o_T2() begin TV0('DelW', 2); end;
    [Test] [HandlerFunctions('H_TV0')] procedure B3_DelW_o_T1() begin TV0('DelW', 1); end;
    [Test] [HandlerFunctions('H_DV0')] procedure B3_DelW_o_R2() begin DV0('DelW', 2, true); end;
    [Test] [HandlerFunctions('H_DV0')] procedure B3_DelW_o_R1() begin DV0('DelW', 1, true); end;
    [Test] [HandlerFunctions('H_DV0')] procedure B3_DelW_o_C2() begin DV0('DelW', 2, false); end;
    [Test] [HandlerFunctions('H_DV0')] procedure B3_DelW_o_C1() begin DV0('DelW', 1, false); end;

    // Block 4: the view of Rec.
    [Test] [HandlerFunctions('H_TB')] procedure B4_MarkDel_T2() begin TB('MarkDel', 2); end;
    [Test] [HandlerFunctions('H_TB')] procedure B4_MarkDel_T1() begin TB('MarkDel', 1); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_MarkDel_R2() begin DB('MarkDel', 2, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_MarkDel_R1() begin DB('MarkDel', 1, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_MarkDel_C2() begin DB('MarkDel', 2, false); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_MarkDel_C1() begin DB('MarkDel', 1, false); end;
    [Test] [HandlerFunctions('H_TB')] procedure B4_MarkOpen_T2() begin TB('MarkOpen', 2); end;
    [Test] [HandlerFunctions('H_TB')] procedure B4_MarkOpen_T1() begin TB('MarkOpen', 1); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_MarkOpen_R2() begin DB('MarkOpen', 2, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_MarkOpen_R1() begin DB('MarkOpen', 1, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_MarkOpen_C2() begin DB('MarkOpen', 2, false); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_MarkOpen_C1() begin DB('MarkOpen', 1, false); end;
    [Test] [HandlerFunctions('H_TB')] procedure B4_RangeIn_T2() begin TB('RangeIn', 2); end;
    [Test] [HandlerFunctions('H_TB')] procedure B4_RangeIn_T1() begin TB('RangeIn', 1); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_RangeIn_R2() begin DB('RangeIn', 2, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_RangeIn_R1() begin DB('RangeIn', 1, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_RangeIn_C2() begin DB('RangeIn', 2, false); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_RangeIn_C1() begin DB('RangeIn', 1, false); end;
    [Test] [HandlerFunctions('H_TB')] procedure B4_RangeOut_T2() begin TB('RangeOut', 2); end;
    [Test] [HandlerFunctions('H_TB')] procedure B4_RangeOut_T1() begin TB('RangeOut', 1); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_RangeOut_R2() begin DB('RangeOut', 2, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_RangeOut_R1() begin DB('RangeOut', 1, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_RangeOut_C2() begin DB('RangeOut', 2, false); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_RangeOut_C1() begin DB('RangeOut', 1, false); end;
    [Test] [HandlerFunctions('H_TB')] procedure B4_Reset_T2() begin TB('Reset', 2); end;
    [Test] [HandlerFunctions('H_TB')] procedure B4_Reset_T1() begin TB('Reset', 1); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_Reset_R2() begin DB('Reset', 2, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_Reset_R1() begin DB('Reset', 1, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_Reset_C2() begin DB('Reset', 2, false); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_Reset_C1() begin DB('Reset', 1, false); end;
    [Test] [HandlerFunctions('H_TB')] procedure B4_Key_T2() begin TB('Key', 2); end;
    [Test] [HandlerFunctions('H_TB')] procedure B4_Key_T1() begin TB('Key', 1); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_Key_R2() begin DB('Key', 2, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_Key_R1() begin DB('Key', 1, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_Key_C2() begin DB('Key', 2, false); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_Key_C1() begin DB('Key', 1, false); end;
    [Test] [HandlerFunctions('H_TB')] procedure B4_Desc_T2() begin TB('Desc', 2); end;
    [Test] [HandlerFunctions('H_TB')] procedure B4_Desc_T1() begin TB('Desc', 1); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_Desc_R2() begin DB('Desc', 2, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_Desc_R1() begin DB('Desc', 1, true); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_Desc_C2() begin DB('Desc', 2, false); end;
    [Test] [HandlerFunctions('H_DB')] procedure B4_Desc_C1() begin DB('Desc', 1, false); end;

    // Block 5: non-modal Run of a Page variable, a page without close code, then its procedure.
    [Test] procedure B5_none_T2() var P: Page "GC TN"; H: TestPage "GC TN"; begin T.Start('Del', 2, false); H.Trap(); P.Run(); H.DelA.Invoke(); T.Add('now ' + P.Now()); if Close_TN(H) then T.Add('was open'); Finish(); end;
    [Test] procedure B5_none_T1() var P: Page "GC TN"; H: TestPage "GC TN"; begin T.Start('Del', 1, false); H.Trap(); P.Run(); H.DelA.Invoke(); T.Add('now ' + P.Now()); if Close_TN(H) then T.Add('was open'); Finish(); end;
    [Test] procedure B5_none_R2() var P: Page "GC DN"; H: TestPage "GC DN"; begin T.Start('Del', 2, true); H.Trap(); P.Run(); H.DelR.Invoke(); T.Add('now ' + P.Now()); if Close_DN(H) then T.Add('was open'); Finish(); end;
    [Test] procedure B5_none_R1() var P: Page "GC DN"; H: TestPage "GC DN"; begin T.Start('Del', 1, true); H.Trap(); P.Run(); H.DelR.Invoke(); T.Add('now ' + P.Now()); if Close_DN(H) then T.Add('was open'); Finish(); end;
    [Test] procedure B5_none_C2() var P: Page "GC DN"; H: TestPage "GC DN"; begin T.Start('Del', 2, false); H.Trap(); P.Run(); H.DelA.Invoke(); T.Add('now ' + P.Now()); if Close_DN(H) then T.Add('was open'); Finish(); end;
    [Test] procedure B5_none_C1() var P: Page "GC DN"; H: TestPage "GC DN"; begin T.Start('Del', 1, false); H.Trap(); P.Run(); H.DelA.Invoke(); T.Add('now ' + P.Now()); if Close_DN(H) then T.Add('was open'); Finish(); end;
    [Test] procedure B5_bnd_T2() var S: Codeunit "GC Subs"; P: Page "GC TNS"; H: TestPage "GC TNS"; begin T.Start('Del', 2, false); BindSubscription(S); H.Trap(); P.Run(); H.DelA.Invoke(); T.Add('now ' + P.Now()); if Close_TNS(H) then T.Add('was open'); Finish(); end;
    [Test] procedure B5_bnd_T1() var S: Codeunit "GC Subs"; P: Page "GC TNS"; H: TestPage "GC TNS"; begin T.Start('Del', 1, false); BindSubscription(S); H.Trap(); P.Run(); H.DelA.Invoke(); T.Add('now ' + P.Now()); if Close_TNS(H) then T.Add('was open'); Finish(); end;
    [Test] procedure B5_bnd_R2() var S: Codeunit "GC Subs"; P: Page "GC DNS"; H: TestPage "GC DNS"; begin T.Start('Del', 2, true); BindSubscription(S); H.Trap(); P.Run(); H.DelR.Invoke(); T.Add('now ' + P.Now()); if Close_DNS(H) then T.Add('was open'); Finish(); end;
    [Test] procedure B5_bnd_R1() var S: Codeunit "GC Subs"; P: Page "GC DNS"; H: TestPage "GC DNS"; begin T.Start('Del', 1, true); BindSubscription(S); H.Trap(); P.Run(); H.DelR.Invoke(); T.Add('now ' + P.Now()); if Close_DNS(H) then T.Add('was open'); Finish(); end;
    [Test] procedure B5_bnd_C2() var S: Codeunit "GC Subs"; P: Page "GC DNS"; H: TestPage "GC DNS"; begin T.Start('Del', 2, false); BindSubscription(S); H.Trap(); P.Run(); H.DelA.Invoke(); T.Add('now ' + P.Now()); if Close_DNS(H) then T.Add('was open'); Finish(); end;
    [Test] procedure B5_bnd_C1() var S: Codeunit "GC Subs"; P: Page "GC DNS"; H: TestPage "GC DNS"; begin T.Start('Del', 1, false); BindSubscription(S); H.Trap(); P.Run(); H.DelA.Invoke(); T.Add('now ' + P.Now()); if Close_DNS(H) then T.Add('was open'); Finish(); end;

    [TryFunction] local procedure Close_TN(var H: TestPage "GC TN") begin H.Close(); end;
    [TryFunction] local procedure Close_DN(var H: TestPage "GC DN") begin H.Close(); end;
    [TryFunction] local procedure Close_TNS(var H: TestPage "GC TNS") begin H.Close(); end;
    [TryFunction] local procedure Close_DNS(var H: TestPage "GC DNS") begin H.Close(); end;

    local procedure TB(Op: Text; Rows: Integer) var P: Page "GC TB"; R: Record "GC Row"; begin T.Start(Op, Rows, false); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); P.GetRecord(R); T.Add('get ' + T.State(R)); Finish(); end;
    local procedure TN(Op: Text; Rows: Integer) var P: Page "GC TN"; R: Record "GC Row"; begin T.Start(Op, Rows, false); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); P.GetRecord(R); T.Add('get ' + T.State(R)); Finish(); end;
    local procedure DB(Op: Text; Rows: Integer; RunObj: Boolean) var P: Page "GC DB"; R: Record "GC Row"; begin T.Start(Op, Rows, RunObj); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); P.GetRecord(R); T.Add('get ' + T.State(R)); Finish(); end;
    local procedure DN(Op: Text; Rows: Integer; RunObj: Boolean) var P: Page "GC DN"; R: Record "GC Row"; begin T.Start(Op, Rows, RunObj); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); P.GetRecord(R); T.Add('get ' + T.State(R)); Finish(); end;
    local procedure TBS(Rows: Integer; Bind: Boolean) var S: Codeunit "GC Subs"; P: Page "GC TBS"; R: Record "GC Row"; begin T.Start('Del', Rows, false); if Bind then BindSubscription(S); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); P.GetRecord(R); T.Add('get ' + T.State(R)); Finish(); end;
    local procedure TNS(Rows: Integer; Bind: Boolean) var S: Codeunit "GC Subs"; P: Page "GC TNS"; R: Record "GC Row"; begin T.Start('Del', Rows, false); if Bind then BindSubscription(S); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); P.GetRecord(R); T.Add('get ' + T.State(R)); Finish(); end;
    local procedure DBS(Rows: Integer; RunObj: Boolean; Bind: Boolean) var S: Codeunit "GC Subs"; P: Page "GC DBS"; R: Record "GC Row"; begin T.Start('Del', Rows, RunObj); if Bind then BindSubscription(S); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); P.GetRecord(R); T.Add('get ' + T.State(R)); Finish(); end;
    local procedure DNS(Rows: Integer; RunObj: Boolean; Bind: Boolean) var S: Codeunit "GC Subs"; P: Page "GC DNS"; R: Record "GC Row"; begin T.Start('Del', Rows, RunObj); if Bind then BindSubscription(S); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); P.GetRecord(R); T.Add('get ' + T.State(R)); Finish(); end;
    local procedure TL(Rows: Integer) var P: Page "GC TL"; R: Record "GC Row"; begin T.Start('Del', Rows, false); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); P.GetRecord(R); T.Add('get ' + T.State(R)); Finish(); end;
    local procedure TC(Rows: Integer) var P: Page "GC TC"; R: Record "GC Row"; begin T.Start('Del', Rows, false); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); P.GetRecord(R); T.Add('get ' + T.State(R)); Finish(); end;
    local procedure DL(Rows: Integer; RunObj: Boolean) var P: Page "GC DL"; R: Record "GC Row"; begin T.Start('Del', Rows, RunObj); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); P.GetRecord(R); T.Add('get ' + T.State(R)); Finish(); end;
    local procedure DC(Rows: Integer; RunObj: Boolean) var P: Page "GC DC"; R: Record "GC Row"; begin T.Start('Del', Rows, RunObj); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); P.GetRecord(R); T.Add('get ' + T.State(R)); Finish(); end;
    local procedure TV0(Op: Text; Rows: Integer) var P: Page "GC TV0"; R: Record "GC Row"; begin T.Start(Op, Rows, false); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); P.GetRecord(R); T.Add('get ' + T.State(R)); Finish(); end;
    local procedure DV0(Op: Text; Rows: Integer; RunObj: Boolean) var P: Page "GC DV0"; R: Record "GC Row"; begin T.Start(Op, Rows, RunObj); T.Add('ans ' + Format(P.RunModal())); T.Add('now ' + P.Now()); P.GetRecord(R); T.Add('get ' + T.State(R)); Finish(); end;

    [ModalPageHandler] procedure H_TB(var P: TestPage "GC TB") begin P.DelA.Invoke(); end;
    [ModalPageHandler] procedure H_TN(var P: TestPage "GC TN") begin P.DelA.Invoke(); end;
    [ModalPageHandler] procedure H_TBS(var P: TestPage "GC TBS") begin P.DelA.Invoke(); end;
    [ModalPageHandler] procedure H_TNS(var P: TestPage "GC TNS") begin P.DelA.Invoke(); end;
    [ModalPageHandler] procedure H_TL(var P: TestPage "GC TL") begin P.DelA.Invoke(); end;
    [ModalPageHandler] procedure H_TC(var P: TestPage "GC TC") begin P.DelA.Invoke(); end;
    [ModalPageHandler] procedure H_TV0(var P: TestPage "GC TV0") begin P.DelA.Invoke(); end;
    [ModalPageHandler] procedure H_DB(var P: TestPage "GC DB") begin if T.UsesRunObject() then P.DelR.Invoke() else P.DelA.Invoke(); end;
    [ModalPageHandler] procedure H_DN(var P: TestPage "GC DN") begin if T.UsesRunObject() then P.DelR.Invoke() else P.DelA.Invoke(); end;
    [ModalPageHandler] procedure H_DBS(var P: TestPage "GC DBS") begin if T.UsesRunObject() then P.DelR.Invoke() else P.DelA.Invoke(); end;
    [ModalPageHandler] procedure H_DNS(var P: TestPage "GC DNS") begin if T.UsesRunObject() then P.DelR.Invoke() else P.DelA.Invoke(); end;
    [ModalPageHandler] procedure H_DL(var P: TestPage "GC DL") begin if T.UsesRunObject() then P.DelR.Invoke() else P.DelA.Invoke(); end;
    [ModalPageHandler] procedure H_DC(var P: TestPage "GC DC") begin if T.UsesRunObject() then P.DelR.Invoke() else P.DelA.Invoke(); end;
    [ModalPageHandler] procedure H_DV0(var P: TestPage "GC DV0") begin if T.UsesRunObject() then P.DelR.Invoke() else P.DelA.Invoke(); end;

    local procedure Finish()
    begin
        Error('OBS %1', T.Take());
    end;
}
