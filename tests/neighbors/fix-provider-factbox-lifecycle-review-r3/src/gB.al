codeunit 50151 "TM B" { Subtype = Test;
 [Test] procedure CTRO_E_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRO_E_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRO_E_First() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRO_E_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRO_E_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRO_E_Last() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRO_E_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRO_E_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRO_E_Next() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRO_E_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRO_E_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRO_E_Prev() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRO_E_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRO_E_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRO_E_GoKey() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRO_E_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRO_E_Find(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRO_E_Find() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRO_E_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRO_E_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRO_E_New() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRO_B_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRO_B_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRO_B_First() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRO_B_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRO_B_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRO_B_Last() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRO_B_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRO_B_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRO_B_Next() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRO_B_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRO_B_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRO_B_Prev() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRO_B_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRO_B_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRO_B_GoKey() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRO_B_GoRec() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRO_B_GoRec(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRO_B_GoRec() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); L.Get('H2', 20); S := Format(P.Lines.GoToRecord(L)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRO_B_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRO_B_Find(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRO_B_Find() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRO_B_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRO_B_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRO_B_New() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRW_E_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRW_E_First(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRW_E_First() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRW_E_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRW_E_Last(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log=lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRW_E_Last() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRW_E_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRW_E_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRW_E_Next() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRW_E_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRW_E_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRW_E_Prev() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRW_E_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRW_E_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRW_E_GoKey() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRW_E_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRW_E_Find(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRW_E_Find() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRW_E_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRW_E_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRW_E_New() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRW_B_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRW_B_First(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRW_B_First() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRW_B_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRW_B_Last(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log=lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRW_B_Last() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRW_B_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRW_B_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRW_B_Next() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRW_B_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRW_B_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRW_B_Prev() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRW_B_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRW_B_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRW_B_GoKey() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRW_B_GoRec() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRW_B_GoRec(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRW_B_GoRec() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); L.Get('H2', 20); S := Format(P.Lines.GoToRecord(L)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRW_B_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRW_B_Find(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRW_B_Find() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRW_B_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRW_B_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRW_B_New() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCP_E_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCP_E_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCP_E_First() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCP_E_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCP_E_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCP_E_Last() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCP_E_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCP_E_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCP_E_Next() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCP_E_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCP_E_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCP_E_Prev() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCP_E_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCP_E_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCP_E_GoKey() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCP_E_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCP_E_Find(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCP_E_Find() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCP_E_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCP_E_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCP_E_New() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCP_B_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCP_B_First(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCP_B_First() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCP_B_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCP_B_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCP_B_Last() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCP_B_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCP_B_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCP_B_Next() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCP_B_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCP_B_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCP_B_Prev() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCP_B_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCP_B_GoKey(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCP_B_GoKey() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCP_B_GoRec() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCP_B_GoRec(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCP_B_GoRec() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); L.Get('H2', 20); S := Format(P.Lines.GoToRecord(L)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCP_B_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCP_B_Find(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCP_B_Find() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCP_B_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCP_B_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCP_B_New() var P: TestPage "TM HCTCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCW_E_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCW_E_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log=lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCW_E_First() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCW_E_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCW_E_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCW_E_Last() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCW_E_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCW_E_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCW_E_Next() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCW_E_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCW_E_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCW_E_Prev() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCW_E_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCW_E_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log=lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCW_E_GoKey() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCW_E_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCW_E_Find(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log=lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCW_E_Find() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCW_E_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCW_E_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCW_E_New() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCW_B_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCW_B_First(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCW_B_First() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCW_B_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCW_B_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCW_B_Last() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCW_B_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCW_B_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCW_B_Next() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCW_B_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCW_B_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCW_B_Prev() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCW_B_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCW_B_GoKey(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCW_B_GoKey() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCW_B_GoRec() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCW_B_GoRec(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCW_B_GoRec() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); L.Get('H2', 20); S := Format(P.Lines.GoToRecord(L)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCW_B_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCW_B_Find(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCW_B_Find() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTCW_B_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTCW_B_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTCW_B_New() var P: TestPage "TM HCTCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRO_E_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRO_E_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRO_E_First() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRO_E_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRO_E_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRO_E_Last() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRO_E_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRO_E_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRO_E_Next() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRO_E_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRO_E_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRO_E_Prev() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRO_E_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRO_E_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRO_E_GoKey() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRO_E_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRO_E_Find(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRO_E_Find() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRO_E_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRO_E_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRO_E_New() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRO_B_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRO_B_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRO_B_First() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRO_B_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRO_B_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRO_B_Last() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRO_B_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRO_B_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRO_B_Next() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRO_B_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRO_B_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRO_B_Prev() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRO_B_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRO_B_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRO_B_GoKey() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRO_B_GoRec() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRO_B_GoRec(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRO_B_GoRec() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); L.Get('H2', 20); S := Format(P.Lines.GoToRecord(L)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRO_B_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRO_B_Find(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRO_B_Find() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRO_B_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRO_B_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRO_B_New() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRW_E_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRW_E_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRW_E_First() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRW_E_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRW_E_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRW_E_Last() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRW_E_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRW_E_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRW_E_Next() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRW_E_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRW_E_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRW_E_Prev() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRW_E_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRW_E_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRW_E_GoKey() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRW_E_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRW_E_Find(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRW_E_Find() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRW_E_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRW_E_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRW_E_New() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRW_B_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRW_B_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRW_B_First() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRW_B_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRW_B_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRW_B_Last() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRW_B_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRW_B_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRW_B_Next() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRW_B_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRW_B_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRW_B_Prev() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRW_B_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRW_B_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRW_B_GoKey() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRW_B_GoRec() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRW_B_GoRec(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRW_B_GoRec() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); L.Get('H2', 20); S := Format(P.Lines.GoToRecord(L)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRW_B_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRW_B_Find(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRW_B_Find() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRW_B_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRW_B_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRW_B_New() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCP_E_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCP_E_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCP_E_First() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCP_E_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCP_E_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCP_E_Last() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCP_E_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCP_E_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCP_E_Next() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCP_E_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCP_E_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCP_E_Prev() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCP_E_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCP_E_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCP_E_GoKey() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCP_E_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCP_E_Find(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCP_E_Find() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCP_E_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCP_E_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCP_E_New() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCP_B_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCP_B_First(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCP_B_First() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCP_B_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCP_B_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCP_B_Last() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCP_B_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCP_B_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCP_B_Next() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCP_B_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCP_B_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCP_B_Prev() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCP_B_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCP_B_GoKey(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCP_B_GoKey() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCP_B_GoRec() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCP_B_GoRec(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCP_B_GoRec() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); L.Get('H2', 20); S := Format(P.Lines.GoToRecord(L)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCP_B_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCP_B_Find(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCP_B_Find() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCP_B_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCP_B_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCP_B_New() var P: TestPage "TM HFBCPRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCW_E_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCW_E_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCW_E_First() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCW_E_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCW_E_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCW_E_Last() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCW_E_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCW_E_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCW_E_Next() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCW_E_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCW_E_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCW_E_Prev() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCW_E_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCW_E_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCW_E_GoKey() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCW_E_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCW_E_Find(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCW_E_Find() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCW_E_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCW_E_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCW_E_New() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCW_B_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCW_B_First(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCW_B_First() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCW_B_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCW_B_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCW_B_Last() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCW_B_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCW_B_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCW_B_Next() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCW_B_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCW_B_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCW_B_Prev() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCW_B_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCW_B_GoKey(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCW_B_GoKey() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCW_B_GoRec() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCW_B_GoRec(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCW_B_GoRec() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); L.Get('H2', 20); S := Format(P.Lines.GoToRecord(L)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCW_B_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCW_B_Find(); S := GetLastErrorText();
  if S <> 'OBS Yes line=20 det=twenty log=lr(20)|dr(twenty;20;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCW_B_Find() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBCW_B_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBCW_B_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBCW_B_New() var P: TestPage "TM HFBCWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRO_E_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRO_E_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRO_E_First() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRO_E_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRO_E_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRO_E_Last() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRO_E_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRO_E_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRO_E_Next() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRO_E_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRO_E_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRO_E_Prev() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRO_E_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRO_E_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRO_E_GoKey() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRO_E_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRO_E_Find(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRO_E_Find() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRO_E_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRO_E_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRO_E_New() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRO_B_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRO_B_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRO_B_First() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRO_B_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRO_B_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRO_B_Last() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRO_B_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRO_B_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRO_B_Next() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRO_B_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRO_B_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRO_B_Prev() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRO_B_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRO_B_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRO_B_GoKey() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRO_B_GoRec() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRO_B_GoRec(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRO_B_GoRec() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); L.Get('H2', 20); S := Format(P.Lines.GoToRecord(L)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRO_B_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRO_B_Find(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRO_B_Find() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRO_B_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRO_B_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRO_B_New() var P: TestPage "TM HXCRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRW_E_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRW_E_First(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRW_E_First() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRW_E_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRW_E_Last(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log=lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRW_E_Last() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRW_E_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRW_E_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRW_E_Next() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRW_E_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRW_E_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRW_E_Prev() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRW_E_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRW_E_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRW_E_GoKey() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRW_E_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRW_E_Find(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRW_E_Find() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRW_E_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRW_E_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRW_E_New() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRW_B_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRW_B_First(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRW_B_First() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRW_B_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRW_B_Last(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log=lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRW_B_Last() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRW_B_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRW_B_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRW_B_Next() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRW_B_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRW_B_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRW_B_Prev() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRW_B_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRW_B_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRW_B_GoKey() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRW_B_GoRec() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRW_B_GoRec(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRW_B_GoRec() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); L.Get('H2', 20); S := Format(P.Lines.GoToRecord(L)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRW_B_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRW_B_Find(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRW_B_Find() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure XCRW_B_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BXCRW_B_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BXCRW_B_New() var P: TestPage "TM HXCRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRO_E_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRO_E_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRO_E_First() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRO_E_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRO_E_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRO_E_Last() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRO_E_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRO_E_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRO_E_Next() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRO_E_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRO_E_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRO_E_Prev() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRO_E_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRO_E_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRO_E_GoKey() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRO_E_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRO_E_Find(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRO_E_Find() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRO_E_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRO_E_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRO_E_New() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRO_B_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRO_B_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRO_B_First() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRO_B_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRO_B_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRO_B_Last() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRO_B_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRO_B_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRO_B_Next() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRO_B_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRO_B_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRO_B_Prev() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRO_B_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRO_B_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRO_B_GoKey() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRO_B_GoRec() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRO_B_GoRec(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRO_B_GoRec() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); L.Get('H2', 20); S := Format(P.Lines.GoToRecord(L)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRO_B_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRO_B_Find(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRO_B_Find() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRO_B_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRO_B_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRO_B_New() var P: TestPage "TM HBFRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRW_E_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRW_E_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRW_E_First() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRW_E_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRW_E_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRW_E_Last() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRW_E_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRW_E_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRW_E_Next() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRW_E_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRW_E_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRW_E_Prev() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRW_E_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRW_E_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRW_E_GoKey() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRW_E_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRW_E_Find(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRW_E_Find() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRW_E_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRW_E_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRW_E_New() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRW_B_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRW_B_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRW_B_First() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRW_B_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRW_B_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRW_B_Last() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRW_B_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRW_B_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRW_B_Next() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRW_B_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRW_B_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRW_B_Prev() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRW_B_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRW_B_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRW_B_GoKey() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.GoToKey('H2', 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRW_B_GoRec() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRW_B_GoRec(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRW_B_GoRec() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); L.Get('H2', 20); S := Format(P.Lines.GoToRecord(L)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRW_B_Find() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRW_B_Find(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRW_B_Find() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); S := Format(P.Lines.FindFirstField(LineNo, 20)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure BFRW_B_New() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BBFRW_B_New(); S := GetLastErrorText();
  if S <> 'OBS  line=0 det=zero log=lnew(0)|lr(0)|dr(zero;0;)| close= H=2 L=H1/10/C10,H2/20/C20, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BBFRW_B_New() var P: TestPage "TM HBFRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); Lib.InsLine(); P.Lines.New(); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
}