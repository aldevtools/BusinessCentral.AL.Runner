table 51700 "NB PFR Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Open; Boolean) { }
        field(3; "Line Count"; Integer) { FieldClass = FlowField; CalcFormula = count("NB PFR Line" where(Head = field("No."))); }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 51701 "NB PFR Line"
{
    fields { field(1; "No."; Code[10]) { } field(2; Head; Code[10]) { } field(3; Qty; Decimal) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
codeunit 51700 "NB PFR Mode"
{
    SingleInstance = true;
    procedure Start(NewFlag: Boolean; NewGroup: Boolean; NewHostLock: Boolean; NewPartLock: Boolean) begin Flag := NewFlag; GroupFlag := NewGroup; HostLock := NewHostLock; PartLock := NewPartLock; MoveTurns := false; Seen := ''; Steps := ''; end;
    procedure TurnByMove() begin MoveTurns := true; end;
    procedure SetSteps(NewSteps: Text) begin Steps := NewSteps; end;
    procedure GetSteps(): Text begin exit(Steps); end;
    procedure GetFlag(): Boolean begin exit(Flag); end;
    procedure GetGroup(): Boolean begin exit(GroupFlag); end;
    procedure GetHostLock(): Boolean begin exit(HostLock); end;
    procedure GetPartLock(): Boolean begin exit(PartLock); end;
    procedure GetMoveTurns(): Boolean begin exit(MoveTurns); end;
    procedure Put(Value: Text) begin Seen += Value; end;
    procedure Take(): Text begin exit(Seen); end;
    procedure YN(Value: Boolean): Text begin if Value then exit('Y'); exit('N'); end;
    var
        Flag, GroupFlag, HostLock, PartLock, MoveTurns : Boolean;
        Seen, Steps : Text;
}
page 51701 "NB PFR Lines"
{
    PageType = ListPart; SourceTable = "NB PFR Line";
    layout { area(Content) { repeater(Rows) { field(Qty; Rec.Qty) { } field(Free; FreeValue) { } } } }
    trigger OnOpenPage() begin if Mode.GetPartLock() then CurrPage.Editable(false); end;
    var Mode: Codeunit "NB PFR Mode"; FreeValue: Integer;
}
page 51702 "NB PFR Line Card"
{
    PageType = CardPart; SourceTable = "NB PFR Line";
    layout { area(Content) { field(Qty; Rec.Qty) { } field(Free; FreeValue) { } } }
    var FreeValue: Integer;
}
page 51703 "NB PFR Card"
{
    PageType = Card; SourceTable = "NB PFR Head"; 
    layout { area(Content) { field(Turner; TurnerValue) { trigger OnValidate() begin Flag := not Flag; end; }
        part(Plain; "NB PFR Lines") { SubPageLink = Head = field("No."); } part(EdFlag; "NB PFR Lines") { SubPageLink = Head = field("No."); Editable = Flag; } part(EnFlag; "NB PFR Lines") { SubPageLink = Head = field("No."); Enabled = Flag; } group(GEd) { Editable = GroupFlag; part(GEdPlain; "NB PFR Lines") { SubPageLink = Head = field("No."); } } group(GEn) { Enabled = GroupFlag; part(GEnPlain; "NB PFR Lines") { SubPageLink = Head = field("No."); } } group(LEd) { Editable = false; part(LEdEdFlag; "NB PFR Lines") { SubPageLink = Head = field("No."); Editable = Flag; } } group(LEn) { Enabled = false; part(LEnEdFlag; "NB PFR Lines") { SubPageLink = Head = field("No."); Editable = Flag; } } } }
    actions { area(Processing) { action(TurnFlag) { trigger OnAction() begin Flag := not Flag; end; } action(TurnGroup) { trigger OnAction() begin GroupFlag := not GroupFlag; end; } } }
    trigger OnOpenPage() begin Flag := Mode.GetFlag(); GroupFlag := Mode.GetGroup(); if Mode.GetHostLock() then CurrPage.Editable(false); end;
    trigger OnAfterGetRecord() begin if Mode.GetMoveTurns() then Flag := Mode.GetFlag() <> (Rec."No." = 'H2'); end;
    var Mode: Codeunit "NB PFR Mode"; Flag, GroupFlag : Boolean; TurnerValue: Integer;
}
page 51704 "NB PFR Document"
{
    PageType = Document; SourceTable = "NB PFR Head"; 
    layout { area(Content) { field(Turner; TurnerValue) { trigger OnValidate() begin Flag := not Flag; end; }
        part(Plain; "NB PFR Lines") { SubPageLink = Head = field("No."); } part(EdFlag; "NB PFR Lines") { SubPageLink = Head = field("No."); Editable = Flag; } part(EnFlag; "NB PFR Lines") { SubPageLink = Head = field("No."); Enabled = Flag; } group(GEd) { Editable = GroupFlag; part(GEdPlain; "NB PFR Lines") { SubPageLink = Head = field("No."); } } group(GEn) { Enabled = GroupFlag; part(GEnPlain; "NB PFR Lines") { SubPageLink = Head = field("No."); } } group(LEd) { Editable = false; part(LEdEdFlag; "NB PFR Lines") { SubPageLink = Head = field("No."); Editable = Flag; } } group(LEn) { Enabled = false; part(LEnEdFlag; "NB PFR Lines") { SubPageLink = Head = field("No."); Editable = Flag; } } } }
    actions { area(Processing) { action(TurnFlag) { trigger OnAction() begin Flag := not Flag; end; } action(TurnGroup) { trigger OnAction() begin GroupFlag := not GroupFlag; end; } } }
    trigger OnOpenPage() begin Flag := Mode.GetFlag(); GroupFlag := Mode.GetGroup(); if Mode.GetHostLock() then CurrPage.Editable(false); end;
    trigger OnAfterGetRecord() begin if Mode.GetMoveTurns() then Flag := Mode.GetFlag() <> (Rec."No." = 'H2'); end;
    var Mode: Codeunit "NB PFR Mode"; Flag, GroupFlag : Boolean; TurnerValue: Integer;
}
page 51705 "NB PFR NoSource"
{
    PageType = Card; 
    layout { area(Content) { field(Turner; TurnerValue) { trigger OnValidate() begin Flag := not Flag; end; }
        part(Plain; "NB PFR Lines") { } part(EdFlag; "NB PFR Lines") { Editable = Flag; } part(EnFlag; "NB PFR Lines") { Enabled = Flag; } } }
    actions { area(Processing) { action(TurnFlag) { trigger OnAction() begin Flag := not Flag; end; } action(TurnGroup) { trigger OnAction() begin GroupFlag := not GroupFlag; end; } } }
    trigger OnOpenPage() begin Flag := Mode.GetFlag(); GroupFlag := Mode.GetGroup(); if Mode.GetHostLock() then CurrPage.Editable(false); end;
    var Mode: Codeunit "NB PFR Mode"; Flag, GroupFlag : Boolean; TurnerValue: Integer;
}
page 51706 "NB PFR NoSource Off"
{
    PageType = Card; Editable = false; 
    layout { area(Content) { field(Turner; TurnerValue) { trigger OnValidate() begin Flag := not Flag; end; }
        part(Plain; "NB PFR Lines") { } part(EdFlag; "NB PFR Lines") { Editable = Flag; } part(EnFlag; "NB PFR Lines") { Enabled = Flag; } } }
    actions { area(Processing) { action(TurnFlag) { trigger OnAction() begin Flag := not Flag; end; } action(TurnGroup) { trigger OnAction() begin GroupFlag := not GroupFlag; end; } } }
    trigger OnOpenPage() begin Flag := Mode.GetFlag(); GroupFlag := Mode.GetGroup(); if Mode.GetHostLock() then CurrPage.Editable(false); end;
    var Mode: Codeunit "NB PFR Mode"; Flag, GroupFlag : Boolean; TurnerValue: Integer;
}
page 51707 "NB PFR CardPart Host"
{
    PageType = Card; SourceTable = "NB PFR Head"; 
    layout { area(Content) { field(Turner; TurnerValue) { trigger OnValidate() begin Flag := not Flag; end; }
        part(Plain; "NB PFR Line Card") { SubPageLink = Head = field("No."); } part(EdFlag; "NB PFR Line Card") { SubPageLink = Head = field("No."); Editable = Flag; } part(EnFlag; "NB PFR Line Card") { SubPageLink = Head = field("No."); Enabled = Flag; } } }
    actions { area(Processing) { action(TurnFlag) { trigger OnAction() begin Flag := not Flag; end; } action(TurnGroup) { trigger OnAction() begin GroupFlag := not GroupFlag; end; } } }
    trigger OnOpenPage() begin Flag := Mode.GetFlag(); GroupFlag := Mode.GetGroup(); if Mode.GetHostLock() then CurrPage.Editable(false); end;
    trigger OnAfterGetRecord() begin if Mode.GetMoveTurns() then Flag := Mode.GetFlag() <> (Rec."No." = 'H2'); end;
    var Mode: Codeunit "NB PFR Mode"; Flag, GroupFlag : Boolean; TurnerValue: Integer;
}
page 51708 "NB PFR Worksheet"
{
    PageType = Worksheet; SourceTable = "NB PFR Head"; 
    layout { area(Content) { field(Turner; TurnerValue) { trigger OnValidate() begin Flag := not Flag; end; }
        part(Plain; "NB PFR Lines") { SubPageLink = Head = field("No."); } part(EdFlag; "NB PFR Lines") { SubPageLink = Head = field("No."); Editable = Flag; } part(EnFlag; "NB PFR Lines") { SubPageLink = Head = field("No."); Enabled = Flag; } } }
    actions { area(Processing) { action(TurnFlag) { trigger OnAction() begin Flag := not Flag; end; } action(TurnGroup) { trigger OnAction() begin GroupFlag := not GroupFlag; end; } } }
    trigger OnOpenPage() begin Flag := Mode.GetFlag(); GroupFlag := Mode.GetGroup(); if Mode.GetHostLock() then CurrPage.Editable(false); end;
    trigger OnAfterGetRecord() begin if Mode.GetMoveTurns() then Flag := Mode.GetFlag() <> (Rec."No." = 'H2'); end;
    var Mode: Codeunit "NB PFR Mode"; Flag, GroupFlag : Boolean; TurnerValue: Integer;
}
page 51709 "NB PFR View Card"
{
    PageType = Card; SourceTable = "NB PFR Head"; 
    layout { area(Content) { field(OpenF; Rec.Open) { } field(Free; FreeValue) { } field(Hidden; Rec."Line Count") { Visible = false; } field(CountSeen; CountSeenValue) { }
        part(EdFlag; "NB PFR Lines") { SubPageLink = Head = field("No."); Editable = Flag; } part(Plain; "NB PFR Lines") { SubPageLink = Head = field("No."); } } }
    trigger OnOpenPage() begin Mode.Put(Mode.YN(CurrPage.Editable())); Flag := Mode.GetFlag(); end;
    trigger OnAfterGetCurrRecord() begin CountSeenValue := Rec."Line Count"; end;
    var Mode: Codeunit "NB PFR Mode"; Flag: Boolean; FreeValue, CountSeenValue : Integer;
}
page 51710 "NB PFR View Document"
{
    PageType = Document; SourceTable = "NB PFR Head"; 
    layout { area(Content) { field(OpenF; Rec.Open) { } field(Free; FreeValue) { } field(Hidden; Rec."Line Count") { Visible = false; } field(CountSeen; CountSeenValue) { }
        part(EdFlag; "NB PFR Lines") { SubPageLink = Head = field("No."); Editable = Flag; } part(Plain; "NB PFR Lines") { SubPageLink = Head = field("No."); } } }
    trigger OnOpenPage() begin Mode.Put(Mode.YN(CurrPage.Editable())); Flag := Mode.GetFlag(); end;
    trigger OnAfterGetCurrRecord() begin CountSeenValue := Rec."Line Count"; end;
    var Mode: Codeunit "NB PFR Mode"; Flag: Boolean; FreeValue, CountSeenValue : Integer;
}
page 51711 "NB PFR View ListPlus"
{
    PageType = ListPlus; SourceTable = "NB PFR Head"; 
    layout { area(Content) { field(OpenF; Rec.Open) { } field(Free; FreeValue) { } field(Hidden; Rec."Line Count") { Visible = false; } field(CountSeen; CountSeenValue) { }
        part(EdFlag; "NB PFR Lines") { SubPageLink = Head = field("No."); Editable = Flag; } part(Plain; "NB PFR Lines") { SubPageLink = Head = field("No."); } } }
    trigger OnOpenPage() begin Mode.Put(Mode.YN(CurrPage.Editable())); Flag := Mode.GetFlag(); end;
    trigger OnAfterGetCurrRecord() begin CountSeenValue := Rec."Line Count"; end;
    var Mode: Codeunit "NB PFR Mode"; Flag: Boolean; FreeValue, CountSeenValue : Integer;
}
page 51712 "NB PFR Caller"
{
    PageType = Card; SourceTable = "NB PFR Line";
    layout { area(Content) {
        field(DrillCard; Rec.Qty) { DrillDownPageId = "NB PFR View Card"; } field(LookupCard; Rec.Head) { TableRelation = "NB PFR Head"; LookupPageId = "NB PFR View Card"; }
        field(DrillDocument; Rec.Qty) { DrillDownPageId = "NB PFR View Document"; } field(LookupDocument; Rec.Head) { TableRelation = "NB PFR Head"; LookupPageId = "NB PFR View Document"; }
        field(DrillListPlus; Rec.Qty) { DrillDownPageId = "NB PFR View ListPlus"; } field(LookupListPlus; Rec.Head) { TableRelation = "NB PFR Head"; LookupPageId = "NB PFR View ListPlus"; }
    } }
}
