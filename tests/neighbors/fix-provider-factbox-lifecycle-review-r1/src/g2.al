codeunit 50102 "TK G2" { Subtype = Test;

 local procedure Seed(Zero: Boolean; BlankLine: Boolean; H0: Boolean)
 var H: Record "TK Head"; L: Record "TK Line"; D: Record "TK Detail"; Lg: Codeunit "TK Log";
 begin
  H.DeleteAll(); L.DeleteAll(); D.DeleteAll();
  if H0 then begin H."No." := 'H0'; H.Insert(); end;
  H."No." := 'H1'; H.Insert(); H."No." := 'H2'; H.Insert();
  L."Doc No." := 'H1'; L."Line No." := 10; L."Line Code" := 'C10'; L.Insert();
  if BlankLine then begin L."Doc No." := ''; L."Line No." := 5; L."Line Code" := 'C5'; L.Insert(); end;
  D."Entry No." := 1; D."Line Ref" := 10; D.Info := 'ten'; D.Insert();
  D."Entry No." := 3; D."Line Ref" := 7; D.Info := 'seven'; D.Insert();
  D."Entry No." := 4; D."Line Ref" := 20; D.Info := 'twenty'; D.Insert();
  if Zero then InsZero();
  Lg.Reset();
 end;
 local procedure InsZero() var D: Record "TK Detail"; begin D."Entry No." := 2; D."Line Ref" := 0; D.Info := 'zero'; D.Insert(); end;
 local procedure InsLine() var L: Record "TK Line"; begin L."Doc No." := 'H2'; L."Line No." := 20; L."Line Code" := 'C20'; L.Insert(); end;
 local procedure St(): Text var L: Record "TK Line"; D: Record "TK Detail"; R: Text; begin
  R := ' L=' + Format(L.Count()) + ':'; if L.FindSet() then repeat R += L."Doc No." + '/' + Format(L."Line No.") + '/' + L."Line Code" + ','; until L.Next() = 0;
  R += ' D=' + Format(D.Count()) + ':'; if D.FindSet() then repeat R += Format(D."Entry No.") + '/' + Format(D."Line Ref") + '/' + D.Info + ','; until D.Next() = 0; exit(R); end;
 [Test]
 
 procedure Z_FB_RO_RO_later()
 var P: TestPage "TK CardFBRORO"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(false, false, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2'); S := 'move=' + Lg.Dump(); InsZero();
  S += ' a:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump();
  P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump();
  if S.TrimEnd() <> 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;) | dr(;0;) |  a: line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(10) | dr(ten;10;) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;) | dr(;0;) |' then Error('differs from BC: %1', S);
 end;
 [Test]
 
 procedure Z_FB_RO_RW_none()
 var P: TestPage "TK CardFBRORW"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(false, false, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2'); S := 'move=' + Lg.Dump();
  S += ' a:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump();
  P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump();
  if S.TrimEnd() <> 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;) | dr(;0;) |  a: line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(10) | dr(ten;10;) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;) | dr(;0;) |' then Error('differs from BC: %1', S);
 end;
 [Test]
 
 procedure Z_XC_RO_RO_later()
 var P: TestPage "TK CardXCRORO"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(false, false, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2'); S := 'move=' + Lg.Dump(); InsZero();
  S += ' a:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump();
  P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump();
  if S.TrimEnd() <> 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;) | dr(;0;) |  a: line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(10) | dr(ten;10;) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;) | dr(;0;) |' then Error('differs from BC: %1', S);
 end;
 [Test]
 
 procedure Z_XC_RO_RW_none()
 var P: TestPage "TK CardXCRORW"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(false, false, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2'); S := 'move=' + Lg.Dump();
  S += ' a:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump();
  P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump();
  if S.TrimEnd() <> 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;) | dr(;0;) | dnew(0;) | dr(;0;) | dnew(0;) | dr(;0;) |  a: line= det= ref=0 log= first=No line= det= ref=0 log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(10) | dr(ten;10;) |  h2: line= det= ref=0 log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;) | dr(;0;) | dnew(0;) | dr(;0;) | dnew(0;) | dr(;0;) |' then Error('differs from BC: %1', S);
 end;
 [Test]
 
 procedure Z_XC_RW_RO_none()
 var P: TestPage "TK CardXCRWRO"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(false, false, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2'); S := 'move=' + Lg.Dump();
  S += ' a:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump();
  P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump();
  if S.TrimEnd() <> 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | lnew(0) | lr(0) | lnew(0) | lr(0) | dnew(0;) | dr(;0;) |  a: line=0 det= ref= log= first=No line=0 det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(10) | dr(ten;10;) |  h2: line=0 det= ref= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | lnew(0) | lr(0) | lnew(0) | lr(0) | dnew(0;) | dr(;0;) |' then Error('differs from BC: %1', S);
 end;
 [Test]
 
 procedure Z_FB_CP_RO_none()
 var P: TestPage "TK CardFBCPRO"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(false, false, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2'); S := 'move=' + Lg.Dump();
  S += ' a:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); F := P.Detail.First(); S += ' first=' + Format(F) + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump();
  P.GoToKey('H1'); S += ' h1:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump(); P.GoToKey('H2'); S += ' h2:' + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump();
  if S.TrimEnd() <> 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;) | dr(;0;) |  a: line= det= ref= log= first=No line= det= ref= log= h1: line=10 det=ten ref=10 log=host-row(H1) | lr(10) | dr(ten;10;) |  h2: line= det= ref= log=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;) | dr(;0;) |' then Error('differs from BC: %1', S);
 end;
}
