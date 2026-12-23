codeunit 50105 "CH T" { Subtype = Test;
 local procedure Seed(Zero: Boolean)
 var H: Record "CH Head"; L: Record "CH Line"; D: Record "CH Detail"; Lg: Codeunit "CH Log";
 begin
  H.DeleteAll(); L.DeleteAll(); D.DeleteAll();
  H."No." := 'H1'; H.Insert(); H."No." := 'H2'; H.Insert();
  L."Doc No." := 'H1'; L."Line No." := 10; L.Insert();
  D."Entry No." := 1; D."Line Ref" := 10; D.Info := 'ten'; D.Insert();
  if Zero then begin D."Entry No." := 2; D."Line Ref" := 0; D.Info := 'zero'; D.Insert(); end;
  Lg.Reset();
 end;
[Test]
 procedure Card_Test_z0()
 var P: TestPage "CH Card"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(false); P.OpenEdit(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure Card_Test_z1()
 var P: TestPage "CH Card"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(true); P.OpenEdit(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 [HandlerFunctions('H_Card_Run_z0')]
 procedure Card_Run_z0()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(false); H.Get('H2'); Page.Run(Page::"CH Card", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [PageHandler]
 procedure H_Card_Run_z0(var P: TestPage "CH Card")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 [HandlerFunctions('H_Card_Run_z1')]
 procedure Card_Run_z1()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(true); H.Get('H2'); Page.Run(Page::"CH Card", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [PageHandler]
 procedure H_Card_Run_z1(var P: TestPage "CH Card")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 [HandlerFunctions('H_Card_Modal_z0')]
 procedure Card_Modal_z0()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(false); H.Get('H2'); Page.RunModal(Page::"CH Card", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [ModalPageHandler]
 procedure H_Card_Modal_z0(var P: TestPage "CH Card")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 [HandlerFunctions('H_Card_Modal_z1')]
 procedure Card_Modal_z1()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(true); H.Get('H2'); Page.RunModal(Page::"CH Card", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [ModalPageHandler]
 procedure H_Card_Modal_z1(var P: TestPage "CH Card")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 procedure Doc_Test_z0()
 var P: TestPage "CH Doc"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(false); P.OpenEdit(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure Doc_Test_z1()
 var P: TestPage "CH Doc"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(true); P.OpenEdit(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 [HandlerFunctions('H_Doc_Run_z0')]
 procedure Doc_Run_z0()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(false); H.Get('H2'); Page.Run(Page::"CH Doc", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [PageHandler]
 procedure H_Doc_Run_z0(var P: TestPage "CH Doc")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 [HandlerFunctions('H_Doc_Run_z1')]
 procedure Doc_Run_z1()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(true); H.Get('H2'); Page.Run(Page::"CH Doc", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [PageHandler]
 procedure H_Doc_Run_z1(var P: TestPage "CH Doc")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 [HandlerFunctions('H_Doc_Modal_z0')]
 procedure Doc_Modal_z0()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(false); H.Get('H2'); Page.RunModal(Page::"CH Doc", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [ModalPageHandler]
 procedure H_Doc_Modal_z0(var P: TestPage "CH Doc")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 [HandlerFunctions('H_Doc_Modal_z1')]
 procedure Doc_Modal_z1()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(true); H.Get('H2'); Page.RunModal(Page::"CH Doc", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [ModalPageHandler]
 procedure H_Doc_Modal_z1(var P: TestPage "CH Doc")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 procedure LP_Test_z0()
 var P: TestPage "CH LP"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(false); P.OpenEdit(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure LP_Test_z1()
 var P: TestPage "CH LP"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(true); P.OpenEdit(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 [HandlerFunctions('H_LP_Run_z0')]
 procedure LP_Run_z0()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(false); H.Get('H2'); Page.Run(Page::"CH LP", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [PageHandler]
 procedure H_LP_Run_z0(var P: TestPage "CH LP")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 [HandlerFunctions('H_LP_Run_z1')]
 procedure LP_Run_z1()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(true); H.Get('H2'); Page.Run(Page::"CH LP", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [PageHandler]
 procedure H_LP_Run_z1(var P: TestPage "CH LP")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 [HandlerFunctions('H_LP_Modal_z0')]
 procedure LP_Modal_z0()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(false); H.Get('H2'); Page.RunModal(Page::"CH LP", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [ModalPageHandler]
 procedure H_LP_Modal_z0(var P: TestPage "CH LP")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 [HandlerFunctions('H_LP_Modal_z1')]
 procedure LP_Modal_z1()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(true); H.Get('H2'); Page.RunModal(Page::"CH LP", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [ModalPageHandler]
 procedure H_LP_Modal_z1(var P: TestPage "CH LP")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 procedure CardNN_Test_z0()
 var P: TestPage "CH CardNN"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(false); P.OpenEdit(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure CardNN_Test_z1()
 var P: TestPage "CH CardNN"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(true); P.OpenEdit(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 [HandlerFunctions('H_CardNN_Run_z0')]
 procedure CardNN_Run_z0()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(false); H.Get('H2'); Page.Run(Page::"CH CardNN", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [PageHandler]
 procedure H_CardNN_Run_z0(var P: TestPage "CH CardNN")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 [HandlerFunctions('H_CardNN_Run_z1')]
 procedure CardNN_Run_z1()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(true); H.Get('H2'); Page.Run(Page::"CH CardNN", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [PageHandler]
 procedure H_CardNN_Run_z1(var P: TestPage "CH CardNN")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 procedure DocNN_Test_z0()
 var P: TestPage "CH DocNN"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(false); P.OpenEdit(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure DocNN_Test_z1()
 var P: TestPage "CH DocNN"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(true); P.OpenEdit(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure Card_Trap_z0()
 var H: Record "CH Head"; P: TestPage "CH Card"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(false); H.Get('H2'); P.Trap(); Page.Run(Page::"CH Card", H); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure Card_Trap_z1()
 var H: Record "CH Head"; P: TestPage "CH Card"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(true); H.Get('H2'); P.Trap(); Page.Run(Page::"CH Card", H); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure Doc_Trap_z0()
 var H: Record "CH Head"; P: TestPage "CH Doc"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(false); H.Get('H2'); P.Trap(); Page.Run(Page::"CH Doc", H); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure Doc_Trap_z1()
 var H: Record "CH Head"; P: TestPage "CH Doc"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(true); H.Get('H2'); P.Trap(); Page.Run(Page::"CH Doc", H); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure LP_Trap_z0()
 var H: Record "CH Head"; P: TestPage "CH LP"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(false); H.Get('H2'); P.Trap(); Page.Run(Page::"CH LP", H); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure LP_Trap_z1()
 var H: Record "CH Head"; P: TestPage "CH LP"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(true); H.Get('H2'); P.Trap(); Page.Run(Page::"CH LP", H); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure Lst_Test_z0()
 var P: TestPage "CH Lst"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(false); P.OpenEdit(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 [HandlerFunctions('H_Lst_Run_z0')]
 procedure Lst_Run_z0()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(false); H.Get('H2'); Page.Run(Page::"CH Lst", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [PageHandler]
 procedure H_Lst_Run_z0(var P: TestPage "CH Lst")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 procedure WS_Test_z0()
 var P: TestPage "CH WS"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(false); P.OpenEdit(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 [HandlerFunctions('H_WS_Run_z0')]
 procedure WS_Run_z0()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(false); H.Get('H2'); Page.Run(Page::"CH WS", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [PageHandler]
 procedure H_WS_Run_z0(var P: TestPage "CH WS")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 procedure Card_View_z0()
 var P: TestPage "CH Card"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(false); P.OpenView(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure Card_View_z1()
 var P: TestPage "CH Card"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(true); P.OpenView(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure Doc_View_z0()
 var P: TestPage "CH Doc"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(false); P.OpenView(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure Doc_View_z1()
 var P: TestPage "CH Doc"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(true); P.OpenView(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure LP_View_z0()
 var P: TestPage "CH LP"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(false); P.OpenView(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure LP_View_z1()
 var P: TestPage "CH LP"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(true); P.OpenView(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure Lst_View_z0()
 var P: TestPage "CH Lst"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(false); P.OpenView(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure Lst_View_z1()
 var P: TestPage "CH Lst"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(true); P.OpenView(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure WS_View_z0()
 var P: TestPage "CH WS"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(false); P.OpenView(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 procedure WS_View_z1()
 var P: TestPage "CH WS"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(true); P.OpenView(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 [HandlerFunctions('H_Lst_Modal_z0')]
 procedure Lst_Modal_z0()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(false); H.Get('H2'); Page.RunModal(Page::"CH Lst", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [ModalPageHandler]
 procedure H_Lst_Modal_z0(var P: TestPage "CH Lst")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 [HandlerFunctions('H_Lst_Modal_z1')]
 procedure Lst_Modal_z1()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(true); H.Get('H2'); Page.RunModal(Page::"CH Lst", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [ModalPageHandler]
 procedure H_Lst_Modal_z1(var P: TestPage "CH Lst")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 procedure Lst_Test_z1()
 var P: TestPage "CH Lst"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(true); P.OpenEdit(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 [HandlerFunctions('H_Lst_Run_z1')]
 procedure Lst_Run_z1()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(true); H.Get('H2'); Page.Run(Page::"CH Lst", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [PageHandler]
 procedure H_Lst_Run_z1(var P: TestPage "CH Lst")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 [HandlerFunctions('H_WS_Modal_z0')]
 procedure WS_Modal_z0()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(false); H.Get('H2'); Page.RunModal(Page::"CH WS", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [ModalPageHandler]
 procedure H_WS_Modal_z0(var P: TestPage "CH WS")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 [HandlerFunctions('H_WS_Modal_z1')]
 procedure WS_Modal_z1()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(true); H.Get('H2'); Page.RunModal(Page::"CH WS", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [ModalPageHandler]
 procedure H_WS_Modal_z1(var P: TestPage "CH WS")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
[Test]
 procedure WS_Test_z1()
 var P: TestPage "CH WS"; Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin Seed(true); P.OpenEdit(); P.GoToKey('H2'); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.Close(); S += ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H1) | lr(H1,10) | dr(ten;10) | host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
[Test]
 [HandlerFunctions('H_WS_Run_z1')]
 procedure WS_Run_z1()
 var H: Record "CH Head"; Lg: Codeunit "CH Log"; S: Text;
 begin Seed(true); H.Get('H2'); Page.Run(Page::"CH WS", H); S := Lg.Obs() + ' close=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(H1,10) | dr(ten;10) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(H2,0) | lr(H2,0) | dnew(0) | dr(;0) |  close=' then Error('V[%1]', S.TrimEnd()); end;
 [PageHandler]
 procedure H_WS_Run_z1(var P: TestPage "CH WS")
 var Lg: Codeunit "CH Log"; S: Text; F: Boolean;
 begin S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); Lg.SetObs(S); end;
}
