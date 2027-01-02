table 50100 "POF Row" { fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } } keys { key(PK; "No.") { Clustered = true; } } }
codeunit 50101 "POF Log" { SingleInstance = true; var T: Text; procedure Clear() begin T := ''; end; procedure Add(V: Text) begin T += V + '|'; end; procedure Get(): Text begin exit(T); end; procedure First(): Boolean begin exit(StrLen(DelChr(T, '=', DelChr(T, '=', 'N'))) = 1); end; }
page 50110 "POF FindDlg"
{
    PageType = StandardDialog; ApplicationArea = All; SourceTable = "POF Row"; Caption = 'Cap FindDlg';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnFindRecord(Which: Text): Boolean var Ok: Boolean; begin Ok := Rec.Find(Which); Log.Add('F' + Which + Format(Ok)); exit(Ok); end; trigger OnNewRecord(BelowxRec: Boolean) begin Log.Add('N'); end; trigger OnAfterGetRecord() begin Log.Add('R' + Rec."No."); end; trigger OnAfterGetCurrRecord() begin Log.Add('C' + Rec."No."); end;
    var Log: Codeunit "POF Log"; 
}
page 50111 "POF FindNav"
{
    PageType = NavigatePage; ApplicationArea = All; SourceTable = "POF Row"; Caption = 'Cap FindNav';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnFindRecord(Which: Text): Boolean var Ok: Boolean; begin Ok := Rec.Find(Which); Log.Add('F' + Which + Format(Ok)); exit(Ok); end; trigger OnNewRecord(BelowxRec: Boolean) begin Log.Add('N'); end; trigger OnAfterGetRecord() begin Log.Add('R' + Rec."No."); end; trigger OnAfterGetCurrRecord() begin Log.Add('C' + Rec."No."); end;
    var Log: Codeunit "POF Log"; 
}
page 50112 "POF FindCard"
{
    PageType = Card; ApplicationArea = All; SourceTable = "POF Row"; Caption = 'Cap FindCard';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnFindRecord(Which: Text): Boolean var Ok: Boolean; begin Ok := Rec.Find(Which); Log.Add('F' + Which + Format(Ok)); exit(Ok); end; trigger OnNewRecord(BelowxRec: Boolean) begin Log.Add('N'); end; trigger OnAfterGetRecord() begin Log.Add('R' + Rec."No."); end; trigger OnAfterGetCurrRecord() begin Log.Add('C' + Rec."No."); end;
    var Log: Codeunit "POF Log"; 
}
page 50113 "POF ErrDlg"
{
    PageType = StandardDialog; ApplicationArea = All; SourceTable = "POF Row"; Caption = 'Cap ErrDlg';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Log.Add('N'); Error('boom'); end;
    var Log: Codeunit "POF Log"; 
}
page 50114 "POF GetDlg"
{
    PageType = StandardDialog; ApplicationArea = All; SourceTable = "POF Row"; Caption = 'Cap GetDlg';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Log.Add('N'); Other.Get('NOPE'); end;
    var Log: Codeunit "POF Log"; Other: Record "POF Row";
}
page 50115 "POF OnceDlg"
{
    PageType = StandardDialog; ApplicationArea = All; SourceTable = "POF Row"; Caption = 'Cap OnceDlg';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Log.Add('N' + Rec.Name); if Log.First() then Other.Get('NOPE'); end; trigger OnAfterGetCurrRecord() begin Log.Add('C' + Rec.Name); end;
    var Log: Codeunit "POF Log"; Other: Record "POF Row";
}
page 50116 "POF GeErDlg"
{
    PageType = StandardDialog; ApplicationArea = All; SourceTable = "POF Row"; Caption = 'Cap GeErDlg';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Log.Add('N' + Rec.Name); if Log.First() then Other.Get('NOPE') else Error('second'); end; trigger OnAfterGetCurrRecord() begin Log.Add('C' + Rec.Name); end;
    var Log: Codeunit "POF Log"; Other: Record "POF Row";
}
page 50117 "POF GeTfDlg"
{
    PageType = StandardDialog; ApplicationArea = All; SourceTable = "POF Row"; Caption = 'Cap GeTfDlg';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Log.Add('N' + Rec.Name); if Log.First() then Other.Get('NOPE') else Other.TestField(Name); end; trigger OnAfterGetCurrRecord() begin Log.Add('C' + Rec.Name); end;
    var Log: Codeunit "POF Log"; Other: Record "POF Row";
}
page 50118 "POF WrErDlg"
{
    PageType = StandardDialog; ApplicationArea = All; SourceTable = "POF Row"; Caption = 'Cap WrErDlg';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Log.Add('N' + Rec.Name); Rec.Name := 'pre'; Error('boom'); end; trigger OnAfterGetCurrRecord() begin Log.Add('C' + Rec.Name); end;
    var Log: Codeunit "POF Log"; Other: Record "POF Row";
}
page 50119 "POF WrGeDlg"
{
    PageType = StandardDialog; ApplicationArea = All; SourceTable = "POF Row"; Caption = 'Cap WrGeDlg';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Log.Add('N' + Rec.Name); Rec.Name := 'pre' + Format(Log.First()); Other.Get('NOPE'); end; trigger OnAfterGetCurrRecord() begin Log.Add('C' + Rec.Name); end;
    var Log: Codeunit "POF Log"; Other: Record "POF Row";
}
page 50130 "POF TfP"
{
    PageType = StandardDialog; ApplicationArea = All; SourceTable = "POF Row"; Caption = 'Cap TfP';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Rec.TestField(Name); end;
    var Log: Codeunit "POF Log"; I: Integer;
}
page 50131 "POF TfE"
{
    PageType = StandardDialog; ApplicationArea = All; SourceTable = "POF Row"; Caption = 'Cap TfE';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    
    var Log: Codeunit "POF Log"; I: Integer;
}
pageextension 50141 "POF XTfE" extends "POF TfE" { trigger OnNewRecord(BelowxRec: Boolean) begin Rec.TestField(Name); end; var J: Integer; }
page 50132 "POF DvP"
{
    PageType = StandardDialog; ApplicationArea = All; SourceTable = "POF Row"; Caption = 'Cap DvP';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin I := 1 div I; end;
    var Log: Codeunit "POF Log"; I: Integer;
}
page 50133 "POF DvE"
{
    PageType = StandardDialog; ApplicationArea = All; SourceTable = "POF Row"; Caption = 'Cap DvE';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } } } }
    
    var Log: Codeunit "POF Log"; I: Integer;
}
pageextension 50143 "POF XDvE" extends "POF DvE" { trigger OnNewRecord(BelowxRec: Boolean) begin J := 1 div J; end; var J: Integer; }
page 50109 "POF Host" { PageType = Card; ApplicationArea = All; actions { area(Processing) { action(AN_FindDlg) { ApplicationArea = All; RunObject = page "POF FindDlg"; } action(AL_FindDlg) { ApplicationArea = All; RunObject = page "POF FindDlg"; RunPageLink = Name = const(''); } action(AV_FindDlg) { ApplicationArea = All; RunObject = page "POF FindDlg"; RunPageView = where(Name = const('')); } action(AN_FindNav) { ApplicationArea = All; RunObject = page "POF FindNav"; } action(AL_FindNav) { ApplicationArea = All; RunObject = page "POF FindNav"; RunPageLink = Name = const(''); } action(AV_FindNav) { ApplicationArea = All; RunObject = page "POF FindNav"; RunPageView = where(Name = const('')); } action(AN_FindCard) { ApplicationArea = All; RunObject = page "POF FindCard"; } action(AL_FindCard) { ApplicationArea = All; RunObject = page "POF FindCard"; RunPageLink = Name = const(''); } action(AV_FindCard) { ApplicationArea = All; RunObject = page "POF FindCard"; RunPageView = where(Name = const('')); } action(AC_ErrDlg) { ApplicationArea = All; RunObject = page "POF ErrDlg"; RunPageMode = Create; } action(AC_GetDlg) { ApplicationArea = All; RunObject = page "POF GetDlg"; RunPageMode = Create; } action(AC_OnceDlg) { ApplicationArea = All; RunObject = page "POF OnceDlg"; RunPageMode = Create; } action(AC_GeErDlg) { ApplicationArea = All; RunObject = page "POF GeErDlg"; RunPageMode = Create; } action(AC_GeTfDlg) { ApplicationArea = All; RunObject = page "POF GeTfDlg"; RunPageMode = Create; } action(AC_WrErDlg) { ApplicationArea = All; RunObject = page "POF WrErDlg"; RunPageMode = Create; } action(AC_WrGeDlg) { ApplicationArea = All; RunObject = page "POF WrGeDlg"; RunPageMode = Create; } action(AC_TfP) { ApplicationArea = All; RunObject = page "POF TfP"; RunPageMode = Create; } action(AC_TfE) { ApplicationArea = All; RunObject = page "POF TfE"; RunPageMode = Create; } action(AC_DvP) { ApplicationArea = All; RunObject = page "POF DvP"; RunPageMode = Create; } action(AC_DvE) { ApplicationArea = All; RunObject = page "POF DvE"; RunPageMode = Create; } } } }
codeunit 50100 "POF Tests"
{
    Subtype = Test;
    var Saw: Text; Log: Codeunit "POF Log";
    local procedure Clean(Rows: Boolean)
    var Row: Record "POF Row";
    begin
        Saw := ''; Row.DeleteAll(); if Rows then begin Row."No." := 'A'; Row.Insert(); Row."No." := 'B'; Row.Insert(); end; Commit(); ClearLastError(); Log.Clear();
    end;
    local procedure S(K: Text; V: Text) begin Saw += K + '=' + V + ';'; end;
    local procedure Done() begin S('last', GetLastErrorText()); Error('OBS %1', Saw); end;
    [Test]
    [HandlerFunctions('H_FindDlg')]
    procedure MV_E_FindDlg()
    var Pg: Page "POF FindDlg"; R: Record "POF Row";
    begin Clean(false); Pg.RunModal(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindDlg')]
    procedure MS_E_FindDlg()
    var Pg: Page "POF FindDlg"; R: Record "POF Row";
    begin Clean(false); Page.RunModal(Page::"POF FindDlg"); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindDlg')]
    procedure MB_E_FindDlg()
    var Pg: Page "POF FindDlg"; R: Record "POF Row";
    begin Clean(false); Page.RunModal(Page::"POF FindDlg", R); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindDlg')]
    procedure AN_E_FindDlg()
    var Host: TestPage "POF Host";
    begin Clean(false); Host.OpenEdit(); Host.AN_FindDlg.Invoke(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindDlg')]
    procedure AL_E_FindDlg()
    var Host: TestPage "POF Host";
    begin Clean(false); Host.OpenEdit(); Host.AL_FindDlg.Invoke(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindDlg')]
    procedure AV_E_FindDlg()
    var Host: TestPage "POF Host";
    begin Clean(false); Host.OpenEdit(); Host.AV_FindDlg.Invoke(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindDlg')]
    procedure MV_R_FindDlg()
    var Pg: Page "POF FindDlg"; R: Record "POF Row";
    begin Clean(true); Pg.RunModal(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindDlg')]
    procedure MS_R_FindDlg()
    var Pg: Page "POF FindDlg"; R: Record "POF Row";
    begin Clean(true); Page.RunModal(Page::"POF FindDlg"); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindDlg')]
    procedure MB_R_FindDlg()
    var Pg: Page "POF FindDlg"; R: Record "POF Row";
    begin Clean(true); Page.RunModal(Page::"POF FindDlg", R); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindDlg')]
    procedure AN_R_FindDlg()
    var Host: TestPage "POF Host";
    begin Clean(true); Host.OpenEdit(); Host.AN_FindDlg.Invoke(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindDlg')]
    procedure AL_R_FindDlg()
    var Host: TestPage "POF Host";
    begin Clean(true); Host.OpenEdit(); Host.AL_FindDlg.Invoke(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindDlg')]
    procedure AV_R_FindDlg()
    var Host: TestPage "POF Host";
    begin Clean(true); Host.OpenEdit(); Host.AV_FindDlg.Invoke(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindDlg')]
    procedure MSet_R_FindDlg()
    var Pg: Page "POF FindDlg"; R: Record "POF Row";
    begin Clean(true); R.Get('B'); Pg.SetRecord(R); Pg.RunModal(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindDlg')]
    procedure MTv_R_FindDlg()
    var Pg: Page "POF FindDlg"; R: Record "POF Row";
    begin Clean(true); R.SetRange("No.", 'B'); Pg.SetTableView(R); Pg.RunModal(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindNav')]
    procedure MV_E_FindNav()
    var Pg: Page "POF FindNav"; R: Record "POF Row";
    begin Clean(false); Pg.RunModal(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindNav')]
    procedure MS_E_FindNav()
    var Pg: Page "POF FindNav"; R: Record "POF Row";
    begin Clean(false); Page.RunModal(Page::"POF FindNav"); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindNav')]
    procedure MB_E_FindNav()
    var Pg: Page "POF FindNav"; R: Record "POF Row";
    begin Clean(false); Page.RunModal(Page::"POF FindNav", R); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindNav')]
    procedure AN_E_FindNav()
    var Host: TestPage "POF Host";
    begin Clean(false); Host.OpenEdit(); Host.AN_FindNav.Invoke(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindNav')]
    procedure AL_E_FindNav()
    var Host: TestPage "POF Host";
    begin Clean(false); Host.OpenEdit(); Host.AL_FindNav.Invoke(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindNav')]
    procedure AV_E_FindNav()
    var Host: TestPage "POF Host";
    begin Clean(false); Host.OpenEdit(); Host.AV_FindNav.Invoke(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindNav')]
    procedure MV_R_FindNav()
    var Pg: Page "POF FindNav"; R: Record "POF Row";
    begin Clean(true); Pg.RunModal(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindNav')]
    procedure MS_R_FindNav()
    var Pg: Page "POF FindNav"; R: Record "POF Row";
    begin Clean(true); Page.RunModal(Page::"POF FindNav"); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindNav')]
    procedure MB_R_FindNav()
    var Pg: Page "POF FindNav"; R: Record "POF Row";
    begin Clean(true); Page.RunModal(Page::"POF FindNav", R); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindNav')]
    procedure AN_R_FindNav()
    var Host: TestPage "POF Host";
    begin Clean(true); Host.OpenEdit(); Host.AN_FindNav.Invoke(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindNav')]
    procedure AL_R_FindNav()
    var Host: TestPage "POF Host";
    begin Clean(true); Host.OpenEdit(); Host.AL_FindNav.Invoke(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindNav')]
    procedure AV_R_FindNav()
    var Host: TestPage "POF Host";
    begin Clean(true); Host.OpenEdit(); Host.AV_FindNav.Invoke(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindNav')]
    procedure MSet_R_FindNav()
    var Pg: Page "POF FindNav"; R: Record "POF Row";
    begin Clean(true); R.Get('B'); Pg.SetRecord(R); Pg.RunModal(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindNav')]
    procedure MTv_R_FindNav()
    var Pg: Page "POF FindNav"; R: Record "POF Row";
    begin Clean(true); R.SetRange("No.", 'B'); Pg.SetTableView(R); Pg.RunModal(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindCard')]
    procedure MV_E_FindCard()
    var Pg: Page "POF FindCard"; R: Record "POF Row";
    begin Clean(false); Pg.RunModal(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindCard')]
    procedure MS_E_FindCard()
    var Pg: Page "POF FindCard"; R: Record "POF Row";
    begin Clean(false); Page.RunModal(Page::"POF FindCard"); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindCard')]
    procedure MB_E_FindCard()
    var Pg: Page "POF FindCard"; R: Record "POF Row";
    begin Clean(false); Page.RunModal(Page::"POF FindCard", R); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindCard')]
    procedure MV_R_FindCard()
    var Pg: Page "POF FindCard"; R: Record "POF Row";
    begin Clean(true); Pg.RunModal(); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindCard')]
    procedure MS_R_FindCard()
    var Pg: Page "POF FindCard"; R: Record "POF Row";
    begin Clean(true); Page.RunModal(Page::"POF FindCard"); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_FindCard')]
    procedure MB_R_FindCard()
    var Pg: Page "POF FindCard"; R: Record "POF Row";
    begin Clean(true); Page.RunModal(Page::"POF FindCard", R); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_ErrDlg')]
    procedure AC_E_ErrDlg()
    var Host: TestPage "POF Host"; R: Record "POF Row";
    begin Clean(false); Host.OpenEdit(); Host.AC_ErrDlg.Invoke(); S('rows', Format(R.Count())); if R.Get('NEW') then S('stored', R.Name); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_ErrDlg')]
    procedure AC_R_ErrDlg()
    var Host: TestPage "POF Host"; R: Record "POF Row";
    begin Clean(true); Host.OpenEdit(); Host.AC_ErrDlg.Invoke(); S('rows', Format(R.Count())); if R.Get('NEW') then S('stored', R.Name); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_GetDlg')]
    procedure AC_E_GetDlg()
    var Host: TestPage "POF Host"; R: Record "POF Row";
    begin Clean(false); Host.OpenEdit(); Host.AC_GetDlg.Invoke(); S('rows', Format(R.Count())); if R.Get('NEW') then S('stored', R.Name); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_GetDlg')]
    procedure AC_R_GetDlg()
    var Host: TestPage "POF Host"; R: Record "POF Row";
    begin Clean(true); Host.OpenEdit(); Host.AC_GetDlg.Invoke(); S('rows', Format(R.Count())); if R.Get('NEW') then S('stored', R.Name); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_OnceDlg')]
    procedure AC_E_OnceDlg()
    var Host: TestPage "POF Host"; R: Record "POF Row";
    begin Clean(false); Host.OpenEdit(); Host.AC_OnceDlg.Invoke(); S('rows', Format(R.Count())); if R.Get('NEW') then S('stored', R.Name); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_OnceDlg')]
    procedure AC_R_OnceDlg()
    var Host: TestPage "POF Host"; R: Record "POF Row";
    begin Clean(true); Host.OpenEdit(); Host.AC_OnceDlg.Invoke(); S('rows', Format(R.Count())); if R.Get('NEW') then S('stored', R.Name); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_GeErDlg')]
    procedure AC_E_GeErDlg()
    var Host: TestPage "POF Host"; R: Record "POF Row";
    begin Clean(false); Host.OpenEdit(); Host.AC_GeErDlg.Invoke(); S('rows', Format(R.Count())); if R.Get('NEW') then S('stored', R.Name); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_GeErDlg')]
    procedure AC_R_GeErDlg()
    var Host: TestPage "POF Host"; R: Record "POF Row";
    begin Clean(true); Host.OpenEdit(); Host.AC_GeErDlg.Invoke(); S('rows', Format(R.Count())); if R.Get('NEW') then S('stored', R.Name); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_GeTfDlg')]
    procedure AC_E_GeTfDlg()
    var Host: TestPage "POF Host"; R: Record "POF Row";
    begin Clean(false); Host.OpenEdit(); Host.AC_GeTfDlg.Invoke(); S('rows', Format(R.Count())); if R.Get('NEW') then S('stored', R.Name); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_GeTfDlg')]
    procedure AC_R_GeTfDlg()
    var Host: TestPage "POF Host"; R: Record "POF Row";
    begin Clean(true); Host.OpenEdit(); Host.AC_GeTfDlg.Invoke(); S('rows', Format(R.Count())); if R.Get('NEW') then S('stored', R.Name); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_WrErDlg')]
    procedure AC_E_WrErDlg()
    var Host: TestPage "POF Host"; R: Record "POF Row";
    begin Clean(false); Host.OpenEdit(); Host.AC_WrErDlg.Invoke(); S('rows', Format(R.Count())); if R.Get('NEW') then S('stored', R.Name); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_WrErDlg')]
    procedure AC_R_WrErDlg()
    var Host: TestPage "POF Host"; R: Record "POF Row";
    begin Clean(true); Host.OpenEdit(); Host.AC_WrErDlg.Invoke(); S('rows', Format(R.Count())); if R.Get('NEW') then S('stored', R.Name); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_WrGeDlg')]
    procedure AC_E_WrGeDlg()
    var Host: TestPage "POF Host"; R: Record "POF Row";
    begin Clean(false); Host.OpenEdit(); Host.AC_WrGeDlg.Invoke(); S('rows', Format(R.Count())); if R.Get('NEW') then S('stored', R.Name); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_WrGeDlg')]
    procedure AC_R_WrGeDlg()
    var Host: TestPage "POF Host"; R: Record "POF Row";
    begin Clean(true); Host.OpenEdit(); Host.AC_WrGeDlg.Invoke(); S('rows', Format(R.Count())); if R.Get('NEW') then S('stored', R.Name); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_TfP')]
    procedure K_MH_TfP()
    var Pg: Page "POF TfP";
    begin Clean(false); asserterror Pg.RunModal(); S('text', GetLastErrorText()); S('textx', GetLastErrorText(true)); S('code', GetLastErrorCode()); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_TfP')]
    procedure K_AC_TfP()
    var Host: TestPage "POF Host";
    begin Clean(false); Host.OpenEdit(); asserterror Host.AC_TfP.Invoke(); S('text', GetLastErrorText()); S('textx', GetLastErrorText(true)); S('code', GetLastErrorCode()); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_TfE')]
    procedure K_MH_TfE()
    var Pg: Page "POF TfE";
    begin Clean(false); asserterror Pg.RunModal(); S('text', GetLastErrorText()); S('textx', GetLastErrorText(true)); S('code', GetLastErrorCode()); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_TfE')]
    procedure K_AC_TfE()
    var Host: TestPage "POF Host";
    begin Clean(false); Host.OpenEdit(); asserterror Host.AC_TfE.Invoke(); S('text', GetLastErrorText()); S('textx', GetLastErrorText(true)); S('code', GetLastErrorCode()); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_DvP')]
    procedure K_MH_DvP()
    var Pg: Page "POF DvP";
    begin Clean(false); asserterror Pg.RunModal(); S('text', GetLastErrorText()); S('textx', GetLastErrorText(true)); S('code', GetLastErrorCode()); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_DvP')]
    procedure K_AC_DvP()
    var Host: TestPage "POF Host";
    begin Clean(false); Host.OpenEdit(); asserterror Host.AC_DvP.Invoke(); S('text', GetLastErrorText()); S('textx', GetLastErrorText(true)); S('code', GetLastErrorCode()); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_DvE')]
    procedure K_MH_DvE()
    var Pg: Page "POF DvE";
    begin Clean(false); asserterror Pg.RunModal(); S('text', GetLastErrorText()); S('textx', GetLastErrorText(true)); S('code', GetLastErrorCode()); S('log', Log.Get()); Done(); end;
    [Test]
    [HandlerFunctions('H_DvE')]
    procedure K_AC_DvE()
    var Host: TestPage "POF Host";
    begin Clean(false); Host.OpenEdit(); asserterror Host.AC_DvE.Invoke(); S('text', GetLastErrorText()); S('textx', GetLastErrorText(true)); S('code', GetLastErrorCode()); S('log', Log.Get()); Done(); end;
    [Test]
    procedure OE_E_WrErDlg()
    var T: TestPage "POF WrErDlg";
    begin Clean(false); T.OpenEdit(); S('no', T."No.".Value()); S('name', T.NameF.Value()); S('log', Log.Get()); Done(); end;
    [Test]
    procedure OE_E_WrGeDlg()
    var T: TestPage "POF WrGeDlg";
    begin Clean(false); T.OpenEdit(); S('no', T."No.".Value()); S('name', T.NameF.Value()); S('log', Log.Get()); Done(); end;
    [Test]
    procedure OE_E_OnceDlg()
    var T: TestPage "POF OnceDlg";
    begin Clean(false); T.OpenEdit(); S('no', T."No.".Value()); S('name', T.NameF.Value()); S('log', Log.Get()); Done(); end;
    [ModalPageHandler] procedure H_FindDlg(var T: TestPage "POF FindDlg") begin S('no', T."No.".Value()); S('nameE', Format(T.NameF.Editable())); end;
    [ModalPageHandler] procedure H_FindNav(var T: TestPage "POF FindNav") begin S('no', T."No.".Value()); S('nameE', Format(T.NameF.Editable())); end;
    [ModalPageHandler] procedure H_FindCard(var T: TestPage "POF FindCard") begin S('no', T."No.".Value()); S('nameE', Format(T.NameF.Editable())); end;
    [ModalPageHandler] procedure H_ErrDlg(var T: TestPage "POF ErrDlg") begin S('no', T."No.".Value()); S('name', T.NameF.Value()); S('nameE', Format(T.NameF.Editable())); T."No.".SetValue('NEW'); S('name', T.NameF.Value()); end;
    [ModalPageHandler] procedure H_GetDlg(var T: TestPage "POF GetDlg") begin S('no', T."No.".Value()); S('name', T.NameF.Value()); S('nameE', Format(T.NameF.Editable())); T."No.".SetValue('NEW'); S('name', T.NameF.Value()); end;
    [ModalPageHandler] procedure H_OnceDlg(var T: TestPage "POF OnceDlg") begin S('no', T."No.".Value()); S('name', T.NameF.Value()); S('nameE', Format(T.NameF.Editable())); T."No.".SetValue('NEW'); S('name', T.NameF.Value()); end;
    [ModalPageHandler] procedure H_GeErDlg(var T: TestPage "POF GeErDlg") begin S('no', T."No.".Value()); S('name', T.NameF.Value()); S('nameE', Format(T.NameF.Editable())); T."No.".SetValue('NEW'); S('name', T.NameF.Value()); end;
    [ModalPageHandler] procedure H_GeTfDlg(var T: TestPage "POF GeTfDlg") begin S('no', T."No.".Value()); S('name', T.NameF.Value()); S('nameE', Format(T.NameF.Editable())); T."No.".SetValue('NEW'); S('name', T.NameF.Value()); end;
    [ModalPageHandler] procedure H_WrErDlg(var T: TestPage "POF WrErDlg") begin S('no', T."No.".Value()); S('name', T.NameF.Value()); S('nameE', Format(T.NameF.Editable())); T."No.".SetValue('NEW'); S('name', T.NameF.Value()); end;
    [ModalPageHandler] procedure H_WrGeDlg(var T: TestPage "POF WrGeDlg") begin S('no', T."No.".Value()); S('name', T.NameF.Value()); S('nameE', Format(T.NameF.Editable())); T."No.".SetValue('NEW'); S('name', T.NameF.Value()); end;
    [ModalPageHandler] procedure H_TfP(var T: TestPage "POF TfP") begin S('no', T."No.".Value()); S('name', T.NameF.Value()); S('nameE', Format(T.NameF.Editable())); T."No.".SetValue('NEW'); S('name', T.NameF.Value()); end;
    [ModalPageHandler] procedure H_TfE(var T: TestPage "POF TfE") begin S('no', T."No.".Value()); S('name', T.NameF.Value()); S('nameE', Format(T.NameF.Editable())); T."No.".SetValue('NEW'); S('name', T.NameF.Value()); end;
    [ModalPageHandler] procedure H_DvP(var T: TestPage "POF DvP") begin S('no', T."No.".Value()); S('name', T.NameF.Value()); S('nameE', Format(T.NameF.Editable())); T."No.".SetValue('NEW'); S('name', T.NameF.Value()); end;
    [ModalPageHandler] procedure H_DvE(var T: TestPage "POF DvE") begin S('no', T."No.".Value()); S('name', T.NameF.Value()); S('nameE', Format(T.NameF.Editable())); T."No.".SetValue('NEW'); S('name', T.NameF.Value()); end;
}
