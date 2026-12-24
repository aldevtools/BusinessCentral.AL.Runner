codeunit 50153 "TM D" { Subtype = Test;
 [Test] procedure CTRWRW_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=d-mod(x;10;)|lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_New() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=d-mod(x;10;)|lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_Next() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=d-mod(x;10;)|lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_Filt() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=d-mod(x;10;)|lnew(0)|lr(0)|dr(zero;0;)| close=l-ins(0)| H=2 L=H1/0/N,H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_NewSet() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.New(); P.Lines.LineCode.SetValue('N'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_HostGo() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_HostGo(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=hr(H1)|hr(H2)|lnew(0)|lr(0)|lnew(0)|lr(0)|lnew(0)|lr(0)|d-mod(x;10;)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_HostGo() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.GoToKey('H2')); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORW_HostGo() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORW_HostGo(); S := GetLastErrorText();
  if S <> 'OBS Yes line= det= log=hr(H1)|hr(H2)|lnew(0)|lr(0)|d-mod(x;10;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORW_HostGo() var P: TestPage "TM HCTRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.GoToKey('H2')); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=d-mod(x;10;)|lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_New() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=d-mod(x;10;)|lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_Next() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=d-mod(x;10;)|lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_Filt() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=d-mod(x;10;)|lnew(0)|lr(0)|dr(zero;0;)| close=l-ins(0)| H=2 L=H1/0/N,H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_NewSet() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.New(); P.Lines.LineCode.SetValue('N'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_HostGo() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_HostGo(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=hr(H1)|hr(H2)|lnew(0)|lr(0)|lnew(0)|lr(0)|lnew(0)|lr(0)|d-mod(x;10;)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_HostGo() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.GoToKey('H2')); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCW_HostGo() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCW_HostGo(); S := GetLastErrorText();
  if S <> 'OBS Yes line= det= log=hr(H1)|hr(H2)|lnew(0)|lr(0)|d-mod(x;10;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCW_HostGo() var P: TestPage "TM HCTROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.GoToKey('H2')); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_New() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=x log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_Next() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_Filt() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_NewSet() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.New(); P.Lines.LineCode.SetValue('N'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_HostGo() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_HostGo(); S := GetLastErrorText();
  if S <> 'OBS Yes line= det= log=hr(H1)|hr(H2)|lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_HostGo() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.GoToKey('H2')); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORW_HostGo() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORW_HostGo(); S := GetLastErrorText();
  if S <> 'OBS Yes line= det= log=hr(H1)|hr(H2)|lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORW_HostGo() var P: TestPage "TM HFBRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.GoToKey('H2')); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_New() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=x log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_Next() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_Filt() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_NewSet() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.New(); P.Lines.LineCode.SetValue('N'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_HostGo() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_HostGo(); S := GetLastErrorText();
  if S <> 'OBS Yes line= det= log=hr(H1)|hr(H2)|lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_HostGo() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.GoToKey('H2')); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCW_HostGo() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCW_HostGo(); S := GetLastErrorText();
  if S <> 'OBS Yes line= det= log=hr(H1)|hr(H2)|lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCW_HostGo() var P: TestPage "TM HFBROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.GoToKey('H2')); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRW_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=d-mod(x;10;)|lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_New() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRW_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=d-mod(x;10;)|lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_Next() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRW_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=d-mod(x;10;)|lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_Filt() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRW_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=d-mod(x;10;)|lnew(0)|lr(0)|dr(zero;0;)| close=l-ins(0)| H=2 L=H1/0/N,H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_NewSet() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.New(); P.Lines.LineCode.SetValue('N'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_HostGo() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRW_HostGo(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=hr(H1)|hr(H2)|lnew(0)|lr(0)|lnew(0)|lr(0)|lnew(0)|lr(0)|d-mod(x;10;)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_HostGo() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.GoToKey('H2')); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRORW_HostGo() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRORW_HostGo(); S := GetLastErrorText();
  if S <> 'OBS Yes line= det= log=hr(H1)|hr(H2)|lnew(0)|lr(0)|d-mod(x;10;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRORW_HostGo() var P: TestPage "TM HXCRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.GoToKey('H2')); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCW_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=d-mod(x;10;)|lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_New() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCW_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=d-mod(x;10;)|lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_Next() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCW_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line=99 det= log=d-mod(x;10;)|lnew(99)|lr(99)|lnew(99)|lr(99)|lnew(99)|lr(99)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_Filt() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCW_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=d-mod(x;10;)|lnew(0)|lr(0)|dr(zero;0;)| close=l-ins(0)| H=2 L=H1/0/N,H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_NewSet() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.New(); P.Lines.LineCode.SetValue('N'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_HostGo() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCW_HostGo(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=hr(H1)|hr(H2)|lnew(0)|lr(0)|lnew(0)|lr(0)|lnew(0)|lr(0)|d-mod(x;10;)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_HostGo() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.GoToKey('H2')); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCROCW_HostGo() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCROCW_HostGo(); S := GetLastErrorText();
  if S <> 'OBS Yes line= det= log=hr(H1)|hr(H2)|lnew(0)|lr(0)|d-mod(x;10;)|dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/x,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCROCW_HostGo() var P: TestPage "TM HXCROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.GoToKey('H2')); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRW_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_New() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRW_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=x log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_Next() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRW_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_Filt() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRW_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_NewSet() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.New(); P.Lines.LineCode.SetValue('N'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_HostGo() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRW_HostGo(); S := GetLastErrorText();
  if S <> 'OBS Yes line= det= log=hr(H1)|hr(H2)|lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_HostGo() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.GoToKey('H2')); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRORW_HostGo() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRORW_HostGo(); S := GetLastErrorText();
  if S <> 'OBS Yes line= det= log=hr(H1)|hr(H2)|lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRORW_HostGo() var P: TestPage "TM HBFRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.GoToKey('H2')); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCW_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_New() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCW_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=10 det=x log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_Next() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_Filt() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCW_Filt(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log=lnew(99)|lr(99)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_Filt() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.Filter.SetFilter("Line No.", '99'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCW_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_NewSet() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); P.Lines.New(); P.Lines.LineCode.SetValue('N'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_HostGo() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCW_HostGo(); S := GetLastErrorText();
  if S <> 'OBS Yes line= det= log=hr(H1)|hr(H2)|lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_HostGo() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.GoToKey('H2')); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFROCW_HostGo() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFROCW_HostGo(); S := GetLastErrorText();
  if S <> 'OBS Yes line= det= log=hr(H1)|hr(H2)|lnew(0)|lr(0)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFROCW_HostGo() var P: TestPage "TM HBFROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H1'); P.Detail.Info.SetValue('x'); Lg.Reset(); S := Format(P.GoToKey('H2')); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
}