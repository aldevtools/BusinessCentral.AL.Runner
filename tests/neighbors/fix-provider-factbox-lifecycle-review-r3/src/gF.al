codeunit 50155 "TM F" { Subtype = Test;
 [Test] procedure FBROCP_DVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCP_DVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCP_DVis() var P: TestPage "TM HFBROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCP_DEd() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCP_DEd(); S := GetLastErrorText();
  if S <> 'OBS No log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCP_DEd() var P: TestPage "TM HFBROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Editable()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCP_DFVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCP_DFVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCP_DFVis() var P: TestPage "TM HFBROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Info.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCP_DVal() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCP_DVal(); S := GetLastErrorText();
  if S <> 'OBS  log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCP_DVal() var P: TestPage "TM HFBROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := P.Detail.Info.Value(); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCP_LVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCP_LVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCP_LVis() var P: TestPage "TM HFBROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Lines.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCP_LVal() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCP_LVal(); S := GetLastErrorText();
  if S <> 'OBS  log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCP_LVal() var P: TestPage "TM HFBROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := P.Lines.LineNo.Value(); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCW_DVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCW_DVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCW_DVis() var P: TestPage "TM HFBROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCW_DEd() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCW_DEd(); S := GetLastErrorText();
  if S <> 'OBS No log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCW_DEd() var P: TestPage "TM HFBROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Editable()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCW_DFVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCW_DFVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCW_DFVis() var P: TestPage "TM HFBROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Info.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCW_DVal() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCW_DVal(); S := GetLastErrorText();
  if S <> 'OBS  log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCW_DVal() var P: TestPage "TM HFBROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := P.Detail.Info.Value(); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCW_LVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCW_LVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCW_LVis() var P: TestPage "TM HFBROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Lines.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBROCW_LVal() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBROCW_LVal(); S := GetLastErrorText();
  if S <> 'OBS  log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBROCW_LVal() var P: TestPage "TM HFBROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := P.Lines.LineNo.Value(); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCP_DVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCP_DVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCP_DVis() var P: TestPage "TM HFBRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCP_DEd() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCP_DEd(); S := GetLastErrorText();
  if S <> 'OBS No log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCP_DEd() var P: TestPage "TM HFBRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Editable()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCP_DFVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCP_DFVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCP_DFVis() var P: TestPage "TM HFBRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Info.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCP_DVal() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCP_DVal(); S := GetLastErrorText();
  if S <> 'OBS  log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCP_DVal() var P: TestPage "TM HFBRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := P.Detail.Info.Value(); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCP_LVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCP_LVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCP_LVis() var P: TestPage "TM HFBRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Lines.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCP_LVal() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCP_LVal(); S := GetLastErrorText();
  if S <> 'OBS  log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCP_LVal() var P: TestPage "TM HFBRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := P.Lines.LineNo.Value(); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_DVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_DVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_DVis() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_DEd() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_DEd(); S := GetLastErrorText();
  if S <> 'OBS No log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_DEd() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Editable()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_DFVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_DFVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_DFVis() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Info.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_DVal() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_DVal(); S := GetLastErrorText();
  if S <> 'OBS  log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_DVal() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := P.Detail.Info.Value(); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_LVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_LVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_LVis() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Lines.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure FBRWCW_LVal() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BFBRWCW_LVal(); S := GetLastErrorText();
  if S <> 'OBS  log= close= H=2 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BFBRWCW_LVal() var P: TestPage "TM HFBRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := P.Lines.LineNo.Value(); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCP_DVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCP_DVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log=h-insrec()|t-ins()|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCP_DVis() var P: TestPage "TM HCTROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCP_DEd() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCP_DEd(); S := GetLastErrorText();
  if S <> 'OBS No log=h-insrec()|t-ins()|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCP_DEd() var P: TestPage "TM HCTROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Editable()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCP_DFVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCP_DFVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log=h-insrec()|t-ins()|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCP_DFVis() var P: TestPage "TM HCTROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Info.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCP_DVal() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCP_DVal(); S := GetLastErrorText();
  if S <> 'OBS  log=h-insrec()|t-ins()|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCP_DVal() var P: TestPage "TM HCTROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := P.Detail.Info.Value(); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCP_LVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCP_LVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log=h-insrec()|t-ins()|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCP_LVis() var P: TestPage "TM HCTROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Lines.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCP_LVal() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCP_LVal(); S := GetLastErrorText();
  if S <> 'OBS  log=h-insrec()|t-ins()|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCP_LVal() var P: TestPage "TM HCTROCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := P.Lines.LineNo.Value(); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCW_DVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCW_DVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log=h-insrec()|t-ins()|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCW_DVis() var P: TestPage "TM HCTROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCW_DEd() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCW_DEd(); S := GetLastErrorText();
  if S <> 'OBS Yes log=h-insrec()|t-ins()|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCW_DEd() var P: TestPage "TM HCTROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Editable()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCW_DFVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCW_DFVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log=h-insrec()|t-ins()|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCW_DFVis() var P: TestPage "TM HCTROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Info.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCW_DVal() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCW_DVal(); S := GetLastErrorText();
  if S <> 'OBS  log=h-insrec()|t-ins()|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCW_DVal() var P: TestPage "TM HCTROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := P.Detail.Info.Value(); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCW_LVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCW_LVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log=h-insrec()|t-ins()|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCW_LVis() var P: TestPage "TM HCTROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Lines.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTROCW_LVal() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTROCW_LVal(); S := GetLastErrorText();
  if S <> 'OBS  log=h-insrec()|t-ins()|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTROCW_LVal() var P: TestPage "TM HCTROCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := P.Lines.LineNo.Value(); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCP_DVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCP_DVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log=h-insrec()|t-ins()|lnew(0)|lr(0)|lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCP_DVis() var P: TestPage "TM HCTRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCP_DEd() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCP_DEd(); S := GetLastErrorText();
  if S <> 'OBS No log=h-insrec()|t-ins()|lnew(0)|lr(0)|lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCP_DEd() var P: TestPage "TM HCTRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Editable()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCP_DFVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCP_DFVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log=h-insrec()|t-ins()|lnew(0)|lr(0)|lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCP_DFVis() var P: TestPage "TM HCTRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Info.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCP_DVal() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCP_DVal(); S := GetLastErrorText();
  if S <> 'OBS zero log=h-insrec()|t-ins()|lnew(0)|lr(0)|lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCP_DVal() var P: TestPage "TM HCTRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := P.Detail.Info.Value(); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCP_LVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCP_LVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log=h-insrec()|t-ins()|lnew(0)|lr(0)|lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCP_LVis() var P: TestPage "TM HCTRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Lines.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCP_LVal() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCP_LVal(); S := GetLastErrorText();
  if S <> 'OBS 0 log=h-insrec()|t-ins()|lnew(0)|lr(0)|lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCP_LVal() var P: TestPage "TM HCTRWCP"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := P.Lines.LineNo.Value(); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_DVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_DVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log=h-insrec()|t-ins()|lnew(0)|lr(0)|lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_DVis() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_DEd() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_DEd(); S := GetLastErrorText();
  if S <> 'OBS Yes log=h-insrec()|t-ins()|lnew(0)|lr(0)|lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_DEd() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Editable()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_DFVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_DFVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log=h-insrec()|t-ins()|lnew(0)|lr(0)|lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_DFVis() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Detail.Info.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_DVal() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_DVal(); S := GetLastErrorText();
  if S <> 'OBS zero log=h-insrec()|t-ins()|lnew(0)|lr(0)|lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_DVal() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := P.Detail.Info.Value(); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_LVis() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_LVis(); S := GetLastErrorText();
  if S <> 'OBS Yes log=h-insrec()|t-ins()|lnew(0)|lr(0)|lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_LVis() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := Format(P.Lines.Visible()); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
 [Test] procedure CTRWCW_LVal() var Lib: Codeunit "TM Lib"; S: Text; begin Lib.Seed(true); asserterror BCTRWCW_LVal(); S := GetLastErrorText();
  if S <> 'OBS 0 log=h-insrec()|t-ins()|lnew(0)|lr(0)|lnew(0)|lr(0)|lnew(0)|lr(0)| close= H=3 L=H1/10/C10, D=1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S); end;
 local procedure BCTRWCW_LVal() var P: TestPage "TM HCTRWCW"; L: Record "TM Line"; Lib: Codeunit "TM Lib"; Lg: Codeunit "TM Log"; S: Text; begin
  P.OpenNew(); Lg.Reset(); S := P.Lines.LineNo.Value(); S += ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump() + Lib.St(); Error('OBS ' + S); end;
}