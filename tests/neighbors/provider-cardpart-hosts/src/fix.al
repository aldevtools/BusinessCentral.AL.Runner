table 50100 "CH Head" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { } } }
table 50101 "CH Line" { fields { field(1; "Doc No."; Code[10]) { } field(2; "Line No."; Integer) { } } keys { key(PK; "Doc No.", "Line No.") { } } }
table 50102 "CH Detail" { fields { field(1; "Entry No."; Integer) { } field(2; "Line Ref"; Integer) { } field(5; Info; Text[30]) { } } keys { key(PK; "Entry No.") { } } }
codeunit 50100 "CH Log" { SingleInstance = true; var E: Text; O: Text;
 procedure Reset() begin E := ''; O := ''; end; procedure Add(V: Text) begin E += V + ' | '; end; procedure Dump(): Text var R: Text; begin R := E; E := ''; exit(R); end;
 procedure SetObs(V: Text) begin O := V; end; procedure Obs(): Text begin exit(O); end; }
page 50101 "CH DetRO" { PageType = ListPart; SourceTable = "CH Detail"; Editable = false;
 layout { area(Content) { repeater(R) { field(Info; Rec.Info) { ApplicationArea = All; } field(LineRef; Rec."Line Ref") { ApplicationArea = All; } } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "CH Log"; begin L.Add('dr(' + Rec.Info + ';' + Format(Rec."Line Ref") + ')'); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "CH Log"; begin L.Add('dnew(' + Format(Rec."Line Ref") + ')'); end; }
page 50102 "CH LinesCP" { PageType = CardPart; SourceTable = "CH Line"; Editable = false;
 layout { area(Content) { field(LineNo; Rec."Line No.") { ApplicationArea = All; } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "CH Log"; begin L.Add('lr(' + Rec."Doc No." + ',' + Format(Rec."Line No.") + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "CH Log"; begin L.Add('l-ins'); exit(true); end;
 trigger OnNewRecord(B: Boolean) var L: Codeunit "CH Log"; begin L.Add('lnew(' + Rec."Doc No." + ',' + Format(Rec."Line No.") + ')'); end;
}
page 50103 "CH LinesCPNN" { PageType = CardPart; SourceTable = "CH Line"; Editable = false;
 layout { area(Content) { field(LineNo; Rec."Line No.") { ApplicationArea = All; } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "CH Log"; begin L.Add('lr(' + Rec."Doc No." + ',' + Format(Rec."Line No.") + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "CH Log"; begin L.Add('l-ins'); exit(true); end;
}
page 50200 "CH Card" { PageType = Card; SourceTable = "CH Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } area(FactBoxes) { part(Lines; "CH LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } part(Detail; "CH DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "CH Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "CH Log"; begin L.Add('h-insrec'); exit(true); end; }
page 50210 "CH CardNN" { PageType = Card; SourceTable = "CH Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } area(FactBoxes) { part(Lines; "CH LinesCPNN") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } part(Detail; "CH DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "CH Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "CH Log"; begin L.Add('h-insrec'); exit(true); end; }
page 50201 "CH Doc" { PageType = Document; SourceTable = "CH Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } area(FactBoxes) { part(Lines; "CH LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } part(Detail; "CH DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "CH Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "CH Log"; begin L.Add('h-insrec'); exit(true); end; }
page 50211 "CH DocNN" { PageType = Document; SourceTable = "CH Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } area(FactBoxes) { part(Lines; "CH LinesCPNN") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } part(Detail; "CH DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "CH Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "CH Log"; begin L.Add('h-insrec'); exit(true); end; }
page 50202 "CH LP" { PageType = ListPlus; SourceTable = "CH Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } area(FactBoxes) { part(Lines; "CH LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } part(Detail; "CH DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "CH Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "CH Log"; begin L.Add('h-insrec'); exit(true); end; }
page 50212 "CH LPNN" { PageType = ListPlus; SourceTable = "CH Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } area(FactBoxes) { part(Lines; "CH LinesCPNN") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } part(Detail; "CH DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "CH Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "CH Log"; begin L.Add('h-insrec'); exit(true); end; }
page 50203 "CH Lst" { PageType = List; SourceTable = "CH Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } area(FactBoxes) { part(Lines; "CH LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } part(Detail; "CH DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "CH Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "CH Log"; begin L.Add('h-insrec'); exit(true); end; }
page 50213 "CH LstNN" { PageType = List; SourceTable = "CH Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } area(FactBoxes) { part(Lines; "CH LinesCPNN") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } part(Detail; "CH DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "CH Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "CH Log"; begin L.Add('h-insrec'); exit(true); end; }
page 50204 "CH WS" { PageType = Worksheet; SourceTable = "CH Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } area(FactBoxes) { part(Lines; "CH LinesCP") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } part(Detail; "CH DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "CH Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "CH Log"; begin L.Add('h-insrec'); exit(true); end; }
page 50214 "CH WSNN" { PageType = Worksheet; SourceTable = "CH Head";
 layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } area(FactBoxes) { part(Lines; "CH LinesCPNN") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); } part(Detail; "CH DetRO") { ApplicationArea = All; Provider = Lines; SubPageLink = "Line Ref" = field("Line No."); } } }
 trigger OnAfterGetCurrRecord() var L: Codeunit "CH Log"; begin L.Add('host-row(' + Rec."No." + ')'); end;
 trigger OnInsertRecord(B: Boolean): Boolean var L: Codeunit "CH Log"; begin L.Add('h-insrec'); exit(true); end; }
