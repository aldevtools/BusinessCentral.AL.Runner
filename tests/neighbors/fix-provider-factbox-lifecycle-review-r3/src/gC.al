codeunit 50152 "TM C" { Subtype = Test;
 [Test] procedure CTRWRO_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWRO_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRO_z0_New() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRO_z0_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWRO_z0_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRO_z0_Next() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRO_z0_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWRO_z0_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRO_z0_Filt() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRO_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRO_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRO_z1_New() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRO_z1_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRO_z1_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRO_z1_Next() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRO_z1_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRO_z1_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRO_z1_Filt() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWRW_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_z0_New() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_z0_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWRW_z0_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_z0_Next() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_z0_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWRW_z0_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_z0_Filt() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_z1_New() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_z1_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_z1_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_z1_Next() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_z1_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_z1_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_z1_Filt() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCP_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWCP_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCP_z0_New() var P: TestPage "TM HCTRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCP_z0_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWCP_z0_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCP_z0_Next() var P: TestPage "TM HCTRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCP_z0_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWCP_z0_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCP_z0_Filt() var P: TestPage "TM HCTRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCP_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCP_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCP_z1_New() var P: TestPage "TM HCTRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCP_z1_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCP_z1_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCP_z1_Next() var P: TestPage "TM HCTRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCP_z1_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCP_z1_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCP_z1_Filt() var P: TestPage "TM HCTRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWCW_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_z0_New() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_z0_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWCW_z0_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_z0_Next() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_z0_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWCW_z0_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_z0_Filt() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_z1_New() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_z1_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_z1_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_z1_Next() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_z1_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_z1_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_z1_Filt() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRO_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWRO_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRO_z0_New() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRO_z0_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWRO_z0_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=ten log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRO_z0_Next() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRO_z0_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWRO_z0_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRO_z0_Filt() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRO_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRO_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRO_z1_New() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRO_z1_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRO_z1_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=ten log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRO_z1_Next() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRO_z1_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRO_z1_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRO_z1_Filt() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWRW_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_z0_New() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_z0_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWRW_z0_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=ten log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_z0_Next() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_z0_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWRW_z0_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_z0_Filt() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_z1_New() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_z1_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_z1_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=ten log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_z1_Next() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_z1_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_z1_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_z1_Filt() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCP_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWCP_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCP_z0_New() var P: TestPage "TM HFBRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCP_z0_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWCP_z0_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=ten log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCP_z0_Next() var P: TestPage "TM HFBRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCP_z0_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWCP_z0_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCP_z0_Filt() var P: TestPage "TM HFBRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCP_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCP_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCP_z1_New() var P: TestPage "TM HFBRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCP_z1_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCP_z1_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=ten log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCP_z1_Next() var P: TestPage "TM HFBRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCP_z1_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCP_z1_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCP_z1_Filt() var P: TestPage "TM HFBRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWCW_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_z0_New() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_z0_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWCW_z0_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=ten log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_z0_Next() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_z0_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWCW_z0_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_z0_Filt() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_z1_New() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_z1_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_z1_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=ten log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_z1_Next() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_z1_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_z1_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_z1_Filt() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRO_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWRO_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRO_z0_New() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRO_z0_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWRO_z0_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRO_z0_Next() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRO_z0_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWRO_z0_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRO_z0_Filt() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRO_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRO_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRO_z1_New() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRO_z1_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRO_z1_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRO_z1_Next() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRO_z1_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRO_z1_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRO_z1_Filt() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWRW_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_z0_New() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_z0_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWRW_z0_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_z0_Next() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_z0_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWRW_z0_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_z0_Filt() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRW_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_z1_New() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_z1_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRW_z1_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_z1_Next() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_z1_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRW_z1_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_z1_Filt() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCP_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWCP_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCP_z0_New() var P: TestPage "TM HXCRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCP_z0_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWCP_z0_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCP_z0_Next() var P: TestPage "TM HXCRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCP_z0_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWCP_z0_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCP_z0_Filt() var P: TestPage "TM HXCRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCP_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCP_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCP_z1_New() var P: TestPage "TM HXCRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCP_z1_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCP_z1_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCP_z1_Next() var P: TestPage "TM HXCRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCP_z1_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCP_z1_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCP_z1_Filt() var P: TestPage "TM HXCRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWCW_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_z0_New() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_z0_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWCW_z0_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_z0_Next() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_z0_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWCW_z0_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_z0_Filt() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCW_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_z1_New() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_z1_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCW_z1_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_z1_Next() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_z1_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCW_z1_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_z1_Filt() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRO_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWRO_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRO_z0_New() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRO_z0_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWRO_z0_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=ten log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRO_z0_Next() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRO_z0_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWRO_z0_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRO_z0_Filt() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRO_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRO_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRO_z1_New() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRO_z1_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRO_z1_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=ten log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRO_z1_Next() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRO_z1_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRO_z1_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRO_z1_Filt() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWRW_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_z0_New() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_z0_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWRW_z0_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=ten log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_z0_Next() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_z0_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWRW_z0_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_z0_Filt() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRW_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_z1_New() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_z1_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRW_z1_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=ten log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_z1_Next() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_z1_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRW_z1_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_z1_Filt() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCP_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWCP_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCP_z0_New() var P: TestPage "TM HBFRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCP_z0_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWCP_z0_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=ten log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCP_z0_Next() var P: TestPage "TM HBFRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCP_z0_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWCP_z0_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCP_z0_Filt() var P: TestPage "TM HBFRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCP_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCP_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCP_z1_New() var P: TestPage "TM HBFRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCP_z1_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCP_z1_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=ten log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCP_z1_Next() var P: TestPage "TM HBFRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCP_z1_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCP_z1_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCP_z1_Filt() var P: TestPage "TM HBFRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWCW_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_z0_New() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_z0_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWCW_z0_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=ten log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_z0_Next() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_z0_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWCW_z0_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_z0_Filt() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCW_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_z1_New() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_z1_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCW_z1_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=ten log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_z1_Next() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_z1_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCW_z1_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_z1_Filt() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWRO_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCWRO_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWRO_z0_New() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWRO_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCWRO_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWRO_z1_New() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWRW_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCWRW_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWRW_z0_New() var P: TestPage "TM HCTCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWRW_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCWRW_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWRW_z1_New() var P: TestPage "TM HCTCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWRO_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCWRO_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWRO_z0_New() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWRO_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCWRO_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWRO_z1_New() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWRW_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCWRW_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWRW_z0_New() var P: TestPage "TM HFBCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWRW_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCWRW_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWRW_z1_New() var P: TestPage "TM HFBCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWRO_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCWRO_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWRO_z0_New() var P: TestPage "TM HXCCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWRO_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCWRO_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWRO_z1_New() var P: TestPage "TM HXCCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWRW_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCWRW_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWRW_z0_New() var P: TestPage "TM HXCCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWRW_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCWRW_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWRW_z1_New() var P: TestPage "TM HXCCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWRO_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCWRO_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWRO_z0_New() var P: TestPage "TM HBFCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWRO_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCWRO_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWRO_z1_New() var P: TestPage "TM HBFCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWRW_z0_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCWRW_z0_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log=lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWRW_z0_New() var P: TestPage "TM HBFCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWRW_z1_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCWRW_z1_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWRW_z1_New() var P: TestPage "TM HBFCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
}