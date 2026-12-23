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

page 50110 "TM LinesRO" { PageType = ListPart; SourceTable = "TM Line"; Editable = false;
 layout { area(Content) { repeater(R) { field(LineNo; Rec."Line No.") { ApplicationArea = All; } field(LineCode; Rec."Line Code") { ApplicationArea = All; } } } }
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

page 50111 "TM LinesRW" { PageType = ListPart; SourceTable = "TM Line"; 
 layout { area(Content) { repeater(R) { field(LineNo; Rec."Line No.") { ApplicationArea = All; } field(LineCode; Rec."Line Code") { ApplicationArea = All; } } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('lr(' + Format(Rec."Line No.") + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('l-ins(' + Format(Rec."Line No.") + ')'); exit(true); end;
 trigger OnModifyRecord(): Boolean var L: Codeunit "TM Log"; begin L.Add('l-mod(' + Format(Rec."Line No.") + ')'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "TM Log"; begin L.Add('lnew(' + Format(Rec."Line No.") + ')'); end; }

page 50121 "TM DetRW" { PageType = ListPart; SourceTable = "TM Detail"; 
 layout { area(Content) { repeater(R) { field(Info; Rec.Info) { ApplicationArea = All; } field(LineRef; Rec."Line Ref") { ApplicationArea = All; } } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('dr(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('d-ins(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); exit(true); end;
 trigger OnModifyRecord(): Boolean var L: Codeunit "TM Log"; begin L.Add('d-mod(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "TM Log"; begin L.Add('dnew(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end; }

page 50112 "TM LinesCP" { PageType = CardPart; SourceTable = "TM Line"; Editable = false;
 layout { area(Content) { field(LineNo; Rec."Line No.") { ApplicationArea = All; } field(LineCode; Rec."Line Code") { ApplicationArea = All; } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('lr(' + Format(Rec."Line No.") + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('l-ins(' + Format(Rec."Line No.") + ')'); exit(true); end;
 trigger OnModifyRecord(): Boolean var L: Codeunit "TM Log"; begin L.Add('l-mod(' + Format(Rec."Line No.") + ')'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "TM Log"; begin L.Add('lnew(' + Format(Rec."Line No.") + ')'); end; }

page 50122 "TM DetCP" { PageType = CardPart; SourceTable = "TM Detail"; Editable = false;
 layout { area(Content) { field(Info; Rec.Info) { ApplicationArea = All; } field(LineRef; Rec."Line Ref") { ApplicationArea = All; } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('dr(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('d-ins(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); exit(true); end;
 trigger OnModifyRecord(): Boolean var L: Codeunit "TM Log"; begin L.Add('d-mod(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "TM Log"; begin L.Add('dnew(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end; }

page 50113 "TM LinesCW" { PageType = CardPart; SourceTable = "TM Line"; 
 layout { area(Content) { field(LineNo; Rec."Line No.") { ApplicationArea = All; } field(LineCode; Rec."Line Code") { ApplicationArea = All; } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('lr(' + Format(Rec."Line No.") + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('l-ins(' + Format(Rec."Line No.") + ')'); exit(true); end;
 trigger OnModifyRecord(): Boolean var L: Codeunit "TM Log"; begin L.Add('l-mod(' + Format(Rec."Line No.") + ')'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "TM Log"; begin L.Add('lnew(' + Format(Rec."Line No.") + ')'); end; }

page 50123 "TM DetCW" { PageType = CardPart; SourceTable = "TM Detail"; 
 layout { area(Content) { field(Info; Rec.Info) { ApplicationArea = All; } field(LineRef; Rec."Line Ref") { ApplicationArea = All; } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('dr(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('d-ins(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); exit(true); end;
 trigger OnModifyRecord(): Boolean var L: Codeunit "TM Log"; begin L.Add('d-mod(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "TM Log"; begin L.Add('dnew(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end; }

page 50200 "TM HCTRORO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50201 "TM HCTRORW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50202 "TM HCTROCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50203 "TM HCTROCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50204 "TM HCTRWRO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50205 "TM HCTRWRW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50206 "TM HCTRWCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50207 "TM HCTRWCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50208 "TM HCTCPRO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50209 "TM HCTCPRW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50210 "TM HCTCPCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50211 "TM HCTCPCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50212 "TM HCTCWRO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesCW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50213 "TM HCTCWRW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesCW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50214 "TM HCTCWCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesCW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50215 "TM HCTCWCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesCW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50216 "TM HFBRORO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TM LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50217 "TM HFBRORW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TM LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50218 "TM HFBROCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TM LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50219 "TM HFBROCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TM LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50220 "TM HFBRWRO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TM LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50221 "TM HFBRWRW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TM LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50222 "TM HFBRWCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TM LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50223 "TM HFBRWCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TM LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50224 "TM HFBCPRO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50225 "TM HFBCPRW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50226 "TM HFBCPCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50227 "TM HFBCPCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50228 "TM HFBCWRO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TM LinesCW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50229 "TM HFBCWRW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TM LinesCW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50230 "TM HFBCWCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TM LinesCW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50231 "TM HFBCWCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TM LinesCW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50232 "TM HXCRORO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50232 "TM HXCRORO X" extends "TM HXCRORO" { layout { addlast(Content) { part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50233 "TM HXCRORW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50233 "TM HXCRORW X" extends "TM HXCRORW" { layout { addlast(Content) { part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50234 "TM HXCROCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50234 "TM HXCROCP X" extends "TM HXCROCP" { layout { addlast(Content) { part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50235 "TM HXCROCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50235 "TM HXCROCW X" extends "TM HXCROCW" { layout { addlast(Content) { part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50236 "TM HXCRWRO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50236 "TM HXCRWRO X" extends "TM HXCRWRO" { layout { addlast(Content) { part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50237 "TM HXCRWRW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50237 "TM HXCRWRW X" extends "TM HXCRWRW" { layout { addlast(Content) { part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50238 "TM HXCRWCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50238 "TM HXCRWCP X" extends "TM HXCRWCP" { layout { addlast(Content) { part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50239 "TM HXCRWCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50239 "TM HXCRWCW X" extends "TM HXCRWCW" { layout { addlast(Content) { part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50240 "TM HXCCPRO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50240 "TM HXCCPRO X" extends "TM HXCCPRO" { layout { addlast(Content) { part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50241 "TM HXCCPRW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50241 "TM HXCCPRW X" extends "TM HXCCPRW" { layout { addlast(Content) { part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50242 "TM HXCCPCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50242 "TM HXCCPCP X" extends "TM HXCCPCP" { layout { addlast(Content) { part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50243 "TM HXCCPCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50243 "TM HXCCPCW X" extends "TM HXCCPCW" { layout { addlast(Content) { part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50244 "TM HXCCWRO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesCW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50244 "TM HXCCWRO X" extends "TM HXCCWRO" { layout { addlast(Content) { part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50245 "TM HXCCWRW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesCW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50245 "TM HXCCWRW X" extends "TM HXCCWRW" { layout { addlast(Content) { part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50246 "TM HXCCWCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesCW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50246 "TM HXCCWCP X" extends "TM HXCCWCP" { layout { addlast(Content) { part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50247 "TM HXCCWCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TM LinesCW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50247 "TM HXCCWCW X" extends "TM HXCCWCW" { layout { addlast(Content) { part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50248 "TM HBFRORO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50248 "TM HBFRORO X" extends "TM HBFRORO" { layout { addlast(FactBoxes) { part(Lines; "TM LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50249 "TM HBFRORW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50249 "TM HBFRORW X" extends "TM HBFRORW" { layout { addlast(FactBoxes) { part(Lines; "TM LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50250 "TM HBFROCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50250 "TM HBFROCP X" extends "TM HBFROCP" { layout { addlast(FactBoxes) { part(Lines; "TM LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50251 "TM HBFROCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50251 "TM HBFROCW X" extends "TM HBFROCW" { layout { addlast(FactBoxes) { part(Lines; "TM LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50252 "TM HBFRWRO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50252 "TM HBFRWRO X" extends "TM HBFRWRO" { layout { addlast(FactBoxes) { part(Lines; "TM LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50253 "TM HBFRWRW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50253 "TM HBFRWRW X" extends "TM HBFRWRW" { layout { addlast(FactBoxes) { part(Lines; "TM LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50254 "TM HBFRWCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50254 "TM HBFRWCP X" extends "TM HBFRWCP" { layout { addlast(FactBoxes) { part(Lines; "TM LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50255 "TM HBFRWCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50255 "TM HBFRWCW X" extends "TM HBFRWCW" { layout { addlast(FactBoxes) { part(Lines; "TM LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50256 "TM HBFCPRO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50256 "TM HBFCPRO X" extends "TM HBFCPRO" { layout { addlast(FactBoxes) { part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50257 "TM HBFCPRW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50257 "TM HBFCPRW X" extends "TM HBFCPRW" { layout { addlast(FactBoxes) { part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50258 "TM HBFCPCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50258 "TM HBFCPCP X" extends "TM HBFCPCP" { layout { addlast(FactBoxes) { part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50259 "TM HBFCPCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50259 "TM HBFCPCW X" extends "TM HBFCPCW" { layout { addlast(FactBoxes) { part(Lines; "TM LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50260 "TM HBFCWRO" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50260 "TM HBFCWRO X" extends "TM HBFCWRO" { layout { addlast(FactBoxes) { part(Lines; "TM LinesCW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50261 "TM HBFCWRW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50261 "TM HBFCWRW X" extends "TM HBFCWRW" { layout { addlast(FactBoxes) { part(Lines; "TM LinesCW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50262 "TM HBFCWCP" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50262 "TM HBFCWCP X" extends "TM HBFCWCP" { layout { addlast(FactBoxes) { part(Lines; "TM LinesCW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCP") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50263 "TM HBFCWCW" { PageType = Card; SourceTable = "TM Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TM Log"; begin L.Add('hr(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TM Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50263 "TM HBFCWCW X" extends "TM HBFCWCW" { layout { addlast(FactBoxes) { part(Lines; "TM LinesCW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TM DetCW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }
