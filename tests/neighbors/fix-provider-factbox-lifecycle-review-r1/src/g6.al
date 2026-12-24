codeunit 50106 "TK G6" { Subtype = Test;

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
 [HandlerFunctions('MH_CardFB')]
 procedure R_CardFB_Modal()
 var P: TestPage "TK CardFBRORO"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(true, false, false); H.Get('H2'); Page.RunModal(Page::"TK CardFBRORO", H); S := Lg.Obs();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(0) | lr(0) | dnew(0;) | dr(;0;) |  line= det= ref= log=' then Error('differs from BC: %1', S);
 end;
 [Test]
 
 procedure R_DocFB_EditGoTo()
 var P: TestPage "TK DocFBRORO"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(true, false, false); P.OpenEdit(); Lg.Reset(); P.GoToKey('H2'); S := 'move=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump();
  if S.TrimEnd() <> 'move=host-row(H1) | host-row(H2) | lnew(0) | lr(0) | dnew(0;) | dr(;0;) |  line= det= ref= log=' then Error('differs from BC: %1', S);
 end;
 [Test]
 [HandlerFunctions('PH_DocXC')]
 procedure R_DocXC_Run()
 var P: TestPage "TK DocXCRORO"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(true, false, false); H.Get('H2'); Page.Run(Page::"TK DocXCRORO", H); S := Lg.Obs();
  if S.TrimEnd() <> 'open=host-row(H2) | lnew(0) | lr(0) | dnew(0;) | dr(;0;) |  line= det= ref= log=' then Error('differs from BC: %1', S);
 end;
 [Test]
 
 procedure R_LPXC_EditLand()
 var P: TestPage "TK LPXCRORO"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(true, false, true); P.OpenEdit(); S := 'open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump();
  if S.TrimEnd() <> 'open=host-row(H0) | lnew(0) | lr(0) | dnew(0;) | dr(;0;) |  line= det= ref= log=' then Error('differs from BC: %1', S);
 end;
 [ModalPageHandler]
 procedure MH_CardFB(var P: TestPage "TK CardFBRORO") var Lg: Codeunit "TK Log"; begin Lg.SetObs('open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump()); end;
 [PageHandler]
 procedure PH_DocXC(var P: TestPage "TK DocXCRORO") var Lg: Codeunit "TK Log"; begin Lg.SetObs('open=' + Lg.Dump() + ' line=' + P.Lines.LineNo.Value() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' log=' + Lg.Dump()); end;
}
