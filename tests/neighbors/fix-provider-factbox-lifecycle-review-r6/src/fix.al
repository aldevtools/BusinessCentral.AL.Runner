table 50100 "TM Head" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { } }
 trigger OnInsert() var L: Codeunit "TM Log"; begin L.Add('t-ins(' + "No." + ')'); end; }
table 50101 "TM Line" { fields { field(1; "Doc No."; Code[10]) { } field(2; "Line No."; Integer) { } field(3; "Line Code"; Code[10]) { } } keys { key(PK; "Doc No.", "Line No.") { } } }
table 50102 "TM Detail" { fields { field(1; "Entry No."; Integer) { } field(2; "Line Ref"; Integer) { } field(5; Info; Text[30]) { } } keys { key(PK; "Entry No.") { } } }
codeunit 50100 "TM Log" { SingleInstance = true; var E: Text;
 procedure Reset() begin E := ''; end; procedure Add(V: Text) begin E += V + '|'; end; procedure Dump(): Text var R: Text; begin R := E; E := ''; exit(R); end; }
codeunit 50101 "TM Lib" {
 procedure Seed(Zero: Boolean) var H: Record "TM Head"; L: Record "TM Line"; D: Record "TM Detail"; Lg: Codeunit "TM Log"; begin
  H.DeleteAll(); L.DeleteAll(); D.DeleteAll(); H."No." := 'H1'; H.Insert(); H."No." := 'H2'; H.Insert();
  L."Doc No." := 'H1'; L."Line No." := 10; L."Line Code" := 'C10'; L.Insert();
  D."Entry No." := 1; D."Line Ref" := 10; D.Info := 'ten'; D.Insert(); D."Entry No." := 3; D."Line Ref" := 7; D.Info := 'seven'; D.Insert();
  D."Entry No." := 4; D."Line Ref" := 20; D.Info := 'twenty'; D.Insert();
  if Zero then begin D."Entry No." := 2; D."Line Ref" := 0; D.Info := 'zero'; D.Insert(); end; Lg.Reset(); end;
 procedure InsLine() var L: Record "TM Line"; begin L."Doc No." := 'H2'; L."Line No." := 20; L."Line Code" := 'C20'; L.Insert(); end;
 procedure St(): Text var H: Record "TM Head"; L: Record "TM Line"; D: Record "TM Detail"; R: Text; begin
  R := ' H=' + Format(H.Count()) + ' L='; if L.FindSet() then repeat R += L."Doc No." + '/' + Format(L."Line No.") + '/' + L."Line Code" + ','; until L.Next() = 0;
  R += ' D='; if D.FindSet() then repeat R += Format(D."Entry No.") + '/' + Format(D."Line Ref") + '/' + D.Info + ','; until D.Next() = 0; exit(R); end; }
page 50112 "TM LinesCP" { PageType = CardPart; SourceTable = "TM Line"; Editable = false;
 layout { area(Content) { field(LineNo; Rec."Line No.") { ApplicationArea = All; } field(LineCode; Rec."Line Code") { ApplicationArea = All; } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('lr(' + Format(Rec."Line No.") + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('l-ins(' + Format(Rec."Line No.") + ')'); exit(true); end;
 trigger OnModifyRecord(): Boolean var L: Codeunit "TM Log"; begin L.Add('l-mod(' + Format(Rec."Line No.") + ')'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "TM Log"; begin L.Add('lnew(' + Format(Rec."Line No.") + ')'); end; }

page 50120 "TM DetRO" { PageType = ListPart; SourceTable = "TM Detail"; Editable = false;
 layout { area(Content) { repeater(R) { field(Info; Rec.Info) { ApplicationArea = All; } field(LineRef; Rec."Line Ref") { ApplicationArea = All; } } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('dr(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('d-ins(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); exit(true); end;
 trigger OnModifyRecord(): Boolean var L: Codeunit "TM Log"; begin L.Add('d-mod(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "TM Log"; begin L.Add('dnew(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end; }

page 50121 "TM DetRW" { PageType = ListPart; SourceTable = "TM Detail"; 
 layout { area(Content) { repeater(R) { field(Info; Rec.Info) { ApplicationArea = All; } field(LineRef; Rec."Line Ref") { ApplicationArea = All; } } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('dr(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('d-ins(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); exit(true); end;
 trigger OnModifyRecord(): Boolean var L: Codeunit "TM Log"; begin L.Add('d-mod(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "TM Log"; begin L.Add('dnew(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end; }

page 50122 "TM DetCP" { PageType = CardPart; SourceTable = "TM Detail"; Editable = false;
 layout { area(Content) { field(Info; Rec.Info) { ApplicationArea = All; } field(LineRef; Rec."Line Ref") { ApplicationArea = All; } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('dr(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('d-ins(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); exit(true); end;
 trigger OnModifyRecord(): Boolean var L: Codeunit "TM Log"; begin L.Add('d-mod(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "TM Log"; begin L.Add('dnew(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end; }

page 50123 "TM DetCW" { PageType = CardPart; SourceTable = "TM Detail"; 
 layout { area(Content) { field(Info; Rec.Info) { ApplicationArea = All; } field(LineRef; Rec."Line Ref") { ApplicationArea = All; } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('dr(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('d-ins(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); exit(true); end;
 trigger OnModifyRecord(): Boolean var L: Codeunit "TM Log"; begin L.Add('d-mod(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "TM Log"; begin L.Add('dnew(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end; }

page 50200 "TM HXDetRO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
pageextension 50200 "TM HXDetRO X" extends "TM HXDetRO" { layout { addlast(Content) {
 part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
 part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50201 "TM HXDetRW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
pageextension 50201 "TM HXDetRW X" extends "TM HXDetRW" { layout { addlast(Content) {
 part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
 part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50202 "TM HXDetCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
pageextension 50202 "TM HXDetCP X" extends "TM HXDetCP" { layout { addlast(Content) {
 part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
 part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50203 "TM HXDetCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
pageextension 50203 "TM HXDetCW X" extends "TM HXDetCW" { layout { addlast(Content) {
 part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
 part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50210 "TM HMDetRO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } area(FactBoxes) { } } }
pageextension 50210 "TM HMDetRO X" extends "TM HMDetRO" { layout {
 addlast(FactBoxes) { part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }
 addlast(Content) { part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50211 "TM HMDetRW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } area(FactBoxes) { } } }
pageextension 50211 "TM HMDetRW X" extends "TM HMDetRW" { layout {
 addlast(FactBoxes) { part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }
 addlast(Content) { part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50212 "TM HMDetCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } area(FactBoxes) { } } }
pageextension 50212 "TM HMDetCP X" extends "TM HMDetCP" { layout {
 addlast(FactBoxes) { part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }
 addlast(Content) { part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50213 "TM HMDetCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } area(FactBoxes) { } } }
pageextension 50213 "TM HMDetCW X" extends "TM HMDetCW" { layout {
 addlast(FactBoxes) { part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }
 addlast(Content) { part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

codeunit 50150 "TM R6" { Subtype = Test;
 [Test] procedure ExtContentCardProvider_DetRO() var P: TestPage "TM HXDetRO"; Lib: Codeunit "TM Lib"; S: Text; begin
  Lib.Seed(false); P.OpenEdit(); P.GoToKey('H2'); S := P.Detail.Info.Value(); P.Close(); end;
 [Test] procedure ExtContentCardProvider_DetRW() var P: TestPage "TM HXDetRW"; Lib: Codeunit "TM Lib"; S: Text; begin
  Lib.Seed(false); P.OpenEdit(); P.GoToKey('H2'); S := P.Detail.Info.Value(); P.Close(); end;
 [Test] procedure ExtContentCardProvider_DetCP() var P: TestPage "TM HXDetCP"; Lib: Codeunit "TM Lib"; S: Text; begin
  Lib.Seed(false); P.OpenEdit(); P.GoToKey('H2'); S := P.Detail.Info.Value(); P.Close(); end;
 [Test] procedure ExtContentCardProvider_DetCW() var P: TestPage "TM HXDetCW"; Lib: Codeunit "TM Lib"; S: Text; begin
  Lib.Seed(false); P.OpenEdit(); P.GoToKey('H2'); S := P.Detail.Info.Value(); P.Close(); end;
 [Test] procedure ExtFactBoxProviderContentPart_DetRO() var P: TestPage "TM HMDetRO"; Lib: Codeunit "TM Lib"; S: Text; begin
  Lib.Seed(false); P.OpenEdit(); P.GoToKey('H2'); S := P.Detail.Info.Value(); P.Close(); end;
 [Test] procedure ExtFactBoxProviderContentPart_DetRW() var P: TestPage "TM HMDetRW"; Lib: Codeunit "TM Lib"; S: Text; begin
  Lib.Seed(false); P.OpenEdit(); P.GoToKey('H2'); S := P.Detail.Info.Value(); P.Close(); end;
 [Test] procedure ExtFactBoxProviderContentPart_DetCP() var P: TestPage "TM HMDetCP"; Lib: Codeunit "TM Lib"; S: Text; begin
  Lib.Seed(false); P.OpenEdit(); P.GoToKey('H2'); S := P.Detail.Info.Value(); P.Close(); end;
 [Test] procedure ExtFactBoxProviderContentPart_DetCW() var P: TestPage "TM HMDetCW"; Lib: Codeunit "TM Lib"; S: Text; begin
  Lib.Seed(false); P.OpenEdit(); P.GoToKey('H2'); S := P.Detail.Info.Value(); P.Close(); end;
 [Test] procedure Control_ProviderOnARow() var P: TestPage "TM HXDetRO"; Lib: Codeunit "TM Lib"; S: Text; begin
  Lib.Seed(false); P.OpenEdit(); S := P.Detail.Info.Value(); if S <> 'ten' then Error('detail %1', S); P.Close(); end;
}
