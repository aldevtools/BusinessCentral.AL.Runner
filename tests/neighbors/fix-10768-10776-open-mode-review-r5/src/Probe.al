table 50100 "POM Row"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
codeunit 50101 "POM Count"
{
    SingleInstance = true;
    var N: Integer; F: Integer;
    procedure Add() begin N += 1; end;
    procedure Get(): Integer begin exit(N); end;
    procedure AddFind() begin F += 1; end;
    procedure GetFind(): Integer begin exit(F); end;
    procedure Reset() begin N := 0; F := 0; end;
}
page 50110 "POM DlgNone"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DlgNone';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50111 "POM DlgErrP"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DlgErrP';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Cnt.Add(); Note := 'NEW'; Error('boom'); end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50112 "POM DlgErrE"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DlgErrE';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
pageextension 50703 "POM DlgErrE X" extends "POM DlgErrE" { trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Error('boom'); end; }
page 50113 "POM DlgErrS"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DlgErrS';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50114 "POM DlgTfP"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DlgTfP';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Cnt.Add(); Note := 'NEW'; Rec.TestField(Name); end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50115 "POM DlgTfE"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DlgTfE';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
pageextension 50706 "POM DlgTfE X" extends "POM DlgTfE" { trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Rec.TestField(Name); end; }
page 50116 "POM DlgTfS"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DlgTfS';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50117 "POM DlgGetP"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DlgGetP';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Cnt.Add(); Note := 'NEW'; Other.Get('NOPE'); end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50118 "POM DlgGetE"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DlgGetE';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
pageextension 50709 "POM DlgGetE X" extends "POM DlgGetE" { trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Other.Get('NOPE'); end; }
page 50119 "POM DlgGetS"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DlgGetS';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50120 "POM DlgDivP"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DlgDivP';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Cnt.Add(); Note := 'NEW'; Zero := 0; Zero := 1 div Zero; end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50121 "POM DlgDivE"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DlgDivE';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
pageextension 50712 "POM DlgDivE X" extends "POM DlgDivE" { trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Zero := 0; Zero := 1 div Zero; end; }
page 50122 "POM DlgDivS"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DlgDivS';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50123 "POM NavNone"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap NavNone';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50124 "POM NavErrP"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap NavErrP';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Cnt.Add(); Note := 'NEW'; Error('boom'); end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50125 "POM NavErrE"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap NavErrE';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
pageextension 50716 "POM NavErrE X" extends "POM NavErrE" { trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Error('boom'); end; }
page 50126 "POM NavErrS"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap NavErrS';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50127 "POM NavTfP"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap NavTfP';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Cnt.Add(); Note := 'NEW'; Rec.TestField(Name); end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50128 "POM NavTfE"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap NavTfE';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
pageextension 50719 "POM NavTfE X" extends "POM NavTfE" { trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Rec.TestField(Name); end; }
page 50129 "POM NavTfS"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap NavTfS';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50130 "POM NavGetP"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap NavGetP';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Cnt.Add(); Note := 'NEW'; Other.Get('NOPE'); end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50131 "POM NavGetE"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap NavGetE';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
pageextension 50722 "POM NavGetE X" extends "POM NavGetE" { trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Other.Get('NOPE'); end; }
page 50132 "POM NavGetS"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap NavGetS';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50133 "POM NavDivP"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap NavDivP';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Cnt.Add(); Note := 'NEW'; Zero := 0; Zero := 1 div Zero; end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50134 "POM NavDivE"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap NavDivE';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
pageextension 50725 "POM NavDivE X" extends "POM NavDivE" { trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Zero := 0; Zero := 1 div Zero; end; }
page 50135 "POM NavDivS"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap NavDivS';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50136 "POM NoCapNone"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50137 "POM NoCapTfP"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Cnt.Add(); Note := 'NEW'; Rec.TestField(Name); end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50138 "POM VarDlgNone"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap VarDlgNone';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; trigger OnValidate() begin OtherVar := 'V:' + Note; end; } field(OtherF; OtherVar) { ApplicationArea = All; } } } }
    trigger OnOpenPage() begin Note := 'OPEN'; OtherVar := 'OTH'; end;
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50139 "POM VarDlgErrP"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap VarDlgErrP';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; trigger OnValidate() begin OtherVar := 'V:' + Note; end; } field(OtherF; OtherVar) { ApplicationArea = All; } } } }
    trigger OnOpenPage() begin Note := 'OPEN'; OtherVar := 'OTH'; end;
    
    trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Cnt.Add(); Note := 'NEW'; Error('boom'); end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50140 "POM VarNavNone"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap VarNavNone';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; trigger OnValidate() begin OtherVar := 'V:' + Note; end; } field(OtherF; OtherVar) { ApplicationArea = All; } } } }
    trigger OnOpenPage() begin Note := 'OPEN'; OtherVar := 'OTH'; end;
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50141 "POM VarNavErrP"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap VarNavErrP';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All; trigger OnValidate() begin OtherVar := 'V:' + Note; end; } field(OtherF; OtherVar) { ApplicationArea = All; } } } }
    trigger OnOpenPage() begin Note := 'OPEN'; OtherVar := 'OTH'; end;
    
    trigger OnNewRecord(BelowxRec: Boolean) var Other: Record "POM Row"; Zero: Integer; begin Cnt.Add(); Note := 'NEW'; Error('boom'); end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50142 "POM StvDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap StvDlg';
    SourceTableView = where(Name = const('ZZZ'));
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50143 "POM StvNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap StvNav';
    SourceTableView = where(Name = const('ZZZ'));
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50144 "POM FltDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap FltDlg';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    trigger OnOpenPage() begin Rec.SetRange(Name, 'ZZZ'); end;
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50145 "POM FltNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap FltNav';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    trigger OnOpenPage() begin Rec.SetRange(Name, 'ZZZ'); end;
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50146 "POM PkDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap PkDlg';
    SourceTableView = where("No." = const('ZZZ'));
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50147 "POM PkNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap PkNav';
    SourceTableView = where("No." = const('ZZZ'));
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50148 "POM RngDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap RngDlg';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    trigger OnOpenPage() begin Rec.SetRange(Name, 'A', 'B'); end;
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50149 "POM RngNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap RngNav';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    trigger OnOpenPage() begin Rec.SetRange(Name, 'A', 'B'); end;
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50150 "POM FindDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap FindDlg';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    trigger OnFindRecord(Which: Text): Boolean begin Cnt.AddFind(); exit(Rec.Find(Which)); end;
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50151 "POM FindNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap FindNav';
    
    layout { area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    trigger OnFindRecord(Which: Text): Boolean begin Cnt.AddFind(); exit(Rec.Find(Which)); end;
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50152 "POM DcfDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DcfDlg';
    DataCaptionFields = Name;
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50153 "POM DcfNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DcfNav';
    DataCaptionFields = Name;
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50154 "POM DceDlg"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DceDlg';
    DataCaptionExpression = 'Expr ' + Rec.Name;
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50155 "POM DceNav"
{
    PageType = NavigatePage;
    ApplicationArea = All;
    SourceTable = "POM Row";
    Caption = 'Cap DceNav';
    DataCaptionExpression = 'Expr ' + Rec.Name;
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50156 "POM DcfNoCap"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    DataCaptionFields = Name;
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50157 "POM DceNoCap"
{
    PageType = StandardDialog;
    ApplicationArea = All;
    SourceTable = "POM Row";
    
    DataCaptionExpression = 'Expr ' + Rec.Name;
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } field(NameF; Rec.Name) { ApplicationArea = All; } field(NoteF; Note) { ApplicationArea = All;  }  } } }
    
    
    trigger OnNewRecord(BelowxRec: Boolean)  begin Cnt.Add(); Note := 'NEW';  end;
    var Note: Text[30]; OtherVar: Text[40]; Cnt: Codeunit "POM Count";
}
page 50690 "POM Launch"
{
    PageType = Card; ApplicationArea = All;
    layout { area(Content) { group(G) { field(X; X) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(AN_DlgNone) { ApplicationArea = All; RunObject = page "POM DlgNone";  } action(AL_DlgNone) { ApplicationArea = All; RunObject = page "POM DlgNone"; RunPageLink = "No." = const('ZZZ'); } action(AV_DlgNone) { ApplicationArea = All; RunObject = page "POM DlgNone"; RunPageView = where(Name = const('ZZZ')); } action(AC_DlgNone) { ApplicationArea = All; RunObject = page "POM DlgNone"; RunPageMode = Create; } action(AN_DlgErrP) { ApplicationArea = All; RunObject = page "POM DlgErrP";  } action(AL_DlgErrP) { ApplicationArea = All; RunObject = page "POM DlgErrP"; RunPageLink = "No." = const('ZZZ'); } action(AV_DlgErrP) { ApplicationArea = All; RunObject = page "POM DlgErrP"; RunPageView = where(Name = const('ZZZ')); } action(AC_DlgErrP) { ApplicationArea = All; RunObject = page "POM DlgErrP"; RunPageMode = Create; } action(AN_DlgErrE) { ApplicationArea = All; RunObject = page "POM DlgErrE";  } action(AL_DlgErrE) { ApplicationArea = All; RunObject = page "POM DlgErrE"; RunPageLink = "No." = const('ZZZ'); } action(AV_DlgErrE) { ApplicationArea = All; RunObject = page "POM DlgErrE"; RunPageView = where(Name = const('ZZZ')); } action(AC_DlgErrE) { ApplicationArea = All; RunObject = page "POM DlgErrE"; RunPageMode = Create; } action(AN_DlgErrS) { ApplicationArea = All; RunObject = page "POM DlgErrS";  } action(AL_DlgErrS) { ApplicationArea = All; RunObject = page "POM DlgErrS"; RunPageLink = "No." = const('ZZZ'); } action(AV_DlgErrS) { ApplicationArea = All; RunObject = page "POM DlgErrS"; RunPageView = where(Name = const('ZZZ')); } action(AC_DlgErrS) { ApplicationArea = All; RunObject = page "POM DlgErrS"; RunPageMode = Create; } action(AN_DlgTfP) { ApplicationArea = All; RunObject = page "POM DlgTfP";  } action(AL_DlgTfP) { ApplicationArea = All; RunObject = page "POM DlgTfP"; RunPageLink = "No." = const('ZZZ'); } action(AV_DlgTfP) { ApplicationArea = All; RunObject = page "POM DlgTfP"; RunPageView = where(Name = const('ZZZ')); } action(AC_DlgTfP) { ApplicationArea = All; RunObject = page "POM DlgTfP"; RunPageMode = Create; } action(AN_DlgTfE) { ApplicationArea = All; RunObject = page "POM DlgTfE";  } action(AL_DlgTfE) { ApplicationArea = All; RunObject = page "POM DlgTfE"; RunPageLink = "No." = const('ZZZ'); } action(AV_DlgTfE) { ApplicationArea = All; RunObject = page "POM DlgTfE"; RunPageView = where(Name = const('ZZZ')); } action(AC_DlgTfE) { ApplicationArea = All; RunObject = page "POM DlgTfE"; RunPageMode = Create; } action(AN_DlgTfS) { ApplicationArea = All; RunObject = page "POM DlgTfS";  } action(AL_DlgTfS) { ApplicationArea = All; RunObject = page "POM DlgTfS"; RunPageLink = "No." = const('ZZZ'); } action(AV_DlgTfS) { ApplicationArea = All; RunObject = page "POM DlgTfS"; RunPageView = where(Name = const('ZZZ')); } action(AC_DlgTfS) { ApplicationArea = All; RunObject = page "POM DlgTfS"; RunPageMode = Create; } action(AN_DlgGetP) { ApplicationArea = All; RunObject = page "POM DlgGetP";  } action(AL_DlgGetP) { ApplicationArea = All; RunObject = page "POM DlgGetP"; RunPageLink = "No." = const('ZZZ'); } action(AV_DlgGetP) { ApplicationArea = All; RunObject = page "POM DlgGetP"; RunPageView = where(Name = const('ZZZ')); } action(AC_DlgGetP) { ApplicationArea = All; RunObject = page "POM DlgGetP"; RunPageMode = Create; } action(AN_DlgGetE) { ApplicationArea = All; RunObject = page "POM DlgGetE";  } action(AL_DlgGetE) { ApplicationArea = All; RunObject = page "POM DlgGetE"; RunPageLink = "No." = const('ZZZ'); } action(AV_DlgGetE) { ApplicationArea = All; RunObject = page "POM DlgGetE"; RunPageView = where(Name = const('ZZZ')); } action(AC_DlgGetE) { ApplicationArea = All; RunObject = page "POM DlgGetE"; RunPageMode = Create; } action(AN_DlgGetS) { ApplicationArea = All; RunObject = page "POM DlgGetS";  } action(AL_DlgGetS) { ApplicationArea = All; RunObject = page "POM DlgGetS"; RunPageLink = "No." = const('ZZZ'); } action(AV_DlgGetS) { ApplicationArea = All; RunObject = page "POM DlgGetS"; RunPageView = where(Name = const('ZZZ')); } action(AC_DlgGetS) { ApplicationArea = All; RunObject = page "POM DlgGetS"; RunPageMode = Create; } action(AN_DlgDivP) { ApplicationArea = All; RunObject = page "POM DlgDivP";  } action(AL_DlgDivP) { ApplicationArea = All; RunObject = page "POM DlgDivP"; RunPageLink = "No." = const('ZZZ'); } action(AV_DlgDivP) { ApplicationArea = All; RunObject = page "POM DlgDivP"; RunPageView = where(Name = const('ZZZ')); } action(AC_DlgDivP) { ApplicationArea = All; RunObject = page "POM DlgDivP"; RunPageMode = Create; } action(AN_DlgDivE) { ApplicationArea = All; RunObject = page "POM DlgDivE";  } action(AL_DlgDivE) { ApplicationArea = All; RunObject = page "POM DlgDivE"; RunPageLink = "No." = const('ZZZ'); } action(AV_DlgDivE) { ApplicationArea = All; RunObject = page "POM DlgDivE"; RunPageView = where(Name = const('ZZZ')); } action(AC_DlgDivE) { ApplicationArea = All; RunObject = page "POM DlgDivE"; RunPageMode = Create; } action(AN_DlgDivS) { ApplicationArea = All; RunObject = page "POM DlgDivS";  } action(AL_DlgDivS) { ApplicationArea = All; RunObject = page "POM DlgDivS"; RunPageLink = "No." = const('ZZZ'); } action(AV_DlgDivS) { ApplicationArea = All; RunObject = page "POM DlgDivS"; RunPageView = where(Name = const('ZZZ')); } action(AC_DlgDivS) { ApplicationArea = All; RunObject = page "POM DlgDivS"; RunPageMode = Create; } action(AN_NavNone) { ApplicationArea = All; RunObject = page "POM NavNone";  } action(AL_NavNone) { ApplicationArea = All; RunObject = page "POM NavNone"; RunPageLink = "No." = const('ZZZ'); } action(AV_NavNone) { ApplicationArea = All; RunObject = page "POM NavNone"; RunPageView = where(Name = const('ZZZ')); } action(AC_NavNone) { ApplicationArea = All; RunObject = page "POM NavNone"; RunPageMode = Create; } action(AN_NavErrP) { ApplicationArea = All; RunObject = page "POM NavErrP";  } action(AL_NavErrP) { ApplicationArea = All; RunObject = page "POM NavErrP"; RunPageLink = "No." = const('ZZZ'); } action(AV_NavErrP) { ApplicationArea = All; RunObject = page "POM NavErrP"; RunPageView = where(Name = const('ZZZ')); } action(AC_NavErrP) { ApplicationArea = All; RunObject = page "POM NavErrP"; RunPageMode = Create; } action(AC_NavErrE) { ApplicationArea = All; RunObject = page "POM NavErrE"; RunPageMode = Create; } action(AC_NavErrS) { ApplicationArea = All; RunObject = page "POM NavErrS"; RunPageMode = Create; } action(AN_NavTfP) { ApplicationArea = All; RunObject = page "POM NavTfP";  } action(AL_NavTfP) { ApplicationArea = All; RunObject = page "POM NavTfP"; RunPageLink = "No." = const('ZZZ'); } action(AV_NavTfP) { ApplicationArea = All; RunObject = page "POM NavTfP"; RunPageView = where(Name = const('ZZZ')); } action(AC_NavTfP) { ApplicationArea = All; RunObject = page "POM NavTfP"; RunPageMode = Create; } action(AC_NavTfE) { ApplicationArea = All; RunObject = page "POM NavTfE"; RunPageMode = Create; } action(AC_NavTfS) { ApplicationArea = All; RunObject = page "POM NavTfS"; RunPageMode = Create; } action(AN_NavGetP) { ApplicationArea = All; RunObject = page "POM NavGetP";  } action(AL_NavGetP) { ApplicationArea = All; RunObject = page "POM NavGetP"; RunPageLink = "No." = const('ZZZ'); } action(AV_NavGetP) { ApplicationArea = All; RunObject = page "POM NavGetP"; RunPageView = where(Name = const('ZZZ')); } action(AC_NavGetP) { ApplicationArea = All; RunObject = page "POM NavGetP"; RunPageMode = Create; } action(AC_NavGetE) { ApplicationArea = All; RunObject = page "POM NavGetE"; RunPageMode = Create; } action(AC_NavGetS) { ApplicationArea = All; RunObject = page "POM NavGetS"; RunPageMode = Create; } action(AN_NavDivP) { ApplicationArea = All; RunObject = page "POM NavDivP";  } action(AL_NavDivP) { ApplicationArea = All; RunObject = page "POM NavDivP"; RunPageLink = "No." = const('ZZZ'); } action(AV_NavDivP) { ApplicationArea = All; RunObject = page "POM NavDivP"; RunPageView = where(Name = const('ZZZ')); } action(AC_NavDivP) { ApplicationArea = All; RunObject = page "POM NavDivP"; RunPageMode = Create; } action(AC_NavDivE) { ApplicationArea = All; RunObject = page "POM NavDivE"; RunPageMode = Create; } action(AC_NavDivS) { ApplicationArea = All; RunObject = page "POM NavDivS"; RunPageMode = Create; } action(AN_NoCapNone) { ApplicationArea = All; RunObject = page "POM NoCapNone";  } action(AN_NoCapTfP) { ApplicationArea = All; RunObject = page "POM NoCapTfP";  } action(AN_VarDlgNone) { ApplicationArea = All; RunObject = page "POM VarDlgNone";  } action(AN_VarDlgErrP) { ApplicationArea = All; RunObject = page "POM VarDlgErrP";  } action(AN_FindDlg) { ApplicationArea = All; RunObject = page "POM FindDlg";  } action(AL_FindDlg) { ApplicationArea = All; RunObject = page "POM FindDlg"; RunPageLink = "No." = const('ZZZ'); } action(AV_FindDlg) { ApplicationArea = All; RunObject = page "POM FindDlg"; RunPageView = where(Name = const('ZZZ')); } action(AC_FindDlg) { ApplicationArea = All; RunObject = page "POM FindDlg"; RunPageMode = Create; } action(AN_FindNav) { ApplicationArea = All; RunObject = page "POM FindNav";  } action(AL_FindNav) { ApplicationArea = All; RunObject = page "POM FindNav"; RunPageLink = "No." = const('ZZZ'); } action(AV_FindNav) { ApplicationArea = All; RunObject = page "POM FindNav"; RunPageView = where(Name = const('ZZZ')); } action(AC_FindNav) { ApplicationArea = All; RunObject = page "POM FindNav"; RunPageMode = Create; } } }
    var X: Integer;
}
codeunit 50100 "POM Tests"
{
    Subtype = Test;
    var Saw: Text; Cnt: Codeunit "POM Count";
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
    local procedure Check(Expected: Text) begin if Saw <> Expected then Error('OBS %1', Saw); end;
    local procedure S(What: Text; Value: Variant) begin Saw += What + '=' + Format(Value) + ';'; end;
    local procedure E(What: Text) begin Saw += What + '=ERR[' + GetLastErrorText() + '];'; end;
    // These run first: after a refused test of this codeunit, main flags every later one (ran-after-refused-step),
    // and the two runs would differ in the flag alone.
    [Test]
    [HandlerFunctions('HM_DceDlg')]
    procedure Cap_MH_DceDlg()
    var Row: Record "POM Row"; Pg: Page "POM DceDlg";
    begin
        Init(); if not TryModal_DceDlg(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=0;pe=Yes;cap=Cap DceDlg - Expr First;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_DceNoCap')]
    procedure Cap_MH_DceNoCap()
    var Row: Record "POM Row"; Pg: Page "POM DceNoCap";
    begin
        Init(); if not TryModal_DceNoCap(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=0;pe=Yes;cap=POM DceNoCap - Expr First;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;n=0;');
    end;
    [Test]
    procedure Cap_OE_DceDlg()
    var Row: Record "POM Row"; P: TestPage "POM DceDlg";
    begin
        Init(); if not TOpenEdit_DceDlg(P) then E('open') else begin R_DceDlg(P); Nx_DceDlg(P); W_DceDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DceDlg - Expr First;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=Cap DceDlg - Expr Second;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    procedure Cap_OE_DceNoCap()
    var Row: Record "POM Row"; P: TestPage "POM DceNoCap";
    begin
        Init(); if not TOpenEdit_DceNoCap(P) then E('open') else begin R_DceNoCap(P); Nx_DceNoCap(P); W_DceNoCap(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM DceNoCap - Expr First;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=POM DceNoCap - Expr Second;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    [HandlerFunctions('HP_DceDlg')]
    procedure Cap_PH_DceDlg()
    var Row: Record "POM Row"; Pg: Page "POM DceDlg";
    begin
        Init(); if not TryRun_DceDlg(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=;n0=0;pe=Yes;cap=Cap DceDlg - Expr First;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;n=0;');
    end;
    [Test]
    procedure Cap_TR_DceDlg()
    var Row: Record "POM Row"; Pg: Page "POM DceDlg"; P: TestPage "POM DceDlg";
    begin
        Init(); P.Trap(); if not TryRun_DceDlg(Pg) then E('open') else begin R_DceDlg(P); Nx_DceDlg(P); W_DceDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DceDlg - Expr First;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=Cap DceDlg - Expr Second;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgNone')]
    procedure Rows_AN_DlgNone()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Init(); L.OpenEdit(); if not TryAct_AN_DlgNone(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=0;pe=Yes;cap=Cap DlgNone - R1;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgNone')]
    procedure Rows_MH_DlgNone()
    var Row: Record "POM Row"; Pg: Page "POM DlgNone";
    begin
        Init(); if not TryModal_DlgNone(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=0;pe=Yes;cap=Cap DlgNone - R1;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;n=0;');
    end;
    [Test]
    procedure Rows_OE_DlgNone()
    var Row: Record "POM Row"; P: TestPage "POM DlgNone";
    begin
        Init(); if not TOpenEdit_DlgNone(P) then E('open') else begin R_DlgNone(P); W_DlgNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DlgNone - R1;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    [HandlerFunctions('HP_DlgNone')]
    procedure Rows_PH_DlgNone()
    var Row: Record "POM Row"; Pg: Page "POM DlgNone";
    begin
        Init(); if not TryRun_DlgNone(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=;n0=0;pe=Yes;cap=Cap DlgNone - R1;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;n=0;');
    end;
    [Test]
    procedure Rows_TR_DlgNone()
    var Row: Record "POM Row"; Pg: Page "POM DlgNone"; P: TestPage "POM DlgNone";
    begin
        Init(); P.Trap(); if not TryRun_DlgNone(Pg) then E('open') else begin R_DlgNone(P); W_DlgNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DlgNone - R1;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Try_ON_DlgNone()
    var Row: Record "POM Row"; P: TestPage "POM DlgNone";
    begin
        Clean(); if not TOpenNew_DlgNone(P) then E('open') else begin R_DlgNone(P); W_DlgNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap DlgNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OE_DlgNone()
    var Row: Record "POM Row"; P: TestPage "POM DlgNone";
    begin
        Clean(); if not TOpenEdit_DlgNone(P) then E('open') else begin R_DlgNone(P); W_DlgNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap DlgNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OV_DlgNone()
    var Row: Record "POM Row"; P: TestPage "POM DlgNone";
    begin
        Clean(); if not TOpenView_DlgNone(P) then E('open') else begin R_DlgNone(P); W_DlgNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap DlgNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_TR_DlgNone()
    var Row: Record "POM Row"; Pg: Page "POM DlgNone"; P: TestPage "POM DlgNone";
    begin
        Clean(); P.Trap(); if not TryRun_DlgNone(Pg) then E('open') else begin R_DlgNone(P); W_DlgNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap DlgNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgNone')]
    procedure Try_MH_DlgNone()
    var Row: Record "POM Row"; Pg: Page "POM DlgNone";
    begin
        Clean(); if not TryModal_DlgNone(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap DlgNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_DlgNone')]
    procedure Try_PH_DlgNone()
    var Row: Record "POM Row"; Pg: Page "POM DlgNone";
    begin
        Clean(); if not TryRun_DlgNone(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=;n0=1;pe=Yes;cap=Cap DlgNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgNone')]
    procedure Try_AN_DlgNone()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_DlgNone(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap DlgNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgNone')]
    procedure Try_AL_DlgNone()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_DlgNone(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap DlgNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgNone')]
    procedure Try_AV_DlgNone()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_DlgNone(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap DlgNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgNone')]
    procedure Try_AC_DlgNone()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_DlgNone(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap DlgNone;no=;name=;note=NEW;nameE=Yes;set=ok;rows=1;n=1;');
    end;
    [Test]
    procedure Try_ON_DlgErrP()
    var Row: Record "POM Row"; P: TestPage "POM DlgErrP";
    begin
        Clean(); if not TOpenNew_DlgErrP(P) then E('open') else begin R_DlgErrP(P); W_DlgErrP(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap DlgErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OE_DlgErrP()
    var Row: Record "POM Row"; P: TestPage "POM DlgErrP";
    begin
        Clean(); if not TOpenEdit_DlgErrP(P) then E('open') else begin R_DlgErrP(P); W_DlgErrP(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap DlgErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OV_DlgErrP()
    var Row: Record "POM Row"; P: TestPage "POM DlgErrP";
    begin
        Clean(); if not TOpenView_DlgErrP(P) then E('open') else begin R_DlgErrP(P); W_DlgErrP(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap DlgErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_TR_DlgErrP()
    var Row: Record "POM Row"; Pg: Page "POM DlgErrP"; P: TestPage "POM DlgErrP";
    begin
        Clean(); P.Trap(); if not TryRun_DlgErrP(Pg) then E('open') else begin R_DlgErrP(P); W_DlgErrP(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap DlgErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrP')]
    procedure Try_MH_DlgErrP()
    var Row: Record "POM Row"; Pg: Page "POM DlgErrP";
    begin
        Clean(); if not TryModal_DlgErrP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_DlgErrP')]
    procedure Try_PH_DlgErrP()
    var Row: Record "POM Row"; Pg: Page "POM DlgErrP";
    begin
        Clean(); if not TryRun_DlgErrP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=boom;n0=1;pe=Yes;cap=Cap DlgErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrP')]
    procedure Try_AN_DlgErrP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_DlgErrP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrP')]
    procedure Try_AL_DlgErrP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_DlgErrP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrP')]
    procedure Try_AV_DlgErrP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_DlgErrP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrP')]
    procedure Try_AC_DlgErrP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_DlgErrP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrP;no=;name=;note=;nameE=Yes;set=ok;rows=1;n=1;');
    end;
    [Test]
    procedure Try_ON_DlgErrE()
    var Row: Record "POM Row"; P: TestPage "POM DlgErrE";
    begin
        Clean(); if not TOpenNew_DlgErrE(P) then E('open') else begin R_DlgErrE(P); W_DlgErrE(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap DlgErrE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OE_DlgErrE()
    var Row: Record "POM Row"; P: TestPage "POM DlgErrE";
    begin
        Clean(); if not TOpenEdit_DlgErrE(P) then E('open') else begin R_DlgErrE(P); W_DlgErrE(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap DlgErrE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OV_DlgErrE()
    var Row: Record "POM Row"; P: TestPage "POM DlgErrE";
    begin
        Clean(); if not TOpenView_DlgErrE(P) then E('open') else begin R_DlgErrE(P); W_DlgErrE(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap DlgErrE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_TR_DlgErrE()
    var Row: Record "POM Row"; Pg: Page "POM DlgErrE"; P: TestPage "POM DlgErrE";
    begin
        Clean(); P.Trap(); if not TryRun_DlgErrE(Pg) then E('open') else begin R_DlgErrE(P); W_DlgErrE(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap DlgErrE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrE')]
    procedure Try_MH_DlgErrE()
    var Row: Record "POM Row"; Pg: Page "POM DlgErrE";
    begin
        Clean(); if not TryModal_DlgErrE(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_DlgErrE')]
    procedure Try_PH_DlgErrE()
    var Row: Record "POM Row"; Pg: Page "POM DlgErrE";
    begin
        Clean(); if not TryRun_DlgErrE(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=boom;n0=1;pe=Yes;cap=Cap DlgErrE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrE')]
    procedure Try_AN_DlgErrE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_DlgErrE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrE')]
    procedure Try_AL_DlgErrE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_DlgErrE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrE')]
    procedure Try_AV_DlgErrE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_DlgErrE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrE')]
    procedure Try_AC_DlgErrE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_DlgErrE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrE;no=;name=;note=;nameE=Yes;set=ok;rows=1;n=1;');
    end;
    [Test]
    procedure Try_ON_DlgErrS()
    var Row: Record "POM Row"; P: TestPage "POM DlgErrS";
    begin
        Clean(); if not TOpenNew_DlgErrS(P) then E('open') else begin R_DlgErrS(P); W_DlgErrS(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap DlgErrS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OE_DlgErrS()
    var Row: Record "POM Row"; P: TestPage "POM DlgErrS";
    begin
        Clean(); if not TOpenEdit_DlgErrS(P) then E('open') else begin R_DlgErrS(P); W_DlgErrS(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap DlgErrS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OV_DlgErrS()
    var Row: Record "POM Row"; P: TestPage "POM DlgErrS";
    begin
        Clean(); if not TOpenView_DlgErrS(P) then E('open') else begin R_DlgErrS(P); W_DlgErrS(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap DlgErrS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_TR_DlgErrS()
    var Row: Record "POM Row"; Pg: Page "POM DlgErrS"; P: TestPage "POM DlgErrS";
    begin
        Clean(); P.Trap(); if not TryRun_DlgErrS(Pg) then E('open') else begin R_DlgErrS(P); W_DlgErrS(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap DlgErrS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrS')]
    procedure Try_MH_DlgErrS()
    var Row: Record "POM Row"; Pg: Page "POM DlgErrS";
    begin
        Clean(); if not TryModal_DlgErrS(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_DlgErrS')]
    procedure Try_PH_DlgErrS()
    var Row: Record "POM Row"; Pg: Page "POM DlgErrS";
    begin
        Clean(); if not TryRun_DlgErrS(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=boom;n0=1;pe=Yes;cap=Cap DlgErrS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrS')]
    procedure Try_AN_DlgErrS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_DlgErrS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrS')]
    procedure Try_AL_DlgErrS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_DlgErrS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrS')]
    procedure Try_AV_DlgErrS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_DlgErrS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrS')]
    procedure Try_AC_DlgErrS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_DlgErrS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrS;no=;name=;note=;nameE=Yes;set=ok;rows=1;n=1;');
    end;
    [Test]
    procedure Try_ON_DlgTfP()
    var Row: Record "POM Row"; P: TestPage "POM DlgTfP";
    begin
        Clean(); if not TOpenNew_DlgTfP(P) then E('open') else begin R_DlgTfP(P); W_DlgTfP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OE_DlgTfP()
    var Row: Record "POM Row"; P: TestPage "POM DlgTfP";
    begin
        Clean(); if not TOpenEdit_DlgTfP(P) then E('open') else begin R_DlgTfP(P); W_DlgTfP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OV_DlgTfP()
    var Row: Record "POM Row"; P: TestPage "POM DlgTfP";
    begin
        Clean(); if not TOpenView_DlgTfP(P) then E('open') else begin R_DlgTfP(P); W_DlgTfP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_TR_DlgTfP()
    var Row: Record "POM Row"; Pg: Page "POM DlgTfP"; P: TestPage "POM DlgTfP";
    begin
        Clean(); P.Trap(); if not TryRun_DlgTfP(Pg) then E('open') else begin R_DlgTfP(P); W_DlgTfP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfP')]
    procedure Try_MH_DlgTfP()
    var Row: Record "POM Row"; Pg: Page "POM DlgTfP";
    begin
        Clean(); if not TryModal_DlgTfP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgTfP");
    end;
    [Test]
    [HandlerFunctions('HP_DlgTfP')]
    procedure Try_PH_DlgTfP()
    var Row: Record "POM Row"; Pg: Page "POM DlgTfP";
    begin
        Clean(); if not TryRun_DlgTfP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfP,HP_DlgTfP')]
    procedure Try_AN_DlgTfP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_DlgTfP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfP,HP_DlgTfP')]
    procedure Try_AL_DlgTfP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_DlgTfP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfP,HP_DlgTfP')]
    procedure Try_AV_DlgTfP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_DlgTfP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfP')]
    procedure Try_AC_DlgTfP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_DlgTfP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgTfP");
    end;
    [Test]
    procedure Try_ON_DlgTfE()
    var Row: Record "POM Row"; P: TestPage "POM DlgTfE";
    begin
        Clean(); if not TOpenNew_DlgTfE(P) then E('open') else begin R_DlgTfE(P); W_DlgTfE(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OE_DlgTfE()
    var Row: Record "POM Row"; P: TestPage "POM DlgTfE";
    begin
        Clean(); if not TOpenEdit_DlgTfE(P) then E('open') else begin R_DlgTfE(P); W_DlgTfE(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OV_DlgTfE()
    var Row: Record "POM Row"; P: TestPage "POM DlgTfE";
    begin
        Clean(); if not TOpenView_DlgTfE(P) then E('open') else begin R_DlgTfE(P); W_DlgTfE(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_TR_DlgTfE()
    var Row: Record "POM Row"; Pg: Page "POM DlgTfE"; P: TestPage "POM DlgTfE";
    begin
        Clean(); P.Trap(); if not TryRun_DlgTfE(Pg) then E('open') else begin R_DlgTfE(P); W_DlgTfE(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfE')]
    procedure Try_MH_DlgTfE()
    var Row: Record "POM Row"; Pg: Page "POM DlgTfE";
    begin
        Clean(); if not TryModal_DlgTfE(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgTfE");
    end;
    [Test]
    [HandlerFunctions('HP_DlgTfE')]
    procedure Try_PH_DlgTfE()
    var Row: Record "POM Row"; Pg: Page "POM DlgTfE";
    begin
        Clean(); if not TryRun_DlgTfE(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfE,HP_DlgTfE')]
    procedure Try_AN_DlgTfE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_DlgTfE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfE,HP_DlgTfE')]
    procedure Try_AL_DlgTfE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_DlgTfE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfE,HP_DlgTfE')]
    procedure Try_AV_DlgTfE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_DlgTfE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfE')]
    procedure Try_AC_DlgTfE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_DlgTfE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgTfE");
    end;
    [Test]
    procedure Try_ON_DlgTfS()
    var Row: Record "POM Row"; P: TestPage "POM DlgTfS";
    begin
        Clean(); if not TOpenNew_DlgTfS(P) then E('open') else begin R_DlgTfS(P); W_DlgTfS(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OE_DlgTfS()
    var Row: Record "POM Row"; P: TestPage "POM DlgTfS";
    begin
        Clean(); if not TOpenEdit_DlgTfS(P) then E('open') else begin R_DlgTfS(P); W_DlgTfS(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OV_DlgTfS()
    var Row: Record "POM Row"; P: TestPage "POM DlgTfS";
    begin
        Clean(); if not TOpenView_DlgTfS(P) then E('open') else begin R_DlgTfS(P); W_DlgTfS(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_TR_DlgTfS()
    var Row: Record "POM Row"; Pg: Page "POM DlgTfS"; P: TestPage "POM DlgTfS";
    begin
        Clean(); P.Trap(); if not TryRun_DlgTfS(Pg) then E('open') else begin R_DlgTfS(P); W_DlgTfS(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfS')]
    procedure Try_MH_DlgTfS()
    var Row: Record "POM Row"; Pg: Page "POM DlgTfS";
    begin
        Clean(); if not TryModal_DlgTfS(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgTfS");
    end;
    [Test]
    [HandlerFunctions('HP_DlgTfS')]
    procedure Try_PH_DlgTfS()
    var Row: Record "POM Row"; Pg: Page "POM DlgTfS";
    begin
        Clean(); if not TryRun_DlgTfS(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfS,HP_DlgTfS')]
    procedure Try_AN_DlgTfS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_DlgTfS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfS,HP_DlgTfS')]
    procedure Try_AL_DlgTfS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_DlgTfS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfS,HP_DlgTfS')]
    procedure Try_AV_DlgTfS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_DlgTfS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfS')]
    procedure Try_AC_DlgTfS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_DlgTfS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgTfS");
    end;
    [Test]
    procedure Try_ON_DlgGetP()
    var Row: Record "POM Row"; P: TestPage "POM DlgGetP";
    begin
        Clean(); if not TOpenNew_DlgGetP(P) then E('open') else begin R_DlgGetP(P); W_DlgGetP(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OE_DlgGetP()
    var Row: Record "POM Row"; P: TestPage "POM DlgGetP";
    begin
        Clean(); if not TOpenEdit_DlgGetP(P) then E('open') else begin R_DlgGetP(P); W_DlgGetP(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OV_DlgGetP()
    var Row: Record "POM Row"; P: TestPage "POM DlgGetP";
    begin
        Clean(); if not TOpenView_DlgGetP(P) then E('open') else begin R_DlgGetP(P); W_DlgGetP(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_TR_DlgGetP()
    var Row: Record "POM Row"; Pg: Page "POM DlgGetP"; P: TestPage "POM DlgGetP";
    begin
        Clean(); P.Trap(); if not TryRun_DlgGetP(Pg) then E('open') else begin R_DlgGetP(P); W_DlgGetP(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetP')]
    procedure Try_MH_DlgGetP()
    var Row: Record "POM Row"; Pg: Page "POM DlgGetP";
    begin
        Clean(); if not TryModal_DlgGetP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_DlgGetP')]
    procedure Try_PH_DlgGetP()
    var Row: Record "POM Row"; Pg: Page "POM DlgGetP";
    begin
        Clean(); if not TryRun_DlgGetP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetP')]
    procedure Try_AN_DlgGetP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_DlgGetP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetP')]
    procedure Try_AL_DlgGetP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_DlgGetP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetP')]
    procedure Try_AV_DlgGetP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_DlgGetP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetP')]
    procedure Try_AC_DlgGetP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_DlgGetP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=2;pe=Yes;cap=Cap DlgGetP;no=;name=;note=;nameE=Yes;set=ok;rows=1;n=2;');
    end;
    [Test]
    procedure Try_ON_DlgGetE()
    var Row: Record "POM Row"; P: TestPage "POM DlgGetE";
    begin
        Clean(); if not TOpenNew_DlgGetE(P) then E('open') else begin R_DlgGetE(P); W_DlgGetE(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OE_DlgGetE()
    var Row: Record "POM Row"; P: TestPage "POM DlgGetE";
    begin
        Clean(); if not TOpenEdit_DlgGetE(P) then E('open') else begin R_DlgGetE(P); W_DlgGetE(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OV_DlgGetE()
    var Row: Record "POM Row"; P: TestPage "POM DlgGetE";
    begin
        Clean(); if not TOpenView_DlgGetE(P) then E('open') else begin R_DlgGetE(P); W_DlgGetE(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_TR_DlgGetE()
    var Row: Record "POM Row"; Pg: Page "POM DlgGetE"; P: TestPage "POM DlgGetE";
    begin
        Clean(); P.Trap(); if not TryRun_DlgGetE(Pg) then E('open') else begin R_DlgGetE(P); W_DlgGetE(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetE')]
    procedure Try_MH_DlgGetE()
    var Row: Record "POM Row"; Pg: Page "POM DlgGetE";
    begin
        Clean(); if not TryModal_DlgGetE(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_DlgGetE')]
    procedure Try_PH_DlgGetE()
    var Row: Record "POM Row"; Pg: Page "POM DlgGetE";
    begin
        Clean(); if not TryRun_DlgGetE(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetE')]
    procedure Try_AN_DlgGetE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_DlgGetE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetE')]
    procedure Try_AL_DlgGetE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_DlgGetE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetE')]
    procedure Try_AV_DlgGetE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_DlgGetE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetE')]
    procedure Try_AC_DlgGetE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_DlgGetE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=2;pe=Yes;cap=Cap DlgGetE;no=;name=;note=;nameE=Yes;set=ok;rows=1;n=2;');
    end;
    [Test]
    procedure Try_ON_DlgGetS()
    var Row: Record "POM Row"; P: TestPage "POM DlgGetS";
    begin
        Clean(); if not TOpenNew_DlgGetS(P) then E('open') else begin R_DlgGetS(P); W_DlgGetS(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OE_DlgGetS()
    var Row: Record "POM Row"; P: TestPage "POM DlgGetS";
    begin
        Clean(); if not TOpenEdit_DlgGetS(P) then E('open') else begin R_DlgGetS(P); W_DlgGetS(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OV_DlgGetS()
    var Row: Record "POM Row"; P: TestPage "POM DlgGetS";
    begin
        Clean(); if not TOpenView_DlgGetS(P) then E('open') else begin R_DlgGetS(P); W_DlgGetS(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_TR_DlgGetS()
    var Row: Record "POM Row"; Pg: Page "POM DlgGetS"; P: TestPage "POM DlgGetS";
    begin
        Clean(); P.Trap(); if not TryRun_DlgGetS(Pg) then E('open') else begin R_DlgGetS(P); W_DlgGetS(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetS')]
    procedure Try_MH_DlgGetS()
    var Row: Record "POM Row"; Pg: Page "POM DlgGetS";
    begin
        Clean(); if not TryModal_DlgGetS(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_DlgGetS')]
    procedure Try_PH_DlgGetS()
    var Row: Record "POM Row"; Pg: Page "POM DlgGetS";
    begin
        Clean(); if not TryRun_DlgGetS(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetS')]
    procedure Try_AN_DlgGetS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_DlgGetS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetS')]
    procedure Try_AL_DlgGetS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_DlgGetS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetS')]
    procedure Try_AV_DlgGetS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_DlgGetS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetS')]
    procedure Try_AC_DlgGetS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_DlgGetS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=2;pe=Yes;cap=Cap DlgGetS;no=;name=;note=;nameE=Yes;set=ok;rows=1;n=2;');
    end;
    [Test]
    procedure Try_ON_DlgDivP()
    var Row: Record "POM Row"; P: TestPage "POM DlgDivP";
    begin
        Clean(); if not TOpenNew_DlgDivP(P) then E('open') else begin R_DlgDivP(P); W_DlgDivP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OE_DlgDivP()
    var Row: Record "POM Row"; P: TestPage "POM DlgDivP";
    begin
        Clean(); if not TOpenEdit_DlgDivP(P) then E('open') else begin R_DlgDivP(P); W_DlgDivP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OV_DlgDivP()
    var Row: Record "POM Row"; P: TestPage "POM DlgDivP";
    begin
        Clean(); if not TOpenView_DlgDivP(P) then E('open') else begin R_DlgDivP(P); W_DlgDivP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_TR_DlgDivP()
    var Row: Record "POM Row"; Pg: Page "POM DlgDivP"; P: TestPage "POM DlgDivP";
    begin
        Clean(); P.Trap(); if not TryRun_DlgDivP(Pg) then E('open') else begin R_DlgDivP(P); W_DlgDivP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivP')]
    procedure Try_MH_DlgDivP()
    var Row: Record "POM Row"; Pg: Page "POM DlgDivP";
    begin
        Clean(); if not TryModal_DlgDivP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Attempted to divide by zero.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgDivP");
    end;
    [Test]
    [HandlerFunctions('HP_DlgDivP')]
    procedure Try_PH_DlgDivP()
    var Row: Record "POM Row"; Pg: Page "POM DlgDivP";
    begin
        Clean(); if not TryRun_DlgDivP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivP,HP_DlgDivP')]
    procedure Try_AN_DlgDivP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_DlgDivP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivP,HP_DlgDivP')]
    procedure Try_AL_DlgDivP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_DlgDivP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivP,HP_DlgDivP')]
    procedure Try_AV_DlgDivP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_DlgDivP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivP')]
    procedure Try_AC_DlgDivP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_DlgDivP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Attempted to divide by zero.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgDivP");
    end;
    [Test]
    procedure Try_ON_DlgDivE()
    var Row: Record "POM Row"; P: TestPage "POM DlgDivE";
    begin
        Clean(); if not TOpenNew_DlgDivE(P) then E('open') else begin R_DlgDivE(P); W_DlgDivE(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OE_DlgDivE()
    var Row: Record "POM Row"; P: TestPage "POM DlgDivE";
    begin
        Clean(); if not TOpenEdit_DlgDivE(P) then E('open') else begin R_DlgDivE(P); W_DlgDivE(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OV_DlgDivE()
    var Row: Record "POM Row"; P: TestPage "POM DlgDivE";
    begin
        Clean(); if not TOpenView_DlgDivE(P) then E('open') else begin R_DlgDivE(P); W_DlgDivE(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_TR_DlgDivE()
    var Row: Record "POM Row"; Pg: Page "POM DlgDivE"; P: TestPage "POM DlgDivE";
    begin
        Clean(); P.Trap(); if not TryRun_DlgDivE(Pg) then E('open') else begin R_DlgDivE(P); W_DlgDivE(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivE')]
    procedure Try_MH_DlgDivE()
    var Row: Record "POM Row"; Pg: Page "POM DlgDivE";
    begin
        Clean(); if not TryModal_DlgDivE(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Attempted to divide by zero.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgDivE");
    end;
    [Test]
    [HandlerFunctions('HP_DlgDivE')]
    procedure Try_PH_DlgDivE()
    var Row: Record "POM Row"; Pg: Page "POM DlgDivE";
    begin
        Clean(); if not TryRun_DlgDivE(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivE,HP_DlgDivE')]
    procedure Try_AN_DlgDivE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_DlgDivE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivE,HP_DlgDivE')]
    procedure Try_AL_DlgDivE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_DlgDivE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivE,HP_DlgDivE')]
    procedure Try_AV_DlgDivE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_DlgDivE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivE')]
    procedure Try_AC_DlgDivE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_DlgDivE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Attempted to divide by zero.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgDivE");
    end;
    [Test]
    procedure Try_ON_DlgDivS()
    var Row: Record "POM Row"; P: TestPage "POM DlgDivS";
    begin
        Clean(); if not TOpenNew_DlgDivS(P) then E('open') else begin R_DlgDivS(P); W_DlgDivS(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OE_DlgDivS()
    var Row: Record "POM Row"; P: TestPage "POM DlgDivS";
    begin
        Clean(); if not TOpenEdit_DlgDivS(P) then E('open') else begin R_DlgDivS(P); W_DlgDivS(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OV_DlgDivS()
    var Row: Record "POM Row"; P: TestPage "POM DlgDivS";
    begin
        Clean(); if not TOpenView_DlgDivS(P) then E('open') else begin R_DlgDivS(P); W_DlgDivS(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_TR_DlgDivS()
    var Row: Record "POM Row"; Pg: Page "POM DlgDivS"; P: TestPage "POM DlgDivS";
    begin
        Clean(); P.Trap(); if not TryRun_DlgDivS(Pg) then E('open') else begin R_DlgDivS(P); W_DlgDivS(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivS')]
    procedure Try_MH_DlgDivS()
    var Row: Record "POM Row"; Pg: Page "POM DlgDivS";
    begin
        Clean(); if not TryModal_DlgDivS(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Attempted to divide by zero.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgDivS");
    end;
    [Test]
    [HandlerFunctions('HP_DlgDivS')]
    procedure Try_PH_DlgDivS()
    var Row: Record "POM Row"; Pg: Page "POM DlgDivS";
    begin
        Clean(); if not TryRun_DlgDivS(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivS,HP_DlgDivS')]
    procedure Try_AN_DlgDivS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_DlgDivS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivS,HP_DlgDivS')]
    procedure Try_AL_DlgDivS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_DlgDivS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivS,HP_DlgDivS')]
    procedure Try_AV_DlgDivS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_DlgDivS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivS')]
    procedure Try_AC_DlgDivS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_DlgDivS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Attempted to divide by zero.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgDivS");
    end;
    [Test]
    procedure Try_ON_NavNone()
    var Row: Record "POM Row"; P: TestPage "POM NavNone";
    begin
        Clean(); if not TOpenNew_NavNone(P) then E('open') else begin R_NavNone(P); W_NavNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap NavNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OE_NavNone()
    var Row: Record "POM Row"; P: TestPage "POM NavNone";
    begin
        Clean(); if not TOpenEdit_NavNone(P) then E('open') else begin R_NavNone(P); W_NavNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap NavNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OV_NavNone()
    var Row: Record "POM Row"; P: TestPage "POM NavNone";
    begin
        Clean(); if not TOpenView_NavNone(P) then E('open') else begin R_NavNone(P); W_NavNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap NavNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_TR_NavNone()
    var Row: Record "POM Row"; Pg: Page "POM NavNone"; P: TestPage "POM NavNone";
    begin
        Clean(); P.Trap(); if not TryRun_NavNone(Pg) then E('open') else begin R_NavNone(P); W_NavNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap NavNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavNone')]
    procedure Try_MH_NavNone()
    var Row: Record "POM Row"; Pg: Page "POM NavNone";
    begin
        Clean(); if not TryModal_NavNone(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap NavNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_NavNone')]
    procedure Try_PH_NavNone()
    var Row: Record "POM Row"; Pg: Page "POM NavNone";
    begin
        Clean(); if not TryRun_NavNone(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=;n0=1;pe=Yes;cap=Cap NavNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavNone')]
    procedure Try_AN_NavNone()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_NavNone(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap NavNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavNone')]
    procedure Try_AL_NavNone()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_NavNone(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap NavNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavNone')]
    procedure Try_AV_NavNone()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_NavNone(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap NavNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavNone')]
    procedure Try_AC_NavNone()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_NavNone(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap NavNone;no=;name=;note=NEW;nameE=Yes;set=ok;rows=1;n=1;');
    end;
    [Test]
    procedure Try_ON_NavErrP()
    var Row: Record "POM Row"; P: TestPage "POM NavErrP";
    begin
        Clean(); if not TOpenNew_NavErrP(P) then E('open') else begin R_NavErrP(P); W_NavErrP(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap NavErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OE_NavErrP()
    var Row: Record "POM Row"; P: TestPage "POM NavErrP";
    begin
        Clean(); if not TOpenEdit_NavErrP(P) then E('open') else begin R_NavErrP(P); W_NavErrP(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap NavErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OV_NavErrP()
    var Row: Record "POM Row"; P: TestPage "POM NavErrP";
    begin
        Clean(); if not TOpenView_NavErrP(P) then E('open') else begin R_NavErrP(P); W_NavErrP(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap NavErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_TR_NavErrP()
    var Row: Record "POM Row"; Pg: Page "POM NavErrP"; P: TestPage "POM NavErrP";
    begin
        Clean(); P.Trap(); if not TryRun_NavErrP(Pg) then E('open') else begin R_NavErrP(P); W_NavErrP(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap NavErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavErrP')]
    procedure Try_MH_NavErrP()
    var Row: Record "POM Row"; Pg: Page "POM NavErrP";
    begin
        Clean(); if not TryModal_NavErrP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap NavErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_NavErrP')]
    procedure Try_PH_NavErrP()
    var Row: Record "POM Row"; Pg: Page "POM NavErrP";
    begin
        Clean(); if not TryRun_NavErrP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=boom;n0=1;pe=Yes;cap=Cap NavErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavErrP')]
    procedure Try_AN_NavErrP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_NavErrP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap NavErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavErrP')]
    procedure Try_AL_NavErrP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_NavErrP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap NavErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavErrP')]
    procedure Try_AV_NavErrP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_NavErrP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap NavErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavErrP')]
    procedure Try_AC_NavErrP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_NavErrP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap NavErrP;no=;name=;note=;nameE=Yes;set=ok;rows=1;n=1;');
    end;
    [Test]
    procedure Try_ON_NavErrE()
    var Row: Record "POM Row"; P: TestPage "POM NavErrE";
    begin
        Clean(); if not TOpenNew_NavErrE(P) then E('open') else begin R_NavErrE(P); W_NavErrE(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap NavErrE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavErrE')]
    procedure Try_MH_NavErrE()
    var Row: Record "POM Row"; Pg: Page "POM NavErrE";
    begin
        Clean(); if not TryModal_NavErrE(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap NavErrE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavErrE')]
    procedure Try_AC_NavErrE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_NavErrE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap NavErrE;no=;name=;note=;nameE=Yes;set=ok;rows=1;n=1;');
    end;
    [Test]
    procedure Try_ON_NavErrS()
    var Row: Record "POM Row"; P: TestPage "POM NavErrS";
    begin
        Clean(); if not TOpenNew_NavErrS(P) then E('open') else begin R_NavErrS(P); W_NavErrS(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap NavErrS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavErrS')]
    procedure Try_MH_NavErrS()
    var Row: Record "POM Row"; Pg: Page "POM NavErrS";
    begin
        Clean(); if not TryModal_NavErrS(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap NavErrS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavErrS')]
    procedure Try_AC_NavErrS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_NavErrS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap NavErrS;no=;name=;note=;nameE=Yes;set=ok;rows=1;n=1;');
    end;
    [Test]
    procedure Try_ON_NavTfP()
    var Row: Record "POM Row"; P: TestPage "POM NavTfP";
    begin
        Clean(); if not TOpenNew_NavTfP(P) then E('open') else begin R_NavTfP(P); W_NavTfP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OE_NavTfP()
    var Row: Record "POM Row"; P: TestPage "POM NavTfP";
    begin
        Clean(); if not TOpenEdit_NavTfP(P) then E('open') else begin R_NavTfP(P); W_NavTfP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OV_NavTfP()
    var Row: Record "POM Row"; P: TestPage "POM NavTfP";
    begin
        Clean(); if not TOpenView_NavTfP(P) then E('open') else begin R_NavTfP(P); W_NavTfP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_TR_NavTfP()
    var Row: Record "POM Row"; Pg: Page "POM NavTfP"; P: TestPage "POM NavTfP";
    begin
        Clean(); P.Trap(); if not TryRun_NavTfP(Pg) then E('open') else begin R_NavTfP(P); W_NavTfP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_NavTfP')]
    procedure Try_MH_NavTfP()
    var Row: Record "POM Row"; Pg: Page "POM NavTfP";
    begin
        Clean(); if not TryModal_NavTfP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM NavTfP");
    end;
    [Test]
    [HandlerFunctions('HP_NavTfP')]
    procedure Try_PH_NavTfP()
    var Row: Record "POM Row"; Pg: Page "POM NavTfP";
    begin
        Clean(); if not TryRun_NavTfP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_NavTfP,HP_NavTfP')]
    procedure Try_AN_NavTfP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_NavTfP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_NavTfP,HP_NavTfP')]
    procedure Try_AL_NavTfP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_NavTfP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_NavTfP,HP_NavTfP')]
    procedure Try_AV_NavTfP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_NavTfP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_NavTfP')]
    procedure Try_AC_NavTfP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_NavTfP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM NavTfP");
    end;
    [Test]
    procedure Try_ON_NavTfE()
    var Row: Record "POM Row"; P: TestPage "POM NavTfE";
    begin
        Clean(); if not TOpenNew_NavTfE(P) then E('open') else begin R_NavTfE(P); W_NavTfE(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_NavTfE')]
    procedure Try_MH_NavTfE()
    var Row: Record "POM Row"; Pg: Page "POM NavTfE";
    begin
        Clean(); if not TryModal_NavTfE(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM NavTfE");
    end;
    [Test]
    [HandlerFunctions('HM_NavTfE')]
    procedure Try_AC_NavTfE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_NavTfE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM NavTfE");
    end;
    [Test]
    procedure Try_ON_NavTfS()
    var Row: Record "POM Row"; P: TestPage "POM NavTfS";
    begin
        Clean(); if not TOpenNew_NavTfS(P) then E('open') else begin R_NavTfS(P); W_NavTfS(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_NavTfS')]
    procedure Try_MH_NavTfS()
    var Row: Record "POM Row"; Pg: Page "POM NavTfS";
    begin
        Clean(); if not TryModal_NavTfS(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM NavTfS");
    end;
    [Test]
    [HandlerFunctions('HM_NavTfS')]
    procedure Try_AC_NavTfS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_NavTfS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM NavTfS");
    end;
    [Test]
    procedure Try_ON_NavGetP()
    var Row: Record "POM Row"; P: TestPage "POM NavGetP";
    begin
        Clean(); if not TOpenNew_NavGetP(P) then E('open') else begin R_NavGetP(P); W_NavGetP(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap NavGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OE_NavGetP()
    var Row: Record "POM Row"; P: TestPage "POM NavGetP";
    begin
        Clean(); if not TOpenEdit_NavGetP(P) then E('open') else begin R_NavGetP(P); W_NavGetP(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap NavGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OV_NavGetP()
    var Row: Record "POM Row"; P: TestPage "POM NavGetP";
    begin
        Clean(); if not TOpenView_NavGetP(P) then E('open') else begin R_NavGetP(P); W_NavGetP(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap NavGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_TR_NavGetP()
    var Row: Record "POM Row"; Pg: Page "POM NavGetP"; P: TestPage "POM NavGetP";
    begin
        Clean(); P.Trap(); if not TryRun_NavGetP(Pg) then E('open') else begin R_NavGetP(P); W_NavGetP(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap NavGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavGetP')]
    procedure Try_MH_NavGetP()
    var Row: Record "POM Row"; Pg: Page "POM NavGetP";
    begin
        Clean(); if not TryModal_NavGetP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap NavGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_NavGetP')]
    procedure Try_PH_NavGetP()
    var Row: Record "POM Row"; Pg: Page "POM NavGetP";
    begin
        Clean(); if not TryRun_NavGetP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap NavGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavGetP')]
    procedure Try_AN_NavGetP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_NavGetP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap NavGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavGetP')]
    procedure Try_AL_NavGetP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_NavGetP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap NavGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavGetP')]
    procedure Try_AV_NavGetP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_NavGetP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap NavGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavGetP')]
    procedure Try_AC_NavGetP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_NavGetP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=2;pe=Yes;cap=Cap NavGetP;no=;name=;note=;nameE=Yes;set=ok;rows=1;n=2;');
    end;
    [Test]
    procedure Try_ON_NavGetE()
    var Row: Record "POM Row"; P: TestPage "POM NavGetE";
    begin
        Clean(); if not TOpenNew_NavGetE(P) then E('open') else begin R_NavGetE(P); W_NavGetE(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap NavGetE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavGetE')]
    procedure Try_MH_NavGetE()
    var Row: Record "POM Row"; Pg: Page "POM NavGetE";
    begin
        Clean(); if not TryModal_NavGetE(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap NavGetE;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavGetE')]
    procedure Try_AC_NavGetE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_NavGetE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=2;pe=Yes;cap=Cap NavGetE;no=;name=;note=;nameE=Yes;set=ok;rows=1;n=2;');
    end;
    [Test]
    procedure Try_ON_NavGetS()
    var Row: Record "POM Row"; P: TestPage "POM NavGetS";
    begin
        Clean(); if not TOpenNew_NavGetS(P) then E('open') else begin R_NavGetS(P); W_NavGetS(P); end;
        S('n', Cnt.Get());
        Check('last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap NavGetS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavGetS')]
    procedure Try_MH_NavGetS()
    var Row: Record "POM Row"; Pg: Page "POM NavGetS";
    begin
        Clean(); if not TryModal_NavGetS(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap NavGetS;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NavGetS')]
    procedure Try_AC_NavGetS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_NavGetS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=2;pe=Yes;cap=Cap NavGetS;no=;name=;note=;nameE=Yes;set=ok;rows=1;n=2;');
    end;
    [Test]
    procedure Try_ON_NavDivP()
    var Row: Record "POM Row"; P: TestPage "POM NavDivP";
    begin
        Clean(); if not TOpenNew_NavDivP(P) then E('open') else begin R_NavDivP(P); W_NavDivP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OE_NavDivP()
    var Row: Record "POM Row"; P: TestPage "POM NavDivP";
    begin
        Clean(); if not TOpenEdit_NavDivP(P) then E('open') else begin R_NavDivP(P); W_NavDivP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OV_NavDivP()
    var Row: Record "POM Row"; P: TestPage "POM NavDivP";
    begin
        Clean(); if not TOpenView_NavDivP(P) then E('open') else begin R_NavDivP(P); W_NavDivP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_TR_NavDivP()
    var Row: Record "POM Row"; Pg: Page "POM NavDivP"; P: TestPage "POM NavDivP";
    begin
        Clean(); P.Trap(); if not TryRun_NavDivP(Pg) then E('open') else begin R_NavDivP(P); W_NavDivP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_NavDivP')]
    procedure Try_MH_NavDivP()
    var Row: Record "POM Row"; Pg: Page "POM NavDivP";
    begin
        Clean(); if not TryModal_NavDivP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Attempted to divide by zero.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM NavDivP");
    end;
    [Test]
    [HandlerFunctions('HP_NavDivP')]
    procedure Try_PH_NavDivP()
    var Row: Record "POM Row"; Pg: Page "POM NavDivP";
    begin
        Clean(); if not TryRun_NavDivP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_NavDivP,HP_NavDivP')]
    procedure Try_AN_NavDivP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_NavDivP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_NavDivP,HP_NavDivP')]
    procedure Try_AL_NavDivP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_NavDivP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_NavDivP,HP_NavDivP')]
    procedure Try_AV_NavDivP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_NavDivP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_NavDivP')]
    procedure Try_AC_NavDivP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_NavDivP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Attempted to divide by zero.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM NavDivP");
    end;
    [Test]
    procedure Try_ON_NavDivE()
    var Row: Record "POM Row"; P: TestPage "POM NavDivE";
    begin
        Clean(); if not TOpenNew_NavDivE(P) then E('open') else begin R_NavDivE(P); W_NavDivE(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_NavDivE')]
    procedure Try_MH_NavDivE()
    var Row: Record "POM Row"; Pg: Page "POM NavDivE";
    begin
        Clean(); if not TryModal_NavDivE(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Attempted to divide by zero.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM NavDivE");
    end;
    [Test]
    [HandlerFunctions('HM_NavDivE')]
    procedure Try_AC_NavDivE()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_NavDivE(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Attempted to divide by zero.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM NavDivE");
    end;
    [Test]
    procedure Try_ON_NavDivS()
    var Row: Record "POM Row"; P: TestPage "POM NavDivS";
    begin
        Clean(); if not TOpenNew_NavDivS(P) then E('open') else begin R_NavDivS(P); W_NavDivS(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_NavDivS')]
    procedure Try_MH_NavDivS()
    var Row: Record "POM Row"; Pg: Page "POM NavDivS";
    begin
        Clean(); if not TryModal_NavDivS(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Attempted to divide by zero.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM NavDivS");
    end;
    [Test]
    [HandlerFunctions('HM_NavDivS')]
    procedure Try_AC_NavDivS()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_NavDivS(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Attempted to divide by zero.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM NavDivS");
    end;
    [Test]
    procedure Try_ON_NoCapNone()
    var Row: Record "POM Row"; P: TestPage "POM NoCapNone";
    begin
        Clean(); if not TOpenNew_NoCapNone(P) then E('open') else begin R_NoCapNone(P); W_NoCapNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM NoCapNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_OE_NoCapNone()
    var Row: Record "POM Row"; P: TestPage "POM NoCapNone";
    begin
        Clean(); if not TOpenEdit_NoCapNone(P) then E('open') else begin R_NoCapNone(P); W_NoCapNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=POM NoCapNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NoCapNone')]
    procedure Try_MH_NoCapNone()
    var Row: Record "POM Row"; Pg: Page "POM NoCapNone";
    begin
        Clean(); if not TryModal_NoCapNone(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=POM NoCapNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_NoCapNone')]
    procedure Try_PH_NoCapNone()
    var Row: Record "POM Row"; Pg: Page "POM NoCapNone";
    begin
        Clean(); if not TryRun_NoCapNone(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=;n0=1;pe=Yes;cap=POM NoCapNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_NoCapNone')]
    procedure Try_AN_NoCapNone()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_NoCapNone(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=POM NoCapNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Try_ON_NoCapTfP()
    var Row: Record "POM Row"; P: TestPage "POM NoCapTfP";
    begin
        Clean(); if not TOpenNew_NoCapTfP(P) then E('open') else begin R_NoCapTfP(P); W_NoCapTfP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Try_OE_NoCapTfP()
    var Row: Record "POM Row"; P: TestPage "POM NoCapTfP";
    begin
        Clean(); if not TOpenEdit_NoCapTfP(P) then E('open') else begin R_NoCapTfP(P); W_NoCapTfP(P); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_NoCapTfP')]
    procedure Try_MH_NoCapTfP()
    var Row: Record "POM Row"; Pg: Page "POM NoCapTfP";
    begin
        Clean(); if not TryModal_NoCapTfP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('open=ERR[Name must have a value in POM Row: No.=. It cannot be zero or empty.];n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM NoCapTfP");
    end;
    [Test]
    [HandlerFunctions('HP_NoCapTfP')]
    procedure Try_PH_NoCapTfP()
    var Row: Record "POM Row"; Pg: Page "POM NoCapTfP";
    begin
        Clean(); if not TryRun_NoCapTfP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_NoCapTfP,HP_NoCapTfP')]
    procedure Try_AN_NoCapTfP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_NoCapTfP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Ae_ON_DlgDivP()
    var Row: Record "POM Row"; P: TestPage "POM DlgDivP";
    begin
        Clean(); asserterror P.OpenNew(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Attempted to divide by zero.;n=1;');
    end;
    [Test]
    procedure Ae_OE_DlgDivP()
    var Row: Record "POM Row"; P: TestPage "POM DlgDivP";
    begin
        Clean(); asserterror P.OpenEdit(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Attempted to divide by zero.;n=1;');
    end;
    [Test]
    procedure Ae_OV_DlgDivP()
    var Row: Record "POM Row"; P: TestPage "POM DlgDivP";
    begin
        Clean(); asserterror P.OpenView(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Attempted to divide by zero.;n=1;');
    end;
    [Test]
    procedure Ae_TR_DlgDivP()
    var Row: Record "POM Row"; Pg: Page "POM DlgDivP"; P: TestPage "POM DlgDivP";
    begin
        Clean(); P.Trap(); asserterror Pg.Run(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Attempted to divide by zero.;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivP')]
    procedure Ae_MH_DlgDivP()
    var Row: Record "POM Row"; Pg: Page "POM DlgDivP";
    begin
        Clean(); asserterror Pg.RunModal(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Attempted to divide by zero.;n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgDivP");
    end;
    [Test]
    [HandlerFunctions('HP_DlgDivP')]
    procedure Ae_PH_DlgDivP()
    var Row: Record "POM Row"; Pg: Page "POM DlgDivP";
    begin
        Clean(); asserterror Pg.Run(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Attempted to divide by zero.;n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.Run(Page::"POM DlgDivP");
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivP')]
    procedure Ae_AN_DlgDivP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.AN_DlgDivP.Invoke(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Attempted to divide by zero.;n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgDivP");
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivP')]
    procedure Ae_AL_DlgDivP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.AL_DlgDivP.Invoke(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Attempted to divide by zero.;n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgDivP");
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivP')]
    procedure Ae_AV_DlgDivP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.AV_DlgDivP.Invoke(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Attempted to divide by zero.;n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgDivP");
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivP')]
    procedure Ae_AC_DlgDivP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.AC_DlgDivP.Invoke(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Attempted to divide by zero.;n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgDivP");
    end;
    [Test]
    procedure Ae_ON_DlgTfP()
    var Row: Record "POM Row"; P: TestPage "POM DlgTfP";
    begin
        Clean(); asserterror P.OpenNew(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Name must have a value in POM Row: No.=. It cannot be zero or empty.;n=1;');
    end;
    [Test]
    procedure Ae_OE_DlgTfP()
    var Row: Record "POM Row"; P: TestPage "POM DlgTfP";
    begin
        Clean(); asserterror P.OpenEdit(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Name must have a value in POM Row: No.=. It cannot be zero or empty.;n=1;');
    end;
    [Test]
    procedure Ae_OV_DlgTfP()
    var Row: Record "POM Row"; P: TestPage "POM DlgTfP";
    begin
        Clean(); asserterror P.OpenView(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Name must have a value in POM Row: No.=. It cannot be zero or empty.;n=1;');
    end;
    [Test]
    procedure Ae_TR_DlgTfP()
    var Row: Record "POM Row"; Pg: Page "POM DlgTfP"; P: TestPage "POM DlgTfP";
    begin
        Clean(); P.Trap(); asserterror Pg.Run(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Name must have a value in POM Row: No.=. It cannot be zero or empty.;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfP')]
    procedure Ae_MH_DlgTfP()
    var Row: Record "POM Row"; Pg: Page "POM DlgTfP";
    begin
        Clean(); asserterror Pg.RunModal(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Name must have a value in POM Row: No.=. It cannot be zero or empty.;n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgTfP");
    end;
    [Test]
    [HandlerFunctions('HP_DlgTfP')]
    procedure Ae_PH_DlgTfP()
    var Row: Record "POM Row"; Pg: Page "POM DlgTfP";
    begin
        Clean(); asserterror Pg.Run(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Name must have a value in POM Row: No.=. It cannot be zero or empty.;n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.Run(Page::"POM DlgTfP");
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfP')]
    procedure Ae_AN_DlgTfP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.AN_DlgTfP.Invoke(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Name must have a value in POM Row: No.=. It cannot be zero or empty.;n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgTfP");
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfP')]
    procedure Ae_AL_DlgTfP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.AL_DlgTfP.Invoke(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Name must have a value in POM Row: No.=ZZZ. It cannot be zero or empty.;n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgTfP");
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfP')]
    procedure Ae_AV_DlgTfP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.AV_DlgTfP.Invoke(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Name must have a value in POM Row: No.=. It cannot be zero or empty.;n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgTfP");
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfP')]
    procedure Ae_AC_DlgTfP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.AC_DlgTfP.Invoke(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Check('ae=Name must have a value in POM Row: No.=. It cannot be zero or empty.;n=1;'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgTfP");
    end;
    [Test]
    procedure Ae_ON_DlgGetP()
    var Row: Record "POM Row"; P: TestPage "POM DlgGetP";
    begin
        Clean(); asserterror P.OpenNew(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Ae_OE_DlgGetP()
    var Row: Record "POM Row"; P: TestPage "POM DlgGetP";
    begin
        Clean(); asserterror P.OpenEdit(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Ae_OV_DlgGetP()
    var Row: Record "POM Row"; P: TestPage "POM DlgGetP";
    begin
        Clean(); asserterror P.OpenView(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Ae_TR_DlgGetP()
    var Row: Record "POM Row"; Pg: Page "POM DlgGetP"; P: TestPage "POM DlgGetP";
    begin
        Clean(); P.Trap(); asserterror Pg.Run(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetP')]
    procedure Ae_MH_DlgGetP()
    var Row: Record "POM Row"; Pg: Page "POM DlgGetP";
    begin
        Clean(); asserterror Pg.RunModal(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HP_DlgGetP')]
    procedure Ae_PH_DlgGetP()
    var Row: Record "POM Row"; Pg: Page "POM DlgGetP";
    begin
        Clean(); asserterror Pg.Run(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetP,HP_DlgGetP')]
    procedure Ae_AN_DlgGetP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.AN_DlgGetP.Invoke(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetP,HP_DlgGetP')]
    procedure Ae_AL_DlgGetP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.AL_DlgGetP.Invoke(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetP,HP_DlgGetP')]
    procedure Ae_AV_DlgGetP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.AV_DlgGetP.Invoke(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetP,HP_DlgGetP')]
    procedure Ae_AC_DlgGetP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); asserterror L.AC_DlgGetP.Invoke(); S('ae', GetLastErrorText());
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Bare_ON_DlgErrP()
    var Row: Record "POM Row"; P: TestPage "POM DlgErrP";
    begin
        Clean(); P.OpenNew(); S('ret', 'ok'); R_DlgErrP(P); W_DlgErrP(P);
        S('n', Cnt.Get());
        Check('ret=ok;last=boom;n0=1;pe=Yes;cap=Cap DlgErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrP')]
    procedure Bare_MH_DlgErrP()
    var Row: Record "POM Row"; Pg: Page "POM DlgErrP";
    begin
        Clean(); Pg.RunModal(); S('ret', 'ok'); S('rows', Row.Count());
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];ret=ok;rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_DlgErrP')]
    procedure Bare_PH_DlgErrP()
    var Row: Record "POM Row"; Pg: Page "POM DlgErrP";
    begin
        Clean(); Pg.Run(); S('ret', 'ok'); S('rows', Row.Count());
        S('n', Cnt.Get());
        Check('h=HP;last=boom;n0=1;pe=Yes;cap=Cap DlgErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];ret=ok;rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgErrP')]
    procedure Bare_AN_DlgErrP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); L.AN_DlgErrP.Invoke(); S('ret', 'ok'); S('rows', Row.Count());
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap DlgErrP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];ret=ok;rows=0;n=1;');
    end;
    [Test]
    procedure Bare_ON_DlgTfP()
    var Row: Record "POM Row"; P: TestPage "POM DlgTfP";
    begin
        Clean(); P.OpenNew(); S('ret', 'ok'); R_DlgTfP(P); W_DlgTfP(P);
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfP')]
    procedure Bare_MH_DlgTfP()
    var Row: Record "POM Row"; Pg: Page "POM DlgTfP";
    begin
        Clean(); Pg.RunModal(); S('ret', 'ok'); S('rows', Row.Count());
        S('n', Cnt.Get());
        Check('Name must have a value in POM Row: No.=. It cannot be zero or empty.'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgTfP");
    end;
    [Test]
    [HandlerFunctions('HP_DlgTfP')]
    procedure Bare_PH_DlgTfP()
    var Row: Record "POM Row"; Pg: Page "POM DlgTfP";
    begin
        Clean(); Pg.Run(); S('ret', 'ok'); S('rows', Row.Count());
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgTfP,HP_DlgTfP')]
    procedure Bare_AN_DlgTfP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); L.AN_DlgTfP.Invoke(); S('ret', 'ok'); S('rows', Row.Count());
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Bare_ON_DlgGetP()
    var Row: Record "POM Row"; P: TestPage "POM DlgGetP";
    begin
        Clean(); P.OpenNew(); S('ret', 'ok'); R_DlgGetP(P); W_DlgGetP(P);
        S('n', Cnt.Get());
        Check('ret=ok;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetP')]
    procedure Bare_MH_DlgGetP()
    var Row: Record "POM Row"; Pg: Page "POM DlgGetP";
    begin
        Clean(); Pg.RunModal(); S('ret', 'ok'); S('rows', Row.Count());
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];ret=ok;rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_DlgGetP')]
    procedure Bare_PH_DlgGetP()
    var Row: Record "POM Row"; Pg: Page "POM DlgGetP";
    begin
        Clean(); Pg.Run(); S('ret', 'ok'); S('rows', Row.Count());
        S('n', Cnt.Get());
        Check('h=HP;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];ret=ok;rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgGetP')]
    procedure Bare_AN_DlgGetP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); L.AN_DlgGetP.Invoke(); S('ret', 'ok'); S('rows', Row.Count());
        S('n', Cnt.Get());
        Check('h=HM;last=The POM Row does not exist. Identification fields and values: No.=''NOPE'';n0=1;pe=Yes;cap=Cap DlgGetP;no=;name=;note=;nameE=No;set=ERR[The row does not exist on the TestPage.];ret=ok;rows=0;n=1;');
    end;
    [Test]
    procedure Bare_ON_DlgDivP()
    var Row: Record "POM Row"; P: TestPage "POM DlgDivP";
    begin
        Clean(); P.OpenNew(); S('ret', 'ok'); R_DlgDivP(P); W_DlgDivP(P);
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivP')]
    procedure Bare_MH_DlgDivP()
    var Row: Record "POM Row"; Pg: Page "POM DlgDivP";
    begin
        Clean(); Pg.RunModal(); S('ret', 'ok'); S('rows', Row.Count());
        S('n', Cnt.Get());
        Check('Attempted to divide by zero.'); Row."No." := 'R9'; Row.Insert(); Commit(); Page.RunModal(Page::"POM DlgDivP");
    end;
    [Test]
    [HandlerFunctions('HP_DlgDivP')]
    procedure Bare_PH_DlgDivP()
    var Row: Record "POM Row"; Pg: Page "POM DlgDivP";
    begin
        Clean(); Pg.Run(); S('ret', 'ok'); S('rows', Row.Count());
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    [HandlerFunctions('HM_DlgDivP,HP_DlgDivP')]
    procedure Bare_AN_DlgDivP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); L.AN_DlgDivP.Invoke(); S('ret', 'ok'); S('rows', Row.Count());
        S('n', Cnt.Get());
        Error('OBS %1', Saw);
    end;
    [Test]
    procedure Var_ON_VarDlgNone()
    var Row: Record "POM Row"; P: TestPage "POM VarDlgNone";
    begin
        Clean(); if not TOpenNew_VarDlgNone(P) then E('open') else begin R_VarDlgNone(P); W_VarDlgNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap VarDlgNone;no=;name=;note=NEW;nameE=No;oth=OTH;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Var_OE_VarDlgNone()
    var Row: Record "POM Row"; P: TestPage "POM VarDlgNone";
    begin
        Clean(); if not TOpenEdit_VarDlgNone(P) then E('open') else begin R_VarDlgNone(P); W_VarDlgNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap VarDlgNone;no=;name=;note=NEW;nameE=No;oth=OTH;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Var_OV_VarDlgNone()
    var Row: Record "POM Row"; P: TestPage "POM VarDlgNone";
    begin
        Clean(); if not TOpenView_VarDlgNone(P) then E('open') else begin R_VarDlgNone(P); W_VarDlgNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap VarDlgNone;no=;name=;note=NEW;nameE=No;oth=OTH;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Var_TR_VarDlgNone()
    var Row: Record "POM Row"; Pg: Page "POM VarDlgNone"; P: TestPage "POM VarDlgNone";
    begin
        Clean(); P.Trap(); if not TryRun_VarDlgNone(Pg) then E('open') else begin R_VarDlgNone(P); W_VarDlgNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap VarDlgNone;no=;name=;note=NEW;nameE=No;oth=OTH;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_VarDlgNone')]
    procedure Var_MH_VarDlgNone()
    var Row: Record "POM Row"; Pg: Page "POM VarDlgNone";
    begin
        Clean(); if not TryModal_VarDlgNone(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap VarDlgNone;no=;name=;note=NEW;nameE=No;oth=OTH;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_VarDlgNone')]
    procedure Var_PH_VarDlgNone()
    var Row: Record "POM Row"; Pg: Page "POM VarDlgNone";
    begin
        Clean(); if not TryRun_VarDlgNone(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=;n0=1;pe=Yes;cap=Cap VarDlgNone;no=;name=;note=NEW;nameE=No;oth=OTH;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_VarDlgNone')]
    procedure Var_AN_VarDlgNone()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_VarDlgNone(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap VarDlgNone;no=;name=;note=NEW;nameE=No;oth=OTH;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Var_ON_VarDlgErrP()
    var Row: Record "POM Row"; P: TestPage "POM VarDlgErrP";
    begin
        Clean(); if not TOpenNew_VarDlgErrP(P) then E('open') else begin R_VarDlgErrP(P); W_VarDlgErrP(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap VarDlgErrP;no=;name=;note=;nameE=No;oth=;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Var_OE_VarDlgErrP()
    var Row: Record "POM Row"; P: TestPage "POM VarDlgErrP";
    begin
        Clean(); if not TOpenEdit_VarDlgErrP(P) then E('open') else begin R_VarDlgErrP(P); W_VarDlgErrP(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap VarDlgErrP;no=;name=;note=;nameE=No;oth=;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Var_OV_VarDlgErrP()
    var Row: Record "POM Row"; P: TestPage "POM VarDlgErrP";
    begin
        Clean(); if not TOpenView_VarDlgErrP(P) then E('open') else begin R_VarDlgErrP(P); W_VarDlgErrP(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap VarDlgErrP;no=;name=;note=;nameE=No;oth=;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Var_TR_VarDlgErrP()
    var Row: Record "POM Row"; Pg: Page "POM VarDlgErrP"; P: TestPage "POM VarDlgErrP";
    begin
        Clean(); P.Trap(); if not TryRun_VarDlgErrP(Pg) then E('open') else begin R_VarDlgErrP(P); W_VarDlgErrP(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap VarDlgErrP;no=;name=;note=;nameE=No;oth=;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_VarDlgErrP')]
    procedure Var_MH_VarDlgErrP()
    var Row: Record "POM Row"; Pg: Page "POM VarDlgErrP";
    begin
        Clean(); if not TryModal_VarDlgErrP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap VarDlgErrP;no=;name=;note=;nameE=No;oth=;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_VarDlgErrP')]
    procedure Var_PH_VarDlgErrP()
    var Row: Record "POM Row"; Pg: Page "POM VarDlgErrP";
    begin
        Clean(); if not TryRun_VarDlgErrP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=boom;n0=1;pe=Yes;cap=Cap VarDlgErrP;no=;name=;note=;nameE=No;oth=;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_VarDlgErrP')]
    procedure Var_AN_VarDlgErrP()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_VarDlgErrP(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap VarDlgErrP;no=;name=;note=;nameE=No;oth=;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Var_ON_VarNavNone()
    var Row: Record "POM Row"; P: TestPage "POM VarNavNone";
    begin
        Clean(); if not TOpenNew_VarNavNone(P) then E('open') else begin R_VarNavNone(P); W_VarNavNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap VarNavNone;no=;name=;note=NEW;nameE=No;oth=OTH;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_VarNavNone')]
    procedure Var_MH_VarNavNone()
    var Row: Record "POM Row"; Pg: Page "POM VarNavNone";
    begin
        Clean(); if not TryModal_VarNavNone(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap VarNavNone;no=;name=;note=NEW;nameE=No;oth=OTH;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_VarNavNone')]
    procedure Var_PH_VarNavNone()
    var Row: Record "POM Row"; Pg: Page "POM VarNavNone";
    begin
        Clean(); if not TryRun_VarNavNone(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=;n0=1;pe=Yes;cap=Cap VarNavNone;no=;name=;note=NEW;nameE=No;oth=OTH;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Var_ON_VarNavErrP()
    var Row: Record "POM Row"; P: TestPage "POM VarNavErrP";
    begin
        Clean(); if not TOpenNew_VarNavErrP(P) then E('open') else begin R_VarNavErrP(P); W_VarNavErrP(P); end;
        S('n', Cnt.Get());
        Check('last=boom;n0=1;pe=Yes;cap=Cap VarNavErrP;no=;name=;note=;nameE=No;oth=;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_VarNavErrP')]
    procedure Var_MH_VarNavErrP()
    var Row: Record "POM Row"; Pg: Page "POM VarNavErrP";
    begin
        Clean(); if not TryModal_VarNavErrP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=boom;n0=1;pe=Yes;cap=Cap VarNavErrP;no=;name=;note=;nameE=No;oth=;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_VarNavErrP')]
    procedure Var_PH_VarNavErrP()
    var Row: Record "POM Row"; Pg: Page "POM VarNavErrP";
    begin
        Clean(); if not TryRun_VarNavErrP(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=boom;n0=1;pe=Yes;cap=Cap VarNavErrP;no=;name=;note=;nameE=No;oth=;setnote=ok;note=x;oth=V:x;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_ON_StvDlg()
    var Row: Record "POM Row"; P: TestPage "POM StvDlg";
    begin
        Clean(); if not TOpenNew_StvDlg(P) then E('open') else begin R_StvDlg(P); W_StvDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap StvDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_OE_StvDlg()
    var Row: Record "POM Row"; P: TestPage "POM StvDlg";
    begin
        Clean(); if not TOpenEdit_StvDlg(P) then E('open') else begin R_StvDlg(P); W_StvDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap StvDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_OV_StvDlg()
    var Row: Record "POM Row"; P: TestPage "POM StvDlg";
    begin
        Clean(); if not TOpenView_StvDlg(P) then E('open') else begin R_StvDlg(P); W_StvDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap StvDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_TR_StvDlg()
    var Row: Record "POM Row"; Pg: Page "POM StvDlg"; P: TestPage "POM StvDlg";
    begin
        Clean(); P.Trap(); if not TryRun_StvDlg(Pg) then E('open') else begin R_StvDlg(P); W_StvDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap StvDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_StvDlg')]
    procedure Fil_MH_StvDlg()
    var Row: Record "POM Row"; Pg: Page "POM StvDlg";
    begin
        Clean(); if not TryModal_StvDlg(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap StvDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_StvDlg')]
    procedure Fil_PH_StvDlg()
    var Row: Record "POM Row"; Pg: Page "POM StvDlg";
    begin
        Clean(); if not TryRun_StvDlg(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=;n0=1;pe=Yes;cap=Cap StvDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_ON_StvNav()
    var Row: Record "POM Row"; P: TestPage "POM StvNav";
    begin
        Clean(); if not TOpenNew_StvNav(P) then E('open') else begin R_StvNav(P); W_StvNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap StvNav;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_StvNav')]
    procedure Fil_MH_StvNav()
    var Row: Record "POM Row"; Pg: Page "POM StvNav";
    begin
        Clean(); if not TryModal_StvNav(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap StvNav;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_ON_FltDlg()
    var Row: Record "POM Row"; P: TestPage "POM FltDlg";
    begin
        Clean(); if not TOpenNew_FltDlg(P) then E('open') else begin R_FltDlg(P); W_FltDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap FltDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_OE_FltDlg()
    var Row: Record "POM Row"; P: TestPage "POM FltDlg";
    begin
        Clean(); if not TOpenEdit_FltDlg(P) then E('open') else begin R_FltDlg(P); W_FltDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap FltDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_OV_FltDlg()
    var Row: Record "POM Row"; P: TestPage "POM FltDlg";
    begin
        Clean(); if not TOpenView_FltDlg(P) then E('open') else begin R_FltDlg(P); W_FltDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap FltDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_TR_FltDlg()
    var Row: Record "POM Row"; Pg: Page "POM FltDlg"; P: TestPage "POM FltDlg";
    begin
        Clean(); P.Trap(); if not TryRun_FltDlg(Pg) then E('open') else begin R_FltDlg(P); W_FltDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap FltDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_FltDlg')]
    procedure Fil_MH_FltDlg()
    var Row: Record "POM Row"; Pg: Page "POM FltDlg";
    begin
        Clean(); if not TryModal_FltDlg(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap FltDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_FltDlg')]
    procedure Fil_PH_FltDlg()
    var Row: Record "POM Row"; Pg: Page "POM FltDlg";
    begin
        Clean(); if not TryRun_FltDlg(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=;n0=1;pe=Yes;cap=Cap FltDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_ON_FltNav()
    var Row: Record "POM Row"; P: TestPage "POM FltNav";
    begin
        Clean(); if not TOpenNew_FltNav(P) then E('open') else begin R_FltNav(P); W_FltNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap FltNav;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_FltNav')]
    procedure Fil_MH_FltNav()
    var Row: Record "POM Row"; Pg: Page "POM FltNav";
    begin
        Clean(); if not TryModal_FltNav(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap FltNav;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_ON_PkDlg()
    var Row: Record "POM Row"; P: TestPage "POM PkDlg";
    begin
        Clean(); if not TOpenNew_PkDlg(P) then E('open') else begin R_PkDlg(P); W_PkDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap PkDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_OE_PkDlg()
    var Row: Record "POM Row"; P: TestPage "POM PkDlg";
    begin
        Clean(); if not TOpenEdit_PkDlg(P) then E('open') else begin R_PkDlg(P); W_PkDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap PkDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_OV_PkDlg()
    var Row: Record "POM Row"; P: TestPage "POM PkDlg";
    begin
        Clean(); if not TOpenView_PkDlg(P) then E('open') else begin R_PkDlg(P); W_PkDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap PkDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_TR_PkDlg()
    var Row: Record "POM Row"; Pg: Page "POM PkDlg"; P: TestPage "POM PkDlg";
    begin
        Clean(); P.Trap(); if not TryRun_PkDlg(Pg) then E('open') else begin R_PkDlg(P); W_PkDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap PkDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_PkDlg')]
    procedure Fil_MH_PkDlg()
    var Row: Record "POM Row"; Pg: Page "POM PkDlg";
    begin
        Clean(); if not TryModal_PkDlg(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap PkDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_PkDlg')]
    procedure Fil_PH_PkDlg()
    var Row: Record "POM Row"; Pg: Page "POM PkDlg";
    begin
        Clean(); if not TryRun_PkDlg(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=;n0=1;pe=Yes;cap=Cap PkDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_ON_PkNav()
    var Row: Record "POM Row"; P: TestPage "POM PkNav";
    begin
        Clean(); if not TOpenNew_PkNav(P) then E('open') else begin R_PkNav(P); W_PkNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap PkNav;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_PkNav')]
    procedure Fil_MH_PkNav()
    var Row: Record "POM Row"; Pg: Page "POM PkNav";
    begin
        Clean(); if not TryModal_PkNav(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap PkNav;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_ON_RngDlg()
    var Row: Record "POM Row"; P: TestPage "POM RngDlg";
    begin
        Clean(); if not TOpenNew_RngDlg(P) then E('open') else begin R_RngDlg(P); W_RngDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap RngDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_OE_RngDlg()
    var Row: Record "POM Row"; P: TestPage "POM RngDlg";
    begin
        Clean(); if not TOpenEdit_RngDlg(P) then E('open') else begin R_RngDlg(P); W_RngDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap RngDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_OV_RngDlg()
    var Row: Record "POM Row"; P: TestPage "POM RngDlg";
    begin
        Clean(); if not TOpenView_RngDlg(P) then E('open') else begin R_RngDlg(P); W_RngDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap RngDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_TR_RngDlg()
    var Row: Record "POM Row"; Pg: Page "POM RngDlg"; P: TestPage "POM RngDlg";
    begin
        Clean(); P.Trap(); if not TryRun_RngDlg(Pg) then E('open') else begin R_RngDlg(P); W_RngDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap RngDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_RngDlg')]
    procedure Fil_MH_RngDlg()
    var Row: Record "POM Row"; Pg: Page "POM RngDlg";
    begin
        Clean(); if not TryModal_RngDlg(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap RngDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_RngDlg')]
    procedure Fil_PH_RngDlg()
    var Row: Record "POM Row"; Pg: Page "POM RngDlg";
    begin
        Clean(); if not TryRun_RngDlg(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=;n0=1;pe=Yes;cap=Cap RngDlg;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Fil_ON_RngNav()
    var Row: Record "POM Row"; P: TestPage "POM RngNav";
    begin
        Clean(); if not TOpenNew_RngNav(P) then E('open') else begin R_RngNav(P); W_RngNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap RngNav;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_RngNav')]
    procedure Fil_MH_RngNav()
    var Row: Record "POM Row"; Pg: Page "POM RngNav";
    begin
        Clean(); if not TryModal_RngNav(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap RngNav;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Rows_ON_DlgNone()
    var Row: Record "POM Row"; P: TestPage "POM DlgNone";
    begin
        Init(); if not TOpenNew_DlgNone(P) then E('open') else begin R_DlgNone(P); W_DlgNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DlgNone - R1;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    procedure Rows_OV_DlgNone()
    var Row: Record "POM Row"; P: TestPage "POM DlgNone";
    begin
        Init(); if not TOpenView_DlgNone(P) then E('open') else begin R_DlgNone(P); W_DlgNone(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DlgNone - R1;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;r1=Typed;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgNone')]
    procedure Rows_AL_DlgNone()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Init(); L.OpenEdit(); if not TryAct_AL_DlgNone(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap DlgNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgNone')]
    procedure Rows_AV_DlgNone()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Init(); L.OpenEdit(); if not TryAct_AV_DlgNone(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap DlgNone;no=;name=;note=NEW;nameE=No;set=ERR[The row does not exist on the TestPage.];rows=2;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_DlgNone')]
    procedure Rows_AC_DlgNone()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Init(); L.OpenEdit(); if not TryAct_AC_DlgNone(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap DlgNone;no=;name=;note=NEW;nameE=Yes;set=ok;rows=3;n=1;');
    end;
    [Test]
    procedure Find_ON_FindDlg()
    var Row: Record "POM Row"; P: TestPage "POM FindDlg";
    begin
        Clean(); if not TOpenNew_FindDlg(P) then E('open') else begin R_FindDlg(P); W_FindDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap FindDlg;no=;name=;note=NEW;nameE=No;find=1;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Find_OE_FindDlg()
    var Row: Record "POM Row"; P: TestPage "POM FindDlg";
    begin
        Clean(); if not TOpenEdit_FindDlg(P) then E('open') else begin R_FindDlg(P); W_FindDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap FindDlg;no=;name=;note=NEW;nameE=No;find=1;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Find_OV_FindDlg()
    var Row: Record "POM Row"; P: TestPage "POM FindDlg";
    begin
        Clean(); if not TOpenView_FindDlg(P) then E('open') else begin R_FindDlg(P); W_FindDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap FindDlg;no=;name=;note=NEW;nameE=No;find=1;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Find_TR_FindDlg()
    var Row: Record "POM Row"; Pg: Page "POM FindDlg"; P: TestPage "POM FindDlg";
    begin
        Clean(); P.Trap(); if not TryRun_FindDlg(Pg) then E('open') else begin R_FindDlg(P); W_FindDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap FindDlg;no=;name=;note=NEW;nameE=No;find=1;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_FindDlg')]
    procedure Find_MH_FindDlg()
    var Row: Record "POM Row"; Pg: Page "POM FindDlg";
    begin
        Clean(); if not TryModal_FindDlg(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap FindDlg;no=;name=;note=NEW;nameE=No;find=2;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_FindDlg')]
    procedure Find_PH_FindDlg()
    var Row: Record "POM Row"; Pg: Page "POM FindDlg";
    begin
        Clean(); if not TryRun_FindDlg(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=;n0=1;pe=Yes;cap=Cap FindDlg;no=;name=;note=NEW;nameE=No;find=1;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_FindDlg')]
    procedure Find_AN_FindDlg()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_FindDlg(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap FindDlg;no=;name=;note=NEW;nameE=No;find=1;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_FindDlg')]
    procedure Find_AL_FindDlg()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_FindDlg(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap FindDlg;no=;name=;note=NEW;nameE=No;find=1;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_FindDlg')]
    procedure Find_AV_FindDlg()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_FindDlg(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap FindDlg;no=;name=;note=NEW;nameE=No;find=1;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_FindDlg')]
    procedure Find_AC_FindDlg()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_FindDlg(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap FindDlg;no=;name=;note=NEW;nameE=Yes;find=0;set=ok;rows=1;n=1;');
    end;
    [Test]
    procedure Find_ON_FindNav()
    var Row: Record "POM Row"; P: TestPage "POM FindNav";
    begin
        Clean(); if not TOpenNew_FindNav(P) then E('open') else begin R_FindNav(P); W_FindNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap FindNav;no=;name=;note=NEW;nameE=No;find=1;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Find_OE_FindNav()
    var Row: Record "POM Row"; P: TestPage "POM FindNav";
    begin
        Clean(); if not TOpenEdit_FindNav(P) then E('open') else begin R_FindNav(P); W_FindNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap FindNav;no=;name=;note=NEW;nameE=No;find=1;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Find_OV_FindNav()
    var Row: Record "POM Row"; P: TestPage "POM FindNav";
    begin
        Clean(); if not TOpenView_FindNav(P) then E('open') else begin R_FindNav(P); W_FindNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap FindNav;no=;name=;note=NEW;nameE=No;find=1;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    procedure Find_TR_FindNav()
    var Row: Record "POM Row"; Pg: Page "POM FindNav"; P: TestPage "POM FindNav";
    begin
        Clean(); P.Trap(); if not TryRun_FindNav(Pg) then E('open') else begin R_FindNav(P); W_FindNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=1;pe=Yes;cap=Cap FindNav;no=;name=;note=NEW;nameE=No;find=1;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_FindNav')]
    procedure Find_MH_FindNav()
    var Row: Record "POM Row"; Pg: Page "POM FindNav";
    begin
        Clean(); if not TryModal_FindNav(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap FindNav;no=;name=;note=NEW;nameE=No;find=2;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HP_FindNav')]
    procedure Find_PH_FindNav()
    var Row: Record "POM Row"; Pg: Page "POM FindNav";
    begin
        Clean(); if not TryRun_FindNav(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=;n0=1;pe=Yes;cap=Cap FindNav;no=;name=;note=NEW;nameE=No;find=1;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_FindNav')]
    procedure Find_AN_FindNav()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AN_FindNav(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap FindNav;no=;name=;note=NEW;nameE=No;find=1;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_FindNav')]
    procedure Find_AL_FindNav()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AL_FindNav(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap FindNav;no=;name=;note=NEW;nameE=No;find=1;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_FindNav')]
    procedure Find_AV_FindNav()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AV_FindNav(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap FindNav;no=;name=;note=NEW;nameE=No;find=1;set=ERR[The row does not exist on the TestPage.];rows=0;n=1;');
    end;
    [Test]
    [HandlerFunctions('HM_FindNav')]
    procedure Find_AC_FindNav()
    var Row: Record "POM Row"; L: TestPage "POM Launch";
    begin
        Clean(); L.OpenEdit(); if not TryAct_AC_FindNav(L) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=1;pe=Yes;cap=Cap FindNav;no=;name=;note=NEW;nameE=Yes;find=0;set=ok;rows=1;n=1;');
    end;
    [Test]
    procedure Cap_ON_DcfDlg()
    var Row: Record "POM Row"; P: TestPage "POM DcfDlg";
    begin
        Init(); if not TOpenNew_DcfDlg(P) then E('open') else begin R_DcfDlg(P); Nx_DcfDlg(P); W_DcfDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DcfDlg - R1;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=Cap DcfDlg - R2;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    procedure Cap_OE_DcfDlg()
    var Row: Record "POM Row"; P: TestPage "POM DcfDlg";
    begin
        Init(); if not TOpenEdit_DcfDlg(P) then E('open') else begin R_DcfDlg(P); Nx_DcfDlg(P); W_DcfDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DcfDlg - R1;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=Cap DcfDlg - R2;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    procedure Cap_OV_DcfDlg()
    var Row: Record "POM Row"; P: TestPage "POM DcfDlg";
    begin
        Init(); if not TOpenView_DcfDlg(P) then E('open') else begin R_DcfDlg(P); Nx_DcfDlg(P); W_DcfDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DcfDlg - R1;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=Cap DcfDlg - R2;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    procedure Cap_TR_DcfDlg()
    var Row: Record "POM Row"; Pg: Page "POM DcfDlg"; P: TestPage "POM DcfDlg";
    begin
        Init(); P.Trap(); if not TryRun_DcfDlg(Pg) then E('open') else begin R_DcfDlg(P); Nx_DcfDlg(P); W_DcfDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DcfDlg - R1;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=Cap DcfDlg - R2;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_DcfDlg')]
    procedure Cap_MH_DcfDlg()
    var Row: Record "POM Row"; Pg: Page "POM DcfDlg";
    begin
        Init(); if not TryModal_DcfDlg(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=0;pe=Yes;cap=Cap DcfDlg - R1;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;n=0;');
    end;
    [Test]
    [HandlerFunctions('HP_DcfDlg')]
    procedure Cap_PH_DcfDlg()
    var Row: Record "POM Row"; Pg: Page "POM DcfDlg";
    begin
        Init(); if not TryRun_DcfDlg(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=;n0=0;pe=Yes;cap=Cap DcfDlg - R1;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;n=0;');
    end;
    [Test]
    procedure Cap_ON_DcfNav()
    var Row: Record "POM Row"; P: TestPage "POM DcfNav";
    begin
        Init(); if not TOpenNew_DcfNav(P) then E('open') else begin R_DcfNav(P); Nx_DcfNav(P); W_DcfNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DcfNav;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=Cap DcfNav;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    procedure Cap_OE_DcfNav()
    var Row: Record "POM Row"; P: TestPage "POM DcfNav";
    begin
        Init(); if not TOpenEdit_DcfNav(P) then E('open') else begin R_DcfNav(P); Nx_DcfNav(P); W_DcfNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DcfNav;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=Cap DcfNav;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    procedure Cap_OV_DcfNav()
    var Row: Record "POM Row"; P: TestPage "POM DcfNav";
    begin
        Init(); if not TOpenView_DcfNav(P) then E('open') else begin R_DcfNav(P); Nx_DcfNav(P); W_DcfNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DcfNav;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=Cap DcfNav;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    procedure Cap_TR_DcfNav()
    var Row: Record "POM Row"; Pg: Page "POM DcfNav"; P: TestPage "POM DcfNav";
    begin
        Init(); P.Trap(); if not TryRun_DcfNav(Pg) then E('open') else begin R_DcfNav(P); Nx_DcfNav(P); W_DcfNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DcfNav;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=Cap DcfNav;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_DcfNav')]
    procedure Cap_MH_DcfNav()
    var Row: Record "POM Row"; Pg: Page "POM DcfNav";
    begin
        Init(); if not TryModal_DcfNav(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=0;pe=Yes;cap=Cap DcfNav;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;n=0;');
    end;
    [Test]
    [HandlerFunctions('HP_DcfNav')]
    procedure Cap_PH_DcfNav()
    var Row: Record "POM Row"; Pg: Page "POM DcfNav";
    begin
        Init(); if not TryRun_DcfNav(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=;n0=0;pe=Yes;cap=Cap DcfNav;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;n=0;');
    end;
    [Test]
    procedure Cap_ON_DceDlg()
    var Row: Record "POM Row"; P: TestPage "POM DceDlg";
    begin
        Init(); if not TOpenNew_DceDlg(P) then E('open') else begin R_DceDlg(P); Nx_DceDlg(P); W_DceDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DceDlg - Expr First;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=Cap DceDlg - Expr Second;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    procedure Cap_OV_DceDlg()
    var Row: Record "POM Row"; P: TestPage "POM DceDlg";
    begin
        Init(); if not TOpenView_DceDlg(P) then E('open') else begin R_DceDlg(P); Nx_DceDlg(P); W_DceDlg(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DceDlg - Expr First;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=Cap DceDlg - Expr Second;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    procedure Cap_ON_DceNav()
    var Row: Record "POM Row"; P: TestPage "POM DceNav";
    begin
        Init(); if not TOpenNew_DceNav(P) then E('open') else begin R_DceNav(P); Nx_DceNav(P); W_DceNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DceNav;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=Cap DceNav;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    procedure Cap_OE_DceNav()
    var Row: Record "POM Row"; P: TestPage "POM DceNav";
    begin
        Init(); if not TOpenEdit_DceNav(P) then E('open') else begin R_DceNav(P); Nx_DceNav(P); W_DceNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DceNav;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=Cap DceNav;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    procedure Cap_OV_DceNav()
    var Row: Record "POM Row"; P: TestPage "POM DceNav";
    begin
        Init(); if not TOpenView_DceNav(P) then E('open') else begin R_DceNav(P); Nx_DceNav(P); W_DceNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DceNav;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=Cap DceNav;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    procedure Cap_TR_DceNav()
    var Row: Record "POM Row"; Pg: Page "POM DceNav"; P: TestPage "POM DceNav";
    begin
        Init(); P.Trap(); if not TryRun_DceNav(Pg) then E('open') else begin R_DceNav(P); Nx_DceNav(P); W_DceNav(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=Cap DceNav;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=Cap DceNav;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_DceNav')]
    procedure Cap_MH_DceNav()
    var Row: Record "POM Row"; Pg: Page "POM DceNav";
    begin
        Init(); if not TryModal_DceNav(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=0;pe=Yes;cap=Cap DceNav;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;n=0;');
    end;
    [Test]
    [HandlerFunctions('HP_DceNav')]
    procedure Cap_PH_DceNav()
    var Row: Record "POM Row"; Pg: Page "POM DceNav";
    begin
        Init(); if not TryRun_DceNav(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HP;last=;n0=0;pe=Yes;cap=Cap DceNav;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;n=0;');
    end;
    [Test]
    procedure Cap_OE_DcfNoCap()
    var Row: Record "POM Row"; P: TestPage "POM DcfNoCap";
    begin
        Init(); if not TOpenEdit_DcfNoCap(P) then E('open') else begin R_DcfNoCap(P); Nx_DcfNoCap(P); W_DcfNoCap(P); end;
        S('n', Cnt.Get());
        Check('last=;n0=0;pe=Yes;cap=POM DcfNoCap - R1;no=R1;name=First;note=;nameE=Yes;next=Yes;cap=POM DcfNoCap - R2;no=R2;set=ok;rows=2;r1=First;n=0;');
    end;
    [Test]
    [HandlerFunctions('HM_DcfNoCap')]
    procedure Cap_MH_DcfNoCap()
    var Row: Record "POM Row"; Pg: Page "POM DcfNoCap";
    begin
        Init(); if not TryModal_DcfNoCap(Pg) then E('open') else begin S('rows', Row.Count()); end;
        S('n', Cnt.Get());
        Check('h=HM;last=;n0=0;pe=Yes;cap=POM DcfNoCap - R1;no=R1;name=First;note=;nameE=Yes;set=ok;rows=2;n=0;');
    end;
    [TryFunction] local procedure Tpe_DlgNone(var P: TestPage "POM DlgNone") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DlgNone(var P: TestPage "POM DlgNone") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DlgNone(var P: TestPage "POM DlgNone") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DlgNone(var P: TestPage "POM DlgNone") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DlgNone(var P: TestPage "POM DlgNone") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DlgNone(var P: TestPage "POM DlgNone") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DlgNone(var P: TestPage "POM DlgNone") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DlgNone(var P: TestPage "POM DlgNone") begin P.Close(); end;
    [TryFunction] local procedure TNext_DlgNone(var P: TestPage "POM DlgNone") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DlgNone(var P: TestPage "POM DlgNone") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DlgNone(var P: TestPage "POM DlgNone") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DlgNone(var P: TestPage "POM DlgNone") begin P.OpenView(); end;
    local procedure R_DlgNone(var P: TestPage "POM DlgNone")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DlgNone(P) then E('pe'); if not Tcap_DlgNone(P) then E('cap'); if not Tno_DlgNone(P) then E('no'); if not Tname_DlgNone(P) then E('name'); if not TnoteV_DlgNone(P) then E('noteV'); if not TnameE_DlgNone(P) then E('nameE'); 
    end;
    local procedure W_DlgNone(var P: TestPage "POM DlgNone")
    var Row: Record "POM Row";
    begin
        if not TSet_DlgNone(P) then E('set') else S('set', 'ok'); if not TClose_DlgNone(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DlgNone(var Pg: Page "POM DlgNone") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DlgNone(var Pg: Page "POM DlgNone") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DlgNone(var P: TestPage "POM DlgNone")
    begin
        S('h', 'HM'); R_DlgNone(P); if not TSet_DlgNone(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DlgNone(var P: TestPage "POM DlgNone")
    begin
        S('h', 'HP'); R_DlgNone(P); if not TSet_DlgNone(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_DlgNone(var L: TestPage "POM Launch") begin L.AN_DlgNone.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_DlgNone(var L: TestPage "POM Launch") begin L.AL_DlgNone.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_DlgNone(var L: TestPage "POM Launch") begin L.AV_DlgNone.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_DlgNone(var L: TestPage "POM Launch") begin L.AC_DlgNone.Invoke(); end;
    [TryFunction] local procedure Tpe_DlgErrP(var P: TestPage "POM DlgErrP") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DlgErrP(var P: TestPage "POM DlgErrP") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DlgErrP(var P: TestPage "POM DlgErrP") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DlgErrP(var P: TestPage "POM DlgErrP") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DlgErrP(var P: TestPage "POM DlgErrP") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DlgErrP(var P: TestPage "POM DlgErrP") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DlgErrP(var P: TestPage "POM DlgErrP") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DlgErrP(var P: TestPage "POM DlgErrP") begin P.Close(); end;
    [TryFunction] local procedure TNext_DlgErrP(var P: TestPage "POM DlgErrP") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DlgErrP(var P: TestPage "POM DlgErrP") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DlgErrP(var P: TestPage "POM DlgErrP") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DlgErrP(var P: TestPage "POM DlgErrP") begin P.OpenView(); end;
    local procedure R_DlgErrP(var P: TestPage "POM DlgErrP")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DlgErrP(P) then E('pe'); if not Tcap_DlgErrP(P) then E('cap'); if not Tno_DlgErrP(P) then E('no'); if not Tname_DlgErrP(P) then E('name'); if not TnoteV_DlgErrP(P) then E('noteV'); if not TnameE_DlgErrP(P) then E('nameE'); 
    end;
    local procedure W_DlgErrP(var P: TestPage "POM DlgErrP")
    var Row: Record "POM Row";
    begin
        if not TSet_DlgErrP(P) then E('set') else S('set', 'ok'); if not TClose_DlgErrP(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DlgErrP(var Pg: Page "POM DlgErrP") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DlgErrP(var Pg: Page "POM DlgErrP") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DlgErrP(var P: TestPage "POM DlgErrP")
    begin
        S('h', 'HM'); R_DlgErrP(P); if not TSet_DlgErrP(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DlgErrP(var P: TestPage "POM DlgErrP")
    begin
        S('h', 'HP'); R_DlgErrP(P); if not TSet_DlgErrP(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_DlgErrP(var L: TestPage "POM Launch") begin L.AN_DlgErrP.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_DlgErrP(var L: TestPage "POM Launch") begin L.AL_DlgErrP.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_DlgErrP(var L: TestPage "POM Launch") begin L.AV_DlgErrP.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_DlgErrP(var L: TestPage "POM Launch") begin L.AC_DlgErrP.Invoke(); end;
    [TryFunction] local procedure Tpe_DlgErrE(var P: TestPage "POM DlgErrE") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DlgErrE(var P: TestPage "POM DlgErrE") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DlgErrE(var P: TestPage "POM DlgErrE") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DlgErrE(var P: TestPage "POM DlgErrE") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DlgErrE(var P: TestPage "POM DlgErrE") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DlgErrE(var P: TestPage "POM DlgErrE") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DlgErrE(var P: TestPage "POM DlgErrE") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DlgErrE(var P: TestPage "POM DlgErrE") begin P.Close(); end;
    [TryFunction] local procedure TNext_DlgErrE(var P: TestPage "POM DlgErrE") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DlgErrE(var P: TestPage "POM DlgErrE") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DlgErrE(var P: TestPage "POM DlgErrE") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DlgErrE(var P: TestPage "POM DlgErrE") begin P.OpenView(); end;
    local procedure R_DlgErrE(var P: TestPage "POM DlgErrE")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DlgErrE(P) then E('pe'); if not Tcap_DlgErrE(P) then E('cap'); if not Tno_DlgErrE(P) then E('no'); if not Tname_DlgErrE(P) then E('name'); if not TnoteV_DlgErrE(P) then E('noteV'); if not TnameE_DlgErrE(P) then E('nameE'); 
    end;
    local procedure W_DlgErrE(var P: TestPage "POM DlgErrE")
    var Row: Record "POM Row";
    begin
        if not TSet_DlgErrE(P) then E('set') else S('set', 'ok'); if not TClose_DlgErrE(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DlgErrE(var Pg: Page "POM DlgErrE") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DlgErrE(var Pg: Page "POM DlgErrE") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DlgErrE(var P: TestPage "POM DlgErrE")
    begin
        S('h', 'HM'); R_DlgErrE(P); if not TSet_DlgErrE(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DlgErrE(var P: TestPage "POM DlgErrE")
    begin
        S('h', 'HP'); R_DlgErrE(P); if not TSet_DlgErrE(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_DlgErrE(var L: TestPage "POM Launch") begin L.AN_DlgErrE.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_DlgErrE(var L: TestPage "POM Launch") begin L.AL_DlgErrE.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_DlgErrE(var L: TestPage "POM Launch") begin L.AV_DlgErrE.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_DlgErrE(var L: TestPage "POM Launch") begin L.AC_DlgErrE.Invoke(); end;
    [TryFunction] local procedure Tpe_DlgErrS(var P: TestPage "POM DlgErrS") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DlgErrS(var P: TestPage "POM DlgErrS") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DlgErrS(var P: TestPage "POM DlgErrS") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DlgErrS(var P: TestPage "POM DlgErrS") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DlgErrS(var P: TestPage "POM DlgErrS") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DlgErrS(var P: TestPage "POM DlgErrS") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DlgErrS(var P: TestPage "POM DlgErrS") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DlgErrS(var P: TestPage "POM DlgErrS") begin P.Close(); end;
    [TryFunction] local procedure TNext_DlgErrS(var P: TestPage "POM DlgErrS") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DlgErrS(var P: TestPage "POM DlgErrS") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DlgErrS(var P: TestPage "POM DlgErrS") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DlgErrS(var P: TestPage "POM DlgErrS") begin P.OpenView(); end;
    local procedure R_DlgErrS(var P: TestPage "POM DlgErrS")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DlgErrS(P) then E('pe'); if not Tcap_DlgErrS(P) then E('cap'); if not Tno_DlgErrS(P) then E('no'); if not Tname_DlgErrS(P) then E('name'); if not TnoteV_DlgErrS(P) then E('noteV'); if not TnameE_DlgErrS(P) then E('nameE'); 
    end;
    local procedure W_DlgErrS(var P: TestPage "POM DlgErrS")
    var Row: Record "POM Row";
    begin
        if not TSet_DlgErrS(P) then E('set') else S('set', 'ok'); if not TClose_DlgErrS(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DlgErrS(var Pg: Page "POM DlgErrS") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DlgErrS(var Pg: Page "POM DlgErrS") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DlgErrS(var P: TestPage "POM DlgErrS")
    begin
        S('h', 'HM'); R_DlgErrS(P); if not TSet_DlgErrS(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DlgErrS(var P: TestPage "POM DlgErrS")
    begin
        S('h', 'HP'); R_DlgErrS(P); if not TSet_DlgErrS(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_DlgErrS(var L: TestPage "POM Launch") begin L.AN_DlgErrS.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_DlgErrS(var L: TestPage "POM Launch") begin L.AL_DlgErrS.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_DlgErrS(var L: TestPage "POM Launch") begin L.AV_DlgErrS.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_DlgErrS(var L: TestPage "POM Launch") begin L.AC_DlgErrS.Invoke(); end;
    [TryFunction] local procedure Tpe_DlgTfP(var P: TestPage "POM DlgTfP") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DlgTfP(var P: TestPage "POM DlgTfP") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DlgTfP(var P: TestPage "POM DlgTfP") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DlgTfP(var P: TestPage "POM DlgTfP") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DlgTfP(var P: TestPage "POM DlgTfP") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DlgTfP(var P: TestPage "POM DlgTfP") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DlgTfP(var P: TestPage "POM DlgTfP") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DlgTfP(var P: TestPage "POM DlgTfP") begin P.Close(); end;
    [TryFunction] local procedure TNext_DlgTfP(var P: TestPage "POM DlgTfP") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DlgTfP(var P: TestPage "POM DlgTfP") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DlgTfP(var P: TestPage "POM DlgTfP") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DlgTfP(var P: TestPage "POM DlgTfP") begin P.OpenView(); end;
    local procedure R_DlgTfP(var P: TestPage "POM DlgTfP")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DlgTfP(P) then E('pe'); if not Tcap_DlgTfP(P) then E('cap'); if not Tno_DlgTfP(P) then E('no'); if not Tname_DlgTfP(P) then E('name'); if not TnoteV_DlgTfP(P) then E('noteV'); if not TnameE_DlgTfP(P) then E('nameE'); 
    end;
    local procedure W_DlgTfP(var P: TestPage "POM DlgTfP")
    var Row: Record "POM Row";
    begin
        if not TSet_DlgTfP(P) then E('set') else S('set', 'ok'); if not TClose_DlgTfP(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DlgTfP(var Pg: Page "POM DlgTfP") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DlgTfP(var Pg: Page "POM DlgTfP") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DlgTfP(var P: TestPage "POM DlgTfP")
    begin
        S('h', 'HM'); R_DlgTfP(P); if not TSet_DlgTfP(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DlgTfP(var P: TestPage "POM DlgTfP")
    begin
        S('h', 'HP'); R_DlgTfP(P); if not TSet_DlgTfP(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_DlgTfP(var L: TestPage "POM Launch") begin L.AN_DlgTfP.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_DlgTfP(var L: TestPage "POM Launch") begin L.AL_DlgTfP.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_DlgTfP(var L: TestPage "POM Launch") begin L.AV_DlgTfP.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_DlgTfP(var L: TestPage "POM Launch") begin L.AC_DlgTfP.Invoke(); end;
    [TryFunction] local procedure Tpe_DlgTfE(var P: TestPage "POM DlgTfE") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DlgTfE(var P: TestPage "POM DlgTfE") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DlgTfE(var P: TestPage "POM DlgTfE") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DlgTfE(var P: TestPage "POM DlgTfE") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DlgTfE(var P: TestPage "POM DlgTfE") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DlgTfE(var P: TestPage "POM DlgTfE") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DlgTfE(var P: TestPage "POM DlgTfE") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DlgTfE(var P: TestPage "POM DlgTfE") begin P.Close(); end;
    [TryFunction] local procedure TNext_DlgTfE(var P: TestPage "POM DlgTfE") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DlgTfE(var P: TestPage "POM DlgTfE") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DlgTfE(var P: TestPage "POM DlgTfE") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DlgTfE(var P: TestPage "POM DlgTfE") begin P.OpenView(); end;
    local procedure R_DlgTfE(var P: TestPage "POM DlgTfE")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DlgTfE(P) then E('pe'); if not Tcap_DlgTfE(P) then E('cap'); if not Tno_DlgTfE(P) then E('no'); if not Tname_DlgTfE(P) then E('name'); if not TnoteV_DlgTfE(P) then E('noteV'); if not TnameE_DlgTfE(P) then E('nameE'); 
    end;
    local procedure W_DlgTfE(var P: TestPage "POM DlgTfE")
    var Row: Record "POM Row";
    begin
        if not TSet_DlgTfE(P) then E('set') else S('set', 'ok'); if not TClose_DlgTfE(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DlgTfE(var Pg: Page "POM DlgTfE") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DlgTfE(var Pg: Page "POM DlgTfE") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DlgTfE(var P: TestPage "POM DlgTfE")
    begin
        S('h', 'HM'); R_DlgTfE(P); if not TSet_DlgTfE(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DlgTfE(var P: TestPage "POM DlgTfE")
    begin
        S('h', 'HP'); R_DlgTfE(P); if not TSet_DlgTfE(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_DlgTfE(var L: TestPage "POM Launch") begin L.AN_DlgTfE.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_DlgTfE(var L: TestPage "POM Launch") begin L.AL_DlgTfE.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_DlgTfE(var L: TestPage "POM Launch") begin L.AV_DlgTfE.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_DlgTfE(var L: TestPage "POM Launch") begin L.AC_DlgTfE.Invoke(); end;
    [TryFunction] local procedure Tpe_DlgTfS(var P: TestPage "POM DlgTfS") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DlgTfS(var P: TestPage "POM DlgTfS") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DlgTfS(var P: TestPage "POM DlgTfS") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DlgTfS(var P: TestPage "POM DlgTfS") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DlgTfS(var P: TestPage "POM DlgTfS") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DlgTfS(var P: TestPage "POM DlgTfS") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DlgTfS(var P: TestPage "POM DlgTfS") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DlgTfS(var P: TestPage "POM DlgTfS") begin P.Close(); end;
    [TryFunction] local procedure TNext_DlgTfS(var P: TestPage "POM DlgTfS") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DlgTfS(var P: TestPage "POM DlgTfS") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DlgTfS(var P: TestPage "POM DlgTfS") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DlgTfS(var P: TestPage "POM DlgTfS") begin P.OpenView(); end;
    local procedure R_DlgTfS(var P: TestPage "POM DlgTfS")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DlgTfS(P) then E('pe'); if not Tcap_DlgTfS(P) then E('cap'); if not Tno_DlgTfS(P) then E('no'); if not Tname_DlgTfS(P) then E('name'); if not TnoteV_DlgTfS(P) then E('noteV'); if not TnameE_DlgTfS(P) then E('nameE'); 
    end;
    local procedure W_DlgTfS(var P: TestPage "POM DlgTfS")
    var Row: Record "POM Row";
    begin
        if not TSet_DlgTfS(P) then E('set') else S('set', 'ok'); if not TClose_DlgTfS(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DlgTfS(var Pg: Page "POM DlgTfS") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DlgTfS(var Pg: Page "POM DlgTfS") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DlgTfS(var P: TestPage "POM DlgTfS")
    begin
        S('h', 'HM'); R_DlgTfS(P); if not TSet_DlgTfS(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DlgTfS(var P: TestPage "POM DlgTfS")
    begin
        S('h', 'HP'); R_DlgTfS(P); if not TSet_DlgTfS(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_DlgTfS(var L: TestPage "POM Launch") begin L.AN_DlgTfS.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_DlgTfS(var L: TestPage "POM Launch") begin L.AL_DlgTfS.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_DlgTfS(var L: TestPage "POM Launch") begin L.AV_DlgTfS.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_DlgTfS(var L: TestPage "POM Launch") begin L.AC_DlgTfS.Invoke(); end;
    [TryFunction] local procedure Tpe_DlgGetP(var P: TestPage "POM DlgGetP") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DlgGetP(var P: TestPage "POM DlgGetP") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DlgGetP(var P: TestPage "POM DlgGetP") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DlgGetP(var P: TestPage "POM DlgGetP") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DlgGetP(var P: TestPage "POM DlgGetP") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DlgGetP(var P: TestPage "POM DlgGetP") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DlgGetP(var P: TestPage "POM DlgGetP") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DlgGetP(var P: TestPage "POM DlgGetP") begin P.Close(); end;
    [TryFunction] local procedure TNext_DlgGetP(var P: TestPage "POM DlgGetP") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DlgGetP(var P: TestPage "POM DlgGetP") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DlgGetP(var P: TestPage "POM DlgGetP") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DlgGetP(var P: TestPage "POM DlgGetP") begin P.OpenView(); end;
    local procedure R_DlgGetP(var P: TestPage "POM DlgGetP")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DlgGetP(P) then E('pe'); if not Tcap_DlgGetP(P) then E('cap'); if not Tno_DlgGetP(P) then E('no'); if not Tname_DlgGetP(P) then E('name'); if not TnoteV_DlgGetP(P) then E('noteV'); if not TnameE_DlgGetP(P) then E('nameE'); 
    end;
    local procedure W_DlgGetP(var P: TestPage "POM DlgGetP")
    var Row: Record "POM Row";
    begin
        if not TSet_DlgGetP(P) then E('set') else S('set', 'ok'); if not TClose_DlgGetP(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DlgGetP(var Pg: Page "POM DlgGetP") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DlgGetP(var Pg: Page "POM DlgGetP") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DlgGetP(var P: TestPage "POM DlgGetP")
    begin
        S('h', 'HM'); R_DlgGetP(P); if not TSet_DlgGetP(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DlgGetP(var P: TestPage "POM DlgGetP")
    begin
        S('h', 'HP'); R_DlgGetP(P); if not TSet_DlgGetP(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_DlgGetP(var L: TestPage "POM Launch") begin L.AN_DlgGetP.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_DlgGetP(var L: TestPage "POM Launch") begin L.AL_DlgGetP.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_DlgGetP(var L: TestPage "POM Launch") begin L.AV_DlgGetP.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_DlgGetP(var L: TestPage "POM Launch") begin L.AC_DlgGetP.Invoke(); end;
    [TryFunction] local procedure Tpe_DlgGetE(var P: TestPage "POM DlgGetE") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DlgGetE(var P: TestPage "POM DlgGetE") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DlgGetE(var P: TestPage "POM DlgGetE") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DlgGetE(var P: TestPage "POM DlgGetE") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DlgGetE(var P: TestPage "POM DlgGetE") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DlgGetE(var P: TestPage "POM DlgGetE") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DlgGetE(var P: TestPage "POM DlgGetE") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DlgGetE(var P: TestPage "POM DlgGetE") begin P.Close(); end;
    [TryFunction] local procedure TNext_DlgGetE(var P: TestPage "POM DlgGetE") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DlgGetE(var P: TestPage "POM DlgGetE") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DlgGetE(var P: TestPage "POM DlgGetE") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DlgGetE(var P: TestPage "POM DlgGetE") begin P.OpenView(); end;
    local procedure R_DlgGetE(var P: TestPage "POM DlgGetE")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DlgGetE(P) then E('pe'); if not Tcap_DlgGetE(P) then E('cap'); if not Tno_DlgGetE(P) then E('no'); if not Tname_DlgGetE(P) then E('name'); if not TnoteV_DlgGetE(P) then E('noteV'); if not TnameE_DlgGetE(P) then E('nameE'); 
    end;
    local procedure W_DlgGetE(var P: TestPage "POM DlgGetE")
    var Row: Record "POM Row";
    begin
        if not TSet_DlgGetE(P) then E('set') else S('set', 'ok'); if not TClose_DlgGetE(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DlgGetE(var Pg: Page "POM DlgGetE") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DlgGetE(var Pg: Page "POM DlgGetE") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DlgGetE(var P: TestPage "POM DlgGetE")
    begin
        S('h', 'HM'); R_DlgGetE(P); if not TSet_DlgGetE(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DlgGetE(var P: TestPage "POM DlgGetE")
    begin
        S('h', 'HP'); R_DlgGetE(P); if not TSet_DlgGetE(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_DlgGetE(var L: TestPage "POM Launch") begin L.AN_DlgGetE.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_DlgGetE(var L: TestPage "POM Launch") begin L.AL_DlgGetE.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_DlgGetE(var L: TestPage "POM Launch") begin L.AV_DlgGetE.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_DlgGetE(var L: TestPage "POM Launch") begin L.AC_DlgGetE.Invoke(); end;
    [TryFunction] local procedure Tpe_DlgGetS(var P: TestPage "POM DlgGetS") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DlgGetS(var P: TestPage "POM DlgGetS") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DlgGetS(var P: TestPage "POM DlgGetS") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DlgGetS(var P: TestPage "POM DlgGetS") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DlgGetS(var P: TestPage "POM DlgGetS") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DlgGetS(var P: TestPage "POM DlgGetS") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DlgGetS(var P: TestPage "POM DlgGetS") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DlgGetS(var P: TestPage "POM DlgGetS") begin P.Close(); end;
    [TryFunction] local procedure TNext_DlgGetS(var P: TestPage "POM DlgGetS") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DlgGetS(var P: TestPage "POM DlgGetS") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DlgGetS(var P: TestPage "POM DlgGetS") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DlgGetS(var P: TestPage "POM DlgGetS") begin P.OpenView(); end;
    local procedure R_DlgGetS(var P: TestPage "POM DlgGetS")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DlgGetS(P) then E('pe'); if not Tcap_DlgGetS(P) then E('cap'); if not Tno_DlgGetS(P) then E('no'); if not Tname_DlgGetS(P) then E('name'); if not TnoteV_DlgGetS(P) then E('noteV'); if not TnameE_DlgGetS(P) then E('nameE'); 
    end;
    local procedure W_DlgGetS(var P: TestPage "POM DlgGetS")
    var Row: Record "POM Row";
    begin
        if not TSet_DlgGetS(P) then E('set') else S('set', 'ok'); if not TClose_DlgGetS(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DlgGetS(var Pg: Page "POM DlgGetS") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DlgGetS(var Pg: Page "POM DlgGetS") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DlgGetS(var P: TestPage "POM DlgGetS")
    begin
        S('h', 'HM'); R_DlgGetS(P); if not TSet_DlgGetS(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DlgGetS(var P: TestPage "POM DlgGetS")
    begin
        S('h', 'HP'); R_DlgGetS(P); if not TSet_DlgGetS(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_DlgGetS(var L: TestPage "POM Launch") begin L.AN_DlgGetS.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_DlgGetS(var L: TestPage "POM Launch") begin L.AL_DlgGetS.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_DlgGetS(var L: TestPage "POM Launch") begin L.AV_DlgGetS.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_DlgGetS(var L: TestPage "POM Launch") begin L.AC_DlgGetS.Invoke(); end;
    [TryFunction] local procedure Tpe_DlgDivP(var P: TestPage "POM DlgDivP") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DlgDivP(var P: TestPage "POM DlgDivP") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DlgDivP(var P: TestPage "POM DlgDivP") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DlgDivP(var P: TestPage "POM DlgDivP") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DlgDivP(var P: TestPage "POM DlgDivP") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DlgDivP(var P: TestPage "POM DlgDivP") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DlgDivP(var P: TestPage "POM DlgDivP") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DlgDivP(var P: TestPage "POM DlgDivP") begin P.Close(); end;
    [TryFunction] local procedure TNext_DlgDivP(var P: TestPage "POM DlgDivP") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DlgDivP(var P: TestPage "POM DlgDivP") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DlgDivP(var P: TestPage "POM DlgDivP") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DlgDivP(var P: TestPage "POM DlgDivP") begin P.OpenView(); end;
    local procedure R_DlgDivP(var P: TestPage "POM DlgDivP")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DlgDivP(P) then E('pe'); if not Tcap_DlgDivP(P) then E('cap'); if not Tno_DlgDivP(P) then E('no'); if not Tname_DlgDivP(P) then E('name'); if not TnoteV_DlgDivP(P) then E('noteV'); if not TnameE_DlgDivP(P) then E('nameE'); 
    end;
    local procedure W_DlgDivP(var P: TestPage "POM DlgDivP")
    var Row: Record "POM Row";
    begin
        if not TSet_DlgDivP(P) then E('set') else S('set', 'ok'); if not TClose_DlgDivP(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DlgDivP(var Pg: Page "POM DlgDivP") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DlgDivP(var Pg: Page "POM DlgDivP") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DlgDivP(var P: TestPage "POM DlgDivP")
    begin
        S('h', 'HM'); R_DlgDivP(P); if not TSet_DlgDivP(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DlgDivP(var P: TestPage "POM DlgDivP")
    begin
        S('h', 'HP'); R_DlgDivP(P); if not TSet_DlgDivP(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_DlgDivP(var L: TestPage "POM Launch") begin L.AN_DlgDivP.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_DlgDivP(var L: TestPage "POM Launch") begin L.AL_DlgDivP.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_DlgDivP(var L: TestPage "POM Launch") begin L.AV_DlgDivP.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_DlgDivP(var L: TestPage "POM Launch") begin L.AC_DlgDivP.Invoke(); end;
    [TryFunction] local procedure Tpe_DlgDivE(var P: TestPage "POM DlgDivE") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DlgDivE(var P: TestPage "POM DlgDivE") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DlgDivE(var P: TestPage "POM DlgDivE") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DlgDivE(var P: TestPage "POM DlgDivE") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DlgDivE(var P: TestPage "POM DlgDivE") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DlgDivE(var P: TestPage "POM DlgDivE") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DlgDivE(var P: TestPage "POM DlgDivE") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DlgDivE(var P: TestPage "POM DlgDivE") begin P.Close(); end;
    [TryFunction] local procedure TNext_DlgDivE(var P: TestPage "POM DlgDivE") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DlgDivE(var P: TestPage "POM DlgDivE") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DlgDivE(var P: TestPage "POM DlgDivE") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DlgDivE(var P: TestPage "POM DlgDivE") begin P.OpenView(); end;
    local procedure R_DlgDivE(var P: TestPage "POM DlgDivE")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DlgDivE(P) then E('pe'); if not Tcap_DlgDivE(P) then E('cap'); if not Tno_DlgDivE(P) then E('no'); if not Tname_DlgDivE(P) then E('name'); if not TnoteV_DlgDivE(P) then E('noteV'); if not TnameE_DlgDivE(P) then E('nameE'); 
    end;
    local procedure W_DlgDivE(var P: TestPage "POM DlgDivE")
    var Row: Record "POM Row";
    begin
        if not TSet_DlgDivE(P) then E('set') else S('set', 'ok'); if not TClose_DlgDivE(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DlgDivE(var Pg: Page "POM DlgDivE") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DlgDivE(var Pg: Page "POM DlgDivE") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DlgDivE(var P: TestPage "POM DlgDivE")
    begin
        S('h', 'HM'); R_DlgDivE(P); if not TSet_DlgDivE(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DlgDivE(var P: TestPage "POM DlgDivE")
    begin
        S('h', 'HP'); R_DlgDivE(P); if not TSet_DlgDivE(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_DlgDivE(var L: TestPage "POM Launch") begin L.AN_DlgDivE.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_DlgDivE(var L: TestPage "POM Launch") begin L.AL_DlgDivE.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_DlgDivE(var L: TestPage "POM Launch") begin L.AV_DlgDivE.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_DlgDivE(var L: TestPage "POM Launch") begin L.AC_DlgDivE.Invoke(); end;
    [TryFunction] local procedure Tpe_DlgDivS(var P: TestPage "POM DlgDivS") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DlgDivS(var P: TestPage "POM DlgDivS") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DlgDivS(var P: TestPage "POM DlgDivS") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DlgDivS(var P: TestPage "POM DlgDivS") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DlgDivS(var P: TestPage "POM DlgDivS") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DlgDivS(var P: TestPage "POM DlgDivS") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DlgDivS(var P: TestPage "POM DlgDivS") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DlgDivS(var P: TestPage "POM DlgDivS") begin P.Close(); end;
    [TryFunction] local procedure TNext_DlgDivS(var P: TestPage "POM DlgDivS") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DlgDivS(var P: TestPage "POM DlgDivS") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DlgDivS(var P: TestPage "POM DlgDivS") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DlgDivS(var P: TestPage "POM DlgDivS") begin P.OpenView(); end;
    local procedure R_DlgDivS(var P: TestPage "POM DlgDivS")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DlgDivS(P) then E('pe'); if not Tcap_DlgDivS(P) then E('cap'); if not Tno_DlgDivS(P) then E('no'); if not Tname_DlgDivS(P) then E('name'); if not TnoteV_DlgDivS(P) then E('noteV'); if not TnameE_DlgDivS(P) then E('nameE'); 
    end;
    local procedure W_DlgDivS(var P: TestPage "POM DlgDivS")
    var Row: Record "POM Row";
    begin
        if not TSet_DlgDivS(P) then E('set') else S('set', 'ok'); if not TClose_DlgDivS(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DlgDivS(var Pg: Page "POM DlgDivS") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DlgDivS(var Pg: Page "POM DlgDivS") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DlgDivS(var P: TestPage "POM DlgDivS")
    begin
        S('h', 'HM'); R_DlgDivS(P); if not TSet_DlgDivS(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DlgDivS(var P: TestPage "POM DlgDivS")
    begin
        S('h', 'HP'); R_DlgDivS(P); if not TSet_DlgDivS(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_DlgDivS(var L: TestPage "POM Launch") begin L.AN_DlgDivS.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_DlgDivS(var L: TestPage "POM Launch") begin L.AL_DlgDivS.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_DlgDivS(var L: TestPage "POM Launch") begin L.AV_DlgDivS.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_DlgDivS(var L: TestPage "POM Launch") begin L.AC_DlgDivS.Invoke(); end;
    [TryFunction] local procedure Tpe_NavNone(var P: TestPage "POM NavNone") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_NavNone(var P: TestPage "POM NavNone") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_NavNone(var P: TestPage "POM NavNone") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_NavNone(var P: TestPage "POM NavNone") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_NavNone(var P: TestPage "POM NavNone") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_NavNone(var P: TestPage "POM NavNone") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NavNone(var P: TestPage "POM NavNone") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NavNone(var P: TestPage "POM NavNone") begin P.Close(); end;
    [TryFunction] local procedure TNext_NavNone(var P: TestPage "POM NavNone") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_NavNone(var P: TestPage "POM NavNone") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NavNone(var P: TestPage "POM NavNone") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NavNone(var P: TestPage "POM NavNone") begin P.OpenView(); end;
    local procedure R_NavNone(var P: TestPage "POM NavNone")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_NavNone(P) then E('pe'); if not Tcap_NavNone(P) then E('cap'); if not Tno_NavNone(P) then E('no'); if not Tname_NavNone(P) then E('name'); if not TnoteV_NavNone(P) then E('noteV'); if not TnameE_NavNone(P) then E('nameE'); 
    end;
    local procedure W_NavNone(var P: TestPage "POM NavNone")
    var Row: Record "POM Row";
    begin
        if not TSet_NavNone(P) then E('set') else S('set', 'ok'); if not TClose_NavNone(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_NavNone(var Pg: Page "POM NavNone") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_NavNone(var Pg: Page "POM NavNone") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_NavNone(var P: TestPage "POM NavNone")
    begin
        S('h', 'HM'); R_NavNone(P); if not TSet_NavNone(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_NavNone(var P: TestPage "POM NavNone")
    begin
        S('h', 'HP'); R_NavNone(P); if not TSet_NavNone(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_NavNone(var L: TestPage "POM Launch") begin L.AN_NavNone.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_NavNone(var L: TestPage "POM Launch") begin L.AL_NavNone.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_NavNone(var L: TestPage "POM Launch") begin L.AV_NavNone.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_NavNone(var L: TestPage "POM Launch") begin L.AC_NavNone.Invoke(); end;
    [TryFunction] local procedure Tpe_NavErrP(var P: TestPage "POM NavErrP") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_NavErrP(var P: TestPage "POM NavErrP") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_NavErrP(var P: TestPage "POM NavErrP") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_NavErrP(var P: TestPage "POM NavErrP") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_NavErrP(var P: TestPage "POM NavErrP") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_NavErrP(var P: TestPage "POM NavErrP") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NavErrP(var P: TestPage "POM NavErrP") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NavErrP(var P: TestPage "POM NavErrP") begin P.Close(); end;
    [TryFunction] local procedure TNext_NavErrP(var P: TestPage "POM NavErrP") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_NavErrP(var P: TestPage "POM NavErrP") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NavErrP(var P: TestPage "POM NavErrP") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NavErrP(var P: TestPage "POM NavErrP") begin P.OpenView(); end;
    local procedure R_NavErrP(var P: TestPage "POM NavErrP")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_NavErrP(P) then E('pe'); if not Tcap_NavErrP(P) then E('cap'); if not Tno_NavErrP(P) then E('no'); if not Tname_NavErrP(P) then E('name'); if not TnoteV_NavErrP(P) then E('noteV'); if not TnameE_NavErrP(P) then E('nameE'); 
    end;
    local procedure W_NavErrP(var P: TestPage "POM NavErrP")
    var Row: Record "POM Row";
    begin
        if not TSet_NavErrP(P) then E('set') else S('set', 'ok'); if not TClose_NavErrP(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_NavErrP(var Pg: Page "POM NavErrP") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_NavErrP(var Pg: Page "POM NavErrP") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_NavErrP(var P: TestPage "POM NavErrP")
    begin
        S('h', 'HM'); R_NavErrP(P); if not TSet_NavErrP(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_NavErrP(var P: TestPage "POM NavErrP")
    begin
        S('h', 'HP'); R_NavErrP(P); if not TSet_NavErrP(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_NavErrP(var L: TestPage "POM Launch") begin L.AN_NavErrP.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_NavErrP(var L: TestPage "POM Launch") begin L.AL_NavErrP.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_NavErrP(var L: TestPage "POM Launch") begin L.AV_NavErrP.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_NavErrP(var L: TestPage "POM Launch") begin L.AC_NavErrP.Invoke(); end;
    [TryFunction] local procedure Tpe_NavErrE(var P: TestPage "POM NavErrE") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_NavErrE(var P: TestPage "POM NavErrE") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_NavErrE(var P: TestPage "POM NavErrE") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_NavErrE(var P: TestPage "POM NavErrE") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_NavErrE(var P: TestPage "POM NavErrE") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_NavErrE(var P: TestPage "POM NavErrE") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NavErrE(var P: TestPage "POM NavErrE") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NavErrE(var P: TestPage "POM NavErrE") begin P.Close(); end;
    [TryFunction] local procedure TNext_NavErrE(var P: TestPage "POM NavErrE") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_NavErrE(var P: TestPage "POM NavErrE") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NavErrE(var P: TestPage "POM NavErrE") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NavErrE(var P: TestPage "POM NavErrE") begin P.OpenView(); end;
    local procedure R_NavErrE(var P: TestPage "POM NavErrE")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_NavErrE(P) then E('pe'); if not Tcap_NavErrE(P) then E('cap'); if not Tno_NavErrE(P) then E('no'); if not Tname_NavErrE(P) then E('name'); if not TnoteV_NavErrE(P) then E('noteV'); if not TnameE_NavErrE(P) then E('nameE'); 
    end;
    local procedure W_NavErrE(var P: TestPage "POM NavErrE")
    var Row: Record "POM Row";
    begin
        if not TSet_NavErrE(P) then E('set') else S('set', 'ok'); if not TClose_NavErrE(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_NavErrE(var Pg: Page "POM NavErrE") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_NavErrE(var Pg: Page "POM NavErrE") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_NavErrE(var P: TestPage "POM NavErrE")
    begin
        S('h', 'HM'); R_NavErrE(P); if not TSet_NavErrE(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_NavErrE(var P: TestPage "POM NavErrE")
    begin
        S('h', 'HP'); R_NavErrE(P); if not TSet_NavErrE(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AC_NavErrE(var L: TestPage "POM Launch") begin L.AC_NavErrE.Invoke(); end;
    [TryFunction] local procedure Tpe_NavErrS(var P: TestPage "POM NavErrS") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_NavErrS(var P: TestPage "POM NavErrS") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_NavErrS(var P: TestPage "POM NavErrS") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_NavErrS(var P: TestPage "POM NavErrS") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_NavErrS(var P: TestPage "POM NavErrS") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_NavErrS(var P: TestPage "POM NavErrS") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NavErrS(var P: TestPage "POM NavErrS") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NavErrS(var P: TestPage "POM NavErrS") begin P.Close(); end;
    [TryFunction] local procedure TNext_NavErrS(var P: TestPage "POM NavErrS") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_NavErrS(var P: TestPage "POM NavErrS") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NavErrS(var P: TestPage "POM NavErrS") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NavErrS(var P: TestPage "POM NavErrS") begin P.OpenView(); end;
    local procedure R_NavErrS(var P: TestPage "POM NavErrS")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_NavErrS(P) then E('pe'); if not Tcap_NavErrS(P) then E('cap'); if not Tno_NavErrS(P) then E('no'); if not Tname_NavErrS(P) then E('name'); if not TnoteV_NavErrS(P) then E('noteV'); if not TnameE_NavErrS(P) then E('nameE'); 
    end;
    local procedure W_NavErrS(var P: TestPage "POM NavErrS")
    var Row: Record "POM Row";
    begin
        if not TSet_NavErrS(P) then E('set') else S('set', 'ok'); if not TClose_NavErrS(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_NavErrS(var Pg: Page "POM NavErrS") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_NavErrS(var Pg: Page "POM NavErrS") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_NavErrS(var P: TestPage "POM NavErrS")
    begin
        S('h', 'HM'); R_NavErrS(P); if not TSet_NavErrS(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_NavErrS(var P: TestPage "POM NavErrS")
    begin
        S('h', 'HP'); R_NavErrS(P); if not TSet_NavErrS(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AC_NavErrS(var L: TestPage "POM Launch") begin L.AC_NavErrS.Invoke(); end;
    [TryFunction] local procedure Tpe_NavTfP(var P: TestPage "POM NavTfP") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_NavTfP(var P: TestPage "POM NavTfP") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_NavTfP(var P: TestPage "POM NavTfP") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_NavTfP(var P: TestPage "POM NavTfP") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_NavTfP(var P: TestPage "POM NavTfP") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_NavTfP(var P: TestPage "POM NavTfP") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NavTfP(var P: TestPage "POM NavTfP") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NavTfP(var P: TestPage "POM NavTfP") begin P.Close(); end;
    [TryFunction] local procedure TNext_NavTfP(var P: TestPage "POM NavTfP") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_NavTfP(var P: TestPage "POM NavTfP") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NavTfP(var P: TestPage "POM NavTfP") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NavTfP(var P: TestPage "POM NavTfP") begin P.OpenView(); end;
    local procedure R_NavTfP(var P: TestPage "POM NavTfP")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_NavTfP(P) then E('pe'); if not Tcap_NavTfP(P) then E('cap'); if not Tno_NavTfP(P) then E('no'); if not Tname_NavTfP(P) then E('name'); if not TnoteV_NavTfP(P) then E('noteV'); if not TnameE_NavTfP(P) then E('nameE'); 
    end;
    local procedure W_NavTfP(var P: TestPage "POM NavTfP")
    var Row: Record "POM Row";
    begin
        if not TSet_NavTfP(P) then E('set') else S('set', 'ok'); if not TClose_NavTfP(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_NavTfP(var Pg: Page "POM NavTfP") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_NavTfP(var Pg: Page "POM NavTfP") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_NavTfP(var P: TestPage "POM NavTfP")
    begin
        S('h', 'HM'); R_NavTfP(P); if not TSet_NavTfP(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_NavTfP(var P: TestPage "POM NavTfP")
    begin
        S('h', 'HP'); R_NavTfP(P); if not TSet_NavTfP(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_NavTfP(var L: TestPage "POM Launch") begin L.AN_NavTfP.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_NavTfP(var L: TestPage "POM Launch") begin L.AL_NavTfP.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_NavTfP(var L: TestPage "POM Launch") begin L.AV_NavTfP.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_NavTfP(var L: TestPage "POM Launch") begin L.AC_NavTfP.Invoke(); end;
    [TryFunction] local procedure Tpe_NavTfE(var P: TestPage "POM NavTfE") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_NavTfE(var P: TestPage "POM NavTfE") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_NavTfE(var P: TestPage "POM NavTfE") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_NavTfE(var P: TestPage "POM NavTfE") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_NavTfE(var P: TestPage "POM NavTfE") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_NavTfE(var P: TestPage "POM NavTfE") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NavTfE(var P: TestPage "POM NavTfE") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NavTfE(var P: TestPage "POM NavTfE") begin P.Close(); end;
    [TryFunction] local procedure TNext_NavTfE(var P: TestPage "POM NavTfE") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_NavTfE(var P: TestPage "POM NavTfE") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NavTfE(var P: TestPage "POM NavTfE") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NavTfE(var P: TestPage "POM NavTfE") begin P.OpenView(); end;
    local procedure R_NavTfE(var P: TestPage "POM NavTfE")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_NavTfE(P) then E('pe'); if not Tcap_NavTfE(P) then E('cap'); if not Tno_NavTfE(P) then E('no'); if not Tname_NavTfE(P) then E('name'); if not TnoteV_NavTfE(P) then E('noteV'); if not TnameE_NavTfE(P) then E('nameE'); 
    end;
    local procedure W_NavTfE(var P: TestPage "POM NavTfE")
    var Row: Record "POM Row";
    begin
        if not TSet_NavTfE(P) then E('set') else S('set', 'ok'); if not TClose_NavTfE(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_NavTfE(var Pg: Page "POM NavTfE") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_NavTfE(var Pg: Page "POM NavTfE") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_NavTfE(var P: TestPage "POM NavTfE")
    begin
        S('h', 'HM'); R_NavTfE(P); if not TSet_NavTfE(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_NavTfE(var P: TestPage "POM NavTfE")
    begin
        S('h', 'HP'); R_NavTfE(P); if not TSet_NavTfE(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AC_NavTfE(var L: TestPage "POM Launch") begin L.AC_NavTfE.Invoke(); end;
    [TryFunction] local procedure Tpe_NavTfS(var P: TestPage "POM NavTfS") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_NavTfS(var P: TestPage "POM NavTfS") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_NavTfS(var P: TestPage "POM NavTfS") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_NavTfS(var P: TestPage "POM NavTfS") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_NavTfS(var P: TestPage "POM NavTfS") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_NavTfS(var P: TestPage "POM NavTfS") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NavTfS(var P: TestPage "POM NavTfS") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NavTfS(var P: TestPage "POM NavTfS") begin P.Close(); end;
    [TryFunction] local procedure TNext_NavTfS(var P: TestPage "POM NavTfS") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_NavTfS(var P: TestPage "POM NavTfS") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NavTfS(var P: TestPage "POM NavTfS") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NavTfS(var P: TestPage "POM NavTfS") begin P.OpenView(); end;
    local procedure R_NavTfS(var P: TestPage "POM NavTfS")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_NavTfS(P) then E('pe'); if not Tcap_NavTfS(P) then E('cap'); if not Tno_NavTfS(P) then E('no'); if not Tname_NavTfS(P) then E('name'); if not TnoteV_NavTfS(P) then E('noteV'); if not TnameE_NavTfS(P) then E('nameE'); 
    end;
    local procedure W_NavTfS(var P: TestPage "POM NavTfS")
    var Row: Record "POM Row";
    begin
        if not TSet_NavTfS(P) then E('set') else S('set', 'ok'); if not TClose_NavTfS(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_NavTfS(var Pg: Page "POM NavTfS") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_NavTfS(var Pg: Page "POM NavTfS") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_NavTfS(var P: TestPage "POM NavTfS")
    begin
        S('h', 'HM'); R_NavTfS(P); if not TSet_NavTfS(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_NavTfS(var P: TestPage "POM NavTfS")
    begin
        S('h', 'HP'); R_NavTfS(P); if not TSet_NavTfS(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AC_NavTfS(var L: TestPage "POM Launch") begin L.AC_NavTfS.Invoke(); end;
    [TryFunction] local procedure Tpe_NavGetP(var P: TestPage "POM NavGetP") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_NavGetP(var P: TestPage "POM NavGetP") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_NavGetP(var P: TestPage "POM NavGetP") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_NavGetP(var P: TestPage "POM NavGetP") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_NavGetP(var P: TestPage "POM NavGetP") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_NavGetP(var P: TestPage "POM NavGetP") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NavGetP(var P: TestPage "POM NavGetP") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NavGetP(var P: TestPage "POM NavGetP") begin P.Close(); end;
    [TryFunction] local procedure TNext_NavGetP(var P: TestPage "POM NavGetP") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_NavGetP(var P: TestPage "POM NavGetP") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NavGetP(var P: TestPage "POM NavGetP") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NavGetP(var P: TestPage "POM NavGetP") begin P.OpenView(); end;
    local procedure R_NavGetP(var P: TestPage "POM NavGetP")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_NavGetP(P) then E('pe'); if not Tcap_NavGetP(P) then E('cap'); if not Tno_NavGetP(P) then E('no'); if not Tname_NavGetP(P) then E('name'); if not TnoteV_NavGetP(P) then E('noteV'); if not TnameE_NavGetP(P) then E('nameE'); 
    end;
    local procedure W_NavGetP(var P: TestPage "POM NavGetP")
    var Row: Record "POM Row";
    begin
        if not TSet_NavGetP(P) then E('set') else S('set', 'ok'); if not TClose_NavGetP(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_NavGetP(var Pg: Page "POM NavGetP") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_NavGetP(var Pg: Page "POM NavGetP") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_NavGetP(var P: TestPage "POM NavGetP")
    begin
        S('h', 'HM'); R_NavGetP(P); if not TSet_NavGetP(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_NavGetP(var P: TestPage "POM NavGetP")
    begin
        S('h', 'HP'); R_NavGetP(P); if not TSet_NavGetP(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_NavGetP(var L: TestPage "POM Launch") begin L.AN_NavGetP.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_NavGetP(var L: TestPage "POM Launch") begin L.AL_NavGetP.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_NavGetP(var L: TestPage "POM Launch") begin L.AV_NavGetP.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_NavGetP(var L: TestPage "POM Launch") begin L.AC_NavGetP.Invoke(); end;
    [TryFunction] local procedure Tpe_NavGetE(var P: TestPage "POM NavGetE") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_NavGetE(var P: TestPage "POM NavGetE") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_NavGetE(var P: TestPage "POM NavGetE") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_NavGetE(var P: TestPage "POM NavGetE") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_NavGetE(var P: TestPage "POM NavGetE") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_NavGetE(var P: TestPage "POM NavGetE") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NavGetE(var P: TestPage "POM NavGetE") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NavGetE(var P: TestPage "POM NavGetE") begin P.Close(); end;
    [TryFunction] local procedure TNext_NavGetE(var P: TestPage "POM NavGetE") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_NavGetE(var P: TestPage "POM NavGetE") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NavGetE(var P: TestPage "POM NavGetE") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NavGetE(var P: TestPage "POM NavGetE") begin P.OpenView(); end;
    local procedure R_NavGetE(var P: TestPage "POM NavGetE")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_NavGetE(P) then E('pe'); if not Tcap_NavGetE(P) then E('cap'); if not Tno_NavGetE(P) then E('no'); if not Tname_NavGetE(P) then E('name'); if not TnoteV_NavGetE(P) then E('noteV'); if not TnameE_NavGetE(P) then E('nameE'); 
    end;
    local procedure W_NavGetE(var P: TestPage "POM NavGetE")
    var Row: Record "POM Row";
    begin
        if not TSet_NavGetE(P) then E('set') else S('set', 'ok'); if not TClose_NavGetE(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_NavGetE(var Pg: Page "POM NavGetE") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_NavGetE(var Pg: Page "POM NavGetE") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_NavGetE(var P: TestPage "POM NavGetE")
    begin
        S('h', 'HM'); R_NavGetE(P); if not TSet_NavGetE(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_NavGetE(var P: TestPage "POM NavGetE")
    begin
        S('h', 'HP'); R_NavGetE(P); if not TSet_NavGetE(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AC_NavGetE(var L: TestPage "POM Launch") begin L.AC_NavGetE.Invoke(); end;
    [TryFunction] local procedure Tpe_NavGetS(var P: TestPage "POM NavGetS") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_NavGetS(var P: TestPage "POM NavGetS") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_NavGetS(var P: TestPage "POM NavGetS") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_NavGetS(var P: TestPage "POM NavGetS") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_NavGetS(var P: TestPage "POM NavGetS") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_NavGetS(var P: TestPage "POM NavGetS") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NavGetS(var P: TestPage "POM NavGetS") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NavGetS(var P: TestPage "POM NavGetS") begin P.Close(); end;
    [TryFunction] local procedure TNext_NavGetS(var P: TestPage "POM NavGetS") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_NavGetS(var P: TestPage "POM NavGetS") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NavGetS(var P: TestPage "POM NavGetS") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NavGetS(var P: TestPage "POM NavGetS") begin P.OpenView(); end;
    local procedure R_NavGetS(var P: TestPage "POM NavGetS")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_NavGetS(P) then E('pe'); if not Tcap_NavGetS(P) then E('cap'); if not Tno_NavGetS(P) then E('no'); if not Tname_NavGetS(P) then E('name'); if not TnoteV_NavGetS(P) then E('noteV'); if not TnameE_NavGetS(P) then E('nameE'); 
    end;
    local procedure W_NavGetS(var P: TestPage "POM NavGetS")
    var Row: Record "POM Row";
    begin
        if not TSet_NavGetS(P) then E('set') else S('set', 'ok'); if not TClose_NavGetS(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_NavGetS(var Pg: Page "POM NavGetS") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_NavGetS(var Pg: Page "POM NavGetS") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_NavGetS(var P: TestPage "POM NavGetS")
    begin
        S('h', 'HM'); R_NavGetS(P); if not TSet_NavGetS(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_NavGetS(var P: TestPage "POM NavGetS")
    begin
        S('h', 'HP'); R_NavGetS(P); if not TSet_NavGetS(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AC_NavGetS(var L: TestPage "POM Launch") begin L.AC_NavGetS.Invoke(); end;
    [TryFunction] local procedure Tpe_NavDivP(var P: TestPage "POM NavDivP") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_NavDivP(var P: TestPage "POM NavDivP") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_NavDivP(var P: TestPage "POM NavDivP") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_NavDivP(var P: TestPage "POM NavDivP") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_NavDivP(var P: TestPage "POM NavDivP") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_NavDivP(var P: TestPage "POM NavDivP") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NavDivP(var P: TestPage "POM NavDivP") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NavDivP(var P: TestPage "POM NavDivP") begin P.Close(); end;
    [TryFunction] local procedure TNext_NavDivP(var P: TestPage "POM NavDivP") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_NavDivP(var P: TestPage "POM NavDivP") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NavDivP(var P: TestPage "POM NavDivP") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NavDivP(var P: TestPage "POM NavDivP") begin P.OpenView(); end;
    local procedure R_NavDivP(var P: TestPage "POM NavDivP")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_NavDivP(P) then E('pe'); if not Tcap_NavDivP(P) then E('cap'); if not Tno_NavDivP(P) then E('no'); if not Tname_NavDivP(P) then E('name'); if not TnoteV_NavDivP(P) then E('noteV'); if not TnameE_NavDivP(P) then E('nameE'); 
    end;
    local procedure W_NavDivP(var P: TestPage "POM NavDivP")
    var Row: Record "POM Row";
    begin
        if not TSet_NavDivP(P) then E('set') else S('set', 'ok'); if not TClose_NavDivP(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_NavDivP(var Pg: Page "POM NavDivP") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_NavDivP(var Pg: Page "POM NavDivP") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_NavDivP(var P: TestPage "POM NavDivP")
    begin
        S('h', 'HM'); R_NavDivP(P); if not TSet_NavDivP(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_NavDivP(var P: TestPage "POM NavDivP")
    begin
        S('h', 'HP'); R_NavDivP(P); if not TSet_NavDivP(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_NavDivP(var L: TestPage "POM Launch") begin L.AN_NavDivP.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_NavDivP(var L: TestPage "POM Launch") begin L.AL_NavDivP.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_NavDivP(var L: TestPage "POM Launch") begin L.AV_NavDivP.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_NavDivP(var L: TestPage "POM Launch") begin L.AC_NavDivP.Invoke(); end;
    [TryFunction] local procedure Tpe_NavDivE(var P: TestPage "POM NavDivE") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_NavDivE(var P: TestPage "POM NavDivE") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_NavDivE(var P: TestPage "POM NavDivE") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_NavDivE(var P: TestPage "POM NavDivE") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_NavDivE(var P: TestPage "POM NavDivE") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_NavDivE(var P: TestPage "POM NavDivE") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NavDivE(var P: TestPage "POM NavDivE") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NavDivE(var P: TestPage "POM NavDivE") begin P.Close(); end;
    [TryFunction] local procedure TNext_NavDivE(var P: TestPage "POM NavDivE") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_NavDivE(var P: TestPage "POM NavDivE") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NavDivE(var P: TestPage "POM NavDivE") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NavDivE(var P: TestPage "POM NavDivE") begin P.OpenView(); end;
    local procedure R_NavDivE(var P: TestPage "POM NavDivE")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_NavDivE(P) then E('pe'); if not Tcap_NavDivE(P) then E('cap'); if not Tno_NavDivE(P) then E('no'); if not Tname_NavDivE(P) then E('name'); if not TnoteV_NavDivE(P) then E('noteV'); if not TnameE_NavDivE(P) then E('nameE'); 
    end;
    local procedure W_NavDivE(var P: TestPage "POM NavDivE")
    var Row: Record "POM Row";
    begin
        if not TSet_NavDivE(P) then E('set') else S('set', 'ok'); if not TClose_NavDivE(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_NavDivE(var Pg: Page "POM NavDivE") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_NavDivE(var Pg: Page "POM NavDivE") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_NavDivE(var P: TestPage "POM NavDivE")
    begin
        S('h', 'HM'); R_NavDivE(P); if not TSet_NavDivE(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_NavDivE(var P: TestPage "POM NavDivE")
    begin
        S('h', 'HP'); R_NavDivE(P); if not TSet_NavDivE(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AC_NavDivE(var L: TestPage "POM Launch") begin L.AC_NavDivE.Invoke(); end;
    [TryFunction] local procedure Tpe_NavDivS(var P: TestPage "POM NavDivS") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_NavDivS(var P: TestPage "POM NavDivS") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_NavDivS(var P: TestPage "POM NavDivS") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_NavDivS(var P: TestPage "POM NavDivS") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_NavDivS(var P: TestPage "POM NavDivS") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_NavDivS(var P: TestPage "POM NavDivS") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NavDivS(var P: TestPage "POM NavDivS") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NavDivS(var P: TestPage "POM NavDivS") begin P.Close(); end;
    [TryFunction] local procedure TNext_NavDivS(var P: TestPage "POM NavDivS") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_NavDivS(var P: TestPage "POM NavDivS") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NavDivS(var P: TestPage "POM NavDivS") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NavDivS(var P: TestPage "POM NavDivS") begin P.OpenView(); end;
    local procedure R_NavDivS(var P: TestPage "POM NavDivS")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_NavDivS(P) then E('pe'); if not Tcap_NavDivS(P) then E('cap'); if not Tno_NavDivS(P) then E('no'); if not Tname_NavDivS(P) then E('name'); if not TnoteV_NavDivS(P) then E('noteV'); if not TnameE_NavDivS(P) then E('nameE'); 
    end;
    local procedure W_NavDivS(var P: TestPage "POM NavDivS")
    var Row: Record "POM Row";
    begin
        if not TSet_NavDivS(P) then E('set') else S('set', 'ok'); if not TClose_NavDivS(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_NavDivS(var Pg: Page "POM NavDivS") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_NavDivS(var Pg: Page "POM NavDivS") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_NavDivS(var P: TestPage "POM NavDivS")
    begin
        S('h', 'HM'); R_NavDivS(P); if not TSet_NavDivS(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_NavDivS(var P: TestPage "POM NavDivS")
    begin
        S('h', 'HP'); R_NavDivS(P); if not TSet_NavDivS(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AC_NavDivS(var L: TestPage "POM Launch") begin L.AC_NavDivS.Invoke(); end;
    [TryFunction] local procedure Tpe_NoCapNone(var P: TestPage "POM NoCapNone") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_NoCapNone(var P: TestPage "POM NoCapNone") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_NoCapNone(var P: TestPage "POM NoCapNone") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_NoCapNone(var P: TestPage "POM NoCapNone") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_NoCapNone(var P: TestPage "POM NoCapNone") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_NoCapNone(var P: TestPage "POM NoCapNone") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NoCapNone(var P: TestPage "POM NoCapNone") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NoCapNone(var P: TestPage "POM NoCapNone") begin P.Close(); end;
    [TryFunction] local procedure TNext_NoCapNone(var P: TestPage "POM NoCapNone") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_NoCapNone(var P: TestPage "POM NoCapNone") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NoCapNone(var P: TestPage "POM NoCapNone") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NoCapNone(var P: TestPage "POM NoCapNone") begin P.OpenView(); end;
    local procedure R_NoCapNone(var P: TestPage "POM NoCapNone")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_NoCapNone(P) then E('pe'); if not Tcap_NoCapNone(P) then E('cap'); if not Tno_NoCapNone(P) then E('no'); if not Tname_NoCapNone(P) then E('name'); if not TnoteV_NoCapNone(P) then E('noteV'); if not TnameE_NoCapNone(P) then E('nameE'); 
    end;
    local procedure W_NoCapNone(var P: TestPage "POM NoCapNone")
    var Row: Record "POM Row";
    begin
        if not TSet_NoCapNone(P) then E('set') else S('set', 'ok'); if not TClose_NoCapNone(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_NoCapNone(var Pg: Page "POM NoCapNone") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_NoCapNone(var Pg: Page "POM NoCapNone") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_NoCapNone(var P: TestPage "POM NoCapNone")
    begin
        S('h', 'HM'); R_NoCapNone(P); if not TSet_NoCapNone(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_NoCapNone(var P: TestPage "POM NoCapNone")
    begin
        S('h', 'HP'); R_NoCapNone(P); if not TSet_NoCapNone(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_NoCapNone(var L: TestPage "POM Launch") begin L.AN_NoCapNone.Invoke(); end;
    [TryFunction] local procedure Tpe_NoCapTfP(var P: TestPage "POM NoCapTfP") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_NoCapTfP(var P: TestPage "POM NoCapTfP") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_NoCapTfP(var P: TestPage "POM NoCapTfP") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_NoCapTfP(var P: TestPage "POM NoCapTfP") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_NoCapTfP(var P: TestPage "POM NoCapTfP") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_NoCapTfP(var P: TestPage "POM NoCapTfP") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_NoCapTfP(var P: TestPage "POM NoCapTfP") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_NoCapTfP(var P: TestPage "POM NoCapTfP") begin P.Close(); end;
    [TryFunction] local procedure TNext_NoCapTfP(var P: TestPage "POM NoCapTfP") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_NoCapTfP(var P: TestPage "POM NoCapTfP") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_NoCapTfP(var P: TestPage "POM NoCapTfP") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_NoCapTfP(var P: TestPage "POM NoCapTfP") begin P.OpenView(); end;
    local procedure R_NoCapTfP(var P: TestPage "POM NoCapTfP")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_NoCapTfP(P) then E('pe'); if not Tcap_NoCapTfP(P) then E('cap'); if not Tno_NoCapTfP(P) then E('no'); if not Tname_NoCapTfP(P) then E('name'); if not TnoteV_NoCapTfP(P) then E('noteV'); if not TnameE_NoCapTfP(P) then E('nameE'); 
    end;
    local procedure W_NoCapTfP(var P: TestPage "POM NoCapTfP")
    var Row: Record "POM Row";
    begin
        if not TSet_NoCapTfP(P) then E('set') else S('set', 'ok'); if not TClose_NoCapTfP(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_NoCapTfP(var Pg: Page "POM NoCapTfP") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_NoCapTfP(var Pg: Page "POM NoCapTfP") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_NoCapTfP(var P: TestPage "POM NoCapTfP")
    begin
        S('h', 'HM'); R_NoCapTfP(P); if not TSet_NoCapTfP(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_NoCapTfP(var P: TestPage "POM NoCapTfP")
    begin
        S('h', 'HP'); R_NoCapTfP(P); if not TSet_NoCapTfP(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_NoCapTfP(var L: TestPage "POM Launch") begin L.AN_NoCapTfP.Invoke(); end;
    [TryFunction] local procedure Tpe_VarDlgNone(var P: TestPage "POM VarDlgNone") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_VarDlgNone(var P: TestPage "POM VarDlgNone") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_VarDlgNone(var P: TestPage "POM VarDlgNone") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_VarDlgNone(var P: TestPage "POM VarDlgNone") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_VarDlgNone(var P: TestPage "POM VarDlgNone") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_VarDlgNone(var P: TestPage "POM VarDlgNone") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure Toth_VarDlgNone(var P: TestPage "POM VarDlgNone") begin S('oth', P.OtherF.Value()); end;
    [TryFunction] local procedure TSetNote_VarDlgNone(var P: TestPage "POM VarDlgNone") begin P.NoteF.SetValue('x'); end;
    [TryFunction] local procedure TSet_VarDlgNone(var P: TestPage "POM VarDlgNone") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_VarDlgNone(var P: TestPage "POM VarDlgNone") begin P.Close(); end;
    [TryFunction] local procedure TNext_VarDlgNone(var P: TestPage "POM VarDlgNone") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_VarDlgNone(var P: TestPage "POM VarDlgNone") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_VarDlgNone(var P: TestPage "POM VarDlgNone") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_VarDlgNone(var P: TestPage "POM VarDlgNone") begin P.OpenView(); end;
    local procedure R_VarDlgNone(var P: TestPage "POM VarDlgNone")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_VarDlgNone(P) then E('pe'); if not Tcap_VarDlgNone(P) then E('cap'); if not Tno_VarDlgNone(P) then E('no'); if not Tname_VarDlgNone(P) then E('name'); if not TnoteV_VarDlgNone(P) then E('noteV'); if not TnameE_VarDlgNone(P) then E('nameE'); if not Toth_VarDlgNone(P) then E('oth'); if not TSetNote_VarDlgNone(P) then E('setnote') else S('setnote', 'ok'); if not TnoteV_VarDlgNone(P) then E('note2'); if not Toth_VarDlgNone(P) then E('oth2'); 
    end;
    local procedure W_VarDlgNone(var P: TestPage "POM VarDlgNone")
    var Row: Record "POM Row";
    begin
        if not TSet_VarDlgNone(P) then E('set') else S('set', 'ok'); if not TClose_VarDlgNone(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_VarDlgNone(var Pg: Page "POM VarDlgNone") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_VarDlgNone(var Pg: Page "POM VarDlgNone") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_VarDlgNone(var P: TestPage "POM VarDlgNone")
    begin
        S('h', 'HM'); R_VarDlgNone(P); if not TSet_VarDlgNone(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_VarDlgNone(var P: TestPage "POM VarDlgNone")
    begin
        S('h', 'HP'); R_VarDlgNone(P); if not TSet_VarDlgNone(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_VarDlgNone(var L: TestPage "POM Launch") begin L.AN_VarDlgNone.Invoke(); end;
    [TryFunction] local procedure Tpe_VarDlgErrP(var P: TestPage "POM VarDlgErrP") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_VarDlgErrP(var P: TestPage "POM VarDlgErrP") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_VarDlgErrP(var P: TestPage "POM VarDlgErrP") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_VarDlgErrP(var P: TestPage "POM VarDlgErrP") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_VarDlgErrP(var P: TestPage "POM VarDlgErrP") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_VarDlgErrP(var P: TestPage "POM VarDlgErrP") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure Toth_VarDlgErrP(var P: TestPage "POM VarDlgErrP") begin S('oth', P.OtherF.Value()); end;
    [TryFunction] local procedure TSetNote_VarDlgErrP(var P: TestPage "POM VarDlgErrP") begin P.NoteF.SetValue('x'); end;
    [TryFunction] local procedure TSet_VarDlgErrP(var P: TestPage "POM VarDlgErrP") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_VarDlgErrP(var P: TestPage "POM VarDlgErrP") begin P.Close(); end;
    [TryFunction] local procedure TNext_VarDlgErrP(var P: TestPage "POM VarDlgErrP") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_VarDlgErrP(var P: TestPage "POM VarDlgErrP") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_VarDlgErrP(var P: TestPage "POM VarDlgErrP") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_VarDlgErrP(var P: TestPage "POM VarDlgErrP") begin P.OpenView(); end;
    local procedure R_VarDlgErrP(var P: TestPage "POM VarDlgErrP")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_VarDlgErrP(P) then E('pe'); if not Tcap_VarDlgErrP(P) then E('cap'); if not Tno_VarDlgErrP(P) then E('no'); if not Tname_VarDlgErrP(P) then E('name'); if not TnoteV_VarDlgErrP(P) then E('noteV'); if not TnameE_VarDlgErrP(P) then E('nameE'); if not Toth_VarDlgErrP(P) then E('oth'); if not TSetNote_VarDlgErrP(P) then E('setnote') else S('setnote', 'ok'); if not TnoteV_VarDlgErrP(P) then E('note2'); if not Toth_VarDlgErrP(P) then E('oth2'); 
    end;
    local procedure W_VarDlgErrP(var P: TestPage "POM VarDlgErrP")
    var Row: Record "POM Row";
    begin
        if not TSet_VarDlgErrP(P) then E('set') else S('set', 'ok'); if not TClose_VarDlgErrP(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_VarDlgErrP(var Pg: Page "POM VarDlgErrP") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_VarDlgErrP(var Pg: Page "POM VarDlgErrP") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_VarDlgErrP(var P: TestPage "POM VarDlgErrP")
    begin
        S('h', 'HM'); R_VarDlgErrP(P); if not TSet_VarDlgErrP(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_VarDlgErrP(var P: TestPage "POM VarDlgErrP")
    begin
        S('h', 'HP'); R_VarDlgErrP(P); if not TSet_VarDlgErrP(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_VarDlgErrP(var L: TestPage "POM Launch") begin L.AN_VarDlgErrP.Invoke(); end;
    [TryFunction] local procedure Tpe_VarNavNone(var P: TestPage "POM VarNavNone") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_VarNavNone(var P: TestPage "POM VarNavNone") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_VarNavNone(var P: TestPage "POM VarNavNone") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_VarNavNone(var P: TestPage "POM VarNavNone") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_VarNavNone(var P: TestPage "POM VarNavNone") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_VarNavNone(var P: TestPage "POM VarNavNone") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure Toth_VarNavNone(var P: TestPage "POM VarNavNone") begin S('oth', P.OtherF.Value()); end;
    [TryFunction] local procedure TSetNote_VarNavNone(var P: TestPage "POM VarNavNone") begin P.NoteF.SetValue('x'); end;
    [TryFunction] local procedure TSet_VarNavNone(var P: TestPage "POM VarNavNone") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_VarNavNone(var P: TestPage "POM VarNavNone") begin P.Close(); end;
    [TryFunction] local procedure TNext_VarNavNone(var P: TestPage "POM VarNavNone") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_VarNavNone(var P: TestPage "POM VarNavNone") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_VarNavNone(var P: TestPage "POM VarNavNone") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_VarNavNone(var P: TestPage "POM VarNavNone") begin P.OpenView(); end;
    local procedure R_VarNavNone(var P: TestPage "POM VarNavNone")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_VarNavNone(P) then E('pe'); if not Tcap_VarNavNone(P) then E('cap'); if not Tno_VarNavNone(P) then E('no'); if not Tname_VarNavNone(P) then E('name'); if not TnoteV_VarNavNone(P) then E('noteV'); if not TnameE_VarNavNone(P) then E('nameE'); if not Toth_VarNavNone(P) then E('oth'); if not TSetNote_VarNavNone(P) then E('setnote') else S('setnote', 'ok'); if not TnoteV_VarNavNone(P) then E('note2'); if not Toth_VarNavNone(P) then E('oth2'); 
    end;
    local procedure W_VarNavNone(var P: TestPage "POM VarNavNone")
    var Row: Record "POM Row";
    begin
        if not TSet_VarNavNone(P) then E('set') else S('set', 'ok'); if not TClose_VarNavNone(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_VarNavNone(var Pg: Page "POM VarNavNone") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_VarNavNone(var Pg: Page "POM VarNavNone") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_VarNavNone(var P: TestPage "POM VarNavNone")
    begin
        S('h', 'HM'); R_VarNavNone(P); if not TSet_VarNavNone(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_VarNavNone(var P: TestPage "POM VarNavNone")
    begin
        S('h', 'HP'); R_VarNavNone(P); if not TSet_VarNavNone(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure Tpe_VarNavErrP(var P: TestPage "POM VarNavErrP") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_VarNavErrP(var P: TestPage "POM VarNavErrP") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_VarNavErrP(var P: TestPage "POM VarNavErrP") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_VarNavErrP(var P: TestPage "POM VarNavErrP") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_VarNavErrP(var P: TestPage "POM VarNavErrP") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_VarNavErrP(var P: TestPage "POM VarNavErrP") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure Toth_VarNavErrP(var P: TestPage "POM VarNavErrP") begin S('oth', P.OtherF.Value()); end;
    [TryFunction] local procedure TSetNote_VarNavErrP(var P: TestPage "POM VarNavErrP") begin P.NoteF.SetValue('x'); end;
    [TryFunction] local procedure TSet_VarNavErrP(var P: TestPage "POM VarNavErrP") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_VarNavErrP(var P: TestPage "POM VarNavErrP") begin P.Close(); end;
    [TryFunction] local procedure TNext_VarNavErrP(var P: TestPage "POM VarNavErrP") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_VarNavErrP(var P: TestPage "POM VarNavErrP") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_VarNavErrP(var P: TestPage "POM VarNavErrP") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_VarNavErrP(var P: TestPage "POM VarNavErrP") begin P.OpenView(); end;
    local procedure R_VarNavErrP(var P: TestPage "POM VarNavErrP")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_VarNavErrP(P) then E('pe'); if not Tcap_VarNavErrP(P) then E('cap'); if not Tno_VarNavErrP(P) then E('no'); if not Tname_VarNavErrP(P) then E('name'); if not TnoteV_VarNavErrP(P) then E('noteV'); if not TnameE_VarNavErrP(P) then E('nameE'); if not Toth_VarNavErrP(P) then E('oth'); if not TSetNote_VarNavErrP(P) then E('setnote') else S('setnote', 'ok'); if not TnoteV_VarNavErrP(P) then E('note2'); if not Toth_VarNavErrP(P) then E('oth2'); 
    end;
    local procedure W_VarNavErrP(var P: TestPage "POM VarNavErrP")
    var Row: Record "POM Row";
    begin
        if not TSet_VarNavErrP(P) then E('set') else S('set', 'ok'); if not TClose_VarNavErrP(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_VarNavErrP(var Pg: Page "POM VarNavErrP") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_VarNavErrP(var Pg: Page "POM VarNavErrP") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_VarNavErrP(var P: TestPage "POM VarNavErrP")
    begin
        S('h', 'HM'); R_VarNavErrP(P); if not TSet_VarNavErrP(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_VarNavErrP(var P: TestPage "POM VarNavErrP")
    begin
        S('h', 'HP'); R_VarNavErrP(P); if not TSet_VarNavErrP(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure Tpe_StvDlg(var P: TestPage "POM StvDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_StvDlg(var P: TestPage "POM StvDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_StvDlg(var P: TestPage "POM StvDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_StvDlg(var P: TestPage "POM StvDlg") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_StvDlg(var P: TestPage "POM StvDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_StvDlg(var P: TestPage "POM StvDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_StvDlg(var P: TestPage "POM StvDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_StvDlg(var P: TestPage "POM StvDlg") begin P.Close(); end;
    [TryFunction] local procedure TNext_StvDlg(var P: TestPage "POM StvDlg") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_StvDlg(var P: TestPage "POM StvDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_StvDlg(var P: TestPage "POM StvDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_StvDlg(var P: TestPage "POM StvDlg") begin P.OpenView(); end;
    local procedure R_StvDlg(var P: TestPage "POM StvDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_StvDlg(P) then E('pe'); if not Tcap_StvDlg(P) then E('cap'); if not Tno_StvDlg(P) then E('no'); if not Tname_StvDlg(P) then E('name'); if not TnoteV_StvDlg(P) then E('noteV'); if not TnameE_StvDlg(P) then E('nameE'); 
    end;
    local procedure W_StvDlg(var P: TestPage "POM StvDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_StvDlg(P) then E('set') else S('set', 'ok'); if not TClose_StvDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_StvDlg(var Pg: Page "POM StvDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_StvDlg(var Pg: Page "POM StvDlg") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_StvDlg(var P: TestPage "POM StvDlg")
    begin
        S('h', 'HM'); R_StvDlg(P); if not TSet_StvDlg(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_StvDlg(var P: TestPage "POM StvDlg")
    begin
        S('h', 'HP'); R_StvDlg(P); if not TSet_StvDlg(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure Tpe_StvNav(var P: TestPage "POM StvNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_StvNav(var P: TestPage "POM StvNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_StvNav(var P: TestPage "POM StvNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_StvNav(var P: TestPage "POM StvNav") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_StvNav(var P: TestPage "POM StvNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_StvNav(var P: TestPage "POM StvNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_StvNav(var P: TestPage "POM StvNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_StvNav(var P: TestPage "POM StvNav") begin P.Close(); end;
    [TryFunction] local procedure TNext_StvNav(var P: TestPage "POM StvNav") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_StvNav(var P: TestPage "POM StvNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_StvNav(var P: TestPage "POM StvNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_StvNav(var P: TestPage "POM StvNav") begin P.OpenView(); end;
    local procedure R_StvNav(var P: TestPage "POM StvNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_StvNav(P) then E('pe'); if not Tcap_StvNav(P) then E('cap'); if not Tno_StvNav(P) then E('no'); if not Tname_StvNav(P) then E('name'); if not TnoteV_StvNav(P) then E('noteV'); if not TnameE_StvNav(P) then E('nameE'); 
    end;
    local procedure W_StvNav(var P: TestPage "POM StvNav")
    var Row: Record "POM Row";
    begin
        if not TSet_StvNav(P) then E('set') else S('set', 'ok'); if not TClose_StvNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_StvNav(var Pg: Page "POM StvNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_StvNav(var Pg: Page "POM StvNav") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_StvNav(var P: TestPage "POM StvNav")
    begin
        S('h', 'HM'); R_StvNav(P); if not TSet_StvNav(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_StvNav(var P: TestPage "POM StvNav")
    begin
        S('h', 'HP'); R_StvNav(P); if not TSet_StvNav(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure Tpe_FltDlg(var P: TestPage "POM FltDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_FltDlg(var P: TestPage "POM FltDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_FltDlg(var P: TestPage "POM FltDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_FltDlg(var P: TestPage "POM FltDlg") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_FltDlg(var P: TestPage "POM FltDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_FltDlg(var P: TestPage "POM FltDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_FltDlg(var P: TestPage "POM FltDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_FltDlg(var P: TestPage "POM FltDlg") begin P.Close(); end;
    [TryFunction] local procedure TNext_FltDlg(var P: TestPage "POM FltDlg") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_FltDlg(var P: TestPage "POM FltDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_FltDlg(var P: TestPage "POM FltDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_FltDlg(var P: TestPage "POM FltDlg") begin P.OpenView(); end;
    local procedure R_FltDlg(var P: TestPage "POM FltDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_FltDlg(P) then E('pe'); if not Tcap_FltDlg(P) then E('cap'); if not Tno_FltDlg(P) then E('no'); if not Tname_FltDlg(P) then E('name'); if not TnoteV_FltDlg(P) then E('noteV'); if not TnameE_FltDlg(P) then E('nameE'); 
    end;
    local procedure W_FltDlg(var P: TestPage "POM FltDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_FltDlg(P) then E('set') else S('set', 'ok'); if not TClose_FltDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_FltDlg(var Pg: Page "POM FltDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_FltDlg(var Pg: Page "POM FltDlg") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_FltDlg(var P: TestPage "POM FltDlg")
    begin
        S('h', 'HM'); R_FltDlg(P); if not TSet_FltDlg(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_FltDlg(var P: TestPage "POM FltDlg")
    begin
        S('h', 'HP'); R_FltDlg(P); if not TSet_FltDlg(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure Tpe_FltNav(var P: TestPage "POM FltNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_FltNav(var P: TestPage "POM FltNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_FltNav(var P: TestPage "POM FltNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_FltNav(var P: TestPage "POM FltNav") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_FltNav(var P: TestPage "POM FltNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_FltNav(var P: TestPage "POM FltNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_FltNav(var P: TestPage "POM FltNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_FltNav(var P: TestPage "POM FltNav") begin P.Close(); end;
    [TryFunction] local procedure TNext_FltNav(var P: TestPage "POM FltNav") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_FltNav(var P: TestPage "POM FltNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_FltNav(var P: TestPage "POM FltNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_FltNav(var P: TestPage "POM FltNav") begin P.OpenView(); end;
    local procedure R_FltNav(var P: TestPage "POM FltNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_FltNav(P) then E('pe'); if not Tcap_FltNav(P) then E('cap'); if not Tno_FltNav(P) then E('no'); if not Tname_FltNav(P) then E('name'); if not TnoteV_FltNav(P) then E('noteV'); if not TnameE_FltNav(P) then E('nameE'); 
    end;
    local procedure W_FltNav(var P: TestPage "POM FltNav")
    var Row: Record "POM Row";
    begin
        if not TSet_FltNav(P) then E('set') else S('set', 'ok'); if not TClose_FltNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_FltNav(var Pg: Page "POM FltNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_FltNav(var Pg: Page "POM FltNav") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_FltNav(var P: TestPage "POM FltNav")
    begin
        S('h', 'HM'); R_FltNav(P); if not TSet_FltNav(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_FltNav(var P: TestPage "POM FltNav")
    begin
        S('h', 'HP'); R_FltNav(P); if not TSet_FltNav(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure Tpe_PkDlg(var P: TestPage "POM PkDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_PkDlg(var P: TestPage "POM PkDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_PkDlg(var P: TestPage "POM PkDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_PkDlg(var P: TestPage "POM PkDlg") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_PkDlg(var P: TestPage "POM PkDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_PkDlg(var P: TestPage "POM PkDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_PkDlg(var P: TestPage "POM PkDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_PkDlg(var P: TestPage "POM PkDlg") begin P.Close(); end;
    [TryFunction] local procedure TNext_PkDlg(var P: TestPage "POM PkDlg") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_PkDlg(var P: TestPage "POM PkDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_PkDlg(var P: TestPage "POM PkDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_PkDlg(var P: TestPage "POM PkDlg") begin P.OpenView(); end;
    local procedure R_PkDlg(var P: TestPage "POM PkDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_PkDlg(P) then E('pe'); if not Tcap_PkDlg(P) then E('cap'); if not Tno_PkDlg(P) then E('no'); if not Tname_PkDlg(P) then E('name'); if not TnoteV_PkDlg(P) then E('noteV'); if not TnameE_PkDlg(P) then E('nameE'); 
    end;
    local procedure W_PkDlg(var P: TestPage "POM PkDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_PkDlg(P) then E('set') else S('set', 'ok'); if not TClose_PkDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_PkDlg(var Pg: Page "POM PkDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_PkDlg(var Pg: Page "POM PkDlg") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_PkDlg(var P: TestPage "POM PkDlg")
    begin
        S('h', 'HM'); R_PkDlg(P); if not TSet_PkDlg(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_PkDlg(var P: TestPage "POM PkDlg")
    begin
        S('h', 'HP'); R_PkDlg(P); if not TSet_PkDlg(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure Tpe_PkNav(var P: TestPage "POM PkNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_PkNav(var P: TestPage "POM PkNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_PkNav(var P: TestPage "POM PkNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_PkNav(var P: TestPage "POM PkNav") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_PkNav(var P: TestPage "POM PkNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_PkNav(var P: TestPage "POM PkNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_PkNav(var P: TestPage "POM PkNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_PkNav(var P: TestPage "POM PkNav") begin P.Close(); end;
    [TryFunction] local procedure TNext_PkNav(var P: TestPage "POM PkNav") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_PkNav(var P: TestPage "POM PkNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_PkNav(var P: TestPage "POM PkNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_PkNav(var P: TestPage "POM PkNav") begin P.OpenView(); end;
    local procedure R_PkNav(var P: TestPage "POM PkNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_PkNav(P) then E('pe'); if not Tcap_PkNav(P) then E('cap'); if not Tno_PkNav(P) then E('no'); if not Tname_PkNav(P) then E('name'); if not TnoteV_PkNav(P) then E('noteV'); if not TnameE_PkNav(P) then E('nameE'); 
    end;
    local procedure W_PkNav(var P: TestPage "POM PkNav")
    var Row: Record "POM Row";
    begin
        if not TSet_PkNav(P) then E('set') else S('set', 'ok'); if not TClose_PkNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_PkNav(var Pg: Page "POM PkNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_PkNav(var Pg: Page "POM PkNav") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_PkNav(var P: TestPage "POM PkNav")
    begin
        S('h', 'HM'); R_PkNav(P); if not TSet_PkNav(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_PkNav(var P: TestPage "POM PkNav")
    begin
        S('h', 'HP'); R_PkNav(P); if not TSet_PkNav(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure Tpe_RngDlg(var P: TestPage "POM RngDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_RngDlg(var P: TestPage "POM RngDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_RngDlg(var P: TestPage "POM RngDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_RngDlg(var P: TestPage "POM RngDlg") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_RngDlg(var P: TestPage "POM RngDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_RngDlg(var P: TestPage "POM RngDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_RngDlg(var P: TestPage "POM RngDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_RngDlg(var P: TestPage "POM RngDlg") begin P.Close(); end;
    [TryFunction] local procedure TNext_RngDlg(var P: TestPage "POM RngDlg") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_RngDlg(var P: TestPage "POM RngDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_RngDlg(var P: TestPage "POM RngDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_RngDlg(var P: TestPage "POM RngDlg") begin P.OpenView(); end;
    local procedure R_RngDlg(var P: TestPage "POM RngDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_RngDlg(P) then E('pe'); if not Tcap_RngDlg(P) then E('cap'); if not Tno_RngDlg(P) then E('no'); if not Tname_RngDlg(P) then E('name'); if not TnoteV_RngDlg(P) then E('noteV'); if not TnameE_RngDlg(P) then E('nameE'); 
    end;
    local procedure W_RngDlg(var P: TestPage "POM RngDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_RngDlg(P) then E('set') else S('set', 'ok'); if not TClose_RngDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_RngDlg(var Pg: Page "POM RngDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_RngDlg(var Pg: Page "POM RngDlg") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_RngDlg(var P: TestPage "POM RngDlg")
    begin
        S('h', 'HM'); R_RngDlg(P); if not TSet_RngDlg(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_RngDlg(var P: TestPage "POM RngDlg")
    begin
        S('h', 'HP'); R_RngDlg(P); if not TSet_RngDlg(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure Tpe_RngNav(var P: TestPage "POM RngNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_RngNav(var P: TestPage "POM RngNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_RngNav(var P: TestPage "POM RngNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_RngNav(var P: TestPage "POM RngNav") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_RngNav(var P: TestPage "POM RngNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_RngNav(var P: TestPage "POM RngNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_RngNav(var P: TestPage "POM RngNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_RngNav(var P: TestPage "POM RngNav") begin P.Close(); end;
    [TryFunction] local procedure TNext_RngNav(var P: TestPage "POM RngNav") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_RngNav(var P: TestPage "POM RngNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_RngNav(var P: TestPage "POM RngNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_RngNav(var P: TestPage "POM RngNav") begin P.OpenView(); end;
    local procedure R_RngNav(var P: TestPage "POM RngNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_RngNav(P) then E('pe'); if not Tcap_RngNav(P) then E('cap'); if not Tno_RngNav(P) then E('no'); if not Tname_RngNav(P) then E('name'); if not TnoteV_RngNav(P) then E('noteV'); if not TnameE_RngNav(P) then E('nameE'); 
    end;
    local procedure W_RngNav(var P: TestPage "POM RngNav")
    var Row: Record "POM Row";
    begin
        if not TSet_RngNav(P) then E('set') else S('set', 'ok'); if not TClose_RngNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_RngNav(var Pg: Page "POM RngNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_RngNav(var Pg: Page "POM RngNav") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_RngNav(var P: TestPage "POM RngNav")
    begin
        S('h', 'HM'); R_RngNav(P); if not TSet_RngNav(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_RngNav(var P: TestPage "POM RngNav")
    begin
        S('h', 'HP'); R_RngNav(P); if not TSet_RngNav(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure Tpe_FindDlg(var P: TestPage "POM FindDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_FindDlg(var P: TestPage "POM FindDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_FindDlg(var P: TestPage "POM FindDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_FindDlg(var P: TestPage "POM FindDlg") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_FindDlg(var P: TestPage "POM FindDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_FindDlg(var P: TestPage "POM FindDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_FindDlg(var P: TestPage "POM FindDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_FindDlg(var P: TestPage "POM FindDlg") begin P.Close(); end;
    [TryFunction] local procedure TNext_FindDlg(var P: TestPage "POM FindDlg") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_FindDlg(var P: TestPage "POM FindDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_FindDlg(var P: TestPage "POM FindDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_FindDlg(var P: TestPage "POM FindDlg") begin P.OpenView(); end;
    local procedure R_FindDlg(var P: TestPage "POM FindDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_FindDlg(P) then E('pe'); if not Tcap_FindDlg(P) then E('cap'); if not Tno_FindDlg(P) then E('no'); if not Tname_FindDlg(P) then E('name'); if not TnoteV_FindDlg(P) then E('noteV'); if not TnameE_FindDlg(P) then E('nameE'); S('find', Cnt.GetFind()); 
    end;
    local procedure W_FindDlg(var P: TestPage "POM FindDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_FindDlg(P) then E('set') else S('set', 'ok'); if not TClose_FindDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_FindDlg(var Pg: Page "POM FindDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_FindDlg(var Pg: Page "POM FindDlg") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_FindDlg(var P: TestPage "POM FindDlg")
    begin
        S('h', 'HM'); R_FindDlg(P); if not TSet_FindDlg(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_FindDlg(var P: TestPage "POM FindDlg")
    begin
        S('h', 'HP'); R_FindDlg(P); if not TSet_FindDlg(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_FindDlg(var L: TestPage "POM Launch") begin L.AN_FindDlg.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_FindDlg(var L: TestPage "POM Launch") begin L.AL_FindDlg.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_FindDlg(var L: TestPage "POM Launch") begin L.AV_FindDlg.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_FindDlg(var L: TestPage "POM Launch") begin L.AC_FindDlg.Invoke(); end;
    [TryFunction] local procedure Tpe_FindNav(var P: TestPage "POM FindNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_FindNav(var P: TestPage "POM FindNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_FindNav(var P: TestPage "POM FindNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_FindNav(var P: TestPage "POM FindNav") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_FindNav(var P: TestPage "POM FindNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_FindNav(var P: TestPage "POM FindNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_FindNav(var P: TestPage "POM FindNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_FindNav(var P: TestPage "POM FindNav") begin P.Close(); end;
    [TryFunction] local procedure TNext_FindNav(var P: TestPage "POM FindNav") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_FindNav(var P: TestPage "POM FindNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_FindNav(var P: TestPage "POM FindNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_FindNav(var P: TestPage "POM FindNav") begin P.OpenView(); end;
    local procedure R_FindNav(var P: TestPage "POM FindNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_FindNav(P) then E('pe'); if not Tcap_FindNav(P) then E('cap'); if not Tno_FindNav(P) then E('no'); if not Tname_FindNav(P) then E('name'); if not TnoteV_FindNav(P) then E('noteV'); if not TnameE_FindNav(P) then E('nameE'); S('find', Cnt.GetFind()); 
    end;
    local procedure W_FindNav(var P: TestPage "POM FindNav")
    var Row: Record "POM Row";
    begin
        if not TSet_FindNav(P) then E('set') else S('set', 'ok'); if not TClose_FindNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_FindNav(var Pg: Page "POM FindNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_FindNav(var Pg: Page "POM FindNav") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_FindNav(var P: TestPage "POM FindNav")
    begin
        S('h', 'HM'); R_FindNav(P); if not TSet_FindNav(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_FindNav(var P: TestPage "POM FindNav")
    begin
        S('h', 'HP'); R_FindNav(P); if not TSet_FindNav(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure TryAct_AN_FindNav(var L: TestPage "POM Launch") begin L.AN_FindNav.Invoke(); end;
    [TryFunction] local procedure TryAct_AL_FindNav(var L: TestPage "POM Launch") begin L.AL_FindNav.Invoke(); end;
    [TryFunction] local procedure TryAct_AV_FindNav(var L: TestPage "POM Launch") begin L.AV_FindNav.Invoke(); end;
    [TryFunction] local procedure TryAct_AC_FindNav(var L: TestPage "POM Launch") begin L.AC_FindNav.Invoke(); end;
    [TryFunction] local procedure Tpe_DcfDlg(var P: TestPage "POM DcfDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DcfDlg(var P: TestPage "POM DcfDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DcfDlg(var P: TestPage "POM DcfDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DcfDlg(var P: TestPage "POM DcfDlg") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DcfDlg(var P: TestPage "POM DcfDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DcfDlg(var P: TestPage "POM DcfDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DcfDlg(var P: TestPage "POM DcfDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DcfDlg(var P: TestPage "POM DcfDlg") begin P.Close(); end;
    [TryFunction] local procedure TNext_DcfDlg(var P: TestPage "POM DcfDlg") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DcfDlg(var P: TestPage "POM DcfDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DcfDlg(var P: TestPage "POM DcfDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DcfDlg(var P: TestPage "POM DcfDlg") begin P.OpenView(); end;
    local procedure R_DcfDlg(var P: TestPage "POM DcfDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DcfDlg(P) then E('pe'); if not Tcap_DcfDlg(P) then E('cap'); if not Tno_DcfDlg(P) then E('no'); if not Tname_DcfDlg(P) then E('name'); if not TnoteV_DcfDlg(P) then E('noteV'); if not TnameE_DcfDlg(P) then E('nameE'); 
    end;
    local procedure W_DcfDlg(var P: TestPage "POM DcfDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_DcfDlg(P) then E('set') else S('set', 'ok'); if not TClose_DcfDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DcfDlg(var Pg: Page "POM DcfDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DcfDlg(var Pg: Page "POM DcfDlg") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DcfDlg(var P: TestPage "POM DcfDlg")
    begin
        S('h', 'HM'); R_DcfDlg(P); if not TSet_DcfDlg(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DcfDlg(var P: TestPage "POM DcfDlg")
    begin
        S('h', 'HP'); R_DcfDlg(P); if not TSet_DcfDlg(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure Tpe_DcfNav(var P: TestPage "POM DcfNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DcfNav(var P: TestPage "POM DcfNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DcfNav(var P: TestPage "POM DcfNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DcfNav(var P: TestPage "POM DcfNav") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DcfNav(var P: TestPage "POM DcfNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DcfNav(var P: TestPage "POM DcfNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DcfNav(var P: TestPage "POM DcfNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DcfNav(var P: TestPage "POM DcfNav") begin P.Close(); end;
    [TryFunction] local procedure TNext_DcfNav(var P: TestPage "POM DcfNav") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DcfNav(var P: TestPage "POM DcfNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DcfNav(var P: TestPage "POM DcfNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DcfNav(var P: TestPage "POM DcfNav") begin P.OpenView(); end;
    local procedure R_DcfNav(var P: TestPage "POM DcfNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DcfNav(P) then E('pe'); if not Tcap_DcfNav(P) then E('cap'); if not Tno_DcfNav(P) then E('no'); if not Tname_DcfNav(P) then E('name'); if not TnoteV_DcfNav(P) then E('noteV'); if not TnameE_DcfNav(P) then E('nameE'); 
    end;
    local procedure W_DcfNav(var P: TestPage "POM DcfNav")
    var Row: Record "POM Row";
    begin
        if not TSet_DcfNav(P) then E('set') else S('set', 'ok'); if not TClose_DcfNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DcfNav(var Pg: Page "POM DcfNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DcfNav(var Pg: Page "POM DcfNav") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DcfNav(var P: TestPage "POM DcfNav")
    begin
        S('h', 'HM'); R_DcfNav(P); if not TSet_DcfNav(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DcfNav(var P: TestPage "POM DcfNav")
    begin
        S('h', 'HP'); R_DcfNav(P); if not TSet_DcfNav(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure Tpe_DceDlg(var P: TestPage "POM DceDlg") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DceDlg(var P: TestPage "POM DceDlg") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DceDlg(var P: TestPage "POM DceDlg") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DceDlg(var P: TestPage "POM DceDlg") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DceDlg(var P: TestPage "POM DceDlg") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DceDlg(var P: TestPage "POM DceDlg") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DceDlg(var P: TestPage "POM DceDlg") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DceDlg(var P: TestPage "POM DceDlg") begin P.Close(); end;
    [TryFunction] local procedure TNext_DceDlg(var P: TestPage "POM DceDlg") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DceDlg(var P: TestPage "POM DceDlg") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DceDlg(var P: TestPage "POM DceDlg") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DceDlg(var P: TestPage "POM DceDlg") begin P.OpenView(); end;
    local procedure R_DceDlg(var P: TestPage "POM DceDlg")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DceDlg(P) then E('pe'); if not Tcap_DceDlg(P) then E('cap'); if not Tno_DceDlg(P) then E('no'); if not Tname_DceDlg(P) then E('name'); if not TnoteV_DceDlg(P) then E('noteV'); if not TnameE_DceDlg(P) then E('nameE'); 
    end;
    local procedure W_DceDlg(var P: TestPage "POM DceDlg")
    var Row: Record "POM Row";
    begin
        if not TSet_DceDlg(P) then E('set') else S('set', 'ok'); if not TClose_DceDlg(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DceDlg(var Pg: Page "POM DceDlg") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DceDlg(var Pg: Page "POM DceDlg") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DceDlg(var P: TestPage "POM DceDlg")
    begin
        S('h', 'HM'); R_DceDlg(P); if not TSet_DceDlg(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DceDlg(var P: TestPage "POM DceDlg")
    begin
        S('h', 'HP'); R_DceDlg(P); if not TSet_DceDlg(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure Tpe_DceNav(var P: TestPage "POM DceNav") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DceNav(var P: TestPage "POM DceNav") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DceNav(var P: TestPage "POM DceNav") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DceNav(var P: TestPage "POM DceNav") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DceNav(var P: TestPage "POM DceNav") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DceNav(var P: TestPage "POM DceNav") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DceNav(var P: TestPage "POM DceNav") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DceNav(var P: TestPage "POM DceNav") begin P.Close(); end;
    [TryFunction] local procedure TNext_DceNav(var P: TestPage "POM DceNav") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DceNav(var P: TestPage "POM DceNav") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DceNav(var P: TestPage "POM DceNav") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DceNav(var P: TestPage "POM DceNav") begin P.OpenView(); end;
    local procedure R_DceNav(var P: TestPage "POM DceNav")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DceNav(P) then E('pe'); if not Tcap_DceNav(P) then E('cap'); if not Tno_DceNav(P) then E('no'); if not Tname_DceNav(P) then E('name'); if not TnoteV_DceNav(P) then E('noteV'); if not TnameE_DceNav(P) then E('nameE'); 
    end;
    local procedure W_DceNav(var P: TestPage "POM DceNav")
    var Row: Record "POM Row";
    begin
        if not TSet_DceNav(P) then E('set') else S('set', 'ok'); if not TClose_DceNav(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DceNav(var Pg: Page "POM DceNav") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DceNav(var Pg: Page "POM DceNav") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DceNav(var P: TestPage "POM DceNav")
    begin
        S('h', 'HM'); R_DceNav(P); if not TSet_DceNav(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DceNav(var P: TestPage "POM DceNav")
    begin
        S('h', 'HP'); R_DceNav(P); if not TSet_DceNav(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure Tpe_DcfNoCap(var P: TestPage "POM DcfNoCap") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DcfNoCap(var P: TestPage "POM DcfNoCap") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DcfNoCap(var P: TestPage "POM DcfNoCap") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DcfNoCap(var P: TestPage "POM DcfNoCap") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DcfNoCap(var P: TestPage "POM DcfNoCap") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DcfNoCap(var P: TestPage "POM DcfNoCap") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DcfNoCap(var P: TestPage "POM DcfNoCap") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DcfNoCap(var P: TestPage "POM DcfNoCap") begin P.Close(); end;
    [TryFunction] local procedure TNext_DcfNoCap(var P: TestPage "POM DcfNoCap") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DcfNoCap(var P: TestPage "POM DcfNoCap") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DcfNoCap(var P: TestPage "POM DcfNoCap") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DcfNoCap(var P: TestPage "POM DcfNoCap") begin P.OpenView(); end;
    local procedure R_DcfNoCap(var P: TestPage "POM DcfNoCap")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DcfNoCap(P) then E('pe'); if not Tcap_DcfNoCap(P) then E('cap'); if not Tno_DcfNoCap(P) then E('no'); if not Tname_DcfNoCap(P) then E('name'); if not TnoteV_DcfNoCap(P) then E('noteV'); if not TnameE_DcfNoCap(P) then E('nameE'); 
    end;
    local procedure W_DcfNoCap(var P: TestPage "POM DcfNoCap")
    var Row: Record "POM Row";
    begin
        if not TSet_DcfNoCap(P) then E('set') else S('set', 'ok'); if not TClose_DcfNoCap(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DcfNoCap(var Pg: Page "POM DcfNoCap") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DcfNoCap(var Pg: Page "POM DcfNoCap") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DcfNoCap(var P: TestPage "POM DcfNoCap")
    begin
        S('h', 'HM'); R_DcfNoCap(P); if not TSet_DcfNoCap(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DcfNoCap(var P: TestPage "POM DcfNoCap")
    begin
        S('h', 'HP'); R_DcfNoCap(P); if not TSet_DcfNoCap(P) then E('set') else S('set', 'ok');
    end;
    [TryFunction] local procedure Tpe_DceNoCap(var P: TestPage "POM DceNoCap") begin S('pe', P.Editable()); end;
    [TryFunction] local procedure Tcap_DceNoCap(var P: TestPage "POM DceNoCap") begin S('cap', P.Caption()); end;
    [TryFunction] local procedure Tno_DceNoCap(var P: TestPage "POM DceNoCap") begin S('no', P."No.".Value()); end;
    [TryFunction] local procedure Tname_DceNoCap(var P: TestPage "POM DceNoCap") begin S('name', P.NameF.Value()); end;
    [TryFunction] local procedure TnoteV_DceNoCap(var P: TestPage "POM DceNoCap") begin S('note', P.NoteF.Value()); end;
    [TryFunction] local procedure TnameE_DceNoCap(var P: TestPage "POM DceNoCap") begin S('nameE', P.NameF.Editable()); end;
    [TryFunction] local procedure TSet_DceNoCap(var P: TestPage "POM DceNoCap") begin P.NameF.SetValue('Typed'); end;
    [TryFunction] local procedure TClose_DceNoCap(var P: TestPage "POM DceNoCap") begin P.Close(); end;
    [TryFunction] local procedure TNext_DceNoCap(var P: TestPage "POM DceNoCap") begin S('next', P.Next()); end;
    [TryFunction] local procedure TOpenNew_DceNoCap(var P: TestPage "POM DceNoCap") begin P.OpenNew(); end;
    [TryFunction] local procedure TOpenEdit_DceNoCap(var P: TestPage "POM DceNoCap") begin P.OpenEdit(); end;
    [TryFunction] local procedure TOpenView_DceNoCap(var P: TestPage "POM DceNoCap") begin P.OpenView(); end;
    local procedure R_DceNoCap(var P: TestPage "POM DceNoCap")
    begin
        S('last', GetLastErrorText()); S('n0', Cnt.Get()); if not Tpe_DceNoCap(P) then E('pe'); if not Tcap_DceNoCap(P) then E('cap'); if not Tno_DceNoCap(P) then E('no'); if not Tname_DceNoCap(P) then E('name'); if not TnoteV_DceNoCap(P) then E('noteV'); if not TnameE_DceNoCap(P) then E('nameE'); 
    end;
    local procedure W_DceNoCap(var P: TestPage "POM DceNoCap")
    var Row: Record "POM Row";
    begin
        if not TSet_DceNoCap(P) then E('set') else S('set', 'ok'); if not TClose_DceNoCap(P) then E('close');
        S('rows', Row.Count()); if Row.Get('R1') then S('r1', Row.Name); if Row.Get('') then S('blank', Row.Name);
    end;
    [TryFunction] local procedure TryRun_DceNoCap(var Pg: Page "POM DceNoCap") begin Pg.Run(); end;
    [TryFunction] local procedure TryModal_DceNoCap(var Pg: Page "POM DceNoCap") begin Pg.RunModal(); end;
    [ModalPageHandler] procedure HM_DceNoCap(var P: TestPage "POM DceNoCap")
    begin
        S('h', 'HM'); R_DceNoCap(P); if not TSet_DceNoCap(P) then E('set') else S('set', 'ok');
    end;
    [PageHandler] procedure HP_DceNoCap(var P: TestPage "POM DceNoCap")
    begin
        S('h', 'HP'); R_DceNoCap(P); if not TSet_DceNoCap(P) then E('set') else S('set', 'ok');
    end;
    local procedure Nx_DcfDlg(var P: TestPage "POM DcfDlg")
    begin
        if not TNext_DcfDlg(P) then E('next'); if not Tcap_DcfDlg(P) then E('cap2'); if not Tno_DcfDlg(P) then E('no2');
    end;
    local procedure Nx_DcfNav(var P: TestPage "POM DcfNav")
    begin
        if not TNext_DcfNav(P) then E('next'); if not Tcap_DcfNav(P) then E('cap2'); if not Tno_DcfNav(P) then E('no2');
    end;
    local procedure Nx_DceDlg(var P: TestPage "POM DceDlg")
    begin
        if not TNext_DceDlg(P) then E('next'); if not Tcap_DceDlg(P) then E('cap2'); if not Tno_DceDlg(P) then E('no2');
    end;
    local procedure Nx_DceNav(var P: TestPage "POM DceNav")
    begin
        if not TNext_DceNav(P) then E('next'); if not Tcap_DceNav(P) then E('cap2'); if not Tno_DceNav(P) then E('no2');
    end;
    local procedure Nx_DcfNoCap(var P: TestPage "POM DcfNoCap")
    begin
        if not TNext_DcfNoCap(P) then E('next'); if not Tcap_DcfNoCap(P) then E('cap2'); if not Tno_DcfNoCap(P) then E('no2');
    end;
    local procedure Nx_DceNoCap(var P: TestPage "POM DceNoCap")
    begin
        if not TNext_DceNoCap(P) then E('next'); if not Tcap_DceNoCap(P) then E('cap2'); if not Tno_DceNoCap(P) then E('no2');
    end;
}
codeunit 50102 "POM Subs"
{
    [EventSubscriber(ObjectType::Page, Page::"POM DlgErrS", 'OnNewRecordEvent', '', false, false)]
    local procedure SubDlgErrS(var Rec: Record "POM Row"; BelowxRec: Boolean; var xRec: Record "POM Row") var Other: Record "POM Row"; Zero: Integer; begin Error('boom'); end;
    [EventSubscriber(ObjectType::Page, Page::"POM DlgTfS", 'OnNewRecordEvent', '', false, false)]
    local procedure SubDlgTfS(var Rec: Record "POM Row"; BelowxRec: Boolean; var xRec: Record "POM Row") var Other: Record "POM Row"; Zero: Integer; begin Rec.TestField(Name); end;
    [EventSubscriber(ObjectType::Page, Page::"POM DlgGetS", 'OnNewRecordEvent', '', false, false)]
    local procedure SubDlgGetS(var Rec: Record "POM Row"; BelowxRec: Boolean; var xRec: Record "POM Row") var Other: Record "POM Row"; Zero: Integer; begin Other.Get('NOPE'); end;
    [EventSubscriber(ObjectType::Page, Page::"POM DlgDivS", 'OnNewRecordEvent', '', false, false)]
    local procedure SubDlgDivS(var Rec: Record "POM Row"; BelowxRec: Boolean; var xRec: Record "POM Row") var Other: Record "POM Row"; Zero: Integer; begin Zero := 0; Zero := 1 div Zero; end;
    [EventSubscriber(ObjectType::Page, Page::"POM NavErrS", 'OnNewRecordEvent', '', false, false)]
    local procedure SubNavErrS(var Rec: Record "POM Row"; BelowxRec: Boolean; var xRec: Record "POM Row") var Other: Record "POM Row"; Zero: Integer; begin Error('boom'); end;
    [EventSubscriber(ObjectType::Page, Page::"POM NavTfS", 'OnNewRecordEvent', '', false, false)]
    local procedure SubNavTfS(var Rec: Record "POM Row"; BelowxRec: Boolean; var xRec: Record "POM Row") var Other: Record "POM Row"; Zero: Integer; begin Rec.TestField(Name); end;
    [EventSubscriber(ObjectType::Page, Page::"POM NavGetS", 'OnNewRecordEvent', '', false, false)]
    local procedure SubNavGetS(var Rec: Record "POM Row"; BelowxRec: Boolean; var xRec: Record "POM Row") var Other: Record "POM Row"; Zero: Integer; begin Other.Get('NOPE'); end;
    [EventSubscriber(ObjectType::Page, Page::"POM NavDivS", 'OnNewRecordEvent', '', false, false)]
    local procedure SubNavDivS(var Rec: Record "POM Row"; BelowxRec: Boolean; var xRec: Record "POM Row") var Other: Record "POM Row"; Zero: Integer; begin Zero := 0; Zero := 1 div Zero; end;
}
