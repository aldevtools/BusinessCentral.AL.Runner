table 69240 "NB Row" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { } } }
codeunit 69241 "NB Trace"
{
    SingleInstance = true;
    procedure Reset(AllowCloseValue: Boolean) begin Trace := ''; AllowClose := AllowCloseValue; end;
    procedure Add(Source: Text; CloseAction: Action) begin if Trace <> '' then Trace += '|'; Trace += Source + ':' + Format(CloseAction, 0, 9); end;
    procedure GetTrace(): Text begin exit(Trace); end;
    procedure IsCloseAllowed(): Boolean begin exit(AllowClose); end;
    var Trace: Text; AllowClose: Boolean;
}
page 69242 "NB Part" { PageType = ListPart; SourceTable = "NB Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Trace"; begin T.Add('Part', CloseAction); exit(T.IsCloseAllowed()); end; }
page 69243 "NB Part Plain" { PageType = ListPart; SourceTable = "NB Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } } }
page 69244 "NB Card Part" { PageType = CardPart; SourceTable = "NB Row"; layout { area(Content) { field(No; Rec."No.") { ApplicationArea = All; } } } }

page 69250 "NB Worksheet" { PageType = Worksheet; 
    layout { area(Content) { part(Lines; "NB Part") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed()); end; }

page 69251 "NB Card" { PageType = Card; 
    layout { area(Content) { part(Lines; "NB Part") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed()); end; }

page 69252 "NB List" { PageType = List; 
    layout { area(Content) { part(Lines; "NB Part") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed()); end; }

page 69253 "NB Document" { PageType = Document; SourceTable = "NB Row"; 
    layout { area(Content) { group(G) { field(No; Rec."No.") { ApplicationArea = All; } } part(Lines; "NB Part Plain") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed()); end; }

page 69254 "NB ListPlus" { PageType = ListPlus; 
    layout { area(Content) { part(Lines; "NB Part") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed()); end; }

page 69255 "NB Navigate" { PageType = NavigatePage; 
    layout { area(Content) { part(Lines; "NB Part") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed()); end; }

page 69256 "NB Two Parts" { PageType = Card; 
    layout { area(Content) { part(Lines; "NB Part") { ApplicationArea = All; } part(Lines2; "NB Part") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed()); end; }

page 69257 "NB Query Error" { PageType = Card; 
    layout { area(Content) { part(Lines; "NB Part") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Trace"; begin T.Add('Page', CloseAction); Error('Query close failure'); end; }

page 69258 "NB Extended" { PageType = Card; 
    layout { area(Content) { part(Lines; "NB Part") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed()); end; }

page 69259 "NB Card Part Host" { PageType = Card; 
    layout { area(Content) { part(Lines; "NB Card Part") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed()); end; }

pageextension 69260 "NB Extended Ext" extends "NB Extended" { trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Trace"; begin T.Add('Ext', CloseAction); end; }


codeunit 69270 "NB Modal 69270"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBWorksheet_Herr')]
    procedure VarNoLookup_Worksheet_HandlerError_Allowed()
    var P: Page "NB Worksheet"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBWorksheet_Herr(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69271 "NB Modal 69271"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBWorksheet_Aerr')]
    procedure VarNoLookup_Worksheet_ActionError_Allowed()
    var P: Page "NB Worksheet"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Page failure;TestWrapped:Dialog;Part:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBWorksheet_Aerr(var Modal: TestPage "NB Worksheet") begin Modal.RaiseErr.Invoke(); end;
}

codeunit 69272 "NB Modal 69272"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBCard_Herr')]
    procedure VarNoLookup_Card_HandlerError_Allowed()
    var P: Page "NB Card"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBCard_Herr(var Modal: TestPage "NB Card") begin Error('Handler failure'); end;
}

codeunit 69273 "NB Modal 69273"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBCard_Aerr')]
    procedure VarNoLookup_Card_ActionError_Allowed()
    var P: Page "NB Card"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Page failure;TestWrapped:Dialog;Part:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBCard_Aerr(var Modal: TestPage "NB Card") begin Modal.RaiseErr.Invoke(); end;
}

codeunit 69274 "NB Modal 69274"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBList_Herr')]
    procedure VarNoLookup_List_HandlerError_Allowed()
    var P: Page "NB List"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBList_Herr(var Modal: TestPage "NB List") begin Error('Handler failure'); end;
}

codeunit 69275 "NB Modal 69275"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBList_Aerr')]
    procedure VarNoLookup_List_ActionError_Allowed()
    var P: Page "NB List"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Page failure;TestWrapped:Dialog;Part:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBList_Aerr(var Modal: TestPage "NB List") begin Modal.RaiseErr.Invoke(); end;
}

codeunit 69276 "NB Modal 69276"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBCard_Herr')]
    procedure VarLookupFalse_Card_HandlerError_Allowed()
    var P: Page "NB Card"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        P.LookupMode(false);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBCard_Herr(var Modal: TestPage "NB Card") begin Error('Handler failure'); end;
}

codeunit 69277 "NB Modal 69277"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBDocument_Herr')]
    procedure VarNoLookup_DocumentPlainPart_HandlerError_Allowed()
    var P: Page "NB Document"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        Row."No." := 'R1'; Row.Insert(); P.SetRecord(Row); asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBDocument_Herr(var Modal: TestPage "NB Document") begin Error('Handler failure'); end;
}

codeunit 69278 "NB Modal 69278"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBDocument_Aerr')]
    procedure VarNoLookup_DocumentPlainPart_ActionError_Allowed()
    var P: Page "NB Document"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        Row."No." := 'R1'; Row.Insert(); P.SetRecord(Row); asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Page failure;TestWrapped:Dialog;Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBDocument_Aerr(var Modal: TestPage "NB Document") begin Modal.RaiseErr.Invoke(); end;
}

codeunit 69279 "NB Modal 69279"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBDocument_Herr')]
    procedure VarLookupFalse_DocumentPlainPart_HandlerError_Allowed()
    var P: Page "NB Document"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        Row."No." := 'R1'; Row.Insert(); P.SetRecord(Row); P.LookupMode(false);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBDocument_Herr(var Modal: TestPage "NB Document") begin Error('Handler failure'); end;
}

codeunit 69280 "NB Modal 69280"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBCard_Herr')]
    procedure LookupTrue_Card_HandlerError_Allowed()
    var P: Page "NB Card"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        P.LookupMode(true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None|Page:LookupCancel' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBCard_Herr(var Modal: TestPage "NB Card") begin Error('Handler failure'); end;
}

codeunit 69281 "NB Modal 69281"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBCard_Herr')]
    procedure StaticId_Card_HandlerError_Allowed()
    var Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        asserterror Page.RunModal(Page::"NB Card");
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None|Page:LookupCancel' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBCard_Herr(var Modal: TestPage "NB Card") begin Error('Handler failure'); end;
}

codeunit 69282 "NB Modal 69282"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBCard_Herr')]
    procedure VarNoLookup_Card_HandlerError_Refused()
    var P: Page "NB Card"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(false);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBCard_Herr(var Modal: TestPage "NB Card") begin Error('Handler failure'); end;
}

codeunit 69283 "NB Modal 69283"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBListPlus_Herr')]
    procedure VarNoLookup_ListPlus_HandlerError_Allowed()
    var P: Page "NB ListPlus"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBListPlus_Herr(var Modal: TestPage "NB ListPlus") begin Error('Handler failure'); end;
}

codeunit 69284 "NB Modal 69284"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBNavigate_Herr')]
    procedure VarNoLookup_NavigatePage_HandlerError_Allowed()
    var P: Page "NB Navigate"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBNavigate_Herr(var Modal: TestPage "NB Navigate") begin Error('Handler failure'); end;
}

codeunit 69285 "NB Modal 69285"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBTwoParts_Herr')]
    procedure VarNoLookup_TwoParts_HandlerError_Allowed()
    var P: Page "NB Two Parts"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None|Part:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBTwoParts_Herr(var Modal: TestPage "NB Two Parts") begin Error('Handler failure'); end;
}

codeunit 69286 "NB Modal 69286"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBQueryError_Herr')]
    procedure VarNoLookup_PageQueryCloseError_HandlerError()
    var P: Page "NB Query Error"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Query close failure;Dialog;Part:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBQueryError_Herr(var Modal: TestPage "NB Query Error") begin Error('Handler failure'); end;
}

codeunit 69287 "NB Modal 69287"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBExtended_Herr')]
    procedure VarNoLookup_ExtendedQueryClose_HandlerError_Allowed()
    var P: Page "NB Extended"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None|Page:OK|Ext:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBExtended_Herr(var Modal: TestPage "NB Extended") begin Error('Handler failure'); end;
}

codeunit 69288 "NB Modal 69288"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_NBCardPartHost_Herr')]
    procedure VarNoLookup_CardPartHost_HandlerError_Allowed()
    var P: Page "NB Card Part Host"; Row: Record "NB Row"; T: Codeunit "NB Trace"; Msg: Text;
    begin
        T.Reset(true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_NBCardPartHost_Herr(var Modal: TestPage "NB Card Part Host") begin Error('Handler failure'); end;
}

codeunit 69289 "NB Multi Trace"
{
    SingleInstance = true;
    procedure Reset(PageOk: Boolean; PartAOk: Boolean; PartBOk: Boolean; PartCOk: Boolean) begin Trace := ''; AllowPage := PageOk; AllowA := PartAOk; AllowB := PartBOk; AllowC := PartCOk; end;
    procedure Add(Source: Text; CloseAction: Action) begin if Trace <> '' then Trace += '|'; Trace += Source + ':' + Format(CloseAction, 0, 9); end;
    procedure GetTrace(): Text begin exit(Trace); end;
    procedure IsCloseAllowed(Source: Text): Boolean begin case Source of 'Page': exit(AllowPage); 'PartA': exit(AllowA); 'PartB': exit(AllowB); else exit(AllowC); end; end;
    var Trace: Text; AllowPage: Boolean; AllowA: Boolean; AllowB: Boolean; AllowC: Boolean;
}
page 69261 "NB Part A" { PageType = ListPart; SourceTable = "NB Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('PartA', CloseAction); exit(T.IsCloseAllowed('PartA')); end; }
page 69262 "NB Part B" { PageType = ListPart; SourceTable = "NB Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('PartB', CloseAction); exit(T.IsCloseAllowed('PartB')); end; }
page 69263 "NB Part C" { PageType = ListPart; SourceTable = "NB Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('PartC', CloseAction); exit(T.IsCloseAllowed('PartC')); end; }
page 69264 "NB Part Ext Base" { PageType = ListPart; SourceTable = "NB Row"; layout { area(Content) { repeater(R) { field(No; Rec."No."){ ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('PartA', CloseAction); exit(T.IsCloseAllowed('PartA')); end; }
pageextension 69265 "NB Part Ext Base Ext" extends "NB Part Ext Base" { trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('PartExt', CloseAction); end; }
page 69266 "NB Doc Two TrigTrig" { PageType = Document; SourceTable = "NB Row"; 
    layout { area(Content) { group(G) { field(No; Rec."No.") { ApplicationArea = All; } } part(L0; "NB Part A") { ApplicationArea = All; } part(L1; "NB Part B") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed('Page')); end; }
page 69267 "NB Doc Two TrigPlain" { PageType = Document; SourceTable = "NB Row"; 
    layout { area(Content) { group(G) { field(No; Rec."No.") { ApplicationArea = All; } } part(L0; "NB Part A") { ApplicationArea = All; } part(L1; "NB Part Plain") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed('Page')); end; }
page 69268 "NB Doc Three TrigTrigTrig" { PageType = Document; SourceTable = "NB Row"; 
    layout { area(Content) { group(G) { field(No; Rec."No.") { ApplicationArea = All; } } part(L0; "NB Part A") { ApplicationArea = All; } part(L1; "NB Part B") { ApplicationArea = All; } part(L2; "NB Part C") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed('Page')); end; }
page 69269 "NB Wksht Three PlainTrigPlain" { PageType = Worksheet; SourceTable = "NB Row"; 
    layout { area(Content) { group(G) { field(No; Rec."No.") { ApplicationArea = All; } } part(L0; "NB Part Plain") { ApplicationArea = All; } part(L1; "NB Part B") { ApplicationArea = All; } part(L2; "NB Part Plain") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed('Page')); end; }
page 69246 "NB Card NoSrc Two TrigTrig" { PageType = Card; 
    layout { area(Content) { part(L0; "NB Part A") { ApplicationArea = All; } part(L1; "NB Part B") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed('Page')); end; }
page 69247 "NB Doc Two CardPart" { PageType = Document; SourceTable = "NB Row"; 
    layout { area(Content) { group(G) { field(No; Rec."No.") { ApplicationArea = All; } } part(L0; "NB Part A") { ApplicationArea = All; } part(L1; "NB Card Part") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed('Page')); end; }
page 69248 "NB Doc Two ExtPart" { PageType = Document; SourceTable = "NB Row"; 
    layout { area(Content) { group(G) { field(No; Rec."No.") { ApplicationArea = All; } } part(L0; "NB Part Ext Base") { ApplicationArea = All; } part(L1; "NB Part B") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed('Page')); end; }

codeunit 69290 "NB Modal 69290"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_69290')]
    procedure TwoParts_TrigTrig_Allowed()
    var P: Page "NB Doc Two TrigTrig"; T: Codeunit "NB Multi Trace"; Msg: Text;
    begin
        T.Reset(true,true,true,true);
        
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;PartB:None|PartA:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_69290(var Modal: TestPage "NB Doc Two TrigTrig") begin Error('Handler failure'); end;
}

codeunit 69291 "NB Modal 69291"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_69291')]
    procedure TwoParts_TrigPlain_ActionError_Allowed()
    var P: Page "NB Doc Two TrigPlain"; T: Codeunit "NB Multi Trace"; Msg: Text;
    begin
        T.Reset(true,true,true,true);
        
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Page failure;TestWrapped:Dialog;PartA:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_69291(var Modal: TestPage "NB Doc Two TrigPlain") begin Modal.RaiseErr.Invoke(); end;
}

codeunit 69292 "NB Modal 69292"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_69292')]
    procedure ThreeParts_TrigTrigTrig_Allowed()
    var P: Page "NB Doc Three TrigTrigTrig"; T: Codeunit "NB Multi Trace"; Msg: Text;
    begin
        T.Reset(true,true,true,true);
        
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;PartC:None|PartB:None|PartA:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_69292(var Modal: TestPage "NB Doc Three TrigTrigTrig") begin Error('Handler failure'); end;
}

codeunit 69293 "NB Modal 69293"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_69293')]
    procedure ThreeParts_PlainTrigPlain_Worksheet_Allowed()
    var P: Page "NB Wksht Three PlainTrigPlain"; T: Codeunit "NB Multi Trace"; Msg: Text;
    begin
        T.Reset(true,true,true,true);
        
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;PartB:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_69293(var Modal: TestPage "NB Wksht Three PlainTrigPlain") begin Error('Handler failure'); end;
}

codeunit 69294 "NB Modal 69294"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_69294')]
    procedure TwoParts_TrigTrig_FirstPartRefuses()
    var P: Page "NB Doc Two TrigTrig"; T: Codeunit "NB Multi Trace"; Msg: Text;
    begin
        T.Reset(true,false,true,true);
        
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;PartB:None|PartA:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_69294(var Modal: TestPage "NB Doc Two TrigTrig") begin Error('Handler failure'); end;
}

codeunit 69295 "NB Modal 69295"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_69295')]
    procedure TwoParts_TrigTrig_LastPartRefuses()
    var P: Page "NB Doc Two TrigTrig"; T: Codeunit "NB Multi Trace"; Msg: Text;
    begin
        T.Reset(true,true,false,true);
        
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;PartB:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_69295(var Modal: TestPage "NB Doc Two TrigTrig") begin Error('Handler failure'); end;
}

codeunit 69296 "NB Modal 69296"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_69296')]
    procedure TwoParts_TrigTrig_PageRefuses()
    var P: Page "NB Doc Two TrigTrig"; T: Codeunit "NB Multi Trace"; Msg: Text;
    begin
        T.Reset(false,true,true,true);
        
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;PartB:None|PartA:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_69296(var Modal: TestPage "NB Doc Two TrigTrig") begin Error('Handler failure'); end;
}

codeunit 69297 "NB Modal 69297"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_69297')]
    procedure ThreeParts_MiddleRefuses()
    var P: Page "NB Doc Three TrigTrigTrig"; T: Codeunit "NB Multi Trace"; Msg: Text;
    begin
        T.Reset(true,true,false,true);
        
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;PartC:None|PartB:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_69297(var Modal: TestPage "NB Doc Three TrigTrigTrig") begin Error('Handler failure'); end;
}

codeunit 69298 "NB Modal 69298"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_69298')]
    procedure NoSourceCard_TwoParts_TrigTrig_Allowed()
    var P: Page "NB Card NoSrc Two TrigTrig"; T: Codeunit "NB Multi Trace"; Msg: Text;
    begin
        T.Reset(true,true,true,true);
        
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;PartB:None|PartA:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_69298(var Modal: TestPage "NB Card NoSrc Two TrigTrig") begin Error('Handler failure'); end;
}

codeunit 69299 "NB Modal 69299"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_69299')]
    procedure TwoParts_ListPartAndCardPart_Allowed()
    var P: Page "NB Doc Two CardPart"; T: Codeunit "NB Multi Trace"; Msg: Text;
    begin
        T.Reset(true,true,true,true);
        
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;PartA:None|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_69299(var Modal: TestPage "NB Doc Two CardPart") begin Error('Handler failure'); end;
}

codeunit 69300 "NB Modal 69300"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_69300')]
    procedure TwoParts_PartExtensionDeclares_Allowed()
    var P: Page "NB Doc Two ExtPart"; T: Codeunit "NB Multi Trace"; Msg: Text;
    begin
        T.Reset(true,true,true,true);
        
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;PartB:None|PartA:None|PartExt:OK|Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_69300(var Modal: TestPage "NB Doc Two ExtPart") begin Error('Handler failure'); end;
}

codeunit 69301 "NB Modal 69301"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H_69301')]
    procedure TwoParts_LookupTrue_Allowed()
    var P: Page "NB Doc Two TrigTrig"; T: Codeunit "NB Multi Trace"; Msg: Text;
    begin
        T.Reset(true,true,true,true);
        P.LookupMode(true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;PartA:None|PartB:None|Page:LookupCancel' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure H_69301(var Modal: TestPage "NB Doc Two TrigTrig") begin Error('Handler failure'); end;
}
