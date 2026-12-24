// Issue 6924 (al-runtime-rs): fixtures of MxModalCloseOnInit*Tests.al. Each trigger raises when MX IN State asks for it.
// Only OnInit is recorded.
table 52700 "MX IN Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
codeunit 52700 "MX IN State"
{
    SingleInstance = true;
    var
        M: Code[1];
        Tr: Text;
        N: Text;
    procedure Reset() begin M := 'K'; Tr := ''; N := ''; end;
    procedure SetMode(C: Code[1]) begin M := C; end;
    procedure Mode(): Code[1] begin exit(M); end;
    procedure Hit(C: Code[1]) begin if C = 'I' then Tr += C; if M = C then Error('E-%1', C); end;
    procedure Step(L: Text) begin Note(L + '[' + Tr + ']'); Tr := ''; end;
    procedure Note(T: Text)
    var
        C1: Char;
        C2: Char;
    begin
        C1 := 13; C2 := 10;
        N += ConvertStr(T, Format(C1) + Format(C2) + '^~', '    ') + ';';
    end;
    procedure Err(): Text begin exit(CopyStr(GetLastErrorText(), 1, 40)); end;
    procedure Notes(): Text begin exit(N); end;
    procedure Seed()
    var
        R: Record "MX IN Row";
        I: Integer;
    begin
        if R.IsEmpty() then
            for I := 1 to 4 do begin R.Init(); R."No." := I; R.Insert(); end;
        Commit();
    end;
}
page 52700 "MX IN Card"
{
    PageType = Card;
    SourceTable = "MX IN Row";

    Caption = 'MX IN Card';
    layout { area(Content) { group(Gr) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    var
        S: Codeunit "MX IN State";
        G: Integer;
    trigger OnInit() begin S.Hit('I'); end;
    trigger OnOpenPage() begin S.Note(StrSubstNo('o:%1/%2/%3/%4/%5/%6', G, CurrPage.LookupMode(), CurrPage.Editable(), CurrPage.Caption(), Rec.GetFilters(), Rec."No.")); S.Hit('O'); end;
    trigger OnAfterGetRecord() begin S.Hit('G'); end;
    trigger OnAfterGetCurrRecord() begin S.Hit('Y'); end;
    trigger OnNewRecord(BelowxRec: Boolean) begin S.Hit('N'); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin S.Hit('Q'); exit(true); end;
    trigger OnClosePage() begin S.Hit('C'); end;
    procedure SetG(V: Integer) begin G := V; end;
    procedure GetG(): Integer begin exit(G); end;
    procedure SetF() begin Rec.SetRange("No.", 2, 3); end;
    procedure SetF2() begin Rec.FilterGroup(2); Rec.SetRange("No.", 2, 3); Rec.FilterGroup(0); end;
    procedure GetF(): Text begin exit(Rec.GetFilters()); end;
    procedure AddRow(V: Integer) begin Rec.Init(); Rec."No." := V; Rec.Insert(); end;
    procedure Rows(): Integer begin exit(Rec.Count()); end;
    procedure Cur(): Integer begin exit(Rec."No."); end;
}
page 52701 "MX IN List"
{
    PageType = List;
    SourceTable = "MX IN Row";

    Caption = 'MX IN List';
    layout { area(Content) { repeater(Gr) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    var
        S: Codeunit "MX IN State";
        G: Integer;
    trigger OnInit() begin S.Hit('I'); end;
    trigger OnOpenPage() begin S.Note(StrSubstNo('o:%1/%2/%3/%4/%5/%6', G, CurrPage.LookupMode(), CurrPage.Editable(), CurrPage.Caption(), Rec.GetFilters(), Rec."No.")); S.Hit('O'); end;
    trigger OnAfterGetRecord() begin S.Hit('G'); end;
    trigger OnAfterGetCurrRecord() begin S.Hit('Y'); end;
    trigger OnNewRecord(BelowxRec: Boolean) begin S.Hit('N'); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin S.Hit('Q'); exit(true); end;
    trigger OnClosePage() begin S.Hit('C'); end;
    procedure SetG(V: Integer) begin G := V; end;
    procedure GetG(): Integer begin exit(G); end;
    procedure SetF() begin Rec.SetRange("No.", 2, 3); end;
    procedure SetF2() begin Rec.FilterGroup(2); Rec.SetRange("No.", 2, 3); Rec.FilterGroup(0); end;
    procedure GetF(): Text begin exit(Rec.GetFilters()); end;
    procedure AddRow(V: Integer) begin Rec.Init(); Rec."No." := V; Rec.Insert(); end;
    procedure Rows(): Integer begin exit(Rec.Count()); end;
    procedure Cur(): Integer begin exit(Rec."No."); end;
}
page 52702 "MX IN TCard"
{
    PageType = Card;
    SourceTable = "MX IN Row";
    SourceTableTemporary = true;
    Caption = 'MX IN TCard';
    layout { area(Content) { group(Gr) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    var
        S: Codeunit "MX IN State";
        G: Integer;
    trigger OnInit() begin S.Hit('I'); end;
    trigger OnOpenPage() begin S.Note(StrSubstNo('o:%1/%2/%3/%4/%5/%6', G, CurrPage.LookupMode(), CurrPage.Editable(), CurrPage.Caption(), Rec.GetFilters(), Rec."No.")); S.Hit('O'); end;
    trigger OnAfterGetRecord() begin S.Hit('G'); end;
    trigger OnAfterGetCurrRecord() begin S.Hit('Y'); end;
    trigger OnNewRecord(BelowxRec: Boolean) begin S.Hit('N'); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin S.Hit('Q'); exit(true); end;
    trigger OnClosePage() begin S.Hit('C'); end;
    procedure SetG(V: Integer) begin G := V; end;
    procedure GetG(): Integer begin exit(G); end;
    procedure SetF() begin Rec.SetRange("No.", 2, 3); end;
    procedure SetF2() begin Rec.FilterGroup(2); Rec.SetRange("No.", 2, 3); Rec.FilterGroup(0); end;
    procedure GetF(): Text begin exit(Rec.GetFilters()); end;
    procedure AddRow(V: Integer) begin Rec.Init(); Rec."No." := V; Rec.Insert(); end;
    procedure Rows(): Integer begin exit(Rec.Count()); end;
    procedure Cur(): Integer begin exit(Rec."No."); end;
}
page 52703 "MX IN TList"
{
    PageType = List;
    SourceTable = "MX IN Row";
    SourceTableTemporary = true;
    Caption = 'MX IN TList';
    layout { area(Content) { repeater(Gr) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    var
        S: Codeunit "MX IN State";
        G: Integer;
    trigger OnInit() begin S.Hit('I'); end;
    trigger OnOpenPage() begin S.Note(StrSubstNo('o:%1/%2/%3/%4/%5/%6', G, CurrPage.LookupMode(), CurrPage.Editable(), CurrPage.Caption(), Rec.GetFilters(), Rec."No.")); S.Hit('O'); end;
    trigger OnAfterGetRecord() begin S.Hit('G'); end;
    trigger OnAfterGetCurrRecord() begin S.Hit('Y'); end;
    trigger OnNewRecord(BelowxRec: Boolean) begin S.Hit('N'); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin S.Hit('Q'); exit(true); end;
    trigger OnClosePage() begin S.Hit('C'); end;
    procedure SetG(V: Integer) begin G := V; end;
    procedure GetG(): Integer begin exit(G); end;
    procedure SetF() begin Rec.SetRange("No.", 2, 3); end;
    procedure SetF2() begin Rec.FilterGroup(2); Rec.SetRange("No.", 2, 3); Rec.FilterGroup(0); end;
    procedure GetF(): Text begin exit(Rec.GetFilters()); end;
    procedure AddRow(V: Integer) begin Rec.Init(); Rec."No." := V; Rec.Insert(); end;
    procedure Rows(): Integer begin exit(Rec.Count()); end;
    procedure Cur(): Integer begin exit(Rec."No."); end;
}
