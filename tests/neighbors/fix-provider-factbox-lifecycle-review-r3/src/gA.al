codeunit 50150 "TM A" { Subtype = Test;
 [Test] procedure CTRORO_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRORO_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORO_z0E() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORO_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRORO_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORO_z0V() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORO_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORO_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORO_z1E() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORO_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORO_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORO_z1V() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRORW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORW_z0E() var P: TestPage "TM HCTRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRORW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORW_z0V() var P: TestPage "TM HCTRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORW_z1E() var P: TestPage "TM HCTRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORW_z1V() var P: TestPage "TM HCTRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCP_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTROCP_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCP_z0E() var P: TestPage "TM HCTROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCP_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTROCP_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCP_z0V() var P: TestPage "TM HCTROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCP_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCP_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCP_z1E() var P: TestPage "TM HCTROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCP_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCP_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCP_z1V() var P: TestPage "TM HCTROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTROCW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCW_z0E() var P: TestPage "TM HCTROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTROCW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCW_z0V() var P: TestPage "TM HCTROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCW_z1E() var P: TestPage "TM HCTROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCW_z1V() var P: TestPage "TM HCTROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRO_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWRO_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRO_z0E() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRO_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWRO_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRO_z0V() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRO_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRO_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRO_z1E() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRO_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRO_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRO_z1V() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWRW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_z0E() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWRW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_z0V() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_z1E() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_z1V() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCP_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWCP_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCP_z0E() var P: TestPage "TM HCTRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCP_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWCP_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCP_z0V() var P: TestPage "TM HCTRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCP_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCP_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCP_z1E() var P: TestPage "TM HCTRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCP_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCP_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCP_z1V() var P: TestPage "TM HCTRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWCW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_z0E() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTRWCW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_z0V() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_z1E() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_z1V() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPRO_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCPRO_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPRO_z0E() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPRO_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCPRO_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPRO_z0V() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPRO_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCPRO_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPRO_z1E() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPRO_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCPRO_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPRO_z1V() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPRW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCPRW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPRW_z0E() var P: TestPage "TM HCTCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPRW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCPRW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPRW_z0V() var P: TestPage "TM HCTCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPRW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCPRW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPRW_z1E() var P: TestPage "TM HCTCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPRW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCPRW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPRW_z1V() var P: TestPage "TM HCTCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPCP_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCPCP_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPCP_z0E() var P: TestPage "TM HCTCPCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPCP_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCPCP_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPCP_z0V() var P: TestPage "TM HCTCPCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPCP_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCPCP_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPCP_z1E() var P: TestPage "TM HCTCPCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPCP_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCPCP_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPCP_z1V() var P: TestPage "TM HCTCPCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPCW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCPCW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPCW_z0E() var P: TestPage "TM HCTCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPCW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCPCW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPCW_z0V() var P: TestPage "TM HCTCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPCW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCPCW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPCW_z1E() var P: TestPage "TM HCTCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCPCW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCPCW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCPCW_z1V() var P: TestPage "TM HCTCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWRO_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCWRO_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWRO_z0E() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWRO_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCWRO_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWRO_z0V() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWRO_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCWRO_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWRO_z1E() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWRO_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCWRO_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWRO_z1V() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWRW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCWRW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWRW_z0E() var P: TestPage "TM HCTCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWRW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCWRW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWRW_z0V() var P: TestPage "TM HCTCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWRW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCWRW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWRW_z1E() var P: TestPage "TM HCTCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWRW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCWRW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWRW_z1V() var P: TestPage "TM HCTCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWCP_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCWCP_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWCP_z0E() var P: TestPage "TM HCTCWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWCP_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCWCP_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWCP_z0V() var P: TestPage "TM HCTCWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWCP_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCWCP_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWCP_z1E() var P: TestPage "TM HCTCWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWCP_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCWCP_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWCP_z1V() var P: TestPage "TM HCTCWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWCW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCWCW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWCW_z0E() var P: TestPage "TM HCTCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWCW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BCTCWCW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWCW_z0V() var P: TestPage "TM HCTCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWCW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCWCW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWCW_z1E() var P: TestPage "TM HCTCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCWCW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCWCW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCWCW_z1V() var P: TestPage "TM HCTCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORO_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRORO_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORO_z0E() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORO_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRORO_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORO_z0V() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORO_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORO_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORO_z1E() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORO_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORO_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORO_z1V() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRORW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORW_z0E() var P: TestPage "TM HFBRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRORW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORW_z0V() var P: TestPage "TM HFBRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORW_z1E() var P: TestPage "TM HFBRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORW_z1V() var P: TestPage "TM HFBRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCP_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBROCP_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCP_z0E() var P: TestPage "TM HFBROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCP_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBROCP_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCP_z0V() var P: TestPage "TM HFBROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCP_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCP_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCP_z1E() var P: TestPage "TM HFBROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCP_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCP_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCP_z1V() var P: TestPage "TM HFBROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBROCW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCW_z0E() var P: TestPage "TM HFBROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBROCW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCW_z0V() var P: TestPage "TM HFBROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCW_z1E() var P: TestPage "TM HFBROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCW_z1V() var P: TestPage "TM HFBROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRO_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWRO_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRO_z0E() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRO_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWRO_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRO_z0V() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRO_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRO_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRO_z1E() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRO_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRO_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRO_z1V() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWRW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_z0E() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWRW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_z0V() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_z1E() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_z1V() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCP_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWCP_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCP_z0E() var P: TestPage "TM HFBRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCP_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWCP_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCP_z0V() var P: TestPage "TM HFBRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCP_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCP_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCP_z1E() var P: TestPage "TM HFBRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCP_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCP_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCP_z1V() var P: TestPage "TM HFBRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWCW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_z0E() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBRWCW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_z0V() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_z1E() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_z1V() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPRO_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCPRO_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPRO_z0E() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPRO_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCPRO_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPRO_z0V() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPRO_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCPRO_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPRO_z1E() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPRO_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCPRO_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPRO_z1V() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPRW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCPRW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPRW_z0E() var P: TestPage "TM HFBCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPRW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCPRW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPRW_z0V() var P: TestPage "TM HFBCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPRW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCPRW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPRW_z1E() var P: TestPage "TM HFBCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPRW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCPRW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPRW_z1V() var P: TestPage "TM HFBCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPCP_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCPCP_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPCP_z0E() var P: TestPage "TM HFBCPCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPCP_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCPCP_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPCP_z0V() var P: TestPage "TM HFBCPCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPCP_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCPCP_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPCP_z1E() var P: TestPage "TM HFBCPCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPCP_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCPCP_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPCP_z1V() var P: TestPage "TM HFBCPCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPCW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCPCW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPCW_z0E() var P: TestPage "TM HFBCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPCW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCPCW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPCW_z0V() var P: TestPage "TM HFBCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPCW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCPCW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPCW_z1E() var P: TestPage "TM HFBCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCPCW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCPCW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCPCW_z1V() var P: TestPage "TM HFBCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWRO_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCWRO_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWRO_z0E() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWRO_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCWRO_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWRO_z0V() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWRO_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCWRO_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWRO_z1E() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWRO_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCWRO_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWRO_z1V() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWRW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCWRW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWRW_z0E() var P: TestPage "TM HFBCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWRW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCWRW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWRW_z0V() var P: TestPage "TM HFBCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWRW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCWRW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWRW_z1E() var P: TestPage "TM HFBCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWRW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCWRW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWRW_z1V() var P: TestPage "TM HFBCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWCP_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCWCP_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWCP_z0E() var P: TestPage "TM HFBCWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWCP_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCWCP_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWCP_z0V() var P: TestPage "TM HFBCWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWCP_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCWCP_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWCP_z1E() var P: TestPage "TM HFBCWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWCP_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCWCP_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWCP_z1V() var P: TestPage "TM HFBCWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWCW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCWCW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWCW_z0E() var P: TestPage "TM HFBCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWCW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BFBCWCW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWCW_z0V() var P: TestPage "TM HFBCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWCW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCWCW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWCW_z1E() var P: TestPage "TM HFBCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCWCW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCWCW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCWCW_z1V() var P: TestPage "TM HFBCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRORO_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRORO_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRORO_z0E() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRORO_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRORO_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRORO_z0V() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRORO_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRORO_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRORO_z1E() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRORO_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRORO_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRORO_z1V() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRORW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRORW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRORW_z0E() var P: TestPage "TM HXCRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRORW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRORW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRORW_z0V() var P: TestPage "TM HXCRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRORW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRORW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRORW_z1E() var P: TestPage "TM HXCRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRORW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRORW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRORW_z1V() var P: TestPage "TM HXCRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCROCP_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCROCP_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCROCP_z0E() var P: TestPage "TM HXCROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCROCP_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCROCP_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCROCP_z0V() var P: TestPage "TM HXCROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCROCP_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCROCP_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCROCP_z1E() var P: TestPage "TM HXCROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCROCP_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCROCP_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCROCP_z1V() var P: TestPage "TM HXCROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCROCW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCROCW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCROCW_z0E() var P: TestPage "TM HXCROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCROCW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCROCW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCROCW_z0V() var P: TestPage "TM HXCROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCROCW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCROCW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCROCW_z1E() var P: TestPage "TM HXCROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCROCW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCROCW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCROCW_z1V() var P: TestPage "TM HXCROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRO_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWRO_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRO_z0E() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRO_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWRO_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRO_z0V() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRO_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRO_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRO_z1E() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRO_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRO_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRO_z1V() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWRW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_z0E() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWRW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_z0V() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_z1E() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWRW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWRW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWRW_z1V() var P: TestPage "TM HXCRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCP_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWCP_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCP_z0E() var P: TestPage "TM HXCRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCP_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWCP_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCP_z0V() var P: TestPage "TM HXCRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCP_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCP_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCP_z1E() var P: TestPage "TM HXCRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCP_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCP_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCP_z1V() var P: TestPage "TM HXCRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWCW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_z0E() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCRWCW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_z0V() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_z1E() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRWCW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRWCW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRWCW_z1V() var P: TestPage "TM HXCRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPRO_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCPRO_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPRO_z0E() var P: TestPage "TM HXCCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPRO_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCPRO_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPRO_z0V() var P: TestPage "TM HXCCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPRO_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCPRO_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPRO_z1E() var P: TestPage "TM HXCCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPRO_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCPRO_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPRO_z1V() var P: TestPage "TM HXCCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPRW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCPRW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPRW_z0E() var P: TestPage "TM HXCCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPRW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCPRW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPRW_z0V() var P: TestPage "TM HXCCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPRW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCPRW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPRW_z1E() var P: TestPage "TM HXCCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPRW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCPRW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPRW_z1V() var P: TestPage "TM HXCCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPCP_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCPCP_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPCP_z0E() var P: TestPage "TM HXCCPCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPCP_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCPCP_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPCP_z0V() var P: TestPage "TM HXCCPCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPCP_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCPCP_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPCP_z1E() var P: TestPage "TM HXCCPCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPCP_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCPCP_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPCP_z1V() var P: TestPage "TM HXCCPCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPCW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCPCW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPCW_z0E() var P: TestPage "TM HXCCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPCW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCPCW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPCW_z0V() var P: TestPage "TM HXCCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPCW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCPCW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPCW_z1E() var P: TestPage "TM HXCCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCPCW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCPCW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCPCW_z1V() var P: TestPage "TM HXCCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWRO_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCWRO_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWRO_z0E() var P: TestPage "TM HXCCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWRO_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCWRO_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWRO_z0V() var P: TestPage "TM HXCCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWRO_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCWRO_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWRO_z1E() var P: TestPage "TM HXCCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWRO_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCWRO_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWRO_z1V() var P: TestPage "TM HXCCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWRW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCWRW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWRW_z0E() var P: TestPage "TM HXCCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWRW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCWRW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWRW_z0V() var P: TestPage "TM HXCCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWRW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCWRW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWRW_z1E() var P: TestPage "TM HXCCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWRW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCWRW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWRW_z1V() var P: TestPage "TM HXCCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWCP_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCWCP_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWCP_z0E() var P: TestPage "TM HXCCWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWCP_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCWCP_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWCP_z0V() var P: TestPage "TM HXCCWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWCP_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCWCP_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWCP_z1E() var P: TestPage "TM HXCCWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWCP_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCWCP_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWCP_z1V() var P: TestPage "TM HXCCWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWCW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCWCW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWCW_z0E() var P: TestPage "TM HXCCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWCW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BXCCWCW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWCW_z0V() var P: TestPage "TM HXCCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWCW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCWCW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWCW_z1E() var P: TestPage "TM HXCCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCCWCW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCCWCW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCCWCW_z1V() var P: TestPage "TM HXCCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRORO_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRORO_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRORO_z0E() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRORO_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRORO_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRORO_z0V() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRORO_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRORO_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRORO_z1E() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRORO_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRORO_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRORO_z1V() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRORW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRORW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRORW_z0E() var P: TestPage "TM HBFRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRORW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRORW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRORW_z0V() var P: TestPage "TM HBFRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRORW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRORW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRORW_z1E() var P: TestPage "TM HBFRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRORW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRORW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRORW_z1V() var P: TestPage "TM HBFRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFROCP_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFROCP_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFROCP_z0E() var P: TestPage "TM HBFROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFROCP_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFROCP_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFROCP_z0V() var P: TestPage "TM HBFROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFROCP_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFROCP_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFROCP_z1E() var P: TestPage "TM HBFROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFROCP_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFROCP_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFROCP_z1V() var P: TestPage "TM HBFROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFROCW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFROCW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFROCW_z0E() var P: TestPage "TM HBFROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFROCW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFROCW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFROCW_z0V() var P: TestPage "TM HBFROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFROCW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFROCW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFROCW_z1E() var P: TestPage "TM HBFROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFROCW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFROCW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFROCW_z1V() var P: TestPage "TM HBFROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRO_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWRO_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRO_z0E() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRO_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWRO_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRO_z0V() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRO_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRO_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRO_z1E() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRO_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRO_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRO_z1V() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWRW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_z0E() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWRW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_z0V() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_z1E() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWRW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWRW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWRW_z1V() var P: TestPage "TM HBFRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCP_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWCP_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCP_z0E() var P: TestPage "TM HBFRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCP_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWCP_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCP_z0V() var P: TestPage "TM HBFRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCP_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCP_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCP_z1E() var P: TestPage "TM HBFRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCP_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCP_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCP_z1V() var P: TestPage "TM HBFRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWCW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_z0E() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFRWCW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_z0V() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_z1E() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRWCW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRWCW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRWCW_z1V() var P: TestPage "TM HBFRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPRO_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCPRO_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPRO_z0E() var P: TestPage "TM HBFCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPRO_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCPRO_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPRO_z0V() var P: TestPage "TM HBFCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPRO_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCPRO_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPRO_z1E() var P: TestPage "TM HBFCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPRO_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCPRO_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPRO_z1V() var P: TestPage "TM HBFCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPRW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCPRW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPRW_z0E() var P: TestPage "TM HBFCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPRW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCPRW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPRW_z0V() var P: TestPage "TM HBFCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPRW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCPRW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPRW_z1E() var P: TestPage "TM HBFCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPRW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCPRW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPRW_z1V() var P: TestPage "TM HBFCPRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPCP_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCPCP_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPCP_z0E() var P: TestPage "TM HBFCPCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPCP_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCPCP_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPCP_z0V() var P: TestPage "TM HBFCPCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPCP_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCPCP_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPCP_z1E() var P: TestPage "TM HBFCPCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPCP_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCPCP_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPCP_z1V() var P: TestPage "TM HBFCPCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPCW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCPCW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPCW_z0E() var P: TestPage "TM HBFCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPCW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCPCW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPCW_z0V() var P: TestPage "TM HBFCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPCW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCPCW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPCW_z1E() var P: TestPage "TM HBFCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCPCW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCPCW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCPCW_z1V() var P: TestPage "TM HBFCPCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWRO_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCWRO_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWRO_z0E() var P: TestPage "TM HBFCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWRO_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCWRO_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWRO_z0V() var P: TestPage "TM HBFCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWRO_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCWRO_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWRO_z1E() var P: TestPage "TM HBFCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWRO_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCWRO_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWRO_z1V() var P: TestPage "TM HBFCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWRW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCWRW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWRW_z0E() var P: TestPage "TM HBFCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWRW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCWRW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWRW_z0V() var P: TestPage "TM HBFCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWRW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCWRW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWRW_z1E() var P: TestPage "TM HBFCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWRW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCWRW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWRW_z1V() var P: TestPage "TM HBFCWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWCP_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCWCP_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWCP_z0E() var P: TestPage "TM HBFCWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWCP_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCWCP_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWCP_z0V() var P: TestPage "TM HBFCWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWCP_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCWCP_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWCP_z1E() var P: TestPage "TM HBFCWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWCP_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCWCP_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWCP_z1V() var P: TestPage "TM HBFCWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWCW_z0E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCWCW_z0E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWCW_z0E() var P: TestPage "TM HBFCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWCW_z0V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(false); asserterror BBFCWCW_z0V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWCW_z0V() var P: TestPage "TM HBFCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWCW_z1E() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCWCW_z1E(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWCW_z1E() var P: TestPage "TM HBFCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFCWCW_z1V() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFCWCW_z1V(); S := GetLastErrorText();
  if S <> 'OBS  line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFCWCW_z1V() var P: TestPage "TM HBFCWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenView(); P.GoToKey('H2'); Lg.Reset(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
}