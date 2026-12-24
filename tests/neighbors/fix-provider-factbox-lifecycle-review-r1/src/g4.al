codeunit 50104 "TK G4" { Subtype = Test;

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
 
 procedure W_FB_RW_Set()
 var P: TestPage "TK CardFBRWRW"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(true, false, false); P.OpenEdit(); P.GoToKey('H2'); Lg.Reset();
  asserterror P.Detail.Info.SetValue('typed');
  if GetLastErrorText() <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', GetLastErrorText());
 end;
 [Test]
 
 procedure W_CT_RO_Set()
 var P: TestPage "TK CardCTRORW"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(true, false, false); P.OpenEdit(); P.GoToKey('H2'); Lg.Reset();
  P.Detail.Info.SetValue('typed'); S := 'set=' + Lg.Dump() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' line=' + P.Lines.LineNo.Value();
  P.Close(); S += ' closed=' + Lg.Dump() + St();
  if S.TrimEnd() <> 'set= det=typed ref=0 line= closed=d-ins(0) |  L=1:H1/10/C10, D=5:0/0/typed,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S);
 end;
 [Test]
 
 procedure W_XC_RW_Set()
 var P: TestPage "TK CardXCRWRW"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(true, false, false); P.OpenEdit(); P.GoToKey('H2'); Lg.Reset();
  P.Detail.Info.SetValue('typed'); S := 'set=' + Lg.Dump() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' line=' + P.Lines.LineNo.Value();
  P.Close(); S += ' closed=' + Lg.Dump() + St();
  if S.TrimEnd() <> 'set= det=typed ref=0 line=0 closed= L=1:H1/10/C10, D=4:1/10/ten,2/0/typed,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S);
 end;
 [Test]
 
 procedure W_BX_RW_NewSet()
 var P: TestPage "TK CardBXRWRW"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(true, false, false); P.OpenEdit(); P.GoToKey('H2'); Lg.Reset();
  P.Detail.New(); P.Detail.Info.SetValue('typed'); S := 'set=' + Lg.Dump() + ' det=' + P.Detail.Info.Value() + ' ref=' + P.Detail.LineRef.Value() + ' line=' + P.Lines.LineNo.Value();
  P.Close(); S += ' closed=' + Lg.Dump() + St();
  if S.TrimEnd() <> 'set=dnew(0;) | dr(;0;) |  det=typed ref=0 line=0 closed=d-ins(0) |  L=1:H1/10/C10, D=5:0/0/typed,1/10/ten,2/0/zero,3/7/seven,4/20/twenty,' then Error('differs from BC: %1', S);
 end;
 [Test]
 
 procedure W_BF_RW_Set()
 var P: TestPage "TK CardBFRWRW"; H: Record "TK Head"; Lg: Codeunit "TK Log"; S: Text; F: Boolean;
 begin Seed(true, false, false); P.OpenEdit(); P.GoToKey('H2'); Lg.Reset();
  asserterror P.Detail.Info.SetValue('typed');
  if GetLastErrorText() <> 'The row does not exist on the TestPage.' then Error('differs from BC: %1', GetLastErrorText());
 end;
}
