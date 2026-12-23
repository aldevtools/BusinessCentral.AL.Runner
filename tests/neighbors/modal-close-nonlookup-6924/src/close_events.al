// Neighbors of the walk "a modal page left open by a handler that raised an error is closed by asking its elements in a fixed order:
// the parts last declared first, the host last; per element its OnQueryClosePage, its extension's, then the subscribers of
// OnQueryClosePageEvent; the same order for OnClosePage and OnClosePageEvent" (assumption modal-handler-error-close-outside-lookup;
// corpus branch p1219-modal-parts-events, files ModalCloseEvents*.al, no pull request yet). Served: a Card over no table, its
// ListParts, in every run form; a List over a table, its parts, in the run forms of its cells. Every other shape keeps main's answer.
table 69500 "NB CE Row" { fields { field(1; "No."; Code[10]) { } } keys { key(PK; "No.") { } } }
codeunit 69501 "NB CE Trace"
{
    SingleInstance = true;
    procedure Reset(RefuseElement: Text) begin Trace := ''; Refuse := RefuseElement; end;
    procedure Add(Entry: Text) begin if Trace <> '' then Trace += '|'; Trace += Entry; end;
    procedure Query(Name: Text; CloseAction: Action): Boolean begin Add(Name + '.q(' + Format(CloseAction, 0, 9) + ')'); exit(Refuse <> Name + '.t'); end;
    procedure QueryEvent(Name: Text; var AllowClose: Boolean) begin Add(Name + '.qe(' + Format(AllowClose) + ')'); if Refuse = Name + '.s' then AllowClose := false; end;
    procedure GetTrace(): Text begin exit(Trace); end;
    var Trace: Text; Refuse: Text;
}

page 69501 "NB CE C1" { PageType = ListPart; SourceTable = "NB CE Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('P1', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('P1.c'); end; }

page 69502 "NB CE C2" { PageType = ListPart; SourceTable = "NB CE Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('P2', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('P2.c'); end; }

page 69503 "NB CE E2" { PageType = ListPart; SourceTable = "NB CE Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('P2', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('P2.c'); end; }

pageextension 69504 "NB CE E2 Ext" extends "NB CE E2" {
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin T.Add('P2.xq(' + Format(CloseAction, 0, 9) + ')'); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('P2.xc'); end; }

page 69505 "NB CE N1" { PageType = ListPart; SourceTable = "NB CE Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('P1', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('P1.c'); end; }

page 69506 "NB CE N2" { PageType = ListPart; SourceTable = "NB CE Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('P2', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('P2.c'); end; }

page 69507 "NB CE B1" { PageType = ListPart; SourceTable = "NB CE Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('P1', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('P1.c'); end; }

page 69508 "NB CE B2" { PageType = ListPart; SourceTable = "NB CE Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('P2', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('P2.c'); end; }

page 69509 "NB CE T2" { PageType = ListPart; SourceTable = "NB CE Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('P2', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('P2.c'); end; }

page 69510 "NB CE O1" { PageType = ListPart; SourceTable = "NB CE Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('P1.c'); end; }

page 69511 "NB CE H Card C" { PageType = Card; layout { area(Content) { part(L1; "NB CE C1") { ApplicationArea = All; } part(L2; "NB CE C2") { ApplicationArea = All; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('H', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('H.c'); end; }

page 69512 "NB CE H Card E" { PageType = Card; layout { area(Content) { part(L1; "NB CE N1") { ApplicationArea = All; } part(L2; "NB CE E2") { ApplicationArea = All; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('H', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('H.c'); end; }

page 69513 "NB CE H Card B" { PageType = Card; layout { area(Content) { part(L1; "NB CE B1") { ApplicationArea = All; } part(L2; "NB CE B2") { ApplicationArea = All; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('H', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('H.c'); end; }

page 69514 "NB CE H List C" { PageType = List; SourceTable = "NB CE Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } part(L1; "NB CE C1") { ApplicationArea = All; } part(L2; "NB CE C2") { ApplicationArea = All; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('H', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('H.c'); end; }

page 69515 "NB CE H List N" { PageType = List; SourceTable = "NB CE Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } part(L1; "NB CE N1") { ApplicationArea = All; } part(L2; "NB CE N2") { ApplicationArea = All; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('H', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('H.c'); end; }

page 69516 "NB CE H Card None" { PageType = Card; layout { area(Content) { } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('H', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('H.c'); end; }

page 69517 "NB CE H Card None Sub" { PageType = Card; layout { area(Content) { } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('H', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('H.c'); end; }

page 69518 "NB CE H Card Src C" { PageType = Card; SourceTable = "NB CE Row"; layout { area(Content) { part(L1; "NB CE C1") { ApplicationArea = All; } part(L2; "NB CE C2") { ApplicationArea = All; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('H', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('H.c'); end; }

page 69519 "NB CE H Doc C" { PageType = Document; SourceTable = "NB CE Row"; layout { area(Content) { part(L1; "NB CE C1") { ApplicationArea = All; } part(L2; "NB CE C2") { ApplicationArea = All; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('H', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('H.c'); end; }

page 69520 "NB CE H WS C" { PageType = Worksheet; layout { area(Content) { part(L1; "NB CE C1") { ApplicationArea = All; } part(L2; "NB CE C2") { ApplicationArea = All; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('H', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('H.c'); end; }

page 69521 "NB CE H Card T" { PageType = Card; layout { area(Content) { part(L1; "NB CE N1") { ApplicationArea = All; } part(L2; "NB CE T2") { ApplicationArea = All; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('H', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('H.c'); end; }

page 69522 "NB CE H Card I" { PageType = Card; layout { area(Content) { part(L1; "NB CE O1") { ApplicationArea = All; } part(L2; "NB CE C2") { ApplicationArea = All; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('H', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('H.c'); end; }

page 69523 "NB CE H List S" { PageType = List; SourceTable = "NB CE Row"; layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } part(L1; "NB CE N1") { ApplicationArea = All; } part(L2; "NB CE N2") { ApplicationArea = All; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('H', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('H.c'); end; }

codeunit 69599 "NB CE Subs"
{
    EventSubscriberInstance = StaticAutomatic;
    [EventSubscriber(ObjectType::Page, Page::"NB CE C1", 'OnClosePageEvent', '', false, false)]
    local procedure C1Ce(var Rec: Record "NB CE Row") var T: Codeunit "NB CE Trace"; begin T.Add('P1.ce'); end;
    [EventSubscriber(ObjectType::Page, Page::"NB CE C2", 'OnClosePageEvent', '', false, false)]
    local procedure C2Ce(var Rec: Record "NB CE Row") var T: Codeunit "NB CE Trace"; begin T.Add('P2.ce'); end;
    [EventSubscriber(ObjectType::Page, Page::"NB CE B1", 'OnQueryClosePageEvent', '', false, false)]
    local procedure B1Qe(var Rec: Record "NB CE Row"; var AllowClose: Boolean) var T: Codeunit "NB CE Trace"; begin T.QueryEvent('P1', AllowClose); end;
    [EventSubscriber(ObjectType::Page, Page::"NB CE B1", 'OnClosePageEvent', '', false, false)]
    local procedure B1Ce(var Rec: Record "NB CE Row") var T: Codeunit "NB CE Trace"; begin T.Add('P1.ce'); end;
    [EventSubscriber(ObjectType::Page, Page::"NB CE B2", 'OnQueryClosePageEvent', '', false, false)]
    local procedure B2Qe(var Rec: Record "NB CE Row"; var AllowClose: Boolean) var T: Codeunit "NB CE Trace"; begin T.QueryEvent('P2', AllowClose); end;
    [EventSubscriber(ObjectType::Page, Page::"NB CE B2", 'OnClosePageEvent', '', false, false)]
    local procedure B2Ce(var Rec: Record "NB CE Row") var T: Codeunit "NB CE Trace"; begin T.Add('P2.ce'); end;
    [EventSubscriber(ObjectType::Page, Page::"NB CE T2", 'OnClosePageEvent', '', false, false)]
    local procedure T2Ce(var Rec: Record "NB CE Row") var T: Codeunit "NB CE Trace"; begin T.Add('P2.ce'); end;
    [EventSubscriber(ObjectType::Page, Page::"NB CE T2", 'OnClosePageEvent', '', false, false)]
    local procedure T2Ce2(var Rec: Record "NB CE Row") var T: Codeunit "NB CE Trace"; begin T.Add('P2.ce2'); end;
    [EventSubscriber(ObjectType::Page, Page::"NB CE H Card None Sub", 'OnQueryClosePageEvent', '', false, false)]
    local procedure HCardNoneSubQe(var AllowClose: Boolean) var T: Codeunit "NB CE Trace"; begin T.QueryEvent('H', AllowClose); end;
    [EventSubscriber(ObjectType::Page, Page::"NB CE H Card None Sub", 'OnClosePageEvent', '', false, false)]
    local procedure HCardNoneSubCe() var T: Codeunit "NB CE Trace"; begin T.Add('H.ce'); end;
    [EventSubscriber(ObjectType::Page, Page::"NB CE H List S", 'OnQueryClosePageEvent', '', false, false)]
    local procedure HListSQe(var Rec: Record "NB CE Row"; var AllowClose: Boolean) var T: Codeunit "NB CE Trace"; begin T.QueryEvent('H', AllowClose); end;
    [EventSubscriber(ObjectType::Page, Page::"NB CE H List S", 'OnClosePageEvent', '', false, false)]
    local procedure HListSCe(var Rec: Record "NB CE Row") var T: Codeunit "NB CE Trace"; begin T.Add('H.ce'); end;
}

codeunit 69510 "NB CE Test 0"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H0')]
    procedure Served_TwoParts_CloseEventSubscriber_VarPlain()
    var P: Page "NB CE H Card C"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        asserterror P.RunModal();
        if GetLastErrorText() + ';' + T.GetTrace() <> 'Handler failure;P2.q(None)|P1.q(None)|H.q(OK)|P2.c|P2.ce|P1.c|P1.ce|H.c' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H0(var Modal: TestPage "NB CE H Card C") begin Error('Handler failure'); end;
}

codeunit 69511 "NB CE Test 1"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H1')]
    procedure Served_TwoParts_CloseEventSubscriber_LookupTrue()
    var P: Page "NB CE H Card C"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        P.LookupMode(true);
        asserterror P.RunModal();
        if GetLastErrorText() + ';' + T.GetTrace() <> 'Handler failure;P2.q(None)|P1.q(None)|H.q(LookupCancel)|P2.c|P2.ce|P1.c|P1.ce|H.c' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H1(var Modal: TestPage "NB CE H Card C") begin Error('Handler failure'); end;
}

codeunit 69512 "NB CE Test 2"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H2')]
    procedure Served_PartExtension_VarPlain()
    var P: Page "NB CE H Card E"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        asserterror P.RunModal();
        if GetLastErrorText() + ';' + T.GetTrace() <> 'Handler failure;P2.q(None)|P2.xq(None)|P1.q(None)|H.q(OK)|P2.c|P2.xc|P1.c|H.c' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H2(var Modal: TestPage "NB CE H Card E") begin Error('Handler failure'); end;
}

codeunit 69513 "NB CE Test 3"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H3')]
    procedure Served_PartTriggerRefuses_SubscriberStillRuns_VarPlain()
    var P: Page "NB CE H Card B"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('P2.t');
        asserterror P.RunModal();
        if GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace() <> 'The page cannot be closed at this time.;FormCloseNotAllowed;P2.q(None)|P2.qe(Yes)' then Error('got ' + GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H3(var Modal: TestPage "NB CE H Card B") begin Error('Handler failure'); end;
}

codeunit 69514 "NB CE Test 4"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H4')]
    procedure Served_PartSubscriberVetoes_VarPlain()
    var P: Page "NB CE H Card B"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('P2.s');
        asserterror P.RunModal();
        if GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace() <> 'The page cannot be closed at this time.;FormCloseNotAllowed;P2.q(None)|P2.qe(Yes)' then Error('got ' + GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H4(var Modal: TestPage "NB CE H Card B") begin Error('Handler failure'); end;
}

codeunit 69515 "NB CE Test 5"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H5')]
    procedure Served_AllowedClose_QueryAndCloseSubscribers_VarPlain()
    var P: Page "NB CE H Card B"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        asserterror P.RunModal();
        if GetLastErrorText() + ';' + T.GetTrace() <> 'Handler failure;P2.q(None)|P2.qe(Yes)|P1.q(None)|P1.qe(Yes)|H.q(OK)|P2.c|P2.ce|P1.c|P1.ce|H.c' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H5(var Modal: TestPage "NB CE H Card B") begin Error('Handler failure'); end;
}

codeunit 69516 "NB CE Test 6"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H6')]
    procedure Served_ListHost_CloseEventSubscriber_VarPlain()
    var P: Page "NB CE H List C"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        asserterror P.RunModal();
        if GetLastErrorText() + ';' + T.GetTrace() <> 'Handler failure;P2.q(None)|P1.q(None)|H.q(OK)|P2.c|P2.ce|P1.c|P1.ce|H.c' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H6(var Modal: TestPage "NB CE H List C") begin Error('Handler failure'); end;
}

codeunit 69517 "NB CE Test 7"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H7')]
    procedure Served_ListHost_CloseEventSubscriber_LookupTrue()
    var P: Page "NB CE H List C"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        P.LookupMode(true);
        asserterror P.RunModal();
        if GetLastErrorText() + ';' + T.GetTrace() <> 'Handler failure;P2.q(None)|P1.q(None)|H.q(LookupCancel)|P2.c|P2.ce|P1.c|P1.ce|H.c' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H7(var Modal: TestPage "NB CE H List C") begin Error('Handler failure'); end;
}

codeunit 69518 "NB CE Test 8"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H8')]
    procedure Served_ListHost_TriggersOnly_LookupTrue()
    var P: Page "NB CE H List N"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        P.LookupMode(true);
        asserterror P.RunModal();
        if GetLastErrorText() + ';' + T.GetTrace() <> 'Handler failure;P2.q(None)|P1.q(None)|H.q(LookupCancel)|P2.c|P1.c|H.c' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H8(var Modal: TestPage "NB CE H List N") begin Error('Handler failure'); end;
}

codeunit 69519 "NB CE Test 9"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H9')]
    procedure Served_NoParts_HostTriggers_VarPlain()
    var P: Page "NB CE H Card None"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        asserterror P.RunModal();
        if GetLastErrorText() + ';' + T.GetTrace() <> 'Handler failure;H.q(OK)|H.c' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H9(var Modal: TestPage "NB CE H Card None") begin Error('Handler failure'); end;
}

codeunit 69520 "NB CE Test 10"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H10')]
    procedure Served_NoParts_HostSubscribers_VarPlain()
    var P: Page "NB CE H Card None Sub"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        asserterror P.RunModal();
        if GetLastErrorText() + ';' + T.GetTrace() <> 'Handler failure;H.q(OK)|H.qe(Yes)|H.c|H.ce' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H10(var Modal: TestPage "NB CE H Card None Sub") begin Error('Handler failure'); end;
}

codeunit 69521 "NB CE Test 11"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H11')]
    procedure Kept_CardWithSourceTable_PartSubscriber_VarPlain()
    var P: Page "NB CE H Card Src C"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Handler failure' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H11(var Modal: TestPage "NB CE H Card Src C") begin Error('Handler failure'); end;
}

codeunit 69522 "NB CE Test 12"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H12')]
    procedure Kept_DocumentHost_PartSubscriber_VarPlain()
    var P: Page "NB CE H Doc C"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Handler failure' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H12(var Modal: TestPage "NB CE H Doc C") begin Error('Handler failure'); end;
}

codeunit 69523 "NB CE Test 13"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H13')]
    procedure Kept_WorksheetHost_PartSubscriber_VarPlain()
    var P: Page "NB CE H WS C"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Handler failure' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H13(var Modal: TestPage "NB CE H WS C") begin Error('Handler failure'); end;
}

codeunit 69524 "NB CE Test 14"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H14')]
    procedure Kept_TwoSubscribersOfOneEvent_VarPlain()
    var P: Page "NB CE H Card T"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Handler failure' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H14(var Modal: TestPage "NB CE H Card T") begin Error('Handler failure'); end;
}

codeunit 69525 "NB CE Test 15"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H15')]
    procedure Kept_PartWithOnlyOnClosePage_NextToSubscriber_VarPlain()
    var P: Page "NB CE H Card I"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Handler failure' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H15(var Modal: TestPage "NB CE H Card I") begin Error('Handler failure'); end;
}

codeunit 69526 "NB CE Test 16"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H16')]
    procedure Kept_ListHost_HostSubscriber_LookupTrue()
    var P: Page "NB CE H List S"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        P.LookupMode(true);
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Handler failure' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H16(var Modal: TestPage "NB CE H List S") begin Error('Handler failure'); end;
}

codeunit 69527 "NB CE Test 17"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('H17')]
    procedure Kept_ListHost_TriggersOnly_StaticStatement()
    var T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        asserterror Page.RunModal(Page::"NB CE H List N");
        if GetLastErrorText() <> 'Handler failure' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure H17(var Modal: TestPage "NB CE H List N") begin Error('Handler failure'); end;
}
