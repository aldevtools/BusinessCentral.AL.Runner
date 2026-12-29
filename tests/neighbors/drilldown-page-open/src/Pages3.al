page 78660 "DR Doc"
{
    PageType = Document;
    SourceTable = "DQ Dflt";

    layout
    {
        area(Content)
        {
            group(G) { field("No."; Rec."No.") { } field(Grp; Rec.Grp) { } field(Amt; Rec.Amt) { } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('open cur=' + Format(Rec."No.") + ' cped=' + Format(CurrPage.Editable()) + ' look=' + Format(CurrPage.LookupMode()) + ' f=' + Filters());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('gcr=' + Format(Rec."No."));
    end;

    local procedure Filters() Result: Text
    var
        Group: Integer;
    begin
        for Group := 0 to 4 do begin
            Rec.FilterGroup(Group);
            if Rec.GetFilters() <> '' then
                Result += 'g' + Format(Group) + '[' + Rec.GetFilters() + ']';
        end;
        Rec.FilterGroup(0);
    end;
}

page 78661 "DR Nav"
{
    PageType = NavigatePage;
    SourceTable = "DQ Dflt";

    layout
    {
        area(Content)
        {
            group(G) { field("No."; Rec."No.") { } field(Grp; Rec.Grp) { } field(Amt; Rec.Amt) { } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('open cur=' + Format(Rec."No.") + ' cped=' + Format(CurrPage.Editable()) + ' look=' + Format(CurrPage.LookupMode()) + ' f=' + Filters());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('gcr=' + Format(Rec."No."));
    end;

    local procedure Filters() Result: Text
    var
        Group: Integer;
    begin
        for Group := 0 to 4 do begin
            Rec.FilterGroup(Group);
            if Rec.GetFilters() <> '' then
                Result += 'g' + Format(Group) + '[' + Rec.GetFilters() + ']';
        end;
        Rec.FilterGroup(0);
    end;
}

page 78662 "DR Std"
{
    PageType = StandardDialog;
    SourceTable = "DQ Dflt";

    layout
    {
        area(Content)
        {
            group(G) { field("No."; Rec."No.") { } field(Grp; Rec.Grp) { } field(Amt; Rec.Amt) { } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('open cur=' + Format(Rec."No.") + ' cped=' + Format(CurrPage.Editable()) + ' look=' + Format(CurrPage.LookupMode()) + ' f=' + Filters());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('gcr=' + Format(Rec."No."));
    end;

    local procedure Filters() Result: Text
    var
        Group: Integer;
    begin
        for Group := 0 to 4 do begin
            Rec.FilterGroup(Group);
            if Rec.GetFilters() <> '' then
                Result += 'g' + Format(Group) + '[' + Rec.GetFilters() + ']';
        end;
        Rec.FilterGroup(0);
    end;
}

page 78663 "DR Conf"
{
    PageType = ConfirmationDialog;
    SourceTable = "DQ Dflt";

    layout
    {
        area(Content)
        {
            group(G) { field("No."; Rec."No.") { } field(Grp; Rec.Grp) { } field(Amt; Rec.Amt) { } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('open cur=' + Format(Rec."No.") + ' cped=' + Format(CurrPage.Editable()) + ' look=' + Format(CurrPage.LookupMode()) + ' f=' + Filters());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('gcr=' + Format(Rec."No."));
    end;

    local procedure Filters() Result: Text
    var
        Group: Integer;
    begin
        for Group := 0 to 4 do begin
            Rec.FilterGroup(Group);
            if Rec.GetFilters() <> '' then
                Result += 'g' + Format(Group) + '[' + Rec.GetFilters() + ']';
        end;
        Rec.FilterGroup(0);
    end;
}

page 78664 "DR Rel List"
{
    PageType = List;
    SourceTable = "DR Rel";

    layout
    {
        area(Content)
        {
            repeater(G) { field("No."; Rec."No.") { } field(Grp; Rec.Grp) { } field(Amt; Rec.Amt) { } }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('open cur=' + Format(Rec."No.") + ' cped=' + Format(CurrPage.Editable()) + ' look=' + Format(CurrPage.LookupMode()) + ' f=' + Filters());
    end;

    trigger OnAfterGetCurrRecord()
    var
        Log: Codeunit "DP Log";
    begin
        Log.Add('gcr=' + Format(Rec."No."));
    end;

    local procedure Filters() Result: Text
    var
        Group: Integer;
    begin
        for Group := 0 to 4 do begin
            Rec.FilterGroup(Group);
            if Rec.GetFilters() <> '' then
                Result += 'g' + Format(Group) + '[' + Rec.GetFilters() + ']';
        end;
        Rec.FilterGroup(0);
    end;
}

page 78665 "DR Card"
{
    PageType = Card;
    SourceTable = "DR Hdr";

    layout
    {
        area(Content)
        {
            group(G)
            {
                field(Code; Rec.Code) { }
                field(A1P; Rec.A1) { DrillDownPageId = "DQ View List"; }
                field(A1N; Rec.A1) {  }
                field(A2N; Rec.A2) {  }
                field(A2P; Rec.A2) { DrillDownPageId = "DQ View List"; }
                field(A3P; Rec.A3) { DrillDownPageId = "DQ View List"; }
                field(A3L; Rec.A3) { LookupPageId = "DQ View List"; }
                field(A4P; Rec.A4) { DrillDownPageId = "DQ View List"; }
                field(A4T; Rec.A4) { trigger OnDrillDown() var Log: Codeunit "DP Log"; begin Log.Add('trigger'); end; }
                field(A5P; Rec.A5) { DrillDownPageId = "DQ View List"; }
                field(A5H; Rec.A5) { Visible = false; }
                field(A6P; Rec.A6) { DrillDownPageId = "DQ View List"; }
                field(A6O; Rec.A6) { DrillDown = false; }
                field(A7T; Rec.A7) { DrillDownPageId = "DQ View List"; trigger OnDrillDown() var Log: Codeunit "DP Log"; begin Log.Add('trigger'); end; }
                field(A7N; Rec.A7) {  }
                field(X1N; Rec.X1) {  }
                field(Y1; Rec.Y1) { DrillDownPageId = "DR Doc"; }
                field(Y2; Rec.Y2) { DrillDownPageId = "DR Nav"; }
                field(Y3; Rec.Y3) { DrillDownPageId = "DR Std"; }
                field(Y4; Rec.Y4) { DrillDownPageId = "DR Conf"; }
                field(R1P; Rec.R1) { DrillDownPageId = "DQ View List"; }
                field(R2P; Rec.R2) { DrillDownPageId = "DQ View List"; }
                field(R2N; Rec.R2) {  }
                field(R3N; Rec.R3) {  }
                field(R3P; Rec.R3) { DrillDownPageId = "DQ View List"; }
                field(R4P; Rec.R4) { DrillDownPageId = "DQ View List"; LookupPageId = "DQ View List"; }
                field(R5P; Rec.R5) { DrillDownPageId = "DQ View List"; }
                field(R5L; Rec.R5) { LookupPageId = "DQ View List"; }
                field(CntD; Rec.Cnt) { DrillDownPageId = "DR Doc"; }
                field(CntN; Rec.Cnt) { DrillDownPageId = "DR Nav"; }
                field(CntS; Rec.Cnt) { DrillDownPageId = "DR Std"; }
                field(CntC; Rec.Cnt) { DrillDownPageId = "DR Conf"; }
                field(CntRelN; Rec.CntRel) {  }
                field(CntRelP; Rec.CntRel2) { DrillDownPageId = "DQ View List"; }
                field(LkRelN; Rec.LkRel) {  }
                field(LkRelP; Rec.LkRel2) { DrillDownPageId = "DQ View List"; }
                field(LkG; Rec.LkG) {  }
                field(OnG; Rec.OnG) {  }
                field(LkH; Rec.LkH) { Visible = false; }
                field(OnH; Rec.OnH) {  }
            }
        }
    }
}

pageextension 78660 "DR Card Ext" extends "DR Card"
{
    layout
    {
        addlast(G)
        {
            field(X1P; Rec.X1) { DrillDownPageId = "DQ View List"; }
        }
    }
}
