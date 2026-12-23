codeunit 50156 "TM G" { Subtype = Test;
 [Test] procedure FBRORO_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORO_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORO_First() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORO_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORO_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORO_Last() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORO_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORO_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORO_Next() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORO_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORO_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORO_Prev() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORO_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORO_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORO_GoKey() var P: TestPage "TM HFBRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.GoToKey(2)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORW_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORW_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORW_First() var P: TestPage "TM HFBRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORW_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORW_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORW_Last() var P: TestPage "TM HFBRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORW_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORW_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORW_Next() var P: TestPage "TM HFBRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORW_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORW_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORW_Prev() var P: TestPage "TM HFBRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRORW_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRORW_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRORW_GoKey() var P: TestPage "TM HFBRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.GoToKey(2)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRO_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRO_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRO_First() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRO_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRO_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRO_Last() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRO_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRO_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRO_Next() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRO_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRO_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRO_Prev() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRO_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRO_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRO_GoKey() var P: TestPage "TM HFBRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.GoToKey(2)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_First() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_Last() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_Next() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_Prev() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWRW_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWRW_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWRW_GoKey() var P: TestPage "TM HFBRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.GoToKey(2)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORO_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORO_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORO_First() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORO_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORO_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORO_Last() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORO_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORO_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORO_Next() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORO_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORO_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORO_Prev() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORO_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORO_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORO_GoKey() var P: TestPage "TM HCTRORO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.GoToKey(2)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORW_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORW_First(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORW_First() var P: TestPage "TM HCTRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORW_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORW_Last(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log=dnew(;0;)|dr(;0;)|dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORW_Last() var P: TestPage "TM HCTRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORW_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORW_Next(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORW_Next() var P: TestPage "TM HCTRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORW_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORW_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORW_Prev() var P: TestPage "TM HCTRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRORW_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRORW_GoKey(); S := GetLastErrorText();
  if S <> 'OBS No line= det= log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRORW_GoKey() var P: TestPage "TM HCTRORW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.GoToKey(2)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRO_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRO_First(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRO_First() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRO_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRO_Last(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRO_Last() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRO_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRO_Next(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRO_Next() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRO_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRO_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRO_Prev() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRO_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRO_GoKey(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRO_GoKey() var P: TestPage "TM HCTRWRO"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.GoToKey(2)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_First() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_First(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_First() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.First()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_Last() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_Last(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log=dnew(;0;)|dr(;0;)|dr(zero;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_Last() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Last()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_Next() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_Next(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det= log=dnew(;0;)|dr(;0;)| close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_Next() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Next()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_Prev() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_Prev(); S := GetLastErrorText();
  if S <> 'OBS No line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_Prev() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.Previous()); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWRW_GoKey() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWRW_GoKey(); S := GetLastErrorText();
  if S <> 'OBS Yes line=0 det=zero log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWRW_GoKey() var P: TestPage "TM HCTRWRW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenEdit(); P.GoToKey('H2'); Lg.Reset(); S := Format(P.Detail.GoToKey(2)); S += ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
}