codeunit 50154 "TM E" { Subtype = Test;
 [Test] procedure CTRORW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRORW_z0_Set(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORW_z0_Set() var P: TestPage "TM HCTRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRORW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORW_z0_NewSet() var P: TestPage "TM HCTRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORW_z1_Set(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORW_z1_Set() var P: TestPage "TM HCTRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORW_z1_NewSet() var P: TestPage "TM HCTRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTROCW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BCTROCW_z0_Set() var P: TestPage "TM HCTROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTROCW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCW_z0_NewSet() var P: TestPage "TM HCTROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BCTROCW_z1_Set() var P: TestPage "TM HCTROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCW_z1_NewSet() var P: TestPage "TM HCTROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWRW_z0_Set(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_z0_Set() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWRW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_z0_NewSet() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_z1_Set(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=d-mod(x;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/x,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_z1_Set() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_z1_NewSet() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWCW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_z0_Set() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWCW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_z0_NewSet() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_z1_Set(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=d-mod(x;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/x,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_z1_Set() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_z1_NewSet() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPRW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCPRW_z0_Set(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPRW_z0_Set() var P: TestPage "TM HCTCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPRW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCPRW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPRW_z0_NewSet() var P: TestPage "TM HCTCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPRW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCPRW_z1_Set(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPRW_z1_Set() var P: TestPage "TM HCTCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPRW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCPRW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPRW_z1_NewSet() var P: TestPage "TM HCTCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPCW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCPCW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BCTCPCW_z0_Set() var P: TestPage "TM HCTCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPCW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCPCW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPCW_z0_NewSet() var P: TestPage "TM HCTCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPCW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCPCW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BCTCPCW_z1_Set() var P: TestPage "TM HCTCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPCW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCPCW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPCW_z1_NewSet() var P: TestPage "TM HCTCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWRW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCWRW_z0_Set(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWRW_z0_Set() var P: TestPage "TM HCTCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWRW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCWRW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWRW_z0_NewSet() var P: TestPage "TM HCTCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWRW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCWRW_z1_Set(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWRW_z1_Set() var P: TestPage "TM HCTCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWRW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCWRW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWRW_z1_NewSet() var P: TestPage "TM HCTCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWCW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCWCW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BCTCWCW_z0_Set() var P: TestPage "TM HCTCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWCW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCWCW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWCW_z0_NewSet() var P: TestPage "TM HCTCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWCW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCWCW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BCTCWCW_z1_Set() var P: TestPage "TM HCTCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWCW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCWCW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWCW_z1_NewSet() var P: TestPage "TM HCTCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRORW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BFBRORW_z0_Set() var P: TestPage "TM HFBRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRORW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORW_z0_NewSet() var P: TestPage "TM HFBRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BFBRORW_z1_Set() var P: TestPage "TM HFBRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORW_z1_NewSet() var P: TestPage "TM HFBRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBROCW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BFBROCW_z0_Set() var P: TestPage "TM HFBROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBROCW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCW_z0_NewSet() var P: TestPage "TM HFBROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BFBROCW_z1_Set() var P: TestPage "TM HFBROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCW_z1_NewSet() var P: TestPage "TM HFBROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWRW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_z0_Set() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWRW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_z0_NewSet() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_z1_Set() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_z1_NewSet() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWCW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_z0_Set() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWCW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_z0_NewSet() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_z1_Set() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_z1_NewSet() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPRW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCPRW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BFBCPRW_z0_Set() var P: TestPage "TM HFBCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPRW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCPRW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPRW_z0_NewSet() var P: TestPage "TM HFBCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPRW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCPRW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BFBCPRW_z1_Set() var P: TestPage "TM HFBCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPRW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCPRW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPRW_z1_NewSet() var P: TestPage "TM HFBCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPCW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCPCW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BFBCPCW_z0_Set() var P: TestPage "TM HFBCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPCW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCPCW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPCW_z0_NewSet() var P: TestPage "TM HFBCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPCW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCPCW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BFBCPCW_z1_Set() var P: TestPage "TM HFBCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPCW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCPCW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPCW_z1_NewSet() var P: TestPage "TM HFBCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWRW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCWRW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BFBCWRW_z0_Set() var P: TestPage "TM HFBCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWRW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCWRW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWRW_z0_NewSet() var P: TestPage "TM HFBCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWRW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCWRW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BFBCWRW_z1_Set() var P: TestPage "TM HFBCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWRW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCWRW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWRW_z1_NewSet() var P: TestPage "TM HFBCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWCW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCWCW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BFBCWCW_z0_Set() var P: TestPage "TM HFBCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWCW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCWCW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWCW_z0_NewSet() var P: TestPage "TM HFBCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWCW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCWCW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BFBCWCW_z1_Set() var P: TestPage "TM HFBCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWCW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCWCW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWCW_z1_NewSet() var P: TestPage "TM HFBCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRORW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRORW_z0_Set(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRORW_z0_Set() var P: TestPage "TM HXCRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRORW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRORW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRORW_z0_NewSet() var P: TestPage "TM HXCRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRORW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRORW_z1_Set(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRORW_z1_Set() var P: TestPage "TM HXCRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRORW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRORW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRORW_z1_NewSet() var P: TestPage "TM HXCRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCROCW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCROCW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BXCROCW_z0_Set() var P: TestPage "TM HXCROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCROCW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCROCW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCROCW_z0_NewSet() var P: TestPage "TM HXCROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCROCW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCROCW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BXCROCW_z1_Set() var P: TestPage "TM HXCROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCROCW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCROCW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCROCW_z1_NewSet() var P: TestPage "TM HXCROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWRW_z0_Set(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_z0_Set() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWRW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_z0_NewSet() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRW_z1_Set(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=d-mod(x;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/x,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_z1_Set() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_z1_NewSet() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWCW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_z0_Set() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWCW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_z0_NewSet() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCW_z1_Set(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=d-mod(x;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/x,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_z1_Set() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_z1_NewSet() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPRW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCPRW_z0_Set(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPRW_z0_Set() var P: TestPage "TM HXCCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPRW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCPRW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPRW_z0_NewSet() var P: TestPage "TM HXCCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPRW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCPRW_z1_Set(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPRW_z1_Set() var P: TestPage "TM HXCCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPRW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCPRW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPRW_z1_NewSet() var P: TestPage "TM HXCCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPCW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCPCW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BXCCPCW_z0_Set() var P: TestPage "TM HXCCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPCW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCPCW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPCW_z0_NewSet() var P: TestPage "TM HXCCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPCW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCPCW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BXCCPCW_z1_Set() var P: TestPage "TM HXCCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPCW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCPCW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPCW_z1_NewSet() var P: TestPage "TM HXCCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWRW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCWRW_z0_Set(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWRW_z0_Set() var P: TestPage "TM HXCCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWRW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCWRW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWRW_z0_NewSet() var P: TestPage "TM HXCCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWRW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCWRW_z1_Set(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWRW_z1_Set() var P: TestPage "TM HXCCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWRW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCWRW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWRW_z1_NewSet() var P: TestPage "TM HXCCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWCW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCWCW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BXCCWCW_z0_Set() var P: TestPage "TM HXCCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWCW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCWCW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWCW_z0_NewSet() var P: TestPage "TM HXCCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWCW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCWCW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BXCCWCW_z1_Set() var P: TestPage "TM HXCCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWCW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCWCW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)|d-ins(x;0;)| close= H=2 L=H1/10/C10, D=0/0/x,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWCW_z1_NewSet() var P: TestPage "TM HXCCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRORW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRORW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BBFRORW_z0_Set() var P: TestPage "TM HBFRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRORW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRORW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRORW_z0_NewSet() var P: TestPage "TM HBFRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRORW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRORW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BBFRORW_z1_Set() var P: TestPage "TM HBFRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRORW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRORW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRORW_z1_NewSet() var P: TestPage "TM HBFRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFROCW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFROCW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BBFROCW_z0_Set() var P: TestPage "TM HBFROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFROCW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFROCW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFROCW_z0_NewSet() var P: TestPage "TM HBFROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFROCW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFROCW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BBFROCW_z1_Set() var P: TestPage "TM HBFROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFROCW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFROCW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFROCW_z1_NewSet() var P: TestPage "TM HBFROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWRW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_z0_Set() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWRW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_z0_NewSet() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_z1_Set() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_z1_NewSet() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWCW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_z0_Set() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWCW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_z0_NewSet() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_z1_Set() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_z1_NewSet() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPRW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCPRW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BBFCPRW_z0_Set() var P: TestPage "TM HBFCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPRW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCPRW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPRW_z0_NewSet() var P: TestPage "TM HBFCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPRW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCPRW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BBFCPRW_z1_Set() var P: TestPage "TM HBFCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPRW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCPRW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPRW_z1_NewSet() var P: TestPage "TM HBFCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPCW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCPCW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BBFCPCW_z0_Set() var P: TestPage "TM HBFCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPCW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCPCW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPCW_z0_NewSet() var P: TestPage "TM HBFCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPCW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCPCW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BBFCPCW_z1_Set() var P: TestPage "TM HBFCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPCW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCPCW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPCW_z1_NewSet() var P: TestPage "TM HBFCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWRW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCWRW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BBFCWRW_z0_Set() var P: TestPage "TM HBFCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWRW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCWRW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWRW_z0_NewSet() var P: TestPage "TM HBFCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWRW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCWRW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BBFCWRW_z1_Set() var P: TestPage "TM HBFCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWRW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCWRW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWRW_z1_NewSet() var P: TestPage "TM HBFCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWCW_z0_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCWCW_z0_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BBFCWCW_z0_Set() var P: TestPage "TM HBFCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWCW_z0_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCWCW_z0_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWCW_z0_NewSet() var P: TestPage "TM HBFCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWCW_z1_Set() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCWCW_z1_Set(); S := GetLastErrorText();
  if S <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', S); end;
 local procedure BBFCWCW_z1_Set() var P: TestPage "TM HBFCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWCW_z1_NewSet() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCWCW_z1_NewSet(); S := GetLastErrorText();
  if S <> 'OBS  line= det=x log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWCW_z1_NewSet() var P: TestPage "TM HBFCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Detail.New(); P.Detail.Info.SetValue('x'); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
}