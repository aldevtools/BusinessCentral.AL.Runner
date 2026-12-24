table 50100 "POM Row"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
codeunit 50101 "POM Count"
{
    SingleInstance = true;
    var N: Integer;
    procedure Add() begin N += 1; end;
    procedure Get(): Integer begin exit(N); end;
    procedure Reset() begin N := 0; end;
}
page 50109 "POM Sub"
{
    PageType = ListPart; ApplicationArea = All; SourceTable = "POM Row";
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
}
page 50110 "POM ErrTDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Error('boom'); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50111 "POM ErrTCapDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap ErrTDlg';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Error('boom'); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50112 "POM ErrEDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Error(''); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50113 "POM ErrECapDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap ErrEDlg';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Error(''); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50114 "POM TfDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Rec.TestField(Name); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50115 "POM TfCapDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap TfDlg';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Rec.TestField(Name); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50116 "POM ErrTInsOffDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    InsertAllowed = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Error('boom'); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50117 "POM ErrTModOffDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    ModifyAllowed = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Error('boom'); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50118 "POM ErrTRoDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Editable = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Error('boom'); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50119 "POM SubDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50120 "POM XErrDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
pageextension 50311 "POM XErrDlg E" extends "POM XErrDlg" { trigger OnNewRecord(BelowxRec: Boolean) begin Error('ext boom'); end; }
page 50121 "POM StvDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    SourceTableView = where(Name = const('ZZZ'));
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50122 "POM FltDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    trigger OnOpenPage() begin Rec.SetRange(Name, 'ZZZ'); end;
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50123 "POM TmpDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    SourceTableTemporary = true;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50124 "POM PartDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } part(Lines; "POM Sub") { ApplicationArea = All; SubPageLink = "No." = field("No."); } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50125 "POM DelDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    DelayedInsert = true;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50126 "POM RepDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50127 "POM XFDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Editable = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
pageextension 50318 "POM XFDlg E" extends "POM XFDlg" { Editable = true; }
page 50128 "POM Dlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50129 "POM InsOffDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    InsertAllowed = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50130 "POM ModOffDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    ModifyAllowed = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50131 "POM RoDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Editable = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50132 "POM ErrTNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Error('boom'); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50133 "POM ErrTCapNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap ErrTNav';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Error('boom'); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50134 "POM ErrENav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Error(''); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50135 "POM ErrECapNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap ErrENav';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Error(''); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50136 "POM TfNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Rec.TestField(Name); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50137 "POM TfCapNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap TfNav';
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Rec.TestField(Name); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50138 "POM ErrTInsOffNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    InsertAllowed = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Error('boom'); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50139 "POM ErrTModOffNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    ModifyAllowed = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Error('boom'); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50140 "POM ErrTRoNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Editable = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW'; Error('boom'); end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50141 "POM SubNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50142 "POM XErrNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
pageextension 50333 "POM XErrNav E" extends "POM XErrNav" { trigger OnNewRecord(BelowxRec: Boolean) begin Error('ext boom'); end; }
page 50143 "POM StvNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    SourceTableView = where(Name = const('ZZZ'));
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50144 "POM FltNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    trigger OnOpenPage() begin Rec.SetRange(Name, 'ZZZ'); end;
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50145 "POM TmpNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    SourceTableTemporary = true;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50146 "POM PartNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } } part(Lines; "POM Sub") { ApplicationArea = All; SubPageLink = "No." = field("No."); } } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50147 "POM DelNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    DelayedInsert = true;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50148 "POM RepNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50149 "POM XFNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Editable = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
pageextension 50340 "POM XFNav E" extends "POM XFNav" { Editable = true; }
page 50150 "POM Nav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50151 "POM InsOffNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    InsertAllowed = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50152 "POM ModOffNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    ModifyAllowed = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50153 "POM RoNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Editable = false;
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; } }  } }
    trigger OnNewRecord(BelowxRec: Boolean) begin Cnt.Add(); Note := 'NEW';  end;
    
    var Note: Text[30]; Cnt: Codeunit "POM Count";
}
page 50290 "POM Launch"
{
    PageType = Card; ApplicationArea = All;
    layout { area(Content) { group(G) { field(X; X) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(ADlg) { ApplicationArea = All; RunObject = page "POM Dlg"; RunPageMode = Create; } action(AInsOffDlg) { ApplicationArea = All; RunObject = page "POM InsOffDlg"; RunPageMode = Create; } action(AModOffDlg) { ApplicationArea = All; RunObject = page "POM ModOffDlg"; RunPageMode = Create; } action(ARoDlg) { ApplicationArea = All; RunObject = page "POM RoDlg"; RunPageMode = Create; } action(AXFDlg) { ApplicationArea = All; RunObject = page "POM XFDlg"; RunPageMode = Create; } action(ANav) { ApplicationArea = All; RunObject = page "POM Nav"; RunPageMode = Create; } action(AInsOffNav) { ApplicationArea = All; RunObject = page "POM InsOffNav"; RunPageMode = Create; } action(AModOffNav) { ApplicationArea = All; RunObject = page "POM ModOffNav"; RunPageMode = Create; } action(ARoNav) { ApplicationArea = All; RunObject = page "POM RoNav"; RunPageMode = Create; } action(AXFNav) { ApplicationArea = All; RunObject = page "POM XFNav"; RunPageMode = Create; } } }
    var X: Integer;
}
codeunit 50100 "POM Tests"
{
    Subtype = Test;
    var Saw: Text; Cnt: Codeunit "POM Count";
    local procedure Check(Expected: Text)
    begin
        if Saw <> Expected then Error('OBS %1', Saw);
    end;
    local procedure Clean()
    var Row: Record "POM Row";
    begin
        Saw := ''; Row.DeleteAll(); Commit(); Cnt.Reset(); ClearLastError();
    end;
    local procedure Init()
    var Row: Record "POM Row";
    begin
        Clean(); Row."No." := 'R1'; Row.Name := 'First'; Row.Insert(); Row."No." := 'R2'; Row.Name := 'Second'; Row.Insert(); Commit();
    end;
    local procedure InitZ()
    var Row: Record "POM Row";
    begin
        Init(); Row."No." := 'R3'; Row.Name := 'ZZZ'; Row.Insert(); Commit();
    end;
    local procedure S(What: Text; Value: Variant) begin Saw += What + '=' + Format(Value) + ';'; end;
    local procedure E(What: Text) begin Saw += What + '=ERR[' + GetLastErrorText() + '];'; end;
    [Test]
    procedure Empty_OpenNew_ErrTDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrTDlg";
    begin
        Clean(); if not TOpenNew_ErrTDlg(P) then E('open') else begin R_ErrTDlg(P); W_ErrTDlg(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_ErrTDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrTDlg";
    begin
        Clean(); if not TOpenEdit_ErrTDlg(P) then E('open') else begin R_ErrTDlg(P); W_ErrTDlg(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_ErrTDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrTDlg";
    begin
        Clean(); if not TOpenView_ErrTDlg(P) then E('open') else begin R_ErrTDlg(P); W_ErrTDlg(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_ErrTDlg()
    var Row: Record "POM Row"; Pg: Page "POM ErrTDlg"; P: TestPage "POM ErrTDlg";
    begin
        Clean(); P.Trap(); if not TryRun_ErrTDlg(Pg) then E('run') else begin R_ErrTDlg(P); W_ErrTDlg(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_ErrTDlg')]
    procedure Empty_Modal_ErrTDlg()
    var Row: Record "POM Row"; Pg: Page "POM ErrTDlg";
    begin
        Clean(); if not TryModal_ErrTDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_ErrTCapDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrTCapDlg";
    begin
        Clean(); if not TOpenNew_ErrTCapDlg(P) then E('open') else begin R_ErrTCapDlg(P); W_ErrTCapDlg(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap ErrTDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_ErrTCapDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrTCapDlg";
    begin
        Clean(); if not TOpenEdit_ErrTCapDlg(P) then E('open') else begin R_ErrTCapDlg(P); W_ErrTCapDlg(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap ErrTDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_ErrTCapDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrTCapDlg";
    begin
        Clean(); if not TOpenView_ErrTCapDlg(P) then E('open') else begin R_ErrTCapDlg(P); W_ErrTCapDlg(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap ErrTDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_ErrTCapDlg()
    var Row: Record "POM Row"; Pg: Page "POM ErrTCapDlg"; P: TestPage "POM ErrTCapDlg";
    begin
        Clean(); P.Trap(); if not TryRun_ErrTCapDlg(Pg) then E('run') else begin R_ErrTCapDlg(P); W_ErrTCapDlg(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap ErrTDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_ErrTCapDlg')]
    procedure Empty_Modal_ErrTCapDlg()
    var Row: Record "POM Row"; Pg: Page "POM ErrTCapDlg";
    begin
        Clean(); if not TryModal_ErrTCapDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap ErrTDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_ErrEDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrEDlg";
    begin
        Clean(); if not TOpenNew_ErrEDlg(P) then E('open') else begin R_ErrEDlg(P); W_ErrEDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM ErrEDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_ErrEDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrEDlg";
    begin
        Clean(); if not TOpenEdit_ErrEDlg(P) then E('open') else begin R_ErrEDlg(P); W_ErrEDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM ErrEDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_ErrEDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrEDlg";
    begin
        Clean(); if not TOpenView_ErrEDlg(P) then E('open') else begin R_ErrEDlg(P); W_ErrEDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM ErrEDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_ErrEDlg()
    var Row: Record "POM Row"; Pg: Page "POM ErrEDlg"; P: TestPage "POM ErrEDlg";
    begin
        Clean(); P.Trap(); if not TryRun_ErrEDlg(Pg) then E('run') else begin R_ErrEDlg(P); W_ErrEDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM ErrEDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_ErrEDlg')]
    procedure Empty_Modal_ErrEDlg()
    var Row: Record "POM Row"; Pg: Page "POM ErrEDlg";
    begin
        Clean(); if not TryModal_ErrEDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM ErrEDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_ErrECapDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrECapDlg";
    begin
        Clean(); if not TOpenNew_ErrECapDlg(P) then E('open') else begin R_ErrECapDlg(P); W_ErrECapDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap ErrEDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_ErrECapDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrECapDlg";
    begin
        Clean(); if not TOpenEdit_ErrECapDlg(P) then E('open') else begin R_ErrECapDlg(P); W_ErrECapDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap ErrEDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_ErrECapDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrECapDlg";
    begin
        Clean(); if not TOpenView_ErrECapDlg(P) then E('open') else begin R_ErrECapDlg(P); W_ErrECapDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap ErrEDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_ErrECapDlg()
    var Row: Record "POM Row"; Pg: Page "POM ErrECapDlg"; P: TestPage "POM ErrECapDlg";
    begin
        Clean(); P.Trap(); if not TryRun_ErrECapDlg(Pg) then E('run') else begin R_ErrECapDlg(P); W_ErrECapDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap ErrEDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_ErrECapDlg')]
    procedure Empty_Modal_ErrECapDlg()
    var Row: Record "POM Row"; Pg: Page "POM ErrECapDlg";
    begin
        Clean(); if not TryModal_ErrECapDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap ErrEDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_TfDlg()
    var Row: Record "POM Row"; P: TestPage "POM TfDlg";
    begin
        Clean(); if not TOpenNew_TfDlg(P) then E('open') else begin R_TfDlg(P); W_TfDlg(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Empty_OpenEdit_TfDlg()
    var Row: Record "POM Row"; P: TestPage "POM TfDlg";
    begin
        Clean(); if not TOpenEdit_TfDlg(P) then E('open') else begin R_TfDlg(P); W_TfDlg(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Empty_OpenView_TfDlg()
    var Row: Record "POM Row"; P: TestPage "POM TfDlg";
    begin
        Clean(); if not TOpenView_TfDlg(P) then E('open') else begin R_TfDlg(P); W_TfDlg(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Empty_Run_TfDlg()
    var Row: Record "POM Row"; Pg: Page "POM TfDlg"; P: TestPage "POM TfDlg";
    begin
        Clean(); P.Trap(); if not TryRun_TfDlg(Pg) then E('run') else begin R_TfDlg(P); W_TfDlg(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_TfDlg')]
    procedure Empty_Modal_TfDlg()
    var Row: Record "POM Row"; Pg: Page "POM TfDlg";
    begin
        Clean(); if not TryModal_TfDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('run=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_TfCapDlg()
    var Row: Record "POM Row"; P: TestPage "POM TfCapDlg";
    begin
        Clean(); if not TOpenNew_TfCapDlg(P) then E('open') else begin R_TfCapDlg(P); W_TfCapDlg(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Empty_OpenEdit_TfCapDlg()
    var Row: Record "POM Row"; P: TestPage "POM TfCapDlg";
    begin
        Clean(); if not TOpenEdit_TfCapDlg(P) then E('open') else begin R_TfCapDlg(P); W_TfCapDlg(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Empty_OpenView_TfCapDlg()
    var Row: Record "POM Row"; P: TestPage "POM TfCapDlg";
    begin
        Clean(); if not TOpenView_TfCapDlg(P) then E('open') else begin R_TfCapDlg(P); W_TfCapDlg(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Empty_Run_TfCapDlg()
    var Row: Record "POM Row"; Pg: Page "POM TfCapDlg"; P: TestPage "POM TfCapDlg";
    begin
        Clean(); P.Trap(); if not TryRun_TfCapDlg(Pg) then E('run') else begin R_TfCapDlg(P); W_TfCapDlg(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_TfCapDlg')]
    procedure Empty_Modal_TfCapDlg()
    var Row: Record "POM Row"; Pg: Page "POM TfCapDlg";
    begin
        Clean(); if not TryModal_TfCapDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('run=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_ErrTInsOffDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrTInsOffDlg";
    begin
        Clean(); if not TOpenNew_ErrTInsOffDlg(P) then E('open') else begin R_ErrTInsOffDlg(P); W_ErrTInsOffDlg(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTInsOffDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_ErrTInsOffDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrTInsOffDlg";
    begin
        Clean(); if not TOpenEdit_ErrTInsOffDlg(P) then E('open') else begin R_ErrTInsOffDlg(P); W_ErrTInsOffDlg(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTInsOffDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_ErrTInsOffDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrTInsOffDlg";
    begin
        Clean(); if not TOpenView_ErrTInsOffDlg(P) then E('open') else begin R_ErrTInsOffDlg(P); W_ErrTInsOffDlg(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTInsOffDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_ErrTInsOffDlg()
    var Row: Record "POM Row"; Pg: Page "POM ErrTInsOffDlg"; P: TestPage "POM ErrTInsOffDlg";
    begin
        Clean(); P.Trap(); if not TryRun_ErrTInsOffDlg(Pg) then E('run') else begin R_ErrTInsOffDlg(P); W_ErrTInsOffDlg(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTInsOffDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_ErrTInsOffDlg')]
    procedure Empty_Modal_ErrTInsOffDlg()
    var Row: Record "POM Row"; Pg: Page "POM ErrTInsOffDlg";
    begin
        Clean(); if not TryModal_ErrTInsOffDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTInsOffDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_ErrTModOffDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrTModOffDlg";
    begin
        Clean(); if not TOpenNew_ErrTModOffDlg(P) then E('open') else begin R_ErrTModOffDlg(P); W_ErrTModOffDlg(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTModOffDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_ErrTModOffDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrTModOffDlg";
    begin
        Clean(); if not TOpenEdit_ErrTModOffDlg(P) then E('open') else begin R_ErrTModOffDlg(P); W_ErrTModOffDlg(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTModOffDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_ErrTModOffDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrTModOffDlg";
    begin
        Clean(); if not TOpenView_ErrTModOffDlg(P) then E('open') else begin R_ErrTModOffDlg(P); W_ErrTModOffDlg(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTModOffDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_ErrTModOffDlg()
    var Row: Record "POM Row"; Pg: Page "POM ErrTModOffDlg"; P: TestPage "POM ErrTModOffDlg";
    begin
        Clean(); P.Trap(); if not TryRun_ErrTModOffDlg(Pg) then E('run') else begin R_ErrTModOffDlg(P); W_ErrTModOffDlg(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTModOffDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_ErrTModOffDlg')]
    procedure Empty_Modal_ErrTModOffDlg()
    var Row: Record "POM Row"; Pg: Page "POM ErrTModOffDlg";
    begin
        Clean(); if not TryModal_ErrTModOffDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTModOffDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_ErrTRoDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrTRoDlg";
    begin
        Clean(); if not TOpenNew_ErrTRoDlg(P) then E('open') else begin R_ErrTRoDlg(P); W_ErrTRoDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=No;cap=POM ErrTRoDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=0;');
    end;
    [Test]
    procedure Empty_OpenEdit_ErrTRoDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrTRoDlg";
    begin
        Clean(); if not TOpenEdit_ErrTRoDlg(P) then E('open') else begin R_ErrTRoDlg(P); W_ErrTRoDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=No;cap=POM ErrTRoDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=0;');
    end;
    [Test]
    procedure Empty_OpenView_ErrTRoDlg()
    var Row: Record "POM Row"; P: TestPage "POM ErrTRoDlg";
    begin
        Clean(); if not TOpenView_ErrTRoDlg(P) then E('open') else begin R_ErrTRoDlg(P); W_ErrTRoDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=No;cap=POM ErrTRoDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=0;');
    end;
    [Test]
    procedure Empty_Run_ErrTRoDlg()
    var Row: Record "POM Row"; Pg: Page "POM ErrTRoDlg"; P: TestPage "POM ErrTRoDlg";
    begin
        Clean(); P.Trap(); if not TryRun_ErrTRoDlg(Pg) then E('run') else begin R_ErrTRoDlg(P); W_ErrTRoDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=No;cap=POM ErrTRoDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_ErrTRoDlg')]
    procedure Empty_Modal_ErrTRoDlg()
    var Row: Record "POM Row"; Pg: Page "POM ErrTRoDlg";
    begin
        Clean(); if not TryModal_ErrTRoDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=No;cap=POM ErrTRoDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=0;');
    end;
    [Test]
    procedure Empty_OpenNew_SubDlg()
    var Row: Record "POM Row"; P: TestPage "POM SubDlg";
    begin
        Clean(); if not TOpenNew_SubDlg(P) then E('open') else begin R_SubDlg(P); W_SubDlg(P); end;
        S('n', Cnt.Get());
        Check('last=sub boom;n0=1;pe=Yes;cap=POM SubDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_SubDlg()
    var Row: Record "POM Row"; P: TestPage "POM SubDlg";
    begin
        Clean(); if not TOpenEdit_SubDlg(P) then E('open') else begin R_SubDlg(P); W_SubDlg(P); end;
        S('n', Cnt.Get());
        Check('last=sub boom;n0=1;pe=Yes;cap=POM SubDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_SubDlg()
    var Row: Record "POM Row"; P: TestPage "POM SubDlg";
    begin
        Clean(); if not TOpenView_SubDlg(P) then E('open') else begin R_SubDlg(P); W_SubDlg(P); end;
        S('n', Cnt.Get());
        Check('last=sub boom;n0=1;pe=Yes;cap=POM SubDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_SubDlg()
    var Row: Record "POM Row"; Pg: Page "POM SubDlg"; P: TestPage "POM SubDlg";
    begin
        Clean(); P.Trap(); if not TryRun_SubDlg(Pg) then E('run') else begin R_SubDlg(P); W_SubDlg(P); end;
        S('n', Cnt.Get());
        Check('last=sub boom;n0=1;pe=Yes;cap=POM SubDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_SubDlg')]
    procedure Empty_Modal_SubDlg()
    var Row: Record "POM Row"; Pg: Page "POM SubDlg";
    begin
        Clean(); if not TryModal_SubDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=sub boom;n0=1;pe=Yes;cap=POM SubDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_XErrDlg()
    var Row: Record "POM Row"; P: TestPage "POM XErrDlg";
    begin
        Clean(); if not TOpenNew_XErrDlg(P) then E('open') else begin R_XErrDlg(P); W_XErrDlg(P); end;
        S('n', Cnt.Get());
        Check('last=ext boom;n0=1;pe=Yes;cap=POM XErrDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_XErrDlg()
    var Row: Record "POM Row"; P: TestPage "POM XErrDlg";
    begin
        Clean(); if not TOpenEdit_XErrDlg(P) then E('open') else begin R_XErrDlg(P); W_XErrDlg(P); end;
        S('n', Cnt.Get());
        Check('last=ext boom;n0=1;pe=Yes;cap=POM XErrDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_XErrDlg()
    var Row: Record "POM Row"; P: TestPage "POM XErrDlg";
    begin
        Clean(); if not TOpenView_XErrDlg(P) then E('open') else begin R_XErrDlg(P); W_XErrDlg(P); end;
        S('n', Cnt.Get());
        Check('last=ext boom;n0=1;pe=Yes;cap=POM XErrDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_XErrDlg()
    var Row: Record "POM Row"; Pg: Page "POM XErrDlg"; P: TestPage "POM XErrDlg";
    begin
        Clean(); P.Trap(); if not TryRun_XErrDlg(Pg) then E('run') else begin R_XErrDlg(P); W_XErrDlg(P); end;
        S('n', Cnt.Get());
        Check('last=ext boom;n0=1;pe=Yes;cap=POM XErrDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_XErrDlg')]
    procedure Empty_Modal_XErrDlg()
    var Row: Record "POM Row"; Pg: Page "POM XErrDlg";
    begin
        Clean(); if not TryModal_XErrDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=ext boom;n0=1;pe=Yes;cap=POM XErrDlg;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_ErrTNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrTNav";
    begin
        Clean(); if not TOpenNew_ErrTNav(P) then E('open') else begin R_ErrTNav(P); W_ErrTNav(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_ErrTNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrTNav";
    begin
        Clean(); if not TOpenEdit_ErrTNav(P) then E('open') else begin R_ErrTNav(P); W_ErrTNav(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_ErrTNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrTNav";
    begin
        Clean(); if not TOpenView_ErrTNav(P) then E('open') else begin R_ErrTNav(P); W_ErrTNav(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_ErrTNav()
    var Row: Record "POM Row"; Pg: Page "POM ErrTNav"; P: TestPage "POM ErrTNav";
    begin
        Clean(); P.Trap(); if not TryRun_ErrTNav(Pg) then E('run') else begin R_ErrTNav(P); W_ErrTNav(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_ErrTNav')]
    procedure Empty_Modal_ErrTNav()
    var Row: Record "POM Row"; Pg: Page "POM ErrTNav";
    begin
        Clean(); if not TryModal_ErrTNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_ErrTCapNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrTCapNav";
    begin
        Clean(); if not TOpenNew_ErrTCapNav(P) then E('open') else begin R_ErrTCapNav(P); W_ErrTCapNav(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap ErrTNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_ErrTCapNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrTCapNav";
    begin
        Clean(); if not TOpenEdit_ErrTCapNav(P) then E('open') else begin R_ErrTCapNav(P); W_ErrTCapNav(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap ErrTNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_ErrTCapNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrTCapNav";
    begin
        Clean(); if not TOpenView_ErrTCapNav(P) then E('open') else begin R_ErrTCapNav(P); W_ErrTCapNav(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap ErrTNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_ErrTCapNav()
    var Row: Record "POM Row"; Pg: Page "POM ErrTCapNav"; P: TestPage "POM ErrTCapNav";
    begin
        Clean(); P.Trap(); if not TryRun_ErrTCapNav(Pg) then E('run') else begin R_ErrTCapNav(P); W_ErrTCapNav(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap ErrTNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_ErrTCapNav')]
    procedure Empty_Modal_ErrTCapNav()
    var Row: Record "POM Row"; Pg: Page "POM ErrTCapNav";
    begin
        Clean(); if not TryModal_ErrTCapNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap ErrTNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_ErrENav()
    var Row: Record "POM Row"; P: TestPage "POM ErrENav";
    begin
        Clean(); if not TOpenNew_ErrENav(P) then E('open') else begin R_ErrENav(P); W_ErrENav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM ErrENav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_ErrENav()
    var Row: Record "POM Row"; P: TestPage "POM ErrENav";
    begin
        Clean(); if not TOpenEdit_ErrENav(P) then E('open') else begin R_ErrENav(P); W_ErrENav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM ErrENav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_ErrENav()
    var Row: Record "POM Row"; P: TestPage "POM ErrENav";
    begin
        Clean(); if not TOpenView_ErrENav(P) then E('open') else begin R_ErrENav(P); W_ErrENav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM ErrENav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_ErrENav()
    var Row: Record "POM Row"; Pg: Page "POM ErrENav"; P: TestPage "POM ErrENav";
    begin
        Clean(); P.Trap(); if not TryRun_ErrENav(Pg) then E('run') else begin R_ErrENav(P); W_ErrENav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM ErrENav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_ErrENav')]
    procedure Empty_Modal_ErrENav()
    var Row: Record "POM Row"; Pg: Page "POM ErrENav";
    begin
        Clean(); if not TryModal_ErrENav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM ErrENav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_ErrECapNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrECapNav";
    begin
        Clean(); if not TOpenNew_ErrECapNav(P) then E('open') else begin R_ErrECapNav(P); W_ErrECapNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap ErrENav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_ErrECapNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrECapNav";
    begin
        Clean(); if not TOpenEdit_ErrECapNav(P) then E('open') else begin R_ErrECapNav(P); W_ErrECapNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap ErrENav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_ErrECapNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrECapNav";
    begin
        Clean(); if not TOpenView_ErrECapNav(P) then E('open') else begin R_ErrECapNav(P); W_ErrECapNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap ErrENav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_ErrECapNav()
    var Row: Record "POM Row"; Pg: Page "POM ErrECapNav"; P: TestPage "POM ErrECapNav";
    begin
        Clean(); P.Trap(); if not TryRun_ErrECapNav(Pg) then E('run') else begin R_ErrECapNav(P); W_ErrECapNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap ErrENav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_ErrECapNav')]
    procedure Empty_Modal_ErrECapNav()
    var Row: Record "POM Row"; Pg: Page "POM ErrECapNav";
    begin
        Clean(); if not TryModal_ErrECapNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap ErrENav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_TfNav()
    var Row: Record "POM Row"; P: TestPage "POM TfNav";
    begin
        Clean(); if not TOpenNew_TfNav(P) then E('open') else begin R_TfNav(P); W_TfNav(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Empty_OpenEdit_TfNav()
    var Row: Record "POM Row"; P: TestPage "POM TfNav";
    begin
        Clean(); if not TOpenEdit_TfNav(P) then E('open') else begin R_TfNav(P); W_TfNav(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Empty_OpenView_TfNav()
    var Row: Record "POM Row"; P: TestPage "POM TfNav";
    begin
        Clean(); if not TOpenView_TfNav(P) then E('open') else begin R_TfNav(P); W_TfNav(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Empty_Run_TfNav()
    var Row: Record "POM Row"; Pg: Page "POM TfNav"; P: TestPage "POM TfNav";
    begin
        Clean(); P.Trap(); if not TryRun_TfNav(Pg) then E('run') else begin R_TfNav(P); W_TfNav(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_TfNav')]
    procedure Empty_Modal_TfNav()
    var Row: Record "POM Row"; Pg: Page "POM TfNav";
    begin
        Clean(); if not TryModal_TfNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('run=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_TfCapNav()
    var Row: Record "POM Row"; P: TestPage "POM TfCapNav";
    begin
        Clean(); if not TOpenNew_TfCapNav(P) then E('open') else begin R_TfCapNav(P); W_TfCapNav(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Empty_OpenEdit_TfCapNav()
    var Row: Record "POM Row"; P: TestPage "POM TfCapNav";
    begin
        Clean(); if not TOpenEdit_TfCapNav(P) then E('open') else begin R_TfCapNav(P); W_TfCapNav(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Empty_OpenView_TfCapNav()
    var Row: Record "POM Row"; P: TestPage "POM TfCapNav";
    begin
        Clean(); if not TOpenView_TfCapNav(P) then E('open') else begin R_TfCapNav(P); W_TfCapNav(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Empty_Run_TfCapNav()
    var Row: Record "POM Row"; Pg: Page "POM TfCapNav"; P: TestPage "POM TfCapNav";
    begin
        Clean(); P.Trap(); if not TryRun_TfCapNav(Pg) then E('run') else begin R_TfCapNav(P); W_TfCapNav(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_TfCapNav')]
    procedure Empty_Modal_TfCapNav()
    var Row: Record "POM Row"; Pg: Page "POM TfCapNav";
    begin
        Clean(); if not TryModal_TfCapNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('run=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_ErrTInsOffNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrTInsOffNav";
    begin
        Clean(); if not TOpenNew_ErrTInsOffNav(P) then E('open') else begin R_ErrTInsOffNav(P); W_ErrTInsOffNav(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTInsOffNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_ErrTInsOffNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrTInsOffNav";
    begin
        Clean(); if not TOpenEdit_ErrTInsOffNav(P) then E('open') else begin R_ErrTInsOffNav(P); W_ErrTInsOffNav(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTInsOffNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_ErrTInsOffNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrTInsOffNav";
    begin
        Clean(); if not TOpenView_ErrTInsOffNav(P) then E('open') else begin R_ErrTInsOffNav(P); W_ErrTInsOffNav(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTInsOffNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_ErrTInsOffNav()
    var Row: Record "POM Row"; Pg: Page "POM ErrTInsOffNav"; P: TestPage "POM ErrTInsOffNav";
    begin
        Clean(); P.Trap(); if not TryRun_ErrTInsOffNav(Pg) then E('run') else begin R_ErrTInsOffNav(P); W_ErrTInsOffNav(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTInsOffNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_ErrTInsOffNav')]
    procedure Empty_Modal_ErrTInsOffNav()
    var Row: Record "POM Row"; Pg: Page "POM ErrTInsOffNav";
    begin
        Clean(); if not TryModal_ErrTInsOffNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTInsOffNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_ErrTModOffNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrTModOffNav";
    begin
        Clean(); if not TOpenNew_ErrTModOffNav(P) then E('open') else begin R_ErrTModOffNav(P); W_ErrTModOffNav(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTModOffNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_ErrTModOffNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrTModOffNav";
    begin
        Clean(); if not TOpenEdit_ErrTModOffNav(P) then E('open') else begin R_ErrTModOffNav(P); W_ErrTModOffNav(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTModOffNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_ErrTModOffNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrTModOffNav";
    begin
        Clean(); if not TOpenView_ErrTModOffNav(P) then E('open') else begin R_ErrTModOffNav(P); W_ErrTModOffNav(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTModOffNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_ErrTModOffNav()
    var Row: Record "POM Row"; Pg: Page "POM ErrTModOffNav"; P: TestPage "POM ErrTModOffNav";
    begin
        Clean(); P.Trap(); if not TryRun_ErrTModOffNav(Pg) then E('run') else begin R_ErrTModOffNav(P); W_ErrTModOffNav(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTModOffNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_ErrTModOffNav')]
    procedure Empty_Modal_ErrTModOffNav()
    var Row: Record "POM Row"; Pg: Page "POM ErrTModOffNav";
    begin
        Clean(); if not TryModal_ErrTModOffNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=POM ErrTModOffNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_ErrTRoNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrTRoNav";
    begin
        Clean(); if not TOpenNew_ErrTRoNav(P) then E('open') else begin R_ErrTRoNav(P); W_ErrTRoNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=No;cap=POM ErrTRoNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=0;');
    end;
    [Test]
    procedure Empty_OpenEdit_ErrTRoNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrTRoNav";
    begin
        Clean(); if not TOpenEdit_ErrTRoNav(P) then E('open') else begin R_ErrTRoNav(P); W_ErrTRoNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=No;cap=POM ErrTRoNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=0;');
    end;
    [Test]
    procedure Empty_OpenView_ErrTRoNav()
    var Row: Record "POM Row"; P: TestPage "POM ErrTRoNav";
    begin
        Clean(); if not TOpenView_ErrTRoNav(P) then E('open') else begin R_ErrTRoNav(P); W_ErrTRoNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=No;cap=POM ErrTRoNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=0;');
    end;
    [Test]
    procedure Empty_Run_ErrTRoNav()
    var Row: Record "POM Row"; Pg: Page "POM ErrTRoNav"; P: TestPage "POM ErrTRoNav";
    begin
        Clean(); P.Trap(); if not TryRun_ErrTRoNav(Pg) then E('run') else begin R_ErrTRoNav(P); W_ErrTRoNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=No;cap=POM ErrTRoNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_ErrTRoNav')]
    procedure Empty_Modal_ErrTRoNav()
    var Row: Record "POM Row"; Pg: Page "POM ErrTRoNav";
    begin
        Clean(); if not TryModal_ErrTRoNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=No;cap=POM ErrTRoNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=0;');
    end;
    [Test]
    procedure Empty_OpenNew_SubNav()
    var Row: Record "POM Row"; P: TestPage "POM SubNav";
    begin
        Clean(); if not TOpenNew_SubNav(P) then E('open') else begin R_SubNav(P); W_SubNav(P); end;
        S('n', Cnt.Get());
        Check('last=sub boom;n0=1;pe=Yes;cap=POM SubNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_SubNav()
    var Row: Record "POM Row"; P: TestPage "POM SubNav";
    begin
        Clean(); if not TOpenEdit_SubNav(P) then E('open') else begin R_SubNav(P); W_SubNav(P); end;
        S('n', Cnt.Get());
        Check('last=sub boom;n0=1;pe=Yes;cap=POM SubNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_SubNav()
    var Row: Record "POM Row"; P: TestPage "POM SubNav";
    begin
        Clean(); if not TOpenView_SubNav(P) then E('open') else begin R_SubNav(P); W_SubNav(P); end;
        S('n', Cnt.Get());
        Check('last=sub boom;n0=1;pe=Yes;cap=POM SubNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_SubNav()
    var Row: Record "POM Row"; Pg: Page "POM SubNav"; P: TestPage "POM SubNav";
    begin
        Clean(); P.Trap(); if not TryRun_SubNav(Pg) then E('run') else begin R_SubNav(P); W_SubNav(P); end;
        S('n', Cnt.Get());
        Check('last=sub boom;n0=1;pe=Yes;cap=POM SubNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_SubNav')]
    procedure Empty_Modal_SubNav()
    var Row: Record "POM Row"; Pg: Page "POM SubNav";
    begin
        Clean(); if not TryModal_SubNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=sub boom;n0=1;pe=Yes;cap=POM SubNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_XErrNav()
    var Row: Record "POM Row"; P: TestPage "POM XErrNav";
    begin
        Clean(); if not TOpenNew_XErrNav(P) then E('open') else begin R_XErrNav(P); W_XErrNav(P); end;
        S('n', Cnt.Get());
        Check('last=ext boom;n0=1;pe=Yes;cap=POM XErrNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_XErrNav()
    var Row: Record "POM Row"; P: TestPage "POM XErrNav";
    begin
        Clean(); if not TOpenEdit_XErrNav(P) then E('open') else begin R_XErrNav(P); W_XErrNav(P); end;
        S('n', Cnt.Get());
        Check('last=ext boom;n0=1;pe=Yes;cap=POM XErrNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_XErrNav()
    var Row: Record "POM Row"; P: TestPage "POM XErrNav";
    begin
        Clean(); if not TOpenView_XErrNav(P) then E('open') else begin R_XErrNav(P); W_XErrNav(P); end;
        S('n', Cnt.Get());
        Check('last=ext boom;n0=1;pe=Yes;cap=POM XErrNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_XErrNav()
    var Row: Record "POM Row"; Pg: Page "POM XErrNav"; P: TestPage "POM XErrNav";
    begin
        Clean(); P.Trap(); if not TryRun_XErrNav(Pg) then E('run') else begin R_XErrNav(P); W_XErrNav(P); end;
        S('n', Cnt.Get());
        Check('last=ext boom;n0=1;pe=Yes;cap=POM XErrNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_XErrNav')]
    procedure Empty_Modal_XErrNav()
    var Row: Record "POM Row"; Pg: Page "POM XErrNav";
    begin
        Clean(); if not TryModal_XErrNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=ext boom;n0=1;pe=Yes;cap=POM XErrNav;no=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_StvDlg()
    var Row: Record "POM Row"; P: TestPage "POM StvDlg";
    begin
        Init(); if not TOpenEdit_StvDlg(P) then E('open') else begin R_StvDlg(P); W_StvDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM StvDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;r1=First;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_StvDlg()
    var Row: Record "POM Row"; P: TestPage "POM StvDlg";
    begin
        Init(); if not TOpenView_StvDlg(P) then E('open') else begin R_StvDlg(P); W_StvDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM StvDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;r1=First;n=1;');
    end;
    [Test]
    procedure Empty_Run_StvDlg()
    var Row: Record "POM Row"; Pg: Page "POM StvDlg"; P: TestPage "POM StvDlg";
    begin
        Init(); P.Trap(); if not TryRun_StvDlg(Pg) then E('run') else begin R_StvDlg(P); W_StvDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM StvDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;r1=First;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_StvDlg')]
    procedure Empty_Modal_StvDlg()
    var Row: Record "POM Row"; Pg: Page "POM StvDlg";
    begin
        Init(); if not TryModal_StvDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM StvDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Rows_OpenEdit_StvDlg()
    var Row: Record "POM Row"; P: TestPage "POM StvDlg";
    begin
        InitZ(); if not TOpenEdit_StvDlg(P) then E('open') else begin R_StvDlg(P); W_StvDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM StvDlg - R3;no=R3;note=;nameE=Yes;set=ok;rows=3;r1=First;r3=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenView_StvDlg()
    var Row: Record "POM Row"; P: TestPage "POM StvDlg";
    begin
        InitZ(); if not TOpenView_StvDlg(P) then E('open') else begin R_StvDlg(P); W_StvDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM StvDlg - R3;no=R3;note=;nameE=Yes;set=ok;rows=3;r1=First;r3=Typed;n=0;');
    end;
    [Test]
    procedure Rows_Run_StvDlg()
    var Row: Record "POM Row"; Pg: Page "POM StvDlg"; P: TestPage "POM StvDlg";
    begin
        InitZ(); P.Trap(); if not TryRun_StvDlg(Pg) then E('run') else begin R_StvDlg(P); W_StvDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM StvDlg - R3;no=R3;note=;nameE=Yes;set=ok;rows=3;r1=First;r3=Typed;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_StvDlg')]
    procedure Rows_Modal_StvDlg()
    var Row: Record "POM Row"; Pg: Page "POM StvDlg";
    begin
        InitZ(); if not TryModal_StvDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM StvDlg - R3;no=R3;note=;nameE=Yes;set=ok;n=0;');
    end;
    [Test]
    procedure Empty_OpenEdit_FltDlg()
    var Row: Record "POM Row"; P: TestPage "POM FltDlg";
    begin
        Init(); if not TOpenEdit_FltDlg(P) then E('open') else begin R_FltDlg(P); W_FltDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM FltDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;r1=First;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_FltDlg()
    var Row: Record "POM Row"; P: TestPage "POM FltDlg";
    begin
        Init(); if not TOpenView_FltDlg(P) then E('open') else begin R_FltDlg(P); W_FltDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM FltDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;r1=First;n=1;');
    end;
    [Test]
    procedure Empty_Run_FltDlg()
    var Row: Record "POM Row"; Pg: Page "POM FltDlg"; P: TestPage "POM FltDlg";
    begin
        Init(); P.Trap(); if not TryRun_FltDlg(Pg) then E('run') else begin R_FltDlg(P); W_FltDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM FltDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;r1=First;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_FltDlg')]
    procedure Empty_Modal_FltDlg()
    var Row: Record "POM Row"; Pg: Page "POM FltDlg";
    begin
        Init(); if not TryModal_FltDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM FltDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Rows_OpenEdit_FltDlg()
    var Row: Record "POM Row"; P: TestPage "POM FltDlg";
    begin
        InitZ(); if not TOpenEdit_FltDlg(P) then E('open') else begin R_FltDlg(P); W_FltDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM FltDlg - R3;no=R3;note=;nameE=Yes;set=ok;rows=3;r1=First;r3=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenView_FltDlg()
    var Row: Record "POM Row"; P: TestPage "POM FltDlg";
    begin
        InitZ(); if not TOpenView_FltDlg(P) then E('open') else begin R_FltDlg(P); W_FltDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM FltDlg - R3;no=R3;note=;nameE=Yes;set=ok;rows=3;r1=First;r3=Typed;n=0;');
    end;
    [Test]
    procedure Rows_Run_FltDlg()
    var Row: Record "POM Row"; Pg: Page "POM FltDlg"; P: TestPage "POM FltDlg";
    begin
        InitZ(); P.Trap(); if not TryRun_FltDlg(Pg) then E('run') else begin R_FltDlg(P); W_FltDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM FltDlg - R3;no=R3;note=;nameE=Yes;set=ok;rows=3;r1=First;r3=Typed;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_FltDlg')]
    procedure Rows_Modal_FltDlg()
    var Row: Record "POM Row"; Pg: Page "POM FltDlg";
    begin
        InitZ(); if not TryModal_FltDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM FltDlg - R3;no=R3;note=;nameE=Yes;set=ok;n=0;');
    end;
    [Test]
    procedure Empty_OpenNew_TmpDlg()
    var Row: Record "POM Row"; P: TestPage "POM TmpDlg";
    begin
        Clean(); if not TOpenNew_TmpDlg(P) then E('open') else begin R_TmpDlg(P); W_TmpDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM TmpDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_TmpDlg()
    var Row: Record "POM Row"; P: TestPage "POM TmpDlg";
    begin
        Clean(); if not TOpenEdit_TmpDlg(P) then E('open') else begin R_TmpDlg(P); W_TmpDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM TmpDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_TmpDlg()
    var Row: Record "POM Row"; P: TestPage "POM TmpDlg";
    begin
        Clean(); if not TOpenView_TmpDlg(P) then E('open') else begin R_TmpDlg(P); W_TmpDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM TmpDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_TmpDlg()
    var Row: Record "POM Row"; Pg: Page "POM TmpDlg"; P: TestPage "POM TmpDlg";
    begin
        Clean(); P.Trap(); if not TryRun_TmpDlg(Pg) then E('run') else begin R_TmpDlg(P); W_TmpDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM TmpDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_TmpDlg')]
    procedure Empty_Modal_TmpDlg()
    var Row: Record "POM Row"; Pg: Page "POM TmpDlg";
    begin
        Clean(); if not TryModal_TmpDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM TmpDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_PartDlg()
    var Row: Record "POM Row"; P: TestPage "POM PartDlg";
    begin
        Clean(); if not TOpenNew_PartDlg(P) then E('open') else begin R_PartDlg(P); W_PartDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM PartDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_PartDlg()
    var Row: Record "POM Row"; P: TestPage "POM PartDlg";
    begin
        Clean(); if not TOpenEdit_PartDlg(P) then E('open') else begin R_PartDlg(P); W_PartDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM PartDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_PartDlg()
    var Row: Record "POM Row"; P: TestPage "POM PartDlg";
    begin
        Clean(); if not TOpenView_PartDlg(P) then E('open') else begin R_PartDlg(P); W_PartDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM PartDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_PartDlg()
    var Row: Record "POM Row"; Pg: Page "POM PartDlg"; P: TestPage "POM PartDlg";
    begin
        Clean(); P.Trap(); if not TryRun_PartDlg(Pg) then E('run') else begin R_PartDlg(P); W_PartDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM PartDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_PartDlg')]
    procedure Empty_Modal_PartDlg()
    var Row: Record "POM Row"; Pg: Page "POM PartDlg";
    begin
        Clean(); if not TryModal_PartDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM PartDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Rows_OpenNew_PartDlg()
    var Row: Record "POM Row"; P: TestPage "POM PartDlg";
    begin
        Init(); if not TOpenNew_PartDlg(P) then E('open') else begin R_PartDlg(P); W_PartDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM PartDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenEdit_PartDlg()
    var Row: Record "POM Row"; P: TestPage "POM PartDlg";
    begin
        Init(); if not TOpenEdit_PartDlg(P) then E('open') else begin R_PartDlg(P); W_PartDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM PartDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenView_PartDlg()
    var Row: Record "POM Row"; P: TestPage "POM PartDlg";
    begin
        Init(); if not TOpenView_PartDlg(P) then E('open') else begin R_PartDlg(P); W_PartDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM PartDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_Run_PartDlg()
    var Row: Record "POM Row"; Pg: Page "POM PartDlg"; P: TestPage "POM PartDlg";
    begin
        Init(); P.Trap(); if not TryRun_PartDlg(Pg) then E('run') else begin R_PartDlg(P); W_PartDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM PartDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_PartDlg')]
    procedure Rows_Modal_PartDlg()
    var Row: Record "POM Row"; Pg: Page "POM PartDlg";
    begin
        Init(); if not TryModal_PartDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM PartDlg - R1;no=R1;note=;nameE=Yes;set=ok;n=0;');
    end;
    [Test]
    procedure Empty_OpenNew_DelDlg()
    var Row: Record "POM Row"; P: TestPage "POM DelDlg";
    begin
        Clean(); if not TOpenNew_DelDlg(P) then E('open') else begin R_DelDlg(P); W_DelDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM DelDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_DelDlg()
    var Row: Record "POM Row"; P: TestPage "POM DelDlg";
    begin
        Clean(); if not TOpenEdit_DelDlg(P) then E('open') else begin R_DelDlg(P); W_DelDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM DelDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_DelDlg()
    var Row: Record "POM Row"; P: TestPage "POM DelDlg";
    begin
        Clean(); if not TOpenView_DelDlg(P) then E('open') else begin R_DelDlg(P); W_DelDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM DelDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_DelDlg()
    var Row: Record "POM Row"; Pg: Page "POM DelDlg"; P: TestPage "POM DelDlg";
    begin
        Clean(); P.Trap(); if not TryRun_DelDlg(Pg) then E('run') else begin R_DelDlg(P); W_DelDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM DelDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DelDlg')]
    procedure Empty_Modal_DelDlg()
    var Row: Record "POM Row"; Pg: Page "POM DelDlg";
    begin
        Clean(); if not TryModal_DelDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM DelDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Rows_OpenNew_DelDlg()
    var Row: Record "POM Row"; P: TestPage "POM DelDlg";
    begin
        Init(); if not TOpenNew_DelDlg(P) then E('open') else begin R_DelDlg(P); W_DelDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM DelDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenEdit_DelDlg()
    var Row: Record "POM Row"; P: TestPage "POM DelDlg";
    begin
        Init(); if not TOpenEdit_DelDlg(P) then E('open') else begin R_DelDlg(P); W_DelDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM DelDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenView_DelDlg()
    var Row: Record "POM Row"; P: TestPage "POM DelDlg";
    begin
        Init(); if not TOpenView_DelDlg(P) then E('open') else begin R_DelDlg(P); W_DelDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM DelDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_Run_DelDlg()
    var Row: Record "POM Row"; Pg: Page "POM DelDlg"; P: TestPage "POM DelDlg";
    begin
        Init(); P.Trap(); if not TryRun_DelDlg(Pg) then E('run') else begin R_DelDlg(P); W_DelDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM DelDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_DelDlg')]
    procedure Rows_Modal_DelDlg()
    var Row: Record "POM Row"; Pg: Page "POM DelDlg";
    begin
        Init(); if not TryModal_DelDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM DelDlg - R1;no=R1;note=;nameE=Yes;set=ok;n=0;');
    end;
    [Test]
    procedure Empty_OpenNew_RepDlg()
    var Row: Record "POM Row"; P: TestPage "POM RepDlg";
    begin
        Clean(); if not TOpenNew_RepDlg(P) then E('open') else begin R_RepDlg(P); W_RepDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=2;pe=Yes;cap=POM RepDlg;no=;note=NEW;nameE=Yes;set=ok;rows=1;blank=Typed;n=2;');
    end;
    [Test]
    procedure Empty_OpenEdit_RepDlg()
    var Row: Record "POM Row"; P: TestPage "POM RepDlg";
    begin
        Clean(); if not TOpenEdit_RepDlg(P) then E('open') else begin R_RepDlg(P); W_RepDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=2;pe=Yes;cap=POM RepDlg;no=;note=NEW;nameE=Yes;set=ok;rows=1;blank=Typed;n=2;');
    end;
    [Test]
    procedure Empty_OpenView_RepDlg()
    var Row: Record "POM Row"; P: TestPage "POM RepDlg";
    begin
        Clean(); if not TOpenView_RepDlg(P) then E('open') else begin R_RepDlg(P); W_RepDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=2;pe=Yes;cap=POM RepDlg;no=;note=NEW;nameE=Yes;set=ok;rows=1;blank=Typed;n=2;');
    end;
    [Test]
    procedure Empty_Run_RepDlg()
    var Row: Record "POM Row"; Pg: Page "POM RepDlg"; P: TestPage "POM RepDlg";
    begin
        Clean(); P.Trap(); if not TryRun_RepDlg(Pg) then E('run') else begin R_RepDlg(P); W_RepDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=2;pe=Yes;cap=POM RepDlg;no=;note=NEW;nameE=Yes;set=ok;rows=1;blank=Typed;n=2;');
    end;
    [Test]
    [HandlerFunctions('HM_RepDlg')]
    procedure Empty_Modal_RepDlg()
    var Row: Record "POM Row"; Pg: Page "POM RepDlg";
    begin
        Clean(); if not TryModal_RepDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=2;pe=Yes;cap=POM RepDlg;no=;note=NEW;nameE=Yes;set=ok;n=2;');
    end;
    [Test]
    procedure Rows_OpenNew_RepDlg()
    var Row: Record "POM Row"; P: TestPage "POM RepDlg";
    begin
        Init(); if not TOpenNew_RepDlg(P) then E('open') else begin R_RepDlg(P); W_RepDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM RepDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenEdit_RepDlg()
    var Row: Record "POM Row"; P: TestPage "POM RepDlg";
    begin
        Init(); if not TOpenEdit_RepDlg(P) then E('open') else begin R_RepDlg(P); W_RepDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM RepDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenView_RepDlg()
    var Row: Record "POM Row"; P: TestPage "POM RepDlg";
    begin
        Init(); if not TOpenView_RepDlg(P) then E('open') else begin R_RepDlg(P); W_RepDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM RepDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_Run_RepDlg()
    var Row: Record "POM Row"; Pg: Page "POM RepDlg"; P: TestPage "POM RepDlg";
    begin
        Init(); P.Trap(); if not TryRun_RepDlg(Pg) then E('run') else begin R_RepDlg(P); W_RepDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM RepDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_RepDlg')]
    procedure Rows_Modal_RepDlg()
    var Row: Record "POM Row"; Pg: Page "POM RepDlg";
    begin
        Init(); if not TryModal_RepDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM RepDlg - R1;no=R1;note=;nameE=Yes;set=ok;n=0;');
    end;
    [Test]
    procedure Empty_OpenEdit_StvNav()
    var Row: Record "POM Row"; P: TestPage "POM StvNav";
    begin
        Init(); if not TOpenEdit_StvNav(P) then E('open') else begin R_StvNav(P); W_StvNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM StvNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;r1=First;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_StvNav()
    var Row: Record "POM Row"; P: TestPage "POM StvNav";
    begin
        Init(); if not TOpenView_StvNav(P) then E('open') else begin R_StvNav(P); W_StvNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM StvNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;r1=First;n=1;');
    end;
    [Test]
    procedure Empty_Run_StvNav()
    var Row: Record "POM Row"; Pg: Page "POM StvNav"; P: TestPage "POM StvNav";
    begin
        Init(); P.Trap(); if not TryRun_StvNav(Pg) then E('run') else begin R_StvNav(P); W_StvNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM StvNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;r1=First;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_StvNav')]
    procedure Empty_Modal_StvNav()
    var Row: Record "POM Row"; Pg: Page "POM StvNav";
    begin
        Init(); if not TryModal_StvNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM StvNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Rows_OpenEdit_StvNav()
    var Row: Record "POM Row"; P: TestPage "POM StvNav";
    begin
        InitZ(); if not TOpenEdit_StvNav(P) then E('open') else begin R_StvNav(P); W_StvNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM StvNav;no=R3;note=;nameE=Yes;set=ok;rows=3;r1=First;r3=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenView_StvNav()
    var Row: Record "POM Row"; P: TestPage "POM StvNav";
    begin
        InitZ(); if not TOpenView_StvNav(P) then E('open') else begin R_StvNav(P); W_StvNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM StvNav;no=R3;note=;nameE=Yes;set=ok;rows=3;r1=First;r3=Typed;n=0;');
    end;
    [Test]
    procedure Rows_Run_StvNav()
    var Row: Record "POM Row"; Pg: Page "POM StvNav"; P: TestPage "POM StvNav";
    begin
        InitZ(); P.Trap(); if not TryRun_StvNav(Pg) then E('run') else begin R_StvNav(P); W_StvNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM StvNav;no=R3;note=;nameE=Yes;set=ok;rows=3;r1=First;r3=Typed;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_StvNav')]
    procedure Rows_Modal_StvNav()
    var Row: Record "POM Row"; Pg: Page "POM StvNav";
    begin
        InitZ(); if not TryModal_StvNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM StvNav;no=R3;note=;nameE=Yes;set=ok;n=0;');
    end;
    [Test]
    procedure Empty_OpenEdit_FltNav()
    var Row: Record "POM Row"; P: TestPage "POM FltNav";
    begin
        Init(); if not TOpenEdit_FltNav(P) then E('open') else begin R_FltNav(P); W_FltNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM FltNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;r1=First;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_FltNav()
    var Row: Record "POM Row"; P: TestPage "POM FltNav";
    begin
        Init(); if not TOpenView_FltNav(P) then E('open') else begin R_FltNav(P); W_FltNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM FltNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;r1=First;n=1;');
    end;
    [Test]
    procedure Empty_Run_FltNav()
    var Row: Record "POM Row"; Pg: Page "POM FltNav"; P: TestPage "POM FltNav";
    begin
        Init(); P.Trap(); if not TryRun_FltNav(Pg) then E('run') else begin R_FltNav(P); W_FltNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM FltNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;r1=First;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_FltNav')]
    procedure Empty_Modal_FltNav()
    var Row: Record "POM Row"; Pg: Page "POM FltNav";
    begin
        Init(); if not TryModal_FltNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM FltNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Rows_OpenEdit_FltNav()
    var Row: Record "POM Row"; P: TestPage "POM FltNav";
    begin
        InitZ(); if not TOpenEdit_FltNav(P) then E('open') else begin R_FltNav(P); W_FltNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM FltNav;no=R3;note=;nameE=Yes;set=ok;rows=3;r1=First;r3=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenView_FltNav()
    var Row: Record "POM Row"; P: TestPage "POM FltNav";
    begin
        InitZ(); if not TOpenView_FltNav(P) then E('open') else begin R_FltNav(P); W_FltNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM FltNav;no=R3;note=;nameE=Yes;set=ok;rows=3;r1=First;r3=Typed;n=0;');
    end;
    [Test]
    procedure Rows_Run_FltNav()
    var Row: Record "POM Row"; Pg: Page "POM FltNav"; P: TestPage "POM FltNav";
    begin
        InitZ(); P.Trap(); if not TryRun_FltNav(Pg) then E('run') else begin R_FltNav(P); W_FltNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM FltNav;no=R3;note=;nameE=Yes;set=ok;rows=3;r1=First;r3=Typed;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_FltNav')]
    procedure Rows_Modal_FltNav()
    var Row: Record "POM Row"; Pg: Page "POM FltNav";
    begin
        InitZ(); if not TryModal_FltNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM FltNav;no=R3;note=;nameE=Yes;set=ok;n=0;');
    end;
    [Test]
    procedure Empty_OpenNew_TmpNav()
    var Row: Record "POM Row"; P: TestPage "POM TmpNav";
    begin
        Clean(); if not TOpenNew_TmpNav(P) then E('open') else begin R_TmpNav(P); W_TmpNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM TmpNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_TmpNav()
    var Row: Record "POM Row"; P: TestPage "POM TmpNav";
    begin
        Clean(); if not TOpenEdit_TmpNav(P) then E('open') else begin R_TmpNav(P); W_TmpNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM TmpNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_TmpNav()
    var Row: Record "POM Row"; P: TestPage "POM TmpNav";
    begin
        Clean(); if not TOpenView_TmpNav(P) then E('open') else begin R_TmpNav(P); W_TmpNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM TmpNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_TmpNav()
    var Row: Record "POM Row"; Pg: Page "POM TmpNav"; P: TestPage "POM TmpNav";
    begin
        Clean(); P.Trap(); if not TryRun_TmpNav(Pg) then E('run') else begin R_TmpNav(P); W_TmpNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM TmpNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_TmpNav')]
    procedure Empty_Modal_TmpNav()
    var Row: Record "POM Row"; Pg: Page "POM TmpNav";
    begin
        Clean(); if not TryModal_TmpNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM TmpNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_PartNav()
    var Row: Record "POM Row"; P: TestPage "POM PartNav";
    begin
        Clean(); if not TOpenNew_PartNav(P) then E('open') else begin R_PartNav(P); W_PartNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM PartNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_PartNav()
    var Row: Record "POM Row"; P: TestPage "POM PartNav";
    begin
        Clean(); if not TOpenEdit_PartNav(P) then E('open') else begin R_PartNav(P); W_PartNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM PartNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_PartNav()
    var Row: Record "POM Row"; P: TestPage "POM PartNav";
    begin
        Clean(); if not TOpenView_PartNav(P) then E('open') else begin R_PartNav(P); W_PartNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM PartNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_PartNav()
    var Row: Record "POM Row"; Pg: Page "POM PartNav"; P: TestPage "POM PartNav";
    begin
        Clean(); P.Trap(); if not TryRun_PartNav(Pg) then E('run') else begin R_PartNav(P); W_PartNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM PartNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_PartNav')]
    procedure Empty_Modal_PartNav()
    var Row: Record "POM Row"; Pg: Page "POM PartNav";
    begin
        Clean(); if not TryModal_PartNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM PartNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Rows_OpenNew_PartNav()
    var Row: Record "POM Row"; P: TestPage "POM PartNav";
    begin
        Init(); if not TOpenNew_PartNav(P) then E('open') else begin R_PartNav(P); W_PartNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM PartNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenEdit_PartNav()
    var Row: Record "POM Row"; P: TestPage "POM PartNav";
    begin
        Init(); if not TOpenEdit_PartNav(P) then E('open') else begin R_PartNav(P); W_PartNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM PartNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenView_PartNav()
    var Row: Record "POM Row"; P: TestPage "POM PartNav";
    begin
        Init(); if not TOpenView_PartNav(P) then E('open') else begin R_PartNav(P); W_PartNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM PartNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_Run_PartNav()
    var Row: Record "POM Row"; Pg: Page "POM PartNav"; P: TestPage "POM PartNav";
    begin
        Init(); P.Trap(); if not TryRun_PartNav(Pg) then E('run') else begin R_PartNav(P); W_PartNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM PartNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_PartNav')]
    procedure Rows_Modal_PartNav()
    var Row: Record "POM Row"; Pg: Page "POM PartNav";
    begin
        Init(); if not TryModal_PartNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM PartNav;no=R1;note=;nameE=Yes;set=ok;n=0;');
    end;
    [Test]
    procedure Empty_OpenNew_DelNav()
    var Row: Record "POM Row"; P: TestPage "POM DelNav";
    begin
        Clean(); if not TOpenNew_DelNav(P) then E('open') else begin R_DelNav(P); W_DelNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM DelNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_DelNav()
    var Row: Record "POM Row"; P: TestPage "POM DelNav";
    begin
        Clean(); if not TOpenEdit_DelNav(P) then E('open') else begin R_DelNav(P); W_DelNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM DelNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_DelNav()
    var Row: Record "POM Row"; P: TestPage "POM DelNav";
    begin
        Clean(); if not TOpenView_DelNav(P) then E('open') else begin R_DelNav(P); W_DelNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM DelNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_DelNav()
    var Row: Record "POM Row"; Pg: Page "POM DelNav"; P: TestPage "POM DelNav";
    begin
        Clean(); P.Trap(); if not TryRun_DelNav(Pg) then E('run') else begin R_DelNav(P); W_DelNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM DelNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DelNav')]
    procedure Empty_Modal_DelNav()
    var Row: Record "POM Row"; Pg: Page "POM DelNav";
    begin
        Clean(); if not TryModal_DelNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM DelNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Rows_OpenNew_DelNav()
    var Row: Record "POM Row"; P: TestPage "POM DelNav";
    begin
        Init(); if not TOpenNew_DelNav(P) then E('open') else begin R_DelNav(P); W_DelNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM DelNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenEdit_DelNav()
    var Row: Record "POM Row"; P: TestPage "POM DelNav";
    begin
        Init(); if not TOpenEdit_DelNav(P) then E('open') else begin R_DelNav(P); W_DelNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM DelNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenView_DelNav()
    var Row: Record "POM Row"; P: TestPage "POM DelNav";
    begin
        Init(); if not TOpenView_DelNav(P) then E('open') else begin R_DelNav(P); W_DelNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM DelNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_Run_DelNav()
    var Row: Record "POM Row"; Pg: Page "POM DelNav"; P: TestPage "POM DelNav";
    begin
        Init(); P.Trap(); if not TryRun_DelNav(Pg) then E('run') else begin R_DelNav(P); W_DelNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM DelNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_DelNav')]
    procedure Rows_Modal_DelNav()
    var Row: Record "POM Row"; Pg: Page "POM DelNav";
    begin
        Init(); if not TryModal_DelNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM DelNav;no=R1;note=;nameE=Yes;set=ok;n=0;');
    end;
    [Test]
    procedure Empty_OpenNew_RepNav()
    var Row: Record "POM Row"; P: TestPage "POM RepNav";
    begin
        Clean(); if not TOpenNew_RepNav(P) then E('open') else begin R_RepNav(P); W_RepNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=2;pe=Yes;cap=POM RepNav;no=;note=NEW;nameE=Yes;set=ok;rows=1;blank=Typed;n=2;');
    end;
    [Test]
    procedure Empty_OpenEdit_RepNav()
    var Row: Record "POM Row"; P: TestPage "POM RepNav";
    begin
        Clean(); if not TOpenEdit_RepNav(P) then E('open') else begin R_RepNav(P); W_RepNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=2;pe=Yes;cap=POM RepNav;no=;note=NEW;nameE=Yes;set=ok;rows=1;blank=Typed;n=2;');
    end;
    [Test]
    procedure Empty_OpenView_RepNav()
    var Row: Record "POM Row"; P: TestPage "POM RepNav";
    begin
        Clean(); if not TOpenView_RepNav(P) then E('open') else begin R_RepNav(P); W_RepNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=2;pe=Yes;cap=POM RepNav;no=;note=NEW;nameE=Yes;set=ok;rows=1;blank=Typed;n=2;');
    end;
    [Test]
    procedure Empty_Run_RepNav()
    var Row: Record "POM Row"; Pg: Page "POM RepNav"; P: TestPage "POM RepNav";
    begin
        Clean(); P.Trap(); if not TryRun_RepNav(Pg) then E('run') else begin R_RepNav(P); W_RepNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=2;pe=Yes;cap=POM RepNav;no=;note=NEW;nameE=Yes;set=ok;rows=1;blank=Typed;n=2;');
    end;
    [Test]
    [HandlerFunctions('HM_RepNav')]
    procedure Empty_Modal_RepNav()
    var Row: Record "POM Row"; Pg: Page "POM RepNav";
    begin
        Clean(); if not TryModal_RepNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=2;pe=Yes;cap=POM RepNav;no=;note=NEW;nameE=Yes;set=ok;n=2;');
    end;
    [Test]
    procedure Rows_OpenNew_RepNav()
    var Row: Record "POM Row"; P: TestPage "POM RepNav";
    begin
        Init(); if not TOpenNew_RepNav(P) then E('open') else begin R_RepNav(P); W_RepNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM RepNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenEdit_RepNav()
    var Row: Record "POM Row"; P: TestPage "POM RepNav";
    begin
        Init(); if not TOpenEdit_RepNav(P) then E('open') else begin R_RepNav(P); W_RepNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM RepNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenView_RepNav()
    var Row: Record "POM Row"; P: TestPage "POM RepNav";
    begin
        Init(); if not TOpenView_RepNav(P) then E('open') else begin R_RepNav(P); W_RepNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM RepNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_Run_RepNav()
    var Row: Record "POM Row"; Pg: Page "POM RepNav"; P: TestPage "POM RepNav";
    begin
        Init(); P.Trap(); if not TryRun_RepNav(Pg) then E('run') else begin R_RepNav(P); W_RepNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM RepNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_RepNav')]
    procedure Rows_Modal_RepNav()
    var Row: Record "POM Row"; Pg: Page "POM RepNav";
    begin
        Init(); if not TryModal_RepNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM RepNav;no=R1;note=;nameE=Yes;set=ok;n=0;');
    end;
    [Test]
    procedure Empty_OpenNew_XFDlg()
    var Row: Record "POM Row"; P: TestPage "POM XFDlg";
    begin
        Clean(); if not TOpenNew_XFDlg(P) then E('open') else begin R_XFDlg(P); W_XFDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM XFDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_XFDlg()
    var Row: Record "POM Row"; P: TestPage "POM XFDlg";
    begin
        Clean(); if not TOpenEdit_XFDlg(P) then E('open') else begin R_XFDlg(P); W_XFDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM XFDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_XFDlg()
    var Row: Record "POM Row"; P: TestPage "POM XFDlg";
    begin
        Clean(); if not TOpenView_XFDlg(P) then E('open') else begin R_XFDlg(P); W_XFDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM XFDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_XFDlg()
    var Row: Record "POM Row"; Pg: Page "POM XFDlg"; P: TestPage "POM XFDlg";
    begin
        Clean(); P.Trap(); if not TryRun_XFDlg(Pg) then E('run') else begin R_XFDlg(P); W_XFDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM XFDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_XFDlg')]
    procedure Empty_Modal_XFDlg()
    var Row: Record "POM Row"; Pg: Page "POM XFDlg";
    begin
        Clean(); if not TryModal_XFDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM XFDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Rows_OpenNew_XFDlg()
    var Row: Record "POM Row"; P: TestPage "POM XFDlg";
    begin
        Init(); if not TOpenNew_XFDlg(P) then E('open') else begin R_XFDlg(P); W_XFDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM XFDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenEdit_XFDlg()
    var Row: Record "POM Row"; P: TestPage "POM XFDlg";
    begin
        Init(); if not TOpenEdit_XFDlg(P) then E('open') else begin R_XFDlg(P); W_XFDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM XFDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenView_XFDlg()
    var Row: Record "POM Row"; P: TestPage "POM XFDlg";
    begin
        Init(); if not TOpenView_XFDlg(P) then E('open') else begin R_XFDlg(P); W_XFDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM XFDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_Run_XFDlg()
    var Row: Record "POM Row"; Pg: Page "POM XFDlg"; P: TestPage "POM XFDlg";
    begin
        Init(); P.Trap(); if not TryRun_XFDlg(Pg) then E('run') else begin R_XFDlg(P); W_XFDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM XFDlg - R1;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_XFDlg')]
    procedure Rows_Modal_XFDlg()
    var Row: Record "POM Row"; Pg: Page "POM XFDlg";
    begin
        Init(); if not TryModal_XFDlg(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM XFDlg - R1;no=R1;note=;nameE=Yes;set=ok;n=0;');
    end;
    [Test]
    procedure Empty_OpenNew_XFNav()
    var Row: Record "POM Row"; P: TestPage "POM XFNav";
    begin
        Clean(); if not TOpenNew_XFNav(P) then E('open') else begin R_XFNav(P); W_XFNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM XFNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenEdit_XFNav()
    var Row: Record "POM Row"; P: TestPage "POM XFNav";
    begin
        Clean(); if not TOpenEdit_XFNav(P) then E('open') else begin R_XFNav(P); W_XFNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM XFNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_OpenView_XFNav()
    var Row: Record "POM Row"; P: TestPage "POM XFNav";
    begin
        Clean(); if not TOpenView_XFNav(P) then E('open') else begin R_XFNav(P); W_XFNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM XFNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Empty_Run_XFNav()
    var Row: Record "POM Row"; Pg: Page "POM XFNav"; P: TestPage "POM XFNav";
    begin
        Clean(); P.Trap(); if not TryRun_XFNav(Pg) then E('run') else begin R_XFNav(P); W_XFNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM XFNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_XFNav')]
    procedure Empty_Modal_XFNav()
    var Row: Record "POM Row"; Pg: Page "POM XFNav";
    begin
        Clean(); if not TryModal_XFNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM XFNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    procedure Rows_OpenNew_XFNav()
    var Row: Record "POM Row"; P: TestPage "POM XFNav";
    begin
        Init(); if not TOpenNew_XFNav(P) then E('open') else begin R_XFNav(P); W_XFNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM XFNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenEdit_XFNav()
    var Row: Record "POM Row"; P: TestPage "POM XFNav";
    begin
        Init(); if not TOpenEdit_XFNav(P) then E('open') else begin R_XFNav(P); W_XFNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM XFNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OpenView_XFNav()
    var Row: Record "POM Row"; P: TestPage "POM XFNav";
    begin
        Init(); if not TOpenView_XFNav(P) then E('open') else begin R_XFNav(P); W_XFNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM XFNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_Run_XFNav()
    var Row: Record "POM Row"; Pg: Page "POM XFNav"; P: TestPage "POM XFNav";
    begin
        Init(); P.Trap(); if not TryRun_XFNav(Pg) then E('run') else begin R_XFNav(P); W_XFNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM XFNav;no=R1;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_XFNav')]
    procedure Rows_Modal_XFNav()
    var Row: Record "POM Row"; Pg: Page "POM XFNav";
    begin
        Init(); if not TryModal_XFNav(Pg) then E('run');
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM XFNav;no=R1;note=;nameE=Yes;set=ok;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_Dlg')]
    procedure Empty_Create_Dlg()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_Dlg(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM Dlg;no=;note=NEW;nameE=Yes;set=ok;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_Dlg')]
    procedure Rows_Create_Dlg()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Init(); L.OpenEdit(); if not TryAct_Dlg(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM Dlg;no=;note=NEW;nameE=Yes;set=ok;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_InsOffDlg')]
    procedure Empty_Create_InsOffDlg()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_InsOffDlg(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM InsOffDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_InsOffDlg')]
    procedure Rows_Create_InsOffDlg()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Init(); L.OpenEdit(); if not TryAct_InsOffDlg(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM InsOffDlg - R1;no=R1;note=;nameE=Yes;set=ok;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_RoDlg')]
    procedure Empty_Create_RoDlg()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_RoDlg(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=No;cap=POM RoDlg;no=;note=NEW;nameE=No;set=ok;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_RoDlg')]
    procedure Rows_Create_RoDlg()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Init(); L.OpenEdit(); if not TryAct_RoDlg(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=No;cap=POM RoDlg;no=;note=NEW;nameE=No;set=ok;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_XFDlg')]
    procedure Empty_Create_XFDlg()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_XFDlg(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM XFDlg;no=;note=NEW;nameE=Yes;set=ok;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_XFDlg')]
    procedure Rows_Create_XFDlg()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Init(); L.OpenEdit(); if not TryAct_XFDlg(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM XFDlg;no=;note=NEW;nameE=Yes;set=ok;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_Nav')]
    procedure Empty_Create_Nav()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_Nav(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM Nav;no=;note=NEW;nameE=Yes;set=ok;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_Nav')]
    procedure Rows_Create_Nav()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Init(); L.OpenEdit(); if not TryAct_Nav(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM Nav;no=;note=NEW;nameE=Yes;set=ok;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_InsOffNav')]
    procedure Empty_Create_InsOffNav()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_InsOffNav(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM InsOffNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_InsOffNav')]
    procedure Rows_Create_InsOffNav()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Init(); L.OpenEdit(); if not TryAct_InsOffNav(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM InsOffNav;no=R1;note=;nameE=Yes;set=ok;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_RoNav')]
    procedure Empty_Create_RoNav()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_RoNav(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=No;cap=POM RoNav;no=;note=NEW;nameE=No;set=ok;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_RoNav')]
    procedure Rows_Create_RoNav()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Init(); L.OpenEdit(); if not TryAct_RoNav(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=No;cap=POM RoNav;no=;note=NEW;nameE=No;set=ok;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_XFNav')]
    procedure Empty_Create_XFNav()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_XFNav(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM XFNav;no=;note=NEW;nameE=Yes;set=ok;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_XFNav')]
    procedure Rows_Create_XFNav()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Init(); L.OpenEdit(); if not TryAct_XFNav(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM XFNav;no=;note=NEW;nameE=Yes;set=ok;n=1;');
    end;
    [Test]
    procedure Empty_OpenNew_StvDlg()
    var Row: Record "POM Row"; P: TestPage "POM StvDlg";
    begin
        Init(); if not TOpenNew_StvDlg(P) then E('open') else begin R_StvDlg(P); W_StvDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM StvDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;r1=First;n=1;');
    end;
    [Test]
    procedure Rows_OpenNew_StvDlg()
    var Row: Record "POM Row"; P: TestPage "POM StvDlg";
    begin
        InitZ(); if not TOpenNew_StvDlg(P) then E('open') else begin R_StvDlg(P); W_StvDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM StvDlg - R3;no=R3;note=;nameE=Yes;set=ok;rows=3;r1=First;r3=Typed;n=0;');
    end;
    [Test]
    procedure Empty_OpenNew_FltDlg()
    var Row: Record "POM Row"; P: TestPage "POM FltDlg";
    begin
        Init(); if not TOpenNew_FltDlg(P) then E('open') else begin R_FltDlg(P); W_FltDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM FltDlg;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;r1=First;n=1;');
    end;
    [Test]
    procedure Rows_OpenNew_FltDlg()
    var Row: Record "POM Row"; P: TestPage "POM FltDlg";
    begin
        InitZ(); if not TOpenNew_FltDlg(P) then E('open') else begin R_FltDlg(P); W_FltDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM FltDlg - R3;no=R3;note=;nameE=Yes;set=ok;rows=3;r1=First;r3=Typed;n=0;');
    end;
    [Test]
    procedure Empty_OpenNew_StvNav()
    var Row: Record "POM Row"; P: TestPage "POM StvNav";
    begin
        Init(); if not TOpenNew_StvNav(P) then E('open') else begin R_StvNav(P); W_StvNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM StvNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;r1=First;n=1;');
    end;
    [Test]
    procedure Rows_OpenNew_StvNav()
    var Row: Record "POM Row"; P: TestPage "POM StvNav";
    begin
        InitZ(); if not TOpenNew_StvNav(P) then E('open') else begin R_StvNav(P); W_StvNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM StvNav;no=R3;note=;nameE=Yes;set=ok;rows=3;r1=First;r3=Typed;n=0;');
    end;
    [Test]
    procedure Empty_OpenNew_FltNav()
    var Row: Record "POM Row"; P: TestPage "POM FltNav";
    begin
        Init(); if not TOpenNew_FltNav(P) then E('open') else begin R_FltNav(P); W_FltNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM FltNav;no=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;r1=First;n=1;');
    end;
    [Test]
    procedure Rows_OpenNew_FltNav()
    var Row: Record "POM Row"; P: TestPage "POM FltNav";
    begin
        InitZ(); if not TOpenNew_FltNav(P) then E('open') else begin R_FltNav(P); W_FltNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM FltNav;no=R3;note=;nameE=Yes;set=ok;rows=3;r1=First;r3=Typed;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_ModOffDlg')]
    procedure Empty_Create_ModOffDlg()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_ModOffDlg(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM ModOffDlg;no=;note=NEW;nameE=No;set=ok;act=ERR[Page cannot be saved.];n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_ModOffDlg')]
    procedure Rows_Create_ModOffDlg()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Init(); L.OpenEdit(); if not TryAct_ModOffDlg(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM ModOffDlg;no=;note=NEW;nameE=No;set=ok;act=ERR[Page cannot be saved.];n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_ModOffNav')]
    procedure Empty_Create_ModOffNav()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_ModOffNav(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM ModOffNav;no=;note=NEW;nameE=No;set=ok;act=ERR[Page cannot be saved.];n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_ModOffNav')]
    procedure Rows_Create_ModOffNav()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Init(); L.OpenEdit(); if not TryAct_ModOffNav(L) then E('act');
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM ModOffNav;no=;note=NEW;nameE=No;set=ok;act=ERR[Page cannot be saved.];n=1;');
    end;
    [TryFunction] local procedure TPe_ErrTDlg(var P: TestPage "POM ErrTDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ErrTDlg(var P: TestPage "POM ErrTDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ErrTDlg(var P: TestPage "POM ErrTDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ErrTDlg(var P: TestPage "POM ErrTDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ErrTDlg(var P: TestPage "POM ErrTDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ErrTDlg(var P: TestPage "POM ErrTDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ErrTDlg(var P: TestPage "POM ErrTDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_ErrTDlg(var P: TestPage "POM ErrTDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ErrTDlg(var P: TestPage "POM ErrTDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ErrTDlg(var P: TestPage "POM ErrTDlg") begin P.OpenView(); end;
    local procedure R_ErrTDlg(var P: TestPage "POM ErrTDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_ErrTDlg(P) then E('pe'); if not TCap_ErrTDlg(P) then E('cap'); if not TNo_ErrTDlg(P) then E('no'); if not TNote_ErrTDlg(P) then E('note'); if not TNameE_ErrTDlg(P) then E('nameE');
    end;
    local procedure W_ErrTDlg(var P: TestPage "POM ErrTDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_ErrTDlg(P) then E('set') else S('set', 'ok'); if not TClose_ErrTDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_ErrTDlg(var P: TestPage "POM ErrTDlg") begin R_ErrTDlg(P); if not TSet_ErrTDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_ErrTDlg(var Pg: Page "POM ErrTDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_ErrTDlg(var Pg: Page "POM ErrTDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_ErrTCapDlg(var P: TestPage "POM ErrTCapDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ErrTCapDlg(var P: TestPage "POM ErrTCapDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ErrTCapDlg(var P: TestPage "POM ErrTCapDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ErrTCapDlg(var P: TestPage "POM ErrTCapDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ErrTCapDlg(var P: TestPage "POM ErrTCapDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ErrTCapDlg(var P: TestPage "POM ErrTCapDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ErrTCapDlg(var P: TestPage "POM ErrTCapDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_ErrTCapDlg(var P: TestPage "POM ErrTCapDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ErrTCapDlg(var P: TestPage "POM ErrTCapDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ErrTCapDlg(var P: TestPage "POM ErrTCapDlg") begin P.OpenView(); end;
    local procedure R_ErrTCapDlg(var P: TestPage "POM ErrTCapDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_ErrTCapDlg(P) then E('pe'); if not TCap_ErrTCapDlg(P) then E('cap'); if not TNo_ErrTCapDlg(P) then E('no'); if not TNote_ErrTCapDlg(P) then E('note'); if not TNameE_ErrTCapDlg(P) then E('nameE');
    end;
    local procedure W_ErrTCapDlg(var P: TestPage "POM ErrTCapDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_ErrTCapDlg(P) then E('set') else S('set', 'ok'); if not TClose_ErrTCapDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_ErrTCapDlg(var P: TestPage "POM ErrTCapDlg") begin R_ErrTCapDlg(P); if not TSet_ErrTCapDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_ErrTCapDlg(var Pg: Page "POM ErrTCapDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_ErrTCapDlg(var Pg: Page "POM ErrTCapDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_ErrEDlg(var P: TestPage "POM ErrEDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ErrEDlg(var P: TestPage "POM ErrEDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ErrEDlg(var P: TestPage "POM ErrEDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ErrEDlg(var P: TestPage "POM ErrEDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ErrEDlg(var P: TestPage "POM ErrEDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ErrEDlg(var P: TestPage "POM ErrEDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ErrEDlg(var P: TestPage "POM ErrEDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_ErrEDlg(var P: TestPage "POM ErrEDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ErrEDlg(var P: TestPage "POM ErrEDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ErrEDlg(var P: TestPage "POM ErrEDlg") begin P.OpenView(); end;
    local procedure R_ErrEDlg(var P: TestPage "POM ErrEDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_ErrEDlg(P) then E('pe'); if not TCap_ErrEDlg(P) then E('cap'); if not TNo_ErrEDlg(P) then E('no'); if not TNote_ErrEDlg(P) then E('note'); if not TNameE_ErrEDlg(P) then E('nameE');
    end;
    local procedure W_ErrEDlg(var P: TestPage "POM ErrEDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_ErrEDlg(P) then E('set') else S('set', 'ok'); if not TClose_ErrEDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_ErrEDlg(var P: TestPage "POM ErrEDlg") begin R_ErrEDlg(P); if not TSet_ErrEDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_ErrEDlg(var Pg: Page "POM ErrEDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_ErrEDlg(var Pg: Page "POM ErrEDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_ErrECapDlg(var P: TestPage "POM ErrECapDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ErrECapDlg(var P: TestPage "POM ErrECapDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ErrECapDlg(var P: TestPage "POM ErrECapDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ErrECapDlg(var P: TestPage "POM ErrECapDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ErrECapDlg(var P: TestPage "POM ErrECapDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ErrECapDlg(var P: TestPage "POM ErrECapDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ErrECapDlg(var P: TestPage "POM ErrECapDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_ErrECapDlg(var P: TestPage "POM ErrECapDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ErrECapDlg(var P: TestPage "POM ErrECapDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ErrECapDlg(var P: TestPage "POM ErrECapDlg") begin P.OpenView(); end;
    local procedure R_ErrECapDlg(var P: TestPage "POM ErrECapDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_ErrECapDlg(P) then E('pe'); if not TCap_ErrECapDlg(P) then E('cap'); if not TNo_ErrECapDlg(P) then E('no'); if not TNote_ErrECapDlg(P) then E('note'); if not TNameE_ErrECapDlg(P) then E('nameE');
    end;
    local procedure W_ErrECapDlg(var P: TestPage "POM ErrECapDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_ErrECapDlg(P) then E('set') else S('set', 'ok'); if not TClose_ErrECapDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_ErrECapDlg(var P: TestPage "POM ErrECapDlg") begin R_ErrECapDlg(P); if not TSet_ErrECapDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_ErrECapDlg(var Pg: Page "POM ErrECapDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_ErrECapDlg(var Pg: Page "POM ErrECapDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_TfDlg(var P: TestPage "POM TfDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_TfDlg(var P: TestPage "POM TfDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_TfDlg(var P: TestPage "POM TfDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_TfDlg(var P: TestPage "POM TfDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_TfDlg(var P: TestPage "POM TfDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_TfDlg(var P: TestPage "POM TfDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_TfDlg(var P: TestPage "POM TfDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_TfDlg(var P: TestPage "POM TfDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_TfDlg(var P: TestPage "POM TfDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_TfDlg(var P: TestPage "POM TfDlg") begin P.OpenView(); end;
    local procedure R_TfDlg(var P: TestPage "POM TfDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_TfDlg(P) then E('pe'); if not TCap_TfDlg(P) then E('cap'); if not TNo_TfDlg(P) then E('no'); if not TNote_TfDlg(P) then E('note'); if not TNameE_TfDlg(P) then E('nameE');
    end;
    local procedure W_TfDlg(var P: TestPage "POM TfDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_TfDlg(P) then E('set') else S('set', 'ok'); if not TClose_TfDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_TfDlg(var P: TestPage "POM TfDlg") begin R_TfDlg(P); if not TSet_TfDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_TfDlg(var Pg: Page "POM TfDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_TfDlg(var Pg: Page "POM TfDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_TfCapDlg(var P: TestPage "POM TfCapDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_TfCapDlg(var P: TestPage "POM TfCapDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_TfCapDlg(var P: TestPage "POM TfCapDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_TfCapDlg(var P: TestPage "POM TfCapDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_TfCapDlg(var P: TestPage "POM TfCapDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_TfCapDlg(var P: TestPage "POM TfCapDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_TfCapDlg(var P: TestPage "POM TfCapDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_TfCapDlg(var P: TestPage "POM TfCapDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_TfCapDlg(var P: TestPage "POM TfCapDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_TfCapDlg(var P: TestPage "POM TfCapDlg") begin P.OpenView(); end;
    local procedure R_TfCapDlg(var P: TestPage "POM TfCapDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_TfCapDlg(P) then E('pe'); if not TCap_TfCapDlg(P) then E('cap'); if not TNo_TfCapDlg(P) then E('no'); if not TNote_TfCapDlg(P) then E('note'); if not TNameE_TfCapDlg(P) then E('nameE');
    end;
    local procedure W_TfCapDlg(var P: TestPage "POM TfCapDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_TfCapDlg(P) then E('set') else S('set', 'ok'); if not TClose_TfCapDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_TfCapDlg(var P: TestPage "POM TfCapDlg") begin R_TfCapDlg(P); if not TSet_TfCapDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_TfCapDlg(var Pg: Page "POM TfCapDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_TfCapDlg(var Pg: Page "POM TfCapDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_ErrTInsOffDlg(var P: TestPage "POM ErrTInsOffDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ErrTInsOffDlg(var P: TestPage "POM ErrTInsOffDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ErrTInsOffDlg(var P: TestPage "POM ErrTInsOffDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ErrTInsOffDlg(var P: TestPage "POM ErrTInsOffDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ErrTInsOffDlg(var P: TestPage "POM ErrTInsOffDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ErrTInsOffDlg(var P: TestPage "POM ErrTInsOffDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ErrTInsOffDlg(var P: TestPage "POM ErrTInsOffDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_ErrTInsOffDlg(var P: TestPage "POM ErrTInsOffDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ErrTInsOffDlg(var P: TestPage "POM ErrTInsOffDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ErrTInsOffDlg(var P: TestPage "POM ErrTInsOffDlg") begin P.OpenView(); end;
    local procedure R_ErrTInsOffDlg(var P: TestPage "POM ErrTInsOffDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_ErrTInsOffDlg(P) then E('pe'); if not TCap_ErrTInsOffDlg(P) then E('cap'); if not TNo_ErrTInsOffDlg(P) then E('no'); if not TNote_ErrTInsOffDlg(P) then E('note'); if not TNameE_ErrTInsOffDlg(P) then E('nameE');
    end;
    local procedure W_ErrTInsOffDlg(var P: TestPage "POM ErrTInsOffDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_ErrTInsOffDlg(P) then E('set') else S('set', 'ok'); if not TClose_ErrTInsOffDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_ErrTInsOffDlg(var P: TestPage "POM ErrTInsOffDlg") begin R_ErrTInsOffDlg(P); if not TSet_ErrTInsOffDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_ErrTInsOffDlg(var Pg: Page "POM ErrTInsOffDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_ErrTInsOffDlg(var Pg: Page "POM ErrTInsOffDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_ErrTModOffDlg(var P: TestPage "POM ErrTModOffDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ErrTModOffDlg(var P: TestPage "POM ErrTModOffDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ErrTModOffDlg(var P: TestPage "POM ErrTModOffDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ErrTModOffDlg(var P: TestPage "POM ErrTModOffDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ErrTModOffDlg(var P: TestPage "POM ErrTModOffDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ErrTModOffDlg(var P: TestPage "POM ErrTModOffDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ErrTModOffDlg(var P: TestPage "POM ErrTModOffDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_ErrTModOffDlg(var P: TestPage "POM ErrTModOffDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ErrTModOffDlg(var P: TestPage "POM ErrTModOffDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ErrTModOffDlg(var P: TestPage "POM ErrTModOffDlg") begin P.OpenView(); end;
    local procedure R_ErrTModOffDlg(var P: TestPage "POM ErrTModOffDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_ErrTModOffDlg(P) then E('pe'); if not TCap_ErrTModOffDlg(P) then E('cap'); if not TNo_ErrTModOffDlg(P) then E('no'); if not TNote_ErrTModOffDlg(P) then E('note'); if not TNameE_ErrTModOffDlg(P) then E('nameE');
    end;
    local procedure W_ErrTModOffDlg(var P: TestPage "POM ErrTModOffDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_ErrTModOffDlg(P) then E('set') else S('set', 'ok'); if not TClose_ErrTModOffDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_ErrTModOffDlg(var P: TestPage "POM ErrTModOffDlg") begin R_ErrTModOffDlg(P); if not TSet_ErrTModOffDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_ErrTModOffDlg(var Pg: Page "POM ErrTModOffDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_ErrTModOffDlg(var Pg: Page "POM ErrTModOffDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_ErrTRoDlg(var P: TestPage "POM ErrTRoDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ErrTRoDlg(var P: TestPage "POM ErrTRoDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ErrTRoDlg(var P: TestPage "POM ErrTRoDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ErrTRoDlg(var P: TestPage "POM ErrTRoDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ErrTRoDlg(var P: TestPage "POM ErrTRoDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ErrTRoDlg(var P: TestPage "POM ErrTRoDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ErrTRoDlg(var P: TestPage "POM ErrTRoDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_ErrTRoDlg(var P: TestPage "POM ErrTRoDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ErrTRoDlg(var P: TestPage "POM ErrTRoDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ErrTRoDlg(var P: TestPage "POM ErrTRoDlg") begin P.OpenView(); end;
    local procedure R_ErrTRoDlg(var P: TestPage "POM ErrTRoDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_ErrTRoDlg(P) then E('pe'); if not TCap_ErrTRoDlg(P) then E('cap'); if not TNo_ErrTRoDlg(P) then E('no'); if not TNote_ErrTRoDlg(P) then E('note'); if not TNameE_ErrTRoDlg(P) then E('nameE');
    end;
    local procedure W_ErrTRoDlg(var P: TestPage "POM ErrTRoDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_ErrTRoDlg(P) then E('set') else S('set', 'ok'); if not TClose_ErrTRoDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_ErrTRoDlg(var P: TestPage "POM ErrTRoDlg") begin R_ErrTRoDlg(P); if not TSet_ErrTRoDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_ErrTRoDlg(var Pg: Page "POM ErrTRoDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_ErrTRoDlg(var Pg: Page "POM ErrTRoDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_SubDlg(var P: TestPage "POM SubDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_SubDlg(var P: TestPage "POM SubDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_SubDlg(var P: TestPage "POM SubDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_SubDlg(var P: TestPage "POM SubDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_SubDlg(var P: TestPage "POM SubDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_SubDlg(var P: TestPage "POM SubDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_SubDlg(var P: TestPage "POM SubDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_SubDlg(var P: TestPage "POM SubDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_SubDlg(var P: TestPage "POM SubDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_SubDlg(var P: TestPage "POM SubDlg") begin P.OpenView(); end;
    local procedure R_SubDlg(var P: TestPage "POM SubDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_SubDlg(P) then E('pe'); if not TCap_SubDlg(P) then E('cap'); if not TNo_SubDlg(P) then E('no'); if not TNote_SubDlg(P) then E('note'); if not TNameE_SubDlg(P) then E('nameE');
    end;
    local procedure W_SubDlg(var P: TestPage "POM SubDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_SubDlg(P) then E('set') else S('set', 'ok'); if not TClose_SubDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_SubDlg(var P: TestPage "POM SubDlg") begin R_SubDlg(P); if not TSet_SubDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_SubDlg(var Pg: Page "POM SubDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_SubDlg(var Pg: Page "POM SubDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_XErrDlg(var P: TestPage "POM XErrDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_XErrDlg(var P: TestPage "POM XErrDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_XErrDlg(var P: TestPage "POM XErrDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_XErrDlg(var P: TestPage "POM XErrDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_XErrDlg(var P: TestPage "POM XErrDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_XErrDlg(var P: TestPage "POM XErrDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_XErrDlg(var P: TestPage "POM XErrDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_XErrDlg(var P: TestPage "POM XErrDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_XErrDlg(var P: TestPage "POM XErrDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_XErrDlg(var P: TestPage "POM XErrDlg") begin P.OpenView(); end;
    local procedure R_XErrDlg(var P: TestPage "POM XErrDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_XErrDlg(P) then E('pe'); if not TCap_XErrDlg(P) then E('cap'); if not TNo_XErrDlg(P) then E('no'); if not TNote_XErrDlg(P) then E('note'); if not TNameE_XErrDlg(P) then E('nameE');
    end;
    local procedure W_XErrDlg(var P: TestPage "POM XErrDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_XErrDlg(P) then E('set') else S('set', 'ok'); if not TClose_XErrDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_XErrDlg(var P: TestPage "POM XErrDlg") begin R_XErrDlg(P); if not TSet_XErrDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_XErrDlg(var Pg: Page "POM XErrDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_XErrDlg(var Pg: Page "POM XErrDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_ErrTNav(var P: TestPage "POM ErrTNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ErrTNav(var P: TestPage "POM ErrTNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ErrTNav(var P: TestPage "POM ErrTNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ErrTNav(var P: TestPage "POM ErrTNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ErrTNav(var P: TestPage "POM ErrTNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ErrTNav(var P: TestPage "POM ErrTNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ErrTNav(var P: TestPage "POM ErrTNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_ErrTNav(var P: TestPage "POM ErrTNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ErrTNav(var P: TestPage "POM ErrTNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ErrTNav(var P: TestPage "POM ErrTNav") begin P.OpenView(); end;
    local procedure R_ErrTNav(var P: TestPage "POM ErrTNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_ErrTNav(P) then E('pe'); if not TCap_ErrTNav(P) then E('cap'); if not TNo_ErrTNav(P) then E('no'); if not TNote_ErrTNav(P) then E('note'); if not TNameE_ErrTNav(P) then E('nameE');
    end;
    local procedure W_ErrTNav(var P: TestPage "POM ErrTNav")
    var Row: Record "POM Row";
    begin
        if not TSet_ErrTNav(P) then E('set') else S('set', 'ok'); if not TClose_ErrTNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_ErrTNav(var P: TestPage "POM ErrTNav") begin R_ErrTNav(P); if not TSet_ErrTNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_ErrTNav(var Pg: Page "POM ErrTNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_ErrTNav(var Pg: Page "POM ErrTNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_ErrTCapNav(var P: TestPage "POM ErrTCapNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ErrTCapNav(var P: TestPage "POM ErrTCapNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ErrTCapNav(var P: TestPage "POM ErrTCapNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ErrTCapNav(var P: TestPage "POM ErrTCapNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ErrTCapNav(var P: TestPage "POM ErrTCapNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ErrTCapNav(var P: TestPage "POM ErrTCapNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ErrTCapNav(var P: TestPage "POM ErrTCapNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_ErrTCapNav(var P: TestPage "POM ErrTCapNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ErrTCapNav(var P: TestPage "POM ErrTCapNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ErrTCapNav(var P: TestPage "POM ErrTCapNav") begin P.OpenView(); end;
    local procedure R_ErrTCapNav(var P: TestPage "POM ErrTCapNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_ErrTCapNav(P) then E('pe'); if not TCap_ErrTCapNav(P) then E('cap'); if not TNo_ErrTCapNav(P) then E('no'); if not TNote_ErrTCapNav(P) then E('note'); if not TNameE_ErrTCapNav(P) then E('nameE');
    end;
    local procedure W_ErrTCapNav(var P: TestPage "POM ErrTCapNav")
    var Row: Record "POM Row";
    begin
        if not TSet_ErrTCapNav(P) then E('set') else S('set', 'ok'); if not TClose_ErrTCapNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_ErrTCapNav(var P: TestPage "POM ErrTCapNav") begin R_ErrTCapNav(P); if not TSet_ErrTCapNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_ErrTCapNav(var Pg: Page "POM ErrTCapNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_ErrTCapNav(var Pg: Page "POM ErrTCapNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_ErrENav(var P: TestPage "POM ErrENav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ErrENav(var P: TestPage "POM ErrENav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ErrENav(var P: TestPage "POM ErrENav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ErrENav(var P: TestPage "POM ErrENav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ErrENav(var P: TestPage "POM ErrENav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ErrENav(var P: TestPage "POM ErrENav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ErrENav(var P: TestPage "POM ErrENav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_ErrENav(var P: TestPage "POM ErrENav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ErrENav(var P: TestPage "POM ErrENav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ErrENav(var P: TestPage "POM ErrENav") begin P.OpenView(); end;
    local procedure R_ErrENav(var P: TestPage "POM ErrENav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_ErrENav(P) then E('pe'); if not TCap_ErrENav(P) then E('cap'); if not TNo_ErrENav(P) then E('no'); if not TNote_ErrENav(P) then E('note'); if not TNameE_ErrENav(P) then E('nameE');
    end;
    local procedure W_ErrENav(var P: TestPage "POM ErrENav")
    var Row: Record "POM Row";
    begin
        if not TSet_ErrENav(P) then E('set') else S('set', 'ok'); if not TClose_ErrENav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_ErrENav(var P: TestPage "POM ErrENav") begin R_ErrENav(P); if not TSet_ErrENav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_ErrENav(var Pg: Page "POM ErrENav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_ErrENav(var Pg: Page "POM ErrENav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_ErrECapNav(var P: TestPage "POM ErrECapNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ErrECapNav(var P: TestPage "POM ErrECapNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ErrECapNav(var P: TestPage "POM ErrECapNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ErrECapNav(var P: TestPage "POM ErrECapNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ErrECapNav(var P: TestPage "POM ErrECapNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ErrECapNav(var P: TestPage "POM ErrECapNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ErrECapNav(var P: TestPage "POM ErrECapNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_ErrECapNav(var P: TestPage "POM ErrECapNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ErrECapNav(var P: TestPage "POM ErrECapNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ErrECapNav(var P: TestPage "POM ErrECapNav") begin P.OpenView(); end;
    local procedure R_ErrECapNav(var P: TestPage "POM ErrECapNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_ErrECapNav(P) then E('pe'); if not TCap_ErrECapNav(P) then E('cap'); if not TNo_ErrECapNav(P) then E('no'); if not TNote_ErrECapNav(P) then E('note'); if not TNameE_ErrECapNav(P) then E('nameE');
    end;
    local procedure W_ErrECapNav(var P: TestPage "POM ErrECapNav")
    var Row: Record "POM Row";
    begin
        if not TSet_ErrECapNav(P) then E('set') else S('set', 'ok'); if not TClose_ErrECapNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_ErrECapNav(var P: TestPage "POM ErrECapNav") begin R_ErrECapNav(P); if not TSet_ErrECapNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_ErrECapNav(var Pg: Page "POM ErrECapNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_ErrECapNav(var Pg: Page "POM ErrECapNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_TfNav(var P: TestPage "POM TfNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_TfNav(var P: TestPage "POM TfNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_TfNav(var P: TestPage "POM TfNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_TfNav(var P: TestPage "POM TfNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_TfNav(var P: TestPage "POM TfNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_TfNav(var P: TestPage "POM TfNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_TfNav(var P: TestPage "POM TfNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_TfNav(var P: TestPage "POM TfNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_TfNav(var P: TestPage "POM TfNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_TfNav(var P: TestPage "POM TfNav") begin P.OpenView(); end;
    local procedure R_TfNav(var P: TestPage "POM TfNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_TfNav(P) then E('pe'); if not TCap_TfNav(P) then E('cap'); if not TNo_TfNav(P) then E('no'); if not TNote_TfNav(P) then E('note'); if not TNameE_TfNav(P) then E('nameE');
    end;
    local procedure W_TfNav(var P: TestPage "POM TfNav")
    var Row: Record "POM Row";
    begin
        if not TSet_TfNav(P) then E('set') else S('set', 'ok'); if not TClose_TfNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_TfNav(var P: TestPage "POM TfNav") begin R_TfNav(P); if not TSet_TfNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_TfNav(var Pg: Page "POM TfNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_TfNav(var Pg: Page "POM TfNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_TfCapNav(var P: TestPage "POM TfCapNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_TfCapNav(var P: TestPage "POM TfCapNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_TfCapNav(var P: TestPage "POM TfCapNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_TfCapNav(var P: TestPage "POM TfCapNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_TfCapNav(var P: TestPage "POM TfCapNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_TfCapNav(var P: TestPage "POM TfCapNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_TfCapNav(var P: TestPage "POM TfCapNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_TfCapNav(var P: TestPage "POM TfCapNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_TfCapNav(var P: TestPage "POM TfCapNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_TfCapNav(var P: TestPage "POM TfCapNav") begin P.OpenView(); end;
    local procedure R_TfCapNav(var P: TestPage "POM TfCapNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_TfCapNav(P) then E('pe'); if not TCap_TfCapNav(P) then E('cap'); if not TNo_TfCapNav(P) then E('no'); if not TNote_TfCapNav(P) then E('note'); if not TNameE_TfCapNav(P) then E('nameE');
    end;
    local procedure W_TfCapNav(var P: TestPage "POM TfCapNav")
    var Row: Record "POM Row";
    begin
        if not TSet_TfCapNav(P) then E('set') else S('set', 'ok'); if not TClose_TfCapNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_TfCapNav(var P: TestPage "POM TfCapNav") begin R_TfCapNav(P); if not TSet_TfCapNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_TfCapNav(var Pg: Page "POM TfCapNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_TfCapNav(var Pg: Page "POM TfCapNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_ErrTInsOffNav(var P: TestPage "POM ErrTInsOffNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ErrTInsOffNav(var P: TestPage "POM ErrTInsOffNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ErrTInsOffNav(var P: TestPage "POM ErrTInsOffNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ErrTInsOffNav(var P: TestPage "POM ErrTInsOffNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ErrTInsOffNav(var P: TestPage "POM ErrTInsOffNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ErrTInsOffNav(var P: TestPage "POM ErrTInsOffNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ErrTInsOffNav(var P: TestPage "POM ErrTInsOffNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_ErrTInsOffNav(var P: TestPage "POM ErrTInsOffNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ErrTInsOffNav(var P: TestPage "POM ErrTInsOffNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ErrTInsOffNav(var P: TestPage "POM ErrTInsOffNav") begin P.OpenView(); end;
    local procedure R_ErrTInsOffNav(var P: TestPage "POM ErrTInsOffNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_ErrTInsOffNav(P) then E('pe'); if not TCap_ErrTInsOffNav(P) then E('cap'); if not TNo_ErrTInsOffNav(P) then E('no'); if not TNote_ErrTInsOffNav(P) then E('note'); if not TNameE_ErrTInsOffNav(P) then E('nameE');
    end;
    local procedure W_ErrTInsOffNav(var P: TestPage "POM ErrTInsOffNav")
    var Row: Record "POM Row";
    begin
        if not TSet_ErrTInsOffNav(P) then E('set') else S('set', 'ok'); if not TClose_ErrTInsOffNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_ErrTInsOffNav(var P: TestPage "POM ErrTInsOffNav") begin R_ErrTInsOffNav(P); if not TSet_ErrTInsOffNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_ErrTInsOffNav(var Pg: Page "POM ErrTInsOffNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_ErrTInsOffNav(var Pg: Page "POM ErrTInsOffNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_ErrTModOffNav(var P: TestPage "POM ErrTModOffNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ErrTModOffNav(var P: TestPage "POM ErrTModOffNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ErrTModOffNav(var P: TestPage "POM ErrTModOffNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ErrTModOffNav(var P: TestPage "POM ErrTModOffNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ErrTModOffNav(var P: TestPage "POM ErrTModOffNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ErrTModOffNav(var P: TestPage "POM ErrTModOffNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ErrTModOffNav(var P: TestPage "POM ErrTModOffNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_ErrTModOffNav(var P: TestPage "POM ErrTModOffNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ErrTModOffNav(var P: TestPage "POM ErrTModOffNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ErrTModOffNav(var P: TestPage "POM ErrTModOffNav") begin P.OpenView(); end;
    local procedure R_ErrTModOffNav(var P: TestPage "POM ErrTModOffNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_ErrTModOffNav(P) then E('pe'); if not TCap_ErrTModOffNav(P) then E('cap'); if not TNo_ErrTModOffNav(P) then E('no'); if not TNote_ErrTModOffNav(P) then E('note'); if not TNameE_ErrTModOffNav(P) then E('nameE');
    end;
    local procedure W_ErrTModOffNav(var P: TestPage "POM ErrTModOffNav")
    var Row: Record "POM Row";
    begin
        if not TSet_ErrTModOffNav(P) then E('set') else S('set', 'ok'); if not TClose_ErrTModOffNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_ErrTModOffNav(var P: TestPage "POM ErrTModOffNav") begin R_ErrTModOffNav(P); if not TSet_ErrTModOffNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_ErrTModOffNav(var Pg: Page "POM ErrTModOffNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_ErrTModOffNav(var Pg: Page "POM ErrTModOffNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_ErrTRoNav(var P: TestPage "POM ErrTRoNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ErrTRoNav(var P: TestPage "POM ErrTRoNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ErrTRoNav(var P: TestPage "POM ErrTRoNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ErrTRoNav(var P: TestPage "POM ErrTRoNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ErrTRoNav(var P: TestPage "POM ErrTRoNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ErrTRoNav(var P: TestPage "POM ErrTRoNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ErrTRoNav(var P: TestPage "POM ErrTRoNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_ErrTRoNav(var P: TestPage "POM ErrTRoNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ErrTRoNav(var P: TestPage "POM ErrTRoNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ErrTRoNav(var P: TestPage "POM ErrTRoNav") begin P.OpenView(); end;
    local procedure R_ErrTRoNav(var P: TestPage "POM ErrTRoNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_ErrTRoNav(P) then E('pe'); if not TCap_ErrTRoNav(P) then E('cap'); if not TNo_ErrTRoNav(P) then E('no'); if not TNote_ErrTRoNav(P) then E('note'); if not TNameE_ErrTRoNav(P) then E('nameE');
    end;
    local procedure W_ErrTRoNav(var P: TestPage "POM ErrTRoNav")
    var Row: Record "POM Row";
    begin
        if not TSet_ErrTRoNav(P) then E('set') else S('set', 'ok'); if not TClose_ErrTRoNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_ErrTRoNav(var P: TestPage "POM ErrTRoNav") begin R_ErrTRoNav(P); if not TSet_ErrTRoNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_ErrTRoNav(var Pg: Page "POM ErrTRoNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_ErrTRoNav(var Pg: Page "POM ErrTRoNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_SubNav(var P: TestPage "POM SubNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_SubNav(var P: TestPage "POM SubNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_SubNav(var P: TestPage "POM SubNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_SubNav(var P: TestPage "POM SubNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_SubNav(var P: TestPage "POM SubNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_SubNav(var P: TestPage "POM SubNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_SubNav(var P: TestPage "POM SubNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_SubNav(var P: TestPage "POM SubNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_SubNav(var P: TestPage "POM SubNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_SubNav(var P: TestPage "POM SubNav") begin P.OpenView(); end;
    local procedure R_SubNav(var P: TestPage "POM SubNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_SubNav(P) then E('pe'); if not TCap_SubNav(P) then E('cap'); if not TNo_SubNav(P) then E('no'); if not TNote_SubNav(P) then E('note'); if not TNameE_SubNav(P) then E('nameE');
    end;
    local procedure W_SubNav(var P: TestPage "POM SubNav")
    var Row: Record "POM Row";
    begin
        if not TSet_SubNav(P) then E('set') else S('set', 'ok'); if not TClose_SubNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_SubNav(var P: TestPage "POM SubNav") begin R_SubNav(P); if not TSet_SubNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_SubNav(var Pg: Page "POM SubNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_SubNav(var Pg: Page "POM SubNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_XErrNav(var P: TestPage "POM XErrNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_XErrNav(var P: TestPage "POM XErrNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_XErrNav(var P: TestPage "POM XErrNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_XErrNav(var P: TestPage "POM XErrNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_XErrNav(var P: TestPage "POM XErrNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_XErrNav(var P: TestPage "POM XErrNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_XErrNav(var P: TestPage "POM XErrNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_XErrNav(var P: TestPage "POM XErrNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_XErrNav(var P: TestPage "POM XErrNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_XErrNav(var P: TestPage "POM XErrNav") begin P.OpenView(); end;
    local procedure R_XErrNav(var P: TestPage "POM XErrNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_XErrNav(P) then E('pe'); if not TCap_XErrNav(P) then E('cap'); if not TNo_XErrNav(P) then E('no'); if not TNote_XErrNav(P) then E('note'); if not TNameE_XErrNav(P) then E('nameE');
    end;
    local procedure W_XErrNav(var P: TestPage "POM XErrNav")
    var Row: Record "POM Row";
    begin
        if not TSet_XErrNav(P) then E('set') else S('set', 'ok'); if not TClose_XErrNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_XErrNav(var P: TestPage "POM XErrNav") begin R_XErrNav(P); if not TSet_XErrNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_XErrNav(var Pg: Page "POM XErrNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_XErrNav(var Pg: Page "POM XErrNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_StvDlg(var P: TestPage "POM StvDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_StvDlg(var P: TestPage "POM StvDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_StvDlg(var P: TestPage "POM StvDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_StvDlg(var P: TestPage "POM StvDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_StvDlg(var P: TestPage "POM StvDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_StvDlg(var P: TestPage "POM StvDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_StvDlg(var P: TestPage "POM StvDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_StvDlg(var P: TestPage "POM StvDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_StvDlg(var P: TestPage "POM StvDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_StvDlg(var P: TestPage "POM StvDlg") begin P.OpenView(); end;
    local procedure R_StvDlg(var P: TestPage "POM StvDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_StvDlg(P) then E('pe'); if not TCap_StvDlg(P) then E('cap'); if not TNo_StvDlg(P) then E('no'); if not TNote_StvDlg(P) then E('note'); if not TNameE_StvDlg(P) then E('nameE');
    end;
    local procedure W_StvDlg(var P: TestPage "POM StvDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_StvDlg(P) then E('set') else S('set', 'ok'); if not TClose_StvDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_StvDlg(var P: TestPage "POM StvDlg") begin R_StvDlg(P); if not TSet_StvDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_StvDlg(var Pg: Page "POM StvDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_StvDlg(var Pg: Page "POM StvDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_FltDlg(var P: TestPage "POM FltDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_FltDlg(var P: TestPage "POM FltDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_FltDlg(var P: TestPage "POM FltDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_FltDlg(var P: TestPage "POM FltDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_FltDlg(var P: TestPage "POM FltDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_FltDlg(var P: TestPage "POM FltDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_FltDlg(var P: TestPage "POM FltDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_FltDlg(var P: TestPage "POM FltDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_FltDlg(var P: TestPage "POM FltDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_FltDlg(var P: TestPage "POM FltDlg") begin P.OpenView(); end;
    local procedure R_FltDlg(var P: TestPage "POM FltDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_FltDlg(P) then E('pe'); if not TCap_FltDlg(P) then E('cap'); if not TNo_FltDlg(P) then E('no'); if not TNote_FltDlg(P) then E('note'); if not TNameE_FltDlg(P) then E('nameE');
    end;
    local procedure W_FltDlg(var P: TestPage "POM FltDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_FltDlg(P) then E('set') else S('set', 'ok'); if not TClose_FltDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_FltDlg(var P: TestPage "POM FltDlg") begin R_FltDlg(P); if not TSet_FltDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_FltDlg(var Pg: Page "POM FltDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_FltDlg(var Pg: Page "POM FltDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_TmpDlg(var P: TestPage "POM TmpDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_TmpDlg(var P: TestPage "POM TmpDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_TmpDlg(var P: TestPage "POM TmpDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_TmpDlg(var P: TestPage "POM TmpDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_TmpDlg(var P: TestPage "POM TmpDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_TmpDlg(var P: TestPage "POM TmpDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_TmpDlg(var P: TestPage "POM TmpDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_TmpDlg(var P: TestPage "POM TmpDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_TmpDlg(var P: TestPage "POM TmpDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_TmpDlg(var P: TestPage "POM TmpDlg") begin P.OpenView(); end;
    local procedure R_TmpDlg(var P: TestPage "POM TmpDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_TmpDlg(P) then E('pe'); if not TCap_TmpDlg(P) then E('cap'); if not TNo_TmpDlg(P) then E('no'); if not TNote_TmpDlg(P) then E('note'); if not TNameE_TmpDlg(P) then E('nameE');
    end;
    local procedure W_TmpDlg(var P: TestPage "POM TmpDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_TmpDlg(P) then E('set') else S('set', 'ok'); if not TClose_TmpDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_TmpDlg(var P: TestPage "POM TmpDlg") begin R_TmpDlg(P); if not TSet_TmpDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_TmpDlg(var Pg: Page "POM TmpDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_TmpDlg(var Pg: Page "POM TmpDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_PartDlg(var P: TestPage "POM PartDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_PartDlg(var P: TestPage "POM PartDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_PartDlg(var P: TestPage "POM PartDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_PartDlg(var P: TestPage "POM PartDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_PartDlg(var P: TestPage "POM PartDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_PartDlg(var P: TestPage "POM PartDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_PartDlg(var P: TestPage "POM PartDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_PartDlg(var P: TestPage "POM PartDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_PartDlg(var P: TestPage "POM PartDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_PartDlg(var P: TestPage "POM PartDlg") begin P.OpenView(); end;
    local procedure R_PartDlg(var P: TestPage "POM PartDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_PartDlg(P) then E('pe'); if not TCap_PartDlg(P) then E('cap'); if not TNo_PartDlg(P) then E('no'); if not TNote_PartDlg(P) then E('note'); if not TNameE_PartDlg(P) then E('nameE');
    end;
    local procedure W_PartDlg(var P: TestPage "POM PartDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_PartDlg(P) then E('set') else S('set', 'ok'); if not TClose_PartDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_PartDlg(var P: TestPage "POM PartDlg") begin R_PartDlg(P); if not TSet_PartDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_PartDlg(var Pg: Page "POM PartDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_PartDlg(var Pg: Page "POM PartDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_DelDlg(var P: TestPage "POM DelDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_DelDlg(var P: TestPage "POM DelDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_DelDlg(var P: TestPage "POM DelDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_DelDlg(var P: TestPage "POM DelDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_DelDlg(var P: TestPage "POM DelDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DelDlg(var P: TestPage "POM DelDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DelDlg(var P: TestPage "POM DelDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_DelDlg(var P: TestPage "POM DelDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DelDlg(var P: TestPage "POM DelDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DelDlg(var P: TestPage "POM DelDlg") begin P.OpenView(); end;
    local procedure R_DelDlg(var P: TestPage "POM DelDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_DelDlg(P) then E('pe'); if not TCap_DelDlg(P) then E('cap'); if not TNo_DelDlg(P) then E('no'); if not TNote_DelDlg(P) then E('note'); if not TNameE_DelDlg(P) then E('nameE');
    end;
    local procedure W_DelDlg(var P: TestPage "POM DelDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_DelDlg(P) then E('set') else S('set', 'ok'); if not TClose_DelDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_DelDlg(var P: TestPage "POM DelDlg") begin R_DelDlg(P); if not TSet_DelDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_DelDlg(var Pg: Page "POM DelDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DelDlg(var Pg: Page "POM DelDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_RepDlg(var P: TestPage "POM RepDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_RepDlg(var P: TestPage "POM RepDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_RepDlg(var P: TestPage "POM RepDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_RepDlg(var P: TestPage "POM RepDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_RepDlg(var P: TestPage "POM RepDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_RepDlg(var P: TestPage "POM RepDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_RepDlg(var P: TestPage "POM RepDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_RepDlg(var P: TestPage "POM RepDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_RepDlg(var P: TestPage "POM RepDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_RepDlg(var P: TestPage "POM RepDlg") begin P.OpenView(); end;
    local procedure R_RepDlg(var P: TestPage "POM RepDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_RepDlg(P) then E('pe'); if not TCap_RepDlg(P) then E('cap'); if not TNo_RepDlg(P) then E('no'); if not TNote_RepDlg(P) then E('note'); if not TNameE_RepDlg(P) then E('nameE');
    end;
    local procedure W_RepDlg(var P: TestPage "POM RepDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_RepDlg(P) then E('set') else S('set', 'ok'); if not TClose_RepDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_RepDlg(var P: TestPage "POM RepDlg") begin R_RepDlg(P); if not TSet_RepDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_RepDlg(var Pg: Page "POM RepDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_RepDlg(var Pg: Page "POM RepDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_StvNav(var P: TestPage "POM StvNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_StvNav(var P: TestPage "POM StvNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_StvNav(var P: TestPage "POM StvNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_StvNav(var P: TestPage "POM StvNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_StvNav(var P: TestPage "POM StvNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_StvNav(var P: TestPage "POM StvNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_StvNav(var P: TestPage "POM StvNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_StvNav(var P: TestPage "POM StvNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_StvNav(var P: TestPage "POM StvNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_StvNav(var P: TestPage "POM StvNav") begin P.OpenView(); end;
    local procedure R_StvNav(var P: TestPage "POM StvNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_StvNav(P) then E('pe'); if not TCap_StvNav(P) then E('cap'); if not TNo_StvNav(P) then E('no'); if not TNote_StvNav(P) then E('note'); if not TNameE_StvNav(P) then E('nameE');
    end;
    local procedure W_StvNav(var P: TestPage "POM StvNav")
    var Row: Record "POM Row";
    begin
        if not TSet_StvNav(P) then E('set') else S('set', 'ok'); if not TClose_StvNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_StvNav(var P: TestPage "POM StvNav") begin R_StvNav(P); if not TSet_StvNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_StvNav(var Pg: Page "POM StvNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_StvNav(var Pg: Page "POM StvNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_FltNav(var P: TestPage "POM FltNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_FltNav(var P: TestPage "POM FltNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_FltNav(var P: TestPage "POM FltNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_FltNav(var P: TestPage "POM FltNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_FltNav(var P: TestPage "POM FltNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_FltNav(var P: TestPage "POM FltNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_FltNav(var P: TestPage "POM FltNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_FltNav(var P: TestPage "POM FltNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_FltNav(var P: TestPage "POM FltNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_FltNav(var P: TestPage "POM FltNav") begin P.OpenView(); end;
    local procedure R_FltNav(var P: TestPage "POM FltNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_FltNav(P) then E('pe'); if not TCap_FltNav(P) then E('cap'); if not TNo_FltNav(P) then E('no'); if not TNote_FltNav(P) then E('note'); if not TNameE_FltNav(P) then E('nameE');
    end;
    local procedure W_FltNav(var P: TestPage "POM FltNav")
    var Row: Record "POM Row";
    begin
        if not TSet_FltNav(P) then E('set') else S('set', 'ok'); if not TClose_FltNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_FltNav(var P: TestPage "POM FltNav") begin R_FltNav(P); if not TSet_FltNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_FltNav(var Pg: Page "POM FltNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_FltNav(var Pg: Page "POM FltNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_TmpNav(var P: TestPage "POM TmpNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_TmpNav(var P: TestPage "POM TmpNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_TmpNav(var P: TestPage "POM TmpNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_TmpNav(var P: TestPage "POM TmpNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_TmpNav(var P: TestPage "POM TmpNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_TmpNav(var P: TestPage "POM TmpNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_TmpNav(var P: TestPage "POM TmpNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_TmpNav(var P: TestPage "POM TmpNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_TmpNav(var P: TestPage "POM TmpNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_TmpNav(var P: TestPage "POM TmpNav") begin P.OpenView(); end;
    local procedure R_TmpNav(var P: TestPage "POM TmpNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_TmpNav(P) then E('pe'); if not TCap_TmpNav(P) then E('cap'); if not TNo_TmpNav(P) then E('no'); if not TNote_TmpNav(P) then E('note'); if not TNameE_TmpNav(P) then E('nameE');
    end;
    local procedure W_TmpNav(var P: TestPage "POM TmpNav")
    var Row: Record "POM Row";
    begin
        if not TSet_TmpNav(P) then E('set') else S('set', 'ok'); if not TClose_TmpNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_TmpNav(var P: TestPage "POM TmpNav") begin R_TmpNav(P); if not TSet_TmpNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_TmpNav(var Pg: Page "POM TmpNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_TmpNav(var Pg: Page "POM TmpNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_PartNav(var P: TestPage "POM PartNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_PartNav(var P: TestPage "POM PartNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_PartNav(var P: TestPage "POM PartNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_PartNav(var P: TestPage "POM PartNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_PartNav(var P: TestPage "POM PartNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_PartNav(var P: TestPage "POM PartNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_PartNav(var P: TestPage "POM PartNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_PartNav(var P: TestPage "POM PartNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_PartNav(var P: TestPage "POM PartNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_PartNav(var P: TestPage "POM PartNav") begin P.OpenView(); end;
    local procedure R_PartNav(var P: TestPage "POM PartNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_PartNav(P) then E('pe'); if not TCap_PartNav(P) then E('cap'); if not TNo_PartNav(P) then E('no'); if not TNote_PartNav(P) then E('note'); if not TNameE_PartNav(P) then E('nameE');
    end;
    local procedure W_PartNav(var P: TestPage "POM PartNav")
    var Row: Record "POM Row";
    begin
        if not TSet_PartNav(P) then E('set') else S('set', 'ok'); if not TClose_PartNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_PartNav(var P: TestPage "POM PartNav") begin R_PartNav(P); if not TSet_PartNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_PartNav(var Pg: Page "POM PartNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_PartNav(var Pg: Page "POM PartNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_DelNav(var P: TestPage "POM DelNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_DelNav(var P: TestPage "POM DelNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_DelNav(var P: TestPage "POM DelNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_DelNav(var P: TestPage "POM DelNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_DelNav(var P: TestPage "POM DelNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DelNav(var P: TestPage "POM DelNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DelNav(var P: TestPage "POM DelNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_DelNav(var P: TestPage "POM DelNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DelNav(var P: TestPage "POM DelNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DelNav(var P: TestPage "POM DelNav") begin P.OpenView(); end;
    local procedure R_DelNav(var P: TestPage "POM DelNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_DelNav(P) then E('pe'); if not TCap_DelNav(P) then E('cap'); if not TNo_DelNav(P) then E('no'); if not TNote_DelNav(P) then E('note'); if not TNameE_DelNav(P) then E('nameE');
    end;
    local procedure W_DelNav(var P: TestPage "POM DelNav")
    var Row: Record "POM Row";
    begin
        if not TSet_DelNav(P) then E('set') else S('set', 'ok'); if not TClose_DelNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_DelNav(var P: TestPage "POM DelNav") begin R_DelNav(P); if not TSet_DelNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_DelNav(var Pg: Page "POM DelNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DelNav(var Pg: Page "POM DelNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_RepNav(var P: TestPage "POM RepNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_RepNav(var P: TestPage "POM RepNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_RepNav(var P: TestPage "POM RepNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_RepNav(var P: TestPage "POM RepNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_RepNav(var P: TestPage "POM RepNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_RepNav(var P: TestPage "POM RepNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_RepNav(var P: TestPage "POM RepNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_RepNav(var P: TestPage "POM RepNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_RepNav(var P: TestPage "POM RepNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_RepNav(var P: TestPage "POM RepNav") begin P.OpenView(); end;
    local procedure R_RepNav(var P: TestPage "POM RepNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_RepNav(P) then E('pe'); if not TCap_RepNav(P) then E('cap'); if not TNo_RepNav(P) then E('no'); if not TNote_RepNav(P) then E('note'); if not TNameE_RepNav(P) then E('nameE');
    end;
    local procedure W_RepNav(var P: TestPage "POM RepNav")
    var Row: Record "POM Row";
    begin
        if not TSet_RepNav(P) then E('set') else S('set', 'ok'); if not TClose_RepNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_RepNav(var P: TestPage "POM RepNav") begin R_RepNav(P); if not TSet_RepNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_RepNav(var Pg: Page "POM RepNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_RepNav(var Pg: Page "POM RepNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_XFDlg(var P: TestPage "POM XFDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_XFDlg(var P: TestPage "POM XFDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_XFDlg(var P: TestPage "POM XFDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_XFDlg(var P: TestPage "POM XFDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_XFDlg(var P: TestPage "POM XFDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_XFDlg(var P: TestPage "POM XFDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_XFDlg(var P: TestPage "POM XFDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_XFDlg(var P: TestPage "POM XFDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_XFDlg(var P: TestPage "POM XFDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_XFDlg(var P: TestPage "POM XFDlg") begin P.OpenView(); end;
    local procedure R_XFDlg(var P: TestPage "POM XFDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_XFDlg(P) then E('pe'); if not TCap_XFDlg(P) then E('cap'); if not TNo_XFDlg(P) then E('no'); if not TNote_XFDlg(P) then E('note'); if not TNameE_XFDlg(P) then E('nameE');
    end;
    local procedure W_XFDlg(var P: TestPage "POM XFDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_XFDlg(P) then E('set') else S('set', 'ok'); if not TClose_XFDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_XFDlg(var P: TestPage "POM XFDlg") begin R_XFDlg(P); if not TSet_XFDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_XFDlg(var Pg: Page "POM XFDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_XFDlg(var Pg: Page "POM XFDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_XFNav(var P: TestPage "POM XFNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_XFNav(var P: TestPage "POM XFNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_XFNav(var P: TestPage "POM XFNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_XFNav(var P: TestPage "POM XFNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_XFNav(var P: TestPage "POM XFNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_XFNav(var P: TestPage "POM XFNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_XFNav(var P: TestPage "POM XFNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_XFNav(var P: TestPage "POM XFNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_XFNav(var P: TestPage "POM XFNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_XFNav(var P: TestPage "POM XFNav") begin P.OpenView(); end;
    local procedure R_XFNav(var P: TestPage "POM XFNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_XFNav(P) then E('pe'); if not TCap_XFNav(P) then E('cap'); if not TNo_XFNav(P) then E('no'); if not TNote_XFNav(P) then E('note'); if not TNameE_XFNav(P) then E('nameE');
    end;
    local procedure W_XFNav(var P: TestPage "POM XFNav")
    var Row: Record "POM Row";
    begin
        if not TSet_XFNav(P) then E('set') else S('set', 'ok'); if not TClose_XFNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_XFNav(var P: TestPage "POM XFNav") begin R_XFNav(P); if not TSet_XFNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_XFNav(var Pg: Page "POM XFNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_XFNav(var Pg: Page "POM XFNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TPe_Dlg(var P: TestPage "POM Dlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_Dlg(var P: TestPage "POM Dlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_Dlg(var P: TestPage "POM Dlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_Dlg(var P: TestPage "POM Dlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_Dlg(var P: TestPage "POM Dlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_Dlg(var P: TestPage "POM Dlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_Dlg(var P: TestPage "POM Dlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_Dlg(var P: TestPage "POM Dlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_Dlg(var P: TestPage "POM Dlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_Dlg(var P: TestPage "POM Dlg") begin P.OpenView(); end;
    local procedure R_Dlg(var P: TestPage "POM Dlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_Dlg(P) then E('pe'); if not TCap_Dlg(P) then E('cap'); if not TNo_Dlg(P) then E('no'); if not TNote_Dlg(P) then E('note'); if not TNameE_Dlg(P) then E('nameE');
    end;
    local procedure W_Dlg(var P: TestPage "POM Dlg")
    var Row: Record "POM Row";
    begin
        if not TSet_Dlg(P) then E('set') else S('set', 'ok'); if not TClose_Dlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_Dlg(var P: TestPage "POM Dlg") begin R_Dlg(P); if not TSet_Dlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_Dlg(var Pg: Page "POM Dlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_Dlg(var Pg: Page "POM Dlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TryAct_Dlg(var L: TestPage "POM Launch") begin L.ADlg.Invoke(); end;
    [TryFunction] local procedure TPe_InsOffDlg(var P: TestPage "POM InsOffDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_InsOffDlg(var P: TestPage "POM InsOffDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_InsOffDlg(var P: TestPage "POM InsOffDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_InsOffDlg(var P: TestPage "POM InsOffDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_InsOffDlg(var P: TestPage "POM InsOffDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_InsOffDlg(var P: TestPage "POM InsOffDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_InsOffDlg(var P: TestPage "POM InsOffDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_InsOffDlg(var P: TestPage "POM InsOffDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_InsOffDlg(var P: TestPage "POM InsOffDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_InsOffDlg(var P: TestPage "POM InsOffDlg") begin P.OpenView(); end;
    local procedure R_InsOffDlg(var P: TestPage "POM InsOffDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_InsOffDlg(P) then E('pe'); if not TCap_InsOffDlg(P) then E('cap'); if not TNo_InsOffDlg(P) then E('no'); if not TNote_InsOffDlg(P) then E('note'); if not TNameE_InsOffDlg(P) then E('nameE');
    end;
    local procedure W_InsOffDlg(var P: TestPage "POM InsOffDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_InsOffDlg(P) then E('set') else S('set', 'ok'); if not TClose_InsOffDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_InsOffDlg(var P: TestPage "POM InsOffDlg") begin R_InsOffDlg(P); if not TSet_InsOffDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_InsOffDlg(var Pg: Page "POM InsOffDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_InsOffDlg(var Pg: Page "POM InsOffDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TryAct_InsOffDlg(var L: TestPage "POM Launch") begin L.AInsOffDlg.Invoke(); end;
    [TryFunction] local procedure TPe_ModOffDlg(var P: TestPage "POM ModOffDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ModOffDlg(var P: TestPage "POM ModOffDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ModOffDlg(var P: TestPage "POM ModOffDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ModOffDlg(var P: TestPage "POM ModOffDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ModOffDlg(var P: TestPage "POM ModOffDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ModOffDlg(var P: TestPage "POM ModOffDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ModOffDlg(var P: TestPage "POM ModOffDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_ModOffDlg(var P: TestPage "POM ModOffDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ModOffDlg(var P: TestPage "POM ModOffDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ModOffDlg(var P: TestPage "POM ModOffDlg") begin P.OpenView(); end;
    local procedure R_ModOffDlg(var P: TestPage "POM ModOffDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_ModOffDlg(P) then E('pe'); if not TCap_ModOffDlg(P) then E('cap'); if not TNo_ModOffDlg(P) then E('no'); if not TNote_ModOffDlg(P) then E('note'); if not TNameE_ModOffDlg(P) then E('nameE');
    end;
    local procedure W_ModOffDlg(var P: TestPage "POM ModOffDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_ModOffDlg(P) then E('set') else S('set', 'ok'); if not TClose_ModOffDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_ModOffDlg(var P: TestPage "POM ModOffDlg") begin R_ModOffDlg(P); if not TSet_ModOffDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_ModOffDlg(var Pg: Page "POM ModOffDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_ModOffDlg(var Pg: Page "POM ModOffDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TryAct_ModOffDlg(var L: TestPage "POM Launch") begin L.AModOffDlg.Invoke(); end;
    [TryFunction] local procedure TPe_RoDlg(var P: TestPage "POM RoDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_RoDlg(var P: TestPage "POM RoDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_RoDlg(var P: TestPage "POM RoDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_RoDlg(var P: TestPage "POM RoDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_RoDlg(var P: TestPage "POM RoDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_RoDlg(var P: TestPage "POM RoDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_RoDlg(var P: TestPage "POM RoDlg") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_RoDlg(var P: TestPage "POM RoDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_RoDlg(var P: TestPage "POM RoDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_RoDlg(var P: TestPage "POM RoDlg") begin P.OpenView(); end;
    local procedure R_RoDlg(var P: TestPage "POM RoDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_RoDlg(P) then E('pe'); if not TCap_RoDlg(P) then E('cap'); if not TNo_RoDlg(P) then E('no'); if not TNote_RoDlg(P) then E('note'); if not TNameE_RoDlg(P) then E('nameE');
    end;
    local procedure W_RoDlg(var P: TestPage "POM RoDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_RoDlg(P) then E('set') else S('set', 'ok'); if not TClose_RoDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_RoDlg(var P: TestPage "POM RoDlg") begin R_RoDlg(P); if not TSet_RoDlg(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_RoDlg(var Pg: Page "POM RoDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_RoDlg(var Pg: Page "POM RoDlg") begin Pg.RunModal(); end;
    [TryFunction] local procedure TryAct_RoDlg(var L: TestPage "POM Launch") begin L.ARoDlg.Invoke(); end;
    [TryFunction] local procedure TryAct_XFDlg(var L: TestPage "POM Launch") begin L.AXFDlg.Invoke(); end;
    [TryFunction] local procedure TPe_Nav(var P: TestPage "POM Nav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_Nav(var P: TestPage "POM Nav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_Nav(var P: TestPage "POM Nav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_Nav(var P: TestPage "POM Nav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_Nav(var P: TestPage "POM Nav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_Nav(var P: TestPage "POM Nav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_Nav(var P: TestPage "POM Nav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_Nav(var P: TestPage "POM Nav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_Nav(var P: TestPage "POM Nav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_Nav(var P: TestPage "POM Nav") begin P.OpenView(); end;
    local procedure R_Nav(var P: TestPage "POM Nav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_Nav(P) then E('pe'); if not TCap_Nav(P) then E('cap'); if not TNo_Nav(P) then E('no'); if not TNote_Nav(P) then E('note'); if not TNameE_Nav(P) then E('nameE');
    end;
    local procedure W_Nav(var P: TestPage "POM Nav")
    var Row: Record "POM Row";
    begin
        if not TSet_Nav(P) then E('set') else S('set', 'ok'); if not TClose_Nav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_Nav(var P: TestPage "POM Nav") begin R_Nav(P); if not TSet_Nav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_Nav(var Pg: Page "POM Nav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_Nav(var Pg: Page "POM Nav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TryAct_Nav(var L: TestPage "POM Launch") begin L.ANav.Invoke(); end;
    [TryFunction] local procedure TPe_InsOffNav(var P: TestPage "POM InsOffNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_InsOffNav(var P: TestPage "POM InsOffNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_InsOffNav(var P: TestPage "POM InsOffNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_InsOffNav(var P: TestPage "POM InsOffNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_InsOffNav(var P: TestPage "POM InsOffNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_InsOffNav(var P: TestPage "POM InsOffNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_InsOffNav(var P: TestPage "POM InsOffNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_InsOffNav(var P: TestPage "POM InsOffNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_InsOffNav(var P: TestPage "POM InsOffNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_InsOffNav(var P: TestPage "POM InsOffNav") begin P.OpenView(); end;
    local procedure R_InsOffNav(var P: TestPage "POM InsOffNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_InsOffNav(P) then E('pe'); if not TCap_InsOffNav(P) then E('cap'); if not TNo_InsOffNav(P) then E('no'); if not TNote_InsOffNav(P) then E('note'); if not TNameE_InsOffNav(P) then E('nameE');
    end;
    local procedure W_InsOffNav(var P: TestPage "POM InsOffNav")
    var Row: Record "POM Row";
    begin
        if not TSet_InsOffNav(P) then E('set') else S('set', 'ok'); if not TClose_InsOffNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_InsOffNav(var P: TestPage "POM InsOffNav") begin R_InsOffNav(P); if not TSet_InsOffNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_InsOffNav(var Pg: Page "POM InsOffNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_InsOffNav(var Pg: Page "POM InsOffNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TryAct_InsOffNav(var L: TestPage "POM Launch") begin L.AInsOffNav.Invoke(); end;
    [TryFunction] local procedure TPe_ModOffNav(var P: TestPage "POM ModOffNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_ModOffNav(var P: TestPage "POM ModOffNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_ModOffNav(var P: TestPage "POM ModOffNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_ModOffNav(var P: TestPage "POM ModOffNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_ModOffNav(var P: TestPage "POM ModOffNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_ModOffNav(var P: TestPage "POM ModOffNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_ModOffNav(var P: TestPage "POM ModOffNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_ModOffNav(var P: TestPage "POM ModOffNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_ModOffNav(var P: TestPage "POM ModOffNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_ModOffNav(var P: TestPage "POM ModOffNav") begin P.OpenView(); end;
    local procedure R_ModOffNav(var P: TestPage "POM ModOffNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_ModOffNav(P) then E('pe'); if not TCap_ModOffNav(P) then E('cap'); if not TNo_ModOffNav(P) then E('no'); if not TNote_ModOffNav(P) then E('note'); if not TNameE_ModOffNav(P) then E('nameE');
    end;
    local procedure W_ModOffNav(var P: TestPage "POM ModOffNav")
    var Row: Record "POM Row";
    begin
        if not TSet_ModOffNav(P) then E('set') else S('set', 'ok'); if not TClose_ModOffNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_ModOffNav(var P: TestPage "POM ModOffNav") begin R_ModOffNav(P); if not TSet_ModOffNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_ModOffNav(var Pg: Page "POM ModOffNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_ModOffNav(var Pg: Page "POM ModOffNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TryAct_ModOffNav(var L: TestPage "POM Launch") begin L.AModOffNav.Invoke(); end;
    [TryFunction] local procedure TPe_RoNav(var P: TestPage "POM RoNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure TCap_RoNav(var P: TestPage "POM RoNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure TNo_RoNav(var P: TestPage "POM RoNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure TNote_RoNav(var P: TestPage "POM RoNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TNameE_RoNav(var P: TestPage "POM RoNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_RoNav(var P: TestPage "POM RoNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_RoNav(var P: TestPage "POM RoNav") begin P.Close(); end;
    [TryFunction] local procedure TOpenNew_RoNav(var P: TestPage "POM RoNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_RoNav(var P: TestPage "POM RoNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_RoNav(var P: TestPage "POM RoNav") begin P.OpenView(); end;
    local procedure R_RoNav(var P: TestPage "POM RoNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get());
        if not TPe_RoNav(P) then E('pe'); if not TCap_RoNav(P) then E('cap'); if not TNo_RoNav(P) then E('no'); if not TNote_RoNav(P) then E('note'); if not TNameE_RoNav(P) then E('nameE');
    end;
    local procedure W_RoNav(var P: TestPage "POM RoNav")
    var Row: Record "POM Row";
    begin
        if not TSet_RoNav(P) then E('set') else S('set', 'ok'); if not TClose_RoNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('R3') then S('r3', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [ModalPageHandler] procedure HM_RoNav(var P: TestPage "POM RoNav") begin R_RoNav(P); if not TSet_RoNav(P) then E('set') else S('set', 'ok'); end;
    [TryFunction] local procedure TryRun_RoNav(var Pg: Page "POM RoNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_RoNav(var Pg: Page "POM RoNav") begin Pg.RunModal(); end;
    [TryFunction] local procedure TryAct_RoNav(var L: TestPage "POM Launch") begin L.ARoNav.Invoke(); end;
    [TryFunction] local procedure TryAct_XFNav(var L: TestPage "POM Launch") begin L.AXFNav.Invoke(); end;
}
codeunit 50102 "POM Subs"
{
    [EventSubscriber(ObjectType::Page, Page::"POM SubDlg", 'OnNewRecordEvent', '', false, false)]
    local procedure SubDlg(var Rec: Record "POM Row"; BelowxRec: Boolean; var xRec: Record "POM Row") begin Error('sub boom'); end;
    [EventSubscriber(ObjectType::Page, Page::"POM SubNav", 'OnNewRecordEvent', '', false, false)]
    local procedure SubNav(var Rec: Record "POM Row"; BelowxRec: Boolean; var xRec: Record "POM Row") begin Error('sub boom'); end;
}
