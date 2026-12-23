// Pages without open parts and with close triggers: only a Card over no table has cells (ModalCloseEventsParts.al
// `HTNN_P0_Err_VarPlain`). A List, a Worksheet and a Card over a table keep main's answer.
page 69580 "NB P0 List" { PageType = List; layout { area(Content) { } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('H', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('H.c'); end; }
page 69581 "NB P0 WS" { PageType = Worksheet; layout { area(Content) { } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('H', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('H.c'); end; }
page 69582 "NB P0 Card Src" { PageType = Card; SourceTable = "NB CE Row"; layout { area(Content) { } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB CE Trace"; begin exit(T.Query('H', CloseAction)); end;
    trigger OnClosePage() var T: Codeunit "NB CE Trace"; begin T.Add('H.c'); end; }

codeunit 69583 "NB P0 Test"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HL')]
    procedure Kept_P0_List_VarPlain()
    var P: Page "NB P0 List"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Handler failure' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure HL(var Modal: TestPage "NB P0 List") begin Error('Handler failure'); end;

    [Test] [HandlerFunctions('HW')]
    procedure Kept_P0_Worksheet_VarPlain()
    var P: Page "NB P0 WS"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Handler failure' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure HW(var Modal: TestPage "NB P0 WS") begin Error('Handler failure'); end;

    [Test] [HandlerFunctions('HC')]
    procedure Kept_P0_CardWithSource_VarPlain()
    var P: Page "NB P0 Card Src"; T: Codeunit "NB CE Trace";
    begin
        T.Reset('');
        asserterror P.RunModal();
        if GetLastErrorText() <> 'Handler failure' then Error('got ' + GetLastErrorText() + ';' + T.GetTrace());
    end;
    [ModalPageHandler] procedure HC(var Modal: TestPage "NB P0 Card Src") begin Error('Handler failure'); end;
}
