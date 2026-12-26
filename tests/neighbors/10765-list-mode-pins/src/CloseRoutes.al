codeunit 73874 "LT PnF Find List Moves"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Initialize()
    var
        HostRow: Record "LT SF Day Host";
        Log: Codeunit "LT PnF FL Log";
        Walker: Codeunit "TP FL Wide Day Walker";
    begin
        HostRow.DeleteAll();
        Log.Take();
        Walker.SetDays(60, 30);
    end;

    // Previous on the top row a list holds after its open read, then the close of a page tree with close code (al-runner issues 10469 and
    // 10765). The WD tests above measure each place of the close code on one route; these are the routes, close calls and moves they leave
    // out: one close trigger alone behind TestPage.Trap, OK().Invoke() on a trapped host, Close() in a ModalPageHandler (RunModal then
    // raises), OK on a list with one close trigger, and on a host, a host's page extension and a part Previous up to day 1, First, and
    // Next after the step-up. The moves are 20 times Previous to the top row held (day 10), Previous on it (the list steps up to day 1),
    // then More (P = Previous, N = Next, F = First).
    local procedure WD_CloseRoute(More: Text; ByClose: Boolean)
    var
        HostRow: Record "LT SF Day Host";
    begin
        HostRow.Code := 'A';
        HostRow.Insert();
        WdMoves := PadStr('', 21, 'P') + More;
        WdByClose := ByClose;
        WdDaySeen := '';
    end;

    // The same with other moves and another first day, for the states Previous leaves without a step-up.
    local procedure WD_CloseRouteFrom(FirstDay: Integer; Moves: Text; ByClose: Boolean)
    var
        Walker: Codeunit "TP FL Wide Day Walker";
    begin
        WD_CloseRoute('', ByClose);
        Walker.SetDays(60, FirstDay);
        WdMoves := Moves;
    end;

    local procedure WD_CloseRouteHost() HostRow: Record "LT SF Day Host"
    begin
        HostRow.SetRange(Code, 'A');
    end;

    local procedure WD_CloseRouteEnd(Day: Text; CloseLog: Text)
    var
        HostRow: Record "LT SF Day Host";
        Log: Codeunit "LT PnF FL Log";
        Walker: Codeunit "TP FL Wide Day Walker";
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('day', WdDaySeen);
        Observer.Observe('close', Log.Take());
        HostRow.DeleteAll();
        Walker.SetDays(0, 0);
        Observer.Expect('day', Day);
        Observer.Expect('close', CloseLog);
        Observer.Verify();
    end;

    [Test]
    procedure WD_DayQueryHost_Trap_PreviousFromTheTopRowHeld_Close()
    var
        P: TestPage "TP FL Wide Day Query Host";
    begin
        Initialize();
        WD_CloseRoute('', true);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Query Host", WD_CloseRouteHost());
        WD_WalkDayQueryHost(P);
        WD_CloseRouteEnd('10', 'R10;HQ;');
    end;

    [Test]
    procedure WD_DayOnCloseHost_Trap_PreviousFromTheTopRowHeld_Close()
    var
        P: TestPage "TP FL Wide Day OnClose Host";
    begin
        Initialize();
        WD_CloseRoute('', true);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day OnClose Host", WD_CloseRouteHost());
        WD_WalkDayOnCloseHost(P);
        WD_CloseRouteEnd('10', 'R10;HC;');
    end;

    [Test]
    procedure WD_DayQueryPartHost_Trap_PreviousFromTheTopRowHeld_Close()
    var
        P: TestPage "TP FL Wide Day Query Part Host";
    begin
        Initialize();
        WD_CloseRoute('', true);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Query Part Host", WD_CloseRouteHost());
        WD_WalkDayQueryPartHost(P);
        WD_CloseRouteEnd('10', 'R10;PQ;');
    end;

    [Test]
    procedure WD_DayOnClosePartHost_Trap_PreviousFromTheTopRowHeld_Close()
    var
        P: TestPage "TP FL Wide Day OnClosePartHost";
    begin
        Initialize();
        WD_CloseRoute('', true);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day OnClosePartHost", WD_CloseRouteHost());
        WD_WalkDayOnClosePartHost(P);
        WD_CloseRouteEnd('10', 'R10;PC;');
    end;

    [Test]
    procedure WD_DayCloseHost_Trap_PreviousFromTheTopRowHeld_Ok()
    var
        P: TestPage "TP FL Wide Day Close Host";
    begin
        Initialize();
        WD_CloseRoute('', false);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Close Host", WD_CloseRouteHost());
        WD_WalkDayCloseHost(P);
        WD_CloseRouteEnd('10', 'R10;HQ;HC;');
    end;

    [Test]
    procedure WD_DayExtHost_Trap_PreviousFromTheTopRowHeld_Ok()
    var
        P: TestPage "TP FL Wide Day Ext Host";
    begin
        Initialize();
        WD_CloseRoute('', false);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Ext Host", WD_CloseRouteHost());
        WD_WalkDayExtHost(P);
        WD_CloseRouteEnd('10', 'R10;XC;');
    end;

    [Test]
    procedure WD_DayClosePartHost_Trap_PreviousFromTheTopRowHeld_Ok()
    var
        P: TestPage "TP FL Wide Day Close Part Host";
    begin
        Initialize();
        WD_CloseRoute('', false);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Close Part Host", WD_CloseRouteHost());
        WD_WalkDayClosePartHost(P);
        WD_CloseRouteEnd('10', 'R10;PQ;PC;');
    end;

    [Test]
    procedure WD_DayQueryHost_Trap_PreviousFromTheTopRowHeld_Ok()
    var
        P: TestPage "TP FL Wide Day Query Host";
    begin
        Initialize();
        WD_CloseRoute('', false);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Query Host", WD_CloseRouteHost());
        WD_WalkDayQueryHost(P);
        WD_CloseRouteEnd('10', 'R10;HQ;');
    end;

    [Test]
    procedure WD_DayOnCloseHost_Trap_PreviousFromTheTopRowHeld_Ok()
    var
        P: TestPage "TP FL Wide Day OnClose Host";
    begin
        Initialize();
        WD_CloseRoute('', false);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day OnClose Host", WD_CloseRouteHost());
        WD_WalkDayOnCloseHost(P);
        WD_CloseRouteEnd('10', 'R10;HC;');
    end;

    [Test]
    procedure WD_DayQueryPartHost_Trap_PreviousFromTheTopRowHeld_Ok()
    var
        P: TestPage "TP FL Wide Day Query Part Host";
    begin
        Initialize();
        WD_CloseRoute('', false);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Query Part Host", WD_CloseRouteHost());
        WD_WalkDayQueryPartHost(P);
        WD_CloseRouteEnd('10', 'R10;PQ;');
    end;

    [Test]
    procedure WD_DayOnClosePartHost_Trap_PreviousFromTheTopRowHeld_Ok()
    var
        P: TestPage "TP FL Wide Day OnClosePartHost";
    begin
        Initialize();
        WD_CloseRoute('', false);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day OnClosePartHost", WD_CloseRouteHost());
        WD_WalkDayOnClosePartHost(P);
        WD_CloseRouteEnd('10', 'R10;PC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayCloseHostRouteHandler')]
    procedure WD_DayCloseHost_RunModal_ThenPreviousToDayOne_Ok()
    begin
        Initialize();
        WD_CloseRoute('PPPPPPPPPP', false);
        Page.RunModal(Page::"TP FL Wide Day Close Host", WD_CloseRouteHost());
        WD_CloseRouteEnd('1', 'HQ;HC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayCloseHostRouteHandler')]
    procedure WD_DayCloseHost_RunModal_ThenFirst_Ok()
    begin
        Initialize();
        WD_CloseRoute('F', false);
        Page.RunModal(Page::"TP FL Wide Day Close Host", WD_CloseRouteHost());
        WD_CloseRouteEnd('1', 'HQ;HC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayCloseHostRouteHandler')]
    procedure WD_DayCloseHost_RunModal_ThenNext_Ok()
    begin
        Initialize();
        WD_CloseRoute('N', false);
        Page.RunModal(Page::"TP FL Wide Day Close Host", WD_CloseRouteHost());
        WD_CloseRouteEnd('11', 'R11;HQ;HC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayCloseHostRouteHandler')]
    procedure WD_DayCloseHost_RunModal_FromTheFirstDay_Ok()
    begin
        Initialize();
        WD_CloseRouteFrom(21, PadStr('', 21, 'P'), false);
        Page.RunModal(Page::"TP FL Wide Day Close Host", WD_CloseRouteHost());
        WD_CloseRouteEnd('1', 'HQ;HC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayCloseHostRouteHandler')]
    procedure WD_DayCloseHost_RunModal_AfterReadOn_Ok()
    begin
        Initialize();
        WD_CloseRouteFrom(15, PadStr('', 19, 'N') + PadStr('', 35, 'P'), false);
        Page.RunModal(Page::"TP FL Wide Day Close Host", WD_CloseRouteHost());
        WD_CloseRouteEnd('1', 'R1;HQ;HC;');
    end;

    [Test]
    procedure WD_DayCloseHost_Trap_ThenPreviousToDayOne_Close()
    var
        P: TestPage "TP FL Wide Day Close Host";
    begin
        Initialize();
        WD_CloseRoute('PPPPPPPPPP', true);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Close Host", WD_CloseRouteHost());
        WD_WalkDayCloseHost(P);
        WD_CloseRouteEnd('1', 'HQ;HC;');
    end;

    [Test]
    procedure WD_DayCloseHost_Trap_ThenFirst_Close()
    var
        P: TestPage "TP FL Wide Day Close Host";
    begin
        Initialize();
        WD_CloseRoute('F', true);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Close Host", WD_CloseRouteHost());
        WD_WalkDayCloseHost(P);
        WD_CloseRouteEnd('1', 'HQ;HC;');
    end;

    [Test]
    procedure WD_DayCloseHost_Trap_FromTheFirstDay_Close()
    var
        P: TestPage "TP FL Wide Day Close Host";
    begin
        Initialize();
        WD_CloseRouteFrom(21, PadStr('', 21, 'P'), true);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Close Host", WD_CloseRouteHost());
        WD_WalkDayCloseHost(P);
        WD_CloseRouteEnd('1', 'HQ;HC;');
    end;

    [Test]
    procedure WD_DayCloseHost_Trap_AfterReadOn_Close()
    var
        P: TestPage "TP FL Wide Day Close Host";
    begin
        Initialize();
        WD_CloseRouteFrom(15, PadStr('', 19, 'N') + PadStr('', 35, 'P'), true);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Close Host", WD_CloseRouteHost());
        WD_WalkDayCloseHost(P);
        WD_CloseRouteEnd('1', 'R1;HQ;HC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayExtHostRouteHandler')]
    procedure WD_DayExtHost_RunModal_ThenPreviousToDayOne_Ok()
    begin
        Initialize();
        WD_CloseRoute('PPPPPPPPPP', false);
        Page.RunModal(Page::"TP FL Wide Day Ext Host", WD_CloseRouteHost());
        WD_CloseRouteEnd('1', 'XC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayExtHostRouteHandler')]
    procedure WD_DayExtHost_RunModal_ThenFirst_Ok()
    begin
        Initialize();
        WD_CloseRoute('F', false);
        Page.RunModal(Page::"TP FL Wide Day Ext Host", WD_CloseRouteHost());
        WD_CloseRouteEnd('1', 'XC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayExtHostRouteHandler')]
    procedure WD_DayExtHost_RunModal_ThenNext_Ok()
    begin
        Initialize();
        WD_CloseRoute('N', false);
        Page.RunModal(Page::"TP FL Wide Day Ext Host", WD_CloseRouteHost());
        WD_CloseRouteEnd('11', 'R11;XC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayExtHostRouteHandler')]
    procedure WD_DayExtHost_RunModal_FromTheFirstDay_Ok()
    begin
        Initialize();
        WD_CloseRouteFrom(21, PadStr('', 21, 'P'), false);
        Page.RunModal(Page::"TP FL Wide Day Ext Host", WD_CloseRouteHost());
        WD_CloseRouteEnd('1', 'XC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayExtHostRouteHandler')]
    procedure WD_DayExtHost_RunModal_AfterReadOn_Ok()
    begin
        Initialize();
        WD_CloseRouteFrom(15, PadStr('', 19, 'N') + PadStr('', 35, 'P'), false);
        Page.RunModal(Page::"TP FL Wide Day Ext Host", WD_CloseRouteHost());
        WD_CloseRouteEnd('1', 'R1;XC;');
    end;

    [Test]
    procedure WD_DayExtHost_Trap_ThenPreviousToDayOne_Close()
    var
        P: TestPage "TP FL Wide Day Ext Host";
    begin
        Initialize();
        WD_CloseRoute('PPPPPPPPPP', true);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Ext Host", WD_CloseRouteHost());
        WD_WalkDayExtHost(P);
        WD_CloseRouteEnd('1', 'XC;');
    end;

    [Test]
    procedure WD_DayExtHost_Trap_ThenFirst_Close()
    var
        P: TestPage "TP FL Wide Day Ext Host";
    begin
        Initialize();
        WD_CloseRoute('F', true);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Ext Host", WD_CloseRouteHost());
        WD_WalkDayExtHost(P);
        WD_CloseRouteEnd('1', 'XC;');
    end;

    [Test]
    procedure WD_DayExtHost_Trap_FromTheFirstDay_Close()
    var
        P: TestPage "TP FL Wide Day Ext Host";
    begin
        Initialize();
        WD_CloseRouteFrom(21, PadStr('', 21, 'P'), true);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Ext Host", WD_CloseRouteHost());
        WD_WalkDayExtHost(P);
        WD_CloseRouteEnd('1', 'XC;');
    end;

    [Test]
    procedure WD_DayExtHost_Trap_AfterReadOn_Close()
    var
        P: TestPage "TP FL Wide Day Ext Host";
    begin
        Initialize();
        WD_CloseRouteFrom(15, PadStr('', 19, 'N') + PadStr('', 35, 'P'), true);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Ext Host", WD_CloseRouteHost());
        WD_WalkDayExtHost(P);
        WD_CloseRouteEnd('1', 'R1;XC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayClosePartHostRouteHandler')]
    procedure WD_DayClosePartHost_RunModal_ThenPreviousToDayOne_Ok()
    begin
        Initialize();
        WD_CloseRoute('PPPPPPPPPP', false);
        Page.RunModal(Page::"TP FL Wide Day Close Part Host", WD_CloseRouteHost());
        WD_CloseRouteEnd('1', 'PQ;PC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayClosePartHostRouteHandler')]
    procedure WD_DayClosePartHost_RunModal_ThenFirst_Ok()
    begin
        Initialize();
        WD_CloseRoute('F', false);
        Page.RunModal(Page::"TP FL Wide Day Close Part Host", WD_CloseRouteHost());
        WD_CloseRouteEnd('1', 'PQ;PC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayClosePartHostRouteHandler')]
    procedure WD_DayClosePartHost_RunModal_ThenNext_Ok()
    begin
        Initialize();
        WD_CloseRoute('N', false);
        Page.RunModal(Page::"TP FL Wide Day Close Part Host", WD_CloseRouteHost());
        WD_CloseRouteEnd('11', 'R11;PQ;PC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayClosePartHostRouteHandler')]
    procedure WD_DayClosePartHost_RunModal_FromTheFirstDay_Ok()
    begin
        Initialize();
        WD_CloseRouteFrom(21, PadStr('', 21, 'P'), false);
        Page.RunModal(Page::"TP FL Wide Day Close Part Host", WD_CloseRouteHost());
        WD_CloseRouteEnd('1', 'PQ;PC;');
    end;

    [Test]
    [HandlerFunctions('WD_DayClosePartHostRouteHandler')]
    procedure WD_DayClosePartHost_RunModal_AfterReadOn_Ok()
    begin
        Initialize();
        WD_CloseRouteFrom(15, PadStr('', 19, 'N') + PadStr('', 35, 'P'), false);
        Page.RunModal(Page::"TP FL Wide Day Close Part Host", WD_CloseRouteHost());
        WD_CloseRouteEnd('1', 'R1;PQ;PC;');
    end;

    [Test]
    procedure WD_DayClosePartHost_Trap_ThenPreviousToDayOne_Close()
    var
        P: TestPage "TP FL Wide Day Close Part Host";
    begin
        Initialize();
        WD_CloseRoute('PPPPPPPPPP', true);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Close Part Host", WD_CloseRouteHost());
        WD_WalkDayClosePartHost(P);
        WD_CloseRouteEnd('1', 'PQ;PC;');
    end;

    [Test]
    procedure WD_DayClosePartHost_Trap_ThenFirst_Close()
    var
        P: TestPage "TP FL Wide Day Close Part Host";
    begin
        Initialize();
        WD_CloseRoute('F', true);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Close Part Host", WD_CloseRouteHost());
        WD_WalkDayClosePartHost(P);
        WD_CloseRouteEnd('1', 'PQ;PC;');
    end;

    [Test]
    procedure WD_DayClosePartHost_Trap_FromTheFirstDay_Close()
    var
        P: TestPage "TP FL Wide Day Close Part Host";
    begin
        Initialize();
        WD_CloseRouteFrom(21, PadStr('', 21, 'P'), true);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Close Part Host", WD_CloseRouteHost());
        WD_WalkDayClosePartHost(P);
        WD_CloseRouteEnd('1', 'PQ;PC;');
    end;

    [Test]
    procedure WD_DayClosePartHost_Trap_AfterReadOn_Close()
    var
        P: TestPage "TP FL Wide Day Close Part Host";
    begin
        Initialize();
        WD_CloseRouteFrom(15, PadStr('', 19, 'N') + PadStr('', 35, 'P'), true);
        P.Trap();
        Page.Run(Page::"TP FL Wide Day Close Part Host", WD_CloseRouteHost());
        WD_WalkDayClosePartHost(P);
        WD_CloseRouteEnd('1', 'R1;PQ;PC;');
    end;

    [Test]
    procedure WD_DayQueryList_OpenView_PreviousFromTheTopRowHeld_Ok()
    var
        P: TestPage "TP FL Wide Day Query List";
    begin
        Initialize();
        WD_CloseRoute('', false);
        P.OpenView();
        WD_WalkDayQueryList(P);
        WD_CloseRouteEnd('10', 'R10;Q;');
    end;

    [Test]
    procedure WD_DayOnCloseList_OpenView_PreviousFromTheTopRowHeld_Ok()
    var
        P: TestPage "TP FL Wide Day OnClose List";
    begin
        Initialize();
        WD_CloseRoute('', false);
        P.OpenView();
        WD_WalkDayOnCloseList(P);
        WD_CloseRouteEnd('10', 'R10;C;');
    end;

    [Test]
    procedure WD_DayCloseList_OpenView_ThenPreviousToDayOne_Ok()
    var
        P: TestPage "TP FL Wide Day Close List";
    begin
        Initialize();
        WD_CloseRoute('PPPPPPPPPP', false);
        P.OpenView();
        WD_WalkDayCloseList(P);
        WD_CloseRouteEnd('1', 'Q;C;');
    end;

    [Test]
    procedure WD_DayCloseList_OpenView_ThenFirst_Ok()
    var
        P: TestPage "TP FL Wide Day Close List";
    begin
        Initialize();
        WD_CloseRoute('F', false);
        P.OpenView();
        WD_WalkDayCloseList(P);
        WD_CloseRouteEnd('1', 'Q;C;');
    end;

    [Test]
    procedure WD_DayCloseList_OpenView_ThenNext_Ok()
    var
        P: TestPage "TP FL Wide Day Close List";
    begin
        Initialize();
        WD_CloseRoute('N', false);
        P.OpenView();
        WD_WalkDayCloseList(P);
        WD_CloseRouteEnd('11', 'R11;Q;C;');
    end;

    [Test]
    procedure WD_DayCloseList_OpenView_FromTheFirstDay_Ok()
    var
        P: TestPage "TP FL Wide Day Close List";
    begin
        Initialize();
        WD_CloseRouteFrom(21, PadStr('', 21, 'P'), false);
        P.OpenView();
        WD_WalkDayCloseList(P);
        WD_CloseRouteEnd('1', 'Q;C;');
    end;

    [Test]
    procedure WD_DayCloseList_OpenView_AfterReadOn_Ok()
    var
        P: TestPage "TP FL Wide Day Close List";
    begin
        Initialize();
        WD_CloseRouteFrom(15, PadStr('', 19, 'N') + PadStr('', 35, 'P'), false);
        P.OpenView();
        WD_WalkDayCloseList(P);
        WD_CloseRouteEnd('1', 'R1;Q;C;');
    end;

    [Test]
    procedure WD_DayQueryList_OpenView_ThenPreviousToDayOne_Close()
    var
        P: TestPage "TP FL Wide Day Query List";
    begin
        Initialize();
        WD_CloseRoute('PPPPPPPPPP', true);
        P.OpenView();
        WD_WalkDayQueryList(P);
        WD_CloseRouteEnd('1', 'Q;');
    end;

    [Test]
    procedure WD_DayQueryList_OpenView_ThenFirst_Close()
    var
        P: TestPage "TP FL Wide Day Query List";
    begin
        Initialize();
        WD_CloseRoute('F', true);
        P.OpenView();
        WD_WalkDayQueryList(P);
        WD_CloseRouteEnd('1', 'Q;');
    end;

    [Test]
    procedure WD_DayQueryList_OpenView_ThenNext_Close()
    var
        P: TestPage "TP FL Wide Day Query List";
    begin
        Initialize();
        WD_CloseRoute('N', true);
        P.OpenView();
        WD_WalkDayQueryList(P);
        WD_CloseRouteEnd('11', 'R11;Q;');
    end;

    [Test]
    procedure WD_DayQueryList_OpenView_FromTheFirstDay_Close()
    var
        P: TestPage "TP FL Wide Day Query List";
    begin
        Initialize();
        WD_CloseRouteFrom(21, PadStr('', 21, 'P'), true);
        P.OpenView();
        WD_WalkDayQueryList(P);
        WD_CloseRouteEnd('1', 'Q;');
    end;

    [Test]
    procedure WD_DayQueryList_OpenView_AfterReadOn_Close()
    var
        P: TestPage "TP FL Wide Day Query List";
    begin
        Initialize();
        WD_CloseRouteFrom(15, PadStr('', 19, 'N') + PadStr('', 35, 'P'), true);
        P.OpenView();
        WD_WalkDayQueryList(P);
        WD_CloseRouteEnd('1', 'R1;Q;');
    end;

    [Test]
    procedure WD_DayQueryList_OpenView_ThenPreviousToDayOne_Ok()
    var
        P: TestPage "TP FL Wide Day Query List";
    begin
        Initialize();
        WD_CloseRoute('PPPPPPPPPP', false);
        P.OpenView();
        WD_WalkDayQueryList(P);
        WD_CloseRouteEnd('1', 'Q;');
    end;

    [Test]
    procedure WD_DayQueryList_OpenView_ThenFirst_Ok()
    var
        P: TestPage "TP FL Wide Day Query List";
    begin
        Initialize();
        WD_CloseRoute('F', false);
        P.OpenView();
        WD_WalkDayQueryList(P);
        WD_CloseRouteEnd('1', 'Q;');
    end;

    [Test]
    procedure WD_DayQueryList_OpenView_ThenNext_Ok()
    var
        P: TestPage "TP FL Wide Day Query List";
    begin
        Initialize();
        WD_CloseRoute('N', false);
        P.OpenView();
        WD_WalkDayQueryList(P);
        WD_CloseRouteEnd('11', 'R11;Q;');
    end;

    [Test]
    procedure WD_DayQueryList_OpenView_FromTheFirstDay_Ok()
    var
        P: TestPage "TP FL Wide Day Query List";
    begin
        Initialize();
        WD_CloseRouteFrom(21, PadStr('', 21, 'P'), false);
        P.OpenView();
        WD_WalkDayQueryList(P);
        WD_CloseRouteEnd('1', 'Q;');
    end;

    [Test]
    procedure WD_DayQueryList_OpenView_AfterReadOn_Ok()
    var
        P: TestPage "TP FL Wide Day Query List";
    begin
        Initialize();
        WD_CloseRouteFrom(15, PadStr('', 19, 'N') + PadStr('', 35, 'P'), false);
        P.OpenView();
        WD_WalkDayQueryList(P);
        WD_CloseRouteEnd('1', 'R1;Q;');
    end;

    [Test]
    procedure WD_DayOnCloseList_OpenView_ThenPreviousToDayOne_Close()
    var
        P: TestPage "TP FL Wide Day OnClose List";
    begin
        Initialize();
        WD_CloseRoute('PPPPPPPPPP', true);
        P.OpenView();
        WD_WalkDayOnCloseList(P);
        WD_CloseRouteEnd('1', 'C;');
    end;

    [Test]
    procedure WD_DayOnCloseList_OpenView_ThenFirst_Close()
    var
        P: TestPage "TP FL Wide Day OnClose List";
    begin
        Initialize();
        WD_CloseRoute('F', true);
        P.OpenView();
        WD_WalkDayOnCloseList(P);
        WD_CloseRouteEnd('1', 'C;');
    end;

    [Test]
    procedure WD_DayOnCloseList_OpenView_ThenNext_Close()
    var
        P: TestPage "TP FL Wide Day OnClose List";
    begin
        Initialize();
        WD_CloseRoute('N', true);
        P.OpenView();
        WD_WalkDayOnCloseList(P);
        WD_CloseRouteEnd('11', 'R11;C;');
    end;

    [Test]
    procedure WD_DayOnCloseList_OpenView_FromTheFirstDay_Close()
    var
        P: TestPage "TP FL Wide Day OnClose List";
    begin
        Initialize();
        WD_CloseRouteFrom(21, PadStr('', 21, 'P'), true);
        P.OpenView();
        WD_WalkDayOnCloseList(P);
        WD_CloseRouteEnd('1', 'C;');
    end;

    [Test]
    procedure WD_DayOnCloseList_OpenView_AfterReadOn_Close()
    var
        P: TestPage "TP FL Wide Day OnClose List";
    begin
        Initialize();
        WD_CloseRouteFrom(15, PadStr('', 19, 'N') + PadStr('', 35, 'P'), true);
        P.OpenView();
        WD_WalkDayOnCloseList(P);
        WD_CloseRouteEnd('1', 'R1;C;');
    end;

    [Test]
    procedure WD_DayOnCloseList_OpenView_ThenPreviousToDayOne_Ok()
    var
        P: TestPage "TP FL Wide Day OnClose List";
    begin
        Initialize();
        WD_CloseRoute('PPPPPPPPPP', false);
        P.OpenView();
        WD_WalkDayOnCloseList(P);
        WD_CloseRouteEnd('1', 'C;');
    end;

    [Test]
    procedure WD_DayOnCloseList_OpenView_ThenFirst_Ok()
    var
        P: TestPage "TP FL Wide Day OnClose List";
    begin
        Initialize();
        WD_CloseRoute('F', false);
        P.OpenView();
        WD_WalkDayOnCloseList(P);
        WD_CloseRouteEnd('1', 'C;');
    end;

    [Test]
    procedure WD_DayOnCloseList_OpenView_ThenNext_Ok()
    var
        P: TestPage "TP FL Wide Day OnClose List";
    begin
        Initialize();
        WD_CloseRoute('N', false);
        P.OpenView();
        WD_WalkDayOnCloseList(P);
        WD_CloseRouteEnd('11', 'R11;C;');
    end;

    [Test]
    procedure WD_DayOnCloseList_OpenView_FromTheFirstDay_Ok()
    var
        P: TestPage "TP FL Wide Day OnClose List";
    begin
        Initialize();
        WD_CloseRouteFrom(21, PadStr('', 21, 'P'), false);
        P.OpenView();
        WD_WalkDayOnCloseList(P);
        WD_CloseRouteEnd('1', 'C;');
    end;

    [Test]
    procedure WD_DayOnCloseList_OpenView_AfterReadOn_Ok()
    var
        P: TestPage "TP FL Wide Day OnClose List";
    begin
        Initialize();
        WD_CloseRouteFrom(15, PadStr('', 19, 'N') + PadStr('', 35, 'P'), false);
        P.OpenView();
        WD_WalkDayOnCloseList(P);
        WD_CloseRouteEnd('1', 'R1;C;');
    end;

    [Test]
    [HandlerFunctions('WD_DayCloseHostRouteHandler')]
    procedure WD_DayCloseHost_RunModal_StepUpAfterReadOn_Ok()
    begin
        Initialize();
        WD_CloseRouteFrom(30, PadStr('', 19, 'N') + PadStr('', 40, 'P'), false);
        Page.RunModal(Page::"TP FL Wide Day Close Host", WD_CloseRouteHost());
        WD_CloseRouteEnd('10', 'R10;HQ;HC;');
    end;

    [Test]
    procedure WD_DayCloseList_OpenView_StepUpAfterReadOn_Ok()
    var
        P: TestPage "TP FL Wide Day Close List";
    begin
        Initialize();
        WD_CloseRouteFrom(30, PadStr('', 19, 'N') + PadStr('', 40, 'P'), false);
        P.OpenView();
        WD_WalkDayCloseList(P);
        WD_CloseRouteEnd('10', 'R10;Q;C;');
    end;

    [Test]
    procedure WD_DayQueryList_OpenView_StepUpAfterReadOn_Close()
    var
        P: TestPage "TP FL Wide Day Query List";
    begin
        Initialize();
        WD_CloseRouteFrom(30, PadStr('', 19, 'N') + PadStr('', 40, 'P'), true);
        P.OpenView();
        WD_WalkDayQueryList(P);
        WD_CloseRouteEnd('10', 'R10;Q;');
    end;

    local procedure WD_WalkDayCloseHost(var P: TestPage "TP FL Wide Day Close Host")
    var
        Log: Codeunit "LT PnF FL Log";
        I: Integer;
    begin
        for I := 1 to StrLen(WdMoves) do
            case WdMoves[I] of
                'N':
                    P.Lines.Next();
                'P':
                    P.Lines.Previous();
                'F':
                    P.Lines.First();
            end;
        WdDaySeen := P.Lines."Day No.".Value();
        Log.Take();
        if WdByClose then
            P.Close()
        else
            P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WD_DayCloseHostRouteHandler(var P: TestPage "TP FL Wide Day Close Host")
    begin
        WD_WalkDayCloseHost(P);
    end;

    local procedure WD_WalkDayExtHost(var P: TestPage "TP FL Wide Day Ext Host")
    var
        Log: Codeunit "LT PnF FL Log";
        I: Integer;
    begin
        for I := 1 to StrLen(WdMoves) do
            case WdMoves[I] of
                'N':
                    P.Lines.Next();
                'P':
                    P.Lines.Previous();
                'F':
                    P.Lines.First();
            end;
        WdDaySeen := P.Lines."Day No.".Value();
        Log.Take();
        if WdByClose then
            P.Close()
        else
            P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WD_DayExtHostRouteHandler(var P: TestPage "TP FL Wide Day Ext Host")
    begin
        WD_WalkDayExtHost(P);
    end;

    local procedure WD_WalkDayClosePartHost(var P: TestPage "TP FL Wide Day Close Part Host")
    var
        Log: Codeunit "LT PnF FL Log";
        I: Integer;
    begin
        for I := 1 to StrLen(WdMoves) do
            case WdMoves[I] of
                'N':
                    P.Lines.Next();
                'P':
                    P.Lines.Previous();
                'F':
                    P.Lines.First();
            end;
        WdDaySeen := P.Lines."Day No.".Value();
        Log.Take();
        if WdByClose then
            P.Close()
        else
            P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WD_DayClosePartHostRouteHandler(var P: TestPage "TP FL Wide Day Close Part Host")
    begin
        WD_WalkDayClosePartHost(P);
    end;

    local procedure WD_WalkDayQueryHost(var P: TestPage "TP FL Wide Day Query Host")
    var
        Log: Codeunit "LT PnF FL Log";
        I: Integer;
    begin
        for I := 1 to StrLen(WdMoves) do
            case WdMoves[I] of
                'N':
                    P.Lines.Next();
                'P':
                    P.Lines.Previous();
                'F':
                    P.Lines.First();
            end;
        WdDaySeen := P.Lines."Day No.".Value();
        Log.Take();
        if WdByClose then
            P.Close()
        else
            P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WD_DayQueryHostRouteHandler(var P: TestPage "TP FL Wide Day Query Host")
    begin
        WD_WalkDayQueryHost(P);
    end;

    local procedure WD_WalkDayOnCloseHost(var P: TestPage "TP FL Wide Day OnClose Host")
    var
        Log: Codeunit "LT PnF FL Log";
        I: Integer;
    begin
        for I := 1 to StrLen(WdMoves) do
            case WdMoves[I] of
                'N':
                    P.Lines.Next();
                'P':
                    P.Lines.Previous();
                'F':
                    P.Lines.First();
            end;
        WdDaySeen := P.Lines."Day No.".Value();
        Log.Take();
        if WdByClose then
            P.Close()
        else
            P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WD_DayOnCloseHostRouteHandler(var P: TestPage "TP FL Wide Day OnClose Host")
    begin
        WD_WalkDayOnCloseHost(P);
    end;

    local procedure WD_WalkDayQueryPartHost(var P: TestPage "TP FL Wide Day Query Part Host")
    var
        Log: Codeunit "LT PnF FL Log";
        I: Integer;
    begin
        for I := 1 to StrLen(WdMoves) do
            case WdMoves[I] of
                'N':
                    P.Lines.Next();
                'P':
                    P.Lines.Previous();
                'F':
                    P.Lines.First();
            end;
        WdDaySeen := P.Lines."Day No.".Value();
        Log.Take();
        if WdByClose then
            P.Close()
        else
            P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WD_DayQueryPartHostRouteHandler(var P: TestPage "TP FL Wide Day Query Part Host")
    begin
        WD_WalkDayQueryPartHost(P);
    end;

    local procedure WD_WalkDayOnClosePartHost(var P: TestPage "TP FL Wide Day OnClosePartHost")
    var
        Log: Codeunit "LT PnF FL Log";
        I: Integer;
    begin
        for I := 1 to StrLen(WdMoves) do
            case WdMoves[I] of
                'N':
                    P.Lines.Next();
                'P':
                    P.Lines.Previous();
                'F':
                    P.Lines.First();
            end;
        WdDaySeen := P.Lines."Day No.".Value();
        Log.Take();
        if WdByClose then
            P.Close()
        else
            P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure WD_DayOnClosePartHostRouteHandler(var P: TestPage "TP FL Wide Day OnClosePartHost")
    begin
        WD_WalkDayOnClosePartHost(P);
    end;

    local procedure WD_WalkDayCloseList(var P: TestPage "TP FL Wide Day Close List")
    var
        Log: Codeunit "LT PnF FL Log";
        I: Integer;
    begin
        for I := 1 to StrLen(WdMoves) do
            case WdMoves[I] of
                'N':
                    P.Next();
                'P':
                    P.Previous();
                'F':
                    P.First();
            end;
        WdDaySeen := P."Day No.".Value();
        Log.Take();
        if WdByClose then
            P.Close()
        else
            P.OK().Invoke();
    end;

    local procedure WD_WalkDayQueryList(var P: TestPage "TP FL Wide Day Query List")
    var
        Log: Codeunit "LT PnF FL Log";
        I: Integer;
    begin
        for I := 1 to StrLen(WdMoves) do
            case WdMoves[I] of
                'N':
                    P.Next();
                'P':
                    P.Previous();
                'F':
                    P.First();
            end;
        WdDaySeen := P."Day No.".Value();
        Log.Take();
        if WdByClose then
            P.Close()
        else
            P.OK().Invoke();
    end;

    local procedure WD_WalkDayOnCloseList(var P: TestPage "TP FL Wide Day OnClose List")
    var
        Log: Codeunit "LT PnF FL Log";
        I: Integer;
    begin
        for I := 1 to StrLen(WdMoves) do
            case WdMoves[I] of
                'N':
                    P.Next();
                'P':
                    P.Previous();
                'F':
                    P.First();
            end;
        WdDaySeen := P."Day No.".Value();
        Log.Take();
        if WdByClose then
            P.Close()
        else
            P.OK().Invoke();
    end;

    var
        WdMoves: Text;
        WdByClose: Boolean;
        WdDaySeen: Text;
}
