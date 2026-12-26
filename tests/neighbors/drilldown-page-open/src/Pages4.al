page 78666 "DS Card"
{
    PageType = Card;
    SourceTable = "DS Hdr";

    layout
    {
        area(Content)
        {
            group(G)
            {
                field(Code; Rec.Code) { }
                field(A1P; Rec.A1) { DrillDownPageId = "DQ View List"; }
                field(A1N; Rec.A1) {  }
                field(A1Q; Rec.A1) { DrillDownPageId = "DQ LPlus"; }
                field(A2P; Rec.A2) { DrillDownPageId = "DQ View List"; }
                field(A2T; Rec.A2) { DrillDownPageId = "DQ View List"; trigger OnDrillDown() var Log: Codeunit "DP Log"; begin Log.Add('trigger'); end; }
                field(A3P; Rec.A3) { DrillDownPageId = "DQ View List"; }
                field(A3O; Rec.A3) { DrillDownPageId = "DQ View List"; DrillDown = false; }
                field(X1P; Rec.X1) { DrillDownPageId = "DQ View List"; }
                field(X2P; Rec.X2) { DrillDownPageId = "DQ View List"; }
                field(X3N; Rec.X3) {  }
                field(Pg; Rec.Pg) { DrillDownPageId = "DQ Dflt List"; }
                field(Cd; Rec.Cd) { DrillDownPageId = "DQ CardTgt"; }
                field(Ws; Rec.Ws) { DrillDownPageId = "DQ Wsheet"; }
                field(VarP; VarOne) { DrillDownPageId = "DQ View List"; }
                field(VarQ; VarTwo) { DrillDownPageId = "DQ View List"; }
                field(VarN; VarTwo) {  }
                field(ExpP; Rec.Grp + 'x') { DrillDownPageId = "DQ View List"; }
                field(BareP; Rec.Bare) { DrillDownPageId = "DQ Bare List"; }
                field(BareN; Rec.Bare) {  }
                field(DfltN; Rec.Dflt) {  }
                field(DfltW; Rec.DfltW) { DrillDownPageId = "DQ Wsheet"; }
                field(OnK; Rec.OnK) {  }
                field(OnL; Rec.OnL) {  }
                field(OnM; Rec.OnM) {  }
                field(OnN; Rec.OnN) {  }
                field(OnO; Rec.OnO) {  }
                field(LkL; Rec.LkL) { Visible = ShowIt; }
                field(LkM; Rec.LkM) { Visible = HideIt; }
            }
            group(Hidden)
            {
                Visible = false;
                field(LkN; Rec.LkN) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        ShowIt := true;
        VarOne := 'V1';
        VarTwo := 'V2';
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Rec.CalcFields(LkO);
    end;

    var
        ShowIt: Boolean;
        HideIt: Boolean;
        VarOne: Code[20];
        VarTwo: Code[20];
}

pageextension 78661 "DS Card Ext" extends "DS Card"
{
    layout
    {
        addfirst(G)
        {
            field(X1N; Rec.X1) { }
            field(X3P; Rec.X3) { DrillDownPageId = "DQ View List"; }
        }
        addlast(G)
        {
            field(X2N; Rec.X2) { }
        }
    }
}
