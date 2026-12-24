table 78640 "SP Head" { DataClassification = SystemMetadata; fields { field(1; "No."; Integer) { } } keys { key(PK; "No.") { } } }
table 78641 "SP Line" { DataClassification = SystemMetadata; fields { field(1; "Head No."; Integer) { } field(2; "Line No."; Integer) { } } keys { key(PK; "Head No.", "Line No.") { } } }
codeunit 78642 "SP Trace" { SingleInstance = true; var T: Text;
    procedure Add(S: Text) begin T += S + ';'; end;
    procedure Take() R: Text begin R := T; T := ''; end; }
page 78643 "SP Part" { PageType = ListPart; layout { area(Content) { field(V; G) { ApplicationArea = All; } } }
    var G: Text; Trace: Codeunit "SP Trace";
    trigger OnAfterGetCurrRecord() begin Trace.Add('list'); end; }
page 78644 "SP Card Part" { PageType = CardPart; layout { area(Content) { field(V; G) { ApplicationArea = All; } } }
    var G: Text; Trace: Codeunit "SP Trace";
    trigger OnAfterGetCurrRecord() begin Trace.Add('card'); end; }
page 78645 "SP Lines" { PageType = ListPart; SourceTable = "SP Line";
    layout { area(Content) { repeater(R) { field("Line No."; Rec."Line No.") { ApplicationArea = All; } } } } }
page 78650 "SP Doc" { PageType = Document; SourceTable = "SP Head"; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "SP Part") { ApplicationArea = All; } part(CP; "SP Card Part") { ApplicationArea = All; } } } }
page 78651 "SP Card" { PageType = Card; SourceTable = "SP Head"; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "SP Part") { ApplicationArea = All; } } } }
page 78652 "SP Plus" { PageType = ListPlus; SourceTable = "SP Head"; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "SP Part") { ApplicationArea = All; } } } }
page 78653 "SP List" { PageType = List; SourceTable = "SP Head"; layout { area(Content) { repeater(R) { field("No."; Rec."No.") { ApplicationArea = All; } } part(Lines; "SP Part") { ApplicationArea = All; } } } }
page 78654 "SP Mixed" { PageType = Document; SourceTable = "SP Head"; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Linked; "SP Lines") { ApplicationArea = All; SubPageLink = "Head No." = field("No."); } part(Lines; "SP Part") { ApplicationArea = All; } } } }
page 78682 "SP Bare Part" { PageType = ListPart; layout { area(Content) { field(V; G) { ApplicationArea = All; } } }
    var G: Text; }
page 78683 "SP Caption Part" { PageType = ListPart; layout { area(Content) { field(V; G) { ApplicationArea = All; CaptionClass = Cap(); } } }
    var G: Text; Trace: Codeunit "SP Trace";
    local procedure Cap(): Text begin Trace.Add('cap'); exit(''); end; }
page 78684 "SP Heard Part" { PageType = ListPart; layout { area(Content) { field(V; G) { ApplicationArea = All; } } }
    var G: Text; }
codeunit 78685 "SP Listener" {
    [EventSubscriber(ObjectType::Page, Page::"SP Heard Part", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure Heard() var Trace: Codeunit "SP Trace"; begin Trace.Add('heard'); end; }
page 78689 "SP Doc Bare" { PageType = Document; SourceTable = "SP Head"; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "SP Bare Part") { ApplicationArea = All; } } } }
page 78690 "SP Doc Caption" { PageType = Document; SourceTable = "SP Head"; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "SP Caption Part") { ApplicationArea = All; } } } }
page 78691 "SP Doc Heard" { PageType = Document; SourceTable = "SP Head"; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "SP Heard Part") { ApplicationArea = All; } } } }
page 78692 "SP Plus Mark" { PageType = ListPlus; SourceTable = "SP Head"; layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } part(Lines; "SP Part") { ApplicationArea = All; } } }
    actions { area(Processing) { action(Mark) { ApplicationArea = All; trigger OnAction() begin end; } } } }
