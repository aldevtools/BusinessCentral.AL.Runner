page 78630 "DP Dflt List"
{
    PageType = List;
    SourceTable = "DP Tgt";
    
    layout
    {
        area(Content)
        {
            repeater(G) { field("No."; Rec."No.") { } field(Grp; Rec.Grp) { } field(Kind; Rec.Kind) { } field(Amt; Rec.Amt) { } field(Txt; Rec.Txt) { } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('open cur=' + Format(Rec."No.") + ' cped=' + Format(CurrPage.Editable()) + ' look=' + Format(CurrPage.LookupMode()) + ' f=' + Log.Filters(Rec));
        
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('gcr=' + Format(Rec."No.") + ' ' + Log.Filters(Rec));
    end;
}

page 78631 "DP View List"
{
    PageType = List;
    SourceTable = "DP Tgt";
    SourceTableView = sorting(Txt) where(Amt = filter(> 1));
    layout
    {
        area(Content)
        {
            repeater(G) { field("No."; Rec."No.") { } field(Grp; Rec.Grp) { } field(Kind; Rec.Kind) { } field(Amt; Rec.Amt) { } field(Txt; Rec.Txt) { } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('open cur=' + Format(Rec."No.") + ' cped=' + Format(CurrPage.Editable()) + ' look=' + Format(CurrPage.LookupMode()) + ' f=' + Log.Filters(Rec));
        
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('gcr=' + Format(Rec."No.") + ' ' + Log.Filters(Rec));
    end;
}

page 78632 "DP LPlus"
{
    PageType = ListPlus;
    SourceTable = "DP Tgt";
    
    layout
    {
        area(Content)
        {
            repeater(G) { field("No."; Rec."No.") { } field(Grp; Rec.Grp) { } field(Kind; Rec.Kind) { } field(Amt; Rec.Amt) { } field(Txt; Rec.Txt) { } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('open cur=' + Format(Rec."No.") + ' cped=' + Format(CurrPage.Editable()) + ' look=' + Format(CurrPage.LookupMode()) + ' f=' + Log.Filters(Rec));
        
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('gcr=' + Format(Rec."No.") + ' ' + Log.Filters(Rec));
    end;
}

page 78633 "DP Wsheet"
{
    PageType = Worksheet;
    SourceTable = "DP Tgt";
    
    layout
    {
        area(Content)
        {
            repeater(G) { field("No."; Rec."No.") { } field(Grp; Rec.Grp) { } field(Kind; Rec.Kind) { } field(Amt; Rec.Amt) { } field(Txt; Rec.Txt) { } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('open cur=' + Format(Rec."No.") + ' cped=' + Format(CurrPage.Editable()) + ' look=' + Format(CurrPage.LookupMode()) + ' f=' + Log.Filters(Rec));
        
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('gcr=' + Format(Rec."No.") + ' ' + Log.Filters(Rec));
    end;
}

page 78634 "DP CardTgt"
{
    PageType = Card;
    SourceTable = "DP Tgt";
    
    layout
    {
        area(Content)
        {
            group(G) { field("No."; Rec."No.") { } field(Grp; Rec.Grp) { } field(Kind; Rec.Kind) { } field(Amt; Rec.Amt) { } field(Txt; Rec.Txt) { } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('open cur=' + Format(Rec."No.") + ' cped=' + Format(CurrPage.Editable()) + ' look=' + Format(CurrPage.LookupMode()) + ' f=' + Log.Filters(Rec));
        
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('gcr=' + Format(Rec."No.") + ' ' + Log.Filters(Rec));
    end;
}

page 78635 "DP Set List"
{
    PageType = List;
    SourceTable = "DP Tgt";
    
    layout
    {
        area(Content)
        {
            repeater(G) { field("No."; Rec."No.") { } field(Grp; Rec.Grp) { } field(Kind; Rec.Kind) { } field(Amt; Rec.Amt) { } field(Txt; Rec.Txt) { } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('open cur=' + Format(Rec."No.") + ' cped=' + Format(CurrPage.Editable()) + ' look=' + Format(CurrPage.LookupMode()) + ' f=' + Log.Filters(Rec));
        Rec.SetRange(Kind, Rec.Kind::B);
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('gcr=' + Format(Rec."No.") + ' ' + Log.Filters(Rec));
    end;
}

page 78636 "DP Move List"
{
    PageType = List;
    SourceTable = "DP Tgt";
    
    layout
    {
        area(Content)
        {
            repeater(G) { field("No."; Rec."No.") { } field(Grp; Rec.Grp) { } field(Kind; Rec.Kind) { } field(Amt; Rec.Amt) { } field(Txt; Rec.Txt) { } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('open cur=' + Format(Rec."No.") + ' cped=' + Format(CurrPage.Editable()) + ' look=' + Format(CurrPage.LookupMode()) + ' f=' + Log.Filters(Rec));
        if Rec.FindLast() then;
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('gcr=' + Format(Rec."No.") + ' ' + Log.Filters(Rec));
    end;
}

page 78640 "DP Card"
{
    PageType = Card;
    SourceTable = "DP Hdr";

    layout
    {
        area(Content)
        {
            group(G)
            {
                field(Code; Rec.Code) { }
                field(PlainPg; Rec.Plain) { DrillDownPageId = "DP View List"; }
                field(PlainLP; Rec.Plain) { DrillDownPageId = "DP LPlus"; }
                field(PlainWS; Rec.Plain) { DrillDownPageId = "DP Wsheet"; }
                field(PlainNo; Rec.Plain) {  }
                field(CntCtl; Rec.Cnt) { DrillDownPageId = "DP View List"; }
                field(CntNo; Rec.Cnt) {  }
                field(CntLP; Rec.Cnt) { DrillDownPageId = "DP LPlus"; }
                field(CntWS; Rec.Cnt) { DrillDownPageId = "DP Wsheet"; }
                field(CntC; Rec.Cnt) { DrillDownPageId = "DP CardTgt"; }
                field(CntSet; Rec.Cnt) { DrillDownPageId = "DP Set List"; }
                field(CntMove; Rec.Cnt) { DrillDownPageId = "DP Move List"; }
                field(SumNo; Rec.SumA) {  }
                field(SumCtl; Rec.SumA) { DrillDownPageId = "DP View List"; }
                field(ExNo; Rec.Ex) {  }
                field(LkNo; Rec.Lk) {  }
                field(MnNo; Rec.Mn) {  }
                field(MxNo; Rec.Mx) {  }
                field(AvgNo; Rec.Avg) {  }
                field(CntFFNo; Rec.CntFF) {  }
                field(AllNo; Rec."All") {  }
                field(AllCtl; Rec."All") { DrillDownPageId = "DP View List"; }
                field(ExtNo; Rec.ExtCnt) {  }
                field(RelL; Rec.Rel) { TableRelation = "DP Tgt"."No."; LookupPageId = "DP View List"; }
                field(RelLP; Rec.Rel) { TableRelation = "DP Tgt"."No."; LookupPageId = "DP LPlus"; }
                field(RelWS; Rec.Rel) { TableRelation = "DP Tgt"."No."; LookupPageId = "DP Wsheet"; }
            }
            part(Cues; "DP Cues")
            {
                SubPageLink = Code = field(Code);
            }
        }
    }
}

page 78641 "DP Cues"
{
    PageType = CardPart;
    SourceTable = "DP Hdr";

    layout
    {
        area(Content)
        {
            cuegroup(C)
            {
                field(CueCnt; Rec.Cnt) { }
                field(CueCtl; Rec.SumA) { DrillDownPageId = "DP View List"; }
            }
        }
    }
}
