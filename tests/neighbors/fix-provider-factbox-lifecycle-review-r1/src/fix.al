table 50100 "TK Head" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { } }
 trigger OnInsert() var L: Codeunit "TK Log"; begin L.Add('t-ins(' + "No." + ')'); end; }
table 50101 "TK Line" { fields { field(1; "Doc No."; Code[10]) { } field(2; "Line No."; Integer) { } field(3; "Line Code"; Code[10]) { } } keys { key(PK; "Doc No.", "Line No.") { } } }
table 50102 "TK Detail" { fields { field(1; "Entry No."; Integer) { } field(2; "Line Ref"; Integer) { } field(3; "Code Ref"; Code[10]) { } field(4; Kind; Option) { OptionMembers = A,B,C; } field(5; Info; Text[30]) { } } keys { key(PK; "Entry No.") { } } }
codeunit 50100 "TK Log" { SingleInstance = true; var E: Text; O: Text;
 procedure Reset() begin E := ''; O := ''; end; procedure Add(V: Text) begin E += V + ' | '; end; procedure Dump(): Text var R: Text; begin R := E; E := ''; exit(R); end;
 procedure SetObs(V: Text) begin O := V; end; procedure Obs(): Text begin exit(O); end; }

page 50101 "TK LinesRO" { PageType = ListPart; SourceTable = "TK Line"; Editable = false;
 layout { area(Content) { repeater(R) { field(LineNo; Rec."Line No.") { ApplicationArea = All; } field(LineCode; Rec."Line Code") { ApplicationArea = All; } } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('lr(' + Format(Rec."Line No.") + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('l-ins(' + Rec."Doc No." + ',' + Format(Rec."Line No.") + ')'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "TK Log"; begin L.Add('lnew(' + Format(Rec."Line No.") + ')'); end; }

page 50102 "TK LinesRW" { PageType = ListPart; SourceTable = "TK Line"; 
 layout { area(Content) { repeater(R) { field(LineNo; Rec."Line No.") { ApplicationArea = All; } field(LineCode; Rec."Line Code") { ApplicationArea = All; } } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('lr(' + Format(Rec."Line No.") + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('l-ins(' + Rec."Doc No." + ',' + Format(Rec."Line No.") + ')'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "TK Log"; begin L.Add('lnew(' + Format(Rec."Line No.") + ')'); end; }

page 50103 "TK DetRO" { PageType = ListPart; SourceTable = "TK Detail"; Editable = false;
 layout { area(Content) { repeater(R) { field(Info; Rec.Info) { ApplicationArea = All; } field(LineRef; Rec."Line Ref") { ApplicationArea = All; } } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('dr(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('d-ins(' + Format(Rec."Line Ref") + ')'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "TK Log"; begin L.Add('dnew(' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end; }

page 50104 "TK DetRW" { PageType = ListPart; SourceTable = "TK Detail"; 
 layout { area(Content) { repeater(R) { field(Info; Rec.Info) { ApplicationArea = All; } field(LineRef; Rec."Line Ref") { ApplicationArea = All; } } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('dr(' + Rec.Info + ';' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('d-ins(' + Format(Rec."Line Ref") + ')'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "TK Log"; begin L.Add('dnew(' + Format(Rec."Line Ref") + ';' + Rec.GetFilters() + ')'); end; }

page 50105 "TK LinesCP" { PageType = CardPart; SourceTable = "TK Line"; Editable = false;
 layout { area(Content) { field(LineNo; Rec."Line No.") { ApplicationArea = All; } field(LineCode; Rec."Line Code") { ApplicationArea = All; } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('lr(' + Format(Rec."Line No.") + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('l-ins(' + Rec."Doc No." + ',' + Format(Rec."Line No.") + ')'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "TK Log"; begin L.Add('lnew(' + Format(Rec."Line No.") + ')'); end; }

page 50201 "TK CardFBRORO" { PageType = Card; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TK LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TK DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50202 "TK CardCTRWRO" { PageType = Card; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TK LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TK DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50204 "TK CardXCRWRO" { PageType = Card; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TK LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50204 "TK CardXCRWRO X" extends "TK CardXCRWRO" { layout { addlast(Content) { part(Detail; "TK DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50205 "TK CardXCRORO" { PageType = Card; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TK LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50205 "TK CardXCRORO X" extends "TK CardXCRORO" { layout { addlast(Content) { part(Detail; "TK DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50207 "TK CardBFRORO" { PageType = Card; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50207 "TK CardBFRORO X" extends "TK CardBFRORO" { layout { addlast(FactBoxes) { part(Lines; "TK LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TK DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50208 "TK CardFBRORW" { PageType = Card; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TK LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TK DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50209 "TK CardFBRWRW" { PageType = Card; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TK LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TK DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50210 "TK CardCTRORW" { PageType = Card; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TK LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TK DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50216 "TK CardXCRORW" { PageType = Card; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TK LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50216 "TK CardXCRORW X" extends "TK CardXCRORW" { layout { addlast(Content) { part(Detail; "TK DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50217 "TK CardXCRWRW" { PageType = Card; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TK LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50217 "TK CardXCRWRW X" extends "TK CardXCRWRW" { layout { addlast(Content) { part(Detail; "TK DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50219 "TK CardBFRWRW" { PageType = Card; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) {  } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50219 "TK CardBFRWRW X" extends "TK CardBFRWRW" { layout { addlast(FactBoxes) { part(Lines; "TK LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TK DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50220 "TK CardFBCPRO" { PageType = Card; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TK LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TK DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50223 "TK CardBXRWRW" { PageType = Card; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50223 "TK CardBXRWRW X" extends "TK CardBXRWRW" { layout { addlast(Content) { part(Lines; "TK LinesRW") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TK DetRW") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50224 "TK CardOneRORO" { PageType = Card; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TK LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50226 "TK CardOneCPRO" { PageType = Card; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TK LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50228 "TK DocFBRORO" { PageType = Document; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; }  } area(FactBoxes) { part(Lines; "TK LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }part(Detail; "TK DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }

page 50230 "TK DocXCRORO" { PageType = Document; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TK LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50230 "TK DocXCRORO X" extends "TK DocXCRORO" { layout { addlast(Content) { part(Detail; "TK DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }

page 50233 "TK LPXCRORO" { PageType = ListPlus; SourceTable = "TK Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "TK LinesRO") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } }  }
 trigger OnAfterGetCurrRecord() var L: Codeunit "TK Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "TK Log"; begin L.Add('h-insrec(' + Rec."No." + ')'); exit(true); end; }
pageextension 50233 "TK LPXCRORO X" extends "TK LPXCRORO" { layout { addlast(Content) { part(Detail; "TK DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } } }
