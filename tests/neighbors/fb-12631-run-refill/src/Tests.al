codeunit 54605 "N31 Sheet_5To4"
{
    Subtype = Test;

    var
        Log: Codeunit "N31 Log";
        Seen: Text;

    [Test]
    procedure Sheet_5To4()
    var
        Ws: TestPage "N31 Sheet";
        P: Page "N31 Sheet";
    begin
        Log.Take();
        Ws.Trap();
        P.SetRows(5, 4, false);
        P.Run();
        Ws.First();
        Log.Take();
        Ws.RefillTo.Invoke();
        Seen := Log.Take() + '|' + Ws.Name.Value() + '|';
        if Ws.First() then
            repeat
                Seen += Ws.Name.Value() + ' ';
            until not Ws.Next();
        Error(Seen + '|' + Log.Take());
    end;
}

codeunit 54606 "N31 Sheet_25To20"
{
    Subtype = Test;

    var
        Log: Codeunit "N31 Log";
        Seen: Text;

    [Test]
    procedure Sheet_25To20()
    var
        Ws: TestPage "N31 Sheet";
        P: Page "N31 Sheet";
    begin
        Log.Take();
        Ws.Trap();
        P.SetRows(25, 20, false);
        P.Run();
        Ws.First();
        Log.Take();
        Ws.RefillTo.Invoke();
        Seen := Log.Take() + '|' + Ws.Name.Value() + '|';
        if Ws.First() then
            repeat
                Seen += Ws.Name.Value() + ' ';
            until not Ws.Next();
        Error(Seen + '|' + Log.Take());
    end;
}

codeunit 54607 "N31 Sheet_100To10"
{
    Subtype = Test;

    var
        Log: Codeunit "N31 Log";
        Seen: Text;

    [Test]
    procedure Sheet_100To10()
    var
        Ws: TestPage "N31 Sheet";
        P: Page "N31 Sheet";
    begin
        Log.Take();
        Ws.Trap();
        P.SetRows(100, 10, false);
        P.Run();
        Ws.First();
        Log.Take();
        Ws.RefillTo.Invoke();
        Seen := Log.Take() + '|' + Ws.Name.Value() + '|';
        if Ws.First() then
            repeat
                Seen += Ws.Name.Value() + ' ';
            until not Ws.Next();
        Error(Seen + '|' + Log.Take());
    end;
}

codeunit 54608 "N31 Sheet_10To3"
{
    Subtype = Test;

    var
        Log: Codeunit "N31 Log";
        Seen: Text;

    [Test]
    procedure Sheet_10To3()
    var
        Ws: TestPage "N31 Sheet";
        P: Page "N31 Sheet";
    begin
        Log.Take();
        Ws.Trap();
        P.SetRows(10, 3, false);
        P.Run();
        Ws.First();
        Log.Take();
        Ws.RefillTo.Invoke();
        Seen := Log.Take() + '|' + Ws.Name.Value() + '|';
        if Ws.First() then
            repeat
                Seen += Ws.Name.Value() + ' ';
            until not Ws.Next();
        Error(Seen + '|' + Log.Take());
    end;
}

codeunit 54609 "N31 Sheet_25To21"
{
    Subtype = Test;

    var
        Log: Codeunit "N31 Log";
        Seen: Text;

    [Test]
    procedure Sheet_25To21()
    var
        Ws: TestPage "N31 Sheet";
        P: Page "N31 Sheet";
    begin
        Log.Take();
        Ws.Trap();
        P.SetRows(25, 21, false);
        P.Run();
        Ws.First();
        Log.Take();
        Ws.RefillTo.Invoke();
        Seen := Log.Take() + '|' + Ws.Name.Value() + '|';
        if Ws.First() then
            repeat
                Seen += Ws.Name.Value() + ' ';
            until not Ws.Next();
        Error(Seen + '|' + Log.Take());
    end;
}

codeunit 54610 "N31 Sheet_10To4_OnSecond"
{
    Subtype = Test;

    var
        Log: Codeunit "N31 Log";
        Seen: Text;

    [Test]
    procedure Sheet_10To4_OnSecond()
    var
        Ws: TestPage "N31 Sheet";
        P: Page "N31 Sheet";
    begin
        Log.Take();
        Ws.Trap();
        P.SetRows(10, 4, false);
        P.Run();
        Ws.First();
        Ws.Next();
        Log.Take();
        Ws.RefillTo.Invoke();
        Seen := Log.Take() + '|' + Ws.Name.Value() + '|';
        if Ws.First() then
            repeat
                Seen += Ws.Name.Value() + ' ';
            until not Ws.Next();
        Error(Seen + '|' + Log.Take());
    end;
}

codeunit 54611 "N31 Sheet_10To4_RecOnLast"
{
    Subtype = Test;

    var
        Log: Codeunit "N31 Log";
        Seen: Text;

    [Test]
    procedure Sheet_10To4_RecOnLast()
    var
        Ws: TestPage "N31 Sheet";
        P: Page "N31 Sheet";
    begin
        Log.Take();
        Ws.Trap();
        P.SetRows(10, 4, true);
        P.Run();
        Ws.First();
        Log.Take();
        Ws.RefillTo.Invoke();
        Seen := Log.Take() + '|' + Ws.Name.Value() + '|';
        if Ws.First() then
            repeat
                Seen += Ws.Name.Value() + ' ';
            until not Ws.Next();
        Error(Seen + '|' + Log.Take());
    end;
}

codeunit 54612 "N31 Agcr_10To4"
{
    Subtype = Test;

    var
        Log: Codeunit "N31 Log";
        Seen: Text;

    [Test]
    procedure Agcr_10To4()
    var
        Ws: TestPage "N31 Agcr";
        P: Page "N31 Agcr";
    begin
        Log.Take();
        Ws.Trap();
        P.SetRows(10, 4, false);
        P.Run();
        Ws.First();
        Log.Take();
        Ws.RefillTo.Invoke();
        Seen := Log.Take() + '|' + Ws.Name.Value() + '|';
        if Ws.First() then
            repeat
                Seen += Ws.Name.Value() + ' ';
            until not Ws.Next();
        Error(Seen + '|' + Log.Take());
    end;
}

codeunit 54613 "N31 ListPlus_10To4"
{
    Subtype = Test;

    var
        Log: Codeunit "N31 Log";
        Seen: Text;

    [Test]
    procedure ListPlus_10To4()
    var
        Ws: TestPage "N31 Plain";
        P: Page "N31 Plain";
    begin
        Log.Take();
        Ws.Trap();
        P.SetRows(10, 4, false);
        P.Run();
        Ws.First();
        Log.Take();
        Ws.RefillTo.Invoke();
        Seen := Log.Take() + '|' + Ws.Name.Value() + '|';
        if Ws.First() then
            repeat
                Seen += Ws.Name.Value() + ' ';
            until not Ws.Next();
        Error(Seen + '|' + Log.Take());
    end;
}

codeunit 54614 "N31 Sheet_10To4_PageHandler"
{
    Subtype = Test;

    var
        Log: Codeunit "N31 Log";
        Seen: Text;

    [Test]
    [HandlerFunctions('SheetHandler')]
    procedure Sheet_10To4_PageHandler()
    var
        P: Page "N31 Sheet";
    begin
        Log.Take();
        P.SetRows(10, 4, false);
        P.Run();
        Error(Seen);
    end;

    [PageHandler]
    procedure SheetHandler(var Ws: TestPage "N31 Sheet")
    begin
        Ws.First();
        Log.Take();
        Ws.RefillTo.Invoke();
        Seen := Log.Take() + '|' + Ws.Name.Value();
    end;
}

codeunit 54620 "N31 Sheet_10To4_RunObject"
{
    Subtype = Test;

    var
        Log: Codeunit "N31 Log";
        Seen: Text;

    [Test]
    procedure Sheet_10To4_RunObject()
    var
        Host: TestPage "N31 Host";
        Ws: TestPage "N31 Sheet";
    begin
        Host.OpenView();
        Ws.Trap();
        Host.OpenSheet.Invoke();
        Ws.First();
        Log.Take();
        Ws.RefillTo.Invoke();
        Seen := Log.Take() + '|' + Ws.Name.Value();
        Error(Seen);
    end;
}

codeunit 54621 "N31 Sheet_DeleteTail"
{
    Subtype = Test;

    var
        Log: Codeunit "N31 Log";

    [Test]
    procedure Sheet_DeleteTail()
    var
        Ws: TestPage "N31 Sheet";
        P: Page "N31 Sheet";
    begin
        Ws.Trap();
        P.SetRows(10, 4, false);
        P.Run();
        Ws.First();
        Log.Take();
        Ws.DeleteTail.Invoke();
        Error(Log.Take() + '|' + Ws.Name.Value());
    end;
}

codeunit 54622 "N31 Sheet_NewValues"
{
    Subtype = Test;

    var
        Log: Codeunit "N31 Log";

    [Test]
    procedure Sheet_NewValues()
    var
        Ws: TestPage "N31 Sheet";
        P: Page "N31 Sheet";
    begin
        Ws.Trap();
        P.SetRows(10, 4, false);
        P.Run();
        Ws.First();
        Log.Take();
        Ws.NewValues.Invoke();
        Error(Log.Take() + '|' + Ws.Name.Value());
    end;
}

codeunit 54623 "N31 Sheet_10To4_SetRecord"
{
    Subtype = Test;

    var
        Log: Codeunit "N31 Log";

    [Test]
    procedure Sheet_10To4_SetRecord()
    var
        Ws: TestPage "N31 Sheet";
        P: Page "N31 Sheet";
        Seed: Record "N31 Row" temporary;
    begin
        Ws.Trap();
        P.SetRows(10, 4, false);
        P.SetRecord(Seed);
        P.Run();
        Ws.First();
        Log.Take();
        Ws.RefillTo.Invoke();
        Error(Log.Take() + '|' + Ws.Name.Value());
    end;
}

codeunit 54624 "N31 Sheet_10To4_SetTableView"
{
    Subtype = Test;

    var
        Log: Codeunit "N31 Log";

    [Test]
    procedure Sheet_10To4_SetTableView()
    var
        Ws: TestPage "N31 Sheet";
        P: Page "N31 Sheet";
        Seed: Record "N31 Row" temporary;
    begin
        Ws.Trap();
        P.SetRows(10, 4, false);
        P.SetTableView(Seed);
        P.Run();
        Ws.First();
        Log.Take();
        Ws.RefillTo.Invoke();
        Error(Log.Take() + '|' + Ws.Name.Value());
    end;
}

codeunit 54625 "N31 Sheet_10To4_StaticRun"
{
    Subtype = Test;

    var
        Log: Codeunit "N31 Log";

    [Test]
    procedure Sheet_10To4_StaticRun()
    var
        Ws: TestPage "N31 Sheet";
        P: Page "N31 Sheet";
    begin
        Ws.Trap();
        Page.Run(Page::"N31 Sheet");
        Ws.First();
        Log.Take();
        Ws.RefillTo.Invoke();
        Error(Log.Take() + '|' + Ws.Name.Value());
    end;
}
