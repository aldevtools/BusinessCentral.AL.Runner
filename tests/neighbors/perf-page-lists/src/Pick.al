// The pinned list of corpus:"PNL Page Var Open Row"/TempPick_TwoRowsPreloaded_CurrPageRun_HandlerTypesRow, here also a
// part of a host, and with a procedure that shows a variable of its own object.
table 78625 "PL Pick Row"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { } }
}

page 78625 "PL Pick"
{
    PageType = List;
    SourceTable = "PL Pick Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Name := 'new';
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
    end;

    trigger OnClosePage()
    begin
    end;

    procedure Preload()
    var
        I: Integer;
    begin
        for I := 1 to 2 do begin
            Rec.Init();
            Rec."Code" := 'P' + Format(I);
            Rec.Name := 'preloaded';
            Rec.Insert();
        end;
    end;

    procedure RunPick()
    begin
        CurrPage.Run();
    end;

    procedure RunOther()
    var
        Other: Page "PL Pick";
    begin
        Other.Preload();
        Other.Run();
    end;

    procedure Dump() Result: Text
    begin
        Result := 'on ' + Rec."Code" + ': ';
        if Rec.FindSet() then
            repeat
                Result += Rec."Code" + '=' + Rec.Name + ';';
            until Rec.Next() = 0;
    end;
}

page 78626 "PL Pick Host"
{
    PageType = Card;
    layout { area(Content) { part(Sub; "PL Pick") { } } }

    procedure CallPart()
    begin
        CurrPage.Sub.Page.RunOther();
    end;
}

codeunit 78627 "PL Pick Tests"
{
    Subtype = Test;

    var
        Check: Codeunit "PL Check";
        Held: Page "PL Pick Host";
        ClearHost: Boolean;

    local procedure OpenAndCloseHosts(Times: Integer)
    var
        Host: TestPage "PL Pick Host";
        I: Integer;
    begin
        for I := 1 to Times do begin
            Host.OpenView();
            Host.Sub.First();
            Host.Close();
        end;
    end;

    local procedure RunListAfterClosedHosts(Times: Integer)
    var
        Pick: Page "PL Pick";
    begin
        ClearHost := false;
        OpenAndCloseHosts(Times);
        Pick.Preload();
        Pick.RunPick();
        Check.Equal('on : P1=preloaded;P2=preloaded;', Pick.Dump());
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure ListOfAClosedHostRunByCurrPage()
    begin
        RunListAfterClosedHosts(1);
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure ListOfSeventyClosedHostsRunByCurrPage()
    begin
        RunListAfterClosedHosts(70);
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure PartRunsItsOwnObjectWithTheHostHeld()
    begin
        ClearHost := false;
        Held.CallPart();
    end;

    [Test]
    [HandlerFunctions('PickHandler')]
    procedure PartRunsItsOwnObjectAndTheHostIsCleared()
    begin
        ClearHost := true;
        Held.CallPart();
    end;

    [PageHandler]
    procedure PickHandler(var Pick: TestPage "PL Pick")
    begin
        if ClearHost then
            Clear(Held);
        Pick."Code".Value := 'T1';
        Check.Equal('Yes', Format(Pick.Next()));
    end;
}
