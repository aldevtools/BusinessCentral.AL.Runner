page 78660 "SPM Part" { PageType = ListPart; layout { area(Content) { field(V; G) { ApplicationArea = All; } } }
    var G: Text; Trace: Codeunit "SP Trace";
    trigger OnAfterGetRecord() begin Trace.Add('agr'); end;
    trigger OnAfterGetCurrRecord() begin Trace.Add('agcr'); end; }
page 78661 "SPM Doc" { PageType = Document; SourceTable = "SP Head"; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "SPM Part") { ApplicationArea = All; } } } }
page 78662 "SPM Card" { PageType = Card; SourceTable = "SP Head"; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "SPM Part") { ApplicationArea = All; } } } }
page 78663 "SPM Plus" { PageType = ListPlus; SourceTable = "SP Head"; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "SPM Part") { ApplicationArea = All; } } } }
page 78664 "SPM List" { PageType = List; SourceTable = "SP Head"; layout { area(Content) { repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } } part(Lines; "SPM Part") { ApplicationArea = All; } } } }
page 78665 "SPM Sheet" { PageType = Worksheet; SourceTable = "SP Head"; layout { area(Content) { repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } } part(Lines; "SPM Part") { ApplicationArea = All; } } } }
page 78666 "SPM Nav" { PageType = NavigatePage; SourceTable = "SP Head"; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "SPM Part") { ApplicationArea = All; } } } }
page 78667 "SPM Dlg" { PageType = StandardDialog; SourceTable = "SP Head"; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "SPM Part") { ApplicationArea = All; } } } }
page 78668 "SPM NoType" { SourceTable = "SP Head"; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "SPM Part") { ApplicationArea = All; } } } }
