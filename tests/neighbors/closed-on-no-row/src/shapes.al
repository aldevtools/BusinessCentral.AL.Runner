// Shapes of a page variable page that shows no row when it is closed (al-runner issues 10579, 11480).
page 50120 "PN S WP"
{
    PageType = Worksheet;
    SourceTable = "PN Line";
    

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;

}
page 50121 "PN S LT"
{
    PageType = List;
    SourceTable = "PN Line";
    SourceTableTemporary = true;
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;

}
page 50122 "PN S CA"
{
    PageType = Card;
    SourceTable = "PN Line";
    

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;

}
page 50123 "PN S CE"
{
    PageType = Card;
    SourceTable = "PN Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;

}
page 50124 "PN S DO"
{
    PageType = Document;
    SourceTable = "PN Line";
    

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;

}
page 50125 "PN S PL"
{
    PageType = ListPlus;
    SourceTable = "PN Line";
    

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;

}
page 50126 "PN S SD"
{
    PageType = StandardDialog;
    SourceTable = "PN Line";
    

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;

}
page 50127 "PN S LPA"
{
    PageType = ListPart;
    SourceTable = "PN Line";
    

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;

}
page 50128 "PN S NP"
{
    PageType = NavigatePage;
    SourceTable = "PN Line";
    

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;

}
page 50129 "PN S WB"
{
    PageType = Worksheet;
    SourceTable = "PN Line";
    InsertAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }
    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}
page 50130 "PN S LB"
{
    PageType = List;
    SourceTable = "PN Line";
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }
    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;
}
page 50136 "PN S WF"
{
    PageType = Worksheet;
    SourceTable = "PN Line";
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "PN Shape Log";
    begin
        Log.Add('F' + Which);
        exit(false);
    end;
}
page 50137 "PN S LL"
{
    PageType = List;
    SourceTable = "PN Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;

    trigger OnOpenPage()
    begin
        CurrPage.LookupMode(true);
    end;
}

page 50138 "PN S IL"
{
    PageType = List;
    SourceTable = "PN Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(No; Rec."No") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    procedure Sel(var Line: Record "PN Line")
    begin
        CurrPage.SetSelectionFilter(Line);
    end;

    trigger OnInit()
    begin
        CurrPage.LookupMode(true);
    end;
}
codeunit 50141 "PN Shape Log"
{
    SingleInstance = true;
    procedure Add(T: Text)
    begin
    end;
}

codeunit 50140 "PN Shape Tests"
{
    Subtype = Test;

    var
        How: Text;
        Obs: Text;

    local procedure Note(Name: Text; Value: Text)
    begin
        Obs += Name + '=' + Value + ';';
    end;

    local procedure Dest(Name: Text; var SelLine: Record "PN Line")
    begin
        Note(Name, Format(SelLine.Count()) + ' {' + SelLine.GetFilters() + '} m=' + Format(SelLine.MarkedOnly()));
    end;

    local procedure Row(No: Code[10]; Grp: Code[10])
    var
        Line: Record "PN Line";
    begin
        Line."No" := No;
        Line.Grp := Grp;
        Line.Insert();
    end;

    [ModalPageHandler]
    procedure HWP(var P: TestPage "PN S WP")
    begin
        Note('first', Format(P.First()));
        if How = 'P' then
            exit;
        if TryHWP(P) then
            Note('invoke', 'ok')
        else
            Note('invoke', GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryHWP(var P: TestPage "PN S WP")
    begin
        if How = 'O' then
            P.OK().Invoke()
        else
            P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HLT(var P: TestPage "PN S LT")
    begin
        Note('first', Format(P.First()));
        if How = 'P' then
            exit;
        if TryHLT(P) then
            Note('invoke', 'ok')
        else
            Note('invoke', GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryHLT(var P: TestPage "PN S LT")
    begin
        if How = 'O' then
            P.OK().Invoke()
        else
            P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HCA(var P: TestPage "PN S CA")
    begin
        Note('first', Format(P.First()));
        if How = 'P' then
            exit;
        if TryHCA(P) then
            Note('invoke', 'ok')
        else
            Note('invoke', GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryHCA(var P: TestPage "PN S CA")
    begin
        if How = 'O' then
            P.OK().Invoke()
        else
            P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HCE(var P: TestPage "PN S CE")
    begin
        Note('first', Format(P.First()));
        if How = 'P' then
            exit;
        if TryHCE(P) then
            Note('invoke', 'ok')
        else
            Note('invoke', GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryHCE(var P: TestPage "PN S CE")
    begin
        if How = 'O' then
            P.OK().Invoke()
        else
            P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HDO(var P: TestPage "PN S DO")
    begin
        Note('first', Format(P.First()));
        if How = 'P' then
            exit;
        if TryHDO(P) then
            Note('invoke', 'ok')
        else
            Note('invoke', GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryHDO(var P: TestPage "PN S DO")
    begin
        if How = 'O' then
            P.OK().Invoke()
        else
            P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HPL(var P: TestPage "PN S PL")
    begin
        Note('first', Format(P.First()));
        if How = 'P' then
            exit;
        if TryHPL(P) then
            Note('invoke', 'ok')
        else
            Note('invoke', GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryHPL(var P: TestPage "PN S PL")
    begin
        if How = 'O' then
            P.OK().Invoke()
        else
            P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HSD(var P: TestPage "PN S SD")
    begin
        Note('first', Format(P.First()));
        if How = 'P' then
            exit;
        if TryHSD(P) then
            Note('invoke', 'ok')
        else
            Note('invoke', GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryHSD(var P: TestPage "PN S SD")
    begin
        if How = 'O' then
            P.OK().Invoke()
        else
            P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HLPA(var P: TestPage "PN S LPA")
    begin
        Note('first', Format(P.First()));
        if How = 'P' then
            exit;
        if TryHLPA(P) then
            Note('invoke', 'ok')
        else
            Note('invoke', GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryHLPA(var P: TestPage "PN S LPA")
    begin
        if How = 'O' then
            P.OK().Invoke()
        else
            P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HNP(var P: TestPage "PN S NP")
    begin
        Note('first', Format(P.First()));
        if How = 'P' then
            exit;
        if TryHNP(P) then
            Note('invoke', 'ok')
        else
            Note('invoke', GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryHNP(var P: TestPage "PN S NP")
    begin
        if How = 'O' then
            P.OK().Invoke()
        else
            P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HWB(var P: TestPage "PN S WB")
    begin
        Note('first', Format(P.First()));
        if How = 'P' then
            exit;
        if TryHWB(P) then
            Note('invoke', 'ok')
        else
            Note('invoke', GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryHWB(var P: TestPage "PN S WB")
    begin
        if How = 'O' then
            P.OK().Invoke()
        else
            P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HLB(var P: TestPage "PN S LB")
    begin
        Note('first', Format(P.First()));
        if How = 'P' then
            exit;
        if TryHLB(P) then
            Note('invoke', 'ok')
        else
            Note('invoke', GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryHLB(var P: TestPage "PN S LB")
    begin
        if How = 'O' then
            P.OK().Invoke()
        else
            P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('HWP')]
    procedure Shape_WP_C()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S WP";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=0 {No: ''''} m=No;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HLT')]
    procedure Shape_LT_C()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S LT";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=0 {No: ''''} m=No;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HCA')]
    procedure Shape_CA_C()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S CA";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=0 {No: ''''} m=No;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HCE')]
    procedure Shape_CE_C()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S CE";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=0 {No: ''''} m=No;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HDO')]
    procedure Shape_DO_C()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S DO";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=0 {No: ''''} m=No;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HPL')]
    procedure Shape_PL_C()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S PL";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=0 {No: ''''} m=No;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HSD')]
    procedure Shape_SD_C()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S SD";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=0 {No: ''''} m=No;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HLPA')]
    procedure Shape_LPA_C()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S LPA";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        if Obs <> 'first=No;invoke=TestActionNotFound;result=OK;sel=0 {No: ''''} m=No;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HNP')]
    procedure Shape_NP_C()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S NP";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        if Obs <> 'first=No;invoke=TestActionNotFound;result=OK;sel=0 {No: ''''} m=No;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HWB')]
    procedure Shape_WB_NoLookup_C()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Line2: Record "PN Line";
        Pg: Page "PN S WB";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Note('pos', '[' + SelLine."No" + ',' + SelLine.Grp + ']');

        if Obs <> 'first=No;invoke=TestActionNotFound;result=OK;sel=0 {No: ''''} m=No;pos=[,];' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HLB')]
    procedure Shape_LB_NoLookup_C()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Line2: Record "PN Line";
        Pg: Page "PN S LB";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Note('pos', '[' + SelLine."No" + ',' + SelLine.Grp + ']');

        if Obs <> 'first=No;invoke=TestActionNotFound;result=OK;sel=0 {No: ''''} m=No;pos=[,];' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HCA')]
    procedure Shape_CA_NoLookup_C()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Line2: Record "PN Line";
        Pg: Page "PN S CA";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Note('pos', '[' + SelLine."No" + ',' + SelLine.Grp + ']');

        if Obs <> 'first=No;invoke=TestActionNotFound;result=OK;sel=0 {No: ''''} m=No;pos=[,];' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HLB')]
    procedure Shape_LB_PostSetStored()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Line2: Record "PN Line";
        Pg: Page "PN S LB";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Row('B1', 'B');
        Row('B2', 'B');
        Line.Get('B2');
        Pg.SetRecord(Line);
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Note('pos', '[' + SelLine."No" + ',' + SelLine.Grp + ']');
        SelLine.MarkedOnly(true);
        Dest('marked', SelLine);

        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=1 {No: B2} m=No;pos=[,];marked=0 {Marked: Yes, No: B2} m=Yes;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HWB')]
    procedure Shape_WB_PostSetUnstored()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Line2: Record "PN Line";
        Pg: Page "PN S WB";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Line."No" := 'B9';
        Pg.SetRecord(Line);
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Note('pos', '[' + SelLine."No" + ',' + SelLine.Grp + ']');
        SelLine.MarkedOnly(true);
        Dest('marked', SelLine);
        Row('B9', 'B');
        Dest('inserted', SelLine);

        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=0 {No: B9} m=No;pos=[,];marked=0 {Marked: Yes, No: B9} m=Yes;inserted=0 {Marked: Yes, No: B9} m=Yes;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HCA')]
    procedure Shape_CA_PostSetDstFilled()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Line2: Record "PN Line";
        Pg: Page "PN S CA";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        SelLine."No" := 'X';
        SelLine.Grp := 'Z';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Row('B1', 'B');
        Row('B2', 'B');
        Line.Get('B2');
        Pg.SetRecord(Line);
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Note('pos', '[' + SelLine."No" + ',' + SelLine.Grp + ']');

        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=1 {No: B2} m=No;pos=[X,Z];' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HLB')]
    procedure Shape_LB_PostSetDstFiltered()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Line2: Record "PN Line";
        Pg: Page "PN S LB";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        SelLine.SetRange(Grp, 'Z');
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Row('B1', 'B');
        Row('B2', 'B');
        Line.Get('B2');
        Pg.SetRecord(Line);
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Note('pos', '[' + SelLine."No" + ',' + SelLine.Grp + ']');

        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=1 {No: B2} m=No;pos=[,];' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HLB')]
    procedure Shape_LB_PostSetThenView()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Line2: Record "PN Line";
        Pg: Page "PN S LB";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Row('B1', 'B');
        Row('B2', 'B');
        Line.Get('B2');
        Pg.SetRecord(Line);
        Line2.SetRange(Grp, 'Z');
        Pg.SetTableView(Line2);
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Note('pos', '[' + SelLine."No" + ',' + SelLine.Grp + ']');

        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=1 {No: B2} m=No;pos=[,];' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HWB')]
    procedure Shape_WB_PostViewThenSet()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Line2: Record "PN Line";
        Pg: Page "PN S WB";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Row('B1', 'B');
        Row('B2', 'B');
        Line.Get('B2');
        Line2.SetRange(Grp, 'B');
        Pg.SetTableView(Line2);
        Pg.SetRecord(Line);
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Note('pos', '[' + SelLine."No" + ',' + SelLine.Grp + ']');

        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=1 {No: B2} m=No;pos=[,];' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HLB')]
    procedure Shape_LB_DOther()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S LB";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        SelLine.SetRange(Grp, 'Z');
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Note('pos', '[' + SelLine."No" + ',' + SelLine.Grp + ']');
        Row('', 'Y');
        Row('X', 'Z');
        Dest('rows', SelLine);
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=0 {No: ''''} m=No;pos=[,];rows=1 {No: ''''} m=No;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HLB')]
    procedure Shape_LB_DKeyOther()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S LB";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        SelLine.SetRange("No", 'X');
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Note('pos', '[' + SelLine."No" + ',' + SelLine.Grp + ']');
        Row('', 'Y');
        Row('X', 'Z');
        Dest('rows', SelLine);
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=0 {No: ''''} m=No;pos=[,];rows=1 {No: ''''} m=No;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HWB')]
    procedure Shape_WB_DGroup()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S WB";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        SelLine.FilterGroup(2);
        SelLine.SetRange(Grp, 'Z');
        SelLine.FilterGroup(0);
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Note('pos', '[' + SelLine."No" + ',' + SelLine.Grp + ']');
        Row('', 'Y');
        Row('X', 'Z');
        Dest('rows', SelLine);
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=0 {No: ''''} m=No;pos=[,];rows=1 {No: ''''} m=No;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HLB')]
    procedure Shape_LB_DMarked()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S LB";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        SelLine.MarkedOnly(true);
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Note('pos', '[' + SelLine."No" + ',' + SelLine.Grp + ']');
        Row('', 'Y');
        Row('X', 'Z');
        Dest('rows', SelLine);
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=0 {Marked: Yes, No: ''''} m=Yes;pos=[,];rows=0 {Marked: Yes, No: ''''} m=Yes;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HWB')]
    procedure Shape_WB_DPos()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S WB";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        SelLine."No" := 'X';
        SelLine.Grp := 'Z';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Note('pos', '[' + SelLine."No" + ',' + SelLine.Grp + ']');
        Row('', 'Y');
        Row('X', 'Z');
        Dest('rows', SelLine);
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=0 {No: ''''} m=No;pos=[X,Z];rows=1 {No: ''''} m=No;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HLB')]
    procedure Shape_LB_Twice()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S LB";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Pg.Sel(SelLine);
        Dest('sel2', SelLine);
        Row('', 'Z');
        Row('B1', 'B');
        Dest('rows', SelLine);
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=0 {No: ''''} m=No;sel2=0 {No: ''''} m=No;rows=1 {No: ''''} m=No;' then
            Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HWB')]
    procedure Shape_WB_SetView()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S WB";
        Result: Action;
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Result := Pg.RunModal();
        Note('result', Format(Result));
        Row('B1', 'B');
        Line.SetRange(Grp, 'B');
        Pg.SetTableView(Line);
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        if Obs <> 'first=No;invoke=ok;result=LookupCancel;sel=0 {No: ''''} m=No;' then
            Error(Obs);
    end;

    [ModalPageHandler]
    procedure HWF(var P: TestPage "PN S WF")
    begin
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure HLL(var P: TestPage "PN S LL")
    begin
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('HWF')]
    procedure Ref_OnFindRecord()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S WF";
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Pg.RunModal();
        Pg.Sel(SelLine);
    end;

    [Test]
    [HandlerFunctions('HLL')]
    procedure Ref_OwnLookupMode()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S LL";
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Pg.RunModal();
        Pg.Sel(SelLine);
    end;

    [Test]
    [HandlerFunctions('HIL')]
    procedure Ref_InitLookupMode()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S IL";
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Pg.RunModal();
        Pg.Sel(SelLine);
    end;

    [ModalPageHandler]
    procedure HIL(var P: TestPage "PN S IL")
    begin
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('HLB')]
    procedure Ref_DestinationMarked()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S LB";
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Row('B1', 'B');
        SelLine.Get('B1');
        SelLine.Mark(true);
        Line.DeleteAll();
        Pg.LookupMode(true);
        Pg.RunModal();
        Pg.Sel(SelLine);
    end;

    [Test]
    [HandlerFunctions('HLB')]
    procedure Ref_DestinationInFilterGroup()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S LB";
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        SelLine.FilterGroup(2);
        Pg.LookupMode(true);
        Pg.RunModal();
        Pg.Sel(SelLine);
    end;

    [Test]
    [HandlerFunctions('HLT')]
    procedure Ref_TrappedRunAfterRunModal()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S LT";
        P: TestPage "PN S LT";
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Pg.RunModal();
        P.Trap();
        Pg.Run();
        P.Close();
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Error(Obs);
    end;

    [Test]
    [HandlerFunctions('HLT,HRunLT')]
    procedure Ref_TypedHandlerRunAfterRunModal()
    var
        SelLine: Record "PN Line";
        Line: Record "PN Line";
        Pg: Page "PN S LT";
    begin
        Line.DeleteAll();
        Obs := '';
        How := 'C';
        Pg.LookupMode(true);
        Pg.RunModal();
        Pg.Run();
        Pg.Sel(SelLine);
        Dest('sel', SelLine);
        Error(Obs);
    end;

    [PageHandler]
    procedure HRunLT(var Pg: Page "PN S LT")
    begin
    end;
}
