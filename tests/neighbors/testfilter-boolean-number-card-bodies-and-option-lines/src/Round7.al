// Round 7 (review of PR 10503 at b45eaff067, HIGH 4 and 6; corpus PR 2058 at c322d074, HandedFilterCardLanding.al:125-:215 and
// :1179-:1197). Every row is an observation: main and the head must answer alike. Rows 1 to 4: Flag false, true, false, true;
// Opt Quote, Order, Order, Invoice; Num 10, 20, 30, 40.

// H4: the pages of the blank-line rows: a temporary source, a SourceTableView where() and a filter OnOpenPage adds.
page 52019 "TF3 Temp Source List"
{
    PageType = List;
    SourceTable = "TF3 Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { }
                field(OptCtl; Rec.Opt) { }
            }
        }
    }
}

page 52020 "TF3 Where List"
{
    PageType = List;
    SourceTable = "TF3 Row";
    SourceTableView = where(Num = filter(>= 20));

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { }
                field(OptCtl; Rec.Opt) { }
            }
        }
    }
}

page 52021 "TF3 OnOpen List"
{
    PageType = List;
    SourceTable = "TF3 Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(IdCtl; Rec.Id) { }
                field(OptCtl; Rec.Opt) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Num, 20, 50);
    end;
}

codeunit 52022 "TF3 Round7 Tests"
{
    Subtype = Test;

    local procedure MoreOrders(Count: Integer)
    var
        R: Record "TF3 Row";
        I: Integer;
    begin
        for I := 1 to Count do begin
            R.Init();
            R.Id := 100 + I;
            R.Opt := R.Opt::"Order";
            R.Insert();
        end;
    end;

    local procedure WalkTemp(var P: TestPage "TF3 Temp Source List"): Text
    var
        Rows: Text;
    begin
        if P.First() then
            repeat
                Rows += P.IdCtl.Value() + ',';
            until not P.Next();
        exit(Rows);
    end;

    // H4: a temporary page source handed a database record with two matches.
    [Test]
    procedure TempSourcePage_HandedDatabaseRecord_TwoMatches()
    var
        R: Record "TF3 Row";
        P: TestPage "TF3 Temp Source List";
    begin
        R.Seed();
        R.SetRange(Opt, R.Opt::"Order");
        P.Trap();
        Page.Run(Page::"TF3 Temp Source List", R);
        Error('OBS %1', WalkTemp(P));
    end;

    // H4: a SourceTableView where() on another field: three matches of the handed record, two of the page.
    [Test]
    procedure WhereView_HandedOption_ThreeMatches()
    var
        R: Record "TF3 Row";
        P: TestPage "TF3 Where List";
        Rows: Text;
    begin
        R.Seed();
        MoreOrders(1);
        R.SetRange(Opt, R.Opt::"Order");
        P.Trap();
        Page.Run(Page::"TF3 Where List", R);
        if P.First() then
            repeat
                Rows += P.IdCtl.Value() + ',';
            until not P.Next();
        Error('OBS %1', Rows);
    end;

    // H4: a filter OnOpenPage adds: three matches of the handed record, two of the page.
    [Test]
    procedure OnOpenPageFilter_HandedOption_ThreeMatches()
    var
        R: Record "TF3 Row";
        P: TestPage "TF3 OnOpen List";
        Rows: Text;
    begin
        R.Seed();
        MoreOrders(1);
        R.SetRange(Opt, R.Opt::"Order");
        P.Trap();
        Page.Run(Page::"TF3 OnOpen List", R);
        if P.First() then
            repeat
                Rows += P.IdCtl.Value() + ',';
            until not P.Next();
        Error('OBS %1', Rows);
    end;

    // H6: an action that also saves, inserts, deletes or renames after its SetRange: no cell ran those next to the landing.
    [Test]
    procedure CardAction_UpdateTrue()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.UpdateTrueAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure CardAction_SaveRecord()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.SaveRecordAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure CardAction_InsertOtherRow()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.InsertOtherAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure CardAction_DeleteOtherRow()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.DeleteOtherAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure CardAction_RenameOtherRow()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.RenameOtherAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;
}
